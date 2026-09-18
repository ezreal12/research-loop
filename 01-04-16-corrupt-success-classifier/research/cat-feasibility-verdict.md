# cat/cat01-development-feasibility.md — section `### 01-04-16`

Source: `research/trend-research/_development_assessment/cat/cat01-development-feasibility.md`
fetched: 2026-09-09 (this turn)

## Verbatim section

```markdown
### 01-4-16: Corrupt-Success 정량 분류기 + Inspect AI Scorer 통합
- artifact_type: skill
- tier: S
- portability: 4
- hub_effort: 4
- depends_on: []
- **classification: A**
- rationale: trajectory → corrupt_success_score + 4축 axis_scores를 산출해 Inspect AI scorer 슬롯에 plug-in하는 단일 책임 분류기, 표준 JSON I/O, 다른 하네스 코드 미수정 — A 5개 기준 모두 충족 (CRITERIA의 직접 인용은 없으나 9-3-X quality telemetry skill 예시와 같은 형태).
- dependency_note: depends_on=[] (per_project 파일 기준) 이므로 자기 완결적으로 개발 가능.
- implementation_hint: `{name: 'corrupt-success-classifier', inputs: [trajectory], outputs: [corrupt_success_score: float, axis_scores: {utility, efficiency, interaction, integrity}], scorer_class: 'InspectAI4AxisClassifier', training_data: 540}` — 4축 분류 모델 + Inspect AI adapter.
```

## Category-level summary table (verbatim, for context)

```markdown
| ID | 이름 | tier | artifact_type | 분류 | 사유 한 줄 |
|---|---|---|---|---|---|
| 01-1-0 | 의도-행동 provenance 봉투 | A | protocol | C | 프로토콜이지만 verifier는 skill, 본격 도입은 harness hook 필요 |
| 01-1-1 | 장기 세션 의도 드리프트 계측기 | A | skill | A | 단일 책임 drift scorer, 표준 JSON I/O로 외부 호출만 |
| 01-2-5 | 삼치 불확실성 기반 실행 게이트 | A | harness | B | pre_tool_call hook·OOB 라우팅에 harness 개입 필수 |
| 01-2-6 | 사양 커버리지 대 안전 커버리지 격차계 | A | standard | A | spec_doc → coverage/gap 시계열 단일 책임 분석기, JSON I/O |
| 01-3-10 | Cross-Task MSV 벤치마크 | A | standard | D | 5차원 × 4 task family 벤치마크 데이터셋/절차 본질 |
| 01-3-11 | Discover vs Ask 비대칭성 분리 평가 | A | protocol | A | 로그 → 행동 메트릭 점수 함수, single-responsibility scorer |
| 01-4-15 | Open-Ended Completion Grading | S | skill | A | rubric 입력 → 3-5d score + Cohen kappa, Inspect AI scorer plug-in |
| 01-4-16 | Corrupt-Success 정량 분류기 | S | skill | A | trajectory → 4축 corrupt-success 점수, Inspect AI scorer plug-in |
```

## Verdict for `01-04-16`

- **classification: A** (skill-development-feasible)
- self-contained (depends_on = [] per per_project file)
- 5 A-criteria all met per CRITERIA.md §2.A
