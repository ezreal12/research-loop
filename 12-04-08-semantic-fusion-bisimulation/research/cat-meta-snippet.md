# cat-meta-snippet.md — cat12 (멀티에이전트) 카테고리 메타 발췌

> 출처: `research/trend-research/_skill_assessment/per_category/cat12_meta.json`
> 발췌 범위: 카테고리 제목 / 프로젝트 12-4-8 / 12-4-8 관련 의존성·cross-category 링크

---

## 1. 카테고리 헤더

```json
{
  "category": "12",
  "category_title_ko": "멀티에이전트",
  "category_title_en": "Multi-agent / Coordination",
  "project_count": 7,
  "category_archetype": "멀티에이전트의 모든 거버넌스 결정(역할/엣지/추론/토폴로지/검증/담합)을 typed trace envelope으로 봉인해 cross-harness 결정론적 재생이 가능한 감사 산출물로 변환하는 메타-관측 계층.",
  "common_patterns": [
    "signed trace envelope 패턴: 7개 중 5개가 '서명 봉투 + 외부 감사자 replay' 수렴",
    "typed attribute exposure: role/reasoning/topology/collapse/anti-collusion 모두 typed enum 노출 필요",
    "ablation-as-verification: persona/reasoning/topology ablation으로 정당성 입증",
    "harness-agnostic replay endpoint: 모든 프로젝트가 Pi/Hermes에서 동일 재현 요구",
    "evidence-backed quantitative claims: 90pp, +3.35%/-15.38%, 46.41%, 48.5%, 250-agent SF 모두 인용 가능 수치",
    "OSS partial-coverage gap: OpenHuman/Omnigent/APEX/CrewAI/LangGraph/MetaGPT가 substrate만 제공, 측정/서명/typed attribute 비어 있음",
    "governance lever conversion: '숨은 거버넌스 레버'를 '감사 가능 artifact'로 변환하는 동일 방향"
  ]
}
```

→ `common_patterns`에 "250-agent SF"가 인용 가능 수치로 명시됨.

---

## 2. shared_interface_proposal 발췌

```json
{
  "interface_name": "CoordinationEnvelope",
  "purpose": "멀티에이전트의 거버넌스 결정(역할/엣지/추론/토폴로지/검증/담합)을 typed envelope에 봉인하고, role/topology/reasoning 채널 ablation/replay로 Pi/Hermes 양쪽에서 동일 결론 재현을 검증하는 공통 계측 인터페이스.",
  "inputs": [
    "agent_graph: 노드/엣지/역할/페르소나/추론 모드 속성",
    "task_input: 멀티에이전트 작업 입력 (원문 + 의도 조각)",
    "topology_spec: 통신 토폴로지 (static|topo_dim|pressure_field) + 파라미터",
    "collaboration_policy: 엣지 collaboration_mode (none|delegate|debate|review|vote|summary)",
    "reasoning_policy: 에이전트별 reasoning_mode (off|brief/deep) + ablation 옵션",
    "anti_collusion_config: 5개 메커니즘 + identity_fluidity_score 임계치",
    "local_rule_set: SF bisimulation용 로컬 검증 규칙 + 안전/라이브니스",
    "verifier_pubkey: RFC8785+Ed25519 공개키"
  ],
  "outputs": [
    "role_envelope: (persona_id, prompt_hash, rationale, parent_span_id) 봉투+서명",
    "edge_envelope: per-edge (collaboration_mode, cost, accuracy, latency)",
    "reasoning_envelope: per-agent (reasoning_mode, accuracy_contribution, token_cost)",
    "topology_artifact: (topology_hash, agent_assignment, edge_weight, source) signed",
    "collapse_decision: (collapse_candidate, predicted_tokens, predicted_accuracy, boundary_flag)",
    "sf_verification: (local_pass, global_proof_ref, bisimulation_trace_id) signed",
    "collusion_signal: (anti_collusion_attribute, identity_fluidity_score, flag)",
    "ablation_report: 채널별 delta(원본 vs ablation) + 통계 유의성"
  ],
  "example_skills": [
    "skill/role-provenance-envelope",
    "skill/edge-collaboration-sweeper",
    "skill/reasoning-mode-ablator",
    "skill/topology-artifact-emitter",
    "skill/oneflow-collapse-tester",
    "skill/sf-bisimulation-verifier",
    "skill/anti-collusion-monitor"
  ]
}
```

→ `sf_verification: (local_pass, global_proof_ref, bisimulation_trace_id) signed`가 본 프로젝트의 출력 contract.
→ `example_skills`에 **`skill/sf-bisimulation-verifier`** 가 명시됨 — 본 프로젝트의 핵심 artifact.

---

## 3. 12-4-8 프로젝트 항목 (verbatim)

```json
{
  "rank": 2,
  "cat": "12", "topic_n": 4, "idea_idx": 8, "tier": "S", "total": 86,
  "name": "Semantic Fusion bisimulation 기반 local verification schema",
  "artifact_type": "skill",
  "skill_portability": 4,
  "hub_integration_effort": 5,
  "depends_on": ["12-1-0"],
  "enables": ["cat13-signed-envelope", "cat09-decentralized-audit", "cat14-cross-harness-bisim"],
  "manifest_template": "{bisimulation_engine: Zaichyk-2026, property_set: [safety, liveness, temporal], regulatory_map: [EU-AI-Act, SOC2, ISO-42001]}",
  "one_line_summary": "sub-agent 로컬 검증을 signed envelope에 누적하고 bisimulation으로 전역 safety/liveness를 보장하는 verifier skill."
}
```

> **주의**: cat12_meta의 manifest_template은 Zaichyk-2026 / property_set / regulatory_map 형식이고, manifest_v1.json의 manifest_template은 semantic-fusion-verifier / local-global projection / modes 형식이다 — 두 표현 모두 보존. per_project 파일은 manifest_v1.json의 형태를 따른다.

---

## 4. 12-4-8 관련 의존성 (inter_project_dependencies 발췌)

```json
[
  {"from": "12-4-8", "to": "12-1-0", "why": "SF 로컬 검증이 role envelope에 누적"},
  {"from": "12-4-8", "to": "12-5-10", "why": "SF 글로벌 안전 증명이 anti-collusion ground-truth"}
]
```

> 원본은 `12-1-0` → `12-4-8`, `12-4-8` → `12-5-10` 방향. 본 발췌는 `from/to`를 모두 12-4-8 입장에서 보여준다.

---

## 5. cross_category_links 발췌 (12-4-8 관련)

```json
[
  {"from": "12-4-8", "to": "cat13-signed-envelope", "why": "SF local verification을 같은 signed span 규격"},
  {"from": "12-4-8", "to": "cat09-decentralized-audit", "why": "bisimulation이 EU AI Act audit 정형 증거"},
  {"from": "12-4-8", "to": "cat14-cross-harness-bisim", "why": "bisimulation이 Pi/Hermes 동일 작동해야 harness-agnostic"}
]
```

---

## 6. 본 프로젝트가 cat12 의존 그래프에서 차지하는 위치

```
12-1-0 ─────► [12-4-8] ─────► 12-5-10
  (input)     (hub)          (output)

           └─► cat13-signed-envelope
           └─► cat09-decentralized-audit
           └─► cat14-cross-harness-bisim
```

→ **카테고리 허브** — 입력으로 12-1-0을 받고, 카테고리 내 12-5-10 / cross-category 3곳(cat13/09/14)을 동시에 활성화.