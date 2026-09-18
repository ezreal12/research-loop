# SUMMARY — 16-04-6 Long-horizon cross-domain benchmark

## 5줄 핵심 요약

1. **무엇**: METR HCAST · AgentBench · TheAgentCompany · OSWorld · ToolBench에서 1h/4h/8h 작업을 추출해 SWE·ML·보안·UI·API 5도메인 horizon 곡선과 sustained success rate를 그리는 통합 벤치마크 오케스트레이터.
2. **왜**: LMArena·SWE-bench 같은 기존 평가는 5분 이내 작업만 측정. 실제 고객 지원 에이전트는 수 시간 동안 동작. TheAgentCompany에서도 최고 에이전트가 30%만 성공 — long-horizon 평가는 2026 unsolved.
3. **차별점**: 5영역을 한 harness로 묶는 OSS는 2026-09 기준 없음 (METR HCAST = 3도메인만, AgentBench = 시간축 부재, OSWorld = UI만).
4. **본질**: 새 벤치마크 데이터셋이 아닌 **오케스트레이션 glue + horizon 곡선 시각화**. → D(neither) 판정: 단독 skill/harness 구현이 아닌 외부 substrate 통합 명세.
5. **상태**: S-tier, cool score 9/10 (A=4 fundamentals × B=5 unsolved), depends_on 3개 모두 미구현.

## A축·B축 평가 근거 1줄씩

- **A축 (LLM fundamentals, 4점)**: long-horizon 시간 축 + 5도메인 매트릭스는 LLM의 도메인별 비대칭성과 추론 능력의 시간 감쇠 곡선이라는 fundamentals를 직접 측정하는 도구.
- **B축 (2026 unsolved, 5점)**: 5영역 × 3 horizon 통합 평가 환경의 공백이 2026년 9월 기준 명확 — METR HCAST(3도메인만) / AgentBench(시간축 부재) / OSWorld(UI만)이 단편화, 통합 harness 없음.

## manifest_template 발췌

```yaml
name: long_horizon_bench
version: 0.1.0
inputs:
  task_pool_sampler
  harness_spec
outputs:
  - horizon_curve
  - sustained_success_rate
  - jagged_profile
domains: ['swe','ml','security','ui','api']
horizon_levels: ['1h','4h','8h']
substrates:
  - metr_hcast
  - agentbench
  - theagentcompany
  - osworld
  - toolbench
```

## 의존성 다이어그램 (텍스트 묘사)

```
                     ┌───────────────────────────────┐
                     │   16-04-6 (this project)      │
                     │   Long-horizon cross-domain   │
                     │   benchmark [D — neither]     │
                     └───┬─────────────┬─────────────┘
                         │ depends_on  │ enables
              ┌──────────┴──────┐      ├───────────────────────┐
              ▼                 ▼      ▼                       ▼
       ┌──────────┐      ┌──────────┐  ┌────────────────────┐ ┌──────────────────────┐
       │ 16-01-0  │      │ 16-03-4  │  │ 13-agentbench-     │ │ 09-tool-use-eval     │
       │ [A] skill│      │ [C] both │  │ integration        │ │ (cat09)              │
       │ Multi-   │      │ Pareto   │  │ (cat13 substrate)  │ │ downstream consumer  │
       │ modal    │      │ frontier │  │                    │ │                      │
       │ success  │      │ oracle   │  │                    │ │                      │
       │ criteria │      │          │  │                    │ │                      │
       └──────────┘      └──────────┘  └────────────────────┘ └──────────────────────┘
            │                 │
            │ enables         │ cat16 internal
            ▼                 ▼
       ┌──────────┐      ┌──────────┐
       │ 16-02-2  │      │ 16-05-8  │
       │ 16-03-4  │      │ Cross-   │
       │ 16-04-6  │      │ harness  │
       │ 16-05-8  │      │ real-    │
       │          │      │ user Elo │
       └──────────┘      └──────────┘
       (Multi-modal success criteria oracle이 본 프로젝트를 직접 enable)
       (Pareto frontier oracle이 16-5-8을 enable, 그 결과가 본 프로젝트의 cost/latency 입력에 합류)

       cat16 카테고리 내부 흐름:
       16-01-0 (Multi-modal success) ─┐
                                      ├──→ 16-04-6 (this) ──→ 16-05-8 (Cross-harness Elo)
       16-02-2 (Cross-domain accuracy)┤
                                      │
       16-03-4 (Pareto frontier) ─────┘
```

### 범례

- `[A] skill` = CRITERIA 분류 A (skill-development-feasible)
- `[C] both` = CRITERIA 분류 C (skill + harness 둘 다 가능)
- `[D] neither` = CRITERIA 분류 D (단독 구현 비현실적) ← **본 프로젝트**

### 핵심 발견

- 본 프로젝트(`16-04-6`)는 **cat16 그래프의 후방 노드**. 세 개의 선행 의존을 받는다.
- `16-01-0` (Multi-modal success oracle) — 본 프로젝트가 채점할 때 multi-channel typed success schema 사용 가능
- `16-03-4` (Pareto frontier) — cost/latency 측정값을 본 프로젝트에 제공
- `13-agentbench-integration` (cat13 외부, per_project 기준) — 본 프로젝트의 5개 substrate 중 하나
- 본 프로젝트의 출력은 `16-05-8` (Cross-harness real-user Elo)의 하위 메트릭으로 합류

→ **cat16의 hub 역할을 하는 메타 평가 노드**.
