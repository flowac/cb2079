module Edgerunners2079

public class Edgerunners2079AiDriftSystem extends ScriptableSystem {
    private let m_rivalVehicle: wref<WheeledObject>;
    private let m_rivalDriver: wref<ScriptedPuppet>;
    private let m_pendingSpawnReqId: Uint32;
    private let m_pendingSpawnActive: Bool;
    private let m_rivalActive: Bool;
    private let m_pendingRecordId: TweakDBID;

    private let m_waypoints: array<Vector4>;
    private let m_waypointIdx: Int32;
    private let m_loopWaypoints: Bool;
    private let m_targetMinSpeed: Float;
    private let m_targetMaxSpeed: Float;

    private let m_rivalSpeed: Float;
    private let m_rivalSlipDeg: Float;
    private let m_rivalMaxSlipDeg: Float;
    private let m_rivalSkidding: Bool;
    private let m_kickerImpulseCount: Int32;
    private let m_stabilizerImpulseCount: Int32;
    private let m_prevHeadingRad: Float;
    private let m_hasPrevHeading: Bool;
    private let m_cmdRefreshAccum: Float;

    // Recovery respawn (>40m behind / stuck / flipped -> ~30m behind) & >20m rubber-band state
    private let m_behindPlayerDist: Float;
    private let m_stuckTimer: Float;
    private let m_flippedTimer: Float;
    private let m_respawnCooldown: Float;
    private let m_spawnGraceTimer: Float;
    private let m_respawnCount: Int32;
    private let m_rubberBandImpulseCount: Int32;
    private let m_lastRubberBandAccel: Float;
    private let m_rbSurgeActive: Bool;
    private let m_splineActive: Bool;
    private let m_activeSplineRef: NodeRef;
    private let m_splineTarget: wref<GameObject>;

    public static func Get(gi: GameInstance) -> ref<Edgerunners2079AiDriftSystem> {
        return GameInstance.GetScriptableSystemsContainer(gi).Get(n"Edgerunners2079.Edgerunners2079AiDriftSystem") as Edgerunners2079AiDriftSystem;
    }

    public static func IsAiRivalRecord(recordId: TweakDBID) -> Bool {
        return recordId == t"Vehicle.cb2079_ai_rival_drift"
            || recordId == t"Vehicle.cb2079_ai_rival_touge"
            || recordId == t"Vehicle.cb2079_ai_rival_prototype"
            || recordId == t"Vehicle.cb2079_ai_rival_ncpd";
    }

    public func OnAttach() -> Void {
        this.ClearLocalState();
    }

    public func OnRestored(saveVersion: Int32, gameVersion: Int32) -> Void {
        this.ClearLocalState();
    }

    // Strict Patch 2.51 teardown guardrail: NEVER call RequestDespawn*, CancelSpawnRequest,
    // ResetChaseManager, TogglePreventionActive, or ClearStrategyPreCheckRequests in OnDetach().
    public func OnDetach() -> Void {
        this.ClearLocalState();
    }

    private func ClearLocalState() -> Void {
        this.m_rivalVehicle = null;
        this.m_rivalDriver = null;
        this.m_pendingSpawnReqId = 0u;
        this.m_pendingSpawnActive = false;
        this.m_rivalActive = false;
        ArrayClear(this.m_waypoints);
        this.m_waypointIdx = 0;
        this.m_loopWaypoints = false;
        this.m_targetMinSpeed = 16.0;
        this.m_targetMaxSpeed = 28.0;
        this.m_rivalSpeed = 0.0;
        this.m_rivalSlipDeg = 0.0;
        this.m_rivalMaxSlipDeg = 0.0;
        this.m_rivalSkidding = false;
        this.m_kickerImpulseCount = 0;
        this.m_stabilizerImpulseCount = 0;
        this.m_prevHeadingRad = 0.0;
        this.m_hasPrevHeading = false;
        this.m_cmdRefreshAccum = 0.0;
        this.m_behindPlayerDist = 0.0;
        this.m_stuckTimer = 0.0;
        this.m_flippedTimer = 0.0;
        this.m_respawnCooldown = 0.0;
        this.m_spawnGraceTimer = 0.0;
        this.m_respawnCount = 0;
        this.m_rubberBandImpulseCount = 0;
        this.m_lastRubberBandAccel = 0.0;
        this.m_rbSurgeActive = false;
        this.m_splineActive = false;
        this.m_splineTarget = null;
    }

    // CET-safe instance getters (no enum args/returns)
    public func IsRivalActive() -> Bool { return this.m_rivalActive; }
    public func GetRivalVehicle() -> ref<VehicleObject> { return this.m_rivalVehicle; }
    public func IsRivalSpawnPending() -> Bool { return this.m_pendingSpawnActive; }
    public func GetPendingSpawnReqId() -> Uint32 { return this.m_pendingSpawnReqId; }
    public func GetRivalSpeed() -> Float { return this.m_rivalSpeed; }
    public func GetRivalSlipDeg() -> Float { return this.m_rivalSlipDeg; }
    public func GetRivalMaxSlipDeg() -> Float { return this.m_rivalMaxSlipDeg; }
    public func IsRivalSkidding() -> Bool { return this.m_rivalSkidding; }
    public func GetKickerImpulseCount() -> Int32 { return this.m_kickerImpulseCount; }
    public func GetStabilizerImpulseCount() -> Int32 { return this.m_stabilizerImpulseCount; }
    public func GetRivalWaypointIndex() -> Int32 { return this.m_waypointIdx; }
    public func GetRivalWaypointCount() -> Int32 { return ArraySize(this.m_waypoints); }
    public func GetBehindPlayerDist() -> Float { return this.m_behindPlayerDist; }
    public func GetRubberBandImpulseCount() -> Int32 { return this.m_rubberBandImpulseCount; }
    public func GetLastRubberBandAccel() -> Float { return this.m_lastRubberBandAccel; }
    public func GetRespawnCount() -> Int32 { return this.m_respawnCount; }
    public func GetStuckTimer() -> Float { return this.m_stuckTimer; }

    public func StopAndDespawnRival() -> Void {
        let gi: GameInstance = this.GetGameInstance();
        let prevSpawn: ref<PreventionSpawnSystem> = GameInstance.GetPreventionSpawnSystem(gi);
        let veh: ref<WheeledObject> = this.m_rivalVehicle;
        if IsDefined(prevSpawn) {
            if this.m_pendingSpawnActive && this.m_pendingSpawnReqId != 0u {
                prevSpawn.CancelSpawnRequest(this.m_pendingSpawnReqId);
            }
            if IsDefined(veh) && veh.IsAttached() {
                prevSpawn.RequestDespawnVehicleAndPassengers(veh);
            }
        }
        this.ClearLocalState();
    }

    public func StartPrototypeRouteByRank(rank: Int32) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let blSys: ref<Edgerunners2079BlacklistSystem> = Edgerunners2079BlacklistSystem.Get(gi);
        if !IsDefined(blSys) {
            return false;
        }
        let cpCount: Int32 = blSys.GetBossCheckpointCount(rank);
        if cpCount < 2 {
            return false;
        }
        this.StopAndDespawnRival();
        let i: Int32 = 0;
        while i < cpCount {
            ArrayPush(this.m_waypoints, blSys.GetBossCheckpointPos(rank, i));
            i += 1;
        }
        this.m_loopWaypoints = false;
        this.m_targetMinSpeed = 16.0;
        this.m_targetMaxSpeed = 28.0;
        let recId: TweakDBID = (blSys.GetBossDisciplineId(rank) == 1)
            ? t"Vehicle.cb2079_ai_rival_touge"
            : t"Vehicle.cb2079_ai_rival_drift";
        return this.RequestRivalSpawn(recId);
    }

    // Spawns an AI drift rival on a compact 4-corner local loop within 60m of the player
    // so live GITL verification and spectator tests observe sustained cornering inside the Prevention bubble.
    public func StartPrototypeAtPlayerRoad() -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        if !IsDefined(player) {
            return false;
        }
        this.StopAndDespawnRival();

        let origin: Vector4 = player.GetWorldPosition();
        let fwd: Vector4 = player.GetWorldForward();
        let right: Vector4 = player.GetWorldRight();
        fwd.Z = 0.0;
        right.Z = 0.0;
        let fLen: Float = Vector4.Length2D(fwd);
        if fLen > 0.001 {
            fwd.X /= fLen;
            fwd.Y /= fLen;
        } else {
            fwd.X = 0.0;
            fwd.Y = 1.0;
        }
        let rLen: Float = Vector4.Length2D(right);
        if rLen > 0.001 {
            right.X /= rLen;
            right.Y /= rLen;
        } else {
            right.X = 1.0;
            right.Y = 0.0;
        }

        let prevSpawn: ref<PreventionSpawnSystem> = GameInstance.GetPreventionSpawnSystem(gi);
        if IsDefined(prevSpawn) {
            let roadInfo: NearestRoadFromPlayerInfo;
            prevSpawn.GetNearestRoadFromPlayerInfo(roadInfo);
            if !Vector4.IsXYZZero(roadInfo.point) && Vector4.Distance2D(origin, roadInfo.point) <= 55.0 {
                origin = roadInfo.point;
            }
        }

        let p0: Vector4;
        p0.X = origin.X + fwd.X * 16.0;
        p0.Y = origin.Y + fwd.Y * 16.0;
        p0.Z = origin.Z + 0.4;
        p0.W = 1.0;

        let p1: Vector4;
        p1.X = origin.X + fwd.X * 48.0 + right.X * 14.0;
        p1.Y = origin.Y + fwd.Y * 48.0 + right.Y * 14.0;
        p1.Z = origin.Z + 0.4;
        p1.W = 1.0;

        let p2: Vector4;
        p2.X = origin.X + fwd.X * 36.0 - right.X * 26.0;
        p2.Y = origin.Y + fwd.Y * 36.0 - right.Y * 26.0;
        p2.Z = origin.Z + 0.4;
        p2.W = 1.0;

        let p3: Vector4;
        p3.X = origin.X + fwd.X * 12.0 - right.X * 18.0;
        p3.Y = origin.Y + fwd.Y * 12.0 - right.Y * 18.0;
        p3.Z = origin.Z + 0.4;
        p3.W = 1.0;

        ArrayPush(this.m_waypoints, p0);
        ArrayPush(this.m_waypoints, p1);
        ArrayPush(this.m_waypoints, p2);
        ArrayPush(this.m_waypoints, p3);
        this.m_loopWaypoints = true;
        this.m_targetMinSpeed = 16.0;
        this.m_targetMaxSpeed = 26.0;
        return this.RequestRivalSpawn(t"Vehicle.cb2079_ai_rival_drift");
    }

    private func RequestRivalSpawn(vehicleRecId: TweakDBID) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let prevSpawn: ref<PreventionSpawnSystem> = GameInstance.GetPreventionSpawnSystem(gi);
        if !IsDefined(prevSpawn) {
            return false;
        }
        let driftSys: ref<Edgerunners2079DriftPhysicsSystem> = Edgerunners2079DriftPhysicsSystem.Get(gi);
        if IsDefined(driftSys) {
            driftSys.EnsureTickLoopStarted();
        }

        let passengers: array<TweakDBID>;
        ArrayPush(passengers, t"Character.sq024_city_race_corpo_racer");

        let distRange: Vector2;
        distRange.X = 18.0;
        distRange.Y = 48.0;
        let angleRange: Vector2;
        angleRange.X = 0.0;
        angleRange.Y = 180.0;
        let strat: ref<SearchFromAnywhereStrategyRequest> = SearchFromAnywhereStrategyRequest.Create(distRange, angleRange);

        this.m_pendingRecordId = vehicleRecId;
        this.m_pendingSpawnReqId = prevSpawn.RequestChaseVehicle(vehicleRecId, passengers, strat);
        this.m_pendingSpawnActive = this.m_pendingSpawnReqId != 0u;
        return this.m_pendingSpawnActive;
    }

    // Main-thread activation marshaled from PreventionSpawnSystem.SpawnRequestFinished
    private func OnCb2079AiRivalSpawnedRequest(request: ref<Cb2079AiRivalSpawnedRequest>) -> Void {
        if !IsDefined(request) {
            return;
        }
        if !this.m_pendingSpawnActive || request.requestId != this.m_pendingSpawnReqId {
            return;
        }
        this.m_pendingSpawnActive = false;

        let veh: ref<WheeledObject> = request.vehicle;
        let driver: ref<ScriptedPuppet> = request.driver;
        if !IsDefined(veh) || !veh.IsAttached() {
            this.ClearLocalState();
            return;
        }

        let gi: GameInstance = this.GetGameInstance();
        this.m_rivalVehicle = veh;
        this.m_rivalDriver = driver;
        this.m_rivalActive = true;
        this.m_waypointIdx = ArraySize(this.m_waypoints) > 1 ? 1 : 0;
        this.m_rivalMaxSlipDeg = 0.0;
        this.m_kickerImpulseCount = 0;
        this.m_stabilizerImpulseCount = 0;
        this.m_hasPrevHeading = false;
        this.m_cmdRefreshAccum = 0.0;
        this.m_behindPlayerDist = 0.0;
        this.m_stuckTimer = 0.0;
        this.m_flippedTimer = 0.0;
        this.m_respawnCooldown = 0.0;
        this.m_spawnGraceTimer = 2.0;
        this.m_respawnCount = 0;
        this.m_rubberBandImpulseCount = 0;
        this.m_lastRubberBandAccel = 0.0;
        this.m_rbSurgeActive = false;
        this.m_splineActive = false;

        // Ground and orient rival at start waypoint when route has >= 2 points
        if ArraySize(this.m_waypoints) >= 2 {
            let startPos: Vector4 = this.m_waypoints[0];
            let nextPos: Vector4 = this.m_waypoints[1];
            let dx: Float = nextPos.X - startPos.X;
            let dy: Float = nextPos.Y - startPos.Y;
            let yawDeg: Float = Rad2Deg(AtanF(dy, dx)) - 90.0;
            let rot: EulerAngles;
            rot.Roll = 0.0;
            rot.Pitch = 0.0;
            rot.Yaw = yawDeg;
            let tp: ref<TeleportationFacility> = GameInstance.GetTeleportationFacility(gi);
            if IsDefined(tp) {
                tp.Teleport(veh, startPos, rot);
            }
        }

        veh.TurnEngineOn(true);
        veh.PhysicsWakeUp();

        // Attitude isolation: separate rival driver from NCPD combat squads and keep neutral to player
        if IsDefined(driver) {
            let att: ref<AttitudeAgent> = driver.GetAttitudeAgent();
            if IsDefined(att) {
                att.SetAttitudeGroupUnsavable(n"cb2079_ai_rival");
                let player: ref<PlayerPuppet> = GetPlayer(gi);
                if IsDefined(player) {
                    let playerAtt: ref<AttitudeAgent> = player.GetAttitudeAgent();
                    if IsDefined(playerAtt) {
                        att.SetAttitudeTowards(playerAtt, EAIAttitude.AIA_Neutral);
                    }
                }
            }
            AISquadHelper.LeaveAllSquads(driver);
            let aiComp: ref<AIHumanComponent> = driver.GetAIControllerComponent();
            if IsDefined(aiComp) {
                aiComp.CancelOrInterruptCommand(n"AIVehicleCommand", true, false);
            }
        }

        let prevSpawn: ref<PreventionSpawnSystem> = GameInstance.GetPreventionSpawnSystem(gi);
        if IsDefined(prevSpawn) {
            prevSpawn.InterruptAllActionAndCommands(veh);
        }

        if ArraySize(this.m_waypoints) > 0 {
            this.DispatchDriveToWaypoint(veh, this.m_waypoints[this.m_waypointIdx], 12.0, this.m_targetMaxSpeed);
        }
    }

    private func ComputePlayerBasis(
        player: ref<PlayerPuppet>,
        out refPos: Vector4,
        out refFwd: Vector4,
        out playerSpeed: Float
    ) -> Void {
        let playerVeh: ref<VehicleObject> = player.GetMountedVehicle();
        let dirX: Float = 0.0;
        let dirY: Float = 1.0;
        if IsDefined(playerVeh) {
            refPos = playerVeh.GetWorldPosition();
            let vVel: Vector4 = playerVeh.GetLinearVelocity();
            playerSpeed = Vector4.Length2D(vVel);
            if playerSpeed > 1.5 {
                dirX = vVel.X / playerSpeed;
                dirY = vVel.Y / playerSpeed;
            } else {
                let vf: Vector4 = playerVeh.GetWorldForward();
                let vfLen: Float = SqrtF(vf.X * vf.X + vf.Y * vf.Y);
                if vfLen > 0.001 {
                    dirX = vf.X / vfLen;
                    dirY = vf.Y / vfLen;
                }
            }
        } else {
            refPos = player.GetWorldPosition();
            let pVel: Vector4 = player.GetVelocity();
            playerSpeed = Vector4.Length2D(pVel);
            let pf: Vector4 = player.GetWorldForward();
            let pfLen: Float = SqrtF(pf.X * pf.X + pf.Y * pf.Y);
            if pfLen > 0.001 {
                dirX = pf.X / pfLen;
                dirY = pf.Y / pfLen;
            }
        }
        refFwd.X = dirX;
        refFwd.Y = dirY;
        refFwd.Z = 0.0;
        refFwd.W = 0.0;
    }

    private func GroundRivalPosTight(gi: GameInstance, candPos: Vector4, fallbackZ: Float) -> Vector4 {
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
            QueryFilter.AddGroup(filter, n"Collider");
            let trace: TraceResult;
            if sqs.SyncRaycastByQueryFilter(top, bottom, filter, trace, false, false) && TraceResult.IsValid(trace) {
                outPos.X = trace.position.X;
                outPos.Y = trace.position.Y;
                outPos.Z = trace.position.Z + 0.35;
                outPos.W = 1.0;
                return outPos;
            }
        }
        let prevSpawn: ref<PreventionSpawnSystem> = GameInstance.GetPreventionSpawnSystem(gi);
        if IsDefined(prevSpawn) {
            let roadInfo: NearestRoadFromPlayerInfo;
            prevSpawn.GetNearestRoadFromPlayerInfo(roadInfo);
            if !Vector4.IsXYZZero(roadInfo.point) && Vector4.Distance2D(candPos, roadInfo.point) <= 25.0 {
                outPos.Z = roadInfo.point.Z + 0.35;
                return outPos;
            }
        }
        outPos.Z = fallbackZ;
        return outPos;
    }

    private func RespawnRivalBehindPlayer(
        gi: GameInstance,
        veh: ref<WheeledObject>,
        refPos: Vector4,
        refFwd: Vector4,
        playerSpeed: Float
    ) -> Void {
        let candPos: Vector4;
        candPos.X = refPos.X - refFwd.X * 30.0;
        candPos.Y = refPos.Y - refFwd.Y * 30.0;
        candPos.Z = refPos.Z;
        candPos.W = 1.0;

        let targetPos: Vector4 = this.GroundRivalPosTight(gi, candPos, refPos.Z + 0.4);
        let rot: EulerAngles;
        rot.Roll = 0.0;
        rot.Pitch = 0.0;
        rot.Yaw = Rad2Deg(AtanF(refFwd.Y, refFwd.X)) - 90.0;

        let tp: ref<TeleportationFacility> = GameInstance.GetTeleportationFacility(gi);
        if IsDefined(tp) {
            tp.Teleport(veh, targetPos, rot);
        }
        veh.TurnEngineOn(true);
        veh.PhysicsWakeUp();

        let prevSpawn: ref<PreventionSpawnSystem> = GameInstance.GetPreventionSpawnSystem(gi);
        if IsDefined(prevSpawn) {
            prevSpawn.InterruptAllActionAndCommands(veh);
        }

        if this.m_splineActive {
            this.DispatchSplineRacingCommand(this.m_activeSplineRef, this.m_splineTarget);
        } else if ArraySize(this.m_waypoints) > 0 && this.m_waypointIdx >= 0 && this.m_waypointIdx < ArraySize(this.m_waypoints) {
            let rollSpeed: Float = MaxF(playerSpeed * 0.9, 18.0);
            this.DispatchDriveToWaypoint(veh, this.m_waypoints[this.m_waypointIdx], rollSpeed, this.m_targetMaxSpeed);
        }

        this.m_stuckTimer = 0.0;
        this.m_flippedTimer = 0.0;
        this.m_cmdRefreshAccum = 0.0;
        this.m_hasPrevHeading = false;
        this.m_rbSurgeActive = false;
        this.m_lastRubberBandAccel = 0.0;
        this.m_respawnCooldown = 1.5;
        this.m_respawnCount += 1;
        this.m_behindPlayerDist = 30.0;
    }

    // Deterministic GITL test helper: teleports active rival distMeters behind V along -refFwd
    public func ForceRivalBehindPlayerForTest(distMeters: Float) -> Bool {
        if !this.m_rivalActive {
            return false;
        }
        let veh: ref<WheeledObject> = this.m_rivalVehicle;
        if !IsDefined(veh) || !veh.IsAttached() {
            return false;
        }
        let gi: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        if !IsDefined(player) {
            return false;
        }

        let refPos: Vector4;
        let refFwd: Vector4;
        let playerSpeed: Float = 0.0;
        this.ComputePlayerBasis(player, refPos, refFwd, playerSpeed);

        let candPos: Vector4;
        candPos.X = refPos.X - refFwd.X * distMeters;
        candPos.Y = refPos.Y - refFwd.Y * distMeters;
        candPos.Z = refPos.Z;
        candPos.W = 1.0;

        let targetPos: Vector4 = this.GroundRivalPosTight(gi, candPos, refPos.Z + 0.4);
        let rot: EulerAngles;
        rot.Roll = 0.0;
        rot.Pitch = 0.0;
        rot.Yaw = Rad2Deg(AtanF(refFwd.Y, refFwd.X)) - 90.0;

        let tp: ref<TeleportationFacility> = GameInstance.GetTeleportationFacility(gi);
        if IsDefined(tp) {
            tp.Teleport(veh, targetPos, rot);
        }
        veh.TurnEngineOn(true);
        veh.PhysicsWakeUp();

        let prevSpawn: ref<PreventionSpawnSystem> = GameInstance.GetPreventionSpawnSystem(gi);
        if IsDefined(prevSpawn) {
            prevSpawn.InterruptAllActionAndCommands(veh);
        }
        if this.m_splineActive {
            this.DispatchSplineRacingCommand(this.m_activeSplineRef, this.m_splineTarget);
        } else if distMeters <= 8.0 || ArraySize(this.m_waypoints) == 0 {
            let fwdTarget: Vector4;
            fwdTarget.X = targetPos.X + refFwd.X * 45.0;
            fwdTarget.Y = targetPos.Y + refFwd.Y * 45.0;
            fwdTarget.Z = targetPos.Z;
            fwdTarget.W = 1.0;
            this.DispatchDriveToWaypoint(veh, fwdTarget, 14.0, MaxF(this.m_targetMaxSpeed, 28.0));
        } else if this.m_waypointIdx >= 0 && this.m_waypointIdx < ArraySize(this.m_waypoints) {
            this.DispatchDriveToWaypoint(veh, this.m_waypoints[this.m_waypointIdx], 14.0, MaxF(this.m_targetMaxSpeed, 28.0));
        }

        this.m_spawnGraceTimer = 0.0;
        this.m_respawnCooldown = 0.0;
        this.m_stuckTimer = 0.0;
        this.m_flippedTimer = 0.0;
        this.m_cmdRefreshAccum = 0.0;
        this.m_rbSurgeActive = false;
        this.m_lastRubberBandAccel = 0.0;
        this.m_hasPrevHeading = false;
        this.m_behindPlayerDist = distMeters;
        return true;
    }

    // Continuous monotonic catch-up curve across (-20m ahead .. +40m behind V), zero abrupt cliff
    public func ComputeRubberBandAccel(behindDist: Float) -> Float {
        if behindDist <= -20.0 || behindDist > 40.0 {
            return 0.0;
        }
        if behindDist < 5.0 {
            let u: Float = ClampF((behindDist + 20.0) / 25.0, 0.0, 1.0);
            return 1.5 * u;
        }
        let t: Float = ClampF((behindDist - 5.0) / 35.0, 0.0, 1.0);
        let blend: Float = 0.4 * t + 0.6 * t * t;
        return 1.5 + 9.0 * blend;
    }

    public func ComputeRubberBandSpeedBonus(behindDist: Float) -> Float {
        if behindDist <= -20.0 || behindDist > 40.0 {
            return 0.0;
        }
        if behindDist < 5.0 {
            let u: Float = ClampF((behindDist + 20.0) / 25.0, 0.0, 1.0);
            return 3.0 * u;
        }
        let t: Float = ClampF((behindDist - 5.0) / 35.0, 0.0, 1.0);
        let blend: Float = 0.4 * t + 0.6 * t * t;
        return 3.0 + 9.0 * blend;
    }

    private func DispatchDriveToWaypoint(veh: ref<WheeledObject>, wp: Vector4, startSpeed: Float, maxSpeedOverride: Float) -> Void {
        if !IsDefined(veh) || !veh.IsAttached() {
            return;
        }
        let cmd: ref<AIVehicleDriveToPointAutonomousCommand> = new AIVehicleDriveToPointAutonomousCommand();
        cmd.useKinematic = false;
        cmd.needDriver = true;
        cmd.targetPosition = Vector4.Vector4To3(wp);
        cmd.minSpeed = this.m_targetMinSpeed;
        cmd.maxSpeed = maxSpeedOverride > 0.0 ? maxSpeedOverride : this.m_targetMaxSpeed;
        cmd.clearTrafficOnPath = true;
        cmd.minimumDistanceToTarget = 12.0;
        cmd.forcedStartSpeed = startSpeed;
        cmd.driveDownTheRoadIndefinitely = false;

        let evt: ref<AICommandEvent> = new AICommandEvent();
        evt.command = cmd;
        veh.QueueEvent(evt);
    }

    // Approach C spline racing hook for authored WorldSplineNode routes
    public func DispatchSplineRacingCommand(splineRef: NodeRef, rubberBandTarget: wref<GameObject>) -> Bool {
        let veh: ref<WheeledObject> = this.m_rivalVehicle;
        if !IsDefined(veh) || !veh.IsAttached() {
            return false;
        }
        this.m_splineActive = true;
        this.m_activeSplineRef = splineRef;
        this.m_splineTarget = rubberBandTarget;

        let cmd: ref<AIVehicleRacingCommand> = new AIVehicleRacingCommand();
        cmd.useKinematic = false;
        cmd.needDriver = true;
        cmd.splineRef = splineRef;
        cmd.secureTimeOut = 120.0;
        cmd.reverseSpline = false;
        cmd.driveBackwards = false;
        cmd.startFromClosest = true;
        cmd.rubberBandingBool = IsDefined(rubberBandTarget);
        cmd.rubberBandingTargetRef = rubberBandTarget;
        cmd.rubberBandingTargetForwardOffset = 20.0;
        cmd.rubberBandingMinDistance = 5.0;
        cmd.rubberBandingMaxDistance = 40.0;
        cmd.rubberBandingStopAndWait = false;
        cmd.rubberBandingTeleportToCatchUp = false;
        cmd.rubberBandingStayInFront = false;

        let evt: ref<AICommandEvent> = new AICommandEvent();
        evt.command = cmd;
        veh.QueueEvent(evt);
        return true;
    }

    private func ApplyCoMDeltaV(veh: ref<WheeledObject>, deltaVel: Vector4) -> Void {
        if !IsDefined(veh) {
            return;
        }
        let mag: Float = Vector4.Length(deltaVel);
        if mag <= 0.0005 {
            return;
        }
        let maxDeltaV: Float = 1.2;
        let clampedDv: Vector4 = deltaVel;
        if mag > maxDeltaV {
            let scale: Float = maxDeltaV / mag;
            clampedDv.X *= scale;
            clampedDv.Y *= scale;
            clampedDv.Z *= scale;
        }
        let mass: Float = ClampF(veh.GetTotalMass(), 800.0, 2400.0);
        let impulseVec: Vector4;
        impulseVec.X = clampedDv.X * mass;
        impulseVec.Y = clampedDv.Y * mass;
        impulseVec.Z = clampedDv.Z * mass;
        impulseVec.W = 0.0;

        let pos: Vector4 = veh.GetWorldPosition();
        let comPos: Vector4;
        comPos.X = pos.X;
        comPos.Y = pos.Y;
        comPos.Z = pos.Z + 0.35;
        comPos.W = 1.0;

        let evt: ref<PhysicalImpulseEvent> = new PhysicalImpulseEvent();
        evt.radius = 1.5;
        evt.worldPosition = Vector4.Vector4To3(comPos);
        evt.worldImpulse = Vector4.Vector4To3(impulseVec);
        veh.QueueEvent(evt);
    }

    private func ApplyRearAxleDeltaV(veh: ref<WheeledObject>, deltaVel: Vector4) -> Void {
        if !IsDefined(veh) {
            return;
        }
        let mag: Float = Vector4.Length(deltaVel);
        if mag <= 0.0005 {
            return;
        }
        // Clamp per-tick delta-V <= 1.2 m/s per 40ms tick
        let maxDeltaV: Float = 1.2;
        let clampedDv: Vector4 = deltaVel;
        if mag > maxDeltaV {
            let scale: Float = maxDeltaV / mag;
            clampedDv.X *= scale;
            clampedDv.Y *= scale;
            clampedDv.Z *= scale;
        }
        let mass: Float = ClampF(veh.GetTotalMass(), 800.0, 2400.0);
        let impulseVec: Vector4;
        impulseVec.X = clampedDv.X * mass;
        impulseVec.Y = clampedDv.Y * mass;
        impulseVec.Z = clampedDv.Z * mass;
        impulseVec.W = 0.0;

        let pos: Vector4 = veh.GetWorldPosition();
        let fwd: Vector4 = veh.GetWorldForward();
        let rearPos: Vector4;
        rearPos.X = pos.X - fwd.X * 1.4;
        rearPos.Y = pos.Y - fwd.Y * 1.4;
        rearPos.Z = pos.Z + 0.35;
        rearPos.W = 1.0;

        let evt: ref<PhysicalImpulseEvent> = new PhysicalImpulseEvent();
        evt.radius = 1.2;
        evt.worldPosition = Vector4.Vector4To3(rearPos);
        evt.worldImpulse = Vector4.Vector4To3(impulseVec);
        veh.QueueEvent(evt);
    }

    public func OnDrivingTick(dt: Float) -> Void {
        if !this.m_rivalActive {
            return;
        }
        let veh: ref<WheeledObject> = this.m_rivalVehicle;
        if !IsDefined(veh) || !veh.IsAttached() {
            this.ClearLocalState();
            return;
        }
        this.m_lastRubberBandAccel = 0.0;

        let pos: Vector4 = veh.GetWorldPosition();
        let vel: Vector4 = veh.GetLinearVelocity();
        let speed: Float = Vector4.Length2D(vel);
        let fwd: Vector4 = veh.GetWorldForward();
        let right: Vector4 = veh.GetWorldRight();

        let vFwd: Float = vel.X * fwd.X + vel.Y * fwd.Y;
        let vRight: Float = vel.X * right.X + vel.Y * right.Y;
        let slipRad: Float = AtanF(vRight, MaxF(AbsF(vFwd), 0.1));
        let slipDeg: Float = Rad2Deg(slipRad);
        let absSlipDeg: Float = AbsF(slipDeg);

        this.m_rivalSpeed = speed;
        this.m_rivalSlipDeg = absSlipDeg;
        if absSlipDeg > this.m_rivalMaxSlipDeg {
            this.m_rivalMaxSlipDeg = absSlipDeg;
        }
        this.m_rivalSkidding = veh.IsSkidding(0.15);

        // Player-relative signed behind-distance, stuck/flipped/>40m respawn, and >20m rubber-band prep
        let gi: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        let hasPlayer: Bool = IsDefined(player) && !Cb2079QuestExemptions.IsExemptSceneForDrivingPenalty(gi, player);
        let refPos: Vector4;
        let refFwd: Vector4;
        let playerSpeed: Float = 0.0;
        let behindDist: Float = 0.0;

        if this.m_spawnGraceTimer > 0.0 {
            this.m_spawnGraceTimer = MaxF(0.0, this.m_spawnGraceTimer - dt);
        }
        if this.m_respawnCooldown > 0.0 {
            this.m_respawnCooldown = MaxF(0.0, this.m_respawnCooldown - dt);
        }

        if hasPlayer {
            this.ComputePlayerBasis(player, refPos, refFwd, playerSpeed);
            behindDist = -((pos.X - refPos.X) * refFwd.X + (pos.Y - refPos.Y) * refFwd.Y);
            this.m_behindPlayerDist = behindDist;

            if this.m_spawnGraceTimer <= 0.0 {
                if veh.IsFlippedOver() {
                    this.m_flippedTimer += dt;
                } else {
                    this.m_flippedTimer = 0.0;
                }
                if speed < 2.5 {
                    this.m_stuckTimer += dt;
                } else {
                    this.m_stuckTimer = 0.0;
                }

                if this.m_respawnCooldown <= 0.0
                    && (behindDist > 40.0 || this.m_stuckTimer >= 3.0 || this.m_flippedTimer >= 1.5) {
                    this.RespawnRivalBehindPlayer(gi, veh, refPos, refFwd, playerSpeed);
                    return;
                }
            }
        }

        // Advance waypoint when rival enters 24m lookahead radius
        let wpCount: Int32 = ArraySize(this.m_waypoints);
        let cornerCrossZ: Float = 0.0;
        let hasUpcomingCorner: Bool = false;
        if wpCount > 0 && this.m_waypointIdx >= 0 && this.m_waypointIdx < wpCount {
            let curWp: Vector4 = this.m_waypoints[this.m_waypointIdx];
            let distToWp: Float = Vector4.Distance2D(pos, curWp);
            if distToWp <= 24.0 {
                if this.m_waypointIdx + 1 < wpCount {
                    this.m_waypointIdx += 1;
                    this.DispatchDriveToWaypoint(veh, this.m_waypoints[this.m_waypointIdx], -1.0, this.m_targetMaxSpeed);
                    this.m_cmdRefreshAccum = 0.0;
                    this.m_rbSurgeActive = false;
                } else if this.m_loopWaypoints {
                    this.m_waypointIdx = 0;
                    this.DispatchDriveToWaypoint(veh, this.m_waypoints[0], -1.0, this.m_targetMaxSpeed);
                    this.m_cmdRefreshAccum = 0.0;
                    this.m_rbSurgeActive = false;
                }
            } else {
                this.m_cmdRefreshAccum += dt;
                if this.m_cmdRefreshAccum >= 3.5 && speed < 4.0 {
                    this.m_cmdRefreshAccum = 0.0;
                    veh.TurnEngineOn(true);
                    veh.PhysicsWakeUp();
                    this.DispatchDriveToWaypoint(veh, curWp, 10.0, this.m_targetMaxSpeed);
                }
            }

            let wpTarget: Vector4 = this.m_waypoints[this.m_waypointIdx];
            let toX: Float = wpTarget.X - pos.X;
            let toY: Float = wpTarget.Y - pos.Y;
            let toLen: Float = SqrtF(toX * toX + toY * toY);
            if toLen > 1.0 {
                let nToX: Float = toX / toLen;
                let nToY: Float = toY / toLen;
                let dotF: Float = fwd.X * nToX + fwd.Y * nToY;
                cornerCrossZ = fwd.X * nToY - fwd.Y * nToX;
                if AbsF(cornerCrossZ) > 0.27 && dotF > -0.2 {
                    hasUpcomingCorner = true;
                }
            }
        }

        // Heading yaw-rate estimation
        let headingRad: Float = AtanF(fwd.Y, fwd.X);
        let yawRate: Float = 0.0;
        if this.m_hasPrevHeading && dt > 0.001 {
            let dHead: Float = headingRad - this.m_prevHeadingRad;
            if dHead > 3.14159265 {
                dHead -= 6.28318530;
            } else if dHead < -3.14159265 {
                dHead += 6.28318530;
            }
            yawRate = dHead / dt;
        }
        this.m_prevHeadingRad = headingRad;
        this.m_hasPrevHeading = true;

        // Grounded rear-axle corner kicker (< 28 deg) & counter-stabilizer (> 36 deg)
        let grounded: Bool = !veh.IsInAir() && !veh.IsFlippedOver();
        if grounded {
            let turnSign: Float = 0.0;
            if AbsF(yawRate) > 0.22 {
                turnSign = yawRate > 0.0 ? 1.0 : -1.0;
            } else if hasUpcomingCorner {
                turnSign = cornerCrossZ > 0.0 ? 1.0 : -1.0;
            }

            if speed > 12.0 && turnSign != 0.0 && absSlipDeg < 28.0 {
                // For left turn (+1.0), push rear axle along +right: (-fwd) x (+right) = +up CCW yaw torque
                let latDv: Float = ClampF(speed * 0.22 * dt, 0.0, 0.85) * turnSign;
                let carryDv: Float = ClampF(speed * 0.06 * dt, 0.0, 0.25);
                let kickVec: Vector4;
                kickVec.X = right.X * latDv + fwd.X * carryDv;
                kickVec.Y = right.Y * latDv + fwd.Y * carryDv;
                kickVec.Z = 0.0;
                kickVec.W = 0.0;
                this.ApplyRearAxleDeltaV(veh, kickVec);
                this.m_kickerImpulseCount += 1;
            } else if speed > 8.0 && absSlipDeg > 36.0 {
                // Counter-stabilizer: push rear axle opposite to lateral slip (vRight > 0 -> -right CW torque)
                let counterSign: Float = vRight > 0.0 ? -1.0 : 1.0;
                let stabDv: Float = ClampF(speed * 0.32 * dt, 0.0, 1.15) * counterSign;
                let stabVec: Vector4;
                stabVec.X = right.X * stabDv;
                stabVec.Y = right.Y * stabDv;
                stabVec.Z = 0.0;
                stabVec.W = 0.0;
                this.ApplyRearAxleDeltaV(veh, stabVec);
                this.m_stabilizerImpulseCount += 1;
            }

            // Continuous smooth CoM rubber-band catch-up (-20m ahead .. +40m behind V, suppressed mid-corner >=22 deg)
            if hasPlayer && absSlipDeg < 22.0 {
                let rbAccel: Float = this.ComputeRubberBandAccel(behindDist);
                let catchUpCap: Float = MaxF(playerSpeed, 16.0) + this.ComputeRubberBandSpeedBonus(behindDist);
                if rbAccel > 0.001 && speed < catchUpCap {
                    let dv: Float = ClampF(rbAccel * dt, 0.0, 1.2);
                    let fLen2D: Float = SqrtF(fwd.X * fwd.X + fwd.Y * fwd.Y);
                    if fLen2D > 0.001 {
                        let boostVec: Vector4;
                        boostVec.X = (fwd.X / fLen2D) * dv;
                        boostVec.Y = (fwd.Y / fLen2D) * dv;
                        boostVec.Z = 0.0;
                        boostVec.W = 0.0;
                        this.ApplyCoMDeltaV(veh, boostVec);
                        this.m_lastRubberBandAccel = rbAccel;
                        this.m_rubberBandImpulseCount += 1;
                    }
                    if !this.m_rbSurgeActive && !this.m_splineActive && behindDist >= 12.0 && wpCount > 0 && this.m_waypointIdx >= 0 && this.m_waypointIdx < wpCount {
                        this.m_rbSurgeActive = true;
                        this.DispatchDriveToWaypoint(veh, this.m_waypoints[this.m_waypointIdx], -1.0, MaxF(this.m_targetMaxSpeed, catchUpCap));
                    }
                }
            }
            if behindDist <= 4.0 {
                this.m_rbSurgeActive = false;
            }
        }
    }
}

@wrapMethod(PreventionSpawnSystem)
protected func VehicleEarlyInit(vehicleObject: ref<WheeledObject>) -> Void {
    if IsDefined(vehicleObject) && Edgerunners2079AiDriftSystem.IsAiRivalRecord(vehicleObject.GetRecordID()) {
        // Suppress default NCPD chase behavior for our Approach C AI drift rival
        return;
    }
    wrappedMethod(vehicleObject);
}

@wrapMethod(PreventionSpawnSystem)
protected func SpawnRequestFinished(requestResult: SpawnRequestResult) -> Void {
    let gi: GameInstance;
    let hasObjGi: Bool = false;
    let i: Int32 = 0;
    let count: Int32 = ArraySize(requestResult.spawnedObjects);
    while i < count {
        let obj: ref<GameObject> = requestResult.spawnedObjects[i];
        if IsDefined(obj) {
            gi = obj.GetGame();
            hasObjGi = true;
            break;
        }
        i += 1;
    }
    if !hasObjGi {
        gi = GetGameInstance();
    }

    let aiSys: ref<Edgerunners2079AiDriftSystem> = Edgerunners2079AiDriftSystem.Get(gi);
    if IsDefined(aiSys) && aiSys.IsRivalSpawnPending() && requestResult.requestID == aiSys.GetPendingSpawnReqId() {
        let req: ref<Cb2079AiRivalSpawnedRequest> = new Cb2079AiRivalSpawnedRequest();
        req.requestId = requestResult.requestID;
        if requestResult.success {
            let j: Int32 = 0;
            while j < count {
                let spawned: ref<GameObject> = requestResult.spawnedObjects[j];
                if IsDefined(spawned) {
                    let wheeled: ref<WheeledObject> = spawned as WheeledObject;
                    if IsDefined(wheeled) {
                        req.vehicle = wheeled;
                    } else {
                        let puppet: ref<ScriptedPuppet> = spawned as ScriptedPuppet;
                        if IsDefined(puppet) {
                            req.driver = puppet;
                        }
                    }
                }
                j += 1;
            }
        }
        aiSys.QueueRequest(req);
        return;
    }
    let streetSys: ref<Edgerunners2079StreetRaceSystem> = Edgerunners2079StreetRaceSystem.Get(gi);
    if IsDefined(streetSys) && streetSys.IsSpawnPending() && requestResult.requestID == streetSys.GetPendingSpawnReqId() {
        let sreq: ref<Cb2079StreetNcpdSpawnedRequest> = new Cb2079StreetNcpdSpawnedRequest();
        sreq.requestId = requestResult.requestID;
        if requestResult.success {
            let k: Int32 = 0;
            while k < count {
                let spObj: ref<GameObject> = requestResult.spawnedObjects[k];
                if IsDefined(spObj) {
                    let wh: ref<WheeledObject> = spObj as WheeledObject;
                    if IsDefined(wh) {
                        sreq.vehicle = wh;
                    } else {
                        let pup: ref<ScriptedPuppet> = spObj as ScriptedPuppet;
                        if IsDefined(pup) {
                            sreq.driver = pup;
                        }
                    }
                }
                k += 1;
            }
        }
        streetSys.QueueRequest(sreq);
        return;
    }
    let pursuitSys: ref<Edgerunners2079PursuitSystem> = Edgerunners2079PursuitSystem.Get(gi);
    if IsDefined(pursuitSys) && pursuitSys.IsRoadblockSpawnPending() && requestResult.requestID == pursuitSys.GetPendingRoadblockReqId() {
        let rreq: ref<Cb2079RoadblockSpawnedRequest> = new Cb2079RoadblockSpawnedRequest();
        rreq.requestId = requestResult.requestID;
        rreq.success = requestResult.success;
        if requestResult.success {
            let m: Int32 = 0;
            while m < count {
                let rObj: ref<GameObject> = requestResult.spawnedObjects[m];
                if IsDefined(rObj) {
                    let rWh: ref<WheeledObject> = rObj as WheeledObject;
                    if IsDefined(rWh) {
                        ArrayPush(rreq.vehicles, rWh);
                    }
                }
                m += 1;
            }
        }
        pursuitSys.QueueRequest(rreq);
        return;
    }
    wrappedMethod(requestResult);
}
