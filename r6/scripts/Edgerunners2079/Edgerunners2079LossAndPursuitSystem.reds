module Edgerunners2079

public class Cb2079PrecinctTeleportCallback extends DelayCallback {
    public let system: wref<Edgerunners2079LossAndPursuitSystem>;
    public let impoundedSlot: Int32;
    public let retryCount: Int32;

    public func Call() -> Void {
        let sys: ref<Edgerunners2079LossAndPursuitSystem> = this.system;
        if IsDefined(sys) {
            sys.FinalizePrecinctDrop(this.impoundedSlot, this.retryCount);
        }
    }
}

// Safe PoliceAgentRegistry distance & viewer query (manual 0 ..< Size() loops; avoids vanilla off-by-one helpers)
@addMethod(PreventionSystem)
public func Cb2079HasViewerAndCopWithin(playerPos: Vector4, maxDist: Float) -> Bool {
    if ArraySize(this.m_viewers) <= 0 {
        return false;
    }
    if !IsDefined(this.m_agentRegistry) {
        return false;
    }
    let maxDistSq: Float = maxDist * maxDist;
    let npcs: array<ref<NPCAgent>> = this.m_agentRegistry.GetNPCList();
    let i: Int32 = 0;
    while i < ArraySize(npcs) {
        let agent: ref<NPCAgent> = npcs[i];
        if IsDefined(agent) && IsDefined(agent.unit) && !agent.unit.IsDead() {
            let dSq: Float = Vector4.DistanceSquared(playerPos, agent.unit.GetWorldPosition());
            if dSq <= maxDistSq {
                return true;
            }
        }
        i += 1;
    }
    let vehs: array<ref<VehicleAgent>> = this.m_agentRegistry.GetVehicleList();
    let j: Int32 = 0;
    while j < ArraySize(vehs) {
        let vAgent: ref<VehicleAgent> = vehs[j];
        if IsDefined(vAgent) && IsDefined(vAgent.unit) && !vAgent.unit.IsDestroyed() {
            let dSq2: Float = Vector4.DistanceSquared(playerPos, vAgent.unit.GetWorldPosition());
            if dSq2 <= maxDistSq {
                return true;
            }
        }
        j += 1;
    }
    return false;
}

@addMethod(PreventionSystem)
public func Cb2079HasActiveViewers() -> Bool {
    return ArraySize(this.m_viewers) > 0;
}

public class Edgerunners2079LossAndPursuitSystem extends ScriptableSystem {
    private let m_bustedTimer: Float;
    private let m_bustedThreshold: Float;
    private let m_bustInProgress: Bool;
    private let m_submersionTimer: Float;
    private let m_submergedVehicle: wref<VehicleObject>;
    private let m_waterEventSubmerged: Bool;
    private let m_lastPrecinctIndex: Int32;
    private let m_precinctDelayId: DelayID;
    // Directional Collision Armor telemetry & same-frame grid->passenger correlation (scalar-only)
    private let m_armorBlockedGridCount: Int32;
    private let m_armorBlockedImpactHpCount: Int32;
    private let m_armorBlockedPassengerCount: Int32;
    private let m_armorPassThroughGridCount: Int32;
    private let m_armorPassThroughImpactHpCount: Int32;
    private let m_armorLastGridVehId: EntityID;
    private let m_armorLastGridSimTime: Float;
    private let m_armorLastGridFace: Int32;
    private let m_armorLastGridSuppressed: Bool;
    private let m_armorLastPassengerDot: Float;

    public static func Get(gi: GameInstance) -> ref<Edgerunners2079LossAndPursuitSystem> {
        return GameInstance.GetScriptableSystemsContainer(gi).Get(n"Edgerunners2079.Edgerunners2079LossAndPursuitSystem") as Edgerunners2079LossAndPursuitSystem;
    }

    public func OnRestored(saveVersion: Int32, gameVersion: Int32) -> Void {
        this.m_bustedTimer = 0.0;
        this.m_bustedThreshold = 5.0;
        this.m_bustInProgress = false;
        this.m_submersionTimer = 0.0;
        this.m_submergedVehicle = null;
        this.m_waterEventSubmerged = false;
        this.m_lastPrecinctIndex = -1;
        this.ResetDirectionalArmorTelemetryForTest();
    }

    public func OnDetach() -> Void {
        let ds: ref<DelaySystem> = GameInstance.GetDelaySystem(this.GetGameInstance());
        if IsDefined(ds) {
            ds.CancelDelay(this.m_precinctDelayId);
        }
        this.m_bustedTimer = 0.0;
        this.m_bustInProgress = false;
        this.m_submersionTimer = 0.0;
        this.m_submergedVehicle = null;
        this.m_waterEventSubmerged = false;
        this.ResetDirectionalArmorTelemetryForTest();
    }

    // =========================================================================
    // Directional Front & Rear Collision Armor (Guardrail Splitters/Plows & Spoilers/Wickerbills)
    // =========================================================================
    public func ResetDirectionalArmorTelemetryForTest() -> Void {
        this.m_armorBlockedGridCount = 0;
        this.m_armorBlockedImpactHpCount = 0;
        this.m_armorBlockedPassengerCount = 0;
        this.m_armorPassThroughGridCount = 0;
        this.m_armorPassThroughImpactHpCount = 0;
        let emptyId: EntityID;
        this.m_armorLastGridVehId = emptyId;
        this.m_armorLastGridSimTime = -999.0;
        this.m_armorLastGridFace = 0;
        this.m_armorLastGridSuppressed = false;
        this.m_armorLastPassengerDot = 0.0;
    }

    public func GetArmorBlockedGridCount() -> Int32 { return this.m_armorBlockedGridCount; }
    public func GetArmorBlockedImpactHpCount() -> Int32 { return this.m_armorBlockedImpactHpCount; }
    public func GetArmorBlockedPassengerCount() -> Int32 { return this.m_armorBlockedPassengerCount; }
    public func GetArmorPassThroughGridCount() -> Int32 { return this.m_armorPassThroughGridCount; }
    public func GetArmorPassThroughImpactHpCount() -> Int32 { return this.m_armorPassThroughImpactHpCount; }
    public func GetArmorLastGridFace() -> Int32 { return this.m_armorLastGridFace; }
    public func GetArmorLastGridSuppressed() -> Bool { return this.m_armorLastGridSuppressed; }
    public func GetArmorLastPassengerDot() -> Float { return this.m_armorLastPassengerDot; }

    public static func IsFrontSplitterArmored(splitterIdx: Int32) -> Bool {
        // 5 = GUARDRAIL SPLITTER, 6 = PRO CARBON PLOW, 7 = GUARDRAIL FRONT PLOW
        return splitterIdx == 5 || splitterIdx == 6 || splitterIdx == 7;
    }

    public static func IsRearAeroArmored(spoilerIdx: Int32, doubleWingStyle: Int32) -> Bool {
        // sl: 6 = NASCAR WICKER BILL, 8 = GUARDRAIL SPOILER, 9 = GUARDRAIL WICKER; dw: 5 = RAIL stacked wing
        return spoilerIdx == 6 || spoilerIdx == 8 || spoilerIdx == 9 || doubleWingStyle == 5;
    }

    private func ResolveSlotForDirectionalArmor(veh: ref<VehicleObject>) -> Int32 {
        if !IsDefined(veh) || IsDefined(veh as BikeObject) || IsDefined(veh as TankObject) {
            return -2;
        }
        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        let isPlayerOwned: Bool = veh.IsPlayerVehicle() || (IsDefined(ps) && ps.GetIsPlayerVehicle());
        if isPlayerOwned {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            if IsDefined(stateSys) {
                let s: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
                if s >= 0 && s <= Cb2079Facts.MaxSlot() {
                    return s;
                }
            }
        }
        // Street / stolen vehicle: resolves strictly by EntityID via GarageTuningSystem.FindStreetTune
        return -1;
    }

    public func HasFrontCollisionArmor(veh: ref<VehicleObject>) -> Bool {
        let slot: Int32 = this.ResolveSlotForDirectionalArmor(veh);
        if slot < -1 {
            return false;
        }
        let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(this.GetGameInstance());
        if !IsDefined(garageSys) {
            return false;
        }
        return Edgerunners2079LossAndPursuitSystem.IsFrontSplitterArmored(garageSys.GetTuneFrontSplitter(veh, slot));
    }

    public func HasRearCollisionArmor(veh: ref<VehicleObject>) -> Bool {
        let slot: Int32 = this.ResolveSlotForDirectionalArmor(veh);
        if slot < -1 {
            return false;
        }
        let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(this.GetGameInstance());
        if !IsDefined(garageSys) {
            return false;
        }
        let sl: Int32 = garageSys.GetTuneRearSpoiler(veh, slot);
        let dw: Int32 = garageSys.GetTuneDoubleWingStyle(veh, slot);
        return Edgerunners2079LossAndPursuitSystem.IsRearAeroArmored(sl, dw);
    }

    // Classifies a world-space hit point relative to vehicle frame:
    //  0 = side / ambiguous / invalid, 1 = front face, 2 = rear face
    public static func ClassifyWorldPointFace(vehPos: Vector4, vehFwd: Vector4, vehRight: Vector4, hitPos: Vector4) -> Int32 {
        if Vector4.IsXYZZero(hitPos) {
            return 0;
        }
        let dx: Float = hitPos.X - vehPos.X;
        let dy: Float = hitPos.Y - vehPos.Y;
        let dz: Float = hitPos.Z - vehPos.Z;
        let distSq: Float = dx * dx + dy * dy + dz * dz;
        if distSq < 0.0225 || distSq > 144.0 {
            return 0;
        }
        let fwdDot: Float = dx * vehFwd.X + dy * vehFwd.Y + dz * vehFwd.Z;
        let rightDot: Float = dx * vehRight.X + dy * vehRight.Y + dz * vehRight.Z;
        let absFwd: Float = AbsF(fwdDot);
        let absRight: Float = AbsF(rightDot);
        if absFwd <= (absRight * 0.85) || absFwd < 0.35 {
            return 0;
        }
        return fwdDot > 0.0 ? 1 : 2;
    }

    // Classifies a collision force/hitDirection vector relative to vehicle frame:
    //  0 = side / ambiguous, 1 = front impact (-vehFwd force), 2 = rear impact (+vehFwd force)
    public static func ClassifyHitDirectionFace(vehFwd: Vector4, vehRight: Vector4, hitDir: Vector4) -> Int32 {
        if Vector4.IsXYZZero(hitDir) {
            return 0;
        }
        let fwdDot: Float = hitDir.X * vehFwd.X + hitDir.Y * vehFwd.Y + hitDir.Z * vehFwd.Z;
        let rightDot: Float = hitDir.X * vehRight.X + hitDir.Y * vehRight.Y + hitDir.Z * vehRight.Z;
        let absFwd: Float = AbsF(fwdDot);
        let absRight: Float = AbsF(rightDot);
        if absFwd <= (absRight * 0.85) || absFwd < 0.05 {
            return 0;
        }
        return fwdDot < 0.0 ? 1 : 2;
    }

    private func GetArmorSimTime() -> Float {
        let ts: ref<TimeSystem> = GameInstance.GetTimeSystem(this.GetGameInstance());
        return IsDefined(ts) ? EngineTime.ToFloat(ts.GetSimTime()) : 0.0;
    }

    public func ApplyDirectionalArmorToGridDestruction(veh: ref<VehicleObject>, vc: ref<VehicleComponent>, evt: ref<VehicleGridDestructionEvent>) -> Bool {
        if !IsDefined(veh) || !IsDefined(evt) {
            return false;
        }
        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        if !this.IsPlayerProtectedVehicle(veh) && IsDefined(ps) && ps.GetIsSubmerged() {
            return false;
        }
        let frontArmored: Bool = this.HasFrontCollisionArmor(veh);
        let rearArmored: Bool = this.HasRearCollisionArmor(veh);
        if !frontArmored && !rearArmored {
            return false;
        }

        // Front cells: 6 (FL), 7 (FR); Rear cells: 0 (BL), 1 (BR); Side cells: 4 (door L), 5 (door R), plus mid 2, 3
        let frontDelta: Float = MaxF(
            MaxF(AbsF(evt.desiredChange[6]), AbsF(evt.desiredChange[7])),
            MaxF(AbsF(evt.rawChange[6]), AbsF(evt.rawChange[7]))
        );
        let rearDelta: Float = MaxF(
            MaxF(AbsF(evt.desiredChange[0]), AbsF(evt.desiredChange[1])),
            MaxF(AbsF(evt.rawChange[0]), AbsF(evt.rawChange[1]))
        );
        let sideDelta: Float = MaxF(
            MaxF(MaxF(AbsF(evt.desiredChange[4]), AbsF(evt.desiredChange[5])), MaxF(AbsF(evt.rawChange[4]), AbsF(evt.rawChange[5]))),
            MaxF(MaxF(AbsF(evt.desiredChange[2]), AbsF(evt.desiredChange[3])), MaxF(AbsF(evt.rawChange[2]), AbsF(evt.rawChange[3])))
        );

        let maxAnyDelta: Float = MaxF(MaxF(frontDelta, rearDelta), sideDelta);
        if maxAnyDelta <= 0.01 && evt.damageMultiplier <= 0.01 {
            return false;
        }

        let imp3: Vector3 = evt.impactPoint;
        let impPos: Vector4;
        impPos.X = imp3.X;
        impPos.Y = imp3.Y;
        impPos.Z = imp3.Z;
        impPos.W = 1.0;
        let vehPos: Vector4 = veh.GetWorldPosition();
        let vehFwd: Vector4 = veh.GetWorldForward();
        let vehRight: Vector4 = veh.GetWorldRight();
        let vecFace: Int32 = Edgerunners2079LossAndPursuitSystem.ClassifyWorldPointFace(vehPos, vehFwd, vehRight, impPos);

        let gridFace: Int32 = 0;
        if sideDelta > 0.01 && sideDelta >= frontDelta && sideDelta >= rearDelta {
            gridFace = 0;
        } else if frontDelta > 0.01 && frontDelta > rearDelta && frontDelta > sideDelta {
            gridFace = 1;
        } else if rearDelta > 0.01 && rearDelta > frontDelta && rearDelta > sideDelta {
            gridFace = 2;
        }

        let effectiveFace: Int32 = 0;
        if sideDelta >= 0.05 && sideDelta >= MaxF(frontDelta, rearDelta) {
            effectiveFace = 0;
        } else if gridFace != 0 {
            effectiveFace = gridFace;
        } else if vecFace != 0 && sideDelta < 0.02 {
            effectiveFace = vecFace;
        }

        let suppressFront: Bool = frontArmored && (effectiveFace == 1);
        let suppressRear: Bool = rearArmored && (effectiveFace == 2);
        let suppressHit: Bool = suppressFront || suppressRear;

        this.m_armorLastGridVehId = veh.GetEntityID();
        this.m_armorLastGridSimTime = this.GetArmorSimTime();
        this.m_armorLastGridFace = effectiveFace;
        this.m_armorLastGridSuppressed = suppressHit;

        if !suppressHit {
            if MaxF(MaxF(frontDelta, rearDelta), sideDelta) > 0.01 || evt.damageMultiplier > 0.01 {
                this.m_armorPassThroughGridCount += 1;
            }
            return false;
        }

        this.m_armorBlockedGridCount += 1;
        evt.damageMultiplier = 0.0;

        if suppressFront {
            evt.state[6] = 0.0;
            evt.state[7] = 0.0;
            evt.rawChange[6] = 0.0;
            evt.rawChange[7] = 0.0;
            evt.desiredChange[6] = 0.0;
            evt.desiredChange[7] = 0.0;
            evt.state[14] = 0.0;
            evt.state[15] = 0.0;
            evt.rawChange[14] = 0.0;
            evt.rawChange[15] = 0.0;
            evt.desiredChange[14] = 0.0;
            evt.desiredChange[15] = 0.0;
            AnimationControllerComponent.SetInputFloat(veh, n"bumper_f_destruction", 0.0);
            AnimationControllerComponent.SetInputFloat(veh, n"bumper_f_destruction_side_2", 0.0);
            AnimationControllerComponent.SetInputFloat(veh, n"hood_destruction", 0.0);
            AnimationControllerComponent.SetInputFloat(veh, n"wheel_f_l_destruction", 0.0);
            AnimationControllerComponent.SetInputFloat(veh, n"wheel_f_r_destruction", 0.0);
        }
        if suppressRear {
            evt.state[0] = 0.0;
            evt.state[1] = 0.0;
            evt.rawChange[0] = 0.0;
            evt.rawChange[1] = 0.0;
            evt.desiredChange[0] = 0.0;
            evt.desiredChange[1] = 0.0;
            evt.state[8] = 0.0;
            evt.state[9] = 0.0;
            evt.rawChange[8] = 0.0;
            evt.rawChange[9] = 0.0;
            evt.desiredChange[8] = 0.0;
            evt.desiredChange[9] = 0.0;
            AnimationControllerComponent.SetInputFloat(veh, n"bumper_b_destruction", 0.0);
            AnimationControllerComponent.SetInputFloat(veh, n"bumper_b_destruction_side_2", 0.0);
            AnimationControllerComponent.SetInputFloat(veh, n"trunk_destruction", 0.0);
        }

        // Undo native 3D mesh crumple strictly on the armored face while preserving unarmored side/opposite-end dents
        let pv: [Float; 15];
        let rL: Float = suppressRear ? 0.0 : ClampF(evt.state[0], 0.0, 1.0);
        let rR: Float = suppressRear ? 0.0 : ClampF(evt.state[1], 0.0, 1.0);
        let sL: Float = ClampF(MaxF(evt.state[2], evt.state[4]), 0.0, 1.0);
        let sR: Float = ClampF(MaxF(evt.state[3], evt.state[5]), 0.0, 1.0);
        let fL: Float = suppressFront ? 0.0 : ClampF(evt.state[6], 0.0, 1.0);
        let fR: Float = suppressFront ? 0.0 : ClampF(evt.state[7], 0.0, 1.0);
        pv[0] = rL;
        pv[1] = MaxF(rL, rR);
        pv[2] = rR;
        pv[3] = ClampF(evt.state[2] > 0.01 ? evt.state[2] : evt.state[4], 0.0, 1.0);
        pv[4] = 0.0;
        pv[5] = ClampF(evt.state[3] > 0.01 ? evt.state[3] : evt.state[5], 0.0, 1.0);
        pv[6] = sL;
        pv[7] = 0.0;
        pv[8] = sR;
        pv[9] = sL;
        pv[10] = 0.0;
        pv[11] = sR;
        pv[12] = fL;
        pv[13] = MaxF(fL, fR);
        pv[14] = fR;
        veh.SetDestructionGridPointValues(0u, pv, false);
        return true;
    }

    public func ShouldSuppressVehicleImpactHit(veh: ref<VehicleObject>, hitEvent: ref<gameHitEvent>) -> Bool {
        if !IsDefined(veh) || !IsDefined(hitEvent) || !IsDefined(hitEvent.attackData) {
            return false;
        }
        // Strictly vehicle collision impacts only — NEVER suppress gunfire, melee, or explosions
        if !hitEvent.attackData.HasFlag(hitFlag.VehicleImpact) {
            return false;
        }
        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        if !this.IsPlayerProtectedVehicle(veh) && IsDefined(ps) && ps.GetIsSubmerged() {
            return false;
        }
        let frontArmored: Bool = this.HasFrontCollisionArmor(veh);
        let rearArmored: Bool = this.HasRearCollisionArmor(veh);
        if !frontArmored && !rearArmored {
            return false;
        }

        let hitPos: Vector4 = hitEvent.hitPosition;
        if Vector4.IsXYZZero(hitPos) {
            hitPos = hitEvent.attackData.GetAttackPosition();
        }
        let vehPos: Vector4 = veh.GetWorldPosition();
        let vehFwd: Vector4 = veh.GetWorldForward();
        let vehRight: Vector4 = veh.GetWorldRight();
        let hitFace: Int32 = Edgerunners2079LossAndPursuitSystem.ClassifyWorldPointFace(vehPos, vehFwd, vehRight, hitPos);

        // If hitPos itself was zero/degenerate, correlate with same-tick OnGridDestruction face on this vehicle
        if hitFace == 0 && Vector4.IsXYZZero(hitPos) {
            let nowSim: Float = this.GetArmorSimTime();
            if this.m_armorLastGridVehId == veh.GetEntityID() && AbsF(nowSim - this.m_armorLastGridSimTime) <= 0.15 {
                if this.m_armorLastGridSuppressed {
                    hitFace = this.m_armorLastGridFace;
                }
            }
        }

        if (hitFace == 1 && frontArmored) || (hitFace == 2 && rearArmored) {
            this.m_armorBlockedImpactHpCount += 1;
            return true;
        }
        this.m_armorPassThroughImpactHpCount += 1;
        return false;
    }

    public func ShouldSuppressPassengerCollision(veh: ref<VehicleObject>, evt: ref<VehicleNotifyPassengersOfCollision>) -> Bool {
        if !IsDefined(veh) || !IsDefined(evt) {
            return false;
        }
        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        if !this.IsPlayerProtectedVehicle(veh) && IsDefined(ps) && ps.GetIsSubmerged() {
            return false;
        }
        let frontArmored: Bool = this.HasFrontCollisionArmor(veh);
        let rearArmored: Bool = this.HasRearCollisionArmor(veh);
        if !frontArmored && !rearArmored {
            return false;
        }

        let hitDir: Vector4 = evt.hitDirection;
        let vehFwd: Vector4 = veh.GetWorldForward();
        let vehRight: Vector4 = veh.GetWorldRight();
        this.m_armorLastPassengerDot = hitDir.X * vehFwd.X + hitDir.Y * vehFwd.Y + hitDir.Z * vehFwd.Z;

        // First consult same-tick OnGridDestruction classification if present for this exact vehicle
        let nowSim: Float = this.GetArmorSimTime();
        if this.m_armorLastGridVehId == veh.GetEntityID() && AbsF(nowSim - this.m_armorLastGridSimTime) <= 0.25 {
            if this.m_armorLastGridSuppressed && ((this.m_armorLastGridFace == 1 && frontArmored) || (this.m_armorLastGridFace == 2 && rearArmored)) {
                this.m_armorBlockedPassengerCount += 1;
                return true;
            }
            return false;
        }

        let dirFace: Int32 = Edgerunners2079LossAndPursuitSystem.ClassifyHitDirectionFace(vehFwd, vehRight, hitDir);
        if (dirFace == 1 && frontArmored) || (dirFace == 2 && rearArmored) {
            this.m_armorBlockedPassengerCount += 1;
            return true;
        }
        return false;
    }

    public func GetBustedThresholdForSlot(slot: Int32) -> Float {
        if slot < 0 || slot > 16 {
            return 5.0;
        }
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) {
            return 5.0;
        }
        let armorLvl: Int32 = stateSys.GetSlotModularPart(slot, 5);
        switch armorLvl {
            case 1: return 6.0;
            case 2: return 7.2;
            case 3: return 8.5;
            default: return 5.0;
        }
    }

    public func GetBustedProgress() -> Float {
        let thresh: Float = this.m_bustedThreshold > 0.1 ? this.m_bustedThreshold : 5.0;
        return ClampF(this.m_bustedTimer / thresh, 0.0, 1.0);
    }

    public func GetBustedTimer() -> Float { return this.m_bustedTimer; }
    public func IsBustInProgress() -> Bool { return this.m_bustInProgress; }
    public func GetSubmersionTimer() -> Float { return this.m_submersionTimer; }
    public func HasSubmergedVehicle() -> Bool { return this.m_waterEventSubmerged || IsDefined(this.m_submergedVehicle); }
    public func GetLastPrecinctIndex() -> Int32 { return this.m_lastPrecinctIndex; }

    public func GetPrecinctPos(idx: Int32) -> Vector4 {
        let p: Vector4;
        p.W = 1.0;
        switch idx {
            case 0: p.X = -1348.0; p.Y = 1808.0;  p.Z = 18.0; return p; // Watson Kabuki
            case 1: p.X = -1206.0; p.Y = -960.0;  p.Z = 11.5; return p; // Heywood Vista Del Rey
            case 2: p.X = -770.0;  p.Y = -1870.0; p.Z = 8.5;  return p; // Santo Domingo Arroyo
            case 3: p.X = -275.0;  p.Y = 195.0;   p.Z = 27.5; return p; // Westbrook Charter Hill
            default: p.X = 1665.0; p.Y = -790.0;  p.Z = 49.5; return p; // Badlands Sunset Drop
        }
    }

    public func NotifyWaterEvent(veh: ref<VehicleObject>, isInWater: Bool) -> Void {
        if !IsDefined(veh) || Cb2079QuestExemptions.IsExemptVehicleObject(veh) {
            return;
        }
        if this.IsPlayerProtectedVehicle(veh) {
            this.m_submersionTimer = 0.0;
            this.m_submergedVehicle = null;
            this.m_waterEventSubmerged = false;
            return;
        }
        if isInWater {
            this.m_submergedVehicle = veh;
            this.m_waterEventSubmerged = true;
        } else {
            let cur: ref<VehicleObject> = this.m_submergedVehicle;
            if !IsDefined(cur) || cur.GetEntityID() == veh.GetEntityID() {
                this.m_submersionTimer = 0.0;
                this.m_submergedVehicle = null;
                this.m_waterEventSubmerged = false;
            }
        }
    }

    public func IsPlayerProtectedVehicle(veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(veh) {
            return false;
        }
        if veh.IsPlayerMounted() || veh.IsPlayerDriver() || veh.IsPlayerVehicle() {
            return true;
        }
        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        return IsDefined(ps) && ps.GetIsPlayerVehicle();
    }

    public func GetSafeHpClampPercent(veh: ref<VehicleObject>) -> Float {
        let decayThresh: Float = 10.0;
        if IsDefined(veh) {
            let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
            if IsDefined(vc) {
                let t: Float = vc.GetVehicleDecayThreshold();
                if t > 0.0 && t < 24.0 {
                    decayThresh = t;
                }
            }
        }
        return ClampF(MaxF(20.0, decayThresh + 2.0), 18.0, 24.0);
    }

    public func ApplyVehicleHpClamp(veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(veh) || !veh.IsAttached() || !this.IsPlayerProtectedVehicle(veh) {
            return false;
        }
        let gi: GameInstance = this.GetGameInstance();
        let vehId: EntityID = veh.GetEntityID();
        let clampPct: Float = this.GetSafeHpClampPercent(veh);
        let gms: ref<GodModeSystem> = GameInstance.GetGodModeSystem(gi);
        if IsDefined(gms) {
            gms.AddGodMode(vehId, gameGodModeType.Immortal, n"cb2079_hp_clamp");
        }
        let sps: ref<StatPoolsSystem> = GameInstance.GetStatPoolsSystem(gi);
        if IsDefined(sps) {
            sps.RequestSettingStatPoolValueCustomLimit(Cast<StatsObjectID>(vehId), gamedataStatPoolType.Health, clampPct, veh, true);
            let decayMod: StatPoolModifier;
            decayMod.enabled = false;
            sps.RequestSettingModifier(Cast<StatsObjectID>(vehId), gamedataStatPoolType.Health, gameStatPoolModificationTypes.Decay, decayMod);
        }
        return true;
    }

    public func RemoveVehicleHpClampIfUnowned(veh: ref<VehicleObject>) -> Void {
        if !IsDefined(veh) {
            return;
        }
        let gi: GameInstance = this.GetGameInstance();
        let vehId: EntityID = veh.GetEntityID();
        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        let isOwned: Bool = veh.IsPlayerVehicle() || (IsDefined(ps) && ps.GetIsPlayerVehicle());
        let sps: ref<StatPoolsSystem> = GameInstance.GetStatPoolsSystem(gi);
        if isOwned {
            // Vanilla OnUnmountingEvent resets custom limit to 0.0; restore Stage-2 clamp floor for owned parked cars
            if IsDefined(sps) {
                let clampPct: Float = this.GetSafeHpClampPercent(veh);
                sps.RequestSettingStatPoolValueCustomLimit(Cast<StatsObjectID>(vehId), gamedataStatPoolType.Health, clampPct, veh, true);
                let decayMod: StatPoolModifier;
                decayMod.enabled = false;
                sps.RequestSettingModifier(Cast<StatsObjectID>(vehId), gamedataStatPoolType.Health, gameStatPoolModificationTypes.Decay, decayMod);
            }
            return;
        }
        let gms: ref<GodModeSystem> = GameInstance.GetGodModeSystem(gi);
        if IsDefined(gms) {
            gms.RemoveGodMode(vehId, gameGodModeType.Immortal, n"cb2079_hp_clamp");
        }
        if IsDefined(sps) {
            sps.RequestSettingStatPoolValueCustomLimit(Cast<StatsObjectID>(vehId), gamedataStatPoolType.Health, 0.0, veh, true);
            sps.RequestResetingModifier(Cast<StatsObjectID>(vehId), gamedataStatPoolType.Health, gameStatPoolModificationTypes.Decay);
        }
    }

    public func HasVehicleHpClamp(veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(veh) {
            return false;
        }
        let gms: ref<GodModeSystem> = GameInstance.GetGodModeSystem(this.GetGameInstance());
        return IsDefined(gms) && gms.HasGodMode(veh.GetEntityID(), gameGodModeType.Immortal);
    }

    public func GetVehicleHealthPercent(veh: ref<VehicleObject>) -> Float {
        if !IsDefined(veh) {
            return 0.0;
        }
        let sps: ref<StatPoolsSystem> = GameInstance.GetStatPoolsSystem(this.GetGameInstance());
        if !IsDefined(sps) {
            return 0.0;
        }
        return sps.GetStatPoolValue(Cast<StatsObjectID>(veh.GetEntityID()), gamedataStatPoolType.Health, true);
    }

    public func ApplyTestDamageToVehicle(veh: ref<VehicleObject>, dmgPct: Float) -> Float {
        if !IsDefined(veh) || !veh.IsAttached() {
            return -1.0;
        }
        let gi: GameInstance = this.GetGameInstance();
        let sps: ref<StatPoolsSystem> = GameInstance.GetStatPoolsSystem(gi);
        if !IsDefined(sps) {
            return -1.0;
        }
        let vehId: StatsObjectID = Cast<StatsObjectID>(veh.GetEntityID());
        let dmgPoints: Float = MaxF(1.0, sps.ToPoints(vehId, gamedataStatPoolType.Health, AbsF(dmgPct)));
        let hitEvent: ref<gameHitEvent> = new gameHitEvent();
        let attackData: ref<AttackData> = new AttackData();
        attackData.SetInstigator(veh);
        attackData.SetSource(veh);
        hitEvent.target = veh;
        hitEvent.attackData = attackData;
        StatPoolsManager.DrainStatPool(hitEvent, gamedataStatPoolType.Health, dmgPoints);
        return sps.GetStatPoolValue(vehId, gamedataStatPoolType.Health, true);
    }

    public func TriggerPermanentLoss(veh: ref<VehicleObject>, isImpound: Bool) -> Void {
        // Player/protected vehicle destroy & disable path permanently removed (zero disable HUD banner).
        if !isImpound || this.m_bustInProgress {
            return;
        }
        let gi: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        if !IsDefined(veh) || Cb2079QuestExemptions.IsExemptVehicleObject(veh) {
            return;
        }
        if IsDefined(player) && Cb2079QuestExemptions.IsExemptSceneForDrivingPenalty(gi, player) {
            return;
        }
        let blSys: ref<Edgerunners2079BlacklistSystem> = Edgerunners2079BlacklistSystem.Get(gi);
        if IsDefined(blSys) && blSys.IsRaceActive() {
            blSys.AbortRaceForVehicleLoss(true);
        }
    }

    public func OnDrivingSubTick(player: ref<PlayerPuppet>, veh: ref<VehicleObject>, dt: Float) -> Void {
        let gi: GameInstance = this.GetGameInstance();
        if !IsDefined(player) || !IsDefined(veh) {
            return;
        }
        if Cb2079QuestExemptions.IsExemptSceneForDrivingPenalty(gi, player) {
            return;
        }

        // 1. Submersion disable removed: protected player vehicles never disable or destroy in water.
        this.m_submersionTimer = 0.0;
        this.m_waterEventSubmerged = false;
        this.m_submergedVehicle = null;

        // 2. 5.0s NCPD BUSTED check
        if this.m_bustInProgress {
            return;
        }
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let slot: Int32 = IsDefined(stateSys) ? stateSys.GetSlotForRecord(veh.GetRecordID()) : -1;
        if slot < 0 {
            this.m_bustedTimer = 0.0;
            this.m_bustedThreshold = 5.0;
            return;
        }
        let thresh: Float = this.GetBustedThresholdForSlot(slot);
        this.m_bustedThreshold = thresh;
        let prevSys: ref<PreventionSystem> = GameInstance.GetScriptableSystemsContainer(gi).Get(n"PreventionSystem") as PreventionSystem;
        if !IsDefined(prevSys) {
            this.m_bustedTimer = 0.0;
            return;
        }
        let chasing: Bool = prevSys.IsChasingPlayer() && Equals(prevSys.GetStarState(), EStarState.Active);
        let speed: Float = AbsF(veh.GetCurrentSpeed());
        if chasing && speed < 3.0 && prevSys.Cb2079HasViewerAndCopWithin(player.GetWorldPosition(), 15.0) {
            this.m_bustedTimer += dt;
            if this.m_bustedTimer >= thresh {
                this.m_bustedTimer = 0.0;
                this.BeginBustedSequence(player, veh);
            }
        } else {
            this.m_bustedTimer = MaxF(0.0, this.m_bustedTimer - (dt * 1.5));
        }
    }

    private func BeginBustedSequence(player: ref<PlayerPuppet>, veh: ref<VehicleObject>) -> Void {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) {
            return;
        }
        let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
        if slot < 0 {
            return;
        }
        this.m_bustInProgress = true;
        let pursuitSys: ref<Edgerunners2079PursuitSystem> = Edgerunners2079PursuitSystem.Get(gi);
        if IsDefined(pursuitSys) {
            pursuitSys.LatchBustedInProgress(slot);
        }

        // Safe unmount-before-teleport sequence
        veh.ForceBrakesUntilStoppedOrFor(2.0);
        let ws: ref<WorkspotGameSystem> = GameInstance.GetWorkspotSystem(gi);
        if IsDefined(ws) {
            let zeroPos: Vector4;
            let identQuat: Quaternion;
            identQuat.r = 1.0;
            ws.UnmountFromVehicle(veh, player, true, zeroPos, identQuat, n"seat_front_left");
        }

        let cb: ref<Cb2079PrecinctTeleportCallback> = new Cb2079PrecinctTeleportCallback();
        cb.system = this;
        cb.impoundedSlot = slot;
        cb.retryCount = 0;
        this.m_precinctDelayId = GameInstance.GetDelaySystem(gi).DelayCallback(cb, 0.25, false);
    }

    public func FinalizePrecinctDrop(impoundedSlot: Int32, retryCount: Int32) -> Void {
        let gi: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        if !IsDefined(player) {
            this.m_bustInProgress = false;
            return;
        }
        let mountedVeh: ref<VehicleObject> = player.GetMountedVehicle();
        if IsDefined(mountedVeh) && mountedVeh.IsPlayerMounted() && retryCount < 6 {
            let cb: ref<Cb2079PrecinctTeleportCallback> = new Cb2079PrecinctTeleportCallback();
            cb.system = this;
            cb.impoundedSlot = impoundedSlot;
            cb.retryCount = retryCount + 1;
            this.m_precinctDelayId = GameInstance.GetDelaySystem(gi).DelayCallback(cb, 0.2, false);
            return;
        }

        // Ground nearest NCPD Precinct coordinate with tight +2.0m..-3.0m QueryFilter raycast
        let dropPos: Vector4 = this.FindNearestPrecinctPos(player.GetWorldPosition());
        dropPos = this.GroundCoordinateTight(gi, dropPos);
        let rot: EulerAngles;
        GameInstance.GetTeleportationFacility(gi).Teleport(player, dropPos, rot);

        let blSys: ref<Edgerunners2079BlacklistSystem> = Edgerunners2079BlacklistSystem.Get(gi);
        if IsDefined(blSys) && blSys.IsRaceActive() {
            blSys.AbortRaceForVehicleLoss(true);
        }

        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if IsDefined(stateSys) && impoundedSlot >= 0 {
            // Deduct NCPD fine (up to 1500 eddies); player keeps vehicle & upgrades (perm loss canceled)
            let bal: Int32 = stateSys.GetPlayerMoney();
            let fine: Int32 = Min(bal, 1500);
            if fine > 0 {
                stateSys.TrySpendMoney(fine);
            }
            stateSys.SetFact(Cb2079Facts.TotalBusted(), stateSys.GetFact(Cb2079Facts.TotalBusted()) + 1);
        }

        // Latch Busted BEFORE PreventionForceDeescalateRequest so PursuitSystem never fires a false PURSUIT EVADED
        let pursuitSys: ref<Edgerunners2079PursuitSystem> = Edgerunners2079PursuitSystem.Get(gi);
        if IsDefined(pursuitSys) {
            pursuitSys.NotifyPlayerBusted();
        }

        // De-escalate NCPD Heat_0
        let prevSys: ref<PreventionSystem> = GameInstance.GetScriptableSystemsContainer(gi).Get(n"PreventionSystem") as PreventionSystem;
        if IsDefined(prevSys) {
            let deesc: ref<PreventionForceDeescalateRequest> = new PreventionForceDeescalateRequest();
            deesc.fakeBlinkingDuration = 0.0;
            deesc.telemetryInfo = "Cb2079Busted";
            prevSys.QueueRequest(deesc);
        }

        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        if IsDefined(hudSys) {
            hudSys.ShowBanner("BUSTED - FINED BY NCPD (VEHICLE KEPT)");
        }
        this.m_bustInProgress = false;
    }

    private func FindNearestPrecinctPos(fromPos: Vector4) -> Vector4 {
        let bestIdx: Int32 = 0;
        let best: Vector4 = this.GetPrecinctPos(0);
        let bestDistSq: Float = Vector4.DistanceSquared(fromPos, best);
        let i: Int32 = 1;
        while i < 5 {
            let candidate: Vector4 = this.GetPrecinctPos(i);
            let dSq: Float = Vector4.DistanceSquared(fromPos, candidate);
            if dSq < bestDistSq {
                bestDistSq = dSq;
                best = candidate;
                bestIdx = i;
            }
            i += 1;
        }
        this.m_lastPrecinctIndex = bestIdx;
        return best;
    }

    private func GroundCoordinateTight(gi: GameInstance, pos: Vector4) -> Vector4 {
        let sqs: ref<SpatialQueriesSystem> = GameInstance.GetSpatialQueriesSystem(gi);
        if !IsDefined(sqs) {
            return pos;
        }
        let top: Vector4 = pos;
        top.Z += 2.0;
        let bottom: Vector4 = pos;
        bottom.Z -= 3.0;
        let filter: QueryFilter;
        QueryFilter.AddGroup(filter, n"Static");
        QueryFilter.AddGroup(filter, n"Terrain");
        QueryFilter.AddGroup(filter, n"PlayerBlocker");
        QueryFilter.AddGroup(filter, n"Collider");
        let trace: TraceResult;
        if sqs.SyncRaycastByQueryFilter(top, bottom, filter, trace, false, false) && TraceResult.IsValid(trace) {
            let hitPos: Vector4;
            hitPos.X = trace.position.X;
            hitPos.Y = trace.position.Y;
            hitPos.Z = trace.position.Z + 0.15;
            hitPos.W = 1.0;
            return hitPos;
        }
        return pos;
    }

    // Re-Buy Contract: Core Beaters (Slots 1..4) only; Blacklist Trophies (Slots 5..14) are permanent loss forever
    public func GetBeaterRebuyCost(slot: Int32) -> Int32 {
        switch slot {
            case 1: return 4000;
            case 2: return 6500;
            case 3: return 8000;
            case 4: return 11000;
            default: return 0;
        }
    }

    public func RebuyBeaterSlot(slot: Int32) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        if !IsDefined(stateSys) {
            return false;
        }
        if slot < 1 || slot > 4 {
            if IsDefined(hudSys) {
                hudSys.ShowBanner("BLACKLIST TROPHIES CANNOT BE RE-BOUGHT (PERMANENT LOSS)");
            }
            return false;
        }
        if !stateSys.IsSlotLostOrImpounded(slot) && stateSys.IsSlotUnlockedOwned(slot) {
            if IsDefined(hudSys) {
                hudSys.ShowBanner("BEATER ALREADY OWNED IN GARAGE");
            }
            return false;
        }
        let cost: Int32 = this.GetBeaterRebuyCost(slot);
        if !stateSys.TrySpendMoney(cost) {
            if IsDefined(hudSys) {
                hudSys.ShowBanner("INSUFFICIENT EDDIES FOR STOCK BEATER (" + IntToString(cost) + " E$)");
            }
            return false;
        }
        stateSys.SetFact(Cb2079Facts.SlotLost(slot), 0);
        stateSys.SetFact(Cb2079Facts.SlotImpounded(slot), 0);
        stateSys.ResetSlotCustomFacts(slot);
        let stockRec: String = stateSys.GetRecordStringForSlotAndTier(slot, 0);
        let vs: ref<VehicleSystem> = GameInstance.GetVehicleSystem(gi);
        if IsDefined(vs) {
            vs.EnablePlayerVehicle(stockRec, true, false);
            vs.SpawnPlayerVehicle(gamedataVehicleType.Car, TDBID.Create(stockRec), false);
        }
        if IsDefined(hudSys) {
            hudSys.ShowBanner("PURCHASED STOCK TIER 0: " + stateSys.GetSlotDisplayName(slot));
        }
        return true;
    }

    // Anti-Softlock Loaner (Slot 0): idempotent, 0 eddies, any Heat, available whenever 0 active slots owned
    public func ClaimLoanerBeater() -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        if !IsDefined(stateSys) {
            return false;
        }
        if stateSys.CountActiveOwnedSlots() > 0 {
            if IsDefined(hudSys) {
                hudSys.ShowBanner("LOANER UNAVAILABLE - YOU ALREADY OWN AN ACTIVE CAR");
            }
            return false;
        }
        if Cb2079Facts.IsCooldownActive(gi, Cb2079Facts.LoanerCdDay(), Cb2079Facts.LoanerCdSec()) {
            if IsDefined(hudSys) {
                hudSys.ShowBanner("LOANER COOLDOWN ACTIVE - WAIT BEFORE RE-CLAIMING");
            }
            return false;
        }
        stateSys.SetFact(Cb2079Facts.SlotLost(0), 0);
        stateSys.SetFact(Cb2079Facts.SlotImpounded(0), 0);
        stateSys.ResetSlotCustomFacts(0);
        Cb2079Facts.SetCooldownSeconds(gi, Cb2079Facts.LoanerCdDay(), Cb2079Facts.LoanerCdSec(), 60);
        let loanerRec: String = stateSys.GetRecordStringForSlotAndTier(0, 0);
        let vs: ref<VehicleSystem> = GameInstance.GetVehicleSystem(gi);
        if IsDefined(vs) {
            vs.EnablePlayerVehicle(loanerRec, true, false);
            vs.SpawnPlayerVehicle(gamedataVehicleType.Car, TDBID.Create(loanerRec), false);
        }
        if IsDefined(hudSys) {
            hudSys.ShowBanner("LOANER MAIMAI DELIVERED (0 E$)");
        }
        return true;
    }
}

@wrapMethod(StatPoolsManager)
public static func DrainStatPool(hitEvent: ref<gameHitEvent>, statPoolType: gamedataStatPoolType, value: Float) -> Void {
    if Equals(statPoolType, gamedataStatPoolType.Health) && IsDefined(hitEvent) && IsDefined(hitEvent.target) {
        let veh: ref<VehicleObject> = hitEvent.target as VehicleObject;
        if IsDefined(veh) {
            let gi: GameInstance = veh.GetGame();
            let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(gi);
            let isProtected: Bool = IsDefined(lossSys) && lossSys.IsPlayerProtectedVehicle(veh);
            let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
            let isSubmerged: Bool = !isProtected && IsDefined(ps) && ps.GetIsSubmerged();
            if IsDefined(lossSys) && !isSubmerged && lossSys.ShouldSuppressVehicleImpactHit(veh, hitEvent) {
                return;
            }
            if isProtected {
                let sps: ref<StatPoolsSystem> = GameInstance.GetStatPoolsSystem(gi);
                if IsDefined(sps) {
                    let vehId: StatsObjectID = Cast<StatsObjectID>(veh.GetEntityID());
                    let curPct: Float = sps.GetStatPoolValue(vehId, gamedataStatPoolType.Health, true);
                    let clampPct: Float = lossSys.GetSafeHpClampPercent(veh);
                    let maxDrainPct: Float = MaxF(0.0, curPct - clampPct);
                    let maxDrainPts: Float = sps.ToPoints(vehId, gamedataStatPoolType.Health, maxDrainPct);
                    if value > maxDrainPts {
                        lossSys.ApplyVehicleHpClamp(veh);
                        if maxDrainPts > 0.01 {
                            wrappedMethod(hitEvent, statPoolType, maxDrainPts);
                        }
                        GameObjectEffectHelper.StartEffectEvent(veh, n"damage_engine_stage2", false);
                        return;
                    }
                }
            }
        }
    }
    wrappedMethod(hitEvent, statPoolType, value);
}

@wrapMethod(VehicleComponent)
public func ReactToHPChange(destruction: Float) -> Void {
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) {
        let gi: GameInstance = veh.GetGame();
        let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(gi);
        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        if IsDefined(lossSys) && lossSys.IsPlayerProtectedVehicle(veh) {
            let clampPct: Float = lossSys.GetSafeHpClampPercent(veh);
            if destruction < (clampPct - 0.1) {
                lossSys.ApplyVehicleHpClamp(veh);
                let sps: ref<StatPoolsSystem> = GameInstance.GetStatPoolsSystem(gi);
                if IsDefined(sps) {
                    sps.RequestSettingStatPoolValue(Cast<StatsObjectID>(veh.GetEntityID()), gamedataStatPoolType.Health, clampPct, veh, true, true);
                }
                if IsDefined(ps) && ps.GetIsDestroyed() {
                    ps.SetIsDestroyed(false);
                }
                wrappedMethod(clampPct);
                GameObjectEffectHelper.StartEffectEvent(veh, n"damage_engine_stage2", false);
                return;
            }
        }
    }
    wrappedMethod(destruction);
}

@wrapMethod(VehicleComponent)
private func DisableVehicle() -> Void {
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) {
        let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(veh.GetGame());
        if IsDefined(lossSys) && lossSys.IsPlayerProtectedVehicle(veh) {
            lossSys.ApplyVehicleHpClamp(veh);
            return;
        }
    }
    wrappedMethod();
}

@wrapMethod(VehicleComponent)
public func ForceAboutToExplodeState() -> Void {
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) {
        let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(veh.GetGame());
        if IsDefined(lossSys) && lossSys.IsPlayerProtectedVehicle(veh) {
            lossSys.ApplyVehicleHpClamp(veh);
            return;
        }
    }
    wrappedMethod();
}

@wrapMethod(VehicleComponentPS)
public func SetIsDestroyed(value: Bool) -> Void {
    if value {
        if this.GetIsPlayerVehicle() {
            return;
        }
        let veh: ref<VehicleObject> = this.GetOwnerEntity();
        if IsDefined(veh) {
            let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(veh.GetGame());
            if IsDefined(lossSys) && lossSys.IsPlayerProtectedVehicle(veh) {
                return;
            }
        }
    }
    wrappedMethod(value);
}

@wrapMethod(VehicleComponent)
protected cb func OnDeath(evt: ref<gameDeathEvent>) -> Bool {
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) {
        let gi: GameInstance = veh.GetGame();
        let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(gi);
        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        if IsDefined(lossSys) && lossSys.IsPlayerProtectedVehicle(veh) {
            let clampPct: Float = lossSys.GetSafeHpClampPercent(veh);
            lossSys.ApplyVehicleHpClamp(veh);
            let sps: ref<StatPoolsSystem> = GameInstance.GetStatPoolsSystem(gi);
            if IsDefined(sps) {
                sps.RequestSettingStatPoolValue(Cast<StatsObjectID>(veh.GetEntityID()), gamedataStatPoolType.Health, clampPct, veh, true, true);
            }
            if IsDefined(ps) && ps.GetIsDestroyed() {
                ps.SetIsDestroyed(false);
            }
            this.ReactToHPChange(clampPct);
            GameObjectEffectHelper.StartEffectEvent(veh, n"damage_engine_stage2", false);
            return false;
        }
    }
    let ret: Bool = wrappedMethod(evt);
    if IsDefined(veh) && veh.IsPrevention() {
        let pursuitSys: ref<Edgerunners2079PursuitSystem> = Edgerunners2079PursuitSystem.Get(veh.GetGame());
        if IsDefined(pursuitSys) {
            pursuitSys.QueueForwardNcpdVehicleEvent(veh, 1);
        }
    }
    return ret;
}

@wrapMethod(VehicleComponent)
protected cb func OnExplodeEvent(evt: ref<VehicleExplodeEvent>) -> Bool {
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) {
        let gi: GameInstance = veh.GetGame();
        let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(gi);
        if IsDefined(lossSys) && lossSys.IsPlayerProtectedVehicle(veh) {
            let clampPct: Float = lossSys.GetSafeHpClampPercent(veh);
            lossSys.ApplyVehicleHpClamp(veh);
            let sps: ref<StatPoolsSystem> = GameInstance.GetStatPoolsSystem(gi);
            if IsDefined(sps) {
                sps.RequestSettingStatPoolValue(Cast<StatsObjectID>(veh.GetEntityID()), gamedataStatPoolType.Health, clampPct, veh, true, true);
            }
            let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
            if IsDefined(ps) && ps.GetIsDestroyed() {
                ps.SetIsDestroyed(false);
            }
            this.ReactToHPChange(clampPct);
            GameObjectEffectHelper.StartEffectEvent(veh, n"damage_engine_stage2", false);
            return false;
        }
    }
    let ret: Bool = wrappedMethod(evt);
    if IsDefined(veh) && veh.IsPrevention() {
        let pursuitSys: ref<Edgerunners2079PursuitSystem> = Edgerunners2079PursuitSystem.Get(veh.GetGame());
        if IsDefined(pursuitSys) {
            pursuitSys.QueueForwardNcpdVehicleEvent(veh, 2);
        }
    }
    return ret;
}

@wrapMethod(VehicleComponent)
protected cb func OnVehicleDamageStageTurnOffEvent(evt: ref<VehicleDamageStageTurnOffEvent>) -> Bool {
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) {
        let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(veh.GetGame());
        if IsDefined(lossSys) && lossSys.IsPlayerProtectedVehicle(veh) && lossSys.GetVehicleHealthPercent(veh) <= 25.0 {
            return false;
        }
    }
    let ret: Bool = wrappedMethod(evt);
    if IsDefined(veh) && veh.IsPrevention() {
        let pursuitSys: ref<Edgerunners2079PursuitSystem> = Edgerunners2079PursuitSystem.Get(veh.GetGame());
        if IsDefined(pursuitSys) {
            pursuitSys.QueueForwardNcpdVehicleEvent(veh, 2);
        }
    }
    return ret;
}

@wrapMethod(VehicleComponent)
protected cb func OnVehicleWaterEvent(evt: ref<VehicleWaterEvent>) -> Bool {
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) && IsDefined(evt) {
        let gi: GameInstance = veh.GetGame();
        let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(gi);
        if IsDefined(lossSys) && lossSys.IsPlayerProtectedVehicle(veh) {
            let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
            if IsDefined(ps) {
                if ps.GetIsSubmerged() {
                    ps.SetIsSubmerged(false);
                }
                if ps.GetIsDestroyed() {
                    ps.SetIsDestroyed(false);
                }
            }
            lossSys.ApplyVehicleHpClamp(veh);
            lossSys.NotifyWaterEvent(veh, false);
            if veh.IsPlayerMounted() {
                let player: ref<PlayerPuppet> = GetPlayer(gi);
                if IsDefined(player) {
                    ScriptedPuppet.ReevaluateOxygenConsumption(player);
                }
            }
            return false;
        }
    }
    let ret: Bool = wrappedMethod(evt);
    if IsDefined(veh) && IsDefined(evt) {
        let lossSys2: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(veh.GetGame());
        if IsDefined(lossSys2) {
            lossSys2.NotifyWaterEvent(veh, evt.isInWater);
        }
    }
    return ret;
}

@wrapMethod(VehicleComponent)
protected cb func OnVehicleNotifyPassengersOfCollision(evt: ref<VehicleNotifyPassengersOfCollision>) -> Bool {
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) && IsDefined(evt) {
        let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(veh.GetGame());
        if IsDefined(lossSys) && lossSys.ShouldSuppressPassengerCollision(veh, evt) {
            return false;
        }
    }
    return wrappedMethod(evt);
}

@wrapMethod(VehicleComponent)
protected cb func OnVehicleRepairEvent(re: ref<VehicleRepairEvent>) -> Bool {
    return wrappedMethod(re);
}
