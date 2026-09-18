# per_category/cat01_meta.json — relevant snippet for `01-04-16`

Source: `research/trend-research/_skill_assessment/per_category/cat01_meta.json`
fetched: 2026-09-09 (this turn)

## Category meta header

```json
{
  "category": "01",
  "category_title_ko": "목표",
  "category_title_en": "Goal / Intent Tracking",
  "project_count": 8,
  "category_archetype": "에이전트가 사용자 의도를 입력 단계에서 받아 실행 게이트, 평가 스코어러, 행동 검증까지 '의도 일관성(integrity)'으로 종단간 추적·평가하는 메타-관측 레이어.",
  "common_patterns": [
    "intent-unit / per-turn granularity: 사용자 의도를 조각·턴·축 단위로 분해해 시간에 따라 보존·표류·변질을 측정",
    "trajectory-level labeling: 최종 결과가 아니라 실행 궤적 전체에 라벨·점수·봉투를 부여",
    "gate / scorer / benchmark 3-form: 각 아이디어가 정책 훅, 채점 어댑터, 벤치마크 중 하나로 표현 가능",
    "multi-valued or multi-axis scoring: True/Indeterminate/False 같은 삼치 또는 Utility/Efficiency/Interaction/Procedure 같은 4축으로 단일 점수의 한계 극복",
    "Inspect AI / VitaBench / Spec Kit 같은 2026 표준 인프라와의 통합을 interface로 고정",
    "cross-harness portability: Pi/Hermes/LangGraph/AutoGen 어디서든 같은 메트릭을 재현해야 한다는 일관된 주장"
  ],
  "skill_potential_count": 5,
  "harness_potential_count": 1,
  "standard_potential_count": 2,
  "projects": [ ... ],
  "inter_project_dependencies": [ ... ],
  "cross_category_links": [ ... ]
}
```

## Project entry for `01-04-16` (rank 1 in cat01_meta)

```json
{
  "rank": 1,
  "cat": "01", "topic_n": 4, "idea_idx": 16, "tier": "S", "total": 94,
  "name": "Corrupt-Success 정량 분류기 + Inspect AI Scorer 통합",
  "artifact_type": "skill",
  "skill_portability": 5,
  "hub_integration_effort": 5,
  "depends_on": ["01-2-5"],
  "enables": ["01-4-15", "cat09-NearMiss-Audit", "cat14-postmortem"],
  "manifest_template": "{name, version, inputs: [trajectory], outputs: [corrupt_success_label, axis_scores], scorer_class: 'InspectAI4AxisClassifier', axes: [utility, efficiency, interaction_quality, procedural_integrity], pass_n_gate: 4}",
  "one_line_summary": "PAE 4축 분류기를 Inspect AI scorer 슬롯에 끼워 보고된 성공의 27-78% 거짓 성공을 자동 분리하는 plug-in 채점기."
}
```

> ⚠️ **Cross-source note**: cat01_meta.json lists `depends_on: ["01-2-5"]` and `skill_portability: 5` / `hub_integration_effort: 5`, while manifest_v1.json and per_project/cat01_projects.json both list `depends_on: []` and `skill_portability: 4` / `hub_integration_effort: 4`. The rank-1 entry is the **most contradictory** across the three files; the discrepancy is documented as an open uncertainty (see SUMMARY.md).

## Shared interface (IntentTelemetry) — relevant pieces

```json
"shared_interface_proposal": {
  "interface_name": "IntentTelemetry",
  "outputs": [
    "intent_units: 원문 분해된 의도 조각 + 보존 여부",
    "drift_series: 매 턴 divergence 시계열 + re-grounding trigger",
    "t_i_f_scores: 요구사항별 삼치 점수 + 보류/실행 결정",
    "corrupt_success_label: 4축 점수 + Pass^N 게이트 결과",
    ...
  ],
  "events": [
    "corrupt-success-flagged",
    "trajectory-evaluated",
    ...
  ],
  "example_skills": [
    "skill/corrupt-success-scorer",
    ...
  ]
}
```

## inter_project_dependencies entries that involve 01-4-16

```json
{"from": "01-2-5", "to": "01-4-16", "why": "indeterminacy gate가 procedural integrity 축의 거짓 성공 사례를 식별"},
{"from": "01-4-16", "to": "01-4-15", "why": "corrupt-success scorer가 open-ended rubric scorer의 procedural integrity 축 보강"},
{"from": "01-4-15", "to": "01-4-16", "why": "open-ended rubric이 잡지 못하는 절차 위반을 corrupt-success 분류기가 보완"}
```

## cross_category_links entries that involve 01-4-16

```json
{"from": "01-4-16", "to": "cat09-NearMiss-Audit", "why": "corrupt-success scorer + NearMiss-Audit가 절차 위반과 안전 위반을 동시 검출"},
{"from": "01-4-16", "to": "cat14-postmortem", "why": "postmortem 파이프라인의 후처리 단계로 거짓 성공 패턴 추출"}
```
