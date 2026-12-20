# research-loop

두 단계 연구 루프 하네스. OpenCode 에서 바로 쓴다.

Last updated: 2026-12-20

```
바깥 루프 (느림)  웹 조사 → 가설 수립 ─┐
                                      │
안쪽 루프 (빠름)  가설 → 실행 → 평가 → 채택/폐기 → 기록 ┘
```

**원칙**: 판정은 모델이 하지 않는다. 스크립트가 지표를 추출하고, 비교하고, 커밋하거나 되돌린다.

## 주요 기능

- **제어 흐름의 스크립트화**: 진행자(`rl-lead`)는 매 턴 `rl/next.ps1` 에 다음 행동(`ACTION`/`WHY`/`HOW`)을 묻고 그대로 수행한다.
- **판정 분리**: `rl/round.ps1` 이 `eval/run.ps1` 출력에서 `metric=<숫자>` 를 추출하고, `rl/accept.ps1` 이 최고 기록과 비교해 채택/폐기, 원장 기록, git 커밋/되돌리기를 수행한다.
- **보호 파일 봉인**: `rl/guard.ps1 -Seal` 이 `program.md` 와 `eval/` 파일(`eval/run.log` 제외)의 SHA-256 을 `.guard.sha256` 에 기록한다. 불일치하면 해당 라운드는 `TAMPERED` 로 무효 처리된다.
- **근거 라벨링**: `sources.md` 에서 `## S-`(외부 웹), `## D-`(내부 사본 문서), `## E-`(이전 실험 결과), `## A-`(명시적 가정) 헤더로 근거를 구분한다. `rl-scout` 은 파일을 쓰지 않고 정해진 텍스트 형식만 반환한다.
- **Autopilot 모드**: `experiments/<이름>/.autopilot` 파일이 있으면 사람 개입 지점을 `autopilot.md` 기본값으로 자동 처리하고 `.autopilot.log` 에 기록한다. `.autopilot-deadline`(시간 한도) 또는 `.autopilot-converge`(최근 N바퀴 연속 accepted 없음)로 자동 종료한다.
- **증거 기반 가설 형식**: 각 가설은 근거 2개 이상, 주장, 예측, 측정, 반증 조건, 수정 대상, 상태(`queued`)를 갖춘다.

## 쓰는 법

```
opencode
```

```
> @rl-lead 컨텍스트 압축이 도구 호출 정확도에 미치는 영향을 연구해줘
```

진행자가 실험 이름(영문 kebab-case)을 정하고 `rl/init-experiment.ps1` 로 실험 디렉터리를 만든 뒤, `rl/next.ps1` 이 안내하는 순서대로 진행한다. 목표·지표가 비었거나, 채점기 승인·재봉인이 필요하거나, 3바퀴마다 보고하거나, 4바퀴 연속 폐기로 방향이 소진됐을 때 사용자에게 묻는다.

### 주요 명령

```powershell
# 새 실험 디렉터리 생성 (program.md, eval/run.ps1 템플릿, subject/target.txt 등 + 초기 봉인)
powershell -File rl/init-experiment.ps1 -Root experiments/<이름>

# program.md 또는 eval/ 을 고친 뒤 다시 봉인
powershell -File rl/guard.ps1 -Root experiments/<이름> -Seal

# 다음 행동 조회 (보통 진행자가 호출)
powershell -File rl/next.ps1 -Exp experiments/<이름>

# 한 라운드 실행 (판정은 accept.ps1 이 수행)
powershell -File rl/round.ps1 -Exp experiments/<이름> -HypId H-001
```

- `round.ps1` 은 `-Direction` 을 생략하면 `program.md` 의 `방향: higher|lower` 줄에서 읽고, 없으면 `lower` 로 경고와 함께 기본값을 쓴다. `-Tolerance`(기본 `0.0`)로 허용 오차를 지정할 수 있다.
- `next.ps1` 은 `-Lang`(기본 `ko`)으로 `rl/messages/<lang>.json` 메시지를 고른다.

### ACTION

| ACTION | 뜻 | 사용자에게 물음 |
|---|---|---|
| `INIT` | 실험 디렉터리 없음 | |
| `ASK_GOAL` | 목표·지표가 비었다 | O |
| `DRAFT_EVAL` | 채점기가 아직 템플릿(`# TEMPLATE`) | O |
| `RESEAL` | 보호 파일이 봉인과 다르다 | O |
| `SCOUT` | 웹 근거가 없다 → `opencode run --agent rl-scout "<영어 질의>"` | |
| `SCOUT_LIMIT` | scout 3회 연속 빈손 → (a) 재시도 / (b) `D-`/`E-`/`A-` 로 내부 진행 / (c) 중단 | O |
| `HYPOTHESIZE` | 실행 대기(`queued`) 가설이 없다 | |
| `HYPOTHESIZE_INTERNAL` | `.scout-limit-opened` 게이트가 열린 상태에서 내부 자료만으로 가설 작성 | |
| `RUN` | 대기 가설 실행 | |
| `REPORT` | 3바퀴마다 중간 보고 | O |
| `ASK_DIRECTION` | 최근 4바퀴 연속 폐기 | O |
| `STOP_TIME_CAP` / `STOP_CONVERGED` | autopilot 종료 조건 충족 | |

autopilot 모드에서는 `ASK_GOAL_AUTOPILOT`, `DRAFT_EVAL_AUTOPILOT`, `SCOUT_LIMIT_AUTOPILOT`, `SCOUT_LIMIT_INTERNAL_AUTOPILOT`, `REPORT_AUTOPILOT`, `ASK_DIRECTION_AUTOPILOT` 이 나오며, 사람에게 묻지 않고 `.autopilot.log` 에 기록만 남긴다.

### Autopilot

`experiments/<이름>/autopilot.md` 의 "기본값"과 "종료 조건"을 채운 뒤, 빈 파일 `experiments/<이름>/.autopilot` 을 만들면 autopilot 가 켜지고 삭제하면 꺼진다.

```powershell
# 실시간 로그 확인
powershell -Command "Get-Content experiments/<이름>/.autopilot.log -Wait"
```

종료 조건은 `.autopilot-converge` 에 정수 N을 적거나(마지막 N개 라운드에 `accepted` 가 없으면 종료), `.autopilot-deadline` 에 시각을 적는다(그 시각이 지나면 종료).

## 종료 코드

| 코드 | 뜻 |
|---|---|
| 0 | ACCEPTED — 개선. 커밋됨 |
| 1 | REJECTED — 회귀. `git reset --hard HEAD` 로 되돌림 |
| 2 | TAMPERED — 보호 파일 변조. 라운드 무효 |
| 3 | DUPLICATE — 이미 기록된 가설 |
| 4 | NO-METRIC — `eval/run.ps1` 이 `metric=` 을 출력하지 않음 |

## 실험 디렉터리

`rl/init-experiment.ps1 -Root experiments/<이름>` 이 만든다.

| 파일 | 누가 쓰나 / 역할 |
|---|---|
| `program.md` | 사람이 편집. 목표·지표·제약. `guard.ps1` 봉인 대상 |
| `eval/run.ps1` | 사람이 작성·승인. 마지막 줄에 `metric=<숫자>` 출력. `guard.ps1` 봉인 대상 (`eval/run.log` 제외) |
| `sources.md` | `## S-` / `## D-` / `## E-` / `## A-` 근거 항목 |
| `hypotheses.md` | `H-001` 형식 가설 목록. 상태 `queued` → `done` |
| `subject/` | worker 가 수정 대상으로 지정된 파일만 편집. 초기값 `subject/target.txt` |
| `results.tsv` | `hyp_id`, `commit`, `metric`, `status`, `note` 원장. 스크립트가 기록 |
| `log.jsonl` | `ts`, `hyp_id`, `metric`, `status`, `harness` JSON Lines. 스크립트가 기록 |
| `.guard.sha256` | `guard.ps1` 봉인 매니페스트 |
| `autopilot.md` | autopilot 기본값·종료 조건 설정 |
| `.autopilot` | 빈 파일 토글. 있을 때만 autopilot 동작 |
| `.autopilot.log` | autopilot 결정·알림 append-only 로그 |
| `.scout-limit-opened` | 내부 자료(`D-`/`E-`/`A-`) 모드 게이트. 사용자가 직접 생성 |
| `.autopilot-deadline` / `.autopilot-converge` | autopilot 종료 조건 파일 |

## 에이전트

`.opencode/agent/` 에 정의되어 있다. 모델은 모두 `MiniMax/MiniMax-M3`.

| 이름 | 역할 | 웹 도구 | bash | 쓰기 |
|---|---|---|---|---|
| `rl-lead` | 진행자. 사용자는 이것만 호출 | X | O | O |
| `rl-scout` | 웹/내부 근거 수집, 텍스트만 반환 | O (`webfetch`, `websearch`) | X | X |
| `rl-worker` | 가설 하나 실행 (수정 대상만 편집) | X | O | O |
| `rl-verifier` | 원장·규약 위반 점검, 읽기 전용 | X | X | X |

bash 와 웹 도구는 같은 에이전트에 함께 있지 않다.

## 저장소 구조

```
.opencode/agent/      rl-lead, rl-scout, rl-worker, rl-verifier
rl/                   하네스 스크립트 (VERSION 0.1.0)
  accept.ps1          채택/폐기 판정, 원장 기록, git 커밋·되돌리기
  round.ps1           eval 실행 → metric 추출 → accept.ps1 호출
  next.ps1            다음 ACTION 결정 (메시지: rl/messages/ko.json)
  guard.ps1           보호 파일 봉인·검증
  init-experiment.ps1 실험 디렉터리 생성
  log-append.ps1      log.jsonl append
  autopilot-log.ps1   .autopilot.log append
  templates/          program.md, hypotheses.md, autopilot.md, run.ps1.tpl
experiments/demo/     하네스 동작 확인용 데모 실험 (metric 10 → 4)
opencode.jsonc        OpenCode 모델·bash 권한 설정
subject/              실험 대상 데이터 (output.txt, log/, log-sub/)
01-04-16-corrupt-success-classifier/           harness-core-research 에서 복사한 리서치 문서 (2026-09-10, commit 2360138)
16-04-06-long-horizon-cross-domain-benchmark/  같은 출처에서 복사한 리서치 문서
12-04-08-semantic-fusion-bisimulation/        별도 git 저장소(gitlink)로 분리된 항목
zaichyk2026.pdf / zaichyk2026.txt / zaichyk_full.txt  Semantic Fusion 논문(arXiv:2601.12580v1) PDF·텍스트
```

## 요구사항 / 주의사항

- Windows PowerShell, git, OpenCode 가 필요하다. 스크립트는 모두 `.ps1` 이며 에이전트 지시에서는 `powershell -NoProfile -ExecutionPolicy Bypass -File ...` 로 실행한다.
- `opencode.jsonc` 는 모델을 `MiniMax/MiniMax-M3` 로 지정하고, bash 는 `powershell*rl/*.ps1*`, `opencode run --agent rl-scout*`, `opencode run --agent rl-verifier*`, `git status*`, `git log*`, `git diff*`, `git add*`, `git commit*` 만 허용하며 나머지는 `ask` 로 둔다.
- `accept.ps1` 은 실험 디렉터리에서 `git add -A`, `git commit`, 폐기 시 `git reset --hard HEAD` 를 실행한다. 실험은 git 작업 트리 안에 있어야 하며, 폐기 시 같은 작업 트리의 커밋되지 않은 변경이 함께 사라질 수 있다.
- `.gitattributes` 의 `* -text` 는 `guard.ps1` 해시가 줄바꿈 정규화로 깨지지 않게 하기 위한 설정이다. 그대로 유지한다.
- `eval/run.ps1` 이 `# TEMPLATE` 상태이면 `next.ps1` 이 계속 `DRAFT_EVAL` 을 반환하므로, 실제 채점기를 작성하고 `guard.ps1 -Seal` 로 봉인해야 한다.
- `rl/` 은 worker 가 수정하지 않는 것이 규약이다. `program.md` 와 `eval/` 을 수정하면 다음 라운드에서 `TAMPERED` 로 실패한다.
- `12-04-08-semantic-fusion-bisimulation/` 은 별도 git 저장소로 분리되어 `.gitignore` 에서 제외된다.
