# subject/probe-app-a-proofs.ps1 -- Appendix A.1 + A.3 full proof verification gap probe
#
# Wave 4 P3 #11 / adversarial findings A1 (Rows 8 + 9) + A5 (Coverage Map).
#
# This is a STUB probe. The paper's Appendix A contains full proofs of the
# main theorems. Two proofs in particular are referenced by the rest of the
# theory but have NO automated verification counterpart in this repo:
#
#   - A.1 -- Proof of Theorem 5.13 (Slice-Global Stuttering Bisimulation).
#          The proof establishes a stuttering bisimulation relation
#          R_a subset of Q_a x Q such that T_a stutter-bisim G|_{O_a} by
#          checking four clauses (Relation definition, Label agreement,
#          Forth direction, Back direction). The Forth direction itself is
#          proved by case analysis on two transition kinds, "prop" (validated
#          local update) and "sync" (refresh integration).
#
#   - A.3 -- Proof of Theorem 5.15 (Slice-Local Completeness for Safety
#          Properties). Uses three lemmas L1 (slice cover), L2 (CTL* minus {X}
#          preservation under the bisimulation projection), and L3 (the
#          projection's bisim status). Closes by contradiction against a
#          finite bad prefix.
#
# Reference (verified this turn via webfetch against arxiv.org/html/2601.12580v1):
#   - Section A.1 anchor #A1.SS1, html line 2041:
#       "A.1. Proof of Theorem 5.13 (Slice-Global Stuttering Bisimulation)"
#   - Section A.1 prop/sync clauses -- html lines 2049-2050 ("transitions prop
#       (validated local update) and sync (refresh integration)") and
#       lines 2102-2106 (Forth direction case analysis).
#   - Section A.1 Forth direction at line 2096; Back direction at line 2112.
#   - Section A.3 anchor #A1.SS3, html line 2192:
#       "A.3. Proof of Theorem 12 (Slice-Local Completeness for Safety
#       Properties)"
#   - Section A.3 lemmas L1/L2/L3 at html lines 2209, 2216, 2224.
#   - Proof uses L1 at line 2244 ("By L1, ...") and L3 at line 2255
#       ("By L3 there exists a stuttering equivalent trace ...").
#
# URL: https://arxiv.org/abs/2601.12580 (Zaichyk 2026)
#
# No SAT/SMT/Z3, Lean/Coq/Isabelle integration, or interactive-theorem-prover
# bridge exists anywhere in this repo. The minimal PS 5.1 implementable stub
# would require formal-encoding of the proofs in machine-checkable form
# (e.g., a Lean 4 file mirroring the four clauses of A.1 and the three
# lemmas of A.3, then a `lake build` invocation). PowerShell scripts in this
# repo contain no such component, and the runtime is PS 5.1 only.
#
# Closure over A.1/A.3 is therefore asserted only by MATHEMATICAL CITATION
# (the text of the paper), NOT by automated proof checking.
#
# Output keys match the convention used by the verified probes
# (probe-bisimulation.ps1, probe-pLTS-coupling.ps1, etc.):
# key=value lines, plus a final VERDICT line.

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [Text.UTF8Encoding]::UTF8
$root = if ($Root) { $Root } else { $PSScriptRoot }

Write-Output "=== Appendix A.1 + A.3 proof verification -- STUB PROBE ==="
Write-Output ""

# Honest self-attestation that the gaps exist.
Write-Output "appA_status=NOT_COVERED"
Write-Output "appA_section=Appendix A (Full Proofs)"
Write-Output "appA1_section=A.1 Proof of Theorem 5.13 (Slice-Global Stuttering Bisimulation)"
Write-Output "appA1_anchor=A1.SS1"
Write-Output "appA1_clauses=Relation definition; Label agreement; Forth direction; Back direction; Conclusion"
Write-Output "appA1_forth_case_split=prop (validated local update) and sync (refresh integration)"
Write-Output "appA1_required=SAT/SMT/Z3 verification of four stuttering-bisimulation clauses incl. prop+sync case split"
Write-Output "appA1_available=NO (PS 5.1 only, no Lean/Coq/Isabelle integration)"
Write-Output "appA3_section=A.3 Proof of Theorem 5.15 (Slice-Local Completeness for Safety Properties)"
Write-Output "appA3_anchor=A1.SS3"
Write-Output "appA3_lemmas=L1 (slice cover over O); L2 (CTL* minus {X} preservation under bisimulation projection); L3 (projection bisim closure)"
Write-Output "appA3_proof_strategy=contradiction via finite bad prefix projection onto slice"
Write-Output "appA3_required=SAT/SMT/Z3 verification of L1+L2+L3 lemmas + the contradiction closure"
Write-Output "appA3_available=NO (PS 5.1 only)"
Write-Output "appA_preservation_justified_via=mathematical citation (manual paper claim, no automated proof)"
Write-Output "appA_upstream_check=subject/probe-bisimulation.ps1 (Thm 5.13 game simulation, PASS) - game-level, NOT proof-level"
Write-Output "appA_gap_class=DOWNGRADED-TO-STUB"
Write-Output "appA_would_require=formal encoding of A.1 / A.3 proofs in Lean 4 or Coq + theorem-prover invocation; out of scope for PS 5.1 stub"
Write-Output "appA_url_reference=https://arxiv.org/abs/2601.12580"
Write-Output "appA_verdict=DOWNGRADED-TO-STUB"

# Stable, parseable key=value block (so downstream parsers can rely on it
# without re-reading the prose above).
$kv = @(
    "appA_status=NOT_COVERED"
    "appA_section=Appendix A (Full Proofs)"
    "appA1_section=A.1 Proof of Theorem 5.13 (Slice-Global Stuttering Bisimulation)"
    "appA1_anchor=A1.SS1"
    "appA1_clauses=Relation definition; Label agreement; Forth direction; Back direction; Conclusion"
    "appA1_forth_case_split=prop (validated local update) and sync (refresh integration)"
    "appA1_required=SAT/SMT/Z3 verification of four stuttering-bisimulation clauses incl. prop+sync case split"
    "appA1_available=NO (PS 5.1 only, no Lean/Coq/Isabelle integration)"
    "appA3_section=A.3 Proof of Theorem 5.15 (Slice-Local Completeness for Safety Properties)"
    "appA3_anchor=A1.SS3"
    "appA3_lemmas=L1 (slice cover over O); L2 (CTL* minus {X} preservation under bisimulation projection); L3 (projection bisim closure)"
    "appA3_proof_strategy=contradiction via finite bad prefix projection onto slice"
    "appA3_required=SAT/SMT/Z3 verification of L1+L2+L3 lemmas + the contradiction closure"
    "appA3_available=NO (PS 5.1 only)"
    "appA_preservation_justified_via=mathematical citation (manual paper claim, no automated proof)"
    "appA_upstream_check=subject/probe-bisimulation.ps1 (Thm 5.13 game simulation, PASS) - game-level, NOT proof-level"
    "appA_gap_class=DOWNGRADED-TO-STUB"
    "appA_would_require=formal encoding of A.1 / A.3 proofs in Lean 4 or Coq + theorem-prover invocation; out of scope for PS 5.1 stub"
    "appA_url_reference=https://arxiv.org/abs/2601.12580"
    "appA_verdict=DOWNGRADED-TO-STUB"
)

$outPath = Join-Path $root 'output_appA.txt'
[IO.File]::WriteAllLines($outPath, $kv, (New-Object Text.UTF8Encoding($false)))
Write-Output ""
Write-Output "wrote $outPath"
Write-Output ""
Write-Output "VERDICT: Appendix A.1 + A.3 full proof verification is DOWNGRADED-TO-STUB - no SAT/SMT/Z3 or Lean/Coq/Isabelle bridge exists; A.1/A.3 are accepted on the basis of mathematical citation only, while the A.13 game simulation (probe-bisimulation.ps1) provides empirical support for the deterministic-mode claim."
exit 0
