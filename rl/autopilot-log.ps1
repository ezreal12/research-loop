# Append-only writer for autopilot decisions/thoughts/actions.
# Used by next.ps1 (and other scripts) to record everything in real-time.
# Humans can `tail -f` (or `Get-Content -Wait`) the log to monitor autopilot.
param(
  [Parameter(Mandatory)][string]$Root,
  [Parameter(Mandatory)][string]$Tag,         # THINK | ACTION | NOTIFY | DECISION | STOP
  [Parameter(Mandatory)][string]$Message,
  [string]$Stamp = ""
)
$ErrorActionPreference = "Stop"
if (-not $Stamp) { $Stamp = (Get-Date).ToString("o") }
$logPath = Join-Path $Root ".autopilot.log"
# Sanitize: remove any newlines from the message so each entry stays one line.
$safeMsg = ($Message -replace "[`r`n]+", " ").Trim()
$line = "[$Stamp] [$Tag] $safeMsg"
[IO.File]::AppendAllText($logPath, ($line + "`n"), (New-Object Text.UTF8Encoding($false)))
