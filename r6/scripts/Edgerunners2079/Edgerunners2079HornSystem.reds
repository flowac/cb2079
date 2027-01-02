module Edgerunners2079

import Audioware.AudioSettingsExt
import Audioware.DynamicEmitterEvent
import Audioware.LinearTween
import Audioware.Tween

public class Cb2079HornPreviewStopCallback extends DelayCallback {
    public let system: wref<Edgerunners2079HornSystem>;
    public let generation: Int32;

    public func Call() -> Void {
        let sys: ref<Edgerunners2079HornSystem> = this.system;
        if IsDefined(sys) {
            sys.OnPreviewAutoStop(this.generation);
        }
    }
}

public class Edgerunners2079HornSystem extends ScriptableSystem {
    // Active driver horn state
    private let m_activeHornVehicle: wref<VehicleObject>;
    private let m_activeHornEntityId: EntityID;
    private let m_activeHornType: Int32;
    private let m_activeHornHandle: ref<DynamicEmitterEvent>;
    private let m_driverHornHeld: Bool;
    private let m_airHornLoopActive: Bool;

    // Active ECU [TEST HORN] preview state (bounded auto-stop)
    private let m_previewVehicle: wref<VehicleObject>;
    private let m_previewEntityId: EntityID;
    private let m_previewHornType: Int32;
    private let m_previewHandle: ref<DynamicEmitterEvent>;
    private let m_previewNativeActive: Bool;
    private let m_previewStopDelayId: DelayID;
    private let m_previewGen: Int32;

    // Diagnostic telemetry counters for live verification
    private let m_lastPlayedHornType: Int32;
    private let m_lastPlayedEventName: String;
    private let m_customInterceptCount: Int32;
    private let m_nativePassThroughCount: Int32;
    private let m_stimBroadcastCount: Int32;
    private let m_airHornReleaseStopCount: Int32;
    private let m_failsafeStopCount: Int32;
    private let m_previewPlayCount: Int32;
    private let m_gamepadNosYieldCount: Int32;

    public static func Get(gi: GameInstance) -> ref<Edgerunners2079HornSystem> {
        return GameInstance.GetScriptableSystemsContainer(gi).Get(n"Edgerunners2079.Edgerunners2079HornSystem") as Edgerunners2079HornSystem;
    }

    public static func EmitterTag() -> CName {
        return n"Edgerunners2079Horn";
    }

    public func OnRestored(saveVersion: Int32, gameVersion: Int32) -> Void {
        this.ClearLocalStateTeardownSafe();
    }

    public func OnDetach() -> Void {
        this.ClearLocalStateTeardownSafe();
    }

    private func ClearLocalStateTeardownSafe() -> Void {
        this.m_previewGen += 1;
        let ds: ref<DelaySystem> = GameInstance.GetDelaySystem(this.GetGameInstance());
        if IsDefined(ds) {
            ds.CancelDelay(this.m_previewStopDelayId);
        }
        if IsDefined(this.m_activeHornHandle) {
            let twA: ref<Tween> = null;
            this.m_activeHornHandle.Stop(twA);
            this.m_activeHornHandle = null;
        }
        if IsDefined(this.m_previewHandle) {
            let twP: ref<Tween> = null;
            this.m_previewHandle.Stop(twP);
            this.m_previewHandle = null;
        }
        this.m_activeHornVehicle = null;
        this.m_activeHornType = 0;
        this.m_driverHornHeld = false;
        this.m_airHornLoopActive = false;
        this.m_previewVehicle = null;
        this.m_previewHornType = 0;
        this.m_previewNativeActive = false;
    }

    // Per-car built-in horn defaults when cb2079_s<N>_horn (or street horn) is 0 (unset):
    //   Jen Rowley -> 2 (DIXIE)
    //   Ozob's Clown Van & Slot 7 Ozob's Alvarado -> 3 (CLOWN)
    //   All other vehicles -> 1 (STOCK)
    public func GetDefaultHornForRecord(recordID: TweakDBID) -> Int32 {
        if recordID == t"Vehicle.v_sport2_quadra_type66_player"
            || recordID == t"Vehicle.v_sport2_quadra_type66_rowley" {
            return 2;
        }
        if recordID == t"Vehicle.cb2079_ozob_van_player"
            || recordID == t"Vehicle.cb2079_trophy_08_ozob" {
            return 3;
        }
        return 1;
    }

    // CET-safe String overload (avoids Lua->REDscript value-arg marshaling quirks)
    public func GetDefaultHornForRecordString(recordStr: String) -> Int32 {
        if Equals(recordStr, "") {
            return 1;
        }
        return this.GetDefaultHornForRecord(TDBID.Create(recordStr));
    }

    public func GetHornDisplayName(hornId: Int32) -> String {
        switch hornId {
            case 2: return "DIXIE";
            case 3: return "CLOWN";
            case 4: return "AIR HORN";
            default: return "STOCK";
        }
    }

    public func GetHornEventCName(hornId: Int32) -> CName {
        switch hornId {
            case 2: return n"cb2079_horn_dixie";
            case 3: return n"cb2079_horn_clown";
            case 4: return n"cb2079_horn_airhorn";
            default: return n"None";
        }
    }

    public func GetHornEventNameString(hornId: Int32) -> String {
        switch hornId {
            case 2: return "cb2079_horn_dixie";
            case 3: return "cb2079_horn_clown";
            case 4: return "cb2079_horn_airhorn";
            default: return "native_stock";
        }
    }

    public func GetEffectiveHornForVehicleAndSlot(veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        if !IsDefined(veh) {
            return 1;
        }
        let gi: GameInstance = this.GetGameInstance();
        let resolvedSlot: Int32 = slot;
        if resolvedSlot < 0 {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
            if IsDefined(stateSys) {
                resolvedSlot = stateSys.GetSlotForRecord(veh.GetRecordID());
            }
        }
        let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(gi);
        let raw: Int32 = IsDefined(garageSys) ? garageSys.GetTuneHornRaw(veh, resolvedSlot) : 0;
        if raw >= 1 && raw <= 4 {
            return raw;
        }
        return this.GetDefaultHornForRecord(veh.GetRecordID());
    }

    public func GetEffectiveHornForVehicle(veh: ref<VehicleObject>) -> Int32 {
        return this.GetEffectiveHornForVehicleAndSlot(veh, -1);
    }

    public func PrepareVehicleHornEmitter(veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(veh) || !veh.IsAttached() {
            return false;
        }
        let ext: ref<AudioSystemExt> = GameInstance.GetAudioSystemExt(this.GetGameInstance());
        if !IsDefined(ext) {
            return false;
        }
        let eid: EntityID = veh.GetEntityID();
        let tag: CName = Edgerunners2079HornSystem.EmitterTag();
        if !ext.IsRegisteredEmitter(eid, tag) {
            ext.RegisterEmitter(eid, tag);
        }
        return true;
    }

    public func IsVehicleHornEmitterRegistered(veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(veh) || !veh.IsAttached() {
            return false;
        }
        let ext: ref<AudioSystemExt> = GameInstance.GetAudioSystemExt(this.GetGameInstance());
        if !IsDefined(ext) {
            return false;
        }
        return ext.IsRegisteredEmitter(veh.GetEntityID(), Edgerunners2079HornSystem.EmitterTag());
    }

    public func IsDriverHornHeldForVehicle(veh: ref<VehicleObject>) -> Bool {
        if !this.m_driverHornHeld || !IsDefined(veh) {
            return false;
        }
        return this.m_activeHornEntityId == veh.GetEntityID();
    }

    public func RecordNativePassThrough() -> Void {
        this.m_nativePassThroughCount += 1;
        this.m_lastPlayedHornType = 1;
        this.m_lastPlayedEventName = "native_stock";
    }

    public func RecordGamepadNosYield() -> Void {
        this.m_gamepadNosYieldCount += 1;
    }

    public func OnDriverCustomHornPressed(veh: ref<VehicleObject>, hornId: Int32) -> Bool {
        if !IsDefined(veh) || !veh.IsAttached() || hornId < 2 || hornId > 4 {
            return false;
        }
        // Deduplicate VehicleHorn press + VehicleHornHold BUTTON_HOLD_COMPLETE within one physical hold
        if this.m_driverHornHeld && this.m_activeHornEntityId == veh.GetEntityID() {
            return true;
        }
        // Stop any stale AIR HORN loop before starting a fresh press
        if this.m_airHornLoopActive && IsDefined(this.m_activeHornHandle) {
            let twPrev: ref<Tween> = null;
            this.m_activeHornHandle.Stop(twPrev);
            this.m_activeHornHandle = null;
            this.m_airHornLoopActive = false;
        }
        this.PrepareVehicleHornEmitter(veh);
        let sndName: CName = this.GetHornEventCName(hornId);
        let tag: CName = Edgerunners2079HornSystem.EmitterTag();
        let settings: ref<AudioSettingsExt> = new AudioSettingsExt();
        if hornId == 4 {
            settings.loop = true;
            settings.fadeIn = LinearTween.Immediate(0.02);
        } else {
            settings.loop = false;
        }
        let ev: ref<DynamicEmitterEvent> = DynamicEmitterEvent.Create(sndName, tag, settings);
        veh.QueueEvent(ev);

        // Null-guarded instance broadcast so nearby NPCs react identically to vanilla horn (H6)
        let stimComp: ref<StimBroadcasterComponent> = veh.GetStimBroadcasterComponent();
        if IsDefined(stimComp) {
            stimComp.TriggerSingleBroadcast(veh, gamedataStimType.VehicleHorn);
            this.m_stimBroadcastCount += 1;
        }

        this.m_activeHornVehicle = veh;
        this.m_activeHornEntityId = veh.GetEntityID();
        this.m_activeHornType = hornId;
        this.m_activeHornHandle = ev;
        this.m_driverHornHeld = true;
        this.m_airHornLoopActive = (hornId == 4);
        this.m_lastPlayedHornType = hornId;
        this.m_lastPlayedEventName = this.GetHornEventNameString(hornId);
        this.m_customInterceptCount += 1;
        return true;
    }

    public func OnDriverCustomHornReleased(veh: ref<VehicleObject>) -> Void {
        let sameVeh: Bool = !IsDefined(veh) || (this.m_activeHornEntityId == veh.GetEntityID());
        if !sameVeh {
            return;
        }
        this.m_driverHornHeld = false;
        // AIR HORN (4) stops on release; DIXIE (2) and CLOWN (3) finish their phrase naturally
        if this.m_airHornLoopActive {
            if IsDefined(this.m_activeHornHandle) {
                let twRel: ref<Tween> = null;
                this.m_activeHornHandle.Stop(twRel);
                this.m_activeHornHandle = null;
            }
            if IsDefined(veh) && veh.IsAttached() {
                let ext: ref<AudioSystemExt> = GameInstance.GetAudioSystemExt(this.GetGameInstance());
                if IsDefined(ext) && ext.IsRegisteredEmitter(veh.GetEntityID(), Edgerunners2079HornSystem.EmitterTag()) {
                    let twStop: ref<Tween> = null;
                    ext.StopOnEmitter(n"cb2079_horn_airhorn", veh.GetEntityID(), Edgerunners2079HornSystem.EmitterTag(), twStop);
                }
            }
            this.m_airHornLoopActive = false;
            this.m_airHornReleaseStopCount += 1;
        }
    }

    public func StopAllHornsForVehicle(veh: ref<VehicleObject>, countAsFailsafe: Bool) -> Void {
        if !IsDefined(veh) {
            return;
        }
        let eid: EntityID = veh.GetEntityID();
        let stoppedAny: Bool = false;

        if this.m_activeHornEntityId == eid {
            if this.m_driverHornHeld || this.m_airHornLoopActive || IsDefined(this.m_activeHornHandle) {
                stoppedAny = true;
            }
            if IsDefined(this.m_activeHornHandle) {
                let twA: ref<Tween> = null;
                this.m_activeHornHandle.Stop(twA);
                this.m_activeHornHandle = null;
            }
            this.m_activeHornVehicle = null;
            this.m_activeHornType = 0;
            this.m_driverHornHeld = false;
            this.m_airHornLoopActive = false;
        }

        if this.m_previewEntityId == eid && (IsDefined(this.m_previewHandle) || this.m_previewNativeActive) {
            stoppedAny = true;
            this.StopEcuHornPreview();
        }

        // Tag-wide fail-safe stop on emitter for all 3 custom horn IDs
        let ext: ref<AudioSystemExt> = GameInstance.GetAudioSystemExt(this.GetGameInstance());
        let tag: CName = Edgerunners2079HornSystem.EmitterTag();
        if IsDefined(ext) && ext.IsRegisteredEmitter(eid, tag) {
            let twFail: ref<Tween> = null;
            ext.StopOnEmitter(n"cb2079_horn_dixie", eid, tag, twFail);
            ext.StopOnEmitter(n"cb2079_horn_clown", eid, tag, twFail);
            ext.StopOnEmitter(n"cb2079_horn_airhorn", eid, tag, twFail);
        }

        if countAsFailsafe && stoppedAny {
            this.m_failsafeStopCount += 1;
        }
    }

    public func TriggerEcuHornPreview(veh: ref<VehicleObject>, slot: Int32) -> Int32 {
        this.StopEcuHornPreview();
        if !IsDefined(veh) || !veh.IsAttached() {
            return 1;
        }
        let effHorn: Int32 = this.GetEffectiveHornForVehicleAndSlot(veh, slot);
        this.m_previewGen += 1;
        let gen: Int32 = this.m_previewGen;
        this.m_previewVehicle = veh;
        this.m_previewEntityId = veh.GetEntityID();
        this.m_previewHornType = effHorn;
        this.m_previewPlayCount += 1;
        this.m_lastPlayedHornType = effHorn;
        this.m_lastPlayedEventName = this.GetHornEventNameString(effHorn);

        let gi: GameInstance = this.GetGameInstance();
        let ds: ref<DelaySystem> = GameInstance.GetDelaySystem(gi);
        let stopSec: Float = 0.35;

        if effHorn == 1 {
            // Native stock horn pulse for 0.35s
            veh.ToggleHorn(true, false);
            this.m_previewNativeActive = true;
            stopSec = 0.35;
        } else {
            this.PrepareVehicleHornEmitter(veh);
            let sndName: CName = this.GetHornEventCName(effHorn);
            let tag: CName = Edgerunners2079HornSystem.EmitterTag();
            let settings: ref<AudioSettingsExt> = new AudioSettingsExt();
            if effHorn == 4 {
                settings.loop = true;
                settings.fadeIn = LinearTween.Immediate(0.02);
                stopSec = 1.40;
            } else if effHorn == 2 {
                settings.loop = false;
                stopSec = 2.60;
            } else {
                settings.loop = false;
                stopSec = 1.10;
            }
            let ev: ref<DynamicEmitterEvent> = DynamicEmitterEvent.Create(sndName, tag, settings);
            veh.QueueEvent(ev);
            this.m_previewHandle = ev;
            this.m_previewNativeActive = false;
        }

        if IsDefined(ds) {
            let cb: ref<Cb2079HornPreviewStopCallback> = new Cb2079HornPreviewStopCallback();
            cb.system = this;
            cb.generation = gen;
            this.m_previewStopDelayId = ds.DelayCallback(cb, stopSec, false);
        }
        return effHorn;
    }

    public func StopEcuHornPreview() -> Void {
        this.m_previewGen += 1;
        let ds: ref<DelaySystem> = GameInstance.GetDelaySystem(this.GetGameInstance());
        if IsDefined(ds) {
            ds.CancelDelay(this.m_previewStopDelayId);
        }
        if this.m_previewNativeActive {
            let pv: ref<VehicleObject> = this.m_previewVehicle;
            if IsDefined(pv) && pv.IsAttached() {
                pv.ToggleHorn(false, false);
            }
            this.m_previewNativeActive = false;
        }
        if IsDefined(this.m_previewHandle) {
            let twStop: ref<Tween> = null;
            this.m_previewHandle.Stop(twStop);
            this.m_previewHandle = null;
        }
        let pv2: ref<VehicleObject> = this.m_previewVehicle;
        if IsDefined(pv2) && pv2.IsAttached() && this.m_previewHornType >= 2 && this.m_previewHornType <= 4 {
            let ext: ref<AudioSystemExt> = GameInstance.GetAudioSystemExt(this.GetGameInstance());
            let tag: CName = Edgerunners2079HornSystem.EmitterTag();
            if IsDefined(ext) && ext.IsRegisteredEmitter(pv2.GetEntityID(), tag) {
                let twE: ref<Tween> = null;
                ext.StopOnEmitter(this.GetHornEventCName(this.m_previewHornType), pv2.GetEntityID(), tag, twE);
            }
        }
        this.m_previewVehicle = null;
        this.m_previewHornType = 0;
    }

    public func OnPreviewAutoStop(gen: Int32) -> Void {
        if gen != this.m_previewGen {
            return;
        }
        this.StopEcuHornPreview();
    }

    // Telemetry & CET-safe inspection getters
    public func GetActiveHornPosition() -> Float {
        if !IsDefined(this.m_activeHornHandle) {
            return -1.0;
        }
        return this.m_activeHornHandle.Position();
    }

    public func GetPreviewHornPosition() -> Float {
        if !IsDefined(this.m_previewHandle) {
            return -1.0;
        }
        return this.m_previewHandle.Position();
    }

    public func IsDriverHornHeld() -> Bool { return this.m_driverHornHeld; }
    public func IsAirHornLoopActive() -> Bool { return this.m_airHornLoopActive; }
    public func IsPreviewNativeHornActive() -> Bool { return this.m_previewNativeActive; }
    public func GetLastPlayedHornType() -> Int32 { return this.m_lastPlayedHornType; }
    public func GetLastPlayedEventName() -> String { return this.m_lastPlayedEventName; }
    public func GetCustomInterceptCount() -> Int32 { return this.m_customInterceptCount; }
    public func GetNativePassThroughCount() -> Int32 { return this.m_nativePassThroughCount; }
    public func GetStimBroadcastCount() -> Int32 { return this.m_stimBroadcastCount; }
    public func GetAirHornReleaseStopCount() -> Int32 { return this.m_airHornReleaseStopCount; }
    public func GetFailsafeStopCount() -> Int32 { return this.m_failsafeStopCount; }
    public func GetPreviewPlayCount() -> Int32 { return this.m_previewPlayCount; }
    public func GetGamepadNosYieldCount() -> Int32 { return this.m_gamepadNosYieldCount; }

    public func ResetTelemetryForTest() -> Void {
        this.m_lastPlayedHornType = 0;
        this.m_lastPlayedEventName = "";
        this.m_customInterceptCount = 0;
        this.m_nativePassThroughCount = 0;
        this.m_stimBroadcastCount = 0;
        this.m_airHornReleaseStopCount = 0;
        this.m_failsafeStopCount = 0;
        this.m_previewPlayCount = 0;
        this.m_gamepadNosYieldCount = 0;
    }
}

@wrapMethod(VehicleComponent)
protected cb func OnAction(action: ListenerAction, consumer: ListenerActionConsumer) -> Bool {
    let actName: CName = ListenerAction.GetName(action);
    let isHornAct: Bool = Equals(actName, n"VehicleHorn") || Equals(actName, n"VehicleHornHold");
    if !isHornAct {
        // Leave VehicleSiren, VehicleInsideWheel, and all non-horn actions untouched
        return wrappedMethod(action, consumer);
    }

    let veh: ref<VehicleObject> = this.GetVehicle();
    if !IsDefined(veh) || !veh.IsPlayerDriver() {
        return wrappedMethod(action, consumer);
    }
    let gi: GameInstance = veh.GetGame();
    let player: ref<PlayerPuppet> = GetPlayer(gi);
    let hornSys: ref<Edgerunners2079HornSystem> = Edgerunners2079HornSystem.Get(gi);
    let driftSys: ref<Edgerunners2079DriftPhysicsSystem> = Edgerunners2079DriftPhysicsSystem.Get(gi);

    // Coordinate gamepad VehicleHorn with DriftPhysicsSystem NOS:
    // NEVER call ListenerActionConsumer.Consume(consumer) so DriftPhysicsSystem always sees press & release.
    let gamepadNosClaim: Bool = IsDefined(driftSys) && driftSys.ShouldClaimGamepadVehicleHornForNos(player, veh);
    if gamepadNosClaim {
        if ListenerAction.IsButtonJustReleased(action) {
            if IsDefined(hornSys) {
                hornSys.OnDriverCustomHornReleased(veh);
            }
            if this.m_hornOn {
                this.ToggleVehicleHorn(false);
                this.m_hornOn = false;
            }
        } else if ListenerAction.IsButtonJustPressed(action) {
            if IsDefined(hornSys) {
                hornSys.RecordGamepadNosYield();
            }
        }
        return false;
    }

    let effHorn: Int32 = IsDefined(hornSys) ? hornSys.GetEffectiveHornForVehicle(veh) : 1;
    if effHorn <= 1 {
        // STOCK horn: pass straight through to vanilla native horn
        if IsDefined(hornSys) && ListenerAction.IsButtonJustPressed(action) && !this.m_hornOn {
            hornSys.RecordNativePassThrough();
        }
        return wrappedMethod(action, consumer);
    }

    // Custom horn (2=DIXIE, 3=CLOWN, 4=AIR HORN): suppress native horn by skipping wrappedMethod
    // NEVER call ListenerActionConsumer.Consume(consumer).
    let ps: ref<VehicleComponentPS> = this.GetPS();
    if !IsDefined(ps) || ps.GetIsDestroyed() || !ps.IsHornEnabled() {
        if this.m_hornOn {
            this.ToggleVehicleHorn(false);
            this.m_hornOn = false;
        }
        return false;
    }

    let isPress: Bool = (Equals(actName, n"VehicleHornHold") && Equals(ListenerAction.GetType(action), gameinputActionType.BUTTON_HOLD_COMPLETE))
        || (Equals(actName, n"VehicleHorn") && ListenerAction.IsButtonJustPressed(action));
    let isRelease: Bool = ListenerAction.IsButtonJustReleased(action);

    if isPress {
        if this.m_hornOn {
            this.ToggleVehicleHorn(false);
            this.m_hornOn = false;
        }
        if !this.IsScannerChangeTargetTooltipVisible(gi) && IsDefined(hornSys) {
            hornSys.OnDriverCustomHornPressed(veh, effHorn);
        }
    } else if isRelease {
        if IsDefined(hornSys) {
            hornSys.OnDriverCustomHornReleased(veh);
        }
        // H6: clear native m_hornOn if latched from an earlier STOCK press
        if this.m_hornOn {
            this.ToggleVehicleHorn(false);
            this.m_hornOn = false;
        }
    }
    return false;
}

@wrapMethod(VehicleComponent)
protected cb func OnVehicleFinishedMountingEvent(evt: ref<VehicleFinishedMountingEvent>) -> Bool {
    let ret: Bool = wrappedMethod(evt);
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) && veh.IsPlayerDriver() {
        let hornSys: ref<Edgerunners2079HornSystem> = Edgerunners2079HornSystem.Get(veh.GetGame());
        if IsDefined(hornSys) {
            hornSys.PrepareVehicleHornEmitter(veh);
        }
    }
    return ret;
}

@wrapMethod(VehicleComponent)
protected cb func OnVehicleHornOffDelayEvent(evt: ref<VehicleHornOffDelayEvent>) -> Bool {
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) {
        let hornSys: ref<Edgerunners2079HornSystem> = Edgerunners2079HornSystem.Get(veh.GetGame());
        if IsDefined(hornSys) {
            // VehicleHornOffDelayEvent is scheduled by vanilla summon-arrival / NPC / quest honks.
            // Do not cut a live player driver's held horn or one-shot DIXIE/CLOWN phrase; still
            // act as a fail-safe when unoccupied or if an unheld AIR HORN loop is left active.
            let keepPlayerHorn: Bool = veh.IsPlayerDriver()
                && (hornSys.IsDriverHornHeldForVehicle(veh) || !hornSys.IsAirHornLoopActive());
            if !keepPlayerHorn {
                hornSys.StopAllHornsForVehicle(veh, true);
            }
        }
    }
    return wrappedMethod(evt);
}

@wrapMethod(VehicleComponent)
protected cb func OnUnmountingEvent(evt: ref<UnmountingEvent>) -> Bool {
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) && IsDefined(evt) {
        let gi: GameInstance = veh.GetGame();
        let child: ref<GameObject> = GameInstance.FindEntityByID(gi, evt.request.lowLevelMountingInfo.childId) as GameObject;
        if IsDefined(child) && child.IsPlayer() {
            let hornSys: ref<Edgerunners2079HornSystem> = Edgerunners2079HornSystem.Get(gi);
            if IsDefined(hornSys) {
                hornSys.StopAllHornsForVehicle(veh, true);
            }
            if this.m_hornOn {
                this.ToggleVehicleHorn(false);
                this.m_hornOn = false;
            }
        }
    }
    return wrappedMethod(evt);
}

@wrapMethod(VehicleComponent)
private final func OnGameDetach() -> Void {
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) {
        let hornSys: ref<Edgerunners2079HornSystem> = Edgerunners2079HornSystem.Get(veh.GetGame());
        if IsDefined(hornSys) {
            hornSys.StopAllHornsForVehicle(veh, true);
        }
    }
    wrappedMethod();
}

@addMethod(VehicleComponent)
public func Cb2079IsNativeHornOn() -> Bool {
    return this.m_hornOn;
}
