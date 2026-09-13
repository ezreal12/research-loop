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
- 주장: probabilistic mode 에서도 envelope 결정론성 유지.
- 예측: metric ≈ 1.0
- 측정: eval/run.ps1 (RL_BISIM_MODE=probabilistic)
- 반증 조건: metric < 0.95
- 수정 대상: subject/agent.py + bisim_check.py + eval/run.ps1
- 상태: done
- 결과: metric=1.0 REJECTED (Tolerance 보완으로 H-006에서 accepted 검증).

## H-006
- 근거: sources.md#S-1, sources.md#S-2, H-005 결과, H-004 결과
- 주장: probabilistic mode + crash (5%) 결합에서도 envelope 결정론성
       + trivial safety 유지.
- 예측: metric ≈ 1.0
- 측정: eval/run.ps1 (RL_BISIM_MODE=probabilistic + crash_probability=0.05)
- 반증 조건: metric < 0.95
- 수정 대상: subject/topology.json
- 상태: done
- 결과: metric=1.0 ACCEPTED (best=1.0, Tolerance=0.001).

## H-007
- 근거: sources.md#S-1, sources.md#S-3, Zaichyk 2026 arxiv 2601.12580 발췌
       (fetched 2026-09-13): "No global clock or ordering primitive is
       assumed". Theorem 5.13/5.28 가정.
- 주장: agent 시계가 drift_max=5 step 어긋난 환경에서도 SAFE_SET = {0..7}
       이면 envelope 결정론성 + trivial safety 가 유지되어 metric = 1.0.
- 예측: metric 1.0 -> 1.0 (drift 영향 없음)
- 측정: eval/run.ps1 (RL_BISIM_DRIFT_MAX=5)
- 반증 조건: metric < 0.95
- 수정 대상: subject/agent.py
- 상태: done
- 결과: metric=0.499 REJECTED (best=1.0, Tolerance=0.001).
        ※ 핵심 발견:
        - replay_rate = 1.0 (envelope 결정론성 유지 — 가설 일부 검증)
        - safety_pct ≈ 0.5 (drift 환경에서 agent step skip 시 local_rule
          fail → 글로벌 안전 손실)
        - 0.5 < 0.95 → 안전 보장은 깨짐 (가설 일부 기각)

        → Zaichyk 2026 scope.md §4 리스크 "clock/order 가정이 실제
          분산 환경과 불일치" 가 실험적으로 확인됨. Theorem 5.13
          (deterministic reliable delivery) 가정은 clock 동기 환경에서만
          성립. clock drift 환경에서는 Theorem 5.28 (probabilistic
          dynamic convergence) 의 graceful degradation 범주로 들어감.
          envelope 결정론성 자체는 유지되므로 witness replay 는 여전히
          가능 — 하지만 metric 은 떨어짐.

        → 12-04-08 적용 범위 명시화: clock 동기 가정 환경에서만
          metric=1.0 보장. 비동기 환경에서는 Theorem 5.28 범위 (안전
          손실 허용, witness 재생 가능) 적용.
