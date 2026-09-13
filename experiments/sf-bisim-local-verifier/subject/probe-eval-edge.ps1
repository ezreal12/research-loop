Param([string]$Root=".")
# Eval rounding edge cases
$ErrorActionPreference = "Stop"

# Edge case 1: failure_run_total = 0 → aux2=0 expected
$lines = @(
    "total_runs=10",
    "n_agents=10",
    "local_pass_total=1000",
    "global_hold_total=10",
    "failure_run_total=0",
    "failure_local_pass_total=0",
    "failure_global_hold_total=0"
) -join "`n"

$path = Join-Path $Root "subject/output.txt"
[IO.File]::WriteAllText($path, $lines, (New-Object Text.UTF8Encoding($false)))

# Eval
$eval = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Root "../eval/run.ps1") -Root $Root 2>&1
Write-Output "=== Edge: failure_run_total=0 (no failure testing) ==="
Write-Output $eval
Write-Output ""

# Edge case 2: total_runs=0 → metric=0 (NO-METRIC)
$lines = @(
    "total_runs=0",
    "n_agents=10",
    "local_pass_total=0",
    "global_hold_total=0",
    "failure_run_total=0",
    "failure_local_pass_total=0",
    "failure_global_hold_total=0"
) -join "`n"
[IO.File]::WriteAllText($path, $lines, (New-Object Text.UTF8Encoding($false)))
$eval = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Root "../eval/run.ps1") -Root $Root 2>&1
Write-Output "=== Edge: total_runs=0 (NO-METRIC exit 4) ==="
Write-Output $eval
Write-Output "exit code from eval: $LASTEXITCODE"
