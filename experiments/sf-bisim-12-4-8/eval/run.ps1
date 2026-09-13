param([string]$Root=".")

# SF Bisimulation evaluator (deterministic mode, baseline).
# Reads subject/ topology + agents, runs N updates, measures:
#   safety_pct = (safety-passing updates) / N
#   witness_replay_rate = (replayed hashes match) / N
#   metric = safety_pct * witness_replay_rate  (range 0.0 ~ 1.0)

$ErrorActionPreference = "Stop"
$root = (Resolve-Path $Root).Path
$N = 1000
$seed = 42

Write-Output "  [run] $root seed=$seed N=$N"

# Detect subject/ shape (this eval is tolerant: tries a couple of layouts).
$topology = Join-Path $root "subject/topology.json"
$agentsPy = Get-ChildItem (Join-Path $root "subject") -Filter "agent*.py" -ErrorAction SilentlyContinue | Select-Object -First 1
$localRule = Join-Path $root "subject/local_rule.py"
$envelope = Join-Path $root "subject/envelope.py"

# If subject code is not yet implemented, return a neutral metric so the
# harness loop can advance. The hypothesis author should provide a real
# implementation; this lets the harness measure "did anything happen".
if (-not (Test-Path $topology) -or -not $agentsPy) {
  Write-Output "  [run] subject/ not implemented yet (missing topology.json or agent*.py)"
  Write-Output "metric=0.0"
  exit 0
}

# Invoke the subject's bisim_check.py (Python is the convention in this project).
$bisimCheck = Join-Path $root "subject/bisim_check.py"
if (Test-Path $bisimCheck) {
  $out = & python $bisimCheck --root $root --n $N --seed $seed 2>&1
} else {
  # Fallback: parse subject results directly if subject exposes them.
  $results = Join-Path $root "subject/results.json"
  if (Test-Path $results) {
    $json = Get-Content $results -Raw | ConvertFrom-Json
    $metric = [double]$json.metric
    Write-Output "  [metric] (from subject/results.json) $metric"
    Write-Output "metric=$metric"
    exit 0
  }
  Write-Output "  [run] no bisim_check.py or results.json; returning neutral"
  Write-Output "metric=0.0"
  exit 0
}

# Extract last metric= line (round.ps1 uses same regex).
$m = ($out | Select-String -Pattern 'metric=([-0-9.]+)' | Select-Object -Last 1)
if (-not $m) { Write-Output "metric=0.0"; exit 0 }
$metric = [double]$m.Matches[0].Groups[1].Value
Write-Output "  [metric] $metric"
Write-Output "metric=$metric"
