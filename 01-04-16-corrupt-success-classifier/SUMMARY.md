# SUMMARY — `01-04-16` Corrupt-Success Classifier

## 5줄 핵심 요약

1. tau-bench 측정에서 보고된 성공의 **27~78%가 절차 위반을 동반하는 거짓 성공(corrupt success)** — 점수만으로 구분 불가능한 실패 패턴을 자동 분리한다.
2. **PAE 4축 평가** (Utility / Efficiency / Interaction Quality / Procedural Integrity) 로 trajectory-level 점수를 매기고, **Pass^N 게이트**로 단일 pass rate를 N배 곤란하게 만든다.
3. 영국 AISI의 **Inspect AI (2.7k stars, MIT)** 표준 eval 인프라의 scorer 슬롯에 plug-in — 새 eval 도구가 아니라 기존 eval 도구의 부속품으로 포지셔닝.
4. 학습 데이터 **540개 라벨 trajectory**, 분류기는 `InspectAI4AxisClassifier` 어댑터. cat01 8개 프로젝트 중 **rank 1 (total 94점)**, S-tier.
5. 모델별 **failure signature** (예: Kimi-K2-Thinking 정책 위반 78%) 를 추출해 모델 선택 정책의 데이터 기반 결정을 가능케 한다.

## A축 평가 근거 (1줄)

> 측정 이론의 신뢰도 vs 타당도 분리를 LLM 평가에 처음 정량 적용 — 단일 점수가 가리던 절차 위반을 별도 축으로 격상시켜 평가 점수만으로 보던 모델 순위를 뒤집는다.

## B축 평가 근거 (1줄)

> PAE(arXiv:2603.03116)·Trace Integrity(arXiv:2608.26036)가 개념만 제시했고 정량 분류기를 공개한 OSS가 없어 **2026년 현재 미해결 — Inspect AI scorer 슬롯에 plug-in되는 표준화된 정량 분류기 부재**.

## manifest_template 발췌

manifest_v1.json의 manifest_template (verbatim):

```
{name: 'corrupt-success-classifier', version: '0.1.0',
 inputs: [trajectory],
 outputs: [corrupt_success_score: float,
           axis_scores: {utility, efficiency, interaction, integrity}],
 scorer_class: 'InspectAI4AxisClassifier',
 training_data: 540}
```

cat01_meta.json의 manifest_template (verbatim, 다름):

```
{name, version, inputs: [trajectory],
 outputs: [corrupt_success_label, axis_scores],
 scorer_class: 'InspectAI4AxisClassifier',
 axes: [utility, efficiency, interaction_quality, procedural_integrity],
 pass_n_gate: 4}
```

> 두 manifest 템플릿은 동일 프로젝트의 다른 시점 스냅샷으로 보임 — 축 이름 (`interaction` vs `interaction_quality`), 출력 키 (`corrupt_success_score` vs `corrupt_success_label`), 추가 필드 (`pass_n_gate`) 등에서 차이가 있다.

## 의존성 다이어그램 텍스트 묘사

### Upstream (depends_on) — manifest_v1 / per_project 기준

```
(nothing)
```

본 프로젝트는 **선행 의존성이 없는 루트 노드**. `per_category/cat01_meta.json`은 `01-2-5` (indeterminacy gate) 를 depends_on으로 표시하지만, manifest_v1.json + per_project 모두 빈 배열이므로 **빈 배열을 우선 채택** (불일치는 HANDOFF.md Q1 참조).

### Downstream (enables)

```
01-04-16 (Corrupt-Success Classifier)  ──enables──>  01-4-15 (Open-Ended Completion Grading)
```

`01-4-15`는 cat01_meta의 rationale에 명시된 대로:
> corrupt-success scorer가 open-ended rubric scorer의 procedural integrity 축 보강

역방향 link (cat01_meta에 양방향 기록됨):
- `01-4-15 → 01-4-16` — "open-ended rubric이 잡지 못하는 절차 위반을 corrupt-success 분류기가 보완"
- 즉 양방향 상호 보완 관계로, 01-4-15도 동시에 01-04-16에 의존 (이 경우 둘이 서로의 upstream/downstream을 동시에 점유)

### Cross-category (cat01_meta.cross_category_links 기준)

```
01-04-16 ──> cat09-NearMiss-Audit    (절차 위반 + 안전 위반 동시 검출)
01-04-16 ──> cat14-postmortem        (사고 사례에서 거짓 성공 패턴 자동 추출)
```

### 카테고리 내 의존성 그래프 (텍스트)

```
[01-1-0] intent-action envelope (C)
   ├──> [01-1-1] intent drift meter (A)
   ├──> [01-2-5] indeterminacy gate (B)
   └──> [01-2-6] spec-safety gap meter (A)
                 │
                 └──> cat09-NearMiss-Audit (downstream)

[01-3-11] discover-vs-ask (A) <── 01-1-1
[01-3-10] MSV benchmark (D)   <── 01-1-1

[01-04-16] corrupt-success classifier (A)  ★ 본 프로젝트, 루트 노드
   │
   ├──> [01-4-15] open-ended rubric grader (A)   ← bidirectional
   ├──> cat09-NearMiss-Audit
   └──> cat14-postmortem
```

본 프로젝트는 cat01 평가 측의 진입점이며, 다른 어떤 cat01 프로젝트에서도 의존하지 않는다.
