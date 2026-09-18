# per_project/cat01_projects.json — entry for `01-04-16`

Source: `research/trend-research/_skill_assessment/per_project/cat01_projects.json`
fetched: 2026-09-09 (this turn)

## Exact JSON snippet

```json
{
  "id": "01-4-16",
  "rank": 1,
  "cat": "01",
  "topic_n": 4,
  "idea_idx": 16,
  "tier": "S",
  "total": 94,
  "name": "Corrupt-Success 정량 분류기 + Inspect AI Scorer 통합",
  "artifact_type": "skill",
  "skill_portability": 4,
  "hub_integration_effort": 4,
  "depends_on": [],
  "enables": ["01-4-15"],
  "manifest_template": "{name: 'corrupt-success-classifier', version: '0.1.0', inputs: [trajectory], outputs: [corrupt_success_score: float, axis_scores: {utility, efficiency, interaction, integrity}], scorer_class: 'InspectAI4AxisClassifier', training_data: 540}",
  "one_line_summary": "PAE 4축 분류기로 corrupt-success 정량 점수를 산출하고 Inspect AI scorer 슬롯에 끼워 넣음"
}
```

## Field notes

- `id` is written as `01-4-16` here (per-project file uses single-digit subtopic numbering) — manifest_v1.json uses `01-04-16`. Both refer to the same project; the canonical form requested by the user is `01-04-16`.
- `rank`: 1 (highest priority in cat01)
- `depends_on`: empty array — no upstream dependencies
- `enables`: `["01-4-15"]` — the open-ended rubric grader consumes this classifier to strengthen its procedural integrity axis
