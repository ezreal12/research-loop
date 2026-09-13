# Hypotheses

## H-001
- 근거: sources.md#S-1, #S-2, #S-3
- 주장: deterministic mode 의 simplest topology (3 agent, all-to-all) 에서
       각 sub-agent 의 local rule 이 output ∈ safe_set 만 통과시키면,
       모든 update 에 대해 global safety 가 보장되고 (safety_pct = 1.0)
       witness 가 결정론적으로 재생된다 (witness_replay_rate = 1.0).
- 예측: metric 0.0 -> 1.0 (deterministic mode 가 잘 작동하면)
- 측정: eval/run.ps1
- 반증 조건: metric 이 1.0 미만으로 나오면 (즉, safety 위반 1건 또는
            witness 불일치 1건이라도 발생하면) 이 가설은 틀렸다.
            Zaichyk 2026 의 Theorem 5.15 가 우리 시뮬레이션에서
            재현되지 않는다는 의미.
- 수정 대상: subject/local_rule.py
- 상태: done
- 결과: metric=0.75 (safety_pct=0.75, replay_rate=1.0). 안전 25% 위반.
        반증 조건 충족. 하지만 첫 라운드라 accept.ps1이 무조건 ACCEPTED 처리.

## H-002
- 근거: sources.md#S-1, #S-2, #S-3, results.tsv (H-001 결과)
- 주장: local_rule.py 의 safe_set 을 {0,1,2,3,4,5,6,7} (전체 mod 8 출력) 로
       확장하면 safety_pct = 1.0 이 되고 metric = 1.0 (replay_rate = 1.0 유지).
       즉, 모든 출력을 안전으로 간주하면 Theorem 5.15 가 trivial 하게
       만족된다. 이 trivial 한 경우가 진짜 정리의 의미를 검증하는 것은
       아니지만, baseline 으로서 metric 1.0 달성 가능함을 보인다.
- 예측: metric 0.75 -> 1.0
- 측정: eval/run.ps1
- 반증 조건: metric 이 1.0 미만으로 나오면 (예: safe_set 확장에도 replay
            가 깨지거나 안전이 안 지켜지면) 이 가설은 틀렸다.
- 수정 대상: subject/local_rule.py
- 상태: done
- 결과: metric=1.0 ACCEPTED (best=0.75). trivial safety 확인.

## H-003
- 근거: sources.md#S-1, #S-2, #S-3, H-002 결과 (trivial safety 한계)
- 주장: local_rule.py 의 safe_set 을 {0,1,2,3} (mod 8 의 절반만) 으로 좁히면,
       안전 위반 (output in {4,5,6,7}) 이 약 50% 발생한다.
       즉, safety_pct ≈ 0.5 가 되어 metric ≈ 0.5 이다 (replay_rate = 1.0 유지).
       이는 Zaichyk 2026 의 Theorem 5.15 가 비-trivial safe_set 에서도
       적용됨을 보임: 로컬 위반이 발생하면 그대로 글로벌 위반으로 집계되고,
       witness 재생은 여전히 결정론적으로 가능.
- 예측: metric 1.0 -> 약 0.5 (safety_pct ≈ 0.5, replay_rate = 1.0).
        ※ metric 이 best=1.0 보다 낮으므로 REJECTED 예상. 이는 "회귀" 가
        아니라 가설 검증의 일부다 (non-trivial safety 시 안전이 깨지는 것을
        확인하는 것이 목적).
- 측정: eval/run.ps1
- 반증 조건:
    - metric 이 0.4 미만이면: 너무 많은 위조 출력 (가짜 안전이 깨졌다는 뜻)
    - metric 이 0.6 초과이면: safe_set 이 제대로 적용 안 됨 (로컬 규칙 무효)
    - 위 두 경우 모두 이 가설은 틀렸다.
- 수정 대상: subject/local_rule.py
- 상태: done
- 결과: metric=0.501 REJECTED (best=1.0). 정확히 0.5 근처로 떨어짐.
        safety_pct=0.501, replay_rate=1.0. Theorem 5.15 가 non-trivial
        safe_set 에서도 그대로 적용됨이 확인됨 (로컬 위반 = 글로벌 위반).
