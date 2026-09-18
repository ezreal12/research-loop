# HANDOFF — 16-04-6

## 이 프로젝트를 처음 받는 사람이 읽는 순서

1. **README.md** — 무엇을 만드는지, 왜 멋진지 한눈에
2. **SUMMARY.md** — 5줄 요약 + 의존성 다이어그램
3. **research/project-description.md** — `what_is_this` / `what_to_build` / `why_it_matters` (3단 구조 설명)
4. **research/concept-description.md** — 핵심 용어 (long-horizon, cross-domain, sustained success rate, jagged capability)
5. **research/cat-feasibility-verdict.md** — 왜 D(neither)인지 + 단독 구현이 비현실적인 이유
6. **research/manifest-entry.md** — manifest의 정확한 canonical 정의
7. **scope.md** — 다루는 범위 / 다루지 않는 범위 / 평가 기준 / 리스크
8. **HANDOFF.md** (이 파일) — 다음 액션

## 핵심 개념 3가지

1. **horizon 곡선 (pass-rate-over-horizon curve)**
   x축 = 작업 시간 (1h/4h/8h), y축 = sustained success rate. 시간이 길어질수록 성공률이 어떻게 떨어지는지를 시각화. **짧은 시험에서는 모든 에이전트가 비슷해 보이지만 horizon 곡선이 분리되면서 진짜 능력 차이가 드러난다** (METR 시간 지평 법칙, 7개월마다 2배).

2. **5도메인 매트릭스 (jagged capability profile)**
   SWE / ML / 보안 / UI / API 5개 도메인별 통과율을 한 장표에 노출. 에이전트마다 들쭉날쭉한 능력을 평균으로 가리지 않고 그대로 보여준다. **cat16 archetype의 핵심**: "vendor가 잘하는 차원만 골라 점수를 부풀리는 구조를 깨는 메타-평가 레이어".

3. **substrate 통합 glue (오케스트레이션)**
   메타 프로젝트 자체는 새 벤치마크 데이터셋을 만들지 않는다. METR HCAST·AgentBench·TheAgentCompany·OSWorld·ToolBench의 기존 작업 풀에서 horizon 단위로 작업을 추출·연결·시각화만 한다. **본질이 벤치마크 데이터셋이 아니라 오케스트레이터라는 점**이 D(neither) 판정의 근거.

## depends_on (선행 의존성)

manifest_v1.json (canonical) 기준:

| 의존 ID | 의미 | 카테고리 내부/외부 | 구현 가능성 |
|---|---|---|---|
| `cat16-1-0` (=`16-01-0`) | Multi-modal success criteria oracle — 텍스트/DB/UI/API/FS 5채널 typed success 스키마 | cat16 내부 | **A (skill feasible)** — 자체 평가 oracle 제공 |
| `cat16-3-4` (=`16-03-4`) | Pareto frontier oracle — 정확성×효율성×비용×지연 4축 frontier를 paired bootstrap CI로 산출 | cat16 내부 | **C (both)** — cost/latency 측정값을 본 프로젝트에 제공 |

per_project/cat16_projects.json (보조 출처) 기준 — manifest와 다름:

| 의존 ID | 의미 | 카테고리 내부/외부 |
|---|---|---|
| `13-agentbench-integration` | AgentBench 통합 substrate (cat13) | **cat13 외부** — 본 프로젝트의 5개 substrate 중 하나 |
| `16-01-0` | Multi-modal success criteria oracle | cat16 내부 (위와 동일) |

### ID 불일치에 대한 해석

manifest_v1.json은 `depends_on: ["cat16-1-0", "cat16-3-4"]` (cat16 내부 두 개)이고, per_project은 `depends_on: ["13-agentbench-integration", "16-01-0"]` (cat13 외부 + cat16 내부)이다. **두 파일이 동일 프로젝트에 대해 서로 다른 의존 그래프를 갖고 있다.** 가능한 해석:

1. manifest_v1.json이 canonical이고 per_project은 단순화 표현 (16-04-6 자체가 cat13의 AgentBench를 사용하기는 하지만 매니페스트에는 cat13을 직접 의존으로 표현하지 않음)
2. 또는 per_project이 더 정확하고 manifest_v1.json이 cat13 의존을 cat13-agentbench-integration이 아닌 cat16-3-4(Pareto)로 흡수한 것

→ 두 해석 모두 가능. **manifest_v1.json (canonical)을 우선시하되, 실제 구현 시 cat13-agentbench-integration도 사실상 blocker로 다뤄야 한다.**

### depends_on이 미구현 시 영향

- `16-01-0` 자체: A(skill feasible) → 자체 구현 가능하지만 본 프로젝트 시작 시점에 미구현
- `16-03-4`: C(both) → cost/latency 측정 hook 부분 미구현
- `13-agentbench-integration`: 미조사 — 별도 확인 필요 (CRITERIA cat16-development-feasibility는 이 의존을 "외부 cat13 substrate, 미구현"이라고 명시)

→ 본 프로젝트는 **선행 3개 모두 미구현** 상태에서 시작. 어느 쪽이든 단독 즉시 구현 불가. **D(neither) 판정의 핵심 근거**.

## 다음 액션 (즉시 가능한 것)

1. **선행 의존성 상태 점검**: `13-agentbench-integration`이 cat13 매니페스트에 존재하는지, 의존성 그래프가 어떻게 연결되어 있는지 확인
2. **substrate 어댑터 feasibility**: METR HCAST·AgentBench·TheAgentCompany·OSWorld·ToolBench 각각의 task schema가 본 프로젝트의 `horizon_levels: ['1h','4h','8h']`로 슬라이싱 가능한지 PoC
3. **cost/latency 측정 hook**: 16-03-4(Pareto oracle)의 hook을 모방해 horizon 단계별 비용·지연 캡처 인터페이스 정의
4. **시각화 표준화**: pass-rate-over-horizon 곡선의 표준 출력 (axes, CI, statistics) draft
5. **제한적 pilot**: 한 substrate(예: METR HCAST)에 대해서만 1h/4h/8h horizon 곡선 1개 그려 보기 → feasibility 검증
6. **타 카테고리 협업**: cat16-5-8(cross-harness Elo)의 하위 메트릭으로 통합되는 인터페이스 정의

## 열린 질문 / 미해결

1. **artifact_type 불일치**: manifest_v1.json은 `skill`, per_project은 `standard`, _concepts_descriptions에는 명시 없음. 어느 것이 canonical? (→ `_skill_assessment/CRITERIA.md` §5 "artifact_type = skill이라고 무조건 A로 매기지 말 것 (artifact_type과 개발 가능성은 별개)"로 미해결 상태 유지)
2. **D 판정이 정말 맞는가?**: CRITERIA 예시 박스에 16-04-6이 명시되어 있지만, "본질이 벤치마크 데이터셋/평가 환경"이라서 D인 것이라면 cat16의 다른 항목(16-02-2, 16-03-4)도 비슷한 본질인데 A/C로 분류됨. 일관성 재검토 여지 있음.
3. **horizon 곡선의 통계적 유의성**: 시간 축이 길어질수록 표본 수가 급격히 줄어드는 문제 (8시간 작업 1,000회 = 1,000시간 = 42일 wall-clock). 어떤 통계 검정으로 horizon 차이를 정량화할 것인가? paired bootstrap CI? Bayesian shrinkage?
4. **substrate 부패**: HELM(2026-06 유지보수), BIG-bench(2026-04 archive) 사례처럼 METR/AgentBench/OSWorld가 archive될 위험. substrate 선택 기준 명시 필요.
5. **실사용 비용**: 1h/4h/8h × 5도메인 × N모델 = 1회 pilot에 수백만~수천만 토큰. 누가 비용을 부담하는가?
6. **contamination**: OSS public benchmark의 작업이 LLM 학습 데이터에 이미 노출되어 있지 않은가? → 미조사

## 다음 핸드오프 시 같이 인계할 것

- 위 6개 다음 액션 중 완료된 것의 산출물
- 선행 의존성 3개(16-01-0, 16-03-4, 13-agentbench-integration)에 대한 추가 발견
- substrate 어댑터 PoC 결과
- artifact_type / D 판정 일관성에 대한 자기 의견
