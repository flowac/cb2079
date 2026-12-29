<#
.SYNOPSIS
    Changed-file test router for Cyberpunk 2079 (Patch 2.51).

.DESCRIPTION
    Maps changed files (from -Files or git status --porcelain) to offline verification
    gates (verify_2079.ps1 -RunNegativeCompileTest, run_live_tests.ps1 -SelfTest) and
    targeted live GITL scenario subsets wrapped through tools/cp_lock.ps1 -LockProfile gitl_live_test.
#>

[CmdletBinding()]
param(
    [string[]]$Files = @(),
    [string]$GameDir = '',
    [string]$SavedGamesDir = '',
    [string]$SaveFixture = '',
    [switch]$RunLive,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RepoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))

# Resolve changed file list
$changedFiles = New-Object System.Collections.ArrayList
if ($Files.Count -gt 0) {
    foreach ($entry in $Files) {
        if (-not [string]::IsNullOrWhiteSpace($entry)) {
            foreach ($tok in ($entry -split ',')) {
                $t = $tok.Trim().Replace('\', '/')
                if (-not [string]::IsNullOrWhiteSpace($t)) {
                    [void]$changedFiles.Add($t)
                }
            }
        }
    }
} else {
    $gitOut = @(& git -C $RepoRoot status --porcelain 2>$null)
    foreach ($line in $gitOut) {
        if ($line.Length -ge 4) {
            $p = $line.Substring(3).Trim()
            if ($p -match '^.+ -> (.+)$') {
                $p = $Matches[1].Trim()
            }
            if ($p.Length -ge 2 -and $p.StartsWith('"') -and $p.EndsWith('"')) {
                $p = $p.Substring(1, $p.Length - 2).Replace('\"', '"').Replace('\\', '\')
            }
            $p = $p.Replace('\', '/')
            if (-not [string]::IsNullOrWhiteSpace($p)) {
                [void]$changedFiles.Add($p)
            }
        }
    }
}

$needVerify2079 = $false
$needGitlSelfTest = $false
$scenarioSet = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)

foreach ($f in $changedFiles) {
    if ($f -like 'r6/scripts/Edgerunners2079/*' -or $f -like 'r6/tweaks/Edgerunners2079/*' -or $f -eq 'tools/verify_2079.ps1' -or $f -eq 'docs/ARCHITECTURE.md') {
        $needVerify2079 = $true
        [void]$scenarioSet.Add('smoke_systems')
    }
    if ($f -like 'tools/cet_dev_harness/*' -or $f -eq 'tools/run_live_tests.ps1' -or $f -eq 'tools/run_targeted_tests.ps1') {
        $needVerify2079 = $true
        $needGitlSelfTest = $true
        [void]$scenarioSet.Add('smoke_systems')
    }
    if ($f -match 'MeleeWorldSystem|cb2079_zero_ammo') {
        [void]$scenarioSet.Add('zero_ammo_melee')
        [void]$scenarioSet.Add('rg_cyberware_hop_reflex_cam_hp_coinstall')
    }
    if ($f -match 'DriftPhysicsSystem|HudSystem|cb2079_carbon_drift') {
        [void]$scenarioSet.Add('drift_nitrous_hud')
        [void]$scenarioSet.Add('perf_scaling_and_routes')
        [void]$scenarioSet.Add('neon_underglow_and_nos_purge')
        [void]$scenarioSet.Add('cyberware_barrier_hop_and_spike_reflex')
        [void]$scenarioSet.Add('probe_nos_zero_bursts')
        [void]$scenarioSet.Add('probe_nos_wheelie_20_30_camber')
        [void]$scenarioSet.Add('rg_nos_real_keys_and_javelina_wheelie')
        [void]$scenarioSet.Add('rg_cyberware_hop_reflex_cam_hp_coinstall')
    }
    if ($f -match 'AiDriftSystem|cb2079_carbon_drift|cb2079_beater_upgrades|Edgerunners2079Requests') {
        [void]$scenarioSet.Add('ai_rival_drift_prototype')
    }
    if ($f -match 'GarageTuningSystem|GarageUI|BrowserShopUI|cb2079_beater_upgrades') {
        [void]$scenarioSet.Add('beater_tuning_garage_ui')
        [void]$scenarioSet.Add('apartment_browser_modular_shop')
    }
    if ($f -match 'GarageTuningSystem|HoodEcu|EcuLaptopUI|BrowserShopUI|Edgerunners2079_CarMods|build_car_mods_archive|build_allcars_patch_archive|build_decals_pack|build_tire_sidewalls_pack|build_spinner_wheels|cb2079_wheel_sizes|audit_allcars_fitment|solve_allcars_fitment|compare_fitment_truth|fitment_truth|run_blender_parallel|_cr2w_fast_emit|extract_allcars_donors|blender_fitment_daemon|_assemble_donors_manifest') {
        [void]$scenarioSet.Add('hood_ecu_laptop_tuning')
        [void]$scenarioSet.Add('car_mods_16_appearances_ecu_prop')
        [void]$scenarioSet.Add('car_mods_visual_showcase')
        [void]$scenarioSet.Add('neon_underglow_and_nos_purge')
        [void]$scenarioSet.Add('decals_and_wheel_size_ecu')
        [void]$scenarioSet.Add('wheel_offset_and_tire_sidewalls_ecu')
        [void]$scenarioSet.Add('allcars_aero_dual_axle_street_ecu')
        [void]$scenarioSet.Add('aero_styling_double_wing_e2e')
        [void]$scenarioSet.Add('probe_traffic_wheel_size_and_rake')
        [void]$scenarioSet.Add('fix10_real_play_e2e')
        [void]$scenarioSet.Add('rg_ecu_guards_and_aero_ui')
        [void]$scenarioSet.Add('rg_stolen_traffic_drive_and_spinner_20m')
        [void]$scenarioSet.Add('probe_fitment_transform_dump')
        [void]$scenarioSet.Add('probe_visual_fitment_audit')
        [void]$scenarioSet.Add('probe_spinner_lineup_maimai_type66')
        [void]$scenarioSet.Add('probe_wheel_fitment_closeup')
    }
    if ($f -match 'StreetRaceSystem|DriftPhysicsSystem|AiDriftSystem|Edgerunners2079Requests') {
        [void]$scenarioSet.Add('burnout_street_race_and_ncpd_star')
        [void]$scenarioSet.Add('rg_street_race_burnout_and_rivals')
    }
    if ($f -match 'LossAndPursuitSystem|StateSystem') {
        [void]$scenarioSet.Add('loss_submersion_busted_loaner')
    }
    if ($f -match 'PursuitSystem|cb2079_pursuit_roadblocks|build_spike_strip') {
        [void]$scenarioSet.Add('pursuit_hud_roadblock_spikes')
        [void]$scenarioSet.Add('police_db_and_chase_cam')
        [void]$scenarioSet.Add('cyberware_barrier_hop_and_spike_reflex')
        [void]$scenarioSet.Add('rg_pursuit_drive_spikes_knobby_and_db')
    }
    if ($f -match 'StateSystem|BrowserShopUI|EcuLaptopUI|DriftPhysicsSystem|cb2079_carbon_drift') {
        [void]$scenarioSet.Add('police_db_and_chase_cam')
        [void]$scenarioSet.Add('rg_cyberware_hop_reflex_cam_hp_coinstall')
    }
    if ($f -match 'BlacklistSystem') {
        [void]$scenarioSet.Add('blacklist_progression_pinkslip')
        [void]$scenarioSet.Add('perf_scaling_and_routes')
    }
}

if (-not $needVerify2079 -and -not $needGitlSelfTest) {
    $needVerify2079 = $true
    [void]$scenarioSet.Add('smoke_systems')
}

$selectedScenarios = @($scenarioSet | Sort-Object)
$scenariosCsv = $selectedScenarios -join ','

$plannedCommands = New-Object System.Collections.ArrayList
if ($needVerify2079) {
    [void]$plannedCommands.Add('powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\tools\verify_2079.ps1 -RunNegativeCompileTest')
}
if ($needGitlSelfTest) {
    [void]$plannedCommands.Add('powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\tools\run_live_tests.ps1 -SelfTest')
}

function Format-CliDisplay {
    param([string[]]$Tokens)
    $out = New-Object System.Collections.ArrayList
    foreach ($tok in $Tokens) {
        if ($tok -match '\s') {
            [void]$out.Add('"' + $tok + '"')
        } else {
            [void]$out.Add($tok)
        }
    }
    return ($out -join ' ')
}

$liveCmdArgs = @()
$liveCmdDisplay = ''
$innerCmdDisplay = ''
if ($RunLive -or $DryRun) {
    $gameArg = if ([string]::IsNullOrWhiteSpace($GameDir)) { '<GameDir>' } else { $GameDir }
    $savedGamesArg = $SavedGamesDir
    if ([string]::IsNullOrWhiteSpace($savedGamesArg)) {
        if ($RunLive) {
            $savedGamesArg = Join-Path (Join-Path (Join-Path $env:USERPROFILE 'Saved Games') 'CD Projekt Red') 'Cyberpunk 2077'
        } else {
            $savedGamesArg = '<SavedGames>'
        }
    }
    $innerArgs = @(
        '-NoProfile',
        '-NonInteractive',
        '-ExecutionPolicy', 'Bypass',
        '-File', (Join-Path $PSScriptRoot 'run_live_tests.ps1'),
        '-GameDir', $gameArg,
        '-SavedGamesDir', $savedGamesArg,
        '-LaunchGame',
        '-ExitAfterRun',
        '-Scenarios', $scenariosCsv
    )
    if (-not [string]::IsNullOrWhiteSpace($SaveFixture)) {
        $innerArgs += @('-SaveFixture', $SaveFixture)
    }

    $childTokens = @('powershell.exe') + $innerArgs
    $innerCmdDisplay = Format-CliDisplay -Tokens $childTokens

    $cetHarnessArg = if ($gameArg -eq '<GameDir>') {
        '<GameDir>\bin\x64\plugins\cyber_engine_tweaks\mods\Edgerunners2079Dev'
    } else {
        Join-Path $gameArg 'bin\x64\plugins\cyber_engine_tweaks\mods\Edgerunners2079Dev'
    }

    # Only skip cp_lock.ps1 if active parent lease is in the same broker AND holds ALL 4 gitl_live_test resources
    $hasAllGitlLocks = $false
    $heldLocks = [string]$env:CP_LOCK_HELD_RESOURCES
    $heldBroker = [string]$env:CP_LOCK_BROKER_ROOT
    $expectedBroker = [System.IO.Path]::GetFullPath((Join-Path $env:LOCALAPPDATA 'cp_broker')).TrimEnd('\', '/')
    if (-not [string]::IsNullOrWhiteSpace($heldLocks) -and -not [string]::IsNullOrWhiteSpace($heldBroker)) {
        $normHeldBroker = [System.IO.Path]::GetFullPath($heldBroker).TrimEnd('\', '/')
        if ($normHeldBroker.Equals($expectedBroker, [StringComparison]::OrdinalIgnoreCase)) {
            $sha = [System.Security.Cryptography.SHA256]::Create()
            try {
                $wtBytes = [System.Text.Encoding]::UTF8.GetBytes($RepoRoot.TrimEnd('\', '/').ToLowerInvariant())
                $wtHash = ([System.BitConverter]::ToString($sha.ComputeHash($wtBytes))).Replace('-', '').ToLowerInvariant().Substring(0, 16)
            } finally {
                $sha.Dispose()
            }
            $heldSet = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
            foreach ($tok in ($heldLocks -split ',')) {
                if (-not [string]::IsNullOrWhiteSpace($tok)) { [void]$heldSet.Add($tok.Trim()) }
            }
            $wtKey = "workspace:$wtHash"
            if ($heldSet.Contains($wtKey) -and $heldSet.Contains('desktop_ui') -and $heldSet.Contains('game_runtime') -and $heldSet.Contains('gpu_exclusive')) {
                $hasAllGitlLocks = $true
            }
        }
    }

    if (-not $hasAllGitlLocks) {
        $childJson = ConvertTo-Json -InputObject $childTokens -Compress
        $childB64  = [System.Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($childJson))
        $liveCmdArgs = @(
            '-NoProfile',
            '-NonInteractive',
            '-ExecutionPolicy', 'Bypass',
            '-File', (Join-Path $PSScriptRoot 'cp_lock.ps1'),
            'run',
            '-LockProfile', 'gitl_live_test',
            '-Worktree', $RepoRoot,
            '-GameDir', $gameArg,
            '-SavedGamesDir', $savedGamesArg,
            '-CetHarnessDir', $cetHarnessArg,
            '-AcquireTimeoutSeconds', '600',
            '-MaxRunSeconds', '900',
            '-CommandBase64', $childB64
        )
    } else {
        $liveCmdArgs = $innerArgs
    }

    $liveCmdDisplay = Format-CliDisplay -Tokens (@('powershell.exe') + $liveCmdArgs)
}

if ($DryRun) {
    Write-Output ("TARGETED_DRYRUN files={0} scenarios={1}" -f $changedFiles.Count, $scenariosCsv)
    foreach ($c in $plannedCommands) { Write-Output ("  OFFLINE: $c") }
    Write-Output ("  LIVE:    $liveCmdDisplay")
    Write-Output ("  INNER:   $innerCmdDisplay")
    exit 0
}

if ($needVerify2079) {
    & powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'verify_2079.ps1') -RunNegativeCompileTest
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}
if ($needGitlSelfTest) {
    & powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'run_live_tests.ps1') -SelfTest
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}
if ($RunLive) {
    if ([string]::IsNullOrWhiteSpace($GameDir)) {
        [Console]::Error.WriteLine('-GameDir is required when -RunLive is specified.')
        exit 2
    }
    & powershell.exe @liveCmdArgs
    exit $LASTEXITCODE
}

Write-Output ("TARGETED_OFFLINE_PASS scenarios={0}" -f $scenariosCsv)
exit 0
