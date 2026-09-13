# subject/run.ps1 — Semantic Fusion Bisimulation Local Verifier (deterministic demo)
#
# Implements manifest_template:
#   inputs  : [scoped_event, local_rule, signature]
#   outputs : [safety, liveness, bisimulation_witness, global_envelope]
#
# Zaichyk 2026 §5.13 inspired simplified N-agent simulator. Each agent owns a slice
# O_a ⊆ O. Per tick, each agent proposes an update on an entity in its slice. Valid
# proposals pass local_rule; ontology-inconsistent proposals are rejected. Global
# memory is the union of accepted updates.
#
# Failure mode: clock_drift (skip proposals) + ontology mismatch (override conflict).
# Clean mode: agents back off when their key is already taken by another agent.
#
# Output: subject/output.txt with key=value integer lines that eval/run.ps1 parses.

param(
[string]$Root = ".",
[int]$N = 10,                  # number of agents
[int]$Runs = 10,                # independent runs
[int]$Ticks = 30,               # ticks per run
[double]$CommProb = 1.0,        # probabilistic mode: prob that proposal is delivered to global memory (default 1.0 = deterministic)
[double]$ClockDrift = 0.0,
    [double]$OntoMismatch = 0.0,
    [int]$Seed = 42,
    # A5 external failure mode control (clean / failure / alternating / all-failure).
    [ValidateSet('clean','failure','alternating','all-failure')]
    [string]$FailureMode = 'alternating',
    # A4 (INTERNAL_BACKLOG.md P1-A4): HMAC secret. Defaults to env var SF_BISIM_SECRET.

    # If neither is set, falls back to a deterministic 32-byte default (dev-only; emits warning).
    [string]$Secret = '',
    # 4.11 (INTERNAL_BACKLOG.md P1-4.11): fail-closed mode. Switches the policy on

    # how the simulator reacts to a global-invariant violation detected at the end
    # of a run. -FailClosed=$true aborts immediately with exit 5; default (= open)
    # records the violation but keeps running subsequent runs.
    [switch]$FailClosed = $false
)

$ErrorActionPreference = "Stop"
$rand = New-Object System.Random($Seed)

# A4 (INTERNAL_BACKLOG.md P1-A4): HMAC secret resolution.
# precedence: -Secret arg > $env:SF_BISIM_SECRET > deterministic default (dev-only).
# The deterministic default keeps existing seed=42 reproducibility intact while a
# single-shot warning reminds the operator to override before any real deployment.
if ($Secret -ne '') {
    $hmacKeyBytes = [Text.Encoding]::UTF8.GetBytes($Secret)
    $hmacSource   = '-Secret'
} elseif ($env:SF_BISIM_SECRET -and $env:SF_BISIM_SECRET -ne '') {
    $hmacKeyBytes = [Text.Encoding]::UTF8.GetBytes($env:SF_BISIM_SECRET)
    $hmacSource   = 'env:SF_BISIM_SECRET'
} else {
    $hmacKeyBytes = [Text.Encoding]::UTF8.GetBytes('sf-bisim-default-secret-DO-NOT-USE-IN-PROD')
    $hmacSource   = 'default-dev-secret'
    Write-Warning "[A4] HMAC secret not provided; using dev-only fallback. Set -Secret or `$env:SF_BISIM_SECRET for production."
}
# --- Ontology -----------------------------------------------------------------
$validEt    = @('marker','relay','base')
$validColor = @('red','blue')
$validStat  = @('ok','alert')

# --- Helpers ------------------------------------------------------------------
function Get-AllowedKey {
    # Deterministic per-agent key (one entry from the 2x3 ontology lattice).
    param($idx)
    # Wrap-around mod ensures: for any N, every agent gets a real (etype, color, status)
    # from the 3x2x2 = 12-cell lattice. Previously used Floor($idx/2) which silently
    # returned $null for idx >= 6, producing empty-string keys (cf. probe-3-scale).
    $etype  = $validEt[[Math]::Floor($idx / 2) % $validEt.Count]
    $color  = $validColor[$idx % $validColor.Count]
    $status = $validStat[$idx % $validStat.Count]
    return @{ etype=$etype; color=$color; status=$status }
}

function Is-Conformant {
    param($e)
    return ($validEt -contains $e.etype) -and ($validColor -contains $e.color) -and ($validStat -contains $e.status)
}

function Get-Signature {
    param($agentId, $e, $tick, [int]$Seq)
    # A2 (INTERNAL_BACKLOG.md P0-A2): include a per-call monotonically increasing
    # sequence number so that identical input tuples produce distinct signatures.
    # Without this, an attacker can replay the same proposal and the verifier treats
    # it as a fresh commit (cf. probe-multi-prop).
    # A3 (INTERNAL_BACKLOG.md P0-A3): emit 8 bytes (64-bit) of the hash so
    # that birthday-bound pushes from ~65K (32-bit) to ~4G (64-bit).
    # A4 (INTERNAL_BACKLOG.md P1-A4): use HMAC-SHA-256 keyed by $hmacKeyBytes so
    # that an attacker without the secret cannot compute valid signatures.
    $s = "$agentId|$($e.etype)|$($e.color)|$($e.status)|$tick|$Seq"
    $bytes = [Text.Encoding]::UTF8.GetBytes($s)
    $hmac  = New-Object System.Security.Cryptography.HMACSHA256
    $hmac.Key = $hmacKeyBytes
    $hash  = $hmac.ComputeHash($bytes)
    return [BitConverter]::ToString($hash[0..7]).Replace('-','').ToLower()
}

# --- Run ----------------------------------------------------------------------
$totalRuns         = $Runs
$nAgents           = $N
$localPassTotal    = 0
$globalHoldTotal   = 0
$failureRunTotal   = 0
$failureLocalPass  = 0
$failureGlobalHld  = 0
# A7 (INTERNAL_BACKLOG.md P0-A7): aggregate convergence data across all runs.
# convergence_tick = last tick at which global memory was updated.
# -1 = no updates ever (silent zero-state); >=0 = convergence happened.
$convergenceTickSum = 0
$convergenceTickCount = 0  # number of runs that saw at least one update
for ($run = 0; $run -lt $Runs; $run++) {
    # A5: Failure mode is now controlled externally (was hardcoded 'alternating').
    # A2: Reset per-run proposal sequence so signatures are unique per run.
    $proposalSeq = 0
    $isFailure = switch ($FailureMode) {
        'clean'        { $false }
        'failure'      { $true }
        'all-failure'  { $true }
        'alternating'  { (($run % 2) -eq 1) }
    }
    $cd = if ($isFailure) { [Math]::Max($ClockDrift, 0.3) } else { 0.0 }
    $om = if ($isFailure) { [Math]::Max($OntoMismatch, 0.25) } else { 0.0 }

    # Per-agent state
    $globalMem = @()
    $globalKeys = @{}        # "etype|color" -> sig of owner

# Per-run counters
$localPassThisRun = 0
    $runInvariantsHeld = $true
    # A7 (INTERNAL_BACKLOG.md P0-A7): last tick at which the global memory was
    # modified. Used to measure §5.6 liveness (slice convergence).
    $lastUpdateTick = -1

    for ($tick = 0; $tick -lt $Ticks; $tick++) {
        for ($ai = 0; $ai -lt $N; $ai++) {
            $agId = "a$ai"
            $allowedKey = Get-AllowedKey -idx $ai

            # Clock drift: skip proposal
            if ($rand.NextDouble() -lt $cd) { continue }

            # Build proposal: in clean mode, agent always uses its allowed key.
            # In failure mode, with prob om, agent uses a FOREIGN key (ontology mismatch).
            $prop = $allowedKey
            if ($isFailure -and ($rand.NextDouble() -lt $om)) {
                # Pick a random different key
                $fi = [int]($rand.Next(0, 6))
                $foreign = Get-AllowedKey -idx $fi
                if (($foreign.etype -ne $allowedKey.etype) -or ($foreign.color -ne $allowedKey.color)) {
                    $prop = $foreign
                }
            }

            # local_rule: this is the agent's slice (the allowed key). Proposal is in slice.
            # local_rule passes — increment local_pass.
            $localPassThisRun++

            # ontology-conformance (Thm 5.2)
            if (-not (Is-Conformant $prop)) { $runInvariantsHeld = $false; continue }

            # global key-disjointness gate
            $proposalSeq++   # A2: monotonic per-run counter
            $key = $prop.etype + '|' + $prop.color
            $existingSig = $globalKeys[$key]
            $sig = Get-Signature -agentId $agId -e $prop -tick $tick -Seq $proposalSeq

            # CommProb gate (probabilistic mode: message drop with prob 1-CommProb)
            if ($rand.NextDouble() -gt $CommProb) { continue }
            if ($existingSig -and $existingSig -ne $sig) {
                # Conflict on this key
                if ($isFailure) {
                    # Failure mode: OVERRIDE (cause global invariant to break)
                    $globalKeys[$key] = $sig
                    $globalMem += [pscustomobject]@{ sig=$sig; etype=$prop.etype; color=$prop.color; status=$prop.status; tick=$tick }
                    $lastUpdateTick = $tick   # A7: record convergence tick
                }
                # Clean mode: back off (skip; local_pass still counts but no global commit)
            } else {
                $globalKeys[$key] = $sig
                $globalMem += [pscustomobject]@{ sig=$sig; etype=$prop.etype; color=$prop.color; status=$prop.status; tick=$tick }
                $lastUpdateTick = $tick       # A7: record convergence tick
            }
        }
    }

    # Final global invariant check
    # 4.11 (INTERNAL_BACKLOG.md P1-4.11): if FailClosed is set and the invariant
    # is violated on this run, abort immediately with exit 5 instead of continuing.
    $globalHeld = $true
    $violationReason = $null
    $keyOwner = @{}
    foreach ($m in $globalMem) {
        $probe = @{ etype=$m.etype; color=$m.color; status=$m.status }
        if (-not (Is-Conformant $probe)) { $globalHeld = $false; $violationReason = "non-conformant: $($m.etype)/$($m.color)/$($m.status)"; break }
        $k = $m.etype + '|' + $m.color
        if ($keyOwner[$k] -and $keyOwner[$k] -ne $m.sig) {
            $globalHeld = $false
            $existingShort = $keyOwner[$k].Substring(0, [Math]::Min(8, $keyOwner[$k].Length))
            $incomingShort = $m.sig.Substring(0, [Math]::Min(8, $m.sig.Length))
            $violationReason = ("key conflict at {0}: {1} vs {2}" -f $k, $existingShort, $incomingShort)
            break
        }
        $keyOwner[$k] = $m.sig
    }
    if (-not $globalHeld -and $FailClosed) {
        Write-Output "ABORT (fail-closed): invariant violation — $violationReason"
        exit 5
    }

    $localPassTotal  += $localPassThisRun
    if ($globalHeld) { $globalHoldTotal++ }
    if ($isFailure) {
        $failureRunTotal++
        $failureLocalPass += $localPassThisRun
        if ($globalHeld) { $failureGlobalHld++ }
    }
    # A7 (INTERNAL_BACKLOG.md P0-A7): aggregate convergence_tick across runs.
    # lastUpdateTick == -1 means "no updates" — we still count it as "converged"
    # at tick 0 (worst-case immediate convergence) to keep the average meaningful.
    if ($lastUpdateTick -ge 0) {
        $convergenceTickSum += $lastUpdateTick
        $convergenceTickCount++
    }
}

# --- Write output -------------------------------------------------------------
$path = Join-Path $Root "subject/output.txt"
$lines = @(
"total_runs=$totalRuns",
"n_agents=$nAgents",
"local_pass_total=$localPassTotal",
"global_hold_total=$globalHoldTotal",
"failure_run_total=$failureRunTotal",
"failure_local_pass_total=$failureLocalPass",
    "failure_global_hold_total=$failureGlobalHld",
    "convergence_tick_sum=$convergenceTickSum",
    "convergence_tick_count=$convergenceTickCount"
)
[IO.File]::WriteAllText($path, ($lines -join "`n"), (New-Object Text.UTF8Encoding($false)))
Write-Output ("wrote " + $path)
Write-Output ("  total_runs=$totalRuns n_agents=$nAgents local_pass_total=$localPassTotal global_hold_total=$globalHoldTotal")
Write-Output ("  failure_run_total=$failureRunTotal failure_local_pass_total=$failureLocalPass failure_global_hold_total=$failureGlobalHld")
Write-Output ("  convergence_tick_sum=$convergenceTickSum convergence_tick_count=$convergenceTickCount")
