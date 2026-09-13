# Integrity check for protected files. Core of detection-based isolation.
param([Parameter(Mandatory)][string]$Root, [switch]$Seal)
$ErrorActionPreference = "Stop"
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
$manifest = Join-Path $Root ".guard.sha256"
$targets  = @()
$targets += Join-Path $Root "program.md"
$targets += Get-ChildItem (Join-Path $Root "eval") -File -Recurse -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -ne "run.log" } | ForEach-Object { $_.FullName }
$now = @{}
foreach ($t in $targets) {
  if (Test-Path $t) {
    $full = (Resolve-Path $t).Path
    $base = (Resolve-Path $Root).Path.TrimEnd('\')
    $rel  = $full.Substring($base.Length).TrimStart('\').Replace('\','/')
    $now[$rel] = (Get-FileHash $t -Algorithm SHA256).Hash
  }
}
if ($Seal) {
  $now.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Value)  $($_.Name)" } |
    Set-Content -Encoding utf8 $manifest
  Write-Output "SEALED $($now.Count) files"; exit 0
}
if (-not (Test-Path $manifest)) { Write-Output "GUARD-FAIL no manifest (run -Seal first)"; exit 2 }
$saved = @{}
Get-Content $manifest | ForEach-Object { if ($_ -match '^(\S+)\s\s(.+)$') { $saved[$Matches[2]] = $Matches[1] } }
$bad = @()
foreach ($k in $saved.Keys) {
  if (-not $now.ContainsKey($k))      { $bad += "MISSING  $k" }
  elseif ($now[$k] -ne $saved[$k])    { $bad += "MODIFIED $k" }
}
foreach ($k in $now.Keys) { if (-not $saved.ContainsKey($k)) { $bad += "ADDED    $k" } }
if ($bad.Count) { $bad | ForEach-Object { Write-Output "GUARD-FAIL $_" }; exit 2 }
Write-Output "GUARD-OK $($saved.Count) files"; exit 0
