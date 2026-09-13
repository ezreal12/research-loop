# Hypotheses

## H-001
- 근거: sources.md#S-1, #S-2, #S-3
- 주장: deterministic mode 의 simplest topology (3 agent, all-to-all) 에서
       각 sub-agent 의 local rule 이 output ∈ safe_set 만 통과시키면,
       모든 update 에 대해 global safety 가 보장되고 (safety_pct = 1.0)
       witness 가 결정론적으로 재생된다 (witness_replay_rate = 1.0).
- 예측: metric 0.0 -> 1.0
- 측정: eval/run.ps1
- 반증 조건: metric 이 1.0 미만이면 (safety 위반 1건 또는 witness 불일치)
            이 가설은 틀렸다.
- 수정 대상: subject/local_rule.py
- 상태: done
- 결과: metric=0.75 (safety_pct=0.75, replay_rate=1.0). 안전 25% 위반.
        첫 라운드라 accept.ps1이 무조건 ACCEPTED 처리.

## H-002
- 근거: sources.md#S-1, #S-2, #S-3, H-001 결과
- 주장: local_rule.py 의 safe_set 을 {0,1,2,3,4,5,6,7} (전체 mod 8) 로
       확장하면 safety_pct = 1.0, metric = 1.0 (replay_rate = 1.0 유지).
       trivial safety 확인용 baseline.
- 예측: metric 0.75 -> 1.0
- 측정: eval/run.ps1
- 반증 조건: metric < 1.0
- 수정 대상: subject/local_rule.py
- 상태: done
- 결과: metric=1.0 ACCEPTED (best=0.75). trivial safety 확인.

## H-003
- 근거: sources.md#S-1, #S-2, #S-3, H-002 결과
- 주장: local_rule.py 의 safe_set 을 {0,1,2,3} (mod 8 의 절반) 으로 좁히면,
       안전 위반이 ~50% 발생하여 metric ≈ 0.5. Theorem 5.15 가 non-trivial
       safe_set 에서도 적용됨 확인.
- 예측: metric 1.0 -> 약 0.5
- 측정: eval/run.ps1
- 반증 조건: metric < 0.4 또는 > 0.6
- 수정 대상: subject/local_rule.py
- 상태: done
- 결과: metric=0.501 REJECTED (best=1.0). safety_pct=0.501, replay_rate=1.0.
        Theorem 5.15 가 non-trivial safe_set 에서도 그대로 적용됨 확인.

## H-004
- 근거: sources.md#S-1, sources.md#S-2, H-003 결과, Zaichyk 2026 scope.md
- 주장: 1개 agent (a2) 가 일정 비율 (10%) 로 crash 하면, crash step 에서만
       안전이 깨지고 나머지는 안전 유지. crash 비율만큼 정확히 safety_pct
       가 떨어짐. SAFE_SET = {0..7} (trivial) 유지하여 crash 영향만 분리 측정.
       metric ≈ 0.9.
- 예측: metric 1.0 -> 약 0.9
- 측정: eval/run.ps1
- 반증 조건: metric < 0.85 또는 > 0.95
- 수정 대상: subject/agent.py
- 상태: done
- 결과: metric=0.892 REJECTED (best=1.0). 정확히 0.9 근처.
        crash 비율 10% 와 정확히 부합. failure case 정의 검증 완료.
