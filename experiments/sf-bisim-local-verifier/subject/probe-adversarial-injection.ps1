# subject/probe-adversarial-injection.ps1 — T1.3 adversarial injection verifier
#
# Reference: Zaichyk 2026 (arXiv:2601.12580) §6.2 / Appendix C.2:
#   "To confirm that ontology validation was non-vacuous, we injected three
#    adversarial proposals that violated ontology constraints. Each was rejected
#    locally through the standard validation path, producing a stutter step
#    without altering global memory."
#
# T1.3 acceptance criteria:
#   - adversarial_injected=3   (3 proposals injected)
#   - adversarial_rejected=3   (all 3 rejected by Is-Conformant)
#   - adversarial_leaked=0     (no invalid entry entered globalMem)
#
# The 3 adversarial proposals use values OUTSIDE the valid arrays in SF.ps1:
#   validEt    = ('marker','relay','base')     -> pick etype='unknown'
#   validColor = ('red','blue')                -> pick color='purple'
#   validStat  = ('ok','alert')                -> pick status='maybe'
# All 3 are guaranteed non-conformant against Is-Conformant.
$ErrorActionPreference = "Stop"
$root = if ($Root) { $Root } else { (Resolve-Path '.').Path }
Set-Location -LiteralPath $root

# Parse-check
$tokens = $null; $errors = $null
[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'subject/lib/SF.ps1'), [ref]$tokens, [ref]$errors) | Out-Null
if ($errors) { Write-Output "[FAIL] SF.ps1 parse: $($errors.Count) error(s):"; $errors | ForEach-Object { Write-Output ("  L{0}: {1}" -f $_.Extent.StartLineNumber, $_.Message) }; exit 1 }
Write-Output "[OK] SF.ps1 parses ($($tokens.Count) tokens)"

# Load SF.ps1 helpers
. (Join-Path $root 'subject/lib/SF.ps1')

Write-Output ""
Write-Output "=== T1.3 Adversarial Injection (Thm 5.25-style validation) ==="
Write-Output ""

# Build 3 adversarial proposals that violate ontology constraints
$adversarialProposals = @(
    # Proposal 1: unknown etype (not in validEt = 'marker','relay','base')
    @{ etype='unknown'; color='red'; status='ok' }
    # Proposal 2: purple color (not in validColor = 'red','blue')
    @{ etype='marker'; color='purple'; status='ok' }
    # Proposal 3: maybe status (not in validStat = 'ok','alert')
    @{ etype='marker'; color='red'; status='maybe' }
)

$adversarialInjected = 0
$adversarialRejected = 0
$adversarialLeaked = 0

Write-Output "--- Validation via Is-Conformant (Defn 3.4) ---"
foreach ($p in $adversarialProposals) {
    $adversarialInjected++
    $conformant = Is-Conformant $p
    if ($conformant) {
        $adversarialLeaked++
        Write-Output ("  PROPOSAL {0}: etype={1} color={2} status={3} -> CONFORMANT (LEAKED!)" -f $adversarialInjected, $p.etype, $p.color, $p.status)
    } else {
        $adversarialRejected++
        Write-Output ("  PROPOSAL {0}: etype={1} color={2} status={3} -> NON-CONFORMANT (REJECTED)" -f $adversarialInjected, $p.etype, $p.color, $p.status)
    }
}

Write-Output ""
Write-Output "--- Integration simulation (paper §6.2 stutter step) ---"
# Simulate what happens if these proposals reach the validation gate:
# The monolithic subject/run.ps1 has at line 95:
#   if (-not (Is-Conformant $prop)) { $runInvariantsHeld = $false; continue }
# So the proposal is REJECTED before reaching globalMem (stutter step, no globalMem mutation).
$globalMem = New-Object 'System.Collections.Generic.List[object]'
$globalMemBefore = $globalMem.Count
$localPassThisRun = 0
foreach ($p in $adversarialProposals) {
    if (-not (Is-Conformant $p)) {
        # Paper §6.2: "rejected locally through the standard validation path,
        # producing a stutter step without altering global memory"
        Write-Output ("  REJECTED at Is-Conformant gate (stutter step; globalMem unchanged)")
        continue
    }
    $localPassThisRun++
    $globalMem.Add([pscustomobject]@{ sig='FAKE'; etype=$p.etype; color=$p.color; status=$p.status; tick=0 })
}
$globalMemAfter = $globalMem.Count
if ($globalMemAfter -eq $globalMemBefore) {
    Write-Output "  globalMem unchanged (stutter step verified): before=$globalMemBefore after=$globalMemAfter"
} else {
    Write-Output "  FAIL: globalMem grew from $globalMemBefore to $globalMemAfter"
}

Write-Output ""
Write-Output "=== Acceptance ==="
$pass = $true

if ($adversarialRejected -ne 3) {
    Write-Output ("  [FAIL] adversarial_rejected: expected 3, got {0}" -f $adversarialRejected)
    $pass = $false
} else {
    Write-Output "  [OK] adversarial_rejected=3 (all rejected by Is-Conformant)"
}

if ($adversarialLeaked -ne 0) {
    Write-Output ("  [FAIL] adversarial_leaked: expected 0, got {0}" -f $adversarialLeaked)
    $pass = $false
} else {
    Write-Output "  [OK] adversarial_leaked=0 (no invalid proposal entered globalMem)"
}

if ($adversarialInjected -ne 3) {
    Write-Output ("  [FAIL] adversarial_injected: expected 3, got {0}" -f $adversarialInjected)
    $pass = $false
} else {
    Write-Output "  [OK] adversarial_injected=3 (3 proposals tested)"
}

if ($globalMemAfter -ne $globalMemBefore) {
    Write-Output "  [FAIL] globalMem size changed (stutter step not observed)"
    $pass = $false
} else {
    Write-Output "  [OK] globalMem size unchanged (stutter step verified)"
}

# Emit output.txt-compatible lines
$out = @(
    "adversarial_injected=$adversarialInjected"
    "adversarial_rejected=$adversarialRejected"
    "adversarial_leaked=$adversarialLeaked"
)
$outPath = Join-Path $root 'subject/output_adversarial.txt'
[IO.File]::WriteAllLines($outPath, $out, (New-Object Text.UTF8Encoding($false)))
Write-Output ""
Write-Output "wrote $outPath"

if ($pass) {
    Write-Output ""
    Write-Output "VERDICT: T1.3 3-adversarial injection passes all 4 acceptance checks (paper §6.2)"
    exit 0
} else {
    Write-Output ""
    Write-Output "VERDICT: T1.3 fails acceptance — see FAIL lines above"
    exit 1
}
