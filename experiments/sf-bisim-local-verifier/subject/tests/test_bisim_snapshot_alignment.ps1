# subject/tests/test_bisim_snapshot_alignment.ps1
# TDD RED -> GREEN: assert paper-faithful Thm 5.13 violation count = 0 at clean mode
# after Wave 6 P0 fix (snapshot window extended to [t, t+1]).
#
# Reproduction (from project root):
#   powershell -NoProfile -ExecutionPolicy Bypass -File subject\tests\test_bisim_snapshot_alignment.ps1
# EXPECTED: exit 0; "bisim_clean_totalViolations=0" (was 6 before fix)

$ErrorActionPreference = "Stop"
$root = Split-Path (Split-Path (Split-Path $PSCommandPath -Parent) -Parent) -Parent
. (Join-Path $root "subject\lib\BisimulationGame.ps1")

# Paper-faithful N=250 small variant for unit test (full N=250 in probe-bisimulation.ps1)
$result = Invoke-BisimulationGame -N 10 -Runs 1 -Ticks 30 -Seed 42 -FailureMode "clean"
Write-Output ("bisim_clean_totalViolations={0}" -f $result.totalViolations)
Write-Output ("bisim_clean_holds={0}" -f $result.bisimHolds)

if ($result.totalViolations -ne 0) {
    Write-Output "[FAIL] Expected totalViolations=0 (paper-faithful) but got $($result.totalViolations)"
    exit 1
}

Write-Output "[PASS] Snapshot window fix verified: paper-faithful bisim totalViolations=0"
exit 0
