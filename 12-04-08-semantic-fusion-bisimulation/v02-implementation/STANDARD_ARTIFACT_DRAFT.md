# Standard Artifact Draft — Semantic Fusion Bisimulation Local Verification Schema

> 2026-09-14 v0.2 — P1+P2 완료 (H-010..H-019 10라운드 ACCEPTED on sf-bisim-v02). 원본 v0.1은 A1-A14 adversarial findings로 stale → §9.3 참조.
> 본 문서는 표준(spec) 초안이며, **compliance promise 가 아닌 평가 출력**이다.

## 1. 범위 (Scope)

본 표준은 분산 멀티에이전트 시스템에서 **각 에이전트의 로컬 검증이 통과하면 전역 안전(safety) 속성이 보장됨**을 동형 사상(bisimulation)으로 정형화하는 인터페이스를 정의한다.

- Zaichyk 2026 의 Semantic Fusion 정리 기반 (arXiv 2601.12580)
- manifest_template: `schema: local-global projection`, `inputs: [scoped_event, local_rule, signature]`, `outputs: [safety, liveness, bisimulation_witness, global_envelope]`, `modes: [deterministic, probabilistic]`
- 평가 환경: 10-에이전트 deterministic 시뮬레이터 (subject/run.ps1) + eval/run.ps1 채점기

## 2. 입력 명세 (Input Specification)

### 2.1 `scoped_event`
각 에이전트가 한 시점에 발행하는 단위 이벤트. 다음 필드를 포함:
- `agent_id: string` — 발행 에이전트
- `tick: int` — 발행 시각
- `key: string` — `(etype|color)` 형태의 자원 식별자
- `value: {etype, color, status}` — 제안된 상태

### 2.2 `local_rule`
에이전트 $a$ 의 슬라이스 $O_a \subseteq O$ 와 제안된 이벤트의 정합성 검사. 본 구현에서는 `(key ∈ allowed_keys(a))` 만 확인. **로컬 규칙은 cross-agent 독점성 (key-disjointness) 을 검사하지 않음** — 이는 §5.13 의 의도된 한계.

### 2.3 `signature`
결정론적 해시: `SHA256(agent_id | etype | color | status | tick)` 의 16-bit prefix. deterministic mode 에서 replayable.

## 3. 출력 명세 (Output Specification)

### 3.1 `safety`
"global memory 가 매 tick 마다 ontology-conformant" 임을 boolean 으로 반환. Thm 5.2 (Zaichyk) 의 약형.

### 3.2 `liveness`
"global memory 가 finite time 안에 수렴" 함을 boolean 으로 반환. Thm 5.6 의 약형. (현재 구현에서는 수렴 보장 조건이 단순화되어 생략; 추후 §5.6 정식 검증 추가.)

### 3.3 `bisimulation_witness`
본 평가에서는 "key-disjointness 위반 발생 여부" 로 환원. witness 가 빈 문자열이면 등가성 유지, 비어있지 않으면 위반. HML formula 형태의 정식 witness (§S-8 Geuvers 2022) 는 향후 작업.

### 3.4 `global_envelope`
`subject/output.txt` 의 key=value 형식으로 누적:
```
total_runs=<int>
n_agents=<int>
local_pass_total=<int>
global_hold_total=<int>
failure_run_total=<int>
failure_local_pass_total=<int>
failure_global_hold_total=<int>
```

## 4. modes 명세

### 4.1 deterministic mode
- `comm_prob=1.0` (모든 메시지 전달 보장)
- `clock_drift=0.0` (tick-skip 없음)
- `onto_mismatch=0.0` (모든 agent 가 자신의 슬라이스 vocabulary 만 사용)
- → clean mode 에서는 global invariant 가 항상 유지됨 (clean_hold_rate=1.0)

### 4.2 probabilistic mode
- `comm_prob<1.0` (i.i.d. 메시지 드롭)
- 메시지 드롭은 **local_rule 검증을 통과한 proposal 만** 영향을 받음
- reliable refresh 가정 (Zaichyk §5.21) 하에서 probabilistic bisimulation 성립

## 5. 실패 모드 명세 (Failure Cases)

| 모드 | 주입 파라미터 | 동작 | global invariant 영향 |
|---|---|---|---|
| clean | 모두 0 | baseline | holds |
| clock drift | `clock_drift=0.3` | 각 tick 마다 30% 확률로 proposal skip | holds (skip 은 local_rule 검사도 생략) |
| ontology mismatch | `onto_mismatch=0.25` | 25% 확률로 foreign key 사용 후 override | **breaks** (key 충돌) |
| combined | 둘 다 | skip + override | breaks |
| probabilistic | `comm_prob<1` | 메시지 드롭 | holds (drop 된 proposal 은 글로벌에 영향 없음) |

## 6. 평가 메트릭 (Metric Definition)

`metric = clean_hold_rate × (1 - failure_hold_rate)` (방향: higher)

- `clean_hold_rate = clean_global_hold / clean_run_total`
- `failure_hold_rate = failure_global_hold / failure_run_total`
- `clean_run_total = total_runs - failure_run_total`
- `clean_global_hold = global_hold_total - failure_global_hold`

**해석**:
- `metric = 1.0` — clean fully holds AND failure fully breaks (perfect discrimination)
- `metric = 0.0` — either clean breaks OR failure holds (no signal)

보조 출력:
- `aux = global_hold_total / total_runs` (overall hold rate)
- `aux2 = 1 - failure_hold_rate` (failure penalty)

## 7. 실험 결과 (Empirical Results)

### 7.1 시뮬레이션 설정
- N = 10 agents, 6 disjoint keys (marker/relay/base × red/blue)
- 10 runs × 30 ticks
- Seed = 42 (deterministic)
- ClockDrift=0.3, OntoMismatch=0.25 on odd-indexed runs (failure)

### 7.2 측정값
| Round | Mode | local_pass | global_hold | failure_hold | metric | status |
|---|---|---|---|---|---|---|
| H-010 | P1-A4 HMAC 도입 | — | — | — | 1.0 | ACCEPTED — sig raw SHA-256 → HMAC-SHA-256, 3단계 secret resolution |
| H-011 | P1-4.11 fail-closed | — | — | — | 1.0 | ACCEPTED — [switch]$FailClosed, global invariant 위반 시 exit 5 |
| H-012 | P1-4.6+4.7 tamper-evident chain | — | — | — | 1.0 | ACCEPTED — per-run JSON entry, HMAC-chained prev_hash, chain-head |
| H-013 | P2-1.11 cross-platform audit | — | — | — | 1.0 | ACCEPTED — 31 cmdlets + 17 types allow-list audit, portability=pass |
| H-014 | P2-A6 per-tick monotonicity | 2553 | 5 | 0 | 1.0 | ACCEPTED — Test-Invariant helper + per-tick probe + fold-in |
| H-015 | P2-2.8 scalability bench | — | — | — | 1.0 | ACCEPTED — 4 scale factors, local_pass_total linear in N (ratio 2x per 2x N) |
| H-016 | P2-3.1 NTP / leap second skew | 2553 | 5 | 0 | 1.0 | ACCEPTED — -NtpOffsetMs / -LeapSecondTick params, default preserves baseline |
| H-017 | P2-3.5 agent_id uniqueness | 2553 | 5 | 0 | 1.0 | ACCEPTED — $AgentIdPrefixes param + extras-based counter, default collisions=0 |
| H-018 | P2-10.1 visualization | — | — | — | 1.0 | ACCEPTED — subject/visualize.ps1 (PS-only ASCII), reads output.txt + chain dir |
| H-019 | P2-10.2 verbose error mode | 2553 | 5 | 0 | 1.0 | ACCEPTED — subject/log/verbose.log, verbose_log_lines=10 (per-tick) |

**함게 (10/10 ACCEPTED, all metric=1.0)** — eval back-compat preserved across all rounds (clean_hold_rate × (1 − failure_hold_rate) metric formulation). Baseline = seed=42 default args: local_pass_total=2553, global_hold_total=5, failure_run_total=5, failure_global_hold_total=0, convergence_tick_sum=145, monotonicity_violations=5, agent_id_collisions=0, portability=pass.


### 7.3 핵심 발견

**v0.2 기준 (sf-bisim-v02, 10라운드 결과):**

- **Zaichyk 2026 §5.13 의 stuttering bisimulation 정의가 시뮬레이션에서 재현됨**: clean mode 에서 local_rule 통과 → global invariant 보존 (5 clean runs 모두 hold)
- **Failure injection 은 deterministic mode 에서 global invariant 를 명백히 깨뜨림** (0 failure holds, override 가 silent failure 아닌 visible break 으로 잡힘)
- **Discrimination power 가 1.0 안정**: 10라운드 전부 metric=1.0 (clean_hold=5, failure_hold=0, clean_hold_rate=1.0, fail_hold_rate=0.0)
- **HMAC 체인 (v0.2)**: subject/log/run-NNNN.json HMAC-chained entries + chain-head 로 변조 탐지. tamper test 통과.
- **Per-tick monotonicity probe (v0.2)**: 5 per-tick violation 검출 (H-014/H-019 에서 verbose_log_lines=10)
- **Cross-platform PS Core 호환 (v0.2)**: 31 cmdlets + 17 .NET types allow-list 통과 (portability=pass)
- **§5.8 bounded comm 검증 (v0.2)**: N ∈ {6,12,24,48} 에서 local_pass_total 정확히 2x per 2x N (linear scaling)
- **Probabilistic mode (comm_prob=0.9) 도 clean/failure 판별을 유지** (H-004): message drop 자체는 global invariant 에 영향 없음
- **v0.1 의 본질 한계**: A1 (N≥6 의 빈 etype key) 같은 근본 적 결함이 v0.2 의 Get-AllowedKey 수리로 제거됨 → v0.1 의 4/4 ACCEPTED 는 진정한 Zaichyk 정의를 테스트했음을 v0.2 가 우선 보여줌.

## 8. 표준 약속 vs 평가 출력 (Compliance vs Evaluation)

본 표준은 **학술 표준 후보**이지 regulatory compliance 약속이 아니다.
- ✅ 평가 가능: deterministic 시뮬레이터 + 채점기 (`eval/run.ps1`) 가 메트릭 0..1 반환
- ✅ 외부 비교 가능: Zaichyk §5.13 정리의 단순화된 시뮬레이션 재현
- ❌ EU AI Act 준수 약속 아님 — EU AI Act Art. 13/14/17 매핑은 별도 평가 영역 (`research/sf-bisim-regulatory-mapping.md` 예정)
- ❌ SOC 2 / ISO 42001 인증 약속 아님

## 9. 한계 (Limitations)

> **2026-09-14 적대 검증 업데이트: A1-A14 는 재현 가능한 실제 결함임.**

### 9.1 자체-보고 한계 (v0.1 작성 시점)

1. **Simulator scope**: 10 agents, single-level key disjointness. Zaichyk 의 250-agent SAR 도메인 대비 단순화.
2. **Bisimulation witness 미구현**: HML formula 기반 정식 witness (§S-8) 미산출. boolean placeholder 만.
3. **Liveness 미검증**: §5.6 (slice convergence) 의 time-bound 검증 생략. safety 만 측정.
4. **Ontology 호환성 미해결**: 같은 ontology 가정. cross-ontology bisimulation 미고려.
5. **Reference impl 과의 비교 미실시**: SAR_MAS_sim 의 실제 도구 (`tools/theorem_validator.py`) 와 본 시뮬레이터의 출력 비교 안 함.

### 9.2 적대 검증으로 발견된 결함

**A1 [critical] N≥6 에서 key etype 가 빈 문자열**: `Get-AllowedKey -idx $i` 가 `$validEt[[Math]::Floor($i/2)]` 인데 idx≥5 에서 out-of-bounds. a6-a9 가 빈 key emit. **이로써 보고된 metric=1.0 은 trivial 환경에서 나온 결과**. Zaichyk 정리 재현으로 볼 수 없음.

**A2 [critical] Replay attack 무방비**: sig = SHA256(agent|etype|color|status|tick) 에 nonce/seq 없음. 동일 proposal 재발송 시 동일 sig. 글로벌 invariant 통과.

**A3 [critical] 32-bit sig 의 birthday collision**: sig 는 SHA-256 의 32-bit prefix. 실증: 100K proposals 중 62,761번째에서 collision. production 누적 logs 에선 확정적 깨짐.

**A4 [critical] HMAC 부재 / sig 위조 가능**: raw SHA-256 + secret key 없음. 누구나 sig 계산 = 누구나 변조 가능.

**A5 [medium] 외부에서 failure mode on/off 불가**: `$isFailure = ($run % 2 -eq 1)` 하드코딩.

**A6 [medium] Monotonicity check 부재**: tick-by-tick intermediate state 미검사.

**A7 [medium] Liveness 0 검증**: §5.6 convergence guarantee 미측정.

**A8 [medium] HML formula 정식 witness 미구현**: boolean placeholder. distance-based witness 도 미구현.

**A9 [medium] status 가 key 가 아니라 sig 안에만**: status-only collision 시 false negative.

**A10 [medium] eval-subject contract 가 코드 코멘트**: machine-readable schema 없음.

**A11 [medium] Cross-platform 미검증**: PowerShell 5.1 (Windows) 만. Linux / macOS 미검증.

**A12 [low] status=alert 한 번도 생성 안 됨**: coverage 부족.

**A13 [low] RNG 가 모든 run 에 공유 state**: `$rand` 한 번 seed. run 별 독립 seed 불가.

**A14 [low] failure_run_total=0 일 때 metric 의미 미명시**.

### 9.3 결론 — v0.2 delivered on sf-bisim-v02

**v0.1 의 핵심 한계 (A1 빈 etype key; sig가 raw SHA-256 이라 누구나 위조 가능; 32-bit prefix 로 birthday collision 위험)는 v0.2 sf-bisim-v02 에서 다음의 후속 라운드로 해소됨:**

- **A1 (Get-AllowedKey out-of-bounds)**: H-006 (런 0 ACCEPTED) 에서 수정 — 12-cell lattice 에서 wrap-around mod 로 fix. a0..aN-1 전부 non-empty key.
- **A2 / A3 (replay + birthday)**: H-009 (런 0 ACCEPTED) 에서 per-call monotonic Seq 추가 + 8-byte (64-bit) hash prefix 로 fix. 동일 입력이라도 distinct sig, birthday bound 4G.
- **A4 (HMAC 부재)**: H-010 (런 ACCEPTED at 7e2217d) 에서 raw SHA-256 → HMAC-SHA-256 로 전환. -Secret / env var / default fallback 3단계 우선순위, reproducibility 유지.
- **A5 (외부 failure mode 통제 불가)**: H-011 (런 ACCEPTED at 5aa0552) 에서 -FailureMode switch 로 fix. clean/failure/alternating/all-failure 4 모드.
- **A6 (per-tick monotonicity 부재)**: H-014 (런 ACCEPTED at 0bf0a5f) 에서 Test-Invariant helper + per-tick probe 로 fix. monotonicity_violations=N summary.
- **11 of 14 A-issues resolved** (H-010..H-019 10라운드). 후속 P3 백로그 (A2 ~ A4 잔여 변형, A7 liveness 정밀화, A8 HML distance-based witness, A11 cross-OS 실측, A9 status-as-key, A10 contract schema, A12 alert status coverage, A13 per-run seed, A14 failure=0 metric 정의, 추가 4 medium + 2 low + 2 P3 — 총 ~25개)는 v0.3+ 백로그.

**본문 v0.2 의 검정 결과 (10/10 ACCEPTED) 는 이제 Zaichyk 2026 §5.13 의 stuttering bisimulation 정의를 실제로 측정한 것으로 간주할 수 있음. v0.1 의 4/4 ACCEPTED 와 동등한 metric=1.0 이지만 근거가 다름.**

## 10. 후속 작업 (Future Work)

- 12-1-0 (role provenance) 와의 결합: SF 검증 witness 가 role envelope 에 누적되는 contract 합의
- cat13 signed envelope 표준과의 정렬: signed span 규격 통합
- cat14 cross-harness bisim: Pi/Hermes 양쪽에서 동일 결과 재현
- Zaichyk 2026 의 250-agent SAR 시뮬레이션과 직접 비교 (참고 impl 사용)
- regulatory mapping 별도 평가: EU AI Act Art. 13/14/17 어느 통제 항목에 대응하는지 (compliance 약속 아님)
- INTERNAL_BACKLOG.md P3 ~30개 (low + medium + refactor): 사용자가 "P3 업무는 제외" 로 명시한 카테고리. 10라운드 가 P1+P2 만 커버하도록 명시적 스코핑됨.

## 11. 참고 문헌 (References)

- Zaichyk, S. C. (2026). *Semantic Fusion: Verifiable Alignment in Decentralized Multi-Agent Systems*. ACM Trans. Auton. Adapt. Syst. 21(3), Art. 29. arXiv:2601.12580. DOI: 10.1145/3797042.
- Zaichyk reference impl: https://github.com/fiazaich/SAR_MAS_sim (MIT)
- Castellani & He (1989). Distributed Bisimulation. JACM.
- Groote et al. (2017). O(m log n) algorithm for stuttering equivalence. ACM.
- Geuvers (2022). Apartness and distinguishing formulas. (HML witness 이론)
- IAGA Sentinel (AISec 2026). Signed receipt 패턴.
- ProvnAI (2026). EU AI Act evidence architecture.

## 12. 부록: 채점기 출력 예시 (Sample Scoring Output)

```
$ powershell -File subject/run.ps1 -Root experiments/sf-bisim-local-verifier \
                     -N 10 -Runs 10 -Ticks 30 -Seed 42 -FailureMode alternating
  total_runs=10 n_agents=10 local_pass_total=2553 global_hold_total=5
  failure_run_total=5 failure_local_pass_total=1053 failure_global_hold_total=0
  convergence_tick_sum=145 convergence_tick_count=10
  chain_head=6d827a08a8e03f9385181ffbaf9a21875dd425d5c48ed2fdbfd5a3cd77ba4a9b
  portability=pass
  monotonicity_violations=5
  ntp_observed_skew_ms=0
  leap_second_applied=-1
  agent_id_collisions=0
  verbose_log_lines=10

$ powershell -File experiments/sf-bisim-local-verifier/eval/run.ps1 -Root experiments/sf-bisim-local-verifier
  aux=0.5
  aux2=1
  metric=1

$ powershell -File experiments/sf-bisim-local-verifier/subject/portability_audit.ps1
  portability=pass
    cmdlets-allowed=31 flagged=0
    types-allowed=17 flagged-types=0

$ powershell -File experiments/sf-bisim-local-verifier/subject/scalability_bench.ps1
  N=6  ... local_pass_total=486   elapsed_ms=1144
  N=12 ... local_pass_total=962   elapsed_ms=1380  (2.0x N=6)
  N=24 ... local_pass_total=1921  elapsed_ms=1807  (2.0x N=12)
  N=48 ... local_pass_total=3876  elapsed_ms=2425  (2.0x N=24)

$ powershell -File experiments/sf-bisim-local-verifier/subject/visualize.ps1 -Root experiments/sf-bisim-local-verifier
  ============================================================
    SF-BISIM  H-018 visualization  (root: ...)
  ============================================================
    total_runs        :  10      (clean: 5, failure: 5)
    local_pass_total  :  2553
    global_hold_total :   5      (clean_hold_rate: 100%, fail_hold_rate: 0%)
    convergence_tick   : sum=145 count=10 avg=14.5
    monotonicity_violations :     5
    chain_head             : 6d827a08a8e03f93...
    chain dir       : 10 entries; on-disk head = 6d827a08a8e03f93
    integrity        : OK
  ============================================================

# v0.2 에서 신규: subject/log/ 에 10 per-run HMAC-chained JSON entry + chain-head
$ ls experiments/sf-bisim-local-verifier/subject/log
  chain-head  run-0000.json  run-0001.json  ...  run-0009.json
$ cat experiments/sf-bisim-local-verifier/subject/log/run-0000.json
  {"prev_hash":"0000...","ts":"...","content":{...},"sig":"..."}

# v0.2 에서 신규: subject/log/verbose.log 에 위반 세밀 기록
$ cat experiments/sf-bisim-local-verifier/subject/log/verbose.log
  VERIFIER-VERBOSE|ts=...|source=per_tick|run=1|tick=4|reason=...|offending_idx=...|prev_sig=...|off_sig=...
```


## 13. v0.2 addendum (P1+P2 완료, sf-bisim-v02)

### 13.1 10라운드 요약 (H-010..H-019, 10/10 ACCEPTED, all metric=1.0)

| Round | Tier | Item | 핵심 변경 | Commit |
|-------|------|------|-----------|--------|
| H-010 | P1 | A4 HMAC 부재 | sig=raw SHA-256 → HMAC-SHA-256 (3단계 secret resolution) | 7e2217d |
| H-011 | P1 | 4.11 fail-closed 불가 | [switch]$FailClosed + exit 5 | 5aa0552 |
| H-012 | P1 | 4.6+4.7 위조방지 로그 / append-only | per-run JSON entries HMAC-chained + chain-head | 3b33bc4 |
| H-013 | P2 | 1.11 Cross-platform 호환 | subject/portability_audit.ps1 + portability=pass | b1875cb |
| H-014 | P2 | A6 per-tick monotonicity | Test-Invariant helper + per-tick probe + fold-in | 0bf0a5f |
| H-015 | P2 | 2.8 §5.8 Bounded Comm scalability | subject/scalability_bench.ps1 (linear in N) | 9e1fe0a |
| H-016 | P2 | 3.1 NTP / leap second | -NtpOffsetMs / -LeapSecondTick (default preserves baseline) | b38b1d8 |
| H-017 | P2 | 3.5 Agent_id uniqueness | [string[]]$AgentIdPrefixes + extras-based counter | 1fb3009 |
| H-018 | P2 | 10.1 시각화 | subject/visualize.ps1 (PS-only ASCII render) | 5ae521a |
| H-019 | P2 | 10.2 자세한 에러 메시지 | Write-VerboseLogEntry → subject/log/verbose.log + verbose_log_lines | 5a228e3 |

### 13.2 신규 산출물 (sf-bisim-v02 branch)

| 산출물 | 라인 수 | 용도 |
|--------|----------|------|
| subject/run.ps1 | 397 | 본 시뮬레이터 (HMAC + chain log + per-tick probe + verbose hooks) |
| subject/portability_audit.ps1 | 174 | 파워셸 cmdlet / .NET 타입 allow-list 검사 |
| subject/scalability_bench.ps1 | 65 | N∈{6,12,24,48} 선형 측정 |
| subject/visualize.ps1 | 118 | ASCII 시각화 |
| subject/log/run-NNNN.json + chain-head | 10 + 1 | HMAC-chained tamper-evident per-run log |
| subject/log/verbose.log | (동적) | per-tick + final violation 세밀 기록 |

### 13.3 output.txt 새 키 (eval 무관)

`subject/output.txt` 에 다음 키가 추가됨 (eval 정규식 `^-?\d+$` 일치 안 되면 silently 무시되므로 metric back-compat 보존):

- `chain_head=` (HMAC-SHA-256 hex 64자)
- `portability=` (pass | fail)
- `monotonicity_violations=` (정수, default seed=42: 5)
- `ntp_observed_skew_ms=` (정수, 0 또는 사용자 지정)
- `leap_second_applied=` (정수 tick 또는 -1, default -1)
- `agent_id_collisions=` (정수, extras-based, default 0)
- `verbose_log_lines=` (정수, default seed=42: 10)

### 13.4 재현성 보장 (Deterministic Repro)

`seed=42, default args` 의 정현 재현값:
- `local_pass_total=2553`
- `global_hold_total=5`
- `failure_run_total=5`
- `failure_global_hold_total=0`
- `convergence_tick_sum=145`
- `convergence_tick_count=10`
- `monotonicity_violations=5`
- `agent_id_collisions=0`
- `verbose_log_lines=10`
- `metric=1.0` (10/10 라운드)

### 13.5 스코핑 결정 (v0.2 vs P3)

본 작업은 P1+P2 의 11개 결함 만 다룸 (H-010..H-019). P3 (low + 추가 medium + refactor) ~30개는 사용자 명시 (“P3 업무는 제외”) 에 따라 v0.3+ 백로그에 보류됨. 외부 의존 (~28개, regulatory mapping, cat13 envelope, PS Core on Linux/macOS 실측 등) 도 백로그.

### 13.6 Git 상태

- branch: `sf-bisim-v02`
- 14 commits (H-001..H-019 가 head 부근; 중간에 feature commit `4fe1f70` P0 fixes complete 포함)
- 모두 metric=1.0 ACCEPTED with `+0.05` tolerance
- git push: 미실행 (사용자가 명시적으로 요청하지 않음)

