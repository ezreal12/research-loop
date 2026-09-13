# EXTERNAL DEPENDENCIES — sf-bisim-local-verifier

> 2026-09-14 작성. **우리가 직접 해결 못 하는 결함 / 외부 결정이 필요한 항목**.
> 자체 작업 항목은 `INTERNAL_BACKLOG.md` 참조.

## 0. 외부 의존 카테고리

| 카테고리 | 설명 |
|---|---|
| A. 규제 / 인증 기관 | 정부 / 산업 규제의 정식 매핑 결정 |
| B. 학술 community | 다른 연구자 / paper authors 의 정보 |
| C. 다른 표준화 단체 | IETF / W3C / CEN-CENELEC 등의 결정 |
| D. 다른 시스템 vendor | 다른 harness / framework 의 hook |
| E. 실제 attack environment | red-team / 부하 / 실제 adversary |
| F. 보안 인프라 | PKI / TSA / HSM 등 운영 요소 |
| G. 사람 / 조직 자문 | formal methods specialist / auditor / risk workshop |
| H. 데이터 vendor | 실제 LLM workload / streaming / tool call |

## A. 규제 / 인증 기관 (8개)

### A.1 — EU AI Act Art. 12 (자동 로깅) 대응

- **결함**: 우리 sim log 가 "AI Act Art. 12 의 충분히 상세한 로그" 기준 충족 여부 미평가.
- **왜 외부**: EU AI Act 의 정식 해석은 유럽위원회 또는 인증된 Conformity Assessment Body 가 함. 우리 자체 평가 불가.
- **필요한 것**: Notified Body 또는 표준화 단체 (CEN-CENELEC JTC 21, ETSI TC ESI) 의 평가 가이드라인.
- **영향**: 우리 v0.1 을 EU high-risk 시스템에 적용할 때 regulatory evidence 부족.

### A.2 — EU AI Act Art. 13 (투명성) 대응

- **결함**: metric 의 의미 사용자에게 표시 의무. 우리 표현 형식 미정.
- **왜 외부**: 투명성 의무는 EU 가 정한 형식.

### A.3 — EU AI Act Art. 14 (human oversight)

- **결함**: 자동 결정 human override path 미구현.
- **왜 외부**: high-risk 시스템의 human oversight 의무는 EU AI Act Article 14 + Annex IV 가 정의.

### A.4 — EU AI Act Art. 17 (QMS)

- **결함**: 우리 sim 자체가 QMS 인증 절차 부재.
- **왜 외부**: ISO/IEC 42001 인증 + EU QMS 평가.

### A.5 — EU AI Act Art. 9 위험 관리

- **결함**: NIST AI RMF / ISO 23894 위험 식별 단계와 매핑 부재.
- **왜 외부**: EU 인증된 위험 관리 framework 매핑.

### A.6 — SOC 2 CC1-CC9 매핑

- **결함**: AICPA Trust Service Criteria 별 통제 항목 매핑 없음.
- **왜 외부**: AICPA 의 formal guidance 부재 (vendor-asserted mappings 만 존재).

### A.7 — ISO/IEC 42001 AIMS 통제

- **결함**: A.5-A.10 통제와 매핑 없음.
- **왜 외부**: ISO/IEC JTC 1/SC 42 의 정식 통제 매핑 필요.

### A.8 — NIST AI 600-1 GenAI Profile 매핑

- **결함**: GOVERN/MAP/MEASURE/MANAGE 함수별 evidence 매핑 없음.
- **왜 외부**: NIST 의 정식 매핑. 일부 vendor-asserted mappings 존재.

## B. 학술 community (5개)

### B.1 — Zaichyk paper 의 self-citation 부재

- **결함**: 본 인용은 h-index 0, no downstream citation. 우리 결과가 Zaichyk 정의를 잘못 이해했을 가능성 미검증.
- **왜 외부**: DBLP, Semantic Scholar 의 citation index. 또는 Zaichyk 본인 자문.
- **필요한 것**: Semantic Scholar 같은 academic indexing 의 citation tracking, 또는 Zaichyk contact.

### B.2 — Zaichyk reference impl 직접 비교

- **결함**: SAR_MAS_sim 의 `tools/theorem_validator.py` 와 우리 sim 의 동등성 미검증.
- **왜 외부**: 두 환경 (Python vs PowerShell) 의 결과 비교는 cross-language 환경 필요. 또는 SAR_MAS_sim 실행 환경 자체가 필요.

### B.3 — §5.28 stochastic delivery 의 exponential tails

- **결함**: Zaichyk 가 정의한 시간 모델 미해설.
- **왜 외부**: Zaichyk paper 본문에 distribution 정의 부재. 저자 직접 해석 필요.

### B.4 — ACM DOI citation 정합성

- **결함**: 11.3797042 / 2601.12580 의 정확한 form 미확인.
- **왜 외부**: ACM DL 의 정식 페이지 fetch.

### B.5 — §5.13 의 slice 의 정확한 정의

- **결함**: paper 본문이 ℰ_a ⊆ ℰ (subset of edge labels) — 우리는 "key disjointness" 로 환원. 환원의 정수학적 동치성 미증명.
- **왜 외부**: formal method specialist 자문 (P4.2 와 겹침).

## C. 다른 표준화 단체 (4개)

### C.1 — cat13 signed envelope 표준화

- **결함**: 우리 sim output 을 cat13 envelope 으로 wrap 안 함.
- **왜 외부**: cat13 프로젝트 측의 envelope spec 결정 + 구현. dependency #1.

### C.2 — cat09 decentralized audit 매핑

- **결함**: "EU AI Act audit 정형 증거" 로서의 위치 미정.
- **왜 외부**: cat09 프로젝트 측.

### C.3 — 12-1-0 role provenance 계약

- **결함**: SF witness 가 role envelope 에 누적 contract 미합의.
- **왜 외부**: 12-1-0 프로젝트 측 (S tier, A 분류, "즉시 구현 가능" 명시되어 있으나 실제 구현 여부 불명).

### C.4 — IETF SCITT / W3C VC 정렬

- **결함**: 우리 sim 의 signed envelope 가 emerging industry standards 와의 정렬 미검증.
- **왜 외부**: IETF SCITT drafts 와 W3C VC 의 정식 문서 검토. 또는 각 표준화 단체의 contribution reviewer.

## D. 다른 시스템 vendor (5개)

### D.1 — Pi harness cross-compatibility

- **결함**: 우리 sim 의 envelope 형식이 Pi harness 에서 읽히는지 미검증.
- **왜 외부**: Pi 의 운영자 또는 hook API 가 필요.

### D.2 — Hermes harness cross-compatibility

- **결함**: Hermes 와 동일 envelope 추상화 가능 여부 미확인.
- **왜 외부**: Hermes 운영자 또는 spec reviewer.

### D.3 — LangChain AgentExecutor 통합

- **결함**: 우리 verifier hook 을 LangChain 에서 호출 가능한지 미검증.
- **왜 외부**: LangChain 의 callback / tracer API 또는 공식 SDK 기여 권한.

### D.4 — AutoGen group chat 통합

- **결함**: group_chat_manager hook 미지원.
- **왜 외부**: AutoGen 의 hook API 또는 Microsoft 자문.

### D.5 — OpenAI Agents SDK / Anthropic SDK / MCP 통합

- **결함**: SDK level hook 없음.
- **왜 외부**: OpenAI / Anthropic / MCP 의 official hook API.

## E. 실제 attack environment (3개)

### E.1 — Real Byzantine adversary 시뮬레이션

- **결함**: "악의적" agent 가 의도적으로 sig 위조 / replay / override 시도. 우리는 random override 만.
- **왜 외부**: red-team / 보안 컨설팅 업체, 또는 ENISA 같은 표준 adversary 명세.
- **필요한 것**: 적대 명세 (예: NIST AI 100-2 Adversarial ML Taxonomy) 또는 모의 adversary.

### E.2 — Real DDoS 부하

- **결함**: adversary 가 무수한 bogus proposal 제출 시 시뮬레이션. admission control 부재.
- **왜 외부**: 실제 부하 환경 필요 (예: 100K RPS 시뮬레이터).

### E.3 — Real cross-region multi-region infra

- **결함**: region 간 latency, partition, network 장애 시뮬레이션 안 됨.
- **왜 외부**: 실제 multi-region 인프라 또는 chaos engineering platform (예: Gremlin, Chaos Monkey).

## F. 보안 인프라 (3개)

### F.1 — PKI / DID 인프라

- **결함**: agent_id 의 무결성 (PKI / DID) 부재.
- **왜 외부**: 자체 CA 운영 또는 외부 DID service (예: did:web, did:ion) 사용.
- **필요한 것**: 자체 CA 또는 서비스 가입.

### F.2 — Trusted Timestamp Authority (RFC 3161)

- **결함**: 절대 시각 신뢰 부재.
- **왜 외부**: TSA 서비스 운영 또는 외부 TSA provider (예: DigiCert, GlobalSign).
- **필요한 것**: TSA endpoint 또는 자체 운영.

### F.3 — HSM / TPM / secure enclave

- **결함**: sig 가 regular memory 에 저장. HSM / TPM 사용 안 함.
- **왜 외부**: HSM 하드웨어 또는 클라우드 KMS (AWS CloudHSM, GCP KMS, Azure Key Vault) 사용.
- **필요한 것**: 클라우드 KMS 계약 또는 자체 HSM.

## G. 사람 / 조직 자문 (3개)

### G.1 — formal methods specialist 자문

- **결함**: 본 실험자가 통계 / 정형 검증 분야 비전문가.
- **왜 외부**: 대학 / 연구소의 formal methods 그룹 자문.
- **필요한 것**: 자문 계약 또는 공동연구.

### G.2 — Layer 8 (human factor) review

- **결함**: 운영자가 metric 그래프를 잘못 읽고 single-sign-off 하는 리스크.
- **왜 외부**: human factors / organizational psychology 자문.

### G.3 — Risk management workshop

- **결함**: 본 체크리스트 자체의 blind spot 이 있을 수 있음.
- **왜 외부**: 외부 risk management workshop / independent review.

## H. 데이터 vendor (1개)

### H.1 — Real LLM workload data

- **결함**: 우리는 deterministic simulator 만. 실제 LLM stack 의 noise 패턴 / stochastic distribution 미측정.
- **왜 외부**: 실제 LLM workload (예: OpenAI anonymous telemetry, 또는 vendor 협력).
- **필요한 것**: dataset 또는 vendor 협력 agreement.

---

## 우선순위 (외부 의존 항목 중)

위 28개 중 일부는 우리 자체 backlog 의 다른 항목보다 시급성이 낮을 수 있음:

- **P0 외부** (없음, 모든 P0 우리가 해결)
- **P1 외부**: 4.11 (fail-closed 정책) 는 EU AI Act Art. 14 와 결합되어 평가 — 운영 시 동시에 검토 권장
- **P2 외부**: D.1, D.2 (Pi / Hermes cross-harness) — cat14 활성화의 전제
- **P3 외부 (대부분)**: 학술 indexing, 표준화 검토 등

## 우리 자체 backlog 와의 결합 지점

| 자체 ID | 관련 외부 ID | 결합 시 평가 가능 |
|---|---|---|
| 4.6, 4.7 audit log | F.2 TSA, F.3 HSM | cat13 envelope + TSA + HSM 합치면 cryptographic audit 가능 |
| A4 HMAC | F.1 PKI, F.3 HSM | HMAC 의 secret 을 HSM 안에 |
| 10.1 시각화 | — | 자체 처리 가능 |
| 11.1-11.8 regulatory | A.1-A.8 (모두) | 외부 검토 후 mapping 완성 |
| 7.1-7.6 런타임 통합 | D.1-D.5 | vendor 협력 후 hook 설치 |

## 결론

외부 의존 28개 = 우리 v0.2-v0.5 의 "go-to-production" 결정에서 필요한 외부 검증.
자체 작업 52개는 이 외부 검증 결과를 통합할 수 있는 형태로 정리됨.
v0.2 의 4개 P0 결함 fix 후, 다음 단계는 **P1 의 자체 작업 + 외부 의존 카테고리 A.1-A.8 regulatory mapping 의 preliminary assessment**.

regulatory mapping 은 평가 출력이라도 **외부의 정식 매핑 결정이 뒷받침되어야** 신뢰 가능. 즉 evaluation output 도 "이 매핑이 external reviewer 와 일치하는가" 가 다음 critique target.
