$ErrorActionPreference = "Stop"
$root = (Resolve-Path '.').Path
. (Join-Path $root 'subject/lib/BisimulationGame.ps1')

# Replicate just Test 4
Write-Output "--- Test 4: paper-faithful (N=250, Runs=1, Ticks=100, clean) ---"
$sw = [System.Diagnostics.Stopwatch]::StartNew()
$r4 = Invoke-BisimulationGame -N 250 -Runs 1 -Ticks 100 -Seed 42 -FailureMode 'clean'
$sw.Stop()
Write-Output ("  bisim_violations={0} bisim_holds={1} (elapsed={2}s)" -f $r4.totalViolations, $r4.bisimHolds, ($sw.Elapsed.TotalSeconds))
Write-Output ("  perAgent sum: {0}" -f (($r4.perAgentViolations | Measure-Object -Sum).Sum))
Write-Output ("  perAgent nonzero count: {0}" -f (($r4.perAgentViolations | Where-Object { $_ -gt 0 } | Measure-Object).Count))