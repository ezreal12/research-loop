# REGULATORY MAPPING — 12-04-08 Semantic Fusion Bisimulation

> **평가 출력 (evaluation output), 인증 약속 아님 (not compliance commitment).**
> 이 문서는 12-04-08 표준 속성이 어떤 규제 항목과 대응하는지를 정리한 평가 문서이며, 실제 인증/감사와 무관합니다. 인증은 별도 절차가 필요합니다.

작성일: 2026-09-13
evidence fetched this turn:
- EU AI Act (Regulation EU 2024/1689): https://eur-lex.europa.eu/eli/reg/2024/1689/oj/eng
- SOC 2 Trust Services Criteria (2017, revised 2022): https://www.aicpa-cima.com/resources/download/2017-trust-services-criteria-with-revised-points-of-focus-2022
- ISO/IEC 42001:2023: https://www.iso.org/standard/42001, https://docs.modulos.ai/frameworks/iso-42001

---

## 1. EU AI Act (Regulation EU 2024/1689)

### 매핑 평가 기준
- **strong**: 12-04-08 속성이 통제 항목의 요건을 직접 다룰 때
- **partial**: 일부 요건만 다룰 때 (보조 통제 필요)
- **indirect**: 간접적 증거 (예: 정형 추론이 가능하다는 시연)

| 통제 항목 (Article) | 요건 핵심 | 12-04-08 속성 | 매핑 강도 | 평가 노트 |
|---|---|---|---|---|
| Art. 9 Risk management system | high-risk AI의 위험 식별·평가·완화 | Theorem 5.15 (safety 보장) | **strong** | H-002~H-004에서 safety 보장 실험적 검증 |
| Art. 10 Data and data governance | 데이터셋 품질, bias 완화 | (해당 없음) | indirect | SF는 runtime safety 검증 표준이지 데이터 거버넌스 표준 아님 |
| Art. 11 Technical documentation | 기술 문서 의무 | `manifest_template` 표준 형식 | **partial** | inputs/outputs/modes 명세. 완전 문서는 별도 작성 필요 |
| Art. 12 Record-keeping | 자동 로깅 | `log.jsonl` (append-only ledger) | **strong** | 모든 round가 자동 기록. Audit trail 정형화 |
| Art. 13 Transparency | 운용자·사용자 투명성 | signed audit envelope | partial | witness 재생이 정형 증거 제공. 운용자 통지는 별도 |
| Art. 14 Human oversight | 인간 감독 가능성 | replay 인터페이스 (외부 감사자가 자체 재실행) | **strong** | sub-agent 자체 보고에 의존하지 않고 외부자가 검증 |
| Art. 15 Accuracy, robustness, cybersecurity | 정확성·견고성·보안 | Theorem 5.15 + crash failure case | **strong** | H-004에서 crash 환경 graceful degradation 검증 |

### 종합 평가
EU AI Act Art. 9, 11, 12, 14, 15의 **5개 통제 항목에 대해 strong 매핑**, Art. 13 partial. Art. 10은 scope 외.
이는 high-risk AI 시스템 분류 시 12-04-08 표준을 **runtime safety verification component**로 활용할 수 있음을 시사. 단, **12-04-08 단독으로는 EU AI Act 준수 증거가 되지 않음** — 데이터 거버넌스(Art. 10) 등 별도 통제 필요.

---

## 2. SOC 2 (Trust Services Criteria, 2017, revised 2022)

### 5개 카테고리 매핑

| 카테고리 | 요건 핵심 | 12-04-08 속성 | 매핑 강도 | 평가 노트 |
|---|---|---|---|---|
| **Security (CC)** | 무단 접근 방지, 침투 탐지 | signed envelope (RFC8785+Ed25519 표명) | **strong** | envelope이 변조 시 signature 불일치 → 탐지 |
| **Availability (A)** | 시스템 가용성 | H-004에서 crash 환경 graceful degradation | **strong** | 1개 agent crash 시에도 나머지 글로벌 안전 유지 |
| **Processing Integrity (PI)** | 처리 완전성·정확성·적시성 | Theorem 5.15 (로컬→글로벌 안전 보장) | **strong** | 로컬 규칙 통과 = 글로벌 처리 안전 |
| **Confidentiality (C)** | 기밀 정보 보호 | (해당 약함) | indirect | envelope signature가 변조 방지에 기여하나, encryption은 별도 |
| **Privacy (P)** | 개인정보 보호 | (해당 없음) | indirect | 데이터 거버넌스 영역으로 SF scope 외 |

### 종합 평가
Security, Availability, Processing Integrity의 **3개 카테고리에 대해 strong 매핑**. Confidentiality와 Privacy는 scope 외.
SOC 2 감사는 service organization 통제 평가이므로, 12-04-08은 **"서비스 처리 안전성" 통제**의 정형 증거로 활용 가능.

---

## 3. ISO/IEC 42001:2023 (AI Management System, AIMS)

### Clauses + Annex A 매핑

ISO 42001은 **management system 표준** (Annex SL 구조: Clauses 4~10). 12-04-08은 runtime 표준이므로 직접 매핑되는 통제는 적지만, 보조 증거로 활용 가능.

| Clause / Control | 요건 핵심 | 12-04-08 속성 | 매핑 강도 | 평가 노트 |
|---|---|---|---|---|
| Clause 6.1.2 AI risk assessment | AI 위험 식별·평가 | Theorem 5.15 적용 가능 범위 | **partial** | SF가 검증하는 safety 속성이 risk 평가의 한 축 |
| Clause 6.1.4 AI impact assessment | 영향 평가 | signed audit envelope (정형 증거) | **partial** | 외부 감사자가 replay 가능한 정형 증거 |
| Annex A.6 AI system lifecycle | AI 시스템 수명주기 통제 | 7라운드 실험 + git commit 이력 | **strong** | 모든 round가 commit 단위로 추적 가능 |
| Annex A.7 Data for AI systems | 데이터 통제 | (해당 약함) | indirect | envelope이 데이터 흐름 추적에 일부 기여 |
| Annex A.10 Third-party & customer relationships | 가치 사슬 관리 | depends_on `12-1-0` contract | **partial** | role provenance와 SF envelope 결합 |

### 종합 평가
Annex A.6 (lifecycle)에 대해 strong 매핑. 다른 통제들은 partial 또는 indirect.
ISO 42001은 management system 인증이므로, 12-04-08은 **AIMS 운영 중 "runtime safety verification" 통제 구현의 한 방식**으로 활용 가능. 인증은 별도.

---

## 4. 종합 매핑 요약

| 규제 / 표준 | strong | partial | indirect | scope 외 |
|---|---|---|---|---|
| **EU AI Act** | 5 (Art. 9, 12, 14, 15, + 11) | 1 (Art. 13) | 1 (Art. 10) | — |
| **SOC 2** | 3 (Security, Availability, PI) | 0 | 2 (Confidentiality, Privacy) | — |
| **ISO/IEC 42001** | 1 (Annex A.6) | 3 (Cl. 6.1.2, 6.1.4, A.10) | 1 (A.7) | — |

---

## 5. 평가 한계 (필수 명시)

1. **본 매핑은 평가 출력이며 compliance 약속이 아님.** 실제 인증/감사는 별도 절차가 필요하며, 본 문서는 그 증거로 사용될 수 없습니다.
2. **strong 매핑이라고 해서 통제 항목 전체를 충족한다는 의미는 아님.** 12-04-08은 runtime safety verification 표준이지, 데이터 거버넌스(Art. 10) / 개인정보 보호 / 인간 감독 정책 자체를 제공하지 않습니다. **다른 통제(데이터 관리, 교육, 정책 등)가 별도로 필요**.
3. **H-001~H-006 결과는 우리 baseline 시뮬레이션 환경에서만 검증됨.** real-world 분산 환경(시계 동기화 실패, 네트워크 분할, 이질적 vocabulary 등)은 별도 검증이 필요하며 scope.md §6 "미검증 영역"에 정리됨.
4. **regulatory mapping은 본 프로젝트 산출물의 일부이지 주된 목표가 아님.** Zaichyk 2026 정리의 runtime 표준화에 비해 regulatory mapping은 부수적. 우선순위는 Theorem 5.15 실용화.

---

## 6. 출처

- **EU AI Act (Regulation EU 2024/1689)** — 공식 EUR-Lex, fetched 2026-09-13:
  - https://eur-lex.europa.eu/eli/reg/2024/1689/oj/eng
  - https://www.artificial-intelligence-act.com/Artificial_Intelligence_Act_Articles_(Final_Text).html
- **SOC 2 Trust Services Criteria (2017, revised 2022)** — AICPA 공식, fetched 2026-09-13:
  - https://www.aicpa-cima.com/resources/download/2017-trust-services-criteria-with-revised-points-of-focus-2022
- **ISO/IEC 42001:2023 AI Management System** — ISO 공식 + 해석, fetched 2026-09-13:
  - https://www.iso.org/standard/42001
  - https://docs.modulos.ai/frameworks/iso-42001
