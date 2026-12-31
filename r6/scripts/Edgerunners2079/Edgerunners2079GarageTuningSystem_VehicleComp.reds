module Edgerunners2079

@addField(MeshComponent)
public native let visualScale: Vector3;

public struct Cb2079ResolvedAxleWheelCombo {
    public let effWs: Int32;
    public let effSw: Int32;
    public let effRs: Int32;
    public let effSp: Int32;
    public let wsMul: Float;
    public let hasWheelOnAxle: Bool;
}

@addField(VehicleComponent)
public let m_cb2079BaseScaleApp: CName;

@addField(VehicleComponent)
public let m_cb2079BaseScaleNames: array<CName>;

@addField(VehicleComponent)
public let m_cb2079BaseScaleVals: array<Vector3>;

@addField(VehicleComponent)
public let m_cb2079PendingScaleComps: array<CName>;

@addField(VehicleComponent)
public let m_cb2079TempHiddenComps: array<CName>;

@addField(VehicleComponent)
public let m_cb2079ScaleRefreshGen: Int32;

@addMethod(VehicleComponent)
public func Cb2079GetSpinnerComponent(compName: CName) -> wref<IPlacedComponent> {
    return this.FindComponentByName(compName) as IPlacedComponent;
}

@addMethod(VehicleComponent)
public func Cb2079SpinnerStyleToCompId(style: Int32) -> Int32 {
    switch style {
        case 1: return 5;
        case 2: return 6;
        case 3: return 9;
        case 4: return 10;
        case 5: return 11;
        case 6: return 12;
        default: return 0;
    }
}

@addMethod(VehicleComponent)
public func Cb2079HasAxleComp(prefix: String, isRear: Bool) -> Bool {
    let cL: String = isRear ? "bl" : "fl";
    let cLB: String = isRear ? "blb" : "flb";
    if IsDefined(this.FindComponentByName(StringToName(prefix + cL)) as IPlacedComponent) {
        return true;
    }
    return IsDefined(this.FindComponentByName(StringToName(prefix + cLB)) as IPlacedComponent);
}

@addMethod(VehicleComponent)
public func Cb2079HasSpinnerStyleForAxle(style: Int32, isRear: Bool) -> Bool {
    let compId: Int32 = this.Cb2079SpinnerStyleToCompId(style);
    if compId <= 0 {
        return false;
    }
    return this.Cb2079HasAxleComp("cb2079_spinner_" + IntToString(compId) + "_std_", isRear);
}

@addMethod(VehicleComponent)
public func Cb2079HasSpinnerStyle(style: Int32) -> Bool {
    return this.Cb2079HasSpinnerStyleForAxle(style, false) || this.Cb2079HasSpinnerStyleForAxle(style, true);
}

@addMethod(VehicleComponent)
public func Cb2079HasSpinnerComponents() -> Bool {
    let s: Int32 = 1;
    while s <= 6 {
        if this.Cb2079HasSpinnerStyle(s) {
            return true;
        }
        s += 1;
    }
    return false;
}

@addMethod(VehicleComponent)
public func Cb2079ApplyUnderglow(color: Color, enabled: Bool) -> Int32 {
    let applied: Int32 = 0;
    let l: wref<gameLightComponent> = this.FindComponentByName(n"cb2079_underglow_l") as gameLightComponent;
    if IsDefined(l) {
        if enabled { l.Toggle(true); l.SetColor(color, 0.08); l.SetIntensity(550.0, 0.08); l.ToggleLight(true); }
        else { l.SetIntensity(0.0, 0.05); l.ToggleLight(false); l.Toggle(false); }
        applied += 1;
    }
    let r: wref<gameLightComponent> = this.FindComponentByName(n"cb2079_underglow_r") as gameLightComponent;
    if IsDefined(r) {
        if enabled { r.Toggle(true); r.SetColor(color, 0.08); r.SetIntensity(550.0, 0.08); r.ToggleLight(true); }
        else { r.SetIntensity(0.0, 0.05); r.ToggleLight(false); r.Toggle(false); }
        applied += 1;
    }
    let f: wref<gameLightComponent> = this.FindComponentByName(n"cb2079_underglow_f") as gameLightComponent;
    if IsDefined(f) {
        if enabled { f.Toggle(true); f.SetColor(color, 0.08); f.SetIntensity(550.0, 0.08); f.ToggleLight(true); }
        else { f.SetIntensity(0.0, 0.05); f.ToggleLight(false); f.Toggle(false); }
        applied += 1;
    }
    let b: wref<gameLightComponent> = this.FindComponentByName(n"cb2079_underglow_b") as gameLightComponent;
    if IsDefined(b) {
        if enabled { b.Toggle(true); b.SetColor(color, 0.08); b.SetIntensity(550.0, 0.08); b.ToggleLight(true); }
        else { b.SetIntensity(0.0, 0.05); b.ToggleLight(false); b.Toggle(false); }
        applied += 1;
    }
    return applied;
}

@addMethod(VehicleComponent)
public func Cb2079SetNosExhaustLight(active: Bool) -> Int32 {
    let l: wref<gameLightComponent> = this.FindComponentByName(n"cb2079_nos_light") as gameLightComponent;
    if !IsDefined(l) {
        return 0;
    }
    if active {
        let c: Color;
        c.Red = Cast<Uint8>(30);
        c.Green = Cast<Uint8>(180);
        c.Blue = Cast<Uint8>(255);
        c.Alpha = Cast<Uint8>(255);
        l.Toggle(true);
        l.SetColor(c, 0.05);
        l.SetIntensity(850.0, 0.05);
        l.SetFlickerParams(0.45, 0.08, 0.0);
        l.ToggleLight(true);
    } else {
        l.SetIntensity(0.0, 0.05);
        l.ToggleLight(false);
        l.Toggle(false);
    }
    return 1;
}

@addMethod(VehicleComponent)
public func Cb2079SetNosPurgeLight(active: Bool) -> Int32 {
    let l: wref<gameLightComponent> = this.FindComponentByName(n"cb2079_nos_purge_light") as gameLightComponent;
    if !IsDefined(l) {
        return 0;
    }
    if active {
        let c: Color;
        c.Red = Cast<Uint8>(140);
        c.Green = Cast<Uint8>(235);
        c.Blue = Cast<Uint8>(255);
        c.Alpha = Cast<Uint8>(255);
        l.Toggle(true);
        l.SetColor(c, 0.05);
        l.SetIntensity(750.0, 0.05);
        l.SetFlickerParams(0.35, 0.06, 0.0);
        l.ToggleLight(true);
    } else {
        l.SetIntensity(0.0, 0.05);
        l.ToggleLight(false);
        l.Toggle(false);
    }
    return 1;
}

@addMethod(VehicleComponent)
public func Cb2079SetXmasGlowLight(active: Bool, color: Color, intensity: Float) -> Int32 {
    let l: wref<gameLightComponent> = this.FindComponentByName(n"cb2079_xmas_light") as gameLightComponent;
    if !IsDefined(l) {
        return 0;
    }
    if active && intensity > 0.5 {
        l.Toggle(true);
        l.SetColor(color, 0.04);
        l.SetIntensity(intensity, 0.04);
        l.ToggleLight(true);
    } else {
        l.SetIntensity(0.0, 0.04);
        l.ToggleLight(false);
        l.Toggle(false);
    }
    return 1;
}

@addMethod(VehicleComponent)
public func Cb2079EnforceIdleCustomLightsOff(ugActive: Bool, nosActive: Bool, purgeActive: Bool) -> Void {
    if !ugActive {
        let blackCol: Color;
        this.Cb2079ApplyUnderglow(blackCol, false);
    }
    if !nosActive {
        this.Cb2079SetNosExhaustLight(false);
    }
    if !purgeActive {
        this.Cb2079SetNosPurgeLight(false);
    }
}

// Real Patch 2.51 CrystalCoat/TwinTone generic RGB application on VehicleComponent
@addMethod(VehicleComponent)
public func Cb2079ApplyGenericPaint(primary: Color, secondary: Color, stockDecalsOn: Bool) -> Bool {
    if !IsDefined(this.m_customizationComponent) {
        return false;
    }
    let veh: ref<VehicleObject> = this.GetVehicle();
    if !IsDefined(veh) {
        return false;
    }
    let record: wref<Vehicle_Record> = TweakDBInterface.GetVehicleRecord(veh.GetRecordID());
    if !IsDefined(record) {
        return false;
    }
    let packedA: Float = this.PackColorForEffect(Color.ToLinear(primary));
    let packedB: Float = this.PackColorForEffect(Color.ToLinear(secondary));
    this.m_customizationComponent.SetDefaultDecalsEnabled(stockDecalsOn);
    this.m_customizationComponent.SetupGenericCustomization(
        record.ExcludedComponentsGeneric(),
        record.GenericCustomizationMask(),
        packedA,
        packedB,
        true,
        record.CustomizeCarRims()
    );
    let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
    if IsDefined(ps) {
        ps.SetVehicleVisualCustomizationActive(true);
    }
    return true;
}

@addMethod(VehicleComponent)
public func Cb2079SetStockDecalsEnabled(enabled: Bool) -> Bool {
    if !IsDefined(this.m_customizationComponent) {
        return false;
    }
    this.m_customizationComponent.SetDefaultDecalsEnabled(enabled);
    return true;
}

@addMethod(VehicleComponent)
private func Cb2079QuatMul(a: Quaternion, b: Quaternion) -> Quaternion {
    let q: Quaternion;
    q.r = a.r * b.r - a.i * b.i - a.j * b.j - a.k * b.k;
    q.i = a.r * b.i + a.i * b.r + a.j * b.k - a.k * b.j;
    q.j = a.r * b.j - a.i * b.k + a.j * b.r + a.k * b.i;
    q.k = a.r * b.k + a.i * b.j - a.j * b.i + a.k * b.r;
    return q;
}

@addMethod(VehicleComponent)
private func Cb2079DecalCompName(style: Int32, sizeIdx: Int32) -> CName {
    let szTag: String = "md";
    if sizeIdx == 1 {
        szTag = "sm";
    } else if sizeIdx == 2 {
        szTag = "lg";
    }
    return StringToName("cb2079_decal_" + IntToString(style) + "_" + szTag);
}

@addMethod(VehicleComponent)
public func Cb2079GetActiveDecalLocalPos(style: Int32, sizeIdx: Int32) -> Vector4 {
    let zero: Vector4;
    if style < 1 || style > 4 {
        return zero;
    }
    let comp: wref<IPlacedComponent> = this.FindComponentByName(this.Cb2079DecalCompName(style, sizeIdx)) as IPlacedComponent;
    if IsDefined(comp) {
        return comp.GetLocalPosition();
    }
    return zero;
}

@addMethod(VehicleComponent)
public func Cb2079ApplyDecals(slot: Int32, style: Int32, sizeIdx: Int32, zone: Int32, uStep: Int32, vStep: Int32, nStep: Int32, rotStep: Int32) -> Int32 {
    if slot < 1 || slot > 4 {
        return 0;
    }
    let activeName: CName = n"";
    if style >= 1 && style <= 4 {
        activeName = this.Cb2079DecalCompName(style, Clamp(sizeIdx, 0, 2));
    }

    let toggled: Int32 = 0;
    let activeComp: wref<IPlacedComponent>;
    let st: Int32 = 1;
    while st <= 4 {
        let sz: Int32 = 0;
        while sz <= 2 {
            let cn: CName = this.Cb2079DecalCompName(st, sz);
            let comp: wref<IPlacedComponent> = this.FindComponentByName(cn) as IPlacedComponent;
            if IsDefined(comp) {
                if Equals(cn, activeName) {
                    activeComp = comp;
                } else {
                    comp.Toggle(false);
                }
                toggled += 1;
            }
            sz += 1;
        }
        st += 1;
    }

    if !IsDefined(activeComp) {
        return toggled;
    }

    // BVH-solved 3D panel-tangent anchor frames per beater (slots 1..4) & zone (0..3)
    let clampedZone: Int32 = Clamp(zone, 0, 3);
    let f: Cb2079DecalPanelFrame = Edgerunners2079ChassisMetrics.GetBeaterDecalFrame(slot, clampedZone);
    let uLim: Int32 = Max(1, f.uLim);
    let vLim: Int32 = Max(1, f.vLim);
    let uMeters: Float = Cast<Float>(Clamp(uStep, -uLim, uLim)) * 0.04;
    let vMeters: Float = Cast<Float>(Clamp(vStep, -vLim, vLim)) * 0.04;
    let nMeters: Float = 0.0035 + Cast<Float>(Clamp(nStep, -2, 4)) * 0.0015;

    let pos: Vector4;
    let qAlign: Quaternion;
    qAlign.r = 1.0;

    if clampedZone == 0 || clampedZone == 1 {
        // HOOD or ROOF: sloped by BVH-solved pitchDeg around X
        let pRad: Float = Deg2Rad(f.pitchDeg);
        let cp: Float = CosF(pRad);
        let sp: Float = SinF(pRad);
        pos.X = f.ax + uMeters;
        pos.Y = f.ay + vMeters * cp - nMeters * sp;
        pos.Z = f.az + vMeters * sp + nMeters * cp;
        let hp: Float = pRad * 0.5;
        qAlign.i = SinF(hp);
        qAlign.j = 0.0;
        qAlign.k = 0.0;
        qAlign.r = CosF(hp);
    } else if clampedZone == 2 {
        // LEFT DOOR: -X outward normal + BVH-solved tumblehome rollDeg
        let tRad: Float = Deg2Rad(f.rollDeg);
        let ct: Float = CosF(tRad);
        let st2: Float = SinF(tRad);
        pos.X = f.ax + vMeters * st2 - nMeters * ct;
        pos.Y = f.ay - uMeters;
        pos.Z = f.az + vMeters * ct + nMeters * st2;
        let qz: Quaternion;
        qz.k = -0.70710678;
        qz.r = 0.70710678;
        let qx: Quaternion;
        qx.i = 0.70710678;
        qx.r = 0.70710678;
        let qBaseL: Quaternion = this.Cb2079QuatMul(qz, qx);
        let qTumbleL: Quaternion;
        let htL: Float = -tRad * 0.5;
        qTumbleL.i = SinF(htL);
        qTumbleL.r = CosF(htL);
        qAlign = this.Cb2079QuatMul(qBaseL, qTumbleL);
    } else {
        // RIGHT DOOR: +X outward normal + BVH-solved tumblehome rollDeg
        let tRadR: Float = Deg2Rad(f.rollDeg);
        let ctR: Float = CosF(tRadR);
        let stR: Float = SinF(tRadR);
        pos.X = f.ax - vMeters * stR + nMeters * ctR;
        pos.Y = f.ay + uMeters;
        pos.Z = f.az + vMeters * ctR + nMeters * stR;
        let qz2: Quaternion;
        qz2.k = 0.70710678;
        qz2.r = 0.70710678;
        let qx2: Quaternion;
        qx2.i = 0.70710678;
        qx2.r = 0.70710678;
        let qBaseR: Quaternion = this.Cb2079QuatMul(qz2, qx2);
        let qTumbleR: Quaternion;
        let htR: Float = -tRadR * 0.5;
        qTumbleR.i = SinF(htR);
        qTumbleR.r = CosF(htR);
        qAlign = this.Cb2079QuatMul(qBaseR, qTumbleR);
    }
    pos.W = 1.0;

    let spinRad: Float = Deg2Rad(Cast<Float>(Clamp(rotStep, -12, 12)) * 15.0);
    let hs: Float = spinRad * 0.5;
    let qSpin: Quaternion;
    qSpin.k = SinF(hs);
    qSpin.r = CosF(hs);

    let qFinal: Quaternion = this.Cb2079QuatMul(qAlign, qSpin);
    activeComp.SetLocalTransform(pos, qFinal);
    activeComp.Toggle(true);
    return toggled;
}

@addMethod(VehicleComponent)
public func Cb2079ToggleCompByName(compName: CName, enabled: Bool) -> Int32 {
    let comp: wref<IComponent> = this.FindComponentByName(compName);
    if IsDefined(comp) {
        // WS1 Patch 2.51 guard: skip redundant Toggle(true)/TemporaryHide(false) when ALREADY enabled
        // (calling TemporaryHide(false) on already-enabled vanilla wheels during initial attach breaks their render proxy).
        // When hiding (!enabled), ALWAYS invoke Toggle(false)/TemporaryHide(true) even if IsEnabled() transiently
        // reports false mid-stream/teleport so stock wheels never pop back on behind custom rims!
        if !enabled || !comp.IsEnabled() {
            comp.Toggle(enabled);
            let vis: wref<IVisualComponent> = comp as IVisualComponent;
            if IsDefined(vis) {
                vis.TemporaryHide(!enabled);
            }
            let phys: wref<PhysicalMeshComponent> = comp as PhysicalMeshComponent;
            if IsDefined(phys) {
                phys.ToggleCollision(enabled);
            }
        }
        return 1;
    }
    return 0;
}

@addMethod(VehicleComponent)
public func Cb2079ApplyWheelSize(slot: Int32, wheelSize: Int32) -> Int32 {
    return this.Cb2079ApplyWheelAndSidewall(slot, wheelSize, 0);
}

@addMethod(VehicleComponent)
public func Cb2079ApplyWheelAndSidewall(slot: Int32, wheelSize: Int32, tireSidewall: Int32) -> Int32 {
    return this.Cb2079ApplyWheelAndSidewall(slot, wheelSize, tireSidewall, 0);
}

@addMethod(VehicleComponent)
public func Cb2079HasUnderglowHardware() -> Bool {
    if IsDefined(this.FindComponentByName(n"cb2079_underglow_l") as gameLightComponent) { return true; }
    if IsDefined(this.FindComponentByName(n"cb2079_underglow_r") as gameLightComponent) { return true; }
    if IsDefined(this.FindComponentByName(n"cb2079_underglow_f") as gameLightComponent) { return true; }
    if IsDefined(this.FindComponentByName(n"cb2079_underglow_b") as gameLightComponent) { return true; }
    return false;
}

@addMethod(VehicleComponent)
public func Cb2079HasCustomWheelHardware() -> Bool {
    return this.Cb2079HasAxleComp("cb2079_rim_1_std_", false) || this.Cb2079HasAxleComp("cb2079_rim_1_std_", true);
}

@addMethod(VehicleComponent)
public func Cb2079HasStockWheelOrTireOnAxle(isRear: Bool) -> Bool {
    let rims: array<CName> = isRear ? Edgerunners2079StockWheelCatalog.GetVanillaRearRimNames() : Edgerunners2079StockWheelCatalog.GetVanillaFrontRimNames();
    let i: Int32 = 0;
    while i < ArraySize(rims) {
        if IsDefined(this.FindComponentByName(rims[i]) as MeshComponent) {
            return true;
        }
        i += 1;
    }
    let tires: array<CName> = isRear ? Edgerunners2079StockWheelCatalog.GetVanillaRearTireAndShadowNames() : Edgerunners2079StockWheelCatalog.GetVanillaFrontTireAndShadowNames();
    let j: Int32 = 0;
    while j < ArraySize(tires) {
        if IsDefined(this.FindComponentByName(tires[j]) as MeshComponent) {
            return true;
        }
        j += 1;
    }
    return false;
}

@addMethod(VehicleComponent)
public func Cb2079HasWheelSizeHardwareForAxle(isRear: Bool) -> Bool {
    if this.Cb2079HasAxleComp("cb2079_rim_1_std_", isRear) { return true; }
    if this.Cb2079HasAxleComp("cb2079_wheel_sm_", isRear) { return true; }
    if this.Cb2079HasAxleComp("cb2079_wheel_lg_", isRear) { return true; }
    return this.Cb2079HasStockWheelOrTireOnAxle(isRear);
}

@addMethod(VehicleComponent)
public func Cb2079HasWheelSizeHardware() -> Bool {
    return this.Cb2079HasWheelSizeHardwareForAxle(false) || this.Cb2079HasWheelSizeHardwareForAxle(true);
}

@addMethod(VehicleComponent)
public func Cb2079InvalidateScaleBaseCache() -> Void {
    this.m_cb2079BaseScaleApp = n"";
    ArrayClear(this.m_cb2079BaseScaleNames);
    ArrayClear(this.m_cb2079BaseScaleVals);
    ArrayClear(this.m_cb2079PendingScaleComps);
    ArrayClear(this.m_cb2079TempHiddenComps);
    this.m_cb2079ScaleRefreshGen += 1;
}

@addMethod(VehicleComponent)
private func Cb2079GetOrCacheBaseScale(compName: CName, mesh: ref<MeshComponent>) -> Vector3 {
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) {
        let curApp: CName = veh.GetCurrentAppearanceName();
        if NotEquals(this.m_cb2079BaseScaleApp, curApp) {
            ArrayClear(this.m_cb2079BaseScaleNames);
            ArrayClear(this.m_cb2079BaseScaleVals);
            this.m_cb2079BaseScaleApp = curApp;
        }
    }
    let i: Int32 = 0;
    let n: Int32 = ArraySize(this.m_cb2079BaseScaleNames);
    while i < n {
        if Equals(this.m_cb2079BaseScaleNames[i], compName) {
            return this.m_cb2079BaseScaleVals[i];
        }
        i += 1;
    }
    let raw: Vector3 = mesh.visualScale;
    if AbsF(raw.X) < 0.0001 && AbsF(raw.Y) < 0.0001 && AbsF(raw.Z) < 0.0001 {
        raw.X = 1.0;
        raw.Y = 1.0;
        raw.Z = 1.0;
    }
    ArrayPush(this.m_cb2079BaseScaleNames, compName);
    ArrayPush(this.m_cb2079BaseScaleVals, raw);
    return raw;
}

@addMethod(VehicleComponent)
public func Cb2079SetCompScaleAndToggle(compName: CName, enabled: Bool, wsMul: Float) -> Int32 {
    return this.Cb2079SetCompScaleAndToggleEx(compName, enabled, wsMul, false);
}

@addMethod(VehicleComponent)
public func Cb2079SetCompScaleAndToggleEx(compName: CName, enabled: Bool, wsMul: Float, isVanillaStock: Bool) -> Int32 {
    let comp: wref<IComponent> = this.FindComponentByName(compName);
    if !IsDefined(comp) {
        return 0;
    }
    if !enabled {
        ArrayRemove(this.m_cb2079PendingScaleComps, compName);
        if !ArrayContains(this.m_cb2079TempHiddenComps, compName) {
            ArrayPush(this.m_cb2079TempHiddenComps, compName);
        }
        return this.Cb2079ToggleCompByName(compName, false);
    }
    let wasTempHidden: Bool = ArrayContains(this.m_cb2079TempHiddenComps, compName);
    let mesh: ref<MeshComponent> = comp as MeshComponent;
    if !IsDefined(mesh) {
        ArrayRemove(this.m_cb2079PendingScaleComps, compName);
        if wasTempHidden {
            ArrayRemove(this.m_cb2079TempHiddenComps, compName);
            return this.Cb2079ToggleCompByName(compName, true);
        }
        if !isVanillaStock {
            return this.Cb2079ToggleCompByName(compName, true);
        }
        return 1;
    }
    let baseVs: Vector3 = this.Cb2079GetOrCacheBaseScale(compName, mesh);
    let targetVs: Vector3;
    targetVs.X = baseVs.X;
    targetVs.Y = baseVs.Y * wsMul;
    targetVs.Z = baseVs.Z * wsMul;
    let curVs: Vector3 = mesh.visualScale;
    let scaleChanged: Bool = AbsF(curVs.X - targetVs.X) > 0.0005
        || AbsF(curVs.Y - targetVs.Y) > 0.0005
        || AbsF(curVs.Z - targetVs.Z) > 0.0005;
    let wasPending: Bool = ArrayContains(this.m_cb2079PendingScaleComps, compName);
    let wasEnabled: Bool = comp.IsEnabled();
    if wasPending {
        mesh.visualScale = targetVs;
        return 1;
    }
    // Patch 2.51 Stock-Wheel Invisibility Guard:
    // NEVER call TemporaryHide(false) or ToggleCollision(true) on a vanilla stock wheel/tire that
    // we did not previously hide (e.g., an untouched rear axle in unlinked mode while still streaming in!).
    if isVanillaStock && !wasTempHidden {
        if !scaleChanged {
            return 1;
        }
        // Stock wheel/tire needs scaling: Step 0 proven Toggle(false)->visualScale->1-tick Toggle(true) (ZERO TemporaryHide!)
        if wasEnabled {
            comp.Toggle(false);
            mesh.visualScale = targetVs;
            ArrayPush(this.m_cb2079PendingScaleComps, compName);
        } else {
            mesh.visualScale = targetVs;
            comp.Toggle(true);
        }
        return 1;
    }
    if !wasEnabled || wasTempHidden {
        if wasTempHidden {
            ArrayRemove(this.m_cb2079TempHiddenComps, compName);
        }
        if scaleChanged {
            mesh.visualScale = targetVs;
        }
        // Use Toggle(true) + TemporaryHide(false) + ToggleCollision(true) when restoring a comp we explicitly hid,
        // or enabling a custom cb2079_* mesh for the first time.
        comp.Toggle(true);
        let vis: wref<IVisualComponent> = comp as IVisualComponent;
        if IsDefined(vis) {
            vis.TemporaryHide(false);
        }
        let phys: wref<PhysicalMeshComponent> = comp as PhysicalMeshComponent;
        if IsDefined(phys) {
            phys.ToggleCollision(true);
        }
        return 1;
    }
    if scaleChanged {
        // Step 0 proven Patch 2.51 Path A1: across-frame Toggle(false)->visualScale->Toggle(true)
        // rebuilds the render proxy on BOTH entMeshComponent and entPhysicalMeshComponent without TemporaryHide.
        comp.Toggle(false);
        mesh.visualScale = targetVs;
        ArrayPush(this.m_cb2079PendingScaleComps, compName);
    }
    return 1;
}

@addMethod(VehicleComponent)
private func Cb2079SchedulePendingScaleRefresh() -> Void {
    if ArraySize(this.m_cb2079PendingScaleComps) <= 0 {
        return;
    }
    let veh: ref<VehicleObject> = this.GetVehicle();
    if !IsDefined(veh) || !veh.IsAttached() {
        return;
    }
    this.m_cb2079ScaleRefreshGen += 1;
    let cb: ref<Cb2079ScaleRefreshCallback> = new Cb2079ScaleRefreshCallback();
    cb.vehicle = veh;
    cb.generation = this.m_cb2079ScaleRefreshGen;
    let ds: ref<DelaySystem> = GameInstance.GetDelaySystem(veh.GetGame());
    if IsDefined(ds) {
        ds.DelayCallback(cb, 0.03, false);
    }
}

@addMethod(VehicleComponent)
public func Cb2079FlushPendingScaleRefresh(gen: Int32) -> Void {
    if gen != this.m_cb2079ScaleRefreshGen {
        return;
    }
    let comps: array<CName> = this.m_cb2079PendingScaleComps;
    ArrayClear(this.m_cb2079PendingScaleComps);
    let i: Int32 = 0;
    while i < ArraySize(comps) {
        let comp: wref<IComponent> = this.FindComponentByName(comps[i]);
        if IsDefined(comp) {
            comp.Toggle(true);
        }
        i += 1;
    }
}

@addMethod(VehicleComponent)
public func Cb2079ResolveEffectiveAxleWheelCombo(
    isRear: Bool, wheelSize: Int32, tireSidewall: Int32, rimStyle: Int32, spinnerStyle: Int32
) -> Cb2079ResolvedAxleWheelCombo {
    let out: Cb2079ResolvedAxleWheelCombo;
    let ws: Int32 = Clamp(wheelSize, 0, 2);
    let sw: Int32 = Clamp(tireSidewall, 0, 3);
    let rs: Int32 = Clamp(rimStyle, 0, 8);
    let sp: Int32 = Clamp(spinnerStyle, 0, 6);

    let effSp: Int32 = sp;
    if effSp > 0 && !this.Cb2079HasSpinnerStyleForAxle(effSp, isRear) {
        effSp = 0;
    }

    // Auto-pair recessed deep-dish spinner barrel per axle when spinner overlay is active on OEM Stock rims
    let effRs: Int32 = rs;
    if effRs == 0 && effSp > 0 {
        if effSp == 2 && this.Cb2079HasAxleComp("cb2079_rim_6_std_", isRear) {
            effRs = 6;
        } else if this.Cb2079HasAxleComp("cb2079_rim_5_std_", isRear) {
            effRs = 5;
        }
    }
    if effRs >= 1 && !this.Cb2079HasAxleComp("cb2079_rim_" + IntToString(effRs) + "_std_", isRear) {
        effRs = 0;
    }

    let effSw: Int32 = sw;
    if effSw >= 1 {
        let swCheckTag: String = effSw == 1 ? "thin" : (effSw == 2 ? "thick" : "knob");
        if !this.Cb2079HasAxleComp("cb2079_tsw_" + swCheckTag + "_std_", isRear) {
            effSw = 0;
        }
    }

    // Path A1 Universal Wheel Size: runtime visualScale works across OEM stock, custom rims, sidewalls & spinners!
    let hasWheel: Bool = effRs >= 1 || effSw >= 1 || this.Cb2079HasStockWheelOrTireOnAxle(isRear);
    let effWs: Int32 = hasWheel ? ws : 0;

    out.effWs = effWs;
    out.effSw = effSw;
    out.effRs = effRs;
    out.effSp = effSp;
    out.wsMul = effWs == 1 ? 0.85 : (effWs == 2 ? 1.12 : 1.0);
    out.hasWheelOnAxle = hasWheel;
    return out;
}

@addField(VehicleComponent)
public let m_cb2079SplitterBaseCached: Bool;

@addField(VehicleComponent)
public let m_cb2079SplitterBasePos: Vector4;

@addField(VehicleComponent)
public let m_cb2079LipBaseCached: Bool;

@addField(VehicleComponent)
public let m_cb2079LipBasePos: Vector4;

@addField(VehicleComponent)
public let m_cb2079StackBaseCached: Bool;

@addField(VehicleComponent)
public let m_cb2079StackBasePos: Vector4;

@addField(VehicleComponent)
public let m_cb2079TailBaseCached: Bool;

@addField(VehicleComponent)
public let m_cb2079TailBasePos: Vector4;

@addField(VehicleComponent)
public let m_cb2079CordBaseCached: Bool;

@addField(VehicleComponent)
public let m_cb2079CordBasePos: Vector4;

@addField(VehicleComponent)
public let m_cb2079ActiveTailBasePos: Vector4;

@addField(VehicleComponent)
public let m_cb2079ActiveDoubleWingZ: Float;

@addMethod(VehicleComponent)
public func Cb2079HasAeroHardware() -> Bool {
    return IsDefined(this.FindComponentByName(n"cb2079_splitter_1") as IPlacedComponent)
        || IsDefined(this.FindComponentByName(n"cb2079_spoiler_1") as IPlacedComponent);
}

@addMethod(VehicleComponent)
public func Cb2079InvalidateAeroBaseCache() -> Void {
    this.m_cb2079SplitterBaseCached = false;
    this.m_cb2079LipBaseCached = false;
    this.m_cb2079StackBaseCached = false;
    this.m_cb2079TailBaseCached = false;
    this.m_cb2079CordBaseCached = false;
}

@addMethod(VehicleComponent)
public func Cb2079CacheAeroBaseTransforms() -> Void {
    if !this.m_cb2079SplitterBaseCached {
        let spComp: wref<IPlacedComponent> = this.FindComponentByName(n"cb2079_splitter_2") as IPlacedComponent;
        if !IsDefined(spComp) {
            spComp = this.FindComponentByName(n"cb2079_splitter_1") as IPlacedComponent;
        }
        if IsDefined(spComp) {
            this.m_cb2079SplitterBasePos = spComp.GetLocalPosition();
            this.m_cb2079SplitterBaseCached = true;
        }
    }
    if !this.m_cb2079LipBaseCached {
        let lipComp: wref<IPlacedComponent> = this.FindComponentByName(n"cb2079_spoiler_6") as IPlacedComponent;
        if !IsDefined(lipComp) {
            lipComp = this.FindComponentByName(n"cb2079_spoiler_1") as IPlacedComponent;
        }
        if IsDefined(lipComp) {
            this.m_cb2079LipBasePos = lipComp.GetLocalPosition();
            this.m_cb2079LipBaseCached = true;
        }
    }
    if !this.m_cb2079StackBaseCached {
        let sleeve: wref<IPlacedComponent> = this.FindComponentByName(n"cb2079_stack_sleeve") as IPlacedComponent;
        if !IsDefined(sleeve) {
            sleeve = this.FindComponentByName(n"cb2079_spoiler_2") as IPlacedComponent;
        }
        if IsDefined(sleeve) {
            this.m_cb2079StackBasePos = sleeve.GetLocalPosition();
            this.m_cb2079StackBaseCached = true;
        }
    }
    if !this.m_cb2079TailBaseCached {
        let tail1: wref<IPlacedComponent> = this.FindComponentByName(n"cb2079_xmas_tail_1") as IPlacedComponent;
        if IsDefined(tail1) {
            this.m_cb2079TailBasePos = tail1.GetLocalPosition();
            this.m_cb2079ActiveTailBasePos = this.m_cb2079TailBasePos;
            this.m_cb2079TailBaseCached = true;
        }
    }
    if !this.m_cb2079CordBaseCached {
        let cord: wref<IPlacedComponent> = this.FindComponentByName(n"cb2079_xmas_cord") as IPlacedComponent;
        if IsDefined(cord) {
            this.m_cb2079CordBasePos = cord.GetLocalPosition();
            this.m_cb2079CordBaseCached = true;
        }
    }
}

@addMethod(VehicleComponent)
private func Cb2079SetCompLocalPos(compName: CName, pos: Vector4) -> Void {
    let comp: wref<IPlacedComponent> = this.FindComponentByName(compName) as IPlacedComponent;
    if IsDefined(comp) {
        comp.SetLocalPosition(pos);
    }
}

@addMethod(VehicleComponent)
private func Cb2079SetCompLocalPosPitchX(compName: CName, pos: Vector4, pitchDeg: Float) -> Void {
    let comp: wref<IPlacedComponent> = this.FindComponentByName(compName) as IPlacedComponent;
    if IsDefined(comp) {
        let h: Float = Deg2Rad(pitchDeg) * 0.5;
        let q: Quaternion;
        q.i = SinF(h);
        q.j = 0.0;
        q.k = 0.0;
        q.r = CosF(h);
        comp.SetLocalTransform(pos, q);
    }
}

@addMethod(VehicleComponent)
public func Cb2079HasHeroFestiveWrap() -> Bool {
    return IsDefined(this.FindComponentByName(n"cb2079_xmas_hero_wrap") as IPlacedComponent);
}

@addMethod(VehicleComponent)
public func Cb2079ApplyAeroParts(splitterIdx: Int32, spoilerIdx: Int32) -> Int32 {
    return this.Cb2079ApplyAeroPartsEx(splitterIdx, spoilerIdx, false, false, false, false, 0, 45, true, false);
}

@addMethod(VehicleComponent)
public func Cb2079ApplyAeroPartsEx(
    splitterIdx: Int32,
    spoilerIdx: Int32,
    frontWelded: Bool,
    frontXmas: Bool,
    rearWelded: Bool,
    rearXmas: Bool,
    doubleWingStyle: Int32,
    doubleWingHeightCm: Int32,
    xmasPhaseBOn: Bool,
    evenMoreFestive: Bool
) -> Int32 {
    this.Cb2079CacheAeroBaseTransforms();
    let sp: Int32 = Clamp(splitterIdx, 0, 7);
    let sl: Int32 = Clamp(spoilerIdx, 0, 9);
    let dw: Int32 = Clamp(doubleWingStyle, 0, 5);
    let hCm: Int32 = Clamp(doubleWingHeightCm, 20, 100);
    let count: Int32 = 0;

    let veh: ref<VehicleObject> = this.GetVehicle();
    let metric: Cb2079ChassisMetric = Edgerunners2079ChassisMetrics.GetForVehicle(veh);
    let fSY: Float = metric.frontScaleY > 0.1 ? metric.frontScaleY : 1.0;
    let rSY: Float = metric.rearScaleY > 0.1 ? metric.rearScaleY : 1.0;
    let rSZ: Float = metric.rearScaleZ > 0.1 ? metric.rearScaleZ : 1.0;

    let i: Int32 = 1;
    while i <= 7 {
        count += this.Cb2079ToggleCompByName(StringToName("cb2079_splitter_" + IntToString(i)), sp == i);
        i += 1;
    }
    let j: Int32 = 1;
    while j <= 9 {
        count += this.Cb2079ToggleCompByName(StringToName("cb2079_spoiler_" + IntToString(j)), sl == j);
        j += 1;
    }

    // Telescoping Double Rear Wing Stack (+20..+100 cm, styles 1..5 incl. #5 Guardrail Wing)
    let hMeters: Float = Cast<Float>(hCm) * 0.01;
    let sleeveOff: Float = ClampF(0.48 * hMeters, 0.10, 0.46);
    let spBase: Vector4 = this.m_cb2079SplitterBasePos;
    let lipBase: Vector4 = this.m_cb2079LipBasePos;
    let basePos: Vector4 = this.m_cb2079StackBasePos;

    if this.m_cb2079StackBaseCached {
        let sPos: Vector4;
        sPos.X = basePos.X;
        sPos.Y = basePos.Y;
        sPos.Z = basePos.Z + sleeveOff;
        sPos.W = 1.0;
        this.Cb2079SetCompLocalPos(n"cb2079_stack_sleeve", sPos);
    }
    count += this.Cb2079ToggleCompByName(n"cb2079_stack_sleeve", dw > 0);

    let wIdx: Int32 = 1;
    while wIdx <= 5 {
        let wName: CName = StringToName("cb2079_stack_wing_" + IntToString(wIdx));
        if this.m_cb2079StackBaseCached {
            let wPos: Vector4;
            wPos.X = basePos.X;
            wPos.Y = basePos.Y;
            wPos.Z = basePos.Z + hMeters;
            wPos.W = 1.0;
            this.Cb2079SetCompLocalPos(wName, wPos);
        }
        count += this.Cb2079ToggleCompByName(wName, dw == wIdx);
        wIdx += 1;
    }
    this.m_cb2079ActiveDoubleWingZ = dw > 0 ? (basePos.Z + hMeters) : 0.0;

    // Detect budget-gated TIER-1o dedicated guardrail & CLK overlay hardware
    let hasRailFrontHw: Bool = IsDefined(this.FindComponentByName(n"cb2079_weld_rail_f") as IPlacedComponent);
    let hasRailRearHw: Bool = IsDefined(this.FindComponentByName(n"cb2079_weld_rail_r") as IPlacedComponent);
    let hasClkXmasHw: Bool = IsDefined(this.FindComponentByName(n"cb2079_xmas_clk_a") as IPlacedComponent);

    // Front overlays: sp 1..4 (std), sp 5 (guardrail), sp 6..7 (V-plow)
    let hasFrontStd: Bool = (sp >= 1 && sp <= 4) || (sp == 5 && !hasRailFrontHw);
    let hasFrontRail: Bool = (sp == 5) && hasRailFrontHw;
    let hasFrontPlow: Bool = (sp == 6 || sp == 7);

    if this.m_cb2079SplitterBaseCached && hasFrontStd {
        let fxDy: Float = 0.0;
        if sp == 1 { fxDy = -0.12; }
        else if sp == 3 { fxDy = -0.03; }
        else if sp == 4 { fxDy = 0.04; }
        let fxPos: Vector4;
        fxPos.X = spBase.X;
        fxPos.Y = spBase.Y + fxDy * fSY;
        fxPos.Z = spBase.Z;
        fxPos.W = 1.0;
        this.Cb2079SetCompLocalPos(n"cb2079_xmas_front_a", fxPos);
        this.Cb2079SetCompLocalPos(n"cb2079_xmas_front_b", fxPos);
    }

    // Rear overlays: exact airfoil/W-beam local-transform coupling across spoilers 1..9 & stacked wings 1..5
    let isRearLipStd: Bool = (sl == 1 || sl == 6);
    let isRearWingStd: Bool = (sl >= 2 && sl <= 5);
    let isRearClkPrimary: Bool = (sl == 7);
    let isRearRailPrimary: Bool = (sl == 8 || sl == 9);
    let hasRearAny: Bool = (sl > 0 || dw > 0);

    // Lip overlays (sl 1, 6; fallback sl 9 only if TIER-1o rail hw absent)
    let useLipOverlay: Bool = isRearLipStd || (sl == 9 && !hasRailRearHw);
    if this.m_cb2079LipBaseCached && useLipOverlay {
        let lxDy: Float = (sl == 1) ? -0.015 : 0.0;
        let lxDz: Float = (sl == 1) ? -0.028 : 0.0;
        let lxPos: Vector4;
        lxPos.X = lipBase.X;
        lxPos.Y = lipBase.Y + lxDy * rSY;
        lxPos.Z = lipBase.Z + lxDz * rSZ;
        lxPos.W = 1.0;
        this.Cb2079SetCompLocalPos(n"cb2079_xmas_lip_a", lxPos);
        this.Cb2079SetCompLocalPos(n"cb2079_xmas_lip_b", lxPos);
    }

    // Standard wing overlays (sl 2..5, or stacked dw 1..3 when primary is not a standard wing, or sl 8/7 fallback if TIER-1o absent)
    let wingTargetPrimary: Bool = isRearWingStd || (sl == 8 && !hasRailRearHw) || (sl == 7 && !hasClkXmasHw);
    let wingTargetStack: Bool = !isRearWingStd && (dw >= 1 && dw <= 3);
    let wingWeldOn: Bool = rearWelded && (isRearWingStd || (!isRearWingStd && dw >= 1 && dw <= 3) || (sl == 8 && !hasRailRearHw) || (dw == 5 && !hasRailRearHw && sl == 0));
    let wingXmasOn: Bool = rearXmas && (wingTargetPrimary || wingTargetStack || (dw == 4 && !hasClkXmasHw) || (dw == 5 && !hasRailRearHw && sl == 0));

    if this.m_cb2079StackBaseCached && (wingWeldOn || wingXmasOn) {
        let wOffY: Float = -0.10;
        let wOffZ: Float = 0.280;
        let wAddH: Float = 0.0;
        if isRearWingStd {
            if sl == 2 { wOffY = -0.08; wOffZ = 0.145; }
            else if sl == 3 { wOffY = -0.10; wOffZ = 0.340; }
            else if sl == 4 { wOffY = -0.08; wOffZ = 0.400; }
            else { wOffY = -0.10; wOffZ = 0.280; }
        } else if dw >= 1 && dw <= 3 {
            wOffY = (dw == 2) ? -0.08 : -0.10;
            wOffZ = 0.260;
            wAddH = hMeters;
        } else if sl == 8 {
            wOffY = -0.10; wOffZ = 0.290;
        } else if sl == 7 {
            wOffY = -0.16; wOffZ = 0.245;
        } else if dw == 4 || dw == 5 {
            wOffY = (dw == 4) ? -0.16 : -0.10;
            wOffZ = 0.260;
            wAddH = hMeters;
        }
        let wwPos: Vector4;
        wwPos.X = basePos.X;
        wwPos.Y = basePos.Y + wOffY * rSY;
        wwPos.Z = basePos.Z + wOffZ * rSZ + wAddH;
        wwPos.W = 1.0;
        this.Cb2079SetCompLocalPos(n"cb2079_weld_rear_wing", wwPos);
        this.Cb2079SetCompLocalPos(n"cb2079_xmas_wing_a", wwPos);
        this.Cb2079SetCompLocalPos(n"cb2079_xmas_wing_b", wwPos);
    }

    // CLK GTR overlays (sl 7 or stacked dw 4): authored at airfoil-local (Y=-0.16, Z=0)
    let clkActive: Bool = isRearClkPrimary || dw == 4;
    let clkWeldOn: Bool = rearWelded && clkActive;
    let clkXmasOn: Bool = rearXmas && clkActive && hasClkXmasHw;
    if this.m_cb2079StackBaseCached && (clkWeldOn || clkXmasOn) {
        let clkPos: Vector4;
        clkPos.X = basePos.X;
        clkPos.Y = basePos.Y;
        clkPos.Z = basePos.Z + (dw == 4 && !isRearClkPrimary ? (0.260 * rSZ + hMeters) : (0.245 * rSZ));
        clkPos.W = 1.0;
        this.Cb2079SetCompLocalPos(n"cb2079_weld_rear_clk", clkPos);
        this.Cb2079SetCompLocalPos(n"cb2079_xmas_clk_a", clkPos);
        this.Cb2079SetCompLocalPos(n"cb2079_xmas_clk_b", clkPos);
    }

    // TIER-1o Dedicated Rear Guardrail overlays (sl 8, sl 9, or stacked dw 5): unpitched W-beam local (0,0) rotated via Rx(pitchDeg)
    let railRearActive: Bool = hasRailRearHw && (isRearRailPrimary || dw == 5);
    let railRearWeldOn: Bool = rearWelded && railRearActive;
    let railRearXmasOn: Bool = rearXmas && railRearActive;
    if railRearActive && this.m_cb2079StackBaseCached && this.m_cb2079LipBaseCached {
        let rrPos: Vector4;
        let rrPitch: Float = -74.0;
        if dw == 5 && !isRearRailPrimary {
            rrPos.X = basePos.X;
            rrPos.Y = basePos.Y - 0.10 * rSY;
            rrPos.Z = basePos.Z + 0.26 * rSZ + hMeters;
            rrPitch = -74.0;
        } else if sl == 9 {
            rrPos.X = lipBase.X;
            rrPos.Y = lipBase.Y - 0.068 * rSY;
            rrPos.Z = lipBase.Z + 0.115 * rSZ;
            rrPitch = -30.0;
        } else {
            rrPos.X = basePos.X;
            rrPos.Y = basePos.Y - 0.10 * rSY;
            rrPos.Z = basePos.Z + 0.29 * rSZ;
            rrPitch = -74.0;
        }
        rrPos.W = 1.0;
        this.Cb2079SetCompLocalPosPitchX(n"cb2079_weld_rail_r", rrPos, rrPitch);
        this.Cb2079SetCompLocalPosPitchX(n"cb2079_xmas_rail_r_a", rrPos, rrPitch);
        this.Cb2079SetCompLocalPosPitchX(n"cb2079_xmas_rail_r_b", rrPos, rrPitch);
    }

    // Shift non-hero generic cord & update active tail anchor to track active rear spoiler / stacked wing
    if this.m_cb2079TailBaseCached && this.m_cb2079StackBaseCached && this.m_cb2079LipBaseCached {
        let actTail: Vector4 = this.m_cb2079TailBasePos;
        if dw > 0 {
            actTail.Y = basePos.Y - 0.14 * rSY;
            actTail.Z = basePos.Z + 0.24 * rSZ + hMeters;
        } else if sl == 2 {
            actTail.Y = basePos.Y - 0.12 * rSY;
            actTail.Z = basePos.Z + 0.145 * rSZ;
        } else if sl == 3 {
            actTail.Y = basePos.Y - 0.14 * rSY;
            actTail.Z = basePos.Z + 0.340 * rSZ;
        } else if sl == 4 {
            actTail.Y = basePos.Y - 0.12 * rSY;
            actTail.Z = basePos.Z + 0.400 * rSZ;
        } else if sl == 5 {
            actTail.Y = basePos.Y - 0.14 * rSY;
            actTail.Z = basePos.Z + 0.280 * rSZ;
        } else if sl == 7 {
            actTail.Y = basePos.Y - 0.18 * rSY;
            actTail.Z = basePos.Z + 0.245 * rSZ;
        } else if sl == 8 {
            actTail.Y = basePos.Y - 0.14 * rSY;
            actTail.Z = basePos.Z + 0.290 * rSZ;
        }
        actTail.W = 1.0;
        this.m_cb2079ActiveTailBasePos = actTail;

        if !metric.hasHeroCord && this.m_cb2079CordBaseCached {
            let useWingCord: Bool = (dw > 0) || (sl >= 2 && sl <= 5) || sl == 7 || sl == 8;
            let cordPos: Vector4 = useWingCord ? basePos : this.m_cb2079CordBasePos;
            cordPos.W = 1.0;
            this.Cb2079SetCompLocalPos(n"cb2079_xmas_cord", cordPos);
        }
    }

    // Toggle all [WELDED] overlays
    count += this.Cb2079ToggleCompByName(n"cb2079_weld_front", frontWelded && hasFrontStd);
    count += this.Cb2079ToggleCompByName(n"cb2079_weld_rail_f", frontWelded && hasFrontRail);
    count += this.Cb2079ToggleCompByName(n"cb2079_weld_plow", frontWelded && hasFrontPlow);
    count += this.Cb2079ToggleCompByName(n"cb2079_weld_rear_lip", rearWelded && useLipOverlay);
    count += this.Cb2079ToggleCompByName(n"cb2079_weld_rear_wing", wingWeldOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_weld_rear_clk", clkWeldOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_weld_rail_r", railRearWeldOn);

    // Toggle all [XMAS LIGHTS] overlays (Phase A + live Phase B)
    let fXmasStdOn: Bool = frontXmas && hasFrontStd;
    let fXmasRailOn: Bool = frontXmas && hasFrontRail;
    let fXmasPlowOn: Bool = frontXmas && hasFrontPlow;
    let rXmasLipOn: Bool = rearXmas && useLipOverlay;
    let rXmasAnyOn: Bool = rearXmas && hasRearAny;
    count += this.Cb2079ToggleCompByName(n"cb2079_xmas_front_a", fXmasStdOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_xmas_front_b", fXmasStdOn && xmasPhaseBOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_xmas_rail_f_a", fXmasRailOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_xmas_rail_f_b", fXmasRailOn && xmasPhaseBOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_xmas_plow_a", fXmasPlowOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_xmas_plow_b", fXmasPlowOn && xmasPhaseBOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_xmas_lip_a", rXmasLipOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_xmas_lip_b", rXmasLipOn && xmasPhaseBOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_xmas_wing_a", wingXmasOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_xmas_wing_b", wingXmasOn && xmasPhaseBOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_xmas_clk_a", clkXmasOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_xmas_clk_b", clkXmasOn && xmasPhaseBOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_xmas_rail_r_a", railRearXmasOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_xmas_rail_r_b", railRearXmasOn && xmasPhaseBOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_xmas_cord", rXmasAnyOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_xmas_tail_1", rXmasAnyOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_xmas_tail_2", rXmasAnyOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_xmas_tail_3", rXmasAnyOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_xmas_hero_wrap", evenMoreFestive);

    if !fXmasStdOn && !fXmasRailOn && !fXmasPlowOn && !rXmasAnyOn && !evenMoreFestive {
        let blackCol: Color;
        this.Cb2079SetXmasGlowLight(false, blackCol, 0.0);
    }
    return count;
}

@addMethod(VehicleComponent)
public func Cb2079SetCompMeshAppearance(compName: CName, appName: CName, toggleCycle: Bool) -> Bool {
    let comp: wref<IPlacedComponent> = this.FindComponentByName(compName) as IPlacedComponent;
    if !IsDefined(comp) {
        return false;
    }
    let veh: ref<VehicleObject> = this.GetVehicle();
    if !IsDefined(veh) {
        return false;
    }
    let evt: ref<entAppearanceEvent> = new entAppearanceEvent();
    evt.appearanceName = appName;
    evt.componentName = compName;
    if toggleCycle {
        comp.Toggle(false);
    }
    veh.QueueEvent(evt);
    if toggleCycle {
        comp.Toggle(true);
    }
    return true;
}

@addMethod(VehicleComponent)
public func Cb2079SetStockWheelsVisibleForAxle(isRear: Bool, showRim: Bool, showTire: Bool) -> Int32 {
    return this.Cb2079SetStockWheelsVisibleForAxleScaled(isRear, showRim, showTire, 1.0);
}

@addMethod(VehicleComponent)
public func Cb2079SetStockWheelsVisibleForAxleScaled(isRear: Bool, showRim: Bool, showTire: Bool, wsMul: Float) -> Int32 {
    let count: Int32 = 0;
    let rims: array<CName> = isRear ? Edgerunners2079StockWheelCatalog.GetVanillaRearRimNames() : Edgerunners2079StockWheelCatalog.GetVanillaFrontRimNames();
    let i: Int32 = 0;
    while i < ArraySize(rims) {
        count += this.Cb2079SetCompScaleAndToggleEx(rims[i], showRim, showRim ? wsMul : 1.0, true);
        i += 1;
    }
    let tires: array<CName> = isRear ? Edgerunners2079StockWheelCatalog.GetVanillaRearTireAndShadowNames() : Edgerunners2079StockWheelCatalog.GetVanillaFrontTireAndShadowNames();
    let j: Int32 = 0;
    while j < ArraySize(tires) {
        count += this.Cb2079SetCompScaleAndToggleEx(tires[j], showTire, showTire ? wsMul : 1.0, true);
        j += 1;
    }
    return count;
}

@addMethod(VehicleComponent)
public func Cb2079SetSharedWheelCoversVisible(showCovers: Bool) -> Int32 {
    return this.Cb2079SetSharedWheelCoversVisibleScaled(showCovers, 1.0);
}

@addMethod(VehicleComponent)
public func Cb2079SetSharedWheelCoversVisibleScaled(showCovers: Bool, wsMul: Float) -> Int32 {
    let count: Int32 = 0;
    let covers: array<CName> = Edgerunners2079StockWheelCatalog.GetVanillaSharedWheelCoverNames();
    let i: Int32 = 0;
    while i < ArraySize(covers) {
        count += this.Cb2079SetCompScaleAndToggleEx(covers[i], showCovers, showCovers ? wsMul : 1.0, true);
        i += 1;
    }
    return count;
}

@addMethod(VehicleComponent)
public func Cb2079SetStockWheelsVisible(showRim: Bool, showTire: Bool) -> Int32 {
    let count: Int32 = 0;
    count += this.Cb2079SetStockWheelsVisibleForAxleScaled(false, showRim, showTire, 1.0);
    count += this.Cb2079SetStockWheelsVisibleForAxleScaled(true, showRim, showTire, 1.0);
    count += this.Cb2079SetSharedWheelCoversVisibleScaled(showRim, 1.0);
    this.Cb2079SchedulePendingScaleRefresh();
    return count;
}

@addMethod(VehicleComponent)
public func Cb2079ApplyWheelAndSidewall(slot: Int32, wheelSize: Int32, tireSidewall: Int32, rimStyle: Int32) -> Int32 {
    let spDefault: Int32 = rimStyle == 5 ? 1 : (rimStyle == 6 ? 2 : 0);
    return this.Cb2079ApplyWheelAndSidewallDual(slot, wheelSize, tireSidewall, rimStyle, spDefault, wheelSize, tireSidewall, rimStyle, spDefault);
}

@addMethod(VehicleComponent)
public func Cb2079ApplyWheelAndSidewallEx(slot: Int32, wheelSize: Int32, tireSidewall: Int32, rimStyle: Int32, spinnerStyle: Int32) -> Int32 {
    return this.Cb2079ApplyWheelAndSidewallDual(slot, wheelSize, tireSidewall, rimStyle, spinnerStyle, wheelSize, tireSidewall, rimStyle, spinnerStyle);
}

@addMethod(VehicleComponent)
public func Cb2079ApplyWheelAndSidewallDual(
    slot: Int32,
    fWheelSize: Int32, fTireSidewall: Int32, fRimStyle: Int32, fSpinnerStyle: Int32,
    rWheelSize: Int32, rTireSidewall: Int32, rRimStyle: Int32, rSpinnerStyle: Int32
) -> Int32 {
    let fCombo: Cb2079ResolvedAxleWheelCombo = this.Cb2079ResolveEffectiveAxleWheelCombo(false, fWheelSize, fTireSidewall, fRimStyle, fSpinnerStyle);
    let rCombo: Cb2079ResolvedAxleWheelCombo = this.Cb2079ResolveEffectiveAxleWheelCombo(true, rWheelSize, rTireSidewall, rRimStyle, rSpinnerStyle);
    let count: Int32 = this.Cb2079ApplyWheelAndSidewallForAxleResolved(false, fCombo);
    count += this.Cb2079ApplyWheelAndSidewallForAxleResolved(true, rCombo);
    let showCovers: Bool = (fCombo.effRs == 0) && (rCombo.effRs == 0) && (fCombo.effWs == rCombo.effWs);
    count += this.Cb2079SetSharedWheelCoversVisibleScaled(showCovers, fCombo.wsMul);
    this.Cb2079SchedulePendingScaleRefresh();
    return count;
}

@addMethod(VehicleComponent)
private func Cb2079ApplyWheelAndSidewallForAxleResolved(isRear: Bool, combo: Cb2079ResolvedAxleWheelCombo) -> Int32 {
    // Path A1 100% Orthogonal per-axle: wheelSize (0..2) x tireSidewall (0..3) x rimStyle (0..8) x spinnerStyle (0..6)
    let effRs: Int32 = combo.effRs;
    let effSw: Int32 = combo.effSw;
    let effSp: Int32 = combo.effSp;
    let wsMul: Float = combo.wsMul;
    let cL: String = isRear ? "bl" : "fl";
    let cR: String = isRear ? "br" : "fr";
    let cLB: String = isRear ? "blb" : "flb";
    let cRB: String = isRear ? "brb" : "frb";

    let stockWheelOn: Bool = (effRs == 0);
    let stockTireOn: Bool = (effSw == 0);
    let count: Int32 = 0;

    // 1. Per-axle vanilla stock rim & tire/shadow visibility + radial YZ scaling (ZERO tire_flat*)
    count += this.Cb2079SetStockWheelsVisibleForAxleScaled(isRear, stockWheelOn, stockTireOn, wsMul);

    // 2. Force legacy pre-scaled donor-cloned wheels & tires OFF across all 4 corner suffixes (zero double-scaling)
    count += this.Cb2079ToggleCompByName(StringToName("cb2079_wheel_sm_" + cL), false);
    count += this.Cb2079ToggleCompByName(StringToName("cb2079_wheel_sm_" + cR), false);
    count += this.Cb2079ToggleCompByName(StringToName("cb2079_wheel_sm_" + cLB), false);
    count += this.Cb2079ToggleCompByName(StringToName("cb2079_wheel_sm_" + cRB), false);
    count += this.Cb2079ToggleCompByName(StringToName("cb2079_tire_sm_" + cL), false);
    count += this.Cb2079ToggleCompByName(StringToName("cb2079_tire_sm_" + cR), false);
    count += this.Cb2079ToggleCompByName(StringToName("cb2079_tire_sm_" + cLB), false);
    count += this.Cb2079ToggleCompByName(StringToName("cb2079_tire_sm_" + cRB), false);
    count += this.Cb2079ToggleCompByName(StringToName("cb2079_wheel_lg_" + cL), false);
    count += this.Cb2079ToggleCompByName(StringToName("cb2079_wheel_lg_" + cR), false);
    count += this.Cb2079ToggleCompByName(StringToName("cb2079_wheel_lg_" + cLB), false);
    count += this.Cb2079ToggleCompByName(StringToName("cb2079_wheel_lg_" + cRB), false);
    count += this.Cb2079ToggleCompByName(StringToName("cb2079_tire_lg_" + cL), false);
    count += this.Cb2079ToggleCompByName(StringToName("cb2079_tire_lg_" + cR), false);
    count += this.Cb2079ToggleCompByName(StringToName("cb2079_tire_lg_" + cLB), false);
    count += this.Cb2079ToggleCompByName(StringToName("cb2079_tire_lg_" + cRB), false);

    // 3. Toggle & radially scale orthogonal Wheel Styles 1..8 (*_std_*) for this axle
    let r: Int32 = 1;
    while r <= 8 {
        let on: Bool = (effRs == r);
        let pfx: String = "cb2079_rim_" + IntToString(r) + "_std_";
        count += this.Cb2079SetCompScaleAndToggle(StringToName(pfx + cL), on, on ? wsMul : 1.0);
        count += this.Cb2079SetCompScaleAndToggle(StringToName(pfx + cR), on, on ? wsMul : 1.0);
        count += this.Cb2079SetCompScaleAndToggle(StringToName(pfx + cLB), on, on ? wsMul : 1.0);
        count += this.Cb2079SetCompScaleAndToggle(StringToName(pfx + cRB), on, on ? wsMul : 1.0);
        r += 1;
    }

    // 4. Toggle & radially scale orthogonal custom Tire Sidewalls (thin/thick/knob *_std_*), force legacy *_sm/*_lg OFF
    let sIdx: Int32 = 1;
    while sIdx <= 3 {
        let swTag: String = sIdx == 1 ? "thin" : (sIdx == 2 ? "thick" : "knob");
        let onStd: Bool = (effSw == sIdx);
        let pfxStd: String = "cb2079_tsw_" + swTag + "_std_";
        count += this.Cb2079SetCompScaleAndToggle(StringToName(pfxStd + cL), onStd, onStd ? wsMul : 1.0);
        count += this.Cb2079SetCompScaleAndToggle(StringToName(pfxStd + cR), onStd, onStd ? wsMul : 1.0);
        count += this.Cb2079SetCompScaleAndToggle(StringToName(pfxStd + cLB), onStd, onStd ? wsMul : 1.0);
        count += this.Cb2079SetCompScaleAndToggle(StringToName(pfxStd + cRB), onStd, onStd ? wsMul : 1.0);

        let pfxSm: String = "cb2079_tsw_" + swTag + "_sm_";
        count += this.Cb2079ToggleCompByName(StringToName(pfxSm + cL), false);
        count += this.Cb2079ToggleCompByName(StringToName(pfxSm + cR), false);
        count += this.Cb2079ToggleCompByName(StringToName(pfxSm + cLB), false);
        count += this.Cb2079ToggleCompByName(StringToName(pfxSm + cRB), false);

        let pfxLg: String = "cb2079_tsw_" + swTag + "_lg_";
        count += this.Cb2079ToggleCompByName(StringToName(pfxLg + cL), false);
        count += this.Cb2079ToggleCompByName(StringToName(pfxLg + cR), false);
        count += this.Cb2079ToggleCompByName(StringToName(pfxLg + cLB), false);
        count += this.Cb2079ToggleCompByName(StringToName(pfxLg + cRB), false);
        sIdx += 1;
    }

    // 5. Independent Spinner Overlay (0=OFF, 1..6) radially scaled identically to rim barrel for this axle
    let targetSpCompId: Int32 = this.Cb2079SpinnerStyleToCompId(effSp);
    let spIdx: Int32 = 1;
    while spIdx <= 6 {
        let spCompId: Int32 = this.Cb2079SpinnerStyleToCompId(spIdx);
        let spOn: Bool = (targetSpCompId == spCompId);
        let pfxSp: String = "cb2079_spinner_" + IntToString(spCompId) + "_std_";
        count += this.Cb2079SetCompScaleAndToggle(StringToName(pfxSp + cL), spOn, spOn ? wsMul : 1.0);
        count += this.Cb2079SetCompScaleAndToggle(StringToName(pfxSp + cR), spOn, spOn ? wsMul : 1.0);
        count += this.Cb2079SetCompScaleAndToggle(StringToName(pfxSp + cLB), spOn, spOn ? wsMul : 1.0);
        count += this.Cb2079SetCompScaleAndToggle(StringToName(pfxSp + cRB), spOn, spOn ? wsMul : 1.0);
        spIdx += 1;
    }
    return count;
}
