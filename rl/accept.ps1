# The judge. This script, not the agent, decides accept/reject.
param(
  [Parameter(Mandatory)][string]$Root,
  [Parameter(Mandatory)][double]$Metric,
  [Parameter(Mandatory)][string]$HypId,
  [string]$Direction = "lower",   # lower | higher
  [double]$Tolerance = 0.0        # metric within ±Tolerance of best still counts as improved
)
$ErrorActionPreference = "Stop"
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
$here = Split-Path -Parent $PSCommandPath

# Helper: append a line to .autopilot.log if it exists (real-time record for humans).
function LogA($tag, $msg) {
  $logPath = Join-Path $Root ".autopilot.log"
  if (Test-Path $logPath) {
    $stamp = (Get-Date).ToString("o")
    $safe = ($msg -replace "[`r`n]+", " ").Trim()
    [IO.File]::AppendAllText($logPath, "[$stamp] [$tag] $safe`n", (New-Object Text.UTF8Encoding($false)))
  }
}

# 1) Integrity first. A tampered scorer voids the round.
$g = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here "guard.ps1") -Root $Root
if ($LASTEXITCODE -ne 0) {
  $g | ForEach-Object { Write-Output $_ }
  LogA "TAMPERED" "guard failed for $HypId"
  Write-Output "VERDICT=TAMPERED"; exit 2
}

# 1.5) One round per hypothesis; reject duplicates.
$tsvPath = Join-Path $Root "results.tsv"
if (Test-Path $tsvPath) {
  foreach ($r in (Get-Content $tsvPath | Select-Object -Skip 1)) {
    $c = $r -split "`t"
    if ($c.Count -ge 4 -and $c[0] -eq $HypId) {
      LogA "DUPLICATE" "$HypId already recorded as $($c[3])"
      Write-Output "VERDICT=DUPLICATE hyp=$HypId already recorded as $($c[3])"; exit 3
    }
  }
}

# 2) Compare against the best accepted metric so far.
#    Tolerance allows metric == best (or within ±Tolerance) to count as
#    ACCEPTED for higher direction. Without this, a new round that exactly
#    matches the best gets marked REJECTED, which obscures real progress.
$tsv = Join-Path $Root "results.tsv"
if (-not (Test-Path $tsv)) { [IO.File]::WriteAllText($tsv, "hyp_id`tcommit`tmetric`tstatus`tnote`n", (New-Object Text.UTF8Encoding($false))) }
$rows = Get-Content $tsv | Select-Object -Skip 1 | Where-Object { $_ -match '\S' }
$best = $null
foreach ($r in $rows) {
  $c = $r -split "`t"; if ($c.Count -lt 4) { continue }
  if ($c[3] -ne "accepted") { continue }
  $v = [double]$c[2]
  if ($null -eq $best) { $best = $v }
  elseif ($Direction -eq "lower" -and $v -lt $best) { $best = $v }
  elseif ($Direction -eq "higher" -and $v -gt $best) { $best = $v }
}
# Strict: $Metric -gt $best. With tolerance: $Metric -ge ($best - $Tolerance).
$improved = if ($null -eq $best) { $true }
            elseif ($Direction -eq "lower") { $Metric -lt ($best + $Tolerance) }
            else { $Metric -gt ($best - $Tolerance) }

# 3) Reset first (order matters), then write the ledger, then commit.
Push-Location $Root
$prevEAP = $ErrorActionPreference; $ErrorActionPreference = "Continue"
try {
  if (-not $improved) { & git reset -q --hard HEAD | Out-Null }
} finally { $ErrorActionPreference = $prevEAP; Pop-Location }

$status = if ($improved) { "accepted" } else { "rejected" }
$note   = if ($null -eq $best) { "first" } else { "best=$best" }
[IO.File]::AppendAllText($tsv, "$HypId`t(pending)`t$Metric`t$status`t$note`n", (New-Object Text.UTF8Encoding($false)))
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here "log-append.ps1") -Root $Root -HypId $HypId -Metric $Metric -Status $status | Out-Null

Push-Location $Root
$prevEAP = $ErrorActionPreference; $ErrorActionPreference = "Continue"
try {
  & git add -A | Out-Null
  & git commit -q --allow-empty -m "$status $HypId metric=$Metric" | Out-Null
  $commit = (& git rev-parse --short HEAD)
} finally { $ErrorActionPreference = $prevEAP; Pop-Location }

# Fill in the commit hash on the line just appended (only the last line is rewritten)
$all = @(Get-Content $tsv)
$all[$all.Count-1] = $all[$all.Count-1] -replace '\(pending\)', $commit
[IO.File]::WriteAllText($tsv, (($all -join "`n") + "`n"), (New-Object Text.UTF8Encoding($false)))

LogA "VERDICT" "$status $HypId metric=$Metric best=$best commit=$commit tol=$Tolerance"
Write-Output "VERDICT=$($status.ToUpper()) metric=$Metric best=$best commit=$commit"
if ($status -eq "accepted") { exit 0 } else { exit 1 }
