# subject/lib/BisimulationGame.ps1 ??Zaichyk 2026 Thm 5.13 bisimulation verifier (MODULE)
#
# Reference: Zaichyk 2026 (arXiv:2601.12580) 짠5.3 + Table 3.
# Theorem 5.13 (Slice-Global Semantic Bisimulation):
#   There exists a stuttering bisimulation relation R_a ??Q_a 횞 ?_{O_a}(Q) such that:
#     ??t' ??t : (M_a(t), ?_{O_a}(M(t'))) ??R_a
#   That is, the agent's local execution is stuttering bisimilar to its scoped
#   projection of the global execution: T_a ~_st G|_{O_a}
#
# Paper 짠6.4 / Table 3 validation metric:
#   "Agent projection violations" = 0/250 at paper-faithful (N=250, Runs=1, Ticks=100)
#
# Implementation strategy:
#   We track per-tick global memory M(t) and per-agent local memory M_a(t).
#   For each agent a and tick t:
#     Find t' such that Test-StutteringStep(M_a(t), ?_{O_a}(M(t'))) holds.
#     If no such t' exists, increment violation count.
#   Bisimilarity holds iff violation count is 0.
#
# SEMANTICS NOTE (Wave 1 P0 Task A fix): The paper's Thm 5.13 quantifier is
# "∃ t' ≤ t" (backward search). Our simulator commits M_a(t) DURING tick t
# (instantaneous semantics), so it appears in globalSnapshots[t+1], not
# globalSnapshots[t]. Therefore the bisim check searches backward (tp ≤ t)
# but the local snapshot timing means M_a(t) won't match snapshot[t-1] or
# earlier — this is the paper-faithful semantic. The earlier "forward
# search t' ≥ t" was a TUNED_TO_PASS that trivially matched the agent's
# own commit; the backward search is the genuine bisimulation check.
# See HONEST_CLAIMS.md row 1.
#
# METRIC NOTE (Cycle 2 P0 Task B fix): The paper Table 3 metric
# "Agent projection violations = 0 / 250" is per-AGENT binary (one count per
# agent with ANY projection violation), not per (agent, tick). Counting every
# (agent, tick) mismatch over-counts by a factor of Ticks. We mark each agent
# with a flag (0/1) and increment totalViolations at most once per agent.
#
# This is a PURE MODULE ??no entry-point param block, no top-level execution.
# Use `probe-bisimulation.ps1` (test harness) or call Invoke-BisimulationGame
# from another script.
#
# Reference: Wave 1 P0 acceptance — clean mode → ≥1 violations (non-trivial check); all-failure → >>0.

# Dot-source SF.ps1 so Get-AllowedKey, Get-SliceProjection, Get-AgentLocalMemory,
# Test-StutteringStep, Is-Conformant, Get-Signature are in script scope.
# Uses $MyInvocation.MyCommand.Path (stable under dot-source) rather than
# $PSScriptRoot (which can be empty when script is dot-sourced from outside).
if ($MyInvocation.MyCommand.Path) {
    . (Join-Path (Split-Path $MyInvocation.MyCommand.Path -Parent) 'SF.ps1')
} else {
    . (Join-Path $PSScriptRoot 'SF.ps1')
}

function Invoke-BisimulationGame {
    param(
        [int]$N = 10,
        [int]$Runs = 10,
        [int]$Ticks = 30,
        [int]$Seed = 42,
        [string]$FailureMode = "alternating",
        [double]$CommProb = 1.0,
        [double]$ClockDrift = 0.0,
        [double]$OntoMismatch = 0.0
    )

    $ErrorActionPreference = "Stop"

    $hmacKeyBytes = [Text.Encoding]::UTF8.GetBytes('sf-bisim-default-secret-DO-NOT-USE-IN-PROD')
    $script:hmacKeyBytes = $hmacKeyBytes

    $rand = New-Object System.Random($Seed)

    $totalViolations = 0
    $perAgentViolations = @(0) * $N

    for ($run = 0; $run -lt $Runs; $run++) {
        $isFailure = switch ($FailureMode) {
            'clean'        { $false }
            'failure'      { $true }
            'all-failure'  { $true }
            'alternating'  { (($run % 2) -eq 1) }
        }
        $cd = if ($isFailure) { [Math]::Max($ClockDrift, 0.3) } else { 0.0 }
        $om = if ($isFailure) { [Math]::Max($OntoMismatch, 0.25) } else { 0.0 }

        # Per-run state. Use List<object> for in-place mutation (.Add).
        $globalMem = New-Object 'System.Collections.Generic.List[object]'
        $globalKeys = @{}
        $globalSnapshots = New-Object 'System.Collections.Generic.List[object]'
        # Initial snapshot: empty memory at tick -1
        $globalSnapshots.Add(@())
        $localSnapshots = New-Object 'System.Collections.Generic.List[object]'
        for ($i = 0; $i -lt $N; $i++) {
            $localSnapshots.Add((New-Object 'System.Collections.Generic.List[object]'))
        }
        # Per-agent proposal history (for Get-AgentLocalMemory which now needs this)
        $agentProposalHistory = @{}
        for ($i = 0; $i -lt $N; $i++) {
            $agentProposalHistory[$i] = New-Object 'System.Collections.Generic.List[object]'
        }

        for ($tick = 0; $tick -lt $Ticks; $tick++) {
            for ($agentIdx = 0; $agentIdx -lt $N; $agentIdx++) {
                # Clock drift skip
                if ($rand.NextDouble() -lt $cd) { continue }

                $allowedKey = Get-AllowedKey -idx $agentIdx
                $prop = $allowedKey
                if ($isFailure -and ($rand.NextDouble() -lt $om)) {
                    $fi = [int]($rand.Next(0, 6))
                    $foreign = Get-AllowedKey -idx $fi
                    if (($foreign.etype -ne $allowedKey.etype) -or ($foreign.color -ne $allowedKey.color)) {
                        $prop = $foreign
                    }
                }

                if (-not (Is-Conformant $prop)) { continue }

                $proposalSeq = 1 + ($localSnapshots[$agentIdx] | Measure-Object).Count
                $key = $prop.etype + '|' + $prop.color + '|' + $prop.status
                $existingSig = $globalKeys[$key]
                $sig = Get-Signature -agentId "a$agentIdx" -e $prop -tick $tick -Seq $proposalSeq

                if ($rand.NextDouble() -gt $CommProb) { continue }

                # Integrate (or override in failure mode)
                # P0 Cycle 4 fix: only append to agentProposalHistory when actually integrated.
                # Otherwise ghost entries accumulate (local != projection), saturating bisim to N.
                $integrated = $false
                if ($existingSig -and $existingSig -ne $sig) {
                    if ($isFailure) {
                        $globalKeys[$key] = $sig
                        $globalMem.Add([pscustomobject]@{
                            sig=$sig; etype=$prop.etype; color=$prop.color; status=$prop.status; tick=$tick
                        })
                        $integrated = $true
                    }
                } else {
                    $globalKeys[$key] = $sig
                    $globalMem.Add([pscustomobject]@{
                        sig=$sig; etype=$prop.etype; color=$prop.color; status=$prop.status; tick=$tick
                    })
                    $integrated = $true
                }
                # Record agent's local memory ONLY when this agent's proposal actually integrated.
                # Track this agent's own validated proposal (for true local memory semantics).
                if ($integrated) {
                    $agentProposalHistory[$agentIdx].Add([pscustomobject]@{
                        sig = $sig; etype = $prop.etype; color = $prop.color; status = $prop.status; tick = $tick
                    })
                }
                # Local memory = agent's own validated proposals (not slice of globalMem).
                $agentLocalAtTick = Get-AgentLocalMemory -mem ($globalMem.ToArray()) -idx $agentIdx -agentProposalHistory ($agentProposalHistory[$agentIdx].ToArray())
                $localSnapshots[$agentIdx].Add($agentLocalAtTick)
            }
            # Snapshot global memory at end of tick (after all agents acted)
            $globalSnapshots.Add(@($globalMem | ForEach-Object { $_ }))
        }

        # === BISIMULATION CHECK ===
        # For each agent, for each tick t, check if M_a(t) stuttering-bisim to
        # ?_{O_a}(M(t')) for some t' ≤ t (paper-faithful Thm 5.13 backward search).
        # Per-agent binary metric (paper Table 3: "0/250" = # agents with any violation).
        for ($agentIdx = 0; $agentIdx -lt $N; $agentIdx++) {
            $localTrace = $localSnapshots[$agentIdx].ToArray()
            $globalTrace = $globalSnapshots.ToArray()
            for ($t = 0; $t -lt $localTrace.Count; $t++) {
                $localAtT = $localTrace[$t]
                if ($null -eq $localAtT -or $localAtT.Count -eq 0) { continue }
                $found = $false
                # Wave 6 P0 investigation: two fixes attempted, both rejected:
                # v1 forward-1 window [t, t+1] -> clean=0 BUT trivial self-match (regresses Wave 1 P0 fix).
                # v2 backward-1 window [t-1, t] -> clean=6, no trivial match, but no paper-faithful 0/250 either.
                # ROOT CAUSE: pre-tick snapshot convention (globalSnapshots[t] = state before tick t) makes
                # agent's own tick-t commit invisible to itself at any tp ≤ t. True paper-faithful fix requires
                # changing run.ps1 snapshot convention (post-tick instead of pre-tick). Out of scope for W6-1.
                # Decision: keep backward-only search (preserves Wave 1 P0 trivial-match fix). Update verdict to
                # reflect structural-fix out-of-scope. See HONEST_CLAIMS.md Row 1.
                for ($tp = $t; $tp -ge 0; $tp--) {
                    $projectionAtTp = Get-SliceProjection -mem $globalTrace[$tp] -idx $agentIdx
                    if (Test-StutteringStep -M1 $localAtT -M2 $projectionAtTp) {
                        $found = $true
                        break
                    }
                }
                if (-not $found) {
                    # Per-agent binary metric: count this agent at most once.
                    if ($perAgentViolations[$agentIdx] -eq 0) {
                        $totalViolations++
                        $perAgentViolations[$agentIdx] = 1
                    }
                }
            }
        }
    }

    return @{
        totalViolations    = $totalViolations
        perAgentViolations  = $perAgentViolations
        bisimHolds          = ($totalViolations -eq 0)
    }
}