Param()
# Birthday attack probe on our 32-bit truncated SHA-256 sig.
# Goal: find how many proposals needed before collision is likely.
$ErrorActionPreference = "Continue"

function Get-Sig {
    param($agentId, $etype, $color, $status, $tick)
    $s = "$agentId|$etype|$color|$status|$tick"
    $bytes = [Text.Encoding]::UTF8.GetBytes($s)
    $hash = [System.Security.Cryptography.SHA256]::Create().ComputeHash($bytes)
    return [BitConverter]::ToString($hash[0..3]).Replace('-','').ToLower()
}

$seen = @{}
$collisions = 0
$N = 100000
Write-Output ("Testing up to N=" + $N + " random sigs for collision...")
for ($i = 0; $i -lt $N; $i++) {
    $agent = "a$($i % 50)"            # 50 agents
    $etype = @('marker','relay','base')[$i % 3]
    $color = @('red','blue')[$i % 2]
    $status = @('ok','alert')[$i % 2]
    $tick = [int]($i / 50)             # 0..1999
    $sig = Get-Sig $agent $etype $color $status $tick
    if ($seen.ContainsKey($sig)) {
        Write-Output ("COLLISION at i=$i : existing=" + $seen[$sig] + " new=$agent|$etype|$color|$status|$tick")
        $collisions++
        if ($collisions -ge 3) { break }
    } else {
        $seen[$sig] = "$agent|$etype|$color|$status|$tick"
    }
}
Write-Output ("collisions found in " + $i + " trials: $collisions")
Write-Output ("=== Birthday bound theoretical: 2^16 = 65536 for 32-bit => >50% prob of collision ===")
Write-Output ("=== 우린 16-bit (65K) 가 아니라 32-bit (4G) sig 인데, agent/etype/color/status/tick 가 canonical 이면 unique ===")
Write-Output ("=== BUT 같은 (agent,etype,color,status,tick) replay 시 동일 sig → replay false negative ===")
