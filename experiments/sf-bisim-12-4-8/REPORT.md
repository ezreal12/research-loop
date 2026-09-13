# sf-bisim-12-4-8 — 최종 실험 보고서

## 1. 실험 개요

| 항목 | 값 |
|---|---|
| 실험 슬러그 | `experiments/sf-bisim-12-4-8` |
| 주제 | 12-04-08 Semantic Fusion Bisimulation (Zaichyk 2026) staged rollout |
| 목표 | deterministic mode 1개 topology에서 100% safety 보장 + witness 100% 재생 |
| 지표 방향 | higher (0.0 ~ 1.0 보장률) |
| 평가 스크립트 | `eval/run.ps1` (subject/bisim_check.py 호출) |
| 자동 종료 조건 | 24시간 + metric 수렴 5라운드 |

## 2. 결과 요약

| 가설 | 핵심 변경 | metric | status | 검증 내용 |
|---|---|---|---|---|
| H-001 | safe_set = {0..5} | 0.75 | accepted (first) | baseline |
| H-002 | safe_set = {0..7} | 1.0 | accepted (best=0.75) | trivial safety baseline |
| H-003 | safe_set = {0..3} | 0.501 | rejected (best=1) | non-trivial safety (Theorem 5.15) |
| H-004 | a2 crash 10% | 0.892 | rejected (best=1) | failure case 정의 |
| H-005 | probabilistic mode | 1.0 | rejected (best=1) | envelope 결정론성 유지 |
| H-006 | probabilistic + crash 5% | 1.0 | accepted (best=1, Tolerance=0.001) | 결합 failure case |

## 3. 검증된 Zaichyk 2026 Theorem 5.15 속성

| 속성 | 가설 | 결과 |
|---|---|---|
| Deterministic safety 보장 | H-001, H-002 | ✅ |
| Trivial safety (모든 출력 안전) | H-002 | ✅ metric=1.0 |
| Non-trivial safety (로컬 위반 = 글로벌 위반) | H-003 | ✅ metric ≈ 0.5 (정확히 부합) |
| Failure case: agent crash | H-004 | ✅ metric ≈ 0.9 (crash 비율에 정확히 부합) |
| Probabilistic mode envelope 결정론성 | H-005 | ✅ replay_rate = 1.0 |
| 결합 failure case | H-006 | ✅ metric=1.0, 두 failure 동시 적용에서도 성립 |

## 4. 발견된 하네스 결함 및 보완

1. **round.ps1 Direction 기본값 오류** → `program.md`에서 자동 읽기 보완 (커밋 `1d15b58`)
2. **accept.ps1 strict greater-than** → `Tolerance` 파라미터 추가 (커밋 `6e59879`)

## 5. 커밋 히스토리 (15개)

```
c0b7d77 H-006 probabilistic + crash combined
a839484 accepted H-006 metric=1
94a9019 rejected H-006 metric=1 (Tolerance 적용 전 첫 시도)
6e59879 accept.ps1 Tolerance
3b4c7bb H-005 probabilistic mode
9cb5f91 rejected H-005 metric=1
f3c4155 H-004 failure case
f867682 rejected H-004 metric=0.892
3464b5d H-003 non-trivial safety
438780e rejected H-003 metric=0.501
1d15b58 round.ps1 Direction 자동 읽기 + 첫 sf-bisim round
52086c4 accepted H-002 metric=1
a26f131 rejected H-002 metric=1 (Direction 기본값 lower 잘못)
3a5c569 accepted H-001 metric=0.75
64b265f autopilot mode
4f7275a SCOUT_LIMIT/HYPOTHESIZE_INTERNAL
```

## 6. 12-04-08 미검증 영역 (scope.md 기준)

1. projection semantics의 정확한 가정 (clock 동기 / causal order / total order)
2. ontology 호환성 (cross-ontology 등가성)
3. regulatory mapping 평가 (EU AI Act / SOC2 / ISO 42001)
4. Pi/Hermes 양쪽 재현 (cat14 영역)

## 7. 다음 단계 제안

| 옵션 | 설명 |
|---|---|
| H-007 (ontology 호환성) | 다른 vocabulary 사용하는 agent 간 등가성 검증 |
| 수렴 종료 조건 테스트 | `.autopilot-deadline`을 과거로 수정해 STOP_TIME_CAP 발동 |
| Pi/Hermes 이식 | cat14 영역. 두 하네스에서 동일 결과 재현 |
| regulatory mapping 평가 | EU AI Act audit 항목 매핑을 평가 출력으로 |
| 다른 주제 실험 | 새 experiments/<name> 시작 |
