# 실험 지시서 (사람만 편집)

## 목표
manifest_template(`schema: local-global projection`, `inputs: [scoped_event, local_rule, signature]`, `outputs: [safety, liveness, bisimulation_witness, global_envelope]`, `modes: [deterministic, probabilistic]`)의 **deterministic mode**를 작은 N-에이전트 시뮬레이터로 구현하고, "각 에이전트의 local rule 검증이 통과하면 global safety/liveness invariant가 유지된다"는 Zaichyk 2026의 Semantic Fusion 동형 사상 주장이 실제 실험에서 어느 정도까지 성립하는지 **정량 측정**한다.

본 실험은 학술 논문의 reference impl 부재 상황에서 staged rollout의 첫 단계로, (a) 시뮬레이터가 정형 명세를 만족하는지 (b) local→global 등가성이 합성 가능한 failure mode(clock drift, ontology mismatch, message reorder)에서 어떻게 약화되는지를 측정한다. 산출물은 표준 문서 + 알고리즘 데모 + 정량 결과.

## 지표
eval/run.ps1 이 마지막 줄에 `metric=<숫자>` 를 출력한다. **방향: higher (높을수록 좋음)**.

- 정의: `metric = (local_rule_pass_count × global_invariant_hold_count) / (total_runs × N_agents)`. 1.0 에 가까울수록 local 검증 통과가 global 안전 보장을 **예측**한다는 의미.
- 보조 출력(같은 줄에 `; aux=...`): `aux=eq_ratio,aux2=failure_penalty`. `eq_ratio`는 local에서 통과한 run 중 실제로 global invariant도 성립한 비율. `failure_penalty`는 합성 가정 위반 시 (예: clock drift, ontology mismatch) metric 감소폭.
- 한 줄 형식: `metric=<0..1>; aux=<0..1>; aux2=<0..1>`
- threshold(권장): metric >= 0.90 이면 "deterministic mode는 가정(clock 동기, ontology 일치, total order) 하에서 local→global 등가성을 보인다"로 간주.

## 제약
- 수정 허용: subject/ 아래만
- eval/ 과 이 파일은 수정 금지 — guard.ps1 이 해시로 탐지한다
- subject/ 는 PowerShell 스크립트 또는 Python 스크립트로 작성 (둘 다 가능). 실행 환경에서 python3 가 없을 경우 PowerShell 로 한정.
- 외부 네트워크 호출 금지 (subject 자체는 오프라인 시뮬레이터)
- 표준 약속(예: "EU AI Act 준수")을 산출물에 적지 않는다 — 평가 출력만.
- Zaichyk 2026 원문은 웹 자료가 희소하므로 **자체 알고리즘 명세**(projection + determinism 가정)를 표준의 1차 초안으로 사용한다. scout 가 확보한 secondary literature(있으면)는 sources.md 의 S- 헤더로만 인용.
