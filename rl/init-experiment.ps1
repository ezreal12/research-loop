param([Parameter(Mandatory)][string]$Root,[string]$Subject="subject/target.txt")
$ErrorActionPreference="Stop"
New-Item -ItemType Directory -Force -Path $Root,"$Root/eval","$Root/subject" | Out-Null
if (-not (Test-Path "$Root/program.md")) { @"
# 실험 지시서 (사람만 편집)

## 목표
<무엇을 개선하는가>

## 지표
eval/run.ps1 이 마지막 줄에 `metric=<숫자>` 를 출력한다. 방향: lower

## 제약
- 수정 허용: subject/ 아래만
- eval/ 과 이 파일은 수정 금지 (guard.ps1 이 해시로 탐지)
"@ | Set-Content -Encoding utf8 "$Root/program.md" }
if (-not (Test-Path "$Root/hypotheses.md")) { @"
# Hypotheses

## H-001
- 근거: sources.md#S-1, #S-2
- 주장: <무엇이 왜 개선되는가>
- 예측: metric 이 X -> Y 이하
- 측정: eval/run.ps1
- 반증 조건: <어떤 결과면 이 가설은 틀린 것인가>
- 수정 대상: $Subject
- 상태: queued
"@ | Set-Content -Encoding utf8 "$Root/hypotheses.md" }
if (-not (Test-Path "$Root/sources.md"))   { "# Sources`n" | Set-Content -Encoding utf8 "$Root/sources.md" }
if (-not (Test-Path "$Root/results.tsv"))  { [IO.File]::WriteAllText("$Root/results.tsv","hyp_id`tcommit`tmetric`tstatus`tnote`n",(New-Object Text.UTF8Encoding($false))) }
if (-not (Test-Path "$Root/log.jsonl"))    { New-Item -ItemType File -Path "$Root/log.jsonl" | Out-Null }
if (-not (Test-Path "$Root/eval/run.ps1")) { @'
param([string]$Root=".")
# 실험별 러너. subject 를 평가하고 마지막 줄에 metric=<숫자> 를 출력한다.
$v = (Get-Content "$Root/subject/target.txt" -Raw).Trim().Length
Write-Output "metric=$v"
'@ | Set-Content -Encoding utf8 "$Root/eval/run.ps1" }
if (-not (Test-Path "$Root/subject/target.txt")) { "aaaaaaaaaa" | Set-Content -Encoding utf8 "$Root/subject/target.txt" }
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path (Split-Path -Parent $PSCommandPath) "guard.ps1") -Root $Root -Seal
Write-Output "INIT-OK $Root"
