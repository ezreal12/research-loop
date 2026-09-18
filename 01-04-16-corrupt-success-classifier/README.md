> **원본 출처**: 이 디렉터리는 다음 경로에서 2026-09-10에 사본 복사됨 (수정 없음)
> `C:\Users\SiuSiu\Desktop\work\harness-core-research\projects\cool\01-04-16-corrupt-success-classifier\`
>
> 원본은 `harness-core-research` GitHub repo의 main 브랜치에 푸쉬된 상태 (commit `2360138`).

# 01-04-16 — 조용한 실패 점수기 / Corrupt-Success Classifier
## 메타데이터

| 필드 | 값 |
|---|---|
| Project ID | `01-04-16` |
| Korean name | 조용한 실패 점수기 |
| English name | Corrupt-Success Classifier |
| Tier | **S** |
| Total "cool" score | 9 (A-axis 4 + B-axis 5) |
| Category | cat01 — 의도 / Goal / Intent |
| Artifact type | skill |
| Skill portability | 4 (per_project) / 5 (cat01_meta) — see open question |
| Hub integration effort | 4 (per_project) / 5 (cat01_meta) — see open question |
| depends_on | `[]` (per_project, manifest_v1) / `["01-2-5"]` (cat01_meta) — see open question |
| enables | `01-4-15` (Open-Ended Completion Grading) |
| Rank in cat01 | **1** (highest priority) |

## Elevator pitch

> PAE 4축 분류기로 corrupt-success 정량 점수를 산출하고 Inspect AI scorer 슬롯에 끼워 넣음 — 보고된 성공의 27~78%가 절차 위반을 동반하는 '거짓 성공'이라는 사실을 자동 분리한다.

한 줄 요약: **"학생 답안의 점수만 보지 말고 부정행위 여부도 같이 본다"**.

## 왜 이 프로젝트가 멋진가

### A-axis (LLM fundamentals) — score 4

- **PAE(Procedure-Aware Evaluation) 4축 분해**는 측정 이론(metric theory)에서 '신뢰도 vs 타당도' 분리를 LLM 평가에 처음 정량 적용한 사례. 단일 점수가 가리던 절차 위반을 별도 축(Procedural Integrity)으로 격상시켜 모델 간 순위를 어떻게든 뒤집는다는 통찰.
- **Inspect AI scorer 슬롯**이라는 2026년 표준 eval 인프라와의 인터페이스를 고정해, "새 평가 도구"가 아니라 "기존 벤치마크가 자기 점수의 의미를 스스로 검증할 수 있게 해주는 plug-in"으로 포지셔닝. 평가 도구의 도구가 아니라 평가 도구의 부속품이라는 분업.
- **Trajectory-level labeling**은 결과가 아니라 실행 궤적 전체에 점수를 매기는 방식으로, 결과만 보는 기존 평가가 놓치는 절차 위반을 잡는다.

### B-axis (2026 unsolved) — score 5

- tau-bench / 다른 eval 결과의 **27~78%가 거짓 성공**이라는 실측치는 2026년에도 공개된 정량 분류기가 없었다. PAE(arXiv:2603.03116)와 Trace Integrity(arXiv:2608.26036)가 개념만 제시했고, 정량 분류기를 공개한 OSS는 없음.
- 모델별 **failure signature** (예: Kimi-K2-Thinking 78% 정책 위반, Mistral-Large-3 충실도 실패 집중)는 "어떤 모델이 어떤 작업에 어울리는가"의 정량적 근거를 제공한다 — 모델 선택 정책의 데이터 기반 결정.
- **Pass^N 다축 게이트**로 단일 pass rate가 N배로 곤란해지는 효과는 "어떤 모델이 진짜 top인가"의 순위를 데이터 기반으로 재배열한다. 이 순위 재배열은 2026년 현재로선 메타 분석 없이는 불가능.

### 카테고리 내 위치

cat01 (의도/Goal/Intent) 8개 프로젝트 중 **rank 1**. 같은 카테고리 내 인접 작품:
- `01-2-5` indeterminacy gate — procedural integrity 축 거짓 성공 사례 식별 (cat01_meta에서 depends_on으로 표시됨)
- `01-4-15` open-ended rubric grader — 이 분류기를 procedural integrity 축 보강용으로 consume (enables 관계)

## 평가 카테고리

CRITERIA.md §2의 4분류 중 어디에 해당하는가:

| 분류 | 정의 | 본 프로젝트 |
|---|---|---|
| **A. skill-development-feasible** | 순수하게 skill 단위로 만들어 외부 하네스에 plug-in 가능한 상태로 구현 가능 | **여기** ✅ |
| B. harness-development-feasible | 새 하네스(또는 확장 모듈) 단위로 만들어야 의미가 있음 | — |
| C. both | 작은 skill로 시작해서 큰 harness로 확장 가능 | — |
| D. neither | 어떤 형태로도 소프트웨어 구현이 비현실적 | — |

cat01 카테고리 8개 중 A 분류 비율: **5개** (이 프로젝트 포함). 본 프로젝트가 A인 이유 (CRITERIA.md §2.A 5개 기준 모두 충족):

1. **단일 책임** — trajectory → 4축 점수 + corrupt-success 라벨, 명확한 한 가지 기능.
2. **표준 입출력** — JSON 기반 trajectory 입력 / 4축 점수 + 라벨 출력. 추가 side effect 없음.
3. **다른 하네스 코드를 건드리지 않음** — Inspect AI scorer 슬롯에 plug-in, 호출형 API.
4. **의존하는 다른 프로젝트가 없음** — per_project 기준 `depends_on: []`.
5. **100~1,000 LOC 규모** — 4축 분류 모델 + Inspect AI adapter로 추정.

> **per_project / cat01_meta 파일 간 depends_on 불일치**는 "열린 질문" 섹션 (HANDOFF.md) 에 명시.

## 파생 확장

- **`extension-coding-agents.md`** — 본 분류기를 코딩 에이전트 하네스(Claude Code / OpenCode)의 hook·plugin 슬롯에 이식하는 파생 스코프. 원 프로젝트의 done criteria에는 포함되지 않으며, "그대로 못 쓰는 이유 3가지"(어댑터 부재 / 도메인 rubric 부재 / 사후 감사 전용)의 해결책을 확정한다: hook이 어댑터를 소거하고, 결정적 검출기 + dogfooding이 라벨 비용을 축소하고, 2단(Tier) 아키텍처가 실시간 개입을 확보한다.
- **`spec-coding-agents-v0.md`** — 위 확장의 **구현 계약서** (hook/plugin 전용, skill 미사용 확정). IR 스키마 / Claude Code transcript 실측 매핑 / 검출기 D0~D7 / 점수 공식 / hook stdin·stdout 계약 / Tier 2 judge 실행 모델 / 테스트 fixture / 구현 순서(MVP 4~6일) / 착수 전 실증 체크리스트 P1~P4.

## 관련 문서 위치

이 디렉터리에 복사된 발췌 (`research/` 서브폴더):

| 파일 | 출처 | 내용 |
|---|---|---|
| `research/manifest-entry.md` | `manifest_v1.json` | `01-04-16` JSON 발췌 |
| `research/per-project-assessment.md` | `per_project/cat01_projects.json` | per_project 파일의 rank 1 항목 |
| `research/cat-meta-snippet.md` | `per_category/cat01_meta.json` | 카테고리 메타 + rank 1 + 의존성 다이어그램 |
| `research/cat-feasibility-verdict.md` | `cat/cat01-development-feasibility.md` | `### 01-04-16` 섹션 + 카테고리 요약 표 |
| `research/concept-description.md` | `_concepts_descriptions/cat01.json` | 핵심 개념 + how_it_works |
| `research/project-description.md` | `_projects_descriptions/cat01.json` | what_is_this / what_to_build / why_it_matters |

원본 위치:

```
research/trend-research/_skill_assessment/manifest_v1.json
research/trend-research/_skill_assessment/per_category/cat01_meta.json
research/trend-research/_skill_assessment/per_project/cat01_projects.json
research/trend-research/_development_assessment/cat/cat01-development-feasibility.md
research/trend-research/_concepts_descriptions/cat01.json
research/trend-research/_projects_descriptions/cat01.json
```

> **선택 사항으로 언급된 3개 파일은 `01-04-16`을 포함하지 않음** (`research/2026-08-23-adversarial-go-review.md`, `research/go-no-go-decision-v2.md`, `research/2026-08-23-last-briefing.md`). 따라서 본 프로젝트 디렉터리에서는 인용하지 않음.
