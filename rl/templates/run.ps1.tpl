param([string]$Root=".")
# TEMPLATE  <- remove this line once this is a real scorer
$v = (Get-Content "$Root/subject/target.txt" -Raw).Trim().Length
Write-Output "metric=$v"
