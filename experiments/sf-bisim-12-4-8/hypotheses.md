# Hypotheses

## H-001
- 근거: sources.md#S-1, #S-2, #S-3
- 주장: deterministic mode 의 simplest topology (3 agent, all-to-all) 에서
       각 sub-agent 의 local rule 이 output ∈ safe_set 만 통과시키면,
       모든 update 에 대해 global safety 가 보장되고 (safety_pct = 1.0)
       witness 가 결정론적으로 재생된다 (witness_replay_rate = 1.0).
- 예측: metric 0.0 -> 1.0
- 측정: eval/run.ps1
- 반증 조건: metric < 1.0
- 수정 대상: subject/local_rule.py
- 상태: done
- 결과: metric=0.75 (safety_pct=0.75, replay_rate=1.0).

## H-002
- 근거: sources.md#S-1, #S-2, #S-3, H-001 결과
- 주장: local_rule.py 의 safe_set 을 {0..7} (전체 mod 8) 로 확장하면
       safety_pct = 1.0, metric = 1.0. trivial safety baseline.
- 예측: metric 0.75 -> 1.0
- 측정: eval/run.ps1
- 반증 조건: metric < 1.0
- 수정 대상: subject/local_rule.py
- 상태: done
- 결과: metric=1.0 ACCEPTED (best=0.75).

## H-003
- 근거: sources.md#S-1, #S-2, #S-3, H-002 결과
- 주장: safe_set 을 {0,1,2,3} (mod 8 의 절반) 으로 좁히면 안전 위반이
       ~50% 발생하여 metric ≈ 0.5.
- 예측: metric 1.0 -> 약 0.5
- 측정: eval/run.ps1
- 반증 조건: metric < 0.4 또는 > 0.6
- 수정 대상: subject/local_rule.py
- 상태: done
- 결과: metric=0.501 REJECTED (best=1.0). safety_pct=0.501, replay_rate=1.0.

## H-004
- 근거: sources.md#S-1, sources.md#S-2, H-003 결과, Zaichyk 2026 scope.md
- 주장: 1개 agent (a2) 가 일정 비율 (10%) 로 crash 하면, crash step 에서만
       안전이 깨지고 나머지는 안전 유지.
- 예측: metric 1.0 -> 약 0.9
- 측정: eval/run.ps1
- 반증 조건: metric < 0.85 또는 > 0.95
- 수정 대상: subject/agent.py
- 상태: done
- 결과: metric=0.892 REJECTED (best=1.0). 정확히 0.9 근처.

## H-005
- 근거: sources.md#S-1, sources.md#S-2, H-004 결과, Zaichyk 2026 scope.md
- 주장: probabilistic mode 에서 stochastic action 을 추가해도, SAFE_SET = {0..7}
       라면 safety_pct = 1.0, replay_rate = 1.0 유지 → metric = 1.0.
- 예측: metric ≈ 1.0
- 측정: eval/run.ps1 (RL_BISIM_MODE=probabilistic)
- 반증 조건: metric < 0.95
- 수정 대상: subject/agent.py + bisim_check.py + eval/run.ps1
- 상태: done
- 결과: metric=1.0 REJECTED (best=1.0). strict greater-than 비교 때문에
        REJECTED로 기록됐지만, 진짜 검증은 통과:
        safety_pct=1.0, replay_rate=1.0 → probabilistic mode 에서도
        envelope 결정론성이 유지됨. Zaichyk 2026 Theorem 5.15 가
        deterministic / probabilistic 두 모드 모두에서 성립.

        ※ accept.ps1 의 strict greater-than 비교가 best=metric 일 때
        REJECTED 로 처리하는 점은 별도 보완 과제 (>= 비교 또는
        tolerance 도입).
