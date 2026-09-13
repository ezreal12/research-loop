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
$V = @{ EXP = $Exp }

if (-not (Test-Path $root)) { Say "INIT" $V; exit 0 }

$prog  = Get-Content (Join-Path $root "program.md") -Raw -EA SilentlyContinue
$evalp = Join-Path $root "eval/run.ps1"
$src   = Get-Content (Join-Path $root "sources.md") -Raw -EA SilentlyContinue
$hyp   = Get-Content (Join-Path $root "hypotheses.md") -Raw -EA SilentlyContinue

if (-not $prog -or $prog -match 'GOAL_PLACEHOLDER') { Say "ASK_GOAL" $V; exit 0 }
if ((Get-Content $evalp -Raw) -match '#\s*TEMPLATE')  { Say "DRAFT_EVAL" $V; exit 0 }

$g = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here "guard.ps1") -Root $root
if ($LASTEXITCODE -ne 0) { $V.DETAIL = ($g -join '; '); Say "RESEAL" $V; exit 0 }

if (-not $src -or ($src -notmatch '(?m)^##\s*S-')) { Say "SCOUT" $V; exit 0 }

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
