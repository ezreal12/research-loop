# 16-04-6 — per_project/cat16_projects.json 발췌

출처: `research/trend-research/_skill_assessment/per_project/cat16_projects.json` (lines 17-28, fetch 2026-09-09)

> ID-불일치 노트: 동일 프로젝트가 `per_category/cat16_meta.json`에는 `cat16-2-2`로 표기됨. per_project는 `16-04-6`을 canonical로 사용.

```json
{
  "id": "16-04-6",
  "name": "Long-horizon cross-domain benchmark",
  "tier": "S",
  "total": 85,
  "artifact_type": "standard",
  "skill_portability": 3,
  "hub_integration_effort": 5,
  "depends_on": ["13-agentbench-integration", "16-01-0"],
  "enables": ["05-capability-profiling", "09-long-horizon-eval"],
  "manifest_template": "long_horizon_bench: {domains:[SWE,ML,security,UI,API], horizons:[1h,4h,8h], sources:[METR,AgentBench,OSWorld,ToolBench], output:{pass_rate_curve, frontier_plot}}"
}
```

## 의존성 불일치 노트

| 출처 | depends_on | 비고 |
|---|---|---|
| `manifest_v1.json` (canonical) | `["cat16-1-0", "cat16-3-4"]` | 둘 다 동일 카테고리(cat16) 내부 |
| `per_project/cat16_projects.json` | `["13-agentbench-integration", "16-01-0"]` | cat13 외부 의존성 포함 |

- `cat16-1-0` ≡ `16-01-0`: Multi-modal success criteria oracle (동일 프로젝트, ID 표기만 다름)
- `cat16-3-4` ≡ `16-03-4`: Pareto frontier oracle
- `13-agentbench-integration`: cat13의 AgentBench 통합 substrate
- manifest_v1.json이 canonical이며 per_project은 미반영 가능성. 두 파일 모두 명시하고 `manifest_v1.json` 우선.
