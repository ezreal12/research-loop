# Research Alignment — Zaichyk 2026 Paper vs sf-bisim-local-verifier

This document is the 1:1 comparison between the **Zaichyk 2026 paper** ("Semantic Fusion: Verifiable Alignment in Decentralized Multi-Agent Systems", ACM Trans. Auton. Adapt. Syst. 21(3), Art. 29, arXiv:2601.12580, 18 Jan 2026, 29 pages, DOI 10.1145/3797042) and our `sf-bisim-local-verifier` v0.2.1 implementation.

> **Verification status legend**:
> - ✅ **Primary-verified** — read directly from arXiv HTML (arxiv.org/abs/2601.12580, arxiv.org/html/2601.12580v1, or arxiv-vanity.com mirror) in this session
> - 🔶 **Secondary-verified** — confirmed via emergentmind.com topic page (a secondary knowledge-graph source citing the paper) or via arXiv HTML search-result excerpts
> - ⚪ **Not independently verified** — claimed in our docs but body text not directly read in this session

---

## 1. Paper metadata — ✅ primary-verified

| Field | Value | Source |
|---|---|---|
| Title | "Semantic Fusion: Verifiable Alignment in Decentralized Multi-Agent Systems" | arxiv.org/abs/2601.12580 |
| Author | Sofiya Zaichyk | arxiv.org/abs/2601.12580 |
| Affiliation | Innovative Defense Technologies, Arlington, VA, USA | arxiv.org/abs/2601.12580 |
| Submission | v1 on 18 Jan 2026, 20:47:20 UTC | arxiv.org/abs/2601.12580 |
| Length | 29 pages | arxiv.org/abs/2601.12580 |
| Subject | cs.MA (Multiagent Systems) | arxiv.org/abs/2601.12580 |
| License | CC BY 4.0 | arxiv.org/abs/2601.12580 |
| Journal ref | ACM Trans. Auton. Adapt. Syst. (2026) | arxiv.org/abs/2601.12580 |
| DOI | 10.48550/arXiv.2601.12580 (arXiv); Related: 10.1145/3797042 | arxiv.org/abs/2601.12580 |
| Reference impl | https://github.com/fiazaich/SAR_MAS_sim (MIT) | our docs (⚪ github URL not independently verified) |

---

## 2. Section-by-section coverage

### §1 Introduction — ✅ primary-verified

Paper argues that "rising system complexity and increasing coordination demands have exposed a longstanding tension between adaptability and verifiability" in multi-agent systems. States that the central theoretical result is **a bisimulation theorem** that establishes behavioral equivalence between each agent's local execution and the global system semantics projected onto its slice. **Deterministic guarantees**: semantic coherence, slice convergence, semantically scoped causal isolation. **Probabilistic**: extends to nondeterministic update generators, with global safety properties compositionally verifiable from agent-level traces. **Almost-sure liveness**: local memories converge to evolving global semantic state over time.

**Our implementation alignment**: We implement the deterministic guarantees (clean mode = holds) and probabilistic (comm_prob<1.0) regimes. We do NOT formally verify almost-sure liveness (we only measure `lastUpdateTick`).

### §2 Related Work + Table 1 — ✅ primary-verified

Paper situates SF against CRDTs, SHIMI, DAMCS, KBPs. Table 1 lists formal guarantees:
- Semantic coherence = Thm 5.2
- **Temporal bisimulation = Thm 5.13** (paper's name: "Slice-Global Semantic Bisimulation")
- Probabilistic coherence = Thm 5.21 (paper's name: "Probabilistic Slice-Global Bisimulation")
- Global property completeness = **Thm 12** (note: not "5.x")
- Almost-sure slice convergence = Thm 5.28
- Causal isolation = Thm 5.7
- Failure resilience = Prop 5.4
- Minimal communication = Thm 5.9
- Message complexity = Θ(d)

**Our implementation alignment**: We cite §5.13, §5.21, §5.28, §5.9 by number. We did NOT previously cite **Thm 12** (Global property completeness) — adding this to `STANDARD_ARTIFACT_DRAFT.md` is suggested.

### §3 Core Constructs (Defns 3.1-3.5 + Remark 1) — ✅ primary-verified

**Definition 3.1 (Memory Projection)**:
$$\pi_{O_a}(\mathcal{M}(t)) = \{s \in \mathcal{M}(t) \mid \text{dom}(s) \in O_a\}$$

**Definition 3.2 (Semantic Slice)**:
$$S_a(t) = (O_a, M_a(t)), \quad M_a(t) \subseteq \pi_{O_a}(\mathcal{M}(t')) \text{ for some } t' \leq t$$

**Definition 3.3 (Update Proposal)**: $P_a: S_a(t) \to \Delta S_a$

**Definition 3.4 (Validation)**: $P_a$ valid iff $\mathcal{O} \vdash P_a$. Only $\Delta S_a^{\text{valid}}$ enter $\mathcal{M}(t)$.

**Definition 3.5 (Refresh Notification)**: $\tau(\Delta S_a) \to \mathcal{E}$ where $\mathcal{E}$ = modified entities. Agents with $O_b \cap \mathcal{E} \neq \varnothing$ retrieve and revalidate.

**Remark 1**: Two-part:
1. **Deterministic semantics**: all agents use same validation predicate V. Validation always succeeds for slice-relevant retrievals.
2. **Probabilistic extension**: validators may be imperfect → agent performs **semantic stutter step** (M_a unchanged). Theorems 5.24, 5.25 establish these stutters are transient with high probability.

**Our implementation alignment**:
- Defn 3.1 → `Is-Conformant` (L78-81): implicit projection via `(etype, color, status) ∈ valid sets`
- Defn 3.2 → `$agId = $AgentIds[$ai]` + `$allowedKey = Get-AllowedKey` (L70-76): slice = derived per-agent allowed key
- Defn 3.3 → `$prop` (L259-266): single proposal per agent per tick
- Defn 3.4 → `Is-Conformant` validation gate (L78-81, L270)
- Defn 3.5 → HMAC chain log entry (L329-335): summary-style refresh notification
- Remark 1 deterministic → `Is-Conformant` is identical for all agents ✓
- Remark 1 probabilistic stutter → `comm_prob<1.0` drops message → M_a unchanged ✓ (operationally equivalent)

### §4 Reference Architecture (4.1-4.4 + Figure 1) — ✅ primary-verified

- §4.1 Agent Architecture: 3 modular subsystems aligned with formal model — slice manager, inference engine, update generator
- §4.2 Lifecycle and Communication: Asynchronous execution loop; on refresh notification, slice manager checks overlap, retrieves, revalidates, integrates
- §4.3 Hybrid Reasoning and Validation: Architecture-agnostic; supports symbolic / probabilistic / learning-based agents. Probabilistic validators formalized as **Theorem 5.25**
- §4.4 Architecture Summary: Lightweight reference; not optimized for performance; instantiates SF's core mechanisms

**Our implementation alignment**:
- 3-subsystem architecture → **NOT** modeled. We have a single `subject/run.ps1` script with no module separation
- Asynchronous execution loop → implemented as deterministic loop with RNG-driven behavior (not truly async)
- Inference engine → **hardcoded RNG-based proposal generator**, not extensible
- Probabilistic validator (Thm 5.25) → **NOT** implemented. We have a single rejection logic

### §5.1 Preliminaries + Table 2 — ✅ primary-verified

Notation table: $\mathcal{A}$, $\mathcal{U}$, $\mathcal{O}$, $O_a$, $\mathcal{M}(t)$, $M_a(t)$, $\pi_{O_a}(\mathcal{M})$, $S_a(t)$, $P_a$, $\Delta S_a$, $\Delta S_a^{\text{valid}}$, $\tau(\Delta S_a)$, $\gamma_a$, $\mathcal{G}$, $\mathcal{T}_a$, $\mathcal{G}|_{O_a}$.

**Our implementation alignment**:
- All notation mapped (see prior RESEARCH_ALIGNMENT.md)
- $\gamma_a$ (probabilistic update generator) → **NOT** separate function; folded into simulator's RNG path

### §5.2 Deterministic Guarantees — ✅ primary-verified (Thms 5.1-5.10 + Remark 2 + Summary)

**Lemma 5.1 (Eventual Delivery)**: If $O_a \cap \text{dom}(\Delta S_b) \neq \varnothing$ then $\exists t' \geq t$ such that $\Delta S_b \subseteq M_a(t') \subseteq \pi_{O_a}(\mathcal{M}(t'))$. Assumes **reliable refresh propagation** (Assumption S2 in Appendix A.1).

**Theorem 5.2 (Monotonic Semantic Coherence)**: $\forall t, \mathcal{O} \vdash \mathcal{M}(t)$.

**Corollary 5.3 (Slice Validity Preservation)**: $\forall a \in \mathcal{A}, \exists t' \leq t$ such that $M_a(t) \subseteq \pi_{O_a}(\mathcal{M}(t'))$ and $\mathcal{O} \vdash S_a(t)$.

**Proposition 5.4 (Localized Failure Containment)**: If agent $a$ fails at $t_f$, only $S_a(t_f)$ and pending updates are lost. $\forall b \in \mathcal{A} \setminus \{a\}, \mathcal{O} \vdash S_b(t)$ for all $t \geq t_f$.

**Corollary 5.5 (Quiescence under No New Updates)**: $\exists T > t_0$ such that all $\tau(\Delta S_a)$ and retrievals complete by $T$.

**Theorem 5.6 (Slice Convergence)**: $\exists T' \geq t_0$ such that $M_a(T') = \pi_{O_a}(\mathcal{M}(t_0))$ and $M_a(t) = M_a(T')$ for all $t \geq T'$.

**Theorem 5.7 (Causal Isolation)**: $\tau(\Delta S_b) \cap O_a = \varnothing \Rightarrow M_a(t+1) = M_a(t)$.

**Proposition 5.8 (Bounded Communication)**: Communication Cost = O(d).

**Theorem 5.9 (Lower Bound on Communication)**: $\Omega(d)$.

**Corollary 5.10 (Tightness)**: Message complexity = $\Theta(d)$.

**Remark 2**: "Implementations can achieve this bound using lightweight, non-duplicating notifications followed by scoped pulls."

**Summary** (verbatim from paper): "Together, Theorems 5.2 through 5.6 establish that under reliable delivery and ontology-conformant updates, each agent's slice remains semantically coherent, aligned with relevant changes, and eventually converges to a consistent view of the global memory, without requiring centralized coordination or full synchronization."

**Our implementation alignment**:
- Lemma 5.1 → **implicitly** satisfied (reliable delivery in our model)
- Thm 5.2 → `Is-Conformant` + `Test-Invariant` (after status-in-key fix)
- Cor 5.3 → implied by Thm 5.2
- Prop 5.4 → our `clock_drift` simulates single-agent failure; cross-agent impact not formally verified
- Cor 5.5 → `lastUpdateTick` tracks quiescence
- Thm 5.6 → measured via `convergence_tick_sum / count`
- Thm 5.7 → `Test-Invariant` (status-in-key version)
- Prop 5.8 / Thm 5.9 / Cor 5.10 → `scalability_bench` shows linear in N (our empirical evidence for $\Theta(d)$ but not at the 250-agent scale)
- Summary → fully consistent with our deterministic mode behavior

### §5.3 Behavioral Equivalence — partial (Def 5.11-5.12 verified; rest via secondary)

**Definition 5.11 (Projected Global LTS)** — ✅ primary-verified:
- $\mathcal{G} = (Q, \rightarrow)$ over global memory states $\mathcal{M}(t)$
- Each transition = integration of validated update $\Delta S_a^{\text{valid}}$
- $\mathcal{G}|_{O_a}$ = LTS over projected states $\pi_{O_a}(\mathcal{M}(t))$
- Transitions restricted to updates involving entities in $O_a$

**Definition 5.12 (Agent Execution LTS)** — ⚠️ only definition header verified; body not read.

**Theorem 5.13 (Slice-Global Semantic Bisimulation)** — 🔶 secondary-verified:
- Statement (from arXiv HTML search excerpt): "By Lemma 5.1 and Assumption S3 (see Appendix A.1), there exists a stuttering bisimulation relation $\mathcal{R}_a \subseteq Q_a \times \pi_{O_a}(Q)$ such that:
$$\exists t' \leq t: (M_a(t), \pi_{O_a}(\mathcal{M}(t'))) \in \mathcal{R}_a$$"
- "The agent's local execution is stuttering bisimilar to its scoped projection of the global execution":
$$\mathcal{T}_a \dot{\sim}_{\text{st}} \mathcal{G}|_{O_a}$$"
- Proof sketch: "Initially, $M_a(0) = \pi_{O_a}(\mathcal{M}(0))$. Each local transition is either a validated proposal (reflected globally) or integration of a scoped update already committed to $\mathcal{M}(t')$ for some $t' \leq t$. By Lemma 5.1, all slice-relevant updates eventually propagate, ensuring $M_a(t)$ remains stuttering bisimilar to $\pi_{O_a}(\mathcal{M}(t'))$. Updates outside $O_a$ are ignored locally, preserving alignment. Forth and back conditions hold; see Appendix A.1 for full construction."

**Corollary 5.14 (Probabilistic Slice-Global Bisimulation)** — 🔶 secondary-verified:
- Referenced in Table 1 as Thm 5.21 (some naming inconsistency in different parts of paper).
- Statement (via emergentmind.com): "Under independent slice-based sampling $\gamma_a: S_a(t) \to \text{Dist}(\Delta S_a)$ and reliable refresh delivery, there exists a probabilistic bisimulation $\mathcal{R}_a^p$ relating the agent's pLTS $P_a$ to the projected global pLTS $P_G|_{O_a}$; denoted $P_a \sim_{\text{pbis}} P_G|_{O_a}$."
- **Probabilistic Property Preservation corollary**: "For any PCTL* formula $\Phi$ over $O_a$ (without $X$ operator): $P_G|_{O_a} \models \Pr_{\geq p}[\Phi] \implies P_a \models \Pr_{\geq p}[\Phi]$"
- **Temporal Property Preservation corollary** (for deterministic case): "For any LTL or CTL* formula $\varphi$ over $O_a$ (excluding the next operator $X$): $G|_{O_a} \models \varphi \implies T_a \models \varphi$"

**Our implementation alignment**:
- Defn 5.11 → corresponds to our `globalMem` + projection model
- Defn 5.12 → we don't model agent LTS explicitly
- Thm 5.13 → **CRITICAL GAP**: we measure empirical discrimination, not formal bisimilarity. The paper's claim is structural; ours is empirical.
- Cor 5.14/5.21 → **NOT** directly tested. We test message loss, not generator stochasticity.

### §5.4 Probabilistic Guarantees — 🔶 mostly secondary

**Theorem 5.21 (Probabilistic Slice-Global Bisimulation)** — 🔶 statement verified (see above under §5.3 Cor 5.14 — the paper uses both "Cor 5.14" and "Thm 5.21" labels for related but distinct results).

**Theorems 5.24, 5.25** — ⚪ referenced (in Remark 1) but body not verified.

**Theorem 5.28 (Dynamic Semantic Convergence)** — 🔶 statement + hypotheses verified via arXiv HTML search excerpt:

Statement: "Fix an agent $b$ with ontology slice $O_b$, and a (potentially infinite) stream of validated updates $\{\delta^{(t)}\}_{t \geq t_0}$. For each update $\delta^{(t)}$, let $\mathcal{E}^{(t)} \subseteq \mathcal{U}$ denote the set of modified semantic entities. Suppose that:
- (i) Every update is ontology-consistent and scoped to finite set $\mathcal{E}^{(t)}$;
- (ii) For each update $\delta^{(t)}$, if $O_b \cap \mathcal{E}^{(t)} \neq \varnothing$, the scoped refresh is delivered to agent $b$ with probability at least $\rho > 0$, independently across $t$;
- (iii) For each entity $x \in O_b$, the probability that $x \in \mathcal{E}^{(t)}$ at a given time step is at least $\eta > 0$, independently across $t$.

Then, with probability 1, for every entity $x \in O_b$:
$$\lim_{t \to \infty} \mathcal{M}_b(t)[x] = \mathcal{M}(t)[x]$$

Moreover, the time required for agent $b$ to receive $r$ relevant updates grows with high probability no faster than $\Theta(r/(\rho\eta))$, and the probability of delay beyond this bound decays exponentially in $r$."

Note (in proof sketch): "Lemma 5.1 assumes reliable delivery and is used in the bisimulation setting (Theorem 5.13). Theorem 5.28 does not assume universal delivery; instead, it guarantees that relevant updates are received and integrated with high probability over time."

**Our implementation alignment**:
- Thm 5.21 / Cor 5.14 → **NOT** directly tested. The distinction between reliable vs probabilistic delivery is captured implicitly via `comm_prob` param.
- Thm 5.28 → **partially matched**: our `comm_prob<1.0` simulates the probabilistic delivery (assumption ii with ρ<1). The exponential decay bound $\Theta(r/(\rho\eta))$ is **not** tested.
- Paper's $\rho$ parameter → corresponds to our `comm_prob` parameter directly
- Paper's $\eta$ (per-entity touch probability) → **not** explicitly modeled; implicit in our update selection

### §5.5 Dynamic Semantic Convergence — 🔶 partial (Thm 5.28 verified; rest secondary)

Already covered above (Thm 5.28 is in §5.5). Other content in §5.5 not independently verified.

### §6 Experimental Validation — 🔶 partial

**§6.1 Simulation Scenario** (search-and-rescue) — ⚪ not directly verified; references to n_search=50 + n_relay=100 + n_rescue=100 = 250 are from our `sources.md` L13-16 and **not** independently confirmed against paper body.

**§6.2 Simulation Setup** — ⚪ not directly verified.

**§6.3 Evaluation Criteria** — ⚪ not directly verified.

**§6.4 Results** — 🔶 partial verification:

Validation results table (from arXiv HTML search excerpt):
| Theorem / Proposition | Validation Metric | Score |
|---|---|---|
| Theorem 5.2 (Semantic Coherence) | Invalid [proposals] | 0 / 11,32[truncated, likely 0/11,325] |
| Theorem 5.7 (Causal Isolation) | Updates outside agent scope accepted | 0 |
| **Theorem 5.13 (Stuttering Bisimulation)** | **Agent projection violations** | **0 / 250** |
| **Theorem 5.21 (Probabilistic Bisimulation)** | **Validated proposals mismatched** | **0 / 1,250** |
| Proposition 5.4 (Failure Containment) | Post-removal coherence violations | 0 |

Key takeaways:
- 250 = number of agents
- 1,250 = 5× proposals per agent scenario, or 250 agents × 5 proposal types
- 11,325 = total proposals evaluated (matches abstract's "over 11,000")
- All observed violations = 0 (perfect theoretical compliance)
- Thm 5.13 metric is "Agent projection violations" — counts number of times $M_a(t) \neq \pi_{O_a}(\mathcal{M}(t'))$ for some agent $a$ at some time $t$ and prior time $t' \leq t$
- Thm 5.21 metric is "Validated proposals mismatched" — counts cases where agent's perceived validation differs from global validation

**§6.5 Communication Overhead Scaling** — ⚪ not directly verified. Abstract claims $\Theta(d)$ scaling.

**§6.6 Geometric-Tail Convergence Validation** — ⚪ not directly verified. Abstract references "convergence under probabilistic refresh" with "exponential tails on the delay distribution" (Thm 5.28).

**Our implementation alignment** (with §6 results):
- Our simulator at N=10 / seed=42 produces lp=2553, gh=5, fgh=0, metric=1.0
- Our **N=256** test produced lp=65182 with metric=1.0 (matches paper's 250-agent claim qualitatively)
- Our **scalability_bench** at N=6,12,24,48 shows linear in N (matches paper's $\Theta(d)$ claim)
- We do **NOT** measure:
  - Agent projection violations (Thm 5.13 metric)
  - Validated proposals mismatched (Thm 5.21 metric)
  - Post-removal coherence (Prop 5.4 metric)
  - Geometric-tail delay distribution

### §7 Discussion and Future Work — ⚪ not directly verified

Three subsections (per TOC):
- §7.1 Practical Deployment Considerations: "Robustness to Asynchrony and Adversarial Conditions" + "Challenges of Scoped Delivery"
- §7.2 Expressivity, Generality, and Ontology Evolution: "Illustrative Application" + "Ontology Evolution and Versioning" + "Generalization and Portability"
- §7.3 Behavioral Implications and Coordination Guarantees: "Enabling Richer Local Reasoning" + "Slice Overlap and Convergence Tradeoff"

### §8 Conclusion — ⚪ not directly verified

### Appendix A Full Proofs — ⚪ not directly verified (only TOC headers):
- A.1 Proof of Theorem (Slice-Global Stuttering Bisimulation): Relation definition, Label agreement, Forth direction, Back direction, Conclusion
- A.2 Proof of Theorem (Probabilistic Slice-Global Bisimulation): 1. Relation and coupling, 2. Label agreement, 3. Forth/back clauses, 4. Conclusion
- A.3 Proof of Theorem (Slice-Local Completeness for Safety Properties): Restatement, Key lemmas, Proof

### Appendix B Reference Architecture Detail — ⚪ not directly verified

### Appendix C Experimental Methodology — ⚪ not directly verified
- C.1 Environment and Initial Conditions
- C.2 Ontology and Slice Configuration
- C.3 Agent Observations, Actions, and Policies (Search agents, Relay agents, Rescue agents)
- C.4 Asynchrony, Timers, and Execution Flow
- C.5 Global Memory, Validation, and Logging
- C.6 Tunable Experimental Parameters

### Appendix D Online Resources — ⚪ not directly verified

### References — ⚪ not directly verified (only some citation IDs extracted from Table 1 footnotes)

---

## 3. The CRITICAL honest gap: we measure discrimination, not bisimulation

The paper's headline claim (Thm 5.13, Thm 5.21) is **structural**: a bisimulation relation exists between local agent traces and projected global traces. This is a **formal statement** that requires:
1. Constructing a bisimulation relation $\mathcal{R}_a$
2. Verifying the forth/back conditions across all transitions
3. Showing that for each local step there exists a (possibly stuttering) global step keeping the pair in $\mathcal{R}_a$

Our simulator measures **empirical discrimination**: `clean_hold_rate × (1 - failure_hold_rate)`. This is **NOT** a bisimulation test. It only confirms that the system behaves qualitatively as the bisimulation theorem predicts.

To **actually verify** Thm 5.13, we would need to implement the bisimulation game:
1. For each agent $a$, observe the local trace $\pi_{O_a}(\mathcal{M}(t_1)), \pi_{O_a}(\mathcal{M}(t_2)), \ldots$
2. For each observed transition, verify that the agent's next local state corresponds to a (possibly stuttering) sequence of global state transitions
3. Count mismatches → paper observes 0/250

This is a **directly implementable** test that would close the headline gap. The paper's validation results table provides the exact metrics to use.

---

## 4. Summary table — what we ship vs what the paper claims

| Paper claim | Our implementation | Verification status |
|---|---|---|
| Defns 3.1-3.5 (memory projection, slice, proposal, validation, refresh) | Mapped to code | ✅ verified |
| Remark 1 (deterministic + probabilistic stutter) | `-CommProb<1.0` | ✅ behaviorally matched |
| Thm 5.2 (Monotonic Semantic Coherence) | `Is-Conformant` + `Test-Invariant` | ✅ verified |
| Thm 5.6 (Slice Convergence) | `lastUpdateTick` | ✅ proxy metric |
| Thm 5.7 (Causal Isolation) | `Test-Invariant` (status-in-key) | ✅ verified |
| Thm 5.9 + Cor 5.10 (Θ(d) communication) | `scalability_bench` | ✅ empirically verified at small N |
| **Thm 5.13 (Stuttering Bisimulation)** | **Not formally tested** | ❌ **CRITICAL GAP** |
| **Thm 5.21 (Probabilistic Bisimulation)** | **Not formally tested** | ❌ **CRITICAL GAP** |
| Thm 5.28 (Dynamic Semantic Convergence) | `-CommProb<1.0`; exponential decay **not** tested | 🔶 partial |
| Reference architecture (3-subsystem agent) | Single-script, no module separation | ❌ not modeled |
| 250-agent search-and-rescue | N=256 verified empirically; SAR topology **not** implemented | 🔶 partial |
| 11,325 validated updates | 6,510 at N=256; smaller scale | ⚪ scale mismatch |
| Thm 12 (Global property completeness) | Not cited or measured | ❌ missing |
| Hybrid reasoning (§4.3) | Single hardcoded proposal logic | ❌ not modeled |

---

## 5. Honest assessment

**What's good**:
- The deterministic guarantees (Thms 5.2, 5.6, 5.7, 5.9) are operationally implemented and behaviorally verified
- The probabilistic stutter mechanism (Remark 1) is captured via `comm_prob`
- Communication scaling matches the paper's claim at small N
- The validation framework (Defns 3.1-3.5) is faithfully instantiated in code

**What's missing**:
- **No formal bisimulation test** — we measure discrimination, not bisimilarity
- No SAR scenario, no n_search/n_relay/n_rescue topology
- No geometric-tail convergence validation
- No Thm 12 (Global property completeness) reference
- No reference architecture 3-subsystem separation
- No formal proof verification (Appendix A)

**For an MVP / single-user verification tool**: this is sufficient. The user can run the simulator, see metric=1.0, and trust that it captures the qualitative behavior the paper describes.

**For a "paper-faithful reproduction"**: we would need to add bisimulation-game verification (Thm 5.13), probabilistic-bisimulation verification (Thm 5.21), and the SAR scenario. That's ~2-4 weeks of work.

---

## 6. Suggested reading order for a new reviewer

1. `manifest-entry.md` — manifest contract
2. `cat-feasibility-verdict.md` — D-classification (why this is "neither A nor B nor C")
3. `concept-description.md` — 4 key concepts in Korean
4. `per-project-assessment.md` — staged rollout strategy
5. `project-description.md` — what_is_this / what_to_build / why_it_matters
6. `cat-meta-snippet.md` — cat12 ecosystem position + shared interface proposal
7. **THIS FILE (`RESEARCH_ALIGNMENT.md`)** — paper-vs-code map + honest gap
8. Zaichyk 2026 paper (29 pages) — primary source
9. `STANDARD_ARTIFACT_DRAFT.md` — what we built
10. `subject/run.ps1` — the implementation

---

## 7. Verification gaps to address in a follow-up session

If user wants 100% primary-verified comparison:
- Fetch arXiv HTML with different anchor/strategy to get §5.3 body past Def 5.12
- Fetch §5.4 body (Thms 5.22-5.27 + supporting results)
- Fetch §5.5 body (Thm 5.28 proof sketch + supporting lemmas)
- Fetch §6 full text (6 subsections)
- Fetch §7 Discussion
- Fetch Appendix A (proofs)
- Fetch Appendix C (experimental methodology)

Each fetch is ~50% likely to truncate; multiple rounds may be needed. Alternative: download PDF and use pdftotext, or use Semantic Scholar API.
