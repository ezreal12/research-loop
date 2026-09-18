# 16-04-6 — manifest_v1.json 발췌

출처: `research/trend-research/_skill_assessment/manifest_v1.json` (lines 2371-2393, fetch 2026-09-09)

ID 불일치 노트: `per_category/cat16_meta.json`과 `per_project/cat16_projects.json`은 동일 프로젝트를 각각 `cat16-2-2` / `16-04-6`로 표기. 본 디렉토리의 표준 ID는 `16-04-6` (manifest_v1.json, per_project 일치). depends_on은 manifest_v1.json을 canonical로 사용.

```json
{
  "id": "16-04-6",
  "rank_in_category": 2,
  "cat": "16",
  "topic_n": 4,
  "idea_idx": 6,
  "tier": "S",
  "total": 85,
  "name": "Long-horizon cross-domain benchmark",
  "artifact_type": "skill",
  "skill_portability": 4,
  "hub_integration_effort": 4,
  "depends_on": [
    "cat16-1-0",
    "cat16-3-4"
  ],
  "enables": [
    "cat13-agentbench-integration",
    "cat09-tool-use-eval"
  ],
  "manifest_template": "{name, version, inputs: [task_pool_sampler, harness_spec], outputs: [horizon_curve, sustained_success_rate, jagged_profile], domains: ['swe','ml','security','ui','api'], horizon_levels: ['1h','4h','8h'], substrates: ['metr_hcast','agentbench','theagentcompany','osworld','toolbench']}",
  "one_line_summary": "METR HCAST + AgentBench + TheAgentCompany에서 1h/4h/8h 작업을 추출해 도메인별 horizon 곡선과 sustained success rate를 그리는 통합 벤치마크 오케스트레이터."
}
```
