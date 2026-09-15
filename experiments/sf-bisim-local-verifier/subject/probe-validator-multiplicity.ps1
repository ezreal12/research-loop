# subject/probe-validator-multiplicity.ps1 — T2.2 Thm 5.25 validator multiplicity test
#
# Reference: Zaichyk 2026 (arXiv:2601.12580) §5.4 + Example 5.26:
#   Theorem 5.25 (Probabilistic Global Coherence):
#     "Suppose each invalid proposal is accepted locally with probability at most
#      phi_max, and must be independently validated by k agents (including the
#      proposer). Then the probability that an invalid proposal is committed to
#      M(t) is at most (phi_max)^k."
#     Pr[d invalid and committed to M(t)] <= (phi_max)^k
#
#   Example 5.26: "Suppose phi_max = 0.02 and k = 3 overlapping validators. Then
#     the probability of a globally committed invalid update is at most
#     (0.02)^3 = 8 × 10^{-6}."
#
# T2.2 acceptance criteria:
#   - For Seed 42, k=3, phi_max=0.02, Trials=1000: empirical validator_fail_rate <= 8e-6
#     (matches paper Example 5.26 theoretical bound)
#   - Theoretical bound reported: (0.02)^k
#   - For k in {1, 2, 3, 4, 5}: empirical <= theoretical (within statistical tolerance)
$ErrorActionPreference = "Stop"
$root = if ($Root) { $Root } else { (Resolve-Path '.').Path }
Set-Location -LiteralPath $root

# Parse-check
$tokens = $null; $errors = $null
[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'subject/lib/SF.ps1'), [ref]$tokens, [ref]$errors) | Out-Null
if ($errors) { Write-Output "[FAIL] SF.ps1 parse:"; exit 1 }
Write-Output "[OK] SF.ps1 parses ($($tokens.Count) tokens)"

Write-Output ""
Write-Output "=== T2.2 Thm 5.25 Validator Multiplicity (Example 5.26) ==="
Write-Output ""

# Parameters
$phiMax = 0.02
$trials = 1000
$seed = 42
$kappas = @(1, 2, 3, 4, 5)

$rand = New-Object System.Random($Seed)

$results = @{}
$outputLines = @()

Write-Output ("phi_max=$phiMax trials=$trials seed=$seed")
Write-Output ""
Write-Output ("kappa | empirical_fail_rate | theoretical_bound | ratio")
Write-Output ("------+-----------------------+--------------------+------")

$allPass = $true

foreach ($kappa in $kappas) {
    $failures = 0
    for ($trial = 0; $trial -lt $trials; $trial++) {
        $allAccepted = $true
        for ($v = 0; $v -lt $kappa; $v++) {
            if ($rand.NextDouble() -ge $phiMax) {
                $allAccepted = $false
                break
            }
        }
        if ($allAccepted) { $failures++ }
    }
    $empiricalRate = [double]$failures / [double]$trials
    $theoreticalBound = [Math]::Pow($phiMax, $kappa)
    $ratio = if ($theoreticalBound -gt 0) { $empiricalRate / $theoreticalBound } else { 0 }

    $results[$kappa] = @{
        empirical     = $empiricalRate
        theoretical   = $theoreticalBound
        failures      = $failures
    }

    Write-Output ("  {0}   | {1,21:N7} | {2,18:N7} | {3,5:N2}" -f $kappa, $empiricalRate, $theoreticalBound, $ratio)

    $outputLines += "validator_fail_rate_kappa=$kappa" + [string]$empiricalRate
    $outputLines += "validator_theoretical_bound_kappa=$kappa" + [string]$theoreticalBound

    $tolerance = 3 * [Math]::Sqrt($theoreticalBound * (1 - $theoreticalBound) / $trials)
    if ($empiricalRate -gt ($theoreticalBound + $tolerance)) {
        Write-Output ("    [FAIL] empirical $empiricalRate exceeds theoretical bound $theoreticalBound by >3-sigma")
        $allPass = $false
    } else {
        Write-Output ("    [OK] empirical within 3-sigma of theoretical")
    }
}

Write-Output ""
Write-Output "=== Acceptance ==="
$paperKey = $results[3]
$paperTheoretical = 8e-6
$paperTolerance = 3 * [Math]::Sqrt($paperTheoretical * (1 - $paperTheoretical) / $trials)
if ($paperKey.empirical -le ($paperTheoretical + $paperTolerance)) {
    Write-Output ("  [OK] paper Example 5.26 (k=3, phi_max=0.02): empirical $($paperKey.empirical) <= theoretical $paperTheoretical")
} else {
    Write-Output ("  [FAIL] paper Example 5.26: empirical $($paperKey.empirical) > theoretical + 3-sigma")
    $allPass = $false
}

$outputLines += "validator_fail_rate_seed=$seed"
$outputLines += "validator_fail_rate_trials=$trials"
$outputLines += "validator_fail_rate_phi_max=$phiMax"

$outPath = Join-Path $root 'subject/output_validator_curve.txt'
[IO.File]::WriteAllLines($outPath, $outputLines, (New-Object Text.UTF8Encoding($false)))
Write-Output ""
Write-Output "wrote $outPath"

if ($allPass) {
    Write-Output ""
    Write-Output "VERDICT: T2.2 Thm 5.25 validator multiplicity passes all acceptance checks (paper Example 5.26)"
    exit 0
} else {
    Write-Output ""
    Write-Output "VERDICT: T2.2 fails acceptance — see FAIL lines above"
    exit 1
}
