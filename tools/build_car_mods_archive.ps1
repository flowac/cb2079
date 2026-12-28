param(
    [string]$GameDir = "C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077",
    [string]$WkitCli = "",
    [string]$WorkDir = "",
    [switch]$ReusePackedMeshes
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

if ([string]::IsNullOrWhiteSpace($WorkDir)) {
    $WorkDir = if ($env:CB2079_WORK_DIR) { $env:CB2079_WORK_DIR } else { Join-Path $env:TEMP "cb2079_blender_work" }
}
$GlbDir = Join-Path $WorkDir "glb"
$RunId = "{0}_{1}" -f $PID, ([Guid]::NewGuid().ToString("N").Substring(0, 8))
$BuildWork = Join-Path $env:TEMP ("cb2079_carmods_build_" + $RunId)
$OutArchiveDir = Join-Path $RepoRoot "archive\pc\mod"
$OutArchivePath = Join-Path $OutArchiveDir "Edgerunners2079_CarMods.archive"
$OutXlPath = Join-Path $OutArchiveDir "Edgerunners2079_CarMods.xl"
$BaseAppArchive = Join-Path $GameDir "archive\pc\content\basegame_4_appearance.archive"
$BaseEngineArchive = Join-Path $GameDir "archive\pc\content\basegame_1_engine.archive"
$Ep1DataArchive = Join-Path $GameDir "archive\pc\ep1\ep1_2_gamedata.archive"
$WeldTexDir = Join-Path $RepoRoot "assets\car_mods\textures"

foreach ($reqArch in @($BaseAppArchive, $BaseEngineArchive, $Ep1DataArchive)) {
    if (-not (Test-Path -LiteralPath $reqArch)) {
        throw "Missing game archive '$reqArch'."
    }
}

$localDotnet = Join-Path $env:LOCALAPPDATA "Microsoft\dotnet"
$prevDotnetRoot = $env:DOTNET_ROOT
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

function Get-MaxHandleId {
    param($AppDef)
    $raw = $AppDef | ConvertTo-Json -Depth 50 -Compress
    $maxId = 2000
    foreach ($m in [regex]::Matches($raw, '"Handle(?:Ref)?Id":"(\d+)"')) {
        $val = [int]$m.Groups[1].Value
        if ($val -gt $maxId) { $maxId = $val }
    }
    return $maxId
}

function Meters-ToBits {
    param([double]$Meters)
    return [int][Math]::Round($Meters * 131072.0)
}

function New-MetalBaseMat {
    param(
        [double]$R, [double]$G, [double]$B,
        [double]$Metallic = 0.0,
        [double]$Roughness = 0.45,
        [int[]]$EmissiveColor = $null,
        [double]$EmissiveEV = 0.0,
        [string]$BaseColorTex = "engine\textures\small_white.xbm",
        [string]$MetalnessTex = "engine\textures\small_white.xbm",
        [string]$RoughnessTex = "engine\textures\small_white.xbm",
        [string]$NormalTex = "engine\textures\small_flat_normal.xbm"
    )
    $vals = New-Object System.Collections.ArrayList
    [void]$vals.Add([ordered]@{
        '$type' = "rRef:ITexture"
        BaseColor = [ordered]@{
            DepotPath = [ordered]@{ '$type' = "ResourcePath"; '$storage' = "string"; '$value' = $BaseColorTex }
            Flags = "Default"
        }
    })
    [void]$vals.Add([ordered]@{
        '$type' = "Vector4"
        BaseColorScale = [ordered]@{ '$type' = "Vector4"; W = 1.0; X = $R; Y = $G; Z = $B }
    })
    [void]$vals.Add([ordered]@{
        '$type' = "rRef:ITexture"
        Metalness = [ordered]@{
            DepotPath = [ordered]@{ '$type' = "ResourcePath"; '$storage' = "string"; '$value' = $MetalnessTex }
            Flags = "Default"
        }
    })
    [void]$vals.Add([ordered]@{ '$type' = "Float"; MetalnessScale = $Metallic })
    [void]$vals.Add([ordered]@{
        '$type' = "rRef:ITexture"
        Roughness = [ordered]@{
            DepotPath = [ordered]@{ '$type' = "ResourcePath"; '$storage' = "string"; '$value' = $RoughnessTex }
            Flags = "Default"
        }
    })
    [void]$vals.Add([ordered]@{ '$type' = "Float"; RoughnessScale = $Roughness })
    [void]$vals.Add([ordered]@{
        '$type' = "rRef:ITexture"
        Normal = [ordered]@{
            DepotPath = [ordered]@{ '$type' = "ResourcePath"; '$storage' = "string"; '$value' = $NormalTex }
            Flags = "Default"
        }
    })
    if ($null -ne $EmissiveColor -and $EmissiveColor.Count -eq 3 -and $EmissiveEV -gt 0.0) {
        [void]$vals.Add([ordered]@{
            '$type' = "rRef:ITexture"
            Emissive = [ordered]@{
                DepotPath = [ordered]@{ '$type' = "ResourcePath"; '$storage' = "string"; '$value' = "engine\textures\small_white.xbm" }
                Flags = "Default"
            }
        })
        [void]$vals.Add([ordered]@{
            '$type' = "Color"
            EmissiveColor = [ordered]@{ '$type' = "Color"; Alpha = 255; Red = $EmissiveColor[0]; Green = $EmissiveColor[1]; Blue = $EmissiveColor[2] }
        })
        [void]$vals.Add([ordered]@{ '$type' = "Float"; EmissiveEV = $EmissiveEV })
    }
    return [ordered]@{
        '$type' = "CMaterialInstance"
        audioTag = [ordered]@{ '$type' = "CName"; '$storage' = "string"; '$value' = "None" }
        baseMaterial = [ordered]@{
            DepotPath = [ordered]@{ '$type' = "ResourcePath"; '$storage' = "string"; '$value' = "engine\materials\metal_base.remt" }
            Flags = "Default"
        }
        cookingPlatform = "PLATFORM_None"
        enableMask = 0
        metadata = $null
        resourceVersion = 4
        values = @($vals)
    }
}

function Get-CrystalCoatMatFromMeshJson {
    param(
        [string]$MeshJsonPath,
        [string]$SlotName,
        [bool]$EnsureCoatLayerMin = $true
    )
    $obj = Get-Content -LiteralPath $MeshJsonPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $rc = $obj.Data.RootChunk
    $me = @($rc.materialEntries) | Where-Object { [string]$_.name.'$value' -eq $SlotName -and [int]$_.isLocalInstance -eq 1 } | Select-Object -First 1
    if ($null -eq $me) { throw "Could not locate local materialEntry '$SlotName' in '$MeshJsonPath'." }
    $mat = Deep-Clone $rc.localMaterialBuffer.materials[[int]$me.index]
    if ($EnsureCoatLayerMin) {
        $hasMin = $false
        $hasMax = $false
        foreach ($v in @($mat.values)) {
            if ($null -ne $v.PSObject.Properties["CoatLayerMin"]) { $v.CoatLayerMin = -1; $hasMin = $true }
            if ($null -ne $v.PSObject.Properties["CoatLayerMax"]) { $v.CoatLayerMax = 21; $hasMax = $true }
        }
        if (-not $hasMin -or -not $hasMax) {
            $newVals = New-Object System.Collections.ArrayList
            foreach ($v in @($mat.values)) { [void]$newVals.Add($v) }
            if (-not $hasMin) { [void]$newVals.Add([ordered]@{ '$type' = "Int32"; CoatLayerMin = -1 }) }
            if (-not $hasMax) { [void]$newVals.Add([ordered]@{ '$type' = "Int32"; CoatLayerMax = 21 }) }
            $mat.values = @($newVals)
        }
    }
    return $mat
}

function Build-CustomStaticMeshJson {
    param(
        [string]$SourceMeshJsonPath,
        [string]$OutMeshJsonPath,
        [string]$AppearanceName,
        [string[]]$SlotNames,
        [object[]]$Materials
    )
    if ($SlotNames.Count -ne $Materials.Count) {
        throw "SlotNames ($($SlotNames.Count)) != Materials ($($Materials.Count)) for $OutMeshJsonPath"
    }
    $meshObj = Get-Content -LiteralPath $SourceMeshJsonPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $rc = $meshObj.Data.RootChunk

    $chunkInfos = @($rc.renderResourceBlob.Data.header.renderChunkInfos)
    if ($chunkInfos.Count -ne $SlotNames.Count) {
        throw "Chunk count mismatch in '$SourceMeshJsonPath': mesh has $($chunkInfos.Count) submesh chunks, expected $($SlotNames.Count)."
    }

    # CRITICAL PATCH 2.51 CRASH GUARD (prevents Cyberpunk2077.exe+0xDA3207 OOB crash!)
    Set-JsonProp -Obj $rc -Name "preloadLocalMaterialInstances" -Value @()
    Set-JsonProp -Obj $rc -Name "preloadExternalMaterials" -Value @()
    Set-JsonProp -Obj $rc -Name "externalMaterials" -Value @()

    $entries = @()
    $chunkMats = @()
    for ($i = 0; $i -lt $SlotNames.Count; $i++) {
        $entries += [ordered]@{
            '$type' = "CMeshMaterialEntry"
            index = $i
            isLocalInstance = 1
            name = [ordered]@{ '$type' = "CName"; '$storage' = "string"; '$value' = $SlotNames[$i] }
        }
        $chunkMats += [ordered]@{ '$type' = "CName"; '$storage' = "string"; '$value' = $SlotNames[$i] }
    }
    $rc.localMaterialBuffer.materials = @($Materials)
    $rc.materialEntries = $entries

    $app0 = Deep-Clone $rc.appearances[0]
    $app0.Data.name.'$value' = $AppearanceName
    $app0.Data.chunkMaterials = $chunkMats
    $rc.appearances = @($app0)

    $jsonOut = $meshObj | ConvertTo-Json -Depth 100
    [System.IO.File]::WriteAllText($OutMeshJsonPath, $jsonOut, (New-Object System.Text.UTF8Encoding($false)))
}

function Set-MeshVisProps {
    param($Comp, $Chunk, [int]$AutoHideDistance = 120, [string]$LODMode = "AlwaysVisible", [int]$ForceLODLevel = 0)
    foreach ($o in @($Comp, $Chunk)) {
        Set-JsonProp -Obj $o -Name "autoHideDistance" -Value $AutoHideDistance
        Set-JsonProp -Obj $o -Name "LODMode" -Value $LODMode
        Set-JsonProp -Obj $o -Name "forceLODLevel" -Value $ForceLODLevel
    }
}

function New-ClonedCarPartPair {
    param(
        $TemplateComp,
        $TemplateChunk,
        [string]$CompName,
        [string]$MeshPath,
        [string]$MeshApp,
        [string]$SlotName,
        [string]$Cruid,
        [ref]$NextHandleId,
        [int]$IsEnabled = 1,
        [double[]]$PosMeters = @(0.0, 0.0, 0.0),
        [double]$YawDeg = 0.0,
        [double[]]$ScaleXYZ = @(1.0, 1.0, 1.0),
        [int[]]$PosBitsOverride = $null,
        [object]$OrientationOverride = $null
    )
    $c = Deep-Clone $TemplateComp
    $ch = Deep-Clone $TemplateChunk
    if ($null -ne $OrientationOverride) {
        $qi = [double]$OrientationOverride.i
        $qj = [double]$OrientationOverride.j
        $qk = [double]$OrientationOverride.k
        $qr = [double]$OrientationOverride.r
    } else {
        $qi = 0.0
        $qj = 0.0
        $halfRad = ($YawDeg * [Math]::PI / 180.0) * 0.5
        $qk = [Math]::Sin($halfRad)
        $qr = [Math]::Cos($halfRad)
        if ([Math]::Abs($qk) -lt 1e-12) { $qk = 0.0 }
        if ([Math]::Abs($qr) -lt 1e-12) { $qr = 0.0 }
    }
    if ($null -ne $PosBitsOverride -and $PosBitsOverride.Count -eq 3) {
        $px = [int]$PosBitsOverride[0]
        $py = [int]$PosBitsOverride[1]
        $pz = [int]$PosBitsOverride[2]
    } else {
        $px = Meters-ToBits $PosMeters[0]
        $py = Meters-ToBits $PosMeters[1]
        $pz = Meters-ToBits $PosMeters[2]
    }

    foreach ($o in @($c, $ch)) {
        $o.name.'$value' = $CompName
        $o.id = $Cruid
        $o.isEnabled = $IsEnabled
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
        $o.localTransform.Orientation.i = $qi
        $o.localTransform.Orientation.j = $qj
        $o.localTransform.Orientation.k = $qk
        $o.localTransform.Orientation.r = $qr
        if ($null -ne $o.PSObject.Properties["parentTransform"] -and $null -ne $o.parentTransform -and $null -ne $o.parentTransform.PSObject.Properties["Data"] -and $null -ne $o.parentTransform.Data) {
            $o.parentTransform.Data.bindName.'$value' = "vehicle_slots"
            $o.parentTransform.Data.slotName.'$value' = $SlotName
        }
    }
    if ($null -ne $c.PSObject.Properties["parentTransform"] -and $null -ne $ch.PSObject.Properties["parentTransform"]) {
        if ($null -ne $c.parentTransform.PSObject.Properties["HandleRefId"] -and $null -ne $ch.parentTransform.PSObject.Properties["HandleId"]) {
            $NextHandleId.Value++
            $hid = [string]$NextHandleId.Value
            $c.parentTransform.HandleRefId = $hid
            $ch.parentTransform.HandleId = $hid
        }
    }
    Set-MeshVisProps -Comp $c -Chunk $ch -AutoHideDistance 120 -LODMode "AlwaysVisible" -ForceLODLevel 0
    return @($c, $ch)
}

function New-ClonedVehicleLightPair {
    param(
        $TemplateComp,
        $TemplateChunk,
        [string]$CompName,
        [string]$LightType,
        [string]$Cruid,
        [ref]$NextHandleId,
        [double[]]$PosMeters,
        [double]$Radius,
        [double]$Intensity,
        [int]$ScaleVolFog,
        [int[]]$ColorRGB,
        [double]$FlickerStrength = 0.0,
        [double]$FlickerPeriod = 0.0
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
        Set-JsonProp -Obj $o -Name "lightType" -Value $LightType
        Set-JsonProp -Obj $o -Name "radius" -Value $Radius
        Set-JsonProp -Obj $o -Name "intensity" -Value 0.0
        Set-JsonProp -Obj $o -Name "scaleVolFog" -Value $ScaleVolFog

        if ($null -ne $o.PSObject.Properties["color"] -and $null -ne $o.color) {
            $o.color.Red = [int]$ColorRGB[0]
            $o.color.Green = [int]$ColorRGB[1]
            $o.color.Blue = [int]$ColorRGB[2]
            $o.color.Alpha = 255
        }
        if ($null -ne $o.PSObject.Properties["flicker"] -and $null -ne $o.flicker) {
            Set-JsonProp -Obj $o.flicker -Name "flickerStrength" -Value $FlickerStrength
            Set-JsonProp -Obj $o.flicker -Name "flickerPeriod" -Value $FlickerPeriod
            Set-JsonProp -Obj $o.flicker -Name "positionOffset" -Value 0.0
        }

        $o.localTransform.Position.x.Bits = $px
        $o.localTransform.Position.y.Bits = $py
        $o.localTransform.Position.z.Bits = $pz
        $o.localTransform.Orientation.i = 0
        $o.localTransform.Orientation.j = 0
        $o.localTransform.Orientation.k = 0
        $o.localTransform.Orientation.r = 1
        if ($null -ne $o.PSObject.Properties["parentTransform"] -and $null -ne $o.parentTransform -and $null -ne $o.parentTransform.PSObject.Properties["Data"] -and $null -ne $o.parentTransform.Data) {
            $o.parentTransform.Data.bindName.'$value' = "vehicle_slots"
            $o.parentTransform.Data.slotName.'$value' = "Base"
        }
    }
    if ($null -ne $c.PSObject.Properties["parentTransform"] -and $null -ne $ch.PSObject.Properties["parentTransform"]) {
        if ($null -ne $c.parentTransform.PSObject.Properties["HandleRefId"] -and $null -ne $ch.parentTransform.PSObject.Properties["HandleId"]) {
            $NextHandleId.Value++
            $hid = [string]$NextHandleId.Value
            $c.parentTransform.HandleRefId = $hid
            $ch.parentTransform.HandleId = $hid
        }
    }
    return @($c, $ch)
}

function Build-BeaterCustomAppJson {
    param(
        $FullAppObj,
        [string]$SourcePlayerAppName,
        [string]$TargetAppName,
        [string]$OutAppJsonPath,
        [string]$WheelMeshDepot,
        [string]$TireMeshDepot,
        [string]$TireShadowMeshDepot = "",
        [string[]]$WheelCompNames,
        [string[]]$TireCompNames,
        [string[]]$TireShadowCompNames = @(),
        [double[]]$WheelScale,
        [int]$WheelPosBits,
        [string[]]$DisableCompNames,
        [hashtable]$CleanRearBumper = $null,
        [hashtable]$EcuPlacement,
        [string]$EcuCruid,
        [object[]]$CustomParts,
        [hashtable]$LightLayout = $null,
        $StaticPartTemplateComp = $null,
        $StaticPartTemplateChunk = $null,
        [bool]$KeepStockWheels = $false,
        [hashtable]$SpinnerPosBits = $null,
        [string[]]$StripCompNames = @(),
        [bool]$StripNonBodyShadows = $false
    )
    $appObj = Deep-Clone $FullAppObj
    $srcPlayer = @($appObj.Data.RootChunk.appearances) | Where-Object { [string]$_.Data.name.'$value' -eq $SourcePlayerAppName } | Select-Object -First 1
    if ($null -eq $srcPlayer) { throw "Could not locate '$SourcePlayerAppName' appearance." }
    $appObj.Data.RootChunk.appearances = @($srcPlayer)
    $appDef = $appObj.Data.RootChunk.appearances[0].Data
    $appDef.name.'$value' = $TargetAppName

    $origComps = @($appDef.components)
    $origChunks = @($appDef.compiledData.Data.Chunks)
    if ($origComps.Count -ne $origChunks.Count) {
        throw "[$TargetAppName] Component/Chunk mismatch ($($origComps.Count) vs $($origChunks.Count))."
    }

    $nextHid = (Get-MaxHandleId -AppDef $appDef) + 100
    $keptComps = New-Object System.Collections.ArrayList
    $keptChunks = New-Object System.Collections.ArrayList
    $partTemplateComp = $StaticPartTemplateComp
    $partTemplateChunk = $StaticPartTemplateChunk
    $lightTemplateComp = $null
    $lightTemplateChunk = $null
    $vcIdx = -1
    $cornerTags = @("fl", "fr", "bl", "br")
    $capturedWheels = @{}
    $capturedTires = @{}
    $capturedTShads = @{}

    # Pre-collect stripped shadow proxy base names so we promote castShadows=Always on their visible meshes
    $promotedShadowBases = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    for ($si = 0; $si -lt $origComps.Count; $si++) {
        $scn = if ($null -ne $origComps[$si].PSObject.Properties["name"] -and $null -ne $origComps[$si].name) { [string]$origComps[$si].name.'$value' } else { "" }
        $isShadStrip = ($StripNonBodyShadows -and $scn -match '_shadow$' -and $scn -ne 'body_shadow') -or ($StripCompNames.Count -gt 0 -and $scn -in $StripCompNames -and $scn -match '_shadow$')
        if ($isShadStrip) {
            [void]$promotedShadowBases.Add(($scn -replace '_shadow$', ''))
        }
    }

    for ($i = 0; $i -lt $origComps.Count; $i++) {
        $c = $origComps[$i]
        $ch = $origChunks[$i]
        $ctype = [string]$c.'$type'
        $cname = if ($null -ne $c.PSObject.Properties["name"] -and $null -ne $c.name) { [string]$c.name.'$value' } else { "" }

        # CRITICAL PATCH 2.51 GUARD: Strip AppearanceProxyMesh so baked proxy NEVER z-fights!
        if ($ctype -eq "entAppearanceProxyMeshComponent" -or $cname -eq "AppearanceProxyMesh") {
            continue
        }
        # Budget trim: strip non-body *_shadow proxies & explicit orphan/clutter comps (castShadows promoted below)
        if ($StripNonBodyShadows -and $cname -match '_shadow$' -and $cname -ne 'body_shadow') {
            continue
        }
        if ($StripCompNames.Count -gt 0 -and $cname -in $StripCompNames) {
            continue
        }
        if ($promotedShadowBases.Contains($cname)) {
            foreach ($o in @($c, $ch)) {
                Set-JsonProp -Obj $o -Name "castShadows" -Value "Always"
                Set-JsonProp -Obj $o -Name "castLocalShadows" -Value "Always"
            }
        }

        if ($null -eq $partTemplateComp -and $ctype -in @("entMeshComponent", "entPhysicalMeshComponent") -and $cname -in $WheelCompNames) {
            $partTemplateComp = Deep-Clone $c
            $partTemplateChunk = Deep-Clone $ch
        }
        if ($null -eq $lightTemplateComp -and $ctype -eq "vehicleLightComponent") {
            $lightTemplateComp = Deep-Clone $c
            $lightTemplateChunk = Deep-Clone $ch
        }

        if ($ctype -match 'LightComponent' -and $cname -match '(?i)license_plate|plate_light|licence_plate') {
            foreach ($o in @($c, $ch)) {
                $o.isEnabled = 0
                if ($null -ne $o.PSObject.Properties["intensity"]) { $o.intensity = 0.0 }
                if ($null -ne $o.PSObject.Properties["turnOnByDefault"]) { $o.turnOnByDefault = 0 }
            }
        }

        if ($cname -in $DisableCompNames) {
            foreach ($o in @($c, $ch)) {
                $o.isEnabled = 0
                if ($null -ne $o.PSObject.Properties["chunkMask"]) {
                    $o.chunkMask = "0"
                }
            }
        }

        if ($null -ne $CleanRearBumper -and $cname -eq [string]$CleanRearBumper.Comp) {
            foreach ($o in @($c, $ch)) {
                $o.mesh.DepotPath.'$value' = [string]$CleanRearBumper.Mesh
                $o.mesh.DepotPath.'$storage' = "string"
                $o.meshAppearance.'$value' = [string]$CleanRearBumper.App
            }
        }

        if (-not $KeepStockWheels -and $cname -in $WheelCompNames) {
            foreach ($o in @($c, $ch)) {
                $o.mesh.DepotPath.'$value' = $WheelMeshDepot
                $o.mesh.DepotPath.'$storage' = "string"
                $o.meshAppearance.'$value' = "default"
                $o.visualScale.X = $WheelScale[0]
                $o.visualScale.Y = $WheelScale[1]
                $o.visualScale.Z = $WheelScale[2]
                $o.localTransform.Position.x.Bits = $WheelPosBits
            }
            Set-MeshVisProps -Comp $c -Chunk $ch -AutoHideDistance 120 -LODMode "AlwaysVisible" -ForceLODLevel 0
        }

        if (-not $KeepStockWheels -and $cname -in $TireCompNames) {
            foreach ($o in @($c, $ch)) {
                if (-not [string]::IsNullOrWhiteSpace($TireMeshDepot)) {
                    $o.mesh.DepotPath.'$value' = $TireMeshDepot
                    $o.mesh.DepotPath.'$storage' = "string"
                    $o.meshAppearance.'$value' = "default"
                }
                $o.visualScale.X = $WheelScale[0]
                $o.visualScale.Y = $WheelScale[1]
                $o.visualScale.Z = $WheelScale[2]
                $o.localTransform.Position.x.Bits = $WheelPosBits
            }
        }

        if (-not $KeepStockWheels -and $cname -in $TireShadowCompNames) {
            foreach ($o in @($c, $ch)) {
                if (-not [string]::IsNullOrWhiteSpace($TireShadowMeshDepot)) {
                    $o.mesh.DepotPath.'$value' = $TireShadowMeshDepot
                    $o.mesh.DepotPath.'$storage' = "string"
                    $o.meshAppearance.'$value' = "default"
                }
                $o.visualScale.X = $WheelScale[0]
                $o.visualScale.Y = $WheelScale[1]
                $o.visualScale.Z = $WheelScale[2]
                $o.localTransform.Position.x.Bits = $WheelPosBits
            }
        }

        $idxNew = $keptComps.Add($c)
        [void]$keptChunks.Add($ch)
        if ($ctype -eq "entVisualControllerComponent") { $vcIdx = $idxNew }

        for ($ci = 0; $ci -lt 4; $ci++) {
            if ($ci -lt $WheelCompNames.Count -and $cname -eq $WheelCompNames[$ci]) {
                $capturedWheels[$cornerTags[$ci]] = @($c, $ch)
            }
            if ($ci -lt $TireCompNames.Count -and $cname -eq $TireCompNames[$ci]) {
                $capturedTires[$cornerTags[$ci]] = @($c, $ch)
            }
            if ($ci -lt $TireShadowCompNames.Count -and $cname -eq $TireShadowCompNames[$ci]) {
                $capturedTShads[$cornerTags[$ci]] = @($c, $ch)
            }
        }
    }

    if ($null -eq $partTemplateComp) { throw "[$TargetAppName] Missing wheel entMeshComponent template." }

    # Always append exact CName cb2079_ecu_laptop (isEnabled=0 by default; toggled by Edgerunners2079HoodEcu.reds!)
    $ecuPair = New-ClonedCarPartPair -TemplateComp $partTemplateComp -TemplateChunk $partTemplateChunk `
        -CompName "cb2079_ecu_laptop" -MeshPath "base\vehicles\cb2079\props\cb2079_ecu_laptop.mesh" `
        -MeshApp "default" -SlotName "Base" -Cruid $EcuCruid -NextHandleId ([ref]$nextHid) `
        -IsEnabled 0 -PosMeters $EcuPlacement.Pos -YawDeg $EcuPlacement.Yaw
    [void]$keptComps.Add($ecuPair[0])
    [void]$keptChunks.Add($ecuPair[1])

    foreach ($p in $CustomParts) {
        $pScale = if ($p.ContainsKey("Scale")) { $p.Scale } else { @(1.0, 1.0, 1.0) }
        $pBits  = if ($p.ContainsKey("PosBits")) { $p.PosBits } else { $null }
        $pYaw   = if ($p.ContainsKey("Yaw")) { [double]$p.Yaw } else { 0.0 }
        $pair = New-ClonedCarPartPair -TemplateComp $partTemplateComp -TemplateChunk $partTemplateChunk `
            -CompName $p.Name -MeshPath $p.Mesh -MeshApp $p.App -SlotName $p.Slot `
            -Cruid $p.Cruid -NextHandleId ([ref]$nextHid) -IsEnabled $p.Enabled `
            -YawDeg $pYaw -ScaleXYZ $pScale -PosBitsOverride $pBits
        [void]$keptComps.Add($pair[0])
        [void]$keptChunks.Add($pair[1])
    }

    # Append 12 lightweight disabled-by-default decal components (4 styles x 3 sizes: sm/md/lg)
    $baseCruidInt = [int64]$EcuCruid
    $decalMeshes = @(
        @{ Id = 1; Mesh = "base\vehicles\cb2079\decals\cb2079_decal_01_stripes.mesh" },
        @{ Id = 2; Mesh = "base\vehicles\cb2079\decals\cb2079_decal_02_number79.mesh" },
        @{ Id = 3; Mesh = "base\vehicles\cb2079\decals\cb2079_decal_03_cyber_emblem.mesh" },
        @{ Id = 4; Mesh = "base\vehicles\cb2079\decals\cb2079_decal_04_drift_slash.mesh" }
    )
    $decalSizes = @(
        @{ Tag = "sm"; S = 0.75 },
        @{ Tag = "md"; S = 1.00 },
        @{ Tag = "lg"; S = 1.30 }
    )
    $decalIdx = 0
    foreach ($dm in $decalMeshes) {
        foreach ($ds in $decalSizes) {
            $decalIdx++
            $dName = "cb2079_decal_$($dm.Id)_$($ds.Tag)"
            $dCruid = [string]($baseCruidInt + 200 + $decalIdx)
            $dPair = New-ClonedCarPartPair -TemplateComp $partTemplateComp -TemplateChunk $partTemplateChunk `
                -CompName $dName -MeshPath $dm.Mesh -MeshApp "default" -SlotName "Base" `
                -Cruid $dCruid -NextHandleId ([ref]$nextHid) -IsEnabled 0 `
                -PosMeters @(0.0, 0.0, 0.0) -YawDeg 0.0 -ScaleXYZ @($ds.S, $ds.S, 1.0)
            [void]$keptComps.Add($dPair[0])
            [void]$keptChunks.Add($dPair[1])
        }
    }

    # Append disabled-by-default Small (0.85x YZ, 0.95x X) and Large (1.12x YZ, 1.04x X) wheel/tire/shadow/(spinner) sets
    $sizeSpecs = @(
        @{ Tag = "sm"; MX = 0.95; MYZ = 0.85 },
        @{ Tag = "lg"; MX = 1.04; MYZ = 1.12 }
    )
    $allSizeSpecs = @(
        @{ Tag = "sm";  MX = 0.95; MYZ = 0.85 },
        @{ Tag = "std"; MX = 1.00; MYZ = 1.00 },
        @{ Tag = "lg";  MX = 1.04; MYZ = 1.12 }
    )
    $wsIdx = 0
    $cornerSlotMap = @{
        "fl" = "wheel_front_left"
        "fr" = "wheel_front_right"
        "bl" = "wheel_back_left"
        "br" = "wheel_back_right"
    }
    foreach ($ss in $sizeSpecs) {
        foreach ($ct in $cornerTags) {
            foreach ($group in @(
                @{ Prefix = "wheel"; Map = $capturedWheels },
                @{ Prefix = "tire";  Map = $capturedTires  }
            )) {
                if ($group.Map.ContainsKey($ct)) {
                    $wsIdx++
                    $srcComp = $group.Map[$ct][0]
                    $srcChunk = $group.Map[$ct][1]
                    $wName = "cb2079_$($group.Prefix)_$($ss.Tag)_$ct"
                    $wCruid = [string]($baseCruidInt + 300 + $wsIdx)
                    $srcMesh = [string]$srcComp.mesh.DepotPath.'$value'
                    $srcApp = if ($null -ne $srcComp.PSObject.Properties["meshAppearance"] -and $null -ne $srcComp.meshAppearance) { [string]$srcComp.meshAppearance.'$value' } else { "default" }
                    $srcSlot = $cornerSlotMap[$ct]
                    if ($null -ne $srcChunk.PSObject.Properties["parentTransform"] -and $null -ne $srcChunk.parentTransform -and $null -ne $srcChunk.parentTransform.PSObject.Properties["Data"] -and $null -ne $srcChunk.parentTransform.Data) {
                        $candSlot = [string]$srcChunk.parentTransform.Data.slotName.'$value'
                        if (-not [string]::IsNullOrWhiteSpace($candSlot)) { $srcSlot = $candSlot }
                    }
                    $srcBits = @(
                        [int]$srcComp.localTransform.Position.x.Bits,
                        [int]$srcComp.localTransform.Position.y.Bits,
                        [int]$srcComp.localTransform.Position.z.Bits
                    )
                    $srcScale = @(
                        ([double]$srcComp.visualScale.X * $ss.MX),
                        ([double]$srcComp.visualScale.Y * $ss.MYZ),
                        ([double]$srcComp.visualScale.Z * $ss.MYZ)
                    )
                    $wPair = New-ClonedCarPartPair -TemplateComp $partTemplateComp -TemplateChunk $partTemplateChunk `
                        -CompName $wName -MeshPath $srcMesh -MeshApp $srcApp -SlotName $srcSlot `
                        -Cruid $wCruid -NextHandleId ([ref]$nextHid) -IsEnabled 0 `
                        -ScaleXYZ $srcScale -PosBitsOverride $srcBits -OrientationOverride $srcComp.localTransform.Orientation
                    [void]$keptComps.Add($wPair[0])
                    [void]$keptChunks.Add($wPair[1])
                }
            }
        }
    }

    # Append 12 disabled-by-default orthogonal tire sidewall components (3 profiles x std x 4 corners)
    # Kept std-only so beater .apps stay strictly <= 235 components (Patch 2.51 0x181043A 256-comp stack buffer limit).
    $stdSizeSpecs = @(
        @{ Tag = "std"; MX = 1.0; MYZ = 1.0 }
    )
    $tswSpecs = @(
        @{ Tag = "thin";  Mesh = "base\vehicles\cb2079\wheels\tire_01_ultrathin.mesh" },
        @{ Tag = "thick"; Mesh = "base\vehicles\cb2079\wheels\tire_02_thick.mesh"     },
        @{ Tag = "knob";  Mesh = "base\vehicles\cb2079\wheels\tire_03_knobby.mesh"    }
    )
    $tswIdx = 0
    $tswPosBits = @([int]$WheelPosBits, 0, 0)
    foreach ($tsw in $tswSpecs) {
        foreach ($ss in $stdSizeSpecs) {
            $tswScale = @(
                ([double]$WheelScale[0] * $ss.MX),
                ([double]$WheelScale[1] * $ss.MYZ),
                ([double]$WheelScale[2] * $ss.MYZ)
            )
            foreach ($ct in $cornerTags) {
                $tswSlot = $cornerSlotMap[$ct]
                $tswIdx++
                $tswCruid = [string]($baseCruidInt + 500 + $tswIdx)
                $tswPair = New-ClonedCarPartPair -TemplateComp $partTemplateComp -TemplateChunk $partTemplateChunk `
                    -CompName "cb2079_tsw_$($tsw.Tag)_$($ss.Tag)_$ct" -MeshPath $tsw.Mesh -MeshApp "default" -SlotName $tswSlot `
                    -Cruid $tswCruid -NextHandleId ([ref]$nextHid) -IsEnabled 0 `
                    -YawDeg 0.0 -ScaleXYZ $tswScale -PosBitsOverride $tswPosBits
                [void]$keptComps.Add($tswPair[0])
                [void]$keptChunks.Add($tswPair[1])
            }
        }
    }

    # Append 32 disabled-by-default orthogonal wheel style components (Styles 1..8 x std x 4 corners)
    # Style 0 = Kit/Stock (handled by vanilla wheel_* + cb2079_wheel_{sm,lg}_*)
    $rimStyleSpecs = @(
        @{ Id = 1; Mesh = "base\vehicles\cb2079\wheels\wheel_01_te37.mesh"        },
        @{ Id = 2; Mesh = "base\vehicles\cb2079\wheels\wheel_02_mesh.mesh"        },
        @{ Id = 3; Mesh = "base\vehicles\cb2079\wheels\wheel_03_tuner10.mesh"     },
        @{ Id = 4; Mesh = "base\vehicles\cb2079\wheels\wheel_04_turbofan.mesh"    },
        @{ Id = 5; Mesh = "base\vehicles\cb2079\wheels\wheel_05_dub_barrel.mesh"  },
        @{ Id = 6; Mesh = "base\vehicles\cb2079\wheels\wheel_06_cyber_barrel.mesh"},
        @{ Id = 7; Mesh = "base\vehicles\cb2079\wheels\wheel_07_steelie.mesh"     },
        @{ Id = 8; Mesh = "base\vehicles\cb2079\wheels\wheel_07_steelie_raw.mesh" }
    )
    $rcIdx = 0
    foreach ($rs in $rimStyleSpecs) {
        foreach ($ss in $stdSizeSpecs) {
            $rimScale = @(
                ([double]$WheelScale[0] * $ss.MX),
                ([double]$WheelScale[1] * $ss.MYZ),
                ([double]$WheelScale[2] * $ss.MYZ)
            )
            foreach ($ct in $cornerTags) {
                $rcSlot = $cornerSlotMap[$ct]
                $rcIdx++
                $rcCruid = [string]($baseCruidInt + 600 + $rcIdx)
                $rimPair = New-ClonedCarPartPair -TemplateComp $partTemplateComp -TemplateChunk $partTemplateChunk `
                    -CompName "cb2079_rim_$($rs.Id)_$($ss.Tag)_$ct" -MeshPath $rs.Mesh -MeshApp "default" -SlotName $rcSlot `
                    -Cruid $rcCruid -NextHandleId ([ref]$nextHid) -IsEnabled 0 `
                    -YawDeg 0.0 -ScaleXYZ $rimScale -PosBitsOverride $tswPosBits
                [void]$keptComps.Add($rimPair[0])
                [void]$keptChunks.Add($rimPair[1])
            }
        }
    }

    # Append 8 disabled-by-default orthogonal spinner components (DUB 5 & Cyber 6 x std x 4 corners) on ALL beater .apps
    if ($null -ne $SpinnerPosBits) {
        $spinnerStyleSpecs = @(
            @{ Id = 5; Mesh = "base\vehicles\cb2079\wheels\wheel_05_dub_spinner.mesh"   },
            @{ Id = 6; Mesh = "base\vehicles\cb2079\wheels\wheel_06_cyber_spinner.mesh" }
        )
        $brakeSlotMap = @{
            "fl" = "brake_front_left"
            "fr" = "brake_front_right"
            "bl" = "brake_back_left"
            "br" = "brake_back_right"
        }
        $spIdx = 0
        foreach ($sp in $spinnerStyleSpecs) {
            foreach ($ss in $stdSizeSpecs) {
                $spScale = @(
                    ([double]$WheelScale[0] * $ss.MX),
                    ([double]$WheelScale[1] * $ss.MYZ),
                    ([double]$WheelScale[2] * $ss.MYZ)
                )
                foreach ($ct in $cornerTags) {
                    $spIdx++
                    $spCruid = [string]($baseCruidInt + 800 + $spIdx)
                    $spYaw = if ($ct -eq "fr" -or $ct -eq "br") { 180.0 } else { 0.0 }
                    $spPair = New-ClonedCarPartPair -TemplateComp $partTemplateComp -TemplateChunk $partTemplateChunk `
                        -CompName "cb2079_spinner_$($sp.Id)_$($ss.Tag)_$ct" -MeshPath $sp.Mesh -MeshApp "default" -SlotName $brakeSlotMap[$ct] `
                        -Cruid $spCruid -NextHandleId ([ref]$nextHid) -IsEnabled 0 `
                        -YawDeg $spYaw -ScaleXYZ $spScale -PosBitsOverride $SpinnerPosBits[$ct]
                    [void]$keptComps.Add($spPair[0])
                    [void]$keptChunks.Add($spPair[1])
                }
            }
        }
    }

    if ($null -ne $LightLayout) {
        if ($null -eq $lightTemplateComp) { throw "[$TargetAppName] Missing vanilla vehicleLightComponent template." }
        $baseCruidInt = [int64]$EcuCruid
        $lightSpecs = @(
            @{ Name = "cb2079_underglow_l";     Type = "Default"; Pos = $LightLayout.UnderglowL; Radius = 2.4; Intensity = 520.0; Fog = 22; Color = @(0, 240, 255);   FStr = 0.0;  FPer = 0.0;  Off = 1 },
            @{ Name = "cb2079_underglow_r";     Type = "Default"; Pos = $LightLayout.UnderglowR; Radius = 2.4; Intensity = 520.0; Fog = 22; Color = @(0, 240, 255);   FStr = 0.0;  FPer = 0.0;  Off = 2 },
            @{ Name = "cb2079_underglow_f";     Type = "Default"; Pos = $LightLayout.UnderglowF; Radius = 2.1; Intensity = 460.0; Fog = 18; Color = @(0, 240, 255);   FStr = 0.0;  FPer = 0.0;  Off = 3 },
            @{ Name = "cb2079_underglow_b";     Type = "Default"; Pos = $LightLayout.UnderglowB; Radius = 2.1; Intensity = 460.0; Fog = 18; Color = @(0, 240, 255);   FStr = 0.0;  FPer = 0.0;  Off = 4 },
            @{ Name = "cb2079_nos_light";       Type = "Default"; Pos = $LightLayout.NosExhaust; Radius = 4.0; Intensity = 850.0; Fog = 45; Color = @(30, 180, 255);  FStr = 0.45; FPer = 0.08; Off = 5 },
            @{ Name = "cb2079_nos_purge_light"; Type = "Default"; Pos = $LightLayout.NosPurge;   Radius = 3.4; Intensity = 750.0; Fog = 60; Color = @(140, 235, 255); FStr = 0.35; FPer = 0.06; Off = 6 }
        )
        foreach ($ls in $lightSpecs) {
            $lCruid = [string]($baseCruidInt + [int64]$ls.Off)
            $lPair = New-ClonedVehicleLightPair -TemplateComp $lightTemplateComp -TemplateChunk $lightTemplateChunk `
                -CompName $ls.Name -LightType $ls.Type -Cruid $lCruid -NextHandleId ([ref]$nextHid) `
                -PosMeters $ls.Pos -Radius $ls.Radius -Intensity $ls.Intensity -ScaleVolFog $ls.Fog `
                -ColorRGB $ls.Color -FlickerStrength $ls.FStr -FlickerPeriod $ls.FPer
            [void]$keptComps.Add($lPair[0])
            [void]$keptChunks.Add($lPair[1])
        }
    }

    # Zero proxyMesh & parametersBuffer, rebuild CruidDict, resolvedDependencies, and AppearanceVisualController!
    if ($null -ne $appDef.PSObject.Properties["proxyMesh"] -and $null -ne $appDef.proxyMesh) {
        $appDef.proxyMesh.DepotPath.'$storage' = "uint64"
        $appDef.proxyMesh.DepotPath.'$value' = "0"
    }
    if ($null -ne $appDef.PSObject.Properties["parametersBuffer"] -and $null -ne $appDef.parametersBuffer) {
        Set-JsonProp -Obj $appDef.parametersBuffer -Name "parameterBuffers" -Value @()
    }

    $cruidDict = [ordered]@{}
    $seenCruids = New-Object 'System.Collections.Generic.HashSet[string]'
    $depPaths = New-Object 'System.Collections.Generic.HashSet[string]'
    $resolvedDeps = New-Object System.Collections.ArrayList
    $vcDeps = New-Object System.Collections.ArrayList

    for ($i = 0; $i -lt $keptComps.Count; $i++) {
        $c = $keptComps[$i]
        $cid = [string]$c.id
        $cname = if ($null -ne $c.PSObject.Properties["name"] -and $null -ne $c.name) { [string]$c.name.'$value' } else { "" }
        if (-not $seenCruids.Add($cid) -and $cname -like "cb2079_*") { throw "[$TargetAppName] Duplicate custom CRUID '$cid' on '$cname' at index $i." }
        $cruidDict[$i.ToString()] = $cid

        $compName = if ($null -ne $c.PSObject.Properties["name"] -and $null -ne $c.name) { [string]$c.name.'$value' } else { "" }
        if ($compName -in $DisableCompNames) {
            continue
        }

        if ($null -ne $c.PSObject.Properties["mesh"] -and $null -ne $c.mesh -and $null -ne $c.mesh.DepotPath) {
            $dp = [string]$c.mesh.DepotPath.'$value'
            if (-not [string]::IsNullOrWhiteSpace($dp) -and $dp -ne "0") {
                if ($depPaths.Add($dp)) {
                    [void]$resolvedDeps.Add([ordered]@{
                        DepotPath = [ordered]@{ '$type' = "ResourcePath"; '$storage' = "string"; '$value' = $dp }
                        Flags = "Soft"
                    })
                }
                $mApp = if ($null -ne $c.PSObject.Properties["meshAppearance"] -and $null -ne $c.meshAppearance) { [string]$c.meshAppearance.'$value' } else { "default" }
                [void]$vcDeps.Add([ordered]@{
                    '$type' = "entVisualControllerDependency"
                    appearanceName = [ordered]@{ '$type' = "CName"; '$storage' = "string"; '$value' = $mApp }
                    componentName = [ordered]@{ '$type' = "CName"; '$storage' = "string"; '$value' = [string]$c.name.'$value' }
                    mesh = [ordered]@{
                        DepotPath = [ordered]@{ '$type' = "ResourcePath"; '$storage' = "string"; '$value' = $dp }
                        Flags = "Default"
                    }
                })
            }
        }
    }

    if ($vcIdx -ge 0) {
        foreach ($vco in @($keptComps[$vcIdx], $keptChunks[$vcIdx])) {
            Set-JsonProp -Obj $vco -Name "appearanceDependency" -Value @($vcDeps)
        }
    }
    $appDef.components = @($keptComps)
    $appDef.compiledData.Data.Chunks = @($keptChunks)
    $appDef.compiledData.Data.CruidDict = $cruidDict
    Set-JsonProp -Obj $appDef -Name "resolvedDependencies" -Value @($resolvedDeps)

    $jsonOut = $appObj | ConvertTo-Json -Depth 100
    [System.IO.File]::WriteAllText($OutAppJsonPath, $jsonOut, (New-Object System.Text.UTF8Encoding($false)))
}

function Build-PoliceSpikeAppJson {
    param(
        $FullAppObj,
        [string]$SourceAppName,
        [string]$TargetAppName,
        [string]$OutAppJsonPath,
        $StaticPartTemplateComp,
        $StaticPartTemplateChunk
    )
    $appObj = Deep-Clone $FullAppObj
    $srcApp = @($appObj.Data.RootChunk.appearances) | Where-Object { [string]$_.Data.name.'$value' -eq $SourceAppName } | Select-Object -First 1
    if ($null -eq $srcApp) { throw "Could not locate '$SourceAppName' appearance in police donor .app." }
    $appObj.Data.RootChunk.appearances = @($srcApp)
    $appDef = $appObj.Data.RootChunk.appearances[0].Data
    $appDef.name.'$value' = $TargetAppName

    $origComps = @($appDef.components)
    $origChunks = @($appDef.compiledData.Data.Chunks)
    if ($origComps.Count -ne $origChunks.Count) {
        throw "[$TargetAppName] Component/Chunk mismatch ($($origComps.Count) vs $($origChunks.Count))."
    }

    $nextHid = (Get-MaxHandleId -AppDef $appDef) + 100
    $keptComps = New-Object System.Collections.ArrayList
    $keptChunks = New-Object System.Collections.ArrayList
    $lightTemplateComp = $null
    $lightTemplateChunk = $null
    $vcIdx = -1

    for ($i = 0; $i -lt $origComps.Count; $i++) {
        $c = $origComps[$i]
        $ch = $origChunks[$i]
        $ctype = [string]$c.'$type'
        if ($ctype -eq "entAppearanceProxyMeshComponent") {
            continue
        }
        if ($ctype -eq "vehicleLightComponent" -and $null -eq $lightTemplateComp) {
            $lightTemplateComp = Deep-Clone $c
            $lightTemplateChunk = Deep-Clone $ch
        }
        if ($ctype -eq "entVisualControllerComponent") {
            $vcIdx = $keptComps.Count
        }
        [void]$keptComps.Add($c)
        [void]$keptChunks.Add($ch)
    }

    if ($null -eq $lightTemplateComp) {
        throw "[$TargetAppName] Missing vanilla vehicleLightComponent template in '$SourceAppName'."
    }

    $spikeMeshDepot = "base\vehicles\cb2079\props\cb2079_spike_strip.mesh"
    $stripSpecs = @(
        @{ Name = "cb2079_spike_strip_f"; Pos = @(0.0,  4.65, -0.60); Cruid = "920790000000009001" },
        @{ Name = "cb2079_spike_strip_b"; Pos = @(0.0, -4.65, -0.60); Cruid = "920790000000009002" }
    )
    foreach ($ss in $stripSpecs) {
        $sPair = New-ClonedCarPartPair -TemplateComp $StaticPartTemplateComp -TemplateChunk $StaticPartTemplateChunk `
            -CompName $ss.Name -MeshPath $spikeMeshDepot -MeshApp "default" -SlotName "Base" `
            -Cruid $ss.Cruid -NextHandleId ([ref]$nextHid) -IsEnabled 0 `
            -PosMeters $ss.Pos -YawDeg 0.0 -ScaleXYZ @(1.0, 1.0, 1.0)
        [void]$keptComps.Add($sPair[0])
        [void]$keptChunks.Add($sPair[1])
    }

    $spikeLights = @(
        @{ Name = "cb2079_spike_light_f"; Pos = @(0.0,  4.65, -0.15); Cruid = "920790000000009011" },
        @{ Name = "cb2079_spike_light_b"; Pos = @(0.0, -4.65, -0.15); Cruid = "920790000000009012" }
    )
    foreach ($sl in $spikeLights) {
        $lPair = New-ClonedVehicleLightPair -TemplateComp $lightTemplateComp -TemplateChunk $lightTemplateChunk `
            -CompName $sl.Name -LightType "Default" -Cruid $sl.Cruid -NextHandleId ([ref]$nextHid) `
            -PosMeters $sl.Pos -Radius 6.5 -Intensity 1200.0 -ScaleVolFog 45 `
            -ColorRGB @(255, 20, 30) -FlickerStrength 0.35 -FlickerPeriod 0.22
        Set-JsonProp -Obj $lPair[0] -Name "isEnabled" -Value 0
        Set-JsonProp -Obj $lPair[1] -Name "isEnabled" -Value 0
        [void]$keptComps.Add($lPair[0])
        [void]$keptChunks.Add($lPair[1])
    }

    if ($null -ne $appDef.PSObject.Properties["proxyMesh"] -and $null -ne $appDef.proxyMesh) {
        $appDef.proxyMesh.DepotPath.'$storage' = "uint64"
        $appDef.proxyMesh.DepotPath.'$value' = "0"
    }
    if ($null -ne $appDef.PSObject.Properties["parametersBuffer"] -and $null -ne $appDef.parametersBuffer) {
        Set-JsonProp -Obj $appDef.parametersBuffer -Name "parameterBuffers" -Value @()
    }

    $cruidDict = [ordered]@{}
    $seenCruids = New-Object 'System.Collections.Generic.HashSet[string]'
    $depPaths = New-Object 'System.Collections.Generic.HashSet[string]'
    $resolvedDeps = New-Object System.Collections.ArrayList
    $vcDeps = New-Object System.Collections.ArrayList

    for ($i = 0; $i -lt $keptComps.Count; $i++) {
        $c = $keptComps[$i]
        $cid = [string]$c.id
        $cname = if ($null -ne $c.PSObject.Properties["name"] -and $null -ne $c.name) { [string]$c.name.'$value' } else { "" }
        if (-not $seenCruids.Add($cid) -and $cname -like "cb2079_*") { throw "[$TargetAppName] Duplicate custom CRUID '$cid' on '$cname' at index $i." }
        $cruidDict[$i.ToString()] = $cid

        if ($null -ne $c.PSObject.Properties["mesh"] -and $null -ne $c.mesh -and $null -ne $c.mesh.DepotPath) {
            $dp = [string]$c.mesh.DepotPath.'$value'
            if (-not [string]::IsNullOrWhiteSpace($dp) -and $dp -ne "0") {
                if ($depPaths.Add($dp)) {
                    [void]$resolvedDeps.Add([ordered]@{
                        DepotPath = [ordered]@{ '$type' = "ResourcePath"; '$storage' = "string"; '$value' = $dp }
                        Flags = "Soft"
                    })
                }
                $mApp = if ($null -ne $c.PSObject.Properties["meshAppearance"] -and $null -ne $c.meshAppearance) { [string]$c.meshAppearance.'$value' } else { "default" }
                [void]$vcDeps.Add([ordered]@{
                    '$type' = "entVisualControllerDependency"
                    appearanceName = [ordered]@{ '$type' = "CName"; '$storage' = "string"; '$value' = $mApp }
                    componentName = [ordered]@{ '$type' = "CName"; '$storage' = "string"; '$value' = [string]$c.name.'$value' }
                    mesh = [ordered]@{
                        DepotPath = [ordered]@{ '$type' = "ResourcePath"; '$storage' = "string"; '$value' = $dp }
                        Flags = "Default"
                    }
                })
            }
        }
    }

    if ($vcIdx -ge 0) {
        foreach ($vco in @($keptComps[$vcIdx], $keptChunks[$vcIdx])) {
            Set-JsonProp -Obj $vco -Name "appearanceDependency" -Value @($vcDeps)
        }
    }
    $appDef.components = @($keptComps)
    $appDef.compiledData.Data.Chunks = @($keptChunks)
    $appDef.compiledData.Data.CruidDict = $cruidDict
    Set-JsonProp -Obj $appDef -Name "resolvedDependencies" -Value @($resolvedDeps)

    $jsonOut = $appObj | ConvertTo-Json -Depth 100
    [System.IO.File]::WriteAllText($OutAppJsonPath, $jsonOut, (New-Object System.Text.UTF8Encoding($false)))
}

function Patch-VehicleEntJson {
    param(
        [string]$SrcEntJsonPath,
        [string]$TemplateAppearanceName,
        [string]$AppDepotDir,
        [string]$StockAppName,
        [object[]]$AppSpecs,
        [string]$OutEntJsonPath
    )
    $entObj = Get-Content -LiteralPath $SrcEntJsonPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $origApps = @($entObj.Data.RootChunk.appearances)
    $tpl = @($origApps) | Where-Object { [string]$_.name.'$value' -eq $TemplateAppearanceName } | Select-Object -First 1
    if ($null -eq $tpl) { throw "Could not find '$TemplateAppearanceName' in '$SrcEntJsonPath'." }
    $baseCloneTpl = Deep-Clone $tpl

    $newApps = New-Object System.Collections.ArrayList
    foreach ($ea in $origApps) {
        if (-not [string]::IsNullOrWhiteSpace($StockAppName) -and [string]$ea.name.'$value' -eq $TemplateAppearanceName) {
            $ea.appearanceName.'$value' = $StockAppName
            $ea.appearanceResource.DepotPath.'$value' = "$AppDepotDir\$StockAppName.app"
            $ea.appearanceResource.DepotPath.'$storage' = "string"
        }
        [void]$newApps.Add($ea)
    }
    foreach ($as in $AppSpecs) {
        $cloneEa = Deep-Clone $baseCloneTpl
        $cloneEa.name.'$value' = $as.Name
        $cloneEa.appearanceName.'$value' = $as.Name
        $cloneEa.appearanceResource.DepotPath.'$value' = "$AppDepotDir\$($as.Name).app"
        $cloneEa.appearanceResource.DepotPath.'$storage' = "string"
        [void]$newApps.Add($cloneEa)
    }
    $entObj.Data.RootChunk.appearances = @($newApps)
    [System.IO.File]::WriteAllText($OutEntJsonPath, ($entObj | ConvertTo-Json -Depth 100), (New-Object System.Text.UTF8Encoding($false)))
    return @{ Vanilla = $origApps.Count; Total = $newApps.Count; PlayerApp = $TemplateAppearanceName; StockApp = $StockAppName; StockAppDepot = "$AppDepotDir\$StockAppName.app" }
}

function Build-LightInjectedAppJson {
    param(
        $FullAppObj,
        [string]$SourceAppName,
        [string]$TargetAppName,
        [string]$OutAppJsonPath,
        [hashtable]$EcuPlacement,
        [string]$EcuCruid,
        [hashtable]$LightLayout,
        $StaticPartTemplateComp,
        $StaticPartTemplateChunk
    )
    $appObj = Deep-Clone $FullAppObj
    $srcApp = @($appObj.Data.RootChunk.appearances) | Where-Object { [string]$_.Data.name.'$value' -eq $SourceAppName } | Select-Object -First 1
    if ($null -eq $srcApp) { throw "Could not locate '$SourceAppName' appearance for '$TargetAppName'." }
    $appObj.Data.RootChunk.appearances = @($srcApp)
    $appDef = $appObj.Data.RootChunk.appearances[0].Data
    $appDef.name.'$value' = $TargetAppName

    $origComps = @($appDef.components)
    $origChunks = @($appDef.compiledData.Data.Chunks)
    if ($origComps.Count -ne $origChunks.Count) {
        throw "[$TargetAppName] Component/Chunk mismatch ($($origComps.Count) vs $($origChunks.Count))."
    }

    $nextHid = (Get-MaxHandleId -AppDef $appDef) + 100
    $keptComps = New-Object System.Collections.ArrayList
    $keptChunks = New-Object System.Collections.ArrayList
    $lightTemplateComp = $null
    $lightTemplateChunk = $null
    $vcIdx = -1

    # Shadow-proxy consolidation on heavy Type-66 trophy .apps (Rebecca / Javelina: -10 proxies, castShadows=Always)
    $stripTrophyShadows = ($TargetAppName -match 'type66_(rebecca|javelina)')
    $promotedTrophyBases = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    if ($stripTrophyShadows) {
        for ($ti = 0; $ti -lt $origComps.Count; $ti++) {
            $tcn = if ($null -ne $origComps[$ti].PSObject.Properties["name"] -and $null -ne $origComps[$ti].name) { [string]$origComps[$ti].name.'$value' } else { "" }
            if ($tcn -match '^(tire_01_(fl|fr|bl|br)_a_shadow|detachable_sensor_(l|r)_0[1-3]_shadow)$') {
                [void]$promotedTrophyBases.Add(($tcn -replace '_shadow$', ''))
            }
        }
    }

    for ($i = 0; $i -lt $origComps.Count; $i++) {
        $c = $origComps[$i]
        $ch = $origChunks[$i]
        $ctype = [string]$c.'$type'
        $cname = if ($null -ne $c.PSObject.Properties["name"] -and $null -ne $c.name) { [string]$c.name.'$value' } else { "" }
        if ($ctype -eq "entAppearanceProxyMeshComponent" -or $cname -eq "AppearanceProxyMesh") {
            continue
        }
        if ($stripTrophyShadows -and $cname -match '^(tire_01_(fl|fr|bl|br)_a_shadow|detachable_sensor_(l|r)_0[1-3]_shadow)$') {
            continue
        }
        if ($promotedTrophyBases.Contains($cname)) {
            foreach ($o in @($c, $ch)) {
                Set-JsonProp -Obj $o -Name "castShadows" -Value "Always"
                Set-JsonProp -Obj $o -Name "castLocalShadows" -Value "Always"
            }
        }
        if ($null -eq $lightTemplateComp -and $ctype -eq "vehicleLightComponent") {
            $lightTemplateComp = Deep-Clone $c
            $lightTemplateChunk = Deep-Clone $ch
        }
        $idxNew = $keptComps.Add($c)
        [void]$keptChunks.Add($ch)
        if ($ctype -eq "entVisualControllerComponent") { $vcIdx = $idxNew }
    }

    if ($null -eq $lightTemplateComp) {
        throw "[$TargetAppName] Missing vanilla vehicleLightComponent template in '$SourceAppName'."
    }

    # Budget trim (-7): Edgerunners2079_AllCars.archive already injects identical
    # cb2079_ecu_laptop + 6 lights on all 8 trophy .ent files; keep trophy .app lean.

    if ($null -ne $appDef.PSObject.Properties["proxyMesh"] -and $null -ne $appDef.proxyMesh) {
        $appDef.proxyMesh.DepotPath.'$storage' = "uint64"
        $appDef.proxyMesh.DepotPath.'$value' = "0"
    }
    if ($null -ne $appDef.PSObject.Properties["parametersBuffer"] -and $null -ne $appDef.parametersBuffer) {
        Set-JsonProp -Obj $appDef.parametersBuffer -Name "parameterBuffers" -Value @()
    }

    $cruidDict = [ordered]@{}
    $seenCruids = New-Object 'System.Collections.Generic.HashSet[string]'
    $depPaths = New-Object 'System.Collections.Generic.HashSet[string]'
    $resolvedDeps = New-Object System.Collections.ArrayList
    $vcDeps = New-Object System.Collections.ArrayList

    for ($i = 0; $i -lt $keptComps.Count; $i++) {
        $c = $keptComps[$i]
        $cid = [string]$c.id
        $cname = if ($null -ne $c.PSObject.Properties["name"] -and $null -ne $c.name) { [string]$c.name.'$value' } else { "" }
        if (-not $seenCruids.Add($cid) -and $cname -like "cb2079_*") { throw "[$TargetAppName] Duplicate custom CRUID '$cid' on '$cname' at index $i." }
        $cruidDict[$i.ToString()] = $cid

        if ($null -ne $c.PSObject.Properties["mesh"] -and $null -ne $c.mesh -and $null -ne $c.mesh.DepotPath) {
            $dp = [string]$c.mesh.DepotPath.'$value'
            if (-not [string]::IsNullOrWhiteSpace($dp) -and $dp -ne "0") {
                if ($depPaths.Add($dp)) {
                    [void]$resolvedDeps.Add([ordered]@{
                        DepotPath = [ordered]@{ '$type' = "ResourcePath"; '$storage' = "string"; '$value' = $dp }
                        Flags = "Soft"
                    })
                }
                $mApp = if ($null -ne $c.PSObject.Properties["meshAppearance"] -and $null -ne $c.meshAppearance) { [string]$c.meshAppearance.'$value' } else { "default" }
                [void]$vcDeps.Add([ordered]@{
                    '$type' = "entVisualControllerDependency"
                    appearanceName = [ordered]@{ '$type' = "CName"; '$storage' = "string"; '$value' = $mApp }
                    componentName = [ordered]@{ '$type' = "CName"; '$storage' = "string"; '$value' = [string]$c.name.'$value' }
                    mesh = [ordered]@{
                        DepotPath = [ordered]@{ '$type' = "ResourcePath"; '$storage' = "string"; '$value' = $dp }
                        Flags = "Default"
                    }
                })
            }
        }
    }

    if ($vcIdx -ge 0) {
        foreach ($vco in @($keptComps[$vcIdx], $keptChunks[$vcIdx])) {
            Set-JsonProp -Obj $vco -Name "appearanceDependency" -Value @($vcDeps)
        }
    }
    $appDef.components = @($keptComps)
    $appDef.compiledData.Data.Chunks = @($keptChunks)
    $appDef.compiledData.Data.CruidDict = $cruidDict
    Set-JsonProp -Obj $appDef -Name "resolvedDependencies" -Value @($resolvedDeps)

    $jsonOut = $appObj | ConvertTo-Json -Depth 100
    [System.IO.File]::WriteAllText($OutAppJsonPath, $jsonOut, (New-Object System.Text.UTF8Encoding($false)))
}

function Patch-TrophyEntJson {
    param(
        [string]$SrcEntJsonPath,
        [hashtable]$RedirectMap,
        [string]$AppDepotDir,
        [string]$OutEntJsonPath
    )
    $entObj = Get-Content -LiteralPath $SrcEntJsonPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $origApps = @($entObj.Data.RootChunk.appearances)
    $matched = 0
    foreach ($ea in $origApps) {
        $an = [string]$ea.name.'$value'
        if ($RedirectMap.ContainsKey($an)) {
            $targetName = [string]$RedirectMap[$an]
            $ea.appearanceName.'$value' = $targetName
            $ea.appearanceResource.DepotPath.'$value' = "$AppDepotDir\$targetName.app"
            $ea.appearanceResource.DepotPath.'$storage' = "string"
            $matched++
        }
    }
    if ($matched -ne $RedirectMap.Count) {
        throw "Patch-TrophyEntJson matched $matched/$($RedirectMap.Count) appearances in '$SrcEntJsonPath'."
    }
    [System.IO.File]::WriteAllText($OutEntJsonPath, ($entObj | ConvertTo-Json -Depth 100), (New-Object System.Text.UTF8Encoding($false)))
    return @{ Vanilla = $origApps.Count; Total = $origApps.Count; IsTrophy = $true; RedirectMap = $RedirectMap; AppDepotDir = $AppDepotDir }
}

try {
    Write-Host "=== Building Unified archive/pc/mod/Edgerunners2079_CarMods.archive (All 4 Beaters + Wheels + ECU Laptop) ==="
    if (Test-Path -LiteralPath $BuildWork) { Remove-Item -LiteralPath $BuildWork -Recurse -Force }
    $TplDir      = Join-Path $BuildWork "templates"
    $ImportDir   = Join-Path $BuildWork "import"
    $JsonDir     = Join-Path $BuildWork "json"
    $StageRoot   = Join-Path $BuildWork "Edgerunners2079_CarMods"
    $StageProps  = Join-Path $StageRoot "base\vehicles\cb2079\props"
    $StageAero   = Join-Path $StageRoot "base\vehicles\cb2079\aero"
    $StageTex    = Join-Path $StageRoot "base\vehicles\cb2079\textures"
    $StageDecals = Join-Path $StageRoot "base\vehicles\cb2079\decals"
    $StageWheels = Join-Path $StageRoot "base\vehicles\cb2079\wheels"
    $StageMaiMai = Join-Path $StageRoot "base\vehicles\cb2079\maimai"
    $StageGalena = Join-Path $StageRoot "base\vehicles\cb2079\galena"
    $StageHella  = Join-Path $StageRoot "base\vehicles\cb2079\hella"
    $StageHozuki = Join-Path $StageRoot "base\vehicles\cb2079\hozuki"
    $StagePolice = Join-Path $StageRoot "base\vehicles\cb2079\police"
    $StageTrophies = Join-Path $StageRoot "base\vehicles\cb2079\trophies"
    $StageEntBase = Join-Path $StageRoot "base\vehicles\standard"
    $StageEntEp1  = Join-Path $StageRoot "ep1\vehicles\standard"
    $StageEntSportBase = Join-Path $StageRoot "base\vehicles\sport"
    $StageEntSportEp1  = Join-Path $StageRoot "ep1\vehicles\sport"
    $RtExtract   = Join-Path $BuildWork "rt_extract"
    $RtJson      = Join-Path $BuildWork "rt_json"

    New-Item -ItemType Directory -Path $TplDir, $ImportDir, $JsonDir, $StageProps, $StageAero, $StageTex, $StageDecals, $StageWheels, $StageMaiMai, $StageGalena, $StageHella, $StageHozuki, $StagePolice, $StageTrophies, $StageEntBase, $StageEntEp1, $StageEntSportBase, $StageEntSportEp1, $RtExtract, $RtJson -Force | Out-Null

    Write-Host "[1/6] Extracting read-only vanilla templates for MaiMai, Galena, Hella (+Police), Hozuki, Quartz & Slots 5..16..."
    $rxBase = '(makigai_maimai__basic\.app|v_standard2_makigai_maimai_01_basic_01\.ent|v_standard2_makigai_maimai__ext01_(body_01|spoiler_gt_01)\.mesh|thorton_galena__basic\.app|v_standard2_thorton_galena_01__basic_01\.ent|v_standard2_thorton_galena__ext01_body_01\.mesh|archer_hella__basic\.app|v_standard2_archer_hella__(basic|police)_01\.ent|v_standard2_archer_hella__ext01_body_01\.mesh|v_standard2_archer_quartz__ext01_wheel_fl_02\.mesh|v_sport2_quadra_type66__basic_01\.ent|v_sport2_mizutani_shion__basic_01\.ent|v_sport2_villefort_alvarado__basic_01\.ent|v_sport2_quadra_type66_nomad__basic_01\.ent|v_sport1_yaiba_semimaru__basic_01\.ent|v_sport1_rayfield_caliburn__basic_01\.ent|v_sport1_herrera_outlaw_basic_01\.ent)$'
    Invoke-Wkit -Arguments @("unbundle", $BaseAppArchive, "-o", $TplDir, "-r", $rxBase) | Out-Null
    $rxEngTex = 'engine\\textures\\(small_white|small_flat_normal)\.xbm$'
    Invoke-Wkit -Arguments @("unbundle", $BaseEngineArchive, "-o", $TplDir, "-r", $rxEngTex) | Out-Null
    $rxEp1 = '(mizutani_hozuki__basic\.app|v_standard2_mizutani_hozuki__basic_01\.ent|v_standard2_mizutani_hozuki__ext01_hood_player_01\.mesh|v_sport1_quadra_sport_r7_01\.ent)$'
    Invoke-Wkit -Arguments @("unbundle", $Ep1DataArchive, "-o", $TplDir, "-r", $rxEp1) | Out-Null

    $TplXbmColor  = Join-Path $TplDir "engine\textures\small_white.xbm"
    $TplXbmNormal = Join-Path $TplDir "engine\textures\small_flat_normal.xbm"
    foreach ($reqTex in @($TplXbmColor, $TplXbmNormal)) {
        if (-not (Test-Path -LiteralPath $reqTex)) { throw "Missing extracted engine texture template '$reqTex'." }
    }

    $TplEntMaiMai  = Join-Path $TplDir "base\vehicles\standard\v_standard2_makigai_maimai_01_basic_01.ent"
    $TplAppMaiMai  = Join-Path $TplDir "base\vehicles\appearances\standard\makigai_maimai__basic.app"
    $TplBodyMaiMai = Join-Path $TplDir "base\vehicles\standard\v_standard2_makigai_maimai\entities\meshes\v_standard2_makigai_maimai__ext01_body_01.mesh"
    $TplStaticPart = Join-Path $TplDir "base\vehicles\standard\v_standard2_makigai_maimai\entities\meshes\v_standard2_makigai_maimai__ext01_spoiler_gt_01.mesh"
    $TplWheel      = Join-Path $TplDir "base\vehicles\standard\v_standard2_archer_quartz\entities\meshes\v_standard2_archer_quartz__ext01_wheel_fl_02.mesh"

    $TplEntGalena  = Join-Path $TplDir "base\vehicles\standard\v_standard2_thorton_galena_01__basic_01.ent"
    $TplAppGalena  = Join-Path $TplDir "base\vehicles\appearances\standard\thorton_galena__basic.app"
    $TplBodyGalena = Join-Path $TplDir "base\vehicles\standard\v_standard2_thorton_galena\entities\meshes\v_standard2_thorton_galena__ext01_body_01.mesh"

    $TplEntHella   = Join-Path $TplDir "base\vehicles\standard\v_standard2_archer_hella__basic_01.ent"
    $TplEntPolice  = Join-Path $TplDir "base\vehicles\standard\v_standard2_archer_hella__police_01.ent"
    $TplAppHella   = Join-Path $TplDir "base\vehicles\appearances\standard\archer_hella__basic.app"
    $TplBodyHella  = Join-Path $TplDir "base\vehicles\standard\v_standard2_archer_hella\entities\meshes\v_standard2_archer_hella__ext01_body_01.mesh"

    $TplEntHozuki  = Join-Path $TplDir "ep1\vehicles\standard\v_standard2_mizutani_hozuki__basic_01.ent"
    $TplAppHozuki  = Join-Path $TplDir "ep1\vehicles\appearances\standard\mizutani_hozuki__basic.app"
    $TplHoodHozuki = Join-Path $TplDir "ep1\vehicles\standard\v_standard2_mizutani_hozuki\entities\meshes\v_standard2_mizutani_hozuki__ext01_hood_player_01.mesh"

    foreach ($req in @($TplEntMaiMai,$TplAppMaiMai,$TplBodyMaiMai,$TplStaticPart,$TplWheel,$TplEntGalena,$TplAppGalena,$TplBodyGalena,$TplEntHella,$TplEntPolice,$TplAppHella,$TplBodyHella,$TplEntHozuki,$TplAppHozuki,$TplHoodHozuki)) {
        if (-not (Test-Path -LiteralPath $req)) { throw "Missing extracted template '$req'." }
    }

    Write-Host "[2/6] Importing 22 Blender custom GLBs (ECU laptop + 4 rims + 4 spinner pieces + 13 beater parts) via WolvenKit.CLI import -k..."
    $glbJobs = @(
        @{ Name = "cb2079_ecu_laptop";                       Tpl = $TplStaticPart; OutDir = $StageProps  },
        @{ Name = "wheel_01_te37";                           Tpl = $TplWheel;      OutDir = $StageWheels },
        @{ Name = "wheel_02_mesh";                           Tpl = $TplWheel;      OutDir = $StageWheels },
        @{ Name = "wheel_03_tuner10";                        Tpl = $TplWheel;      OutDir = $StageWheels },
        @{ Name = "wheel_04_turbofan";                       Tpl = $TplWheel;      OutDir = $StageWheels },
        @{ Name = "wheel_05_dub_barrel";                     Tpl = $TplWheel;      OutDir = $StageWheels },
        @{ Name = "wheel_05_dub_spinner";                    Tpl = $TplWheel;      OutDir = $StageWheels },
        @{ Name = "wheel_06_cyber_barrel";                   Tpl = $TplWheel;      OutDir = $StageWheels },
        @{ Name = "wheel_06_cyber_spinner";                  Tpl = $TplWheel;      OutDir = $StageWheels },
        # Slot 1: MaiMai
        @{ Name = "cb2079_maimai_spoiler_02_gt_wing";        Tpl = $TplStaticPart; OutDir = $StageMaiMai },
        @{ Name = "cb2079_maimai_spoiler_01_ducktail";       Tpl = $TplStaticPart; OutDir = $StageMaiMai },
        @{ Name = "cb2079_maimai_aero_02_touge_widebody";    Tpl = $TplStaticPart; OutDir = $StageMaiMai },
        # Slot 2: Galena
        @{ Name = "cb2079_galena_aero_01_rally_flares";      Tpl = $TplStaticPart; OutDir = $StageGalena },
        @{ Name = "cb2079_galena_spoiler_01_rally_box";      Tpl = $TplStaticPart; OutDir = $StageGalena },
        @{ Name = "cb2079_galena_spoiler_02_gt_wing";        Tpl = $TplStaticPart; OutDir = $StageGalena },
        # Slot 3: Hella
        @{ Name = "cb2079_hella_aero_01_interceptor";        Tpl = $TplStaticPart; OutDir = $StageHella  },
        @{ Name = "cb2079_hella_aero_03_widebody_muscle";    Tpl = $TplStaticPart; OutDir = $StageHella  },
        @{ Name = "cb2079_hella_spoiler_01_louvers_lip";     Tpl = $TplStaticPart; OutDir = $StageHella  },
        @{ Name = "cb2079_hella_spoiler_02_gt_wing";         Tpl = $TplStaticPart; OutDir = $StageHella  },
        # Slot 4: Hozuki
        @{ Name = "cb2079_hozuki_aero_02_rocket_widebody";   Tpl = $TplStaticPart; OutDir = $StageHozuki },
        @{ Name = "cb2079_hozuki_spoiler_01_ducktail";       Tpl = $TplStaticPart; OutDir = $StageHozuki },
        @{ Name = "cb2079_hozuki_spoiler_03_chassis_gt";     Tpl = $TplStaticPart; OutDir = $StageHozuki }
    )
    $decalGlbJobs = @(
        @{ Name = "cb2079_decal_01_stripes";      Tpl = $TplStaticPart; OutDir = $StageDecals },
        @{ Name = "cb2079_decal_02_number79";     Tpl = $TplStaticPart; OutDir = $StageDecals },
        @{ Name = "cb2079_decal_03_cyber_emblem"; Tpl = $TplStaticPart; OutDir = $StageDecals },
        @{ Name = "cb2079_decal_04_drift_slash";  Tpl = $TplStaticPart; OutDir = $StageDecals }
    )
    $tireSidewallGlbJobs = @(
        @{ Name = "wheel_07_steelie";         Tpl = $TplWheel; OutDir = $StageWheels },
        @{ Name = "tire_01_ultrathin";        Tpl = $TplWheel; OutDir = $StageWheels },
        @{ Name = "tire_02_thick";            Tpl = $TplWheel; OutDir = $StageWheels },
        @{ Name = "tire_03_knobby";           Tpl = $TplWheel; OutDir = $StageWheels },
        @{ Name = "tire_01_ultrathin_shadow"; Tpl = $TplWheel; OutDir = $StageWheels },
        @{ Name = "tire_02_thick_shadow";     Tpl = $TplWheel; OutDir = $StageWheels },
        @{ Name = "tire_03_knobby_shadow";    Tpl = $TplWheel; OutDir = $StageWheels }
    )
    $spikeGlbJobs = @(
        @{ Name = "cb2079_spike_strip";       Tpl = $TplStaticPart; OutDir = $StageProps }
    )
    $aeroGlbJobs = @(
        @{ Name = "cb2079_splitter_1";        Tpl = $TplStaticPart; OutDir = $StageAero; Slots = 2 },
        @{ Name = "cb2079_splitter_2";        Tpl = $TplStaticPart; OutDir = $StageAero; Slots = 2 },
        @{ Name = "cb2079_splitter_3";        Tpl = $TplStaticPart; OutDir = $StageAero; Slots = 2 },
        @{ Name = "cb2079_splitter_4";        Tpl = $TplStaticPart; OutDir = $StageAero; Slots = 2 },
        @{ Name = "cb2079_spoiler_1";         Tpl = $TplStaticPart; OutDir = $StageAero; Slots = 2 },
        @{ Name = "cb2079_spoiler_2";         Tpl = $TplStaticPart; OutDir = $StageAero; Slots = 2 },
        @{ Name = "cb2079_spoiler_3";         Tpl = $TplStaticPart; OutDir = $StageAero; Slots = 2 },
        @{ Name = "cb2079_spoiler_4";         Tpl = $TplStaticPart; OutDir = $StageAero; Slots = 2 },
        @{ Name = "cb2079_spoiler_5";         Tpl = $TplStaticPart; OutDir = $StageAero; Slots = 2 },
        @{ Name = "cb2079_spoiler_6";         Tpl = $TplStaticPart; OutDir = $StageAero; Slots = 3 },
        @{ Name = "cb2079_spoiler_7";         Tpl = $TplStaticPart; OutDir = $StageAero; Slots = 2 }
    )
    $aeroStylingGlbJobs = @(
        @{ Name = "cb2079_stack_sleeve";      Tpl = $TplStaticPart; OutDir = $StageAero; Style = "stack" },
        @{ Name = "cb2079_stack_wing_1";      Tpl = $TplStaticPart; OutDir = $StageAero; Style = "stack" },
        @{ Name = "cb2079_stack_wing_2";      Tpl = $TplStaticPart; OutDir = $StageAero; Style = "stack" },
        @{ Name = "cb2079_stack_wing_3";      Tpl = $TplStaticPart; OutDir = $StageAero; Style = "stack" },
        @{ Name = "cb2079_stack_wing_4";      Tpl = $TplStaticPart; OutDir = $StageAero; Style = "stack" },
        @{ Name = "cb2079_weld_front";        Tpl = $TplStaticPart; OutDir = $StageAero; Style = "weld" },
        @{ Name = "cb2079_weld_rear_lip";     Tpl = $TplStaticPart; OutDir = $StageAero; Style = "weld" },
        @{ Name = "cb2079_weld_rear_wing";    Tpl = $TplStaticPart; OutDir = $StageAero; Style = "weld" },
        @{ Name = "cb2079_weld_rear_clk";     Tpl = $TplStaticPart; OutDir = $StageAero; Style = "weld" },
        @{ Name = "cb2079_xmas_front_a";      Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_a" },
        @{ Name = "cb2079_xmas_front_b";      Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_b" },
        @{ Name = "cb2079_xmas_lip_a";        Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_a" },
        @{ Name = "cb2079_xmas_lip_b";        Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_b" },
        @{ Name = "cb2079_xmas_wing_a";       Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_a" },
        @{ Name = "cb2079_xmas_wing_b";       Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_b" },
        @{ Name = "cb2079_xmas_tail_1";       Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_tail" },
        @{ Name = "cb2079_xmas_tail_2";       Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_tail" },
        @{ Name = "cb2079_xmas_tail_3";       Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_tail" },
        @{ Name = "cb2079_xmas_cord_panam";   Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_cord" },
        @{ Name = "cb2079_xmas_cord_judy";    Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_cord" },
        @{ Name = "cb2079_xmas_cord_hella";   Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_cord" },
        @{ Name = "cb2079_xmas_cord_maimai";  Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_cord" },
        @{ Name = "cb2079_xmas_cord_galena";  Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_cord" },
        @{ Name = "cb2079_xmas_cord_hozuki";  Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_cord" },
        @{ Name = "cb2079_xmas_cord_javelina"; Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_cord" },
        @{ Name = "cb2079_xmas_cord_rowley";  Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_cord" },
        @{ Name = "cb2079_xmas_cord_generic"; Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_cord" },
        @{ Name = "cb2079_xmas_hero_wrap_panam";    Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_hero_wrap" },
        @{ Name = "cb2079_xmas_hero_wrap_judy";     Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_hero_wrap" },
        @{ Name = "cb2079_xmas_hero_wrap_hella";    Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_hero_wrap" },
        @{ Name = "cb2079_xmas_hero_wrap_maimai";   Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_hero_wrap" },
        @{ Name = "cb2079_xmas_hero_wrap_galena";   Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_hero_wrap" },
        @{ Name = "cb2079_xmas_hero_wrap_hozuki";   Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_hero_wrap" },
        @{ Name = "cb2079_xmas_hero_wrap_javelina"; Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_hero_wrap" },
        @{ Name = "cb2079_xmas_hero_wrap_rowley";   Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_hero_wrap" },
        @{ Name = "cb2079_splitter_5";        Tpl = $TplStaticPart; OutDir = $StageAero; Style = "rail" },
        @{ Name = "cb2079_splitter_6";        Tpl = $TplStaticPart; OutDir = $StageAero; Style = "plow_carbon" },
        @{ Name = "cb2079_splitter_7";        Tpl = $TplStaticPart; OutDir = $StageAero; Style = "rail" },
        @{ Name = "cb2079_spoiler_8";         Tpl = $TplStaticPart; OutDir = $StageAero; Style = "rail" },
        @{ Name = "cb2079_spoiler_9";         Tpl = $TplStaticPart; OutDir = $StageAero; Style = "rail" },
        @{ Name = "cb2079_stack_wing_5";      Tpl = $TplStaticPart; OutDir = $StageAero; Style = "rail" },
        @{ Name = "cb2079_weld_plow";         Tpl = $TplStaticPart; OutDir = $StageAero; Style = "weld" },
        @{ Name = "cb2079_xmas_plow_a";       Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_a" },
        @{ Name = "cb2079_xmas_plow_b";       Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_b" }
    )
    $usePackedMeshes = [bool]$ReusePackedMeshes
    if (-not $usePackedMeshes) {
        $missingGlb = $false
        if (-not (Test-Path -LiteralPath $GlbDir)) {
            $missingGlb = $true
        } else {
            foreach ($j in $glbJobs) {
                if (-not (Test-Path -LiteralPath (Join-Path $GlbDir ($j.Name + ".glb")))) {
                    $missingGlb = $true
                    break
                }
            }
        }
        if ($missingGlb -and (Test-Path -LiteralPath $OutArchivePath)) {
            Write-Host "  (GLB dir absent/incomplete -> reusing 22 verified .mesh files from existing Edgerunners2079_CarMods.archive)"
            $usePackedMeshes = $true
        }
    }

    $importDecalsFromGlb = $true
    if (-not (Test-Path -LiteralPath $GlbDir)) {
        $importDecalsFromGlb = $false
    } else {
        foreach ($dj in $decalGlbJobs) {
            if (-not (Test-Path -LiteralPath (Join-Path $GlbDir ($dj.Name + ".glb")))) {
                $importDecalsFromGlb = $false
                break
            }
        }
    }

    $importTireSidewallsFromGlb = $true
    if (-not (Test-Path -LiteralPath $GlbDir)) {
        $importTireSidewallsFromGlb = $false
    } else {
        foreach ($tj in $tireSidewallGlbJobs) {
            if (-not (Test-Path -LiteralPath (Join-Path $GlbDir ($tj.Name + ".glb")))) {
                $importTireSidewallsFromGlb = $false
                break
            }
        }
    }

    $importSpikeFromGlb = $true
    if (-not (Test-Path -LiteralPath $GlbDir)) {
        $importSpikeFromGlb = $false
    } else {
        foreach ($sj in $spikeGlbJobs) {
            if (-not (Test-Path -LiteralPath (Join-Path $GlbDir ($sj.Name + ".glb")))) {
                $importSpikeFromGlb = $false
                break
            }
        }
    }

    $ReuseExtract = Join-Path $BuildWork "reuse_meshes"
    $didUnbundleReuse = $false
    if ($usePackedMeshes) {
        if (-not (Test-Path -LiteralPath $OutArchivePath)) {
            throw "-ReusePackedMeshes requested but '$OutArchivePath' does not exist."
        }
        New-Item -ItemType Directory -Path $ReuseExtract -Force | Out-Null
        Invoke-Wkit -Arguments @("unbundle", $OutArchivePath, "-o", $ReuseExtract, "-r", '\.mesh$') | Out-Null
        $didUnbundleReuse = $true
        foreach ($j in $glbJobs) {
            $rel = $j.OutDir.Substring($StageRoot.Length + 1) + "\" + $j.Name + ".mesh"
            $srcMesh = Join-Path $ReuseExtract $rel
            if (-not (Test-Path -LiteralPath $srcMesh)) {
                throw "ReusePackedMeshes failed: missing '$rel' in '$OutArchivePath'."
            }
            Copy-Item -LiteralPath $srcMesh -Destination (Join-Path $j.OutDir ($j.Name + ".mesh")) -Force
        }
        Write-Host "[2/6] Reused all 22 verified car .mesh files from existing archive."
    } else {
        Write-Host "[2/6] Importing 22 Blender custom GLBs (ECU laptop + 4 rims + 4 spinner pieces + 13 beater parts) via WolvenKit.CLI import -k..."
        foreach ($j in $glbJobs) {
            $srcGlb = Join-Path $GlbDir ($j.Name + ".glb")
            if (-not (Test-Path -LiteralPath $srcGlb)) { throw "Missing exported GLB '$srcGlb'." }
            $sub = Join-Path $ImportDir $j.Name
            New-Item -ItemType Directory -Path $sub -Force | Out-Null
            Copy-Item -LiteralPath $j.Tpl -Destination (Join-Path $sub ($j.Name + ".mesh")) -Force
            Copy-Item -LiteralPath $srcGlb -Destination (Join-Path $sub ($j.Name + ".glb")) -Force
            Invoke-Wkit -Arguments @("import", (Join-Path $sub ($j.Name + ".glb")), "-o", $sub, "-k") | Out-Null
            Invoke-Wkit -Arguments @("convert", "serialize", (Join-Path $sub ($j.Name + ".mesh")), "-o", $JsonDir) | Out-Null
        }
    }

    if ($importDecalsFromGlb) {
        Write-Host "[2b/6] Importing 4 Blender custom decal GLBs via WolvenKit.CLI import -k..."
        foreach ($dj in $decalGlbJobs) {
            $srcGlb = Join-Path $GlbDir ($dj.Name + ".glb")
            $sub = Join-Path $ImportDir $dj.Name
            New-Item -ItemType Directory -Path $sub -Force | Out-Null
            Copy-Item -LiteralPath $dj.Tpl -Destination (Join-Path $sub ($dj.Name + ".mesh")) -Force
            Copy-Item -LiteralPath $srcGlb -Destination (Join-Path $sub ($dj.Name + ".glb")) -Force
            Invoke-Wkit -Arguments @("import", (Join-Path $sub ($dj.Name + ".glb")), "-o", $sub, "-k") | Out-Null
            Invoke-Wkit -Arguments @("convert", "serialize", (Join-Path $sub ($dj.Name + ".mesh")), "-o", $JsonDir) | Out-Null
        }
    } else {
        if (-not $didUnbundleReuse) {
            if (-not (Test-Path -LiteralPath $OutArchivePath)) {
                throw "Missing decal GLBs in '$GlbDir' and no existing archive '$OutArchivePath' to reuse from. Run build_decals_pack.py first."
            }
            New-Item -ItemType Directory -Path $ReuseExtract -Force | Out-Null
            Invoke-Wkit -Arguments @("unbundle", $OutArchivePath, "-o", $ReuseExtract, "-r", '\.mesh$') | Out-Null
        }
        foreach ($dj in $decalGlbJobs) {
            $rel = $dj.OutDir.Substring($StageRoot.Length + 1) + "\" + $dj.Name + ".mesh"
            $srcMesh = Join-Path $ReuseExtract $rel
            if (-not (Test-Path -LiteralPath $srcMesh)) {
                throw "Missing decal GLB '$($dj.Name).glb' in '$GlbDir' and missing '$rel' in '$OutArchivePath'. Run build_decals_pack.py first."
            }
            Copy-Item -LiteralPath $srcMesh -Destination (Join-Path $dj.OutDir ($dj.Name + ".mesh")) -Force
        }
        Write-Host "[2b/6] Reused all 4 verified decal .mesh files from existing archive."
    }

    if ($importTireSidewallsFromGlb) {
        Write-Host "[2c/6] Importing 7 Blender steelie + tire sidewall & shadow GLBs via WolvenKit.CLI import -k..."
        foreach ($tj in $tireSidewallGlbJobs) {
            $srcGlb = Join-Path $GlbDir ($tj.Name + ".glb")
            $sub = Join-Path $ImportDir $tj.Name
            New-Item -ItemType Directory -Path $sub -Force | Out-Null
            Copy-Item -LiteralPath $tj.Tpl -Destination (Join-Path $sub ($tj.Name + ".mesh")) -Force
            Copy-Item -LiteralPath $srcGlb -Destination (Join-Path $sub ($tj.Name + ".glb")) -Force
            Invoke-Wkit -Arguments @("import", (Join-Path $sub ($tj.Name + ".glb")), "-o", $sub, "-k") | Out-Null
            Invoke-Wkit -Arguments @("convert", "serialize", (Join-Path $sub ($tj.Name + ".mesh")), "-o", $JsonDir) | Out-Null
        }
    } else {
        if (-not $didUnbundleReuse) {
            if (-not (Test-Path -LiteralPath $OutArchivePath)) {
                throw "Missing tire sidewall GLBs in '$GlbDir' and no existing archive '$OutArchivePath' to reuse from. Run build_tire_sidewalls_pack.py first."
            }
            New-Item -ItemType Directory -Path $ReuseExtract -Force | Out-Null
            Invoke-Wkit -Arguments @("unbundle", $OutArchivePath, "-o", $ReuseExtract, "-r", '\.mesh$') | Out-Null
            $didUnbundleReuse = $true
        }
        foreach ($tj in $tireSidewallGlbJobs) {
            $rel = $tj.OutDir.Substring($StageRoot.Length + 1) + "\" + $tj.Name + ".mesh"
            $srcMesh = Join-Path $ReuseExtract $rel
            if (-not (Test-Path -LiteralPath $srcMesh)) {
                throw "Missing tire sidewall GLB '$($tj.Name).glb' in '$GlbDir' and missing '$rel' in '$OutArchivePath'. Run build_tire_sidewalls_pack.py first."
            }
            Copy-Item -LiteralPath $srcMesh -Destination (Join-Path $tj.OutDir ($tj.Name + ".mesh")) -Force
        }
        Write-Host "[2c/6] Reused all 6 verified tire sidewall .mesh files from existing archive."
    }

    if ($importSpikeFromGlb) {
        Write-Host "[2d/6] Importing Blender NCPD spike strip + holo-barrier GLB via WolvenKit.CLI import -k..."
        foreach ($sj in $spikeGlbJobs) {
            $srcGlb = Join-Path $GlbDir ($sj.Name + ".glb")
            $sub = Join-Path $ImportDir $sj.Name
            New-Item -ItemType Directory -Path $sub -Force | Out-Null
            Copy-Item -LiteralPath $sj.Tpl -Destination (Join-Path $sub ($sj.Name + ".mesh")) -Force
            Copy-Item -LiteralPath $srcGlb -Destination (Join-Path $sub ($sj.Name + ".glb")) -Force
            Invoke-Wkit -Arguments @("import", (Join-Path $sub ($sj.Name + ".glb")), "-o", $sub, "-k") | Out-Null
            Invoke-Wkit -Arguments @("convert", "serialize", (Join-Path $sub ($sj.Name + ".mesh")), "-o", $JsonDir) | Out-Null
        }
    } else {
        if (-not $didUnbundleReuse) {
            if (-not (Test-Path -LiteralPath $OutArchivePath)) {
                throw "Missing cb2079_spike_strip.glb in '$GlbDir' and no existing archive '$OutArchivePath' to reuse from. Run build_spike_strip.py first."
            }
            New-Item -ItemType Directory -Path $ReuseExtract -Force | Out-Null
            Invoke-Wkit -Arguments @("unbundle", $OutArchivePath, "-o", $ReuseExtract, "-r", '\.mesh$') | Out-Null
            $didUnbundleReuse = $true
        }
        foreach ($sj in $spikeGlbJobs) {
            $rel = $sj.OutDir.Substring($StageRoot.Length + 1) + "\" + $sj.Name + ".mesh"
            $srcMesh = Join-Path $ReuseExtract $rel
            if (-not (Test-Path -LiteralPath $srcMesh)) {
                throw "Missing spike strip GLB '$($sj.Name).glb' in '$GlbDir' and missing '$rel' in '$OutArchivePath'. Run build_spike_strip.py first."
            }
            Copy-Item -LiteralPath $srcMesh -Destination (Join-Path $sj.OutDir ($sj.Name + ".mesh")) -Force
        }
        Write-Host "[2d/6] Reused verified cb2079_spike_strip.mesh from existing archive."
    }

    $importAeroFromGlb = (-not $usePackedMeshes)
    if ($importAeroFromGlb) {
        if (-not (Test-Path -LiteralPath $GlbDir)) {
            $importAeroFromGlb = $false
        } else {
            foreach ($aj in $aeroGlbJobs) {
                if (-not (Test-Path -LiteralPath (Join-Path $GlbDir ($aj.Name + ".glb")))) {
                    $importAeroFromGlb = $false
                    break
                }
            }
        }
    }
    if ($importAeroFromGlb) {
        Write-Host "[2e/6] Importing 11 Universal Zero-Flare Aero Pack GLBs via WolvenKit.CLI import -k..."
        foreach ($aj in $aeroGlbJobs) {
            $srcGlb = Join-Path $GlbDir ($aj.Name + ".glb")
            $sub = Join-Path $ImportDir $aj.Name
            New-Item -ItemType Directory -Path $sub -Force | Out-Null
            Copy-Item -LiteralPath $aj.Tpl -Destination (Join-Path $sub ($aj.Name + ".mesh")) -Force
            Copy-Item -LiteralPath $srcGlb -Destination (Join-Path $sub ($aj.Name + ".glb")) -Force
            Invoke-Wkit -Arguments @("import", (Join-Path $sub ($aj.Name + ".glb")), "-o", $sub, "-k") | Out-Null
            Invoke-Wkit -Arguments @("convert", "serialize", (Join-Path $sub ($aj.Name + ".mesh")), "-o", $JsonDir) | Out-Null
        }
    } else {
        if (-not $didUnbundleReuse) {
            if (-not (Test-Path -LiteralPath $OutArchivePath)) {
                throw "Missing aero GLBs in '$GlbDir' and no existing archive '$OutArchivePath' to reuse from. Run build_aero_pack.py first."
            }
            New-Item -ItemType Directory -Path $ReuseExtract -Force | Out-Null
            Invoke-Wkit -Arguments @("unbundle", $OutArchivePath, "-o", $ReuseExtract, "-r", '\.mesh$') | Out-Null
            $didUnbundleReuse = $true
        }
        foreach ($aj in $aeroGlbJobs) {
            $rel = $aj.OutDir.Substring($StageRoot.Length + 1) + "\" + $aj.Name + ".mesh"
            $srcMesh = Join-Path $ReuseExtract $rel
            if (-not (Test-Path -LiteralPath $srcMesh)) {
                throw "Missing aero GLB '$($aj.Name).glb' in '$GlbDir' and missing '$rel' in '$OutArchivePath'. Run build_aero_pack.py first."
            }
            Copy-Item -LiteralPath $srcMesh -Destination (Join-Path $aj.OutDir ($aj.Name + ".mesh")) -Force
        }
        Write-Host "[2e/6] Reused all 11 verified aero pack .mesh files from existing archive."
    }

    $importAeroStylingFromGlb = $true
    if (-not (Test-Path -LiteralPath $GlbDir)) {
        $importAeroStylingFromGlb = $false
    } else {
        foreach ($asj in $aeroStylingGlbJobs) {
            if (-not (Test-Path -LiteralPath (Join-Path $GlbDir ($asj.Name + ".glb")))) {
                $importAeroStylingFromGlb = $false
                break
            }
        }
    }
    if ($importAeroStylingFromGlb) {
        Write-Host "[2f/6] Importing 27 Aero Styling + Double Wing + Hero Shrinkwrap Cord GLBs via WolvenKit.CLI import -k..."
        foreach ($asj in $aeroStylingGlbJobs) {
            $srcGlb = Join-Path $GlbDir ($asj.Name + ".glb")
            $sub = Join-Path $ImportDir $asj.Name
            New-Item -ItemType Directory -Path $sub -Force | Out-Null
            Copy-Item -LiteralPath $asj.Tpl -Destination (Join-Path $sub ($asj.Name + ".mesh")) -Force
            Copy-Item -LiteralPath $srcGlb -Destination (Join-Path $sub ($asj.Name + ".glb")) -Force
            Invoke-Wkit -Arguments @("import", (Join-Path $sub ($asj.Name + ".glb")), "-o", $sub, "-k") | Out-Null
            Invoke-Wkit -Arguments @("convert", "serialize", (Join-Path $sub ($asj.Name + ".mesh")), "-o", $JsonDir) | Out-Null
        }
    } else {
        if (-not $didUnbundleReuse) {
            if (-not (Test-Path -LiteralPath $OutArchivePath)) {
                throw "Missing aero styling GLBs in '$GlbDir' and no existing archive '$OutArchivePath' to reuse from. Run build_aero_styling_pack.py and build_hero_shrinkwrap_cords.py first."
            }
            New-Item -ItemType Directory -Path $ReuseExtract -Force | Out-Null
            Invoke-Wkit -Arguments @("unbundle", $OutArchivePath, "-o", $ReuseExtract, "-r", '\.mesh$') | Out-Null
            $didUnbundleReuse = $true
        }
        foreach ($asj in $aeroStylingGlbJobs) {
            $rel = $asj.OutDir.Substring($StageRoot.Length + 1) + "\" + $asj.Name + ".mesh"
            $srcMesh = Join-Path $ReuseExtract $rel
            if (-not (Test-Path -LiteralPath $srcMesh)) {
                throw "Missing aero styling GLB '$($asj.Name).glb' in '$GlbDir' and missing '$rel' in '$OutArchivePath'. Run build_aero_styling_pack.py and build_hero_shrinkwrap_cords.py first."
            }
            Copy-Item -LiteralPath $srcMesh -Destination (Join-Path $asj.OutDir ($asj.Name + ".mesh")) -Force
        }
        Write-Host "[2f/6] Reused all 27 verified aero styling/cord .mesh files from existing archive."
    }

    $weldTexJobs = @(
        @{ Name = "cb2079_bad_weld_d"; Tpl = $TplXbmColor  },
        @{ Name = "cb2079_bad_weld_n"; Tpl = $TplXbmNormal },
        @{ Name = "cb2079_bad_weld_r"; Tpl = $TplXbmColor  },
        @{ Name = "cb2079_bad_weld_m"; Tpl = $TplXbmColor  }
    )
    $importWeldTexFromPng = $true
    foreach ($wtj in $weldTexJobs) {
        if (-not (Test-Path -LiteralPath (Join-Path $WeldTexDir ($wtj.Name + ".png")))) {
            $importWeldTexFromPng = $false
            break
        }
    }
    if ($importWeldTexFromPng) {
        Write-Host "[2g/6] Importing 4 PBR bad-weld texture maps (cb2079_bad_weld_{d,n,r,m}.png -> .xbm) via WolvenKit.CLI import -k..."
        foreach ($wtj in $weldTexJobs) {
            $srcPng = Join-Path $WeldTexDir ($wtj.Name + ".png")
            $subTex = Join-Path $ImportDir $wtj.Name
            New-Item -ItemType Directory -Path $subTex -Force | Out-Null
            Copy-Item -LiteralPath $wtj.Tpl -Destination (Join-Path $subTex ($wtj.Name + ".xbm")) -Force
            Copy-Item -LiteralPath $srcPng -Destination (Join-Path $subTex ($wtj.Name + ".png")) -Force
            Invoke-Wkit -Arguments @("import", (Join-Path $subTex ($wtj.Name + ".png")), "-o", $subTex, "-k") | Out-Null
            $outXbm = Join-Path $subTex ($wtj.Name + ".xbm")
            if (-not (Test-Path -LiteralPath $outXbm)) {
                throw "WolvenKit import failed to produce '$outXbm'."
            }
            Copy-Item -LiteralPath $outXbm -Destination (Join-Path $StageTex ($wtj.Name + ".xbm")) -Force
        }
    } else {
        if (-not (Test-Path -LiteralPath $OutArchivePath)) {
            throw "Missing PBR bad-weld textures in '$WeldTexDir' and no existing archive '$OutArchivePath' to reuse from. Run build_aero_styling_pack.py first."
        }
        New-Item -ItemType Directory -Path $ReuseExtract -Force | Out-Null
        Invoke-Wkit -Arguments @("unbundle", $OutArchivePath, "-o", $ReuseExtract, "-r", '\.xbm$') | Out-Null
        foreach ($wtj in $weldTexJobs) {
            $relX = "base\vehicles\cb2079\textures\$($wtj.Name).xbm"
            $srcX = Join-Path $ReuseExtract $relX
            if (-not (Test-Path -LiteralPath $srcX)) {
                throw "Missing '$relX' in '$OutArchivePath'. Run build_aero_styling_pack.py first."
            }
            Copy-Item -LiteralPath $srcX -Destination (Join-Path $StageTex ($wtj.Name + ".xbm")) -Force
        }
        Write-Host "[2g/6] Reused 4 PBR bad-weld .xbm textures from existing archive."
    }

    Write-Host "[3/6] Serializing vanilla .ent, .app, and donor CrystalCoat paint meshes for all 4 beaters + NCPD police cruiser..."
    foreach ($f in @($TplEntMaiMai,$TplAppMaiMai,$TplBodyMaiMai,$TplEntGalena,$TplAppGalena,$TplBodyGalena,$TplEntHella,$TplEntPolice,$TplAppHella,$TplBodyHella,$TplEntHozuki,$TplAppHozuki,$TplHoodHozuki)) {
        Invoke-Wkit -Arguments @("convert", "serialize", $f, "-o", $JsonDir) | Out-Null
    }

    $matCarbon  = New-MetalBaseMat -R 0.028 -G 0.030 -B 0.036 -Metallic 0.15 -Roughness 0.40
    $matBillet  = New-MetalBaseMat -R 0.160 -G 0.170 -B 0.200 -Metallic 0.88 -Roughness 0.26
    $matTi      = New-MetalBaseMat -R 0.580 -G 0.600 -B 0.640 -Metallic 0.92 -Roughness 0.22
    $matChrome  = New-MetalBaseMat -R 0.880 -G 0.900 -B 0.940 -Metallic 0.98 -Roughness 0.07
    $matLamp    = New-MetalBaseMat -R 1.000 -G 0.940 -B 0.720 -Metallic 0.02 -Roughness 0.10 -EmissiveColor @(255, 238, 165) -EmissiveEV 3.6
    $matCyan    = New-MetalBaseMat -R 0.020 -G 0.880 -B 0.980 -Metallic 0.08 -Roughness 0.16 -EmissiveColor @(10, 235, 255) -EmissiveEV 3.2
    $matMagenta = New-MetalBaseMat -R 0.980 -G 0.080 -B 0.720 -Metallic 0.08 -Roughness 0.14 -EmissiveColor @(255, 25, 195) -EmissiveEV 3.4
    $matRed     = New-MetalBaseMat -R 0.960 -G 0.040 -B 0.060 -Metallic 0.08 -Roughness 0.16 -EmissiveColor @(255, 20, 30) -EmissiveEV 3.4
    $matAmber   = New-MetalBaseMat -R 0.980 -G 0.580 -B 0.050 -Metallic 0.05 -Roughness 0.18 -EmissiveColor @(255, 160, 15) -EmissiveEV 3.0

    if (-not $usePackedMeshes) {
        $matMaiMaiPaint = Get-CrystalCoatMatFromMeshJson -MeshJsonPath (Join-Path $JsonDir "v_standard2_makigai_maimai__ext01_body_01.mesh.json") -SlotName "urban_04" -EnsureCoatLayerMin $true
        $matGalenaPaint = Get-CrystalCoatMatFromMeshJson -MeshJsonPath (Join-Path $JsonDir "v_standard2_thorton_galena__ext01_body_01.mesh.json") -SlotName "urban_01" -EnsureCoatLayerMin $true
        $matHellaPaint  = Get-CrystalCoatMatFromMeshJson -MeshJsonPath (Join-Path $JsonDir "v_standard2_archer_hella__ext01_body_01.mesh.json")   -SlotName "player_ext_01" -EnsureCoatLayerMin $true
        $matHozukiPaint = Get-CrystalCoatMatFromMeshJson -MeshJsonPath (Join-Path $JsonDir "v_standard2_mizutani_hozuki__ext01_hood_player_01.mesh.json") -SlotName "ext_player_01" -EnsureCoatLayerMin $false

        Write-Host "[4/6] Patching CR2W materials (engine\materials\metal_base.remt + preload=@()) & building 24 beater .app presets + 4 .ent files..."

    # Shared Engine-Bay ECU Laptop
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "cb2079_ecu_laptop.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "cb2079_ecu_laptop.patched.mesh.json") `
        -AppearanceName "default" -SlotNames @("ecu_chassis", "ecu_metal", "ecu_cyan_emissive", "ecu_amber_emissive") -Materials @(
            (New-MetalBaseMat -R 0.045 -G 0.050 -B 0.058 -Metallic 0.28 -Roughness 0.42),
            (New-MetalBaseMat -R 0.280 -G 0.310 -B 0.350 -Metallic 0.88 -Roughness 0.25),
            $matCyan,
            $matAmber
        )

    # 4 Reusable Wheels
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "wheel_01_te37.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "wheel_01_te37.patched.mesh.json") `
        -AppearanceName "default" -SlotNames @("te37_bronze", "te37_dark") -Materials @(
            (New-MetalBaseMat -R 0.580 -G 0.370 -B 0.140 -Metallic 0.88 -Roughness 0.26),
            (New-MetalBaseMat -R 0.055 -G 0.058 -B 0.068 -Metallic 0.72 -Roughness 0.38)
        )
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "wheel_02_mesh.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "wheel_02_mesh.patched.mesh.json") `
        -AppearanceName "default" -SlotNames @("mesh_gold", "mesh_chrome") -Materials @(
            (New-MetalBaseMat -R 0.780 -G 0.560 -B 0.120 -Metallic 0.92 -Roughness 0.22),
            (New-MetalBaseMat -R 0.860 -G 0.880 -B 0.920 -Metallic 0.98 -Roughness 0.08)
        )
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "wheel_03_tuner10.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "wheel_03_tuner10.patched.mesh.json") `
        -AppearanceName "default" -SlotNames @("tuner10_gunmetal", "tuner10_crimson") -Materials @(
            (New-MetalBaseMat -R 0.140 -G 0.160 -B 0.200 -Metallic 0.90 -Roughness 0.24),
            (New-MetalBaseMat -R 0.820 -G 0.020 -B 0.035 -Metallic 0.22 -Roughness 0.20)
        )
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "wheel_04_turbofan.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "wheel_04_turbofan.patched.mesh.json") `
        -AppearanceName "default" -SlotNames @("turbofan_carbon", "turbofan_metal", "turbofan_cyan") -Materials @(
            (New-MetalBaseMat -R 0.025 -G 0.028 -B 0.035 -Metallic 0.14 -Roughness 0.44),
            (New-MetalBaseMat -R 0.140 -G 0.160 -B 0.200 -Metallic 0.86 -Roughness 0.26),
            $matCyan
        )
    # Two-Piece Free-Spinning Spinner Sets (DUB Chrome 5-Blade + Cyber Tri-Blade Emissive)
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "wheel_05_dub_barrel.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "wheel_05_dub_barrel.patched.mesh.json") `
        -AppearanceName "default" -SlotNames @("dub_chrome", "dub_dark_drum") -Materials @(
            $matChrome,
            (New-MetalBaseMat -R 0.045 -G 0.048 -B 0.056 -Metallic 0.72 -Roughness 0.36)
        )
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "wheel_05_dub_spinner.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "wheel_05_dub_spinner.patched.mesh.json") `
        -AppearanceName "default" -SlotNames @("dub_spinner_chrome", "dub_spinner_black") -Materials @(
            $matChrome,
            (New-MetalBaseMat -R 0.020 -G 0.022 -B 0.026 -Metallic 0.25 -Roughness 0.14)
        )
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "wheel_06_cyber_barrel.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "wheel_06_cyber_barrel.patched.mesh.json") `
        -AppearanceName "default" -SlotNames @("cyber_carbon", "cyber_dark_metal", "cyber_cyan_ring") -Materials @(
            $matCarbon,
            $matBillet,
            $matCyan
        )
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "wheel_06_cyber_spinner.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "wheel_06_cyber_spinner.patched.mesh.json") `
        -AppearanceName "default" -SlotNames @("cyber_titanium", "cyber_carbon", "cyber_magenta_ring") -Materials @(
            $matTi,
            $matCarbon,
            $matMagenta
        )

    # Slot 1: MaiMai Meshes
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "cb2079_maimai_spoiler_02_gt_wing.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "cb2079_maimai_spoiler_02_gt_wing.patched.mesh.json") `
        -AppearanceName "default" -SlotNames @("gt_wing_carbon", "gt_wing_uprights") -Materials @($matCarbon, $matBillet)
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "cb2079_maimai_spoiler_01_ducktail.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "cb2079_maimai_spoiler_01_ducktail.patched.mesh.json") `
        -AppearanceName "urban_04" -SlotNames @("urban_04", "ducktail_carbon") -Materials @((Deep-Clone $matMaiMaiPaint), $matCarbon)
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "cb2079_maimai_aero_02_touge_widebody.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "cb2079_maimai_aero_02_touge_widebody.patched.mesh.json") `
        -AppearanceName "urban_04" -SlotNames @("urban_04", "widebody_carbon", "widebody_titanium") -Materials @((Deep-Clone $matMaiMaiPaint), $matCarbon, $matTi)

    # Slot 2: Galena Meshes
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "cb2079_galena_aero_01_rally_flares.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "cb2079_galena_aero_01_rally_flares.patched.mesh.json") `
        -AppearanceName "urban_01" -SlotNames @("urban_01", "galena_carbon", "galena_metal", "galena_lamp_emissive") -Materials @((Deep-Clone $matGalenaPaint), $matCarbon, $matTi, $matLamp)
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "cb2079_galena_spoiler_01_rally_box.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "cb2079_galena_spoiler_01_rally_box.patched.mesh.json") `
        -AppearanceName "urban_01" -SlotNames @("urban_01", "galena_carbon") -Materials @((Deep-Clone $matGalenaPaint), $matCarbon)
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "cb2079_galena_spoiler_02_gt_wing.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "cb2079_galena_spoiler_02_gt_wing.patched.mesh.json") `
        -AppearanceName "default" -SlotNames @("galena_carbon", "galena_metal") -Materials @($matCarbon, $matTi)

    # Slot 3: Hella Meshes
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "cb2079_hella_aero_01_interceptor.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "cb2079_hella_aero_01_interceptor.patched.mesh.json") `
        -AppearanceName "default" -SlotNames @("hella_steel", "hella_metal", "hella_strobe_cyan", "hella_strobe_red") -Materials @($matCarbon, $matTi, $matCyan, $matRed)
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "cb2079_hella_aero_03_widebody_muscle.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "cb2079_hella_aero_03_widebody_muscle.patched.mesh.json") `
        -AppearanceName "player_ext_01" -SlotNames @("player_ext_01", "hella_carbon", "hella_metal") -Materials @((Deep-Clone $matHellaPaint), $matCarbon, $matTi)
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "cb2079_hella_spoiler_01_louvers_lip.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "cb2079_hella_spoiler_01_louvers_lip.patched.mesh.json") `
        -AppearanceName "player_ext_01" -SlotNames @("player_ext_01", "hella_carbon") -Materials @((Deep-Clone $matHellaPaint), $matCarbon)
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "cb2079_hella_spoiler_02_gt_wing.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "cb2079_hella_spoiler_02_gt_wing.patched.mesh.json") `
        -AppearanceName "default" -SlotNames @("hella_carbon", "hella_metal") -Materials @($matCarbon, $matTi)

    # Slot 4: Hozuki Meshes
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "cb2079_hozuki_aero_02_rocket_widebody.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "cb2079_hozuki_aero_02_rocket_widebody.patched.mesh.json") `
        -AppearanceName "ext_player_01" -SlotNames @("ext_player_01", "hozuki_carbon", "hozuki_metal") -Materials @((Deep-Clone $matHozukiPaint), $matCarbon, $matTi)
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "cb2079_hozuki_spoiler_01_ducktail.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "cb2079_hozuki_spoiler_01_ducktail.patched.mesh.json") `
        -AppearanceName "ext_player_01" -SlotNames @("ext_player_01", "hozuki_carbon") -Materials @((Deep-Clone $matHozukiPaint), $matCarbon)
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "cb2079_hozuki_spoiler_03_chassis_gt.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "cb2079_hozuki_spoiler_03_chassis_gt.patched.mesh.json") `
        -AppearanceName "default" -SlotNames @("hozuki_carbon", "hozuki_metal") -Materials @($matCarbon, $matTi)
    } else {
        Write-Host "[4/6] Building 24 beater .app presets (4 stock-player + 20 custom) + 4 .ent files (reusing packed car meshes)..."
    }

    if ($importDecalsFromGlb) {
        Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "cb2079_decal_01_stripes.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "cb2079_decal_01_stripes.patched.mesh.json") `
            -AppearanceName "default" -SlotNames @("decal_primary_white", "decal_accent_crimson") -Materials @(
                (New-MetalBaseMat -R 0.940 -G 0.950 -B 0.970 -Metallic 0.08 -Roughness 0.22),
                (New-MetalBaseMat -R 0.860 -G 0.050 -B 0.080 -Metallic 0.18 -Roughness 0.20)
            )
        Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "cb2079_decal_02_number79.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "cb2079_decal_02_number79.patched.mesh.json") `
            -AppearanceName "default" -SlotNames @("decal_plate_white", "decal_ink_black", "decal_accent_amber") -Materials @(
                (New-MetalBaseMat -R 0.940 -G 0.940 -B 0.920 -Metallic 0.05 -Roughness 0.28),
                (New-MetalBaseMat -R 0.025 -G 0.028 -B 0.035 -Metallic 0.10 -Roughness 0.32),
                (New-MetalBaseMat -R 0.960 -G 0.620 -B 0.040 -Metallic 0.22 -Roughness 0.22)
            )
        Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "cb2079_decal_03_cyber_emblem.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "cb2079_decal_03_cyber_emblem.patched.mesh.json") `
            -AppearanceName "default" -SlotNames @("decal_carbon", "decal_titanium", "decal_cyan_emissive") -Materials @(
                $matCarbon,
                $matTi,
                $matCyan
            )
        Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "cb2079_decal_04_drift_slash.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "cb2079_decal_04_drift_slash.patched.mesh.json") `
            -AppearanceName "default" -SlotNames @("decal_accent_magenta", "decal_accent_cyan") -Materials @(
                $matMagenta,
                $matCyan
            )
    }

    $matSteelieDish    = New-MetalBaseMat -R 0.055 -G 0.058 -B 0.065 -Metallic 0.72 -Roughness 0.38
    $matSteelieRawDish = New-MetalBaseMat -R 0.580 -G 0.600 -B 0.630 -Metallic 0.88 -Roughness 0.34
    $matSteelieChrome  = New-MetalBaseMat -R 0.720 -G 0.750 -B 0.800 -Metallic 0.94 -Roughness 0.22

    if ($importTireSidewallsFromGlb) {
        Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "wheel_07_steelie.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "wheel_07_steelie.patched.mesh.json") `
            -AppearanceName "default" -SlotNames @("steelie_dish_black", "steelie_lugs_chrome") -Materials @($matSteelieDish, $matSteelieChrome)

        $matTireTread    = New-MetalBaseMat -R 0.018 -G 0.019 -B 0.021 -Metallic 0.02 -Roughness 0.86
        $matTireSidewall = New-MetalBaseMat -R 0.028 -G 0.030 -B 0.034 -Metallic 0.04 -Roughness 0.72
        $matTireShadow   = New-MetalBaseMat -R 0.012 -G 0.012 -B 0.014 -Metallic 0.00 -Roughness 0.95
        foreach ($tName in @("tire_01_ultrathin", "tire_02_thick", "tire_03_knobby")) {
            Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir ($tName + ".mesh.json")) -OutMeshJsonPath (Join-Path $JsonDir ($tName + ".patched.mesh.json")) `
                -AppearanceName "default" -SlotNames @("tire_tread", "tire_sidewall") -Materials @($matTireTread, $matTireSidewall)
            $shName = $tName + "_shadow"
            Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir ($shName + ".mesh.json")) -OutMeshJsonPath (Join-Path $JsonDir ($shName + ".patched.mesh.json")) `
                -AppearanceName "default" -SlotNames @("tire_shadow") -Materials @($matTireShadow)
        }
    } else {
        Invoke-Wkit -Arguments @("convert", "serialize", (Join-Path $StageWheels "wheel_07_steelie.mesh"), "-o", $JsonDir) | Out-Null
    }
    # Always synthesize wheel_07_steelie_raw.mesh (bright stamped raw galvanized steel) from wheel_07_steelie
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "wheel_07_steelie.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "wheel_07_steelie_raw.patched.mesh.json") `
        -AppearanceName "default" -SlotNames @("steelie_dish_raw", "steelie_lugs_chrome") -Materials @($matSteelieRawDish, $matSteelieChrome)

    if ($importSpikeFromGlb) {
        $matSpikeFrame    = New-MetalBaseMat -R 0.140 -G 0.150 -B 0.175 -Metallic 0.68 -Roughness 0.34
        $matSpikeSteel    = New-MetalBaseMat -R 0.760 -G 0.800 -B 0.850 -Metallic 0.95 -Roughness 0.18
        $matSpikeHoloRed  = New-MetalBaseMat -R 0.980 -G 0.040 -B 0.070 -Metallic 0.04 -Roughness 0.14 -EmissiveColor @(255, 16, 26) -EmissiveEV 5.2
        $matSpikeHoloText = New-MetalBaseMat -R 1.000 -G 0.860 -B 0.580 -Metallic 0.02 -Roughness 0.12 -EmissiveColor @(255, 224, 150) -EmissiveEV 6.4
        Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "cb2079_spike_strip.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "cb2079_spike_strip.patched.mesh.json") `
            -AppearanceName "default" -SlotNames @("mat_frame", "mat_spikes", "mat_holo_red", "mat_holo_text") -Materials @(
                $matSpikeFrame,
                $matSpikeSteel,
                $matSpikeHoloRed,
                $matSpikeHoloText
            )
    }

    if ($importAeroFromGlb) {
        $matAeroCarbon  = New-MetalBaseMat -R 0.032 -G 0.034 -B 0.040 -Metallic 0.15 -Roughness 0.38
        $matAeroTi      = New-MetalBaseMat -R 0.580 -G 0.600 -B 0.640 -Metallic 0.88 -Roughness 0.26
        $matAeroAcrylic = New-MetalBaseMat -R 0.055 -G 0.062 -B 0.075 -Metallic 0.05 -Roughness 0.10
        foreach ($aj in $aeroGlbJobs) {
            $srcJ = Join-Path $JsonDir ($aj.Name + ".mesh.json")
            $outJ = Join-Path $JsonDir ($aj.Name + ".patched.mesh.json")
            if ([int]$aj.Slots -eq 3) {
                Build-CustomStaticMeshJson -SourceMeshJsonPath $srcJ -OutMeshJsonPath $outJ `
                    -AppearanceName "default" -SlotNames @("aero_carbon", "aero_titanium", "aero_smoked_acrylic") -Materials @($matAeroCarbon, $matAeroTi, $matAeroAcrylic)
            } else {
                Build-CustomStaticMeshJson -SourceMeshJsonPath $srcJ -OutMeshJsonPath $outJ `
                    -AppearanceName "default" -SlotNames @("aero_carbon", "aero_titanium") -Materials @($matAeroCarbon, $matAeroTi)
            }
        }
    }

    if ($importAeroStylingFromGlb) {
        $matStCarbon   = New-MetalBaseMat -R 0.032 -G 0.034 -B 0.040 -Metallic 0.15 -Roughness 0.38
        $matStTi       = New-MetalBaseMat -R 0.580 -G 0.600 -B 0.640 -Metallic 0.88 -Roughness 0.26
        $matWeldPbrBad = New-MetalBaseMat -R 1.000 -G 1.000 -B 1.000 -Metallic 1.00 -Roughness 1.00 `
            -BaseColorTex "base\vehicles\cb2079\textures\cb2079_bad_weld_d.xbm" `
            -MetalnessTex "base\vehicles\cb2079\textures\cb2079_bad_weld_m.xbm" `
            -RoughnessTex "base\vehicles\cb2079\textures\cb2079_bad_weld_r.xbm" `
            -NormalTex    "base\vehicles\cb2079\textures\cb2079_bad_weld_n.xbm"
        $matWireGreen  = New-MetalBaseMat -R 0.030 -G 0.140 -B 0.040 -Metallic 0.05 -Roughness 0.62
        $matDuctTape   = New-MetalBaseMat -R 0.480 -G 0.500 -B 0.520 -Metallic 0.22 -Roughness 0.52
        $matBulbDead   = New-MetalBaseMat -R 0.060 -G 0.060 -B 0.070 -Metallic 0.05 -Roughness 0.15
        $matBulbRed    = New-MetalBaseMat -R 1.000 -G 0.080 -B 0.060 -Metallic 0.02 -Roughness 0.12 -EmissiveColor @(255, 20, 14) -EmissiveEV 5.0
        $matBulbGreen  = New-MetalBaseMat -R 0.080 -G 1.000 -B 0.160 -Metallic 0.02 -Roughness 0.12 -EmissiveColor @(20, 255, 40) -EmissiveEV 4.8
        $matBulbBlue   = New-MetalBaseMat -R 0.100 -G 0.350 -B 1.000 -Metallic 0.02 -Roughness 0.12 -EmissiveColor @(28, 92, 255) -EmissiveEV 5.2
        $matBulbYellow = New-MetalBaseMat -R 1.000 -G 0.800 -B 0.120 -Metallic 0.02 -Roughness 0.12 -EmissiveColor @(255, 204, 30) -EmissiveEV 5.0
        $matBulbOver   = New-MetalBaseMat -R 1.000 -G 0.980 -B 0.900 -Metallic 0.02 -Roughness 0.06 -EmissiveColor @(255, 246, 220) -EmissiveEV 16.0
        $matCordOrange = New-MetalBaseMat -R 1.000 -G 0.240 -B 0.020 -Metallic 0.04 -Roughness 0.42 -EmissiveColor @(255, 60, 4) -EmissiveEV 0.6
        $matPlugBlack  = New-MetalBaseMat -R 0.030 -G 0.030 -B 0.035 -Metallic 0.08 -Roughness 0.62
        $matRailGalv   = New-MetalBaseMat -R 0.440 -G 0.460 -B 0.470 -Metallic 0.76 -Roughness 0.50
        $matRailRust   = New-MetalBaseMat -R 0.190 -G 0.140 -B 0.110 -Metallic 0.62 -Roughness 0.68
        $matRailHYel   = New-MetalBaseMat -R 0.860 -G 0.620 -B 0.040 -Metallic 0.06 -Roughness 0.46
        $matRailHBlk   = New-MetalBaseMat -R 0.032 -G 0.034 -B 0.038 -Metallic 0.08 -Roughness 0.58
        $matRailRefl   = New-MetalBaseMat -R 0.920 -G 0.340 -B 0.020 -Metallic 0.14 -Roughness 0.28 -EmissiveColor @(255, 110, 12) -EmissiveEV 0.6
        $matPlowCarb   = New-MetalBaseMat -R 0.032 -G 0.034 -B 0.040 -Metallic 0.15 -Roughness 0.38
        $matPlowStan   = New-MetalBaseMat -R 0.740 -G 0.770 -B 0.800 -Metallic 0.95 -Roughness 0.16

        foreach ($asj in $aeroStylingGlbJobs) {
            $srcJ = Join-Path $JsonDir ($asj.Name + ".mesh.json")
            $outJ = Join-Path $JsonDir ($asj.Name + ".patched.mesh.json")
            if ($asj.Style -eq "stack") {
                Build-CustomStaticMeshJson -SourceMeshJsonPath $srcJ -OutMeshJsonPath $outJ `
                    -AppearanceName "default" -SlotNames @("aero_carbon", "aero_titanium") -Materials @($matStCarbon, $matStTi)
            } elseif ($asj.Style -eq "weld") {
                Build-CustomStaticMeshJson -SourceMeshJsonPath $srcJ -OutMeshJsonPath $outJ `
                    -AppearanceName "default" -SlotNames @("weld_pbr_bad") -Materials @($matWeldPbrBad)
            } elseif ($asj.Style -eq "xmas_a") {
                Build-CustomStaticMeshJson -SourceMeshJsonPath $srcJ -OutMeshJsonPath $outJ `
                    -AppearanceName "default" -SlotNames @("xmas_wire_green", "xmas_duct_tape", "xmas_bulb_dead", "xmas_bulb_red", "xmas_bulb_green", "xmas_bulb_blue", "xmas_bulb_yellow") `
                    -Materials @($matWireGreen, $matDuctTape, $matBulbDead, $matBulbRed, $matBulbGreen, $matBulbBlue, $matBulbYellow)
            } elseif ($asj.Style -eq "xmas_b") {
                Build-CustomStaticMeshJson -SourceMeshJsonPath $srcJ -OutMeshJsonPath $outJ `
                    -AppearanceName "default" -SlotNames @("xmas_bulb_red", "xmas_bulb_green", "xmas_bulb_blue", "xmas_bulb_yellow", "xmas_bulb_overdrive") `
                    -Materials @($matBulbRed, $matBulbGreen, $matBulbBlue, $matBulbYellow, $matBulbOver)
            } elseif ($asj.Style -eq "xmas_tail") {
                Build-CustomStaticMeshJson -SourceMeshJsonPath $srcJ -OutMeshJsonPath $outJ `
                    -AppearanceName "default" -SlotNames @("xmas_wire_green", "xmas_bulb_dead", "xmas_bulb_red", "xmas_bulb_green", "xmas_bulb_blue", "xmas_bulb_yellow", "xmas_bulb_overdrive") `
                    -Materials @($matWireGreen, $matBulbDead, $matBulbRed, $matBulbGreen, $matBulbBlue, $matBulbYellow, $matBulbOver)
            } elseif ($asj.Style -eq "xmas_cord") {
                Build-CustomStaticMeshJson -SourceMeshJsonPath $srcJ -OutMeshJsonPath $outJ `
                    -AppearanceName "default" -SlotNames @("xmas_cord_orange", "xmas_plug_black", "xmas_duct_tape") `
                    -Materials @($matCordOrange, $matPlugBlack, $matDuctTape)
            } elseif ($asj.Style -eq "xmas_hero_wrap") {
                Build-CustomStaticMeshJson -SourceMeshJsonPath $srcJ -OutMeshJsonPath $outJ `
                    -AppearanceName "default" -SlotNames @("xmas_duct_tape", "xmas_wire_green", "xmas_bulb_dead", "xmas_bulb_red", "xmas_bulb_green", "xmas_bulb_blue", "xmas_bulb_yellow", "xmas_bulb_overdrive") `
                    -Materials @($matDuctTape, $matWireGreen, $matBulbDead, $matBulbRed, $matBulbGreen, $matBulbBlue, $matBulbYellow, $matBulbOver)
            } elseif ($asj.Style -eq "rail") {
                Build-CustomStaticMeshJson -SourceMeshJsonPath $srcJ -OutMeshJsonPath $outJ `
                    -AppearanceName "default" -SlotNames @("rail_galvanized_steel", "rail_rust_steel", "rail_hazard_yellow", "rail_hazard_black", "rail_reflector_orange") `
                    -Materials @($matRailGalv, $matRailRust, $matRailHYel, $matRailHBlk, $matRailRefl)
            } elseif ($asj.Style -eq "plow_carbon") {
                Build-CustomStaticMeshJson -SourceMeshJsonPath $srcJ -OutMeshJsonPath $outJ `
                    -AppearanceName "default" -SlotNames @("plow_carbon", "plow_stainless") -Materials @($matPlowCarb, $matPlowStan)
            }
        }
    }

    $QuartzTireDepot = "base\vehicles\standard\v_standard2_archer_quartz\entities\meshes\v_standard2_archer_quartz__ext01_tire_fl_01.mesh"
    $QuartzTireShadowDepot = "base\vehicles\standard\v_standard2_archer_quartz\entities\meshes\v_standard2_archer_quartz__ext01_tire_fl_01_shadow.mesh"

    # --- Build 24 .app Presets (6 per beater: 1 stock-player + 5 custom, ALL with cb2079_ecu_laptop isEnabled=0 + 6 lights!) ---
    # Calibrated brake_* slot offsets (exact SE(3) concentricity < 0.002mm with widebody wheel_*):
    #   break_front_left sits -0.080m outboard of wheel_front_left; swingarm_back_left sits +0.001m inboard of wheel_back_left.
    #   brake_*_right slots are UNROTATED (vehicle +X right), so FR/BR require Yaw=180 deg and negated X Bits!
    $beaterConfigs = @(
        @{
            Key = "maimai"
            AppJson = "makigai_maimai__basic.app.json"
            EntJson = "v_standard2_makigai_maimai_01_basic_01.ent.json"
            EntOutName = "v_standard2_makigai_maimai_01_basic_01.ent"
            EntStageDir = $StageEntBase
            EntDepotPath = "base\vehicles\standard\v_standard2_makigai_maimai_01_basic_01.ent"
            EntPlayerApp = "makigai_maimai__basic_player_01"
            StockAppName = "cb2079_maimai_stock"
            StockEcuCruid = "920790000000001080"
            AppDepotDir = "base\vehicles\cb2079\maimai"
            AppStageDir = $StageMaiMai
            WheelComps = @("wheel_fl_02", "wheel_fr_02", "wheel_bl_02", "wheel_br_02")
            TireComps = @("tire_01_fl_a", "tire_01_fr_a", "tire_01_bl_a", "tire_01_br_a")
            TireShadowComps = @()
            SwapTireDepot = ""
            SwapTireShadowDepot = ""
            CleanRearBumper = $null
            WheelScale = @(0.75, 0.66, 0.66)
            StockPosBits = 11796
            WidePosBits = 6291
            SpinnerPosBits = @{ fl = @(16777, 0, 0); fr = @(-16777, 0, 0); bl = @(6160, 0, 0); br = @(-6160, 0, 0) }
            DisableComps = @()
            EcuPlacement = @{ Pos = @(0.24, -1.04, 0.14); Yaw = 180.0 }
            LightLayout = @{
                UnderglowL = @(-0.68,  0.00, -0.34)
                UnderglowR = @( 0.68,  0.00, -0.34)
                UnderglowF = @( 0.00,  0.76, -0.36)
                UnderglowB = @( 0.00, -0.72, -0.36)
                NosExhaust = @( 0.00, -1.32, -0.24)
                NosPurge   = @( 0.00,  0.78,  0.42)
            }
            Specs = @(
                # Zero-flare OEM bodywork on all 5 beater appearances (universal splitters/spoilers patched via Edgerunners2079_AllCars.archive)
                @{ Name = "cb2079_maimai_touge_te37";      Wheel = "base\vehicles\cb2079\wheels\wheel_01_te37.mesh";     Wide = $false; EcuCruid = "920790000000001090"; Parts = @() },
                @{ Name = "cb2079_maimai_street_ducktail"; Wheel = "base\vehicles\cb2079\wheels\wheel_02_mesh.mesh";     Wide = $false; EcuCruid = "920790000000001190"; Parts = @() },
                @{ Name = "cb2079_maimai_tuner_gt";        Wheel = "base\vehicles\cb2079\wheels\wheel_03_tuner10.mesh";  Wide = $false; EcuCruid = "920790000000001290"; Parts = @() },
                @{ Name = "cb2079_maimai_cyber_turbo";     Wheel = "base\vehicles\cb2079\wheels\wheel_04_turbofan.mesh"; Wide = $false; EcuCruid = "920790000000001390"; Parts = @() },
                @{ Name = "cb2079_maimai_dub_spinner";     Wheel = "base\vehicles\cb2079\wheels\wheel_05_dub_barrel.mesh"; Wide = $false; EcuCruid = "920790000000001490"; Parts = @() }
            )
        },
        @{
            Key = "galena"
            AppJson = "thorton_galena__basic.app.json"
            EntJson = "v_standard2_thorton_galena_01__basic_01.ent.json"
            EntOutName = "v_standard2_thorton_galena_01__basic_01.ent"
            EntStageDir = $StageEntBase
            EntDepotPath = "base\vehicles\standard\v_standard2_thorton_galena_01__basic_01.ent"
            EntPlayerApp = "thorton_galena__basic_player_01"
            StockAppName = "cb2079_galena_stock"
            StockEcuCruid = "920790000000002080"
            AppDepotDir = "base\vehicles\cb2079\galena"
            AppStageDir = $StageGalena
            WheelComps = @("wheel_01_fl_a", "wheel_01_fr_a", "wheel_02_bl_a", "wheel_02_br")
            TireComps = @("tire_01_fl_a", "tire_01_fr_a", "tire_02_bl_a", "tire_01_br_a")
            TireShadowComps = @("tire_01_fl_a_shadow", "tire_01_fr_a_shadow", "tire_02_bl_a_shadow", "tire_01_br_a_shadow")
            SwapTireDepot = $QuartzTireDepot
            SwapTireShadowDepot = $QuartzTireShadowDepot
            CleanRearBumper = @{ Comp = "bumper_b_01"; Mesh = "base\vehicles\standard\v_standard2_thorton_galena\entities\meshes\v_standard2_thorton_galena__ext01_bumper_b_01.mesh"; App = "urban_01" }
            WheelScale = @(0.88, 0.975, 0.975)
            StockPosBits = 0
            WidePosBits = -6816
            SpinnerPosBits = @{ fl = @(3670, 0, 0); fr = @(-3670, 0, 0); bl = @(-6947, 0, 0); br = @(6947, 0, 0) }
            DisableComps = @("trunk_spoiler", "trunk_spoiler_shadow")
            EcuPlacement = @{ Pos = @(-0.34, 1.58, 0.02); Yaw = -15.0 }
            LightLayout = @{
                UnderglowL = @(-0.80,  0.00, -0.50)
                UnderglowR = @( 0.80,  0.00, -0.50)
                UnderglowF = @( 0.00,  1.35, -0.52)
                UnderglowB = @( 0.00, -1.35, -0.52)
                NosExhaust = @( 0.00, -2.28, -0.32)
                NosPurge   = @( 0.00,  1.35,  0.32)
            }
            Specs = @(
                @{ Name = "cb2079_galena_rally_groupb";  Wheel = "base\vehicles\cb2079\wheels\wheel_01_te37.mesh";       Wide = $false; EcuCruid = "920790000000002090"; Parts = @() },
                @{ Name = "cb2079_galena_tarmac_gt";     Wheel = "base\vehicles\cb2079\wheels\wheel_03_tuner10.mesh";    Wide = $false; EcuCruid = "920790000000002190"; Parts = @() },
                @{ Name = "cb2079_galena_street_mesh";   Wheel = "base\vehicles\cb2079\wheels\wheel_02_mesh.mesh";       Wide = $false; EcuCruid = "920790000000002290"; Parts = @() },
                @{ Name = "cb2079_galena_cyber_turbo";   Wheel = "base\vehicles\cb2079\wheels\wheel_04_turbofan.mesh";   Wide = $false; EcuCruid = "920790000000002390"; Parts = @() },
                @{ Name = "cb2079_galena_cyber_spinner"; Wheel = "base\vehicles\cb2079\wheels\wheel_06_cyber_barrel.mesh"; Wide = $false; EcuCruid = "920790000000002490"; Parts = @() }
            )
        },
        @{
            Key = "hella"
            AppJson = "archer_hella__basic.app.json"
            EntJson = "v_standard2_archer_hella__basic_01.ent.json"
            EntOutName = "v_standard2_archer_hella__basic_01.ent"
            EntStageDir = $StageEntBase
            EntDepotPath = "base\vehicles\standard\v_standard2_archer_hella__basic_01.ent"
            EntPlayerApp = "archer_hella__basic_player_01"
            StockAppName = "cb2079_hella_stock"
            StockEcuCruid = "920790000000003080"
            AppDepotDir = "base\vehicles\cb2079\hella"
            AppStageDir = $StageHella
            WheelComps = @("wheel_01_fl_a", "wheel_01_fr_a", "wheel_01_bl_a", "wheel_01_br_a")
            TireComps = @("tire_01_fl_a", "tire_01_fr_a", "tire_01_bl_a", "tire_01_br_a")
            TireShadowComps = @("tire_01_fl_a_shadow", "tire_01_fr_a_shadow", "tire_01_bl_a_shadow", "tire_01_br_a_shadow")
            SwapTireDepot = $QuartzTireDepot
            SwapTireShadowDepot = $QuartzTireShadowDepot
            CleanRearBumper = @{ Comp = "bumper_b_01"; Mesh = "base\vehicles\standard\v_standard2_archer_hella\entities\meshes\v_standard2_archer_hella__ext01_bumper_b_01.mesh"; App = "police_02" }
            WheelScale = @(0.94, 1.04, 1.04)
            StockPosBits = 0
            WidePosBits = -1966
            SpinnerPosBits = @{ fl = @(2622, 0, 0); fr = @(-2622, 0, 0); bl = @(-7995, 0, 0); br = @(7995, 0, 0) }
            DisableComps = @()
            EcuPlacement = @{ Pos = @(-0.44, 1.96, 0.01); Yaw = -15.0 }
            LightLayout = @{
                UnderglowL = @(-0.92,  0.00, -0.58)
                UnderglowR = @( 0.92,  0.00, -0.58)
                UnderglowF = @( 0.00,  1.80, -0.60)
                UnderglowB = @( 0.00, -1.85, -0.60)
                NosExhaust = @( 0.00, -3.12, -0.42)
                NosPurge   = @( 0.00,  1.95,  0.38)
            }
            Specs = @(
                @{ Name = "cb2079_hella_interceptor"; Wheel = "base\vehicles\cb2079\wheels\wheel_03_tuner10.mesh";    Wide = $false; EcuCruid = "920790000000003090"; Parts = @() },
                @{ Name = "cb2079_hella_muscle_wide"; Wheel = "base\vehicles\cb2079\wheels\wheel_02_mesh.mesh";       Wide = $false; EcuCruid = "920790000000003190"; Parts = @() },
                @{ Name = "cb2079_hella_pursuit_gt";  Wheel = "base\vehicles\cb2079\wheels\wheel_01_te37.mesh";       Wide = $false; EcuCruid = "920790000000003290"; Parts = @() },
                @{ Name = "cb2079_hella_cyber_turbo"; Wheel = "base\vehicles\cb2079\wheels\wheel_04_turbofan.mesh";   Wide = $false; EcuCruid = "920790000000003390"; Parts = @() },
                @{ Name = "cb2079_hella_dub_spinner"; Wheel = "base\vehicles\cb2079\wheels\wheel_05_dub_barrel.mesh"; Wide = $false; EcuCruid = "920790000000003490"; Parts = @() }
            )
        },
        @{
            Key = "hozuki"
            AppJson = "mizutani_hozuki__basic.app.json"
            EntJson = "v_standard2_mizutani_hozuki__basic_01.ent.json"
            EntOutName = "v_standard2_mizutani_hozuki__basic_01.ent"
            EntStageDir = $StageEntEp1
            EntDepotPath = "ep1\vehicles\standard\v_standard2_mizutani_hozuki__basic_01.ent"
            EntPlayerApp = "mizutani_hozuki__basic_player_01"
            StockAppName = "cb2079_hozuki_stock"
            StockEcuCruid = "920790000000004080"
            AppDepotDir = "base\vehicles\cb2079\hozuki"
            AppStageDir = $StageHozuki
            WheelComps = @("wheel_01_fl_a", "wheel_01_fr_a", "wheel_01_bl_a", "wheel_01_br_a")
            TireComps = @("tire_01_fl_a", "tire_01_fr_a", "tire_01_bl_a", "tire_01_br_a")
            TireShadowComps = @("tire_01_fl_a_shadow", "tire_01_fr_a_shadow", "tire_01_bl_a_shadow", "tire_01_br_a_shadow")
            SwapTireDepot = $QuartzTireDepot
            SwapTireShadowDepot = $QuartzTireShadowDepot
            CleanRearBumper = $null
            WheelScale = @(0.90, 1.02, 1.02)
            StockPosBits = 15073
            WidePosBits = 7209
            SpinnerPosBits = @{ fl = @(17695, 0, 0); fr = @(-17695, 0, 0); bl = @(7078, 0, 0); br = @(-7078, 0, 0) }
            DisableComps = @("spoiler_player_01", "wing_a", "wing_a_shadow")
            EcuPlacement = @{ Pos = @(-0.36, 1.54, 0.02); Yaw = -15.0 }
            LightLayout = @{
                UnderglowL = @(-0.88,  0.00, -0.54)
                UnderglowR = @( 0.88,  0.00, -0.54)
                UnderglowF = @( 0.00,  1.55, -0.56)
                UnderglowB = @( 0.00, -1.45, -0.56)
                NosExhaust = @( 0.00, -2.42, -0.36)
                NosPurge   = @( 0.00,  1.55,  0.34)
            }
            Specs = @(
                @{ Name = "cb2079_hozuki_rocket_ducktail"; Wheel = "base\vehicles\cb2079\wheels\wheel_02_mesh.mesh";       Wide = $false; EcuCruid = "920790000000004090"; Parts = @() },
                @{ Name = "cb2079_hozuki_touge_te37";      Wheel = "base\vehicles\cb2079\wheels\wheel_01_te37.mesh";       Wide = $false; EcuCruid = "920790000000004190"; Parts = @() },
                @{ Name = "cb2079_hozuki_drift_tuner";     Wheel = "base\vehicles\cb2079\wheels\wheel_03_tuner10.mesh";    Wide = $false; EcuCruid = "920790000000004290"; Parts = @() },
                @{ Name = "cb2079_hozuki_cyber_turbo";     Wheel = "base\vehicles\cb2079\wheels\wheel_04_turbofan.mesh";   Wide = $false; EcuCruid = "920790000000004390"; Parts = @() },
                @{ Name = "cb2079_hozuki_cyber_spinner";   Wheel = "base\vehicles\cb2079\wheels\wheel_06_cyber_barrel.mesh"; Wide = $false; EcuCruid = "920790000000004490"; Parts = @() }
            )
        }
    )

    $entExpectedCounts = @{}
    $expectedDepot = New-Object System.Collections.ArrayList
    foreach ($j in $glbJobs) {
        $rel = $j.OutDir.Substring($StageRoot.Length + 1) + "\" + $j.Name + ".mesh"
        [void]$expectedDepot.Add($rel)
    }
    foreach ($dj in $decalGlbJobs) {
        $rel = $dj.OutDir.Substring($StageRoot.Length + 1) + "\" + $dj.Name + ".mesh"
        [void]$expectedDepot.Add($rel)
    }
    foreach ($tj in $tireSidewallGlbJobs) {
        $rel = $tj.OutDir.Substring($StageRoot.Length + 1) + "\" + $tj.Name + ".mesh"
        [void]$expectedDepot.Add($rel)
    }
    [void]$expectedDepot.Add("base\vehicles\cb2079\wheels\wheel_07_steelie_raw.mesh")
    foreach ($sj in $spikeGlbJobs) {
        $rel = $sj.OutDir.Substring($StageRoot.Length + 1) + "\" + $sj.Name + ".mesh"
        [void]$expectedDepot.Add($rel)
    }
    foreach ($aj in $aeroGlbJobs) {
        $rel = $aj.OutDir.Substring($StageRoot.Length + 1) + "\" + $aj.Name + ".mesh"
        [void]$expectedDepot.Add($rel)
    }
    foreach ($asj in $aeroStylingGlbJobs) {
        $rel = $asj.OutDir.Substring($StageRoot.Length + 1) + "\" + $asj.Name + ".mesh"
        [void]$expectedDepot.Add($rel)
    }
    foreach ($wTex in @("cb2079_bad_weld_d", "cb2079_bad_weld_n", "cb2079_bad_weld_r", "cb2079_bad_weld_m")) {
        [void]$expectedDepot.Add("base\vehicles\cb2079\textures\$wTex.xbm")
    }

    # Extract clean non-physical entMeshComponent template from MaiMai player_01 (safe across all 4 beaters!)
    $maimaiRefApp = Get-Content -LiteralPath (Join-Path $JsonDir "makigai_maimai__basic.app.json") -Raw -Encoding UTF8 | ConvertFrom-Json
    $maimaiRefPl = @($maimaiRefApp.Data.RootChunk.appearances) | Where-Object { [string]$_.Data.name.'$value' -eq "player_01" } | Select-Object -First 1
    $sharedPartComp = $null
    $sharedPartChunk = $null
    for ($mi = 0; $mi -lt $maimaiRefPl.Data.components.Count; $mi++) {
        $mc = $maimaiRefPl.Data.components[$mi]
        if ([string]$mc.'$type' -eq "entMeshComponent" -and [string]$mc.name.'$value' -eq "wheel_fl_02") {
            $sharedPartComp = Deep-Clone $mc
            $sharedPartChunk = Deep-Clone $maimaiRefPl.Data.compiledData.Data.Chunks[$mi]
            break
        }
    }
    if ($null -eq $sharedPartComp) { throw "Failed to extract shared entMeshComponent template from MaiMai player_01." }

    foreach ($bc in $beaterConfigs) {
        $fullAppObj = Get-Content -LiteralPath (Join-Path $JsonDir $bc.AppJson) -Raw -Encoding UTF8 | ConvertFrom-Json
        $stripNonBodyShad = ($bc.Key -eq "hella")
        $stripComps = @()
        if ($bc.Key -eq "hella") {
            $stripComps = @(
                "decoset_trash_packaging_pile_b2544",
                "t0_002_mm_armor__adam_smasher_pipe_l",
                "bottle_disinfectant_f7172",
                "box_ammo_a5445",
                "large_fusebox_attachment_l0305",
                "large_fusebox_attachment_l1727"
            )
        } elseif ($bc.Key -eq "hozuki") {
            $stripComps = @("tire_01_fl_a_shadow", "tire_01_fr_a_shadow", "tire_01_bl_a_shadow", "tire_01_br_a_shadow")
        }
        # Build stock-player .app (vanilla stock wheels/tires, zero aero added/disabled, + cb2079_ecu_laptop + 6 lights)
        Build-BeaterCustomAppJson -FullAppObj $fullAppObj -SourcePlayerAppName "player_01" `
            -TargetAppName $bc.StockAppName -OutAppJsonPath (Join-Path $JsonDir ($bc.StockAppName + ".app.json")) `
            -WheelMeshDepot "" -TireMeshDepot "" `
            -WheelCompNames $bc.WheelComps -TireCompNames $bc.TireComps `
            -WheelScale $bc.WheelScale -WheelPosBits $bc.StockPosBits `
            -DisableCompNames @() -EcuPlacement $bc.EcuPlacement -EcuCruid $bc.StockEcuCruid `
            -CustomParts @() -LightLayout $bc.LightLayout -StaticPartTemplateComp $sharedPartComp -StaticPartTemplateChunk $sharedPartChunk `
            -KeepStockWheels $true -SpinnerPosBits $bc.SpinnerPosBits -StripCompNames $stripComps -StripNonBodyShadows $stripNonBodyShad
        [void]$expectedDepot.Add("$($bc.AppDepotDir)\$($bc.StockAppName).app")

        foreach ($as in $bc.Specs) {
            $posBits = if ($as.Wide) { $bc.WidePosBits } else { $bc.StockPosBits }
            Build-BeaterCustomAppJson -FullAppObj $fullAppObj -SourcePlayerAppName "player_01" `
                -TargetAppName $as.Name -OutAppJsonPath (Join-Path $JsonDir ($as.Name + ".app.json")) `
                -WheelMeshDepot $as.Wheel -TireMeshDepot $bc.SwapTireDepot -TireShadowMeshDepot $bc.SwapTireShadowDepot `
                -WheelCompNames $bc.WheelComps -TireCompNames $bc.TireComps -TireShadowCompNames $bc.TireShadowComps `
                -StripCompNames $stripComps -StripNonBodyShadows $stripNonBodyShad `
                -WheelScale $bc.WheelScale -WheelPosBits $posBits `
                -DisableCompNames $bc.DisableComps -CleanRearBumper $bc.CleanRearBumper `
                -EcuPlacement $bc.EcuPlacement -EcuCruid $as.EcuCruid `
                -CustomParts $as.Parts -LightLayout $bc.LightLayout -StaticPartTemplateComp $sharedPartComp -StaticPartTemplateChunk $sharedPartChunk `
                -KeepStockWheels $true -SpinnerPosBits $bc.SpinnerPosBits
            [void]$expectedDepot.Add("$($bc.AppDepotDir)\$($as.Name).app")
        }
        $patchedEntJson = Join-Path $JsonDir ($bc.Key + ".patched.ent.json")
        $counts = Patch-VehicleEntJson -SrcEntJsonPath (Join-Path $JsonDir $bc.EntJson) `
            -TemplateAppearanceName $bc.EntPlayerApp -AppDepotDir $bc.AppDepotDir `
            -StockAppName $bc.StockAppName `
            -AppSpecs $bc.Specs -OutEntJsonPath $patchedEntJson
        $entExpectedCounts[$bc.EntOutName] = $counts
        [void]$expectedDepot.Add($bc.EntDepotPath)
        Write-Host ("  - Patched {0,-10} .ent: preserved {1} vanilla (player_01 -> {3}) -> {2} total appearances." -f $bc.Key, $counts.Vanilla, $counts.Total, $bc.StockAppName)
    }

    # Build NCPD Roadblock Spike-Strip Police .app + patched v_standard2_archer_hella__police_01.ent (ALL vanilla police appearances intact!)
    $hellaFullAppObj = Get-Content -LiteralPath (Join-Path $JsonDir "archer_hella__basic.app.json") -Raw -Encoding UTF8 | ConvertFrom-Json
    Build-PoliceSpikeAppJson -FullAppObj $hellaFullAppObj -SourceAppName "police_01" `
        -TargetAppName "cb2079_ncpd_roadblock_spike" `
        -OutAppJsonPath (Join-Path $JsonDir "cb2079_ncpd_roadblock_spike.app.json") `
        -StaticPartTemplateComp $sharedPartComp -StaticPartTemplateChunk $sharedPartChunk
    [void]$expectedDepot.Add("base\vehicles\cb2079\police\cb2079_ncpd_roadblock_spike.app")

    $policeEntOutName = "v_standard2_archer_hella__police_01.ent"
    $policePatchedEntJson = Join-Path $JsonDir "police_hella.patched.ent.json"
    $policeCounts = Patch-VehicleEntJson -SrcEntJsonPath (Join-Path $JsonDir "v_standard2_archer_hella__police_01.ent.json") `
        -TemplateAppearanceName "archer_hella__basic_police_01" `
        -AppDepotDir "base\vehicles\cb2079\police" `
        -StockAppName "" `
        -AppSpecs @(@{ Name = "cb2079_ncpd_roadblock_spike" }) `
        -OutEntJsonPath $policePatchedEntJson
    $entExpectedCounts[$policeEntOutName] = $policeCounts
    [void]$expectedDepot.Add("base\vehicles\standard\v_standard2_archer_hella__police_01.ent")
    Write-Host ("  - Patched police     .ent: preserved ALL {0} vanilla appearances + 1 cb2079_ncpd_roadblock_spike -> {1} total." -f $policeCounts.Vanilla, $policeCounts.Total)

    # --- Build Light-Injected .app + .ent Presets for Slots 5..16 (10 Blacklist Trophies + Javelina + Jen Rowley) ---
    Write-Host "[4b/6] Building underglow + NOS light + ECU laptop presets for Slots 5..16 (8 unique sport .ent files)..."
    $trophyEntConfigs = @(
        @{
            Key = "type66_basic"
            Archive = $BaseAppArchive
            EntRel = "base\vehicles\sport\v_sport2_quadra_type66__basic_01.ent"
            EntOutName = "v_sport2_quadra_type66__basic_01.ent"
            EntStageDir = $StageEntSportBase
            EcuPlacement = @{ Pos = @(-0.42, 1.88, 0.04); Yaw = -15.0 }
            LightLayout = @{
                UnderglowL = @(-0.96,  0.00, -0.48)
                UnderglowR = @( 0.96,  0.00, -0.48)
                UnderglowF = @( 0.00,  1.85, -0.50)
                UnderglowB = @( 0.00, -1.85, -0.50)
                NosExhaust = @( 0.00, -2.85, -0.34)
                NosPurge   = @( 0.00,  1.85,  0.34)
            }
            Targets = @(
                @{ EntApp = "quadra_type66__basic_jen_rowley";       TargetApp = "cb2079_trophy_app_type66_rowley"; EcuCruid = "920790000000050100" },
                @{ EntApp = "quadra_type66__basic_player_urban_03";  TargetApp = "cb2079_trophy_app_type66_falco";  EcuCruid = "920790000000050200" }
            )
        },
        @{
            Key = "shion_basic"
            Archive = $BaseAppArchive
            EntRel = "base\vehicles\sport\v_sport2_mizutani_shion__basic_01.ent"
            EntOutName = "v_sport2_mizutani_shion__basic_01.ent"
            EntStageDir = $StageEntSportBase
            EcuPlacement = @{ Pos = @(-0.40, 1.78, 0.02); Yaw = -15.0 }
            LightLayout = @{
                UnderglowL = @(-0.94,  0.00, -0.46)
                UnderglowR = @( 0.94,  0.00, -0.46)
                UnderglowF = @( 0.00,  1.78, -0.48)
                UnderglowB = @( 0.00, -1.78, -0.48)
                NosExhaust = @( 0.00, -2.72, -0.32)
                NosPurge   = @( 0.00,  1.75,  0.32)
            }
            Targets = @(
                @{ EntApp = "mizutani_shion__basic_player_01";   TargetApp = "cb2079_trophy_app_shion_david"; EcuCruid = "920790000000050300" },
                @{ EntApp = "mizutani_shion__basic_suburban_07"; TargetApp = "cb2079_trophy_app_shion_kiwi";  EcuCruid = "920790000000050400" }
            )
        },
        @{
            Key = "alvarado_basic"
            Archive = $BaseAppArchive
            EntRel = "base\vehicles\sport\v_sport2_villefort_alvarado__basic_01.ent"
            EntOutName = "v_sport2_villefort_alvarado__basic_01.ent"
            EntStageDir = $StageEntSportBase
            EcuPlacement = @{ Pos = @(-0.46, 2.25, 0.04); Yaw = -15.0 }
            LightLayout = @{
                UnderglowL = @(-1.02,  0.00, -0.52)
                UnderglowR = @( 1.02,  0.00, -0.52)
                UnderglowF = @( 0.00,  2.20, -0.54)
                UnderglowB = @( 0.00, -2.20, -0.54)
                NosExhaust = @( 0.00, -3.25, -0.36)
                NosPurge   = @( 0.00,  2.20,  0.36)
            }
            Targets = @(
                @{ EntApp = "villefort_alvarado__basic_player_01"; TargetApp = "cb2079_trophy_app_alvarado_ozob"; EcuCruid = "920790000000050500" }
            )
        },
        @{
            Key = "type66_nomad"
            Archive = $BaseAppArchive
            EntRel = "base\vehicles\sport\v_sport2_quadra_type66_nomad__basic_01.ent"
            EntOutName = "v_sport2_quadra_type66_nomad__basic_01.ent"
            EntStageDir = $StageEntSportBase
            EcuPlacement = @{ Pos = @(-0.42, 1.88, 0.06); Yaw = -15.0 }
            LightLayout = @{
                UnderglowL = @(-0.98,  0.00, -0.52)
                UnderglowR = @( 0.98,  0.00, -0.52)
                UnderglowF = @( 0.00,  1.88, -0.54)
                UnderglowB = @( 0.00, -1.85, -0.54)
                NosExhaust = @( 0.00, -2.88, -0.36)
                NosPurge   = @( 0.00,  1.85,  0.36)
            }
            Targets = @(
                @{ EntApp = "quadra_type66_nomad_tribute_01"; TargetApp = "cb2079_trophy_app_type66_rebecca";  EcuCruid = "920790000000050600" },
                @{ EntApp = "quadra_type66_nomad_player_01";  TargetApp = "cb2079_trophy_app_type66_javelina"; EcuCruid = "920790000000050700" }
            )
        },
        @{
            Key = "semimaru_basic"
            Archive = $BaseAppArchive
            EntRel = "base\vehicles\sport\v_sport1_yaiba_semimaru__basic_01.ent"
            EntOutName = "v_sport1_yaiba_semimaru__basic_01.ent"
            EntStageDir = $StageEntSportBase
            EcuPlacement = @{ Pos = @(-0.40, 1.75, 0.02); Yaw = -15.0 }
            LightLayout = @{
                UnderglowL = @(-0.96,  0.00, -0.44)
                UnderglowR = @( 0.96,  0.00, -0.44)
                UnderglowF = @( 0.00,  1.78, -0.46)
                UnderglowB = @( 0.00, -1.78, -0.46)
                NosExhaust = @( 0.00, -2.72, -0.30)
                NosPurge   = @( 0.00,  1.75,  0.30)
            }
            Targets = @(
                @{ EntApp = "yaiba_semimaru_basic_urban_01"; TargetApp = "cb2079_trophy_app_semimaru_lucy"; EcuCruid = "920790000000050800" }
            )
        },
        @{
            Key = "sport_r7"
            Archive = $Ep1DataArchive
            EntRel = "ep1\vehicles\sport\v_sport1_quadra_sport_r7_01.ent"
            EntOutName = "v_sport1_quadra_sport_r7_01.ent"
            EntStageDir = $StageEntSportEp1
            EcuPlacement = @{ Pos = @(-0.42, 1.84, 0.02); Yaw = -15.0 }
            LightLayout = @{
                UnderglowL = @(-0.96,  0.00, -0.46)
                UnderglowR = @( 0.96,  0.00, -0.46)
                UnderglowF = @( 0.00,  1.84, -0.48)
                UnderglowB = @( 0.00, -1.84, -0.48)
                NosExhaust = @( 0.00, -2.80, -0.32)
                NosPurge   = @( 0.00,  1.80,  0.32)
            }
            Targets = @(
                @{ EntApp = "quadra_sport_r7_basic_player_01"; TargetApp = "cb2079_trophy_app_r7_meredith"; EcuCruid = "920790000000050900" }
            )
        },
        @{
            Key = "caliburn_basic"
            Archive = $BaseAppArchive
            EntRel = "base\vehicles\sport\v_sport1_rayfield_caliburn__basic_01.ent"
            EntOutName = "v_sport1_rayfield_caliburn__basic_01.ent"
            EntStageDir = $StageEntSportBase
            EcuPlacement = @{ Pos = @(-0.40, 1.82, 0.02); Yaw = -15.0 }
            LightLayout = @{
                UnderglowL = @(-0.98,  0.00, -0.44)
                UnderglowR = @( 0.98,  0.00, -0.44)
                UnderglowF = @( 0.00,  1.82, -0.46)
                UnderglowB = @( 0.00, -1.82, -0.46)
                NosExhaust = @( 0.00, -2.76, -0.30)
                NosPurge   = @( 0.00,  1.80,  0.30)
            }
            Targets = @(
                @{ EntApp = "rayfield_caliburn__basic_player_01";              TargetApp = "cb2079_trophy_app_caliburn_hanako";      EcuCruid = "920790000000051000" },
                @{ EntApp = "rayfield_caliburn__basic_player_01_customizable"; TargetApp = "cb2079_trophy_app_caliburn_hanako_cust"; EcuCruid = "920790000000051100" }
            )
        },
        @{
            Key = "outlaw_basic"
            Archive = $BaseAppArchive
            EntRel = "base\vehicles\sport\v_sport1_herrera_outlaw_basic_01.ent"
            EntOutName = "v_sport1_herrera_outlaw_basic_01.ent"
            EntStageDir = $StageEntSportBase
            EcuPlacement = @{ Pos = @(-0.42, 1.92, 0.02); Yaw = -15.0 }
            LightLayout = @{
                UnderglowL = @(-0.98,  0.00, -0.46)
                UnderglowR = @( 0.98,  0.00, -0.46)
                UnderglowF = @( 0.00,  1.92, -0.48)
                UnderglowB = @( 0.00, -1.92, -0.48)
                NosExhaust = @( 0.00, -2.90, -0.32)
                NosPurge   = @( 0.00,  1.88,  0.32)
            }
            Targets = @(
                @{ EntApp = "herrera_outlaw__basic_player_01"; TargetApp = "cb2079_trophy_app_outlaw_yorinobu"; EcuCruid = "920790000000051200" }
            )
        }
    )

    $trophyAppNamesBuilt = New-Object System.Collections.ArrayList
    $trophyAppCache = @{}
    foreach ($tc in $trophyEntConfigs) {
        $srcEntFile = Join-Path $TplDir $tc.EntRel
        if (-not (Test-Path -LiteralPath $srcEntFile)) { throw "Missing trophy donor .ent '$srcEntFile'." }
        Invoke-Wkit -Arguments @("convert", "serialize", $srcEntFile, "-o", $JsonDir) | Out-Null
        $srcEntJsonPath = Join-Path $JsonDir ($tc.EntOutName + ".json")
        $entRawObj = Get-Content -LiteralPath $srcEntJsonPath -Raw -Encoding UTF8 | ConvertFrom-Json

        $redirectMap = @{}
        foreach ($tgt in $tc.Targets) {
            $eaEntry = @($entRawObj.Data.RootChunk.appearances) | Where-Object { [string]$_.name.'$value' -eq $tgt.EntApp } | Select-Object -First 1
            if ($null -eq $eaEntry) { throw "Could not find appearance '$($tgt.EntApp)' in '$($tc.EntOutName)'." }
            $appDepotRel = [string]$eaEntry.appearanceResource.DepotPath.'$value'
            $srcAppInternal = [string]$eaEntry.appearanceName.'$value'

            if (-not $trophyAppCache.ContainsKey($appDepotRel)) {
                $appFileName = [System.IO.Path]::GetFileName($appDepotRel)
                $appExtracted = Join-Path $TplDir $appDepotRel
                if (-not (Test-Path -LiteralPath $appExtracted)) {
                    $archToUse = if ($appDepotRel -like "ep1\*") { $Ep1DataArchive } else { $BaseAppArchive }
                    Invoke-Wkit -Arguments @("unbundle", $archToUse, "-o", $TplDir, "-r", ([regex]::Escape($appDepotRel) + '$')) | Out-Null
                }
                if (-not (Test-Path -LiteralPath $appExtracted)) {
                    throw "Failed to extract donor .app '$appDepotRel' for '$($tgt.EntApp)'."
                }
                Invoke-Wkit -Arguments @("convert", "serialize", $appExtracted, "-o", $JsonDir) | Out-Null
                $appJsonPath = Join-Path $JsonDir ($appFileName + ".json")
                $trophyAppCache[$appDepotRel] = Get-Content -LiteralPath $appJsonPath -Raw -Encoding UTF8 | ConvertFrom-Json
            }

            $outAppJson = Join-Path $JsonDir ($tgt.TargetApp + ".app.json")
            Build-LightInjectedAppJson -FullAppObj $trophyAppCache[$appDepotRel] -SourceAppName $srcAppInternal `
                -TargetAppName $tgt.TargetApp -OutAppJsonPath $outAppJson `
                -EcuPlacement $tc.EcuPlacement -EcuCruid $tgt.EcuCruid -LightLayout $tc.LightLayout `
                -StaticPartTemplateComp $sharedPartComp -StaticPartTemplateChunk $sharedPartChunk

            $redirectMap[$tgt.EntApp] = $tgt.TargetApp
            [void]$trophyAppNamesBuilt.Add($tgt.TargetApp)
            [void]$expectedDepot.Add("base\vehicles\cb2079\trophies\$($tgt.TargetApp).app")
        }

        $patchedTrophyEntJson = Join-Path $JsonDir ($tc.Key + ".patched.ent.json")
        $tCounts = Patch-TrophyEntJson -SrcEntJsonPath $srcEntJsonPath -RedirectMap $redirectMap `
            -AppDepotDir "base\vehicles\cb2079\trophies" -OutEntJsonPath $patchedTrophyEntJson
        $entExpectedCounts[$tc.EntOutName] = $tCounts
        [void]$expectedDepot.Add($tc.EntRel)
        Write-Host ("  - Patched trophy     .ent: {0,-42} preserved ALL {1} vanilla ({2} redirected -> cb2079 lights)" -f $tc.EntOutName, $tCounts.Vanilla, $redirectMap.Count)
    }

    Write-Host "[5/6] Deserializing CR2W files & packing Edgerunners2079_CarMods.archive + .xl ($($expectedDepot.Count) total files)..."
    if (-not $usePackedMeshes) {
        foreach ($j in $glbJobs) {
            $pj = Join-Path $JsonDir ($j.Name + ".patched.mesh.json")
            Invoke-Wkit -Arguments @("convert", "deserialize", $pj, "-o", $j.OutDir) | Out-Null
            $deser = Join-Path $j.OutDir ($j.Name + ".patched.mesh")
            $final = Join-Path $j.OutDir ($j.Name + ".mesh")
            if (Test-Path -LiteralPath $final) { Remove-Item -LiteralPath $final -Force }
            Move-Item -LiteralPath $deser -Destination $final -Force
        }
    }
    if ($importDecalsFromGlb) {
        foreach ($dj in $decalGlbJobs) {
            $pj = Join-Path $JsonDir ($dj.Name + ".patched.mesh.json")
            Invoke-Wkit -Arguments @("convert", "deserialize", $pj, "-o", $dj.OutDir) | Out-Null
            $deser = Join-Path $dj.OutDir ($dj.Name + ".patched.mesh")
            $final = Join-Path $dj.OutDir ($dj.Name + ".mesh")
            if (Test-Path -LiteralPath $final) { Remove-Item -LiteralPath $final -Force }
            Move-Item -LiteralPath $deser -Destination $final -Force
        }
    }
    if ($importTireSidewallsFromGlb) {
        foreach ($tj in $tireSidewallGlbJobs) {
            $pj = Join-Path $JsonDir ($tj.Name + ".patched.mesh.json")
            Invoke-Wkit -Arguments @("convert", "deserialize", $pj, "-o", $tj.OutDir) | Out-Null
            $deser = Join-Path $tj.OutDir ($tj.Name + ".patched.mesh")
            $final = Join-Path $tj.OutDir ($tj.Name + ".mesh")
            if (Test-Path -LiteralPath $final) { Remove-Item -LiteralPath $final -Force }
            Move-Item -LiteralPath $deser -Destination $final -Force
        }
    }
    Invoke-Wkit -Arguments @("convert", "deserialize", (Join-Path $JsonDir "wheel_07_steelie_raw.patched.mesh.json"), "-o", $StageWheels) | Out-Null
    $deserRawSt = Join-Path $StageWheels "wheel_07_steelie_raw.patched.mesh"
    $finalRawSt = Join-Path $StageWheels "wheel_07_steelie_raw.mesh"
    if (Test-Path -LiteralPath $finalRawSt) { Remove-Item -LiteralPath $finalRawSt -Force }
    Move-Item -LiteralPath $deserRawSt -Destination $finalRawSt -Force
    if ($importSpikeFromGlb) {
        foreach ($sj in $spikeGlbJobs) {
            $pj = Join-Path $JsonDir ($sj.Name + ".patched.mesh.json")
            Invoke-Wkit -Arguments @("convert", "deserialize", $pj, "-o", $sj.OutDir) | Out-Null
            $deser = Join-Path $sj.OutDir ($sj.Name + ".patched.mesh")
            $final = Join-Path $sj.OutDir ($sj.Name + ".mesh")
            if (Test-Path -LiteralPath $final) { Remove-Item -LiteralPath $final -Force }
            Move-Item -LiteralPath $deser -Destination $final -Force
        }
    }
    if ($importAeroFromGlb) {
        foreach ($aj in $aeroGlbJobs) {
            $pj = Join-Path $JsonDir ($aj.Name + ".patched.mesh.json")
            Invoke-Wkit -Arguments @("convert", "deserialize", $pj, "-o", $aj.OutDir) | Out-Null
            $deser = Join-Path $aj.OutDir ($aj.Name + ".patched.mesh")
            $final = Join-Path $aj.OutDir ($aj.Name + ".mesh")
            if (Test-Path -LiteralPath $final) { Remove-Item -LiteralPath $final -Force }
            Move-Item -LiteralPath $deser -Destination $final -Force
        }
    }
    if ($importAeroStylingFromGlb) {
        foreach ($asj in $aeroStylingGlbJobs) {
            $pj = Join-Path $JsonDir ($asj.Name + ".patched.mesh.json")
            Invoke-Wkit -Arguments @("convert", "deserialize", $pj, "-o", $asj.OutDir) | Out-Null
            $deser = Join-Path $asj.OutDir ($asj.Name + ".patched.mesh")
            $final = Join-Path $asj.OutDir ($asj.Name + ".mesh")
            if (Test-Path -LiteralPath $final) { Remove-Item -LiteralPath $final -Force }
            Move-Item -LiteralPath $deser -Destination $final -Force
        }
    }
    Invoke-Wkit -Arguments @("convert", "deserialize", (Join-Path $JsonDir "cb2079_ncpd_roadblock_spike.app.json"), "-o", $StagePolice) | Out-Null
    Invoke-Wkit -Arguments @("convert", "deserialize", $policePatchedEntJson, "-o", $StageEntBase) | Out-Null
    $deserPoliceEnt = Join-Path $StageEntBase "police_hella.patched.ent"
    $finalPoliceEnt = Join-Path $StageEntBase $policeEntOutName
    if (Test-Path -LiteralPath $finalPoliceEnt) { Remove-Item -LiteralPath $finalPoliceEnt -Force }
    Move-Item -LiteralPath $deserPoliceEnt -Destination $finalPoliceEnt -Force
    foreach ($bc in $beaterConfigs) {
        Invoke-Wkit -Arguments @("convert", "deserialize", (Join-Path $JsonDir ($bc.StockAppName + ".app.json")), "-o", $bc.AppStageDir) | Out-Null
        foreach ($as in $bc.Specs) {
            Invoke-Wkit -Arguments @("convert", "deserialize", (Join-Path $JsonDir ($as.Name + ".app.json")), "-o", $bc.AppStageDir) | Out-Null
        }
        Invoke-Wkit -Arguments @("convert", "deserialize", (Join-Path $JsonDir ($bc.Key + ".patched.ent.json")), "-o", $bc.EntStageDir) | Out-Null
        $deserEnt = Join-Path $bc.EntStageDir ($bc.Key + ".patched.ent")
        $finalEnt = Join-Path $bc.EntStageDir $bc.EntOutName
        if (Test-Path -LiteralPath $finalEnt) { Remove-Item -LiteralPath $finalEnt -Force }
        Move-Item -LiteralPath $deserEnt -Destination $finalEnt -Force
    }
    foreach ($tAppName in $trophyAppNamesBuilt) {
        Invoke-Wkit -Arguments @("convert", "deserialize", (Join-Path $JsonDir ($tAppName + ".app.json")), "-o", $StageTrophies) | Out-Null
    }
    foreach ($tc in $trophyEntConfigs) {
        Invoke-Wkit -Arguments @("convert", "deserialize", (Join-Path $JsonDir ($tc.Key + ".patched.ent.json")), "-o", $tc.EntStageDir) | Out-Null
        $deserTEnt = Join-Path $tc.EntStageDir ($tc.Key + ".patched.ent")
        $finalTEnt = Join-Path $tc.EntStageDir $tc.EntOutName
        if (Test-Path -LiteralPath $finalTEnt) { Remove-Item -LiteralPath $finalTEnt -Force }
        Move-Item -LiteralPath $deserTEnt -Destination $finalTEnt -Force
    }

    if (-not (Test-Path -LiteralPath $OutArchiveDir)) { New-Item -ItemType Directory -Path $OutArchiveDir -Force | Out-Null }
    if (Test-Path -LiteralPath $OutArchivePath) { Remove-Item -LiteralPath $OutArchivePath -Force }
    Invoke-Wkit -Arguments @("pack", $StageRoot, "-o", $OutArchiveDir) | Out-Null
    if (-not (Test-Path -LiteralPath $OutArchivePath)) { throw "Failed to produce '$OutArchivePath'." }

    # Write clean ArchiveXL 1.29.0 scope manifest for all 4 beaters + wheels + spinners + ECU laptop
    $xlContent = @"
# Edgerunners 2079 (NFS Most Wanted / Carbon Edition) - Complete 4-Beater Car Visual Mods + Spinners + ECU Laptop
# Packed companion archive: Edgerunners2079_CarMods.archive
# Registered custom appearances (20 total, 5 per beater):
#   Slot 1 (MaiMai): cb2079_maimai_touge_te37, cb2079_maimai_street_ducktail, cb2079_maimai_tuner_gt, cb2079_maimai_cyber_turbo, cb2079_maimai_dub_spinner
#   Slot 2 (Galena): cb2079_galena_rally_groupb, cb2079_galena_tarmac_gt, cb2079_galena_street_mesh, cb2079_galena_cyber_turbo, cb2079_galena_cyber_spinner
#   Slot 3 (Hella):  cb2079_hella_interceptor, cb2079_hella_muscle_wide, cb2079_hella_pursuit_gt, cb2079_hella_cyber_turbo, cb2079_hella_dub_spinner
#   Slot 4 (Hozuki): cb2079_hozuki_rocket_ducktail, cb2079_hozuki_touge_te37, cb2079_hozuki_drift_tuner, cb2079_hozuki_cyber_turbo, cb2079_hozuki_cyber_spinner
resource:
  scope:
    cb2079_props:
      - base\vehicles\cb2079\props\cb2079_ecu_laptop.mesh
      - base\vehicles\cb2079\props\cb2079_spike_strip.mesh
    cb2079_aero:
      - base\vehicles\cb2079\aero\cb2079_splitter_1.mesh
      - base\vehicles\cb2079\aero\cb2079_splitter_2.mesh
      - base\vehicles\cb2079\aero\cb2079_splitter_3.mesh
      - base\vehicles\cb2079\aero\cb2079_splitter_4.mesh
      - base\vehicles\cb2079\aero\cb2079_spoiler_1.mesh
      - base\vehicles\cb2079\aero\cb2079_spoiler_2.mesh
      - base\vehicles\cb2079\aero\cb2079_spoiler_3.mesh
      - base\vehicles\cb2079\aero\cb2079_spoiler_4.mesh
      - base\vehicles\cb2079\aero\cb2079_spoiler_5.mesh
      - base\vehicles\cb2079\aero\cb2079_spoiler_6.mesh
      - base\vehicles\cb2079\aero\cb2079_spoiler_7.mesh
      - base\vehicles\cb2079\aero\cb2079_stack_sleeve.mesh
      - base\vehicles\cb2079\aero\cb2079_stack_wing_1.mesh
      - base\vehicles\cb2079\aero\cb2079_stack_wing_2.mesh
      - base\vehicles\cb2079\aero\cb2079_stack_wing_3.mesh
      - base\vehicles\cb2079\aero\cb2079_stack_wing_4.mesh
      - base\vehicles\cb2079\aero\cb2079_weld_front.mesh
      - base\vehicles\cb2079\aero\cb2079_weld_rear_lip.mesh
      - base\vehicles\cb2079\aero\cb2079_weld_rear_wing.mesh
      - base\vehicles\cb2079\aero\cb2079_weld_rear_clk.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_front_a.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_front_b.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_lip_a.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_lip_b.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_wing_a.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_wing_b.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_tail_1.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_tail_2.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_tail_3.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_cord_panam.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_cord_judy.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_cord_hella.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_cord_maimai.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_cord_galena.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_cord_hozuki.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_cord_javelina.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_cord_rowley.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_cord_generic.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_panam.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_judy.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_hella.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_maimai.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_galena.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_hozuki.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_javelina.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_rowley.mesh
      - base\vehicles\cb2079\aero\cb2079_splitter_5.mesh
      - base\vehicles\cb2079\aero\cb2079_splitter_6.mesh
      - base\vehicles\cb2079\aero\cb2079_splitter_7.mesh
      - base\vehicles\cb2079\aero\cb2079_spoiler_8.mesh
      - base\vehicles\cb2079\aero\cb2079_spoiler_9.mesh
      - base\vehicles\cb2079\aero\cb2079_stack_wing_5.mesh
      - base\vehicles\cb2079\aero\cb2079_weld_plow.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_plow_a.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_plow_b.mesh
      - base\vehicles\cb2079\textures\cb2079_bad_weld_d.xbm
      - base\vehicles\cb2079\textures\cb2079_bad_weld_n.xbm
      - base\vehicles\cb2079\textures\cb2079_bad_weld_r.xbm
      - base\vehicles\cb2079\textures\cb2079_bad_weld_m.xbm
    cb2079_decals:
      - base\vehicles\cb2079\decals\cb2079_decal_01_stripes.mesh
      - base\vehicles\cb2079\decals\cb2079_decal_02_number79.mesh
      - base\vehicles\cb2079\decals\cb2079_decal_03_cyber_emblem.mesh
      - base\vehicles\cb2079\decals\cb2079_decal_04_drift_slash.mesh
    cb2079_wheels:
      - base\vehicles\cb2079\wheels\wheel_01_te37.mesh
      - base\vehicles\cb2079\wheels\wheel_02_mesh.mesh
      - base\vehicles\cb2079\wheels\wheel_03_tuner10.mesh
      - base\vehicles\cb2079\wheels\wheel_04_turbofan.mesh
      - base\vehicles\cb2079\wheels\wheel_05_dub_barrel.mesh
      - base\vehicles\cb2079\wheels\wheel_05_dub_spinner.mesh
      - base\vehicles\cb2079\wheels\wheel_06_cyber_barrel.mesh
      - base\vehicles\cb2079\wheels\wheel_06_cyber_spinner.mesh
      - base\vehicles\cb2079\wheels\wheel_07_steelie.mesh
      - base\vehicles\cb2079\wheels\wheel_07_steelie_raw.mesh
      - base\vehicles\cb2079\wheels\tire_01_ultrathin.mesh
      - base\vehicles\cb2079\wheels\tire_01_ultrathin_shadow.mesh
      - base\vehicles\cb2079\wheels\tire_02_thick.mesh
      - base\vehicles\cb2079\wheels\tire_02_thick_shadow.mesh
      - base\vehicles\cb2079\wheels\tire_03_knobby.mesh
      - base\vehicles\cb2079\wheels\tire_03_knobby_shadow.mesh
    cb2079_maimai_parts:
      - base\vehicles\cb2079\maimai\cb2079_maimai_spoiler_02_gt_wing.mesh
      - base\vehicles\cb2079\maimai\cb2079_maimai_spoiler_01_ducktail.mesh
      - base\vehicles\cb2079\maimai\cb2079_maimai_aero_02_touge_widebody.mesh
    cb2079_galena_parts:
      - base\vehicles\cb2079\galena\cb2079_galena_aero_01_rally_flares.mesh
      - base\vehicles\cb2079\galena\cb2079_galena_spoiler_01_rally_box.mesh
      - base\vehicles\cb2079\galena\cb2079_galena_spoiler_02_gt_wing.mesh
    cb2079_hella_parts:
      - base\vehicles\cb2079\hella\cb2079_hella_aero_01_interceptor.mesh
      - base\vehicles\cb2079\hella\cb2079_hella_aero_03_widebody_muscle.mesh
      - base\vehicles\cb2079\hella\cb2079_hella_spoiler_01_louvers_lip.mesh
      - base\vehicles\cb2079\hella\cb2079_hella_spoiler_02_gt_wing.mesh
    cb2079_hozuki_parts:
      - base\vehicles\cb2079\hozuki\cb2079_hozuki_aero_02_rocket_widebody.mesh
      - base\vehicles\cb2079\hozuki\cb2079_hozuki_spoiler_01_ducktail.mesh
      - base\vehicles\cb2079\hozuki\cb2079_hozuki_spoiler_03_chassis_gt.mesh
    cb2079_beater_appearances:
      - base\vehicles\cb2079\maimai\cb2079_maimai_stock.app
      - base\vehicles\cb2079\maimai\cb2079_maimai_touge_te37.app
      - base\vehicles\cb2079\maimai\cb2079_maimai_street_ducktail.app
      - base\vehicles\cb2079\maimai\cb2079_maimai_tuner_gt.app
      - base\vehicles\cb2079\maimai\cb2079_maimai_cyber_turbo.app
      - base\vehicles\cb2079\maimai\cb2079_maimai_dub_spinner.app
      - base\vehicles\cb2079\galena\cb2079_galena_stock.app
      - base\vehicles\cb2079\galena\cb2079_galena_rally_groupb.app
      - base\vehicles\cb2079\galena\cb2079_galena_tarmac_gt.app
      - base\vehicles\cb2079\galena\cb2079_galena_street_mesh.app
      - base\vehicles\cb2079\galena\cb2079_galena_cyber_turbo.app
      - base\vehicles\cb2079\galena\cb2079_galena_cyber_spinner.app
      - base\vehicles\cb2079\hella\cb2079_hella_stock.app
      - base\vehicles\cb2079\hella\cb2079_hella_interceptor.app
      - base\vehicles\cb2079\hella\cb2079_hella_muscle_wide.app
      - base\vehicles\cb2079\hella\cb2079_hella_pursuit_gt.app
      - base\vehicles\cb2079\hella\cb2079_hella_cyber_turbo.app
      - base\vehicles\cb2079\hella\cb2079_hella_dub_spinner.app
      - base\vehicles\cb2079\hozuki\cb2079_hozuki_stock.app
      - base\vehicles\cb2079\hozuki\cb2079_hozuki_rocket_ducktail.app
      - base\vehicles\cb2079\hozuki\cb2079_hozuki_touge_te37.app
      - base\vehicles\cb2079\hozuki\cb2079_hozuki_drift_tuner.app
      - base\vehicles\cb2079\hozuki\cb2079_hozuki_cyber_turbo.app
      - base\vehicles\cb2079\hozuki\cb2079_hozuki_cyber_spinner.app
    cb2079_police_appearances:
      - base\vehicles\cb2079\police\cb2079_ncpd_roadblock_spike.app
    cb2079_trophy_appearances:
      - base\vehicles\cb2079\trophies\cb2079_trophy_app_type66_rowley.app
      - base\vehicles\cb2079\trophies\cb2079_trophy_app_type66_falco.app
      - base\vehicles\cb2079\trophies\cb2079_trophy_app_shion_david.app
      - base\vehicles\cb2079\trophies\cb2079_trophy_app_shion_kiwi.app
      - base\vehicles\cb2079\trophies\cb2079_trophy_app_alvarado_ozob.app
      - base\vehicles\cb2079\trophies\cb2079_trophy_app_type66_rebecca.app
      - base\vehicles\cb2079\trophies\cb2079_trophy_app_type66_javelina.app
      - base\vehicles\cb2079\trophies\cb2079_trophy_app_semimaru_lucy.app
      - base\vehicles\cb2079\trophies\cb2079_trophy_app_r7_meredith.app
      - base\vehicles\cb2079\trophies\cb2079_trophy_app_caliburn_hanako.app
      - base\vehicles\cb2079\trophies\cb2079_trophy_app_caliburn_hanako_cust.app
      - base\vehicles\cb2079\trophies\cb2079_trophy_app_outlaw_yorinobu.app
localization:
  onscreens:
    en-us:
      - edgerunners2079\localization\en-us\onscreens.json
"@
    [System.IO.File]::WriteAllText($OutXlPath, $xlContent, (New-Object System.Text.UTF8Encoding($false)))

    Write-Host "[6/6] Running WolvenKit round-trip unpack + CR2W Patch 2.51 validation across all $($expectedDepot.Count) files..."
    $listOut = Invoke-Wkit -Arguments @("archiveinfo", $OutArchivePath, "-l")
    foreach ($dp in $expectedDepot) {
        if ($listOut -notmatch [regex]::Escape($dp)) { throw "Round-trip missing '$dp' in archive." }
    }

    Invoke-Wkit -Arguments @("unbundle", $OutArchivePath, "-o", $RtExtract) | Out-Null
    $rtFiles = @(Get-ChildItem -Path $RtExtract -Recurse -File | Sort-Object Name)
    if ($rtFiles.Count -ne $expectedDepot.Count) {
        throw "Round-trip file count mismatch: expected $($expectedDepot.Count), got $($rtFiles.Count)."
    }

    foreach ($rf in $rtFiles) {
        Invoke-Wkit -Arguments @("convert", "serialize", $rf.FullName, "-o", $RtJson) | Out-Null
        $rjPath = Join-Path $RtJson ($rf.Name + ".json")
        if (-not (Test-Path -LiteralPath $rjPath)) { throw "Round-trip serialize failed for '$($rf.Name)'." }
        $rraw = Get-Content -LiteralPath $rjPath -Raw -Encoding UTF8
        $ro = $rraw | ConvertFrom-Json

        if ($rf.Extension -eq ".mesh") {
            $rc = $ro.Data.RootChunk
            $plLoc = @($rc.preloadLocalMaterialInstances).Count
            $plExt = @($rc.preloadExternalMaterials).Count
            if ($plLoc -ne 0 -or $plExt -ne 0) {
                throw "CRASH GUARD FAIL on $($rf.Name): preloadLocalMaterialInstances=$plLoc preloadExternalMaterials=$plExt."
            }
            if ($rraw -match 'base\\+materials\\+metal_base\.remt') {
                throw "SHADER GUARD FAIL on $($rf.Name): invalid base\materials\metal_base.remt (must be engine\materials\metal_base.remt)."
            }
            Write-Host ("  [PASS .mesh] {0,-44} size={1,7:N0} B  preload=0  mats={2}" -f $rf.Name, $rf.Length, @($rc.localMaterialBuffer.materials).Count)
        } elseif ($rf.Extension -eq ".xbm") {
            $rcType = [string]$ro.Data.RootChunk.'$type'
            if ($rcType -ne "CBitmapTexture") {
                throw "XBM GUARD FAIL on $($rf.Name): expected CBitmapTexture, got '$rcType'."
            }
            Write-Host ("  [PASS .xbm ] {0,-44} size={1,7:N0} B  type={2}" -f $rf.Name, $rf.Length, $rcType)
        } elseif ($rf.Extension -eq ".app") {
            $ad = $ro.Data.RootChunk.appearances[0].Data
            $comps = @($ad.components)
            $chunks = @($ad.compiledData.Data.Chunks)
            if ($comps.Count -ne $chunks.Count -or $comps.Count -lt 10) {
                throw "App component/chunk mismatch in $($rf.Name): $($comps.Count) vs $($chunks.Count)."
            }
            if ($rraw -match "entAppearanceProxyMeshComponent") {
                throw "Proxy z-fight guard fail: $($rf.Name) still contains entAppearanceProxyMeshComponent."
            }
            if ($rf.Name -eq "cb2079_ncpd_roadblock_spike.app") {
                $foundStrips = New-Object 'System.Collections.Generic.HashSet[string]'
                $foundSpikeLights = New-Object 'System.Collections.Generic.HashSet[string]'
                foreach ($chk in $chunks) {
                    $cn = if ($null -ne $chk.PSObject.Properties["name"] -and $null -ne $chk.name) { [string]$chk.name.'$value' } else { "" }
                    if ($cn -in @("cb2079_spike_strip_f", "cb2079_spike_strip_b")) {
                        if ([int]$chk.isEnabled -ne 0) { throw "Spike strip $cn must be isEnabled=0 in $($rf.Name)." }
                        if ([string]$chk.LODMode -ne "AlwaysVisible" -or [int]$chk.forceLODLevel -ne 0 -or [int]$chk.autoHideDistance -lt 80) {
                            throw "LOD guard fail on $($rf.Name)::$cn"
                        }
                        [void]$foundStrips.Add($cn)
                    }
                    if ($cn -in @("cb2079_spike_light_f", "cb2079_spike_light_b")) {
                        if ([int]$chk.isEnabled -ne 0 -or [int]$chk.emissiveOnly -ne 0 -or [int]$chk.turnOnByDefault -ne 0 -or [string]$chk.lightType -ne "Default") {
                            throw "Spike light guard fail on $($rf.Name)::$cn"
                        }
                        [void]$foundSpikeLights.Add($cn)
                    }
                }
                if ($foundStrips.Count -ne 2 -or $foundSpikeLights.Count -ne 2) {
                    throw "Police spike app $($rf.Name) missing components (strips=$($foundStrips.Count)/2, lights=$($foundSpikeLights.Count)/2)."
                }
                Write-Host ("  [PASS .app ] {0,-44} comps={1,3} proxyStripped=true spikeStrips=2/2(off) spikeLights=2/2(off,Default) LOD0=AlwaysVisible" -f $rf.Name, $comps.Count)
                continue
            }
            if ($rf.Name -like "cb2079_trophy_app_*.app") {
                $hasEcuT = $false
                $foundLightsT = New-Object 'System.Collections.Generic.HashSet[string]'
                $expectedLightsT = @("cb2079_underglow_l", "cb2079_underglow_r", "cb2079_underglow_f", "cb2079_underglow_b", "cb2079_nos_light", "cb2079_nos_purge_light")
                foreach ($chk in $chunks) {
                    $cn = if ($null -ne $chk.PSObject.Properties["name"] -and $null -ne $chk.name) { [string]$chk.name.'$value' } else { "" }
                    if ($cn -match '_widebody|_rally_flares|_interceptor') {
                        throw "Zero-flare guard fail on $($rf.Name)::$cn"
                    }
                    if ($cn -eq "cb2079_ecu_laptop") { $hasEcuT = $true }
                    if ($cn -in $expectedLightsT) { [void]$foundLightsT.Add($cn) }
                }
                if ($hasEcuT -or $foundLightsT.Count -ne 0) {
                    throw "Trophy app $($rf.Name) must deduplicate ecu/lights (ecu=$hasEcuT, lights=$($foundLightsT.Count)/0; AllCars injects them)."
                }
                Write-Host ("  [PASS .app ] {0,-44} comps={1,3} proxyStripped=true ecu=0 lights=0 (deduped for AllCars)" -f $rf.Name, $comps.Count)
                continue
            }
            $hasEcu = $false
            $foundSpinners = New-Object 'System.Collections.Generic.HashSet[string]'
            $foundDecals = New-Object 'System.Collections.Generic.HashSet[string]'
            $foundScaledWheels = New-Object 'System.Collections.Generic.HashSet[string]'
            $foundScaledTires = New-Object 'System.Collections.Generic.HashSet[string]'
            $foundTsw = New-Object 'System.Collections.Generic.HashSet[string]'
            $foundRims = New-Object 'System.Collections.Generic.HashSet[string]'
            $foundLights = New-Object 'System.Collections.Generic.HashSet[string]'
            $expectedLights = @("cb2079_underglow_l", "cb2079_underglow_r", "cb2079_underglow_f", "cb2079_underglow_b", "cb2079_nos_light", "cb2079_nos_purge_light")
            foreach ($chk in $chunks) {
                $cn = if ($null -ne $chk.PSObject.Properties["name"] -and $null -ne $chk.name) { [string]$chk.name.'$value' } else { "" }
                $chkType = [string]$chk.'$type'
                if ($cn -match '_widebody|_rally_flares|_interceptor') {
                    throw "Zero-flare guard fail on $($rf.Name)::$cn"
                }
                if ($cn -eq "cb2079_ecu_laptop") {
                    $hasEcu = $true
                    if ([int]$chk.isEnabled -ne 0) { throw "ECU laptop must be isEnabled=0 by default in $($rf.Name)." }
                }
                if ($cn -match '^cb2079_spinner_(5|6)_(sm|std|lg)_(fl|fr|bl|br)$') {
                    if ([int]$chk.isEnabled -ne 0) { throw "Orthogonal spinner $cn must be isEnabled=0 in $($rf.Name)." }
                    [void]$foundSpinners.Add($cn)
                }
                if ($cn -match '^cb2079_decal_[1-4]_(sm|md|lg)$') {
                    if ([int]$chk.isEnabled -ne 0) { throw "Decal component $cn must be isEnabled=0 in $($rf.Name)." }
                    [void]$foundDecals.Add($cn)
                }
                if ($cn -match '^cb2079_wheel_(sm|lg)_(fl|fr|bl|br)$') {
                    if ([int]$chk.isEnabled -ne 0) { throw "Scaled wheel $cn must be isEnabled=0 in $($rf.Name)." }
                    [void]$foundScaledWheels.Add($cn)
                }
                if ($cn -match '^cb2079_tire_(sm|lg)_(fl|fr|bl|br)$') {
                    if ([int]$chk.isEnabled -ne 0) { throw "Scaled tire $cn must be isEnabled=0 in $($rf.Name)." }
                    [void]$foundScaledTires.Add($cn)
                }
                if ($cn -match '^cb2079_tsw_(thin|thick|knob)_(sm|std|lg)_(fl|fr|bl|br)$') {
                    if ([int]$chk.isEnabled -ne 0) { throw "Tire sidewall $cn must be isEnabled=0 in $($rf.Name)." }
                    [void]$foundTsw.Add($cn)
                }
                if ($cn -match '^cb2079_rim_[1-8]_(sm|std|lg)_(fl|fr|bl|br)$') {
                    if ([int]$chk.isEnabled -ne 0) { throw "Wheel style $cn must be isEnabled=0 in $($rf.Name)." }
                    [void]$foundRims.Add($cn)
                }
                if ($cn -in $expectedLights) {
                    if ([int]$chk.isEnabled -ne 0 -or [double]$chk.intensity -ne 0.0 -or [int]$chk.emissiveOnly -ne 0 -or [int]$chk.turnOnByDefault -ne 0 -or [string]$chk.lightType -ne "Default") {
                        throw "Light guard fail on $($rf.Name)::${cn} (isEnabled=$($chk.isEnabled) intensity=$($chk.intensity) emissiveOnly=$($chk.emissiveOnly) turnOnByDefault=$($chk.turnOnByDefault) lightType=$($chk.lightType))."
                    }
                    [void]$foundLights.Add($cn)
                }
                if ($chkType -notmatch 'LightComponent' -and $cn -match "^cb2079_") {
                    if ([string]$chk.LODMode -ne "AlwaysVisible" -or [int]$chk.forceLODLevel -ne 0 -or [int]$chk.autoHideDistance -lt 80) {
                        throw "LOD guard fail on $($rf.Name)::$cn"
                    }
                }
            }
            if (-not $hasEcu) { throw "Missing cb2079_ecu_laptop component in $($rf.Name)." }
            if ($foundLights.Count -ne 6) {
                throw "Light guard fail on $($rf.Name): expected 6 cb2079_* lights, found $($foundLights.Count)/6."
            }
            if ($foundDecals.Count -ne 12) {
                throw "Decal guard fail on $($rf.Name): expected 12 cb2079_decal_* components, found $($foundDecals.Count)/12."
            }
            if ($foundScaledWheels.Count -ne 8 -or $foundScaledTires.Count -ne 8) {
                throw "Wheel-size guard fail on $($rf.Name): expected 8 scaled wheels & 8 scaled tires, found $($foundScaledWheels.Count)/8 & $($foundScaledTires.Count)/8."
            }
            if ($foundTsw.Count -ne 12) {
                throw "Tire-sidewall guard fail on $($rf.Name): expected 12 orthogonal cb2079_tsw_* components, found $($foundTsw.Count)/12."
            }
            if ($foundRims.Count -ne 32) {
                throw "Wheel-style guard fail on $($rf.Name): expected 32 orthogonal cb2079_rim_* components, found $($foundRims.Count)/32."
            }
            if ($foundSpinners.Count -ne 8) {
                throw "Spinner guard fail on $($rf.Name): expected 8 orthogonal cb2079_spinner_* components, found $($foundSpinners.Count)/8."
            }
            if ($comps.Count -gt 235) {
                throw "Component count guard fail on $($rf.Name): $($comps.Count) > 235 (Patch 2.51 0x181043A 256-comp stack limit)."
            }
            Write-Host ("  [PASS .app ] {0,-44} comps={1,3} proxyStripped=true ecuLaptop=off lights=6/6(off,Default) decals=12/12 wsize=8+8 tsw=12 rims=32 spinners=8 LOD0=AlwaysVisible" -f $rf.Name, $comps.Count)
        } elseif ($rf.Extension -eq ".ent") {
            $entApps = @($ro.Data.RootChunk.appearances)
            $eaCount = $entApps.Count
            $expC = $entExpectedCounts[$rf.Name]
            if ($eaCount -ne $expC.Total) {
                throw "Ent appearance count mismatch in $($rf.Name): expected $($expC.Total), got $eaCount."
            }
            if ($expC.ContainsKey("IsTrophy") -and $expC.IsTrophy) {
                foreach ($k in $expC.RedirectMap.Keys) {
                    $tTarget = [string]$expC.RedirectMap[$k]
                    $tEntry = @($entApps) | Where-Object { [string]$_.name.'$value' -eq $k } | Select-Object -First 1
                    if ($null -eq $tEntry) { throw "Trophy ent $($rf.Name) missing appearance '$k'." }
                    $expRes = "$($expC.AppDepotDir)\$tTarget.app"
                    if ([string]$tEntry.appearanceName.'$value' -ne $tTarget -or [string]$tEntry.appearanceResource.DepotPath.'$value' -ne $expRes) {
                        throw "Trophy ent $($rf.Name) redirect mismatch for '$k'."
                    }
                }
                Write-Host ("  [PASS .ent ] {0,-44} appearances={1} (ALL {2} vanilla preserved, {3} redirected -> lights)" -f $rf.Name, $eaCount, $expC.Vanilla, $expC.RedirectMap.Count)
            } elseif ([string]::IsNullOrWhiteSpace($expC.StockApp)) {
                $vanEntry = @($entApps) | Where-Object { [string]$_.name.'$value' -eq $expC.PlayerApp } | Select-Object -First 1
                if ($null -eq $vanEntry) {
                    throw "Ent $($rf.Name) missing preserved vanilla appearance '$($expC.PlayerApp)'."
                }
                $customEntry = @($entApps) | Where-Object { [string]$_.name.'$value' -eq "cb2079_ncpd_roadblock_spike" } | Select-Object -First 1
                if ($null -eq $customEntry) {
                    throw "Ent $($rf.Name) missing custom appearance 'cb2079_ncpd_roadblock_spike'."
                }
                Write-Host ("  [PASS .ent ] {0,-44} appearances={1} ({2} vanilla intact + {3} cb2079)" -f $rf.Name, $eaCount, $expC.Vanilla, ($expC.Total - $expC.Vanilla))
            } else {
                $plEntry = @($entApps) | Where-Object { [string]$_.name.'$value' -eq $expC.PlayerApp } | Select-Object -First 1
                if ($null -eq $plEntry) {
                    throw "Ent $($rf.Name) missing redirected player appearance '$($expC.PlayerApp)'."
                }
                if ([string]$plEntry.appearanceName.'$value' -ne $expC.StockApp -or [string]$plEntry.appearanceResource.DepotPath.'$value' -ne $expC.StockAppDepot) {
                    throw "Ent $($rf.Name) player_01 redirect mismatch: got app='$($plEntry.appearanceName.'$value')' res='$($plEntry.appearanceResource.DepotPath.'$value')', expected '$($expC.StockApp)' / '$($expC.StockAppDepot)'."
                }
                Write-Host ("  [PASS .ent ] {0,-44} appearances={1} ({2} vanilla [player_01->{4}] + {3} cb2079)" -f $rf.Name, $eaCount, $expC.Vanilla, ($expC.Total - $expC.Vanilla), $expC.StockApp)
            }
        }
    }

    $archSize = (Get-Item -LiteralPath $OutArchivePath).Length
    Write-Host ("[PASS] Built & round-trip verified '{0}' ({1:N0} bytes, {2}/{2} CR2W files valid)." -f $OutArchivePath, $archSize, $expectedDepot.Count) -ForegroundColor Green
} finally {
    $env:DOTNET_ROOT = $prevDotnetRoot
    if (Test-Path -LiteralPath $BuildWork) {
        Remove-Item -LiteralPath $BuildWork -Recurse -Force -ErrorAction SilentlyContinue
    }
}
