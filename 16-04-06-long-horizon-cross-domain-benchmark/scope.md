# scope.md — 16-04-6

## 이 프로젝트가 다루는 범위

### In-scope (다루는 것)

1. **5도메인 통합 작업 풀 어댑터**
   - SWE (소프트웨어 공학) — METR Time Horizons, SWE-bench 등
   - ML (기계학습) — METR Time Horizons, AgentBench ML 태스크
   - 보안 — METR Time Horizons (vulnerability patching, exploit chain)
   - UI (데스크톱/웹 인터페이스) — OSWorld, TheAgentCompany
   - API (외부 서비스 호출) — ToolBench, AgentBench API 환경

2. **3 horizon 단계**
   - 1h (1시간)
   - 4h (4시간)
   - 8h (8시간)
   - 위 단계별 sustained success rate, pass-rate-over-horizon curve

3. **5개 substrate 통합 glue**
   - METR HCAST — horizon 측정 표준, 3도메인 (SWE/ML/보안)
   - AgentBench — 8개 환경, ICLR 2024
   - TheAgentCompany — UI/API/파일/텍스트 4채널 통합
   - OSWorld — 데스크톱 UI
   - ToolBench — API 호출

4. **출력 3종**
   - `horizon_curve` — 작업 시간 vs 통과율 곡선
   - `sustained_success_rate` — horizon 단계별 지속 성공률
   - `jagged_profile` — 도메인별 들쭉날쭉한 능력 프로파일

5. **카테고리 내 통합 인터페이스**
   - cat16 `EvalFrontierMatrix` 인터페이스에서 `horizon_curve` 출력 슬롯 담당
   - `16-05-8` (Cross-harness real-user Elo)에 horizon 데이터 하위 메트릭 제공

### Out-of-scope (다루지 않는 것)

1. **새 벤치마크 데이터셋 자체** — 본 프로젝트는 외부 substrate의 작업 풀을 재사용. 자체 작업 작성 X
2. **모델 능력 본질의 측정** — LLM 가중치·fine-tuning·RLHF 자체 평가 X
3. **judge 모델의 정확성 평가** — judge 편향은 cat15 (Grader bias monitor) 영역, 본 프로젝트는 judge 입력 받기만 함
4. **단시간(short-horizon) 평가 최적화** — 1h 미만 작업은 별도 카테고리 (cat16-2-2 Cross-domain accuracy 등)
5. **하네스 자체의 품질 평가** — harness 비교는 cat16-5-8 영역
6. **도메인 정의/확장** — SWE/ML/보안/UI/API 5개로 고정. 추가 도메인은 별도 프로젝트
7. **prod 환경 배포 자동화** — 평가 환경 orchestration이지 production-grade CI/CD X
8. **사용자 행동 평가** — 인간 선호 Elo는 cat16-5-8에서 별도 처리

## 평가 기준

본 프로젝트가 "잘 작동한다"고 판단하는 기준:

### 기능적 (Functional)

1. **substrate 통합 완성도**: 5개 substrate(METR HCAST/AgentBench/TheAgentCompany/OSWorld/ToolBench) 모두에서 horizon 곡선 추출 가능
2. **3 horizon 모두 출력**: 1h/4h/8h 각각의 pass-rate가 정의되고 시각화됨
3. **5도메인 매트릭스 노출**: SWE/ML/보안/UI/API 각각의 점수가 분리되어 jagged profile로 노출됨
4. **카테고리 인터페이스 호환**: cat16의 `EvalFrontierMatrix` 출력 스키마와 일치

### 통계적 (Statistical)

5. **신뢰구간 명시**: 각 horizon 곡선에 paired bootstrap CI 부착
6. **다중 모델 비교**: 동일 substrate에서 최소 3개 모델 비교 가능
7. **시간 비용 정량화**: horizon 단계당 wall-clock 시간과 토큰 비용 측정

### 운영적 (Operational)

8. **재현 가능성**: 동일 task pool + 동일 harness_spec → 동일 horizon curve (seed 통제)
9. **부분 substrate만으로도 실행 가능**: 5개 중 일부만 있어도 동작 (graceful degradation)
10. **결정론적 실패 보고**: 작업 실패 시 reason 카테고리 출력 (timeout, budget exceeded, hallucinated tool call, etc.)

### 통합성 (Integration)

11. **cat16-1-0과 호환**: Multi-modal success schema 채택 시 점수 매트릭스 보존
12. **cat16-3-4와 호환**: Pareto frontier oracle로부터 cost/latency 입력 수신
13. **cat16-5-8에 공급**: horizon 데이터를 Cross-harness Elo 하위 메트릭으로 export

## 리스크

### 1. 비용 리스크 (가장 critical)

**문제**: 8시간 작업 × 5도메인 × N모델 = N=3 모델만 해도 `3 × 5 × 1h` + `3 × 5 × 4h` + `3 × 5 × 8h` = **195 모델-시간**. 토큰 비용으로 환산 시 수백만~수천만 토큰 per pilot.

**완화**:
- 1h/4h/8h에서 N=1 모델로 pilot → 비용 최소화 후 확장
- horizon 단계 subsampling (예: 8h의 경우 100개 작업 중 30개만 pilot)
- METR의 horizon curve fitting 모델 활용 (전체 분포를 일부로 추정)

### 2. 시간 리스크

**문제**: 8시간 작업 1개 = 8시간 wall-clock. 5도메인 × 30작업 × 8h = 1,200시간 = **50일 wall-clock per 모델**. 모델 3개면 150일.

**완화**:
- parallel harness 실행 (각 모델을 별도 인스턴스에서)
- early stopping (1h에서 0% 통과율이면 4h/8h skip)
- pilot 1 모델로 feasibility 검증 후에만 scale-up

### 3. 재현성 리스크

**문제**: LLM API가 시간에 따라 변동 (model update, A/B test). 동일 작업 8h에 대해 어제의 결과와 오늘의 결과가 다를 수 있음.

**완화**:
- snapshot pinning (model version hash 기록)
- trace envelope에 model_id + prompt_hash + temperature 명시
- 재현 가능성을 `hash(horizon_curve) == hash(recomputed_horizon_curve)`로 self-test

### 4. Substrate 부패 리스크

**문제**: HELM(2026-06 유지보수), BIG-bench(2026-04 archive) 사례처럼 METR/AgentBench/OSWorld가 archive될 위험. 2026-09 시점 OSS substrate 부패는 cat16 common_patterns에서 명시적으로 언급됨.

**완화**:
- substrate 우선순위: METR HCAST > AgentBench > TheAgentCompany > OSWorld > ToolBench (안정성 순)
- substrate별 health check (last commit date, issue response time)
- substrate 교체 시 새 작업 풀로 horizon curve를 recalibrate하는 도구 문서화

### 5. Contamination 리스크

**문제**: OSS public benchmark 작업이 이미 LLM 학습 데이터에 노출되어 있어 "진짜 능력"이 아닌 "기억"을 측정할 위험.

**완화**:
- 2026년 이후 출시된 신선한 substrate 우선 (TheAgentCompany, METR HCAST 최신)
- held-out 작업 풀 별도 운영 (cat16-2-2의 held-out 패턴 참고)
- contamination detector (작업의 n-gram overlap with model training corpus) 별도 모듈

### 6. 의존성 미구현 리스크

**문제**: depends_on인 `16-01-0`, `16-03-4`, `13-agentbench-integration` 셋 다 미구현. 어느 하나라도 구현 지연되면 본 프로젝트 진행 불가.

**완화**:
- `16-01-0` (A, skill feasible): 직접 우선 구현 가능 — 단일 책임 oracle
- `16-03-4` (C, both): skill 부분만 우선 구현 가능
- `13-agentbench-integration`: cat13과 협업 — cat13 자체가 어떤 상태인지 별도 점검 필요

### 7. 분류 일관성 리스크

**문제**: D(neither) 판정이 cat16의 다른 비슷한 본질 프로젝트(16-02-2=A, 16-03-4=C)와 일관성이 약함. CRITERIA 재검토 시 본 프로젝트가 C(both)로 재분류될 가능성.

**완화**:
- 현재는 D로 작업. 재분류 시 skill wrapper(horizon curve 시각화) 부분은 즉시 활성화 가능
- 어차피 depends_on 3개 미구현이므로 개발 가능성 자체는 변하지 않음

### 8. 평가 신뢰성 리스크

**문제**: 8시간 작업에서 1회 실패 vs 1회 성공 — 표본 1개로는 의미 있는 비교 불가. 통계 검정이 어렵다.

**완화**:
- horizon 단계별 최소 N=30 작업
- paired bootstrap CI 명시 (per-sample CI vs per-horizon-point CI 구분)
- Bayesian shrinkage로 sparse data 보완
- "jagged capability"는 단일 horizon 내 비교로 한정 (cross-horizon 비교 X)
