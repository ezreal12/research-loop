# Autopilot Configuration (한 번 작성, 사람이 결정)

> 이 파일은 **실험 시작 전에 사람이 한 번 작성**합니다.
> 작성 후 사람이 `.autopilot` 토글 파일을 만들면 autopilot 모드가 켜집니다.
> 토글이 없으면 이 파일은 무시되고 현재 하네스처럼 사람이 매번 개입합니다.

## 1. 토글

- autopilot 켜기: `experiments/<이름>/.autopilot` 빈 파일 생성
- autopilot 끄기: `.autopilot` 파일 삭제

## 2. 사람 개입 지점의 기본값 (Autopilot Defaults)

> autopilot 모드에서 LLM은 아래 기본값을 그대로 따릅니다.
> 비워두면 해당 항목은 LLM이 자율 판단 (기본값보다 LLM 판단 우선).

| 사람 개입 지점 | 기본값 (비우면 LLM 자율 판단) | LLM 자율 판단 허용? |
|---|---|---|
| **목표 (program.md 목표 섹션)** | `<사람이 직접 적는다>` | NO — 반드시 사람이 적어야 함 |
| **지표 방향 (higher/lower)** | `higher` | YES |
| **eval/run.ps1 초안 승인** | (비워두면 LLM 자율 승인) | YES |
| **SCOUT_LIMIT/SCOUT_LIMIT_INTERNAL 모드 선택** | `internal` (b번: 내부 자료로 진행) | YES |
| **REPORT (3바퀴마다 계속 여부)** | `continue` (계속 진행) | YES |
| **ASK_DIRECTION (4연패 시)** | `internal` (b번: 내부 자료로 전환) | YES |
| **RESEAL (보호 파일 변조)** | `reseal` (재봉인) | YES — 단, .autopilot.log 에 항상 기록 |

## 3. 종료 조건 (Stop Conditions)

> **둘 중 하나만 선택 가능**. 둘 다 켜면 둘 중 먼저 충족되는 쪽으로 종료.

- [ ] **metric 수렴**: best metric이 최근 N라운드 동안 갱신되지 않으면 종료 (예: N=3)
  - N 값: `<숫자 또는 비움>`
- [ ] **시간 한도**: 실험 시작 후 N시간/라운드 후 종료
  - 한도: `<숫자 또는 비움>`

## 4. 실시간 기록

- 모든 autopilot 결정/생각/액션은 `experiments/<이름>/.autopilot.log` 에 append-only 로 기록됩니다.
- 사람은 이 파일을 언제든 열어서 진행 상황을 볼 수 있습니다.
- 이 파일은 git 추적 대상입니다 (사람 검토 목적).

## 5. 안전장치

- autopilot 모드에서도 **다음은 항상 사람에게 알림** (대기 없이 진행, 알림만):
  - eval/run.ps1 의 자동 작성/수정
  - 보호 파일 변조 감지 (RESEAL)
  - ASK_DIRECTION 발동 (4연패)
  - 종료 조건 충족
- 알림은 .autopilot.log 에 `[NOTIFY]` 태그로 기록됩니다.
- 사람은 이 로그를 모니터링하다가 직접 `.autopilot` 파일을 지워 autopilot를 끌 수 있습니다.
