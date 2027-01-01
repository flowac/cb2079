<#
.SYNOPSIS
    Installs pinned Codeware 1.23.1 + Audioware 1.12.3 host runtime into <GameDir>.
.DESCRIPTION
    Copies pinned RED4ext plugin DLLs/data from gitignored release extracts and installs
    the redscript-1.0.5-normalized .reds from the seeded dep_scripts cache so the game's
    REDscript 1.0.5 compiler and offline Check 1 compile byte-identical vendor scripts.
    Never touches mods/ or sibling .bnk/.archive files. Refuses if game is running.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$GameDir
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RepoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$ReleasesDir = Join-Path (Join-Path $RepoRoot 'tools') 'refs'
$ReleasesDir = Join-Path $ReleasesDir 'releases'
$CacheDir = Join-Path (Join-Path $env:LOCALAPPDATA 'cp_broker') 'vanilla_251_cache'

& (Join-Path $PSScriptRoot 'sync_dep_scripts.ps1') -CacheDir $CacheDir -ReleasesDir $ReleasesDir | Out-Null

if (@(Get-Process -Name 'Cyberpunk2077' -ErrorAction SilentlyContinue).Count -gt 0) {
    throw 'Cyberpunk2077.exe is running; refusing dependency install.'
}

$GameFull = [System.IO.Path]::GetFullPath($GameDir).TrimEnd('\', '/')
if (-not [System.IO.Directory]::Exists((Join-Path $GameFull 'red4ext'))) {
    throw "Target is not a RED4ext game directory: $GameFull"
}

$expectedCwHash = '2B50B6F33F8F302C25CDFBBACF16C08C906B81B8E972312EBD0ADAE52AB9993F'
$expectedAwHash = '547846096CAA5F6B4287BA48BF7FF67663882307187CC5696C117D9525A2C755'

$srcCwPlugin = Join-Path $ReleasesDir 'codeware-1.23.1\red4ext\plugins\Codeware'
$srcAwPlugin = Join-Path $ReleasesDir 'audioware-1.12.3\red4ext\plugins\audioware'
$srcAwScripts = Join-Path $ReleasesDir 'audioware-1.12.3\r6\scripts\Audioware'

$dstCwPlugin = Join-Path $GameFull 'red4ext\plugins\Codeware'
$dstAwPlugin = Join-Path $GameFull 'red4ext\plugins\audioware'
$dstAwScripts = Join-Path $GameFull 'r6\scripts\Audioware'
$dstCwScripts = Join-Path $dstCwPlugin 'Scripts'

foreach ($pair in @(
    @($srcCwPlugin, $dstCwPlugin),
    @($srcAwPlugin, $dstAwPlugin),
    @($srcAwScripts, $dstAwScripts)
)) {
    & robocopy.exe $pair[0] $pair[1] /E /NFL /NDL /NJH /NJS /NC /NS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "robocopy failed ($LASTEXITCODE) for $($pair[0])" }
}

$depCache = Join-Path $CacheDir 'dep_scripts'
$cacheCw = Join-Path $depCache 'Codeware'
$cacheAw = Join-Path $depCache 'Audioware'

foreach ($f in @(Get-ChildItem -LiteralPath $cacheCw -Filter '*.reds' -File)) {
    Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $dstCwScripts $f.Name) -Force
}
foreach ($f in @(Get-ChildItem -LiteralPath $cacheAw -Recurse -Filter '*.reds' -File)) {
    $rel = $f.FullName.Substring($cacheAw.Length + 1)
    Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $dstAwScripts $rel) -Force
}

if ((Get-FileHash -LiteralPath (Join-Path $dstCwPlugin 'Codeware.dll') -Algorithm SHA256).Hash -ne $expectedCwHash) {
    throw 'Installed Codeware.dll SHA-256 verification failed.'
}
if ((Get-FileHash -LiteralPath (Join-Path $dstAwPlugin 'audioware.dll') -Algorithm SHA256).Hash -ne $expectedAwHash) {
    throw 'Installed audioware.dll SHA-256 verification failed.'
}

foreach ($f in @(Get-ChildItem -LiteralPath $cacheCw -Filter '*.reds' -File)) {
    $dstF = Join-Path $dstCwScripts $f.Name
    if ((Get-FileHash -LiteralPath $dstF -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash) {
        throw "Installed Codeware script hash mismatch vs dep cache: $($f.Name)"
    }
}
foreach ($f in @(Get-ChildItem -LiteralPath $cacheAw -Recurse -Filter '*.reds' -File)) {
    $rel = $f.FullName.Substring($cacheAw.Length + 1)
    $dstF = Join-Path $dstAwScripts $rel
    if ((Get-FileHash -LiteralPath $dstF -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash) {
        throw "Installed Audioware script hash mismatch vs dep cache: $rel"
    }
}

Write-Output 'AUDIO_DEPS_INSTALL_OK codeware=1.23.1 audioware=1.12.3 scripts_match_dep_cache=true'
