# subject/tests/test_bisim_trivial_match_collapse.ps1
#
# REGRESSION TEST for Wave 1 P0 — TUNED_TO_PASS root cause.
#
# REPRODUCTION:
#   cd experiments/sf-bisim-local-verifier
#   pwsh -File subject/tests/test_bisim_trivial_match_collapse.ps1
#
# EXPECTED OUTPUT (RED, current code):
#   TEST_BISIM_TRIVIAL_MATCH: clean_violations=0 (exit 1)
#   [REGRESSION] Bisimulation check passes trivially because M_a(t) === pi_{O_a}(M(t))
#   Expected: clean_violations >= 1 after Task A fix
#
# EXPECTED OUTPUT (GREEN, after fix):
#   TEST_BISIM_TRIVIAL_MATCH: clean_violations=<N>=1 (exit 0)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot\..\..").Path
. (Join-Path $root 'subject\lib\SF.ps1')
. (Join-Path $root 'subject\lib\BisimulationGame.ps1')

# Run bisim in clean mode (no failure injection)
$result = Invoke-BisimulationGame -N 10 -Runs 10 -Ticks 30 -Seed 42 -FailureMode 'clean'
$cleanViolations = $result.totalViolations

Write-Output "TEST_BISIM_TRIVIAL_MATCH: clean_violations=$cleanViolations"

if ($cleanViolations -lt 1) {
    Write-Output "[REGRESSION] Bisimulation check passes trivially because M_a(t) === pi_{O_a}(M(t))"
    Write-Output "[REGRESSION] Expected: clean_violations >= 1 after Task A fix"
    exit 1
} else {
    Write-Output "[OK] clean_violations=$cleanViolations - bisim check is non-trivial"
    exit 0
}
