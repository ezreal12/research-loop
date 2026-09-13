# subject/portability_audit.ps1 — P2-1.11 cross-platform PS Core audit.
#
# Parses subject/run.ps1, extracts every cmdlet invocation and System.* type
# reference, and checks each against a curated allow-list of cmdlets/types that
# are available in PowerShell Core 7+ on Linux and macOS (not just Windows PS 5.1).
#
# Exit code 0 if all references are cross-platform; non-zero (with diagnostic
# lines) otherwise. Designed to be invoked from subject/run.ps1 after the
# chain-head write.
#
# v0.2 fixes vs initial draft:
#   - Local function NAMES (defined inside run.ps1's `function Foo { ... }`) are
#     not external cmdlets — we strip them from the candidate set by detecting
#     `function Foo` lines and adding the name to a skip list.
#   - Cross-platform cmdlet `Out-Null` added to the allow-list.
#   - String-literal contents (e.g. the dev-fallback secret string) ignored by
#     matching odd-quote-count positions per line.
#   - Type regex now normalises trailing punctuation so `'System.'` -> `'System'`.

$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $PSCommandPath
$runPath   = Join-Path $scriptDir 'run.ps1'
if (-not (Test-Path $runPath)) {
    Write-Error "subject/run.ps1 not found at $runPath"
    exit 99
}
$content = Get-Content $runPath -Raw

# Cross-platform cmdlets (PS Core default modules).
$allowedCmdlets = @{
    'Get-Content'             = $true
    'Set-Content'             = $true
    'Out-File'                = $true
    'Out-Null'                = $true
    'New-Item'                = $true
    'Remove-Item'             = $true
    'Get-ChildItem'           = $true
    'Test-Path'               = $true
    'Join-Path'               = $true
    'Split-Path'              = $true
    'Resolve-Path'            = $true
    'Push-Location'           = $true
    'Pop-Location'            = $true
    'Get-Location'            = $true
    'Select-Object'           = $true
    'Where-Object'            = $true
    'ForEach-Object'          = $true
    'Sort-Object'             = $true
    'Group-Object'            = $true
    'Measure-Object'          = $true
    'Compare-Object'          = $true
    'Get-Random'              = $true
    'Write-Output'            = $true
    'Write-Warning'           = $true
    'Write-Error'             = $true
    'Format-List'             = $true
    'Format-Table'            = $true
    'ConvertTo-Json'          = $true
    'ConvertFrom-Json'        = $true
    'Select-String'           = $true
    'New-Object'              = $true
}

# Allowed cross-platform .NET types.
$allowedTypes = @{
    'System'                                  = $true
    'System.Random'                           = $true
    'System.Security.Cryptography'            = $true
    'System.Security.Cryptography.HMACSHA256' = $true
    'System.Security.Cryptography.SHA256'     = $true
    'System.Text'                             = $true
    'System.Text.Encoding'                    = $true
    'System.Text.UTF8Encoding'                = $true
    'System.BitConverter'                     = $true
    'System.IO'                               = $true
    'System.IO.File'                          = $true
    'System.IO.Path'                          = $true
    'System.Math'                             = $true
    'System.DateTime'                         = $true
    'System.Collections'                      = $true
    'System.Collections.Generic'              = $true
    'System.Collections.Generic.List'         = $true
}

# 1. Find local function definitions inside run.ps1 — these are NOT external
#    cmdlets, so we should not flag them.
$localFunctions = @{}
$fnRegex = [regex]"(?m)^\s*function\s+([A-Z][a-zA-Z]+(?:-[A-Z][a-zA-Z]+)*)\b.*$"
foreach ($m in $fnRegex.Matches($content)) {
    $localFunctions[$m.Groups[1].Value] = $true
}

# 2. Scan cmdlet-like tokens.
$tokenRegex = [regex]"(?m)\b([A-Z][a-zA-Z]+(?:-[A-Z][a-zA-Z]+)+)\b"
$candidates = $tokenRegex.Matches($content)

$flagged = @()
$seen    = @{}
foreach ($m in $candidates) {
    $name = $m.Groups[1].Value
    if ($seen[$name]) { continue }
    $seen[$name] = $true

    # Determine the line this match is on, and ignore it if:
    #  - inside a comment (line starts with optional whitespace + #), or
    #  - inside a single-quoted string literal (odd number of single quotes on the
    #    line up to the match position), or
    #  - a local function name (defined inside run.ps1).
    $lineStart = $content.Substring(0, $m.Index).LastIndexOf("`n")
    $relStart  = if ($lineStart -ge 0) { $lineStart + 1 } else { 0 }
    $lineEnd   = $content.IndexOf("`n", $m.Index)
    $lineEnd   = if ($lineEnd -ge 0) { $lineEnd } else { $content.Length }
    $line      = $content.Substring($relStart, $lineEnd - $relStart)

    if ($line -match '^\s*#') { continue }
    if ($localFunctions[$name]) { continue }

    # crude string-literal skip: count single quotes on the line up to match
    $upTo = $line.Substring(0, $line.IndexOf($name))
    $sq   = ([regex]::Matches($upTo, "'")).Count
    if (($sq % 2) -eq 1) { continue }

    $aliases = @{ 'ls' = 'Get-ChildItem'; 'rm' = 'Remove-Item'; 'cat' = 'Get-Content'; 'echo' = 'Write-Output' }
    if ($aliases[$name]) { $name = $aliases[$name] }

    if (-not $allowedCmdlets[$name] -and -not $localFunctions[$name]) {
        $flagged += $name
    }
}

# 3. Scan System.* type references. Normalise trailing punctuation (e.g. a regex
#    may capture `System.X.` due to a following method-call dot).
$typeRegex = [regex]"(?m)\b(System\.[A-Za-z][A-Za-z\.]*)\b"
$types = $typeRegex.Matches($content)
$flaggedTypes = @()
$seenT = @{}
foreach ($m in $types) {
    $raw  = $m.Groups[1].Value
    $name = $raw.TrimEnd('.')
    if ($seenT[$name]) { continue }
    $seenT[$name] = $true

    # same comment/string skip
    $lineStart = $content.Substring(0, $m.Index).LastIndexOf("`n")
    $relStart  = if ($lineStart -ge 0) { $lineStart + 1 } else { 0 }
    $lineEnd   = $content.IndexOf("`n", $m.Index)
    $lineEnd   = if ($lineEnd -ge 0) { $lineEnd } else { $content.Length }
    $line      = $content.Substring($relStart, $lineEnd - $relStart)
    if ($line -match '^\s*#') { continue }
    $upTo = $line.Substring(0, $line.IndexOf($raw))
    $sq   = ([regex]::Matches($upTo, "'")).Count
    if (($sq % 2) -eq 1) { continue }

    if (-not $allowedTypes[$name]) {
        $flaggedTypes += $name
    }
}

$flagged      = $flagged      | Sort-Object -Unique
$flaggedTypes = $flaggedTypes | Sort-Object -Unique

if (($flagged.Count -eq 0) -and ($flaggedTypes.Count -eq 0)) {
    Write-Output "portability=pass"
    Write-Output "  cmdlets-allowed=$($allowedCmdlets.Count) flagged=0"
    Write-Output "  types-allowed=$($allowedTypes.Count) flagged-types=0"
    exit 0
} else {
    Write-Output "portability=fail"
    foreach ($f in $flagged)      { Write-Output "  flagged-cmdlet: $f" }
    foreach ($t in $flaggedTypes) { Write-Output "  flagged-type:   $t" }
    exit 1
}
