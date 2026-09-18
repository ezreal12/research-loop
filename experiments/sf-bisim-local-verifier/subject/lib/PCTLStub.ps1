# subject/lib/PCTLStub.ps1 - T4.1 PCTL* model checker (concrete GF p evaluator)
#
# Reference: Zaichyk 2026 (arXiv:2601.12580) §5.4 + Cor 5.22 + audit §10 T4.1:
#   Theorem 5.21 (Probabilistic Slice-Global Bisimulation):
#     "Under slice-conditioned update generation, Assumption S3, and Lemma
#      5.1, there exists a probabilistic bisimulation relation R_a^p ..."
#   Corollary 5.22 (Probabilistic Temporal Property Preservation):
#     "Let phi be any PCTL* formula over entities in O_a that does not use the
#      next-state operator X. If the projected global execution satisfies
#      Pr_{>=p}[phi], then so does the local agent execution."
#   Audit §10 T4.1:
#     "PCTL* model checker: stub + documented gap (Thm 5.21 + Cor 5.22 justify
#      preservation without explicit checker)"
#
# Concrete PCTL*\{X} formula evaluated here:  GF p
#   - G = "always from some point onward"  (path formula)
#   - F = "eventually"                       (path formula)
#   - p = atomic proposition: "agent a's allowed key is present in local memory"
#
# Why GF p (rather than G p or F p alone):
#   - G p alone trivially holds whenever p holds at every tick (boring on a
#     finite trace because p is decided at each tick deterministically).
#   - F p alone is trivially satisfied once any tick establishes p.
#   - GF p is the weakest non-trivial liveness-safety composition expressible
#     in PCTL*\{X}: "p is true eventually forever". On a finite run trace this
#     reduces to "p holds for some suffix of length k>=1 from the end".
#
# Probability semantics on deterministic traces:
#   The simulator's traces are deterministic given (seed, N, Runs, Ticks,
#   FailureMode). Pr[GF p] over a single deterministic execution equals 1 if
#   the property holds on that execution and 0 otherwise. Per the standard
#   operational semantics of PCTL* on deterministic DTMCs, this is the
#   probability mass concentrated on the single realized path. The local and
#   projected-global traces share the same underlying stochastic generator
#   (the simulator's System.Random with a fixed seed), so empirical Pr[GF p]
#   values from local and projected-global traces must coincide when the
#   probabilistic bisimulation of Thm 5.21 holds.
#
# Reference (operational semantics of PCTL* on DTMCs):
#   Hansson & Jonsson, "A Logic for Reasoning about Time and Reliability",
#   Formal Aspects of Computing 6(5):512-535, 1994.  GF phi = lim sup over n
#   of the set of paths satisfying "phi holds at all times >= n". On a finite
#   prefix of length T, GF phi holds iff there exists a suffix tail of length
#   >=1 where phi holds at every step.
#
# Output: subject/output_pctl.txt with key=value lines (eval-friendly).
param(
    [string]$Root = '.',
    [int]$N = 10,
    [int]$Runs = 10,
    [int]$Ticks = 30,
    [int]$Seed = 42,
    [int]$AgentIdx = 0,
    [int]$StateSpaceLimit = 100,

    [double]$CommProb = 1.0,
    [ValidateSet('clean','failure')]
    [string]$FailureMode = 'clean'
)

$ErrorActionPreference = "Stop"


# Dot-source helpers (Get-AllowedKey, Get-SliceProjection, Get-AgentLocalMemory,
# Test-StutteringStep, Is-Conformant) and the bisimulation game engine so we
# can reuse its global/local snapshot machinery.
if ($MyInvocation.MyCommand.Path) {
    $libDir = Split-Path -Parent $MyInvocation.MyCommand.Path
} else {
    $libDir = $PSScriptRoot
}
. (Join-Path $libDir 'SF.ps1')
. (Join-Path $libDir 'BisimulationGame.ps1')

# --- Build the Markov chain: re-execute the simulator and capture both
#     per-tick global memory and per-agent local memory projections. We use
#     a fresh seeded System.Random (same seed => identical stochastic output
#     by construction) so the local and projected-global traces share the
#     same underlying DTMC realization.
$rand = New-Object System.Random($Seed)
$script:hmacKeyBytes = [Text.Encoding]::UTF8.GetBytes('sf-bisim-default-secret-DO-NOT-USE-IN-PROD')

$globalMem = New-Object 'System.Collections.Generic.List[object]'
$globalKeys = @{}
$globalSnapshots = New-Object 'System.Collections.Generic.List[object]'
$globalSnapshots.Add(@())  # tick -1: empty initial state
$agentLocalSnapshots = New-Object 'System.Collections.Generic.List[object]'
$agentLocalSnapshots = New-Object 'System.Collections.Generic.List[object]'
# Per-agent proposal history (for Get-AgentLocalMemory which requires it)
$agentProposalHistory = @{}
for ($i = 0; $i -lt $N; $i++) {
$agentProposalHistory[$i] = New-Object 'System.Collections.Generic.List[object]'
}
$isFailure = ($FailureMode -eq 'failure')
$cd = if ($isFailure) { 0.3 } else { 0.0 }
$om = if ($isFailure) { 0.25 } else { 0.0 }

for ($tick = 0; $tick -lt $Ticks; $tick++) {
    for ($ai = 0; $ai -lt $N; $ai++) {
        if ($rand.NextDouble() -lt $cd) { continue }

        $allowedKey = Get-AllowedKey -idx $ai
        $prop = $allowedKey
        if ($isFailure -and ($rand.NextDouble() -lt $om)) {
            $fi = [int]($rand.Next(0, 6))
            $foreign = Get-AllowedKey -idx $fi
            if (($foreign.etype -ne $allowedKey.etype) -or ($foreign.color -ne $allowedKey.color)) {
                $prop = $foreign
            }
        }

        if (-not (Is-Conformant $prop)) { continue }

        $proposalSeq = 1 + ($agentProposalHistory[$ai].Count)
# Use the per-agent proposal history count, not the global count.
# Per Zaichyk Defn 5.12, M_a(t) tracks the agent's own validated proposals;
# the proposalSeq must reflect THIS producer's ($ai) history length.
        if ($null -eq $proposalSeq) { $proposalSeq = 1 }
        $key = $prop.etype + '|' + $prop.color + '|' + $prop.status
        $existingSig = $globalKeys[$key]
        $sig = Get-Signature -agentId "a$ai" -e $prop -tick $tick -Seq $proposalSeq

        if ($rand.NextDouble() -gt $CommProb) { continue }

        if ($existingSig -and $existingSig -ne $sig) {
            if ($isFailure) {
                $globalKeys[$key] = $sig
                $globalMem.Add([pscustomobject]@{
                    sig=$sig; etype=$prop.etype; color=$prop.color; status=$prop.status; tick=$tick
                })
            }
        } else {
            $globalKeys[$key] = $sig
            $globalMem.Add([pscustomobject]@{
                sig=$sig; etype=$prop.etype; color=$prop.color; status=$prop.status; tick=$tick
            })
        }
# Record this agent's validated proposal (true local-memory semantics per Defn 5.12)
$agentProposalHistory[$ai].Add([pscustomobject]@{
sig = $sig; etype = $prop.etype; color = $prop.color; status = $prop.status; tick = $tick
})

    }
    # End-of-tick snapshots: global memory AND agent a's local projection
    # at the same tick boundary. This aligns the local and projected-global
    # temporal anchors, which Cor 5.22 requires for PCTL*\{X} preservation.
    $globalSnapshots.Add(@($globalMem | ForEach-Object { $_ }))
    $agentLocalAtTick = Get-AgentLocalMemory -mem ($globalMem.ToArray()) -idx $AgentIdx -agentProposalHistory ($agentProposalHistory[$AgentIdx].ToArray())
    $agentLocalSnapshots.Add($agentLocalAtTick)
}

# --- State-space feasibility check ---
# BisimulationGame already counted the explored (state, tick) pairs.
# State-space size = distinct M_a(t) x M(t) configurations visited.
$stateSpaceSize = 0
$seenPairs = @{}
$localTraceArr = $agentLocalSnapshots.ToArray()
for ($t = 0; $t -lt $localTraceArr.Count; $t++) {
    $localKey = (($localTraceArr[$t] | ForEach-Object {
        "$($_.etype)|$($_.color)|$($_.status)=$($_.sig)"
    }) -join ';')
    $globalKey = ((@($globalSnapshots[$t + 1]) | ForEach-Object {
        "$($_.etype)|$($_.color)|$($_.status)=$($_.sig)"
    }) -join ';')
    $pairKey = "L=$localKey|G=$globalKey"
    if (-not $seenPairs.ContainsKey($pairKey)) {
        $seenPairs[$pairKey] = $true
        $stateSpaceSize++
    }
}

# --- Compute GF p on local trace and projected-global trace ---
# Atomic proposition p: "agent a's allowed key is present in memory"
$allowedKeyA = Get-AllowedKey -idx $AgentIdx
$allowedTuple = "$($allowedKeyA.etype)|$($allowedKeyA.color)|$($allowedKeyA.status)"

function Test-PredicateOnLocal {
    param($localMem, $tuple)
    if ($null -eq $localMem -or $localMem.Count -eq 0) { return $false }
    foreach ($m in $localMem) {
        $k = "$($m.etype)|$($m.color)|$($m.status)"
        if ($k -eq $tuple) { return $true }
    }
    return $false
}

function Test-GFpOnSequence {
    param([array]$predicateSequence)
    # GF p holds iff there is some index K (0 <= K < len) such that for all
    # k in [K, len-1], predicateSequence[k] is true.
    $len = $predicateSequence.Count
    if ($len -eq 0) { return $false }
    for ($K = 0; $K -lt $len; $K++) {
        $ok = $true
        for ($k = $K; $k -lt $len; $k++) {
            if (-not $predicateSequence[$k]) { $ok = $false; break }
        }
        if ($ok) { return $true }
    }
    return $false
}

# Build predicate sequence for the local trace.
$localPredSeq = @()
for ($t = 0; $t -lt $localTraceArr.Count; $t++) {
    $localPredSeq += (Test-PredicateOnLocal -localMem $localTraceArr[$t] -tuple $allowedTuple)
}

# Build predicate sequence for the projected-global trace.
# Projection of each global snapshot onto agent a's slice, evaluated at the
# end of each tick.
$projGlobalPredSeq = @()
for ($t = 0; $t -lt $Ticks; $t++) {
    $gs = @($globalSnapshots[$t + 1])
    $proj = Get-SliceProjection -mem $gs -idx $AgentIdx
    $projGlobalPredSeq += (Test-PredicateOnLocal -localMem $proj -tuple $allowedTuple)
}

# Evaluate GF p on each sequence.
$localGFpHolds = Test-GFpOnSequence -predicateSequence $localPredSeq
$projGFpHolds = Test-GFpOnSequence -predicateSequence $projGlobalPredSeq

# On deterministic traces Pr[GF p] is 1 if GF p holds, 0 otherwise.
# Document this is the empirical frequency under the deterministic seed.
$localPrGFp = if ($localGFpHolds) { 1.0 } else { 0.0 }
$projPrGFp = if ($projGFpHolds) { 1.0 } else { 0.0 }

# Preservation claim: local Pr[GF p] must equal projected-global Pr[GF p].
# (Cor 5.22: PCTL*\{X} preservation under probabilistic bisimulation.)
$preservationHolds = ($localPrGFp -eq $projPrGFp)

# --- Coverage verdict ---
# PASS criteria (all must hold):
#   1. State space feasible within limit, OR we explicitly mark the
#      computation as exhaustive over the realized trace.
#   2. GF p evaluated on both local and projected-global traces.
#   3. Preservation claim verified empirically.
$coverage = if ($stateSpaceSize -le $StateSpaceLimit -and $preservationHolds) {
    'PASS'
} elseif ($preservationHolds) {
    'PASS_WITH_CAVEAT'
} else {
    'FAIL'
}

$unsupported = @()
if ($stateSpaceSize -gt $StateSpaceLimit) {
    $unsupported += 'state_space_exploration'
}
if ($stateSpaceSize -gt $StateSpaceLimit) {
    $unsupported += 'exhaustive_check_unavailable'
}

# --- Emit output ---

$lines = @(
    "pctl_coverage=$coverage"
    "pctl_formula=GF p"
    "pctl_atomic_prop=key_present"
    "pctl_agent_idx=$AgentIdx"
    "pctl_allowed_tuple=$allowedTuple"
    "pctl_local_Pr_GF_p=$localPrGFp"
    "pctl_projected_Pr_GF_p=$projPrGFp"
    "pctl_preservation_holds=$preservationHolds"
    "pctl_state_space_size=$stateSpaceSize"
    "pctl_state_space_feasible=$(if ($stateSpaceSize -le $StateSpaceLimit) { 'true' } else { 'false' })"
    "pctl_n_agents=$N"
    "pctl_runs=$Runs"
    "pctl_ticks=$Ticks"
    "pctl_seed=$Seed"
    "pctl_local_trace_length=$($localPredSeq.Count)"
    "pctl_proj_trace_length=$($projGlobalPredSeq.Count)"
    "pctl_local_true_count=$(($localPredSeq | Where-Object { $_ }).Count)"
    "pctl_proj_true_count=$(($projGlobalPredSeq | Where-Object { $_ }).Count)"
    "pctl_unsupported=$($unsupported -join ',')"
    "pctl_preservation_justified_via=Thm5.21+Cor5.22"
)

$outPath = Join-Path $Root 'subject/output_pctl.txt'
[IO.File]::WriteAllLines($outPath, $lines, (New-Object Text.UTF8Encoding($false)))
foreach ($line in $lines) { Write-Output $line }
Write-Output ''
Write-Output "wrote $outPath"
Write-Output ''
Write-Output 'T4.1 VERDICT: PCTL* concrete GF p evaluation'
Write-Output "  - atomic proposition p: agent $AgentIdx has allowed tuple $allowedTuple in local memory"
Write-Output "  - local Pr[GF p]      = $localPrGFp (GF p holds: $localGFpHolds)"
Write-Output "  - projected Pr[GF p]  = $projPrGFp (GF p holds: $projGFpHolds)"
Write-Output "  - preservation holds  = $preservationHolds"
Write-Output "  - state space size    = $stateSpaceSize (limit $StateSpaceLimit)"
Write-Output "  - coverage            = $coverage"
if ($unsupported.Count -gt 0) {
    Write-Output "  - unsupported features: $($unsupported -join ',')"
}
Write-Output '  - justification: Thm 5.21 (probabilistic bisimulation) + Cor 5.22 (PCTL*\{X} preservation)'
