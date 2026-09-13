# Sources

## S-1
- URL: https://arxiv.org/abs/2601.12580
- 조회일: 2026-09-13
- 인용: "The central theoretical result is a bisimulation theorem showing that each agent's local execution is behaviorally equivalent to its projection of the global semantics, in both deterministic and probabilistic settings. This enables safety, liveness, and temporal properties to be verified locally and soundly lifted to the full system."
- 요지: Zaichyk 2026 Semantic Fusion의 핵심 이론 결과. 결정론적(stuttering) + 확률론적 bisimulation 정리가 각 agent의 로컬 실행이 글로벌 시맨틱의 projection과 행동 동치임을 보인다.

## S-2
- URL: https://arxiv.org/pdf/2601.12580
- 조회일: 2026-09-13
- 인용: "Theorem 5.13 (Slice-Global Semantic Bisimulation). By Lemma 5.1 and Assumption S3 (see Appendix A.1), there exists a stuttering bisimulation relation R_a subseteq Q_a x pi_{O_a}(Q) such that: T_a ~_{st} G|_{O_a}."
- 요지: 결정론적 설정에서 Slice-Global Semantic Bisimulation(Theorem 5.13). agent의 로컬 실행 T_a가 글로벌 실행의 slice projection G|_{O_a}와 stuttering bisimilar.

## S-3
- URL: https://arxiv.org/pdf/2601.12580
- 조회일: 2026-09-13
- 인용: "Theorem 5.15 (Slice-Local Completeness for Safety Properties). Let phi be any safety property expressible in temporal logic over semantic entities in O. [...] forall a in A, T_a models phi => G models phi."
- 요지: Safety 속성(재귀적 정의). 슬라이스 family가 O를 cover하면 모든 agent의 로컬 만족으로부터 글로벌 만족이 compositional하게 유도 가능.

## S-4
- URL: https://arxiv.org/pdf/2601.12580
- 조회일: 2026-09-13
- 인용: (Theorem 5.13 의 stuttering bisimulation 정의 부분)
- 요지: (scout 4번째 항목 — round 1에 추가됨)
