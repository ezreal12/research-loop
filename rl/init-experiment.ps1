# Scaffold an experiment directory. ASCII-only source; templates live in rl/templates/.
param([Parameter(Mandatory)][string]$Root, [string]$Subject = "subject/target.txt")
$ErrorActionPreference = "Stop"
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
$here = Split-Path -Parent $PSCommandPath
$U    = [Text.UTF8Encoding]::new($false)
function Put($dest, $tplName, $subs) {
  if (Test-Path $dest) { return }
  $t = [IO.File]::ReadAllText((Join-Path $here "templates/$tplName"), $U)
  foreach ($k in $subs.Keys) { $t = $t.Replace($k, $subs[$k]) }
  [IO.File]::WriteAllText($dest, $t, $U)
}
New-Item -ItemType Directory -Force -Path $Root,"$Root/eval","$Root/subject" | Out-Null
Put "$Root/program.md"    "program.md"     @{}
Put "$Root/hypotheses.md" "hypotheses.md"  @{ "SUBJECT_PLACEHOLDER" = $Subject }
Put "$Root/eval/run.ps1"  "run.ps1.tpl"    @{}
Put "$Root/autopilot.md"  "autopilot.md"   @{}
if (-not (Test-Path "$Root/sources.md"))  { [IO.File]::WriteAllText("$Root/sources.md","# Sources`n",$U) }
if (-not (Test-Path "$Root/results.tsv")) { [IO.File]::WriteAllText("$Root/results.tsv","hyp_id`tcommit`tmetric`tstatus`tnote`n",$U) }
if (-not (Test-Path "$Root/log.jsonl"))   { New-Item -ItemType File -Path "$Root/log.jsonl" | Out-Null }
if (-not (Test-Path "$Root/.autopilot.log")) { New-Item -ItemType File -Path "$Root/.autopilot.log" | Out-Null }
if (-not (Test-Path "$Root/subject/target.txt")) { [IO.File]::WriteAllText("$Root/subject/target.txt","aaaaaaaaaa`n",$U) }
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here "guard.ps1") -Root $Root -Seal
Write-Output "INIT-OK $Root"
