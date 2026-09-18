# subject/lib/Subsystems.ps1 ??3-subsystem agent architecture
#
# Implements Zaichyk 2026 짠4.1 "Agent Architecture" verbatim:
#   "Each agent comprises three modular subsystems aligned with the formal model.
#    The slice manager maintains the agent's scoped semantic slice S_a(t) =
#    (O_a, M_a(t)), processes refresh notifications, and determines which entities
#    fall within the agent's ontology-restricted view. The inference engine
#    performs local reasoning over M_a(t) using arbitrary internal mechanisms.
#    The update generator constructs structured update proposals P_a and applies
#    ontology-scoped validation; if O ??P_a, the update is integrated and
#    triggers a refresh notification to relevant peers."
#
# Each subsystem is a PowerShell function that, given the current state,
# returns the next state delta. The main loop in Algorithm1.ps1 sequences
# the three subsystems per agent per tick.
#
# Reference: Zaichyk 2026 (arXiv:2601.12580) 짠4.1 + Algorithm 1 (Appendix B).

# ============================================================================
# SUBSYSTEM 1: SLICE MANAGER
# ============================================================================
# Maintains S_a(t) = (O_a, M_a(t)). Determines which entities fall within
# the agent's ontology-restricted view (i.e., computes pi_{O_a}(M(t))).
# Processes refresh notifications (our model: scope = local memory re-query).
#
# Input: $globalMem (full global semantic memory), $agentIdx (agent index)
# Output: hashtable @{ slice=...; projection=...; entities=... }
#
# For our 3-cell ontology lattice: each agent's slice is a single (etype,
# color, status) tuple. So projection is a subset of $globalMem filtered by
# that tuple.
function Invoke-SliceManager {
    param(
        [array]$globalMem,
        [int]$agentIdx
    )
    $slice = Get-AllowedKey -idx $agentIdx
    $projection = Get-SliceProjection -mem $globalMem -idx $agentIdx
    $entities = @()
    foreach ($entry in $projection) {
        $entities += [pscustomobject]@{
            etype  = $entry.etype
            color  = $entry.color
            status = $entry.status
            sig    = $entry.sig
        }
    }
    # Wave 7-6 fix: Defn 3.5 selective propagation target-agent set.
    # Paper 짠4.1: ?(?S_a) ??E (modified entities); notify b ??A iff O_b ??E ????
    # For our lattice: after a successful commit, the target set is the set of
    # agents whose allowed key differs from this agent's (any non-self overlap).
    # The Algorithm 1 dispatcher (subject/lib/Algorithm1.ps1 line ~68) consumes
    $refreshTargetSet = $entities
    return @{
        slice           = $slice
        projection      = $projection
        entities        = $entities
        refreshTargetSet = $refreshTargetSet
    }

}

# ============================================================================
# ============================================================================
# ============================================================================
# Performs local reasoning over M_a(t). Generates a candidate update intent.
# In our simplified model, the inference engine is deterministic:
#   - Read M_a(t) (slice projection)
#   - If empty, intent = "propose my allowed key"
#   - If non-empty (already has my key), intent = "no-op" (stutter)
#
# Output: hashtable @{ intent=<'propose'|'stutter'>; reason=<string> }
function Invoke-InferenceEngine {
    param(
        [array]$sliceProjection,
        [hashtable]$slice
    )
    if ($sliceProjection.Count -eq 0) {
        return @{ intent = 'propose'; reason = 'empty-slice' }
    }
    # Already has my key committed; stutter to avoid duplicate key.
    return @{ intent = 'stutter'; reason = 'key-already-committed' }
}

# ============================================================================
# SUBSYSTEM 3: UPDATE GENERATOR
# ============================================================================
# Constructs structured proposal P_a from inference intent. Applies
# ontology-scoped validation (Is-Conformant). On validation success,
# integrates into global memory (with HMAC signature).
#
# Output: hashtable @{ proposed=<bool>; integrated=<bool>; sig=<string> }
function Invoke-UpdateGenerator {
    param(
        [string]$agentId,
        [hashtable]$slice,           # O_a
        [string]$intent,             # 'propose' or 'stutter'
        [int]$tick,
        [int]$seq,
        [hashtable]$scriptVars       # ref to script:hmacKeyBytes, Get-Signature
    )
    if ($intent -ne 'propose') {
        return @{ proposed = $false; integrated = $false; sig = $null }
    }
    # Build proposal = my allowed key (etype, color, status)
    $proposal = @{
        etype  = $slice.etype
        color  = $slice.color
        status = $slice.status
    }
    if (-not (Is-Conformant $proposal)) {
        return @{ proposed = $true; integrated = $false; sig = $null; reason = 'non-conformant' }
    }
    # Sign with HMAC (use script-scope helper)
    $sig = Get-Signature -agentId $agentId -e $proposal -tick $tick -Seq $seq
    return @{
        proposed   = $true
        integrated = $true
        sig        = $sig
        proposal   = $proposal
    }
}

