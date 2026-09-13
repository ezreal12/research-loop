Param()
# N=11 테스트: 6-key disjoint 가정 깨짐
function Get-AllowedKey {
    param($idx)
    $validEt    = @('marker','relay','base')
    $validColor = @('red','blue')
    $etype  = $validEt[[Math]::Floor($idx / 2)]
    $color  = if (($idx % 2) -eq 0) { 'red' } else { 'blue' }
    return @{ etype=$etype; color=$color }
}

# N=10
Write-Output "=== N=10 ==="
for ($i = 0; $i -lt 10; $i++) {
    $k = Get-AllowedKey -idx $i
    Write-Output ("a$i -> " + $k.etype + "|" + $k.color)
}

Write-Output ""
Write-Output "=== N=11 (a10 wraps to which key?) ==="
$k = Get-AllowedKey -idx 10
Write-Output ("a10 -> " + $k.etype + "|" + $k.color)
# idx 10: floor(10/2) = 5 → validEt[5] OUT OF BOUNDS (only 0,1,2)
Write-Output ("(BUG: idx/2 = 5 exceeds validEt bounds [0..2])")

Write-Output ""
Write-Output "=== N=12 ==="
for ($i = 10; $i -lt 12; $i++) {
    $k = Get-AllowedKey -idx $i
    Write-Output ("a$i -> " + $k.etype + "|" + $k.color)
}
