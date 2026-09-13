Param([string]$Root=".")
# Adversarial probe 1: key = "etype|color" 만 사용하므로 status 다른 proposal 들이 collision 으로 안 잡힘.

$ErrorActionPreference = "Stop"

# 두 proposal: 같은 (etype, color), 다른 status
$p1 = @{ etype='marker'; color='red'; status='ok'; agent='a0'; tick=10 }
$p2 = @{ etype='marker'; color='red'; status='alert'; agent='a1'; tick=10 }

# 우리 verifier 가 보는 key
$key1 = $p1.etype + '|' + $p1.color
$key2 = $p2.etype + '|' + $p2.color
Write-Output ("p1 key='" + $key1 + "'")
Write-Output ("p2 key='" + $key2 + "'")
Write-Output ("keys equal: " + ($key1 -eq $key2))

# 우리는 globalKeys[key] = sig 인데, sig 가 (agent|tick|status) 포함하니 sig 은 다름
# 따라서 key collision 으로 잡힘. good.
# BUT: 같은 sig 가 나올 수 있는가? sig = SHA256(agent|etype|color|status|tick)
function Get-Sig {
    param($p)
    $s = "$($p.agent)|$($p.etype)|$($p.color)|$($p.status)|$($p.tick)"
    $bytes = [Text.Encoding]::UTF8.GetBytes($s)
    $hash = [System.Security.Cryptography.SHA256]::Create().ComputeHash($bytes)
    return [BitConverter]::ToString($hash[0..3]).Replace('-','').ToLower()
}
$sig1 = Get-Sig $p1
$sig2 = Get-Sig $p2
Write-Output ("p1 sig='" + $sig1 + "'")
Write-Output ("p2 sig='" + $sig2 + "'")
Write-Output ("sigs equal: " + ($sig1 -eq $sig2))

# 결론: status 가 다르면 sig 도 다름 → global invariant 가 잡음. ✓
# BUT: 만약 같은 agent 가 같은 tick 에 같은 (etype, color) emit → sig 다름 (status 다르면)
# → 'same tick, same agent' 도 status 가 다르면 잡힘. 

# 진짜 false-negative 는: 동일한 (agent, etype, color, status, tick) → sig 동일.
# 발생 조건: 한 agent 가 같은 proposal 을 두 번 보내거나, replay.
Write-Output ""
Write-Output "=== True false-negative: replay ==="
$p_replay1 = $p1
$p_replay2 = $p1   # 같은 (agent, etype, color, status, tick) 두 번
$s1 = Get-Sig $p_replay1
$s2 = Get-Sig $p_replay2
Write-Output ("replay sig1='" + $s1 + "'  sig2='" + $s2 + "'  equal=" + ($s1 -eq $s2))
Write-Output "→ replay attack 이 검출 안 됨 (sig 동일 = 글로벌 invariant 가 통과로 보임)"
