param(
    [string]$GameDir = "C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077",
    [string]$WkitCli = "",
    [string]$WorkDir = "",
    [switch]$ReusePackedMeshes,
    [switch]$ForceReimport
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

function Resolve-BlenderPython {
    $blenderExe = ""
    if (-not [string]::IsNullOrWhiteSpace($env:BLENDER_EXE) -and (Test-Path -LiteralPath $env:BLENDER_EXE)) {
        $blenderExe = $env:BLENDER_EXE
    }
    if ([string]::IsNullOrWhiteSpace($blenderExe)) {
        $glob = @(Get-ChildItem -Path "C:\Program Files\Blender Foundation\Blender *\blender.exe" -ErrorAction SilentlyContinue | Sort-Object FullName -Descending)
        if ($glob.Count -gt 0) { $blenderExe = $glob[0].FullName }
    }
    if ([string]::IsNullOrWhiteSpace($blenderExe)) {
        $steamCand = "C:\Program Files (x86)\Steam\steamapps\common\Blender\blender.exe"
        if (Test-Path -LiteralPath $steamCand) { $blenderExe = $steamCand }
    }
    if ([string]::IsNullOrWhiteSpace($blenderExe)) {
        $cmd = Get-Command "blender.exe" -ErrorAction SilentlyContinue
        if ($null -ne $cmd) { $blenderExe = $cmd.Source }
    }
    if ([string]::IsNullOrWhiteSpace($blenderExe)) {
        throw "Blender not found; set BLENDER_EXE or install Blender so bundled python.exe can run _cr2w_fast_emit.py."
    }
    $bDir = Split-Path $blenderExe -Parent
    $pyCands = @(Get-ChildItem -Path $bDir -Filter "python.exe" -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.FullName -match '\\python\\bin\\python\.exe$' } | Sort-Object FullName -Descending)
    if ($pyCands.Count -eq 0) {
        throw "Could not locate bundled python.exe under '$bDir'."
    }
    return $pyCands[0].FullName
}

$PythonExe = Resolve-BlenderPython
$FastEmitPy = Join-Path $PSScriptRoot "_cr2w_fast_emit.py"
if (-not (Test-Path -LiteralPath $FastEmitPy)) { throw "Missing '$FastEmitPy'." }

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
$BaseGamedataArchive = Join-Path $GameDir "archive\pc\content\basegame_4_gamedata.archive"
$BaseEngineArchive = Join-Path $GameDir "archive\pc\content\basegame_1_engine.archive"
$Ep1DataArchive = Join-Path $GameDir "archive\pc\ep1\ep1_2_gamedata.archive"
$WeldTexDir = Join-Path $RepoRoot "assets\car_mods\textures"

foreach ($reqArch in @($BaseAppArchive, $BaseGamedataArchive, $BaseEngineArchive, $Ep1DataArchive)) {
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
    param(
        [string[]]$Arguments,
        [switch]$AllowWarningExit3
    )
    $prevEap = $ErrorActionPreference
    try {
        $ErrorActionPreference = "Continue"
        $out = & $WkitCli @Arguments 2>&1 | Out-String
        $code = $LASTEXITCODE
        $okCode = ($code -eq 0) -or ($AllowWarningExit3 -and $code -eq 3)
        if (-not $okCode -or $out -match "\[\s*\d+:\s*Error\s*\]") {
            throw "WolvenKit.CLI.exe ($($Arguments -join ' ')) failed (exit $code):`n$out"
        }
        return $out
    } finally {
        $ErrorActionPreference = $prevEap
    }
}

function Invoke-FastPy {
    param([string[]]$Arguments)
    $prevEap = $ErrorActionPreference
    try {
        $ErrorActionPreference = "Continue"
        & $PythonExe $FastEmitPy @Arguments
        $code = $LASTEXITCODE
        if ($code -ne 0) {
            throw "_cr2w_fast_emit.py ($($Arguments -join ' ')) failed (exit $code)."
        }
    } finally {
        $ErrorActionPreference = $prevEap
    }
}

function Get-AssetCacheKey {
    param([string]$FilePath, [string]$RecipeTag)
    $h = (Get-FileHash -LiteralPath $FilePath -Algorithm SHA256).Hash.ToLowerInvariant()
    return "$h|$RecipeTag"
}

function Get-Sha12Prefix {
    param([string]$DepotPath)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($DepotPath.Trim().ToLowerInvariant())
        return ([System.BitConverter]::ToString($sha.ComputeHash($bytes))).Replace("-", "").ToLowerInvariant().Substring(0, 12)
    } finally {
        $sha.Dispose()
    }
}

try {
    $swTotal = [System.Diagnostics.Stopwatch]::StartNew()
    Write-Host "=== Building Unified archive/pc/mod/Edgerunners2079_CarMods.archive (5-Call Directory-Batched + Python CR2W) ==="
    if (Test-Path -LiteralPath $BuildWork) { Remove-Item -LiteralPath $BuildWork -Recurse -Force }
    $TplDir          = Join-Path $BuildWork "templates"
    $ImportMeshBatch = Join-Path $BuildWork "import_mesh_batch"
    $ImportXbmBatch  = Join-Path $BuildWork "import_xbm_batch"
    $SerializeInDir  = Join-Path $BuildWork "serialize_in"
    $JsonDir         = Join-Path $BuildWork "json"
    $DeserInDir      = Join-Path $BuildWork "deser_in"
    $DeserOutDir     = Join-Path $BuildWork "deser_out"
    $StageRoot       = Join-Path $BuildWork "Edgerunners2079_CarMods"
    $StageProps      = Join-Path $StageRoot "base\vehicles\cb2079\props"
    $StageAero       = Join-Path $StageRoot "base\vehicles\cb2079\aero"
    $StageTex        = Join-Path $StageRoot "base\vehicles\cb2079\textures"
    $StageDecals     = Join-Path $StageRoot "base\vehicles\cb2079\decals"
    $StageWheels     = Join-Path $StageRoot "base\vehicles\cb2079\wheels"
    $StageMaiMai     = Join-Path $StageRoot "base\vehicles\cb2079\maimai"
    $StageGalena     = Join-Path $StageRoot "base\vehicles\cb2079\galena"
    $StageHella      = Join-Path $StageRoot "base\vehicles\cb2079\hella"
    $StageHozuki     = Join-Path $StageRoot "base\vehicles\cb2079\hozuki"
    $StagePolice     = Join-Path $StageRoot "base\vehicles\cb2079\police"
    $StageTrophies   = Join-Path $StageRoot "base\vehicles\cb2079\trophies"
    $StageEntBase    = Join-Path $StageRoot "base\vehicles\standard"
    $StageEntEp1     = Join-Path $StageRoot "ep1\vehicles\standard"
    $StageEntSportBase = Join-Path $StageRoot "base\vehicles\sport"
    $StageEntSportEp1  = Join-Path $StageRoot "ep1\vehicles\sport"
    $RtExtract       = Join-Path $BuildWork "rt_extract"
    $RtFlat          = Join-Path $BuildWork "rt_flat"
    $RtJson          = Join-Path $BuildWork "rt_json"

    New-Item -ItemType Directory -Path $TplDir, $ImportMeshBatch, $ImportXbmBatch, $SerializeInDir, $JsonDir, $DeserInDir, $DeserOutDir, $StageProps, $StageAero, $StageTex, $StageDecals, $StageWheels, $StageMaiMai, $StageGalena, $StageHella, $StageHozuki, $StagePolice, $StageTrophies, $StageEntBase, $StageEntEp1, $StageEntSportBase, $StageEntSportEp1, $RtExtract, $RtFlat, $RtJson -Force | Out-Null

    # Check if %TEMP%\cb2079_fitment_donors cache has valid archive_stamp.json so we can reuse vanilla .ent/.app JSONs directly
    $DonorsRoot = if (-not [string]::IsNullOrWhiteSpace($env:CB2079_FITMENT_DONORS_DIR)) { $env:CB2079_FITMENT_DONORS_DIR } else { Join-Path $env:TEMP "cb2079_fitment_donors" }
    $DonorJsonEntDir = Join-Path $DonorsRoot "json_ent"
    $DonorJsonAppDir = Join-Path $DonorsRoot "json_app"
    $donorsCacheValid = $false
    $stampFile = Join-Path $DonorsRoot "archive_stamp.json"
    if ((Test-Path -LiteralPath $stampFile) -and (Test-Path -LiteralPath $DonorJsonEntDir) -and (Test-Path -LiteralPath $DonorJsonAppDir)) {
        try {
            $st = Get-Content -LiteralPath $stampFile -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($st.baseAppLen -eq (Get-Item -LiteralPath $BaseAppArchive).Length -and $st.baseGdLen -eq (Get-Item -LiteralPath $BaseGamedataArchive).Length -and $st.ep1Len -eq (Get-Item -LiteralPath $Ep1DataArchive).Length) {
                $donorsCacheValid = $true
            }
        } catch {
            $donorsCacheValid = $false
        }
    }

    function Find-DonorCachedJson {
        param([string]$CacheDir, [string]$DepotRel)
        if (-not $donorsCacheValid) { return "" }
        $baseName = [System.IO.Path]::GetFileName($DepotRel) + ".json"
        $p1 = Join-Path $CacheDir ((Get-Sha12Prefix $DepotRel) + "_" + $baseName)
        if (Test-Path -LiteralPath $p1) { return $p1 }
        $m = @(Get-ChildItem -LiteralPath $CacheDir -Filter ("*_" + $baseName) -File -ErrorAction SilentlyContinue)
        if ($m.Count -gt 0) { return $m[0].FullName }
        return ""
    }

    # --- Define ALL 7 Asset Job Arrays (98 .mesh + 4 .xbm) ---
    $TplXbmColor   = Join-Path $TplDir "engine\textures\small_white.xbm"
    $TplXbmNormal  = Join-Path $TplDir "engine\textures\small_flat_normal.xbm"
    $TplStaticPart = Join-Path $TplDir "base\vehicles\standard\v_standard2_makigai_maimai\entities\meshes\v_standard2_makigai_maimai__ext01_spoiler_gt_01.mesh"
    $TplWheel      = Join-Path $TplDir "base\vehicles\standard\v_standard2_archer_quartz\entities\meshes\v_standard2_archer_quartz__ext01_wheel_fl_02.mesh"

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
        @{ Name = "wheel_09_firestar_spinner";               Tpl = $TplWheel;      OutDir = $StageWheels },
        @{ Name = "wheel_10_davin_rev_spinner";              Tpl = $TplWheel;      OutDir = $StageWheels },
        @{ Name = "wheel_11_chopper_spinner";                Tpl = $TplWheel;      OutDir = $StageWheels },
        @{ Name = "wheel_12_bellagio_spinner";               Tpl = $TplWheel;      OutDir = $StageWheels },
        @{ Name = "cb2079_maimai_spoiler_02_gt_wing";        Tpl = $TplStaticPart; OutDir = $StageMaiMai },
        @{ Name = "cb2079_maimai_spoiler_01_ducktail";       Tpl = $TplStaticPart; OutDir = $StageMaiMai },
        @{ Name = "cb2079_maimai_aero_02_touge_widebody";    Tpl = $TplStaticPart; OutDir = $StageMaiMai },
        @{ Name = "cb2079_galena_aero_01_rally_flares";      Tpl = $TplStaticPart; OutDir = $StageGalena },
        @{ Name = "cb2079_galena_spoiler_01_rally_box";      Tpl = $TplStaticPart; OutDir = $StageGalena },
        @{ Name = "cb2079_galena_spoiler_02_gt_wing";        Tpl = $TplStaticPart; OutDir = $StageGalena },
        @{ Name = "cb2079_hella_aero_01_interceptor";        Tpl = $TplStaticPart; OutDir = $StageHella  },
        @{ Name = "cb2079_hella_aero_03_widebody_muscle";    Tpl = $TplStaticPart; OutDir = $StageHella  },
        @{ Name = "cb2079_hella_spoiler_01_louvers_lip";     Tpl = $TplStaticPart; OutDir = $StageHella  },
        @{ Name = "cb2079_hella_spoiler_02_gt_wing";         Tpl = $TplStaticPart; OutDir = $StageHella  },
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
        @{ Name = "cb2079_stack_sleeve";            Tpl = $TplStaticPart; OutDir = $StageAero; Style = "stack" },
        @{ Name = "cb2079_stack_wing_1";            Tpl = $TplStaticPart; OutDir = $StageAero; Style = "stack" },
        @{ Name = "cb2079_stack_wing_2";            Tpl = $TplStaticPart; OutDir = $StageAero; Style = "stack" },
        @{ Name = "cb2079_stack_wing_3";            Tpl = $TplStaticPart; OutDir = $StageAero; Style = "stack" },
        @{ Name = "cb2079_stack_wing_4";            Tpl = $TplStaticPart; OutDir = $StageAero; Style = "stack" },
        @{ Name = "cb2079_weld_front";              Tpl = $TplStaticPart; OutDir = $StageAero; Style = "weld" },
        @{ Name = "cb2079_weld_rear_lip";           Tpl = $TplStaticPart; OutDir = $StageAero; Style = "weld" },
        @{ Name = "cb2079_weld_rear_wing";          Tpl = $TplStaticPart; OutDir = $StageAero; Style = "weld" },
        @{ Name = "cb2079_weld_rear_clk";           Tpl = $TplStaticPart; OutDir = $StageAero; Style = "weld" },
        @{ Name = "cb2079_xmas_front_a";            Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_a" },
        @{ Name = "cb2079_xmas_front_b";            Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_b" },
        @{ Name = "cb2079_xmas_lip_a";              Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_a" },
        @{ Name = "cb2079_xmas_lip_b";              Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_b" },
        @{ Name = "cb2079_xmas_wing_a";             Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_a" },
        @{ Name = "cb2079_xmas_wing_b";             Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_b" },
        @{ Name = "cb2079_xmas_tail_1";             Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_tail" },
        @{ Name = "cb2079_xmas_tail_2";             Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_tail" },
        @{ Name = "cb2079_xmas_tail_3";             Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_tail" },
        @{ Name = "cb2079_xmas_cord_panam";         Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_cord" },
        @{ Name = "cb2079_xmas_cord_judy";          Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_cord" },
        @{ Name = "cb2079_xmas_cord_hella";         Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_cord" },
        @{ Name = "cb2079_xmas_cord_maimai";        Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_cord" },
        @{ Name = "cb2079_xmas_cord_galena";        Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_cord" },
        @{ Name = "cb2079_xmas_cord_hozuki";        Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_cord" },
        @{ Name = "cb2079_xmas_cord_javelina";      Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_cord" },
        @{ Name = "cb2079_xmas_cord_rowley";        Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_cord" },
        @{ Name = "cb2079_xmas_cord_generic";       Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_cord" },
        @{ Name = "cb2079_xmas_hero_wrap_panam_a";    Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_hero_wrap_a" },
        @{ Name = "cb2079_xmas_hero_wrap_panam_b";    Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_b" },
        @{ Name = "cb2079_xmas_hero_wrap_judy_a";     Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_hero_wrap_a" },
        @{ Name = "cb2079_xmas_hero_wrap_judy_b";     Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_b" },
        @{ Name = "cb2079_xmas_hero_wrap_hella_a";    Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_hero_wrap_a" },
        @{ Name = "cb2079_xmas_hero_wrap_hella_b";    Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_b" },
        @{ Name = "cb2079_xmas_hero_wrap_maimai_a";   Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_hero_wrap_a" },
        @{ Name = "cb2079_xmas_hero_wrap_maimai_b";   Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_b" },
        @{ Name = "cb2079_xmas_hero_wrap_galena_a";   Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_hero_wrap_a" },
        @{ Name = "cb2079_xmas_hero_wrap_galena_b";   Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_b" },
        @{ Name = "cb2079_xmas_hero_wrap_hozuki_a";   Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_hero_wrap_a" },
        @{ Name = "cb2079_xmas_hero_wrap_hozuki_b";   Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_b" },
        @{ Name = "cb2079_xmas_hero_wrap_javelina_a"; Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_hero_wrap_a" },
        @{ Name = "cb2079_xmas_hero_wrap_javelina_b"; Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_b" },
        @{ Name = "cb2079_xmas_hero_wrap_rowley_a";   Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_hero_wrap_a" },
        @{ Name = "cb2079_xmas_hero_wrap_rowley_b";   Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_b" },
        @{ Name = "cb2079_splitter_5";              Tpl = $TplStaticPart; OutDir = $StageAero; Style = "rail" },
        @{ Name = "cb2079_splitter_6";              Tpl = $TplStaticPart; OutDir = $StageAero; Style = "plow_carbon" },
        @{ Name = "cb2079_splitter_7";              Tpl = $TplStaticPart; OutDir = $StageAero; Style = "rail" },
        @{ Name = "cb2079_spoiler_8";               Tpl = $TplStaticPart; OutDir = $StageAero; Style = "rail" },
        @{ Name = "cb2079_spoiler_9";               Tpl = $TplStaticPart; OutDir = $StageAero; Style = "rail" },
        @{ Name = "cb2079_stack_wing_5";            Tpl = $TplStaticPart; OutDir = $StageAero; Style = "rail" },
        @{ Name = "cb2079_weld_plow";               Tpl = $TplStaticPart; OutDir = $StageAero; Style = "weld" },
        @{ Name = "cb2079_xmas_plow_a";             Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_a" },
        @{ Name = "cb2079_xmas_plow_b";             Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_b" },
        @{ Name = "cb2079_weld_rail_f";             Tpl = $TplStaticPart; OutDir = $StageAero; Style = "weld" },
        @{ Name = "cb2079_xmas_rail_f_a";           Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_a" },
        @{ Name = "cb2079_xmas_rail_f_b";           Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_b" },
        @{ Name = "cb2079_weld_rail_r";             Tpl = $TplStaticPart; OutDir = $StageAero; Style = "weld" },
        @{ Name = "cb2079_xmas_rail_r_a";           Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_a" },
        @{ Name = "cb2079_xmas_rail_r_b";           Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_b" },
        @{ Name = "cb2079_xmas_clk_a";              Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_a" },
        @{ Name = "cb2079_xmas_clk_b";              Tpl = $TplStaticPart; OutDir = $StageAero; Style = "xmas_b" }
    )
    $weldTexJobs = @(
        @{ Name = "cb2079_bad_weld_d"; Tpl = $TplXbmColor  },
        @{ Name = "cb2079_bad_weld_n"; Tpl = $TplXbmNormal },
        @{ Name = "cb2079_bad_weld_r"; Tpl = $TplXbmColor  },
        @{ Name = "cb2079_bad_weld_m"; Tpl = $TplXbmColor  }
    )

    # Load SHA-256 per-asset import cache
    $AssetCacheDir = Join-Path $env:TEMP "cb2079_car_mods_cache"
    $AssetCacheFilesDir = Join-Path $AssetCacheDir "files"
    $AssetCacheManifest = Join-Path $AssetCacheDir "manifest.json"
    New-Item -ItemType Directory -Path $AssetCacheFilesDir -Force | Out-Null
    $assetCacheMap = @{}
    if (-not $ForceReimport -and (Test-Path -LiteralPath $AssetCacheManifest)) {
        try {
            $cmObj = Get-Content -LiteralPath $AssetCacheManifest -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($p in $cmObj.PSObject.Properties) { $assetCacheMap[$p.Name] = [string]$p.Value }
        } catch {
            $assetCacheMap = @{}
        }
    }

    $ReuseExtract = Join-Path $BuildWork "reuse_meshes"
    $script:didUnbundleReuse = $false
    $script:didUnbundleXbmReuse = $false
    $script:cacheHits = 0
    $script:cacheMisses = 0
    $script:archiveReuses = 0
    $meshBatchQueue = New-Object System.Collections.ArrayList
    $xbmBatchQueue = New-Object System.Collections.ArrayList
    $patchedJobNames = New-Object System.Collections.ArrayList
    $deserRoutes = New-Object System.Collections.ArrayList

    $ensureArchiveMeshUnbundled = {
        if (-not $script:didUnbundleReuse) {
            if (-not (Test-Path -LiteralPath $OutArchivePath)) {
                throw "Missing GLB source and no existing archive '$OutArchivePath' to reuse from."
            }
            New-Item -ItemType Directory -Path $ReuseExtract -Force | Out-Null
            Invoke-Wkit @("unbundle", $OutArchivePath, "-o", $ReuseExtract, "-r", '\.mesh$') | Out-Null
            $script:didUnbundleReuse = $true
        }
    }

    $classifyMeshJob = {
        param($Job, [string]$RecipeTag, [bool]$ForceReuseOnly = $false)
        $relOut = $Job.OutDir.Substring($StageRoot.Length + 1) + "\" + $Job.Name + ".mesh"
        $dstMesh = Join-Path $Job.OutDir ($Job.Name + ".mesh")
        $cachedMesh = Join-Path $AssetCacheFilesDir $relOut
        $srcGlb = Join-Path $GlbDir ($Job.Name + ".glb")
        $Job["RelOut"] = $relOut
        $Job["NeedsPatch"] = $false
        $Job["CacheKey"] = ""

        if ($ForceReuseOnly -or (-not (Test-Path -LiteralPath $srcGlb))) {
            . $ensureArchiveMeshUnbundled
            $srcFromArch = Join-Path $ReuseExtract $relOut
            if (-not (Test-Path -LiteralPath $srcFromArch)) {
                throw "Missing GLB '$srcGlb' and missing '$relOut' in existing archive '$OutArchivePath'."
            }
            Copy-Item -LiteralPath $srcFromArch -Destination $dstMesh -Force
            $script:archiveReuses++
            return
        }
        $key = Get-AssetCacheKey -FilePath $srcGlb -RecipeTag $RecipeTag
        $Job["CacheKey"] = $key
        if (-not $ForceReimport -and $assetCacheMap.ContainsKey($relOut) -and $assetCacheMap[$relOut] -eq $key -and (Test-Path -LiteralPath $cachedMesh)) {
            Copy-Item -LiteralPath $cachedMesh -Destination $dstMesh -Force
            $script:cacheHits++
            return
        }
        $Job["NeedsPatch"] = $true
        $Job["SrcGlb"] = $srcGlb
        [void]$meshBatchQueue.Add($Job)
        [void]$patchedJobNames.Add($Job.Name)
        [void]$deserRoutes.Add(@{ FileName = ($Job.Name + ".mesh"); DstPath = $dstMesh; CacheRel = $relOut; CacheKey = $key })
        $script:cacheMisses++
    }

    Write-Host "[1/6] Resolving SHA-256 asset cache across all 7 asset arrays (ForceReimport=$ForceReimport, ReusePackedMeshes=$ReusePackedMeshes)..."
    foreach ($j in $glbJobs)              { . $classifyMeshJob $j "v2_car_core" ([bool]$ReusePackedMeshes) }
    foreach ($dj in $decalGlbJobs)        { . $classifyMeshJob $dj "v2_decal_curved" $false }
    foreach ($tj in $tireSidewallGlbJobs) { . $classifyMeshJob $tj "v2_tsw" $false }
    foreach ($sj in $spikeGlbJobs)        { . $classifyMeshJob $sj "v2_spike" $false }
    foreach ($aj in $aeroGlbJobs)         { . $classifyMeshJob $aj ("v2_aero_s" + $aj.Slots) ([bool]$ReusePackedMeshes) }
    foreach ($asj in $aeroStylingGlbJobs) { . $classifyMeshJob $asj ("v2_styling_" + $asj.Style) $false }

    # Check wheel_07_steelie_raw.mesh cache
    $rawStRel = "base\vehicles\cb2079\wheels\wheel_07_steelie_raw.mesh"
    $rawStCached = Join-Path $AssetCacheFilesDir $rawStRel
    $rawStSrcGlb = Join-Path $GlbDir "wheel_07_steelie.glb"
    $rawStKey = if (Test-Path -LiteralPath $rawStSrcGlb) { Get-AssetCacheKey -FilePath $rawStSrcGlb -RecipeTag "v2_steelie_raw" } else { "" }
    $needRawSteelie = $false
    if (-not $ForceReimport -and $rawStKey -ne "" -and $assetCacheMap.ContainsKey($rawStRel) -and $assetCacheMap[$rawStRel] -eq $rawStKey -and (Test-Path -LiteralPath $rawStCached)) {
        Copy-Item -LiteralPath $rawStCached -Destination (Join-Path $StageWheels "wheel_07_steelie_raw.mesh") -Force
        $script:cacheHits++
    } else {
        $needRawSteelie = $true
        [void]$deserRoutes.Add(@{ FileName = "wheel_07_steelie_raw.mesh"; DstPath = (Join-Path $StageWheels "wheel_07_steelie_raw.mesh"); CacheRel = $rawStRel; CacheKey = $rawStKey })
        $script:cacheMisses++
    }

    foreach ($wtj in $weldTexJobs) {
        $relX = "base\vehicles\cb2079\textures\$($wtj.Name).xbm"
        $dstX = Join-Path $StageTex ($wtj.Name + ".xbm")
        $cachedX = Join-Path $AssetCacheFilesDir $relX
        $srcPng = Join-Path $WeldTexDir ($wtj.Name + ".png")
        if (Test-Path -LiteralPath $srcPng) {
            $xKey = Get-AssetCacheKey -FilePath $srcPng -RecipeTag "v2_weld_xbm"
            if (-not $ForceReimport -and $assetCacheMap.ContainsKey($relX) -and $assetCacheMap[$relX] -eq $xKey -and (Test-Path -LiteralPath $cachedX)) {
                Copy-Item -LiteralPath $cachedX -Destination $dstX -Force
                $script:cacheHits++
            } else {
                [void]$xbmBatchQueue.Add(@{ Name = $wtj.Name; Tpl = $wtj.Tpl; SrcPng = $srcPng; DstX = $dstX; RelX = $relX; Key = $xKey })
                $script:cacheMisses++
            }
        } else {
            if (-not $script:didUnbundleXbmReuse) {
                if (-not (Test-Path -LiteralPath $OutArchivePath)) { throw "Missing '$srcPng' and no existing archive '$OutArchivePath'." }
                New-Item -ItemType Directory -Path $ReuseExtract -Force | Out-Null
                Invoke-Wkit @("unbundle", $OutArchivePath, "-o", $ReuseExtract, "-r", '\.xbm$') | Out-Null
                $script:didUnbundleXbmReuse = $true
            }
            Copy-Item -LiteralPath (Join-Path $ReuseExtract $relX) -Destination $dstX -Force
            $script:archiveReuses++
        }
    }
    Write-Host ("  [CACHE SUMMARY] hits={0}, toImport={1}, archiveReused={2} (donorsCacheValid={3})" -f $script:cacheHits, $script:cacheMisses, $script:archiveReuses, $donorsCacheValid)

    $needCorePatch = (@($glbJobs | Where-Object { $_.NeedsPatch }).Count -gt 0)
    $needStylingPatch = (@($aeroStylingGlbJobs | Where-Object { $_.NeedsPatch }).Count -gt 0)

    # Extract only required vanilla templates (meshes/textures when importing, or missing .ent/.app when donor cache not warm)
    $needBaseUnbundle = ($meshBatchQueue.Count -gt 0) -or $needCorePatch -or (-not $donorsCacheValid)
    $needEp1Unbundle  = $needCorePatch -or (-not $donorsCacheValid)
    if ($needBaseUnbundle) {
        $rxBase = '(makigai_maimai__basic\.app|v_standard2_makigai_maimai_01_basic_01\.ent|v_standard2_makigai_maimai__ext01_(body_01|spoiler_gt_01)\.mesh|thorton_galena__basic\.app|v_standard2_thorton_galena_01__basic_01\.ent|v_standard2_thorton_galena__ext01_body_01\.mesh|archer_hella__basic\.app|v_standard2_archer_hella__(basic|police)_01\.ent|v_standard2_archer_hella__ext01_body_01\.mesh|v_standard2_archer_quartz__ext01_wheel_fl_02\.mesh|v_sport2_quadra_type66__basic_01\.ent|v_sport2_mizutani_shion__basic_01\.ent|v_sport2_villefort_alvarado__basic_01\.ent|v_sport2_quadra_type66_nomad__basic_01\.ent|v_sport1_yaiba_semimaru__basic_01\.ent|v_sport1_rayfield_caliburn__basic_01\.ent|v_sport1_herrera_outlaw_basic_01\.ent)$'
        Invoke-Wkit @("unbundle", $BaseAppArchive, "-o", $TplDir, "-r", $rxBase) | Out-Null
    }
    if ($xbmBatchQueue.Count -gt 0) {
        Invoke-Wkit @("unbundle", $BaseEngineArchive, "-o", $TplDir, "-r", 'engine\\textures\\(small_white|small_flat_normal)\.xbm$') | Out-Null
    }
    if ($needEp1Unbundle) {
        $rxEp1 = '(mizutani_hozuki__basic\.app|v_standard2_mizutani_hozuki__basic_01\.ent|v_standard2_mizutani_hozuki__ext01_hood_player_01\.mesh|v_sport1_quadra_sport_r7_01\.ent)$'
        Invoke-Wkit @("unbundle", $Ep1DataArchive, "-o", $TplDir, "-r", $rxEp1) | Out-Null
    }

    # --- CALL 1 & CALL 2: Directory-Batched Import (0 per-file CLI loops!) ---
    Write-Host "[2/6] Directory-batched WolvenKit import ($($meshBatchQueue.Count) uncached .mesh, $($xbmBatchQueue.Count) uncached .xbm)..."
    if ($meshBatchQueue.Count -gt 0) {
        foreach ($mj in $meshBatchQueue) {
            Copy-Item -LiteralPath $mj.Tpl -Destination (Join-Path $ImportMeshBatch ($mj.Name + ".mesh")) -Force
            Copy-Item -LiteralPath $mj.SrcGlb -Destination (Join-Path $ImportMeshBatch ($mj.Name + ".glb")) -Force
        }
        $meshImpOut = Invoke-Wkit -Arguments @("import", $ImportMeshBatch, "-o", $ImportMeshBatch, "-k") -AllowWarningExit3
        $expImpRx = "Imported\s+" + $meshBatchQueue.Count + "/" + $meshBatchQueue.Count + "\s+file"
        if ($meshImpOut -notmatch $expImpRx) {
            throw "Batch mesh import count mismatch (expected $($meshBatchQueue.Count)/$($meshBatchQueue.Count)):`n$meshImpOut"
        }
        foreach ($mj in $meshBatchQueue) {
            $impMesh = Join-Path $ImportMeshBatch ($mj.Name + ".mesh")
            if (-not (Test-Path -LiteralPath $impMesh) -or (Get-Item -LiteralPath $impMesh).Length -le 0) {
                throw "Batch mesh import failed to produce non-empty '$impMesh'."
            }
            Copy-Item -LiteralPath $impMesh -Destination (Join-Path $SerializeInDir ($mj.Name + ".mesh")) -Force
        }
    }
    if ($needRawSteelie -and -not (Test-Path -LiteralPath (Join-Path $SerializeInDir "wheel_07_steelie.mesh"))) {
        Copy-Item -LiteralPath (Join-Path $StageWheels "wheel_07_steelie.mesh") -Destination (Join-Path $SerializeInDir "wheel_07_steelie.mesh") -Force
    }
    if ($xbmBatchQueue.Count -gt 0) {
        foreach ($xj in $xbmBatchQueue) {
            Copy-Item -LiteralPath $xj.Tpl -Destination (Join-Path $ImportXbmBatch ($xj.Name + ".xbm")) -Force
            Copy-Item -LiteralPath $xj.SrcPng -Destination (Join-Path $ImportXbmBatch ($xj.Name + ".png")) -Force
        }
        $xbmImpOut = Invoke-Wkit -Arguments @("import", $ImportXbmBatch, "-o", $ImportXbmBatch, "-k") -AllowWarningExit3
        $expXbmRx = "Imported\s+" + $xbmBatchQueue.Count + "/" + $xbmBatchQueue.Count + "\s+file"
        if ($xbmImpOut -notmatch $expXbmRx) {
            throw "Batch XBM import count mismatch (expected $($xbmBatchQueue.Count)/$($xbmBatchQueue.Count)):`n$xbmImpOut"
        }
        foreach ($xj in $xbmBatchQueue) {
            $outXbm = Join-Path $ImportXbmBatch ($xj.Name + ".xbm")
            if (-not (Test-Path -LiteralPath $outXbm) -or (Get-Item -LiteralPath $outXbm).Length -le 0) {
                throw "Batch XBM import failed to produce non-empty '$outXbm'."
            }
            Copy-Item -LiteralPath $outXbm -Destination $xj.DstX -Force
            $cachedX = Join-Path $AssetCacheFilesDir $xj.RelX
            $cParentX = Split-Path $cachedX -Parent
            if (-not (Test-Path -LiteralPath $cParentX)) { New-Item -ItemType Directory -Path $cParentX -Force | Out-Null }
            Copy-Item -LiteralPath $outXbm -Destination $cachedX -Force
            $assetCacheMap[$xj.RelX] = $xj.Key
        }
    }

    # --- CALL 3: Combined Directory-Batched Serialize (newly imported .mesh + any uncached donor .ent/.app/.mesh) ---
    Write-Host "[3/6] Resolving donor CR2W JSONs (reusing cached donors when valid; 1 batch serialize for uncached)..."
    $donorJsonPaths = @{}
    $neededDonors = @(
        @{ Rel = "base\vehicles\standard\v_standard2_makigai_maimai_01_basic_01.ent"; Dir = $DonorJsonEntDir },
        @{ Rel = "base\vehicles\appearances\standard\makigai_maimai__basic.app"; Dir = $DonorJsonAppDir },
        @{ Rel = "base\vehicles\standard\v_standard2_thorton_galena_01__basic_01.ent"; Dir = $DonorJsonEntDir },
        @{ Rel = "base\vehicles\appearances\standard\thorton_galena__basic.app"; Dir = $DonorJsonAppDir },
        @{ Rel = "base\vehicles\standard\v_standard2_archer_hella__basic_01.ent"; Dir = $DonorJsonEntDir },
        @{ Rel = "base\vehicles\standard\v_standard2_archer_hella__police_01.ent"; Dir = $DonorJsonEntDir },
        @{ Rel = "base\vehicles\appearances\standard\archer_hella__basic.app"; Dir = $DonorJsonAppDir },
        @{ Rel = "ep1\vehicles\standard\v_standard2_mizutani_hozuki__basic_01.ent"; Dir = $DonorJsonEntDir },
        @{ Rel = "ep1\vehicles\appearances\standard\mizutani_hozuki__basic.app"; Dir = $DonorJsonAppDir },
        @{ Rel = "base\vehicles\sport\v_sport2_quadra_type66__basic_01.ent"; Dir = $DonorJsonEntDir },
        @{ Rel = "base\vehicles\sport\v_sport2_mizutani_shion__basic_01.ent"; Dir = $DonorJsonEntDir },
        @{ Rel = "base\vehicles\sport\v_sport2_villefort_alvarado__basic_01.ent"; Dir = $DonorJsonEntDir },
        @{ Rel = "base\vehicles\sport\v_sport2_quadra_type66_nomad__basic_01.ent"; Dir = $DonorJsonEntDir },
        @{ Rel = "base\vehicles\sport\v_sport1_yaiba_semimaru__basic_01.ent"; Dir = $DonorJsonEntDir },
        @{ Rel = "ep1\vehicles\sport\v_sport1_quadra_sport_r7_01.ent"; Dir = $DonorJsonEntDir },
        @{ Rel = "base\vehicles\sport\v_sport1_rayfield_caliburn__basic_01.ent"; Dir = $DonorJsonEntDir },
        @{ Rel = "base\vehicles\sport\v_sport1_herrera_outlaw_basic_01.ent"; Dir = $DonorJsonEntDir }
    )
    foreach ($nd in $neededDonors) {
        $cachedJ = Find-DonorCachedJson -CacheDir $nd.Dir -DepotRel $nd.Rel
        if (-not [string]::IsNullOrWhiteSpace($cachedJ)) {
            $donorJsonPaths[$nd.Rel] = $cachedJ
        } else {
            $srcRaw = Join-Path $TplDir $nd.Rel
            if (-not (Test-Path -LiteralPath $srcRaw)) {
                $archSrc = if ($nd.Rel -like "ep1\*") { $Ep1DataArchive } else { $BaseAppArchive }
                Invoke-Wkit @("unbundle", $archSrc, "-o", $TplDir, "-r", ([regex]::Escape($nd.Rel) + '$')) | Out-Null
            }
            $bn = [System.IO.Path]::GetFileName($nd.Rel)
            Copy-Item -LiteralPath $srcRaw -Destination (Join-Path $SerializeInDir $bn) -Force
            $donorJsonPaths[$nd.Rel] = Join-Path $JsonDir ($bn + ".json")
        }
    }
    if ($needCorePatch) {
        foreach ($bmRel in @(
            "base\vehicles\standard\v_standard2_makigai_maimai\entities\meshes\v_standard2_makigai_maimai__ext01_body_01.mesh",
            "base\vehicles\standard\v_standard2_thorton_galena\entities\meshes\v_standard2_thorton_galena__ext01_body_01.mesh",
            "base\vehicles\standard\v_standard2_archer_hella\entities\meshes\v_standard2_archer_hella__ext01_body_01.mesh",
            "ep1\vehicles\standard\v_standard2_mizutani_hozuki\entities\meshes\v_standard2_mizutani_hozuki__ext01_hood_player_01.mesh"
        )) {
            $bn = [System.IO.Path]::GetFileName($bmRel)
            Copy-Item -LiteralPath (Join-Path $TplDir $bmRel) -Destination (Join-Path $SerializeInDir $bn) -Force
        }
    }

    $serFiles = @(Get-ChildItem -LiteralPath $SerializeInDir -File -ErrorAction SilentlyContinue)
    if ($serFiles.Count -gt 0) {
        Invoke-Wkit @("convert", "serialize", $SerializeInDir, "-o", $JsonDir) | Out-Null
    }

    # Resolve trophy donor .app JSONs (reuse cached donor json_app; batch-unbundle+serialize only any missing)
    $trophyEntConfigs = @(
        @{ Key = "type66_basic"; EntRel = "base\vehicles\sport\v_sport2_quadra_type66__basic_01.ent"; EntOutName = "v_sport2_quadra_type66__basic_01.ent"; EntStageDir = $StageEntSportBase;
           Targets = @(
               @{ EntApp = "quadra_type66__basic_jen_rowley"; TargetApp = "cb2079_trophy_app_type66_rowley"; EcuCruid = "920790000000050100" },
               @{ EntApp = "quadra_type66__basic_player_urban_03"; TargetApp = "cb2079_trophy_app_type66_falco"; EcuCruid = "920790000000050200" }
           ) },
        @{ Key = "shion_basic"; EntRel = "base\vehicles\sport\v_sport2_mizutani_shion__basic_01.ent"; EntOutName = "v_sport2_mizutani_shion__basic_01.ent"; EntStageDir = $StageEntSportBase;
           Targets = @(
               @{ EntApp = "mizutani_shion__basic_player_01"; TargetApp = "cb2079_trophy_app_shion_david"; EcuCruid = "920790000000050300" },
               @{ EntApp = "mizutani_shion__basic_suburban_07"; TargetApp = "cb2079_trophy_app_shion_kiwi"; EcuCruid = "920790000000050400" }
           ) },
        @{ Key = "alvarado_basic"; EntRel = "base\vehicles\sport\v_sport2_villefort_alvarado__basic_01.ent"; EntOutName = "v_sport2_villefort_alvarado__basic_01.ent"; EntStageDir = $StageEntSportBase;
           Targets = @( @{ EntApp = "villefort_alvarado__basic_player_01"; TargetApp = "cb2079_trophy_app_alvarado_ozob"; EcuCruid = "920790000000050500" } ) },
        @{ Key = "type66_nomad"; EntRel = "base\vehicles\sport\v_sport2_quadra_type66_nomad__basic_01.ent"; EntOutName = "v_sport2_quadra_type66_nomad__basic_01.ent"; EntStageDir = $StageEntSportBase;
           Targets = @(
               @{ EntApp = "quadra_type66_nomad_tribute_01"; TargetApp = "cb2079_trophy_app_type66_rebecca"; EcuCruid = "920790000000050600" },
               @{ EntApp = "quadra_type66_nomad_player_01"; TargetApp = "cb2079_trophy_app_type66_javelina"; EcuCruid = "920790000000050700" }
           ) },
        @{ Key = "semimaru_basic"; EntRel = "base\vehicles\sport\v_sport1_yaiba_semimaru__basic_01.ent"; EntOutName = "v_sport1_yaiba_semimaru__basic_01.ent"; EntStageDir = $StageEntSportBase;
           Targets = @( @{ EntApp = "yaiba_semimaru_basic_urban_01"; TargetApp = "cb2079_trophy_app_semimaru_lucy"; EcuCruid = "920790000000050800" } ) },
        @{ Key = "sport_r7"; EntRel = "ep1\vehicles\sport\v_sport1_quadra_sport_r7_01.ent"; EntOutName = "v_sport1_quadra_sport_r7_01.ent"; EntStageDir = $StageEntSportEp1;
           Targets = @( @{ EntApp = "quadra_sport_r7_basic_player_01"; TargetApp = "cb2079_trophy_app_r7_meredith"; EcuCruid = "920790000000050900" } ) },
        @{ Key = "caliburn_basic"; EntRel = "base\vehicles\sport\v_sport1_rayfield_caliburn__basic_01.ent"; EntOutName = "v_sport1_rayfield_caliburn__basic_01.ent"; EntStageDir = $StageEntSportBase;
           Targets = @(
               @{ EntApp = "rayfield_caliburn__basic_player_01"; TargetApp = "cb2079_trophy_app_caliburn_hanako"; EcuCruid = "920790000000051000" },
               @{ EntApp = "rayfield_caliburn__basic_player_01_customizable"; TargetApp = "cb2079_trophy_app_caliburn_hanako_cust"; EcuCruid = "920790000000051100" }
           ) },
        @{ Key = "outlaw_basic"; EntRel = "base\vehicles\sport\v_sport1_herrera_outlaw_basic_01.ent"; EntOutName = "v_sport1_herrera_outlaw_basic_01.ent"; EntStageDir = $StageEntSportBase;
           Targets = @( @{ EntApp = "herrera_outlaw__basic_player_01"; TargetApp = "cb2079_trophy_app_outlaw_yorinobu"; EcuCruid = "920790000000051200" } ) }
    )

    $missingTrophyBase = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    $missingTrophyEp1  = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    $trophySerDir = Join-Path $BuildWork "trophy_ser_in"
    New-Item -ItemType Directory -Path $trophySerDir -Force | Out-Null

    foreach ($tc in $trophyEntConfigs) {
        $entJPath = $donorJsonPaths[$tc.EntRel]
        $tc["EntJsonPath"] = $entJPath
        $entObj = Get-Content -LiteralPath $entJPath -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($tgt in $tc.Targets) {
            $eaEntry = @($entObj.Data.RootChunk.appearances) | Where-Object { [string]$_.name.'$value' -eq $tgt.EntApp } | Select-Object -First 1
            if ($null -eq $eaEntry) { throw "Could not find appearance '$($tgt.EntApp)' in '$($tc.EntOutName)'." }
            $appRel = [string]$eaEntry.appearanceResource.DepotPath.'$value'
            $tgt["SrcAppInternal"] = [string]$eaEntry.appearanceName.'$value'
            $cachedAppJ = Find-DonorCachedJson -CacheDir $DonorJsonAppDir -DepotRel $appRel
            if (-not [string]::IsNullOrWhiteSpace($cachedAppJ)) {
                $tgt["DonorAppJsonPath"] = $cachedAppJ
            } else {
                if ($appRel -like "ep1\*") { [void]$missingTrophyEp1.Add($appRel) } else { [void]$missingTrophyBase.Add($appRel) }
                $tgt["DonorAppJsonPath"] = Join-Path $JsonDir ([System.IO.Path]::GetFileName($appRel) + ".json")
                $tgt["_MissingAppRel"] = $appRel
            }
        }
    }
    if ($missingTrophyBase.Count -gt 0) {
        $rxT = '(' + ((@($missingTrophyBase) | ForEach-Object { [regex]::Escape($_) }) -join '|') + ')$'
        Invoke-Wkit @("unbundle", $BaseAppArchive, "-o", $TplDir, "-r", $rxT) | Out-Null
    }
    if ($missingTrophyEp1.Count -gt 0) {
        $rxTE = '(' + ((@($missingTrophyEp1) | ForEach-Object { [regex]::Escape($_) }) -join '|') + ')$'
        Invoke-Wkit @("unbundle", $Ep1DataArchive, "-o", $TplDir, "-r", $rxTE) | Out-Null
    }
    $allMissingTrophy = @($missingTrophyBase) + @($missingTrophyEp1)
    if ($allMissingTrophy.Count -gt 0) {
        foreach ($relA in $allMissingTrophy) {
            Copy-Item -LiteralPath (Join-Path $TplDir $relA) -Destination (Join-Path $trophySerDir ([System.IO.Path]::GetFileName($relA))) -Force
        }
        Invoke-Wkit @("convert", "serialize", $trophySerDir, "-o", $JsonDir) | Out-Null
    }

    # --- Build Config for Fast Python CR2W Emitter (all .mesh + 37 .app + 13 .ent) ---
    Write-Host "[4/6] Fast Python CR2W patching (uncached meshes + 24 beater + 1 police + 12 trophy .apps + 13 .ents)..."

    $beaterConfigs = @(
        @{
            Key = "maimai"; AppJsonPath = $donorJsonPaths["base\vehicles\appearances\standard\makigai_maimai__basic.app"]; EntJsonPath = $donorJsonPaths["base\vehicles\standard\v_standard2_makigai_maimai_01_basic_01.ent"]
            EntOutName = "v_standard2_makigai_maimai_01_basic_01.ent"; EntStageDir = $StageEntBase; EntDepotPath = "base\vehicles\standard\v_standard2_makigai_maimai_01_basic_01.ent"
            EntPlayerApp = "makigai_maimai__basic_player_01"; StockAppName = "cb2079_maimai_stock"; StockEcuCruid = "920790000000001080"; AppDepotDir = "base\vehicles\cb2079\maimai"; AppStageDir = $StageMaiMai
            WheelComps = @("wheel_fl_02", "wheel_fr_02", "wheel_bl_02", "wheel_br_02"); TireComps = @("tire_01_fl_a", "tire_01_fr_a", "tire_01_bl_a", "tire_01_br_a"); TireShadowComps = @()
            CleanRearBumper = $null; WheelScale = @(0.75, 0.66, 0.66); StockPosBits = 11796; WidePosBits = 6291
            SpinnerPosBits = @{ fl = @(16777, 0, 0); fr = @(-16777, 0, 0); bl = @(6160, 0, 0); br = @(-6160, 0, 0) }; DisableComps = @()
            EcuPlacement = @{ Pos = @(0.24, -1.04, 0.14); Yaw = 180.0 }
            LightLayout = @{ UnderglowL = @(-0.68,0.0,-0.34); UnderglowR = @(0.68,0.0,-0.34); UnderglowF = @(0.0,0.76,-0.36); UnderglowB = @(0.0,-0.72,-0.36); NosExhaust = @(0.0,-1.32,-0.24); NosPurge = @(0.0,0.78,0.42) }
            Specs = @(
                @{ Name = "cb2079_maimai_touge_te37"; Wheel = "base\vehicles\cb2079\wheels\wheel_01_te37.mesh"; Wide = $false; EcuCruid = "920790000000001090"; Parts = @() },
                @{ Name = "cb2079_maimai_street_ducktail"; Wheel = "base\vehicles\cb2079\wheels\wheel_02_mesh.mesh"; Wide = $false; EcuCruid = "920790000000001190"; Parts = @() },
                @{ Name = "cb2079_maimai_tuner_gt"; Wheel = "base\vehicles\cb2079\wheels\wheel_03_tuner10.mesh"; Wide = $false; EcuCruid = "920790000000001290"; Parts = @() },
                @{ Name = "cb2079_maimai_cyber_turbo"; Wheel = "base\vehicles\cb2079\wheels\wheel_04_turbofan.mesh"; Wide = $false; EcuCruid = "920790000000001390"; Parts = @() },
                @{ Name = "cb2079_maimai_dub_spinner"; Wheel = "base\vehicles\cb2079\wheels\wheel_05_dub_barrel.mesh"; Wide = $false; EcuCruid = "920790000000001490"; Parts = @() }
            )
        },
        @{
            Key = "galena"; AppJsonPath = $donorJsonPaths["base\vehicles\appearances\standard\thorton_galena__basic.app"]; EntJsonPath = $donorJsonPaths["base\vehicles\standard\v_standard2_thorton_galena_01__basic_01.ent"]
            EntOutName = "v_standard2_thorton_galena_01__basic_01.ent"; EntStageDir = $StageEntBase; EntDepotPath = "base\vehicles\standard\v_standard2_thorton_galena_01__basic_01.ent"
            EntPlayerApp = "thorton_galena__basic_player_01"; StockAppName = "cb2079_galena_stock"; StockEcuCruid = "920790000000002080"; AppDepotDir = "base\vehicles\cb2079\galena"; AppStageDir = $StageGalena
            WheelComps = @("wheel_01_fl_a", "wheel_01_fr_a", "wheel_02_bl_a", "wheel_02_br"); TireComps = @("tire_01_fl_a", "tire_01_fr_a", "tire_02_bl_a", "tire_01_br_a"); TireShadowComps = @("tire_01_fl_a_shadow", "tire_01_fr_a_shadow", "tire_02_bl_a_shadow", "tire_01_br_a_shadow")
            CleanRearBumper = @{ Comp = "bumper_b_01"; Mesh = "base\vehicles\standard\v_standard2_thorton_galena\entities\meshes\v_standard2_thorton_galena__ext01_bumper_b_01.mesh"; App = "urban_01" }
            WheelScale = @(0.88, 0.975, 0.975); StockPosBits = 0; WidePosBits = -6816
            SpinnerPosBits = @{ fl = @(3670, 0, 0); fr = @(-3670, 0, 0); bl = @(-6947, 0, 0); br = @(6947, 0, 0) }; DisableComps = @("trunk_spoiler", "trunk_spoiler_shadow")
            EcuPlacement = @{ Pos = @(-0.34, 1.58, 0.02); Yaw = -15.0 }
            LightLayout = @{ UnderglowL = @(-0.80,0.0,-0.50); UnderglowR = @(0.80,0.0,-0.50); UnderglowF = @(0.0,1.35,-0.52); UnderglowB = @(0.0,-1.35,-0.52); NosExhaust = @(0.0,-2.28,-0.32); NosPurge = @(0.0,1.35,0.32) }
            Specs = @(
                @{ Name = "cb2079_galena_rally_groupb"; Wheel = "base\vehicles\cb2079\wheels\wheel_01_te37.mesh"; Wide = $false; EcuCruid = "920790000000002090"; Parts = @() },
                @{ Name = "cb2079_galena_tarmac_gt"; Wheel = "base\vehicles\cb2079\wheels\wheel_03_tuner10.mesh"; Wide = $false; EcuCruid = "920790000000002190"; Parts = @() },
                @{ Name = "cb2079_galena_street_mesh"; Wheel = "base\vehicles\cb2079\wheels\wheel_02_mesh.mesh"; Wide = $false; EcuCruid = "920790000000002290"; Parts = @() },
                @{ Name = "cb2079_galena_cyber_turbo"; Wheel = "base\vehicles\cb2079\wheels\wheel_04_turbofan.mesh"; Wide = $false; EcuCruid = "920790000000002390"; Parts = @() },
                @{ Name = "cb2079_galena_cyber_spinner"; Wheel = "base\vehicles\cb2079\wheels\wheel_06_cyber_barrel.mesh"; Wide = $false; EcuCruid = "920790000000002490"; Parts = @() }
            )
        },
        @{
            Key = "hella"; AppJsonPath = $donorJsonPaths["base\vehicles\appearances\standard\archer_hella__basic.app"]; EntJsonPath = $donorJsonPaths["base\vehicles\standard\v_standard2_archer_hella__basic_01.ent"]
            EntOutName = "v_standard2_archer_hella__basic_01.ent"; EntStageDir = $StageEntBase; EntDepotPath = "base\vehicles\standard\v_standard2_archer_hella__basic_01.ent"
            EntPlayerApp = "archer_hella__basic_player_01"; StockAppName = "cb2079_hella_stock"; StockEcuCruid = "920790000000003080"; AppDepotDir = "base\vehicles\cb2079\hella"; AppStageDir = $StageHella
            WheelComps = @("wheel_01_fl_a", "wheel_01_fr_a", "wheel_01_bl_a", "wheel_01_br_a"); TireComps = @("tire_01_fl_a", "tire_01_fr_a", "tire_01_bl_a", "tire_01_br_a"); TireShadowComps = @("tire_01_fl_a_shadow", "tire_01_fr_a_shadow", "tire_01_bl_a_shadow", "tire_01_br_a_shadow")
            CleanRearBumper = @{ Comp = "bumper_b_01"; Mesh = "base\vehicles\standard\v_standard2_archer_hella\entities\meshes\v_standard2_archer_hella__ext01_bumper_b_01.mesh"; App = "police_02" }
            WheelScale = @(0.94, 1.04, 1.04); StockPosBits = 0; WidePosBits = -1966
            SpinnerPosBits = @{ fl = @(2622, 0, 0); fr = @(-2622, 0, 0); bl = @(-7995, 0, 0); br = @(7995, 0, 0) }; DisableComps = @()
            EcuPlacement = @{ Pos = @(-0.44, 1.96, 0.01); Yaw = -15.0 }
            LightLayout = @{ UnderglowL = @(-0.92,0.0,-0.58); UnderglowR = @(0.92,0.0,-0.58); UnderglowF = @(0.0,1.80,-0.60); UnderglowB = @(0.0,-1.85,-0.60); NosExhaust = @(0.0,-3.12,-0.42); NosPurge = @(0.0,1.95,0.38) }
            Specs = @(
                @{ Name = "cb2079_hella_interceptor"; Wheel = "base\vehicles\cb2079\wheels\wheel_03_tuner10.mesh"; Wide = $false; EcuCruid = "920790000000003090"; Parts = @() },
                @{ Name = "cb2079_hella_muscle_wide"; Wheel = "base\vehicles\cb2079\wheels\wheel_02_mesh.mesh"; Wide = $false; EcuCruid = "920790000000003190"; Parts = @() },
                @{ Name = "cb2079_hella_pursuit_gt"; Wheel = "base\vehicles\cb2079\wheels\wheel_01_te37.mesh"; Wide = $false; EcuCruid = "920790000000003290"; Parts = @() },
                @{ Name = "cb2079_hella_cyber_turbo"; Wheel = "base\vehicles\cb2079\wheels\wheel_04_turbofan.mesh"; Wide = $false; EcuCruid = "920790000000003390"; Parts = @() },
                @{ Name = "cb2079_hella_dub_spinner"; Wheel = "base\vehicles\cb2079\wheels\wheel_05_dub_barrel.mesh"; Wide = $false; EcuCruid = "920790000000003490"; Parts = @() }
            )
        },
        @{
            Key = "hozuki"; AppJsonPath = $donorJsonPaths["ep1\vehicles\appearances\standard\mizutani_hozuki__basic.app"]; EntJsonPath = $donorJsonPaths["ep1\vehicles\standard\v_standard2_mizutani_hozuki__basic_01.ent"]
            EntOutName = "v_standard2_mizutani_hozuki__basic_01.ent"; EntStageDir = $StageEntEp1; EntDepotPath = "ep1\vehicles\standard\v_standard2_mizutani_hozuki__basic_01.ent"
            EntPlayerApp = "mizutani_hozuki__basic_player_01"; StockAppName = "cb2079_hozuki_stock"; StockEcuCruid = "920790000000004080"; AppDepotDir = "base\vehicles\cb2079\hozuki"; AppStageDir = $StageHozuki
            WheelComps = @("wheel_01_fl_a", "wheel_01_fr_a", "wheel_01_bl_a", "wheel_01_br_a"); TireComps = @("tire_01_fl_a", "tire_01_fr_a", "tire_01_bl_a", "tire_01_br_a"); TireShadowComps = @("tire_01_fl_a_shadow", "tire_01_fr_a_shadow", "tire_01_bl_a_shadow", "tire_01_br_a_shadow")
            CleanRearBumper = $null
            WheelScale = @(0.90, 1.02, 1.02); StockPosBits = 15073; WidePosBits = 7209
            SpinnerPosBits = @{ fl = @(17695, 0, 0); fr = @(-17695, 0, 0); bl = @(7078, 0, 0); br = @(-7078, 0, 0) }; DisableComps = @("spoiler_player_01", "wing_a", "wing_a_shadow")
            EcuPlacement = @{ Pos = @(-0.36, 1.54, 0.02); Yaw = -15.0 }
            LightLayout = @{ UnderglowL = @(-0.88,0.0,-0.54); UnderglowR = @(0.88,0.0,-0.54); UnderglowF = @(0.0,1.55,-0.56); UnderglowB = @(0.0,-1.45,-0.56); NosExhaust = @(0.0,-2.42,-0.36); NosPurge = @(0.0,1.55,0.34) }
            Specs = @(
                @{ Name = "cb2079_hozuki_rocket_ducktail"; Wheel = "base\vehicles\cb2079\wheels\wheel_02_mesh.mesh"; Wide = $false; EcuCruid = "920790000000004090"; Parts = @() },
                @{ Name = "cb2079_hozuki_touge_te37"; Wheel = "base\vehicles\cb2079\wheels\wheel_01_te37.mesh"; Wide = $false; EcuCruid = "920790000000004190"; Parts = @() },
                @{ Name = "cb2079_hozuki_drift_tuner"; Wheel = "base\vehicles\cb2079\wheels\wheel_03_tuner10.mesh"; Wide = $false; EcuCruid = "920790000000004290"; Parts = @() },
                @{ Name = "cb2079_hozuki_cyber_turbo"; Wheel = "base\vehicles\cb2079\wheels\wheel_04_turbofan.mesh"; Wide = $false; EcuCruid = "920790000000004390"; Parts = @() },
                @{ Name = "cb2079_hozuki_cyber_spinner"; Wheel = "base\vehicles\cb2079\wheels\wheel_06_cyber_barrel.mesh"; Wide = $false; EcuCruid = "920790000000004490"; Parts = @() }
            )
        }
    )

    # Build expectedDepot (exact 152 files) & routing table for .app/.ent deserialization
    $expectedDepot = New-Object System.Collections.ArrayList
    foreach ($arr in @($glbJobs, $decalGlbJobs, $tireSidewallGlbJobs, $spikeGlbJobs, $aeroGlbJobs, $aeroStylingGlbJobs)) {
        foreach ($item in $arr) { [void]$expectedDepot.Add($item.RelOut) }
    }
    [void]$expectedDepot.Add("base\vehicles\cb2079\wheels\wheel_07_steelie_raw.mesh")
    foreach ($wTex in @("cb2079_bad_weld_d", "cb2079_bad_weld_n", "cb2079_bad_weld_r", "cb2079_bad_weld_m")) {
        [void]$expectedDepot.Add("base\vehicles\cb2079\textures\$wTex.xbm")
    }
    foreach ($bc in $beaterConfigs) {
        [void]$expectedDepot.Add("$($bc.AppDepotDir)\$($bc.StockAppName).app")
        [void]$deserRoutes.Add(@{ FileName = ($bc.StockAppName + ".app"); DstPath = (Join-Path $bc.AppStageDir ($bc.StockAppName + ".app")); CacheRel = ""; CacheKey = "" })
        foreach ($as in $bc.Specs) {
            [void]$expectedDepot.Add("$($bc.AppDepotDir)\$($as.Name).app")
            [void]$deserRoutes.Add(@{ FileName = ($as.Name + ".app"); DstPath = (Join-Path $bc.AppStageDir ($as.Name + ".app")); CacheRel = ""; CacheKey = "" })
        }
        [void]$expectedDepot.Add($bc.EntDepotPath)
        [void]$deserRoutes.Add(@{ FileName = $bc.EntOutName; DstPath = (Join-Path $bc.EntStageDir $bc.EntOutName); CacheRel = ""; CacheKey = "" })
    }
    [void]$expectedDepot.Add("base\vehicles\cb2079\police\cb2079_ncpd_roadblock_spike.app")
    [void]$deserRoutes.Add(@{ FileName = "cb2079_ncpd_roadblock_spike.app"; DstPath = (Join-Path $StagePolice "cb2079_ncpd_roadblock_spike.app"); CacheRel = ""; CacheKey = "" })
    [void]$expectedDepot.Add("base\vehicles\standard\v_standard2_archer_hella__police_01.ent")
    [void]$deserRoutes.Add(@{ FileName = "v_standard2_archer_hella__police_01.ent"; DstPath = (Join-Path $StageEntBase "v_standard2_archer_hella__police_01.ent"); CacheRel = ""; CacheKey = "" })
    foreach ($tc in $trophyEntConfigs) {
        foreach ($tgt in $tc.Targets) {
            [void]$expectedDepot.Add("base\vehicles\cb2079\trophies\$($tgt.TargetApp).app")
            [void]$deserRoutes.Add(@{ FileName = ($tgt.TargetApp + ".app"); DstPath = (Join-Path $StageTrophies ($tgt.TargetApp + ".app")); CacheRel = ""; CacheKey = "" })
        }
        [void]$expectedDepot.Add($tc.EntRel)
        [void]$deserRoutes.Add(@{ FileName = $tc.EntOutName; DstPath = (Join-Path $tc.EntStageDir $tc.EntOutName); CacheRel = ""; CacheKey = "" })
    }

    $aeroSlotsMap = @{}
    foreach ($aj in $aeroGlbJobs) { $aeroSlotsMap[$aj.Name] = [int]$aj.Slots }
    $aeroStyleMap = @{}
    foreach ($asj in $aeroStylingGlbJobs) { $aeroStyleMap[$asj.Name] = [string]$asj.Style }

    $pyCfg = @{
        jsonDir           = $JsonDir
        deserInDir        = $DeserInDir
        patchedJobNames   = @($patchedJobNames)
        aeroSlotsMap      = $aeroSlotsMap
        aeroStyleMap      = $aeroStyleMap
        needCorePatch     = $needCorePatch
        needRawSteelie    = $needRawSteelie
        needStylingPatch  = $needStylingPatch
        maimaiAppJsonPath = $donorJsonPaths["base\vehicles\appearances\standard\makigai_maimai__basic.app"]
        hellaAppJsonPath  = $donorJsonPaths["base\vehicles\appearances\standard\archer_hella__basic.app"]
        policeEntJsonPath = $donorJsonPaths["base\vehicles\standard\v_standard2_archer_hella__police_01.ent"]
        fitmentJsonPath   = (Join-Path $RepoRoot "assets\car_mods\chassis_fitment_98.json")
        beaterConfigs     = $beaterConfigs
        trophyEntConfigs  = $trophyEntConfigs
    }
    $pyCfgPath = Join-Path $BuildWork "carmods_py_cfg.json"
    $expectedCountsPath = Join-Path $BuildWork "carmods_expected_counts.json"
    $expectedDepotPath = Join-Path $BuildWork "carmods_expected_depot.json"
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($pyCfgPath, ($pyCfg | ConvertTo-Json -Depth 12 -Compress), $utf8NoBom)
    [System.IO.File]::WriteAllText($expectedDepotPath, (@($expectedDepot) | ConvertTo-Json -Depth 4 -Compress), $utf8NoBom)

    Invoke-FastPy @("carmods-emit", "--config", $pyCfgPath, "--out-expected-counts", $expectedCountsPath)

    # --- CALL 4: Single Directory-Batched Deserialize + Route + Pack ---
    Write-Host "[5/6] Directory-batched WolvenKit deserialize ($($deserRoutes.Count) CR2W files) & pack ($($expectedDepot.Count) total files)..."
    Invoke-Wkit @("convert", "deserialize", $DeserInDir, "-o", $DeserOutDir) | Out-Null
    foreach ($rt in $deserRoutes) {
        $srcOut = Join-Path $DeserOutDir $rt.FileName
        if (-not (Test-Path -LiteralPath $srcOut)) { throw "Batch deserialize missing expected file '$srcOut'." }
        Copy-Item -LiteralPath $srcOut -Destination $rt.DstPath -Force
        if (-not [string]::IsNullOrWhiteSpace($rt.CacheRel) -and -not [string]::IsNullOrWhiteSpace($rt.CacheKey)) {
            $cachedM = Join-Path $AssetCacheFilesDir $rt.CacheRel
            $cParent = Split-Path $cachedM -Parent
            if (-not (Test-Path -LiteralPath $cParent)) { New-Item -ItemType Directory -Path $cParent -Force | Out-Null }
            Copy-Item -LiteralPath $rt.DstPath -Destination $cachedM -Force
            $assetCacheMap[$rt.CacheRel] = $rt.CacheKey
        }
    }
    [System.IO.File]::WriteAllText($AssetCacheManifest, ($assetCacheMap | ConvertTo-Json -Depth 5), $utf8NoBom)

    if (-not (Test-Path -LiteralPath $OutArchiveDir)) { New-Item -ItemType Directory -Path $OutArchiveDir -Force | Out-Null }
    if (Test-Path -LiteralPath $OutArchivePath) { Remove-Item -LiteralPath $OutArchivePath -Force }
    Invoke-Wkit @("pack", $StageRoot, "-o", $OutArchiveDir) | Out-Null
    if (-not (Test-Path -LiteralPath $OutArchivePath)) { throw "Failed to produce '$OutArchivePath'." }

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
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_panam_a.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_panam_b.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_judy_a.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_judy_b.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_hella_a.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_hella_b.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_maimai_a.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_maimai_b.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_galena_a.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_galena_b.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_hozuki_a.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_hozuki_b.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_javelina_a.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_javelina_b.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_rowley_a.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_hero_wrap_rowley_b.mesh
      - base\vehicles\cb2079\aero\cb2079_splitter_5.mesh
      - base\vehicles\cb2079\aero\cb2079_splitter_6.mesh
      - base\vehicles\cb2079\aero\cb2079_splitter_7.mesh
      - base\vehicles\cb2079\aero\cb2079_spoiler_8.mesh
      - base\vehicles\cb2079\aero\cb2079_spoiler_9.mesh
      - base\vehicles\cb2079\aero\cb2079_stack_wing_5.mesh
      - base\vehicles\cb2079\aero\cb2079_weld_plow.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_plow_a.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_plow_b.mesh
      - base\vehicles\cb2079\aero\cb2079_weld_rail_f.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_rail_f_a.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_rail_f_b.mesh
      - base\vehicles\cb2079\aero\cb2079_weld_rail_r.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_rail_r_a.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_rail_r_b.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_clk_a.mesh
      - base\vehicles\cb2079\aero\cb2079_xmas_clk_b.mesh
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
      - base\vehicles\cb2079\wheels\wheel_09_firestar_spinner.mesh
      - base\vehicles\cb2079\wheels\wheel_10_davin_rev_spinner.mesh
      - base\vehicles\cb2079\wheels\wheel_11_chopper_spinner.mesh
      - base\vehicles\cb2079\wheels\wheel_12_bellagio_spinner.mesh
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
    [System.IO.File]::WriteAllText($OutXlPath, $xlContent, $utf8NoBom)

    # --- CALL 5: Single Flat Round-Trip Serialize + Python CR2W Verify (152/152!) ---
    Write-Host "[6/6] Directory-batched round-trip unpack + CR2W Patch 2.51 validation across all $($expectedDepot.Count) files..."
    $listOut = Invoke-Wkit @("archiveinfo", $OutArchivePath, "-l")
    foreach ($dp in $expectedDepot) {
        if ($listOut -notmatch [regex]::Escape($dp)) { throw "Round-trip missing '$dp' in archive." }
    }
    Invoke-Wkit @("unbundle", $OutArchivePath, "-o", $RtExtract) | Out-Null
    $rtFiles = @(Get-ChildItem -Path $RtExtract -Recurse -File | Sort-Object Name)
    if ($rtFiles.Count -ne $expectedDepot.Count) {
        throw "Round-trip file count mismatch: expected $($expectedDepot.Count), got $($rtFiles.Count)."
    }
    foreach ($rf in $rtFiles) {
        Copy-Item -LiteralPath $rf.FullName -Destination (Join-Path $RtFlat $rf.Name) -Force
    }
    Invoke-Wkit @("convert", "serialize", $RtFlat, "-o", $RtJson) | Out-Null

    $cnamesOutPath = Join-Path $OutArchiveDir "cb2079_carmods_cnames.txt"
    $packedAuditPath = Join-Path $RepoRoot "assets\car_mods\packed_components_audit.json"
    $fitmentJsonPath = Join-Path $RepoRoot "assets\car_mods\chassis_fitment_98.json"
    Invoke-FastPy @(
        "carmods-verify",
        "--rt-json-dir", $RtJson,
        "--rt-flat-dir", $RtFlat,
        "--expected-counts", $expectedCountsPath,
        "--expected-depot", $expectedDepotPath,
        "--cnames-out", $cnamesOutPath,
        "--audit-out", $packedAuditPath,
        "--fitment", $fitmentJsonPath
    )

    $swTotal.Stop()
    $archSize = (Get-Item -LiteralPath $OutArchivePath).Length
    Write-Host ("[PASS] Built & round-trip verified '{0}' ({1:N0} bytes, {2}/{2} CR2W files valid, elapsed={3:N2}s)." -f $OutArchivePath, $archSize, $expectedDepot.Count, $swTotal.Elapsed.TotalSeconds) -ForegroundColor Green
} finally {
    $env:DOTNET_ROOT = $prevDotnetRoot
    if (Test-Path -LiteralPath $BuildWork) {
        Remove-Item -LiteralPath $BuildWork -Recurse -Force -ErrorAction SilentlyContinue
    }
}
