# SCOPE — 12-04-08 Semantic Fusion Bisimulation

> **중요**: 본 프로젝트는 본질이 **이론 / 학술 표준**이다. 다른 cool 프로젝트들이 skill·harness·protocol 형태로 직접 구현 가능한 것과 다르다. CRITERIA.md D항(neither)으로 분류된 이유가 정확히 이것이다. 단, 250-agent / 11,325 update 실증으로 staged rollout은 열려 있다.

---

## 1. 범위 (In Scope)

이 프로젝트를 진행할 때 다음 작업을 포함한다:

### 1.1 표준 문서 (Standard Artifact)

- **Standard 본문 초안**: `manifest_template`을 만족하는 표준 문서. 다음 필드 명세:
  - `schema: local-global projection`
  - `inputs: [scoped_event, local_rule, signature]`
  - `outputs: [safety, liveness, bisimulation_witness, global_envelope]`
  - `modes: [deterministic, probabilistic]`
- **projection semantics 명세**: 어떤 가정(clock 동기 / ontology 일치 / message ordering)하에 등가성이 성립하는지.
- **modes 명세**: deterministic vs probabilistic 두 모드의 정확한 의미.
- **failure case 정의**: agent crash / message loss / partial partition에서 bisimulation 등가성 약화 정도.
- **regulatory mapping 평가**: EU AI Act · SOC2 · ISO 42001 어느 통제 항목에 대응하는지 *평가 결과*로 명시. (compliance promise가 아님)

### 1.2 검증 환경 (Verification Setup)

- **Zaichyk 2026 원문 입수 + 250-agent / 11,325 update 실험 설정 발췌**: task domain, agent topology, model family 등.
- **deterministic mode 우선 재현**: 가장 단순한 결정론 모드부터 검증.
- **typed trace envelope vocab 정의**: Pi/Hermes 양쪽에서 동일하게 쓰는 `scoped_event`, `local_rule`, `signature` 3필드 minimal schema.
- **sub-agent 출력 → local rule 검증 → signed envelope 누적 파이프라인 스케치**.

### 1.3 의존성 정립 (Dependency Staging)

- **`12-1-0`과의 결합 지점 명시**: SF 검증 witness가 role envelope에 누적되는 contract 합의.
- **cat13 signed envelope 표준과의 정렬**: 같은 signed span 규격으로 통합.
- **cat09 decentralized audit와의 평가 매핑**: EU AI Act audit 정형 증거로서 평가 위치 정의.
- **cat14 cross-harness bisim과의 동일성 검증 설계**: Pi/Hermes 양쪽에서 bisimulation 등가성 재현 계획.

### 1.4 OSS 부재 영역 정리 (Reference Implementation Gap)

- Zaichyk 본인의 reference architecture는 논문 코드 단계이지 harness 통합이 아니다.
- OpenHuman / Agent Relay는 비공식 로컬 감사만 제공.
- A2Auth / PEDIGREE IETF draft는 제안 단계.
- → **reference architecture 부재 자체가 본 프로젝트의 미개척 영역**.

---

## 2. 범위 밖 (Out of Scope)

다음은 본 프로젝트의 산출물이 *아니다*:

### 2.1 직접 구현하는 artifact가 아니다

- **새 멀티에이전트 프레임워크 / 런타임**: 본 프로젝트는 새 프레임워크가 아니라 *기존 프레임워크 위에서 검증*하는 표준이다.
- **새 모델 라우터 / orchestrator**: cat12의 12-1-1, 12-2-3 등이 이미 다룬다.
- **새 prompt cache 또는 memory DB**: 범용 제품이 아니다.

### 2.2 주장은 평가 출력이지 약속이 아니다

- **"EU AI Act 준수"라는 compliance 약속**: regulatory mapping은 *평가*이지 *인증*이 아니다.
- **"100% 안전 보장" 약속**: bisimulation 결과는 가정(clock 동기, ontology 일치 등)하의 정형 보장이며, 가정 위배 시 약화됨을 명시.
- **"모든 멀티에이전트 결함을 잡는다"라는 약속**: failure case에서 등가성이 어떻게 약해지는지 별도 명시.

### 2.3 의존하는 다른 프로젝트의 본질을 흡수하지 않음

- **role provenance 자체 구현(12-1-0)**: 본 프로젝트는 그 위에 누적될 뿐.
- **signed envelope 표준 자체 구현(cat13)**: 본 프로젝트는 그 envelope 규격을 *재사용*할 뿐.
- **cross-harness 재현 자체(cat14)**: 본 프로젝트는 그 검증 환경에 *의존*할 뿐.

### 2.4 다음 영역으로 비약하지 않음

- **담합 측정 자체(12-5-10)**: 본 프로젝트의 글로벌 안전 증명을 ground-truth로 *받아 쓰는* 관계.
- **토폴로지 결정론(12-3-6)**: 별도 프로젝트.
- **지휘자 vs 부하 추론(12-2-3)**: 별도 프로젝트.
- **Edge collaboration frontier(12-1-1)**: 별도 프로젝트.

---

## 3. 완료 기준 (Completion Criteria)

본 프로젝트가 *한 단계 완료됐다*고 판정하는 기준:

### 3.1 최소 완료 (Minimum Done)

- [ ] `manifest_template` 4필드 (inputs/outputs/modes/schema) 표준 문서 초안.
- [ ] projection semantics 명세 (clock / order / ontology 가정 포함).
- [ ] deterministic mode의 검증 시나리오 1개.
- [ ] 12-1-0이 만들어야 하는 role envelope에 SF witness가 누적되는 결합 지점 contract 합의.
- [ ] regulatory mapping을 *평가 출력*으로 명시 (compliance 약속 아님).

### 3.2 표준 완료 (Standard Done)

- [ ] probabilistic mode와 failure case 명세.
- [ ] Pi/Hermes 양쪽에서 동일 typed event vocab 사용 검증.
- [ ] cat13 signed envelope 표준과의 정렬 contract 합의.
- [ ] Zaichyk 2026 원문 250-agent / 11,325 update 실험 설정 발췌.

### 3.3 검증 완료 (Verified Done)

- [ ] deterministic mode에서 bisimulation witness가 deterministic하게 재생되는지 검증.
- [ ] failure case (agent crash 1개)에서 safety 보장이 어떻게 약화되는지 정량 측정.
- [ ] cross-harness (Pi/Hermes) 동일 결과 재현 — cat14 영역.
- [ ] EU AI Act audit 정형 증거로서 평가 위치가 측정되는지 cat09와의 매핑.

---

## 4. 리스크 (Risks)

| 리스크 | 심각도 | 완화 방법 |
|---|---|---|
| **Zaichyk 2026 원문 입수 실패** | High | arXiv 사전 검색 / 학회 proceeding / 저자 직전 contact. 실패 시 표준은 정형화 불가능 → standard artifact 자체 미완성 |
| **projection semantics 명세 미정의** | High | CRITERIA.md D항의 직접적 사유. 가정을 명시적으로 적시하지 않으면 harness가 등가성 주장 불가 → standard 자체가 무력화 |
| **clock/order 가정이 실제 분산 환경과 불일치** | High | 분산 환경(large-scale federated)에서 clock 동기 가정 위배 시 liveness 보장 약화. failure case 명세에 반영 |
| **probabilistic mode 미명세** | Medium | `modes: [deterministic, probabilistic]` 두 모드 모두 지원 필요. 한 쪽만 정의해도 half-spec |
| **depends_on 12-1-0 미구현** | Medium | cat12 메타는 12-1-0을 A분류(skill-development-feasible, 즉시 구현 가능)로 둠. 12-1-0이 blocked되면 SF envelope 누적 위치가 비어 standard artifact가 부분적으로 무효 |
| **cat13 signed envelope 표준 미정립** | Medium | 본 프로젝트가 cat13과 정렬을 선언했으나 cat13 자체가 별도 standard. cat13이 늦으면 본 프로젝트의 envelope 형식이 재작업 필요 |
| **regulatory mapping이 unsupported compliance promise로 비약** | Medium | "평가 위치 명시"이지 "준수 약속"이 아님을 README/HANDOFF/SUMMARY/scope 모두에서 반복 명시 |
| **OSS reference architecture 부재로 reference impl 자체 미존재** | Medium | staged rollout 우선 (deterministic mode 단순 결정론부터). 11,325 update evidence를 단순 시나리오로 재현 시도 |
| **ontology 호환성 미해결** | Medium | Zaichyk 정리는 같은 ontology 가정. cross-ontology 등가성은 미해결 — 별도 확장 영역으로 분리 |

---

## 5. 톤 가드 (Tone Guard)

이 프로젝트는 **유일한 10/10 만점**이지만 다음을 명시한다:

- "cool" 점수는 A+B 양축 정당화로 유지된다. 단순 추천 점수가 아니다.
- D분류(neither)는 약점이 아니라 **현재 미개척 영역이 분명한 학술 표준**임을 의미한다.
- OSS 부재 / reference impl 부재는 연구 기회의 중심이며, **staged rollout**으로 좁혀 들어간다.
- "EU AI Act 준수" 같은 compliance 약속은 본 프로젝트 산출물이 *아니라* 별도 평가로 다룹니다.