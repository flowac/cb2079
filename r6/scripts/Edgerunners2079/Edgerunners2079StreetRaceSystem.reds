module Edgerunners2079

public enum ECb2079StreetRaceType {
    Drag = 0,
    Sprint = 1
}

public enum ECb2079StreetRivalKind {
    Traffic = 0,
    NcpdCruiser = 1
}

public enum ECb2079StreetRaceState {
    Idle = 0,
    SpawningRival = 1,
    Countdown = 2,
    Racing = 3
}

public class Edgerunners2079StreetRaceSystem extends ScriptableSystem {
    // Lock-free tracked ambient traffic pool (bounded <= 64, mutated strictly on main thread via Cb2079TrafficAttachRequest)
    private let m_trackedTraffic: array<wref<WheeledObject>>;

    // Active street race state (zero persistent let)
    private let m_state: ECb2079StreetRaceState;
    private let m_raceType: ECb2079StreetRaceType;
    private let m_rivalKind: ECb2079StreetRivalKind;
    private let m_rivalIsNcpd: Bool;
    private let m_rivalSpawnedByUs: Bool;
    private let m_rivalVehicle: wref<WheeledObject>;
    private let m_rivalDriver: wref<ScriptedPuppet>;
    private let m_pendingSpawnReqId: Uint32;
    private let m_pendingSpawnActive: Bool;
    private let m_spawnWaitTimer: Float;

    // Burnout & intersection trigger state
    private let m_burnoutAccum: Float;
    private let m_burnoutCueShown: Bool;
    private let m_offInterHintShown: Bool;
    private let m_cooldownTimer: Float;

    // Route, countdown & telemetry
    private let m_waypoints: array<Vector4>;
    private let m_playerWpIdx: Int32;
    private let m_rivalWpIdx: Int32;
    private let m_countdownTimer: Float;
    private let m_raceElapsed: Float;
    private let m_cmdRefreshAccum: Float;
    private let m_mappinId: NewMappinID;
    private let m_hasMappin: Bool;
    private let m_startPos: Vector4;
    private let m_startFwd: Vector4;
    private let m_hudStatus: String;
    private let m_rivalDist2D: Float;
    private let m_lastWinner: Int32; // 0=none, 1=player, 2=rival
    private let m_completedRaces: Int32;
    private let m_raceCounter: Int32;
    private let m_lastTriggerDebug: String;

    public static func Get(gi: GameInstance) -> ref<Edgerunners2079StreetRaceSystem> {
        let sc: ref<ScriptableSystemsContainer> = GameInstance.GetScriptableSystemsContainer(gi);
        if !IsDefined(sc) {
            return null;
        }
        let sys: ref<Edgerunners2079StreetRaceSystem> = sc.Get(n"Edgerunners2079.Edgerunners2079StreetRaceSystem") as Edgerunners2079StreetRaceSystem;
        if !IsDefined(sys) {
            sys = sc.Get(n"Edgerunners2079StreetRaceSystem") as Edgerunners2079StreetRaceSystem;
        }
        return sys;
    }

    public func OnAttach() -> Void {
        this.ClearLocalState();
    }

    public func OnRestored(saveVersion: Int32, gameVersion: Int32) -> Void {
        this.ClearLocalState();
    }

    // Strict Patch 2.51 teardown guardrail: NEVER call RequestDespawn*, CancelSpawnRequest, or VehicleSystem in OnDetach().
    public func OnDetach() -> Void {
        this.ClearMappin();
        this.ClearLocalState();
    }

    private func ClearLocalState() -> Void {
        ArrayClear(this.m_trackedTraffic);
        this.m_state = ECb2079StreetRaceState.Idle;
        this.m_raceType = ECb2079StreetRaceType.Drag;
        this.m_rivalKind = ECb2079StreetRivalKind.Traffic;
        this.m_rivalIsNcpd = false;
        this.m_rivalSpawnedByUs = false;
        this.m_rivalVehicle = null;
        this.m_rivalDriver = null;
        this.m_pendingSpawnReqId = 0u;
        this.m_pendingSpawnActive = false;
        this.m_spawnWaitTimer = 0.0;
        this.m_burnoutAccum = 0.0;
        this.m_burnoutCueShown = false;
        this.m_offInterHintShown = false;
        this.m_cooldownTimer = 0.0;
        ArrayClear(this.m_waypoints);
        this.m_playerWpIdx = 0;
        this.m_rivalWpIdx = 0;
        this.m_countdownTimer = 0.0;
        this.m_raceElapsed = 0.0;
        this.m_cmdRefreshAccum = 0.0;
        this.m_hudStatus = "";
        this.m_rivalDist2D = 0.0;
    }

    // CET-safe getters (no enum returns)
    public func IsRaceActive() -> Bool { return NotEquals(this.m_state, ECb2079StreetRaceState.Idle); }
    public func GetStateInt() -> Int32 {
        if Equals(this.m_state, ECb2079StreetRaceState.SpawningRival) { return 1; }
        if Equals(this.m_state, ECb2079StreetRaceState.Countdown) { return 2; }
        if Equals(this.m_state, ECb2079StreetRaceState.Racing) { return 3; }
        return 0;
    }
    public func GetRaceTypeInt() -> Int32 { return Equals(this.m_raceType, ECb2079StreetRaceType.Sprint) ? 1 : 0; }
    public func GetRivalKindInt() -> Int32 { return Equals(this.m_rivalKind, ECb2079StreetRivalKind.NcpdCruiser) ? 1 : 0; }
    public func IsRivalNcpd() -> Bool { return this.m_rivalIsNcpd; }
    public func GetTrackedTrafficCount() -> Int32 { return ArraySize(this.m_trackedTraffic); }
    public func GetRivalDistance() -> Float { return this.m_rivalDist2D; }
    public func GetRivalVehicle() -> ref<VehicleObject> { return this.m_rivalVehicle; }
    public func GetWaypointIndex() -> Int32 { return this.m_playerWpIdx; }
    public func GetWaypointCount() -> Int32 { return ArraySize(this.m_waypoints); }
    public func GetLastWinnerInt() -> Int32 { return this.m_lastWinner; }
    public func GetCompletedRaceCount() -> Int32 { return this.m_completedRaces; }
    public func IsSpawnPending() -> Bool { return this.m_pendingSpawnActive; }
    public func GetPendingSpawnReqId() -> Uint32 { return this.m_pendingSpawnReqId; }
    public func GetHudStatusLine() -> String { return this.m_hudStatus; }
    public func GetLastTriggerDebug() -> String { return this.m_lastTriggerDebug; }
    public func ClearCooldownForTest() -> Void { this.m_cooldownTimer = 0.0; }

    public func GetFinishPos() -> Vector4 {
        let zero: Vector4;
        let n: Int32 = ArraySize(this.m_waypoints);
        if n <= 0 { return zero; }
        return this.m_waypoints[n - 1];
    }

    public func GetActiveWaypointPos() -> Vector4 {
        let zero: Vector4;
        let n: Int32 = ArraySize(this.m_waypoints);
        if n <= 0 { return zero; }
        let idx: Int32 = Clamp(this.m_playerWpIdx, 0, n - 1);
        return this.m_waypoints[idx];
    }

    // Main-thread traffic registration marshaled from VehicleObject.OnGameAttached()
    private func OnCb2079TrafficAttachRequest(request: ref<Cb2079TrafficAttachRequest>) -> Void {
        if !IsDefined(request) {
            return;
        }
        let cand: ref<WheeledObject> = request.vehicle;
        if !IsDefined(cand) || !cand.IsAttached() {
            return;
        }
        this.PruneTrackedTraffic();
        let i: Int32 = 0;
        let count: Int32 = ArraySize(this.m_trackedTraffic);
        while i < count {
            let existing: ref<WheeledObject> = this.m_trackedTraffic[i];
            if IsDefined(existing) && existing.GetEntityID() == cand.GetEntityID() {
                return;
            }
            i += 1;
        }
        while ArraySize(this.m_trackedTraffic) >= 64 {
            ArrayErase(this.m_trackedTraffic, 0);
        }
        ArrayPush(this.m_trackedTraffic, cand);
    }

    public func RegisterTrafficVehicleForTest(veh: ref<WheeledObject>) -> Void {
        if !IsDefined(veh) || !veh.IsAttached() {
            return;
        }
        let req: ref<Cb2079TrafficAttachRequest> = new Cb2079TrafficAttachRequest();
        req.vehicle = veh;
        this.OnCb2079TrafficAttachRequest(req);
    }

    private func PruneTrackedTraffic() -> Void {
        let i: Int32 = ArraySize(this.m_trackedTraffic) - 1;
        while i >= 0 {
            let v: ref<WheeledObject> = this.m_trackedTraffic[i];
            if !IsDefined(v) || !v.IsAttached() || v.IsDestroyed() {
                ArrayErase(this.m_trackedTraffic, i);
            }
            i -= 1;
        }
    }

    private func ClearMappin() -> Void {
        if this.m_hasMappin {
            let ms: ref<MappinSystem> = GameInstance.GetMappinSystem(this.GetGameInstance());
            if IsDefined(ms) {
                ms.UnregisterMappin(this.m_mappinId);
            }
            this.m_hasMappin = false;
        }
    }

    private func SetMappinAt(pos: Vector4) -> Void {
        let ms: ref<MappinSystem> = GameInstance.GetMappinSystem(this.GetGameInstance());
        if !IsDefined(ms) {
            return;
        }
        if this.m_hasMappin {
            ms.SetMappinPosition(this.m_mappinId, pos);
        } else {
            let data: MappinData;
            data.mappinType = t"Mappins.DefaultStaticMappin";
            data.variant = gamedataMappinVariant.CustomPositionVariant;
            data.visibleThroughWalls = true;
            this.m_mappinId = ms.RegisterMappin(data, pos);
            this.m_hasMappin = true;
        }
    }

    // Tight +2.0m..-3.0m indoor/multi-tier ground raycast (never +40m sky-ray!)
    private func GroundPosTight(gi: GameInstance, candPos: Vector4, zLift: Float) -> Vector4 {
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
                outPos.Z = trace.position.Z + zLift;
                outPos.W = 1.0;
                return outPos;
            }
        }
        return outPos;
    }

    private func IsCandidateNcpd(veh: ref<WheeledObject>) -> Bool {
        if !IsDefined(veh) {
            return false;
        }
        let recId: TweakDBID = veh.GetRecordID();
        if recId == t"Vehicle.cb2079_ai_rival_ncpd"
            || recId == t"Vehicle.v_standard2_archer_hella_police"
            || recId == t"Vehicle.v_standard25_villefort_columbus_police"
            || recId == t"Vehicle.v_standard3_chevalier_emperor_police" {
            return true;
        }
        let rec: wref<Vehicle_Record> = TweakDBInterface.GetVehicleRecord(recId);
        if IsDefined(rec) {
            let aff: wref<Affiliation_Record> = rec.Affiliation();
            if IsDefined(aff) && Equals(aff.EnumName(), n"NCPD") {
                return true;
            }
        }
        return false;
    }

    private func FindClosestSameDirectionTraffic(playerVeh: ref<VehicleObject>) -> ref<WheeledObject> {
        let gi: GameInstance = this.GetGameInstance();
        this.PruneTrackedTraffic();

        let pPos: Vector4 = playerVeh.GetWorldPosition();
        let pFwd: Vector4 = playerVeh.GetWorldForward();
        let pLen: Float = SqrtF(pFwd.X * pFwd.X + pFwd.Y * pFwd.Y);
        if pLen < 0.001 {
            return null;
        }
        let pfx: Float = pFwd.X / pLen;
        let pfy: Float = pFwd.Y / pLen;

        let bestVeh: ref<WheeledObject>;
        let bestDist: Float = 55.0;
        let i: Int32 = 0;
        let count: Int32 = ArraySize(this.m_trackedTraffic);
        while i < count {
            let cand: ref<WheeledObject> = this.m_trackedTraffic[i];
            if IsDefined(cand) && cand.IsAttached() && cand.GetEntityID() != playerVeh.GetEntityID() {
                let ps: ref<VehicleComponentPS> = cand.GetVehiclePS();
                let isPlayerOwned: Bool = cand.IsPlayerVehicle() || (IsDefined(ps) && ps.GetIsPlayerVehicle());
                if !isPlayerOwned
                    && !cand.IsDestroyed()
                    && !cand.IsFlippedOver()
                    && !Cb2079QuestExemptions.IsExemptVehicleObject(cand) {
                    let driverObj: wref<GameObject> = VehicleComponent.GetDriverMounted(gi, cand.GetEntityID());
                    let driverPuppet: ref<ScriptedPuppet> = driverObj as ScriptedPuppet;
                    if IsDefined(driverPuppet) && !driverPuppet.IsPlayer() && driverPuppet.IsActive() {
                        let cPos: Vector4 = cand.GetWorldPosition();
                        let dx: Float = cPos.X - pPos.X;
                        let dy: Float = cPos.Y - pPos.Y;
                        let dist2D: Float = SqrtF(dx * dx + dy * dy);
                        if dist2D <= bestDist {
                            let cFwd: Vector4 = cand.GetWorldForward();
                            let cLen: Float = SqrtF(cFwd.X * cFwd.X + cFwd.Y * cFwd.Y);
                            if cLen > 0.001 {
                                let dot2D: Float = pfx * (cFwd.X / cLen) + pfy * (cFwd.Y / cLen);
                                if dot2D >= 0.65 {
                                    bestDist = dist2D;
                                    bestVeh = cand;
                                }
                            }
                        }
                    }
                }
            }
            i += 1;
        }
        return bestVeh;
    }

    private func IsolateDriver(driver: ref<ScriptedPuppet>) -> Void {
        if !IsDefined(driver) {
            return;
        }
        let gi: GameInstance = this.GetGameInstance();
        let att: ref<AttitudeAgent> = driver.GetAttitudeAgent();
        if IsDefined(att) {
            att.SetAttitudeGroupUnsavable(n"cb2079_ai_rival");
            let player: ref<PlayerPuppet> = GetPlayer(gi);
            if IsDefined(player) {
                let pAtt: ref<AttitudeAgent> = player.GetAttitudeAgent();
                if IsDefined(pAtt) {
                    att.SetAttitudeTowards(pAtt, EAIAttitude.AIA_Neutral);
                }
            }
        }
        AISquadHelper.LeaveAllSquads(driver);
        let aiComp: ref<AIHumanComponent> = driver.GetAIControllerComponent();
        if IsDefined(aiComp) {
            aiComp.CancelOrInterruptCommand(n"AIVehicleCommand", true, false);
        }
    }

    private func DispatchDriveToWaypoint(veh: ref<WheeledObject>, targetPos: Vector4, minSpd: Float, maxSpd: Float) -> Void {
        if !IsDefined(veh) || !veh.IsAttached() {
            return;
        }
        let cmd: ref<AIVehicleDriveToPointAutonomousCommand> = new AIVehicleDriveToPointAutonomousCommand();
        let t3: Vector3;
        t3.X = targetPos.X;
        t3.Y = targetPos.Y;
        t3.Z = targetPos.Z;
        cmd.targetPosition = t3;
        cmd.minSpeed = minSpd;
        cmd.maxSpeed = maxSpd;
        cmd.clearTrafficOnPath = true;
        cmd.minimumDistanceToTarget = 10.0;
        cmd.useKinematic = false;
        cmd.needDriver = true;
        let evt: ref<AICommandEvent> = new AICommandEvent();
        evt.command = cmd;
        veh.QueueEvent(evt);
    }

    private func ReleaseTrafficRival(veh: ref<WheeledObject>) -> Void {
        if !IsDefined(veh) || !veh.IsAttached() {
            return;
        }
        let cmd: ref<AIVehicleJoinTrafficCommand> = new AIVehicleJoinTrafficCommand();
        cmd.useKinematic = false;
        cmd.needDriver = true;
        let evt: ref<AICommandEvent> = new AICommandEvent();
        evt.command = cmd;
        veh.QueueEvent(evt);
    }

    private func BuildRouteFromStart(gi: GameInstance, startPos: Vector4, fwd: Vector4, isSprint: Bool) -> Void {
        ArrayClear(this.m_waypoints);
        let fLen: Float = SqrtF(fwd.X * fwd.X + fwd.Y * fwd.Y);
        let fx: Float = fLen > 0.001 ? (fwd.X / fLen) : 0.0;
        let fy: Float = fLen > 0.001 ? (fwd.Y / fLen) : 1.0;

        if !isSprint {
            // Drag: ~340m straight 2-waypoint strip
            let d1: Float = 170.0;
            let d2: Float = 340.0;
            let p1: Vector4 = startPos;
            p1.X += fx * d1; p1.Y += fy * d1;
            let p2: Vector4 = startPos;
            p2.X += fx * d2; p2.Y += fy * d2;
            ArrayPush(this.m_waypoints, this.GroundPosTight(gi, p1, 0.35));
            ArrayPush(this.m_waypoints, this.GroundPosTight(gi, p2, 0.35));
        } else {
            // Sprint: ~1000m 4-checkpoint urban sprint
            let step: Int32 = 1;
            while step <= 4 {
                let dist: Float = Cast<Float>(step) * 250.0;
                let p: Vector4 = startPos;
                p.X += fx * dist;
                p.Y += fy * dist;
                ArrayPush(this.m_waypoints, this.GroundPosTight(gi, p, 0.35));
                step += 1;
            }
        }
        this.m_playerWpIdx = 0;
        this.m_rivalWpIdx = 0;
        if ArraySize(this.m_waypoints) > 0 {
            this.SetMappinAt(this.m_waypoints[0]);
        }
    }

    private func BeginRaceTrigger(playerVeh: ref<VehicleObject>, hudSys: ref<Edgerunners2079HudSystem>) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        this.m_startPos = playerVeh.GetWorldPosition();
        this.m_startFwd = playerVeh.GetWorldForward();

        // Alternate/randomize Drag (0) vs Sprint (1)
        this.m_raceCounter += 1;
        let randRoll: Int32 = RandRange(0, 2);
        let isSprint: Bool = randRoll == 1;
        this.m_raceType = isSprint ? ECb2079StreetRaceType.Sprint : ECb2079StreetRaceType.Drag;
        this.BuildRouteFromStart(gi, this.m_startPos, this.m_startFwd, isSprint);
        this.m_lastWinner = 0;

        // 1. Try closest same-direction traffic car first
        let trafficRival: ref<WheeledObject> = this.FindClosestSameDirectionTraffic(playerVeh);
        if IsDefined(trafficRival) {
            let driverObj: wref<GameObject> = VehicleComponent.GetDriverMounted(gi, trafficRival.GetEntityID());
            let driverPuppet: ref<ScriptedPuppet> = driverObj as ScriptedPuppet;
            this.m_rivalVehicle = trafficRival;
            this.m_rivalDriver = driverPuppet;
            this.m_rivalSpawnedByUs = false;
            this.m_rivalIsNcpd = this.IsCandidateNcpd(trafficRival);
            this.m_rivalKind = this.m_rivalIsNcpd ? ECb2079StreetRivalKind.NcpdCruiser : ECb2079StreetRivalKind.Traffic;

            trafficRival.TurnEngineOn(true);
            trafficRival.PhysicsWakeUp();
            let prevSpawn: ref<PreventionSpawnSystem> = GameInstance.GetPreventionSpawnSystem(gi);
            if IsDefined(prevSpawn) {
                prevSpawn.InterruptAllActionAndCommands(trafficRival);
            }
            this.IsolateDriver(driverPuppet);
            if this.m_rivalIsNcpd {
                trafficRival.ToggleSiren(true);
            }

            this.m_state = ECb2079StreetRaceState.Countdown;
            this.m_countdownTimer = 2.0;
            this.m_raceElapsed = 0.0;
            this.m_cmdRefreshAccum = 0.0;
            if IsDefined(hudSys) {
                let kindStr: String = this.m_rivalIsNcpd ? "NCPD CRUISER" : "STREET TRAFFIC";
                let typeStr: String = isSprint ? "SPRINT (1.0 KM)" : "DRAG (340M)";
                hudSys.ShowBanner("BURNOUT CHALLENGE ACCEPTED: " + kindStr + " " + typeStr + "!");
            }
            return true;
        }

        // 2. NCPD Cruiser fallback spawn
        let prevSpawn2: ref<PreventionSpawnSystem> = GameInstance.GetPreventionSpawnSystem(gi);
        if !IsDefined(prevSpawn2) {
            return false;
        }
        let passengers: array<TweakDBID>;
        ArrayPush(passengers, t"Character.prevention_police_handgun_ma");
        let distRange: Vector2;
        distRange.X = 18.0;
        distRange.Y = 48.0;
        let angleRange: Vector2;
        angleRange.X = 0.0;
        angleRange.Y = 180.0;
        let strat: ref<SearchFromAnywhereStrategyRequest> = SearchFromAnywhereStrategyRequest.Create(distRange, angleRange);
        this.m_pendingSpawnReqId = prevSpawn2.RequestChaseVehicle(t"Vehicle.cb2079_ai_rival_ncpd", passengers, strat);
        if this.m_pendingSpawnReqId == 0u {
            this.m_lastTriggerDebug = "RequestChaseVehicle_returned_0";
            this.ClearMappin();
            ArrayClear(this.m_waypoints);
            return false;
        }
        this.m_lastTriggerDebug = "spawning_ncpd_req=" + IntToString(Cast<Int32>(this.m_pendingSpawnReqId));
        this.m_pendingSpawnActive = true;
        this.m_spawnWaitTimer = 8.0;
        this.m_rivalKind = ECb2079StreetRivalKind.NcpdCruiser;
        this.m_rivalIsNcpd = true;
        this.m_rivalSpawnedByUs = true;
        this.m_state = ECb2079StreetRaceState.SpawningRival;
        if IsDefined(hudSys) {
            hudSys.ShowBanner("NCPD PATROL ROLLING UP TO LINE...");
        }
        return true;
    }

    // Main-thread activation marshaled from PreventionSpawnSystem.SpawnRequestFinished
    private func OnCb2079StreetNcpdSpawnedRequest(request: ref<Cb2079StreetNcpdSpawnedRequest>) -> Void {
        if !IsDefined(request) || !this.m_pendingSpawnActive || request.requestId != this.m_pendingSpawnReqId {
            return;
        }
        this.m_pendingSpawnActive = false;
        let veh: ref<WheeledObject> = request.vehicle;
        let driver: ref<ScriptedPuppet> = request.driver;
        if !IsDefined(veh) || !veh.IsAttached() {
            this.AbortActiveRace();
            return;
        }

        let gi: GameInstance = this.GetGameInstance();
        this.m_rivalVehicle = veh;
        this.m_rivalDriver = driver;
        this.m_rivalKind = ECb2079StreetRivalKind.NcpdCruiser;
        this.m_rivalIsNcpd = true;
        this.m_rivalSpawnedByUs = true;

        // Place NCPD cruiser on side lane aligned with player heading
        let fLen: Float = SqrtF(this.m_startFwd.X * this.m_startFwd.X + this.m_startFwd.Y * this.m_startFwd.Y);
        let fx: Float = fLen > 0.001 ? (this.m_startFwd.X / fLen) : 0.0;
        let fy: Float = fLen > 0.001 ? (this.m_startFwd.Y / fLen) : 1.0;
        let rx: Float = fy;
        let ry: Float = -fx;

        let lanePos: Vector4 = this.m_startPos;
        lanePos.X += rx * 3.8 + fx * 1.5;
        lanePos.Y += ry * 3.8 + fy * 1.5;
        lanePos = this.GroundPosTight(gi, lanePos, 0.25);

        let yawDeg: Float = Rad2Deg(AtanF(fy, fx)) - 90.0;
        let rot: EulerAngles;
        rot.Yaw = yawDeg;
        let tp: ref<TeleportationFacility> = GameInstance.GetTeleportationFacility(gi);
        if IsDefined(tp) {
            tp.Teleport(veh, lanePos, rot);
        }

        veh.TurnEngineOn(true);
        veh.PhysicsWakeUp();
        veh.ToggleSiren(true);
        let prevSpawn: ref<PreventionSpawnSystem> = GameInstance.GetPreventionSpawnSystem(gi);
        if IsDefined(prevSpawn) {
            prevSpawn.InterruptAllActionAndCommands(veh);
        }
        this.IsolateDriver(driver);

        this.m_state = ECb2079StreetRaceState.Countdown;
        this.m_countdownTimer = 2.0;
        this.m_raceElapsed = 0.0;
        this.m_cmdRefreshAccum = 0.0;
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        if IsDefined(hudSys) {
            let typeStr: String = Equals(this.m_raceType, ECb2079StreetRaceType.Sprint) ? "SPRINT (1.0 KM)" : "DRAG (340M)";
            hudSys.ShowBanner("NCPD CRUISER AT THE LINE: " + typeStr + " - GET READY!");
        }
    }

    private func ApplyNcpdWinWantedStar(gi: GameInstance) -> Void {
        let prevSys: ref<PreventionSystem> = GameInstance.GetScriptableSystemsContainer(gi).Get(n"PreventionSystem") as PreventionSystem;
        if !IsDefined(prevSys) {
            return;
        }
        let curHeat: Int32 = Cast<Int32>(prevSys.GetHeatStageAsInt());
        if curHeat < 5 {
            let req: ref<SetWantedLevel> = new SetWantedLevel();
            req.m_wantedLevel = IntToEPreventionHeatStage(curHeat + 1);
            req.m_forcePlayerPositionAsLastCrimePoint = true;
            req.m_resetGreyStars = true;
            req.m_forceIgnoreSecurityAreas = true;
            prevSys.QueueRequest(req);
        }
    }

    private func FinishRace(playerWon: Bool) -> Void {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        let wasNcpd: Bool = this.m_rivalIsNcpd;
        let isSprint: Bool = Equals(this.m_raceType, ECb2079StreetRaceType.Sprint);

        this.m_lastWinner = playerWon ? 1 : 2;
        this.m_completedRaces += 1;

        if playerWon {
            let reward: Int32 = isSprint ? 3000 : 1500;
            if wasNcpd {
                reward += 500;
            }
            if IsDefined(stateSys) {
                stateSys.AwardMoney(reward);
            }
            if wasNcpd {
                this.ApplyNcpdWinWantedStar(gi);
                if IsDefined(hudSys) {
                    hudSys.ShowBanner("BEAT NCPD CRUISER! +" + IntToString(reward) + " E$ | +1 WANTED STAR!");
                }
            } else if IsDefined(hudSys) {
                hudSys.ShowBanner("STREET RACE WON! +" + IntToString(reward) + " E$");
            }
        } else if IsDefined(hudSys) {
            hudSys.ShowBanner("STREET RACE LOST - RIVAL CROSSED FIRST");
        }

        this.TeardownRivalRuntime();
        this.ClearMappin();
        ArrayClear(this.m_waypoints);
        this.m_state = ECb2079StreetRaceState.Idle;
        this.m_hudStatus = "";
        this.m_cooldownTimer = 8.0;
    }

    private func TeardownRivalRuntime() -> Void {
        let gi: GameInstance = this.GetGameInstance();
        let prevSpawn: ref<PreventionSpawnSystem> = GameInstance.GetPreventionSpawnSystem(gi);
        if this.m_pendingSpawnActive && this.m_pendingSpawnReqId != 0u && IsDefined(prevSpawn) {
            prevSpawn.CancelSpawnRequest(this.m_pendingSpawnReqId);
        }
        this.m_pendingSpawnActive = false;
        this.m_pendingSpawnReqId = 0u;

        let rv: ref<WheeledObject> = this.m_rivalVehicle;
        if IsDefined(rv) && rv.IsAttached() {
            if this.m_rivalSpawnedByUs {
                if IsDefined(prevSpawn) {
                    prevSpawn.RequestDespawnVehicleAndPassengers(rv);
                }
            } else {
                // Never RequestDespawn* on ambient crowd cars; release cleanly back to traffic AI
                this.ReleaseTrafficRival(rv);
            }
        }
        this.m_rivalVehicle = null;
        this.m_rivalDriver = null;
        this.m_rivalSpawnedByUs = false;
    }

    public func AbortActiveRace() -> Void {
        this.TeardownRivalRuntime();
        this.ClearMappin();
        ArrayClear(this.m_waypoints);
        this.m_state = ECb2079StreetRaceState.Idle;
        this.m_hudStatus = "";
        this.m_burnoutAccum = 0.0;
        this.m_burnoutCueShown = false;
    }

    public func Tick(
        dt: Float,
        player: ref<PlayerPuppet>,
        veh: ref<VehicleObject>,
        accelHeld: Bool,
        brakeOrHandbrakeHeld: Bool,
        testBurnoutOverride: Bool,
        blSys: ref<Edgerunners2079BlacklistSystem>,
        aiSys: ref<Edgerunners2079AiDriftSystem>,
        hudSys: ref<Edgerunners2079HudSystem>
    ) -> Void {
        let gi: GameInstance = this.GetGameInstance();
        if this.m_cooldownTimer > 0.0 {
            this.m_cooldownTimer = MaxF(0.0, this.m_cooldownTimer - dt);
        }

        // If player exited vehicle during active race, abort cleanly
        if NotEquals(this.m_state, ECb2079StreetRaceState.Idle) {
            if !IsDefined(veh) || !veh.IsPlayerDriver() {
                this.AbortActiveRace();
                return;
            }
        }

        // 1. IDLE: Burnout + Intersection Detection
        if Equals(this.m_state, ECb2079StreetRaceState.Idle) {
            this.m_hudStatus = "";
            if testBurnoutOverride && Equals(this.m_lastTriggerDebug, "") {
                this.m_lastTriggerDebug = "tick_entered";
            }
            if !IsDefined(player) || !IsDefined(veh) || !veh.IsPlayerDriver() || !IsDefined(veh as WheeledObject) || IsDefined(veh as BikeObject) {
                if testBurnoutOverride {
                    this.m_lastTriggerDebug = !IsDefined(veh) ? "no_veh" : (!veh.IsPlayerDriver() ? "not_driver" : "not_4wheel");
                }
                this.m_burnoutAccum = 0.0;
                this.m_burnoutCueShown = false;
                this.m_offInterHintShown = false;
                return;
            }
            if this.m_cooldownTimer > 0.0
                || Cb2079QuestExemptions.IsExemptSceneForOnFootEcu(gi, player)
                || (IsDefined(blSys) && blSys.IsRaceActive())
                || (IsDefined(aiSys) && aiSys.IsRivalActive()) {
                if testBurnoutOverride {
                    this.m_lastTriggerDebug = this.m_cooldownTimer > 0.0 ? "cooldown" : "gated_scene_or_race";
                }
                this.m_burnoutAccum = 0.0;
                this.m_burnoutCueShown = false;
                return;
            }

            let speed2D: Float = Vector4.Length2D(veh.GetLinearVelocity());
            let bb: ref<IBlackboard> = veh.GetBlackboard();
            let isHb: Bool = IsDefined(bb) && bb.GetInt(GetAllBlackboardDefs().Vehicle.IsHandbraking) > 0;
            let rpmVal: Float = IsDefined(bb) ? bb.GetFloat(GetAllBlackboardDefs().Vehicle.RPMValue) : 0.0;
            let rpmMax: Float = IsDefined(bb) ? MaxF(bb.GetFloat(GetAllBlackboardDefs().Vehicle.RPMMax), 1000.0) : 6000.0;
            let rpmRatio: Float = rpmVal / rpmMax;
            let meanSlip: Float = IsDefined(bb) ? bb.GetFloat(GetAllBlackboardDefs().Vehicle.MeanSlipRatio) : 0.0;
            let wheelSpin: Bool = testBurnoutOverride || rpmRatio >= 0.40 || veh.IsSkidding(0.08) || meanSlip > 0.12;
            let holdingBurnout: Bool = speed2D < 5.5 && accelHeld && (brakeOrHandbrakeHeld || isHb) && wheelSpin;
            if testBurnoutOverride && !holdingBurnout {
                this.m_lastTriggerDebug = "holding_false_spd=" + IntToString(Cast<Int32>(speed2D));
            }

            if holdingBurnout {
                this.m_burnoutAccum += dt;
                if this.m_burnoutAccum >= 0.35 && !this.m_burnoutCueShown {
                    this.m_burnoutCueShown = true;
                    if IsDefined(hudSys) {
                        hudSys.ShowBanner("REVVING AT INTERSECTION... HOLD BURNOUT FOR STREET RACE");
                    }
                }
                if this.m_burnoutAccum >= 0.70 {
                    this.m_burnoutAccum = 0.0;
                    this.m_burnoutCueShown = false;
                    let prevSpawn: ref<PreventionSpawnSystem> = GameInstance.GetPreventionSpawnSystem(gi);
                    let inRange: Bool = false;
                    let dbgDist: Float = -1.0;
                    let pPos: Vector4 = veh.GetWorldPosition();
                    if IsDefined(prevSpawn) {
                        let interPt: Vector4 = prevSpawn.GetIntersectionInFrontOfPlayerPos();
                        if !Vector4.IsXYZZero(interPt) {
                            let dx: Float = interPt.X - pPos.X;
                            let dy: Float = interPt.Y - pPos.Y;
                            dbgDist = SqrtF(dx * dx + dy * dy);
                            inRange = dbgDist <= 140.0;
                        }
                    }
                    // Stationary / Heat_1 fallback: GetIntersectionInFrontOfPlayerPos() can return (0,0,0) or a distant point (>140m);
                    // verify open drivable road surface 20m ahead via tight +2.0m..-3.0m raycast
                    if !inRange {
                        let pFwd: Vector4 = veh.GetWorldForward();
                        let fLen: Float = SqrtF(pFwd.X * pFwd.X + pFwd.Y * pFwd.Y);
                        if fLen > 0.001 {
                            let probe: Vector4 = pPos;
                            probe.X += (pFwd.X / fLen) * 20.0;
                            probe.Y += (pFwd.Y / fLen) * 20.0;
                            let grounded: Vector4 = this.GroundPosTight(gi, probe, 0.0);
                            if AbsF(grounded.Z - pPos.Z) <= 2.5 {
                                inRange = true;
                                dbgDist = 20.0;
                            }
                        }
                    }
                    if inRange {
                        this.m_offInterHintShown = false;
                        this.m_lastTriggerDebug = "triggered_dist=" + IntToString(Cast<Int32>(dbgDist));
                        this.BeginRaceTrigger(veh, hudSys);
                    } else {
                        this.m_lastTriggerDebug = "off_intersection_dist=" + IntToString(Cast<Int32>(dbgDist));
                        if !this.m_offInterHintShown {
                            this.m_offInterHintShown = true;
                            if IsDefined(hudSys) {
                                hudSys.ShowBanner("PULL UP TO A CITY INTERSECTION TO TRIGGER STREET RACE");
                            }
                        }
                    }
                }
            } else {
                this.m_burnoutAccum = 0.0;
                this.m_burnoutCueShown = false;
                if !accelHeld {
                    this.m_offInterHintShown = false;
                }
            }
            return;
        }

        // 2. SPAWNING RIVAL (timeout guard)
        if Equals(this.m_state, ECb2079StreetRaceState.SpawningRival) {
            this.m_spawnWaitTimer -= dt;
            this.m_hudStatus = "STREET RACE | NCPD ROLLING UP...";
            if this.m_spawnWaitTimer <= 0.0 {
                this.AbortActiveRace();
            }
            return;
        }

        let rv: ref<WheeledObject> = this.m_rivalVehicle;
        if !IsDefined(rv) || !rv.IsAttached() || rv.IsDestroyed() {
            this.AbortActiveRace();
            return;
        }

        let pPos2: Vector4 = veh.GetWorldPosition();
        let rPos2: Vector4 = rv.GetWorldPosition();
        let rdx: Float = rPos2.X - pPos2.X;
        let rdy: Float = rPos2.Y - pPos2.Y;
        this.m_rivalDist2D = SqrtF(rdx * rdx + rdy * rdy);

        // 3. COUNTDOWN (2.0s)
        if Equals(this.m_state, ECb2079StreetRaceState.Countdown) {
            this.m_countdownTimer -= dt;
            let typeTag: String = Equals(this.m_raceType, ECb2079StreetRaceType.Sprint) ? "SPRINT" : "DRAG";
            let rivalTag: String = this.m_rivalIsNcpd ? "NCPD" : "TRAFFIC";
            let cdSec: Int32 = CeilF(this.m_countdownTimer);
            if cdSec < 1 { cdSec = 1; }
            this.m_hudStatus = typeTag + " vs " + rivalTag + " | LAUNCH IN " + IntToString(cdSec) + "s";
            if this.m_countdownTimer <= 0.0 {
                this.m_state = ECb2079StreetRaceState.Racing;
                if ArraySize(this.m_waypoints) > 0 {
                    let maxSpd: Float = Equals(this.m_raceType, ECb2079StreetRaceType.Drag) ? 44.0 : 38.0;
                    this.DispatchDriveToWaypoint(rv, this.m_waypoints[0], 18.0, maxSpd);
                }
                if IsDefined(hudSys) {
                    hudSys.ShowBanner("GO!! " + typeTag + " STREET RACE LIVE!");
                }
            }
            return;
        }

        // 4. RACING
        this.m_raceElapsed += dt;
        let wpCount: Int32 = ArraySize(this.m_waypoints);
        if wpCount <= 0 {
            this.AbortActiveRace();
            return;
        }

        // Player checkpoint / finish check
        let pTarget: Vector4 = this.m_waypoints[Clamp(this.m_playerWpIdx, 0, wpCount - 1)];
        let pdx: Float = pTarget.X - pPos2.X;
        let pdy: Float = pTarget.Y - pPos2.Y;
        let pDist: Float = SqrtF(pdx * pdx + pdy * pdy);
        if pDist <= 26.0 {
            if this.m_playerWpIdx >= wpCount - 1 {
                this.FinishRace(true);
                return;
            }
            this.m_playerWpIdx += 1;
            this.SetMappinAt(this.m_waypoints[this.m_playerWpIdx]);
        }

        // Rival checkpoint / finish check + capped rubber-band boost (<= 1.2 m/s per tick)
        let rTarget: Vector4 = this.m_waypoints[Clamp(this.m_rivalWpIdx, 0, wpCount - 1)];
        let tdx: Float = rTarget.X - rPos2.X;
        let tdy: Float = rTarget.Y - rPos2.Y;
        let rWpDist: Float = SqrtF(tdx * tdx + tdy * tdy);
        if rWpDist <= 26.0 {
            if this.m_rivalWpIdx >= wpCount - 1 {
                this.FinishRace(false);
                return;
            }
            this.m_rivalWpIdx += 1;
            let maxSpd2: Float = Equals(this.m_raceType, ECb2079StreetRaceType.Drag) ? 44.0 : 38.0;
            this.DispatchDriveToWaypoint(rv, this.m_waypoints[this.m_rivalWpIdx], 18.0, maxSpd2);
        }

        this.m_cmdRefreshAccum += dt;
        if this.m_cmdRefreshAccum >= 1.5 {
            this.m_cmdRefreshAccum = 0.0;
            let maxSpd3: Float = Equals(this.m_raceType, ECb2079StreetRaceType.Drag) ? 44.0 : 38.0;
            this.DispatchDriveToWaypoint(rv, this.m_waypoints[Clamp(this.m_rivalWpIdx, 0, wpCount - 1)], 18.0, maxSpd3);
        }

        // Capped rubber-band / launch assist when rival lags behind player
        let rSpd: Float = Vector4.Length2D(rv.GetLinearVelocity());
        if rSpd < 34.0 && this.m_rivalDist2D > 18.0 && !rv.IsFlippedOver() {
            let rFwd: Vector4 = rv.GetWorldForward();
            let rfLen: Float = SqrtF(rFwd.X * rFwd.X + rFwd.Y * rFwd.Y);
            if rfLen > 0.001 {
                let dv: Float = ClampF(6.5 * dt, 0.0, 1.2);
                let imp: ref<PhysicalImpulseEvent> = new PhysicalImpulseEvent();
                imp.radius = 1.0;
                let mass: Float = ClampF(rv.GetTotalMass(), 800.0, 2400.0);
                imp.worldImpulse.X = (rFwd.X / rfLen) * dv * mass;
                imp.worldImpulse.Y = (rFwd.Y / rfLen) * dv * mass;
                imp.worldImpulse.Z = 0.0;
                imp.worldPosition = Vector4.Vector4To3(rPos2);
                rv.QueueEvent(imp);
            }
        }

        let typeTag2: String = Equals(this.m_raceType, ECb2079StreetRaceType.Sprint) ? "SPRINT" : "DRAG";
        let rivalTag2: String = this.m_rivalIsNcpd ? "NCPD" : "TRAFFIC";
        this.m_hudStatus = typeTag2 + " vs " + rivalTag2
            + " | CP " + IntToString(this.m_playerWpIdx + 1) + "/" + IntToString(wpCount)
            + " | " + IntToString(Cast<Int32>(pDist)) + "m";
    }
}
