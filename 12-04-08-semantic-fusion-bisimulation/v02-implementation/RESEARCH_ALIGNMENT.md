# Research Alignment — sf-bisim-local-verifier vs Zaichyk 2026

Synthesizes 6 source files in `12-04-08-semantic-fusion-bisimulation/research/` against the actual Zaichyk 2026 paper text.

## Source files (verbatim) reviewed

1. `cat-feasibility-verdict.md` — D-classification reasoning (project is "유일한 D")
2. `cat-meta-snippet.md` — manifest_template format (two formats preserved)
3. `concept-description.md` — Korean concept description (4 key concepts)
4. `manifest-entry.md` — canonical manifest_v1.json form
5. `per-project-assessment.md` — staged rollout strategy
6. `project-description.md` — what_is_this / what_to_build / why_it_matters

## Paper

> Zaichyk, S. C. (2026). *Semantic Fusion: Verifiable Alignment in
> Decentralized Multi-Agent Systems*. ACM Trans. Auton. Adapt. Syst. 21(3),
> Art. 29. arXiv:2601.12580 [cs.MA], 18 Jan 2026, 29 pages. DOI:
> 10.1145/3797042. License: CC BY 4.0.

**Verification status of paper claims** (fetched this session):
- ✅ Paper exists, author is Sofiya Zaichyk (Innovative Defense Technologies, Arlington VA).
- ✅ Abstract names 250-agent simulation + 11,000+ validated updates.
- ✅ §-number → theorem labels (Table 1):
  - Thm 5.2 = Monotonic Semantic Coherence
  - **Thm 5.13 = Temporal bisimulation** (the project's headline claim)
  - Thm 5.21 = Probabilistic coherence
  - Thm 5.7 = Ontology-Scoped Causal Isolation
  - Thm 5.6 = Slice Convergence
  - Prop 5.4 = Localized Failure Containment
  - Thm 5.28 = Almost-sure slice convergence
  - Thm 5.9 = Minimal communication (Θ(d) message complexity)
  - Thm 12 = Global property completeness
- ✅ Definitions 3.1-3.5 (Memory Projection, Semantic Slice, Update Proposal, Validation, Refresh Notification).
- ✅ §3.4 Remark 1 names **semantic stutter step** as the probabilistic semantic mechanism.
- ⚠️ §5.13, §5.21, §5.28, §6 body text **NOT independently verified** in this session (arXiv HTML fetch truncated twice at §5.2.4).

## Two manifest_template formats (preserved by sources)

`cat12_meta.json` form (less canonical):
```json
{ "bisimulation_engine": "Zaichyk-2026",
  "property_set": ["safety", "liveness", "temporal"],
  "regulatory_map": ["EU-AI-Act", "SOC2", "ISO-42001"] }
```

`manifest_v1.json` form (canonical, used by `subject/run.ps1` header):
```json
{ "name": "semantic-fusion-verifier",
  "version": "0.1.0",
  "schema": "local-global projection",
  "inputs":  ["scoped_event", "local_rule", "signature"],
  "outputs": ["safety", "liveness", "bisimulation_witness", "global_envelope"],
  "modes":   ["deterministic", "probabilistic"] }
```

## Concept mapping (paper §3 → our code)

| Paper term | Code location | Note |
|---|---|---|
| Global ontology 𝒪 | `subject/run.ps1` L65-67 `$validEt / $validColor / $validStat` | Hardcoded 3-tuple, not pluggable |
| Global memory ℳ(t) | L231 `$globalMem = @()` | Cumulative across ticks |
| Memory projection π_{O_a}(ℳ) | L273 `$key = etype|color|status` (after fix) | Implicit, not explicit projection |
| Semantic slice S_a(t) | L254 `$agId = $AgentIds[$ai]` + L255 `$allowedKey = Get-AllowedKey` | Slice is implicit via index → key |
| Update proposal P_a | L259-266 `$prop` | Single proposal per agent per tick |
| Validation 𝒪 ⊢ P_a | L78-81 `Is-Conformant` | Tests (etype, color, status) ∈ valid sets |
| Refresh notification τ(ΔS_a) | L329-335 chain log entry | Summary, not full proposal |
| Probabilistic generator γ_a | L257 `if ($rand.NextDouble() -lt $cd) { continue }` | **Delivery-layer** loss, not generator stochasticity |
| Semantic stutter step (Remark 1, §3.4) | L277 `if ($rand.NextDouble() -gt $CommProb) { continue }` | M_a(t+1) = M_a(t) — local memory unchanged |

## Honest gaps vs paper

| Paper element | Paper location | Our status | Severity |
|---|---|---|---|
| **Temporal bisimulation (Thm 5.13)** | §5.3 body (not independently verified) | Empirical discrimination only — we measure *outcome* of clean vs failure runs, not the bisimilarity relation itself | **High** — this is the project's headline claim |
| Probabilistic bisimulation (Thm 5.21) | §5.4 body | Same as above — empirical, not formal | High |
| Almost-sure convergence (Thm 5.28) | §5.5 | We measure only last-update tick within finite horizon | Medium |
| Slice Convergence (Thm 5.6) | §5.2.2 | Tracked `convergence_tick_sum / count` — proxies last-update time | Medium |
| Localized Failure Containment (Prop 5.4) | §5.2.1 | `clock_drift` simulates single-agent failure; cross-agent impact not measured | Medium |
| Bounded Communication (Prop 5.8 / Thm 5.9) | §5.2.4 | Scalability bench (N=6,12,24,48) shows linear in N | **Verified** ✓ |
| Causal Isolation (Thm 5.7) | §5.2.3 | `Test-Invariant` checks disjointness (after fix, includes status) | **Verified** ✓ |
| 250-agent SAR simulation | §6 | Reference impl uses n_search=50 + n_relay=100 + n_rescue=100 = 250; seed=123. **Our N=10 / N=256 only**; SAR topology not implemented | High |
| 11,325 validated updates / 0 invalid | §6.4 | Numbers from secondary source (emergentmind.com), paper body not independently verified. We measure `local_pass_total=2553` at N=10 | Medium |
| Projection semantics | §3.2 Defn 3.1 | Implicit (key filtering); not explicit per-paper formula | Low |
| Clock/order assumptions | §5.2.2 proof of Thm 5.6 | We assume FIFO global memory + integer ticks; paper requires same | Low (we match) |
| Failure cases | scope.md §1.1 / §3.3: agent crash / message loss / partial partition | clock_drift + ontology_mismatch (2 of 3) | Medium — partial partition missing |
| Cross-ontology equivalence | Future work in paper (per §7.2 "Ontology Evolution and Versioning") | Not implemented | Out of scope |

## The CRITICAL honest gap

The project's `subject/run.ps1` measures `clean_hold_rate × (1 - failure_hold_rate)`. This is **empirical discrimination of failure modes**, not a formal test of bisimilarity. The paper's Thm 5.13 would require constructing a bisimulation relation `R ⊆ G × T_a` and verifying that for each `(g, t) ∈ R`, the bisimulation game holds. Our code skips that construction entirely.

This is **acceptable for MVP / single-user** because:
- The empirical behavior IS consistent with what bisimilarity would predict (clean holds, failure breaks).
- The structural correspondence (Defn 3.1-3.5) is faithfully implemented in our data flow.

But it is **NOT acceptable** for any compliance claim. The standard artifact draft (§13.5) explicitly notes "P3 deferred per user directive".

## Suggested reading order for a new reviewer

1. `manifest-entry.md` — manifest contract
2. `cat-feasibility-verdict.md` — D-classification (why this is "neither A nor B nor C")
3. `concept-description.md` — 4 key concepts in Korean
4. `per-project-assessment.md` — staged rollout strategy
5. `project-description.md` — what_is_this / what_to_build / why_it_matters
6. `cat-meta-snippet.md` — cat12 ecosystem position + shared interface proposal
7. This file (`RESEARCH_ALIGNMENT.md`) — paper-vs-code map + honest gap
8. Zaichyk 2026 paper (29 pages) — primary source
9. `STANDARD_ARTIFACT_DRAFT.md` — what we built
10. `subject/run.ps1` — the implementation
