param(
    [string]$GameDir = "C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077",
    [string]$WkitCli = "",
    [string]$OutDir = ""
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

$localDotnet = Join-Path $env:LOCALAPPDATA "Microsoft\dotnet"
if ([string]::IsNullOrWhiteSpace($env:DOTNET_ROOT) -and (Test-Path -LiteralPath $localDotnet)) {
    $env:DOTNET_ROOT = $localDotnet
}

if ([string]::IsNullOrWhiteSpace($OutDir)) {
    $workBase = if ([string]::IsNullOrWhiteSpace($env:CB2079_WORK_DIR)) {
        Join-Path $env:TEMP "cb2079_blender_work"
    } else {
        $env:CB2079_WORK_DIR
    }
    $OutDir = Join-Path $workBase "hero_bodies"
}
New-Item -ItemType Directory -Path $OutDir -Force | Out-Null

$BaseAppArchive = Join-Path $GameDir "archive\pc\content\basegame_4_appearance.archive"
$Ep1DataArchive = Join-Path $GameDir "archive\pc\ep1\ep1_2_gamedata.archive"
foreach ($reqArch in @($BaseAppArchive, $Ep1DataArchive)) {
    if (-not (Test-Path -LiteralPath $reqArch)) {
        throw "Missing archive: $reqArch"
    }
}

$heroMeshes = @(
    @{ Key = "panam";    File = "v_standard3_thorton_mackinaw_nomad__ext01_body_01.mesh" },
    @{ Key = "judy";     File = "v_standard25_villefort_columbus__ext01_body_01.mesh" },
    @{ Key = "hella";    File = "v_standard2_archer_hella__ext01_body_01.mesh" },
    @{ Key = "maimai";   File = "v_standard2_makigai_maimai__ext01_body_01.mesh" },
    @{ Key = "galena";   File = "v_standard2_thorton_galena__ext01_body_01.mesh" },
    @{ Key = "hozuki";   File = "v_standard2_mizutani_hozuki__ext01_body_01.mesh" },
    @{ Key = "javelina"; File = "v_sport2_quadra_type66_nomad__ext01_body_01.mesh" },
    @{ Key = "rowley";   File = "v_sport2_quadra_type66__ext01_body_01.mesh" }
)

$runGuid = [Guid]::NewGuid().ToString("N").Substring(0, 8)
$tmpUnbundle = Join-Path $env:TEMP ("cb2079_hero_unb_" + $PID + "_" + $runGuid)
$tmpFlat = Join-Path $env:TEMP ("cb2079_hero_flat_" + $PID + "_" + $runGuid)
New-Item -ItemType Directory -Path $tmpUnbundle -Force | Out-Null
New-Item -ItemType Directory -Path $tmpFlat -Force | Out-Null

try {
    $regexParts = @()
    foreach ($h in $heroMeshes) {
        $regexParts += [Regex]::Escape($h.File)
    }
    $rx = "(" + ($regexParts -join "|") + ")$"
    Write-Host "[HERO EXPORT] Unbundling 8 hero body_01.mesh files from basegame_4_appearance + ep1_2_gamedata..."
    $prevEap = $ErrorActionPreference
    try {
        $ErrorActionPreference = "Continue"
        foreach ($arch in @($BaseAppArchive, $Ep1DataArchive)) {
            $out = & $WkitCli "unbundle" $arch "-o" $tmpUnbundle "-r" $rx 2>&1 | Out-String
            if ($LASTEXITCODE -ne 0) {
                throw "WolvenKit unbundle ($arch) failed (exit $LASTEXITCODE):`n$out"
            }
        }
    } finally {
        $ErrorActionPreference = $prevEap
    }

    $foundCount = 0
    foreach ($h in $heroMeshes) {
        $matches = @(Get-ChildItem -Path $tmpUnbundle -Recurse -Filter $h.File -File)
        if ($matches.Count -eq 0) {
            throw "Hero body mesh not found in basegame_4_appearance.archive: $($h.File)"
        }
        $dstMesh = Join-Path $tmpFlat ($h.Key + ".mesh")
        Copy-Item -LiteralPath $matches[0].FullName -Destination $dstMesh -Force
        $foundCount++
    }
    Write-Host "[HERO EXPORT] Found all $foundCount/8 hero body meshes. Exporting to GLB..."

    $prevEap = $ErrorActionPreference
    try {
        $ErrorActionPreference = "Continue"
        $out = & $WkitCli "export" $tmpFlat "-o" $OutDir "--gamepath" $GameDir 2>&1 | Out-String
        if ($LASTEXITCODE -ne 0) {
            throw "WolvenKit export failed (exit $LASTEXITCODE):`n$out"
        }
    } finally {
        $ErrorActionPreference = $prevEap
    }

    foreach ($h in $heroMeshes) {
        $glb = Join-Path $OutDir ($h.Key + ".glb")
        if (-not (Test-Path -LiteralPath $glb)) {
            throw "Expected exported GLB missing: $glb"
        }
        $sz = (Get-Item -LiteralPath $glb).Length
        Write-Host ("  [OK] {0,-10} -> {1} ({2:N0} B)" -f $h.Key, $glb, $sz)
    }
    Write-Host "[HERO EXPORT DONE] 8/8 hero body GLBs ready in $OutDir"
} finally {
    if (Test-Path -LiteralPath $tmpUnbundle) { Remove-Item -LiteralPath $tmpUnbundle -Recurse -Force -ErrorAction SilentlyContinue }
    if (Test-Path -LiteralPath $tmpFlat) { Remove-Item -LiteralPath $tmpFlat -Recurse -Force -ErrorAction SilentlyContinue }
}
