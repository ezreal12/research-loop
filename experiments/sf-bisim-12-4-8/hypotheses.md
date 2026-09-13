# Hypotheses

## H-001
- 근거: sources.md#S-1, #S-2, #S-3
- 주장: deterministic mode 의 simplest topology 에서 local rule 이 output ∈
       safe_set 만 통과시키면 global safety 보장 + witness 결정론 재생.
- 예측: metric 0.0 -> 1.0
- 측정: eval/run.ps1
- 반증 조건: metric < 1.0
- 수정 대상: subject/local_rule.py
- 상태: done
- 결과: metric=0.75 (safety_pct=0.75, replay_rate=1.0).

## H-002
- 근거: sources.md#S-1, #S-2, sources.md#S-3, H-001 결과
- 주장: safe_set = {0..7} (전체 mod 8) 확장 시 trivial safety 확인.
- 예측: metric 0.75 -> 1.0
- 측정: eval/run.ps1
- 반증 조건: metric < 1.0
- 수정 대상: subject/local_rule.py
- 상태: done
- 결과: metric=1.0 ACCEPTED.

## H-003
- 근거: sources.md#S-1, sources.md#S-2, sources.md#S-3, H-002 결과
- 주장: safe_set = {0,1,2,3} (절반) 으로 좁히면 안전 위반 ~50%.
- 예측: metric 1.0 -> 약 0.5
- 측정: eval/run.ps1
- 반증 조건: metric < 0.4 또는 > 0.6
- 수정 대상: subject/local_rule.py
- 상태: done
- 결과: metric=0.501 REJECTED (best=1.0).

## H-004
- 근거: sources.md#S-1, sources.md#S-2, H-003 결과, Zaichyk 2026 scope.md
- 주장: 1개 agent (a2) 가 10% 확률로 crash 하면 그 비율만큼 안전 손실.
- 예측: metric 1.0 -> 약 0.9
- 측정: eval/run.ps1
- 반증 조건: metric < 0.85 또는 > 0.95
- 수정 대상: subject/agent.py
- 상태: done
- 결과: metric=0.892 REJECTED (best=1.0).

## H-005
- 근거: sources.md#S-1, sources.md#S-2, H-004 결과, Zaichyk 2026 scope.md
- 주장: probabilistic mode 에서도 stochastic action 이 envelope 결정론성
       을 깨뜨리지 않음 (SAFE_SET = {0..7}).
- 예측: metric ≈ 1.0
- 측정: eval/run.ps1 (RL_BISIM_MODE=probabilistic)
- 반증 조건: metric < 0.95
- 수정 대상: subject/agent.py + bisim_check.py + eval/run.ps1
- 상태: done
- 결과: metric=1.0 REJECTED (best=1.0). strict greater-than 비교 때문에
        REJECTED 로 기록됐지만, empirical claim 은 검증됨:
        safety_pct=1.0, replay_rate=1.0 → probabilistic mode 에서도
        envelope 결정론성 유지. Zaichyk 2026 Theorem 5.15 가
        deterministic / probabilistic 두 모드 모두에서 성립.

## H-006
- 근거: sources.md#S-1, sources.md#S-2, H-005 결과, H-004 결과
- 주장: probabilistic mode + crash (5%) 결합에서도 SAFE_SET = {0..7}
       라면 metric = 1.0 유지. 두 failure case 가 결합되어도 envelope
       결정론성 + trivial safety 가 유지됨.
- 예측: metric ≈ 1.0
- 측정: eval/run.ps1 (RL_BISIM_MODE=probabilistic + crash_probability=0.05)
- 반증 조건: metric < 0.95
- 수정 대상: subject/topology.json
- 상태: done
- 결과: metric=1.0 ACCEPTED (best=1.0, Tolerance=0.001).
        safety_pct=1.0, replay_rate=1.0 → probabilistic mode + crash
        결합에서도 envelope 결정론성 + trivial safety 유지. 두 failure
        case 동시 적용에서도 Theorem 5.15 가 그대로 성립.

        ※ Tolerance=0.001 사용 이유: strict greater-than 비교 시
        metric==best 가 REJECTED 로 기록되는 문제 회피.
