param([string]$Root=".")
# Score semantic-fusion bisim local verifier.
# Contract:
#   subject writes $Root/subject/output.txt with the following key=value lines
#   (one per line, integer values):
#     total_runs=<int>
#     n_agents=<int>
#     local_pass_total=<int>          # sum across runs of (#agents whose local rule passed)
#     global_hold_total=<int>         # #runs where global safety/liveness invariant held
#     failure_run_total=<int>         # #runs where failure-mode (clock drift / reorder / ontology mismatch) was injected
#     failure_local_pass_total=<int>  # sum across failure runs of local pass count
#     failure_global_hold_total=<int> # #failure runs where global invariant still held
#
# Metric (higher is better): "local?뭛lobal compositionality index"
#   clean_run_total   = totalRuns - failureRunTotal
#   clean_global_hold = globalHoldTotal - failureGlobalHld
#   clean_hold_rate   = clean_global_hold / max(clean_run_total, 1)   in [0,1]
#   failure_hold_rate = failure_global_hld / max(failure_run_total, 1) in [0,1]
#   base_metric       = clean_hold_rate * (1 - failure_hold_rate)     in [0,1]
#   Interpretation: 1.0 = clean fully holds AND failure fully breaks (perfect detection).
#                  0.0 = either clean breaks OR failure holds (no signal).
# Auxiliary:
#   aux_eq    = global_hold_total / total_runs                              (overall hold rate)
#   aux2_fail = 1 - (failure_global_hold_total / max(failure_run_total, 1)) (failure penalty)
#
# Emits (last line, single):
#   metric=<0..1>; aux=<0..1>; aux2=<0..1>
$ErrorActionPreference = "Stop"
$path = Join-Path $Root "subject/output.txt"
if (-not (Test-Path $path)) {
  Write-Output "metric=0; aux=0; aux2=0"
  exit 4
}

function Get-Int {
  param([object[]]$lines, [string]$k)
  foreach ($ln in $lines) {
    if ($ln -match ("^\s*" + [regex]::Escape($k) + "\s*=\s*(-?\d+)\s*$")) {
      return [int]$Matches[1]
    }
  }
  return $null
}

$lines = Get-Content $path -EA SilentlyContinue
$totalRuns        = Get-Int $lines "total_runs"
$nAgents          = Get-Int $lines "n_agents"
$localPassTotal   = Get-Int $lines "local_pass_total"
$globalHoldTotal  = Get-Int $lines "global_hold_total"
$failureRunTotal  = Get-Int $lines "failure_run_total"
$failureLocalPass = Get-Int $lines "failure_local_pass_total"
$failureGlobalHld = Get-Int $lines "failure_global_hold_total"

# Defensive: warn on unknown keys. Helps catch typos like `metric=` accidentally
# placed in output.txt, or future fields the eval consumer must learn about.
# Eval still parses silently for back-compat (regex doesn't choke on extra lines).
# v0.3.0 forward-compat keys (added in T1.4)
$knownEvalKeys = @('total_runs','n_agents','local_pass_total','global_hold_total','failure_run_total','failure_local_pass_total','failure_global_hold_total',
                   'convergence_tick_sum','convergence_tick_count','chain_head','portability','monotonicity_violations','ntp_observed_skew_ms','leap_second_applied','agent_id_collisions','verbose_log_lines',
                   # v0.3.0 NEW keys (forward-compat for upcoming tasks)
                   'bisim_violations','prob_bisim_violations','validator_fail_rate','validator_theoretical_bound','validator_curve',
                   'geom_tail_lambda_rho0_2','geom_tail_lambda_rho0_5','geom_tail_lambda_rho0_8','geom_tail_survival',
                   'sar_proposals','sar_invalid_accepted','survivor_detections','sar_event_log',
                   'comm_overhead_at_f1','comm_overhead_curve',
                   'pctl_coverage','pctl_unsupported','pctl_preservation_justified_via',
                   'adversarial_injected','adversarial_rejected','adversarial_leaked',
                   # W3-P2-9 / W3-P2-10 NEW keys (asynchrony + per-agent failure scoping)
                   'async_ordering','async_prob',
                   'failure_agent_index','per_agent_global_holds')
foreach ($ln in $lines) {
    if ($ln -match '^(.+?)=(.+)$') {
        $k = $Matches[1]
        if ($k -notin $knownEvalKeys) {
            Write-Warning "eval: unknown key '$k' in output.txt (ignored)"
        }
    }
}

# Defaults: missing -> 0
if ($null -eq $totalRuns)       { $totalRuns = 0 }
if ($null -eq $nAgents)         { $nAgents = 0 }
if ($null -eq $localPassTotal)  { $localPassTotal = 0 }
if ($null -eq $globalHoldTotal) { $globalHoldTotal = 0 }
if ($null -eq $failureRunTotal) { $failureRunTotal = 0 }
if ($null -eq $failureLocalPass){ $failureLocalPass = 0 }
if ($null -eq $failureGlobalHld){ $failureGlobalHld = 0 }

# Sanity: if subject emitted nonsense, NO-METRIC
if ($totalRuns -le 0 -or $nAgents -le 0) {
  Write-Output "metric=0; aux=0; aux2=0"
  exit 4
}

$cleanRunTotal   = [int]($totalRuns - $failureRunTotal)
$cleanGlobalHld  = [int]($globalHoldTotal - $failureGlobalHld)
if ($cleanRunTotal -lt 0)  { $cleanRunTotal = 0 }
if ($cleanGlobalHld -lt 0) { $cleanGlobalHld = 0 }
$cleanHoldRate   = if ($cleanRunTotal -gt 0) { [double]$cleanGlobalHld / [double]$cleanRunTotal } else { 0.0 }
$failHoldRate    = if ($failureRunTotal -gt 0) { [double]$failureGlobalHld / [double]$failureRunTotal } else { 0.0 }
$base            = $cleanHoldRate * (1.0 - $failHoldRate)
if ($base -lt 0.0) { $base = 0.0 }
if ($base -gt 1.0) { $base = 1.0 }
$auxEq = if ($totalRuns -gt 0) { [double]$globalHoldTotal / [double]$totalRuns } else { 0.0 }

$auxFail = if ($failureRunTotal -gt 0) {
  1.0 - ([double]$failureGlobalHld / [double]$failureRunTotal)
} else { 0.0 }

# Round to 6 decimals for stable comparison
function Round6($x) { [math]::Round($x, 6) }

# Auxiliary fields on separate lines (not parsed by round.ps1)
Write-Output ("aux=" + (Round6 $auxEq))
Write-Output ("aux2=" + (Round6 $auxFail))
# Final metric line MUST be last and alone ??round.ps1 parses it
Write-Output ("metric=" + (Round6 $base))
