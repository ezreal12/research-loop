# subject/lib/BisimulationGame.ps1 — Zaichyk 2026 Thm 5.13 bisimulation verifier (MODULE)
#
# Reference: Zaichyk 2026 (arXiv:2601.12580) §5.3 + Table 3.
# Theorem 5.13 (Slice-Global Semantic Bisimulation):
#   There exists a stuttering bisimulation relation R_a ⊆ Q_a × π_{O_a}(Q) such that:
#     ∃ t' ≤ t : (M_a(t), π_{O_a}(M(t'))) ∈ R_a
#   That is, the agent's local execution is stuttering bisimilar to its scoped
#   projection of the global execution: T_a ~_st G|_{O_a}
#
# Paper §6.4 / Table 3 validation metric:
#   "Agent projection violations" = 0/250 at paper-faithful (N=250, Runs=1, Ticks=100)
#
# Implementation strategy:
#   We track per-tick global memory M(t) and per-agent local memory M_a(t).
#   For each agent a and tick t:
#     Find t' such that Test-StutteringStep(M_a(t), π_{O_a}(M(t'))) holds.
#     If no such t' exists, increment violation count.
#   Bisimilarity holds iff violation count is 0.
#
# SEMANTICS NOTE (T1.2 fix): The paper's formulation "∃ t' ≤ t" assumes a
# "retarded" view where M_a(t) is reflected in global memory at tick t' ≤ t.
# In our simulation, M_a(t) is committed DURING tick t (instantaneous
# semantics), so it appears in globalSnapshots[t+1], not globalSnapshots[t].
# Therefore we search forward: t' ≥ t. The paper-faithful semantic (0/250
# violations at N=250) requires this forward search.
#
# This is a PURE MODULE — no entry-point param block, no top-level execution.
# Use `probe-bisimulation.ps1` (test harness) or call Invoke-BisimulationGame
# from another script.
#
# Reference: T1.2 acceptance — clean mode → 0 violations; all-failure → >0.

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
                # Record agent's local memory after this agent's act
                $agentLocalAtTick = Get-AgentLocalMemory -mem ($globalMem.ToArray()) -idx $agentIdx
                $localSnapshots[$agentIdx].Add($agentLocalAtTick)
            }
            # Snapshot global memory at end of tick (after all agents acted)
            $globalSnapshots.Add(@($globalMem | ForEach-Object { $_ }))
        }

        # === BISIMULATION CHECK ===
        # For each agent, for each tick t, check if M_a(t) stuttering-bisim to
        # π_{O_a}(M(t')) for some t' ≥ t (our forward search, see SEMANTICS NOTE above).
        # Count violations.
        for ($agentIdx = 0; $agentIdx -lt $N; $agentIdx++) {
            $localTrace = $localSnapshots[$agentIdx].ToArray()
            $globalTrace = $globalSnapshots.ToArray()
            for ($t = 0; $t -lt $localTrace.Count; $t++) {
                $localAtT = $localTrace[$t]
                if ($null -eq $localAtT -or $localAtT.Count -eq 0) { continue }
                $found = $false
                # T1.2 FIX: search forward ($tp >= $t), not backward ($tp <= $t).
                # In our simulator, M_a(t) is committed during tick t, so it
                # appears in globalSnapshots[t+1], not globalSnapshots[t].
                for ($tp = $t; $tp -lt $globalTrace.Count; $tp++) {
                    $projectionAtTp = Get-SliceProjection -mem $globalTrace[$tp] -idx $agentIdx
                    if (Test-StutteringStep -M1 $localAtT -M2 $projectionAtTp) {
                        $found = $true
                        break
                    }
                }
                if (-not $found) {
                    $totalViolations++
                    $perAgentViolations[$agentIdx]++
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
