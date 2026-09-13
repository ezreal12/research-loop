# per-project-assessment.md — `12-4-8` (verbatim from cat12_projects.json)

> 출처: `research/trend-research/_skill_assessment/per_project/cat12_projects.json` `projects[1]`
> 사본 형식: 원본 JSON 객체 그대로 발췌 (수정 없음).

```json
{
  "id": "12-4-8",
  "rank": 2,
  "cat": "12",
  "topic_n": 4,
  "idea_idx": 8,
  "tier": "S",
  "total": 86,
  "name": "Semantic Fusion bisimulation local verification schema",
  "artifact_type": "standard",
  "skill_portability": 5,
  "hub_integration_effort": 5,
  "depends_on": ["12-1-0"],
  "enables": [],
  "manifest_template": "{name: 'semantic-fusion-verifier', version: '0.1.0', schema: 'local-global projection', inputs: [scoped_event, local_rule, signature], outputs: [safety, liveness, bisimulation_witness, global_envelope], modes: [deterministic, probabilistic]}",
  "one_line_summary": "A signed local-event schema and replay verifier lift agent-local checks to global safety and liveness claims.",
  "assessment": "This is a high-value protocol or standard candidate for decentralized deployments because it targets a formal assurance gap, not another agent framework. The bisimulation theorem and 250-agent, 11,000-plus-update evidence provide unusually strong grounding. Implementation difficulty is high: projection semantics, clock/order assumptions, probabilistic refresh, failures, and ontology compatibility must be explicit before a harness can claim equivalence. A staged artifact should first verify deterministic local rules and emit witnesses, then test probabilistic and failure cases; regulatory mapping must remain an evaluation output, not an unsupported compliance promise."
}
```

## assessment 전문 (한국어 해설)

원문 assessment는 영어이지만, 의도를 한국어로 풀면 다음과 같다:

- 분산 환경에서 정형 보장(formal assurance)의 공백을 겨냥하므로 **에이전트 프레임워크가 아닌 표준 후보**로서 가치가 높다.
- bisimulation 정리와 250-agent / 11,000+ update 증거가 **비정상적으로 강한 grounding**을 제공한다.
- **구현难度 높음** — projection semantics, clock/order 가정, probabilistic refresh, failures, ontology 호환성이 명시되어야 harness가 등가성을 주장할 수 있다.
- **staged rollout 전략**:
  1. 결정론적 로컬 규칙부터 검증 + witness 발행
  2. 그다음 probabilistic + failure cases 검증
- regulatory mapping은 **평가 출력으로 남겨야**지 unsupported compliance promise가 되면 안 된다.

## 비교: 매니페스트 vs per_project

| 필드 | manifest_v1.json | per_project (cat12) | 비고 |
|---|---|---|---|
| `manifest_template` | `{name: 'semantic-fusion-verifier', version: '0.1.0', schema: 'local-global projection', ...}` | 동일 | 일치 |
| `depends_on` | `["12-1-0"]` | `["12-1-0"]` | 일치 |
| `enables` | `[]` | `[]` (per_project), `cat13/09/14` (cat_meta cross_category_links) | 다름 |

→ 매니페스트 자체는 `enables`가 비어있고, 카테고리 메타의 cross-category link로 활성화 관계가 따로 잡혀 있다.