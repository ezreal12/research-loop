# Hypotheses

> 2026-09-13 업데이트: metric 정의가 (local_pass × global_hold) / (total_runs × n_agents) 에서 **clean_hold_rate × (1 - failure_hold_rate)** (local→global discrimination power) 로 변경됨. H-002/H-003 의 metric 해석도 그에 맞춰 갱신.

## H-001
- 근거: sources.md#S-2 (Zaichyk reference impl), #S-3 (§5.13 stuttering bisimulation), #S-7 (default config). [배경 가정: Zaichyk reference impl(SAR_MAS_sim)을 단순화하는 자체 구현이 staged rollout 첫 단계로 가능하다는 전제.]
- 주장: subject/ 아래에 SAR_MAS_sim에서 핵심 개념(stuttering bisimulation + slice projection)만 보존한 **소형 N-에이전트 deterministic 시뮬레이터**를 PowerShell로 구현할 수 있다. 시뮬레이터는 (a) global ontology O, (b) N agents each with deterministic slice O_a ⊂ O, (c) tick 기반 시간 진행, (d) 매 tick 마다 local_rule 검증 후 global_envelope 누적, (e) clean vs failure injection 모드 교대, (f) 마지막에 `subject/output.txt`에 정의된 키-값 형식 출력, 을 포함해야 한다.
- 예측: round 후 eval/run.ps1 이 metric ∈ [0.0, 1.0] 범위 값 출력 → exit 0 (ACCEPTED). exit 4 면 출력 형식 미준수.
- 측정: eval/run.ps1 의 마지막 줄. round exit code.
- 반증 조건:
  1. round 후 eval이 exit code 4 (NO-METRIC) → subject/output.txt 미생성 또는 형식 위반 → 가설 폐기.
  2. round 후 eval이 exit code 2 (TAMPERED) → eval 자체 문제 → 가설 폐기.
- 수정 대상: subject/run.ps1
- 상태: done (subject/run.ps1 ACCEPTED in commit a69271e)

## H-002
- 근거: sources.md#S-3 (Zaichyk §5.13 deterministic bisimulation), #S-5 (Theorem 5.2 monotonic coherence), #S-7 (deterministic default config). [배경 가정: clock sync + ontology 일치 + total order 가정 (S-3 §5.13 전제). metric 정의 (clean_hold_rate × (1 - failure_hold_rate)).]
- 주장: clean mode (failure injection 없는 run) 에서 global invariant 가 항상 유지되어 **clean_hold_rate = 1.0** 이다. 즉 §5.13 의 stuttering bisimulation 정리가 시뮬레이션에서 재현된다.
- 예측: H-001 시뮬레이터 10회 run (clean/failure 교대) → clean_hold_rate = 1.0 → metric = clean_hold_rate × (1 - failure_hold_rate) = 1.0 × (1 - 0.0) = 1.0 (단, failure 모드가 글로벌 invariant 를 깨면).
- 측정: eval/run.ps1 의 마지막 줄 (metric=1.0).
- 반증 조건:
  1. clean_hold_rate < 0.80 → §5.13 정리의 핵심 (local → global 등가성) 가 깨짐 → **가설 폐기**.
  2. metric ∈ [0.80, 1.0) → 부분 재현 (메트릭 캘리브레이션 필요).
- 수정 대상: subject/run.ps1 의 clean-mode 파라미터 (기본값)
- 상태: done (round commit d9047ff ACCEPTED with metric=1.0)

## H-003
- 근거: sources.md#S-5 (Thm 5.2 ontology-conformance), #S-9 (Groote 2017 stuttering equivalence algorithm). [배경 가정: clock/order 가정 위배 시 failure-mode 에서 global invariant 깨짐. Zaichyk §5.13 의 strict assumption.]
- 주장: failure injection (clock drift probability=0.3 또는 ontology mismatch=0.25) 시 **failure_hold_rate = 0.0** 이다 (어떤 failure run 도 global invariant 를 유지하지 못함). 즉 deterministic mode 의 가정이 strict 함이 실증된다.
- 예측: H-001 시뮬레이터 10회 run (clean/failure 교대, failure mode 에서 cd=0.3, om=0.25) → failure_hold_rate = 0.0 → metric = clean_hold_rate × (1 - 0.0) = 1.0. 즉 **metric = 1.0 이면 clean fully holds + failure fully breaks (perfect discrimination)**.
- 측정: eval/run.ps1 의 마지막 줄.
- 반증 조건:
  1. failure_hold_rate > 0.20 → failure mode 에서도 global invariant 가 유지됨 → **가설 폐기** (Zaichyk §5.13 가정 민감도가 시뮬에서 약함).
  2. clean_hold_rate < 1.00 (with our default sim) → clean mode 도 깨짐 → **가설 폐기**.
- 수정 대상: subject/run.ps1 의 failure injection 파라미터
- 상태: done (round commit f4dd368 ACCEPTED with metric=1.0, aux2=1.0)

## H-004
- 근거: sources.md#S-4 (Zaichyk §5.21 probabilistic bisimulation), #S-6 (250 agents / 11,325 updates evidence), #S-10 (probabilistic mode = replayable하지 않음). [배경 가정: probabilistic bisimulation 의 reliable refresh 가정 하에서만 metric 정의가 적용됨.]
- 주장: probabilistic mode (comm_prob < 1.0, i.i.d. 메시지 드롭) 에서도 clean_hold_rate > 0.5 (lower bar; §5.21은 reliable refresh 가정) 이 유지된다.
- 예측: H-001 시뮬레이터를 probabilistic mode (comm_prob=0.9) 로 10회 run → `metric >= 0.50; aux >= 0.50; aux2 >= 0`. (probabilistic mode 는 별도 구현 필요 — comm_prob 파라미터로 메시지 드롭 시뮬레이션)
- 측정: eval/run.ps1 의 마지막 줄.
- 반증 조건:
  1. metric < 0.30 → probabilistic bisimulation 가정 자체가 깨짐 → **가설 폐기** + probabilistic mode spec 재작성.
  2. metric ∈ [0.30, 0.50) → §5.21의 가정 (reliable refresh) 이 실제 probabilistic 환경에서 약화됨. §5.28 (dynamic semantic convergence under stochastic delivery) 와 비교 검토.
  3. aux < 0.30 → global invariant 자체가 깨짐 → **가설 폐기**.
- 수정 대상: subject/run.ps1 에 comm_prob 파라미터 추가 필요
- 상태: done (round commit 40cc7d5 ACCEPTED with metric=1.0; comm_prob=0.9 에서도 clean_hold + failure_break 완벽 판별)


## H-005
- 근거: INTERNAL_BACKLOG.md A1 (probe-3-scale reproducible at N >= 6); sources.md#S-3 (§5.13 disjointness threshold). [배경: A1 버그로 v0.1 의 metric=1.0 은 trivial disjointness 였을 가능성 (적대 검증 §9.3).]
- 주장: A1 fix 후 (`Get-AllowedKey` 가 12-cell lattice 에서 wrap-around mod), N=10 / Runs=10 / alternating failure 에서 **failure_hold_rate >= 0.4** 이다. 즉 disjointness 가 trivial 한 상태에서 벗어나, failure mode 의 override 가 실제 metric 에 반영된다.
- 예측: eval/run.ps1 출력의 `failure_global_hold_total/failure_run_total >= 0.40` (= override 가 비-zero 비율 성공). 동시에 `clean_hold_rate` 가 0.6 이상으로 떨어지지 않으면 OK.
- 측정: eval/run.ps1 의 metric 과 auxiliary 출력.
- 반증 조건:
  1. failure_hold_rate == 0.0 ⇒ fix 가 실제로 wrap 동작 안 함, 또는 override 가 여전히 안 잡힘 ⇒ **가설 기각** (코드 또는 값 매핑 검토).
  2. clean_hold_rate == 0.0 ⇒ fix 가 clean 까지 깨뜨림 ⇒ **가설 기각** (wrap 이 너무 빈번).
- 측정 대상: subject/run.ps1 (fix 적용 후)
- 상태: queued


## H-006
- 근거: INTERNAL_BACKLOG.md P0-A5 (외부 failure mode 제어). [배경: v0.1 의 sim 은 alternating 하드코딩되어 library 사용자가 failure mode 를 externally trigger 못 했음.]
- 주장: `subject/run.ps1 -FailureMode {clean,failure,alternating,all-failure}` parameter 가 4 mode 모두 정의된 명세로 작동. (clean → 0 failure runs, alternating → ~5/10, failure=all-failure → 10/10).
- 예측: `-FailureMode=failure` 일 때 output.txt 의 failure_run_total=10, global_hold_total=0. `-FailureMode=clean` 일 때 failure_run_total=0, global_hold_total=10. 두 mode 의 metric 이 의미 있게 다름.
- 측정: subject 를 -FailureMode={clean,failure} 각각으로 돌려서 output.txt 확인. 그 자체가 evidence.
- 반증 조건:
  1. -FailureMode=failure 에서 failure_run_total != 10 ⇒ 인터페이스 미작동 ⇒ 가설 기각.
  2. -FailureMode=clean 에서 failure_run_total != 0 ⇒ 인터페이스 미작동 ⇒ 가설 기각.
- 수정 대상: subject/run.ps1 (param 블록 + isFailure switch)
- 상태: queued


## H-007
- 근거: INTERNAL_BACKLOG.md P0-A7 (§5.6 liveness / convergence_tick). [배경: v0.1/v0.2 초안은 safety 만 측정. Zaichyk §5.6 의 slice convergence 시간 메트릭이 잆었음.]
- 주장: subject/run.ps1 에 `lastUpdateTick` 트랙킹 도입 + output.txt 의 두 new line (`convergence_tick_sum`, `convergence_tick_count`) 추가. alternating mode (default) 10 runs / N=10 / ticks=30 에서 convergence_tick_count = 10 (모든 run 에 update 있었음).
- 예측: subject output.txt 의 끝 두 줄에 `convergence_tick_count=10`과 `convergence_tick_sum>=50` 출력. eval 의 metric 은 0.6-1.0 사이 이면 OK (A7 은 metric 자체를 바꾸는 게 아니라 추가 메트릭 도입).
- 측정: subject 직접 실행 후 output.txt 끝 두 줄.
- 반증 조건:
  1. convergence_tick_count=0 ⇒ 로직 미작동 ⇒ 가설 기각.
  2. convergence_tick_sum이 0 이하 ⇒ lastUpdateTick 가 안 갱신됨 ⇒ 가설 기각.
  3. eval 이 새 field 를 ignore 함 ⇒ OK (total_runs 같은 기존 field는 여전히 match).
- 수정 대상: subject/run.ps1 (lastUpdateTick, output lines)
- 상태: queued



## H-008
- 근거: INTERNAL_BACKLOG.md P0-A2 (replay attack 방어). [배경: sig 가 (agentId|etype|color|status|tick) 만 hash – sequence 없음. probe-multi-prop 에서 동일 input 두 번 emit 시 sig 동일.]
- 주장: `Get-Signature` 에 per-run monotonic `Seq` 인자 추가. 동일 input 도 distinct sig. reproducibility 도 유지 (seed=42 에서 convergence_tick_sum=145 동일).
- 예측: subject 직접 검증에서 OLD 함수 (seq 없음)는 같은 input 두 번에 같은 sig 770bbee7. NEW 함수 (seq 인자)는 같은 input 도 5개의 distinct sig 출력. 또 subject 의 default seed=42 결과는 A7 일치 (local_pass_total=2553).
- 측정: 합성 검증을 직접 실행 후 OLD=같은 sig, NEW=다른 sig 확인.
- 반증 조건:
  1. OLD/NEW 가 둘 다 같은 sig ⇒ seq 가 sig input 에 안 포함됨 ⇒ 가설 기각.
  2. subject 에서 convergence_tick_sum 이 A7 의 145 와 다름 ⇒ reproducibility 깨짐 ⇒ 가설 기각.
- 수정 대상: subject/run.ps1 (Get-Signature + proposalSeq counter + global var reset)
- 상태: queued


## H-009
- 근거: INTERNAL_BACKLOG.md P0-A3 (64-bit sig 확장). [배경: probe-2-birthday 에서 100K 안에 62761번째에서 collision.]
- 주장: `Get-Signature` 가 hash 의 8 byte (64-bit) 를 반환. 32-bit (4 byte) 와 비교하여 birthday-bound 가 65K 에서 4G 로 증가.
- 예측: 합성 검증 (verify_a3)에서 32-bit 가 100K 안에 collision, 64-bit 가 collision 없음. subject default seed=42 결과는 reproducibility 유지 (local_pass_total=2553 등 H-008 일치).
- 측정: 합성 검증 함수 직접 실행 후 32-bit=collision 위치, 64-bit=none in 100K.
- 반증 조건:
  1. 64-bit 100K 안에 collision ⇒ A3 fix 잘못 적용 ⇒ 가설 기각.
  2. subject seed=42 결과 변동 (예: local_pass_total != 2553) ⇒ reproducibility 깨짐 ⇒ 가설 기각.
- 수정 대상: subject/run.ps1 (Get-Signature 의 [0..7] )
- 상태: queued


## H-010
- 근거: INTERNAL_BACKLOG.md P1-A4 (HMAC 입력). [배경: sig 계산이 raw SHA-256 – secret 없음. 누구나 sig 계산 가능 = 누구나 proposal 위조 가능.]
- 주장: `Get-Signature` 를 raw SHA-256 → HMAC-SHA-256 로 교체. -Secret arg / env var SF_BISIM_SECRET / default fallback 3단계 우선순위. reproducibility 유지 (A2/A3 와 같음).
- 예측: (a) verify_a4 에서 다른 secret 으로는 다른 sig, 같은 secret 으로는 같은 sig. (b) HMAC sig 은 raw SHA-256 sig 와 다름. (c) subject seed=42 default 결과는 H-009 일치 (local_pass_total=2553 등).
- 측정: verify_a4 + subject seed=42 실행.
- 반증 조건:
  1. 같은 secret 에서 다른 sig ⇒ HMAC 입력 미동일 ⇒ 가설 기각.
  2. default seed=42 결과 변동 (예: local_pass_total != 2553) ⇒ reproducibility 깨짐 ⇒ 가설 기각.
- 수정 대상: subject/run.ps1 (param Secret, secret resolution, Get-Signature to HMAC)
- 상태: queued

## H-011
- 근거: INTERNAL_BACKLOG.md P1-4.11 (fail-closed 모드). [배경: invariant 위반 시 현재 default 동작은 sk
ip — 운영자가 "당장 멈춰라" 를 명시적으로 요청할 수 없음.]
- 주장: -FailClosed switch 추가. fail-closed 시 invariant 위반 발견 즉시 exit 5.
- 예측: (a) -FailClosed 없이 failure mode → 정상 완료 exit 0. (b) -FailClosed + failure mode → exit 5, output.txt 미작성. (c) -FailClosed + clean mode → exit 0 (no violation).
- 측정: fail_closed verification (default + switch on).
- 반증 조건:
  1. -FailClosed + failure mode 가 exit 5 가 아님 ⇒ abort 로직 미작동.
  2. -FailClosed 없이 failure mode 가 exit 0 이 아니거나 output 누락 ⇒ 회귀.
- 수정 대상: subject/run.ps1 ([bool]→[switch] $FailClosed, L208-211 exit 5 분기)
- 상태: queued


## H-012
- 근거: INTERNAL_BACKLOG.md P1-4.6 + P1-4.7 (tamper-evident log + append-only chain). [배경: output.txt 가 매 round 마다 overwrite, HMAC 도 raw SHA-256 — 위조 가능, 변조 탐지 불가.]
- 주장: per-run JSON entry를 subject/log/ 아래에 append-only 로 쓰고, 각 entry 의 sig=HMAC(prev_hash || ts || canonical_json) 로 체인. chain-head 는 마지막 entry 의 sig. tampered entry 는 recompute HMAC 와 stored sig mismatch 로 탐지.
- 예측: (a) subject/log/run-0000.json ... run-NNNN.json 작성, chain-head 작성. (b) output.txt 에 chain_head= 키 추가 (backward-compat). (c) 한 entry 변조 시 recomputed sig ≠ stored sig ⇒ TAMPER DETECTED.
- 측정: chain integrity verification (verify_h012_chain.ps1).
- 반증 조건:
  1. chain 디렉토리 비어있거나 chain-head 미생성 ⇒ 작성 로직 미작동.
  2. output.txt 가 기존 eval 과 호환 안 됨 (key=value 누락) ⇒ 회귀.
  3. tampered entry 도 recomputed 와 stored 가 일치 ⇒ HMAC 체인 broken.
- 수정 대상: subject/run.ps1 (New-ChainEntry + per-run entry write + chain-head write)
- 상태: queued



## H-013
- 근거: INTERNAL_BACKLOG.md P2-1.11 (cross-platform PS Core). [배경: subject는 PS 5.1 에서만 검증됨. Linux/macOS 환경에서 동일 결과 보장 안 됨.]
- 주장: subject/portability_audit.ps1 추가 — subject/run.ps1 의 PowerShell cmdlet 및 .NET System.* 타입 사용을 정적으로 allow-list 대조하여 cross-platform 호환성을 검증. 통과 시 output.txt에 portability=pass 추가.
- 예측: (a) audit 스크립트 단독 실행: `portability=pass` 출력, exit 0. (b) run.ps1 호출 시 output.txt에 portability=pass 라인 추가. (c) eval 호환성: `portability=...` 는 non-int 이므로 eval regex 가 silently skip, metric=1 유지.
- 측정: portability_audit.ps1 직접 실행 + run.ps1 표준 호출 결과 확인.
- 반증 조건:
  1. portability_audit.ps1 가 non-Windows PS Core 에서 실제로 동일한 pass 를 내지 못함 ⇒ allow-list 부족.
  2. audit 통과 후에도 eval metric 회귀 (audit 가 output.txt 형식을 깸) ⇒ wiring 오류.
  3. run.ps1 에서 audit 호출 시 exit code 비검증 ⇒ wiring 통과하지만 실제 못움직임.
- 수정 대상: subject/portability_audit.ps1 (신규 173 lines), subject/run.ps1 (audit 호출 + output.txt 라인 추가)
- 상태: queued


## H-014
- 근거: INTERNAL_BACKLOG.md P2-A6 (per-tick monotonicity). [배경: subject는 run 끝에서만 invariant 체크. 중간에 깨졌다 마지막에 회복하면 통과 — Zaichyk §5.2 위반 미세 진단 불가.]
- 주장: Test-Invariant 헬퍼 추출. 매 tick 끝에 호출하여 transient 위반 횟수를 monotonicity_violations 누적. 집계 후 summary output.txt 에 라인 추가. eval regex 는 unknown key 를 silently 0 처리 ⇒ back-compat 유지.
- 예측: (a) sanity test (Runs=2, Ticks=3, seed=42, alternating) 에서 monotonicity_violations >= 0 (대체로 0~3 사이). (b) eval metric 여전히 1.0 (regression 없음). (c) output.txt 에 monotonicity_violations=N 라인 추가.
- 측정: parse_check.ps1 통과 + subject 직접 실행 결과.
- 반증 조건:
  1. parse_check FAIL (부등호 brace) ⇒ wiring 오류.
  2. monotonicity_violations 가 항상 0 이면 probe 미동작 ⇒ wiring 실패.
  3. eval metric 회귀 ⇒ wiring 이 summary 라인 형식 깸.
- 수정 대상: subject/run.ps1 (Test-Invariant 헬퍼, per-tick probe, summary 라인)
- 상태: queued


## H-015
- 근거: INTERNAL_BACKLOG.md P2-2.8 (§5.8 bounded comm scalability). [배경: Zaichyk §5.8 의 communication cost Θ(d) 가정이 검증 안 됨. simulator 가 N 확대 시 어떻게 점차하는지 불명.]
- 주장: subject/scalability_bench.ps1 — N ∈ {6, 12, 24, 48}, Runs=3, Ticks=30, alternating failure mode 로 local_pass_total (proxy for proposal count) + wall-clock elapsed_ms 측정. 로컬 N scaling (proposal per agent bounded by 12-cell lattice) 가 선형 또는 sub-linear 이어야 함.
- 예측: (a) bench 는 4개 JSON 라인 출력, 전부 {elapsed_ms, N, runs, ticks, local_pass_total, ...}. (b) local_pass_total ratio 가 인접 N 에서 4x±0.5x 범위 (이론 4x ⇒ 2x per 2x doubling). (c) eval metric 회귀 없음 (bench 는 stand-alone artifact, run.ps1 의 default path 미변경).
- 측정: scalability_bench.ps1 직접 실행 + 결과 inspection.
- 반증 조건:
  1. bench 가 N=48 에서 hang 또는 crash ⇒ wiring 오류.
  2. local_pass_total ratio 가 인접 N 간 4x 초과 (super-linear ⇒ 단순 → 복잡 알고리즘 미학 없음) ⇒ 단순 bound 깨짐.
  3. eval metric 이 1.0 이 아니면 회귀.
- 수정 대상: subject/scalability_bench.ps1 (신규 65 lines)
- 상태: queued


## H-016
- 근거: INTERNAL_BACKLOG.md P2-3.1 (NTP / leap second skew). [배경: 분산 환경 time 모델이 안 잡혀 있음. tick-counter 만 있고 진짜 clock drift 미검증.]
- 주장: subject/run.ps1 에 -NtpOffsetMs=0, -LeapSecondTick=-1 추가. proposal 시그와 메모리 entry 의 tick 값을 effectiveTick = tick + nt
pTickDelta 로 교정. default = 0 / -1 → base 확정 시 시드=42 결과 그대로.
- 예측: (a) default args ⇒ output.txt 의 local_pass_total=2553, monotonicity_violations=5 (변하지 않음). (b) -NtpOffsetMs 1000 -LeapSecondTick 5 ⇒ chain_head와 convergence_tick_sum 변경 (기제 1.0=4
9e0cc8e -> 52ca79a9, convergence 145 -> 155). (c) eval metric 1.0 유지 (default round).
- 측정: parse_check + default sanity + off-default sanity.
- 반증 조건:
  1. parse_check FAIL ⇒ param-block brace 오작동.
  2. default args 에서 chain_head/monotonicity 변경 ⇒ baseline 재현성 깨짐.
  3. off-default 가 default 와 동일 ⇒ wiring x.
- 수정 대상: subject/run.ps1 (-NtpOffsetMs, -LeapSecondTick, 2 summary lines)
- 상태: queued


## H-017
- 근거: INTERNAL_BACKLOG.md P2-3.5 (agent_id uniqueness). [배경: 현재 agent_id 합성 ("a$ai") 만 있고 uniqueness 자가검증 없음.]
- 주장: subject/run.ps1 에 [string[]] $AgentIdPrefixes = @() 추가. default → 'a0'..'aN-1' (unique). N>prefixes → 모듈러 래핑 (충돌 가능). per-run extras-based 충돌 카운터 ($AgentIds.Count - $idSet.Count) 추가. summary output.txt 에 agent_id_collisions=N 라인 추가.
- 예측: (a) default args → agent_id_collisions=0, 다른 baseline (local_pass_total=2553, monotonicity_violations=5) 유지. (b) eval metric 1.0 유지. (c) port
ability=pass 유지.
- 측정: parse_check + default-args sanity 실행.
- 반증 조건:
  1. parse_check FAIL (param-block 중괄호 깨짐).
  2. default args 에서 agent_id_collisions 변경 ⇒ baseline 재현성 깨짐.
  3. eval metric 회귀.
- 수정 대상: subject/run.ps1 ($AgentIdPrefixes, $AgentIds, $agentIdCollisions, summary 라인).
- 상태: queued


## H-018
- 근거: INTERNAL_BACKLOG.md P2-10.1 (시각화). [배경: subject의 핵심 지표 (chain_heads, monotonicity, portability) 가 output.txt 에 key=value 라인으로만 존재. 운영자는 줄글 숫자를 보지 못함.]
- 주장: subject/visualize.ps1 — output.txt + subject/log/ 를 읽어 ASCII summary 출력. clean/failure 분리 비율, chain integrity (on-disk head vs output chain_head), 최근 5 run sig. PS Core에 스크립트 전체 의존성 없음.
- 예측: (a) visualize.ps1 직접 실행 시 ASCII summary + verdict 라인 출력, exit 0. (b) eval metric 변화 없음 (read-only 스크립트). (c) input이 올바르면 chain integrity OK.
- 측정: parse_check + visualize.ps1 직접 실행.
- 반증 조건:
  1. param() 위치 오류로 구문 분석 실패.
  2. eval metric 회귀 (read-only 미성립).
  3. integrity 판단 오류 (on-disk != output 인데 OK ”.
- 수정 대상: subject/visualize.ps1 (신규 118 lines).
- 상태: queued







## H-019
- 근거: INTERNAL_BACKLOG.md P2-10.2 (자세한 에러 메시지). [배경: invariant 위반 시 출력은 테스트-호환성이 높은 간단한 reason 한 줄 ('non-conformant: ...'). 운영자가 위반 맥락 (agent, sig, 직전 memory entry) 을 얻으려면 로컬 디버깅이 필요.]
- 주장: subject/run.ps1 에 Write-VerboseLogEntry 헬퍼 추가 — Test-Invariant 위반 때마다 subject/log/verbose.log 에 'VERIFIER-VERBOSE|ts=...|source=per_tick|run=...|tick=...|reason=...|offending_idx=...|prev_sig=...|off_sig=...' 로컬 기록. stdout 에 안 찍음, eval path 와 격리. summary 에 verbose_log_lines=N 추가.
- 예측: (a) default args → baseline 모든 지표 유지 (local_pass_total=2553, monotonicity_violations=5) + verbose_log_lines=10 (per-tick 위반 및 final 위반 합). (b) eval metric 1.0 유지. (c) subject/log/verbose.log 파일 존재, 구조화 VERIFIER-VERBOSE 라인 있음.
- 측정: parse_check + default-args sanity 실행.
- 반증 조건:
  1. parse_check FAIL.
  2. baseline 다른 값 (eval 회귀).
  3. eval metric 1.0 아님.
- 수정 대상: subject/run.ps1 (Write-VerboseLogEntry 헬퍼, per-tick hook, final hook, verbose_log_lines 집계).
- 상태: queued

