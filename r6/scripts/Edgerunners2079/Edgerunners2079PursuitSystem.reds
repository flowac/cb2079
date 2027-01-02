module Edgerunners2079

public enum Cb2079PursuitState {
    Idle = 0,
    Active = 1,
    Evading = 2,
    Escaped = 3,
    Busted = 4
}

public class Cb2079SpikeStripEntry {
    public let cruiser: wref<WheeledObject>;
    public let cruiserId: EntityID;
    public let spawnPos: Vector4;
    public let spawnFwd: Vector4;
    public let sideSign: Float;
    public let stripCenterOffset: Float;
    public let halfLength: Float;
    public let halfWidth: Float;
    public let poppedMask: Int32;
    public let lastPlayerSide: Float;
    public let hasSideSample: Bool;
    public let breached: Bool;
    public let hitAnyTire: Bool;
    public let deflectedByKnobbies: Bool;
    public let autoKerenzikovTriggered: Bool;
    public let createdSimTime: Float;
}

// Safe PoliceAgentRegistry unit counts (manual 0 ..< Size() loops; avoids vanilla off-by-one helpers)
@addMethod(PreventionSystem)
public func Cb2079GetPursuitUnitCounts(out activeVehs: Int32, out supportVehs: Int32, out roadblockVehs: Int32) -> Void {
    activeVehs = 0;
    supportVehs = 0;
    roadblockVehs = 0;
    if !IsDefined(this.m_agentRegistry) {
        return;
    }
    let vehs: array<ref<VehicleAgent>> = this.m_agentRegistry.GetVehicleList();
    let i: Int32 = 0;
    let count: Int32 = ArraySize(vehs);
    while i < count {
        let vAgent: ref<VehicleAgent> = vehs[i];
        if IsDefined(vAgent) && IsDefined(vAgent.unit) && !vAgent.unit.IsDestroyed() {
            activeVehs += 1;
        }
        i += 1;
    }
    supportVehs = this.m_agentRegistry.GetSupportVehicleCount();
    roadblockVehs = this.m_agentRegistry.GetRoadblockCount();
}

@addMethod(PreventionSystem)
public func Cb2079RegisterRoadblockTicket(ticketID: Uint32) -> Void {
    if IsDefined(this.m_agentRegistry) && ticketID != 0u {
        this.m_agentRegistry.CreateTicket(ticketID, vehiclePoliceStrategy.None);
    }
}

public class Edgerunners2079PursuitSystem extends ScriptableSystem {
    private let m_state: Cb2079PursuitState;
    private let m_chaseStartSimTime: Float;
    private let m_chaseElapsed: Float;
    private let m_evadeStartSimTime: Float;
    private let m_summaryTimer: Float;
    private let m_testEvadeSuppressUntil: Float;
    private let m_bustedLatched: Bool;
    private let m_peakHeat: Int32;

    // Live pursuit counters
    private let m_costToState: Int32;
    private let m_bounty: Int32;
    private let m_infractionsCount: Int32;
    private let m_unitsDisabled: Int32;
    private let m_roadblocksBreached: Int32;
    private let m_spikeStripsDodged: Int32;
    private let m_spikeStripsHit: Int32;
    private let m_spikeStripsDeflected: Int32;
    private let m_brokenTiresPopped: Int32;
    private let m_spikeAutoKerenzikovCount: Int32;
    private let m_newRecordEarned: Bool;

    // Per-chase Police DB tracking
    private let m_chaseViolCounts: array<Int32>;
    private let m_chasePropCost: Int32;
    private let m_chaseTopSpeedMph: Int32;
    private let m_chaseVehSlot: Int32;
    private let m_caseFlushed: Bool;

    // Live ticker
    private let m_tickerText: String;
    private let m_tickerTimer: Float;
    private let m_lastHudGateDebug: String;
    private let m_lastTireToggleDebug: String;
    private let m_lastSpikeReflexDebug: String;

    // Continuous infraction cooldowns (simTime)
    private let m_cdSpeeding: Float;
    private let m_cdExcessiveSpeed: Float;
    private let m_cdReckless: Float;
    private let m_cdWorldImpact: Float;

    // Per-EntityID impact dedupe (1.5s) and disabled NCPD dedupe
    private let m_dedupeIds: array<EntityID>;
    private let m_dedupeTimes: array<Float>;
    private let m_disabledUnitIds: array<EntityID>;

    // Dynamic roadblock & spike-strip registry
    private let m_pendingRoadblockReqId: Uint32;
    private let m_pendingRoadblockActive: Bool;
    private let m_pendingRoadblockIsTest: Bool;
    private let m_lastRoadblockSpawnTime: Float;
    private let m_spikeStrips: array<ref<Cb2079SpikeStripEntry>>;

    // Previous-frame wheel positions for swept 2D OBB tire puncture test (eliminates 50 m/s tunneling)
    private let m_hasPrevWheels: Bool;
    private let m_prevWheelVehId: EntityID;
    private let m_prevWheel0: Vector4;
    private let m_prevWheel1: Vector4;
    private let m_prevWheel2: Vector4;
    private let m_prevWheel3: Vector4;

    public static func Get(gi: GameInstance) -> ref<Edgerunners2079PursuitSystem> {
        let sc: ref<ScriptableSystemsContainer> = GameInstance.GetScriptableSystemsContainer(gi);
        if !IsDefined(sc) {
            return null;
        }
        let sys: ref<Edgerunners2079PursuitSystem> = sc.Get(n"Edgerunners2079.Edgerunners2079PursuitSystem") as Edgerunners2079PursuitSystem;
        if !IsDefined(sys) {
            sys = sc.Get(n"Edgerunners2079PursuitSystem") as Edgerunners2079PursuitSystem;
        }
        return sys;
    }

    public func OnRestored(saveVersion: Int32, gameVersion: Int32) -> Void {
        this.ResetAllRuntimeState();
    }

    public func OnDetach() -> Void {
        // Pure state reset only (zero native entity/prevention teardown calls)
        this.ResetAllRuntimeState();
    }

    private func ClearChaseViolCounts() -> Void {
        ArrayClear(this.m_chaseViolCounts);
        let i: Int32 = 0;
        while i < 10 {
            ArrayPush(this.m_chaseViolCounts, 0);
            i += 1;
        }
    }

    private func ResetAllRuntimeState() -> Void {
        this.m_state = Cb2079PursuitState.Idle;
        this.m_chaseStartSimTime = 0.0;
        this.m_chaseElapsed = 0.0;
        this.m_evadeStartSimTime = 0.0;
        this.m_summaryTimer = 0.0;
        this.m_testEvadeSuppressUntil = 0.0;
        this.m_bustedLatched = false;
        this.m_peakHeat = 0;
        this.m_costToState = 0;
        this.m_bounty = 0;
        this.m_infractionsCount = 0;
        this.m_unitsDisabled = 0;
        this.m_roadblocksBreached = 0;
        this.m_spikeStripsDodged = 0;
        this.m_spikeStripsHit = 0;
        this.m_spikeStripsDeflected = 0;
        this.m_brokenTiresPopped = 0;
        this.m_spikeAutoKerenzikovCount = 0;
        this.m_newRecordEarned = false;
        this.ClearChaseViolCounts();
        this.m_chasePropCost = 0;
        this.m_chaseTopSpeedMph = 0;
        this.m_chaseVehSlot = 16;
        this.m_caseFlushed = false;
        this.m_tickerText = "";
        this.m_tickerTimer = 0.0;
        this.m_cdSpeeding = 0.0;
        this.m_cdExcessiveSpeed = 0.0;
        this.m_cdReckless = 0.0;
        this.m_cdWorldImpact = 0.0;
        ArrayClear(this.m_dedupeIds);
        ArrayClear(this.m_dedupeTimes);
        ArrayClear(this.m_disabledUnitIds);
        this.m_pendingRoadblockReqId = 0u;
        this.m_pendingRoadblockActive = false;
        this.m_pendingRoadblockIsTest = false;
        this.m_lastRoadblockSpawnTime = -999.0;
        ArrayClear(this.m_spikeStrips);
        this.m_hasPrevWheels = false;
    }

    private func BeginNewPursuit(nowSim: Float, heatLevel: Int32) -> Void {
        this.m_state = Cb2079PursuitState.Active;
        this.m_chaseStartSimTime = nowSim;
        this.m_chaseElapsed = 0.0;
        this.m_evadeStartSimTime = 0.0;
        this.m_summaryTimer = 0.0;
        this.m_testEvadeSuppressUntil = 0.0;
        this.m_bustedLatched = false;
        this.m_peakHeat = Max(1, heatLevel);
        this.m_costToState = 0;
        this.m_bounty = 0;
        this.m_infractionsCount = 0;
        this.m_unitsDisabled = 0;
        this.m_roadblocksBreached = 0;
        this.m_spikeStripsDodged = 0;
        this.m_spikeStripsHit = 0;
        this.m_spikeStripsDeflected = 0;
        this.m_brokenTiresPopped = 0;
        this.m_spikeAutoKerenzikovCount = 0;
        this.m_newRecordEarned = false;
        this.ClearChaseViolCounts();
        this.m_chasePropCost = 0;
        this.m_chaseTopSpeedMph = 0;
        this.m_chaseVehSlot = 16;
        this.m_caseFlushed = false;
        this.m_tickerText = "PURSUIT ENGAGED - EVADE NCPD!";
        this.m_tickerTimer = 3.0;
        this.m_cdSpeeding = nowSim - 10.0;
        this.m_cdExcessiveSpeed = nowSim - 10.0;
        this.m_cdReckless = nowSim - 10.0;
        this.m_cdWorldImpact = nowSim - 10.0;
        ArrayClear(this.m_dedupeIds);
        ArrayClear(this.m_dedupeTimes);
        ArrayClear(this.m_disabledUnitIds);
        this.RecomputeBounty();
    }

    // Public telemetry & CET/GITL getters
    public func GetPursuitStateInt() -> Int32 { return EnumInt(this.m_state); }
    public func IsPursuitActive() -> Bool {
        return Equals(this.m_state, Cb2079PursuitState.Active) || Equals(this.m_state, Cb2079PursuitState.Evading);
    }
    public func GetChaseElapsedSec() -> Float { return this.m_chaseElapsed; }
    public func GetCostToState() -> Int32 { return this.m_costToState; }
    public func GetBounty() -> Int32 { return this.m_bounty; }
    public func GetInfractionsCount() -> Int32 { return this.m_infractionsCount; }
    public func GetUnitsDisabledCount() -> Int32 { return this.m_unitsDisabled; }
    public func GetRoadblocksBreachedCount() -> Int32 { return this.m_roadblocksBreached; }
    public func GetSpikeStripsDodgedCount() -> Int32 { return this.m_spikeStripsDodged; }
    public func GetSpikeStripsHitCount() -> Int32 { return this.m_spikeStripsHit; }
    public func GetSpikeStripsDeflectedCount() -> Int32 { return this.m_spikeStripsDeflected; }
    public func IsVehicleAxleSpikeProofForTest(veh: ref<VehicleObject>, isRear: Bool) -> Bool {
        return this.IsVehicleAxleSpikeProof(this.GetGameInstance(), veh, isRear);
    }
    public func GetBrokenTiresPoppedCount() -> Int32 { return this.m_brokenTiresPopped; }
    public func GetSpikeAutoKerenzikovCount() -> Int32 { return this.m_spikeAutoKerenzikovCount; }
    public func ResetSpikeAutoKerenzikovCountForTest() -> Void { this.m_spikeAutoKerenzikovCount = 0; }
    public func GetActiveSpikeStripCount() -> Int32 { return ArraySize(this.m_spikeStrips); }

    public func ResetActiveSpikeStripsForTest() -> Void {
        let i: Int32 = 0;
        while i < ArraySize(this.m_spikeStrips) {
            this.m_spikeStrips[i].poppedMask = 0;
            this.m_spikeStrips[i].hitAnyTire = false;
            this.m_spikeStrips[i].deflectedByKnobbies = false;
            this.m_spikeStrips[i].autoKerenzikovTriggered = false;
            this.m_spikeStrips[i].hasSideSample = false;
            this.m_spikeStrips[i].breached = false;
            i += 1;
        }
        this.m_hasPrevWheels = false;
    }
    public func IsRoadblockSpawnPending() -> Bool { return this.m_pendingRoadblockActive; }
    public func GetPendingRoadblockReqId() -> Uint32 { return this.m_pendingRoadblockReqId; }
    public func GetLastTickerText() -> String { return this.m_tickerText; }
    public func GetHudGateDebug() -> String { return this.m_lastHudGateDebug; }
    public func GetLastTireToggleDebug() -> String { return this.m_lastTireToggleDebug; }
    public func GetLastSpikeReflexDebug() -> String { return this.m_lastSpikeReflexDebug; }

    public func GetActiveSpikeStripCenter(idx: Int32) -> Vector4 {
        let zero: Vector4;
        if idx < 0 || idx >= ArraySize(this.m_spikeStrips) {
            return zero;
        }
        let e: ref<Cb2079SpikeStripEntry> = this.m_spikeStrips[idx];
        let cruiser: ref<WheeledObject> = e.cruiser;
        if !IsDefined(cruiser) || !cruiser.IsAttached() {
            return zero;
        }
        let cPos: Vector4 = cruiser.GetWorldPosition();
        let cFwd: Vector4 = cruiser.GetWorldForward();
        if Vector4.Distance2D(cPos, e.spawnPos) > 8.0 {
            cPos = e.spawnPos;
            cFwd = e.spawnFwd;
        }
        let outPos: Vector4;
        outPos.X = cPos.X + cFwd.X * (e.sideSign * e.stripCenterOffset);
        outPos.Y = cPos.Y + cFwd.Y * (e.sideSign * e.stripCenterOffset);
        outPos.Z = cPos.Z;
        outPos.W = 1.0;
        return outPos;
    }

    public func GetActiveSpikeStripForward(idx: Int32) -> Vector4 {
        let zero: Vector4;
        if idx < 0 || idx >= ArraySize(this.m_spikeStrips) {
            return zero;
        }
        let cruiser: ref<WheeledObject> = this.m_spikeStrips[idx].cruiser;
        if !IsDefined(cruiser) || !cruiser.IsAttached() {
            return zero;
        }
        return cruiser.GetWorldForward();
    }

    public func GetActiveSpikeStripRight(idx: Int32) -> Vector4 {
        let zero: Vector4;
        if idx < 0 || idx >= ArraySize(this.m_spikeStrips) {
            return zero;
        }
        let cruiser: ref<WheeledObject> = this.m_spikeStrips[idx].cruiser;
        if !IsDefined(cruiser) || !cruiser.IsAttached() {
            return zero;
        }
        return cruiser.GetWorldRight();
    }

    public func GetActiveSpikeStripSideSign(idx: Int32) -> Float {
        if idx < 0 || idx >= ArraySize(this.m_spikeStrips) {
            return 0.0;
        }
        return this.m_spikeStrips[idx].sideSign;
    }

    // Off-Road Knobbies (tireSidewall == 3 or _wkn physics radius class == 3) are 100% spike-proof!
    public func IsPlayerVehicleSpikeProof(veh: ref<VehicleObject>) -> Bool {
        return this.IsVehicleSpikeProof(this.GetGameInstance(), veh);
    }

    public func DoesVehicleHaveFlatTire(veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(veh) {
            return false;
        }
        return VehicleComponent.HasFlatTire(this.GetGameInstance(), veh.GetEntityID());
    }

    public func IsVehicleAxleSpikeProof(gi: GameInstance, veh: ref<VehicleObject>, isRear: Bool) -> Bool {
        if !IsDefined(veh) {
            return false;
        }
        let recId: TweakDBID = veh.GetRecordID();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let slot: Int32 = -1;
        let isWknRec: Bool = false;
        if IsDefined(stateSys) {
            isWknRec = stateSys.GetPhysicsRadiusClassFromRecord(recId) == 3;
            slot = stateSys.GetSlotForRecord(recId);
        }
        let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(gi);
        if IsDefined(garageSys) {
            let sw: Int32 = isRear ? garageSys.GetTuneRearTireSidewall(veh, slot) : garageSys.GetTuneFrontTireSidewall(veh, slot);
            if sw == 3 {
                return true;
            }
            if isWknRec && !garageSys.GetTuneAxlesUnlinked(veh, slot) {
                return true;
            }
            return false;
        }
        return isWknRec;
    }

    public func IsVehicleSpikeProof(gi: GameInstance, veh: ref<VehicleObject>) -> Bool {
        return this.IsVehicleAxleSpikeProof(gi, veh, false) && this.IsVehicleAxleSpikeProof(gi, veh, true);
    }

    public func LatchBustedInProgress(vehSlot: Int32) -> Void {
        this.m_bustedLatched = true;
        if vehSlot >= 0 && vehSlot <= 16 {
            this.m_chaseVehSlot = vehSlot;
        }
    }

    public func NotifyPlayerBusted() -> Void {
        this.m_bustedLatched = true;
        if this.m_caseFlushed {
            return;
        }
        this.m_peakHeat = Max(1, this.m_peakHeat);
        this.m_state = Cb2079PursuitState.Busted;
        this.m_summaryTimer = 5.5;
        this.m_tickerText = "BUSTED BY NCPD - PURSUIT TERMINATED";
        this.m_tickerTimer = 5.5;
        this.PersistLifetimeCounters(false);
    }

    private func RecomputeBounty() -> Void {
        let heatMult: Float = 1.0 + Cast<Float>(Max(0, this.m_peakHeat - 1)) * 0.35;
        let baseHeatBounty: Int32 = Max(1, this.m_peakHeat) * 1500;
        let raw: Int32 = this.m_costToState
            + baseHeatBounty
            + (this.m_unitsDisabled * 5000)
            + (this.m_roadblocksBreached * 4000)
            + ((this.m_spikeStripsDodged + this.m_spikeStripsDeflected) * 3500);
        this.m_bounty = Cast<Int32>(Cast<Float>(raw) * heatMult);
    }

    private func PersistLifetimeCounters(escaped: Bool) -> Void {
        if this.m_caseFlushed {
            return;
        }
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) {
            return;
        }
        this.m_caseFlushed = true;
        this.RecomputeBounty();

        // Legacy pursuit facts (preserved intact)
        if this.m_infractionsCount > 0 {
            stateSys.AddFactClamped(Cb2079Facts.TotalInfractions(), this.m_infractionsCount);
        }
        if this.m_roadblocksBreached > 0 {
            stateSys.AddFactClamped(Cb2079Facts.TotalRoadblocksBreached(), this.m_roadblocksBreached);
        }
        if escaped {
            let bestB: Int32 = stateSys.GetFact(Cb2079Facts.BestPursuitBounty());
            let bestC: Int32 = stateSys.GetFact(Cb2079Facts.BestCostToState());
            if this.m_bounty > bestB {
                stateSys.SetFact(Cb2079Facts.BestPursuitBounty(), this.m_bounty);
                this.m_newRecordEarned = true;
            }
            if this.m_costToState > bestC {
                stateSys.SetFact(Cb2079Facts.BestCostToState(), this.m_costToState);
                this.m_newRecordEarned = true;
            }
        }

        // NCPD Police Violations DB — lifetime summary
        stateSys.AddFactClamped(Cb2079Facts.DbPursuitsTotal(), 1);
        if escaped {
            stateSys.AddFactClamped(Cb2079Facts.DbPursuitsEscaped(), 1);
        } else {
            stateSys.AddFactClamped(Cb2079Facts.DbPursuitsBusted(), 1);
        }
        if this.m_costToState > 0 {
            stateSys.AddFactClamped(Cb2079Facts.DbTotalCost(), this.m_costToState);
        }
        if this.m_bounty > 0 {
            stateSys.AddFactClamped(Cb2079Facts.DbTotalBounty(), this.m_bounty);
        }
        let durSec: Int32 = Max(0, Cast<Int32>(this.m_chaseElapsed));
        if durSec > stateSys.GetFact(Cb2079Facts.DbLongestSec()) {
            stateSys.SetFact(Cb2079Facts.DbLongestSec(), durSec);
        }
        if this.m_chaseTopSpeedMph > stateSys.GetFact(Cb2079Facts.DbTopSpeedMph()) {
            stateSys.SetFact(Cb2079Facts.DbTopSpeedMph(), this.m_chaseTopSpeedMph);
        }
        let peakH: Int32 = Max(1, this.m_peakHeat);
        if peakH > stateSys.GetFact(Cb2079Facts.DbPeakHeat()) {
            stateSys.SetFact(Cb2079Facts.DbPeakHeat(), peakH);
        }

        // NCPD Police Violations DB — 10 NFS MW violation categories
        let vIdx: Int32 = 0;
        let vCount: Int32 = ArraySize(this.m_chaseViolCounts);
        while vIdx < 10 && vIdx < vCount {
            if this.m_chaseViolCounts[vIdx] > 0 {
                stateSys.AddFactClamped(Cb2079Facts.DbViolFact(vIdx), this.m_chaseViolCounts[vIdx]);
            }
            vIdx += 1;
        }
        if this.m_chasePropCost > 0 {
            stateSys.AddFactClamped(Cb2079Facts.DbViolPropertyCost(), this.m_chasePropCost);
        }
        if this.m_spikeStripsDeflected > 0 {
            stateSys.AddFactClamped(Cb2079Facts.DbViolSpikesDeflected(), this.m_spikeStripsDeflected);
        }
        if this.m_spikeStripsHit > 0 {
            stateSys.AddFactClamped(Cb2079Facts.DbViolSpikesHit(), this.m_spikeStripsHit);
        }

        // Rolling 5-case ring buffer (ph0..ph4)
        let head: Int32 = ((stateSys.GetFact(Cb2079Facts.DbCaseHead()) % 5) + 5) % 5;
        let seq: Int32 = Max(0, stateSys.GetFact(Cb2079Facts.DbCaseSeq())) + 1;
        let outcome: Int32 = escaped ? 1 : 2;
        let meta: Int32 = Edgerunners2079StateSystem.PackCaseMeta(seq, this.m_chaseVehSlot, peakH, outcome);
        stateSys.SetFact(Cb2079Facts.PursuitHistMeta(head), meta);
        stateSys.SetFact(Cb2079Facts.PursuitHistDur(head), durSec);
        stateSys.SetFact(Cb2079Facts.PursuitHistCost(head), Max(0, this.m_costToState));
        stateSys.SetFact(Cb2079Facts.PursuitHistBounty(head), Max(0, this.m_bounty));
        stateSys.SetFact(Cb2079Facts.PursuitHistInf(head), Max(0, this.m_infractionsCount));
        stateSys.SetFact(Cb2079Facts.DbCaseSeq(), seq);
        stateSys.SetFact(Cb2079Facts.DbCaseHead(), (head + 1) % 5);
    }

    private func CheckAndMarkEntityDedupe(id: EntityID, nowSim: Float, cooldownSec: Float) -> Bool {
        if !EntityID.IsDefined(id) {
            return true;
        }
        let i: Int32 = 0;
        let n: Int32 = ArraySize(this.m_dedupeIds);
        while i < n {
            if this.m_dedupeIds[i] == id {
                if (nowSim - this.m_dedupeTimes[i]) < cooldownSec {
                    return false;
                }
                this.m_dedupeTimes[i] = nowSim;
                return true;
            }
            i += 1;
        }
        if n >= 64 {
            ArrayErase(this.m_dedupeIds, 0);
            ArrayErase(this.m_dedupeTimes, 0);
        }
        ArrayPush(this.m_dedupeIds, id);
        ArrayPush(this.m_dedupeTimes, nowSim);
        return true;
    }

    private func MarkDisabledUnitOnce(id: EntityID) -> Bool {
        if !EntityID.IsDefined(id) {
            return false;
        }
        let i: Int32 = 0;
        let n: Int32 = ArraySize(this.m_disabledUnitIds);
        while i < n {
            if this.m_disabledUnitIds[i] == id {
                return false;
            }
            i += 1;
        }
        ArrayPush(this.m_disabledUnitIds, id);
        return true;
    }

    public func RecordInfraction(label: String, costAdd: Int32) -> Void {
        this.RecordInfractionTyped(-1, label, costAdd);
    }

    public func RecordInfractionTyped(violationCode: Int32, label: String, costAdd: Int32) -> Void {
        if !this.IsPursuitActive() {
            return;
        }
        let addCost: Int32 = Max(0, costAdd);
        this.m_infractionsCount += 1;
        this.m_costToState += addCost;
        if ArraySize(this.m_chaseViolCounts) < 10 {
            this.ClearChaseViolCounts();
        }
        if violationCode >= 0 && violationCode < 10 {
            this.m_chaseViolCounts[violationCode] = this.m_chaseViolCounts[violationCode] + 1;
            if violationCode == 3 {
                this.m_chasePropCost += addCost;
            }
        }
        this.RecomputeBounty();
        if addCost > 0 {
            this.m_tickerText = "+" + label + " $" + IntToString(addCost);
        } else {
            this.m_tickerText = label;
        }
        this.m_tickerTimer = 3.2;
    }

    public func RecordSpeedSampleForTest(speedMph: Int32) -> Void {
        if speedMph > this.m_chaseTopSpeedMph {
            this.m_chaseTopSpeedMph = speedMph;
        }
    }

    private func FormatClockMMSS(secFloat: Float) -> String {
        let total: Int32 = Max(0, Cast<Int32>(secFloat));
        let mins: Int32 = total / 60;
        let secs: Int32 = total % 60;
        let mStr: String = mins < 10 ? ("0" + IntToString(mins)) : IntToString(mins);
        let sStr: String = secs < 10 ? ("0" + IntToString(secs)) : IntToString(secs);
        return mStr + ":" + sStr;
    }

    // Main-thread handler for worker-thread-marshaled damage/destruction/collision hooks
    private final func OnCb2079PursuitDamageRequest(req: ref<Cb2079PursuitDamageRequest>) -> Void {
        if !IsDefined(req) || !this.IsPursuitActive() {
            return;
        }
        let gi: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        if !IsDefined(player) {
            return;
        }
        let pVeh: ref<VehicleObject> = player.GetMountedVehicle();
        if !IsDefined(pVeh) || !pVeh.IsPlayerDriver() {
            return;
        }
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(gi));
        let pSpeed: Float = Vector4.Length2D(pVeh.GetLinearVelocity());

        if req.kind == 1 {
            // Property damage (GameObject / BaseDestructibleDevice OnPhysicalDestructionEvent)
            if pSpeed < 3.0 {
                return;
            }
            let distSq: Float = Vector4.DistanceSquared(pVeh.GetWorldPosition(), req.worldPos);
            if distSq > 256.0 {
                return;
            }
            if !this.CheckAndMarkEntityDedupe(req.targetEntityId, nowSim, 1.5) {
                return;
            }
            this.RecordInfractionTyped(3, "DAMAGE TO PROPERTY", 1250);
        } else if req.kind == 2 {
            // VehicleGridDestructionEvent
            if req.magnitude < 0.08 {
                return;
            }
            if req.hasOtherVehicle {
                if !this.CheckAndMarkEntityDedupe(req.otherEntityId, nowSim, 1.5) {
                    return;
                }
                if req.isPreventionTarget {
                    this.RecordInfractionTyped(5, "RAMMING NCPD", 2500);
                } else {
                    this.RecordInfractionTyped(4, "HIT & RUN", 1250);
                }
            } else {
                // World impact fallback (curbs/poles/barriers without GameObject destruction handler)
                if pSpeed < 6.0 || (nowSim - this.m_cdWorldImpact) < 2.2 {
                    return;
                }
                this.m_cdWorldImpact = nowSim;
                this.RecordInfractionTyped(3, "PROPERTY IMPACT", 750);
            }
        } else if req.kind == 3 {
            // VehicleBumpEvent
            if req.magnitude < 2.5 {
                return;
            }
            if !this.CheckAndMarkEntityDedupe(req.otherEntityId, nowSim, 1.5) {
                return;
            }
            if req.isPreventionTarget {
                this.RecordInfractionTyped(5, "RAMMING NCPD", 2500);
            } else {
                this.RecordInfractionTyped(4, "TRAFFIC COLLISION", 1250);
            }
        } else if req.kind == 6 {
            // Forwarded player VehicleObject.OnHit hard impact fallback
            if pSpeed < 5.0 || (nowSim - this.m_cdWorldImpact) < 2.0 {
                return;
            }
            this.m_cdWorldImpact = nowSim;
            this.RecordInfractionTyped(3, "COLLISION DAMAGE", 750);
        }
    }

    private final func OnCb2079PursuitVehicleEventRequest(req: ref<Cb2079PursuitVehicleEventRequest>) -> Void {
        if !IsDefined(req) || !this.IsPursuitActive() || !req.isPrevention {
            return;
        }
        let gi: GameInstance = this.GetGameInstance();
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(gi));
        if req.eventKind == 3 {
            // NCPD part detached
            if !this.CheckAndMarkEntityDedupe(req.entityId, nowSim, 1.5) {
                return;
            }
            this.RecordInfractionTyped(6, "NCPD VEHICLE DAMAGED", 1000);
        } else if req.eventKind == 1 || req.eventKind == 2 {
            // NCPD OnDeath / OnExplodeEvent
            if this.MarkDisabledUnitOnce(req.entityId) {
                this.m_unitsDisabled += 1;
                this.RecordInfractionTyped(7, "NCPD UNIT DISABLED", 10000);
            }
        }
    }

    public func QueueForwardPlayerImpact(veh: ref<VehicleObject>) -> Void {
        if !IsDefined(veh) || !this.IsPursuitActive() {
            return;
        }
        let req: ref<Cb2079PursuitDamageRequest> = new Cb2079PursuitDamageRequest();
        req.kind = 6;
        req.targetEntityId = veh.GetEntityID();
        req.worldPos = veh.GetWorldPosition();
        this.QueueRequest(req);
    }

    public func QueueForwardNcpdVehicleEvent(veh: ref<VehicleObject>, eventKind: Int32) -> Void {
        if !IsDefined(veh) || !veh.IsPrevention() {
            return;
        }
        let req: ref<Cb2079PursuitVehicleEventRequest> = new Cb2079PursuitVehicleEventRequest();
        req.eventKind = eventKind;
        req.vehicle = veh;
        req.entityId = veh.GetEntityID();
        req.isPrevention = true;
        this.QueueRequest(req);
    }

    // Dynamic Heat 2+ roadblock spawner + deterministic GITL test helpers
    public func TriggerWantedLevelForTest(heatLevel: Int32) -> Void {
        let gi: GameInstance = this.GetGameInstance();
        let prevSys: ref<PreventionSystem> = GameInstance.GetScriptableSystemsContainer(gi).Get(n"PreventionSystem") as PreventionSystem;
        if !IsDefined(prevSys) {
            return;
        }
        let clamped: Int32 = Clamp(heatLevel, 1, 5);
        let req: ref<SetWantedLevel> = new SetWantedLevel();
        req.m_wantedLevel = IntToEPreventionHeatStage(clamped);
        req.m_forcePlayerPositionAsLastCrimePoint = true;
        req.m_resetGreyStars = true;
        req.m_forceIgnoreSecurityAreas = true;
        prevSys.QueueRequest(req);
    }

    public func ClearWantedLevelForTest() -> Void {
        let gi: GameInstance = this.GetGameInstance();
        let prevSys: ref<PreventionSystem> = GameInstance.GetScriptableSystemsContainer(gi).Get(n"PreventionSystem") as PreventionSystem;
        if IsDefined(prevSys) {
            let offReq: ref<TogglePreventionSystem> = new TogglePreventionSystem();
            offReq.isActive = false;
            offReq.sourceName = n"Cb2079TestClear";
            prevSys.QueueRequest(offReq);
            let onReq: ref<TogglePreventionSystem> = new TogglePreventionSystem();
            onReq.isActive = true;
            onReq.sourceName = n"Cb2079TestClear";
            prevSys.QueueRequest(onReq);
        }
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(gi));
        this.m_testEvadeSuppressUntil = nowSim + 6.5;
        if this.IsPursuitActive() && !this.m_bustedLatched {
            this.CompleteEvadeTransition(gi, Edgerunners2079HudSystem.Get(gi));
        }
    }

    private func CompleteEvadeTransition(gi: GameInstance, hudSys: ref<Edgerunners2079HudSystem>) -> Void {
        this.m_state = Cb2079PursuitState.Escaped;
        this.m_summaryTimer = 5.5;
        this.PersistLifetimeCounters(true);
        let recSuffix: String = this.m_newRecordEarned ? " [NEW RECORD!]" : "";
        this.m_tickerText = "PURSUIT EVADED! BOUNTY $" + IntToString(this.m_bounty) + recSuffix;
        this.m_tickerTimer = 5.5;
        if IsDefined(hudSys) {
            hudSys.ShowBanner("PURSUIT EVADED - BOUNTY $" + IntToString(this.m_bounty) + recSuffix);
        }
    }

    // Dynamic Heat 2+ roadblock spawner + deterministic GITL test helpers
    // Uses proven zero-crash PreventionSpawnSystem.RequestChaseVehicle (works at Heat 2..5 without
    // hitting Patch 2.51 RequestRoadBlockadeSpawn's Heat 3+ preset requirement).
    public func SpawnRoadblockForTest(distMin: Float, distMax: Float) -> Uint32 {
        let gi: GameInstance = this.GetGameInstance();
        let prevSpawn: ref<PreventionSpawnSystem> = GameInstance.GetPreventionSpawnSystem(gi);
        if !IsDefined(prevSpawn) {
            return 0u;
        }
        let passengers: array<TweakDBID>;
        ArrayPush(passengers, t"Character.prevention_police_handgun_ma");
        let distRange: Vector2;
        distRange.X = MaxF(22.0, distMin);
        distRange.Y = MaxF(distRange.X + 20.0, distMax);
        let angleRange: Vector2;
        angleRange.X = 0.0;
        angleRange.Y = 180.0;
        let strat: ref<SearchFromAnywhereStrategyRequest> = SearchFromAnywhereStrategyRequest.Create(distRange, angleRange);
        let reqId: Uint32 = prevSpawn.RequestChaseVehicle(t"Vehicle.cb2079_ncpd_roadblock_spike", passengers, strat);
        if reqId != 0u {
            this.m_pendingRoadblockReqId = reqId;
            this.m_pendingRoadblockActive = true;
            this.m_pendingRoadblockIsTest = true;
            this.m_lastRoadblockSpawnTime = EngineTime.ToFloat(GameInstance.GetSimTime(gi));
        }
        return reqId;
    }

    private func TrySpawnDynamicRoadblock(gi: GameInstance, curHeat: Int32, speed: Float, isBlinking: Bool, nowSim: Float) -> Void {
        if curHeat < 2 || speed < 10.0 || isBlinking {
            return;
        }
        if this.m_pendingRoadblockActive || ArraySize(this.m_spikeStrips) >= 2 {
            return;
        }
        if (nowSim - this.m_lastRoadblockSpawnTime) < 35.0 {
            return;
        }
        let prevSpawn: ref<PreventionSpawnSystem> = GameInstance.GetPreventionSpawnSystem(gi);
        if !IsDefined(prevSpawn) {
            return;
        }
        let passengers: array<TweakDBID>;
        ArrayPush(passengers, t"Character.prevention_police_handgun_ma");
        let distRange: Vector2;
        distRange.X = 55.0;
        distRange.Y = 115.0;
        let angleRange: Vector2;
        angleRange.X = 0.0;
        angleRange.Y = 90.0;
        let strat: ref<SearchFromAnywhereStrategyRequest> = SearchFromAnywhereStrategyRequest.Create(distRange, angleRange);
        let reqId: Uint32 = prevSpawn.RequestChaseVehicle(t"Vehicle.cb2079_ncpd_roadblock_spike", passengers, strat);
        if reqId != 0u {
            this.m_pendingRoadblockReqId = reqId;
            this.m_pendingRoadblockActive = true;
            this.m_pendingRoadblockIsTest = false;
            this.m_lastRoadblockSpawnTime = nowSim;
        }
    }

    private func ProbeStripSideClearance(gi: GameInstance, cruiserPos: Vector4, cruiserFwd: Vector4, sideSign: Float, siblings: array<wref<WheeledObject>>, selfId: EntityID) -> Float {
        let score: Float = 0.0;
        let testCenter: Vector4;
        testCenter.X = cruiserPos.X + cruiserFwd.X * (sideSign * 4.65);
        testCenter.Y = cruiserPos.Y + cruiserFwd.Y * (sideSign * 4.65);
        testCenter.Z = cruiserPos.Z;
        testCenter.W = 1.0;

        // Strongly prefer the side pointing AWAY from sibling roadblock cruisers (into the open lane gap!)
        let i: Int32 = 0;
        while i < ArraySize(siblings) {
            let sib: ref<WheeledObject> = siblings[i];
            if IsDefined(sib) && sib.GetEntityID() != selfId {
                let d: Float = Vector4.Distance2D(testCenter, sib.GetWorldPosition());
                score += ClampF(d, 0.0, 20.0);
                if d < 4.5 {
                    score -= 25.0;
                }
            }
            i += 1;
        }

        // Tight ground & horizontal obstacle probe (+2.0m..-3.0m)
        let sqs: ref<SpatialQueriesSystem> = GameInstance.GetSpatialQueriesSystem(gi);
        if IsDefined(sqs) {
            let filter: QueryFilter;
            QueryFilter.AddGroup(filter, n"Static");
            QueryFilter.AddGroup(filter, n"Terrain");
            QueryFilter.AddGroup(filter, n"Collider");
            let top: Vector4 = testCenter;
            top.Z += 2.0;
            let bot: Vector4 = testCenter;
            bot.Z -= 3.0;
            let gTrace: TraceResult;
            if sqs.SyncRaycastByQueryFilter(top, bot, filter, gTrace, false, false) && TraceResult.IsValid(gTrace) {
                score += 6.0;
            }
            let hStart: Vector4 = cruiserPos;
            hStart.Z += 0.65;
            let hEnd: Vector4 = testCenter;
            hEnd.Z += 0.65;
            let hTrace: TraceResult;
            if sqs.SyncRaycastByQueryFilter(hStart, hEnd, filter, hTrace, false, false) && TraceResult.IsValid(hTrace) {
                score -= 12.0;
            }
        }
        return score;
    }

    private func ActivateSpikeStripVisuals(cruiser: ref<WheeledObject>, sideSign: Float) -> Void {
        if !IsDefined(cruiser) {
            return;
        }
        let useFront: Bool = sideSign >= 0.0;
        let compF: ref<IComponent> = cruiser.FindComponentByName(n"cb2079_spike_strip_f");
        let compB: ref<IComponent> = cruiser.FindComponentByName(n"cb2079_spike_strip_b");
        if IsDefined(compF) { compF.Toggle(useFront); }
        if IsDefined(compB) { compB.Toggle(!useFront); }

        let lightF: ref<gameLightComponent> = cruiser.FindComponentByName(n"cb2079_spike_light_f") as gameLightComponent;
        let lightB: ref<gameLightComponent> = cruiser.FindComponentByName(n"cb2079_spike_light_b") as gameLightComponent;
        if IsDefined(lightF) {
            lightF.Toggle(useFront);
            lightF.ToggleLight(useFront);
        }
        if IsDefined(lightB) {
            lightB.Toggle(!useFront);
            lightB.ToggleLight(!useFront);
        }

        cruiser.ToggleSiren(true);
        GameObjectEffectHelper.StartEffectEvent(cruiser, n"flare_light_maxtac_prevention_system", false);
    }

    private func GroundRoadblockPosTight(gi: GameInstance, pos: Vector4) -> Vector4 {
        let sqs: ref<SpatialQueriesSystem> = GameInstance.GetSpatialQueriesSystem(gi);
        if !IsDefined(sqs) {
            return pos;
        }
        let top: Vector4 = pos;
        top.Z += 2.0;
        let bot: Vector4 = pos;
        bot.Z -= 3.0;
        let filter: QueryFilter;
        QueryFilter.AddGroup(filter, n"Static");
        QueryFilter.AddGroup(filter, n"Terrain");
        QueryFilter.AddGroup(filter, n"Collider");
        let trace: TraceResult;
        if sqs.SyncRaycastByQueryFilter(top, bot, filter, trace, false, false) && TraceResult.IsValid(trace) {
            let outPos: Vector4;
            outPos.X = trace.position.X;
            outPos.Y = trace.position.Y;
            outPos.Z = trace.position.Z + 0.12;
            outPos.W = 1.0;
            return outPos;
        }
        return pos;
    }

    private final func OnCb2079RoadblockSpawnedRequest(req: ref<Cb2079RoadblockSpawnedRequest>) -> Void {
        let wasTestSpawn: Bool = this.m_pendingRoadblockIsTest;
        this.m_pendingRoadblockActive = false;
        this.m_pendingRoadblockIsTest = false;
        this.m_pendingRoadblockReqId = 0u;
        if !IsDefined(req) || !req.success {
            return;
        }
        let gi: GameInstance = this.GetGameInstance();
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(gi));
        let prevSpawn: ref<PreventionSpawnSystem> = GameInstance.GetPreventionSpawnSystem(gi);
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        let count: Int32 = ArraySize(req.vehicles);
        let i: Int32 = 0;
        let registeredAny: Bool = false;
        while i < count {
            let cruiser: ref<WheeledObject> = req.vehicles[i];
            if IsDefined(cruiser) && cruiser.IsAttached() && cruiser.GetRecordID() == t"Vehicle.cb2079_ncpd_roadblock_spike" {
                if IsDefined(prevSpawn) {
                    prevSpawn.InterruptAllActionAndCommands(cruiser);
                }
                // Park cruiser broadside across the road ahead of the player
                let cPos: Vector4 = cruiser.GetWorldPosition();
                let cFwd: Vector4 = cruiser.GetWorldForward();
                let placedBroadside: Bool = false;
                if IsDefined(player) {
                    let pVeh: ref<VehicleObject> = player.GetMountedVehicle();
                    let refPos: Vector4 = IsDefined(pVeh) ? pVeh.GetWorldPosition() : player.GetWorldPosition();
                    let refFwd: Vector4 = IsDefined(pVeh) ? pVeh.GetWorldForward() : player.GetWorldForward();
                    let fLen: Float = SqrtF(refFwd.X * refFwd.X + refFwd.Y * refFwd.Y);
                    let fx: Float = fLen > 0.001 ? (refFwd.X / fLen) : 0.0;
                    let fy: Float = fLen > 0.001 ? (refFwd.Y / fLen) : 1.0;
                    let rx: Float = fy;
                    let ry: Float = -fx;

                    // Test spawn places cruiser 16m directly ahead on right shoulder so +Y spike strip spans dead-center of player lane!
                    let aheadDist: Float = wasTestSpawn ? 16.0 : 38.0;
                    let blockPos: Vector4;
                    blockPos.X = refPos.X + fx * aheadDist + rx * 3.8;
                    blockPos.Y = refPos.Y + fy * aheadDist + ry * 3.8;
                    blockPos.Z = refPos.Z;
                    blockPos.W = 1.0;
                    blockPos = this.GroundRoadblockPosTight(gi, blockPos);

                    let broadsideYaw: Float = Rad2Deg(AtanF(-ry, -rx)) - 90.0;
                    let rot: EulerAngles;
                    rot.Yaw = broadsideYaw;
                    let tp: ref<TeleportationFacility> = GameInstance.GetTeleportationFacility(gi);
                    if IsDefined(tp) {
                        tp.Teleport(cruiser, blockPos, rot);
                    }
                    cPos = blockPos;
                    cFwd.X = -rx;
                    cFwd.Y = -ry;
                    cFwd.Z = 0.0;
                    cFwd.W = 0.0;
                    placedBroadside = true;
                }
                cruiser.TurnEngineOn(false);
                cruiser.ForceBrakesUntilStoppedOrFor(120.0);

                let cId: EntityID = cruiser.GetEntityID();
                let sideSign: Float = 1.0;
                if !placedBroadside {
                    let scorePos: Float = this.ProbeStripSideClearance(gi, cPos, cFwd, 1.0, req.vehicles, cId);
                    let scoreNeg: Float = this.ProbeStripSideClearance(gi, cPos, cFwd, -1.0, req.vehicles, cId);
                    sideSign = scorePos >= scoreNeg ? 1.0 : -1.0;
                }

                this.ActivateSpikeStripVisuals(cruiser, sideSign);

                let entry: ref<Cb2079SpikeStripEntry> = new Cb2079SpikeStripEntry();
                entry.cruiser = cruiser;
                entry.cruiserId = cId;
                entry.spawnPos = cPos;
                entry.spawnFwd = cFwd;
                entry.sideSign = sideSign;
                entry.stripCenterOffset = 4.65;
                entry.halfLength = 2.10;
                entry.halfWidth = 0.28;
                entry.poppedMask = 0;
                entry.lastPlayerSide = 0.0;
                entry.hasSideSample = false;
                entry.breached = false;
                entry.hitAnyTire = false;
                entry.deflectedByKnobbies = false;
                entry.autoKerenzikovTriggered = false;
                entry.createdSimTime = nowSim;
                ArrayPush(this.m_spikeStrips, entry);
                registeredAny = true;
            }
            i += 1;
        }
        if registeredAny {
            this.m_tickerText = "WARNING: NCPD ROADBLOCK & SPIKE STRIP AHEAD!";
            this.m_tickerTimer = 3.5;
        }
    }

    // Exact 2D swept segment vs OBB slab intersection (eliminates 50 m/s tunneling)
    private func SegmentIntersectsObb2D(
        p0x: Float, p0y: Float,
        p1x: Float, p1y: Float,
        cx: Float, cy: Float,
        ux: Float, uy: Float,
        vx: Float, vy: Float,
        halfU: Float, halfV: Float
    ) -> Bool {
        let d0x: Float = p0x - cx;
        let d0y: Float = p0y - cy;
        let d1x: Float = p1x - cx;
        let d1y: Float = p1y - cy;

        let u0: Float = d0x * ux + d0y * uy;
        let v0: Float = d0x * vx + d0y * vy;
        let u1: Float = d1x * ux + d1y * uy;
        let v1: Float = d1x * vx + d1y * vy;

        let tMin: Float = 0.0;
        let tMax: Float = 1.0;

        let du: Float = u1 - u0;
        if AbsF(du) < 0.00001 {
            if u0 < -halfU || u0 > halfU {
                return false;
            }
        } else {
            let invDu: Float = 1.0 / du;
            let tu1: Float = (-halfU - u0) * invDu;
            let tu2: Float = (halfU - u0) * invDu;
            if tu1 > tu2 {
                let tmpU: Float = tu1;
                tu1 = tu2;
                tu2 = tmpU;
            }
            tMin = MaxF(tMin, tu1);
            tMax = MinF(tMax, tu2);
            if tMin > tMax {
                return false;
            }
        }

        let dv: Float = v1 - v0;
        if AbsF(dv) < 0.00001 {
            if v0 < -halfV || v0 > halfV {
                return false;
            }
        } else {
            let invDv: Float = 1.0 / dv;
            let tv1: Float = (-halfV - v0) * invDv;
            let tv2: Float = (halfV - v0) * invDv;
            if tv1 > tv2 {
                let tmpV: Float = tv1;
                tv1 = tv2;
                tv2 = tmpV;
            }
            tMin = MaxF(tMin, tv1);
            tMax = MinF(tMax, tv2);
            if tMin > tMax {
                return false;
            }
        }
        return tMax >= tMin && tMax >= 0.0 && tMin <= 1.0;
    }

    private func ApplyBlowoutYawImpulse(veh: ref<VehicleObject>, tireIdx: Int32) -> Void {
        let right: Vector4 = veh.GetWorldRight();
        let side: Float = (tireIdx == 0 || tireIdx == 2) ? -1.0 : 1.0;
        let mass: Float = ClampF(veh.GetTotalMass(), 800.0, 2400.0);
        let dv: Float = 1.15;
        let imp: Vector4;
        imp.X = right.X * side * dv * mass;
        imp.Y = right.Y * side * dv * mass;
        imp.Z = 0.0;
        imp.W = 0.0;

        let evt: ref<PhysicalImpulseEvent> = new PhysicalImpulseEvent();
        evt.radius = 1.2;
        let pos: Vector4 = veh.GetWorldPosition();
        evt.worldPosition.X = pos.X;
        evt.worldPosition.Y = pos.Y;
        evt.worldPosition.Z = pos.Z + 0.25;
        evt.worldImpulse = Vector4.Vector4To3(imp);
        veh.QueueEvent(evt);
    }

    private func StepSpikeStrips(gi: GameInstance, veh: ref<VehicleObject>, playerPos: Vector4) -> Void {
        let count: Int32 = ArraySize(this.m_spikeStrips);
        if count == 0 {
            this.m_hasPrevWheels = false;
            return;
        }

        // Compute current 4 world wheel positions (0=FL, 1=FR, 2=BL, 3=BR)
        let curW0: Vector4;
        let curW1: Vector4;
        let curW2: Vector4;
        let curW3: Vector4;
        let hasVeh: Bool = IsDefined(veh) && veh.IsAttached();
        if hasVeh {
            let vPos: Vector4 = veh.GetWorldPosition();
            let vFwd: Vector4 = veh.GetWorldForward();
            let vRight: Vector4 = veh.GetWorldRight();
            let wbHalf: Float = 1.38;
            let trkHalf: Float = 0.86;
            curW0.X = vPos.X + vFwd.X * wbHalf - vRight.X * trkHalf;
            curW0.Y = vPos.Y + vFwd.Y * wbHalf - vRight.Y * trkHalf;
            curW0.Z = vPos.Z;
            curW1.X = vPos.X + vFwd.X * wbHalf + vRight.X * trkHalf;
            curW1.Y = vPos.Y + vFwd.Y * wbHalf + vRight.Y * trkHalf;
            curW1.Z = vPos.Z;
            curW2.X = vPos.X - vFwd.X * wbHalf - vRight.X * trkHalf;
            curW2.Y = vPos.Y - vFwd.Y * wbHalf - vRight.Y * trkHalf;
            curW2.Z = vPos.Z;
            curW3.X = vPos.X - vFwd.X * wbHalf + vRight.X * trkHalf;
            curW3.Y = vPos.Y - vFwd.Y * wbHalf + vRight.Y * trkHalf;
            curW3.Z = vPos.Z;
            if !this.m_hasPrevWheels || this.m_prevWheelVehId != veh.GetEntityID() || Vector4.Distance2D(this.m_prevWheel0, curW0) > 8.0 {
                this.m_prevWheel0 = curW0;
                this.m_prevWheel1 = curW1;
                this.m_prevWheel2 = curW2;
                this.m_prevWheel3 = curW3;
                this.m_prevWheelVehId = veh.GetEntityID();
                this.m_hasPrevWheels = true;
            }
        } else {
            this.m_hasPrevWheels = false;
        }

        let frontSpikeProof: Bool = hasVeh && this.IsVehicleAxleSpikeProof(gi, veh, false);
        let rearSpikeProof: Bool = hasVeh && this.IsVehicleAxleSpikeProof(gi, veh, true);
        let wheeled: ref<WheeledObject> = hasVeh ? (veh as WheeledObject) : null;

        let idx: Int32 = count - 1;
        while idx >= 0 {
            let e: ref<Cb2079SpikeStripEntry> = this.m_spikeStrips[idx];
            let cruiser: ref<WheeledObject> = e.cruiser;
            let prune: Bool = !IsDefined(cruiser) || !cruiser.IsAttached() || cruiser.IsDestroyed();
            if !prune {
                let cPos: Vector4 = cruiser.GetWorldPosition();
                let stripAge: Float = EngineTime.ToFloat(GameInstance.GetSimTime(gi)) - e.createdSimTime;
                if (stripAge > 1.0 && Vector4.Distance2D(cPos, e.spawnPos) > 8.0) || Vector4.Distance2D(cPos, playerPos) > 400.0 {
                    prune = true;
                } else if hasVeh {
                    let cFwd: Vector4 = cruiser.GetWorldForward();
                    let cRight: Vector4 = cruiser.GetWorldRight();
                    let uLen: Float = SqrtF(cFwd.X * cFwd.X + cFwd.Y * cFwd.Y);
                    let ux: Float = uLen > 0.001 ? (cFwd.X / uLen) : 0.0;
                    let uy: Float = uLen > 0.001 ? (cFwd.Y / uLen) : 1.0;
                    let vx: Float = uy;
                    let vy: Float = -ux;

                    let cx: Float = cPos.X + ux * (e.sideSign * e.stripCenterOffset);
                    let cy: Float = cPos.Y + uy * (e.sideSign * e.stripCenterOffset);

                    // Spike-strip auto-Kerenzikov reflex (<= 10m to closest point Q on strip segment, heading or velocity Dot2D >= 0.65, speed >= 6 m/s, cyberware-gated)
                    if !e.autoKerenzikovTriggered && !e.hitAnyTire && !e.breached && veh.IsPlayerDriver() && !veh.IsInAir() && !veh.IsFlippedOver() && AbsF(playerPos.Z - cPos.Z) <= 2.8 {
                        let vVelNow: Vector4 = veh.GetLinearVelocity();
                        let spd2D: Float = Vector4.Length2D(vVelNow);
                        if spd2D >= 6.0 {
                            let vPosNow: Vector4 = veh.GetWorldPosition();
                            let vFwdNow: Vector4 = veh.GetWorldForward();
                            let vfLen: Float = SqrtF(vFwdNow.X * vFwdNow.X + vFwdNow.Y * vFwdNow.Y);
                            let vfx: Float = vfLen > 0.001 ? (vFwdNow.X / vfLen) : 0.0;
                            let vfy: Float = vfLen > 0.001 ? (vFwdNow.Y / vfLen) : 1.0;

                            let dxC: Float = vPosNow.X - cx;
                            let dyC: Float = vPosNow.Y - cy;
                            let projU: Float = ClampF(dxC * ux + dyC * uy, -e.halfLength, e.halfLength);
                            let qx: Float = cx + ux * projU;
                            let qy: Float = cy + uy * projU;
                            let toQx: Float = qx - vPosNow.X;
                            let toQy: Float = qy - vPosNow.Y;
                            let distQ: Float = SqrtF(toQx * toQx + toQy * toQy);
                            if distQ <= 10.0 && distQ > 0.1 {
                                let fwdDot: Float = (vfx * toQx + vfy * toQy) / distQ;
                                let velDot: Float = (vVelNow.X * toQx + vVelNow.Y * toQy) / (spd2D * distQ);
                                let bestDot: Float = MaxF(fwdDot, velDot);
                                let driftSys: ref<Edgerunners2079DriftPhysicsSystem> = Edgerunners2079DriftPhysicsSystem.Get(gi);
                                let pl: ref<PlayerPuppet> = GetPlayer(gi);
                                let hasCw: Bool = IsDefined(driftSys) && IsDefined(pl) && driftSys.HasReflexCyberware(pl);
                                this.m_lastSpikeReflexDebug = "d=" + FloatToStringPrec(distQ, 1)
                                    + " dot=" + FloatToStringPrec(bestDot, 2)
                                    + " spd=" + FloatToStringPrec(spd2D, 1)
                                    + " cw=" + BoolToString(hasCw);
                                if bestDot >= 0.65 && hasCw {
                                    e.autoKerenzikovTriggered = true;
                                    this.m_spikeAutoKerenzikovCount += 1;
                                    driftSys.TriggerSpikeReflexSlowMo(gi, pl);
                                }
                            }
                        }
                    }

                    // Swept per-wheel 2D OBB test
                    if AbsF(playerPos.Z - cPos.Z) <= 2.8 && e.poppedMask != 15 {
                        let wIdx: Int32 = 0;
                        while wIdx < 4 {
                            let bit: Int32 = 1;
                            if wIdx == 1 { bit = 2; }
                            else if wIdx == 2 { bit = 4; }
                            else if wIdx == 3 { bit = 8; }
                            if ((e.poppedMask / bit) % 2) == 0 {
                                let p0: Vector4 = this.m_prevWheel0;
                                let p1: Vector4 = curW0;
                                if wIdx == 1 { p0 = this.m_prevWheel1; p1 = curW1; }
                                else if wIdx == 2 { p0 = this.m_prevWheel2; p1 = curW2; }
                                else if wIdx == 3 { p0 = this.m_prevWheel3; p1 = curW3; }

                                if this.SegmentIntersectsObb2D(p0.X, p0.Y, p1.X, p1.Y, cx, cy, ux, uy, vx, vy, e.halfLength, e.halfWidth) {
                                    let wheelSpikeProof: Bool = wIdx >= 2 ? rearSpikeProof : frontSpikeProof;
                                    if wheelSpikeProof {
                                        // Per-axle Off-Road Knobbies (tireSidewall == 3) deflect spikes ONLY for that axle's wheels!
                                        e.poppedMask += bit;
                                        if !e.deflectedByKnobbies {
                                            e.deflectedByKnobbies = true;
                                            this.m_spikeStripsDeflected += 1;
                                            GameObjectEffectHelper.StartEffectEvent(veh, n"cooler_destro_fx", false);
                                            if this.IsPursuitActive() {
                                                this.RecordInfractionTyped(9, "KNOBBIES DEFLECTED SPIKES!", 2000);
                                            } else {
                                                this.m_tickerText = "KNOBBIES DEFLECTED SPIKES!";
                                                this.m_tickerTimer = 3.2;
                                            }
                                        }
                                    } else {
                                        e.poppedMask += bit;
                                        if IsDefined(wheeled) {
                                            // Temporarily lift cb2079_hp_clamp Immortal godmode for this 1-line call so C++ allows tire puncture
                                            let gms: ref<GodModeSystem> = GameInstance.GetGodModeSystem(gi);
                                            let wVehId: EntityID = wheeled.GetEntityID();
                                            let hadImm: Bool = IsDefined(gms) && gms.HasGodMode(wVehId, gameGodModeType.Immortal);
                                            if hadImm {
                                                gms.RemoveGodMode(wVehId, gameGodModeType.Immortal, n"cb2079_hp_clamp");
                                            }
                                            let tRet: Bool = wheeled.ToggleBrokenTire(Cast<Uint32>(wIdx), true);
                                            if hadImm {
                                                gms.AddGodMode(wVehId, gameGodModeType.Immortal, n"cb2079_hp_clamp");
                                            }
                                            if tRet {
                                                this.m_brokenTiresPopped += 1;
                                            }
                                            this.m_lastTireToggleDebug = "wIdx=" + IntToString(wIdx)
                                                + " tRet=" + BoolToString(tRet)
                                                + " popped=" + IntToString(this.m_brokenTiresPopped)
                                                + " flatIdx=" + IntToString(wheeled.GetFlatTireIndex());
                                        }
                                        GameObjectEffectHelper.StartEffectEvent(veh, n"cooler_destro_fx", false);
                                        GameObjectEffectHelper.StartEffectEvent(veh, n"fx_damage_medium", false);
                                        this.ApplyBlowoutYawImpulse(veh, wIdx);
                                        if !e.hitAnyTire {
                                            e.hitAnyTire = true;
                                            this.m_spikeStripsHit += 1;
                                            this.m_tickerText = "! SPIKE STRIP HIT - TIRE BLOWN !";
                                            this.m_tickerTimer = 3.5;
                                        }
                                    }
                                }
                            }
                            wIdx += 1;
                        }
                    }

                    // Roadblock breach & spike-strip dodge detection (crossing plane along cruiser forward)
                    if !e.breached {
                        let relX: Float = playerPos.X - cPos.X;
                        let relY: Float = playerPos.Y - cPos.Y;
                        let uProj: Float = relX * ux + relY * uy;
                        let vProj: Float = relX * vx + relY * vy;
                        if !e.hasSideSample {
                            if AbsF(vProj) > 1.5 {
                                e.lastPlayerSide = vProj;
                                e.hasSideSample = true;
                            }
                        } else if AbsF(uProj) <= 18.0 && ((e.lastPlayerSide > 0.0 && vProj < -1.0) || (e.lastPlayerSide < 0.0 && vProj > 1.0)) {
                            e.breached = true;
                            this.m_roadblocksBreached += 1;
                            if this.IsPursuitActive() {
                                this.RecordInfractionTyped(8, "ROADBLOCK BREACHED", 3000);
                                if !e.hitAnyTire && !e.deflectedByKnobbies {
                                    this.m_spikeStripsDodged += 1;
                                    this.RecordInfractionTyped(9, "SPIKE STRIP DODGED!", 2000);
                                }
                            }
                        }
                    }
                }
            }
            if prune {
                ArrayErase(this.m_spikeStrips, idx);
            }
            idx -= 1;
        }

        if hasVeh {
            this.m_prevWheel0 = curW0;
            this.m_prevWheel1 = curW1;
            this.m_prevWheel2 = curW2;
            this.m_prevWheel3 = curW3;
        }
    }

    private func IsPursuitSuppressedScene(gi: GameInstance, player: ref<PlayerPuppet>) -> Bool {
        if !IsDefined(player) {
            return true;
        }
        if Cb2079QuestExemptions.GetSceneTier(player) >= 3 {
            return true;
        }
        let bdSys: ref<BraindanceSystem> = GameInstance.GetScriptableSystemsContainer(gi).Get(n"BraindanceSystem") as BraindanceSystem;
        if IsDefined(bdSys) && bdSys.GetIsInBraindance() {
            return true;
        }
        return false;
    }

    // Unified 0.04s tick driven from Edgerunners2079DriftPhysicsSystem.OnUnifiedTick
    public func OnPursuitTick(player: ref<PlayerPuppet>, veh: ref<VehicleObject>, driftSlipDeg: Float, dt: Float) -> Void {
        let gi: GameInstance = this.GetGameInstance();
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        let prevSys: ref<PreventionSystem> = GameInstance.GetScriptableSystemsContainer(gi).Get(n"PreventionSystem") as PreventionSystem;
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(gi));

        if this.m_tickerTimer > 0.0 {
            this.m_tickerTimer = MaxF(0.0, this.m_tickerTimer - dt);
            if this.m_tickerTimer <= 0.0 {
                this.m_tickerText = "";
            }
        }

        // Always tick active spike strips while driving (even during GITL roadblock tests!)
        if IsDefined(player) {
            this.StepSpikeStrips(gi, veh, player.GetWorldPosition());
        }

        let curHeat: Int32 = IsDefined(prevSys) ? Cast<Int32>(prevSys.GetHeatStageAsInt()) : 0;
        let isChasing: Bool = IsDefined(prevSys) && (prevSys.IsChasingPlayer() || curHeat > 0);
        let isBlinking: Bool = IsDefined(prevSys) && (Equals(prevSys.GetStarState(), EStarState.Blinking) || !prevSys.Cb2079HasActiveViewers());

        // State transitions
        let suppressForTest: Bool = nowSim < this.m_testEvadeSuppressUntil;
        if isChasing && curHeat > 0 && !suppressForTest {
            if !this.IsPursuitActive() {
                this.BeginNewPursuit(nowSim, curHeat);
            }
            if curHeat > this.m_peakHeat {
                this.m_peakHeat = curHeat;
                this.RecomputeBounty();
            }
            this.m_chaseElapsed = MaxF(0.0, nowSim - this.m_chaseStartSimTime);
            if isBlinking {
                if !Equals(this.m_state, Cb2079PursuitState.Evading) {
                    this.m_state = Cb2079PursuitState.Evading;
                    this.m_evadeStartSimTime = nowSim;
                }
            } else {
                this.m_state = Cb2079PursuitState.Active;
                this.m_evadeStartSimTime = 0.0;
            }
        } else {
            if this.IsPursuitActive() {
                if !this.m_bustedLatched {
                    this.CompleteEvadeTransition(gi, hudSys);
                }
            } else if this.m_summaryTimer > 0.0 {
                this.m_summaryTimer = MaxF(0.0, this.m_summaryTimer - dt);
                if this.m_summaryTimer <= 0.0 {
                    this.m_state = Cb2079PursuitState.Idle;
                    this.m_bustedLatched = false;
                }
            }
        }

        // Continuous driving infractions + dynamic Heat 2+ roadblock dispatch
        if this.IsPursuitActive() && IsDefined(player) && IsDefined(veh) && veh.IsPlayerDriver() && !this.IsPursuitSuppressedScene(gi, player) {
            let speed: Float = Vector4.Length2D(veh.GetLinearVelocity());
            let speedMph: Int32 = Cast<Int32>(speed * 2.236936);
            if speedMph > this.m_chaseTopSpeedMph {
                this.m_chaseTopSpeedMph = speedMph;
            }
            let stSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
            if IsDefined(stSys) {
                let vSlot: Int32 = stSys.GetSlotForRecord(veh.GetRecordID());
                this.m_chaseVehSlot = (vSlot >= 0 && vSlot <= 16) ? vSlot : 17;
            }
            if speed > 44.70 && (nowSim - this.m_cdExcessiveSpeed) >= 7.5 {
                this.m_cdExcessiveSpeed = nowSim;
                this.m_cdSpeeding = nowSim;
                this.RecordInfractionTyped(1, "EXCESSIVE SPEEDING", 1500);
            } else if speed > 26.82 && (nowSim - this.m_cdSpeeding) >= 6.5 {
                this.m_cdSpeeding = nowSim;
                this.RecordInfractionTyped(0, "SPEEDING", 500);
            }
            if ((speed > 12.0 && (veh.IsOnPavement() || !veh.IsInTrafficLane())) || (speed > 12.0 && driftSlipDeg >= 22.0)) && (nowSim - this.m_cdReckless) >= 7.0 {
                this.m_cdReckless = nowSim;
                this.RecordInfractionTyped(2, "RECKLESS DRIVING", 1000);
            }
            this.TrySpawnDynamicRoadblock(gi, curHeat, speed, isBlinking, nowSim);
        }

        // HUD visibility gating (hide during ECU/Browser modals, menus, or exempt scenes)
        if !IsDefined(hudSys) {
            return;
        }
        let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(gi);
        let uiBusy: Bool = IsDefined(uiSys) && (uiSys.IsEcuLaptopOpen() || uiSys.IsHubOpen());
        let exempt: Bool = this.IsPursuitSuppressedScene(gi, player);
        let inMenu: Bool = false;
        let uiBb: ref<IBlackboard> = GameInstance.GetBlackboardSystem(gi).Get(GetAllBlackboardDefs().UI_System);
        if IsDefined(uiBb) {
            inMenu = uiBb.GetBool(GetAllBlackboardDefs().UI_System.IsInMenu);
        }

        if uiBusy || exempt || inMenu || Equals(this.m_state, Cb2079PursuitState.Idle) {
            this.m_lastHudGateDebug = "BLOCKED uiBusy=" + BoolToString(uiBusy)
                + " exempt=" + BoolToString(exempt)
                + " inMenu=" + BoolToString(inMenu)
                + " state=" + IntToString(EnumInt(this.m_state))
                + " pRoot=" + BoolToString(hudSys.IsPursuitRootDefined());
            hudSys.HidePursuitHud();
            return;
        }

        if Equals(this.m_state, Cb2079PursuitState.Escaped) || Equals(this.m_state, Cb2079PursuitState.Busted) {
            let title: String = Equals(this.m_state, Cb2079PursuitState.Escaped) ? "PURSUIT EVADED" : "BUSTED BY NCPD";
            if Equals(this.m_state, Cb2079PursuitState.Escaped) && this.m_newRecordEarned {
                title = title + "  [NEW RECORD]";
            }
            let sumHeader: String = title + "  |  TIME " + this.FormatClockMMSS(this.m_chaseElapsed);
            let sumStats: String = "BOUNTY $" + IntToString(this.m_bounty)
                + "  |  COST $" + IntToString(this.m_costToState)
                + "  |  INFR: " + IntToString(this.m_infractionsCount)
                + "  |  DIS: " + IntToString(this.m_unitsDisabled)
                + "  |  RB: " + IntToString(this.m_roadblocksBreached);
            let sumMode: Int32 = Equals(this.m_state, Cb2079PursuitState.Escaped) ? 3 : 2;
            hudSys.UpdatePursuitHud(true, true, sumHeader, sumStats, title, 1.0, sumMode, this.m_tickerText);
            return;
        }

        // Active / Evading live NFS MW Pursuit HUD
        let activeVehs: Int32 = 0;
        let supportVehs: Int32 = 0;
        let rbVehs: Int32 = 0;
        if IsDefined(prevSys) {
            prevSys.Cb2079GetPursuitUnitCounts(activeVehs, supportVehs, rbVehs);
        }
        let totalRb: Int32 = Max(rbVehs, ArraySize(this.m_spikeStrips));

        let headerLine: String = "HEAT x" + IntToString(Max(1, curHeat))
            + "  |  " + this.FormatClockMMSS(this.m_chaseElapsed)
            + "  |  COST $" + IntToString(this.m_costToState)
            + "  |  BOUNTY $" + IntToString(this.m_bounty);
        let statsLine: String = "INFRACTIONS (" + IntToString(this.m_infractionsCount) + ")"
            + "  |  NCPD: " + IntToString(activeVehs) + " ACT  |  "
            + IntToString(this.m_unitsDisabled) + " DIS  |  RB: " + IntToString(totalRb);

        let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(gi);
        let bustedProg: Float = IsDefined(lossSys) ? lossSys.GetBustedProgress() : 0.0;
        let barLabel: String = "PURSUIT ACTIVE";
        let barFrac: Float = 1.0;
        let barMode: Int32 = 0;
        if bustedProg > 0.01 {
            barLabel = "BUSTED WARNING " + IntToString(Cast<Int32>(bustedProg * 100.0)) + "%";
            barFrac = bustedProg;
            barMode = 2;
        } else if Equals(this.m_state, Cb2079PursuitState.Evading) {
            let evadeFrac: Float = ClampF((nowSim - this.m_evadeStartSimTime) / 22.0, 0.05, 1.0);
            barLabel = "EVADING NCPD " + IntToString(Cast<Int32>(evadeFrac * 100.0)) + "%";
            barFrac = evadeFrac;
            barMode = 1;
        }
        this.m_lastHudGateDebug = "UPDATED pRoot=" + BoolToString(hudSys.IsPursuitRootDefined())
            + " vis=" + BoolToString(hudSys.IsPursuitHudVisible())
            + " state=" + IntToString(EnumInt(this.m_state));
        hudSys.UpdatePursuitHud(true, false, headerLine, statsLine, barLabel, barFrac, barMode, this.m_tickerText);
    }
}

// ===========================================================================
// Ultra-Thin Worker-Thread-Safe Event Hooks (Marshal via Global Requests)
// ===========================================================================

@wrapMethod(VehicleComponent)
protected cb func OnGridDestruction(evt: ref<VehicleGridDestructionEvent>) -> Bool {
    let veh: ref<VehicleObject> = this.GetVehicle();
    // Snapshot original max collision delta BEFORE directional armor filters evt,
    // preserving outgoing NCPD/traffic ramming detection even when V's front/rear armor absorbs self-damage.
    let origMaxDelta: Float = 0.0;
    if IsDefined(veh) && IsDefined(evt) {
        let k: Int32 = 0;
        while k < 16 {
            let d0: Float = AbsF(evt.desiredChange[k]);
            if d0 > origMaxDelta {
                origMaxDelta = d0;
            }
            k += 1;
        }
        let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(veh.GetGame());
        if IsDefined(lossSys) {
            lossSys.ApplyDirectionalArmorToGridDestruction(veh, this, evt);
        }
    }
    let ret: Bool = wrappedMethod(evt);
    if IsDefined(veh) && IsDefined(evt) {
        let other: ref<VehicleObject> = evt.otherVehicle as VehicleObject;
        let isPlayerSrc: Bool = veh.IsPlayerDriver();
        let isPlayerOther: Bool = IsDefined(other) && other.IsPlayerDriver();
        if (isPlayerSrc || isPlayerOther) && origMaxDelta >= 0.08 {
            let pSys: ref<Edgerunners2079PursuitSystem> = Edgerunners2079PursuitSystem.Get(veh.GetGame());
            if IsDefined(pSys) && pSys.IsPursuitActive() {
                let req: ref<Cb2079PursuitDamageRequest> = new Cb2079PursuitDamageRequest();
                req.kind = 2;
                req.magnitude = origMaxDelta;
                if isPlayerSrc {
                    req.targetEntityId = veh.GetEntityID();
                    req.hasOtherVehicle = IsDefined(other);
                    if IsDefined(other) {
                        req.otherEntityId = other.GetEntityID();
                        req.isPreventionTarget = other.IsPrevention();
                    }
                } else {
                    req.targetEntityId = other.GetEntityID();
                    req.hasOtherVehicle = true;
                    req.otherEntityId = veh.GetEntityID();
                    req.isPreventionTarget = veh.IsPrevention();
                }
                pSys.QueueRequest(req);
            }
        }
    }
    return ret;
}

@wrapMethod(VehicleObject)
protected cb func OnVehicleBumpEvent(evt: ref<VehicleBumpEvent>) -> Bool {
    let ret: Bool = wrappedMethod(evt);
    if IsDefined(evt) && this.IsPlayerDriver() && AbsF(evt.impactVelocityChange) >= 2.5 {
        let pSys: ref<Edgerunners2079PursuitSystem> = Edgerunners2079PursuitSystem.Get(this.GetGame());
        if IsDefined(pSys) && pSys.IsPursuitActive() {
            let req: ref<Cb2079PursuitDamageRequest> = new Cb2079PursuitDamageRequest();
            req.kind = 3;
            req.targetEntityId = this.GetEntityID();
            req.magnitude = AbsF(evt.impactVelocityChange);
            if IsDefined(evt.hitVehicle) {
                req.hasOtherVehicle = true;
                req.otherEntityId = evt.hitVehicle.GetEntityID();
                req.isPreventionTarget = evt.hitVehicle.IsPrevention();
            }
            pSys.QueueRequest(req);
        }
    }
    return ret;
}

@wrapMethod(VehicleComponent)
protected cb func OnVehicleOnPartDetached(evt: ref<VehicleOnPartDetachedEvent>) -> Bool {
    let ret: Bool = wrappedMethod(evt);
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) && veh.IsPrevention() {
        let pSys: ref<Edgerunners2079PursuitSystem> = Edgerunners2079PursuitSystem.Get(veh.GetGame());
        if IsDefined(pSys) && pSys.IsPursuitActive() {
            pSys.QueueForwardNcpdVehicleEvent(veh, 3);
        }
    }
    return ret;
}

@wrapMethod(GameObject)
protected cb func OnPhysicalDestructionEvent(evt: ref<PhysicalDestructionEvent>) -> Bool {
    let ret: Bool = wrappedMethod(evt);
    let pSys: ref<Edgerunners2079PursuitSystem> = Edgerunners2079PursuitSystem.Get(this.GetGame());
    if IsDefined(pSys) && pSys.IsPursuitActive() {
        let req: ref<Cb2079PursuitDamageRequest> = new Cb2079PursuitDamageRequest();
        req.kind = 1;
        req.targetEntityId = this.GetEntityID();
        req.worldPos = this.GetWorldPosition();
        pSys.QueueRequest(req);
    }
    return ret;
}

@wrapMethod(BaseDestructibleDevice)
protected cb func OnPhysicalDestructionEvent(evt: ref<PhysicalDestructionEvent>) -> Bool {
    let ret: Bool = wrappedMethod(evt);
    let pSys: ref<Edgerunners2079PursuitSystem> = Edgerunners2079PursuitSystem.Get(this.GetGame());
    if IsDefined(pSys) && pSys.IsPursuitActive() {
        let req: ref<Cb2079PursuitDamageRequest> = new Cb2079PursuitDamageRequest();
        req.kind = 1;
        req.targetEntityId = this.GetEntityID();
        req.worldPos = this.GetWorldPosition();
        pSys.QueueRequest(req);
    }
    return ret;
}
