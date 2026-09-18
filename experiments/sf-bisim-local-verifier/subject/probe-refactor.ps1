# subject/probe-refactor.ps1 — T0.1 refactor verification probe
#
# RED → GREEN → SURFACE proof that v0.3.0 Wave 0 refactor (extract helpers
# to subject/lib/SF.ps1) preserved baseline output.
#
# This probe runs after every code change to confirm the invariant:
#   lp=2553 gh=5 fgh=0 mono=5 vfl=10 metric=1
#
# If any of these assertions fail, the refactor has introduced a regression.

$ErrorActionPreference = "Stop"
$root = if ($Root) { $Root } else { (Resolve-Path '.').Path }
Set-Location -LiteralPath $root

# 1. Parse check
$tokens = $null; $errors = $null
[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'subject/run.ps1'), [ref]$tokens, [ref]$errors) | Out-Null
if ($errors -and $errors.Count -gt 0) {
    Write-Output "[FAIL] subject/run.ps1 parse errors:"
    $errors | ForEach-Object { Write-Output "  $($_.Extent.StartLineNumber): $($_.Message)" }
    exit 1
}
$tokens = $null; $errors = $null
[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'subject/lib/SF.ps1'), [ref]$tokens, [ref]$errors) | Out-Null
if ($errors -and $errors.Count -gt 0) {
    Write-Output "[FAIL] subject/lib/SF.ps1 parse errors:"
    $errors | ForEach-Object { Write-Output "  $($_.Extent.StartLineNumber): $($_.Message)" }
    exit 1
}
Write-Output "[OK] Parse: both files clean"

# 2. Run baseline
# W10 fix: add -LegacyLoop since W7-1 flipped default to -UseSubsystems=$true (design-shifted mono/vfl)
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root 'subject/run.ps1') -Seed 42 -N 10 -Runs 10 -Ticks 30 -FailureMode alternating -LegacyLoop 2>&1 | Out-Null

# 3. Read output.txt
$lines = Get-Content (Join-Path $root 'subject/output.txt') -Encoding UTF8
$h = @{}
foreach ($l in $lines) { if ($l -match '^(.+?)=(.+)$') { $h[$Matches[1]] = $Matches[2] } }

# 4. Assert baseline invariants
$expected = @{
    'local_pass_total'         = '2553'
    'global_hold_total'         = '5'
    'failure_run_total'         = '5'
    'failure_global_hold_total' = '0'
    'monotonicity_violations'   = '5'
    'agent_id_collisions'       = '0'
    'verbose_log_lines'         = '10'
}

$failed = $false
foreach ($k in $expected.Keys) {
    $want = $expected[$k]
    $got = $h[$k]
    $ok = ($got -eq $want)
    if (-not $ok) { $failed = $true }
    Write-Output ("  {0,-30} expected={1,-6} got={2,-6} {3}" -f $k, $want, $got, $(if ($ok) {'OK'} else {'FAIL'}))
}

# 5. Eval
$evalOut = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root 'eval/run.ps1') 2>&1 | Out-String
if ($evalOut -match 'metric=1') {
    Write-Output "[OK] eval metric=1"
} else {
    Write-Output "[FAIL] eval metric != 1"
    Write-Output $evalOut
    $failed = $true
}

if ($failed) {
    Write-Output ""
    Write-Output "VERDICT: BASELINE REGRESSION — refactor introduced a change"
    exit 1
}

Write-Output ""
Write-Output "VERDICT: BASELINE PRESERVED (all 7 invariants + metric=1)"
