# Quick Start — sf-bisim-local-verifier

3 commands to run, verify, and visualize the deterministic-vs-probabilistic bisimulation discriminator on a 10-agent simulator.

## 1. Run the simulator (default: 10 agents × 10 runs × 30 ticks, alternating failure mode, seed=42)

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File subject/run.ps1
```

Output: `subject/output.txt` (16 key=value lines) + `subject/log/run-NNNN.json` (HMAC-chained, 10 entries) + `subject/log/chain-head` + `subject/log/verbose.log` (per-tick violations).

Expected baseline (seed=42, default args):
- `local_pass_total` ≈ 2500–2600 (varies ±100 between runs due to RNG path)
- `global_hold_total` = 5 (clean runs all hold)
- `failure_global_hold_total` = 0 (failure runs all break)

## 2. Score it with the eval judge

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File eval/run.ps1
```

Output: 3 lines — `aux=...`, `aux2=...`, `metric=...`. Expected: `metric=1` (perfect discrimination).

## 3. ASCII summary

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File subject/visualize.ps1
```

Output: a 60-character-wide ASCII bar showing total_runs, n_agents, hold rates, convergence tick stats, monotonicity violations, chain-head (16 chars), chain integrity (OK / MISMATCH), and the verdict.

## Variations worth trying

```powershell
# All clean (no failure injection): expect aux=1, aux2=0, metric=1
powershell -NoProfile -ExecutionPolicy Bypass -File subject/run.ps1 -FailureMode clean

# All failure: expect aux=0, aux2=1, metric=0
powershell -NoProfile -ExecutionPolicy Bypass -File subject/run.ps1 -FailureMode failure

# Probabilistic mode (90% delivery): expect metric=1 still
powershell -NoProfile -ExecutionPolicy Bypass -File subject/run.ps1 -CommProb 0.9

# 256 agents (linearity check, ≈30 sec wall clock):
powershell -NoProfile -ExecutionPolicy Bypass -File subject/run.ps1 -N 256

# Cross-platform PS Core compatibility audit:
powershell -NoProfile -ExecutionPolicy Bypass -File subject/portability_audit.ps1

# Scalability bench (N=6,12,24,48):
powershell -NoProfile -ExecutionPolicy Bypass -File subject/scalability_bench.ps1
```

## Reset the chain log if you change `-Runs`

The script wipes stale `run-NNNN.json` files automatically on each run, so changing `-Runs` does not corrupt the chain. `subject/log/chain-head` is overwritten with the new head.

## Verifying HMAC chain integrity

```powershell
# The visualize script prints `integrity: OK` when on-disk chain-head matches
# the latest entry's sig. If you see `MISMATCH`, an external process modified
# the chain without updating the head.
powershell -NoProfile -ExecutionPolicy Bypass -File subject/visualize.ps1
```

## What this is NOT

This is an **empirical mimic** of Zaichyk's bisimulation theorem, not a formal verifier of the bisimilarity relation. See `STANDARD_ARTIFACT_DRAFT.md` §13.5 for the honest gap, and `../12-04-08-semantic-fusion-bisimulation/v02-implementation/RESEARCH_ALIGNMENT.md` for paper-vs-code alignment.
