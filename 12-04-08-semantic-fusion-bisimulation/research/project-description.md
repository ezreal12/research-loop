# project-description.md — 12-4-8 한국어 프로젝트 해설

> 출처: `research/trend-research/_projects_descriptions/cat12.json` `projects[1]` (rank 2)
> 사본 형식: 원본 JSON 객체 그대로 발췌 (수정 없음)

---

## 원본 (verbatim)

```json
{
  "rank": 2,
  "cat": "12",
  "topic_n": 4,
  "idea_idx": 8,
  "tier": "S",
  "total": 86,
  "name": "Semantic Fusion bisimulation 기반 local verification schema",
  "one_liner": "분산 환경 로컬 검증으로 전역 안전 보장",
  "what_is_this": "에이전트 여러 개가 각자 다른 조직·회사에 흩어져 있을 때(decentralized), 모든 로컬 규칙이 검증을 통과하면 전체 시스템(global)도 안전하고 살아있다(liveness)고 수학적으로 보장하는 스키마다. Zaichyk 2026 논문은 bisimulation(두 시스템이 외부에서 봤을 때 행동이 구분 불가능함을 증명하는 수학적 도구) 정리를 이용해 '각 에이전트의 로컬 실행은 전역 의미구조의 투영(projection)과 행동상 동일하다'를 보였다. 비유하면, 각 지점 직원이 사내 규칙을 잘 지키는지 검사하면 본사 전체 규칙도 자동으로 OK라는 보장을 미리 받는 것과 같다. 250개 에이전트, 11,000건 이상 검증 업데이트로 수렴이 입증됐다.",
  "what_to_build": "(1) Pi/Hermes의 typed context/event schema에 Semantic Fusion 호환 어휘를 도입한다. (2) 각 sub-agent 출력에 대해 로컬 규칙(local rule) 검증을 수행하고 통과하면 결과를 자동으로 서명된 전역 감사 envelope에 추가한다. (3) 감사자가 sub-agent의 자체 보고를 신뢰하지 않고도 로컬 규칙을 다시 돌려서 bisimulation 등가성을 검증할 수 있는 replay 인터페이스를 제공한다. (4) EU AI Act·SOC2·ISO 42001 같은 규제에서 요구하는 감사 요건을 충족하는지 확인한다.",
  "why_it_matters": "분산 멀티에이전트(예: 다 회사 B2B 에이전트, federated research agents, marketplace agents)는 현재 '일관된 상태에 도달했다' 정도의 비공식적 보장만 있다. bisimulation 결과는 정형(formal) 보장의 첫 사례다. 금융·의료·정부 조달 같은 규제 사용자에게는 이 보장이 있어야 멀티에이전트 배포가 '실험적'에서 '감사 가능'으로 격상된다.",
  "tech_keywords": ["bisimulation", "decentralized MAS", "local-global equivalence", "verifiable autonomy", "audit envelope"],
  "oss_competition": "Zaichyk 본인의 reference architecture는 논문 코드 단계이지 harness 통합이 아니다. OpenHuman과 Agent Relay는 비공식 로컬 감사를 제공할 뿐 bisimulation 스타일 등가성 증명은 없다. A2Auth와 PEDIGREE IETF draft도 제안 단계다."
}
```

---

## 핵심 한국어 해설 (압축 정리)

### 한 줄

> **분산 환경 로컬 검증으로 전역 안전 보장**

### 이것은 무엇인가 (`what_is_this`)

- 에이전트 여러 개가 각자 다른 조직·회사에 흩어져 있을 때, 모든 로컬 규칙 검증을 통과하면 전체 시스템도 안전하고 살아있다고 **수학적으로 보장**하는 스키마.
- Zaichyk 2026 논문은 bisimulation 정리를 이용해 "각 에이전트의 로컬 실행은 전역 의미구조의 투영과 행동상 동일하다"를 보였다.
- **비유**: 각 지점 직원이 사내 규칙을 잘 지키는지 검사하면 본사 전체 규칙도 자동으로 OK라는 보장을 미리 받는 것과 같다.
- **실증**: 250개 에이전트, 11,000건 이상 검증 업데이트로 수렴 입증.

### 무엇을 만들 것인가 (`what_to_build`)

1. Pi/Hermes의 typed context/event schema에 **Semantic Fusion 호환 어휘**를 도입한다.
2. 각 sub-agent 출력에 대해 로컬 규칙 검증 수행 → 통과하면 **자동으로 서명된 전역 감사 envelope에 추가**.
3. 감사자가 sub-agent 자체 보고를 신뢰하지 않고도 **로컬 규칙을 다시 돌려서 bisimulation 등가성 검증** 가능한 replay 인터페이스 제공.
4. EU AI Act·SOC2·ISO 42001 같은 규제 감사 요건 충족 여부 확인.

### 왜 중요한가 (`why_it_matters`)

- 분산 멀티에이전트(B2B 에이전트, federated research agents, marketplace agents)는 현재 "일관된 상태에 도달했다" 정도의 **비공식적 보장만** 있다.
- bisimulation 결과는 **정형(formal) 보장의 첫 사례**다.
- 금융·의료·정부 조달 같은 규제 사용자에게는 이 보장이 있어야 멀티에이전트 배포가 **"실험적"에서 "감사 가능"으로 격상**된다.

### tech_keywords (5개)

`bisimulation` · `decentralized MAS` · `local-global equivalence` · `verifiable autonomy` · `audit envelope`

### OSS 경쟁 구도 (`oss_competition`)

- **Zaichyk 본인의 reference architecture**: 논문 코드 단계, harness 통합 전무.
- **OpenHuman / Agent Relay**: 비공식 로컬 감사만 제공, bisimulation 스타일 등가성 증명 없음.
- **A2Auth / PEDIGREE**: IETF draft 제안 단계.

→ **현재 어떤 OSS도 reference architecture 수준 통합을 하지 못함**. 본 프로젝트가 채울 영역이 분명하다.