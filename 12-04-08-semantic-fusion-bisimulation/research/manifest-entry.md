# manifest-entry.md — `12-4-8` (verbatim from manifest_v1.json)

> 출처: `research/trend-research/_skill_assessment/manifest_v1.json` lines 1843–1861
> 사본 형식: 원본 JSON 객체 그대로 발췌 (수정 없음).

```json
{
  "id": "12-4-8",
  "rank_in_category": 2,
  "cat": "12",
  "topic_n": 4,
  "idea_idx": 8,
  "tier": "S",
  "total": 86,
  "name": "Semantic Fusion bisimulation local verification schema",
  "artifact_type": "standard",
  "skill_portability": 5,
  "hub_integration_effort": 5,
  "depends_on": [
    "12-1-0"
  ],
  "enables": [],
  "manifest_template": "{name: 'semantic-fusion-verifier', version: '0.1.0', schema: 'local-global projection', inputs: [scoped_event, local_rule, signature], outputs: [safety, liveness, bisimulation_witness, global_envelope], modes: [deterministic, probabilistic]}",
  "one_line_summary": "A signed local-event schema and replay verifier lift agent-local checks to global safety and liveness claims."
}
```

## 주해 (참고)

- 매니페스트 `enables: []`이지만 카테고리 메타(`cat12_meta.json.cross_category_links`)는 `cat13-signed-envelope`, `cat09-decentralized-audit`, `cat14-cross-harness-bisim`을 활성화 링크로 명시한다 — 영문 per_project assessment도 동일.
- `total: 86`은 매니페스트의 원점수. 본 디렉터리의 "cool 총점 10/10"은 사용자가 부여한 A/B 이축 점수(A=5, B=5)로 별도 정의된다 — `README.md` §"기본 정보" 표 참조.