# 한 바퀴 전체를 스크립트가 실행한다.
# 에이전트는 지표를 보고하지 않는다 — 여기서 직접 추출하므로 거짓 보고가 불가능하다.
param(
  [Parameter(Mandatory)][string]$Exp,       # experiments/<이름>
  [Parameter(Mandatory)][string]$HypId,
  [string]$Direction = "lower"
)
$ErrorActionPreference = "Stop"
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
$here = Split-Path -Parent $PSCommandPath
$root = Resolve-Path (Join-Path (Split-Path -Parent $here) $Exp)

# 1) 러너 실행 -> 마지막 metric= 줄에서 값 추출
$out = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root "eval/run.ps1") -Root $root 2>&1
$out | ForEach-Object { Write-Output "  [run] $_" }
$m = ($out | Select-String -Pattern '^\s*metric=([-0-9.]+)\s*$' | Select-Object -Last 1)
if (-not $m) { Write-Output "VERDICT=NO-METRIC (eval/run.ps1 이 'metric=<숫자>' 를 출력해야 한다)"; exit 4 }
$metric = [double]$m.Matches[0].Groups[1].Value
Write-Output "  [metric] $metric"

# 2) 판정을 accept 에 위임
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here "accept.ps1") `
    -Root $root -Metric $metric -HypId $HypId -Direction $Direction
exit $LASTEXITCODE
