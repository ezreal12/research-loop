# Hypotheses

## H-001
- 근거: sources.md#S-2 (Zaichyk reference impl), #S-3 (§5.13 stuttering bisimulation), #S-7 (default config). [배경 가정: Zaichyk reference impl(SAR_MAS_sim)을 단순화하는 자체 구현이 staged rollout 첫 단계로 가능하다는 전제.]
- 주장: subject/ 아래에 SAR_MAS_sim에서 핵심 개념(stuttering bisimulation + slice projection)만 보존한 **소형 N-에이전트 deterministic 시뮬레이터**를 PowerShell 또는 Python으로 구현할 수 있다. 시뮬레이터는 (a) global ontology O, (b) N agents each with slice O_a ⊂ O, (c) tick 기반 시간 진행, (d) 매 tick 마다 local_rule 검증 후 global_envelope 누적, (e) 마지막에 `subject/output.txt`에 정의된 키-값 형식 출력, 을 포함해야 한다.
- 예측: H-001 1라운드 후 eval/run.ps1 이 `metric=0; aux=0; aux2=0` 외의 값 (즉 subject/output.txt 가 존재하고 키-값 파싱 성공) 출력 → round exit code 0 (ACCEPTED). exit code 4 (NO-METRIC) 면 출력 형식 미준수.
- 측정: eval/run.ps1 의 마지막 줄. round exit code.
- 반증 조건:
  1. round 후 eval이 exit code 4 (NO-METRIC) → subject/output.txt 미생성 또는 형식 위반 → 가설 폐기.
  2. round 후 eval이 exit code 2 (TAMPERED) → eval 자체 문제 → 가설 폐기.
  3. round 후 metric == 0 이면 → global hold가 0인 run만 있거나, N이 비정상 → 부분 실패 (metric 자체는 방향성 있는 값).
  본 가설의 **acceptance criterion**: eval이 exit 0 + metric ∈ [0.0, 1.0] 범위 + aux/aux2 도 유한수. metric == 0 이어도 형식만 맞으면 가설 자체는 ACCEPT (baseline 구축 목적).
- 수정 대상: subject/ (PowerShell 또는 Python 스크립트)
- 상태: queued

## H-002
- 근거: sources.md#S-3 (Zaichyk §5.13 deterministic bisimulation), #S-5 (Theorem 5.2 monotonic coherence), #S-7 (deterministic default config). [배경 가정: clock sync + ontology 일치 + total order 가정 (S-3 §5.13 전제). metric 정의 (eval/run.ps1 의 product-of-counts 공식).]
- 주장: clean mode (clock 동기, ontology 일치, total message order, comm_prob=1.0, bad_update 없음) 의 deterministic 시뮬레이션에서 local_rule 검증 통과한 agent 비율이 높을수록 global invariant(global memory ontology-conformance) 도 유지되며, **metric >= 0.90** 이다.
- 예측: H-001 시뮬레이터를 clean mode (failure injection 없음) 로 10회 run → `eval/run.ps1` 출력 `metric >= 0.90; aux >= 0.90; aux2 == 0` (aux2=0 인 이유: failure_run_total = 0 이면 aux2=0).
- 측정: eval/run.ps1 의 마지막 줄.
- 반증 조건:
  1. metric < 0.80 → §5.13 정리의 핵심 (local → global 등가성) 가 시뮬레이션에서 재현되지 않음 → **가설 폐기** + A-3 metric 정의 재검토.
  2. metric ∈ [0.80, 0.90) → 부분 재현. 보조 가설로 메트릭 캘리브레이션 추가 가능 (H-005 후보).
  3. 0.80 ≤ metric < 0.90 인 경우 → accept with note (재현 부분 성공).
  4. eval 이 exit code 1 (REJECTED) 면 round 자체가 회귀 → 가설 자동 폐기.
- 수정 대상: subject/ 안의 simulation parameters (N, tick 수, comm_prob, bad_update)
- 상태: queued

## H-003
- 근거: sources.md#S-5 (Thm 5.2 ontology-conformance), #S-9 (Groote 2017 stuttering equivalence algorithm). [배경 가정: clock/order 가정 위배 시 bisimulation 약화는 S-3 §5.13의 전제. metric 정의는 eval/run.ps1 의 product-of-counts 공식.]
- 주장: failure injection (clock drift = 메시지 랜덤 delay 또는 ontology mismatch = 일부 agent가 다른 vocab 사용) 시 local→global 등가성이 약화되어 **metric < 0.50** 이 된다. 즉 deterministic mode 가정은 strict 함이 실증된다.
- 예측: H-001 시뮬레이터에 clock_drift probability=0.3 또는 ontology_mismatch_rate=0.2 같은 failure injection 을 추가한 10회 run → `metric < 0.50; aux < 0.50; aux2 > 0.30`.
- 측정: eval/run.ps1 의 마지막 줄.
- 반증 조건:
  1. metric >= 0.50 → failure injection이 local→global 등가성을 약화시키지 못함 → **가설 폐기**. Zaichyk §5.13의 가정 민감도가 시뮬에서 약하게 나타남.
  2. aux2 < 0.30 → failure 주입에도 global invariant가 거의 유지됨 → 위와 동일 폐기.
  3. failure injection 자체가 시뮬에 반영 안 되면 (failure_run_total == 0) → **가설 폐기** (가설의 전제 미충족).
  4. metric ∈ [0.50, 0.70) → 부분 약화. A-3 metric 캘리브레이션 필요.
- 수정 대상: subject/ 안의 simulation parameters (failure injection knobs)
- 상태: queued

## H-004
- 근거: sources.md#S-4 (Zaichyk §5.21 probabilistic bisimulation), #S-6 (250 agents / 11,325 updates evidence), #S-10 (probabilistic mode = replayable하지 않음)
- 주장: probabilistic mode (comm_prob < 1.0, i.i.d. 메시지 드롭) 에서도 Zaichyk §5.21의 probabilistic bisimulation 가정 하에 **metric >= 0.70** (lower bar; §5.21은 reliable refresh 가정) 이 유지된다.
- 예측: H-001 시뮬레이터를 probabilistic mode (comm_prob=0.9, i.i.d. drop) 로 10회 run → `metric >= 0.70; aux >= 0.70; aux2 >= 0`.
- 측정: eval/run.ps1 의 마지막 줄.
- 반증 조건:
  1. metric < 0.50 → probabilistic bisimulation 가정 자체가 깨짐 → **가설 폐기** + probabilistic mode spec 재작성.
  2. metric ∈ [0.50, 0.70) → §5.21의 가정 (reliable refresh) 이 실제 probabilistic 환경에서 약화됨. 부분 실패로 보고, §5.28 (dynamic semantic convergence under stochastic delivery) 와 비교 검토.
  3. aux < 0.50 → global invariant 자체가 깨짐 → §5.2 monotonic coherence 도 약화 → **가설 폐기**.
- 수정 대상: subject/ 안의 simulation parameters (comm_prob, drop_rate)
- 상태: queued
