module Edgerunners2079

import Audioware.AudioSettingsExt
import Audioware.DynamicEmitterEvent
import Audioware.LinearTween
import Audioware.Tween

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
    private let m_cachedSpinnerStyle: Int32;
    private let m_cachedAnySpinner: Bool;
    private let m_cachedDriftMode: Bool;
    private let m_cachedChaseCamOn: Bool;
    private let m_cachedUnlimitedNos: Bool;
    private let m_cachedIsKnobby: Bool;
    private let m_cachedFrontKnobby: Bool;
    private let m_cachedRearKnobby: Bool;
    private let m_knobbyAsphaltActive: Bool;
    private let m_knobbyAsphaltImpulseCount: Int32;
    private let m_ecuHintAccum: Float;

    // Erratic dollar-store Xmas lights flicker + 3-segment kinematic whipping tail state
    private let m_xmasRng: Int32;
    private let m_xmasPhaseBOn: Bool;
    private let m_xmasFlickerTimer: Float;
    private let m_xmasBrownoutTimer: Float;
    private let m_xmasSurgeTimer: Float;
    private let m_xmasFlickerToggleCount: Int32;
    private let m_xmasTailPitch1: Float;
    private let m_xmasTailPitch2: Float;
    private let m_xmasTailPitch3: Float;
    private let m_xmasTailPitchVel1: Float;
    private let m_xmasTailPitchVel2: Float;
    private let m_xmasTailPitchVel3: Float;
    private let m_xmasTailRoll1: Float;
    private let m_xmasTailRoll2: Float;
    private let m_xmasTailRoll3: Float;
    private let m_xmasTailRollVel1: Float;
    private let m_xmasTailRollVel2: Float;
    private let m_xmasTailRollVel3: Float;
    private let m_xmasTailTipPitchDeg: Float;
    private let m_activeDoubleWingZ: Float;
    private let m_xmasPrevSpeed: Float;
    private let m_xmasTailVehId: EntityID;
    private let m_xmasTailComp1: wref<IPlacedComponent>;
    private let m_xmasTailComp2: wref<IPlacedComponent>;
    private let m_xmasTailComp3: wref<IPlacedComponent>;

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
    private let m_nosPhysicalKeyDown: Bool;
    private let m_nosWheelieConsumedForPress: Bool;
    private let m_nosWheelieTriggerCount: Int32;
    private let m_accelHeld: Bool;
    private let m_brakeHeld: Bool;
    private let m_handbrakeHeld: Bool;
    private let m_prevVFwd: Float;
    private let m_testBurnoutOverride: Bool;
    private let m_streetSys: wref<Edgerunners2079StreetRaceSystem>;
    private let m_nosExhaustVehicle: wref<VehicleObject>;
    private let m_nosPurgeVehicle: wref<VehicleObject>;
    private let m_nosPurgeTimer: Float;
    private let m_nosPurgeCount: Int32;
    private let m_nosWheelieActive: Bool;
    private let m_nosWheelieSettling: Bool;
    private let m_nosWheelieSettleTouchedDown: Bool;
    private let m_nosWheelieSettleHitGround: Bool;
    private let m_nosWheelieSavedAirControl: Bool;
    private let m_nosWheelieAirControlDisabled: Bool;
    private let m_nosWheelieSettleElapsed: Float;
    private let m_nosWheelieLatchedThisBurn: Bool;
    private let m_nosWheelieVehicle: wref<VehicleObject>;
    private let m_nosWheelieImpulseCount: Int32;
    private let m_nosWheeliePitchDeg: Float;
    private let m_nosWheeliePitch0: Float;
    private let m_nosWheelieRelPitchDeg: Float;
    private let m_prevWheeliePitchDeg: Float;
    private let m_nosWheeliePitchRate: Float;
    private let m_nosWheelieCmdPitchDeg: Float;
    private let m_nosWheelieCmdPitchRate: Float;
    private let m_nosWheelieTrimDv: Float;
    private let m_nosWheelieLastHoldAcc: Float;
    private let m_nosWheelieSettleBaseAcc: Float;
    private let m_nosWheelieLastAppliedAcc: Float;
    private let m_nosWheelieLastCeilScale: Float;
    private let m_nosWheelieClimbed6: Bool;
    private let m_nosWheelieAirTicks: Int32;
    private let m_nosWheelieLastStanceFrontZ: Float;
    private let m_nosWheelieLastStanceRearZ: Float;
    private let m_nosWheelieVisualPitchDeg: Float;
    private let m_nosWheelieVisualPitchVel: Float;
    private let m_nosWheelieHoldElapsed: Float;
    private let m_nosWheelieRearAxleY: Float;
    private let m_nosWheelieRearAxleZ: Float;
    private let m_nosWheelieHalfWbM: Float;
    private let m_nosWheelieLastAppliedPitchDeg: Float;
    private let m_nosWheelieHasLockHeading: Bool;
    private let m_nosWheelieLockFwdX: Float;
    private let m_nosWheelieLockFwdY: Float;
    private let m_nosWheelieLockRightX: Float;
    private let m_nosWheelieLockRightY: Float;
    private let m_nosWheeliePrevErrRight: Float;
    private let m_nosWheelieYawErrDeg: Float;
    private let m_nosWheelieTestMode: Bool;
    private let m_testThrottleOverride: Bool;
    private let m_wheelieSpeed: Float;
    // Calibrated wheelie controller gains (overridable in warm GITL sweep via SetWheelieTuneForTest / SetWheelieRigTuneForTest)
    private let m_whKp: Float;
    private let m_whKd: Float;
    private let m_whKi: Float;
    private let m_whKFF: Float;
    private let m_whRiseRate: Float;
    private let m_whSettleRate: Float;
    private let m_whMaxUpDv: Float;
    private let m_whTailMul: Float;
    private let m_whSettleKp: Float;
    private let m_whSettleKd: Float;
    private let m_whSettleBaseMul: Float;
    private let m_whSettleFloorMul: Float;
    private let m_whSettleTrackRate: Float;
    private let m_whLeadMul: Float;
    private let m_whImpRadius: Float;
    private let m_whConstAccForTest: Float;
    private let m_whKz: Float;
    private let m_whDisableAirControl: Bool;
    private let m_whPlantIdTheta: Float;
    private let m_whPlantIdHeave: Float;
    private let m_whTaperStartMph: Float;
    private let m_whCutoffMph: Float;
    private let m_whHoldFloorMul: Float;
    private let m_whFwdBoostMul: Float;
    private let m_whFrontLiftGain: Float;
    private let m_whRearPlantGain: Float;
    private let m_whBumperClearM: Float;
    private let m_whYawKp: Float;
    private let m_whYawKd: Float;
    private let m_whYawLatGain: Float;
    // Tunable exponential wheelie launch curve (0..1.0s slow-start -> 20 deg, ~0.25s drop -> 15 deg, 30..60 mph -> 6 deg)
    private let m_whLaunchRiseSec: Float;
    private let m_whLaunchExpK: Float;
    private let m_whLaunchPeakDeg: Float;
    private let m_whLaunchDropSec: Float;
    private let m_whHoldBaseDeg: Float;
    private let m_whTaperEndDeg: Float;

    // Audioware 1.12.3 3D spatial NOS boost & purge audio state (emitter tag: Edgerunners2079Nos)
    private let m_nosAudioBoostVeh: wref<VehicleObject>;
    private let m_nosAudioBoostEid: EntityID;
    private let m_nosAudioBoostHandle: ref<DynamicEmitterEvent>;
    private let m_nosAudioBoostActive: Bool;
    private let m_nosAudioPurgeVeh: wref<VehicleObject>;
    private let m_nosAudioPurgeEid: EntityID;
    private let m_nosAudioPurgeHandle: ref<DynamicEmitterEvent>;
    private let m_nosAudioBoostStartCount: Int32;
    private let m_nosAudioBoostStopCount: Int32;
    private let m_nosAudioPurgeStartCount: Int32;
    private let m_nosAudioPurgeStopCount: Int32;
    private let m_nosAudioFailsafeStopCount: Int32;

    // Kinematic wheelie rear-bumper sparks state (derived strictly from m_nosWheelieVisualPitchDeg + overhang geometry)
    private let m_nosSparkVeh: wref<VehicleObject>;
    private let m_nosSparkActive: Bool;
    private let m_nosSparkPulseAccum: Float;
    private let m_nosSparkPulseCount: Int32;
    private let m_nosSparkSideToggle: Bool;
    private let m_nosSparkLastClearM: Float;
    private let m_nosSparkLastOverhangM: Float;
    private let m_nosExhaustSparkLit: Bool;

    public static func GetEcuProximityRadius() -> Float {
        return 4.0;
    }

    public static func GetEcuAutoCloseRadius() -> Float {
        return 15.0;
    }

    public func GetEcuProximityRadiusForTest() -> Float {
        return Edgerunners2079DriftPhysicsSystem.GetEcuProximityRadius();
    }

    public func GetEcuAutoCloseRadiusForTest() -> Float {
        return Edgerunners2079DriftPhysicsSystem.GetEcuAutoCloseRadius();
    }

    // Cyberware-gated driving slow-mo & anime Edgerunners S1 barrier/car hop state (un-dilated GetEngineTime)
    private let m_lastEngineTime: Float;
    private let m_testCyberwareOverride: Int32;
    private let m_driveSlowMoActive: Bool;
    private let m_driveSlowMoIsSpike: Bool;
    private let m_driveSlowMoEndEng: Float;
    private let m_driveSlowMoCooldownUntilEng: Float;

    private let m_steerInput: Float;
    private let m_testSteerActive: Bool;
    private let m_testSteerVal: Float;
    private let m_hopSteerHoldReal: Float;
    private let m_hopSteerSign: Int32;
    private let m_hopCooldownUntilEng: Float;
    private let m_hopBannerUntilEng: Float;
    private let m_hopAirActive: Bool;
    private let m_hopAirVehicle: wref<VehicleObject>;
    private let m_hopAirStartEng: Float;
    private let m_hopAirElapsedReal: Float;
    private let m_hopLeftGround: Bool;
    private let m_hopPeakZ: Float;
    private let m_hopStartPos: Vector4;
    private let m_hopSideDir: Vector4;
    private let m_hopFwdVec: Vector4;
    private let m_hopStartYaw: Float;
    private let m_hopSideSign: Float;
    private let m_hopPeakHeight: Float;
    private let m_hopLatDist: Float;
    private let m_hopFwdDist: Float;
    private let m_hopTargetLandZ: Float;
    private let m_hopArcDurReal: Float;
    private let m_hopLaunchSpeed: Float;
    private let m_barrierHopCount: Int32;
    private let m_lastHopPeakZ: Float;
    private let m_lastHopWasVehicle: Bool;
    private let m_lastHopDebug: String;

    public static func Get(gi: GameInstance) -> ref<Edgerunners2079DriftPhysicsSystem> {
        return GameInstance.GetScriptableSystemsContainer(gi).Get(n"Edgerunners2079.Edgerunners2079DriftPhysicsSystem") as Edgerunners2079DriftPhysicsSystem;
    }

    public static func NosEmitterTag() -> CName {
        return n"Edgerunners2079Nos";
    }

    public func OnAttach() -> Void {
        this.m_driftMultiplier = 1.0;
        this.m_nitrousCharge = 50.0;
        this.m_cachedStateRev = -1;
        this.m_cachedSlot = -1;
        this.m_cachedMass = 1200.0;
        this.m_cachedChaseCamOn = false;
        this.m_cachedUnlimitedNos = true;
        this.m_nosPhysicalKeyDown = false;
        this.m_nosWheelieConsumedForPress = false;
        this.m_nosWheelieTriggerCount = 0;
        this.m_lastManualCamInputTime = -999.0;
        this.m_inverseCamHeld = false;
        this.m_lastChaseCamSoftResetTime = -999.0;
        this.m_chaseCamSoftResetCount = 0;
        this.m_hasPrevVehFwd = false;
        this.m_lastEngineTime = 0.0;
        this.m_testCyberwareOverride = 0;
        this.m_driveSlowMoActive = false;
        this.m_driveSlowMoIsSpike = false;
        this.m_driveSlowMoEndEng = -999.0;
        this.m_driveSlowMoCooldownUntilEng = -999.0;
        this.m_steerInput = 0.0;
        this.m_testSteerActive = false;
        this.m_testSteerVal = 0.0;
        this.m_hopSteerHoldReal = 0.0;
        this.m_hopSteerSign = 0;
        this.m_hopCooldownUntilEng = -999.0;
        this.m_hopBannerUntilEng = -999.0;
        this.m_hopAirActive = false;
        this.m_hopAirVehicle = null;
        this.m_hopAirStartEng = 0.0;
        this.m_hopAirElapsedReal = 0.0;
        this.m_hopLeftGround = false;
        this.m_hopPeakZ = 0.0;
        this.m_barrierHopCount = 0;
        this.m_lastHopPeakZ = 0.0;
        this.m_lastHopWasVehicle = false;
        this.m_lastHopDebug = "";
        this.ResetWheelieTuneDefaults();
        this.CacheSiblingSystems();
    }

    private func ResetWheelieTuneDefaults() -> Void {
        // Kinematic deformation_rig + wheel_data NOS wheelstand defaults:
        // Zero vertical PhysX impulse fighting -> full 4-wheel traction, zero roll/bounce/curb-vault.
        // Slow-start exponential launch 0 -> 20.0 deg over first 1.0s, quick drop (~0.25s) to 15.0 deg hold,
        // gradual vanilla HUD MPH speed taper 15.0 -> 6.0 deg across 30..60 HUD mph,
        // then abrupt gravity drop at >= 60 HUD mph cutoff or NOS off
        // (~0.22..0.45s fall + crisp front-shock compression squat -> clean damped settle).
        this.m_whKp = 0.85;
        this.m_whKd = 0.22;
        this.m_whKi = 1.60;
        this.m_whKFF = 18.0;
        this.m_whRiseRate = 22.0;
        this.m_whSettleRate = 145.0;
        this.m_whMaxUpDv = 29.0;
        this.m_whTailMul = -0.95;
        this.m_whSettleKp = 2.2;
        this.m_whSettleKd = 2.20;
        this.m_whSettleBaseMul = 0.50;
        this.m_whSettleFloorMul = 0.0;
        this.m_whSettleTrackRate = 0.0;
        this.m_whLeadMul = 0.0;
        this.m_whImpRadius = 0.50;
        this.m_whConstAccForTest = -1.0;
        this.m_whKz = 4.0;
        this.m_whDisableAirControl = false;
        this.m_whPlantIdTheta = -999.0;
        this.m_whPlantIdHeave = 0.0;
        this.m_whTaperStartMph = 30.0;
        this.m_whCutoffMph = 60.0;
        this.m_whHoldFloorMul = 0.96;
        this.m_whFwdBoostMul = 0.95;
        this.m_whFrontLiftGain = 0.0;
        this.m_whRearPlantGain = 1.0;
        this.m_whBumperClearM = 0.020;
        this.m_whYawKp = 52.0;
        this.m_whYawKd = 9.5;
        this.m_whYawLatGain = 10.0;
        this.m_whLaunchRiseSec = 1.0;
        this.m_whLaunchExpK = 2.8;
        this.m_whLaunchPeakDeg = 20.0;
        this.m_whLaunchDropSec = 0.25;
        this.m_whHoldBaseDeg = 15.0;
        this.m_whTaperEndDeg = 6.0;
    }

    public func SetWheelieLaunchCurveForTest(
        riseSec: Float,
        expK: Float,
        peakDeg: Float,
        dropSec: Float,
        holdDeg: Float,
        taperEndDeg: Float
    ) -> Void {
        this.m_whLaunchRiseSec = ClampF(riseSec, 0.20, 2.50);
        this.m_whLaunchExpK = ClampF(expK, 0.25, 8.0);
        this.m_whLaunchPeakDeg = ClampF(peakDeg, 10.0, 22.0);
        this.m_whLaunchDropSec = ClampF(dropSec, 0.08, 1.20);
        this.m_whHoldBaseDeg = ClampF(holdDeg, 6.0, 20.0);
        this.m_whTaperEndDeg = ClampF(taperEndDeg, 2.0, this.m_whHoldBaseDeg);
    }

    public func GetWheelieTargetDegForTest(hudMph: Float) -> Float {
        return this.ComputeWheelieTargetDeg(hudMph);
    }

    public func SetWheelieYawLockForTest(kp: Float, kd: Float, latGain: Float) -> Void {
        this.m_whYawKp = ClampF(kp, 0.0, 140.0);
        this.m_whYawKd = ClampF(kd, 0.0, 28.0);
        this.m_whYawLatGain = ClampF(latGain, 0.0, 24.0);
    }

    public func SetWheelieEnvelopeForTest(taperStartMph: Float, cutoffMph: Float, holdFloorMul: Float, fwdBoostMul: Float) -> Void {
        this.m_whCutoffMph = ClampF(cutoffMph, 30.0, 120.0);
        this.m_whTaperStartMph = ClampF(taperStartMph, 15.0, this.m_whCutoffMph - 2.0);
        this.m_whHoldFloorMul = ClampF(holdFloorMul, 0.0, 1.05);
        this.m_whFwdBoostMul = ClampF(fwdBoostMul, 0.0, 1.0);
    }

    public func SetWheelieRigTuneForTest(frontLiftGain: Float, rearPlantGain: Float, bumperClearM: Float) -> Void {
        this.m_whFrontLiftGain = ClampF(frontLiftGain, -1.5, 1.5);
        this.m_whRearPlantGain = ClampF(rearPlantGain, 0.0, 2.0);
        this.m_whBumperClearM = ClampF(bumperClearM, 0.0, 0.15);
    }

    public func SetWheelieTuneForTest(kp: Float, kd: Float, ki: Float, kFF: Float, riseRate: Float, settleRate: Float, maxUpDv: Float) -> Void {
        this.m_whKp = ClampF(kp, 0.10, 4.0);
        this.m_whKd = ClampF(kd, 0.02, 1.50);
        this.m_whKi = ClampF(ki, 0.0, 2.50);
        this.m_whKFF = ClampF(kFF, 1.0, 24.0);
        this.m_whRiseRate = ClampF(riseRate, 6.0, 60.0);
        this.m_whSettleRate = ClampF(settleRate, 1.5, 240.0);
        this.m_whMaxUpDv = ClampF(maxUpDv, 3.0, 48.0);
    }

    public func SetWheelieSettleTuneForTest(
        settleKp: Float,
        settleKd: Float,
        settleBaseMul: Float,
        settleRate: Float,
        settleFloorMul: Float,
        settleTrackRate: Float
    ) -> Void {
        this.m_whSettleKp = ClampF(settleKp, 0.5, 9.0);
        this.m_whSettleKd = ClampF(settleKd, 0.3, 4.0);
        this.m_whSettleBaseMul = ClampF(settleBaseMul, 0.50, 2.50);
        this.m_whSettleRate = ClampF(settleRate, 1.5, 240.0);
        this.m_whSettleFloorMul = ClampF(settleFloorMul, 0.0, 0.95);
        this.m_whSettleTrackRate = ClampF(settleTrackRate, 0.0, 16.0);
    }

    public func SetWheelieTailMulForTest(tailMul: Float) -> Void {
        this.m_whTailMul = ClampF(tailMul, -1.25, 0.0);
    }

    public func SetWheelieImpulseGeomForTest(leadMul: Float, radius: Float, constAccOverride: Float) -> Void {
        this.m_whLeadMul = ClampF(leadMul, 0.0, 3.0);
        this.m_whImpRadius = ClampF(radius, 0.25, 4.0);
        this.m_whConstAccForTest = constAccOverride;
    }

    public func SetWheelieHeaveGainForTest(kz: Float) -> Void {
        this.m_whKz = ClampF(kz, 0.0, 12.0);
    }

    public func SetWheelieAirControlForTest(disableAirControl: Bool) -> Void {
        this.m_whDisableAirControl = disableAirControl;
    }

    public func SetWheeliePlantIdForTest(aTheta: Float, aHeave: Float) -> Void {
        this.m_whPlantIdTheta = aTheta;
        this.m_whPlantIdHeave = ClampF(aHeave, -10.0, 10.0);
    }

    private func ApplyWheelieAirControlOverride(veh: ref<VehicleObject>) -> Void {
        if !IsDefined(veh) || !veh.IsAttached() || !this.m_whDisableAirControl {
            return;
        }
        if !this.m_nosWheelieAirControlDisabled {
            this.m_nosWheelieSavedAirControl = veh.IsAirControlEnabled();
            this.m_nosWheelieAirControlDisabled = true;
        }
        if veh.IsAirControlEnabled() {
            veh.EnableAirControl(false);
        }
    }

    private func RestoreWheelieAirControl(veh: ref<VehicleObject>) -> Void {
        if this.m_nosWheelieAirControlDisabled {
            if IsDefined(veh) && veh.IsAttached() {
                veh.EnableAirControl(this.m_nosWheelieSavedAirControl);
            }
            this.m_nosWheelieAirControlDisabled = false;
        }
    }

    public func ResetWheelieTuneForTest() -> Void {
        this.ResetWheelieTuneDefaults();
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

    public func GetLiveXmasPhaseBOn() -> Bool {
        return this.m_xmasPhaseBOn;
    }

    private func ResetXmasTailState() -> Void {
        let zeroId: EntityID;
        this.m_xmasTailVehId = zeroId;
        this.m_xmasTailComp1 = null;
        this.m_xmasTailComp2 = null;
        this.m_xmasTailComp3 = null;
        this.m_xmasTailPitch1 = 4.0;
        this.m_xmasTailPitch2 = 4.0;
        this.m_xmasTailPitch3 = 4.0;
        this.m_xmasTailPitchVel1 = 0.0;
        this.m_xmasTailPitchVel2 = 0.0;
        this.m_xmasTailPitchVel3 = 0.0;
        this.m_xmasTailRoll1 = 0.0;
        this.m_xmasTailRoll2 = 0.0;
        this.m_xmasTailRoll3 = 0.0;
        this.m_xmasTailRollVel1 = 0.0;
        this.m_xmasTailRollVel2 = 0.0;
        this.m_xmasTailRollVel3 = 0.0;
        this.m_xmasPrevSpeed = 0.0;
    }

    private func InvalidateVehicleCache() -> Void {
        let zeroId: EntityID;
        this.m_cachedVehId = zeroId;
        this.m_cachedIsKnobby = false;
        this.m_knobbyAsphaltActive = false;
        this.m_cachedStateRev = -1;
        this.m_cachedSlot = -1;
        this.ResetXmasTailState();
    }

    public func OnRestored(saveVersion: Int32, gameVersion: Int32) -> Void {
        let gi: GameInstance = this.GetGameInstance();
        this.StopTickLoop();
        this.StopDriveSlowMo(gi, GetPlayer(gi), false);
        this.UnregisterDrivingInput();
        this.StopNosPurge();
        this.StopWheelieSparks();
        this.ClearNosAudioTeardownSafe();
        this.SetNosExhaustLightState(null, false);
        this.InvalidateVehicleCache();
        this.CacheSiblingSystems();
        this.m_activeDriftScore = 0.0;
        this.m_driftMultiplier = 1.0;
        this.m_driftAngleDeg = 0.0;
        this.m_isDrifting = false;
        this.m_nitrousActiveTimer = 0.0;
        this.m_nosButtonHeld = false;
        this.m_nosPhysicalKeyDown = false;
        this.m_nosWheelieConsumedForPress = false;
        this.m_nosWheelieTriggerCount = 0;
        this.m_accelHeld = false;
        this.m_brakeHeld = false;
        this.m_handbrakeHeld = false;
        this.m_testThrottleOverride = false;
        this.m_prevVFwd = 0.0;
        this.m_nosPurgeCount = 0;
        this.m_nosWheelieActive = false;
        this.m_nosWheelieSettling = false;
        this.m_nosWheelieSettleTouchedDown = false;
        this.m_nosWheelieSettleHitGround = false;
        this.m_nosWheelieAirControlDisabled = false;
        this.m_nosWheelieSavedAirControl = true;
        this.m_nosWheelieSettleElapsed = 0.0;
        this.m_nosWheelieLatchedThisBurn = false;
        this.m_nosWheelieVehicle = null;
        this.m_nosWheeliePitchDeg = 0.0;
        this.m_nosWheeliePitch0 = 0.0;
        this.m_nosWheelieRelPitchDeg = 0.0;
        this.m_prevWheeliePitchDeg = 0.0;
        this.m_nosWheeliePitchRate = 0.0;
        this.m_nosWheelieCmdPitchDeg = 0.0;
        this.m_nosWheelieCmdPitchRate = 0.0;
        this.m_nosWheelieTrimDv = 0.0;
        this.m_nosWheelieLastHoldAcc = 0.0;
        this.m_nosWheelieSettleBaseAcc = 0.0;
        this.m_nosWheelieLastAppliedAcc = 0.0;
        this.m_nosWheelieLastCeilScale = 1.0;
        this.m_nosWheelieClimbed6 = false;
        this.m_nosWheelieAirTicks = 0;
        this.m_nosWheelieLastStanceFrontZ = 0.0;
        this.m_nosWheelieLastStanceRearZ = 0.0;
        this.m_nosWheelieVisualPitchDeg = 0.0;
        this.m_nosWheelieVisualPitchVel = 0.0;
        this.m_nosWheelieHoldElapsed = 0.0;
        this.m_nosWheelieRearAxleY = 0.0;
        this.m_nosWheelieRearAxleZ = 0.0;
        this.m_nosWheelieHalfWbM = 1.35;
        this.m_nosWheelieLastAppliedPitchDeg = 0.0;
        this.m_nosWheelieHasLockHeading = false;
        this.m_nosWheeliePrevErrRight = 0.0;
        this.m_nosWheelieYawErrDeg = 0.0;
        this.m_nosWheelieTestMode = false;
        this.m_wheelieSpeed = 0.0;
        this.m_nosWheelieImpulseCount = 0;
        this.ResetWheelieTuneDefaults();
        this.m_lastManualCamInputTime = -999.0;
        this.m_inverseCamHeld = false;
        this.m_lastChaseCamSoftResetTime = -999.0;
        this.m_chaseCamSoftResetCount = 0;
        this.m_hasPrevVehFwd = false;
        this.m_lastEngineTime = EngineTime.ToFloat(GameInstance.GetEngineTime(gi));
        this.m_testCyberwareOverride = 0;
        this.m_driveSlowMoCooldownUntilEng = -999.0;
        this.m_steerInput = 0.0;
        this.m_testSteerActive = false;
        this.m_testSteerVal = 0.0;
        this.m_hopSteerHoldReal = 0.0;
        this.m_hopSteerSign = 0;
        this.m_hopCooldownUntilEng = -999.0;
        this.m_hopBannerUntilEng = -999.0;
        this.m_hopAirActive = false;
        this.m_hopAirVehicle = null;
        this.m_hopLeftGround = false;
        this.m_subTickAccum = 0.0;
        this.EnsureTickLoopStarted();
    }

    public func OnDetach() -> Void {
        let gi: GameInstance = this.GetGameInstance();
        this.StopTickLoop();
        this.StopDriveSlowMo(gi, GetPlayer(gi), false);
        this.ClearNosAudioTeardownSafe();
        this.m_nosSparkVeh = null;
        this.m_nosSparkActive = false;
        this.m_nosSparkPulseAccum = 0.0;
        this.m_nosExhaustSparkLit = false;
        this.m_tickCallback = null;
        this.m_inputListeningPlayer = null;
        this.m_nosExhaustVehicle = null;
        this.m_nosPurgeVehicle = null;
        this.m_nosPurgeTimer = 0.0;
        this.m_nitrousActiveTimer = 0.0;
        this.m_nosButtonHeld = false;
        this.m_nosPhysicalKeyDown = false;
        this.m_nosWheelieConsumedForPress = false;
        this.m_accelHeld = false;
        this.m_brakeHeld = false;
        this.m_handbrakeHeld = false;
        this.m_testThrottleOverride = false;
        this.m_prevVFwd = 0.0;
        this.m_nosWheelieActive = false;
        this.m_nosWheelieSettling = false;
        this.m_nosWheelieSettleTouchedDown = false;
        this.m_nosWheelieSettleHitGround = false;
        this.m_nosWheelieAirControlDisabled = false;
        this.m_nosWheelieSavedAirControl = true;
        this.m_nosWheelieSettleElapsed = 0.0;
        this.m_nosWheelieLatchedThisBurn = false;
        this.m_nosWheelieVehicle = null;
        this.m_nosWheeliePitchDeg = 0.0;
        this.m_nosWheeliePitch0 = 0.0;
        this.m_nosWheelieRelPitchDeg = 0.0;
        this.m_prevWheeliePitchDeg = 0.0;
        this.m_nosWheeliePitchRate = 0.0;
        this.m_nosWheelieCmdPitchDeg = 0.0;
        this.m_nosWheelieCmdPitchRate = 0.0;
        this.m_nosWheelieTrimDv = 0.0;
        this.m_nosWheelieLastHoldAcc = 0.0;
        this.m_nosWheelieSettleBaseAcc = 0.0;
        this.m_nosWheelieLastAppliedAcc = 0.0;
        this.m_nosWheelieLastCeilScale = 1.0;
        this.m_nosWheelieClimbed6 = false;
        this.m_nosWheelieAirTicks = 0;
        this.m_nosWheelieLastStanceFrontZ = 0.0;
        this.m_nosWheelieLastStanceRearZ = 0.0;
        this.m_nosWheelieVisualPitchDeg = 0.0;
        this.m_nosWheelieVisualPitchVel = 0.0;
        this.m_nosWheelieHoldElapsed = 0.0;
        this.m_nosWheelieRearAxleY = 0.0;
        this.m_nosWheelieRearAxleZ = 0.0;
        this.m_nosWheelieHalfWbM = 1.35;
        this.m_nosWheelieLastAppliedPitchDeg = 0.0;
        this.m_nosWheelieHasLockHeading = false;
        this.m_nosWheeliePrevErrRight = 0.0;
        this.m_nosWheelieYawErrDeg = 0.0;
        this.m_nosWheelieTestMode = false;
        this.m_wheelieSpeed = 0.0;
        this.InvalidateVehicleCache();
        this.m_inverseCamHeld = false;
        this.m_hasPrevVehFwd = false;
        this.m_steerInput = 0.0;
        this.m_testSteerActive = false;
        this.m_testSteerVal = 0.0;
        this.m_hopSteerHoldReal = 0.0;
        this.m_hopSteerSign = 0;
        this.m_hopAirActive = false;
        this.m_hopAirVehicle = null;
        this.m_hopLeftGround = false;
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
        player.RegisterInputListener(this, n"TurnX");
        player.RegisterInputListener(this, n"IconicCyberware");
        this.m_inputListeningPlayer = player;
        this.m_nosButtonHeld = false;
        this.m_nosPhysicalKeyDown = false;
        this.m_nosWheelieConsumedForPress = false;
        this.m_accelHeld = false;
        this.m_brakeHeld = false;
        this.m_handbrakeHeld = false;
        this.m_inverseCamHeld = false;
        this.m_hasPrevVehFwd = false;
        this.m_steerInput = 0.0;
        this.m_hopSteerHoldReal = 0.0;
        this.m_hopSteerSign = 0;
    }

    public func UnregisterDrivingInput() -> Void {
        let p: ref<PlayerPuppet> = this.m_inputListeningPlayer;
        if IsDefined(p) {
            p.UnregisterInputListener(this);
        }
        this.m_inputListeningPlayer = null;
        this.m_nosButtonHeld = false;
        this.m_nosPhysicalKeyDown = false;
        this.m_nosWheelieConsumedForPress = false;
        this.m_accelHeld = false;
        this.m_brakeHeld = false;
        this.m_handbrakeHeld = false;
        this.m_inverseCamHeld = false;
        this.m_hasPrevVehFwd = false;
        this.m_steerInput = 0.0;
        this.m_hopSteerHoldReal = 0.0;
        this.m_hopSteerSign = 0;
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
        let vel: Vector4 = veh.GetLinearVelocity();
        let speed: Float = Vector4.Length2D(vel);
        if speed < 1.5 {
            return this.StartNosPurgeOnVehicle(veh, false);
        }
        let unlNos: Bool = this.IsUnlimitedNosActive();
        if unlNos {
            this.m_nitrousCharge = MaxF(this.m_nitrousCharge, 100.0);
        }
        if (!unlNos && this.m_nitrousCharge < 5.0) || this.m_brakeHeld || this.m_handbrakeHeld || veh.IsFlippedOver() {
            return false;
        }
        this.StopNosPurge();
        this.m_nitrousActiveTimer = 0.0;
        this.m_nosButtonHeld = true;
        this.m_nosWheelieTestMode = false;
        this.SetNosExhaustLightState(veh, true);
        this.StartNosBoostAudio(veh);
        let launchHudMph: Float = this.GetVehicleHudSpeedMph(veh, speed);
        if !this.m_nosWheelieConsumedForPress && !this.m_nosWheelieLatchedThisBurn && speed >= 1.5 && launchHudMph < 40.0 && !veh.IsFlippedOver() && this.IsNosWheelieEligible(veh) {
            this.StartKinematicWheelie(veh, speed, false, true);
        } else {
            this.BeginNosWheelieSettle();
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
        this.m_nosWheelieLatchedThisBurn = false;
        this.m_nosWheelieTestMode = false;
        this.StopNosBoostAudio(false);
        this.BeginNosWheelieSettle();
        this.SetNosExhaustLightState(null, false);
    }

    public func SetTestThrottleForTest(active: Bool) -> Void {
        this.m_testThrottleOverride = active;
    }

    public func IsNosButtonHeld() -> Bool {
        return this.m_nosButtonHeld;
    }

    public func IsDrivingInputRegistered() -> Bool {
        return IsDefined(this.m_inputListeningPlayer);
    }

    // Coordinates gamepad VehicleHorn (X/Square) ownership with Edgerunners2079HornSystem:
    // on gamepad during active driving, VehicleHorn drives NOS/purge rather than honking.
    // On KBM (PlayerLastUsedKBM() == true), NOS uses LeanFB so VehicleHorn always belongs to horns.
    public func ShouldClaimGamepadVehicleHornForNos(player: ref<PlayerPuppet>, veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(player) || !IsDefined(veh) || !veh.IsPlayerDriver() {
            return false;
        }
        if player.PlayerLastUsedKBM() {
            return false;
        }
        let gi: GameInstance = this.GetGameInstance();
        if Cb2079QuestExemptions.IsExemptSceneForDrivingPenalty(gi, player) {
            return false;
        }
        return true;
    }

    public func SetNosHoldForTest(held: Bool) -> Bool {
        if !held {
            this.m_nosPhysicalKeyDown = false;
            this.m_nosWheelieConsumedForPress = false;
            this.ReleaseNitrousHold();
            return true;
        }
        let gi: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        let veh: ref<VehicleObject> = IsDefined(player) ? player.GetMountedVehicle() : null;
        if !IsDefined(veh) || !veh.IsPlayerDriver() {
            return false;
        }
        if this.m_nosPhysicalKeyDown {
            return true;
        }
        this.m_nosPhysicalKeyDown = true;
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
            let valA: Float = ListenerAction.GetValue(action);
            if ListenerAction.IsButtonJustPressed(action) || valA > 0.15 {
                this.m_accelHeld = true;
            } else if ListenerAction.IsButtonJustReleased(action) || valA <= 0.05 {
                this.m_accelHeld = false;
            }
            return false;
        }
        if Equals(actName, n"Decelerate") {
            let valB: Float = ListenerAction.GetValue(action);
            if ListenerAction.IsButtonJustPressed(action) || valB > 0.15 {
                this.m_brakeHeld = true;
                if this.m_nosButtonHeld || this.m_nitrousActiveTimer > 0.0 {
                    this.ReleaseNitrousHold();
                }
            } else if ListenerAction.IsButtonJustReleased(action) || valB <= 0.05 {
                this.m_brakeHeld = false;
            }
            return false;
        }
        if Equals(actName, n"Handbrake") {
            if ListenerAction.IsButtonJustPressed(action) || ListenerAction.GetValue(action) > 0.2 {
                this.m_handbrakeHeld = true;
                if this.m_nosButtonHeld || this.m_nitrousActiveTimer > 0.0 {
                    this.ReleaseNitrousHold();
                }
            } else if ListenerAction.IsButtonJustReleased(action) || ListenerAction.GetValue(action) <= 0.1 {
                this.m_handbrakeHeld = false;
            }
            return false;
        }
        if Equals(actName, n"TurnX") {
            this.m_steerInput = ClampF(ListenerAction.GetValue(action), -1.0, 1.0);
            return false;
        }
        if Equals(actName, n"IconicCyberware") {
            if ListenerAction.IsButtonJustPressed(action) {
                let giIc: GameInstance = this.GetGameInstance();
                let plIc: ref<PlayerPuppet> = GetPlayer(giIc);
                this.HandleManualDriveSlowMoPress(giIc, plIc);
            }
            return false;
        }
        if !Equals(actName, n"LeanFB") && !Equals(actName, n"VehicleHorn") {
            return false;
        }
        let gi: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        let nosActiveNow: Bool = this.m_nosButtonHeld || this.m_nitrousActiveTimer > 0.0;
        if !IsDefined(player) || Cb2079QuestExemptions.IsExemptSceneForDrivingPenalty(gi, player) {
            this.m_nosPhysicalKeyDown = false;
            this.m_nosWheelieConsumedForPress = false;
            if nosActiveNow {
                this.ReleaseNitrousHold();
            }
            return false;
        }
        let veh: ref<VehicleObject> = player.GetMountedVehicle();
        if !IsDefined(veh) || !veh.IsPlayerDriver() {
            this.m_nosPhysicalKeyDown = false;
            this.m_nosWheelieConsumedForPress = false;
            if nosActiveNow {
                this.ReleaseNitrousHold();
            }
            return false;
        }
        // Release on EITHER KBM (LeanFB) or Gamepad (VehicleHorn) regardless of last-used device so mid-burn device swaps never wedge NOS.
        // Strictly edge-triggered per physical press: m_nosWheelieConsumedForPress clears ONLY on true physical release.
        if Equals(actName, n"LeanFB") {
            let val: Float = ListenerAction.GetValue(action);
            if AbsF(val) <= 0.2 {
                this.m_nosPhysicalKeyDown = false;
                this.m_nosWheelieConsumedForPress = false;
                if nosActiveNow {
                    this.ReleaseNitrousHold();
                }
            } else if player.PlayerLastUsedKBM() && AbsF(val) > 0.5 && !this.m_nosPhysicalKeyDown {
                this.m_nosPhysicalKeyDown = true;
                if !this.m_nosButtonHeld {
                    this.EngageNitrousHold(veh);
                }
            }
        } else if Equals(actName, n"VehicleHorn") {
            if ListenerAction.IsButtonJustReleased(action) {
                this.m_nosPhysicalKeyDown = false;
                this.m_nosWheelieConsumedForPress = false;
                if nosActiveNow {
                    this.ReleaseNitrousHold();
                }
            } else if !player.PlayerLastUsedKBM() && ListenerAction.IsButtonJustPressed(action) && !this.m_nosPhysicalKeyDown {
                this.m_nosPhysicalKeyDown = true;
                if !this.m_nosButtonHeld {
                    this.EngageNitrousHold(veh);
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
        this.m_lastEngineTime = EngineTime.ToFloat(GameInstance.GetEngineTime(gi));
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
        let tickInterval: Float = (this.m_nosWheelieActive || this.m_nosWheelieSettling) ? 0.008 : 0.04;
        this.m_tickDelayId = GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(this.m_tickCallback, tickInterval, false);
    }

    public func GetActiveDriftScore() -> Int32 { return Cast<Int32>(this.m_activeDriftScore); }
    public func GetXmasTailTipPitchDeg() -> Float { return this.m_xmasTailTipPitchDeg; }
    public func GetXmasFlickerToggleCount() -> Int32 { return this.m_xmasFlickerToggleCount; }
    public func GetActiveDoubleWingZ() -> Float { return this.m_activeDoubleWingZ; }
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
    public func IsNosWheelieSettling() -> Bool { return this.m_nosWheelieSettling; }
    public func GetNosWheelieTriggerCount() -> Int32 { return this.m_nosWheelieTriggerCount; }
    public func IsNosWheelieConsumedForPress() -> Bool { return this.m_nosWheelieConsumedForPress; }
    public func GetNosWheelieImpulseCount() -> Int32 { return this.m_nosWheelieImpulseCount; }
    public func GetNosWheelieActualPitchDeg() -> Float { return this.m_nosWheeliePitchDeg; }
    public func GetNosWheelieRelPitchDeg() -> Float { return this.m_nosWheelieRelPitchDeg; }
    public func GetNosWheeliePitch0Deg() -> Float { return this.m_nosWheeliePitch0; }
    public func GetNosWheelieCmdPitchDeg() -> Float { return this.m_nosWheelieCmdPitchDeg; }
    public func GetNosWheeliePitchRate() -> Float { return this.m_nosWheeliePitchRate; }
    public func GetNosWheelieLastHoldAcc() -> Float { return this.m_nosWheelieLastHoldAcc; }
    public func GetNosWheelieSettleBaseAcc() -> Float { return this.m_nosWheelieSettleBaseAcc; }
    public func GetNosWheelieLastAppliedAcc() -> Float { return this.m_nosWheelieLastAppliedAcc; }
    public func GetNosWheelieTrimDv() -> Float { return this.m_nosWheelieTrimDv; }
    public func GetNosWheelieLastCeilScale() -> Float { return this.m_nosWheelieLastCeilScale; }
    public func GetNosWheelieAirTicks() -> Int32 { return this.m_nosWheelieAirTicks; }
    public func GetNosWheelieRearAxleY() -> Float { return this.m_nosWheelieRearAxleY; }
    public func GetNosWheelieRearAxleZ() -> Float { return this.m_nosWheelieRearAxleZ; }
    public func GetNosWheelieYawErrDeg() -> Float { return this.m_nosWheelieYawErrDeg; }
    public func GetNosWheelieHoldElapsed() -> Float { return this.m_nosWheelieHoldElapsed; }
    public func IsWheelieSparksActive() -> Bool { return this.m_nosSparkActive; }
    public func GetWheelieSparkPulseCount() -> Int32 { return this.m_nosSparkPulseCount; }
    public func GetWheelieBumperClearanceM() -> Float { return this.m_nosSparkLastClearM; }
    public func GetWheelieRearOverhangM() -> Float { return this.m_nosSparkLastOverhangM; }
    public func ResetWheelieSparkTelemetryForTest() -> Void {
        this.m_nosSparkPulseCount = 0;
        this.m_nosSparkLastClearM = 9.99;
        this.m_nosSparkLastOverhangM = 0.0;
    }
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

    // Resolve exact rig-local rear-hub pivot (yRear, zRear) once at wheelie engage while pitch == 0
    private func ResolveWheelieRearAxleLocal(veh: ref<VehicleObject>) -> Void {
        let metric: Cb2079ChassisMetric = Edgerunners2079ChassisMetrics.GetForVehicle(veh);
        let wbM: Float = MaxF(1.30, metric.wheelbaseM);
        this.m_nosWheelieHalfWbM = ClampF(wbM * 0.50, 1.0, 1.75);
        this.m_nosWheelieRearAxleY = -wbM * 0.50;
        this.m_nosWheelieRearAxleZ = 0.0;
        if !IsDefined(veh) || !veh.IsAttached() {
            return;
        }
        let rig: wref<IPlacedComponent> = veh.FindComponentByName(n"deformation_rig") as IPlacedComponent;
        let origPos: Vector4;
        let axisY: Vector4;
        let axisZ: Vector4;
        if IsDefined(rig) {
            let rigMat: Matrix = rig.GetLocalToWorld();
            origPos = Matrix.GetTranslation(rigMat);
            axisY = Matrix.GetAxisY(rigMat);
            axisZ = Matrix.GetAxisZ(rigMat);
        } else {
            origPos = veh.GetWorldPosition();
            axisY = veh.GetWorldForward();
            axisZ = veh.GetWorldUp();
        }
        let cands: array<CName>;
        ArrayPush(cands, n"wheel_01_bl_a");
        ArrayPush(cands, n"tire_01_bl_a");
        ArrayPush(cands, n"wheel_bl_01");
        ArrayPush(cands, n"wheel_bl_02");
        ArrayPush(cands, n"wheel_01_bl");
        ArrayPush(cands, n"tire_01_bl");
        ArrayPush(cands, n"cb2079_rim_1_std_bl");
        ArrayPush(cands, n"wheel_back_left");
        ArrayPush(cands, n"brake_back_left");
        let ri: Int32 = 2;
        while ri <= 8 {
            ArrayPush(cands, StringToName("cb2079_rim_" + IntToString(ri) + "_std_bl"));
            ri += 1;
        }
        let pass: Int32 = 0;
        while pass < 2 {
            let ci: Int32 = 0;
            while ci < ArraySize(cands) {
                let comp: wref<IPlacedComponent> = veh.FindComponentByName(cands[ci]) as IPlacedComponent;
                if IsDefined(comp) && (pass == 1 || comp.IsEnabled()) {
                    let cMat: Matrix = comp.GetLocalToWorld();
                    let cPos: Vector4 = Matrix.GetTranslation(cMat);
                    let dx: Float = cPos.X - origPos.X;
                    let dy: Float = cPos.Y - origPos.Y;
                    let dz: Float = cPos.Z - origPos.Z;
                    let yMeas: Float = dx * axisY.X + dy * axisY.Y + dz * axisY.Z;
                    let zMeas: Float = dx * axisZ.X + dy * axisZ.Y + dz * axisZ.Z;
                    if yMeas <= -0.25 && yMeas >= (-wbM * 1.10) && AbsF(zMeas) <= 1.50 {
                        this.m_nosWheelieRearAxleY = ClampF(yMeas, -wbM * 0.85, -wbM * 0.25);
                        this.m_nosWheelieRearAxleZ = ClampF(zMeas, -1.20, 1.20);
                        return;
                    }
                }
                ci += 1;
            }
            pass += 1;
        }
    }

    private func StartKinematicWheelie(veh: ref<VehicleObject>, speed: Float, isTestMode: Bool, consumePress: Bool) -> Void {
        let sameVehInFlight: Bool = IsDefined(this.m_nosWheelieVehicle) && Equals(this.m_nosWheelieVehicle, veh) && AbsF(this.m_nosWheelieVisualPitchDeg) > 0.01;
        if !sameVehInFlight {
            if IsDefined(this.m_nosWheelieVehicle) && !Equals(this.m_nosWheelieVehicle, veh) {
                this.StopNosWheelie();
            }
            this.ResolveWheelieRearAxleLocal(veh);
            this.m_nosWheelieVisualPitchDeg = 0.0;
            this.m_nosWheelieVisualPitchVel = 0.0;
            this.m_nosWheelieLastAppliedPitchDeg = -999.0;
        }
        let fwd: Vector4 = veh.GetWorldForward();
        let right: Vector4 = veh.GetWorldRight();
        let curPitch: Float = Rad2Deg(AsinF(ClampF(fwd.Z, -1.0, 1.0)));
        let p0: Float = ClampF(curPitch, -8.0, 8.0);
        let fLen2: Float = SqrtF(fwd.X * fwd.X + fwd.Y * fwd.Y);
        let rLen2: Float = SqrtF(right.X * right.X + right.Y * right.Y);
        if fLen2 > 0.001 && rLen2 > 0.001 {
            this.m_nosWheelieLockFwdX = fwd.X / fLen2;
            this.m_nosWheelieLockFwdY = fwd.Y / fLen2;
            this.m_nosWheelieLockRightX = right.X / rLen2;
            this.m_nosWheelieLockRightY = right.Y / rLen2;
            this.m_nosWheelieHasLockHeading = true;
        } else {
            this.m_nosWheelieHasLockHeading = false;
        }
        this.m_nosWheeliePrevErrRight = 0.0;
        this.m_nosWheelieYawErrDeg = 0.0;
        this.m_nosWheelieActive = true;
        this.m_nosWheelieSettling = false;
        this.m_nosWheelieSettleTouchedDown = false;
        this.m_nosWheelieSettleHitGround = false;
        this.m_nosWheelieSettleElapsed = 0.0;
        this.m_nosWheelieHoldElapsed = 0.0;
        this.m_nosWheelieLatchedThisBurn = true;
        if consumePress {
            this.m_nosWheelieConsumedForPress = true;
        }
        this.m_nosWheelieTriggerCount += 1;
        this.m_nosWheelieTestMode = isTestMode;
        this.m_nosWheelieVehicle = veh;
        this.m_nosWheeliePitchDeg = curPitch + this.m_nosWheelieVisualPitchDeg;
        this.m_nosWheeliePitch0 = p0;
        this.m_nosWheelieRelPitchDeg = this.m_nosWheelieVisualPitchDeg;
        this.m_prevWheeliePitchDeg = this.m_nosWheelieVisualPitchDeg;
        this.m_nosWheeliePitchRate = this.m_nosWheelieVisualPitchVel;
        this.m_nosWheelieCmdPitchDeg = this.m_nosWheelieVisualPitchDeg;
        this.m_nosWheelieCmdPitchRate = 0.0;
        this.m_nosWheelieTrimDv = 0.0;
        this.m_nosWheelieLastHoldAcc = 0.0;
        this.m_nosWheelieSettleBaseAcc = 0.0;
        this.m_nosWheelieLastAppliedAcc = 0.0;
        this.m_nosWheelieLastCeilScale = 1.0;
        this.m_nosWheelieClimbed6 = false;
        this.m_nosWheelieAirTicks = 0;
        this.m_nosWheelieLastStanceFrontZ = 0.0;
        this.m_nosWheelieLastStanceRearZ = 0.0;
        this.m_wheelieSpeed = speed;
    }

    public func BeginNosWheelieSettle() -> Void {
        let wasActive: Bool = this.m_nosWheelieActive;
        this.m_nosWheelieActive = false;
        this.m_nosWheelieTestMode = false;
        this.m_nosWheelieHasLockHeading = false;
        this.m_nosWheeliePrevErrRight = 0.0;
        this.m_nosWheelieYawErrDeg = 0.0;
        if !wasActive && !this.m_nosWheelieSettling {
            return;
        }
        let wVeh: ref<VehicleObject> = this.m_nosWheelieVehicle;
        if IsDefined(wVeh) && wVeh.IsAttached() && !wVeh.IsFlippedOver() && this.m_nosWheelieVisualPitchDeg > 0.25 {
            this.m_nosWheelieSettling = true;
            this.m_nosWheelieSettleTouchedDown = false;
            this.m_nosWheelieSettleHitGround = false;
            this.m_nosWheelieSettleElapsed = 0.0;
            this.m_nosWheelieAirTicks = 0;
            this.m_nosWheelieVisualPitchVel = MinF(this.m_nosWheelieVisualPitchVel, -12.0);
            this.m_nosWheelieCmdPitchDeg = 0.0;
            this.m_nosWheelieCmdPitchRate = this.m_nosWheelieVisualPitchVel;
            return;
        }
        this.StopNosWheelie();
    }

    public func StopNosWheelie() -> Void {
        let wVeh: ref<VehicleObject> = this.m_nosWheelieVehicle;
        this.StopWheelieSparks();
        this.RestoreWheelieAirControl(wVeh);
        this.m_nosWheelieActive = false;
        this.m_nosWheelieSettling = false;
        this.m_nosWheelieSettleTouchedDown = false;
        this.m_nosWheelieSettleHitGround = false;
        this.m_nosWheelieSettleElapsed = 0.0;
        this.m_nosWheelieHoldElapsed = 0.0;
        this.m_nosWheelieVehicle = null;
        this.m_nosWheeliePitchDeg = 0.0;
        this.m_nosWheeliePitch0 = 0.0;
        this.m_nosWheelieRelPitchDeg = 0.0;
        this.m_prevWheeliePitchDeg = 0.0;
        this.m_nosWheeliePitchRate = 0.0;
        this.m_nosWheelieCmdPitchDeg = 0.0;
        this.m_nosWheelieCmdPitchRate = 0.0;
        this.m_nosWheelieTrimDv = 0.0;
        this.m_nosWheelieLastHoldAcc = 0.0;
        this.m_nosWheelieSettleBaseAcc = 0.0;
        this.m_nosWheelieLastAppliedAcc = 0.0;
        this.m_nosWheelieLastCeilScale = 1.0;
        this.m_nosWheelieClimbed6 = false;
        this.m_nosWheelieAirTicks = 0;
        this.m_nosWheelieLastStanceFrontZ = 0.0;
        this.m_nosWheelieLastStanceRearZ = 0.0;
        this.m_nosWheelieVisualPitchDeg = 0.0;
        this.m_nosWheelieVisualPitchVel = 0.0;
        this.m_nosWheelieRearAxleY = 0.0;
        this.m_nosWheelieRearAxleZ = 0.0;
        this.m_nosWheelieHalfWbM = 1.35;
        this.m_nosWheelieLastAppliedPitchDeg = 0.0;
        this.m_nosWheelieHasLockHeading = false;
        this.m_nosWheeliePrevErrRight = 0.0;
        this.m_nosWheelieYawErrDeg = 0.0;
        this.m_nosWheelieTestMode = false;
        this.m_wheelieSpeed = 0.0;
        // Restore player's persisted camber/offset/ride-height cleanly after wheelie
        if IsDefined(wVeh) && wVeh.IsAttached() {
            let gi: GameInstance = this.GetGameInstance();
            let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(gi);
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
            if IsDefined(garageSys) && IsDefined(stateSys) {
                let slot: Int32 = stateSys.GetSlotForRecord(wVeh.GetRecordID());
                garageSys.ApplyDualStanceForVehicle(wVeh, slot);
            }
        }
    }

    public func TriggerNosWheelieForTest(veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(veh) || !veh.IsAttached() || !this.IsNosWheelieEligible(veh) {
            return false;
        }
        this.m_nitrousCharge = MaxF(this.m_nitrousCharge, 80.0);
        this.m_nitrousActiveTimer = 3.2;
        let speed: Float = Vector4.Length2D(veh.GetLinearVelocity());
        this.StartKinematicWheelie(veh, speed, true, false);
        this.EnsureTickLoopStarted();
        return true;
    }

    // Exact vanilla car_hud.script:158-171 speedometer HUD MPH formula:
    // AbsF(speedValue) * StatsDataSystem.GetValueFromCurve(n"vehicle_ui", absSpd, n"speed_to_multiplier").
    public func GetVehicleHudSpeedMph(veh: ref<VehicleObject>, speedMs: Float) -> Float {
        let absSpd: Float = AbsF(speedMs);
        if IsDefined(veh) && veh.IsPlayerDriver() {
            let curSpd: Float = AbsF(veh.GetCurrentSpeed());
            if curSpd > 0.01 {
                absSpd = curSpd;
            }
        }
        let gi: GameInstance = this.GetGameInstance();
        if IsDefined(veh) {
            gi = veh.GetGame();
        }
        let sds: ref<StatsDataSystem> = GameInstance.GetStatsDataSystem(gi);
        let mul: Float = 2.23694;
        if IsDefined(sds) {
            let curveMul: Float = sds.GetValueFromCurve(n"vehicle_ui", absSpd, n"speed_to_multiplier");
            if curveMul > 0.1 {
                mul = curveMul;
            }
        }
        return absSpd * mul;
    }

    // Speed-dependent wheelie base hold curve in vanilla HUD MPH (exponential launch 0 -> 20 -> 15 deg layers on top in ApplyWheeliePitchStep):
    // 15.0 deg hold (0..30 HUD mph) -> gradual smoothstep decay 15.0 -> 6.0 deg across 30..60 HUD mph
    // -> abrupt gravity drop at >= 60 HUD mph cutoff.
    private func ComputeWheelieTargetDeg(hudMph: Float) -> Float {
        let t1: Float = this.m_whTaperStartMph;
        let cutoff: Float = this.m_whCutoffMph;
        let holdBase: Float = this.m_whHoldBaseDeg;
        let taperEnd: Float = this.m_whTaperEndDeg;
        if hudMph <= t1 {
            return holdBase;
        }
        if hudMph < cutoff {
            let span: Float = MaxF(0.5, cutoff - t1);
            let u: Float = ClampF((hudMph - t1) / span, 0.0, 1.0);
            let s: Float = u * u * (3.0 - 2.0 * u);
            return holdBase - ((holdBase - taperEnd) * s);
        }
        return 0.0;
    }

    // Pure kinematic deformation_rig + wheel_data wheelstand step (zero vertical PhysX impulse fighting!)
    private func ApplyWheeliePitchStep(veh: ref<VehicleObject>, targetDeg: Float, dt: Float, isSettling: Bool) -> Void {
        if !IsDefined(veh) || !veh.IsAttached() {
            return;
        }
        let fwd: Vector4 = veh.GetWorldForward();
        let right: Vector4 = veh.GetWorldRight();
        let velImp: Vector4 = veh.GetLinearVelocity();
        // Cancel cleanly on severe roll so car never wheelstands while tipping onto its side
        if AbsF(right.Z) > 0.50 {
            this.StopNosWheelie();
            return;
        }
        let fLen: Float = SqrtF(fwd.X * fwd.X + fwd.Y * fwd.Y);
        let fx: Float = fLen > 0.001 ? (fwd.X / fLen) : 0.0;
        let fy: Float = fLen > 0.001 ? (fwd.Y / fLen) : 1.0;
        let rLen: Float = SqrtF(right.X * right.X + right.Y * right.Y);
        let rx: Float = rLen > 0.001 ? (right.X / rLen) : 1.0;
        let ry: Float = rLen > 0.001 ? (right.Y / rLen) : 0.0;

        let worldPitchDeg: Float = Rad2Deg(AsinF(ClampF(fwd.Z, -1.0, 1.0)));
        let curSpd: Float = Vector4.Length2D(velImp);
        this.m_wheelieSpeed = curSpd;

        // Straight-line heading / counter-yaw lock while front wheels are lifted off the asphalt:
        // TurnX stays unblocked so front wheels visibly steer left/right in mid-air while car tracks straight!
        if !isSettling && this.m_nosWheelieHasLockHeading && this.m_nosWheelieVisualPitchDeg >= 2.5 && curSpd >= 1.5 && (this.m_whYawKp > 0.001 || this.m_whYawLatGain > 0.001) {
            this.ApplyWheelieStraightLineLock(veh, fx, fy, rx, ry, velImp, dt);
        }

        // On-foot GITL showcase test fallback only (never active during settling -> preserves zero-burst contract!)
        let curHudMph: Float = this.GetVehicleHudSpeedMph(veh, curSpd);
        if !isSettling && this.m_nosWheelieTestMode && !veh.IsPlayerDriver() && curHudMph < this.m_whCutoffMph && this.m_whFwdBoostMul > 0.001 {
            let nosLaunchAccel: Float = (11.0 + Cast<Float>(this.m_cachedNos) * 1.5) * this.m_whFwdBoostMul;
            let fwdDv: Float = ClampF(nosLaunchAccel * dt, 0.0, 1.2);
            let fwdVec: Vector4;
            fwdVec.X = fx * fwdDv;
            fwdVec.Y = fy * fwdDv;
            fwdVec.Z = 0.0;
            fwdVec.W = 0.0;
            this.ApplyVehicleDeltaV(veh, fwdVec);
        }

        // Sub-stepped 2nd-order spring-damper & gravity-drop visual pitch (unconditionally stable across 15..240 FPS)
        let subSteps: Int32 = dt > 0.045 ? 4 : (dt > 0.030 ? 3 : (dt > 0.015 ? 2 : 1));
        let h: Float = dt / Cast<Float>(subSteps);
        let si: Int32 = 0;
        if isSettling {
            // Two-phase abrupt drop (NOS off or >= 72 mph cutoff):
            // 1) Angular gravity free-fall (-145 deg/s^2, ~0.22..0.45s drop) until front tires hit pavement (pitch <= 0)
            // 2) Crisp front-suspension spring-damper catch (~-1.4..-2.0 deg compression squat -> +0.2 deg rebound -> 0)
            let gravAcc: Float = ClampF(this.m_whSettleRate, 60.0, 220.0);
            let omegaL: Float = 16.5;
            let zetaL: Float = 0.56;
            let kL: Float = omegaL * omegaL;
            let cL: Float = 2.0 * zetaL * omegaL;
            this.m_nosWheelieCmdPitchDeg = 0.0;
            while si < subSteps {
                if !this.m_nosWheelieSettleHitGround {
                    this.m_nosWheelieVisualPitchVel = ClampF(this.m_nosWheelieVisualPitchVel - gravAcc * h, -66.0, 24.0);
                    this.m_nosWheelieVisualPitchDeg = ClampF(this.m_nosWheelieVisualPitchDeg + this.m_nosWheelieVisualPitchVel * h, -2.4, 21.5);
                    if this.m_nosWheelieVisualPitchDeg <= 0.0 {
                        this.m_nosWheelieSettleHitGround = true;
                        this.m_nosWheelieVisualPitchVel = ClampF(this.m_nosWheelieVisualPitchVel, -62.0, -28.0);
                    }
                } else {
                    let accL: Float = -kL * this.m_nosWheelieVisualPitchDeg - cL * this.m_nosWheelieVisualPitchVel;
                    this.m_nosWheelieVisualPitchVel = ClampF(this.m_nosWheelieVisualPitchVel + accL * h, -62.0, 36.0);
                    this.m_nosWheelieVisualPitchDeg = ClampF(this.m_nosWheelieVisualPitchDeg + this.m_nosWheelieVisualPitchVel * h, -2.4, 21.5);
                }
                si += 1;
            }
            this.m_nosWheelieCmdPitchRate = this.m_nosWheelieVisualPitchVel;
            if this.m_nosWheelieSettleHitGround && AbsF(this.m_nosWheelieVisualPitchDeg) <= 0.10 && AbsF(this.m_nosWheelieVisualPitchVel) <= 1.2 {
                this.m_nosWheelieSettleTouchedDown = true;
            }
        } else {
            // Natural slow-start exponential launch over first 1.0s (0 -> 20.0 deg),
            // followed by a quick drop (~0.25s) to the 15.0 deg hold plateau + lively torque shimmer.
            let omegaR: Float = 22.0;
            let zetaR: Float = 0.85;
            let kR: Float = omegaR * omegaR;
            let cR: Float = 2.0 * zetaR * omegaR;
            let riseSec: Float = MaxF(0.20, this.m_whLaunchRiseSec);
            let dropSec: Float = MaxF(0.08, this.m_whLaunchDropSec);
            let expK: Float = ClampF(this.m_whLaunchExpK, 0.25, 8.0);
            let expDen: Float = MaxF(0.001, PowF(2.7182818, expK) - 1.0);
            let holdBase: Float = MaxF(1.0, this.m_whHoldBaseDeg);
            let overshootSpan: Float = MaxF(0.0, this.m_whLaunchPeakDeg - holdBase);
            let peakCmd: Float = targetDeg + overshootSpan * ClampF(targetDeg / holdBase, 0.0, 1.0) + 0.90;
            while si < subSteps {
                this.m_nosWheelieHoldElapsed += h;
                let tH: Float = this.m_nosWheelieHoldElapsed;
                let envDeg: Float = targetDeg;
                if tH < riseSec {
                    let uUp: Float = ClampF(tH / riseSec, 0.0, 1.0);
                    let expU: Float = (PowF(2.7182818, expK * uUp) - 1.0) / expDen;
                    envDeg = peakCmd * expU;
                } else if tH < (riseSec + dropSec) {
                    let uDn: Float = ClampF((tH - riseSec) / dropSec, 0.0, 1.0);
                    let sDn: Float = uDn * uDn * (3.0 - 2.0 * uDn);
                    envDeg = peakCmd + (targetDeg - peakCmd) * sDn;
                }
                let shimmerFade: Float = ClampF((this.m_nosWheelieVisualPitchDeg - 6.0) / 4.0, 0.0, 1.0);
                let shimmer: Float = (0.45 * SinF(tH * 12.5) + 0.18 * SinF(tH * 21.0)) * shimmerFade;
                let cmdTgt: Float = ClampF(envDeg + shimmer, 0.0, 21.5);
                this.m_nosWheelieCmdPitchDeg = cmdTgt;
                let accR: Float = kR * (cmdTgt - this.m_nosWheelieVisualPitchDeg) - cR * this.m_nosWheelieVisualPitchVel;
                this.m_nosWheelieVisualPitchVel = ClampF(this.m_nosWheelieVisualPitchVel + accR * h, -56.0, 88.0);
                this.m_nosWheelieVisualPitchDeg = ClampF(this.m_nosWheelieVisualPitchDeg + this.m_nosWheelieVisualPitchVel * h, -2.4, 21.5);
                si += 1;
            }
            this.m_nosWheelieCmdPitchRate = 0.0;
            if this.m_nosWheelieVisualPitchDeg >= 6.0 {
                this.m_nosWheelieClimbed6 = true;
            }
        }

        this.m_nosWheelieRelPitchDeg = this.m_nosWheelieVisualPitchDeg;
        this.m_nosWheeliePitchDeg = worldPitchDeg + this.m_nosWheelieVisualPitchDeg;
        this.m_prevWheeliePitchDeg = this.m_nosWheelieVisualPitchDeg;
        this.m_nosWheeliePitchRate = this.m_nosWheelieVisualPitchVel;
        this.m_nosWheelieLastAppliedAcc = 0.0;
        this.m_nosWheelieLastCeilScale = 1.0;

        // Apply exact rear-hub pivot SE(3) to deformation_rig + wheel_data (preserving user ECU camber/offset/ride-height)
        if AbsF(this.m_nosWheelieVisualPitchDeg - this.m_nosWheelieLastAppliedPitchDeg) > 0.02 {
            this.m_nosWheelieLastAppliedPitchDeg = this.m_nosWheelieVisualPitchDeg;
            let frontDroopZ: Float = -0.045 * ClampF(this.m_nosWheelieVisualPitchDeg / 18.0, 0.0, 1.0);
            this.m_nosWheelieLastStanceFrontZ = frontDroopZ;
            this.m_nosWheelieLastStanceRearZ = 0.0;
            let gi: GameInstance = this.GetGameInstance();
            let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(gi);
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
            if IsDefined(garageSys) && IsDefined(stateSys) {
                let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
                garageSys.ApplyDualStanceForVehicleWithWheeliePitch(
                    veh, slot,
                    this.m_nosWheelieVisualPitchDeg,
                    this.m_nosWheelieRearAxleY,
                    this.m_nosWheelieRearAxleZ,
                    frontDroopZ,
                    this.m_whFrontLiftGain,
                    this.m_whRearPlantGain,
                    this.m_whBumperClearM
                );
            }
        }
        // Kinematic rear-bumper asphalt scrape sparks (strictly from m_nosWheelieVisualPitchDeg + rear overhang geometry)
        this.StepWheelieSparks(veh, curSpd, dt);
    }

    // Compute remaining rear-bumper ground clearance purely from kinematic wheelie pitch + chassis overhang geometry
    // (NEVER PhysX world pitch, which remains ~0 during kinematic deformation_rig wheelstands).
    public func ComputeWheelieBumperClearanceM(veh: ref<VehicleObject>, visualPitchDeg: Float) -> Float {
        if !IsDefined(veh) {
            return 9.99;
        }
        let metric: Cb2079ChassisMetric = Edgerunners2079ChassisMetrics.GetForVehicle(veh);
        let rearAxleAbsY: Float = AbsF(this.m_nosWheelieRearAxleY) > 0.20 ? AbsF(this.m_nosWheelieRearAxleY) : (MaxF(1.30, metric.wheelbaseM) * 0.50);
        let rearOverhangM: Float = ClampF(AbsF(metric.lipY) - rearAxleAbsY, 0.55, 2.20);
        this.m_nosSparkLastOverhangM = rearOverhangM;

        let baseClearM: Float = ClampF(MaxF(0.20, metric.rRear) * 0.78, 0.20, 0.42);
        let gi: GameInstance = this.GetGameInstance();
        let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(gi);
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if IsDefined(garageSys) && IsDefined(stateSys) {
            let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
            let rRideM: Float = Cast<Float>(garageSys.GetTuneRearRideHeight(veh, slot)) * 0.010;
            baseClearM = MaxF(0.10, baseClearM + rRideM);
        }
        let clampedPitch: Float = MaxF(0.0, visualPitchDeg);
        let dropM: Float = rearOverhangM * SinF(Deg2Rad(clampedPitch));
        return baseClearM - dropM;
    }

    private func StepWheelieSparks(veh: ref<VehicleObject>, speedMs: Float, dt: Float) -> Void {
        if !IsDefined(veh) || !veh.IsAttached() {
            this.StopWheelieSparks();
            return;
        }
        let remClearM: Float = this.ComputeWheelieBumperClearanceM(veh, this.m_nosWheelieVisualPitchDeg);
        this.m_nosSparkLastClearM = remClearM;
        let shouldSpark: Bool = this.m_nosWheelieVisualPitchDeg >= 10.5 && speedMs >= 2.0 && remClearM <= 0.055;
        if !shouldSpark {
            if this.m_nosSparkActive {
                this.StopWheelieSparks();
            }
            return;
        }
        let switchedVeh: Bool = IsDefined(this.m_nosSparkVeh) && !Equals(this.m_nosSparkVeh, veh);
        if switchedVeh {
            this.StopWheelieSparks();
        }
        this.m_nosSparkVeh = veh;
        let justStarted: Bool = !this.m_nosSparkActive;
        this.m_nosSparkActive = true;
        this.m_nosSparkPulseAccum += dt;
        // Pulse vanilla collision_back_l / collision_back_r (v_damage_hit_body_car_sparks.particle, present on 100% of vanilla .ents)
        // at ~5.5 Hz while rear bumper scrapes asphalt, paired with hot amber-orange flicker on existing cb2079_nos_light (0 extra comps).
        let pulsePeriod: Float = remClearM <= 0.0 ? 0.14 : 0.20;
        if justStarted || this.m_nosSparkPulseAccum >= pulsePeriod {
            this.m_nosSparkPulseAccum = 0.0;
            this.m_nosSparkSideToggle = !this.m_nosSparkSideToggle;
            GameObjectEffectHelper.BreakEffectLoopEvent(veh, n"collision_back_l");
            GameObjectEffectHelper.BreakEffectLoopEvent(veh, n"collision_back_r");
            if remClearM <= 0.015 {
                GameObjectEffectHelper.StartEffectEvent(veh, n"collision_back_l", false);
                GameObjectEffectHelper.StartEffectEvent(veh, n"collision_back_r", false);
            } else if this.m_nosSparkSideToggle {
                GameObjectEffectHelper.StartEffectEvent(veh, n"collision_back_l", false);
            } else {
                GameObjectEffectHelper.StartEffectEvent(veh, n"collision_back_r", false);
            }
            this.m_nosSparkPulseCount += 1;
            if !this.m_nosExhaustSparkLit {
                let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
                if IsDefined(vc) {
                    vc.Cb2079SetNosExhaustLightEx(true, true);
                    this.m_nosExhaustSparkLit = true;
                }
            }
        }
    }

    public func StopWheelieSparks() -> Void {
        let prev: ref<VehicleObject> = this.m_nosSparkVeh;
        if IsDefined(prev) && prev.IsAttached() {
            GameObjectEffectHelper.BreakEffectLoopEvent(prev, n"collision_back_l");
            GameObjectEffectHelper.BreakEffectLoopEvent(prev, n"collision_back_r");
            if this.m_nosExhaustSparkLit {
                let vc: ref<VehicleComponent> = prev.GetVehicleComponent();
                if IsDefined(vc) {
                    let keepNosLight: Bool = IsDefined(this.m_nosExhaustVehicle) && Equals(this.m_nosExhaustVehicle, prev);
                    vc.Cb2079SetNosExhaustLightEx(keepNosLight, false);
                }
            }
        }
        this.m_nosSparkVeh = null;
        this.m_nosSparkActive = false;
        this.m_nosSparkPulseAccum = 0.0;
        this.m_nosExhaustSparkLit = false;
    }

    // =========================================================================
    // Audioware 1.12.3 3D Spatial NOS Boost & Purge Audio (tag: Edgerunners2079Nos)
    // =========================================================================

    public func PrepareVehicleNosEmitter(veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(veh) || !veh.IsAttached() {
            return false;
        }
        let ext: ref<AudioSystemExt> = GameInstance.GetAudioSystemExt(this.GetGameInstance());
        if !IsDefined(ext) {
            return false;
        }
        let eid: EntityID = veh.GetEntityID();
        let tag: CName = Edgerunners2079DriftPhysicsSystem.NosEmitterTag();
        if !ext.IsRegisteredEmitter(eid, tag) {
            ext.RegisterEmitter(eid, tag);
        }
        return true;
    }

    public func IsNosEmitterRegistered(veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(veh) || !veh.IsAttached() {
            return false;
        }
        let ext: ref<AudioSystemExt> = GameInstance.GetAudioSystemExt(this.GetGameInstance());
        if !IsDefined(ext) {
            return false;
        }
        return ext.IsRegisteredEmitter(veh.GetEntityID(), Edgerunners2079DriftPhysicsSystem.NosEmitterTag());
    }

    public func GetNosClipDurationForTest(clipId: String) -> Float {
        if Equals(clipId, "") {
            return -1.0;
        }
        let ext: ref<AudioSystemExt> = GameInstance.GetAudioSystemExt(this.GetGameInstance());
        if !IsDefined(ext) {
            return -1.0;
        }
        return ext.Duration(StringToName(clipId));
    }

    private func StartNosBoostAudio(veh: ref<VehicleObject>) -> Void {
        if !IsDefined(veh) || !veh.IsAttached() {
            return;
        }
        let eid: EntityID = veh.GetEntityID();
        if this.m_nosAudioBoostActive && this.m_nosAudioBoostEid == eid && IsDefined(this.m_nosAudioBoostHandle) {
            return;
        }
        this.StopNosBoostAudio(false);
        if !this.PrepareVehicleNosEmitter(veh) {
            return;
        }
        let tag: CName = Edgerunners2079DriftPhysicsSystem.NosEmitterTag();
        let settings: ref<AudioSettingsExt> = new AudioSettingsExt();
        settings.loop = true;
        settings.fadeIn = LinearTween.Immediate(0.06);
        let ev: ref<DynamicEmitterEvent> = DynamicEmitterEvent.Create(n"cb2079_nos_boost_loop", tag, settings);
        veh.QueueEvent(ev);
        this.m_nosAudioBoostVeh = veh;
        this.m_nosAudioBoostEid = eid;
        this.m_nosAudioBoostHandle = ev;
        this.m_nosAudioBoostActive = true;
        this.m_nosAudioBoostStartCount += 1;
    }

    private func StopNosBoostAudio(countAsFailsafe: Bool) -> Void {
        let hadAny: Bool = this.m_nosAudioBoostActive || IsDefined(this.m_nosAudioBoostHandle);
        if IsDefined(this.m_nosAudioBoostHandle) {
            let twH: ref<Tween> = null;
            this.m_nosAudioBoostHandle.Stop(twH);
            this.m_nosAudioBoostHandle = null;
        }
        let prev: ref<VehicleObject> = this.m_nosAudioBoostVeh;
        if IsDefined(prev) && prev.IsAttached() {
            let ext: ref<AudioSystemExt> = GameInstance.GetAudioSystemExt(this.GetGameInstance());
            let tag: CName = Edgerunners2079DriftPhysicsSystem.NosEmitterTag();
            if IsDefined(ext) && ext.IsRegisteredEmitter(this.m_nosAudioBoostEid, tag) {
                let twE: ref<Tween> = null;
                ext.StopOnEmitter(n"cb2079_nos_boost_loop", this.m_nosAudioBoostEid, tag, twE);
            }
        }
        this.m_nosAudioBoostVeh = null;
        this.m_nosAudioBoostActive = false;
        if hadAny {
            this.m_nosAudioBoostStopCount += 1;
            if countAsFailsafe {
                this.m_nosAudioFailsafeStopCount += 1;
            }
        }
    }

    private func StartNosPurgeAudio(veh: ref<VehicleObject>) -> Void {
        if !IsDefined(veh) || !veh.IsAttached() {
            return;
        }
        this.StopNosPurgeAudio(false);
        if !this.PrepareVehicleNosEmitter(veh) {
            return;
        }
        let tag: CName = Edgerunners2079DriftPhysicsSystem.NosEmitterTag();
        let settings: ref<AudioSettingsExt> = new AudioSettingsExt();
        settings.loop = false;
        let ev: ref<DynamicEmitterEvent> = DynamicEmitterEvent.Create(n"cb2079_nos_purge", tag, settings);
        veh.QueueEvent(ev);
        this.m_nosAudioPurgeVeh = veh;
        this.m_nosAudioPurgeEid = veh.GetEntityID();
        this.m_nosAudioPurgeHandle = ev;
        this.m_nosAudioPurgeStartCount += 1;
    }

    private func StopNosPurgeAudio(countAsFailsafe: Bool) -> Void {
        let hadAny: Bool = IsDefined(this.m_nosAudioPurgeHandle);
        if IsDefined(this.m_nosAudioPurgeHandle) {
            let twH: ref<Tween> = null;
            this.m_nosAudioPurgeHandle.Stop(twH);
            this.m_nosAudioPurgeHandle = null;
        }
        let prev: ref<VehicleObject> = this.m_nosAudioPurgeVeh;
        if IsDefined(prev) && prev.IsAttached() {
            let ext: ref<AudioSystemExt> = GameInstance.GetAudioSystemExt(this.GetGameInstance());
            let tag: CName = Edgerunners2079DriftPhysicsSystem.NosEmitterTag();
            if IsDefined(ext) && ext.IsRegisteredEmitter(this.m_nosAudioPurgeEid, tag) {
                let twE: ref<Tween> = null;
                ext.StopOnEmitter(n"cb2079_nos_purge", this.m_nosAudioPurgeEid, tag, twE);
            }
        }
        this.m_nosAudioPurgeVeh = null;
        if hadAny {
            this.m_nosAudioPurgeStopCount += 1;
            if countAsFailsafe {
                this.m_nosAudioFailsafeStopCount += 1;
            }
        }
    }

    public func StopAllNosAudioForVehicle(veh: ref<VehicleObject>, countAsFailsafe: Bool) -> Void {
        if !IsDefined(veh) {
            return;
        }
        let eid: EntityID = veh.GetEntityID();
        let stoppedAny: Bool = false;
        if this.m_nosAudioBoostEid == eid && (this.m_nosAudioBoostActive || IsDefined(this.m_nosAudioBoostHandle)) {
            this.StopNosBoostAudio(false);
            stoppedAny = true;
        }
        if this.m_nosAudioPurgeEid == eid && IsDefined(this.m_nosAudioPurgeHandle) {
            this.StopNosPurgeAudio(false);
            stoppedAny = true;
        }
        let ext: ref<AudioSystemExt> = GameInstance.GetAudioSystemExt(this.GetGameInstance());
        let tag: CName = Edgerunners2079DriftPhysicsSystem.NosEmitterTag();
        if IsDefined(ext) && ext.IsRegisteredEmitter(eid, tag) {
            let twFail: ref<Tween> = null;
            ext.StopOnEmitter(n"cb2079_nos_boost_loop", eid, tag, twFail);
            ext.StopOnEmitter(n"cb2079_nos_purge", eid, tag, twFail);
        }
        if countAsFailsafe && stoppedAny {
            this.m_nosAudioFailsafeStopCount += 1;
        }
    }

    public func OnVehicleGameDetach(veh: ref<VehicleObject>) -> Void {
        if !IsDefined(veh) {
            return;
        }
        this.StopAllNosAudioForVehicle(veh, true);
        if IsDefined(this.m_nosSparkVeh) && Equals(this.m_nosSparkVeh, veh) {
            this.StopWheelieSparks();
        }
        if IsDefined(this.m_nosWheelieVehicle) && Equals(this.m_nosWheelieVehicle, veh) {
            this.StopNosWheelie();
        }
        if IsDefined(this.m_nosPurgeVehicle) && Equals(this.m_nosPurgeVehicle, veh) {
            this.StopNosPurge();
        }
    }

    private func ClearNosAudioTeardownSafe() -> Void {
        if IsDefined(this.m_nosAudioBoostHandle) {
            let twB: ref<Tween> = null;
            this.m_nosAudioBoostHandle.Stop(twB);
            this.m_nosAudioBoostHandle = null;
        }
        if IsDefined(this.m_nosAudioPurgeHandle) {
            let twP: ref<Tween> = null;
            this.m_nosAudioPurgeHandle.Stop(twP);
            this.m_nosAudioPurgeHandle = null;
        }
        this.m_nosAudioBoostVeh = null;
        this.m_nosAudioBoostActive = false;
        this.m_nosAudioPurgeVeh = null;
    }

    public func IsNosBoostAudioActive() -> Bool { return this.m_nosAudioBoostActive; }
    public func GetNosBoostAudioPosition() -> Float {
        if !IsDefined(this.m_nosAudioBoostHandle) { return -1.0; }
        return this.m_nosAudioBoostHandle.Position();
    }
    public func GetNosPurgeAudioPosition() -> Float {
        if !IsDefined(this.m_nosAudioPurgeHandle) { return -1.0; }
        return this.m_nosAudioPurgeHandle.Position();
    }
    public func GetNosAudioBoostStartCount() -> Int32 { return this.m_nosAudioBoostStartCount; }
    public func GetNosAudioBoostStopCount() -> Int32 { return this.m_nosAudioBoostStopCount; }
    public func GetNosAudioPurgeStartCount() -> Int32 { return this.m_nosAudioPurgeStartCount; }
    public func GetNosAudioPurgeStopCount() -> Int32 { return this.m_nosAudioPurgeStopCount; }
    public func GetNosAudioFailsafeStopCount() -> Int32 { return this.m_nosAudioFailsafeStopCount; }
    public func ResetNosAudioTelemetryForTest() -> Void {
        this.m_nosAudioBoostStartCount = 0;
        this.m_nosAudioBoostStopCount = 0;
        this.m_nosAudioPurgeStartCount = 0;
        this.m_nosAudioPurgeStopCount = 0;
        this.m_nosAudioFailsafeStopCount = 0;
    }

    // Counter-yaw couple + lateral velocity cancellation while front wheels are lifted in a wheelie:
    // Keeps car tracking straight even under full A/D steering while front wheels still visibly turn in mid-air.
    private func ApplyWheelieStraightLineLock(veh: ref<VehicleObject>, fx: Float, fy: Float, rx: Float, ry: Float, vel: Vector4, dt: Float) -> Void {
        let dotFwd: Float = fx * this.m_nosWheelieLockFwdX + fy * this.m_nosWheelieLockFwdY;
        // Collision safety: if knocked > 30 deg off heading by a barrier/car, re-latch to avoid fighting the impact
        if dotFwd < 0.866 {
            this.m_nosWheelieLockFwdX = fx;
            this.m_nosWheelieLockFwdY = fy;
            this.m_nosWheelieLockRightX = rx;
            this.m_nosWheelieLockRightY = ry;
            this.m_nosWheeliePrevErrRight = 0.0;
            this.m_nosWheelieYawErrDeg = 0.0;
            return;
        }
        let airWeight: Float = ClampF((this.m_nosWheelieVisualPitchDeg - 2.5) / 3.0, 0.0, 1.0);
        if airWeight <= 0.001 {
            return;
        }
        // errRight = sin(yawErr): > 0 when car turned LEFT of locked heading (needs clockwise/+curRight yaw couple)
        let errRight: Float = ClampF(this.m_nosWheelieLockFwdX * rx + this.m_nosWheelieLockFwdY * ry, -1.0, 1.0);
        let errRate: Float = ClampF((errRight - this.m_nosWheeliePrevErrRight) / MaxF(dt, 0.004), -6.0, 6.0);
        this.m_nosWheeliePrevErrRight = errRight;
        this.m_nosWheelieYawErrDeg = Rad2Deg(AsinF(errRight));

        // 1) Pure zero-net-force horizontal yaw couple at front/rear axles (pos.Z + 0.35 -> zero roll torque)
        let dvYaw: Float = ClampF((this.m_whYawKp * errRight + this.m_whYawKd * errRate) * airWeight * dt, -0.95, 0.95);
        if AbsF(dvYaw) > 0.0005 {
            let mass: Float = (veh.GetEntityID() == this.m_cachedVehId && this.m_cachedMass > 100.0)
                ? this.m_cachedMass
                : ClampF(veh.GetTotalMass(), 650.0, 2600.0);
            let impX: Float = rx * dvYaw * mass;
            let impY: Float = ry * dvYaw * mass;
            let arm: Float = ClampF(this.m_nosWheelieHalfWbM, 1.0, 1.75);
            let pos: Vector4 = veh.GetWorldPosition();
            let zCom: Float = pos.Z + 0.35;

            let pFront: Vector4;
            pFront.X = pos.X + fx * arm;
            pFront.Y = pos.Y + fy * arm;
            pFront.Z = zCom;
            pFront.W = 1.0;

            let pRear: Vector4;
            pRear.X = pos.X - fx * arm;
            pRear.Y = pos.Y - fy * arm;
            pRear.Z = zCom;
            pRear.W = 1.0;

            let impF: Vector4;
            impF.X = impX; impF.Y = impY; impF.Z = 0.0; impF.W = 0.0;
            let impR: Vector4;
            impR.X = -impX; impR.Y = -impY; impR.Z = 0.0; impR.W = 0.0;

            let evtF: ref<PhysicalImpulseEvent> = new PhysicalImpulseEvent();
            evtF.radius = 0.90;
            evtF.worldPosition = Vector4.Vector4To3(pFront);
            evtF.worldImpulse = Vector4.Vector4To3(impF);
            veh.QueueEvent(evtF);

            let evtR: ref<PhysicalImpulseEvent> = new PhysicalImpulseEvent();
            evtR.radius = 0.90;
            evtR.worldPosition = Vector4.Vector4To3(pRear);
            evtR.worldImpulse = Vector4.Vector4To3(impR);
            veh.QueueEvent(evtR);
        }

        // 2) Cancel sideways cornering drift along locked right axis while preserving 100% of forward speed
        if this.m_whYawLatGain > 0.001 {
            let vLat: Float = vel.X * this.m_nosWheelieLockRightX + vel.Y * this.m_nosWheelieLockRightY;
            let latDv: Float = ClampF(-vLat * ClampF(this.m_whYawLatGain * dt, 0.0, 0.45) * airWeight, -1.10, 1.10);
            if AbsF(latDv) > 0.0005 {
                let latVec: Vector4;
                latVec.X = this.m_nosWheelieLockRightX * latDv;
                latVec.Y = this.m_nosWheelieLockRightY * latDv;
                latVec.Z = 0.0;
                latVec.W = 0.0;
                this.ApplyVehicleDeltaV(veh, latVec);
            }
        }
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
            this.m_nosExhaustSparkLit = false;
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
        this.StopNosPurgeAudio(false);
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
        let unlNos: Bool = this.IsUnlimitedNosActive();
        if !bypassCharge {
            if this.m_nosPurgeTimer > 0.0 {
                return false;
            }
            if !unlNos && this.m_nitrousCharge < 10.0 {
                return false;
            }
        }
        this.StopNosPurge();
        if !bypassCharge && !unlNos {
            this.m_nitrousCharge = MaxF(0.0, this.m_nitrousCharge - 10.0);
        }
        this.m_nosPurgeVehicle = veh;
        this.m_nosPurgeTimer = 1.4;
        this.m_nosPurgeCount += 1;
        this.EnsureTickLoopStarted();

        GameObjectEffectHelper.StartEffectEvent(veh, n"cooler_destro_fx", false);
        GameObjectEffectHelper.StartEffectEvent(veh, n"damage_engine_stage1", false);
        this.StartNosPurgeAudio(veh);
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

    public func ApplyDriveModePresetForVehicle(veh: ref<VehicleObject>, slot: Int32, isDrift: Bool) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) {
            return false;
        }
        stateSys.SetDriftMode(isDrift);
        let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(gi);
        let driftVal: Int32 = isDrift ? 3 : -3;
        let aeroVal: Int32 = isDrift ? -1 : 2;
        if IsDefined(garageSys) {
            let targetVeh: ref<VehicleObject> = veh;
            if !IsDefined(targetVeh) {
                if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
                    targetVeh = garageSys.ResolveLiveVehicleForSlot(slot);
                } else {
                    targetVeh = garageSys.GetEcuTargetVehicle();
                    if !IsDefined(targetVeh) {
                        let pl: ref<PlayerPuppet> = GetPlayer(gi);
                        if IsDefined(pl) {
                            targetVeh = pl.GetMountedVehicle();
                        }
                    }
                }
            }
            garageSys.SetTuneHandlingSlider(targetVeh, slot, 0, driftVal);
            garageSys.SetTuneHandlingSlider(targetVeh, slot, 2, aeroVal);
        } else if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
            stateSys.SetSlotHandlingSlider(slot, 0, driftVal);
            stateSys.SetSlotHandlingSlider(slot, 2, aeroVal);
        }
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        if IsDefined(hudSys) {
            hudSys.ShowBanner(isDrift ? "HANDLING MODE: CARBON DRIFT" : "HANDLING MODE: APEX GRIP");
        }
        return isDrift;
    }

    public func ApplyDriveModePreset(slot: Int32, isDrift: Bool) -> Bool {
        return this.ApplyDriveModePresetForVehicle(null, slot, isDrift);
    }

    public func ToggleDriftMode() -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) {
            return false;
        }
        let nextMode: Bool = !stateSys.IsDriftMode();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        let veh: ref<VehicleObject> = IsDefined(player) ? player.GetMountedVehicle() : null;
        let slot: Int32 = IsDefined(veh) ? stateSys.GetSlotForRecord(veh.GetRecordID()) : stateSys.GetActivePlayerVehicleSlot();
        if !IsDefined(veh) {
            let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(gi);
            if IsDefined(garageSys) {
                let ecuVeh: ref<VehicleObject> = garageSys.GetEcuTargetVehicle();
                if IsDefined(ecuVeh) {
                    veh = ecuVeh;
                    slot = stateSys.GetSlotForRecord(ecuVeh.GetRecordID());
                }
            }
        }
        return this.ApplyDriveModePresetForVehicle(veh, slot, nextMode);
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
        let unlNosTr: Bool = this.IsUnlimitedNosActive();
        if unlNosTr {
            this.m_nitrousCharge = MaxF(this.m_nitrousCharge, 100.0);
        }
        if !unlNosTr && this.m_nitrousCharge < 20.0 {
            return false;
        }
        this.StopNosPurge();
        this.m_nitrousActiveTimer = 10.0;
        if IsDefined(veh) && veh.IsPlayerDriver() {
            this.SetNosExhaustLightState(veh, true);
            this.StartNosBoostAudio(veh);
            let launchSpeed: Float = Vector4.Length2D(veh.GetLinearVelocity());
            let launchHudMph: Float = this.GetVehicleHudSpeedMph(veh, launchSpeed);
            // Latch drag wheelstand once per press on non-FWD cars below 40 HUD mph
            if !this.m_nosWheelieConsumedForPress && !this.m_nosWheelieLatchedThisBurn && launchSpeed >= 1.5 && launchHudMph < 40.0 && !veh.IsFlippedOver() && this.IsNosWheelieEligible(veh) {
                this.StartKinematicWheelie(veh, launchSpeed, false, true);
            } else {
                this.BeginNosWheelieSettle();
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

    private func NextXmasRand01() -> Float {
        if this.m_xmasRng <= 0 {
            this.m_xmasRng = 20791;
        }
        this.m_xmasRng = (this.m_xmasRng * 1103 + 7919) % 65537;
        if this.m_xmasRng < 0 {
            this.m_xmasRng = -this.m_xmasRng;
        }
        return Cast<Float>(this.m_xmasRng) / 65537.0;
    }

    private func StepAeroXmasAndWhippingTail(
        player: ref<PlayerPuppet>,
        mountedVeh: ref<VehicleObject>,
        stateSys: ref<Edgerunners2079StateSystem>,
        garageSys: ref<Edgerunners2079GarageTuningSystem>,
        nowSim: Float,
        dt: Float
    ) -> Void {
        let targetVeh: ref<VehicleObject> = mountedVeh;
        if !IsDefined(targetVeh) {
            let cand: ref<VehicleObject> = garageSys.GetEcuTargetVehicle();
            if !IsDefined(cand) || !cand.IsAttached() {
                cand = garageSys.GetLastAttachedVehicle();
            }
            if IsDefined(cand) && cand.IsAttached() && IsDefined(player) {
                if Vector4.Distance(player.GetWorldPosition(), cand.GetWorldPosition()) <= 25.0 {
                    targetVeh = cand;
                }
            }
        }
        if !IsDefined(targetVeh) || !targetVeh.IsAttached() {
            return;
        }
        let vc: ref<VehicleComponent> = targetVeh.GetVehicleComponent();
        if !IsDefined(vc) {
            return;
        }
        this.m_activeDoubleWingZ = vc.m_cb2079ActiveDoubleWingZ;
        let slot: Int32 = IsDefined(stateSys) ? stateSys.GetSlotForRecord(targetVeh.GetRecordID()) : -1;
        let sp: Int32 = garageSys.GetTuneFrontSplitter(targetVeh, slot);
        let sl: Int32 = garageSys.GetTuneRearSpoiler(targetVeh, slot);
        let dw: Int32 = garageSys.GetTuneDoubleWingStyle(targetVeh, slot);
        let fXmasOn: Bool = sp > 0 && garageSys.GetTuneFrontSplitterXmas(targetVeh, slot);
        let rXmasOn: Bool = (sl > 0 || dw > 0) && garageSys.GetTuneRearSpoilerXmas(targetVeh, slot);
        let heroFestiveOn: Bool = vc.Cb2079HasHeroFestiveWrap() && garageSys.GetTuneEvenMoreFestive(targetVeh, slot);

        if !fXmasOn && !rXmasOn && !heroFestiveOn {
            this.m_xmasTailTipPitchDeg = 0.0;
            return;
        }

        // 1. Chaotic erratic dollar-store Xmas lights flicker + warm-multicolor local light pulse
        this.m_xmasFlickerTimer -= dt;
        if this.m_xmasBrownoutTimer > 0.0 {
            this.m_xmasBrownoutTimer = MaxF(0.0, this.m_xmasBrownoutTimer - dt);
        }
        if this.m_xmasSurgeTimer > 0.0 {
            this.m_xmasSurgeTimer = MaxF(0.0, this.m_xmasSurgeTimer - dt);
        }
        if this.m_xmasFlickerTimer <= 0.0 {
            let r1: Float = this.NextXmasRand01();
            let r2: Float = this.NextXmasRand01();
            let prevPhase: Bool = this.m_xmasPhaseBOn;
            if r1 < 0.16 {
                // Brief brownout dropout (0.15..0.55s)
                this.m_xmasBrownoutTimer = 0.15 + r2 * 0.40;
                this.m_xmasPhaseBOn = false;
                this.m_xmasFlickerTimer = this.m_xmasBrownoutTimer;
            } else if r1 < 0.34 {
                // Overdriven extra-bright surge (0.08..0.24s)
                this.m_xmasSurgeTimer = 0.08 + r2 * 0.16;
                this.m_xmasPhaseBOn = true;
                this.m_xmasFlickerTimer = this.m_xmasSurgeTimer;
            } else {
                // Stuttering 2-12 Hz irregular burst
                this.m_xmasPhaseBOn = !this.m_xmasPhaseBOn;
                this.m_xmasFlickerTimer = 0.08 + r2 * 0.36;
            }
            if NotEquals(prevPhase, this.m_xmasPhaseBOn) {
                this.m_xmasFlickerToggleCount += 1;
            }

            if !vc.m_cb2079XmasStateCached {
                vc.Cb2079ApplyAeroPartsEx(
                    sp, sl,
                    garageSys.GetTuneFrontSplitterWelded(targetVeh, slot),
                    fXmasOn,
                    garageSys.GetTuneRearSpoilerWelded(targetVeh, slot),
                    rXmasOn,
                    dw,
                    garageSys.GetTuneDoubleWingHeightCm(targetVeh, slot),
                    this.m_xmasPhaseBOn,
                    heroFestiveOn
                );
            } else {
                // Single-source-of-truth Phase B flicker across front, primary rear, 2nd stacked wing (cb2079_xmas_stack_b), AND hero body wrap (cb2079_xmas_hero_wrap_b)!
                vc.Cb2079SetXmasPhaseBState(this.m_xmasPhaseBOn);
            }

            let glowCol: Color;
            glowCol.Alpha = Cast<Uint8>(255);
            let glowInt: Float = 0.0;
            if this.m_xmasBrownoutTimer > 0.0 {
                glowInt = 0.0;
            } else if this.m_xmasSurgeTimer > 0.0 {
                glowCol.Red = Cast<Uint8>(255);
                glowCol.Green = Cast<Uint8>(238);
                glowCol.Blue = Cast<Uint8>(195);
                glowInt = 520.0;
            } else {
                let cPick: Int32 = this.m_xmasRng % 4;
                if cPick == 0 { glowCol.Red = Cast<Uint8>(255); glowCol.Green = Cast<Uint8>(65); glowCol.Blue = Cast<Uint8>(45); }
                else if cPick == 1 { glowCol.Red = Cast<Uint8>(55); glowCol.Green = Cast<Uint8>(255); glowCol.Blue = Cast<Uint8>(95); }
                else if cPick == 2 { glowCol.Red = Cast<Uint8>(75); glowCol.Green = Cast<Uint8>(155); glowCol.Blue = Cast<Uint8>(255); }
                else { glowCol.Red = Cast<Uint8>(255); glowCol.Green = Cast<Uint8>(205); glowCol.Blue = Cast<Uint8>(65); }
                glowInt = this.m_xmasPhaseBOn ? (240.0 + r2 * 140.0) : (140.0 + r2 * 60.0);
            }
            vc.Cb2079SetXmasGlowLight(glowInt > 1.0, glowCol, glowInt);
        }

        // 2. 3-Segment Kinematic Whipping Pendulum (cb2079_xmas_tail_1..3, strictly clamped [+2.0, +84.0] deg -> ZERO braking clip!)
        if !rXmasOn {
            this.m_xmasTailTipPitchDeg = 0.0;
            return;
        }
        vc.Cb2079CacheAeroBaseTransforms();
        if !vc.m_cb2079TailBaseCached {
            return;
        }
        let targetId: EntityID = targetVeh.GetEntityID();
        if NotEquals(this.m_xmasTailVehId, targetId) || !IsDefined(this.m_xmasTailComp1) {
            this.ResetXmasTailState();
            this.m_xmasTailVehId = targetId;
            this.m_xmasTailComp1 = targetVeh.FindComponentByName(n"cb2079_xmas_tail_1") as IPlacedComponent;
            this.m_xmasTailComp2 = targetVeh.FindComponentByName(n"cb2079_xmas_tail_2") as IPlacedComponent;
            this.m_xmasTailComp3 = targetVeh.FindComponentByName(n"cb2079_xmas_tail_3") as IPlacedComponent;
        }
        let vel: Vector4 = targetVeh.GetLinearVelocity();
        let fwd: Vector4 = targetVeh.GetWorldForward();
        let right: Vector4 = targetVeh.GetWorldRight();
        let vFwd: Float = Vector4.Dot(vel, fwd);
        let vRight: Float = Vector4.Dot(vel, right);
        let aFwd: Float = ClampF((vFwd - this.m_xmasPrevSpeed) / MaxF(dt, 0.01), -25.0, 40.0);
        this.m_xmasPrevSpeed = vFwd;

        let nosBoost: Float = (this.m_nosButtonHeld || this.m_nitrousActiveTimer > 0.0 || this.m_nosWheelieActive) ? 26.0 : 0.0;
        let dragTarget: Float = ClampF(MaxF(0.0, vFwd) * MaxF(0.0, vFwd) * 0.14 + MaxF(0.0, aFwd) * 2.4 + nosBoost + 3.0, 2.0, 82.0);
        let flutter: Float = SinF(nowSim * 19.0 + AbsF(vFwd) * 0.5) * ClampF(AbsF(vFwd) * 0.35, 0.5, 8.0);
        let rollTarget: Float = ClampF(-vRight * 3.2 - this.m_driftAngleDeg * 0.55, -45.0, 45.0);

        // Segment 1 (root): strictly [+2.0, +84.0] deg rearward so braking NEVER swings tail forward into bumper/hatch
        let tP1: Float = ClampF(dragTarget * 0.85 + flutter * 0.4, 2.0, 82.0);
        let tR1: Float = ClampF(rollTarget * 0.85, -42.0, 42.0);
        this.m_xmasTailPitchVel1 += ((tP1 - this.m_xmasTailPitch1) * 34.0 - this.m_xmasTailPitchVel1 * 6.5) * dt;
        this.m_xmasTailPitch1 = ClampF(this.m_xmasTailPitch1 + this.m_xmasTailPitchVel1 * dt, 2.0, 84.0);
        this.m_xmasTailRollVel1 += ((tR1 - this.m_xmasTailRoll1) * 30.0 - this.m_xmasTailRollVel1 * 6.0) * dt;
        this.m_xmasTailRoll1 = ClampF(this.m_xmasTailRoll1 + this.m_xmasTailRollVel1 * dt, -48.0, 48.0);

        // Segment 2 (mid)
        let tP2: Float = ClampF(dragTarget * 1.00 + flutter * 0.8, 2.0, 83.0);
        let tR2: Float = ClampF(rollTarget * 1.05 + flutter * 0.4, -46.0, 46.0);
        this.m_xmasTailPitchVel2 += ((tP2 - this.m_xmasTailPitch2) * 30.0 - this.m_xmasTailPitchVel2 * 5.8) * dt;
        this.m_xmasTailPitch2 = ClampF(this.m_xmasTailPitch2 + this.m_xmasTailPitchVel2 * dt, 2.0, 84.0);
        this.m_xmasTailRollVel2 += ((tR2 - this.m_xmasTailRoll2) * 26.0 - this.m_xmasTailRollVel2 * 5.4) * dt;
        this.m_xmasTailRoll2 = ClampF(this.m_xmasTailRoll2 + this.m_xmasTailRollVel2 * dt, -52.0, 52.0);

        // Segment 3 (whipping tip)
        let tP3: Float = ClampF(dragTarget * 1.12 - flutter * 1.1, 2.0, 84.0);
        let tR3: Float = ClampF(rollTarget * 1.20 - flutter * 0.6, -50.0, 50.0);
        this.m_xmasTailPitchVel3 += ((tP3 - this.m_xmasTailPitch3) * 26.0 - this.m_xmasTailPitchVel3 * 5.2) * dt;
        this.m_xmasTailPitch3 = ClampF(this.m_xmasTailPitch3 + this.m_xmasTailPitchVel3 * dt, 2.0, 84.0);
        this.m_xmasTailRollVel3 += ((tR3 - this.m_xmasTailRoll3) * 22.0 - this.m_xmasTailRollVel3 * 4.8) * dt;
        this.m_xmasTailRoll3 = ClampF(this.m_xmasTailRoll3 + this.m_xmasTailRollVel3 * dt, -55.0, 55.0);
        this.m_xmasTailTipPitchDeg = this.m_xmasTailPitch3;

        // Forward kinematics chain (L = 0.32 m per segment) with true chassis groundZ + stance ride-height + length-preserving -Y projection
        let segLen: Float = 0.32;
        let deg2rad: Float = 0.01745329;
        let baseP: Vector4 = vc.m_cb2079ActiveTailBasePos;
        if baseP.W < 0.5 {
            baseP = vc.m_cb2079TailBasePos;
        }
        let metric: Cb2079ChassisMetric = Edgerunners2079ChassisMetrics.GetForVehicle(targetVeh);
        let rearRideLiftM: Float = Cast<Float>(garageSys.GetTuneRearRideHeight(targetVeh, slot)) * 0.010;
        let minZ: Float = metric.groundZ + 0.06 - MinF(0.0, rearRideLiftM);
        let minZFloor: Float = baseP.Z - 0.94;
        if minZ < minZFloor { minZ = minZFloor; }

        let p1r: Float = this.m_xmasTailPitch1 * deg2rad;
        let r1r: Float = this.m_xmasTailRoll1 * deg2rad;
        let p2r: Float = this.m_xmasTailPitch2 * deg2rad;
        let r2r: Float = this.m_xmasTailRoll2 * deg2rad;

        // Segment 1 -> 2 joint with length-preserving ground projection (zero kinking!)
        let dx1: Float = segLen * SinF(r1r);
        let rawZ2: Float = baseP.Z - segLen * CosF(p1r) * CosF(r1r);
        let z2: Float = MaxF(minZ, rawZ2);
        let dz1: Float = z2 - baseP.Z;
        let dy1: Float = -SqrtF(MaxF(0.0, segLen * segLen - dx1 * dx1 - dz1 * dz1));
        let effP1Deg: Float = Rad2Deg(AtanF(-dy1, MaxF(0.001, -dz1)));
        let pos2: Vector4;
        pos2.X = baseP.X + dx1;
        pos2.Y = baseP.Y + dy1;
        pos2.Z = z2;
        pos2.W = 1.0;

        // Segment 2 -> 3 joint with length-preserving ground projection
        let dx2: Float = segLen * SinF(r2r);
        let rawZ3: Float = pos2.Z - segLen * CosF(p2r) * CosF(r2r);
        let z3: Float = MaxF(minZ, rawZ3);
        let dz2: Float = z3 - pos2.Z;
        let dy2: Float = -SqrtF(MaxF(0.0, segLen * segLen - dx2 * dx2 - dz2 * dz2));
        let effP2Deg: Float = Rad2Deg(AtanF(-dy2, MaxF(0.001, -dz2)));
        let pos3: Vector4;
        pos3.X = pos2.X + dx2;
        pos3.Y = pos2.Y + dy2;
        pos3.Z = z3;
        pos3.W = 1.0;

        // Tip clearance pitch clamp so segment 3 tip also stays >= minZ
        let maxDrop3: Float = MaxF(0.0, pos3.Z - minZ);
        let minP3Deg: Float = maxDrop3 < segLen ? Rad2Deg(AcosF(ClampF(maxDrop3 / segLen, 0.0, 1.0))) : 2.0;
        let effP3Deg: Float = ClampF(MaxF(this.m_xmasTailPitch3, minP3Deg), 2.0, 86.0);

        let t1: ref<IPlacedComponent> = this.m_xmasTailComp1;
        if IsDefined(t1) {
            let e1: EulerAngles;
            e1.Pitch = -ClampF(effP1Deg, 2.0, 86.0);
            e1.Roll = this.m_xmasTailRoll1;
            e1.Yaw = 0.0;
            t1.SetLocalPosition(baseP);
            t1.SetLocalOrientation(EulerAngles.ToQuat(e1));
        }
        let t2: ref<IPlacedComponent> = this.m_xmasTailComp2;
        if IsDefined(t2) {
            let e2: EulerAngles;
            e2.Pitch = -ClampF(effP2Deg, 2.0, 86.0);
            e2.Roll = this.m_xmasTailRoll2;
            e2.Yaw = 0.0;
            t2.SetLocalPosition(pos2);
            t2.SetLocalOrientation(EulerAngles.ToQuat(e2));
        }
        let t3: ref<IPlacedComponent> = this.m_xmasTailComp3;
        if IsDefined(t3) {
            let e3: EulerAngles;
            e3.Pitch = -effP3Deg;
            e3.Roll = this.m_xmasTailRoll3;
            e3.Yaw = 0.0;
            t3.SetLocalPosition(pos3);
            t3.SetLocalOrientation(EulerAngles.ToQuat(e3));
        }
    }

    public func OnUnifiedTick(gen: Int32) -> Void {
        if !this.m_tickRunning || gen != this.m_tickGen {
            return;
        }
        let gi: GameInstance = this.GetGameInstance();
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(gi));
        let dt: Float = ClampF(nowSim - this.m_lastSimTime, 0.005, 0.06);
        this.m_lastSimTime = nowSim;
        let nowEng: Float = EngineTime.ToFloat(GameInstance.GetEngineTime(gi));
        let realDt: Float = ClampF(nowEng - this.m_lastEngineTime, 0.005, 0.12);
        this.m_lastEngineTime = nowEng;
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
            // Self-healing driving input listener: recovers from save load mid-drive, photo mode, or quest seat swaps
            if !Equals(this.m_inputListeningPlayer, player) {
                this.RegisterDrivingInput(player);
            }
            if IsDefined(hudSys) && hudSys.GetEcuHintVisible() {
                hudSys.UpdateEcuHint(false, "");
            }
            let uiSysMnt: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(gi);
            if IsDefined(uiSysMnt) && uiSysMnt.IsEcuLaptopOpen() && uiSysMnt.HasActiveEcuController() {
                uiSysMnt.CloseEcuLaptop();
            }
            if !Cb2079QuestExemptions.IsExemptSceneForDrivingPenalty(gi, player) {
                let vehId: EntityID = veh.GetEntityID();
                let curRev: Int32 = (IsDefined(stateSys) ? stateSys.GetStateRevision() : 0) + (IsDefined(garageSys) ? garageSys.GetStreetTuneRev() * 100000 : 0);
                if vehId != this.m_cachedVehId || curRev != this.m_cachedStateRev {
                    this.m_cachedVehId = vehId;
                    this.m_cachedStateRev = curRev;
                    this.m_cachedMass = ClampF(veh.GetTotalMass(), 650.0, 2600.0);
                    this.m_cachedSlot = IsDefined(stateSys) ? stateSys.GetSlotForRecord(veh.GetRecordID()) : -1;
                    this.m_cachedDriftMode = IsDefined(stateSys) && stateSys.IsDriftMode();
                    this.m_cachedChaseCamOn = IsDefined(stateSys) && stateSys.IsChaseCamAutoFollow();
                    this.m_cachedUnlimitedNos = !IsDefined(stateSys) || stateSys.IsUnlimitedNosEnabled();
                    let fSwC: Int32 = IsDefined(garageSys) ? garageSys.GetTuneFrontTireSidewall(veh, this.m_cachedSlot) : 0;
                    let rSwC: Int32 = IsDefined(garageSys) ? garageSys.GetTuneRearTireSidewall(veh, this.m_cachedSlot) : 0;
                    let recKnobby: Bool = IsDefined(stateSys) && stateSys.GetPhysicsRadiusClassFromRecord(veh.GetRecordID()) == 3;
                    this.m_cachedFrontKnobby = recKnobby || fSwC == 3;
                    this.m_cachedRearKnobby = recKnobby || rSwC == 3;
                    this.m_cachedIsKnobby = this.m_cachedFrontKnobby || this.m_cachedRearKnobby;
                    if IsDefined(garageSys) {
                        this.m_cachedEng = garageSys.GetTuneModularPart(veh, this.m_cachedSlot, 0);
                        this.m_cachedTrn = garageSys.GetTuneModularPart(veh, this.m_cachedSlot, 1);
                        this.m_cachedNos = garageSys.GetTuneModularPart(veh, this.m_cachedSlot, 2);
                        this.m_cachedSus = garageSys.GetTuneModularPart(veh, this.m_cachedSlot, 3);
                        this.m_cachedBrk = garageSys.GetTuneModularPart(veh, this.m_cachedSlot, 4);
                        this.m_cachedTuneDrift = garageSys.GetTuneHandlingSlider(veh, this.m_cachedSlot, 0);
                        this.m_cachedTuneAero = garageSys.GetTuneHandlingSlider(veh, this.m_cachedSlot, 2);
                        this.m_cachedBodykit = (this.m_cachedSlot >= 0 && IsDefined(stateSys)) ? stateSys.GetSlotBodykit(this.m_cachedSlot) : 0;
                        let fSpC: Int32 = garageSys.GetTuneFrontSpinnerStyle(veh, this.m_cachedSlot);
                        let rSpC: Int32 = garageSys.GetTuneRearSpinnerStyle(veh, this.m_cachedSlot);
                        this.m_cachedSpinnerStyle = fSpC > 0 ? fSpC : rSpC;
                        this.m_cachedAnySpinner = fSpC > 0 || rSpC > 0;
                    } else {
                        this.m_cachedEng = 0; this.m_cachedTrn = 0; this.m_cachedNos = 0;
                        this.m_cachedSus = 0; this.m_cachedBrk = 0;
                        this.m_cachedTuneDrift = 0; this.m_cachedTuneAero = 0;
                        this.m_cachedBodykit = 0;
                        this.m_cachedSpinnerStyle = 0;
                        this.m_cachedAnySpinner = false;
                    }
                }
                this.StepVehiclePhysicsAndDrift(veh, this.m_cachedSlot, stateSys, lossSys, blSys, hudSys, garageSys, dt);
                this.StepDriveSlowMoAndBarrierHop(gi, player, veh, nowEng, realDt);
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
                // Dynamic mid-burn wheelie latch inside mounted non-exempt driving path (strictly once per physical NOS press)
                if !this.m_nosWheelieActive && !this.m_nosWheelieLatchedThisBurn && !this.m_nosWheelieConsumedForPress && (this.m_nosButtonHeld || this.m_nitrousActiveTimer > 0.0) && (this.m_cachedUnlimitedNos || this.m_nitrousCharge > 0.0) {
                    if !veh.IsInAir() && !veh.IsFlippedOver() && !this.m_brakeHeld && !this.m_handbrakeHeld && this.IsNosWheelieEligible(veh) {
                        let dynSpd: Float = Vector4.Length2D(veh.GetLinearVelocity());
                        let dynHudMph: Float = this.GetVehicleHudSpeedMph(veh, dynSpd);
                        if dynSpd >= 1.5 && dynHudMph < 40.0 {
                            this.StartKinematicWheelie(veh, dynSpd, false, true);
                        }
                    }
                }
                // Tick mounted non-FWD NOS wheelstand (smooth <= 20 deg + smooth settle)
                if this.m_nosWheelieActive {
                    let wVeh: ref<VehicleObject> = this.m_nosWheelieVehicle;
                    if !IsDefined(wVeh) || !wVeh.IsAttached() || !Equals(wVeh, veh) {
                        this.StopNosWheelie();
                    } else if (!this.m_nosButtonHeld && this.m_nitrousActiveTimer <= 0.0) || this.m_brakeHeld || this.m_handbrakeHeld {
                        this.BeginNosWheelieSettle();
                    } else {
                        let wPs: ref<VehicleComponentPS> = wVeh.GetVehiclePS();
                        let wVel: Vector4 = wVeh.GetLinearVelocity();
                        let wSpd: Float = Vector4.Length2D(wVel);
                        let wHudMph: Float = this.GetVehicleHudSpeedMph(wVeh, wSpd);
                        if wVeh.IsInAir() || wVel.Z > 4.5 {
                            this.m_nosWheelieAirTicks += 1;
                        } else {
                            this.m_nosWheelieAirTicks = 0;
                        }
                        // Only abort on real hazards (flip/submerged/true jump flight >= 0.75s)
                        let trueJumpFlight: Bool = (this.m_nosWheelieAirTicks >= 45 && wVel.Z > 4.5) || this.m_nosWheelieAirTicks >= 110;
                        if trueJumpFlight || wVeh.IsFlippedOver() || (IsDefined(wPs) && wPs.GetIsSubmerged()) {
                            this.StopNosWheelie();
                        } else if wHudMph >= this.m_whCutoffMph {
                            this.BeginNosWheelieSettle();
                        } else {
                            let targetDeg: Float = this.ComputeWheelieTargetDeg(wHudMph);
                            this.ApplyWheeliePitchStep(wVeh, targetDeg, dt, false);
                            this.m_nosWheelieImpulseCount += 1;
                        }
                    }
                }
            } else {
                if this.m_driveSlowMoActive {
                    this.StopDriveSlowMo(gi, player, false);
                }
                if !this.m_nosWheelieTestMode && (this.m_nosButtonHeld || this.m_nitrousActiveTimer > 0.0 || this.m_nosWheelieActive || this.m_nosWheelieSettling) {
                    this.m_nosPhysicalKeyDown = false;
                    this.m_nosWheelieConsumedForPress = false;
                    this.ReleaseNitrousHold();
                    this.StopNosWheelie();
                }
                this.m_accelHeld = false;
                this.m_brakeHeld = false;
                this.m_handbrakeHeld = false;
                this.m_steerInput = 0.0;
                this.m_prevVFwd = 0.0;
                this.m_hopSteerHoldReal = 0.0;
                this.m_hopSteerSign = 0;
            }
        } else {
            if this.m_driveSlowMoActive {
                this.StopDriveSlowMo(gi, player, false);
            }
            this.m_hopSteerHoldReal = 0.0;
            this.m_hopSteerSign = 0;
            this.m_hopAirActive = false;
            this.m_hopAirVehicle = null;
            if !this.m_nosWheelieTestMode && (this.m_nosButtonHeld || this.m_nitrousActiveTimer > 0.0 || this.m_nosWheelieActive || this.m_nosWheelieSettling) {
                this.m_nosPhysicalKeyDown = false;
                this.m_nosWheelieConsumedForPress = false;
                this.ReleaseNitrousHold();
                this.StopNosWheelie();
                this.ResetWheelieTuneDefaults();
            }
            this.m_accelHeld = false;
            this.m_brakeHeld = false;
            this.m_handbrakeHeld = false;
            this.m_steerInput = 0.0;
            this.m_subTickAccum = 0.0;
            this.m_prevVFwd = 0.0;
            this.m_isDrifting = false;
            this.m_driftAngleDeg = 0.0;
            this.m_hasPrevVehFwd = false;
            this.m_inverseCamHeld = false;
            if IsDefined(hudSys) && hudSys.IsOverlayVisible() {
                hudSys.UpdateTelemetry(false, false, 0, 1.0, 0.0, this.m_nitrousCharge, 0.0, "");
            }
            // Throttled (~0.2s) on-foot ECU auto-close (> 15.0m / mounted / detached / combat-walk) & [R] HUD pill check
            this.m_ecuHintAccum += dt;
            if this.m_ecuHintAccum >= 0.20 {
                this.m_ecuHintAccum = 0.0;
                let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(gi);
                if IsDefined(player) && IsDefined(uiSys) && uiSys.IsEcuLaptopOpen() && uiSys.HasActiveEcuController() {
                    let ecuVeh: ref<VehicleObject> = uiSys.GetEcuLaptopVehicle();
                    let mountedAny: Bool = IsDefined(veh);
                    let inExemptNow: Bool = Cb2079QuestExemptions.IsExemptSceneForOnFootEcu(gi, player);
                    let autoCloseR: Float = Edgerunners2079DriftPhysicsSystem.GetEcuAutoCloseRadius();
                    let tooFar: Bool = !IsDefined(ecuVeh) || !ecuVeh.IsAttached()
                        || Vector4.DistanceSquared(player.GetWorldPosition(), ecuVeh.GetWorldPosition()) > (autoCloseR * autoCloseR);
                    let walkHazard: Bool = uiSys.IsEcuWalkModeActive() && (player.IsInCombat() || inExemptNow);
                    if mountedAny || tooFar || walkHazard {
                        uiSys.CloseEcuLaptop();
                        if tooFar && IsDefined(hudSys) {
                            hudSys.ShowBanner("ECU DISCONNECTED (> 15m FROM VEHICLE)");
                        }
                    }
                }
                if IsDefined(hudSys) {
                    let showHint: Bool = false;
                    if IsDefined(player) && !IsDefined(veh) && IsDefined(garageSys) && !player.IsInCombat() && !Cb2079QuestExemptions.IsExemptSceneForOnFootEcu(gi, player) {
                        let uiBusy: Bool = IsDefined(uiSys) && (uiSys.IsEcuLaptopOpen() || uiSys.IsHubOpen());
                        if !uiBusy {
                            let nearVeh: ref<VehicleObject> = garageSys.FindNearestOpenHoodPlayerVehicle(player, Edgerunners2079DriftPhysicsSystem.GetEcuProximityRadius());
                            if IsDefined(nearVeh) {
                                showHint = true;
                            }
                        }
                    }
                    hudSys.UpdateEcuHint(showHint, showHint ? "[R] / HOLD [R] OPEN ECU" : "");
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
            this.StepAeroXmasAndWhippingTail(player, veh, stateSys, garageSys, nowSim, dt);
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

        // On-foot GITL test wheelie tick (strictly isolated to TriggerNosWheelieForTest when player is not driver)
        if this.m_nosWheelieActive && this.m_nosWheelieTestMode {
            let wVehT: ref<VehicleObject> = this.m_nosWheelieVehicle;
            if !IsDefined(wVehT) || !wVehT.IsAttached() {
                this.StopNosWheelie();
            } else if this.m_nitrousActiveTimer <= 0.0 {
                this.BeginNosWheelieSettle();
            } else if !wVehT.IsPlayerDriver() {
                let wVelT: Vector4 = wVehT.GetLinearVelocity();
                let wSpdT: Float = Vector4.Length2D(wVelT);
                let wHudMphT: Float = this.GetVehicleHudSpeedMph(wVehT, wSpdT);
                if wVehT.IsInAir() || wVelT.Z > 4.5 {
                    this.m_nosWheelieAirTicks += 1;
                } else {
                    this.m_nosWheelieAirTicks = 0;
                }
                let trueJumpFlightT: Bool = (this.m_nosWheelieAirTicks >= 45 && wVelT.Z > 4.5) || this.m_nosWheelieAirTicks >= 110;
                if trueJumpFlightT || wVehT.IsFlippedOver() {
                    this.StopNosWheelie();
                } else if wHudMphT >= this.m_whCutoffMph {
                    this.BeginNosWheelieSettle();
                } else {
                    let targetDegT: Float = this.ComputeWheelieTargetDeg(wHudMphT);
                    this.ApplyWheeliePitchStep(wVehT, targetDegT, dt, false);
                    this.m_nosWheelieImpulseCount += 1;
                    this.m_nitrousActiveTimer = MaxF(0.0, this.m_nitrousActiveTimer - dt);
                }
            }
        }
        // Dedicated gradual lowering phase (IsNosWheelieActive() == false, ZERO forward thrust!)
        if this.m_nosWheelieSettling && !this.m_nosWheelieActive {
            let sVeh: ref<VehicleObject> = this.m_nosWheelieVehicle;
            this.m_nosWheelieSettleElapsed += dt;
            if !IsDefined(sVeh) || !sVeh.IsAttached() || sVeh.IsFlippedOver() || this.m_nosWheelieSettleElapsed >= 3.8 {
                this.StopNosWheelie();
            } else {
                let sPs: ref<VehicleComponentPS> = sVeh.GetVehiclePS();
                if IsDefined(sPs) && sPs.GetIsSubmerged() {
                    this.StopNosWheelie();
                } else {
                    this.ApplyWheeliePitchStep(sVeh, 0.0, dt, true);
                    if this.m_nosWheelieSettleTouchedDown {
                        this.StopNosWheelie();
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

    public func IsUnlimitedNosActive() -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if IsDefined(stateSys) {
            return stateSys.IsUnlimitedNosEnabled();
        }
        return this.m_cachedUnlimitedNos;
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
        let topSpeedCap: Float = 68.0 + Cast<Float>(engLvl) * 6.5 - Cast<Float>(tAero) * 1.0;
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
        if this.m_cachedAnySpinner && speed > 0.8 && IsDefined(garageSys) && !garageSys.IsSpinnerLoopRunning() {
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
        let knobbyScale: Float = (this.m_cachedFrontKnobby ? 0.5 : 0.0) + (this.m_cachedRearKnobby ? 0.5 : 0.0);
        let knobbyOnAsphalt: Bool = grounded && knobbyScale > 0.0 && !isOffroadSurface;
        this.m_knobbyAsphaltActive = knobbyOnAsphalt;

        // Evaluate NOS boost eligibility first so longitudinal impulses (perf + NOS + drift carry) combine into ONE capped delta-V
        let nosBoosting: Bool = false;
        let nosDv: Float = 0.0;
        let unlNos: Bool = this.m_cachedUnlimitedNos;
        if unlNos {
            this.m_nitrousCharge = MaxF(this.m_nitrousCharge, maxNos);
        }
        let canBoost: Bool = !veh.IsFlippedOver() && (!IsDefined(ps) || !ps.GetIsSubmerged()) && !this.m_brakeHeld && !this.m_handbrakeHeld && vFwd >= -0.5;
        if canBoost && (this.m_nosButtonHeld || this.m_nitrousActiveTimer > 0.0) && (unlNos || this.m_nitrousCharge > 0.0) {
            nosBoosting = true;
            if this.m_nitrousActiveTimer > 0.0 {
                this.m_nitrousActiveTimer = MaxF(0.0, this.m_nitrousActiveTimer - dt);
            }
            if !unlNos {
                this.m_nitrousCharge = MaxF(0.0, this.m_nitrousCharge - (dt * (maxNos / 10.0)));
            }
            this.SetNosExhaustLightState(veh, true);
            this.StartNosBoostAudio(veh);
            if speed < topSpeedCap {
                let nosAccel: Float = 7.2 + Cast<Float>(nosLvl) * 1.25 + Cast<Float>(engLvl) * 0.40;
                let whBoostScale: Float = this.m_nosWheelieActive ? this.m_whFwdBoostMul : 1.0;
                nosDv = ClampF(nosAccel * whBoostScale * dt, 0.0, 1.25);
            }
            if (!unlNos && this.m_nitrousCharge <= 0.0) || (!this.m_nosButtonHeld && this.m_nitrousActiveTimer <= 0.0) {
                this.ReleaseNitrousHold();
            }
        } else {
            if this.m_nosButtonHeld || this.m_nitrousActiveTimer > 0.0 || this.m_nosWheelieActive {
                this.ReleaseNitrousHold();
            } else if IsDefined(this.m_nosExhaustVehicle) && Equals(this.m_nosExhaustVehicle, veh) {
                this.SetNosExhaustLightState(veh, false);
            }
        }

        let totalFwdDv: Float = nosDv;
        if grounded {
            // Layer-B Live Modular Performance Specs: strictly gated on real throttle/brake inputs (ZERO velocity-delta self-latch!)
            let isThrottling: Bool = (this.m_accelHeld || this.m_testThrottleOverride) && !this.m_brakeHeld && !this.m_handbrakeHeld;
            let isBraking: Bool = this.m_brakeHeld;
            let normalTopCap: Float = 52.0 + Cast<Float>(engLvl) * 6.5 - Cast<Float>(tAero) * 0.8;
            if !this.m_nosWheelieActive && isThrottling && vFwd >= -0.5 && speed < normalTopCap && (engLvl > 0 || trnLvl > 0) {
                let perfAccel: Float = Cast<Float>(engLvl) * 2.2 + Cast<Float>(trnLvl) * 1.3;
                let capFade: Float = ClampF((normalTopCap - speed) / 6.0, 0.0, 1.0);
                totalFwdDv += ClampF(perfAccel * capFade * dt, 0.0, 1.35);
            }
            if isBraking && vFwd > 1.5 && brkLvl > 0 {
                let brkDecel: Float = Cast<Float>(brkLvl) * 2.4;
                let brkDv: Float = ClampF(MinF(brkDecel * dt, vFwd - 0.5), 0.0, 1.4);
                let brkVec: Vector4;
                brkVec.X = -fwd.X * brkDv;
                brkVec.Y = -fwd.Y * brkDv;
                brkVec.Z = 0.0;
                brkVec.W = 0.0;
                this.ApplyVehicleDeltaV(veh, brkVec);
            }
            this.m_prevVFwd = vFwd;

            let wheelieAeroScale: Float = this.m_nosWheelieActive
                ? 0.0
                : (this.m_nosWheelieSettling
                    ? (1.0 - ClampF(MaxF(this.m_nosWheelieRelPitchDeg, 0.0) / 12.0, 0.0, 1.0))
                    : 1.0);

            if driftMode {
                // Layer-B Carbon Drift carry push (strictly throttle/NOS gated!) & spin stabilization
                if (isThrottling || nosBoosting) && !this.m_brakeHeld && !this.m_handbrakeHeld && vFwd > 0.5 && speed > 10.0 && absSlipDeg >= 15.0 && absSlipDeg <= driftSlipCeiling {
                    totalFwdDv += ClampF(speed * 0.14 * driftCarryMult, 0.0, 6.5) * dt;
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
                // Progressive lateral composure & mild downforce from Suspension/Brakes in Drift mode (smoothly fade during wheelie/settle!)
                if speed > 8.0 && (susLvl > 0 || brkLvl > 0) {
                    let driftDownDv: Float = wheelieAeroScale * (ClampF(speed * speed * 0.0025 * (Cast<Float>(susLvl) * 0.35 + Cast<Float>(brkLvl) * 0.15), 0.0, 4.5) * dt);
                    let driftLatDv: Float = ClampF(-vRight * 0.28 * (Cast<Float>(susLvl) * 0.25 + Cast<Float>(brkLvl) * 0.10), -2.0, 2.0) * dt;
                    let compVec: Vector4;
                    compVec.X = right.X * driftLatDv;
                    compVec.Y = right.Y * driftLatDv;
                    compVec.Z = -driftDownDv;
                    compVec.W = 0.0;
                    this.ApplyVehicleDeltaV(veh, compVec);
                }
            } else {
                // Layer-B Apex Grip aero downforce & lateral damping (smoothly fade downward -Z aero clamp during wheelie/settle!)
                if speed > 8.0 {
                    let downforceDv: Float = wheelieAeroScale * (ClampF(speed * speed * 0.008 * gripMult * aeroDownforceMult, 0.0, 14.0) * dt);
                    let latDampDv: Float = ClampF(-vRight * 1.8 * gripMult * gripLatMult, -10.0, 10.0) * dt;
                    if knobbyOnAsphalt {
                        downforceDv *= LerpF(knobbyScale, 1.0, 0.50);
                        latDampDv *= LerpF(knobbyScale, 1.0, 0.32);
                    }
                    let gripVec: Vector4;
                    gripVec.X = right.X * latDampDv;
                    gripVec.Y = right.Y * latDampDv;
                    gripVec.Z = -downforceDv;
                    gripVec.W = 0.0;
                    this.ApplyVehicleDeltaV(veh, gripVec);
                }
            }

            // Layer-B Extreme Rock-Crawler Knobby paved-asphalt crawler feel (scaled by per-axle knobbyScale, zero penalty off-road)
            if knobbyOnAsphalt {
                if speed > 7.0 && AbsF(vRight) > 0.65 {
                    let slipSign: Float = vRight > 0.0 ? 1.0 : -1.0;
                    let squirmDv: Float = ClampF(AbsF(vRight) * 0.42, 0.0, 2.2) * knobbyScale * dt;
                    let squirmVec: Vector4;
                    squirmVec.X = right.X * slipSign * squirmDv;
                    squirmVec.Y = right.Y * slipSign * squirmDv;
                    squirmVec.Z = 0.0;
                    squirmVec.W = 0.0;
                    this.ApplyVehicleDeltaV(veh, squirmVec);
                    this.m_knobbyAsphaltImpulseCount += 1;
                }
                if speed > 22.0 && vFwd > 0.0 {
                    let scrubDv: Float = ClampF((speed - 22.0) * 0.06, 0.0, 1.4) * knobbyScale * dt;
                    let scrubVec: Vector4;
                    scrubVec.X = -fwd.X * scrubDv;
                    scrubVec.Y = -fwd.Y * scrubDv;
                    scrubVec.Z = 0.0;
                    scrubVec.W = 0.0;
                    this.ApplyVehicleDeltaV(veh, scrubVec);
                    this.m_knobbyAsphaltImpulseCount += 1;
                }
            }
        }

        // Apply ONE combined per-tick longitudinal impulse (capped at 1.65 m/s per tick)
        if totalFwdDv > 0.0005 {
            let cappedFwdDv: Float = ClampF(totalFwdDv, 0.0, 1.65);
            let fwdPush: Vector4;
            fwdPush.X = fwd.X * cappedFwdDv;
            fwdPush.Y = fwd.Y * cappedFwdDv;
            fwdPush.Z = 0.0;
            fwdPush.W = 0.0;
            this.ApplyVehicleDeltaV(veh, fwdPush);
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
            if !nosBoosting && grounded {
                if speed > 28.0 {
                    this.m_nitrousCharge = ClampF(this.m_nitrousCharge + (dt * 3.0 * nosRegenMult), 0.0, maxNos);
                } else if speed > 5.0 {
                    this.m_nitrousCharge = ClampF(this.m_nitrousCharge + (dt * 1.5 * nosRegenMult), 0.0, maxNos);
                }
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
            let nowEngHud: Float = EngineTime.ToFloat(GameInstance.GetEngineTime(this.GetGameInstance()));
            if this.m_hopBannerUntilEng > nowEngHud {
                raceStatus = Equals(raceStatus, "") ? "[BARRIER HOP!]" : (raceStatus + "  [BARRIER HOP!]");
            } else if this.IsAnyDrivingReflexActive(this.GetGameInstance()) {
                raceStatus = Equals(raceStatus, "") ? "[REFLEX SLOW-MO]" : (raceStatus + "  [REFLEX SLOW-MO]");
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

    // =========================================================================
    // Cyberware-Gated Driving Slow-Mo, Spike-Strip Auto-Kerenzikov & Anime Hop
    // =========================================================================

    public func HasReflexCyberware(player: ref<PlayerPuppet>) -> Bool {
        if this.m_testCyberwareOverride < 0 {
            return false;
        }
        if this.m_testCyberwareOverride > 0 {
            return true;
        }
        if !IsDefined(player) || !player.IsAttached() {
            return false;
        }
        return RPGManager.HasStatFlag(player, gamedataStatType.HasKerenzikov)
            || RPGManager.HasStatFlag(player, gamedataStatType.HasSandevistan);
    }

    public func HasSandevistanEquipped(player: ref<PlayerPuppet>) -> Bool {
        if this.m_testCyberwareOverride == 2 {
            return true;
        }
        if this.m_testCyberwareOverride != 0 {
            return false;
        }
        if !IsDefined(player) || !player.IsAttached() {
            return false;
        }
        return RPGManager.HasStatFlag(player, gamedataStatType.HasSandevistan);
    }

    private func IsVanillaReflexActive(ts: ref<TimeSystem>) -> Bool {
        if !IsDefined(ts) {
            return false;
        }
        return ts.IsTimeDilationActive(TimeDilationHelper.GetSandevistanKey())
            || ts.IsTimeDilationActive(TimeDilationHelper.GetKerenzikovKey());
    }

    public func IsAnyDrivingReflexActive(gi: GameInstance) -> Bool {
        let ts: ref<TimeSystem> = GameInstance.GetTimeSystem(gi);
        if !IsDefined(ts) {
            return false;
        }
        if this.IsVanillaReflexActive(ts) {
            return true;
        }
        return this.m_driveSlowMoActive && ts.IsTimeDilationActive(n"cb2079_drv_slowmo");
    }

    private func IsScannerOrMenuOpen(gi: GameInstance) -> Bool {
        let bbSys: ref<BlackboardSystem> = GameInstance.GetBlackboardSystem(gi);
        if !IsDefined(bbSys) {
            return false;
        }
        let uiBb: ref<IBlackboard> = bbSys.Get(GetAllBlackboardDefs().UI_System);
        if IsDefined(uiBb) && uiBb.GetBool(GetAllBlackboardDefs().UI_System.IsInMenu) {
            return true;
        }
        let scanBb: ref<IBlackboard> = bbSys.Get(GetAllBlackboardDefs().UI_Scanner);
        if IsDefined(scanBb) && scanBb.GetBool(GetAllBlackboardDefs().UI_Scanner.UIVisible) {
            return true;
        }
        return false;
    }

    private func StartDriveSlowMo(gi: GameInstance, player: ref<PlayerPuppet>, realDuration: Float, isSpikeReflex: Bool) -> Bool {
        if !IsDefined(player) || !player.IsAttached() {
            return false;
        }
        let ts: ref<TimeSystem> = GameInstance.GetTimeSystem(gi);
        if !IsDefined(ts) {
            return false;
        }
        let nowEng: Float = EngineTime.ToFloat(GameInstance.GetEngineTime(gi));
        let dilation: Float = (!isSpikeReflex && this.HasSandevistanEquipped(player)) ? 0.25 : 0.30;
        let dur: Float = ClampF(realDuration, 0.5, 6.0);
        // Instant reflex snap-in (n"") so 10m spike-strip auto-Kerenzikov & manual reflex engage immediately, with smooth KerenzikovEaseOut
        ts.SetTimeDilation(n"cb2079_drv_slowmo", dilation, dur, n"", n"KerenzikovEaseOut");
        this.m_driveSlowMoActive = true;
        this.m_driveSlowMoIsSpike = isSpikeReflex;
        this.m_driveSlowMoEndEng = nowEng + dur;
        if !isSpikeReflex {
            this.m_driveSlowMoCooldownUntilEng = nowEng + dur + 4.5;
        }
        GameObject.PlaySoundEvent(player, n"time_dilation_focused_enter");
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        if IsDefined(hudSys) {
            hudSys.ShowBanner(isSpikeReflex ? "KERENZIKOV REFLEX - SPIKE STRIP AHEAD!" : "REFLEX SLOW-MO ENGAGED");
        }
        return true;
    }

    public func StopDriveSlowMo(gi: GameInstance, player: ref<PlayerPuppet>, playExitSound: Bool) -> Void {
        let wasActive: Bool = this.m_driveSlowMoActive;
        this.m_driveSlowMoActive = false;
        this.m_driveSlowMoIsSpike = false;
        this.m_driveSlowMoEndEng = -999.0;
        let ts: ref<TimeSystem> = GameInstance.GetTimeSystem(gi);
        if IsDefined(ts) && ts.IsTimeDilationActive(n"cb2079_drv_slowmo") {
            ts.UnsetTimeDilation(n"cb2079_drv_slowmo", n"");
            wasActive = true;
        }
        if wasActive && playExitSound && IsDefined(player) && player.IsAttached() {
            GameObject.PlaySoundEvent(player, n"time_dilation_focused_exit");
        }
    }

    private func HandleManualDriveSlowMoPress(gi: GameInstance, player: ref<PlayerPuppet>) -> Bool {
        if !IsDefined(player) || !player.IsAttached() {
            return false;
        }
        if Cb2079QuestExemptions.IsExemptSceneForDrivingPenalty(gi, player) || this.IsScannerOrMenuOpen(gi) {
            return false;
        }
        let veh: ref<VehicleObject> = player.GetMountedVehicle();
        if !IsDefined(veh) || !veh.IsPlayerDriver() {
            return false;
        }
        if !this.HasReflexCyberware(player) {
            return false;
        }
        if this.m_driveSlowMoActive {
            let nowEngOff: Float = EngineTime.ToFloat(GameInstance.GetEngineTime(gi));
            this.m_driveSlowMoCooldownUntilEng = nowEngOff + 4.5;
            this.StopDriveSlowMo(gi, player, true);
            return true;
        }
        let ts: ref<TimeSystem> = GameInstance.GetTimeSystem(gi);
        if !IsDefined(ts) || this.IsVanillaReflexActive(ts) {
            return false;
        }
        // Yield cleanly to vanilla Sandevistan when player has Sandevistan AND vanilla CanUseTimeDilation passes
        if this.m_testCyberwareOverride == 0 && this.HasSandevistanEquipped(player) && TimeDilationHelper.CanUseTimeDilation(player) {
            return false;
        }
        let nowEng: Float = EngineTime.ToFloat(GameInstance.GetEngineTime(gi));
        if nowEng < this.m_driveSlowMoCooldownUntilEng {
            return false;
        }
        return this.StartDriveSlowMo(gi, player, 3.0, false);
    }

    public func TriggerSpikeReflexSlowMo(gi: GameInstance, player: ref<PlayerPuppet>) -> Bool {
        if !IsDefined(player) || !player.IsAttached() {
            return false;
        }
        if Cb2079QuestExemptions.IsExemptSceneForDrivingPenalty(gi, player) || this.IsScannerOrMenuOpen(gi) {
            return false;
        }
        if !this.HasReflexCyberware(player) {
            return false;
        }
        if this.IsAnyDrivingReflexActive(gi) {
            let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
            if IsDefined(hudSys) {
                hudSys.ShowBanner("KERENZIKOV REFLEX - SPIKE STRIP AHEAD!");
            }
            return true;
        }
        // Bypasses manual cooldown so an incoming roadblock spike strip always triggers reflex
        return this.StartDriveSlowMo(gi, player, 2.2, true);
    }

    // Zero-net-force roll couple at +/-0.9m along axisDir (+Z at +axisDir, -Z at -axisDir)
    private func ApplyHopRollCouple(veh: ref<VehicleObject>, axisDir: Vector4, rollDv: Float) -> Void {
        if !IsDefined(veh) || AbsF(rollDv) <= 0.0005 {
            return;
        }
        let mass: Float = ClampF(veh.GetTotalMass(), 650.0, 2600.0);
        let impZ: Float = rollDv * mass;
        let pos: Vector4 = veh.GetWorldPosition();

        let pPlus: Vector4;
        pPlus.X = pos.X + axisDir.X * 0.90;
        pPlus.Y = pos.Y + axisDir.Y * 0.90;
        pPlus.Z = pos.Z + 0.35;
        pPlus.W = 1.0;

        let pMinus: Vector4;
        pMinus.X = pos.X - axisDir.X * 0.90;
        pMinus.Y = pos.Y - axisDir.Y * 0.90;
        pMinus.Z = pos.Z + 0.35;
        pMinus.W = 1.0;

        let upImp: Vector4;
        upImp.X = 0.0; upImp.Y = 0.0; upImp.Z = impZ; upImp.W = 0.0;
        let dnImp: Vector4;
        dnImp.X = 0.0; dnImp.Y = 0.0; dnImp.Z = -impZ; dnImp.W = 0.0;

        let evtPlus: ref<PhysicalImpulseEvent> = new PhysicalImpulseEvent();
        evtPlus.radius = 1.2;
        evtPlus.worldPosition = Vector4.Vector4To3(pPlus);
        evtPlus.worldImpulse = Vector4.Vector4To3(upImp);
        veh.QueueEvent(evtPlus);

        let evtMinus: ref<PhysicalImpulseEvent> = new PhysicalImpulseEvent();
        evtMinus.radius = 1.2;
        evtMinus.worldPosition = Vector4.Vector4To3(pMinus);
        evtMinus.worldImpulse = Vector4.Vector4To3(dnImp);
        veh.QueueEvent(evtMinus);
    }

    private func QueryObstacleRay(
        sqs: ref<SpatialQueriesSystem>,
        staticFilter: QueryFilter,
        startPt: Vector4,
        endPt: Vector4,
        out hitDist: Float,
        out hitPos: Vector4,
        out isVehicle: Bool
    ) -> Bool {
        hitDist = 999.0;
        isVehicle = false;
        let found: Bool = false;

        let sTrace: TraceResult;
        if sqs.SyncRaycastByQueryFilter(startPt, endPt, staticFilter, sTrace, false, false) && TraceResult.IsValid(sTrace) {
            let sx: Float = sTrace.position.X - startPt.X;
            let sy: Float = sTrace.position.Y - startPt.Y;
            let sz: Float = sTrace.position.Z - startPt.Z;
            let dStatic: Float = SqrtF(sx * sx + sy * sy + sz * sz);
            if dStatic >= 0.15 {
                hitDist = dStatic;
                hitPos.X = sTrace.position.X;
                hitPos.Y = sTrace.position.Y;
                hitPos.Z = sTrace.position.Z;
                hitPos.W = 1.0;
                isVehicle = false;
                found = true;
            }
        }

        let vTrace: TraceResult;
        let vHit: Bool = sqs.SyncRaycastByCollisionPreset(startPt, endPt, n"Vehicle Chassis", vTrace, false, false) && TraceResult.IsValid(vTrace);
        if !vHit {
            vHit = sqs.SyncRaycastByCollisionGroup(startPt, endPt, n"Vehicle", vTrace, false, true) && TraceResult.IsValid(vTrace);
        }
        if vHit {
            let vx: Float = vTrace.position.X - startPt.X;
            let vy: Float = vTrace.position.Y - startPt.Y;
            let vz: Float = vTrace.position.Z - startPt.Z;
            let dVeh: Float = SqrtF(vx * vx + vy * vy + vz * vz);
            if dVeh >= 0.15 && dVeh < hitDist {
                hitDist = dVeh;
                hitPos.X = vTrace.position.X;
                hitPos.Y = vTrace.position.Y;
                hitPos.Z = vTrace.position.Z;
                hitPos.W = 1.0;
                isVehicle = true;
                found = true;
            }
        }
        return found;
    }

    private func TryDetectAndLaunchBarrierHop(gi: GameInstance, player: ref<PlayerPuppet>, veh: ref<VehicleObject>, effSteer: Float, nowEng: Float) -> Bool {
        let sqs: ref<SpatialQueriesSystem> = GameInstance.GetSpatialQueriesSystem(gi);
        if !IsDefined(sqs) {
            return false;
        }
        let pos: Vector4 = veh.GetWorldPosition();
        let fwdRaw: Vector4 = veh.GetWorldForward();
        let rightRaw: Vector4 = veh.GetWorldRight();
        let fLen: Float = SqrtF(fwdRaw.X * fwdRaw.X + fwdRaw.Y * fwdRaw.Y);
        let rLen: Float = SqrtF(rightRaw.X * rightRaw.X + rightRaw.Y * rightRaw.Y);
        if fLen <= 0.001 || rLen <= 0.001 {
            return false;
        }
        let fwdVec: Vector4;
        fwdVec.X = fwdRaw.X / fLen; fwdVec.Y = fwdRaw.Y / fLen; fwdVec.Z = 0.0; fwdVec.W = 0.0;
        let sideSign: Float = effSteer > 0.0 ? 1.0 : -1.0;
        let sideDir: Vector4;
        sideDir.X = (rightRaw.X / rLen) * sideSign;
        sideDir.Y = (rightRaw.Y / rLen) * sideSign;
        sideDir.Z = 0.0;
        sideDir.W = 0.0;

        let diagRawX: Float = sideDir.X * 0.78 + fwdVec.X * 0.62;
        let diagRawY: Float = sideDir.Y * 0.78 + fwdVec.Y * 0.62;
        let dLen: Float = SqrtF(diagRawX * diagRawX + diagRawY * diagRawY);
        let diagDir: Vector4;
        diagDir.X = dLen > 0.001 ? (diagRawX / dLen) : sideDir.X;
        diagDir.Y = dLen > 0.001 ? (diagRawY / dLen) : sideDir.Y;
        diagDir.Z = 0.0;
        diagDir.W = 0.0;

        let fwdDiagRawX: Float = sideDir.X * 0.55 + fwdVec.X * 0.84;
        let fwdDiagRawY: Float = sideDir.Y * 0.55 + fwdVec.Y * 0.84;
        let fdLen: Float = SqrtF(fwdDiagRawX * fwdDiagRawX + fwdDiagRawY * fwdDiagRawY);
        let fwdDiagDir: Vector4;
        fwdDiagDir.X = fdLen > 0.001 ? (fwdDiagRawX / fdLen) : diagDir.X;
        fwdDiagDir.Y = fdLen > 0.001 ? (fwdDiagRawY / fdLen) : diagDir.Y;
        fwdDiagDir.Z = 0.0;
        fwdDiagDir.W = 0.0;

        let staticFilter: QueryFilter;
        QueryFilter.AddGroup(staticFilter, n"Static");
        QueryFilter.AddGroup(staticFilter, n"Terrain");
        QueryFilter.AddGroup(staticFilter, n"Collider");
        QueryFilter.AddGroup(staticFilter, n"PlayerBlocker");
        QueryFilter.AddGroup(staticFilter, n"Dynamic");

        // Ray 1: Low flank + 2 forward-diagonal obstacle rays at mid-door/barrier height (+0.75m Z)
        let lowStart: Vector4;
        lowStart.X = pos.X + sideDir.X * 1.15;
        lowStart.Y = pos.Y + sideDir.Y * 1.15;
        lowStart.Z = pos.Z + 0.75;
        lowStart.W = 1.0;

        let latEnd: Vector4;
        latEnd.X = lowStart.X + sideDir.X * 3.8;
        latEnd.Y = lowStart.Y + sideDir.Y * 3.8;
        latEnd.Z = lowStart.Z;
        latEnd.W = 1.0;

        let diagEnd: Vector4;
        diagEnd.X = lowStart.X + diagDir.X * 4.0;
        diagEnd.Y = lowStart.Y + diagDir.Y * 4.0;
        diagEnd.Z = lowStart.Z;
        diagEnd.W = 1.0;

        let fwdDiagEnd: Vector4;
        fwdDiagEnd.X = lowStart.X + fwdDiagDir.X * 4.2;
        fwdDiagEnd.Y = lowStart.Y + fwdDiagDir.Y * 4.2;
        fwdDiagEnd.Z = lowStart.Z;
        fwdDiagEnd.W = 1.0;

        let bestDist: Float = 999.0;
        let bestHitPos: Vector4;
        let bestIsVeh: Bool = false;
        let winDir: Vector4 = sideDir;
        let hasLowHit: Bool = false;

        let d1: Float = 999.0;
        let hp1: Vector4;
        let iv1: Bool = false;
        if this.QueryObstacleRay(sqs, staticFilter, lowStart, latEnd, d1, hp1, iv1) && d1 <= 3.8 {
            bestDist = d1;
            bestHitPos = hp1;
            bestIsVeh = iv1;
            winDir = sideDir;
            hasLowHit = true;
        }
        let d2: Float = 999.0;
        let hp2: Vector4;
        let iv2: Bool = false;
        if this.QueryObstacleRay(sqs, staticFilter, lowStart, diagEnd, d2, hp2, iv2) && d2 <= 4.0 && d2 < bestDist {
            bestDist = d2;
            bestHitPos = hp2;
            bestIsVeh = iv2;
            winDir = diagDir;
            hasLowHit = true;
        }
        let d3: Float = 999.0;
        let hp3: Vector4;
        let iv3: Bool = false;
        if this.QueryObstacleRay(sqs, staticFilter, lowStart, fwdDiagEnd, d3, hp3, iv3) && d3 <= 4.2 && d3 < bestDist {
            bestDist = d3;
            bestHitPos = hp3;
            bestIsVeh = iv3;
            winDir = fwdDiagDir;
            hasLowHit = true;
        }
        if !hasLowHit {
            this.m_lastHopDebug = "no_low_hit";
            return false;
        }

        // Ray 2: High clearance check (+2.05m Z) out to obstacleDist + 1.8m (rejects walls & tall trucks)
        let highStart: Vector4;
        highStart.X = pos.X + sideDir.X * 1.15;
        highStart.Y = pos.Y + sideDir.Y * 1.15;
        highStart.Z = pos.Z + 2.05;
        highStart.W = 1.0;

        let clearLen: Float = bestDist + 1.8;
        let highEnd: Vector4;
        highEnd.X = highStart.X + winDir.X * clearLen;
        highEnd.Y = highStart.Y + winDir.Y * clearLen;
        highEnd.Z = highStart.Z;
        highEnd.W = 1.0;

        let hd: Float = 999.0;
        let hhp: Vector4;
        let hiv: Bool = false;
        if this.QueryObstacleRay(sqs, staticFilter, highStart, highEnd, hd, hhp, hiv) {
            this.m_lastHopDebug = "blocked_high dist=" + FloatToStringPrec(hd, 2);
            return false;
        }

        // Ray 3: Far-side landing probe (tight +2.0m..-3.0m vertical ray, rejects overpass drop-offs)
        let landTop: Vector4;
        landTop.X = bestHitPos.X + sideDir.X * 2.6 + fwdVec.X * 2.0;
        landTop.Y = bestHitPos.Y + sideDir.Y * 2.6 + fwdVec.Y * 2.0;
        landTop.Z = pos.Z + 2.0;
        landTop.W = 1.0;

        let landBot: Vector4;
        landBot.X = landTop.X;
        landBot.Y = landTop.Y;
        landBot.Z = pos.Z - 3.0;
        landBot.W = 1.0;

        let landTrace: TraceResult;
        if !sqs.SyncRaycastByQueryFilter(landTop, landBot, staticFilter, landTrace, false, false) || !TraceResult.IsValid(landTrace) {
            this.m_lastHopDebug = "no_far_landing";
            return false;
        }
        let landDeltaZ: Float = AbsF(landTrace.position.Z - pos.Z);
        if landDeltaZ > 1.6 {
            this.m_lastHopDebug = "landing_dz=" + FloatToStringPrec(landDeltaZ, 2);
            return false;
        }

        this.ExecuteAnimeBarrierHop(gi, player, veh, sideDir, fwdVec, sideSign, bestIsVeh, bestDist, landTrace.position.Z, nowEng);
        return true;
    }

    private func ExecuteAnimeBarrierHop(
        gi: GameInstance,
        player: ref<PlayerPuppet>,
        veh: ref<VehicleObject>,
        sideDir: Vector4,
        fwdVec: Vector4,
        sideSign: Float,
        isVehicleObstacle: Bool,
        obstacleDist: Float,
        targetLandZ: Float,
        nowEng: Float
    ) -> Void {
        let pos: Vector4 = veh.GetWorldPosition();
        let launchSpeed: Float = Vector4.Length2D(veh.GetLinearVelocity());
        let peakH: Float = isVehicleObstacle ? 2.35 : 1.85;
        let latDist: Float = isVehicleObstacle ? 4.8 : 4.2;
        let fwdDist: Float = ClampF(launchSpeed * 0.48, 5.5, 16.0);
        let arcDur: Float = 0.90;

        // Initial physics kick for suspension/exhaust feel (kinematic vault arc drives clean obstacle clearance)
        let mass: Float = ClampF(veh.GetTotalMass(), 650.0, 2600.0);
        let impVec: Vector4;
        impVec.X = (sideDir.X * 6.2 + fwdVec.X * 1.5) * mass;
        impVec.Y = (sideDir.Y * 6.2 + fwdVec.Y * 1.5) * mass;
        impVec.Z = (isVehicleObstacle ? 8.4 : 7.4) * mass;
        impVec.W = 0.0;

        let evt: ref<PhysicalImpulseEvent> = new PhysicalImpulseEvent();
        evt.radius = 1.5;
        evt.worldPosition.X = pos.X;
        evt.worldPosition.Y = pos.Y;
        evt.worldPosition.Z = pos.Z + 0.35;
        evt.worldImpulse = Vector4.Vector4To3(impVec);
        veh.QueueEvent(evt);

        // Stylized ~15-20 deg anime bank couple (zero net force)
        this.ApplyHopRollCouple(veh, sideDir, 0.72);

        GameObjectEffectHelper.StartEffectEvent(veh, n"cooler_destro_fx", false);
        GameObject.PlaySoundEvent(player, n"time_dilation_focused_enter");

        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        if IsDefined(hudSys) {
            let tsHop: ref<TimeSystem> = GameInstance.GetTimeSystem(gi);
            let isSandy: Bool = this.HasSandevistanEquipped(player) || (IsDefined(tsHop) && tsHop.IsTimeDilationActive(TimeDilationHelper.GetSandevistanKey()));
            hudSys.ShowBanner(isSandy ? "SANDEVISTAN BARRIER HOP!" : "KERENZIKOV BARRIER HOP!");
        }

        this.m_hopSteerHoldReal = 0.0;
        this.m_hopSteerSign = 0;
        this.m_hopCooldownUntilEng = nowEng + 1.6;
        this.m_hopBannerUntilEng = nowEng + 1.5;
        this.m_hopAirActive = true;
        this.m_hopAirVehicle = veh;
        this.m_hopAirStartEng = nowEng;
        this.m_hopAirElapsedReal = 0.0;
        this.m_hopLeftGround = false;
        this.m_hopStartPos = pos;
        this.m_hopSideDir = sideDir;
        this.m_hopFwdVec = fwdVec;
        this.m_hopStartYaw = veh.GetWorldYaw();
        this.m_hopSideSign = sideSign;
        this.m_hopPeakHeight = peakH;
        this.m_hopLatDist = latDist;
        this.m_hopFwdDist = fwdDist;
        this.m_hopTargetLandZ = targetLandZ;
        this.m_hopArcDurReal = arcDur;
        this.m_hopLaunchSpeed = ClampF(launchSpeed, 8.0, 22.0);
        this.m_hopPeakZ = pos.Z;
        this.m_lastHopPeakZ = pos.Z;
        this.m_lastHopWasVehicle = isVehicleObstacle;
        this.m_barrierHopCount += 1;
        this.m_lastHopDebug = "LAUNCHED veh=" + BoolToString(isVehicleObstacle)
            + " dist=" + FloatToStringPrec(obstacleDist, 2)
            + " peakH=" + FloatToStringPrec(peakH, 2);
    }

    private func StepDriveSlowMoAndBarrierHop(gi: GameInstance, player: ref<PlayerPuppet>, veh: ref<VehicleObject>, nowEng: Float, realDt: Float) -> Void {
        // 1. Fail-safe slow-mo timer & menu guard (un-dilated engine clock)
        if this.m_driveSlowMoActive {
            let ts: ref<TimeSystem> = GameInstance.GetTimeSystem(gi);
            if nowEng >= this.m_driveSlowMoEndEng
                || !IsDefined(ts)
                || !ts.IsTimeDilationActive(n"cb2079_drv_slowmo")
                || this.IsScannerOrMenuOpen(gi) {
                this.StopDriveSlowMo(gi, player, true);
            }
        }

        // 2. Hybrid parabolic anime vault arc + stylized bank + level 4-wheel touchdown (un-dilated real-time)
        if this.m_hopAirActive {
            let airVeh: ref<VehicleObject> = this.m_hopAirVehicle;
            if !IsDefined(airVeh) || !airVeh.IsAttached() || !Equals(airVeh, veh) {
                this.m_hopAirActive = false;
                this.m_hopAirVehicle = null;
            } else {
                this.m_hopAirElapsedReal = nowEng - this.m_hopAirStartEng;
                let dur: Float = MaxF(this.m_hopArcDurReal, 0.35);
                let t: Float = ClampF(this.m_hopAirElapsedReal / dur, 0.0, 1.0);
                let sinArc: Float = SinF(t * 3.1415926);
                let endZ: Float = this.m_hopTargetLandZ + 0.14;
                let baseZ: Float = this.m_hopStartPos.Z + (endZ - this.m_hopStartPos.Z) * t;
                let arcZ: Float = 4.0 * this.m_hopPeakHeight * t * (1.0 - t);

                let targetPos: Vector4;
                targetPos.X = this.m_hopStartPos.X + this.m_hopSideDir.X * (this.m_hopLatDist * t) + this.m_hopFwdVec.X * (this.m_hopFwdDist * t);
                targetPos.Y = this.m_hopStartPos.Y + this.m_hopSideDir.Y * (this.m_hopLatDist * t) + this.m_hopFwdVec.Y * (this.m_hopFwdDist * t);
                targetPos.Z = baseZ + arcZ;
                targetPos.W = 1.0;

                let targetRot: EulerAngles;
                targetRot.Yaw = this.m_hopStartYaw;
                targetRot.Pitch = t < 1.0 ? (6.0 * sinArc) : 0.0;
                targetRot.Roll = t < 1.0 ? (this.m_hopSideSign * 18.0 * sinArc) : 0.0;

                let tp: ref<TeleportationFacility> = GameInstance.GetTeleportationFacility(gi);
                if IsDefined(tp) {
                    tp.Teleport(airVeh, targetPos, targetRot);
                }

                if targetPos.Z > this.m_hopPeakZ {
                    this.m_hopPeakZ = targetPos.Z;
                    this.m_lastHopPeakZ = targetPos.Z;
                }
                if t > 0.08 {
                    this.m_hopLeftGround = true;
                }

                if t >= 1.0 {
                    // Touchdown: restore forward highway momentum cleanly on all 4 wheels
                    let landMass: Float = ClampF(airVeh.GetTotalMass(), 650.0, 2600.0);
                    let landImp: Vector4;
                    landImp.X = this.m_hopFwdVec.X * (this.m_hopLaunchSpeed * 0.55) * landMass;
                    landImp.Y = this.m_hopFwdVec.Y * (this.m_hopLaunchSpeed * 0.55) * landMass;
                    landImp.Z = -0.8 * landMass;
                    landImp.W = 0.0;
                    let landEvt: ref<PhysicalImpulseEvent> = new PhysicalImpulseEvent();
                    landEvt.radius = 1.5;
                    landEvt.worldPosition = Vector4.Vector4To3(targetPos);
                    landEvt.worldImpulse = Vector4.Vector4To3(landImp);
                    airVeh.QueueEvent(landEvt);
                    GameObjectEffectHelper.StartEffectEvent(airVeh, n"cooler_destro_fx", false);
                    this.m_hopAirActive = false;
                    this.m_hopAirVehicle = null;
                }
            }
            return;
        }

        // 3. Steer-hold accumulation & 3-ray hop launch check
        let effSteer: Float = this.m_testSteerActive ? this.m_testSteerVal : this.m_steerInput;
        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        let grounded: Bool = !veh.IsInAir() && !veh.IsFlippedOver() && (!IsDefined(ps) || !ps.GetIsSubmerged()) && !IsDefined(veh as TankObject);
        let speed2D: Float = Vector4.Length2D(veh.GetLinearVelocity());
        if this.IsAnyDrivingReflexActive(gi)
            && this.HasReflexCyberware(player)
            && grounded
            && speed2D >= 8.0
            && AbsF(effSteer) >= 0.45
            && nowEng >= this.m_hopCooldownUntilEng {
            let curSign: Int32 = effSteer > 0.0 ? 1 : -1;
            if curSign != this.m_hopSteerSign {
                this.m_hopSteerSign = curSign;
                this.m_hopSteerHoldReal = realDt;
            } else {
                this.m_hopSteerHoldReal += realDt;
            }
            if this.m_hopSteerHoldReal >= 0.14 {
                this.TryDetectAndLaunchBarrierHop(gi, player, veh, effSteer, nowEng);
            }
        } else {
            this.m_hopSteerHoldReal = 0.0;
            this.m_hopSteerSign = 0;
        }
    }

    // Public GITL / Telemetry accessors for driving slow-mo & barrier hop
    public func SetCyberwareTestOverride(mode: Int32) -> Void { this.m_testCyberwareOverride = mode; }
    public func GetCyberwareTestOverride() -> Int32 { return this.m_testCyberwareOverride; }
    public func SetSteerTestOverride(active: Bool, steerVal: Float) -> Void {
        this.m_testSteerActive = active;
        this.m_testSteerVal = ClampF(steerVal, -1.0, 1.0);
        if !active {
            this.m_hopSteerHoldReal = 0.0;
            this.m_hopSteerSign = 0;
        }
    }
    public func TriggerManualDriveSlowMoForTest() -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        return this.HandleManualDriveSlowMoPress(gi, GetPlayer(gi));
    }
    public func StopDriveSlowMoForTest() -> Void {
        let gi: GameInstance = this.GetGameInstance();
        this.StopDriveSlowMo(gi, GetPlayer(gi), false);
    }
    public func ResetDriveSlowMoCooldownForTest() -> Void {
        this.m_driveSlowMoCooldownUntilEng = -999.0;
        this.m_hopCooldownUntilEng = -999.0;
    }
    public func IsDriveSlowMoActive() -> Bool { return this.m_driveSlowMoActive; }
    public func IsAnyDrivingReflexActivePublic() -> Bool { return this.IsAnyDrivingReflexActive(this.GetGameInstance()); }
    public func IsDriveSlowMoDilationActiveInEngine() -> Bool {
        let ts: ref<TimeSystem> = GameInstance.GetTimeSystem(this.GetGameInstance());
        return IsDefined(ts) && ts.IsTimeDilationActive(n"cb2079_drv_slowmo");
    }
    public func GetDriveSlowMoDilationForTest() -> Float {
        let ts: ref<TimeSystem> = GameInstance.GetTimeSystem(this.GetGameInstance());
        if !IsDefined(ts) {
            return 1.0;
        }
        return ts.GetActiveTimeDilation(n"cb2079_drv_slowmo", false);
    }
    public func GetGlobalTimeDilationForTest() -> Float {
        let ts: ref<TimeSystem> = GameInstance.GetTimeSystem(this.GetGameInstance());
        if !IsDefined(ts) {
            return 1.0;
        }
        return ts.GetActiveTimeDilation(n"", false);
    }
    public func GetBarrierHopCount() -> Int32 { return this.m_barrierHopCount; }
    public func GetLastHopPeakZ() -> Float { return this.m_lastHopPeakZ; }
    public func GetLastHopWasVehicle() -> Bool { return this.m_lastHopWasVehicle; }
    public func GetLastHopDebug() -> String { return this.m_lastHopDebug; }
    public func IsHopAirActive() -> Bool { return this.m_hopAirActive; }
    public func GetLastSteerInput() -> Float { return this.m_steerInput; }
    public func ResetHopTelemetryForTest() -> Void {
        this.m_barrierHopCount = 0;
        this.m_lastHopPeakZ = 0.0;
        this.m_lastHopWasVehicle = false;
        this.m_lastHopDebug = "";
        this.m_hopCooldownUntilEng = -999.0;
        this.m_hopSteerHoldReal = 0.0;
        this.m_hopSteerSign = 0;
        this.m_hopAirActive = false;
        this.m_hopAirVehicle = null;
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
                driftSys.PrepareVehicleNosEmitter(veh);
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
        if isPlayerUnmounting {
            let driftSys: ref<Edgerunners2079DriftPhysicsSystem> = Edgerunners2079DriftPhysicsSystem.Get(gi);
            if IsDefined(driftSys) {
                driftSys.StopDriveSlowMo(gi, GetPlayer(gi), true);
                driftSys.UnregisterDrivingInput();
                driftSys.StopAllNosAudioForVehicle(veh, true);
                driftSys.StopNosPurge();
                driftSys.ReleaseNitrousHold();
                driftSys.StopNosWheelie();
                driftSys.ResetWheelieTuneForTest();
                driftSys.TriggerNosExhaustVisualForTest(veh, false);
            }
            let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(gi);
            if IsDefined(garageSys) {
                garageSys.ClearMountedDriverStanceBridge();
            }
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

@wrapMethod(VehicleComponent)
private final func OnGameDetach() -> Void {
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) {
        let driftSys: ref<Edgerunners2079DriftPhysicsSystem> = Edgerunners2079DriftPhysicsSystem.Get(veh.GetGame());
        if IsDefined(driftSys) {
            driftSys.OnVehicleGameDetach(veh);
        }
    }
    wrappedMethod();
}
