param([string]$Root=".")

$v = (Get-Content "$Root/subject/target.txt" -Raw).Trim().Length
Write-Output "metric=$v"
