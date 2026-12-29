param(
    [string]$GameDir = "C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077",
    [string]$WkitCli = "",
    [string]$CacheRoot = "",
    [switch]$ForceReextract,
    [switch]$ManifestOnly
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$AssemblerPy = Join-Path $PSScriptRoot "_assemble_donors_manifest.py"
if (-not (Test-Path -LiteralPath $AssemblerPy)) {
    throw "Missing Python manifest assembler: '$AssemblerPy'."
}

function Resolve-BundledPython {
    $cand = Get-ChildItem 'C:\Program Files\Blender Foundation\Blender *\*\python\bin\python.exe' -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending |
        Select-Object -First 1
    if ($null -ne $cand -and (Test-Path -LiteralPath $cand.FullName)) {
        return $cand.FullName
    }
    $pyCmd = Get-Command python.exe -ErrorAction SilentlyContinue
    if ($null -ne $pyCmd -and (Test-Path -LiteralPath $pyCmd.Source)) {
        return $pyCmd.Source
    }
    throw "Python executable not found (checked Blender bundled python.exe and PATH)."
}

$PythonExe = Resolve-BundledPython

if ([string]::IsNullOrWhiteSpace($CacheRoot)) {
    $CacheRoot = Join-Path $env:TEMP "cb2079_fitment_donors"
}

$UnbundleDir       = Join-Path $CacheRoot "unbundle"
$JsonEntDir        = Join-Path $CacheRoot "json_ent"
$JsonRigDir        = Join-Path $CacheRoot "json_rig"
$JsonAppDir        = Join-Path $CacheRoot "json_app"
$JsonTireDir       = Join-Path $CacheRoot "json_tire"
$GlbDir            = Join-Path $CacheRoot "glb"
$StampPath         = Join-Path $CacheRoot "archive_stamp.json"
$ManifestStampPath = Join-Path $CacheRoot "manifest_stamp.json"
$ManifestPath      = Join-Path $CacheRoot "donors_manifest.json"

New-Item -ItemType Directory -Path $CacheRoot, $UnbundleDir, $JsonEntDir, $JsonRigDir, $JsonAppDir, $JsonTireDir, $GlbDir -Force | Out-Null

function Get-FileSha256Hex {
    param([string]$Path)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $fs = [System.IO.File]::OpenRead($Path)
        try {
            $hash = $sha.ComputeHash($fs)
            return ([System.BitConverter]::ToString($hash)).Replace("-", "").ToLowerInvariant()
        } finally {
            $fs.Dispose()
        }
    } finally {
        $sha.Dispose()
    }
}

function Get-StringSha256Hex {
    param([string]$Text)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($Text)
        return ([System.BitConverter]::ToString($sha.ComputeHash($bytes))).Replace("-", "").ToLowerInvariant()
    } finally {
        $sha.Dispose()
    }
}

function Get-ShortHash {
    param([string]$Text)
    return (Get-StringSha256Hex $Text.ToLowerInvariant()).Substring(0, 12)
}

function Write-Utf8NoBomAtomic {
    param([string]$DstPath, [string]$Content)
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    $tmp = "{0}.tmp.{1}.{2}" -f $DstPath, $PID, ([Guid]::NewGuid().ToString("N").Substring(0, 8))
    [System.IO.File]::WriteAllText($tmp, $Content, $utf8NoBom)
    try {
        if ([System.IO.File]::Exists($DstPath)) {
            [System.IO.File]::Replace($tmp, $DstPath, [NullString]::Value)
        } else {
            [System.IO.File]::Move($tmp, $DstPath)
        }
    } finally {
        if ([System.IO.File]::Exists($tmp)) {
            try { [System.IO.File]::Delete($tmp) } catch {}
        }
    }
}

function Get-JsonProp {
    param($Obj, [string]$Name, $Default = $null)
    if ($null -eq $Obj) { return $Default }
    $p = $Obj.PSObject.Properties[$Name]
    if ($null -eq $p) { return $Default }
    return $p.Value
}

function Get-DirDigest {
    param([string]$DirPath, [string]$Filter)
    if (-not [System.IO.Directory]::Exists($DirPath)) {
        return "0:"
    }
    $di = New-Object System.IO.DirectoryInfo($DirPath)
    $files = @($di.GetFiles($Filter, [System.IO.SearchOption]::TopDirectoryOnly) | Sort-Object Name)
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append($files.Count).Append(":")
    foreach ($f in $files) {
        [void]$sb.Append($f.Name.ToLowerInvariant()).Append("=").Append($f.Length).Append(";")
    }
    return (Get-StringSha256Hex $sb.ToString())
}

function Compute-ManifestStampSha {
    param(
        [string]$SelfScriptPath,
        [string]$AssemblerPath,
        [string]$ArchiveStampFile
    )
    $parts = @(
        ("script:" + (Get-FileSha256Hex $SelfScriptPath)),
        ("assembler:" + (Get-FileSha256Hex $AssemblerPath)),
        ("archive_stamp:" + $(if ([System.IO.File]::Exists($ArchiveStampFile)) { Get-FileSha256Hex $ArchiveStampFile } else { "missing" })),
        ("json_ent:" + (Get-DirDigest -DirPath $JsonEntDir -Filter "*.ent.json")),
        ("json_rig:" + (Get-DirDigest -DirPath $JsonRigDir -Filter "*.rig.json")),
        ("json_app:" + (Get-DirDigest -DirPath $JsonAppDir -Filter "*.app.json")),
        ("json_tire:" + (Get-DirDigest -DirPath $JsonTireDir -Filter "*.mesh.json")),
        ("glb:" + (Get-DirDigest -DirPath $GlbDir -Filter "*.glb"))
    )
    return (Get-StringSha256Hex ($parts -join "`n"))
}

function Write-ManifestStamp {
    param([string]$ShaHex)
    $obj = [ordered]@{
        schemaVersion = 1
        stampSha256   = $ShaHex
    }
    Write-Utf8NoBomAtomic -DstPath $ManifestStampPath -Content ($obj | ConvertTo-Json -Compress)
}

function Invoke-Assembler {
    param([string[]]$PyArgs)
    & $PythonExe $AssemblerPy @PyArgs
    if ($LASTEXITCODE -ne 0) {
        throw "_assemble_donors_manifest.py failed (exit $LASTEXITCODE)."
    }
}

# ---------------------------------------------------------------------------
# Fast -ManifestOnly Path (0 WolvenKit calls, ~2-4s pure Python over cached JSONs)
# ---------------------------------------------------------------------------
if ($ManifestOnly -and (-not $ForceReextract)) {
    if (-not [System.IO.File]::Exists($StampPath)) {
        throw "Cannot run -ManifestOnly: missing '$StampPath'. Run extract_allcars_donors.ps1 once without -ManifestOnly."
    }
    $stampObj = Get-Content -LiteralPath $StampPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $discEnts = @(Get-JsonProp $stampObj "discoveredEnts" @())
    if ($discEnts.Count -lt 90) {
        throw "Cannot run -ManifestOnly: '$StampPath' does not yet contain discoveredEnts (>= 90). Run extract_allcars_donors.ps1 once without -ManifestOnly."
    }
    $t66Flag = if ([bool](Get-JsonProp $stampObj "type66_02_exists" $false)) { "1" } else { "0" }
    Write-Host "=== [MANIFEST-ONLY] Assembling donors_manifest.json from cached JSONs (0 WolvenKit calls) ==="
    Invoke-Assembler @("--mode", "assemble", "--cache-root", $CacheRoot, "--discovered-json", $StampPath, "--type66-exists", $t66Flag, "--out", $ManifestPath)
    $newManifestSha = Compute-ManifestStampSha -SelfScriptPath $PSCommandPath -AssemblerPath $AssemblerPy -ArchiveStampFile $StampPath
    Write-ManifestStamp -ShaHex $newManifestSha
    exit 0
}

# Validate required game archives
$BaseAppArchive      = Join-Path $GameDir "archive\pc\content\basegame_4_appearance.archive"
$BaseGamedataArchive = Join-Path $GameDir "archive\pc\content\basegame_4_gamedata.archive"
$Ep1DataArchive      = Join-Path $GameDir "archive\pc\ep1\ep1_2_gamedata.archive"
$Ep1NightcityArchive = Join-Path $GameDir "archive\pc\ep1\ep1_1_nightcity.archive"
foreach ($reqArch in @($BaseAppArchive, $BaseGamedataArchive, $Ep1DataArchive, $Ep1NightcityArchive)) {
    if (-not (Test-Path -LiteralPath $reqArch)) {
        throw "Missing game archive '$reqArch'."
    }
}

$curBaseAppLen      = [long](Get-Item -LiteralPath $BaseAppArchive).Length
$curBaseGdLen       = [long](Get-Item -LiteralPath $BaseGamedataArchive).Length
$curEp1Len          = [long](Get-Item -LiteralPath $Ep1DataArchive).Length
$curEp1NightcityLen = [long](Get-Item -LiteralPath $Ep1NightcityArchive).Length

$oldStamp = $null
if ([System.IO.File]::Exists($StampPath)) {
    try {
        $oldStamp = Get-Content -LiteralPath $StampPath -Raw -Encoding UTF8 | ConvertFrom-Json
    } catch {
        $oldStamp = $null
    }
}

$base3Match = ($null -ne $oldStamp) -and
    ([long](Get-JsonProp $oldStamp "baseAppLen" -1) -eq $curBaseAppLen) -and
    ([long](Get-JsonProp $oldStamp "baseGdLen" -1) -eq $curBaseGdLen) -and
    ([long](Get-JsonProp $oldStamp "ep1Len" -1) -eq $curEp1Len)

$all4Match = $base3Match -and ([long](Get-JsonProp $oldStamp "ep1NightcityLen" -1) -eq $curEp1NightcityLen)
$cachedDiscoveredEnts = @(Get-JsonProp $oldStamp "discoveredEnts" @())
$hasCachedDiscovery = $all4Match -and ($cachedDiscoveredEnts.Count -ge 90) -and ($null -ne $oldStamp.PSObject.Properties["type66_02_exists"])

# ---------------------------------------------------------------------------
# Fast Cached No-Op Path (< 1s, 0 WolvenKit calls, preserves donors_manifest.json mtime/SHA-256)
# ---------------------------------------------------------------------------
if (-not $ForceReextract -and $hasCachedDiscovery -and [System.IO.File]::Exists($ManifestPath) -and [System.IO.File]::Exists($ManifestStampPath)) {
    $glbFilesFast = @(Get-ChildItem -LiteralPath $GlbDir -Filter "*.glb" -File -ErrorAction SilentlyContinue)
    if ($glbFilesFast.Count -gt 0) {
        try {
            $oldMStamp = Get-Content -LiteralPath $ManifestStampPath -Raw -Encoding UTF8 | ConvertFrom-Json
            $prevMSha = [string](Get-JsonProp $oldMStamp "stampSha256" "")
            $curMSha = Compute-ManifestStampSha -SelfScriptPath $PSCommandPath -AssemblerPath $AssemblerPy -ArchiveStampFile $StampPath
            if (-not [string]::IsNullOrWhiteSpace($prevMSha) -and $prevMSha.Equals($curMSha, [System.StringComparison]::OrdinalIgnoreCase)) {
                Write-Host ("[CACHE HIT] Donor cache & donors_manifest.json unchanged (stamp={0}, glbs={1}, 0 WolvenKit calls)." -f $curMSha.Substring(0, 16), $glbFilesFast.Count)
                exit 0
            }
        } catch {}
    }
}

# Resolve WolvenKit.CLI.exe only when extraction/unbundle may be needed
if ([string]::IsNullOrWhiteSpace($WkitCli)) {
    $candidates = @(
        (Join-Path $RepoRoot "tools\WolvenKit.Console\WolvenKit.CLI.exe"),
        (Join-Path (Split-Path $RepoRoot -Parent) "cb2076\tools\WolvenKit.Console\WolvenKit.CLI.exe")
    )
    foreach ($c in $candidates) {
        if (Test-Path -LiteralPath $c) { $WkitCli = $c; break }
    }
}
if ([string]::IsNullOrWhiteSpace($WkitCli) -or -not (Test-Path -LiteralPath $WkitCli)) {
    throw "WolvenKit.CLI.exe not found. Pass -WkitCli <path>."
}

$localDotnet = Join-Path $env:LOCALAPPDATA "Microsoft\dotnet"
if ([string]::IsNullOrWhiteSpace($env:DOTNET_ROOT) -and (Test-Path -LiteralPath $localDotnet)) {
    $env:DOTNET_ROOT = $localDotnet
}

function Invoke-Wkit {
    param([string[]]$Arguments)
    $prevEap = $ErrorActionPreference
    try {
        $ErrorActionPreference = "Continue"
        $out = & $WkitCli @Arguments 2>&1 | Out-String
        $code = $LASTEXITCODE
        if ($code -ne 0 -or $out -match "\[\s*\d+:\s*Error\s*\]") {
            throw "WolvenKit.CLI.exe ($($Arguments -join ' ')) failed (exit $code):`n$out"
        }
        return $out
    } finally {
        $ErrorActionPreference = $prevEap
    }
}

$absentDepotSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
if (-not $ForceReextract -and $all4Match) {
    foreach ($ab in @(Get-JsonProp $oldStamp "absentDepotPaths" @())) {
        if (-not [string]::IsNullOrWhiteSpace([string]$ab)) {
            [void]$absentDepotSet.Add(([string]$ab).ToLowerInvariant())
        }
    }
}
$absentDirty = $false

function Unbundle-ByExactNames {
    param(
        [string[]]$ArchivePaths,
        [string]$OutDir,
        [string[]]$DepotPaths,
        [int]$ChunkSize = 30
    )
    if ($null -eq $DepotPaths -or $DepotPaths.Count -eq 0) { return }
    $targetsToCheck = New-Object System.Collections.ArrayList
    foreach ($dp in $DepotPaths) {
        if ([string]::IsNullOrWhiteSpace($dp)) { continue }
        $dpLow = $dp.ToLowerInvariant()
        if (-not $ForceReextract -and $absentDepotSet.Contains($dpLow)) { continue }
        $full = Join-Path $OutDir $dp
        if ($ForceReextract -or -not (Test-Path -LiteralPath $full)) {
            [void]$targetsToCheck.Add($dpLow)
        }
    }
    if ($targetsToCheck.Count -eq 0) { return }

    foreach ($arch in $ArchivePaths) {
        $missingNames = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
        foreach ($dp in $targetsToCheck) {
            $full = Join-Path $OutDir $dp
            if ($ForceReextract -or -not (Test-Path -LiteralPath $full)) {
                [void]$missingNames.Add([System.IO.Path]::GetFileName($dp))
            }
        }
        $nameList = @($missingNames | Sort-Object)
        if ($nameList.Count -eq 0) { break }
        for ($i = 0; $i -lt $nameList.Count; $i += $ChunkSize) {
            $end = [Math]::Min($i + $ChunkSize - 1, $nameList.Count - 1)
            $slice = @()
            for ($j = $i; $j -le $end; $j++) {
                $slice += [regex]::Escape($nameList[$j])
            }
            $rx = '(' + ($slice -join '|') + ')$'
            [void](Invoke-Wkit @("unbundle", $arch, "-o", $OutDir, "-r", $rx))
        }
    }

    # Record any depot paths still absent after scanning all archives so future cached runs skip them
    foreach ($dp in $targetsToCheck) {
        $full = Join-Path $OutDir $dp
        if (-not (Test-Path -LiteralPath $full)) {
            if ($absentDepotSet.Add($dp)) {
                $script:absentDirty = $true
            }
        }
    }
}

function Save-ArchiveStamp {
    param(
        [bool]$Type66Exists,
        [string[]]$DiscoveredEnts
    )
    $stampData = [ordered]@{
        baseAppLen       = $curBaseAppLen
        baseGdLen        = $curBaseGdLen
        ep1Len           = $curEp1Len
        ep1NightcityLen  = $curEp1NightcityLen
        type66_02_exists = $Type66Exists
        discoveredEnts   = @($DiscoveredEnts)
        absentDepotPaths = @($absentDepotSet | Sort-Object)
    }
    Write-Utf8NoBomAtomic -DstPath $StampPath -Content ($stampData | ConvertTo-Json -Depth 6 -Compress)
}

# ---------------------------------------------------------------------------
# [EXTRACT 1/5] Discover candidate 4-6w car/truck .ent files (cached in archive_stamp.json)
# ---------------------------------------------------------------------------
$discoveredEnts = @()
$type66_02Exists = $false
$stampNeedsWrite = $false

if (-not $ForceReextract -and $hasCachedDiscovery) {
    $discoveredEnts = @($cachedDiscoveredEnts | ForEach-Object { [string]$_ })
    $type66_02Exists = [bool](Get-JsonProp $oldStamp "type66_02_exists" $false)
    Write-Host ("=== [EXTRACT 1/5] Reusing {0} cached .ent paths from archive_stamp.json (type66_02_exists={1}) ===" -f $discoveredEnts.Count, $type66_02Exists)
} else {
    Write-Host "=== [EXTRACT 1/5] Discovering all 4-6 wheel car/truck .ent files across base + ep1 ==="
    $listOut = Invoke-Wkit @("archive", "-l", $BaseAppArchive, $Ep1DataArchive)
    $allLines = $listOut -split "`r?`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" }

    foreach ($ln in $allLines) {
        if ($ln -match 'v_sport2_quadra_type66_02__basic_01\.ent$') {
            $type66_02Exists = $true
            break
        }
    }
    Write-Host ("  Quadra Type-66 _02 check: type66_02_exists={0}" -f $type66_02Exists)

    $excludeRx = '(motorcycle|sportbike|kusanagi|yaiba_kusanagi|arch_nazare|brennan_apollo|scorpion|jackie_bike|_av_|aerodyne|valkyrie|manticore|valgus|surveyor|excalibur|basilisk|ncart|train|metro|monorail|shuttle|camera_drone|escape_pod|orbital_air|rocket|wreck|burnt|burned|crashed|destroyed|damaged|debris|corpse|dummy|holo|boat|barge|yacht|tank|av_)'
    $entSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($ln in $allLines) {
        if ($ln -match '^(base|ep1)\\vehicles\\(sport|standard|utility|special)\\[^\\]+\.ent$') {
            if ($ln -notmatch $excludeRx) {
                [void]$entSet.Add($ln)
            }
        } elseif ($ln -ieq 'ep1\quest\main_quests\q304\entities\q304_charon.ent') {
            [void]$entSet.Add($ln)
        }
    }
    [void]$entSet.Add('base\quest\character_vehicles\panam_vehicle.ent')
    [void]$entSet.Add('base\quest\character_vehicles\judy_van.ent')
    $discoveredEnts = @($entSet | Sort-Object)
    $stampNeedsWrite = $true
    Write-Host "  Discovered $($discoveredEnts.Count) candidate car/truck .ent paths."
}

# ---------------------------------------------------------------------------
# [EXTRACT 2/5] Unbundle & serialize candidate .ent + .rig files (skip if cached)
# ---------------------------------------------------------------------------
$needCoreExtract = [bool]$ForceReextract
if (-not $needCoreExtract) {
    if (-not $base3Match) {
        $needCoreExtract = $true
    } else {
        $existingEntJsons = @(Get-ChildItem -LiteralPath $JsonEntDir -Filter "*.ent.json" -File -ErrorAction SilentlyContinue)
        $existingRigJsons = @(Get-ChildItem -LiteralPath $JsonRigDir -Filter "*.rig.json" -File -ErrorAction SilentlyContinue)
        if ($existingEntJsons.Count -lt 90 -or $existingRigJsons.Count -lt 50) {
            $needCoreExtract = $true
        } else {
            $presentEnts = 0
            foreach ($de in $discoveredEnts) {
                if (Test-Path -LiteralPath (Join-Path $UnbundleDir $de)) { $presentEnts++ }
            }
            if ($presentEnts -lt 90) {
                $needCoreExtract = $true
            }
        }
    }
}

Write-Host "=== [EXTRACT 2/5] Unbundling & serializing candidate .ent + .rig files ==="
if ($needCoreExtract) {
    $rxTopEnt = '^(base|ep1)\\vehicles\\(sport|standard|utility|special)\\[^\\]+\.ent$'
    [void](Invoke-Wkit @("unbundle", $BaseAppArchive, "-o", $UnbundleDir, "-r", $rxTopEnt))
    [void](Invoke-Wkit @("unbundle", $BaseGamedataArchive, "-o", $UnbundleDir, "-r", '^base\\quest\\character_vehicles\\(panam_vehicle|judy_van)\.ent$'))
    [void](Invoke-Wkit @("unbundle", $Ep1DataArchive, "-o", $UnbundleDir, "-r", '^(ep1\\vehicles\\(sport|standard|utility|special)\\[^\\]+\.ent|ep1\\quest\\main_quests\\q304\\entities\\q304_charon\.ent)$'))
    [void](Invoke-Wkit @("unbundle", $BaseAppArchive, "-o", $UnbundleDir, "-r", '^base\\vehicles\\(sport|standard|utility|special|base_rig)\\.*\.rig$'))
    [void](Invoke-Wkit @("unbundle", $Ep1DataArchive, "-o", $UnbundleDir, "-r", '^ep1\\vehicles\\(sport|standard|utility|special|base_rig)\\.*\.rig$'))

    $tmpFlat = Join-Path $CacheRoot ("_flat_ent_" + $PID)
    if (Test-Path -LiteralPath $tmpFlat) { Remove-Item -LiteralPath $tmpFlat -Recurse -Force }
    New-Item -ItemType Directory -Path $tmpFlat -Force | Out-Null
    foreach ($rel in $discoveredEnts) {
        $full = Join-Path $UnbundleDir $rel
        if (Test-Path -LiteralPath $full) {
            $h = Get-ShortHash $rel
            $flatName = $h + "_" + [System.IO.Path]::GetFileName($full)
            Copy-Item -LiteralPath $full -Destination (Join-Path $tmpFlat $flatName) -Force
        }
    }
    [void](Invoke-Wkit @("convert", "serialize", $tmpFlat, "-o", $JsonEntDir))
    Remove-Item -LiteralPath $tmpFlat -Recurse -Force -ErrorAction SilentlyContinue

    $rigFiles = @(Get-ChildItem -Path $UnbundleDir -Filter "*.rig" -Recurse -File)
    $tmpRigFlat = Join-Path $CacheRoot ("_flat_rig_" + $PID)
    if (Test-Path -LiteralPath $tmpRigFlat) { Remove-Item -LiteralPath $tmpRigFlat -Recurse -Force }
    New-Item -ItemType Directory -Path $tmpRigFlat -Force | Out-Null
    foreach ($rf in $rigFiles) {
        $relRig = $rf.FullName.Substring($UnbundleDir.Length + 1).ToLowerInvariant()
        $h = Get-ShortHash $relRig
        $flatRig = $h + "_" + $rf.Name
        Copy-Item -LiteralPath $rf.FullName -Destination (Join-Path $tmpRigFlat $flatRig) -Force
    }
    if ($rigFiles.Count -gt 0) {
        [void](Invoke-Wkit @("convert", "serialize", $tmpRigFlat, "-o", $JsonRigDir))
    }
    Remove-Item -LiteralPath $tmpRigFlat -Recurse -Force -ErrorAction SilentlyContinue
    $stampNeedsWrite = $true
} else {
    Write-Host "  Reusing cached .ent.json and .rig.json files in $CacheRoot"
}

if ($stampNeedsWrite) {
    Save-ArchiveStamp -Type66Exists $type66_02Exists -DiscoveredEnts $discoveredEnts
}

# ---------------------------------------------------------------------------
# [EXTRACT 3/5] Fast Python reference scan + incremental unbundle/serialize of rigs, includes, apps
# ---------------------------------------------------------------------------
Write-Host "=== [EXTRACT 3/5] Scanning verified 4-6w chassis refs via Python ==="
$all4Archives = @($BaseAppArchive, $BaseGamedataArchive, $Ep1DataArchive, $Ep1NightcityArchive)
$scanPath = Join-Path $CacheRoot ("_scan_refs_" + $PID + ".json")
try {
    Invoke-Assembler @("--mode", "scan-refs", "--cache-root", $CacheRoot, "--discovered-json", $StampPath, "--out", $scanPath)
    $refs = Get-Content -LiteralPath $scanPath -Raw -Encoding UTF8 | ConvertFrom-Json

    $missingRigs = @($refs.missingRigs)
    if ($missingRigs.Count -gt 0) {
        Write-Host "  Unbundling & serializing $($missingRigs.Count) missing referenced .rig files..."
        Unbundle-ByExactNames -ArchivePaths $all4Archives -OutDir $UnbundleDir -DepotPaths $missingRigs -ChunkSize 25
        $tmpMissRig = Join-Path $CacheRoot ("_flat_missrig_" + $PID)
        if (Test-Path -LiteralPath $tmpMissRig) { Remove-Item -LiteralPath $tmpMissRig -Recurse -Force }
        New-Item -ItemType Directory -Path $tmpMissRig -Force | Out-Null
        $needSerMissRig = 0
        foreach ($mr in $missingRigs) {
            $mrFull = Join-Path $UnbundleDir $mr
            if (-not (Test-Path -LiteralPath $mrFull)) { continue }
            $h = Get-ShortHash $mr
            $flatName = $h + "_" + [System.IO.Path]::GetFileName($mrFull)
            $dstJson = Join-Path $JsonRigDir ($flatName + ".json")
            if ($ForceReextract -or -not (Test-Path -LiteralPath $dstJson)) {
                Copy-Item -LiteralPath $mrFull -Destination (Join-Path $tmpMissRig $flatName) -Force
                $needSerMissRig++
            }
        }
        if ($needSerMissRig -gt 0) {
            [void](Invoke-Wkit @("convert", "serialize", $tmpMissRig, "-o", $JsonRigDir))
        }
        Remove-Item -LiteralPath $tmpMissRig -Recurse -Force -ErrorAction SilentlyContinue
    }

    $neededIncEnts = @($refs.neededIncEnts)
    $incSerializedNow = $false
    if ($neededIncEnts.Count -gt 0) {
        Unbundle-ByExactNames -ArchivePaths $all4Archives -OutDir $UnbundleDir -DepotPaths $neededIncEnts -ChunkSize 25
        $tmpIncFlat = Join-Path $CacheRoot ("_flat_inc_" + $PID)
        if (Test-Path -LiteralPath $tmpIncFlat) { Remove-Item -LiteralPath $tmpIncFlat -Recurse -Force }
        New-Item -ItemType Directory -Path $tmpIncFlat -Force | Out-Null
        $needSerInc = 0
        foreach ($incRel in $neededIncEnts) {
            $incFull = Join-Path $UnbundleDir $incRel
            if (-not (Test-Path -LiteralPath $incFull)) { continue }
            $h = Get-ShortHash $incRel
            $flatName = $h + "_" + [System.IO.Path]::GetFileName($incFull)
            $dstJson = Join-Path $JsonEntDir ($flatName + ".json")
            if ($ForceReextract -or -not (Test-Path -LiteralPath $dstJson)) {
                Copy-Item -LiteralPath $incFull -Destination (Join-Path $tmpIncFlat $flatName) -Force
                $needSerInc++
            }
        }
        if ($needSerInc -gt 0) {
            [void](Invoke-Wkit @("convert", "serialize", $tmpIncFlat, "-o", $JsonEntDir))
            $incSerializedNow = $true
        }
        Remove-Item -LiteralPath $tmpIncFlat -Recurse -Force -ErrorAction SilentlyContinue
    }

    if ($incSerializedNow) {
        Invoke-Assembler @("--mode", "scan-refs", "--cache-root", $CacheRoot, "--discovered-json", $StampPath, "--out", $scanPath)
        $refs = Get-Content -LiteralPath $scanPath -Raw -Encoding UTF8 | ConvertFrom-Json
    }

    $neededApps = @($refs.neededApps)
    Unbundle-ByExactNames -ArchivePaths $all4Archives -OutDir $UnbundleDir -DepotPaths $neededApps -ChunkSize 25
    $tmpAppFlat = Join-Path $CacheRoot ("_flat_app_" + $PID)
    if (Test-Path -LiteralPath $tmpAppFlat) { Remove-Item -LiteralPath $tmpAppFlat -Recurse -Force }
    New-Item -ItemType Directory -Path $tmpAppFlat -Force | Out-Null
    $needSerApp = 0
    foreach ($apRel in $neededApps) {
        $apFull = Join-Path $UnbundleDir $apRel
        if (-not (Test-Path -LiteralPath $apFull)) { continue }
        $h = Get-ShortHash $apRel
        $flatAp = $h + "_" + [System.IO.Path]::GetFileName($apFull)
        $dstJson = Join-Path $JsonAppDir ($flatAp + ".json")
        if ($ForceReextract -or -not (Test-Path -LiteralPath $dstJson)) {
            Copy-Item -LiteralPath $apFull -Destination (Join-Path $tmpAppFlat $flatAp) -Force
            $needSerApp++
        }
    }
    if ($needSerApp -gt 0) {
        Write-Host "  Serializing $needSerApp uncached vanilla .app files..."
        [void](Invoke-Wkit @("convert", "serialize", $tmpAppFlat, "-o", $JsonAppDir))
        Invoke-Assembler @("--mode", "scan-refs", "--cache-root", $CacheRoot, "--discovered-json", $StampPath, "--out", $scanPath)
        $refs = Get-Content -LiteralPath $scanPath -Raw -Encoding UTF8 | ConvertFrom-Json
    }
    Remove-Item -LiteralPath $tmpAppFlat -Recurse -Force -ErrorAction SilentlyContinue

    $neededExteriorMeshes = @($refs.neededExteriorMeshes)
    $neededTireMeshes = @($refs.neededTireMeshes)
    Write-Host ("  Verified {0} 4-6w chassis, {1} .app files, {2} exterior meshes, {3} tire meshes." -f `
        $refs.validStemCount, $neededApps.Count, $neededExteriorMeshes.Count, $neededTireMeshes.Count)

    # -----------------------------------------------------------------------
    # [EXTRACT 4/5] Unbundle missing exterior/tire meshes, serialize tires, export GLBs
    # -----------------------------------------------------------------------
    Write-Host "=== [EXTRACT 4/5] Unbundling & batch-exporting uncached exterior/wheel/tire meshes ==="
    Unbundle-ByExactNames -ArchivePaths $all4Archives -OutDir $UnbundleDir -DepotPaths $neededExteriorMeshes -ChunkSize 40

    $tmpTireFlat = Join-Path $CacheRoot ("_flat_tire_" + $PID)
    if (Test-Path -LiteralPath $tmpTireFlat) { Remove-Item -LiteralPath $tmpTireFlat -Recurse -Force }
    New-Item -ItemType Directory -Path $tmpTireFlat -Force | Out-Null
    $needSerTire = 0
    foreach ($tmRel in $neededTireMeshes) {
        $tmFull = Join-Path $UnbundleDir $tmRel
        if (-not (Test-Path -LiteralPath $tmFull)) { continue }
        $h = Get-ShortHash $tmRel
        $flatName = $h + "_" + [System.IO.Path]::GetFileName($tmFull)
        $dstJson = Join-Path $JsonTireDir ($flatName + ".json")
        if ($ForceReextract -or -not (Test-Path -LiteralPath $dstJson)) {
            Copy-Item -LiteralPath $tmFull -Destination (Join-Path $tmpTireFlat $flatName) -Force
            $needSerTire++
        }
    }
    if ($needSerTire -gt 0) {
        Write-Host "  Serializing $needSerTire uncached tire meshes..."
        [void](Invoke-Wkit @("convert", "serialize", $tmpTireFlat, "-o", $JsonTireDir))
    }
    Remove-Item -LiteralPath $tmpTireFlat -Recurse -Force -ErrorAction SilentlyContinue

    $toExport = New-Object System.Collections.ArrayList
    foreach ($mRel in $neededExteriorMeshes) {
        $mFull = Join-Path $UnbundleDir $mRel
        if (-not (Test-Path -LiteralPath $mFull)) { continue }
        $glbKey = (Get-ShortHash $mRel) + "_" + [System.IO.Path]::GetFileNameWithoutExtension($mRel)
        $dstGlb = Join-Path $GlbDir ($glbKey + ".glb")
        if ($ForceReextract -or -not (Test-Path -LiteralPath $dstGlb)) {
            [void]$toExport.Add([PSCustomObject]@{ Full = $mFull; Key = $glbKey })
        }
    }
    Write-Host ("  Unique exterior meshes: {0} total, {1} need GLB export (cached={2})." -f $neededExteriorMeshes.Count, $toExport.Count, ($neededExteriorMeshes.Count - $toExport.Count))

    $batchSize = 50
    for ($b = 0; $b -lt $toExport.Count; $b += $batchSize) {
        $bEnd = [Math]::Min($b + $batchSize - 1, $toExport.Count - 1)
        $tmpExpDir = Join-Path $CacheRoot ("_exp_batch_" + $PID + "_" + $b)
        if (Test-Path -LiteralPath $tmpExpDir) { Remove-Item -LiteralPath $tmpExpDir -Recurse -Force }
        New-Item -ItemType Directory -Path $tmpExpDir -Force | Out-Null
        for ($k = $b; $k -le $bEnd; $k++) {
            $item = $toExport[$k]
            Copy-Item -LiteralPath $item.Full -Destination (Join-Path $tmpExpDir ($item.Key + ".mesh")) -Force
        }
        Write-Host ("  Exporting GLB batch {0}..{1} / {2}..." -f ($b + 1), ($bEnd + 1), $toExport.Count)
        $prevEap = $ErrorActionPreference
        try {
            $ErrorActionPreference = "Continue"
            $null = & $WkitCli "export" $tmpExpDir "-o" $GlbDir "-gp" $GameDir 2>&1
            if ($LASTEXITCODE -ne 0) {
                Write-Warning "Batch export returned exit $LASTEXITCODE (falling back per-file for batch $b..$bEnd)"
                for ($k = $b; $k -le $bEnd; $k++) {
                    $item = $toExport[$k]
                    $singleMesh = Join-Path $tmpExpDir ($item.Key + ".mesh")
                    $null = & $WkitCli "export" $singleMesh "-o" $GlbDir "-gp" $GameDir 2>&1
                }
            }
        } finally {
            $ErrorActionPreference = $prevEap
        }
        Remove-Item -LiteralPath $tmpExpDir -Recurse -Force -ErrorAction SilentlyContinue
    }
} finally {
    if ([System.IO.File]::Exists($scanPath)) {
        try { [System.IO.File]::Delete($scanPath) } catch {}
    }
}

if ($absentDirty) {
    Save-ArchiveStamp -Type66Exists $type66_02Exists -DiscoveredEnts $discoveredEnts
}

# ---------------------------------------------------------------------------
# [EXTRACT 5/5] Fast Python SE(3) assembly & conditional donors_manifest.json write
# ---------------------------------------------------------------------------
Write-Host "=== [EXTRACT 5/5] Assembling donors_manifest.json via Python ==="
$t66Arg = if ($type66_02Exists) { "1" } else { "0" }
Invoke-Assembler @("--mode", "assemble", "--cache-root", $CacheRoot, "--discovered-json", $StampPath, "--type66-exists", $t66Arg, "--out", $ManifestPath)

$finalManifestSha = Compute-ManifestStampSha -SelfScriptPath $PSCommandPath -AssemblerPath $AssemblerPy -ArchiveStampFile $StampPath
Write-ManifestStamp -ShaHex $finalManifestSha
exit 0
