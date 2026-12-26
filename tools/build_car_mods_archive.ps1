param(
    [string]$GameDir = "C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077",
    [string]$WkitCli = "",
    [string]$WorkDir = ""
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
$DonorsDir = Join-Path $WorkDir "donors"
$RunId = "{0}_{1}" -f $PID, ([Guid]::NewGuid().ToString("N").Substring(0, 8))
$BuildWork = Join-Path $env:TEMP ("cb2079_carmods_build_" + $RunId)
$OutArchiveDir = Join-Path $RepoRoot "archive\pc\mod"
$OutArchivePath = Join-Path $OutArchiveDir "Edgerunners2079_CarMods.archive"
$OutXlPath = Join-Path $OutArchiveDir "Edgerunners2079_CarMods.xl"
$BaseAppArchive = Join-Path $GameDir "archive\pc\content\basegame_4_appearance.archive"

if (-not (Test-Path -LiteralPath $BaseAppArchive)) {
    throw "Missing game archive '$BaseAppArchive'."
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

function New-MetalBaseMat {
    param(
        [double]$R, [double]$G, [double]$B,
        [double]$Metallic = 0.0,
        [double]$Roughness = 0.45,
        [int[]]$EmissiveColor = $null,
        [double]$EmissiveEV = 0.0
    )
    $vals = New-Object System.Collections.ArrayList
    [void]$vals.Add([ordered]@{
        '$type' = "Vector4"
        BaseColorScale = [ordered]@{ '$type' = "Vector4"; W = 1.0; X = $R; Y = $G; Z = $B }
    })
    [void]$vals.Add([ordered]@{ '$type' = "Float"; MetalnessScale = $Metallic })
    [void]$vals.Add([ordered]@{ '$type' = "Float"; RoughnessScale = $Roughness })
    if ($null -ne $EmissiveColor -and $EmissiveColor.Count -eq 3 -and $EmissiveEV -gt 0.0) {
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
            DepotPath = [ordered]@{ '$type' = "ResourcePath"; '$storage' = "string"; '$value' = "base\materials\metal_base.remt" }
            Flags = "Default"
        }
        cookingPlatform = "PLATFORM_None"
        enableMask = 0
        metadata = $null
        resourceVersion = 4
        values = @($vals)
    }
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
        [int]$IsEnabled = 1
    )
    $c = Deep-Clone $TemplateComp
    $ch = Deep-Clone $TemplateChunk
    foreach ($o in @($c, $ch)) {
        $o.name.'$value' = $CompName
        $o.id = $Cruid
        $o.isEnabled = $IsEnabled
        $o.mesh.DepotPath.'$value' = $MeshPath
        $o.mesh.DepotPath.'$storage' = "string"
        $o.meshAppearance.'$value' = $MeshApp
        $o.chunkMask = "18446744073709551615"
        $o.visualScale.X = 1
        $o.visualScale.Y = 1
        $o.visualScale.Z = 1
        $o.localTransform.Position.x.Bits = 0
        $o.localTransform.Position.y.Bits = 0
        $o.localTransform.Position.z.Bits = 0
        $o.localTransform.Orientation.i = 0
        $o.localTransform.Orientation.j = 0
        $o.localTransform.Orientation.k = 0
        $o.localTransform.Orientation.r = 1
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

function Build-MaiMaiCustomAppJson {
    param(
        $FullAppObj,
        [string]$TargetAppName,
        [string]$OutAppJsonPath,
        [string]$WheelMeshDepot,
        [bool]$WidebodyTrack,
        [object[]]$CustomParts
    )
    $appObj = Deep-Clone $FullAppObj
    $srcPlayer = @($appObj.Data.RootChunk.appearances) | Where-Object { [string]$_.Data.name.'$value' -eq "player_01" } | Select-Object -First 1
    if ($null -eq $srcPlayer) { throw "Could not locate 'player_01' appearance in makigai_maimai__basic.app." }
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
    $wheelTemplateComp = $null
    $wheelTemplateChunk = $null
    $vcIdx = -1

    # Widebody flush spacer: local X = +0.048m (Bits=6291) vs stock +0.090m (Bits=11796) -> +42mm track per side inside +65mm flares!
    $wheelPosBits = if ($WidebodyTrack) { 6291 } else { 11796 }

    for ($i = 0; $i -lt $origComps.Count; $i++) {
        $c = $origComps[$i]
        $ch = $origChunks[$i]
        $ctype = [string]$c.'$type'
        $cname = if ($null -ne $c.PSObject.Properties["name"] -and $null -ne $c.name) { [string]$c.name.'$value' } else { "" }

        # CRITICAL PATCH 2.51 GUARD: Strip AppearanceProxyMesh so baked proxy shell NEVER z-fights with widebody/spoilers!
        if ($ctype -eq "entAppearanceProxyMeshComponent" -or $cname -eq "AppearanceProxyMesh") {
            continue
        }

        if ($null -eq $wheelTemplateComp -and $ctype -eq "entMeshComponent" -and $cname -eq "wheel_fl_02") {
            $wheelTemplateComp = Deep-Clone $c
            $wheelTemplateChunk = Deep-Clone $ch
        }

        # Swap all 4 player_01 wheels to the chosen reusable NFS wheel mesh!
        if ($cname -in @("wheel_fl_02", "wheel_fr_02", "wheel_bl_02", "wheel_br_02")) {
            foreach ($o in @($c, $ch)) {
                $o.mesh.DepotPath.'$value' = $WheelMeshDepot
                $o.mesh.DepotPath.'$storage' = "string"
                $o.meshAppearance.'$value' = "default"
                $o.localTransform.Position.x.Bits = $wheelPosBits
            }
            Set-MeshVisProps -Comp $c -Chunk $ch -AutoHideDistance 120 -LODMode "AlwaysVisible" -ForceLODLevel 0
        }
        # Match tire X offset to wheel track spacer when widebody track is enabled!
        if ($WidebodyTrack -and $cname -in @("tire_01_fl_a", "tire_01_fr_a", "tire_01_bl_a", "tire_01_br_a")) {
            foreach ($o in @($c, $ch)) {
                $o.localTransform.Position.x.Bits = $wheelPosBits
            }
        }

        $idxNew = $keptComps.Add($c)
        [void]$keptChunks.Add($ch)
        if ($ctype -eq "entVisualControllerComponent") { $vcIdx = $idxNew }
    }

    if ($null -eq $wheelTemplateComp) { throw "[$TargetAppName] Missing wheel_fl_02 entMeshComponent template." }

    foreach ($p in $CustomParts) {
        $pair = New-ClonedCarPartPair -TemplateComp $wheelTemplateComp -TemplateChunk $wheelTemplateChunk `
            -CompName $p.Name -MeshPath $p.Mesh -MeshApp $p.App -SlotName $p.Slot `
            -Cruid $p.Cruid -NextHandleId ([ref]$nextHid) -IsEnabled $p.Enabled
        [void]$keptComps.Add($pair[0])
        [void]$keptChunks.Add($pair[1])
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
        if (-not $seenCruids.Add($cid)) { throw "[$TargetAppName] Duplicate CRUID '$cid' at index $i." }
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

try {
    Write-Host "=== Building archive/pc/mod/Edgerunners2079_CarMods.archive (Pilot v1) ==="
    if (Test-Path -LiteralPath $BuildWork) { Remove-Item -LiteralPath $BuildWork -Recurse -Force }
    $TplDir = Join-Path $BuildWork "templates"
    $ImportDir = Join-Path $BuildWork "import"
    $JsonDir = Join-Path $BuildWork "json"
    $StageRoot = Join-Path $BuildWork "Edgerunners2079_CarMods"
    $StageWheels = Join-Path $StageRoot "base\vehicles\cb2079\wheels"
    $StageMaiMai = Join-Path $StageRoot "base\vehicles\cb2079\maimai"
    $StageEntDir = Join-Path $StageRoot "base\vehicles\standard"
    $RtExtract = Join-Path $BuildWork "rt_extract"
    $RtJson = Join-Path $BuildWork "rt_json"

    New-Item -ItemType Directory -Path $TplDir, $ImportDir, $JsonDir, $StageWheels, $StageMaiMai, $StageEntDir, $RtExtract, $RtJson -Force | Out-Null

    Write-Host "[1/6] Extracting read-only vanilla MaiMai & Quartz templates from <GameDir>..."
    $tplRx = '(vehicles\\appearances\\standard\\makigai_maimai__basic\.app|v_standard2_makigai_maimai_01_basic_01\.ent|v_standard2_makigai_maimai__ext01_(body_01|spoiler_gt_01)\.mesh|v_standard2_archer_quartz__ext01_wheel_fl_02\.mesh)$'
    Invoke-Wkit -Arguments @("unbundle", $BaseAppArchive, "-o", $TplDir, "-r", $tplRx) | Out-Null

    $TplEnt     = Join-Path $TplDir "base\vehicles\standard\v_standard2_makigai_maimai_01_basic_01.ent"
    $TplApp     = Join-Path $TplDir "base\vehicles\appearances\standard\makigai_maimai__basic.app"
    $TplBody    = Join-Path $TplDir "base\vehicles\standard\v_standard2_makigai_maimai\entities\meshes\v_standard2_makigai_maimai__ext01_body_01.mesh"
    $TplSpoiler = Join-Path $TplDir "base\vehicles\standard\v_standard2_makigai_maimai\entities\meshes\v_standard2_makigai_maimai__ext01_spoiler_gt_01.mesh"
    $TplWheel   = Join-Path $TplDir "base\vehicles\standard\v_standard2_archer_quartz\entities\meshes\v_standard2_archer_quartz__ext01_wheel_fl_02.mesh"

    foreach ($req in @($TplEnt, $TplApp, $TplBody, $TplSpoiler, $TplWheel)) {
        if (-not (Test-Path -LiteralPath $req)) { throw "Missing extracted template '$req'." }
    }

    Write-Host "[2/6] Importing 7 Blender pilot GLBs into CR2W .mesh via WolvenKit.CLI import -k (no -gp)..."
    $glbJobs = @(
        @{ Name = "wheel_01_te37";                         Tpl = $TplWheel;   OutDir = $StageWheels },
        @{ Name = "wheel_02_mesh";                         Tpl = $TplWheel;   OutDir = $StageWheels },
        @{ Name = "wheel_03_tuner10";                      Tpl = $TplWheel;   OutDir = $StageWheels },
        @{ Name = "wheel_04_turbofan";                     Tpl = $TplWheel;   OutDir = $StageWheels },
        @{ Name = "cb2079_maimai_spoiler_02_gt_wing";      Tpl = $TplSpoiler; OutDir = $StageMaiMai },
        @{ Name = "cb2079_maimai_spoiler_01_ducktail";     Tpl = $TplSpoiler; OutDir = $StageMaiMai },
        @{ Name = "cb2079_maimai_aero_02_touge_widebody";  Tpl = $TplSpoiler; OutDir = $StageMaiMai }
    )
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

    Write-Host "[3/6] Serializing vanilla MaiMai .ent, .app, and body_01.mesh (for CrystalCoat paint material)..."
    foreach ($f in @($TplEnt, $TplApp, $TplBody)) {
        Invoke-Wkit -Arguments @("convert", "serialize", $f, "-o", $JsonDir) | Out-Null
    }

    # Extract exact CrystalCoat-compatible urban_04 car paint material from vanilla MaiMai body_01.mesh!
    $bodyObj = Get-Content -LiteralPath (Join-Path $JsonDir "v_standard2_makigai_maimai__ext01_body_01.mesh.json") -Raw -Encoding UTF8 | ConvertFrom-Json
    $urbanMe = @($bodyObj.Data.RootChunk.materialEntries) | Where-Object { [string]$_.name.'$value' -eq "urban_04" -and [int]$_.isLocalInstance -eq 1 } | Select-Object -First 1
    if ($null -eq $urbanMe) { throw "Could not locate local materialEntry 'urban_04' in MaiMai body_01.mesh." }
    $matMaiMaiPaint = Deep-Clone $bodyObj.Data.RootChunk.localMaterialBuffer.materials[[int]$urbanMe.index]

    Write-Host "[4/6] Patching CR2W materials (with preloadLocalMaterialInstances=@() crash guard) & building 4 MaiMai .app presets..."
    $matCarbon = New-MetalBaseMat -R 0.028 -G 0.030 -B 0.036 -Metallic 0.15 -Roughness 0.40
    $matBillet = New-MetalBaseMat -R 0.160 -G 0.170 -B 0.200 -Metallic 0.88 -Roughness 0.26
    $matTi     = New-MetalBaseMat -R 0.580 -G 0.600 -B 0.640 -Metallic 0.92 -Roughness 0.22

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
            (New-MetalBaseMat -R 0.020 -G 0.880 -B 0.980 -Metallic 0.10 -Roughness 0.18 -EmissiveColor @(10, 235, 255) -EmissiveEV 2.8)
        )

    # 3 MaiMai Aero & Spoiler Meshes (painted parts share donor CrystalCoat urban_04 material!)
    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "cb2079_maimai_spoiler_02_gt_wing.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "cb2079_maimai_spoiler_02_gt_wing.patched.mesh.json") `
        -AppearanceName "default" -SlotNames @("gt_wing_carbon", "gt_wing_uprights") -Materials @($matCarbon, $matBillet)

    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "cb2079_maimai_spoiler_01_ducktail.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "cb2079_maimai_spoiler_01_ducktail.patched.mesh.json") `
        -AppearanceName "urban_04" -SlotNames @("urban_04", "ducktail_carbon") -Materials @((Deep-Clone $matMaiMaiPaint), $matCarbon)

    Build-CustomStaticMeshJson -SourceMeshJsonPath (Join-Path $JsonDir "cb2079_maimai_aero_02_touge_widebody.mesh.json") -OutMeshJsonPath (Join-Path $JsonDir "cb2079_maimai_aero_02_touge_widebody.patched.mesh.json") `
        -AppearanceName "urban_04" -SlotNames @("urban_04", "widebody_carbon", "widebody_titanium") -Materials @((Deep-Clone $matMaiMaiPaint), $matCarbon, $matTi)

    # Build 4 standalone custom MaiMai .app presets (zero AppearanceProxyMesh, AlwaysVisible LOD0)
    $fullAppObj = Get-Content -LiteralPath (Join-Path $JsonDir "makigai_maimai__basic.app.json") -Raw -Encoding UTF8 | ConvertFrom-Json
    $appSpecs = @(
        @{
            Name = "cb2079_maimai_touge_te37"
            Wheel = "base\vehicles\cb2079\wheels\wheel_01_te37.mesh"
            Wide = $true
            Parts = @(
                @{ Name = "cb2079_maimai_aero_02_touge_widebody"; Mesh = "base\vehicles\cb2079\maimai\cb2079_maimai_aero_02_touge_widebody.mesh"; App = "urban_04"; Slot = "Base"; Cruid = "920790000000001001"; Enabled = 1 },
                @{ Name = "cb2079_maimai_spoiler_02_gt_wing";     Mesh = "base\vehicles\cb2079\maimai\cb2079_maimai_spoiler_02_gt_wing.mesh";     App = "default";  Slot = "Base"; Cruid = "920790000000001002"; Enabled = 1 },
                @{ Name = "cb2079_maimai_spoiler_01_ducktail";    Mesh = "base\vehicles\cb2079\maimai\cb2079_maimai_spoiler_01_ducktail.mesh";    App = "urban_04"; Slot = "Base"; Cruid = "920790000000001003"; Enabled = 0 }
            )
        },
        @{
            Name = "cb2079_maimai_street_ducktail"
            Wheel = "base\vehicles\cb2079\wheels\wheel_02_mesh.mesh"
            Wide = $false
            Parts = @(
                @{ Name = "cb2079_maimai_spoiler_01_ducktail";    Mesh = "base\vehicles\cb2079\maimai\cb2079_maimai_spoiler_01_ducktail.mesh";    App = "urban_04"; Slot = "Base"; Cruid = "920790000000001101"; Enabled = 1 }
            )
        },
        @{
            Name = "cb2079_maimai_tuner_gt"
            Wheel = "base\vehicles\cb2079\wheels\wheel_03_tuner10.mesh"
            Wide = $true
            Parts = @(
                @{ Name = "cb2079_maimai_aero_02_touge_widebody"; Mesh = "base\vehicles\cb2079\maimai\cb2079_maimai_aero_02_touge_widebody.mesh"; App = "urban_04"; Slot = "Base"; Cruid = "920790000000001201"; Enabled = 1 },
                @{ Name = "cb2079_maimai_spoiler_02_gt_wing";     Mesh = "base\vehicles\cb2079\maimai\cb2079_maimai_spoiler_02_gt_wing.mesh";     App = "default";  Slot = "Base"; Cruid = "920790000000001202"; Enabled = 1 }
            )
        },
        @{
            Name = "cb2079_maimai_cyber_turbo"
            Wheel = "base\vehicles\cb2079\wheels\wheel_04_turbofan.mesh"
            Wide = $true
            Parts = @(
                @{ Name = "cb2079_maimai_aero_02_touge_widebody"; Mesh = "base\vehicles\cb2079\maimai\cb2079_maimai_aero_02_touge_widebody.mesh"; App = "urban_04"; Slot = "Base"; Cruid = "920790000000001301"; Enabled = 1 },
                @{ Name = "cb2079_maimai_spoiler_02_gt_wing";     Mesh = "base\vehicles\cb2079\maimai\cb2079_maimai_spoiler_02_gt_wing.mesh";     App = "default";  Slot = "Base"; Cruid = "920790000000001302"; Enabled = 1 }
            )
        }
    )

    foreach ($as in $appSpecs) {
        Build-MaiMaiCustomAppJson -FullAppObj $fullAppObj -TargetAppName $as.Name `
            -OutAppJsonPath (Join-Path $JsonDir ($as.Name + ".app.json")) `
            -WheelMeshDepot $as.Wheel -WidebodyTrack $as.Wide -CustomParts $as.Parts
    }

    # Patch MaiMai .ent preserving ALL vanilla appearances + appending our 4 custom appearances!
    $entObj = Get-Content -LiteralPath (Join-Path $JsonDir "v_standard2_makigai_maimai_01_basic_01.ent.json") -Raw -Encoding UTF8 | ConvertFrom-Json
    $origEntApps = @($entObj.Data.RootChunk.appearances)
    $vanillaCount = $origEntApps.Count
    $templateEntApp = @($origEntApps) | Where-Object { [string]$_.name.'$value' -eq "makigai_maimai__basic_player_01" } | Select-Object -First 1
    if ($null -eq $templateEntApp) { throw "Could not find makigai_maimai__basic_player_01 in MaiMai .ent." }

    $newEntApps = New-Object System.Collections.ArrayList
    foreach ($ea in $origEntApps) { [void]$newEntApps.Add($ea) }
    foreach ($as in $appSpecs) {
        $cloneEa = Deep-Clone $templateEntApp
        $cloneEa.name.'$value' = $as.Name
        $cloneEa.appearanceName.'$value' = $as.Name
        $cloneEa.appearanceResource.DepotPath.'$value' = "base\vehicles\cb2079\maimai\$($as.Name).app"
        $cloneEa.appearanceResource.DepotPath.'$storage' = "string"
        [void]$newEntApps.Add($cloneEa)
    }
    $entObj.Data.RootChunk.appearances = @($newEntApps)
    $patchedEntJson = Join-Path $JsonDir "v_standard2_makigai_maimai_01_basic_01.patched.ent.json"
    [System.IO.File]::WriteAllText($patchedEntJson, ($entObj | ConvertTo-Json -Depth 100), (New-Object System.Text.UTF8Encoding($false)))
    Write-Host ("  - Patched MaiMai .ent: preserved {0} vanilla -> {1} total appearances." -f $vanillaCount, $newEntApps.Count)

    Write-Host "[5/6] Deserializing CR2W files & packing Edgerunners2079_CarMods.archive + .xl..."
    foreach ($j in $glbJobs) {
        $pj = Join-Path $JsonDir ($j.Name + ".patched.mesh.json")
        Invoke-Wkit -Arguments @("convert", "deserialize", $pj, "-o", $j.OutDir) | Out-Null
        $deser = Join-Path $j.OutDir ($j.Name + ".patched.mesh")
        $final = Join-Path $j.OutDir ($j.Name + ".mesh")
        if (Test-Path -LiteralPath $final) { Remove-Item -LiteralPath $final -Force }
        Move-Item -LiteralPath $deser -Destination $final -Force
    }
    foreach ($as in $appSpecs) {
        Invoke-Wkit -Arguments @("convert", "deserialize", (Join-Path $JsonDir ($as.Name + ".app.json")), "-o", $StageMaiMai) | Out-Null
    }
    Invoke-Wkit -Arguments @("convert", "deserialize", $patchedEntJson, "-o", $StageEntDir) | Out-Null
    Move-Item -LiteralPath (Join-Path $StageEntDir "v_standard2_makigai_maimai_01_basic_01.patched.ent") `
              -Destination (Join-Path $StageEntDir "v_standard2_makigai_maimai_01_basic_01.ent") -Force

    if (-not (Test-Path -LiteralPath $OutArchiveDir)) { New-Item -ItemType Directory -Path $OutArchiveDir -Force | Out-Null }
    if (Test-Path -LiteralPath $OutArchivePath) { Remove-Item -LiteralPath $OutArchivePath -Force }
    Invoke-Wkit -Arguments @("pack", $StageRoot, "-o", $OutArchiveDir) | Out-Null
    if (-not (Test-Path -LiteralPath $OutArchivePath)) { throw "Failed to produce '$OutArchivePath'." }

    # Write clean ArchiveXL 1.29.0 scope manifest registering the pilot vehicle assets
    $xlContent = @"
# Edgerunners 2079 (NFS Most Wanted / Carbon Edition) - Car Visual Mods Pilot v1
# Packed companion archive: Edgerunners2079_CarMods.archive
# Custom MaiMai P126 appearances registered on v_standard2_makigai_maimai_01_basic_01.ent:
#   - cb2079_maimai_touge_te37
#   - cb2079_maimai_street_ducktail
#   - cb2079_maimai_tuner_gt
#   - cb2079_maimai_cyber_turbo
resource:
  scope:
    cb2079_wheels:
      - base\vehicles\cb2079\wheels\wheel_01_te37.mesh
      - base\vehicles\cb2079\wheels\wheel_02_mesh.mesh
      - base\vehicles\cb2079\wheels\wheel_03_tuner10.mesh
      - base\vehicles\cb2079\wheels\wheel_04_turbofan.mesh
    cb2079_maimai_parts:
      - base\vehicles\cb2079\maimai\cb2079_maimai_spoiler_02_gt_wing.mesh
      - base\vehicles\cb2079\maimai\cb2079_maimai_spoiler_01_ducktail.mesh
      - base\vehicles\cb2079\maimai\cb2079_maimai_aero_02_touge_widebody.mesh
    cb2079_maimai_appearances:
      - base\vehicles\cb2079\maimai\cb2079_maimai_touge_te37.app
      - base\vehicles\cb2079\maimai\cb2079_maimai_street_ducktail.app
      - base\vehicles\cb2079\maimai\cb2079_maimai_tuner_gt.app
      - base\vehicles\cb2079\maimai\cb2079_maimai_cyber_turbo.app
"@
    [System.IO.File]::WriteAllText($OutXlPath, $xlContent, (New-Object System.Text.UTF8Encoding($false)))

    Write-Host "[6/6] Running WolvenKit round-trip unpack + CR2W Patch 2.51 crash-guard validation..."
    $expectedDepot = @(
        "base\vehicles\cb2079\wheels\wheel_01_te37.mesh",
        "base\vehicles\cb2079\wheels\wheel_02_mesh.mesh",
        "base\vehicles\cb2079\wheels\wheel_03_tuner10.mesh",
        "base\vehicles\cb2079\wheels\wheel_04_turbofan.mesh",
        "base\vehicles\cb2079\maimai\cb2079_maimai_spoiler_02_gt_wing.mesh",
        "base\vehicles\cb2079\maimai\cb2079_maimai_spoiler_01_ducktail.mesh",
        "base\vehicles\cb2079\maimai\cb2079_maimai_aero_02_touge_widebody.mesh",
        "base\vehicles\cb2079\maimai\cb2079_maimai_touge_te37.app",
        "base\vehicles\cb2079\maimai\cb2079_maimai_street_ducktail.app",
        "base\vehicles\cb2079\maimai\cb2079_maimai_tuner_gt.app",
        "base\vehicles\cb2079\maimai\cb2079_maimai_cyber_turbo.app",
        "base\vehicles\standard\v_standard2_makigai_maimai_01_basic_01.ent"
    )
    $listOut = Invoke-Wkit -Arguments @("archiveinfo", $OutArchivePath, "-l")
    foreach ($dp in $expectedDepot) {
        if ($listOut -notmatch [regex]::Escape($dp)) { throw "Round-trip missing '$dp' in archive." }
    }

    Invoke-Wkit -Arguments @("unbundle", $OutArchivePath, "-o", $RtExtract) | Out-Null
    $rtFiles = @(Get-ChildItem -Path $RtExtract -Recurse -File)
    if ($rtFiles.Count -ne $expectedDepot.Count) {
        throw "Round-trip file count mismatch: expected $($expectedDepot.Count), got $($rtFiles.Count)."
    }

    foreach ($rf in $rtFiles) {
        Invoke-Wkit -Arguments @("convert", "serialize", $rf.FullName, "-o", $RtJson) | Out-Null
        $rjPath = Join-Path $RtJson ($rf.Name + ".json")
        if (-not (Test-Path -LiteralPath $rjPath)) { throw "Round-trip serialize failed for '$($rf.Name)'." }
        $ro = Get-Content -LiteralPath $rjPath -Raw -Encoding UTF8 | ConvertFrom-Json
        $rraw = Get-Content -LiteralPath $rjPath -Raw -Encoding UTF8

        if ($rf.Extension -eq ".mesh") {
            $rc = $ro.Data.RootChunk
            $plLoc = @($rc.preloadLocalMaterialInstances).Count
            $plExt = @($rc.preloadExternalMaterials).Count
            if ($plLoc -ne 0 -or $plExt -ne 0) {
                throw "CRASH GUARD FAIL on $($rf.Name): preloadLocalMaterialInstances=$plLoc preloadExternalMaterials=$plExt (must be 0!)."
            }
            if ($rf.Name -in @("cb2079_maimai_aero_02_touge_widebody.mesh", "cb2079_maimai_spoiler_01_ducktail.mesh")) {
                if ($rraw -notmatch [regex]::Escape("multilayer_vehicle_destruction.mi") -or $rraw -notmatch '"CoatLayerMin"\s*:\s*-1') {
                    throw "CrystalCoat paint material missing on $($rf.Name)."
                }
            }
            Write-Host ("  [PASS .mesh] {0,-44} size={1,7:N0} B  preloadLoc=0  mats={2}" -f $rf.Name, $rf.Length, @($rc.localMaterialBuffer.materials).Count)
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
            foreach ($chk in $chunks) {
                $cn = if ($null -ne $chk.PSObject.Properties["name"] -and $null -ne $chk.name) { [string]$chk.name.'$value' } else { "" }
                if ($cn -match "^(cb2079_maimai_|wheel_(fl|fr|bl|br)_02$)") {
                    if ([string]$chk.LODMode -ne "AlwaysVisible" -or [int]$chk.forceLODLevel -ne 0 -or [int]$chk.autoHideDistance -lt 80) {
                        throw "LOD guard fail on $($rf.Name)::$cn (LODMode=$($chk.LODMode), forceLOD=$($chk.forceLODLevel), autoHide=$($chk.autoHideDistance))."
                    }
                }
            }
            Write-Host ("  [PASS .app ] {0,-44} comps={1} proxyStripped=true LOD0=AlwaysVisible" -f $rf.Name, $comps.Count)
        } elseif ($rf.Extension -eq ".ent") {
            $eaCount = @($ro.Data.RootChunk.appearances).Count
            if ($eaCount -ne ($vanillaCount + $appSpecs.Count)) {
                throw "Ent appearance count mismatch: expected $($vanillaCount + $appSpecs.Count), got $eaCount."
            }
            foreach ($as in $appSpecs) {
                if ($rraw -notmatch [regex]::Escape($as.Name)) { throw "Patched .ent missing appearance '$($as.Name)'." }
            }
            Write-Host ("  [PASS .ent ] {0,-44} appearances={1} (21 vanilla + 4 cb2079)" -f $rf.Name, $eaCount)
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
