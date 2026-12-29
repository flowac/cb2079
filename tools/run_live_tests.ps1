<#
.SYNOPSIS
    Dev-only CET 1.39 Game-in-the-Loop (GITL) live test orchestrator for Cyberpunk 2079 (Patch 2.51).

.DESCRIPTION
    Coordinates File-RPC v2 with Edgerunners2079Dev, foreground-guarded VK_SPACE
    ("Press Space to Continue", scancode 0x39) dismissal, fail-closed active_save_journal.json
    (schemaVersion: 1) save staging/recovery, managed_game.json (pid, start_time_utc_ticks)
    process ownership checks, DPI-aware 64-pixel black-frame screenshot checks, hang detection,
    log/crash diffing, and an 8-check offline -SelfTest suite.
#>

[CmdletBinding()]
param(
    [string]$GameDir = '',
    [string]$SavedGamesDir = '',
    [string]$CetModName = 'Edgerunners2079Dev',
    [string]$SaveFixture = '',
    [string[]]$Scenarios = @('smoke_systems'),
    [switch]$LaunchGame,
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
Import-Module $CpGitlCommonModule -ErrorAction Stop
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
    'rg_nos_real_keys_and_javelina_wheelie',
    'rg_street_race_burnout_and_rivals',
    'rg_pursuit_drive_spikes_knobby_and_db',
    'rg_cyberware_hop_reflex_cam_hp_coinstall'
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
        [string]$ManagedJsonPath = $ManagedGamePath
    )
    if ($null -eq $Proc -or $Proc.HasExited) { return $true }
    $ticks = [int64]$Proc.StartTime.ToUniversalTime().ToFileTimeUtc()
    if (-not (Test-CpManagedGameOwnership -TargetPid $Proc.Id -TargetStartUtcTicks $ticks -RecordPath $ManagedJsonPath)) {
        throw "Refusing to kill unmanaged Cyberpunk2077.exe PID $($Proc.Id) (not recorded in managed_game.json with matching start_time_utc_ticks)."
    }
    Stop-CpManagedCyberpunkProcess -ExpectedPid $Proc.Id -ExpectedFileTimeTicks $ticks -RecordPath $ManagedJsonPath
    return $true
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
        [string]$BackupsDir = ''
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

    $runId = "{0}_{1}" -f ([DateTime]::UtcNow.ToString('yyyyMMdd_HHmmss')), ([Guid]::NewGuid().ToString('N').Substring(0, 8))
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
function Invoke-CetRpc {
    param(
        [string]$CetModDir,
        [hashtable]$Payload,
        [int]$RpcTimeoutSec = 60,
        [System.Diagnostics.Process]$GameProc = $null,
        [switch]$RequireProcessAlive,
        [string]$ScreenshotOutDir = '',
        [switch]$AllowLoadingSkipPulse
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
                        '1'      { return @{ vk = 0x31; scan = 0x02; ext = $false } }
                        'LSHIFT' { return @{ vk = 0xA0; scan = 0x2A; ext = $false } }
                        'LCTRL'  { return @{ vk = 0xA2; scan = 0x1D; ext = $false } }
                        'CAPS'   { return @{ vk = 0x14; scan = 0x3A; ext = $false } }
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
if ($SelfTest) {
    $stRoot = Join-Path $env:TEMP ("cb2079_gitl_selftest_{0}_{1}" -f $PID, ([Guid]::NewGuid().ToString('N').Substring(0, 8)))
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

        if ($stFailures.Count -gt 0) {
            foreach ($f in $stFailures) { [Console]::Error.WriteLine("SELFTEST_FAIL: $f") }
            exit 1
        }
        Write-Output 'GITL_SELFTEST_PASS checks=1,2,3,4,5,6,7,8,9,10,11 failures=0'
        exit 0
    } finally {
        if ([System.IO.Directory]::Exists($stRoot)) {
            try { [System.IO.Directory]::Delete($stRoot, $true) } catch {}
        }
    }
}

# ===========================================================================
# Live GITL Orchestration Path (Requires Explicit -GameDir & External cp_lock.ps1)
# ===========================================================================
if ([string]::IsNullOrWhiteSpace($GameDir)) {
    [Console]::Error.WriteLine('Live mode requires -GameDir "<GameDir>" (or run -SelfTest for offline verification).')
    exit 2
}

$GameFull = Normalize-FullDir $GameDir
$CetModsRoot = Join-Path (Join-Path (Join-Path (Join-Path (Join-Path $GameFull 'bin') 'x64') 'plugins') 'cyber_engine_tweaks') 'mods'
$CetModDir = Resolve-CetHarnessModDir -CetModsRoot $CetModsRoot -ExplicitModName $CetModName

Assert-DestructiveGate -RequestedScenarios $ScenariosList -AllowDestructiveFlag ([bool]$AllowDestructive) -HasStagedSaveFixture (-not [string]::IsNullOrWhiteSpace($SaveFixture))

$gameProc = $null
$launchedPid = 0
$launchedTicks = [long]0
$stagedJournal = $null
$liveStartedUtc = [DateTime]::UtcNow.ToString('o')
$liveRunId = "{0}_{1}_{2}" -f ([DateTime]::UtcNow.ToString('yyyyMMdd_HHmmss')), $PID, ([Guid]::NewGuid().ToString('N').Substring(0, 8))
$ssOutDir = Join-Path (Join-Path $PSScriptRoot 'test_results') $liveRunId
[System.IO.Directory]::CreateDirectory($ssOutDir) | Out-Null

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
$liveExitCode = 1
$liveErrorMsg = ''
if ($MaxRunSeconds -gt 0) {
    $script:LiveRunDeadlineUtc = [DateTime]::UtcNow.AddSeconds($MaxRunSeconds)
}

try {
    # Pre-launch guard: refuse -LaunchGame (exit 21) if any Cyberpunk2077 process is already running
    $existingGameProcs = @(Get-Process -Name 'Cyberpunk2077' -ErrorAction SilentlyContinue)
    if ($LaunchGame -and $existingGameProcs.Count -gt 0) {
        $unmProc = $existingGameProcs[0]
        $unmTicks = [long]0
        try { $unmTicks = $unmProc.StartTime.ToUniversalTime().ToFileTimeUtc() } catch {}
        if (-not (Test-ManagedGameOwnership -TargetPid $unmProc.Id -TargetStartUtcTicks $unmTicks -ManagedJsonPath $ManagedGamePath)) {
            $nowUtc = [DateTime]::UtcNow
            try {
                Write-JsonAtomicHost -DstPath $HumanActivityPath -Obj ([ordered]@{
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
        [Console]::Error.WriteLine("Refusing -LaunchGame: Cyberpunk2077.exe is already running (PID $($unmProc.Id)).")
        $liveExitCode = 21
        exit 21
    }

    if ([string]::IsNullOrWhiteSpace($SavedGamesDir)) {
        $SavedGamesDir = Join-Path (Join-Path (Join-Path $env:USERPROFILE 'Saved Games') 'CD Projekt Red') 'Cyberpunk 2077'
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
        $stagedJournal = Stage-DisposableSaveFixture -FixtureDir $SaveFixture -TargetSavedGamesDir $SavedGamesDir
    }

    if ($LaunchGame) {
        $binX64Dir = Join-Path (Join-Path $GameFull 'bin') 'x64'
        $exePath = Join-Path $binX64Dir 'Cyberpunk2077.exe'
        $gameProc = Start-Process -FilePath $exePath -WorkingDirectory $binX64Dir -ArgumentList @('-skipStartScreen', '--launcher-skip') -PassThru
        $launchedPid = $gameProc.Id
        $launchedTicks = $gameProc.StartTime.ToUniversalTime().ToFileTimeUtc()
        Write-JsonAtomicHost -DstPath $ManagedGamePath -Obj ([ordered]@{
            pid                  = $launchedPid
            start_time_utc_ticks = $launchedTicks
            start_time_utc       = [DateTime]::UtcNow.ToString('o')
            exe_path             = $exePath
            run_id               = $liveRunId
        })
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
    $pingRes = Invoke-CetRpc -CetModDir $CetModDir -Payload @{ action = 'ping' } -RpcTimeoutSec 20 -GameProc $gameProc -RequireProcessAlive
    if (-not [bool](Get-JsonProp $pingRes 'ok' $false)) {
        throw ("CET RPC ping failed: " + (Get-JsonProp $pingRes 'message' ''))
    }

    if ($null -ne $stagedJournal) {
        $loadRes = Invoke-CetRpc -CetModDir $CetModDir -Payload @{ action = 'load_save'; saveName = $stagedJournal.stagedSlotName; timeoutSec = 120 } -RpcTimeoutSec 130 -GameProc $gameProc -RequireProcessAlive -AllowLoadingSkipPulse
        if (-not [bool](Get-JsonProp $loadRes 'ok' $false)) {
            throw ("load_save failed: " + (Get-JsonProp $loadRes 'message' ''))
        }
    }

    foreach ($sc in $ScenariosList) {
        $scRes = Invoke-CetRpc -CetModDir $CetModDir -Payload @{ action = 'run_scenario'; scenario = $sc; timeoutSec = $TimeoutSec } -RpcTimeoutSec ($TimeoutSec + 15) -GameProc $gameProc -RequireProcessAlive -ScreenshotOutDir $ssOutDir
        $scOk = [bool](Get-JsonProp $scRes 'ok' $false)
        $scMsg = [string](Get-JsonProp $scRes 'message' '')
        $scLogs = @(Get-JsonProp $scRes 'logs' @())
        [void]$scenarioReports.Add([ordered]@{ scenario = $sc; ok = $scOk; message = $scMsg; logs = $scLogs })
        if (-not $scOk) {
            throw ("Scenario '$sc' failed: " + $scMsg)
        }
        Write-Output ("GITL_SCENARIO_PASS scenario={0}" -f $sc)
    }

    $logDiffsFound = @(Compare-LogSnapshots -BeforeSnap $beforeLogSnap -LogPaths $logPathsToWatch -ReportQueueDir $reportQueueDir)
    if ($logDiffsFound.Count -gt 0) {
        throw ("Log/crash diff detected {0} error(s): {1}" -f $logDiffsFound.Count, ($logDiffsFound -join ' | '))
    }

    $liveExitCode = 0
    Write-Output ("GITL_LIVE_PASS scenarios={0}" -f ($ScenariosList -join ','))
    exit 0
} catch {
    $liveErrorMsg = $_.Exception.Message
    throw
} finally {
    if ($ExitAfterRun -and $null -ne $gameProc -and -not $gameProc.HasExited) {
        try { $null = Invoke-CetRpc -CetModDir $CetModDir -Payload @{ action = 'exit_game' } -RpcTimeoutSec 10 -GameProc $gameProc } catch {}
        if (-not $gameProc.WaitForExit(15000)) {
            try { $null = Stop-ManagedGameProcess -Proc $gameProc } catch {}
        }
    }
    $alive = ($null -ne $gameProc -and -not $gameProc.HasExited) -or (@(Get-Process -Name 'Cyberpunk2077' -ErrorAction SilentlyContinue).Count -gt 0)
    if (-not $alive -and $launchedPid -gt 0 -and $launchedTicks -gt 0) {
        if (Test-ManagedGameOwnership -TargetPid $launchedPid -TargetStartUtcTicks $launchedTicks -ManagedJsonPath $ManagedGamePath) {
            try { [System.IO.File]::Delete($ManagedGamePath) } catch {}
        }
        $nowExitTicks = [DateTime]::UtcNow.Ticks
        try {
            Write-LastManagedExitRecord -RecordPath $LastManagedExitPath -GamePid $launchedPid -StartFileTimeTicks $launchedTicks -CurrentRunId $liveRunId -ExitUtcTicks $nowExitTicks -SavesSettledUtcTicks $nowExitTicks
        } catch {}
    }
    $activeZip = ''
    if ($null -ne $stagedJournal) {
        $activeZip = [string](Get-JsonProp $stagedJournal 'backupZipPath' '')
    }
    if ([System.IO.File]::Exists($ActiveJournalPath) -and -not [string]::IsNullOrWhiteSpace($SavedGamesDir)) {
        try { $null = Invoke-SaveJournalRecovery -ExpectedSavedGamesDir $SavedGamesDir -JournalPath $ActiveJournalPath -AssumeGameAlive $alive -WitnessedManagedCleanup ($null -ne $stagedJournal) } catch {}
    }
    if (-not $alive) {
        try { $null = Invoke-PruneSaveBackups -ProtectedZipPath $activeZip -KeepLatest 8 } catch {}
    }
    try {
        $shots = @(Get-ChildItem -LiteralPath $ssOutDir -Filter '*.png' -File -ErrorAction SilentlyContinue | Sort-Object Name | ForEach-Object { $_.Name })
        $reportObj = [ordered]@{
            runId       = $liveRunId
            startedUtc  = $liveStartedUtc
            finishedUtc = [DateTime]::UtcNow.ToString('o')
            exitCode    = $liveExitCode
            error       = $liveErrorMsg
            scenarios   = @($ScenariosList)
            results     = @($scenarioReports)
            screenshots = $shots
            logDiffs    = @($logDiffsFound)
        }
        Write-JsonAtomicHost -DstPath (Join-Path $ssOutDir 'report.json') -Obj $reportObj
    } catch {}
}
