# subject/probe-thm-5.15-safety.ps1 -- Thm 5.15 (Slice-Local Completeness for Safety) gap probe
#
# Wave 4 P3 #11 / adversarial findings A1 (Row 6) + A5 (Coverage Map).
#
# This is a STUB probe. The paper claim Thm 5.15 -- "Slice-Local Completeness
# for Safety Properties" -- asserts: let phi be any safety property expressible
# in temporal logic over O, and let {O_a}_{a in A} cover O. Then if every
# agent's local execution trace satisfies phi, the global execution also
# satisfies phi. Formally: forall a in A, T_a |= phi => G |= phi.
#
# Reference (verified this turn via webfetch against arxiv.org/html/2601.12580v1):
#   - Section 5.3 "Behavioral Equivalence" (TOC entry, anchor #S5.SS3)
#   - Thm 5.15 header at html line 1234: "Theorem 5.15 (Slice-Local Completeness for Safety Properties)."
#   - Equation (12): forall a in A, T_a |= phi => G |= phi  (html line 1244)
#   - Proof sketch uses bad-prefix argument (html line 1253): "Suppose,
#     for contradiction, that the global execution G violates the safety
#     property phi. Then there exists a finite bad prefix pi = G(0),...,G(k)
#     that violates phi."
#   - Full proof in Appendix A.3, anchor #A1.SS3 (html line 2192: "A.3. Proof of
#     Theorem 12 (Slice-Local Completeness for Safety Properties)")
#
# URL: https://arxiv.org/abs/2601.12580 (Zaichyk 2026)
#
# No safety-property evaluator (bad-prefix detector, finite-state automaton
# monitor, or bounded model checker) exists in the repo. The minimal PS 5.1
# implementable stub would require a safety-automaton parser + per-agent
# prefix scan + global prefix aggregation; PowerShell scripts in this repo
# contain no such component.
#
# The paper itself notes (html line 1265, Summary paragraph of Section 5.3) that
# Thm 5.15 = "global safety can be verified slice-by-slice" given the
# bisimulation foundation of Thm 5.13. So the proof chain is:
#   5.13 (bisimulation) + Thm 5.15 statement => slice-local safety check is
#   SUFFICIENT but not directly instantiated here. The proposer verifier
#   in subject/lib/SF.ps1 enforces ontology-conformant updates but does
#   not parse or evaluate temporal-logic safety formulas.
#
# Output keys match the convention used by the verified probes
# (probe-bisimulation.ps1, probe-pLTS-coupling.ps1, etc.):
# key=value lines, plus a final VERDICT line.

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [Text.UTF8Encoding]::UTF8
$root = if ($Root) { $Root } else { $PSScriptRoot }

Write-Output "=== Thm 5.15 (Slice-Local Completeness for Safety) -- STUB PROBE ==="
Write-Output ""

# Honest self-attestation that the gap exists.
Write-Output "thm515_status=NOT_COVERED"
Write-Output "thm515_paper_section=Section 5.3 Behavioral Equivalence (anchor #S5.SS3)"
Write-Output "thm515_paper_anchor=S5.Thmtheorem15"
Write-Output "thm515_paper_claim=Let {O_a}_{a in A} cover O. If every agent's execution trace satisfies phi locally, then the global execution G satisfies phi."
Write-Output "thm515_paper_formula=forall a in A, T_a |= phi => G |= phi  (Eq. 12)"
Write-Output "thm515_proof_strategy=contradiction via bad-prefix projection (paper html line 1253)"
Write-Output "thm515_required=Safety property evaluator (bad-prefix detection, finite-state automaton, or bounded model checker)"
Write-Output "thm515_available=NO (PS 5.1 only; SF.ps1 ontology validator is not a temporal-logic safety checker)"
Write-Output "thm515_preservation_justified_via=COROLLARY (claim subsumed by Cor 5.14 + bisimulation chain); proof sketch relies on Thm 5.13"
Write-Output "thm515_full_proof=Appendix A.3 (anchor #A1.SS3, html line 2192)"
Write-Output "thm515_upstream_check=subject/probe-bisimulation.ps1 (Thm 5.13 verifier, PASS)"
Write-Output "thm515_gap_class=DOWNGRADED-TO-STUB"
Write-Output "thm515_would_require=safety-automaton parser + per-agent prefix scan + global prefix aggregation (out of scope for PS 5.1 stub)"
Write-Output "thm515_url_reference=https://arxiv.org/abs/2601.12580"
Write-Output "thm515_verdict=DOWNGRADED-TO-STUB"

# Stable, parseable key=value block (so downstream parsers can rely on it
# without re-reading the prose above).
$kv = @(
    "thm515_status=NOT_COVERED"
    "thm515_paper_section=Section 5.3 Behavioral Equivalence (anchor #S5.SS3)"
    "thm515_paper_anchor=S5.Thmtheorem15"
    "thm515_paper_claim=Let {O_a}_{a in A} cover O. If every agent's execution trace satisfies phi locally, then the global execution G satisfies phi."
    "thm515_paper_formula=forall a in A, T_a |= phi => G |= phi  (Eq. 12)"
    "thm515_proof_strategy=contradiction via bad-prefix projection (paper html line 1253)"
    "thm515_required=Safety property evaluator (bad-prefix detection, finite-state automaton, or bounded model checker)"
    "thm515_available=NO (PS 5.1 only; SF.ps1 ontology validator is not a temporal-logic safety checker)"
    "thm515_preservation_justified_via=COROLLARY (claim subsumed by Cor 5.14 + bisimulation chain); proof sketch relies on Thm 5.13"
    "thm515_full_proof=Appendix A.3 (anchor #A1.SS3, html line 2192)"
    "thm515_upstream_check=subject/probe-bisimulation.ps1 (Thm 5.13 verifier, PASS)"
    "thm515_gap_class=DOWNGRADED-TO-STUB"
    "thm515_would_require=safety-automaton parser + per-agent prefix scan + global prefix aggregation (out of scope for PS 5.1 stub)"
    "thm515_url_reference=https://arxiv.org/abs/2601.12580"
    "thm515_verdict=DOWNGRADED-TO-STUB"
)

$outPath = Join-Path $root 'output_thm515.txt'
[IO.File]::WriteAllLines($outPath, $kv, (New-Object Text.UTF8Encoding($false)))
Write-Output ""
Write-Output "wrote $outPath"
Write-Output ""
Write-Output "VERDICT: Thm 5.15 (Slice-Local Completeness for Safety) is DOWNGRADED-TO-STUB -- no safety property evaluator exists; the slice-by-slice verification strategy is asserted via Thm 5.13 chain only."
exit 0
