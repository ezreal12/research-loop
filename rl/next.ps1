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

# Logger helper. Writes one line to .autopilot.log if the file exists.
function Log($tag, $msg) {
  $logPath = Join-Path $root ".autopilot.log"
  if (Test-Path $logPath) {
    $stamp = (Get-Date).ToString("o")
    $safe = ($msg -replace "[`r`n]+", " ").Trim()
    [IO.File]::AppendAllText($logPath, "[$stamp] [$tag] $safe`n", (New-Object Text.UTF8Encoding($false)))
  }
}

function Say($key, $vars) {
  $pair = $M.$key
  $why = $pair[0]; $how = $pair[1]
  foreach ($k in $vars.Keys) { $why = $why.Replace("{$k}", $vars[$k]); $how = $how.Replace("{$k}", $vars[$k]) }
  Write-Output "ACTION=$key"; Write-Output "WHY=$why"; Write-Output "HOW=$how"
}
$V = @{ EXP = $Exp; ROOT = $root }

# Autopilot state
$autopilotOn  = Test-Path (Join-Path $root ".autopilot")
$autopilotMd  = Join-Path $root "autopilot.md"
$hasAutopilot = Test-Path $autopilotMd

Log "ENTRY" "next.ps1 invoked; autopilot=$autopilotOn"

if (-not (Test-Path $root)) { Say "INIT" $V; Log "ACTION" "INIT" ; exit 0 }

$prog  = Get-Content (Join-Path $root "program.md") -Raw -EA SilentlyContinue
$evalp = Join-Path $root "eval/run.ps1"
$src   = Get-Content (Join-Path $root "sources.md") -Raw -EA SilentlyContinue
$hyp   = Get-Content (Join-Path $root "hypotheses.md") -Raw -EA SilentlyContinue

# STOP CONDITION CHECK: time cap or metric convergence
# Time cap: if `.autopilot-deadline` file exists and now > deadline
$deadlinePath = Join-Path $root ".autopilot-deadline"
if (Test-Path $deadlinePath) {
  $deadline = [DateTime]::Parse((Get-Content $deadlinePath -Raw).Trim())
  if ((Get-Date) -gt $deadline) {
    Log "STOP" "time cap reached"
    Say "STOP_TIME_CAP" $V; exit 0
  }
}
# Metric convergence: if `.autopilot-converge` value N and best not improved for last N rounds
$convergePath = Join-Path $root ".autopilot-converge"
if (Test-Path $convergePath) {
  $N = [int](Get-Content $convergePath -Raw -EA SilentlyContinue)
  if ($N -gt 0) {
    $rowsC = @(Get-Content (Join-Path $root "results.tsv") -EA SilentlyContinue | Select-Object -Skip 1 | Where-Object { $_ -match '\S' })
    if ($rowsC.Count -ge $N) {
      $lastN = @($rowsC | Select-Object -Last $N)
      $improvedInWindow = $false
      $bestSoFar = $null
      $upToLastN = @($rowsC | Select-Object -Skip ($rowsC.Count - $N))
      foreach ($r in $upToLastN) {
        $c = $r -split "`t"; if ($c.Count -lt 4) { continue }
        if ($c[3] -ne "accepted") { continue }
        $v = [double]$c[2]
        if ($null -eq $bestSoFar) { $bestSoFar = $v }
        elseif ($v -gt $bestSoFar) { $bestSoFar = $v; $improvedInWindow = $true }
      }
      # Convergence means: the last N rows had NO metric improvement (best never moved forward).
      # Simpler implementation: if last N rows have no 'accepted' (all rejected), exit.
      $hasRecentAccepted = $false
      foreach ($r in $lastN) { $c = $r -split "`t"; if ($c.Count -ge 4 -and $c[3] -eq "accepted") { $hasRecentAccepted = $true; break } }
      if (-not $hasRecentAccepted -and $rowsC.Count -ge $N) {
        Log "STOP" "metric convergence: last $N rounds all rejected"
        Say "STOP_CONVERGED" $V; exit 0
      }
    }
  }
}

if (-not $prog -or $prog -match 'GOAL_PLACEHOLDER') {
  if ($autopilotOn -and $hasAutopilot) {
    Log "ACTION" "ASK_GOAL (autopilot on)"
    Say "ASK_GOAL_AUTOPILOT" $V
  } else {
    Say "ASK_GOAL" $V
  }
  exit 0
}
if ((Get-Content $evalp -Raw) -match '#\s*TEMPLATE')  {
  if ($autopilotOn -and $hasAutopilot) {
    Log "ACTION" "DRAFT_EVAL (autopilot on; auto-approving)"
    Say "DRAFT_EVAL_AUTOPILOT" $V
  } else {
    Say "DRAFT_EVAL" $V
  }
  exit 0
}

$g = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here "guard.ps1") -Root $root
if ($LASTEXITCODE -ne 0) {
  $V.DETAIL = ($g -join '; ')
  if ($autopilotOn) {
    Log "NOTIFY" "RESEAL: $V.DETAIL (autopilot will auto-reseal)"
  }
  Say "RESEAL" $V; exit 0
}

# Classify sources.md by header family.
$hasS        = $false
$hasInternal = $false
if ($src) {
  if ($src -match '(?m)^##\s*S-')       { $hasS        = $true }
  if ($src -match '(?m)^##\s*([DEA])-') { $hasInternal = $true }
}

if (-not $hasS -and -not $hasInternal) {
  $streakPath = Join-Path $root ".scout-streak"
  $streak = if (Test-Path $streakPath) { [int](Get-Content $streakPath -Raw -EA SilentlyContinue) } else { 0 }
  $streak = $streak + 1
  [IO.File]::WriteAllText($streakPath, "$streak", (New-Object Text.UTF8Encoding($false)))
  if ($streak -ge 3) {
    Remove-Item -LiteralPath $streakPath -Force -EA SilentlyContinue
    $V.N = "$streak"
    if ($autopilotOn) {
      Log "DECISION" "SCOUT_LIMIT hit streak=$streak; autopilot choosing 'internal'"
      Say "SCOUT_LIMIT_AUTOPILOT" $V
    } else {
      Say "SCOUT_LIMIT" $V
    }
    exit 0
  }
  Say "SCOUT" $V; exit 0
}

if ($hasS) {
  $streakPath = Join-Path $root ".scout-streak"
  if (Test-Path $streakPath) { Remove-Item -LiteralPath $streakPath -Force -EA SilentlyContinue }
}

$limitOpened = Test-Path (Join-Path $root ".scout-limit-opened")
if ($hasInternal -and -not $limitOpened) {
  if ($autopilotOn) {
    Log "DECISION" "SCOUT_LIMIT_INTERNAL; autopilot opening gate"
    Say "SCOUT_LIMIT_INTERNAL_AUTOPILOT" $V
  } else {
    Say "SCOUT_LIMIT_INTERNAL" $V
  }
  exit 0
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
if ($recent.Count -ge 4 -and -not ($recent | Where-Object { ($_ -split "`t")[3] -eq 'accepted' })) {
  if ($autopilotOn) {
    Log "NOTIFY" "ASK_DIRECTION (4 rejections); autopilot will choose"
    Say "ASK_DIRECTION_AUTOPILOT" $V
  } else {
    Say "ASK_DIRECTION" $V
  }
  exit 0
}

$stamp = Join-Path $root ".last-report"
$last  = if (Test-Path $stamp) { [int](Get-Content $stamp -Raw) } else { 0 }
if ($rows.Count -ge $last + 3) {
  Set-Content -Path $stamp -Value $rows.Count -Encoding ascii
  $V.N = "$($rows.Count)"; $V.LAST = "$last"
  if ($autopilotOn) {
    Log "NOTIFY" "REPORT at round=$($rows.Count); autopilot continuing"
    Say "REPORT_AUTOPILOT" $V
  } else {
    Say "REPORT" $V
  }
  exit 0
}

$V.N = "$($queued.Count)"; $V.HYP = $queued[0]
Say "RUN" $V
exit 0
