# Hypotheses

## H-001
- 근거: sources.md#S-1, #S-2, #S-3
- 상태: done
- 결과: metric=0.75 (safety_pct=0.75, replay_rate=1.0).

## H-002
- 근거: sources.md#S-1, #S-2, sources.md#S-3, H-001 결과
- 상태: done
- 결과: metric=1.0 ACCEPTED.

## H-003
- 근거: sources.md#S-1, sources.md#S-2, sources.md#S-3, H-002 결과
- 상태: done
- 결과: metric=0.501 REJECTED (best=1.0).

## H-004
- 근거: sources.md#S-1, sources.md#S-2, H-003 결과, Zaichyk 2026 scope.md
- 상태: done
- 결과: metric=0.892 REJECTED (best=1.0).

## H-005
- 근거: sources.md#S-1, sources.md#S-2, H-004 결과, Zaichyk 2026 scope.md
- 상태: done
- 결과: metric=1.0 (Tolerance 보완으로 H-006에서 accepted 검증).

## H-006
- 근거: sources.md#S-1, sources.md#S-2, H-005 결과, H-004 결과
- 상태: done
- 결과: metric=1.0 ACCEPTED (best=1.0, Tolerance=0.001).

## H-007
- 근거: Zaichyk 2026 paper 직접 발췌 (arxiv 2601.12580, fetched 2026-09-13)
- 상태: done
- 결과: metric=0.499 REJECTED. replay_rate=1.0, safety_pct=0.5.
        → Theorem 5.13 (clock 동기) 한계 실험적 확인.

## H-008
- 근거: sources.md#S-1 (Zaichyk 2026 본문), Zaichyk 2026 paper
       (arxiv 2601.12580, fetched 2026-09-13): "local ontology-based
       validation". Theorem 5.15 가정 — agent 들이 같은 vocabulary
       사용 가정. cross-ontology 등가성은 별도 영역.
- 주장: 각 agent 가 다른 vocabulary 를 사용하더라도 ontology 매핑
       테이블이 완전하면 SAFE_MEANINGS = {0,1,2,3} 에서 metric = 1.0.
- 예측: metric 1.0 -> 1.0
- 측정: eval/run.ps1
- 반증 조건: metric < 0.95
- 수정 대상: subject/ontology.json + subject/ontology.py + bisim_check.py
- 상태: done
- 결과: metric=0.51 (safety_pct=0.51, replay_rate=1.0) REJECTED.
        ※ 핵심 발견:
        - replay_rate = 1.0 → ontology 매핑이 envelope 결정론성을
          깨뜨리지 않음 (가설 일부 검증)
        - safety_pct = 0.51 → SAFE_MEANINGS 가 {0..3} (절반) 인데
          step() 출력이 mod 8 균일 분포라 meanings {0..3} 에 매핑되는
          term 이 ~50% → 안전 비율 ~50%
        - 가설 기각: ontology 매핑은 의미 동치성만 보장하지 safety 비율
          자체는 바꾸지 않음

        → Cross-ontology 매핑의 효용:
          + replay 결정론성 유지 ✓ (envelope 자체는 영향 없음)
          + 의미 동치성 보장 ✓ (term 차이 흡수)
          - safety 비율은 step() 출력 분포에 의존 (가설의 한계)

        → Zaichyk 2026 Theorem 5.15 의 cross-ontology 일반화는 추가
          작업 필요: SAFE_MEANINGS 자체를 의미 기반으로 정의하고
          매핑이 비율을 보존하는 조건 명시.
