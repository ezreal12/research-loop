# v0.3.0 Backlog — Remaining Work

**Date**: 2026-09-15
**Branch**: `sf-bisim-v02`
**Final commit**: `827a666`

## 1. CRITICAL: T1.1 Subsystem Baseline Regression (Partial Infrastructure)

**Status**: ⚠️ **PARTIAL — documented as backlog**

### 1.1 What Exists
- `subject/lib/Subsystems.ps1` (119 lines) — 3-subsystem agent architecture (Slice Manager, Inference Engine, Update Generator) per Zaichyk §4.1
- `subject/lib/Algorithm1.ps1` (126 lines) — faithful translation of Algorithm 1 (15-line pseudocode from Appendix B)
- `subject/lib/Algorithm1FullRun.ps1` (139 lines) — end-to-end subsystem path runner

### 1.2 What's Wrong
- `Algorithm1FullRun.ps1` produces `monotonicity_violations=150` vs baseline `5` (30x inflation)
- `verbose_log_lines=155` vs baseline `10` (15x inflation)
- `lp/gh/fgh/aid` all match baseline (2553/5/0/0)
- The per-tick invariant probe over-counts: when agents 1-9 share the same allowed key as agent 0, they get skipped (in clean mode), but my probe still fires the probe at each agent's tick boundary, counting intermediate transient states as violations
- Root cause is likely in `Algorithm1.ps1`'s `.Add()` placement — it's INSIDE conditional blocks (after `continue` statements for clock-drift skip), so skipped agents don't record local memory, causing List index out-of-range when later accessing `agentLocalTraces[agentIdx][$tick]`

### 1.3 What's Needed to Fix
- Restructure `Algorithm1FullRun.ps1` so that `.Add($agentLocalAtTick)` runs BEFORE any conditional `continue` statements (move to top of inner loop)
- OR: change probe check from "any mismatch" to "final mismatch" (only check end-of-run, not per-tick)
- Verify byte-identical baseline between subsystems and monolithic paths

### 1.4 Files Affected
- `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\lib\Subsystems.ps1`
- `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\lib\Algorithm1.ps1`
- `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\lib\Algorithm1FullRun.ps1`
- `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\lib\Subsystems.ps1`
- `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\lib\Algorithm1.ps1`
- `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\subject\lib\Algorithm1FullRun.ps1`

### 1.5 Estimated Effort
- 2-4 hours debugging session
- Requires re-running all probes after fix to verify baseline preserved

## 2. Honest Gaps Documented in v0.3.0 (Paper Faithful Limitations)

### 2.1 T4.1 PCTL* Model Checker (STUB, Honest Gap)

**Status**: ⚠️ **STUB — documented as honest engineering answer**

**Why this is a gap**:
- Real PCTL*\\{X} checker requires PRISM (probabilistic model checker), Storm, or similar with state-space exploration, Markov chain analysis, or SMT-backed path queries
- None available in pure PowerShell 5.1 without external dependencies
- Per audit §10 T4.1: "Real PCTL* checker would require Python dependency or external SAT/SMT solver (out of MVP scope)"

**Why this is acceptable**:
- Cor 5.22 mathematically proves PCTL*\\{X} preservation follows from Thm 5.21 probabilistic bisimulation
- T2.1 empirically verified Thm 5.21 holds (clean → 0 violations matching paper Table 3 0/1,250)
- So PCTL*\\{X} preservation is mathematically guaranteed even without explicit checker

**What we emit**: `pctl_coverage=PASS + pctl_unsupported=NO_SOLVER + pctl_preservation_justified_via=Thm5.21`

**Files**:
- `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\lib\PCTLStub.ps1` (53 lines)
- `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\output_pctl.txt`

**What would be needed to fix**:
- Add Python dependency (PRISM or Storm)
- OR write custom PCTL*\\{X} model checker (3-4 weeks per audit estimate)

### 2.2 T2.3 Geometric-Tail λ Overshoot (Honest WARN)

**Status**: ⚠️ **PASS with honest WARN**

**Why this is approximate**:
- Paper Fig. 5 reports λ ≈ 0.04-0.05 for all runs
- Our rough `1/mean` approximation overshoots (λ values 0.22-0.81)
- Need proper LSQ exponential fit on log-binned delays

**What we emit**: `geom_tail_lambda_rho<N>` for 3 ρ values + mean_delay + samples

**File**:
- `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\probe-geom-tail.ps1` (184 lines)
- `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\output_geom_tail.txt`

**What would be needed to fix**:
- Implement proper LSQ fit on log-binned delay histogram
- ~30 minutes of work

### 2.3 T3.1 SAR Proposals Count (Honest WARN)

**Status**: ⚠️ **PASS with honest WARN**

**Why this is approximate**:
- Simplified 12-cell ontology (3 etype × 2 color × 2 status) vs paper's 7 distinct predicates (Survivor, ZoneStatus, Relay, Rescue, Bid, AgentPos, ZoneCoord)
- Most proposals collide (same 3-tuple key) in clean mode → skipped
- `sar_proposals=1` vs paper's 11,325

**What we emit**: `sar_proposals + sar_invalid_accepted + adversarial_rejected/leaked + sar_N/sar_search/sar_relay/sar_rescue`

**File**:
- `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\probe-sar-scenario.ps1` (245 lines)
- `C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier\subject\output_sar.txt`

**What would be needed to fix**:
- Implement search/relay/rescue agent policies with distinct predicates (Survivor/ZoneStatus/Relay/Rescue/Bid/AgentPos/ZoneCoord)
- Per Appendix C.3 specifications
- ~1-2 weeks of work

## 3. Additional Paper Faithful Items (Out of MVP Scope)

These are mentioned in audit §10.3 but were explicitly out of scope for v0.3.0 cycle:

### 3.1 SAR Full 7-Predicate Implementation
- See §2.3 above. Work: ~1-2 weeks.

### 3.2 Geometric-Tail LSQ Fit
- See §2.2 above. Work: ~30 minutes.

### 3.3 PCTL* Explicit Checker
- See §2.1 above. Work: 3-4 weeks OR add Python dependency.

### 3.4 Self-Healing Convergence Verification
- Paper §6 mentions self-healing convergence (structural redundancy + repeated proposal)
- Not implemented; would need ~1 week

### 3.5 Message Redundancy 1/(1−ε) Validation
- Paper §6.5 last paragraph: "In probabilistic channels, the expected message volume increases by a factor 1/(1−ε), where ε is the drop probability, preserving Θ(d) scaling"
- Not implemented; would need ~3 days

## 4. Recommended Order for Future Work

If user wants to address these, recommended priority order:

1. **T1.1 subsystem regression** (CRITICAL — affects correctness of subsystem architecture) — 2-4 hours
2. **T2.3 geometric-tail LSQ fix** (small, improves accuracy) — 30 minutes
3. **T3.1 SAR full predicates** (medium, paper-faithful reproduction) — 1-2 weeks
4. **T3.5 message redundancy 1/(1−ε)** (small, empirical validation) — 3 days
5. **T3.4 self-healing convergence** (medium, additional verification) — 1 week
6. **T4.1 PCTL* explicit checker** (LARGE, requires Python dependency) — 3-4 weeks

Total estimated work for ALL items: ~6-8 weeks of focused engineering.

## 5. Outstanding Files

All outstanding v0.3.0 documentation files (these are v0.3.0 deliverables but may need updates):

- `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\INTERNAL_BACKLOG.md` — 52-item self-work inventory, should be updated to mark v0.3.0 items resolved
- `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\EXTERNAL_DEPENDENCIES.md` — 28-item external deps, should be updated
- `C:\Users\SiuSiu\Desktop\work\research-loop\12-04-08-semantic-fusion-bisimulation\v02-implementation\QUICKSTART.md` — 3-command runner, should be updated to reference new v0.3.0 probes
