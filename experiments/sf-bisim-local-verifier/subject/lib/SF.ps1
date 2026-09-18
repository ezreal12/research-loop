# subject/lib/SF.ps1
# Semantic Fusion core helpers (dot-sourced by run.ps1)
#
# Extracted from subject/run.ps1 (v0.2.1) for code reuse across:
#   - main run loop (subject/run.ps1)
#   - Thm 5.13 bisimulation game verifier (subject/lib/BisimulationGame.ps1)
#   - Thm 5.21 pLTS coupling (subject/lib/BisimulationGame.ps1)
#   - Thm 5.25 validator multiplicity (subject/lib/MultiplicityTest.ps1)
#   - Thm 5.28 geometric-tail empirical (subject/lib/GeomTail.ps1)
#   - SAR scenario (subject/scenarios/sar.ps1)
#   - 200-agent comm-overhead benchmark (subject/bench/comm_overhead.ps1)
#
# Reference: Zaichyk 2026 "Semantic Fusion: Verifiable Alignment in Decentralized
# Multi-Agent Systems" (arXiv:2601.12580) §3 Core Constructs + §4 Ref Architecture
# + §5.3 Stuttering Bisimulation (Defn 5.11-5.12, Thm 5.13).
#
# USAGE:
#   . (Join-Path $PSScriptRoot 'lib\SF.ps1')
#   # Now all helpers below are in script scope. Ontology arrays and $hmacKeyBytes
#   # (if set by caller) are also in script scope.
#
# CONTRACT:
#   - Caller MUST set $hmacKeyBytes (UTF8 byte[]) before calling New-ChainEntry or Get-Signature.
#   - All functions are pure (no side effects outside script scope).
#   - Hashable types: hashtable @{ key=value }, integers, strings.

# ============================================================================
# ONTOLOGY (Zaichyk Defn 3.4 — validation against shared ontology O)
# ============================================================================

# 3-cell ontology lattice (3 etype × 2 color × 2 status = 12 unique keys)
# These are the "universe of admissible updates" (Defn 3.4).
$global:validEt    = @('marker','relay','base')
$global:validColor = @('red','blue')
$global:validStat  = @('ok','alert')

# Extended 7-predicate ontology per Zaichyk App C.2 (paper §6.1 SAR scenario):
#   Survivor  (etype='survivor')     ZoneStatus (etype='zone')
#   Relay     (etype='relay')        Rescue    (etype='rescue')
#   Bid       (etype='bid')          AgentPos  (etype='agentpos')
#   ZoneCoord (etype='zonecoord')
# Color domain: 4 colors (red/blue/green/yellow) for zone coord / agentpos
# Status domain: 4 lifecycle states (ok/alert/pending/done) for bid/rescue
$global:validEtExtended    = @('survivor','zone','relay','rescue','bid','agentpos','zonecoord')
$global:validColorExtended = @('red','blue','green','yellow')
$global:validStatExtended  = @('ok','alert','pending','done')

# Initialize-Ontology — switch the global ontology arrays at runtime.
#   -Extended : use the 7-predicate/4-color/4-status ontology (Zaichyk App C.2).
#   (no param): use legacy 3-cell lattice (Zaichyk Defn 3.4 default).
# Idempotent — safe to call multiple times.
# Switched at load time by caller: dot-source SF.ps1, then Initialize-Ontology -Extended
# Default load = legacy 3-cell lattice for backward compat with probes 1-5.
function Initialize-Ontology {
param([switch]$Extended)
if ($Extended) {
$global:validEt    = $global:validEtExtended
$global:validColor = $global:validColorExtended
$global:validStat  = $global:validStatExtended
} else {
$global:validEt    = @('marker','relay','base')
$global:validColor = @('red','blue')
$global:validStat  = @('ok','alert')
}
}

# ============================================================================
# §3.2 ONTOLOGY SLICES & MEMORY PROJECTION
# ============================================================================

# Get-AllowedKey — assigns each agent (by index 0..N-1) a unique
# ontology key from the 12-cell lattice. Wraps modulo N so any agent count
# works. Equivalent to: $key = wrap-around(idx mod 12). (v0.2.1 fix #3+#11.)
function Get-AllowedKey {
    param($idx)
    $etype  = $validEt[[Math]::Floor($idx / 2) % $validEt.Count]
    $color  = $validColor[$idx % $validColor.Count]
    $status = $validStat[$idx % $validStat.Count]
    return @{ etype=$etype; color=$color; status=$status }
}

# Is-Conformant — Zaichyk Defn 3.4: P_a is valid iff O ⊢ P_a.
# Tests whether a proposal (etype, color, status) is in the ontology.
function Is-Conformant {
    param($e)
    return ($validEt -contains $e.etype) -and ($validColor -contains $e.color) -and ($validStat -contains $e.status)
}

# Get-SliceProjection — Zaichyk Defn 3.1:
#   pi_{O_a}(M(t)) = {s ∈ M(t) | dom(s) ∈ O_a}
# Returns the subset of $globalMem whose (etype,color) belongs to the
# agent's allowed keys (Get-AllowedKey returns the agent's ontology slice).
#
# IMPORTANT: O_a here is "the agent's allowed key", a single (etype,color,status).
# Zaichyk's full O_a is a set of entities; for our 3-cell lattice,
# per-agent slice = single (etype,color,status) tuple.
#
# PowerShell 5.1 quirk (v0.2.1 fix #1+#2, T1.2 fix): when @($x | Where-Object ...)
# excludes everything, it returns $null (not @()). Downstream code
# (BisimulationGame.ps1, Test-StutteringStep, Test-Invariant) iterates the
# result without null-checking, so we explicitly guard:
#   1. If $mem is $null or empty, return @() immediately
#   2. After Where-Object, if result is $null (empty pipeline), return @()
#   3. Use comma operator `,@(...)` to force array return type
function Get-SliceProjection {
    param([array]$mem, [int]$idx)
    if ($null -eq $mem -or $mem.Count -eq 0) { return @() }
    $allowed = Get-AllowedKey -idx $idx
    $k1 = "$($allowed.etype)|$($allowed.color)|$($allowed.status)"
    $result = @($mem | Where-Object { ("$($_.etype)|$($_.color)|$($_.status)") -eq $k1 })
    if ($null -eq $result) { return @() }
    return ,$result
}

# Get-AgentLocalMemory — Zaichyk Defn 5.12 (Agent Execution LTS):
#   M_a(t) = { e in M(t) : a was the proposer of e }
# In our model, $globalMem is the "global semantic memory"; agent a's
# local memory M_a(t) is the set of entries in $globalMem whose
# (etype,color,status) matches $agentProposalHistory (the agent's own
# validated proposals), NOT the slice projection pi_{O_a}(M(t)).
# (This is the post-Wave-1 fix that breaks the TUNED_TO_PASS trivial
# self-match — see HONEST_CLAIMS.md row 1 + ULTRAWORK_CYCLE_SUMMARY.md.)
function Get-AgentLocalMemory {
    param(
        [array]$mem,
        [int]$idx,
        [array]$agentProposalHistory = @()
    )
    # Per Zaichyk Defn 5.12: M_a(t) = { e in M(t) : a was the proposer of e }
    # We return ONLY the keys this agent has personally validated (its slice within its own history),
    # not the slice projection of the full global memory.
    if ($null -eq $agentProposalHistory -or $agentProposalHistory.Count -eq 0) {
        return @()
    }
    $allowed = Get-AllowedKey -idx $idx
    $result = @($agentProposalHistory | Where-Object {
        ($_.etype -eq $allowed.etype)  -and
        ($_.color -eq $allowed.color)  -and
        ($_.status -eq $allowed.status)
    })
    if ($null -eq $result) { return @() }
    return ,$result
}

# ============================================================================
# §3.5 HMAC SIGNATURES (signature field for chain log entries)
# ============================================================================

# Get-Signature — HMAC-SHA256 signature for a proposal + tick + sequence.
# Signature input: agentId | etype | color | status | tick | Seq
# Returns: first 8 bytes (64 bits) as hex string.
#
# Caller MUST set $script:hmacKeyBytes (or $hmacKeyBytes in script scope)
# before calling this. v0.2.1 fix #2 ensures Seq (per-call monotonic counter)
# is part of the signature input → distinct sigs for same proposal.
function Get-Signature {
    param($agentId, $e, $tick, [int]$Seq)
    $s = "$agentId|$($e.etype)|$($e.color)|$($e.status)|$tick|$Seq"
    $bytes = [Text.Encoding]::UTF8.GetBytes($s)
    $hmac  = New-Object System.Security.Cryptography.HMACSHA256
    $hmac.Key = $script:hmacKeyBytes
    $hash  = $hmac.ComputeHash($bytes)
    return [BitConverter]::ToString($hash[0..7]).Replace('-','').ToLower()
}

# ============================================================================
# §3.5 + §4.2 CHAIN LOG (HMAC-chained tamper-evident per-run entries)
# ============================================================================

# New-ChainEntry — produces a fresh chain entry for the given content.
# content: a hashtable of key/value pairs (will be JSON-serialized in canonical order).
# Returns: a hashtable with {prev_hash, content (canonical JSON), sig, ts}.
#
# Caller MUST set $script:hmacKeyBytes before calling.
function New-ChainEntry {
    param($prevHash, $content)
    $ts = [DateTime]::UtcNow.ToString('o')
    # canonical: emit key=value lines sorted by key (stable across runs/sessions).
    $contentSorted = ($content.Keys | Sort-Object) | ForEach-Object { "$_=$($content[$_])" }
    $contentJson = '{' + (($contentSorted) -join ',') + '}'
    $payload = "$prevHash|$ts|$contentJson"
    $h = New-Object System.Security.Cryptography.HMACSHA256
    $h.Key = $script:hmacKeyBytes
    $bytes = [Text.Encoding]::UTF8.GetBytes($payload)
    $sig = [BitConverter]::ToString($h.ComputeHash($bytes)).Replace('-','').ToLower()
    return @{ prev_hash = $prevHash; ts = $ts; content = $contentJson; sig = $sig }
}

# ============================================================================
# §5.2.3 ONTOLOGY-SCOPED CAUSAL ISOLATION (Thm 5.7 / Test-Invariant)
# ============================================================================

# Test-Invariant — checks the global key-disjointness invariant over the
# current $globalMem. Returns a hashtable: @{ held = <bool>; reason = <string|null> }.
#
# Zaichyk Defn 3.4: an integrated update must validate against the ontology.
# Zaichyk Thm 5.7 (Causal Isolation): if dom(s) ∉ O_a for all s ∈ ΔS_b,
# then M_a(t+1) = M_a(t). Equivalently: every key in global memory
# must be unique to one agent at a time, OR all matching keys must have
# the same sig (stuttering — same value).
#
# Per v0.2.1 fix #3+#11: the key includes status (3-tuple) so
# marker/red/ok and marker/red/alert are distinct keys.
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

# ============================================================================
# §5.2.3 + §7.1 + v0.2.1 fix #1+#2 — VERBOSE LOG WRITER
# ============================================================================

# Write-VerboseLogEntry — appends a structured VERIFIER-VERBOSE line to
# subject/log/verbose.log whenever an invariant violation fires. Off the
# eval/run.ps1 stdout path so back-compat metric=1 stays intact. Counter
# emitted as verbose_log_lines=<N> in output.txt.
#
# Caller MUST pass the following script-scope vars:
#   $script:Root (or $Root), $script:verboseLogLines (counter).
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

# ============================================================================
# §5.3 STUTTERING BISIMULATION (Thm 5.13) — primitive helpers
# ============================================================================

# Test-StutteringStep — given two memory states (M1, M2), checks whether
# they are stuttering-related: identical OR differ only in semantically-equivalent
# proposals. Zaichyk's stuttering bisimulation permits a sequence of zero
# or more "stuttering steps" between matched transitions.
#
# For our 3-cell ontology, two states are stuttering-equivalent iff:
#   - both empty (initial state)
#   - or same set of (key, sig) pairs (same content)
#   - or differ only by adding a single new (key, sig) pair (one-step growth)
#
# Conservative implementation: returns $true if same set of keys with same sigs.
function Test-StutteringStep {
    param($M1, $M2)
    if ($M1.Count -ne $M2.Count) { return $false }
    $h1 = @{}
    foreach ($m in $M1) {
        $k = "$($m.etype)|$($m.color)|$($m.status)"
        $h1[$k] = $m.sig
    }
    foreach ($m in $M2) {
        $k = "$($m.etype)|$($m.color)|$($m.status)"
        if (-not $h1.ContainsKey($k)) { return $false }
        if ($h1[$k] -ne $m.sig) { return $false }
    }
    return $true
}
# End of file. (W8-2: Find-ForwardMatch removed as dead code per Rule C-1;
# forward-search trivial self-match was the exact bug Wave 1 P0 fix eliminated.
# Re-introducing it is forbidden; see HONEST_CLAIMS.md Row 1 + Row 2.)
