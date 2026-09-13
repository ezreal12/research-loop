# HANDOFF — 12-04-08 Semantic Fusion Bisimulation

새로운 세션이 이 프로젝트를 이어받을 때 읽는 문서.
bisimulation 정리 이해가 핸드오프의 핵심.

---

## 1. 읽는 순서 (Reading Order)

1. **`README.md`** — 프로젝트 ID/티어/A·B 만점 콜아웃, 분류(D항), 의존성.
2. **`SUMMARY.md`** — 5줄 요약 + A/B 축 정당화 + 의존 그래프.
3. **`scope.md`** — 범위/비범위/완료 기준/리스크 (학술 표준 본질 명확화).
4. **`research/project-description.md`** — "what_is_this / what_to_build / why_it_matters" 한국어 해설.
5. **`research/concept-description.md`** — 핵심 개념 (bisimulation, Semantic Fusion, local-global equivalence) 한국어 사전.
7. **`research/manifest-entry.md`** — 매니페스트 JSON 원문.
8. **`research/per-project-assessment.md`** — 영문 assessment 전문.
9. **`research/cat-feasibility-verdict.md`** — D항 분류의 정확한 근거.
10. **`research/cat-meta-snippet.md`** — 카테고리 의존성 그래프에서 이 프로젝트가 차지하는 위치.

원본 트리거 위치:
- `research/trend-research/_projects_descriptions/cat12.json` (rank 2)
- `research/trend-research/_concepts_descriptions/cat12.json` (rank 2)
- `research/trend-research/_development_assessment/cat/cat12-development-feasibility.md` (D항)
- `research/trend-research/_skill_assessment/per_project/cat12_projects.json` (`id: 12-4-8`)
- `research/trend-research/_skill_assessment/per_category/cat12_meta.json` (`projects[1]`)

---

## 2. 핵심 개념 3가지 (3 Core Concepts, bisimulation 중심으로)

이 프로젝트의 본질을 한 문장으로: **"각 에이전트의 로컬 검증이 전역 안전/라이브니스를 보장함을 동형 사상으로 증명하고, 그 증명을 signed audit envelope에 봉인한다."**

### 개념 1 — Bisimulation (동형 사상)

**한 줄 정의**: 두 시스템이 외부 관찰자 입장에서 행동을 구분할 수 없음을 증명하는 수학적 동등 관계.

**왜 중요한가**:
- 멀티에이전트 환경에서 "각 에이전트 로컬 동작 = 전역 시스템의 한 투영"임을 보이는 도구.
- Zaichyk 2026은 이 도구를 Semantic Fusion에 적용해 **250개 에이전트 / 11,000건 이상 업데이트**로 수렴을 실증.
- 본질은 process algebra의 표준 개념이지만, LLM 멀티에이전트 검증에 적용하는 것은 2026년 논문 수준에서야 정형화됨.

**핸드오프 시 주의**: bisimulation은 *probabilistic* 모드와 *failure* 모드를 모두 지원해야 한다(`manifest_template.modes: [deterministic, probabilistic]`). 단순 결정론만 다루면 분산 환경의 진짜 검증 불가.

### 개념 2 — Semantic Fusion (의미 융합)

**한 줄 정의**: 각 에이전트가 자기 시야(scope)의 공유 메모리 조각만 가지고 검증을 마치면, 그 결과가 전체 시스템(global semantic structure)의 한 부분이 되도록 융합되는 성질.

**왜 중요한가**:
- "각 지점의 검사를 합쳐 도시 전체가 안전함을 보이는" 컴포저빌리티(composability)의 표준화.
- FDA·금융·정부 조달처럼 "전역 일관성 증명"이 규제 요건인 사용처에서 핵심.
- projection semantics(투영 의미론)이 명시되지 않으면 harness가 등가성을 주장할 수 없다 — 이 명시가 reference impl 부재의 가장 큰 허들.

**핸드오프 시 주의**: ontology 호환성(에이전트마다 다른 vocabulary를 쓸 때 일관성 보장)이 미해결. Zaichyk의 정리는 같은 ontology 가정.

### 개념 3 — Local-Global Equivalence (로컬-전역 등가성)

**한 줄 정의**: 개별 지점(sub-agent)의 로컬 규칙 검증이 통과하면, 전체 시스템도 같은 safety / liveness 속성을 갖는다는 성질.

**왜 중요한가**:
- 멀티에이전트의 분산 검증 문제를 "각자 검사 + 자동 통합" 패턴으로 환원.
- sub-agent의 자체 보고를 신뢰하지 않고도 외부 감사자가 로컬 규칙을 재실행(replay)해서 동등성을 재생성.
- typed trace envelope + signed audit envelope으로 구현 — cat13의 signed envelope 표준과 직결.

**핸드오프 시 주의**: clock / order 가정이 명시되지 않으면 liveness(시스템이 진전한다는 보장) 증명이 깨진다. 즉, "각 로컬이 통과하면 글로벌도 통과한다"의 전제는 동기화된 시간/순서 모델이 있어야 성립.

---

## 3. 의존성 (`depends_on`)

### 직접 의존: `12-1-0` (role assignment provenance and replay)

| 속도 | 값 |
|---|---|
| ID | `12-1-0` |
| 티어 | S |
| 매니페스트 total | 88 |
| 분류 | A — skill-development-feasible |
| 이유 | SF(Semantic Fusion) 로컬 검증이 role envelope에 누적된다. role provenance가 먼저 정의되어야 sub-agent의 typed span에 검증 결과를 붙일 수 있다. |

`12-1-0`이 만들어야 하는 것: signed role-decision span `(persona_id, prompt_hash, rationale, parent_span_id)`. 이 span 위에 SF 검증 witness가 얹힌다.

### 의존성 그래프 위치

```
12-1-0 (role provenance, S, A분류) ──► [12-4-8 (이 프로젝트, S, D분류)] ──► cat13 signed envelope
                                                │
                                                ├─► cat09 decentralized audit
                                                └─► cat14 cross-harness bisim
```

### 카테고리 내 의존 (`cat12_meta.json.inter_project_dependencies`)

- `12-1-0 → 12-4-8` (역할 provenance가 SF 로컬 검증 envelope에 누적)
- `12-4-8 → 12-5-10` (SF 글로벌 안전 증명이 anti-collusion의 ground-truth)

---

## 4. 다음 액션 (Next Actions)

다음 세션이 이 프로젝트를 다시 열면 아래 순서로 진행한다:

### 즉시 (next 30분)
1. `research/manifest-entry.md`로 매니페스트 JSON 원문 확인.
2. `research/per-project-assessment.md`의 영문 assessment 전문 읽고 핵심 문장 발췌.
3. Zaichyk 2026 논문(`Semantic Fusion` 정리) 위치 파악 — 본 디렉터리에는 없고 외부 출판물.

### 1~2일
4. staged rollout 가능성 검증: 250-agent / 11,325 update evidence를 단순 결정론 모드(deterministic)로 재현. (CRITERIA.md D항 단서)
5. Pi/Hermes adapter의 typed event vocab 정의: `scoped_event`, `local_rule`, `signature` 3필드 minimal schema.
6. projection semantics 명세 초안: 어떤 가정(clock 동기 / ontology 일치 / message ordering)하에 등가성이 성립하는지.

### 1주
7. probability refresh / failure case 정의 — `manifest_template.modes: [deterministic, probabilistic]` 둘 다 지원.
9. regulatory mapping 별도 평가: EU AI Act·SOC2·ISO 42001 어느 항목에 대응하는지 매핑 (단, *unsupported compliance promise*가 되지 않도록 "평가 출력"으로 유지).

### 장기
10. OSS reference architecture 부재 — Zaichyk 2026을 구현 가능한 reference로 이식하는 작업 자체가 미개척 연구 기회의 중심.

---

## 5. 미해결 질문 (Open Questions)

핸드오프 시 후속 세션이 답해야 할 질문:

1. **Zaichyk 2026 원문의 정확 출처**: arXiv ID / 학회 / 발표 시점. (cat12 메타가 `Zaichyk-2026`으로만 인용)
2. **250-agent / 11,325 update 수치는 어떤 실험 설정?** task domain, agent topology, model family가 무엇이었는지.
3. **projection semantics의 정확한 가정**: clock 동기? causal order? total order? 이 가정들이 어긋날 때 등가성이 얼마나 약해지는가?
4. **probabilistic mode의 의미**: non-deterministic choice를 허용하는 의미인지, Bayesian 확률 갱신을 허용하는 의미인지. `modes: [deterministic, probabilistic]` 두 모드의 정확한 정의.
5. **failure case**: agent crash / message loss / partial partition 상황에서 bisimulation 등가성이 어떻게 약해지는지.
6. **regulatory mapping의 평가 위치**: EU AI Act·SOC2·ISO 42001 어느 단계에서 어떤 통제 항목을 만족시키는 평가 출력인지. *unsupported compliance promise*가 되지 않도록.
7. **depends_on 12-1-0의 blocked 상태**: cat12에서 12-1-0은 S티어 skill-development-feasible이지만 실제 구현 여부는 불명. blocked이면 SF 검증 envelope을 어디에 누적할 것인가?
8. **cat13 / cat09 / cat14의 의존 관계 본 프로젝트와의 결합 지점**: 어떤 속성을 공유하고, 어떤 contract를 합의해야 하는지.

---

## 6. 톤 노트 (Tone Note)

이 프로젝트는 **유일한 10/10 만점**이다. 다른 프로젝트 핸드오프의 톤 그대로 따라가지 말고 다음을 명시할 것:

- "최고 점수"라는 사실은 **A+B 양축 5점** 모두 정당화해야获得的다. 정당화 근거는 위 README §"왜 cool한가" 참조.
- "본질이 학술 표준"이라는 분류(D)는 한계가 아니라 **현재 미개척 영역이 분명한 표준**임을 의미한다. cat12 안에서 12-1-0(S, A분류)과 함께 카테고리 내 **2인자(쌍)**로 작동한다.
- OSS 부재 / reference impl 부재는 약점이 아니라 **연구 기회의 중심**이다. 단, *unsupported compliance promise*로 비약하지 않는다.

## Related canonical documents (v4.2 동기화)

- \docs/development-plan.md\ v4.2 — 작업 플랜 (WU DAG + gate exit codes)
- \docs/math-spec.md\ v1.0 — 수학·로직 규범 (D1–D9, F1–F14, P1–P7)
- \docs/document-plan.md\ v1.2 — 문서 목록
- \docs/e2e-adversarial-test-plan.md\ v1.0.1 — 적대 테스트 시나리오 60건
- \docs/implementation-guide.md\ v1.0 — 구현 가이드

