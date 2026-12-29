module Edgerunners2079

public class Cb2079ReapplyCamberCallback extends DelayCallback {
    public let vehicle: wref<VehicleObject>;
    public let slot: Int32;
    public let camberLevel: Int32;
    public let wheelOffset: Int32;
    public let underglowPreset: Int32;

    public func Call() -> Void {
        let veh: ref<VehicleObject> = this.vehicle;
        if IsDefined(veh) && veh.IsAttached() {
            let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(veh.GetGame());
            if IsDefined(garageSys) {
                if this.slot >= 0 && this.slot <= 63 {
                    garageSys.ApplyWheelSizeForSlotToVehicle(veh, this.slot);
                    garageSys.ApplyAllLightChannelsForSlot(veh, this.slot);
                    garageSys.ApplyDecalsForSlotToVehicle(veh, this.slot);
                    garageSys.ApplyAeroForVehicle(veh, this.slot);
                } else {
                    garageSys.ApplyDualStanceForVehicle(veh, -1);
                    if this.underglowPreset > 0 {
                        garageSys.ApplyLightChannelToVehicle(veh, 3, this.underglowPreset);
                    }
                }
            }
            let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
            let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
            if IsDefined(ps) && IsDefined(vc) {
                let hoodOpen: Bool = Equals(ps.GetDoorState(EVehicleDoor.hood), VehicleDoorState.Open);
                vc.Cb2079SetEcuLaptopVisible(hoodOpen);
            }
        }
    }
}

public class Cb2079SpinnerTickCallback extends DelayCallback {
    public let system: wref<Edgerunners2079GarageTuningSystem>;
    public let generation: Int32;

    public func Call() -> Void {
        let sys: ref<Edgerunners2079GarageTuningSystem> = this.system;
        if IsDefined(sys) {
            sys.OnSpinnerTick(this.generation);
        }
    }
}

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
public func Cb2079HasSpinnerStyle(style: Int32) -> Bool {
    let compId: Int32 = this.Cb2079SpinnerStyleToCompId(style);
    if compId <= 0 {
        return false;
    }
    let cn: CName = StringToName("cb2079_spinner_" + IntToString(compId) + "_std_fl");
    return IsDefined(this.FindComponentByName(cn) as IPlacedComponent);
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
        if !Equals(comp.IsEnabled(), enabled) {
            comp.Toggle(enabled);
        }
        let vis: wref<IVisualComponent> = comp as IVisualComponent;
        if IsDefined(vis) {
            vis.TemporaryHide(!enabled);
        }
        let phys: wref<PhysicalMeshComponent> = comp as PhysicalMeshComponent;
        if IsDefined(phys) {
            phys.ToggleCollision(enabled);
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
    return IsDefined(this.FindComponentByName(n"cb2079_rim_1_std_fl") as IPlacedComponent);
}

@addMethod(VehicleComponent)
public func Cb2079HasWheelSizeHardware() -> Bool {
    if IsDefined(this.FindComponentByName(n"cb2079_wheel_sm_fl") as IPlacedComponent) { return true; }
    if IsDefined(this.FindComponentByName(n"cb2079_wheel_lg_fl") as IPlacedComponent) { return true; }
    return false;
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
public func Cb2079SetStockWheelsVisible(showRim: Bool, showTire: Bool) -> Int32 {
    let count: Int32 = 0;
    let rims: array<CName> = Edgerunners2079StockWheelCatalog.GetVanillaRimNames();
    let i: Int32 = 0;
    while i < ArraySize(rims) {
        count += this.Cb2079ToggleCompByName(rims[i], showRim);
        i += 1;
    }
    let tires: array<CName> = Edgerunners2079StockWheelCatalog.GetVanillaTireAndShadowNames();
    let j: Int32 = 0;
    while j < ArraySize(tires) {
        count += this.Cb2079ToggleCompByName(tires[j], showTire);
        j += 1;
    }
    return count;
}

@addMethod(VehicleComponent)
public func Cb2079ApplyWheelAndSidewall(slot: Int32, wheelSize: Int32, tireSidewall: Int32, rimStyle: Int32) -> Int32 {
    let spDefault: Int32 = rimStyle == 5 ? 1 : (rimStyle == 6 ? 2 : 0);
    return this.Cb2079ApplyWheelAndSidewallEx(slot, wheelSize, tireSidewall, rimStyle, spDefault);
}

@addMethod(VehicleComponent)
public func Cb2079ApplyWheelAndSidewallEx(slot: Int32, wheelSize: Int32, tireSidewall: Int32, rimStyle: Int32, spinnerStyle: Int32) -> Int32 {
    // 100% Orthogonal: wheelSize (0..2) x tireSidewall (0..3) x rimStyle (0..8) x spinnerStyle (0..6)
    let ws: Int32 = Clamp(wheelSize, 0, 2);
    let sw: Int32 = Clamp(tireSidewall, 0, 3);
    let rs: Int32 = Clamp(rimStyle, 0, 8);
    let sp: Int32 = Clamp(spinnerStyle, 0, 6);
    // Auto-pair recessed deep-dish spinner barrel when spinner overlay is active on OEM Stock rims
    // so solid OEM wheel faces never occlude the spinner (restores OEM rims cleanly when sp == 0).
    let effRs: Int32 = rs;
    if effRs == 0 && sp > 0 {
        if sp == 2 && IsDefined(this.FindComponentByName(n"cb2079_rim_6_std_fl") as IPlacedComponent) {
            effRs = 6;
        } else if IsDefined(this.FindComponentByName(n"cb2079_rim_5_std_fl") as IPlacedComponent) {
            effRs = 5;
        }
    }
    // Component-existence fallbacks: high-component AllCars entities that budget-dropped TIER-1b/1w
    // gracefully keep stock wheels/tires visible instead of hiding them.
    if effRs >= 1 {
        let rimCheckName: CName = StringToName("cb2079_rim_" + IntToString(effRs) + "_std_fl");
        if !IsDefined(this.FindComponentByName(rimCheckName) as IPlacedComponent) {
            effRs = 0;
        }
    }
    let effSw: Int32 = sw;
    if effSw >= 1 {
        let swCheckTag: String = effSw == 1 ? "thin" : (effSw == 2 ? "thick" : "knob");
        let tswCheckName: CName = StringToName("cb2079_tsw_" + swCheckTag + "_std_fl");
        if !IsDefined(this.FindComponentByName(tswCheckName) as IPlacedComponent) {
            effSw = 0;
        }
    }
    let effWs: Int32 = ws;
    if effWs == 1 {
        if !IsDefined(this.FindComponentByName(n"cb2079_wheel_sm_fl") as IPlacedComponent) || !IsDefined(this.FindComponentByName(n"cb2079_tire_sm_fl") as IPlacedComponent) {
            effWs = 0;
        }
    } else if effWs == 2 {
        if !IsDefined(this.FindComponentByName(n"cb2079_wheel_lg_fl") as IPlacedComponent) || !IsDefined(this.FindComponentByName(n"cb2079_tire_lg_fl") as IPlacedComponent) {
            effWs = 0;
        }
    }
    let kitStockWheelOn: Bool = effRs == 0 && effWs == 0;
    let kitSmWheelOn: Bool = effRs == 0 && effWs == 1;
    let kitLgWheelOn: Bool = effRs == 0 && effWs == 2;
    // Bead parity: custom rims (effRs >= 1) are unified 1.00x std diameter -> pair with 1.00x stock tire when effSw == 0
    // so tire bead never gaps or clips through the rim barrel regardless of effWs!
    let stockTireOn: Bool = (effSw == 0) && (effWs == 0 || effRs >= 1);
    let smStockTireOn: Bool = (effSw == 0) && (effRs == 0) && (effWs == 1);
    let lgStockTireOn: Bool = (effSw == 0) && (effRs == 0) && (effWs == 2);
    let count: Int32 = 0;

    // 1. Universal ground-truth stock rim & tire/shadow hiding across ALL 98 cars & 4 beaters (4w & 6w _b axles)
    count += this.Cb2079SetStockWheelsVisible(kitStockWheelOn, stockTireOn);

    // 2. Toggle scaled kit wheels (Style 0) & scaled normal tires (Sidewall 0 & Style 0) across 4w & 6w (_b) axles
    count += this.Cb2079ToggleCompByName(n"cb2079_wheel_sm_fl", kitSmWheelOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_wheel_sm_fr", kitSmWheelOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_wheel_sm_bl", kitSmWheelOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_wheel_sm_br", kitSmWheelOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_wheel_sm_flb", kitSmWheelOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_wheel_sm_frb", kitSmWheelOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_wheel_sm_blb", kitSmWheelOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_wheel_sm_brb", kitSmWheelOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_tire_sm_fl", smStockTireOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_tire_sm_fr", smStockTireOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_tire_sm_bl", smStockTireOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_tire_sm_br", smStockTireOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_tire_sm_flb", smStockTireOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_tire_sm_frb", smStockTireOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_tire_sm_blb", smStockTireOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_tire_sm_brb", smStockTireOn);

    count += this.Cb2079ToggleCompByName(n"cb2079_wheel_lg_fl", kitLgWheelOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_wheel_lg_fr", kitLgWheelOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_wheel_lg_bl", kitLgWheelOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_wheel_lg_br", kitLgWheelOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_wheel_lg_flb", kitLgWheelOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_wheel_lg_frb", kitLgWheelOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_wheel_lg_blb", kitLgWheelOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_wheel_lg_brb", kitLgWheelOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_tire_lg_fl", lgStockTireOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_tire_lg_fr", lgStockTireOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_tire_lg_bl", lgStockTireOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_tire_lg_br", lgStockTireOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_tire_lg_flb", lgStockTireOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_tire_lg_frb", lgStockTireOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_tire_lg_blb", lgStockTireOn);
    count += this.Cb2079ToggleCompByName(n"cb2079_tire_lg_brb", lgStockTireOn);

    // 3. Toggle orthogonal Wheel Styles 1..8 (unified std across all 96 cars & beaters; keeps entity <= 235 comps)
    let r: Int32 = 1;
    while r <= 8 {
        let on: Bool = (effRs == r);
        let pfx: String = "cb2079_rim_" + IntToString(r) + "_std_";
        count += this.Cb2079ToggleCompByName(StringToName(pfx + "fl"), on);
        count += this.Cb2079ToggleCompByName(StringToName(pfx + "fr"), on);
        count += this.Cb2079ToggleCompByName(StringToName(pfx + "bl"), on);
        count += this.Cb2079ToggleCompByName(StringToName(pfx + "br"), on);
        count += this.Cb2079ToggleCompByName(StringToName(pfx + "flb"), on);
        count += this.Cb2079ToggleCompByName(StringToName(pfx + "frb"), on);
        count += this.Cb2079ToggleCompByName(StringToName(pfx + "blb"), on);
        count += this.Cb2079ToggleCompByName(StringToName(pfx + "brb"), on);
        r += 1;
    }

    // 4. Toggle orthogonal custom Tire Sidewalls (thin/thick/knob, unified std across all 98 cars & beaters)
    let sIdx: Int32 = 1;
    while sIdx <= 3 {
        let swTag: String = sIdx == 1 ? "thin" : (sIdx == 2 ? "thick" : "knob");
        let onSw: Bool = (effSw == sIdx);
        let pfxSw: String = "cb2079_tsw_" + swTag + "_std_";
        count += this.Cb2079ToggleCompByName(StringToName(pfxSw + "fl"), onSw);
        count += this.Cb2079ToggleCompByName(StringToName(pfxSw + "fr"), onSw);
        count += this.Cb2079ToggleCompByName(StringToName(pfxSw + "bl"), onSw);
        count += this.Cb2079ToggleCompByName(StringToName(pfxSw + "br"), onSw);
        count += this.Cb2079ToggleCompByName(StringToName(pfxSw + "flb"), onSw);
        count += this.Cb2079ToggleCompByName(StringToName(pfxSw + "frb"), onSw);
        count += this.Cb2079ToggleCompByName(StringToName(pfxSw + "blb"), onSw);
        count += this.Cb2079ToggleCompByName(StringToName(pfxSw + "brb"), onSw);
        sIdx += 1;
    }

    // 5. Independent Spinner Overlay (0=OFF, 1=DUB, 2=CYBER, 3=FIRESTAR, 4=DAVIN, 5=CHOPPER, 6=BELLAGIO)
    let targetSpCompId: Int32 = this.Cb2079SpinnerStyleToCompId(sp);
    let spIdx: Int32 = 1;
    while spIdx <= 6 {
        let spCompId: Int32 = this.Cb2079SpinnerStyleToCompId(spIdx);
        let spOn: Bool = (targetSpCompId == spCompId);
        let pfxSp: String = "cb2079_spinner_" + IntToString(spCompId) + "_std_";
        count += this.Cb2079ToggleCompByName(StringToName(pfxSp + "fl"), spOn);
        count += this.Cb2079ToggleCompByName(StringToName(pfxSp + "fr"), spOn);
        count += this.Cb2079ToggleCompByName(StringToName(pfxSp + "bl"), spOn);
        count += this.Cb2079ToggleCompByName(StringToName(pfxSp + "br"), spOn);
        count += this.Cb2079ToggleCompByName(StringToName(pfxSp + "flb"), spOn);
        count += this.Cb2079ToggleCompByName(StringToName(pfxSp + "frb"), spOn);
        count += this.Cb2079ToggleCompByName(StringToName(pfxSp + "blb"), spOn);
        count += this.Cb2079ToggleCompByName(StringToName(pfxSp + "brb"), spOn);
        spIdx += 1;
    }
    return count;
}

public class Cb2079StreetTuneEntry {
    public let entityId: EntityID;
    public let frontCamber: Int32;
    public let rearCamber: Int32;
    public let frontOffset: Int32;
    public let rearOffset: Int32;
    public let frontRideHeight: Int32;
    public let rearRideHeight: Int32;
    public let axlesUnlinked: Bool;
    public let paintPreset: Int32;
    public let stockDecalsEnabled: Bool;
    public let light0: Int32;
    public let light1: Int32;
    public let light2: Int32;
    public let light3: Int32;
    public let wheelSize: Int32;
    public let rimStyle: Int32;
    public let tireSidewall: Int32;
    public let spinnerStyle: Int32;
    public let spinnerSpeedPct: Int32;
    public let frontSplitter: Int32;
    public let rearSpoiler: Int32;
    public let frontSplitterWelded: Bool;
    public let frontSplitterXmas: Bool;
    public let rearSpoilerWelded: Bool;
    public let rearSpoilerXmas: Bool;
    public let doubleWingStyle: Int32;
    public let doubleWingHeightCm: Int32;
    public let evenMoreFestive: Bool;
    public let tuneDrift: Int32;
    public let tuneAero: Int32;
    public let part0: Int32;
    public let part1: Int32;
    public let part2: Int32;
    public let part3: Int32;
    public let part4: Int32;
    public let part5: Int32;
}

public class Edgerunners2079GarageTuningSystem extends ScriptableSystem {
    private let m_armorAppliedEntities: array<EntityID>;
    private let m_ecuTargetVehicle: wref<VehicleObject>;
    private let m_lastAttachedVehicle: wref<VehicleObject>;
    private let m_lastMountedVehicle: wref<VehicleObject>;
    private let m_trackedPlayerVehicles: array<wref<VehicleObject>>;
    private let m_streetTunes: array<ref<Cb2079StreetTuneEntry>>;
    private let m_streetTuneRev: Int32;
    private let m_appSwapVehicle: wref<VehicleObject>;
    private let m_appSwapGuardUntilSim: Float;
    private let m_totalFlatTiresRepaired: Int32;

    // 60 Hz free-spinning flywheel spinner state (with cached component refs & reusable callback; supports 4w & 6w)
    private let m_spinnerVehicle: wref<VehicleObject>;
    private let m_spinnerVehComp: wref<VehicleComponent>;
    private let m_spinnerFL: wref<IPlacedComponent>;
    private let m_spinnerFR: wref<IPlacedComponent>;
    private let m_spinnerBL: wref<IPlacedComponent>;
    private let m_spinnerBR: wref<IPlacedComponent>;
    private let m_spinnerFLB: wref<IPlacedComponent>;
    private let m_spinnerFRB: wref<IPlacedComponent>;
    private let m_spinnerBLB: wref<IPlacedComponent>;
    private let m_spinnerBRB: wref<IPlacedComponent>;
    private let m_spinnerCompsBound: Bool;
    private let m_spinnerBasePosCached: Bool;
    private let m_spinnerBasePosFL: Vector4;
    private let m_spinnerBasePosFR: Vector4;
    private let m_spinnerBasePosBL: Vector4;
    private let m_spinnerBasePosBR: Vector4;
    private let m_spinnerBasePosFLB: Vector4;
    private let m_spinnerBasePosFRB: Vector4;
    private let m_spinnerBasePosBLB: Vector4;
    private let m_spinnerBasePosBRB: Vector4;
    private let m_spinnerCallback: ref<Cb2079SpinnerTickCallback>;
    private let m_spinnerTickGen: Int32;
    private let m_spinnerTickDelayId: DelayID;
    private let m_spinnerTickRunning: Bool;
    private let m_spinnerLastSimTime: Float;
    private let m_spinnerTickCount: Int32;
    private let m_spinnerMissingTicks: Int32;
    private let m_spinnerOmega: Float;
    private let m_spinnerAngleRad: Float;
    private let m_spinnerCumulativeRad: Float;
    private let m_spinnerLastAppliedAngle: Float;
    private let m_spinnerTestCoastMode: Bool;

    public static func Get(gi: GameInstance) -> ref<Edgerunners2079GarageTuningSystem> {
        return GameInstance.GetScriptableSystemsContainer(gi).Get(n"Edgerunners2079.Edgerunners2079GarageTuningSystem") as Edgerunners2079GarageTuningSystem;
    }

    public func OnRestored(saveVersion: Int32, gameVersion: Int32) -> Void {
        ArrayClear(this.m_armorAppliedEntities);
        ArrayClear(this.m_trackedPlayerVehicles);
        ArrayClear(this.m_streetTunes);
        this.m_streetTuneRev = 0;
        this.m_ecuTargetVehicle = null;
        this.m_lastAttachedVehicle = null;
        this.m_lastMountedVehicle = null;
        this.m_appSwapVehicle = null;
        this.m_appSwapGuardUntilSim = 0.0;
        this.StopSpinnerTickLoop();
    }

    public func OnDetach() -> Void {
        ArrayClear(this.m_armorAppliedEntities);
        ArrayClear(this.m_streetTunes);
        ArrayClear(this.m_trackedPlayerVehicles);
        this.m_ecuTargetVehicle = null;
        this.m_lastAttachedVehicle = null;
        this.m_appSwapVehicle = null;
        this.m_appSwapGuardUntilSim = 0.0;
        this.StopSpinnerTickLoop();
    }

    public func GetSpinnerTickCount() -> Int32 { return this.m_spinnerTickCount; }
    public func GetSpinnerAngleRad() -> Float { return this.m_spinnerAngleRad; }
    public func GetSpinnerCumulativeRad() -> Float { return this.m_spinnerCumulativeRad; }
    public func GetSpinnerOmega() -> Float { return this.m_spinnerOmega; }
    public func IsSpinnerLoopRunning() -> Bool { return this.m_spinnerTickRunning; }
    public func GetSpinnerMinIdleOmega() -> Float { return 4.5; }
    public func GetBoundSpinnerCount() -> Int32 {
        let c: Int32 = 0;
        if IsDefined(this.m_spinnerFL) { c += 1; }
        if IsDefined(this.m_spinnerFR) { c += 1; }
        if IsDefined(this.m_spinnerBL) { c += 1; }
        if IsDefined(this.m_spinnerBR) { c += 1; }
        if IsDefined(this.m_spinnerFLB) { c += 1; }
        if IsDefined(this.m_spinnerFRB) { c += 1; }
        if IsDefined(this.m_spinnerBLB) { c += 1; }
        if IsDefined(this.m_spinnerBRB) { c += 1; }
        return c;
    }

    public func GetSpinnerPlayerDist() -> Float {
        let veh: ref<VehicleObject> = this.m_spinnerVehicle;
        let player: ref<PlayerPuppet> = GetPlayer(this.GetGameInstance());
        if !IsDefined(veh) || !veh.IsAttached() || !IsDefined(player) {
            return 9999.0;
        }
        return Vector4.Distance(player.GetWorldPosition(), veh.GetWorldPosition());
    }

    public func IsSpinnerWithinPlayerRange() -> Bool {
        let veh: ref<VehicleObject> = this.m_spinnerVehicle;
        let player: ref<PlayerPuppet> = GetPlayer(this.GetGameInstance());
        if !IsDefined(veh) || !veh.IsAttached() || !IsDefined(player) {
            return false;
        }
        return Vector4.DistanceSquared(player.GetWorldPosition(), veh.GetWorldPosition()) <= 400.0;
    }

    public func TryWakeSpinnerIfWithinRange(player: ref<PlayerPuppet>) -> Void {
        if this.m_spinnerTickRunning || !IsDefined(player) {
            return;
        }
        let veh: ref<VehicleObject> = this.m_spinnerVehicle;
        if !IsDefined(veh) || !veh.IsAttached() {
            return;
        }
        if Vector4.DistanceSquared(player.GetWorldPosition(), veh.GetWorldPosition()) <= 400.0 {
            if AbsF(this.m_spinnerOmega) < 4.5 {
                this.m_spinnerOmega = this.m_spinnerOmega < 0.0 ? -4.5 : 4.5;
            }
            this.EnsureSpinnerTickLoopStarted();
        }
    }

    private func PauseSpinnerTickLoop() -> Void {
        this.m_spinnerTickGen += 1;
        this.m_spinnerTickRunning = false;
        let ds: ref<DelaySystem> = GameInstance.GetDelaySystem(this.GetGameInstance());
        if IsDefined(ds) {
            ds.CancelDelay(this.m_spinnerTickDelayId);
        }
    }

    private func InvalidateSpinnerComponentCache() -> Void {
        this.m_spinnerVehComp = null;
        this.m_spinnerFL = null;
        this.m_spinnerFR = null;
        this.m_spinnerBL = null;
        this.m_spinnerBR = null;
        this.m_spinnerFLB = null;
        this.m_spinnerFRB = null;
        this.m_spinnerBLB = null;
        this.m_spinnerBRB = null;
        this.m_spinnerCompsBound = false;
        this.m_spinnerBasePosCached = false;
    }

    public func StopSpinnerTickLoop() -> Void {
        this.m_spinnerTickGen += 1;
        this.m_spinnerTickRunning = false;
        this.m_spinnerTestCoastMode = false;
        this.m_spinnerVehicle = null;
        this.InvalidateSpinnerComponentCache();
        this.m_spinnerMissingTicks = 0;
        let ds: ref<DelaySystem> = GameInstance.GetDelaySystem(this.GetGameInstance());
        if IsDefined(ds) {
            ds.CancelDelay(this.m_spinnerTickDelayId);
        }
    }

    private func EnsureSpinnerTickLoopStarted() -> Void {
        if this.m_spinnerTickRunning {
            return;
        }
        let gi: GameInstance = this.GetGameInstance();
        this.m_spinnerTickGen += 1;
        this.m_spinnerTickRunning = true;
        this.m_spinnerLastSimTime = EngineTime.ToFloat(GameInstance.GetSimTime(gi));
        this.ScheduleNextSpinnerTick(this.m_spinnerTickGen);
    }

    private func ScheduleNextSpinnerTick(gen: Int32) -> Void {
        let cb: ref<Cb2079SpinnerTickCallback> = new Cb2079SpinnerTickCallback();
        cb.system = this;
        cb.generation = gen;
        this.m_spinnerCallback = cb;
        this.m_spinnerTickDelayId = GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(cb, 0.016, false);
    }

    public func EnsureSpinnerLoopForVehicle(veh: ref<VehicleObject>) -> Void {
        if !IsDefined(veh) || !veh.IsAttached() {
            return;
        }
        this.m_spinnerTestCoastMode = false;
        if !Equals(this.m_spinnerVehicle, veh) {
            this.InvalidateSpinnerComponentCache();
            this.m_spinnerVehicle = veh;
        }
        if !this.m_spinnerCompsBound {
            this.BindSpinnerComponents(veh);
        }
        this.m_spinnerMissingTicks = 0;
        this.EnsureSpinnerTickLoopStarted();
    }

    private func ZeroShowcaseVehicleVelocity(veh: ref<VehicleObject>) -> Void {
        if !IsDefined(veh) || !veh.IsAttached() {
            return;
        }
        let vel: Vector4 = veh.GetLinearVelocity();
        if Vector4.Length(vel) > 0.15 {
            let mass: Float = ClampF(veh.GetTotalMass(), 650.0, 2600.0);
            let stopImp: Vector4;
            stopImp.X = -vel.X * mass;
            stopImp.Y = -vel.Y * mass;
            stopImp.Z = -vel.Z * mass;
            stopImp.W = 0.0;
            let evt: ref<PhysicalImpulseEvent> = new PhysicalImpulseEvent();
            evt.radius = 2.0;
            let pos: Vector4 = veh.GetWorldPosition();
            evt.worldPosition.X = pos.X;
            evt.worldPosition.Y = pos.Y;
            evt.worldPosition.Z = pos.Z + 0.35;
            evt.worldImpulse = Vector4.Vector4To3(stopImp);
            veh.QueueEvent(evt);
        }
    }

    public func TriggerSpinnerCoastForTest(veh: ref<VehicleObject>, initOmega: Float) -> Bool {
        if !IsDefined(veh) || !veh.IsAttached() {
            return false;
        }
        this.StopSpinnerTickLoop();
        veh.TurnEngineOn(false);
        this.ZeroShowcaseVehicleVelocity(veh);
        veh.ForceBrakesUntilStoppedOrFor(10.0);
        this.InvalidateSpinnerComponentCache();
        this.m_spinnerVehicle = veh;
        this.m_spinnerMissingTicks = 0;
        this.m_spinnerTickCount = 0;
        this.m_spinnerAngleRad = 0.0;
        this.m_spinnerCumulativeRad = 0.0;
        this.m_spinnerLastAppliedAngle = -999.0;
        this.m_spinnerOmega = ClampF(initOmega, -45.0, 45.0);
        this.m_spinnerTestCoastMode = true;
        this.EnsureSpinnerTickLoopStarted();
        return true;
    }

    public func SpinnerStyleToCompId(style: Int32) -> Int32 {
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

    private func BindSpinnerComponents(veh: ref<VehicleObject>) -> Int32 {
        let vc: ref<VehicleComponent> = this.m_spinnerVehComp;
        if !IsDefined(vc) {
            vc = veh.GetVehicleComponent();
            this.m_spinnerVehComp = vc;
        }
        if !IsDefined(vc) {
            return 0;
        }
        let ws: Int32 = 0;
        let sp: Int32 = 0;
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        let slot: Int32 = IsDefined(stateSys) ? stateSys.GetSlotForRecord(veh.GetRecordID()) : -1;
        if slot >= 1 && slot <= 4 && IsDefined(stateSys) {
            ws = stateSys.GetSlotWheelSize(slot);
        }
        sp = this.GetTuneSpinnerStyle(veh, slot);
        let spCompId: Int32 = this.SpinnerStyleToCompId(sp);
        if spCompId == 0 {
            this.m_spinnerFL = null;
            this.m_spinnerFR = null;
            this.m_spinnerBL = null;
            this.m_spinnerBR = null;
            this.m_spinnerFLB = null;
            this.m_spinnerFRB = null;
            this.m_spinnerBLB = null;
            this.m_spinnerBRB = null;
            this.m_spinnerCompsBound = false;
            return 0;
        }
        let pfx: String = "cb2079_spinner_" + IntToString(spCompId) + "_std_";
        this.m_spinnerFL = vc.Cb2079GetSpinnerComponent(StringToName(pfx + "fl"));
        this.m_spinnerFR = vc.Cb2079GetSpinnerComponent(StringToName(pfx + "fr"));
        this.m_spinnerBL = vc.Cb2079GetSpinnerComponent(StringToName(pfx + "bl"));
        this.m_spinnerBR = vc.Cb2079GetSpinnerComponent(StringToName(pfx + "br"));
        this.m_spinnerFLB = vc.Cb2079GetSpinnerComponent(StringToName(pfx + "flb"));
        this.m_spinnerFRB = vc.Cb2079GetSpinnerComponent(StringToName(pfx + "frb"));
        this.m_spinnerBLB = vc.Cb2079GetSpinnerComponent(StringToName(pfx + "blb"));
        this.m_spinnerBRB = vc.Cb2079GetSpinnerComponent(StringToName(pfx + "brb"));
        let count: Int32 = 0;
        if IsDefined(this.m_spinnerFL) { count += 1; }
        if IsDefined(this.m_spinnerFR) { count += 1; }
        if IsDefined(this.m_spinnerBL) { count += 1; }
        if IsDefined(this.m_spinnerBR) { count += 1; }
        if IsDefined(this.m_spinnerFLB) { count += 1; }
        if IsDefined(this.m_spinnerFRB) { count += 1; }
        if IsDefined(this.m_spinnerBLB) { count += 1; }
        if IsDefined(this.m_spinnerBRB) { count += 1; }
        this.m_spinnerCompsBound = count > 0;
        if count > 0 && !this.m_spinnerBasePosCached {
            if IsDefined(this.m_spinnerFL) { this.m_spinnerBasePosFL = this.m_spinnerFL.GetLocalPosition(); }
            if IsDefined(this.m_spinnerFR) { this.m_spinnerBasePosFR = this.m_spinnerFR.GetLocalPosition(); }
            if IsDefined(this.m_spinnerBL) { this.m_spinnerBasePosBL = this.m_spinnerBL.GetLocalPosition(); }
            if IsDefined(this.m_spinnerBR) { this.m_spinnerBasePosBR = this.m_spinnerBR.GetLocalPosition(); }
            if IsDefined(this.m_spinnerFLB) { this.m_spinnerBasePosFLB = this.m_spinnerFLB.GetLocalPosition(); }
            if IsDefined(this.m_spinnerFRB) { this.m_spinnerBasePosFRB = this.m_spinnerFRB.GetLocalPosition(); }
            if IsDefined(this.m_spinnerBLB) { this.m_spinnerBasePosBLB = this.m_spinnerBLB.GetLocalPosition(); }
            if IsDefined(this.m_spinnerBRB) { this.m_spinnerBasePosBRB = this.m_spinnerBRB.GetLocalPosition(); }
            this.m_spinnerBasePosCached = true;
        }
        return count;
    }

    // Coaxial spinner lateral compensation when wheel offset changes (empirically false: wheel_data already shifts brake_* bones!)
    public func SyncSpinnerWheelOffset(veh: ref<VehicleObject>, offsetStep: Int32) -> Void {
        let kShiftSpinnersWithWheelOffset: Bool = false;
        if !kShiftSpinnersWithWheelOffset || !IsDefined(veh) || !veh.IsAttached() {
            return;
        }
        if !Equals(this.m_spinnerVehicle, veh) || !this.m_spinnerCompsBound {
            let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
            if !IsDefined(vc) || !vc.Cb2079HasSpinnerComponents() {
                return;
            }
            this.m_spinnerVehicle = veh;
            this.InvalidateSpinnerComponentCache();
            if this.BindSpinnerComponents(veh) <= 0 {
                return;
            }
        }
        if !this.m_spinnerBasePosCached {
            return;
        }
        let kWheelOffsetOutboardSign: Float = -1.0;
        let deltaOut: Float = Cast<Float>(Clamp(offsetStep, -10, 20)) * 0.005 * kWheelOffsetOutboardSign;
        let fl: ref<IPlacedComponent> = this.m_spinnerFL;
        if IsDefined(fl) { let pFL: Vector4 = this.m_spinnerBasePosFL; pFL.X += deltaOut; fl.SetLocalPosition(pFL); }
        let bl: ref<IPlacedComponent> = this.m_spinnerBL;
        if IsDefined(bl) { let pBL: Vector4 = this.m_spinnerBasePosBL; pBL.X += deltaOut; bl.SetLocalPosition(pBL); }
        let flb: ref<IPlacedComponent> = this.m_spinnerFLB;
        if IsDefined(flb) { let pFLB: Vector4 = this.m_spinnerBasePosFLB; pFLB.X += deltaOut; flb.SetLocalPosition(pFLB); }
        let blb: ref<IPlacedComponent> = this.m_spinnerBLB;
        if IsDefined(blb) { let pBLB: Vector4 = this.m_spinnerBasePosBLB; pBLB.X += deltaOut; blb.SetLocalPosition(pBLB); }
        // Right brake_* slots are unrotated (+X outboard), so negate deltaOut relative to left (-X outboard)
        let fr: ref<IPlacedComponent> = this.m_spinnerFR;
        if IsDefined(fr) { let pFR: Vector4 = this.m_spinnerBasePosFR; pFR.X -= deltaOut; fr.SetLocalPosition(pFR); }
        let br: ref<IPlacedComponent> = this.m_spinnerBR;
        if IsDefined(br) { let pBR: Vector4 = this.m_spinnerBasePosBR; pBR.X -= deltaOut; br.SetLocalPosition(pBR); }
        let frb: ref<IPlacedComponent> = this.m_spinnerFRB;
        if IsDefined(frb) { let pFRB: Vector4 = this.m_spinnerBasePosFRB; pFRB.X -= deltaOut; frb.SetLocalPosition(pFRB); }
        let brb: ref<IPlacedComponent> = this.m_spinnerBRB;
        if IsDefined(brb) { let pBRB: Vector4 = this.m_spinnerBasePosBRB; pBRB.X -= deltaOut; brb.SetLocalPosition(pBRB); }
    }

    private func ApplyCachedSpinnerAngle(angleRad: Float) -> Int32 {
        let halfAng: Float = angleRad * 0.5;
        let s: Float = SinF(halfAng);
        let c: Float = CosF(halfAng);

        let qL: Quaternion;
        qL.i = -s; qL.j = 0.0; qL.k = 0.0; qL.r = c;

        let qR: Quaternion;
        qR.i = 0.0; qR.j = s; qR.k = c; qR.r = 0.0;

        let applied: Int32 = 0;
        let fl: ref<IPlacedComponent> = this.m_spinnerFL;
        if IsDefined(fl) { fl.SetLocalOrientation(qL); applied += 1; }
        let bl: ref<IPlacedComponent> = this.m_spinnerBL;
        if IsDefined(bl) { bl.SetLocalOrientation(qL); applied += 1; }
        let fr: ref<IPlacedComponent> = this.m_spinnerFR;
        if IsDefined(fr) { fr.SetLocalOrientation(qR); applied += 1; }
        let br: ref<IPlacedComponent> = this.m_spinnerBR;
        if IsDefined(br) { br.SetLocalOrientation(qR); applied += 1; }
        let flb: ref<IPlacedComponent> = this.m_spinnerFLB;
        if IsDefined(flb) { flb.SetLocalOrientation(qL); applied += 1; }
        let blb: ref<IPlacedComponent> = this.m_spinnerBLB;
        if IsDefined(blb) { blb.SetLocalOrientation(qL); applied += 1; }
        let frb: ref<IPlacedComponent> = this.m_spinnerFRB;
        if IsDefined(frb) { frb.SetLocalOrientation(qR); applied += 1; }
        let brb: ref<IPlacedComponent> = this.m_spinnerBRB;
        if IsDefined(brb) { brb.SetLocalOrientation(qR); applied += 1; }
        return applied;
    }

    private func StepSpinnerPhysics(dt: Float, signedFwdSpeed: Float, within20m: Bool, speedMult: Float) -> Float {
        let clampedMult: Float = ClampF(speedMult, -3.0, 3.0);
        if AbsF(clampedMult) < 0.01 {
            // 0% speed: smoothly brake spinners to a clean stop
            this.m_spinnerOmega *= MaxF(0.0, 1.0 - 4.0 * dt);
            if AbsF(this.m_spinnerOmega) < 0.08 {
                this.m_spinnerOmega = 0.0;
            }
        } else {
            let absMult: Float = AbsF(clampedMult);
            let dirSign: Float = clampedMult < 0.0 ? -1.0 : 1.0;
            let minIdle: Float = 4.5 * absMult;
            let maxOmega: Float = 45.0 * absMult;
            let targetOmega: Float = ClampF((signedFwdSpeed / 0.32) * clampedMult, -maxOmega, maxOmega);
            if AbsF(signedFwdSpeed) <= 0.8 || (this.m_spinnerOmega * targetOmega >= 0.0 && AbsF(this.m_spinnerOmega) > AbsF(targetOmega)) {
                let dragRate: Float = within20m ? 0.55 : 2.5;
                this.m_spinnerOmega *= MaxF(0.0, 1.0 - dragRate * dt);
                if within20m {
                    let desiredIdle: Float = dirSign * minIdle;
                    if (dirSign > 0.0 && this.m_spinnerOmega < desiredIdle) || (dirSign < 0.0 && this.m_spinnerOmega > desiredIdle) {
                        this.m_spinnerOmega += (desiredIdle - this.m_spinnerOmega) * ClampF(dt * 4.5, 0.0, 1.0);
                    }
                } else if AbsF(this.m_spinnerOmega) < 0.08 {
                    this.m_spinnerOmega = 0.0;
                }
            } else {
                this.m_spinnerOmega += (targetOmega - this.m_spinnerOmega) * ClampF(dt * 3.8, 0.0, 1.0);
            }
        }
        let dAngle: Float = this.m_spinnerOmega * dt;
        this.m_spinnerCumulativeRad += AbsF(dAngle);
        this.m_spinnerAngleRad += dAngle;
        let twoPi: Float = 6.28318530;
        if this.m_spinnerAngleRad > twoPi {
            this.m_spinnerAngleRad -= twoPi;
        } else if this.m_spinnerAngleRad < -twoPi {
            this.m_spinnerAngleRad += twoPi;
        }
        return dAngle;
    }

    public func OnSpinnerTick(gen: Int32) -> Void {
        if !this.m_spinnerTickRunning || gen != this.m_spinnerTickGen {
            return;
        }
        let veh: ref<VehicleObject> = this.m_spinnerVehicle;
        if !IsDefined(veh) || !veh.IsAttached() {
            this.StopSpinnerTickLoop();
            return;
        }
        let gi: GameInstance = this.GetGameInstance();
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(gi));
        let dt: Float = ClampF(nowSim - this.m_spinnerLastSimTime, 0.004, 0.05);
        this.m_spinnerLastSimTime = nowSim;
        this.m_spinnerTickCount += 1;

        let player: ref<PlayerPuppet> = GetPlayer(gi);
        let within20m: Bool = this.m_spinnerTestCoastMode || (IsDefined(player) && Vector4.DistanceSquared(player.GetWorldPosition(), veh.GetWorldPosition()) <= 400.0);

        let vel: Vector4 = veh.GetLinearVelocity();
        let fwd: Vector4 = veh.GetWorldForward();
        let signedFwdSpeed: Float = this.m_spinnerTestCoastMode ? 0.0 : (vel.X * fwd.X + vel.Y * fwd.Y);

        // Turn spinners off cleanly whenever V is > 20m away from a parked car (preserve m_spinnerVehicle for auto-wake <= 20m)
        if !within20m && AbsF(signedFwdSpeed) < 0.8 {
            this.m_spinnerOmega = 0.0;
            this.PauseSpinnerTickLoop();
            return;
        }

        let speedMult: Float = 1.0;
        let stateSysSp: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let spSlot: Int32 = IsDefined(stateSysSp) ? stateSysSp.GetSlotForRecord(veh.GetRecordID()) : -1;
        speedMult = Cast<Float>(this.GetTuneSpinnerSpeedPct(veh, spSlot)) / 100.0;
        let dAngle: Float = this.StepSpinnerPhysics(dt, signedFwdSpeed, within20m, speedMult);

        if !this.m_spinnerCompsBound {
            if this.BindSpinnerComponents(veh) <= 0 {
                this.m_spinnerMissingTicks += 1;
                if this.m_spinnerMissingTicks >= 60 {
                    this.StopSpinnerTickLoop();
                    return;
                }
                this.ScheduleNextSpinnerTick(gen);
                return;
            }
            this.m_spinnerMissingTicks = 0;
        }

        if AbsF(dAngle) >= 0.0005 || AbsF(this.m_spinnerAngleRad - this.m_spinnerLastAppliedAngle) >= 0.0005 {
            let applied: Int32 = this.ApplyCachedSpinnerAngle(this.m_spinnerAngleRad);
            if applied <= 0 {
                this.InvalidateSpinnerComponentCache();
                this.m_spinnerMissingTicks += 1;
                if this.m_spinnerMissingTicks >= 60 {
                    this.StopSpinnerTickLoop();
                    return;
                }
            } else {
                this.m_spinnerMissingTicks = 0;
                this.m_spinnerLastAppliedAngle = this.m_spinnerAngleRad;
            }
        }

        // Only turn off spinners when V is > 20m away and parked at rest (auto-wakes on re-entry <= 20m)
        if !within20m && AbsF(this.m_spinnerOmega) < 0.05 && AbsF(signedFwdSpeed) < 0.8 {
            this.PauseSpinnerTickLoop();
            return;
        }
        this.ScheduleNextSpinnerTick(gen);
    }

    public func GetLastAttachedVehicle() -> ref<VehicleObject> {
        let v: ref<VehicleObject> = this.m_lastAttachedVehicle;
        if IsDefined(v) && v.IsAttached() {
            return v;
        }
        return null;
    }

    public func SetEcuTargetVehicle(veh: ref<VehicleObject>) -> Void {
        this.m_ecuTargetVehicle = veh;
    }

    public func ClearEcuTargetVehicle() -> Void {
        this.m_ecuTargetVehicle = null;
    }

    public func GetEcuTargetVehicle() -> ref<VehicleObject> {
        let target: ref<VehicleObject> = this.m_ecuTargetVehicle;
        if IsDefined(target) && target.IsAttached() {
            return target;
        }
        return null;
    }

    public func HasEcuTargetVehicle() -> Bool {
        return IsDefined(this.GetEcuTargetVehicle());
    }

    public func TrackLastMountedVehicle(veh: ref<VehicleObject>) -> Void {
        if IsDefined(veh) && veh.IsAttached() && IsDefined(veh as CarObject) && !Cb2079QuestExemptions.IsExemptVehicleObject(veh) {
            this.m_lastMountedVehicle = veh;
        }
    }

    public func ResolveLiveVehicleForSlot(slot: Int32) -> ref<VehicleObject> {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > 63 {
            return null;
        }
        let target: ref<VehicleObject> = this.GetEcuTargetVehicle();
        if IsDefined(target) && stateSys.GetSlotForRecord(target.GetRecordID()) == slot {
            return target;
        }
        let mounted: ref<VehicleObject> = this.GetActivePlayerVehicle();
        if IsDefined(mounted) && stateSys.GetSlotForRecord(mounted.GetRecordID()) == slot {
            return mounted;
        }
        let lastAtt: ref<VehicleObject> = this.m_lastAttachedVehicle;
        if IsDefined(lastAtt) && lastAtt.IsAttached() && stateSys.GetSlotForRecord(lastAtt.GetRecordID()) == slot {
            return lastAtt;
        }
        let ti: Int32 = ArraySize(this.m_trackedPlayerVehicles) - 1;
        while ti >= 0 {
            let tv: ref<VehicleObject> = this.m_trackedPlayerVehicles[ti];
            if IsDefined(tv) && tv.IsAttached() && stateSys.GetSlotForRecord(tv.GetRecordID()) == slot {
                return tv;
            }
            ti -= 1;
        }
        return null;
    }

    public func TrackPlayerVehicle(veh: ref<VehicleObject>) -> Void {
        if !IsDefined(veh) || !veh.IsAttached() || !IsDefined(veh as CarObject) {
            return;
        }
        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        let isPlayerCar: Bool = veh.IsPlayerVehicle() || (IsDefined(ps) && ps.GetIsPlayerVehicle());
        if !isPlayerCar || Cb2079QuestExemptions.IsExemptVehicleObject(veh) {
            return;
        }
        // Prune dead/detached entries and check if already tracked
        let i: Int32 = ArraySize(this.m_trackedPlayerVehicles) - 1;
        let already: Bool = false;
        while i >= 0 {
            let cur: ref<VehicleObject> = this.m_trackedPlayerVehicles[i];
            if !IsDefined(cur) || !cur.IsAttached() {
                ArrayErase(this.m_trackedPlayerVehicles, i);
            } else if Equals(cur, veh) {
                already = true;
            }
            i -= 1;
        }
        if !already {
            while ArraySize(this.m_trackedPlayerVehicles) >= 16 {
                ArrayErase(this.m_trackedPlayerVehicles, 0);
            }
            ArrayPush(this.m_trackedPlayerVehicles, veh);
        }
    }

    public func IsVehicleHoodReadyForEcu(veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(veh) || !veh.IsAttached() || !IsDefined(veh as CarObject) {
            return false;
        }
        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        if !IsDefined(ps) {
            return false;
        }
        if Cb2079QuestExemptions.IsExemptVehicleObject(veh) {
            return false;
        }
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || !stateSys.IsHoodRequiredForEcu() {
            return true;
        }
        let hoodNoInteract: Bool = veh.MatchVisualTag(n"NoHood")
            || Equals(ps.GetDoorState(EVehicleDoor.hood), VehicleDoorState.Detached)
            || Equals(ps.GetDoorInteractionState(EVehicleDoor.hood), VehicleDoorInteractionState.Disabled);
        if !hoodNoInteract {
            return Equals(ps.GetDoorState(EVehicleDoor.hood), VehicleDoorState.Open);
        }
        if !veh.MatchVisualTag(n"NoTrunk") && !Equals(ps.GetDoorInteractionState(EVehicleDoor.trunk), VehicleDoorInteractionState.Disabled) {
            return Equals(ps.GetDoorState(EVehicleDoor.trunk), VehicleDoorState.Open);
        }
        return false;
    }

    public func FindNearestOpenHoodPlayerVehicle(player: ref<PlayerPuppet>, maxDist: Float) -> ref<VehicleObject> {
        if !IsDefined(player) {
            return null;
        }
        let pPos: Vector4 = player.GetWorldPosition();
        let maxDistSq: Float = maxDist * maxDist;
        let bestVeh: ref<VehicleObject> = null;
        let bestDistSq: Float = maxDistSq + 1.0;

        let i: Int32 = ArraySize(this.m_trackedPlayerVehicles) - 1;
        while i >= 0 {
            let cand: ref<VehicleObject> = this.m_trackedPlayerVehicles[i];
            if !IsDefined(cand) || !cand.IsAttached() {
                ArrayErase(this.m_trackedPlayerVehicles, i);
            } else if this.IsVehicleHoodReadyForEcu(cand) {
                let dSq: Float = Vector4.DistanceSquared(pPos, cand.GetWorldPosition());
                if dSq <= maxDistSq && dSq < bestDistSq {
                    bestDistSq = dSq;
                    bestVeh = cand;
                }
            }
            i -= 1;
        }

        // Fallbacks: m_lastAttachedVehicle and m_ecuTargetVehicle
        let lastV: ref<VehicleObject> = this.m_lastAttachedVehicle;
        if IsDefined(lastV) && lastV.IsAttached() && this.IsVehicleHoodReadyForEcu(lastV) {
            let dSq2: Float = Vector4.DistanceSquared(pPos, lastV.GetWorldPosition());
            if dSq2 <= maxDistSq && dSq2 < bestDistSq {
                bestDistSq = dSq2;
                bestVeh = lastV;
            }
        }
        let tgtV: ref<VehicleObject> = this.m_ecuTargetVehicle;
        if IsDefined(tgtV) && tgtV.IsAttached() && this.IsVehicleHoodReadyForEcu(tgtV) {
            let dSq3: Float = Vector4.DistanceSquared(pPos, tgtV.GetWorldPosition());
            if dSq3 <= maxDistSq && dSq3 < bestDistSq {
                bestDistSq = dSq3;
                bestVeh = tgtV;
            }
        }
        let mntV: ref<VehicleObject> = this.m_lastMountedVehicle;
        if IsDefined(mntV) && mntV.IsAttached() && this.IsVehicleHoodReadyForEcu(mntV) {
            let dSq4: Float = Vector4.DistanceSquared(pPos, mntV.GetWorldPosition());
            if dSq4 <= maxDistSq && dSq4 < bestDistSq {
                bestDistSq = dSq4;
                bestVeh = mntV;
            }
        }
        // On-demand street/gang/NCPD car lookup via TargetingSystem.GetLookAtObject (100% safe, zero uninitialized TargetSearchQuery!)
        let ts: ref<TargetingSystem> = GameInstance.GetTargetingSystem(this.GetGameInstance());
        if IsDefined(ts) {
            let lookCar: ref<CarObject> = ts.GetLookAtObject(player, false, false) as CarObject;
            if IsDefined(lookCar) && lookCar.IsAttached() && this.IsVehicleHoodReadyForEcu(lookCar) {
                let dSq5: Float = Vector4.DistanceSquared(pPos, lookCar.GetWorldPosition());
                if dSq5 <= maxDistSq && dSq5 < bestDistSq {
                    bestDistSq = dSq5;
                    bestVeh = lookCar;
                }
            }
        }
        return bestVeh;
    }

    private func OnCb2079VehicleAttachRequest(request: ref<Cb2079VehicleAttachRequest>) -> Void {
        if !IsDefined(request) {
            return;
        }
        let veh: ref<VehicleObject> = request.vehicle;
        if IsDefined(veh) {
            this.m_lastAttachedVehicle = veh;
            this.TrackPlayerVehicle(veh);
            let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(this.GetGameInstance());
            if IsDefined(lossSys) {
                lossSys.ApplyVehicleHpClamp(veh);
            }
            this.ApplyPersistedSlotCustomizations(veh);
        }
    }

    private func OnCb2079VehicleAppChangeRequest(request: ref<Cb2079VehicleAppChangeRequest>) -> Void {
        if !IsDefined(request) {
            return;
        }
        let veh: ref<VehicleObject> = request.vehicle;
        if !IsDefined(veh) || !veh.IsAttached() {
            return;
        }
        if Equals(this.m_appSwapVehicle, veh) {
            this.m_appSwapVehicle = null;
            this.m_appSwapGuardUntilSim = 0.0;
        }
        let vcSwap: ref<VehicleComponent> = veh.GetVehicleComponent();
        if IsDefined(vcSwap) {
            vcSwap.Cb2079InvalidateAeroBaseCache();
        }
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) {
            return;
        }
        let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
        if slot >= 0 && slot <= 63 {
            this.ApplyWheelSizeForSlotToVehicle(veh, slot);
            this.ApplyAllLightChannelsForSlot(veh, slot);
            this.ApplyAeroForVehicle(veh, slot);
            this.ApplyDecalsForSlotToVehicle(veh, slot);
            let cbApp: ref<Cb2079ReapplyCamberCallback> = new Cb2079ReapplyCamberCallback();
            cbApp.vehicle = veh;
            cbApp.slot = slot;
            cbApp.camberLevel = stateSys.GetSlotCamber(slot);
            cbApp.wheelOffset = stateSys.GetSlotWheelOffset(slot);
            cbApp.underglowPreset = stateSys.GetSlotLightChannel(slot, 3);
            GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(cbApp, 0.25, false);
        }
        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
        if IsDefined(ps) && IsDefined(vc) {
            let hoodOpen: Bool = Equals(ps.GetDoorState(EVehicleDoor.hood), VehicleDoorState.Open);
            vc.Cb2079SetEcuLaptopVisible(hoodOpen);
        }
    }

    public func GetActivePlayerVehicle() -> ref<VehicleObject> {
        let player: ref<PlayerPuppet> = GetPlayer(this.GetGameInstance());
        if !IsDefined(player) {
            return null;
        }
        return player.GetMountedVehicle();
    }

    // Legacy Pit-Stop shortcut: routes cleanly through modular part upgrades (no hardcoded SlotArmor=3 or desync)
    public func UpgradeCurrentBeaterTier() -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        let veh: ref<VehicleObject> = this.GetActivePlayerVehicle();
        if !IsDefined(stateSys) || !IsDefined(veh) {
            if IsDefined(hudSys) { hudSys.ShowBanner("ENTER A REGISTERED BEATER TO UPGRADE"); }
            return false;
        }
        let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
        if slot < 1 || slot > 4 {
            if IsDefined(hudSys) { hudSys.ShowBanner("ONLY CORE BEATERS (SLOTS 1-4) HAVE TIER UPGRADES"); }
            return false;
        }
        let bestCat: Int32 = -1;
        let bestLvl: Int32 = 3;
        let cat: Int32 = 0;
        while cat < 5 {
            let lv: Int32 = stateSys.GetSlotModularPart(slot, cat);
            if lv < bestLvl {
                bestLvl = lv;
                bestCat = cat;
            }
            cat += 1;
        }
        if bestCat < 0 {
            if IsDefined(hudSys) { hudSys.ShowBanner("ALL PERFORMANCE MODS MAXED AT SUPERPRO!"); }
            return false;
        }
        let ok: Bool = this.UpgradeSlotModularPart(slot, bestCat);
        if IsDefined(hudSys) {
            if ok {
                hudSys.ShowBanner("UPGRADED " + stateSys.GetSlotDisplayName(slot) + " (TIER T" + IntToString(stateSys.GetSlotTier(slot)) + ")");
            } else {
                let need: Int32 = this.GetModularUpgradeCost(bestCat, bestLvl);
                hudSys.ShowBanner("NEED " + IntToString(need) + " E$ FOR NEXT MODULAR UPGRADE");
            }
        }
        return ok;
    }

    public func GetTotalFlatTiresRepairedCount() -> Int32 {
        return this.m_totalFlatTiresRepaired;
    }

    public func RepairFlatTiresOnVehicle(veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(veh) || !veh.IsAttached() {
            return false;
        }
        let wheeled: ref<WheeledObject> = veh as WheeledObject;
        if !IsDefined(wheeled) {
            return false;
        }
        let gi: GameInstance = this.GetGameInstance();
        let vehId: EntityID = veh.GetEntityID();
        let gms: ref<GodModeSystem> = GameInstance.GetGodModeSystem(gi);
        let hadClampImm: Bool = false;
        if IsDefined(gms) {
            let sources: array<CName> = gms.GetGodModeSources(vehId, gameGodModeType.Immortal);
            if ArrayContains(sources, n"cb2079_hp_clamp") {
                hadClampImm = true;
                gms.RemoveGodMode(vehId, gameGodModeType.Immortal, n"cb2079_hp_clamp");
            }
        }
        let repairedCount: Int32 = 0;
        let wIdx: Uint32 = 0u;
        while wIdx < 4u {
            if wheeled.ToggleBrokenTire(wIdx, false) {
                repairedCount += 1;
            }
            wIdx += 1u;
        }
        let drain: Int32 = 0;
        while drain < 4 {
            let rem: Int32 = wheeled.GetFlatTireIndex();
            if rem < 0 || rem > 7 {
                break;
            }
            if wheeled.ToggleBrokenTire(Cast<Uint32>(rem), false) {
                repairedCount += 1;
            }
            let nextRem: Int32 = wheeled.GetFlatTireIndex();
            if nextRem == rem {
                break;
            }
            drain += 1;
        }
        if hadClampImm && IsDefined(gms) {
            gms.AddGodMode(vehId, gameGodModeType.Immortal, n"cb2079_hp_clamp");
        }
        if repairedCount > 0 {
            this.m_totalFlatTiresRepaired += repairedCount;
            return true;
        }
        return false;
    }

    public func FullRepairVehicle(veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(veh) || !veh.IsAttached() {
            return false;
        }
        let gi: GameInstance = this.GetGameInstance();
        veh.DestructionResetGrid();
        veh.DestructionResetGlass();
        this.RepairFlatTiresOnVehicle(veh);
        let sps: ref<StatPoolsSystem> = GameInstance.GetStatPoolsSystem(gi);
        if IsDefined(sps) {
            sps.RequestSettingStatPoolMaxValue(Cast<StatsObjectID>(veh.GetEntityID()), gamedataStatPoolType.Health, veh);
        }
        let re: ref<VehicleRepairEvent> = new VehicleRepairEvent();
        veh.QueueEvent(re);
        GameObjectEffectHelper.BreakEffectLoopEvent(veh, n"damage_engine_stage1");
        GameObjectEffectHelper.BreakEffectLoopEvent(veh, n"damage_engine_stage1b");
        GameObjectEffectHelper.BreakEffectLoopEvent(veh, n"damage_engine_stage2");
        GameObjectEffectHelper.BreakEffectLoopEvent(veh, n"damage_engine_stage2b");
        GameObjectEffectHelper.BreakEffectLoopEvent(veh, n"damage_engine_stage3");
        GameObjectEffectHelper.BreakEffectLoopEvent(veh, n"fire");
        return true;
    }

    public func RepairCurrentVehicleBodywork() -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        let veh: ref<VehicleObject> = this.GetActivePlayerVehicle();
        if !IsDefined(veh) || !IsDefined(stateSys) {
            return false;
        }
        if !stateSys.TrySpendMoney(750) {
            if IsDefined(hudSys) { hudSys.ShowBanner("NEED 750 E$ FOR BODYWORK REPAIR"); }
            return false;
        }
        this.FullRepairVehicle(veh);
        if IsDefined(hudSys) { hudSys.ShowBanner("ENGINE, BODYWORK & GLASS REPAIRED (-750 E$)"); }
        return true;
    }

    public func CycleNeonLightPreset() -> Int32 {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        let veh: ref<VehicleObject> = this.GetActivePlayerVehicle();
        if !IsDefined(veh) || !IsDefined(stateSys) {
            return 0;
        }
        let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
        if slot < 0 {
            return 0;
        }
        let nextPreset: Int32 = (stateSys.GetFact(Cb2079Facts.SlotLightPreset(slot)) + 1) % 7;
        stateSys.SetFact(Cb2079Facts.SlotLightPreset(slot), nextPreset);
        this.ApplyLightPresetToVehicle(veh, nextPreset);
        if IsDefined(hudSys) {
            hudSys.ShowBanner("NEON / LIGHT PRESET #" + IntToString(nextPreset) + " APPLIED");
        }
        return nextPreset;
    }

    public func MakePresetColor(preset: Int32) -> Color {
        let c: Color;
        c.Alpha = Cast<Uint8>(255);
        switch preset {
            case 1: c.Red = Cast<Uint8>(0);   c.Green = Cast<Uint8>(240); c.Blue = Cast<Uint8>(255); break; // Cyber Cyan
            case 2: c.Red = Cast<Uint8>(255); c.Green = Cast<Uint8>(20);  c.Blue = Cast<Uint8>(140); break; // Hot Magenta
            case 3: c.Red = Cast<Uint8>(255); c.Green = Cast<Uint8>(210); c.Blue = Cast<Uint8>(0);   break; // Edgerunner Yellow
            case 4: c.Red = Cast<Uint8>(255); c.Green = Cast<Uint8>(35);  c.Blue = Cast<Uint8>(25);  break; // Arasaka Crimson
            case 5: c.Red = Cast<Uint8>(50);  c.Green = Cast<Uint8>(255); c.Blue = Cast<Uint8>(90);  break; // Acid Green
            default: c.Red = Cast<Uint8>(160); c.Green = Cast<Uint8>(60); c.Blue = Cast<Uint8>(255); break; // Midnight Violet
        }
        return c;
    }

    // Shared palette & display labels (single source of truth for ECU UI and Browser Shop UI)
    public func GetLightPresetName(preset: Int32) -> String {
        switch preset {
            case 1: return "CYBER CYAN";
            case 2: return "HOT MAGENTA";
            case 3: return "EDGERUNNER YELLOW";
            case 4: return "ARASAKA CRIMSON";
            case 5: return "ACID GREEN";
            case 6: return "MIDNIGHT VIOLET";
            default: return "STOCK / OFF";
        }
    }

    public func GetLightPresetColor(preset: Int32) -> Color {
        if preset <= 0 {
            let c: Color;
            c.Red = Cast<Uint8>(120); c.Green = Cast<Uint8>(130); c.Blue = Cast<Uint8>(145); c.Alpha = Cast<Uint8>(255);
            return c;
        }
        return this.MakePresetColor(preset);
    }

    public func GetCamberDisplayName(deg: Int32) -> String {
        let clamped: Int32 = Clamp(deg, -30, 30);
        if clamped < 0 {
            return IntToString(clamped) + " DEG (\\ / IN)";
        }
        if clamped > 0 {
            return "+" + IntToString(clamped) + " DEG (/ \\ OUT)";
        }
        return "0 DEG (STOCK)";
    }

    public func GetRideHeightDisplayName(step10mm: Int32) -> String {
        let clamped: Int32 = Clamp(step10mm, -25, 50);
        let mm: Int32 = clamped * 10;
        if clamped < 0 {
            return IntToString(mm) + "mm (LOW)";
        }
        if clamped > 0 {
            return "+" + IntToString(mm) + "mm (LIFT)";
        }
        return "0mm (STOCK)";
    }

    public func GetSpinnerStyleDisplayName(style: Int32) -> String {
        switch style {
            case 1: return "DUB CHROME";
            case 2: return "CYBER TRI-BLADE";
            case 3: return "LEXANI FIRESTAR";
            case 4: return "DAVIN REVOLUTION";
            case 5: return "DUB CHOPPER";
            case 6: return "DUB BELLAGIO";
            default: return "OFF";
        }
    }

    public func GetPaintPresetName(paintIdx: Int32) -> String {
        switch paintIdx {
            case 1: return "MIDNIGHT CARBON";
            case 2: return "ARASAKA CRIMSON";
            case 3: return "EDGERUNNER YELLOW";
            case 4: return "ROCKPORT SILVER";
            case 5: return "TOKYO MAGENTA";
            case 6: return "TOXIC LIME";
            case 7: return "PEARL WHITE / GOLD";
            case 8: return "STEALTH SLATE";
            default: return "STOCK FACTORY";
        }
    }

    public func GetPaintPresetPrimaryColor(paintIdx: Int32) -> Color {
        let c: Color;
        c.Alpha = Cast<Uint8>(255);
        switch paintIdx {
            case 1: c.Red = Cast<Uint8>(20);  c.Green = Cast<Uint8>(24);  c.Blue = Cast<Uint8>(32);  break;
            case 2: c.Red = Cast<Uint8>(190); c.Green = Cast<Uint8>(16);  c.Blue = Cast<Uint8>(28);  break;
            case 3: c.Red = Cast<Uint8>(245); c.Green = Cast<Uint8>(205); c.Blue = Cast<Uint8>(12);  break;
            case 4: c.Red = Cast<Uint8>(210); c.Green = Cast<Uint8>(220); c.Blue = Cast<Uint8>(232); break;
            case 5: c.Red = Cast<Uint8>(230); c.Green = Cast<Uint8>(22);  c.Blue = Cast<Uint8>(132); break;
            case 6: c.Red = Cast<Uint8>(65);  c.Green = Cast<Uint8>(235); c.Blue = Cast<Uint8>(60);  break;
            case 7: c.Red = Cast<Uint8>(242); c.Green = Cast<Uint8>(240); c.Blue = Cast<Uint8>(235); break;
            case 8: c.Red = Cast<Uint8>(48);  c.Green = Cast<Uint8>(56);  c.Blue = Cast<Uint8>(68);  break;
            default: c.Red = Cast<Uint8>(110); c.Green = Cast<Uint8>(118); c.Blue = Cast<Uint8>(130); break;
        }
        return c;
    }

    public func GetPaintPresetSecondaryColor(paintIdx: Int32) -> Color {
        let c: Color;
        c.Alpha = Cast<Uint8>(255);
        switch paintIdx {
            case 1: c.Red = Cast<Uint8>(0);   c.Green = Cast<Uint8>(220); c.Blue = Cast<Uint8>(255); break;
            case 2: c.Red = Cast<Uint8>(20);  c.Green = Cast<Uint8>(20);  c.Blue = Cast<Uint8>(24);  break;
            case 3: c.Red = Cast<Uint8>(28);  c.Green = Cast<Uint8>(28);  c.Blue = Cast<Uint8>(34);  break;
            case 4: c.Red = Cast<Uint8>(24);  c.Green = Cast<Uint8>(85);  c.Blue = Cast<Uint8>(215); break;
            case 5: c.Red = Cast<Uint8>(25);  c.Green = Cast<Uint8>(18);  c.Blue = Cast<Uint8>(38);  break;
            case 6: c.Red = Cast<Uint8>(18);  c.Green = Cast<Uint8>(24);  c.Blue = Cast<Uint8>(20);  break;
            case 7: c.Red = Cast<Uint8>(218); c.Green = Cast<Uint8>(175); c.Blue = Cast<Uint8>(55);  break;
            case 8: c.Red = Cast<Uint8>(255); c.Green = Cast<Uint8>(95);  c.Blue = Cast<Uint8>(25);  break;
            default: c.Red = Cast<Uint8>(75); c.Green = Cast<Uint8>(82);  c.Blue = Cast<Uint8>(92);  break;
        }
        return c;
    }

    public func HasUnderglowHardware(veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(veh) {
            return false;
        }
        let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
        return IsDefined(vc) && vc.Cb2079HasUnderglowHardware();
    }

    public func ApplyLightChannelToVehicle(veh: ref<VehicleObject>, channelId: Int32, preset: Int32) -> Void {
        if !IsDefined(veh) || !veh.IsAttached() {
            return;
        }
        let gi: GameInstance = this.GetGameInstance();
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(gi));
        // Crash guard: never mutate vehicleController/gameLightComponent mid-appearance swap
        // (OnCb2079VehicleAppChangeRequest + backup callback will reapply all persisted light channels safely)
        if IsDefined(this.m_appSwapVehicle) && Equals(this.m_appSwapVehicle, veh) && nowSim < this.m_appSwapGuardUntilSim {
            return;
        }
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let driftSys: ref<Edgerunners2079DriftPhysicsSystem> = Edgerunners2079DriftPhysicsSystem.Get(gi);
        let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
        let slot: Int32 = IsDefined(stateSys) ? stateSys.GetSlotForRecord(veh.GetRecordID()) : -1;

        // Channel 3 (Underglow): drive ONLY our dedicated cb2079_underglow_{l,r,f,b} components
        if channelId == 3 {
            let applied: Int32 = 0;
            if IsDefined(vc) {
                if preset <= 0 {
                    let blackCol: Color;
                    applied = vc.Cb2079ApplyUnderglow(blackCol, false);
                } else {
                    let ugCol: Color = this.MakePresetColor(preset);
                    applied = vc.Cb2079ApplyUnderglow(ugCol, true);
                }
            }
            if preset > 0 && applied == 0 {
                let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
                if IsDefined(hudSys) {
                    hudSys.ShowBanner("NO UNDERGLOW HARDWARE ON THIS CHASSIS");
                }
            }
            return;
        }
        let acc: ref<vehicleController> = veh.GetAccessoryController();
        if !IsDefined(acc) {
            return;
        }
        let ugActive: Bool = false;
        let headPreset: Int32 = 0;
        if IsDefined(stateSys) && slot >= 0 && slot <= 63 {
            let ugP: Int32 = stateSys.GetSlotLightChannel(slot, 3);
            if ugP <= 0 { ugP = stateSys.GetFact(Cb2079Facts.SlotLightPreset(slot)); }
            ugActive = ugP > 0;
            headPreset = stateSys.GetSlotLightChannel(slot, 0);
            if headPreset <= 0 { headPreset = stateSys.GetFact(Cb2079Facts.SlotLightPreset(slot)); }
        }
        let nosActive: Bool = IsDefined(driftSys) && (driftSys.IsNosButtonHeld() || driftSys.GetNitrousActiveTimer() > 0.0);
        let purgeActive: Bool = IsDefined(driftSys) && driftSys.IsNosPurgeActive();

        if channelId == 0 {
            if preset <= 0 {
                acc.ResetLightParameters(vehicleELightType.Head, 0.0);
                acc.ResetLightColor(vehicleELightType.Head, 0.0);
                acc.ResetLightParameters(vehicleELightType.Default, 0.0);
                acc.ResetLightColor(vehicleELightType.Default, 0.0);
            } else {
                let ctrlPs: ref<vehicleControllerPS> = acc.GetPS() as vehicleControllerPS;
                if IsDefined(ctrlPs) && Equals(ctrlPs.GetHeadLightMode(), vehicleELightMode.Off) {
                    ctrlPs.SetHeadLightMode(vehicleELightMode.On);
                }
                let cHead: Color = this.MakePresetColor(preset);
                acc.SetLightParameters(vehicleELightType.Head, 1.0, cHead, 0.0);
                acc.SetLightColor(vehicleELightType.Head, cHead, 0.0, true);
                acc.ToggleLights(true, vehicleELightType.Head);
                acc.SetLightParameters(vehicleELightType.Default, 1.0, cHead, 0.0);
                acc.SetLightColor(vehicleELightType.Default, cHead, 0.0, true);
                acc.ToggleLights(true, vehicleELightType.Default);
            }
            // Re-assert disabled cb2079_* custom lights stay OFF whenever Default lights are touched!
            if IsDefined(vc) {
                vc.Cb2079EnforceIdleCustomLightsOff(ugActive, nosActive, purgeActive);
            }
            return;
        }
        if channelId == 1 {
            if preset <= 0 {
                acc.ResetLightParameters(vehicleELightType.Brake, 0.0);
                acc.ResetLightColor(vehicleELightType.Brake, 0.0);
                acc.ToggleLights(false, vehicleELightType.Brake);
                acc.ResetLightParameters(vehicleELightType.Reverse, 0.0);
                acc.ResetLightColor(vehicleELightType.Reverse, 0.0);
                acc.ToggleLights(false, vehicleELightType.Reverse);
            } else {
                let cTail: Color = this.MakePresetColor(preset);
                acc.SetLightParameters(vehicleELightType.Brake, 1.0, cTail, 0.0);
                acc.SetLightColor(vehicleELightType.Brake, cTail, 0.0, true);
                acc.ToggleLights(true, vehicleELightType.Brake);
                acc.SetLightParameters(vehicleELightType.Reverse, 1.0, cTail, 0.0);
                acc.SetLightColor(vehicleELightType.Reverse, cTail, 0.0, true);
                acc.ToggleLights(true, vehicleELightType.Reverse);
            }
            if IsDefined(vc) {
                vc.Cb2079EnforceIdleCustomLightsOff(ugActive, nosActive, purgeActive);
            }
            return;
        }
        // Channel 2: Interior
        if preset <= 0 {
            acc.ResetLightParameters(vehicleELightType.Interior, 0.0);
            acc.ResetLightColor(vehicleELightType.Interior, 0.0);
            return;
        }
        let cInt: Color = this.MakePresetColor(preset);
        acc.SetLightParameters(vehicleELightType.Interior, 1.0, cInt, 0.0);
        acc.SetLightColor(vehicleELightType.Interior, cInt, 0.0, true);
        acc.ToggleLights(true, vehicleELightType.Interior);
    }

    public func ApplyAllLightChannelsForSlot(veh: ref<VehicleObject>, slot: Int32) -> Void {
        if !IsDefined(veh) || slot < 0 || slot > 63 {
            return;
        }
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) {
            return;
        }
        let legacyLight: Int32 = stateSys.GetFact(Cb2079Facts.SlotLightPreset(slot));
        // Apply ch 1 (Taillights) before ch 0 (Headlights) so custom headlights always take precedence over Default
        let order: array<Int32>;
        ArrayPush(order, 1);
        ArrayPush(order, 0);
        ArrayPush(order, 2);
        ArrayPush(order, 3);
        let idx: Int32 = 0;
        while idx < 4 {
            let ch: Int32 = order[idx];
            let chPreset: Int32 = stateSys.GetSlotLightChannel(slot, ch);
            let effective: Int32 = chPreset > 0 ? chPreset : legacyLight;
            if effective > 0 {
                this.ApplyLightChannelToVehicle(veh, ch, effective);
            }
            idx += 1;
        }
    }

    public func ApplyLightPresetToVehicle(veh: ref<VehicleObject>, preset: Int32) -> Void {
        if !IsDefined(veh) {
            return;
        }
        this.ApplyLightChannelToVehicle(veh, 1, preset);
        this.ApplyLightChannelToVehicle(veh, 0, preset);
        this.ApplyLightChannelToVehicle(veh, 2, preset);
        this.ApplyLightChannelToVehicle(veh, 3, preset);
    }

    public func CycleCamberPreset() -> Int32 {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        let veh: ref<VehicleObject> = this.GetActivePlayerVehicle();
        if !IsDefined(veh) || !IsDefined(stateSys) {
            return 0;
        }
        let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
        if slot < 0 {
            return 0;
        }
        let curDeg: Int32 = stateSys.GetSlotCamber(slot);
        let nextCamber: Int32 = curDeg == 0 ? -3 : (curDeg == -3 ? -6 : (curDeg == -6 ? -10 : 0));
        stateSys.SetSlotCamberDeg(slot, nextCamber);
        this.ApplyCamberToVehicle(veh, nextCamber);
        if IsDefined(hudSys) {
            hudSys.ShowBanner("CAMBER " + this.GetCamberDisplayName(nextCamber) + " APPLIED");
        }
        return nextCamber;
    }

    public func ApplyCamberToVehicle(veh: ref<VehicleObject>, camberDeg: Int32) -> Void {
        if !IsDefined(veh) {
            return;
        }
        let wheelOffset: Int32 = 0;
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if IsDefined(stateSys) {
            let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
            if slot >= 0 && slot <= 63 {
                wheelOffset = stateSys.GetSlotWheelOffset(slot);
            }
        }
        this.ApplyWheelStanceToVehicle(veh, camberDeg, wheelOffset);
    }

    public func ApplyWheelStanceToVehicle(veh: ref<VehicleObject>, camberDeg: Int32, wheelOffsetStep: Int32) -> Void {
        if !IsDefined(veh) {
            return;
        }
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        let slot: Int32 = IsDefined(stateSys) ? stateSys.GetSlotForRecord(veh.GetRecordID()) : -1;
        let rCam: Int32 = this.GetTuneAxlesUnlinked(veh, slot) ? this.GetTuneRearCamber(veh, slot) : camberDeg;
        let rOff: Int32 = this.GetTuneAxlesUnlinked(veh, slot) ? this.GetTuneRearOffset(veh, slot) : wheelOffsetStep;
        let fRide: Int32 = this.GetTuneFrontRideHeight(veh, slot);
        let rRide: Int32 = this.GetTuneAxlesUnlinked(veh, slot) ? this.GetTuneRearRideHeight(veh, slot) : fRide;
        this.ApplyWheelStanceToVehicleDual(veh, camberDeg, rCam, wheelOffsetStep, rOff, fRide, rRide);
    }

    public func ApplyWheelStanceToVehicleEx(veh: ref<VehicleObject>, camberDeg: Int32, wheelOffsetStep: Int32, rideHeightStep10mm: Int32) -> Void {
        this.ApplyWheelStanceToVehicleDual(veh, camberDeg, camberDeg, wheelOffsetStep, wheelOffsetStep, rideHeightStep10mm, rideHeightStep10mm);
    }

    public func ApplyWheelStanceToVehicleDual(veh: ref<VehicleObject>, fCamDeg: Int32, rCamDeg: Int32, fOffStep: Int32, rOffStep: Int32, fRideStep10mm: Int32, rRideStep10mm: Int32) -> Void {
        this.ApplyWheelStanceToVehicleDualWithWheelieDelta(veh, fCamDeg, rCamDeg, fOffStep, rOffStep, fRideStep10mm, rRideStep10mm, 0.0, 0.0);
    }

    public func ApplyDualStanceForVehicleWithWheelieDelta(veh: ref<VehicleObject>, slot: Int32, wheelieFrontZ: Float, wheelieRearZ: Float) -> Void {
        if !IsDefined(veh) { return; }
        let fCam: Int32 = this.GetTuneFrontCamber(veh, slot);
        let rCam: Int32 = this.GetTuneRearCamber(veh, slot);
        let fOff: Int32 = this.GetTuneFrontOffset(veh, slot);
        let rOff: Int32 = this.GetTuneRearOffset(veh, slot);
        let fRide: Int32 = this.GetTuneFrontRideHeight(veh, slot);
        let rRide: Int32 = this.GetTuneRearRideHeight(veh, slot);
        this.ApplyWheelStanceToVehicleDualWithWheelieDelta(veh, fCam, rCam, fOff, rOff, fRide, rRide, wheelieFrontZ, wheelieRearZ);
    }

    private func ApplyWheelStanceToVehicleDualWithWheelieDelta(veh: ref<VehicleObject>, fCamDeg: Int32, rCamDeg: Int32, fOffStep: Int32, rOffStep: Int32, fRideStep10mm: Int32, rRideStep10mm: Int32, wheelieFrontZ: Float, wheelieRearZ: Float) -> Void {
        if !IsDefined(veh) {
            return;
        }
        let cFCam: Int32 = Clamp(fCamDeg, -30, 30);
        let cRCam: Int32 = Clamp(rCamDeg, -30, 30);
        let cFOff: Int32 = Clamp(fOffStep, -10, 20);
        let cROff: Int32 = Clamp(rOffStep, -10, 20);
        let cFRide: Int32 = Clamp(fRideStep10mm, -25, 50);
        let cRRide: Int32 = Clamp(rRideStep10mm, -25, 50);
        let feat: ref<AnimFeature_CamberData> = new AnimFeature_CamberData();
        let rfOff: Vector4;
        let lfOff: Vector4;
        let rbOff: Vector4;
        let lbOff: Vector4;
        let vRec: wref<Vehicle_Record> = TweakDBInterface.GetVehicleRecord(veh.GetRecordID());

        // Preserve factory vRec camber base offsets across 0 deg and +-1 deg (eliminates lateral jump at 0 -> +-1)
        if IsDefined(vRec) {
            let rfBase: Vector3 = vRec.RightFrontCamberOffset();
            let lfBase: Vector3 = vRec.LeftFrontCamberOffset();
            let rbBase: Vector3 = vRec.RightBackCamberOffset();
            let lbBase: Vector3 = vRec.LeftBackCamberOffset();
            rfOff.X = rfBase.X; rfOff.Y = rfBase.Y; rfOff.Z = rfBase.Z;
            lfOff.X = lfBase.X; lfOff.Y = lfBase.Y; lfOff.Z = lfBase.Z;
            rbOff.X = rbBase.X; rbOff.Y = rbBase.Y; rbOff.Z = rbBase.Z;
            lbOff.X = lbBase.X; lbOff.Y = lbBase.Y; lbOff.Z = lbBase.Z;
        }

        let metric: Cb2079ChassisMetric = Edgerunners2079ChassisMetrics.GetForVehicle(veh);
        let rFrontM: Float = MaxF(0.20, metric.rFront);
        let rRearM: Float = MaxF(0.20, metric.rRear);
        let wbM: Float = MaxF(1.30, metric.wheelbaseM);

        // Front axle camber (preserve factory vRec camber when 0 deg; geometric sin(deg) lateral tuck)
        if cFCam == 0 {
            if IsDefined(vRec) {
                feat.rightFrontCamber = vRec.RightFrontCamber();
                feat.leftFrontCamber = vRec.LeftFrontCamber();
            }
        } else {
            let fDegF: Float = Cast<Float>(cFCam);
            feat.leftFrontCamber = -fDegF;
            feat.rightFrontCamber = fDegF;
            let fTuck: Float = ClampF(-rFrontM * SinF(Deg2Rad(fDegF)) * 0.35, -0.075, 0.075);
            rfOff.X -= fTuck;
            lfOff.X += fTuck;
        }

        // Rear axle camber (preserve factory vRec camber when 0 deg; geometric sin(deg) lateral tuck)
        if cRCam == 0 {
            if IsDefined(vRec) {
                feat.rightBackCamber = vRec.RightBackCamber();
                feat.leftBackCamber = vRec.LeftBackCamber();
            }
        } else {
            let rDegF: Float = Cast<Float>(cRCam);
            feat.leftBackCamber = -rDegF;
            feat.rightBackCamber = rDegF;
            let rTuck: Float = ClampF(-rRearM * SinF(Deg2Rad(rDegF)) * 0.35, -0.075, 0.075);
            rbOff.X -= rTuck;
            lbOff.X += rTuck;
        }

        // Lateral wheel spacer polarity (-1.0 -> left -X outboard, right +X outboard; 5mm/step -> -50..+100mm)
        let kWheelOffsetOutboardSign: Float = -1.0;
        let fLatDelta: Float = Cast<Float>(cFOff) * 0.005 * kWheelOffsetOutboardSign;
        let rLatDelta: Float = Cast<Float>(cROff) * 0.005 * kWheelOffsetOutboardSign;
        lfOff.X += fLatDelta;
        rfOff.X -= fLatDelta;
        lbOff.X += rLatDelta;
        rbOff.X -= rLatDelta;

        // Exact visual tire outer radius from the ACTUALLY ENABLED tire mesh & axle-stand lift parity
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        let slot: Int32 = IsDefined(stateSys) ? stateSys.GetSlotForRecord(veh.GetRecordID()) : -1;
        let targetWs: Int32 = this.GetTuneWheelSize(veh, slot);
        let targetSw: Int32 = this.GetTuneTireSidewall(veh, slot);
        let targetRs: Int32 = this.GetTuneRimStyle(veh, slot);
        let targetSp: Int32 = this.GetTuneSpinnerStyle(veh, slot);
        let effRs: Int32 = targetRs;
        if effRs == 0 && targetSp > 0 {
            if targetSp == 2 && IsDefined(veh.FindComponentByName(n"cb2079_rim_6_std_fl") as IPlacedComponent) {
                effRs = 6;
            } else if IsDefined(veh.FindComponentByName(n"cb2079_rim_5_std_fl") as IPlacedComponent) {
                effRs = 5;
            }
        }
        if effRs >= 1 {
            let rimCk: CName = StringToName("cb2079_rim_" + IntToString(effRs) + "_std_fl");
            if !IsDefined(veh.FindComponentByName(rimCk) as IPlacedComponent) {
                effRs = 0;
            }
        }
        let hasCustomTsw: Bool = false;
        if targetSw >= 1 && targetSw <= 3 {
            let tswCkTag: String = targetSw == 1 ? "thin" : (targetSw == 2 ? "thick" : "knob");
            hasCustomTsw = IsDefined(veh.FindComponentByName(StringToName("cb2079_tsw_" + tswCkTag + "_std_fl")) as IPlacedComponent);
        }
        let hasScaledKitWheels: Bool = false;
        if targetWs == 1 {
            hasScaledKitWheels = IsDefined(veh.FindComponentByName(n"cb2079_wheel_sm_fl") as IPlacedComponent) && IsDefined(veh.FindComponentByName(n"cb2079_tire_sm_fl") as IPlacedComponent);
        } else if targetWs == 2 {
            hasScaledKitWheels = IsDefined(veh.FindComponentByName(n"cb2079_wheel_lg_fl") as IPlacedComponent) && IsDefined(veh.FindComponentByName(n"cb2079_tire_lg_fl") as IPlacedComponent);
        }
        let rimScF: Float = metric.rimScaleFront > 0.10 ? metric.rimScaleFront : (rFrontM * 0.8378 / 0.2995);
        let rimScR: Float = metric.rimScaleRear > 0.10 ? metric.rimScaleRear : (rRearM * 0.8378 / 0.2995);
        let rVisFront: Float = rFrontM;
        let rVisRear: Float = rRearM;
        if hasCustomTsw {
            let tswRefR: Float = targetSw == 1 ? 0.3140 : (targetSw == 2 ? 0.3926 : 0.4850);
            rVisFront = tswRefR * rimScF;
            rVisRear = tswRefR * rimScR;
        } else if targetSw == 0 && effRs == 0 && hasScaledKitWheels {
            let wsMul: Float = targetWs == 1 ? 0.85 : 1.12;
            rVisFront = wsMul * rFrontM;
            rVisRear = wsMul * rRearM;
        }
        let spawnedClass: Int32 = (slot >= 1 && slot <= 4 && IsDefined(stateSys)) ? stateSys.GetPhysicsRadiusClassFromRecord(veh.GetRecordID()) : 0;
        let spawnedMul: Float = spawnedClass == 1 ? 0.85 : (spawnedClass == 2 ? 1.12 : (spawnedClass == 3 ? 1.32 : 1.0));
        let deltaRFront: Float = rVisFront - spawnedMul * rFrontM;
        let deltaRRear: Float = rVisRear - spawnedMul * rRearM;

        // True Asymmetric Front vs Rear Ride Height + Axle-Stand Tire Growth Lift via deformation_rig:
        // Positive tire growth lifts body + wheel_slots together (keeping wheels concentric in arches & tire bottom == 0.000m).
        let minFrontLift: Float = -MaxF(0.06, rFrontM * 0.48);
        let minRearLift: Float = -MaxF(0.06, rRearM * 0.48);
        let fLift: Float = ClampF(Cast<Float>(cFRide) * 0.010, minFrontLift, 0.50);
        let rLift: Float = ClampF(Cast<Float>(cRRide) * 0.010, minRearLift, 0.50);
        let appliedBodyF: Float = ClampF(fLift + deltaRFront, minFrontLift, 0.65);
        let appliedBodyR: Float = ClampF(rLift + deltaRRear, minRearLift, 0.65);
        let rig: wref<IPlacedComponent> = veh.FindComponentByName(n"deformation_rig") as IPlacedComponent;
        if IsDefined(rig) {
            let rigPos: Vector4;
            let rigRot: Quaternion;
            if AbsF(appliedBodyF) < 0.0005 && AbsF(appliedBodyR) < 0.0005 {
                rigPos.X = 0.0; rigPos.Y = 0.0; rigPos.Z = 0.0; rigPos.W = 1.0;
                rigRot.i = 0.0; rigRot.j = 0.0; rigRot.k = 0.0; rigRot.r = 1.0;
            } else {
                let avgLift: Float = (appliedBodyF + appliedBodyR) * 0.5;
                let pitchRad: Float = ClampF(AtanF(appliedBodyF - appliedBodyR, wbM), -0.28, 0.28);
                let halfP: Float = pitchRad * 0.5;
                rigPos.X = 0.0; rigPos.Y = 0.0; rigPos.Z = avgLift; rigPos.W = 1.0;
                rigRot.i = SinF(halfP); rigRot.j = 0.0; rigRot.k = 0.0; rigRot.r = CosF(halfP);
            }
            rig.SetLocalTransform(rigPos, rigRot);
        }

        // Compensate wheel bones in wheel_data so world tire bottom == 0.000m across all lift/slam/sidewall modes
        // (at fLift == 0 & deltaR >= 0, wheelOffZ == 0.000m so wheels stay concentric in arches!)
        let wheelOffZF: Float = deltaRFront - appliedBodyF + wheelieFrontZ;
        let wheelOffZR: Float = deltaRRear - appliedBodyR + wheelieRearZ;
        rfOff.Z += wheelOffZF;
        lfOff.Z += wheelOffZF;
        rbOff.Z += wheelOffZR;
        lbOff.Z += wheelOffZR;
        feat.rightFrontCamberOffset = rfOff;
        feat.leftFrontCamberOffset = lfOff;
        feat.rightBackCamberOffset = rbOff;
        feat.leftBackCamberOffset = lbOff;
        AnimationControllerComponent.ApplyFeatureToReplicate(veh, n"wheel_data", feat);
        this.SyncSpinnerWheelOffset(veh, cFOff);
    }

    public func SetSlotRideHeightMm5(slot: Int32, step10mm: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > 63 {
            return false;
        }
        let clamped: Int32 = Clamp(step10mm, -25, 50);
        stateSys.SetSlotRideHeightMm5(slot, clamped);
        if !stateSys.GetSlotAxlesUnlinked(slot) {
            stateSys.SetSlotRearRideHeightMm5(slot, clamped);
        }
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            this.ApplyDualStanceForVehicle(liveVeh, slot);
        }
        return true;
    }

    public func AdjustSlotRideHeightMm5(slot: Int32, delta: Int32) -> Int32 {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > 63 {
            return 0;
        }
        let nextVal: Int32 = Clamp(stateSys.GetSlotRideHeightMm5(slot) + delta, -25, 50);
        this.SetSlotRideHeightMm5(slot, nextVal);
        return nextVal;
    }

    public func SetSlotSpinnerStyle(slot: Int32, style: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > 63 || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let clamped: Int32 = Clamp(style, 0, 6);
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if clamped > 0 && IsDefined(liveVeh) {
            let vcCheck: ref<VehicleComponent> = liveVeh.GetVehicleComponent();
            if IsDefined(vcCheck) && !vcCheck.Cb2079HasSpinnerStyle(clamped) {
                return false;
            }
        }
        stateSys.SetSlotSpinnerStyle(slot, clamped);
        if IsDefined(liveVeh) {
            this.ApplyWheelSizeForSlotToVehicle(liveVeh, slot);
        }
        return true;
    }

    public func SetSlotSpinnerSpeedPct(slot: Int32, pct: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > 63 {
            return false;
        }
        stateSys.SetSlotSpinnerSpeedPct(slot, Clamp(pct, -300, 300));
        return true;
    }

    public func AdjustSlotSpinnerSpeedPct(slot: Int32, deltaPct: Int32) -> Int32 {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > 63 {
            return 100;
        }
        let nextVal: Int32 = Clamp(stateSys.GetSlotSpinnerSpeedPct(slot) + deltaPct, -300, 300);
        stateSys.SetSlotSpinnerSpeedPct(slot, nextVal);
        return nextVal;
    }

    public func GetWheelOffsetDisplayName(offsetStep: Int32) -> String {
        let clamped: Int32 = Clamp(offsetStep, -10, 20);
        let mm: Int32 = clamped * 5;
        if clamped > 0 {
            return "+" + IntToString(mm) + "mm (POKE)";
        }
        if clamped < 0 {
            return IntToString(mm) + "mm (TUCK)";
        }
        return "0mm (STOCK)";
    }

    public func SetSlotWheelOffset(slot: Int32, offsetStep: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > 63 {
            return false;
        }
        let clamped: Int32 = Clamp(offsetStep, -10, 20);
        stateSys.SetSlotWheelOffset(slot, clamped);
        if !stateSys.GetSlotAxlesUnlinked(slot) {
            stateSys.SetSlotRearWheelOffset(slot, clamped);
        }
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            this.ApplyDualStanceForVehicle(liveVeh, slot);
        }
        return true;
    }

    public func AdjustSlotWheelOffset(slot: Int32, delta: Int32) -> Int32 {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > 63 {
            return 0;
        }
        let nextVal: Int32 = Clamp(stateSys.GetSlotWheelOffset(slot) + delta, -10, 20);
        this.SetSlotWheelOffset(slot, nextVal);
        return nextVal;
    }

    public func GetBodykitMaxIndex(slot: Int32) -> Int32 {
        if slot >= 0 && slot <= 4 {
            return 5;
        }
        return 3;
    }

    public func GetBodykitDisplayName(slot: Int32, kitIdx: Int32) -> String {
        if kitIdx <= 0 {
            return "STOCK";
        }
        if slot == 0 || slot == 1 {
            switch kitIdx {
                case 1: return "STREET DUCKTAIL";
                case 2: return "TOUGE WIDEBODY TE37";
                case 3: return "TUNER GT 10-SPOKE";
                case 4: return "CYBER TURBOFAN";
                default: return "DUB SPINNER";
            }
        } else if slot == 2 {
            switch kitIdx {
                case 1: return "RALLY GROUP-B FLARES";
                case 2: return "TARMAC GT WING";
                case 3: return "STREET MESH SPEC";
                case 4: return "CYBER TURBOFAN";
                default: return "CYBER SPINNER";
            }
        } else if slot == 3 {
            switch kitIdx {
                case 1: return "INTERCEPTOR LOUVERS";
                case 2: return "MUSCLE WIDEBODY";
                case 3: return "PURSUIT GT WING";
                case 4: return "CYBER TURBOFAN";
                default: return "DUB SPINNER";
            }
        } else if slot == 4 {
            switch kitIdx {
                case 1: return "ROCKET DUCKTAIL";
                case 2: return "TOUGE TE37 WIDEBODY";
                case 3: return "DRIFT TUNER GT";
                case 4: return "CYBER TURBOFAN";
                default: return "CYBER SPINNER";
            }
        }
        return "KIT #" + IntToString(kitIdx);
    }

    public func CycleBodykitAppearance() -> Int32 {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        let veh: ref<VehicleObject> = this.GetActivePlayerVehicle();
        if !IsDefined(veh) || !IsDefined(stateSys) {
            return 0;
        }
        let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
        if slot < 0 {
            return 0;
        }
        let modCount: Int32 = this.GetBodykitMaxIndex(slot) + 1;
        let nextKit: Int32 = (stateSys.GetFact(Cb2079Facts.SlotBodykit(slot)) + 1) % modCount;
        stateSys.SetFact(Cb2079Facts.SlotBodykit(slot), nextKit);
        this.ApplyBodykitToVehicle(veh, slot, nextKit);
        if IsDefined(hudSys) {
            hudSys.ShowBanner("BODYKIT: " + this.GetBodykitDisplayName(slot, nextKit));
        }
        return nextKit;
    }

    public func ApplyBodykitToVehicle(veh: ref<VehicleObject>, slot: Int32, kitIdx: Int32) -> Void {
        if !IsDefined(veh) {
            return;
        }
        if kitIdx <= 0 {
            let rec: wref<Vehicle_Record> = TweakDBInterface.GetVehicleRecord(veh.GetRecordID());
            if IsDefined(rec) && NotEquals(rec.AppearanceName(), n"") {
                let gi0: GameInstance = this.GetGameInstance();
                let nowSim0: Float = EngineTime.ToFloat(GameInstance.GetSimTime(gi0));
                this.m_appSwapVehicle = veh;
                this.m_appSwapGuardUntilSim = nowSim0 + 0.30;
                veh.ScheduleAppearanceChange(rec.AppearanceName());
                let stateSys0: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi0);
                let ps0: ref<VehicleComponentPS> = veh.GetVehiclePS();
                let hoodOpen0: Bool = IsDefined(ps0) && Equals(ps0.GetDoorState(EVehicleDoor.hood), VehicleDoorState.Open);
                let camberLvl0: Int32 = (IsDefined(stateSys0) && slot >= 0 && slot <= 63) ? stateSys0.GetSlotCamber(slot) : 0;
                let wheelOff0: Int32 = (IsDefined(stateSys0) && slot >= 0 && slot <= 63) ? stateSys0.GetSlotWheelOffset(slot) : 0;
                let ugPreset0: Int32 = 0;
                if IsDefined(stateSys0) && slot >= 0 && slot <= 63 {
                    ugPreset0 = stateSys0.GetSlotLightChannel(slot, 3);
                    if ugPreset0 <= 0 {
                        ugPreset0 = stateSys0.GetFact(Cb2079Facts.SlotLightPreset(slot));
                    }
                }
                if camberLvl0 != 0 || wheelOff0 != 0 || ugPreset0 > 0 || hoodOpen0 || (slot >= 0 && slot <= 63) {
                    let cb0: ref<Cb2079ReapplyCamberCallback> = new Cb2079ReapplyCamberCallback();
                    cb0.vehicle = veh;
                    cb0.slot = slot;
                    cb0.camberLevel = camberLvl0;
                    cb0.wheelOffset = wheelOff0;
                    cb0.underglowPreset = ugPreset0;
                    GameInstance.GetDelaySystem(gi0).DelayCallback(cb0, 0.35, false);
                }
            }
            return;
        }
        let appName: CName = n"default";
        if slot == 0 || slot == 1 {
            switch kitIdx {
                case 1: appName = n"cb2079_maimai_street_ducktail"; break;
                case 2: appName = n"cb2079_maimai_touge_te37"; break;
                case 3: appName = n"cb2079_maimai_tuner_gt"; break;
                case 4: appName = n"cb2079_maimai_cyber_turbo"; break;
                default: appName = n"cb2079_maimai_dub_spinner"; break;
            }
        } else if slot == 2 {
            switch kitIdx {
                case 1: appName = n"cb2079_galena_rally_groupb"; break;
                case 2: appName = n"cb2079_galena_tarmac_gt"; break;
                case 3: appName = n"cb2079_galena_street_mesh"; break;
                case 4: appName = n"cb2079_galena_cyber_turbo"; break;
                default: appName = n"cb2079_galena_cyber_spinner"; break;
            }
        } else if slot == 3 {
            switch kitIdx {
                case 1: appName = n"cb2079_hella_interceptor"; break;
                case 2: appName = n"cb2079_hella_muscle_wide"; break;
                case 3: appName = n"cb2079_hella_pursuit_gt"; break;
                case 4: appName = n"cb2079_hella_cyber_turbo"; break;
                default: appName = n"cb2079_hella_dub_spinner"; break;
            }
        } else if slot == 4 {
            switch kitIdx {
                case 1: appName = n"cb2079_hozuki_rocket_ducktail"; break;
                case 2: appName = n"cb2079_hozuki_touge_te37"; break;
                case 3: appName = n"cb2079_hozuki_drift_tuner"; break;
                case 4: appName = n"cb2079_hozuki_cyber_turbo"; break;
                default: appName = n"cb2079_hozuki_cyber_spinner"; break;
            }
        }
        if NotEquals(appName, n"default") {
            let gi: GameInstance = this.GetGameInstance();
            let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(gi));
            if Equals(this.m_spinnerVehicle, veh) {
                this.InvalidateSpinnerComponentCache();
            }
            this.m_appSwapVehicle = veh;
            this.m_appSwapGuardUntilSim = nowSim + 0.30;
            veh.ScheduleAppearanceChange(appName);
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
            let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
            let hoodOpen: Bool = IsDefined(ps) && Equals(ps.GetDoorState(EVehicleDoor.hood), VehicleDoorState.Open);
            let camberLvl: Int32 = 0;
            let wheelOff: Int32 = 0;
            let ugPreset: Int32 = 0;
            if IsDefined(stateSys) && slot >= 0 && slot <= 63 {
                camberLvl = stateSys.GetSlotCamber(slot);
                wheelOff = stateSys.GetSlotWheelOffset(slot);
                ugPreset = stateSys.GetSlotLightChannel(slot, 3);
                if ugPreset <= 0 {
                    ugPreset = stateSys.GetFact(Cb2079Facts.SlotLightPreset(slot));
                }
            }
            if camberLvl != 0 || wheelOff != 0 || ugPreset > 0 || hoodOpen || (slot >= 0 && slot <= 63) {
                let cb: ref<Cb2079ReapplyCamberCallback> = new Cb2079ReapplyCamberCallback();
                cb.vehicle = veh;
                cb.slot = slot;
                cb.camberLevel = camberLvl;
                cb.wheelOffset = wheelOff;
                cb.underglowPreset = ugPreset;
                GameInstance.GetDelaySystem(gi).DelayCallback(cb, 0.35, false);
            }
        }
    }

    public func GetStanceDisplayName(stance: Int32) -> String {
        switch stance {
            case 1: return "SLAMMED";
            case 2: return "LIFTED";
            default: return "STOCK";
        }
    }

    private func SwapSlotVehicleRecord(slot: Int32, nextRec: String, bannerOnUnmounted: String) -> Void {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) {
            return;
        }
        let mountedVeh: ref<VehicleObject> = this.GetActivePlayerVehicle();
        let isMountedInSlot: Bool = IsDefined(mountedVeh) && stateSys.GetSlotForRecord(mountedVeh.GetRecordID()) == slot;
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);

        if isMountedInSlot {
            let player: ref<PlayerPuppet> = GetPlayer(gi);
            if IsDefined(player) && mountedVeh.IsPlayerMounted() {
                mountedVeh.ForceBrakesUntilStoppedOrFor(1.0);
                let ws: ref<WorkspotGameSystem> = GameInstance.GetWorkspotSystem(gi);
                if IsDefined(ws) {
                    let zeroPos: Vector4;
                    let identQuat: Quaternion;
                    identQuat.r = 1.0;
                    ws.UnmountFromVehicle(mountedVeh, player, true, zeroPos, identQuat, n"seat_front_left");
                }
            }
            stateSys.RevokeAllRecordsForSlot(slot);
            let vs: ref<VehicleSystem> = GameInstance.GetVehicleSystem(gi);
            if IsDefined(vs) {
                vs.EnablePlayerVehicle(nextRec, true, false);
                vs.SpawnPlayerVehicle(gamedataVehicleType.Car, TDBID.Create(nextRec), false);
            }
        } else {
            stateSys.RevokeAllRecordsForSlot(slot);
            let vs2: ref<VehicleSystem> = GameInstance.GetVehicleSystem(gi);
            if IsDefined(vs2) {
                vs2.EnablePlayerVehicle(nextRec, true, false);
            }
            if IsDefined(liveVeh) && NotEquals(bannerOnUnmounted, "") {
                let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
                if IsDefined(hudSys) {
                    hudSys.ShowBanner(bannerOnUnmounted);
                }
            }
        }
    }

    public func SetSlotStancePreset(slot: Int32, stance: Int32) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) || slot < 1 || slot > 4 || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let clamped: Int32 = Clamp(stance, 0, 2);
        stateSys.SetFact(Cb2079Facts.SlotStance(slot), clamped);
        // Sync live ride height slider with preset: STOCK=0mm (0), SLAMMED=-60mm (-6), LIFTED=+110mm (+11)
        let syncedRh: Int32 = clamped == 1 ? -6 : (clamped == 2 ? 11 : 0);
        stateSys.SetSlotRideHeightMm5(slot, syncedRh);
        if !stateSys.GetSlotAxlesUnlinked(slot) {
            stateSys.SetSlotRearRideHeightMm5(slot, syncedRh);
        }

        // Stance and Camber are independent: preserve player's exact camber angle and unlinked rear!
        let curTier: Int32 = stateSys.GetSlotTier(slot);
        let curWs: Int32 = stateSys.GetSlotWheelSize(slot);
        let curSw: Int32 = stateSys.GetSlotTireSidewall(slot);
        let nextRec: String = stateSys.GetRecordStringForSlotConfig(slot, curTier, clamped, curWs, curSw);
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            this.ApplyDualStanceForVehicle(liveVeh, slot);
        }
        this.SwapSlotVehicleRecord(slot, nextRec, "STANCE: " + this.GetStanceDisplayName(clamped) + " - RE-SUMMON FOR RIDE HEIGHT");
        return true;
    }

    public func GetWheelSizeDisplayName(ws: Int32) -> String {
        switch ws {
            case 1: return "SMALL (0.85x)";
            case 2: return "BIG (1.12x)";
            default: return "STOCK (1.00x)";
        }
    }

    public func GetTireSidewallDisplayName(sw: Int32) -> String {
        switch sw {
            case 1: return "ULTRA THIN";
            case 2: return "THICK";
            case 3: return "KNOBBY OFF-ROAD";
            default: return "NORMAL";
        }
    }

    public func GetRimStyleDisplayName(rs: Int32) -> String {
        switch rs {
            case 1: return "TE37 6-SPOKE";
            case 2: return "BBS MESH";
            case 3: return "TUNER 10-SPOKE";
            case 4: return "CYBER TURBOFAN";
            case 5: return "DUB CHROME";
            case 6: return "CYBER TRI-BLADE";
            case 7: return "PAINTED STEELIE";
            case 8: return "RAW STEELIE";
            default: return "OEM STOCK";
        }
    }

    public func GetDecalStyleName(style: Int32) -> String {
        switch style {
            case 1: return "RACING STRIPES";
            case 2: return "NUMBER PLATE 79";
            case 3: return "CYBER EMBLEM";
            case 4: return "DRIFT SLASH";
            default: return "NONE";
        }
    }

    public func GetDecalSizeName(sizeIdx: Int32) -> String {
        switch sizeIdx {
            case 1: return "SM (0.75x)";
            case 2: return "LG (1.18x)";
            default: return "MD (1.00x)";
        }
    }

    public func GetDecalZoneName(zone: Int32) -> String {
        switch zone {
            case 1: return "ROOF";
            case 2: return "LEFT DOOR";
            case 3: return "RIGHT DOOR";
            default: return "HOOD";
        }
    }

    public func ApplyDecalsForSlotToVehicle(veh: ref<VehicleObject>, slot: Int32) -> Void {
        if !IsDefined(veh) || slot < 0 || slot > 63 {
            return;
        }
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
        if !IsDefined(stateSys) || !IsDefined(vc) {
            return;
        }
        let stockOn: Bool = stateSys.GetSlotStockDecalsEnabled(slot);
        if !stockOn || stateSys.GetSlotPaint(slot) > 0 {
            vc.Cb2079SetStockDecalsEnabled(stockOn);
        }
        if slot >= 1 && slot <= 4 {
            let style: Int32 = stateSys.GetSlotDecalStyle(slot);
            if style > 0 {
                vc.Cb2079ApplyDecals(
                    slot,
                    style,
                    stateSys.GetSlotDecalSize(slot),
                    stateSys.GetSlotDecalZone(slot),
                    stateSys.GetSlotDecalU(slot),
                    stateSys.GetSlotDecalV(slot),
                    stateSys.GetSlotDecalN(slot),
                    stateSys.GetSlotDecalRot(slot)
                );
            }
        }
    }

    public func ApplyWheelSizeForSlotToVehicle(veh: ref<VehicleObject>, slot: Int32) -> Void {
        if !IsDefined(veh) || slot < 0 || slot > 63 {
            return;
        }
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
        if !IsDefined(stateSys) || !IsDefined(vc) {
            return;
        }
        let ws: Int32 = stateSys.GetSlotWheelSize(slot);
        let sw: Int32 = stateSys.GetSlotTireSidewall(slot);
        let rs: Int32 = stateSys.GetSlotRimStyle(slot);
        let sp: Int32 = stateSys.GetSlotSpinnerStyle(slot);
        if (slot >= 1 && slot <= 4) || vc.Cb2079HasCustomWheelHardware() || vc.Cb2079HasWheelSizeHardware() || vc.Cb2079HasSpinnerComponents() {
            vc.Cb2079ApplyWheelAndSidewallEx(slot, ws, sw, rs, sp);
        }
        if sp > 0 && vc.Cb2079HasSpinnerStyle(sp) {
            this.InvalidateSpinnerComponentCache();
            this.EnsureSpinnerLoopForVehicle(veh);
        } else if Equals(this.m_spinnerVehicle, veh) {
            this.StopSpinnerTickLoop();
        }
        this.ApplyDualStanceForVehicle(veh, slot);
    }

    public func SetSlotStockDecalsEnabled(slot: Int32, enabled: Bool) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > 63 {
            return false;
        }
        stateSys.SetSlotStockDecalsEnabled(slot, enabled);
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            let paintIdx: Int32 = stateSys.GetSlotPaint(slot);
            if paintIdx > 0 {
                this.ApplyPaintPresetToVehicle(liveVeh, paintIdx);
            } else {
                let vc: ref<VehicleComponent> = liveVeh.GetVehicleComponent();
                if IsDefined(vc) {
                    vc.Cb2079SetStockDecalsEnabled(enabled);
                }
            }
        }
        return true;
    }

    public func SetSlotDecalStyle(slot: Int32, style: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 1 || slot > 4 {
            return false;
        }
        let clamped: Int32 = Clamp(style, 0, 4);
        stateSys.SetFact(Cb2079Facts.SlotDecal(slot), clamped);
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            let vc: ref<VehicleComponent> = liveVeh.GetVehicleComponent();
            if IsDefined(vc) {
                vc.Cb2079ApplyDecals(
                    slot,
                    clamped,
                    stateSys.GetSlotDecalSize(slot),
                    stateSys.GetSlotDecalZone(slot),
                    stateSys.GetSlotDecalU(slot),
                    stateSys.GetSlotDecalV(slot),
                    stateSys.GetSlotDecalN(slot),
                    stateSys.GetSlotDecalRot(slot)
                );
            }
        }
        return true;
    }

    public func SetSlotDecalSize(slot: Int32, sizeIdx: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 1 || slot > 4 {
            return false;
        }
        stateSys.SetFact(Cb2079Facts.SlotDecalSize(slot), Clamp(sizeIdx, 0, 2));
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            this.ApplyDecalsForSlotToVehicle(liveVeh, slot);
        }
        return true;
    }

    public func SetSlotDecalZone(slot: Int32, zone: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 1 || slot > 4 {
            return false;
        }
        stateSys.SetFact(Cb2079Facts.SlotDecalZone(slot), Clamp(zone, 0, 3));
        stateSys.ResetSlotDecalTransform(slot);
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            this.ApplyDecalsForSlotToVehicle(liveVeh, slot);
        }
        return true;
    }

    // axis: 0=U, 1=V, 2=N, 3=ROT (direct value setter for clickable stepped sliders)
    public func SetSlotDecalAxis(slot: Int32, axis: Int32, targetVal: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 1 || slot > 4 {
            return false;
        }
        let zone: Int32 = stateSys.GetSlotDecalZone(slot);
        let dfAxis: Cb2079DecalPanelFrame = Edgerunners2079ChassisMetrics.GetBeaterDecalFrame(slot, zone);
        let uLim: Int32 = Max(1, dfAxis.uLim);
        let vLim: Int32 = Max(1, dfAxis.vLim);
        if axis == 0 {
            stateSys.SetFact(Cb2079Facts.SlotDecalU(slot), Clamp(targetVal, -uLim, uLim));
        } else if axis == 1 {
            stateSys.SetFact(Cb2079Facts.SlotDecalV(slot), Clamp(targetVal, -vLim, vLim));
        } else if axis == 2 {
            stateSys.SetFact(Cb2079Facts.SlotDecalN(slot), Clamp(targetVal, -2, 4));
        } else if axis == 3 {
            stateSys.SetFact(Cb2079Facts.SlotDecalRot(slot), Clamp(targetVal, -12, 12));
        }
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            this.ApplyDecalsForSlotToVehicle(liveVeh, slot);
        }
        return true;
    }

    // axis: 0=U, 1=V, 2=N, 3=ROT
    public func NudgeSlotDecal(slot: Int32, axis: Int32, delta: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 1 || slot > 4 {
            return false;
        }
        let zone: Int32 = stateSys.GetSlotDecalZone(slot);
        let dfAxis: Cb2079DecalPanelFrame = Edgerunners2079ChassisMetrics.GetBeaterDecalFrame(slot, zone);
        let uLim: Int32 = Max(1, dfAxis.uLim);
        let vLim: Int32 = Max(1, dfAxis.vLim);
        if axis == 0 {
            stateSys.SetFact(Cb2079Facts.SlotDecalU(slot), Clamp(stateSys.GetSlotDecalU(slot) + delta, -uLim, uLim));
        } else if axis == 1 {
            stateSys.SetFact(Cb2079Facts.SlotDecalV(slot), Clamp(stateSys.GetSlotDecalV(slot) + delta, -vLim, vLim));
        } else if axis == 2 {
            stateSys.SetFact(Cb2079Facts.SlotDecalN(slot), Clamp(stateSys.GetSlotDecalN(slot) + delta, -2, 4));
        } else if axis == 3 {
            let nextRot: Int32 = stateSys.GetSlotDecalRot(slot) + delta;
            if nextRot > 12 { nextRot -= 24; }
            if nextRot < -12 { nextRot += 24; }
            stateSys.SetFact(Cb2079Facts.SlotDecalRot(slot), Clamp(nextRot, -12, 12));
        }
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            this.ApplyDecalsForSlotToVehicle(liveVeh, slot);
        }
        return true;
    }

    public func ResetSlotDecalPosition(slot: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 1 || slot > 4 {
            return false;
        }
        stateSys.ResetSlotDecalTransform(slot);
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            this.ApplyDecalsForSlotToVehicle(liveVeh, slot);
        }
        return true;
    }

    public func SetSlotWheelSizePreset(slot: Int32, wheelSize: Int32) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) || slot < 0 || slot > 63 || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let clamped: Int32 = Clamp(wheelSize, 0, 2);
        stateSys.SetSlotWheelSize(slot, clamped);
        let curSw: Int32 = stateSys.GetSlotTireSidewall(slot);
        let curRs: Int32 = stateSys.GetSlotRimStyle(slot);

        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            let vcWs: ref<VehicleComponent> = liveVeh.GetVehicleComponent();
            if IsDefined(vcWs) {
                vcWs.Cb2079ApplyWheelAndSidewallEx(slot, clamped, curSw, curRs, stateSys.GetSlotSpinnerStyle(slot));
            }
            if Equals(this.m_spinnerVehicle, liveVeh) {
                this.InvalidateSpinnerComponentCache();
            }
            this.ApplyDualStanceForVehicle(liveVeh, slot);
            this.RepairFlatTiresOnVehicle(liveVeh);
        }
        if slot >= 1 && slot <= 4 {
            let curTier: Int32 = stateSys.GetSlotTier(slot);
            let curStance: Int32 = stateSys.GetSlotStance(slot);
            let nextRec: String = stateSys.GetRecordStringForSlotConfig(slot, curTier, curStance, clamped, curSw);
            this.SwapSlotVehicleRecord(slot, nextRec, "RIM SIZE: " + this.GetWheelSizeDisplayName(clamped) + " (RE-SUMMON FOR PHYSICS)");
        }
        return true;
    }

    public func SetSlotTireSidewallPreset(slot: Int32, sidewall: Int32) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) || slot < 0 || slot > 63 || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let clamped: Int32 = Clamp(sidewall, 0, 3);
        stateSys.SetSlotTireSidewall(slot, clamped);
        let curWs: Int32 = stateSys.GetSlotWheelSize(slot);
        let curRs: Int32 = stateSys.GetSlotRimStyle(slot);

        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            let vcSw: ref<VehicleComponent> = liveVeh.GetVehicleComponent();
            if IsDefined(vcSw) {
                vcSw.Cb2079ApplyWheelAndSidewallEx(slot, curWs, clamped, curRs, stateSys.GetSlotSpinnerStyle(slot));
            }
            if Equals(this.m_spinnerVehicle, liveVeh) {
                this.InvalidateSpinnerComponentCache();
            }
            this.ApplyDualStanceForVehicle(liveVeh, slot);
            this.RepairFlatTiresOnVehicle(liveVeh);
        }
        if slot >= 1 && slot <= 4 {
            let curTier: Int32 = stateSys.GetSlotTier(slot);
            let curStance: Int32 = stateSys.GetSlotStance(slot);
            let nextRec: String = stateSys.GetRecordStringForSlotConfig(slot, curTier, curStance, curWs, clamped);
            this.SwapSlotVehicleRecord(slot, nextRec, "TIRE SIDEWALL: " + this.GetTireSidewallDisplayName(clamped));
        }
        return true;
    }

    public func SetSlotRimStyle(slot: Int32, rimStyle: Int32) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) || slot < 0 || slot > 63 || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let clamped: Int32 = Clamp(rimStyle, 0, 8);
        stateSys.SetSlotRimStyle(slot, clamped);
        let curSw: Int32 = stateSys.GetSlotTireSidewall(slot);
        let curWs: Int32 = stateSys.GetSlotWheelSize(slot);
        let curSp: Int32 = stateSys.GetSlotSpinnerStyle(slot);
        if curSp == 0 && (clamped == 5 || clamped == 6) {
            curSp = clamped == 5 ? 1 : 2;
            stateSys.SetSlotSpinnerStyle(slot, curSp);
        }

        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            let vcRs: ref<VehicleComponent> = liveVeh.GetVehicleComponent();
            if IsDefined(vcRs) {
                vcRs.Cb2079ApplyWheelAndSidewallEx(slot, curWs, curSw, clamped, curSp);
            }
            if curSp > 0 && IsDefined(vcRs) && vcRs.Cb2079HasSpinnerComponents() {
                this.InvalidateSpinnerComponentCache();
                this.EnsureSpinnerLoopForVehicle(liveVeh);
            } else if Equals(this.m_spinnerVehicle, liveVeh) {
                this.StopSpinnerTickLoop();
            }
            this.ApplyDualStanceForVehicle(liveVeh, slot);
            this.RepairFlatTiresOnVehicle(liveVeh);
        }
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        if IsDefined(hudSys) {
            hudSys.ShowBanner("WHEEL STYLE: " + this.GetRimStyleDisplayName(clamped));
        }
        return true;
    }

    public func ResummonSlotVehicleWithPhysics(slot: Int32) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let vs: ref<VehicleSystem> = GameInstance.GetVehicleSystem(gi);
        if !IsDefined(stateSys) || !IsDefined(vs) || slot < 1 || slot > 4 {
            return false;
        }
        let curWs: Int32 = stateSys.GetSlotWheelSize(slot);
        let curSw: Int32 = stateSys.GetSlotTireSidewall(slot);
        let nextRec: String = stateSys.GetRecordStringForSlotConfig(
            slot, stateSys.GetSlotTier(slot), stateSys.GetSlotStance(slot), curWs, curSw
        );
        stateSys.RevokeAllRecordsForSlot(slot);
        vs.EnablePlayerVehicle(nextRec, true, false);
        vs.SpawnPlayerVehicle(gamedataVehicleType.Car, TDBID.Create(nextRec), false);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        if IsDefined(hudSys) {
            let label: String = curSw > 0 ? this.GetTireSidewallDisplayName(curSw) : this.GetWheelSizeDisplayName(curWs);
            hudSys.ShowBanner("RE-SUMMONING WITH PHYSICS: " + label);
        }
        return true;
    }

    public func ExecuteResprayHeatDrop() -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        let veh: ref<VehicleObject> = this.GetActivePlayerVehicle();
        if !IsDefined(veh) || !IsDefined(stateSys) {
            return false;
        }
        let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
        if slot >= 0 {
            let ok: Bool = this.ExecuteResprayHeatDropForSlot(slot);
            if IsDefined(hudSys) {
                if ok {
                    hudSys.ShowBanner("RESPRAY COMPLETE - NCPD HEAT CLEARED (-1000 E$)");
                } else if Cb2079Facts.IsCooldownActive(gi, Cb2079Facts.ResprayCdDay(), Cb2079Facts.ResprayCdSec()) {
                    hudSys.ShowBanner("RESPRAY COOLDOWN ACTIVE");
                } else {
                    let prevSys: ref<PreventionSystem> = GameInstance.GetScriptableSystemsContainer(gi).Get(n"PreventionSystem") as PreventionSystem;
                    if IsDefined(prevSys) && prevSys.Cb2079HasActiveViewers() {
                        hudSys.ShowBanner("BREAK NCPD LINE OF SIGHT BEFORE RESPRAY");
                    } else {
                        hudSys.ShowBanner("NEED 1000 E$ FOR HEAT-DROP RESPRAY");
                    }
                }
            }
            return ok;
        }
        let okDirect: Bool = this.ExecuteResprayHeatDropDirect(veh, 1);
        if IsDefined(hudSys) && okDirect {
            hudSys.ShowBanner("RESPRAY COMPLETE - NCPD HEAT CLEARED (-1000 E$)");
        }
        return okDirect;
    }

    public func ApplyPaintPresetToVehicle(veh: ref<VehicleObject>, paintIdx: Int32) -> Void {
        if !IsDefined(veh) {
            return;
        }
        let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
        if !IsDefined(vc) {
            return;
        }
        let stockDecalsOn: Bool = true;
        let slot: Int32 = -1;
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if IsDefined(stateSys) {
            slot = stateSys.GetSlotForRecord(veh.GetRecordID());
            if slot >= 0 {
                stockDecalsOn = stateSys.GetSlotStockDecalsEnabled(slot);
            }
        }
        if paintIdx <= 0 {
            vc.DisableCurrentCustomization();
            vc.Cb2079SetStockDecalsEnabled(stockDecalsOn);
            if slot >= 1 && slot <= 4 {
                this.ApplyDecalsForSlotToVehicle(veh, slot);
            }
            return;
        }
        let pri: Color = this.GetPaintPresetPrimaryColor(paintIdx);
        let sec: Color = this.GetPaintPresetSecondaryColor(paintIdx);
        vc.Cb2079ApplyGenericPaint(pri, sec, stockDecalsOn);
        if slot >= 1 && slot <= 4 {
            this.ApplyDecalsForSlotToVehicle(veh, slot);
        }
    }

    public func ApplyPursuitArmorToVehicle(veh: ref<VehicleObject>, armorLvl: Int32) -> Void {
        if !IsDefined(veh) || armorLvl <= 0 {
            return;
        }
        let eid: EntityID = veh.GetEntityID();
        if ArrayContains(this.m_armorAppliedEntities, eid) {
            return;
        }
        let mult: Float = 1.0;
        switch armorLvl {
            case 1: mult = 1.35; break;
            case 2: mult = 1.75; break;
            default: mult = 2.30; break;
        }
        let gi: GameInstance = this.GetGameInstance();
        let statsSys: ref<StatsSystem> = GameInstance.GetStatsSystem(gi);
        let poolsSys: ref<StatPoolsSystem> = GameInstance.GetStatPoolsSystem(gi);
        if IsDefined(statsSys) {
            let mod: ref<gameStatModifierData> = RPGManager.CreateStatModifier(gamedataStatType.Health, gameStatModifierType.Multiplier, mult);
            statsSys.AddModifier(Cast<StatsObjectID>(eid), mod);
        }
        if IsDefined(poolsSys) {
            poolsSys.RequestSettingStatPoolMaxValue(Cast<StatsObjectID>(eid), gamedataStatPoolType.Health, veh);
        }
        while ArraySize(this.m_armorAppliedEntities) >= 64 {
            ArrayErase(this.m_armorAppliedEntities, 0);
        }
        ArrayPush(this.m_armorAppliedEntities, eid);
    }

    // Desk-usable slot-parameterized modular & visual shop API (works unmounted from V's apartment!)
    public func GetModularUpgradeCost(catId: Int32, currentLevel: Int32) -> Int32 {
        let baseCost: Int32 = 1800;
        switch catId {
            case 0: baseCost = 2200; break; // Engine/Turbo
            case 1: baseCost = 1900; break; // Transmission/Diff
            case 2: baseCost = 2000; break; // Nitrous
            case 3: baseCost = 1700; break; // Suspension/Tires
            case 4: baseCost = 1600; break; // Brakes/Weight
            case 5: baseCost = 2400; break; // Pursuit Armor
            default: baseCost = 1800; break;
        }
        switch currentLevel {
            case 0: return baseCost;
            case 1: return baseCost * 2;
            case 2: return baseCost * 4;
            default: return 0;
        }
    }

    public func UpgradeSlotModularPart(slot: Int32, catId: Int32) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) || slot < 0 || slot > 63 || catId < 0 || catId > 5 {
            return false;
        }
        if stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let curLvl: Int32 = stateSys.GetSlotModularPart(slot, catId);
        if curLvl >= 3 {
            return false;
        }
        let cost: Int32 = this.GetModularUpgradeCost(catId, curLvl);
        if !stateSys.TrySpendMoney(cost) {
            return false;
        }
        stateSys.SetSlotModularPart(slot, catId, curLvl + 1);

        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);

        // Auto-promote beater TweakXL tier (Slots 1..4) from modular sum
        if slot >= 1 && slot <= 4 {
            let curTier: Int32 = stateSys.GetSlotTier(slot);
            let derivedTier: Int32 = stateSys.ComputeDerivedBeaterTier(slot);
            if derivedTier > curTier {
                stateSys.SetFact(Cb2079Facts.SlotTier(slot), derivedTier);
                let nextRec: String = stateSys.GetRecordStringForSlotConfig(slot, derivedTier, stateSys.GetSlotStance(slot), stateSys.GetSlotWheelSize(slot), stateSys.GetSlotTireSidewall(slot));
                this.SwapSlotVehicleRecord(slot, nextRec, "TIER T" + IntToString(derivedTier) + " UNLOCKED - RE-SUMMON FOR NEW CHASSIS SPEC");
            }
        }
        if IsDefined(liveVeh) && catId == 5 {
            ArrayRemove(this.m_armorAppliedEntities, liveVeh.GetEntityID());
            this.ApplyPursuitArmorToVehicle(liveVeh, curLvl + 1);
        }
        return true;
    }

    public func GetUpgradeAllSlotModularCost(slot: Int32) -> Int32 {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > 63 {
            return 0;
        }
        let total: Int32 = 0;
        let cat: Int32 = 0;
        while cat < 6 {
            let lv: Int32 = stateSys.GetSlotModularPart(slot, cat);
            while lv < 3 {
                total += this.GetModularUpgradeCost(cat, lv);
                lv += 1;
            }
            cat += 1;
        }
        return total;
    }

    public func UpgradeAllSlotModularParts(slot: Int32) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) || slot < 0 || slot > 63 || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let totalCost: Int32 = this.GetUpgradeAllSlotModularCost(slot);
        if totalCost <= 0 {
            return false;
        }
        if !stateSys.TrySpendMoney(totalCost) {
            return false;
        }
        let cat: Int32 = 0;
        while cat < 6 {
            stateSys.SetSlotModularPart(slot, cat, 3);
            cat += 1;
        }
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if slot >= 1 && slot <= 4 {
            let curTier: Int32 = stateSys.GetSlotTier(slot);
            let derivedTier: Int32 = stateSys.ComputeDerivedBeaterTier(slot);
            if derivedTier > curTier {
                stateSys.SetFact(Cb2079Facts.SlotTier(slot), derivedTier);
                let nextRec: String = stateSys.GetRecordStringForSlotConfig(slot, derivedTier, stateSys.GetSlotStance(slot), stateSys.GetSlotWheelSize(slot), stateSys.GetSlotTireSidewall(slot));
                this.SwapSlotVehicleRecord(slot, nextRec, "ALL PARTS MAXED (TIER T" + IntToString(derivedTier) + ") - RE-SUMMON FOR NEW CHASSIS SPEC");
            }
        }
        if IsDefined(liveVeh) {
            ArrayRemove(this.m_armorAppliedEntities, liveVeh.GetEntityID());
            this.ApplyPursuitArmorToVehicle(liveVeh, 3);
        }
        return true;
    }

    public func SetSlotPaintPreset(slot: Int32, paintIdx: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > 63 || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let clamped: Int32 = Clamp(paintIdx, 0, 8);
        stateSys.SetFact(Cb2079Facts.SlotPaint(slot), clamped);
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            this.ApplyPaintPresetToVehicle(liveVeh, clamped);
        }
        return true;
    }

    public func SetSlotLightChannelPreset(slot: Int32, channelId: Int32, preset: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > 63 || channelId < 0 || channelId > 3 || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let clamped: Int32 = Clamp(preset, 0, 6);
        stateSys.SetSlotLightChannel(slot, channelId, clamped);
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            this.ApplyLightChannelToVehicle(liveVeh, channelId, clamped);
        }
        return true;
    }

    public func SetSlotCamberLevel(slot: Int32, deg: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > 63 || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let clamped: Int32 = Clamp(deg, -30, 30);
        stateSys.SetSlotCamberDeg(slot, clamped);
        if !stateSys.GetSlotAxlesUnlinked(slot) {
            stateSys.SetSlotRearCamberDeg(slot, clamped);
        }
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            this.ApplyDualStanceForVehicle(liveVeh, slot);
        }
        return true;
    }

    public func AdjustSlotCamberDeg(slot: Int32, delta: Int32) -> Int32 {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > 63 || stateSys.IsSlotLostOrImpounded(slot) {
            return 0;
        }
        let nextVal: Int32 = Clamp(stateSys.GetSlotCamber(slot) + delta, -30, 30);
        this.SetSlotCamberLevel(slot, nextVal);
        return nextVal;
    }

    public func SetSlotBodykitPreset(slot: Int32, kitIdx: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > 63 || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let clamped: Int32 = Clamp(kitIdx, 0, this.GetBodykitMaxIndex(slot));
        stateSys.SetFact(Cb2079Facts.SlotBodykit(slot), clamped);
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            this.ApplyBodykitToVehicle(liveVeh, slot, clamped);
        }
        return true;
    }

    public func RepairSlotBodywork(slot: Int32) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) || slot < 0 || slot > 63 || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        if !stateSys.TrySpendMoney(750) {
            return false;
        }
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            this.FullRepairVehicle(liveVeh);
        }
        return true;
    }

    public func RepairVehicleDirect(veh: ref<VehicleObject>) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(veh) || !IsDefined(stateSys) {
            return false;
        }
        if !stateSys.TrySpendMoney(750) {
            return false;
        }
        this.FullRepairVehicle(veh);
        return true;
    }

    public func ExecuteResprayHeatDropDirect(veh: ref<VehicleObject>, nextPaint: Int32) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(veh) || !IsDefined(stateSys) {
            return false;
        }
        if Cb2079Facts.IsCooldownActive(gi, Cb2079Facts.ResprayCdDay(), Cb2079Facts.ResprayCdSec()) {
            return false;
        }
        let prevSys: ref<PreventionSystem> = GameInstance.GetScriptableSystemsContainer(gi).Get(n"PreventionSystem") as PreventionSystem;
        if IsDefined(prevSys) && prevSys.Cb2079HasActiveViewers() {
            return false;
        }
        if !stateSys.TrySpendMoney(1000) {
            return false;
        }
        this.ApplyPaintPresetToVehicle(veh, Clamp(nextPaint, 1, 8));
        Cb2079Facts.SetCooldownSeconds(gi, Cb2079Facts.ResprayCdDay(), Cb2079Facts.ResprayCdSec(), 300);
        if IsDefined(prevSys) {
            let deesc: ref<PreventionForceDeescalateRequest> = new PreventionForceDeescalateRequest();
            deesc.fakeBlinkingDuration = 0.0;
            deesc.telemetryInfo = "Cb2079EcuRespray";
            prevSys.QueueRequest(deesc);
        }
        return true;
    }

    public func ExecuteResprayHeatDropForSlot(slot: Int32) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) || slot < 0 || slot > 63 || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        if Cb2079Facts.IsCooldownActive(gi, Cb2079Facts.ResprayCdDay(), Cb2079Facts.ResprayCdSec()) {
            return false;
        }
        let prevSys: ref<PreventionSystem> = GameInstance.GetScriptableSystemsContainer(gi).Get(n"PreventionSystem") as PreventionSystem;
        if IsDefined(prevSys) && prevSys.Cb2079HasActiveViewers() {
            return false;
        }
        if !stateSys.TrySpendMoney(1000) {
            return false;
        }
        let nextPaint: Int32 = ((stateSys.GetSlotPaint(slot)) % 8) + 1;
        this.SetSlotPaintPreset(slot, nextPaint);
        Cb2079Facts.SetCooldownSeconds(gi, Cb2079Facts.ResprayCdDay(), Cb2079Facts.ResprayCdSec(), 300);
        if IsDefined(prevSys) {
            let deesc: ref<PreventionForceDeescalateRequest> = new PreventionForceDeescalateRequest();
            deesc.fakeBlinkingDuration = 0.0;
            deesc.telemetryInfo = "Cb2079DeskRespray";
            prevSys.QueueRequest(deesc);
        }
        return true;
    }

    public func ApplyPersistedSlotCustomizations(veh: ref<VehicleObject>) -> Void {
        if !IsDefined(veh) {
            return;
        }
        // Keep future engine-bay 3D laptop prop synced to actual hood door state on attach/spawn
        let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        if IsDefined(vc) {
            let hoodOpen: Bool = IsDefined(ps) && Equals(ps.GetDoorState(EVehicleDoor.hood), VehicleDoorState.Open);
            vc.Cb2079SetEcuLaptopVisible(hoodOpen);
        }
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) {
            return;
        }
        let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
        if slot < 0 {
            return;
        }
        let paintIdx: Int32 = stateSys.GetFact(Cb2079Facts.SlotPaint(slot));
        if paintIdx > 0 {
            this.ApplyPaintPresetToVehicle(veh, paintIdx);
        }
        this.ApplyAllLightChannelsForSlot(veh, slot);
        this.ApplyDualStanceForVehicle(veh, slot);
        let kitIdx: Int32 = stateSys.GetFact(Cb2079Facts.SlotBodykit(slot));
        if kitIdx > 0 && slot >= 1 && slot <= 4 {
            this.ApplyBodykitToVehicle(veh, slot, kitIdx);
        }
        this.ApplyAeroForVehicle(veh, slot);
        this.ApplyDecalsForSlotToVehicle(veh, slot);
        if (slot >= 1 && slot <= 4) || stateSys.GetSlotRimStyle(slot) > 0 || stateSys.GetSlotTireSidewall(slot) > 0 || stateSys.GetSlotSpinnerStyle(slot) > 0 {
            this.ApplyWheelSizeForSlotToVehicle(veh, slot);
        }
        let armorLvl: Int32 = stateSys.GetSlotModularPart(slot, 5);
        if armorLvl > 0 {
            this.ApplyPursuitArmorToVehicle(veh, armorLvl);
        }
    }

    // =========================================================================
    // Unified Dual-Tier All-Car Tune Facade (Slots 0..63 + Street EntityID Table)
    // =========================================================================
    public func GetStreetTuneRev() -> Int32 {
        return this.m_streetTuneRev;
    }

    public func GetStreetTuneCount() -> Int32 {
        return ArraySize(this.m_streetTunes);
    }

    private func FindStreetTune(veh: ref<VehicleObject>) -> ref<Cb2079StreetTuneEntry> {
        if !IsDefined(veh) { return null; }
        let eid: EntityID = veh.GetEntityID();
        let i: Int32 = 0;
        while i < ArraySize(this.m_streetTunes) {
            if this.m_streetTunes[i].entityId == eid {
                return this.m_streetTunes[i];
            }
            i += 1;
        }
        return null;
    }

    private func GetOrCreateStreetTune(veh: ref<VehicleObject>) -> ref<Cb2079StreetTuneEntry> {
        let existing: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        if IsDefined(existing) {
            return existing;
        }
        let gi: GameInstance = this.GetGameInstance();
        let i: Int32 = ArraySize(this.m_streetTunes) - 1;
        while i >= 0 {
            let ent: wref<Entity> = GameInstance.FindEntityByID(gi, this.m_streetTunes[i].entityId);
            if !IsDefined(ent) || !ent.IsAttached() {
                ArrayErase(this.m_streetTunes, i);
            }
            i -= 1;
        }
        while ArraySize(this.m_streetTunes) >= 48 {
            ArrayErase(this.m_streetTunes, 0);
        }
        let entry: ref<Cb2079StreetTuneEntry> = new Cb2079StreetTuneEntry();
        entry.entityId = veh.GetEntityID();
        entry.stockDecalsEnabled = true;
        entry.spinnerSpeedPct = 100;
        entry.doubleWingHeightCm = 45;
        ArrayPush(this.m_streetTunes, entry);
        this.m_streetTuneRev += 1;
        return entry;
    }

    public func GetFrontSplitterDisplayName(idx: Int32) -> String {
        switch Clamp(idx, 0, 7) {
            case 1: return "STREET CARBON LIP";
            case 2: return "TIME-ATTACK + STRUTS";
            case 3: return "CYBER CANARD CHIN";
            case 4: return "PRO DIFFUSER AERO";
            case 5: return "GUARDRAIL SPLITTER";
            case 6: return "PRO CARBON PLOW";
            case 7: return "GUARDRAIL FRONT PLOW";
            default: return "NONE";
        }
    }

    public func GetRearSpoilerDisplayName(idx: Int32) -> String {
        switch Clamp(idx, 0, 9) {
            case 1: return "CLEAN DUCKTAIL";
            case 2: return "STREET LOW WING";
            case 3: return "GT CARBON HIGH WING";
            case 4: return "SWAN-NECK CHASSIS";
            case 5: return "CYBER SPLIT AERO";
            case 6: return "NASCAR WICKER BILL";
            case 7: return "CLK GTR MASSIVE WING";
            case 8: return "GUARDRAIL SPOILER";
            case 9: return "GUARDRAIL WICKER";
            default: return "NONE";
        }
    }

    public func GetDoubleWingDisplayName(idx: Int32) -> String {
        switch Clamp(idx, 0, 5) {
            case 1: return "GT HIGH";
            case 2: return "SWAN";
            case 3: return "SPLIT";
            case 4: return "CLK GTR";
            case 5: return "RAIL";
            default: return "NONE";
        }
    }

    public func GetTuneAxlesUnlinked(veh: ref<VehicleObject>, slot: Int32) -> Bool {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) && stateSys.GetSlotAxlesUnlinked(slot);
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        return IsDefined(st) && st.axlesUnlinked;
    }

    public func SetTuneAxlesUnlinked(veh: ref<VehicleObject>, slot: Int32, unlinked: Bool) -> Bool {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotAxlesUnlinked(slot, unlinked);
            if !unlinked {
                stateSys.SetSlotRearCamberDeg(slot, stateSys.GetSlotCamber(slot));
                stateSys.SetSlotRearWheelOffset(slot, stateSys.GetSlotWheelOffset(slot));
                stateSys.SetSlotRearRideHeightMm5(slot, stateSys.GetSlotRideHeightMm5(slot));
            }
            if IsDefined(veh) { this.ApplyDualStanceForVehicle(veh, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        if unlinked && !st.axlesUnlinked {
            st.rearCamber = st.frontCamber;
            st.rearOffset = st.frontOffset;
            st.rearRideHeight = st.frontRideHeight;
        } else if !unlinked {
            st.rearCamber = st.frontCamber;
            st.rearOffset = st.frontOffset;
            st.rearRideHeight = st.frontRideHeight;
        }
        st.axlesUnlinked = unlinked;
        this.m_streetTuneRev += 1;
        this.ApplyDualStanceForVehicle(veh, -1);
        return true;
    }

    public func GetTuneFrontCamber(veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotCamber(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        return IsDefined(st) ? st.frontCamber : 0;
    }

    public func GetTuneRearCamber(veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotRearCamber(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        if !IsDefined(st) { return 0; }
        return st.axlesUnlinked ? st.rearCamber : st.frontCamber;
    }

    public func SetTuneCamber(veh: ref<VehicleObject>, slot: Int32, axle: Int32, deg: Int32) -> Bool {
        let clamped: Int32 = Clamp(deg, -30, 30);
        let unlinked: Bool = this.GetTuneAxlesUnlinked(veh, slot);
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            if !IsDefined(stateSys) { return false; }
            if !unlinked {
                stateSys.SetSlotCamberDeg(slot, clamped);
                stateSys.SetSlotRearCamberDeg(slot, clamped);
            } else if axle == 1 {
                stateSys.SetSlotRearCamberDeg(slot, clamped);
            } else {
                stateSys.SetSlotCamberDeg(slot, clamped);
            }
            if IsDefined(veh) { this.ApplyDualStanceForVehicle(veh, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        if !unlinked { st.frontCamber = clamped; st.rearCamber = clamped; }
        else if axle == 1 { st.rearCamber = clamped; }
        else { st.frontCamber = clamped; }
        this.m_streetTuneRev += 1;
        this.ApplyDualStanceForVehicle(veh, -1);
        return true;
    }

    public func GetTuneFrontOffset(veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotWheelOffset(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        return IsDefined(st) ? st.frontOffset : 0;
    }

    public func GetTuneRearOffset(veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotRearWheelOffset(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        if !IsDefined(st) { return 0; }
        return st.axlesUnlinked ? st.rearOffset : st.frontOffset;
    }

    public func SetTuneOffset(veh: ref<VehicleObject>, slot: Int32, axle: Int32, step: Int32) -> Bool {
        let clamped: Int32 = Clamp(step, -10, 20);
        let unlinked: Bool = this.GetTuneAxlesUnlinked(veh, slot);
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            if !IsDefined(stateSys) { return false; }
            if !unlinked {
                stateSys.SetSlotWheelOffset(slot, clamped);
                stateSys.SetSlotRearWheelOffset(slot, clamped);
            } else if axle == 1 {
                stateSys.SetSlotRearWheelOffset(slot, clamped);
            } else {
                stateSys.SetSlotWheelOffset(slot, clamped);
            }
            if IsDefined(veh) { this.ApplyDualStanceForVehicle(veh, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        if !unlinked { st.frontOffset = clamped; st.rearOffset = clamped; }
        else if axle == 1 { st.rearOffset = clamped; }
        else { st.frontOffset = clamped; }
        this.m_streetTuneRev += 1;
        this.ApplyDualStanceForVehicle(veh, -1);
        return true;
    }

    public func GetTuneFrontRideHeight(veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotRideHeightMm5(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        return IsDefined(st) ? st.frontRideHeight : 0;
    }

    public func GetTuneRearRideHeight(veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotRearRideHeightMm5(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        if !IsDefined(st) { return 0; }
        return st.axlesUnlinked ? st.rearRideHeight : st.frontRideHeight;
    }

    public func SetTuneRideHeight(veh: ref<VehicleObject>, slot: Int32, axle: Int32, step: Int32) -> Bool {
        let clamped: Int32 = Clamp(step, -25, 50);
        let unlinked: Bool = this.GetTuneAxlesUnlinked(veh, slot);
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            if !IsDefined(stateSys) { return false; }
            if !unlinked {
                stateSys.SetSlotRideHeightMm5(slot, clamped);
                stateSys.SetSlotRearRideHeightMm5(slot, clamped);
            } else if axle == 1 {
                stateSys.SetSlotRearRideHeightMm5(slot, clamped);
            } else {
                stateSys.SetSlotRideHeightMm5(slot, clamped);
            }
            if IsDefined(veh) { this.ApplyDualStanceForVehicle(veh, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        if !unlinked { st.frontRideHeight = clamped; st.rearRideHeight = clamped; }
        else if axle == 1 { st.rearRideHeight = clamped; }
        else { st.frontRideHeight = clamped; }
        this.m_streetTuneRev += 1;
        this.ApplyDualStanceForVehicle(veh, -1);
        return true;
    }

    public func ApplyDualStanceForVehicle(veh: ref<VehicleObject>, slot: Int32) -> Void {
        if !IsDefined(veh) { return; }
        let fCam: Int32 = this.GetTuneFrontCamber(veh, slot);
        let rCam: Int32 = this.GetTuneRearCamber(veh, slot);
        let fOff: Int32 = this.GetTuneFrontOffset(veh, slot);
        let rOff: Int32 = this.GetTuneRearOffset(veh, slot);
        let fRide: Int32 = this.GetTuneFrontRideHeight(veh, slot);
        let rRide: Int32 = this.GetTuneRearRideHeight(veh, slot);
        this.ApplyWheelStanceToVehicleDual(veh, fCam, rCam, fOff, rOff, fRide, rRide);
    }

    public func GetTuneFrontSplitter(veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotFrontSplitter(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        return IsDefined(st) ? st.frontSplitter : 0;
    }

    public func GetTuneRearSpoiler(veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotRearSpoiler(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        return IsDefined(st) ? st.rearSpoiler : 0;
    }

    public func GetTuneFrontSplitterWelded(veh: ref<VehicleObject>, slot: Int32) -> Bool {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotFrontSplitterWelded(slot) : false;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        return IsDefined(st) ? st.frontSplitterWelded : false;
    }

    public func GetTuneFrontSplitterXmas(veh: ref<VehicleObject>, slot: Int32) -> Bool {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotFrontSplitterXmas(slot) : false;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        return IsDefined(st) ? st.frontSplitterXmas : false;
    }

    public func GetTuneRearSpoilerWelded(veh: ref<VehicleObject>, slot: Int32) -> Bool {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotRearSpoilerWelded(slot) : false;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        return IsDefined(st) ? st.rearSpoilerWelded : false;
    }

    public func GetTuneRearSpoilerXmas(veh: ref<VehicleObject>, slot: Int32) -> Bool {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotRearSpoilerXmas(slot) : false;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        return IsDefined(st) ? st.rearSpoilerXmas : false;
    }

    public func GetTuneDoubleWingStyle(veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotDoubleWingStyle(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        return IsDefined(st) ? st.doubleWingStyle : 0;
    }

    public func GetTuneDoubleWingHeightCm(veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotDoubleWingHeightCm(slot) : 45;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        if IsDefined(st) && st.doubleWingHeightCm >= 20 {
            return Clamp(st.doubleWingHeightCm, 20, 100);
        }
        return 45;
    }

    public func GetTuneEvenMoreFestive(veh: ref<VehicleObject>, slot: Int32) -> Bool {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotEvenMoreFestive(slot) : false;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        return IsDefined(st) ? st.evenMoreFestive : false;
    }

    public func SetTuneEvenMoreFestive(veh: ref<VehicleObject>, slot: Int32, enabled: Bool) -> Bool {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotEvenMoreFestive(slot, enabled);
            if IsDefined(veh) { this.ApplyAeroForVehicle(veh, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        st.evenMoreFestive = enabled;
        this.m_streetTuneRev += 1;
        this.ApplyAeroForVehicle(veh, -1);
        return true;
    }

    public func ApplyAeroForVehicle(veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if !IsDefined(veh) { return 0; }
        let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
        if !IsDefined(vc) { return 0; }
        let driftSys: ref<Edgerunners2079DriftPhysicsSystem> = Edgerunners2079DriftPhysicsSystem.Get(this.GetGameInstance());
        let phaseBOn: Bool = IsDefined(driftSys) ? driftSys.GetLiveXmasPhaseBOn() : true;
        return vc.Cb2079ApplyAeroPartsEx(
            this.GetTuneFrontSplitter(veh, slot),
            this.GetTuneRearSpoiler(veh, slot),
            this.GetTuneFrontSplitterWelded(veh, slot),
            this.GetTuneFrontSplitterXmas(veh, slot),
            this.GetTuneRearSpoilerWelded(veh, slot),
            this.GetTuneRearSpoilerXmas(veh, slot),
            this.GetTuneDoubleWingStyle(veh, slot),
            this.GetTuneDoubleWingHeightCm(veh, slot),
            phaseBOn,
            this.GetTuneEvenMoreFestive(veh, slot)
        );
    }

    public func SetTuneFrontSplitterWelded(veh: ref<VehicleObject>, slot: Int32, enabled: Bool) -> Bool {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotFrontSplitterWelded(slot, enabled);
            if IsDefined(veh) { this.ApplyAeroForVehicle(veh, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        st.frontSplitterWelded = enabled;
        this.m_streetTuneRev += 1;
        this.ApplyAeroForVehicle(veh, -1);
        return true;
    }

    public func SetTuneFrontSplitterXmas(veh: ref<VehicleObject>, slot: Int32, enabled: Bool) -> Bool {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotFrontSplitterXmas(slot, enabled);
            if IsDefined(veh) { this.ApplyAeroForVehicle(veh, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        st.frontSplitterXmas = enabled;
        this.m_streetTuneRev += 1;
        this.ApplyAeroForVehicle(veh, -1);
        return true;
    }

    public func SetTuneRearSpoilerWelded(veh: ref<VehicleObject>, slot: Int32, enabled: Bool) -> Bool {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotRearSpoilerWelded(slot, enabled);
            if IsDefined(veh) { this.ApplyAeroForVehicle(veh, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        st.rearSpoilerWelded = enabled;
        this.m_streetTuneRev += 1;
        this.ApplyAeroForVehicle(veh, -1);
        return true;
    }

    public func SetTuneRearSpoilerXmas(veh: ref<VehicleObject>, slot: Int32, enabled: Bool) -> Bool {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotRearSpoilerXmas(slot, enabled);
            if IsDefined(veh) { this.ApplyAeroForVehicle(veh, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        st.rearSpoilerXmas = enabled;
        this.m_streetTuneRev += 1;
        this.ApplyAeroForVehicle(veh, -1);
        return true;
    }

    public func SetTuneDoubleWingStyle(veh: ref<VehicleObject>, slot: Int32, style: Int32) -> Bool {
        let clamped: Int32 = Clamp(style, 0, 5);
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotDoubleWingStyle(slot, clamped);
            if IsDefined(veh) { this.ApplyAeroForVehicle(veh, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        st.doubleWingStyle = clamped;
        this.m_streetTuneRev += 1;
        this.ApplyAeroForVehicle(veh, -1);
        return true;
    }

    public func SetTuneDoubleWingHeightCm(veh: ref<VehicleObject>, slot: Int32, heightCm: Int32) -> Bool {
        let clamped: Int32 = Clamp(heightCm, 20, 100);
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotDoubleWingHeightCm(slot, clamped);
            if IsDefined(veh) { this.ApplyAeroForVehicle(veh, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        st.doubleWingHeightCm = clamped;
        this.m_streetTuneRev += 1;
        this.ApplyAeroForVehicle(veh, -1);
        return true;
    }

    public func SetTuneFrontSplitter(veh: ref<VehicleObject>, slot: Int32, idx: Int32) -> Bool {
        let clamped: Int32 = Clamp(idx, 0, 7);
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotFrontSplitter(slot, clamped);
            if IsDefined(veh) { this.ApplyAeroForVehicle(veh, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        st.frontSplitter = clamped;
        this.m_streetTuneRev += 1;
        this.ApplyAeroForVehicle(veh, -1);
        return true;
    }

    public func SetTuneRearSpoiler(veh: ref<VehicleObject>, slot: Int32, idx: Int32) -> Bool {
        let clamped: Int32 = Clamp(idx, 0, 9);
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotRearSpoiler(slot, clamped);
            if IsDefined(veh) { this.ApplyAeroForVehicle(veh, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        st.rearSpoiler = clamped;
        this.m_streetTuneRev += 1;
        this.ApplyAeroForVehicle(veh, -1);
        return true;
    }

    public func GetTuneRimStyle(veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotRimStyle(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        return IsDefined(st) ? st.rimStyle : 0;
    }

    public func GetTuneWheelSize(veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotWheelSize(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        return IsDefined(st) ? st.wheelSize : 0;
    }

    public func SetTuneWheelSize(veh: ref<VehicleObject>, slot: Int32, wheelSize: Int32) -> Bool {
        if slot >= 0 && slot <= 63 {
            let ok: Bool = this.SetSlotWheelSizePreset(slot, wheelSize);
            if ok && IsDefined(veh) && !Equals(veh, this.ResolveLiveVehicleForSlot(slot)) {
                this.RepairFlatTiresOnVehicle(veh);
            }
            return ok;
        }
        if !IsDefined(veh) { return false; }
        let clamped: Int32 = Clamp(wheelSize, 0, 2);
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        st.wheelSize = clamped;
        this.m_streetTuneRev += 1;
        let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
        if IsDefined(vc) {
            vc.Cb2079ApplyWheelAndSidewallEx(-1, st.wheelSize, st.tireSidewall, st.rimStyle, st.spinnerStyle);
            if Equals(this.m_spinnerVehicle, veh) {
                this.InvalidateSpinnerComponentCache();
            }
        }
        this.ApplyDualStanceForVehicle(veh, -1);
        this.RepairFlatTiresOnVehicle(veh);
        return true;
    }

    public func SetTuneRimStyle(veh: ref<VehicleObject>, slot: Int32, rimStyle: Int32) -> Bool {
        if slot >= 0 && slot <= 63 {
            let ok: Bool = this.SetSlotRimStyle(slot, rimStyle);
            if ok && IsDefined(veh) && !Equals(veh, this.ResolveLiveVehicleForSlot(slot)) {
                this.RepairFlatTiresOnVehicle(veh);
            }
            return ok;
        }
        if !IsDefined(veh) { return false; }
        let clamped: Int32 = Clamp(rimStyle, 0, 8);
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        st.rimStyle = clamped;
        if st.spinnerStyle == 0 && (clamped == 5 || clamped == 6) {
            st.spinnerStyle = clamped == 5 ? 1 : 2;
        }
        this.m_streetTuneRev += 1;
        let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
        if IsDefined(vc) {
            vc.Cb2079ApplyWheelAndSidewallEx(-1, st.wheelSize, st.tireSidewall, st.rimStyle, st.spinnerStyle);
            if st.spinnerStyle > 0 && vc.Cb2079HasSpinnerComponents() {
                this.InvalidateSpinnerComponentCache();
                this.EnsureSpinnerLoopForVehicle(veh);
            } else if Equals(this.m_spinnerVehicle, veh) {
                this.StopSpinnerTickLoop();
            }
        }
        this.ApplyDualStanceForVehicle(veh, -1);
        this.RepairFlatTiresOnVehicle(veh);
        return true;
    }

    public func GetTuneTireSidewall(veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotTireSidewall(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        return IsDefined(st) ? st.tireSidewall : 0;
    }

    public func SetTuneTireSidewall(veh: ref<VehicleObject>, slot: Int32, sidewall: Int32) -> Bool {
        if slot >= 0 && slot <= 63 {
            let ok: Bool = this.SetSlotTireSidewallPreset(slot, sidewall);
            if ok && IsDefined(veh) && !Equals(veh, this.ResolveLiveVehicleForSlot(slot)) {
                this.RepairFlatTiresOnVehicle(veh);
            }
            return ok;
        }
        if !IsDefined(veh) { return false; }
        let clamped: Int32 = Clamp(sidewall, 0, 3);
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        st.tireSidewall = clamped;
        this.m_streetTuneRev += 1;
        let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
        if IsDefined(vc) {
            vc.Cb2079ApplyWheelAndSidewallEx(-1, st.wheelSize, st.tireSidewall, st.rimStyle, st.spinnerStyle);
            if st.spinnerStyle > 0 && vc.Cb2079HasSpinnerComponents() {
                this.InvalidateSpinnerComponentCache();
                this.EnsureSpinnerLoopForVehicle(veh);
            } else if Equals(this.m_spinnerVehicle, veh) {
                this.StopSpinnerTickLoop();
            }
        }
        this.ApplyDualStanceForVehicle(veh, -1);
        this.RepairFlatTiresOnVehicle(veh);
        return true;
    }

    public func GetTuneSpinnerStyle(veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotSpinnerStyle(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        return IsDefined(st) ? st.spinnerStyle : 0;
    }

    public func SetTuneSpinnerStyle(veh: ref<VehicleObject>, slot: Int32, style: Int32) -> Bool {
        let clamped: Int32 = Clamp(style, 0, 6);
        if clamped > 0 && IsDefined(veh) {
            let vcPre: ref<VehicleComponent> = veh.GetVehicleComponent();
            if IsDefined(vcPre) && !vcPre.Cb2079HasSpinnerStyle(clamped) {
                return false;
            }
        }
        if slot >= 0 && slot <= 63 {
            let ok: Bool = this.SetSlotSpinnerStyle(slot, clamped);
            if ok && IsDefined(veh) && !Equals(veh, this.ResolveLiveVehicleForSlot(slot)) {
                this.ApplyWheelSizeForSlotToVehicle(veh, slot);
            }
            return ok;
        }
        if !IsDefined(veh) { return false; }
        let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
        if clamped > 0 && (!IsDefined(vc) || !vc.Cb2079HasSpinnerStyle(clamped)) {
            return false;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        st.spinnerStyle = clamped;
        this.m_streetTuneRev += 1;
        if IsDefined(vc) {
            vc.Cb2079ApplyWheelAndSidewallEx(-1, st.wheelSize, st.tireSidewall, st.rimStyle, st.spinnerStyle);
            if st.spinnerStyle > 0 && vc.Cb2079HasSpinnerStyle(st.spinnerStyle) {
                this.InvalidateSpinnerComponentCache();
                this.EnsureSpinnerLoopForVehicle(veh);
            } else if Equals(this.m_spinnerVehicle, veh) {
                this.StopSpinnerTickLoop();
            }
        }
        this.ApplyDualStanceForVehicle(veh, -1);
        return true;
    }

    public func GetTuneSpinnerSpeedPct(veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotSpinnerSpeedPct(slot) : 100;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        return IsDefined(st) ? st.spinnerSpeedPct : 100;
    }

    public func SetTuneSpinnerSpeedPct(veh: ref<VehicleObject>, slot: Int32, pct: Int32) -> Bool {
        if slot >= 0 && slot <= 63 {
            return this.SetSlotSpinnerSpeedPct(slot, pct);
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        st.spinnerSpeedPct = Clamp(pct, -300, 300);
        this.m_streetTuneRev += 1;
        return true;
    }

    public func GetTuneModularPart(veh: ref<VehicleObject>, slot: Int32, catId: Int32) -> Int32 {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotModularPart(slot, catId) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        if !IsDefined(st) { return 0; }
        switch catId {
            case 0: return st.part0;
            case 1: return st.part1;
            case 2: return st.part2;
            case 3: return st.part3;
            case 4: return st.part4;
            case 5: return st.part5;
            default: return 0;
        }
    }

    public func SetTuneModularPart(veh: ref<VehicleObject>, slot: Int32, catId: Int32, level: Int32) -> Bool {
        let lv: Int32 = Clamp(level, 0, 3);
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotModularPart(slot, catId, lv);
            if catId == 5 && IsDefined(veh) && lv > 0 { this.ApplyPursuitArmorToVehicle(veh, lv); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        switch catId {
            case 0: st.part0 = lv; break;
            case 1: st.part1 = lv; break;
            case 2: st.part2 = lv; break;
            case 3: st.part3 = lv; break;
            case 4: st.part4 = lv; break;
            case 5: st.part5 = lv; this.ApplyPursuitArmorToVehicle(veh, lv); break;
            default: break;
        }
        this.m_streetTuneRev += 1;
        return true;
    }

    public func MaxAllPartsForVehicle(veh: ref<VehicleObject>, slot: Int32) -> Bool {
        if slot >= 0 && slot <= 63 {
            return this.UpgradeAllSlotModularParts(slot);
        }
        if !IsDefined(veh) { return false; }
        let c: Int32 = 0;
        while c <= 5 {
            this.SetTuneModularPart(veh, -1, c, 3);
            c += 1;
        }
        return true;
    }

    public func GetTuneHandlingSlider(veh: ref<VehicleObject>, slot: Int32, sliderId: Int32) -> Int32 {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotHandlingSlider(slot, sliderId) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        if !IsDefined(st) { return 0; }
        if sliderId == 0 { return st.tuneDrift; }
        if sliderId == 2 { return st.tuneAero; }
        return 0;
    }

    public func SetTuneHandlingSlider(veh: ref<VehicleObject>, slot: Int32, sliderId: Int32, val: Int32) -> Bool {
        let clamped: Int32 = Clamp(val, -5, 5);
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotHandlingSlider(slot, sliderId, clamped);
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        if sliderId == 0 { st.tuneDrift = clamped; }
        else if sliderId == 2 { st.tuneAero = clamped; }
        this.m_streetTuneRev += 1;
        return true;
    }

    public func GetTuneLightChannel(veh: ref<VehicleObject>, slot: Int32, chId: Int32) -> Int32 {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotLightChannel(slot, chId) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        if !IsDefined(st) { return 0; }
        switch chId {
            case 0: return st.light0;
            case 1: return st.light1;
            case 2: return st.light2;
            case 3: return st.light3;
            default: return 0;
        }
    }

    public func SetTuneLightChannel(veh: ref<VehicleObject>, slot: Int32, chId: Int32, preset: Int32) -> Bool {
        let p: Int32 = Clamp(preset, 0, 6);
        if slot >= 0 && slot <= 63 {
            return this.SetSlotLightChannelPreset(slot, chId, p);
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        switch chId {
            case 0: st.light0 = p; break;
            case 1: st.light1 = p; break;
            case 2: st.light2 = p; break;
            case 3: st.light3 = p; break;
            default: break;
        }
        this.m_streetTuneRev += 1;
        this.ApplyLightChannelToVehicle(veh, chId, p);
        return true;
    }

    public func GetTunePaint(veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotPaint(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        return IsDefined(st) ? st.paintPreset : 0;
    }

    public func SetTunePaint(veh: ref<VehicleObject>, slot: Int32, preset: Int32) -> Bool {
        if slot >= 0 && slot <= 63 {
            return this.SetSlotPaintPreset(slot, preset);
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        st.paintPreset = Clamp(preset, 0, 8);
        this.m_streetTuneRev += 1;
        this.ApplyPaintPresetToVehicle(veh, st.paintPreset);
        return true;
    }

    public func GetTuneStockDecalsEnabled(veh: ref<VehicleObject>, slot: Int32) -> Bool {
        if slot >= 0 && slot <= 63 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            return !IsDefined(stateSys) || stateSys.GetSlotStockDecalsEnabled(slot);
        }
        let st: ref<Cb2079StreetTuneEntry> = this.FindStreetTune(veh);
        return !IsDefined(st) || st.stockDecalsEnabled;
    }

    public func SetTuneStockDecalsEnabled(veh: ref<VehicleObject>, slot: Int32, enabled: Bool) -> Bool {
        if slot >= 0 && slot <= 63 {
            return this.SetSlotStockDecalsEnabled(slot, enabled);
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = this.GetOrCreateStreetTune(veh);
        st.stockDecalsEnabled = enabled;
        this.m_streetTuneRev += 1;
        let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
        if IsDefined(vc) {
            vc.Cb2079SetStockDecalsEnabled(enabled);
        }
        return true;
    }

    private func GroundShowcasePosTight(gi: GameInstance, candPos: Vector4, zLift: Float) -> Vector4 {
        let outPos: Vector4 = candPos;
        outPos.W = 1.0;
        let sqs: ref<SpatialQueriesSystem> = GameInstance.GetSpatialQueriesSystem(gi);
        if IsDefined(sqs) {
            let top: Vector4 = candPos;
            top.Z += 2.0;
            let bottom: Vector4 = candPos;
            bottom.Z -= 3.0;
            let filter: QueryFilter;
            QueryFilter.AddGroup(filter, n"Static");
            QueryFilter.AddGroup(filter, n"Terrain");
            QueryFilter.AddGroup(filter, n"PlayerBlocker");
            let trace: TraceResult;
            if sqs.SyncRaycastByQueryFilter(top, bottom, filter, trace, true, false) && TraceResult.IsValid(trace) {
                outPos.X = trace.position.X;
                outPos.Y = trace.position.Y;
                outPos.Z = trace.position.Z + zLift;
                outPos.W = 1.0;
                return outPos;
            }
        }
        return outPos;
    }

    private func GetShowcaseRecordString(slot: Int32) -> String {
        switch slot {
            case 1: return "Vehicle.cb2079_maimai_t0";
            case 2: return "Vehicle.cb2079_galena_t0";
            case 3: return "Vehicle.cb2079_hella_t0";
            case 4: return "Vehicle.cb2079_hozuki_t0";
            default: return "";
        }
    }

    public func SetShowcaseTime(hour: Int32, minute: Int32) -> Void {
        let ts: ref<TimeSystem> = GameInstance.GetTimeSystem(this.GetGameInstance());
        if IsDefined(ts) {
            ts.SetGameTimeByHMS(Clamp(hour, 0, 23), Clamp(minute, 0, 59), 0);
        }
    }

    public func PrepareShowcaseStage() -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        if !IsDefined(player) {
            return false;
        }
        let ts: ref<TimeSystem> = GameInstance.GetTimeSystem(gi);
        if IsDefined(ts) {
            ts.SetGameTimeByHMS(13, 30, 0);
        }

        let stagePos: Vector4 = player.GetWorldPosition();
        let foundRoad: Bool = false;
        let prevSpawn: ref<PreventionSpawnSystem> = GameInstance.GetPreventionSpawnSystem(gi);
        if IsDefined(prevSpawn) {
            let roadInfo: NearestRoadFromPlayerInfo;
            prevSpawn.GetNearestRoadFromPlayerInfo(roadInfo);
            if !Vector4.IsXYZZero(roadInfo.point) && Vector4.Distance2D(stagePos, roadInfo.point) <= 80.0 && AbsF(stagePos.Z - roadInfo.point.Z) <= 8.0 {
                stagePos = roadInfo.point;
                foundRoad = true;
            }
        }
        // Fallback to flat open Heywood Vista Del Rey road if player is on an indoor balcony/rooftop far from road level
        if !foundRoad {
            stagePos.X = -1206.0;
            stagePos.Y = -960.0;
            stagePos.Z = 11.5;
            stagePos.W = 1.0;
        }
        stagePos = this.GroundShowcasePosTight(gi, stagePos, 0.15);

        // Probe 8 horizontal directions (32m at +1.2m height) to pick clearest unobstructed forward yaw
        let sqs: ref<SpatialQueriesSystem> = GameInstance.GetSpatialQueriesSystem(gi);
        let bestDx: Float = 0.0;
        let bestDy: Float = 1.0;
        let bestClear: Float = -1.0;
        let filter: QueryFilter;
        QueryFilter.AddGroup(filter, n"Static");
        QueryFilter.AddGroup(filter, n"Terrain");
        QueryFilter.AddGroup(filter, n"PlayerBlocker");
        QueryFilter.AddGroup(filter, n"Collider");

        let startRay: Vector4 = stagePos;
        startRay.Z += 1.2;
        let k: Int32 = 0;
        while k < 8 {
            let angRad: Float = Deg2Rad(Cast<Float>(k) * 45.0);
            let dx: Float = CosF(angRad);
            let dy: Float = SinF(angRad);
            let clearDist: Float = 32.0;
            if IsDefined(sqs) {
                let endRay: Vector4;
                endRay.X = startRay.X + dx * 32.0;
                endRay.Y = startRay.Y + dy * 32.0;
                endRay.Z = startRay.Z;
                endRay.W = 1.0;
                let trace: TraceResult;
                if sqs.SyncRaycastByQueryFilter(startRay, endRay, filter, trace, false, false) && TraceResult.IsValid(trace) {
                    let hitX: Float = trace.position.X - startRay.X;
                    let hitY: Float = trace.position.Y - startRay.Y;
                    clearDist = SqrtF(hitX * hitX + hitY * hitY);
                }
            }
            if clearDist > bestClear {
                bestClear = clearDist;
                bestDx = dx;
                bestDy = dy;
            }
            k += 1;
        }

        let rot: EulerAngles;
        rot.Roll = 0.0;
        rot.Pitch = 0.0;
        rot.Yaw = Rad2Deg(AtanF(bestDy, bestDx)) - 90.0;
        let tp: ref<TeleportationFacility> = GameInstance.GetTeleportationFacility(gi);
        if IsDefined(tp) {
            tp.Teleport(player, stagePos, rot);
        }
        return true;
    }

    public func SpawnBeaterForShowcase(slot: Int32) -> Bool {
        let recStr: String = this.GetShowcaseRecordString(slot);
        if Equals(recStr, "") {
            return false;
        }
        let gi: GameInstance = this.GetGameInstance();
        let vs: ref<VehicleSystem> = GameInstance.GetVehicleSystem(gi);
        if !IsDefined(vs) {
            return false;
        }
        this.m_lastAttachedVehicle = null;
        vs.EnablePlayerVehicle(recStr, true, false);
        vs.SpawnPlayerVehicle(gamedataVehicleType.Car, TDBID.Create(recStr), false);
        return true;
    }

    public func StageShowcaseVehicle(
        veh: ref<VehicleObject>,
        slot: Int32,
        kitIdx: Int32,
        distAhead: Float,
        yawOffsetDeg: Float
    ) -> Bool {
        if !IsDefined(veh) || !veh.IsAttached() {
            return false;
        }
        let gi: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        if !IsDefined(player) {
            return false;
        }
        let pPos: Vector4 = player.GetWorldPosition();
        let pFwd: Vector4 = player.GetWorldForward();
        let fLen: Float = SqrtF(pFwd.X * pFwd.X + pFwd.Y * pFwd.Y);
        let fx: Float = fLen > 0.001 ? (pFwd.X / fLen) : 0.0;
        let fy: Float = fLen > 0.001 ? (pFwd.Y / fLen) : 1.0;

        let candPos: Vector4;
        candPos.X = pPos.X + fx * distAhead;
        candPos.Y = pPos.Y + fy * distAhead;
        candPos.Z = pPos.Z;
        candPos.W = 1.0;
        let targetPos: Vector4 = this.GroundShowcasePosTight(gi, candPos, 0.25);

        let playerYawDeg: Float = Rad2Deg(AtanF(fy, fx)) - 90.0;
        let rot: EulerAngles;
        rot.Roll = 0.0;
        rot.Pitch = 0.0;
        rot.Yaw = playerYawDeg + yawOffsetDeg;

        let tp: ref<TeleportationFacility> = GameInstance.GetTeleportationFacility(gi);
        if IsDefined(tp) {
            tp.Teleport(veh, targetPos, rot);
        }
        veh.TurnEngineOn(false);
        this.ZeroShowcaseVehicleVelocity(veh);
        veh.ForceBrakesUntilStoppedOrFor(15.0);
        if kitIdx >= 0 {
            this.ApplyBodykitToVehicle(veh, slot, kitIdx);
        }
        return true;
    }

    public func SetShowcaseHoodAndEcu(veh: ref<VehicleObject>, openHood: Bool) -> Bool {
        if !IsDefined(veh) || !veh.IsAttached() {
            return false;
        }
        let hoodSlotId: MountingSlotId;
        hoodSlotId.id = n"hood";
        if openHood {
            VehicleComponent.OpenDoor(veh, hoodSlotId, 0.0);
        } else {
            VehicleComponent.CloseDoor(veh, hoodSlotId);
        }
        let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
        if !IsDefined(vc) {
            return false;
        }
        return vc.Cb2079SetEcuLaptopVisible(openHood);
    }

    public func MountPlayerInVehicle(veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(veh) || !veh.IsAttached() {
            return false;
        }
        let gi: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        let mf: ref<IMountingFacility> = GameInstance.GetMountingFacility(gi);
        if !IsDefined(player) || !IsDefined(mf) {
            return false;
        }
        let curMounted: ref<VehicleObject> = player.GetMountedVehicle();
        if IsDefined(curMounted) {
            if Equals(curMounted, veh) {
                return true;
            }
            this.UnmountPlayerFromVehicle(curMounted);
        }
        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        if IsDefined(ps) {
            ps.UnlockAllVehDoors();
        }
        let data: ref<MountEventData> = new MountEventData();
        data.slotName = n"seat_front_left";
        data.mountParentEntityId = veh.GetEntityID();
        data.isInstant = true;
        data.ignoreHLS = true;
        let req: ref<MountingRequest> = new MountingRequest();
        req.lowLevelMountingInfo.parentId = veh.GetEntityID();
        req.lowLevelMountingInfo.childId = player.GetEntityID();
        req.lowLevelMountingInfo.slotId.id = n"seat_front_left";
        req.mountData = data;
        mf.Mount(req);
        return true;
    }

    public func UnmountPlayerFromVehicle(veh: ref<VehicleObject>) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        if !IsDefined(player) {
            return false;
        }
        let target: ref<VehicleObject> = IsDefined(veh) ? veh : player.GetMountedVehicle();
        if IsDefined(target) {
            target.ForceBrakesUntilStoppedOrFor(1.0);
            let ws: ref<WorkspotGameSystem> = GameInstance.GetWorkspotSystem(gi);
            if IsDefined(ws) {
                ws.UnmountFromVehicle(target, player, true);
            }
        }
        let mf: ref<IMountingFacility> = GameInstance.GetMountingFacility(gi);
        if IsDefined(mf) {
            let mountingInfo: MountingInfo = mf.GetMountingInfoSingleWithObjects(player);
            if EntityID.IsDefined(mountingInfo.parentId) {
                let unReq: ref<UnmountingRequest> = new UnmountingRequest();
                unReq.lowLevelMountingInfo = mountingInfo;
                let unData: ref<MountEventData> = new MountEventData();
                unData.slotName = mountingInfo.slotId.id;
                unData.mountParentEntityId = mountingInfo.parentId;
                unData.isInstant = true;
                unData.ignoreHLS = true;
                unReq.mountData = unData;
                mf.Unmount(unReq);
            }
        }
        let psmBB: ref<IBlackboard> = player.GetPlayerStateMachineBlackboard();
        if IsDefined(psmBB) {
            psmBB.SetInt(GetAllBlackboardDefs().PlayerStateMachine.Vehicle, 0, true);
            psmBB.SetBool(GetAllBlackboardDefs().PlayerStateMachine.MountedToVehicleInDriverSeat, false, true);
        }
        return true;
    }

    public func DespawnShowcaseVehicle(slot: Int32) -> Void {
        let gi: GameInstance = this.GetGameInstance();
        let vs: ref<VehicleSystem> = GameInstance.GetVehicleSystem(gi);
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if IsDefined(vs) {
            let recStr: String = this.GetShowcaseRecordString(slot);
            if !Equals(recStr, "") {
                vs.DespawnPlayerVehicle(GarageVehicleID.Resolve(recStr));
            }
            if slot == 15 {
                vs.DespawnPlayerVehicle(GarageVehicleID.Resolve("Vehicle.v_sport2_quadra_type66_nomad_player"));
            } else if slot == 16 {
                vs.DespawnPlayerVehicle(GarageVehicleID.Resolve("Vehicle.v_sport2_quadra_type66_player"));
            } else if slot >= 1 && slot <= 4 && IsDefined(stateSys) {
                let t: Int32 = stateSys.GetSlotTier(slot);
                let cfgRec: String = stateSys.GetRecordStringForSlotConfig(slot, t, stateSys.GetSlotStance(slot), stateSys.GetSlotWheelSize(slot), stateSys.GetSlotTireSidewall(slot));
                if NotEquals(cfgRec, "") {
                    vs.DespawnPlayerVehicle(GarageVehicleID.Resolve(cfgRec));
                }
                vs.DespawnPlayerVehicle(GarageVehicleID.Resolve(stateSys.GetRecordStringForSlotAndTier(slot, t) + "_wkn"));
            }
        }
        this.m_lastAttachedVehicle = null;
    }

    public func SpawnBeaterStanceForShowcase(slot: Int32, stance: Int32) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let vs: ref<VehicleSystem> = GameInstance.GetVehicleSystem(gi);
        if !IsDefined(stateSys) || !IsDefined(vs) || slot < 1 || slot > 4 {
            return false;
        }
        let recStr: String = stateSys.GetRecordStringForSlotTierAndStance(slot, 0, stance);
        if Equals(recStr, "") {
            return false;
        }
        this.m_lastAttachedVehicle = null;
        vs.EnablePlayerVehicle(recStr, true, false);
        vs.SpawnPlayerVehicle(gamedataVehicleType.Car, TDBID.Create(recStr), false);
        return true;
    }

    public func DespawnShowcaseStanceVehicle(slot: Int32, stance: Int32) -> Void {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let vs: ref<VehicleSystem> = GameInstance.GetVehicleSystem(gi);
        if IsDefined(stateSys) && IsDefined(vs) && slot >= 1 && slot <= 4 {
            let recStr: String = stateSys.GetRecordStringForSlotTierAndStance(slot, 0, stance);
            if NotEquals(recStr, "") {
                vs.DespawnPlayerVehicle(GarageVehicleID.Resolve(recStr));
                vs.EnablePlayerVehicle(recStr, false, true);
            }
        }
        this.m_lastAttachedVehicle = null;
    }
}

@wrapMethod(VehicleComponent)
protected cb func OnVehicleLightSetupEvent(evt: ref<VehicleLightSetupEvent>) -> Bool {
    let ret: Bool = wrappedMethod(evt);
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) {
        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        if !veh.IsPlayerVehicle() && (!IsDefined(ps) || !ps.GetIsPlayerVehicle()) {
            return ret;
        }
        let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(veh.GetGame());
        if IsDefined(garageSys) {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(veh.GetGame());
            if IsDefined(stateSys) {
                let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
                if slot >= 0 {
                    garageSys.ApplyAllLightChannelsForSlot(veh, slot);
                }
            }
        }
    }
    return ret;
}

@wrapMethod(VehicleObject)
protected cb func OnGameAttached() -> Bool {
    let ret: Bool = wrappedMethod();
    let ps: ref<VehicleComponentPS> = this.GetVehiclePS();
    if !this.IsPlayerVehicle() && (!IsDefined(ps) || !ps.GetIsPlayerVehicle()) {
        let carObj: ref<CarObject> = this as CarObject;
        if IsDefined(carObj) {
            let streetSys: ref<Edgerunners2079StreetRaceSystem> = Edgerunners2079StreetRaceSystem.Get(this.GetGame());
            if IsDefined(streetSys) {
                let treq: ref<Cb2079TrafficAttachRequest> = new Cb2079TrafficAttachRequest();
                treq.vehicle = carObj;
                streetSys.QueueRequest(treq);
            }
        }
        return ret;
    }
    let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(this.GetGame());
    if IsDefined(garageSys) {
        let req: ref<Cb2079VehicleAttachRequest> = new Cb2079VehicleAttachRequest();
        req.vehicle = this;
        req.recordId = this.GetRecordID();
        garageSys.QueueRequest(req);
    }
    return ret;
}

@addMethod(VehicleObject)
protected cb func OnAppearanceChangeFinishEvent(evt: ref<entAppearanceChangeFinishEvent>) -> Bool {
    let ps: ref<VehicleComponentPS> = this.GetVehiclePS();
    if !this.IsPlayerVehicle() && (!IsDefined(ps) || !ps.GetIsPlayerVehicle()) {
        return false;
    }
    let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(this.GetGame());
    if IsDefined(garageSys) {
        let req: ref<Cb2079VehicleAppChangeRequest> = new Cb2079VehicleAppChangeRequest();
        req.vehicle = this;
        garageSys.QueueRequest(req);
    }
    return false;
}
