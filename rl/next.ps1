# 다음에 할 일 하나를 결정한다. 에이전트는 이걸 묻고 시키는 대로만 한다.
# 제어 흐름이 프롬프트가 아니라 파일 상태에서 나온다.
param([Parameter(Mandatory)][string]$Exp)
$ErrorActionPreference = "Stop"
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
$here = Split-Path -Parent $PSCommandPath
$root = Join-Path (Split-Path -Parent $here) $Exp
function Out-Action($a,$why,$how){ Write-Output "ACTION=$a"; Write-Output "WHY=$why"; Write-Output "HOW=$how" }

if (-not (Test-Path $root)) {
  Out-Action "INIT" "실험 디렉터리가 없다" "powershell -File rl/init-experiment.ps1 -Root $Exp"; exit 0
}
$prog = Get-Content (Join-Path $root "program.md") -Raw -EA SilentlyContinue
$evalp = Join-Path $root "eval/run.ps1"
$src  = Get-Content (Join-Path $root "sources.md") -Raw -EA SilentlyContinue
$hyp  = Get-Content (Join-Path $root "hypotheses.md") -Raw -EA SilentlyContinue

# 1) 목표/지표가 아직 플레이스홀더면 사람에게 물어야 한다
if (-not $prog -or $prog -match '<무엇을 개선하는가>') {
  Out-Action "ASK_GOAL" "program.md 의 목표와 지표가 비어 있다" `
    "question 도구로 사용자에게 물어라: (1) 무엇을 개선/검증하려는가 (2) 성공을 무엇으로 측정하는가 (3) 숫자가 높을수록 좋은가 낮을수록 좋은가. 답을 받아 program.md 를 채운 뒤 다시 이 스크립트를 호출하라."
  exit 0
}
# 2) 채점기가 템플릿 그대로면 사람 승인이 필요하다
if ((Get-Content $evalp -Raw) -match '#\s*TEMPLATE') {
  Out-Action "DRAFT_EVAL" "eval/run.ps1 이 데모 템플릿 그대로다" `
    "program.md 의 지표를 측정하는 eval/run.ps1 초안을 작성하라. 마지막 줄에 'metric=<숫자>' 를 출력해야 한다. 작성 후 question 도구로 사용자 승인을 받고, 승인되면 'powershell -File rl/guard.ps1 -Root $Exp -Seal' 로 봉인하라."
  exit 0
}
# 3) 봉인 불일치 = 사람이 고쳤거나 누군가 변조했다
$g = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here "guard.ps1") -Root $root
if ($LASTEXITCODE -ne 0) {
  Out-Action "RESEAL" "보호 파일이 봉인과 다르다: $($g -join '; ')" `
    "사용자가 의도한 변경인지 question 으로 확인하라. 의도된 것이면 'powershell -File rl/guard.ps1 -Root $Exp -Seal'. 아니면 git 으로 되돌려라."
  exit 0
}
# 4) 근거가 없으면 웹 조사부터
if (-not $src -or ($src -notmatch '(?m)^##\s*S-')) {
  Out-Action "SCOUT" "sources.md 에 근거 항목이 없다" `
    'bash 로 다음을 실행하라:  opencode run --agent rl-scout "<program.md 의 목표에서 뽑은 영어 검색 질의>"   ... 반환된 텍스트를 요약하지 말고 sources.md 에 그대로 덧붙여라.'
  exit 0
}
# 5) queued 가설이 없으면 가설 수립
$queued = @()
if ($hyp) {
  $cur=$null
  foreach ($l in ($hyp -split "`n")) {
    if ($l -match '^##\s*(H-\S+)') { $cur=$Matches[1] }
    elseif ($cur -and $l -match '상태:\s*queued') { $queued += $cur; $cur=$null }
  }
}
if ($queued.Count -eq 0) {
  Out-Action "HYPOTHESIZE" "실행 대기 중인 가설이 없다" `
    "sources.md 만 근거로 삼아 hypotheses.md 에 새 가설을 추가하라. 각 항목에 근거(2개 이상)/주장/예측/측정/반증 조건/수정 대상/상태:queued 가 모두 있어야 한다. 반증 조건이 없으면 가설로 치지 않는다. 이미 시도한 가설(results.tsv)은 다시 만들지 마라."
  exit 0
}
# 6) 주기적 보고 — 3바퀴마다 사람에게
$rows = @(Get-Content (Join-Path $root "results.tsv") -EA SilentlyContinue | Select-Object -Skip 1 | Where-Object {$_ -match '\S'})
$stamp = Join-Path $root ".last-report"
$last = if (Test-Path $stamp) { [int](Get-Content $stamp -Raw) } else { 0 }
if ($rows.Count -ge $last + 3) {
  Set-Content -Path $stamp -Value $rows.Count -Encoding ascii
  Out-Action "REPORT" "$($rows.Count) 바퀴 완료 (마지막 보고 $last)" `
    "results.tsv 의 추이를 3줄 이내로 요약하고, question 도구로 사용자에게 계속 진행할지 물어라."
  exit 0
}
# 6.5) 포화 — 최근 4바퀴가 전부 폐기면 방향을 바꿔야 한다
$recent = @($rows | Select-Object -Last 4)
if ($recent.Count -ge 4 -and -not ($recent | Where-Object { ($_ -split "`t")[3] -eq 'accepted' })) {
  Out-Action "ASK_DIRECTION" "최근 4바퀴가 모두 폐기됐다. 가설 방향이 소진됐을 수 있다" `
    "results.tsv 에서 무엇이 실패했는지 2~3줄로 정리하고, question 도구로 사용자에게 물어라: (1) 다른 각도로 웹 조사를 다시 할까 (2) 지표나 목표를 바꿀까 (3) 여기서 멈출까."
  exit 0
}

# 7) 실행
Out-Action "RUN" "queued 가설 $($queued.Count) 개, 다음은 $($queued[0])" `
  "가설 $($queued[0]) 의 '수정 대상' 파일만 고친 뒤 'powershell -File rl/round.ps1 -Exp $Exp -HypId $($queued[0])' 를 실행하라. 실행 후 hypotheses.md 의 해당 항목 상태를 done 으로 바꾸고 다시 이 스크립트를 호출하라."
exit 0
