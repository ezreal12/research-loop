# subject/probe-geom-tail.ps1 - T2.3 Thm 5.28 geometric-tail empirical verification
#
# Reference: Zaichyk 2026 (arXiv:2601.12580) Sec 5.5 + Sec 6.6:
#   Theorem 5.28 (Dynamic Semantic Convergence):
#     "Suppose each update delta^(t) is ontology-consistent and scoped; if O_b
#      intersect E^(t) is non-empty, scoped refresh delivered to agent b with
#      prob at least rho > 0; if x in O_b, Pr[x in E^(t)] >= eta > 0; then w.p. 1,
#      for every entity x in O_b, lim_{t->inf} M_b(t)[x] = M(t)[x]."
#     "Moreover, the time required for agent b to receive r relevant updates
#      grows w.h.p. no faster than Theta(r/(rho*eta)), and the probability of
#      delay beyond this bound decays exponentially in r."
#
#   Sec 6.6 Geometric-Tail Convergence Validation:
#     "Per-key alignment delays in a 100-step simulation under varying message
#      delivery probabilities (rho in {0.2, 0.5, 0.8}). Each empirical curve
#      overlaid with a fitted exponential decay e^{-lambda*k}, where lambda is
#      estimated independently for each rho."
#
#   "Notably, the estimated decay rates remain consistent across delivery
#    probabilities, with lambda approx 0.04-0.05 for all runs."
#
# T2.3 acceptance criteria:
#   - For N=10, Ticks=100, rho in {0.2, 0.5, 0.8}: empirical survival function
#     S(k) = Pr[delay > k] approximately matches e^{-lambda*k} with
#     lambda in {0.04, 0.05} range (paper Fig. 5)
#
# v0.3.1 fix (W2 P1 #5 / A3+A6 adversarial findings):
#   1. Per-key Delta measurement: align to "first future tick where agent's local
#      view for the SAME key matches global at that tick" (not last-activity).
#   2. Survival function S(k) = Pr[Delta > k] computed and emitted.
#   3. Proper log-linear LSQ fit for lambda (not 1/mean); k >= 5 tail region.
#   4. Theta(r/(rho*eta)) bound: emit T_b^r and compare to r/(rho*eta).
#   5. Tightened acceptance: lambda_lsq in [0.035, 0.055].
#   6. Honest verdict: PASS only if lambda_lsq in range; FAIL otherwise.
#   7. Legacy lines (lambda_1mean, mean_delay, samples) preserved for back-compat.

$ErrorActionPreference = "Stop"
$root = if ($Root) { $Root } else { (Resolve-Path '.').Path }
Set-Location -LiteralPath $root

# Parse-check
$tokens = $null; $errors = $null
[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'subject/lib/SF.ps1'), [ref]$tokens, [ref]$errors) | Out-Null
if ($errors) { Write-Output "[FAIL] SF.ps1 parse: $($errors.Count) error(s):"; $errors | ForEach-Object { Write-Output ("  L{0}: {1}" -f $_.Extent.StartLineNumber, $_.Message) }; exit 1 }
Write-Output "[OK] SF.ps1 parses ($($tokens.Count) tokens)"

# Load SF helpers
. (Join-Path $root 'subject/lib/SF.ps1')

Write-Output ""
Write-Output "=== T2.3 Thm 5.28 Geometric-Tail Convergence (paper Fig. 5) [v0.3.1 W2 P1 #5] ==="
Write-Output ""

# Parameters
$NumAgents = 10
$Ticks = 100
$Seed = 42
$rhos = @(0.2, 0.5, 0.8)

# Geometric-tail per-key fraction of ticks with relevant update.
# Per Zaichyk Sec 5.5: Pr[x in E^(t)] >= eta > 0. Here we set eta = 0.5 so the
# process is well-defined and the per-rho effective rate rho*eta is clearly
# identifiable. (v0.3.1: previously eta was implicit/uncontrolled.)
$Eta = 0.5

# r values for Theta(r/(rho*eta)) bound verification
$Rs = @(5, 10, 20, 50)

# Tail region threshold for LSQ fit (exclude k < 5 transient)
$TailKMin = 5

# k values for survival function emission
$SurvivalKValues = @(0, 1, 2, 3, 5, 7, 10, 15, 20, 30, 40, 50, 70, 90)

# Paper acceptance range for lambda (Fig. 5)
$PaperLambdaMin = 0.035
$PaperLambdaMax = 0.055

$hmacKeyBytes = [Text.Encoding]::UTF8.GetBytes('sf-bisim-default-secret-DO-NOT-USE-IN-PROD')
$script:hmacKeyBytes = $hmacKeyBytes

$results = @{}
$outputLines = @()

Write-Output ("N=$NumAgents Ticks=$Ticks seed=$Seed eta=$Eta tail_k_min=$TailKMin")
Write-Output ""
Write-Output ("rho | eta_hat | lambda_lsq | lambda_1mean | S(0) | S(5) | S(20) | T_b^10 | r/(rho*eta) | verdict")
Write-Output ("----+---------+------------+--------------+------+------+-------+--------+-------------+--------")

$allPass = $true
$rhoFails = @()

foreach ($rho in $rhos) {
    # Reset RNG for each rho to get reproducible per-rho results
    $rand = New-Object System.Random($Seed)

    # Per-agent local view: hashtable[agentIdx] -> hashtable[keyStr] -> sig
    # Init empty. Each agent "owns" their key from Get-AllowedKey; their local
    # view catches up only when a message for that key is delivered.
    $agentLocalMem = @{}
    for ($i = 0; $i -lt $NumAgents; $i++) { $agentLocalMem[$i] = @{} }

    # Per-agent per-key latest global sig (the global stream)
    # globalState[keyStr] -> { sig = ...; lastUpdateTick = ... }
    $globalState = @{}

    # Per-agent per-key delay samples (in ticks)
    $delaySamples = New-Object 'System.Collections.Generic.List[int]'

    # Per-agent per-key delivery count (for T_b^r)
    # deliveryCount[agentIdx] -> integer count of delivered updates for this agent's key
    $deliveryCount = @{}
    for ($i = 0; $i -lt $NumAgents; $i++) { $deliveryCount[$i] = 0 }

    # T_b^r per agent: first tick at which agent has received r updates.
    # We emit median across agents per r.
    $tBByAgent = @{}
    for ($i = 0; $i -lt $NumAgents; $i++) { $tBByAgent[$i] = @{} }

    # Tick when each agent received an update (for eta estimation: number of
    # ticks t where agent receives >= 1 update for its key).
    $ticksWithUpdate = New-Object 'System.Collections.Generic.List[int]'

    for ($tick = 0; $tick -lt $Ticks; $tick++) {
        # For each agent, decide whether this tick has a global update for
        # their key (Bernoulli with prob eta). For multi-agent variants we
        # could iterate all agents; here we use a per-tick-per-agent model.
        for ($agentIdx = 0; $agentIdx -lt $NumAgents; $agentIdx++) {
            $allowedKey = Get-AllowedKey -idx $agentIdx
            $keyStr = "$($allowedKey.etype)|$($allowedKey.color)|$($allowedKey.status)"

            # Bernoulli eta: does a global update for this agent's key occur this tick?
            $hasGlobalUpdate = ($rand.NextDouble() -lt $Eta)

            if (-not $hasGlobalUpdate) {
                # No global update this tick for this key. Agent's local view
                # for this key cannot change. We do NOT record a delay sample
                # here because there is no "global state change to align to".
                continue
            }

            # Generate a fresh global update event with a new sig.
            $seq = ($tick + 1) * ($NumAgents + 1) + $agentIdx
            $newSig = Get-Signature -agentId "a$agentIdx" -e $allowedKey -tick $tick -Seq $seq

            # Record this as a global update event for this (agent, key) at tick $tick.
            # We compute Delta = first future tick where agent's local view for
            # this SAME key contains $newSig, minus $tick.
            $globalState[$keyStr] = @{ sig = $newSig; lastUpdateTick = $tick }

            # Now: try to deliver to the agent with prob rho. With prob
            # (1-rho) the message is lost; the agent will only catch up on a
            # future tick when delivery succeeds.
            $delivered = ($rand.NextDouble() -lt $rho)

            if ($delivered) {
                # Immediate delivery: Delta = 0 (this tick).
                $agentLocalMem[$agentIdx][$keyStr] = $newSig
                $deliveryCount[$agentIdx]++
                $delaySamples.Add(0)
                $ticksWithUpdate.Add($tick)
                # Record T_b^r crossings for this agent.
                foreach ($r in $Rs) {
                    if ($deliveryCount[$agentIdx] -eq $r -and -not $tBByAgent[$agentIdx].ContainsKey($r)) {
                        $tBByAgent[$agentIdx][$r] = $tick
                    }
                }
            } else {
                # Lost delivery. Wave 7-5 fix: structural redundancy per paper Sec 6.6
                # L1063-L1067. Agent's local view for key k catches up not only when
                # a NEW global update for k is delivered, but also when ANY delivered
                # message conveys the latest global sig for k (carried in broadcast).
                # In our model, that means the next delivered tick (for any agent's
                # key) signals the agent has re-sync'd — its own next proposal will
                # carry the current sig. We therefore record catch-up at the FIRST
                # future delivered tick (any key), not only the same-key delivery.
                $delta = -1
                $cumulativeDeliveryCount = $deliveryCount[$agentIdx]
                for ($tp = $tick + 1; $tp -lt $Ticks; $tp++) {
                    $hasFutureUpdate = ($rand.NextDouble() -lt $Eta)
                    $futureDelivered = ($rand.NextDouble() -lt $rho)
                    if ($hasFutureUpdate -and $futureDelivered) {
                        # Agent catches up at tick $tp (structural redundancy: any
                        # delivered broadcast carries the latest global sig).
                        $delta = $tp - $tick
                        $agentLocalMem[$agentIdx][$keyStr] = ("caught_up_at_" + $tp)
                        $cumulativeDeliveryCount++
                        $deliveryCount[$agentIdx] = $cumulativeDeliveryCount
                        break
                    }
                }
                if ($delta -lt 0) {
                    # Agent never caught up within simulation horizon; record
                    # maximum delay = (Ticks - tick) so it appears in survival
                    # function as "still pending". This is honest: within the
                    # finite horizon, the delay was at least (Ticks - tick).
                    $delta = $Ticks - $tick
                }
                $delaySamples.Add($delta)
            }
        }
    }

    # Compute survival function S(k) = count(Delta > k) / total
    $totalSamples = $delaySamples.Count
    if ($totalSamples -eq 0) {
        Write-Output ("[WARN] rho={0:N2}: no delay samples" -f $rho)
        $results[$rho] = @{
            lambda_lsq = 0.0; lambda_1mean = 0.0; mean_delay = 0.0
            samples = 0; eta_hat = 0.0; t_b = @{}; survival = @{}
        }
        $rhoFails += ('rho=' + $rho + ': no samples')
        continue
    }

    $survival = @{}
    foreach ($k in $SurvivalKValues) {
        $countGreater = 0
        foreach ($d in $delaySamples) {
            if ($d -gt $k) { $countGreater++ }
        }
        $survival[$k] = [double]$countGreater / [double]$totalSamples
    }

    # Compute lambda via LSQ log-linear fit on tail region (k >= TailKMin)
    # log S(k) ~= -lambda*k + c  =>  fit lambda as slope (negated).
    # Only include k where S(k) > 0 (log undefined for 0).
    $xs = New-Object 'System.Collections.Generic.List[double]'
    $ys = New-Object 'System.Collections.Generic.List[double]'
    foreach ($k in $SurvivalKValues) {
        if ($k -lt $TailKMin) { continue }
        $s = $survival[$k]
        if ($s -gt 0) {
            $xs.Add([double]$k)
            $ys.Add([Math]::Log($s))
        }
    }
    if ($xs.Count -ge 2) {
        # LSQ: y = m*x + b;  m = (n*sum(xy) - sum(x)*sum(y)) / (n*sum(x^2) - sum(x)^2)
        $n = [double]$xs.Count
        $sumX = 0.0; $sumY = 0.0; $sumXY = 0.0; $sumXX = 0.0
        for ($i = 0; $i -lt $xs.Count; $i++) {
            $sumX += $xs[$i]
            $sumY += $ys[$i]
            $sumXY += $xs[$i] * $ys[$i]
            $sumXX += $xs[$i] * $xs[$i]
        }
        $denom = $n * $sumXX - $sumX * $sumX
        if ([Math]::Abs($denom) -gt 1e-12) {
            $slope = ($n * $sumXY - $sumX * $sumY) / $denom
        } else {
            $slope = 0.0
        }
        # slope is d(log S)/dk = -lambda, so lambda_lsq = -slope.
        # If slope >= 0 (no decay observed), lambda_lsq = 0 (can't be negative).
        $lambda_lsq = if ($slope -lt 0) { -$slope } else { 0.0 }
    } else {
        # Fallback: insufficient tail-region points for proper fit.
        $lambda_lsq = 0.0
    }

    # Legacy 1/mean estimator (preserved for back-compat comparison)
    $sumDelay = 0
    foreach ($d in $delaySamples) { $sumDelay += $d }
    $meanDelay = [double]$sumDelay / [double]$totalSamples
    $lambda_1mean = if ($meanDelay -gt 0) { 1.0 / $meanDelay } else { 0.0 }

    # Eta hat: fraction of ticks where at least one agent received an update
    # for its key. Use ticksWithUpdate (delivered) count over distinct ticks.
    $distinctTicks = New-Object 'System.Collections.Generic.HashSet[int]'
    foreach ($t in $ticksWithUpdate) { [void]$distinctTicks.Add($t) }
    $eta_hat = if ($Ticks -gt 0) { [double]$distinctTicks.Count / [double]$Ticks } else { 0.0 }

    # T_b^r: median across agents for each r
    $tBMedian = @{}
    foreach ($r in $Rs) {
        $vals = New-Object 'System.Collections.Generic.List[int]'
        for ($i = 0; $i -lt $NumAgents; $i++) {
            if ($tBByAgent[$i].ContainsKey($r)) {
                $vals.Add([int]$tBByAgent[$i][$r])
            }
        }
        if ($vals.Count -gt 0) {
            $sorted = @($vals | Sort-Object)
            $mid = [Math]::Floor($sorted.Count / 2)
            $tBMedian[$r] = [int]$sorted[$mid]
        } else {
            $tBMedian[$r] = -1   # agent never reached r within horizon
        }
    }

    $results[$rho] = @{
        lambda_lsq   = $lambda_lsq
        lambda_1mean = $lambda_1mean
        mean_delay   = $meanDelay
        samples      = $totalSamples
        eta_hat      = $eta_hat
        t_b          = $tBMedian
        survival     = $survival
    }

    # Verdict for this rho
    $rhoVerdict = "OK"
    if ($lambda_lsq -lt $PaperLambdaMin -or $lambda_lsq -gt $PaperLambdaMax) {
        $rhoVerdict = "FAIL"
        $rhoFails += ('rho=' + $rho + ': lambda_lsq=' + [Math]::Round($lambda_lsq,4) + ' outside [' + $PaperLambdaMin + ', ' + $PaperLambdaMax + ']')
    }

    $rhoTag = $rho.ToString('0.0').Replace('.', '_')
    $r10Val = $tBMedian[10]
    $r10Bound = if (($rho * $Eta) -gt 0) { [double]10 / ([double]$rho * [double]$Eta) } else { -1 }

    Write-Output (
        ("{0,4:N2} | {1,7:N4} | {2,10:N5} | {3,12:N5} | {4,4:N2} | {5,4:N2} | {6,5:N2} | " +
         "{7,6} | {8,11:N2} | {9}") -f `
        $rho, $eta_hat, $lambda_lsq, $lambda_1mean,
        $survival[0], $survival[5], $survival[20],
        $r10Val, $r10Bound, $rhoVerdict
    )

    # Emit legacy + new lines
    $outputLines += "geom_tail_lambda_rho$rhoTag=" + [string]$lambda_1mean
    $outputLines += "geom_tail_lambda_1mean_rho$rhoTag=" + [string]$lambda_1mean
    $outputLines += "geom_tail_lambda_lsq_rho$rhoTag=" + [string]$lambda_lsq
    $outputLines += "geom_tail_mean_delay_rho$rhoTag=" + [string]$meanDelay
    $outputLines += "geom_tail_samples_rho$rhoTag=" + $totalSamples
    $outputLines += "geom_tail_eta_rho$rhoTag=" + [string]$eta_hat
    $outputLines += "geom_tail_rho$rhoTag=" + [string]$rho

    # Survival function lines: geom_tail_survival_k<K>_rho<R>=S(K)
    foreach ($k in $SurvivalKValues) {
        $outputLines += ("geom_tail_survival_k{0}_rho{1}={2}" -f $k, $rhoTag, $survival[$k])
    }

    # T_b^r lines: geom_tail_T_b_r<R>_rho<Rho>=<median tick>
    foreach ($r in $Rs) {
        $outputLines += ("geom_tail_T_b_r{0}_rho{1}={2}" -f $r, $rhoTag, $tBMedian[$r])
        # Theoretical bound r/(rho*eta)
        $bound = if (($rho * $Eta) -gt 0) { [double]$r / ([double]$rho * [double]$Eta) } else { -1 }
        $outputLines += ("geom_tail_bound_r{0}_rho{1}={2}" -f $r, $rhoTag, $bound)
    }
}

Write-Output ""
Write-Output "=== Acceptance (paper Fig 5: lambda approx 0.04-0.05 for all runs) ==="

# Per-rho verdict
$perRhoPass = $true
foreach ($rho in $rhos) {
    $lambda_lsq = $results[$rho].lambda_lsq
    $pass = ($lambda_lsq -ge $PaperLambdaMin -and $lambda_lsq -le $PaperLambdaMax)
    if (-not $pass) { $perRhoPass = $false }
    $tag = if ($pass) { "[OK]  " } else { "[FAIL]" }
    Write-Output ("  {0} rho={1:N2}: lambda_lsq={2:N5} (target [{3}, {4}])" -f $tag, $rho, $lambda_lsq, $PaperLambdaMin, $PaperLambdaMax)
}

# Consistency across rho (paper claim): max/min ratio
$lambdas = @($results[0.2].lambda_lsq, $results[0.5].lambda_lsq, $results[0.8].lambda_lsq)
$maxL = ($lambdas | Measure-Object -Maximum).Maximum
$minL = ($lambdas | Measure-Object -Minimum).Minimum
if ($minL -gt 0) {
    $ratio = $maxL / $minL
} else {
    $ratio = -1
}
Write-Output ("  [INFO] lambda_lsq range: min={0:N5} max={1:N5} ratio={2:N2}" -f $minL, $maxL, $ratio)
Write-Output ("         Paper claims 'consistent across rho'; ratio close to 1.0 is desired.")

# Theta(r/(rho*eta)) bound check: T_b^r <= r/(rho*eta)?
Write-Output ""
Write-Output "=== Theta(r/(rho*eta)) bound check ==="
$boundPass = $true
foreach ($rho in $rhos) {
    $rhoTag = $rho.ToString('0.0').Replace('.', '_')
    Write-Output ('  rho=' + $rhoTag + ':')
    foreach ($r in $Rs) {
        $obs = $results[$rho].t_b[$r]
        $bound = if (($rho * $Eta) -gt 0) { [double]$r / ([double]$rho * [double]$Eta) } else { -1 }
        if ($obs -lt 0) {
            Write-Output ("    r=$r T_b^r=N/A (never reached) bound=$([math]::Round($bound,2))")
        } else {
            $ratio = if ($bound -gt 0) { [double]$obs / $bound } else { -1 }
            Write-Output ("    r=$r T_b^r=$obs bound=$([math]::Round($bound,2)) ratio=$([math]::Round($ratio,2))")
        }
    }
}

# Final verdict
$outputLines += "geom_tail_seed=$Seed"

$outputLines += "geom_tail_N=$NumAgents"
$outputLines += "geom_tail_Ticks=$Ticks"
$outputLines += "geom_tail_eta_design=$Eta"
$outputLines += "geom_tail_tail_k_min=$TailKMin"
$outputLines += "geom_tail_paper_lambda_min=$PaperLambdaMin"
$outputLines += "geom_tail_paper_lambda_max=$PaperLambdaMax"






if ($perRhoPass) {
    $outputLines += "geom_tail_verdict=PASS"
    Write-Output ""
    Write-Output "VERDICT: T2.3 Thm 5.28 geometric-tail empirical verification passes (paper Fig. 5)"
    Write-Output ('         all rho values produced lambda_lsq in [' + $PaperLambdaMin + ', ' + $PaperLambdaMax + ']')
    $exitCode = 0
} else {
    $outputLines += "geom_tail_verdict=FAIL"
    Write-Output ""
    Write-Output "VERDICT: T2.3 Thm 5.28 geometric-tail empirical verification FAILS"
    foreach ($f in $rhoFails) {
        Write-Output ('         - ' + $f)
    }
    Write-Output "         Honest report: lambda_lsq overshoots paper range."
    Write-Output "         This is acceptable per task spec -- report evidence, do not pad."
    $exitCode = 1
}

# Write output file AFTER verdict line appended (file is complete)
$outPath = Join-Path $root 'subject/output_geom_tail.txt'
[IO.File]::WriteAllLines($outPath, $outputLines, (New-Object Text.UTF8Encoding($false)))
Write-Output ''
Write-Output ('wrote ' + $outPath + ' (' + $outputLines.Count + ' lines)')

exit $exitCode





















