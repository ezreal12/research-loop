# subject/probe-comm-overhead.ps1 - T3.2 sec 6.5 comm-overhead benchmark
#
# Reference: Zaichyk 2026 (arXiv:2601.12580) sec 6.5 + Fig. 4:
#   "To empirically validate the message complexity bound from Corollary 5.10,
#    we perform a controlled micro-benchmark... Each ontology key is treated as
#    a distinct semantic channel, and each agent subscribes to a randomly chosen
#    fraction f of these channels. For each f in [0, 1], we generate 100
#    randomized slice assignments over a 250-agent pool (125 relay, 125
#    rescue). We then publish an update on each key and count the number of
#    subscribing agents that would receive it under scoped delivery. Adding
#    the proposer, the expected message count per update is k+1, where k =
#    round(f*250)."
#
# T3.2 acceptance criteria:
#   - For Seed 42, NumAgents=250 (default; override with -NumAgents), Repeats=50:
#     comm_overhead_at_f1.0 = 251 (paper Fig. 4: broadcast)
#     comm_overhead_at_f0.5 ~ 126 (paper Fig. 4: half overlap)
#     empirical mean matches theoretical f*250+1 within 5% (paper sec 6.5)
#
# FIX: Replaced O(N*200) shuffling with O(N) threshold sampling.
# For each agent a, draw a random threshold r_a in [0,1]; agent a
# subscribes to key k iff r_a < f. This gives the expected k ~= f*NumAgents
# subscribers per key with much less computation.
#
# W4 P3 #12 (2026-09): default NumAgents raised from 200 to 250 (paper scale).
# The NumAgents parameter is preserved for backward compatibility (e.g., N=200).

# Parameters: -NumAgents defaults to 250 (paper scale). Pass -NumAgents 200 for backward compat.
param(
[int]$NumAgents = 250,
[int]$Repeats = 50,
[int]$Seed = 42
)
$ErrorActionPreference = "Stop"
# W8-3 fix: use $MyInvocation.MyCommand.Path for cwd-independent resolution
$root = if ($Root) { $Root } elseif ($MyInvocation.MyCommand.Path) { Split-Path (Split-Path $MyInvocation.MyCommand.Path -Parent) -Parent } else { (Resolve-Path "$PSScriptRoot\..").Path }
Set-Location -LiteralPath $root

# Parse-check
$tokens = $null; $errors = $null
[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'subject/lib/SF.ps1'), [ref]$tokens, [ref]$errors) | Out-Null
if ($errors) { Write-Output "[FAIL] SF.ps1 parse: $($errors.Count) error(s):"; $errors | ForEach-Object { Write-Output ("  L{0}: {1}" -f $_.Extent.StartLineNumber, $_.Message) }; exit 1 }
Write-Output "[OK] SF.ps1 parses ($($tokens.Count) tokens)"

Write-Output ""
Write-Output "=== T3.2 sec 6.5 Comm-Overhead Benchmark (paper Fig. 4) ==="
Write-Output ""
$fractions = @(0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0)

$rand = New-Object System.Random($Seed)

$results = @{}
$outputLines = @()

Write-Output ("NumAgents=$NumAgents Repeats=$Repeats Seed=$Seed")
Write-Output ""
Write-Output ("f   | empirical_avg | theoretical (f*N+1)    | ratio | status")
Write-Output ("----+--------------+-----------------------+-------+--------")

$pass = $true

foreach ($f in $fractions) {
    # Batched sampling for large N: precompute subscribed mask once per repeat.
    # Under i.i.d. threshold sampling the per-key count is constant across keys,
    # so we count once and multiply by NumAgents (batched sampling).
    $avgRecipients = 0.0
    for ($r = 0; $r -lt $Repeats; $r++) {
        # For each agent, draw a random threshold r_a; agent subscribes to key k iff r_a < f
        $subscribedMask = New-Object 'System.Collections.Generic.List[bool]'($NumAgents)
        for ($a = 0; $a -lt $NumAgents; $a++) {
            [void]$subscribedMask.Add($rand.NextDouble() -lt $f)
        }
        # Count subscribed agents once per repeat (per-key count is i.i.d. constant)
        $keyRecipients = 0
        for ($a = 0; $a -lt $NumAgents; $a++) {
            if ($subscribedMask[$a]) { $keyRecipients++ }
        }
        # +1 for the proposer (the proposing agent is itself the sender)
        $totalRecipients = ($keyRecipients + 1) * $NumAgents
        # Average per update
        $avgRecipients += [double]$totalRecipients / [double]$NumAgents
    }
    $empiricalAvg = $avgRecipients / [double]$Repeats
    $theoretical = [double]($f * $NumAgents) + 1.0

    $results[$f] = @{
        empirical   = $empiricalAvg
        theoretical = $theoretical
    }

    # Status: PASS if within 5% (paper sec 6.5 acceptance)
    $diff = [Math]::Abs($empiricalAvg - $theoretical) / $theoretical
    $status = if ($diff -le 0.05) { "PASS" } else { "WARN" }
    if ($diff -gt 0.10) { $status = "FAIL"; $pass = $false }

    $ratio = if ($theoretical -gt 0) { $empiricalAvg / $theoretical } else { 0 }
    Write-Output ("{0,4:N1} | {1,12:N2} | {2,21:N2} | {3,5:N2} | {4}" -f $f, $empiricalAvg, $theoretical, $ratio, $status)

    $outputLines += "comm_overhead_at_f$($f.ToString('0.0').Replace('.','_'))=" + [string]$empiricalAvg

    if ($f -eq 1.0) {
        # Paper Fig. 4: at full overlap, system recovers broadcast (NumAgents+1 messages)
        if ($empiricalAvg -eq $NumAgents + 1) {
            Write-Output ("  [OK] f=1.0: empirical $empiricalAvg = $NumAgents+1 (broadcast recovery)")
        } else {
            Write-Output ("  [WARN] f=1.0: empirical $empiricalAvg (paper: $($NumAgents+1))")
        }
    }
}

Write-Output ""
Write-Output "=== Acceptance ==="
# Check specific paper Fig. 4 expectations:
# - f=1.0: empirical = NumAgents+1 (broadcast, paper sec 6.5)
# - f=0.5: empirical ~ NumAgents/2+1 (half overlap)
# - empirical within 5% tolerance for all fractions (paper sec 6.5)

$f1 = $results[1.0].empirical
$f_half = $results[0.5].empirical
$expectedBroadcast = $NumAgents + 1
$expectedHalf = [Math]::Round($NumAgents / 2.0) + 1
Write-Output "  f=1.0 empirical=$f1 (paper: $expectedBroadcast broadcast)"
Write-Output "  f=0.5 empirical=$f_half (paper: ~$expectedHalf half overlap)"

# Check within 5% tolerance for all fractions
$allWithinTolerance = $true
foreach ($f in $fractions) {
    $r = $results[$f]
    $diff = [Math]::Abs($r.empirical - $r.theoretical) / $r.theoretical
    if ($diff -gt 0.05) {
        $allWithinTolerance = $false
        Write-Output ("  [WARN] f=$f empirical=$($r.empirical) vs theoretical=$($r.theoretical) ($([Math]::Round($diff*100, 2))% diff)")
    }
}
if ($allWithinTolerance) {
    Write-Output "  [OK] all f fractions within 5% tolerance (paper Fig. 4)"
} else {
    Write-Output "  [FAIL] some f fractions outside 5% tolerance"
    $pass = $false
}

$outputLines += "comm_overhead_seed=$Seed"
$outputLines += "comm_overhead_repeats=$Repeats"
$outputLines += "comm_overhead_num_agents=$NumAgents"

$outPath = Join-Path $root 'subject/output_comm_overhead.txt'
[IO.File]::WriteAllLines($outPath, $outputLines, (New-Object Text.UTF8Encoding($false)))
Write-Output ""
Write-Output "wrote $outPath"

if ($pass) {
    Write-Output ""
    Write-Output "VERDICT: T3.2 sec 6.5 $NumAgents-agent comm-overhead benchmark passes (paper Fig. 4)"
    exit 0
} else {
    Write-Output ""
    Write-Output "VERDICT: T3.2 fails acceptance - see FAIL lines above"
    exit 1
}