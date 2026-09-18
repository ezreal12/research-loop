# subject/probe-cor-5.14-ltl.ps1 -- Cor 5.14 (Temporal Property Preservation) gap probe
#
# Wave 4 P3 #11 / adversarial findings A1 (Row 7) + A5 (Coverage Map).
#
# This is a STUB probe. The paper claim Cor 5.14 -- "Temporal Property
# Preservation" -- is a corollary of Thm 5.13 that asserts: for any temporal
# logic formula phi (LTL or CTL*) over entities in O_a, G|_{O_a} |= phi
# implies T_a |= phi.
#
# Reference (verified this turn via webfetch against arxiv.org/html/2601.12580v1):
#   - Section 5.3 "Behavioral Equivalence" (TOC entry, anchor #S5.SS3)
#   - Cor 5.14 header at html line 1202: "Corollary 5.14 (Temporal Property Preservation)."
#   - Proof-sketch cites Thm 5.13 + Kupferman et al. 2000 (stuttering preserves
#     LTL and CTL*\{X}); html lines 1228-1230.
#   - Footnote 1 on Cor 5.14 (html line 1220-1222): "For CTL*, stuttering
#     preservation holds for all formulas that do not use the next-state operator X"
#
# URL: https://arxiv.org/abs/2601.12580 (Zaichyk 2026)
#
# No LTL/CTL* checker exists in the repo. The minimal PS 5.1 implementable
# stub would require a CTL* parser + model checker + counter-example trace
# generator; PowerShell scripts in this repo do not contain any such component.
# Closure over Cor 5.14 is therefore JUSTIFIED ONLY VIA the Thm 5.13 +
# Thm 5.21 chain (already verified in probe-bisimulation.ps1 and
# probe-pLTS-coupling.ps1) -- i.e., preservation is asserted by mathematical
# citation, NOT by directly evaluating an LTL/CTL* formula on the LTS
# produced here.
#
# Output keys match the convention used by the verified probes
# (probe-bisimulation.ps1, probe-pLTS-coupling.ps1, etc.):
# key=value lines, plus a final VERDICT line.

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [Text.UTF8Encoding]::UTF8
$root = if ($Root) { $Root } else { $PSScriptRoot }

Write-Output "=== Cor 5.14 (Temporal Property Preservation) -- STUB PROBE ==="
Write-Output ""

# Honest self-attestation that the gap exists.
Write-Output "cor514_status=NOT_COVERED"
Write-Output "cor514_paper_section=Section 5.3 Behavioral Equivalence (anchor #S5.SS3)"
Write-Output "cor514_paper_anchor=S5.Thmtheorem14"
Write-Output "cor514_paper_claim=Let phi be any LTL/CTL* formula over O_a. If G|_{O_a} |= phi, then T_a |= phi."
Write-Output "cor514_required=LTL/CTL* checker (Buchi automaton, model checker, or SMT-backed path solver)"
Write-Output "cor514_available=NO (PS 5.1 only, no SAT/SMT/Z3)"
Write-Output "cor514_preservation_justified_via=Thm 5.13 + Thm 5.21 bisimulation chain (Kupferman 2000 stuttering-LTL preservation); NOT direct LTL/CTL* evaluation"
Write-Output "cor514_stuttering_quantifier=LTL preserved exactly; CTL* preserved only on CTL* minus {X} subset (paper footnote 1, html line 1220)"
Write-Output "cor514_upstream_check=subject/probe-bisimulation.ps1 (Thm 5.13 verifier, PASS)"
Write-Output "cor514_gap_class=DOWNGRADED-TO-STUB"
Write-Output "cor514_would_require=CTL* parser + transition-system evaluator + counter-example generator (out of scope for PS 5.1 stub)"
Write-Output "cor514_url_reference=https://arxiv.org/abs/2601.12580"
Write-Output "cor514_verdict=DOWNGRADED-TO-STUB"

# Stable, parseable key=value block (so downstream parsers can rely on it
# without re-reading the prose above).
$kv = @(
    "cor514_status=NOT_COVERED"
    "cor514_paper_section=Section 5.3 Behavioral Equivalence (anchor #S5.SS3)"
    "cor514_paper_anchor=S5.Thmtheorem14"
    "cor514_paper_claim=Let phi be any LTL/CTL* formula over O_a. If G|_{O_a} |= phi, then T_a |= phi."
    "cor514_required=LTL/CTL* checker (Buchi automaton, model checker, or SMT-backed path solver)"
    "cor514_available=NO (PS 5.1 only, no SAT/SMT/Z3)"
    "cor514_preservation_justified_via=Thm 5.13 + Thm 5.21 bisimulation chain (Kupferman 2000 stuttering-LTL preservation); NOT direct LTL/CTL* evaluation"
    "cor514_stuttering_quantifier=LTL preserved exactly; CTL* preserved only on CTL* minus {X} subset (paper footnote 1, html line 1220)"
    "cor514_upstream_check=subject/probe-bisimulation.ps1 (Thm 5.13 verifier, PASS)"
    "cor514_gap_class=DOWNGRADED-TO-STUB"
    "cor514_would_require=CTL* parser + transition-system evaluator + counter-example generator (out of scope for PS 5.1 stub)"
    "cor514_url_reference=https://arxiv.org/abs/2601.12580"
    "cor514_verdict=DOWNGRADED-TO-STUB"
)

$outPath = Join-Path $root 'output_cor514.txt'
[IO.File]::WriteAllLines($outPath, $kv, (New-Object Text.UTF8Encoding($false)))
Write-Output ""
Write-Output "wrote $outPath"
Write-Output ""
Write-Output "VERDICT: Cor 5.14 (LTL/CTL* Preservation) is DOWNGRADED-TO-STUB -- no LTL/CTL* checker exists in this repo; preservation is asserted via the Thm 5.13 + Thm 5.21 chain only."
exit 0
