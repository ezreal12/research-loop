# cat16_meta.json 발췌 — 16-04-6 관련 부분

출처: `research/trend-research/_skill_assessment/per_category/cat16_meta.json` (fetch 2026-09-09)

> ID-불일치 노트: 동일 프로젝트가 `cat16_meta.json`에는 `cat16-2-2`로 표기됨. 본 디렉토리 표준 ID는 `16-04-6`.

## cat16-2-2 (≡ 16-04-6): Long-horizon cross-domain benchmark

```json
{
  "rank": 2,
  "cat": "16", "topic_n": 4, "idea_idx": 6, "tier": "S", "total": 85,
  "name": "Long-horizon cross-domain benchmark",
  "artifact_type": "skill",
  "skill_portability": 4,
  "hub_integration_effort": 4,
  "depends_on": ["cat16-1-0", "cat16-3-4"],
  "enables": ["cat13-agentbench-integration", "cat09-tool-use-eval"],
  "manifest_template": "{name, version, inputs: [task_pool_sampler, harness_spec], outputs: [horizon_curve, sustained_success_rate, jagged_profile], domains: ['swe','ml','security','ui','api'], horizon_levels: ['1h','4h','8h'], substrates: ['metr_hcast','agentbench','theagentcompany','osworld','toolbench']}",
  "one_line_summary": "METR HCAST + AgentBench + TheAgentCompany에서 1h/4h/8h 작업을 추출해 도메인별 horizon 곡선과 sustained success rate를 그리는 통합 벤치마크 오케스트레이터."
}
```

## 카테고리 컨텍스트 (cat16_meta 공통)

```json
{
  "category": "16",
  "category_title_ko": "평가",
  "category_title_en": "Evaluation / Cross-domain Benchmark",
  "project_count": 5,
  "category_archetype": "에이전트의 능력을 단일 점수가 아닌 다축(다채널·다분야·다judge·다harness·다시간지평)으로 동시에 측정해 vendor가 잘하는 차원만 골라 점수를 부풀리는 구조를 깨는 메타-평가 레이어."
}
```

## shared_interface_proposal (cat16 공통)

- `EvalFrontierMatrix`: 벤치마크 작업 + 에이전트 trajectory를 받아 모달리티·도메인·judge·harness·horizon·cost/latency 다축 점수와 frontier 곡선을 first-class 객체로 산출.
- 16-04-6는 이 인터페이스에서 **horizon_curve** 출력(`horizon_curve: horizon 단계별 pass-rate-over-horizon 곡선`)을 직접 제공.

## depends_on / enables (cat16 내부)

```json
{"from": "16-2-2", "to": "16-4-6", "why": "judge 불일치율 메트릭이 horizon 단계별 정확도 측정의 신뢰성 표시기로 활용"}
{"from": "16-3-4", "to": "16-4-6", "why": "Pareto oracle의 비용/지연 프로파일러가 long-horizon 작업의 자원 축 측정값을 제공"}
{"from": "16-4-6", "to": "16-5-8", "why": "long-horizon harness 비교 결과가 cross-harness Elo의 하위 메트릭으로 합류"}
```

> 카테고리 내부에서 16-04-6은 **16-2-2**(Cross-domain accuracy), **16-3-4**(Pareto frontier)로부터 입력을 받고 **16-5-8**(Cross-harness Elo)에 데이터를 공급한다. cat16의 후방 노드.
