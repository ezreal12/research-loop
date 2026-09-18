# cat16-development-feasibility.md 발췌 — 16-04-6

출처: `research/trend-research/_development_assessment/cat/cat16-development-feasibility.md` (lines 51-69, fetch 2026-09-09)

## D. neither

### 16-4-6: Long-horizon cross-domain benchmark
- artifact_type: standard
- tier: S
- portability: 3
- depends_on: ["13-agentbench-integration", "16-01-0"]
- **분류 사유: 본질이 벤치마크 오케스트레이션 표준 — METR HCAST·AgentBench·TheAgentCompany·OSWorld·ToolBench라는 외부 substrate를 1h/4h/8h horizon으로 통합 평가하는 벤치마크 환경 명세이며, 의존하는 `13-agentbench-integration` 같은 외부 substrate가 선행되어야만 완전한 구현이 가능** (CRITERIA 예시에서도 16-04-6을 D로 명시).
- 선행 의존성: `13-agentbench-integration` (외부 cat13 substrate), `16-01-0` (skill feasible).
- 구현 참고: `{name, version, inputs: [task_pool_sampler, harness_spec], outputs: [horizon_curve, sustained_success_rate, jagged_profile], domains: ['swe','ml','security','ui','api'], horizon_levels: ['1h','4h','8h'], substrates: ['metr_hcast','agentbench','theagentcompany','osworld','toolbench']}` — 외부 substrate reuse 명세로서 평가 환경/벤치마크 데이터셋 의존.

## cat16 전체 요약 (참조)

총 5개 프로젝트:
- A. skill-development-feasible: 2개
- B. harness-development-feasible: 1개
- C. both: 1개
- **D. neither: 1개 (← 16-04-6)**

요약 표:

| ID | 이름 | tier | artifact_type | 분류 | 사유 한 줄 |
|---|---|---|---|---|---|
| 16-01-0 | Multi-modal success criteria oracle | A | skill | A | 5채널 typed success schema + oracle 컴포저는 단일 책임 표준 I/O skill로 plug-in 가능 |
| 16-02-2 | Cross-domain accuracy benchmark | A | skill | A | 8×5×3 매트릭스 + paired t-test는 pluggable skill feasibility (16-01-0 의존) |
| 16-03-4 | Pareto frontier oracle | S | harness | C | frontier computation은 skill, cost/latency capture는 harness hook 필요 |
| **16-04-6** | **Long-horizon cross-domain benchmark** | **S** | **standard** | **D** | **외부 substrate(METR/AgentBench/OSWorld/ToolBench) 통합 벤치마크 환경 명세** |
| 16-05-8 | Cross-harness real-user evaluation oracle | A | protocol | B | 인과 RCT + IPW + 10K 세션 multi-harness hook은 harness extension으로만 의미 |

## 평가 근거 핵심

16-04-6은 **CRITERIA.md §2.D** 판정 기준의 다음 항에 부합한다:
- §3. 본질이 벤치마크 데이터셋/평가 환경 (예: "LongMemEval V2")
- §6. 다른 프로젝트에 완전히 종속되어 그것이 선행되어야만 구현 가능 (depends_on이 미구현)

따라서 skill 또는 harness 어느 형태로도 단독 구현이 비현실적이며, 외부 substrate 통합 명세의 형태로만 가치가 있다.
