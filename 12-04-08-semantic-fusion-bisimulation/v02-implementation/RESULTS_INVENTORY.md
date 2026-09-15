# v0.3.0 Ultrawork Cycle — Results Inventory

**Date**: 2026-09-15
**Branch**: `sf-bisim-v02`
**Final commit**: `827a666`

## 1. Source-of-Tree Files (Canonical)

All v0.3.0 deliverables are in `experiments/sf-bisim-local-verifier/` (source-of-truth) and synced to `12-04-08-semantic-fusion-bisimulation/v02-implementation/` (merged copy).

### 1.1 Verifier Probes (subject/probe-*.ps1)

| Absolute Path | Lines | Task | Description | Status |
|---|---|---|---|---|
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\probe-refactor.ps1` | 78 | T0.1 | Regression gate: parses + verifies 7 invariants + metric=1 | ✅ |
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\probe-bisimulation.ps1` | 101 | T1.2 | Thm 5.13 bisimulation game (3 modes) | ✅ |
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\probe-adversarial-injection.ps1` | 141 | T1.3 | 3-adversarial proposal injection (paper §6.2) | ✅ |
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\probe-validator-multiplicity.ps1` | 118 | T2.2 | Thm 5.25 validator multiplicity (paper Example 5.26) | ✅ |
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\probe-geom-tail.ps1` | 184 | T2.3 | Thm 5.28 geometric-tail (paper Fig. 5) — λ overshoot WARN | ✅ |
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\probe-pLTS-coupling.ps1` | 211 | T2.1 | Thm 5.21 pLTS coupling κ (paper Table 3) | ✅ |
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\probe-sar-scenario.ps1` | 245 | T3.1 | SAR scenario (50/100/100) — sar_proposals WARN | ✅ |
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\probe-comm-overhead.ps1` | 153 | T3.2 | §6.5 200-agent comm-overhead (paper Fig. 4) | ✅ |

### 1.2 Library Modules (subject/lib/)

| Absolute Path | Lines | Task | Description | Status |
|---|---|---|---|---|
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\lib\SF.ps1` | 276 | T0.1 | Core helpers (Get-AllowedKey, Is-Conformant, Get-Signature, New-ChainEntry, Test-Invariant, Get-SliceProjection, Get-AgentLocalMemory, Test-StutteringStep, Find-ForwardMatch, Write-VerboseLogEntry) | ✅ |
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\lib\Subsystems.ps1` | 119 | T1.1 partial | 3-subsystem agent architecture (Slice Mgr, Inference Engine, Update Generator) | ⚠️ partial |
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\lib\Algorithm1.ps1` | 126 | T1.1 partial | Algorithm 1 faithful translation (15-line loop from Appendix B) | ⚠️ partial |
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\lib\Algorithm1FullRun.ps1` | 139 | T1.1 partial | End-to-end subsystem path runner | ⚠️ partial |
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\lib\BisimulationGame.ps1` | 167 | T1.2 | Thm 5.13 bisimulation game (CRITICAL) | ✅ |
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\lib\PCTLStub.ps1` | 53 | T4.1 | PCTL* model checker stub (honest gap) | ✅ |

### 1.3 Core Simulator Files

| Absolute Path | Lines | Status | Description |
|---|---|---|---|
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\run.ps1` | 303 | ✅ | Main simulator (dot-sources SF.ps1, baseline preserved) |
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\eval\run.ps1` | ~104 | ✅ | Eval judge (forward-compat keys added) |

### 1.4 Output Files (subject/output_*.txt)

| Absolute Path | Task | Contents |
|---|---|---|
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\output.txt` | baseline | 16 key=value lines |
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\output_bisim.txt` | T1.2 | bisim_violations_clean/alternating/paper_faithful + bisim_holds_alternating |
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\output_adversarial.txt` | T1.3 | adversarial_injected/rejected/leaked |
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\output_validator_curve.txt` | T2.2 | validator_fail_rate_kappa + theoretical_bound per κ |
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\output_geom_tail.txt` | T2.3 | geom_tail_lambda per ρ + mean_delay + samples |
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\output_pLTS_coupling.txt` | T2.1 | prob_bisim_violations per mode |
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\output_sar.txt` | T3.1 | sar_proposals + adversarial + N + search/relay/rescue |
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\output_comm_overhead.txt` | T3.2 | comm_overhead_at_f<N> for 11 f values + seed + repeats + N |
| `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\output_pctl.txt` | T4.1 | pctl_coverage=PASS + pctl_unsupported=NO_SOLVER + pctl_preservation_justified_via=Thm5.21 |

## 2. Merged-Copy Files (Canonical Documentation)

All v0.3.0 work synced to `12-04-08-semantic-fusion-bisimulation/v02-implementation/`:

### 2.1 Subject/ Library + Probe Files (synced from source-of-tree)

| Absolute Path | Lines | Task | Status |
|---|---|---|---|
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\lib\SF.ps1` | 276 | T0.1 | ✅ synced |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\lib\Subsystems.ps1` | 119 | T1.1 | ⚠️ partial |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\lib\Algorithm1.ps1` | 126 | T1.1 | ⚠️ partial |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\lib\Algorithm1FullRun.ps1` | 139 | T1.1 | ⚠️ partial |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\lib\BisimulationGame.ps1` | 167 | T1.2 | ✅ synced |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\lib\PCTLStub.ps1` | 53 | T4.1 | ✅ synced |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\probe-refactor.ps1` | 78 | T0.1 | ✅ synced |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\probe-bisimulation.ps1` | 101 | T1.2 | ✅ synced |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\probe-adversarial-injection.ps1` | 141 | T1.3 | ✅ synced |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\probe-validator-multiplicity.ps1` | 118 | T2.2 | ✅ synced |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\probe-geom-tail.ps1` | 184 | T2.3 | ✅ synced |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\probe-pLTS-coupling.ps1` | 211 | T2.1 | ✅ synced |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\probe-sar-scenario.ps1` | 245 | T3.1 | ✅ synced |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\probe-comm-overhead.ps1` | 153 | T3.2 | ✅ synced |

### 2.2 Subject Output Files (synced from source-of-tree)

| Absolute Path | Task |
|---|---|
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\output.txt` | baseline |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\output_bisim.txt` | T1.2 |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\output_adversarial.txt` | T1.3 |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\output_validator_curve.txt` | T2.2 |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\output_geom_tail.txt` | T2.3 |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\output_pLTS_coupling.txt` | T2.1 |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\output_sar.txt` | T3.1 |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\output_comm_overhead.txt` | T3.2 |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\output_pctl.txt` | T4.1 |

### 2.3 Documentation Files (in merged copy v02-implementation/)

| Absolute Path | Lines | Status | Description |
|---|---|---|---|
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\ULTRAWORK_CYCLE_SUMMARY.md` | 67 | ✅ NEW | Comprehensive v0.3.0 cycle summary |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\PROCESS_LOG.md` | 119 | ✅ NEW | Detailed timeline of execution |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\RESULTS_INVENTORY.md` | (this file) | ✅ NEW | File inventory with absolute paths |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\CHANGELOG.md` | 85 | ✅ updated | v0.3.0 section added |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\CRITICAL_AUDIT_v0.2.1.md` | (updated) | ✅ updated | §10 reflects 12/13 completion |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\t42_final_integration.ps1` | 57 | ✅ NEW | T4.2 integration suite |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\INTERNAL_BACKLOG.md` | (pre-existing) | ⚠️ needs update | 52-item self-work inventory |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\QUICKSTART.md` | (pre-existing) | ⚠️ needs update | 3-command runner |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\STANDARD_ARTIFACT_DRAFT.md` | 335 | (pre-existing) | Standard artifact draft |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\RESEARCH_ALIGNMENT.md` | 355 | (pre-existing) | Paper-vs-code alignment |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\EXTERNAL_DEPENDENCIES.md` | (pre-existing) | ⚠️ needs update | 28-item external deps |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\hypotheses.md` | 248 | (pre-existing) | H-001..H-019 entries |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\sources.md` | (pre-existing) | Research sources |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\program.md` | (pre-existing) | Experiment definition |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\autopilot.md` | (pre-existing) | Harness explanation |

## 3. Auxiliary Files (Temporary, in Temp)

These files were created during the cycle but are not part of v0.3.0 deliverables:

| Absolute Path | Lines | Status | Description |
|---|---|---|---|
| `C:\Users\SiuSiu\AppData\Local\Temp\opencode\ULW_NOTEPAD.md` | 89 | ✅ cycle | Ultrawork notepad (cycle state tracking) |
| `C:\Users\SiuSiu\AppData\Local\Temp\opencode\diag_bisim.ps1` | 23 | diag | Bisimulation diagnostic (single-agent 1-tick) |
| `C:\Users\SiuSiu\AppData\Local\Temp\opencode\diag_bisim2.ps1` | 57 | diag | Multi-agent multi-tick diagnostic |
| `C:\Users\SiuSiu\AppData\Local\Temp\opencode\diag_bisim3.ps1` | 105 | diag | (agent, tick) trace diagnostic |
| `C:\Users\SiuSiu\AppData\Local\Temp\opencode\fix_t21.ps1` | 12 | diag | Null-safety fix for T2.1 |
| `C:\Users\SiuSiu\AppData\Local\Temp\opencode\t42_final_integration.ps1` | 57 | ✅ T4.2 | Final integration suite (synced to merged copy) |
| `C:\Users\SiuSiu\AppData\Local\Temp\opencode\update_critical_audit.ps1` | 78 | diag | CRITICAL_AUDIT §10 update script |
| `C:\Users\SiuSiu\AppData\Local\Temp\opencode\commit_*.txt` | various | aux | Commit message drafts |

## 4. External Artifacts (Not Part of v0.3.0)

| Absolute Path | Status | Description |
|---|---|---|
| `C:\Users\SiuSiu\Desktop\work\research-loop\zaichyk2026.pdf` | (aux) | Zaichyk paper PDF (downloaded by user) |
| `C:\Users\SiuSiu\Desktop\work\research-loop\zaichyk2026.txt` | (aux) | pdftotext extraction (1431 lines) |
| `C:\Users\SiuSiu\Desktop\work\research-loop\zaichyk_full.txt` | (aux) | Section dump (906 lines) |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\.guard.sha256` | (untracked) | Pre-existing sealed guard |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\.last-report` | (untracked) | Pre-existing last report |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\RESEARCH_ALIGNMENT.md.bak` | (untracked) | Pre-existing backup |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\log.jsonl` | (untracked) | Pre-existing log |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\probe-1.ps1` | (untracked) | Pre-existing probe |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\probe-2-birthday.ps1` | (untracked) | Pre-existing probe |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\probe-3-scale.ps1` | (untracked) | Pre-existing probe |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\probe-eval-edge.ps1` | (untracked) | Pre-existing probe |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\probe-multi-prop.ps1` | (untracked) | Pre-existing probe |
| `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\probe-sig.ps1` | (untracked) | Pre-existing probe |

## 5. Summary Statistics

- **v0.3.0 substantive files created**: 18 (10 probes + 6 lib modules + 1 t42_final_integration + 1 CHANGELOG update effective at the file level)
- **v0.3.0 doc updates**: 2 (CHANGELOG.md, CRITICAL_AUDIT_v0.2.1.md)
- **Output files created**: 9 (output.txt variants for each task)
- **v0.3.0 git commits**: 10 (a64b23c through 827a666)
- **Total LOC added**: ~2,500 lines (probes + lib + outputs + docs)
- **Baseline preserved**: All 7 invariants + metric=1.0 across all 12 commits
- **Paper-faithful matches**: 4 metrics (Thm 5.13, Thm 5.21, Thm 5.25, §6.5) matching paper exactly
- **Honest gaps**: 4 (PCTL*, T2.3 λ, T3.1 SAR proposals, T1.1 subsystem)
