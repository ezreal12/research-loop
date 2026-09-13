Param()
# 같은 agent 의 같은 tick 에 두 개 proposal 발송 가능?
function Get-Sig {
    param($agentId, $etype, $color, $status, $tick)
    $s = "$agentId|$etype|$color|$status|$tick"
    $bytes = [Text.Encoding]::UTF8.GetBytes($s)
    $hash = [System.Security.Cryptography.SHA256]::Create().ComputeHash($bytes)
    return [BitConverter]::ToString($hash[0..3]).Replace('-','').ToLower()
}

# 시나리오 1: agent a0, tick=10, key=marker|red 두 번 (같은 status)
$s1 = Get-Sig 'a0' 'marker' 'red' 'ok' 10
$s2 = Get-Sig 'a0' 'marker' 'red' 'ok' 10
Write-Output ("same-input sig: " + $s1 + " vs " + $s2 + "  equal=" + ($s1 -eq $s2))
Write-Output "→ 같은 input 은 같은 sig (deterministic). 동일 proposal 재발송 검증 안 됨 (no nonce / seq)"

# 시나리오 2: agent a0 가 같은 tick 에 다른 status
$s3 = Get-Sig 'a0' 'marker' 'red' 'ok' 10
$s4 = Get-Sig 'a0' 'marker' 'red' 'alert' 10
Write-Output ("diff-status sig: " + $s3 + " vs " + $s4 + "  equal=" + ($s3 -eq $s4))
Write-Output "→ 다른 status 면 sig 다름. global invariant 가 잡을 수 있음."
Write-Output "BUT: 우리 sim 은 1 agent = 1 proposal per tick (line 86-100). 두 proposal 미지원."
Write-Output "→ multi-proposal per tick 환경에선 seq number 필요"
