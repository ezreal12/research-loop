# research-loop

두 단계 연구 루프 하네스. OpenCode 에서 바로 쓴다.

```
바깥 루프 (느림)  웹 조사 → 가설 수립 ─┐
                                      │
안쪽 루프 (빠름)  가설 → 실행 → 평가 → 채택/폐기 → 기록 ┘
```

**원칙**: 판정은 모델이 하지 않는다. 스크립트가 지표를 추출하고, 비교하고, 커밋하거나 되돌린다.

## 구성

| 경로 | 내용 |
|---|---|
| `.opencode/agent/` | 에이전트 3개 (scout / worker / verifier) |
| `rl/` | 판정·기록 스크립트. **에이전트가 수정하면 탐지된다** |
| `experiments/<이름>/` | 실험 하나. 원장과 대상이 여기 있다 |

## 쓰는 법 — 이게 전부입니다

```
opencode

> @rl-lead 컨텍스트 압축이 도구 호출 정확도에 미치는 영향을 연구해줘
```

나머지는 진행자가 알아서 합니다. 목표·지표가 애매하거나, 채점기 승인이 필요하거나,
3바퀴마다 중간 보고할 때, 방향이 소진됐을 때 **당신에게 물어봅니다.**

## 에이전트

| 이름 | 역할 | 네트워크 | bash | 쓰기 |
|---|---|---|---|---|
| `rl-lead` | **진행자. 사용자는 이것만 부르면 된다** | X | O | O |
| `rl-scout` | 웹에서 근거 수집, 텍스트만 반환 | O | X | X |
| `rl-worker` | 가설 하나 실행 | X | O | O |
| `rl-verifier` | 규약 위반 점검, 읽기만 | X | X | X |

bash 와 네트워크는 같은 에이전트에 공존하지 않는다.

## 실험 디렉터리

| 파일 | 누가 쓰나 |
|---|---|
| `program.md` | **사람만.** 목표·지표·제약 |
| `sources.md` | 사람 (scout 결과를 붙여넣음) |
| `hypotheses.md` | 사람 |
| `subject/` | worker |
| `eval/run.ps1` | 사람. 마지막 줄에 `metric=<숫자>` 출력 |
| `results.tsv` `log.jsonl` | 스크립트만 |
| `.guard.sha256` | `guard.ps1` 봉인 |

## 제어 흐름은 스크립트가 쥡니다

진행자는 다음에 뭘 할지 스스로 정하지 않습니다. 매번 `rl/next.ps1` 에 묻고 시키는 대로만 합니다.

| ACTION | 뜻 | 사용자에게 물음 |
|---|---|---|
| `ASK_GOAL` | 목표·지표가 비었다 | ✅ |
| `DRAFT_EVAL` | 채점기 초안 승인 필요 | ✅ |
| `RESEAL` | 보호 파일이 바뀌었다 | ✅ |
| `SCOUT` | 근거가 없다 → 웹 조사 | |
| `HYPOTHESIZE` | 대기 가설이 없다 | |
| `RUN` | 가설 실행 | |
| `REPORT` | 3바퀴마다 중간 보고 | ✅ |
| `ASK_DIRECTION` | 4바퀴 연속 폐기 = 방향 소진 | ✅ |

## 명령

```powershell
# 새 실험
powershell -File rl/init-experiment.ps1 -Root experiments/<이름>

# eval 이나 program.md 를 고쳤으면 다시 봉인
powershell -File rl/guard.ps1 -Root experiments/<이름> -Seal

# 한 바퀴 (보통은 에이전트가 부른다)
powershell -File rl/round.ps1 -Exp experiments/<이름> -HypId H-001
```

## 종료 코드

| 코드 | 뜻 |
|---|---|
| 0 | ACCEPTED — 개선. 커밋됨 |
| 1 | REJECTED — 회귀. 되돌림 |
| 2 | TAMPERED — 보호 파일 변조. 라운드 무효 |
| 3 | DUPLICATE — 이미 기록된 가설 |
| 4 | NO-METRIC — `eval/run.ps1` 이 `metric=` 을 안 냄 |
