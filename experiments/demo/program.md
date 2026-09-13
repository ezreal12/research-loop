# 실험 지시서 (사람만 편집)

## 목표
subject/target.txt 의 글자 수를 줄인다. (하네스 동작 확인용 데모)

## 지표
eval/run.ps1 이 마지막 줄에 `metric=<숫자>` 를 출력한다. 방향: lower (낮을수록 좋음)

## 제약
- 수정 허용: subject/ 아래만
- eval/ 과 이 파일은 수정 금지 — guard.ps1 이 해시로 탐지한다
