<#
.SYNOPSIS
    Enables, disables, or inspects the optional Melee-Only TweakXL file
    (cb2079_zero_ammo.yaml) for Cyberpunk 2079.
#>

[CmdletBinding()]
param(
    [switch]$Enable,
    [switch]$Disable,
    [switch]$Status,
    [string]$GameDir = '',
    [switch]$Deploy
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$actionCount = 0
if ($Enable)  { $actionCount += 1 }
if ($Disable) { $actionCount += 1 }
if ($Status)  { $actionCount += 1 }
if ($actionCount -eq 0) {
    $Status = $true
} elseif ($actionCount -gt 1) {
    throw 'Specify only one of -Enable, -Disable, or -Status.'
}

$RepoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$OptYaml = Join-Path (Join-Path (Join-Path $RepoRoot 'r6') 'tweaks') 'Edgerunners2079_optional\cb2079_zero_ammo.yaml'
$ActiveYaml = Join-Path (Join-Path (Join-Path $RepoRoot 'r6') 'tweaks') 'Edgerunners2079\cb2079_zero_ammo.yaml'

if (-not [System.IO.File]::Exists($OptYaml)) {
    throw "Missing canonical template: $OptYaml"
}

$gameActiveYaml = ''
if (-not [string]::IsNullOrWhiteSpace($GameDir)) {
    $gameTweaksDir = Join-Path (Join-Path (Join-Path $GameDir 'r6') 'tweaks') 'Edgerunners2079'
    $gameActiveYaml = Join-Path $gameTweaksDir 'cb2079_zero_ammo.yaml'
}

if ($Enable) {
    [System.IO.File]::Copy($OptYaml, $ActiveYaml, $true)
    Write-Output "ENABLED: Copied cb2079_zero_ammo.yaml -> $ActiveYaml"
    if (-not [string]::IsNullOrWhiteSpace($gameActiveYaml)) {
        $gDir = [System.IO.Path]::GetDirectoryName($gameActiveYaml)
        if (-not [System.IO.Directory]::Exists($gDir)) {
            [System.IO.Directory]::CreateDirectory($gDir) | Out-Null
        }
        [System.IO.File]::Copy($OptYaml, $gameActiveYaml, $true)
        Write-Output "ENABLED (GameDir): Copied cb2079_zero_ammo.yaml -> $gameActiveYaml"
    }
    if ($Deploy) {
        $deployScript = Join-Path $PSScriptRoot 'deploy_to_gamedir.ps1'
        if (-not [System.IO.File]::Exists($deployScript)) {
            throw "Deploy script not found: $deployScript"
        }
        if (-not [string]::IsNullOrWhiteSpace($GameDir)) {
            & $deployScript -GameDir $GameDir
        } else {
            & $deployScript
        }
    }
    Write-Output 'Note: Restart Cyberpunk 2077 for TweakXL ammo-loot/recipe/vehicle-disarm changes to take effect.'
    exit 0
}

if ($Disable) {
    if ([System.IO.File]::Exists($ActiveYaml)) {
        [System.IO.File]::Delete($ActiveYaml)
        Write-Output "DISABLED: Removed $ActiveYaml (template preserved in Edgerunners2079_optional)"
    } else {
        Write-Output 'DISABLED: cb2079_zero_ammo.yaml is already absent from r6\tweaks\Edgerunners2079.'
    }
    if (-not [string]::IsNullOrWhiteSpace($gameActiveYaml)) {
        if ([System.IO.File]::Exists($gameActiveYaml)) {
            [System.IO.File]::Delete($gameActiveYaml)
            Write-Output "DISABLED (GameDir): Removed $gameActiveYaml"
        } else {
            Write-Output "DISABLED (GameDir): Already absent at $gameActiveYaml"
        }
    }
    if ($Deploy) {
        $deployScript = Join-Path $PSScriptRoot 'deploy_to_gamedir.ps1'
        if (-not [System.IO.File]::Exists($deployScript)) {
            throw "Deploy script not found: $deployScript"
        }
        if (-not [string]::IsNullOrWhiteSpace($GameDir)) {
            & $deployScript -GameDir $GameDir
        } else {
            & $deployScript
        }
    }
    Write-Output 'Note: Restart Cyberpunk 2077 to restore vanilla ammo loot, crafting recipes, and armed vehicles.'
    exit 0
}

$repoState = if ([System.IO.File]::Exists($ActiveYaml)) { 'ENABLED' } else { 'DISABLED (default)' }
Write-Output ("Melee-Only TweakXL (Repo): {0}" -f $repoState)
if (-not [string]::IsNullOrWhiteSpace($gameActiveYaml)) {
    $gameState = if ([System.IO.File]::Exists($gameActiveYaml)) { 'ENABLED' } else { 'DISABLED (default)' }
    Write-Output ("Melee-Only TweakXL (GameDir): {0}" -f $gameState)
}
exit 0
