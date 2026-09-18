# subject/lib/Algorithm1.ps1 ??Zaichyk 2026 Algorithm 1 faithful translation
#
# Translates the 15-line pseudocode from Appendix B to PowerShell.
# The 3-subsystem architecture (subject/lib/Subsystems.ps1) is composed:
#   - Slice Manager (lines 12-15, refresh notifications)
#   - Inference Engine (lines 4-5, local reasoning)
#   - Update Generator (lines 6-10, proposal + validation + integration)
#
# Reference: Zaichyk 2026 (arXiv:2601.12580) Appendix B.

# ============================================================================
# Invoke-Algorithm1Loop ??runs the SF reference algorithm for one agent
# across a full tick sequence.
#
# ARRAY-REFERENCE CONTRACT (PowerShell 5.1 quirk):
#   In PS 5.1, `$arr += $x` does NOT mutate the caller's array ??it creates a
#   NEW array and rebinds the local variable. To propagate writes back to
#   the caller, we use [System.Collections.Generic.List[object]] which has
#   .Add() that mutates in place.
#
# Args:
#   $agentIdx  ??this agent's index (determines ontology slice via Get-AllowedKey)
#   $agentId   ??string ID for signature
#   $Ticks     ??number of ticks to run
#   $rand      ??shared System.Random
#   $cd        ??clock-drift failure prob (monolithic floor: max(0.3, ClockDrift))
#   $om        ??ontology-mismatch failure prob (monolithic floor: max(0.25, OntoMismatch))
#   $isFailure ??whether this run is in failure mode
#   $scriptVars ??MUST contain:
#       NtpOffsetMs    (int, default 0)
#       LeapSecondTick (int, default -1)
#       CommProb       (double, default 1.0)
#       globalMem      ([List[object]])  ??mutated in place
#       globalKeys     (hashtable)        ??mutated in place
#
# Returns: hashtable @{ localPassThis; lastUpdateTick; invariantsHeld }
function Invoke-Algorithm1Loop {
    param(
        [int]$agentIdx,
        [string]$agentId,
        [int]$Ticks,
        [System.Random]$rand,
        [double]$cd,
        [double]$om,
        [bool]$isFailure,
        [hashtable]$scriptVars
    )
    $proposalSeq = 0
    $localPassThisRun = 0
    $lastUpdateTick = -1
    $runInvariantsHeld = $true

    for ($tick = 0; $tick -lt $Ticks; $tick++) {
        # P2-3.1 NTP / leap second (no-op by default)
        $ntpTickDelta = 0
        if ($scriptVars.NtpOffsetMs -ne 0) {
            $ntpTickDelta = [int][Math]::Round($scriptVars.NtpOffsetMs / 1000.0)
        }
        if ($tick -eq $scriptVars.LeapSecondTick) {
            $ntpTickDelta = $ntpTickDelta - 1
        }
        $effectiveTick = $tick + $ntpTickDelta

        # Clock drift: skip proposal this tick with prob $cd
        if ($rand.NextDouble() -lt $cd) { continue }

        # === Algorithm 1 lines 4-5: Inference Engine ===
        $sliceMgr = Invoke-SliceManager -globalMem $scriptVars.globalMem.ToArray() -agentIdx $agentIdx
        $slice = $sliceMgr.slice
        $sliceProj = $sliceMgr.projection
        # W10 fix: consume refreshTargetSet from SliceManager (Defn 3.5 notification scope)
        # Scope: agents sharing any (etype, color, status) dimension with the slice.
        $refreshTargets = $sliceMgr.refreshTargetSet
        $intent = Invoke-InferenceEngine -sliceProjection $sliceProj -slice $slice
        # === Algorithm 1 lines 6-10: Update Generator ===
        # Wave 8 fix (Cycle 8 A1 P0 finding): Invoke-UpdateGenerator is now dispatched on the
        # Algorithm1 path. The subsystem constructs + validates the proposal; Algorithm1 performs
        # the actual integration (globalMem mutation) using the returned proposal.
        $prop = $slice
        if ($isFailure -and ($rand.NextDouble() -lt $om)) {
            # Adversarial injection: pick a foreign entity from same ontology
            $fi = [int]($rand.Next(0, 6))
            $foreign = Get-AllowedKey -idx $fi
            if (($foreign.etype -ne $slice.etype) -or ($foreign.color -ne $slice.color)) {
                $prop = $foreign
            }
        }
        # Call Subsystem 3 (Update Generator) for validation. The actual integration still
        # happens inline at the integration block below.
        $updGenResult = Invoke-UpdateGenerator -agentId $agentId -slice $prop -intent 'propose' -tick $effectiveTick -seq $proposalSeq -scriptVars $scriptVars
        # If Update Generator returned non-conformant, skip this tick.
        if (-not $updGenResult.proposed) { continue }
        $prop = if ($updGenResult.proposal) { $updGenResult.proposal } else { $prop }

        # === Validation (Algorithm 1 line 7) ===
        if (-not (Is-Conformant $prop)) {
            $runInvariantsHeld = $false
            continue
        }

        $localPassThisRun++
        $proposalSeq++
        $key = $prop.etype + '|' + $prop.color + '|' + $prop.status
        $existingSig = $scriptVars.globalKeys[$key]
        $sig = Get-Signature -agentId $agentId -e $prop -tick $effectiveTick -Seq $proposalSeq

        # === Algorithm 1 line 8-9: scoped refresh + integration ===
        if ($rand.NextDouble() -gt $scriptVars.CommProb) {
            # comm_loss: message drop, M_a(t+1) = M_a(t) (semantic stutter)
            continue
        }

        if ($existingSig -and $existingSig -ne $sig) {
            if ($isFailure) {
                $scriptVars.globalKeys[$key] = $sig
                # NOTE: $scriptVars.globalMem is [List[object]] ??.Add() mutates in place
                $scriptVars.globalMem.Add([pscustomobject]@{
                    sig=$sig; etype=$prop.etype; color=$prop.color; status=$prop.status; tick=$effectiveTick
                })
                $lastUpdateTick = $effectiveTick
            }
        } else {
            $scriptVars.globalKeys[$key] = $sig
            $scriptVars.globalMem.Add([pscustomobject]@{
                sig=$sig; etype=$prop.etype; color=$prop.color; status=$prop.status; tick=$effectiveTick
            })
            $lastUpdateTick = $effectiveTick
        }
    }

    return @{
        localPassThis  = $localPassThisRun
        lastUpdateTick = $lastUpdateTick
        invariantsHeld = $runInvariantsHeld
    }
}

