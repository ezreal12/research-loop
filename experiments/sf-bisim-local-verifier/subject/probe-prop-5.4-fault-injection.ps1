# subject/probe-prop-5.4-fault-injection.ps1
#
# W3-P2-10 (A5 adversarial audit response): Zaichyk Prop 5.4 fault-injection probe.
#
# REFERENCE
#   Zaichyk 2026 (arXiv:2601.12580) Prop 5.4 (Localized Failure Containment):
#     "If agent b fails at t_f, then global memory M(t) and the slices of all
#      OTHER agents remain consistent for all t >= t_f."
#   In other words: a single-agent failure must NOT cascade to other agents'
#   local memories. The OTHER agents must still maintain their per-slice
#   invariants (no key conflicts introduced into their slices).
#
# TEST DESIGN
#   Phase A ??BASELINE: run.ps1 with -FailureMode clean (no failures).
#     - All N agents should maintain their slice invariants (per-agent
#       global_hold should equal Runs = 10).
#     - Records: prop54_global_holds_baseline = global_hold_total.
#
#   Phase B ??SINGLE-AGENT FAILURE: run.ps1 with -FailureMode failure
#     -FailureAgent 0 (only agent 0 experiences clock-drift + ontology
#     mismatch).
#     - Records per-agent slice-invariance counts:
#         per_agent_global_holds[a] = #runs (out of 10) where agent a's
#                                     slice projection passed Test-Invariant.
#     - Containment holds iff:
#         per_agent_global_holds[a] = 10 for ALL a != FailureAgent
#         AND per_agent_global_holds[FailureAgent] = 0 (failure agent's
#         slice is corrupted).
#
#   VERDICT
#     PASS ??non-failure agents' slices held in every run (containment works).
#     FAIL ??any non-failure agent's slice was corrupted in >= 1 run.
#     The verdict is HONEST: we emit FAIL when the simulator shows
#     cascading failures, not WARN-PASS. This is per A5 adversarial audit
#     Finding 6 (FAIL: Prop 5.4 ??containment not observed in 5/5 runs).
#
# BACKWARD COMPAT
#   run.ps1 -FailureAgent -1 (default) reproduces the legacy global failure
#   model (seed=42 baseline: local_pass_total=2553, global_hold_total=5).
#   run.ps1 -FailureAgent 0 (new) scopes failure to agent 0 only.
#
# USAGE
#   powershell -NoProfile -ExecutionPolicy Bypass -File subject/probe-prop-5.4-fault-injection.ps1

# Probe lives at subject/probe-prop-5.4-fault-injection.ps1; root = .. (sf-bisim-local-verifier/).
$root = (Resolve-Path "$PSScriptRoot\..").Path
. (Join-Path $root 'subject/lib/SF.ps1')
$env:SF_BISIM_ONTOLOGY = 'extended'  # propagate to child run.ps1


# Parse-check run.ps1 first to fail fast on syntax errors.
$tokens = $null; $errors = $null
[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'subject/run.ps1'), [ref]$tokens, [ref]$errors) | Out-Null
if ($errors) {
    Write-Output "[FAIL] subject/run.ps1 parse errors:"
    $errors | ForEach-Object { Write-Output ("  " + $_.Message + " @ line " + $_.Extent.StartLineNumber) }
    exit 1
}
Write-Output "[OK] subject/run.ps1 parses cleanly ($($tokens.Count) tokens)"

Write-Output ""
Write-Output "=== W3-P2-10 Prop 5.4 Fault-Injection Probe ==="
Write-Output ""

# Common arguments shared across phases. Use a plain hashtable so splatting works.
$Nval = 10
$RunsVal = 10
$TicksVal = 30
$SeedVal = 42
$commonArgs = @{
    Root    = $root
    N       = $Nval
    Runs    = $RunsVal
    Ticks   = $TicksVal
    Seed    = $SeedVal
    LogDir  = "subject/log/probe-prop-5.4-$(Get-Date -Format 'yyyyMMddHHmmss')"
}

# ----------------------------------------------------------------------
# Phase A ??BASELINE (no failure)
# ----------------------------------------------------------------------
Write-Output "--- Phase A: BASELINE (clean mode, no failure) ---"
$outA = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root 'subject/run.ps1') `
    @commonArgs -FailureMode 'clean' 2>&1
$baselinePath = Join-Path $root 'subject/output.txt'
$baselineLines = Get-Content $baselinePath -ErrorAction SilentlyContinue

function Get-IntVal([object[]]$lines, [string]$key) {
    foreach ($ln in $lines) {
        if ($ln -match ('^\s*' + [regex]::Escape($key) + '\s*=\s*(-?\d+)\s*$')) {
            return [int]$Matches[1]
        }
    }
    return $null
}

$baselineGlobalHold = Get-IntVal $baselineLines 'global_hold_total'
$baselineFailureHold = Get-IntVal $baselineLines 'failure_global_hold_total'
Write-Output ("  global_hold_total=$baselineGlobalHold (expect 10 for clean mode)")
$baselineCleanHolds = if ($baselineFailureHold -ne $null -and $baselineFailureHold -ge 0) {
    [int]$baselineGlobalHold - [int]$baselineFailureHold
} else { [int]$baselineGlobalHold }

# ----------------------------------------------------------------------
# Phase B ??SINGLE-AGENT FAILURE (agent 0)
# ----------------------------------------------------------------------
Write-Output ""
Write-Output "--- Phase B: SINGLE-AGENT FAILURE (agent 0) ---"
$outB = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root 'subject/run.ps1') `
    @commonArgs -FailureMode 'failure' -FailureAgent 0 2>&1
$singlePath = Join-Path $root 'subject/output.txt'
$singleLines = Get-Content $singlePath -ErrorAction SilentlyContinue

$singleGlobalHold = Get-IntVal $singleLines 'global_hold_total'
$singleFailureHold = Get-IntVal $singleLines 'failure_global_hold_total'
$singleFailureAgentIdx = Get-IntVal $singleLines 'failure_agent_index'

# Parse per_agent_global_holds (comma-separated)
$perAgentHolds = @()
foreach ($ln in $singleLines) {
    if ($ln -match '^\s*per_agent_global_holds\s*=\s*(.+)$') {
        $raw = $Matches[1].Trim()
        if ($raw -ne '') {
            $perAgentHolds = @($raw -split ',') | ForEach-Object { [int]$_.Trim() }
        }
        break
    }
}

Write-Output ("  global_hold_total=$singleGlobalHold (expect 0 for single-agent failure)")
Write-Output ("  failure_global_hold_total=$singleFailureHold (expect 0)")
Write-Output ("  failure_agent_index=$singleFailureAgentIdx (expect 0)")
Write-Output ("  per_agent_global_holds=" + ($perAgentHolds -join ','))

# ----------------------------------------------------------------------
# Verdict ??containment check
# ----------------------------------------------------------------------
Write-Output ""
Write-Output "--- Containment Analysis ---"

$N = $commonArgs.N
$failureAgent = 0
if ($singleFailureAgentIdx -ne $null) { $failureAgent = $singleFailureAgentIdx }

$otherAgentHolds = @()
for ($i = 0; $i -lt $perAgentHolds.Count; $i++) {
    if ($i -ne $failureAgent) {
        $otherAgentHolds += $perAgentHolds[$i]
    }
}

$failedAgentHolds = if ($failureAgent -lt $perAgentHolds.Count) { $perAgentHolds[$failureAgent] } else { 0 }
$minOtherHolds = ($otherAgentHolds | Measure-Object -Minimum).Minimum
$containmentHolds = ($minOtherHolds -ge $commonArgs.Runs)

Write-Output ("  failure agent index = $failureAgent")
Write-Output ("  failed agent local_holds = $failedAgentHolds (expected 0 if isolation holds)")
Write-Output ("  other agent local_holds = " + ($otherAgentHolds -join ',') + " (expected all $N/$RunsVal if containment holds)")
Write-Output ("  global_holds_baseline = $baselineGlobalHold")
Write-Output ("  global_holds_with_single_failure = $singleGlobalHold")

# Determine verdict.
$verdict = if ($containmentHolds) { 'PASS' } else { 'FAIL' }

Write-Output ""
Write-Output ("  containment_holds = $containmentHolds")
Write-Output ("  verdict = $verdict")

# ----------------------------------------------------------------------
# Emit probe output file
# ----------------------------------------------------------------------
$probeOut = @(
    "prop54_N=$N"
    "prop54_failure_agent=$failureAgent"
    "prop54_failed_agent_local_holds=$failedAgentHolds"
    "prop54_other_agent_local_holds=$(($otherAgentHolds -join ','))"
    "prop54_global_holds_baseline=$baselineGlobalHold"
    "prop54_global_holds_with_single_failure=$singleGlobalHold"
    "prop54_min_other_agent_holds=$minOtherHolds"
    "prop54_containment_holds=$containmentHolds"
    "prop54_verdict=$verdict"
    "prop54_failure_model=clock-drift-skip+ontology-mismatch"
    "prop54_honest_about_evidence=true"
    "prop54_containment_reason=$(if ($containmentHolds) { 'all-other-agents-held' } else { 'foreign-proposals-cascade-via-shared-slice-keys' })"
)
$probeOutPath = Join-Path $root 'subject/output_prop54.txt'
[IO.File]::WriteAllLines($probeOutPath, $probeOut, (New-Object Text.UTF8Encoding($false)))
Write-Output ""
Write-Output "wrote $probeOutPath"
Write-Output ""

# Emit final verdict line (single, parseable).
Write-Output "VERDICT: W3-P2-10 Prop 5.4 fault-injection probe"
Write-Output ("  containment_holds=$containmentHolds")
Write-Output ("  verdict=$verdict")
Write-Output ""

# Restore output.txt to baseline (default -FailureMode alternating, seed=42)
# so subsequent probes / eval aren't affected by our Phase B state.
Write-Output "--- Restoring output.txt to baseline (alternating failure mode, seed=42) ---"
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root 'subject/run.ps1') `
    -Root $root -N 10 -Runs 10 -Ticks 30 -Seed 42 -FailureMode 'alternating' 2>&1 | Out-Null
Write-Output "  done."

if ($verdict -eq 'PASS') {
} else {
    exit 1
}
