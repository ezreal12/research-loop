# concept-description.md — 12-4-8 한국어 개념 해설

> 출처: `research/trend-research/_concepts_descriptions/cat12.json` `projects[1]` (rank 2)
> 사본 형식: 원본 JSON 객체 그대로 발췌 (수정 없음)

---

## 원본 (verbatim)

```json
{
  "rank": 2,
  "cat": "12", "topic_n": 4, "idea_idx": 8, "tier": "S", "total": 86,
  "name": "Semantic Fusion bisimulation 기반 local verification schema",
  "one_liner": "분산 환경 로컬 검증으로 전역 안전 보장",
  "key_concepts": [
    {"term": "bisimulation", "ko_explanation": "이중 모의 시뮬레이션. 두 시스템이 외부에서 볼 때 행동을 구분할 수 없음을 증명하는 수학적 도구. 여기서는 '각 에이전트의 로컬 실행 = 전역 시스템의 일부 투영'을 의미."},
    {"term": "Semantic Fusion", "ko_explanation": "의미 융합. 각 에이전트가 자기 시야의 데이터만으로 검증을 마치면, 전체 시스템도 같은 의미를 갖도록 융합하는 기법."},
    {"term": "decentralized MAS", "ko_explanation": "분산 멀티에이전트. 에이전트가 한 서버가 아니라 여러 조직·회사·지점에 흩어져 있는 시스템."},
    {"term": "local-global equivalence", "ko_explanation": "로컬-전역 등가성. 개별 지점의 규칙 검증이 통과하면 전체 시스템도 같은 안전성을 갖는 성질."}
  ],
  "how_it_works": "1단계: 분산 환경의 각 에이전트는 자기 시야(scope)의 공유 메모리 조각만 본다. 2단계: 에이전트는 그 조각에 대해 로컬 규칙(local rule) 검증을 수행한다. 3단계: 검증 통과 결과는 자동으로 서명된 전역 감사 envelope에 누적된다. 4단계: 감사자는 sub-agent의 자체 보고를 믿지 않고도 로컬 규칙을 다시 돌려서 bisimulation 등가성을 재생성(replay)한다. 5단계: 로컬에서 검증을 통과한 것들은 수학적으로 전역 safety/liveness도 보장받는다. Zaichyk 2026은 250개 에이전트, 11,000건 업데이트로 이를 실증했다.",
  "principle": "원칙은 '컴포저빌리티(composability)'다. 큰 시스템의 안전성은 작은 조각들의 안전성으로부터 합성 가능하다는 소프트웨어 모듈식 사고를 멀티에이전트 검증으로 확장한 것이다. 비유하면, 각 식당 위생 검사가 통과되면 도시 전체 식품 안전도 보장된다는 논리와 같다. 단, 각 식당이 자기 메뉴만 검사하므로 도시 감사원은 그 검사 결과를 다시 합쳐 '도시 전체가 안전한가'를 증명할 수 있어야 한다. 이 합성 가능성을 bisimulation이 수학적으로 보장해준다.",
  "terminology": [
    {"term": "liveness", "ko_explanation": "라이브니스. 시스템이 언젠가 진전을 이룬다는 보장. '굳어 죽지 않는다'는 뜻."},
    {"term": "safety", "ko_explanation": "세이프티. 시스템이 절대 나쁜 상태에 들어가지 않는다는 보장."},
    {"term": "ontology", "ko_explanation": "온톨로지. 어떤 영역의 개념과 관계를 형식적으로 정의한 사전. 에이전트가 자기 시야의 의미를 일관되게 해석하는 데 쓰인다."},
    {"term": "projection", "ko_explanation": "투영. 전역 상태에서 한 에이전트가 볼 수 있는 부분만 잘라낸 조각."}
  ],
  "tech_keywords": ["bisimulation", "decentralized MAS", "local-global equivalence", "verifiable autonomy", "signed audit envelope"],
  "related_projects": "cat14의 Cross-harness 이식성과 연결  /  bisimulation 스키마가 Pi/Hermes 두 하네스에서 동일하게 작동해야 진정한 harness-agnostic / cat13의 Signed span envelope와 연결  /  로컬 검증을 signed span으로 출력하는 envelope 규격 공유 가능"
}
```

---

## 핵심 한국어 해설 (압축 정리)

### 한 줄 정의

> **분산 환경 로컬 검증으로 전역 안전 보장**

### 4가지 key_concepts

1. **bisimulation (동형 사상)** — 두 시스템이 외부에서 행동을 구분할 수 없음을 증명하는 수학적 도구. 여기서는 "각 에이전트의 로컬 실행 = 전역 시스템의 일부 투영"을 의미.
2. **Semantic Fusion (의미 융합)** — 각 에이전트가 자기 시야만으로 검증을 마치면 전체 시스템도 같은 의미를 갖도록 융합하는 기법.
3. **decentralized MAS (분산 멀티에이전트)** — 에이전트가 여러 조직·회사·지점에 흩어져 있는 시스템.
4. **local-global equivalence (로컬-전역 등가성)** — 개별 지점 검증 통과 → 전체 시스템 안전.

### 어떻게 작동하는가 (5단계)

1. 분산 환경의 각 에이전트는 자기 시야의 공유 메모리 조각만 본다.
2. 에이전트는 그 조각에 대해 로컬 규칙 검증을 수행한다.
3. 검증 통과 결과는 자동으로 서명된 전역 감사 envelope에 누적된다.
4. 감사자는 sub-agent 보고를 믿지 않고도 로컬 규칙을 재실행해 bisimulation 등가성을 재생성한다.
5. 로컬 검증 통과 → 수학적으로 전역 safety/liveness 보장.

→ Zaichyk 2026은 250개 에이전트 / 11,000건 업데이트로 실증.

### 원칙

> **컴포저빌리티(composability)** — 큰 시스템의 안전성이 작은 조각의 안전성으로부터 합성 가능하다는 모듈식 사고의 멀티에이전트 검증 확장.

비유: **각 식당의 위생 검사가 통과되면 도시 전체 식품 안전도 보장된다는 논리와 같다**. 단, 도시 감사원이 그 검사 결과를 다시 합쳐 "도시 전체가 안전한가"를 증명할 수 있어야 하고, bisimulation이 그 합성 가능성을 수학적으로 보장한다.

### 4가지 보조 용어

- **liveness (라이브니스)** — 시스템이 언젠가 진전을 이룬다는 보장 ("굳어 죽지 않는다")
- **safety (세이프티)** — 시스템이 절대 나쁜 상태에 들어가지 않는다는 보장
- **ontology (온톨로지)** — 어떤 영역의 개념과 관계를 형식적으로 정의한 사전
- **projection (투영)** — 전역 상태에서 한 에이전트가 볼 수 있는 부분만 잘라낸 조각

### 5가지 tech_keywords

`bisimulation` · `decentralized MAS` · `local-global equivalence` · `verifiable autonomy` · `signed audit envelope`

### 관련 프로젝트

- **cat14 Cross-harness 이식성** — bisimulation 스키마가 Pi/Hermes 두 하네스에서 동일 작동해야 진정한 harness-agnostic.
- **cat13 Signed span envelope** — 로컬 검증을 signed span으로 출력하는 envelope 규격 공유 가능.