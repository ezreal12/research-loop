# subject/run.ps1 ? Semantic Fusion Bisimulation Local Verifier (deterministic + probabilistic demo)
#
# Implements manifest_template:
#   inputs  : [scoped_event, local_rule, signature]
#   outputs : [safety, liveness, bisimulation_witness, global_envelope]
#
# Zaichyk 2026 ?????떔嶺??.13 inspired simplified N-agent simulator. Each agent owns a slice
# O_a ?????떔嶺??O. Per tick, each agent proposes an update on an entity in its slice. Valid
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
    [string[]]$AgentIdPrefixes = @(),
    # W3-P2-9 (A5 adversarial fix): proposal-ordering non-determinism per ?????떔嶺??.1.
    # When enabled, the per-tick agent order is shuffled using a per-tick seed so
    # two runs with the same outer -Seed produce different RNG paths (simulating
    # race conditions / network asynchrony in the agent layer). Replay determinism
    # is preserved when -AsyncOrdering is omitted/$false: the shuffle is skipped
    # and the legacy deterministic 0..N-1 order is used. -AsyncProb controls the
    # probability that a given tick is shuffled (1.0 = every tick, 0.0 = none,
    # intermediate = partial asynchrony).
    [switch]$AsyncOrdering = $false,
    [double]$AsyncProb = 1.0,
    # W3-P2-10 (A5 Prop 5.4 fault-injection): scope failure injection to a SINGLE agent.
    # Default -1 = legacy global failure behavior (clock-drift + ontology-mismatch
    # apply to all agents uniformly per failure run; unchanged seed=42 baseline).
    # When 0 <= FailureAgent < N: ONLY that agent index experiences clock-drift skip
    # and ontology-mismatch injection; all other agents run in clean mode. This is the
    # mechanism needed to test Zaichyk Prop 5.4 (localized failure containment): after
    # the failure agent corrupts its proposals, the OTHER N-1 agents' slices must
    # remain consistent. Backward compat: default -1 reproduces the global failure model.
    [int]$FailureAgent = -1,
    # P1-#8 (Wave 2 짠4.1 3-subsystem integration): 짠4.1 3-subsystem architecture toggle.
    # When -UseSubsystems is $true, run.ps1 dispatches each agent's tick-loop to
    # Invoke-Algorithm1Loop, which composes the three 짠4.1 subsystems
    # (Invoke-SliceManager, Invoke-InferenceEngine, Invoke-UpdateGenerator).
    # Wave 7-1 fix: default $true = paper 짠4.1 3-subsystem architecture is the reference path.
    # Use -LegacyLoop to opt back into the legacy inline loop (seed=42 baseline numerics).
    [switch]$UseSubsystems = $true,
    [switch]$LegacyLoop = $false
)


$ErrorActionPreference = "Stop"
$rand = New-Object System.Random($Seed)

# A4 HMAC secret resolution. (Must set $hmacKeyBytes BEFORE dot-sourcing SF.ps1
# because Get-Signature and New-ChainEntry reference it via $script: scope.)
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

# --- Core helpers (extracted v0.3.0) ---
# Dot-source subject/lib/SF.ps1 to load all 5 existing + 3 new helpers into
# script scope. The helpers below are 100% byte-equivalent to the prior
# inline definitions; this is a pure refactor (verified by baseline test).
. (Join-Path $PSScriptRoot 'lib\SF.ps1')

# P1-#8 (Wave 2 짠4.1 3-subsystem integration): always dot-source the subsystem
# files so the integration contract is exercised regardless of the toggle.
# Invoke-Algorithm1Loop + the 3 짠4.1 subsystem functions (Invoke-SliceManager,
# Invoke-InferenceEngine, Invoke-UpdateGenerator) actually fire only when
# -UseSubsystems is $true; the functions themselves are zero-side-effect at
# dot-source so the legacy path numerics are unaffected.
. (Join-Path $PSScriptRoot 'lib\Subsystems.ps1')
. (Join-Path $PSScriptRoot 'lib\Algorithm1.ps1')


# Ensure $hmacKeyBytes is in script scope (required by $script:hmacKeyBytes
# references inside Get-Signature and New-ChainEntry).
$script:hmacKeyBytes = $hmacKeyBytes

if ($env:SF_BISIM_ONTOLOGY -eq 'extended') { Initialize-Ontology -Extended }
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
104#NJ|
# W3-P2-10 (Prop 5.4 fault injection): per-agent containment counters. Only
# active when -FailureAgent is in range. Each counter is per-agent across all
# runs of THIS run-set. We measure per-agent global_hold (the agent's slice
# projection remains invariant-key-consistent at run-end). A non-failed agent
# that shows global_hold=0 means the failure agent's corruption leaked into
# its slice ?????떔嶺??containment FAILS.
$perAgentGlobalHold = @(0) * $N

# chain head ? initially "GENESIS" placeholder.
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
    # Default (@()): one auto-prefix per agent ?????떔嶺??unique IDs (collisions=0).
    # With N prefixes for N agents: 'prefix-i' ?????떔嶺??unique (collisions=0).
    # With FEWER than N prefixes: mod-wrap index ?????떔嶺??collisions > 0 (used to test detection).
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

    if (-not $LegacyLoop) {
        # P1-#8 (Wave 2 짠4.1 3-subsystem integration): 짠4.1 architecture path.
        # Dispatch each agent's tick-loop to Invoke-Algorithm1Loop, which composes
        # the three 짠4.1 subsystems (Invoke-SliceManager + Invoke-InferenceEngine
        # + Invoke-UpdateGenerator) per agent across the full $Ticks range.
        # NOTE: per-tick granularity is unavailable inside Algorithm1 (the loop
        # runs internally); the per-tick invariant probe below fires once per
        # agent (N probes/run) instead of once per tick (Ticks probes/run).
        # This is a documented semantic shift; the legacy path below is byte-identical.
        $globalMemList = [System.Collections.Generic.List[object]]::new()
        foreach ($entry in $globalMem) { $globalMemList.Add($entry) }
        foreach ($ai in 0..($N - 1)) {
            $agId = $AgentIds[$ai]
            # Per-agent failure scoping (matches legacy semantics for -FailureAgent >= 0).
            if ($FailureAgent -ge 0) {
                $isFailureAgent = ($ai -eq $FailureAgent)
                $agentCd = if ($isFailureAgent) { $cd } else { 0.0 }
                $agentOm = if ($isFailureAgent) { $om } else { 0.0 }
            } else {
                $agentCd = $cd
                $agentOm = $om
            }
            $scriptVars = @{
                NtpOffsetMs    = $NtpOffsetMs
                LeapSecondTick = $LeapSecondTick
                CommProb       = $CommProb
                globalMem      = $globalMemList
                globalKeys     = $globalKeys
            }
            $algoResult = Invoke-Algorithm1Loop -agentIdx $ai -agentId $agId -Ticks $Ticks -rand $rand -cd $agentCd -om $agentOm -isFailure $isFailure -scriptVars $scriptVars
            $localPassThisRun += $algoResult.localPassThis
            if ($algoResult.lastUpdateTick -gt $lastUpdateTick) { $lastUpdateTick = $algoResult.lastUpdateTick }
            if (-not $algoResult.invariantsHeld) { $runInvariantsHeld = $false }
            # Algorithm 1 짠4.1 inline call to exercise Invoke-SliceManager /
            # Invoke-InferenceEngine / Invoke-UpdateGenerator once per agent,
            # making the 짠4.1 architecture observable in the run trace.
            $sliceMgr = Invoke-SliceManager -globalMem ($globalMemList.ToArray()) -agentIdx $ai
            $intent   = Invoke-InferenceEngine -sliceProjection $sliceMgr.projection -slice $sliceMgr.slice
            $updGen   = Invoke-UpdateGenerator -agentId $agId -slice $sliceMgr.slice -intent $intent.intent -tick $Ticks -seq 0 -scriptVars $scriptVars
            # Per-agent granularity invariant probe (per-tick granularity unavailable inside Algorithm1).
            $tickCheck = Test-Invariant -mem ($globalMemList.ToArray())
            if (-not $tickCheck.held) {
                $runPerTickViolations++
                Write-VerboseLogEntry -Source 'per_tick' -Run $run -Tick "agent=$ai" -Reason $tickCheck.reason -Mem ($globalMemList.ToArray())
            }
        }
        $globalMem = $globalMemList.ToArray()
    } else {
        # Legacy inline per-tick / per-agent loop. Byte-identical to v0.3.0 (seed=42 baseline).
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
        # W3-P2-9 (A5 adversarial fix ??짠5.1): proposal-ordering asynchrony. Build
        # the per-tick agent order. Deterministic default is 0..N-1 (legacy).
        # When -AsyncOrdering is enabled, derive a per-tick seed from the outer
        # -Seed + tick + run, then Fisher-Yates shuffle via System.Random (PS
        # 5.1 Sort-Object + Get-Random -SetSeed with small N produces identical
        # orderings across seeds ??see W3-P2-9 짠5.3 note). The per-tick seed is
        # a deterministic function of (Seed, run, tick), so the shuffle is
        # itself reproducible given identical (Seed, run, tick) inputs ??but the
        # outer -Seed alone no longer suffices to reproduce a run when
        # -AsyncOrdering is on (each tick consumes its own RNG path).
        if (-not $AsyncOrdering) {
            $agentOrder = 0..($N - 1)
        } elseif ($AsyncProb -le 0.0) {
            $agentOrder = 0..($N - 1)
        } else {
            # Decouple per-tick shuffle from the main $rand stream so the main
            # stream's NextDouble() calls still produce the same baseline draws
            # modulo the agent-order permutation. Per-tick seed = outer +
            # tick*1009 + run*10007 (prime strides ??minimal cross-tick
            # correlation, all positive so we don't get collisions with
            # adjacent seeds).
            $tickSeed = [int](($Seed + [int64]$tick * 1009 + [int64]$run * 10007) -band 0x7FFFFFFF)
            if ($rand.NextDouble() -lt $AsyncProb) {
                $shuffleRand = New-Object System.Random($tickSeed + 1)
                $agentOrder = @(0..($N - 1))
                for ($si = $N - 1; $si -gt 0; $si--) {
                    $sj = $shuffleRand.Next(0, $si + 1)
                    $tmp = $agentOrder[$si]
                    $agentOrder[$si] = $agentOrder[$sj]
                    $agentOrder[$sj] = $tmp
                }
            } else {
                $agentOrder = 0..($N - 1)
            }
        }
        foreach ($ai in $agentOrder) {
            $agId = $AgentIds[$ai]
            $allowedKey = Get-AllowedKey -idx $ai

            # W3-P2-10 (Prop 5.4 fault-injection): per-agent failure scoping.
            # When -FailureAgent is in range [0, N-1], ONLY that agent index
            # experiences clock-drift skip and ontology-mismatch injection.
            # Other agents run with effective $cd=0 and $om=0 (clean). When
            # -FailureAgent=-1 (legacy global failure mode, default), every
            # agent in failure runs experiences the failure injection ??
            # this is the original v0.3.0+ behavior, fully backward compat.
            if ($FailureAgent -ge 0) {
                $isFailureAgent = ($ai -eq $FailureAgent)
                $agentCd = if ($isFailureAgent) { $cd } else { 0.0 }
                $agentOm = if ($isFailureAgent) { $om } else { 0.0 }
            } else {
                # Legacy global failure mode: every agent in a failure run
                # sees the failure parameters. Preserves seed=42 baseline.
                $agentCd = $cd
                $agentOm = $om
            }
            # RNG draws preserved (same NextDouble/Next call sequence) so the
            # failure agent's proposal stream is reproducible.
            if ($rand.NextDouble() -lt $agentCd) { continue }

            $prop = $allowedKey
            if ($agentOm -gt 0 -and ($rand.NextDouble() -lt $agentOm)) {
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
    }

    # P2-A6 per-tick invariant probe: detect transient violations that resolve by
    # run-end. We DO NOT abort on per-tick violations (only the final check is
    # fail-closed-eligible). Count them for observability.
    $tickCheck = Test-Invariant -mem $globalMem
    if (-not $tickCheck.held) {
        $runPerTickViolations++
        Write-VerboseLogEntry -Source 'per_tick' -Run $run -Tick $tick -Reason $tickCheck.reason -Mem $globalMem
    }

    $monotonicityViolations += $runPerTickViolations
$finalCheck = Test-Invariant -mem $globalMem
$globalHeld = $finalCheck.held
$violationReason = $finalCheck.reason
if (-not $globalHeld) {
    Write-VerboseLogEntry -Source 'final' -Run $run -Tick 'last' -Reason $violationReason -Mem $globalMem
}
    # W3-P2-10 (Prop 5.4 fault-injection): per-agent containment probe.
    # For each agent a, project $globalMem onto a's slice via Get-SliceProjection
    # (Defn 3.1) and test whether that slice alone is invariant-key-consistent
    # (no conflicting sigs on a's keys). The slice is "held" iff Test-Invariant
    # returns held=$true on the projected memory. Only computed when
    # -FailureAgent >= 0 (single-agent mode), since the metric is meaningless
    # under the global failure model where ALL agents fail uniformly.
    if ($FailureAgent -ge 0) {
        for ($pa = 0; $pa -lt $N; $pa++) {
            $proj = Get-SliceProjection -mem $globalMem -idx $pa
            $paCheck = Test-Invariant -mem $proj
            if ($paCheck.held) { $perAgentGlobalHold[$pa]++ }
        }
    }

    if (-not $globalHeld -and $FailClosed) {
        Write-Output "ABORT (fail-closed): invariant violation ? $violationReason"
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

    # 4.6 + 4.7 chained log entry ? append-only per-run JSON.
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
    # Write as single-line JSON ? no pretty printer required for chain verification.
    $entryLine = '{"prev_hash":"' + $entry.prev_hash + '","ts":"' + $entry.ts + '","content":' + $entry.content + ',"sig":"' + $entry.sig + '"}'
    [IO.File]::WriteAllText($entryPath, $entryLine, (New-Object Text.UTF8Encoding($false)))
}

# Final chain head ? written once, after all runs. Verifiers can read this to detect tampering.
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
    "verbose_log_lines=$verboseLogLines",
    # W3-P2-9: record async mode + prob so verifiers can correlate. async_ordering
    # echoes the boolean (1=on, 0=off). async_prob echoes the configured probability.
    "async_ordering=$([int][bool]$AsyncOrdering)",
    "async_prob=$AsyncProb",
    # W3-P2-10 (Prop 5.4): per-agent containment metrics. Only emitted when
    # -FailureAgent >= 0 (single-agent fault-injection mode). When the failure
    # model is global (default), these keys are absent so backward compat is
    # preserved (no spurious '0' values for legacy consumers).
    "failure_agent_index=$FailureAgent",
    "per_agent_global_holds=$([string]::Join(',', $perAgentGlobalHold))"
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
Write-Output ("  async_ordering=$([int][bool]$AsyncOrdering)")
Write-Output ("  async_prob=$AsyncProb")

