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
- 상태: queued
