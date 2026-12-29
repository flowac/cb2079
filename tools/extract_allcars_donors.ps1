param(
    [string]$GameDir = "C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077",
    [string]$WkitCli = "",
    [string]$CacheRoot = "",
    [switch]$ForceReextract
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

$BaseAppArchive      = Join-Path $GameDir "archive\pc\content\basegame_4_appearance.archive"
$BaseGamedataArchive = Join-Path $GameDir "archive\pc\content\basegame_4_gamedata.archive"
$Ep1DataArchive      = Join-Path $GameDir "archive\pc\ep1\ep1_2_gamedata.archive"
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

if ([string]::IsNullOrWhiteSpace($CacheRoot)) {
    $CacheRoot = Join-Path $env:TEMP "cb2079_fitment_donors"
}

$UnbundleDir = Join-Path $CacheRoot "unbundle"
$JsonEntDir  = Join-Path $CacheRoot "json_ent"
$JsonRigDir  = Join-Path $CacheRoot "json_rig"
$JsonAppDir  = Join-Path $CacheRoot "json_app"
$JsonTireDir = Join-Path $CacheRoot "json_tire"
$GlbDir      = Join-Path $CacheRoot "glb"
$StampPath   = Join-Path $CacheRoot "archive_stamp.json"
$ManifestPath = Join-Path $CacheRoot "donors_manifest.json"

New-Item -ItemType Directory -Path $CacheRoot, $UnbundleDir, $JsonEntDir, $JsonRigDir, $JsonAppDir, $JsonTireDir, $GlbDir -Force | Out-Null

# Exact 4x4 affine SE(3) + quaternion helper compiled once in C#
$se3Code = @'
using System;

public static class Cb2079Se3Math {
    public static double[] FromTRS(
        double tx, double ty, double tz,
        double qi, double qj, double qk, double qr,
        double sx, double sy, double sz
    ) {
        double n = Math.Sqrt(qi * qi + qj * qj + qk * qk + qr * qr);
        if (n < 1e-12) { qi = 0; qj = 0; qk = 0; qr = 1; }
        else { qi /= n; qj /= n; qk /= n; qr /= n; }

        double xx = qi * qi, yy = qj * qj, zz = qk * qk;
        double xy = qi * qj, xz = qi * qk, yz = qj * qk;
        double wx = qr * qi, wy = qr * qj, wz = qr * qk;

        double r00 = 1.0 - 2.0 * (yy + zz);
        double r01 = 2.0 * (xy - wz);
        double r02 = 2.0 * (xz + wy);

        double r10 = 2.0 * (xy + wz);
        double r11 = 1.0 - 2.0 * (xx + zz);
        double r12 = 2.0 * (yz - wx);

        double r20 = 2.0 * (xz - wy);
        double r21 = 2.0 * (yz + wx);
        double r22 = 1.0 - 2.0 * (xx + yy);

        return new double[16] {
            r00 * sx, r01 * sy, r02 * sz, tx,
            r10 * sx, r11 * sy, r12 * sz, ty,
            r20 * sx, r21 * sy, r22 * sz, tz,
            0.0,      0.0,      0.0,      1.0
        };
    }

    public static double[] Identity() {
        return new double[16] {
            1, 0, 0, 0,
            0, 1, 0, 0,
            0, 0, 1, 0,
            0, 0, 0, 1
        };
    }

    public static double[] Mul(double[] a, double[] b) {
        double[] c = new double[16];
        for (int r = 0; r < 4; r++) {
            for (int col = 0; col < 4; col++) {
                c[r * 4 + col] =
                    a[r * 4 + 0] * b[0 * 4 + col] +
                    a[r * 4 + 1] * b[1 * 4 + col] +
                    a[r * 4 + 2] * b[2 * 4 + col] +
                    a[r * 4 + 3] * b[3 * 4 + col];
            }
        }
        return c;
    }

    public static double[] InvAffine(double[] m) {
        double a00 = m[0], a01 = m[1], a02 = m[2], tx = m[3];
        double a10 = m[4], a11 = m[5], a12 = m[6], ty = m[7];
        double a20 = m[8], a21 = m[9], a22 = m[10], tz = m[11];

        double c00 = a11 * a22 - a12 * a21;
        double c01 = -(a10 * a22 - a12 * a20);
        double c02 = a10 * a21 - a11 * a20;

        double c10 = -(a01 * a22 - a02 * a21);
        double c11 = a00 * a22 - a02 * a20;
        double c12 = -(a00 * a21 - a01 * a20);

        double c20 = a01 * a12 - a02 * a11;
        double c21 = -(a00 * a12 - a02 * a10);
        double c22 = a00 * a11 - a01 * a10;

        double det = a00 * c00 + a01 * c01 + a02 * c02;
        if (Math.Abs(det) < 1e-12) {
            return Identity();
        }
        double invDet = 1.0 / det;
        double i00 = c00 * invDet, i01 = c10 * invDet, i02 = c20 * invDet;
        double i10 = c01 * invDet, i11 = c11 * invDet, i12 = c21 * invDet;
        double i20 = c02 * invDet, i21 = c12 * invDet, i22 = c22 * invDet;

        double itx = -(i00 * tx + i01 * ty + i02 * tz);
        double ity = -(i10 * tx + i11 * ty + i12 * tz);
        double itz = -(i20 * tx + i21 * ty + i22 * tz);

        return new double[16] {
            i00, i01, i02, itx,
            i10, i11, i12, ity,
            i20, i21, i22, itz,
            0.0, 0.0, 0.0, 1.0
        };
    }

    public static double[] MatToQuatIJKR(double[] m) {
        // Normalize upper-left 3x3 columns to remove scale before extracting quaternion
        double c0 = Math.Sqrt(m[0] * m[0] + m[4] * m[4] + m[8] * m[8]);
        double c1 = Math.Sqrt(m[1] * m[1] + m[5] * m[5] + m[9] * m[9]);
        double c2 = Math.Sqrt(m[2] * m[2] + m[6] * m[6] + m[10] * m[10]);
        if (c0 < 1e-12) c0 = 1.0;
        if (c1 < 1e-12) c1 = 1.0;
        if (c2 < 1e-12) c2 = 1.0;

        double r00 = m[0] / c0, r01 = m[1] / c1, r02 = m[2] / c2;
        double r10 = m[4] / c0, r11 = m[5] / c1, r12 = m[6] / c2;
        double r20 = m[8] / c0, r21 = m[9] / c1, r22 = m[10] / c2;

        double tr = r00 + r11 + r22;
        double qw, qx, qy, qz;
        if (tr > 0.0) {
            double s = Math.Sqrt(tr + 1.0) * 2.0;
            qw = 0.25 * s;
            qx = (r21 - r12) / s;
            qy = (r02 - r20) / s;
            qz = (r10 - r01) / s;
        } else if (r00 > r11 && r00 > r22) {
            double s = Math.Sqrt(1.0 + r00 - r11 - r22) * 2.0;
            qw = (r21 - r12) / s;
            qx = 0.25 * s;
            qy = (r01 + r10) / s;
            qz = (r02 + r20) / s;
        } else if (r11 > r22) {
            double s = Math.Sqrt(1.0 + r11 - r00 - r22) * 2.0;
            qw = (r02 - r20) / s;
            qx = (r01 + r10) / s;
            qy = 0.25 * s;
            qz = (r12 + r21) / s;
        } else {
            double s = Math.Sqrt(1.0 + r22 - r00 - r11) * 2.0;
            qw = (r10 - r01) / s;
            qx = (r02 + r20) / s;
            qy = (r12 + r21) / s;
            qz = 0.25 * s;
        }
        double n = Math.Sqrt(qx * qx + qy * qy + qz * qz + qw * qw);
        if (n < 1e-12) return new double[4] { 0, 0, 0, 1 };
        return new double[4] { qx / n, qy / n, qz / n, qw / n };
    }
}
'@
if (-not ("Cb2079Se3Math" -as [type])) {
    Add-Type -TypeDefinition $se3Code -Language CSharp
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

function Get-ShortHash {
    param([string]$Text)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($Text.ToLowerInvariant())
        $h = ([System.BitConverter]::ToString($sha.ComputeHash($bytes))).Replace("-", "").ToLowerInvariant()
        return $h.Substring(0, 12)
    } finally {
        $sha.Dispose()
    }
}

function Unbundle-ByExactNames {
    param(
        [string[]]$ArchivePaths,
        [string]$OutDir,
        [string[]]$DepotPaths,
        [int]$ChunkSize = 30
    )
    if ($null -eq $DepotPaths -or $DepotPaths.Count -eq 0) { return }
    foreach ($arch in $ArchivePaths) {
        $missingNames = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
        foreach ($dp in $DepotPaths) {
            if ([string]::IsNullOrWhiteSpace($dp)) { continue }
            $full = Join-Path $OutDir $dp
            if ($ForceReextract -or -not (Test-Path -LiteralPath $full)) {
                [void]$missingNames.Add([System.IO.Path]::GetFileName($dp))
            }
        }
        $nameList = @($missingNames | Sort-Object)
        if ($nameList.Count -eq 0) { break }
        for ($i = 0; $i -lt $nameList.Count; $i += $ChunkSize) {
            $end = [Math]::Min($i + $ChunkSize - 1, $nameList.Count - 1)
            $slice = @()
            for ($j = $i; $j -le $end; $j++) {
                $slice += [regex]::Escape($nameList[$j])
            }
            $rx = '(' + ($slice -join '|') + ')$'
            [void](Invoke-Wkit @("unbundle", $arch, "-o", $OutDir, "-r", $rx))
        }
    }
}

function Get-FullRigSe3 {
    param([string]$RigJsonPath)
    $res = @{
        WorldMats = @{}
        BaseRelMats = @{}
        Parents = @{}
        BaseWorld = @(0.0, 0.0, 0.0)
        BaseParentChain = @()
    }
    if (-not (Test-Path -LiteralPath $RigJsonPath)) { return $res }
    try {
        $j = Get-Content -LiteralPath $RigJsonPath -Raw -Encoding UTF8 | ConvertFrom-Json
        $rc = $j.Data.RootChunk
        $names = @($rc.boneNames)
        $parents = @($rc.boneParentIndexes)
        $xforms = @($rc.boneTransforms)
        $wm = @{}
        for ($i = 0; $i -lt $names.Count; $i++) {
            $t = $xforms[$i].Translation
            $r = $xforms[$i].Rotation
            $s = $xforms[$i].Scale
            $sx = 1.0; $sy = 1.0; $sz = 1.0
            if ($null -ne $s) {
                if ($null -ne $s.PSObject.Properties["X"] -and [double]$s.X -ne 0.0) { $sx = [double]$s.X }
                if ($null -ne $s.PSObject.Properties["Y"] -and [double]$s.Y -ne 0.0) { $sy = [double]$s.Y }
                if ($null -ne $s.PSObject.Properties["Z"] -and [double]$s.Z -ne 0.0) { $sz = [double]$s.Z }
            }
            $locM = [Cb2079Se3Math]::FromTRS(
                [double]$t.X, [double]$t.Y, [double]$t.Z,
                [double]$r.i, [double]$r.j, [double]$r.k, [double]$r.r,
                $sx, $sy, $sz
            )
            $p = [int]$parents[$i]
            if ($p -ge 0 -and $wm.ContainsKey($p)) {
                $wm[$i] = [Cb2079Se3Math]::Mul($wm[$p], $locM)
            } else {
                $wm[$i] = $locM
            }
        }
        $baseIdx = -1
        for ($i = 0; $i -lt $names.Count; $i++) {
            if ([string]$names[$i].'$value' -eq "Base") { $baseIdx = $i; break }
        }
        $baseM = if ($baseIdx -ge 0) { $wm[$baseIdx] } else { [Cb2079Se3Math]::Identity() }
        $baseInv = [Cb2079Se3Math]::InvAffine($baseM)
        $res.BaseWorld = @([Math]::Round($baseM[3], 6), [Math]::Round($baseM[7], 6), [Math]::Round($baseM[11], 6))

        if ($baseIdx -ge 0) {
            $chain = New-Object System.Collections.ArrayList
            $cur = $baseIdx
            $guard = 0
            while ($cur -ge 0 -and $guard -lt 32) {
                [void]$chain.Add([string]$names[$cur].'$value')
                $cur = [int]$parents[$cur]
                $guard++
            }
            $res.BaseParentChain = @($chain)
        }

        for ($i = 0; $i -lt $names.Count; $i++) {
            $bn = [string]$names[$i].'$value'
            $res.WorldMats[$bn] = $wm[$i]
            $res.BaseRelMats[$bn] = [Cb2079Se3Math]::Mul($baseInv, $wm[$i])
            $pi = [int]$parents[$i]
            $res.Parents[$bn] = if ($pi -ge 0 -and $pi -lt $names.Count) { [string]$names[$pi].'$value' } else { "" }
        }
    } catch {
        Write-Warning "Failed to parse rig JSON '$RigJsonPath': $_"
    }
    return $res
}

function Round-Mat {
    param([double[]]$M)
    $out = New-Object double[] 16
    for ($i = 0; $i -lt 16; $i++) { $out[$i] = [Math]::Round($M[$i], 6) }
    return $out
}

function Build-ChunkParentMap {
    param([object[]]$Chunks)
    $map = @{}
    foreach ($c in $Chunks) {
        if ($null -eq $c) { continue }
        $cn = if ($null -ne $c.PSObject.Properties["name"] -and $null -ne $c.name) { [string]$c.name.'$value' } else { "" }
        if ([string]::IsNullOrWhiteSpace($cn)) { continue }
        $bn = ""
        $sn = ""
        if ($null -ne $c.PSObject.Properties["parentTransform"] -and $null -ne $c.parentTransform -and $null -ne $c.parentTransform.PSObject.Properties["Data"] -and $null -ne $c.parentTransform.Data) {
            if ($null -ne $c.parentTransform.Data.PSObject.Properties["bindName"] -and $null -ne $c.parentTransform.Data.bindName) {
                $bn = [string]$c.parentTransform.Data.bindName.'$value'
            }
            if ($null -ne $c.parentTransform.Data.PSObject.Properties["slotName"] -and $null -ne $c.parentTransform.Data.slotName) {
                $sn = [string]$c.parentTransform.Data.slotName.'$value'
            }
        }
        $px = 0.0; $py = 0.0; $pz = 0.0
        $qi = 0.0; $qj = 0.0; $qk = 0.0; $qr = 1.0
        if ($null -ne $c.PSObject.Properties["localTransform"] -and $null -ne $c.localTransform) {
            $px = [double]$c.localTransform.Position.x.Bits / 131072.0
            $py = [double]$c.localTransform.Position.y.Bits / 131072.0
            $pz = [double]$c.localTransform.Position.z.Bits / 131072.0
            $qi = [double]$c.localTransform.Orientation.i
            $qj = [double]$c.localTransform.Orientation.j
            $qk = [double]$c.localTransform.Orientation.k
            $qr = [double]$c.localTransform.Orientation.r
        }
        $rm = [Cb2079Se3Math]::FromTRS($px, $py, $pz, $qi, $qj, $qk, $qr, 1.0, 1.0, 1.0)
        $map[$cn] = @{
            BindName = $bn
            SlotName = $sn
            RigidMat = $rm
        }
    }
    return $map
}

function Resolve-ChunkParentChain {
    param(
        [string]$CompName,
        [hashtable]$CompMap,
        [double[]]$LeafRigidMat,
        [string]$InitBindName,
        [string]$InitSlotName
    )
    $visited = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    [void]$visited.Add($CompName)
    $effBind = $InitBindName
    $effSlot = $InitSlotName
    $accRigid = $LeafRigidMat
    $hops = 0
    while ($hops -lt 12) {
        $slLow = $effSlot.ToLowerInvariant()
        $bnLow = $effBind.ToLowerInvariant()
        if ($bnLow -eq "vehicle_slots" -or $bnLow -eq "deformation_rig") { break }
        if ($slLow -ne "" -and $slLow -ne "none") { break }
        if ($bnLow -eq "" -or $bnLow -eq "none") { break }
        if (-not $CompMap.ContainsKey($effBind)) { break }
        if ($visited.Contains($effBind)) { break }
        [void]$visited.Add($effBind)
        $pInfo = $CompMap[$effBind]
        $accRigid = [Cb2079Se3Math]::Mul($pInfo.RigidMat, $accRigid)
        $effBind = $pInfo.BindName
        $effSlot = $pInfo.SlotName
        $hops++
    }
    $qAcc = [Cb2079Se3Math]::MatToQuatIJKR($accRigid)
    return @{
        EffectiveSlot = $effSlot
        EffectiveBind = $effBind
        RigidMat      = $accRigid
        Pos           = @($accRigid[3], $accRigid[7], $accRigid[11])
        Ori           = @($qAcc[0], $qAcc[1], $qAcc[2], $qAcc[3])
        Hops          = $hops
    }
}

function Classify-MeshComponent {
    param(
        [string]$CompName,
        [string]$MeshDepot,
        [string]$SlotName,
        [double[]]$PosMeters,
        [string]$BindName = ""
    )
    $cn = $CompName.ToLowerInvariant()
    $md = $MeshDepot.ToLowerInvariant()
    $sl = $SlotName.ToLowerInvariant()
    $bn = $BindName.ToLowerInvariant()
    $file = [System.IO.Path]::GetFileNameWithoutExtension($md)

    $isSpare = ($cn -match '(spare|rack|cargo_wheel|trunk_wheel|roof_wheel|holder|carrier|backpack|decor)') -or ($file -match '(spare|rack|carrier)')
    $isWheelSlot = ($sl -match '^wheel_(front|back)_(left|right)(_[a-z])?$')
    $isAxleSlot  = ($sl -match '^(swingarm|axle|suspension|hub|brake)_')
    $isWheelLikeName = ($cn -match '(^|_)(wheel|rim|hubcap|tire|tyre|sidewall|tread)(_|$|\d)') -or ($file -match '__(ext\d+_)?(wheel|rim|hubcap|tire|tyre|sidewall)')
    $isTireLike = ($cn -match '(tire|tyre|sidewall|_shadow|rubber|tread)') -or ($file -match '(tire|tyre|sidewall|_shadow|rubber|tread)')
    $isWheelBound = ($bn -match '^(wheel|tire)_')

    if (-not $isSpare) {
        if ($isWheelSlot -or $isWheelBound) {
            if ($isTireLike) { return "tire" }
            return "wheel"
        }
        if ($isAxleSlot -and $isWheelLikeName) {
            if ($isTireLike) { return "tire" }
            return "wheel"
        }
        if (($sl -eq "" -or $sl -eq "none" -or $sl -eq "base") -and $isWheelLikeName) {
            # Spatial check: ignore spare tires mounted high on roof/hood/trunk (Z > 0.45m above Base)
            if ([Math]::Abs($PosMeters[2]) -lt 0.55) {
                if ($isTireLike) { return "tire" }
                return "wheel"
            }
        }
    }

    # Exclude non-exterior, shadows, interiors, lights, decals, debris, proxies, wipers, cabin clutter
    if ($cn -match '(_shadow$|shadow_|^shadow|proxy|interior|int01|^int_|cockpit|seat|dash|steering|mirror_int|ui_|decal|sticker|logo|badge|emblem|license|plate|fx_|vfx|collider|collision|decoset|trash|bottle|ammo|fusebox|fuse_box|pipe_l|cloth|wreck|burnt|destroyed|damage_proxy|headlight_cone|light_cone|wiper|bobble_head|junk_fuelcell|braindance|monitor_arm|neo_milit|military_case|attachment_antenna|^w_club|^i1_00|^t0_00)') {
        return "ignore"
    }
    if ($file -match '(_shadow$|proxy|int01|interior|cockpit|seat|steering|dashboard|decal|sticker|logo|badge|plate|fx_|vfx|collider|wreck|burnt|destroyed|wiper|bobble_head|baseball_bat|weyland_bag|fuelcell|braindance|monitor_arm|medical_device|military_case)') {
        return "ignore"
    }

    if ($cn -match '(brake_caliper|caliper|brake_disc|brake_rotor|(^|_)disc(_|\d|$)|(^|_)rotor(_|\d|$))' -or $file -match '(brake_caliper|caliper|brake_disc|brake_rotor)') {
        return "caliper"
    }

    if ($cn -match '(glass|window|windshield|windscreen)' -or $file -match '(glass|window|windshield|windscreen)') {
        return "glass"
    }
    if (($cn -match '(spoiler|rear_wing|ducktail|^wing(_|[0-9]|$))' -or $file -match '(spoiler|rear_wing|ducktail|_wing_)') -and $cn -notmatch '(body|bumper|trunk|hood|door|swingarm|mirror)') {
        return "stock_spoiler"
    }
    if ($cn -match '(light|lamp|beacon|siren|flasher|blink|indicator)' -and $cn -notmatch '(body|bumper|hood|trunk|door|fender|roof|cab)') {
        return "ignore"
    }

    return "solid"
}

Write-Host "=== [EXTRACT 1/5] Discovering all 4-6 wheel car/truck .ent files across base + ep1 ==="
$listOut = Invoke-Wkit @("archive", "-l", $BaseAppArchive, $Ep1DataArchive)
$allLines = $listOut -split "`r?`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" }

$type66_02Exists = $false
foreach ($ln in $allLines) {
    if ($ln -match 'v_sport2_quadra_type66_02__basic_01\.ent$') {
        $type66_02Exists = $true
        break
    }
}
Write-Host ("  Quadra Type-66 _02 check: type66_02_exists={0}" -f $type66_02Exists)

$excludeRx = '(motorcycle|sportbike|kusanagi|yaiba_kusanagi|arch_nazare|brennan_apollo|scorpion|jackie_bike|_av_|aerodyne|valkyrie|manticore|valgus|surveyor|excalibur|basilisk|ncart|train|metro|monorail|shuttle|camera_drone|escape_pod|orbital_air|rocket|wreck|burnt|burned|crashed|destroyed|damaged|debris|corpse|dummy|holo|boat|barge|yacht|tank|av_)'
$entSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
foreach ($ln in $allLines) {
    if ($ln -match '^(base|ep1)\\vehicles\\(sport|standard|utility|special)\\[^\\]+\.ent$') {
        if ($ln -notmatch $excludeRx) {
            [void]$entSet.Add($ln)
        }
    } elseif ($ln -ieq 'ep1\quest\main_quests\q304\entities\q304_charon.ent') {
        [void]$entSet.Add($ln)
    }
}
[void]$entSet.Add('base\quest\character_vehicles\panam_vehicle.ent')
[void]$entSet.Add('base\quest\character_vehicles\judy_van.ent')
$discoveredEnts = @($entSet) | Sort-Object
Write-Host "  Discovered $($discoveredEnts.Count) candidate car/truck .ent paths."

# Check archive stamp to reuse unbundled/serialized .ent and .rig cache when unchanged
$curStamp = @{
    baseAppLen = (Get-Item -LiteralPath $BaseAppArchive).Length
    baseGdLen  = (Get-Item -LiteralPath $BaseGamedataArchive).Length
    ep1Len     = (Get-Item -LiteralPath $Ep1DataArchive).Length
}
$needCoreExtract = [bool]$ForceReextract
if (-not $needCoreExtract) {
    if (-not (Test-Path -LiteralPath $StampPath)) {
        $needCoreExtract = $true
    } else {
        try {
            $oldStamp = Get-Content -LiteralPath $StampPath -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($oldStamp.baseAppLen -ne $curStamp.baseAppLen -or $oldStamp.baseGdLen -ne $curStamp.baseGdLen -or $oldStamp.ep1Len -ne $curStamp.ep1Len) {
                $needCoreExtract = $true
            }
        } catch {
            $needCoreExtract = $true
        }
    }
}
if (-not $needCoreExtract) {
    $existingEntJsons = @(Get-ChildItem -LiteralPath $JsonEntDir -Filter "*.ent.json" -File -ErrorAction SilentlyContinue)
    $existingRigJsons = @(Get-ChildItem -LiteralPath $JsonRigDir -Filter "*.rig.json" -File -ErrorAction SilentlyContinue)
    if ($existingEntJsons.Count -lt 90 -or $existingRigJsons.Count -lt 50) {
        $needCoreExtract = $true
    }
}

Write-Host "=== [EXTRACT 2/5] Unbundling & serializing candidate .ent + .rig files ==="
if ($needCoreExtract) {
    $rxTopEnt = '^(base|ep1)\\vehicles\\(sport|standard|utility|special)\\[^\\]+\.ent$'
    [void](Invoke-Wkit @("unbundle", $BaseAppArchive, "-o", $UnbundleDir, "-r", $rxTopEnt))
    [void](Invoke-Wkit @("unbundle", $BaseGamedataArchive, "-o", $UnbundleDir, "-r", '^base\\quest\\character_vehicles\\(panam_vehicle|judy_van)\.ent$'))
    [void](Invoke-Wkit @("unbundle", $Ep1DataArchive, "-o", $UnbundleDir, "-r", '^(ep1\\vehicles\\(sport|standard|utility|special)\\[^\\]+\.ent|ep1\\quest\\main_quests\\q304\\entities\\q304_charon\.ent)$'))
    [void](Invoke-Wkit @("unbundle", $BaseAppArchive, "-o", $UnbundleDir, "-r", '^base\\vehicles\\(sport|standard|utility|special|base_rig)\\.*\.rig$'))
    [void](Invoke-Wkit @("unbundle", $Ep1DataArchive, "-o", $UnbundleDir, "-r", '^ep1\\vehicles\\(sport|standard|utility|special|base_rig)\\.*\.rig$'))

    $tmpFlat = Join-Path $CacheRoot ("_flat_ent_" + $PID)
    if (Test-Path -LiteralPath $tmpFlat) { Remove-Item -LiteralPath $tmpFlat -Recurse -Force }
    New-Item -ItemType Directory -Path $tmpFlat -Force | Out-Null
    foreach ($rel in $discoveredEnts) {
        $full = Join-Path $UnbundleDir $rel
        if (Test-Path -LiteralPath $full) {
            $h = Get-ShortHash $rel
            $flatName = $h + "_" + [System.IO.Path]::GetFileName($full)
            Copy-Item -LiteralPath $full -Destination (Join-Path $tmpFlat $flatName) -Force
        }
    }
    [void](Invoke-Wkit @("convert", "serialize", $tmpFlat, "-o", $JsonEntDir))
    Remove-Item -LiteralPath $tmpFlat -Recurse -Force -ErrorAction SilentlyContinue

    $rigFiles = @(Get-ChildItem -Path $UnbundleDir -Filter "*.rig" -Recurse -File)
    $tmpRigFlat = Join-Path $CacheRoot ("_flat_rig_" + $PID)
    if (Test-Path -LiteralPath $tmpRigFlat) { Remove-Item -LiteralPath $tmpRigFlat -Recurse -Force }
    New-Item -ItemType Directory -Path $tmpRigFlat -Force | Out-Null
    foreach ($rf in $rigFiles) {
        $relRig = $rf.FullName.Substring($UnbundleDir.Length + 1).ToLowerInvariant()
        $h = Get-ShortHash $relRig
        $flatRig = $h + "_" + $rf.Name
        Copy-Item -LiteralPath $rf.FullName -Destination (Join-Path $tmpRigFlat $flatRig) -Force
    }
    if ($rigFiles.Count -gt 0) {
        [void](Invoke-Wkit @("convert", "serialize", $tmpRigFlat, "-o", $JsonRigDir))
    }
    Remove-Item -LiteralPath $tmpRigFlat -Recurse -Force -ErrorAction SilentlyContinue

    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($StampPath, ($curStamp | ConvertTo-Json -Compress), $utf8NoBom)
} else {
    Write-Host "  Reusing cached .ent.json and .rig.json files in $CacheRoot"
}

# Build rig lookup table from disk
$rigLookup = @{}
foreach ($rf in @(Get-ChildItem -Path $UnbundleDir -Filter "*.rig" -Recurse -File)) {
    $relRig = $rf.FullName.Substring($UnbundleDir.Length + 1).ToLowerInvariant()
    $h = Get-ShortHash $relRig
    $jPath = Join-Path $JsonRigDir ($h + "_" + $rf.Name + ".json")
    if (Test-Path -LiteralPath $jPath) {
        $rigLookup[$relRig] = $jPath
    }
}

# Group discovered .ent paths by stem
$byStem = [ordered]@{}
foreach ($rel in $discoveredEnts) {
    $full = Join-Path $UnbundleDir $rel
    if (-not (Test-Path -LiteralPath $full)) { continue }
    $stem = [System.IO.Path]::GetFileNameWithoutExtension($full).ToLowerInvariant()
    $h = Get-ShortHash $rel
    $entJson = Join-Path $JsonEntDir ($h + "_" + [System.IO.Path]::GetFileName($full) + ".json")
    if (-not (Test-Path -LiteralPath $entJson)) { continue }
    if (-not $byStem.Contains($stem)) {
        $byStem[$stem] = [PSCustomObject]@{
            Stem = $stem
            PrimaryRel = $rel
            PrimaryJson = $entJson
            Targets = (New-Object System.Collections.ArrayList)
        }
    }
    [void]$byStem[$stem].Targets.Add($rel)
}

Write-Host "=== [EXTRACT 3/5] Filtering verified 4-6w chassis, scanning includes + .app + .rig references ==="
$neededAppSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
$neededIncEntSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
$neededRigSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
$validStems = New-Object System.Collections.ArrayList
$entParsedCache = @{}

foreach ($stem in $byStem.Keys) {
    $grp = $byStem[$stem]
    $entObj = Get-Content -LiteralPath $grp.PrimaryJson -Raw -Encoding UTF8 | ConvertFrom-Json
    $rc = $entObj.Data.RootChunk

    $slotNames = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($chk in @($rc.compiledData.Data.Chunks)) {
        $ct = [string]$chk.'$type'
        if ($ct -eq "entSlotComponent" -and [string]$chk.name.'$value' -eq "vehicle_slots") {
            foreach ($sl in @($chk.slots)) { [void]$slotNames.Add([string]$sl.slotName.'$value') }
        }
        if ($ct -eq "entAnimatedComponent" -and $null -ne $chk.PSObject.Properties["rig"] -and $null -ne $chk.rig) {
            $rDep = [string]$chk.rig.DepotPath.'$value'
            if ($rDep -match '\.rig$') { [void]$neededRigSet.Add($rDep.ToLowerInvariant()) }
        }
    }
    if (-not ($slotNames.Contains("wheel_front_left") -and $slotNames.Contains("wheel_front_right") -and $slotNames.Contains("wheel_back_left") -and $slotNames.Contains("wheel_back_right"))) {
        continue
    }
    $entParsedCache[$stem] = $entObj
    [void]$validStems.Add($stem)

    foreach ($ap in @($rc.appearances)) {
        if ($null -ne $ap.PSObject.Properties["appearanceResource"] -and $null -ne $ap.appearanceResource) {
            $apDep = [string]$ap.appearanceResource.DepotPath.'$value'
            if ($apDep -match '\.app$') { [void]$neededAppSet.Add($apDep.ToLowerInvariant()) }
        }
    }
    if ($null -ne $rc.PSObject.Properties["includes"] -and $null -ne $rc.includes) {
        foreach ($inc in @($rc.includes)) {
            $incDep = ""
            if ($null -ne $inc.PSObject.Properties["DepotPath"] -and $null -ne $inc.DepotPath) {
                $incDep = [string]$inc.DepotPath.'$value'
            }
            if ($incDep -match '\\vehicles\\.*\.ent$') {
                [void]$neededIncEntSet.Add($incDep.ToLowerInvariant())
            }
        }
    }
}

# Ensure EVERY referenced .rig (including base_rig and EP1 rigs) is unbundled and serialized even on cached re-runs!
$missingRigs = @($neededRigSet | Where-Object { -not $rigLookup.ContainsKey($_) } | Sort-Object)
if ($missingRigs.Count -gt 0) {
    Write-Host "  Unbundling & serializing $($missingRigs.Count) missing referenced .rig files (incl. base_rig)..."
    Unbundle-ByExactNames -ArchivePaths @($BaseAppArchive, $BaseGamedataArchive, $Ep1DataArchive, $Ep1NightcityArchive) -OutDir $UnbundleDir -DepotPaths $missingRigs -ChunkSize 25
    $tmpMissRig = Join-Path $CacheRoot ("_flat_missrig_" + $PID)
    if (Test-Path -LiteralPath $tmpMissRig) { Remove-Item -LiteralPath $tmpMissRig -Recurse -Force }
    New-Item -ItemType Directory -Path $tmpMissRig -Force | Out-Null
    $needSerMissRig = 0
    foreach ($mr in $missingRigs) {
        $mrFull = Join-Path $UnbundleDir $mr
        if (-not (Test-Path -LiteralPath $mrFull)) { continue }
        $h = Get-ShortHash $mr
        $flatName = $h + "_" + [System.IO.Path]::GetFileName($mrFull)
        $dstJson = Join-Path $JsonRigDir ($flatName + ".json")
        $rigLookup[$mr] = $dstJson
        if ($ForceReextract -or -not (Test-Path -LiteralPath $dstJson)) {
            Copy-Item -LiteralPath $mrFull -Destination (Join-Path $tmpMissRig $flatName) -Force
            $needSerMissRig++
        }
    }
    if ($needSerMissRig -gt 0) {
        [void](Invoke-Wkit @("convert", "serialize", $tmpMissRig, "-o", $JsonRigDir))
    }
    Remove-Item -LiteralPath $tmpMissRig -Recurse -Force -ErrorAction SilentlyContinue
}
Write-Host "  Verified $($validStems.Count) 4-6w chassis, $($neededAppSet.Count) .app files, $($neededIncEntSet.Count) included vehicle .ent files, $($rigLookup.Count) cached .rig files."

# Unbundle & serialize included .ent files (to catch any nested .app references)
$incEntLookup = @{}
if ($neededIncEntSet.Count -gt 0) {
    Unbundle-ByExactNames -ArchivePaths @($BaseAppArchive, $BaseGamedataArchive, $Ep1DataArchive, $Ep1NightcityArchive) -OutDir $UnbundleDir -DepotPaths @($neededIncEntSet) -ChunkSize 25
    $tmpIncFlat = Join-Path $CacheRoot ("_flat_inc_" + $PID)
    if (Test-Path -LiteralPath $tmpIncFlat) { Remove-Item -LiteralPath $tmpIncFlat -Recurse -Force }
    New-Item -ItemType Directory -Path $tmpIncFlat -Force | Out-Null
    $needSerInc = 0
    foreach ($incRel in ($neededIncEntSet | Sort-Object)) {
        $incFull = Join-Path $UnbundleDir $incRel
        if (-not (Test-Path -LiteralPath $incFull)) { continue }
        $h = Get-ShortHash $incRel
        $flatName = $h + "_" + [System.IO.Path]::GetFileName($incFull)
        $dstJson = Join-Path $JsonEntDir ($flatName + ".json")
        $incEntLookup[$incRel] = $dstJson
        if ($ForceReextract -or -not (Test-Path -LiteralPath $dstJson)) {
            Copy-Item -LiteralPath $incFull -Destination (Join-Path $tmpIncFlat $flatName) -Force
            $needSerInc++
        }
    }
    if ($needSerInc -gt 0) {
        [void](Invoke-Wkit @("convert", "serialize", $tmpIncFlat, "-o", $JsonEntDir))
    }
    Remove-Item -LiteralPath $tmpIncFlat -Recurse -Force -ErrorAction SilentlyContinue

    foreach ($incRel in $incEntLookup.Keys) {
        $jp = $incEntLookup[$incRel]
        if (-not (Test-Path -LiteralPath $jp)) { continue }
        try {
            $io = Get-Content -LiteralPath $jp -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($ap in @($io.Data.RootChunk.appearances)) {
                if ($null -ne $ap.PSObject.Properties["appearanceResource"] -and $null -ne $ap.appearanceResource) {
                    $apDep = [string]$ap.appearanceResource.DepotPath.'$value'
                    if ($apDep -match '\.app$') { [void]$neededAppSet.Add($apDep.ToLowerInvariant()) }
                }
            }
        } catch {}
    }
}

# Unbundle & serialize all needed .app files (with skip-unchanged cache, incl. ep1_1_nightcity.archive for Behemoth police)
Unbundle-ByExactNames -ArchivePaths @($BaseAppArchive, $BaseGamedataArchive, $Ep1DataArchive, $Ep1NightcityArchive) -OutDir $UnbundleDir -DepotPaths @($neededAppSet) -ChunkSize 25
$appJsonLookup = @{}
$tmpAppFlat = Join-Path $CacheRoot ("_flat_app_" + $PID)
if (Test-Path -LiteralPath $tmpAppFlat) { Remove-Item -LiteralPath $tmpAppFlat -Recurse -Force }
New-Item -ItemType Directory -Path $tmpAppFlat -Force | Out-Null
$needSerApp = 0
foreach ($apRel in ($neededAppSet | Sort-Object)) {
    $apFull = Join-Path $UnbundleDir $apRel
    if (-not (Test-Path -LiteralPath $apFull)) { continue }
    $h = Get-ShortHash $apRel
    $flatAp = $h + "_" + [System.IO.Path]::GetFileName($apFull)
    $dstJson = Join-Path $JsonAppDir ($flatAp + ".json")
    $appJsonLookup[$apRel] = $dstJson
    if ($ForceReextract -or -not (Test-Path -LiteralPath $dstJson)) {
        Copy-Item -LiteralPath $apFull -Destination (Join-Path $tmpAppFlat $flatAp) -Force
        $needSerApp++
    }
}
if ($needSerApp -gt 0) {
    Write-Host "  Serializing $needSerApp uncached vanilla .app files..."
    [void](Invoke-Wkit @("convert", "serialize", $tmpAppFlat, "-o", $JsonAppDir))
}
Remove-Item -LiteralPath $tmpAppFlat -Recurse -Force -ErrorAction SilentlyContinue

Write-Host "=== [EXTRACT 4/5] Parsing SE(3) rigs, slots, exteriors, axles & StockWheelCatalog ==="
$scannedRimNames  = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
$scannedTireNames = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
$appParsedCache = @{}
$appMaxComps = @{}

foreach ($apRel in ($appJsonLookup.Keys | Sort-Object)) {
    $jp = $appJsonLookup[$apRel]
    if (-not (Test-Path -LiteralPath $jp)) { continue }
    try {
        $aj = Get-Content -LiteralPath $jp -Raw -Encoding UTF8 | ConvertFrom-Json
        $appParsedCache[$apRel] = $aj
        $maxC = 0
        foreach ($appEntry in @($aj.Data.RootChunk.appearances)) {
            $ad = $appEntry.Data
            if ($null -eq $ad -or $null -eq $ad.PSObject.Properties["compiledData"] -or $null -eq $ad.compiledData) { continue }
            $appChunks = @($ad.compiledData.Data.Chunks)
            if ($appChunks.Count -gt $maxC) { $maxC = $appChunks.Count }
            $appCompMap = Build-ChunkParentMap -Chunks $appChunks
            foreach ($ch in $appChunks) {
                $ct = [string]$ch.'$type'
                if ($ct -notin @("entPhysicalMeshComponent", "entMeshComponent", "entSkinnedMeshComponent", "entMorphTargetSkinnedMeshComponent")) { continue }
                $cn = [string]$ch.name.'$value'
                if ([string]::IsNullOrWhiteSpace($cn) -or $cn -match '^cb2079_') { continue }
                $slN = ""
                $bnN = ""
                if ($null -ne $ch.PSObject.Properties["parentTransform"] -and $null -ne $ch.parentTransform -and $null -ne $ch.parentTransform.PSObject.Properties["Data"] -and $null -ne $ch.parentTransform.Data) {
                    $slN = [string]$ch.parentTransform.Data.slotName.'$value'
                    if ($null -ne $ch.parentTransform.Data.PSObject.Properties["bindName"] -and $null -ne $ch.parentTransform.Data.bindName) {
                        $bnN = [string]$ch.parentTransform.Data.bindName.'$value'
                    }
                }
                $mDep = ""
                if ($null -ne $ch.PSObject.Properties["mesh"] -and $null -ne $ch.mesh) {
                    $mDep = [string]$ch.mesh.DepotPath.'$value'
                }
                $lx = 0.0; $ly = 0.0; $lz = 0.0
                $qi = 0.0; $qj = 0.0; $qk = 0.0; $qr = 1.0
                if ($null -ne $ch.PSObject.Properties["localTransform"] -and $null -ne $ch.localTransform) {
                    $lx = [double]$ch.localTransform.Position.x.Bits / 131072.0
                    $ly = [double]$ch.localTransform.Position.y.Bits / 131072.0
                    $lz = [double]$ch.localTransform.Position.z.Bits / 131072.0
                    $qi = [double]$ch.localTransform.Orientation.i
                    $qj = [double]$ch.localTransform.Orientation.j
                    $qk = [double]$ch.localTransform.Orientation.k
                    $qr = [double]$ch.localTransform.Orientation.r
                }
                $leafM = [Cb2079Se3Math]::FromTRS($lx, $ly, $lz, $qi, $qj, $qk, $qr, 1.0, 1.0, 1.0)
                $resP = Resolve-ChunkParentChain -CompName $cn -CompMap $appCompMap -LeafRigidMat $leafM -InitBindName $bnN -InitSlotName $slN
                $cls = Classify-MeshComponent -CompName $cn -MeshDepot $mDep -SlotName $resP.EffectiveSlot -PosMeters $resP.Pos -BindName $resP.EffectiveBind
                if ($cls -eq "wheel") { [void]$scannedRimNames.Add($cn) }
                elseif ($cls -eq "tire") { [void]$scannedTireNames.Add($cn) }
            }
        }
        $appMaxComps[$apRel] = $maxC
    } catch {
        Write-Warning "Failed scanning .app JSON '$apRel': $_"
    }
}

$neededExteriorMeshes = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
$neededTireMeshes     = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
$chassisManifest = [ordered]@{}
$beaterStems = @(
    "v_standard2_makigai_maimai_01_basic_01",
    "v_standard2_thorton_galena_01__basic_01",
    "v_standard2_archer_hella__basic_01",
    "v_standard2_mizutani_hozuki__basic_01"
)
$beaterPlayerDetails = [ordered]@{}
$rigParentExceptions = New-Object System.Collections.ArrayList

foreach ($stem in $validStems) {
    $grp = $byStem[$stem]
    $entObj = $entParsedCache[$stem]
    $rc = $entObj.Data.RootChunk

    # Extract rig path (ALWAYS prefer 'deformation_rig' which has door/hood/trunk/bumper/brake bones over 17-bone 'vehicle_rig'!),
    # vehicle_slots SE(3) overrides, and Base->deformation_rig parent check
    $rigDepot = ""
    $rigFallbackDepot = ""
    $slotDefs = @{}
    $vehSlotsBindName = ""
    $entMeshes = New-Object System.Collections.ArrayList

    $entAllChunks = @($rc.compiledData.Data.Chunks)
    $entCompMap = Build-ChunkParentMap -Chunks $entAllChunks
    foreach ($chk in $entAllChunks) {
        $ct = [string]$chk.'$type'
        if ($ct -eq "entSlotComponent" -and [string]$chk.name.'$value' -eq "vehicle_slots") {
            if ($null -ne $chk.PSObject.Properties["parentTransform"] -and $null -ne $chk.parentTransform -and $null -ne $chk.parentTransform.PSObject.Properties["Data"] -and $null -ne $chk.parentTransform.Data) {
                $vehSlotsBindName = [string]$chk.parentTransform.Data.bindName.'$value'
            }
            foreach ($sl in @($chk.slots)) {
                $sn = [string]$sl.slotName.'$value'
                $bn = [string]$sl.boneName.'$value'
                $rp = $sl.relativePosition
                $rr = $sl.relativeRotation
                $slotDefs[$sn] = @{
                    Bone = $bn
                    RelMat = [Cb2079Se3Math]::FromTRS(
                        [double]$rp.X, [double]$rp.Y, [double]$rp.Z,
                        [double]$rr.i, [double]$rr.j, [double]$rr.k, [double]$rr.r,
                        1.0, 1.0, 1.0
                    )
                }
            }
        }
        if ($ct -eq "entAnimatedComponent" -and $null -ne $chk.PSObject.Properties["rig"] -and $null -ne $chk.rig) {
            $dp = [string]$chk.rig.DepotPath.'$value'
            if ($dp -match '\.rig$') {
                $aname = if ($null -ne $chk.PSObject.Properties["name"] -and $null -ne $chk.name) { [string]$chk.name.'$value' } else { "" }
                if ($aname -eq "deformation_rig") {
                    $rigDepot = $dp.ToLowerInvariant()
                } elseif ($rigFallbackDepot -eq "") {
                    $rigFallbackDepot = $dp.ToLowerInvariant()
                }
            }
        }
        if ($ct -in @("entPhysicalMeshComponent", "entMeshComponent", "entSkinnedMeshComponent", "entMorphTargetSkinnedMeshComponent")) {
            $cn = [string]$chk.name.'$value'
            if (-not [string]::IsNullOrWhiteSpace($cn) -and $cn -notmatch '^cb2079_') {
                $slN = ""
                $bnN = ""
                if ($null -ne $chk.PSObject.Properties["parentTransform"] -and $null -ne $chk.parentTransform -and $null -ne $chk.parentTransform.PSObject.Properties["Data"] -and $null -ne $chk.parentTransform.Data) {
                    $slN = [string]$chk.parentTransform.Data.slotName.'$value'
                    if ($null -ne $chk.parentTransform.Data.PSObject.Properties["bindName"] -and $null -ne $chk.parentTransform.Data.bindName) {
                        $bnN = [string]$chk.parentTransform.Data.bindName.'$value'
                    }
                }
                $mDep = ""
                if ($null -ne $chk.PSObject.Properties["mesh"] -and $null -ne $chk.mesh) {
                    $mDep = [string]$chk.mesh.DepotPath.'$value'
                }
                $lx = 0.0; $ly = 0.0; $lz = 0.0
                $qi = 0.0; $qj = 0.0; $qk = 0.0; $qr = 1.0
                if ($null -ne $chk.PSObject.Properties["localTransform"] -and $null -ne $chk.localTransform) {
                    $lx = [double]$chk.localTransform.Position.x.Bits / 131072.0
                    $ly = [double]$chk.localTransform.Position.y.Bits / 131072.0
                    $lz = [double]$chk.localTransform.Position.z.Bits / 131072.0
                    $qi = [double]$chk.localTransform.Orientation.i
                    $qj = [double]$chk.localTransform.Orientation.j
                    $qk = [double]$chk.localTransform.Orientation.k
                    $qr = [double]$chk.localTransform.Orientation.r
                }
                $leafM = [Cb2079Se3Math]::FromTRS($lx, $ly, $lz, $qi, $qj, $qk, $qr, 1.0, 1.0, 1.0)
                $resP = Resolve-ChunkParentChain -CompName $cn -CompMap $entCompMap -LeafRigidMat $leafM -InitBindName $bnN -InitSlotName $slN
                $cls = Classify-MeshComponent -CompName $cn -MeshDepot $mDep -SlotName $resP.EffectiveSlot -PosMeters $resP.Pos -BindName $resP.EffectiveBind
                if ($cls -eq "wheel") { [void]$scannedRimNames.Add($cn) }
                elseif ($cls -eq "tire") { [void]$scannedTireNames.Add($cn) }
                [void]$entMeshes.Add($chk)
            }
        }
    }

    if ($rigDepot -eq "") { $rigDepot = $rigFallbackDepot }
    $rigData = if ($rigDepot -ne "" -and $rigLookup.ContainsKey($rigDepot)) {
        Get-FullRigSe3 -RigJsonPath $rigLookup[$rigDepot]
    } else {
        @{ WorldMats = @{}; BaseRelMats = @{}; Parents = @{}; BaseWorld = @(0.0, 0.0, 0.0); BaseParentChain = @() }
    }

    if ($vehSlotsBindName -ne "deformation_rig") {
        [void]$rigParentExceptions.Add("${stem}: vehicle_slots bindName='$vehSlotsBindName'")
    }

    # Compute exact SE(3) world & Base-local matrix for every slot in vehicle_slots
    $baseBoneWorld = if ($rigData.WorldMats.ContainsKey("Base")) {
        $rigData.WorldMats["Base"]
    } else {
        [Cb2079Se3Math]::Identity()
    }
    $slotWorldMats = @{}
    $slotValid = @{}
    foreach ($sn in $slotDefs.Keys) {
        $sd = $slotDefs[$sn]
        $hasBone = (-not [string]::IsNullOrWhiteSpace($sd.Bone)) -and ($sd.Bone -ne "None") -and $rigData.WorldMats.ContainsKey($sd.Bone)
        $slotValid[$sn] = $hasBone
        # Default missing bone to Base (not world 0,0,0) so unrigged slots NEVER drop by -Base.Z!
        $bMat = if ($hasBone) { $rigData.WorldMats[$sd.Bone] } else { $baseBoneWorld }
        $slotWorldMats[$sn] = [Cb2079Se3Math]::Mul($bMat, $sd.RelMat)
    }
    $baseSlotWorld = if ($slotWorldMats.ContainsKey("Base")) {
        $slotWorldMats["Base"]
    } else {
        $baseBoneWorld
    }
    $baseSlotInv = [Cb2079Se3Math]::InvAffine($baseSlotWorld)
    $slotBaseMats = @{}
    foreach ($sn in $slotWorldMats.Keys) {
        $slotBaseMats[$sn] = [Cb2079Se3Math]::Mul($baseSlotInv, $slotWorldMats[$sn])
    }

    # Verified 6w axle detection (strictly gated on slot + bone/stem)
    $is6wFront = ($slotDefs.ContainsKey("wheel_front_left_b") -and $slotDefs.ContainsKey("wheel_front_right_b") -and ($rigData.WorldMats.ContainsKey("wheel_front_left_b") -or $stem -match '(alvarado|hellhound|bratsk)'))
    $is6wRear  = ($slotDefs.ContainsKey("wheel_back_left_b") -and $slotDefs.ContainsKey("wheel_back_right_b") -and ($rigData.WorldMats.ContainsKey("wheel_back_left_b") -or $stem -match '(merrimac|behemoth)'))

    # Brake validity is strictly gated on $slotValid[BSlot] && ||purePos|| <= 0.25m (evaluated after corner info below)
    $hasBrakes = $false
    $hasBrakesFrontB = $false
    $hasBrakesRearB  = $false

    # Select canonical appearance across all .apps referenced by this .ent
    $maxAppForStem = 0
    $bestAppScore = -1
    $bestAppDef = $null
    $bestAppName = ""
    $bestAppRel = ""
    $allAppRels = New-Object System.Collections.ArrayList

    foreach ($ap in @($rc.appearances)) {
        if ($null -eq $ap.PSObject.Properties["appearanceResource"] -or $null -eq $ap.appearanceResource) { continue }
        $apDep = [string]$ap.appearanceResource.DepotPath.'$value'
        if ($apDep -notmatch '\.app$') { continue }
        $apNorm = $apDep.ToLowerInvariant()
        if (-not $allAppRels.Contains($apNorm)) { [void]$allAppRels.Add($apNorm) }
        if ($appMaxComps.ContainsKey($apNorm) -and $appMaxComps[$apNorm] -gt $maxAppForStem) {
            $maxAppForStem = $appMaxComps[$apNorm]
        }
        if (-not $appParsedCache.ContainsKey($apNorm)) { continue }
        $entAppTarget = [string]$ap.appearanceName.'$value'
        $entAppKey = [string]$ap.name.'$value'
        $aj = $appParsedCache[$apNorm]
        foreach ($entry in @($aj.Data.RootChunk.appearances)) {
            $ad = $entry.Data
            $an = [string]$ad.name.'$value'
            if ($entAppTarget -ne "" -and $an -ne $entAppTarget) { continue }
            $al = ($an + " " + $entAppKey).ToLowerInvariant()
            if ($al -match '(wreck|burnt|burned|destroyed|damaged|dead|corpse|holo|empty|test|dummy)') { continue }
            $score = 10
            if ($an -eq "player_01" -or $entAppKey -match '_player_01$') { $score = 100 }
            elseif ($al -match 'player') { $score = 85 }
            elseif ($an -eq "basic_01" -or $an -eq "urban_01" -or $an -eq "standard_01") { $score = 70 }
            elseif ($al -match '(basic|urban|standard|default)') { $score = 50 }
            if ($score -gt $bestAppScore) {
                $bestAppScore = $score
                $bestAppDef = $ad
                $bestAppName = $an
                $bestAppRel = $apNorm
            }
        }
    }

    # Collect all exterior components + per-corner wheel/tire measurements from canonical appearance + .ent
    $extComps = New-Object System.Collections.ArrayList
    $cornerWheelInfo = [ordered]@{}
    $cornerTireInfo  = [ordered]@{}
    $slotToCorner = @{
        "wheel_front_left"    = "fl"
        "wheel_front_right"   = "fr"
        "wheel_back_left"     = "bl"
        "wheel_back_right"    = "br"
        "wheel_front_left_b"  = "flb"
        "wheel_front_right_b" = "frb"
        "wheel_back_left_b"   = "blb"
        "wheel_back_right_b"  = "brb"
    }

    $sourceChunks = New-Object System.Collections.ArrayList
    foreach ($ec in $entMeshes) { [void]$sourceChunks.Add($ec) }
    if ($null -ne $bestAppDef -and $null -ne $bestAppDef.PSObject.Properties["compiledData"] -and $null -ne $bestAppDef.compiledData) {
        foreach ($ac in @($bestAppDef.compiledData.Data.Chunks)) {
            [void]$sourceChunks.Add($ac)
        }
    }

    # Beater player_01 exact audit info
    if ($stem -in $beaterStems -and $null -ne $bestAppDef) {
        $bShadows = New-Object System.Collections.ArrayList
        $bClutter = New-Object System.Collections.ArrayList
        $bWheels = [ordered]@{}
        $bChunks = @($bestAppDef.compiledData.Data.Chunks)
        foreach ($bc in $bChunks) {
            $bcn = if ($null -ne $bc.PSObject.Properties["name"] -and $null -ne $bc.name) { [string]$bc.name.'$value' } else { "" }
            if ($bcn -match '_shadow$' -and $bcn -ne 'body_shadow') { [void]$bShadows.Add($bcn) }
            if ($bcn -match '^(decoset|bottle_|box_|t0_002_|large_fusebox|trash|can_|cup_|bag_|cables_|cable_|sticker_|decal_)') { [void]$bClutter.Add($bcn) }
            $bsl = ""
            if ($null -ne $bc.PSObject.Properties["parentTransform"] -and $null -ne $bc.parentTransform -and $null -ne $bc.parentTransform.PSObject.Properties["Data"] -and $null -ne $bc.parentTransform.Data) {
                $bsl = [string]$bc.parentTransform.Data.slotName.'$value'
            }
            if ($slotToCorner.ContainsKey($bsl) -and $bcn -notmatch '(tire|_shadow)' -and $null -ne $bc.PSObject.Properties["localTransform"]) {
                $ctag = $slotToCorner[$bsl]
                if (-not $bWheels.Contains($ctag)) {
                    $bWheels[$ctag] = @{
                        comp = $bcn
                        bits = @([int]$bc.localTransform.Position.x.Bits, [int]$bc.localTransform.Position.y.Bits, [int]$bc.localTransform.Position.z.Bits)
                        scale = @([double]$bc.visualScale.X, [double]$bc.visualScale.Y, [double]$bc.visualScale.Z)
                    }
                }
            }
        }
        $beaterPlayerDetails[$stem] = [ordered]@{
            appearance = $bestAppName
            totalVanillaComps = $bChunks.Count
            nonBodyShadowCount = $bShadows.Count
            nonBodyShadows = @($bShadows)
            clutterCandidates = @($bClutter)
            vanillaWheels = $bWheels
        }
    }

    $srcCompMap = Build-ChunkParentMap -Chunks @($sourceChunks)

    foreach ($ch in $sourceChunks) {
        $ct = [string]$ch.'$type'
        if ($ct -notin @("entPhysicalMeshComponent", "entMeshComponent", "entSkinnedMeshComponent", "entMorphTargetSkinnedMeshComponent")) { continue }
        $cn = if ($null -ne $ch.PSObject.Properties["name"] -and $null -ne $ch.name) { [string]$ch.name.'$value' } else { "" }
        if ([string]::IsNullOrWhiteSpace($cn) -or $cn -match '^cb2079_') { continue }
        if ($null -ne $ch.PSObject.Properties["isEnabled"] -and [int]$ch.isEnabled -eq 0) { continue }
        if ($null -ne $ch.PSObject.Properties["chunkMask"] -and [string]$ch.chunkMask -eq "0") { continue }
        if ($null -eq $ch.PSObject.Properties["mesh"] -or $null -eq $ch.mesh) { continue }
        $mDep = [string]$ch.mesh.DepotPath.'$value'
        if ($mDep -notmatch '\.mesh$') { continue }
        $mNorm = $mDep.ToLowerInvariant()

        $slN = ""
        $bnN = ""
        if ($null -ne $ch.PSObject.Properties["parentTransform"] -and $null -ne $ch.parentTransform -and $null -ne $ch.parentTransform.PSObject.Properties["Data"] -and $null -ne $ch.parentTransform.Data) {
            $slN = [string]$ch.parentTransform.Data.slotName.'$value'
            if ($null -ne $ch.parentTransform.Data.PSObject.Properties["bindName"] -and $null -ne $ch.parentTransform.Data.bindName) {
                $bnN = [string]$ch.parentTransform.Data.bindName.'$value'
            }
        }
        $pxBits = 0; $pyBits = 0; $pzBits = 0
        $qi = 0.0; $qj = 0.0; $qk = 0.0; $qr = 1.0
        if ($null -ne $ch.PSObject.Properties["localTransform"] -and $null -ne $ch.localTransform) {
            $pxBits = [int]$ch.localTransform.Position.x.Bits
            $pyBits = [int]$ch.localTransform.Position.y.Bits
            $pzBits = [int]$ch.localTransform.Position.z.Bits
            $qi = [double]$ch.localTransform.Orientation.i
            $qj = [double]$ch.localTransform.Orientation.j
            $qk = [double]$ch.localTransform.Orientation.k
            $qr = [double]$ch.localTransform.Orientation.r
        }
        $sx = 1.0; $sy = 1.0; $sz = 1.0
        if ($null -ne $ch.PSObject.Properties["visualScale"] -and $null -ne $ch.visualScale) {
            if ([double]$ch.visualScale.X -ne 0.0) { $sx = [double]$ch.visualScale.X }
            if ([double]$ch.visualScale.Y -ne 0.0) { $sy = [double]$ch.visualScale.Y }
            if ([double]$ch.visualScale.Z -ne 0.0) { $sz = [double]$ch.visualScale.Z }
        }
        $px = $pxBits / 131072.0; $py = $pyBits / 131072.0; $pz = $pzBits / 131072.0
        $leafRigidM = [Cb2079Se3Math]::FromTRS($px, $py, $pz, $qi, $qj, $qk, $qr, 1.0, 1.0, 1.0)
        $resP = Resolve-ChunkParentChain -CompName $cn -CompMap $srcCompMap -LeafRigidMat $leafRigidM -InitBindName $bnN -InitSlotName $slN
        $effSlot = $resP.EffectiveSlot
        $effBind = $resP.EffectiveBind
        $rPos = $resP.Pos
        $rOri = $resP.Ori
        $rBits = @(
            [int][Math]::Round($rPos[0] * 131072.0),
            [int][Math]::Round($rPos[1] * 131072.0),
            [int][Math]::Round($rPos[2] * 131072.0)
        )

        $tag = Classify-MeshComponent -CompName $cn -MeshDepot $mNorm -SlotName $effSlot -PosMeters $rPos -BindName $effBind
        if ($tag -eq "ignore") { continue }

        # Compute exact Base-local 4x4 matrix (using composed slot-local SE(3) rigid transform * leaf visualScale)
        # Note: slotName="None" on vehicle_slots/deformation_rig binds in Base-local space (Identity), NOT world root ($baseSlotInv)!
        $effSlotEmpty = ([string]::IsNullOrWhiteSpace($effSlot) -or $effSlot -eq "None")
        $parentBaseM = if (-not $effSlotEmpty -and $slotBaseMats.ContainsKey($effSlot)) {
            $slotBaseMats[$effSlot]
        } elseif (-not $effSlotEmpty -and $rigData.BaseRelMats.ContainsKey($effSlot)) {
            $rigData.BaseRelMats[$effSlot]
        } elseif ([string]::IsNullOrWhiteSpace($effSlot)) {
            $baseSlotInv
        } else {
            [Cb2079Se3Math]::Identity()
        }
        $scaleM = [Cb2079Se3Math]::FromTRS(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, $sx, $sy, $sz)
        $locM = [Cb2079Se3Math]::Mul($resP.RigidMat, $scaleM)
        $compBaseM = [Cb2079Se3Math]::Mul($parentBaseM, $locM)

        $isLid = ($tag -eq "solid") -and (($cn -match '(^|_)(hood|trunk|frunk|bonnet)(_|\d|$)') -or ($mNorm -match '__ext\d+_(hood|trunk|frunk)_')) -and ($cn -notmatch 'body')

        $glbKey = (Get-ShortHash $mNorm) + "_" + [System.IO.Path]::GetFileNameWithoutExtension($mNorm)
        if ($tag -in @("solid", "glass", "stock_spoiler", "wheel", "tire", "caliper")) {
            [void]$neededExteriorMeshes.Add($mNorm)
        }
        if ($tag -eq "tire") {
            [void]$neededTireMeshes.Add($mNorm)
        }

        [void]$extComps.Add([ordered]@{
            name   = $cn
            tag    = $tag
            isLid  = $isLid
            slot   = $effSlot
            mesh   = $mNorm
            glbKey = $glbKey
            mat    = (Round-Mat $compBaseM)
        })

        if ($slotToCorner.ContainsKey($effSlot)) {
            $ctag = $slotToCorner[$effSlot]
            if ($tag -eq "wheel" -and -not $cornerWheelInfo.Contains($ctag)) {
                $cornerWheelInfo[$ctag] = [ordered]@{
                    comp  = $cn
                    mesh  = $mNorm
                    glbKey = $glbKey
                    bits  = $rBits
                    pos   = @([Math]::Round($rPos[0], 6), [Math]::Round($rPos[1], 6), [Math]::Round($rPos[2], 6))
                    ori   = @([Math]::Round($rOri[0], 6), [Math]::Round($rOri[1], 6), [Math]::Round($rOri[2], 6), [Math]::Round($rOri[3], 6))
                    scale = @([Math]::Round($sx, 5), [Math]::Round($sy, 5), [Math]::Round($sz, 5))
                }
            } elseif ($tag -eq "tire" -and $cn -notmatch 'shadow' -and $mNorm -notmatch 'shadow' -and -not $cornerTireInfo.Contains($ctag)) {
                $cornerTireInfo[$ctag] = [ordered]@{
                    comp  = $cn
                    mesh  = $mNorm
                    glbKey = $glbKey
                    bits  = $rBits
                    pos   = @([Math]::Round($rPos[0], 6), [Math]::Round($rPos[1], 6), [Math]::Round($rPos[2], 6))
                    ori   = @([Math]::Round($rOri[0], 6), [Math]::Round($rOri[1], 6), [Math]::Round($rOri[2], 6), [Math]::Round($rOri[3], 6))
                    scale = @([Math]::Round($sx, 5), [Math]::Round($sy, 5), [Math]::Round($sz, 5))
                }
            }
        }
    }

    # Exact per-chassis SE(3) brake_* <- wheel_* transforms with strict $slotValid[BSlot] && ||purePos|| <= 0.25m guard
    $brakeCornerAll = @(
        @{ Tag = "fl";  WSlot = "wheel_front_left";    BSlot = "brake_front_left";    Group = "primary" },
        @{ Tag = "fr";  WSlot = "wheel_front_right";   BSlot = "brake_front_right";   Group = "primary" },
        @{ Tag = "bl";  WSlot = "wheel_back_left";     BSlot = "brake_back_left";     Group = "primary" },
        @{ Tag = "br";  WSlot = "wheel_back_right";    BSlot = "brake_back_right";    Group = "primary" },
        @{ Tag = "flb"; WSlot = "wheel_front_left_b";  BSlot = "brake_front_left_b";  Group = "front_b" },
        @{ Tag = "frb"; WSlot = "wheel_front_right_b"; BSlot = "brake_front_right_b"; Group = "front_b" },
        @{ Tag = "blb"; WSlot = "wheel_back_left_b";   BSlot = "brake_back_left_b";   Group = "rear_b"  },
        @{ Tag = "brb"; WSlot = "wheel_back_right_b";  BSlot = "brake_back_right_b";  Group = "rear_b"  }
    )
    $candBrakeDeltas = @{}
    $validGroupCount = @{ primary = 0; front_b = 0; rear_b = 0 }
    foreach ($bcs in $brakeCornerAll) {
        if ($bcs.Group -eq "front_b" -and -not $is6wFront) { continue }
        if ($bcs.Group -eq "rear_b"  -and -not $is6wRear)  { continue }
        if (-not ($slotDefs.ContainsKey($bcs.WSlot) -and $slotDefs.ContainsKey($bcs.BSlot))) { continue }
        if (-not ($slotValid.ContainsKey($bcs.BSlot) -and $slotValid[$bcs.BSlot])) { continue }
        if (-not ($slotValid.ContainsKey($bcs.WSlot) -and $slotValid[$bcs.WSlot])) { continue }

        $tWslot = $slotWorldMats[$bcs.WSlot]
        $tBslot = $slotWorldMats[$bcs.BSlot]
        $tBinv  = [Cb2079Se3Math]::InvAffine($tBslot)
        $tPure  = [Cb2079Se3Math]::Mul($tBinv, $tWslot)
        $pureNorm = [Math]::Sqrt($tPure[3]*$tPure[3] + $tPure[7]*$tPure[7] + $tPure[11]*$tPure[11])
        if ($pureNorm -gt 0.25) {
            continue
        }
        $qPure = [Cb2079Se3Math]::MatToQuatIJKR($tPure)

        $wPos = @(0.0, 0.0, 0.0)
        $wOri = @(0.0, 0.0, 0.0, 1.0)
        if ($cornerWheelInfo.Contains($bcs.Tag)) {
            $wi = $cornerWheelInfo[$bcs.Tag]
            $wPos = $wi.pos
            $wOri = $wi.ori
        } elseif ($cornerTireInfo.Contains($bcs.Tag)) {
            $ti = $cornerTireInfo[$bcs.Tag]
            $wPos = $ti.pos
            $wOri = $ti.ori
        }
        $tWloc = [Cb2079Se3Math]::FromTRS($wPos[0], $wPos[1], $wPos[2], $wOri[0], $wOri[1], $wOri[2], $wOri[3], 1.0, 1.0, 1.0)
        $tRel  = [Cb2079Se3Math]::Mul($tBinv, [Cb2079Se3Math]::Mul($tWslot, $tWloc))
        $qRel  = [Cb2079Se3Math]::MatToQuatIJKR($tRel)

        $candBrakeDeltas[$bcs.Tag] = [ordered]@{
            slot = $bcs.BSlot
            pos  = @([Math]::Round($tRel[3], 6), [Math]::Round($tRel[7], 6), [Math]::Round($tRel[11], 6))
            bits = @(
                [int][Math]::Round($tRel[3] * 131072.0),
                [int][Math]::Round($tRel[7] * 131072.0),
                [int][Math]::Round($tRel[11] * 131072.0)
            )
            ori = @([Math]::Round($qRel[0], 6), [Math]::Round($qRel[1], 6), [Math]::Round($qRel[2], 6), [Math]::Round($qRel[3], 6))
            purePos = @([Math]::Round($tPure[3], 6), [Math]::Round($tPure[7], 6), [Math]::Round($tPure[11], 6))
            pureOri = @([Math]::Round($qPure[0], 6), [Math]::Round($qPure[1], 6), [Math]::Round($qPure[2], 6), [Math]::Round($qPure[3], 6))
        }
        $validGroupCount[$bcs.Group] = $validGroupCount[$bcs.Group] + 1
    }

    $hasBrakes       = ($validGroupCount["primary"] -eq 4)
    $hasBrakesFrontB = ($hasBrakes -and $is6wFront -and ($validGroupCount["front_b"] -eq 2))
    $hasBrakesRearB  = ($hasBrakes -and $is6wRear  -and ($validGroupCount["rear_b"]  -eq 2))

    $brakeDeltas = [ordered]@{}
    if ($hasBrakes) {
        foreach ($tg in @("fl", "fr", "bl", "br")) { $brakeDeltas[$tg] = $candBrakeDeltas[$tg] }
    }
    if ($hasBrakesFrontB) {
        foreach ($tg in @("flb", "frb")) { $brakeDeltas[$tg] = $candBrakeDeltas[$tg] }
    }
    if ($hasBrakesRearB) {
        foreach ($tg in @("blb", "brb")) { $brakeDeltas[$tg] = $candBrakeDeltas[$tg] }
    }

    # Collect key Base-local bone/slot positions and full SE(3) wheel slot matrices
    $keySlots = [ordered]@{}
    $wheelSlotMats = [ordered]@{}
    foreach ($ks in @("wheel_front_left", "wheel_front_right", "wheel_back_left", "wheel_back_right",
                      "wheel_front_left_b", "wheel_front_right_b", "wheel_back_left_b", "wheel_back_right_b",
                      "bumper_front_b", "bumper_back_b", "hood_a", "trunk_a")) {
        if ($slotBaseMats.ContainsKey($ks)) {
            $m = $slotBaseMats[$ks]
            $keySlots[$ks] = @([Math]::Round($m[3], 5), [Math]::Round($m[7], 5), [Math]::Round($m[11], 5))
            if ($ks -match '^wheel_') {
                $wheelSlotMats[$ks] = (Round-Mat $m)
            }
        } elseif ($rigData.BaseRelMats.ContainsKey($ks)) {
            $m = $rigData.BaseRelMats[$ks]
            $keySlots[$ks] = @([Math]::Round($m[3], 5), [Math]::Round($m[7], 5), [Math]::Round($m[11], 5))
            if ($ks -match '^wheel_') {
                $wheelSlotMats[$ks] = (Round-Mat $m)
            }
        }
    }

    $chassisManifest[$stem] = [ordered]@{
        stem                 = $stem
        primaryEnt           = $grp.PrimaryRel
        targets              = @($grp.Targets)
        rigDepot             = $rigDepot
        canonicalApp         = $bestAppRel
        canonicalAppearance  = $bestAppName
        maxAppComps          = $maxAppForStem
        baseWorld            = $rigData.BaseWorld
        baseParentChain      = $rigData.BaseParentChain
        vehicleSlotsBindName = $vehSlotsBindName
        is6wFront            = $is6wFront
        is6wRear             = $is6wRear
        hasBrakes            = $hasBrakes
        hasBrakesFrontB      = $hasBrakesFrontB
        hasBrakesRearB       = $hasBrakesRearB
        keySlots             = $keySlots
        wheelSlotMats        = $wheelSlotMats
        wheels               = $cornerWheelInfo
        tires                = $cornerTireInfo
        brakeDeltas          = $brakeDeltas
        exteriorParts        = @($extComps)
    }
}

if ($rigParentExceptions.Count -gt 0) {
    Write-Host "  [NOTE] vehicle_slots bindName exceptions ($($rigParentExceptions.Count)): $($rigParentExceptions -join '; ')"
} else {
    Write-Host "  [ASSERT PASS] All $($validStems.Count)/$($validStems.Count) chassis bind vehicle_slots -> deformation_rig."
}

Write-Host "=== [EXTRACT 5/5] Unbundling & batch-exporting $($neededExteriorMeshes.Count) unique exterior/wheel/tire meshes ==="
Unbundle-ByExactNames -ArchivePaths @($BaseAppArchive, $BaseGamedataArchive, $Ep1DataArchive, $Ep1NightcityArchive) -OutDir $UnbundleDir -DepotPaths @($neededExteriorMeshes) -ChunkSize 40

# Serialize unique tire meshes to get exact CR2W boundingBox radii & widths
$tireBboxMap = [ordered]@{}
$tmpTireFlat = Join-Path $CacheRoot ("_flat_tire_" + $PID)
if (Test-Path -LiteralPath $tmpTireFlat) { Remove-Item -LiteralPath $tmpTireFlat -Recurse -Force }
New-Item -ItemType Directory -Path $tmpTireFlat -Force | Out-Null
$needSerTire = 0
$tireJsonLookup = @{}
foreach ($tmRel in ($neededTireMeshes | Sort-Object)) {
    $tmFull = Join-Path $UnbundleDir $tmRel
    if (-not (Test-Path -LiteralPath $tmFull)) { continue }
    $h = Get-ShortHash $tmRel
    $flatName = $h + "_" + [System.IO.Path]::GetFileName($tmFull)
    $dstJson = Join-Path $JsonTireDir ($flatName + ".json")
    $tireJsonLookup[$tmRel] = $dstJson
    if ($ForceReextract -or -not (Test-Path -LiteralPath $dstJson)) {
        Copy-Item -LiteralPath $tmFull -Destination (Join-Path $tmpTireFlat $flatName) -Force
        $needSerTire++
    }
}
if ($needSerTire -gt 0) {
    [void](Invoke-Wkit @("convert", "serialize", $tmpTireFlat, "-o", $JsonTireDir))
}
Remove-Item -LiteralPath $tmpTireFlat -Recurse -Force -ErrorAction SilentlyContinue

foreach ($tmRel in ($tireJsonLookup.Keys | Sort-Object)) {
    $jp = $tireJsonLookup[$tmRel]
    if (-not (Test-Path -LiteralPath $jp)) { continue }
    try {
        $tj = Get-Content -LiteralPath $jp -Raw -Encoding UTF8 | ConvertFrom-Json
        $bb = $tj.Data.RootChunk.boundingBox
        if ($null -ne $bb -and $null -ne $bb.Min -and $null -ne $bb.Max) {
            $rY = 0.5 * ([double]$bb.Max.Y - [double]$bb.Min.Y)
            $rZ = 0.5 * ([double]$bb.Max.Z - [double]$bb.Min.Z)
            $rEst = 0.5 * ($rY + $rZ)
            $wX = [double]$bb.Max.X - [double]$bb.Min.X
            $tireBboxMap[$tmRel] = [ordered]@{
                radius = [Math]::Round($rEst, 5)
                width  = [Math]::Round($wX, 5)
                minX   = [Math]::Round([double]$bb.Min.X, 5)
                maxX   = [Math]::Round([double]$bb.Max.X, 5)
            }
        }
    } catch {}
}

# Export uncached unique exterior meshes to GLB in batches of 50
$toExport = New-Object System.Collections.ArrayList
foreach ($mRel in ($neededExteriorMeshes | Sort-Object)) {
    $mFull = Join-Path $UnbundleDir $mRel
    if (-not (Test-Path -LiteralPath $mFull)) { continue }
    $glbKey = (Get-ShortHash $mRel) + "_" + [System.IO.Path]::GetFileNameWithoutExtension($mRel)
    $dstGlb = Join-Path $GlbDir ($glbKey + ".glb")
    if ($ForceReextract -or -not (Test-Path -LiteralPath $dstGlb)) {
        [void]$toExport.Add([PSCustomObject]@{ Full = $mFull; Key = $glbKey })
    }
}
Write-Host ("  Unique exterior meshes: {0} total, {1} need GLB export (cached={2})." -f $neededExteriorMeshes.Count, $toExport.Count, ($neededExteriorMeshes.Count - $toExport.Count))

$batchSize = 50
for ($b = 0; $b -lt $toExport.Count; $b += $batchSize) {
    $bEnd = [Math]::Min($b + $batchSize - 1, $toExport.Count - 1)
    $tmpExpDir = Join-Path $CacheRoot ("_exp_batch_" + $PID + "_" + $b)
    if (Test-Path -LiteralPath $tmpExpDir) { Remove-Item -LiteralPath $tmpExpDir -Recurse -Force }
    New-Item -ItemType Directory -Path $tmpExpDir -Force | Out-Null
    for ($k = $b; $k -le $bEnd; $k++) {
        $item = $toExport[$k]
        Copy-Item -LiteralPath $item.Full -Destination (Join-Path $tmpExpDir ($item.Key + ".mesh")) -Force
    }
    Write-Host ("  Exporting GLB batch {0}..{1} / {2}..." -f ($b + 1), ($bEnd + 1), $toExport.Count)
    $prevEap = $ErrorActionPreference
    try {
        $ErrorActionPreference = "Continue"
        $outExp = & $WkitCli "export" $tmpExpDir "-o" $GlbDir "-gp" $GameDir 2>&1 | Out-String
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "Batch export returned exit $LASTEXITCODE (falling back per-file for batch $b..$bEnd)"
            for ($k = $b; $k -le $bEnd; $k++) {
                $item = $toExport[$k]
                $singleMesh = Join-Path $tmpExpDir ($item.Key + ".mesh")
                $null = & $WkitCli "export" $singleMesh "-o" $GlbDir "-gp" $GameDir 2>&1
            }
        }
    } finally {
        $ErrorActionPreference = $prevEap
    }
    Remove-Item -LiteralPath $tmpExpDir -Recurse -Force -ErrorAction SilentlyContinue
}

# Build final StockWheelCatalog (scanned ground truth + complete 4w/6w fallback matrix, zero spare tires)
$rimOutSet  = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
$tireOutSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
foreach ($sr in $scannedRimNames)  { [void]$rimOutSet.Add($sr) }
foreach ($st in $scannedTireNames) { [void]$tireOutSet.Add($st) }

$corners4 = @("fl", "fr", "bl", "br")
foreach ($c in $corners4) {
    foreach ($n in @("01", "02", "03", "04", "05", "06", "07", "08")) {
        [void]$rimOutSet.Add("wheel_${n}_${c}")
        [void]$rimOutSet.Add("wheel_${n}_${c}_a")
        [void]$rimOutSet.Add("wheel_${n}_${c}_b")
        [void]$rimOutSet.Add("wheel_${n}_${c}_center")
        [void]$rimOutSet.Add("wheel_${c}_${n}")
        [void]$rimOutSet.Add("wheel_${c}_a_${n}")
        [void]$rimOutSet.Add("wheel_${c}_b_${n}")
    }
    foreach ($pfx in @("wheel_custom", "wheel_deathrace_01", "wheel_cortes", "wheel_hellhound", "wheel_quadra66", "wheel_riptide", "wheel_player_01", "wheel_nomad_01")) {
        [void]$rimOutSet.Add("${pfx}_${c}")
        [void]$rimOutSet.Add("${pfx}_${c}_a")
        [void]$rimOutSet.Add("${pfx}_${c}_b")
    }
    foreach ($n in @("01", "02", "03")) {
        foreach ($suf in @("", "_a", "_b")) {
            [void]$tireOutSet.Add("tire_${n}_${c}${suf}")
            [void]$tireOutSet.Add("tire_${n}_${c}${suf}_shadow")
            [void]$tireOutSet.Add("tire_flat_${n}_${c}${suf}")
            [void]$tireOutSet.Add("sidewall_${n}_${c}${suf}")
            [void]$tireOutSet.Add("tire_${c}_${n}${suf}")
            [void]$tireOutSet.Add("tire_${c}_${n}${suf}_shadow")
        }
    }
    [void]$tireOutSet.Add("sidewall_${c}")
    [void]$tireOutSet.Add("sidewall_${c}_a")
    [void]$tireOutSet.Add("sidewall_${c}_b")
}
$sortedRims  = @(@($rimOutSet) | Sort-Object)
$sortedTires = @(@($tireOutSet) | Sort-Object)

$manifestObj = [ordered]@{
    schemaVersion        = 1
    chassisCount         = $chassisManifest.Count
    type66_02_exists     = $type66_02Exists
    glbDir               = $GlbDir
    rigParentExceptions  = @($rigParentExceptions)
    beaterPlayerDetails  = $beaterPlayerDetails
    tireBboxes           = $tireBboxMap
    stockWheelCatalog    = [ordered]@{
        rims  = $sortedRims
        tires = $sortedTires
    }
    chassis              = $chassisManifest
}

# Hard completeness assertions across all 98 chassis
$zeroSlotStems = @()
$zeroExtStems  = @()
foreach ($st in $chassisManifest.Keys) {
    $cm = $chassisManifest[$st]
    $fl = $cm.keySlots["wheel_front_left"]
    if ($null -eq $fl -or ($fl[0] -eq 0.0 -and $fl[1] -eq 0.0 -and $fl[2] -eq 0.0)) {
        $zeroSlotStems += "$st ($($cm.rigDepot))"
    }
    if ($cm.exteriorParts.Count -eq 0) {
        $zeroExtStems += "$st ($($cm.canonicalApp))"
    }
}
if ($zeroSlotStems.Count -gt 0) {
    throw "COMPLETENESS FAIL: $($zeroSlotStems.Count) chassis still have zero wheel_front_left slot: $($zeroSlotStems -join ', ')"
}
if ($zeroExtStems.Count -gt 0) {
    throw "COMPLETENESS FAIL: $($zeroExtStems.Count) chassis still have 0 exteriorParts: $($zeroExtStems -join ', ')"
}
Write-Host ("  [ASSERT PASS] All {0}/{0} chassis resolved non-zero SE(3) rigs/slots AND >0 exteriorParts." -f $chassisManifest.Count)

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($ManifestPath, ($manifestObj | ConvertTo-Json -Depth 16), $utf8NoBom)

$glbCount = @(Get-ChildItem -LiteralPath $GlbDir -Filter "*.glb" -File -ErrorAction SilentlyContinue).Count
Write-Host ("[PASS] Donor extraction complete: {0} chassis, {1} GLBs in '{2}', catalog=({3} rims, {4} tires), manifest='{5}'." -f `
    $chassisManifest.Count, $glbCount, $GlbDir, $sortedRims.Count, $sortedTires.Count, $ManifestPath)
