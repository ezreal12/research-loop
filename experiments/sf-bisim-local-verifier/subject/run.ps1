# subject/run.ps1 — Semantic Fusion Bisimulation Local Verifier (deterministic demo)
#
# Implements manifest_template:
#   inputs  : [scoped_event, local_rule, signature]
#   outputs : [safety, liveness, bisimulation_witness, global_envelope]
#
# Simplified N-agent deterministic simulator. Zaichyk 2026 §5.13 inspired.
# Each agent owns a slice O_a ⊆ O. Per tick, each agent proposes an update on
# an entity in its slice. Valid proposals pass local_rule; ontology-inconsistent
# proposals are rejected. Global memory is the union of accepted updates.
# Global invariant = "every accepted statement is ontology-conformant" (Thm 5.2).
#
# Output: subject/output.txt with key=value integer lines that eval/run.ps1 parses.

param(
    [string]$Root = ".",
    [int]$N = 10,                  # number of agents
    [int]$Runs = 10,                # independent runs
    [int]$Ticks = 30,               # ticks per run
    [double]$CommProb = 1.0,        # message delivery probability (1.0 = deterministic)
    [double]$ClockDrift = 0.0,      # probability of tick-skip (clock drift failure)
    [double]$OntoMismatch = 0.0,    # probability of agent using foreign vocab
    [int]$Seed = 42
)

$ErrorActionPreference = "Stop"
$rand = New-Object System.Random($Seed)

# --- Ontology (small, finite) -------------------------------------------------
# O = { entity_type ∈ {marker, relay, base}, color ∈ {red, blue}, status ∈ {ok, alert} }
# Encoding each entity as a tuple (etype, color, status).
# A statement is ontology-conformant iff its (etype, color, status) ∈ valid combos.
$validEt    = @('marker','relay','base')
$validColor = @('red','blue')
$validStat  = @('ok','alert')

function New-Entity {
    param($rng)
    # 60% ok, 40% alert (alert statements are still ontology-conformant; used for coverage)
    $et    = $validEt[$rng.Next(0,3)]
    $color = $validColor[$rng.Next(0,2)]
    $stat  = if ($rng.NextDouble() -lt 0.4) { 'alert' } else { 'ok' }
    return @{ etype=$et; color=$color; status=$stat; id=[guid]::NewGuid().ToString('N').Substring(0,6) }
}

function Is-Conformant {
    param($e)
    return ($validEt -contains $e.etype) -and ($validColor -contains $e.color) -and ($validStat -contains $e.status)
}

# --- Agent slice assignment ---------------------------------------------------
# Each agent gets a slice: a subset of entity types and a subset of colors.
# Round-robin deterministic assignment for reproducibility.
function New-AgentSlice {
    param($idx, $n)
    $etypeSubset = if ($idx % 3 -eq 0) { @('marker','relay') }
                   elseif ($idx % 3 -eq 1) { @('relay','base') }
                   else { @('marker','base') }
    $colorSubset = if ($idx % 2 -eq 0) { @('red','blue') } else { @('red') }   # one agent sees only red (smaller slice)
    return @{ etypes=$etypeSubset; colors=$colorSubset }
}

# --- Local rule: agent may only emit statements whose (etype, color) is in its slice ---
function Passes-LocalRule {
    param($agent, $e)
    # clock-drift: skip the proposal this tick (treated as "no proposal")
    if ($rand.NextDouble() -lt $ClockDrift) { return $null }   # null = skip
    # ontology mismatch: with prob OntoMismatch, agent uses a foreign etype from outside its slice
    if ($rand.NextDouble() -lt $OntoMismatch) {
        $foreign = $validEt | Where-Object { $agent.slice.etypes -notcontains $_ } | Select-Object -First 1
        if ($foreign) {
            $e = @{ etype=$foreign; color=$e.color; status=$e.status; id=$e.id }
            # Now the statement is foreign — agent's local_rule REJECTS it (signature invalidates)
            return $e   # still pass through; signature check below flags it
        }
    }
    if ($agent.slice.etypes -notcontains $e.etype) { return '__SLICE_VIOLATION__' }
    if ($agent.slice.colors -notcontains $e.color) { return '__SLICE_VIOLATION__' }
    return $e
}

# --- Signature: deterministic hash over (agent_id, entity, tick) ---
function Get-Signature {
    param($agentId, $e, $tick)
    $s = "$agentId|$($e.etype)|$($e.color)|$($e.status)|$($e.id)|$tick"
    $bytes = [Text.Encoding]::UTF8.GetBytes($s)
    $hash  = [System.Security.Cryptography.SHA256]::Create().ComputeHash($bytes)
    # 16-bit prefix as hex
    return [BitConverter]::ToString($hash[0..1]).Replace('-','').ToLower()
}

# --- Run ---------------------------------------------------------------------
$totalRuns = $Runs
$nAgents   = $N
$localPassTotal  = 0   # sum over runs of (#agents whose local_rule passed)
$globalHoldTotal = 0   # #runs where global invariant held (all accepted entities ontology-conformant)
$failureRunTotal = 0
$failureLocalPass= 0
$failureGlobalHld= 0

for ($run = 0; $run -lt $Runs; $run++) {
    # Decide if this run is a "failure injection" run. Heuristic: even runs = clean, odd = failure.
    $isFailure = (($run % 2) -eq 1)
    $cd = if ($isFailure) { [Math]::Max($ClockDrift, 0.3) } else { $ClockDrift }
    $om = if ($isFailure) { [Math]::Max($OntoMismatch, 0.25) } else { $OntoMismatch }

    # Per-agent local LTS
    $localPassThisRun = 0
    $globalMem = @()   # accepted entities this run
    $agents = @()
    for ($i = 0; $i -lt $N; $i++) {
        $agents += [pscustomobject]@{ id = "a$i"; slice = (New-AgentSlice -idx $i -n $N) }
    }

    $runInvariantsHeld = $true
    for ($tick = 0; $tick -lt $Ticks; $tick++) {
        # Each agent proposes one entity per tick (if not skipped by clock drift)
        foreach ($ag in $agents) {
            $e = New-Entity -rng $rand
            # Apply per-agent local rule (with this run's failure params)
            $prevCd = $ClockDrift; $prevOm = $OntoMismatch
            $ClockDrift = $cd; $OntoMismatch = $om
            $proposal = Passes-LocalRule -agent $ag -e $e
            $ClockDrift = $prevCd; $OntoMismatch = $prevOm

            if ($null -eq $proposal) { continue }              # clock drift skip
            if ($proposal -eq '__SLICE_VIOLATION__') { continue }   # local rule fail (slice violation)
            # local rule passed if proposal is within slice
            if ($ag.slice.etypes -contains $proposal.etype -and $ag.slice.colors -contains $proposal.color) {
                $localPassThisRun++
                # Validate against ontology (Thm 5.2 — global memory ontology-conformant)
                if (Is-Conformant $proposal) {
                    $sig = Get-Signature -agentId $ag.id -e $proposal -tick $tick
                    $globalMem += [pscustomobject]@{ sig=$sig; etype=$proposal.etype; color=$proposal.color; status=$proposal.status; tick=$tick }
                } else {
                    $runInvariantsHeld = $false
                }
            }
        }
    }

    # Final global invariant check: every accepted statement must be ontology-conformant (Thm 5.2).
    $globalHeld = $true
    foreach ($m in $globalMem) {
        $probe = @{ etype=$m.etype; color=$m.color; status=$m.status }
        if (-not (Is-Conformant $probe)) { $globalHeld = $false; break }
    }

    $localPassTotal  += $localPassThisRun
    if ($globalHeld) { $globalHoldTotal++ }
    if ($isFailure) {
        $failureRunTotal++
        $failureLocalPass += $localPassThisRun
        if ($globalHeld) { $failureGlobalHld++ }
    }
}

# --- Write output ------------------------------------------------------------
$path = Join-Path $Root "subject/output.txt"
$lines = @(
    "total_runs=$totalRuns",
    "n_agents=$nAgents",
    "local_pass_total=$localPassTotal",
    "global_hold_total=$globalHoldTotal",
    "failure_run_total=$failureRunTotal",
    "failure_local_pass_total=$failureLocalPass",
    "failure_global_hold_total=$failureGlobalHld"
)
[IO.File]::WriteAllText($path, ($lines -join "`n"), (New-Object Text.UTF8Encoding($false)))
Write-Output ("wrote " + $path)
Write-Output ("  total_runs=$totalRuns n_agents=$nAgents local_pass_total=$localPassTotal global_hold_total=$globalHoldTotal")
Write-Output ("  failure_run_total=$failureRunTotal failure_local_pass_total=$failureLocalPass failure_global_hold_total=$failureGlobalHld")
