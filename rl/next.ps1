# Decide the single next action. ASCII-only source; Korean lives in rl/messages/<lang>.json.
# Messages are read with an explicit UTF8 decoder, so this file needs no BOM.
param([Parameter(Mandatory)][string]$Exp, [string]$Lang = "ko")
$ErrorActionPreference = "Stop"
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
$here = Split-Path -Parent $PSCommandPath
$root = Join-Path (Split-Path -Parent $here) $Exp

$msgPath = Join-Path $here "messages/$Lang.json"
if (-not (Test-Path $msgPath)) { $msgPath = Join-Path $here "messages/ko.json" }
$M = [IO.File]::ReadAllText($msgPath, [Text.UTF8Encoding]::new($false)) | ConvertFrom-Json

function Say($key, $vars) {
  $pair = $M.$key
  $why = $pair[0]; $how = $pair[1]
  foreach ($k in $vars.Keys) { $why = $why.Replace("{$k}", $vars[$k]); $how = $how.Replace("{$k}", $vars[$k]) }
  Write-Output "ACTION=$key"; Write-Output "WHY=$why"; Write-Output "HOW=$how"
}
$V = @{ EXP = $Exp; ROOT = $root }

if (-not (Test-Path $root)) { Say "INIT" $V; exit 0 }

$prog  = Get-Content (Join-Path $root "program.md") -Raw -EA SilentlyContinue
$evalp = Join-Path $root "eval/run.ps1"
$src   = Get-Content (Join-Path $root "sources.md") -Raw -EA SilentlyContinue
$hyp   = Get-Content (Join-Path $root "hypotheses.md") -Raw -EA SilentlyContinue

if (-not $prog -or $prog -match 'GOAL_PLACEHOLDER') { Say "ASK_GOAL" $V; exit 0 }
if ((Get-Content $evalp -Raw) -match '#\s*TEMPLATE')  { Say "DRAFT_EVAL" $V; exit 0 }

$g = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here "guard.ps1") -Root $root
if ($LASTEXITCODE -ne 0) { $V.DETAIL = ($g -join '; '); Say "RESEAL" $V; exit 0 }

# 5) Classify sources.md by header family.
#    S-  = external web evidence (rl-scout only)
#    D-/E-/A- = internal evidence (D: document copy, E: prior experiment, A: explicit assumption)
#    Empty   = no evidence at all
$hasS        = $false
$hasInternal = $false
if ($src) {
  if ($src -match '(?m)^##\s*S-')       { $hasS        = $true }
  if ($src -match '(?m)^##\s*([DEA])-') { $hasInternal = $true }
}

if (-not $hasS -and -not $hasInternal) {
  # Nothing at all -> SCOUT. After 3 consecutive misses, escalate to SCOUT_LIMIT.
  $streakPath = Join-Path $root ".scout-streak"
  $streak = if (Test-Path $streakPath) { [int](Get-Content $streakPath -Raw -EA SilentlyContinue) } else { 0 }
  $streak = $streak + 1
  [IO.File]::WriteAllText($streakPath, "$streak", (New-Object Text.UTF8Encoding($false)))
  if ($streak -ge 3) {
    Remove-Item -LiteralPath $streakPath -Force -EA SilentlyContinue
    $V.N = "$streak"; Say "SCOUT_LIMIT" $V; exit 0
  }
  Say "SCOUT" $V; exit 0
}

# Any S- present resets the empty-hand streak counter (success on scout side).
if ($hasS) {
  $streakPath = Join-Path $root ".scout-streak"
  if (Test-Path $streakPath) { Remove-Item -LiteralPath $streakPath -Force -EA SilentlyContinue }
}

# 5.5) Internal-evidence gate: if sources.md has D-/E-/A- headers (internal evidence)
#      AND the SCOUT_LIMIT gate has been opened (`.scout-limit-opened` flag exists),
#      allow hypothesis creation from internal evidence alone (HYPOTHESIZE_INTERNAL).
#      If internal evidence exists but the gate has NOT been opened, remind the user
#      to set the gate (SCOUT_LIMIT_INTERNAL).
$limitOpened = Test-Path (Join-Path $root ".scout-limit-opened")
if ($hasInternal -and -not $limitOpened) {
  Say "SCOUT_LIMIT_INTERNAL" $V; exit 0
}
if ($hasInternal -and $limitOpened) {
  Say "HYPOTHESIZE_INTERNAL" $V; exit 0
}

$queued = @()
if ($hyp) {
  $cur = $null
  foreach ($l in ($hyp -split "`n")) {
    if ($l -match '^##\s*(H-\S+)') { $cur = $Matches[1] }
    elseif ($cur -and $l -match ':\s*queued') { $queued += $cur; $cur = $null }
  }
}
if ($queued.Count -eq 0) { Say "HYPOTHESIZE" $V; exit 0 }

$rows = @(Get-Content (Join-Path $root "results.tsv") -EA SilentlyContinue | Select-Object -Skip 1 | Where-Object { $_ -match '\S' })

$recent = @($rows | Select-Object -Last 4)
if ($recent.Count -ge 4 -and -not ($recent | Where-Object { ($_ -split "`t")[3] -eq 'accepted' })) { Say "ASK_DIRECTION" $V; exit 0 }

$stamp = Join-Path $root ".last-report"
$last  = if (Test-Path $stamp) { [int](Get-Content $stamp -Raw) } else { 0 }
if ($rows.Count -ge $last + 3) {
  Set-Content -Path $stamp -Value $rows.Count -Encoding ascii
  $V.N = "$($rows.Count)"; $V.LAST = "$last"; Say "REPORT" $V; exit 0
}

$V.N = "$($queued.Count)"; $V.HYP = $queued[0]
Say "RUN" $V
exit 0
