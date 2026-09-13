# INTERNAL BACKLOG — sf-bisim-local-verifier v0.2+

> 2026-09-14 작성. 적대 검증 + 우선순위 재평가에서 도출된 **자신이 직접 처리 가능한 결함 인벤토리**.
> v0.1 의 4/4 ACCEPT 결과는 critical self-failure (A1) 로 인해 신뢰할 수 없으므로, 본 backlog 해소가 v0.2 의 전제.
> 외부 의존 / 제3자 결정이 필요한 항목은 `EXTERNAL_DEPENDENCIES.md` 참조.

## 0. 메타 규약 (Meta Convention)

- **ID**: `A#` 는 적대 검증 probe 에서 노출된 결함. `숫자.숫자` (예: `1.3`) 는 이전 12개 리스트 응답의 결함 ID. `#` 하나 (예: `A1`) 와 `#A1` 혼용.
- **Tier**: 🔴 P0 / 🟠 P1 / 🟡 P2 / 🟢 P3 / ⚪ P4. 기준은 이전 답변 참조.
- **수용 기준 (Acceptance)**: "어떤 검증을 통과하면 고장이라고 볼 수 없는가" 의 객관적 신호.
- **구현 위치**: 가능한 한 file:line 으로 명시.
- **의존성**: 먼저 해결해야 하는 다른 ID.
- **순서**: 같은 Tier 내에서도 의존성 그래프 순서를 따름.

## 1. Tier 🔴 P0 — v0.2 blocker

### A1 — Get-AllowedKey out-of-bounds

- **결함 설명**: `subject/run.ps1` 의 `Get-AllowedKey -idx $i` 가 `$validEt[[Math]::Floor($i / 2)]` 인데, `$i >= 5` 일 때 `$validEt[3]` 이상이 out-of-bounds. PowerShell 에서 missing element 는 `$null` 반환 → `$prop.etype = ''`. 6번째 agent 부터 key.et 가 빈 문자열.
- **영향/공격 시나리오**: 표준 10-agent 시뮬에서 a6-a9 4 agent 가 빈 key 로 emit. 빈 key 는 다른 어떤 key 와도 절대 안 겹침 (hash collision 도 빈 string 끼리만). 따라서 4 agent 가 끼어 있어도 **disjointness 가 trivial 하게 만족** → Zaichyk 정리가 아닌 trivial disjointness 측정.
- **증거**: `experiments/sf-bisim-local-verifier/subject/probe-3-scale.ps1` 출력.
- **구현 위치**: `experiments/sf-bisim-local-verifier/subject/run.ps1` L39-43.
- **수용 기준**:
  1. `$N=12, Runs=10` 일 때 12개 agent 모두 non-empty `etype`/`color`/`status` 받음.
  2. `$N=6` 일 때 한 key 에 2 agent 가 겹치지 않음 (또는 의도적 겹침이 metric 에 반영됨).
- **구현 힌트**:
  ```powershell
  # 현재 (잘못):
  $etype = $validEt[[Math]::Floor($idx / 2)]
  # 수정안:
  $etype = $validEt[$idx % $validEt.Count]
  $color = $validColor[($idx -band 1)]
  # 또는 N 을 받아서 wrapping 결정
  ```
  단점: wrapping 자체의 의미를 문서화해야 함. Zaichyk 의 key disjointness 와 어떻게 매핑되는지 별도 정리.
- **우선순위 사유**: 다른 모든 fix 의 기준 환경이 깨져 있어, 이것을 안 고치면 v0.2 검정 전부 무효.
- **의존성**: 없음 (P0 의 첫 번째).

### A5 — 외부 failure mode on/off 인터페이스

- **결함 설명**: `$isFailure = ($run % 2) -eq 1` 하드코딩. 라이브러리 사용자가 failure injection 을 외부에서 trigger 못 함. 호출자는 `-ForceFailure`, `-ForceClean` 또는 `-FailureRunPattern ` 같은 인터페이스가 없음.
- **영향/공격 시나리오**: 표준 라이브러리화 시 사용자가 "이번엔 모두 clean" 또는 "이번엔 모두 failure" 를 평가 못 함. 결과 재현 불가.
- **구현 위치**: `subject/run.ps1` L68-72.
- **수용 기준**:
  1. `-FailureMode 'clean' | 'failure' | 'alternating' | 'all-failure'` parameter 존재.
  2. 호출자가 외부에서 failure 를 끄면 clean_hold_rate 가 올라감 (확인 가능).
  3. eval 의 metric 정의도 failure mode 결정과 일관.
- **구현 힌트**:
  ```powershell
  param([ValidateSet('clean','failure','alternating','all-failure')][string]$FailureMode = 'alternating')
  for ($run = 0; $run -lt $Runs; $run++) {
      $isFailure = switch ($FailureMode) {
          'clean' { $false }
          'failure' { $true }
          'alternating' { ($run % 2) -eq 1 }
          'all-failure' { $true }   # actually "all-failure" 는 clean/metric 0
      }
  }
  ```
  eval 도 변경 필요: failure_run_total 을 sim 의 출력에서 가져오지 말고, eval 자체에서 분류 또는 별도 flag.
- **우선순위 사유**: failure mode 라이브러리 사용의 핵심. 없으면 표준으로서 동작 불가.
- **의존성**: 없음.

### A7 — §5.6 Liveness 0 검증

- **결함 설명**: Zaichyk §5.6 "Slice Convergence: Once no new updates are committed after time t0 ... agents' slices converge to their final global projections in finite time". 우리는 시간 / tick 별 convergence 측정 없음. boolean placeholder 만.
- **영향/공격 시나리오**: 표준의 safety/liveness 두 축 중 liveness 가 측정 안 됨. safety 만 나오면 미완.
- **구현 위치**: `subject/run.ps1` L132-145 (final invariant check) 와 output schema.
- **수용 기준**:
  1. subject output.txt 에 `convergence_tick` 필드 추가 (마지막 non-trivial update 가 끝난 tick).
  2. eval 이 `aux_liveness = convergence_tick / Ticks` (in [0,1], 0 = 미수렴, 1 = 즉시 수렴) 출력.
  3. failure mode 에서는 convergence 안 일어남 → aux_liveness = NaN 또는 정의된 sentinel.
- **구현 힌트**:
  ```powershell
  $lastUpdateTick = -1
  for ($tick ...) {
      if (some proposal accepted to globalMem) { $lastUpdateTick = $tick }
  }
  # run 끝나면 output 에
  "convergence_tick=$lastUpdateTick"
  ```
  Zaichyk 의 "finitely" 정량화 어려우나, 우리는 empirical "어느 tick 까지 update 가 있었나" 로 proxy 측정.
- **우선순위 사유**: 표준의 한 축. safety 만 갖는 표준은 liveness 무시 리스크.
- **의존성**: 없음 (단, A5 에 의존 가능 — failure mode 가 깨지면 liveness 도 안 옴).

### A2 — Replay attack 무방비

- **결함 설명**: sig = SHA256(agent|key|status|tick). nonce / seq 없음. **같은 input → 같은 sig**. 동일 proposal 재발송 시 글로벌 invariant 통과.
- **영향/공격 시나리오**: attacker 가 과거 log 를 replay 하면 verifier 가 "valid" 로 받음. 부인 불가성 없음.
- **증거**: `experiments/sf-bisim-local-verifier/subject/probe-multi-prop.ps1` 출력 ("same-input sig ... 42a3c16b vs 42a3c16b equal=True").
- **구현 위치**: `subject/run.ps1` L52-56 (`Get-Signature`).
- **수용 기준**:
  1. 동일 (agent, key, status) 가 두 tick 에서 emit 되어도 sig 가 다름.
  2. 같은 tick 에서 동일 input 두 번 emit → 두 sig 의 차이를 외부에서 검증 가능 (내부 nonce 가 unique 보장).
- **구현 힌트**:
  ```powershell
  # SHA256 입력에 monotonic tick counter 또는 global nonce 추가
  # 또는 monotonic per-agent seq 추가
  $s = "$agentId|$key|nonce=$($globalNonce[$agentId])|tick=$tick"
  $globalNonce[$agentId]++
  ```
  단, nonce 재사용 시 replay 다시 가능 → nonce 도 unique 해야 함. Zaichyk §5.7 의 causal isolation 과 결합.
- **우선순위 사유**: audit log 무결성의 기본. replay 가능 → regulatory evidence 무력화.
- **의존성**: A3 (sig 길이) 와 함께 작업.

### A3 — 32-bit sig birthday collision

- **결함 설명**: sig = SHA-256 의 4 byte prefix = 32-bit. birthday bound ~2^16 = 65,536. 실증: 100K random proposals 중 62,761번째에서 collision.
- **영향/공격 시나리오**: production 누적 log (수만 ~ 수십만 proposals) 에서 collision 사실상 확정. 서로 다른 두 proposal 이 같은 sig → verifier 가 "같은 proposal 의 replay" 로 오인.
- **증거**: `experiments/sf-bisim-local-verifier/subject/probe-2-birthday.ps1` 출력.
- **구현 위치**: `subject/run.ps1` L52-56 (sig 길이 절단).
- **수용 기준**:
  1. 8 byte (64-bit) 이상 → birthday bound 2^32 = 4G 까지 안전.
  2. 더 나음: Ed25519 또는 SHA-512 전체 사용.
  3. 1M random proposals 내 collision 0건.
- **구현 힌트**:
  ```powershell
  # 변경:
  return [BitConverter]::ToString($hash[0..7]).Replace('-','').ToLower()  # 64-bit
  # 또는 Ed25519 로 교체:
  # Ed25519 public/private keypair 도입. agent_id → public key 등록.
  ```
  단 64-bit 만으로 충분하지 않음 (32-bit → 64-bit 도 birthday 4G). Ed25519 또는 HMAC-SHA-256 권장 (A4 와 통합).
- **우선순위 사유**: 실전 운영 시간으로 곱해져도 collision 위험. audit log 무결성.
- **의존성**: A4 와 통합 권장 (둘 다 crypto 강화).

## 2. Tier 🟠 P1 — production 24h 내 발생 가능 / 도입 전 필수

### A4 — HMAC 부재 / sig 위조 가능

- **결함 설명**: raw SHA-256 사용. secret key 부재 → 누구나 sig 계산 가능 = 누구나 proposal 변조 가능.
- **영향/공격 시나리오**: attacker 가 임의 proposal 의 sig 를 직접 계산해 globalMem 에 추가 가능. 위조된 log 가 verifier 통과.
- **구현 위치**: `subject/run.ps1` L82 (signature 사용처) + L52-56 (sig 생성).
- **수용 기준**:
  1. secret key 없이는 valid sig 생성 불가.
  2. secret key 유출 시에도 key rotation 가능 (별도 ID 별도 처리).
- **구현 힌트**:
  ```powershell
  # SHA-256 → HMAC-SHA-256 (RFC 2104)
  $hmac = New-Object System.Security.Cryptography.HMACSHA256
  $hmac.Key = $env:SF_BISIM_SECRET   # 또는 config
  $bytes = $hmac.ComputeHash([Text.Encoding]::UTF8.GetBytes($s))
  ```
  주의: secret 을 어디 저장할지가 별도 보안 정책 영역 (env var, vault, KMS). 본 항목은 sig 생성 메커니즘만 다룸.
- **우선순위 사유**: 기본적인 cryptographic authentication.
- **의존성**: A2, A3 (sig 자체 강화).

### 4.11 — Fail-open 기본

- **결함 설명**: 우리 sim 의 default 가 fail-open (sig fail 이 그대로 globalMem 에 add 안 되지만, mode 가 "건너뛰기" 임 — 제안 자체가 silently drop 됨). fail-closed 모드가 없음.
- **영향/공격 시나리오**: regulatory 요구 (예: EU AI Act Art. 14 human oversight) 하에서 fail-closed 정책 필요. 사용자가 정책 선택 못 함.
- **구현 위치**: `subject/run.ps1` L122 (CommProb gate 직후).
- **수용 기준**:
  1. `-FailMode 'open' | 'closed' | 'panic'` parameter 존재.
  2. fail-closed 시 sig/slice/onto 검증 실패 시 metric 출력 0 (reject) 가 아닌 run abort.
  3. eval 이 fail-closed abort 를 별도 exit code 로 표시 (예: exit 5).
- **구현 힌트**:
  ```powershell
  $FailClosed = $FailMode -eq 'closed'
  if ($signatureInvalid -or $sliceViolated) {
      if ($FailClosed) {
          Write-Output 'ABORT: invariant violation'
          exit 5
      }
      continue   # default fail-open
  }
  ```
- **우선순위 사유**: fail-open 은 "silent failure" 의 한 형태. 어떤 환경에선 catastrophic.
- **의존성**: A4 (HMAC 검증 후 fail-closed 작동).

### 4.6 — Audit log 위조 가능

- **결함 설명**: subject/output.txt 가 plain text. log 자체 위조 가능.
- **영향/공격 시나리오**: adversary 가 verifier 통과하는 가짜 log 작성. regulatory evidence 무효.
- **구현 위치**: `experiments/sf-bisim-local-verifier/subject/run.ps1` L132-138 (WriteAllText).
- **수용 기준**:
  1. log 가 signed envelope (cat13 참조).
  2. external verifier 가 위조 탐지 가능.
- **구현 힌트**: cat13 의 signed envelope spec 사용. 또는 일단 HMAC append 만 (v0.3).
- **우선순위 사유**: audit log 의 무결성이 곧 시스템 신뢰.
- **의존성**: A4 + cat13 통합.

### 4.7 — Append-only 보장 부재

- **결함 설명**: output.txt 가 매 round 마다 overwrite 됨. 이전 run 의 결과 손실 가능.
- **영향/공격 시나리오**: attacker 가 최근 log 만 남기고 이전 log 삭제. 또는 운영자가 실수로 overwrite.
- **구현 위치**: subject output writer + round.ps1 호출자.
- **수용 기준**:
  1. 매 round 가 별도 파일 (예: `output-run-001.txt`).
  2. 또는 Merkle chain 으로 이전 hash 연결.
- **구현 힌트**:
  ```powershell
  $prevHash = if (Test-Path '.lasthash') { Get-Content '.lasthash' } else { 'genesis' }
  $currHash = SHA256($prevHash + $content)
  Set-Content '.lasthash' $currHash -Append
  ```
- **우선순위 사유**: tamper-evident storage 의 기본.
- **의존성**: A4 (sign each Merkle link).

## 3. Tier 🟡 P2 — 베타 전 필요 (scale-up / edge case)

### 1.11 — PowerShell 5.1 종속

- **결함 설명**: Windows PowerShell 5.1 만 검증. Linux / macOS PS 7+, PowerShell Core, 다른 shell 미검증. 우리 eval 의 `Get-Content -Encoding UTF8` 등은 PS 7+ 와 호환되지만 `[System.Security.Cryptography.SHA256]` 등의 클래스 접근 차이 가능.
- **영향/공격 시나리오**: cross-platform 사용자가 우리 sim 을 다른 OS 에서 못 돌림. 또는 PS 7+ 에서 다른 출력 → false negative 위험.
- **구현 위치**: 전체.
- **수용 기준**:
  1. macOS PS 7.5+ 실행 시 동일 output.txt 생성.
  2. Linux PS Core 실행 시 동일.
  3. cross-platform 시 hash byte order 동일.
- **구현 힌트**: PowerShell 클래스 호출 (`.NET Framework` → `.NET Standard`) 차이 점검. `[Convert]::ToHexString` 사용 고려.
- **우선순위 사유**: 우리 환경 종속.
- **의존성**: 없음.

### A6 — Per-tick monotonicity 부재

- **결함 설명**: `subject/run.ps1` 가 매 tick 마다 commit 된 후 global invariant check 안 함. 중간에 invariant 깨진 상태가 잠시 있어도 run 끝에 valid 면 통과.
- **영향/공격 시나리오**: transient invalid state 가 production 에서 일어났는데 log 에는 안 잡힘. Zaichyk §5.2 ("all global states satisfy O ⊢ M(t)") 위배.
- **구현 위치**: `subject/run.ps1` L106-119 (per-tick accept 로직) 와 L132 (run-end check).
- **수용 기준**:
  1. 매 tick 끝에서 global invariant violated 면 즉시 run 종료 또는 `aux_monotonicity_violated=<count>` 출력.
  2. monotonic 한 run 만 `clean_hold_rate` 에 반영.
- **구현 힌트**:
  ```powershell
  for ($tick ...) {
      # ... existing logic ...
      # Per-tick check
      $perTickHeld = $true
      foreach ($m in $globalMem) { if (-not (Is-Conformant $m)) { $perTickHeld = $false; break } }
      if (-not $perTickHeld) { $monotonicityViolations++ }
  }
  ```
- **우선순위 사유**: Zaichyk §5.2 의 직접 위반.
- **의존성**: 없음.

### 2.8 — §5.8/5.9 Bounded Comm 미검증 (scalability)

- **결함 설명**: Zaichyk §5.8 "Communication cost per update is Θ(d) where d = number of agents whose slices intersect the update's entities". 우리 sim 의 throughput 미측정.
- **영향/공격 시나리오**: scale-up 시 (250 → 1000 → 10K agent) 통신 비용 선형이 아닌 quadratic 발각 가능. standard 가 그러면 깨짐.
- **구현 위치**: 별도 benchmark 스크립트.
- **수용 기준**:
  1. N=10/100/1000 에서 proposal 당 평균 통신 단위 측정.
  2. Θ(d) vs Θ(N²) 식별.
- **구현 힌트**: 단순히 counter 증가시키면서 측정 가능.
- **우선순위 사유**: scalability 확인 없이는 production 불가.
- **의존성**: 1.3 (N>10 지원).

### 3.1 — Wall-clock vs NTP / leap second

- **결함 설명**: 우리는 tick = local counter. 진짜 환경의 NTP skew, leap second 발생 시뮬레이션 없음.
- **영향/공격 시나리오**: 분산 환경에서 agent 간 clock drift 가 tick 차이로 오인될 수 있음. false positive 또는 false negative.
- **구현 위치**: `subject/run.ps1` tick 생성 (L82-100).
- **수용 기준**:
  1. 인위적 clock drift 주입 가능 (`-NtpOffsetMs 50` 등).
  2. drift 가 metric 에 영향.
- **구현 힌트**: tick 별로 +offset 추가 또는 random skew.
- **우선순위 사유**: 분산 시스템의 기본 가정.
- **의존성**: A5 (failure mode 의 일부).

### 3.5 — Synthetic agent_id uniqueness 테스트

- **결함 설명**: agent_id ("a0", "a1"...) 의 unique 성 미검증. 두 agent 가 같은 id 로 setup 가능 (현재 sim code 는 보장하지만 명시적 test 없음).
- **영향/공격 시나리오**: real system 에서는 agent_id = DID (decentralized identifier) or X.500 name. 충돌 가능.
- **구현 위치**: subject/eval 의 agent loop.
- **수용 기준**:
  1. agent_id uniqueness 가 명시적 invariant.
  2. 중복 시 metric 보정 또는 abort.
- **구현 힌트**: agent set 생성 후 assert distinct.
- **우선순위 사유**: 공격 표면.
- **의존성**: 없음.

### 10.1 — 시각화 부재

- **결함 설명**: metric 만 정수 출력. 어느 run 이 깨졌는지 시각 안됨.
- **영향/공격 시나리오**: 운영자가 "왜 metric=0 인가" 즉시 인지 어려움.
- **구현 위치**: 별도 viz script (예: `experiments/sf-bisim-local-verifier/scripts/visualize.ps1`).
- **수용 기준**:
  1. run 별 heatmap 출력.
  2. failure 시점 marking.
- **구현 힌트**: PS 5.1 ASCII art 또는 별도 Python viz (matplotlib). 외부 의존 줄이려면 PS 만.
- **우선순위 사유**: UX.
- **의존성**: A6 (per-tick check) 가 있어야 viz 도 의미있음.

### 10.2 — Verbose error mode

- **결함 설명**: eval 메시지 단편. run 왜 깨졌는지 설명 부재.
- **영향/공격 시나리오**: 사용자 디버깅 시간 증가.
- **구현 위치**: `experiments/sf-bisim-local-verifier/eval/run.ps1`.
- **수용 기준**:
  1. `-Verbose` parameter.
  2. 실패 시 어떤 tick 에서 무엇이 일어났는지 출력.
- **구현 힌트**: 별도 log file path 를 subject 가 emit.
- **우선순위 사유**: UX.
- **의존성**: 없음.

## 4. Tier 🟢 P3 — v1.x 이후 (백로그)

### 1.10 (A14) — failure_run_total=0 일 때 metric 의미

- **결함 설명**: failure mode 가 0 회 일 때 eval 의 aux2 = 0 (no failure tested) 인데, metric 이 1.0 나와서 "perfect" 오인.
- **영향**: 사용자 metric 해석 오류.
- **구현 위치**: `experiments/sf-bisim-local-verifier/eval/run.ps1` auxFail 계산.
- **수용 기준**: `failure_run_total=0` 일 때 `metric=NaN` 또는 0 + 별도 log "no failure tested".
- **구현 힌트**: explicit check + warning emit.

### A13 — RNG state 공유 across runs

- **결함 설명**: `$rand` 한 번만 seed. run 간 독립성 미보장.
- **영향/공격 시나리오**: 동일 seed → 동일 결과. **장점**: reproducibility. **단점**: cross-run variance 측정 불가.
- **구현 위치**: `subject/run.ps1` L31.
- **수용 기준**: `-IndependentSeeds` parameter.

### A12 — status=alert 한 번도 생성 안 됨

- **결함 설명**: Get-AllowedKey 가 status='ok' 고정. 'alert' 가 valid status 임에도 0% 생성.
- **영향/공격 시나리오**: status 차이로 collision (A9) 검증 불가. coverage 부족.
- **구현 위치**: `subject/run.ps1` L39 (`Get-AllowedKey`).
- **수용 기준**: alert 발생 비율 ~40% (Zaichyk 기본 config `bad_update` 분포 참고).

### 1.14 — replay 가이드 / README 부족

- **결함 설명**: 새로 받는 사람이 어떻게 reproduce 하는지 명확하지 않음.
- **수용 기준**: `experiments/sf-bisim-local-verifier/README.md` 신규.

### 1.12 — UTF-8 LF 종속

- **수용 기준**: cross-platform UTF-8 검증 (macOS / Linux).

### 1.13 — tick=0 edge case

- **수용 기준**: tick=0 일 때 sig unique 명시.

### 3.4 — Crash recovery state replay

- **수용 기준**: crash → restart → 동일 결과.

### 3.9 — Network packet loss vs message loss

- **수용 기준**: 두 손실 모드 시뮬레이션.

### 3.10 — Vector clock 미구현

- **수용 기준**: Lamport/VC 로 concurrent proposal ordering.

### 3.8 — Backpressure / queue depth

- **수용 기준**: 큐 깊이 메트릭.

### 4.12 — Replay nonce (A2 와 통합)

- **수용 기준**: A2 통합.

### 4.13 — Privilege escalation

- **결함 설명**: 어떤 agent 가 슬라이스 밖 key 시도해도 sim 코드 자체에서만 거부. 실제 환경에선 직접 globalMem 에 쓰는 공격 가능.
- **수용 기준**: 메모리 보호 (chroot / namespace / capability).

### 4.14 — Side-channel: timing

- **수용 기준**: constant-time verify.

### 4.15 — Hash PQC

- **결함 설명**: SHA-256 가정. 양자컴퓨팅 resistance 미고려.
- **수용 기준**: NIST PQC 양자 안전 해시 (예: SHA-3 또는 SPHINCS+) 사용.
- **구현 힌트**: .NET 의 SHA3 지원 점검.

### 5.3 — Wire format version field

- **수용 기준**: output schema 에 `version` 필드.

### 5.4 — 다른 timestamp / encoding (UTF-16 BOM 등)

- **수용 기준**: UTF-8/BE/LE 모두 일치 output.

### 5.5 — Cross-org trust

- **수용 기준**: multi-org 시 agent_id → org 매핑.

### 5.6 — Cross-boundary trace

- **수용 기준**: harness 출처 tag.

### 8.3 — Streaming output

- **수용 기준**: LLM token stream 단위 tick.

### 9.1 — Signature 비용 측정

- **수용 기준**: 250 agent × 30 tick benchmark.

### 9.2 — Ontology O(n) scan

- **수용 기준**: hashset 변환.

### 9.3 — Global invariant O(n)

- **수용 기준**: 100K entries 처리 시간 측정.

### 9.5 — CPU vs I/O

- **수용 기준**: PS hash 함수 호출 overhead 측정.

### 9.6 — Cold start cost

- **수용 기준**: RNG seed 시간 측정.

### 10.3-10.8 — UX / observability

- **수용 기준**: 각 항목별 doc 또는 tool.

### 12.3 — 한국어 / 일본어 / 중국어 검색

- **수용 기준**: librarian 으로 다른 언어 자료 확보.

### 12.4 — PS 외 동일 결과 (Python / Bash)

- **수용 기준**: 동일 metric 출력.

## 5. Tier ⚪ P4 — 별도 평가 필요

### 2.2 — §5.13 slice vs key disjointness 정수학적 동치

- **수용 기준**: formal proof 또는 academic peer review.
- **외부 의존 아님** — formal method specialist 가 우리 팀 내부에 있으면 가능.
- **현재 의존**: 없음 (스킬만 있으면 됨).

---

## 우선순위 처리 순서 (Dependencies)

```
A1 → (A6, A7, A8, ...)  ← base environment fix
A5 → A6, A7            ← failure mode control
A2+A3+A4 → A6 (verify liveness sig)
4.11 → A4 done
4.6 + 4.7 → A4 done   ← signed log
1.11 → independent     ← cross-platform
2.8 → A1 done          ← uses N>10
3.1 → A5 done          ← uses failure mode framework
```

**권장 진행 순서**: **A1 → A5 → A4 → A2 + A3 → A7 → A6 → 4.11 → 4.6 + 4.7 → 1.11 → 2.8 → 3.1 → 3.5 → 10.1 → 10.2 → P3 → P4**

이 순서를 따르면 한 라운드 = 한 결함 fix → round.ps1 실행 → ACCEPT 후 다음. rl-lead 프로토콜과 호환됩니다.
