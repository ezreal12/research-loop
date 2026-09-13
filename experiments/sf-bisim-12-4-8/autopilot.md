# Autopilot Configuration (한 번 작성, 사람이 결정)

> 12-04-08 Semantic Fusion Bisimulation — sf-bisim-12-4-8 실험용

## 1. 토글

- autopilot 켜기: `experiments/sf-bisim-12-4-8/.autopilot` 빈 파일 생성
- autopilot 끄기: `.autopilot` 파일 삭제
- **현재 상태: OFF** (사용자가 명시적으로 켜기 전까지 대기)

## 2. 사람 개입 지점의 기본값 (Autopilot Defaults)

> autopilot 모드에서 LLM 은 아래 기본값을 그대로 따릅니다.
> 비워두면 해당 항목은 LLM 이 자율 판단.

| 사람 개입 지점 | 기본값 | LLM 자율 판단 허용? |
|---|---|---|
| 목표 (program.md 목표 섹션) | "deterministic mode 1개 topology에서 100% safety 보장 + witness 100% 재생" | NO — 이미 사람이 적음 |
| 지표 방향 (higher/lower) | `higher` | NO — 이미 정해짐 |
| eval/run.ps1 초안 승인 | (LLM 자율 승인) | YES |
| SCOUT_LIMIT/SCOUT_LIMIT_INTERNAL 모드 선택 | `internal` (b 번) | YES |
| REPORT (3바퀴마다 계속 여부) | `continue` | YES |
| ASK_DIRECTION (4연패 시) | `internal` (b 번) | YES |
| RESEAL (보호 파일 변조) | `reseal` (재봉인) | YES — .autopilot.log 에 기록 |

## 3. 종료 조건 (Stop Conditions)

> **둘 다 켜짐**. 둘 중 먼저 충족되는 쪽으로 종료.

- [x] **metric 수렴**: best metric 이 최근 5라운드 동안 갱신되지 않으면 종료
  - N 값: `5`
- [x] **시간 한도**: 실험 시작 후 24시간 후 종료
  - 한도: 24 시간

## 4. 실시간 기록

- 모든 autopilot 결정/생각/액션은 `experiments/sf-bisim-12-4-8/.autopilot.log` 에 기록됩니다.
- 사람은 이 파일을 실시간으로 모니터링 가능.
- 이 파일은 git 추적 대상 (사람 검토 목적).

## 5. 안전장치

- autopilot 모드에서도 다음은 항상 사람에게 알림 (대기 없이 진행, 알림만):
  - eval/run.ps1 의 자동 작성/수정
  - 보호 파일 변조 감지 (RESEAL)
  - ASK_DIRECTION 발동 (4연패)
  - 종료 조건 충족
- 알림은 .autopilot.log 에 `[NOTIFY]` 태그로 기록됩니다.
- 사람은 이 로그를 모니터링하다가 직접 `.autopilot` 파일을 지워 autopilot 를 끌 수 있습니다.
