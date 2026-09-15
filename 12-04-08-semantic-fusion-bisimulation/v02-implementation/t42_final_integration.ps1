# T4.2 final integration — run each probe independently + verify baseline
$ErrorActionPreference = "Stop"
$root = 'C:\Users\SiuSiu\Desktop\work\research-loop\experiments\sf-bisim-local-verifier'
Set-Location -LiteralPath $root

Write-Output "=== T4.2 Final Integration: Full Verification Suite ==="
Write-Output ""

# Define probes as hashtable (avoid array inference issues)
$probes = [ordered]@{
    'baseline regression'              = 'subject\probe-refactor.ps1'
    'T1.2 Thm 5.13 bisimulation game'   = 'subject\probe-bisimulation.ps1'
    'T1.3 3-adversarial injection'      = 'subject\probe-adversarial-injection.ps1'
    'T2.1 Thm 5.21 pLTS coupling'       = 'subject\probe-pLTS-coupling.ps1'
    'T2.2 Thm 5.25 validator multiplicity' = 'subject\probe-validator-multiplicity.ps1'
    'T2.3 Thm 5.28 geometric-tail'      = 'subject\probe-geom-tail.ps1'
    'T3.1 SAR scenario'                = 'subject\probe-sar-scenario.ps1'
    'T3.2 §6.5 comm-overhead'         = 'subject\probe-comm-overhead.ps1'
    'T4.1 PCTL* stub'                 = 'subject\lib\PCTLStub.ps1'
}

$passCount = 0
$failCount = 0

foreach ($name in $probes.Keys) {
    $path = Join-Path $root $probes[$name]
    Write-Output "--- $name ---"
    $output = & powershell -NoProfile -ExecutionPolicy Bypass -File $path 2>&1 | Out-String
    if ($LASTEXITCODE -eq 0) {
        Write-Output "  [OK] PASS"
        $passCount++
    } else {
        Write-Output "  [FAIL] exit code $LASTEXITCODE"
        $failCount++
    }
    # Show VERDICT line and any [OK]/[FAIL] markers
    $lines = $output -split "`n"
    foreach ($l in $lines) {
        if ($l -match 'VERDICT|^\s*\[(OK|FAIL|WARN)\]') {
            Write-Output "  $l"
        }
    }
    Write-Output ""
}

Write-Output "=== Summary ==="
Write-Output "Pass: $passCount / $($probes.Count)"
if ($failCount -eq 0) {
    Write-Output ""
    Write-Output "VERDICT: T4.2 final integration - ALL PROBES PASS"
    exit 0
} else {
    Write-Output ""
    Write-Output "VERDICT: T4.2 final integration - $failCount PROBES FAILED"
    exit 1
}
