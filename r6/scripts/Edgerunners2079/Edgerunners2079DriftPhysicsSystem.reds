module Edgerunners2079

public class Cb2079DrivingTickCallback extends DelayCallback {
    public let system: wref<Edgerunners2079DriftPhysicsSystem>;
    public let generation: Int32;

    public func Call() -> Void {
        let sys: ref<Edgerunners2079DriftPhysicsSystem> = this.system;
        if IsDefined(sys) {
            sys.OnUnifiedTick(this.generation);
        }
    }
}

public class Edgerunners2079DriftPhysicsSystem extends ScriptableSystem {
    private let m_tickGen: Int32;
    private let m_tickDelayId: DelayID;
    private let m_tickRunning: Bool;
    private let m_tickCount: Int32;
    private let m_lastSimTime: Float;
    private let m_subTickAccum: Float;
    private let m_tickCallback: ref<Cb2079DrivingTickCallback>;

    // Cached sibling system handles & vehicle/slot state snapshot (invalidated on EntityID or StateRevision change)
    private let m_stateSys: wref<Edgerunners2079StateSystem>;
    private let m_lossSys: wref<Edgerunners2079LossAndPursuitSystem>;
    private let m_blSys: wref<Edgerunners2079BlacklistSystem>;
    private let m_hudSys: wref<Edgerunners2079HudSystem>;
    private let m_aiSys: wref<Edgerunners2079AiDriftSystem>;
    private let m_garageSys: wref<Edgerunners2079GarageTuningSystem>;

    private let m_cachedVehId: EntityID;
    private let m_cachedStateRev: Int32;
    private let m_cachedSlot: Int32;
    private let m_cachedMass: Float;
    private let m_cachedEng: Int32;
    private let m_cachedTrn: Int32;
    private let m_cachedNos: Int32;
    private let m_cachedSus: Int32;
    private let m_cachedBrk: Int32;
    private let m_cachedTuneDrift: Int32;
    private let m_cachedTuneAero: Int32;
    private let m_cachedBodykit: Int32;
    private let m_cachedDriftMode: Bool;
    private let m_cachedChaseCamOn: Bool;
    private let m_cachedIsKnobby: Bool;
    private let m_knobbyAsphaltActive: Bool;
    private let m_knobbyAsphaltImpulseCount: Int32;
    private let m_ecuHintAccum: Float;

    // Smooth NFS Chase Follow Driving Camera assist state
    private let m_lastManualCamInputTime: Float;
    private let m_inverseCamHeld: Bool;
    private let m_lastChaseCamSoftResetTime: Float;
    private let m_chaseCamSoftResetCount: Int32;
    private let m_hasPrevVehFwd: Bool;
    private let m_prevVehFwdX: Float;
    private let m_prevVehFwdY: Float;

    // Carbon Drift scoring & Nitrous state
    private let m_activeDriftScore: Float;
    private let m_driftMultiplier: Float;
    private let m_driftAngleDeg: Float;
    private let m_driftSettleTimer: Float;
    private let m_isDrifting: Bool;
    private let m_nitrousCharge: Float;
    private let m_nitrousActiveTimer: Float;
    private let m_raceSessionDriftScore: Float;
    private let m_currentVehicleSpeed: Float;
    private let m_lastImpulseMagnitude: Float;

    // Direct driving NOS input (hold-to-use), exhaust glow & standstill NFS U2 NOS purge state
    private let m_inputListeningPlayer: wref<PlayerPuppet>;
    private let m_nosButtonHeld: Bool;
    private let m_accelHeld: Bool;
    private let m_brakeHeld: Bool;
    private let m_handbrakeHeld: Bool;
    private let m_testBurnoutOverride: Bool;
    private let m_streetSys: wref<Edgerunners2079StreetRaceSystem>;
    private let m_nosExhaustVehicle: wref<VehicleObject>;
    private let m_nosPurgeVehicle: wref<VehicleObject>;
    private let m_nosPurgeTimer: Float;
    private let m_nosPurgeCount: Int32;
    private let m_nosWheelieActive: Bool;
    private let m_nosWheelieVehicle: wref<VehicleObject>;
    private let m_nosWheelieImpulseCount: Int32;

    public static func Get(gi: GameInstance) -> ref<Edgerunners2079DriftPhysicsSystem> {
        return GameInstance.GetScriptableSystemsContainer(gi).Get(n"Edgerunners2079.Edgerunners2079DriftPhysicsSystem") as Edgerunners2079DriftPhysicsSystem;
    }

    public func OnAttach() -> Void {
        this.m_driftMultiplier = 1.0;
        this.m_nitrousCharge = 50.0;
        this.m_cachedStateRev = -1;
        this.m_cachedSlot = -1;
        this.m_cachedMass = 1200.0;
        this.m_cachedChaseCamOn = true;
        this.m_lastManualCamInputTime = -999.0;
        this.m_inverseCamHeld = false;
        this.m_lastChaseCamSoftResetTime = -999.0;
        this.m_chaseCamSoftResetCount = 0;
        this.m_hasPrevVehFwd = false;
        this.CacheSiblingSystems();
    }

    private func CacheSiblingSystems() -> Void {
        let gi: GameInstance = this.GetGameInstance();
        this.m_stateSys = Edgerunners2079StateSystem.Get(gi);
        this.m_lossSys = Edgerunners2079LossAndPursuitSystem.Get(gi);
        this.m_blSys = Edgerunners2079BlacklistSystem.Get(gi);
        this.m_hudSys = Edgerunners2079HudSystem.Get(gi);
        this.m_aiSys = Edgerunners2079AiDriftSystem.Get(gi);
        this.m_garageSys = Edgerunners2079GarageTuningSystem.Get(gi);
    }

    private func InvalidateVehicleCache() -> Void {
        let zeroId: EntityID;
        this.m_cachedVehId = zeroId;
        this.m_cachedIsKnobby = false;
        this.m_knobbyAsphaltActive = false;
        this.m_cachedStateRev = -1;
        this.m_cachedSlot = -1;
    }

    public func OnRestored(saveVersion: Int32, gameVersion: Int32) -> Void {
        this.StopTickLoop();
        this.UnregisterDrivingInput();
        this.StopNosPurge();
        this.SetNosExhaustLightState(null, false);
        this.InvalidateVehicleCache();
        this.CacheSiblingSystems();
        this.m_activeDriftScore = 0.0;
        this.m_driftMultiplier = 1.0;
        this.m_driftAngleDeg = 0.0;
        this.m_isDrifting = false;
        this.m_nitrousActiveTimer = 0.0;
        this.m_nosButtonHeld = false;
        this.m_nosPurgeCount = 0;
        this.m_nosWheelieActive = false;
        this.m_nosWheelieVehicle = null;
        this.m_nosWheelieImpulseCount = 0;
        this.m_lastManualCamInputTime = -999.0;
        this.m_inverseCamHeld = false;
        this.m_lastChaseCamSoftResetTime = -999.0;
        this.m_chaseCamSoftResetCount = 0;
        this.m_hasPrevVehFwd = false;
        this.m_subTickAccum = 0.0;
        this.EnsureTickLoopStarted();
    }

    public func OnDetach() -> Void {
        this.StopTickLoop();
        this.m_tickCallback = null;
        this.m_inputListeningPlayer = null;
        this.m_nosExhaustVehicle = null;
        this.m_nosPurgeVehicle = null;
        this.m_nosPurgeTimer = 0.0;
        this.m_nosButtonHeld = false;
        this.m_nosWheelieActive = false;
        this.m_nosWheelieVehicle = null;
        this.m_inverseCamHeld = false;
        this.m_hasPrevVehFwd = false;
    }

    public func RegisterDrivingInput(player: ref<PlayerPuppet>) -> Void {
        if !IsDefined(player) {
            return;
        }
        if Equals(this.m_inputListeningPlayer, player) {
            return;
        }
        this.UnregisterDrivingInput();
        player.RegisterInputListener(this, n"LeanFB");
        player.RegisterInputListener(this, n"VehicleHorn");
        player.RegisterInputListener(this, n"Accelerate");
        player.RegisterInputListener(this, n"Decelerate");
        player.RegisterInputListener(this, n"Handbrake");
        player.RegisterInputListener(this, n"CameraMouseX");
        player.RegisterInputListener(this, n"CameraMouseY");
        player.RegisterInputListener(this, n"CameraX");
        player.RegisterInputListener(this, n"CameraY");
        player.RegisterInputListener(this, n"VehicleInverseCameraToggle");
        this.m_inputListeningPlayer = player;
        this.m_nosButtonHeld = false;
        this.m_accelHeld = false;
        this.m_brakeHeld = false;
        this.m_handbrakeHeld = false;
        this.m_inverseCamHeld = false;
        this.m_hasPrevVehFwd = false;
    }

    public func UnregisterDrivingInput() -> Void {
        let p: ref<PlayerPuppet> = this.m_inputListeningPlayer;
        if IsDefined(p) {
            p.UnregisterInputListener(this);
        }
        this.m_inputListeningPlayer = null;
        this.m_nosButtonHeld = false;
        this.m_accelHeld = false;
        this.m_brakeHeld = false;
        this.m_handbrakeHeld = false;
        this.m_inverseCamHeld = false;
        this.m_hasPrevVehFwd = false;
    }

    public func SetTestBurnoutInputs(active: Bool) -> Void {
        this.m_testBurnoutOverride = active;
        if active {
            this.EnsureTickLoopStarted();
        } else {
            this.m_accelHeld = false;
            this.m_brakeHeld = false;
            this.m_handbrakeHeld = false;
        }
    }

    private func EngageNitrousHold(veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(veh) || !veh.IsPlayerDriver() {
            return false;
        }
        let speed: Float = Vector4.Length2D(veh.GetLinearVelocity());
        if speed < 1.5 {
            return this.StartNosPurgeOnVehicle(veh, false);
        }
        if this.m_nitrousCharge < 5.0 {
            return false;
        }
        this.StopNosPurge();
        this.m_nosButtonHeld = true;
        this.SetNosExhaustLightState(veh, true);
        if speed >= 1.5 && speed < 17.88 && !veh.IsFlippedOver() && this.IsNosWheelieEligible(veh) {
            this.m_nosWheelieActive = true;
            this.m_nosWheelieVehicle = veh;
        } else {
            this.StopNosWheelie();
        }
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(this.GetGameInstance());
        if IsDefined(hudSys) {
            hudSys.ShowBanner("NITROUS ENGAGED");
        }
        return true;
    }

    public func ReleaseNitrousHold() -> Void {
        this.m_nosButtonHeld = false;
        this.m_nitrousActiveTimer = 0.0;
        this.StopNosWheelie();
        this.SetNosExhaustLightState(null, false);
    }

    public func IsNosButtonHeld() -> Bool {
        return this.m_nosButtonHeld;
    }

    public func SetNosHoldForTest(held: Bool) -> Bool {
        if !held {
            this.ReleaseNitrousHold();
            return true;
        }
        let gi: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        let veh: ref<VehicleObject> = IsDefined(player) ? player.GetMountedVehicle() : null;
        if !IsDefined(veh) || !veh.IsPlayerDriver() {
            return false;
        }
        return this.EngageNitrousHold(veh);
    }

    protected cb func OnAction(action: ListenerAction, consumer: ListenerActionConsumer) -> Bool {
        let actName: CName = ListenerAction.GetName(action);
        if Equals(actName, n"CameraMouseX") || Equals(actName, n"CameraMouseY") {
            if AbsF(ListenerAction.GetValue(action)) > 0.05 {
                this.m_lastManualCamInputTime = EngineTime.ToFloat(GameInstance.GetSimTime(this.GetGameInstance()));
            }
            return false;
        }
        if Equals(actName, n"CameraX") || Equals(actName, n"CameraY") {
            if AbsF(ListenerAction.GetValue(action)) > 0.15 {
                this.m_lastManualCamInputTime = EngineTime.ToFloat(GameInstance.GetSimTime(this.GetGameInstance()));
            }
            return false;
        }
        if Equals(actName, n"VehicleInverseCameraToggle") {
            if ListenerAction.IsButtonJustPressed(action) || ListenerAction.GetValue(action) > 0.2 {
                this.m_inverseCamHeld = true;
            } else if ListenerAction.IsButtonJustReleased(action) || ListenerAction.GetValue(action) <= 0.1 {
                this.m_inverseCamHeld = false;
            }
            return false;
        }
        if Equals(actName, n"Accelerate") {
            this.m_accelHeld = ListenerAction.GetValue(action) > 0.2;
            return false;
        }
        if Equals(actName, n"Decelerate") {
            this.m_brakeHeld = ListenerAction.GetValue(action) > 0.2;
            return false;
        }
        if Equals(actName, n"Handbrake") {
            if ListenerAction.IsButtonJustPressed(action) || ListenerAction.GetValue(action) > 0.2 {
                this.m_handbrakeHeld = true;
            } else if ListenerAction.IsButtonJustReleased(action) || ListenerAction.GetValue(action) <= 0.1 {
                this.m_handbrakeHeld = false;
            }
            return false;
        }
        if !Equals(actName, n"LeanFB") && !Equals(actName, n"VehicleHorn") {
            return false;
        }
        let gi: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        if !IsDefined(player) || Cb2079QuestExemptions.IsExemptSceneForDrivingPenalty(gi, player) {
            if this.m_nosButtonHeld {
                this.ReleaseNitrousHold();
            }
            return false;
        }
        let veh: ref<VehicleObject> = player.GetMountedVehicle();
        if !IsDefined(veh) || !veh.IsPlayerDriver() {
            if this.m_nosButtonHeld {
                this.ReleaseNitrousHold();
            }
            return false;
        }
        if player.PlayerLastUsedKBM() {
            if Equals(actName, n"LeanFB") {
                let val: Float = ListenerAction.GetValue(action);
                // Hold-to-use NOS on Left Shift (+1.0) or Left Ctrl (-1.0); stops smoothly on release
                if AbsF(val) > 0.5 && !this.m_nosButtonHeld {
                    this.EngageNitrousHold(veh);
                } else if AbsF(val) <= 0.2 && this.m_nosButtonHeld {
                    this.ReleaseNitrousHold();
                }
            }
        } else {
            if Equals(actName, n"VehicleHorn") {
                if ListenerAction.IsButtonJustPressed(action) && !this.m_nosButtonHeld {
                    this.EngageNitrousHold(veh);
                } else if ListenerAction.IsButtonJustReleased(action) && this.m_nosButtonHeld {
                    this.ReleaseNitrousHold();
                }
            }
        }
        return false;
    }

    public func EnsureTickLoopStarted() -> Void {
        let gi: GameInstance = this.GetGameInstance();
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(gi));
        if this.m_tickRunning && (nowSim - this.m_lastSimTime) <= 0.5 && (nowSim - this.m_lastSimTime) >= -0.1 {
            return;
        }
        this.m_tickGen += 1;
        this.m_tickRunning = true;
        this.m_lastSimTime = nowSim;
        this.ScheduleNextTick(this.m_tickGen);
    }

    public func StopTickLoop() -> Void {
        this.m_tickGen += 1;
        this.m_tickRunning = false;
        let ds: ref<DelaySystem> = GameInstance.GetDelaySystem(this.GetGameInstance());
        if IsDefined(ds) {
            ds.CancelDelay(this.m_tickDelayId);
        }
    }

    private func ScheduleNextTick(gen: Int32) -> Void {
        if !IsDefined(this.m_tickCallback) {
            this.m_tickCallback = new Cb2079DrivingTickCallback();
            this.m_tickCallback.system = this;
        }
        this.m_tickCallback.generation = gen;
        this.m_tickDelayId = GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(this.m_tickCallback, 0.04, false);
    }

    public func GetActiveDriftScore() -> Int32 { return Cast<Int32>(this.m_activeDriftScore); }
    public func GetDriftMultiplier() -> Float { return this.m_driftMultiplier; }
    public func GetDriftAngleDeg() -> Float { return this.m_driftAngleDeg; }
    public func GetNitrousCharge() -> Float { return this.m_nitrousCharge; }
    public func GetRaceSessionDriftScore() -> Int32 { return Cast<Int32>(this.m_raceSessionDriftScore); }
    public func ResetRaceSessionDriftScore() -> Void { this.m_raceSessionDriftScore = 0.0; }
    public func IsTickLoopRunning() -> Bool { return this.m_tickRunning; }
    public func GetTickCount() -> Int32 { return this.m_tickCount; }
    public func IsDrifting() -> Bool { return this.m_isDrifting; }
    public func GetNitrousActiveTimer() -> Float { return this.m_nitrousActiveTimer; }
    public func GetCurrentVehicleSpeed() -> Float { return this.m_currentVehicleSpeed; }
    public func GetLastImpulseMagnitude() -> Float { return this.m_lastImpulseMagnitude; }
    public func IsNosPurgeActive() -> Bool { return this.m_nosPurgeTimer > 0.0; }
    public func GetNosPurgeTimer() -> Float { return this.m_nosPurgeTimer; }
    public func GetNosPurgeCount() -> Int32 { return this.m_nosPurgeCount; }
    public func IsNosWheelieActive() -> Bool { return this.m_nosWheelieActive; }
    public func GetNosWheelieImpulseCount() -> Int32 { return this.m_nosWheelieImpulseCount; }
    public func SetNitrousChargeForTest(val: Float) -> Void { this.m_nitrousCharge = ClampF(val, 0.0, 200.0); }
    public func AddRaceSessionDriftScoreForTest(delta: Int32) -> Void { this.m_raceSessionDriftScore += Cast<Float>(delta); }

    // Dynamic TweakDB drivetrain lookup: every RWD and AWD 4-wheel car is wheelie-eligible; pure FWD, bikes & tanks excluded
    public func IsRecordWheelieEligible(recId: TweakDBID) -> Bool {
        let rec: wref<Vehicle_Record> = TweakDBInterface.GetVehicleRecord(recId);
        if !IsDefined(rec) {
            return false;
        }
        let driveModel: wref<VehicleDriveModelData_Record> = rec.VehDriveModelData();
        if !IsDefined(driveModel) {
            return false;
        }
        let ws4: wref<VehicleWheelDrivingSetup_4_Record> = driveModel.WheelSetup() as VehicleWheelDrivingSetup_4_Record;
        if !IsDefined(ws4) {
            return false;
        }
        let lb: wref<VehicleWheelRole_Record> = ws4.LB();
        let rb: wref<VehicleWheelRole_Record> = ws4.RB();
        return (IsDefined(lb) && lb.IsDrive()) || (IsDefined(rb) && rb.IsDrive());
    }

    public func IsNosWheelieEligible(veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(veh) || IsDefined(veh as BikeObject) || IsDefined(veh as TankObject) {
            return false;
        }
        return this.IsRecordWheelieEligible(veh.GetRecordID());
    }

    public func StopNosWheelie() -> Void {
        this.m_nosWheelieActive = false;
        this.m_nosWheelieVehicle = null;
    }

    public func TriggerNosWheelieForTest(veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(veh) || !veh.IsAttached() || !this.IsNosWheelieEligible(veh) {
            return false;
        }
        this.m_nitrousCharge = MaxF(this.m_nitrousCharge, 60.0);
        this.m_nitrousActiveTimer = 1.5;
        this.m_nosWheelieActive = true;
        this.m_nosWheelieVehicle = veh;
        this.EnsureTickLoopStarted();
        return true;
    }

    // Pure zero-net-force pitch torque couple (+Z at front axle, -Z at rear axle) so rear tires stay planted
    private func ApplyWheeliePitchCouple(veh: ref<VehicleObject>, pitchDv: Float) -> Void {
        if !IsDefined(veh) || AbsF(pitchDv) <= 0.0005 {
            return;
        }
        let mass: Float = ClampF(veh.GetTotalMass(), 900.0, 2600.0);
        let impZ: Float = pitchDv * mass;
        let pos: Vector4 = veh.GetWorldPosition();
        let fwd: Vector4 = veh.GetWorldForward();

        let frontPos: Vector4;
        frontPos.X = pos.X + fwd.X * 1.55;
        frontPos.Y = pos.Y + fwd.Y * 1.55;
        frontPos.Z = pos.Z + 0.35;
        frontPos.W = 1.0;

        let rearPos: Vector4;
        rearPos.X = pos.X - fwd.X * 1.55;
        rearPos.Y = pos.Y - fwd.Y * 1.55;
        rearPos.Z = pos.Z + 0.35;
        rearPos.W = 1.0;

        let upImp: Vector4;
        upImp.X = 0.0; upImp.Y = 0.0; upImp.Z = impZ; upImp.W = 0.0;
        let dnImp: Vector4;
        dnImp.X = 0.0; dnImp.Y = 0.0; dnImp.Z = -impZ; dnImp.W = 0.0;

        let evtFront: ref<PhysicalImpulseEvent> = new PhysicalImpulseEvent();
        evtFront.radius = 1.2;
        evtFront.worldPosition = Vector4.Vector4To3(frontPos);
        evtFront.worldImpulse = Vector4.Vector4To3(upImp);
        veh.QueueEvent(evtFront);

        let evtRear: ref<PhysicalImpulseEvent> = new PhysicalImpulseEvent();
        evtRear.radius = 1.2;
        evtRear.worldPosition = Vector4.Vector4To3(rearPos);
        evtRear.worldImpulse = Vector4.Vector4To3(dnImp);
        veh.QueueEvent(evtRear);
    }

    private func SetNosExhaustLightState(veh: ref<VehicleObject>, active: Bool) -> Void {
        if !active {
            let prev: ref<VehicleObject> = this.m_nosExhaustVehicle;
            if IsDefined(prev) && prev.IsAttached() {
                let prevVc: ref<VehicleComponent> = prev.GetVehicleComponent();
                if IsDefined(prevVc) {
                    prevVc.Cb2079SetNosExhaustLight(false);
                }
            }
            if IsDefined(veh) && veh.IsAttached() && !Equals(veh, prev) {
                let vcOff: ref<VehicleComponent> = veh.GetVehicleComponent();
                if IsDefined(vcOff) {
                    vcOff.Cb2079SetNosExhaustLight(false);
                }
            }
            this.m_nosExhaustVehicle = null;
            return;
        }
        if IsDefined(veh) && veh.IsAttached() {
            // Edge-trigger: skip redundant FindComponentByName + SetColor/SetFlickerParams if already active on same vehicle
            if IsDefined(this.m_nosExhaustVehicle) && Equals(this.m_nosExhaustVehicle, veh) {
                return;
            }
            let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
            if IsDefined(vc) {
                vc.Cb2079SetNosExhaustLight(true);
            }
            this.m_nosExhaustVehicle = veh;
        }
    }

    public func StopNosPurge() -> Void {
        let prev: ref<VehicleObject> = this.m_nosPurgeVehicle;
        if IsDefined(prev) && prev.IsAttached() {
            GameObjectEffectHelper.BreakEffectLoopEvent(prev, n"cooler_destro_fx");
            GameObjectEffectHelper.BreakEffectLoopEvent(prev, n"damage_engine_stage1");
            let vc: ref<VehicleComponent> = prev.GetVehicleComponent();
            if IsDefined(vc) {
                vc.Cb2079SetNosPurgeLight(false);
            }
        }
        this.m_nosPurgeVehicle = null;
        this.m_nosPurgeTimer = 0.0;
    }

    private func StartNosPurgeOnVehicle(veh: ref<VehicleObject>, bypassCharge: Bool) -> Bool {
        if !IsDefined(veh) || !veh.IsAttached() {
            return false;
        }
        if !bypassCharge && (this.m_nosPurgeTimer > 0.0 || this.m_nitrousCharge < 10.0) {
            return false;
        }
        this.StopNosPurge();
        if !bypassCharge {
            this.m_nitrousCharge = MaxF(0.0, this.m_nitrousCharge - 10.0);
        }
        this.m_nosPurgeVehicle = veh;
        this.m_nosPurgeTimer = 1.4;
        this.m_nosPurgeCount += 1;
        this.EnsureTickLoopStarted();

        GameObjectEffectHelper.StartEffectEvent(veh, n"cooler_destro_fx", false);
        GameObjectEffectHelper.StartEffectEvent(veh, n"damage_engine_stage1", false);
        let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
        if IsDefined(vc) {
            vc.Cb2079SetNosPurgeLight(true);
        }
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(this.GetGameInstance());
        if IsDefined(hudSys) {
            hudSys.ShowBanner("NOS PURGE - VENTING LINE");
        }
        return true;
    }

    public func TriggerNosPurgeForTest(veh: ref<VehicleObject>) -> Bool {
        return this.StartNosPurgeOnVehicle(veh, true);
    }

    public func TriggerNosExhaustVisualForTest(veh: ref<VehicleObject>, active: Bool) -> Bool {
        if !IsDefined(veh) || !veh.IsAttached() {
            this.SetNosExhaustLightState(null, false);
            return false;
        }
        this.SetNosExhaustLightState(veh, active);
        return true;
    }

    public func ApplyDriveModePreset(slot: Int32, isDrift: Bool) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) {
            return false;
        }
        stateSys.SetDriftMode(isDrift);
        if slot >= 0 && slot <= 15 {
            if isDrift {
                stateSys.SetSlotHandlingSlider(slot, 0, 3);
                stateSys.SetSlotHandlingSlider(slot, 2, -1);
            } else {
                stateSys.SetSlotHandlingSlider(slot, 0, -3);
                stateSys.SetSlotHandlingSlider(slot, 2, 2);
            }
        }
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        if IsDefined(hudSys) {
            hudSys.ShowBanner(isDrift ? "HANDLING MODE: CARBON DRIFT" : "HANDLING MODE: APEX GRIP");
        }
        return isDrift;
    }

    public func ToggleDriftMode() -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) {
            return false;
        }
        let nextMode: Bool = !stateSys.IsDriftMode();
        let slot: Int32 = stateSys.GetActivePlayerVehicleSlot();
        if slot < 0 {
            let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(gi);
            if IsDefined(garageSys) {
                let ecuVeh: ref<VehicleObject> = garageSys.GetEcuTargetVehicle();
                if IsDefined(ecuVeh) {
                    slot = stateSys.GetSlotForRecord(ecuVeh.GetRecordID());
                }
            }
        }
        return this.ApplyDriveModePreset(slot, nextMode);
    }

    public func TriggerNitrous() -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        let veh: ref<VehicleObject> = IsDefined(player) ? player.GetMountedVehicle() : null;
        if IsDefined(veh) && veh.IsPlayerDriver() {
            let speed: Float = Vector4.Length2D(veh.GetLinearVelocity());
            if speed < 1.5 {
                return this.StartNosPurgeOnVehicle(veh, false);
            }
        }
        if this.m_nitrousCharge < 20.0 {
            return false;
        }
        this.StopNosPurge();
        this.m_nitrousActiveTimer = 10.0;
        if IsDefined(veh) && veh.IsPlayerDriver() {
            this.SetNosExhaustLightState(veh, true);
            let launchSpeed: Float = Vector4.Length2D(veh.GetLinearVelocity());
            // Latch drag wheelstand on non-FWD cars below 40 mph (17.88 m/s)
            if launchSpeed >= 1.5 && launchSpeed < 17.88 && !veh.IsFlippedOver() && this.IsNosWheelieEligible(veh) {
                this.m_nosWheelieActive = true;
                this.m_nosWheelieVehicle = veh;
            } else {
                this.StopNosWheelie();
            }
        }
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        if IsDefined(hudSys) {
            hudSys.ShowBanner("NITROUS ENGAGED");
        }
        return true;
    }

    public func OnVehicleHardImpact(veh: ref<VehicleObject>) -> Void {
        if !IsDefined(veh) || !veh.IsPlayerDriver() {
            return;
        }
        if this.m_activeDriftScore > 50.0 {
            this.m_activeDriftScore = 0.0;
            this.m_driftMultiplier = 1.0;
            this.m_isDrifting = false;
            let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(this.GetGameInstance());
            if IsDefined(hudSys) {
                hudSys.ShowBanner("DRIFT WIPED - COLLISION");
            }
        }
        let pursuitSys: ref<Edgerunners2079PursuitSystem> = Edgerunners2079PursuitSystem.Get(this.GetGameInstance());
        if IsDefined(pursuitSys) {
            pursuitSys.QueueForwardPlayerImpact(veh);
        }
    }

    private func ApplyVehicleDeltaV(veh: ref<VehicleObject>, deltaVel: Vector4) -> Void {
        if !IsDefined(veh) {
            return;
        }
        let mag: Float = Vector4.Length(deltaVel);
        if mag <= 0.0005 {
            return;
        }
        // Clamp per-tick delta-V to <= 2.0 m/s (~50 m/s^2 peak safety cap) so chassis physics stay grounded
        let maxDeltaV: Float = 2.0;
        let clampedDv: Vector4 = deltaVel;
        if mag > maxDeltaV {
            let scale: Float = maxDeltaV / mag;
            clampedDv.X *= scale;
            clampedDv.Y *= scale;
            clampedDv.Z *= scale;
        }
        let mass: Float = (veh.GetEntityID() == this.m_cachedVehId && this.m_cachedMass > 100.0)
            ? this.m_cachedMass
            : ClampF(veh.GetTotalMass(), 650.0, 2600.0);
        let impulseVec: Vector4;
        impulseVec.X = clampedDv.X * mass;
        impulseVec.Y = clampedDv.Y * mass;
        impulseVec.Z = clampedDv.Z * mass;
        impulseVec.W = 0.0;
        this.m_lastImpulseMagnitude = Vector4.Length(impulseVec);

        let evt: ref<PhysicalImpulseEvent> = new PhysicalImpulseEvent();
        evt.radius = 1.5;
        let pos: Vector4 = veh.GetWorldPosition();
        evt.worldPosition.X = pos.X;
        evt.worldPosition.Y = pos.Y;
        evt.worldPosition.Z = pos.Z + 0.35;
        evt.worldImpulse = Vector4.Vector4To3(impulseVec);
        veh.QueueEvent(evt);
    }

    public func OnUnifiedTick(gen: Int32) -> Void {
        if !this.m_tickRunning || gen != this.m_tickGen {
            return;
        }
        let gi: GameInstance = this.GetGameInstance();
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(gi));
        let dt: Float = ClampF(nowSim - this.m_lastSimTime, 0.005, 0.1);
        this.m_lastSimTime = nowSim;
        this.m_tickCount += 1;

        let player: ref<PlayerPuppet> = GetPlayer(gi);
        let stateSys: ref<Edgerunners2079StateSystem> = this.m_stateSys;
        if !IsDefined(stateSys) { stateSys = Edgerunners2079StateSystem.Get(gi); this.m_stateSys = stateSys; }
        let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = this.m_lossSys;
        if !IsDefined(lossSys) { lossSys = Edgerunners2079LossAndPursuitSystem.Get(gi); this.m_lossSys = lossSys; }
        let blSys: ref<Edgerunners2079BlacklistSystem> = this.m_blSys;
        if !IsDefined(blSys) { blSys = Edgerunners2079BlacklistSystem.Get(gi); this.m_blSys = blSys; }
        let hudSys: ref<Edgerunners2079HudSystem> = this.m_hudSys;
        if !IsDefined(hudSys) { hudSys = Edgerunners2079HudSystem.Get(gi); this.m_hudSys = hudSys; }
        let aiSys: ref<Edgerunners2079AiDriftSystem> = this.m_aiSys;
        if !IsDefined(aiSys) { aiSys = Edgerunners2079AiDriftSystem.Get(gi); this.m_aiSys = aiSys; }
        let garageSys: ref<Edgerunners2079GarageTuningSystem> = this.m_garageSys;
        if !IsDefined(garageSys) { garageSys = Edgerunners2079GarageTuningSystem.Get(gi); this.m_garageSys = garageSys; }
        let streetSys: ref<Edgerunners2079StreetRaceSystem> = this.m_streetSys;
        if !IsDefined(streetSys) { streetSys = Edgerunners2079StreetRaceSystem.Get(gi); this.m_streetSys = streetSys; }

        let veh: ref<VehicleObject> = IsDefined(player) ? player.GetMountedVehicle() : null;
        if IsDefined(veh) && veh.IsPlayerDriver() {
            if IsDefined(hudSys) && hudSys.GetEcuHintVisible() {
                hudSys.UpdateEcuHint(false, "");
            }
            if !Cb2079QuestExemptions.IsExemptSceneForDrivingPenalty(gi, player) {
                let vehId: EntityID = veh.GetEntityID();
                let curRev: Int32 = IsDefined(stateSys) ? stateSys.GetStateRevision() : 0;
                if vehId != this.m_cachedVehId || curRev != this.m_cachedStateRev {
                    this.m_cachedVehId = vehId;
                    this.m_cachedStateRev = curRev;
                    this.m_cachedMass = ClampF(veh.GetTotalMass(), 650.0, 2600.0);
                    this.m_cachedSlot = IsDefined(stateSys) ? stateSys.GetSlotForRecord(veh.GetRecordID()) : -1;
                    this.m_cachedDriftMode = IsDefined(stateSys) && stateSys.IsDriftMode();
                    this.m_cachedChaseCamOn = !IsDefined(stateSys) || stateSys.IsChaseCamAutoFollow();
                    this.m_cachedIsKnobby = IsDefined(stateSys) && (stateSys.GetPhysicsRadiusClassFromRecord(veh.GetRecordID()) == 3 || (this.m_cachedSlot >= 1 && this.m_cachedSlot <= 4 && stateSys.GetSlotTireSidewall(this.m_cachedSlot) == 3));
                    if this.m_cachedSlot >= 0 && IsDefined(stateSys) {
                        this.m_cachedEng = stateSys.GetSlotModularPart(this.m_cachedSlot, 0);
                        this.m_cachedTrn = stateSys.GetSlotModularPart(this.m_cachedSlot, 1);
                        this.m_cachedNos = stateSys.GetSlotModularPart(this.m_cachedSlot, 2);
                        this.m_cachedSus = stateSys.GetSlotModularPart(this.m_cachedSlot, 3);
                        this.m_cachedBrk = stateSys.GetSlotModularPart(this.m_cachedSlot, 4);
                        this.m_cachedTuneDrift = stateSys.GetSlotHandlingSlider(this.m_cachedSlot, 0);
                        this.m_cachedTuneAero = stateSys.GetSlotHandlingSlider(this.m_cachedSlot, 2);
                        this.m_cachedBodykit = stateSys.GetSlotBodykit(this.m_cachedSlot);
                    } else {
                        this.m_cachedEng = 0; this.m_cachedTrn = 0; this.m_cachedNos = 0;
                        this.m_cachedSus = 0; this.m_cachedBrk = 0;
                        this.m_cachedTuneDrift = 0; this.m_cachedTuneAero = 0;
                        this.m_cachedBodykit = 0;
                    }
                }
                this.StepVehiclePhysicsAndDrift(veh, this.m_cachedSlot, stateSys, lossSys, blSys, hudSys, garageSys, dt);
                this.StepChaseCamFollowAssist(player, veh, nowSim, dt);
                this.m_subTickAccum += dt;
                if (this.m_tickCount % 6) == 0 {
                    if IsDefined(lossSys) {
                        lossSys.OnDrivingSubTick(player, veh, this.m_subTickAccum);
                    }
                    this.m_subTickAccum = 0.0;
                }
                if IsDefined(blSys) && blSys.IsRaceActive() {
                    blSys.OnDrivingTick(player, veh, dt);
                }
            }
        } else {
            if this.m_nosButtonHeld {
                this.ReleaseNitrousHold();
            }
            this.m_subTickAccum = 0.0;
            this.m_isDrifting = false;
            this.m_driftAngleDeg = 0.0;
            this.m_hasPrevVehFwd = false;
            this.m_inverseCamHeld = false;
            if IsDefined(hudSys) && hudSys.IsOverlayVisible() {
                hudSys.UpdateTelemetry(false, false, 0, 1.0, 0.0, this.m_nitrousCharge, 0.0, "");
            }
            // Throttled (~0.2s) on-foot check for nearby open-hood player car to display [R] OPEN ECU TERMINAL hint
            this.m_ecuHintAccum += dt;
            if this.m_ecuHintAccum >= 0.20 {
                this.m_ecuHintAccum = 0.0;
                if IsDefined(hudSys) {
                    let showHint: Bool = false;
                    if IsDefined(player) && IsDefined(garageSys) && !player.IsInCombat() && !Cb2079QuestExemptions.IsExemptSceneForOnFootEcu(gi, player) {
                        let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(gi);
                        let uiBusy: Bool = IsDefined(uiSys) && (uiSys.IsEcuLaptopOpen() || uiSys.IsHubOpen());
                        if !uiBusy {
                            let nearVeh: ref<VehicleObject> = garageSys.FindNearestOpenHoodPlayerVehicle(player, 8.0);
                            if IsDefined(nearVeh) {
                                showHint = true;
                            }
                        }
                    }
                    hudSys.UpdateEcuHint(showHint, showHint ? "[R] OPEN ECU TERMINAL" : "");
                }
            }
        }
        if IsDefined(aiSys) && aiSys.IsRivalActive() {
            aiSys.OnDrivingTick(dt);
        }
        if IsDefined(streetSys) {
            let effAccel: Bool = this.m_accelHeld || this.m_testBurnoutOverride;
            let effBrakeHb: Bool = this.m_brakeHeld || this.m_handbrakeHeld || this.m_testBurnoutOverride;
            streetSys.Tick(dt, player, veh, effAccel, effBrakeHb, this.m_testBurnoutOverride, blSys, aiSys, hudSys);
        }
        if IsDefined(garageSys) {
            garageSys.TryWakeSpinnerIfWithinRange(player);
        }
        let pursuitSys: ref<Edgerunners2079PursuitSystem> = Edgerunners2079PursuitSystem.Get(gi);
        if IsDefined(pursuitSys) {
            pursuitSys.OnPursuitTick(player, veh, this.m_driftAngleDeg, dt);
        }

        // Tick standstill NOS purge outside player-mounted branch so GITL tests tick down cleanly on foot too
        if this.m_nosPurgeTimer > 0.0 {
            this.m_nosPurgeTimer = MaxF(0.0, this.m_nosPurgeTimer - dt);
            let pVeh: ref<VehicleObject> = this.m_nosPurgeVehicle;
            if this.m_nosPurgeTimer <= 0.0 || !IsDefined(pVeh) || !pVeh.IsAttached() || Vector4.Length2D(pVeh.GetLinearVelocity()) >= 2.5 {
                this.StopNosPurge();
            }
        }

        // Tick non-FWD NOS wheelstand (<40 mph latch -> releases at 80 mph = 35.76 m/s or on hold release)
        if this.m_nosWheelieActive {
            let wVeh: ref<VehicleObject> = this.m_nosWheelieVehicle;
            if (!this.m_nosButtonHeld && this.m_nitrousActiveTimer <= 0.0) || !IsDefined(wVeh) || !wVeh.IsAttached() {
                this.StopNosWheelie();
            } else {
                let wPs: ref<VehicleComponentPS> = wVeh.GetVehiclePS();
                let wSpd: Float = Vector4.Length2D(wVeh.GetLinearVelocity());
                if wSpd >= 35.76 || wVeh.IsFlippedOver() || (IsDefined(wPs) && wPs.GetIsSubmerged()) {
                    this.StopNosWheelie();
                } else {
                    let wFwd: Vector4 = wVeh.GetWorldForward();
                    let pitchSin: Float = wFwd.Z;
                    let pitchDv: Float = 0.0;
                    if pitchSin < 0.24 {
                        pitchDv = ClampF((0.26 - pitchSin) * 14.0 * dt, 0.0, 0.95);
                    } else if pitchSin > 0.28 {
                        pitchDv = -ClampF((pitchSin - 0.26) * 18.0 * dt, 0.0, 0.85);
                    }
                    if AbsF(pitchDv) > 0.0005 {
                        this.ApplyWheeliePitchCouple(wVeh, pitchDv);
                        this.m_nosWheelieImpulseCount += 1;
                    }
                    // When triggered on foot for GITL tests, tick down m_nitrousActiveTimer so it expires cleanly
                    if !wVeh.IsPlayerDriver() {
                        this.m_nitrousActiveTimer = MaxF(0.0, this.m_nitrousActiveTimer - dt);
                    }
                }
            }
        }
        this.ScheduleNextTick(gen);
    }

    // Smooth NFS Chase Follow Driving Camera assist: gently aligns TPP camera behind vehicle
    // while turning/drifting/driving, yielding immediately to manual mouse/stick free-look (0.45s grace),
    // look-behind hold, driver combat cameras, FPP, menus, PhotoMode, and scenes.
    private func StepChaseCamFollowAssist(player: ref<PlayerPuppet>, veh: ref<VehicleObject>, nowSim: Float, dt: Float) -> Void {
        let fwd: Vector4 = veh.GetWorldForward();
        let fLen: Float = SqrtF(fwd.X * fwd.X + fwd.Y * fwd.Y);
        let fx: Float = fLen > 0.001 ? (fwd.X / fLen) : 0.0;
        let fy: Float = fLen > 0.001 ? (fwd.Y / fLen) : 1.0;

        let yawRateDegSec: Float = 0.0;
        if this.m_hasPrevVehFwd && dt > 0.001 {
            let dot: Float = ClampF(fx * this.m_prevVehFwdX + fy * this.m_prevVehFwdY, -1.0, 1.0);
            let cross: Float = AbsF(this.m_prevVehFwdX * fy - this.m_prevVehFwdY * fx);
            let deltaDeg: Float = Rad2Deg(AtanF(cross, dot));
            yawRateDegSec = deltaDeg / dt;
        }
        this.m_prevVehFwdX = fx;
        this.m_prevVehFwdY = fy;
        this.m_hasPrevVehFwd = true;

        if !this.m_cachedChaseCamOn || this.m_inverseCamHeld {
            return;
        }
        if (nowSim - this.m_lastManualCamInputTime) < 0.45 {
            return;
        }
        let camMgr: ref<VehicleCameraManager> = veh.GetCameraManager();
        if !IsDefined(camMgr) || !camMgr.IsTPPActive() {
            return;
        }
        let persp: vehicleCameraPerspective = camMgr.GetActivePerspective();
        if Equals(persp, vehicleCameraPerspective.DriverCombatClose)
            || Equals(persp, vehicleCameraPerspective.DriverCombatMedium)
            || Equals(persp, vehicleCameraPerspective.DriverCombatFar) {
            return;
        }

        let speed2D: Float = Vector4.Length2D(veh.GetLinearVelocity());
        let turningOrDrifting: Bool = yawRateDegSec >= 12.0 || this.m_driftAngleDeg >= 8.0;
        if speed2D < 1.5 && !turningOrDrifting {
            return;
        }
        let cadence: Float = turningOrDrifting ? 0.16 : 0.40;
        if (nowSim - this.m_lastChaseCamSoftResetTime) < cadence {
            return;
        }
        this.m_lastChaseCamSoftResetTime = nowSim;
        this.m_chaseCamSoftResetCount += 1;
        player.QueueEvent(new vehicleRequestTPPCameraSoftResetEvent());
    }

    public func IsChaseCamAssistEnabled() -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if IsDefined(stateSys) {
            return stateSys.IsChaseCamAutoFollow();
        }
        return this.m_cachedChaseCamOn;
    }

    public func GetChaseCamSoftResetCount() -> Int32 {
        return this.m_chaseCamSoftResetCount;
    }

    public func GetChaseCamManualGraceRemaining() -> Float {
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(this.GetGameInstance()));
        let elapsed: Float = nowSim - this.m_lastManualCamInputTime;
        if elapsed < 0.0 || elapsed >= 0.45 {
            return 0.0;
        }
        return 0.45 - elapsed;
    }

    public func NotifyManualCamInputForTest() -> Void {
        this.m_lastManualCamInputTime = EngineTime.ToFloat(GameInstance.GetSimTime(this.GetGameInstance()));
    }

    private func StepVehiclePhysicsAndDrift(
        veh: ref<VehicleObject>,
        slot: Int32,
        stateSys: ref<Edgerunners2079StateSystem>,
        lossSys: ref<Edgerunners2079LossAndPursuitSystem>,
        blSys: ref<Edgerunners2079BlacklistSystem>,
        hudSys: ref<Edgerunners2079HudSystem>,
        garageSys: ref<Edgerunners2079GarageTuningSystem>,
        dt: Float
    ) -> Void {
        let engLvl: Int32 = this.m_cachedEng;
        let trnLvl: Int32 = this.m_cachedTrn;
        let nosLvl: Int32 = this.m_cachedNos;
        let susLvl: Int32 = this.m_cachedSus;
        let brkLvl: Int32 = this.m_cachedBrk;

        let tDrift: Int32 = this.m_cachedTuneDrift;
        let tAero: Int32 = this.m_cachedTuneAero;

        let maxNos: Float = 100.0 + Cast<Float>(nosLvl) * 33.34;
        let nosRegenMult: Float = 1.0 + Cast<Float>(nosLvl) * 0.25;
        let topSpeedCap: Float = 58.0 + Cast<Float>(engLvl) * 6.0 - Cast<Float>(tAero) * 1.2;
        let driftCarryMult: Float = (1.0 + Cast<Float>(trnLvl) * 0.15) * (1.0 + Cast<Float>(tDrift) * 0.08);
        let driftSlipCeiling: Float = 62.0 + Cast<Float>(tDrift) * 2.0;
        let driftStabMult: Float = 1.0 - Cast<Float>(tDrift) * 0.05;
        let gripMult: Float = 1.0 + Cast<Float>(susLvl) * 0.18 + Cast<Float>(brkLvl) * 0.06;
        let aeroDownforceMult: Float = 1.0 + Cast<Float>(tAero) * 0.10;
        let gripLatMult: Float = (1.0 + Cast<Float>(tAero) * 0.06) * (1.0 - Cast<Float>(tDrift) * 0.05);

        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        let grounded: Bool = !veh.IsInAir() && !veh.IsFlippedOver() && (!IsDefined(ps) || !ps.GetIsSubmerged());
        let vel: Vector4 = veh.GetLinearVelocity();
        let speed: Float = Vector4.Length2D(vel);
        this.m_currentVehicleSpeed = speed;
        if this.m_cachedBodykit == 5 && speed > 0.8 && IsDefined(garageSys) && !garageSys.IsSpinnerLoopRunning() {
            garageSys.EnsureSpinnerLoopForVehicle(veh);
        }
        let fwd: Vector4 = veh.GetWorldForward();
        let right: Vector4 = veh.GetWorldRight();

        let vFwd: Float = vel.X * fwd.X + vel.Y * fwd.Y;
        let vRight: Float = vel.X * right.X + vel.Y * right.Y;
        let slipRad: Float = AtanF(vRight, MaxF(AbsF(vFwd), 0.1));
        let absSlipDeg: Float = AbsF(Rad2Deg(slipRad));
        this.m_driftAngleDeg = absSlipDeg;

        let driftMode: Bool = this.m_cachedDriftMode;
        // Paved-surface detection: any traffic lane/pavement (incl. Badlands highways) OR urban Night City core;
        // Badlands off-road dirt/sand outside traffic splines gets zero Layer-B penalty (full Nomad off-road grip).
        let isOffroadSurface: Bool = false;
        if !veh.IsOnPavement() && !veh.IsInTrafficLane() {
            let wposK: Vector4 = veh.GetWorldPosition();
            if wposK.X > 1650.0 || wposK.X < -2600.0 || wposK.Y < -2400.0 || wposK.Y > 2500.0 {
                isOffroadSurface = true;
            }
        }
        let knobbyOnAsphalt: Bool = grounded && this.m_cachedIsKnobby && !isOffroadSurface;
        this.m_knobbyAsphaltActive = knobbyOnAsphalt;

        let nosBoosting: Bool = false;
        if grounded {
            if driftMode {
                // Layer-B Carbon Drift carry push & spin stabilization (mass-normalized m/s^2 via PhysicalImpulseEvent)
                if speed > 10.0 && absSlipDeg >= 15.0 && absSlipDeg <= driftSlipCeiling {
                    let carryDv: Float = ClampF(speed * 0.14 * driftCarryMult, 0.0, 6.5) * dt;
                    let push: Vector4;
                    push.X = fwd.X * carryDv;
                    push.Y = fwd.Y * carryDv;
                    push.Z = 0.0;
                    push.W = 0.0;
                    this.ApplyVehicleDeltaV(veh, push);
                } else if speed > 10.0 && absSlipDeg > driftSlipCeiling {
                    let counterSign: Float = vRight > 0.0 ? -1.0 : 1.0;
                    let stabDv: Float = ClampF(speed * 0.30 * driftCarryMult * driftStabMult, 0.0, 11.0) * dt;
                    let stab: Vector4;
                    stab.X = right.X * counterSign * stabDv;
                    stab.Y = right.Y * counterSign * stabDv;
                    stab.Z = 0.0;
                    stab.W = 0.0;
                    this.ApplyVehicleDeltaV(veh, stab);
                }
            } else {
                // Layer-B Apex Grip aero downforce & lateral damping (scaled by Suspension/Tires, Brakes/Weight & ECU Sliders)
                if speed > 8.0 {
                    let downforceDv: Float = ClampF(speed * speed * 0.008 * gripMult * aeroDownforceMult, 0.0, 14.0) * dt;
                    let latDampDv: Float = ClampF(-vRight * 1.8 * gripMult * gripLatMult, -10.0, 10.0) * dt;
                    if knobbyOnAsphalt {
                        downforceDv *= 0.50;
                        latDampDv *= 0.32;
                    }
                    let gripVec: Vector4;
                    gripVec.X = right.X * latDampDv;
                    gripVec.Y = right.Y * latDampDv;
                    gripVec.Z = -downforceDv;
                    gripVec.W = 0.0;
                    this.ApplyVehicleDeltaV(veh, gripVec);
                }
            }

            // Layer-B Extreme Rock-Crawler Knobby paved-asphalt crawler feel (zero penalty off-road)
            if knobbyOnAsphalt {
                if speed > 7.0 && AbsF(vRight) > 0.65 {
                    let slipSign: Float = vRight > 0.0 ? 1.0 : -1.0;
                    let squirmDv: Float = ClampF(AbsF(vRight) * 0.42, 0.0, 2.2) * dt;
                    let squirmVec: Vector4;
                    squirmVec.X = right.X * slipSign * squirmDv;
                    squirmVec.Y = right.Y * slipSign * squirmDv;
                    squirmVec.Z = 0.0;
                    squirmVec.W = 0.0;
                    this.ApplyVehicleDeltaV(veh, squirmVec);
                    this.m_knobbyAsphaltImpulseCount += 1;
                }
                if speed > 22.0 && vFwd > 0.0 {
                    let scrubDv: Float = ClampF((speed - 22.0) * 0.06, 0.0, 1.4) * dt;
                    let scrubVec: Vector4;
                    scrubVec.X = -fwd.X * scrubDv;
                    scrubVec.Y = -fwd.Y * scrubDv;
                    scrubVec.Z = 0.0;
                    scrubVec.W = 0.0;
                    this.ApplyVehicleDeltaV(veh, scrubVec);
                    this.m_knobbyAsphaltImpulseCount += 1;
                }
            }

            // Nitrous boost: hold-to-use (or timed test trigger); fixed 10.0s full-tank burn; rebalanced 6.20..10.70 m/s^2 pull
            if (this.m_nosButtonHeld || this.m_nitrousActiveTimer > 0.0) && this.m_nitrousCharge > 0.0 {
                nosBoosting = true;
                if this.m_nitrousActiveTimer > 0.0 {
                    this.m_nitrousActiveTimer = MaxF(0.0, this.m_nitrousActiveTimer - dt);
                }
                this.m_nitrousCharge = MaxF(0.0, this.m_nitrousCharge - (dt * (maxNos / 10.0)));
                this.SetNosExhaustLightState(veh, true);
                if speed < topSpeedCap {
                    let nosAccel: Float = 6.2 + Cast<Float>(nosLvl) * 1.15 + Cast<Float>(engLvl) * 0.35;
                    let boostDv: Float = ClampF(nosAccel * dt, 0.0, 1.2);
                    let boostVec: Vector4;
                    boostVec.X = fwd.X * boostDv;
                    boostVec.Y = fwd.Y * boostDv;
                    boostVec.Z = 0.0;
                    boostVec.W = 0.0;
                    this.ApplyVehicleDeltaV(veh, boostVec);
                }
                if this.m_nitrousCharge <= 0.0 || (!this.m_nosButtonHeld && this.m_nitrousActiveTimer <= 0.0) {
                    this.m_nosButtonHeld = false;
                    this.m_nitrousActiveTimer = 0.0;
                    this.StopNosWheelie();
                    this.SetNosExhaustLightState(veh, false);
                }
            } else {
                if this.m_nosWheelieActive {
                    this.StopNosWheelie();
                }
                if IsDefined(this.m_nosExhaustVehicle) && Equals(this.m_nosExhaustVehicle, veh) {
                    this.SetNosExhaustLightState(veh, false);
                }
            }
        }

        // Carbon Drift Scoring & Nitrous Recharge (recharge pauses while actively boosting)
        if grounded && speed > 10.0 && absSlipDeg >= 15.0 && absSlipDeg <= 72.0 {
            this.m_isDrifting = true;
            this.m_driftSettleTimer = 0.0;
            let sinBeta: Float = SinF(AbsF(slipRad));
            let pts: Float = speed * sinBeta * 22.0 * this.m_driftMultiplier * dt;
            this.m_activeDriftScore += pts;
            this.m_driftMultiplier = ClampF(this.m_driftMultiplier + (dt * 0.65), 1.0, 10.0);
            if !nosBoosting {
                this.m_nitrousCharge = ClampF(this.m_nitrousCharge + (dt * 9.0 * nosRegenMult), 0.0, maxNos);
            }
        } else {
            if !nosBoosting && speed > 28.0 && grounded {
                this.m_nitrousCharge = ClampF(this.m_nitrousCharge + (dt * 2.5 * nosRegenMult), 0.0, maxNos);
            }
            if this.m_isDrifting {
                this.m_driftSettleTimer += dt;
                if this.m_driftSettleTimer >= 1.1 {
                    let banked: Int32 = Cast<Int32>(this.m_activeDriftScore);
                    if banked > 0 {
                        this.m_raceSessionDriftScore += this.m_activeDriftScore;
                        if IsDefined(stateSys) && banked > stateSys.GetFact(Cb2079Facts.BestDriftScore()) {
                            stateSys.SetFact(Cb2079Facts.BestDriftScore(), banked);
                        }
                    }
                    this.m_activeDriftScore = 0.0;
                    this.m_driftMultiplier = 1.0;
                    this.m_isDrifting = false;
                }
            }
        }

        if IsDefined(hudSys) {
            let bustedProg: Float = IsDefined(lossSys) ? lossSys.GetBustedProgress() : 0.0;
            let raceStatus: String = (IsDefined(blSys) && blSys.IsRaceActive()) ? blSys.GetHudStatusLine() : "";
            if Equals(raceStatus, "") {
                let stSysHud: ref<Edgerunners2079StreetRaceSystem> = this.m_streetSys;
                if IsDefined(stSysHud) && stSysHud.IsRaceActive() {
                    raceStatus = stSysHud.GetHudStatusLine();
                }
            }
            hudSys.UpdateTelemetry(
                true,
                driftMode,
                Cast<Int32>(this.m_activeDriftScore),
                this.m_driftMultiplier,
                absSlipDeg,
                this.m_nitrousCharge,
                bustedProg,
                raceStatus
            );
            hudSys.UpdateNosBar(this.m_nitrousCharge, maxNos, nosBoosting);
        }
    }

    public func IsKnobbyAsphaltTractionReduced() -> Bool {
        return this.m_knobbyAsphaltActive;
    }

    public func GetKnobbyAsphaltImpulseCount() -> Int32 {
        return this.m_knobbyAsphaltImpulseCount;
    }

    public func GetKnobbyDebugState() -> String {
        return "tick=" + IntToString(this.m_tickCount) + " run=" + ToString(this.m_tickRunning) + " cachedKn=" + ToString(this.m_cachedIsKnobby) + " act=" + ToString(this.m_knobbyAsphaltActive);
    }
}

@wrapMethod(VehicleObject)
protected cb func OnHit(evt: ref<gameHitEvent>) -> Bool {
    let ret: Bool = wrappedMethod(evt);
    if this.IsPlayerDriver() {
        let driftSys: ref<Edgerunners2079DriftPhysicsSystem> = Edgerunners2079DriftPhysicsSystem.Get(this.GetGame());
        if IsDefined(driftSys) {
            driftSys.OnVehicleHardImpact(this);
        }
    }
    return ret;
}

@wrapMethod(VehicleComponent)
protected cb func OnVehicleFinishedMountingEvent(evt: ref<VehicleFinishedMountingEvent>) -> Bool {
    let ret: Bool = wrappedMethod(evt);
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) {
        let gi: GameInstance = veh.GetGame();
        if veh.IsPlayerMounted() || veh.IsPlayerDriver() {
            let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(gi);
            if IsDefined(lossSys) {
                lossSys.ApplyVehicleHpClamp(veh);
            }
        }
        if veh.IsPlayerDriver() {
            let driftSys: ref<Edgerunners2079DriftPhysicsSystem> = Edgerunners2079DriftPhysicsSystem.Get(gi);
            if IsDefined(driftSys) {
                driftSys.EnsureTickLoopStarted();
                driftSys.RegisterDrivingInput(GetPlayer(gi));
            }
            let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(gi);
            if IsDefined(garageSys) {
                garageSys.ApplyPersistedSlotCustomizations(veh);
            }
        }
    }
    return ret;
}

@wrapMethod(VehicleComponent)
protected cb func OnUnmountingEvent(evt: ref<UnmountingEvent>) -> Bool {
    let veh: ref<VehicleObject> = this.GetVehicle();
    let isPlayerUnmounting: Bool = false;
    if IsDefined(veh) {
        let gi: GameInstance = veh.GetGame();
        if IsDefined(evt) {
            let child: ref<GameObject> = GameInstance.FindEntityByID(gi, evt.request.lowLevelMountingInfo.childId) as GameObject;
            isPlayerUnmounting = IsDefined(child) && child.IsPlayer();
        }
        let driftSys: ref<Edgerunners2079DriftPhysicsSystem> = Edgerunners2079DriftPhysicsSystem.Get(gi);
        if IsDefined(driftSys) {
            driftSys.UnregisterDrivingInput();
            driftSys.StopNosPurge();
            driftSys.StopNosWheelie();
            driftSys.TriggerNosExhaustVisualForTest(veh, false);
        }
    }
    let ret: Bool = wrappedMethod(evt);
    if IsDefined(veh) && isPlayerUnmounting {
        let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(veh.GetGame());
        if IsDefined(lossSys) {
            lossSys.RemoveVehicleHpClampIfUnowned(veh);
        }
    }
    return ret;
}
