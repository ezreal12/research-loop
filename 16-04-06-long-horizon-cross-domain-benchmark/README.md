> **원본 출처**: 이 디렉터리는 다음 경로에서 2026-09-10에 사본 복사됨 (수정 없음)
> `C:\Users\SiuSiu\Desktop\work\harness-core-research\projects\cool\16-04-06-long-horizon-cross-domain-benchmark\`
>
> 원본은 `harness-core-research` GitHub repo의 main 브랜치에 푸쉬된 상태 (commit `2360138`).

# 16-04-6 — Long-horizon cross-domain benchmark
## 기본 정보

| 항목 | 값 |
|---|---|
| **Project ID** | `16-04-6` |
| **Korean name** | 장기 작업 cross-domain 벤치마크 |
| **English name** | Long-horizon cross-domain benchmark |
| **Tier** | S |
| **A-axis (LLM fundamentals) score** | 4 |
| **B-axis (2026 unsolved) score** | 5 |
| **Total "cool" score** | 9 |
| **Category** | cat16 평가/Evaluation |
| **artifact_type** | standard (manifest_v1: skill — source 파일 간 불일치, see HANDOFF) |
| **tier** | S |

## Elevator pitch

> METR HCAST · AgentBench · TheAgentCompany · OSWorld · ToolBench에서 1h/4h/8h 작업을 추출해 SWE·ML·보안·UI·API 5개 도메인 horizon 곡선과 sustained success rate를 한 장표에 그리는 통합 벤치마크 오케스트레이터. "5분짜리 점수"로는 가늠할 수 없는 실제 업무 능력을 정직하게 드러낸다.

## 왜 이 프로젝트가 멋진가

### A축 (LLM fundamentals, score 4)

장기 작업 통합 평가는 LLM 본질적 능력 평가의 **시간 축**을 다룬다. A축 근거:

- **METR의 시간 지평 법칙**: 작업 시간이 7개월마다 두 배로 늘어나는 패턴. 이 자체가 LLM 능력 곡선의 한 축.
- **sustained success rate** = 시간이 길어져도 끝까지 완수하는 비율. 이는 CoT·ToT·self-consistency 같은 추론 패턴이 long context에서도 유지되는지를 측정하는 근본 지표.
- **jagged capability** = 분야마다 성능이 들쭉날쭉. LLM의 도메인 편향은 in-context learning·instruction tuning·RLHF가 도메인별로 비대칭이라는 사실의 직접 증거. 5개 도메인 매트릭스는 모델 본질의 구조적 한계를 정량화한다.

→ A축 4점은 "LLM의 도메인별 비대칭성과 시간 축 능력 곡선"이라는 fundamentals를 정량 측정하는 핵심 도구이기 때문.

### B축 (2026 unsolved, score 5)

2026년 9월 기준 OSS에는 **5영역(SWE·ML·보안·UI·API)을 한 harness로 묶고 시간 지평까지 함께 측정하는 시스템이 존재하지 않는다**. B축 근거:

- METR HCAST = horizon 측정만, 도메인 3개 (SWE/ML/보안)
- AgentBench = 8개 환경, 시간 축 부재
- OSWorld = 데스크톱 UI만
- ToolBench = API만

→ **비어있는 슬롯을 정확히 채우는** 통합 벤치마크. 1h/4h/8h horizon 곡선과 5도메인 매트릭스를 함께 보면 vendor가 잘하는 차원만 골라 점수를 부풀리는 관행을 깨뜨린다 (cat16 archetype 핵심). B축 5점은 이 빈틈이 2026년 평가 환경의 가장 큰 unsolved gap이라는 사실에서 직접 도출.

### 두 축의 합산이 의미하는 것

A축 4 × B축 5 = cool 9점은 "fundamentals를 측정하는 도구" + "아직 누구도 풀지 못한 빈 자리"의 조합. 본 프로젝트는 LLM이 본질적으로 어디가 약하고 시간이 길어질수록 얼마나 빠르게 무너지는지를 정직하게 측정하는 **유일한 통합 평가 환경**이 될 잠재력을 가진다.

## 관련 문서 위치

본 디렉토리에서 참조/복사한 원본 출처:

1. `research/manifest-entry.md` ← `_skill_assessment/manifest_v1.json` lines 2371-2393
2. `research/per-project-assessment.md` ← `_skill_assessment/per_project/cat16_projects.json` lines 17-28
3. `research/cat-meta-snippet.md` ← `_skill_assessment/per_category/cat16_meta.json`
4. `research/cat-feasibility-verdict.md` ← `_development_assessment/cat/cat16-development-feasibility.md` lines 51-69
5. `research/concept-description.md` ← `_concepts_descriptions/cat16.json` lines 23-39
6. `research/project-description.md` ← `_projects_descriptions/cat16.json` lines 21-35
7. `_development_assessment/CRITERIA.md` — 4분류 평가 기준 (CRITERIA §2.D.3 예시로 본 프로젝트가 명시됨)
8. `research/2026-08-23-adversarial-go-review.md` — 본 프로젝트 미언급 (skip)
9. `research/go-no-go-decision-v2.md` — 본 프로젝트 미언급 (skip)

## 평가 카테고리

> 평가 카테고리 정의 (CRITERIA §2 + 본 디렉토리 AGENTS.md §"평가 카테고리" 기준):
> - **A. skill-development-feasible**: skill 단위로 plug-in 가능 (40개)
> - **B. harness-development-feasible**: harness 또는 harness extension으로 의미 있음 (17개)
> - **C. both**: skill + harness 조합 모두 자연스러움 (30개)
> - **D. neither**: 어떤 형태로도 단독 구현 비현실적 (27개)

**16-04-6의 분류: D (neither)**.

근거 (`research/cat-feasibility-verdict.md` 참조):
- CRITERIA §2.D.3: "본질이 벤치마크 데이터셋/평가 환경 (예: 'LongMemEval V2')"에 부합
- CRITERIA §2.D.6: "다른 프로젝트에 완전히 종속되어 그것이 선행되어야만 구현 가능 (depends_on이 미구현)"에 부합
- CRITERIA 본문 예시 박스에 `16-04-6 (Long-horizon cross-domain bench)`이 D 사례로 명시됨
- 본질이 외부 substrate(METR HCAST·AgentBench·TheAgentCompany·OSWorld·ToolBench) 통합 명세
- depends_on인 `13-agentbench-integration`이 미구현

→ 단독 skill/harness 구현이 아닌, 외부 평가 환경들의 통합 glue + horizon 곡선 시각화로만 가치가 발생하는 메타-벤치마크.
