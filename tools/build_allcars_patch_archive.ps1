param(
    [string]$GameDir = "C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077",
    [string]$WkitCli = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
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

$BaseAppArchive = Join-Path $GameDir "archive\pc\content\basegame_4_appearance.archive"
$BaseGamedataArchive = Join-Path $GameDir "archive\pc\content\basegame_4_gamedata.archive"
$Ep1DataArchive = Join-Path $GameDir "archive\pc\ep1\ep1_2_gamedata.archive"
foreach ($reqArch in @($BaseAppArchive, $BaseGamedataArchive, $Ep1DataArchive)) {
    if (-not (Test-Path -LiteralPath $reqArch)) {
        throw "Missing game archive '$reqArch'."
    }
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

function Deep-Clone {
    param($Obj)
    return ($Obj | ConvertTo-Json -Depth 100 -Compress | ConvertFrom-Json)
}

function Set-JsonProp {
    param($Obj, [string]$Name, $Value)
    if ($null -eq $Obj.PSObject.Properties[$Name]) {
        $Obj | Add-Member -NotePropertyName $Name -NotePropertyValue $Value
    } else {
        $Obj.$Name = $Value
    }
}

function Meters-ToBits {
    param([double]$Meters)
    return [int][Math]::Round($Meters * 131072.0)
}

function Clamp-Val {
    param([double]$V, [double]$Lo, [double]$Hi)
    if ($V -lt $Lo) { return $Lo }
    if ($V -gt $Hi) { return $Hi }
    return $V
}

function New-EntMeshCompPair {
    param(
        $TemplateComp,
        $TemplateChunk,
        [string]$CompName,
        [string]$MeshPath,
        [string]$MeshApp,
        [string]$SlotName,
        [string]$Cruid,
        [ref]$NextHandleId,
        [double[]]$PosMeters = @(0.0, 0.0, 0.0),
        [double]$YawDeg = 0.0,
        [double[]]$ScaleXYZ = @(1.0, 1.0, 1.0)
    )
    $c = Deep-Clone $TemplateComp
    $ch = Deep-Clone $TemplateChunk
    $halfRad = ($YawDeg * [Math]::PI / 180.0) * 0.5
    $qk = [Math]::Sin($halfRad)
    $qr = [Math]::Cos($halfRad)
    if ([Math]::Abs($qk) -lt 1e-12) { $qk = 0.0 }
    if ([Math]::Abs($qr) -lt 1e-12) { $qr = 0.0 }
    $px = Meters-ToBits $PosMeters[0]
    $py = Meters-ToBits $PosMeters[1]
    $pz = Meters-ToBits $PosMeters[2]

    foreach ($o in @($c, $ch)) {
        $o.name.'$value' = $CompName
        $o.id = $Cruid
        $o.isEnabled = 0
        $o.mesh.DepotPath.'$value' = $MeshPath
        $o.mesh.DepotPath.'$storage' = "string"
        $o.meshAppearance.'$value' = $MeshApp
        $o.chunkMask = "18446744073709551615"
        $o.visualScale.X = $ScaleXYZ[0]
        $o.visualScale.Y = $ScaleXYZ[1]
        $o.visualScale.Z = $ScaleXYZ[2]
        $o.localTransform.Position.x.Bits = $px
        $o.localTransform.Position.y.Bits = $py
        $o.localTransform.Position.z.Bits = $pz
        $o.localTransform.Orientation.i = 0.0
        $o.localTransform.Orientation.j = 0.0
        $o.localTransform.Orientation.k = $qk
        $o.localTransform.Orientation.r = $qr
        Set-JsonProp -Obj $o -Name "autoHideDistance" -Value 120
        Set-JsonProp -Obj $o -Name "LODMode" -Value "AlwaysVisible"
        Set-JsonProp -Obj $o -Name "forceLODLevel" -Value 0
        if ($null -ne $o.PSObject.Properties["parentTransform"] -and $null -ne $o.parentTransform -and $null -ne $o.parentTransform.PSObject.Properties["Data"] -and $null -ne $o.parentTransform.Data) {
            $o.parentTransform.Data.bindName.'$value' = "vehicle_slots"
            $o.parentTransform.Data.slotName.'$value' = $SlotName
        }
    }
    $NextHandleId.Value++
    $hid = [string]$NextHandleId.Value
    $c.parentTransform.HandleRefId = $hid
    $ch.parentTransform.HandleId = $hid
    return @($c, $ch)
}

function New-EntLightCompPair {
    param(
        $TemplateComp,
        $TemplateChunk,
        [string]$CompName,
        [string]$Cruid,
        [ref]$NextHandleId,
        [double[]]$PosMeters,
        [double]$Radius = 2.4,
        [int]$ScaleVolFog = 22,
        [int[]]$ColorRGB = @(0, 240, 255)
    )
    $c = Deep-Clone $TemplateComp
    $ch = Deep-Clone $TemplateChunk
    $px = Meters-ToBits $PosMeters[0]
    $py = Meters-ToBits $PosMeters[1]
    $pz = Meters-ToBits $PosMeters[2]
    foreach ($o in @($c, $ch)) {
        $o.name.'$value' = $CompName
        $o.id = $Cruid
        Set-JsonProp -Obj $o -Name "isEnabled" -Value 0
        Set-JsonProp -Obj $o -Name "turnOnByDefault" -Value 0
        Set-JsonProp -Obj $o -Name "emissiveOnly" -Value 0
        Set-JsonProp -Obj $o -Name "sceneDiffuse" -Value 1
        Set-JsonProp -Obj $o -Name "sceneSpecular" -Value 1
        Set-JsonProp -Obj $o -Name "sceneSpecularScale" -Value 100
        Set-JsonProp -Obj $o -Name "useInParticles" -Value 1
        Set-JsonProp -Obj $o -Name "useInTransparents" -Value 1
        Set-JsonProp -Obj $o -Name "useInFog" -Value 1
        Set-JsonProp -Obj $o -Name "isDestructible" -Value 0
        Set-JsonProp -Obj $o -Name "autoHideDistance" -Value 65
        Set-JsonProp -Obj $o -Name "type" -Value "LT_Point"
        Set-JsonProp -Obj $o -Name "unit" -Value "LU_Lumen"
        Set-JsonProp -Obj $o -Name "enableLocalShadows" -Value 0
        Set-JsonProp -Obj $o -Name "lightType" -Value "Default"
        Set-JsonProp -Obj $o -Name "radius" -Value $Radius
        Set-JsonProp -Obj $o -Name "intensity" -Value 0.0
        Set-JsonProp -Obj $o -Name "scaleVolFog" -Value $ScaleVolFog
        if ($null -ne $o.PSObject.Properties["color"] -and $null -ne $o.color) {
            $o.color.Red = [int]$ColorRGB[0]
            $o.color.Green = [int]$ColorRGB[1]
            $o.color.Blue = [int]$ColorRGB[2]
            $o.color.Alpha = 255
        }
        $o.localTransform.Position.x.Bits = $px
        $o.localTransform.Position.y.Bits = $py
        $o.localTransform.Position.z.Bits = $pz
        $o.localTransform.Orientation.i = 0.0
        $o.localTransform.Orientation.j = 0.0
        $o.localTransform.Orientation.k = 0.0
        $o.localTransform.Orientation.r = 1.0
        if ($null -ne $o.PSObject.Properties["parentTransform"] -and $null -ne $o.parentTransform -and $null -ne $o.parentTransform.PSObject.Properties["Data"] -and $null -ne $o.parentTransform.Data) {
            $o.parentTransform.Data.bindName.'$value' = "vehicle_slots"
            $o.parentTransform.Data.slotName.'$value' = "Base"
        }
    }
    $NextHandleId.Value++
    $hid = [string]$NextHandleId.Value
    $c.parentTransform.HandleRefId = $hid
    $ch.parentTransform.HandleId = $hid
    return @($c, $ch)
}

function Get-RigBoneMap {
    param([string]$RigJsonPath)
    $map = @{}
    if (-not (Test-Path -LiteralPath $RigJsonPath)) { return $map }
    try {
        $j = Get-Content -LiteralPath $RigJsonPath -Raw -Encoding UTF8 | ConvertFrom-Json
        $rc = $j.Data.RootChunk
        $names = @($rc.boneNames)
        $parents = @($rc.boneParentIndexes)
        $xforms = @($rc.boneTransforms)
        $wp = @{}
        for ($i = 0; $i -lt $names.Count; $i++) {
            $t = $xforms[$i].Translation
            $tx = [double]$t.X; $ty = [double]$t.Y; $tz = [double]$t.Z
            $p = [int]$parents[$i]
            if ($p -ge 0 -and $wp.ContainsKey($p)) {
                $pw = $wp[$p]
                $wp[$i] = @( ([double]$pw[0] + $tx), ([double]$pw[1] + $ty), ([double]$pw[2] + $tz) )
            } else {
                $wp[$i] = @( $tx, $ty, $tz )
            }
        }
        $baseIdx = -1
        for ($i = 0; $i -lt $names.Count; $i++) {
            if ([string]$names[$i].'$value' -eq "Base") { $baseIdx = $i; break }
        }
        $bw = if ($baseIdx -ge 0) { $wp[$baseIdx] } else { @(0.0, 0.0, 0.0) }
        $map["_BaseWorld"] = $bw
        for ($i = 0; $i -lt $names.Count; $i++) {
            $bn = [string]$names[$i].'$value'
            $w = $wp[$i]
            $map[$bn] = @( ([double]$w[0] - [double]$bw[0]), ([double]$w[1] - [double]$bw[1]), ([double]$w[2] - [double]$bw[2]) )
        }
    } catch {
        Write-Warning "Failed to parse rig JSON '$RigJsonPath': $_"
    }
    return $map
}

function Unbundle-ByExactNames {
    param(
        [string[]]$ArchivePaths,
        [string]$OutDir,
        [string[]]$DepotPaths,
        [int]$ChunkSize = 25
    )
    if ($null -eq $DepotPaths -or $DepotPaths.Count -eq 0) { return }
    $uniqueNames = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($dp in $DepotPaths) {
        if (-not [string]::IsNullOrWhiteSpace($dp)) {
            [void]$uniqueNames.Add([System.IO.Path]::GetFileName($dp))
        }
    }
    $nameList = @($uniqueNames | Sort-Object)
    for ($i = 0; $i -lt $nameList.Count; $i += $ChunkSize) {
        $end = [Math]::Min($i + $ChunkSize - 1, $nameList.Count - 1)
        $slice = @()
        for ($j = $i; $j -le $end; $j++) {
            $slice += [regex]::Escape($nameList[$j])
        }
        $rx = '(' + ($slice -join '|') + ')$'
        foreach ($arch in $ArchivePaths) {
            [void](Invoke-Wkit @("unbundle", $arch, "-o", $OutDir, "-r", $rx))
        }
    }
}

$RunId = "{0}_{1}" -f $PID, ([Guid]::NewGuid().ToString("N").Substring(0, 8))
$BuildWork = Join-Path $env:TEMP ("cb2079_allcars_" + $RunId)
$UnbundleDir = Join-Path $BuildWork "unbundle"
$JsonEntDir = Join-Path $BuildWork "json_ent"
$JsonRigDir = Join-Path $BuildWork "json_rig"
$JsonAppDir = Join-Path $BuildWork "json_app"
$JsonAppScanDir = Join-Path $BuildWork "json_appscan"
$JsonMeshDir = Join-Path $BuildWork "json_mesh"
$PatchJsonDir = Join-Path $BuildWork "patch_json"
$StageDir = Join-Path $BuildWork "stage"
$PatchOutDir = Join-Path $StageDir "base\vehicles\cb2079\allcars\patches"
$RtExtract = Join-Path $BuildWork "rt_extract"
$RtJson = Join-Path $BuildWork "rt_json"

New-Item -ItemType Directory -Path $UnbundleDir, $JsonEntDir, $JsonRigDir, $JsonAppDir, $JsonAppScanDir, $JsonMeshDir, $PatchJsonDir, $PatchOutDir, $RtExtract, $RtJson -Force | Out-Null

try {
    Write-Host "=== [1/6] Discovering all 4-6 wheel car/truck .ent files across base + ep1 ==="
    $listOut = Invoke-Wkit @("archive", "-l", $BaseAppArchive, $Ep1DataArchive)
    $allLines = $listOut -split "`r?`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" }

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
    # Explicitly include hero lore quest vehicles (Panam's Warhorse & Judy's Van) from basegame_4_gamedata.archive
    [void]$entSet.Add('base\quest\character_vehicles\panam_vehicle.ent')
    [void]$entSet.Add('base\quest\character_vehicles\judy_van.ent')
    $discoveredEnts = @($entSet) | Sort-Object
    Write-Host "  Discovered $($discoveredEnts.Count) candidate car/truck .ent paths (incl. panam_vehicle & judy_van)."

    Write-Host "=== [2/6] Unbundling candidate .ent files + templates + vehicle .rigs ==="
    $rxTopEnt = '^(base|ep1)\\vehicles\\(sport|standard|utility|special)\\[^\\]+\.ent$'
    [void](Invoke-Wkit @("unbundle", $BaseAppArchive, "-o", $UnbundleDir, "-r", $rxTopEnt))
    [void](Invoke-Wkit @("unbundle", $BaseGamedataArchive, "-o", $UnbundleDir, "-r", '^base\\quest\\character_vehicles\\(panam_vehicle|judy_van)\.ent$'))
    [void](Invoke-Wkit @("unbundle", $Ep1DataArchive, "-o", $UnbundleDir, "-r", '^(ep1\\vehicles\\(sport|standard|utility|special)\\[^\\]+\.ent|ep1\\quest\\main_quests\\q304\\entities\\q304_charon\.ent)$'))
    [void](Invoke-Wkit @("unbundle", $BaseAppArchive, "-o", $UnbundleDir, "-r", 'makigai_maimai__basic\.app$'))
    [void](Invoke-Wkit @("unbundle", $BaseAppArchive, "-o", $UnbundleDir, "-r", '^base\\vehicles\\(sport|standard|utility|special)\\[^\\]+\\.*\.rig$'))
    [void](Invoke-Wkit @("unbundle", $Ep1DataArchive, "-o", $UnbundleDir, "-r", '^ep1\\vehicles\\(sport|standard|utility|special)\\[^\\]+\\.*\.rig$'))

    # Collect existing unbundled candidate .ent files
    $entFiles = New-Object System.Collections.ArrayList
    foreach ($rel in $discoveredEnts) {
        $full = Join-Path $UnbundleDir $rel
        if (Test-Path -LiteralPath $full) {
            [void]$entFiles.Add([PSCustomObject]@{ Rel = $rel; Full = $full })
        }
    }
    Write-Host "  Unbundled $($entFiles.Count) candidate .ent files."

    Write-Host "=== [3/6] Serializing templates, candidate .ent files, and .rig files ==="
    $tplAppPath = Join-Path $UnbundleDir "base\vehicles\appearances\standard\makigai_maimai__basic.app"
    [void](Invoke-Wkit @("convert", "serialize", $tplAppPath, "-o", $JsonAppDir))
    $appJson = Get-Content -LiteralPath (Join-Path $JsonAppDir "makigai_maimai__basic.app.json") -Raw -Encoding UTF8 | ConvertFrom-Json
    $appDef = (@($appJson.Data.RootChunk.appearances) | Where-Object { [string]$_.Data.name.'$value' -eq "player_01" } | Select-Object -First 1).Data
    $meshTplComp = $null; $meshTplChunk = $null
    $lightTplComp = $null; $lightTplChunk = $null
    for ($i = 0; $i -lt $appDef.components.Count; $i++) {
        $c = $appDef.components[$i]
        $ch = $appDef.compiledData.Data.Chunks[$i]
        $t = [string]$c.'$type'
        if ($null -eq $meshTplComp -and $t -eq "entMeshComponent" -and $null -ne $ch.parentTransform -and $null -ne $ch.parentTransform.Data) {
            $meshTplComp = $c; $meshTplChunk = $ch
        }
        if ($null -eq $lightTplComp -and $t -eq "vehicleLightComponent" -and $null -ne $ch.parentTransform -and $null -ne $ch.parentTransform.Data) {
            $lightTplComp = $c; $lightTplChunk = $ch
        }
    }
    if ($null -eq $meshTplComp -or $null -eq $lightTplComp) {
        throw "Failed to extract mesh/light component templates from makigai_maimai__basic.app."
    }

    # Copy all candidate .ent files to a flat folder with collision-free names for 1 fast batch serialize
    $entFlatDir = Join-Path $BuildWork "ent_flat"
    New-Item -ItemType Directory -Path $entFlatDir -Force | Out-Null
    $entIndex = New-Object System.Collections.ArrayList
    $idxCounter = 0
    foreach ($ef in $entFiles) {
        $idxCounter++
        $flatName = ("e{0:D3}_" -f $idxCounter) + [System.IO.Path]::GetFileName($ef.Full)
        $dstFlat = Join-Path $entFlatDir $flatName
        Copy-Item -LiteralPath $ef.Full -Destination $dstFlat -Force
        [void]$entIndex.Add([PSCustomObject]@{
            Rel = $ef.Rel
            FileName = [System.IO.Path]::GetFileNameWithoutExtension($ef.Full)
            FlatJson = Join-Path $JsonEntDir ($flatName + ".json")
        })
    }
    [void](Invoke-Wkit @("convert", "serialize", $entFlatDir, "-o", $JsonEntDir))

    # Serialize all unbundled .rig files in 1 fast batch
    $rigFiles = @(Get-ChildItem -Path $UnbundleDir -Filter "*.rig" -Recurse -File)
    $rigFlatDir = Join-Path $BuildWork "rig_flat"
    New-Item -ItemType Directory -Path $rigFlatDir -Force | Out-Null
    $rigLookup = @{}
    $rIdx = 0
    foreach ($rf in $rigFiles) {
        $rIdx++
        $relRig = $rf.FullName.Substring($UnbundleDir.Length + 1).ToLowerInvariant()
        $flatRig = ("r{0:D3}_" -f $rIdx) + $rf.Name
        Copy-Item -LiteralPath $rf.FullName -Destination (Join-Path $rigFlatDir $flatRig) -Force
        $rigLookup[$relRig] = Join-Path $JsonRigDir ($flatRig + ".json")
    }
    if ($rigFiles.Count -gt 0) {
        [void](Invoke-Wkit @("convert", "serialize", $rigFlatDir, "-o", $JsonRigDir))
    }

    # Known calibrated overrides for the 4 beaters (dual Lip vs Wing rear spoiler anchors)
    $beaterOverrides = @{
        "v_standard2_makigai_maimai_01_basic_01" = @{
            WheelScale = @(0.75, 0.66, 0.66); WidthScale = 0.78
            SplitterPos = @(0.0, 1.38, -0.34)
            LipSpoilerPos = @(0.0, -1.14, 0.17); WingSpoilerPos = @(0.0, -1.04, 0.17)
            EcuPos = @(0.24, -1.04, 0.14); EcuYaw = 180.0
            Lights = @{ L = @(-0.68,0.0,-0.34); R = @(0.68,0.0,-0.34); F = @(0.0,0.76,-0.36); B = @(0.0,-0.72,-0.36); Nos = @(0.0,-1.32,-0.24); Purge = @(0.0,0.78,0.42) }
        }
        "v_standard2_thorton_galena_01__basic_01" = @{
            WheelScale = @(0.88, 0.975, 0.975); WidthScale = 0.92
            SplitterPos = @(0.0, 2.04, -0.36)
            LipSpoilerPos = @(0.0, -1.96, 0.34); WingSpoilerPos = @(0.0, -1.84, 0.34)
            EcuPos = @(-0.34, 1.58, 0.02); EcuYaw = -15.0
            Lights = @{ L = @(-0.80,0.0,-0.50); R = @(0.80,0.0,-0.50); F = @(0.0,1.35,-0.52); B = @(0.0,-1.35,-0.52); Nos = @(0.0,-2.28,-0.32); Purge = @(0.0,1.35,0.32) }
        }
        "v_standard2_archer_hella__basic_01" = @{
            WheelScale = @(0.94, 1.04, 1.04); WidthScale = 1.04
            SplitterPos = @(0.0, 2.52, -0.40)
            LipSpoilerPos = @(0.0, -2.79, 0.23); WingSpoilerPos = @(0.0, -2.63, 0.22)
            EcuPos = @(-0.44, 1.96, 0.01); EcuYaw = -15.0
            Lights = @{ L = @(-0.92,0.0,-0.58); R = @(0.92,0.0,-0.58); F = @(0.0,1.80,-0.60); B = @(0.0,-1.85,-0.60); Nos = @(0.0,-3.12,-0.42); Purge = @(0.0,1.95,0.38) }
        }
        "v_standard2_mizutani_hozuki__basic_01" = @{
            WheelScale = @(0.90, 1.02, 1.02); WidthScale = 0.98
            SplitterPos = @(0.0, 2.15, -0.38)
            LipSpoilerPos = @(0.0, -2.17, 0.30); WingSpoilerPos = @(0.0, -2.04, 0.30)
            EcuPos = @(-0.36, 1.54, 0.02); EcuYaw = -15.0
            Lights = @{ L = @(-0.88,0.0,-0.54); R = @(0.88,0.0,-0.54); F = @(0.0,1.55,-0.56); B = @(0.0,-1.45,-0.56); Nos = @(0.0,-2.42,-0.36); Purge = @(0.0,1.55,0.34) }
        }
    }

    $rimMeshes = @(
        @{ Id = 1; Mesh = "base\vehicles\cb2079\wheels\wheel_01_te37.mesh" },
        @{ Id = 2; Mesh = "base\vehicles\cb2079\wheels\wheel_02_mesh.mesh" },
        @{ Id = 3; Mesh = "base\vehicles\cb2079\wheels\wheel_03_tuner10.mesh" },
        @{ Id = 4; Mesh = "base\vehicles\cb2079\wheels\wheel_04_turbofan.mesh" },
        @{ Id = 5; Mesh = "base\vehicles\cb2079\wheels\wheel_05_dub_barrel.mesh" },
        @{ Id = 6; Mesh = "base\vehicles\cb2079\wheels\wheel_06_cyber_barrel.mesh" },
        @{ Id = 7; Mesh = "base\vehicles\cb2079\wheels\wheel_07_steelie.mesh" },
        @{ Id = 8; Mesh = "base\vehicles\cb2079\wheels\wheel_07_steelie_raw.mesh" }
    )
    $tswMeshes = @(
        @{ Tag = "thin";  Mesh = "base\vehicles\cb2079\wheels\tire_01_ultrathin.mesh" },
        @{ Tag = "thick"; Mesh = "base\vehicles\cb2079\wheels\tire_02_thick.mesh" },
        @{ Tag = "knob";  Mesh = "base\vehicles\cb2079\wheels\tire_03_knobby.mesh" }
    )
    $spinnerMeshes = @(
        @{ Id = 5; Mesh = "base\vehicles\cb2079\wheels\wheel_05_dub_spinner.mesh" },
        @{ Id = 6; Mesh = "base\vehicles\cb2079\wheels\wheel_06_cyber_spinner.mesh" }
    )

    Write-Host "=== [4/6] Generating auto-calibrated patch .ent files for all verified 4-6 wheel cars ==="
    $cruidCounter = [uint64]9208000000000000000
    $xlMap = [ordered]@{}
    $builtPatches = New-Object System.Collections.ArrayList
    $slotlessBrakePatches = New-Object 'System.Collections.Generic.HashSet[string]'
    $skippedCount = 0

    # Group discovered .ent paths by filename stem so base+ep1 duplicates share 1 patch .ent
    $byStem = [ordered]@{}
    foreach ($item in $entIndex) {
        $stem = $item.FileName.ToLowerInvariant()
        if (-not $byStem.Contains($stem)) {
            $byStem[$stem] = [PSCustomObject]@{
                Stem = $stem
                PrimaryJson = $item.FlatJson
                Targets = (New-Object System.Collections.ArrayList)
            }
        }
        [void]$byStem[$stem].Targets.Add($item.Rel)
    }

    # Pre-scan verified 4-6 wheel .ent files to collect all referenced vanilla .app files
    Write-Host "  Pre-scanning vanilla .app references across candidate car chassis..."
    $neededAppSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    $stemAppMap = @{}
    $scannedRimNames = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    $scannedTireNames = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)

    $stemBodyWidth = @{}
    $beaterCustomAppMax = @{
        "v_standard2_archer_hella__basic_01"      = 185
        "v_standard2_mizutani_hozuki__basic_01"   = 183
        "v_standard2_makigai_maimai_01_basic_01"  = 172
        "v_standard2_thorton_galena_01__basic_01" = 162
    }
    $heroCordMap = @{
        "panam_vehicle"                           = "base\vehicles\cb2079\aero\cb2079_xmas_cord_panam.mesh"
        "judy_van"                                = "base\vehicles\cb2079\aero\cb2079_xmas_cord_judy.mesh"
        "v_standard2_archer_hella__basic_01"      = "base\vehicles\cb2079\aero\cb2079_xmas_cord_hella.mesh"
        "v_standard2_makigai_maimai_01_basic_01"  = "base\vehicles\cb2079\aero\cb2079_xmas_cord_maimai.mesh"
        "v_standard2_thorton_galena_01__basic_01" = "base\vehicles\cb2079\aero\cb2079_xmas_cord_galena.mesh"
        "v_standard2_mizutani_hozuki__basic_01"   = "base\vehicles\cb2079\aero\cb2079_xmas_cord_hozuki.mesh"
        "v_sport2_quadra_type66_nomad__basic_01"  = "base\vehicles\cb2079\aero\cb2079_xmas_cord_javelina.mesh"
        "v_sport2_quadra_type66__basic_01"        = "base\vehicles\cb2079\aero\cb2079_xmas_cord_rowley.mesh"
        "v_sport2_quadra_type66_02__basic_01"     = "base\vehicles\cb2079\aero\cb2079_xmas_cord_rowley.mesh"
    }
    $heroWrapMap = @{
        "panam_vehicle"                           = "base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_panam.mesh"
        "judy_van"                                = "base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_judy.mesh"
        "v_standard2_archer_hella__basic_01"      = "base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_hella.mesh"
        "v_standard2_makigai_maimai_01_basic_01"  = "base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_maimai.mesh"
        "v_standard2_thorton_galena_01__basic_01" = "base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_galena.mesh"
        "v_standard2_mizutani_hozuki__basic_01"   = "base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_hozuki.mesh"
        "v_sport2_quadra_type66_nomad__basic_01"  = "base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_javelina.mesh"
        "v_sport2_quadra_type66__basic_01"        = "base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_rowley.mesh"
        "v_sport2_quadra_type66_02__basic_01"     = "base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_rowley.mesh"
    }

    foreach ($stem in $byStem.Keys) {
        $grp = $byStem[$stem]
        if (-not (Test-Path -LiteralPath $grp.PrimaryJson)) { continue }
        $entObjTmp = Get-Content -LiteralPath $grp.PrimaryJson -Raw -Encoding UTF8 | ConvertFrom-Json
        $rcTmp = $entObjTmp.Data.RootChunk
        $sNamesTmp = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
        foreach ($chk in @($rcTmp.compiledData.Data.Chunks)) {
            $ct = [string]$chk.'$type'
            if ($ct -eq "entSlotComponent" -and [string]$chk.name.'$value' -eq "vehicle_slots") {
                foreach ($sl in @($chk.slots)) { [void]$sNamesTmp.Add([string]$sl.slotName.'$value') }
            }
            if ($ct -in @("entPhysicalMeshComponent", "entMeshComponent", "entSkinnedMeshComponent", "entMorphTargetSkinnedMeshComponent")) {
                if ($null -ne $chk.PSObject.Properties["parentTransform"] -and $null -ne $chk.parentTransform -and $null -ne $chk.parentTransform.PSObject.Properties["Data"] -and $null -ne $chk.parentTransform.Data) {
                    $slN = [string]$chk.parentTransform.Data.slotName.'$value'
                    if ($slN -match '^wheel_(front|back)_(left|right)(_b)?$') {
                        $cnW = [string]$chk.name.'$value'
                        if (-not [string]::IsNullOrWhiteSpace($cnW) -and $cnW -notmatch '^cb2079_') {
                            if ($cnW -match '(tire|sidewall|_shadow|rubber|tread)') { [void]$scannedTireNames.Add($cnW) }
                            else { [void]$scannedRimNames.Add($cnW) }
                        }
                    }
                }
            }
        }
        if (-not ($sNamesTmp.Contains("wheel_front_left") -and $sNamesTmp.Contains("wheel_front_right") -and $sNamesTmp.Contains("wheel_back_left") -and $sNamesTmp.Contains("wheel_back_right"))) {
            continue
        }
        $appsForStem = New-Object System.Collections.ArrayList
        foreach ($ap in @($rcTmp.appearances)) {
            if ($null -ne $ap.PSObject.Properties["appearanceResource"] -and $null -ne $ap.appearanceResource) {
                $apDep = [string]$ap.appearanceResource.DepotPath.'$value'
                if ($apDep -match '\.app$') {
                    $apNorm = $apDep.ToLowerInvariant()
                    [void]$neededAppSet.Add($apNorm)
                    if (-not $appsForStem.Contains($apNorm)) { [void]$appsForStem.Add($apNorm) }
                }
            }
        }
        $stemAppMap[$stem] = @($appsForStem)
    }

    Write-Host "  Unbundling & serializing $($neededAppSet.Count) vanilla .app files for wheel catalog + trunk/body mesh bounds..."
    Unbundle-ByExactNames -ArchivePaths @($BaseAppArchive, $Ep1DataArchive) -OutDir $UnbundleDir -DepotPaths @($neededAppSet) -ChunkSize 25
    $appScanFlatDir = Join-Path $BuildWork "appscan_flat"
    New-Item -ItemType Directory -Path $appScanFlatDir -Force | Out-Null
    $appJsonLookup = @{}
    $aIdx = 0
    foreach ($apRel in ($neededAppSet | Sort-Object)) {
        $apFull = Join-Path $UnbundleDir $apRel
        if (Test-Path -LiteralPath $apFull) {
            $aIdx++
            $flatAp = ("a{0:D3}_" -f $aIdx) + [System.IO.Path]::GetFileName($apFull)
            Copy-Item -LiteralPath $apFull -Destination (Join-Path $appScanFlatDir $flatAp) -Force
            $appJsonLookup[$apRel] = Join-Path $JsonAppScanDir ($flatAp + ".json")
        }
    }
    if ($aIdx -gt 0) {
        [void](Invoke-Wkit @("convert", "serialize", $appScanFlatDir, "-o", $JsonAppScanDir))
    }

    # Scan all serialized .app.json files for:
    #   (1) Ground-truth vanilla wheel/tire/hubcap/shadow component CNames on wheel_*[_b] slots
    #   (2) Best trunk_01 / body_01 mesh path + localTransform per .app for trunk-edge & bodyWidth calibration
    #   (3) Max appearance component count per .app for hard <= 230 budget gate
    $appRearMeshInfo = @{}
    $appMaxComps = @{}
    $neededMeshSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($apRel in $appJsonLookup.Keys) {
        $apJsonPath = $appJsonLookup[$apRel]
        if (-not (Test-Path -LiteralPath $apJsonPath)) { continue }
        try {
            $aj = Get-Content -LiteralPath $apJsonPath -Raw -Encoding UTF8 | ConvertFrom-Json
            $bestTrunk = $null
            $bestBody = $null
            $maxC = 0
            foreach ($appEntry in @($aj.Data.RootChunk.appearances)) {
                $ad = $appEntry.Data
                if ($null -eq $ad -or $null -eq $ad.PSObject.Properties["compiledData"] -or $null -eq $ad.compiledData) { continue }
                $appChunks = @($ad.compiledData.Data.Chunks)
                if ($appChunks.Count -gt $maxC) { $maxC = $appChunks.Count }
                foreach ($ch in $appChunks) {
                    $ct = [string]$ch.'$type'
                    if ($ct -notin @("entPhysicalMeshComponent", "entMeshComponent", "entSkinnedMeshComponent", "entMorphTargetSkinnedMeshComponent")) { continue }
                    $cn = [string]$ch.name.'$value'
                    if ([string]::IsNullOrWhiteSpace($cn) -or $cn -match '^cb2079_') { continue }
                    $slN = ""
                    if ($null -ne $ch.PSObject.Properties["parentTransform"] -and $null -ne $ch.parentTransform -and $null -ne $ch.parentTransform.PSObject.Properties["Data"] -and $null -ne $ch.parentTransform.Data) {
                        $slN = [string]$ch.parentTransform.Data.slotName.'$value'
                    }
                    if ($slN -match '^wheel_(front|back)_(left|right)(_b)?$') {
                        if ($cn -match '(tire|sidewall|_shadow|rubber|tread)') { [void]$scannedTireNames.Add($cn) }
                        else { [void]$scannedRimNames.Add($cn) }
                    }
                    if ($null -ne $ch.PSObject.Properties["mesh"] -and $null -ne $ch.mesh) {
                        $mDep = [string]$ch.mesh.DepotPath.'$value'
                        if ($mDep -match '\.mesh$') {
                            $mNorm = $mDep.ToLowerInvariant()
                            $lx = 0.0; $ly = 0.0; $lz = 0.0
                            if ($null -ne $ch.PSObject.Properties["localTransform"] -and $null -ne $ch.localTransform) {
                                $lx = [double]$ch.localTransform.Position.x.Bits / 131072.0
                                $ly = [double]$ch.localTransform.Position.y.Bits / 131072.0
                                $lz = [double]$ch.localTransform.Position.z.Bits / 131072.0
                            }
                            if ($null -eq $bestTrunk -and $cn -match '^trunk(_\d+|_[a-z])?$' -and $cn -notmatch '(shadow|glass|window|light|lamp|spoiler|wing|logo|badge|decal|interior)') {
                                $bestTrunk = @{ Mesh = $mNorm; Slot = $slN; Pos = @($lx, $ly, $lz) }
                                [void]$neededMeshSet.Add($mNorm)
                            } elseif ($null -eq $bestBody -and $cn -match '^body(_\d+|_[a-z])?$' -and $cn -notmatch '(shadow|glass|window|interior|damage|wreck)') {
                                $bestBody = @{ Mesh = $mNorm; Slot = $slN; Pos = @($lx, $ly, $lz) }
                                [void]$neededMeshSet.Add($mNorm)
                            }
                        }
                    }
                }
            }
            $appRearMeshInfo[$apRel] = @{ Trunk = $bestTrunk; Body = $bestBody }
            $appMaxComps[$apRel] = $maxC
        } catch {
            Write-Warning "Failed scanning vanilla .app JSON '$apRel': $_"
        }
    }
    Write-Host "  Scanned $($appJsonLookup.Count) vanilla .apps: discovered $($scannedRimNames.Count) wheel/rim/hubcap comps, $($scannedTireNames.Count) tire/shadow comps, $($neededMeshSet.Count) trunk/body meshes."

    # Unbundle & serialize unique trunk_01 / body_01 meshes to extract real boundingBox rear trunk trailing edges
    Unbundle-ByExactNames -ArchivePaths @($BaseAppArchive, $Ep1DataArchive) -OutDir $UnbundleDir -DepotPaths @($neededMeshSet) -ChunkSize 25
    $meshFlatDir = Join-Path $BuildWork "mesh_flat"
    New-Item -ItemType Directory -Path $meshFlatDir -Force | Out-Null
    $meshJsonLookup = @{}
    $mIdx = 0
    foreach ($mRel in ($neededMeshSet | Sort-Object)) {
        $mFull = Join-Path $UnbundleDir $mRel
        if (Test-Path -LiteralPath $mFull) {
            $mIdx++
            $flatM = ("m{0:D3}_" -f $mIdx) + [System.IO.Path]::GetFileName($mFull)
            Copy-Item -LiteralPath $mFull -Destination (Join-Path $meshFlatDir $flatM) -Force
            $meshJsonLookup[$mRel] = Join-Path $JsonMeshDir ($flatM + ".json")
        }
    }
    if ($mIdx -gt 0) {
        [void](Invoke-Wkit @("convert", "serialize", $meshFlatDir, "-o", $JsonMeshDir))
    }
    $meshBboxLookup = @{}
    foreach ($mRel in $meshJsonLookup.Keys) {
        $mjPath = $meshJsonLookup[$mRel]
        if (-not (Test-Path -LiteralPath $mjPath)) { continue }
        try {
            $mj = Get-Content -LiteralPath $mjPath -Raw -Encoding UTF8 | ConvertFrom-Json
            $bb = $mj.Data.RootChunk.boundingBox
            if ($null -ne $bb -and $null -ne $bb.Min -and $null -ne $bb.Max) {
                $meshBboxLookup[$mRel] = @{
                    MinX = [double]$bb.Min.X
                    MaxX = [double]$bb.Max.X
                    MinY = [double]$bb.Min.Y
                    MaxY = [double]$bb.Max.Y
                    MinZ = [double]$bb.Min.Z
                    MaxZ = [double]$bb.Max.Z
                }
            }
        } catch {
            Write-Warning "Failed reading boundingBox from '$mRel': $_"
        }
    }
    Write-Host "  Extracted boundingBox bounds from $($meshBboxLookup.Count) trunk/body meshes."

    $stemBodyWidth = @{}
    $beaterCustomAppMax = @{
        "v_standard2_archer_hella__basic_01"      = 185
        "v_standard2_mizutani_hozuki__basic_01"   = 183
        "v_standard2_makigai_maimai_01_basic_01"  = 172
        "v_standard2_thorton_galena_01__basic_01" = 162
    }
    $heroCordMap = @{
        "panam_vehicle"                           = "base\vehicles\cb2079\aero\cb2079_xmas_cord_panam.mesh"
        "judy_van"                                = "base\vehicles\cb2079\aero\cb2079_xmas_cord_judy.mesh"
        "v_standard2_archer_hella__basic_01"      = "base\vehicles\cb2079\aero\cb2079_xmas_cord_hella.mesh"
        "v_standard2_makigai_maimai_01_basic_01"  = "base\vehicles\cb2079\aero\cb2079_xmas_cord_maimai.mesh"
        "v_standard2_thorton_galena_01__basic_01" = "base\vehicles\cb2079\aero\cb2079_xmas_cord_galena.mesh"
        "v_standard2_mizutani_hozuki__basic_01"   = "base\vehicles\cb2079\aero\cb2079_xmas_cord_hozuki.mesh"
        "v_sport2_quadra_type66_nomad__basic_01"  = "base\vehicles\cb2079\aero\cb2079_xmas_cord_javelina.mesh"
        "v_sport2_quadra_type66__basic_01"        = "base\vehicles\cb2079\aero\cb2079_xmas_cord_rowley.mesh"
        "v_sport2_quadra_type66_02__basic_01"     = "base\vehicles\cb2079\aero\cb2079_xmas_cord_rowley.mesh"
    }
    $heroWrapMap = @{
        "panam_vehicle"                           = "base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_panam.mesh"
        "judy_van"                                = "base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_judy.mesh"
        "v_standard2_archer_hella__basic_01"      = "base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_hella.mesh"
        "v_standard2_makigai_maimai_01_basic_01"  = "base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_maimai.mesh"
        "v_standard2_thorton_galena_01__basic_01" = "base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_galena.mesh"
        "v_standard2_mizutani_hozuki__basic_01"   = "base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_hozuki.mesh"
        "v_sport2_quadra_type66_nomad__basic_01"  = "base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_javelina.mesh"
        "v_sport2_quadra_type66__basic_01"        = "base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_rowley.mesh"
        "v_sport2_quadra_type66_02__basic_01"     = "base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_rowley.mesh"
    }

    foreach ($stem in $byStem.Keys) {
        $grp = $byStem[$stem]
        if (-not (Test-Path -LiteralPath $grp.PrimaryJson)) { $skippedCount++; continue }
        $entObj = Get-Content -LiteralPath $grp.PrimaryJson -Raw -Encoding UTF8 | ConvertFrom-Json
        $rc = $entObj.Data.RootChunk

        # Inspect vehicle_slots and rig path
        $slotNames = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
        $rigDepot = ""
        foreach ($chk in @($rc.compiledData.Data.Chunks)) {
            $ct = [string]$chk.'$type'
            if ($ct -eq "entSlotComponent" -and [string]$chk.name.'$value' -eq "vehicle_slots") {
                foreach ($sl in @($chk.slots)) {
                    [void]$slotNames.Add([string]$sl.slotName.'$value')
                }
            }
            if ($rigDepot -eq "" -and $ct -eq "entAnimatedComponent" -and $null -ne $chk.PSObject.Properties["rig"] -and $null -ne $chk.rig) {
                $dp = [string]$chk.rig.DepotPath.'$value'
                if ($dp -match '\.rig$') { $rigDepot = $dp.ToLowerInvariant() }
            }
        }

        # Require all 4 primary wheel slots
        if (-not ($slotNames.Contains("wheel_front_left") -and $slotNames.Contains("wheel_front_right") -and $slotNames.Contains("wheel_back_left") -and $slotNames.Contains("wheel_back_right"))) {
            $skippedCount++
            continue
        }

        $hasBrakes = ($slotNames.Contains("brake_front_left") -and $slotNames.Contains("brake_front_right") -and $slotNames.Contains("brake_back_left") -and $slotNames.Contains("brake_back_right"))
        $hasBrakesFrontB = ($slotNames.Contains("brake_front_left_b") -and $slotNames.Contains("brake_front_right_b"))
        $hasBrakesRearB  = ($slotNames.Contains("brake_back_left_b") -and $slotNames.Contains("brake_back_right_b"))

        # Load rig bone positions for auto-calibration AND exact 4w vs 6w detection!
        $bones = @{}
        if ($rigDepot -ne "" -and $rigLookup.ContainsKey($rigDepot)) {
            $bones = Get-RigBoneMap -RigJsonPath $rigLookup[$rigDepot]
        }
        $is6wFront = ($slotNames.Contains("wheel_front_left_b") -and $slotNames.Contains("wheel_front_right_b") -and ($bones.ContainsKey("wheel_front_left_b") -or $stem -match '(alvarado|hellhound|bratsk)'))
        $is6wRear  = ($slotNames.Contains("wheel_back_left_b") -and $slotNames.Contains("wheel_back_right_b") -and ($bones.ContainsKey("wheel_back_left_b") -or $stem -match '(merrimac|behemoth)'))

        $fl = if ($bones.ContainsKey("wheel_front_left")) { $bones["wheel_front_left"] } else { @(-0.85, 1.35, -0.30) }
        $fr = if ($bones.ContainsKey("wheel_front_right")) { $bones["wheel_front_right"] } else { @(0.85, 1.35, -0.30) }
        $bl = if ($bones.ContainsKey("wheel_back_left")) { $bones["wheel_back_left"] } else { @(-0.85, -1.35, -0.30) }
        $br = if ($bones.ContainsKey("wheel_back_right")) { $bones["wheel_back_right"] } else { @(0.85, -1.35, -0.30) }

        $halfTrack = [Math]::Max([Math]::Max([Math]::Abs($fl[0]), [Math]::Abs($fr[0])), [Math]::Max([Math]::Abs($bl[0]), [Math]::Abs($br[0])))
        if ($halfTrack -lt 0.55) { $halfTrack = 0.85 }
        $bodyWidth = $halfTrack * 2.0 + 0.16
        $widthScale = Clamp-Val ($bodyWidth / 1.80) 0.72 1.45

        $frontY = $fl[1] + 0.68
        if ($bones.ContainsKey("bumper_front_b")) {
            $by = [double]$bones["bumper_front_b"][1]
            if ($by -gt $fl[1] + 0.20) { $frontY = $by + 0.18 }
        }
        $chinZ = $fl[2] - 0.12

        # Real rear trunk trailing-edge auto-calibrator from trunk_01 / body_01 mesh boundingBox + localTransform
        # (replaces bumper_back_b.Y - 0.10 / trunk_a.Z + 0.06; rig-bone fallback clamped relative to bl.Y / bl.Z)
        $rearEdgeY = $bl[1] - 0.68
        $rearEdgeZ = $bl[2] + 0.54
        if ($bones.ContainsKey("trunk_a")) {
            $tz = [double]$bones["trunk_a"][2]
            if ($tz -gt ($bl[2] + 0.25) -and $tz -lt ($bl[2] + 0.88)) { $rearEdgeZ = $tz + 0.04 }
        }
        $resolvedFromMesh = $false
        $stemApps = if ($stemAppMap.ContainsKey($stem)) { @($stemAppMap[$stem]) } else { @() }
        foreach ($apRel in $stemApps) {
            if (-not $appRearMeshInfo.ContainsKey($apRel)) { continue }
            $info = $appRearMeshInfo[$apRel]
            $trunkRef = $info.Trunk
            $bodyRef  = $info.Body
            if ($null -ne $trunkRef -and $meshBboxLookup.ContainsKey($trunkRef.Mesh)) {
                $tbb = $meshBboxLookup[$trunkRef.Mesh]
                $slotOff = @(0.0, 0.0, 0.0)
                if (-not [string]::IsNullOrWhiteSpace($trunkRef.Slot) -and $bones.ContainsKey($trunkRef.Slot)) {
                    $slotOff = $bones[$trunkRef.Slot]
                } elseif ([string]::IsNullOrWhiteSpace($trunkRef.Slot) -and $bones.ContainsKey("_BaseWorld")) {
                    $bw = $bones["_BaseWorld"]
                    $slotOff = @( -([double]$bw[0]), -([double]$bw[1]), -([double]$bw[2]) )
                }
                $candY = [double]$slotOff[1] + [double]$trunkRef.Pos[1] + [double]$tbb.MinY
                $candZ = [double]$slotOff[2] + [double]$trunkRef.Pos[2] + [double]$tbb.MaxZ
                if ($candY -lt ($bl[1] - 0.15) -and $candY -gt ($bl[1] - 1.55)) {
                    $rearEdgeY = $candY
                    $resolvedFromMesh = $true
                }
                if ($candZ -gt ($bl[2] + 0.28) -and $candZ -lt ($bl[2] + 0.90)) {
                    $rearEdgeZ = $candZ
                }
                if ($resolvedFromMesh) { break }
            }
            if (-not $resolvedFromMesh -and $null -ne $bodyRef -and $meshBboxLookup.ContainsKey($bodyRef.Mesh)) {
                $bbb = $meshBboxLookup[$bodyRef.Mesh]
                $slotOff = @(0.0, 0.0, 0.0)
                if (-not [string]::IsNullOrWhiteSpace($bodyRef.Slot) -and $bones.ContainsKey($bodyRef.Slot)) {
                    $slotOff = $bones[$bodyRef.Slot]
                } elseif ([string]::IsNullOrWhiteSpace($bodyRef.Slot) -and $bones.ContainsKey("_BaseWorld")) {
                    $bw = $bones["_BaseWorld"]
                    $slotOff = @( -([double]$bw[0]), -([double]$bw[1]), -([double]$bw[2]) )
                }
                $candY = [double]$slotOff[1] + [double]$bodyRef.Pos[1] + [double]$bbb.MinY + 0.06
                if ($candY -lt ($bl[1] - 0.15) -and $candY -gt ($bl[1] - 1.55)) {
                    $rearEdgeY = $candY
                    $resolvedFromMesh = $true
                    break
                }
            }
        }
        $rearEdgeY = Clamp-Val $rearEdgeY ($bl[1] - 1.55) ($bl[1] - 0.15)
        $rearEdgeZ = Clamp-Val $rearEdgeZ ($bl[2] + 0.28) ($bl[2] + 0.90)
        $rearY = $rearEdgeY

        # Resolve real body width from body_01.mesh MinX/MaxX for CLK GTR >= +30 cm/side overhang
        $bodyWidthActual = Clamp-Val ($halfTrack * 2.0 + 0.16) 1.20 3.20
        $maxAppForStem = 0
        foreach ($apRel in $stemApps) {
            if ($appMaxComps.ContainsKey($apRel) -and $appMaxComps[$apRel] -gt $maxAppForStem) {
                $maxAppForStem = $appMaxComps[$apRel]
            }
            if ($appRearMeshInfo.ContainsKey($apRel)) {
                $bRef = $appRearMeshInfo[$apRel].Body
                if ($null -ne $bRef -and $meshBboxLookup.ContainsKey($bRef.Mesh)) {
                    $bbbX = $meshBboxLookup[$bRef.Mesh]
                    $bwCand = [double]$bbbX.MaxX - [double]$bbbX.MinX
                    if ($bwCand -ge 1.20 -and $bwCand -le 3.20) {
                        $bodyWidthActual = $bwCand
                    }
                }
            }
        }
        if ($beaterCustomAppMax.ContainsKey($stem)) {
            $maxAppForStem = $beaterCustomAppMax[$stem]
        }
        $stemBodyWidth[$stem] = $bodyWidthActual

        # Estimate wheel radius from BaseWorld.Z + fl.Z (vehicle root Z of wheel hub ~= R_phys)
        $rEst = 0.355
        if ($bones.ContainsKey("_BaseWorld")) {
            $hubRootZ = [double]$bones["_BaseWorld"][2] + [double]$fl[2]
            if ($hubRootZ -ge 0.22 -and $hubRootZ -le 0.58) {
                $rEst = $hubRootZ
            }
        }
        $wScaleYZ = Clamp-Val ($rEst / 0.3569) 0.66 1.35
        $wScaleX  = Clamp-Val ($wScaleYZ * 0.92) 0.72 1.35
        $wheelScale = @($wScaleX, $wScaleYZ, $wScaleYZ)

        $splitterPos    = @(0.0, $frontY, $chinZ)
        $lipSpoilerPos  = @(0.0, [Math]::Round($rearEdgeY + 0.04, 3), [Math]::Round($rearEdgeZ, 3))
        $wingSpoilerPos = @(0.0, [Math]::Round($rearEdgeY + 0.16, 3), [Math]::Round($rearEdgeZ - 0.01, 3))
        $ecuPos         = @(-0.30, ($fl[1] + 0.22), ($fl[2] + 0.58))
        $ecuYaw         = -15.0
        if ($bones.ContainsKey("hood_a") -and [double]$bones["hood_a"][1] -lt 0.0) {
            $ecuPos = @(0.22, ($bl[1] - 0.20), ($bl[2] + 0.45))
            $ecuYaw = 180.0
        }
        $midY = 0.5 * ($fl[1] + $bl[1])
        $ugZ = $fl[2] - 0.10
        $lightsCfg = @{
            L = @(-($halfTrack - 0.06), $midY, $ugZ)
            R = @( ($halfTrack - 0.06), $midY, $ugZ)
            F = @(0.0, ($fl[1] * 0.85), ($ugZ - 0.02))
            B = @(0.0, ($bl[1] * 0.85), ($ugZ - 0.02))
            Nos = @(0.0, ($rearY - 0.14), ($bl[2] + 0.02))
            Purge = @(0.0, ($fl[1] + 0.10), ($fl[2] + 0.52))
        }

        if ($beaterOverrides.ContainsKey($stem)) {
            $ov = $beaterOverrides[$stem]
            $wheelScale     = $ov.WheelScale
            $widthScale     = $ov.WidthScale
            $splitterPos    = $ov.SplitterPos
            $lipSpoilerPos  = $ov.LipSpoilerPos
            $wingSpoilerPos = $ov.WingSpoilerPos
            $ecuPos         = $ov.EcuPos
            $ecuYaw         = $ov.EcuYaw
            $lightsCfg      = $ov.Lights
        }

        $isBeater = $beaterOverrides.ContainsKey($stem)

        # Build clean patch .ent object
        $patchObj = Deep-Clone $entObj
        $prc = $patchObj.Data.RootChunk
        $prc.appearances = @()
        $prc.defaultAppearance.'$value' = "None"
        $prc.includes = @()
        $prc.inplaceResources = @()

        $nextH = 500
        $comps = New-Object System.Collections.ArrayList
        $chunks = New-Object System.Collections.ArrayList
        $cruidDict = [ordered]@{}
        $depSet = New-Object 'System.Collections.Generic.HashSet[string]'

        [void]$chunks.Add((Deep-Clone $prc.compiledData.Data.Chunks[0]))
        $cruidDict["0"] = "0"
        $cIdx = 1

        $addMesh = {
            param([string]$cName, [string]$mPath, [string]$sName, [double[]]$posM, [double]$yawD, [double[]]$scXYZ)
            $script:cruidCounter++
            $cid = [string]$script:cruidCounter
            $pair = New-EntMeshCompPair -TemplateComp $meshTplComp -TemplateChunk $meshTplChunk `
                -CompName $cName -MeshPath $mPath -MeshApp "default" -SlotName $sName `
                -Cruid $cid -NextHandleId ([ref]$nextH) -PosMeters $posM -YawDeg $yawD -ScaleXYZ $scXYZ
            [void]$comps.Add($pair[0])
            [void]$chunks.Add($pair[1])
            $cruidDict[[string]$cIdx] = $cid
            $cIdx++
            [void]$depSet.Add($mPath)
        }

        $addLight = {
            param([string]$cName, [double[]]$posM, [double]$rad, [int]$fog, [int[]]$rgb)
            $script:cruidCounter++
            $cid = [string]$script:cruidCounter
            $pair = New-EntLightCompPair -TemplateComp $lightTplComp -TemplateChunk $lightTplChunk `
                -CompName $cName -Cruid $cid -NextHandleId ([ref]$nextH) -PosMeters $posM -Radius $rad -ScaleVolFog $fog -ColorRGB $rgb
            [void]$comps.Add($pair[0])
            [void]$chunks.Add($pair[1])
            $cruidDict[[string]$cIdx] = $cid
            $cIdx++
        }

        # 1. Always inject Front Splitters 1..7 + Rear Spoilers 1..9 (CLK GTR +32cm/side, Guardrail +20cm/side, Plow +7cm/side)
        $aeroScale  = @($widthScale, $widthScale, $widthScale)
        $clkScaleX  = [Math]::Round(($bodyWidthActual + 0.64) / 1.936, 4)
        $clkScale   = @($clkScaleX, $widthScale, $widthScale)
        $railScaleX = [Math]::Round(($bodyWidthActual + 0.40) / 1.934, 4)
        $railScale  = @($railScaleX, $widthScale, $widthScale)
        $plowScaleX = [Math]::Round(($bodyWidthActual + 0.14) / 1.920, 4)
        $plowScale  = @($plowScaleX, $widthScale, $widthScale)

        for ($s = 1; $s -le 4; $s++) {
            . $addMesh ("cb2079_splitter_" + $s) ("base\vehicles\cb2079\aero\cb2079_splitter_" + $s + ".mesh") "Base" $splitterPos 0.0 $aeroScale
        }
        . $addMesh "cb2079_splitter_5" "base\vehicles\cb2079\aero\cb2079_splitter_5.mesh" "Base" $splitterPos 0.0 $railScale
        . $addMesh "cb2079_splitter_6" "base\vehicles\cb2079\aero\cb2079_splitter_6.mesh" "Base" $splitterPos 0.0 $plowScale
        . $addMesh "cb2079_splitter_7" "base\vehicles\cb2079\aero\cb2079_splitter_7.mesh" "Base" $splitterPos 0.0 $plowScale

        for ($s = 1; $s -le 7; $s++) {
            $targetSpoilerPos = if ($s -eq 1 -or $s -eq 6) { $lipSpoilerPos } else { $wingSpoilerPos }
            $targetScale = if ($s -eq 7) { $clkScale } else { $aeroScale }
            . $addMesh ("cb2079_spoiler_" + $s) ("base\vehicles\cb2079\aero\cb2079_spoiler_" + $s + ".mesh") "Base" $targetSpoilerPos 0.0 $targetScale
        }
        . $addMesh "cb2079_spoiler_8" "base\vehicles\cb2079\aero\cb2079_spoiler_8.mesh" "Base" $wingSpoilerPos 0.0 $railScale
        . $addMesh "cb2079_spoiler_9" "base\vehicles\cb2079\aero\cb2079_spoiler_9.mesh" "Base" $lipSpoilerPos  0.0 $railScale

        # 1b. Inject Stacked Double Rear Wings (1..5 + sleeve) + Welds (incl. weld_plow) + Xmas (incl. xmas_plow_{a,b}) + Cord + Tail + Light
        . $addMesh "cb2079_stack_sleeve" "base\vehicles\cb2079\aero\cb2079_stack_sleeve.mesh" "Base" $wingSpoilerPos 0.0 $aeroScale
        for ($sw = 1; $sw -le 5; $sw++) {
            $swScale = if ($sw -eq 4) { $clkScale } elseif ($sw -eq 5) { $railScale } else { $aeroScale }
            . $addMesh ("cb2079_stack_wing_" + $sw) ("base\vehicles\cb2079\aero\cb2079_stack_wing_" + $sw + ".mesh") "Base" $wingSpoilerPos 0.0 $swScale
        }
        . $addMesh "cb2079_weld_front"     "base\vehicles\cb2079\aero\cb2079_weld_front.mesh"     "Base" $splitterPos    0.0 $aeroScale
        . $addMesh "cb2079_weld_plow"      "base\vehicles\cb2079\aero\cb2079_weld_plow.mesh"      "Base" $splitterPos    0.0 $plowScale
        . $addMesh "cb2079_weld_rear_lip"  "base\vehicles\cb2079\aero\cb2079_weld_rear_lip.mesh"  "Base" $lipSpoilerPos  0.0 $aeroScale
        . $addMesh "cb2079_weld_rear_wing" "base\vehicles\cb2079\aero\cb2079_weld_rear_wing.mesh" "Base" $wingSpoilerPos 0.0 $aeroScale
        . $addMesh "cb2079_weld_rear_clk"  "base\vehicles\cb2079\aero\cb2079_weld_rear_clk.mesh"  "Base" $wingSpoilerPos 0.0 $clkScale

        . $addMesh "cb2079_xmas_front_a" "base\vehicles\cb2079\aero\cb2079_xmas_front_a.mesh" "Base" $splitterPos    0.0 $aeroScale
        . $addMesh "cb2079_xmas_front_b" "base\vehicles\cb2079\aero\cb2079_xmas_front_b.mesh" "Base" $splitterPos    0.0 $aeroScale
        . $addMesh "cb2079_xmas_plow_a"  "base\vehicles\cb2079\aero\cb2079_xmas_plow_a.mesh"  "Base" $splitterPos    0.0 $plowScale
        . $addMesh "cb2079_xmas_plow_b"  "base\vehicles\cb2079\aero\cb2079_xmas_plow_b.mesh"  "Base" $splitterPos    0.0 $plowScale
        . $addMesh "cb2079_xmas_lip_a"   "base\vehicles\cb2079\aero\cb2079_xmas_lip_a.mesh"   "Base" $lipSpoilerPos  0.0 $aeroScale
        . $addMesh "cb2079_xmas_lip_b"   "base\vehicles\cb2079\aero\cb2079_xmas_lip_b.mesh"   "Base" $lipSpoilerPos  0.0 $aeroScale
        . $addMesh "cb2079_xmas_wing_a"  "base\vehicles\cb2079\aero\cb2079_xmas_wing_a.mesh"  "Base" $wingSpoilerPos 0.0 $aeroScale
        . $addMesh "cb2079_xmas_wing_b"  "base\vehicles\cb2079\aero\cb2079_xmas_wing_b.mesh"  "Base" $wingSpoilerPos 0.0 $aeroScale

        if ($heroCordMap.ContainsKey($stem)) {
            . $addMesh "cb2079_xmas_cord" $heroCordMap[$stem] "Base" @(0.0, 0.0, 0.0) 0.0 @(1.0, 1.0, 1.0)
        } else {
            . $addMesh "cb2079_xmas_cord" "base\vehicles\cb2079\aero\cb2079_xmas_cord_generic.mesh" "Base" $lipSpoilerPos 0.0 $aeroScale
        }
        if ($heroWrapMap.ContainsKey($stem)) {
            . $addMesh "cb2079_xmas_hero_wrap" $heroWrapMap[$stem] "Base" @(0.0, 0.0, 0.0) 0.0 @(1.0, 1.0, 1.0)
        }

        $tailX  = [Math]::Round(0.88 * $widthScale, 3)
        $tailY  = [Math]::Round([double]$lipSpoilerPos[1] - 0.05, 3)
        $tailZ1 = [Math]::Round([double]$lipSpoilerPos[2] + 0.14, 3)
        . $addMesh "cb2079_xmas_tail_1" "base\vehicles\cb2079\aero\cb2079_xmas_tail_1.mesh" "Base" @($tailX, $tailY, $tailZ1) 0.0 @(1.0, 1.0, 1.0)
        . $addMesh "cb2079_xmas_tail_2" "base\vehicles\cb2079\aero\cb2079_xmas_tail_2.mesh" "Base" @($tailX, $tailY, [Math]::Round($tailZ1 - 0.32, 3)) 0.0 @(1.0, 1.0, 1.0)
        . $addMesh "cb2079_xmas_tail_3" "base\vehicles\cb2079\aero\cb2079_xmas_tail_3.mesh" "Base" @($tailX, $tailY, [Math]::Round($tailZ1 - 0.64, 3)) 0.0 @(1.0, 1.0, 1.0)

        $xmasLightPos = @(0.0, [Math]::Round([double]$lipSpoilerPos[1] - 0.18, 3), [Math]::Round([double]$lipSpoilerPos[2] + 0.25, 3))
        . $addLight "cb2079_xmas_light" $xmasLightPos 2.8 20 @(255, 210, 140)

        # 2. Inject ECU laptop + 6 lights + universal std wheels/sidewalls/spinners on all non-beater cars
        if (-not $isBeater) {
            if (($maxAppForStem + $comps.Count + 1) -le 230) {
                . $addMesh "cb2079_ecu_laptop" "base\vehicles\cb2079\props\cb2079_ecu_laptop.mesh" "Base" $ecuPos $ecuYaw @(1.0, 1.0, 1.0)
            } else {
                Write-Host ("  [TIER-1d ECU DROP] {0}: maxApp={1}, keeping aero/styling only (total={2} <= 230)" -f $stem, $maxAppForStem, ($maxAppForStem + $comps.Count))
            }
            if (($maxAppForStem + $comps.Count + 6) -le 230) {
                . $addLight "cb2079_underglow_l"     $lightsCfg.L     2.5 22 @(0, 240, 255)
                . $addLight "cb2079_underglow_r"     $lightsCfg.R     2.5 22 @(0, 240, 255)
                . $addLight "cb2079_underglow_f"     $lightsCfg.F     2.2 18 @(0, 240, 255)
                . $addLight "cb2079_underglow_b"     $lightsCfg.B     2.2 18 @(0, 240, 255)
                . $addLight "cb2079_nos_light"       $lightsCfg.Nos   2.4 26 @(0, 210, 255)
                . $addLight "cb2079_nos_purge_light" $lightsCfg.Purge 2.0 24 @(0, 230, 255)
            } else {
                Write-Host ("  [TIER-1c LIGHTS DROP] {0}: maxApp={1}, keeping aero/styling + ecu (total={2} <= 230)" -f $stem, $maxAppForStem, ($maxAppForStem + $comps.Count))
            }

            $wheelCorners = @(
                @{ Tag = "fl"; Slot = "wheel_front_left" },
                @{ Tag = "fr"; Slot = "wheel_front_right" },
                @{ Tag = "bl"; Slot = "wheel_back_left" },
                @{ Tag = "br"; Slot = "wheel_back_right" }
            )
            if ($is6wFront) {
                $wheelCorners += @(
                    @{ Tag = "flb"; Slot = "wheel_front_left_b" },
                    @{ Tag = "frb"; Slot = "wheel_front_right_b" }
                )
            }
            if ($is6wRear) {
                $wheelCorners += @(
                    @{ Tag = "blb"; Slot = "wheel_back_left_b" },
                    @{ Tag = "brb"; Slot = "wheel_back_right_b" }
                )
            }

            $wheelAddCount = ($rimMeshes.Count + $tswMeshes.Count) * $wheelCorners.Count
            $brakeAddCount = 0
            if ($hasBrakes) {
                $bcN = 4 + $(if ($hasBrakesFrontB) { 2 } else { 0 }) + $(if ($hasBrakesRearB) { 2 } else { 0 })
                $brakeAddCount = $spinnerMeshes.Count * $bcN
            }
            $fitWheelsAndSpinners = (($maxAppForStem + $comps.Count + $wheelAddCount + $brakeAddCount) -le 230)
            $fitWheelsNoSpinners  = (($maxAppForStem + $comps.Count + $wheelAddCount) -le 230)
            if ($fitWheelsNoSpinners) {
                foreach ($rm in $rimMeshes) {
                    foreach ($wc in $wheelCorners) {
                        . $addMesh ("cb2079_rim_" + $rm.Id + "_std_" + $wc.Tag) $rm.Mesh $wc.Slot @(0.0, 0.0, 0.0) 0.0 $wheelScale
                    }
                }
                foreach ($tm in $tswMeshes) {
                    foreach ($wc in $wheelCorners) {
                        . $addMesh ("cb2079_tsw_" + $tm.Tag + "_std_" + $wc.Tag) $tm.Mesh $wc.Slot @(0.0, 0.0, 0.0) 0.0 $wheelScale
                    }
                }

                if ($hasBrakes -and $fitWheelsAndSpinners) {
                    $brakeCorners = @(
                        @{ Tag = "fl"; Slot = "brake_front_left";  Pos = @( 0.080, 0.0, 0.0); Yaw = 0.0 },
                        @{ Tag = "fr"; Slot = "brake_front_right"; Pos = @(-0.080, 0.0, 0.0); Yaw = 180.0 },
                        @{ Tag = "bl"; Slot = "brake_back_left";   Pos = @(-0.001, 0.0, 0.0); Yaw = 0.0 },
                        @{ Tag = "br"; Slot = "brake_back_right";  Pos = @( 0.001, 0.0, 0.0); Yaw = 180.0 }
                    )
                    if ($hasBrakesFrontB) {
                        $brakeCorners += @(
                            @{ Tag = "flb"; Slot = "brake_front_left_b";  Pos = @( 0.080, 0.0, 0.0); Yaw = 0.0 },
                            @{ Tag = "frb"; Slot = "brake_front_right_b"; Pos = @(-0.080, 0.0, 0.0); Yaw = 180.0 }
                        )
                    }
                    if ($hasBrakesRearB) {
                        $brakeCorners += @(
                            @{ Tag = "blb"; Slot = "brake_back_left_b";   Pos = @(-0.001, 0.0, 0.0); Yaw = 0.0 },
                            @{ Tag = "brb"; Slot = "brake_back_right_b";  Pos = @( 0.001, 0.0, 0.0); Yaw = 180.0 }
                        )
                    }
                    foreach ($sp in $spinnerMeshes) {
                        foreach ($bc in $brakeCorners) {
                            . $addMesh ("cb2079_spinner_" + $sp.Id + "_std_" + $bc.Tag) $sp.Mesh $bc.Slot $bc.Pos $bc.Yaw $wheelScale
                        }
                    }
                } else {
                    if ($hasBrakes -and -not $fitWheelsAndSpinners) {
                        Write-Host ("  [TIER-1a SPINNERS DROP] {0}: maxApp={1}, patch={2}, total={3} <= 230" -f $stem, $maxAppForStem, $comps.Count, ($maxAppForStem + $comps.Count))
                    }
                    [void]$slotlessBrakePatches.Add(($stem + "_patch.ent"))
                }
            } else {
                Write-Host ("  [TIER-1b WHEELS DROP] {0}: maxApp={1}, keeping all 40 aero/styling + 7 ecu/lights (total={2} <= 230)" -f $stem, $maxAppForStem, ($maxAppForStem + $comps.Count))
                [void]$slotlessBrakePatches.Add(($stem + "_patch.ent"))
            }

            # TIER-1w: Scaled Wheel Size (0.85x SMALL / 1.12x BIG) for all traffic & non-beater cars (4w +16, 6w +24, <= 230 hard gate)
            $wsAddCount = 4 * $wheelCorners.Count
            if (($maxAppForStem + $comps.Count + $wsAddCount) -le 230) {
                $wsSmScale = @([Math]::Round([double]$wheelScale[0] * 0.85, 3), [Math]::Round([double]$wheelScale[1] * 0.85, 3), [Math]::Round([double]$wheelScale[2] * 0.85, 3))
                $wsLgScale = @([Math]::Round([double]$wheelScale[0] * 1.12, 3), [Math]::Round([double]$wheelScale[1] * 1.12, 3), [Math]::Round([double]$wheelScale[2] * 1.12, 3))
                $wsRimMesh  = "base\vehicles\cb2079\wheels\wheel_01_te37.mesh"
                $wsTireMesh = "base\vehicles\standard\v_standard2_archer_quartz\entities\meshes\v_standard2_archer_quartz__ext01_tire_fl_01.mesh"
                foreach ($wc in $wheelCorners) {
                    . $addMesh ("cb2079_wheel_sm_" + $wc.Tag) $wsRimMesh  $wc.Slot @(0.0, 0.0, 0.0) 0.0 $wsSmScale
                    . $addMesh ("cb2079_tire_sm_"  + $wc.Tag) $wsTireMesh $wc.Slot @(0.0, 0.0, 0.0) 0.0 $wsSmScale
                    . $addMesh ("cb2079_wheel_lg_" + $wc.Tag) $wsRimMesh  $wc.Slot @(0.0, 0.0, 0.0) 0.0 $wsLgScale
                    . $addMesh ("cb2079_tire_lg_"  + $wc.Tag) $wsTireMesh $wc.Slot @(0.0, 0.0, 0.0) 0.0 $wsLgScale
                }
            } else {
                Write-Host ("  [TIER-1w WHEEL-SIZE DROP] {0}: maxApp={1}, patch={2}, total={3} <= 230" -f $stem, $maxAppForStem, $comps.Count, ($maxAppForStem + $comps.Count))
            }
        }

        # Hard build-time budget gate: maxAppComps + patchComps <= 230 on EVERY chassis!
        $totalBudget = $maxAppForStem + $comps.Count
        if ($totalBudget -gt 230) {
            throw "HARD BUDGET GATE FAIL on ${stem}: maxApp($maxAppForStem) + patch($($comps.Count)) = $totalBudget > 230!"
        }

        $prc.components = @($comps)
        $prc.compiledData.Data.Chunks = @($chunks)
        $prc.compiledData.Data.CruidDict = $cruidDict

        $deps = New-Object System.Collections.ArrayList
        foreach ($d in ($depSet | Sort-Object)) {
            [void]$deps.Add([ordered]@{
                DepotPath = [ordered]@{ '$type' = "ResourcePath"; '$storage' = "string"; '$value' = $d }
                Flags = "Soft"
            })
        }
        $prc.resolvedDependencies = @($deps)

        $patchFile = $stem + "_patch.ent"
        $outJsonPath = Join-Path $PatchJsonDir ($patchFile + ".json")
        $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]::WriteAllText($outJsonPath, ($patchObj | ConvertTo-Json -Depth 100 -Compress), $utf8NoBom)

        $patchDepot = "base\vehicles\cb2079\allcars\patches\" + $patchFile
        $xlMap[$patchDepot] = @($grp.Targets)
        [void]$builtPatches.Add([PSCustomObject]@{
            File = $patchFile; Targets = @($grp.Targets).Count; Comps = $comps.Count
            Is6wF = $is6wFront; Is6wR = $is6wRear; HasBrakes = $hasBrakes; IsBeater = $isBeater
        })
    }

    Write-Host "  Deserializing $($builtPatches.Count) patch .ent files (skipped $skippedCount non-car entities)..."
    [void](Invoke-Wkit @("convert", "deserialize", $PatchJsonDir, "-o", $PatchOutDir))

    # Pack archive
    $OutArchiveDir = Join-Path $RepoRoot "archive\pc\mod"
    $OutArchivePath = Join-Path $OutArchiveDir "Edgerunners2079_AllCars.archive"
    $OutXlPath = Join-Path $OutArchiveDir "Edgerunners2079_AllCars.xl"

    [void](Invoke-Wkit @("pack", $StageDir, "-o", $OutArchiveDir))
    $packedPath = Join-Path $OutArchiveDir "stage.archive"
    if (Test-Path -LiteralPath $OutArchivePath) { Remove-Item -LiteralPath $OutArchivePath -Force }
    Move-Item -LiteralPath $packedPath -Destination $OutArchivePath -Force

    # Write Edgerunners2079_AllCars.xl
    $xlLines = New-Object System.Collections.ArrayList
    [void]$xlLines.Add("# Edgerunners 2079 - Universal All-Cars ArchiveXL 1.29.0 .ent Patch Pack")
    [void]$xlLines.Add("# Auto-generated by tools/build_allcars_patch_archive.ps1 ($($builtPatches.Count) unique 4-6 wheel car/truck chassis)")
    [void]$xlLines.Add("resource:")
    [void]$xlLines.Add("  patch:")
    foreach ($pDepot in $xlMap.Keys) {
        [void]$xlLines.Add("    " + $pDepot + ":")
        foreach ($tgt in $xlMap[$pDepot]) {
            [void]$xlLines.Add("      - " + $tgt)
        }
    }
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($OutXlPath, ($xlLines -join "`r`n") + "`r`n", $utf8NoBom)

    Write-Host "=== [5/6] Generating Edgerunners2079StockWheelCatalog.reds (Ground-Truth Scanned + Fallback 4w/6w Matrix) ==="
    $rimNames = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    $tireNames = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    # Merge all ground-truth component names discovered from vanilla .app / .ent wheel_*[_b] slots
    foreach ($sr in $scannedRimNames) { [void]$rimNames.Add($sr) }
    foreach ($st in $scannedTireNames) { [void]$tireNames.Add($st) }
    # Merge static fallback matrix for complete coverage
    $corners4 = @("fl", "fr", "bl", "br")
    foreach ($c in $corners4) {
        foreach ($n in @("01", "02", "03", "04")) {
            [void]$rimNames.Add("wheel_${n}_${c}")
            [void]$rimNames.Add("wheel_${n}_${c}_a")
            [void]$rimNames.Add("wheel_${n}_${c}_b")
            [void]$rimNames.Add("wheel_${n}_${c}_center")
            [void]$rimNames.Add("wheel_${c}_${n}")
            [void]$rimNames.Add("wheel_${c}_a_${n}")
            [void]$rimNames.Add("wheel_${c}_b_${n}")
        }
        foreach ($n in @("05", "06", "07", "08")) {
            [void]$rimNames.Add("wheel_${c}_${n}")
            [void]$rimNames.Add("wheel_${c}_a_${n}")
            [void]$rimNames.Add("wheel_${c}_b_${n}")
        }
        foreach ($pfx in @("wheel_custom", "wheel_deathrace_01", "wheel_cortes", "wheel_hellhound", "wheel_quadra66", "wheel_riptide", "wheel_player_01", "wheel_nomad_01")) {
            [void]$rimNames.Add("${pfx}_${c}")
            [void]$rimNames.Add("${pfx}_${c}_a")
            [void]$rimNames.Add("${pfx}_${c}_b")
        }
        foreach ($n in @("01", "02", "03")) {
            foreach ($suf in @("", "_a", "_b")) {
                [void]$tireNames.Add("tire_${n}_${c}${suf}")
                [void]$tireNames.Add("tire_${n}_${c}${suf}_shadow")
                [void]$tireNames.Add("tire_flat_${n}_${c}${suf}")
                [void]$tireNames.Add("sidewall_${n}_${c}${suf}")
            }
            [void]$tireNames.Add("tire_${c}_${n}")
            [void]$tireNames.Add("tire_${c}_${n}_shadow")
        }
        [void]$tireNames.Add("sidewall_${c}")
        [void]$tireNames.Add("sidewall_${c}_a")
        [void]$tireNames.Add("sidewall_${c}_b")
    }
    $sortedRims = @(@($rimNames) | Sort-Object)
    $sortedTires = @(@($tireNames) | Sort-Object)
    Write-Host "  Cataloged $($sortedRims.Count) unique vanilla rim names and $($sortedTires.Count) unique vanilla tire/shadow names."

    $catLines = New-Object System.Collections.ArrayList
    [void]$catLines.Add("// Auto-generated by tools/build_allcars_patch_archive.ps1")
    [void]$catLines.Add("// Complete vanilla Patch 2.51 4-6 wheel rim & tire/shadow component CName catalog")
    [void]$catLines.Add("module Edgerunners2079")
    [void]$catLines.Add("")
    [void]$catLines.Add("public abstract class Edgerunners2079StockWheelCatalog {")
    [void]$catLines.Add("    public static func GetVanillaRimNames() -> array<CName> {")
    [void]$catLines.Add("        let out: array<CName>;")
    foreach ($rn in $sortedRims) {
        [void]$catLines.Add('        ArrayPush(out, n"' + $rn + '");')
    }
    [void]$catLines.Add("        return out;")
    [void]$catLines.Add("    }")
    [void]$catLines.Add("")
    [void]$catLines.Add("    public static func GetVanillaTireAndShadowNames() -> array<CName> {")
    [void]$catLines.Add("        let out: array<CName>;")
    foreach ($tn in $sortedTires) {
        [void]$catLines.Add('        ArrayPush(out, n"' + $tn + '");')
    }
    [void]$catLines.Add("        return out;")
    [void]$catLines.Add("    }")
    [void]$catLines.Add("}")
    $catPath = Join-Path $RepoRoot "r6\scripts\Edgerunners2079\Edgerunners2079StockWheelCatalog.reds"
    [System.IO.File]::WriteAllText($catPath, ($catLines -join "`r`n") + "`r`n", $utf8NoBom)

    Write-Host "=== [6/6] Mandatory Round-Trip Gate on Edgerunners2079_AllCars.archive ==="
    [void](Invoke-Wkit @("unbundle", $OutArchivePath, "-o", $RtExtract))
    $rtEntFiles = @(Get-ChildItem -Path $RtExtract -Filter "*.ent" -Recurse -File)
    if ($rtEntFiles.Count -ne $builtPatches.Count) {
        throw "Round-trip count mismatch: expected $($builtPatches.Count) patch .ents, got $($rtEntFiles.Count)."
    }
    $rtFlat = Join-Path $BuildWork "rt_flat"
    New-Item -ItemType Directory -Path $rtFlat -Force | Out-Null
    foreach ($rf in $rtEntFiles) {
        Copy-Item -LiteralPath $rf.FullName -Destination (Join-Path $rtFlat $rf.Name) -Force
    }
    [void](Invoke-Wkit @("convert", "serialize", $rtFlat, "-o", $RtJson))

    $globalCruids = New-Object 'System.Collections.Generic.HashSet[string]'
    $rtJsonFiles = @(Get-ChildItem -Path $RtJson -Filter "*.ent.json" -File)
    foreach ($jf in $rtJsonFiles) {
        $obj = Get-Content -LiteralPath $jf.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
        $rrc = $obj.Data.RootChunk
        $compsArr = @($rrc.components)
        $chunksArr = @($rrc.compiledData.Data.Chunks)
        $cruidCount = @($rrc.compiledData.Data.CruidDict.PSObject.Properties).Count
        if ($compsArr.Count -eq 0 -or $chunksArr.Count -ne ($compsArr.Count + 1) -or $cruidCount -ne ($compsArr.Count + 1)) {
            throw "RT structure fail in $($jf.Name): comps=$($compsArr.Count) chunks=$($chunksArr.Count) cruidDict=$cruidCount"
        }
        $entBaseName = $jf.Name -replace '\.json$', ''
        $entStem = $entBaseName -replace '_patch\.ent$', ''
        $isSlotless = $slotlessBrakePatches.Contains($entBaseName)
        $spoilerPosY = @{}
        $spoilerPosZ = @{}
        $clkScaleMap = @{}
        $railScaleMap = @{}
        for ($i = 0; $i -lt $compsArr.Count; $i++) {
            $ch = $chunksArr[$i + 1]
            $cn = [string]$ch.name.'$value'
            $ct = [string]$ch.'$type'
            $cid = [string]$ch.id
            if (-not $globalCruids.Add($cid)) {
                throw "Duplicate CRUID $cid in $($jf.Name)::$cn"
            }
            if ([int]$ch.isEnabled -ne 0) {
                throw "isEnabled!=0 in $($jf.Name)::$cn"
            }
            if ($ct -eq "vehicleLightComponent") {
                if ([string]$ch.lightType -ne "Default" -or [double]$ch.intensity -ne 0.0 -or [int]$ch.turnOnByDefault -ne 0) {
                    throw "Light guard fail in $($jf.Name)::$cn"
                }
            } elseif ($ct -eq "entMeshComponent") {
                if ([string]$ch.LODMode -ne "AlwaysVisible" -or [int]$ch.forceLODLevel -ne 0 -or [int]$ch.autoHideDistance -lt 80) {
                    throw "LOD guard fail in $($jf.Name)::$cn"
                }
                if ($cn -match '^cb2079_spoiler_([1-9])$') {
                    $spoilerPosY[$cn] = [int]$ch.localTransform.Position.y.Bits
                    $spoilerPosZ[$cn] = [int]$ch.localTransform.Position.z.Bits
                }
                if ($cn -in @("cb2079_spoiler_7", "cb2079_stack_wing_4", "cb2079_weld_rear_clk")) {
                    $clkScaleMap[$cn] = [double]$ch.visualScale.X
                }
                if ($cn -in @("cb2079_splitter_5", "cb2079_spoiler_8", "cb2079_spoiler_9", "cb2079_stack_wing_5")) {
                    $railScaleMap[$cn] = [double]$ch.visualScale.X
                }
                if ($isSlotless -and $null -ne $ch.parentTransform -and $null -ne $ch.parentTransform.Data) {
                    $sn = [string]$ch.parentTransform.Data.slotName.'$value'
                    if ($sn -match '^brake_') {
                        throw "Brake slot guard fail: $sn bound on slotless chassis $($jf.Name)"
                    }
                }
            }
        }
        # Assert CLK GTR +30 cm/side overhang AND Guardrail +17..+20 cm/side overhang on EVERY patched chassis
        if ($stemBodyWidth.ContainsKey($entStem)) {
            $bwAct = [double]$stemBodyWidth[$entStem]
            foreach ($ck in @("cb2079_spoiler_7", "cb2079_stack_wing_4", "cb2079_weld_rear_clk")) {
                if (-not $clkScaleMap.ContainsKey($ck)) { throw "Missing $ck in $($jf.Name)" }
                $spanM = $clkScaleMap[$ck] * 1.936
                if ($spanM -lt ($bwAct + 0.60)) {
                    throw "CLK GTR width guard fail in $($jf.Name)::${ck}: span=$([Math]::Round($spanM,3))m < bodyWidth($([Math]::Round($bwAct,3)))+0.60m"
                }
            }
            foreach ($rk in @("cb2079_splitter_5", "cb2079_spoiler_8", "cb2079_spoiler_9", "cb2079_stack_wing_5")) {
                if (-not $railScaleMap.ContainsKey($rk)) { throw "Missing $rk in $($jf.Name)" }
                $rSpanM = $railScaleMap[$rk] * 1.934
                if ($rSpanM -lt ($bwAct + 0.34)) {
                    throw "Guardrail width guard fail in $($jf.Name)::${rk}: span=$([Math]::Round($rSpanM,3))m < bodyWidth($([Math]::Round($bwAct,3)))+0.34m"
                }
            }
        }
        # Assert LipSpoilerPos.Y < WingSpoilerPos.Y on every patched chassis
        if (-not ($spoilerPosY.ContainsKey("cb2079_spoiler_1") -and $spoilerPosY.ContainsKey("cb2079_spoiler_6") -and $spoilerPosY.ContainsKey("cb2079_spoiler_7"))) {
            throw "Missing spoiler components in $($jf.Name)"
        }
        $lipYBits = $spoilerPosY["cb2079_spoiler_6"]
        $wingYBits = $spoilerPosY["cb2079_spoiler_7"]
        if ($spoilerPosY["cb2079_spoiler_1"] -ne $lipYBits) {
            throw "Spoiler #1 and #6 LipSpoilerPos.Y mismatch in $($jf.Name)"
        }
        if ($lipYBits -ge $wingYBits) {
            throw "Spoiler anchor guard fail in $($jf.Name): LipSpoilerPos.Y ($lipYBits) must be < WingSpoilerPos.Y ($wingYBits)"
        }
        if ($beaterOverrides.ContainsKey($entStem)) {
            $expOv = $beaterOverrides[$entStem]
            $expLipY  = Meters-ToBits $expOv.LipSpoilerPos[1]
            $expLipZ  = Meters-ToBits $expOv.LipSpoilerPos[2]
            $expWingY = Meters-ToBits $expOv.WingSpoilerPos[1]
            $expWingZ = Meters-ToBits $expOv.WingSpoilerPos[2]
            if ($lipYBits -ne $expLipY -or $spoilerPosZ["cb2079_spoiler_6"] -ne $expLipZ -or $wingYBits -ne $expWingY -or $spoilerPosZ["cb2079_spoiler_7"] -ne $expWingZ) {
                throw "Beater spoiler coord mismatch in $($jf.Name): got lip=($lipYBits,$($spoilerPosZ['cb2079_spoiler_6'])) wing=($wingYBits,$($spoilerPosZ['cb2079_spoiler_7']))"
            }
        }
    }

    $hasPanam = (@($builtPatches | Where-Object { $_.File -eq "panam_vehicle_patch.ent" }).Count -gt 0)
    $hasJudy  = (@($builtPatches | Where-Object { $_.File -eq "judy_van_patch.ent" }).Count -gt 0)
    if (-not $hasPanam -or -not $hasJudy) {
        throw "Hero quest vehicle patch missing! panam=$hasPanam judy=$hasJudy"
    }
    $n6wF = @($builtPatches | Where-Object { $_.Is6wF }).Count
    $n6wR = @($builtPatches | Where-Object { $_.Is6wR }).Count
    $nNoBrake = $slotlessBrakePatches.Count
    Write-Host "[PASS] Edgerunners2079_AllCars.archive round-trip verified (incl. Panam's Warhorse + Judy's Van, <= 230 gate, CLK GTR >= +30cm/side):"
    Write-Host "  Patched unique chassis: $($builtPatches.Count) (6w_front=$n6wF, 6w_rear=$n6wR, slotless_brakes=$nNoBrake)"
    Write-Host "  Total unique CRUIDs:    $($globalCruids.Count) (zero duplicates)"
    Write-Host "  XL targets mapped:      $($xlMap.Values | ForEach-Object { $_.Count } | Measure-Object -Sum | Select-Object -ExpandProperty Sum)"
} finally {
    if (Test-Path -LiteralPath $BuildWork) {
        Remove-Item -LiteralPath $BuildWork -Recurse -Force -ErrorAction SilentlyContinue
    }
}
