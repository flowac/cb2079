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
    }

    public func GetBustedThresholdForSlot(slot: Int32) -> Float {
        if slot < 0 || slot > 14 {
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

    public func TriggerPermanentLoss(veh: ref<VehicleObject>, isImpound: Bool) -> Void {
        if this.m_bustInProgress {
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
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) {
            return;
        }
        let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
        if slot < 0 {
            return;
        }
        if stateSys.IsSlotLostOrImpounded(slot) {
            return;
        }

        // Notify Blacklist system if racing
        let blSys: ref<Edgerunners2079BlacklistSystem> = Edgerunners2079BlacklistSystem.Get(gi);
        if IsDefined(blSys) && blSys.IsRaceActive() {
            blSys.AbortRaceForVehicleLoss(isImpound);
        }

        if isImpound {
            stateSys.SetFact(Cb2079Facts.SlotImpounded(slot), 1);
            stateSys.SetFact(Cb2079Facts.TotalBusted(), stateSys.GetFact(Cb2079Facts.TotalBusted()) + 1);
        } else {
            stateSys.SetFact(Cb2079Facts.SlotLost(slot), 1);
        }
        stateSys.SetFact(Cb2079Facts.TotalLostCars(), stateSys.GetFact(Cb2079Facts.TotalLostCars()) + 1);
        stateSys.ResetSlotCustomFacts(slot);
        stateSys.RevokeAllRecordsForSlot(slot);

        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        if IsDefined(hudSys) {
            let carName: String = stateSys.GetSlotDisplayName(slot);
            if isImpound {
                hudSys.ShowBanner("BUSTED - VEHICLE IMPOUNDED: " + carName);
            } else {
                hudSys.ShowBanner("VEHICLE PERMANENTLY LOST: " + carName);
            }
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

        // 1. 3.0s continuous submersion debounce (unified with NotifyWaterEvent)
        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        let subVeh: ref<VehicleObject> = this.m_submergedVehicle;
        let waterEvtMatches: Bool = this.m_waterEventSubmerged && IsDefined(subVeh) && subVeh.GetEntityID() == veh.GetEntityID();
        if (IsDefined(ps) && ps.GetIsSubmerged()) || waterEvtMatches {
            this.m_submersionTimer += dt;
            if this.m_submersionTimer >= 3.0 {
                this.m_submersionTimer = 0.0;
                this.m_waterEventSubmerged = false;
                this.m_submergedVehicle = null;
                this.TriggerPermanentLoss(veh, false);
                return;
            }
        } else {
            this.m_submersionTimer = 0.0;
        }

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
            // Deduct NCPD fine (up to 1500 eddies)
            let bal: Int32 = stateSys.GetPlayerMoney();
            let fine: Int32 = Min(bal, 1500);
            if fine > 0 {
                stateSys.TrySpendMoney(fine);
            }
            if !stateSys.IsSlotLostOrImpounded(impoundedSlot) {
                stateSys.SetFact(Cb2079Facts.SlotImpounded(impoundedSlot), 1);
                stateSys.SetFact(Cb2079Facts.TotalBusted(), stateSys.GetFact(Cb2079Facts.TotalBusted()) + 1);
                stateSys.SetFact(Cb2079Facts.TotalLostCars(), stateSys.GetFact(Cb2079Facts.TotalLostCars()) + 1);
                stateSys.ResetSlotCustomFacts(impoundedSlot);
                stateSys.RevokeAllRecordsForSlot(impoundedSlot);
            }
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
            hudSys.ShowBanner("BUSTED - VEHICLE IMPOUNDED BY NCPD");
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

@wrapMethod(VehicleComponent)
protected cb func OnDeath(evt: ref<gameDeathEvent>) -> Bool {
    let ret: Bool = wrappedMethod(evt);
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) {
        let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(veh.GetGame());
        if IsDefined(lossSys) {
            lossSys.TriggerPermanentLoss(veh, false);
        }
    }
    return ret;
}

@wrapMethod(VehicleComponent)
protected cb func OnVehicleWaterEvent(evt: ref<VehicleWaterEvent>) -> Bool {
    let ret: Bool = wrappedMethod(evt);
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) && IsDefined(evt) {
        let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(veh.GetGame());
        if IsDefined(lossSys) {
            lossSys.NotifyWaterEvent(veh, evt.isInWater);
        }
    }
    return ret;
}

@wrapMethod(VehicleComponent)
protected cb func OnVehicleRepairEvent(re: ref<VehicleRepairEvent>) -> Bool {
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(veh.GetGame());
        if IsDefined(stateSys) {
            let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
            if slot >= 0 && stateSys.IsSlotLostOrImpounded(slot) {
                return false;
            }
        }
    }
    return wrappedMethod(re);
}
