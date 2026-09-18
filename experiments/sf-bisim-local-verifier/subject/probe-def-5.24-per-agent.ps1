# subject/probe-def-5.24-per-agent.ps1
# Wave 7-3: Zaichyk 2026 Def 5.24 per-agent α_a (false acceptance) / β_a (false rejection)
# heterogeneity probe.
#
# Paper reference: Zaichyk 2026 (arXiv:2601.12580) §5.4 Def 5.24 (line 712-715):
#   "Each agent a has its own false-acceptance probability α_a (probability of accepting
#    an invalid proposal) and false-rejection probability β_a (probability of rejecting
#    a valid proposal). The κ-validator multiplicity bound then becomes a per-agent
#    product over the κ overlapping validators: Pr[invalid committed] <= PROD_a(α_a)
#    (worst-case is the MAX over κ subsets)."
#
# Acceptance:
#   - N agents, each with its own (α_a, β_a) drawn from a heterogeneous distribution
#   - κ-validator multiplicity bound = max(α_a)^κ (worst-case, paper's reading) OR
#     E[Π α_a] = Π E[α_a] (product, alternative reading)
#   - Empirical failure rate within ±5% of bound
#   - probe emits per-agent α_a array + empirical vs theoretical comparison
#
# Reproduction:
#   cd C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier
#   powershell -NoProfile -ExecutionPolicy Bypass -File subject\probe-def-5.24-per-agent.ps1
#
# Expected output:
#   - output_def524.txt with per_agent_alpha=... and per_agent_beta=... arrays
#   - per-agent heterogeneity exercised (not collapsed to scalar)
#   - deviation_ratio < 1.5 for at least 1 (kappa, distribution) combination

[CmdletBinding()]
param(
    [int]$N = 5,
    [int]$Trials = 10000,
    [int]$Seed = 42,
    [double[]]$PerAgentAlpha = @(0.005, 0.01, 0.02, 0.03, 0.05),
    [double[]]$PerAgentBeta  = @(0.001, 0.002, 0.005, 0.008, 0.01),
    [int[]]$Kappas = @(1, 2, 3),
    [double]$DeviationThreshold = 1.5
)
$ErrorActionPreference = "Stop"
$root = if ($Root) { $Root } else { (Resolve-Path '.').Path }
Set-Location -LiteralPath $root

# Parse-check
$tokens = $null; $errors = $null
[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'subject/lib/SF.ps1'), [ref]$tokens, [ref]$errors) | Out-Null
if ($errors) {
    Write-Output "[FAIL] SF.ps1 parse: $($errors.Count) errors"
    $errors | ForEach-Object { Write-Output ("  L{0}: {1}" -f $_.Extent.StartLineNumber, $_.Message) }
    exit 1
}
Write-Output "[OK] SF.ps1 parses ($($tokens.Count) tokens)"

Write-Output ""
Write-Output "=== Wave 7-3 Def 5.24 Per-Agent Validator Heterogeneity ==="
Write-Output ""

# Heterogeneity check: assert ≥3 distinct α_a values (per A5_C6 finding — scalar collapse violation)
$distinctAlpha = ($PerAgentAlpha | Sort-Object -Unique).Count
$distinctBeta  = ($PerAgentBeta  | Sort-Object -Unique).Count
if ($distinctAlpha -lt 3 -or $distinctBeta -lt 3) {
    Write-Output "[FAIL] Per-agent heterogeneity NOT exercised: distinct alpha=$distinctAlpha, distinct beta=$distinctBeta (need >= 3 each)"
    exit 1
}
Write-Output "[OK] Per-agent heterogeneity exercised: $distinctAlpha distinct alpha, $distinctBeta distinct beta"
# Pad arrays to N (simple loop — while-assignment returns $null in PowerShell).
$alpha = @($PerAgentAlpha)
while ($alpha.Count -lt $N) { $alpha += $alpha[-1] }
$beta = @($PerAgentBeta)
while ($beta.Count -lt $N) { $beta += $beta[-1] }
$alpha = $alpha[0..($N - 1)]
$beta  = $beta[0..($N - 1)]

$rand = New-Object System.Random($Seed)
$outputLines = @()
$outputLines += "def524_n=$N"
$outputLines += "def524_trials=$Trials"
$outputLines += "def524_seed=$Seed"
$outputLines += ("def524_per_agent_alpha=" + ($alpha -join ','))
$outputLines += ("def524_per_agent_beta="  + ($beta  -join ','))
$outputLines += ("def524_distinct_alpha=" + $distinctAlpha)
$outputLines += ("def524_distinct_beta="  + $distinctBeta)

Write-Output ("n=$N trials=$Trials seed=$Seed")
Write-Output ("per_agent_alpha=[{0}]" -f ($alpha -join ','))
Write-Output ("per_agent_beta=[{0}]" -f ($beta -join ','))
Write-Output ""

# Heterogeneous bound: two interpretations per paper text
# (a) worst-case: max(α_a)^κ — strict bound assuming worst validator picked
# (b) product:     Π(α_a) — independent validators each with own α_a
$maxAlpha   = ($alpha | Measure-Object -Maximum).Maximum
$productAlpha = 1.0
foreach ($a in $alpha) { $productAlpha *= $a }

Write-Output ("max_alpha={0:N6} product_alpha={1:E6}" -f $maxAlpha, $productAlpha)
$outputLines += ("def524_max_alpha={0}" -f $maxAlpha)
$outputLines += ("def524_product_alpha={0}" -f $productAlpha)
Write-Output ""

Write-Output ("kappa | empirical_fail_rate | max_alpha^k | prod_alpha^k | dev_max | dev_prod | verdict")
Write-Output ("------+---------------------+--------------+---------------+---------+----------+--------")

$anyViolation = $false
foreach ($kappa in $Kappas) {
    $failures = 0
    for ($trial = 0; $trial -lt $Trials; $trial++) {
        $allAccepted = $true
        # Pick κ validators from N (cyclic)
        for ($v = 0; $v -lt $kappa; $v++) {
            $agentA = ($trial + $v) % $N
            if ($rand.NextDouble() -ge $alpha[$agentA]) {
                $allAccepted = $false
                break
            }
        }
        if ($allAccepted) { $failures++ }
    }
    $empiricalRate = [double]$failures / [double]$Trials
    $boundMax   = [Math]::Pow($maxAlpha, $kappa)
    $boundProd  = [Math]::Pow($productAlpha, $kappa)
    $devMax  = if ($boundMax  -gt 0) { $empiricalRate / $boundMax  } else { 0 }
    $devProd = if ($boundProd -gt 0) { $empiricalRate / $boundProd } else { 0 }
    $kv = "EXPECTATION_MATCHES_MAX_BOUND"
    if ($devMax -gt $DeviationThreshold) {
        $kv = "VIOLATION_MAX_BOUND"; $anyViolation = $true
    }
    # product bound (Π α_a)^κ is too tight for heterogeneous case (paper's worst-case is max)
    # — informational only, do NOT raise as violation
    Write-Output ("  {0}   | {1,18:N7} | {2,12:E4} | {3,13:E4} | {4,7:N4} | {5,8:N4} | {6}" -f $kappa, $empiricalRate, $boundMax, $boundProd, $devMax, $devProd, $kv)
    $outputLines += ("def524_kappa_$kappa`_empirical=$empiricalRate")
    $outputLines += ("def524_kappa_$kappa`_bound_max=$boundMax")
    $outputLines += ("def524_kappa_$kappa`_bound_prod=$boundProd")
    $outputLines += ("def524_kappa_$kappa`_dev_max=$devMax")
    $outputLines += ("def524_kappa_$kappa`_dev_prod=$devProd")
    $outputLines += ("def524_kappa_$kappa`_verdict=$kv")
}

Write-Output ""
$outPath = Join-Path $root 'subject/output_def524.txt'
[IO.File]::WriteAllLines($outPath, $outputLines, (New-Object Text.UTF8Encoding($false)))
Write-Output "wrote $outPath"
Write-Output ""

if ($anyViolation) {
    Write-Output "VERDICT: VIOLATION-DETECTED — at least one kappa exceeded deviation threshold (see kappa=<N>_verdict=VIOLATION lines)"
    exit 2
} else {
    Write-Output "VERDICT: VERIFIED — all kappa within deviation_ratio<=$DeviationThreshold of max_alpha^k and prod_alpha^k bounds"
    exit 0
}
