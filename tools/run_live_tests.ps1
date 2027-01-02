<#
.SYNOPSIS
    Dev-only CET 1.39 Game-in-the-Loop (GITL) live test orchestrator for Cyberpunk 2079 (Patch 2.51).

.DESCRIPTION
    Coordinates File-RPC v2 with Edgerunners2079Dev, foreground-guarded VK_SPACE
    ("Press Space to Continue", scancode 0x39) dismissal, fail-closed active_save_journal.json
    (schemaVersion: 1) save staging/recovery, managed_game.json (pid, start_time_utc_ticks)
    process ownership checks, DPI-aware 64-pixel black-frame screenshot checks, hang detection,
    log/crash diffing, lock-safe pre-launch -DeployMod, and a 15-check offline -SelfTest suite.
#>

[CmdletBinding()]
param(
    [string]$GameDir = '',
    [string]$SavedGamesDir = '',
    [string]$CetModName = 'Edgerunners2079Dev',
    [string]$SaveFixture = '',
    [string[]]$Scenarios = @('smoke_systems'),
    [switch]$LaunchGame,
    [switch]$DeployMod,
    [switch]$WarmServe,
    [switch]$WarmSend,
    [switch]$ReloadSave,
    [switch]$WarmStatus,
    [switch]$StopWarm,
    [int]$IdleTimeoutSec = 600,
    [switch]$ExitAfterRun,
    [switch]$AllowDestructive,
    [int]$TimeoutSec = 90,
    [int]$HangThresholdSec = 25,
    [int]$MaxRunSeconds = 0,
    [switch]$SelfTest
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$RepoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$CpGitlCommonModule = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\cp-devkit\tools\CpGitlCommon.psm1'))
if (-not [System.IO.File]::Exists($CpGitlCommonModule)) {
    throw "Missing shared CpGitlCommon module: '$CpGitlCommonModule'."
}
Import-Module $CpGitlCommonModule -DisableNameChecking -ErrorAction Stop
$BrokerPaths = Resolve-CpBrokerPaths
$BrokerRoot = $BrokerPaths.BrokerRoot
$BrokerStateDir = $BrokerPaths.StateDir
$ActiveJournalPath = $BrokerPaths.ActiveJournalPath
$ManagedGamePath   = $BrokerPaths.ManagedGamePath
$HumanActivityPath = $BrokerPaths.HumanActivityPath
$LastManagedExitPath = $BrokerPaths.LastManagedExitPath
$script:LiveRunDeadlineUtc = [DateTime]::MaxValue

# Split comma-separated -Scenarios cleanly
$ParsedScenarios = New-Object System.Collections.ArrayList
foreach ($entry in $Scenarios) {
    if (-not [string]::IsNullOrWhiteSpace($entry)) {
        foreach ($tok in ($entry -split ',')) {
            $trim = $tok.Trim()
            if (-not [string]::IsNullOrWhiteSpace($trim)) {
                [void]$ParsedScenarios.Add($trim)
            }
        }
    }
}
$ScenariosList = @($ParsedScenarios)

$DestructiveScenarios = @(
    'beater_tuning_garage_ui',
    'loss_submersion_busted_loaner',
    'blacklist_progression_pinkslip',
    'apartment_browser_modular_shop',
    'perf_scaling_and_routes',
    'hood_ecu_laptop_tuning',
    'car_mods_16_appearances_ecu_prop',
    'car_mods_visual_showcase',
    'neon_underglow_and_nos_purge',
    'decals_and_wheel_size_ecu',
    'wheel_offset_and_tire_sidewalls_ecu',
    'burnout_street_race_and_ncpd_star',
    'pursuit_hud_roadblock_spikes',
    'police_db_and_chase_cam',
    'cyberware_barrier_hop_and_spike_reflex',
    'car_overhaul_e2e',
    'fix10_real_play_e2e',
    'allcars_aero_dual_axle_street_ecu',
    'probe_nos_zero_bursts',
    'probe_nos_wheelie_20_30_camber',
    'probe_traffic_wheel_size_and_rake',
    'aero_styling_double_wing_e2e',
    'qa3_hero_lore_probe',
    'rg_ecu_guards_and_aero_ui',
    'rg_stolen_traffic_drive_and_spinner_20m',
    'probe_visual_fitment_audit',
    'probe_fitment_xform_api_check',
    'probe_fitment_transform_dump',
    'rg_nos_real_keys_and_javelina_wheelie',
    'rg_street_race_burnout_and_rivals',
    'rg_pursuit_drive_spikes_knobby_and_db',
    'rg_cyberware_hop_reflex_cam_hp_coinstall',
    'probe_spinner_lineup_maimai_type66',
    'probe_wheel_fitment_closeup',
    'probe_phase0_ent_appearance_size',
    'probe_ws1_ecu_presets_3tier',
    'probe_ws3_wheelie_sweep',
    'probe_wheel_combo_garbage_truck'
)

$BenignLogErrorPatterns = @(
    'Failed to open file.*user\.ini',
    'RED4ext.*telemetry',
    'TweakXL.*optional'
)

# ===========================================================================
# Utility Helpers (Win32 native helpers provided by CpGitlCommon.psm1 -> CpGitlNativeV1)
# ===========================================================================
function Normalize-FullDir {
    param([string]$Path)
    return [System.IO.Path]::GetFullPath($Path).TrimEnd('\', '/')
}

function Get-JsonProp {
    param([object]$Obj, [string]$Name, [object]$Default = $null)
    if ($null -eq $Obj) { return $Default }
    $p = $Obj.PSObject.Properties[$Name]
    if ($null -eq $p) { return $Default }
    return $p.Value
}

function Write-JsonAtomicHost {
    param([string]$DstPath, [object]$Obj)
    Write-CpJsonAtomic -Path $DstPath -Object $Obj -Depth 10
}

function Resolve-CetHarnessModDir {
    param(
        [string]$CetModsRoot,
        [string]$ExplicitModName = '',
        [string]$Marker = 'Edgerunners2079Dev'
    )
    if (-not [string]::IsNullOrWhiteSpace($ExplicitModName)) {
        $cand = Join-Path $CetModsRoot $ExplicitModName
        if ([System.IO.File]::Exists((Join-Path $cand 'init.lua'))) {
            return $cand
        }
        throw "Specified CET mod folder missing init.lua: $cand"
    }
    if (-not [System.IO.Directory]::Exists($CetModsRoot)) {
        throw "CET mods root does not exist: $CetModsRoot"
    }
    $found = New-Object System.Collections.ArrayList
    foreach ($dir in @(Get-ChildItem -LiteralPath $CetModsRoot -Directory | Sort-Object Name)) {
        $initPath = Join-Path $dir.FullName 'init.lua'
        if ([System.IO.File]::Exists($initPath)) {
            $txt = [System.IO.File]::ReadAllText($initPath)
            if ($txt.IndexOf($Marker, [StringComparison]::Ordinal) -ge 0) {
                [void]$found.Add($dir.FullName)
            }
        }
    }
    if ($found.Count -eq 0) {
        throw "No CET harness folder containing marker '$Marker' found under $CetModsRoot"
    }
    if ($found.Count -gt 1) {
        throw ("Multiple CET harness folders match marker '$Marker' under {0}: {1}" -f $CetModsRoot, ($found -join ', '))
    }
    return [string]$found[0]
}

function Assert-DestructiveGate {
    param(
        [string[]]$RequestedScenarios,
        [bool]$AllowDestructiveFlag,
        [bool]$HasStagedSaveFixture
    )
    foreach ($sc in $RequestedScenarios) {
        if ($DestructiveScenarios -contains $sc) {
            if (-not $AllowDestructiveFlag -and -not $HasStagedSaveFixture) {
                throw "Refusing destructive scenario '$sc' without -AllowDestructive or a staged -SaveFixture."
            }
        }
    }
}

function Test-ProcessHangState {
    [CmdletBinding()]
    param(
        [bool]$IsResponding,
        [double]$UnresponsiveSec,
        [bool]$CheckHeartbeat,
        [double]$HeartbeatAgeSec,
        [double]$ThresholdSec = 25.0
    )
    return (Test-CpProcessHangState -IsResponding $IsResponding -UnresponsiveSec $UnresponsiveSec -CheckHeartbeat $CheckHeartbeat -HeartbeatAgeSec $HeartbeatAgeSec -ThresholdSec $ThresholdSec)
}

function Test-ManagedGameOwnership {
    param(
        [int]$TargetPid,
        [long]$TargetStartUtcTicks,
        [string]$ManagedJsonPath = $ManagedGamePath
    )
    return (Test-CpManagedGameOwnership -TargetPid $TargetPid -TargetStartUtcTicks $TargetStartUtcTicks -RecordPath $ManagedJsonPath)
}

function Stop-ManagedGameProcess {
    param(
        [System.Diagnostics.Process]$Proc,
        [string]$ManagedJsonPath = $ManagedGamePath,
        [long]$ExpectedStartUtcTicks = 0,
        [string]$RunId = '',
        [string]$LastManagedExitPath = $LastManagedExitPath
    )
    if ($null -eq $Proc -or $Proc.HasExited) { return $true }
    $ticks = Get-CpProcessCreationTicks -TargetPid $Proc.Id
    if ($ticks -le 0 -and $ExpectedStartUtcTicks -gt 0) {
        $ticks = $ExpectedStartUtcTicks
    }
    if ($ticks -le 0) {
        try { $ticks = [int64]$Proc.StartTime.ToUniversalTime().ToFileTimeUtc() } catch {}
    }
    if (-not (Test-CpManagedGameOwnership -TargetPid $Proc.Id -TargetStartUtcTicks $ticks -RecordPath $ManagedJsonPath)) {
        throw "Refusing to kill unmanaged Cyberpunk2077.exe PID $($Proc.Id) (not recorded in managed_game.json with matching start_time_utc_ticks)."
    }
    return [bool](Stop-CpManagedCyberpunkProcess -ExpectedPid $Proc.Id -ExpectedFileTimeTicks $ticks -RecordPath $ManagedJsonPath -RunId $RunId -LastManagedExitPath $LastManagedExitPath)
}

# ===========================================================================
# Fail-Closed Save Journal (schemaVersion: 1) + ManualSave-9xx Zero-Overwrite Staging
# ===========================================================================
function Test-ZipSlipSafe {
    param([string]$ZipPath, [string]$DestDir)
    $destFull = (Normalize-FullDir $DestDir) + '\'
    $zip = [System.IO.Compression.ZipFile]::OpenRead($ZipPath)
    try {
        foreach ($entry in $zip.Entries) {
            $target = [System.IO.Path]::GetFullPath((Join-Path $DestDir $entry.FullName))
            if (-not $target.StartsWith($destFull, [StringComparison]::OrdinalIgnoreCase)) {
                return $false
            }
        }
        return $true
    } finally {
        $zip.Dispose()
    }
}

function Get-SaveDirNewestWriteUtcTicks {
    param([string]$DirPath)
    if ([string]::IsNullOrWhiteSpace($DirPath) -or -not [System.IO.Directory]::Exists($DirPath)) { return [long]0 }
    $newest = [long]0
    try {
        foreach ($f in [System.IO.Directory]::GetFiles($DirPath, '*', [System.IO.SearchOption]::AllDirectories)) {
            try {
                $t = [System.IO.File]::GetLastWriteTimeUtc($f).Ticks
                if ($t -gt $newest) { $newest = $t }
            } catch {}
        }
    } catch {}
    if ($newest -le 0) {
        try { $newest = [System.IO.Directory]::GetLastWriteTimeUtc($DirPath).Ticks } catch {}
    }
    return $newest
}

function Write-LastManagedExitRecord {
    param(
        [string]$RecordPath = $LastManagedExitPath,
        [int]$GamePid = 0,
        [long]$StartFileTimeTicks = 0,
        [string]$CurrentRunId = '',
        [long]$ExitUtcTicks = 0,
        [long]$SavesSettledUtcTicks = 0
    )
    Write-CpLastManagedExit -RecordPath $RecordPath -GamePid $GamePid -StartFileTimeTicks $StartFileTimeTicks -RunId $CurrentRunId -ExitUtcTicks $ExitUtcTicks -SavesSettledUtcTicks $SavesSettledUtcTicks
}

function Stage-DisposableSaveFixture {
    param(
        [string]$FixtureDir,
        [string]$TargetSavedGamesDir,
        [string]$JournalPath = $ActiveJournalPath,
        [string]$BackupsDir = '',
        [string]$RunId = ''
    )
    if ([System.IO.File]::Exists($JournalPath)) {
        throw "Refusing save staging: existing active_save_journal.json found at $JournalPath (recover first)."
    }
    if (-not [System.IO.Directory]::Exists($FixtureDir)) {
        throw "SaveFixture directory does not exist: $FixtureDir"
    }
    if (-not [System.IO.Directory]::Exists($TargetSavedGamesDir)) {
        [System.IO.Directory]::CreateDirectory($TargetSavedGamesDir) | Out-Null
    }
    $sgNorm = Normalize-FullDir $TargetSavedGamesDir

    # Pick first unused ManualSave-901..999 (zero-overwrite)
    $slotName = ''
    $slotDir = ''
    for ($n = 901; $n -le 999; $n++) {
        $candName = "ManualSave-$n"
        $candDir = Join-Path $sgNorm $candName
        if (-not [System.IO.Directory]::Exists($candDir)) {
            $slotName = $candName
            $slotDir = $candDir
            break
        }
    }
    if ([string]::IsNullOrWhiteSpace($slotName)) {
        throw "No unused ManualSave-9xx slot available in $sgNorm"
    }

    $runId = if (-not [string]::IsNullOrWhiteSpace($RunId)) { $RunId } else { "{0}_{1}" -f ([DateTime]::UtcNow.ToString('yyyyMMdd_HHmmss')), ([Guid]::NewGuid().ToString('N').Substring(0, 8)) }
    if ([string]::IsNullOrWhiteSpace($BackupsDir)) {
        $BackupsDir = Join-Path ([System.IO.Path]::GetDirectoryName($JournalPath)) 'backups'
    }
    if (-not [System.IO.Directory]::Exists($BackupsDir)) {
        [System.IO.Directory]::CreateDirectory($BackupsDir) | Out-Null
    }
    # Snapshot pre-existing volatile saves into backup zip ONLY when > 0 volatile saves exist
    $volatileDirs = @(Get-ChildItem -LiteralPath $sgNorm -Directory | Where-Object { $_.Name -match '^(AutoSave|QuickSave|PointOfNoReturnSave|EndGameSave)-\d+$' } | Sort-Object Name)
    $volatileNames = @($volatileDirs | ForEach-Object { $_.Name })
    $backupZip = ''
    if ($volatileDirs.Count -gt 0) {
        $backupZip = Join-Path $BackupsDir ($runId + '.zip')
        $zipTmp = Join-Path $env:TEMP ("cb2079_savebak_{0}_{1}" -f $PID, ([Guid]::NewGuid().ToString('N').Substring(0, 8)))
        [System.IO.Directory]::CreateDirectory($zipTmp) | Out-Null
        try {
            foreach ($vd in $volatileDirs) {
                Copy-Item -LiteralPath $vd.FullName -Destination (Join-Path $zipTmp $vd.Name) -Recurse -Force
            }
            [System.IO.Compression.ZipFile]::CreateFromDirectory($zipTmp, $backupZip)
        } finally {
            if ([System.IO.Directory]::Exists($zipTmp)) { [System.IO.Directory]::Delete($zipTmp, $true) }
        }
    }

    # Atomically write active_save_journal.json BEFORE mutating <SavedGames>
    $runStartTicks = [DateTime]::UtcNow.Ticks
    $effMaxRunSec = 900
    $envMaxSec = 0
    if (-not [string]::IsNullOrWhiteSpace($env:CP_LOCK_MAX_RUN_SECONDS) -and [int]::TryParse($env:CP_LOCK_MAX_RUN_SECONDS, [ref]$envMaxSec) -and $envMaxSec -gt 0) {
        $effMaxRunSec = $envMaxSec
    } elseif ($MaxRunSeconds -gt 0) {
        $effMaxRunSec = $MaxRunSeconds
    }
    $runMaxEndTicks = $runStartTicks + ([long]($effMaxRunSec + 120) * 10000000L)
    $journalObj = [ordered]@{
        schemaVersion            = 1
        runId                    = $runId
        savedGamesDir            = $sgNorm
        stagedSlotName           = $slotName
        stagedSlotDir            = $slotDir
        preExistingVolatileSaves = $volatileNames
        backupZipPath            = $backupZip
        runStartUtcTicks         = $runStartTicks
        runMaxEndUtcTicks        = $runMaxEndTicks
    }
    Write-JsonAtomicHost -DstPath $JournalPath -Obj $journalObj

    # Copy fixture files into ManualSave-9xx
    Copy-Item -LiteralPath $FixtureDir -Destination $slotDir -Recurse -Force
    return $journalObj
}

function Invoke-SaveJournalRecovery {
    param(
        [string]$ExpectedSavedGamesDir,
        [string]$JournalPath = $ActiveJournalPath,
        [bool]$AssumeGameAlive = $false,
        [bool]$WitnessedManagedCleanup = $false,
        [string]$StateDir = $BrokerStateDir
    )
    return (Invoke-CpSaveJournalRecovery `
        -JournalPath $JournalPath `
        -ExpectedSavedGamesDir $ExpectedSavedGamesDir `
        -BrokerStateDir $StateDir `
        -GameIsRunning $AssumeGameAlive `
        -WitnessedManagedCleanup $WitnessedManagedCleanup)
}

function Invoke-PruneSaveBackups {
    param(
        [string]$BackupsDir = '',
        [string]$JournalPath = $ActiveJournalPath,
        [string]$ProtectedZipPath = '',
        [int]$KeepLatest = 8
    )
    if ([string]::IsNullOrWhiteSpace($BackupsDir)) {
        $BackupsDir = Join-Path ([System.IO.Path]::GetDirectoryName($JournalPath)) 'backups'
    }
    $protect = if (-not [string]::IsNullOrWhiteSpace($ProtectedZipPath)) { @($ProtectedZipPath) } else { @() }
    return (Invoke-CpPruneSaveBackups -BackupsDir $BackupsDir -JournalPath $JournalPath -KeepLatest $KeepLatest -ProtectPaths $protect)
}

# ===========================================================================
# Log & Crash Diffing
# ===========================================================================
function Get-LogSnapshot {
    param([string[]]$LogPaths, [string]$ReportQueueDir)
    $snap = @{ Files = @{}; Crashes = @() }
    foreach ($lp in $LogPaths) {
        if ([System.IO.File]::Exists($lp)) {
            $fi = New-Object System.IO.FileInfo($lp)
            $firstLine = ''
            try {
                $sr = [System.IO.File]::OpenText($lp)
                try { $firstLine = [string]$sr.ReadLine() } finally { $sr.Dispose() }
            } catch {}
            $snap.Files[$lp] = @{
                Length               = $fi.Length
                CreationTimeUtcTicks = $fi.CreationTimeUtc.Ticks
                FirstLine            = $firstLine
            }
        }
    }
    if (-not [string]::IsNullOrWhiteSpace($ReportQueueDir) -and [System.IO.Directory]::Exists($ReportQueueDir)) {
        $snap.Crashes = @(Get-ChildItem -LiteralPath $ReportQueueDir -Directory -Filter 'Cyberpunk2077-*' -ErrorAction SilentlyContinue | ForEach-Object { $_.Name })
    }
    return $snap
}

function Compare-LogSnapshots {
    param($BeforeSnap, [string[]]$LogPaths, [string]$ReportQueueDir)
    $errorsFound = New-Object System.Collections.ArrayList
    foreach ($lp in $LogPaths) {
        if (-not [System.IO.File]::Exists($lp)) { continue }
        $fi = New-Object System.IO.FileInfo($lp)
        $startOffset = 0L
        if ($BeforeSnap.Files.ContainsKey($lp)) {
            $prev = $BeforeSnap.Files[$lp]
            $curFirst = ''
            try {
                $sr = [System.IO.File]::OpenText($lp)
                try { $curFirst = [string]$sr.ReadLine() } finally { $sr.Dispose() }
            } catch {}
            if ($fi.Length -ge $prev.Length -and $fi.CreationTimeUtc.Ticks -eq $prev.CreationTimeUtcTicks -and $curFirst -eq $prev.FirstLine) {
                $startOffset = $prev.Length
            }
        }
        if ($fi.Length -gt $startOffset) {
            $fs = [System.IO.File]::Open($lp, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
            try {
                $null = $fs.Seek($startOffset, [System.IO.SeekOrigin]::Begin)
                $sr2 = New-Object System.IO.StreamReader($fs)
                $delta = $sr2.ReadToEnd()
                $sr2.Dispose()
            } finally {
                $fs.Dispose()
            }
            foreach ($ln in ($delta -split "`r?`n")) {
                if ($ln -match '\b(ERROR|FATAL|EXCEPTION|CRITICAL)\b') {
                    $benign = $false
                    foreach ($bp in $BenignLogErrorPatterns) {
                        if ($ln -match $bp) { $benign = $true; break }
                    }
                    if (-not $benign) {
                        [void]$errorsFound.Add(("LOG_ERR [{0}] {1}" -f (Split-Path $lp -Leaf), $ln.Trim()))
                    }
                }
            }
        }
    }
    if (-not [string]::IsNullOrWhiteSpace($ReportQueueDir) -and [System.IO.Directory]::Exists($ReportQueueDir)) {
        $nowCrashes = @(Get-ChildItem -LiteralPath $ReportQueueDir -Directory -Filter 'Cyberpunk2077-*' -ErrorAction SilentlyContinue | ForEach-Object { $_.Name })
        foreach ($nc in $nowCrashes) {
            if ($BeforeSnap.Crashes -notcontains $nc) {
                [void]$errorsFound.Add("NEW_CRASH_REPORT: $nc")
            }
        }
    }
    return @($errorsFound)
}

# ===========================================================================
# File-RPC v2 Client
# ===========================================================================
$script:ManagedHeartbeatPid2079 = 0
$script:ManagedHeartbeatTicks2079 = [long]0
$script:ManagedHeartbeatExe2079 = ''
$script:ManagedHeartbeatRunId2079 = ''
$script:LastManagedHeartbeatUtc2079 = [DateTime]::MinValue

function Invoke-MaybeManagedGameHeartbeat2079 {
    if ($script:ManagedHeartbeatPid2079 -le 0 -or $script:ManagedHeartbeatTicks2079 -le 0) { return }
    $now = [DateTime]::UtcNow
    if (($now - $script:LastManagedHeartbeatUtc2079).TotalSeconds -lt 5.0) { return }
    $script:LastManagedHeartbeatUtc2079 = $now
    try {
        Update-CpManagedGameHeartbeat -RecordPath $ManagedGamePath -GamePid $script:ManagedHeartbeatPid2079 -StartFileTimeTicks $script:ManagedHeartbeatTicks2079 -ExePath $script:ManagedHeartbeatExe2079 -RunId $script:ManagedHeartbeatRunId2079
    } catch {}
}

function Invoke-CetRpc {
    param(
        [string]$CetModDir,
        [hashtable]$Payload,
        [int]$RpcTimeoutSec = 60,
        [System.Diagnostics.Process]$GameProc = $null,
        [switch]$RequireProcessAlive,
        [string]$ScreenshotOutDir = '',
        [switch]$AllowLoadingSkipPulse,
        [switch]$CheckHumanPause
    )
    $cmdPath    = Join-Path $CetModDir 'gitl_cmd.json'
    $resPath    = Join-Path $CetModDir 'gitl_result.json'
    $readyPath  = Join-Path $CetModDir 'gitl_ready.json'
    $ssReqPath  = Join-Path $CetModDir 'gitl_screenshot_req.json'
    $ssAckPath  = Join-Path $CetModDir 'gitl_screenshot_ack.json'
    $inReqPath  = Join-Path $CetModDir 'gitl_input_req.json'
    $inAckPath  = Join-Path $CetModDir 'gitl_input_ack.json'

    $reqId = "rpc_" + ([Guid]::NewGuid().ToString('N').Substring(0, 10))
    $Payload['id'] = $reqId
    if ([System.IO.File]::Exists($resPath)) { [System.IO.File]::Delete($resPath) }
    Write-JsonAtomicHost -DstPath $cmdPath -Obj $Payload

    $lastSpaceUtc = [DateTime]::MinValue
    $deadline = [DateTime]::UtcNow.AddSeconds($RpcTimeoutSec)
    $hangLastCpu = -1.0
    $hangLastProgressUtc = [DateTime]::UtcNow
    while ([DateTime]::UtcNow -lt $deadline) {
        Invoke-MaybeManagedGameHeartbeat2079
        if ($CheckHumanPause -and [System.IO.File]::Exists($BrokerPaths.HumanPausePath)) {
            throw 'HUMAN_PAUSE_TRIGGERED'
        }
        if ([DateTime]::UtcNow -gt $script:LiveRunDeadlineUtc) {
            throw "Wall-clock ceiling (-MaxRunSeconds $MaxRunSeconds) exceeded while awaiting RPC action '$($Payload['action'])'."
        }
        if ($RequireProcessAlive -and ($null -eq $GameProc -or $GameProc.HasExited)) {
            throw "Game process exited while awaiting RPC response for action '$($Payload['action'])'."
        }
        if ($RequireProcessAlive -and $null -ne $GameProc -and -not $GameProc.HasExited -and $HangThresholdSec -gt 0) {
            try {
                $GameProc.Refresh()
                $curCpu = [double]$GameProc.TotalProcessorTime.TotalSeconds
                if ($hangLastCpu -lt 0.0 -or ($curCpu - $hangLastCpu) -gt 0.02) {
                    $hangLastCpu = $curCpu
                    $hangLastProgressUtc = [DateTime]::UtcNow
                }
                $hbMtime = if ([System.IO.File]::Exists($readyPath)) { [System.IO.File]::GetLastWriteTimeUtc($readyPath) } else { [DateTime]::MinValue }
                if ($hbMtime -gt $hangLastProgressUtc) { $hangLastProgressUtc = $hbMtime }
                $stalledSec = ([DateTime]::UtcNow - $hangLastProgressUtc).TotalSeconds
                $unrespSec = if (-not $GameProc.Responding) { $stalledSec } else { 0.0 }
                $hangState = Test-ProcessHangState -IsResponding $GameProc.Responding -UnresponsiveSec $unrespSec -CheckHeartbeat $true -HeartbeatAgeSec $stalledSec -ThresholdSec $HangThresholdSec
                if ($hangState.IsHung) {
                    throw "Process hang detected ($($hangState.Reason)) during RPC action '$($Payload['action'])'."
                }
            } catch {
                if ($_.Exception.Message -match 'hang detected') { throw }
            }
        }
        # Hands-free Press-Space-to-Continue dismissal during save loads / loading screens (throttled >= 1.5s)
        if ($AllowLoadingSkipPulse -and $null -ne $GameProc -and -not $GameProc.HasExited -and ([DateTime]::UtcNow - $lastSpaceUtc).TotalSeconds -ge 1.5) {
            if ([System.IO.File]::Exists($readyPath)) {
                try {
                    $hb = Get-Content -Path $readyPath -Raw | ConvertFrom-Json
                    $simAdv = [bool](Get-JsonProp $hb 'simAdvancing' $false)
                    $onMenu = [bool](Get-JsonProp $hb 'onMainMenu' $false)
                    $preGame = [bool](Get-JsonProp $hb 'isPreGame' $false)
                    $needsSpace = (-not $simAdv) -and (-not $onMenu) -and (
                        [bool](Get-JsonProp $hb 'inEngagement' $false) -or
                        [bool](Get-JsonProp $hb 'inInitUser' $false) -or
                        [bool](Get-JsonProp $hb 'loadingSkipReady' $false) -or
                        [bool](Get-JsonProp $hb 'inInitialLoading' $false) -or
                        (-not $preGame)
                    )
                    if ($needsSpace) {
                        $GameProc.Refresh()
                        if ($GameProc.MainWindowHandle -ne [IntPtr]::Zero) {
                            $null = Send-CpSpacePulse -Hwnd $GameProc.MainWindowHandle -TryActivate $true
                            $lastSpaceUtc = [DateTime]::UtcNow
                        }
                    }
                } catch {}
            }
        }
        # Handle Lua screenshot handshake if requested
        if ([System.IO.File]::Exists($ssReqPath)) {
            try {
                $ssReq = Get-Content -Path $ssReqPath -Raw | ConvertFrom-Json
                [System.IO.File]::Delete($ssReqPath)
                $ssOk = $false
                if ($null -ne $GameProc -and -not $GameProc.HasExited -and -not [string]::IsNullOrWhiteSpace($ScreenshotOutDir)) {
                    $GameProc.Refresh()
                    $ssHwnd = $GameProc.MainWindowHandle
                    $pngName = "{0}_{1}.png" -f (Get-JsonProp $ssReq 'scenario' 'sc'), (Get-JsonProp $ssReq 'phase' 'p')
                    $ssOk = Capture-CpGameWindowPng -Hwnd $ssHwnd -OutPath (Join-Path $ScreenshotOutDir $pngName) -MaxAttempts 16 -SleepMs 250
                    if (-not $ssOk) {
                        Write-Host ("[GITL-SS-FAIL] png={0} hwnd={1} hasExited={2}" -f $pngName, $ssHwnd, $GameProc.HasExited)
                    }
                }
                Write-JsonAtomicHost -DstPath $ssAckPath -Obj ([ordered]@{
                    id    = (Get-JsonProp $ssReq 'id' '')
                    phase = (Get-JsonProp $ssReq 'phase' '')
                    ok    = $ssOk
                })
            } catch {}
        }
        # Handle Lua physical key-pulse / chord-hold / mouse handshake if requested
        if ([System.IO.File]::Exists($inReqPath)) {
            try {
                $inReq = Get-Content -Path $inReqPath -Raw | ConvertFrom-Json
                [System.IO.File]::Delete($inReqPath)
                $inOk = $false
                $keyName = [string](Get-JsonProp $inReq 'key' '')
                $vkVal = [int](Get-JsonProp $inReq 'vk' 0)
                $scanVal = [int](Get-JsonProp $inReq 'scan' 0)
                $isExt = [bool](Get-JsonProp $inReq 'isExtended' $false)
                $holdMs = [int](Get-JsonProp $inReq 'holdMs' 0)
                $staggerMs = [int](Get-JsonProp $inReq 'staggerMs' 0)
                $keysArr = Get-JsonProp $inReq 'keys' $null
                $mouseDx = [int](Get-JsonProp $inReq 'mouseDx' 0)
                $mouseDy = [int](Get-JsonProp $inReq 'mouseDy' 0)
                $mouseSteps = [int](Get-JsonProp $inReq 'mouseSteps' 1)
                $mouseBtn = [string](Get-JsonProp $inReq 'mouseButton' '')

                $resolveKeySpec = {
                    param([string]$kName)
                    switch ($kName.ToUpperInvariant()) {
                        'R'      { return @{ vk = 0x52; scan = 0x13; ext = $false } }
                        'W'      { return @{ vk = 0x57; scan = 0x11; ext = $false } }
                        'S'      { return @{ vk = 0x53; scan = 0x1F; ext = $false } }
                        'A'      { return @{ vk = 0x41; scan = 0x1E; ext = $false } }
                        'D'      { return @{ vk = 0x44; scan = 0x20; ext = $false } }
                        'E'      { return @{ vk = 0x45; scan = 0x12; ext = $false } }
                        'F'      { return @{ vk = 0x46; scan = 0x21; ext = $false } }
                        'Q'      { return @{ vk = 0x51; scan = 0x10; ext = $false } }
                        'Z'      { return @{ vk = 0x5A; scan = 0x2C; ext = $false } }
                        'B'      { return @{ vk = 0x42; scan = 0x30; ext = $false } }
                        'ALT'    { return @{ vk = 0xA4; scan = 0x38; ext = $false } }
                        '1'      { return @{ vk = 0x31; scan = 0x02; ext = $false } }
                        'LSHIFT' { return @{ vk = 0xA0; scan = 0x2A; ext = $false } }
                        'LCTRL'  { return @{ vk = 0xA2; scan = 0x1D; ext = $false } }
                        'CAPS'   { return @{ vk = 0x14; scan = 0x3A; ext = $false } }
                        'TAB'    { return @{ vk = 0x09; scan = 0x0F; ext = $false } }
                        'ESC'    { return @{ vk = 0x1B; scan = 0x01; ext = $false } }
                        'ESCAPE' { return @{ vk = 0x1B; scan = 0x01; ext = $false } }
                        'SPACE'  { return @{ vk = 0x20; scan = 0x39; ext = $false } }
                        default  { return $null }
                    }
                }

                if (-not ('Cb2079SendInputV2' -as [type])) {
                    Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
using System.Threading;
public static class Cb2079SendInputV2 {
    [StructLayout(LayoutKind.Sequential)]
    public struct INPUT {
        public uint type;
        public INPUTUNION u;
    }
    [StructLayout(LayoutKind.Explicit)]
    public struct INPUTUNION {
        [FieldOffset(0)] public MOUSEINPUT mi;
        [FieldOffset(0)] public KEYBDINPUT ki;
    }
    [StructLayout(LayoutKind.Sequential)]
    public struct MOUSEINPUT {
        public int dx;
        public int dy;
        public uint mouseData;
        public uint dwFlags;
        public uint time;
        public IntPtr dwExtraInfo;
    }
    [StructLayout(LayoutKind.Sequential)]
    public struct KEYBDINPUT {
        public ushort wVk;
        public ushort wScan;
        public uint dwFlags;
        public uint time;
        public IntPtr dwExtraInfo;
    }
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll", SetLastError = true)] public static extern uint SendInput(uint nInputs, INPUT[] pInputs, int cbSize);

    private static void SendKeyScan(ushort scan, bool isExt, bool keyUp) {
        INPUT[] arr = new INPUT[1];
        arr[0].type = 1; // INPUT_KEYBOARD
        arr[0].u.ki.wVk = 0;
        arr[0].u.ki.wScan = scan;
        uint flags = 0x0008; // KEYEVENTF_SCANCODE
        if (isExt) flags |= 0x0001; // KEYEVENTF_EXTENDEDKEY
        if (keyUp) flags |= 0x0002; // KEYEVENTF_KEYUP
        arr[0].u.ki.dwFlags = flags;
        SendInput(1, arr, Marshal.SizeOf(typeof(INPUT)));
    }

    public static bool HoldChord(IntPtr hwnd, ushort[] scans, bool[] isExts, int holdMs, int staggerMs) {
        if (hwnd == IntPtr.Zero || scans == null || scans.Length == 0) return false;
        ShowWindow(hwnd, 9);
        SetForegroundWindow(hwnd);
        Thread.Sleep(30);
        int clampedHold = Math.Max(40, Math.Min(holdMs, 8000));
        int clampedStagger = Math.Max(0, Math.Min(staggerMs, 2000));
        for (int i = 0; i < scans.Length; i++) {
            bool ext = (isExts != null && i < isExts.Length) ? isExts[i] : false;
            SendKeyScan(scans[i], ext, false);
            if (clampedStagger > 0 && i + 1 < scans.Length) {
                Thread.Sleep(clampedStagger);
            }
        }
        Thread.Sleep(clampedHold);
        for (int i = scans.Length - 1; i >= 0; i--) {
            bool ext = (isExts != null && i < isExts.Length) ? isExts[i] : false;
            SendKeyScan(scans[i], ext, true);
        }
        return true;
    }

    public static bool MouseAction(IntPtr hwnd, int dx, int dy, int steps, string button, int holdMs) {
        if (hwnd == IntPtr.Zero) return false;
        ShowWindow(hwnd, 9);
        SetForegroundWindow(hwnd);
        Thread.Sleep(30);
        int nSteps = Math.Max(1, Math.Min(steps, 60));
        if (dx != 0 || dy != 0) {
            int stepDx = dx / nSteps;
            int stepDy = dy / nSteps;
            int remDx = dx - (stepDx * nSteps);
            int remDy = dy - (stepDy * nSteps);
            for (int i = 0; i < nSteps; i++) {
                INPUT[] mv = new INPUT[1];
                mv[0].type = 0; // INPUT_MOUSE
                mv[0].u.mi.dx = stepDx + (i == nSteps - 1 ? remDx : 0);
                mv[0].u.mi.dy = stepDy + (i == nSteps - 1 ? remDy : 0);
                mv[0].u.mi.dwFlags = 0x0001; // MOUSEEVENTF_MOVE
                SendInput(1, mv, Marshal.SizeOf(typeof(INPUT)));
                if (nSteps > 1) Thread.Sleep(16);
            }
        }
        if (!string.IsNullOrEmpty(button)) {
            string b = button.ToUpperInvariant();
            uint downFlag = (b == "RIGHT") ? 0x0008u : 0x0002u;
            uint upFlag = (b == "RIGHT") ? 0x0010u : 0x0004u;
            INPUT[] dn = new INPUT[1];
            dn[0].type = 0;
            dn[0].u.mi.dwFlags = downFlag;
            SendInput(1, dn, Marshal.SizeOf(typeof(INPUT)));
            Thread.Sleep(Math.Max(50, Math.Min(holdMs > 0 ? holdMs : 80, 6000)));
            INPUT[] up = new INPUT[1];
            up[0].type = 0;
            up[0].u.mi.dwFlags = upFlag;
            SendInput(1, up, Marshal.SizeOf(typeof(INPUT)));
        }
        return true;
    }
}
"@
                }

                if ($null -ne $GameProc -and -not $GameProc.HasExited) {
                    $GameProc.Refresh()
                    $inHwnd = $GameProc.MainWindowHandle
                    if ($inHwnd -ne [IntPtr]::Zero -and ('CpGitlNativeV1' -as [type])) {
                        [void][CpGitlNativeV1]::ForceForegroundWindow($inHwnd)
                    }
                    if (($mouseDx -ne 0) -or ($mouseDy -ne 0) -or (-not [string]::IsNullOrWhiteSpace($mouseBtn))) {
                        $inOk = [Cb2079SendInputV2]::MouseAction($inHwnd, $mouseDx, $mouseDy, $mouseSteps, $mouseBtn, $holdMs)
                    } elseif ($null -ne $keysArr -and @($keysArr).Count -gt 0) {
                        $scanList = New-Object System.Collections.Generic.List[uint16]
                        $extList  = New-Object System.Collections.Generic.List[bool]
                        foreach ($kItem in @($keysArr)) {
                            $resolved = & $resolveKeySpec ([string]$kItem)
                            if ($null -ne $resolved) {
                                $scanList.Add([uint16]$resolved.scan) | Out-Null
                                $extList.Add([bool]$resolved.ext) | Out-Null
                            }
                        }
                        if ($scanList.Count -gt 0) {
                            $inOk = [Cb2079SendInputV2]::HoldChord($inHwnd, $scanList.ToArray(), $extList.ToArray(), $holdMs, $staggerMs)
                        }
                    } else {
                        if ($vkVal -le 0 -and -not [string]::IsNullOrWhiteSpace($keyName)) {
                            $resolved = & $resolveKeySpec $keyName
                            if ($null -ne $resolved) {
                                $vkVal = [int]$resolved.vk
                                $scanVal = [int]$resolved.scan
                                $isExt = [bool]$resolved.ext
                            }
                        }
                        if ($scanVal -gt 0 -and $holdMs -gt 0) {
                            $inOk = [Cb2079SendInputV2]::HoldChord($inHwnd, [uint16[]]@([uint16]$scanVal), [bool[]]@($isExt), $holdMs, 0)
                        } elseif ($vkVal -gt 0) {
                            $inOk = Send-CpKeyPulse -Hwnd $inHwnd -Vk ([uint16]$vkVal) -Scan ([uint16]$scanVal) -IsExtended $isExt -TryActivate $true
                        }
                    }
                    if (-not $inOk) {
                        Write-Host ("[GITL-KEY-FAIL] key={0} vk={1} scan={2} holdMs={3} hwnd={4} hasExited={5}" -f $keyName, $vkVal, $scanVal, $holdMs, $inHwnd, $GameProc.HasExited)
                    }
                }
                Write-JsonAtomicHost -DstPath $inAckPath -Obj ([ordered]@{
                    id  = (Get-JsonProp $inReq 'id' '')
                    key = $keyName
                    ok  = $inOk
                })
            } catch {}
        }
        if ([System.IO.File]::Exists($resPath)) {
            Start-Sleep -Milliseconds 100
            $res = Get-Content -Path $resPath -Raw | ConvertFrom-Json
            if ([string](Get-JsonProp $res 'id' '') -eq $reqId) {
                [System.IO.File]::Delete($resPath)
                return $res
            }
        }
        Start-Sleep -Milliseconds 150
    }
    throw "RPC timeout after ${RpcTimeoutSec}s waiting for action '$($Payload['action'])'."
}

# ===========================================================================
# Offline -SelfTest Suite (8 Isolated Checks in Unique %TEMP% Dir)
# ===========================================================================
function Assert-Cb2079AudioPluginPreFlight {
    param(
        [Parameter(Mandatory = $true)][string]$TargetGameDir,
        [string]$ExpectedCodewareSha256 = '2B50B6F33F8F302C25CDFBBACF16C08C906B81B8E972312EBD0ADAE52AB9993F',
        [string]$ExpectedAudiowareSha256 = '547846096CAA5F6B4287BA48BF7FF67663882307187CC5696C117D9525A2C755'
    )
    $cwDllPath = Join-Path $TargetGameDir 'red4ext\plugins\Codeware\Codeware.dll'
    $awDllPath = Join-Path $TargetGameDir 'red4ext\plugins\audioware\audioware.dll'
    $cwScriptPath = Join-Path $TargetGameDir 'red4ext\plugins\Codeware\Scripts\Codeware.Global.reds'
    $awScriptPath = Join-Path $TargetGameDir 'r6\scripts\Audioware\Natives.reds'
    foreach ($fp in @($cwDllPath, $awDllPath, $cwScriptPath, $awScriptPath)) {
        if (-not [System.IO.File]::Exists($fp)) {
            throw "PRE_FLIGHT_DEP_FAIL missing pinned dependency file: $fp"
        }
    }
    $cwHash = (Get-FileHash -LiteralPath $cwDllPath -Algorithm SHA256).Hash
    $awHash = (Get-FileHash -LiteralPath $awDllPath -Algorithm SHA256).Hash
    if (-not $cwHash.Equals($ExpectedCodewareSha256, [StringComparison]::OrdinalIgnoreCase)) {
        throw "PRE_FLIGHT_DEP_FAIL Codeware.dll SHA-256 mismatch (expected $ExpectedCodewareSha256, got $cwHash)"
    }
    if (-not $awHash.Equals($ExpectedAudiowareSha256, [StringComparison]::OrdinalIgnoreCase)) {
        throw "PRE_FLIGHT_DEP_FAIL audioware.dll SHA-256 mismatch (expected $ExpectedAudiowareSha256, got $awHash)"
    }
    return $true
}

function Assert-Cb2079DeployModMode {
    param(
        [bool]$DeployModFlag,
        [bool]$LaunchGameFlag,
        [bool]$WarmServeFlag,
        [bool]$WarmSendFlag,
        [bool]$WarmStatusFlag,
        [bool]$StopWarmFlag
    )
    if (-not $DeployModFlag) { return $true }
    if ($WarmSendFlag -or $WarmStatusFlag -or $StopWarmFlag) {
        throw 'Refusing -DeployMod with warm client mode (-WarmSend/-WarmStatus/-StopWarm): warm client commands must not touch <GameDir>. Run -StopWarm and restart -WarmServe -DeployMod or -LaunchGame -DeployMod inside cp_lock.ps1 gitl_live_test.'
    }
    if (-not $LaunchGameFlag -and -not $WarmServeFlag) {
        throw 'Refusing -DeployMod without -LaunchGame or -WarmServe: mod deployment is only permitted prior to game launch inside a gitl_live_test lease.'
    }
    return $true
}

function Test-Cb2079NoRunningGamePreLaunch {
    param(
        [string]$GameProcessName = 'Cyberpunk2077',
        [string]$ManagedJsonPath = $ManagedGamePath,
        [string]$ActivityJsonPath = $HumanActivityPath
    )
    $existingGameProcs = @(Get-Process -Name $GameProcessName -ErrorAction SilentlyContinue)
    if ($existingGameProcs.Count -eq 0) {
        return [pscustomobject]@{ Ok = $true; Pid = 0 }
    }
    $unmProc = $existingGameProcs[0]
    $unmTicks = Get-CpProcessCreationTicks -TargetPid $unmProc.Id
    if ($unmTicks -le 0) {
        try { $unmTicks = $unmProc.StartTime.ToUniversalTime().ToFileTimeUtc() } catch {}
    }
    if (-not (Test-ManagedGameOwnership -TargetPid $unmProc.Id -TargetStartUtcTicks $unmTicks -ManagedJsonPath $ManagedJsonPath)) {
        $nowUtc = [DateTime]::UtcNow
        try {
            Write-JsonAtomicHost -DstPath $ActivityJsonPath -Obj ([ordered]@{
                schemaVersion                   = 1
                last_seen_unmanaged_pid         = [int]$unmProc.Id
                last_seen_unmanaged_start_ticks = $unmTicks
                last_seen_unmanaged_utc_ticks   = $nowUtc.Ticks
                last_seen_unmanaged_utc         = $nowUtc.ToString('o')
                cooldown_until_utc_ticks        = ($nowUtc.Ticks + 300000000L)
                last_source                     = 'process'
            })
        } catch {}
    }
    return [pscustomobject]@{ Ok = $false; Pid = [int]$unmProc.Id }
}

function Invoke-Cb2079PreLaunchDeployMod {
    param(
        [Parameter(Mandatory = $true)][string]$TargetGameDir,
        [string]$SourceDir = $RepoRoot,
        [string]$ActiveCetModName = 'Edgerunners2079Dev',
        [string]$TargetBrokerRoot = $BrokerRoot,
        [string]$TargetSavedGamesDir = '',
        [string]$DeployScriptPath = '',
        [string]$GameProcessName = 'Cyberpunk2077',
        [int]$CooldownSeconds = 30
    )
    if ([string]::IsNullOrWhiteSpace($DeployScriptPath)) {
        $DeployScriptPath = Join-Path $PSScriptRoot 'deploy_to_gamedir.ps1'
    }
    if (-not [System.IO.File]::Exists($DeployScriptPath)) {
        throw "Missing deploy script for -DeployMod: $DeployScriptPath"
    }
    $argList = New-Object System.Collections.ArrayList
    [void]$argList.Add('-NoProfile')
    [void]$argList.Add('-ExecutionPolicy')
    [void]$argList.Add('Bypass')
    [void]$argList.Add('-File')
    [void]$argList.Add($DeployScriptPath)
    [void]$argList.Add('-SourceDir')
    [void]$argList.Add($SourceDir)
    [void]$argList.Add('-GameDir')
    [void]$argList.Add($TargetGameDir)
    [void]$argList.Add('-CetModName')
    [void]$argList.Add($ActiveCetModName)
    [void]$argList.Add('-GameProcessName')
    [void]$argList.Add($GameProcessName)
    [void]$argList.Add('-CooldownSeconds')
    [void]$argList.Add([string]$CooldownSeconds)
    if (-not [string]::IsNullOrWhiteSpace($TargetBrokerRoot)) {
        [void]$argList.Add('-BrokerRoot')
        [void]$argList.Add($TargetBrokerRoot)
    }
    if (-not [string]::IsNullOrWhiteSpace($TargetSavedGamesDir)) {
        [void]$argList.Add('-SavedGamesDir')
        [void]$argList.Add($TargetSavedGamesDir)
    }

    $prevEap = $ErrorActionPreference
    $outLines = @()
    $depExit = 1
    try {
        $ErrorActionPreference = 'Continue'
        $outLines = @(& powershell.exe @argList 2>&1)
        $depExit = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prevEap
    }
    return [pscustomobject]@{
        ExitCode = [int]$depExit
        Output   = (@($outLines | ForEach-Object { $_.ToString() }) -join "`n").Trim()
    }
}

function Invoke-Cb2079PreLaunchPrep {
    param(
        [Parameter(Mandatory = $true)][string]$TargetGameDir,
        [bool]$DeployModFlag = $false,
        [string]$SourceDir = $RepoRoot,
        [string]$SourceHarnessDir = '',
        [string]$ActiveCetModName = 'Edgerunners2079Dev',
        [string]$TargetBrokerRoot = $BrokerRoot,
        [string]$TargetSavedGamesDir = '',
        [string]$ManagedJsonPath = $ManagedGamePath,
        [string]$ActivityJsonPath = $HumanActivityPath,
        [string]$DeployScriptPath = '',
        [string]$GameProcessName = 'Cyberpunk2077',
        [int]$CooldownSeconds = 30,
        [string]$ExpectedCodewareSha256 = '',
        [string]$ExpectedAudiowareSha256 = ''
    )
    if ([string]::IsNullOrWhiteSpace($SourceHarnessDir)) {
        $SourceHarnessDir = Join-Path $PSScriptRoot 'cet_dev_harness'
    }

    $preGameChk = Test-Cb2079NoRunningGamePreLaunch `
        -GameProcessName $GameProcessName `
        -ManagedJsonPath $ManagedJsonPath `
        -ActivityJsonPath $ActivityJsonPath
    if (-not $preGameChk.Ok) {
        return [pscustomobject]@{
            ExitCode         = 21
            Error            = "Refusing -LaunchGame: ${GameProcessName}.exe is already running (PID $($preGameChk.Pid))."
            Deployed         = $false
            DeployOutput     = ''
            AudioPreFlightOk = $false
            CetHarnessStaged = $false
        }
    }

    $deployOutput = ''
    $deployed = $false
    if ($DeployModFlag) {
        $depRes = Invoke-Cb2079PreLaunchDeployMod `
            -TargetGameDir $TargetGameDir `
            -SourceDir $SourceDir `
            -ActiveCetModName $ActiveCetModName `
            -TargetBrokerRoot $TargetBrokerRoot `
            -TargetSavedGamesDir $TargetSavedGamesDir `
            -DeployScriptPath $DeployScriptPath `
            -GameProcessName $GameProcessName `
            -CooldownSeconds $CooldownSeconds
        $deployOutput = $depRes.Output
        if ($depRes.ExitCode -ne 0) {
            return [pscustomobject]@{
                ExitCode         = [int]$depRes.ExitCode
                Error            = "DEPLOY_MOD_FAIL exit=$($depRes.ExitCode)"
                Deployed         = $false
                DeployOutput     = $deployOutput
                AudioPreFlightOk = $false
                CetHarnessStaged = $false
            }
        }
        $deployed = $true
    }

    $afArgs = @{ TargetGameDir = $TargetGameDir }
    if (-not [string]::IsNullOrWhiteSpace($ExpectedCodewareSha256)) {
        $afArgs['ExpectedCodewareSha256'] = $ExpectedCodewareSha256
    }
    if (-not [string]::IsNullOrWhiteSpace($ExpectedAudiowareSha256)) {
        $afArgs['ExpectedAudiowareSha256'] = $ExpectedAudiowareSha256
    }
    $null = Assert-Cb2079AudioPluginPreFlight @afArgs

    $null = Sync-CpExclusiveCetHarness -GameDir $TargetGameDir -SourceHarnessDir $SourceHarnessDir -ActiveCetModName $ActiveCetModName

    return [pscustomobject]@{
        ExitCode         = 0
        Error            = ''
        Deployed         = $deployed
        DeployOutput     = $deployOutput
        AudioPreFlightOk = $true
        CetHarnessStaged = $true
    }
}

if ($SelfTest) {    $stRoot = Join-Path $env:TEMP ("cb2079_gitl_selftest_{0}_{1}" -f $PID, ([Guid]::NewGuid().ToString('N').Substring(0, 8)))
    [System.IO.Directory]::CreateDirectory($stRoot) | Out-Null
    $stFailures = New-Object System.Collections.ArrayList

    try {
        # Check 1: Resolve-CetHarnessModDir (0, 1, 2 matches)
        $mods0 = Join-Path $stRoot 'mods0'; [System.IO.Directory]::CreateDirectory($mods0) | Out-Null
        $threw0 = $false
        try { $null = Resolve-CetHarnessModDir -CetModsRoot $mods0 } catch { $threw0 = $true }
        if (-not $threw0) { [void]$stFailures.Add('ST1.0 Expected throw on 0 matches') }

        $mods1 = Join-Path $stRoot 'mods1'
        $m1a = Join-Path $mods1 'Edgerunners2079Dev'; [System.IO.Directory]::CreateDirectory($m1a) | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $m1a 'init.lua'), 'local MOD_MARKER = "Edgerunners2079Dev"')
        $res1 = Resolve-CetHarnessModDir -CetModsRoot $mods1
        if ($res1 -ne $m1a) { [void]$stFailures.Add("ST1.1 Expected $m1a got $res1") }

        $m1b = Join-Path $mods1 'DuplicateMod'; [System.IO.Directory]::CreateDirectory($m1b) | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $m1b 'init.lua'), 'local MOD_MARKER = "Edgerunners2079Dev"')
        $threw2 = $false
        try { $null = Resolve-CetHarnessModDir -CetModsRoot $mods1 } catch { $threw2 = $true }
        if (-not $threw2) { [void]$stFailures.Add('ST1.2 Expected throw on 2 matches') }

        # Check 2: Log diff truncation/rotation + benign allowlist + ReportQueue
        $logFile = Join-Path $stRoot 'test.log'
        $rqDir   = Join-Path $stRoot 'ReportQueue'; [System.IO.Directory]::CreateDirectory($rqDir) | Out-Null
        [System.IO.File]::WriteAllText($logFile, "INFO startup`nERROR old line`n")
        $snap0 = Get-LogSnapshot -LogPaths @($logFile) -ReportQueueDir $rqDir
        # Rotate/truncate + write benign error + real error + new crash folder
        [System.IO.File]::WriteAllText($logFile, "INFO rotated`nERROR Failed to open file user.ini`nERROR real failure here`n")
        [System.IO.Directory]::CreateDirectory((Join-Path $rqDir 'Cyberpunk2077-20261225-001')) | Out-Null
        $diffs = Compare-LogSnapshots -BeforeSnap $snap0 -LogPaths @($logFile) -ReportQueueDir $rqDir
        if ($diffs.Count -ne 2) { [void]$stFailures.Add("ST2 Expected 2 log/crash diffs (1 real error + 1 crash), got $($diffs.Count)") }

        # Check 3: Fail-closed active_save_journal.json (schema, dir mismatch, regex, zip-slip, zero-overwrite, alive preserve, restore, existing-journal refusal)
        $sgDir  = Join-Path $stRoot 'SavedGames'; [System.IO.Directory]::CreateDirectory($sgDir) | Out-Null
        $fxDir  = Join-Path $stRoot 'Fixture'; [System.IO.Directory]::CreateDirectory($fxDir) | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $fxDir 'sav.dat'), 'FIXTURE_DATA')
        # Pre-existing ManualSave-901 -> zero-overwrite must pick ManualSave-902
        $ms901 = Join-Path $sgDir 'ManualSave-901'; [System.IO.Directory]::CreateDirectory($ms901) | Out-Null
        $as0   = Join-Path $sgDir 'AutoSave-0'; [System.IO.Directory]::CreateDirectory($as0) | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $as0 'sav.dat'), 'ORIG_AUTOSAVE')

        $jPath = Join-Path (Join-Path $stRoot 'broker_saves') 'active_save_journal.json'
        $staged = Stage-DisposableSaveFixture -FixtureDir $fxDir -TargetSavedGamesDir $sgDir -JournalPath $jPath
        if ($staged.stagedSlotName -ne 'ManualSave-902') { [void]$stFailures.Add("ST3.1 Expected ManualSave-902, got $($staged.stagedSlotName)") }

        # Existing journal refusal
        $refusedDup = $false
        try { $null = Stage-DisposableSaveFixture -FixtureDir $fxDir -TargetSavedGamesDir $sgDir -JournalPath $jPath } catch { $refusedDup = $true }
        if (-not $refusedDup) { [void]$stFailures.Add('ST3.2 Expected refusal when journal already exists') }

        # Alive-game preservation
        $aliveRes = Invoke-SaveJournalRecovery -ExpectedSavedGamesDir $sgDir -JournalPath $jPath -AssumeGameAlive $true
        if ($aliveRes.Recovered -or -not [System.IO.File]::Exists($jPath)) { [void]$stFailures.Add('ST3.3 Alive game must preserve journal') }

        # Mutate AutoSave-0 in-place & create new AutoSave-1, then recover
        [System.IO.File]::WriteAllText((Join-Path $as0 'sav.dat'), 'MODIFIED_AUTOSAVE')
        $as1 = Join-Path $sgDir 'AutoSave-1'; [System.IO.Directory]::CreateDirectory($as1) | Out-Null
        $recRes = Invoke-SaveJournalRecovery -ExpectedSavedGamesDir $sgDir -JournalPath $jPath -AssumeGameAlive $false
        if (-not $recRes.Recovered) { [void]$stFailures.Add('ST3.4 Recovery failed') }
        if ([System.IO.Directory]::Exists((Join-Path $sgDir 'ManualSave-902'))) { [void]$stFailures.Add('ST3.5 Staged slot not deleted') }
        if (([System.IO.File]::ReadAllText((Join-Path $as0 'sav.dat'))) -ne 'ORIG_AUTOSAVE') { [void]$stFailures.Add('ST3.6 AutoSave-0 not restored') }
        if ([System.IO.Directory]::Exists($as1)) { [void]$stFailures.Add('ST3.7 New AutoSave-1 not removed') }

        # Fail-closed checks: bad schemaVersion, savedGamesDir mismatch, bad slot regex, zip-slip
        $badJ = Join-Path $stRoot 'bad_journal.json'
        Write-JsonAtomicHost -DstPath $badJ -Obj @{ schemaVersion = 2; savedGamesDir = $sgDir; stagedSlotName = 'ManualSave-905'; stagedSlotDir = (Join-Path $sgDir 'ManualSave-905') }
        $threwSchema = $false; try { $null = Invoke-SaveJournalRecovery -ExpectedSavedGamesDir $sgDir -JournalPath $badJ } catch { $threwSchema = $true }
        if (-not $threwSchema) { [void]$stFailures.Add('ST3.8 Bad schemaVersion must fail-closed') }

        Write-JsonAtomicHost -DstPath $badJ -Obj @{ schemaVersion = 1; savedGamesDir = (Join-Path $stRoot 'OtherDir'); stagedSlotName = 'ManualSave-905'; stagedSlotDir = (Join-Path $sgDir 'ManualSave-905') }
        $threwDir = $false; try { $null = Invoke-SaveJournalRecovery -ExpectedSavedGamesDir $sgDir -JournalPath $badJ } catch { $threwDir = $true }
        if (-not $threwDir) { [void]$stFailures.Add('ST3.9 savedGamesDir mismatch must fail-closed') }

        Write-JsonAtomicHost -DstPath $badJ -Obj @{ schemaVersion = 1; savedGamesDir = $sgDir; stagedSlotName = 'ManualSave-001'; stagedSlotDir = (Join-Path $sgDir 'ManualSave-001') }
        $threwRegex = $false; try { $null = Invoke-SaveJournalRecovery -ExpectedSavedGamesDir $sgDir -JournalPath $badJ } catch { $threwRegex = $true }
        if (-not $threwRegex) { [void]$stFailures.Add('ST3.10 Non-9xx slot must fail-closed') }

        # Zip-slip archive refusal
        $slipZip = Join-Path $stRoot 'slip.zip'
        $za = [System.IO.Compression.ZipFile]::Open($slipZip, [System.IO.Compression.ZipArchiveMode]::Create)
        $ze = $za.CreateEntry('..\evil.txt')
        $sw = New-Object System.IO.StreamWriter($ze.Open()); $sw.Write('x'); $sw.Dispose(); $za.Dispose()
        Write-JsonAtomicHost -DstPath $badJ -Obj @{ schemaVersion = 1; savedGamesDir = $sgDir; stagedSlotName = 'ManualSave-905'; stagedSlotDir = (Join-Path $sgDir 'ManualSave-905'); backupZipPath = $slipZip }
        $threwSlip = $false; try { $null = Invoke-SaveJournalRecovery -ExpectedSavedGamesDir $sgDir -JournalPath $badJ } catch { $threwSlip = $true }
        if (-not $threwSlip) { [void]$stFailures.Add('ST3.11 Zip-slip archive must fail-closed') }

        # ST3.12: 0 volatile saves -> backupZipPath == '' and clean recovery succeeds
        $sgZero = Join-Path $stRoot 'SavedGamesZero'; [System.IO.Directory]::CreateDirectory($sgZero) | Out-Null
        $jZero  = Join-Path (Join-Path $stRoot 'broker_saves_zero') 'active_save_journal.json'
        $stagedZero = Stage-DisposableSaveFixture -FixtureDir $fxDir -TargetSavedGamesDir $sgZero -JournalPath $jZero
        if ($stagedZero.backupZipPath -ne '') { [void]$stFailures.Add("ST3.12a Expected empty backupZipPath for 0 volatile saves, got '$($stagedZero.backupZipPath)'") }
        $recZero = Invoke-SaveJournalRecovery -ExpectedSavedGamesDir $sgZero -JournalPath $jZero -AssumeGameAlive $false
        if (-not $recZero.Recovered -or [System.IO.File]::Exists($jZero)) { [void]$stFailures.Add('ST3.12b 0-volatile-save recovery failed') }

        # ST3.13: non-empty backupZipPath pointing to missing zip must fail-closed WITHOUT deleting saves or journal
        $msMissing = Join-Path $sgZero 'ManualSave-909'; [System.IO.Directory]::CreateDirectory($msMissing) | Out-Null
        $jMissing = Join-Path $stRoot 'missing_zip_journal.json'
        Write-JsonAtomicHost -DstPath $jMissing -Obj @{ schemaVersion = 1; savedGamesDir = $sgZero; stagedSlotName = 'ManualSave-909'; stagedSlotDir = $msMissing; backupZipPath = (Join-Path $stRoot 'does_not_exist.zip') }
        $threwMissing = $false; try { $null = Invoke-SaveJournalRecovery -ExpectedSavedGamesDir $sgZero -JournalPath $jMissing } catch { $threwMissing = $true }
        if (-not $threwMissing -or (-not [System.IO.File]::Exists($jMissing)) -or (-not [System.IO.Directory]::Exists($msMissing))) {
            [void]$stFailures.Add('ST3.13 Missing backupZipPath must fail-closed without deleting saves or journal')
        }

        # Check 4: Assert-DestructiveGate
        $threwDest = $false
        try { Assert-DestructiveGate -RequestedScenarios @('loss_submersion_busted_loaner') -AllowDestructiveFlag $false -HasStagedSaveFixture $false } catch { $threwDest = $true }
        if (-not $threwDest) { [void]$stFailures.Add('ST4.1 Destructive scenario should throw without flag or fixture') }
        Assert-DestructiveGate -RequestedScenarios @('loss_submersion_busted_loaner') -AllowDestructiveFlag $true -HasStagedSaveFixture $false

        # Check 5: 64-pixel black-frame vs non-black PNG check
        $blkPng = Join-Path $stRoot 'black.png'
        $litPng = Join-Path $stRoot 'lit.png'
        $b1 = New-Object System.Drawing.Bitmap(64, 64)
        $g1 = [System.Drawing.Graphics]::FromImage($b1); $g1.Clear([System.Drawing.Color]::Black); $g1.Dispose()
        $b1.Save($blkPng, [System.Drawing.Imaging.ImageFormat]::Png); $b1.Dispose()

        $b2 = New-Object System.Drawing.Bitmap(64, 64)
        $g2 = [System.Drawing.Graphics]::FromImage($b2); $g2.Clear([System.Drawing.Color]::DarkCyan); $g2.Dispose()
        $b2.Save($litPng, [System.Drawing.Imaging.ImageFormat]::Png); $b2.Dispose()

        if (-not [CpGitlNativeV1]::IsPngFileNearBlack($blkPng)) { [void]$stFailures.Add('ST5.1 Black PNG not detected as black frame') }
        if ([CpGitlNativeV1]::IsPngFileNearBlack($litPng)) { [void]$stFailures.Add('ST5.2 Non-black PNG falsely detected as black frame') }

        # Check 6: Invoke-CetRpc dead-process fail-fast < 2s
        $rpcDir = Join-Path $stRoot 'rpc_mod'; [System.IO.Directory]::CreateDirectory($rpcDir) | Out-Null
        $deadProc = Start-Process -FilePath 'cmd.exe' -ArgumentList '/c exit 0' -NoNewWindow -PassThru
        $deadProc.WaitForExit(5000) | Out-Null
        $swRpc = [System.Diagnostics.Stopwatch]::StartNew()
        $rpcFailedFast = $false
        try {
            $null = Invoke-CetRpc -CetModDir $rpcDir -Payload @{ action = 'ping' } -RpcTimeoutSec 15 -GameProc $deadProc -RequireProcessAlive
        } catch {
            $rpcFailedFast = $true
        }
        $swRpc.Stop()
        if (-not $rpcFailedFast -or $swRpc.Elapsed.TotalSeconds -ge 2.0) {
            [void]$stFailures.Add(("ST6 Dead-process RPC fail-fast failed (failed={0}, sec={1:N2})" -f $rpcFailedFast, $swRpc.Elapsed.TotalSeconds))
        }

        # Check 7: Test-ProcessHangState fresh / stale / unresponsive
        $hFresh = Test-ProcessHangState -IsResponding $true  -UnresponsiveSec 0  -CheckHeartbeat $true -HeartbeatAgeSec 2  -ThresholdSec 25
        $hStale = Test-ProcessHangState -IsResponding $true  -UnresponsiveSec 0  -CheckHeartbeat $true -HeartbeatAgeSec 30 -ThresholdSec 25
        $hUnres = Test-ProcessHangState -IsResponding $false -UnresponsiveSec 26 -CheckHeartbeat $false -HeartbeatAgeSec 0 -ThresholdSec 25
        if ($hFresh.IsHung -or (-not $hStale.IsHung) -or (-not $hUnres.IsHung)) {
            [void]$stFailures.Add('ST7 Test-ProcessHangState classification mismatch')
        }

        # Check 8: managed_game.json (pid, start_time_utc_ticks FILETIME epoch) refusal on unmanaged PID + ForceForegroundWindow/SendSpacePulse guards
        $mgPath = Join-Path $stRoot 'managed_game.json'
        $selfProc = [System.Diagnostics.Process]::GetCurrentProcess()
        $selfFileTime = $selfProc.StartTime.ToUniversalTime().ToFileTimeUtc()
        Write-JsonAtomicHost -DstPath $mgPath -Obj @{ pid = 999999; start_time_utc_ticks = 123456789 }
        if (Test-ManagedGameOwnership -TargetPid $PID -TargetStartUtcTicks $selfFileTime -ManagedJsonPath $mgPath) {
            [void]$stFailures.Add('ST8.1 Unmanaged PID falsely accepted by managed_game.json check')
        }
        Write-JsonAtomicHost -DstPath $mgPath -Obj @{ pid = $PID; start_time_utc_ticks = $selfFileTime }
        if (-not (Test-ManagedGameOwnership -TargetPid $PID -TargetStartUtcTicks $selfFileTime -ManagedJsonPath $mgPath)) {
            [void]$stFailures.Add('ST8.1b Valid FILETIME start_time_utc_ticks rejected by managed_game.json check')
        }
        if ([CpGitlNativeV1]::ForceForegroundWindow([IntPtr]::Zero)) {
            [void]$stFailures.Add('ST8.1c ForceForegroundWindow must return false for zero HWND')
        }
        if ([CpGitlNativeV1]::SendSpacePulse([IntPtr]::Zero, $false)) {
            [void]$stFailures.Add('ST8.2 SendSpacePulse must return false for zero HWND')
        }
        # Fake non-foreground HWND (0x12345) must return false and send zero input
        if ([CpGitlNativeV1]::SendSpacePulse([IntPtr]0x12345, $false)) {
            [void]$stFailures.Add('ST8.3 SendSpacePulse must return false when HWND is not foreground')
        }

        # Check 9: Safe save-backup zip rotation (keep latest 8 + never delete active_save_journal.json zip)
        $bakDir = Join-Path $stRoot 'prune_backups'
        [System.IO.Directory]::CreateDirectory($bakDir) | Out-Null
        $baseUtc = [DateTime]::UtcNow.AddMinutes(-20)
        $oldestZip = ''
        for ($zi = 0; $zi -lt 11; $zi++) {
            $zp = Join-Path $bakDir ("bak_{0:D2}.zip" -f $zi)
            [System.IO.File]::WriteAllText($zp, "ZIP_$zi")
            [System.IO.File]::SetLastWriteTimeUtc($zp, $baseUtc.AddMinutes($zi))
            if ($zi -eq 0) { $oldestZip = $zp }
        }
        $mockPruneJournal = Join-Path $stRoot 'prune_active_journal.json'
        Write-JsonAtomicHost -DstPath $mockPruneJournal -Obj @{ schemaVersion = 1; backupZipPath = $oldestZip }
        $prunedCount = Invoke-PruneSaveBackups -BackupsDir $bakDir -JournalPath $mockPruneJournal -KeepLatest 8
        $remZips = @(Get-ChildItem -LiteralPath $bakDir -Filter '*.zip' -File)
        if ($prunedCount -ne 2 -or $remZips.Count -ne 9) {
            [void]$stFailures.Add("ST9.1 Expected pruned=2 remaining=9 (8 newest + 1 journal-protected), got pruned=$prunedCount remaining=$($remZips.Count)")
        }
        if (-not [System.IO.File]::Exists($oldestZip)) {
            [void]$stFailures.Add('ST9.2 Oldest zip referenced by active_save_journal.json must never be deleted')
        }
        # ST9.3: Corrupt active_save_journal.json must fail-safe (prune 0 zips)
        $corruptJ = Join-Path $stRoot 'corrupt_journal.json'
        [System.IO.File]::WriteAllText($corruptJ, '{corrupt json')
        $prunedCorrupt = Invoke-PruneSaveBackups -BackupsDir $bakDir -JournalPath $corruptJ -KeepLatest 2
        if ($prunedCorrupt -ne 0) {
            [void]$stFailures.Add("ST9.3 Expected 0 pruned on corrupt active_save_journal.json, got $prunedCorrupt")
        }

        # Check 10: Human-Save Guard on orphaned active_save_journal.json
        $hsgSaves = Join-Path $stRoot 'hsg_saves'
        $hsgState = Join-Path $stRoot 'hsg_state'
        $hsgAuto0 = Join-Path $hsgSaves 'AutoSave-0'
        $hsgMan0  = Join-Path $hsgSaves 'ManualSave-0'
        $hsgMan901 = Join-Path $hsgSaves 'ManualSave-901'
        foreach ($d in @($hsgSaves, $hsgState, $hsgAuto0, $hsgMan0, $hsgMan901)) { [System.IO.Directory]::CreateDirectory($d) | Out-Null }
        [System.IO.File]::WriteAllText((Join-Path $hsgAuto0 'sav.dat'), 'HUMAN_AUTOSAVE')
        [System.IO.File]::WriteAllText((Join-Path $hsgMan0 'sav.dat'), 'HUMAN_MANUAL')
        [System.IO.File]::WriteAllText((Join-Path $hsgMan901 'sav.dat'), 'STAGED')
        $tOld = [DateTime]::UtcNow.AddMinutes(-20)
        [System.IO.File]::SetLastWriteTimeUtc((Join-Path $hsgMan0 'sav.dat'), [DateTime]::UtcNow.AddMinutes(-5))
        $hsgJ = Join-Path $stRoot 'hsg_journal.json'
        Write-JsonAtomicHost -DstPath $hsgJ -Obj ([ordered]@{
            schemaVersion = 1; runId = 'hsg1'; savedGamesDir = $hsgSaves; stagedSlotName = 'ManualSave-901'; stagedSlotDir = $hsgMan901;
            preExistingVolatileSaves = @(); backupZipPath = ''; runStartUtcTicks = $tOld.Ticks; runMaxEndUtcTicks = $tOld.AddMinutes(5).Ticks
        })
        $hsgThrew = $false
        try {
            $null = Invoke-SaveJournalRecovery -ExpectedSavedGamesDir $hsgSaves -JournalPath $hsgJ -AssumeGameAlive $false -WitnessedManagedCleanup $false -StateDir $hsgState
        } catch {
            if ($_.Exception.Message -match 'HUMAN_SAVE_GUARD') { $hsgThrew = $true }
        }
        if (-not $hsgThrew -or -not [System.IO.File]::Exists((Join-Path $hsgAuto0 'sav.dat')) -or -not [System.IO.File]::Exists($hsgJ)) {
            [void]$stFailures.Add('ST10.1 Human-Save Guard did not fail closed or mutated saves/journal')
        }

        # Check 11: Send-CpKeyPulse export & zero-hwnd guard
        if ($null -eq (Get-Command 'Send-CpKeyPulse' -ErrorAction SilentlyContinue)) {
            [void]$stFailures.Add('ST11.1 Send-CpKeyPulse not exported by CpGitlCommon.psm1')
        } elseif ((Send-CpKeyPulse -Hwnd ([IntPtr]::Zero) -Vk ([uint16]0x52) -Scan ([uint16]0x13) -TryActivate $false) -ne $false) {
            [void]$stFailures.Add('ST11.2 Send-CpKeyPulse(Zero) must return false')
        }

        # Check 12: Lua loadfile hot-reload contract (router + scenarios/*.lua) + Exclusive *Dev lifecycle + test_results pruning + pure-JSON -WarmStatus
        $harnessRoot2079 = Join-Path $PSScriptRoot 'cet_dev_harness'
        $initLua2079 = Join-Path $harnessRoot2079 'init.lua'
        $scenLua2079 = Join-Path $harnessRoot2079 'scenarios.lua'
        $scenSubDir2079 = Join-Path $harnessRoot2079 'scenarios'
        $txt2079 = Get-Content -LiteralPath $initLua2079 -Raw -Encoding UTF8
        if ($txt2079 -notmatch 'loadfile\("scenarios\.lua"\)') {
            [void]$stFailures.Add('ST12.1 init.lua must use loadfile("scenarios.lua")')
        }
        $scenTxt2079 = if ([System.IO.File]::Exists($scenLua2079)) { Get-Content -LiteralPath $scenLua2079 -Raw -Encoding UTF8 } else { '' }
        if ($scenTxt2079 -notmatch 'loadfile\s*\(') {
            [void]$stFailures.Add('ST12.1b scenarios.lua must use loadfile(...) for scenario submodules')
        }
        $subLuaFiles2079 = if ([System.IO.Directory]::Exists($scenSubDir2079)) {
            @(Get-ChildItem -LiteralPath $scenSubDir2079 -Filter '*.lua' -File -ErrorAction SilentlyContinue)
        } else { @() }
        if ($subLuaFiles2079.Count -lt 9) {
            [void]$stFailures.Add("ST12.1c expected >= 9 scenario submodules under cet_dev_harness/scenarios/, found $($subLuaFiles2079.Count)")
        }
        $allHarnessLuas2079 = @(Get-ChildItem -LiteralPath $harnessRoot2079 -Filter '*.lua' -File -Recurse -ErrorAction SilentlyContinue)
        foreach ($hlf in $allHarnessLuas2079) {
            $hTxt = Get-Content -LiteralPath $hlf.FullName -Raw -Encoding UTF8
            if ($hTxt -match '\brequire\s*\(' -or $hTxt -match 'package\.loaded') {
                [void]$stFailures.Add("ST12.2 $($hlf.Name) must not use require() or package.loaded")
            }
        }
        $g12 = Join-Path $stRoot 'excl_game'
        $sib12 = Join-Path $g12 'bin\x64\plugins\cyber_engine_tweaks\mods\Edgerunners2076Dev'
        $arch12 = Join-Path $stRoot 'excl_arch'
        [System.IO.Directory]::CreateDirectory($sib12) | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $sib12 'init.lua'), '-- sibling')
        $staged12 = Sync-CpExclusiveCetHarness -GameDir $g12 -SourceHarnessDir $harnessRoot2079 -ActiveCetModName 'Edgerunners2079Dev'
        $stagedSubLuas12 = @(Get-ChildItem -LiteralPath (Join-Path $staged12 'scenarios') -Filter '*.lua' -File -ErrorAction SilentlyContinue)
        if (-not [System.IO.File]::Exists((Join-Path $staged12 'init.lua')) -or -not [System.IO.File]::Exists((Join-Path $staged12 'scenarios.lua')) -or $stagedSubLuas12.Count -lt 9 -or [System.IO.Directory]::Exists($sib12)) {
            [void]$stFailures.Add("ST12.3 Sync-CpExclusiveCetHarness failed to recursively stage Edgerunners2079Dev scenarios/*.lua (staged=$($stagedSubLuas12.Count))")
        }
        [System.IO.File]::WriteAllText((Join-Path $staged12 'Edgerunners2079Dev.log'), 'log2079')
        $null = Remove-CpAllDevCetHarnesses -GameDir $g12 -ArchiveLogsToDir $arch12 -BrokerRoot (Join-Path $stRoot 'excl_broker') -GameProcessName 'NoSuchProc_Cb2079'
        if ([System.IO.Directory]::Exists($staged12) -or -not [System.IO.File]::Exists((Join-Path $arch12 'Edgerunners2079Dev.log'))) {
            [void]$stFailures.Add('ST12.4 Remove-CpAllDevCetHarnesses failed to archive log and purge Edgerunners2079Dev')
        }
        $res12 = Join-Path $stRoot 'prune_res'
        [System.IO.Directory]::CreateDirectory($res12) | Out-Null
        $base12 = [DateTime]::UtcNow.AddHours(-5)
        for ($ri = 1; $ri -le 12; $ri++) {
            $rd = Join-Path $res12 ("20260417_12{0:D2}00_1234_abcd1234" -f $ri)
            [System.IO.Directory]::CreateDirectory($rd) | Out-Null
            [System.IO.Directory]::SetCreationTimeUtc($rd, $base12.AddMinutes($ri))
        }
        $pr12 = Invoke-CpPruneTestResults -ResultsRoot $res12 -KeepLatestRuns 10
        if (@($pr12.Deleted).Count -ne 2) {
            [void]$stFailures.Add("ST12.5 Invoke-CpPruneTestResults expected 2 deleted, got $(@($pr12.Deleted).Count)")
        }
        $wsOut12 = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -WarmStatus | Out-String).Trim()
        if ($LASTEXITCODE -ne 0 -or -not $wsOut12.StartsWith('{')) {
            [void]$stFailures.Add("ST12.6 -WarmStatus must emit pure JSON starting with '{'")
        } else {
            try {
                $wsObj12 = $wsOut12 | ConvertFrom-Json
                if ($null -eq $wsObj12 -or $null -eq $wsObj12.PSObject.Properties['isLive']) {
                    [void]$stFailures.Add('ST12.6 -WarmStatus JSON missing isLive property')
                }
            } catch {
                [void]$stFailures.Add("ST12.6 -WarmStatus JSON parse failed: $($_.Exception.Message)")
            }
        }

        # Check 13: New-CpContactSheetPng (<4 no-sheet, >=4 multi-page <2MB, non-black, unlocked raw PNGs, idempotency)
        $cs3Dir = Join-Path $stRoot 'cs_3'
        $cs10Dir = Join-Path $stRoot 'cs_10'
        [System.IO.Directory]::CreateDirectory($cs3Dir) | Out-Null
        [System.IO.Directory]::CreateDirectory($cs10Dir) | Out-Null
        $csPalette = @(
            [System.Drawing.Color]::FromArgb(200, 60, 60),
            [System.Drawing.Color]::FromArgb(60, 180, 90),
            [System.Drawing.Color]::FromArgb(70, 120, 220),
            [System.Drawing.Color]::FromArgb(220, 170, 50),
            [System.Drawing.Color]::FromArgb(180, 80, 200),
            [System.Drawing.Color]::FromArgb(50, 190, 190),
            [System.Drawing.Color]::FromArgb(230, 110, 40),
            [System.Drawing.Color]::FromArgb(120, 190, 60),
            [System.Drawing.Color]::FromArgb(90, 90, 210),
            [System.Drawing.Color]::FromArgb(210, 90, 150)
        )
        for ($ci = 1; $ci -le 3; $ci++) {
            $p3 = Join-Path $cs3Dir ("probe_three_shot_{0:D2}.png" -f $ci)
            $bmp3 = New-Object System.Drawing.Bitmap(320, 180)
            $g3 = [System.Drawing.Graphics]::FromImage($bmp3)
            $g3.Clear($csPalette[$ci - 1])
            $g3.Dispose()
            $bmp3.Save($p3, [System.Drawing.Imaging.ImageFormat]::Png)
            $bmp3.Dispose()
        }
        $sheets3 = @(New-CpContactSheetPng -ImageDir $cs3Dir -MinScreenshots 4 -MaxTilesPerSheet 9 -MaxBytes 2000000)
        $diskSheets3 = @(Get-ChildItem -LiteralPath $cs3Dir -Filter 'contact_sheet_*.png' -File -ErrorAction SilentlyContinue)
        if ($sheets3.Count -ne 0 -or $diskSheets3.Count -ne 0) {
            [void]$stFailures.Add("ST13.1 Expected 0 contact sheets for 3 PNGs, got returned=$($sheets3.Count) disk=$($diskSheets3.Count)")
        }
        for ($ci = 1; $ci -le 10; $ci++) {
            $p10 = Join-Path $cs10Dir ("probe_fitment_shot_{0:D2}.png" -f $ci)
            $bmp10 = New-Object System.Drawing.Bitmap(640, 360)
            $g10 = [System.Drawing.Graphics]::FromImage($bmp10)
            $g10.Clear($csPalette[$ci - 1])
            $accBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(245, 245, 245))
            $g10.FillRectangle($accBrush, 40, 40, 160, 90)
            $accBrush.Dispose()
            $g10.Dispose()
            $bmp10.Save($p10, [System.Drawing.Imaging.ImageFormat]::Png)
            $bmp10.Dispose()
        }
        $sheets10 = @(New-CpContactSheetPng -ImageDir $cs10Dir -MinScreenshots 4 -MaxTilesPerSheet 9 -MaxBytes 2000000)
        if ($sheets10.Count -ne 2 -or $sheets10[0] -ne 'contact_sheet_01.png' -or $sheets10[1] -ne 'contact_sheet_02.png') {
            [void]$stFailures.Add("ST13.2 Expected contact_sheet_01.png + contact_sheet_02.png for 10 PNGs, got [$($sheets10 -join ',')]")
        } else {
            foreach ($sn in $sheets10) {
                $sp = Join-Path $cs10Dir $sn
                if (-not [System.IO.File]::Exists($sp)) {
                    [void]$stFailures.Add("ST13.3 Missing contact sheet file: $sn")
                } else {
                    $fi = Get-Item -LiteralPath $sp
                    if ($fi.Length -le 0 -or $fi.Length -ge 2000000) {
                        [void]$stFailures.Add("ST13.3 Contact sheet $sn out of size bounds: $($fi.Length) bytes")
                    }
                    if ([CpGitlNativeV1]::IsPngFileNearBlack($sp)) {
                        [void]$stFailures.Add("ST13.3 Contact sheet $sn unexpectedly near-black")
                    }
                }
            }
        }
        $rawFiltered10 = @(Get-ChildItem -LiteralPath $cs10Dir -Filter '*.png' -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch '^contact_sheet_.*\.png$' } | Sort-Object Name)
        if ($rawFiltered10.Count -ne 10) {
            [void]$stFailures.Add("ST13.4 Expected 10 raw PNGs excluding contact_sheet_*.png, got $($rawFiltered10.Count)")
        }
        foreach ($rf10 in $rawFiltered10) {
            try {
                $fsLockChk = [System.IO.File]::Open($rf10.FullName, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
                $fsLockChk.Close()
            } catch {
                [void]$stFailures.Add("ST13.4 Raw PNG remained locked after contact sheet stitch: $($rf10.Name)")
            }
        }
        $sheets10Re = @(New-CpContactSheetPng -ImageDir $cs10Dir -MinScreenshots 4 -MaxTilesPerSheet 9 -MaxBytes 2000000)
        $rawFiltered10Re = @(Get-ChildItem -LiteralPath $cs10Dir -Filter '*.png' -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch '^contact_sheet_.*\.png$' })
        if ($sheets10Re.Count -ne 2 -or $sheets10Re[0] -ne 'contact_sheet_01.png' -or $sheets10Re[1] -ne 'contact_sheet_02.png' -or $rawFiltered10Re.Count -ne 10) {
            [void]$stFailures.Add("ST13.5 Contact sheet re-run idempotency failed (sheets=$($sheets10Re.Count), raw=$($rawFiltered10Re.Count))")
        }

        # ST14. Pinned Codeware/Audioware SHA-256 pre-flight (sandboxed, no real GameDir I/O)
        try {
            $st14Gd = Join-Path $stRoot 'st14_gd'
            $st14CwDll = Join-Path $st14Gd 'red4ext\plugins\Codeware\Codeware.dll'
            $st14AwDll = Join-Path $st14Gd 'red4ext\plugins\audioware\audioware.dll'
            $st14CwScript = Join-Path $st14Gd 'red4ext\plugins\Codeware\Scripts\Codeware.Global.reds'
            $st14AwScript = Join-Path $st14Gd 'r6\scripts\Audioware\Natives.reds'
            foreach ($d in @((Split-Path $st14CwDll -Parent), (Split-Path $st14AwDll -Parent), (Split-Path $st14CwScript -Parent), (Split-Path $st14AwScript -Parent))) {
                [System.IO.Directory]::CreateDirectory($d) | Out-Null
            }
            [System.IO.File]::WriteAllText($st14CwDll, 'ST14_CW_DLL_BYTES')
            [System.IO.File]::WriteAllText($st14AwDll, 'ST14_AW_DLL_BYTES')
            [System.IO.File]::WriteAllText($st14CwScript, '// script')
            [System.IO.File]::WriteAllText($st14AwScript, '// natives')
            $hCw = (Get-FileHash -LiteralPath $st14CwDll -Algorithm SHA256).Hash
            $hAw = (Get-FileHash -LiteralPath $st14AwDll -Algorithm SHA256).Hash
            $okGood = Assert-Cb2079AudioPluginPreFlight -TargetGameDir $st14Gd -ExpectedCodewareSha256 $hCw -ExpectedAudiowareSha256 $hAw
            if (-not $okGood) { [void]$stFailures.Add('ST14.1 valid sandbox dependency files rejected') }

            $threwWrongHash = $false
            try { $null = Assert-Cb2079AudioPluginPreFlight -TargetGameDir $st14Gd -ExpectedCodewareSha256 ('0' * 64) -ExpectedAudiowareSha256 $hAw } catch { $threwWrongHash = $true }
            if (-not $threwWrongHash) { [void]$stFailures.Add('ST14.2 wrong Codeware hash did not fail closed') }

            $threwWrongAw = $false
            try { $null = Assert-Cb2079AudioPluginPreFlight -TargetGameDir $st14Gd -ExpectedCodewareSha256 $hCw -ExpectedAudiowareSha256 ('0' * 64) } catch { $threwWrongAw = $true }
            if (-not $threwWrongAw) { [void]$stFailures.Add('ST14.3 wrong Audioware hash did not fail closed') }

            [System.IO.File]::WriteAllText($st14AwDll, 'ST14_AW_DLL_TAMPERED')
            $threwTamper = $false
            try { $null = Assert-Cb2079AudioPluginPreFlight -TargetGameDir $st14Gd -ExpectedCodewareSha256 $hCw -ExpectedAudiowareSha256 $hAw } catch { $threwTamper = $true }
            if (-not $threwTamper) { [void]$stFailures.Add('ST14.4 tampered Audioware DLL bytes did not fail closed') }
            [System.IO.File]::WriteAllText($st14AwDll, 'ST14_AW_DLL_BYTES')

            [System.IO.File]::Delete($st14AwScript)
            $threwMissingScript = $false
            try { $null = Assert-Cb2079AudioPluginPreFlight -TargetGameDir $st14Gd -ExpectedCodewareSha256 $hCw -ExpectedAudiowareSha256 $hAw } catch { $threwMissingScript = $true }
            if (-not $threwMissingScript) { [void]$stFailures.Add('ST14.5 missing Audioware Natives.reds did not fail closed') }
        } catch {
            [void]$stFailures.Add("ST14 exception: $($_.Exception.Message)")
        }

        # ST15. Lock-safe -DeployMod mode validation, running-game exit 21 guard, and sandbox deploy/pre-launch wiring (zero real GameDir/broker I/O)
        try {
            $st15Src = Join-Path $stRoot 'st15_src'
            $st15Gd = Join-Path $stRoot 'st15_gd'
            $st15PipeGd = Join-Path $stRoot 'st15_pipe_gd'
            $st15Broker = Join-Path $stRoot 'st15_broker'
            $st15Broker2 = Join-Path $stRoot 'st15_broker2'
            $st15Saves = Join-Path $stRoot 'st15_saves'
            foreach ($d in @(
                (Join-Path $st15Src 'r6\scripts\Edgerunners2079'),
                (Join-Path $st15Src 'r6\tweaks\Edgerunners2079'),
                (Join-Path $st15Src 'r6\audioware\Edgerunners2079'),
                (Join-Path $st15Src 'archive\pc\mod'),
                $st15Gd,
                $st15PipeGd,
                $st15Broker,
                $st15Broker2,
                $st15Saves
            )) {
                [System.IO.Directory]::CreateDirectory($d) | Out-Null
            }
            [System.IO.File]::WriteAllText((Join-Path $st15Src 'r6\scripts\Edgerunners2079\TestSt15.reds'), '// st15 script')
            [System.IO.File]::WriteAllText((Join-Path $st15Src 'r6\tweaks\Edgerunners2079\st15_tweak.yaml'), 'Test.St15: 1')
            [System.IO.File]::WriteAllText((Join-Path $st15Src 'r6\audioware\Edgerunners2079\audios.yml'), 'sfx: {}')
            [System.IO.File]::WriteAllText((Join-Path $st15Src 'archive\pc\mod\Edgerunners2079_St15.archive'), 'ST15_ARCHIVE')

            # ST15.1: Mode validation helper + real CLI fail-closed rejection (exit 2) for -WarmSend/-WarmStatus/-StopWarm/Attach
            if (-not (Assert-Cb2079DeployModMode -DeployModFlag $false -LaunchGameFlag $false -WarmServeFlag $false -WarmSendFlag $true -WarmStatusFlag $false -StopWarmFlag $false)) {
                [void]$stFailures.Add('ST15.1a DeployMod=false should always succeed')
            }
            if (-not (Assert-Cb2079DeployModMode -DeployModFlag $true -LaunchGameFlag $true -WarmServeFlag $false -WarmSendFlag $false -WarmStatusFlag $false -StopWarmFlag $false)) {
                [void]$stFailures.Add('ST15.1b DeployMod+LaunchGame should be accepted')
            }
            if (-not (Assert-Cb2079DeployModMode -DeployModFlag $true -LaunchGameFlag $false -WarmServeFlag $true -WarmSendFlag $false -WarmStatusFlag $false -StopWarmFlag $false)) {
                [void]$stFailures.Add('ST15.1c DeployMod+WarmServe should be accepted')
            }
            foreach ($badCase in @(
                @{ Name = 'WarmSend';   Lg = $false; Ws = $false; Send = $true;  Stat = $false; Stop = $false },
                @{ Name = 'WarmStatus'; Lg = $false; Ws = $false; Send = $false; Stat = $true;  Stop = $false },
                @{ Name = 'StopWarm';   Lg = $false; Ws = $false; Send = $false; Stat = $false; Stop = $true  },
                @{ Name = 'Attach';     Lg = $false; Ws = $false; Send = $false; Stat = $false; Stop = $false },
                @{ Name = 'Launch+Send';Lg = $true;  Ws = $false; Send = $true;  Stat = $false; Stop = $false }
            )) {
                $threwMode = $false
                try {
                    $null = Assert-Cb2079DeployModMode -DeployModFlag $true -LaunchGameFlag $badCase.Lg -WarmServeFlag $badCase.Ws -WarmSendFlag $badCase.Send -WarmStatusFlag $badCase.Stat -StopWarmFlag $badCase.Stop
                } catch {
                    $threwMode = $true
                }
                if (-not $threwMode) { [void]$stFailures.Add("ST15.1d Assert-Cb2079DeployModMode did not reject $($badCase.Name)") }
            }
            $prevEap15 = $ErrorActionPreference
            try {
                $ErrorActionPreference = 'Continue'
                foreach ($cliCase in @(
                    @{ Label = '-WarmSend -DeployMod';   Args = @('-WarmSend', '-DeployMod') },
                    @{ Label = '-WarmStatus -DeployMod'; Args = @('-WarmStatus', '-DeployMod') },
                    @{ Label = '-StopWarm -DeployMod';   Args = @('-StopWarm', '-DeployMod') },
                    @{ Label = 'Attach -DeployMod';      Args = @('-GameDir', $st15Gd, '-DeployMod') }
                )) {
                    $cliOut = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath @($cliCase.Args) 2>&1 | Out-String)
                    $cliCode = $LASTEXITCODE
                    if ($cliCode -ne 2 -or $cliOut -notmatch 'Refusing -DeployMod') {
                        [void]$stFailures.Add("ST15.1e CLI $($cliCase.Label) expected exit=2 + Refusing -DeployMod, got exit=$cliCode out=$($cliOut.Trim())")
                    }
                }
            } finally {
                $ErrorActionPreference = $prevEap15
            }

            # ST15.2: Pre-launch running-game guard (sandboxed managed/activity paths)
            $st15Mg = Join-Path $st15Broker 'state\managed_game.json'
            $st15Ha = Join-Path $st15Broker 'state\human_activity.json'
            $chkIdle = Test-Cb2079NoRunningGamePreLaunch -GameProcessName 'NoSuchProc_Cb2079_ST15' -ManagedJsonPath $st15Mg -ActivityJsonPath $st15Ha
            if (-not $chkIdle.Ok -or $chkIdle.Pid -ne 0) {
                [void]$stFailures.Add('ST15.2a Non-existent game process should pass pre-launch check')
            }
            $chkBusy = Test-Cb2079NoRunningGamePreLaunch -GameProcessName $selfProc.ProcessName -ManagedJsonPath $st15Mg -ActivityJsonPath $st15Ha
            if ($chkBusy.Ok -or $chkBusy.Pid -le 0 -or -not [System.IO.File]::Exists($st15Ha)) {
                [void]$stFailures.Add('ST15.2b Running unmanaged process must fail pre-launch check and write sandbox human_activity.json')
            } else {
                $haObj15 = Get-Content -LiteralPath $st15Ha -Raw | ConvertFrom-Json
                if ([int]$haObj15.schemaVersion -ne 1 -or [string]$haObj15.last_source -ne 'process') {
                    [void]$stFailures.Add('ST15.2c Sandbox human_activity.json missing schemaVersion=1 / last_source=process')
                }
                [System.IO.File]::Delete($st15Ha)
            }

            # ST15.3: Real tools/deploy_to_gamedir.ps1 invocation against sandbox %TEMP% dirs (never touches real GameDir)
            $dep15a = Invoke-Cb2079PreLaunchDeployMod -TargetGameDir $st15Gd -SourceDir $st15Src -ActiveCetModName 'Edgerunners2079Dev' -TargetBrokerRoot $st15Broker -TargetSavedGamesDir $st15Saves -GameProcessName 'NoSuchProc_Cb2079_ST15' -CooldownSeconds 0
            if ($dep15a.ExitCode -ne 0 -or $dep15a.Output -notmatch 'DEPLOY_OK') {
                [void]$stFailures.Add("ST15.3a Sandbox deploy failed (exit=$($dep15a.ExitCode), out=$($dep15a.Output))")
            }
            foreach ($expectedRel in @(
                'r6\scripts\Edgerunners2079\TestSt15.reds',
                'r6\tweaks\Edgerunners2079\st15_tweak.yaml',
                'r6\audioware\Edgerunners2079\audios.yml',
                'archive\pc\mod\Edgerunners2079_St15.archive',
                '.cp_deployed_marker_Edgerunners2079.json'
            )) {
                if (-not [System.IO.File]::Exists((Join-Path $st15Gd $expectedRel))) {
                    [void]$stFailures.Add("ST15.3a Missing deployed sandbox artifact: $expectedRel")
                }
            }
            if ([System.IO.Directory]::Exists((Join-Path $st15Gd 'bin\x64\plugins\cyber_engine_tweaks\mods\Edgerunners2079Dev'))) {
                [void]$stFailures.Add('ST15.3a Pre-launch deploy must omit CET dev harness (left to Sync-CpExclusiveCetHarness)')
            }

            $dep15b = Invoke-Cb2079PreLaunchDeployMod -TargetGameDir $st15Gd -SourceDir $st15Src -ActiveCetModName 'Edgerunners2079Dev' -TargetBrokerRoot $st15Broker -TargetSavedGamesDir $st15Saves -GameProcessName 'NoSuchProc_Cb2079_ST15' -CooldownSeconds 0
            if ($dep15b.ExitCode -ne 0 -or $dep15b.Output -notmatch 'DEPLOY_SKIPPED') {
                [void]$stFailures.Add("ST15.3b Second identical sandbox deploy expected DEPLOY_SKIPPED (exit=$($dep15b.ExitCode), out=$($dep15b.Output))")
            }

            $st15Pause = Join-Path $st15Broker 'HUMAN_PAUSE'
            [System.IO.File]::WriteAllText($st15Pause, 'pause')
            $dep15c = Invoke-Cb2079PreLaunchDeployMod -TargetGameDir $st15Gd -SourceDir $st15Src -ActiveCetModName 'Edgerunners2079Dev' -TargetBrokerRoot $st15Broker -TargetSavedGamesDir $st15Saves -GameProcessName 'NoSuchProc_Cb2079_ST15' -CooldownSeconds 0
            [System.IO.File]::Delete($st15Pause)
            if ($dep15c.ExitCode -ne 20) {
                [void]$stFailures.Add("ST15.3c HUMAN_PAUSE expected exit=20, got $($dep15c.ExitCode)")
            }

            $dep15d = Invoke-Cb2079PreLaunchDeployMod -TargetGameDir $st15Gd -SourceDir $st15Src -ActiveCetModName 'Edgerunners2079Dev' -TargetBrokerRoot $st15Broker -TargetSavedGamesDir $st15Saves -GameProcessName $selfProc.ProcessName -CooldownSeconds 0
            if ($dep15d.ExitCode -ne 21) {
                [void]$stFailures.Add("ST15.3d Running game process during deploy expected exit=21, got $($dep15d.ExitCode)")
            }

            # ST15.4: Full Invoke-Cb2079PreLaunchPrep wiring (running-game exit 21 before deploy, then deploy -> audio pre-flight -> Sync-CpExclusiveCetHarness)
            $st15Mg2 = Join-Path $st15Broker2 'state\managed_game.json'
            $st15Ha2 = Join-Path $st15Broker2 'state\human_activity.json'
            $prepBusy = Invoke-Cb2079PreLaunchPrep -TargetGameDir $st15PipeGd -DeployModFlag $true -SourceDir $st15Src -SourceHarnessDir $harnessRoot2079 -ActiveCetModName 'Edgerunners2079Dev' -TargetBrokerRoot $st15Broker2 -TargetSavedGamesDir $st15Saves -ManagedJsonPath $st15Mg2 -ActivityJsonPath $st15Ha2 -GameProcessName $selfProc.ProcessName -CooldownSeconds 0
            if ($prepBusy.ExitCode -ne 21 -or $prepBusy.Deployed -or [System.IO.File]::Exists((Join-Path $st15PipeGd 'r6\scripts\Edgerunners2079\TestSt15.reds')) -or [System.IO.Directory]::Exists((Join-Path $st15PipeGd 'bin\x64\plugins\cyber_engine_tweaks\mods\Edgerunners2079Dev'))) {
                [void]$stFailures.Add("ST15.4a Running game must block exit=21 BEFORE deploy and BEFORE CET sync (exit=$($prepBusy.ExitCode), deployed=$($prepBusy.Deployed))")
            }
            if ([System.IO.File]::Exists($st15Ha2)) { [System.IO.File]::Delete($st15Ha2) }

            $pCwDll = Join-Path $st15PipeGd 'red4ext\plugins\Codeware\Codeware.dll'
            $pAwDll = Join-Path $st15PipeGd 'red4ext\plugins\audioware\audioware.dll'
            $pCwScr = Join-Path $st15PipeGd 'red4ext\plugins\Codeware\Scripts\Codeware.Global.reds'
            $pAwScr = Join-Path $st15PipeGd 'r6\scripts\Audioware\Natives.reds'
            foreach ($d in @((Split-Path $pCwDll -Parent), (Split-Path $pAwDll -Parent), (Split-Path $pCwScr -Parent), (Split-Path $pAwScr -Parent))) {
                [System.IO.Directory]::CreateDirectory($d) | Out-Null
            }
            [System.IO.File]::WriteAllText($pCwDll, 'ST15_CW_BYTES')
            [System.IO.File]::WriteAllText($pAwDll, 'ST15_AW_BYTES')
            [System.IO.File]::WriteAllText($pCwScr, '// cw')
            [System.IO.File]::WriteAllText($pAwScr, '// aw')
            $pCwHash = (Get-FileHash -LiteralPath $pCwDll -Algorithm SHA256).Hash
            $pAwHash = (Get-FileHash -LiteralPath $pAwDll -Algorithm SHA256).Hash

            $prepOk = Invoke-Cb2079PreLaunchPrep -TargetGameDir $st15PipeGd -DeployModFlag $true -SourceDir $st15Src -SourceHarnessDir $harnessRoot2079 -ActiveCetModName 'Edgerunners2079Dev' -TargetBrokerRoot $st15Broker2 -TargetSavedGamesDir $st15Saves -ManagedJsonPath $st15Mg2 -ActivityJsonPath $st15Ha2 -GameProcessName 'NoSuchProc_Cb2079_ST15' -CooldownSeconds 0 -ExpectedCodewareSha256 $pCwHash -ExpectedAudiowareSha256 $pAwHash
            $pipeCetDir = Join-Path $st15PipeGd 'bin\x64\plugins\cyber_engine_tweaks\mods\Edgerunners2079Dev'
            $pipeCetSubs = @(Get-ChildItem -LiteralPath (Join-Path $pipeCetDir 'scenarios') -Filter '*.lua' -File -ErrorAction SilentlyContinue)
            if ($prepOk.ExitCode -ne 0 -or (-not $prepOk.Deployed) -or (-not $prepOk.AudioPreFlightOk) -or (-not $prepOk.CetHarnessStaged) -or (-not [System.IO.File]::Exists((Join-Path $st15PipeGd 'r6\scripts\Edgerunners2079\TestSt15.reds'))) -or (-not [System.IO.File]::Exists((Join-Path $pipeCetDir 'init.lua'))) -or ($pipeCetSubs.Count -lt 9)) {
                [void]$stFailures.Add("ST15.4b Pre-launch deploy+preflight+CET wiring failed (exit=$($prepOk.ExitCode), deployed=$($prepOk.Deployed), cetSubs=$($pipeCetSubs.Count))")
            }

            [System.IO.File]::Delete($pAwScr)
            $threwPrepDep = $false
            try {
                $null = Invoke-Cb2079PreLaunchPrep -TargetGameDir $st15PipeGd -DeployModFlag $true -SourceDir $st15Src -SourceHarnessDir $harnessRoot2079 -ActiveCetModName 'Edgerunners2079Dev' -TargetBrokerRoot $st15Broker2 -TargetSavedGamesDir $st15Saves -ManagedJsonPath $st15Mg2 -ActivityJsonPath $st15Ha2 -GameProcessName 'NoSuchProc_Cb2079_ST15' -CooldownSeconds 0 -ExpectedCodewareSha256 $pCwHash -ExpectedAudiowareSha256 $pAwHash
            } catch {
                if ($_.Exception.Message -match 'PRE_FLIGHT_DEP_FAIL') { $threwPrepDep = $true }
            }
            if (-not $threwPrepDep) {
                [void]$stFailures.Add('ST15.4c Missing Audioware script after -DeployMod must fail closed at Assert-Cb2079AudioPluginPreFlight')
            }

            # ST15.5: CLI -WarmServe -DeployMod without gitl_live_test lease fails closed before touching sandbox GameDir
            $st15LeaseGd = Join-Path $stRoot 'st15_lease_gd'
            [System.IO.Directory]::CreateDirectory($st15LeaseGd) | Out-Null
            $savedHeld15 = $env:CP_LOCK_HELD_RESOURCES
            $prevEap15b = $ErrorActionPreference
            try {
                $env:CP_LOCK_HELD_RESOURCES = ''
                $ErrorActionPreference = 'Continue'
                $wsDepOut = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -WarmServe -DeployMod -GameDir $st15LeaseGd 2>&1 | Out-String)
                $wsDepCode = $LASTEXITCODE
                if ($wsDepCode -eq 0 -or $wsDepOut -notmatch 'CP_LOCK_HELD_RESOURCES' -or [System.IO.Directory]::Exists((Join-Path $st15LeaseGd 'r6'))) {
                    [void]$stFailures.Add("ST15.5 -WarmServe -DeployMod without gitl_live_test lease must fail closed before touching GameDir (exit=$wsDepCode)")
                }
            } finally {
                $env:CP_LOCK_HELD_RESOURCES = $savedHeld15
                $ErrorActionPreference = $prevEap15b
            }
        } catch {
            [void]$stFailures.Add("ST15 exception: $($_.Exception.Message)")
        }

        if ($stFailures.Count -gt 0) {
            foreach ($f in $stFailures) { [Console]::Error.WriteLine("SELFTEST_FAIL: $f") }
            exit 1
        }
        Write-Output 'GITL_SELFTEST_PASS checks=1,2,3,4,5,6,7,8,9,10,11,12,13,14,15 failures=0'
        exit 0
    } finally {
        if ([System.IO.Directory]::Exists($stRoot)) {
            try { [System.IO.Directory]::Delete($stRoot, $true) } catch {}
        }
    }
}

# ===========================================================================
# Warm Client Modes (-WarmStatus / -StopWarm / -WarmSend) - Zero <GameDir>/<SavedGames> I/O
# ===========================================================================
if ($DeployMod -and ($WarmStatus -or $StopWarm -or $WarmSend)) {
    try {
        $null = Assert-Cb2079DeployModMode -DeployModFlag $true -LaunchGameFlag ([bool]$LaunchGame) -WarmServeFlag ([bool]$WarmServe) -WarmSendFlag ([bool]$WarmSend) -WarmStatusFlag ([bool]$WarmStatus) -StopWarmFlag ([bool]$StopWarm)
    } catch {
        [Console]::Error.WriteLine($_.Exception.Message)
        exit 2
    }
}

if ($WarmStatus) {
    $ws = Get-CpWarmSessionStatus -BrokerRoot $BrokerRoot -RepoName 'cb2079'
    Write-Output ($ws | ConvertTo-Json -Depth 8)
    exit 0
}

if ($StopWarm) {
    $stopRes = Send-CpWarmRequest -BrokerRoot $BrokerRoot -RepoName 'cb2079' -Action 'stop' -WaitTimeoutSec 120
    if ($stopRes.ExitCode -eq 0) {
        Write-Output 'WARM_STOP_OK'
    } else {
        [Console]::Error.WriteLine("WARM_STOP_FAIL exit=$($stopRes.ExitCode): $($stopRes.Error)")
    }
    exit $stopRes.ExitCode
}

if ($WarmSend) {
    $waitSec = [Math]::Max(300, (@($ScenariosList).Count * ($TimeoutSec + 30)) + 120)
    $sendRes = Send-CpWarmRequest -BrokerRoot $BrokerRoot -RepoName 'cb2079' -Action 'run' -Payload @{
        scenarios        = @($ScenariosList)
        saveFixture      = $SaveFixture
        reloadSave       = [bool]$ReloadSave
        allowDestructive = [bool]$AllowDestructive
        timeoutSec       = $TimeoutSec
    } -WaitTimeoutSec $waitSec
    if ($null -ne $sendRes.Response) {
        $resp = $sendRes.Response
        if ($null -ne $resp.PSObject.Properties['staleBinaryWarning'] -and -not [string]::IsNullOrWhiteSpace([string]$resp.staleBinaryWarning)) {
            Write-Warning ([string]$resp.staleBinaryWarning)
        }
        if ($null -ne $resp.PSObject.Properties['reportPath'] -and -not [string]::IsNullOrWhiteSpace([string]$resp.reportPath)) {
            Write-Output ("WARM_REPORT={0}" -f [string]$resp.reportPath)
        }
        if ($null -ne $resp.PSObject.Properties['contactSheets']) {
            $wCsList = @($resp.contactSheets | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_) })
            if ($wCsList.Count -gt 0) {
                Write-Output ("WARM_CONTACT_SHEETS={0}" -f ($wCsList -join ','))
            }
        }
    }
    if ($sendRes.ExitCode -eq 0) {
        Write-Output ("WARM_SEND_PASS mode=warm scenarios={0}" -f ($ScenariosList -join ','))
    } else {
        [Console]::Error.WriteLine("WARM_SEND_FAIL exit=$($sendRes.ExitCode): $($sendRes.Error)")
    }
    exit $sendRes.ExitCode
}

# ===========================================================================
# Live GITL Orchestration Path (Requires Explicit -GameDir & External cp_lock.ps1)
# ===========================================================================
if ($DeployMod) {
    try {
        $null = Assert-Cb2079DeployModMode -DeployModFlag $true -LaunchGameFlag ([bool]$LaunchGame) -WarmServeFlag ([bool]$WarmServe) -WarmSendFlag ([bool]$WarmSend) -WarmStatusFlag ([bool]$WarmStatus) -StopWarmFlag ([bool]$StopWarm)
    } catch {
        [Console]::Error.WriteLine($_.Exception.Message)
        exit 2
    }
}

if ([string]::IsNullOrWhiteSpace($GameDir)) {
    [Console]::Error.WriteLine('Live mode requires -GameDir "<GameDir>" (or run -SelfTest / -WarmStatus / -WarmSend / -StopWarm).')
    exit 2
}

if ($WarmServe) {
    $null = Test-CpWarmLeaseHeld
    $LaunchGame = $true
    $ExitAfterRun = $true
}

$GameFull = Normalize-FullDir $GameDir
if ([string]::IsNullOrWhiteSpace($SavedGamesDir)) {
    $SavedGamesDir = Join-Path (Join-Path (Join-Path $env:USERPROFILE 'Saved Games') 'CD Projekt Red') 'Cyberpunk 2077'
}
$CetModsRoot = Join-Path (Join-Path (Join-Path (Join-Path (Join-Path $GameFull 'bin') 'x64') 'plugins') 'cyber_engine_tweaks') 'mods'
if ($LaunchGame -or $WarmServe) {
    $prepRes = Invoke-Cb2079PreLaunchPrep `
        -TargetGameDir $GameFull `
        -DeployModFlag ([bool]$DeployMod) `
        -SourceDir $RepoRoot `
        -SourceHarnessDir (Join-Path $PSScriptRoot 'cet_dev_harness') `
        -ActiveCetModName $CetModName `
        -TargetBrokerRoot $BrokerRoot `
        -TargetSavedGamesDir $SavedGamesDir `
        -ManagedJsonPath $ManagedGamePath `
        -ActivityJsonPath $HumanActivityPath
    if (-not [string]::IsNullOrWhiteSpace($prepRes.DeployOutput)) {
        if ($prepRes.ExitCode -eq 0) {
            Write-Output $prepRes.DeployOutput
        } else {
            [Console]::Error.WriteLine($prepRes.DeployOutput)
        }
    }
    if ($prepRes.ExitCode -ne 0) {
        [Console]::Error.WriteLine($prepRes.Error)
        exit $prepRes.ExitCode
    }
    if ($prepRes.Deployed) {
        Write-Output 'PRE_FLIGHT_DEPLOY_MOD_OK'
    }
    Write-Output 'PRE_FLIGHT_DEPS_OK codeware=1.23.1 audioware=1.12.3'
}
$CetModDir = Resolve-CetHarnessModDir -CetModsRoot $CetModsRoot -ExplicitModName $CetModName
if (-not $LaunchGame -and -not $WarmServe -and -not [System.IO.File]::Exists((Join-Path $CetModDir 'init.lua'))) {
    throw "Attach failed: staged CET harness not found at '$CetModDir\init.lua'. Start a warm session with -WarmServe or deploy with -IncludeCetDevHarness."
}

if (-not $WarmServe) {
    Assert-DestructiveGate -RequestedScenarios $ScenariosList -AllowDestructiveFlag ([bool]$AllowDestructive) -HasStagedSaveFixture (-not [string]::IsNullOrWhiteSpace($SaveFixture))
}

$gameProc = $null
$launchedPid = 0
$launchedTicks = [long]0
$stagedJournal = $null
$currentFixture2079 = $SaveFixture
$currentStagedSlot2079 = ''
$prestagedFixtures2079 = [ordered]@{}
$liveStartedUtc = [DateTime]::UtcNow.ToString('o')
$liveRunId = "{0}_{1}_{2}" -f ([DateTime]::UtcNow.ToString('yyyyMMdd_HHmmss')), $PID, ([Guid]::NewGuid().ToString('N').Substring(0, 8))
$resultsRoot2079 = Join-Path $PSScriptRoot 'test_results'
$ssOutDir = Join-Path $resultsRoot2079 $liveRunId
[System.IO.Directory]::CreateDirectory($ssOutDir) | Out-Null
$sessionOutDirs2079 = New-Object System.Collections.Generic.List[string]
$sessionOutDirs2079.Add($ssOutDir) | Out-Null

$logPathsToWatch = @(
    (Join-Path (Join-Path (Join-Path $GameFull 'r6') 'logs') 'redscript_rCURRENT.log'),
    (Join-Path (Join-Path (Join-Path $GameFull 'r6') 'logs') 'redscript_r6.log'),
    (Join-Path (Join-Path (Join-Path $GameFull 'red4ext') 'logs') 'tweakxl.log'),
    (Join-Path (Join-Path (Join-Path $GameFull 'red4ext') 'logs') 'archivexl.log'),
    (Join-Path (Join-Path (Join-Path (Join-Path $GameFull 'bin') 'x64') 'plugins\cyber_engine_tweaks') 'cyber_engine_tweaks.log'),
    (Join-Path $CetModDir ($CetModName + '.log'))
)
$reportQueueDir = Join-Path (Join-Path $env:LOCALAPPDATA 'REDEngine') 'ReportQueue'
$beforeLogSnap = Get-LogSnapshot -LogPaths $logPathsToWatch -ReportQueueDir $reportQueueDir

$scenarioReports = New-Object System.Collections.ArrayList
$logDiffsFound = @()
$logDiffComputed = $false
$liveExitCode = 1
$liveErrorMsg = ''
$effLeaseSec2079 = 900
$envLease2079 = 0
if (-not [string]::IsNullOrWhiteSpace($env:CP_LOCK_MAX_RUN_SECONDS) -and [int]::TryParse($env:CP_LOCK_MAX_RUN_SECONDS, [ref]$envLease2079) -and $envLease2079 -gt 0) {
    $effLeaseSec2079 = $envLease2079
}
if ($WarmServe) {
    $MaxRunSeconds = [Math]::Max(120, $effLeaseSec2079 - 75)
    $script:LiveRunDeadlineUtc = [DateTime]::UtcNow.AddSeconds($MaxRunSeconds)
} elseif ($MaxRunSeconds -gt 0) {
    $script:LiveRunDeadlineUtc = [DateTime]::UtcNow.AddSeconds($MaxRunSeconds)
}

try {
    # Pre-launch guard re-check: refuse -LaunchGame (exit 21) if any Cyberpunk2077 process started before launch
    $existingGameProcs = @(Get-Process -Name 'Cyberpunk2077' -ErrorAction SilentlyContinue)
    if ($LaunchGame -and $existingGameProcs.Count -gt 0) {
        $reChk = Test-Cb2079NoRunningGamePreLaunch -GameProcessName 'Cyberpunk2077' -ManagedJsonPath $ManagedGamePath -ActivityJsonPath $HumanActivityPath
        [Console]::Error.WriteLine("Refusing -LaunchGame: Cyberpunk2077.exe is already running (PID $($reChk.Pid)).")
        $liveExitCode = 21
        exit 21
    }

    # Startup stale-journal recovery (only when no game is running; enforces Human-Save Guard)
    if ($existingGameProcs.Count -eq 0 -and [System.IO.File]::Exists($ActiveJournalPath)) {
        Write-Host 'Recovering stale active_save_journal.json before run...'
        $null = Invoke-SaveJournalRecovery -ExpectedSavedGamesDir $SavedGamesDir -JournalPath $ActiveJournalPath -AssumeGameAlive $false -WitnessedManagedCleanup $false
    }

    # Pre-launch: clear any stale RPC / heartbeat files so we never accept stale readiness
    foreach ($staleRpc in @('gitl_ready.json', 'gitl_cmd.json', 'gitl_result.json', 'gitl_req.json', 'gitl_res.json', 'gitl_screenshot_req.json', 'gitl_screenshot_ack.json', 'gitl_input_req.json', 'gitl_input_ack.json')) {
        $stalePath = Join-Path $CetModDir $staleRpc
        if ([System.IO.File]::Exists($stalePath)) {
            try { [System.IO.File]::Delete($stalePath) } catch {}
        }
    }

    if (-not [string]::IsNullOrWhiteSpace($SaveFixture)) {
        if (-not $ExitAfterRun) {
            $ExitAfterRun = $true
        }
        $resolvedFixDir = if ([System.IO.Directory]::Exists($SaveFixture)) { $SaveFixture } else { Join-Path (Join-Path $PSScriptRoot 'test_saves') $SaveFixture }
        $stagedJournal = Stage-DisposableSaveFixture -FixtureDir $resolvedFixDir -TargetSavedGamesDir $SavedGamesDir -RunId $liveRunId
        $currentStagedSlot2079 = [string]$stagedJournal.stagedSlotName
        $fixKey = [System.IO.Path]::GetFileName($resolvedFixDir.TrimEnd('\', '/'))
        $currentFixture2079 = $fixKey
        $prestagedFixtures2079[$fixKey] = $currentStagedSlot2079
        if ($WarmServe) {
            $prestagedFixtures2079 = Add-CpWarmPrestagedFixtures -JournalPath $ActiveJournalPath -SavedGamesDir $SavedGamesDir -FixturesRoot (Join-Path $PSScriptRoot 'test_saves') -PrimaryFixtureName $fixKey -PrimarySlotName $currentStagedSlot2079 -MinSlotNum 901 -MaxSlotNum 999
        }
    }

    if ($LaunchGame) {
        $binX64Dir = Join-Path (Join-Path $GameFull 'bin') 'x64'
        $exePath = Join-Path $binX64Dir 'Cyberpunk2077.exe'
        $gameProc = Start-Process -FilePath $exePath -WorkingDirectory $binX64Dir -ArgumentList @('-skipStartScreen', '--launcher-skip') -PassThru
        $launchedPid = $gameProc.Id
        $launchedTicks = Get-CpProcessCreationTicks -TargetPid $launchedPid
        if ($launchedTicks -le 0) {
            $launchedTicks = $gameProc.StartTime.ToUniversalTime().ToFileTimeUtc()
        }
        Write-CpManagedGameRecord -RecordPath $ManagedGamePath -GamePid $launchedPid -StartFileTimeTicks $launchedTicks -ExePath $exePath -RunId $liveRunId
        $script:ManagedHeartbeatPid2079 = $launchedPid
        $script:ManagedHeartbeatTicks2079 = $launchedTicks
        $script:ManagedHeartbeatExe2079 = $exePath
        $script:ManagedHeartbeatRunId2079 = $liveRunId
        $script:LastManagedHeartbeatUtc2079 = [DateTime]::UtcNow
    } else {
        $gameProc = Get-Process -Name 'Cyberpunk2077' -ErrorAction SilentlyContinue | Select-Object -First 1
    }

    # Wait for fresh gitl_ready.json heartbeat with foreground-guarded VK_SPACE dismissal during engagement/loading
    $readyPath = Join-Path $CetModDir 'gitl_ready.json'
    $bootStartUtc = [DateTime]::UtcNow
    $lastBootSpaceUtc = [DateTime]::MinValue
    $bootDeadline = $bootStartUtc.AddSeconds(180)
    $readyOk = $false
    while ([DateTime]::UtcNow -lt $bootDeadline) {
        Invoke-MaybeManagedGameHeartbeat2079
        if ($WarmServe -and [System.IO.File]::Exists($BrokerPaths.HumanPausePath)) {
            $liveExitCode = 20
            throw 'HUMAN_PAUSE_TRIGGERED'
        }
        if ($null -ne $gameProc -and $gameProc.HasExited) { throw 'Cyberpunk2077.exe exited during boot.' }
        if ([System.IO.File]::Exists($readyPath)) {
            try {
                $readyMtimeUtc = [System.IO.File]::GetLastWriteTimeUtc($readyPath)
                if ($readyMtimeUtc -lt $bootStartUtc.AddSeconds(-2)) {
                    Start-Sleep -Milliseconds 300
                    continue
                }
                $hb = Get-Content -Path $readyPath -Raw | ConvertFrom-Json
                $simAdv = [bool](Get-JsonProp $hb 'simAdvancing' $false)
                $onMenu = [bool](Get-JsonProp $hb 'onMainMenu' $false)
                $preGame = [bool](Get-JsonProp $hb 'isPreGame' $false)
                $needsSpace = (-not $simAdv) -and (-not $onMenu) -and (
                    [bool](Get-JsonProp $hb 'inEngagement' $false) -or
                    [bool](Get-JsonProp $hb 'inInitUser' $false) -or
                    [bool](Get-JsonProp $hb 'loadingSkipReady' $false) -or
                    [bool](Get-JsonProp $hb 'inInitialLoading' $false) -or
                    (-not $preGame) -or
                    (([DateTime]::UtcNow - $bootStartUtc).TotalSeconds -ge 8.0)
                )
                if ($needsSpace -and ([DateTime]::UtcNow - $lastBootSpaceUtc).TotalSeconds -ge 1.5) {
                    if ($null -ne $gameProc) {
                        $gameProc.Refresh()
                        if ($gameProc.MainWindowHandle -ne [IntPtr]::Zero) {
                            $null = Send-CpSpacePulse -Hwnd $gameProc.MainWindowHandle -TryActivate $true
                            $lastBootSpaceUtc = [DateTime]::UtcNow
                        }
                    }
                }
                if ([bool](Get-JsonProp $hb 'ready' $false) -and ($onMenu -or $simAdv)) {
                    $readyOk = $true
                    break
                }
            } catch {}
        } elseif (([DateTime]::UtcNow - $bootStartUtc).TotalSeconds -ge 8.0 -and ([DateTime]::UtcNow - $lastBootSpaceUtc).TotalSeconds -ge 2.0) {
            if ($null -ne $gameProc) {
                $gameProc.Refresh()
                if ($gameProc.MainWindowHandle -ne [IntPtr]::Zero) {
                    $null = Send-CpSpacePulse -Hwnd $gameProc.MainWindowHandle -TryActivate $true
                    $lastBootSpaceUtc = [DateTime]::UtcNow
                }
            }
        }
        Start-Sleep -Milliseconds 500
    }
    if (-not $readyOk) { throw 'Timed out waiting for fresh Edgerunners2079Dev gitl_ready.json.' }

    # Verify live File-RPC ping before load_save / scenarios
    $pingRes = Invoke-CetRpc -CetModDir $CetModDir -Payload @{ action = 'ping' } -RpcTimeoutSec 20 -GameProc $gameProc -RequireProcessAlive -CheckHumanPause:$WarmServe
    if (-not [bool](Get-JsonProp $pingRes 'ok' $false)) {
        throw ("CET RPC ping failed: " + (Get-JsonProp $pingRes 'message' ''))
    }

    if (-not [string]::IsNullOrWhiteSpace($currentStagedSlot2079)) {
        $loadRes = Invoke-CetRpc -CetModDir $CetModDir -Payload @{ action = 'load_save'; saveName = $currentStagedSlot2079; timeoutSec = 120 } -RpcTimeoutSec 130 -GameProc $gameProc -RequireProcessAlive -AllowLoadingSkipPulse -CheckHumanPause:$WarmServe
        if (-not [bool](Get-JsonProp $loadRes 'ok' $false)) {
            throw ("load_save failed: " + (Get-JsonProp $loadRes 'message' ''))
        }
    }

    if ($WarmServe) {
        Clear-CpWarmIpcDir -BrokerRoot $BrokerRoot
        $bootModStat2079 = Get-CpWorktreeModStat -WorktreeRoot $RepoRoot -ModFolderName 'Edgerunners2079' -ArchivePrefix 'Edgerunners2079'
        $myStartTicks2079 = Get-CpProcessCreationTicks -TargetPid $PID
        $warmSessionData2079 = @{
            sessionId             = $liveRunId
            journalRunId          = if ($null -ne $stagedJournal) { [string](Get-JsonProp $stagedJournal 'runId' $liveRunId) } else { '' }
            repoName              = 'cb2079'
            cetModName            = $CetModName
            worktree              = $RepoRoot
            gameDir               = $GameFull
            savedGamesDir         = $SavedGamesDir
            serverPid             = $PID
            serverStartUtcTicks   = $myStartTicks2079
            gamePid               = $launchedPid
            gameStartUtcTicks     = $launchedTicks
            currentFixture        = $currentFixture2079
            currentStagedSlot     = $currentStagedSlot2079
            prestagedFixtures     = $prestagedFixtures2079
            leaseDeadlineUtcTicks = $script:LiveRunDeadlineUtc.Ticks
            idleTimeoutSec        = $IdleTimeoutSec
            bootModStat           = $bootModStat2079
        }
        Write-CpWarmSessionRecord -BrokerRoot $BrokerRoot -SessionData $warmSessionData2079
        Write-Host ("[WARM-SERVE] Ready (session={0}, fixture='{1}', slot='{2}', idleTTL={3}s)" -f $liveRunId, $currentFixture2079, $currentStagedSlot2079, $IdleTimeoutSec)

        $lastActivityUtc = [DateTime]::UtcNow
        $batchNum = 0
        $srcScen2079 = Join-Path $PSScriptRoot 'cet_dev_harness\scenarios.lua'
        $srcScenSubDir2079 = Join-Path $PSScriptRoot 'cet_dev_harness\scenarios'
        $liveExitCode = 0
        while ($true) {
            Invoke-MaybeManagedGameHeartbeat2079
            if ([System.IO.File]::Exists($BrokerPaths.HumanPausePath)) {
                $liveExitCode = 20
                break
            }
            if ($null -ne $gameProc -and $gameProc.HasExited) {
                $liveExitCode = 1
                break
            }
            $nowUtc = [DateTime]::UtcNow
            if ($nowUtc -ge $script:LiveRunDeadlineUtc) {
                break
            }
            if ($IdleTimeoutSec -gt 0 -and ($nowUtc - $lastActivityUtc).TotalSeconds -ge $IdleTimeoutSec) {
                break
            }

            $req = Read-CpNextWarmRequest -BrokerRoot $BrokerRoot
            if ($null -eq $req) {
                Start-Sleep -Milliseconds 200
                continue
            }
            $lastActivityUtc = [DateTime]::UtcNow
            $reqId = [string]$req.reqId
            $reqAction = [string]$req.action

            if ($reqAction -eq 'stop') {
                Write-CpWarmResponse -BrokerRoot $BrokerRoot -RequestId $reqId -ResponseObj @{ ok = $true; exitCode = 0; stopped = $true }
                break
            }

            if ($reqAction -eq 'run') {
                $batchNum++
                $batchId = "{0}_warm_{1:D3}" -f ([DateTime]::UtcNow.ToString('yyyyMMdd_HHmmss')), $batchNum
                $batchOutDir = Join-Path $resultsRoot2079 $batchId
                [System.IO.Directory]::CreateDirectory($batchOutDir) | Out-Null
                $sessionOutDirs2079.Add($batchOutDir) | Out-Null
                $staleWarning = ''

                try {
                    if ([System.IO.File]::Exists($srcScen2079)) {
                        $dstScen = Join-Path $CetModDir 'scenarios.lua'
                        $tmpScen = "{0}.tmp.{1}.{2}" -f $dstScen, $PID, ([Guid]::NewGuid().ToString('N').Substring(0, 8))
                        [System.IO.File]::Copy($srcScen2079, $tmpScen, $true)
                        try {
                            if ([System.IO.File]::Exists($dstScen)) {
                                [System.IO.File]::Replace($tmpScen, $dstScen, [NullString]::Value)
                            } else {
                                [System.IO.File]::Move($tmpScen, $dstScen)
                            }
                        } finally {
                            if ([System.IO.File]::Exists($tmpScen)) {
                                try { [System.IO.File]::Delete($tmpScen) } catch {}
                            }
                        }
                    }
                    # Atomically hot-sync cet_dev_harness\scenarios\*.lua and prune deleted sub-files
                    $dstScenSubDir = Join-Path $CetModDir 'scenarios'
                    $expectedWarmSubSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
                    if ([System.IO.Directory]::Exists($srcScenSubDir2079)) {
                        if (-not [System.IO.Directory]::Exists($dstScenSubDir)) {
                            [System.IO.Directory]::CreateDirectory($dstScenSubDir) | Out-Null
                        }
                        foreach ($srcSubLua in @(Get-ChildItem -LiteralPath $srcScenSubDir2079 -Filter '*.lua' -File -ErrorAction SilentlyContinue | Sort-Object Name)) {
                            $dstSubFile = Join-Path $dstScenSubDir $srcSubLua.Name
                            $tmpSubFile = "{0}.tmp.{1}.{2}" -f $dstSubFile, $PID, ([Guid]::NewGuid().ToString('N').Substring(0, 8))
                            [System.IO.File]::Copy($srcSubLua.FullName, $tmpSubFile, $true)
                            try {
                                if ([System.IO.File]::Exists($dstSubFile)) {
                                    [System.IO.File]::Replace($tmpSubFile, $dstSubFile, [NullString]::Value)
                                } else {
                                    [System.IO.File]::Move($tmpSubFile, $dstSubFile)
                                }
                            } finally {
                                if ([System.IO.File]::Exists($tmpSubFile)) {
                                    try { [System.IO.File]::Delete($tmpSubFile) } catch {}
                                }
                            }
                            [void]$expectedWarmSubSet.Add([System.IO.Path]::GetFullPath($dstSubFile))
                        }
                    }
                    if ([System.IO.Directory]::Exists($dstScenSubDir)) {
                        foreach ($dstSubLua in @(Get-ChildItem -LiteralPath $dstScenSubDir -Filter '*.lua' -File -ErrorAction SilentlyContinue)) {
                            $dstSubFull = [System.IO.Path]::GetFullPath($dstSubLua.FullName)
                            if (-not $expectedWarmSubSet.Contains($dstSubFull)) {
                                try { [System.IO.File]::Delete($dstSubFull) } catch {}
                            }
                        }
                    }

                    $curModStat = Get-CpWorktreeModStat -WorktreeRoot $RepoRoot -ModFolderName 'Edgerunners2079' -ArchivePrefix 'Edgerunners2079'
                    if (Test-CpWorktreeModStatChanged -BootStat $bootModStat2079 -CurrentStat $curModStat) {
                        $staleWarning = 'Worktree .reds/.yaml/.archive files changed since warm boot; run -StopWarm, deploy_to_gamedir.ps1, then start a fresh -WarmServe or cold run.'
                    }

                    $pl = $req.payload
                    $reqScenarios = [string[]]@(if ($null -ne $pl -and $null -ne $pl.PSObject.Properties['scenarios']) { @($pl.scenarios) } else { @() })
                    $reqFixture = if ($null -ne $pl -and $null -ne $pl.PSObject.Properties['saveFixture']) { [string]$pl.saveFixture } else { '' }
                    $reqReload = if ($null -ne $pl -and $null -ne $pl.PSObject.Properties['reloadSave']) { [bool]$pl.reloadSave } else { $false }
                    $reqAllowDest = if ($null -ne $pl -and $null -ne $pl.PSObject.Properties['allowDestructive']) { [bool]$pl.allowDestructive } else { $false }
                    $reqTimeout = if ($null -ne $pl -and $null -ne $pl.PSObject.Properties['timeoutSec'] -and [int]$pl.timeoutSec -gt 0) { [int]$pl.timeoutSec } else { $TimeoutSec }

                    Assert-DestructiveGate -RequestedScenarios $reqScenarios -AllowDestructiveFlag $reqAllowDest -HasStagedSaveFixture (-not [string]::IsNullOrWhiteSpace($currentStagedSlot2079))

                    if (-not [string]::IsNullOrWhiteSpace($reqFixture)) {
                        $reqFixKey = [System.IO.Path]::GetFileName($reqFixture.TrimEnd('\', '/'))
                        if (-not $reqFixKey.Equals($currentFixture2079, [StringComparison]::OrdinalIgnoreCase)) {
                            $matchedSlot = ''
                            foreach ($pk in $prestagedFixtures2079.Keys) {
                                if ($pk.Equals($reqFixKey, [StringComparison]::OrdinalIgnoreCase)) {
                                    $matchedSlot = [string]$prestagedFixtures2079[$pk]
                                    break
                                }
                            }
                            if ([string]::IsNullOrWhiteSpace($matchedSlot)) {
                                throw ("Fixture '$reqFixKey' was not pre-staged at -WarmServe boot (REDengine 2.51 caches save dirs at boot). Available: {0}." -f ($prestagedFixtures2079.Keys -join ', '))
                            }
                            $currentStagedSlot2079 = $matchedSlot
                            $currentFixture2079 = $reqFixKey
                            $warmSessionData2079['currentFixture'] = $currentFixture2079
                            $warmSessionData2079['currentStagedSlot'] = $currentStagedSlot2079
                            Write-CpWarmSessionRecord -BrokerRoot $BrokerRoot -SessionData $warmSessionData2079
                            $swLoad = Invoke-CetRpc -CetModDir $CetModDir -Payload @{ action = 'load_save'; saveName = $currentStagedSlot2079; timeoutSec = 120 } -RpcTimeoutSec 130 -GameProc $gameProc -RequireProcessAlive -AllowLoadingSkipPulse -CheckHumanPause
                            if (-not [bool](Get-JsonProp $swLoad 'ok' $false)) { throw ("Warm fixture switch load_save failed: " + (Get-JsonProp $swLoad 'message' '')) }
                        } elseif ($reqReload -and -not [string]::IsNullOrWhiteSpace($currentStagedSlot2079)) {
                            $rlLoad = Invoke-CetRpc -CetModDir $CetModDir -Payload @{ action = 'load_save'; saveName = $currentStagedSlot2079; timeoutSec = 120 } -RpcTimeoutSec 130 -GameProc $gameProc -RequireProcessAlive -AllowLoadingSkipPulse -CheckHumanPause
                            if (-not [bool](Get-JsonProp $rlLoad 'ok' $false)) { throw ("Warm -ReloadSave failed: " + (Get-JsonProp $rlLoad 'message' '')) }
                        }
                    } elseif ($reqReload -and -not [string]::IsNullOrWhiteSpace($currentStagedSlot2079)) {
                        $rlLoad = Invoke-CetRpc -CetModDir $CetModDir -Payload @{ action = 'load_save'; saveName = $currentStagedSlot2079; timeoutSec = 120 } -RpcTimeoutSec 130 -GameProc $gameProc -RequireProcessAlive -AllowLoadingSkipPulse -CheckHumanPause
                        if (-not [bool](Get-JsonProp $rlLoad 'ok' $false)) { throw ("Warm -ReloadSave failed: " + (Get-JsonProp $rlLoad 'message' '')) }
                    }

                    $bLogBefore = Get-LogSnapshot -LogPaths $logPathsToWatch -ReportQueueDir $reportQueueDir
                    $bReports = New-Object System.Collections.ArrayList
                    $bOk = $true
                    $bErr = ''
                    foreach ($sc in $reqScenarios) {
                        $scRes = Invoke-CetRpc -CetModDir $CetModDir -Payload @{ action = 'run_scenario'; scenario = $sc; timeoutSec = $reqTimeout } -RpcTimeoutSec ($reqTimeout + 15) -GameProc $gameProc -RequireProcessAlive -ScreenshotOutDir $batchOutDir -CheckHumanPause
                        $scOk = [bool](Get-JsonProp $scRes 'ok' $false)
                        $scMsg = [string](Get-JsonProp $scRes 'message' '')
                        $scLogs = @(Get-JsonProp $scRes 'logs' @())
                        $scData = Get-JsonProp $scRes 'data' $null
                        $scSnap = Get-JsonProp $scRes 'snapshot' $null
                        [void]$bReports.Add([ordered]@{ scenario = $sc; ok = $scOk; message = $scMsg; logs = $scLogs; data = $scData; snapshot = $scSnap })
                        if ($null -ne $scData) {
                            $fd = Get-JsonProp $scData 'fitmentDump' $null
                            if ($null -ne $fd) {
                                Write-JsonAtomicHost -DstPath (Join-Path $batchOutDir 'fitment_dump.json') -Obj $fd
                            }
                            $apiChk = Get-JsonProp $scData 'apiCheck' $null
                            if ($null -ne $apiChk) {
                                Write-JsonAtomicHost -DstPath (Join-Path $batchOutDir 'fitment_xform_api_check.json') -Obj $apiChk
                            }
                        }
                        if (-not $scOk) {
                            $bOk = $false
                            $bErr = "Scenario '$sc' failed: $scMsg"
                            break
                        }
                    }
                    $bLogDiffs = @(Compare-LogSnapshots -BeforeSnap $bLogBefore -LogPaths $logPathsToWatch -ReportQueueDir $reportQueueDir)
                    if ($bLogDiffs.Count -gt 0) {
                        $bOk = $false
                        if ([string]::IsNullOrWhiteSpace($bErr)) { $bErr = "Log/crash diff detected $($bLogDiffs.Count) error(s)" }
                    }
                    $bShots = @(Get-ChildItem -LiteralPath $batchOutDir -Filter '*.png' -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch '^contact_sheet_.*\.png$' } | Sort-Object Name | ForEach-Object { $_.Name })
                    $bContactSheets = @()
                    if ($bShots.Count -ge 4) {
                        try {
                            $bContactSheets = @(New-CpContactSheetPng -ImageDir $batchOutDir -MinScreenshots 4 -MaxTilesPerSheet 9 -MaxBytes 2000000)
                        } catch {
                            Write-Warning ("Contact sheet stitch failed in {0}: {1}" -f $batchOutDir, $_.Exception.Message)
                        }
                    }
                    $bReportPath = Join-Path $batchOutDir 'report.json'
                    Write-JsonAtomicHost -DstPath $bReportPath -Obj ([ordered]@{
                        runId              = $batchId
                        mode               = 'warm'
                        fixture            = $currentFixture2079
                        stagedSlot         = $currentStagedSlot2079
                        staleBinaryWarning = $staleWarning
                        finishedUtc        = [DateTime]::UtcNow.ToString('o')
                        exitCode           = if ($bOk) { 0 } else { 1 }
                        error              = $bErr
                        scenarios          = @($reqScenarios)
                        results            = @($bReports)
                        screenshots        = $bShots
                        contactSheets      = @($bContactSheets)
                        logDiffs           = @($bLogDiffs)
                    })
                    Write-CpWarmResponse -BrokerRoot $BrokerRoot -RequestId $reqId -ResponseObj @{
                        ok                 = $bOk
                        exitCode           = if ($bOk) { 0 } else { 1 }
                        mode               = 'warm'
                        reportPath         = $bReportPath
                        contactSheets      = @($bContactSheets)
                        staleBinaryWarning = $staleWarning
                        error              = $bErr
                    }
                } catch {
                    $bErrEx = $_.Exception.Message
                    if ($bErrEx -match 'HUMAN_PAUSE_TRIGGERED') {
                        try { $null = Invoke-CetRpc -CetModDir $CetModDir -Payload @{ action = 'cancel' } -RpcTimeoutSec 5 -GameProc $gameProc } catch {}
                        Write-CpWarmResponse -BrokerRoot $BrokerRoot -RequestId $reqId -ResponseObj @{ ok = $false; exitCode = 20; mode = 'warm'; error = 'Blocked by HUMAN_PAUSE' }
                        $liveExitCode = 20
                        break
                    }
                    Write-CpWarmResponse -BrokerRoot $BrokerRoot -RequestId $reqId -ResponseObj @{ ok = $false; exitCode = 1; mode = 'warm'; error = $bErrEx; staleBinaryWarning = $staleWarning }
                    if ($null -ne $gameProc -and $gameProc.HasExited) { $liveExitCode = 1; break }
                    try { $null = Invoke-CetRpc -CetModDir $CetModDir -Payload @{ action = 'cancel' } -RpcTimeoutSec 5 -GameProc $gameProc } catch {}
                }
            }
        }
    } else {
        foreach ($sc in $ScenariosList) {
            $scRes = Invoke-CetRpc -CetModDir $CetModDir -Payload @{ action = 'run_scenario'; scenario = $sc; timeoutSec = $TimeoutSec } -RpcTimeoutSec ($TimeoutSec + 15) -GameProc $gameProc -RequireProcessAlive -ScreenshotOutDir $ssOutDir
            $scOk = [bool](Get-JsonProp $scRes 'ok' $false)
            $scMsg = [string](Get-JsonProp $scRes 'message' '')
            $scLogs = @(Get-JsonProp $scRes 'logs' @())
            $scData = Get-JsonProp $scRes 'data' $null
            $scSnap = Get-JsonProp $scRes 'snapshot' $null
            [void]$scenarioReports.Add([ordered]@{ scenario = $sc; ok = $scOk; message = $scMsg; logs = $scLogs; data = $scData; snapshot = $scSnap })
            if ($null -ne $scData) {
                $fd = Get-JsonProp $scData 'fitmentDump' $null
                if ($null -ne $fd) {
                    Write-JsonAtomicHost -DstPath (Join-Path $ssOutDir 'fitment_dump.json') -Obj $fd
                }
                $apiChk = Get-JsonProp $scData 'apiCheck' $null
                if ($null -ne $apiChk) {
                    Write-JsonAtomicHost -DstPath (Join-Path $ssOutDir 'fitment_xform_api_check.json') -Obj $apiChk
                }
            }
            if (-not $scOk) {
                throw ("Scenario '$sc' failed: " + $scMsg)
            }
            Write-Output ("GITL_SCENARIO_PASS scenario={0}" -f $sc)
        }

        $logDiffsFound = @(Compare-LogSnapshots -BeforeSnap $beforeLogSnap -LogPaths $logPathsToWatch -ReportQueueDir $reportQueueDir)
        $logDiffComputed = $true
        if ($logDiffsFound.Count -gt 0) {
            throw ("Log/crash diff detected {0} error(s): {1}" -f $logDiffsFound.Count, ($logDiffsFound -join ' | '))
        }

        $liveExitCode = 0
        Write-Output ("GITL_LIVE_PASS scenarios={0}" -f ($ScenariosList -join ','))
    }
} catch {
    $liveErrorMsg = $_.Exception.Message
    if ($liveErrorMsg -notmatch 'HUMAN_PAUSE_TRIGGERED') {
        throw
    }
} finally {
    if (($ExitAfterRun -or $WarmServe) -and $null -ne $gameProc -and -not $gameProc.HasExited) {
        try { $null = Invoke-CetRpc -CetModDir $CetModDir -Payload @{ action = 'exit_game' } -RpcTimeoutSec 10 -GameProc $gameProc } catch {}
        if (-not $gameProc.WaitForExit(15000)) {
            try {
                $null = Stop-ManagedGameProcess -Proc $gameProc -ExpectedStartUtcTicks $launchedTicks -RunId $liveRunId -LastManagedExitPath $LastManagedExitPath
            } catch {
                Write-Warning ("Stop-ManagedGameProcess failed during teardown: {0}" -f $_.Exception.Message)
            }
        }
    }
    if (-not $logDiffComputed) {
        try { $logDiffsFound = @(Compare-LogSnapshots -BeforeSnap $beforeLogSnap -LogPaths $logPathsToWatch -ReportQueueDir $reportQueueDir) } catch {}
    }
    $alive = ($null -ne $gameProc -and -not $gameProc.HasExited) -or (@(Get-Process -Name 'Cyberpunk2077' -ErrorAction SilentlyContinue).Count -gt 0)
    if (-not $alive -and $launchedPid -gt 0 -and $launchedTicks -gt 0) {
        # Write last_managed_exit.json BEFORE deleting managed_game.json (race-free attribution)
        $nowExitTicks = [DateTime]::UtcNow.Ticks
        try {
            Write-LastManagedExitRecord -RecordPath $LastManagedExitPath -GamePid $launchedPid -StartFileTimeTicks $launchedTicks -CurrentRunId $liveRunId -ExitUtcTicks $nowExitTicks -SavesSettledUtcTicks $nowExitTicks
        } catch {}
        if (Test-ManagedGameOwnership -TargetPid $launchedPid -TargetStartUtcTicks $launchedTicks -ManagedJsonPath $ManagedGamePath) {
            try { [System.IO.File]::Delete($ManagedGamePath) } catch {}
        }
    }
    $activeZip = ''
    if ($null -ne $stagedJournal) {
        $activeZip = [string](Get-JsonProp $stagedJournal 'backupZipPath' '')
    }
    if ([System.IO.File]::Exists($ActiveJournalPath) -and -not [string]::IsNullOrWhiteSpace($SavedGamesDir)) {
        try {
            $null = Invoke-SaveJournalRecovery -ExpectedSavedGamesDir $SavedGamesDir -JournalPath $ActiveJournalPath -AssumeGameAlive $alive -WitnessedManagedCleanup ($null -ne $stagedJournal)
        } catch {
            $recErr = "Save journal recovery failed during teardown: $($_.Exception.Message)"
            Write-Warning $recErr
            [Console]::Error.WriteLine($recErr)
            if ([string]::IsNullOrWhiteSpace($liveErrorMsg)) {
                $liveErrorMsg = $recErr
            } else {
                $liveErrorMsg = "$liveErrorMsg | $recErr"
            }
            $liveExitCode = 23
        }
    }
    if (-not $alive) {
        try { $null = Invoke-PruneSaveBackups -ProtectedZipPath $activeZip -KeepLatest 8 } catch {}
        if ($LaunchGame -or $ExitAfterRun -or $WarmServe) {
            foreach ($dumpCand in @(Get-ChildItem -LiteralPath $CetModDir -Filter 'gitl_fitment_*.json' -File -ErrorAction SilentlyContinue)) {
                try { Copy-Item -LiteralPath $dumpCand.FullName -Destination (Join-Path $ssOutDir $dumpCand.Name) -Force } catch {}
            }
            try { $null = Remove-CpAllDevCetHarnesses -GameDir $GameFull -ArchiveLogsToDir $ssOutDir -BrokerRoot $BrokerRoot -IgnoreServerPid $PID } catch {}
        }
    }
    try {
        $shots = @(Get-ChildItem -LiteralPath $ssOutDir -Filter '*.png' -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch '^contact_sheet_.*\.png$' } | Sort-Object Name | ForEach-Object { $_.Name })
        $contactSheets = @()
        if ($shots.Count -ge 4) {
            try {
                $contactSheets = @(New-CpContactSheetPng -ImageDir $ssOutDir -MinScreenshots 4 -MaxTilesPerSheet 9 -MaxBytes 2000000)
            } catch {
                Write-Warning ("Contact sheet stitch failed in {0}: {1}" -f $ssOutDir, $_.Exception.Message)
            }
        }
        $reportMode2079 = if ($WarmServe) { 'warm' } elseif ($LaunchGame) { 'LaunchGame' } else { 'Attach' }
        $reportObj = [ordered]@{
            runId         = $liveRunId
            mode          = $reportMode2079
            startedUtc    = $liveStartedUtc
            finishedUtc   = [DateTime]::UtcNow.ToString('o')
            exitCode      = $liveExitCode
            error         = $liveErrorMsg
            scenarios     = @($ScenariosList)
            results       = @($scenarioReports)
            screenshots   = $shots
            contactSheets = @($contactSheets)
            logDiffs      = @($logDiffsFound)
        }
        Write-JsonAtomicHost -DstPath (Join-Path $ssOutDir 'report.json') -Obj $reportObj
        if ($contactSheets.Count -gt 0) {
            Write-Output ("GITL_CONTACT_SHEETS={0}" -f ($contactSheets -join ','))
        }
    } catch {}
    try {
        $null = Invoke-CpPruneTestResults -ResultsRoot $resultsRoot2079 -KeepLatestRuns 10 -ProtectDirs @($sessionOutDirs2079.ToArray())
    } catch {}
    if ($WarmServe) {
        try { Clear-CpWarmIpcDir -BrokerRoot $BrokerRoot } catch {}
        try { Remove-CpWarmSessionRecord -BrokerRoot $BrokerRoot } catch {}
    }
}
exit $liveExitCode
