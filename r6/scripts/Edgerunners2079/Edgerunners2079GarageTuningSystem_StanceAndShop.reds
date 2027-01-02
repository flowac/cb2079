module Edgerunners2079

public abstract class Edgerunners2079GarageTuningStanceOps {
    public static func CycleCamberPreset(sys: ref<Edgerunners2079GarageTuningSystem>) -> Int32 {
        let gi: GameInstance = sys.GetGarageGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        let veh: ref<VehicleObject> = sys.GetActivePlayerVehicle();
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
        sys.ApplyCamberToVehicle(veh, nextCamber);
        if IsDefined(hudSys) {
            hudSys.ShowBanner("CAMBER " + sys.GetCamberDisplayName(nextCamber) + " APPLIED");
        }
        return nextCamber;
    }

    public static func ApplyCamberToVehicle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, camberDeg: Int32) -> Void {
        if !IsDefined(veh) {
            return;
        }
        let wheelOffset: Int32 = 0;
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        if IsDefined(stateSys) {
            let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
            if slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
                wheelOffset = stateSys.GetSlotWheelOffset(slot);
            }
        }
        sys.ApplyWheelStanceToVehicle(veh, camberDeg, wheelOffset);
    }

    public static func ApplyWheelStanceToVehicle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, camberDeg: Int32, wheelOffsetStep: Int32) -> Void {
        if !IsDefined(veh) {
            return;
        }
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        let slot: Int32 = IsDefined(stateSys) ? stateSys.GetSlotForRecord(veh.GetRecordID()) : -1;
        let rCam: Int32 = sys.GetTuneAxlesUnlinked(veh, slot) ? sys.GetTuneRearCamber(veh, slot) : camberDeg;
        let rOff: Int32 = sys.GetTuneAxlesUnlinked(veh, slot) ? sys.GetTuneRearOffset(veh, slot) : wheelOffsetStep;
        let fRide: Int32 = sys.GetTuneFrontRideHeight(veh, slot);
        let rRide: Int32 = sys.GetTuneAxlesUnlinked(veh, slot) ? sys.GetTuneRearRideHeight(veh, slot) : fRide;
        sys.ApplyWheelStanceToVehicleDual(veh, camberDeg, rCam, wheelOffsetStep, rOff, fRide, rRide);
    }

    public static func ApplyWheelStanceToVehicleEx(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, camberDeg: Int32, wheelOffsetStep: Int32, rideHeightStep10mm: Int32) -> Void {
        sys.ApplyWheelStanceToVehicleDual(veh, camberDeg, camberDeg, wheelOffsetStep, wheelOffsetStep, rideHeightStep10mm, rideHeightStep10mm);
    }

    public static func ApplyWheelStanceToVehicleDual(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, fCamDeg: Int32, rCamDeg: Int32, fOffStep: Int32, rOffStep: Int32, fRideStep10mm: Int32, rRideStep10mm: Int32) -> Void {
        sys.ApplyWheelStanceToVehicleDualWithWheelieDelta(veh, fCamDeg, rCamDeg, fOffStep, rOffStep, fRideStep10mm, rRideStep10mm, 0.0, 0.0);
    }

    public static func ApplyDualStanceForVehicleWithWheelieDelta(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, wheelieFrontZ: Float, wheelieRearZ: Float) -> Void {
        if !IsDefined(veh) { return; }
        let fCam: Int32 = sys.GetTuneFrontCamber(veh, slot);
        let rCam: Int32 = sys.GetTuneRearCamber(veh, slot);
        let fOff: Int32 = sys.GetTuneFrontOffset(veh, slot);
        let rOff: Int32 = sys.GetTuneRearOffset(veh, slot);
        let fRide: Int32 = sys.GetTuneFrontRideHeight(veh, slot);
        let rRide: Int32 = sys.GetTuneRearRideHeight(veh, slot);
        sys.ApplyWheelStanceToVehicleDualWithWheelieDelta(veh, fCam, rCam, fOff, rOff, fRide, rRide, wheelieFrontZ, wheelieRearZ);
    }

    public static func ApplyDualStanceForVehicleWithWheeliePitch(
        sys: ref<Edgerunners2079GarageTuningSystem>,
        veh: ref<VehicleObject>,
        slot: Int32,
        wheeliePitchDeg: Float,
        rearAxleY: Float,
        rearAxleZ: Float,
        frontDroopZ: Float,
        frontLiftGain: Float,
        rearPlantGain: Float,
        bumperClearM: Float
    ) -> Void {
        if !IsDefined(veh) { return; }
        let fCam: Int32 = sys.GetTuneFrontCamber(veh, slot);
        let rCam: Int32 = sys.GetTuneRearCamber(veh, slot);
        let fOff: Int32 = sys.GetTuneFrontOffset(veh, slot);
        let rOff: Int32 = sys.GetTuneRearOffset(veh, slot);
        let fRide: Int32 = sys.GetTuneFrontRideHeight(veh, slot);
        let rRide: Int32 = sys.GetTuneRearRideHeight(veh, slot);
        sys.ApplyWheelStanceToVehicleDualWithWheeliePitch(
            veh, fCam, rCam, fOff, rOff, fRide, rRide,
            wheeliePitchDeg, rearAxleY, rearAxleZ, frontDroopZ, frontLiftGain, rearPlantGain, bumperClearM
        );
    }

    public static func ApplyWheelStanceToVehicleDualWithWheelieDelta(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, fCamDeg: Int32, rCamDeg: Int32, fOffStep: Int32, rOffStep: Int32, fRideStep10mm: Int32, rRideStep10mm: Int32, wheelieFrontZ: Float, wheelieRearZ: Float) -> Void {
        Edgerunners2079GarageTuningStanceOps.ApplyWheelStanceCore(
            sys, veh, fCamDeg, rCamDeg, fOffStep, rOffStep, fRideStep10mm, rRideStep10mm,
            wheelieFrontZ, wheelieRearZ, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0
        );
    }

    public static func ApplyWheelStanceToVehicleDualWithWheeliePitch(
        sys: ref<Edgerunners2079GarageTuningSystem>,
        veh: ref<VehicleObject>,
        fCamDeg: Int32,
        rCamDeg: Int32,
        fOffStep: Int32,
        rOffStep: Int32,
        fRideStep10mm: Int32,
        rRideStep10mm: Int32,
        wheeliePitchDeg: Float,
        rearAxleY: Float,
        rearAxleZ: Float,
        frontDroopZ: Float,
        frontLiftGain: Float,
        rearPlantGain: Float,
        bumperClearM: Float
    ) -> Void {
        if AbsF(wheeliePitchDeg) < 0.001 {
            Edgerunners2079GarageTuningStanceOps.ApplyWheelStanceCore(
                sys, veh, fCamDeg, rCamDeg, fOffStep, rOffStep, fRideStep10mm, rRideStep10mm,
                0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0
            );
            return;
        }
        Edgerunners2079GarageTuningStanceOps.ApplyWheelStanceCore(
            sys, veh, fCamDeg, rCamDeg, fOffStep, rOffStep, fRideStep10mm, rRideStep10mm,
            frontDroopZ, 0.0, wheeliePitchDeg, rearAxleY, rearAxleZ, frontLiftGain, rearPlantGain, bumperClearM
        );
    }

    private static func ApplyWheelStanceCore(
        sys: ref<Edgerunners2079GarageTuningSystem>,
        veh: ref<VehicleObject>,
        fCamDeg: Int32,
        rCamDeg: Int32,
        fOffStep: Int32,
        rOffStep: Int32,
        fRideStep10mm: Int32,
        rRideStep10mm: Int32,
        wheelieFrontZ: Float,
        wheelieRearZ: Float,
        wheeliePitchDeg: Float,
        rearAxleY: Float,
        rearAxleZ: Float,
        frontLiftGain: Float,
        rearPlantGain: Float,
        bumperClearM: Float
    ) -> Void {
        if !IsDefined(veh) {
            return;
        }
        let cFCam: Int32 = Clamp(fCamDeg, -30, 30);
        let cRCam: Int32 = Clamp(rCamDeg, -30, 30);
        let cFOff: Int32 = Clamp(fOffStep, -10, 40);
        let cROff: Int32 = Clamp(rOffStep, -10, 40);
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

        // Lateral wheel spacer polarity (-1.0 -> left -X outboard, right +X outboard; 5mm/step -> -50..+200mm)
        let kWheelOffsetOutboardSign: Float = -1.0;
        let fLatDelta: Float = Cast<Float>(cFOff) * 0.005 * kWheelOffsetOutboardSign;
        let rLatDelta: Float = Cast<Float>(cROff) * 0.005 * kWheelOffsetOutboardSign;
        lfOff.X += fLatDelta;
        rfOff.X -= fLatDelta;
        lbOff.X += rLatDelta;
        rbOff.X -= rLatDelta;

        // Exact per-axle visual tire outer radius from the ACTUALLY ENABLED tire mesh & axle-stand lift parity
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        let slot: Int32 = IsDefined(stateSys) ? stateSys.GetSlotForRecord(veh.GetRecordID()) : -1;
        let rimScF: Float = metric.rimScaleFront > 0.10 ? metric.rimScaleFront : (rFrontM * 0.8378 / 0.2995);
        let rimScR: Float = metric.rimScaleRear > 0.10 ? metric.rimScaleRear : (rRearM * 0.8378 / 0.2995);
        let rVisFront: Float = Edgerunners2079GarageTuningStanceOps.ComputeAxleVisualRadiusM(
            veh, false,
            sys.GetTuneFrontWheelSize(veh, slot), sys.GetTuneFrontTireSidewall(veh, slot),
            sys.GetTuneFrontRimStyle(veh, slot), sys.GetTuneFrontSpinnerStyle(veh, slot),
            rFrontM, rimScF
        );
        let rVisRear: Float = Edgerunners2079GarageTuningStanceOps.ComputeAxleVisualRadiusM(
            veh, true,
            sys.GetTuneRearWheelSize(veh, slot), sys.GetTuneRearTireSidewall(veh, slot),
            sys.GetTuneRearRimStyle(veh, slot), sys.GetTuneRearSpinnerStyle(veh, slot),
            rRearM, rimScR
        );
        let spawnedClass: Int32 = (slot >= 1 && slot <= 4 && IsDefined(stateSys)) ? stateSys.GetPhysicsRadiusClassFromRecord(veh.GetRecordID()) : 0;
        let spawnedMulF: Float = spawnedClass == 1 ? 0.85 : (spawnedClass == 2 ? 1.10 : (spawnedClass == 3 ? 1.32 : 1.0));
        let spawnedMulR: Float = spawnedMulF;
        if IsDefined(vRec) {
            let wds: wref<VehicleWheelDimensionsSetup_Record> = vRec.VehWheelDimensionsSetup();
            if IsDefined(wds) {
                let fp: wref<VehicleWheelDimensionsPreset_Record> = wds.FrontPreset();
                let bp: wref<VehicleWheelDimensionsPreset_Record> = wds.BackPreset();
                if IsDefined(fp) && fp.TireRadius() > 0.10 && spawnedClass > 0 {
                    spawnedMulF = ClampF(fp.TireRadius() / rFrontM, 0.70, 1.50);
                }
                if IsDefined(bp) && bp.TireRadius() > 0.10 && spawnedClass > 0 {
                    spawnedMulR = ClampF(bp.TireRadius() / rRearM, 0.70, 1.50);
                }
            }
        }
        let deltaRFront: Float = rVisFront - spawnedMulF * rFrontM;
        let deltaRRear: Float = rVisRear - spawnedMulR * rRearM;

        // True Asymmetric Front vs Rear Ride Height + Axle-Stand Tire Growth Lift via deformation_rig:
        // Positive tire growth lifts body + wheel_slots together (keeping wheels concentric in arches & tire bottom == 0.000m).
        // Widened appliedBody bounds (-max(0.12, r*0.68)..+0.90m) keep 0.65x ultra-thin and 1.25x knobby +500mm unclamped across all 98 chassis.
        let minFrontLift: Float = -MaxF(0.06, rFrontM * 0.48);
        let minRearLift: Float = -MaxF(0.06, rRearM * 0.48);
        let minFrontBodyLift: Float = -MaxF(0.12, rFrontM * 0.68);
        let minRearBodyLift: Float = -MaxF(0.12, rRearM * 0.68);
        let fLift: Float = ClampF(Cast<Float>(cFRide) * 0.010, minFrontLift, 0.50);
        let rLift: Float = ClampF(Cast<Float>(cRRide) * 0.010, minRearLift, 0.50);
        let appliedBodyF: Float = ClampF(fLift + deltaRFront, minFrontBodyLift, 0.90);
        let appliedBodyR: Float = ClampF(rLift + deltaRRear, minRearBodyLift, 0.90);
        let hasWheeliePitch: Bool = AbsF(wheeliePitchDeg) >= 0.001;
        let thetaRad: Float = hasWheeliePitch ? Deg2Rad(ClampF(wheeliePitchDeg, -3.0, 24.0)) : 0.0;
        let bumperClearZ: Float = 0.0;
        if hasWheeliePitch && thetaRad > 0.0 {
            let slamComp: Float = MaxF(0.0, -appliedBodyR * SinF(thetaRad) * 1.4);
            let hiAngleGuard: Float = bumperClearM * ClampF((wheeliePitchDeg - 14.0) / 6.0, 0.0, 1.0);
            bumperClearZ = slamComp + hiAngleGuard;
        }
        let staticAvgLift: Float = 0.0;
        let staticPitchRad: Float = 0.0;
        let staticPivotDz: Float = 0.0;
        let rig: wref<IPlacedComponent> = veh.FindComponentByName(n"deformation_rig") as IPlacedComponent;
        if IsDefined(rig) {
            let rigPos: Vector4;
            let rigRot: Quaternion;
            if !hasWheeliePitch {
                if AbsF(appliedBodyF) < 0.0005 && AbsF(appliedBodyR) < 0.0005 {
                    rigPos.X = 0.0; rigPos.Y = 0.0; rigPos.Z = 0.0; rigPos.W = 1.0;
                    rigRot.i = 0.0; rigRot.j = 0.0; rigRot.k = 0.0; rigRot.r = 1.0;
                } else {
                    let pitchCap: Float = sys.m_stancePitchCapRad > 0.01 ? ClampF(sys.m_stancePitchCapRad, 0.05, 0.35) : 0.28;
                    staticAvgLift = (appliedBodyF + appliedBodyR) * 0.5;
                    staticPitchRad = ClampF(AtanF(appliedBodyF - appliedBodyR, wbM), -pitchCap, pitchCap);
                    let pivY: Float = ClampF(sys.m_stancePivotY, -2.50, 2.50);
                    let pivZ: Float = ClampF(sys.m_stancePivotZ, -1.50, 1.50);
                    let cosP: Float = CosF(staticPitchRad);
                    let sinP: Float = SinF(staticPitchRad);
                    let pivDy: Float = pivY * (1.0 - cosP) + pivZ * sinP;
                    staticPivotDz = pivZ * (1.0 - cosP) - pivY * sinP;
                    let halfP: Float = staticPitchRad * 0.5;
                    rigPos.X = 0.0; rigPos.Y = pivDy; rigPos.Z = staticAvgLift + staticPivotDz; rigPos.W = 1.0;
                    rigRot.i = SinF(halfP); rigRot.j = 0.0; rigRot.k = 0.0; rigRot.r = CosF(halfP);
                }
                sys.m_lastAppliedAvgLiftM = staticAvgLift;
                sys.m_lastAppliedPitchRad = staticPitchRad;
                sys.m_lastAppliedRigPosY = rigPos.Y;
                sys.m_lastAppliedRigPosZ = rigPos.Z;
            } else {
                // Kinematic rear-hub pivot SE(3) invariant across chassis Z-origins (< 0.1mm parity):
                // Keeps rear hub (0, yRear, zRear) pinned on asphalt while lifting nose & front wheels cleanly!
                let avgLiftW: Float = (AbsF(appliedBodyF) < 0.0005 && AbsF(appliedBodyR) < 0.0005) ? 0.0 : ((appliedBodyF + appliedBodyR) * 0.5);
                let p0: Float = (AbsF(appliedBodyF) < 0.0005 && AbsF(appliedBodyR) < 0.0005) ? 0.0 : ClampF(AtanF(appliedBodyF - appliedBodyR, wbM), -0.28, 0.28);
                let pTotal: Float = ClampF(p0 + thetaRad, -0.35, 0.52);
                let halfPW: Float = pTotal * 0.5;
                let yRear: Float = rearAxleY < -0.20 ? ClampF(rearAxleY, -wbM * 0.85, -wbM * 0.25) : (-wbM * 0.50);
                let zRear: Float = ClampF(rearAxleZ, -1.20, 1.20);
                rigPos.X = 0.0;
                rigPos.Y = yRear * (CosF(p0) - CosF(pTotal)) + zRear * (SinF(pTotal) - SinF(p0));
                rigPos.Z = avgLiftW + yRear * (SinF(p0) - SinF(pTotal)) + zRear * (CosF(p0) - CosF(pTotal)) + bumperClearZ;
                rigPos.W = 1.0;
                rigRot.i = SinF(halfPW); rigRot.j = 0.0; rigRot.k = 0.0; rigRot.r = CosF(halfPW);
            }
            rig.SetLocalTransform(rigPos, rigRot);
        }

        // Compensate wheel bones in wheel_data so world tire bottom == 0.000m across all lift/slam/sidewall modes
        // During kinematic wheelie: front wheels lift with fenders (+ frontDroopZ + tunable frontLiftGain),
        // while rear wheels stay planted (- rearPlantGain * bumperClearZ).
        let wheelOffZF: Float = hasWheeliePitch
            ? ((deltaRFront - appliedBodyF) + wheelieFrontZ + (frontLiftGain * wbM * SinF(MaxF(0.0, thetaRad))))
            : (deltaRFront - appliedBodyF - staticPivotDz + wheelieFrontZ);
        let wheelOffZR: Float = hasWheeliePitch
            ? ((deltaRRear - appliedBodyR) - (rearPlantGain * bumperClearZ))
            : (deltaRRear - appliedBodyR - staticPivotDz + wheelieRearZ);
        rfOff.Z += wheelOffZF;
        lfOff.Z += wheelOffZF;
        rbOff.Z += wheelOffZR;
        lbOff.Z += wheelOffZR;
        feat.rightFrontCamberOffset = rfOff;
        feat.leftFrontCamberOffset = lfOff;
        feat.rightBackCamberOffset = rbOff;
        feat.leftBackCamberOffset = lbOff;
        AnimationControllerComponent.ApplyFeatureToReplicate(veh, n"wheel_data", feat);
        sys.SyncSpinnerWheelOffset(veh, cFOff);
        if !hasWheeliePitch {
            Edgerunners2079GarageTuningStanceOps.ApplyMountedDriverStanceBridgeCore(sys, veh, staticAvgLift, staticPitchRad);
        }
    }

    public static func WheelSizeToMultiplier(ws: Int32) -> Float {
        switch ws {
            case 3: return 0.65;
            case 1: return 0.85;
            case 2: return 1.10;
            case 4: return 1.25;
            default: return 1.00;
        }
    }

    public static func SetStanceDriverBridgeForTest(
        sys: ref<Edgerunners2079GarageTuningSystem>,
        pivotY: Float, pivotZ: Float, pitchCapRad: Float,
        camLiftGainZ: Float, camPitchGainY: Float, camPitchGainZ: Float, camPitchAngleGain: Float
    ) -> Void {
        sys.m_stancePivotY = ClampF(pivotY, -2.50, 2.50);
        sys.m_stancePivotZ = ClampF(pivotZ, -1.50, 1.50);
        sys.m_stancePitchCapRad = ClampF(pitchCapRad, 0.05, 0.35);
        sys.m_driverCamLiftGainZ = ClampF(camLiftGainZ, -1.50, 1.50);
        sys.m_driverCamPitchGainY = ClampF(camPitchGainY, -1.50, 1.50);
        sys.m_driverCamPitchGainZ = ClampF(camPitchGainZ, -1.50, 1.50);
        sys.m_driverCamPitchAngleGain = ClampF(camPitchAngleGain, -1.50, 1.50);
    }

    public static func ResetStanceDriverBridgeForTest(sys: ref<Edgerunners2079GarageTuningSystem>) -> Void {
        // Live GITL calibrated (F7): uniform lift tracks deformation_rig 1:1 (< 2mm);
        // -0.55 FPP pitch gain counters extreme unlinked rake skyward gaze while staying 0-op at 0 pitch.
        sys.m_stancePivotY = 0.0;
        sys.m_stancePivotZ = 0.0;
        sys.m_stancePitchCapRad = 0.28;
        sys.m_driverCamLiftGainZ = 0.0;
        sys.m_driverCamPitchGainY = 0.0;
        sys.m_driverCamPitchGainZ = 0.0;
        sys.m_driverCamPitchAngleGain = -0.55;
    }

    private static func ApplyMountedDriverStanceBridgeCore(
        sys: ref<Edgerunners2079GarageTuningSystem>,
        veh: ref<VehicleObject>,
        avgLift: Float,
        pitchRad: Float
    ) -> Void {
        if !IsDefined(veh) || !veh.IsPlayerDriver() {
            return;
        }
        let gi: GameInstance = sys.GetGarageGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        if !IsDefined(player) {
            return;
        }
        let cam: ref<FPPCameraComponent> = player.GetFPPCameraComponent();
        if !IsDefined(cam) {
            return;
        }
        let camOffY: Float = sys.m_driverCamPitchGainY * SinF(pitchRad);
        let camOffZ: Float = sys.m_driverCamLiftGainZ * avgLift + sys.m_driverCamPitchGainZ * (1.0 - CosF(pitchRad));
        let camPitch: Float = sys.m_driverCamPitchAngleGain * pitchRad;
        let hasDelta: Bool = AbsF(camOffY) > 0.0005 || AbsF(camOffZ) > 0.0005 || AbsF(camPitch) > 0.0005;
        if hasDelta {
            let pVec: Vector4;
            pVec.X = 0.0;
            pVec.Y = ClampF(camOffY, -0.80, 0.80);
            pVec.Z = ClampF(camOffZ, -0.80, 0.80);
            pVec.W = 0.0;
            let halfC: Float = ClampF(camPitch, -0.40, 0.40) * 0.5;
            let qCam: Quaternion;
            qCam.i = SinF(halfC);
            qCam.j = 0.0;
            qCam.k = 0.0;
            qCam.r = CosF(halfC);
            cam.SetLocalPosition(pVec);
            cam.SetLocalOrientation(qCam);
            sys.m_driverBridgeAppliedCam = true;
        } else if sys.m_driverBridgeAppliedCam {
            Edgerunners2079GarageTuningStanceOps.ClearMountedDriverStanceBridge(sys);
        }
    }

    public static func ApplyMountedDriverStanceBridge(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>) -> Void {
        if !IsDefined(veh) {
            return;
        }
        Edgerunners2079GarageTuningStanceOps.ApplyMountedDriverStanceBridgeCore(sys, veh, sys.m_lastAppliedAvgLiftM, sys.m_lastAppliedPitchRad);
    }

    public static func ClearMountedDriverStanceBridge(sys: ref<Edgerunners2079GarageTuningSystem>) -> Void {
        if !sys.m_driverBridgeAppliedCam {
            return;
        }
        sys.m_driverBridgeAppliedCam = false;
        let player: ref<PlayerPuppet> = GetPlayer(sys.GetGarageGameInstance());
        if !IsDefined(player) {
            return;
        }
        let cam: ref<FPPCameraComponent> = player.GetFPPCameraComponent();
        if IsDefined(cam) {
            let zeroPos: Vector4;
            zeroPos.X = 0.0; zeroPos.Y = 0.0; zeroPos.Z = 0.0; zeroPos.W = 0.0;
            let idRot: Quaternion;
            idRot.i = 0.0; idRot.j = 0.0; idRot.k = 0.0; idRot.r = 1.0;
            cam.SetLocalPosition(zeroPos);
            cam.SetLocalOrientation(idRot);
        }
    }

    private static func FormatVec4Json(v: Vector4) -> String {
        return "[" + FloatToStringPrec(v.X, 4) + "," + FloatToStringPrec(v.Y, 4) + "," + FloatToStringPrec(v.Z, 4) + "]";
    }

    public static func GetStanceDriverSeatTelemetryJson(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>) -> String {
        if !IsDefined(veh) {
            return "{}";
        }
        let gi: GameInstance = sys.GetGarageGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        let vehW: Vector4 = veh.GetWorldPosition();
        let rigLoc: Vector4;
        let rigW: Vector4;
        let rigPitchDeg: Float = 0.0;
        let rig: wref<IPlacedComponent> = veh.FindComponentByName(n"deformation_rig") as IPlacedComponent;
        if IsDefined(rig) {
            rigLoc = rig.GetLocalPosition();
            let rigMat: Matrix = rig.GetLocalToWorld();
            rigW = Matrix.GetTranslation(rigMat);
            let rigQ: Quaternion = rig.GetLocalOrientation();
            rigPitchDeg = Rad2Deg(2.0 * AtanF(rigQ.i, rigQ.r));
        }
        let slotsW: Vector4;
        let seatW: Vector4;
        let hasSeat: Bool = false;
        let slotsComp: wref<SlotComponent> = veh.FindComponentByName(n"vehicle_slots") as SlotComponent;
        if IsDefined(slotsComp) {
            let smat: Matrix = slotsComp.GetLocalToWorld();
            slotsW = Matrix.GetTranslation(smat);
            let seatXf: WorldTransform;
            if slotsComp.GetSlotTransform(n"seat_front_left", seatXf) {
                hasSeat = true;
                seatW = WorldPosition.ToVector4(WorldTransform.GetWorldPosition(seatXf));
            }
        }
        let plW: Vector4;
        let camLoc: Vector4;
        let camW: Vector4;
        let isMounted: Bool = false;
        if IsDefined(player) {
            plW = player.GetWorldPosition();
            isMounted = veh.IsPlayerDriver() || veh.IsPlayerMounted();
            let cam: ref<FPPCameraComponent> = player.GetFPPCameraComponent();
            if IsDefined(cam) {
                camLoc = cam.GetLocalPosition();
                let cmat: Matrix = cam.GetLocalToWorld();
                camW = Matrix.GetTranslation(cmat);
            }
        }
        let isTpp: Bool = false;
        let camMgr: ref<VehicleCameraManager> = veh.GetCameraManager();
        if IsDefined(camMgr) {
            isTpp = camMgr.IsTPPActive();
        }
        let out: String = "{";
        out += "\"vehW\":" + Edgerunners2079GarageTuningStanceOps.FormatVec4Json(vehW);
        out += ",\"rigLoc\":" + Edgerunners2079GarageTuningStanceOps.FormatVec4Json(rigLoc);
        out += ",\"rigW\":" + Edgerunners2079GarageTuningStanceOps.FormatVec4Json(rigW);
        out += ",\"rigPitchDeg\":" + FloatToStringPrec(rigPitchDeg, 3);
        out += ",\"slotsW\":" + Edgerunners2079GarageTuningStanceOps.FormatVec4Json(slotsW);
        out += ",\"hasSeat\":" + (hasSeat ? "true" : "false");
        out += ",\"seatW\":" + Edgerunners2079GarageTuningStanceOps.FormatVec4Json(seatW);
        out += ",\"plW\":" + Edgerunners2079GarageTuningStanceOps.FormatVec4Json(plW);
        out += ",\"camLoc\":" + Edgerunners2079GarageTuningStanceOps.FormatVec4Json(camLoc);
        out += ",\"camW\":" + Edgerunners2079GarageTuningStanceOps.FormatVec4Json(camW);
        out += ",\"isMounted\":" + (isMounted ? "true" : "false");
        out += ",\"isTpp\":" + (isTpp ? "true" : "false");
        out += ",\"avgLiftM\":" + FloatToStringPrec(sys.m_lastAppliedAvgLiftM, 4);
        out += ",\"pitchRad\":" + FloatToStringPrec(sys.m_lastAppliedPitchRad, 4);
        out += "}";
        return out;
    }

    private static func ComputeAxleVisualRadiusM(
        veh: ref<VehicleObject>, isRear: Bool,
        targetWs: Int32, targetSw: Int32, targetRs: Int32, targetSp: Int32,
        rStockM: Float, rimSc: Float
    ) -> Float {
        let vc: ref<VehicleComponent> = IsDefined(veh) ? veh.GetVehicleComponent() : null;
        if !IsDefined(vc) {
            return rStockM;
        }
        let combo: Cb2079ResolvedAxleWheelCombo = vc.Cb2079ResolveEffectiveAxleWheelCombo(isRear, targetWs, targetSw, targetRs, targetSp);
        if combo.effSw >= 1 {
            let tswRefR: Float = combo.effSw == 1 ? 0.3140 : (combo.effSw == 2 ? 0.3926 : 0.4850);
            return combo.wsMul * tswRefR * rimSc;
        }
        return combo.wsMul * rStockM;
    }

    private static func ResolveComboForTuneAxle(
        sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, axle: Int32
    ) -> Cb2079ResolvedAxleWheelCombo {
        let unlinked: Bool = sys.GetTuneAxlesUnlinked(veh, slot);
        let isRear: Bool = unlinked && (axle == 1);
        let reqWs: Int32 = isRear ? sys.GetTuneRearWheelSize(veh, slot) : sys.GetTuneFrontWheelSize(veh, slot);
        let reqSw: Int32 = isRear ? sys.GetTuneRearTireSidewall(veh, slot) : sys.GetTuneFrontTireSidewall(veh, slot);
        let reqRs: Int32 = isRear ? sys.GetTuneRearRimStyle(veh, slot) : sys.GetTuneFrontRimStyle(veh, slot);
        let reqSp: Int32 = isRear ? sys.GetTuneRearSpinnerStyle(veh, slot) : sys.GetTuneFrontSpinnerStyle(veh, slot);
        let liveVeh: ref<VehicleObject> = IsDefined(veh) ? veh : ((slot >= 0 && slot <= Cb2079Facts.MaxSlot()) ? sys.ResolveLiveVehicleForSlot(slot) : null);
        if IsDefined(liveVeh) {
            let vc: ref<VehicleComponent> = liveVeh.GetVehicleComponent();
            if IsDefined(vc) {
                return vc.Cb2079ResolveEffectiveAxleWheelCombo(isRear, reqWs, reqSw, reqRs, reqSp);
            }
        }
        let fallback: Cb2079ResolvedAxleWheelCombo;
        fallback.effWs = Clamp(reqWs, 0, 4);
        fallback.effSw = Clamp(reqSw, 0, 3);
        fallback.effRs = Clamp(reqRs, 0, 8);
        fallback.effSp = Clamp(reqSp, 0, 6);
        fallback.wsMul = Edgerunners2079GarageTuningStanceOps.WheelSizeToMultiplier(fallback.effWs);
        fallback.hasWheelOnAxle = true;
        return fallback;
    }

    public static func GetEffectiveAxleWheelSize(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, axle: Int32) -> Int32 {
        let c: Cb2079ResolvedAxleWheelCombo = Edgerunners2079GarageTuningStanceOps.ResolveComboForTuneAxle(sys, veh, slot, axle);
        return c.effWs;
    }

    public static func GetEffectiveAxleRimStyle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, axle: Int32) -> Int32 {
        let c: Cb2079ResolvedAxleWheelCombo = Edgerunners2079GarageTuningStanceOps.ResolveComboForTuneAxle(sys, veh, slot, axle);
        return c.effRs;
    }

    public static func GetEffectiveAxleTireSidewall(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, axle: Int32) -> Int32 {
        let c: Cb2079ResolvedAxleWheelCombo = Edgerunners2079GarageTuningStanceOps.ResolveComboForTuneAxle(sys, veh, slot, axle);
        return c.effSw;
    }

    public static func SetSlotRideHeightMm5(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, step10mm: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > Cb2079Facts.MaxSlot() {
            return false;
        }
        let clamped: Int32 = Clamp(step10mm, -25, 50);
        stateSys.SetSlotRideHeightMm5(slot, clamped);
        if !stateSys.GetSlotAxlesUnlinked(slot) {
            stateSys.SetSlotRearRideHeightMm5(slot, clamped);
        }
        let liveVeh: ref<VehicleObject> = sys.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            sys.ApplyDualStanceForVehicle(liveVeh, slot);
        }
        return true;
    }

    public static func AdjustSlotRideHeightMm5(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, delta: Int32) -> Int32 {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > Cb2079Facts.MaxSlot() {
            return 0;
        }
        let nextVal: Int32 = Clamp(stateSys.GetSlotRideHeightMm5(slot) + delta, -25, 50);
        sys.SetSlotRideHeightMm5(slot, nextVal);
        return nextVal;
    }

    public static func SetSlotSpinnerStyle(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, style: Int32) -> Bool {
        return Edgerunners2079GarageTuningStanceOps.SetSlotAxleSpinnerStyle(sys, slot, 0, style);
    }

    public static func SetSlotAxleSpinnerStyle(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, axle: Int32, style: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > Cb2079Facts.MaxSlot() || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let clamped: Int32 = Clamp(style, 0, 6);
        let unlinked: Bool = stateSys.GetSlotAxlesUnlinked(slot);
        let isRear: Bool = unlinked && axle == 1;
        let liveVeh: ref<VehicleObject> = sys.ResolveLiveVehicleForSlot(slot);
        if clamped > 0 && IsDefined(liveVeh) {
            let vcCheck: ref<VehicleComponent> = liveVeh.GetVehicleComponent();
            if IsDefined(vcCheck) && !vcCheck.Cb2079HasSpinnerStyleForAxle(clamped, isRear) {
                return false;
            }
        }
        if !unlinked {
            stateSys.SetSlotSpinnerStyle(slot, clamped);
            stateSys.SetSlotRearSpinnerStyle(slot, clamped);
        } else if axle == 1 {
            stateSys.SetSlotRearSpinnerStyle(slot, clamped);
        } else {
            stateSys.SetSlotSpinnerStyle(slot, clamped);
        }
        if IsDefined(liveVeh) {
            sys.ApplyWheelSizeForSlotToVehicle(liveVeh, slot);
        }
        return true;
    }

    public static func SetSlotSpinnerSpeedPct(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, pct: Int32) -> Bool {
        return Edgerunners2079GarageTuningStanceOps.SetSlotAxleSpinnerSpeedPct(sys, slot, 0, pct);
    }

    public static func SetSlotAxleSpinnerSpeedPct(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, axle: Int32, pct: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > Cb2079Facts.MaxSlot() {
            return false;
        }
        let clamped: Int32 = Clamp(pct, -300, 300);
        let unlinked: Bool = stateSys.GetSlotAxlesUnlinked(slot);
        if !unlinked {
            stateSys.SetSlotSpinnerSpeedPct(slot, clamped);
            stateSys.SetSlotRearSpinnerSpeedPct(slot, clamped);
        } else if axle == 1 {
            stateSys.SetSlotRearSpinnerSpeedPct(slot, clamped);
        } else {
            stateSys.SetSlotSpinnerSpeedPct(slot, clamped);
        }
        return true;
    }

    public static func AdjustSlotSpinnerSpeedPct(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, deltaPct: Int32) -> Int32 {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > Cb2079Facts.MaxSlot() {
            return 100;
        }
        let nextVal: Int32 = Clamp(stateSys.GetSlotSpinnerSpeedPct(slot) + deltaPct, -300, 300);
        stateSys.SetSlotSpinnerSpeedPct(slot, nextVal);
        return nextVal;
    }

    public static func GetWheelOffsetDisplayName(sys: ref<Edgerunners2079GarageTuningSystem>, offsetStep: Int32) -> String {
        let clamped: Int32 = Clamp(offsetStep, -10, 40);
        let mm: Int32 = clamped * 5;
        if clamped > 0 {
            return "+" + IntToString(mm) + "mm (POKE)";
        }
        if clamped < 0 {
            return IntToString(mm) + "mm (TUCK)";
        }
        return "0mm (STOCK)";
    }

    public static func SetSlotWheelOffset(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, offsetStep: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > Cb2079Facts.MaxSlot() {
            return false;
        }
        let clamped: Int32 = Clamp(offsetStep, -10, 40);
        stateSys.SetSlotWheelOffset(slot, clamped);
        if !stateSys.GetSlotAxlesUnlinked(slot) {
            stateSys.SetSlotRearWheelOffset(slot, clamped);
        }
        let liveVeh: ref<VehicleObject> = sys.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            sys.ApplyDualStanceForVehicle(liveVeh, slot);
        }
        return true;
    }

    public static func AdjustSlotWheelOffset(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, delta: Int32) -> Int32 {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > Cb2079Facts.MaxSlot() {
            return 0;
        }
        let nextVal: Int32 = Clamp(stateSys.GetSlotWheelOffset(slot) + delta, -10, 40);
        sys.SetSlotWheelOffset(slot, nextVal);
        return nextVal;
    }

    public static func GetBodykitMaxIndex(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32) -> Int32 {
        if slot >= 0 && slot <= 4 {
            return 5;
        }
        return 3;
    }

    public static func GetBodykitDisplayName(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, kitIdx: Int32) -> String {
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

    public static func CycleBodykitAppearance(sys: ref<Edgerunners2079GarageTuningSystem>) -> Int32 {
        let gi: GameInstance = sys.GetGarageGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        let veh: ref<VehicleObject> = sys.GetActivePlayerVehicle();
        if !IsDefined(veh) || !IsDefined(stateSys) {
            return 0;
        }
        let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
        if slot < 0 {
            return 0;
        }
        let modCount: Int32 = sys.GetBodykitMaxIndex(slot) + 1;
        let nextKit: Int32 = (stateSys.GetFact(Cb2079Facts.SlotBodykit(slot)) + 1) % modCount;
        stateSys.SetFact(Cb2079Facts.SlotBodykit(slot), nextKit);
        sys.ApplyBodykitToVehicle(veh, slot, nextKit);
        if IsDefined(hudSys) {
            hudSys.ShowBanner("BODYKIT: " + sys.GetBodykitDisplayName(slot, nextKit));
        }
        return nextKit;
    }

    public static func ApplyBodykitToVehicle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, kitIdx: Int32) -> Void {
        if !IsDefined(veh) {
            return;
        }
        if kitIdx <= 0 {
            let rec: wref<Vehicle_Record> = TweakDBInterface.GetVehicleRecord(veh.GetRecordID());
            if IsDefined(rec) && NotEquals(rec.AppearanceName(), n"") {
                if Equals(veh.GetCurrentAppearanceName(), rec.AppearanceName()) {
                    return;
                }
                let gi0: GameInstance = sys.GetGarageGameInstance();
                let nowSim0: Float = EngineTime.ToFloat(GameInstance.GetSimTime(gi0));
                sys.m_appSwapVehicle = veh;
                sys.m_appSwapGuardUntilSim = nowSim0 + 0.30;
                veh.ScheduleAppearanceChange(rec.AppearanceName());
                let stateSys0: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi0);
                let ps0: ref<VehicleComponentPS> = veh.GetVehiclePS();
                let hoodOpen0: Bool = IsDefined(ps0) && Equals(ps0.GetDoorState(EVehicleDoor.hood), VehicleDoorState.Open);
                let camberLvl0: Int32 = (IsDefined(stateSys0) && slot >= 0 && slot <= Cb2079Facts.MaxSlot()) ? stateSys0.GetSlotCamber(slot) : 0;
                let wheelOff0: Int32 = (IsDefined(stateSys0) && slot >= 0 && slot <= Cb2079Facts.MaxSlot()) ? stateSys0.GetSlotWheelOffset(slot) : 0;
                let ugPreset0: Int32 = 0;
                if IsDefined(stateSys0) && slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
                    ugPreset0 = stateSys0.GetSlotLightChannel(slot, 3);
                    if ugPreset0 <= 0 {
                        ugPreset0 = stateSys0.GetFact(Cb2079Facts.SlotLightPreset(slot));
                    }
                }
                if camberLvl0 != 0 || wheelOff0 != 0 || ugPreset0 > 0 || hoodOpen0 || (slot >= 0 && slot <= Cb2079Facts.MaxSlot()) {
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
            let gi: GameInstance = sys.GetGarageGameInstance();
            let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(gi));
            if Equals(sys.m_spinnerVehicle, veh) {
                sys.InvalidateSpinnerComponentCache();
            }
            sys.m_appSwapVehicle = veh;
            sys.m_appSwapGuardUntilSim = nowSim + 0.30;
            veh.ScheduleAppearanceChange(appName);
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
            let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
            let hoodOpen: Bool = IsDefined(ps) && Equals(ps.GetDoorState(EVehicleDoor.hood), VehicleDoorState.Open);
            let camberLvl: Int32 = 0;
            let wheelOff: Int32 = 0;
            let ugPreset: Int32 = 0;
            if IsDefined(stateSys) && slot >= 0 && slot <= Cb2079Facts.MaxSlot() {
                camberLvl = stateSys.GetSlotCamber(slot);
                wheelOff = stateSys.GetSlotWheelOffset(slot);
                ugPreset = stateSys.GetSlotLightChannel(slot, 3);
                if ugPreset <= 0 {
                    ugPreset = stateSys.GetFact(Cb2079Facts.SlotLightPreset(slot));
                }
            }
            if camberLvl != 0 || wheelOff != 0 || ugPreset > 0 || hoodOpen || (slot >= 0 && slot <= Cb2079Facts.MaxSlot()) {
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

    public static func GetStanceDisplayName(sys: ref<Edgerunners2079GarageTuningSystem>, stance: Int32) -> String {
        switch stance {
            case 1: return "SLAMMED";
            case 2: return "LIFTED";
            default: return "STOCK";
        }
    }

    public static func SwapSlotVehicleRecord(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, nextRec: String, bannerOnUnmounted: String) -> Void {
        let gi: GameInstance = sys.GetGarageGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) {
            return;
        }
        let mountedVeh: ref<VehicleObject> = sys.GetActivePlayerVehicle();
        let isMountedInSlot: Bool = IsDefined(mountedVeh) && stateSys.GetSlotForRecord(mountedVeh.GetRecordID()) == slot;
        let liveVeh: ref<VehicleObject> = sys.ResolveLiveVehicleForSlot(slot);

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

    public static func SetSlotStancePreset(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, stance: Int32) -> Bool {
        return Edgerunners2079GarageTuningStanceOps.SetSlotAxleStancePreset(sys, sys.ResolveLiveVehicleForSlot(slot), slot, 0, stance);
    }

    public static func SetSlotAxleStancePreset(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32, axle: Int32, stance: Int32) -> Bool {
        let gi: GameInstance = sys.GetGarageGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let clamped: Int32 = Clamp(stance, 0, 2);
        let syncedRh: Int32 = clamped == 1 ? -6 : (clamped == 2 ? 11 : 0);
        let liveVeh: ref<VehicleObject> = IsDefined(veh) ? veh : ((slot >= 0 && slot <= Cb2079Facts.MaxSlot()) ? sys.ResolveLiveVehicleForSlot(slot) : null);
        // When axles are unlinked, Quick Stance applies ride-height strictly to the active editAxle via live deformation_rig/wheel_data
        if sys.GetTuneAxlesUnlinked(liveVeh, slot) {
            return sys.SetTuneRideHeight(liveVeh, slot, axle, syncedRh);
        }
        if !IsDefined(stateSys) || slot < 1 || slot > 4 || stateSys.IsSlotLostOrImpounded(slot) {
            return sys.SetTuneRideHeight(liveVeh, slot, axle, syncedRh);
        }
        stateSys.SetFact(Cb2079Facts.SlotStance(slot), clamped);
        stateSys.SetSlotRideHeightMm5(slot, syncedRh);
        stateSys.SetSlotRearRideHeightMm5(slot, syncedRh);

        let curTier: Int32 = stateSys.GetSlotTier(slot);
        let curWs: Int32 = stateSys.GetSlotWheelSize(slot);
        let curSw: Int32 = stateSys.GetSlotTireSidewall(slot);
        let nextRec: String = stateSys.GetRecordStringForSlotConfig(slot, curTier, clamped, curWs, curSw);
        if IsDefined(liveVeh) {
            sys.ApplyDualStanceForVehicle(liveVeh, slot);
        }
        sys.SwapSlotVehicleRecord(slot, nextRec, "STANCE: " + sys.GetStanceDisplayName(clamped) + " - RE-SUMMON FOR RIDE HEIGHT");
        return true;
    }

    public static func GetWheelSizeDisplayName(sys: ref<Edgerunners2079GarageTuningSystem>, ws: Int32) -> String {
        switch ws {
            case 3: return "TINY (0.65x)";
            case 1: return "SMALL (0.85x)";
            case 2: return "BIG (1.10x)";
            case 4: return "XL (1.25x)";
            default: return "STOCK (1.00x)";
        }
    }

    public static func GetWheelSizeShortLabel(ws: Int32) -> String {
        switch ws {
            case 3: return "0.65x";
            case 1: return "0.85x";
            case 2: return "1.1x";
            case 4: return "1.25x";
            default: return "1.0x";
        }
    }

    public static func GetTireSidewallDisplayName(sys: ref<Edgerunners2079GarageTuningSystem>, sw: Int32) -> String {
        switch sw {
            case 1: return "ULTRA THIN";
            case 2: return "THICK";
            case 3: return "KNOBBY OFF-ROAD";
            default: return "NORMAL";
        }
    }

    public static func GetRimStyleDisplayName(sys: ref<Edgerunners2079GarageTuningSystem>, rs: Int32) -> String {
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

    public static func GetDecalStyleName(sys: ref<Edgerunners2079GarageTuningSystem>, style: Int32) -> String {
        switch style {
            case 1: return "RACING STRIPES";
            case 2: return "NUMBER PLATE 79";
            case 3: return "CYBER EMBLEM";
            case 4: return "DRIFT SLASH";
            default: return "NONE";
        }
    }

    public static func GetDecalSizeName(sys: ref<Edgerunners2079GarageTuningSystem>, sizeIdx: Int32) -> String {
        switch sizeIdx {
            case 1: return "SM (0.75x)";
            case 2: return "LG (1.18x)";
            default: return "MD (1.00x)";
        }
    }

    public static func GetDecalZoneName(sys: ref<Edgerunners2079GarageTuningSystem>, zone: Int32) -> String {
        switch zone {
            case 1: return "ROOF";
            case 2: return "LEFT DOOR";
            case 3: return "RIGHT DOOR";
            default: return "HOOD";
        }
    }

    public static func ApplyDecalsForSlotToVehicle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Void {
        if !IsDefined(veh) || slot < 0 || slot > Cb2079Facts.MaxSlot() {
            return;
        }
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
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

    public static func ApplyWheelSizeForSlotToVehicle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, slot: Int32) -> Void {
        if !IsDefined(veh) || slot < 0 || slot > Cb2079Facts.MaxSlot() {
            return;
        }
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
        if !IsDefined(stateSys) || !IsDefined(vc) {
            return;
        }
        let fWs: Int32 = stateSys.GetSlotWheelSize(slot);
        let fSw: Int32 = stateSys.GetSlotTireSidewall(slot);
        let fRs: Int32 = stateSys.GetSlotRimStyle(slot);
        let fSp: Int32 = stateSys.GetSlotSpinnerStyle(slot);
        let rWs: Int32 = stateSys.GetSlotRearWheelSize(slot);
        let rSw: Int32 = stateSys.GetSlotRearTireSidewall(slot);
        let rRs: Int32 = stateSys.GetSlotRearRimStyle(slot);
        let rSp: Int32 = stateSys.GetSlotRearSpinnerStyle(slot);
        if (slot >= 1 && slot <= 4) || vc.Cb2079HasCustomWheelHardware() || vc.Cb2079HasWheelSizeHardware() || vc.Cb2079HasSpinnerComponents() {
            vc.Cb2079ApplyWheelAndSidewallDual(slot, fWs, fSw, fRs, fSp, rWs, rSw, rRs, rSp);
        }
        let hasAnySp: Bool = (fSp > 0 && vc.Cb2079HasSpinnerStyleForAxle(fSp, false)) || (rSp > 0 && vc.Cb2079HasSpinnerStyleForAxle(rSp, true));
        if hasAnySp {
            sys.InvalidateSpinnerComponentCache();
            sys.EnsureSpinnerLoopForVehicle(veh);
        } else if Equals(sys.m_spinnerVehicle, veh) {
            sys.StopSpinnerTickLoop();
        }
        sys.ApplyDualStanceForVehicle(veh, slot);
    }

    public static func SetSlotStockDecalsEnabled(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, enabled: Bool) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > Cb2079Facts.MaxSlot() {
            return false;
        }
        stateSys.SetSlotStockDecalsEnabled(slot, enabled);
        let liveVeh: ref<VehicleObject> = sys.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            let paintIdx: Int32 = stateSys.GetSlotPaint(slot);
            if paintIdx > 0 {
                sys.ApplyPaintPresetToVehicle(liveVeh, paintIdx);
            } else {
                let vc: ref<VehicleComponent> = liveVeh.GetVehicleComponent();
                if IsDefined(vc) {
                    vc.Cb2079SetStockDecalsEnabled(enabled);
                }
            }
        }
        return true;
    }

    public static func SetSlotDecalStyle(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, style: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        if !IsDefined(stateSys) || slot < 1 || slot > 4 {
            return false;
        }
        let clamped: Int32 = Clamp(style, 0, 4);
        stateSys.SetFact(Cb2079Facts.SlotDecal(slot), clamped);
        let liveVeh: ref<VehicleObject> = sys.ResolveLiveVehicleForSlot(slot);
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

    public static func SetSlotDecalSize(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, sizeIdx: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        if !IsDefined(stateSys) || slot < 1 || slot > 4 {
            return false;
        }
        stateSys.SetFact(Cb2079Facts.SlotDecalSize(slot), Clamp(sizeIdx, 0, 2));
        let liveVeh: ref<VehicleObject> = sys.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            sys.ApplyDecalsForSlotToVehicle(liveVeh, slot);
        }
        return true;
    }

    public static func SetSlotDecalZone(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, zone: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        if !IsDefined(stateSys) || slot < 1 || slot > 4 {
            return false;
        }
        stateSys.SetFact(Cb2079Facts.SlotDecalZone(slot), Clamp(zone, 0, 3));
        stateSys.ResetSlotDecalTransform(slot);
        let liveVeh: ref<VehicleObject> = sys.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            sys.ApplyDecalsForSlotToVehicle(liveVeh, slot);
        }
        return true;
    }

    // axis: 0=U, 1=V, 2=N, 3=ROT (direct value setter for clickable stepped sliders)
    public static func SetSlotDecalAxis(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, axis: Int32, targetVal: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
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
        let liveVeh: ref<VehicleObject> = sys.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            sys.ApplyDecalsForSlotToVehicle(liveVeh, slot);
        }
        return true;
    }

    // axis: 0=U, 1=V, 2=N, 3=ROT
    public static func NudgeSlotDecal(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, axis: Int32, delta: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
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
        let liveVeh: ref<VehicleObject> = sys.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            sys.ApplyDecalsForSlotToVehicle(liveVeh, slot);
        }
        return true;
    }

    public static func ResetSlotDecalPosition(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        if !IsDefined(stateSys) || slot < 1 || slot > 4 {
            return false;
        }
        stateSys.ResetSlotDecalTransform(slot);
        let liveVeh: ref<VehicleObject> = sys.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            sys.ApplyDecalsForSlotToVehicle(liveVeh, slot);
        }
        return true;
    }

    public static func SetSlotWheelSizePreset(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, wheelSize: Int32) -> Bool {
        return Edgerunners2079GarageTuningStanceOps.SetSlotAxleWheelSizePreset(sys, slot, 0, wheelSize);
    }

    public static func SetSlotAxleWheelSizePreset(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, axle: Int32, wheelSize: Int32) -> Bool {
        let gi: GameInstance = sys.GetGarageGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) || slot < 0 || slot > Cb2079Facts.MaxSlot() || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let clamped: Int32 = Clamp(wheelSize, 0, 4);
        let unlinked: Bool = stateSys.GetSlotAxlesUnlinked(slot);
        if !unlinked {
            stateSys.SetSlotWheelSize(slot, clamped);
            stateSys.SetSlotRearWheelSize(slot, clamped);
        } else if axle == 1 {
            stateSys.SetSlotRearWheelSize(slot, clamped);
        } else {
            stateSys.SetSlotWheelSize(slot, clamped);
        }

        let liveVeh: ref<VehicleObject> = sys.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            sys.RepairFlatTiresOnVehicle(liveVeh);
            sys.ApplyWheelSizeForSlotToVehicle(liveVeh, slot);
        }
        if slot >= 1 && slot <= 4 && !unlinked {
            let curTier: Int32 = stateSys.GetSlotTier(slot);
            let curStance: Int32 = stateSys.GetSlotStance(slot);
            let curSw: Int32 = stateSys.GetSlotTireSidewall(slot);
            let effWs: Int32 = Edgerunners2079GarageTuningStanceOps.GetEffectiveAxleWheelSize(sys, liveVeh, slot, 0);
            let nextRec: String = stateSys.GetRecordStringForSlotConfig(slot, curTier, curStance, effWs, curSw);
            sys.SwapSlotVehicleRecord(slot, nextRec, "RIM SIZE: " + sys.GetWheelSizeDisplayName(effWs) + " (RE-SUMMON FOR PHYSICS)");
        }
        return true;
    }

    public static func SetSlotTireSidewallPreset(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, sidewall: Int32) -> Bool {
        return Edgerunners2079GarageTuningStanceOps.SetSlotAxleTireSidewallPreset(sys, slot, 0, sidewall);
    }

    public static func SetSlotAxleTireSidewallPreset(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, axle: Int32, sidewall: Int32) -> Bool {
        let gi: GameInstance = sys.GetGarageGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) || slot < 0 || slot > Cb2079Facts.MaxSlot() || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let clamped: Int32 = Clamp(sidewall, 0, 3);
        let unlinked: Bool = stateSys.GetSlotAxlesUnlinked(slot);
        if !unlinked {
            stateSys.SetSlotTireSidewall(slot, clamped);
            stateSys.SetSlotRearTireSidewall(slot, clamped);
        } else if axle == 1 {
            stateSys.SetSlotRearTireSidewall(slot, clamped);
        } else {
            stateSys.SetSlotTireSidewall(slot, clamped);
        }

        let liveVeh: ref<VehicleObject> = sys.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            sys.RepairFlatTiresOnVehicle(liveVeh);
            sys.ApplyWheelSizeForSlotToVehicle(liveVeh, slot);
        }
        if slot >= 1 && slot <= 4 && !unlinked {
            let curTier: Int32 = stateSys.GetSlotTier(slot);
            let curStance: Int32 = stateSys.GetSlotStance(slot);
            let effWs: Int32 = Edgerunners2079GarageTuningStanceOps.GetEffectiveAxleWheelSize(sys, liveVeh, slot, 0);
            let nextRec: String = stateSys.GetRecordStringForSlotConfig(slot, curTier, curStance, effWs, clamped);
            sys.SwapSlotVehicleRecord(slot, nextRec, "TIRE SIDEWALL: " + sys.GetTireSidewallDisplayName(clamped));
        }
        return true;
    }

    public static func SetSlotRimStyle(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, rimStyle: Int32) -> Bool {
        return Edgerunners2079GarageTuningStanceOps.SetSlotAxleRimStyle(sys, slot, 0, rimStyle);
    }

    public static func SetSlotAxleRimStyle(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, axle: Int32, rimStyle: Int32) -> Bool {
        let gi: GameInstance = sys.GetGarageGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) || slot < 0 || slot > Cb2079Facts.MaxSlot() || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let clamped: Int32 = Clamp(rimStyle, 0, 8);
        let unlinked: Bool = stateSys.GetSlotAxlesUnlinked(slot);
        if !unlinked {
            stateSys.SetSlotRimStyle(slot, clamped);
            stateSys.SetSlotRearRimStyle(slot, clamped);
            if clamped == 0 {
                // Clear spinner overlay when reverting to OEM STOCK so effRs==0 && sp>0 never traps DUB/Cyber barrels
                stateSys.SetSlotSpinnerStyle(slot, 0);
                stateSys.SetSlotRearSpinnerStyle(slot, 0);
            } else {
                let curSp: Int32 = stateSys.GetSlotSpinnerStyle(slot);
                if curSp == 0 && (clamped == 5 || clamped == 6) {
                    let autoSp: Int32 = clamped == 5 ? 1 : 2;
                    stateSys.SetSlotSpinnerStyle(slot, autoSp);
                    stateSys.SetSlotRearSpinnerStyle(slot, autoSp);
                }
            }
        } else if axle == 1 {
            stateSys.SetSlotRearRimStyle(slot, clamped);
            if clamped == 0 {
                stateSys.SetSlotRearSpinnerStyle(slot, 0);
            } else if stateSys.GetSlotRearSpinnerStyle(slot) == 0 && (clamped == 5 || clamped == 6) {
                stateSys.SetSlotRearSpinnerStyle(slot, clamped == 5 ? 1 : 2);
            }
        } else {
            stateSys.SetSlotRimStyle(slot, clamped);
            if clamped == 0 {
                stateSys.SetSlotSpinnerStyle(slot, 0);
            } else if stateSys.GetSlotSpinnerStyle(slot) == 0 && (clamped == 5 || clamped == 6) {
                stateSys.SetSlotSpinnerStyle(slot, clamped == 5 ? 1 : 2);
            }
        }

        let liveVeh: ref<VehicleObject> = sys.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            sys.RepairFlatTiresOnVehicle(liveVeh);
            sys.ApplyWheelSizeForSlotToVehicle(liveVeh, slot);
        }
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        if IsDefined(hudSys) {
            let axTag: String = unlinked ? (axle == 1 ? "[REAR] " : "[FRONT] ") : "";
            hudSys.ShowBanner(axTag + "WHEEL STYLE: " + sys.GetRimStyleDisplayName(clamped));
        }
        return true;
    }

    public static func ResummonSlotVehicleWithPhysics(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32) -> Bool {
        let gi: GameInstance = sys.GetGarageGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let vs: ref<VehicleSystem> = GameInstance.GetVehicleSystem(gi);
        if !IsDefined(stateSys) || !IsDefined(vs) || slot < 1 || slot > 4 {
            return false;
        }
        let unlinked: Bool = stateSys.GetSlotAxlesUnlinked(slot);
        let curWs: Int32 = stateSys.GetSlotWheelSize(slot);
        let rWs: Int32 = stateSys.GetSlotRearWheelSize(slot);
        let curSw: Int32 = stateSys.GetSlotTireSidewall(slot);
        let rSw: Int32 = stateSys.GetSlotRearTireSidewall(slot);
        let bothKnobby: Bool = (curSw == 3) && (rSw == 3);
        let staggeredWs: Bool = unlinked && (curWs != rWs);
        let spawnWs: Int32 = staggeredWs ? 0 : curWs;
        let nextRec: String = bothKnobby
            ? (stateSys.GetRecordStringForSlotAndTier(slot, stateSys.GetSlotTier(slot)) + "_wkn")
            : stateSys.GetRecordStringForSlotConfig(slot, stateSys.GetSlotTier(slot), stateSys.GetSlotStance(slot), spawnWs, curSw);
        stateSys.RevokeAllRecordsForSlot(slot);
        vs.EnablePlayerVehicle(nextRec, true, false);
        vs.SpawnPlayerVehicle(gamedataVehicleType.Car, TDBID.Create(nextRec), false);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        if IsDefined(hudSys) {
            let label: String = bothKnobby
                ? sys.GetTireSidewallDisplayName(3)
                : (staggeredWs
                    ? ("F:" + sys.GetWheelSizeDisplayName(curWs) + " / R:" + sys.GetWheelSizeDisplayName(rWs))
                    : (curSw > 0 ? sys.GetTireSidewallDisplayName(curSw) : sys.GetWheelSizeDisplayName(curWs)));
            hudSys.ShowBanner("RE-SUMMONING WITH PHYSICS: " + label);
        }
        return true;
    }

    public static func ExecuteResprayHeatDrop(sys: ref<Edgerunners2079GarageTuningSystem>) -> Bool {
        let gi: GameInstance = sys.GetGarageGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        let veh: ref<VehicleObject> = sys.GetActivePlayerVehicle();
        if !IsDefined(veh) || !IsDefined(stateSys) {
            return false;
        }
        let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
        if slot >= 0 {
            let ok: Bool = sys.ExecuteResprayHeatDropForSlot(slot);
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
        let okDirect: Bool = sys.ExecuteResprayHeatDropDirect(veh, 1);
        if IsDefined(hudSys) && okDirect {
            hudSys.ShowBanner("RESPRAY COMPLETE - NCPD HEAT CLEARED (-1000 E$)");
        }
        return okDirect;
    }

    public static func ApplyPaintPresetToVehicle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, paintIdx: Int32) -> Void {
        if !IsDefined(veh) {
            return;
        }
        let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
        if !IsDefined(vc) {
            return;
        }
        let stockDecalsOn: Bool = true;
        let slot: Int32 = -1;
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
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
                sys.ApplyDecalsForSlotToVehicle(veh, slot);
            }
            return;
        }
        let pri: Color = sys.GetPaintPresetPrimaryColor(paintIdx);
        let sec: Color = sys.GetPaintPresetSecondaryColor(paintIdx);
        vc.Cb2079ApplyGenericPaint(pri, sec, stockDecalsOn);
        if slot >= 1 && slot <= 4 {
            sys.ApplyDecalsForSlotToVehicle(veh, slot);
        }
    }

    public static func ApplyPursuitArmorToVehicle(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, armorLvl: Int32) -> Void {
        if !IsDefined(veh) || armorLvl <= 0 {
            return;
        }
        let eid: EntityID = veh.GetEntityID();
        if ArrayContains(sys.m_armorAppliedEntities, eid) {
            return;
        }
        let mult: Float = 1.0;
        switch armorLvl {
            case 1: mult = 1.35; break;
            case 2: mult = 1.75; break;
            default: mult = 2.30; break;
        }
        let gi: GameInstance = sys.GetGarageGameInstance();
        let statsSys: ref<StatsSystem> = GameInstance.GetStatsSystem(gi);
        let poolsSys: ref<StatPoolsSystem> = GameInstance.GetStatPoolsSystem(gi);
        if IsDefined(statsSys) {
            let mod: ref<gameStatModifierData> = RPGManager.CreateStatModifier(gamedataStatType.Health, gameStatModifierType.Multiplier, mult);
            statsSys.AddModifier(Cast<StatsObjectID>(eid), mod);
        }
        if IsDefined(poolsSys) {
            poolsSys.RequestSettingStatPoolMaxValue(Cast<StatsObjectID>(eid), gamedataStatPoolType.Health, veh);
        }
        while ArraySize(sys.m_armorAppliedEntities) >= 64 {
            ArrayErase(sys.m_armorAppliedEntities, 0);
        }
        ArrayPush(sys.m_armorAppliedEntities, eid);
    }

    // Desk-usable slot-parameterized modular & visual shop API (works unmounted from V's apartment!)
    public static func GetModularUpgradeCost(sys: ref<Edgerunners2079GarageTuningSystem>, catId: Int32, currentLevel: Int32) -> Int32 {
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

    public static func UpgradeSlotModularPart(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, catId: Int32) -> Bool {
        let gi: GameInstance = sys.GetGarageGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) || slot < 0 || slot > Cb2079Facts.MaxSlot() || catId < 0 || catId > 5 {
            return false;
        }
        if stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let curLvl: Int32 = stateSys.GetSlotModularPart(slot, catId);
        if curLvl >= 3 {
            return false;
        }
        let cost: Int32 = sys.GetModularUpgradeCost(catId, curLvl);
        if !stateSys.TrySpendMoney(cost) {
            return false;
        }
        stateSys.SetSlotModularPart(slot, catId, curLvl + 1);

        let liveVeh: ref<VehicleObject> = sys.ResolveLiveVehicleForSlot(slot);

        // Auto-promote beater TweakXL tier (Slots 1..4) from modular sum
        if slot >= 1 && slot <= 4 {
            let curTier: Int32 = stateSys.GetSlotTier(slot);
            let derivedTier: Int32 = stateSys.ComputeDerivedBeaterTier(slot);
            if derivedTier > curTier {
                stateSys.SetFact(Cb2079Facts.SlotTier(slot), derivedTier);
                let nextRec: String = stateSys.GetRecordStringForSlotConfig(slot, derivedTier, stateSys.GetSlotStance(slot), stateSys.GetSlotWheelSize(slot), stateSys.GetSlotTireSidewall(slot));
                sys.SwapSlotVehicleRecord(slot, nextRec, "TIER T" + IntToString(derivedTier) + " UNLOCKED - RE-SUMMON FOR NEW CHASSIS SPEC");
            }
        }
        if IsDefined(liveVeh) && catId == 5 {
            ArrayRemove(sys.m_armorAppliedEntities, liveVeh.GetEntityID());
            sys.ApplyPursuitArmorToVehicle(liveVeh, curLvl + 1);
        }
        return true;
    }

    public static func GetUpgradeAllSlotModularCost(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32) -> Int32 {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > Cb2079Facts.MaxSlot() {
            return 0;
        }
        let total: Int32 = 0;
        let cat: Int32 = 0;
        while cat < 6 {
            let lv: Int32 = stateSys.GetSlotModularPart(slot, cat);
            while lv < 3 {
                total += sys.GetModularUpgradeCost(cat, lv);
                lv += 1;
            }
            cat += 1;
        }
        return total;
    }

    public static func UpgradeAllSlotModularParts(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32) -> Bool {
        let gi: GameInstance = sys.GetGarageGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) || slot < 0 || slot > Cb2079Facts.MaxSlot() || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let totalCost: Int32 = sys.GetUpgradeAllSlotModularCost(slot);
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
        let liveVeh: ref<VehicleObject> = sys.ResolveLiveVehicleForSlot(slot);
        if slot >= 1 && slot <= 4 {
            let curTier: Int32 = stateSys.GetSlotTier(slot);
            let derivedTier: Int32 = stateSys.ComputeDerivedBeaterTier(slot);
            if derivedTier > curTier {
                stateSys.SetFact(Cb2079Facts.SlotTier(slot), derivedTier);
                let nextRec: String = stateSys.GetRecordStringForSlotConfig(slot, derivedTier, stateSys.GetSlotStance(slot), stateSys.GetSlotWheelSize(slot), stateSys.GetSlotTireSidewall(slot));
                sys.SwapSlotVehicleRecord(slot, nextRec, "ALL PARTS MAXED (TIER T" + IntToString(derivedTier) + ") - RE-SUMMON FOR NEW CHASSIS SPEC");
            }
        }
        if IsDefined(liveVeh) {
            ArrayRemove(sys.m_armorAppliedEntities, liveVeh.GetEntityID());
            sys.ApplyPursuitArmorToVehicle(liveVeh, 3);
        }
        return true;
    }

    public static func SetSlotPaintPreset(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, paintIdx: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > Cb2079Facts.MaxSlot() || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let clamped: Int32 = Clamp(paintIdx, 0, 8);
        stateSys.SetFact(Cb2079Facts.SlotPaint(slot), clamped);
        let liveVeh: ref<VehicleObject> = sys.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            sys.ApplyPaintPresetToVehicle(liveVeh, clamped);
        }
        return true;
    }

    public static func SetSlotLightChannelPreset(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, channelId: Int32, preset: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > Cb2079Facts.MaxSlot() || channelId < 0 || channelId > 3 || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let clamped: Int32 = Clamp(preset, 0, 6);
        stateSys.SetSlotLightChannel(slot, channelId, clamped);
        let liveVeh: ref<VehicleObject> = sys.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            sys.ApplyLightChannelToVehicle(liveVeh, channelId, clamped);
        }
        return true;
    }

    public static func SetSlotCamberLevel(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, deg: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > Cb2079Facts.MaxSlot() || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let clamped: Int32 = Clamp(deg, -30, 30);
        stateSys.SetSlotCamberDeg(slot, clamped);
        if !stateSys.GetSlotAxlesUnlinked(slot) {
            stateSys.SetSlotRearCamberDeg(slot, clamped);
        }
        let liveVeh: ref<VehicleObject> = sys.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            sys.ApplyDualStanceForVehicle(liveVeh, slot);
        }
        return true;
    }

    public static func AdjustSlotCamberDeg(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, delta: Int32) -> Int32 {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > Cb2079Facts.MaxSlot() || stateSys.IsSlotLostOrImpounded(slot) {
            return 0;
        }
        let nextVal: Int32 = Clamp(stateSys.GetSlotCamber(slot) + delta, -30, 30);
        sys.SetSlotCamberLevel(slot, nextVal);
        return nextVal;
    }

    public static func SetSlotBodykitPreset(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32, kitIdx: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > Cb2079Facts.MaxSlot() || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let clamped: Int32 = Clamp(kitIdx, 0, sys.GetBodykitMaxIndex(slot));
        stateSys.SetFact(Cb2079Facts.SlotBodykit(slot), clamped);
        let liveVeh: ref<VehicleObject> = sys.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            sys.ApplyBodykitToVehicle(liveVeh, slot, clamped);
        }
        return true;
    }

    public static func RepairSlotBodywork(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32) -> Bool {
        let gi: GameInstance = sys.GetGarageGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) || slot < 0 || slot > Cb2079Facts.MaxSlot() || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        if !stateSys.TrySpendMoney(750) {
            return false;
        }
        let liveVeh: ref<VehicleObject> = sys.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            sys.FullRepairVehicle(liveVeh);
        }
        return true;
    }

    public static func RepairVehicleDirect(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>) -> Bool {
        let gi: GameInstance = sys.GetGarageGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(veh) || !IsDefined(stateSys) {
            return false;
        }
        if !stateSys.TrySpendMoney(750) {
            return false;
        }
        sys.FullRepairVehicle(veh);
        return true;
    }

    public static func ExecuteResprayHeatDropDirect(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>, nextPaint: Int32) -> Bool {
        let gi: GameInstance = sys.GetGarageGameInstance();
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
        sys.ApplyPaintPresetToVehicle(veh, Clamp(nextPaint, 1, 8));
        Cb2079Facts.SetCooldownSeconds(gi, Cb2079Facts.ResprayCdDay(), Cb2079Facts.ResprayCdSec(), 300);
        if IsDefined(prevSys) {
            let deesc: ref<PreventionForceDeescalateRequest> = new PreventionForceDeescalateRequest();
            deesc.fakeBlinkingDuration = 0.0;
            deesc.telemetryInfo = "Cb2079EcuRespray";
            prevSys.QueueRequest(deesc);
        }
        return true;
    }

    public static func ExecuteResprayHeatDropForSlot(sys: ref<Edgerunners2079GarageTuningSystem>, slot: Int32) -> Bool {
        let gi: GameInstance = sys.GetGarageGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) || slot < 0 || slot > Cb2079Facts.MaxSlot() || stateSys.IsSlotLostOrImpounded(slot) {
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
        sys.SetSlotPaintPreset(slot, nextPaint);
        Cb2079Facts.SetCooldownSeconds(gi, Cb2079Facts.ResprayCdDay(), Cb2079Facts.ResprayCdSec(), 300);
        if IsDefined(prevSys) {
            let deesc: ref<PreventionForceDeescalateRequest> = new PreventionForceDeescalateRequest();
            deesc.fakeBlinkingDuration = 0.0;
            deesc.telemetryInfo = "Cb2079DeskRespray";
            prevSys.QueueRequest(deesc);
        }
        return true;
    }

    public static func ApplyPersistedSlotCustomizations(sys: ref<Edgerunners2079GarageTuningSystem>, veh: ref<VehicleObject>) -> Void {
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
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(sys.GetGarageGameInstance());
        if !IsDefined(stateSys) {
            return;
        }
        let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
        if slot < 0 {
            return;
        }
        let paintIdx: Int32 = stateSys.GetFact(Cb2079Facts.SlotPaint(slot));
        if paintIdx > 0 {
            sys.ApplyPaintPresetToVehicle(veh, paintIdx);
        }
        sys.ApplyAllLightChannelsForSlot(veh, slot);
        sys.ApplyDualStanceForVehicle(veh, slot);
        let kitIdx: Int32 = stateSys.GetFact(Cb2079Facts.SlotBodykit(slot));
        if kitIdx > 0 && slot >= 1 && slot <= 4 {
            sys.ApplyBodykitToVehicle(veh, slot, kitIdx);
        }
        sys.ApplyAeroForVehicle(veh, slot);
        sys.ApplyDecalsForSlotToVehicle(veh, slot);
        // WS1: Unified slot 0..127 parity — skip mutating stock wheels on initial attach when ALL front & rear wheel/tire/rim/spinner channels are default (0)
        if stateSys.HasAnySlotWheelCustom(slot) {
            sys.ApplyWheelSizeForSlotToVehicle(veh, slot);
        }
        let armorLvl: Int32 = stateSys.GetSlotModularPart(slot, 5);
        if armorLvl > 0 {
            sys.ApplyPursuitArmorToVehicle(veh, armorLvl);
        }
    }

}
