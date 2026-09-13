param([string]$Root=".")
# ?ㅽ뿕蹂??щ꼫. subject 瑜??됯??섍퀬 留덉?留?以꾩뿉 metric=<?レ옄> 瑜?異쒕젰?쒕떎.
$v = (Get-Content "$Root/subject/target.txt" -Raw).Trim().Length
Write-Output "metric=$v"
