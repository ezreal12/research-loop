# The script runs the whole round.
# The agent never reports the metric; it is extracted here, so it cannot be faked.
param(
  [Parameter(Mandatory)][string]$Exp,       # experiments/<name>
  [Parameter(Mandatory)][string]$HypId,
  [string]$Direction = "lower"
)
$ErrorActionPreference = "Stop"
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
$here = Split-Path -Parent $PSCommandPath
$root = Resolve-Path (Join-Path (Split-Path -Parent $here) $Exp)

# 1) Run the evaluator, take the last metric= line
$out = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root "eval/run.ps1") -Root $root 2>&1
$out | ForEach-Object { Write-Output "  [run] $_" }
$m = ($out | Select-String -Pattern '^\s*metric=([-0-9.]+)\s*$' | Select-Object -Last 1)
if (-not $m) { Write-Output "VERDICT=NO-METRIC (eval/run.ps1 must print 'metric=<number>')"; exit 4 }
$metric = [double]$m.Matches[0].Groups[1].Value
Write-Output "  [metric] $metric"

# 2) Delegate the verdict to accept.ps1
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here "accept.ps1") `
    -Root $root -Metric $metric -HypId $HypId -Direction $Direction
exit $LASTEXITCODE
