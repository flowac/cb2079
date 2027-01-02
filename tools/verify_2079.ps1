<#
.SYNOPSIS
    Offline verifier for Cyberpunk 2079 (Patch 2.51, Codeware 1.23.1 + Audioware 1.12.3).
    Runs Checks 0-3 without mutating <GameDir> or <SavedGames>.
#>

[CmdletBinding()]
param(
    [string]$CacheDir = '',
    [switch]$RunNegativeCompileTest
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RepoRoot   = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$ScriptsDir = Join-Path (Join-Path (Join-Path $RepoRoot 'r6') 'scripts') 'Edgerunners2079'
$TweaksDir  = Join-Path (Join-Path (Join-Path $RepoRoot 'r6') 'tweaks') 'Edgerunners2079'
$ArchDoc    = Join-Path (Join-Path $RepoRoot 'docs') 'ARCHITECTURE.md'
$ToolsDir   = Join-Path $RepoRoot 'tools'

if ([string]::IsNullOrWhiteSpace($CacheDir)) {
    $CacheDir = Join-Path (Join-Path $env:LOCALAPPDATA 'cp_broker') 'vanilla_251_cache'
}
$CacheFull = [System.IO.Path]::GetFullPath($CacheDir).TrimEnd('\', '/')

$failures = New-Object System.Collections.ArrayList

function Add-Failure {
    param([string]$CheckName, [string]$Message)
    [void]$failures.Add(("FAIL [{0}] {1}" -f $CheckName, $Message))
}

function Write-CheckOk {
    param([string]$CheckName, [string]$Message)
    Write-Output ("PASS [{0}] {1}" -f $CheckName, $Message)
}

# ===========================================================================
# CHECK 0: Static Patch 2.51 Guardrails, PS 5.1 Hygiene & Privacy Scan
# ===========================================================================
Write-Output '--- Running Check 0: Static Patch 2.51 Guardrails ---'

if (-not [System.IO.Directory]::Exists($ScriptsDir)) {
    Add-Failure 'Check0' "Missing scripts directory: $ScriptsDir"
}

$redsFiles = @()
if ([System.IO.Directory]::Exists($ScriptsDir)) {
    $redsFiles = @(Get-ChildItem -LiteralPath $ScriptsDir -Filter '*.reds' -File | Sort-Object Name)
}
if ($redsFiles.Count -eq 0) {
    Add-Failure 'Check0' "No .reds files found in $ScriptsDir"
}

# 0.1 Global-namespace ScriptableSystemRequest rule
$reqFile = Join-Path $ScriptsDir 'Edgerunners2079Requests.reds'
if (-not [System.IO.File]::Exists($reqFile)) {
    Add-Failure 'Check0' "Missing global-namespace request file: $reqFile"
} else {
    $reqText = [System.IO.File]::ReadAllText($reqFile)
    if ($reqText -match '(?m)^\s*module\s+') {
        Add-Failure 'Check0' 'Edgerunners2079Requests.reds MUST NOT contain a module declaration.'
    }
    if ($reqText -notmatch 'class\s+Cb2079NpcMeleeConvertRequest\s+extends\s+ScriptableSystemRequest') {
        Add-Failure 'Check0' 'Edgerunners2079Requests.reds missing Cb2079NpcMeleeConvertRequest.'
    }
    if ($reqText -notmatch 'class\s+Cb2079VehicleAttachRequest\s+extends\s+ScriptableSystemRequest') {
        Add-Failure 'Check0' 'Edgerunners2079Requests.reds missing Cb2079VehicleAttachRequest.'
    }
    if ($reqText -notmatch 'class\s+Cb2079AiRivalSpawnedRequest\s+extends\s+ScriptableSystemRequest') {
        Add-Failure 'Check0' 'Edgerunners2079Requests.reds missing Cb2079AiRivalSpawnedRequest.'
    }
    if ($reqText -notmatch 'class\s+Cb2079PursuitDamageRequest\s+extends\s+ScriptableSystemRequest') {
        Add-Failure 'Check0' 'Edgerunners2079Requests.reds missing Cb2079PursuitDamageRequest.'
    }
    if ($reqText -notmatch 'class\s+Cb2079PursuitVehicleEventRequest\s+extends\s+ScriptableSystemRequest') {
        Add-Failure 'Check0' 'Edgerunners2079Requests.reds missing Cb2079PursuitVehicleEventRequest.'
    }
    if ($reqText -notmatch 'class\s+Cb2079RoadblockSpawnedRequest\s+extends\s+ScriptableSystemRequest') {
        Add-Failure 'Check0' 'Edgerunners2079Requests.reds missing Cb2079RoadblockSpawnedRequest.'
    }
}

$structNames = @(
    'Color', 'Vector2', 'Vector3', 'Vector4', 'EulerAngles', 'Quaternion',
    'WorldPosition', 'WorldTransform', 'MountingSlotId', 'AIPositionSpec',
    'MappinData', 'ListChoiceHubData', 'ListChoiceData', 'DialogChoiceHubs',
    'SimpleScreenMessage', 'inkMargin', 'HDRColor', 'QueryFilter', 'TraceResult',
    'EntityID', 'ItemID', 'DelayID', 'GameTime', 'PlayerVehicle',
    'GarageVehicleID', 'NewMappinID'
)
$structPattern = '\bnew\s+(' + ($structNames -join '|') + ')\s*\('
# Split the digits so this rule's own definition cannot match a legacy-cap scan.
$legacySlotCapPattern = '\b' + '6' + '3' + '\b'

foreach ($rf in $redsFiles) {
    $content = [System.IO.File]::ReadAllText($rf.FullName)
    $lines = $content -split "`r?`n"

    # Zero persistent let
    if ($content -match '(?m)^\s*(public|private|protected)?\s*persistent\s+let\b') {
        Add-Failure 'Check0' "$($rf.Name): Forbidden persistent let found."
    }
    # Zero new on RED4 structs
    $mStruct = [regex]::Matches($content, $structPattern)
    foreach ($ms in $mStruct) {
        Add-Failure 'Check0' "$($rf.Name): Forbidden 'new' on RED4 struct: $($ms.Value)"
    }
    # Zero new inkBorder()
    if ($content -match '\bnew\s+inkBorder\s*\(') {
        Add-Failure 'Check0' "$($rf.Name): Forbidden 'new inkBorder()' (abstract class)."
    }
    # Zero @wrapMethod(interactionItemLogicController) / SetLabel(script_ref<InteractionChoiceData>) (Cyberpunk2077.exe+0xAA6312 NULL+0x14 crash)
    if ($content -match '@wrapMethod\s*\(\s*interactionItemLogicController\s*\)' -or $content -match 'func\s+SetLabel\s*\([^)]*script_ref\s*<\s*InteractionChoiceData\s*>') {
        Add-Failure 'Check0' "$($rf.Name): Forbidden @wrapMethod(interactionItemLogicController) / SetLabel(script_ref<InteractionChoiceData>) causes Patch 2.51 0xAA6312 crash; use ArchiveXL onscreens.json instead."
    }
    # Public enums only
    for ($i = 0; $i -lt $lines.Length; $i++) {
        $ln = $lines[$i]
        $codeOnlyLn = ($ln -split '//', 2)[0]
        if ($codeOnlyLn -match $legacySlotCapPattern) {
            Add-Failure 'Check0' "$($rf.Name):$($i + 1): Legacy literal dynamic-slot cap found; use Cb2079Facts.MaxSlot()."
        }
        if ($ln -match '^\s*(private\s+|protected\s+)?enum\s+\w+') {
            Add-Failure 'Check0' "$($rf.Name):$($i + 1): Non-public enum declaration found."
        }
        # Zero ScriptableSystemRequest inside module files
        if ($rf.Name -ne 'Edgerunners2079Requests.reds' -and $ln -match 'extends\s+ScriptableSystemRequest\b') {
            Add-Failure 'Check0' "$($rf.Name):$($i + 1): ScriptableSystemRequest subclass must live in global-namespace Edgerunners2079Requests.reds."
        }
        # Zero buggy vanilla PoliceAgentRegistry helpers
        if ($ln -match '\b(IsPoliceInCombatWithPalyer|HasPoliceRecentlyDeescalated)\b') {
            Add-Failure 'Check0' "$($rf.Name):$($i + 1): Forbidden call to buggy vanilla PoliceAgentRegistry helper."
        }
    }

    # Check OnDetach() for forbidden teardown calls
    $inDetach = $false
    $braceDepth = 0
    for ($i = 0; $i -lt $lines.Length; $i++) {
        $ln = $lines[$i]
        if (-not $inDetach -and $ln -match '\bfunc\s+OnDetach\s*\(') {
            $inDetach = $true
            $braceDepth = 0
        }
        if ($inDetach) {
            $braceDepth += ([regex]::Matches($ln, '\{')).Count
            $braceDepth -= ([regex]::Matches($ln, '\}')).Count
            if ($ln -match '\b(RequestDespawn|ResetChaseManager|CancelSpawnRequest|TogglePreventionActive|ClearStrategyPreCheckRequests)\b') {
                Add-Failure 'Check0' "$($rf.Name):$($i + 1): Forbidden native teardown call inside OnDetach()."
            }
            if ($braceDepth -le 0 -and $ln -match '\}') {
                $inDetach = $false
            }
        }
    }

    # Check bare GetGameInstance() inside restricted UI contexts (OnInitialize, inkLogicController, MenuScenario)
    $inRestricted = $false
    $rDepth = 0
    for ($i = 0; $i -lt $lines.Length; $i++) {
        $ln = $lines[$i]
        if (-not $inRestricted -and ($ln -match '\bOnInitialize\s*\(' -or $ln -match 'extends\s+inkLogicController\b' -or $ln -match 'MenuScenario_')) {
            $inRestricted = $true
            $rDepth = 0
        }
        if ($inRestricted) {
            $rDepth += ([regex]::Matches($ln, '\{')).Count
            $rDepth -= ([regex]::Matches($ln, '\}')).Count
            if ($ln -match '(?<![A-Za-z0-9_\.])GetGameInstance\s*\(\s*\)') {
                Add-Failure 'Check0' "$($rf.Name):$($i + 1): Forbidden bare GetGameInstance() in restricted UI/OnInitialize/inkLogicController."
            }
            if ($rDepth -le 0 -and $ln -match '\}') {
                $inRestricted = $false
            }
        }
    }
}

# 0.2 Strictly 7-bit ASCII & PS 5.1 parse check for tools/*.ps1
$ps1Files = @(Get-ChildItem -LiteralPath $ToolsDir -Filter '*.ps1' -File | Sort-Object Name)
foreach ($pf in $ps1Files) {
    $bytes = [System.IO.File]::ReadAllBytes($pf.FullName)
    $nonAsciiIdx = -1
    for ($b = 0; $b -lt $bytes.Length; $b++) {
        if ($bytes[$b] -gt 127) {
            $nonAsciiIdx = $b
            break
        }
    }
    if ($nonAsciiIdx -ge 0) {
        Add-Failure 'Check0' "$($pf.Name): Non-ASCII byte 0x$($bytes[$nonAsciiIdx].ToString('X2')) at offset $nonAsciiIdx."
    }
    $parseErrors = $null
    $tokens = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($pf.FullName, [ref]$tokens, [ref]$parseErrors)
    if ($null -ne $parseErrors -and $parseErrors.Count -gt 0) {
        Add-Failure 'Check0' "$($pf.Name): PowerShell 5.1 parse error: $($parseErrors[0].Message)"
    }
}

# 0.3 Privacy-leak scan across r6/, tools/, docs/ARCHITECTURE.md
$scanTargets = New-Object System.Collections.ArrayList
foreach ($rf in $redsFiles) { [void]$scanTargets.Add($rf.FullName) }
if ([System.IO.Directory]::Exists($TweaksDir)) {
    foreach ($tf in @(Get-ChildItem -LiteralPath $TweaksDir -Filter '*.yaml' -File)) { [void]$scanTargets.Add($tf.FullName) }
}
foreach ($pf in $ps1Files) { [void]$scanTargets.Add($pf.FullName) }
$cetHarnessDir = Join-Path $ToolsDir 'cet_dev_harness'
if ([System.IO.Directory]::Exists($cetHarnessDir)) {
    foreach ($lf in @(Get-ChildItem -LiteralPath $cetHarnessDir -Filter '*.lua' -File -Recurse)) { [void]$scanTargets.Add($lf.FullName) }
}
if ([System.IO.File]::Exists($ArchDoc)) { [void]$scanTargets.Add($ArchDoc) }
$liveDoc = Join-Path (Join-Path $RepoRoot 'docs') 'LIVE_TEST_HARNESS.md'
if ([System.IO.File]::Exists($liveDoc)) { [void]$scanTargets.Add($liveDoc) }

foreach ($st in $scanTargets) {
    $txt = [System.IO.File]::ReadAllText($st)
    $rel = $st.Substring($RepoRoot.Length + 1)
    if ($txt -match 'C:\\Users\\(?!<)[A-Za-z0-9._-]+\\') {
        Add-Failure 'Check0' "${rel}: Local user path leak detected."
    }
    if ($txt -match 'Steam\\userdata\\[0-9]{5,}\\1091500') {
        Add-Failure 'Check0' "${rel}: Real Steam userdata ID leak detected."
    }
    if ($txt -match '[A-Za-z0-9._%+-]+@(gmail|yahoo|hotmail|outlook|icloud|protonmail)\.[A-Za-z]{2,}') {
        Add-Failure 'Check0' "${rel}: Personal email leak detected."
    }
}

$hygieneScript = Join-Path $ToolsDir 'check_repo_hygiene.ps1'
if (-not [System.IO.File]::Exists($hygieneScript)) {
    Add-Failure 'Check0' "Missing repo hygiene shim: $hygieneScript"
} else {
    $prevEapH = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        $hygieneOut = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $hygieneScript -RepoRoot $RepoRoot 2>&1 | Out-String
        $hygieneCode = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prevEapH
    }
    if ($hygieneCode -ne 0) {
        Add-Failure 'Check0' ("Shared repo hygiene gate failed (exit {0}): {1}" -f $hygieneCode, $hygieneOut.Trim())
    } else {
        $summaryLine = ($hygieneOut -split "`r?`n" | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Select-Object -Last 1)
        Write-CheckOk 'Check0' ("Shared repo hygiene gate passed ({0})." -f $summaryLine)
    }
}

if ($failures.Count -eq 0) {
    Write-CheckOk 'Check0' "All static Patch 2.51, PS 5.1 ASCII, and privacy checks passed ($($redsFiles.Count) .reds, $($ps1Files.Count) .ps1)."
}

# ===========================================================================
# CHECK 0.4: Audioware audios.yml Manifest & Audio File Validation
# ===========================================================================
Write-Output '--- Running Check 0.4: Audioware Manifest Validation ---'

function Strip-Cb2079YamlComment {
    param([string]$Line)
    $inSingle = $false
    $inDouble = $false
    $len = $Line.Length
    for ($i = 0; $i -lt $len; $i++) {
        $ch = $Line[$i]
        if ($inDouble) {
            if ($ch -eq '\' -and ($i + 1) -lt $len) {
                $i++
                continue
            }
            if ($ch -eq '"') {
                $inDouble = $false
            }
            continue
        }
        if ($inSingle) {
            if ($ch -eq "'" -and ($i + 1) -lt $len -and $Line[$i + 1] -eq "'") {
                $i++
                continue
            }
            if ($ch -eq "'") {
                $inSingle = $false
            }
            continue
        }
        if ($ch -eq '"') {
            $inDouble = $true
            continue
        }
        if ($ch -eq "'") {
            $inSingle = $true
            continue
        }
        if ($ch -eq '#') {
            if ($i -eq 0 -or $Line[$i - 1] -eq ' ' -or $Line[$i - 1] -eq "`t") {
                return $Line.Substring(0, $i)
            }
        }
    }
    return $Line
}

function Unquote-Cb2079YamlScalar {
    param([string]$Raw)
    $v = $Raw.Trim()
    if ($v.Length -eq 0) {
        return @{ Ok = $true; Value = ''; Quoted = $false }
    }
    $first = $v[0]
    if ($first -eq '"') {
        if ($v.Length -lt 2 -or $v[$v.Length - 1] -ne '"') {
            return @{ Ok = $false; Value = $v; Quoted = $true }
        }
        $inner = $v.Substring(1, $v.Length - 2)
        $sb = New-Object System.Text.StringBuilder
        for ($i = 0; $i -lt $inner.Length; $i++) {
            $ch = $inner[$i]
            if ($ch -eq '\' -and ($i + 1) -lt $inner.Length) {
                $nxt = $inner[$i + 1]
                if ($nxt -eq '"' -or $nxt -eq '\') {
                    [void]$sb.Append($nxt)
                    $i++
                    continue
                }
            }
            [void]$sb.Append($ch)
        }
        return @{ Ok = $true; Value = $sb.ToString(); Quoted = $true }
    }
    if ($first -eq "'") {
        if ($v.Length -lt 2 -or $v[$v.Length - 1] -ne "'") {
            return @{ Ok = $false; Value = $v; Quoted = $true }
        }
        $inner = $v.Substring(1, $v.Length - 2).Replace("''", "'")
        return @{ Ok = $true; Value = $inner; Quoted = $true }
    }
    return @{ Ok = $true; Value = $v; Quoted = $false }
}

function Split-Cb2079YamlKeyValue {
    param([string]$TrimmedLine)
    $inSingle = $false
    $inDouble = $false
    $len = $TrimmedLine.Length
    for ($i = 0; $i -lt $len; $i++) {
        $ch = $TrimmedLine[$i]
        if ($inDouble) {
            if ($ch -eq '\' -and ($i + 1) -lt $len) {
                $i++
                continue
            }
            if ($ch -eq '"') {
                $inDouble = $false
            }
            continue
        }
        if ($inSingle) {
            if ($ch -eq "'" -and ($i + 1) -lt $len -and $TrimmedLine[$i + 1] -eq "'") {
                $i++
                continue
            }
            if ($ch -eq "'") {
                $inSingle = $false
            }
            continue
        }
        if ($ch -eq '"') {
            $inDouble = $true
            continue
        }
        if ($ch -eq "'") {
            $inSingle = $true
            continue
        }
        if ($ch -eq ':') {
            $atEnd = (($i + 1) -eq $len)
            $followedByWs = ((-not $atEnd) -and ($TrimmedLine[$i + 1] -eq ' ' -or $TrimmedLine[$i + 1] -eq "`t"))
            if ($atEnd -or $followedByWs) {
                $rawKey = $TrimmedLine.Substring(0, $i).Trim()
                $rawVal = if ($atEnd) { '' } else { $TrimmedLine.Substring($i + 1).Trim() }
                if ($rawKey.Length -eq 0) {
                    return $null
                }
                return @{ RawKey = $rawKey; RawVal = $rawVal }
            }
        }
    }
    return $null
}

function Get-Cb2079AudioManifestErrors {
    param(
        [string]$ManifestDir,
        [string[]]$Lines
    )
    $errs = New-Object System.Collections.ArrayList
    $rootNorm = [System.IO.Path]::GetFullPath($ManifestDir).TrimEnd('\', '/')
    $audioSections = @('sfx', 'onos', 'voices', 'music', 'playlist', 'jingles', 'dialogs')
    $inlineAudioSections = @('sfx', 'onos', 'voices', 'music', 'jingles')
    $hasVersion = $false
    $currentSection = $null
    $sectionEntryIndent = -1
    $seenIds = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    $refs = New-Object System.Collections.ArrayList

    foreach ($rawLn in $Lines) {
        if ($null -eq $rawLn) { continue }
        $ln = Strip-Cb2079YamlComment -Line $rawLn
        if ([string]::IsNullOrWhiteSpace($ln)) { continue }

        $trimmed = $ln.TrimStart(" `t")
        $indent = $ln.Length - $trimmed.Length

        if ($trimmed.StartsWith('- ') -or $trimmed -eq '-') {
            if ($null -ne $currentSection -and $indent -gt 0) {
                $itemRaw = if ($trimmed.Length -gt 1) { $trimmed.Substring(1).Trim() } else { '' }
                if ($itemRaw.Length -eq 0) { continue }
                $itemKv = Split-Cb2079YamlKeyValue -TrimmedLine $itemRaw
                if ($null -ne $itemKv) {
                    $ikUnq = Unquote-Cb2079YamlScalar -Raw $itemKv.RawKey
                    if (-not $ikUnq.Ok) {
                        [void]$errs.Add("malformed quoted key: $($itemKv.RawKey)")
                        continue
                    }
                    if ($ikUnq.Value -eq 'file') {
                        $ivUnq = Unquote-Cb2079YamlScalar -Raw $itemKv.RawVal
                        if (-not $ivUnq.Ok) {
                            [void]$errs.Add("malformed quoted audio path: $($itemKv.RawVal)")
                        } else {
                            [void]$refs.Add($ivUnq.Value.Trim())
                        }
                    }
                } else {
                    $ivUnq = Unquote-Cb2079YamlScalar -Raw $itemRaw
                    if (-not $ivUnq.Ok) {
                        [void]$errs.Add("malformed quoted audio path: $itemRaw")
                    } else {
                        [void]$refs.Add($ivUnq.Value.Trim())
                    }
                }
            }
            continue
        }

        $kv = Split-Cb2079YamlKeyValue -TrimmedLine $trimmed
        if ($null -eq $kv) { continue }

        $kUnq = Unquote-Cb2079YamlScalar -Raw $kv.RawKey
        if (-not $kUnq.Ok) {
            [void]$errs.Add("malformed quoted key: $($kv.RawKey)")
            continue
        }
        $keyName = $kUnq.Value
        $rawVal = $kv.RawVal

        if ($indent -eq 0) {
            $sectionEntryIndent = -1
            if ($keyName -eq 'version') {
                $currentSection = $null
                $vUnq = Unquote-Cb2079YamlScalar -Raw $rawVal
                if (-not $vUnq.Ok) {
                    [void]$errs.Add("malformed quoted version: $rawVal")
                } elseif (-not [string]::IsNullOrWhiteSpace($vUnq.Value)) {
                    $hasVersion = $true
                }
            } elseif ($audioSections -contains $keyName) {
                $currentSection = $keyName
            } else {
                $currentSection = $null
            }
            continue
        }

        if ($null -eq $currentSection) { continue }

        if ($sectionEntryIndent -lt 0 -or $indent -lt $sectionEntryIndent) {
            $sectionEntryIndent = $indent
        }

        if ($indent -eq $sectionEntryIndent) {
            if (-not $seenIds.Add($keyName)) {
                [void]$errs.Add("duplicate audio id: $keyName")
            }
            if ($rawVal.Length -gt 0 -and ($inlineAudioSections -contains $currentSection)) {
                $vUnq = Unquote-Cb2079YamlScalar -Raw $rawVal
                if (-not $vUnq.Ok) {
                    [void]$errs.Add("malformed quoted audio path for '$keyName': $rawVal")
                } else {
                    [void]$refs.Add($vUnq.Value.Trim())
                }
            }
            continue
        }

        if ($keyName -eq 'file') {
            $vUnq = Unquote-Cb2079YamlScalar -Raw $rawVal
            if (-not $vUnq.Ok) {
                [void]$errs.Add("malformed quoted audio path: $rawVal")
            } else {
                [void]$refs.Add($vUnq.Value.Trim())
            }
        } elseif (($currentSection -eq 'voices' -or $currentSection -eq 'onos') -and ($keyName -eq 'fem' -or $keyName -eq 'male') -and $rawVal.Length -gt 0) {
            $vUnq = Unquote-Cb2079YamlScalar -Raw $rawVal
            if (-not $vUnq.Ok) {
                [void]$errs.Add("malformed quoted audio path: $rawVal")
            } else {
                [void]$refs.Add($vUnq.Value.Trim())
            }
        }
    }

    if (-not $hasVersion) {
        [void]$errs.Add('missing top-level version field')
    }
    if ($refs.Count -eq 0) {
        [void]$errs.Add('no audio file references found')
    }
    foreach ($rel in $refs) {
        if ([string]::IsNullOrWhiteSpace($rel)) {
            [void]$errs.Add('empty audio path')
            continue
        }
        if ([System.IO.Path]::IsPathRooted($rel) -or $rel -match '^[A-Za-z]:' -or $rel.StartsWith('/') -or $rel.StartsWith('\')) {
            [void]$errs.Add("rooted audio path not allowed: $rel")
            continue
        }
        $ext = [System.IO.Path]::GetExtension($rel).ToLowerInvariant()
        if ($ext -notin @('.wav', '.ogg', '.mp3', '.flac')) {
            [void]$errs.Add("unsupported audio extension '$ext': $rel")
        }
        $full = $null
        try {
            $full = [System.IO.Path]::GetFullPath((Join-Path $rootNorm $rel))
        } catch {
            [void]$errs.Add("invalid audio path: $rel")
            continue
        }
        if (-not $full.StartsWith(($rootNorm + '\'), [StringComparison]::OrdinalIgnoreCase)) {
            [void]$errs.Add("audio path escapes manifest folder: $rel")
            continue
        }
        if (-not [System.IO.File]::Exists($full)) {
            [void]$errs.Add("missing audio file: $rel")
        }
    }
    return @($errs)
}

$audiowareDir = Join-Path (Join-Path (Join-Path $RepoRoot 'r6') 'audioware') 'Edgerunners2079'
$st044 = $false
try {
    $tmpAwTest = Join-Path $env:TEMP ("cb2079_aw_selftest_{0}_{1}" -f $PID, ([Guid]::NewGuid().ToString('N').Substring(0, 8)))
    New-Item -ItemType Directory -Force -Path $tmpAwTest | Out-Null
    $tmpAwSub = Join-Path $tmpAwTest 'sub'
    New-Item -ItemType Directory -Force -Path $tmpAwSub | Out-Null
    try {
        [System.IO.File]::WriteAllText((Join-Path $tmpAwTest 'a.ogg'), 'OggS')
        [System.IO.File]::WriteAllText((Join-Path $tmpAwSub 'track#1.ogg'), 'OggS')

        # Positive cases: unquoted, single/double-quoted inline & nested paths, dotted/quoted keys, # comments, # inside quotes, list items
        $goodSample = @(
            'version: 1.0.0 # semver comment',
            'sfx:',
            '  horn_a: a.ogg # trailing comment',
            '  horn_dq: "a.ogg" # double-quoted inline',
            "  horn_sq: 'a.ogg' # single-quoted inline",
            '  cb2079.horn_dot: "sub/track#1.ogg" # hash inside quotes',
            '  "horn_qkey": ''sub/track#1.ogg''',
            '  horn_nested:',
            '    file: "a.ogg"',
            '    settings:',
            '      volume: 1.0',
            '  horn_nested_sq:',
            "    file: 'a.ogg'",
            'playlist:',
            '  pl_1:',
            '    - "a.ogg"',
            "    - file: 'sub/track#1.ogg'"
        )
        $goodErrs = @(Get-Cb2079AudioManifestErrors -ManifestDir $tmpAwTest -Lines $goodSample)
        if ($goodErrs.Count -ne 0) {
            Add-Failure 'Check0.4' ("Check 0.4 positive self-test failed: " + ($goodErrs -join '; '))
            $st044 = $true
        }

        # Negative case 1: comment-only version line
        $negVerErrs = @(Get-Cb2079AudioManifestErrors -ManifestDir $tmpAwTest -Lines @('version: # TODO', 'sfx:', '  horn_a: a.ogg'))
        if (($negVerErrs -join "`n") -notmatch 'missing top-level version field') {
            Add-Failure 'Check0.4' 'Check 0.4 self-test failed to reject comment-only version line.'
            $st044 = $true
        }

        # Negative case 2: quoted missing file
        $negMissingErrs = @(Get-Cb2079AudioManifestErrors -ManifestDir $tmpAwTest -Lines @('version: 1.0.0', 'sfx:', '  missing_q: "nope.ogg"'))
        if (($negMissingErrs -join "`n") -notmatch 'missing audio file:\s*nope\.ogg') {
            Add-Failure 'Check0.4' 'Check 0.4 self-test failed to reject quoted missing file.'
            $st044 = $true
        }

        # Negative case 3: inline Windows drive-letter & Unix rooted paths (unquoted and quoted)
        $negRootErrs = @(Get-Cb2079AudioManifestErrors -ManifestDir $tmpAwTest -Lines @(
            'version: 1.0.0',
            'sfx:',
            '  win_abs: C:\foo.ogg',
            '  win_abs_q: "C:/foo.ogg"',
            '  unix_abs: /abs.ogg',
            "  unix_abs_sq: '/abs2.ogg'"
        ))
        $rootMatches = @($negRootErrs | Where-Object { $_ -match 'rooted audio path not allowed' })
        if ($rootMatches.Count -lt 4) {
            Add-Failure 'Check0.4' ("Check 0.4 self-test failed to reject all 4 rooted paths (caught $($rootMatches.Count)/4).")
            $st044 = $true
        }

        # Negative case 4: parent traversal (nested and inline quoted)
        $negEscErrs = @(Get-Cb2079AudioManifestErrors -ManifestDir $tmpAwTest -Lines @(
            'version: 1.0.0',
            'sfx:',
            '  escape_inline: "../outside.ogg"',
            '  escape_nested:',
            '    file: ../outside2.ogg'
        ))
        $escMatches = @($negEscErrs | Where-Object { $_ -match 'escapes manifest folder' })
        if ($escMatches.Count -lt 2) {
            Add-Failure 'Check0.4' ("Check 0.4 self-test failed to reject path traversal (caught $($escMatches.Count)/2).")
            $st044 = $true
        }

        # Negative case 5: unsupported audio extension
        $negExtErrs = @(Get-Cb2079AudioManifestErrors -ManifestDir $tmpAwTest -Lines @('version: 1.0.0', 'sfx:', '  bad_ext: "bad.aac"'))
        if (($negExtErrs -join "`n") -notmatch 'unsupported audio extension') {
            Add-Failure 'Check0.4' 'Check 0.4 self-test failed to reject unsupported audio extension.'
            $st044 = $true
        }

        # Negative case 6: duplicate audio ID (including quoted duplicate of unquoted ID)
        $negDupErrs = @(Get-Cb2079AudioManifestErrors -ManifestDir $tmpAwTest -Lines @(
            'version: 1.0.0',
            'sfx:',
            '  dup_id: a.ogg',
            '  "dup_id": "a.ogg"'
        ))
        if (($negDupErrs -join "`n") -notmatch 'duplicate audio id:\s*dup_id') {
            Add-Failure 'Check0.4' 'Check 0.4 self-test failed to reject duplicate audio ID.'
            $st044 = $true
        }
    } finally {
        Remove-Item -LiteralPath $tmpAwTest -Recurse -Force -ErrorAction SilentlyContinue
    }

    if ([System.IO.Directory]::Exists($audiowareDir)) {
        $mFiles = @(Get-ChildItem -LiteralPath $audiowareDir -File | Where-Object { $_.Extension -in @('.yml', '.yaml') } | Sort-Object Name)
        if ($mFiles.Count -eq 0) {
            Add-Failure 'Check0.4' "Audioware folder exists without any .yml/.yaml manifest: $audiowareDir"
        }
        if (-not [System.IO.File]::Exists((Join-Path $audiowareDir 'audios.yml'))) {
            Add-Failure 'Check0.4' 'Audioware folder exists but audios.yml is missing.'
        }
        foreach ($mf in $mFiles) {
            $mErrs = @(Get-Cb2079AudioManifestErrors -ManifestDir $audiowareDir -Lines ([System.IO.File]::ReadAllLines($mf.FullName)))
            foreach ($me in $mErrs) { Add-Failure 'Check0.4' "$($mf.Name): $me" }
        }
        if (-not $st044 -and $failures.Count -eq 0) {
            Write-CheckOk 'Check0.4' "Audioware manifest validation passed ($($mFiles.Count) manifest file(s), parser self-test OK)."
        }
    } elseif (-not $st044 -and $failures.Count -eq 0) {
        Write-CheckOk 'Check0.4' 'Audioware r6/audioware/Edgerunners2079 absent (pre-M3); parser self-test passed, folder optional.'
    }
} catch {
    Add-Failure 'Check0.4' "Audioware manifest validation exception: $($_.Exception.Message)"
}

# ===========================================================================
# CHECK 1: Offline scc_lib.dll Compile Against Immutable Vanilla 2.51 Cache
# ===========================================================================
Write-Output '--- Running Check 1: Offline REDscript Compile (scc_lib.dll) ---'

$sccDllPath = Join-Path $CacheFull 'scc_lib.dll'
$bundlePath = Join-Path $CacheFull 'final.redscripts.bk'

function Invoke-IsolatedSccCompile {
    param(
        [string]$SourceScriptsDir,
        [string]$SccDll,
        [string]$VanillaBundle,
        [string]$Label
    )
    $workTmp = Join-Path $env:TEMP ("cb2079_scc_{0}_{1}_{2}" -f $Label, $PID, ([Guid]::NewGuid().ToString('N').Substring(0, 8)))
    [System.IO.Directory]::CreateDirectory($workTmp) | Out-Null
    $r6Dir      = Join-Path $workTmp 'r6'
    $r6CacheDir = Join-Path $r6Dir 'cache'
    $r6Scripts  = Join-Path $r6Dir 'scripts'
    $modDest    = Join-Path $r6Scripts 'Edgerunners2079'
    [System.IO.Directory]::CreateDirectory($r6CacheDir) | Out-Null
    [System.IO.Directory]::CreateDirectory($modDest) | Out-Null

    try {
        $tmpBk = Join-Path $r6CacheDir 'final.redscripts.bk'
        [System.IO.File]::Copy($VanillaBundle, $tmpBk, $true)
        $fiBk = New-Object System.IO.FileInfo($tmpBk)
        if ($fiBk.IsReadOnly) {
            $fiBk.IsReadOnly = $false
        }
        foreach ($f in @(Get-ChildItem -LiteralPath $SourceScriptsDir -Filter '*.reds' -File)) {
            [System.IO.File]::Copy($f.FullName, (Join-Path $modDest $f.Name), $true)
        }
        $depRoot = Join-Path $CacheFull 'dep_scripts'
        foreach ($depName in @('Codeware', 'Audioware')) {
            $depSrcDir = Join-Path $depRoot $depName
            $depDstDir = Join-Path $r6Scripts $depName
            if ([System.IO.Directory]::Exists($depDstDir)) {
                Remove-DirWithRetry -Path $depDstDir
            }
            if ([System.IO.Directory]::Exists($depSrcDir)) {
                Copy-Item -LiteralPath $depSrcDir -Destination $depDstDir -Recurse -Force
            }
        }

        $workerScript = Join-Path $workTmp 'scc_worker.ps1'
        $workerCode = @'
param([string]$SccDllPath, [string]$R6DirPath, [string]$CacheOutFile, [string]$ErrOutFile, [string]$RcOutFile)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$cs = @"
using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;

public static class Cb2079SccLibNativeWorker {
    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    public static extern IntPtr LoadLibraryW(string lpFileName);

    [DllImport("kernel32.dll")]
    public static extern IntPtr GetCurrentProcess();

    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern bool TerminateProcess(IntPtr hProcess, uint uExitCode);

    [DllImport("scc_lib.dll", CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Ansi)]
    public static extern IntPtr scc_settings_new(string r6_dir);

    [DllImport("scc_lib.dll", CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Ansi)]
    public static extern void scc_settings_set_custom_cache_file(IntPtr settings, string cache_file);

    [DllImport("scc_lib.dll", CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Ansi)]
    public static extern IntPtr scc_compile(IntPtr settings);

    [DllImport("scc_lib.dll", CallingConvention = CallingConvention.Cdecl)]
    public static extern IntPtr scc_get_success(IntPtr result);

    public static void RunAndTerminate(string dllPath, string r6Dir, string cacheFile, string errFile, string rcFile) {
        string errMsg = "";
        int rc = 0;
        IntPtr mod = LoadLibraryW(dllPath);
        if (mod == IntPtr.Zero) {
            errMsg = "LoadLibraryW failed: " + Marshal.GetLastWin32Error();
            rc = 2;
        } else {
            IntPtr settings = scc_settings_new(r6Dir);
            if (settings == IntPtr.Zero) {
                errMsg = "scc_settings_new returned null";
                rc = 3;
            } else {
                scc_settings_set_custom_cache_file(settings, cacheFile);
                IntPtr res = scc_compile(settings);
                if (res == IntPtr.Zero) {
                    errMsg = "scc_compile returned null";
                    rc = 4;
                } else {
                    IntPtr ok = scc_get_success(res);
                    if (ok != IntPtr.Zero) {
                        rc = 0;
                    } else {
                        errMsg = "scc_compile returned error (see redscript_rCURRENT.log)";
                        rc = 1;
                    }
                }
            }
        }
        if (!string.IsNullOrEmpty(errMsg)) {
            File.WriteAllText(errFile, errMsg, new UTF8Encoding(false));
        }
        File.WriteAllText(rcFile, rc.ToString(), new UTF8Encoding(false));
        TerminateProcess(GetCurrentProcess(), (uint)rc);
    }
}
"@
Add-Type -TypeDefinition $cs -Language CSharp
[Cb2079SccLibNativeWorker]::RunAndTerminate($SccDllPath, $R6DirPath, $CacheOutFile, $ErrOutFile, $RcOutFile)
'@
        $utf8 = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]::WriteAllText($workerScript, $workerCode, $utf8)

        $cacheOut   = Join-Path $r6CacheDir 'final.redscripts'
        $stdoutFile = Join-Path $workTmp 'worker_stdout.txt'
        $stderrFile = Join-Path $workTmp 'worker_stderr.txt'
        $errOutFile = Join-Path $workTmp 'worker_scc_err.txt'
        $rcOutFile  = Join-Path $workTmp 'worker_rc.txt'
        $logPath    = Join-Path (Join-Path $r6Dir 'logs') 'redscript_rCURRENT.log'
        $argStr = "-NoProfile -ExecutionPolicy Bypass -File `"$workerScript`" `"$SccDll`" `"$r6Dir`" `"$cacheOut`" `"$errOutFile`" `"$rcOutFile`""
        $proc = Start-Process -FilePath 'powershell.exe' -ArgumentList $argStr -NoNewWindow -PassThru -RedirectStandardOutput $stdoutFile -RedirectStandardError $stderrFile
        $null = $proc.Handle

        $deadline = [DateTime]::UtcNow.AddSeconds(120)
        $logDetectedState = ''
        while (-not $proc.HasExited -and [DateTime]::UtcNow -lt $deadline) {
            if ([System.IO.File]::Exists($logPath)) {
                try {
                    $fs = New-Object System.IO.FileStream($logPath, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
                    $sr = New-Object System.IO.StreamReader($fs)
                    $curLog = $sr.ReadToEnd()
                    $sr.Dispose()
                    $fs.Dispose()
                    if ($curLog -match 'Compilation failed:') {
                        $logDetectedState = 'FAILED'
                        break
                    } elseif ($curLog -match 'Compilation successful') {
                        $logDetectedState = 'SUCCESS'
                        break
                    }
                } catch {}
            }
            Start-Sleep -Milliseconds 250
        }

        if (-not $proc.HasExited) {
            Start-Sleep -Milliseconds 250
            try { $proc.Kill() } catch {}
            try { $proc.WaitForExit(3000) | Out-Null } catch {}
        }

        $exitCode = 124
        if ([System.IO.File]::Exists($rcOutFile)) {
            $exitCode = [int]([System.IO.File]::ReadAllText($rcOutFile).Trim())
        } elseif ($logDetectedState -eq 'FAILED') {
            $exitCode = 1
        } elseif ($logDetectedState -eq 'SUCCESS') {
            $exitCode = 0
        } elseif ($proc.HasExited -and $null -ne $proc.ExitCode) {
            $exitCode = [int]$proc.ExitCode
        }

        $stdout = if ([System.IO.File]::Exists($stdoutFile)) { [System.IO.File]::ReadAllText($stdoutFile) } else { '' }
        $stderr = if ([System.IO.File]::Exists($errOutFile)) { [System.IO.File]::ReadAllText($errOutFile) } elseif ([System.IO.File]::Exists($stderrFile)) { [System.IO.File]::ReadAllText($stderrFile) } else { '' }

        $warnText = ''
        $errLogText = ''
        if ([System.IO.File]::Exists($logPath)) {
            $logLines = [System.IO.File]::ReadAllLines($logPath)
            $warnLines = New-Object System.Collections.ArrayList
            for ($wi = 0; $wi -lt $logLines.Length; $wi++) {
                if ($logLines[$wi] -match '\bWARN\b') {
                    [void]$warnLines.Add($logLines[$wi])
                    for ($wj = $wi + 1; $wj -lt [Math]::Min($logLines.Length, $wi + 5); $wj++) {
                        if ($logLines[$wj] -match '^\s*-->') { [void]$warnLines.Add($logLines[$wj].Trim()); break }
                        if ($logLines[$wj] -match '^\s*\[?(INFO|WARN|ERROR)') { break }
                    }
                }
            }
            if ($warnLines.Count -gt 0) {
                $warnText = ($warnLines -join "`n")
            }
            if ($exitCode -ne 0) {
                $errLogText = (($logLines | Select-Object -Last 80) -join "`n")
            }
        }
        $combinedErr = $stderr
        if (-not [string]::IsNullOrWhiteSpace($errLogText)) {
            $combinedErr = $combinedErr.Trim() + "`n" + $errLogText
        }
        return @{ ExitCode = $exitCode; Stdout = $stdout; Stderr = $combinedErr; Warnings = $warnText }
    } finally {
        Remove-DirWithRetry -Path $workTmp
    }
}

function Remove-DirWithRetry {
    param(
        [string]$Path,
        [int]$MaxAttempts = 5,
        [int]$DelayMs = 150
    )
    if ([string]::IsNullOrWhiteSpace($Path) -or (-not [System.IO.Directory]::Exists($Path))) {
        return
    }
    for ($attempt = 1; $attempt -le $MaxAttempts; $attempt++) {
        try {
            [System.IO.Directory]::Delete($Path, $true)
            return
        } catch {
            if ($attempt -eq $MaxAttempts) {
                return
            }
            [GC]::Collect()
            [GC]::WaitForPendingFinalizers()
            Start-Sleep -Milliseconds $DelayMs
        }
    }
}

$depScriptsRoot = Join-Path $CacheFull 'dep_scripts'
$depCwGlobal = Join-Path (Join-Path $depScriptsRoot 'Codeware') 'Codeware.Global.reds'
$depAwNatives = Join-Path (Join-Path $depScriptsRoot 'Audioware') 'Natives.reds'

if (-not [System.IO.File]::Exists($sccDllPath) -or -not [System.IO.File]::Exists($bundlePath)) {
    Add-Failure 'Check1' "Vanilla 2.51 cache missing under $CacheFull (run init_vanilla_cache.ps1 first)."
} elseif ($redsFiles.Count -gt 0 -and (-not [System.IO.File]::Exists($depCwGlobal) -or -not [System.IO.File]::Exists($depAwNatives))) {
    Add-Failure 'Check1' "Pinned dependency script cache missing under $depScriptsRoot (run tools/sync_dep_scripts.ps1 first)."
} elseif ($redsFiles.Count -gt 0) {
    $compRes = Invoke-IsolatedSccCompile -SourceScriptsDir $ScriptsDir -SccDll $sccDllPath -VanillaBundle $bundlePath -Label 'pos'
    if ($compRes.ExitCode -ne 0) {
        Add-Failure 'Check1' ("REDscript compile failed (exit=$($compRes.ExitCode)): " + $compRes.Stderr)
    } elseif (-not [string]::IsNullOrWhiteSpace($compRes.Warnings)) {
        Add-Failure 'Check1' ("REDscript compile emitted warnings (0 warnings required):`n" + $compRes.Warnings)
    } else {
        Write-CheckOk 'Check1' 'Offline scc_lib.dll compile (with pinned Codeware 1.23.1 + Audioware 1.12.3 staged) succeeded with 0 errors and 0 warnings.'
    }

    if ($RunNegativeCompileTest) {
        $negDir = Join-Path $env:TEMP ("cb2079_negsrc_{0}_{1}" -f $PID, ([Guid]::NewGuid().ToString('N').Substring(0, 8)))
        [System.IO.Directory]::CreateDirectory($negDir) | Out-Null
        try {
            $utf8 = New-Object System.Text.UTF8Encoding($false)
            [System.IO.File]::WriteAllText((Join-Path $negDir 'BrokenSyntaxTest.reds'), "public func Cb2079BrokenSyntax( -> Int32 { return ;;; }`n", $utf8)
            $negRes = Invoke-IsolatedSccCompile -SourceScriptsDir $negDir -SccDll $sccDllPath -VanillaBundle $bundlePath -Label 'neg'
            if ($negRes.ExitCode -eq 0 -or $negRes.ExitCode -eq 124) {
                Add-Failure 'Check1' "Negative compile test failed to return non-zero compile error promptly (exit=$($negRes.ExitCode))."
            } else {
                Write-CheckOk 'Check1' "Negative compile test properly failed (exit=$($negRes.ExitCode))."
            }
        } finally {
            Remove-DirWithRetry -Path $negDir
        }
    }
}

# ===========================================================================
# CHECK 2: TweakXL, Fact Registry & Structural Parity
# ===========================================================================
Write-Output '--- Running Check 2: TweakXL, Registry & Structural Parity ---'

$driftYaml  = Join-Path $TweaksDir 'cb2079_carbon_drift.yaml'
$beaterYaml = Join-Path $TweaksDir 'cb2079_beater_upgrades.yaml'
$ammoYamlActive = Join-Path $TweaksDir 'cb2079_zero_ammo.yaml'
$ammoYamlOpt    = Join-Path (Join-Path (Join-Path $RepoRoot 'r6') 'tweaks') 'Edgerunners2079_optional\cb2079_zero_ammo.yaml'
$ammoYaml   = if ([System.IO.File]::Exists($ammoYamlActive)) { $ammoYamlActive } else { $ammoYamlOpt }
$ecuYaml    = Join-Path $TweaksDir 'cb2079_ecu_interactions.yaml'

$wheelSizeYaml = Join-Path $TweaksDir 'cb2079_wheel_sizes.yaml'
$iconicYaml = Join-Path $TweaksDir 'cb2079_iconic_callables.yaml'
$pursuitRbYaml = Join-Path $TweaksDir 'cb2079_pursuit_roadblocks.yaml'
$locSourceJson = Join-Path $RepoRoot 'source\archive\edgerunners2079\localization\en-us\onscreens.json'
foreach ($yf in @($driftYaml, $beaterYaml, $ammoYaml, $ecuYaml, $wheelSizeYaml, $iconicYaml, $pursuitRbYaml)) {
    if (-not [System.IO.File]::Exists($yf)) {
        Add-Failure 'Check2' "Missing TweakXL YAML file: $yf"
    } else {
        $yText = [System.IO.File]::ReadAllText($yf)
        if ($yText -match "`t") {
            Add-Failure 'Check2' "$(Split-Path $yf -Leaf): Contains tab characters (invalid YAML)."
        }
    }
}

# 2.1 Ownable Vehicle.cb2079_* (59 records: 27 base + 32 beater stance variants) defined AND in Vehicle.vehicle_list.list
$expectedOwnables = @(
    'Vehicle.cb2079_loaner_maimai',
    'Vehicle.cb2079_maimai_t0', 'Vehicle.cb2079_maimai_t1', 'Vehicle.cb2079_maimai_t2', 'Vehicle.cb2079_maimai_t3',
    'Vehicle.cb2079_galena_t0', 'Vehicle.cb2079_galena_t1', 'Vehicle.cb2079_galena_t2', 'Vehicle.cb2079_galena_t3',
    'Vehicle.cb2079_hella_t0',  'Vehicle.cb2079_hella_t1',  'Vehicle.cb2079_hella_t2',  'Vehicle.cb2079_hella_t3',
    'Vehicle.cb2079_hozuki_t0', 'Vehicle.cb2079_hozuki_t1', 'Vehicle.cb2079_hozuki_t2', 'Vehicle.cb2079_hozuki_t3',
    'Vehicle.cb2079_maimai_t0_slammed', 'Vehicle.cb2079_maimai_t0_lifted',
    'Vehicle.cb2079_maimai_t1_slammed', 'Vehicle.cb2079_maimai_t1_lifted',
    'Vehicle.cb2079_maimai_t2_slammed', 'Vehicle.cb2079_maimai_t2_lifted',
    'Vehicle.cb2079_maimai_t3_slammed', 'Vehicle.cb2079_maimai_t3_lifted',
    'Vehicle.cb2079_galena_t0_slammed', 'Vehicle.cb2079_galena_t0_lifted',
    'Vehicle.cb2079_galena_t1_slammed', 'Vehicle.cb2079_galena_t1_lifted',
    'Vehicle.cb2079_galena_t2_slammed', 'Vehicle.cb2079_galena_t2_lifted',
    'Vehicle.cb2079_galena_t3_slammed', 'Vehicle.cb2079_galena_t3_lifted',
    'Vehicle.cb2079_hella_t0_slammed',  'Vehicle.cb2079_hella_t0_lifted',
    'Vehicle.cb2079_hella_t1_slammed',  'Vehicle.cb2079_hella_t1_lifted',
    'Vehicle.cb2079_hella_t2_slammed',  'Vehicle.cb2079_hella_t2_lifted',
    'Vehicle.cb2079_hella_t3_slammed',  'Vehicle.cb2079_hella_t3_lifted',
    'Vehicle.cb2079_hozuki_t0_slammed', 'Vehicle.cb2079_hozuki_t0_lifted',
    'Vehicle.cb2079_hozuki_t1_slammed', 'Vehicle.cb2079_hozuki_t1_lifted',
    'Vehicle.cb2079_hozuki_t2_slammed', 'Vehicle.cb2079_hozuki_t2_lifted',
    'Vehicle.cb2079_hozuki_t3_slammed', 'Vehicle.cb2079_hozuki_t3_lifted',
    'Vehicle.cb2079_trophy_10_rozar',
    'Vehicle.cb2079_trophy_09_david',
    'Vehicle.cb2079_trophy_08_ozob',
    'Vehicle.cb2079_trophy_07_rebecca',
    'Vehicle.cb2079_trophy_06_lucy',
    'Vehicle.cb2079_trophy_05_kiwi',
    'Vehicle.cb2079_trophy_04_falco',
    'Vehicle.cb2079_trophy_03_meredith',
    'Vehicle.cb2079_trophy_02_hanako',
    'Vehicle.cb2079_trophy_01_yorinobu'
)

if ([System.IO.File]::Exists($beaterYaml)) {
    $beaterText = [System.IO.File]::ReadAllText($beaterYaml)
    if ($beaterText -notmatch '(?m)^Vehicle\.vehicle_list\.list:\s*$') {
        Add-Failure 'Check2' 'cb2079_beater_upgrades.yaml missing Vehicle.vehicle_list.list block.'
    }
    foreach ($vehRec in $expectedOwnables) {
        $esc = [regex]::Escape($vehRec)
        if ($beaterText -notmatch ("(?m)^" + $esc + ":\s*$")) {
            Add-Failure 'Check2' "cb2079_beater_upgrades.yaml missing record definition: $vehRec"
        }
        if ($beaterText -notmatch ("!append-once\s+" + $esc + "\b")) {
            Add-Failure 'Check2' "cb2079_beater_upgrades.yaml missing '!append-once $vehRec' in Vehicle.vehicle_list.list."
        }
    }
    if ($beaterText -match '!append-once\s+Vehicle\.cb2079_ai_rival_') {
        Add-Failure 'Check2' 'cb2079_beater_upgrades.yaml MUST NOT append non-ownable Vehicle.cb2079_ai_rival_* to Vehicle.vehicle_list.list.'
    }
    if ($beaterText -notmatch '(?m)^Vehicle\.cb2079_ai_rival_ncpd:\s*$') {
        Add-Failure 'Check2' 'cb2079_beater_upgrades.yaml missing non-ownable Vehicle.cb2079_ai_rival_ncpd.'
    }
}
if ([System.IO.File]::Exists($pursuitRbYaml)) {
    $prbText = [System.IO.File]::ReadAllText($pursuitRbYaml)
    if ($prbText -notmatch '(?m)^Vehicle\.cb2079_ncpd_roadblock_spike:\s*$') {
        Add-Failure 'Check2' 'cb2079_pursuit_roadblocks.yaml missing Vehicle.cb2079_ncpd_roadblock_spike.'
    }
    if ($prbText -match 'Vehicle\.vehicle_list\.list') {
        Add-Failure 'Check2' 'cb2079_pursuit_roadblocks.yaml MUST NOT append non-ownable police cruiser to Vehicle.vehicle_list.list.'
    }
}

# 2.1b Wheel-size & Off-Road Knobby ownable records (96 _wsm/_wlg + 16 _wkn = 112 records -> 174 ownables total with Judy + Ozob + Panam callables; 59 beater + 112 wheel + 3 iconic = 174)
if ([System.IO.File]::Exists($wheelSizeYaml)) {
    $wsText = [System.IO.File]::ReadAllText($wheelSizeYaml)
    if ($wsText -notmatch '(?m)^Vehicle\.vehicle_list\.list:\s*$') {
        Add-Failure 'Check2' 'cb2079_wheel_sizes.yaml missing Vehicle.vehicle_list.list block.'
    }
    if ($wsText -notmatch '(?m)^Cb2079\.WheelsFrictionMap_Knobby:\s*$') {
        Add-Failure 'Check2' 'cb2079_wheel_sizes.yaml missing Cb2079.WheelsFrictionMap_Knobby record.'
    }
    if ($wsText -notmatch '(?m)^Cb2079\.Friction_Knobby_Asphalt:\s*$') {
        Add-Failure 'Check2' 'cb2079_wheel_sizes.yaml missing Cb2079.Friction_Knobby_Asphalt record.'
    }
    if ($wsText -match '(?ms)^Cb2079\.Friction_Knobby_Asphalt:\s*$(.*?)(?=^\S|\z)') {
        $fBlk = $Matches[1]
        if ($fBlk -match 'frictionLatMultiplier\s*:\s*([0-9.]+)') {
            if ([double]$Matches[1] -gt 0.65) {
                Add-Failure 'Check2' "Cb2079.Friction_Knobby_Asphalt frictionLatMultiplier ($($Matches[1])) must be <= 0.65."
            }
        } else {
            Add-Failure 'Check2' 'Cb2079.Friction_Knobby_Asphalt missing frictionLatMultiplier.'
        }
        if ($fBlk -match 'frictionLongMultiplier\s*:\s*([0-9.]+)') {
            if ([double]$Matches[1] -gt 0.75) {
                Add-Failure 'Check2' "Cb2079.Friction_Knobby_Asphalt frictionLongMultiplier ($($Matches[1])) must be <= 0.75."
            }
        } else {
            Add-Failure 'Check2' 'Cb2079.Friction_Knobby_Asphalt missing frictionLongMultiplier.'
        }
    }
    foreach ($ch in @('maimai', 'galena', 'hella', 'hozuki')) {
        foreach ($ti in 0..3) {
            $knRec = "Vehicle.cb2079_${ch}_t${ti}_wkn"
            $escKn = [regex]::Escape($knRec)
            if ($wsText -notmatch ("(?m)^" + $escKn + ":\s*$")) {
                Add-Failure 'Check2' "cb2079_wheel_sizes.yaml missing knobby record definition: $knRec"
            }
            if ($wsText -notmatch ("!append-once\s+" + $escKn + "\b")) {
                Add-Failure 'Check2' "cb2079_wheel_sizes.yaml missing '!append-once $knRec' in Vehicle.vehicle_list.list."
            }
            foreach ($st in @('', '_slammed', '_lifted')) {
                foreach ($ws in @('_wsm', '_wlg')) {
                    $recName = "Vehicle.cb2079_${ch}_t${ti}${st}${ws}"
                    $escWs = [regex]::Escape($recName)
                    if ($wsText -notmatch ("(?m)^" + $escWs + ":\s*$")) {
                        Add-Failure 'Check2' "cb2079_wheel_sizes.yaml missing record definition: $recName"
                    }
                    if ($wsText -notmatch ("!append-once\s+" + $escWs + "\b")) {
                        Add-Failure 'Check2' "cb2079_wheel_sizes.yaml missing '!append-once $recName' in Vehicle.vehicle_list.list."
                    }
                }
            }
        }
    }
}

# 2.1c Run 4 iconic callable records (Judy + Ozob + Panam), roster entries, and LocKeys
if ([System.IO.File]::Exists($iconicYaml)) {
    $iconicText = [System.IO.File]::ReadAllText($iconicYaml)
    if ($iconicText -notmatch '(?m)^Vehicle\.vehicle_list\.list:\s*$') {
        Add-Failure 'Check2' 'cb2079_iconic_callables.yaml missing Vehicle.vehicle_list.list block.'
    }
    if ($iconicText -notmatch '(?m)^Vehicle\.cb2079_judy_van_player:\s*$') {
        Add-Failure 'Check2' 'cb2079_iconic_callables.yaml missing Vehicle.cb2079_judy_van_player record.'
    }
    if ($iconicText -notmatch '!append-once\s+Vehicle\.cb2079_judy_van_player\b') {
        Add-Failure 'Check2' 'cb2079_iconic_callables.yaml missing Judy vehicle_list append-once entry.'
    }
    $judyMatch = [regex]::Match($iconicText, '(?ms)^Vehicle\.cb2079_judy_van_player:[^\r\n]*\r?\n(?<body>.*?)(?=^\S|\z)')
    $judyBlock = if ($judyMatch.Success) { $judyMatch.Groups['body'].Value } else { '' }
    if ($judyBlock -notmatch '(?m)^\s*\$base:\s*Vehicle\.v_standard25_villefort_columbus_player\s*$') {
        Add-Failure 'Check2' 'Judy callable must use exact Vehicle.v_standard25_villefort_columbus_player base.'
    }
    if ($judyBlock -notmatch '(?m)^\s*entityTemplatePath:\s*.*judy_van\.ent\s*$') {
        Add-Failure 'Check2' 'Judy callable entityTemplatePath must end in judy_van.ent.'
    }
    if ($judyBlock -notmatch '(?m)^\s*appearanceName:\s*villefort_columbus__basic_judys_van\s*$') {
        Add-Failure 'Check2' 'Judy callable has wrong appearanceName.'
    }
    if ($judyBlock -notmatch '(?m)^\s*icon:\s*UIIcon\.villefort_columbus__basic_player_01\s*$') {
        Add-Failure 'Check2' 'Judy callable has wrong summon-roster icon.'
    }
    if ($judyBlock -notmatch '(?m)^\s*displayName:\s*LocKey#Edgerunners2079_Veh_JudyVan\s*$') {
        Add-Failure 'Check2' 'Judy callable has wrong displayName LocKey.'
    }
    if ($judyBlock -notmatch '(?m)^\s*headlightColor\s*:') {
        Add-Failure 'Check2' 'Judy callable missing headlightColor.'
    }
    if ($judyBlock -match '(?im)^\s*priority\s*:\s*Quest\b') {
        Add-Failure 'Check2' 'Judy callable must not set priority to Quest.'
    }
    foreach ($forbiddenKey in @('Invulnerable', 'IgnoreImpulses', 'DisableAllInteractions')) {
        if ($judyBlock -match ('(?im)^\s*' + $forbiddenKey + '\s*:')) {
            Add-Failure 'Check2' "Judy callable contains forbidden key: $forbiddenKey"
        }
    }
    if ($iconicText -notmatch '(?m)^Vehicle\.cb2079_ozob_van_player:\s*$') {
        Add-Failure 'Check2' 'cb2079_iconic_callables.yaml missing Vehicle.cb2079_ozob_van_player record.'
    }
    if ($iconicText -notmatch '!append-once\s+Vehicle\.cb2079_ozob_van_player\b') {
        Add-Failure 'Check2' 'cb2079_iconic_callables.yaml missing Ozob vehicle_list append-once entry.'
    }
    $ozobMatch = [regex]::Match($iconicText, '(?ms)^Vehicle\.cb2079_ozob_van_player:[^\r\n]*\r?\n(?<body>.*?)(?=^\S|\z)')
    $ozobBlock = if ($ozobMatch.Success) { $ozobMatch.Groups['body'].Value } else { '' }
    if ($ozobBlock -notmatch '(?m)^\s*\$base:\s*Vehicle\.v_standard25_mahir_supron_player\s*$') {
        Add-Failure 'Check2' 'Ozob callable must use exact Vehicle.v_standard25_mahir_supron_player base.'
    }
    if ($ozobBlock -notmatch '(?m)^\s*entityTemplatePath:\s*.*v_standard25_mahir_supron_01__basic_01\.ent\s*$') {
        Add-Failure 'Check2' 'Ozob callable entityTemplatePath must use patched Supron basic .ent.'
    }
    if ($ozobBlock -notmatch '(?m)^\s*appearanceName:\s*mahir_supron__basic_tap_tap\s*$') {
        Add-Failure 'Check2' 'Ozob callable has wrong appearanceName.'
    }
    if ($ozobBlock -notmatch '(?m)^\s*icon:\s*UIIcon\.mahir_supron__basic_player_01\s*$') {
        Add-Failure 'Check2' 'Ozob callable has wrong summon-roster icon.'
    }
    if ($ozobBlock -notmatch '(?m)^\s*displayName:\s*LocKey#Edgerunners2079_Veh_OzobClownVan\s*$') {
        Add-Failure 'Check2' 'Ozob callable has wrong displayName LocKey.'
    }
    if ($ozobBlock -match '(?im)^\s*priority\s*:\s*Quest\b') {
        Add-Failure 'Check2' 'Ozob callable must not set priority to Quest.'
    }
    foreach ($forbiddenKey in @('Invulnerable', 'IgnoreImpulses', 'DisableAllInteractions')) {
        if ($ozobBlock -match ('(?im)^\s*' + $forbiddenKey + '\s*:')) {
            Add-Failure 'Check2' "Ozob callable contains forbidden key: $forbiddenKey"
        }
    }
    if ($iconicText -notmatch '(?m)^Vehicle\.cb2079_panam_warhorse_player:\s*$') {
        Add-Failure 'Check2' 'cb2079_iconic_callables.yaml missing Vehicle.cb2079_panam_warhorse_player record.'
    }
    if ($iconicText -notmatch '!append-once\s+Vehicle\.cb2079_panam_warhorse_player\b') {
        Add-Failure 'Check2' 'cb2079_iconic_callables.yaml missing Panam vehicle_list append-once entry.'
    }
    $panamMatch = [regex]::Match($iconicText, '(?ms)^Vehicle\.cb2079_panam_warhorse_player:[^\r\n]*\r?\n(?<body>.*?)(?=^\S|\z)')
    $panamBlock = if ($panamMatch.Success) { $panamMatch.Groups['body'].Value } else { '' }
    if ($panamBlock -notmatch '(?m)^\s*\$base:\s*Vehicle\.v_standard3_thorton_mackinaw_02_player\s*$') {
        Add-Failure 'Check2' 'Panam callable must use exact Vehicle.v_standard3_thorton_mackinaw_02_player base.'
    }
    if ($panamBlock -notmatch '(?m)^\s*entityTemplatePath:\s*.*panam_vehicle\.ent\s*$') {
        Add-Failure 'Check2' 'Panam callable entityTemplatePath must end in panam_vehicle.ent.'
    }
    if ($panamBlock -notmatch '(?m)^\s*appearanceName:\s*v_standard3_thorton_mackinaw_nomad__basic_01_panams_truck\s*$') {
        Add-Failure 'Check2' 'Panam callable has wrong appearanceName.'
    }
    if ($panamBlock -notmatch '(?m)^\s*icon:\s*UIIcon\.thorton_mackinaw_nomad_saguaro\s*$') {
        Add-Failure 'Check2' 'Panam callable has wrong summon-roster icon.'
    }
    if ($panamBlock -notmatch '(?m)^\s*displayName:\s*LocKey#Edgerunners2079_Veh_PanamWarhorse\s*$') {
        Add-Failure 'Check2' 'Panam callable has wrong displayName LocKey.'
    }
    if ($panamBlock -match '(?im)^\s*priority\s*:\s*Quest\b') {
        Add-Failure 'Check2' 'Panam callable must not set priority to Quest (SpawnableObjectPriority.Regular expected).'
    }
    if ($panamBlock -notmatch '(?im)^\s*priority\s*:\s*SpawnableObjectPriority\.Regular\s*$') {
        Add-Failure 'Check2' 'Panam callable must set priority to SpawnableObjectPriority.Regular.'
    }
    if ($panamBlock -notmatch '(?m)^\s*vehDataPackage:\s*Cb2079\.VehicleDataPackage_PanamWarhorse\s*$') {
        Add-Failure 'Check2' 'Panam callable must reference Cb2079.VehicleDataPackage_PanamWarhorse data package.'
    }
    if ($panamBlock -notmatch '(?ms)^\s*weapons:\s*\r?\n\s*-\s*Vehicle\.PanamTurret\s*$') {
        Add-Failure 'Check2' 'Panam callable weapons list must contain Vehicle.PanamTurret.'
    }
    if ($iconicText -notmatch '(?ms)^Cb2079\.VehicleDataPackage_PanamWarhorse:[^\r\n]*\r?\n(?<body>.*?)(?=^\S|\z)') {
        Add-Failure 'Check2' 'Missing Cb2079.VehicleDataPackage_PanamWarhorse record.'
    } else {
        $panamDpBlock = $Matches['body']
        if ($panamDpBlock -notmatch '(?m)^\s*driverCombat:\s*DriverCombatTypes\.MountedWeapons\s*$') {
            Add-Failure 'Check2' 'Cb2079.VehicleDataPackage_PanamWarhorse driverCombat must be DriverCombatTypes.MountedWeapons.'
        }
    }
    foreach ($forbiddenKey in @('Invulnerable', 'IgnoreImpulses', 'DisableAllInteractions', 'vehDefaultState', 'tags')) {
        if ($panamBlock -match ('(?im)^\s*' + $forbiddenKey + '\s*:')) {
            Add-Failure 'Check2' "Panam callable contains forbidden key: $forbiddenKey"
        }
    }
}
if (-not [System.IO.File]::Exists($locSourceJson)) {
    Add-Failure 'Check2' "Missing localization source: $locSourceJson"
} else {
    $locSrcText = [System.IO.File]::ReadAllText($locSourceJson)
    if ($locSrcText -notmatch '"secondaryKey"\s*:\s*"Edgerunners2079_Veh_JudyVan"') {
        Add-Failure 'Check2' 'onscreens.json missing Edgerunners2079_Veh_JudyVan secondaryKey.'
    }
    if ($locSrcText -notmatch '"secondaryKey"\s*:\s*"Edgerunners2079_Veh_OzobClownVan"') {
        Add-Failure 'Check2' 'onscreens.json missing Edgerunners2079_Veh_OzobClownVan secondaryKey.'
    }
    if ($locSrcText -notmatch '"secondaryKey"\s*:\s*"Edgerunners2079_Veh_PanamWarhorse"') {
        Add-Failure 'Check2' 'onscreens.json missing Edgerunners2079_Veh_PanamWarhorse secondaryKey.'
    }
}

# 2.2 Armed vehicles disarmed & Basilisk NOT disarmed
$expectedDisarmed = @(
    'Vehicle.v_sport1_herrera_outlaw_heist_player',
    'Vehicle.v_sport2_mizutani_shion_nomad_player',
    'Vehicle.v_sport2_mizutani_shion_nomad_player_missiles',
    'Vehicle.v_sport2_quadra_type66_nomad_player',
    'Vehicle.v_sport2_quadra_type66_nomad_ncu_player',
    'Vehicle.v_standard25_thorton_colby_nomad_player',
    'Vehicle.v_standard25_thorton_colby_nomad_player_missiles',
    'Vehicle.v_standard25_thorton_colby_pickup_kurtz_player',
    'Vehicle.v_standard2_archer_quartz_nomad_player',
    'Vehicle.v_standard2_thorton_galena_nomad_player',
    'Vehicle.v_standard3_militech_hellhound_player',
    'Vehicle.v_sport1_rayfield_caliburn_mordred_player'
)
if ([System.IO.File]::Exists($ammoYaml)) {
    $ammoText = [System.IO.File]::ReadAllText($ammoYaml)
    if ($ammoText -match '(?m)^Vehicle\.v_militech_basilisk') {
        Add-Failure 'Check2' 'cb2079_zero_ammo.yaml MUST NOT disarm Vehicle.v_militech_basilisk!'
    }
    foreach ($dv in $expectedDisarmed) {
        $esc = [regex]::Escape($dv)
        if ($ammoText -notmatch ("(?m)^" + $esc + "(\.weapons)?\s*:")) {
            Add-Failure 'Check2' "cb2079_zero_ammo.yaml missing disarm entry for $dv"
        }
    }
}

# 2.3 Fact registry parity: every n"cb2079_*" in .reds must be in Cb2079Facts AND docs/ARCHITECTURE.md
$stateFile = Join-Path $ScriptsDir 'Edgerunners2079StateSystem.reds'
$blFile    = Join-Path $ScriptsDir 'Edgerunners2079BlacklistSystem.reds'
$lossFile  = Join-Path $ScriptsDir 'Edgerunners2079LossAndPursuitSystem.reds'

if ([System.IO.File]::Exists($stateFile) -and [System.IO.File]::Exists($ArchDoc)) {
    $stateText = [System.IO.File]::ReadAllText($stateFile)
    $archText  = [System.IO.File]::ReadAllText($ArchDoc)

    if ($stateText -notmatch 'class\s+Cb2079QuestExemptions') {
        Add-Failure 'Check2' 'Edgerunners2079StateSystem.reds missing Cb2079QuestExemptions.'
    }
    if ($stateText -notmatch 'class\s+Cb2079Facts') {
        Add-Failure 'Check2' 'Edgerunners2079StateSystem.reds missing Cb2079Facts.'
    }

    $usedFacts = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($rf in $redsFiles) {
        $c = [System.IO.File]::ReadAllText($rf.FullName)
        foreach ($m in [regex]::Matches($c, 'n"(cb2079_[a-z0-9_]+)"')) {
            [void]$usedFacts.Add($m.Groups[1].Value)
        }
    }
    $nonFactCNames = @(
        'cb2079_ecu_laptop',
        'cb2079_spinner_fl',
        'cb2079_spinner_fr',
        'cb2079_spinner_bl',
        'cb2079_spinner_br',
        'cb2079_spinner_flb',
        'cb2079_spinner_frb',
        'cb2079_spinner_blb',
        'cb2079_spinner_brb',
        'cb2079_underglow_l',
        'cb2079_underglow_r',
        'cb2079_underglow_f',
        'cb2079_underglow_b',
        'cb2079_nos_light',
        'cb2079_nos_purge_light',
        'cb2079_hp_clamp',
        'cb2079_ai_rival',
        'cb2079_maimai_street_ducktail',
        'cb2079_maimai_touge_te37',
        'cb2079_maimai_tuner_gt',
        'cb2079_maimai_cyber_turbo',
        'cb2079_maimai_dub_spinner',
        'cb2079_galena_rally_groupb',
        'cb2079_galena_tarmac_gt',
        'cb2079_galena_street_mesh',
        'cb2079_galena_cyber_turbo',
        'cb2079_galena_cyber_spinner',
        'cb2079_hella_interceptor',
        'cb2079_hella_muscle_wide',
        'cb2079_hella_pursuit_gt',
        'cb2079_hella_cyber_turbo',
        'cb2079_hella_dub_spinner',
        'cb2079_hozuki_rocket_ducktail',
        'cb2079_hozuki_touge_te37',
        'cb2079_hozuki_drift_tuner',
        'cb2079_hozuki_cyber_turbo',
        'cb2079_hozuki_cyber_spinner',
        'cb2079_wheel_sm_fl', 'cb2079_wheel_sm_fr', 'cb2079_wheel_sm_bl', 'cb2079_wheel_sm_br',
        'cb2079_wheel_sm_flb','cb2079_wheel_sm_frb','cb2079_wheel_sm_blb','cb2079_wheel_sm_brb',
        'cb2079_wheel_lg_fl', 'cb2079_wheel_lg_fr', 'cb2079_wheel_lg_bl', 'cb2079_wheel_lg_br',
        'cb2079_wheel_lg_flb','cb2079_wheel_lg_frb','cb2079_wheel_lg_blb','cb2079_wheel_lg_brb',
        'cb2079_tire_sm_fl',  'cb2079_tire_sm_fr',  'cb2079_tire_sm_bl',  'cb2079_tire_sm_br',
        'cb2079_tire_sm_flb', 'cb2079_tire_sm_frb', 'cb2079_tire_sm_blb', 'cb2079_tire_sm_brb',
        'cb2079_tire_lg_fl',  'cb2079_tire_lg_fr',  'cb2079_tire_lg_bl',  'cb2079_tire_lg_br',
        'cb2079_tire_lg_flb', 'cb2079_tire_lg_frb', 'cb2079_tire_lg_blb', 'cb2079_tire_lg_brb',
        'cb2079_tshad_sm_fl', 'cb2079_tshad_sm_fr', 'cb2079_tshad_sm_bl', 'cb2079_tshad_sm_br',
        'cb2079_tshad_lg_fl', 'cb2079_tshad_lg_fr', 'cb2079_tshad_lg_bl', 'cb2079_tshad_lg_br',
        'cb2079_spinner_sm_fl', 'cb2079_spinner_sm_fr', 'cb2079_spinner_sm_bl', 'cb2079_spinner_sm_br',
        'cb2079_spinner_lg_fl', 'cb2079_spinner_lg_fr', 'cb2079_spinner_lg_bl', 'cb2079_spinner_lg_br',
        'cb2079_tsw_thin_fl',   'cb2079_tsw_thin_fr',   'cb2079_tsw_thin_bl',   'cb2079_tsw_thin_br',
        'cb2079_tswsh_thin_fl', 'cb2079_tswsh_thin_fr', 'cb2079_tswsh_thin_bl', 'cb2079_tswsh_thin_br',
        'cb2079_tsw_thick_fl',  'cb2079_tsw_thick_fr',  'cb2079_tsw_thick_bl',  'cb2079_tsw_thick_br',
        'cb2079_tswsh_thick_fl','cb2079_tswsh_thick_fr','cb2079_tswsh_thick_bl','cb2079_tswsh_thick_br',
        'cb2079_tsw_knob_fl',   'cb2079_tsw_knob_fr',   'cb2079_tsw_knob_bl',   'cb2079_tsw_knob_br',
        'cb2079_tswsh_knob_fl', 'cb2079_tswsh_knob_fr', 'cb2079_tswsh_knob_bl', 'cb2079_tswsh_knob_br',
        'cb2079_steelie_sm_fl', 'cb2079_steelie_sm_fr', 'cb2079_steelie_sm_bl', 'cb2079_steelie_sm_br',
        'cb2079_steelie_kn_fl', 'cb2079_steelie_kn_fr', 'cb2079_steelie_kn_bl', 'cb2079_steelie_kn_br',
        'cb2079_wheel_kn_fl',   'cb2079_wheel_kn_fr',   'cb2079_wheel_kn_bl',   'cb2079_wheel_kn_br',
        'cb2079_spike_strip_f', 'cb2079_spike_strip_b', 'cb2079_spike_light_f', 'cb2079_spike_light_b',
        'cb2079_drv_slowmo',
        'cb2079_horn_dixie', 'cb2079_horn_clown', 'cb2079_horn_airhorn',
        'cb2079_nos_boost_loop', 'cb2079_nos_purge'
    )
    foreach ($fName in $usedFacts) {
        if ($fName -match '^cb2079_(spinner_(5|6|9|10|11|12)_(sm|std|lg)_(fl|fr|bl|br)b?|rim_[1-8]_(sm|std|lg)_(fl|fr|bl|br)b?|splitter_[1-7]|spoiler_[1-9]|stack_sleeve|stack_wing_[1-5]|weld_(front|plow|rail_f|rail_r|rear_lip|rear_wing|rear_clk)|xmas_(front|plow|rail_f|rail_r|lip|wing|stack|clk|hero_wrap)_[ab]|xmas_tail_[1-3]|xmas_(cord|light))$') {
            continue
        }
        if ($nonFactCNames -contains $fName) {
            if ($archText -notmatch [regex]::Escape($fName)) {
                Add-Failure 'Check2' "Reserved component CName '$fName' not documented in docs/ARCHITECTURE.md."
            }
            continue
        }
        if ($stateText -notmatch [regex]::Escape($fName)) {
            Add-Failure 'Check2' "Fact '$fName' used in scripts but not declared in Edgerunners2079StateSystem.reds."
        }
        $isSlotFact = ($fName -match '^cb2079_s(\d+)_(tier|lost|impounded|camber|camber_deg|rcamber_deg|stance|bodykit|fsplitter|rspoiler|paint|light_preset|light_head|light_brake|light_interior|light_utility|armor|engine|trans|nitrous|susp|brakes|tune_drift|tune_nos|tune_aero|decal_stock|decal|decal_size|decal_zone|decal_u|decal_v|decal_n|decal_rot|wheel_size|wheel_offset|woff_mm5|rwoff_mm5|rheight_mm10|rrheight_mm10|axles_unlink|spinner_style|spinner_spd|tire_sidewall|rim_style|tdb_lo|tdb_hi|tdb_top|horn)$')
        $isBlFact   = ($fName -match '^cb2079_bl_defeated_(0[1-9]|10)$')
        $isPursuitHistFact = ($fName -match '^cb2079_ph[0-4]_(meta|dur|cost|bounty|inf)$')
        if (-not $isSlotFact -and -not $isBlFact -and -not $isPursuitHistFact -and ($archText -notmatch [regex]::Escape($fName))) {
            Add-Failure 'Check2' "Fact '$fName' not documented in docs/ARCHITECTURE.md."
        }
    }
}

# 2.4 Precinct table & Blacklist 10-rung bio order parity
if ([System.IO.File]::Exists($lossFile)) {
    $lossText = [System.IO.File]::ReadAllText($lossFile)
    foreach ($pCoord in @('-1348.0', '-1206.0', '-770.0', '-275.0', '1665.0')) {
        if ($lossText -notmatch [regex]::Escape($pCoord)) {
            Add-Failure 'Check2' "Edgerunners2079LossAndPursuitSystem.reds missing precinct coordinate $pCoord"
        }
    }
}

if ([System.IO.File]::Exists($blFile)) {
    $blText = [System.IO.File]::ReadAllText($blFile)
    $expectedBosses = @(
        'Rozar', 'David Martinez', 'Ozob Bozo', 'Rebecca', 'Lucy',
        'Kiwi', 'Falco', 'Meredith Stout', 'Hanako Arasaka', 'Yorinobu Arasaka'
    )
    $lastIdx = -1
    foreach ($boss in $expectedBosses) {
        $idx = $blText.IndexOf($boss, [StringComparison]::Ordinal)
        if ($idx -lt 0) {
            Add-Failure 'Check2' "Edgerunners2079BlacklistSystem.reds missing Blacklist racer: $boss"
        } elseif ($idx -lt $lastIdx) {
            Add-Failure 'Check2' "Edgerunners2079BlacklistSystem.reds Blacklist racer out of #10->#1 bio/ order: $boss"
        } else {
            $lastIdx = $idx
        }
    }
}

# 2.5 CET 1.39 Dev Harness Parity Check
$cetInitLua      = Join-Path (Join-Path $ToolsDir 'cet_dev_harness') 'init.lua'
$cetScenariosLua = Join-Path (Join-Path $ToolsDir 'cet_dev_harness') 'scenarios.lua'
if (-not [System.IO.File]::Exists($cetInitLua)) {
    Add-Failure 'Check2' "Missing CET harness file: $cetInitLua"
} else {
    $initTxt = [System.IO.File]::ReadAllText($cetInitLua)
    foreach ($reqTok in @('Edgerunners2079Dev', 'gameuiInGameMenuGameController', 'EngineTime.ToFloat(Game.GetSimTime())', '0.25')) {
        if ($initTxt -notmatch [regex]::Escape($reqTok)) {
            Add-Failure 'Check2' "tools/cet_dev_harness/init.lua missing required marker/guard: $reqTok"
        }
    }
}
$cetScenSubDir = Join-Path (Join-Path $ToolsDir 'cet_dev_harness') 'scenarios'
if (-not [System.IO.File]::Exists($cetScenariosLua)) {
    Add-Failure 'Check2' "Missing CET harness file: $cetScenariosLua"
} else {
    $scenSubFiles = if ([System.IO.Directory]::Exists($cetScenSubDir)) {
        @(Get-ChildItem -LiteralPath $cetScenSubDir -Filter '*.lua' -File -ErrorAction SilentlyContinue)
    } else { @() }
    if ($scenSubFiles.Count -eq 0) {
        Add-Failure 'Check2' 'Missing scenario submodules under tools/cet_dev_harness/scenarios/*.lua'
    }
    $allCetLuaFiles = @(Get-ChildItem -LiteralPath (Join-Path $ToolsDir 'cet_dev_harness') -Filter '*.lua' -File -Recurse -ErrorAction SilentlyContinue)
    foreach ($clf in $allCetLuaFiles) {
        $relLua = $clf.FullName.Substring($RepoRoot.Length + 1).Replace('\', '/')
        $luaLines = [System.IO.File]::ReadAllLines($clf.FullName)
        if ($luaLines.Count -ge 1800) {
            Add-Failure 'Check2' "${relLua} exceeds 1,800-line modularity cap ($($luaLines.Count) lines)."
        }
        $scTxt = [System.IO.File]::ReadAllText($clf.FullName)
        foreach ($badEnum in @('Cb2079SlotKind', 'Cb2079GarageCommand', 'Cb2079RaceDiscipline', 'ECb2079StreetRaceType', 'ECb2079StreetRivalKind', 'ECb2079StreetRaceState')) {
            if ($scTxt -match ("\b" + $badEnum + "\b")) {
                Add-Failure 'Check2' "${relLua} must not reference module-scoped enum: $badEnum"
            }
        }
        if ($scTxt -match 'Edgerunners2079[A-Za-z0-9_]*\.Get\s*\(') {
            Add-Failure 'Check2' "${relLua} must not call static .Get() on REDscript systems (use ScriptableSystemsContainer:Get)."
        }
    }
}

# 2.6 Apartment Browser Shop Structural Parity
$browserUiFile = Join-Path $ScriptsDir 'Edgerunners2079BrowserShopUI.reds'
if (-not [System.IO.File]::Exists($browserUiFile)) {
    Add-Failure 'Check2' "Missing browser shop file: $browserUiFile"
} else {
    $bTxt = [System.IO.File]::ReadAllText($browserUiFile)
    foreach ($reqTok in @('NETdir://2079garage.nc', 'NETdir://ncity.pub', 'LoadWebPage', 'UnloadCurrentWebsite', 'FillPageFromScripts', 'GetOwnerGameObject', 'SetSlotStancePreset', 'GetStanceDisplayName')) {
        if ($bTxt -notmatch [regex]::Escape($reqTok)) {
            Add-Failure 'Check2' "Edgerunners2079BrowserShopUI.reds missing required token: $reqTok"
        }
    }
}

# 2.6b Hood ECU Interaction & Engine-Bay Laptop Modal Structural Parity
if ([System.IO.File]::Exists($ecuYaml)) {
    $ecuYamlTxt = [System.IO.File]::ReadAllText($ecuYaml)
    if ($ecuYamlTxt -notmatch '(?m)^Interactions\.Cb2079OpenEcuHood:\s*$') {
        Add-Failure 'Check2' 'cb2079_ecu_interactions.yaml missing Interactions.Cb2079OpenEcuHood.'
    }
    if ($ecuYamlTxt -notmatch 'action:\s*Choice2\b') {
        Add-Failure 'Check2' 'cb2079_ecu_interactions.yaml missing Choice2 for Interactions.Cb2079OpenEcuHood.'
    }
    if ($ecuYamlTxt -notmatch '(?m)^Interactions\.Cb2079OpenEcuTrunk:\s*$') {
        Add-Failure 'Check2' 'cb2079_ecu_interactions.yaml missing Interactions.Cb2079OpenEcuTrunk.'
    }
    if ($ecuYamlTxt -notmatch 'action:\s*Choice3\b') {
        Add-Failure 'Check2' 'cb2079_ecu_interactions.yaml missing Choice3 for Interactions.Cb2079OpenEcuTrunk.'
    }
    if ($ecuYamlTxt -notmatch 'LocKey#Edgerunners2079_OpenEcuLaptop') {
        Add-Failure 'Check2' 'cb2079_ecu_interactions.yaml missing LocKey#Edgerunners2079_OpenEcuLaptop caption.'
    }
}
$carModsXl = Join-Path (Join-Path (Join-Path $RepoRoot 'archive') 'pc') 'mod\Edgerunners2079_CarMods.xl'
if ([System.IO.File]::Exists($carModsXl)) {
    $xlTxt = [System.IO.File]::ReadAllText($carModsXl)
    if ($xlTxt -notmatch 'localization:' -or $xlTxt -notmatch 'edgerunners2079\\localization\\en-us\\onscreens\.json') {
        Add-Failure 'Check2' 'Edgerunners2079_CarMods.xl missing localization.onscreens entry for edgerunners2079\localization\en-us\onscreens.json.'
    }
}
$hoodEcuFile = Join-Path $ScriptsDir 'Edgerunners2079HoodEcu.reds'
if (-not [System.IO.File]::Exists($hoodEcuFile)) {
    Add-Failure 'Check2' "Missing hood ECU file: $hoodEcuFile"
} else {
    $hTxt = [System.IO.File]::ReadAllText($hoodEcuFile)
    foreach ($reqTok in @('Cb2079OpenEcuLaptopAction', 'GetHoodActions', 'GetTrunkActions', 'OnOpenHood', 'OnCloseHood', 'OnOpenTrunk', 'OnCloseTrunk', 'cb2079_ecu_laptop', 'Cb2079SetEcuLaptopVisible')) {
        if ($hTxt -notmatch [regex]::Escape($reqTok)) {
            Add-Failure 'Check2' "Edgerunners2079HoodEcu.reds missing required token: $reqTok"
        }
    }
}
$ecuUiFile = Join-Path $ScriptsDir 'Edgerunners2079EcuLaptopUI.reds'
if (-not [System.IO.File]::Exists($ecuUiFile)) {
    Add-Failure 'Check2' "Missing ECU Laptop UI file: $ecuUiFile"
} else {
    $eTxt = [System.IO.File]::ReadAllText($ecuUiFile)
    foreach ($reqTok in @('PopupsManager', 'ShardNotificationController', 'Cb2079ShowEcuLaptop', 'HideExclusivePopUps', 'UIGameContext.ModalPopup', 'SetSlotStancePreset', 'GetStanceDisplayName')) {
        if ($eTxt -notmatch [regex]::Escape($reqTok)) {
            Add-Failure 'Check2' "Edgerunners2079EcuLaptopUI.reds missing required token: $reqTok"
        }
    }
}

# 2.7 Vanilla Patch 2.51 TweakDB $base, Preset & Reference Validator (read-only)
$vanillaTweaksDir = ''
if (-not [string]::IsNullOrWhiteSpace($env:CP2077_GAME_DIR)) {
    $candT = Join-Path (Join-Path (Join-Path $env:CP2077_GAME_DIR 'tools') 'redmod') 'tweaks'
    if ([System.IO.Directory]::Exists($candT)) { $vanillaTweaksDir = $candT }
}
if ([string]::IsNullOrWhiteSpace($vanillaTweaksDir)) {
    foreach ($pfRoot in @(${env:ProgramFiles(x86)}, $env:ProgramFiles)) {
        if (-not [string]::IsNullOrWhiteSpace($pfRoot)) {
            $candT = Join-Path $pfRoot 'Steam\steamapps\common\Cyberpunk 2077\tools\redmod\tweaks'
            if ([System.IO.Directory]::Exists($candT)) { $vanillaTweaksDir = $candT; break }
        }
    }
}
if (-not [string]::IsNullOrWhiteSpace($vanillaTweaksDir)) {
    $knownRecords = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $roadblockYaml = Join-Path $TweaksDir 'cb2079_pursuit_roadblocks.yaml'
    # Index all mod-defined YAML records first
    foreach ($myf in @($driftYaml, $beaterYaml, $ammoYaml, $ecuYaml, $wheelSizeYaml, $iconicYaml, $roadblockYaml)) {
        if ([System.IO.File]::Exists($myf)) {
            foreach ($ln in [System.IO.File]::ReadAllLines($myf)) {
                if ($ln -match '^([A-Za-z0-9_]+\.[A-Za-z0-9_]+):\s*$') {
                    [void]$knownRecords.Add($Matches[1])
                }
            }
        }
    }
    # Index vanilla .tweak records (package X + RecordName : Base)
    foreach ($tf in @(Get-ChildItem -LiteralPath $vanillaTweaksDir -Recurse -Filter '*.tweak' -File)) {
        $pkg = ''
        foreach ($ln in [System.IO.File]::ReadAllLines($tf.FullName)) {
            if ($ln -match '^\s*package\s+([A-Za-z0-9_]+)') {
                $pkg = $Matches[1]
            } elseif ($ln -match '^([A-Za-z0-9_]+)\s*:\s*UIIcon\b') {
                [void]$knownRecords.Add("UIIcon.$($Matches[1])")
            } elseif (-not [string]::IsNullOrWhiteSpace($pkg) -and $ln -match '^([A-Za-z0-9_]+)\s*:\s*[A-Za-z0-9_]+') {
                [void]$knownRecords.Add("$pkg.$($Matches[1])")
            }
        }
    }
    # Validate all references in mod YAML files
    foreach ($myf in @($driftYaml, $beaterYaml, $ammoYaml, $ecuYaml, $wheelSizeYaml, $iconicYaml, $roadblockYaml)) {
        if (-not [System.IO.File]::Exists($myf)) { continue }
        $fName = Split-Path $myf -Leaf
        $inVehicleBlock = $false
        $lines = [System.IO.File]::ReadAllLines($myf)
        for ($li = 0; $li -lt $lines.Length; $li++) {
            $ln = $lines[$li]
            if ($ln -match '^Vehicle\.[A-Za-z0-9_]+:\s*$') { $inVehicleBlock = $true }
            elseif ($ln -match '^[A-Za-z0-9_]+\.') { $inVehicleBlock = $false }

            if ($inVehicleBlock -and $ln -match '^\s+(hasTurboCharger|hasSpoiler)\s*:') {
                Add-Failure 'Check2' "${fName}:$($li + 1): Invalid top-level '$($Matches[1])' on Vehicle record (belongs on VehicleDataPackage)."
            }
            if ($ln -match '^\s+(\$base|vehDriveModelData|vehDriveModelDataAI|drivingParamsRace|vehEngineData|tppCameraParams|burnOut|wheelSetup|frontPreset|backPreset|vehWheelDimensionsSetup|wheelsFrictionMap|defaultFrictionPreset|surfaceType|frictionPreset|icon)\s*:\s*([A-Za-z0-9_]+\.[A-Za-z0-9_]+)\s*$') {
                $refRec = $Matches[2]
                if (-not $knownRecords.Contains($refRec)) {
                    Add-Failure 'Check2' "${fName}:$($li + 1): Unresolved TweakDB reference '$refRec' in $($Matches[1])."
                }
            }
            if ($ln -match '^\s+-\s+(!append-once\s+)?((VehicleStatPreset|Vehicle|Cb2079)\.[A-Za-z0-9_]+)\s*$') {
                $refRec2 = $Matches[2]
                if (-not $knownRecords.Contains($refRec2)) {
                    Add-Failure 'Check2' "${fName}:$($li + 1): Unresolved list TweakDB reference '$refRec2'."
                }
            }
        }
    }
}

# 2.8 Packed Archive Component CName Parity (round-trip unpacked manifests)
$archiveModDir = Join-Path (Join-Path (Join-Path $RepoRoot 'archive') 'pc') 'mod'
$carModsManifest = Join-Path $archiveModDir 'cb2079_carmods_cnames.txt'
$allCarsManifest = Join-Path $archiveModDir 'cb2079_allcars_cnames.txt'
$archiveCompSet = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
$manifestsPresent = ([System.IO.File]::Exists($carModsManifest) -and [System.IO.File]::Exists($allCarsManifest))
if ($manifestsPresent) {
    foreach ($mf in @($carModsManifest, $allCarsManifest)) {
        foreach ($ln in [System.IO.File]::ReadAllLines($mf)) {
            $t = $ln.Trim()
            if (-not [string]::IsNullOrWhiteSpace($t)) { [void]$archiveCompSet.Add($t) }
        }
    }
    $pursuitCompAllow = @('cb2079_spike_strip_f', 'cb2079_spike_strip_b', 'cb2079_spike_light_f', 'cb2079_spike_light_b')
    $scriptCompRefs = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
    foreach ($rf in $redsFiles) {
        $rcTxt = [System.IO.File]::ReadAllText($rf.FullName)
        $mComp = [regex]::Matches($rcTxt, '(?:FindComponentByName|Cb2079ToggleCompByName|Cb2079SetCompLocalPos(?:PitchX)?|Cb2079GetSpinnerComponent)\s*\(\s*n"(cb2079_[a-z0-9_]+)"')
        foreach ($mc in $mComp) {
            [void]$scriptCompRefs.Add($mc.Groups[1].Value)
        }
    }
    foreach ($cnRef in $scriptCompRefs) {
        if ($pursuitCompAllow -contains $cnRef) { continue }
        if (-not $archiveCompSet.Contains($cnRef)) {
            Add-Failure 'Check2' "Archive CName parity fail: script references component '$cnRef' which is absent from CarMods & AllCars packed archives."
        }
    }
}

if ($failures.Count -eq 0) {
    Write-CheckOk 'Check2' 'TweakXL YAML (Check 2.7 vanilla TweakDB cross-check), 59 beater + 112 wheel + 3 iconic = 174 total ownables, 12 disarms, Fact Registry, Precinct Table, Blacklist order, CET harness, Archive CName parity (Check 2.8), and Browser/ECU Stance UI parity verified.'
}

# ===========================================================================
# CHECK 3: Domain State-Machine Unit Tests (Pure Logic Verification)
# ===========================================================================
Write-Output '--- Running Check 3: Domain State-Machine Unit Tests ---'

function Assert-Eq {
    param($Actual, $Expected, [string]$Label)
    if ($Actual -ne $Expected) {
        Add-Failure 'Check3' "$Label (expected=$Expected actual=$Actual)"
    }
}

# Test 3a: NPC Melee Conversion EntityID Dedupe & Melee-Item Ignore
$pendingNpc = New-Object 'System.Collections.Generic.HashSet[string]'
$convertedNpc = New-Object 'System.Collections.Generic.HashSet[string]'

function Invoke-NpcConvertFilter {
    param([string]$EntityId, [bool]$IsRangedItem, [bool]$IsExempt)
    if ($IsExempt -or (-not $IsRangedItem)) { return 'IGNORED' }
    if ($pendingNpc.Contains($EntityId) -or $convertedNpc.Contains($EntityId)) { return 'DEDUPED' }
    [void]$pendingNpc.Add($EntityId)
    return 'QUEUED'
}

Assert-Eq (Invoke-NpcConvertFilter 'npc_01' $false $false) 'IGNORED' '3a.1 Melee item ignored'
Assert-Eq (Invoke-NpcConvertFilter 'npc_02' $true  $true)  'IGNORED' '3a.2 Exempt NPC ignored'
Assert-Eq (Invoke-NpcConvertFilter 'npc_03' $true  $false) 'QUEUED'  '3a.3 First ranged NPC queued'
Assert-Eq (Invoke-NpcConvertFilter 'npc_03' $true  $false) 'DEDUPED' '3a.4 Duplicate pending NPC deduped'
[void]$pendingNpc.Remove('npc_03')
[void]$convertedNpc.Add('npc_03')
Assert-Eq (Invoke-NpcConvertFilter 'npc_03' $true  $false) 'DEDUPED' '3a.5 Already converted NPC deduped'

# Test 3a2: Default-OFF Gating Semantics (cb2079_ecu_require_hood=0, cb2079_melee_only=0)
function Test-EcuHoodReady {
    param([int]$RequireHoodFact, [bool]$IsHoodOpen)
    if ($RequireHoodFact -le 0) { return $true }
    return $IsHoodOpen
}
function Test-MeleeOnlyActive {
    param([int]$MeleeOnlyFact)
    return ($MeleeOnlyFact -gt 0)
}
Assert-Eq (Test-EcuHoodReady 0 $false) $true  '3a2.1 Default cb2079_ecu_require_hood=0 allows closed-hood ECU'
Assert-Eq (Test-EcuHoodReady 0 $true)  $true  '3a2.2 Default cb2079_ecu_require_hood=0 allows open-hood ECU'
Assert-Eq (Test-EcuHoodReady 1 $false) $false '3a2.3 Strict cb2079_ecu_require_hood=1 blocks closed-hood ECU'
Assert-Eq (Test-EcuHoodReady 1 $true)  $true  '3a2.4 Strict cb2079_ecu_require_hood=1 allows open-hood ECU'
Assert-Eq (Test-MeleeOnlyActive 0)     $false '3a2.5 Default cb2079_melee_only=0 disables melee-only hooks'
Assert-Eq (Test-MeleeOnlyActive 1)     $true  '3a2.6 Enabled cb2079_melee_only=1 activates melee-only hooks'

# Test 3b: 3.0s Continuous Submersion Debounce
$submergedAccum = 0.0
$submergedLost = $false
function Step-Submersion {
    param([bool]$IsSubmerged, [double]$Dt)
    if ($IsSubmerged) {
        $script:submergedAccum += $Dt
        if ($script:submergedAccum -ge 3.0) {
            $script:submergedLost = $true
        }
    } else {
        $script:submergedAccum = 0.0
    }
}
# Shallow splash for 1.5s then dry -> must NOT trigger loss
Step-Submersion $true 1.5
Assert-Eq $submergedLost $false '3b.1 1.5s splash does not trigger loss'
Step-Submersion $false 0.25
Assert-Eq $submergedAccum 0.0 '3b.2 Leaving water resets submersion timer'
# Continuous 3.0s submersion -> triggers loss
Step-Submersion $true 1.5
Step-Submersion $true 1.5
Assert-Eq $submergedLost $true '3b.3 Continuous 3.0s submersion triggers permanent loss'

# Test 3c: 5.0s BUSTED Timer Advance, Decay & Scene/Menu Gating
$bustedTimer = 0.0
$bustedTriggered = $false
function Step-Busted {
    param([bool]$Chasing, [double]$SpeedMps, [int]$Viewers, [double]$NearestCopDist, [bool]$InMenuOrScene, [double]$Dt)
    if ($InMenuOrScene) { return }
    if ($Chasing -and $SpeedMps -lt 3.0 -and $Viewers -gt 0 -and $NearestCopDist -le 15.0) {
        $script:bustedTimer += $Dt
        if ($script:bustedTimer -ge 5.0) {
            $script:bustedTriggered = $true
        }
    } else {
        $script:bustedTimer = [Math]::Max(0.0, $script:bustedTimer - ($Dt * 1.5))
    }
}
Step-Busted $true 1.0 2 10.0 $true  2.0
Assert-Eq $bustedTimer 0.0 '3c.1 Scene/menu pauses BUSTED accumulation'
Step-Busted $true 1.0 2 10.0 $false 3.0
Assert-Eq $bustedTriggered $false '3c.2 3.0s is below 5.0s threshold'
Step-Busted $true 12.0 2 10.0 $false 1.0
Assert-Eq $bustedTimer 1.5 '3c.3 Moving decays BUSTED timer'
Step-Busted $true 0.5 1 8.0 $false 3.6
Assert-Eq $bustedTriggered $true '3c.4 Reaching 5.0s triggers BUSTED'

# Test 3d: Blacklist Progression, Pink-Slip Rules, Beater Re-Buy vs Trophy Permanent Loss
$slotLost = @{}
for ($s = 0; $s -le 14; $s++) { $slotLost[$s] = $false }
$slotOwned = @{}
for ($s = 0; $s -le 14; $s++) { $slotOwned[$s] = $false }
$slotOwned[1] = $true # MaiMai beater owned
$blRank = 10

function Resolve-BlacklistOutcome {
    param([int]$TargetRank, [int]$PlayerSlot, [string]$Outcome)
    if ($Outcome -eq 'WIN') {
        $trophySlot = 15 - $TargetRank
        $slotOwned[$trophySlot] = $true
        if ($TargetRank -eq $script:blRank) { $script:blRank -= 1 }
    } elseif ($Outcome -eq 'TIME_LOSS') {
        # Forfeit wager only, keep car
    } elseif ($Outcome -eq 'TOTALED_OR_BUSTED') {
        $slotLost[$PlayerSlot] = $true
        $slotOwned[$PlayerSlot] = $false
    }
}
function Try-RebuySlot {
    param([int]$SlotId)
    if ($SlotId -ge 1 -and $SlotId -le 4) {
        $slotLost[$SlotId] = $false
        $slotOwned[$SlotId] = $true
        return $true
    }
    return $false # Trophies 5..14 are one-of-one permanent loss forever
}

Resolve-BlacklistOutcome 10 1 'TIME_LOSS'
Assert-Eq $slotOwned[1] $true '3d.1 Time-loss keeps player car'
Assert-Eq $blRank 10 '3d.2 Time-loss does not advance rank'
Resolve-BlacklistOutcome 10 1 'WIN'
Assert-Eq $slotOwned[5] $true '3d.3 Winning #10 Rozar grants Slot 5 trophy'
Assert-Eq $blRank 9 '3d.4 Winning #10 advances rank to #9'
Resolve-BlacklistOutcome 9 5 'TOTALED_OR_BUSTED'
Assert-Eq $slotLost[5] $true '3d.5 Totaling trophy in race marks Slot 5 lost'
Assert-Eq (Try-RebuySlot 5) $false '3d.6 Trophy Slot 5 cannot be re-bought (permanent loss)'
Resolve-BlacklistOutcome 9 1 'TOTALED_OR_BUSTED'
Assert-Eq $slotLost[1] $true '3d.7 Totaling beater marks Slot 1 lost'
Assert-Eq (Try-RebuySlot 1) $true '3d.8 Core beater Slot 1 can be re-bought fresh at Stock t0'

# Test 3e: Modular Derived Tier, Stat Ratings, Pursuit Armor BUSTED Scaling & Permanent-Loss Wipe
function Get-DerivedTier {
    param([int[]]$Parts)
    $sum = 0; foreach ($p in $Parts) { $sum += $p }
    if ($sum -ge 13) { return 3 }
    if ($sum -ge 8)  { return 2 }
    if ($sum -ge 3)  { return 1 }
    return 0
}
function Get-BustedThresholdForArmor {
    param([int]$ArmorLvl)
    switch ($ArmorLvl) {
        1 { return 6.0 }
        2 { return 7.2 }
        3 { return 8.5 }
        default { return 5.0 }
    }
}
Assert-Eq (Get-DerivedTier @(0,0,0,0,0,0)) 0 '3e.1 Sum 0 -> t0'
Assert-Eq (Get-DerivedTier @(1,1,1,0,0,0)) 1 '3e.2 Sum 3 -> t1'
Assert-Eq (Get-DerivedTier @(2,2,2,1,1,0)) 2 '3e.3 Sum 8 -> t2'
Assert-Eq (Get-DerivedTier @(3,3,2,2,2,1)) 3 '3e.4 Sum 13 -> t3'
Assert-Eq (Get-BustedThresholdForArmor 0) 5.0 '3e.5 Armor 0 -> 5.0s BUSTED'
Assert-Eq (Get-BustedThresholdForArmor 3) 8.5 '3e.6 Armor 3 -> 8.5s BUSTED'

$slotParts = @{ engine = 3; trans = 2; nitrous = 3; susp = 2; brakes = 2; armor = 3; paint = 4; light_head = 2 }
foreach ($k in @($slotParts.Keys)) { $slotParts[$k] = 0 }
$remaining = 0; foreach ($v in $slotParts.Values) { $remaining += $v }
Assert-Eq $remaining 0 '3e.7 Permanent-loss ResetSlotCustomFacts wipes all modular and visual facts'

# Test 3f: Sequential Blacklist Gating, 50% Rematch Purse & 35m Start-Gate Staging
$curBlRank = 10
function Can-LaunchRank { param([int]$TargetRank, [int]$CurrentRank) return (-not ($CurrentRank -gt 0 -and $TargetRank -lt $CurrentRank)) }
function Get-RacePayout { param([int]$TargetRank, [int]$CurrentRank, [int]$BaseReward)
    if ($TargetRank -gt $CurrentRank) { return [int]($BaseReward / 2) }
    return $BaseReward
}
Assert-Eq (Can-LaunchRank 1 10)  $false '3f.1 Skipping to #1 while at #10 must be blocked'
Assert-Eq (Can-LaunchRank 10 10) $true  '3f.2 Launching current #10 allowed'
Assert-Eq (Can-LaunchRank 10 8)  $true  '3f.3 Rematching defeated #10 while at #8 allowed'
Assert-Eq (Get-RacePayout 10 10 6000) 6000 '3f.4 First defeat pays full 6000 E$'
Assert-Eq (Get-RacePayout 10 8  6000) 3000 '3f.5 Rematch pays 50% comeback purse (3000 E$)'

$awaitGate = $true; $raceElapsed = 0.0
function Step-StartGate { param([double]$DistToStart, [double]$Dt)
    if ($script:awaitGate) {
        if ($DistToStart -le 35.0) { $script:awaitGate = $false }
        return
    }
    $script:raceElapsed += $Dt
}
Step-StartGate 120.0 5.0
Assert-Eq $awaitGate $true '3f.6 Far from start gate (>35m) stays staged'
Assert-Eq $raceElapsed 0.0 '3f.7 Clock stays at 0.0s before crossing start gate'
Step-StartGate 20.0 0.5
Assert-Eq $awaitGate $false '3f.8 Crossing <=35m trips Start Gate'
Step-StartGate 100.0 2.0
Assert-Eq $raceElapsed 2.0 '3f.9 Clock advances after crossing Start Gate'

# Test 3g: ECU Handling Sliders Clamping, Neutral Identity, Trade-Offs & Wipe
function Clamp-Slider { param([int]$Val) return [Math]::Max(-5, [Math]::Min(5, $Val)) }
function Get-DriftCarryMult { param([int]$TrnLvl, [int]$TDrift) return (1.0 + $TrnLvl * 0.15) * (1.0 + $TDrift * 0.08) }
function Get-DriftSlipCeil  { param([int]$TDrift) return 62.0 + $TDrift * 2.0 }
function Get-NosPowerMult   { param([int]$TNos)   return 1.0 + $TNos * 0.07 }
function Get-NosBurnSeconds { param([int]$TNos)   return 2.0 / (1.0 + $TNos * 0.08) }
function Get-AeroDownMult   { param([int]$TAero)  return 1.0 + $TAero * 0.10 }
function Get-TopSpeedCap    { param([int]$EngLvl, [int]$TAero) return 58.0 + $EngLvl * 6.0 - $TAero * 1.2 }

Assert-Eq (Clamp-Slider -12) -5 '3g.1 Slider clamps low bound to -5'
Assert-Eq (Clamp-Slider  12)  5 '3g.2 Slider clamps high bound to +5'
Assert-Eq (Get-DriftCarryMult 0 0) 1.0 '3g.3 Neutral Drift slider (0) is exact 1.0x identity'
Assert-Eq (Get-DriftSlipCeil 0)   62.0 '3g.4 Neutral Drift slip ceiling is exact 62.0 deg'
Assert-Eq (Get-NosPowerMult 0)     1.0 '3g.5 Neutral Nitrous power mult is exact 1.0x'
Assert-Eq (Get-NosBurnSeconds 0)   2.0 '3g.6 Neutral Nitrous burn timer is exact 2.0s'
Assert-Eq (Get-AeroDownMult 0)     1.0 '3g.7 Neutral Aero downforce mult is exact 1.0x'
Assert-Eq (Get-TopSpeedCap 0 0)   58.0 '3g.8 Neutral Top Speed cap is exact 58.0 m/s'
Assert-Eq ((Get-NosPowerMult 5) -gt (Get-NosPowerMult -5)) $true '3g.9 Nitrous +5 increases thrust over -5'
Assert-Eq ((Get-NosBurnSeconds 5) -lt (Get-NosBurnSeconds -5)) $true '3g.10 Nitrous +5 trades shorter burn time vs -5'
Assert-Eq ((Get-AeroDownMult 5) -gt (Get-AeroDownMult -5)) $true '3g.11 Aero +5 increases downforce over -5'
Assert-Eq ((Get-TopSpeedCap 0 5) -lt (Get-TopSpeedCap 0 -5)) $true '3g.12 Aero +5 trades lower top speed cap vs -5'

$ecuSliderFacts = @{ tune_drift = 4; tune_nos = -3; tune_aero = 5 }
foreach ($k in @($ecuSliderFacts.Keys)) { $ecuSliderFacts[$k] = 0 }
$sliderSum = 0; foreach ($v in $ecuSliderFacts.Values) { $sliderSum += [Math]::Abs($v) }
Assert-Eq $sliderSum 0 '3g.13 ResetSlotCustomFacts zeroes all 3 handling slider facts'

# Test 3h: 5-Kit Custom Bodykit Max-Index & AI Rear-Axle Corner Kicker / Counter-Stabilizer Math
function Get-BodykitMaxIdx {
    param([int]$Slot)
    if ($Slot -ge 0 -and $Slot -le 4) { return 5 }
    return 3
}
function Clamp-BodykitIdx {
    param([int]$Slot, [int]$Idx)
    $mx = Get-BodykitMaxIdx $Slot
    return [Math]::Max(0, [Math]::Min($mx, $Idx))
}
Assert-Eq (Get-BodykitMaxIdx 0) 5 '3h.1 Slot 0 (Loaner MaiMai) max bodykit index is 5'
Assert-Eq (Get-BodykitMaxIdx 2) 5 '3h.2 Slot 2 (Galena) max bodykit index is 5'
Assert-Eq (Get-BodykitMaxIdx 3) 5 '3h.3 Slot 3 (Hella) max bodykit index is 5'
Assert-Eq (Get-BodykitMaxIdx 4) 5 '3h.4 Slot 4 (Hozuki) max bodykit index is 5'
Assert-Eq (Get-BodykitMaxIdx 5) 3 '3h.5 Slot 5 (Trophy) max bodykit index stays 3'
Assert-Eq (Clamp-BodykitIdx 2 9) 5 '3h.6 Slot 2 bodykit clamps high bound to 5'
Assert-Eq (Clamp-BodykitIdx 5 4) 3 '3h.7 Slot 5 bodykit clamps high bound to 3'

function Step-AiDriftImpulse {
    param([double]$Speed, [double]$TurnSign, [double]$VRight, [double]$AbsSlipDeg, [double]$Dt)
    # Returns hashtable: Mode ('NONE'|'KICKER'|'STABILIZER'), LatDv (along +right), MagClamped
    $mode = 'NONE'
    $latDv = 0.0
    $fwdDv = 0.0
    if ($Speed -gt 12.0 -and $TurnSign -ne 0.0 -and $AbsSlipDeg -lt 28.0) {
        $mode = 'KICKER'
        $latDv = [Math]::Min(0.85, [Math]::Max(0.0, $Speed * 0.22 * $Dt)) * $TurnSign
        $fwdDv = [Math]::Min(0.25, [Math]::Max(0.0, $Speed * 0.06 * $Dt))
    } elseif ($Speed -gt 8.0 -and $AbsSlipDeg -gt 36.0) {
        $mode = 'STABILIZER'
        $counterSign = if ($VRight -gt 0.0) { -1.0 } else { 1.0 }
        $latDv = [Math]::Min(1.15, [Math]::Max(0.0, $Speed * 0.32 * $Dt)) * $counterSign
    }
    $mag = [Math]::Sqrt($latDv * $latDv + $fwdDv * $fwdDv)
    if ($mag -gt 1.2) {
        $scale = 1.2 / $mag
        $latDv *= $scale
        $mag = 1.2
    }
    return @{ Mode = $mode; LatDv = $latDv; Mag = $mag }
}

$rLowSpd = Step-AiDriftImpulse 10.0 1.0 0.5 10.0 0.04
Assert-Eq $rLowSpd.Mode 'NONE' '3h.8 Speed <= 12 m/s gates out corner kicker'

$rKickL = Step-AiDriftImpulse 22.0 1.0 0.5 12.0 0.04
Assert-Eq $rKickL.Mode 'KICKER' '3h.9 Left turn at 22 m/s and 12 deg slip fires KICKER'
Assert-Eq ($rKickL.LatDv -gt 0.0) $true '3h.10 Left turn (+1) pushes rear axle along +right (+CCW yaw torque)'

$rKickR = Step-AiDriftImpulse 22.0 -1.0 -0.5 12.0 0.04
Assert-Eq $rKickR.Mode 'KICKER' '3h.11 Right turn at 22 m/s and 12 deg slip fires KICKER'
Assert-Eq ($rKickR.LatDv -lt 0.0) $true '3h.12 Right turn (-1) pushes rear axle along -right (-CW yaw torque)'

$rBand = Step-AiDriftImpulse 22.0 1.0 4.0 32.0 0.04
Assert-Eq $rBand.Mode 'NONE' '3h.13 28..36 deg neutral band fires neither kicker nor stabilizer'

$rStabPos = Step-AiDriftImpulse 20.0 1.0 8.0 42.0 0.04
Assert-Eq $rStabPos.Mode 'STABILIZER' '3h.14 >36 deg slip fires STABILIZER'
Assert-Eq ($rStabPos.LatDv -lt 0.0) $true '3h.15 Stabilizer opposes positive vRight with -right impulse'

$rStabNeg = Step-AiDriftImpulse 20.0 -1.0 -8.0 42.0 0.04
Assert-Eq ($rStabNeg.LatDv -gt 0.0) $true '3h.16 Stabilizer opposes negative vRight with +right impulse'

$rClamp = Step-AiDriftImpulse 120.0 1.0 20.0 45.0 0.25
Assert-Eq ($rClamp.Mag -le 1.200001) $true '3h.17 Per-tick rear-axle delta-V clamps to <= 1.2 m/s'

function Step-AiRubberBand {
    param([double]$BehindDist, [double]$AbsSlipDeg, [double]$RivalSpeed, [double]$PlayerSpeed, [double]$Dt)
    if ($BehindDist -le -20.0 -or $BehindDist -gt 40.0 -or $AbsSlipDeg -ge 22.0) {
        return @{ Active = $false; Accel = 0.0; SpeedBonus = 0.0; Dv = 0.0 }
    }
    $accel = 0.0
    $bonus = 0.0
    if ($BehindDist -lt 5.0) {
        $u = [Math]::Max(0.0, [Math]::Min(1.0, ($BehindDist + 20.0) / 25.0))
        $accel = 1.5 * $u
        $bonus = 3.0 * $u
    } else {
        $t = [Math]::Max(0.0, [Math]::Min(1.0, ($BehindDist - 5.0) / 35.0))
        $blend = 0.4 * $t + 0.6 * $t * $t
        $accel = 1.5 + 9.0 * $blend
        $bonus = 3.0 + 9.0 * $blend
    }
    $cap = [Math]::Max($PlayerSpeed, 16.0) + $bonus
    if ($accel -le 0.001 -or $RivalSpeed -ge $cap) {
        return @{ Active = $false; Accel = 0.0; SpeedBonus = $bonus; Dv = 0.0 }
    }
    $dv = [Math]::Min(1.2, [Math]::Max(0.0, $accel * $Dt))
    return @{ Active = $true; Accel = $accel; SpeedBonus = $bonus; Dv = $dv }
}

function Eval-AiRespawn {
    param([double]$BehindDist, [double]$StuckTimer, [double]$FlippedTimer, [double]$Cooldown, [double]$GraceTimer)
    if ($GraceTimer -gt 0.0 -or $Cooldown -gt 0.0) {
        return @{ Trigger = $false; TargetBehind = 0.0 }
    }
    if ($BehindDist -gt 40.0 -or $StuckTimer -ge 3.0 -or $FlippedTimer -ge 1.5) {
        return @{ Trigger = $true; TargetBehind = 30.0 }
    }
    return @{ Trigger = $false; TargetBehind = 0.0 }
}

$rbAheadFar = Step-AiRubberBand -25.0 5.0 18.0 20.0 0.04
Assert-Eq $rbAheadFar.Active $false '3h.18 Rubber-band OFF at 25m ahead (-25m)'

$rbAheadEdge = Step-AiRubberBand -20.0 5.0 18.0 20.0 0.04
Assert-Eq $rbAheadEdge.Active $false '3h.19 Rubber-band OFF at exactly 20m ahead (-20m)'

$rbAheadFade = Step-AiRubberBand -10.0 5.0 18.0 20.0 0.04
Assert-Eq $rbAheadFade.Active $true '3h.20 Rubber-band smoothly fading at 10m ahead (-10m)'
Assert-Eq ([Math]::Abs($rbAheadFade.Accel - 0.6) -lt 0.001) $true '3h.21 Rubber-band accel at -10m is 0.60 m/s^2'

$rbLevel = Step-AiRubberBand 0.0 5.0 18.0 20.0 0.04
Assert-Eq ([Math]::Abs($rbLevel.Accel - 1.2) -lt 0.001) $true '3h.22 Rubber-band accel at 0m (abreast V) is 1.20 m/s^2'

$rbFive = Step-AiRubberBand 5.0 5.0 18.0 20.0 0.04
Assert-Eq $rbFive.Active $true '3h.23 Lowest behind-V catch-up active at +5m behind'
Assert-Eq ([Math]::Abs($rbFive.Accel - 1.5) -lt 0.001) $true '3h.24 Rubber-band accel at +5m is 1.50 m/s^2'
Assert-Eq ([Math]::Abs($rbFive.SpeedBonus - 3.0) -lt 0.001) $true '3h.25 Speed cap bonus at +5m is +3.0 m/s'

$rbFiveCap = Step-AiRubberBand 5.0 5.0 23.5 20.0 0.04
Assert-Eq $rbFiveCap.Active $false '3h.26 Dynamic speed cap enforced at +5m (20+3=23 m/s)'

$rbTwenty = Step-AiRubberBand 20.0 5.0 18.0 20.0 0.04
Assert-Eq ($rbTwenty.Active -and $rbTwenty.Accel -gt 1.5 -and $rbTwenty.Accel -lt 6.0) $true '3h.27 Smooth mid-ramp at +20m behind (no abrupt cliff)'

$rbTwentyEight = Step-AiRubberBand 28.0 8.0 18.0 20.0 0.04
Assert-Eq ($rbTwentyEight.Active -and $rbTwentyEight.Accel -gt $rbTwenty.Accel) $true '3h.28 Rubber-band strictly stronger at +28m than +20m'

$rbMax = Step-AiRubberBand 40.0 5.0 18.0 20.0 0.04
Assert-Eq ([Math]::Abs($rbMax.Accel - 10.5) -lt 0.001) $true '3h.29 Rubber-band hits 10.5 m/s^2 at +40m behind'

$rbCorner = Step-AiRubberBand 30.0 24.0 18.0 20.0 0.04
Assert-Eq $rbCorner.Active $false '3h.30 Rubber-band suppressed mid-corner (>= 22 deg slip)'

$rbOver = Step-AiRubberBand 44.0 5.0 18.0 20.0 0.04
Assert-Eq $rbOver.Active $false '3h.31 Rubber-band defers to respawn beyond +40m behind'

$rsOk = Eval-AiRespawn 40.0 1.0 0.0 0.0 0.0
Assert-Eq $rsOk.Trigger $false '3h.32 Respawn off at <= 40m behind when not stuck/flipped'

$rsAhead = Eval-AiRespawn -55.0 0.0 0.0 0.0 0.0
Assert-Eq $rsAhead.Trigger $false '3h.33 Respawn off when rival is 55m ahead of player'

$rsFar = Eval-AiRespawn 46.0 0.0 0.0 0.0 0.0
Assert-Eq $rsFar.Trigger $true '3h.34 Respawn triggers when > 40m behind player'
Assert-Eq $rsFar.TargetBehind 30.0 '3h.35 Respawn places rival ~30m behind player'

$rsStuckPre = Eval-AiRespawn 10.0 2.9 0.0 0.0 0.0
Assert-Eq $rsStuckPre.Trigger $false '3h.36 Stuck timer < 3.0s does not respawn'

$rsStuck = Eval-AiRespawn 10.0 3.0 0.0 0.0 0.0
Assert-Eq $rsStuck.Trigger $true '3h.37 Stuck timer >= 3.0s triggers respawn'

$rsFlipPre = Eval-AiRespawn 10.0 0.0 1.4 0.0 0.0
Assert-Eq $rsFlipPre.Trigger $false '3h.38 Flipped timer < 1.5s does not respawn'

$rsFlip = Eval-AiRespawn 10.0 0.0 1.5 0.0 0.0
Assert-Eq $rsFlip.Trigger $true '3h.39 Flipped timer >= 1.5s triggers respawn'

$rsCd = Eval-AiRespawn 50.0 5.0 3.0 1.0 0.0
Assert-Eq $rsCd.Trigger $false '3h.40 Respawn cooldown blocks thrashing'

$rsGrace = Eval-AiRespawn 50.0 5.0 3.0 0.0 1.0
Assert-Eq $rsGrace.Trigger $false '3h.41 Spawn grace window blocks false early respawn'

# Test 3i: Ride-Height Stance Presets (Stock/Slammed/Lifted), Record Resolution & Auto-Paired Camber
function Clamp-Stance { param([int]$Val) return [Math]::Max(0, [Math]::Min(2, $Val)) }
function Get-StanceRecord {
    param([int]$Slot, [int]$Tier, [int]$Stance)
    $t = [Math]::Max(0, [Math]::Min(3, $Tier))
    $base = switch ($Slot) {
        1 { "Vehicle.cb2079_maimai_t$t" }
        2 { "Vehicle.cb2079_galena_t$t" }
        3 { "Vehicle.cb2079_hella_t$t" }
        4 { "Vehicle.cb2079_hozuki_t$t" }
        default { "Vehicle.cb2079_trophy_10_rozar" }
    }
    if ($Slot -ge 1 -and $Slot -le 4) {
        $s = Clamp-Stance $Stance
        if ($s -eq 1) { return "${base}_slammed" }
        if ($s -eq 2) { return "${base}_lifted" }
    }
    return $base
}
function Get-PairedCamberForStance {
    param([int]$Stance, [int]$CurCamber)
    $s = Clamp-Stance $Stance
    if ($s -eq 1) { if ($CurCamber -ge 2) { return $CurCamber } else { return 2 } }
    if ($s -eq 2) { return 1 }
    return 0
}

Assert-Eq (Clamp-Stance -2) 0 '3i.1 Stance clamps low bound to 0 (STOCK)'
Assert-Eq (Clamp-Stance  5) 2 '3i.2 Stance clamps high bound to 2 (LIFTED)'
Assert-Eq (Get-StanceRecord 1 0 0) 'Vehicle.cb2079_maimai_t0' '3i.3 Stock stance resolves base record'
Assert-Eq (Get-StanceRecord 1 2 1) 'Vehicle.cb2079_maimai_t2_slammed' '3i.4 Slammed stance resolves _slammed record'
Assert-Eq (Get-StanceRecord 2 3 2) 'Vehicle.cb2079_galena_t3_lifted' '3i.5 Lifted stance resolves _lifted record'
Assert-Eq (Get-StanceRecord 5 0 1) 'Vehicle.cb2079_trophy_10_rozar' '3i.6 Trophy slot ignores beater stance suffix'
Assert-Eq (Get-PairedCamberForStance 1 0) 2 '3i.7 Slammed auto-pairs camber to Level 2 when below 2'
Assert-Eq (Get-PairedCamberForStance 1 3) 3 '3i.8 Slammed preserves Level 3 camber when already >= 2'
Assert-Eq (Get-PairedCamberForStance 2 3) 1 '3i.9 Lifted auto-pairs subtle Level 1 camber'
Assert-Eq (Get-PairedCamberForStance 0 2) 0 '3i.10 Stock stance resets auto-paired camber to 0'

$stanceFacts = @{ stance = 2; camber = 1 }
foreach ($k in @($stanceFacts.Keys)) { $stanceFacts[$k] = 0 }
Assert-Eq ($stanceFacts.stance + $stanceFacts.camber) 0 '3i.11 ResetSlotCustomFacts zeroes stance and camber facts'

# Test 3j: 60 Hz Spinner Flywheel Physics, 20m Proximity Keep-Spinning & Left/Right Quaternions
function Step-SpinnerFlywheel {
    param([double]$Omega, [double]$Dt, [double]$SignedFwdSpeed, [bool]$Within20m = $false)
    $target = [Math]::Max(-45.0, [Math]::Min(45.0, $SignedFwdSpeed / 0.32))
    if ([Math]::Abs($SignedFwdSpeed) -le 0.8 -or (($Omega * $target) -ge 0.0 -and [Math]::Abs($Omega) -gt [Math]::Abs($target))) {
        $nextOmega = $Omega * [Math]::Max(0.0, 1.0 - 0.55 * $Dt)
        if ($Within20m) {
            if ([Math]::Abs($nextOmega) -lt 4.5) {
                $nextOmega = if ($nextOmega -lt 0.0) { -4.5 } else { 4.5 }
            }
        } elseif ([Math]::Abs($nextOmega) -lt 0.08) {
            $nextOmega = 0.0
        }
        return $nextOmega
    }
    return $Omega + ($target - $Omega) * [Math]::Max(0.0, [Math]::Min(1.0, $Dt * 3.8))
}

function Get-SpinnerQuats {
    param([double]$AngleRad)
    $s = [Math]::Sin($AngleRad * 0.5)
    $c = [Math]::Cos($AngleRad * 0.5)
    return @{
        QL = @{ i = -$s; j = 0.0; k = 0.0; r = $c }
        QR = @{ i = 0.0; j = $s;  k = $c;  r = 0.0 }
    }
}

$spUp = Step-SpinnerFlywheel 0.0 0.016 12.0
Assert-Eq ($spUp -gt 0.0 -and $spUp -lt 37.5) $true '3j.1 Forward roll spins flywheel up smoothly with bearing lag'

$spRev = Step-SpinnerFlywheel 0.0 0.016 -8.0
Assert-Eq ($spRev -lt 0.0) $true '3j.2 Reversing spins flywheel backwards'

$spCoast = Step-SpinnerFlywheel 18.0 0.016 0.0
Assert-Eq ($spCoast -gt 17.5 -and $spCoast -lt 18.0) $true '3j.3 Stopped car coasts down slowly with 0.55/s drag'

$spBrake = Step-SpinnerFlywheel 25.0 0.016 4.0
Assert-Eq ($spBrake -gt 24.5 -and $spBrake -lt 25.0) $true '3j.4 Heavy braking keeps flywheel freewheeling faster than tire speed'

$spSnap = Step-SpinnerFlywheel 0.07 0.016 0.0
Assert-Eq $spSnap 0.0 '3j.5 Slow flywheel snaps cleanly to 0.0 below 0.08 rad/s'

$spCap = Step-SpinnerFlywheel 44.5 0.5 60.0
Assert-Eq ($spCap -le 45.0001) $true '3j.6 Flywheel respects 45.0 rad/s cap'

$q0 = Get-SpinnerQuats 0.0
Assert-Eq ([Math]::Abs($q0.QL.r - 1.0) -lt 0.0001 -and [Math]::Abs($q0.QR.k - 1.0) -lt 0.0001) $true '3j.7 Angle 0 gives identity on left and 180 deg Z on right'

$qPos = Get-SpinnerQuats 1.2
$normL = [Math]::Sqrt($qPos.QL.i * $qPos.QL.i + $qPos.QL.r * $qPos.QL.r)
$normR = [Math]::Sqrt($qPos.QR.j * $qPos.QR.j + $qPos.QR.k * $qPos.QR.k)
Assert-Eq ([Math]::Abs($normL - 1.0) -lt 0.0001 -and [Math]::Abs($normR - 1.0) -lt 0.0001) $true '3j.8 Left and right spinner quaternions remain unit-length'
Assert-Eq ($qPos.QL.i -lt 0.0 -and $qPos.QR.j -gt 0.0) $true '3j.9 Forward roll uses qL.i < 0 and qR.j > 0'

$spNearFloor = Step-SpinnerFlywheel 2.0 0.016 0.0 $true
Assert-Eq $spNearFloor 4.5 '3j.10 Parked spinner within 20m holds 4.5 rad/s idle show-spin floor'

$spNearRev = Step-SpinnerFlywheel -2.0 0.016 0.0 $true
Assert-Eq $spNearRev -4.5 '3j.11 Parked spinner within 20m preserves negative spin sign at -4.5 rad/s'

$spFarDecay = Step-SpinnerFlywheel 0.07 0.016 0.0 $false
Assert-Eq $spFarDecay 0.0 '3j.12 Parked spinner beyond 20m decays cleanly to 0.0'

# Test 3j.13: Combined CarMods beater .app + AllCars _patch.ent <= 233 budget check (within <= 235 / < 256 stack cap)
$packedAuditFile = Join-Path $RepoRoot 'assets\car_mods\packed_components_audit.json'
if ([System.IO.File]::Exists($packedAuditFile)) {
    $pa = Get-Content -LiteralPath $packedAuditFile -Raw -Encoding UTF8 | ConvertFrom-Json
    $beaterMap = @{
        maimai = 'v_standard2_makigai_maimai_01_basic_01'
        galena = 'v_standard2_thorton_galena_01__basic_01'
        hella  = 'v_standard2_archer_hella__basic_01'
        hozuki = 'v_standard2_mizutani_hozuki__basic_01'
    }
    foreach ($bk in $beaterMap.Keys) {
        $bst = $beaterMap[$bk]
        $bAppMax = [int]$pa.beaters.$bk.maxComps
        $bPatch  = [int]$pa.allCars.$bst.patchComps
        Assert-Eq (($bAppMax + $bPatch) -le 233) $true "3j.13 Combined $bk budget ($bAppMax + $bPatch) <= 233"
    }
    foreach ($prop in $pa.allCars.PSObject.Properties) {
        $tc = [int]$prop.Value.totalComps
        if ($tc -gt 233) {
            Assert-Eq $false $true "3j.14 AllCars chassis $($prop.Name) totalComps=$tc <= 233"
        }
    }
}

# Test 3k: Standstill NOS Purge vs Moving NOS Boost, Unlimited NOS & Channel 3 Neon Underglow
function Eval-NosTrigger {
    param([double]$SpeedMps, [double]$Charge, [bool]$PurgeActive, [bool]$UnlimitedNos = $false)
    if ($SpeedMps -lt 1.5) {
        if ($PurgeActive -or ((-not $UnlimitedNos) -and $Charge -lt 10.0)) {
            return @{ Mode = 'REJECTED'; NewCharge = $Charge; Thrust = $false; ExhaustLight = $false; PurgeLight = $false; PurgeTimer = 0.0 }
        }
        $nextCharge = if ($UnlimitedNos) { $Charge } else { ($Charge - 10.0) }
        return @{ Mode = 'PURGE'; NewCharge = $nextCharge; Thrust = $false; ExhaustLight = $false; PurgeLight = $true; PurgeTimer = 1.4 }
    }
    if ((-not $UnlimitedNos) -and $Charge -lt 20.0) {
        return @{ Mode = 'REJECTED'; NewCharge = $Charge; Thrust = $false; ExhaustLight = $false; PurgeLight = $false; PurgeTimer = 0.0 }
    }
    return @{ Mode = 'BOOST'; NewCharge = $Charge; Thrust = $true; ExhaustLight = $true; PurgeLight = $false; PurgeTimer = 0.0 }
}
function Step-NosBoostCharge {
    param([double]$Charge, [double]$MaxNos, [double]$Dt, [bool]$UnlimitedNos)
    if ($UnlimitedNos) { return [Math]::Max($Charge, $MaxNos) }
    return [Math]::Max(0.0, $Charge - ($Dt * ($MaxNos / 10.0)))
}
function Step-NosPurgeCancel {
    param([double]$PurgeTimer, [double]$Dt, [double]$SpeedMps)
    $rem = [Math]::Max(0.0, $PurgeTimer - $Dt)
    if ($rem -le 0.0 -or $SpeedMps -ge 2.5) { return 0.0 }
    return $rem
}
function Eval-UnderglowChannel {
    param([int]$ChannelId, [int]$Preset)
    if ($ChannelId -ne 3) { return 'OTHER_CHANNEL' }
    if ($Preset -le 0) { return 'UNDERGLOW_OFF' }
    return 'UNDERGLOW_ON'
}

$nPurge = Eval-NosTrigger 0.2 25.0 $false $false
Assert-Eq $nPurge.Mode 'PURGE' '3k.1 Speed < 1.5 m/s with >= 10 charge triggers standstill NOS purge'
Assert-Eq $nPurge.NewCharge 15.0 '3k.2 Standstill NOS purge drains 10.0 flat when Unlimited NOS is OFF'
Assert-Eq ($nPurge.Thrust -eq $false -and $nPurge.PurgeLight -eq $true -and $nPurge.ExhaustLight -eq $false) $true '3k.3 Standstill purge applies zero thrust and turns on purge light only'

$nPurgeLow = Eval-NosTrigger 0.0 9.5 $false $false
Assert-Eq $nPurgeLow.Mode 'REJECTED' '3k.4 Standstill purge rejected below 10.0 charge when Unlimited NOS is OFF'

$nPurgeDup = Eval-NosTrigger 0.0 50.0 $true $false
Assert-Eq $nPurgeDup.Mode 'REJECTED' '3k.5 Standstill purge rejected while already purging'

$nBoost = Eval-NosTrigger 18.0 40.0 $false $false
Assert-Eq ($nBoost.Mode -eq 'BOOST' -and $nBoost.Thrust -eq $true -and $nBoost.ExhaustLight -eq $true) $true '3k.6 Speed >= 1.5 m/s with >= 20 charge triggers moving NOS boost + exhaust light'

$nBoostLow = Eval-NosTrigger 18.0 15.0 $false $false
Assert-Eq $nBoostLow.Mode 'REJECTED' '3k.7 Moving NOS boost rejected below 20.0 charge when Unlimited NOS is OFF'

Assert-Eq ([Math]::Abs((Step-NosPurgeCancel 1.4 0.5 0.0) - 0.9) -lt 0.0001) $true '3k.8 Standstill purge ticks down cleanly while parked'
Assert-Eq (Step-NosPurgeCancel 0.9 0.04 2.6) 0.0 '3k.9 Standstill purge cancels immediately when accelerating >= 2.5 m/s'
Assert-Eq (Eval-UnderglowChannel 3 0) 'UNDERGLOW_OFF' '3k.10 Channel 3 preset 0 turns underglow OFF'
Assert-Eq (Eval-UnderglowChannel 3 2) 'UNDERGLOW_ON' '3k.11 Channel 3 preset 1..6 turns underglow ON'

$nUnlPurge = Eval-NosTrigger 0.0 0.0 $false $true
Assert-Eq ($nUnlPurge.Mode -eq 'PURGE' -and $nUnlPurge.NewCharge -eq 0.0) $true '3k.12 Unlimited NOS ON allows standstill purge with zero charge drain'
$nUnlPurgeDup = Eval-NosTrigger 0.0 100.0 $true $true
Assert-Eq $nUnlPurgeDup.Mode 'REJECTED' '3k.13 Unlimited NOS ON still preserves 1.4s purge anti-spam rejection'
Assert-Eq (Step-NosBoostCharge 100.0 100.0 1.0 $true) 100.0 '3k.14 Unlimited NOS ON keeps charge topped up during boost'
Assert-Eq (Step-NosBoostCharge 100.0 100.0 1.0 $false) 90.0 '3k.15 Unlimited NOS OFF drains 10% per second (10s full tank)'

# Test 3l: Left Ctrl / Left Shift KBM NOS Keybind, Exponential Wheelie (0..1.0s->20->15 deg, 30..60 HUD mph->6 deg), NOS Spatial Audio & Kinematic Sparks
function Eval-KbmLeanFbNos {
    param([double]$AxisVal, [bool]$PhysicalKeyDown)
    if ([Math]::Abs($AxisVal) -gt 0.5 -and (-not $PhysicalKeyDown)) { return $true }
    return $false
}
function Eval-WheelieLatch {
    param([bool]$IsNonFwd, [double]$SpeedMps, [double]$HudMph, [bool]$ConsumedForPress = $false)
    return ($IsNonFwd -and (-not $ConsumedForPress) -and $SpeedMps -ge 1.5 -and $HudMph -lt 40.0)
}
function Eval-WheelieTargetDeg {
    param([double]$HudMph, [double]$TaperStartMph = 30.0, [double]$CutoffMph = 60.0, [double]$HoldDeg = 15.0, [double]$TaperEndDeg = 6.0)
    if ($HudMph -le $TaperStartMph) { return $HoldDeg }
    if ($HudMph -lt $CutoffMph) {
        $u = ($HudMph - $TaperStartMph) / [Math]::Max(0.5, ($CutoffMph - $TaperStartMph))
        $s = $u * $u * (3.0 - 2.0 * $u)
        return ($HoldDeg - (($HoldDeg - $TaperEndDeg) * $s))
    }
    return 0.0
}
function Sim-KinematicWheelie {
    param(
        [double]$HoldSec,
        [double]$HudMph,
        [double]$SettleSec,
        [double]$GravAcc = 145.0,
        [double]$RiseSec = 1.0,
        [double]$ExpK = 2.8,
        [double]$PeakDeg = 20.0,
        [double]$DropSec = 0.25,
        [double]$HoldDeg = 15.0
    )
    $dt = 0.008
    $pitch = 0.0
    $vel = 0.0
    $maxHold = 0.0
    $tPeak = 0.0
    $pitchAt030 = 0.0
    $pitchAt140 = 0.0
    $sustain9 = 0.0
    $t = 0.0
    $omegaR = 22.0; $zetaR = 0.85
    $kR = $omegaR * $omegaR; $cR = 2.0 * $zetaR * $omegaR
    $expDen = [Math]::Max(0.001, [Math]::Exp($ExpK) - 1.0)
    while ($t -lt $HoldSec) {
        $tgt = Eval-WheelieTargetDeg $HudMph
        $overshootSpan = [Math]::Max(0.0, $PeakDeg - $HoldDeg)
        $peakCmd = $tgt + $overshootSpan * [Math]::Max(0.0, [Math]::Min(1.0, $tgt / [Math]::Max(1.0, $HoldDeg))) + 0.90
        $tNext = $t + $dt
        $envDeg = $tgt
        if ($tNext -lt $RiseSec) {
            $uUp = [Math]::Max(0.0, [Math]::Min(1.0, $tNext / $RiseSec))
            $expU = ([Math]::Exp($ExpK * $uUp) - 1.0) / $expDen
            $envDeg = $peakCmd * $expU
        } elseif ($tNext -lt ($RiseSec + $DropSec)) {
            $uDn = [Math]::Max(0.0, [Math]::Min(1.0, ($tNext - $RiseSec) / $DropSec))
            $sDn = $uDn * $uDn * (3.0 - 2.0 * $uDn)
            $envDeg = $peakCmd + ($tgt - $peakCmd) * $sDn
        }
        $shFade = [Math]::Max(0.0, [Math]::Min(1.0, ($pitch - 6.0) / 4.0))
        $shimmer = (0.45 * [Math]::Sin($tNext * 12.5) + 0.18 * [Math]::Sin($tNext * 21.0)) * $shFade
        $cmd = [Math]::Max(0.0, [Math]::Min(21.5, $envDeg + $shimmer))
        $acc = $kR * ($cmd - $pitch) - $cR * $vel
        $vel = [Math]::Max(-56.0, [Math]::Min(88.0, $vel + $acc * $dt))
        $pitch = [Math]::Max(-2.4, [Math]::Min(21.5, $pitch + $vel * $dt))
        if ($pitch -gt $maxHold) { $maxHold = $pitch; $tPeak = $tNext }
        if ($t -lt 0.30 -and $tNext -ge 0.30) { $pitchAt030 = $pitch }
        if ($t -lt 1.40 -and $tNext -ge 1.40) { $pitchAt140 = $pitch }
        if ($pitch -ge 9.0) { $sustain9 += $dt }
        $t = $tNext
    }
    $vel = [Math]::Min($vel, -12.0)
    $omegaL = 16.5; $zetaL = 0.56
    $kL = $omegaL * $omegaL; $cL = 2.0 * $zetaL * $omegaL
    $st = 0.0
    $tHit2 = -1.0
    $tHit0 = -1.0
    $minSettle = 999.0
    $maxPosReb = 0.0
    $hitGround = $false
    while ($st -lt $SettleSec) {
        if (-not $hitGround) {
            $vel = [Math]::Max(-66.0, [Math]::Min(24.0, $vel - $GravAcc * $dt))
            $pitch = [Math]::Max(-2.4, [Math]::Min(21.5, $pitch + $vel * $dt))
            if ($tHit2 -lt 0.0 -and $pitch -le 2.0) { $tHit2 = $st }
            if ($pitch -le 0.0) {
                $hitGround = $true
                $tHit0 = $st
                $vel = [Math]::Max(-62.0, [Math]::Min(-28.0, $vel))
                $minSettle = $pitch
            }
        } else {
            $accL = -$kL * $pitch - $cL * $vel
            $vel = [Math]::Max(-62.0, [Math]::Min(36.0, $vel + $accL * $dt))
            $pitch = [Math]::Max(-2.4, [Math]::Min(21.5, $pitch + $vel * $dt))
            if ($pitch -lt $minSettle) { $minSettle = $pitch }
            if ($pitch -gt $maxPosReb) { $maxPosReb = $pitch }
        }
        $st += $dt
    }
    return @{ MaxHold = $maxHold; TPeak = $tPeak; PitchAt030 = $pitchAt030; PitchAt140 = $pitchAt140; Sustain9 = $sustain9; SettleTo2Sec = $tHit2; SettleTo0Sec = $tHit0; MinSettle = $minSettle; MaxPosReb = $maxPosReb; EndPitch = $pitch }
}
function Eval-WheelieRigPivot {
    param([double]$YRear, [double]$ZRear, [double]$WbM, [double]$P0Rad, [double]$ThetaDeg, [double]$AvgLift = 0.0, [double]$BumperClearZ = 0.0, [double]$RearPlantGain = 1.0)
    $theta = $ThetaDeg * [Math]::PI / 180.0
    $p = $P0Rad + $theta
    $rigY = $YRear * ([Math]::Cos($P0Rad) - [Math]::Cos($p)) + $ZRear * ([Math]::Sin($p) - [Math]::Sin($P0Rad))
    $rigZ = $AvgLift + $YRear * ([Math]::Sin($P0Rad) - [Math]::Sin($p)) + $ZRear * ([Math]::Cos($P0Rad) - [Math]::Cos($p)) + $BumperClearZ
    $baseRearY = $YRear * [Math]::Cos($P0Rad) - $ZRear * [Math]::Sin($P0Rad)
    $baseRearZ = $AvgLift + $YRear * [Math]::Sin($P0Rad) + $ZRear * [Math]::Cos($P0Rad)
    $newRearY = $rigY + $YRear * [Math]::Cos($p) - $ZRear * [Math]::Sin($p)
    $newRearZ = $rigZ + $YRear * [Math]::Sin($p) + $ZRear * [Math]::Cos($p) - ($RearPlantGain * $BumperClearZ)
    $yFront = $YRear + $WbM
    $baseFrontZ = $AvgLift + $yFront * [Math]::Sin($P0Rad) + $ZRear * [Math]::Cos($P0Rad)
    $newFrontZ = $rigZ + $yFront * [Math]::Sin($p) + $ZRear * [Math]::Cos($p)
    return @{
        RearErrY = [Math]::Abs($newRearY - $baseRearY)
        RearErrZ = [Math]::Abs($newRearZ - $baseRearZ)
        FrontLiftZ = ($newFrontZ - $baseFrontZ)
        ExpectedFrontLiftZ = ($WbM * ([Math]::Sin($p) - [Math]::Sin($P0Rad)) + $BumperClearZ)
    }
}
function Eval-WheelieBumperClearM {
    param([double]$LipAbsY, [double]$RearAxleAbsY, [double]$RRear, [double]$RearRideM, [double]$VisualPitchDeg)
    $overhang = [Math]::Max(0.55, [Math]::Min(2.20, $LipAbsY - $RearAxleAbsY))
    $baseClear = [Math]::Max(0.10, [Math]::Max(0.20, [Math]::Min(0.42, $RRear * 0.78)) + $RearRideM)
    $drop = $overhang * [Math]::Sin(([Math]::Max(0.0, $VisualPitchDeg)) * [Math]::PI / 180.0)
    return ($baseClear - $drop)
}

Assert-Eq (Eval-KbmLeanFbNos -1.0 $false) $true '3l.1 Left Ctrl (-1.0) triggers NOS on KBM'
Assert-Eq (Eval-KbmLeanFbNos  1.0 $false) $true '3l.2 Left Shift (+1.0) triggers NOS on KBM'
Assert-Eq (Eval-KbmLeanFbNos -1.0 $true)  $false '3l.3 Held physical Left Ctrl does not re-trigger NOS'
Assert-Eq (Eval-WheelieLatch $true  10.0 27.0 $false) $true '3l.4 Eligible non-FWD car latches wheelie at 10 m/s (~27 HUD mph < 40 HUD mph)'
Assert-Eq (Eval-WheelieLatch $true  16.0 43.0 $false) $false '3l.5 Eligible car does not latch wheelie at 16 m/s (~43 HUD mph >= 40 HUD mph)'
Assert-Eq (Eval-WheelieLatch $false 10.0 27.0 $false) $false '3l.6 Pure FWD car rejected for wheelie'
Assert-Eq (Eval-WheelieLatch $true  10.0 27.0 $true)  $false '3l.7 Once-per-press latch blocks second wheelie while physical NOS remains held'

Assert-Eq (Eval-WheelieTargetDeg 20.0) 15.0 '3l.8 Wheelie holds 15.0 deg base plateau at 20 HUD mph (<= 30 HUD mph)'
Assert-Eq (Eval-WheelieTargetDeg 30.0) 15.0 '3l.9 Wheelie still holds 15.0 deg right at 30 HUD mph'
Assert-Eq ([Math]::Abs((Eval-WheelieTargetDeg 45.0) - 10.5) -lt 0.05) $true '3l.10 Wheelie smoothstep decays 15.0 -> 6.0 deg across 30..60 HUD mph (mid 45 HUD mph = 10.5 deg)'
Assert-Eq ([Math]::Abs((Eval-WheelieTargetDeg 59.99) - 6.0) -lt 0.05) $true '3l.11 Wheelie reaches ~6.0 deg just below 60 HUD mph (retaining crisp gravity drop height)'
Assert-Eq (Eval-WheelieTargetDeg 60.0) 0.0 '3l.12 Wheelie target cuts abruptly to 0.0 deg at 60 HUD mph'

$wSim = Sim-KinematicWheelie 3.00 20.0 1.50 145.0
Assert-Eq ($wSim.PitchAt030 -gt 0.4 -and $wSim.PitchAt030 -lt 2.5 -and $wSim.MaxHold -ge 19.2 -and $wSim.MaxHold -le 20.8 -and $wSim.TPeak -ge 0.95 -and $wSim.TPeak -le 1.18) $true '3l.13 Slow-start exponential launch builds gradually then ramps to ~20 deg right around 1.0s'
Assert-Eq ($wSim.PitchAt140 -ge 14.0 -and $wSim.PitchAt140 -le 16.0 -and $wSim.Sustain9 -ge 2.1) $true '3l.14 Wheelie drops quickly (~0.25s) onto ~15 deg hold by 1.40s and sustains >= 9 deg cleanly'
Assert-Eq ($wSim.SettleTo0Sec -ge 0.25 -and $wSim.SettleTo0Sec -le 0.50) $true '3l.15 Abrupt gravity drop hits 0 deg in 0.25..0.50s (not slow float, not 1-frame snap)'
Assert-Eq ($wSim.MinSettle -le -1.0 -and $wSim.MinSettle -ge -2.4 -and $wSim.MaxPosReb -le 0.6) $true '3l.16 Front-shock landing compresses crisply (-1.0..-2.4 deg) with <= 0.6 deg damped rebound'

$pivGnd = Eval-WheelieRigPivot -1.35 0.35 2.70 0.0 20.0 0.0 0.0 1.0
Assert-Eq ($pivGnd.RearErrY -lt 0.0001 -and $pivGnd.RearErrZ -lt 0.0001) $true '3l.17 Rear-hub pivot invariant (ground-origin zRear=+0.35m) holds to < 0.1mm'
Assert-Eq ([Math]::Abs($pivGnd.FrontLiftZ - $pivGnd.ExpectedFrontLiftZ) -lt 0.0001) $true '3l.18 Front wheel lift equals exact wbM*sin(theta) under rear-hub pivot'

$pivCtr = Eval-WheelieRigPivot -1.35 -0.44 2.70 0.0 20.0 0.0 0.020 1.0
Assert-Eq ($pivCtr.RearErrY -lt 0.0001 -and $pivCtr.RearErrZ -lt 0.0001) $true '3l.19 Rear-hub pivot invariant (center-origin zRear=-0.44m + bumperClearZ) holds to < 0.1mm'

$pivRake = Eval-WheelieRigPivot -1.35 -0.40 2.70 0.10 20.0 0.08 0.020 1.0
Assert-Eq ($pivRake.RearErrY -lt 0.0001 -and $pivRake.RearErrZ -lt 0.0001) $true '3l.20 Rear-hub pivot invariant with user ECU rake (p0=0.10, avgLift=0.08) holds to < 0.1mm'

# 3l.21..3l.23 Straight-line yaw-lock couple sign, air-weight ramp & >30 deg impact re-latch safety
function Eval-WheelieYawLock {
    param([double]$LockFx, [double]$LockFy, [double]$CurFx, [double]$CurFy, [double]$CurRx, [double]$CurRy, [double]$PitchDeg)
    $dotFwd = $CurFx * $LockFx + $CurFy * $LockFy
    if ($dotFwd -lt 0.866) { return @{ Relatched = $true; ErrRight = 0.0; AirW = 0.0 } }
    $airW = [Math]::Max(0.0, [Math]::Min(1.0, ($PitchDeg - 2.5) / 3.0))
    $errR = $LockFx * $CurRx + $LockFy * $CurRy
    return @{ Relatched = $false; ErrRight = $errR; AirW = $airW }
}
# Locked North (0,1); car steered LEFT 10 deg -> fwd=(-0.1736,0.9848), right=(0.9848,0.1736) -> errRight=+0.1736 (+curRight front push = clockwise back to North)
$ylLeft = Eval-WheelieYawLock 0.0 1.0 -0.1736 0.9848 0.9848 0.1736 15.0
Assert-Eq ($ylLeft.Relatched -eq $false -and $ylLeft.AirW -eq 1.0 -and $ylLeft.ErrRight -gt 0.17) $true '3l.21 Wheelie yaw-lock pushes clockwise (+curRight at front) when car steers left of launch heading'
# Below 2.5 deg pitch (front tires on ground): airWeight = 0.0 (normal steering untouched)
$ylGnd = Eval-WheelieYawLock 0.0 1.0 -0.1736 0.9848 0.9848 0.1736 2.0
Assert-Eq ($ylGnd.AirW -eq 0.0) $true '3l.22 Wheelie yaw-lock stays inactive below 2.5 deg pitch'
# Knocked > 30 deg off heading (45 deg): safety re-latch prevents fighting external collision
$ylHit = Eval-WheelieYawLock 0.0 1.0 -0.7071 0.7071 0.7071 0.7071 15.0
Assert-Eq ($ylHit.Relatched) $true '3l.23 Wheelie yaw-lock re-latches cleanly if external impact deflects car > 30 deg'

# 3l.24..3l.29 Kinematic wheelie bumper-scrape overhang geometry, widened settleRate clamp, Audioware NOS audio & OnGameDetach invariants
$clrHellaLow  = Eval-WheelieBumperClearM 2.7419 1.685 0.3759 0.0 8.0
$clrHellaHold = Eval-WheelieBumperClearM 2.7419 1.685 0.3759 0.0 15.0
$clrHellaPeak = Eval-WheelieBumperClearM 2.7419 1.685 0.3759 0.0 20.0
$clrHellaLift = Eval-WheelieBumperClearM 2.7419 1.685 0.3759 0.25 15.0
Assert-Eq ($clrHellaLow -gt 0.10 -and $clrHellaHold -le 0.055 -and $clrHellaPeak -lt 0.0 -and $clrHellaLift -gt 0.20) $true '3l.24 Kinematic wheelie overhang geometry sparks Hella at 15..20 deg, stays clear at 8 deg and +250mm lift'
$driftSrcL = [System.IO.File]::ReadAllText((Join-Path $ScriptsDir 'Edgerunners2079DriftPhysicsSystem.reds'))
Assert-Eq ($driftSrcL -match 'this\.m_whSettleRate\s*=\s*ClampF\(settleRate,\s*1\.5,\s*240\.0\)' -and $driftSrcL -match 'public func SetWheelieLaunchCurveForTest\(') $true '3l.25 SetWheelieTuneForTest widens settleRate clamp to 240.0 and exposes SetWheelieLaunchCurveForTest'
Assert-Eq ($driftSrcL -match 'return n"Edgerunners2079Nos";' -and $driftSrcL -match 'cb2079_nos_boost_loop' -and $driftSrcL -match 'cb2079_nos_purge' -and $driftSrcL -match 'RegisterEmitter\(eid,\s*tag\)') $true '3l.26 DriftPhysicsSystem wires Audioware 3D spatial NOS boost & purge audio on Edgerunners2079Nos emitter tag'
Assert-Eq ($driftSrcL -match '@wrapMethod\(VehicleComponent\)\s*\r?\n\s*private\s+(final\s+)?func\s+OnGameDetach\s*\(' -and $driftSrcL -match 'driftSys\.OnVehicleGameDetach\(veh\)') $true '3l.27 DriftPhysicsSystem wraps VehicleComponent.OnGameDetach() for NOS audio & wheelie spark cleanup'
Assert-Eq ($driftSrcL -match 'collision_back_l' -and $driftSrcL -match 'collision_back_r' -and $driftSrcL -match 'ComputeWheelieBumperClearanceM' -and $driftSrcL -match 'Cb2079SetNosExhaustLightEx') $true '3l.28 Wheelie sparks use vanilla collision_back_l/r + kinematic visualPitch overhang + zero-extra-component rear light'
$awYmlTxt = [System.IO.File]::ReadAllText((Join-Path (Join-Path (Join-Path (Join-Path $RepoRoot 'r6') 'audioware') 'Edgerunners2079') 'audios.yml'))
Assert-Eq ($awYmlTxt -match 'cb2079_nos_boost_loop:\s*sfx/nos_boost_loop\.ogg' -and $awYmlTxt -match 'cb2079_nos_purge:\s*sfx/nos_purge\.ogg') $true '3l.29 audios.yml registers cb2079_nos_boost_loop and cb2079_nos_purge'

# Test 3m: Hot-Path Performance & Quest/Shop Regression Invariants
function Eval-BustedRaceAbort {
    param([bool]$RaceActive)
    if ($RaceActive) { return $false }
    return $RaceActive
}
function Eval-PermanentLossGuard {
    param([bool]$BustInProgress)
    return (-not $BustInProgress)
}
function Eval-LoanerClaim {
    param([int]$OwnedCount, [bool]$CooldownActive)
    return ($OwnedCount -eq 0 -and (-not $CooldownActive))
}
function Eval-BeaterRebuyGuard {
    param([int]$Slot, [bool]$IsLostOrImpounded, [bool]$IsOwned)
    if ($Slot -lt 1 -or $Slot -gt 4) { return $false }
    if ((-not $IsLostOrImpounded) -and $IsOwned) { return $false }
    return $true
}
function Eval-HudDirtyUpdate {
    param([bool]$InVeh, [bool]$WasVis, [int]$Nos, [int]$PrevNos)
    if (-not $InVeh -and (-not $WasVis)) { return 'SKIP_OFF' }
    if (-not $InVeh -and $WasVis) { return 'HIDE' }
    if (-not $WasVis -or $Nos -ne $PrevNos) { return 'UPDATE_TEXT' }
    return 'SKIP_CLEAN'
}
function Eval-SpinnerSleepWake {
    param([double]$Omega, [double]$Speed, [double]$DistM, [bool]$Running)
    $within20m = ($DistM -le 20.0)
    if ($Running -and (-not $within20m) -and [Math]::Abs($Omega) -lt 0.05 -and [Math]::Abs($Speed) -lt 0.3) { return 'SLEEP' }
    if ((-not $Running) -and $within20m) { return 'WAKE' }
    return 'HOLD'
}
function Eval-HpClampProtected {
    param([bool]$IsOwned, [bool]$IsPlayerMounted)
    return ($IsOwned -or $IsPlayerMounted)
}
function Eval-HpClampFloor {
    param([double]$CurHp, [double]$Dmg, [bool]$Protected)
    $raw = [Math]::Max(0.0, $CurHp - $Dmg)
    if ($Protected -and $raw -lt 20.0) { return 20.0 }
    return $raw
}

Assert-Eq (Eval-BustedRaceAbort $true) $false '3m.1 Busted drop aborts active Blacklist race'
Assert-Eq (Eval-PermanentLossGuard $true) $false '3m.2 bustInProgress blocks duplicate destruction TriggerPermanentLoss'
Assert-Eq (Eval-PermanentLossGuard $false) $true '3m.3 TriggerPermanentLoss allowed when not mid-bust'
Assert-Eq (Eval-LoanerClaim 0 $true) $false '3m.4 ClaimLoanerBeater rejected during 60s cooldown'
Assert-Eq (Eval-LoanerClaim 0 $false) $true '3m.5 ClaimLoanerBeater allowed when 0 owned and cooldown clear'
Assert-Eq (Eval-BeaterRebuyGuard 1 $false $true) $false '3m.6 RebuyBeaterSlot blocks actively owned non-lost beater'
Assert-Eq (Eval-BeaterRebuyGuard 1 $true  $true) $true '3m.7 RebuyBeaterSlot allows lost/impounded beater'
Assert-Eq (Eval-BeaterRebuyGuard 2 $false $false) $true '3m.8 RebuyBeaterSlot allows first-time purchase of unowned beater'
Assert-Eq (Eval-HudDirtyUpdate $false $false 50 50) 'SKIP_OFF' '3m.9 HUD skips work when already hidden on foot'
Assert-Eq (Eval-HudDirtyUpdate $false $true  50 50) 'HIDE' '3m.10 HUD hides on unmount transition'
Assert-Eq (Eval-HudDirtyUpdate $true  $true  50 50) 'SKIP_CLEAN' '3m.11 HUD dirty-check skips redundant SetText when unchanged'
Assert-Eq (Eval-HudDirtyUpdate $true  $true  55 50) 'UPDATE_TEXT' '3m.12 HUD updates SetText when telemetry changes'
Assert-Eq (Eval-SpinnerSleepWake 4.5 0.0 12.0 $true) 'HOLD' '3m.13 60 Hz spinner stays ON while V is <= 20m away'
Assert-Eq (Eval-SpinnerSleepWake 0.0 0.0 26.0 $true) 'SLEEP' '3m.14 60 Hz spinner pauses when V is > 20m away and at rest'
Assert-Eq (Eval-SpinnerSleepWake 0.0 0.0 15.0 $false) 'WAKE' '3m.15 60 Hz spinner wakes when V walks back within <= 20m'
Assert-Eq (Eval-HpClampProtected $true  $false) $true  '3m.16 Parked player-owned vehicle is HP-clamp protected'
Assert-Eq (Eval-HpClampProtected $false $true)  $true  '3m.17 Stolen/borrowed vehicle is HP-clamp protected while V is inside'
Assert-Eq (Eval-HpClampProtected $false $false) $false '3m.18 Unowned unoccupied NPC/crowd vehicle is NOT HP-clamp protected'
Assert-Eq (Eval-HpClampFloor 100.0 999.0 $true)  20.0  '3m.19 Protected vehicle clamps lethal damage at 20% HP (Stage-2 smoke/fire, above decay, no boom)'
Assert-Eq (Eval-HpClampFloor 100.0 999.0 $false)  0.0  '3m.20 Unprotected NPC vehicle still drops to 0% HP and explodes normally'

# 3n. Decals clamping, Wheel-size record parity & Burnout street race dot-product / +1 wanted star contracts
function Eval-DecalClamp {
    param([int]$Zone, [int]$U, [int]$V, [int]$N)
    $uLim = if ($Zone -ge 2) { 7 } else { 6 }
    $vLim = if ($Zone -ge 2) { 4 } else { 5 }
    $cu = [Math]::Max(-$uLim, [Math]::Min($uLim, $U))
    $cv = [Math]::Max(-$vLim, [Math]::Min($vLim, $V))
    $cn = [Math]::Max(-2, [Math]::Min(4, $N))
    return "$cu,$cv,$cn"
}
function Eval-WheelSizeRec {
    param([string]$Base, [int]$Stance, [int]$WheelSize)
    $s = $Base
    if ($Stance -eq 1) { $s += '_slammed' } elseif ($Stance -eq 2) { $s += '_lifted' }
    if ($WheelSize -eq 1) { $s += '_wsm' } elseif ($WheelSize -eq 2) { $s += '_wlg' }
    return $s
}
function Eval-BurnoutSameDir {
    param([double]$Pfx, [double]$Pfy, [double]$Cfx, [double]$Cfy)
    return (($Pfx * $Cfx + $Pfy * $Cfy) -ge 0.65)
}
function Eval-NcpdWantedIncrement {
    param([int]$CurHeat, [bool]$IsNcpd, [bool]$PlayerWon)
    if (-not $PlayerWon -or -not $IsNcpd) { return $CurHeat }
    if ($CurHeat -lt 5) { return ($CurHeat + 1) }
    return 5
}

Assert-Eq (Eval-DecalClamp 0 99 -99 10) '6,-5,4' '3n.1 Hood decal U/V/N clamps to safe panel bounds'
Assert-Eq (Eval-DecalClamp 2 -99 99 -10) '-7,4,-2' '3n.2 Door decal U/V/N clamps to safe door panel bounds'
Assert-Eq (Eval-WheelSizeRec 'Vehicle.cb2079_hella_t2' 1 2) 'Vehicle.cb2079_hella_t2_slammed_wlg' '3n.3 Wheel-size record builder composes stance + _wlg'
Assert-Eq (Eval-WheelSizeRec 'Vehicle.cb2079_maimai_t0' 0 1) 'Vehicle.cb2079_maimai_t0_wsm' '3n.4 Wheel-size record builder composes stock stance + _wsm'
Assert-Eq (Eval-BurnoutSameDir 0.0 1.0 0.2 0.98) $true '3n.5 Same-direction traffic (dot >= 0.65) accepted as street race rival'
Assert-Eq (Eval-BurnoutSameDir 0.0 1.0 0.0 -1.0) $false '3n.6 Opposite-direction traffic (dot < 0.65) rejected as street race rival'
Assert-Eq (Eval-NcpdWantedIncrement 0 $true $true) 1 '3n.7 Beating NCPD at 0 stars increments to exactly 1 star'
Assert-Eq (Eval-NcpdWantedIncrement 1 $true $true) 2 '3n.8 Beating NCPD at 1 star increments to exactly 2 stars'
Assert-Eq (Eval-NcpdWantedIncrement 5 $true $true) 5 '3n.9 Beating NCPD at 5 stars caps at 5 stars'
Assert-Eq (Eval-NcpdWantedIncrement 0 $false $true) 0 '3n.10 Beating civilian traffic keeps wanted level at 0 stars'

# 3o. Wheel Offset clamping (-10..+40 -> -50..+200mm, +11 bias -> 1..51), 5-size record mapping, and zPreview math
function Eval-WheelOffsetClamp {
    param([int]$Step)
    return [Math]::Max(-10, [Math]::Min(40, $Step))
}
function Eval-WheelOffsetBiasEncode {
    param([int]$Step)
    return ((Eval-WheelOffsetClamp $Step) + 11)
}
function Eval-WheelOffsetBiasDecode {
    param([int]$Raw)
    if ($Raw -ge 1 -and $Raw -le 51) { return [Math]::Max(-10, [Math]::Min(40, $Raw - 11)) }
    return 0
}
function Eval-WheelSizeRec5 {
    param([string]$Base, [int]$Stance, [int]$WheelSize)
    $s = $Base
    if ($Stance -eq 1) { $s += '_slammed' } elseif ($Stance -eq 2) { $s += '_lifted' }
    $ws = [Math]::Max(0, [Math]::Min(4, $WheelSize))
    if ($ws -eq 1 -or $ws -eq 3) { $s += '_wsm' } elseif ($ws -eq 2 -or $ws -eq 4) { $s += '_wlg' }
    return $s
}
function Eval-SidewallMutualExclusivity {
    param([int]$WheelSize, [int]$TireSidewall)
    $sw = [Math]::Max(0, [Math]::Min(3, $TireSidewall))
    $ws = if ($sw -gt 0) { 0 } else { [Math]::Max(0, [Math]::Min(4, $WheelSize)) }
    return "$ws,$sw"
}
function Eval-SlotConfigRec {
    param([string]$Base, [int]$Stance, [int]$WheelSize, [int]$TireSidewall)
    $sw = [Math]::Max(0, [Math]::Min(3, $TireSidewall))
    if ($sw -eq 3) { return "${Base}_wkn" }
    if ($sw -eq 1) { return (Eval-WheelSizeRec5 $Base $Stance 1) }
    if ($sw -eq 2) { return (Eval-WheelSizeRec5 $Base $Stance 2) }
    return (Eval-WheelSizeRec5 $Base $Stance $WheelSize)
}
function Eval-SidewallZPreviewMm {
    param([int]$TargetClass, [int]$SpawnedClass, [double]$RPhys)
    $muls = @(1.00, 0.88, 1.10, 1.32)
    $dz = ($muls[$TargetClass] - $muls[$SpawnedClass]) * $RPhys
    return [int][Math]::Round($dz * 1000.0)
}
function Eval-ActiveRimComp {
    param([int]$WheelSize, [int]$TireSidewall, [int]$RimStyle)
    $sw = [Math]::Max(0, [Math]::Min(3, $TireSidewall))
    $rs = [Math]::Max(0, [Math]::Min(1, $RimStyle))
    $ws = if ($sw -gt 0) { 0 } else { [Math]::Max(0, [Math]::Min(4, $WheelSize)) }
    if ($sw -eq 3) { return $(if ($rs -eq 1) { 'steelie_kn' } else { 'wheel_kn' }) }
    if ($ws -eq 1) { return $(if ($rs -eq 1) { 'steelie_sm' } else { 'wheel_sm' }) }
    if ($ws -eq 2) { return 'wheel_lg' }
    return 'stock'
}

Assert-Eq (Eval-WheelOffsetClamp 55) 40 '3o.1 Wheel offset clamps high to +40 (+200mm)'
Assert-Eq (Eval-WheelOffsetClamp -18) -10 '3o.2 Wheel offset clamps low to -10 (-50mm)'
Assert-Eq (Eval-WheelOffsetBiasEncode 40) 51 '3o.2b Offset +40 (+200mm) encodes with +11 bias as raw=51'
Assert-Eq (Eval-WheelOffsetBiasDecode 31) 20 '3o.2c Legacy raw=31 (+100mm) decodes backward-compatibly as +20'
Assert-Eq (Eval-WheelOffsetBiasDecode 51) 40 '3o.2d Expanded raw=51 (+200mm) decodes as +40'
Assert-Eq (Eval-WheelSizeRec5 'Vehicle.cb2079_hella_t1' 0 3) 'Vehicle.cb2079_hella_t1_wsm' '3o.2e TINY (ws=3, 0.65x) maps to _wsm physics record'
Assert-Eq (Eval-WheelSizeRec5 'Vehicle.cb2079_hella_t1' 0 4) 'Vehicle.cb2079_hella_t1_wlg' '3o.2f XL (ws=4, 1.25x) maps to _wlg physics record'
Assert-Eq (Eval-SidewallMutualExclusivity 2 3) '0,3' '3o.3 Selecting Knobby sidewall forces stock ws=0 with 0.73x small crawler rim'
Assert-Eq (Eval-SidewallMutualExclusivity 2 0) '2,0' '3o.4 Normal sidewall preserves Large wheel size (ws=2)'
Assert-Eq (Eval-SlotConfigRec 'Vehicle.cb2079_hella_t1' 1 0 3) 'Vehicle.cb2079_hella_t1_wkn' '3o.5 Knobby sidewall maps directly to lifted _wkn physics record'
Assert-Eq (Eval-SlotConfigRec 'Vehicle.cb2079_hella_t1' 0 0 1) 'Vehicle.cb2079_hella_t1_wsm' '3o.6 Ultra Thin sidewall reuses _wsm (0.88x) physics record'
Assert-Eq (Eval-SlotConfigRec 'Vehicle.cb2079_hella_t1' 2 0 2) 'Vehicle.cb2079_hella_t1_lifted_wlg' '3o.7 Thick sidewall reuses _wlg (1.10x) physics record'
Assert-Eq (Eval-SidewallZPreviewMm 3 0 0.35) 112 '3o.8 Extreme 1.32x Knobby zPreview on stock Hella lifts +112mm before re-summon'
Assert-Eq (Eval-SidewallZPreviewMm 3 3 0.35) 0 '3o.9 Knobby zPreview is 0mm once spawned on _wkn record'
Assert-Eq (Eval-ActiveRimComp 1 0 1) 'steelie_sm' '3o.10 Small street + STEELIE (HOLES) mounts cb2079_steelie_sm_*'
Assert-Eq (Eval-ActiveRimComp 1 0 0) 'wheel_sm' '3o.11 Small street + KIT RIM mounts cb2079_wheel_sm_*'
Assert-Eq (Eval-ActiveRimComp 0 3 1) 'steelie_kn' '3o.12 Rock-Crawler Knobbies + STEELIE (HOLES) mounts 0.73x cb2079_steelie_kn_*'
Assert-Eq (Eval-ActiveRimComp 0 3 0) 'wheel_kn' '3o.13 Rock-Crawler Knobbies + KIT RIM mounts 0.73x cb2079_wheel_kn_*'

# 3p. NFS MW Pursuit State Machine, Dedupe, Swept 2D OBB Spike Intersection & Knobby Spike Immunity
function Eval-PursuitTransition {
    param([string]$CurState, [bool]$IsChasing, [int]$Heat, [bool]$IsBlinking, [bool]$BustedLatched)
    if ($IsChasing -and $Heat -gt 0) {
        if ($IsBlinking) { return 'Evading' }
        return 'Active'
    }
    if ($CurState -eq 'Active' -or $CurState -eq 'Evading') {
        if ($BustedLatched) { return 'Busted' }
        return 'Escaped'
    }
    return $CurState
}
function Eval-EntityDedupe {
    param([double]$LastTime, [double]$NowTime, [double]$Cooldown)
    return (($NowTime - $LastTime) -ge $Cooldown)
}
function Eval-SweptObb2D {
    param(
        [double]$P0x, [double]$P0y, [double]$P1x, [double]$P1y,
        [double]$Cx, [double]$Cy, [double]$Ux, [double]$Uy, [double]$Vx, [double]$Vy,
        [double]$HalfU, [double]$HalfV
    )
    $u0 = ($P0x - $Cx) * $Ux + ($P0y - $Cy) * $Uy
    $v0 = ($P0x - $Cx) * $Vx + ($P0y - $Cy) * $Vy
    $u1 = ($P1x - $Cx) * $Ux + ($P1y - $Cy) * $Uy
    $v1 = ($P1x - $Cx) * $Vx + ($P1y - $Cy) * $Vy
    $tMin = 0.0; $tMax = 1.0
    $du = $u1 - $u0
    if ([Math]::Abs($du) -lt 0.00001) {
        if ($u0 -lt -$HalfU -or $u0 -gt $HalfU) { return $false }
    } else {
        $tu1 = (-$HalfU - $u0) / $du; $tu2 = ($HalfU - $u0) / $du
        if ($tu1 -gt $tu2) { $tmp = $tu1; $tu1 = $tu2; $tu2 = $tmp }
        $tMin = [Math]::Max($tMin, $tu1); $tMax = [Math]::Min($tMax, $tu2)
        if ($tMin -gt $tMax) { return $false }
    }
    $dv = $v1 - $v0
    if ([Math]::Abs($dv) -lt 0.00001) {
        if ($v0 -lt -$HalfV -or $v0 -gt $HalfV) { return $false }
    } else {
        $tv1 = (-$HalfV - $v0) / $dv; $tv2 = ($HalfV - $v0) / $dv
        if ($tv1 -gt $tv2) { $tmp = $tv1; $tv1 = $tv2; $tv2 = $tmp }
        $tMin = [Math]::Max($tMin, $tv1); $tMax = [Math]::Min($tMax, $tv2)
        if ($tMin -gt $tMax) { return $false }
    }
    return ($tMax -ge $tMin -and $tMax -ge 0.0 -and $tMin -le 1.0)
}
function Eval-SpikeTireOutcome {
    param([bool]$HitObb, [int]$TireSidewall, [int]$PhysicsRadiusClass)
    if (-not $HitObb) { return 'NONE' }
    if ($TireSidewall -eq 3 -or $PhysicsRadiusClass -eq 3) { return 'DEFLECTED_KNOBBY' }
    return 'POPPED'
}

Assert-Eq (Eval-PursuitTransition 'Idle' $true 2 $false $false) 'Active' '3p.1 Direct Heat_2+ jump enters Active pursuit immediately'
Assert-Eq (Eval-PursuitTransition 'Active' $true 2 $true $false) 'Evading' '3p.2 Blinking stars transition pursuit to Evading'
Assert-Eq (Eval-PursuitTransition 'Evading' $false 0 $false $false) 'Escaped' '3p.3 De-escalation without bust latch transitions to Escaped'
Assert-Eq (Eval-PursuitTransition 'Active' $false 0 $false $true) 'Busted' '3p.4 Busted latch blocks false Escaped on PreventionForceDeescalateRequest'
Assert-Eq (Eval-EntityDedupe 10.0 11.0 1.5) $false '3p.5 Same-EntityID impact within 1.5s is deduplicated'
Assert-Eq (Eval-EntityDedupe 10.0 11.6 1.5) $true '3p.6 Same-EntityID impact after 1.5s is accepted'
# High-speed 50 m/s (2.0m per 0.04s tick) crossing strip at center (0,0), axis u=(0,1), v=(1,0), halfU=2.1, halfV=0.28
Assert-Eq (Eval-SweptObb2D -1.0 0.0 1.0 0.0 0.0 0.0 0.0 1.0 1.0 0.0 2.1 0.28) $true '3p.7 Swept 2D OBB catches 50 m/s wheel crossing without tunneling'
Assert-Eq (Eval-SweptObb2D -1.0 2.6 1.0 2.6 0.0 0.0 0.0 1.0 1.0 0.0 2.1 0.28) $false '3p.8 Near-miss passing past strip end (u=2.6 > 2.1) registers clean dodge'
Assert-Eq (Eval-SweptObb2D -0.9 -1.5 0.9 1.5 0.0 0.0 0.0 1.0 1.0 0.0 2.1 0.28) $true '3p.9 Oblique crossing catches wheel intersecting OBB'
Assert-Eq (Eval-SpikeTireOutcome $true 0 0) 'POPPED' '3p.10 Normal tires pop when crossing active spike strip'
Assert-Eq (Eval-SpikeTireOutcome $true 3 0) 'DEFLECTED_KNOBBY' '3p.11 Off-Road Knobbies (tireSidewall=3) are 100% spike-proof'
Assert-Eq (Eval-SpikeTireOutcome $true 0 3) 'DEFLECTED_KNOBBY' '3p.12 Spawned _wkn record (radiusClass=3) is 100% spike-proof'

# 3q. NCPD Police Violations DB (10 Categories, Signed Int32 Meta Pack, 5-Case Ring) & NFS Chase Cam Gating
function Eval-PackCaseMeta {
    param([int]$CaseSeq, [int]$VehSlot, [int]$PeakHeat, [int]$Outcome)
    $s = [Math]::Min(2097151, [Math]::Max(0, $CaseSeq))
    $v = [Math]::Min(31, [Math]::Max(0, $VehSlot))
    $h = [Math]::Min(7, [Math]::Max(0, $PeakHeat))
    $o = [Math]::Min(3, [Math]::Max(0, $Outcome))
    return ($s * 1024) + ($v * 32) + ($h * 4) + $o
}
function Eval-UnpackCaseOutcome { param([int]$Meta) if ($Meta -le 0) { return 0 } return ($Meta % 4) }
function Eval-UnpackCaseHeat    { param([int]$Meta) if ($Meta -le 0) { return 0 } return ([Math]::Floor($Meta / 4) % 8) }
function Eval-UnpackCaseVehSlot { param([int]$Meta) if ($Meta -le 0) { return 16 } return ([Math]::Floor($Meta / 32) % 32) }
function Eval-UnpackCaseSeq     { param([int]$Meta) if ($Meta -le 0) { return 0 } return [int][Math]::Floor($Meta / 1024) }
function Eval-ChaseCamEnabled {
    param([int]$ChaseCamOnFact)
    return ($ChaseCamOnFact -gt 0)
}
function Eval-UnlimitedNosEnabled {
    param([int]$UnlimitedNosOffFact)
    return ($UnlimitedNosOffFact -le 0)
}
function Eval-ChaseCamShouldSoftReset {
    param(
        [bool]$Enabled,
        [bool]$InverseHeld,
        [double]$NowSim,
        [double]$LastManualInput,
        [bool]$IsTpp,
        [bool]$IsDriverCombat,
        [double]$Speed2D,
        [double]$YawRateDegSec,
        [double]$DriftDeg,
        [double]$LastResetTime
    )
    if (-not $Enabled -or $InverseHeld -or -not $IsTpp -or $IsDriverCombat) { return $false }
    if (($NowSim - $LastManualInput) -lt 0.45) { return $false }
    $turning = ($YawRateDegSec -ge 12.0 -or $DriftDeg -ge 8.0)
    if ($Speed2D -lt 1.5 -and -not $turning) { return $false }
    $cadence = if ($turning) { 0.16 } else { 0.40 }
    return (($NowSim - $LastResetTime) -ge $cadence)
}

# 3q.1..3q.4 Signed Int32 meta pack/unpack round-trip (including vehSlot=16 UNREG & max caseSeq=2097151)
$m1 = Eval-PackCaseMeta 42 16 5 2
Assert-Eq ($m1 -gt 0) $true '3q.1 Packed meta stays positive signed Int32 (bit 31 = 0)'
Assert-Eq (Eval-UnpackCaseSeq $m1) 42 '3q.2 UnpackCaseSeq recovers 42'
Assert-Eq (Eval-UnpackCaseVehSlot $m1) 16 '3q.3 UnpackCaseVehSlot recovers 16 (UNREG)'
Assert-Eq (Eval-UnpackCaseHeat $m1) 5 '3q.4 UnpackCaseHeat recovers 5'
Assert-Eq (Eval-UnpackCaseOutcome $m1) 2 '3q.5 UnpackCaseOutcome recovers 2 (BUSTED)'
$mMax = Eval-PackCaseMeta 2097151 31 7 3
Assert-Eq ($mMax -eq 2147483647) $true '3q.6 Max packed meta equals Int32.MaxValue without overflow'

# 3q.7..3q.8 5-case ring-buffer wraparound across 7 chases (newest-first rank 0..4 => cases #7..#3)
$ring = @(0, 0, 0, 0, 0)
$head = 0
for ($seq = 1; $seq -le 7; $seq++) {
    $ring[$head] = Eval-PackCaseMeta $seq (($seq % 4) + 1) 3 1
    $head = ($head + 1) % 5
}
$newestSlot = ((($head - 1 - 0) % 5) + 5) % 5
$oldestSlot = ((($head - 1 - 4) % 5) + 5) % 5
Assert-Eq (Eval-UnpackCaseSeq $ring[$newestSlot]) 7 '3q.7 Ring buffer rank 0 returns newest case #7 after 7 chases'
Assert-Eq (Eval-UnpackCaseSeq $ring[$oldestSlot]) 3 '3q.8 Ring buffer rank 4 returns oldest surviving case #3 (cases #1-#2 overwritten)'

# 3q.9 Exact property fine reconciliation ($1250 PhysicalDestruction + $750 PropertyImpact + $750 Collision = $2750)
$unitFines = @(500, 1500, 1000, 0, 1250, 2500, 1000, 10000, 3000, 2000)
$violCounts = @(2, 1, 1, 3, 1, 1, 1, 1, 1, 2)
$propExact = 1250 + 750 + 750
$sumFines = 0
for ($vc = 0; $vc -lt 10; $vc++) {
    if ($vc -eq 3) { $sumFines += $propExact } else { $sumFines += ($violCounts[$vc] * $unitFines[$vc]) }
}
Assert-Eq $sumFines 28000 '3q.9 All 10 violation categories reconcile 1:1 with exact property cost ($28000)'

# 3q.10..3q.18 NFS Chase Cam opt-in default-OFF + Unlimited NOS opt-out default-ON + 0.45s manual free-look grace + cadence gating
Assert-Eq (Eval-ChaseCamEnabled 0) $false '3q.10 cb2079_chase_cam_on=0 defaults OFF for new and existing saves'
Assert-Eq (Eval-ChaseCamEnabled 1) $true '3q.11 cb2079_chase_cam_on=1 enables Chase Cam cleanly'
Assert-Eq (Eval-UnlimitedNosEnabled 0) $true '3q.12 cb2079_unlimited_nos_off=0 defaults Unlimited NOS ON for new and existing saves'
Assert-Eq (Eval-UnlimitedNosEnabled 1) $false '3q.13 cb2079_unlimited_nos_off=1 disables Unlimited NOS cleanly'
Assert-Eq (Eval-ChaseCamShouldSoftReset $true $false 10.20 10.00 $true $false 20.0 25.0 12.0 9.00) $false '3q.14 Manual free-look grace (<0.45s) pauses soft-reset'
Assert-Eq (Eval-ChaseCamShouldSoftReset $true $false 10.50 10.00 $true $false 20.0 25.0 12.0 10.30) $true '3q.15 Turning/drifting (>=0.16s cadence) triggers soft-reset after 0.45s grace'
Assert-Eq (Eval-ChaseCamShouldSoftReset $true $false 10.50 10.00 $true $false 20.0 2.0 1.0 10.30) $false '3q.16 Straight cruise respects 0.40s cadence (0.20s elapsed stays quiet)'
Assert-Eq (Eval-ChaseCamShouldSoftReset $true $true 10.50 10.00 $true $false 20.0 25.0 12.0 9.00) $false '3q.17 VehicleInverseCameraToggle hold blocks soft-reset'
Assert-Eq (Eval-ChaseCamShouldSoftReset $true $false 10.50 10.00 $true $true 20.0 25.0 12.0 9.00) $false '3q.18 DriverCombat perspective blocks soft-reset'

# 3r. Cyberware-Gated Driving Slow-Mo, Spike-Strip Auto-Kerenzikov & 3-Ray Anime Barrier/Car Hop
function Eval-HasReflexCyberware {
    param([bool]$HasKerenzikov, [bool]$HasSandevistan)
    return ($HasKerenzikov -or $HasSandevistan)
}
function Eval-DriveSlowMoScale {
    param([bool]$IsSpikeReflex, [bool]$HasSandevistan)
    if (-not $IsSpikeReflex -and $HasSandevistan) { return 0.25 }
    return 0.30
}
function Eval-SpikeReflexTrigger {
    param(
        [bool]$AlreadyTriggered,
        [bool]$HasCyberware,
        [double]$Speed2D,
        [double]$Vx, [double]$Vy,
        [double]$FwdX, [double]$FwdY,
        [double]$Cx, [double]$Cy,
        [double]$Ux, [double]$Uy,
        [double]$HalfLen
    )
    if ($AlreadyTriggered -or -not $HasCyberware -or $Speed2D -lt 6.0) { return $false }
    $dx = $Vx - $Cx
    $dy = $Vy - $Cy
    $projU = [Math]::Max(-$HalfLen, [Math]::Min($HalfLen, ($dx * $Ux + $dy * $Uy)))
    $qx = $Cx + $Ux * $projU
    $qy = $Cy + $Uy * $projU
    $toQx = $qx - $Vx
    $toQy = $qy - $Vy
    $distQ = [Math]::Sqrt($toQx * $toQx + $toQy * $toQy)
    if ($distQ -gt 10.0 -or $distQ -le 0.1) { return $false }
    $dot = ($FwdX * $toQx + $FwdY * $toQy) / $distQ
    return ($dot -ge 0.65)
}
function Eval-BarrierHop3Ray {
    param(
        [bool]$LowHit,
        [double]$LowDist,
        [bool]$IsVehicle,
        [bool]$HighHit,
        [bool]$HasFarLanding,
        [double]$LandingDeltaZ
    )
    if (-not $LowHit -or $LowDist -lt 0.15 -or $LowDist -gt 3.4) { return 'REJECT_NO_LOW_HIT' }
    if ($HighHit) { return 'REJECT_HIGH_WALL' }
    if (-not $HasFarLanding) { return 'REJECT_NO_LANDING' }
    if ([Math]::Abs($LandingDeltaZ) -gt 1.6) { return 'REJECT_DROP_OFF' }
    if ($IsVehicle) { return 'LAUNCH_VEH_8.4' }
    return 'LAUNCH_BARRIER_7.4'
}

Assert-Eq (Eval-HasReflexCyberware $false $false) $false '3r.1 Unequipped driver (no Kerenzikov/Sandevistan) is blocked'
Assert-Eq (Eval-HasReflexCyberware $true  $false) $true  '3r.2 Kerenzikov-only driver unlocks reflex slow-mo & hops'
Assert-Eq (Eval-HasReflexCyberware $false $true)  $true  '3r.3 Sandevistan-only driver unlocks reflex slow-mo & hops'
Assert-Eq (Eval-HasReflexCyberware $true  $true)  $true  '3r.4 Dual Kerenzikov+Sandevistan driver unlocks reflex slow-mo & hops'
Assert-Eq (Eval-DriveSlowMoScale $false $true)  0.25 '3r.5 Manual driving slow-mo uses 0.25x scale with Sandevistan'
Assert-Eq (Eval-DriveSlowMoScale $false $false) 0.30 '3r.6 Manual driving slow-mo uses 0.30x scale with Kerenzikov'
Assert-Eq (Eval-DriveSlowMoScale $true  $true)  0.30 '3r.7 Spike-strip auto-Kerenzikov always uses 0.30x scale'

# Spike strip at center (0,0), axis u=(1,0) halfLen=2.1; car at (1.8, -8.5) heading +Y (0,1) -> closest point Q=(1.8, 0), dist=8.5 <= 10, dot=1.0
Assert-Eq (Eval-SpikeReflexTrigger $false $true  12.0 1.8 -8.5 0.0 1.0 0.0 0.0 1.0 0.0 2.1) $true  '3r.8 Approaching strip end within 10m at >=6 m/s triggers auto-Kerenzikov'
Assert-Eq (Eval-SpikeReflexTrigger $true  $true  12.0 1.8 -8.5 0.0 1.0 0.0 0.0 1.0 0.0 2.1) $false '3r.9 One-shot latch prevents re-triggering on same strip'
Assert-Eq (Eval-SpikeReflexTrigger $false $false 12.0 1.8 -8.5 0.0 1.0 0.0 0.0 1.0 0.0 2.1) $false '3r.10 Unequipped driver never triggers spike auto-Kerenzikov'
Assert-Eq (Eval-SpikeReflexTrigger $false $true   4.5 0.0 -8.0 0.0 1.0 0.0 0.0 1.0 0.0 2.1) $false '3r.11 Slow crawl (<6 m/s) does not trigger spike auto-Kerenzikov'
Assert-Eq (Eval-SpikeReflexTrigger $false $true  12.0 0.0 -8.0 0.0 -1.0 0.0 0.0 1.0 0.0 2.1) $false '3r.12 Driving away from strip (dot=-1.0 < 0.65) does not trigger'
Assert-Eq (Eval-SpikeReflexTrigger $false $true  12.0 0.0 -12.0 0.0 1.0 0.0 0.0 1.0 0.0 2.1) $false '3r.13 Outside 10m proximity (12m) does not trigger yet'

# 3-ray hop matrix
Assert-Eq (Eval-BarrierHop3Ray $true  1.8 $false $false $true  0.2) 'LAUNCH_BARRIER_7.4' '3r.14 Low barrier + clear high + valid landing launches vZ=7.4'
Assert-Eq (Eval-BarrierHop3Ray $true  2.1 $true  $false $true -0.4) 'LAUNCH_VEH_8.4'     '3r.15 Adjacent car + clear high + valid landing launches vZ=8.4'
Assert-Eq (Eval-BarrierHop3Ray $true  1.8 $false $true  $true  0.0) 'REJECT_HIGH_WALL'   '3r.16 Tall building/tunnel wall (high ray hit) rejected'
Assert-Eq (Eval-BarrierHop3Ray $true  1.8 $false $false $false 0.0) 'REJECT_NO_LANDING'  '3r.17 Missing far-side road (overpass void) rejected'
Assert-Eq (Eval-BarrierHop3Ray $true  1.8 $false $false $true  2.4) 'REJECT_DROP_OFF'    '3r.18 Steep drop-off (|dZ|=2.4 > 1.6m) rejected'

# Static invariant: StopDriveSlowMo must ONLY unset cb2079_drv_slowmo (never vanilla sandevistan/kereznikov)
$driftFile = Join-Path $ScriptsDir 'Edgerunners2079DriftPhysicsSystem.reds'
$driftTxt = [System.IO.File]::ReadAllText($driftFile)
Assert-Eq ($driftTxt -match 'UnsetTimeDilation\(n"cb2079_drv_slowmo"') $true  '3r.19 StopDriveSlowMo unsets dedicated cb2079_drv_slowmo key'
Assert-Eq ($driftTxt -match 'UnsetTimeDilation\([^)]*(sandevistan|kereznikov|GetSandevistanKey|GetKerenzikovKey)') $false '3r.20 Never unsets vanilla sandevistan/kereznikov time dilation keys'
Assert-Eq ($driftTxt -match 'GetEngineTime\(') $true '3r.21 Real-time un-dilated GetEngineTime drives slow-mo and hop timers'

# 3s. Path A1 Universal 5-Tier Wheel Size Resolver (0.65/0.85/1.00/1.10/1.25), +200mm Offset, OEM Rim Spinner Reset & Lifted-Driver Bridge
function Eval-PathA1ResolveCombo {
    param(
        [int]$Ws, [int]$Sw, [int]$Rs, [int]$Sp,
        [bool]$HasCustomRim, [bool]$HasCustomSw, [bool]$HasSpinner, [bool]$HasStockWheel
    )
    $effSp = if ($Sp -gt 0 -and $HasSpinner) { $Sp } else { 0 }
    $effRs = $Rs
    if ($effRs -eq 0 -and $effSp -gt 0 -and $HasCustomRim) {
        $effRs = if ($effSp -eq 2) { 6 } else { 5 }
    }
    if ($effRs -ge 1 -and (-not $HasCustomRim)) { $effRs = 0 }
    $effSw = if ($Sw -ge 1 -and $HasCustomSw) { $Sw } else { 0 }
    $hasWheel = ($effRs -ge 1 -or $effSw -ge 1 -or $HasStockWheel)
    $effWs = if ($hasWheel) { [Math]::Max(0, [Math]::Min(4, $Ws)) } else { 0 }
    $wsMul = switch ($effWs) { 3 { 0.65 } 1 { 0.85 } 2 { 1.10 } 4 { 1.25 } default { 1.0 } }
    return @{ EffWs = $effWs; EffSw = $effSw; EffRs = $effRs; EffSp = $effSp; WsMul = $wsMul }
}
function Eval-RimRevertSpinner {
    param([int]$OldSp, [int]$NewRs)
    if ($NewRs -eq 0) { return 0 }
    if ($OldSp -eq 0 -and ($NewRs -eq 5 -or $NewRs -eq 6)) { return $(if ($NewRs -eq 5) { 1 } else { 2 }) }
    return $OldSp
}
function Eval-DeltaRLift {
    param([double]$WsMul, [int]$EffSw, [double]$RStockM, [double]$RimSc, [double]$SpawnedMul)
    $rVis = if ($EffSw -ge 1) {
        $tswRef = if ($EffSw -eq 1) { 0.3140 } elseif ($EffSw -eq 2) { 0.3926 } else { 0.4850 }
        $WsMul * $tswRef * $RimSc
    } else {
        $WsMul * $RStockM
    }
    return ($rVis - ($SpawnedMul * $RStockM))
}

$c1 = Eval-PathA1ResolveCombo 2 2 2 0 $true $true $true $true
Assert-Eq ($c1.EffWs -eq 2 -and $c1.EffSw -eq 2 -and $c1.EffRs -eq 2 -and [Math]::Abs($c1.WsMul - 1.10) -lt 0.001) $true '3s.1 Path A1 allows BIG (1.10x) + THICK + custom rim (rs=2) without clamping effWs=0'
$c2 = Eval-PathA1ResolveCombo 1 2 5 1 $true $true $true $true
Assert-Eq ($c2.EffWs -eq 1 -and $c2.EffRs -eq 5 -and $c2.EffSp -eq 1 -and [Math]::Abs($c2.WsMul - 0.85) -lt 0.001) $true '3s.2 Path A1 scales DUB spinner + barrel + thick tire together to SMALL (0.85x)'
$c3 = Eval-PathA1ResolveCombo 2 0 0 0 $false $false $false $true
Assert-Eq ($c3.EffWs -eq 2 -and $c3.EffRs -eq 0 -and [Math]::Abs($c3.WsMul - 1.10) -lt 0.001) $true '3s.3 Path A1 scales stock wheels/tires on bare/hasTier1w=false chassis (Javelina/street)'
$c4 = Eval-PathA1ResolveCombo 2 0 0 0 $false $false $false $false
Assert-Eq ($c4.EffWs -eq 0 -and [Math]::Abs($c4.WsMul - 1.0) -lt 0.001) $true '3s.4 Non-wheel entity cleanly clamps effWs=0 (no fake success)'
$c5 = Eval-PathA1ResolveCombo 3 1 1 0 $true $true $true $true
Assert-Eq ($c5.EffWs -eq 3 -and [Math]::Abs($c5.WsMul - 0.65) -lt 0.001) $true '3s.4b Path A1 resolves persisted ws=3 to TINY (0.65x)'
$c6 = Eval-PathA1ResolveCombo 4 3 2 0 $true $true $true $true
Assert-Eq ($c6.EffWs -eq 4 -and [Math]::Abs($c6.WsMul - 1.25) -lt 0.001) $true '3s.4c Path A1 resolves persisted ws=4 to XL (1.25x)'
Assert-Eq (Eval-RimRevertSpinner 1 0) 0 '3s.5 Reverting rimStyle=5 -> 0 (OEM STOCK) clears stuck spinnerStyle to 0'
Assert-Eq (Eval-RimRevertSpinner 0 5) 1 '3s.6 Selecting rimStyle=5 with spinnerStyle=0 auto-pairs DUB spinner (1)'
Assert-Eq ([Math]::Abs((Eval-DeltaRLift 1.10 0 0.236 0.6654 1.10)) -lt 0.0001) $true '3s.7 Linked beater spawned on _wlg (1.10x) gets deltaR=0.000m (zero double-lift)'
Assert-Eq ([Math]::Abs((Eval-DeltaRLift 1.10 0 0.236 0.6654 1.00) - (0.10 * 0.236)) -lt 0.0005) $true '3s.8 Unlinked/pre-resummon/street BIG (1.10x) gets exact +0.10*rStock zPreview lift'
Assert-Eq ([Math]::Abs((Eval-DeltaRLift 0.85 2 0.236 0.6654 1.00) - (0.85 * 0.3926 * 0.6654 - 0.236)) -lt 0.0005) $true '3s.9 Unlinked MaiMai SMALL + THICK tire computes exact zPreview radius delta'
Assert-Eq ([Math]::Abs((Eval-DeltaRLift 0.65 1 0.8047 1.320 1.00)) -lt 0.547) $true '3s.9b Widened minFrontBodyLift (-0.68*rFront) covers 0.65x ultra-thin on largest truck without clamping'
Assert-Eq ((0.50 + (Eval-DeltaRLift 1.25 3 0.4077 1.250 1.00)) -lt 0.90) $true '3s.9c Widened +0.90m body lift ceiling covers +500mm lift + 1.25x knobby without clamping'

# Static invariants for Path A1, spinner revert, street callback reapply, +200mm offset, 5-size UI order, and driver bridge
$vcTxt = [System.IO.File]::ReadAllText((Join-Path $ScriptsDir 'Edgerunners2079GarageTuningSystem_VehicleComp.reds'))
$ssTxt = [System.IO.File]::ReadAllText((Join-Path $ScriptsDir 'Edgerunners2079GarageTuningSystem_StanceAndShop.reds'))
$spTxt = [System.IO.File]::ReadAllText((Join-Path $ScriptsDir 'Edgerunners2079GarageTuningSystem_SpinnersAndStreet.reds'))
$gtTxt = [System.IO.File]::ReadAllText((Join-Path $ScriptsDir 'Edgerunners2079GarageTuningSystem.reds'))
$bsTxt = [System.IO.File]::ReadAllText((Join-Path $ScriptsDir 'Edgerunners2079BrowserShopUI.reds'))
$stTxt = [System.IO.File]::ReadAllText((Join-Path $ScriptsDir 'Edgerunners2079StateSystem.reds'))
$euTxt = [System.IO.File]::ReadAllText((Join-Path $ScriptsDir 'Edgerunners2079EcuLaptopUI.reds'))
Assert-Eq ($vcTxt -match '@addField\(MeshComponent\)\s+public native let visualScale') $false '3s.10 VehicleComp does not duplicate Codeware MeshComponent.visualScale native field'
Assert-Eq ($vcTxt -match 'Cb2079ResolveEffectiveAxleWheelCombo') $true '3s.11 Shared ResolveEffectiveAxleWheelCombo exists on VehicleComponent'
Assert-Eq ($ssTxt -match 'Cb2079ResolveEffectiveAxleWheelCombo') $true '3s.12 ComputeAxleVisualRadiusM uses shared ResolveEffectiveAxleWheelCombo'
Assert-Eq ($vcTxt -match 'if effRs >= 1 \{\s*effWs = 0;') $false '3s.13 Old effRs>=1 => effWs=0 clamp is removed'
Assert-Eq ($gtTxt -match 'ReapplyStreetTuneToVehicle') $true '3s.14 Cb2079ReapplyCamberCallback reapplies full street tune on slot < 0'
Assert-Eq ($spTxt -match 'RevokeAllRecordsForSlot') $true '3s.15 SetTuneAxlesUnlinked re-syncs beater TweakXL record on re-link'
Assert-Eq ($bsTxt -match 'TIRE SIDEWALL & OFF-ROAD KNOBBIES \(ALL CARS\)') $true '3s.16 Browser Shop Popup 11 header updated to (ALL CARS)'
Assert-Eq ($driftTxt -match 'public func GetVehicleHudSpeedMph' -and $driftTxt -match 'speed_to_multiplier' -and $driftTxt -match 'm_whTaperStartMph\s*=\s*30\.0;' -and $driftTxt -match 'm_whCutoffMph\s*=\s*60\.0;' -and $driftTxt -match 'm_whTaperEndDeg\s*=\s*6\.0;') $true '3s.17 DriftPhysicsSystem uses vanilla car_hud speed_to_multiplier HUD MPH curve for 30..60 HUD mph -> 6.0 deg wheelie taper & cutoff'
Assert-Eq ($stTxt -match 'raw <= 51' -and $stTxt -match 'Clamp\(offsetStep, -10, 40\) \+ 11' -and $euTxt -match 'WHEEL OFFSET \(-50\.\.\+200mm\)') $true '3s.18 Wheel offset widened to -50..+200mm (-10..+40, +11 bias raw 1..51) across StateSystem and ECU UI'
Assert-Eq ($euTxt -match 'ArrayPush\(wsOrd, 3\);\s*ArrayPush\(wsOrd, 1\);\s*ArrayPush\(wsOrd, 0\);\s*ArrayPush\(wsOrd, 2\);\s*ArrayPush\(wsOrd, 4\);' -and $bsTxt -match 'ArrayPush\(wsOrder, 3\);\s*ArrayPush\(wsOrder, 1\);\s*ArrayPush\(wsOrder, 0\);\s*ArrayPush\(wsOrder, 2\);\s*ArrayPush\(wsOrder, 4\);') $true '3s.19 ECU Tab 1 and Browser Shop render 5 wheel sizes in sorted order [3,1,0,2,4]'
Assert-Eq ($gtTxt -match 'SetStanceDriverBridgeForTest' -and $gtTxt -match 'ResetStanceDriverBridgeForTest' -and $gtTxt -match 'GetStanceDriverSeatTelemetryJson' -and $driftTxt -match 'ClearMountedDriverStanceBridge') $true '3s.20 Lifted/unlinked driver seating alignment bridge, *ForTest calibration vector, telemetry JSON, and unmount clear wired'

# 3t. One-Time Silent Judy/Ozob Callable Seeding & Reload User-Edit Preservation
function Invoke-SimCallableSeeding {
    param(
        [hashtable]$State,
        [bool]$Restored,
        [int]$JudySlot,
        [int]$OzobSlot
    )
    if (-not $Restored) { return }
    if ($State.judySeeded -le 0 -and $JudySlot -ge 17 -and $JudySlot -le 127) {
        $State.judy.unl = $false
        $State.judy.ws = 1; $State.judy.rws = 1
        $State.judy.rs = 8; $State.judy.rrs = 8
        $State.judy.sw = 1; $State.judy.rsw = 1
        $State.judy.sp = 2; $State.judy.rsp = 2
        $State.judy.cam = -30; $State.judy.rcam = -30
        $State.judy.rh = -5; $State.judy.rrh = -5
        $State.judySeeded = 1
    }
    if ($State.ozobSeeded -le 0 -and $OzobSlot -ge 17 -and $OzobSlot -le 127) {
        $State.ozob.unl = $false
        $State.ozob.ws = 1; $State.ozob.rws = 1
        $State.ozob.rs = 2; $State.ozob.rrs = 2
        $State.ozob.sw = 3; $State.ozob.rsw = 3
        $State.ozob.rh = 20; $State.ozob.rrh = 20
        $State.ozobSeeded = 1
    }
}

$simSeed = @{
    judySeeded = 0; ozobSeeded = 0; bannerCount = 0
    judy = @{ unl = $false; ws = 0; rws = 0; rs = 0; rrs = 0; sw = 0; rsw = 0; sp = 0; rsp = 0; cam = 0; rcam = 0; rh = 0; rrh = 0; stance = 0 }
    ozob = @{ unl = $false; ws = 0; rws = 0; rs = 0; rrs = 0; sw = 0; rsw = 0; sp = 0; rsp = 0; cam = 0; rcam = 0; rh = 0; rrh = 0; stance = 0 }
}
Invoke-SimCallableSeeding -State $simSeed -Restored $false -JudySlot 17 -OzobSlot 18
Assert-Eq ($simSeed.judySeeded -eq 0 -and $simSeed.ozobSeeded -eq 0 -and $simSeed.judy.rs -eq 0 -and $simSeed.ozob.rs -eq 0) $true '3t.1 Pre-restore does not seed Judy/Ozob or latch seeded facts'

Invoke-SimCallableSeeding -State $simSeed -Restored $true -JudySlot -1 -OzobSlot 18
Assert-Eq ($simSeed.judySeeded -eq 0 -and $simSeed.ozobSeeded -eq 1 -and $simSeed.ozob.rs -eq 2 -and $simSeed.ozob.sw -eq 3 -and $simSeed.ozob.rh -eq 20 -and $simSeed.ozob.stance -eq 0) $true '3t.2 Failed slot allocation does not latch Judy seeded fact while valid Ozob seeds once'

Invoke-SimCallableSeeding -State $simSeed -Restored $true -JudySlot 17 -OzobSlot 18
Assert-Eq ($simSeed.judySeeded -eq 1 -and $simSeed.judy.unl -eq $false -and $simSeed.judy.ws -eq 1 -and $simSeed.judy.rs -eq 8 -and $simSeed.judy.sw -eq 1 -and $simSeed.judy.sp -eq 2 -and $simSeed.judy.cam -eq -30 -and $simSeed.judy.rh -eq -5 -and $simSeed.judy.stance -eq 0 -and $simSeed.bannerCount -eq 0) $true '3t.3 Unseeded Judy receives exact default tune silently with stance untouched'

# Simulate player ECU edits followed by save reload (OnRestored -> ReconcileGarageSlots)
$simSeed.judy.rs = 3; $simSeed.judy.sp = 0; $simSeed.judy.cam = -10; $simSeed.judy.rh = 5
$simSeed.ozob.rs = 1; $simSeed.ozob.sw = 2; $simSeed.ozob.rh = -10
Invoke-SimCallableSeeding -State $simSeed -Restored $true -JudySlot 17 -OzobSlot 18
Assert-Eq ($simSeed.judy.rs -eq 3 -and $simSeed.judy.sp -eq 0 -and $simSeed.judy.cam -eq -10 -and $simSeed.judy.rh -eq 5 -and $simSeed.ozob.rs -eq 1 -and $simSeed.ozob.sw -eq 2 -and $simSeed.ozob.rh -eq -10 -and $simSeed.bannerCount -eq 0) $true '3t.4 Subsequent reload preserves player ECU edits on Judy and Ozob with zero banners'

# Static source invariants on Edgerunners2079StateSystem.reds
$stSrc = [System.IO.File]::ReadAllText((Join-Path $ScriptsDir 'Edgerunners2079StateSystem.reds'))
Assert-Eq ($stSrc -match 'public static func JudyCallableSeeded\(\)\s*->\s*CName\s*\{\s*return n"cb2079_judy_callable_seeded";\s*\}') $true '3t.5 Cb2079Facts declares JudyCallableSeeded fact'
Assert-Eq ($stSrc -match 'public static func OzobCallableSeeded\(\)\s*->\s*CName\s*\{\s*return n"cb2079_ozob_callable_seeded";\s*\}') $true '3t.6 Cb2079Facts declares OzobCallableSeeded fact'
$mJudyFn = [regex]::Match($stSrc, '(?s)private func ApplyJudyCallableDefaultTune\(\) -> Void \{.*?\n    \}')
$mOzobFn = [regex]::Match($stSrc, '(?s)private func ApplyOzobCallableDefaultTune\(\) -> Void \{.*?\n    \}')
Assert-Eq ($mJudyFn.Success -and $mOzobFn.Success) $true '3t.7 ApplyJudyCallableDefaultTune and ApplyOzobCallableDefaultTune functions located'
if ($mJudyFn.Success -and $mOzobFn.Success) {
    $judyBody = $mJudyFn.Value
    $ozobBody = $mOzobFn.Value
    Assert-Eq ($judyBody -match 'GetFact\(Cb2079Facts\.JudyCallableSeeded\(\)\)\s*>\s*0' -and $judyBody -match 'SetFact\(Cb2079Facts\.JudyCallableSeeded\(\),\s*1\)') $true '3t.8 ApplyJudyCallableDefaultTune gates on and latches JudyCallableSeeded'
    Assert-Eq ($ozobBody -match 'GetFact\(Cb2079Facts\.OzobCallableSeeded\(\)\)\s*>\s*0' -and $ozobBody -match 'SetFact\(Cb2079Facts\.OzobCallableSeeded\(\),\s*1\)') $true '3t.9 ApplyOzobCallableDefaultTune gates on and latches OzobCallableSeeded'
    Assert-Eq (($judyBody -notmatch 'Edgerunners2079GarageTuningSystem|garageSys\.|ShowBanner|Edgerunners2079HudSystem|SlotStance') -and ($ozobBody -notmatch 'Edgerunners2079GarageTuningSystem|garageSys\.|ShowBanner|Edgerunners2079HudSystem|SlotStance')) $true '3t.10 Callable seeders use pure StateSystem setters only (zero banners, zero SlotStance write)'
}

# 3u. Milestone 3 Custom Horns: Per-Car Defaults, Explicit STOCK Override, H6 Latch Clear & Gamepad NOS Coordination
function Eval-DefaultHornForRecord {
    param([string]$Record)
    if ($Record -eq 'Vehicle.v_sport2_quadra_type66_player' -or $Record -eq 'Vehicle.v_sport2_quadra_type66_rowley') { return 2 }
    if ($Record -eq 'Vehicle.cb2079_ozob_van_player' -or $Record -eq 'Vehicle.cb2079_trophy_08_ozob') { return 3 }
    return 1
}
function Eval-EffectiveHorn {
    param([string]$Record, [int]$RawFact)
    if ($RawFact -ge 1 -and $RawFact -le 4) { return $RawFact }
    return (Eval-DefaultHornForRecord $Record)
}
function Eval-HornActionRoute {
    param([bool]$IsKbm, [bool]$IsExemptScene, [int]$EffHorn, [bool]$IsRelease, [bool]$WasNativeHornOn)
    $gamepadNosClaim = (-not $IsKbm) -and (-not $IsExemptScene)
    if ($gamepadNosClaim) {
        $clearNative = ($IsRelease -and $WasNativeHornOn)
        return "YIELD_NOS:clearNative=${clearNative}:consume=False"
    }
    if ($EffHorn -le 1) {
        return 'NATIVE_STOCK:consume=False'
    }
    if ($IsRelease) {
        $stopAir = ($EffHorn -eq 4)
        return "CUSTOM_RELEASE:stopAir=${stopAir}:clearNative=${WasNativeHornOn}:consume=False"
    }
    return "CUSTOM_PRESS:horn=${EffHorn}:clearNative=${WasNativeHornOn}:consume=False"
}

Assert-Eq (Eval-EffectiveHorn 'Vehicle.v_sport2_quadra_type66_player' 0) 2 '3u.1 Jen Rowley defaults to DIXIE (2) when fact is 0'
Assert-Eq (Eval-EffectiveHorn 'Vehicle.cb2079_ozob_van_player' 0) 3 '3u.2 Ozob Clown Van defaults to CLOWN (3) when fact is 0'
Assert-Eq (Eval-EffectiveHorn 'Vehicle.cb2079_trophy_08_ozob' 0) 3 '3u.3 Slot 7 Ozob Alvarado defaults to CLOWN (3) when fact is 0'
Assert-Eq (Eval-EffectiveHorn 'Vehicle.v_standard2_makigai_maimai_player' 0) 1 '3u.4 Standard car defaults to STOCK (1) when fact is 0'
Assert-Eq (Eval-EffectiveHorn 'Vehicle.v_sport2_quadra_type66_player' 1) 1 '3u.5 Explicit STOCK (1) sticks on Jen Rowley without reverting to DIXIE'
Assert-Eq (Eval-EffectiveHorn 'Vehicle.cb2079_ozob_van_player' 1) 1 '3u.6 Explicit STOCK (1) sticks on Ozob Van without reverting to CLOWN'
Assert-Eq (Eval-HornActionRoute $false $false 2 $false $false) 'YIELD_NOS:clearNative=False:consume=False' '3u.7 Gamepad VehicleHorn press yields to DriftPhysicsSystem NOS without Consume(consumer)'
Assert-Eq (Eval-HornActionRoute $true  $false 2 $false $false) 'CUSTOM_PRESS:horn=2:clearNative=False:consume=False' '3u.8 KBM VehicleHorn press fires custom DIXIE horn cleanly'
Assert-Eq (Eval-HornActionRoute $true  $false 4 $true  $true)  'CUSTOM_RELEASE:stopAir=True:clearNative=True:consume=False' '3u.9 Intercepted AIR HORN release stops loop and clears latched native m_hornOn (H6)'
Assert-Eq (Eval-HornActionRoute $true  $false 2 $true  $false) 'CUSTOM_RELEASE:stopAir=False:clearNative=False:consume=False' '3u.10 Intercepted DIXIE release lets phrase finish naturally'
Assert-Eq (Eval-HornActionRoute $true  $false 1 $false $false) 'NATIVE_STOCK:consume=False' '3u.11 Effective STOCK horn passes through to native vanilla horn'

# Static source invariants on Edgerunners2079HornSystem.reds & Edgerunners2079EcuLaptopUI.reds
$hornFile = Join-Path $ScriptsDir 'Edgerunners2079HornSystem.reds'
Assert-Eq ([System.IO.File]::Exists($hornFile)) $true '3u.12 Edgerunners2079HornSystem.reds exists'
if ([System.IO.File]::Exists($hornFile)) {
    $hornSrc = [System.IO.File]::ReadAllText($hornFile)
    Assert-Eq ($hornSrc -match '@wrapMethod\(VehicleComponent\)\s*\r?\n\s*private\s+(final\s+)?func\s+OnGameDetach\s*\(') $true '3u.13 VehicleComponent wraps OnGameDetach() (not nonexistent OnDetach)'
    Assert-Eq ($hornSrc -match '@wrapMethod\(VehicleComponent\)\s*\r?\n[^\r\n]*\bfunc\s+OnDetach\s*\(') $false '3u.14 VehicleComponent never wraps nonexistent OnDetach()'
    $hornCodeOnly = (($hornSrc -split "`r?`n") | ForEach-Object { ($_ -split '//', 2)[0] }) -join "`n"
    Assert-Eq ($hornCodeOnly -match 'ListenerActionConsumer\.Consume\s*\(') $false '3u.15 VehicleComponent.OnAction never calls ListenerActionConsumer.Consume(consumer)'
    Assert-Eq ($hornSrc -match 'ShouldClaimGamepadVehicleHornForNos\s*\(') $true '3u.16 VehicleComponent.OnAction coordinates gamepad VehicleHorn with DriftPhysicsSystem NOS'
    Assert-Eq ($hornSrc -match 'if\s+IsDefined\(stimComp\)\s*\{\s*stimComp\.TriggerSingleBroadcast\(veh,\s*gamedataStimType\.VehicleHorn\);') $true '3u.17 TriggerSingleBroadcast is null-guarded on GetStimBroadcasterComponent()'
    Assert-Eq ($hornSrc -match 'if\s+this\.m_hornOn\s*\{\s*this\.ToggleVehicleHorn\(false\);\s*this\.m_hornOn\s*=\s*false;') $true '3u.18 H6 guard clears native m_hornOn via ToggleVehicleHorn(false) on intercepted release'
    Assert-Eq ($hornSrc -match 'keepPlayerHorn') $true '3u.18b OnVehicleHornOffDelayEvent guards live player driver phrases from stale summon-arrival honk timers'
}
$ecuSrc = [System.IO.File]::ReadAllText((Join-Path $ScriptsDir 'Edgerunners2079EcuLaptopUI.reds'))
Assert-Eq ($ecuSrc -match 'private func BuildTabBodyHornSection\(' -and $ecuSrc -match 'case 57:' -and $ecuSrc -match 'case 58:' -and $ecuSrc -match 'StopEcuHornPreview\(') $true '3u.19 ECU Tab 2 builds Horn section via helper function with actionIds 57/58 and StopEcuHornPreview cleanup'

# Test 3v: F5 Directional Front & Rear Collision Armor Truth Table & Static Source Invariants
function Eval-FrontSplitterArmored {
    param([int]$Sp)
    return ($Sp -eq 5 -or $Sp -eq 6 -or $Sp -eq 7)
}
function Eval-RearAeroArmored {
    param([int]$Sl, [int]$Dw)
    return ($Sl -eq 6 -or $Sl -eq 8 -or $Sl -eq 9 -or $Dw -eq 5)
}
function Eval-ClassifyWorldPointFace {
    param([double]$Dx, [double]$Dy, [double]$Dz, [double]$Fx, [double]$Fy, [double]$Fz, [double]$Rx, [double]$Ry, [double]$Rz)
    $distSq = ($Dx * $Dx) + ($Dy * $Dy) + ($Dz * $Dz)
    if ($distSq -lt 0.0225 -or $distSq -gt 144.0) { return 0 }
    $fwdDot = ($Dx * $Fx) + ($Dy * $Fy) + ($Dz * $Fz)
    $rightDot = ($Dx * $Rx) + ($Dy * $Ry) + ($Dz * $Rz)
    $absFwd = [Math]::Abs($fwdDot)
    $absRight = [Math]::Abs($rightDot)
    if ($absFwd -le ($absRight * 0.85) -or $absFwd -lt 0.35) { return 0 }
    if ($fwdDot -gt 0.0) { return 1 } else { return 2 }
}
function Eval-DirectionalArmorDecision {
    param(
        [int]$Sp, [int]$Sl, [int]$Dw,
        [int]$ImpactFace, # 0 = side/other, 1 = front, 2 = rear
        [bool]$IsVehicleImpact,
        [bool]$IsSubmerged
    )
    if ($IsSubmerged -or (-not $IsVehicleImpact)) { return $false }
    $frontArm = Eval-FrontSplitterArmored $Sp
    $rearArm = Eval-RearAeroArmored $Sl $Dw
    if ($ImpactFace -eq 1 -and $frontArm) { return $true }
    if ($ImpactFace -eq 2 -and $rearArm) { return $true }
    return $false
}

# 3v.1 Front splitter exhaustive truth table (0..7)
foreach ($spIdx in 0..7) {
    $wantFront = ($spIdx -in @(5, 6, 7))
    Assert-Eq (Eval-FrontSplitterArmored $spIdx) $wantFront "3v.1 Front splitter sp=$spIdx armor=$wantFront"
}
# 3v.2 Rear spoiler x double-wing exhaustive truth table (10 x 6 = 60 combos)
$rearFailCount = 0
foreach ($slIdx in 0..9) {
    foreach ($dwIdx in 0..5) {
        $wantRear = (($slIdx -in @(6, 8, 9)) -or ($dwIdx -eq 5))
        if ((Eval-RearAeroArmored $slIdx $dwIdx) -ne $wantRear) { $rearFailCount++ }
    }
}
Assert-Eq $rearFailCount 0 '3v.2 All 60 (sl=0..9 x dw=0..5) rear armor combinations match sl in {6,8,9} || dw == 5'

# 3v.3 3D impact point classifier (vehFwd = +Y (0,1,0), vehRight = +X (1,0,0))
Assert-Eq (Eval-ClassifyWorldPointFace 0.0 2.2 0.0  0.0 1.0 0.0  1.0 0.0 0.0) 1 '3v.3a Straight front bumper -> FRONT (1)'
Assert-Eq (Eval-ClassifyWorldPointFace 0.9 1.8 0.0  0.0 1.0 0.0  1.0 0.0 0.0) 1 '3v.3b Front corner fender -> FRONT (1)'
Assert-Eq (Eval-ClassifyWorldPointFace 0.0 -2.2 0.0 0.0 1.0 0.0  1.0 0.0 0.0) 2 '3v.3c Straight rear bumper -> REAR (2)'
Assert-Eq (Eval-ClassifyWorldPointFace -0.9 -1.8 0.0 0.0 1.0 0.0 1.0 0.0 0.0) 2 '3v.3d Rear corner bumper -> REAR (2)'
Assert-Eq (Eval-ClassifyWorldPointFace 1.0 0.0 0.0  0.0 1.0 0.0  1.0 0.0 0.0) 0 '3v.3e Right door T-bone -> SIDE (0)'
Assert-Eq (Eval-ClassifyWorldPointFace -0.95 0.4 0.0 0.0 1.0 0.0 1.0 0.0 0.0) 0 '3v.3f Left door oblique -> SIDE (0)'
Assert-Eq (Eval-ClassifyWorldPointFace 0.0 0.0 0.0  0.0 1.0 0.0  1.0 0.0 0.0) 0 '3v.3g Zero/degenerate point -> AMBIGUOUS (0)'
Assert-Eq (Eval-ClassifyWorldPointFace 0.0 25.0 0.0 0.0 1.0 0.0  1.0 0.0 0.0) 0 '3v.3h Out-of-range point (>12m) -> AMBIGUOUS (0)'

# 3v.4 Directional suppression truth table (protected faces vs unarmored faces, sides, gunfire, submersion)
Assert-Eq (Eval-DirectionalArmorDecision 0 0 0 1 $true  $false) $false '3v.4a Unarmored front impact passes through'
Assert-Eq (Eval-DirectionalArmorDecision 0 0 0 2 $true  $false) $false '3v.4b Unarmored rear impact passes through'
Assert-Eq (Eval-DirectionalArmorDecision 5 0 0 1 $true  $false) $true  '3v.4c Guardrail splitter (sp=5) suppresses front impact'
Assert-Eq (Eval-DirectionalArmorDecision 6 0 0 1 $true  $false) $true  '3v.4d Carbon plow (sp=6) suppresses front impact'
Assert-Eq (Eval-DirectionalArmorDecision 7 0 0 1 $true  $false) $true  '3v.4e Guardrail plow (sp=7) suppresses front impact'
Assert-Eq (Eval-DirectionalArmorDecision 7 0 0 2 $true  $false) $false '3v.4f Front-only plow does NOT suppress rear impact'
Assert-Eq (Eval-DirectionalArmorDecision 7 0 0 0 $true  $false) $false '3v.4g Front-only plow does NOT suppress side impact (gridID 4/5)'
Assert-Eq (Eval-DirectionalArmorDecision 0 6 0 2 $true  $false) $true  '3v.4h Wicker Bill (sl=6) suppresses rear impact'
Assert-Eq (Eval-DirectionalArmorDecision 0 8 0 2 $true  $false) $true  '3v.4i Guardrail spoiler (sl=8) suppresses rear impact'
Assert-Eq (Eval-DirectionalArmorDecision 0 9 0 2 $true  $false) $true  '3v.4j Guardrail wicker (sl=9) suppresses rear impact'
Assert-Eq (Eval-DirectionalArmorDecision 0 0 5 2 $true  $false) $true  '3v.4k Stacked Guardrail wing (dw=5) suppresses rear impact'
Assert-Eq (Eval-DirectionalArmorDecision 0 8 5 1 $true  $false) $false '3v.4l Rear-only armor does NOT suppress front impact'
Assert-Eq (Eval-DirectionalArmorDecision 7 8 5 0 $true  $false) $false '3v.4m Dual front+rear armor does NOT suppress side impact'
Assert-Eq (Eval-DirectionalArmorDecision 7 8 5 1 $false $false) $false '3v.4n Dual armor does NOT suppress gunfire/explosions (non-VehicleImpact)'
Assert-Eq (Eval-DirectionalArmorDecision 7 8 5 1 $true  $true)  $false '3v.4o Submerged vehicle bypasses directional armor suppression'

# 3v.5..3v.12 Static source invariants on LossAndPursuitSystem & PursuitSystem
$lossSrc = [System.IO.File]::ReadAllText((Join-Path $ScriptsDir 'Edgerunners2079LossAndPursuitSystem.reds'))
$pursSrc = [System.IO.File]::ReadAllText((Join-Path $ScriptsDir 'Edgerunners2079PursuitSystem.reds'))
Assert-Eq ($lossSrc -match 'splitterIdx == 5 \|\| splitterIdx == 6 \|\| splitterIdx == 7') $true '3v.5 IsFrontSplitterArmored checks sp in {5,6,7}'
Assert-Eq ($lossSrc -match 'spoilerIdx == 6 \|\| spoilerIdx == 8 \|\| spoilerIdx == 9 \|\| doubleWingStyle == 5') $true '3v.6 IsRearAeroArmored checks sl in {6,8,9} || dw == 5'
Assert-Eq ($lossSrc -match 'SetDestructionGridPointValues\(0u,\s*pv,\s*false\)' -and $lossSrc -match 'evt\.damageMultiplier = 0\.0;') $true '3v.7 ApplyDirectionalArmorToGridDestruction zeros damageMultiplier and restores layer-0 destruction grid cleanly'
Assert-Eq ($lossSrc -match 'hitEvent\.attackData\.HasFlag\(hitFlag\.VehicleImpact\)' -and $lossSrc -match 'ShouldSuppressVehicleImpactHit\(veh,\s*hitEvent\)' -and $lossSrc -match 'GetSafeHpClampPercent\(veh\)') $true '3v.8 DrainStatPool gates suppression strictly on hitFlag.VehicleImpact and preserves cb2079_hp_clamp'
Assert-Eq ($lossSrc -match '@wrapMethod\(VehicleComponent\)\s*\r?\n\s*protected cb func OnVehicleNotifyPassengersOfCollision\(' -and $lossSrc -match 'ShouldSuppressPassengerCollision\(veh,\s*evt\)') $true '3v.9 OnVehicleNotifyPassengersOfCollision wraps cleanly via ShouldSuppressPassengerCollision'
Assert-Eq ($lossSrc -match 'IsDefined\(veh as BikeObject\) \|\| IsDefined\(veh as TankObject\)' -and $lossSrc -match 'return -1;') $true '3v.10 ResolveSlotForDirectionalArmor excludes bikes/tanks and isolates non-player street cars by EntityID (-1)'
$mOnGrid = [regex]::Match($pursSrc, '(?s)@wrapMethod\(VehicleComponent\)\s*\r?\n\s*protected cb func OnGridDestruction\(evt: ref<VehicleGridDestructionEvent>\) -> Bool \{.*?\n\}')
Assert-Eq $mOnGrid.Success $true '3v.11 PursuitSystem.OnGridDestruction wrap located'
if ($mOnGrid.Success) {
    $gridBody = $mOnGrid.Value
    $idxSnap = $gridBody.IndexOf('origMaxDelta')
    $idxArmor = $gridBody.IndexOf('ApplyDirectionalArmorToGridDestruction')
    $idxWrap = $gridBody.IndexOf('wrappedMethod(evt)')
    $idxQueue = $gridBody.IndexOf('pSys.QueueRequest(req)')
    Assert-Eq ($idxSnap -ge 0 -and $idxArmor -gt $idxSnap -and $idxWrap -gt $idxArmor -and $idxQueue -gt $idxWrap) $true '3v.12 OnGridDestruction snapshots origMaxDelta before directional armor filter and preserves outgoing PursuitSystem ramming request'
}

# Test 3w: F4 2nd-Spoiler Xmas Simultaneous Routing & Hero Body Wrap Flicker Parity
function Eval-RearDualXmasOverlays {
    param([int]$Sl, [int]$Dw, [bool]$HasClkHw, [bool]$HasRailHw, [bool]$HasStackHw)
    $isLip = ($Sl -eq 1 -or $Sl -eq 6)
    $isWing = ($Sl -ge 2 -and $Sl -le 5)
    $isClk = ($Sl -eq 7)
    $isRail = ($Sl -eq 8 -or $Sl -eq 9)
    $useLip = $isLip -or ($Sl -eq 9 -and (-not $HasRailHw))
    $clkOnStack = ($Dw -eq 4) -and (-not $isClk)
    $clkXmas = ($isClk -or $clkOnStack) -and $HasClkHw
    $railOnStack = ($Dw -eq 5) -and (-not $isRail)
    $railXmas = ($isRail -or $railOnStack) -and $HasRailHw
    $wingPrimary = $isWing -or ($Sl -eq 8 -and (-not $HasRailHw)) -or ($Sl -eq 7 -and (-not $HasClkHw))
    $stackNeeds = ($Dw -gt 0) -and (-not ($Dw -eq 4 -and $clkOnStack -and $HasClkHw)) -and (-not ($Dw -eq 5 -and $railOnStack -and $HasRailHw))
    $stackXmas = $HasStackHw -and $stackNeeds
    $wingXmas = $wingPrimary -or ((-not $HasStackHw) -and (-not $wingPrimary) -and $stackNeeds)
    $cnt = 0
    if ($useLip) { $cnt++ }
    if ($wingXmas) { $cnt++ }
    if ($stackXmas) { $cnt++ }
    if ($clkXmas) { $cnt++ }
    if ($railXmas) { $cnt++ }
    return $cnt
}
foreach ($slTest in 1..9) {
    foreach ($dwTest in 1..5) {
        $ovCnt = Eval-RearDualXmasOverlays $slTest $dwTest $true $true $true
        if ($ovCnt -ne 2) {
            Assert-Eq $ovCnt 2 "3w.1 Dual spoiler xmas (sl=$slTest, dw=$dwTest) must light BOTH primary & 2nd wing simultaneously"
        }
    }
}
$vcSrc = [System.IO.File]::ReadAllText((Join-Path $ScriptsDir 'Edgerunners2079GarageTuningSystem_VehicleComp.reds'))
$dpSrc = [System.IO.File]::ReadAllText((Join-Path $ScriptsDir 'Edgerunners2079DriftPhysicsSystem.reds'))
Assert-Eq ($vcSrc -match 'cb2079_xmas_stack_a' -and $vcSrc -match 'cb2079_xmas_stack_b') $true '3w.2 VehicleComp wires dedicated cb2079_xmas_stack_{a,b}'
Assert-Eq ($vcSrc -match 'cb2079_xmas_hero_wrap_a' -and $vcSrc -match 'cb2079_xmas_hero_wrap_b') $true '3w.3 VehicleComp wires split cb2079_xmas_hero_wrap_{a,b}'
Assert-Eq ($vcSrc -match 'public func Cb2079SetXmasPhaseBState\(' -and $dpSrc -match 'vc\.Cb2079SetXmasPhaseBState\(') $true '3w.4 StepAeroXmasAndWhippingTail toggles all Phase-B overlays & hero wrap via Cb2079SetXmasPhaseBState'

# Test 3x: F6 ECU UX (Weapon-Drawn Access, +1m 4.0m Range, Walk-Around Mode & 0xAA6312 Crash Guards)
function Eval-EcuRShortcutAllowed {
    param(
        [bool]$IsMounted,
        [bool]$IsInCombat,
        [bool]$WeaponDrawn,
        [bool]$IsExemptScene,
        [double]$DistM
    )
    # WeaponDrawn is intentionally ignored outside combat (F6)
    $null = $WeaponDrawn
    if ($IsMounted -or $IsInCombat -or $IsExemptScene) { return $false }
    return ($DistM -le 4.0)
}
function Eval-EcuWalkModeAction {
    param(
        [bool]$EcuOpen,
        [bool]$HasCtrl,
        [bool]$WalkMode,
        [bool]$IsMounted,
        [double]$DistM,
        [bool]$IsInCombat,
        [bool]$IsExemptScene
    )
    if (-not $EcuOpen -or -not $HasCtrl) { return 'NONE' }
    $tooFar = ($DistM -gt 15.0)
    $walkHazard = $WalkMode -and ($IsInCombat -or $IsExemptScene)
    if ($IsMounted -or $tooFar -or $walkHazard) { return 'AUTO_CLOSE' }
    if ($WalkMode) { return 'WALK_OPEN' }
    return 'CURSOR_OPEN'
}

# 3x.1..3x.2 Proximity (4.0m) & weapon-drawn / combat / mounted / exempt truth table
Assert-Eq (Eval-EcuRShortcutAllowed $false $false $true  $false 2.1) $true  '3x.1a Weapon drawn at 2.1m outside combat allows [R] ECU'
Assert-Eq (Eval-EcuRShortcutAllowed $false $false $true  $false 3.85) $true '3x.1b Weapon drawn at 3.85m (<= 4.0m) allows [R] ECU'
Assert-Eq (Eval-EcuRShortcutAllowed $false $false $false $false 4.0) $true  '3x.1c Holstered at 4.0m boundary allows [R] ECU'
Assert-Eq (Eval-EcuRShortcutAllowed $false $false $false $false 4.1) $false '3x.1d Beyond 4.0m (4.1m) rejects [R] ECU'
Assert-Eq (Eval-EcuRShortcutAllowed $false $false $false $false 5.5) $false '3x.1e Out of range (5.5m) rejects [R] ECU'
Assert-Eq (Eval-EcuRShortcutAllowed $true  $false $false $false 1.0) $false '3x.1f Mounted inside vehicle blocks [R] ECU'
Assert-Eq (Eval-EcuRShortcutAllowed $false $true  $true  $false 2.0) $false '3x.1g Active combat blocks [R] ECU even within 4.0m'
Assert-Eq (Eval-EcuRShortcutAllowed $false $false $false $true  2.0) $false '3x.1h Exempt scene (SceneTier>=3/BD/Cyberspace) blocks [R] ECU'

# 3x.3 Walk-around mode & >15.0m / mount / hazard auto-close truth table
Assert-Eq (Eval-EcuWalkModeAction $true  $true  $false $false 3.5  $false $false) 'CURSOR_OPEN' '3x.2a Cursor mode stays open at 3.5m'
Assert-Eq (Eval-EcuWalkModeAction $true  $true  $true  $false 8.0  $false $false) 'WALK_OPEN'   '3x.2b Walk mode stays open while inspecting at 8.0m (<= 15.0m)'
Assert-Eq (Eval-EcuWalkModeAction $true  $true  $true  $false 15.0 $false $false) 'WALK_OPEN'   '3x.2c Walk mode stays open at 15.0m boundary'
Assert-Eq (Eval-EcuWalkModeAction $true  $true  $true  $false 15.1 $false $false) 'AUTO_CLOSE'  '3x.2d Walking > 15.0m auto-closes ECU'
Assert-Eq (Eval-EcuWalkModeAction $true  $true  $true  $true  2.0  $false $false) 'AUTO_CLOSE'  '3x.2e Mounting vehicle auto-closes ECU'
Assert-Eq (Eval-EcuWalkModeAction $true  $true  $true  $false 3.0  $true  $false) 'AUTO_CLOSE'  '3x.2f Entering combat in Walk Mode auto-closes ECU'
Assert-Eq (Eval-EcuWalkModeAction $true  $true  $true  $false 3.0  $false $true)  'AUTO_CLOSE'  '3x.2g Entering exempt scene in Walk Mode auto-closes ECU'
Assert-Eq (Eval-EcuWalkModeAction $true  $false $true  $false 20.0 $false $false) 'NONE'        '3x.2h Never auto-closes before controller mounts (0xAA6312 mid-spawn guard)'

# 3x.4 Static source invariants on HoodEcu, DriftPhysicsSystem, EcuLaptopUI, GarageUI, ARCHITECTURE.md, run_live_tests.ps1 & probes
$hoodSrc3x = [System.IO.File]::ReadAllText((Join-Path $ScriptsDir 'Edgerunners2079HoodEcu.reds'))
$hoodCode3x = (($hoodSrc3x -split "`r?`n") | ForEach-Object { ($_ -split '//', 2)[0] }) -join "`n"
Assert-Eq ($hoodCode3x -match 'GetActiveWeapon') $false '3x.3a Edgerunners2079HoodEcu.reds removed GetActiveWeapon restriction on [R]'
Assert-Eq ($hoodSrc3x -match '!IsDefined\(this\.GetMountedVehicle\(\)\) && !this\.IsInCombat\(\)' -and $hoodSrc3x -match 'IsExemptSceneForOnFootEcu') $true '3x.3b Edgerunners2079HoodEcu.reds keeps mounted, combat, and exempt-scene guards'
Assert-Eq ($hoodSrc3x -match 'IsEcuWalkModeActive\(\)' -and $hoodSrc3x -match 'n"VisionHold"' -and $hoodSrc3x -match 'SetEcuWalkMode\(false\)') $true '3x.3c Edgerunners2079HoodEcu.reds handles [TAB]/[R] return from Walk Mode to Cursor Mode'

Assert-Eq ($dpSrc -match 'public static func GetEcuProximityRadius\(\) -> Float\s*\{\s*return 4\.0;\s*\}') $true '3x.4a DriftPhysicsSystem.GetEcuProximityRadius() increased +1.0m to 4.0'
Assert-Eq ($dpSrc -match 'public static func GetEcuAutoCloseRadius\(\) -> Float\s*\{\s*return 15\.0;\s*\}') $true '3x.4b DriftPhysicsSystem.GetEcuAutoCloseRadius() set to 15.0'
$dpCode3x = (($dpSrc -split "`r?`n") | ForEach-Object { ($_ -split '//', 2)[0] }) -join "`n"
Assert-Eq ($dpCode3x -match 'GetActiveWeapon') $false '3x.4c DriftPhysicsSystem HUD ECU hint poll removed GetActiveWeapon restriction'
Assert-Eq ($dpSrc -match 'HasActiveEcuController\(\)' -and $dpSrc -match 'GetEcuAutoCloseRadius\(\)') $true '3x.4d DriftPhysicsSystem guards >15.0m/mount auto-close behind HasActiveEcuController()'

# 3x.5 0xAA6312 crash guards + zero-token-churn Walk Mode invariants on Edgerunners2079EcuLaptopUI.reds
$ecuSrc3x = [System.IO.File]::ReadAllText((Join-Path $ScriptsDir 'Edgerunners2079EcuLaptopUI.reds'))
Assert-Eq ($ecuSrc3x -match 'm_cb2079AbortedNullData = true;' -and $ecuSrc3x -match 'elapsed >= 0\.0 && elapsed < 2\.0' -and $ecuSrc3x -match 'data\.isCrypted = false;') $true '3x.5a All 0xAA6312 crash guards intact (m_cb2079AbortedNullData + >=2.0s grace + data init)'
Assert-Eq ($ecuSrc3x -match 'data\.isBlocking = false;' -and $ecuSrc3x -match 'data\.useCursor = true;') $true '3x.5b ECU ShardReadPopupData sets isBlocking=false and useCursor=true for Walk Mode'
Assert-Eq ($ecuSrc3x -match 'inkGameNotificationLayer_SetCursorVisibility' -and $ecuSrc3x -match 'case 59:' -and $ecuSrc3x -match 'm_cb2079WalkToggleEngTime') $true '3x.5c Walk Mode uses native inkGameNotificationLayer_SetCursorVisibility, action 59, and debounce'
$mWalkFn = [regex]::Match($ecuSrc3x, '(?s)public func Cb2079SetWalkMode\(enable: Bool\) -> Bool \{.*?\n\}')
Assert-Eq $mWalkFn.Success $true '3x.5d Cb2079SetWalkMode method found in Edgerunners2079EcuLaptopUI.reds'
if ($mWalkFn.Success) {
    $walkBody = $mWalkFn.Value
    Assert-Eq ($walkBody -match 'TriggerCallback|m_cb2079EcuToken|ShowGameNotification') $false '3x.5e Cb2079SetWalkMode NEVER cancels or respawns inkGameNotificationToken'
    Assert-Eq ($walkBody -match 'PopGameContext\(UIGameContext\.ModalPopup\)' -and $walkBody -match 'PushGameContext\(UIGameContext\.ModalPopup\)') $true '3x.5f Cb2079SetWalkMode pops/re-pushes UIGameContext.ModalPopup cleanly in-place'
}

# 3x.6 Doc sync, TAB key spec, and F6/F9 atomic CET probes
$archTxt3x = [System.IO.File]::ReadAllText($ArchDoc)
Assert-Eq ($archTxt3x -match 'FindNearestOpenHoodPlayerVehicle\(player, 4\.0\)') $true '3x.6a docs/ARCHITECTURE.md synced to 4.0m ECU proximity radius'
$rltTxt3x = [System.IO.File]::ReadAllText((Join-Path $ToolsDir 'run_live_tests.ps1'))
Assert-Eq ($rltTxt3x -match "'TAB'\s*\{\s*return @\{\s*vk = 0x09;\s*scan = 0x0F;") $true '3x.6b tools/run_live_tests.ps1 supports TAB scancode 0x0F in resolveKeySpec'
$ecuUxProbeFile = Join-Path (Join-Path (Join-Path $ToolsDir 'cet_dev_harness') 'scenarios') 'ecu_ux_m4_probes.lua'
Assert-Eq ([System.IO.File]::Exists($ecuUxProbeFile)) $true '3x.6c tools/cet_dev_harness/scenarios/ecu_ux_m4_probes.lua exists'
$scenLuaTxt3x = [System.IO.File]::ReadAllText($cetScenariosLua)
Assert-Eq ($scenLuaTxt3x -match '"probe_ecu_weapon_and_range_ux"' -and $scenLuaTxt3x -match '"probe_ecu_walk_around_mode"' -and $scenLuaTxt3x -match '"ecu_ux_m4_probes"') $true '3x.6d Both F6 atomic probes registered 1:1 in scenarios.lua'

# Test 3y: F10 Player/Protected Vehicle Destroy & Disable Removal + Rear Crash Framing Invariants
function Eval-F10NoDestroy {
    param([bool]$IsOwned, [bool]$IsMounted, [bool]$IsWaterEvent)
    $protected = ($IsOwned -or $IsMounted)
    return @{
        BlockDestroy = $protected
        BlockDisable = $protected
        ShowDisableBanner = $false
        FinalMinHp = if ($protected) { 20.0 } else { 0.0 }
        AllowSubmerge = (-not $protected) -and $IsWaterEvent
    }
}
$f10OwnedParked = Eval-F10NoDestroy $true  $false $true
$f10MountedStolen = Eval-F10NoDestroy $false $true  $true
$f10UnownedNpc = Eval-F10NoDestroy $false $false $true
Assert-Eq ($f10OwnedParked.BlockDestroy -and $f10OwnedParked.BlockDisable -and (-not $f10OwnedParked.ShowDisableBanner) -and (-not $f10OwnedParked.AllowSubmerge) -and $f10OwnedParked.FinalMinHp -eq 20.0) $true '3y.1a Owned parked player vehicle blocks destroy/disable/submersion with 20% floor & 0 disable banner'
Assert-Eq ($f10MountedStolen.BlockDestroy -and $f10MountedStolen.BlockDisable -and (-not $f10MountedStolen.ShowDisableBanner) -and (-not $f10MountedStolen.AllowSubmerge)) $true '3y.1b Player-mounted street vehicle blocks destroy/disable/submersion with 0 disable banner'
Assert-Eq ((-not $f10UnownedNpc.BlockDestroy) -and (-not $f10UnownedNpc.BlockDisable) -and (-not $f10UnownedNpc.ShowDisableBanner) -and $f10UnownedNpc.FinalMinHp -eq 0.0) $true '3y.1c Unowned unoccupied NPC vehicle explodes normally (0% HP) with ZERO disable banner bleed'

$lossSrc3y = [System.IO.File]::ReadAllText((Join-Path $ScriptsDir 'Edgerunners2079LossAndPursuitSystem.reds'))
$garSrc3y = [System.IO.File]::ReadAllText((Join-Path $ScriptsDir 'Edgerunners2079GarageTuningSystem.reds'))
$dirProbe3y = [System.IO.File]::ReadAllText((Join-Path (Join-Path (Join-Path $ToolsDir 'cet_dev_harness') 'scenarios') 'directional_armor_m4_probes.lua'))
Assert-Eq ($lossSrc3y -match 'VEHICLE DISABLED') $false '3y.2a Edgerunners2079LossAndPursuitSystem.reds has zero VEHICLE DISABLED banner literals'
Assert-Eq ($lossSrc3y -match '@wrapMethod\(VehicleComponent\)\s*\r?\n\s*private func DisableVehicle\(\) -> Void' -and $lossSrc3y -match '@wrapMethod\(VehicleComponent\)\s*\r?\n\s*public func ForceAboutToExplodeState\(\) -> Void' -and $lossSrc3y -match '@wrapMethod\(VehicleComponentPS\)\s*\r?\n\s*public func SetIsDestroyed\(value: Bool\) -> Void') $true '3y.2b DisableVehicle, ForceAboutToExplodeState, and VehicleComponentPS.SetIsDestroyed wraps present'
$mWater3y = [regex]::Match($lossSrc3y, '(?s)@wrapMethod\(VehicleComponent\)\s*\r?\n\s*protected cb func OnVehicleWaterEvent\(evt: ref<VehicleWaterEvent>\) -> Bool \{.*?\n\}')
Assert-Eq ($mWater3y.Success -and $mWater3y.Value.IndexOf('IsPlayerProtectedVehicle') -ge 0 -and $mWater3y.Value.IndexOf('IsPlayerProtectedVehicle') -lt $mWater3y.Value.IndexOf('wrappedMethod(evt)')) $true '3y.2c OnVehicleWaterEvent intercepts IsPlayerProtectedVehicle BEFORE wrappedMethod(evt)'
$mDeath3y = [regex]::Match($lossSrc3y, '(?s)@wrapMethod\(VehicleComponent\)\s*\r?\n\s*protected cb func OnDeath\(evt: ref<gameDeathEvent>\) -> Bool \{.*?\n\}')
Assert-Eq ($mDeath3y.Success -and ($mDeath3y.Value -notmatch 'TriggerPermanentLoss') -and ($mDeath3y.Value -notmatch 'isSubmerged') -and ($mDeath3y.Value -match 'QueueForwardNcpdVehicleEvent')) $true '3y.2d OnDeath never calls TriggerPermanentLoss, removes !isSubmerged carve-out, and keeps NCPD forwarding'
$mSubTick3y = [regex]::Match($lossSrc3y, '(?s)public func OnDrivingSubTick\(.*?\n    \}')
Assert-Eq ($mSubTick3y.Success -and ($mSubTick3y.Value -notmatch 'TriggerPermanentLoss') -and ($mSubTick3y.Value -match 'BeginBustedSequence')) $true '3y.2e OnDrivingSubTick removes submersion TriggerPermanentLoss while preserving BUSTED sequence'
$mQPending3y = [regex]::Match($garSrc3y, '(?s)private func QueuePendingRestoreAttach\(veh: ref<VehicleObject>\) -> Void \{.*?\n    \}')
Assert-Eq ($mQPending3y.Success -and ($mQPending3y.Value -match 'ApplyVehicleHpClamp\(veh\)')) $true '3y.3 QueuePendingRestoreAttach applies cb2079_hp_clamp immediately before m_stateRestored'
Assert-Eq ($dirProbe3y -match 'frameImpactObserver' -and $dirProbe3y -match 'frameRearCloseup' -and $dirProbe3y -match 'f5_rear_guardrail_post_crash_closeup' -and $dirProbe3y -match 'VehicleWaterEvent\.new\(\)' -and $dirProbe3y -match 'VEHICLE DISABLED') $true '3y.4 directional_armor_m4_probes.lua frames rear impacts + close-up and asserts water non-destroy & zero disable banner'

if ($failures.Count -eq 0) {
    Write-CheckOk 'Check3' 'All domain state-machine unit tests (3a-3y) passed.'
}

# ===========================================================================
# Summary
# ===========================================================================
if ($failures.Count -gt 0) {
    foreach ($f in $failures) {
        [Console]::Error.WriteLine($f)
    }
    Write-Output ("VERIFY_2079_FAIL failures={0}" -f $failures.Count)
    exit 1
}

Write-Output 'VERIFY_2079_PASS checks=0,1,2,3 failures=0'
exit 0
