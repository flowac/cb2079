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

    public static func Get(gi: GameInstance) -> ref<Edgerunners2079DriftPhysicsSystem> {
        return GameInstance.GetScriptableSystemsContainer(gi).Get(n"Edgerunners2079.Edgerunners2079DriftPhysicsSystem") as Edgerunners2079DriftPhysicsSystem;
    }

    public func OnAttach() -> Void {
        this.m_driftMultiplier = 1.0;
        this.m_nitrousCharge = 50.0;
    }

    public func OnRestored(saveVersion: Int32, gameVersion: Int32) -> Void {
        this.StopTickLoop();
        this.m_activeDriftScore = 0.0;
        this.m_driftMultiplier = 1.0;
        this.m_driftAngleDeg = 0.0;
        this.m_isDrifting = false;
        this.m_nitrousActiveTimer = 0.0;
        this.EnsureTickLoopStarted();
    }

    public func OnDetach() -> Void {
        this.StopTickLoop();
    }

    public func EnsureTickLoopStarted() -> Void {
        if this.m_tickRunning {
            return;
        }
        let gi: GameInstance = this.GetGameInstance();
        this.m_tickGen += 1;
        this.m_tickRunning = true;
        this.m_tickCount = 0;
        this.m_lastSimTime = EngineTime.ToFloat(GameInstance.GetSimTime(gi));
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
        let cb: ref<Cb2079DrivingTickCallback> = new Cb2079DrivingTickCallback();
        cb.system = this;
        cb.generation = gen;
        this.m_tickDelayId = GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(cb, 0.04, false);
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
    public func SetNitrousChargeForTest(val: Float) -> Void { this.m_nitrousCharge = ClampF(val, 0.0, 200.0); }
    public func AddRaceSessionDriftScoreForTest(delta: Int32) -> Void { this.m_raceSessionDriftScore += Cast<Float>(delta); }

    public func ToggleDriftMode() -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) {
            return false;
        }
        let nextMode: Bool = !stateSys.IsDriftMode();
        stateSys.SetDriftMode(nextMode);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        if IsDefined(hudSys) {
            hudSys.ShowBanner(nextMode ? "HANDLING MODE: CARBON DRIFT" : "HANDLING MODE: APEX GRIP");
        }
        return nextMode;
    }

    public func TriggerNitrous() -> Bool {
        if this.m_nitrousCharge < 20.0 {
            return false;
        }
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let slot: Int32 = IsDefined(stateSys) ? stateSys.GetActivePlayerVehicleSlot() : -1;
        let tNos: Int32 = (slot >= 0 && IsDefined(stateSys)) ? stateSys.GetSlotHandlingSlider(slot, 1) : 0;
        let nosDrainMult: Float = 1.0 + Cast<Float>(tNos) * 0.08;
        this.m_nitrousActiveTimer = 2.0 / nosDrainMult;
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
        let mass: Float = ClampF(veh.GetTotalMass(), 650.0, 2600.0);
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
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(gi);
        let blSys: ref<Edgerunners2079BlacklistSystem> = Edgerunners2079BlacklistSystem.Get(gi);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);

        if IsDefined(player) && !Cb2079QuestExemptions.IsExemptSceneForDrivingPenalty(gi, player) {
            let veh: ref<VehicleObject> = player.GetMountedVehicle();
            if IsDefined(veh) && veh.IsPlayerDriver() {
                let slot: Int32 = IsDefined(stateSys) ? stateSys.GetSlotForRecord(veh.GetRecordID()) : -1;
                this.StepVehiclePhysicsAndDrift(veh, slot, stateSys, hudSys, dt);
                if (this.m_tickCount % 6) == 0 && IsDefined(lossSys) {
                    lossSys.OnDrivingSubTick(player, veh, dt * 6.0);
                }
                if IsDefined(blSys) {
                    blSys.OnDrivingTick(player, veh, dt);
                }
            } else {
                this.m_isDrifting = false;
                this.m_driftAngleDeg = 0.0;
                if IsDefined(hudSys) {
                    hudSys.UpdateTelemetry(false, false, 0, 1.0, 0.0, this.m_nitrousCharge, 0.0, "");
                }
            }
        }
        let aiSys: ref<Edgerunners2079AiDriftSystem> = Edgerunners2079AiDriftSystem.Get(gi);
        if IsDefined(aiSys) {
            aiSys.OnDrivingTick(dt);
        }
        this.ScheduleNextTick(gen);
    }

    private func StepVehiclePhysicsAndDrift(
        veh: ref<VehicleObject>,
        slot: Int32,
        stateSys: ref<Edgerunners2079StateSystem>,
        hudSys: ref<Edgerunners2079HudSystem>,
        dt: Float
    ) -> Void {
        let engLvl: Int32 = (slot >= 0 && IsDefined(stateSys)) ? stateSys.GetSlotModularPart(slot, 0) : 0;
        let trnLvl: Int32 = (slot >= 0 && IsDefined(stateSys)) ? stateSys.GetSlotModularPart(slot, 1) : 0;
        let nosLvl: Int32 = (slot >= 0 && IsDefined(stateSys)) ? stateSys.GetSlotModularPart(slot, 2) : 0;
        let susLvl: Int32 = (slot >= 0 && IsDefined(stateSys)) ? stateSys.GetSlotModularPart(slot, 3) : 0;
        let brkLvl: Int32 = (slot >= 0 && IsDefined(stateSys)) ? stateSys.GetSlotModularPart(slot, 4) : 0;

        let tDrift: Int32 = (slot >= 0 && IsDefined(stateSys)) ? stateSys.GetSlotHandlingSlider(slot, 0) : 0;
        let tNos: Int32 = (slot >= 0 && IsDefined(stateSys)) ? stateSys.GetSlotHandlingSlider(slot, 1) : 0;
        let tAero: Int32 = (slot >= 0 && IsDefined(stateSys)) ? stateSys.GetSlotHandlingSlider(slot, 2) : 0;

        let maxNos: Float = 100.0 + Cast<Float>(nosLvl) * 33.34;
        let nosRegenMult: Float = 1.0 + Cast<Float>(nosLvl) * 0.25;
        let topSpeedCap: Float = 58.0 + Cast<Float>(engLvl) * 6.0 - Cast<Float>(tAero) * 1.2;
        let driftCarryMult: Float = (1.0 + Cast<Float>(trnLvl) * 0.15) * (1.0 + Cast<Float>(tDrift) * 0.08);
        let driftSlipCeiling: Float = 62.0 + Cast<Float>(tDrift) * 2.0;
        let driftStabMult: Float = 1.0 - Cast<Float>(tDrift) * 0.05;
        let gripMult: Float = 1.0 + Cast<Float>(susLvl) * 0.18 + Cast<Float>(brkLvl) * 0.06;
        let aeroDownforceMult: Float = 1.0 + Cast<Float>(tAero) * 0.10;
        let gripLatMult: Float = (1.0 + Cast<Float>(tAero) * 0.06) * (1.0 - Cast<Float>(tDrift) * 0.05);
        let nosPowerMult: Float = 1.0 + Cast<Float>(tNos) * 0.07;
        let nosDrainMult: Float = 1.0 + Cast<Float>(tNos) * 0.08;

        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        let grounded: Bool = !veh.IsInAir() && !veh.IsFlippedOver() && (!IsDefined(ps) || !ps.GetIsSubmerged());
        let vel: Vector4 = veh.GetLinearVelocity();
        let speed: Float = Vector4.Length2D(vel);
        this.m_currentVehicleSpeed = speed;
        let fwd: Vector4 = veh.GetWorldForward();
        let right: Vector4 = veh.GetWorldRight();

        let vFwd: Float = vel.X * fwd.X + vel.Y * fwd.Y;
        let vRight: Float = vel.X * right.X + vel.Y * right.Y;
        let slipRad: Float = AtanF(vRight, MaxF(AbsF(vFwd), 0.1));
        let absSlipDeg: Float = AbsF(Rad2Deg(slipRad));
        this.m_driftAngleDeg = absSlipDeg;

        let driftMode: Bool = IsDefined(stateSys) && stateSys.IsDriftMode();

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
                    let gripVec: Vector4;
                    gripVec.X = right.X * latDampDv;
                    gripVec.Y = right.Y * latDampDv;
                    gripVec.Z = -downforceDv;
                    gripVec.W = 0.0;
                    this.ApplyVehicleDeltaV(veh, gripVec);
                }
            }

            // Nitrous boost (mass-normalized 8.5..16.6 m/s^2 surge scaled by Nitrous, Engine/Turbo & ECU Nitrous Balance)
            if this.m_nitrousActiveTimer > 0.0 && this.m_nitrousCharge > 0.0 {
                this.m_nitrousActiveTimer = MaxF(0.0, this.m_nitrousActiveTimer - dt);
                this.m_nitrousCharge = MaxF(0.0, this.m_nitrousCharge - (dt * 28.0 * nosDrainMult));
                if speed < topSpeedCap {
                    let nosAccel: Float = (8.5 + Cast<Float>(nosLvl) * 1.8 + Cast<Float>(engLvl) * 0.9) * nosPowerMult;
                    let boostDv: Float = ClampF(nosAccel * dt, 0.0, 1.2);
                    let boostVec: Vector4;
                    boostVec.X = fwd.X * boostDv;
                    boostVec.Y = fwd.Y * boostDv;
                    boostVec.Z = 0.0;
                    boostVec.W = 0.0;
                    this.ApplyVehicleDeltaV(veh, boostVec);
                }
            }
        }

        // Carbon Drift Scoring & Nitrous Recharge
        if grounded && speed > 10.0 && absSlipDeg >= 15.0 && absSlipDeg <= 72.0 {
            this.m_isDrifting = true;
            this.m_driftSettleTimer = 0.0;
            let sinBeta: Float = SinF(AbsF(slipRad));
            let pts: Float = speed * sinBeta * 22.0 * this.m_driftMultiplier * dt;
            this.m_activeDriftScore += pts;
            this.m_driftMultiplier = ClampF(this.m_driftMultiplier + (dt * 0.65), 1.0, 10.0);
            this.m_nitrousCharge = ClampF(this.m_nitrousCharge + (dt * 9.0 * nosRegenMult), 0.0, maxNos);
        } else {
            if speed > 28.0 && grounded {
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
            let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(this.GetGameInstance());
            let blSys: ref<Edgerunners2079BlacklistSystem> = Edgerunners2079BlacklistSystem.Get(this.GetGameInstance());
            let bustedProg: Float = IsDefined(lossSys) ? lossSys.GetBustedProgress() : 0.0;
            let raceStatus: String = IsDefined(blSys) ? blSys.GetHudStatusLine() : "";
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
        }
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
    if IsDefined(veh) && veh.IsPlayerDriver() {
        let driftSys: ref<Edgerunners2079DriftPhysicsSystem> = Edgerunners2079DriftPhysicsSystem.Get(veh.GetGame());
        if IsDefined(driftSys) {
            driftSys.EnsureTickLoopStarted();
        }
        let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(veh.GetGame());
        if IsDefined(garageSys) {
            garageSys.ApplyPersistedSlotCustomizations(veh);
        }
    }
    return ret;
}
