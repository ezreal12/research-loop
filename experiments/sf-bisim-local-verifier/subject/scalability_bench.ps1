# subject/scalability_bench.ps1 — P2-2.8 §5.8 bounded comm scalability.
#
# Runs subject/run.ps1 with N ∈ {6, 12, 24, 48} (alternating failure mode) and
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
# machine. It does NOT prove §5.8's Θ(d) bound; it provides evidence that
# local_pass_total grows at most linearly in N (proposals/agent/tick bounded
# by the 3x2x2 ontology lattice).

$ErrorActionPreference = "Stop"
$scriptDir = Split-Path -Parent $PSCommandPath
$runPath   = Join-Path $scriptDir 'run.ps1'

# Scale factors. Keep small for windows-shell speed (~minutes total).
$Ns = @(6, 12, 24, 48)

# Repeat each N to dampen jitter; output the median elapsed_ms.
$repeats = 1
$Ticks = 30
$Runs  = 3

foreach ($N in $Ns) {
    $best = [double]::PositiveInfinity
    $bestTotals = $null
    for ($r = 0; $r -lt $repeats; $r++) {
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
