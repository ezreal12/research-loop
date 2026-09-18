# _concepts_descriptions/cat01.json — entry for `01-04-16`

Source: `research/trend-research/_concepts_descriptions/cat01.json`
fetched: 2026-09-09 (this turn)

## Project header

```json
{
  "rank": 1,
  "cat": "01", "topic_n": 4, "idea_idx": 16, "tier": "S", "total": 94,
  "name": "Corrupt-Success 정량 분류기 + Inspect AI Scorer 통합",
  "one_liner": "거짓 성공을 절차 위반까지 자동 분리"
}
```

## one_liner

> 거짓 성공을 절차 위반까지 자동 분리

## key_concepts

- **Corrupt-Success (거짓 성공)** — 에이전트가 '작업 완료'라고 보고했지만 실제로는 절차·정책·상호작용 규칙을 어기며 끝난 경우. 시험지에 답은 적었지만 부정행위로 작성한 답안지와 같습니다. 평가자 입장에서는 점수만으로는 진짜 성공과 거짓 성공을 구분할 수 없습니다.

- **PAE 4축 평가** — Procedure-Aware Evaluation. 하나의 작업을 4가지 축(Utility 실용성, Efficiency 효율성, Interaction Quality 상호작용 품질, Procedural Integrity 절차 정합성)으로 점수 매기는 프레임. 한 축만 보는 기존 평가와 달리 절차 위반을 별도 축으로 격상합니다.

- **Inspect AI Scorer** — 영국 AISI가 만든 평가 프레임워크(Inspect AI)에서 작업 결과에 점수를 매기는 모듈. 개발자는 scorer만 작성하면 표준화된 채점 파이프라인을 그대로 쓸 수 있어, 새 평가 도구를 만들지 않아도 됩니다.

- **Trajectory (실행 궤적)** — 에이전트가 작업을 수행하며 거친 단계들의 기록. 어떤 도구를 어떤 순서로 호출했고 어떤 출력을 냈는지의 전체 로그. 절차 정합성은 이 궤적 전체를 보아야만 판단할 수 있습니다.

## how_it_works

1단계: 에이전트가 작업을 끝내면 그 작업의 trajectory(실행 궤적)가 Inspect AI의 표준 입력 형식으로 분류기에 들어갑니다.
2단계: 분류기는 trajectory를 PAE의 4축(Utility, Efficiency, Interaction Quality, Procedural Integrity) 각각에 대해 0~1 점수를 매깁니다.
3단계: 각 축의 점수가 미리 정의된 임계 패턴(예: Procedural Integrity가 낮고 다른 축은 높은 경우)과 비교되어 '진짜 성공' 또는 '거짓 성공'으로 라벨링됩니다.
4단계: 라벨링 결과가 Inspect AI의 scorer 출력으로 반환되어 기존 평가 파이프라인에 그대로 흘러갑니다.
5단계: Pass^N(4축 모두 통과) 같은 다축 게이트 점수가 계산되어 단일 점수만 보던 기존 순위가 어떻게 뒤집히는지 보여줍니다.
6단계: 분석가는 모델별 실패 시그니처(예: Kimi-K2-Thinking는 정책 위반 78%)를 추출해 모델 선택 정책에 반영합니다. 전체 과정은 학생 답안을 4개 채점관(내용/시간/태도/규칙)이 동시에 채점하는 구조와 같습니다.

## principle

PAE 연구진이 보인 핵심 통찰은 '단일 점수는 거짓 성공을 가린다'는 점입니다. tau-bench에서 보고된 성공의 27~78%가 절차 위반을 동반한다는 사실이 이를 실증했습니다. 이는 측정 이론(metric theory)에서 '신뢰도(reliability)와 타당도(validity)의 분리' 원칙과 같습니다. 같은 점수를 내도 어떤 과정을 거쳤는가가 다르면 그 점수의 의미가 완전히 달라집니다. 본 프로젝트는 이 4축 분해를 정량 분류기라는 실행 가능한 형태로 옮기고, Inspect AI라는 표준 eval 인프라의 scorer 슬롯에 끼워 넣어 기존 벤치마크들이 자기 점수의 의미를 스스로 검증할 수 있게 합니다.

## terminology

- **Pass^N 게이트** — N개 축을 모두 통과해야만 성공으로 인정하는 다중 필터. 단일 pass rate가 N배로 곤란해져 모델 간 순위가 크게 뒤집힘.
- **Trajectory-level 평가** — 최종 답이 아니라 에이전트의 전체 실행 궤적 단위로 평가하는 방식. 결과만 보는 평가가 놓치는 절차 위반을 잡음.
- **Model-specific failure signature** — 모델마다 다른 실패 패턴. 예: Kimi-K2-Thinking는 정책 위반 집중, Mistral-Large-3는 충실도 실패 집중. 평가 정책이 모델별로 달라져야 하는 근거.

## tech_keywords

`PAE 4-axis classifier`, `Inspect AI scorer wrapper`, `corrupt-success detection`, `trajectory-level labeling`, `Pass^N multi-dimensional gating`

## related_projects

> cat09의 NearMiss-Audit과 결합하면 절차 위반과 안전 위반을 한 번에 잡는 통합 scorer가 되고, cat14의 실행 가능한 postmortem에 이 분류기를 후처리 단계로 꽂으면 사고 사례에서 자동으로 거짓 성공 패턴을 추출할 수 있음.
