<#
.SYNOPSIS
    Self-contained, sandboxed offline test suite for cp_lock.ps1, deploy_to_gamedir.ps1,
    and init_vanilla_cache.ps1.

.DESCRIPTION
    100% portable, zero-secrets, strictly isolated inside %TEMP%\cb2079_test_<pid>_<guid>.
    Never touches real <GameDir>, real Saved Games, live %LOCALAPPDATA%\cp_broker, or
    sibling repositories.
#>

[CmdletBinding()]
param(
    [int]$SuiteTimeoutSeconds = 300
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ToolsDir   = Split-Path -Parent $MyInvocation.MyCommand.Path
$CpLockPs1  = Join-Path $ToolsDir 'cp_lock.ps1'
$DeployPs1  = Join-Path $ToolsDir 'deploy_to_gamedir.ps1'
$InitCachePs1 = Join-Path $ToolsDir 'init_vanilla_cache.ps1'

$SandboxName = "cb2079_test_{0}_{1}" -f $PID, ([Guid]::NewGuid().ToString('N').Substring(0, 8))
$SandboxRoot = [System.IO.Path]::GetFullPath((Join-Path $env:TEMP $SandboxName)).TrimEnd('\', '/')
$SandboxPrefix = $SandboxRoot + '\'
[System.IO.Directory]::CreateDirectory($SandboxRoot) | Out-Null

$TrackedProcs = New-Object System.Collections.ArrayList
$SuiteSw = [System.Diagnostics.Stopwatch]::StartNew()
$PassCount = 0
$FailCount = 0

function Assert-InSandbox {
    param([string]$Path)
    $full = [System.IO.Path]::GetFullPath($Path).TrimEnd('\', '/')
    if (-not $full.Equals($SandboxRoot, [StringComparison]::OrdinalIgnoreCase) -and
        -not $full.StartsWith($SandboxPrefix, [StringComparison]::OrdinalIgnoreCase)) {
        throw "SANDBOX GUARD VIOLATION: '$full' is outside '$SandboxRoot'."
    }
    return $full
}

function Assert-Budget {
    if ($SuiteSw.Elapsed.TotalSeconds -ge $SuiteTimeoutSeconds) {
        throw "Suite watchdog timeout exceeded (${SuiteTimeoutSeconds}s)."
    }
}

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) {
        throw "Assertion failed: $Message"
    }
}

function Assert-Equal {
    param([object]$Actual, [object]$Expected, [string]$Message)
    if ($Actual -ne $Expected) {
        throw "Assertion failed ($Message): expected='$Expected' actual='$Actual'"
    }
}

function Get-FileSha256Upper {
    param([string]$Path)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $fs = [System.IO.File]::OpenRead($Path)
    try {
        $hash = $sha.ComputeHash($fs)
        return ([System.BitConverter]::ToString($hash)).Replace('-', '').ToUpperInvariant()
    } finally {
        $fs.Dispose()
        $sha.Dispose()
    }
}

function Start-TrackedPs {
    param(
        [string[]]$ArgList,
        [switch]$RedirectStdout
    )
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = 'powershell.exe'
    $escaped = @()
    foreach ($a in $ArgList) {
        if ($a -match '[\s"]') {
            $escaped += ('"' + ($a -replace '"', '\"') + '"')
        } else {
            $escaped += $a
        }
    }
    $psi.Arguments = ($escaped -join ' ')
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    if ($RedirectStdout) {
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
    }
    $p = [System.Diagnostics.Process]::Start($psi)
    [void]$TrackedProcs.Add($p)
    return $p
}

function Invoke-PsSync {
    param(
        [string]$ScriptPath,
        [string[]]$ArgList,
        [int]$TimeoutMs = 60000
    )
    Assert-Budget
    $p = Start-TrackedPs -ArgList (@('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $ScriptPath) + $ArgList) -RedirectStdout
    $stdoutTask = $p.StandardOutput.ReadToEndAsync()
    $stderrTask = $p.StandardError.ReadToEndAsync()
    if (-not $p.WaitForExit($TimeoutMs)) {
        try { $p.Kill() } catch {}
        throw "$ScriptPath timed out after $($TimeoutMs)ms."
    }
    return [pscustomobject]@{
        ExitCode = $p.ExitCode
        Stdout   = $stdoutTask.GetAwaiter().GetResult()
        Stderr   = $stderrTask.GetAwaiter().GetResult()
    }
}

function Invoke-CpLockSync {
    param([string[]]$ArgList)
    return Invoke-PsSync -ScriptPath $CpLockPs1 -ArgList $ArgList -TimeoutMs 60000
}

function Run-TestCase {
    param(
        [string]$Name,
        [scriptblock]$Body
    )
    Assert-Budget
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    try {
        & $Body
        $sw.Stop()
        $script:PassCount++
        Write-Output ("[PASS] {0} ({1:N2}s)" -f $Name, $sw.Elapsed.TotalSeconds)
    } catch {
        $sw.Stop()
        $script:FailCount++
        Write-Output ("[FAIL] {0} ({1:N2}s): {2}" -f $Name, $sw.Elapsed.TotalSeconds, $_.Exception.Message)
    }
}

# Compile disposable MockCyberpunk2077.exe inside sandbox
$MockExePath = Assert-InSandbox (Join-Path $SandboxRoot 'MockCyberpunk2077.exe')
$mockCs = @'
using System;
using System.Threading;
public static class Program {
    public static void Main(string[] args) {
        int ms = 30000;
        if (args.Length > 0) int.TryParse(args[0], out ms);
        Thread.Sleep(ms);
    }
}
'@
Add-Type -TypeDefinition $mockCs -OutputAssembly $MockExePath -OutputType ConsoleApplication

# Load CpLockNative helper for creation ticks lookup in tests
if (-not ([System.Management.Automation.PSTypeName]'TestWin32Helper').Type) {
    $helperCs = @'
using System;
using System.Runtime.InteropServices;
public static class TestWin32Helper {
    [StructLayout(LayoutKind.Sequential)]
    public struct FILETIME { public uint dwLow; public uint dwHigh; public long ToTicks() { return ((long)dwHigh << 32) | (uint)dwLow; } }
    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern IntPtr OpenProcess(uint access, bool inherit, uint pid);
    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern bool GetProcessTimes(IntPtr h, out FILETIME ct, out FILETIME et, out FILETIME kt, out FILETIME ut);
    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern bool CloseHandle(IntPtr h);
    public static long GetCreationTicks(int pid) {
        IntPtr h = OpenProcess(0x1000, false, (uint)pid);
        if (h == IntPtr.Zero) return 0;
        try {
            FILETIME ct, et, kt, ut;
            if (!GetProcessTimes(h, out ct, out et, out kt, out ut)) return 0;
            return ct.ToTicks();
        } finally { CloseHandle(h); }
    }
}
'@
    Add-Type -TypeDefinition $helperCs -Language CSharp
}

try {
    # -----------------------------------------------------------------------
    # Test 1: PS 5.1 AST + ASCII-Only Check
    # -----------------------------------------------------------------------
    Run-TestCase 'Test 1: PS 5.1 AST + ASCII-Only Check' {
        $psFiles = @(Get-ChildItem -LiteralPath $ToolsDir -Filter '*.ps1' -File)
        Assert-True ($psFiles.Count -ge 4) 'Expected at least 4 tools/*.ps1 files'
        foreach ($f in $psFiles) {
            $tokens = $null
            $parseErrors = $null
            [void][System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$tokens, [ref]$parseErrors)
            Assert-Equal $parseErrors.Count 0 ("AST parse errors in $($f.Name): " + (($parseErrors | ForEach-Object { $_.Message }) -join '; '))

            $bytes = [System.IO.File]::ReadAllBytes($f.FullName)
            $nonAscii = 0
            foreach ($b in $bytes) {
                if ($b -gt 127) { $nonAscii++ }
            }
            Assert-Equal $nonAscii 0 "Non-ASCII byte(s) found in $($f.Name)"
        }
    }

    # -----------------------------------------------------------------------
    # Test 2: Real Mutual Exclusion
    # -----------------------------------------------------------------------
    Run-TestCase 'Test 2: Real Mutual Exclusion' {
        $bRoot = Assert-InSandbox (Join-Path $SandboxRoot 't2_broker')
        $wt1   = Assert-InSandbox (Join-Path $SandboxRoot 't2_wt1')
        $wt2   = Assert-InSandbox (Join-Path $SandboxRoot 't2_wt2')
        $logF  = Assert-InSandbox (Join-Path $SandboxRoot 't2_events.log')
        [System.IO.Directory]::CreateDirectory($wt1) | Out-Null
        [System.IO.Directory]::CreateDirectory($wt2) | Out-Null

        $scriptA = Assert-InSandbox (Join-Path $SandboxRoot 't2_a.ps1')
        $scriptB = Assert-InSandbox (Join-Path $SandboxRoot 't2_b.ps1')
        [System.IO.File]::WriteAllText($scriptA, "Add-Content -Path '$logF' -Value ('A START ' + [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()); Start-Sleep -Milliseconds 700; Add-Content -Path '$logF' -Value ('A END ' + [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds())")
        [System.IO.File]::WriteAllText($scriptB, "Add-Content -Path '$logF' -Value ('B START ' + [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()); Start-Sleep -Milliseconds 700; Add-Content -Path '$logF' -Value ('B END ' + [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds())")

        $pA = Start-TrackedPs -ArgList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $CpLockPs1, 'run', '-LockProfile', 'tts_gpu_gen', '-Worktree', $wt1, '-BrokerRoot', $bRoot, '-AcquireTimeoutSeconds', '30', '-PollMs', '50', '-Skip', 'Desktop,Vram,Version,SteamDialog', '-Command', 'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $scriptA)
        $pB = Start-TrackedPs -ArgList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $CpLockPs1, 'run', '-LockProfile', 'tts_gpu_gen', '-Worktree', $wt2, '-BrokerRoot', $bRoot, '-AcquireTimeoutSeconds', '30', '-PollMs', '50', '-Skip', 'Desktop,Vram,Version,SteamDialog', '-Command', 'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $scriptB)

        Assert-True ($pA.WaitForExit(30000)) 'pA timed out'
        Assert-True ($pB.WaitForExit(30000)) 'pB timed out'
        Assert-Equal $pA.ExitCode 0 'pA exit code'
        Assert-Equal $pB.ExitCode 0 'pB exit code'

        $lines = @(Get-Content -LiteralPath $logF)
        Assert-Equal $lines.Count 4 'Expected 4 START/END lines'
        $first = ($lines[0] -split ' ')[0]
        $second = ($lines[1] -split ' ')[0]
        Assert-Equal $first $second 'First job must END before second job STARTs (zero overlap)'
    }

    # -----------------------------------------------------------------------
    # Test 3: Hierarchical Multi-Lock Anti-Deadlock + FIFO Order
    # -----------------------------------------------------------------------
    Run-TestCase 'Test 3: Hierarchical Multi-Lock Anti-Deadlock + FIFO Order' {
        $bRoot = Assert-InSandbox (Join-Path $SandboxRoot 't3_broker')
        $wt1   = Assert-InSandbox (Join-Path $SandboxRoot 't3_wt1')
        $wt2   = Assert-InSandbox (Join-Path $SandboxRoot 't3_wt2')
        $wt3   = Assert-InSandbox (Join-Path $SandboxRoot 't3_wt3')
        $wt4   = Assert-InSandbox (Join-Path $SandboxRoot 't3_wt4')
        foreach ($d in @($wt1, $wt2, $wt3, $wt4)) { [System.IO.Directory]::CreateDirectory($d) | Out-Null }

        # Part A: Staggered A=[wt1,gpu], B=[wt1,gpu], C=[wt2,gpu] -> zero deadlock
        $sShort = Assert-InSandbox (Join-Path $SandboxRoot 't3_short.ps1')
        [System.IO.File]::WriteAllText($sShort, 'Start-Sleep -Milliseconds 300')
        $p1 = Start-TrackedPs -ArgList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $CpLockPs1, 'run', '-LockProfile', 'tts_gpu_gen', '-Worktree', $wt1, '-BrokerRoot', $bRoot, '-AcquireTimeoutSeconds', '30', '-PollMs', '50', '-Skip', 'Desktop,Vram,Version,SteamDialog', '-Command', 'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $sShort)
        Start-Sleep -Milliseconds 100
        $p2 = Start-TrackedPs -ArgList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $CpLockPs1, 'run', '-LockProfile', 'tts_gpu_gen', '-Worktree', $wt1, '-BrokerRoot', $bRoot, '-AcquireTimeoutSeconds', '30', '-PollMs', '50', '-Skip', 'Desktop,Vram,Version,SteamDialog', '-Command', 'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $sShort)
        Start-Sleep -Milliseconds 100
        $p3 = Start-TrackedPs -ArgList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $CpLockPs1, 'run', '-LockProfile', 'tts_gpu_gen', '-Worktree', $wt2, '-BrokerRoot', $bRoot, '-AcquireTimeoutSeconds', '30', '-PollMs', '50', '-Skip', 'Desktop,Vram,Version,SteamDialog', '-Command', 'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $sShort)
        foreach ($pr in @($p1, $p2, $p3)) {
            Assert-True ($pr.WaitForExit(30000)) 'Multi-lock job timed out (deadlock?)'
            Assert-Equal $pr.ExitCode 0 'Multi-lock job exit code'
        }

        # Part B: Strict FIFO order A -> B -> C -> D on gpu_exclusive
        $fifoLog = Assert-InSandbox (Join-Path $SandboxRoot 't3_fifo.log')
        $pHoldA = Start-TrackedPs -ArgList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $CpLockPs1, 'hold', '-LockProfile', 'tts_gpu_gen', '-Worktree', $wt1, '-BrokerRoot', $bRoot, '-AcquireTimeoutSeconds', '20', '-PollMs', '50', '-Skip', 'Desktop,Vram,Version,SteamDialog') -RedirectStdout
        $lineA = $pHoldA.StandardOutput.ReadLine()
        Assert-Equal $lineA 'LEASE_ACQUIRED' 'Holder A must print LEASE_ACQUIRED'
        Add-Content -Path $fifoLog -Value 'A'

        $waiterSpecs = @(
            @{ Label = 'B'; Wt = $wt2; ExpectedDepth = 1 },
            @{ Label = 'C'; Wt = $wt3; ExpectedDepth = 2 },
            @{ Label = 'D'; Wt = $wt4; ExpectedDepth = 3 }
        )
        $waiterProcs = @()
        foreach ($ws in $waiterSpecs) {
            $wScript = Assert-InSandbox (Join-Path $SandboxRoot ("t3_w_{0}.ps1" -f $ws.Label))
            [System.IO.File]::WriteAllText($wScript, "Add-Content -Path '$fifoLog' -Value '$($ws.Label)'")
            $wp = Start-TrackedPs -ArgList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $CpLockPs1, 'run', '-LockProfile', 'tts_gpu_gen', '-Worktree', $ws.Wt, '-BrokerRoot', $bRoot, '-AcquireTimeoutSeconds', '30', '-PollMs', '50', '-Skip', 'Desktop,Vram,Version,SteamDialog', '-Command', 'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $wScript)
            $waiterProcs += $wp

            # Poll status -Json until gpu_exclusive queue depth == ExpectedDepth
            $qSw = [System.Diagnostics.Stopwatch]::StartNew()
            $observed = $false
            while ($qSw.Elapsed.TotalSeconds -lt 15) {
                $st = Invoke-CpLockSync -ArgList @('status', '-BrokerRoot', $bRoot, '-Json')
                if ($st.ExitCode -eq 0 -and -not [string]::IsNullOrWhiteSpace($st.Stdout)) {
                    $stObj = $st.Stdout | ConvertFrom-Json
                    $qProp = $stObj.queue.PSObject.Properties['gpu_exclusive']
                    if ($null -ne $qProp -and @($qProp.Value).Count -eq $ws.ExpectedDepth) {
                        $observed = $true
                        break
                    }
                }
                Start-Sleep -Milliseconds 100
            }
            Assert-True $observed "Expected gpu_exclusive queue depth $($ws.ExpectedDepth) for waiter $($ws.Label)"
        }

        # Release A
        $pHoldA.Kill()
        [void]$pHoldA.WaitForExit(5000)

        foreach ($wp in $waiterProcs) {
            Assert-True ($wp.WaitForExit(30000)) 'FIFO waiter timed out'
            Assert-Equal $wp.ExitCode 0 'FIFO waiter exit code'
        }

        $order = (Get-Content -LiteralPath $fifoLog) -join '->'
        Assert-Equal $order 'A->B->C->D' 'Strict FIFO order'
    }

    # -----------------------------------------------------------------------
    # Test 4: Dead & Reused-PID Ticket Pruning
    # -----------------------------------------------------------------------
    Run-TestCase 'Test 4: Dead & Reused-PID Ticket Pruning' {
        $bRoot = Assert-InSandbox (Join-Path $SandboxRoot 't4_broker')
        $wt1   = Assert-InSandbox (Join-Path $SandboxRoot 't4_wt1')
        [System.IO.Directory]::CreateDirectory($wt1) | Out-Null

        $gpuQ = Assert-InSandbox (Join-Path (Join-Path $bRoot 'queue') 'gpu_exclusive')
        [System.IO.Directory]::CreateDirectory($gpuQ) | Out-Null

        # Seed earliest ticket with dead PID and second ticket with LIVE PID ($PID) + wrong creation_ticks
        $deadTicket   = Assert-InSandbox (Join-Path $gpuQ '00000000000000000001_999999_12345_dead0001.ticket')
        $reusedTicket = Assert-InSandbox (Join-Path $gpuQ ("00000000000000000002_{0}_1_reus0002.ticket" -f $PID))
        [System.IO.File]::WriteAllText($deadTicket, 'dead')
        [System.IO.File]::WriteAllText($reusedTicket, 'reused')

        $res = Invoke-CpLockSync -ArgList @('run', '-LockProfile', 'tts_gpu_gen', '-Worktree', $wt1, '-BrokerRoot', $bRoot, '-AcquireTimeoutSeconds', '15', '-PollMs', '50', '-Skip', 'Desktop,Vram,Version,SteamDialog', '-Command', 'cmd.exe', '/c', 'echo', 'PRUNED_OK')
        Assert-Equal $res.ExitCode 0 "Pruned acquisition failed: $($res.Stderr)"
        Assert-True (-not [System.IO.File]::Exists($deadTicket)) 'Dead ticket should be pruned'
        Assert-True (-not [System.IO.File]::Exists($reusedTicket)) 'Reused-PID ticket should be pruned'
    }

    # -----------------------------------------------------------------------
    # Test 5: TerminateProcess Crash Auto-Release + hold Lifecycle
    # -----------------------------------------------------------------------
    Run-TestCase 'Test 5: TerminateProcess Crash Auto-Release + hold Lifecycle' {
        $bRoot = Assert-InSandbox (Join-Path $SandboxRoot 't5_broker')
        $wt1   = Assert-InSandbox (Join-Path $SandboxRoot 't5_wt1')
        [System.IO.Directory]::CreateDirectory($wt1) | Out-Null

        $pHold = Start-TrackedPs -ArgList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $CpLockPs1, 'hold', '-LockProfile', 'tts_gpu_gen', '-Worktree', $wt1, '-BrokerRoot', $bRoot, '-AcquireTimeoutSeconds', '15', '-PollMs', '50', '-Skip', 'Desktop,Vram,Version,SteamDialog') -RedirectStdout
        $ready = $pHold.StandardOutput.ReadLine()
        Assert-Equal $ready 'LEASE_ACQUIRED' 'hold must flush LEASE_ACQUIRED'

        $st1 = Invoke-CpLockSync -ArgList @('status', '-BrokerRoot', $bRoot, '-Json')
        $st1Obj = $st1.Stdout | ConvertFrom-Json
        $gpuHolder = @($st1Obj.holders | Where-Object { $_.resource -eq 'gpu_exclusive' })
        Assert-Equal $gpuHolder.Count 1 'Expected 1 gpu_exclusive holder'
        Assert-Equal $gpuHolder[0].stale $false 'Holder should be live'

        Stop-Process -Id $pHold.Id -Force
        Assert-True ($pHold.WaitForExit(5000)) 'Killed hold process did not exit within 5s'

        $st2 = Invoke-CpLockSync -ArgList @('status', '-BrokerRoot', $bRoot, '-Json')
        $st2Obj = $st2.Stdout | ConvertFrom-Json
        $staleHolder = @($st2Obj.holders | Where-Object { $_.resource -eq 'gpu_exclusive' })
        Assert-True ($staleHolder.Count -eq 1 -and $staleHolder[0].stale -eq $true) 'Crashed sidecar should report stale=true'

        $resNext = Invoke-CpLockSync -ArgList @('run', '-LockProfile', 'tts_gpu_gen', '-Worktree', $wt1, '-BrokerRoot', $bRoot, '-AcquireTimeoutSeconds', '10', '-PollMs', '50', '-Skip', 'Desktop,Vram,Version,SteamDialog', '-Command', 'cmd.exe', '/c', 'echo', 'RECOVERED_OK')
        Assert-Equal $resNext.ExitCode 0 "Next acquisition after crash failed: $($resNext.Stderr)"
    }

    # -----------------------------------------------------------------------
    # Test 6: Win32 Job Object Child-Tree Kill (KILL_ON_JOB_CLOSE)
    # -----------------------------------------------------------------------
    Run-TestCase 'Test 6: Win32 Job Object Child-Tree Kill' {
        $bRoot = Assert-InSandbox (Join-Path $SandboxRoot 't6_broker')
        $wt1   = Assert-InSandbox (Join-Path $SandboxRoot 't6_wt1')
        $childPidFile = Assert-InSandbox (Join-Path $SandboxRoot 't6_child.pid')
        $grandPidFile = Assert-InSandbox (Join-Path $SandboxRoot 't6_grand.pid')
        [System.IO.Directory]::CreateDirectory($wt1) | Out-Null

        $spawnerPs1 = Assert-InSandbox (Join-Path $SandboxRoot 't6_spawner.ps1')
        $spawnerBody = @"
Set-Content -Path '$childPidFile' -Value `$PID
`$gc = Start-Process -FilePath '$MockExePath' -ArgumentList '60000' -PassThru -WindowStyle Hidden
Set-Content -Path '$grandPidFile' -Value `$gc.Id
Start-Sleep -Seconds 60
"@
        [System.IO.File]::WriteAllText($spawnerPs1, $spawnerBody)

        $res = Invoke-CpLockSync -ArgList @('run', '-LockProfile', 'offline_verify', '-Worktree', $wt1, '-BrokerRoot', $bRoot, '-AcquireTimeoutSeconds', '10', '-MaxRunSeconds', '2', '-PollMs', '50', '-Skip', 'Desktop,Vram,Version,SteamDialog', '-Command', 'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $spawnerPs1)
        Assert-Equal $res.ExitCode 124 "Expected timeout exit code 124 (stderr=$($res.Stderr))"

        Assert-True ([System.IO.File]::Exists($childPidFile)) 'Child PID file missing'
        Assert-True ([System.IO.File]::Exists($grandPidFile)) 'Grandchild PID file missing'
        $cPid = [int](Get-Content -LiteralPath $childPidFile -Raw).Trim()
        $gPid = [int](Get-Content -LiteralPath $grandPidFile -Raw).Trim()

        $deadSw = [System.Diagnostics.Stopwatch]::StartNew()
        $bothDead = $false
        while ($deadSw.Elapsed.TotalSeconds -lt 5) {
            $cAlive = $null -ne (Get-Process -Id $cPid -ErrorAction SilentlyContinue)
            $gAlive = $null -ne (Get-Process -Id $gPid -ErrorAction SilentlyContinue)
            if (-not $cAlive -and -not $gAlive) {
                $bothDead = $true
                break
            }
            Start-Sleep -Milliseconds 100
        }
        Assert-True $bothDead "Child ($cPid) and grandchild ($gPid) must both be dead within 5s"
    }

    # -----------------------------------------------------------------------
    # Test 7: Exit-Code Contract & HUMAN_PAUSE / Unmanaged vs Managed PID Safety
    # -----------------------------------------------------------------------
    Run-TestCase 'Test 7: Exit-Code Contract & HUMAN_PAUSE / Managed PID Safety' {
        $bRoot = Assert-InSandbox (Join-Path $SandboxRoot 't7_broker')
        $wt1   = Assert-InSandbox (Join-Path $SandboxRoot 't7_wt1')
        $gDir  = Assert-InSandbox (Join-Path $SandboxRoot 't7_gamedir')
        $sDir  = Assert-InSandbox (Join-Path $SandboxRoot 't7_saves')
        foreach ($d in @($wt1, $gDir, $sDir)) { [System.IO.Directory]::CreateDirectory($d) | Out-Null }

        # 7a. pause -> status paused -> gitl_live_test exits 20 -> resume unblocks
        $rPause = Invoke-CpLockSync -ArgList @('pause', '-BrokerRoot', $bRoot, '-Reason', 'UnitTestPause')
        Assert-Equal $rPause.ExitCode 0 'pause exit code'
        $rStat = Invoke-CpLockSync -ArgList @('status', '-BrokerRoot', $bRoot, '-Json')
        Assert-Equal (($rStat.Stdout | ConvertFrom-Json).human_pause) $true 'status should show human_pause=true'

        $rBlocked = Invoke-CpLockSync -ArgList @('run', '-LockProfile', 'gitl_live_test', '-Worktree', $wt1, '-BrokerRoot', $bRoot, '-GameDir', $gDir, '-SavedGamesDir', $sDir, '-GameProcessName', 'MockCyberpunk2077', '-AcquireTimeoutSeconds', '5', '-Skip', 'Desktop,Vram,Version,SteamDialog', '-Command', 'cmd.exe', '/c', 'echo', 'NO')
        Assert-Equal $rBlocked.ExitCode 20 'HUMAN_PAUSE must return exit 20'

        $rResume = Invoke-CpLockSync -ArgList @('resume', '-BrokerRoot', $bRoot)
        Assert-Equal $rResume.ExitCode 0 'resume exit code'

        # 7b. Unmanaged MockCyberpunk2077.exe -> exit 21 and stays alive
        $mockProc = Start-Process -FilePath $MockExePath -ArgumentList '30000' -PassThru -WindowStyle Hidden
        [void]$TrackedProcs.Add($mockProc)
        Start-Sleep -Milliseconds 150

        $rUnm = Invoke-CpLockSync -ArgList @('run', '-LockProfile', 'gitl_live_test', '-Worktree', $wt1, '-BrokerRoot', $bRoot, '-GameDir', $gDir, '-SavedGamesDir', $sDir, '-GameProcessName', 'MockCyberpunk2077', '-AcquireTimeoutSeconds', '10', '-Skip', 'Desktop,Vram,Version,SteamDialog', '-Command', 'cmd.exe', '/c', 'echo', 'NO')
        Assert-Equal $rUnm.ExitCode 21 'Unmanaged game process must return exit 21'
        Assert-True (-not $mockProc.HasExited) 'Unmanaged game process must stay alive'

        # 7c. Record exact (PID, CreationTimeTicks) in managed_game.json -> reconciler kills it and runs payload (0)
        $mgDir = Assert-InSandbox (Join-Path $bRoot 'state')
        [System.IO.Directory]::CreateDirectory($mgDir) | Out-Null
        $mgPath = Assert-InSandbox (Join-Path $mgDir 'managed_game.json')
        $mockTicks = [TestWin32Helper]::GetCreationTicks($mockProc.Id)
        $mgJson = ([ordered]@{
            pid                  = $mockProc.Id
            start_time_utc_ticks = $mockTicks
            exe_path             = $MockExePath
            run_id               = 'test_orphan'
        } | ConvertTo-Json)
        [System.IO.File]::WriteAllText($mgPath, $mgJson)

        $rMan = Invoke-CpLockSync -ArgList @('run', '-LockProfile', 'gitl_live_test', '-Worktree', $wt1, '-BrokerRoot', $bRoot, '-GameDir', $gDir, '-SavedGamesDir', $sDir, '-GameProcessName', 'MockCyberpunk2077', '-AcquireTimeoutSeconds', '10', '-Skip', 'Desktop,Vram,Version,SteamDialog', '-Command', 'cmd.exe', '/c', 'echo', 'MANAGED_CLEAN')
        Assert-Equal $rMan.ExitCode 0 "Managed orphan cleanup + payload failed: $($rMan.Stderr)"
        Assert-True ($mockProc.WaitForExit(3000)) 'Managed orphan process should have been killed'
        Assert-True (-not [System.IO.File]::Exists($mgPath)) 'managed_game.json should be cleared'

        # 7d. Synthetic version.json mismatch -> exit 23
        $vCache = Assert-InSandbox (Join-Path $bRoot 'vanilla_251_cache')
        [System.IO.Directory]::CreateDirectory($vCache) | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $vCache 'version.json'), '{"game_exe_sha256":"0000000000000000000000000000000000000000000000000000000000000000"}')
        $fakeExeDir = Assert-InSandbox (Join-Path (Join-Path $gDir 'bin') 'x64')
        [System.IO.Directory]::CreateDirectory($fakeExeDir) | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $fakeExeDir 'Cyberpunk2077.exe'), 'FAKE_BINARY_MISMATCH')

        $rVer = Invoke-CpLockSync -ArgList @('run', '-LockProfile', 'gitl_live_test', '-Worktree', $wt1, '-BrokerRoot', $bRoot, '-GameDir', $gDir, '-SavedGamesDir', $sDir, '-GameProcessName', 'MockCyberpunk2077', '-AcquireTimeoutSeconds', '10', '-Skip', 'Desktop,Vram,SteamDialog', '-Command', 'cmd.exe', '/c', 'echo', 'NO')
        Assert-Equal $rVer.ExitCode 23 'Version mismatch must return exit 23'

        # 7e. Lock acquisition timeout -> exit 22
        $pHold = Start-TrackedPs -ArgList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $CpLockPs1, 'hold', '-LockProfile', 'offline_verify', '-Worktree', $wt1, '-BrokerRoot', $bRoot, '-AcquireTimeoutSeconds', '10', '-PollMs', '50', '-Skip', 'Desktop,Vram,Version,SteamDialog') -RedirectStdout
        Assert-Equal ($pHold.StandardOutput.ReadLine()) 'LEASE_ACQUIRED' 'hold ready for timeout test'
        try {
            $rTo = Invoke-CpLockSync -ArgList @('run', '-LockProfile', 'offline_verify', '-Worktree', $wt1, '-BrokerRoot', $bRoot, '-AcquireTimeoutSeconds', '1', '-PollMs', '50', '-Skip', 'Desktop,Vram,Version,SteamDialog', '-Command', 'cmd.exe', '/c', 'echo', 'NO')
            Assert-Equal $rTo.ExitCode 22 'Acquire timeout must return exit 22'
        } finally {
            $pHold.Kill()
            [void]$pHold.WaitForExit(5000)
        }
    }

    # -----------------------------------------------------------------------
    # Test 8: Fail-Closed Global Save-Journal Replay
    # -----------------------------------------------------------------------
    Run-TestCase 'Test 8: Fail-Closed Global Save-Journal Replay' {
        Add-Type -AssemblyName System.IO.Compression
        Add-Type -AssemblyName System.IO.Compression.FileSystem

        $bRoot = Assert-InSandbox (Join-Path $SandboxRoot 't8_broker')
        $wt1   = Assert-InSandbox (Join-Path $SandboxRoot 't8_wt1')
        $gDir  = Assert-InSandbox (Join-Path $SandboxRoot 't8_gamedir')
        $sDir  = Assert-InSandbox (Join-Path $SandboxRoot 't8_saves')
        $otherSaves = Assert-InSandbox (Join-Path $SandboxRoot 't8_other_saves')
        $cetDir = Assert-InSandbox (Join-Path $SandboxRoot 't8_cet')
        $jDir  = Assert-InSandbox (Join-Path $bRoot 'saves')
        foreach ($d in @($wt1, $gDir, $sDir, $otherSaves, $cetDir, $jDir)) { [System.IO.Directory]::CreateDirectory($d) | Out-Null }

        $jPath = Assert-InSandbox (Join-Path $jDir 'active_save_journal.json')
        $auto0Dir = Assert-InSandbox (Join-Path $sDir 'AutoSave-0')
        $auto1Dir = Assert-InSandbox (Join-Path $sDir 'AutoSave-1')
        $man901Dir = Assert-InSandbox (Join-Path $sDir 'ManualSave-901')
        foreach ($d in @($auto0Dir, $auto1Dir, $man901Dir)) { [System.IO.Directory]::CreateDirectory($d) | Out-Null }

        $origBytes = 'GOOD_AUTOSAVE_0_PAYLOAD_BYTES'
        [System.IO.File]::WriteAllText((Join-Path $auto0Dir 'sav.dat'), 'CORRUPTED_BYTES')
        [System.IO.File]::WriteAllText((Join-Path $auto1Dir 'sav.dat'), 'NEW_VOLATILE_SAVE')
        [System.IO.File]::WriteAllText((Join-Path $man901Dir 'sav.dat'), 'STAGED_DISPOSABLE')
        [System.IO.File]::WriteAllText((Join-Path $cetDir 'gitl_cmd.json'), '{"stale":true}')
        [System.IO.File]::WriteAllText((Join-Path $cetDir 'db.sqlite3'), 'KEEP_DB')
        [System.IO.File]::WriteAllText((Join-Path $cetDir 'live_debug.txt'), 'KEEP_LOG')

        # 8a. Mismatched savedGamesDir -> exit 23 without deleting anything
        $badDirJournal = ([ordered]@{
            schemaVersion = 1
            runId = 'r1'
            savedGamesDir = $otherSaves
            stagedSlotName = 'ManualSave-901'
            stagedSlotDir = (Join-Path $otherSaves 'ManualSave-901')
            preExistingVolatileSaves = @('AutoSave-0')
            backupZipPath = ''
            runStartUtcTicks = 1
        } | ConvertTo-Json)
        [System.IO.File]::WriteAllText($jPath, $badDirJournal)
        $rBadDir = Invoke-CpLockSync -ArgList @('run', '-LockProfile', 'gitl_live_test', '-Worktree', $wt1, '-BrokerRoot', $bRoot, '-GameDir', $gDir, '-SavedGamesDir', $sDir, '-CetHarnessDir', $cetDir, '-GameProcessName', 'MockCyberpunk2077', '-AcquireTimeoutSeconds', '10', '-Skip', 'Desktop,Vram,Version,SteamDialog', '-Command', 'cmd.exe', '/c', 'echo', 'NO')
        Assert-Equal $rBadDir.ExitCode 23 'Mismatched savedGamesDir must exit 23'
        Assert-True ([System.IO.Directory]::Exists($man901Dir)) 'Nothing should be deleted on mismatch'

        # 8b. Zip-slip entry -> exit 23 without deleting anything
        $slipZip = Assert-InSandbox (Join-Path $jDir 'slip.zip')
        $za = [System.IO.Compression.ZipFile]::Open($slipZip, [System.IO.Compression.ZipArchiveMode]::Create)
        try {
            $ent = $za.CreateEntry('..\evil.txt')
            $sw = New-Object System.IO.StreamWriter($ent.Open())
            $sw.Write('EVIL')
            $sw.Dispose()
        } finally { $za.Dispose() }

        $slipJournal = ([ordered]@{
            schemaVersion = 1
            runId = 'r2'
            savedGamesDir = $sDir
            stagedSlotName = 'ManualSave-901'
            stagedSlotDir = $man901Dir
            preExistingVolatileSaves = @('AutoSave-0')
            backupZipPath = $slipZip
            runStartUtcTicks = 1
        } | ConvertTo-Json)
        [System.IO.File]::WriteAllText($jPath, $slipJournal)
        $rSlip = Invoke-CpLockSync -ArgList @('run', '-LockProfile', 'gitl_live_test', '-Worktree', $wt1, '-BrokerRoot', $bRoot, '-GameDir', $gDir, '-SavedGamesDir', $sDir, '-CetHarnessDir', $cetDir, '-GameProcessName', 'MockCyberpunk2077', '-AcquireTimeoutSeconds', '10', '-Skip', 'Desktop,Vram,Version,SteamDialog', '-Command', 'cmd.exe', '/c', 'echo', 'NO')
        Assert-Equal $rSlip.ExitCode 23 'Zip-slip must exit 23'
        Assert-True ([System.IO.Directory]::Exists($man901Dir)) 'Nothing should be deleted on zip-slip'

        # 8c. Valid journal + backup zip -> restores AutoSave-0, deletes AutoSave-1/ManualSave-901/gitl_cmd.json/journal, preserves db.sqlite3 & live_debug.txt
        $goodZip = Assert-InSandbox (Join-Path $jDir 'good.zip')
        $za2 = [System.IO.Compression.ZipFile]::Open($goodZip, [System.IO.Compression.ZipArchiveMode]::Create)
        try {
            $ent2 = $za2.CreateEntry('AutoSave-0/sav.dat')
            $sw2 = New-Object System.IO.StreamWriter($ent2.Open())
            $sw2.Write($origBytes)
            $sw2.Dispose()
        } finally { $za2.Dispose() }

        $goodJournal = ([ordered]@{
            schemaVersion = 1
            runId = 'r3'
            savedGamesDir = $sDir
            stagedSlotName = 'ManualSave-901'
            stagedSlotDir = $man901Dir
            preExistingVolatileSaves = @('AutoSave-0')
            backupZipPath = $goodZip
            runStartUtcTicks = 1
        } | ConvertTo-Json)
        [System.IO.File]::WriteAllText($jPath, $goodJournal)
        $rGood = Invoke-CpLockSync -ArgList @('run', '-LockProfile', 'gitl_live_test', '-Worktree', $wt1, '-BrokerRoot', $bRoot, '-GameDir', $gDir, '-SavedGamesDir', $sDir, '-CetHarnessDir', $cetDir, '-GameProcessName', 'MockCyberpunk2077', '-AcquireTimeoutSeconds', '10', '-Skip', 'Desktop,Vram,Version,SteamDialog', '-Command', 'cmd.exe', '/c', 'echo', 'REPLAY_OK')
        Assert-Equal $rGood.ExitCode 0 "Valid replay failed: $($rGood.Stderr)"
        Assert-Equal (Get-Content -LiteralPath (Join-Path $auto0Dir 'sav.dat') -Raw) $origBytes 'AutoSave-0 exact bytes restored'
        Assert-True (-not [System.IO.Directory]::Exists($auto1Dir)) 'AutoSave-1 deleted'
        Assert-True (-not [System.IO.Directory]::Exists($man901Dir)) 'ManualSave-901 deleted'
        Assert-True (-not [System.IO.File]::Exists($jPath)) 'Journal deleted'
        Assert-True (-not [System.IO.File]::Exists((Join-Path $cetDir 'gitl_cmd.json'))) 'Stale gitl_cmd.json deleted'
        Assert-True ([System.IO.File]::Exists((Join-Path $cetDir 'db.sqlite3'))) 'CET db.sqlite3 preserved'
        Assert-True ([System.IO.File]::Exists((Join-Path $cetDir 'live_debug.txt'))) 'CET live_debug.txt preserved'
    }

    # -----------------------------------------------------------------------
    # Test 9: deploy_to_gamedir.ps1
    # -----------------------------------------------------------------------
    Run-TestCase 'Test 9: deploy_to_gamedir.ps1' {
        $src = Assert-InSandbox (Join-Path $SandboxRoot 't9_src')
        $gd  = Assert-InSandbox (Join-Path $SandboxRoot 't9_gamedir')
        $srcScripts = Assert-InSandbox (Join-Path $src 'r6\scripts\Edgerunners2079')
        $srcTweaks  = Assert-InSandbox (Join-Path $src 'r6\tweaks\Edgerunners2079')
        $srcArch    = Assert-InSandbox (Join-Path $src 'archive\pc\mod')
        $srcCet     = Assert-InSandbox (Join-Path $src 'tools\cet_dev_harness')
        $dstOtherScripts = Assert-InSandbox (Join-Path $gd 'r6\scripts\OtherMod')
        $dstArch    = Assert-InSandbox (Join-Path $gd 'archive\pc\mod')
        $dstCet     = Assert-InSandbox (Join-Path $gd 'bin\x64\plugins\cyber_engine_tweaks\mods\Edgerunners2079Dev')
        foreach ($d in @($srcScripts, $srcTweaks, $srcArch, $srcCet, $dstOtherScripts, $dstArch, $dstCet)) {
            [System.IO.Directory]::CreateDirectory($d) | Out-Null
        }

        [System.IO.File]::WriteAllText((Join-Path $srcScripts 'Main.reds'), '// v1')
        [System.IO.File]::WriteAllText((Join-Path $srcTweaks 'Main.yaml'), 'key: 1')
        [System.IO.File]::WriteAllText((Join-Path $srcArch 'Edgerunners2079.archive'), 'ARCHIVE_V1')
        [System.IO.File]::WriteAllText((Join-Path $srcArch 'Edgerunners2079.xl'), 'xl: 1')
        [System.IO.File]::WriteAllText((Join-Path $srcCet 'init.lua'), '-- init')
        [System.IO.File]::WriteAllText((Join-Path $srcCet 'scenarios.lua'), '-- scen')

        [System.IO.File]::WriteAllText((Join-Path $dstOtherScripts 'Keep.reds'), '// other')
        [System.IO.File]::WriteAllText((Join-Path $dstArch 'OtherMod.archive'), 'OTHER_ARCHIVE')
        [System.IO.File]::WriteAllText((Join-Path $dstArch 'Edgerunners2079_Old.archive'), 'STALE_ARCHIVE')
        [System.IO.File]::WriteAllText((Join-Path $dstCet 'db.sqlite3'), 'CET_DB')
        [System.IO.File]::WriteAllText((Join-Path $dstCet 'live_debug.txt'), 'CET_LOG')

        # 9a. Refuse invalid -ModFolderName and -ArchivePrefix
        $rBad1 = Invoke-PsSync -ScriptPath $DeployPs1 -ArgList @('-SourceDir', $src, '-GameDir', $gd, '-ModFolderName', '..\evil', '-GameProcessName', 'MockCyberpunk2077')
        Assert-True ($rBad1.ExitCode -ne 0) 'Invalid ModFolderName must fail'

        $rBad2 = Invoke-PsSync -ScriptPath $DeployPs1 -ArgList @('-SourceDir', $src, '-GameDir', $gd, '-ModFolderName', 'Edgerunners2079', '-ArchivePrefix', 'bad*prefix', '-GameProcessName', 'MockCyberpunk2077')
        Assert-True ($rBad2.ExitCode -ne 0) 'Invalid ArchivePrefix must fail'
        Assert-True ([System.IO.File]::Exists((Join-Path $dstArch 'OtherMod.archive'))) 'OtherMod.archive untouched after invalid calls'

        # 9b. Refuse when MockCyberpunk2077.exe is running
        $mp = Start-Process -FilePath $MockExePath -ArgumentList '30000' -PassThru -WindowStyle Hidden
        [void]$TrackedProcs.Add($mp)
        Start-Sleep -Milliseconds 150
        try {
            $rRun = Invoke-PsSync -ScriptPath $DeployPs1 -ArgList @('-SourceDir', $src, '-GameDir', $gd, '-GameProcessName', 'MockCyberpunk2077')
            Assert-True ($rRun.ExitCode -ne 0) 'Deploy must fail while game is running'
        } finally {
            $mp.Kill()
            [void]$mp.WaitForExit(5000)
        }

        # 9c. Full deploy
        $rDep1 = Invoke-PsSync -ScriptPath $DeployPs1 -ArgList @('-SourceDir', $src, '-GameDir', $gd, '-GameProcessName', 'MockCyberpunk2077')
        Assert-Equal $rDep1.ExitCode 0 "Deploy 1 failed: $($rDep1.Stderr)"
        Assert-True ($rDep1.Stdout -match 'DEPLOY_OK') "Expected DEPLOY_OK, got: $($rDep1.Stdout)"
        Assert-True (-not [System.IO.File]::Exists((Join-Path $dstArch 'Edgerunners2079_Old.archive'))) 'Stale archive removed'
        Assert-True ([System.IO.File]::Exists((Join-Path $dstArch 'OtherMod.archive'))) 'OtherMod.archive preserved'
        Assert-True ([System.IO.File]::Exists((Join-Path $dstOtherScripts 'Keep.reds'))) 'OtherMod script preserved'
        Assert-True ([System.IO.File]::Exists((Join-Path $dstCet 'db.sqlite3'))) 'CET db.sqlite3 preserved'
        Assert-True ([System.IO.File]::Exists((Join-Path $dstCet 'live_debug.txt'))) 'CET live_debug.txt preserved'
        Assert-True ([System.IO.File]::Exists((Join-Path $dstCet 'init.lua'))) 'CET init.lua copied'
        Assert-True ([System.IO.File]::Exists((Join-Path $gd '.cp_deployed_marker_Edgerunners2079.json'))) 'Per-mod marker written'

        # 9d. Second deploy skips (0 copies)
        $rDep2 = Invoke-PsSync -ScriptPath $DeployPs1 -ArgList @('-SourceDir', $src, '-GameDir', $gd, '-GameProcessName', 'MockCyberpunk2077')
        Assert-Equal $rDep2.ExitCode 0 'Deploy 2 failed'
        Assert-True ($rDep2.Stdout -match 'DEPLOY_SKIPPED.*copies=0') "Expected DEPLOY_SKIPPED copies=0, got: $($rDep2.Stdout)"

        # 9e. Script-only edit skips unchanged archive copy (mtime unchanged)
        $dstMainArch = Join-Path $dstArch 'Edgerunners2079.archive'
        $mtimeBefore = (New-Object System.IO.FileInfo($dstMainArch)).LastWriteTimeUtc.Ticks
        Start-Sleep -Milliseconds 100
        [System.IO.File]::WriteAllText((Join-Path $srcScripts 'Main.reds'), '// v2')
        $rDep3 = Invoke-PsSync -ScriptPath $DeployPs1 -ArgList @('-SourceDir', $src, '-GameDir', $gd, '-GameProcessName', 'MockCyberpunk2077')
        Assert-Equal $rDep3.ExitCode 0 'Deploy 3 failed'
        $mtimeAfter = (New-Object System.IO.FileInfo($dstMainArch)).LastWriteTimeUtc.Ticks
        Assert-Equal $mtimeAfter $mtimeBefore 'Unchanged archive mtime must remain identical on script-only edit'

        # 9f. Per-mod marker isolation, missing-file redeploy, and clean -Uninstall
        $otherMarker = Join-Path $gd '.cp_deployed_marker_OtherMod.json'
        [System.IO.File]::WriteAllText($otherMarker, '{"mod_folder_name":"OtherMod","content_sha256":"OTHER"}')
        $legacyMarker = Join-Path $gd '.cp_deployed_marker.json'
        [System.IO.File]::WriteAllText($legacyMarker, '{"mod_folder_name":"Edgerunners2079","content_sha256":"OLD"}')

        # Deleting a deployed archive must force redeploy instead of DEPLOY_SKIPPED
        [System.IO.File]::Delete($dstMainArch)
        $rDep4 = Invoke-PsSync -ScriptPath $DeployPs1 -ArgList @('-SourceDir', $src, '-GameDir', $gd, '-GameProcessName', 'MockCyberpunk2077')
        Assert-Equal $rDep4.ExitCode 0 'Deploy 4 after missing file failed'
        Assert-True ($rDep4.Stdout -match 'DEPLOY_OK') "Expected DEPLOY_OK after deleting deployed archive, got: $($rDep4.Stdout)"
        Assert-True ([System.IO.File]::Exists($dstMainArch)) 'Deleted archive restored by redeploy'
        Assert-True ([System.IO.File]::Exists($otherMarker)) 'Sibling mod marker preserved after deploy'

        # -Uninstall removes Edgerunners2079 payload + markers while leaving OtherMod & CET db/logs intact
        $rUn = Invoke-PsSync -ScriptPath $DeployPs1 -ArgList @('-GameDir', $gd, '-Uninstall', '-GameProcessName', 'MockCyberpunk2077')
        Assert-Equal $rUn.ExitCode 0 "Uninstall failed: $($rUn.Stderr)"
        Assert-True ($rUn.Stdout -match 'UNINSTALL_OK') "Expected UNINSTALL_OK, got: $($rUn.Stdout)"
        Assert-True (-not [System.IO.Directory]::Exists((Join-Path $gd 'r6\scripts\Edgerunners2079'))) 'Mod scripts removed by -Uninstall'
        Assert-True (-not [System.IO.Directory]::Exists((Join-Path $gd 'r6\tweaks\Edgerunners2079'))) 'Mod tweaks removed by -Uninstall'
        Assert-True (-not [System.IO.File]::Exists($dstMainArch)) 'Mod archive removed by -Uninstall'
        Assert-True (-not [System.IO.File]::Exists((Join-Path $dstArch 'Edgerunners2079.xl'))) 'Mod xl removed by -Uninstall'
        Assert-True (-not [System.IO.File]::Exists((Join-Path $dstCet 'init.lua'))) 'Mod CET init.lua removed by -Uninstall'
        Assert-True (-not [System.IO.File]::Exists((Join-Path $gd '.cp_deployed_marker_Edgerunners2079.json'))) 'Per-mod marker removed by -Uninstall'
        Assert-True (-not [System.IO.File]::Exists($legacyMarker)) 'Matching legacy marker removed by -Uninstall'
        Assert-True ([System.IO.File]::Exists($otherMarker)) 'Sibling mod marker preserved by -Uninstall'
        Assert-True ([System.IO.File]::Exists((Join-Path $dstArch 'OtherMod.archive'))) 'OtherMod.archive preserved by -Uninstall'
        Assert-True ([System.IO.File]::Exists((Join-Path $dstOtherScripts 'Keep.reds'))) 'OtherMod script preserved by -Uninstall'
        Assert-True ([System.IO.File]::Exists((Join-Path $dstCet 'db.sqlite3'))) 'CET db.sqlite3 preserved by -Uninstall'
    }

    # -----------------------------------------------------------------------
    # Test 10: init_vanilla_cache.ps1
    # -----------------------------------------------------------------------
    Run-TestCase 'Test 10: init_vanilla_cache.ps1' {
        $gd    = Assert-InSandbox (Join-Path $SandboxRoot 't10_gamedir')
        $cache = Assert-InSandbox (Join-Path $SandboxRoot 't10_cache')
        $exeDir = Assert-InSandbox (Join-Path $gd 'bin\x64')
        $sccDir = Assert-InSandbox (Join-Path $gd 'engine\tools')
        $r6Cache = Assert-InSandbox (Join-Path $gd 'r6\cache')
        foreach ($d in @($exeDir, $sccDir, $r6Cache)) { [System.IO.Directory]::CreateDirectory($d) | Out-Null }

        $exeF = Join-Path $exeDir 'Cyberpunk2077.exe'
        $sccF = Join-Path $sccDir 'scc_lib.dll'
        $plainF = Join-Path $r6Cache 'final.redscripts'
        $bkF    = Join-Path $r6Cache 'final.redscripts.bk'
        $modF   = Join-Path $r6Cache 'final.redscripts.modded'

        [System.IO.File]::WriteAllText($exeF, 'SYNTH_EXE_251')
        [System.IO.File]::WriteAllText($sccF, 'SYNTH_SCC_LIB')
        [System.IO.File]::WriteAllText($plainF, 'SYNTH_VANILLA_BUNDLE')
        [System.IO.File]::WriteAllText($modF, 'MODDED_BUNDLE_NEVER_COPY')

        $hExe = Get-FileSha256Upper $exeF
        $hScc = Get-FileSha256Upper $sccF
        $hVan = Get-FileSha256Upper $plainF

        # 10a. Without .bk, accepts unmodified final.redscripts matching explicit expected hash
        $r1 = Invoke-PsSync -ScriptPath $InitCachePs1 -ArgList @('-GameDir', $gd, '-CacheDir', $cache, '-AllowCustomHashes', '-ExpectedGameExeSha256', $hExe, '-ExpectedSccLibSha256', $hScc, '-ExpectedFinalRedscriptsSha256', $hVan)
        Assert-Equal $r1.ExitCode 0 "init 1 failed: $($r1.Stderr)"
        $v1 = Get-Content -LiteralPath (Join-Path $cache 'version.json') -Raw | ConvertFrom-Json
        Assert-Equal $v1.source_name 'final.redscripts' 'source_name should be final.redscripts'
        Assert-True ([System.IO.File]::Exists((Join-Path $cache 'final.redscripts.bk'))) 'Cached bundle must be named final.redscripts.bk'

        # 10b. With .bk present, prefers .bk and overwrites read-only cache cleanly
        [System.IO.File]::WriteAllText($bkF, 'SYNTH_VANILLA_BUNDLE')
        $r2 = Invoke-PsSync -ScriptPath $InitCachePs1 -ArgList @('-GameDir', $gd, '-CacheDir', $cache, '-AllowCustomHashes', '-ExpectedGameExeSha256', $hExe, '-ExpectedSccLibSha256', $hScc, '-ExpectedFinalRedscriptsSha256', $hVan)
        Assert-Equal $r2.ExitCode 0 "re-init over read-only cache failed: $($r2.Stderr)"
        $v2 = Get-Content -LiteralPath (Join-Path $cache 'version.json') -Raw | ConvertFrom-Json
        Assert-Equal $v2.source_name 'final.redscripts.bk' 'source_name should prefer final.redscripts.bk'

        # 10c. Refuses mismatched final.redscripts
        [System.IO.File]::Delete($bkF)
        [System.IO.File]::WriteAllText($plainF, 'TAMPERED_SOURCE_BUNDLE')
        $rBad = Invoke-PsSync -ScriptPath $InitCachePs1 -ArgList @('-GameDir', $gd, '-CacheDir', $cache, '-AllowCustomHashes', '-ExpectedGameExeSha256', $hExe, '-ExpectedSccLibSha256', $hScc, '-ExpectedFinalRedscriptsSha256', $hVan)
        Assert-True ($rBad.ExitCode -ne 0) 'Mismatched final.redscripts must be refused'

        # 10d. -VerifyOnly passes on valid cache and fails on tampered cache
        $rV1 = Invoke-PsSync -ScriptPath $InitCachePs1 -ArgList @('-CacheDir', $cache, '-VerifyOnly')
        Assert-Equal $rV1.ExitCode 0 'VerifyOnly must pass on valid cache'

        $cachedBundle = Join-Path $cache 'final.redscripts.bk'
        $fi = New-Object System.IO.FileInfo($cachedBundle)
        $fi.IsReadOnly = $false
        [System.IO.File]::WriteAllText($cachedBundle, 'TAMPERED_CACHE')
        $rV2 = Invoke-PsSync -ScriptPath $InitCachePs1 -ArgList @('-CacheDir', $cache, '-VerifyOnly')
        Assert-True ($rV2.ExitCode -ne 0) 'VerifyOnly must fail on tampered cache'
    }

    # -----------------------------------------------------------------------
    # Test 11: NUL stdin anti-hang, -CommandBase64 flag isolation, deploy fail-fast
    # -----------------------------------------------------------------------
    Run-TestCase 'Test 11: NUL stdin anti-hang, -CommandBase64, deploy fail-fast' {
        $wt11 = Assert-InSandbox (Join-Path $SandboxRoot 't11_wt')
        $br11 = Assert-InSandbox (Join-Path $SandboxRoot 't11_broker')
        $gd11 = Assert-InSandbox (Join-Path $SandboxRoot 't11_gamedir')
        foreach ($d in @($wt11, $br11, $gd11)) { [System.IO.Directory]::CreateDirectory($d) | Out-Null }

        # 11a. Interactive Read-Host inside cp_lock.ps1 run must complete < 5s (hStdInput bound to NUL)
        $nulTokens = @('powershell.exe', '-NoProfile', '-Command', "Read-Host 'prompt'; exit 0")
        $nulB64 = [System.Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes((ConvertTo-Json -InputObject $nulTokens -Compress)))
        $swNul = [System.Diagnostics.Stopwatch]::StartNew()
        $rNul = Invoke-PsSync -ScriptPath $CpLockPs1 -ArgList @(
            'run', '-LockProfile', 'offline_verify', '-Worktree', $wt11, '-BrokerRoot', $br11,
            '-AcquireTimeoutSeconds', '10', '-MaxRunSeconds', '10',
            '-CommandBase64', $nulB64
        )
        $swNul.Stop()
        Assert-Equal $rNul.ExitCode 0 "NUL stdin Read-Host failed: $($rNul.Stderr)"
        Assert-True ($swNul.Elapsed.TotalSeconds -lt 5.0) ("Read-Host under cp_lock.ps1 took too long ({0:N2}s >= 5s)" -f $swNul.Elapsed.TotalSeconds)

        # 11b. -CommandBase64 passes duplicate -GameDir / -SavedGamesDir flags with zero ParameterAlreadyBound
        $echoScript = Join-Path $wt11 'echo_args.ps1'
        [System.IO.File]::WriteAllText($echoScript, "param([string]`$GameDir='', [string]`$SavedGamesDir='')`nWrite-Output (`"G=`$GameDir|S=`$SavedGamesDir`")`nexit 0`n")
        $childTokens = @('powershell.exe', '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', $echoScript, '-GameDir', 'C:\Fake Game Dir', '-SavedGamesDir', 'C:\Fake Saves')
        $childJson = ConvertTo-Json -InputObject $childTokens -Compress
        $childB64  = [System.Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($childJson))
        $rB64 = Invoke-PsSync -ScriptPath $CpLockPs1 -ArgList @(
            'run', '-LockProfile', 'offline_verify', '-Worktree', $wt11, '-BrokerRoot', $br11,
            '-GameDir', $gd11, '-SavedGamesDir', $wt11,
            '-AcquireTimeoutSeconds', '10', '-MaxRunSeconds', '15',
            '-CommandBase64', $childB64
        )
        Assert-Equal $rB64.ExitCode 0 "-CommandBase64 failed: $($rB64.Stderr)"
        Assert-True ($rB64.Stdout -match 'G=C:\\Fake Game Dir\|S=C:\\Fake Saves') "Expected exact child args, got: $($rB64.Stdout)"

        # 11c. deploy_to_gamedir.ps1 with omitted -GameDir fails fast (non-zero, no interactive prompt)
        $swDep = [System.Diagnostics.Stopwatch]::StartNew()
        $rNoGd = Invoke-PsSync -ScriptPath $DeployPs1 -ArgList @('-DryRun', '-GameProcessName', 'MockCyberpunk2077')
        $swDep.Stop()
        Assert-True ($rNoGd.ExitCode -ne 0) 'deploy_to_gamedir.ps1 must fail fast when -GameDir is omitted'
        Assert-True ($swDep.Elapsed.TotalSeconds -lt 5.0) ("deploy_to_gamedir.ps1 stalled on missing -GameDir ({0:N2}s)" -f $swDep.Elapsed.TotalSeconds)

        # 11d. deploy_to_gamedir.ps1 with omitted -SourceDir defaults cleanly to repo root
        $rDefSrc = Invoke-PsSync -ScriptPath $DeployPs1 -ArgList @('-GameDir', $gd11, '-DryRun', '-GameProcessName', 'MockCyberpunk2077')
        Assert-Equal $rDefSrc.ExitCode 0 "deploy_to_gamedir.ps1 omitted -SourceDir failed: $($rDefSrc.Stderr)"
        Assert-True ($rDefSrc.Stdout -match 'DEPLOY_DRYRUN') "Expected DEPLOY_DRYRUN with default SourceDir, got: $($rDefSrc.Stdout)"
    }

    # -----------------------------------------------------------------------
    # Test 12: reconcile locking, nested run skip-reconcile, IOCP drain, deploy stale-file detection
    # -----------------------------------------------------------------------
    Run-TestCase 'Test 12: reconcile lock, nested skip-reconcile, IOCP drain, deploy stale check' {
        $wt12 = Assert-InSandbox (Join-Path $SandboxRoot 't12_wt')
        $br12 = Assert-InSandbox (Join-Path $SandboxRoot 't12_broker')
        $src12 = Assert-InSandbox (Join-Path $SandboxRoot 't12_src')
        $gd12 = Assert-InSandbox (Join-Path $SandboxRoot 't12_gd')
        foreach ($d in @($wt12, $br12, $src12, $gd12, (Join-Path $src12 'r6\scripts\Edgerunners2079'))) {
            [System.IO.Directory]::CreateDirectory($d) | Out-Null
        }

        # 12a. reconcile must fail closed (exit 22) when target lock is held
        $holder = Start-TrackedPs -ArgList @(
            '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', $CpLockPs1,
            'hold', '-LockProfile', 'offline_verify', '-Worktree', $wt12, '-BrokerRoot', $br12, '-PollMs', '50'
        ) -RedirectStdout
        try {
            $leaseLine = $holder.StandardOutput.ReadLine()
            Assert-Equal $leaseLine 'LEASE_ACQUIRED' 'Holder did not acquire lease for Test 12a'
            $rRecBlocked = Invoke-PsSync -ScriptPath $CpLockPs1 -ArgList @(
                'reconcile', '-LockProfile', 'offline_verify', '-Worktree', $wt12, '-BrokerRoot', $br12,
                '-AcquireTimeoutSeconds', '1', '-PollMs', '50'
            )
            Assert-Equal $rRecBlocked.ExitCode 22 "reconcile should exit 22 while lock is held, got $($rRecBlocked.ExitCode)"
        } finally {
            if ($null -ne $holder -and -not $holder.HasExited) {
                try { $holder.Kill() } catch {}
                try { [void]$holder.WaitForExit(3000) } catch {}
            }
        }

        # 12b. nested run inside active parent lease skips Invoke-PreAcquireReconcile
        $nestedCmd = @('powershell.exe', '-NoProfile', '-NonInteractive', '-Command', 'Write-Output NESTED_OK; exit 0')
        $nestedB64 = [System.Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes((ConvertTo-Json -InputObject $nestedCmd -Compress)))
        $outerCmd = @(
            'powershell.exe', '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', $CpLockPs1,
            'run', '-LockProfile', 'offline_verify', '-Worktree', $wt12, '-BrokerRoot', $br12,
            '-CommandBase64', $nestedB64
        )
        $outerB64 = [System.Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes((ConvertTo-Json -InputObject $outerCmd -Compress)))
        $rNest = Invoke-PsSync -ScriptPath $CpLockPs1 -ArgList @(
            'run', '-LockProfile', 'offline_verify', '-Worktree', $wt12, '-BrokerRoot', $br12,
            '-AcquireTimeoutSeconds', '10', '-MaxRunSeconds', '15',
            '-CommandBase64', $outerB64
        )
        Assert-Equal $rNest.ExitCode 0 "Nested run failed: $($rNest.Stderr)"
        Assert-True ($rNest.Stdout -match 'NESTED_OK') "Expected NESTED_OK from nested run, got: $($rNest.Stdout)"

        # 12c. IOCP grandchild drain: child spawns short-lived grandchild and exits immediately -> cp_lock exits cleanly
        $gcTokens = @('powershell.exe', '-NoProfile', '-NonInteractive', '-Command', "Start-Process -FilePath cmd.exe -ArgumentList '/c ping -n 2 127.0.0.1 >nul' -WindowStyle Hidden; Write-Output PARENT_DONE; exit 0")
        $gcB64 = [System.Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes((ConvertTo-Json -InputObject $gcTokens -Compress)))
        $rGc = Invoke-PsSync -ScriptPath $CpLockPs1 -ArgList @(
            'run', '-LockProfile', 'offline_verify', '-Worktree', $wt12, '-BrokerRoot', $br12,
            '-AcquireTimeoutSeconds', '10', '-MaxRunSeconds', '15',
            '-CommandBase64', $gcB64
        )
        Assert-Equal $rGc.ExitCode 0 "IOCP grandchild drain test failed: $($rGc.Stderr)"
        Assert-True ($rGc.Stdout -match 'PARENT_DONE') 'Expected PARENT_DONE from IOCP test'

        # 12d. deploy_to_gamedir.ps1 detects stale extra script file and redeploys instead of DEPLOY_SKIPPED
        [System.IO.File]::WriteAllText((Join-Path $src12 'r6\scripts\Edgerunners2079\Core.reds'), '// core')
        $rD1 = Invoke-PsSync -ScriptPath $DeployPs1 -ArgList @('-SourceDir', $src12, '-GameDir', $gd12, '-GameProcessName', 'MockCyberpunk2077')
        Assert-Equal $rD1.ExitCode 0 "t12 deploy 1 failed: $($rD1.Stderr)"
        $staleFile = Join-Path $gd12 'r6\scripts\Edgerunners2079\StaleExtra.reds'
        [System.IO.File]::WriteAllText($staleFile, '// stale')
        $rD2 = Invoke-PsSync -ScriptPath $DeployPs1 -ArgList @('-SourceDir', $src12, '-GameDir', $gd12, '-GameProcessName', 'MockCyberpunk2077')
        Assert-Equal $rD2.ExitCode 0 "t12 deploy 2 failed: $($rD2.Stderr)"
        Assert-True ($rD2.Stdout -match 'DEPLOY_OK') "Expected DEPLOY_OK when stale file present, got: $($rD2.Stdout)"
        Assert-True (-not [System.IO.File]::Exists($staleFile)) 'Stale extra script must be removed by robocopy /MIR'
    }
} finally {
    foreach ($p in @($TrackedProcs)) {
        try {
            if ($null -ne $p -and -not $p.HasExited) {
                $p.Kill()
                [void]$p.WaitForExit(2000)
            }
        } catch {}
    }
    if ([System.IO.Directory]::Exists($SandboxRoot)) {
        try { Remove-Item -LiteralPath $SandboxRoot -Recurse -Force } catch {}
    }
}

Write-Output ("SUMMARY: passed={0} failed={1} elapsed={2:N2}s" -f $PassCount, $FailCount, $SuiteSw.Elapsed.TotalSeconds)
if ($FailCount -gt 0) {
    exit 1
}
exit 0
