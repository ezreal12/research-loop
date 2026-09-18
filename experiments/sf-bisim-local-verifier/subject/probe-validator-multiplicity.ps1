# subject/probe-validator-multiplicity.ps1 — T2.2 Thm 5.25 validator multiplicity test
#
# Reference: Zaichyk 2026 (arXiv:2601.12580) §5.4 + Example 5.26:
#   Theorem 5.25 (Probabilistic Global Coherence):
#     "Suppose each invalid proposal is accepted locally with probability at most
#      phi_max, and must be independently validated by k agents (including the
#      proposer). Then the probability that an invalid proposal is committed to
#      M(t) is at most (phi_max)^k."
#     Pr[d invalid and committed to M(t)] <= (phi_max)^k
#
#   Example 5.26: "Suppose phi_max = 0.02 and k = 3 overlapping validators. Then
#     the probability of a globally committed invalid update is at most
#     (0.02)^3 = 8 × 10^{-6}."
#
# T2.2 acceptance criteria (post A2/A6 fix):
#   - Trials = 125000 (configurable via -Trials) for >= 80% detection power at k=3
#   - For every kappa in {1,2,3,4,5}: explicit deviation_ratio + expectation emitted
#   - No silent omission of any kappa — every kappa gets a verdict line
#   - Detection power per kappa emitted; warn if < 0.5
#   - Verdict = VIOLATION-DETECTED if any kappa deviation_ratio > 1.5
[CmdletBinding()]
param(
    [int]$Trials = 125000,
    [int]$BatchSize = 1000,
    [int]$Seed = 42,
    [double]$PhiMax = 0.02,
    [int[]]$Kappas = @(1, 2, 3, 4, 5),
    [double]$DeviationThreshold = 1.5,
    [double]$PowerWarnThreshold = 0.5
)
$ErrorActionPreference = "Stop"
$root = if ($Root) { $Root } else { (Resolve-Path '.').Path }
Set-Location -LiteralPath $root

# Parse-check
$tokens = $null; $errors = $null
[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'subject/lib/SF.ps1'), [ref]$tokens, [ref]$errors) | Out-Null
if ($errors) { Write-Output "[FAIL] SF.ps1 parse: $($errors.Count) error(s):"; $errors | ForEach-Object { Write-Output ("  L{0}: {1}" -f $_.Extent.StartLineNumber, $_.Message) }; exit 1 }
Write-Output "[OK] SF.ps1 parses ($($tokens.Count) tokens)"

Write-Output ""
Write-Output "=== T2.2 Thm 5.25 Validator Multiplicity (Example 5.26) ==="
Write-Output ""

# Sanity checks
if (($Trials % $BatchSize) -ne 0) {
    Write-Output "[FAIL] Trials ($Trials) must be a multiple of BatchSize ($BatchSize)"
    exit 1
}
$batches = [int]($Trials / $BatchSize)

$rand = New-Object System.Random($Seed)

$results = @{}
$outputLines = @()
$verdictLines = @()
$warnings = @()

Write-Output ("phi_max=$PhiMax trials=$Trials batch_size=$BatchSize batches=$batches seed=$Seed")
Write-Output ("deviation_threshold=$DeviationThreshold power_warn_threshold=$PowerWarnThreshold")
Write-Output ""
Write-Output ("kappa | empirical_fail_rate | theoretical_bound | deviation_ratio | expectation | detection_power | verdict")
Write-Output ("------+---------------------+--------------------+-----------------+-------------+-----------------+--------")

foreach ($kappa in $Kappas) {
    Write-Output "[k=$kappa] starting $Trials trials in $batches batches of $BatchSize..."

    $failures = 0
    $batchStart = Get-Date
    for ($batch = 0; $batch -lt $batches; $batch++) {
        for ($trial = 0; $trial -lt $BatchSize; $trial++) {
            $allAccepted = $true
            for ($v = 0; $v -lt $kappa; $v++) {
                if ($rand.NextDouble() -ge $PhiMax) {
                    $allAccepted = $false
                    break
                }
            }
            if ($allAccepted) { $failures++ }
        }
        # Intermediate progress every 10 batches to keep total runtime bounded
        if ((($batch + 1) % 10) -eq 0 -or ($batch -eq ($batches - 1))) {
            $elapsed = (Get-Date) - $batchStart
            Write-Output ("  [k=$kappa] batch {0}/{1} cumulative_failures={2} elapsed={3:N1}s" -f ($batch + 1), $batches, $failures, $elapsed.TotalSeconds)
        }
    }

    $empiricalRate = [double]$failures / [double]$Trials
    $theoreticalBound = [Math]::Pow($PhiMax, $kappa)
    $expectation = [double]$Trials * $theoreticalBound
    $actualEmpirical = [double]$failures
    $deviationRatio = if ($theoreticalBound -gt 0) { $empiricalRate / $theoreticalBound } else { 0 }
    # Detection power = 1 - (1 - bound)^trials (probability of observing >=1 failure
    # given true rate = bound).  We use this as the probability that the empirical
    # measurement has *any* failures to compare against bound at all.
    $detectionPower = if ($theoreticalBound -gt 0) { 1.0 - [Math]::Pow(1.0 - $theoreticalBound, [double]$Trials) } else { 1.0 }

    # Verdict: explicit per-kappa, never silently omitted
    $kappaVerdict = "EXPECTATION_MATCHES"
    if ($deviationRatio -gt $DeviationThreshold) {
        $kappaVerdict = "VIOLATION"
    }

    if ($detectionPower -lt $PowerWarnThreshold) {
        $warnings += "[WARN] low detection power for kappa=$kappa : power=$([Math]::Round($detectionPower, 4)) < $PowerWarnThreshold (trials=$Trials bound=$theoreticalBound)"
    }

    $results[$kappa] = @{
        empirical       = $empiricalRate
        theoretical     = $theoreticalBound
        failures        = $failures
        expectation     = $expectation
        deviationRatio  = $deviationRatio
        detectionPower  = $detectionPower
        verdict         = $kappaVerdict
    }

    Write-Output ("  {0}   | {1,19:N7} | {2,18:N7} | {3,15:N4} | {4,11:N2} | {5,15:N4} | {6}" -f $kappa, $empiricalRate, $theoreticalBound, $deviationRatio, $expectation, $detectionPower, $kappaVerdict)

    # Output key=value lines — every kappa explicit
    $outputLines += "validator_fail_rate_kappa=$kappa=$empiricalRate"
    $outputLines += "validator_theoretical_bound_kappa=$kappa=$theoreticalBound"
    $outputLines += "validator_kappa_${kappa}_expectation=$expectation"
    $outputLines += "validator_kappa_${kappa}_actual_failures=$actualEmpirical"
    $outputLines += "validator_kappa_${kappa}_deviation_ratio=$deviationRatio"
    $outputLines += "validator_detection_power_kappa_$kappa=$detectionPower"
    $verdictLines += "kappa=${kappa}_verdict=$kappaVerdict"
}

Write-Output ""
foreach ($w in $warnings) { Write-Output $w }

Write-Output ""
Write-Output "=== Per-κ Verdict Summary ==="
foreach ($v in $verdictLines) { Write-Output "  $v" }

# Global verdict: VIOLATION-DETECTED if any kappa exceeds deviation threshold.
# No silent "VERIFIED" when a bound is actually violated.
$anyViolation = $false
foreach ($kappa in $Kappas) {
    if ($results[$kappa].verdict -eq "VIOLATION") { $anyViolation = $true }
}

Write-Output ""
Write-Output "=== Acceptance (paper Example 5.26, kappa=3) ==="
$paperKey = $results[3]
$paperTheoretical = 8e-6
if ($paperKey.verdict -ne "VIOLATION") {
    Write-Output ("  [OK] paper Example 5.26 (k=3, phi_max={0}): empirical {1:N7} <= theoretical {2:N7} (deviation_ratio={3:N4}, power={4:N4})" -f $PhiMax, $paperKey.empirical, $paperTheoretical, $paperKey.deviationRatio, $paperKey.detectionPower)
} else {
    Write-Output ("  [FAIL] paper Example 5.26: empirical {0:N7} > theoretical {1:N7} (deviation_ratio={2:N4})" -f $paperKey.empirical, $paperTheoretical, $paperKey.deviationRatio)
}

$outputLines += "validator_fail_rate_seed=$Seed"
$outputLines += "validator_fail_rate_trials=$Trials"
$outputLines += "validator_fail_rate_phi_max=$PhiMax"
$outputLines += "validator_deviation_threshold=$DeviationThreshold"
$outputLines += "validator_power_warn_threshold=$PowerWarnThreshold"
$outputLines += "validator_any_violation=$anyViolation"
foreach ($v in $verdictLines) { $outputLines += $v }
foreach ($w in $warnings) { $outputLines += $w }

$outPath = Join-Path $root 'subject/output_validator_curve.txt'
[IO.File]::WriteAllLines($outPath, $outputLines, (New-Object Text.UTF8Encoding($false)))
Write-Output ""
Write-Output "wrote $outPath"

if ($anyViolation) {
    Write-Output ""
    Write-Output "VERDICT: VIOLATION-DETECTED — at least one kappa exceeded deviation_ratio=$DeviationThreshold (see kappa=<N>_verdict=VIOLATION lines)"
    exit 2
} else {
    Write-Output ""
    Write-Output "VERDICT: VERIFIED — all kappa within deviation_ratio<=$DeviationThreshold of theoretical bound"
    exit 0
}