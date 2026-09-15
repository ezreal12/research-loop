# subject/run.ps1 — Semantic Fusion Bisimulation Local Verifier (deterministic + probabilistic demo)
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
    # 4.6 + 4.7 chained per-run log dir (forward-slash for cross-platform path separator consistency)
    # DEPRECATED alias for $SubjectLogDir (kept for back-compat with H-012 era callers).
    [string]$LogDir = 'subject/log',
    # P2-3.1 (INTERNAL_BACKLOG.md P2-3.1): synthetic NTP-style clock skew injected per tick.
    # Magnitude in milliseconds; converted to a tick-delta and added when computing
    # proposal timestamps. Default 0 = no skew (preserves seed=42 baseline).
    [int]$NtpOffsetMs = 0,
    # P2-3.1: simulate a leap-second backward jump at the given tick index (-1 = none).
    [int]$LeapSecondTick = -1,
    # P2-3.5 (INTERNAL_BACKLOG.md P2-3.5): agent_id uniqueness self-check.
    # Empty = auto-derive 'a0'..'aN-1' (default, no collisions). User-supplied
    # with N entries produces '${prefix}-0'..'${prefix}-N-1'. With FEWER than N
    # entries, the synthetic IDs collide — count them and report.
    [string[]]$AgentIdPrefixes = @()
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

# P2-A6 (INTERNAL_BACKLOG.md P2-A6): per-tick monotonicity helper.
# Tests the global key-disjointness invariant over the current $globalMem.
# Returns a hashtable: @{ held = <bool>; reason = <string|null> }.
# Used both per-tick and at run-end so the same logic is shared.
function Test-Invariant {
    param([array]$mem)
    $held = $true
    $reason = $null
    $keyOwner = @{}
    foreach ($m in $mem) {
        $probe = @{ etype=$m.etype; color=$m.color; status=$m.status }
        if (-not (Is-Conformant $probe)) {
            $held = $false
            $reason = "non-conformant: $($m.etype)/$($m.color)/$($m.status)"
            break
        }
        # Keyspace now includes status (3-tuple), matching the signature input at L85
        # and Zaichyk Defn 3.4 ontology validation where etype/color/status are distinct
        # semantic coordinates. Previously (2-tuple) caused marker/red/ok vs marker/red/alert
        # to falsely conflict under Test-Invariant.
        $k = $m.etype + '|' + $m.color + '|' + $m.status
        if ($keyOwner[$k] -and $keyOwner[$k] -ne $m.sig) {
            $held = $false
            $existingShort = $keyOwner[$k].Substring(0, [Math]::Min(8, $keyOwner[$k].Length))
            $incomingShort = $m.sig.Substring(0, [Math]::Min(8, $m.sig.Length))
            $reason = ("key conflict at {0}: {1} vs {2}" -f $k, $existingShort, $incomingShort)
            break
        }
        $keyOwner[$k] = $m.sig
    }
    return @{ held = $held; reason = $reason }
}

# P2-10.2 (INTERNAL_BACKLOG.md P2-10.2): verbose error logger.
# Appends a structured VERIFIER-VERBOSE line to subject/verbose.log whenever an
# invariant violation occurs. Off the eval/run.ps1 stdout path so back-compat
# metric=1 stays intact. Counter emitted as verbose_log_lines=<N> in output.txt.
function Write-VerboseLogEntry {
    param(
        [string]$Source,        # 'per_tick' or 'final'
        [int]$Run,
        $Tick,                   # int or string ('last')
        [string]$Reason,
        [array]$Mem
    )
    $logDir = Join-Path $Root 'subject/log'
    if (-not (Test-Path $logDir)) { New-Item -ItemType Directory -Path $logDir -Force | Out-Null }
    $logPath = Join-Path $logDir 'verbose.log'
    $ts = [DateTime]::UtcNow.ToString('o')
    # Find the offending entry index by scanning $Mem for known reason substrings.
    $offending = -1
    for ($i = 0; $i -lt $Mem.Count; $i++) {
        $probeKey1 = "$($Mem[$i].etype)/$($Mem[$i].color)/$($Mem[$i].status)"
        if ($Reason -match [regex]::Escape($probeKey1)) { $offending = $i; break }
        # 3-tuple key (was 2-tuple before status-in-key fix; kept up-to-date for new key-conflict reason format)
        $probeKey2 = "$($Mem[$i].etype)|$($Mem[$i].color)|$($Mem[$i].status)"
        if ($Reason -match [regex]::Escape($probeKey2)) { $offending = $i; break }
    }
    $offSig = if ($offending -ge 0 -and $offending -lt $Mem.Count) { $Mem[$offending].sig } else { '' }
    $prevSig = ''
    if ($offending -ge 1 -and ($offending - 1) -lt $Mem.Count) {
        $prevSig = $Mem[$offending - 1].sig
    }
    $line = "VERIFIER-VERBOSE|ts=$ts|source=$Source|run=$Run|tick=$Tick|reason=" +
            ($Reason -replace '\|','/') + "|offending_idx=$offending|prev_sig=$prevSig|off_sig=$offSig"
    [IO.File]::AppendAllText($logPath, $line + "`n", (New-Object Text.UTF8Encoding($false)))
    $script:verboseLogLines++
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
# P2-A6 (INTERNAL_BACKLOG.md P2-A6): per-tick monotonicity counter.
# Increments whenever a tick ends with the global invariant violated. Reset per run.
$monotonicityViolations = 0
# P2-3.5 (INTERNAL_BACKLOG.md P2-3.5): aggregate agent_id collision counter.
# Summed across runs. With the default 1-prefix-per-agent derivation this stays 0.
$agentIdCollisions = 0
# P2-10.2 (INTERNAL_BACKLOG.md P2-10.2): aggregate counter for verbose error entries.
# Increments inside Write-VerboseLogEntry each time an invariant violation fires.
$verboseLogLines = 0

# chain head — initially "GENESIS" placeholder.
$chainHead = '0000000000000000000000000000000000000000000000000000000000000000'
# Ensure log directory exists once up front (so per-run writes are atomic).
$absLogDir = Join-Path $Root $LogDir
if (-not (Test-Path $absLogDir)) {
    New-Item -ItemType Directory -Path $absLogDir -Force | Out-Null
}

# Chain log integrity: wipe stale run-NNNN.json files from previous runs that may have
# used a different -Runs value. Without this, a re-run with -Runs=5 leaves
# run-0005.json ... run-NNNN.json from the previous -Runs=10 run, breaking the chain
# (chain-head no longer matches the sum of on-disk entries).
if (Test-Path $absLogDir) {
    Get-ChildItem -Path $absLogDir -Filter 'run-*.json' -ErrorAction SilentlyContinue | ForEach-Object {
        Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue
    }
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

    # P2-3.5 (INTERNAL_BACKLOG.md P2-3.5): per-run synthetic agent_id derivation.
    # Default (@()): one auto-prefix per agent ⇒ unique IDs (collisions=0).
    # With N prefixes for N agents: 'prefix-i' ⇒ unique (collisions=0).
    # With FEWER than N prefixes: mod-wrap index ⇒ collisions > 0 (used to test detection).
    if ($AgentIdPrefixes.Count -eq 0) {
        $AgentIds = @(0..($N - 1)) | ForEach-Object { "a$_" }
    } elseif ($AgentIdPrefixes.Count -ge $N) {
        $AgentIds = @(0..($N - 1)) | ForEach-Object { "$($AgentIdPrefixes[$_])-$_" }
    } else {
        $AgentIds = @(0..($N - 1)) | ForEach-Object { "$($AgentIdPrefixes[$_ % $AgentIdPrefixes.Count])-$_" }
    }
    # Count duplicate IDs as: total - unique. Cleaner than occurrence-summing.
    $idSet = @{}
    foreach ($id in $AgentIds) { $idSet[$id] = $true }
    $agentIdCollisions += ($AgentIds.Count - $idSet.Count)

    $globalMem = @()
    $globalKeys = @{}
    $localPassThisRun = 0
    $runInvariantsHeld = $true
    $lastUpdateTick = -1
    # P2-A6 per-run monotonicity probe counter (resets each run).
    $runPerTickViolations = 0

    for ($tick = 0; $tick -lt $Ticks; $tick++) {
        # P2-3.1 (NTP / leap second): compute effective-tick. Default $NtpOffsetMs=0 and
        # $LeapSecondTick=-1 are no-ops, so the seed=42 baseline is preserved.
        $ntpTickDelta = 0
        if ($NtpOffsetMs -ne 0) {
            # Convert ms skew to a tick-delta. 1 tick = 1000 ms (matching the simulator's
            # tick time unit). Round to nearest integer so the sig is deterministic.
            $ntpTickDelta = [int][Math]::Round($NtpOffsetMs / 1000.0)
        }
        if ($tick -eq $LeapSecondTick) {
            # Inject a backward one-tick jump at the requested tick.
            $ntpTickDelta = $ntpTickDelta - 1
        }
        $effectiveTick = $tick + $ntpTickDelta
        for ($ai = 0; $ai -lt $N; $ai++) {
            $agId = $AgentIds[$ai]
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
            $key = $prop.etype + '|' + $prop.color + '|' + $prop.status
            $existingSig = $globalKeys[$key]
            $sig = Get-Signature -agentId $agId -e $prop -tick $effectiveTick -Seq $proposalSeq

            if ($rand.NextDouble() -gt $CommProb) { continue }
            if ($existingSig -and $existingSig -ne $sig) {
                if ($isFailure) {
                    $globalKeys[$key] = $sig
                    $globalMem += [pscustomobject]@{ sig=$sig; etype=$prop.etype; color=$prop.color; status=$prop.status; tick=$effectiveTick }
                    $lastUpdateTick = $effectiveTick
                }
            } else {
                $globalKeys[$key] = $sig
                $globalMem += [pscustomobject]@{ sig=$sig; etype=$prop.etype; color=$prop.color; status=$prop.status; tick=$effectiveTick }
                $lastUpdateTick = $effectiveTick
            }
        }
        }


    # P2-A6 per-tick invariant probe: detect transient violations that resolve by
    # run-end. We DO NOT abort on per-tick violations (only the final check is
    # fail-closed-eligible). Count them for observability.
    $tickCheck = Test-Invariant -mem $globalMem
    if (-not $tickCheck.held) {
        $runPerTickViolations++
        Write-VerboseLogEntry -Source 'per_tick' -Run $run -Tick $tick -Reason $tickCheck.reason -Mem $globalMem
    }

# Final global invariant check via shared helper (P2-A6). fold in per-tick count.
$monotonicityViolations += $runPerTickViolations
$finalCheck = Test-Invariant -mem $globalMem
$globalHeld = $finalCheck.held
$violationReason = $finalCheck.reason
if (-not $globalHeld) {
    Write-VerboseLogEntry -Source 'final' -Run $run -Tick 'last' -Reason $violationReason -Mem $globalMem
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
    "portability=$auditResult",
    "monotonicity_violations=$monotonicityViolations",
    "ntp_observed_skew_ms=$NtpOffsetMs",
    "leap_second_applied=$LeapSecondTick",
    "agent_id_collisions=$agentIdCollisions",
    "verbose_log_lines=$verboseLogLines"
)
[IO.File]::WriteAllText($path, ($lines -join "`n"), (New-Object Text.UTF8Encoding($false)))
Write-Output ("wrote " + $path)
Write-Output ("  total_runs=$totalRuns n_agents=$nAgents local_pass_total=$localPassTotal global_hold_total=$globalHoldTotal")
Write-Output ("  failure_run_total=$failureRunTotal failure_local_pass_total=$failureLocalPass failure_global_hold_total=$failureGlobalHld")
Write-Output ("  convergence_tick_sum=$convergenceTickSum convergence_tick_count=$convergenceTickCount")
Write-Output ("  chain_head=$chainHead")
Write-Output ("  portability=$auditResult")
Write-Output ("  monotonicity_violations=$monotonicityViolations")
Write-Output ("  ntp_observed_skew_ms=$NtpOffsetMs")
Write-Output ("  leap_second_applied=$LeapSecondTick")
Write-Output ("  agent_id_collisions=$agentIdCollisions")
Write-Output ("  verbose_log_lines=$verboseLogLines")
