module Edgerunners2079

public abstract class Edgerunners2079GarageTuningSpinnerStreetOps {
    public static func GetSpinnerTickCount(sys: ref<Edgerunners2079GarageTuningSystem>) -> Int32 {
        return sys.m_spinnerTickCount;
    }

    public static func GetSpinnerAngleRad(sys: ref<Edgerunners2079GarageTuningSystem>) -> Float {
        return sys.m_spinnerAngleRad;
    }

    public static func GetSpinnerCumulativeRad(sys: ref<Edgerunners2079GarageTuningSystem>) -> Float {
        return sys.m_spinnerCumulativeRad;
    }

    public static func GetSpinnerOmega(sys: ref<Edgerunners2079GarageTuningSystem>) -> Float {
        return sys.m_spinnerOmega;
    }

    public static func GetRearSpinnerAngleRad(sys: ref<Edgerunners2079GarageTuningSystem>) -> Float {
        return sys.m_rSpinnerAngleRad;
    }

    public static func GetRearSpinnerCumulativeRad(sys: ref<Edgerunners2079GarageTuningSystem>) -> Float {
        return sys.m_rSpinnerCumulativeRad;
    }

    public static func GetRearSpinnerOmega(sys: ref<Edgerunners2079GarageTuningSystem>) -> Float {
        return sys.m_rSpinnerOmega;
    }

    public static func IsSpinnerLoopRunning(sys: ref<Edgerunners2079GarageTuningSystem>) -> Bool {
        return sys.m_spinnerTickRunning;
    }

    public static func GetSpinnerMinIdleOmega(sys: ref<Edgerunners2079GarageTuningSystem>) -> Float {
        return 4.5;
    }

    public static func GetBoundSpinnerCount(sys: ref<Edgerunners2079GarageTuningSystem>) -> Int32 {
        let c: Int32 = 0;
        if IsDefined(sys.m_spinnerFL) { c += 1; }
        if IsDefined(sys.m_spinnerFR) { c += 1; }
        if IsDefined(sys.m_spinnerBL) { c += 1; }
        if IsDefined(sys.m_spinnerBR) { c += 1; }
        if IsDefined(sys.m_spinnerFLB) { c += 1; }
        if IsDefined(sys.m_spinnerFRB) { c += 1; }
        if IsDefined(sys.m_spinnerBLB) { c += 1; }
        if IsDefined(sys.m_spinnerBRB) { c += 1; }
        return c;
    }

    public static func GetSpinnerPlayerDist(sys: ref<Edgerunners2079GarageTuningSystem>) -> Float {
        let veh: ref<VehicleObject> = sys.m_spinnerVehicle;
        let player: ref<PlayerPuppet> = GetPlayer(sys.GetGarageGameInstance());
        if !IsDefined(veh) || !veh.IsAttached() || !IsDefined(player) {
            return 9999.0;
        }
        return Vector4.Distance(player.GetWorldPosition(), veh.GetWorldPosition());
    }

    public static func IsSpinnerWithinPlayerRange(sys: ref<Edgerunners2079GarageTuningSystem>) -> Bool {
        let veh: ref<VehicleObject> = sys.m_spinnerVehicle;
        let player: ref<PlayerPuppet> = GetPlayer(sys.GetGarageGameInstance());
        if !IsDefined(veh) || !veh.IsAttached() || !IsDefined(player) {
            return false;
        }
        return Vector4.DistanceSquared(player.GetWorldPosition(), veh.GetWorldPosition()) <= 400.0;
    }

    public static func TryWakeSpinnerIfWithinRange(sys: ref<Edgerunners2079GarageTuningSystem>, player: ref<PlayerPuppet>) -> Void {
        if sys.m_spinnerTickRunning || !IsDefined(player) {
            return;
        }
        let veh: ref<VehicleObject> = sys.m_spinnerVehicle;
        if !IsDefined(veh) || !veh.IsAttached() {
            return;
        }
        if Vector4.DistanceSquared(player.GetWorldPosition(), veh.GetWorldPosition()) <= 400.0 {
            if AbsF(sys.m_spinnerOmega) < 4.5 {
                sys.m_spinnerOmega = sys.m_spinnerOmega < 0.0 ? -4.5 : 4.5;
            }
            if AbsF(sys.m_rSpinnerOmega) < 4.5 {
                sys.m_rSpinnerOmega = sys.m_rSpinnerOmega < 0.0 ? -4.5 : 4.5;
            }
            sys.EnsureSpinnerTickLoopStarted();
        }
    }

    public static func PauseSpinnerTickLoop(sys: ref<Edgerunners2079GarageTuningSystem>) -> Void {
        sys.m_spinnerTickGen += 1;
        sys.m_spinnerTickRunning = false;
        let ds: ref<DelaySystem> = GameInstance.GetDelaySystem(sys.GetGarageGameInstance());
        if IsDefined(ds) {
            ds.CancelDelay(sys.m_spinnerTickDelayId);
        }
    }

    public static func InvalidateSpinnerComponentCache(sys: ref<Edgerunners2079GarageTuningSystem>) -> Void {
        sys.m_spinnerVehComp = null;
        sys.m_spinnerFL = null;
        sys.m_spinnerFR = null;
        sys.m_spinnerBL = null;
        sys.m_spinnerBR = null;
        sys.m_spinnerFLB = null;
        sys.m_spinnerFRB = null;
        sys.m_spinnerBLB = null;
        sys.m_spinnerBRB = null;
        sys.m_spinnerCompsBound = false;
        sys.m_spinnerBasePosCached = false;
    }

    public static func StopSpinnerTickLoop(sys: ref<Edgerunners2079GarageTuningSystem>) -> Void {
        sys.m_spinnerTickGen += 1;
        sys.m_spinnerTickRunning = false;
        sys.m_spinnerTestCoastMode = false;
        sys.m_spinnerVehicle = null;
        sys.InvalidateSpinnerComponentCache();
        sys.m_spinnerMissingTicks = 0;
        let ds: ref<DelaySystem> = GameInstance.GetDelaySystem(sys.GetGarageGameInstance());
        if IsDefined(ds) {
            ds.CancelDelay(sys.m_spinnerTickDelayId);
        }
    }

    public static func EnsureSpinnerTickLoopStarted(sys: ref<Edgerunners2079GarageTuningSystem>) -> Void {
        if sys.m_spinnerTickRunning {
            return;
        }
        let gi: GameInstance = sys.GetGarageGameInstance();
        sys.m_spinnerTickGen += 1;
        sys.m_spinnerTickRunning = true;
        sys.m_spinnerLastSimTime = EngineTime.ToFloat(GameInstance.GetSimTime(gi));
        sys.ScheduleNextSpinnerTick(sys.m_spinnerTickGen);
    }

    public static func ScheduleNextSpinnerTick(sys: ref<Edgerunners2079GarageTuningSystem>, gen: Int32) -> Void {
        let cb: ref<Cb2079SpinnerTickCallback> = new Cb2079SpinnerTickCallback();
        cb.system = sys;
        cb.generation = gen;
        sys.m_spinnerCallback = cb;
        sys.m_spinnerTickDelayId = GameInstance.GetDelaySystem(sys.GetGarageGameInstance()).DelayCallback(cb, 0.016, false);
    }

    public static func EnsureSpinnerLoopForVehicle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>) -> Void {
        if !IsDefined(veh) || !veh.IsAttached() {
            return;
        }
        sys.m_spinnerTestCoastMode = false;
        if !Equals(sys.m_spinnerVehicle, veh) {
            sys.InvalidateSpinnerComponentCache();
            sys.m_spinnerVehicle = veh;
        }
        if !sys.m_spinnerCompsBound {
            sys.BindSpinnerComponents(veh);
        }
        sys.m_spinnerMissingTicks = 0;
        sys.EnsureSpinnerTickLoopStarted();
    }

    public static func TriggerSpinnerCoastForTest(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, initOmega: Float) -> Bool {
        if !IsDefined(veh) || !veh.IsAttached() {
            return false;
        }
        sys.StopSpinnerTickLoop();
        veh.TurnEngineOn(false);
        sys.ZeroShowcaseVehicleVelocity(veh);
        veh.ForceBrakesUntilStoppedOrFor(10.0);
        sys.InvalidateSpinnerComponentCache();
        sys.m_spinnerVehicle = veh;
        sys.m_spinnerMissingTicks = 0;
        sys.m_spinnerTickCount = 0;
        sys.m_spinnerAngleRad = 0.0;
        sys.m_spinnerCumulativeRad = 0.0;
        sys.m_spinnerLastAppliedAngle = -999.0;
        sys.m_spinnerOmega = ClampF(initOmega, -45.0, 45.0);
        sys.m_rSpinnerAngleRad = 0.0;
        sys.m_rSpinnerCumulativeRad = 0.0;
        sys.m_rSpinnerLastAppliedAngle = -999.0;
        sys.m_rSpinnerOmega = ClampF(initOmega, -45.0, 45.0);
        sys.m_spinnerTestCoastMode = true;
        sys.EnsureSpinnerTickLoopStarted();
        return true;
    }

    public static func SpinnerStyleToCompId(sys: ref<Edgerunners2079GarageTuningSystem>, style: Int32) -> Int32 {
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

    public static func BindSpinnerComponents(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>) -> Int32 {
        let vc: ref<VehicleComponent> = sys.m_spinnerVehComp;
        if !IsDefined(vc) {
            vc = veh.GetVehicleComponent();
            sys.m_spinnerVehComp = vc;
        }
        if !IsDefined(vc) {
            return 0;
        }
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        let slot: Int32 = IsDefined(stateSys) ? stateSys.GetSlotForRecord(veh.GetRecordID()) : -1;
        let fSp: Int32 = sys.GetTuneFrontSpinnerStyle(veh, slot);
        let rSp: Int32 = sys.GetTuneRearSpinnerStyle(veh, slot);
        let fCompId: Int32 = sys.SpinnerStyleToCompId(fSp);
        let rCompId: Int32 = sys.SpinnerStyleToCompId(rSp);

        sys.m_spinnerFL = null;
        sys.m_spinnerFR = null;
        sys.m_spinnerFLB = null;
        sys.m_spinnerFRB = null;
        sys.m_spinnerBL = null;
        sys.m_spinnerBR = null;
        sys.m_spinnerBLB = null;
        sys.m_spinnerBRB = null;

        if fCompId > 0 {
            let pfxF: String = "cb2079_spinner_" + IntToString(fCompId) + "_std_";
            sys.m_spinnerFL = vc.Cb2079GetSpinnerComponent(StringToName(pfxF + "fl"));
            sys.m_spinnerFR = vc.Cb2079GetSpinnerComponent(StringToName(pfxF + "fr"));
            sys.m_spinnerFLB = vc.Cb2079GetSpinnerComponent(StringToName(pfxF + "flb"));
            sys.m_spinnerFRB = vc.Cb2079GetSpinnerComponent(StringToName(pfxF + "frb"));
        }
        if rCompId > 0 {
            let pfxR: String = "cb2079_spinner_" + IntToString(rCompId) + "_std_";
            sys.m_spinnerBL = vc.Cb2079GetSpinnerComponent(StringToName(pfxR + "bl"));
            sys.m_spinnerBR = vc.Cb2079GetSpinnerComponent(StringToName(pfxR + "br"));
            sys.m_spinnerBLB = vc.Cb2079GetSpinnerComponent(StringToName(pfxR + "blb"));
            sys.m_spinnerBRB = vc.Cb2079GetSpinnerComponent(StringToName(pfxR + "brb"));
        }
        let count: Int32 = 0;
        if IsDefined(sys.m_spinnerFL) { count += 1; }
        if IsDefined(sys.m_spinnerFR) { count += 1; }
        if IsDefined(sys.m_spinnerBL) { count += 1; }
        if IsDefined(sys.m_spinnerBR) { count += 1; }
        if IsDefined(sys.m_spinnerFLB) { count += 1; }
        if IsDefined(sys.m_spinnerFRB) { count += 1; }
        if IsDefined(sys.m_spinnerBLB) { count += 1; }
        if IsDefined(sys.m_spinnerBRB) { count += 1; }
        sys.m_spinnerCompsBound = count > 0;
        if count > 0 && !sys.m_spinnerBasePosCached {
            if IsDefined(sys.m_spinnerFL) { sys.m_spinnerBasePosFL = sys.m_spinnerFL.GetLocalPosition(); }
            if IsDefined(sys.m_spinnerFR) { sys.m_spinnerBasePosFR = sys.m_spinnerFR.GetLocalPosition(); }
            if IsDefined(sys.m_spinnerBL) { sys.m_spinnerBasePosBL = sys.m_spinnerBL.GetLocalPosition(); }
            if IsDefined(sys.m_spinnerBR) { sys.m_spinnerBasePosBR = sys.m_spinnerBR.GetLocalPosition(); }
            if IsDefined(sys.m_spinnerFLB) { sys.m_spinnerBasePosFLB = sys.m_spinnerFLB.GetLocalPosition(); }
            if IsDefined(sys.m_spinnerFRB) { sys.m_spinnerBasePosFRB = sys.m_spinnerFRB.GetLocalPosition(); }
            if IsDefined(sys.m_spinnerBLB) { sys.m_spinnerBasePosBLB = sys.m_spinnerBLB.GetLocalPosition(); }
            if IsDefined(sys.m_spinnerBRB) { sys.m_spinnerBasePosBRB = sys.m_spinnerBRB.GetLocalPosition(); }
            sys.m_spinnerBasePosCached = true;
        }
        return count;
    }

    // Coaxial spinner lateral compensation when wheel offset changes (empirically false: wheel_data already shifts brake_* bones!)
    public static func SyncSpinnerWheelOffset(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, offsetStep: Int32) -> Void {
        let kShiftSpinnersWithWheelOffset: Bool = false;
        if !kShiftSpinnersWithWheelOffset || !IsDefined(veh) || !veh.IsAttached() {
            return;
        }
        if !Equals(sys.m_spinnerVehicle, veh) || !sys.m_spinnerCompsBound {
            let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
            if !IsDefined(vc) || !vc.Cb2079HasSpinnerComponents() {
                return;
            }
            sys.m_spinnerVehicle = veh;
            sys.InvalidateSpinnerComponentCache();
            if sys.BindSpinnerComponents(veh) <= 0 {
                return;
            }
        }
        if !sys.m_spinnerBasePosCached {
            return;
        }
        let kWheelOffsetOutboardSign: Float = -1.0;
        let deltaOut: Float = Cast<Float>(Clamp(offsetStep, -10, 20)) * 0.005 * kWheelOffsetOutboardSign;
        let fl: ref<IPlacedComponent> = sys.m_spinnerFL;
        if IsDefined(fl) { let pFL: Vector4 = sys.m_spinnerBasePosFL; pFL.X += deltaOut; fl.SetLocalPosition(pFL); }
        let bl: ref<IPlacedComponent> = sys.m_spinnerBL;
        if IsDefined(bl) { let pBL: Vector4 = sys.m_spinnerBasePosBL; pBL.X += deltaOut; bl.SetLocalPosition(pBL); }
        let flb: ref<IPlacedComponent> = sys.m_spinnerFLB;
        if IsDefined(flb) { let pFLB: Vector4 = sys.m_spinnerBasePosFLB; pFLB.X += deltaOut; flb.SetLocalPosition(pFLB); }
        let blb: ref<IPlacedComponent> = sys.m_spinnerBLB;
        if IsDefined(blb) { let pBLB: Vector4 = sys.m_spinnerBasePosBLB; pBLB.X += deltaOut; blb.SetLocalPosition(pBLB); }
        // Right brake_* slots are unrotated (+X outboard), so negate deltaOut relative to left (-X outboard)
        let fr: ref<IPlacedComponent> = sys.m_spinnerFR;
        if IsDefined(fr) { let pFR: Vector4 = sys.m_spinnerBasePosFR; pFR.X -= deltaOut; fr.SetLocalPosition(pFR); }
        let br: ref<IPlacedComponent> = sys.m_spinnerBR;
        if IsDefined(br) { let pBR: Vector4 = sys.m_spinnerBasePosBR; pBR.X -= deltaOut; br.SetLocalPosition(pBR); }
        let frb: ref<IPlacedComponent> = sys.m_spinnerFRB;
        if IsDefined(frb) { let pFRB: Vector4 = sys.m_spinnerBasePosFRB; pFRB.X -= deltaOut; frb.SetLocalPosition(pFRB); }
        let brb: ref<IPlacedComponent> = sys.m_spinnerBRB;
        if IsDefined(brb) { let pBRB: Vector4 = sys.m_spinnerBasePosBRB; pBRB.X -= deltaOut; brb.SetLocalPosition(pBRB); }
    }

    public static func ApplyCachedSpinnerAngle(sys: ref<Edgerunners2079GarageTuningSystem>, angleRad: Float) -> Int32 {
        return Edgerunners2079GarageTuningSpinnerStreetOps.ApplyCachedSpinnerAngles(sys, angleRad, angleRad);
    }

    public static func ApplyCachedSpinnerAngles(sys: ref<Edgerunners2079GarageTuningSystem>, frontAngleRad: Float, rearAngleRad: Float) -> Int32 {
        let halfF: Float = frontAngleRad * 0.5;
        let sF: Float = SinF(halfF);
        let cF: Float = CosF(halfF);
        let qLF: Quaternion;
        qLF.i = -sF; qLF.j = 0.0; qLF.k = 0.0; qLF.r = cF;
        let qRF: Quaternion;
        qRF.i = 0.0; qRF.j = sF; qRF.k = cF; qRF.r = 0.0;

        let halfR: Float = rearAngleRad * 0.5;
        let sR: Float = SinF(halfR);
        let cR: Float = CosF(halfR);
        let qLR: Quaternion;
        qLR.i = -sR; qLR.j = 0.0; qLR.k = 0.0; qLR.r = cR;
        let qRR: Quaternion;
        qRR.i = 0.0; qRR.j = sR; qRR.k = cR; qRR.r = 0.0;

        let applied: Int32 = 0;
        let fl: ref<IPlacedComponent> = sys.m_spinnerFL;
        if IsDefined(fl) { fl.SetLocalOrientation(qLF); applied += 1; }
        let fr: ref<IPlacedComponent> = sys.m_spinnerFR;
        if IsDefined(fr) { fr.SetLocalOrientation(qRF); applied += 1; }
        let flb: ref<IPlacedComponent> = sys.m_spinnerFLB;
        if IsDefined(flb) { flb.SetLocalOrientation(qLF); applied += 1; }
        let frb: ref<IPlacedComponent> = sys.m_spinnerFRB;
        if IsDefined(frb) { frb.SetLocalOrientation(qRF); applied += 1; }

        let bl: ref<IPlacedComponent> = sys.m_spinnerBL;
        if IsDefined(bl) { bl.SetLocalOrientation(qLR); applied += 1; }
        let br: ref<IPlacedComponent> = sys.m_spinnerBR;
        if IsDefined(br) { br.SetLocalOrientation(qRR); applied += 1; }
        let blb: ref<IPlacedComponent> = sys.m_spinnerBLB;
        if IsDefined(blb) { blb.SetLocalOrientation(qLR); applied += 1; }
        let brb: ref<IPlacedComponent> = sys.m_spinnerBRB;
        if IsDefined(brb) { brb.SetLocalOrientation(qRR); applied += 1; }
        return applied;
    }

    private static func StepAxleOmega(curOmega: Float, dt: Float, signedFwdSpeed: Float, within20m: Bool, speedMult: Float) -> Float {
        let omega: Float = curOmega;
        let clampedMult: Float = ClampF(speedMult, -3.0, 3.0);
        if AbsF(clampedMult) < 0.01 {
            omega *= MaxF(0.0, 1.0 - 4.0 * dt);
            if AbsF(omega) < 0.08 {
                omega = 0.0;
            }
        } else {
            let absMult: Float = AbsF(clampedMult);
            let dirSign: Float = clampedMult < 0.0 ? -1.0 : 1.0;
            let minIdle: Float = 4.5 * absMult;
            let maxOmega: Float = 45.0 * absMult;
            let targetOmega: Float = ClampF((signedFwdSpeed / 0.32) * clampedMult, -maxOmega, maxOmega);
            if AbsF(signedFwdSpeed) <= 0.8 || (omega * targetOmega >= 0.0 && AbsF(omega) > AbsF(targetOmega)) {
                let dragRate: Float = within20m ? 0.55 : 2.5;
                omega *= MaxF(0.0, 1.0 - dragRate * dt);
                if within20m {
                    let desiredIdle: Float = dirSign * minIdle;
                    if (dirSign > 0.0 && omega < desiredIdle) || (dirSign < 0.0 && omega > desiredIdle) {
                        omega += (desiredIdle - omega) * ClampF(dt * 4.5, 0.0, 1.0);
                    }
                } else if AbsF(omega) < 0.08 {
                    omega = 0.0;
                }
            } else {
                omega += (targetOmega - omega) * ClampF(dt * 3.8, 0.0, 1.0);
            }
        }
        return omega;
    }

    public static func StepSpinnerPhysics(sys: ref<Edgerunners2079GarageTuningSystem>, dt: Float, signedFwdSpeed: Float, within20m: Bool, speedMult: Float) -> Float {
        sys.m_spinnerOmega = Edgerunners2079GarageTuningSpinnerStreetOps.StepAxleOmega(sys.m_spinnerOmega, dt, signedFwdSpeed, within20m, speedMult);
        let dAngle: Float = sys.m_spinnerOmega * dt;
        sys.m_spinnerCumulativeRad += AbsF(dAngle);
        sys.m_spinnerAngleRad += dAngle;
        let twoPi: Float = 6.28318530;
        if sys.m_spinnerAngleRad > twoPi {
            sys.m_spinnerAngleRad -= twoPi;
        } else if sys.m_spinnerAngleRad < -twoPi {
            sys.m_spinnerAngleRad += twoPi;
        }
        return dAngle;
    }

    public static func StepRearSpinnerPhysics(sys: ref<Edgerunners2079GarageTuningSystem>, dt: Float, signedFwdSpeed: Float, within20m: Bool, speedMult: Float) -> Float {
        sys.m_rSpinnerOmega = Edgerunners2079GarageTuningSpinnerStreetOps.StepAxleOmega(sys.m_rSpinnerOmega, dt, signedFwdSpeed, within20m, speedMult);
        let dAngle: Float = sys.m_rSpinnerOmega * dt;
        sys.m_rSpinnerCumulativeRad += AbsF(dAngle);
        sys.m_rSpinnerAngleRad += dAngle;
        let twoPi: Float = 6.28318530;
        if sys.m_rSpinnerAngleRad > twoPi {
            sys.m_rSpinnerAngleRad -= twoPi;
        } else if sys.m_rSpinnerAngleRad < -twoPi {
            sys.m_rSpinnerAngleRad += twoPi;
        }
        return dAngle;
    }

    public static func OnSpinnerTick(sys: ref<Edgerunners2079GarageTuningSystem>, gen: Int32) -> Void {
        if !sys.m_spinnerTickRunning || gen != sys.m_spinnerTickGen {
            return;
        }
        let veh: ref<VehicleObject> = sys.m_spinnerVehicle;
        if !IsDefined(veh) || !veh.IsAttached() {
            sys.StopSpinnerTickLoop();
            return;
        }
        let gi: GameInstance = sys.GetGarageGameInstance();
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(gi));
        let dt: Float = ClampF(nowSim - sys.m_spinnerLastSimTime, 0.004, 0.05);
        sys.m_spinnerLastSimTime = nowSim;
        sys.m_spinnerTickCount += 1;

        let player: ref<PlayerPuppet> = GetPlayer(gi);
        let within20m: Bool = sys.m_spinnerTestCoastMode || (IsDefined(player) && Vector4.DistanceSquared(player.GetWorldPosition(), veh.GetWorldPosition()) <= 400.0);

        let vel: Vector4 = veh.GetLinearVelocity();
        let fwd: Vector4 = veh.GetWorldForward();
        let signedFwdSpeed: Float = sys.m_spinnerTestCoastMode ? 0.0 : (vel.X * fwd.X + vel.Y * fwd.Y);

        // Turn spinners off cleanly whenever V is > 20m away from a parked car (preserve m_spinnerVehicle for auto-wake <= 20m)
        if !within20m && AbsF(signedFwdSpeed) < 0.8 {
            sys.m_spinnerOmega = 0.0;
            sys.m_rSpinnerOmega = 0.0;
            sys.PauseSpinnerTickLoop();
            return;
        }

        let stateSysSp: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let spSlot: Int32 = IsDefined(stateSysSp) ? stateSysSp.GetSlotForRecord(veh.GetRecordID()) : -1;
        let fSpeedMult: Float = Cast<Float>(sys.GetTuneFrontSpinnerSpeedPct(veh, spSlot)) / 100.0;
        let rSpeedMult: Float = Cast<Float>(sys.GetTuneRearSpinnerSpeedPct(veh, spSlot)) / 100.0;
        let dAngleF: Float = sys.StepSpinnerPhysics(dt, signedFwdSpeed, within20m, fSpeedMult);
        let dAngleR: Float = Edgerunners2079GarageTuningSpinnerStreetOps.StepRearSpinnerPhysics(sys, dt, signedFwdSpeed, within20m, rSpeedMult);

        if !sys.m_spinnerCompsBound {
            if sys.BindSpinnerComponents(veh) <= 0 {
                sys.m_spinnerMissingTicks += 1;
                if sys.m_spinnerMissingTicks >= 60 {
                    sys.StopSpinnerTickLoop();
                    return;
                }
                sys.ScheduleNextSpinnerTick(gen);
                return;
            }
            sys.m_spinnerMissingTicks = 0;
        }

        let needApply: Bool = AbsF(dAngleF) >= 0.0005 || AbsF(sys.m_spinnerAngleRad - sys.m_spinnerLastAppliedAngle) >= 0.0005
            || AbsF(dAngleR) >= 0.0005 || AbsF(sys.m_rSpinnerAngleRad - sys.m_rSpinnerLastAppliedAngle) >= 0.0005;
        if needApply {
            let applied: Int32 = sys.ApplyCachedSpinnerAngles(sys.m_spinnerAngleRad, sys.m_rSpinnerAngleRad);
            if applied <= 0 {
                sys.InvalidateSpinnerComponentCache();
                sys.m_spinnerMissingTicks += 1;
                if sys.m_spinnerMissingTicks >= 60 {
                    sys.StopSpinnerTickLoop();
                    return;
                }
            } else {
                sys.m_spinnerMissingTicks = 0;
                sys.m_spinnerLastAppliedAngle = sys.m_spinnerAngleRad;
                sys.m_rSpinnerLastAppliedAngle = sys.m_rSpinnerAngleRad;
            }
        }

        // Only turn off spinners when V is > 20m away and parked at rest (auto-wakes on re-entry <= 20m)
        if !within20m && AbsF(sys.m_spinnerOmega) < 0.05 && AbsF(sys.m_rSpinnerOmega) < 0.05 && AbsF(signedFwdSpeed) < 0.8 {
            sys.PauseSpinnerTickLoop();
            return;
        }
        sys.ScheduleNextSpinnerTick(gen);
    }

    // =========================================================================
    // Unified Dual-Tier All-Car Tune Facade (Slots 0..127 + Street EntityID Table)
    // =========================================================================
    public static func GetStreetTuneRev(sys: ref<Edgerunners2079GarageTuningSystem>) -> Int32 {
        return sys.m_streetTuneRev;
    }

    public static func GetStreetTuneCount(sys: ref<Edgerunners2079GarageTuningSystem>) -> Int32 {
        return ArraySize(sys.m_streetTunes);
    }

    public static func FindStreetTune(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>) -> ref<Cb2079StreetTuneEntry> {
        if !IsDefined(veh) { return null; }
        let eid: EntityID = veh.GetEntityID();
        let i: Int32 = 0;
        while i < ArraySize(sys.m_streetTunes) {
            if sys.m_streetTunes[i].entityId == eid {
                return sys.m_streetTunes[i];
            }
            i += 1;
        }
        return null;
    }

    public static func GetOrCreateStreetTune(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>) -> ref<Cb2079StreetTuneEntry> {
        let existing: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        if IsDefined(existing) {
            return existing;
        }
        let gi: GameInstance = sys.GetGarageGameInstance();
        let i: Int32 = ArraySize(sys.m_streetTunes) - 1;
        while i >= 0 {
            let ent: wref<Entity> = GameInstance.FindEntityByID(gi, sys.m_streetTunes[i].entityId);
            if !IsDefined(ent) || !ent.IsAttached() {
                ArrayErase(sys.m_streetTunes, i);
            }
            i -= 1;
        }
        while ArraySize(sys.m_streetTunes) >= 48 {
            ArrayErase(sys.m_streetTunes, 0);
        }
        let entry: ref<Cb2079StreetTuneEntry> = new Cb2079StreetTuneEntry();
        entry.entityId = veh.GetEntityID();
        entry.stockDecalsEnabled = true;
        entry.spinnerSpeedPct = 100;
        entry.rearSpinnerSpeedPct = 100;
        entry.doubleWingHeightCm = 45;
        ArrayPush(sys.m_streetTunes, entry);
        sys.m_streetTuneRev += 1;
        return entry;
    }

    public static func GetFrontSplitterDisplayName(sys: ref<Edgerunners2079GarageTuningSystem>, idx: Int32) -> String {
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

    public static func GetRearSpoilerDisplayName(sys: ref<Edgerunners2079GarageTuningSystem>, idx: Int32) -> String {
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

    public static func GetDoubleWingDisplayName(sys: ref<Edgerunners2079GarageTuningSystem>, idx: Int32) -> String {
        switch Clamp(idx, 0, 5) {
            case 1: return "GT HIGH";
            case 2: return "SWAN";
            case 3: return "SPLIT";
            case 4: return "CLK GTR";
            case 5: return "RAIL";
            default: return "NONE";
        }
    }

    public static func GetTuneAxlesUnlinked(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Bool {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) && stateSys.GetSlotAxlesUnlinked(slot);
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        return IsDefined(st) && st.axlesUnlinked;
    }

    public static func SetTuneAxlesUnlinked(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, unlinked: Bool) -> Bool {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotAxlesUnlinked(slot, unlinked);
            if !unlinked {
                stateSys.SetSlotRearCamberDeg(slot, stateSys.GetSlotCamber(slot));
                stateSys.SetSlotRearWheelOffset(slot, stateSys.GetSlotWheelOffset(slot));
                stateSys.SetSlotRearRideHeightMm5(slot, stateSys.GetSlotRideHeightMm5(slot));
                stateSys.SetSlotRearWheelSize(slot, stateSys.GetSlotWheelSize(slot));
                stateSys.SetSlotRearTireSidewall(slot, stateSys.GetSlotTireSidewall(slot));
                stateSys.SetSlotRearRimStyle(slot, stateSys.GetSlotRimStyle(slot));
                stateSys.SetSlotRearSpinnerStyle(slot, stateSys.GetSlotSpinnerStyle(slot));
                stateSys.SetSlotRearSpinnerSpeedPct(slot, stateSys.GetSlotSpinnerSpeedPct(slot));
            }
            let liveVeh: ref<VehicleObject> = IsDefined(veh) ? veh : sys.ResolveLiveVehicleForSlot(slot);
            if IsDefined(liveVeh) {
                if !unlinked {
                    sys.ApplyWheelSizeForSlotToVehicle(liveVeh, slot);
                } else {
                    sys.ApplyDualStanceForVehicle(liveVeh, slot);
                }
            }
            if slot >= 1 && slot <= 4 && !unlinked {
                // Re-sync garage TweakXL physics record on beater re-link without kicking V out of the seat
                let giSync: GameInstance = sys.GetGarageGameInstance();
                let vsSync: ref<VehicleSystem> = GameInstance.GetVehicleSystem(giSync);
                if IsDefined(vsSync) {
                    let effWsSync: Int32 = sys.GetEffectiveAxleWheelSize(liveVeh, slot, 0);
                    let nextRecSync: String = stateSys.GetRecordStringForSlotConfig(
                        slot, stateSys.GetSlotTier(slot), stateSys.GetSlotStance(slot),
                        effWsSync, stateSys.GetSlotTireSidewall(slot)
                    );
                    stateSys.RevokeAllRecordsForSlot(slot);
                    vsSync.EnablePlayerVehicle(nextRecSync, true, false);
                }
            }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        if (unlinked && !st.axlesUnlinked) || !unlinked {
            st.rearCamber = st.frontCamber;
            st.rearOffset = st.frontOffset;
            st.rearRideHeight = st.frontRideHeight;
            st.rearWheelSize = st.wheelSize;
            st.rearTireSidewall = st.tireSidewall;
            st.rearRimStyle = st.rimStyle;
            st.rearSpinnerStyle = st.spinnerStyle;
            st.rearSpinnerSpeedPct = st.spinnerSpeedPct;
        }
        st.axlesUnlinked = unlinked;
        sys.m_streetTuneRev += 1;
        if !unlinked {
            let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
            if IsDefined(vc) {
                vc.Cb2079ApplyWheelAndSidewallDual(-1, st.wheelSize, st.tireSidewall, st.rimStyle, st.spinnerStyle, st.rearWheelSize, st.rearTireSidewall, st.rearRimStyle, st.rearSpinnerStyle);
                let anySp: Bool = (st.spinnerStyle > 0 && vc.Cb2079HasSpinnerStyleForAxle(st.spinnerStyle, false)) || (st.rearSpinnerStyle > 0 && vc.Cb2079HasSpinnerStyleForAxle(st.rearSpinnerStyle, true));
                if anySp {
                    sys.InvalidateSpinnerComponentCache();
                    sys.EnsureSpinnerLoopForVehicle(veh);
                } else if Equals(sys.m_spinnerVehicle, veh) {
                    sys.StopSpinnerTickLoop();
                }
            }
        }
        sys.ApplyDualStanceForVehicle(veh, -1);
        return true;
    }

    public static func GetTuneFrontCamber(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotCamber(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        return IsDefined(st) ? st.frontCamber : 0;
    }

    public static func GetTuneRearCamber(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotRearCamber(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        if !IsDefined(st) { return 0; }
        return st.axlesUnlinked ? st.rearCamber : st.frontCamber;
    }

    public static func SetTuneCamber(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, axle: Int32, deg: Int32) -> Bool {
        let clamped: Int32 = Clamp(deg, -30, 30);
        let unlinked: Bool = sys.GetTuneAxlesUnlinked(veh, slot);
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            if !IsDefined(stateSys) { return false; }
            if !unlinked {
                stateSys.SetSlotCamberDeg(slot, clamped);
                stateSys.SetSlotRearCamberDeg(slot, clamped);
            } else if axle == 1 {
                stateSys.SetSlotRearCamberDeg(slot, clamped);
            } else {
                stateSys.SetSlotCamberDeg(slot, clamped);
            }
            let liveVehC: ref<VehicleObject> = IsDefined(veh) ? veh : sys.ResolveLiveVehicleForSlot(slot);
            if IsDefined(liveVehC) { sys.ApplyDualStanceForVehicle(liveVehC, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        if !unlinked { st.frontCamber = clamped; st.rearCamber = clamped; }
        else if axle == 1 { st.rearCamber = clamped; }
        else { st.frontCamber = clamped; }
        sys.m_streetTuneRev += 1;
        sys.ApplyDualStanceForVehicle(veh, -1);
        return true;
    }

    public static func GetTuneFrontOffset(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotWheelOffset(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        return IsDefined(st) ? st.frontOffset : 0;
    }

    public static func GetTuneRearOffset(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotRearWheelOffset(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        if !IsDefined(st) { return 0; }
        return st.axlesUnlinked ? st.rearOffset : st.frontOffset;
    }

    public static func SetTuneOffset(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, axle: Int32, step: Int32) -> Bool {
        let clamped: Int32 = Clamp(step, -10, 20);
        let unlinked: Bool = sys.GetTuneAxlesUnlinked(veh, slot);
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            if !IsDefined(stateSys) { return false; }
            if !unlinked {
                stateSys.SetSlotWheelOffset(slot, clamped);
                stateSys.SetSlotRearWheelOffset(slot, clamped);
            } else if axle == 1 {
                stateSys.SetSlotRearWheelOffset(slot, clamped);
            } else {
                stateSys.SetSlotWheelOffset(slot, clamped);
            }
            let liveVehO: ref<VehicleObject> = IsDefined(veh) ? veh : sys.ResolveLiveVehicleForSlot(slot);
            if IsDefined(liveVehO) { sys.ApplyDualStanceForVehicle(liveVehO, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        if !unlinked { st.frontOffset = clamped; st.rearOffset = clamped; }
        else if axle == 1 { st.rearOffset = clamped; }
        else { st.frontOffset = clamped; }
        sys.m_streetTuneRev += 1;
        sys.ApplyDualStanceForVehicle(veh, -1);
        return true;
    }

    public static func GetTuneFrontRideHeight(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotRideHeightMm5(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        return IsDefined(st) ? st.frontRideHeight : 0;
    }

    public static func GetTuneRearRideHeight(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotRearRideHeightMm5(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        if !IsDefined(st) { return 0; }
        return st.axlesUnlinked ? st.rearRideHeight : st.frontRideHeight;
    }

    public static func SetTuneRideHeight(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, axle: Int32, step: Int32) -> Bool {
        let clamped: Int32 = Clamp(step, -25, 50);
        let unlinked: Bool = sys.GetTuneAxlesUnlinked(veh, slot);
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            if !IsDefined(stateSys) { return false; }
            if !unlinked {
                stateSys.SetSlotRideHeightMm5(slot, clamped);
                stateSys.SetSlotRearRideHeightMm5(slot, clamped);
            } else if axle == 1 {
                stateSys.SetSlotRearRideHeightMm5(slot, clamped);
            } else {
                stateSys.SetSlotRideHeightMm5(slot, clamped);
            }
            let liveVehR: ref<VehicleObject> = IsDefined(veh) ? veh : sys.ResolveLiveVehicleForSlot(slot);
            if IsDefined(liveVehR) { sys.ApplyDualStanceForVehicle(liveVehR, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        if !unlinked { st.frontRideHeight = clamped; st.rearRideHeight = clamped; }
        else if axle == 1 { st.rearRideHeight = clamped; }
        else { st.frontRideHeight = clamped; }
        sys.m_streetTuneRev += 1;
        sys.ApplyDualStanceForVehicle(veh, -1);
        return true;
    }

    public static func ApplyDualStanceForVehicle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Void {
        if !IsDefined(veh) { return; }
        let fCam: Int32 = sys.GetTuneFrontCamber(veh, slot);
        let rCam: Int32 = sys.GetTuneRearCamber(veh, slot);
        let fOff: Int32 = sys.GetTuneFrontOffset(veh, slot);
        let rOff: Int32 = sys.GetTuneRearOffset(veh, slot);
        let fRide: Int32 = sys.GetTuneFrontRideHeight(veh, slot);
        let rRide: Int32 = sys.GetTuneRearRideHeight(veh, slot);
        sys.ApplyWheelStanceToVehicleDual(veh, fCam, rCam, fOff, rOff, fRide, rRide);
    }

    public static func GetTuneFrontSplitter(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotFrontSplitter(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        return IsDefined(st) ? st.frontSplitter : 0;
    }

    public static func GetTuneRearSpoiler(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotRearSpoiler(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        return IsDefined(st) ? st.rearSpoiler : 0;
    }

    public static func GetTuneFrontSplitterWelded(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Bool {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotFrontSplitterWelded(slot) : false;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        return IsDefined(st) ? st.frontSplitterWelded : false;
    }

    public static func GetTuneFrontSplitterXmas(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Bool {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotFrontSplitterXmas(slot) : false;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        return IsDefined(st) ? st.frontSplitterXmas : false;
    }

    public static func GetTuneRearSpoilerWelded(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Bool {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotRearSpoilerWelded(slot) : false;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        return IsDefined(st) ? st.rearSpoilerWelded : false;
    }

    public static func GetTuneRearSpoilerXmas(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Bool {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotRearSpoilerXmas(slot) : false;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        return IsDefined(st) ? st.rearSpoilerXmas : false;
    }

    public static func GetTuneDoubleWingStyle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotDoubleWingStyle(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        return IsDefined(st) ? st.doubleWingStyle : 0;
    }

    public static func GetTuneDoubleWingHeightCm(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotDoubleWingHeightCm(slot) : 45;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        if IsDefined(st) && st.doubleWingHeightCm >= 20 {
            return Clamp(st.doubleWingHeightCm, 20, 100);
        }
        return 45;
    }

    public static func GetTuneEvenMoreFestive(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Bool {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotEvenMoreFestive(slot) : false;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        return IsDefined(st) ? st.evenMoreFestive : false;
    }

    public static func SetTuneEvenMoreFestive(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, enabled: Bool) -> Bool {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotEvenMoreFestive(slot, enabled);
            if IsDefined(veh) { sys.ApplyAeroForVehicle(veh, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        st.evenMoreFestive = enabled;
        sys.m_streetTuneRev += 1;
        sys.ApplyAeroForVehicle(veh, -1);
        return true;
    }

    public static func ApplyAeroForVehicle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if !IsDefined(veh) { return 0; }
        let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
        if !IsDefined(vc) { return 0; }
        let driftSys: ref<Edgerunners2079DriftPhysicsSystem> = Edgerunners2079DriftPhysicsSystem.Get(sys.GetGarageGameInstance());
        let phaseBOn: Bool = IsDefined(driftSys) ? driftSys.GetLiveXmasPhaseBOn() : true;
        return vc.Cb2079ApplyAeroPartsEx(
            sys.GetTuneFrontSplitter(veh, slot),
            sys.GetTuneRearSpoiler(veh, slot),
            sys.GetTuneFrontSplitterWelded(veh, slot),
            sys.GetTuneFrontSplitterXmas(veh, slot),
            sys.GetTuneRearSpoilerWelded(veh, slot),
            sys.GetTuneRearSpoilerXmas(veh, slot),
            sys.GetTuneDoubleWingStyle(veh, slot),
            sys.GetTuneDoubleWingHeightCm(veh, slot),
            phaseBOn,
            sys.GetTuneEvenMoreFestive(veh, slot)
        );
    }

    public static func SetTuneFrontSplitterWelded(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, enabled: Bool) -> Bool {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotFrontSplitterWelded(slot, enabled);
            if IsDefined(veh) { sys.ApplyAeroForVehicle(veh, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        st.frontSplitterWelded = enabled;
        sys.m_streetTuneRev += 1;
        sys.ApplyAeroForVehicle(veh, -1);
        return true;
    }

    public static func SetTuneFrontSplitterXmas(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, enabled: Bool) -> Bool {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotFrontSplitterXmas(slot, enabled);
            if IsDefined(veh) { sys.ApplyAeroForVehicle(veh, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        st.frontSplitterXmas = enabled;
        sys.m_streetTuneRev += 1;
        sys.ApplyAeroForVehicle(veh, -1);
        return true;
    }

    public static func SetTuneRearSpoilerWelded(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, enabled: Bool) -> Bool {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotRearSpoilerWelded(slot, enabled);
            if IsDefined(veh) { sys.ApplyAeroForVehicle(veh, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        st.rearSpoilerWelded = enabled;
        sys.m_streetTuneRev += 1;
        sys.ApplyAeroForVehicle(veh, -1);
        return true;
    }

    public static func SetTuneRearSpoilerXmas(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, enabled: Bool) -> Bool {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotRearSpoilerXmas(slot, enabled);
            if IsDefined(veh) { sys.ApplyAeroForVehicle(veh, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        st.rearSpoilerXmas = enabled;
        sys.m_streetTuneRev += 1;
        sys.ApplyAeroForVehicle(veh, -1);
        return true;
    }

    public static func SetTuneDoubleWingStyle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, style: Int32) -> Bool {
        let clamped: Int32 = Clamp(style, 0, 5);
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotDoubleWingStyle(slot, clamped);
            if IsDefined(veh) { sys.ApplyAeroForVehicle(veh, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        st.doubleWingStyle = clamped;
        sys.m_streetTuneRev += 1;
        sys.ApplyAeroForVehicle(veh, -1);
        return true;
    }

    public static func SetTuneDoubleWingHeightCm(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, heightCm: Int32) -> Bool {
        let clamped: Int32 = Clamp(heightCm, 20, 100);
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotDoubleWingHeightCm(slot, clamped);
            if IsDefined(veh) { sys.ApplyAeroForVehicle(veh, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        st.doubleWingHeightCm = clamped;
        sys.m_streetTuneRev += 1;
        sys.ApplyAeroForVehicle(veh, -1);
        return true;
    }

    public static func SetTuneFrontSplitter(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, idx: Int32) -> Bool {
        let clamped: Int32 = Clamp(idx, 0, 7);
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotFrontSplitter(slot, clamped);
            if IsDefined(veh) { sys.ApplyAeroForVehicle(veh, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        st.frontSplitter = clamped;
        sys.m_streetTuneRev += 1;
        sys.ApplyAeroForVehicle(veh, -1);
        return true;
    }

    public static func SetTuneRearSpoiler(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, idx: Int32) -> Bool {
        let clamped: Int32 = Clamp(idx, 0, 9);
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotRearSpoiler(slot, clamped);
            if IsDefined(veh) { sys.ApplyAeroForVehicle(veh, slot); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        st.rearSpoiler = clamped;
        sys.m_streetTuneRev += 1;
        sys.ApplyAeroForVehicle(veh, -1);
        return true;
    }

    public static func GetTuneRimStyle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotRimStyle(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        return IsDefined(st) ? st.rimStyle : 0;
    }

    public static func GetTuneRearRimStyle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotRearRimStyle(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        if !IsDefined(st) { return 0; }
        return st.axlesUnlinked ? st.rearRimStyle : st.rimStyle;
    }

    public static func GetTuneWheelSize(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotWheelSize(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        return IsDefined(st) ? st.wheelSize : 0;
    }

    public static func GetTuneRearWheelSize(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotRearWheelSize(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        if !IsDefined(st) { return 0; }
        return st.axlesUnlinked ? st.rearWheelSize : st.wheelSize;
    }

    private static func ApplyStreetDualWheelsAndSpinners(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, st: ref<Cb2079StreetTuneEntry>) -> Void {
        let fWs: Int32 = st.wheelSize;
        let fSw: Int32 = st.tireSidewall;
        let fRs: Int32 = st.rimStyle;
        let fSp: Int32 = st.spinnerStyle;
        let rWs: Int32 = st.axlesUnlinked ? st.rearWheelSize : fWs;
        let rSw: Int32 = st.axlesUnlinked ? st.rearTireSidewall : fSw;
        let rRs: Int32 = st.axlesUnlinked ? st.rearRimStyle : fRs;
        let rSp: Int32 = st.axlesUnlinked ? st.rearSpinnerStyle : fSp;
        let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
        if IsDefined(vc) {
            vc.Cb2079ApplyWheelAndSidewallDual(-1, fWs, fSw, fRs, fSp, rWs, rSw, rRs, rSp);
            let anySp: Bool = (fSp > 0 && vc.Cb2079HasSpinnerStyleForAxle(fSp, false)) || (rSp > 0 && vc.Cb2079HasSpinnerStyleForAxle(rSp, true));
            if anySp {
                sys.InvalidateSpinnerComponentCache();
                sys.EnsureSpinnerLoopForVehicle(veh);
            } else if Equals(sys.m_spinnerVehicle, veh) {
                sys.StopSpinnerTickLoop();
            }
        }
        sys.ApplyDualStanceForVehicle(veh, -1);
    }

    public static func ReapplyStreetTuneToVehicle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>) -> Void {
        if !IsDefined(veh) || !veh.IsAttached() {
            return;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        if !IsDefined(st) {
            return;
        }
        Edgerunners2079GarageTuningSpinnerStreetOps.ApplyStreetDualWheelsAndSpinners(sys, veh, st);
        if st.paintPreset > 0 {
            sys.ApplyPaintPresetToVehicle(veh, st.paintPreset);
        } else {
            let vcP: ref<VehicleComponent> = veh.GetVehicleComponent();
            if IsDefined(vcP) {
                vcP.Cb2079SetStockDecalsEnabled(st.stockDecalsEnabled);
            }
        }
        if st.light1 > 0 { sys.ApplyLightChannelToVehicle(veh, 1, st.light1); }
        if st.light0 > 0 { sys.ApplyLightChannelToVehicle(veh, 0, st.light0); }
        if st.light2 > 0 { sys.ApplyLightChannelToVehicle(veh, 2, st.light2); }
        if st.light3 > 0 { sys.ApplyLightChannelToVehicle(veh, 3, st.light3); }
        sys.ApplyAeroForVehicle(veh, -1);
    }

    public static func SetTuneWheelSize(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, wheelSize: Int32) -> Bool {
        return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneAxleWheelSize(sys, veh, slot, 0, wheelSize);
    }

    public static func SetTuneAxleWheelSize(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, axle: Int32, wheelSize: Int32) -> Bool {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let ok: Bool = sys.SetSlotAxleWheelSizePreset(slot, axle, wheelSize);
            if ok && IsDefined(veh) && !Equals(veh, sys.ResolveLiveVehicleForSlot(slot)) {
                sys.RepairFlatTiresOnVehicle(veh);
                sys.ApplyWheelSizeForSlotToVehicle(veh, slot);
            }
            return ok;
        }
        if !IsDefined(veh) { return false; }
        let clamped: Int32 = Clamp(wheelSize, 0, 2);
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        if !st.axlesUnlinked { st.wheelSize = clamped; st.rearWheelSize = clamped; }
        else if axle == 1 { st.rearWheelSize = clamped; }
        else { st.wheelSize = clamped; }
        sys.m_streetTuneRev += 1;
        sys.RepairFlatTiresOnVehicle(veh);
        Edgerunners2079GarageTuningSpinnerStreetOps.ApplyStreetDualWheelsAndSpinners(sys, veh, st);
        return true;
    }

    public static func SetTuneRimStyle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, rimStyle: Int32) -> Bool {
        return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneAxleRimStyle(sys, veh, slot, 0, rimStyle);
    }

    public static func SetTuneAxleRimStyle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, axle: Int32, rimStyle: Int32) -> Bool {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let ok: Bool = sys.SetSlotAxleRimStyle(slot, axle, rimStyle);
            if ok && IsDefined(veh) && !Equals(veh, sys.ResolveLiveVehicleForSlot(slot)) {
                sys.RepairFlatTiresOnVehicle(veh);
                sys.ApplyWheelSizeForSlotToVehicle(veh, slot);
            }
            return ok;
        }
        if !IsDefined(veh) { return false; }
        let clamped: Int32 = Clamp(rimStyle, 0, 8);
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        if !st.axlesUnlinked {
            st.rimStyle = clamped;
            st.rearRimStyle = clamped;
            if clamped == 0 {
                st.spinnerStyle = 0;
                st.rearSpinnerStyle = 0;
            } else if st.spinnerStyle == 0 && (clamped == 5 || clamped == 6) {
                let autoSp: Int32 = clamped == 5 ? 1 : 2;
                st.spinnerStyle = autoSp;
                st.rearSpinnerStyle = autoSp;
            }
        } else if axle == 1 {
            st.rearRimStyle = clamped;
            if clamped == 0 {
                st.rearSpinnerStyle = 0;
            } else if st.rearSpinnerStyle == 0 && (clamped == 5 || clamped == 6) {
                st.rearSpinnerStyle = clamped == 5 ? 1 : 2;
            }
        } else {
            st.rimStyle = clamped;
            if clamped == 0 {
                st.spinnerStyle = 0;
            } else if st.spinnerStyle == 0 && (clamped == 5 || clamped == 6) {
                st.spinnerStyle = clamped == 5 ? 1 : 2;
            }
        }
        sys.m_streetTuneRev += 1;
        sys.RepairFlatTiresOnVehicle(veh);
        Edgerunners2079GarageTuningSpinnerStreetOps.ApplyStreetDualWheelsAndSpinners(sys, veh, st);
        return true;
    }

    public static func GetTuneTireSidewall(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotTireSidewall(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        return IsDefined(st) ? st.tireSidewall : 0;
    }

    public static func GetTuneRearTireSidewall(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotRearTireSidewall(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        if !IsDefined(st) { return 0; }
        return st.axlesUnlinked ? st.rearTireSidewall : st.tireSidewall;
    }

    public static func SetTuneTireSidewall(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, sidewall: Int32) -> Bool {
        return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneAxleTireSidewall(sys, veh, slot, 0, sidewall);
    }

    public static func SetTuneAxleTireSidewall(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, axle: Int32, sidewall: Int32) -> Bool {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let ok: Bool = sys.SetSlotAxleTireSidewallPreset(slot, axle, sidewall);
            if ok && IsDefined(veh) && !Equals(veh, sys.ResolveLiveVehicleForSlot(slot)) {
                sys.RepairFlatTiresOnVehicle(veh);
                sys.ApplyWheelSizeForSlotToVehicle(veh, slot);
            }
            return ok;
        }
        if !IsDefined(veh) { return false; }
        let clamped: Int32 = Clamp(sidewall, 0, 3);
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        if !st.axlesUnlinked { st.tireSidewall = clamped; st.rearTireSidewall = clamped; }
        else if axle == 1 { st.rearTireSidewall = clamped; }
        else { st.tireSidewall = clamped; }
        sys.m_streetTuneRev += 1;
        sys.RepairFlatTiresOnVehicle(veh);
        Edgerunners2079GarageTuningSpinnerStreetOps.ApplyStreetDualWheelsAndSpinners(sys, veh, st);
        return true;
    }

    public static func GetTuneSpinnerStyle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotSpinnerStyle(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        return IsDefined(st) ? st.spinnerStyle : 0;
    }

    public static func GetTuneRearSpinnerStyle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotRearSpinnerStyle(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        if !IsDefined(st) { return 0; }
        return st.axlesUnlinked ? st.rearSpinnerStyle : st.spinnerStyle;
    }

    public static func SetTuneSpinnerStyle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, style: Int32) -> Bool {
        return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneAxleSpinnerStyle(sys, veh, slot, 0, style);
    }

    public static func SetTuneAxleSpinnerStyle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, axle: Int32, style: Int32) -> Bool {
        let clamped: Int32 = Clamp(style, 0, 6);
        let unlinked: Bool = sys.GetTuneAxlesUnlinked(veh, slot);
        let isRear: Bool = unlinked && axle == 1;
        if clamped > 0 && IsDefined(veh) {
            let vcPre: ref<VehicleComponent> = veh.GetVehicleComponent();
            if IsDefined(vcPre) && !vcPre.Cb2079HasSpinnerStyleForAxle(clamped, isRear) {
                return false;
            }
        }
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let ok: Bool = sys.SetSlotAxleSpinnerStyle(slot, axle, clamped);
            if ok && IsDefined(veh) && !Equals(veh, sys.ResolveLiveVehicleForSlot(slot)) {
                sys.ApplyWheelSizeForSlotToVehicle(veh, slot);
            }
            return ok;
        }
        if !IsDefined(veh) { return false; }
        let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
        if clamped > 0 && (!IsDefined(vc) || !vc.Cb2079HasSpinnerStyleForAxle(clamped, isRear)) {
            return false;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        if !st.axlesUnlinked { st.spinnerStyle = clamped; st.rearSpinnerStyle = clamped; }
        else if axle == 1 { st.rearSpinnerStyle = clamped; }
        else { st.spinnerStyle = clamped; }
        sys.m_streetTuneRev += 1;
        Edgerunners2079GarageTuningSpinnerStreetOps.ApplyStreetDualWheelsAndSpinners(sys, veh, st);
        return true;
    }

    public static func GetTuneSpinnerSpeedPct(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotSpinnerSpeedPct(slot) : 100;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        return IsDefined(st) ? st.spinnerSpeedPct : 100;
    }

    public static func GetTuneRearSpinnerSpeedPct(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotRearSpinnerSpeedPct(slot) : 100;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        if !IsDefined(st) { return 100; }
        return st.axlesUnlinked ? st.rearSpinnerSpeedPct : st.spinnerSpeedPct;
    }

    public static func SetTuneSpinnerSpeedPct(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, pct: Int32) -> Bool {
        return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneAxleSpinnerSpeedPct(sys, veh, slot, 0, pct);
    }

    public static func SetTuneAxleSpinnerSpeedPct(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, axle: Int32, pct: Int32) -> Bool {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            return sys.SetSlotAxleSpinnerSpeedPct(slot, axle, pct);
        }
        if !IsDefined(veh) { return false; }
        let clamped: Int32 = Clamp(pct, -300, 300);
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        if !st.axlesUnlinked { st.spinnerSpeedPct = clamped; st.rearSpinnerSpeedPct = clamped; }
        else if axle == 1 { st.rearSpinnerSpeedPct = clamped; }
        else { st.spinnerSpeedPct = clamped; }
        sys.m_streetTuneRev += 1;
        return true;
    }

    public static func GetTuneModularPart(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, catId: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotModularPart(slot, catId) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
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

    public static func SetTuneModularPart(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, catId: Int32, level: Int32) -> Bool {
        let lv: Int32 = Clamp(level, 0, 3);
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotModularPart(slot, catId, lv);
            if catId == 5 && IsDefined(veh) && lv > 0 { sys.ApplyPursuitArmorToVehicle(veh, lv); }
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        switch catId {
            case 0: st.part0 = lv; break;
            case 1: st.part1 = lv; break;
            case 2: st.part2 = lv; break;
            case 3: st.part3 = lv; break;
            case 4: st.part4 = lv; break;
            case 5: st.part5 = lv; sys.ApplyPursuitArmorToVehicle(veh, lv); break;
            default: break;
        }
        sys.m_streetTuneRev += 1;
        return true;
    }

    public static func MaxAllPartsForVehicle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Bool {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            return sys.UpgradeAllSlotModularParts(slot);
        }
        if !IsDefined(veh) { return false; }
        let c: Int32 = 0;
        while c <= 5 {
            sys.SetTuneModularPart(veh, -1, c, 3);
            c += 1;
        }
        return true;
    }

    public static func GetTuneHandlingSlider(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, sliderId: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotHandlingSlider(slot, sliderId) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        if !IsDefined(st) { return 0; }
        if sliderId == 0 { return st.tuneDrift; }
        if sliderId == 2 { return st.tuneAero; }
        return 0;
    }

    public static func SetTuneHandlingSlider(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, sliderId: Int32, val: Int32) -> Bool {
        let clamped: Int32 = Clamp(val, -5, 5);
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotHandlingSlider(slot, sliderId, clamped);
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        if sliderId == 0 { st.tuneDrift = clamped; }
        else if sliderId == 2 { st.tuneAero = clamped; }
        sys.m_streetTuneRev += 1;
        return true;
    }

    public static func GetTuneLightChannel(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, chId: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotLightChannel(slot, chId) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        if !IsDefined(st) { return 0; }
        switch chId {
            case 0: return st.light0;
            case 1: return st.light1;
            case 2: return st.light2;
            case 3: return st.light3;
            default: return 0;
        }
    }

    public static func SetTuneLightChannel(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, chId: Int32, preset: Int32) -> Bool {
        let p: Int32 = Clamp(preset, 0, 6);
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            return sys.SetSlotLightChannelPreset(slot, chId, p);
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        switch chId {
            case 0: st.light0 = p; break;
            case 1: st.light1 = p; break;
            case 2: st.light2 = p; break;
            case 3: st.light3 = p; break;
            default: break;
        }
        sys.m_streetTuneRev += 1;
        sys.ApplyLightChannelToVehicle(veh, chId, p);
        return true;
    }

    public static func GetTunePaint(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotPaint(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        return IsDefined(st) ? st.paintPreset : 0;
    }

    public static func SetTunePaint(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, preset: Int32) -> Bool {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            return sys.SetSlotPaintPreset(slot, preset);
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        st.paintPreset = Clamp(preset, 0, 8);
        sys.m_streetTuneRev += 1;
        sys.ApplyPaintPresetToVehicle(veh, st.paintPreset);
        return true;
    }

    public static func GetTuneStockDecalsEnabled(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Bool {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return !IsDefined(stateSys) || stateSys.GetSlotStockDecalsEnabled(slot);
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        return !IsDefined(st) || st.stockDecalsEnabled;
    }

    public static func SetTuneStockDecalsEnabled(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, enabled: Bool) -> Bool {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            return sys.SetSlotStockDecalsEnabled(slot, enabled);
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        st.stockDecalsEnabled = enabled;
        sys.m_streetTuneRev += 1;
        let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
        if IsDefined(vc) {
            vc.Cb2079SetStockDecalsEnabled(enabled);
        }
        return true;
    }

    public static func GetTuneHornRaw(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            return IsDefined(stateSys) ? stateSys.GetSlotHorn(slot) : 0;
        }
        let st: ref<Cb2079StreetTuneEntry> = sys.FindStreetTune(veh);
        return IsDefined(st) ? Clamp(st.horn, 0, 4) : 0;
    }

    public static func SetTuneHorn(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, horn: Int32) -> Bool {
        let clamped: Int32 = Clamp(horn, 0, 4);
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
            if !IsDefined(stateSys) { return false; }
            stateSys.SetSlotHorn(slot, clamped);
            return true;
        }
        if !IsDefined(veh) { return false; }
        let st: ref<Cb2079StreetTuneEntry> = sys.GetOrCreateStreetTune(veh);
        st.horn = clamped;
        sys.m_streetTuneRev += 1;
        return true;
    }

}
