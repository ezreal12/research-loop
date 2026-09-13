Param()
# sig collision probe
$s = "a0|marker|red|ok|10"
$bytes = [Text.Encoding]::UTF8.GetBytes($s)
$hash = [System.Security.Cryptography.SHA256]::Create().ComputeHash($bytes)
Write-Output ("hash length: " + $hash.Length)
Write-Output ("first 4 bytes hex:")
for ($i = 0; $i -lt 4; $i++) { Write-Output ("  [" + $i + "]=0x" + ('{0:X2}' -f $hash[$i])) }

$sig = [BitConverter]::ToString($hash[0..3]).Replace('-','').ToLower()
Write-Output ("sig = " + $sig)
Write-Output ("sig length: " + $sig.Length)

# Compare with replay
$s2 = $s
$bytes2 = [Text.Encoding]::UTF8.GetBytes($s2)
$hash2 = [System.Security.Cryptography.SHA256]::Create().ComputeHash($bytes2)
$sig2 = [BitConverter]::ToString($hash2[0..3]).Replace('-','').ToLower()
Write-Output ("replay sig = " + $sig2)
Write-Output ("sig equal: " + ($sig -eq $sig2))
