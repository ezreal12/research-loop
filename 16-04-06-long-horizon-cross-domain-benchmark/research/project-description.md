# 16-04-6 — _projects_descriptions/cat16.json 발췌

출처: `research/trend-research/_projects_descriptions/cat16.json` (lines 21-35, fetch 2026-09-09)

> ID-불일치 노트: 동일 항목이 `_projects_descriptions`에는 `cat: 16, topic_n: 4, idea_idx: 6` (rank 2)로 표기됨. 본 디렉토리 표준 ID는 `16-04-6`.

```json
{
  "rank": 2,
  "cat": "16",
  "topic_n": 4,
  "idea_idx": 6,
  "tier": "S",
  "total": 85,
  "name": "Long-horizon cross-domain benchmark",
  "one_liner": "SWE·ML·보안·UI·API 장시간 작업 통합 벤치마크",
  "what_is_this": "Long-horizon cross-domain benchmark는 LLM 에이전트가 1시간 이상 걸리는 복합 작업을 여러 분야에서 동시에 측정하는 표준 시험이다. 'Long-horizon'은 사람이 1시간에서 여러 시간 동안 해야 하는 긴 작업을 의미한다. 마라톤처럼 단거리 달리기 기록만으로는 실력을 판단할 수 없듯이, 에이전트도 짧은 작업 점수만으로는 실사용 능력을 알 수 없다. 현재 OSS는 SWE(소프트웨어 공학)나 UI 따로 단일 분야만 측정한다.",
  "what_to_build": "입력은 METR Time Horizons(소프트웨어·ML·보안), AgentBench(8개 환경), OSWorld(데스크톱 UI), ToolBench(API) 등 기존 작업 모음에서 1시간·4시간·8시간 단위로 추출한 작업이다. 출력은 에이전트별 horizon 곡선과 도메인별 성공률이다. 구성요소는 ① 작업 풀 통합 어댑터, ② horizon 단계별 샘플러, ③ pass-rate-over-horizon 시각화다.",
  "why_it_matters": "현재 LMArena·SWE-bench의 점수는 5분 이내 짧은 작업만 측정한다. 하지만 실제 고객 지원 에이전트는 여러 시간 동안 데이터 조회·API 호출·문서 작성을 반복한다. TheAgentCompany에서 최고의 에이전트도 30% 작업만 성공한다는 사실이 이런 long-horizon 평가의 필요성을 보여준다. 통합 벤치마크가 있어야 '4시간 작업에서도 안정적인 에이전트'를 골라낼 수 있다.",
  "tech_keywords": ["long-horizon evaluation", "METR HCAST", "AgentBench", "TheAgentCompany", "horizon-normalized pass rate"],
  "oss_competition": "METR Time Horizons(3개 도메인·horizon 측정 표준), AgentBench(8개 환경·ICLR 2024)가 가장 가깝다. SWE·ML·보안·UI·API 5영역을 한 harness로 묶는 OSS는 2026년 9월 기준 없음."
}
```

## 비어있는 슬롯 분석 (2026-09 기준)

> "SWE·ML·보안·UI·API 5영역을 한 harness로 묶는 OSS는 2026년 9월 기준 없음."

이것이 본 프로젝트의 가장 큰 동기. 기존 OSS는 다음 중 하나만 한다:
- METR HCAST: horizon 측정만, 도메인 3개(SWE/ML/보안)
- AgentBench: 다중 환경(8개)이지만 시간 축 부재, ICLR 2024
- OSWorld: 데스크톱 UI만
- ToolBench: API만

→ 5영역 통합 + horizon 곡선을 함께 제공하는 harness가 비어 있다.
