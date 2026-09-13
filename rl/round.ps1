# The script runs the whole round.
# The agent never reports the metric; it is extracted here, so it cannot be faked.
param(
  [Parameter(Mandatory)][string]$Exp,       # experiments/<name>
  [Parameter(Mandatory)][string]$HypId,
  [string]$Direction = "",                  # auto-detected from program.md if empty
  [double]$Tolerance = 0.0                  # pass-through to accept.ps1; metric within ±Tolerance of best still counts as improved
)
$ErrorActionPreference = "Stop"
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
$here = Split-Path -Parent $PSCommandPath
$root = Resolve-Path (Join-Path (Split-Path -Parent $here) $Exp)

# Auto-detect Direction from program.md if not provided.
if (-not $Direction -or $Direction -eq "") {
  $prog = Get-Content (Join-Path $root "program.md") -Raw -EA SilentlyContinue
  if ($prog -and $prog -match '방향:\s*(higher|lower)') {
    $Direction = $Matches[1]
  } else {
    # Fall back to legacy default. Emit a notice so silent fallback doesn't surprise users.
    $Direction = "lower"
    Write-Output "  [warn] -Direction not provided and program.md has no '방향:' line; defaulting to '$Direction'"
  }
}

# 1) Run the evaluator, take the last metric= line
$out = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root "eval/run.ps1") -Root $root 2>&1
$out | ForEach-Object { Write-Output "  [run] $_" }
$m = ($out | Select-String -Pattern '^\s*metric=([-0-9.]+)\s*$' | Select-Object -Last 1)
if (-not $m) { Write-Output "VERDICT=NO-METRIC (eval/run.ps1 must print 'metric=<number>')"; exit 4 }
$metric = [double]$m.Matches[0].Groups[1].Value
Write-Output "  [metric] $metric"

# 2) Delegate the verdict to accept.ps1
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here "accept.ps1") `
    -Root $root -Metric $metric -HypId $HypId -Direction $Direction -Tolerance $Tolerance
exit $LASTEXITCODE
