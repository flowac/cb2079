module Edgerunners2079

import Audioware.AudioSettingsExt
import Audioware.DynamicEmitterEvent
import Audioware.Tween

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
                if this.slot >= 0 && this.slot <= Cb2079Facts.MaxSlot() {
                    let stCb: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(veh.GetGame());
                    if IsDefined(stCb) && stCb.HasAnySlotWheelCustom(this.slot) {
                        garageSys.ApplyWheelSizeForSlotToVehicle(veh, this.slot);
                    } else {
                        garageSys.ApplyDualStanceForVehicle(veh, this.slot);
                    }
                    garageSys.ApplyAllLightChannelsForSlot(veh, this.slot);
                    garageSys.ApplyDecalsForSlotToVehicle(veh, this.slot);
                    garageSys.ApplyAeroForVehicle(veh, this.slot);
                } else {
                    if IsDefined(garageSys.FindStreetTune(veh)) {
                        garageSys.ReapplyStreetTuneToVehicle(veh);
                    } else {
                        garageSys.ApplyDualStanceForVehicle(veh, -1);
                        if this.underglowPreset > 0 {
                            garageSys.ApplyLightChannelToVehicle(veh, 3, this.underglowPreset);
                        }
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

public class Cb2079ScaleRefreshCallback extends DelayCallback {
    public let vehicle: wref<VehicleObject>;
    public let generation: Int32;

    public func Call() -> Void {
        let veh: ref<VehicleObject> = this.vehicle;
        if IsDefined(veh) && veh.IsAttached() {
            let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
            if IsDefined(vc) {
                vc.Cb2079FlushPendingScaleRefresh(this.generation);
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
    public let rearWheelSize: Int32;
    public let rimStyle: Int32;
    public let rearRimStyle: Int32;
    public let tireSidewall: Int32;
    public let rearTireSidewall: Int32;
    public let spinnerStyle: Int32;
    public let rearSpinnerStyle: Int32;
    public let spinnerSpeedPct: Int32;
    public let rearSpinnerSpeedPct: Int32;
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
    public let horn: Int32;
}

public class Edgerunners2079GarageTuningSystem extends ScriptableSystem {
    private let m_a1ProbeEntityId: EntityID;

    // A1 probe bridge: string/ref-only params avoid Lua->script CName/EntityID value marshaling quirks.
    public func Cb2079A1SetProbeTarget(veh: ref<VehicleObject>) -> Void {
        if IsDefined(veh) {
            this.m_a1ProbeEntityId = veh.GetEntityID();
        }
    }

    public func Cb2079A1AudioVersion() -> String {
        return GameInstance.GetAudioSystemExt(this.GetGameInstance()).Version();
    }

    public func Cb2079A1AudioDuration(soundStr: String) -> Float {
        return GameInstance.GetAudioSystemExt(this.GetGameInstance()).Duration(StringToName(soundStr));
    }

    public func Cb2079A1EmittersCount() -> Int32 {
        return GameInstance.GetAudioSystemExt(this.GetGameInstance()).EmittersCount();
    }

    public func Cb2079A1RegisterEmitter(tagStr: String) -> Bool {
        return GameInstance.GetAudioSystemExt(this.GetGameInstance()).RegisterEmitter(this.m_a1ProbeEntityId, StringToName(tagStr));
    }

    public func Cb2079A1IsEmitterRegistered(tagStr: String) -> Bool {
        return GameInstance.GetAudioSystemExt(this.GetGameInstance()).IsRegisteredEmitter(this.m_a1ProbeEntityId, StringToName(tagStr));
    }

    public func Cb2079A1UnregisterEmitter(tagStr: String) -> Bool {
        return GameInstance.GetAudioSystemExt(this.GetGameInstance()).UnregisterEmitter(this.m_a1ProbeEntityId, StringToName(tagStr));
    }

    public func Cb2079A1PlayLoopOnVehicle(veh: ref<VehicleObject>, soundStr: String, tagStr: String) -> ref<DynamicEmitterEvent> {
        let ext: ref<AudioSettingsExt> = new AudioSettingsExt();
        ext.loop = true;
        let ev: ref<DynamicEmitterEvent> = DynamicEmitterEvent.Create(StringToName(soundStr), StringToName(tagStr), ext);
        if IsDefined(veh) {
            veh.QueueEvent(ev);
        }
        return ev;
    }

    public func Cb2079A1PlayOnceOnVehicle(veh: ref<VehicleObject>, soundStr: String, tagStr: String) -> ref<DynamicEmitterEvent> {
        let ext: ref<AudioSettingsExt> = null;
        let ev: ref<DynamicEmitterEvent> = DynamicEmitterEvent.Create(StringToName(soundStr), StringToName(tagStr), ext);
        if IsDefined(veh) {
            veh.QueueEvent(ev);
        }
        return ev;
    }

    public func Cb2079A1PlayOnEmitter(soundStr: String, tagStr: String) -> Void {
        let ext: ref<AudioSettingsExt> = null;
        GameInstance.GetAudioSystemExt(this.GetGameInstance()).PlayOnEmitter(StringToName(soundStr), this.m_a1ProbeEntityId, StringToName(tagStr), ext);
    }

    public func Cb2079A1StopOnEmitter(soundStr: String, tagStr: String) -> Void {
        let tw: ref<Tween> = null;
        GameInstance.GetAudioSystemExt(this.GetGameInstance()).StopOnEmitter(StringToName(soundStr), this.m_a1ProbeEntityId, StringToName(tagStr), tw);
    }

    public func Cb2079A1EventPosition(ev: ref<DynamicEmitterEvent>) -> Float {
        if !IsDefined(ev) {
            return -1.0;
        }
        return ev.Position();
    }

    public func Cb2079A1EventStop(ev: ref<DynamicEmitterEvent>) -> Void {
        if IsDefined(ev) {
            let tw: ref<Tween> = null;
            ev.Stop(tw);
        }
    }

    public let m_armorAppliedEntities: array<EntityID>;
    private let m_ecuTargetVehicle: wref<VehicleObject>;
    private let m_lastAttachedVehicle: wref<VehicleObject>;
    private let m_lastMountedVehicle: wref<VehicleObject>;
    private let m_trackedPlayerVehicles: array<wref<VehicleObject>>;
    private let m_pendingRestoreAttaches: array<wref<VehicleObject>>;
    public let m_streetTunes: array<ref<Cb2079StreetTuneEntry>>;
    public let m_streetTuneRev: Int32;
    public let m_appSwapVehicle: wref<VehicleObject>;
    public let m_appSwapGuardUntilSim: Float;
    private let m_totalFlatTiresRepaired: Int32;

    // 60 Hz free-spinning flywheel spinner state (with cached component refs & reusable callback; supports 4w & 6w)
    public let m_spinnerVehicle: wref<VehicleObject>;
    public let m_spinnerVehComp: wref<VehicleComponent>;
    public let m_spinnerFL: wref<IPlacedComponent>;
    public let m_spinnerFR: wref<IPlacedComponent>;
    public let m_spinnerBL: wref<IPlacedComponent>;
    public let m_spinnerBR: wref<IPlacedComponent>;
    public let m_spinnerFLB: wref<IPlacedComponent>;
    public let m_spinnerFRB: wref<IPlacedComponent>;
    public let m_spinnerBLB: wref<IPlacedComponent>;
    public let m_spinnerBRB: wref<IPlacedComponent>;
    public let m_spinnerCompsBound: Bool;
    public let m_spinnerBasePosCached: Bool;
    public let m_spinnerBasePosFL: Vector4;
    public let m_spinnerBasePosFR: Vector4;
    public let m_spinnerBasePosBL: Vector4;
    public let m_spinnerBasePosBR: Vector4;
    public let m_spinnerBasePosFLB: Vector4;
    public let m_spinnerBasePosFRB: Vector4;
    public let m_spinnerBasePosBLB: Vector4;
    public let m_spinnerBasePosBRB: Vector4;
    public let m_spinnerCallback: ref<Cb2079SpinnerTickCallback>;
    public let m_spinnerTickGen: Int32;
    public let m_spinnerTickDelayId: DelayID;
    public let m_spinnerTickRunning: Bool;
    public let m_spinnerLastSimTime: Float;
    public let m_spinnerTickCount: Int32;
    public let m_spinnerMissingTicks: Int32;
    public let m_spinnerOmega: Float;
    public let m_spinnerAngleRad: Float;
    public let m_spinnerCumulativeRad: Float;
    public let m_spinnerLastAppliedAngle: Float;
    public let m_rSpinnerOmega: Float;
    public let m_rSpinnerAngleRad: Float;
    public let m_rSpinnerCumulativeRad: Float;
    public let m_rSpinnerLastAppliedAngle: Float;
    public let m_spinnerTestCoastMode: Bool;

    // Lifted / unlinked rake driver seating alignment bridge & *ForTest calibration vector
    public let m_stancePivotY: Float;
    public let m_stancePivotZ: Float;
    public let m_stancePitchCapRad: Float;
    public let m_driverCamLiftGainZ: Float;
    public let m_driverCamPitchGainY: Float;
    public let m_driverCamPitchGainZ: Float;
    public let m_driverCamPitchAngleGain: Float;
    public let m_driverBridgeAppliedCam: Bool;
    public let m_lastAppliedAvgLiftM: Float;
    public let m_lastAppliedPitchRad: Float;
    public let m_lastAppliedRigPosY: Float;
    public let m_lastAppliedRigPosZ: Float;

    public static func Get(gi: GameInstance) -> ref<Edgerunners2079GarageTuningSystem> {
        return GameInstance.GetScriptableSystemsContainer(gi).Get(n"Edgerunners2079.Edgerunners2079GarageTuningSystem") as Edgerunners2079GarageTuningSystem;
    }

    public func OnAttach() -> Void {
        this.ResetStanceDriverBridgeForTest();
    }

    public func OnRestored(saveVersion: Int32, gameVersion: Int32) -> Void {
        ArrayClear(this.m_armorAppliedEntities);
        // Attach requests may already have populated these arrays. Preserve live cars;
        // StateSystem's post-restore request flushes pending attaches and reapplies tunes.
        let trackedIdx: Int32 = ArraySize(this.m_trackedPlayerVehicles) - 1;
        while trackedIdx >= 0 {
            let tracked: ref<VehicleObject> = this.m_trackedPlayerVehicles[trackedIdx];
            if !IsDefined(tracked) || !tracked.IsAttached() {
                ArrayErase(this.m_trackedPlayerVehicles, trackedIdx);
            }
            trackedIdx -= 1;
        }
        let pendingIdx: Int32 = ArraySize(this.m_pendingRestoreAttaches) - 1;
        while pendingIdx >= 0 {
            let pending: ref<VehicleObject> = this.m_pendingRestoreAttaches[pendingIdx];
            if !IsDefined(pending) || !pending.IsAttached() {
                ArrayErase(this.m_pendingRestoreAttaches, pendingIdx);
            }
            pendingIdx -= 1;
        }
        ArrayClear(this.m_streetTunes);
        this.m_streetTuneRev = 0;
        this.m_ecuTargetVehicle = null;
        this.m_lastMountedVehicle = null;
        this.m_appSwapVehicle = null;
        this.m_appSwapGuardUntilSim = 0.0;
        this.ClearMountedDriverStanceBridge();
        this.ResetStanceDriverBridgeForTest();
        this.StopSpinnerTickLoop();
    }

    public func OnDetach() -> Void {
        ArrayClear(this.m_armorAppliedEntities);
        ArrayClear(this.m_streetTunes);
        ArrayClear(this.m_trackedPlayerVehicles);
        ArrayClear(this.m_pendingRestoreAttaches);
        this.m_ecuTargetVehicle = null;
        this.m_lastAttachedVehicle = null;
        this.m_appSwapVehicle = null;
        this.m_appSwapGuardUntilSim = 0.0;
        this.m_driverBridgeAppliedCam = false;
        this.ResetStanceDriverBridgeForTest();
        this.StopSpinnerTickLoop();
    }

    public func GetGarageGameInstance() -> GameInstance { return this.GetGameInstance(); }

    // Thin delegators to Edgerunners2079GarageTuningSpinnerStreetOps (keeps identical public RTTI/signatures)
    public func GetSpinnerTickCount() -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetSpinnerTickCount(this); }
    public func GetSpinnerAngleRad() -> Float { return Edgerunners2079GarageTuningSpinnerStreetOps.GetSpinnerAngleRad(this); }
    public func GetSpinnerCumulativeRad() -> Float { return Edgerunners2079GarageTuningSpinnerStreetOps.GetSpinnerCumulativeRad(this); }
    public func GetSpinnerOmega() -> Float { return Edgerunners2079GarageTuningSpinnerStreetOps.GetSpinnerOmega(this); }
    public func GetRearSpinnerAngleRad() -> Float { return Edgerunners2079GarageTuningSpinnerStreetOps.GetRearSpinnerAngleRad(this); }
    public func GetRearSpinnerCumulativeRad() -> Float { return Edgerunners2079GarageTuningSpinnerStreetOps.GetRearSpinnerCumulativeRad(this); }
    public func GetRearSpinnerOmega() -> Float { return Edgerunners2079GarageTuningSpinnerStreetOps.GetRearSpinnerOmega(this); }
    public func IsSpinnerLoopRunning() -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.IsSpinnerLoopRunning(this); }
    public func GetSpinnerMinIdleOmega() -> Float { return Edgerunners2079GarageTuningSpinnerStreetOps.GetSpinnerMinIdleOmega(this); }
    public func GetBoundSpinnerCount() -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetBoundSpinnerCount(this); }
    public func GetSpinnerPlayerDist() -> Float { return Edgerunners2079GarageTuningSpinnerStreetOps.GetSpinnerPlayerDist(this); }
    public func IsSpinnerWithinPlayerRange() -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.IsSpinnerWithinPlayerRange(this); }
    public func TryWakeSpinnerIfWithinRange(player: ref<PlayerPuppet>) -> Void { Edgerunners2079GarageTuningSpinnerStreetOps.TryWakeSpinnerIfWithinRange(this, player); }
    public func PauseSpinnerTickLoop() -> Void { Edgerunners2079GarageTuningSpinnerStreetOps.PauseSpinnerTickLoop(this); }
    public func InvalidateSpinnerComponentCache() -> Void { Edgerunners2079GarageTuningSpinnerStreetOps.InvalidateSpinnerComponentCache(this); }
    public func StopSpinnerTickLoop() -> Void { Edgerunners2079GarageTuningSpinnerStreetOps.StopSpinnerTickLoop(this); }
    public func EnsureSpinnerTickLoopStarted() -> Void { Edgerunners2079GarageTuningSpinnerStreetOps.EnsureSpinnerTickLoopStarted(this); }
    public func ScheduleNextSpinnerTick(gen: Int32) -> Void { Edgerunners2079GarageTuningSpinnerStreetOps.ScheduleNextSpinnerTick(this, gen); }
    public func EnsureSpinnerLoopForVehicle(veh: ref<VehicleObject>) -> Void { Edgerunners2079GarageTuningSpinnerStreetOps.EnsureSpinnerLoopForVehicle(this, veh); }
    public func TriggerSpinnerCoastForTest(veh: ref<VehicleObject>, initOmega: Float) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.TriggerSpinnerCoastForTest(this, veh, initOmega); }
    public func SpinnerStyleToCompId(style: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.SpinnerStyleToCompId(this, style); }
    public func BindSpinnerComponents(veh: ref<VehicleObject>) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.BindSpinnerComponents(this, veh); }
    public func SyncSpinnerWheelOffset(veh: ref<VehicleObject>, offsetStep: Int32) -> Void { Edgerunners2079GarageTuningSpinnerStreetOps.SyncSpinnerWheelOffset(this, veh, offsetStep); }
    public func ApplyCachedSpinnerAngle(angleRad: Float) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.ApplyCachedSpinnerAngle(this, angleRad); }
    public func ApplyCachedSpinnerAngles(frontAngleRad: Float, rearAngleRad: Float) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.ApplyCachedSpinnerAngles(this, frontAngleRad, rearAngleRad); }
    public func StepSpinnerPhysics(dt: Float, signedFwdSpeed: Float, within20m: Bool, speedMult: Float) -> Float { return Edgerunners2079GarageTuningSpinnerStreetOps.StepSpinnerPhysics(this, dt, signedFwdSpeed, within20m, speedMult); }
    public func OnSpinnerTick(gen: Int32) -> Void { Edgerunners2079GarageTuningSpinnerStreetOps.OnSpinnerTick(this, gen); }
    public func GetStreetTuneRev() -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetStreetTuneRev(this); }
    public func GetStreetTuneCount() -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetStreetTuneCount(this); }
    public func FindStreetTune(veh: ref<VehicleObject>) -> ref<Cb2079StreetTuneEntry> { return Edgerunners2079GarageTuningSpinnerStreetOps.FindStreetTune(this, veh); }
    public func GetOrCreateStreetTune(veh: ref<VehicleObject>) -> ref<Cb2079StreetTuneEntry> { return Edgerunners2079GarageTuningSpinnerStreetOps.GetOrCreateStreetTune(this, veh); }
    public func GetFrontSplitterDisplayName(idx: Int32) -> String { return Edgerunners2079GarageTuningSpinnerStreetOps.GetFrontSplitterDisplayName(this, idx); }
    public func GetRearSpoilerDisplayName(idx: Int32) -> String { return Edgerunners2079GarageTuningSpinnerStreetOps.GetRearSpoilerDisplayName(this, idx); }
    public func GetDoubleWingDisplayName(idx: Int32) -> String { return Edgerunners2079GarageTuningSpinnerStreetOps.GetDoubleWingDisplayName(this, idx); }
    public func GetTuneAxlesUnlinked(veh: ref<VehicleObject>, slot: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneAxlesUnlinked(this, veh, slot); }
    public func SetTuneAxlesUnlinked(veh: ref<VehicleObject>, slot: Int32, unlinked: Bool) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneAxlesUnlinked(this, veh, slot, unlinked); }
    public func GetTuneFrontCamber(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneFrontCamber(this, veh, slot); }
    public func GetTuneRearCamber(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneRearCamber(this, veh, slot); }
    public func SetTuneCamber(veh: ref<VehicleObject>, slot: Int32, axle: Int32, deg: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneCamber(this, veh, slot, axle, deg); }
    public func GetTuneFrontOffset(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneFrontOffset(this, veh, slot); }
    public func GetTuneRearOffset(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneRearOffset(this, veh, slot); }
    public func SetTuneOffset(veh: ref<VehicleObject>, slot: Int32, axle: Int32, step: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneOffset(this, veh, slot, axle, step); }
    public func GetTuneFrontRideHeight(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneFrontRideHeight(this, veh, slot); }
    public func GetTuneRearRideHeight(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneRearRideHeight(this, veh, slot); }
    public func SetTuneRideHeight(veh: ref<VehicleObject>, slot: Int32, axle: Int32, step: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneRideHeight(this, veh, slot, axle, step); }
    public func ApplyDualStanceForVehicle(veh: ref<VehicleObject>, slot: Int32) -> Void { Edgerunners2079GarageTuningSpinnerStreetOps.ApplyDualStanceForVehicle(this, veh, slot); }
    public func GetTuneFrontSplitter(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneFrontSplitter(this, veh, slot); }
    public func GetTuneRearSpoiler(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneRearSpoiler(this, veh, slot); }
    public func GetTuneFrontSplitterWelded(veh: ref<VehicleObject>, slot: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneFrontSplitterWelded(this, veh, slot); }
    public func GetTuneFrontSplitterXmas(veh: ref<VehicleObject>, slot: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneFrontSplitterXmas(this, veh, slot); }
    public func GetTuneRearSpoilerWelded(veh: ref<VehicleObject>, slot: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneRearSpoilerWelded(this, veh, slot); }
    public func GetTuneRearSpoilerXmas(veh: ref<VehicleObject>, slot: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneRearSpoilerXmas(this, veh, slot); }
    public func GetTuneDoubleWingStyle(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneDoubleWingStyle(this, veh, slot); }
    public func GetTuneDoubleWingHeightCm(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneDoubleWingHeightCm(this, veh, slot); }
    public func GetTuneEvenMoreFestive(veh: ref<VehicleObject>, slot: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneEvenMoreFestive(this, veh, slot); }
    public func SetTuneEvenMoreFestive(veh: ref<VehicleObject>, slot: Int32, enabled: Bool) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneEvenMoreFestive(this, veh, slot, enabled); }
    public func ApplyAeroForVehicle(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.ApplyAeroForVehicle(this, veh, slot); }
    public func SetTuneFrontSplitterWelded(veh: ref<VehicleObject>, slot: Int32, enabled: Bool) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneFrontSplitterWelded(this, veh, slot, enabled); }
    public func SetTuneFrontSplitterXmas(veh: ref<VehicleObject>, slot: Int32, enabled: Bool) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneFrontSplitterXmas(this, veh, slot, enabled); }
    public func SetTuneRearSpoilerWelded(veh: ref<VehicleObject>, slot: Int32, enabled: Bool) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneRearSpoilerWelded(this, veh, slot, enabled); }
    public func SetTuneRearSpoilerXmas(veh: ref<VehicleObject>, slot: Int32, enabled: Bool) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneRearSpoilerXmas(this, veh, slot, enabled); }
    public func SetTuneDoubleWingStyle(veh: ref<VehicleObject>, slot: Int32, style: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneDoubleWingStyle(this, veh, slot, style); }
    public func SetTuneDoubleWingHeightCm(veh: ref<VehicleObject>, slot: Int32, heightCm: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneDoubleWingHeightCm(this, veh, slot, heightCm); }
    public func SetTuneFrontSplitter(veh: ref<VehicleObject>, slot: Int32, idx: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneFrontSplitter(this, veh, slot, idx); }
    public func SetTuneRearSpoiler(veh: ref<VehicleObject>, slot: Int32, idx: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneRearSpoiler(this, veh, slot, idx); }
    public func GetTuneRimStyle(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneRimStyle(this, veh, slot); }
    public func GetTuneFrontRimStyle(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneRimStyle(this, veh, slot); }
    public func GetTuneRearRimStyle(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneRearRimStyle(this, veh, slot); }
    public func GetTuneWheelSize(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneWheelSize(this, veh, slot); }
    public func GetTuneFrontWheelSize(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneWheelSize(this, veh, slot); }
    public func GetTuneRearWheelSize(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneRearWheelSize(this, veh, slot); }
    public func SetTuneWheelSize(veh: ref<VehicleObject>, slot: Int32, wheelSize: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneWheelSize(this, veh, slot, wheelSize); }
    public func SetTuneAxleWheelSize(veh: ref<VehicleObject>, slot: Int32, axle: Int32, wheelSize: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneAxleWheelSize(this, veh, slot, axle, wheelSize); }
    public func SetTuneRimStyle(veh: ref<VehicleObject>, slot: Int32, rimStyle: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneRimStyle(this, veh, slot, rimStyle); }
    public func SetTuneAxleRimStyle(veh: ref<VehicleObject>, slot: Int32, axle: Int32, rimStyle: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneAxleRimStyle(this, veh, slot, axle, rimStyle); }
    public func GetTuneTireSidewall(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneTireSidewall(this, veh, slot); }
    public func GetTuneFrontTireSidewall(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneTireSidewall(this, veh, slot); }
    public func GetTuneRearTireSidewall(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneRearTireSidewall(this, veh, slot); }
    public func SetTuneTireSidewall(veh: ref<VehicleObject>, slot: Int32, sidewall: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneTireSidewall(this, veh, slot, sidewall); }
    public func SetTuneAxleTireSidewall(veh: ref<VehicleObject>, slot: Int32, axle: Int32, sidewall: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneAxleTireSidewall(this, veh, slot, axle, sidewall); }
    public func GetTuneSpinnerStyle(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneSpinnerStyle(this, veh, slot); }
    public func GetTuneFrontSpinnerStyle(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneSpinnerStyle(this, veh, slot); }
    public func GetTuneRearSpinnerStyle(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneRearSpinnerStyle(this, veh, slot); }
    public func SetTuneSpinnerStyle(veh: ref<VehicleObject>, slot: Int32, style: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneSpinnerStyle(this, veh, slot, style); }
    public func SetTuneAxleSpinnerStyle(veh: ref<VehicleObject>, slot: Int32, axle: Int32, style: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneAxleSpinnerStyle(this, veh, slot, axle, style); }
    public func GetTuneSpinnerSpeedPct(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneSpinnerSpeedPct(this, veh, slot); }
    public func GetTuneFrontSpinnerSpeedPct(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneSpinnerSpeedPct(this, veh, slot); }
    public func GetTuneRearSpinnerSpeedPct(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneRearSpinnerSpeedPct(this, veh, slot); }
    public func SetTuneSpinnerSpeedPct(veh: ref<VehicleObject>, slot: Int32, pct: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneSpinnerSpeedPct(this, veh, slot, pct); }
    public func SetTuneAxleSpinnerSpeedPct(veh: ref<VehicleObject>, slot: Int32, axle: Int32, pct: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneAxleSpinnerSpeedPct(this, veh, slot, axle, pct); }
    public func SetSlotAxleStancePreset(veh: ref<VehicleObject>, slot: Int32, axle: Int32, stance: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotAxleStancePreset(this, veh, slot, axle, stance); }
    public func SetSlotAxleWheelSizePreset(slot: Int32, axle: Int32, wheelSize: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotAxleWheelSizePreset(this, slot, axle, wheelSize); }
    public func SetSlotAxleTireSidewallPreset(slot: Int32, axle: Int32, sidewall: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotAxleTireSidewallPreset(this, slot, axle, sidewall); }
    public func SetSlotAxleRimStyle(slot: Int32, axle: Int32, rimStyle: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotAxleRimStyle(this, slot, axle, rimStyle); }
    public func SetSlotAxleSpinnerStyle(slot: Int32, axle: Int32, style: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotAxleSpinnerStyle(this, slot, axle, style); }
    public func SetSlotAxleSpinnerSpeedPct(slot: Int32, axle: Int32, pct: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotAxleSpinnerSpeedPct(this, slot, axle, pct); }
    public func GetTuneModularPart(veh: ref<VehicleObject>, slot: Int32, catId: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneModularPart(this, veh, slot, catId); }
    public func SetTuneModularPart(veh: ref<VehicleObject>, slot: Int32, catId: Int32, level: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneModularPart(this, veh, slot, catId, level); }
    public func MaxAllPartsForVehicle(veh: ref<VehicleObject>, slot: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.MaxAllPartsForVehicle(this, veh, slot); }
    public func GetTuneHandlingSlider(veh: ref<VehicleObject>, slot: Int32, sliderId: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneHandlingSlider(this, veh, slot, sliderId); }
    public func SetTuneHandlingSlider(veh: ref<VehicleObject>, slot: Int32, sliderId: Int32, val: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneHandlingSlider(this, veh, slot, sliderId, val); }
    public func GetTuneLightChannel(veh: ref<VehicleObject>, slot: Int32, chId: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneLightChannel(this, veh, slot, chId); }
    public func SetTuneLightChannel(veh: ref<VehicleObject>, slot: Int32, chId: Int32, preset: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneLightChannel(this, veh, slot, chId, preset); }
    public func GetTunePaint(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTunePaint(this, veh, slot); }
    public func SetTunePaint(veh: ref<VehicleObject>, slot: Int32, preset: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTunePaint(this, veh, slot, preset); }
    public func GetTuneStockDecalsEnabled(veh: ref<VehicleObject>, slot: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneStockDecalsEnabled(this, veh, slot); }
    public func SetTuneStockDecalsEnabled(veh: ref<VehicleObject>, slot: Int32, enabled: Bool) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneStockDecalsEnabled(this, veh, slot, enabled); }
    public func GetTuneHornRaw(veh: ref<VehicleObject>, slot: Int32) -> Int32 { return Edgerunners2079GarageTuningSpinnerStreetOps.GetTuneHornRaw(this, veh, slot); }
    public func SetTuneHorn(veh: ref<VehicleObject>, slot: Int32, horn: Int32) -> Bool { return Edgerunners2079GarageTuningSpinnerStreetOps.SetTuneHorn(this, veh, slot, horn); }

    // Thin delegators to Edgerunners2079GarageTuningStanceOps (keeps identical public RTTI/signatures)
    public func CycleCamberPreset() -> Int32 { return Edgerunners2079GarageTuningStanceOps.CycleCamberPreset(this); }
    public func ApplyCamberToVehicle(veh: ref<VehicleObject>, camberDeg: Int32) -> Void { Edgerunners2079GarageTuningStanceOps.ApplyCamberToVehicle(this, veh, camberDeg); }
    public func ApplyWheelStanceToVehicle(veh: ref<VehicleObject>, camberDeg: Int32, wheelOffsetStep: Int32) -> Void { Edgerunners2079GarageTuningStanceOps.ApplyWheelStanceToVehicle(this, veh, camberDeg, wheelOffsetStep); }
    public func ApplyWheelStanceToVehicleEx(veh: ref<VehicleObject>, camberDeg: Int32, wheelOffsetStep: Int32, rideHeightStep10mm: Int32) -> Void { Edgerunners2079GarageTuningStanceOps.ApplyWheelStanceToVehicleEx(this, veh, camberDeg, wheelOffsetStep, rideHeightStep10mm); }
    public func ApplyWheelStanceToVehicleDual(veh: ref<VehicleObject>, fCamDeg: Int32, rCamDeg: Int32, fOffStep: Int32, rOffStep: Int32, fRideStep10mm: Int32, rRideStep10mm: Int32) -> Void { Edgerunners2079GarageTuningStanceOps.ApplyWheelStanceToVehicleDual(this, veh, fCamDeg, rCamDeg, fOffStep, rOffStep, fRideStep10mm, rRideStep10mm); }
    public func ApplyDualStanceForVehicleWithWheelieDelta(veh: ref<VehicleObject>, slot: Int32, wheelieFrontZ: Float, wheelieRearZ: Float) -> Void { Edgerunners2079GarageTuningStanceOps.ApplyDualStanceForVehicleWithWheelieDelta(this, veh, slot, wheelieFrontZ, wheelieRearZ); }
    public func ApplyDualStanceForVehicleWithWheeliePitch(veh: ref<VehicleObject>, slot: Int32, wheeliePitchDeg: Float, rearAxleY: Float, rearAxleZ: Float, frontDroopZ: Float, frontLiftGain: Float, rearPlantGain: Float, bumperClearM: Float) -> Void { Edgerunners2079GarageTuningStanceOps.ApplyDualStanceForVehicleWithWheeliePitch(this, veh, slot, wheeliePitchDeg, rearAxleY, rearAxleZ, frontDroopZ, frontLiftGain, rearPlantGain, bumperClearM); }
    public func ApplyWheelStanceToVehicleDualWithWheelieDelta(veh: ref<VehicleObject>, fCamDeg: Int32, rCamDeg: Int32, fOffStep: Int32, rOffStep: Int32, fRideStep10mm: Int32, rRideStep10mm: Int32, wheelieFrontZ: Float, wheelieRearZ: Float) -> Void { Edgerunners2079GarageTuningStanceOps.ApplyWheelStanceToVehicleDualWithWheelieDelta(this, veh, fCamDeg, rCamDeg, fOffStep, rOffStep, fRideStep10mm, rRideStep10mm, wheelieFrontZ, wheelieRearZ); }
    public func ApplyWheelStanceToVehicleDualWithWheeliePitch(veh: ref<VehicleObject>, fCamDeg: Int32, rCamDeg: Int32, fOffStep: Int32, rOffStep: Int32, fRideStep10mm: Int32, rRideStep10mm: Int32, wheeliePitchDeg: Float, rearAxleY: Float, rearAxleZ: Float, frontDroopZ: Float, frontLiftGain: Float, rearPlantGain: Float, bumperClearM: Float) -> Void { Edgerunners2079GarageTuningStanceOps.ApplyWheelStanceToVehicleDualWithWheeliePitch(this, veh, fCamDeg, rCamDeg, fOffStep, rOffStep, fRideStep10mm, rRideStep10mm, wheeliePitchDeg, rearAxleY, rearAxleZ, frontDroopZ, frontLiftGain, rearPlantGain, bumperClearM); }
    public func SetSlotRideHeightMm5(slot: Int32, step10mm: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotRideHeightMm5(this, slot, step10mm); }
    public func AdjustSlotRideHeightMm5(slot: Int32, delta: Int32) -> Int32 { return Edgerunners2079GarageTuningStanceOps.AdjustSlotRideHeightMm5(this, slot, delta); }
    public func SetSlotSpinnerStyle(slot: Int32, style: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotSpinnerStyle(this, slot, style); }
    public func SetSlotSpinnerSpeedPct(slot: Int32, pct: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotSpinnerSpeedPct(this, slot, pct); }
    public func AdjustSlotSpinnerSpeedPct(slot: Int32, deltaPct: Int32) -> Int32 { return Edgerunners2079GarageTuningStanceOps.AdjustSlotSpinnerSpeedPct(this, slot, deltaPct); }
    public func GetWheelOffsetDisplayName(offsetStep: Int32) -> String { return Edgerunners2079GarageTuningStanceOps.GetWheelOffsetDisplayName(this, offsetStep); }
    public func SetSlotWheelOffset(slot: Int32, offsetStep: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotWheelOffset(this, slot, offsetStep); }
    public func AdjustSlotWheelOffset(slot: Int32, delta: Int32) -> Int32 { return Edgerunners2079GarageTuningStanceOps.AdjustSlotWheelOffset(this, slot, delta); }
    public func GetBodykitMaxIndex(slot: Int32) -> Int32 { return Edgerunners2079GarageTuningStanceOps.GetBodykitMaxIndex(this, slot); }
    public func GetBodykitDisplayName(slot: Int32, kitIdx: Int32) -> String { return Edgerunners2079GarageTuningStanceOps.GetBodykitDisplayName(this, slot, kitIdx); }
    public func CycleBodykitAppearance() -> Int32 { return Edgerunners2079GarageTuningStanceOps.CycleBodykitAppearance(this); }
    public func ApplyBodykitToVehicle(veh: ref<VehicleObject>, slot: Int32, kitIdx: Int32) -> Void { Edgerunners2079GarageTuningStanceOps.ApplyBodykitToVehicle(this, veh, slot, kitIdx); }
    public func GetStanceDisplayName(stance: Int32) -> String { return Edgerunners2079GarageTuningStanceOps.GetStanceDisplayName(this, stance); }
    public func SwapSlotVehicleRecord(slot: Int32, nextRec: String, bannerOnUnmounted: String) -> Void { Edgerunners2079GarageTuningStanceOps.SwapSlotVehicleRecord(this, slot, nextRec, bannerOnUnmounted); }
    public func SetSlotStancePreset(slot: Int32, stance: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotStancePreset(this, slot, stance); }
    public func GetWheelSizeDisplayName(ws: Int32) -> String { return Edgerunners2079GarageTuningStanceOps.GetWheelSizeDisplayName(this, ws); }
    public func GetWheelSizeShortLabel(ws: Int32) -> String { return Edgerunners2079GarageTuningStanceOps.GetWheelSizeShortLabel(ws); }
    public func SetStanceDriverBridgeForTest(pivotY: Float, pivotZ: Float, pitchCapRad: Float, camLiftGainZ: Float, camPitchGainY: Float, camPitchGainZ: Float, camPitchAngleGain: Float) -> Void { Edgerunners2079GarageTuningStanceOps.SetStanceDriverBridgeForTest(this, pivotY, pivotZ, pitchCapRad, camLiftGainZ, camPitchGainY, camPitchGainZ, camPitchAngleGain); }
    public func ResetStanceDriverBridgeForTest() -> Void { Edgerunners2079GarageTuningStanceOps.ResetStanceDriverBridgeForTest(this); }
    public func GetLastAppliedStanceAvgLiftM() -> Float { return this.m_lastAppliedAvgLiftM; }
    public func GetLastAppliedStancePitchRad() -> Float { return this.m_lastAppliedPitchRad; }
    public func GetLastAppliedStanceRigY() -> Float { return this.m_lastAppliedRigPosY; }
    public func GetLastAppliedStanceRigZ() -> Float { return this.m_lastAppliedRigPosZ; }
    public func ApplyMountedDriverStanceBridge(veh: ref<VehicleObject>) -> Void { Edgerunners2079GarageTuningStanceOps.ApplyMountedDriverStanceBridge(this, veh); }
    public func ClearMountedDriverStanceBridge() -> Void { Edgerunners2079GarageTuningStanceOps.ClearMountedDriverStanceBridge(this); }
    public func GetStanceDriverSeatTelemetryJson(veh: ref<VehicleObject>) -> String { return Edgerunners2079GarageTuningStanceOps.GetStanceDriverSeatTelemetryJson(this, veh); }
    public func GetTireSidewallDisplayName(sw: Int32) -> String { return Edgerunners2079GarageTuningStanceOps.GetTireSidewallDisplayName(this, sw); }
    public func GetRimStyleDisplayName(rs: Int32) -> String { return Edgerunners2079GarageTuningStanceOps.GetRimStyleDisplayName(this, rs); }
    public func GetDecalStyleName(style: Int32) -> String { return Edgerunners2079GarageTuningStanceOps.GetDecalStyleName(this, style); }
    public func GetDecalSizeName(sizeIdx: Int32) -> String { return Edgerunners2079GarageTuningStanceOps.GetDecalSizeName(this, sizeIdx); }
    public func GetDecalZoneName(zone: Int32) -> String { return Edgerunners2079GarageTuningStanceOps.GetDecalZoneName(this, zone); }
    public func ApplyDecalsForSlotToVehicle(veh: ref<VehicleObject>, slot: Int32) -> Void { Edgerunners2079GarageTuningStanceOps.ApplyDecalsForSlotToVehicle(this, veh, slot); }
    public func ApplyWheelSizeForSlotToVehicle(veh: ref<VehicleObject>, slot: Int32) -> Void { Edgerunners2079GarageTuningStanceOps.ApplyWheelSizeForSlotToVehicle(this, veh, slot); }
    public func ReapplyStreetTuneToVehicle(veh: ref<VehicleObject>) -> Void { Edgerunners2079GarageTuningSpinnerStreetOps.ReapplyStreetTuneToVehicle(this, veh); }
    public func GetEffectiveAxleWheelSize(veh: ref<VehicleObject>, slot: Int32, axle: Int32) -> Int32 { return Edgerunners2079GarageTuningStanceOps.GetEffectiveAxleWheelSize(this, veh, slot, axle); }
    public func GetEffectiveAxleRimStyle(veh: ref<VehicleObject>, slot: Int32, axle: Int32) -> Int32 { return Edgerunners2079GarageTuningStanceOps.GetEffectiveAxleRimStyle(this, veh, slot, axle); }
    public func GetEffectiveAxleTireSidewall(veh: ref<VehicleObject>, slot: Int32, axle: Int32) -> Int32 { return Edgerunners2079GarageTuningStanceOps.GetEffectiveAxleTireSidewall(this, veh, slot, axle); }
    public func SetSlotStockDecalsEnabled(slot: Int32, enabled: Bool) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotStockDecalsEnabled(this, slot, enabled); }
    public func SetSlotDecalStyle(slot: Int32, style: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotDecalStyle(this, slot, style); }
    public func SetSlotDecalSize(slot: Int32, sizeIdx: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotDecalSize(this, slot, sizeIdx); }
    public func SetSlotDecalZone(slot: Int32, zone: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotDecalZone(this, slot, zone); }
    public func SetSlotDecalAxis(slot: Int32, axis: Int32, targetVal: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotDecalAxis(this, slot, axis, targetVal); }
    public func NudgeSlotDecal(slot: Int32, axis: Int32, delta: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.NudgeSlotDecal(this, slot, axis, delta); }
    public func ResetSlotDecalPosition(slot: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.ResetSlotDecalPosition(this, slot); }
    public func SetSlotWheelSizePreset(slot: Int32, wheelSize: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotWheelSizePreset(this, slot, wheelSize); }
    public func SetSlotTireSidewallPreset(slot: Int32, sidewall: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotTireSidewallPreset(this, slot, sidewall); }
    public func SetSlotRimStyle(slot: Int32, rimStyle: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotRimStyle(this, slot, rimStyle); }
    public func ResummonSlotVehicleWithPhysics(slot: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.ResummonSlotVehicleWithPhysics(this, slot); }
    public func ExecuteResprayHeatDrop() -> Bool { return Edgerunners2079GarageTuningStanceOps.ExecuteResprayHeatDrop(this); }
    public func ApplyPaintPresetToVehicle(veh: ref<VehicleObject>, paintIdx: Int32) -> Void { Edgerunners2079GarageTuningStanceOps.ApplyPaintPresetToVehicle(this, veh, paintIdx); }
    public func ApplyPursuitArmorToVehicle(veh: ref<VehicleObject>, armorLvl: Int32) -> Void { Edgerunners2079GarageTuningStanceOps.ApplyPursuitArmorToVehicle(this, veh, armorLvl); }
    public func GetModularUpgradeCost(catId: Int32, currentLevel: Int32) -> Int32 { return Edgerunners2079GarageTuningStanceOps.GetModularUpgradeCost(this, catId, currentLevel); }
    public func UpgradeSlotModularPart(slot: Int32, catId: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.UpgradeSlotModularPart(this, slot, catId); }
    public func GetUpgradeAllSlotModularCost(slot: Int32) -> Int32 { return Edgerunners2079GarageTuningStanceOps.GetUpgradeAllSlotModularCost(this, slot); }
    public func UpgradeAllSlotModularParts(slot: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.UpgradeAllSlotModularParts(this, slot); }
    public func SetSlotPaintPreset(slot: Int32, paintIdx: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotPaintPreset(this, slot, paintIdx); }
    public func SetSlotLightChannelPreset(slot: Int32, channelId: Int32, preset: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotLightChannelPreset(this, slot, channelId, preset); }
    public func SetSlotCamberLevel(slot: Int32, deg: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotCamberLevel(this, slot, deg); }
    public func AdjustSlotCamberDeg(slot: Int32, delta: Int32) -> Int32 { return Edgerunners2079GarageTuningStanceOps.AdjustSlotCamberDeg(this, slot, delta); }
    public func SetSlotBodykitPreset(slot: Int32, kitIdx: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.SetSlotBodykitPreset(this, slot, kitIdx); }
    public func RepairSlotBodywork(slot: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.RepairSlotBodywork(this, slot); }
    public func RepairVehicleDirect(veh: ref<VehicleObject>) -> Bool { return Edgerunners2079GarageTuningStanceOps.RepairVehicleDirect(this, veh); }
    public func ExecuteResprayHeatDropDirect(veh: ref<VehicleObject>, nextPaint: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.ExecuteResprayHeatDropDirect(this, veh, nextPaint); }
    public func ExecuteResprayHeatDropForSlot(slot: Int32) -> Bool { return Edgerunners2079GarageTuningStanceOps.ExecuteResprayHeatDropForSlot(this, slot); }
    public func ApplyPersistedSlotCustomizations(veh: ref<VehicleObject>) -> Void { Edgerunners2079GarageTuningStanceOps.ApplyPersistedSlotCustomizations(this, veh); }

    public func ZeroShowcaseVehicleVelocity(veh: ref<VehicleObject>) -> Void {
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
        if IsDefined(veh) && veh.IsAttached() && IsDefined(veh as CarObject) && !Cb2079QuestExemptions.IsNonModdableSpecialVehicleObject(veh) {
            this.m_lastMountedVehicle = veh;
        }
    }

    public func ResolveLiveVehicleForSlot(slot: Int32) -> ref<VehicleObject> {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > Cb2079Facts.MaxSlot() {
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

    public func IsPlayerVehicleTracked(veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(veh) {
            return false;
        }
        let i: Int32 = ArraySize(this.m_trackedPlayerVehicles) - 1;
        while i >= 0 {
            let cur: ref<VehicleObject> = this.m_trackedPlayerVehicles[i];
            if IsDefined(cur) && cur.IsAttached() && Equals(cur, veh) {
                return true;
            }
            i -= 1;
        }
        return false;
    }

    public func TrackPlayerVehicle(veh: ref<VehicleObject>) -> Void {
        if !IsDefined(veh) || !veh.IsAttached() || !IsDefined(veh as CarObject) {
            return;
        }
        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        let isPlayerCar: Bool = veh.IsPlayerVehicle() || (IsDefined(ps) && ps.GetIsPlayerVehicle());
        if !isPlayerCar || Cb2079QuestExemptions.IsNonModdableSpecialVehicleObject(veh) {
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
        if Cb2079QuestExemptions.IsNonModdableSpecialVehicleObject(veh) {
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

    private func ProcessVehicleAttach(veh: ref<VehicleObject>, applyCustomizations: Bool) -> Void {
        if !IsDefined(veh) || !veh.IsAttached() {
            return;
        }
        this.m_lastAttachedVehicle = veh;
        this.TrackPlayerVehicle(veh);
        let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(this.GetGameInstance());
        if IsDefined(lossSys) {
            lossSys.ApplyVehicleHpClamp(veh);
        }
        if applyCustomizations {
            this.ApplyPersistedSlotCustomizations(veh);
        }
    }

    private func QueuePendingRestoreAttach(veh: ref<VehicleObject>) -> Void {
        if !IsDefined(veh) || !veh.IsAttached() {
            return;
        }
        this.m_lastAttachedVehicle = veh;
        let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(this.GetGameInstance());
        if IsDefined(lossSys) {
            lossSys.ApplyVehicleHpClamp(veh);
        }
        let i: Int32 = ArraySize(this.m_pendingRestoreAttaches) - 1;
        let already: Bool = false;
        while i >= 0 {
            let cur: ref<VehicleObject> = this.m_pendingRestoreAttaches[i];
            if !IsDefined(cur) || !cur.IsAttached() {
                ArrayErase(this.m_pendingRestoreAttaches, i);
            } else if Equals(cur, veh) {
                already = true;
            }
            i -= 1;
        }
        if !already {
            while ArraySize(this.m_pendingRestoreAttaches) >= 16 {
                ArrayErase(this.m_pendingRestoreAttaches, 0);
            }
            ArrayPush(this.m_pendingRestoreAttaches, veh);
        }
    }

    private func FlushPendingRestoreAttaches() -> Void {
        let i: Int32 = 0;
        while i < ArraySize(this.m_pendingRestoreAttaches) {
            let veh: ref<VehicleObject> = this.m_pendingRestoreAttaches[i];
            this.ProcessVehicleAttach(veh, false);
            i += 1;
        }
        ArrayClear(this.m_pendingRestoreAttaches);
    }

    private func OnCb2079VehicleAttachRequest(request: ref<Cb2079VehicleAttachRequest>) -> Void {
        if !IsDefined(request) {
            return;
        }
        let veh: ref<VehicleObject> = request.vehicle;
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || !stateSys.IsStateRestored() {
            this.QueuePendingRestoreAttach(veh);
            return;
        }
        this.ProcessVehicleAttach(veh, true);
    }

    private func OnCb2079ReapplyAttachedVehiclesRequest(request: ref<Cb2079ReapplyAttachedVehiclesRequest>) -> Void {
        if !IsDefined(request) {
            return;
        }
        this.FlushPendingRestoreAttaches();
        let i: Int32 = ArraySize(this.m_trackedPlayerVehicles) - 1;
        while i >= 0 {
            let veh: ref<VehicleObject> = this.m_trackedPlayerVehicles[i];
            if !IsDefined(veh) || !veh.IsAttached() {
                ArrayErase(this.m_trackedPlayerVehicles, i);
            } else {
                let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
                if veh.IsPlayerVehicle() || (IsDefined(ps) && ps.GetIsPlayerVehicle()) {
                    this.ApplyPersistedSlotCustomizations(veh);
                }
            }
            i -= 1;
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
            vcSwap.Cb2079InvalidateScaleBaseCache();
        }
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) {
            return;
        }
        let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
        if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            if stateSys.HasAnySlotWheelCustom(slot) {
                this.ApplyWheelSizeForSlotToVehicle(veh, slot);
            } else {
                this.ApplyDualStanceForVehicle(veh, slot);
            }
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
        // Patch 2.51 guard: ToggleBrokenTire(wIdx, false) unconditionally re-enables vanilla stock tire_01_*_a!
        // Skip entirely when no tire is flat so custom sidewall visibility is never clobbered.
        let firstFlat: Int32 = wheeled.GetFlatTireIndex();
        if firstFlat < 0 || firstFlat > 7 {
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
        let drain: Int32 = 0;
        while drain < 8 {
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
        if IsDefined(stateSys) && slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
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
        if !IsDefined(veh) || slot < 0 || slot > Cb2079Facts.MaxSlot() {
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

    public func PrepareShowcaseLotStage() -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        if !IsDefined(player) {
            return false;
        }
        let ts: ref<TimeSystem> = GameInstance.GetTimeSystem(gi);
        if IsDefined(ts) {
            ts.SetGameTimeByHMS(13, 30, 0);
        }

        // Verified sunlit razor-flat Pacifica GIM open concrete deck (0.006m flatness over 12x12m,
        // 0 traffic lanes/curbs, >=10.4m 360-deg clearance, open sky). Zero road-spline snapping.
        let stagePos: Vector4;
        stagePos.X = -2263.2;
        stagePos.Y = -1962.3;
        stagePos.Z = 27.41;
        stagePos.W = 1.0;
        stagePos = this.GroundShowcasePosTight(gi, stagePos, 0.15);

        let rot: EulerAngles;
        rot.Roll = 0.0;
        rot.Pitch = 0.0;
        rot.Yaw = -90.0;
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

