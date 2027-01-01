<#
.SYNOPSIS
    Seeds the pinned Codeware/Audioware offline scc_lib dependency script cache.
.DESCRIPTION
    Copies pinned Codeware 1.23.1 and Audioware 1.12.3 .reds from gitignored release
    extracts into %LOCALAPPDATA%\cp_broker\vanilla_251_cache\dep_scripts\{Codeware,Audioware}
    (or -CacheDir), applying documented offline-only normalizations on the staged copies
    only. Source zips and reference extracts are never modified. Atomic directory swap.
#>
[CmdletBinding()]
param(
    [string]$CacheDir = '',
    [string]$ReleasesDir = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RepoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
if ([string]::IsNullOrWhiteSpace($CacheDir)) {
    $CacheDir = Join-Path (Join-Path $env:LOCALAPPDATA 'cp_broker') 'vanilla_251_cache'
}
if ([string]::IsNullOrWhiteSpace($ReleasesDir)) {
    $ReleasesDir = Join-Path (Join-Path $RepoRoot 'tools') 'refs'
    $ReleasesDir = Join-Path $ReleasesDir 'releases'
}

$expectedCwDllHash = '2B50B6F33F8F302C25CDFBBACF16C08C906B81B8E972312EBD0ADAE52AB9993F'
$expectedAwDllHash = '547846096CAA5F6B4287BA48BF7FF67663882307187CC5696C117D9525A2C755'

$cwSrc = Join-Path $ReleasesDir 'codeware-1.23.1'
$awSrc = Join-Path $ReleasesDir 'audioware-1.12.3'
$cwDll = Join-Path (Join-Path $cwSrc 'red4ext\plugins\Codeware') 'Codeware.dll'
$awDll = Join-Path (Join-Path $awSrc 'red4ext\plugins\audioware') 'audioware.dll'
$cwScripts = Join-Path $cwSrc 'red4ext\plugins\Codeware\Scripts'
$awScripts = Join-Path $awSrc 'r6\scripts\Audioware'

foreach ($p in @($cwDll, $awDll)) {
    if (-not [System.IO.File]::Exists($p)) {
        throw "Pinned release DLL missing: $p (expected pinned extracts under tools/refs/releases/)."
    }
}
if ((Get-FileHash -LiteralPath $cwDll -Algorithm SHA256).Hash -ne $expectedCwDllHash) {
    throw "Codeware.dll SHA-256 mismatch under $cwSrc; expected Codeware 1.23.1 pinned build."
}
if ((Get-FileHash -LiteralPath $awDll -Algorithm SHA256).Hash -ne $expectedAwDllHash) {
    throw "audioware.dll SHA-256 mismatch under $awSrc; expected Audioware 1.12.3 pinned build."
}
if (-not [System.IO.File]::Exists((Join-Path $cwScripts 'Codeware.Global.reds')) -or -not [System.IO.File]::Exists((Join-Path $awScripts 'Natives.reds'))) {
    throw "Dependency .reds missing in pinned release extracts."
}

$CacheFull = [System.IO.Path]::GetFullPath($CacheDir).TrimEnd('\', '/')
if (-not [System.IO.Directory]::Exists($CacheFull)) {
    throw "Vanilla cache dir does not exist: $CacheFull (run init_vanilla_cache.ps1 first)."
}

$workStage = Join-Path $CacheFull ("dep_scripts_stage_{0}_{1}" -f $PID, ([Guid]::NewGuid().ToString('N').Substring(0, 8)))
$cwStage = Join-Path $workStage 'Codeware'
$awStage = Join-Path $workStage 'Audioware'
New-Item -ItemType Directory -Force -Path $cwStage, $awStage | Out-Null

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
try {
    Get-ChildItem -LiteralPath $cwScripts -Filter '*.reds' -File | ForEach-Object {
        Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $cwStage $_.Name) -Force
    }
    foreach ($item in Get-ChildItem -LiteralPath $awScripts -Force) {
        Copy-Item -LiteralPath $item.FullName -Destination $awStage -Recurse -Force
    }
    if (-not [System.IO.File]::Exists((Join-Path $awStage 'Natives.reds'))) {
        throw "Audioware copy failed (Natives.reds missing in stage)."
    }

    $cwGlobalStage = Join-Path $cwStage 'Codeware.Global.reds'
    $cwText = [System.IO.File]::ReadAllText($cwGlobalStage)
    $cwOld = 'public native func GetInnerNode(index: Int32) -> script_ref<worldCookedGenericProxyMeshInnerNode>'
    $cwNew = 'public native func GetInnerNode(index: Int32) -> script_ref<worldCookedMeshInnerNode>'
    $cwHits = [regex]::Matches($cwText, [regex]::Escape($cwOld)).Count
    if ($cwHits -ne 1) {
        throw "Expected exactly 1 Codeware GetInnerNode signature line for offline shim, found $cwHits."
    }
    $cwText = $cwText.Replace($cwOld, $cwNew)
    $cwText = "// Offline scc staging copy (sync_dep_scripts.ps1): GetInnerNode return normalized to vanilla .bk signature.`r`n" + $cwText
    [System.IO.File]::WriteAllText($cwGlobalStage, $cwText, $utf8NoBom)

    $awCbStage = Join-Path $awStage 'Callback.reds'
    $awCbText = [System.IO.File]::ReadAllText($awCbStage)
    $awCbOld = 'board.SetVariant(GetAllBlackboardDefs().UIGameData.HideDialogLine, [this.line.id], true);'
    $awCbNew = "let cbLineIds: array<CRUID> = [this.line.id];`r`n        board.SetVariant(GetAllBlackboardDefs().UIGameData.HideDialogLine, cbLineIds, true);"
    if ([regex]::Matches($awCbText, [regex]::Escape($awCbOld)).Count -ne 1) {
        throw 'Expected Audioware Callback.reds inline array literal not found exactly once.'
    }
    $awCbText = $awCbText.Replace($awCbOld, $awCbNew)
    [System.IO.File]::WriteAllText($awCbStage, $awCbText, $utf8NoBom)

    $awCodStage = Join-Path $awStage 'Codeware.reds'
    $awCodText = [System.IO.File]::ReadAllText($awCodStage)
    $awCodOld = 'board.SetVariant(GetAllBlackboardDefs().UIGameData.ShowDialogLine, ToVariant([line]), true);'
    $awCodNew = "let cbLines: array<scnDialogLineData> = [line];`r`n        board.SetVariant(GetAllBlackboardDefs().UIGameData.ShowDialogLine, cbLines, true);"
    if ([regex]::Matches($awCodText, [regex]::Escape($awCodOld)).Count -ne 1) {
        throw 'Expected Audioware Codeware.reds inline array literal not found exactly once.'
    }
    $awCodText = $awCodText.Replace($awCodOld, $awCodNew)
    [System.IO.File]::WriteAllText($awCodStage, $awCodText, $utf8NoBom)

    $meta = [ordered]@{
        codewareVersion    = '1.23.1'
        audiowareVersion   = '1.12.3'
        codewareDllSha256  = $expectedCwDllHash
        audiowareDllSha256 = $expectedAwDllHash
        offlineShims       = @('Codeware.Global.reds GetInnerNode return type', 'Callback.reds HideDialogLine array literal local', 'Codeware.reds ShowDialogLine array literal local')
    }
    [System.IO.File]::WriteAllText((Join-Path $workStage 'dep_scripts_manifest.json'), ($meta | ConvertTo-Json -Depth 4), $utf8NoBom)

    $target = Join-Path $CacheFull 'dep_scripts'
    $oldBak = Join-Path $CacheFull ("dep_scripts_old_{0}_{1}" -f $PID, ([Guid]::NewGuid().ToString('N').Substring(0, 8)))
    $movedOld = $false
    try {
        if ([System.IO.Directory]::Exists($target)) {
            Move-Item -LiteralPath $target -Destination $oldBak
            $movedOld = $true
        }
        Move-Item -LiteralPath $workStage -Destination $target
    } catch {
        if ($movedOld -and (-not [System.IO.Directory]::Exists($target)) -and [System.IO.Directory]::Exists($oldBak)) {
            Move-Item -LiteralPath $oldBak -Destination $target
        }
        throw
    }
    if ([System.IO.Directory]::Exists($oldBak)) {
        Remove-Item -LiteralPath $oldBak -Recurse -Force -ErrorAction SilentlyContinue
    }
} finally {
    if ([System.IO.Directory]::Exists($workStage)) {
        Remove-Item -LiteralPath $workStage -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Write-Output 'DEP_SYNC_OK codeware=1.23.1 audioware=1.12.3'
