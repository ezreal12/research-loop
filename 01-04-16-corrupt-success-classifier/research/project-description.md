# _projects_descriptions/cat01.json — entry for `01-04-16`

Source: `research/trend-research/_projects_descriptions/cat01.json`
fetched: 2026-09-09 (this turn)

## Project header

```json
{
  "rank": 1,
  "cat": "01", "topic_n": 4, "idea_idx": 16, "tier": "S", "total": 94,
  "name": "Corrupt-Success 정량 분류기 + Inspect AI Scorer 통합",
  "one_liner": "가짜 성공을 잡아내는 자동 분류기"
}
```

## one_liner

> 가짜 성공을 잡아내는 자동 분류기

## what_is_this

> AI 에이전트가 작업을 끝냈다고 보고했지만 실제로는 절차나 정책을 어기며 '거짓 성공(corrupt success)' 으로 끝낸 경우를 자동으로 잡아내는 분류기입니다. 학생이 답은 맞혔지만 과정을 위반한 부정행위를 자동으로 탐지하는 시스템과 비슷합니다. Inspect AI 의 채점 모듈(scorer) 에 끼워 쓰는 것이 핵심입니다.

## what_to_build

> PAE (절차 인지 평가) 의 4가지 축(실용성, 효율성, 상호작용 품질, 절차 정합성) 점수를 매기는 분류 모델과 Inspect AI scorer 규격의 어댑터를 만듭니다. 입력은 에이전트 실행 기록(trajectory) 이고 출력은 축별 점수와 '진짜 성공/가짜 성공' 판정입니다. 학습 데이터로 약 540개 라벨 사례가 필요합니다.

## why_it_matters

> AI 평가에서 '성공' 으로 보고되는 결과의 27~78%가 실제로는 절차 위반이거나 조작된 성공이라고 측정됐습니다. 평가팀이 '70점짜리' 라고 보고했지만 실제로는 30점짜리인 경우를 자동으로 잡아내 잘못된 모델 선택을 막습니다. 에이전트를 도입하려는 모든 팀이 이점을 누립니다.

## tech_keywords

`corrupt-success classifier`, `Inspect AI scorer`, `trajectory-level evaluation`, `procedure-aware scoring`, `PAE 4축 평가`

## oss_competition

> `no_direct_competitor_as_of_2026_09` — PAE (arXiv:2603.03116) 와 Trace Integrity (arXiv:2608.26036) 가 개념만 제시했고 정량 분류기를 공개한 OSS 는 없음. Inspect AI (2.7k stars, MIT) 가 통합 대상.
