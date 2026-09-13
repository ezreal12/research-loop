# 실험 지시서 (사람만 편집)

## 목표
deterministic mode 1개 topology에서 100% safety 보장 + witness 100% 재생.

Zaichyk 2026 의 Semantic Fusion 정리(staged rollout 의 첫 단계):
가장 단순한 결정론적 시나리오에서, 각 sub-agent 의 로컬 검증이
전부 통과하면 글로벌 safety 가 보장되고, 그 검증 결과(witness) 가
결정론적으로 재생 가능함을 보인다.

## 지표
eval/run.ps1 이 마지막 줄에 `metric=<숫자>` 를 출력한다.
방향: higher (0.0 ~ 1.0 보장률, 높을수록 좋음)

metric 정의: (safety 통과 update 수 / 전체 update 수) * witness 재현율.

## 제약
- 수정 허용: subject/ 아래만 (분산 멀티에이전트 시뮬레이터 코드)
- eval/ 과 이 파일은 수정 금지 — guard.ps1 이 해시로 탐지한다
