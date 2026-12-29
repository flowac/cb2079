param(
    [string]$GameDir = "C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077",
    [string]$WkitCli = "",
    [string]$OutDir = "",
    [string]$FitmentDonorsDir = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
if ([string]::IsNullOrWhiteSpace($OutDir)) {
    $workBase = if ([string]::IsNullOrWhiteSpace($env:CB2079_WORK_DIR)) {
        Join-Path $env:TEMP "cb2079_blender_work"
    } else {
        $env:CB2079_WORK_DIR
    }
    $OutDir = Join-Path $workBase "hero_bodies"
}
New-Item -ItemType Directory -Path $OutDir -Force | Out-Null

if ([string]::IsNullOrWhiteSpace($FitmentDonorsDir)) {
    $FitmentDonorsDir = if ([string]::IsNullOrWhiteSpace($env:CB2079_FITMENT_DONORS_DIR)) {
        Join-Path $env:TEMP "cb2079_fitment_donors"
    } else {
        $env:CB2079_FITMENT_DONORS_DIR
    }
}

$donorsManifestPath = Join-Path $FitmentDonorsDir "donors_manifest.json"
if (-not (Test-Path -LiteralPath $donorsManifestPath)) {
    Write-Host "[HERO EXPORT] donors_manifest.json absent -> invoking tools/extract_allcars_donors.ps1..."
    $extScript = Join-Path $PSScriptRoot "extract_allcars_donors.ps1"
    $extArgs = @("-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", $extScript, "-GameDir", $GameDir, "-CacheRoot", $FitmentDonorsDir)
    if (-not [string]::IsNullOrWhiteSpace($WkitCli)) { $extArgs += @("-WkitCli", $WkitCli) }
    & powershell.exe @extArgs
    if ($LASTEXITCODE -ne 0) {
        throw "extract_allcars_donors.ps1 failed with exit code $LASTEXITCODE."
    }
}

$manifest = Get-Content -LiteralPath $donorsManifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
$glbDir = [string]$manifest.glbDir
if (-not (Test-Path -LiteralPath $glbDir)) {
    throw "Donor GLB cache directory missing: $glbDir"
}

$heroStemMap = [ordered]@{
    "panam"    = "panam_vehicle"
    "judy"     = "judy_van"
    "hella"    = "v_standard2_archer_hella__basic_01"
    "maimai"   = "v_standard2_makigai_maimai_01_basic_01"
    "galena"   = "v_standard2_thorton_galena_01__basic_01"
    "hozuki"   = "v_standard2_mizutani_hozuki__basic_01"
    "javelina" = "v_sport2_quadra_type66_nomad__basic_01"
    "rowley"   = "v_sport2_quadra_type66__basic_01"
}

$heroOut = [ordered]@{
    schemaVersion = 2
    glbDir        = $glbDir
    heroes        = [ordered]@{}
}

Write-Host "[HERO EXPORT] Building full assembled exterior manifest (body + Hozuki body_player_01 + bumpers + hood + trunk + doors + glass) for 8 hero cars..."
foreach ($key in $heroStemMap.Keys) {
    $stem = $heroStemMap[$key]
    $cProp = $manifest.chassis.PSObject.Properties[$stem]
    if ($null -eq $cProp -or $null -eq $cProp.Value) {
        throw "Hero chassis stem '$stem' missing from donors_manifest.json!"
    }
    $cData = $cProp.Value
    $partsOut = New-Object System.Collections.ArrayList
    $solidCnt = 0
    $glassCnt = 0
    foreach ($p in @($cData.exteriorParts)) {
        if ($p.tag -notin @("solid", "glass")) { continue }
        $gp = Join-Path $glbDir ($p.glbKey + ".glb")
        if (-not (Test-Path -LiteralPath $gp)) { continue }
        if ($p.tag -eq "solid") { $solidCnt++ } else { $glassCnt++ }
        [void]$partsOut.Add([ordered]@{
            name   = [string]$p.name
            tag    = [string]$p.tag
            slot   = [string]$p.slot
            mesh   = [string]$p.mesh
            glbKey = [string]$p.glbKey
            mat    = @($p.mat)
        })
    }
    if ($solidCnt -lt 1) {
        throw "Hero '$key' ($stem) has 0 exported solid exterior GLB parts!"
    }
    $heroOut.heroes[$key] = [ordered]@{
        stem  = $stem
        parts = @($partsOut)
    }
    Write-Host ("  [OK] {0,-10} ({1}): {2} solid + {3} glass exterior parts" -f $key, $stem, $solidCnt, $glassCnt)
}

$heroManifestPath = Join-Path $OutDir "hero_manifest.json"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($heroManifestPath, ($heroOut | ConvertTo-Json -Depth 16), $utf8NoBom)
Write-Host "[HERO EXPORT DONE] 8/8 full-exterior hero manifests ready at $heroManifestPath"
