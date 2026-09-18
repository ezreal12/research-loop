# 16-04-6 — _concepts_descriptions/cat16.json 발췌

출처: `research/trend-research/_concepts_descriptions/cat16.json` (lines 23-39, fetch 2026-09-09)

> ID-불일치 노트: 동일 항목이 `_concepts_descriptions`에는 `cat: 16, topic_n: 4, idea_idx: 6` (rank 2)로 표기됨. 본 디렉토리 표준 ID는 `16-04-6`.

```json
{
  "rank": 2, "cat": "16", "topic_n": 4, "idea_idx": 6, "tier": "S", "total": 85,
  "name": "Long-horizon cross-domain benchmark",
  "one_liner": "여러 분야 장시간 작업 통합 시험",
  "key_concepts": [
    {"term": "long-horizon", "ko_explanation": "긴 시간 범위. 사람이 1시간에서 여러 시간 동안 해야 하는 작업. 짧은 달리기만으로는 체력을 가늠할 수 없듯이, 짧은 작업 점수만으로는 에이전트 실사용 능력을 알 수 없다."},
    {"term": "cross-domain", "ko_explanation": "여러 분야를 가로지르는 것. 코딩, 머신러닝, 보안, 화면 조작, API 호출을 한 시험에 묶는다는 뜻이다."}
  ],
  "how_it_works": "1단계: 기존 시험(SWE-bench, METR HCAST, AgentBench, OSWorld, ToolBench)에서 1·4·8시간짜리 작업을 골라 작업 풀을 만든다. 2단계: 에이전트에게 작업을 주고 성공률이 작업 길이에 따라 어떻게 떨어지는지 곡선으로 그린다. 3단계: SWE·ML·보안·UI·API 다섯 분야 점수를 한 장표에 모아 약점을 드러낸다.",
  "principle": "METR가 발견한 7개월마다 두 배로 늘어나는 작업 시간 패턴에서 출발한다. 짧은 시험은 에이전트들이 비슷해 보이지만 작업이 길어질수록 진짜 능력 차이가 벌어진다. 시간과 분야 두 축을 동시에 보는 것이 실제 사용 가치를 가장 정직하게 보여준다.",
  "terminology": [
    {"term": "sustained success rate", "ko_explanation": "지속 성공률. 시간이 길어져도 작업이 끝까지 완수되는 비율."},
    {"term": "jagged capability", "ko_explanation": "들쭉날쭉한 능력. 분야마다 성능이 달라 평균을 낼 수 없는 특성."}
  ],
  "tech_keywords": ["long-horizon evaluation", "METR HCAST", "AgentBench", "TheAgentCompany", "horizon-normalized pass rate"],
  "related_projects": "cat13의 AgentBench integration과 작업 풀을 공유하지만 시간 지평을 추가 차원으로 더한다. cat16의 Multi-modal success criteria oracle와 함께 읽으면 단시간·다채널과 장시간·다분야 점수를 함께 볼 수 있다."
}
```

## 핵심 용어 정리

| 용어 | 뜻 |
|---|---|
| **long-horizon** | 사람이 1~수 시간 동안 해야 하는 작업. 단거리 달리기 점수만으로 체력을 가늠할 수 없듯, 짧은 작업 점수만으로 에이전트 실사용 능력을 알 수 없음 |
| **cross-domain** | SWE·ML·보안·UI·API 같은 서로 다른 분야를 한 시험에 묶는 것 |
| **sustained success rate** | 작업 시간이 길어져도 끝까지 완수되는 비율 |
| **jagged capability** | 분야마다 성능이 달라 평균으로 환원되지 않는 특성 |
| **horizon-normalized pass rate** | horizon(작업 길이) 축으로 정규화한 통과율 |
