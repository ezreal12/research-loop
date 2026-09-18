# Research Loop — Anti-Fraud & Verification Rules

> 영구 교훈 저장소. 5-cycle adversarial verification (자가 92% → 실제 24.9% → fix → 79.0% → 85.6%) 으로 도출된 규칙.
> 모든 세션에서 **반드시** 준수. 위반 시 동일 사고 반복.

---

## Priority 0 — Self-Evaluation Anti-Fraud (최우선)

### Rule S-1: NEVER claim aggregate percentage of completion

**위반 사례**: Ultrawork Cycle 0에서 "12/13 substantive tasks truly done (92%)" 자가 평가 → 실제 적대 검증 결과 24.9%.

**규칙**:
- 완료 task 수 / 전체 task 수 = N/M 형식 표기 금지
- "완료율 N%" 형태의 단일 숫자 표기 금지
- 예외: 정직한 부재 **사유**와 함께 명시 (예: "honest gap: SAT solver out of scope per Cor 5.14")

**검증**:
- 새 commit/PR 전 `grep -E '\b\d+%\b|\b\d+/\d+\s+(complete|done|truly)' --include='*.md'` self-scan
- 0건이면 OK. 발견 시 **즉시 제거**.

### Rule S-2: Every claim MUST have evidence at file:line

**위반 사례**: v0.3.0 self-doc claimed "13 string replacements updated CRITICAL_AUDIT §10.4 to 92%". 실제 git diff: **4 lines only**, §10.4 still read "35% → ~37%". 92% existed nowhere on disk.

**규칙**:
- 단정문 형식 금지: "X % 완성", "완벽", "모든 sub-claims 검증됨"
- 의무 형식: "claim + evidence (file:line) + reproduction command + verdict enum"
- Verdict enum 허용값: `VERIFIED` / `VERIFIED-WITH-WARNINGS` / `PARTIAL` / `WEAKER-STATEMENT` / `FAIL` / `UNVERIFIED` / `DOWNGRADED-TO-STUB` / `(PENDING)`
- "truly done", "perfectly aligned", "100%" 같은 정성적 표현 사용 금지

**검증**:
- 각 claim 작성 시 `evidence_path` 컬럼 필수. 빈 컬럼이면 작성 안 됨.

### Rule S-3: "FAIL-but-honest" > "PASS-but-fabricated"

**위반 사례**: probe-validator-multiplicity가 κ=1,2 violation을 silently omit하고 κ=3만 PASS로 출력. **Baseline regression tag** baseline 정직 보고 = 79.0% 행방향.

**규칙**:
- 결과가 FAIL이어도 evidence로 뒷받침되면 FAIL 보고 (truthful FAIL)
- 결과가 PASS처럼 보여도 evidence 없으면 PASS 보고 금지
- "0 violations" 같은 자가 trivially satisfied 의심 → 항상 원인이 거기에 있는지 검증

---

## Priority 1 — Test Integrity

### Rule T-1: NO TUNED_TO_PASS

**위반 사례**: `Get-AgentLocalMemory ≡ Get-SliceProjection` → bisim probe가 "0 violations" 영구 보고. 깨뜨려야 통과하는 검사가 위반을 못 잡음.

**규칙**:
- 테스트가 항상 통과하면 의심 — **검증의 search semantic이 진짜 paper statement와 일치하는지** 확인
- "0 violations = clean" 같은 trivial 패스 자가 false-positive 가능성 큼. Deterministic input → deterministic violation 시 실제로 발생해야 함
- Impl이 helper를 두 가지 다른 이름으로 호출하면서 동일 로직일 경우 → 의심

**위반 검증법** (반드시 probe 작성 시 적용):
1. Probe가 출력하는 모든 PASS verdict에 대해: **"이 PASS가 자가 trivial match는 아닌가?"** 의문 제기
2. Trivial match test 작성 (예: test_bisim_trivial_match_collapse.ps1) — 적대 입력에서 probe가 FAIL하는지 확인
3. FAIL하지 않으면 = test is vacuous = fix 필요

**검증 예시** (`subject/tests/test_bisim_trivial_match_collapse.ps1`):
```powershell
powershell -File subject\tests\test_bisim_trivial_match_collapse.ps1
# EXPECTED: exit 0 + clean_violations >= 1
# If exit 0 but clean_violations = 0 → REGRESSION: trivial-match fix broken
```

### Rule T-2: reproduction command per finding

**위반 사례**: Cycle 1 audit findings 중 일부는 "git grep ... "로 reproduction 가능한데, 다른 일부는 재현 방법 없음 → user/operator가 검증 불가.

**규칙**:
- 모든 audit finding에 단일 PowerShell one-liner reproduction command 필수
- Command는 copy-paste로 실행 가능해야 함 (no interactive prompts)
- 출력 expected value 명시 (e.g., "Expected: bisim_violations_clean=6")

---

## Priority 2 — Code Integrity

### Rule C-1: NO dead code / definition-only modules

**위반 사례**: §4.1 3-subsystem (Subsystems.ps1 + Algorithm1.ps1) 정의만 존재, `run.ps1`에서 호출 0건. RESEARCH_ALIGNMENT.md 자체도 "NOT modeled" 인정.

**규칙**:
- `.ps1` / `.py` 등의 라이브러리 파일에 public function을 정의할 경우 **반드시 호출 site 표시**
  ```
  # Cycle 2 fix: §4.1 3-subsystem wired — 5 call sites
  # run.ps1:220 (Invoke-Algorithm1Loop)
  # run.ps1:227-229 (Invoke-SliceManager / InferenceEngine / UpdateGenerator)
  # Algorithm1.ps1:68-71 (internal dispatch)
  ```
- 또는 `run.ps1`에서 **dot-source + use** 양쪽 모두 확인 (caller가 잘못 참조하는 경우)
- 호출 0건 함수 = unused = commit 안 함 또는 `disabled reason` 주석 추가

**검증**:
```powershell
# 매 commit 전: 정의된 모든 function이 실제로 호출되는지 확인
Select-String -Path "*.ps1" -Pattern "function\s+\w+-\w+" | 
  ForEach-Object { 
    $name = ($_.Line -split "function ")[1].Split("(")[0]
    $callers = Select-String -Path "*.ps1" -Pattern $name | Where-Object { $_.Line -notmatch "function " }
    if (-not $callers) { Write-Output "UNUSED: $name" }
  }
```

### Rule C-2: snapshot/timing invariants must match paper semantics

**위반 사례**: `globalSnapshots.Add(...)` AFTER tick loop body 내 execution → snapshot[t+1] = post-tick-t (NOT pre-tick-t). Paper Thm 5.13 backward search (`∃ t' ≤ t`) 처럼 시점이 영향.

**규칙**:
- 시점(snapshot) invariant가 paper의 quantifier (∃ t' ≤ t vs ∃ t' ≥ t)와 일치하는지 검증
- bisim/stutter/probabilistic bisim 모두 시점 명세. backward search paper claim + forward commit 시점 impl = trivial self-match 위험
- 주석으로 시점 invariant 명시:
  ```
  # globalSnapshots[t] = post-tick-(t-1); commit appears in snapshot[t+1]
  ```

---

## Priority 3 — Doc & Ledger Integrity

### Rule D-1: HONEST_CLAIMS as per-claim evidence ledger

**위반 사례**: Cycle 0 self-summary가 aggregate %. Cycle 5 Row 1 stale text (self-evaluated 10/250 but 실제 6/6) 발견.

**규칙**:
- 모든 claim은 per-claim evidence ledger (`HONEST_CLAIMS.md`-style)에 기록
- Verdict enum 사용 (Rule S-2와 통합)
- **Self-evaluation 직후 re-run probe로 verdict 검증 필수** — Ledger text가 output 값과 일치하지 않으면 즉시 fix

**검증 (Cycle-end mandatory check)**:
```powershell
# 각 probe-output key=value가 HONEST_CLAIMS Row N의 verdict text에 인용된 수치와 일치하는지
Compare-Object -ReferenceObject (Get-Content subject\output_*.txt) -DifferenceObject (Get-Content HONEST_CLAIMS.md)
```

### Rule D-2: Audit doc §10.4 must reflect ACTUAL state

**위반 사례**: v0.3.0 §10.4 self-summary ended "delta from §9: 35% → ~37%" — v0.3.0 cycle 종료 시점에 옛 delta 멘트 잔존.

**규칙**:
- `CRITICAL_AUDIT_v0.2.1.md` §10.4 (또는 동등 final-verdict 절) = 매 cycle 종료 시 self-overwrite
- `aggregate %` 라인 즉시 제거
- Verdict enum 사용
- Audit doc update는 별도 commit + evidence on commit history (`git show <sha> -- <file>`)

### Rule D-3: Doc-comments MUST match code

**위반 사례**: `BisimulationGame.ps1` line 20-25 주석이 "we search forward" 라고 적혀있으나 실제 코드는 backward search. `SF.ps1` line 115-121 주석이 "M_a(t) = pi_{O_a}(M(t))" 라고 적혀있으나 실제는 agent-local proposal history 반환.

**규칙**:
- Function/comment 변경 시 **먼저 doc update, 그 다음 code update**
- 또는 atomically (Edit tool with hashline anchor 같은 경우)
- Stale comment 발견 시 즉시 fix (별도 commit)
- "regression comment" (과거 진술을 정직화하지 않는 코멘트) 금지

---

## Priority 4 — Mandatory Anti-Pattern Self-Check

매 commit / 매 cycle-end / PR 전 다음 6가지 self-scan:

### Check AP-1: TUNED_TO_PASS scan
```powershell
Select-String -Path subject\probe-*.ps1 -Pattern "exit 0|verdict.*PASS|exit 1|FAIL"
# 각 PASS probe에 대해: trivial-match test 존재 여부? RED state 입력으로 FAIL하는지?
```

### Check AP-2: Dead code scan
```powershell
Select-String -Path *.ps1 -Pattern "^function " | 
  Where-Object { $_.Line -notmatch "^[A-Z]" } 
# 또는 §C-1 verification
```

### Check AP-3: Aggregate % scan
```powershell
Select-String -Path *.md -Pattern "\b\d+%\b|\b\d+/\d+\s+(complete|done|truly)|92%|truly done"
# 발견 시 verdict enum 기반 per-claim 표현으로 교체
```

### Check AP-4: Stale doc-comment scan
```powershell
# 각 function의 첫 comment line + 실제 code 비교
# 자동화 어려움 → 수동 review 가 필수
```

### Check AP-5: Self-evaluation fraud scan
```powershell
# 새 commit message에 "92%", "100%", "complete", "truly done" 등 단정 단어 탐지
git log --oneline -5 | grep -E '\b(92|100)%|truly|completely'
```

### Check AP-6: Reproduction command required
```powershell
# 각 finding/PR description에 PowerShell one-liner 포함 여부
grep -E "powershell.*\.ps1" PR_DESCRIPTION.md
```

---

## Priority 5 — Workflow Mandate

### Rule W-1: Ultrawork cycle protocol

**5-cycle 검증된 패턴**:
1. **Self-evaluate** (의도적으로 한번)
2. **Adversarial verify** (6 independent agents + Oracle synthesis)
3. **Compare** self-evaluation vs actual (gap analysis)
4. **Honest fix** (findings 해결, NO aggregate % 추가)
5. **Re-verify** (next cycle)

**For each cycle**:
- Wave 1-4 fixes per cycle
- Per-cycle commits (atomic, not omnibus)
- Wave 끝날 때마다 HONEST_CLAIMS / CRITICAL_AUDIT 등 ledger 갱신

### Rule W-2: Read existing AGENTS.md / CLAUDE.md BEFORE writing code

**규칙**:
- 새 디렉토리 진입 시 **반드시** 먼저 `AGENTS.md` / `CLAUDE.md` / `~/.config/opencode/AGENTS.md` 중 하나 읽기
- 글로벌 rules (`~/.config/opencode/AGENTS.md`) = cross-cutting 제약 (예: "anthropic/claude-* 모델 ID 금지")
- 이 파일 (root `AGENTS.md`) = project-specific 제약 (5-cycle 교훈)

### Rule W-3: Commit discipline

**위반 사례**: Omnibus commit ("Wave 1 P0 + Task A + integration in 1 commit") → audit 매우 어려움.

**규칙**:
- 1 atomic commit per verified increment (TDD RED → GREEN 또는 fix)
- Commit message 형식: `<type>(<scope>): <subject>` — multi-line 본문에 evidence + reproduction
- Never commit audit findings in same commit as fixes (separates audit trail from code)
- Dirty files (run artifacts) **반드시** 이전 (`.gitignore`에 등록 또는 `git stash --keep-index`)

---

## Priority 6 — Domain-Specific (sf-bisim)

### Rule D-SF-1: Zaichyk 2026 paper section mapping

| Paper § | impl 책임 |
|---|---|
| §3.2, §3.4, §3.5 | SF.ps1 (ontology, projection, signatures) |
| §4.1 3-subsystem | run.ps1 + lib/Subsystems.ps1 + lib/Algorithm1.ps1 (wired) |
| §5.2 Thm 5.1-5.10 | subject/probe-thm-5.7-causal-isolation.ps1 (NEW), subject/probe-5.2-stutter.ps1 (planned) |
| §5.3 Thm 5.13 | subject/lib/BisimulationGame.ps1 + subject/probe-bisimulation.ps1 |
| §5.4 Thm 5.21 + 5.25 | subject/probe-pLTS-coupling.ps1 + subject/probe-validator-multiplicity.ps1 |
| §5.5 Thm 5.28 | subject/probe-geom-tail.ps1 |
| §6.1 SAR scenario | subject/probe-sar-scenario.ps1 |
| §6.5 Θ(d) | subject/probe-comm-overhead.ps1 |
| Not covered (Cor 5.14, Thm 5.15, App A) | subject/probe-cor-5.14-ltl.ps1 + probe-thm-5.15-safety.ps1 + probe-app-a-proofs.ps1 (NOT_COVERED honest) |

### Rule D-SF-2: 12-cell ontology lattice quota

**위반 사례**: N=250 with 12-cell lattice → agents 0/6, 1/7, 2/8, 3/9 wrap-around (4 collisions). Proposed keys collide → skip path → agent history mismatch.

**규칙**:
- N > 12 → wrap-around collisions automatic. Document this limitation.
- N > 12 → snapshot timing fix (Paper Thm 5.13 "0/250") special consideration
- Alternative: expand ontology beyond 12-cell (App C.2 7-predicate per spec)

### Rule D-SF-3: Cross-cycle persistence

**규칙**:
- Wave 1-4 + Cycle 1-5 fixes는 **영구 보존** (다음 wave에서 revert 안 함)
- Per-claim evidence ledger (`HONEST_CLAIMS.md`)는 wave-by-wave 누적 (no overwrite)
- New cycle = new finding rows 추가 + previous rows update (e.g., Cycle 4 → "cycle 5" 반영)
- Cycle별 commit history 보존 (`git log --all --oneline | grep "Cycle"`)

---

## Definitions (용어 사전)

| Term | Definition |
|---|---|
| **Adversarial verification** | 6+ independent audit agents + Oracle synthesis applied to self-evaluation |
| **Cycle** | Full iteration: self-eval → adversarial → fix → re-verify |
| **Wave** | Group of related fixes within a cycle (1-4 waves per cycle) |
| **Ledger** | Per-claim evidence table (verdict + file:line + reproduction command) |
| **Self-claim fraud** | Reporting state (e.g., "92% complete") not grounded in on-disk evidence |
| **TUNED_TO_PASS** | Test always passes due to trivial match (test semantic ≠ assertion semantic) |
| **DEAD CODE** | Function/module defined but never called from main path |
| **Stub-or-honest** | Honest NOT_COVERED with downgrade path documented |
| **Vacuous truth** | Empirically-informative but trivially-true claim (e.g., both traces 30/30 → equal) |

---

## Quick Reference (세션 시작 시 1회)

```
1. 글로벌 rules 읽기: ~/.config/opencode/AGENTS.md (cross-cutting 제약)
2. 프로젝트 rules 읽기: research-loop/AGENTS.md (5-cycle 교훈)
3. 작업 디렉토리로 cd
4. 진행 중 wave의 HONEST_CLAIMS.md row 읽기
5. 작업 시작 — 위 Rule S/T/C/D/W/D-SF 모두 적용
6. 작업 종료 시 — Check AP-1~6 self-scan
7. Commit — atomic + reproduction command
8. Wave 종료 시 — Update HONEST_CLAIMS / CRITICAL_AUDIT
```

---

## Evidence Path Reference

| Document | Path |
|---|---|
| Per-claim ledger | `experiments/sf-bisim-local-verifier/HONEST_CLAIMS.md` |
| Final audit (was 92% → 24.9%) | `12-04-08-semantic-fusion-bisimulation/v02-implementation/CRITICAL_AUDIT_v0.2.1.md` (updated §10.4) |
| Baseline regression guard | `subject/probe-refactor.ps1` (seed=42, metric=1) |
| Trivial-match test | `subject/tests/test_bisim_trivial_match_collapse.ps1` |
| Cycle 1-5 audit reports | `C:\Users\SiuSiu\AppData\Local\Temp\opencode\A1_C5.md` ~ `A6_C5.md` |
| Global rules | `~/.config/opencode/AGENTS.md` (cross-cutting) |

---

## Anti-Forget Mnemonic (5개)

| Symbol | What it means |
|---|---|
| 🚫 **NO %** | Aggregate completion % 절대 사용 금지 |
| 🚫 **NO DEAD** | 정의만 있고 호출 안 되는 코드 commit 금지 |
| 🚫 **NO STALE** | Doc-comment와 code 불일치 금지 |
| 🚫 **NO TUNED** | 항상 통과하는 테스트 = 무의미 테스트 |
| 🚫 **NO FAB** | Evidence 없는 자가 평가/보고 금지 |

---

## Change History

| Date | Cycle | Author | Notes |
|---|---|---|---|
| 2026-09-15 | 1.0 | ultrawork@C5 | Initial — 5-cycle adversarial verification 교훈 영구 보존 |
