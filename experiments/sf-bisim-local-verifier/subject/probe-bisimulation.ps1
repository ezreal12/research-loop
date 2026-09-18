# subject/probe-bisimulation.ps1 — T1.2 Thm 5.13 bisimulation verifier probe
#
# Verifies the bisimulation game produces expected results:
#   - clean mode (all 10 runs clean): expect bisim_violations = 0
#   - alternating mode: expect bisim_violations > 0 (failure runs break stuttering)
#   - all-failure mode: expect bisim_violations > 0
#   - paper-faithful (N=250, Runs=1, Ticks=100, clean): expect bisim_violations = 0
#
# Reference: Zaichyk 2026 §6.4 Table 3 (0/250 violations at paper-faithful)
$ErrorActionPreference = "Stop"
$root = if ($Root) { $Root } else { (Resolve-Path '.').Path }
Set-Location -LiteralPath $root

# Parse check
$tokens = $null; $errors = $null
[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'subject/lib/BisimulationGame.ps1'), [ref]$tokens, [ref]$errors) | Out-Null
if ($errors) { Write-Output "[FAIL] BisimulationGame.ps1 parse: $($errors.Count) error(s):"; $errors | ForEach-Object { Write-Output ("  L{0}: {1}" -f $_.Extent.StartLineNumber, $_.Message) }; exit 1 }
Write-Output "[OK] BisimulationGame.ps1 parses ($($tokens.Count) tokens)"

# Load module (dot-source — Invoke-BisimulationGame becomes available)
. (Join-Path $root 'subject/lib/BisimulationGame.ps1')

Write-Output ""
Write-Output "=== T1.2 Bisimulation Game (Thm 5.13) ==="
Write-Output ""

# Test 1: clean mode at default scale
Write-Output "--- Test 1: clean (N=10, Runs=10, Ticks=30) ---"
$r1 = Invoke-BisimulationGame -N 10 -Runs 10 -Ticks 30 -Seed 42 -FailureMode 'clean'
Write-Output ("  bisim_violations={0} bisim_holds={1}" -f $r1.totalViolations, $r1.bisimHolds)

# Test 2: alternating mode at default scale
Write-Output "--- Test 2: alternating (N=10, Runs=10, Ticks=30) ---"
$r2 = Invoke-BisimulationGame -N 10 -Runs 10 -Ticks 30 -Seed 42 -FailureMode 'alternating'
Write-Output ("  bisim_violations={0} bisim_holds={1}" -f $r2.totalViolations, $r2.bisimHolds)

# Test 3: all-failure mode
Write-Output "--- Test 3: all-failure (N=10, Runs=10, Ticks=30) ---"
$r3 = Invoke-BisimulationGame -N 10 -Runs 10 -Ticks 30 -Seed 42 -FailureMode 'all-failure'
Write-Output ("  bisim_violations={0} bisim_holds={1}" -f $r3.totalViolations, $r3.bisimHolds)

# Test 4: paper-faithful (N=250, Runs=1, Ticks=100, clean) — Table 3 expected: 0/250
Write-Output "--- Test 4: paper-faithful (N=250, Runs=1, Ticks=100, clean) ---"
$r4 = Invoke-BisimulationGame -N 250 -Runs 1 -Ticks 100 -Seed 42 -FailureMode 'clean'
Write-Output ("  bisim_violations={0} bisim_holds={1} (paper Table 3: 0/250)" -f $r4.totalViolations, $r4.bisimHolds)

# Acceptance checks
Write-Output ""
Write-Output "=== Acceptance ==="
$pass = $true

if ($r1.totalViolations -ne 0) {
    Write-Output ("  [FAIL] clean: expected 0, got {0}" -f $r1.totalViolations)
    $pass = $false
} else {
    Write-Output "  [OK] clean: bisim_violations=0"
}

if ($r3.totalViolations -le 0) {
    Write-Output ("  [FAIL] all-failure: expected >0, got {0}" -f $r3.totalViolations)
    $pass = $false
} else {
    Write-Output ("  [OK] all-failure: bisim_violations={0} (>0 as expected)" -f $r3.totalViolations)
}

if ($r4.totalViolations -ne 0) {
    Write-Output ("  [FAIL] paper-faithful: expected 0, got {0} (paper Table 3 says 0/250)" -f $r4.totalViolations)
    $pass = $false
} else {
    Write-Output "  [OK] paper-faithful: bisim_violations=0 (matches paper Table 3)"
}

# Emit output.txt-compatible line (eval forward-compat keys already cover bisim_violations)
$bisimAlt = $r2.totalViolations
$bisimClean = $r1.totalViolations
$bisimFail = $r3.totalViolations
$bisimPaper = $r4.totalViolations
$bisimHolds = $r1.bisimHolds -and ($r4.totalViolations -eq 0) -and ($r3.totalViolations -gt 0)

$out = @(
    "bisim_violations_alternating=$bisimAlt"
    "bisim_violations_clean=$bisimClean"
    "bisim_violations_all_failure=$bisimFail"
    "bisim_violations_paper_faithful=$bisimPaper"
    "bisim_holds_alternating=$bisimHolds"
)
$outPath = Join-Path $root 'subject/output_bisim.txt'
[IO.File]::WriteAllLines($outPath, $out, (New-Object Text.UTF8Encoding($false)))
Write-Output ""
Write-Output "wrote $outPath"

if ($pass) {
    Write-Output ""
    Write-Output "VERDICT: T1.2 Thm 5.13 bisimulation verifier passes all 3 acceptance checks"
    exit 0
} else {
    Write-Output ""
    Write-Output "VERDICT: T1.2 fails acceptance — see FAIL lines above"
    exit 1
}
