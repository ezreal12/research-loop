# subject/run.ps1 — Semantic Fusion Bisimulation Local Verifier (deterministic demo)
#
# Implements manifest_template:
#   inputs  : [scoped_event, local_rule, signature]
#   outputs : [safety, liveness, bisimulation_witness, global_envelope]
#
# Zaichyk 2026 §5.13 inspired simplified N-agent simulator. Each agent owns a slice
# O_a ⊆ O. Per tick, each agent proposes an update on an entity in its slice. Valid
# proposals pass local_rule; ontology-inconsistent proposals are rejected. Global
# memory is the union of accepted updates.
#
# Failure mode: clock_drift (skip proposals) + ontology mismatch (override conflict).
# Clean mode: agents back off when their key is already taken by another agent.
#
# Output: subject/output.txt with key=value integer lines that eval/run.ps1 parses.
#         Per-run chained log under subject/log/run-<n>.json (append-only, HMAC-linked).
param(
    [string]$Root = ".",
    [int]$N = 10,
    [int]$Runs = 10,
    [int]$Ticks = 30,
    [double]$CommProb = 1.0,
    [double]$ClockDrift = 0.0,
    [double]$OntoMismatch = 0.0,
    [int]$Seed = 42,
    [ValidateSet('clean','failure','alternating','all-failure')]
    [string]$FailureMode = 'alternating',
    # A4 HMAC secret
    [string]$Secret = '',
    # 4.11 fail-closed mode
    [switch]$FailClosed = $false,
    # 4.6 + 4.7 chained per-run log dir
    [string]$LogDir = 'subject\log'
)

$ErrorActionPreference = "Stop"
$rand = New-Object System.Random($Seed)

# A4 HMAC secret resolution.
if ($Secret -ne '') {
    $hmacKeyBytes = [Text.Encoding]::UTF8.GetBytes($Secret)
    $hmacSource   = '-Secret'
} elseif ($env:SF_BISIM_SECRET -and $env:SF_BISIM_SECRET -ne '') {
    $hmacKeyBytes = [Text.Encoding]::UTF8.GetBytes($env:SF_BISIM_SECRET)
    $hmacSource   = 'env:SF_BISIM_SECRET'
} else {
    $hmacKeyBytes = [Text.Encoding]::UTF8.GetBytes('sf-bisim-default-secret-DO-NOT-USE-IN-PROD')
    $hmacSource   = 'default-dev-secret'
    Write-Warning "[A4] HMAC secret not provided; using dev-only fallback. Set -Secret or `$env:SF_BISIM_SECRET for production."
}

# --- Ontology ---
$validEt    = @('marker','relay','base')
$validColor = @('red','blue')
$validStat  = @('ok','alert')

# --- Helpers ---
function Get-AllowedKey {
    param($idx)
    $etype  = $validEt[[Math]::Floor($idx / 2) % $validEt.Count]
    $color  = $validColor[$idx % $validColor.Count]
    $status = $validStat[$idx % $validStat.Count]
    return @{ etype=$etype; color=$color; status=$status }
}

function Is-Conformant {
    param($e)
    return ($validEt -contains $e.etype) -and ($validColor -contains $e.color) -and ($validStat -contains $e.status)
}

function Get-Signature {
    param($agentId, $e, $tick, [int]$Seq)
    $s = "$agentId|$($e.etype)|$($e.color)|$($e.status)|$tick|$Seq"
    $bytes = [Text.Encoding]::UTF8.GetBytes($s)
    $hmac  = New-Object System.Security.Cryptography.HMACSHA256
    $hmac.Key = $hmacKeyBytes
    $hash  = $hmac.ComputeHash($bytes)
    return [BitConverter]::ToString($hash[0..7]).Replace('-','').ToLower()
}

# 4.6 + 4.7 chain helper — produces a fresh chain entry for the given content.
# content: a hashtable of key/value pairs (will be JSON-serialized in canonical order).
# Returns: a hashtable with {prev_hash, content (canonical JSON), sig, ts}.
function New-ChainEntry {
    param($prevHash, $content)
    $ts = [DateTime]::UtcNow.ToString('o')
    # canonical: emit key=value lines sorted by key (stable across runs/sessions).
    $contentSorted = ($content.Keys | Sort-Object) | ForEach-Object { "$_=$($content[$_])" }
    $contentJson = '{' + (($contentSorted) -join ',') + '}'
    $payload = "$prevHash|$ts|$contentJson"
    $h = New-Object System.Security.Cryptography.HMACSHA256
    $h.Key = $hmacKeyBytes
    $bytes = [Text.Encoding]::UTF8.GetBytes($payload)
    $sig = [BitConverter]::ToString($h.ComputeHash($bytes)).Replace('-','').ToLower()
    return @{ prev_hash = $prevHash; ts = $ts; content = $contentJson; sig = $sig }
}

# --- Run ---
$totalRuns         = $Runs
$nAgents           = $N
$localPassTotal    = 0
$globalHoldTotal   = 0
$failureRunTotal   = 0
$failureLocalPass  = 0
$failureGlobalHld  = 0
$convergenceTickSum = 0
$convergenceTickCount = 0

# chain head — initially "GENESIS" placeholder.
$chainHead = '0000000000000000000000000000000000000000000000000000000000000000'
# Ensure log directory exists once up front (so per-run writes are atomic).
$absLogDir = Join-Path $Root $LogDir
if (-not (Test-Path $absLogDir)) {
    New-Item -ItemType Directory -Path $absLogDir -Force | Out-Null
}

for ($run = 0; $run -lt $Runs; $run++) {
    $proposalSeq = 0
    $isFailure = switch ($FailureMode) {
        'clean'        { $false }
        'failure'      { $true }
        'all-failure'  { $true }
        'alternating'  { (($run % 2) -eq 1) }
    }
    $cd = if ($isFailure) { [Math]::Max($ClockDrift, 0.3) } else { 0.0 }
    $om = if ($isFailure) { [Math]::Max($OntoMismatch, 0.25) } else { 0.0 }

    $globalMem = @()
    $globalKeys = @{}
    $localPassThisRun = 0
    $runInvariantsHeld = $true
    $lastUpdateTick = -1

    for ($tick = 0; $tick -lt $Ticks; $tick++) {
        for ($ai = 0; $ai -lt $N; $ai++) {
            $agId = "a$ai"
            $allowedKey = Get-AllowedKey -idx $ai

            if ($rand.NextDouble() -lt $cd) { continue }

            $prop = $allowedKey
            if ($isFailure -and ($rand.NextDouble() -lt $om)) {
                $fi = [int]($rand.Next(0, 6))
                $foreign = Get-AllowedKey -idx $fi
                if (($foreign.etype -ne $allowedKey.etype) -or ($foreign.color -ne $allowedKey.color)) {
                    $prop = $foreign
                }
            }

            $localPassThisRun++

            if (-not (Is-Conformant $prop)) { $runInvariantsHeld = $false; continue }

            $proposalSeq++
            $key = $prop.etype + '|' + $prop.color
            $existingSig = $globalKeys[$key]
            $sig = Get-Signature -agentId $agId -e $prop -tick $tick -Seq $proposalSeq

            if ($rand.NextDouble() -gt $CommProb) { continue }
            if ($existingSig -and $existingSig -ne $sig) {
                if ($isFailure) {
                    $globalKeys[$key] = $sig
                    $globalMem += [pscustomobject]@{ sig=$sig; etype=$prop.etype; color=$prop.color; status=$prop.status; tick=$tick }
                    $lastUpdateTick = $tick
                }
            } else {
                $globalKeys[$key] = $sig
                $globalMem += [pscustomobject]@{ sig=$sig; etype=$prop.etype; color=$prop.color; status=$prop.status; tick=$tick }
                $lastUpdateTick = $tick
            }
        }
    }

    # Final global invariant check
    $globalHeld = $true
    $violationReason = $null
    $keyOwner = @{}
    foreach ($m in $globalMem) {
        $probe = @{ etype=$m.etype; color=$m.color; status=$m.status }
        if (-not (Is-Conformant $probe)) { $globalHeld = $false; $violationReason = "non-conformant: $($m.etype)/$($m.color)/$($m.status)"; break }
        $k = $m.etype + '|' + $m.color
        if ($keyOwner[$k] -and $keyOwner[$k] -ne $m.sig) {
            $globalHeld = $false
            $existingShort = $keyOwner[$k].Substring(0, [Math]::Min(8, $keyOwner[$k].Length))
            $incomingShort = $m.sig.Substring(0, [Math]::Min(8, $m.sig.Length))
            $violationReason = ("key conflict at {0}: {1} vs {2}" -f $k, $existingShort, $incomingShort)
            break
        }
        $keyOwner[$k] = $m.sig
    }
    if (-not $globalHeld -and $FailClosed) {
        Write-Output "ABORT (fail-closed): invariant violation — $violationReason"
        exit 5
    }

    $localPassTotal  += $localPassThisRun
    if ($globalHeld) { $globalHoldTotal++ }
    if ($isFailure) {
        $failureRunTotal++
        $failureLocalPass += $localPassThisRun
        if ($globalHeld) { $failureGlobalHld++ }
    }
    if ($lastUpdateTick -ge 0) {
        $convergenceTickSum += $lastUpdateTick
        $convergenceTickCount++
    }

    # 4.6 + 4.7 chained log entry — append-only per-run JSON.
    $content = @{
        run           = $run
        isFailure     = $isFailure
        globalHeld    = $globalHeld
        localPassThis = $localPassThisRun
        lastUpdateTick= $lastUpdateTick
    }
    $entry = New-ChainEntry -prevHash $chainHead -content $content
    $chainHead = $entry.sig
    $entryPath = Join-Path $absLogDir ("run-{0:D4}.json" -f $run)
    # Write as single-line JSON — no pretty printer required for chain verification.
    $entryLine = '{"prev_hash":"' + $entry.prev_hash + '","ts":"' + $entry.ts + '","content":' + $entry.content + ',"sig":"' + $entry.sig + '"}'
    [IO.File]::WriteAllText($entryPath, $entryLine, (New-Object Text.UTF8Encoding($false)))
}

# Final chain head — written once, after all runs. Verifiers can read this to detect tampering.
$headPath = Join-Path $absLogDir 'chain-head'
[IO.File]::WriteAllText($headPath, $chainHead, (New-Object Text.UTF8Encoding($false)))
Write-Output ("chain head: " + $chainHead + " (wrote " + $headPath + ")")

# P2-1.11 (INTERNAL_BACKLOG.md P2-1.11): cross-platform PS Core portability audit.
# Run the sibling audit script and capture its result. Append `portability=<result>` to
# output.txt so downstream consumers (verifiers, dev workflow) can detect regressions.
$auditScript = Join-Path (Split-Path -Parent $PSCommandPath) 'portability_audit.ps1'
$auditResult = 'fail'
if (Test-Path $auditScript) {
    $auditOut = & powershell -NoProfile -ExecutionPolicy Bypass -File $auditScript 2>&1
    if ($LASTEXITCODE -eq 0) { $auditResult = 'pass' }
    foreach ($ln in $auditOut) { Write-Output "  audit: $ln" }
}



# --- Write summary output (back-compat with eval/run.ps1) ---
$path = Join-Path $Root "subject/output.txt"
$lines = @(
    "total_runs=$totalRuns",
    "n_agents=$nAgents",
    "local_pass_total=$localPassTotal",
    "global_hold_total=$globalHoldTotal",
    "failure_run_total=$failureRunTotal",
    "failure_local_pass_total=$failureLocalPass",
    "failure_global_hold_total=$failureGlobalHld",
    "convergence_tick_sum=$convergenceTickSum",
    "convergence_tick_count=$convergenceTickCount",
    "chain_head=$chainHead",
    "portability=$auditResult"
)
[IO.File]::WriteAllText($path, ($lines -join "`n"), (New-Object Text.UTF8Encoding($false)))
Write-Output ("wrote " + $path)
Write-Output ("  total_runs=$totalRuns n_agents=$nAgents local_pass_total=$localPassTotal global_hold_total=$globalHoldTotal")
Write-Output ("  failure_run_total=$failureRunTotal failure_local_pass_total=$failureLocalPass failure_global_hold_total=$failureGlobalHld")
Write-Output ("  convergence_tick_sum=$convergenceTickSum convergence_tick_count=$convergenceTickCount")
Write-Output ("  chain_head=$chainHead")
Write-Output ("  portability=$auditResult")
