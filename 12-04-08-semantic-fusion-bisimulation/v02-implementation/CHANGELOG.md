# CHANGELOG — sf-bisim-local-verifier

All notable changes to this experiment are documented here. Dates are ISO-8601. Branch: `sf-bisim-v02`.

## [v0.2.1] — 2026-09-14

### Fixed
- **subject/run.ps1 L107-108 duplicate `return`**: Removed second unreachable return in `New-ChainEntry`.
- **subject/run.ps1 L212-213 duplicate `$om`**: Removed second redundant assignment (no-op duplicate).
- **subject/run.ps1 L127, L273, L161**: `Test-Invariant` key now includes `status` (3-tuple `etype|color|status`), matching the existing signature input at L85 and Zaichyk Defn 3.4 ontology validation. Previously, `marker/red/ok` and `marker/red/alert` falsely conflicted as 2-tuple key. (PR #H-fix-status-key.)
- **subject/run.ps1 L33 `[string]$LogDir = 'subject\log'`**: Backslash → forward slash. Mixed separator (`subject\log` default + `subject/log` runtime) replaced with forward slash for cross-platform PS Core compatibility. Marked `LogDir` as deprecated alias. (Default arg name unchanged for back-compat with H-012 callers.)
- **subject/run.ps1 L208-215**: Added chain log integrity wipe before each run. Stale `run-NNNN.json` files from previous runs with different `-Runs` values are removed before the new run writes fresh entries. Without this, `chain-head` could mismatch the sum of on-disk entries (visualize would report `integrity: MISMATCH`).
- **subject/run.ps1 L1 header**: "deterministic demo" → "deterministic + probabilistic demo". Code already supported both modes via `-CommProb < 1.0`.
- **eval/run.ps1 L52+**: Defensive `Write-Warning` for unknown keys in `subject/output.txt`. Eval still parses silently (regex ignores extra lines) but operators see a warning if a future field needs adding to the metric.

### Reproducibility (after v0.2.1, default args, seed=42)
- `local_pass_total` = **2553** (unchanged from v0.2)
- `global_hold_total` = **5**
- `failure_run_total` = **5**
- `failure_global_hold_total` = **0**
- `convergence_tick_sum` = **145**
- `monotonicity_violations` = **5**
- `agent_id_collisions` = **0**
- `verbose_log_lines` = **10**
- `metric` = **1.0** (eval)

The 3-tuple key change is **semantically correct** (matches Zaichyk Defn 3.4) but operationally equivalent at N=10, seed=42 because the existing RNG path does not produce same-etype/same-color proposals from different agents in the same tick.

## [v0.2] — 2026-09-14

P1+P2 implementation complete. See `STANDARD_ARTIFACT_DRAFT.md` §13 (v0.2 addendum) for the full list of 10 rounds (H-010..H-019) on branch `sf-bisim-v02`. Highlights:

- H-010: HMAC-SHA-256 signatures replace raw SHA-256 (3-tier secret resolution)
- H-011: `[switch]$FailClosed` for fail-closed invariant enforcement (exit 5)
- H-012: Per-run JSON entries with HMAC-linked chain-head (subject/log/run-NNNN.json)
- H-013: Cross-platform PS Core portability audit (portability_audit.ps1)
- H-014: Per-tick monotonicity probe (Test-Invariant helper)
- H-015: Scalability bench (N=6,12,24,48 linear in N)
- H-016: NTP / leap-second parameters
- H-017: Agent_id uniqueness self-check
- H-018: ASCII visualization (visualize.ps1)
- H-019: Verbose error log (subject/log/verbose.log, verbose_log_lines)

12/12 rounds accepted at metric=1.0.

## [v0.1] — 2026-09-13

Initial 4/4 round acceptance at metric=1.0, BUT subsequently invalidated by adversarial audit which found 14 defects (A1-A14). The A1 "Get-AllowedKey out-of-bounds at N≥6" defect meant v0.1 was actually measuring **trivial disjointness** (4 agents with empty keys trivially didn't conflict) rather than Zaichyk's bisimulation theorem. See STANDARD_ARTIFACT_DRAFT.md §9.3 for the honest reassessment.

## Unreleased

- Research alignment summary: `RESEARCH_ALIGNMENT.md` (synthesizes the 6 files in `12-04-08-semantic-fusion-bisimulation/research/` against the Zaichyk paper).
- `LICENSE` (MIT for our code; CC BY 4.0 attribution to Zaichyk paper; MIT for the reference impl at github.com/fiazaich/SAR_MAS_sim).
- `QUICKSTART.md` (3-command runner).
