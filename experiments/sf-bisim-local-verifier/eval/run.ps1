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
# Metric (higher is better):
#   base_metric    = (local_pass_total * global_hold_total) / (total_runs * n_agents)
#   aux_eq_ratio   = if local_pass_total>0 then global_hold_total / total_runs else 0
#                    (#runs where global held / total runs in clean mode)
#   aux_failure    = 1 - (failure_global_hold_total / failure_run_total)        # higher = weaker guarantee under failure
#                    (0 if failure_run_total == 0, meaning no failure tested yet)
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

$denom = [double]($totalRuns * $nAgents)
$base  = [double]($localPassTotal * $globalHoldTotal) / $denom
if ($base -gt 1.0) { $base = 1.0 }    # cap at 1.0 since each pass contributes 1 and each run 1

$auxEq = if ($totalRuns -gt 0) { [double]$globalHoldTotal / [double]$totalRuns } else { 0.0 }

$auxFail = if ($failureRunTotal -gt 0) {
  1.0 - ([double]$failureGlobalHld / [double]$failureRunTotal)
} else { 0.0 }

# Round to 6 decimals for stable comparison
function Round6($x) { [math]::Round($x, 6) }

# Auxiliary fields on separate lines (not parsed by round.ps1)
Write-Output ("aux=" + (Round6 $auxEq))
Write-Output ("aux2=" + (Round6 $auxFail))
# Final metric line MUST be last and alone — round.ps1 parses it
Write-Output ("metric=" + (Round6 $base))
