# manifest_v1.json — entry for `01-04-16`

Source: `research/trend-research/_skill_assessment/manifest_v1.json`
fetched: 2026-09-09 (this turn)

## Project ID

`01-04-16`

## Exact JSON snippet

```json
{
  "id": "01-04-16",
  "rank_in_category": 1,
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
  "enables": [
    "01-4-15"
  ],
  "manifest_template": "{name: 'corrupt-success-classifier', version: '0.1.0', inputs: [trajectory], outputs: [corrupt_success_score: float, axis_scores: {utility, efficiency, interaction, integrity}], scorer_class: 'InspectAI4AxisClassifier', training_data: 540}",
  "one_line_summary": "PAE 4축 분류기로 corrupt-success 정량 점수를 산출하고 Inspect AI scorer 슬롯에 끼워 넣음"
}
```

## Key fields summary

| Field | Value |
|---|---|
| id | `01-04-16` |
| rank_in_category | 1 (highest in cat01) |
| tier | S |
| total score | 94 |
| artifact_type | skill |
| skill_portability | 4 |
| hub_integration_effort | 4 |
| depends_on | `[]` (no upstream dependencies) |
| enables | `["01-4-15"]` (Open-Ended Completion Grading depends on this) |
| one_line_summary | PAE 4축 분류기로 corrupt-success 정량 점수를 산출하고 Inspect AI scorer 슬롯에 끼워 넣음 |

## Manifest template (verbatim)

```
{name: 'corrupt-success-classifier', version: '0.1.0',
 inputs: [trajectory],
 outputs: [corrupt_success_score: float,
           axis_scores: {utility, efficiency, interaction, integrity}],
 scorer_class: 'InspectAI4AxisClassifier',
 training_data: 540}
```
