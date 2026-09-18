# subject/scalability_bench.ps1 - P2-2.8 sec 5.8 bounded comm scalability.
#
# Runs subject/run.ps1 with N in {6, 12, 24, 48, 100, 250} (alternating failure mode) and
# captures local_pass_total (proxy for total proposal count) + elapsed wall-clock
# milliseconds per run. Emits a JSON line per scale factor for downstream
# analysis.
#
# Output format: one JSON object per line on stdout:
#   {"N":6, "runs":3, "ticks":30, "local_pass_total":...,
#    "failure_global_hold_total":..., "global_hold_total":..., "elapsed_ms":...}
# In run.ps1 wiring, the LAST line of output is also appended to output.txt as
# `scalability_last=...` so the eval string-parsing path doesn't choke.
#
# This is a v0.2 microbench: it produces per-N reproducible numbers on a single
# machine. It provides evidence that local_pass_total grows at most linearly in N
# (proposals/agent/tick bounded by the 3x2x2 ontology lattice), including at the
# paper scale N=250 (Wave 4 P3 #12, 2026-09: extended from {6,12,24,48} to include N=100, N=250).
#
# W4 P3 #12: N=100 and N=250 added to demonstrate linear scaling at paper scale.
# N=250 may be slow; the per-N inner loop keeps runs to 1 repeat at large N.

$ErrorActionPreference = "Stop"
$scriptDir = Split-Path -Parent $PSCommandPath
$runPath   = Join-Path $scriptDir 'run.ps1'

# Scale factors. Includes paper scale N=250 to evidence linear scaling there.
# Keep small N's for windows-shell speed; N=250 may take minutes.
$Ns = @(6, 12, 24, 48, 100, 250)

# Repeat each N to dampen jitter; output the best elapsed_ms.
# At large N (>=100) keep repeats=1 to bound wall-clock; small N can afford more.
$repeats = 1
$Ticks = 30
$Runs  = 3
$largeNThreshold = 100

foreach ($N in $Ns) {
    $best = [double]::PositiveInfinity
    $bestTotals = $null
    # At paper scale (N>=largeNThreshold), cap to 1 repeat to bound wall-clock.
    $effectiveRepeats = if ($N -ge $largeNThreshold) { 1 } else { $repeats }
    for ($r = 0; $r -lt $effectiveRepeats; $r++) {
        $tmpRoot = Join-Path $env:TEMP ("sf_scal_" + [guid]::NewGuid().ToString('N').Substring(0,6))
        New-Item -ItemType Directory -Path (Join-Path $tmpRoot "subject") -Force | Out-Null
        try {
            $sw = [System.Diagnostics.Stopwatch]::StartNew()
            & powershell -NoProfile -ExecutionPolicy Bypass -File $runPath -Root $tmpRoot -N $N -Runs $Runs -Ticks $Ticks -Seed 42 -FailureMode alternating 2>&1 | Out-Null
            $sw.Stop()
            $out = Join-Path $tmpRoot "subject\output.txt"
            $lines = Get-Content $out -ErrorAction SilentlyContinue
            $lp  = 0; $gh = 0; $fr = 0; $fgh = 0
            foreach ($ln in $lines) {
                if ($ln -match '^local_pass_total=(\d+)$')         { $lp  = [int]$Matches[1] }
                elseif ($ln -match '^global_hold_total=(\d+)$')     { $gh  = [int]$Matches[1] }
                elseif ($ln -match '^failure_run_total=(\d+)$')    { $fr  = [int]$Matches[1] }
                elseif ($ln -match '^failure_global_hold_total=') { $fgh = [int]$Matches[1] }
            }
            $elapsed = [int]$sw.ElapsedMilliseconds
            if ($elapsed -lt $best) {
                $best = $elapsed
                $bestTotals = @{ N=$N; runs=$Runs; ticks=$Ticks;
                                 local_pass_total=$lp; global_hold_total=$gh;
                                 failure_run_total=$fr; failure_global_hold_total=$fgh;
                                 elapsed_ms=$elapsed }
            }
        } finally {
            Remove-Item -Recurse -Force $tmpRoot -ErrorAction SilentlyContinue
        }
    }
    $json = '{' + (($bestTotals.Keys | Sort-Object | ForEach-Object { "$_=$($bestTotals[$_])" }) -join ',') + '}'
    Write-Output $json
}