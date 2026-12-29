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
if (-not (Test-Path -LiteralPath $FastEmitPy)) {
    throw "Missing '$FastEmitPy'."
}

$BaseAppArchive = Join-Path $GameDir "archive\pc\content\basegame_4_appearance.archive"
$BaseGamedataArchive = Join-Path $GameDir "archive\pc\content\basegame_4_gamedata.archive"
$Ep1DataArchive = Join-Path $GameDir "archive\pc\ep1\ep1_2_gamedata.archive"
$Ep1NightcityArchive = Join-Path $GameDir "archive\pc\ep1\ep1_1_nightcity.archive"
foreach ($reqArch in @($BaseAppArchive, $BaseGamedataArchive, $Ep1DataArchive, $Ep1NightcityArchive)) {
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

$RunId = "{0}_{1}" -f $PID, ([Guid]::NewGuid().ToString("N").Substring(0, 8))
$BuildWork = Join-Path $env:TEMP ("cb2079_allcars_" + $RunId)
$PatchJsonDir = Join-Path $BuildWork "patch_json"
$StageDir = Join-Path $BuildWork "stage"
$PatchOutDir = Join-Path $StageDir "base\vehicles\cb2079\allcars\patches"
$RtExtract = Join-Path $BuildWork "rt_extract"
$RtFlat = Join-Path $BuildWork "rt_flat"
$RtJson = Join-Path $BuildWork "rt_json"
$MetaJsonPath = Join-Path $BuildWork "allcars_meta.json"
$TplUnbundleDir = Join-Path $BuildWork "tpl_unbundle"
$TplJsonDir = Join-Path $BuildWork "tpl_json"

New-Item -ItemType Directory -Path $PatchJsonDir, $PatchOutDir, $RtExtract, $RtFlat, $RtJson, $TplUnbundleDir, $TplJsonDir -Force | Out-Null

try {
    $swTotal = [System.Diagnostics.Stopwatch]::StartNew()
    Write-Host "=== [1/4] Validating cached donor database (%TEMP%\cb2079_fitment_donors) ==="
    $DonorsRoot = if (-not [string]::IsNullOrWhiteSpace($env:CB2079_FITMENT_DONORS_DIR)) { $env:CB2079_FITMENT_DONORS_DIR } else { Join-Path $env:TEMP "cb2079_fitment_donors" }
    $StampPath = Join-Path $DonorsRoot "archive_stamp.json"
    $ManifestPath = Join-Path $DonorsRoot "donors_manifest.json"
    $DonorJsonEntDir = Join-Path $DonorsRoot "json_ent"
    $DonorJsonAppDir = Join-Path $DonorsRoot "json_app"

    $baseAppLen = (Get-Item -LiteralPath $BaseAppArchive).Length
    $baseGdLen = (Get-Item -LiteralPath $BaseGamedataArchive).Length
    $ep1Len = (Get-Item -LiteralPath $Ep1DataArchive).Length

    $donorsValid = $false
    if ((Test-Path -LiteralPath $StampPath) -and (Test-Path -LiteralPath $ManifestPath) -and (Test-Path -LiteralPath $DonorJsonEntDir)) {
        try {
            $st = Get-Content -LiteralPath $StampPath -Raw -Encoding UTF8 | ConvertFrom-Json
            $entCount = @(Get-ChildItem -LiteralPath $DonorJsonEntDir -Filter "*.ent.json" -File -ErrorAction SilentlyContinue).Count
            if ($st.baseAppLen -eq $baseAppLen -and $st.baseGdLen -eq $baseGdLen -and $st.ep1Len -eq $ep1Len -and $entCount -ge 90) {
                $donorsValid = $true
            }
        } catch {
            $donorsValid = $false
        }
    }
    if (-not $donorsValid) {
        Write-Host "  Donor cache missing or stale; running tools/extract_allcars_donors.ps1..."
        & powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot "extract_allcars_donors.ps1") -GameDir $GameDir -WkitCli $WkitCli
        if ($LASTEXITCODE -ne 0) { throw "extract_allcars_donors.ps1 failed (exit $LASTEXITCODE)." }
    } else {
        Write-Host "  Reusing validated donor JSON cache from '$DonorsRoot' (0 redundant unbundles/serializes)."
    }

    $fitmentJsonPath = Join-Path $RepoRoot "assets\car_mods\chassis_fitment_98.json"
    if (-not (Test-Path -LiteralPath $fitmentJsonPath)) {
        throw "Missing BVH fitment database '$fitmentJsonPath'. Run solve_allcars_fitment.py first."
    }

    # Resolve 1x makigai_maimai__basic.app.json template (prefer cached json_app)
    $tplAppJson = ""
    if (Test-Path -LiteralPath $DonorJsonAppDir) {
        $candApps = @(Get-ChildItem -LiteralPath $DonorJsonAppDir -Filter "*makigai_maimai__basic.app.json" -File -ErrorAction SilentlyContinue)
        if ($candApps.Count -gt 0) { $tplAppJson = $candApps[0].FullName }
    }
    if ([string]::IsNullOrWhiteSpace($tplAppJson)) {
        [void](Invoke-Wkit @("unbundle", $BaseAppArchive, "-o", $TplUnbundleDir, "-r", 'makigai_maimai__basic\.app$'))
        $tplAppFile = Join-Path $TplUnbundleDir "base\vehicles\appearances\standard\makigai_maimai__basic.app"
        [void](Invoke-Wkit @("convert", "serialize", $tplAppFile, "-o", $TplJsonDir))
        $tplAppJson = Join-Path $TplJsonDir "makigai_maimai__basic.app.json"
    }

    $OutArchiveDir = Join-Path $RepoRoot "archive\pc\mod"
    $OutArchivePath = Join-Path $OutArchiveDir "Edgerunners2079_AllCars.archive"
    $OutXlPath = Join-Path $OutArchiveDir "Edgerunners2079_AllCars.xl"

    Write-Host "=== [2/4] Fast Python CR2W emission for all 98 patch .ent.json files ==="
    Invoke-FastPy @(
        "allcars-emit",
        "--manifest", $ManifestPath,
        "--fitment", $fitmentJsonPath,
        "--json-ent-dir", $DonorJsonEntDir,
        "--template-app-json", $tplAppJson,
        "--patch-json-dir", $PatchJsonDir,
        "--xl-out", $OutXlPath,
        "--meta-out", $MetaJsonPath
    )

    Write-Host "=== [3/4] Directory-batched deserialize + pack Edgerunners2079_AllCars.archive ==="
    [void](Invoke-Wkit @("convert", "deserialize", $PatchJsonDir, "-o", $PatchOutDir))
    [void](Invoke-Wkit @("pack", $StageDir, "-o", $OutArchiveDir))
    $packedPath = Join-Path $OutArchiveDir "stage.archive"
    if (Test-Path -LiteralPath $OutArchivePath) { Remove-Item -LiteralPath $OutArchivePath -Force }
    Move-Item -LiteralPath $packedPath -Destination $OutArchivePath -Force

    # Verify Edgerunners2079StockWheelCatalog.reds is present (Pillar 1 owned by solve_allcars_fitment.py)
    $catPath = Join-Path $RepoRoot "r6\scripts\Edgerunners2079\Edgerunners2079StockWheelCatalog.reds"
    if (-not (Test-Path -LiteralPath $catPath)) {
        throw "Missing '$catPath' (run solve_allcars_fitment.py to regenerate)."
    }

    Write-Host "=== [4/4] Mandatory Round-Trip Gate on Edgerunners2079_AllCars.archive ==="
    [void](Invoke-Wkit @("unbundle", $OutArchivePath, "-o", $RtExtract))
    $rtEntFiles = @(Get-ChildItem -Path $RtExtract -Filter "*.ent" -Recurse -File)
    foreach ($rf in $rtEntFiles) {
        Copy-Item -LiteralPath $rf.FullName -Destination (Join-Path $RtFlat $rf.Name) -Force
    }
    [void](Invoke-Wkit @("convert", "serialize", $RtFlat, "-o", $RtJson))

    $allCarsCnamesPath = Join-Path $OutArchiveDir "cb2079_allcars_cnames.txt"
    $packedAuditPath = Join-Path $RepoRoot "assets\car_mods\packed_components_audit.json"
    Invoke-FastPy @(
        "allcars-verify",
        "--rt-json-dir", $RtJson,
        "--meta-in", $MetaJsonPath,
        "--cnames-out", $allCarsCnamesPath,
        "--audit-out", $packedAuditPath
    )

    $swTotal.Stop()
    Write-Host ("  Wall-clock elapsed:     {0:N2}s" -f $swTotal.Elapsed.TotalSeconds)
} finally {
    if (Test-Path -LiteralPath $BuildWork) {
        Remove-Item -LiteralPath $BuildWork -Recurse -Force -ErrorAction SilentlyContinue
    }
}
