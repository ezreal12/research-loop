# Append-only writer. No BOM.
param([Parameter(Mandatory)][string]$Root,[Parameter(Mandatory)][string]$HypId,
      [double]$Metric,[string]$Status,[string]$Stamp = "")
$ErrorActionPreference = "Stop"
if (-not $Stamp) { $Stamp = (Get-Date).ToString("o") }
$vf = Join-Path (Split-Path -Parent $PSCommandPath) "VERSION"
$ver = if (Test-Path $vf) { ([string](Get-Content $vf -Raw)).Trim() } else { "unknown" }
$obj = [ordered]@{ ts=[string]$Stamp; hyp_id=[string]$HypId; metric=[double]$Metric
                   status=[string]$Status; harness=[string]$ver }
$line = ($obj | ConvertTo-Json -Compress) + "`n"
[IO.File]::AppendAllText((Join-Path $Root "log.jsonl"), $line, (New-Object Text.UTF8Encoding($false)))
