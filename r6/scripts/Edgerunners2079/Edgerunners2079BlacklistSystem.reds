module Edgerunners2079

public enum Cb2079RaceDiscipline {
    GripRun = 0,
    TougeDrift = 1,
    DualStage = 2
}

public class Cb2079BlacklistBoss {
    public let rank: Int32;
    public let name: String;
    public let discipline: Cb2079RaceDiscipline;
    public let trophySlot: Int32;
    public let wagerEddies: Int32;
    public let rewardEddies: Int32;
    public let targetTimeSec: Float;
    public let targetDriftScore: Int32;
    public let triggersHeatSpike: Bool;
    public let checkpoints: array<Vector4>;
}

public class Edgerunners2079BlacklistSystem extends ScriptableSystem {
    private let m_roster: array<ref<Cb2079BlacklistBoss>>;
    private let m_activeBoss: ref<Cb2079BlacklistBoss>;
    private let m_raceActive: Bool;
    private let m_awaitingStartGate: Bool;
    private let m_activeBossRank: Int32;
    private let m_activeSlot: Int32;
    private let m_checkpointIdx: Int32;
    private let m_elapsedSec: Float;
    private let m_heatSpikeFired: Bool;
    private let m_mappinId: NewMappinID;
    private let m_hasMappin: Bool;
    private let m_cachedHudStatus: String;
    private let m_lastHudGate: Bool;
    private let m_lastHudCp: Int32;
    private let m_lastHudRem: Int32;
    private let m_lastHudDrift: Int32;
    private let m_lastHudDist: Int32;

    public static func Get(gi: GameInstance) -> ref<Edgerunners2079BlacklistSystem> {
        return GameInstance.GetScriptableSystemsContainer(gi).Get(n"Edgerunners2079.Edgerunners2079BlacklistSystem") as Edgerunners2079BlacklistSystem;
    }

    public func OnAttach() -> Void {
        this.BuildRoster();
    }

    public func OnRestored(saveVersion: Int32, gameVersion: Int32) -> Void {
        this.BuildRoster();
        this.ClearRaceState();
    }

    public func OnDetach() -> Void {
        this.ClearMappin();
        this.m_raceActive = false;
    }

    public func IsRaceActive() -> Bool {
        return this.m_raceActive;
    }

    public func IsAwaitingStartGate() -> Bool {
        return this.m_raceActive && this.m_awaitingStartGate;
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

    private func ClearRaceState() -> Void {
        this.ClearMappin();
        this.m_activeBoss = null;
        this.m_raceActive = false;
        this.m_awaitingStartGate = false;
        this.m_activeBossRank = 0;
        this.m_activeSlot = -1;
        this.m_checkpointIdx = 0;
        this.m_elapsedSec = 0.0;
        this.m_heatSpikeFired = false;
        this.m_cachedHudStatus = "";
        this.m_lastHudCp = -1;
        this.m_lastHudRem = -1;
        this.m_lastHudDrift = -1;
        this.m_lastHudDist = -1;
    }

    private func MakePt(x: Float, y: Float, z: Float) -> Vector4 {
        let v: Vector4;
        v.X = x; v.Y = y; v.Z = z; v.W = 1.0;
        return v;
    }

    private func BuildRoster() -> Void {
        ArrayClear(this.m_roster);

        // #10 Rozar — Watson wat_nid -> wat_lch -> wat_kab coastal/industrial loop (~2.1 km, ~24 m/s pace)
        let b10: ref<Cb2079BlacklistBoss> = new Cb2079BlacklistBoss();
        b10.rank = 10; b10.name = "Rozar"; b10.discipline = Cb2079RaceDiscipline.GripRun;
        b10.trophySlot = 5; b10.wagerEddies = 1500; b10.rewardEddies = 6000;
        b10.targetTimeSec = 88.0; b10.targetDriftScore = 0; b10.triggersHeatSpike = false;
        ArrayPush(b10.checkpoints, this.MakePt(-1620.0, 2150.0, 18.0));
        ArrayPush(b10.checkpoints, this.MakePt(-1480.0, 1860.0, 19.0));
        ArrayPush(b10.checkpoints, this.MakePt(-1320.0, 1580.0, 22.0));
        ArrayPush(b10.checkpoints, this.MakePt(-1150.0, 1310.0, 24.0));
        ArrayPush(b10.checkpoints, this.MakePt(-1010.0, 1020.0, 20.0));
        ArrayPush(b10.checkpoints, this.MakePt(-1190.0, 820.0, 19.0));
        ArrayPush(this.m_roster, b10);

        // #9 David Martinez — North Oak wbr_nok upper switchbacks downhill (~2.3 km, 227m -> 110m)
        let b9: ref<Cb2079BlacklistBoss> = new Cb2079BlacklistBoss();
        b9.rank = 9; b9.name = "David Martinez"; b9.discipline = Cb2079RaceDiscipline.TougeDrift;
        b9.trophySlot = 6; b9.wagerEddies = 2500; b9.rewardEddies = 9000;
        b9.targetTimeSec = 92.0; b9.targetDriftScore = 4500; b9.triggersHeatSpike = false;
        ArrayPush(b9.checkpoints, this.MakePt(210.0, 1460.0, 227.0));
        ArrayPush(b9.checkpoints, this.MakePt(120.0, 1280.0, 198.0));
        ArrayPush(b9.checkpoints, this.MakePt(260.0, 1110.0, 172.0));
        ArrayPush(b9.checkpoints, this.MakePt(410.0, 940.0, 148.0));
        ArrayPush(b9.checkpoints, this.MakePt(530.0, 770.0, 128.0));
        ArrayPush(b9.checkpoints, this.MakePt(620.0, 590.0, 110.0));
        ArrayPush(this.m_roster, b9);

        // #8 Ozob Bozo — Santo Domingo mq056_santo_domingo_poi industrial descent (~2.5 km)
        let b8: ref<Cb2079BlacklistBoss> = new Cb2079BlacklistBoss();
        b8.rank = 8; b8.name = "Ozob Bozo"; b8.discipline = Cb2079RaceDiscipline.TougeDrift;
        b8.trophySlot = 7; b8.wagerEddies = 3500; b8.rewardEddies = 12000;
        b8.targetTimeSec = 94.0; b8.targetDriftScore = 6000; b8.triggersHeatSpike = false;
        ArrayPush(b8.checkpoints, this.MakePt(480.0, -1420.0, 38.0));
        ArrayPush(b8.checkpoints, this.MakePt(180.0, -1560.0, 30.0));
        ArrayPush(b8.checkpoints, this.MakePt(-140.0, -1680.0, 22.0));
        ArrayPush(b8.checkpoints, this.MakePt(-460.0, -1790.0, 16.0));
        ArrayPush(b8.checkpoints, this.MakePt(-780.0, -1880.0, 11.0));
        ArrayPush(b8.checkpoints, this.MakePt(-1090.0, -1740.0, 9.0));
        ArrayPush(this.m_roster, b8);

        // #7 Rebecca — Badlands canyon descent mq056_badlands_poi (~2.8 km, 205m -> 55m)
        let b7: ref<Cb2079BlacklistBoss> = new Cb2079BlacklistBoss();
        b7.rank = 7; b7.name = "Rebecca"; b7.discipline = Cb2079RaceDiscipline.TougeDrift;
        b7.trophySlot = 8; b7.wagerEddies = 4500; b7.rewardEddies = 15000;
        b7.targetTimeSec = 98.0; b7.targetDriftScore = 8500; b7.triggersHeatSpike = false;
        ArrayPush(b7.checkpoints, this.MakePt(2480.0, -1180.0, 205.0));
        ArrayPush(b7.checkpoints, this.MakePt(2180.0, -1040.0, 174.0));
        ArrayPush(b7.checkpoints, this.MakePt(1890.0, -910.0, 142.0));
        ArrayPush(b7.checkpoints, this.MakePt(1620.0, -790.0, 110.0));
        ArrayPush(b7.checkpoints, this.MakePt(1340.0, -680.0, 82.0));
        ArrayPush(b7.checkpoints, this.MakePt(1040.0, -560.0, 55.0));
        ArrayPush(this.m_roster, b7);

        // #6 Lucy — Full North Oak midnight touge wbr_nok crest-to-valley (~3.0 km, 227m -> 78m)
        let b6: ref<Cb2079BlacklistBoss> = new Cb2079BlacklistBoss();
        b6.rank = 6; b6.name = "Lucy"; b6.discipline = Cb2079RaceDiscipline.TougeDrift;
        b6.trophySlot = 9; b6.wagerEddies = 6000; b6.rewardEddies = 19000;
        b6.targetTimeSec = 102.0; b6.targetDriftScore = 11000; b6.triggersHeatSpike = false;
        ArrayPush(b6.checkpoints, this.MakePt(240.0, 1520.0, 227.0));
        ArrayPush(b6.checkpoints, this.MakePt(110.0, 1310.0, 195.0));
        ArrayPush(b6.checkpoints, this.MakePt(290.0, 1080.0, 162.0));
        ArrayPush(b6.checkpoints, this.MakePt(470.0, 860.0, 134.0));
        ArrayPush(b6.checkpoints, this.MakePt(610.0, 620.0, 106.0));
        ArrayPush(b6.checkpoints, this.MakePt(760.0, 380.0, 88.0));
        ArrayPush(b6.checkpoints, this.MakePt(520.0, 180.0, 78.0));
        ArrayPush(this.m_roster, b6);

        // #5 Kiwi — City Center mq056_city_center_poi / cct_dtn -> hey_gle night sprint (~2.9 km + Heat spike)
        let b5: ref<Cb2079BlacklistBoss> = new Cb2079BlacklistBoss();
        b5.rank = 5; b5.name = "Kiwi"; b5.discipline = Cb2079RaceDiscipline.GripRun;
        b5.trophySlot = 10; b5.wagerEddies = 7500; b5.rewardEddies = 24000;
        b5.targetTimeSec = 94.0; b5.targetDriftScore = 0; b5.triggersHeatSpike = true;
        ArrayPush(b5.checkpoints, this.MakePt(-1680.0, 420.0, 22.0));
        ArrayPush(b5.checkpoints, this.MakePt(-1440.0, 160.0, 19.0));
        ArrayPush(b5.checkpoints, this.MakePt(-1220.0, -120.0, 16.0));
        ArrayPush(b5.checkpoints, this.MakePt(-1010.0, -420.0, 14.0));
        ArrayPush(b5.checkpoints, this.MakePt(-1240.0, -760.0, 12.0));
        ArrayPush(b5.checkpoints, this.MakePt(-1520.0, -1040.0, 11.0));
        ArrayPush(this.m_roster, b5);

        // #4 Falco — Badlands-to-City highway canyon run (~3.4 km)
        let b4: ref<Cb2079BlacklistBoss> = new Cb2079BlacklistBoss();
        b4.rank = 4; b4.name = "Falco"; b4.discipline = Cb2079RaceDiscipline.GripRun;
        b4.trophySlot = 11; b4.wagerEddies = 9000; b4.rewardEddies = 30000;
        b4.targetTimeSec = 104.0; b4.targetDriftScore = 0; b4.triggersHeatSpike = false;
        ArrayPush(b4.checkpoints, this.MakePt(2360.0, -1120.0, 190.0));
        ArrayPush(b4.checkpoints, this.MakePt(1940.0, -920.0, 138.0));
        ArrayPush(b4.checkpoints, this.MakePt(1520.0, -740.0, 86.0));
        ArrayPush(b4.checkpoints, this.MakePt(1100.0, -580.0, 48.0));
        ArrayPush(b4.checkpoints, this.MakePt(680.0, -440.0, 32.0));
        ArrayPush(b4.checkpoints, this.MakePt(260.0, -340.0, 22.0));
        ArrayPush(b4.checkpoints, this.MakePt(-160.0, -480.0, 18.0));
        ArrayPush(this.m_roster, b4);

        // #3 Meredith Stout — Pacifica pac_cvi -> Heywood highway ram sprint (~3.6 km)
        let b3: ref<Cb2079BlacklistBoss> = new Cb2079BlacklistBoss();
        b3.rank = 3; b3.name = "Meredith Stout"; b3.discipline = Cb2079RaceDiscipline.GripRun;
        b3.trophySlot = 12; b3.wagerEddies = 12000; b3.rewardEddies = 38000;
        b3.targetTimeSec = 106.0; b3.targetDriftScore = 0; b3.triggersHeatSpike = true;
        ArrayPush(b3.checkpoints, this.MakePt(-2120.0, -2420.0, 16.0));
        ArrayPush(b3.checkpoints, this.MakePt(-1940.0, -1960.0, 16.0));
        ArrayPush(b3.checkpoints, this.MakePt(-1760.0, -1480.0, 15.0));
        ArrayPush(b3.checkpoints, this.MakePt(-1560.0, -980.0, 14.0));
        ArrayPush(b3.checkpoints, this.MakePt(-1340.0, -480.0, 15.0));
        ArrayPush(b3.checkpoints, this.MakePt(-1080.0, -20.0, 18.0));
        ArrayPush(b3.checkpoints, this.MakePt(-760.0, 320.0, 24.0));
        ArrayPush(this.m_roster, b3);

        // #2 Hanako Arasaka — Charter Hill / North Oak -> City Center precision loop (~3.8 km)
        let b2: ref<Cb2079BlacklistBoss> = new Cb2079BlacklistBoss();
        b2.rank = 2; b2.name = "Hanako Arasaka"; b2.discipline = Cb2079RaceDiscipline.GripRun;
        b2.trophySlot = 13; b2.wagerEddies = 15000; b2.rewardEddies = 50000;
        b2.targetTimeSec = 108.0; b2.targetDriftScore = 0; b2.triggersHeatSpike = false;
        ArrayPush(b2.checkpoints, this.MakePt(-280.0, 220.0, 28.0));
        ArrayPush(b2.checkpoints, this.MakePt(120.0, 560.0, 68.0));
        ArrayPush(b2.checkpoints, this.MakePt(-220.0, 880.0, 48.0));
        ArrayPush(b2.checkpoints, this.MakePt(-680.0, 740.0, 32.0));
        ArrayPush(b2.checkpoints, this.MakePt(-1160.0, 520.0, 26.0));
        ArrayPush(b2.checkpoints, this.MakePt(-1540.0, 240.0, 22.0));
        ArrayPush(b2.checkpoints, this.MakePt(-1220.0, -160.0, 18.0));
        ArrayPush(this.m_roster, b2);

        // #1 Yorinobu Arasaka — Dual-Stage cct_dtn/hey_gle sprint into wbr_nok canyon finale (~4.2 km, ~36 m/s pace)
        let b1: ref<Cb2079BlacklistBoss> = new Cb2079BlacklistBoss();
        b1.rank = 1; b1.name = "Yorinobu Arasaka"; b1.discipline = Cb2079RaceDiscipline.DualStage;
        b1.trophySlot = 14; b1.wagerEddies = 25000; b1.rewardEddies = 100000;
        b1.targetTimeSec = 118.0; b1.targetDriftScore = 15000; b1.triggersHeatSpike = true;
        ArrayPush(b1.checkpoints, this.MakePt(-1620.0, -680.0, 14.0));
        ArrayPush(b1.checkpoints, this.MakePt(-1440.0, -180.0, 18.0));
        ArrayPush(b1.checkpoints, this.MakePt(-1160.0, 280.0, 24.0));
        ArrayPush(b1.checkpoints, this.MakePt(-720.0, 640.0, 34.0));
        ArrayPush(b1.checkpoints, this.MakePt(-220.0, 960.0, 58.0));
        ArrayPush(b1.checkpoints, this.MakePt(180.0, 1320.0, 182.0));
        ArrayPush(b1.checkpoints, this.MakePt(460.0, 920.0, 140.0));
        ArrayPush(b1.checkpoints, this.MakePt(680.0, 480.0, 86.0));
        ArrayPush(this.m_roster, b1);
    }

    public func GetBossByRank(rank: Int32) -> ref<Cb2079BlacklistBoss> {
        if ArraySize(this.m_roster) == 10 && rank >= 1 && rank <= 10 {
            let direct: ref<Cb2079BlacklistBoss> = this.m_roster[10 - rank];
            if IsDefined(direct) && direct.rank == rank {
                return direct;
            }
        }
        let i: Int32 = 0;
        while i < ArraySize(this.m_roster) {
            if this.m_roster[i].rank == rank {
                return this.m_roster[i];
            }
            i += 1;
        }
        return null;
    }

    public func LaunchNextBlacklistRace() -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        if !IsDefined(stateSys) {
            return false;
        }
        let targetRank: Int32 = stateSys.GetBlacklistRank();
        if targetRank <= 0 {
            if IsDefined(hudSys) { hudSys.ShowBanner("YOU ARE NIGHT CITY BLACKLIST #1 CHAMPION!"); }
            return false;
        }
        return this.LaunchRaceByRank(targetRank);
    }

    public func LaunchRaceByRank(rank: Int32) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let driftSys: ref<Edgerunners2079DriftPhysicsSystem> = Edgerunners2079DriftPhysicsSystem.Get(gi);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        if !IsDefined(stateSys) || !IsDefined(player) {
            return false;
        }
        // Enforce sequential Blacklist progression (cannot skip ahead of currentRank)
        let currentRank: Int32 = stateSys.GetBlacklistRank();
        if currentRank > 0 && rank < currentRank {
            if IsDefined(hudSys) {
                hudSys.ShowBanner("LOCKED - DEFEAT #" + IntToString(currentRank) + " FIRST");
            }
            return false;
        }
        let veh: ref<VehicleObject> = player.GetMountedVehicle();
        if !IsDefined(veh) || !veh.IsPlayerDriver() {
            if IsDefined(hudSys) { hudSys.ShowBanner("ENTER A REGISTERED OWNED CAR TO RACE"); }
            return false;
        }
        let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
        if slot < 0 || stateSys.IsSlotLostOrImpounded(slot) {
            if IsDefined(hudSys) { hudSys.ShowBanner("PINK-SLIP RACES REQUIRE AN ACTIVE REGISTERED SLOT VEHICLE"); }
            return false;
        }
        let boss: ref<Cb2079BlacklistBoss> = this.GetBossByRank(rank);
        if !IsDefined(boss) {
            return false;
        }
        if !stateSys.TrySpendMoney(boss.wagerEddies) {
            if IsDefined(hudSys) { hudSys.ShowBanner("NEED " + IntToString(boss.wagerEddies) + " E$ WAGER FOR #" + IntToString(rank) + " " + boss.name); }
            return false;
        }

        this.ClearRaceState();
        this.m_activeBoss = boss;
        this.m_raceActive = true;
        this.m_awaitingStartGate = true;
        this.m_activeBossRank = rank;
        this.m_activeSlot = slot;
        this.m_checkpointIdx = 0;
        this.m_elapsedSec = 0.0;
        this.m_heatSpikeFired = false;
        if IsDefined(driftSys) {
            driftSys.ResetRaceSessionDriftScore();
            driftSys.EnsureTickLoopStarted();
        }
        this.PlaceCheckpointMappin(boss.checkpoints[0]);
        if IsDefined(hudSys) {
            hudSys.ShowBanner("BLACKLIST #" + IntToString(rank) + " " + boss.name + " - DRIVE TO START LINE");
        }
        return true;
    }

    private func GroundCheckpoint(pos: Vector4) -> Vector4 {
        let sqs: ref<SpatialQueriesSystem> = GameInstance.GetSpatialQueriesSystem(this.GetGameInstance());
        if !IsDefined(sqs) {
            return pos;
        }
        let top: Vector4 = pos; top.Z += 4.0;
        let bot: Vector4 = pos; bot.Z -= 12.0;
        let filter: QueryFilter;
        QueryFilter.AddGroup(filter, n"Static");
        QueryFilter.AddGroup(filter, n"Terrain");
        QueryFilter.AddGroup(filter, n"PlayerBlocker");
        QueryFilter.AddGroup(filter, n"Collider");
        let trace: TraceResult;
        if sqs.SyncRaycastByQueryFilter(top, bot, filter, trace, false, false) && TraceResult.IsValid(trace) {
            let outPos: Vector4;
            outPos.X = trace.position.X;
            outPos.Y = trace.position.Y;
            outPos.Z = trace.position.Z + 0.5;
            outPos.W = 1.0;
            return outPos;
        }
        return pos;
    }

    private func PlaceCheckpointMappin(pos: Vector4) -> Void {
        let grounded: Vector4 = this.GroundCheckpoint(pos);
        let ms: ref<MappinSystem> = GameInstance.GetMappinSystem(this.GetGameInstance());
        if !IsDefined(ms) {
            return;
        }
        if this.m_hasMappin {
            ms.SetMappinPosition(this.m_mappinId, grounded);
        } else {
            let data: MappinData;
            data.mappinType = t"Mappins.DefaultStaticMappin";
            data.variant = gamedataMappinVariant.CustomPositionVariant;
            data.visibleThroughWalls = true;
            this.m_mappinId = ms.RegisterMappin(data, grounded);
            this.m_hasMappin = true;
        }
    }

    public func AbortActiveRace() -> Void {
        if !this.m_raceActive {
            return;
        }
        this.ClearRaceState();
    }

    public func AbortRaceForVehicleLoss(isImpound: Bool) -> Void {
        if !this.m_raceActive {
            return;
        }
        this.ClearRaceState();
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(this.GetGameInstance());
        if IsDefined(hudSys) {
            hudSys.ShowBanner(isImpound ? "RACE ABORTED - BUSTED!" : "RACE ABORTED - CAR TOTALED!");
        }
    }

    public func GetHudStatusLine() -> String {
        if !this.m_raceActive {
            return "";
        }
        let boss: ref<Cb2079BlacklistBoss> = this.m_activeBoss;
        if !IsDefined(boss) {
            boss = this.GetBossByRank(this.m_activeBossRank);
            this.m_activeBoss = boss;
        }
        if !IsDefined(boss) {
            return "";
        }
        if this.m_awaitingStartGate {
            let player: ref<PlayerPuppet> = GetPlayer(this.GetGameInstance());
            let distM: Int32 = IsDefined(player) ? Cast<Int32>(Vector4.Distance2D(player.GetWorldPosition(), boss.checkpoints[0])) : 0;
            if Equals(this.m_cachedHudStatus, "") || !this.m_lastHudGate || distM != this.m_lastHudDist {
                this.m_lastHudGate = true;
                this.m_lastHudDist = distM;
                this.m_cachedHudStatus = "BL #" + IntToString(boss.rank) + " " + boss.name + " | DRIVE TO START LINE (" + IntToString(distM) + "m)";
            }
            return this.m_cachedHudStatus;
        }
        let rem: Int32 = Max(0, Cast<Int32>(boss.targetTimeSec - this.m_elapsedSec));
        let curDrift: Int32 = 0;
        if boss.targetDriftScore > 0 {
            let driftSys: ref<Edgerunners2079DriftPhysicsSystem> = Edgerunners2079DriftPhysicsSystem.Get(this.GetGameInstance());
            curDrift = IsDefined(driftSys) ? driftSys.GetRaceSessionDriftScore() : 0;
        }
        if Equals(this.m_cachedHudStatus, "") || this.m_lastHudGate || this.m_checkpointIdx != this.m_lastHudCp || rem != this.m_lastHudRem || curDrift != this.m_lastHudDrift {
            this.m_lastHudGate = false;
            this.m_lastHudCp = this.m_checkpointIdx;
            this.m_lastHudRem = rem;
            this.m_lastHudDrift = curDrift;
            let cpStr: String = IntToString(this.m_checkpointIdx + 1) + "/" + IntToString(ArraySize(boss.checkpoints));
            if boss.targetDriftScore > 0 {
                this.m_cachedHudStatus = "BL #" + IntToString(boss.rank) + " " + boss.name + " | CP " + cpStr + " | " + IntToString(rem) + "s | DRIFT " + IntToString(curDrift) + "/" + IntToString(boss.targetDriftScore);
            } else {
                this.m_cachedHudStatus = "BL #" + IntToString(boss.rank) + " " + boss.name + " | CP " + cpStr + " | TIME LEFT: " + IntToString(rem) + "s";
            }
        }
        return this.m_cachedHudStatus;
    }

    public func TeleportToRaceStartForTest() -> Bool {
        if !this.m_raceActive {
            return false;
        }
        let boss: ref<Cb2079BlacklistBoss> = this.GetBossByRank(this.m_activeBossRank);
        let gi: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        if !IsDefined(boss) || !IsDefined(player) || ArraySize(boss.checkpoints) == 0 {
            return false;
        }
        let startPos: Vector4 = this.GroundCheckpoint(boss.checkpoints[0]);
        let rot: EulerAngles;
        let veh: ref<VehicleObject> = player.GetMountedVehicle();
        if IsDefined(veh) {
            GameInstance.GetTeleportationFacility(gi).Teleport(veh, startPos, rot);
        } else {
            GameInstance.GetTeleportationFacility(gi).Teleport(player, startPos, rot);
        }
        return true;
    }

    public func OnDrivingTick(player: ref<PlayerPuppet>, veh: ref<VehicleObject>, dt: Float) -> Void {
        if !this.m_raceActive || !IsDefined(veh) {
            return;
        }
        let boss: ref<Cb2079BlacklistBoss> = this.m_activeBoss;
        if !IsDefined(boss) {
            boss = this.GetBossByRank(this.m_activeBossRank);
            this.m_activeBoss = boss;
        }
        if !IsDefined(boss) {
            this.ClearRaceState();
            return;
        }

        // Start-Gate staging: timer & drift score stay paused until crossing within 35.0m of checkpoints[0]
        if this.m_awaitingStartGate {
            let startDist: Float = Vector4.Distance2D(veh.GetWorldPosition(), boss.checkpoints[0]);
            if startDist <= 35.0 {
                this.m_awaitingStartGate = false;
                this.m_elapsedSec = 0.0;
                this.m_checkpointIdx = 1;
                let driftSys: ref<Edgerunners2079DriftPhysicsSystem> = Edgerunners2079DriftPhysicsSystem.Get(this.GetGameInstance());
                if IsDefined(driftSys) {
                    driftSys.ResetRaceSessionDriftScore();
                }
                if ArraySize(boss.checkpoints) > 1 {
                    this.PlaceCheckpointMappin(boss.checkpoints[1]);
                }
                let hudSys0: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(this.GetGameInstance());
                if IsDefined(hudSys0) {
                    hudSys0.ShowBanner("GO! BLACKLIST #" + IntToString(boss.rank) + " " + boss.name + " - TARGET: " + IntToString(Cast<Int32>(boss.targetTimeSec)) + "s");
                }
            }
            return;
        }

        this.m_elapsedSec += dt;

        // Time expired -> forfeit wager only, keep car
        if this.m_elapsedSec > boss.targetTimeSec {
            this.ClearRaceState();
            let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(this.GetGameInstance());
            if IsDefined(hudSys) {
                hudSys.ShowBanner("TIME EXPIRED vs #" + IntToString(boss.rank) + " " + boss.name + " - WAGER FORFEITED (CAR KEPT)");
            }
            return;
        }

        // Boss mid-race Heat spike event (#5 Kiwi, #3 Meredith, #1 Yorinobu): trigger real NCPD escalation
        if boss.triggersHeatSpike && !this.m_heatSpikeFired && this.m_checkpointIdx >= 2 {
            this.m_heatSpikeFired = true;
            let gi: GameInstance = this.GetGameInstance();
            PreventionSystem.CrimeWitnessRequestToPreventionSystem(gi, player.GetWorldPosition());
            PreventionSystem.ForceStarStateToActive(gi, true);
            let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
            if IsDefined(hudSys) {
                hudSys.ShowBanner("BOSS EVENT: " + boss.name + " TRIGGERED NCPD INTERCEPT!");
            }
        }

        let targetPt: Vector4 = boss.checkpoints[this.m_checkpointIdx];
        let dist: Float = Vector4.Distance2D(veh.GetWorldPosition(), targetPt);
        if dist <= 26.0 {
            this.m_checkpointIdx += 1;
            if this.m_checkpointIdx >= ArraySize(boss.checkpoints) {
                this.FinishRace(boss);
            } else {
                this.PlaceCheckpointMappin(boss.checkpoints[this.m_checkpointIdx]);
            }
        }
    }

    private func FinishRace(boss: ref<Cb2079BlacklistBoss>) -> Void {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let driftSys: ref<Edgerunners2079DriftPhysicsSystem> = Edgerunners2079DriftPhysicsSystem.Get(gi);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);

        let driftScore: Int32 = IsDefined(driftSys) ? driftSys.GetRaceSessionDriftScore() : 0;
        let metDrift: Bool = boss.targetDriftScore <= 0 || driftScore >= boss.targetDriftScore;
        this.ClearRaceState();

        if !metDrift {
            if IsDefined(hudSys) {
                hudSys.ShowBanner("DRIFT TARGET MISSED (" + IntToString(driftScore) + "/" + IntToString(boss.targetDriftScore) + ") - WAGER LOST (CAR KEPT)");
            }
            return;
        }

        // WIN: First defeat grants full purse + Pink-Slip Trophy; rematch pays 50% purse (no duplicate pink slip)
        let isRematch: Bool = IsDefined(stateSys) && (stateSys.GetFact(Cb2079Facts.BlacklistDefeatedFact(boss.rank)) > 0 || boss.rank > stateSys.GetBlacklistRank());
        let payout: Int32 = isRematch ? (boss.rewardEddies / 2) : boss.rewardEddies;
        if IsDefined(stateSys) {
            stateSys.AwardMoney(payout);
            if !isRematch {
                stateSys.SetFact(Cb2079Facts.BlacklistDefeatedFact(boss.rank), 1);
                if stateSys.GetBlacklistRank() == boss.rank {
                    stateSys.SetFact(Cb2079Facts.BlacklistRank(), boss.rank - 1);
                }
                if !stateSys.IsSlotLostOrImpounded(boss.trophySlot) {
                    let trophyRec: String = stateSys.GetRecordStringForSlotAndTier(boss.trophySlot, 0);
                    let vs: ref<VehicleSystem> = GameInstance.GetVehicleSystem(gi);
                    if IsDefined(vs) {
                        vs.EnablePlayerVehicle(trophyRec, true, false);
                    }
                }
            }
        }
        if IsDefined(hudSys) {
            if isRematch {
                hudSys.ShowBanner("REMATCH WON vs #" + IntToString(boss.rank) + " " + boss.name + " (+" + IntToString(payout) + " E$)");
            } else {
                hudSys.ShowBanner("PINK SLIP WON! DEFEATED #" + IntToString(boss.rank) + " " + boss.name + " (+" + IntToString(payout) + " E$)");
            }
        }
    }

    // Thin CET 1.39 Lua-callable instance getters
    public func GetActiveBossRank() -> Int32 { return this.m_activeBossRank; }
    public func GetActiveSlot() -> Int32 { return this.m_activeSlot; }
    public func GetCheckpointIndex() -> Int32 { return this.m_checkpointIdx; }
    public func GetElapsedSec() -> Float { return this.m_elapsedSec; }
    public func HasHeatSpikeFired() -> Bool { return this.m_heatSpikeFired; }

    public func GetCheckpointCount() -> Int32 {
        let boss: ref<Cb2079BlacklistBoss> = this.GetBossByRank(this.m_activeBossRank);
        if !IsDefined(boss) { return 0; }
        return ArraySize(boss.checkpoints);
    }

    public func GetBossCheckpointCount(rank: Int32) -> Int32 {
        let boss: ref<Cb2079BlacklistBoss> = this.GetBossByRank(rank);
        if !IsDefined(boss) { return 0; }
        return ArraySize(boss.checkpoints);
    }

    public func GetBossCheckpointPos(rank: Int32, idx: Int32) -> Vector4 {
        let zero: Vector4;
        let boss: ref<Cb2079BlacklistBoss> = this.GetBossByRank(rank);
        if !IsDefined(boss) || idx < 0 || idx >= ArraySize(boss.checkpoints) {
            return zero;
        }
        return boss.checkpoints[idx];
    }

    public func GetCurrentCheckpointPos() -> Vector4 {
        let zero: Vector4;
        let boss: ref<Cb2079BlacklistBoss> = this.GetBossByRank(this.m_activeBossRank);
        if !IsDefined(boss) || this.m_checkpointIdx < 0 || this.m_checkpointIdx >= ArraySize(boss.checkpoints) {
            return zero;
        }
        return boss.checkpoints[this.m_checkpointIdx];
    }

    public func GetBossName(rank: Int32) -> String {
        let boss: ref<Cb2079BlacklistBoss> = this.GetBossByRank(rank);
        return IsDefined(boss) ? boss.name : "";
    }

    public func GetBossTargetTime(rank: Int32) -> Float {
        let boss: ref<Cb2079BlacklistBoss> = this.GetBossByRank(rank);
        return IsDefined(boss) ? boss.targetTimeSec : 0.0;
    }

    public func GetBossTargetDriftScore(rank: Int32) -> Int32 {
        let boss: ref<Cb2079BlacklistBoss> = this.GetBossByRank(rank);
        return IsDefined(boss) ? boss.targetDriftScore : 0;
    }

    public func GetBossWager(rank: Int32) -> Int32 {
        let boss: ref<Cb2079BlacklistBoss> = this.GetBossByRank(rank);
        return IsDefined(boss) ? boss.wagerEddies : 0;
    }

    public func GetBossReward(rank: Int32) -> Int32 {
        let boss: ref<Cb2079BlacklistBoss> = this.GetBossByRank(rank);
        return IsDefined(boss) ? boss.rewardEddies : 0;
    }

    public func GetBossTrophySlot(rank: Int32) -> Int32 {
        let boss: ref<Cb2079BlacklistBoss> = this.GetBossByRank(rank);
        return IsDefined(boss) ? boss.trophySlot : -1;
    }

    public func GetBossHeatSpikeFlag(rank: Int32) -> Bool {
        let boss: ref<Cb2079BlacklistBoss> = this.GetBossByRank(rank);
        return IsDefined(boss) ? boss.triggersHeatSpike : false;
    }

    public func GetBossDisciplineId(rank: Int32) -> Int32 {
        let boss: ref<Cb2079BlacklistBoss> = this.GetBossByRank(rank);
        if !IsDefined(boss) { return -1; }
        if Equals(boss.discipline, Cb2079RaceDiscipline.GripRun) { return 0; }
        if Equals(boss.discipline, Cb2079RaceDiscipline.TougeDrift) { return 1; }
        return 2;
    }
}
