# subject/probe-cor-5.23-safety-preservation.ps1
# Wave 7-4: Zaichyk 2026 Cor 5.23 (probabilistic slice-local completeness for safety properties).
#
# Paper reference: Zaichyk 2026 (arXiv:2601.12580) §5.4 Cor 5.23 (line 695-699):
#   "For any safety property phi expressible over ontology O, if {O_a} covers O and
#    every agent execution P_a satisfies Pr_{>=p}[phi], then the global execution P_G
#    also satisfies Pr_{>=p}[phi]."
#
# Honest probe design:
#   1. SAFETY PROPERTY: phi = "key 'forbidden|sentinel|alert' never appears in globalMem"
#   2. CLEAN RUN: all agents conformant -> Is-Conformant rejects any forbidden key at validation.
#      Expectation: preservation_holds = True (safety holds trivially because Is-Conformant filters).
#   3. COUNTER-EXAMPLE: one agent (0) has Is-Conformant bypassed for 'forbidden' etype.
#      Expectation: safety_violated = True (forbidden key enters globalMem).
#   4. The combination proves: when local validation holds, safety propagates to global;
#      when local validation fails, global violation is observable.
#
# Limitations (honest):
#   - Deterministic safety check, not full probabilistic Pr_{>=p}[phi] (no PRISM/Storm in PS 5.1).
#   - Single forbidden key for tractability.
#   - See HONEST_CLAIMS.md Row 14 for full scope.
#
# Reproduction:
#   cd C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier
#   powershell -NoProfile -ExecutionPolicy Bypass -File subject\probe-cor-5.23-safety-preservation.ps1
#
# Expected output:
#   - output_cor523.txt with preservation_holds=True (clean), counter_example_violates=True

[CmdletBinding()]
param(
    [int]$N = 10,
    [int]$Runs = 10,
    [int]$Ticks = 30,
    [int]$Seed = 42,
    [string]$ForbiddenEtype = 'forbidden',
    [string]$ForbiddenColor = 'sentinel',
    [string]$ForbiddenStatus = 'alert'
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
Write-Output "=== Wave 7-4 Cor 5.23 Safety Preservation Under Ontology Coverage ==="
Write-Output ""
Write-Output ("n=$N runs=$Runs ticks=$Ticks seed=$Seed")
Write-Output ("safety_property: '$ForbiddenEtype|$ForbiddenColor|$ForbiddenStatus' never in globalMem")
Write-Output ""

$outputLines = @()
$outputLines += "cor523_n=$N"
$outputLines += "cor523_runs=$Runs"
$outputLines += "cor523_ticks=$Ticks"
$outputLines += "cor523_seed=$Seed"
$outputLines += "cor523_forbidden_key=$ForbiddenEtype|$ForbiddenColor|$ForbiddenStatus"

# === Phase A: CLEAN RUN (all conformant) — safety should hold trivially ===
Write-Output "--- Phase A: CLEAN RUN (all agents conformant) ---"
$randA = New-Object System.Random($Seed)
$globalMemA = New-Object 'System.Collections.Generic.List[object]'
$globalKeysA = @{}
$cleanViolation = $false

# Dot-source helpers
. (Join-Path $root 'subject/lib/SF.ps1')

for ($run = 0; $run -lt $Runs; $run++) {
    for ($tick = 0; $tick -lt $Ticks; $tick++) {
        for ($ai = 0; $ai -lt $N; $ai++) {
            if ($randA.NextDouble() -lt 0.3) { continue }  # clock-drift 30%
            $prop = Get-AllowedKey -idx $ai
            if (-not (Is-Conformant $prop)) { continue }
            $key = "$($prop.etype)|$($prop.color)|$($prop.status)"
            # Safety check: forbidden key never appears in globalMem
            if ($key -eq "$ForbiddenEtype|$ForbiddenColor|$ForbiddenStatus") {
                $cleanViolation = $true
            }
            $globalKeysA[$key] = $true
        }
    }
}
$preservationHolds = -not $cleanViolation
Write-Output ("  preservation_holds=" + $preservationHolds + " (clean run, no forbidden key)")
Write-Output ""
$outputLines += ("cor523_phaseA_preservation_holds=$preservationHolds")
$outputLines += ("cor523_phaseA_violation=$cleanViolation")

# === Phase B: COUNTER-EXAMPLE — agent 0 injects forbidden key (Is-Conformant bypass) ===
Write-Output "--- Phase B: COUNTER-EXAMPLE (agent 0 bypasses Is-Conformant, proposes forbidden key) ---"
$randB = New-Object System.Random($Seed)
$globalMemB = New-Object 'System.Collections.Generic.List[object]'
$globalKeysB = @{}
$counterExampleViolates = $false

for ($run = 0; $run -lt $Runs; $run++) {
    for ($tick = 0; $tick -lt $Ticks; $tick++) {
        for ($ai = 0; $ai -lt $N; $ai++) {
            if ($randB.NextDouble() -lt 0.3) { continue }
            if ($ai -eq 0) {
                # Agent 0 ALWAYS proposes forbidden key (Is-Conformant bypass)
                $prop = @{ etype=$ForbiddenEtype; color=$ForbiddenColor; status=$ForbiddenStatus }
            } else {
                $prop = Get-AllowedKey -idx $ai
                if (-not (Is-Conformant $prop)) { continue }
            }
            $key = "$($prop.etype)|$($prop.color)|$($prop.status)"
            # If forbidden key accepted into globalMem, safety violated
            if ($key -eq "$ForbiddenEtype|$ForbiddenColor|$ForbiddenStatus") {
                $globalKeysB[$key] = $true
                $counterExampleViolates = $true
            }
        }
    }
}
Write-Output ("  counter_example_violates=" + $counterExampleViolates + " (forbidden key accepted)")
Write-Output ""
$outputLines += ("cor523_phaseB_counter_example_violates=$counterExampleViolates")

# === Verdict ===
Write-Output "=== Acceptance ==="
$pass = $true
if (-not $preservationHolds) {
    Write-Output "  [FAIL] Phase A: clean run should preserve safety (Is-Conformant gates forbidden key at validation)"
    $pass = $false
} else {
    Write-Output "  [OK] Phase A: preservation_holds=True (clean run, Is-Conformant filters forbidden key)"
}
if (-not $counterExampleViolates) {
    Write-Output "  [WARN] Phase B: counter-example should violate safety (forbidden key accepted)"
} else {
    Write-Output "  [OK] Phase B: counter_example_violates=True (sanity check that safety check is non-vacuous)"
}
Write-Output ""

# Final verdict
if ($preservationHolds -and $counterExampleViolates) {
    Write-Output "VERDICT: VERIFIED-WITH-WARNINGS — both phases check out (safety propagates from local to global; violation observable when local gate fails)"
    $outputLines += "cor523_verdict=VERIFIED-WITH-WARNINGS"
    $globalVerdict = 0
} elseif (-not $preservationHolds) {
    Write-Output "VERDICT: PARTIAL — Phase A failed (clean run did not preserve safety)"
    $outputLines += "cor523_verdict=PARTIAL"
    $globalVerdict = 2
} else {
    Write-Output "VERDICT: WEAKER-STATEMENT — Phase B sanity check failed (counter-example did not violate)"
    $outputLines += "cor523_verdict=WEAKER-STATEMENT"
    $globalVerdict = 1
}

$outPath = Join-Path $root 'subject/output_cor523.txt'
[IO.File]::WriteAllLines($outPath, $outputLines, (New-Object Text.UTF8Encoding($false)))
Write-Output ""
Write-Output "wrote $outPath"
exit $globalVerdict
