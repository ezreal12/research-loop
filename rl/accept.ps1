# 판정자. 에이전트가 아니라 이 스크립트가 채택/폐기를 결정한다.
param(
  [Parameter(Mandatory)][string]$Root,
  [Parameter(Mandatory)][double]$Metric,
  [Parameter(Mandatory)][string]$HypId,
  [string]$Direction = "lower"   # lower | higher
)
$ErrorActionPreference = "Stop"
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
$here = Split-Path -Parent $PSCommandPath

# 1) 무결성 먼저. 채점표가 변조됐으면 이 라운드는 무효.
$g = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here "guard.ps1") -Root $Root
if ($LASTEXITCODE -ne 0) { $g | ForEach-Object { Write-Output $_ }; Write-Output "VERDICT=TAMPERED"; exit 2 }

# 1.5) 같은 가설을 이미 채택했다면 중복 호출이다. 한 바퀴 = 한 번.
$tsvPath = Join-Path $Root "results.tsv"
if (Test-Path $tsvPath) {
  foreach ($r in (Get-Content $tsvPath | Select-Object -Skip 1)) {
    $c = $r -split "`t"
    if ($c.Count -ge 4 -and $c[0] -eq $HypId) {
      Write-Output "VERDICT=DUPLICATE hyp=$HypId already recorded as $($c[3])"; exit 3
    }
  }
}

# 2) 기존 최고 기록과 비교
$tsv = Join-Path $Root "results.tsv"
if (-not (Test-Path $tsv)) { [IO.File]::WriteAllText($tsv, "hyp_id`tcommit`tmetric`tstatus`tnote`n", (New-Object Text.UTF8Encoding($false))) }
$rows = Get-Content $tsv | Select-Object -Skip 1 | Where-Object { $_ -match '\S' }
$best = $null
foreach ($r in $rows) {
  $c = $r -split "`t"; if ($c.Count -lt 4) { continue }
  if ($c[3] -ne "accepted") { continue }
  $v = [double]$c[2]
  if ($null -eq $best) { $best = $v }
  elseif ($Direction -eq "lower" -and $v -lt $best) { $best = $v }
  elseif ($Direction -eq "higher" -and $v -gt $best) { $best = $v }
}
$improved = if ($null -eq $best) { $true }
            elseif ($Direction -eq "lower") { $Metric -lt $best } else { $Metric -gt $best }

# 3) 판정에 따라 상태를 되돌린 뒤(순서 중요) 원장을 기록하고 커밋한다.
#    reset 을 먼저 해야 원장 기록이 살아남는다.
Push-Location $Root
try {
  if (-not $improved) { & git reset -q --hard HEAD 2>&1 | Out-Null }
} finally { Pop-Location }

$status = if ($improved) { "accepted" } else { "rejected" }
$note   = if ($null -eq $best) { "first" } else { "best=$best" }
[IO.File]::AppendAllText($tsv, "$HypId`t(pending)`t$Metric`t$status`t$note`n", (New-Object Text.UTF8Encoding($false)))
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here "log-append.ps1") -Root $Root -HypId $HypId -Metric $Metric -Status $status | Out-Null

Push-Location $Root
try {
  & git add -A 2>&1 | Out-Null
  & git commit -q --allow-empty -m "$status $HypId metric=$Metric" 2>&1 | Out-Null
  $commit = (& git rev-parse --short HEAD 2>$null)
} finally { Pop-Location }

# 커밋 해시를 방금 쓴 줄에 채워 넣는다 (덧붙임 원칙 유지: 마지막 줄만 확정)
$all = @(Get-Content $tsv)
$all[$all.Count-1] = $all[$all.Count-1] -replace '\(pending\)', $commit
[IO.File]::WriteAllText($tsv, (($all -join "`n") + "`n"), (New-Object Text.UTF8Encoding($false)))

Write-Output "VERDICT=$($status.ToUpper()) metric=$Metric best=$best commit=$commit"
if ($status -eq "accepted") { exit 0 } else { exit 1 }
