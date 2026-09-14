# subject/visualize.ps1 — P2-10.1 visualization.
#
# Reads subject/output.txt (and optionally subject/log/chain-head + the per-run
# JSON entries) and emits an ASCII summary suitable for terminal viewing.
# Pure PowerShell — no GUI, no external dependencies, runs on PS Core 7+.
#
# Usage:
#   & powershell -File subject/visualize.ps1 -Root <experiment>
#   (default -Root = current directory)
#
# Read-only diagnostic — does not modify eval's metric.
#
# IMPORTANT: `param(...)` MUST be at column 1 with no preceding statements in
# PowerShell. This script keeps it at the top.

param(
    [string]$Root = "."
)

$ErrorActionPreference = "Stop"

function Get-Int {
    param([object[]]$lines, [string]$k)
    foreach ($ln in $lines) {
        if ($ln -match ("^\s*" + [regex]::Escape($k) + "\s*=\s*(-?\d+)\s*$")) {
            return [int]$Matches[1]
        }
    }
    return $null
}

function Get-Str {
    param([object[]]$lines, [string]$k)
    foreach ($ln in $lines) {
        if ($ln -match ("^\s*" + [regex]::Escape($k) + "\s*=\s*([^\s]+)\s*$")) {
            return $Matches[1]
        }
    }
    return $null
}

$outPath = Join-Path $Root "subject/output.txt"
if (-not (Test-Path $outPath)) {
    Write-Output "ERROR: subject/output.txt not found at $outPath"
    exit 1
}

$lines = Get-Content $outPath -EA SilentlyContinue
$totalRuns       = Get-Int $lines 'total_runs'
$nAgents         = Get-Int $lines 'n_agents'
$localPassTotal  = Get-Int $lines 'local_pass_total'
$globalHoldTotal = Get-Int $lines 'global_hold_total'
$failureRunTotal = Get-Int $lines 'failure_run_total'
$failureLocalPass= Get-Int $lines 'failure_local_pass_total'
$failureGlobalHld= Get-Int $lines 'failure_global_hold_total'
$convSum         = Get-Int $lines 'convergence_tick_sum'
$convCount       = Get-Int $lines 'convergence_tick_count'
$chainHead       = Get-Str $lines 'chain_head'
$portability     = Get-Str $lines 'portability'
$monoV           = Get-Int $lines 'monotonicity_violations'
$ntpSkew         = Get-Int $lines 'ntp_observed_skew_ms'
$leapApplied     = Get-Int $lines 'leap_second_applied'
$agentIdCol      = Get-Int $lines 'agent_id_collisions'

$cleanRuns       = $totalRuns - $failureRunTotal
$cleanHold       = $globalHoldTotal - $failureGlobalHld
$cleanHoldRate   = if ($cleanRuns -gt 0) { [math]::Round(($cleanHold * 100.0) / $cleanRuns, 1) } else { 0.0 }
$failHoldRate    = if ($failureRunTotal -gt 0) { [math]::Round(($failureGlobalHld * 100.0) / $failureRunTotal, 1) } else { 0.0 }
$avgConv         = if ($convCount -gt 0) { [math]::Round(($convSum * 1.0) / $convCount, 1) } else { 0.0 }

$bar = '=' * 60
Write-Output $bar
Write-Output "  SF-BISIM  H-018 visualization  (root: $Root)"
Write-Output $bar
Write-Output ("  total_runs        : {0,3}      (clean: {1}, failure: {2})" -f $totalRuns, $cleanRuns, $failureRunTotal)
Write-Output ("  n_agents          : {0,3}" -f $nAgents)
Write-Output ("  local_pass_total  : {0,5}" -f $localPassTotal)
Write-Output ("  global_hold_total : {0,3}      (clean_hold_rate: {1}%, fail_hold_rate: {2}%)" -f $globalHoldTotal, $cleanHoldRate, $failHoldRate)
Write-Output ("  failure_run_total : {0,3}" -f $failureRunTotal)
Write-Output ("  failure_global_hold: {0,3}" -f $failureGlobalHld)
Write-Output ("  convergence_tick   : sum={0} count={1} avg={2}" -f $convSum, $convCount, $avgConv)
Write-Output ("  monotonicity_violations : {0,3}" -f $monoV)
Write-Output ("  ntp_observed_skew_ms   : {0,4}" -f $ntpSkew)
Write-Output ("  leap_second_applied    : {0,4}" -f $leapApplied)
Write-Output ("  agent_id_collisions    : {0,3}" -f $agentIdCol)
Write-Output ("  portability            : {0}" -f $portability)
Write-Output ("  chain_head             : {0}..." -f ($chainHead.Substring(0, [Math]::Min(16, $chainHead.Length))))

$logDir = Join-Path $Root "subject/log"
if (Test-Path $logDir) {
    $entries = @(Get-ChildItem $logDir -Filter 'run-*.json' | Sort-Object Name)
    $chainHeadFile = Join-Path $logDir 'chain-head'
    $chainHeadOnDisk = if (Test-Path $chainHeadFile) { (Get-Content $chainHeadFile -EA SilentlyContinue) } else { '' }
    $integrity = if ($chainHeadOnDisk -eq $chainHead) { "OK" } else { "MISMATCH" }
    Write-Output ""
    Write-Output ("  chain dir       : {0} entries; on-disk head = {1}" -f $entries.Count, ($chainHeadOnDisk.Substring(0, [Math]::Min(16, $chainHeadOnDisk.Length))))
    Write-Output ("  integrity        : {0}" -f $integrity)
    if ($entries.Count -gt 0) {
        Write-Output ("  recent runs      :")
        $recent = $entries | Select-Object -Last 5
        foreach ($e in $recent) {
            $line = Get-Content $e.FullName -EA SilentlyContinue
            $sigMatch = ($line -match '"sig":"([0-9a-f]+)"')
            $sigShort = if ($sigMatch) { $Matches[1].Substring(0, 8) } else { '????' }
            Write-Output ("    {0}  sig {1}..." -f $e.Name, $sigShort)
        }
    }
}

Write-Output $bar
Write-Output "  verdict: metric=clean_hold_rate * (1 - failure_hold_rate)"
if ($cleanHoldRate -eq 100.0 -and $failHoldRate -eq 0.0) {
    Write-Output "           = perfect discrimination (1.0)"
} elseif ($cleanHoldRate -lt 80.0 -or $failHoldRate -gt 20.0) {
    Write-Output "           = degraded (clean/fail bleed)"
}
Write-Output $bar
