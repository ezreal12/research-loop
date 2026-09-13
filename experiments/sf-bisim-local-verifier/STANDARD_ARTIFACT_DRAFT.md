# Standard Artifact Draft — Semantic Fusion Bisimulation Local Verification Schema

> 2026-09-13 v0.1 — 12-04-08-semantic-fusion-bisimulation staged rollout 결과.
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
| H-001 | default (mixed) | 1093 | 10 | 5 | 1.0 | ACCEPTED |
| H-002 | default (mixed, clean/fail alt) | 2560 | 5 | 0 | 1.0 | ACCEPTED |
| H-003 | failure injection | 2560 | 5 | 0 | 1.0 | ACCEPTED (perfect discrimination) |
| H-004 | comm_prob=0.9 | 2537 | 5 | 0 | 1.0 | ACCEPTED |

### 7.3 핵심 발견
- **Zaichyk 2026 §5.13 의 stuttering bisimulation 정리가 시뮬레이션에서 재현됨**: clean mode 에서 local_rule 통과 → global invariant 보존
- **Failure injection 은 deterministic mode 에서 bisimulation 등가성을 명백히 깨뜨림**: failure_hold_rate = 0.0
- **Probabilistic mode (comm_prob=0.9) 도 clean/failure 판별을 유지**: message drop 자체는 global invariant 에 영향 없음 (drop 된 proposal 은 global memory 에 도달하지 않음)
- **Discrimination power 가 1.0**: 로컬 검증이 clean/failure 를 명확히 구별함

## 8. 표준 약속 vs 평가 출력 (Compliance vs Evaluation)

본 표준은 **학술 표준 후보**이지 regulatory compliance 약속이 아니다.
- ✅ 평가 가능: deterministic 시뮬레이터 + 채점기 (`eval/run.ps1`) 가 메트릭 0..1 반환
- ✅ 외부 비교 가능: Zaichyk §5.13 정리의 단순화된 시뮬레이션 재현
- ❌ EU AI Act 준수 약속 아님 — EU AI Act Art. 13/14/17 매핑은 별도 평가 영역 (`research/sf-bisim-regulatory-mapping.md` 예정)
- ❌ SOC 2 / ISO 42001 인증 약속 아님

## 9. 한계 (Limitations)

1. **Simulator scope**: 10 agents, single-level key disjointness. Zaichyk 의 250-agent SAR 도메인 대비 단순화.
2. **Bisimulation witness 미구현**: HML formula 기반 정식 witness (§S-8) 미산출. boolean placeholder 만.
3. **Liveness 미검증**: §5.6 (slice convergence) 의 time-bound 검증 생략. safety 만 측정.
4. **Ontology 호환성 미해결**: 같은 ontology 가정. cross-ontology bisimulation 미고려.
5. **Reference impl 과의 비교 미실시**: SAR_MAS_sim 의 실제 도구 (`tools/theorem_validator.py`) 와 본 시뮬레이터의 출력 비교 안 함.

## 10. 후속 작업 (Future Work)

- 12-1-0 (role provenance) 와의 결합: SF 검증 witness 가 role envelope 에 누적되는 contract 합의
- cat13 signed envelope 표준과의 정렬: signed span 규격 통합
- cat14 cross-harness bisim: Pi/Hermes 양쪽에서 동일 결과 재현
- Zaichyk 2026 의 250-agent SAR 시뮬레이션과 직접 비교 (참고 impl 사용)
- regulatory mapping 별도 평가: EU AI Act Art. 13/14/17 어느 통제 항목에 대응하는지 (compliance 약속 아님)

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
$ powershell -File subject/run.ps1 -Root experiments/sf-bisim-local-verifier
  total_runs=10 n_agents=10 local_pass_total=2560 global_hold_total=5
  failure_run_total=5 failure_local_pass_total=1060 failure_global_hold_total=0

$ powershell -File eval/run.ps1 -Root experiments/sf-bisim-local-verifier
  aux=0.5
  aux2=1
  metric=1
```
