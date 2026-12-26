module Edgerunners2079

// Real Patch 2.51 CrystalCoat/TwinTone generic RGB application on VehicleComponent
@addMethod(VehicleComponent)
public func Cb2079ApplyGenericPaint(primary: Color, secondary: Color) -> Bool {
    if !IsDefined(this.m_customizationComponent) {
        return false;
    }
    let veh: ref<VehicleObject> = this.GetVehicle();
    if !IsDefined(veh) {
        return false;
    }
    let record: wref<Vehicle_Record> = TweakDBInterface.GetVehicleRecord(veh.GetRecordID());
    if !IsDefined(record) {
        return false;
    }
    let packedA: Float = this.PackColorForEffect(Color.ToLinear(primary));
    let packedB: Float = this.PackColorForEffect(Color.ToLinear(secondary));
    this.m_customizationComponent.SetDefaultDecalsEnabled(false);
    this.m_customizationComponent.SetupGenericCustomization(
        record.ExcludedComponentsGeneric(),
        record.GenericCustomizationMask(),
        packedA,
        packedB,
        true,
        record.CustomizeCarRims()
    );
    let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
    if IsDefined(ps) {
        ps.SetVehicleVisualCustomizationActive(true);
    }
    return true;
}

public class Edgerunners2079GarageTuningSystem extends ScriptableSystem {
    private let m_armorAppliedEntities: array<EntityID>;
    private let m_ecuTargetVehicle: wref<VehicleObject>;

    public static func Get(gi: GameInstance) -> ref<Edgerunners2079GarageTuningSystem> {
        return GameInstance.GetScriptableSystemsContainer(gi).Get(n"Edgerunners2079.Edgerunners2079GarageTuningSystem") as Edgerunners2079GarageTuningSystem;
    }

    public func OnRestored(saveVersion: Int32, gameVersion: Int32) -> Void {
        ArrayClear(this.m_armorAppliedEntities);
        this.m_ecuTargetVehicle = null;
    }

    public func OnDetach() -> Void {
        ArrayClear(this.m_armorAppliedEntities);
        this.m_ecuTargetVehicle = null;
    }

    public func SetEcuTargetVehicle(veh: ref<VehicleObject>) -> Void {
        this.m_ecuTargetVehicle = veh;
    }

    public func ClearEcuTargetVehicle() -> Void {
        this.m_ecuTargetVehicle = null;
    }

    public func GetEcuTargetVehicle() -> ref<VehicleObject> {
        let target: ref<VehicleObject> = this.m_ecuTargetVehicle;
        if IsDefined(target) && target.IsAttached() {
            return target;
        }
        return null;
    }

    public func HasEcuTargetVehicle() -> Bool {
        return IsDefined(this.GetEcuTargetVehicle());
    }

    public func ResolveLiveVehicleForSlot(slot: Int32) -> ref<VehicleObject> {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > 14 {
            return null;
        }
        let target: ref<VehicleObject> = this.GetEcuTargetVehicle();
        if IsDefined(target) && stateSys.GetSlotForRecord(target.GetRecordID()) == slot {
            return target;
        }
        let mounted: ref<VehicleObject> = this.GetActivePlayerVehicle();
        if IsDefined(mounted) && stateSys.GetSlotForRecord(mounted.GetRecordID()) == slot {
            return mounted;
        }
        return null;
    }

    private func OnCb2079VehicleAttachRequest(request: ref<Cb2079VehicleAttachRequest>) -> Void {
        if !IsDefined(request) {
            return;
        }
        let veh: ref<VehicleObject> = request.vehicle;
        if IsDefined(veh) {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
            if IsDefined(stateSys) {
                let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
                if slot >= 0 && stateSys.IsSlotLostOrImpounded(slot) {
                    stateSys.RevokeAllRecordsForSlot(slot);
                    return;
                }
            }
            this.ApplyPersistedSlotCustomizations(veh);
        }
    }

    public func GetActivePlayerVehicle() -> ref<VehicleObject> {
        let player: ref<PlayerPuppet> = GetPlayer(this.GetGameInstance());
        if !IsDefined(player) {
            return null;
        }
        return player.GetMountedVehicle();
    }

    public func GetUpgradeCostForNextTier(currentTier: Int32) -> Int32 {
        switch currentTier {
            case 0: return 5000;
            case 1: return 14000;
            case 2: return 28000;
            default: return 0;
        }
    }

    // Legacy Pit-Stop shortcut: routes cleanly through modular part upgrades (no hardcoded SlotArmor=3 or desync)
    public func UpgradeCurrentBeaterTier() -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        let veh: ref<VehicleObject> = this.GetActivePlayerVehicle();
        if !IsDefined(stateSys) || !IsDefined(veh) {
            if IsDefined(hudSys) { hudSys.ShowBanner("ENTER A REGISTERED BEATER TO UPGRADE"); }
            return false;
        }
        let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
        if slot < 1 || slot > 4 {
            if IsDefined(hudSys) { hudSys.ShowBanner("ONLY CORE BEATERS (SLOTS 1-4) HAVE TIER UPGRADES"); }
            return false;
        }
        let bestCat: Int32 = -1;
        let bestLvl: Int32 = 3;
        let cat: Int32 = 0;
        while cat < 5 {
            let lv: Int32 = stateSys.GetSlotModularPart(slot, cat);
            if lv < bestLvl {
                bestLvl = lv;
                bestCat = cat;
            }
            cat += 1;
        }
        if bestCat < 0 {
            if IsDefined(hudSys) { hudSys.ShowBanner("ALL PERFORMANCE MODS MAXED AT SUPERPRO!"); }
            return false;
        }
        let ok: Bool = this.UpgradeSlotModularPart(slot, bestCat);
        if IsDefined(hudSys) {
            if ok {
                hudSys.ShowBanner("UPGRADED " + stateSys.GetSlotDisplayName(slot) + " (TIER T" + IntToString(stateSys.GetSlotTier(slot)) + ")");
            } else {
                let need: Int32 = this.GetModularUpgradeCost(bestCat, bestLvl);
                hudSys.ShowBanner("NEED " + IntToString(need) + " E$ FOR NEXT MODULAR UPGRADE");
            }
        }
        return ok;
    }

    public func RepairCurrentVehicleBodywork() -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        let veh: ref<VehicleObject> = this.GetActivePlayerVehicle();
        if !IsDefined(veh) || !IsDefined(stateSys) {
            return false;
        }
        if !stateSys.TrySpendMoney(750) {
            if IsDefined(hudSys) { hudSys.ShowBanner("NEED 750 E$ FOR BODYWORK REPAIR"); }
            return false;
        }
        veh.DestructionResetGrid();
        veh.DestructionResetGlass();
        if IsDefined(hudSys) { hudSys.ShowBanner("BODYWORK & GLASS REPAIRED (-750 E$)"); }
        return true;
    }

    public func CycleNeonLightPreset() -> Int32 {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        let veh: ref<VehicleObject> = this.GetActivePlayerVehicle();
        if !IsDefined(veh) || !IsDefined(stateSys) {
            return 0;
        }
        let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
        if slot < 0 {
            return 0;
        }
        let nextPreset: Int32 = (stateSys.GetFact(Cb2079Facts.SlotLightPreset(slot)) + 1) % 7;
        stateSys.SetFact(Cb2079Facts.SlotLightPreset(slot), nextPreset);
        this.ApplyLightPresetToVehicle(veh, nextPreset);
        if IsDefined(hudSys) {
            hudSys.ShowBanner("NEON / LIGHT PRESET #" + IntToString(nextPreset) + " APPLIED");
        }
        return nextPreset;
    }

    public func MakePresetColor(preset: Int32) -> Color {
        let c: Color;
        c.Alpha = Cast<Uint8>(255);
        switch preset {
            case 1: c.Red = Cast<Uint8>(0);   c.Green = Cast<Uint8>(240); c.Blue = Cast<Uint8>(255); break; // Cyber Cyan
            case 2: c.Red = Cast<Uint8>(255); c.Green = Cast<Uint8>(20);  c.Blue = Cast<Uint8>(140); break; // Hot Magenta
            case 3: c.Red = Cast<Uint8>(255); c.Green = Cast<Uint8>(210); c.Blue = Cast<Uint8>(0);   break; // Edgerunner Yellow
            case 4: c.Red = Cast<Uint8>(255); c.Green = Cast<Uint8>(35);  c.Blue = Cast<Uint8>(25);  break; // Arasaka Crimson
            case 5: c.Red = Cast<Uint8>(50);  c.Green = Cast<Uint8>(255); c.Blue = Cast<Uint8>(90);  break; // Acid Green
            default: c.Red = Cast<Uint8>(160); c.Green = Cast<Uint8>(60); c.Blue = Cast<Uint8>(255); break; // Midnight Violet
        }
        return c;
    }

    public func ApplyLightChannelToVehicle(veh: ref<VehicleObject>, channelId: Int32, preset: Int32) -> Void {
        if !IsDefined(veh) {
            return;
        }
        let acc: ref<vehicleController> = veh.GetAccessoryController();
        if !IsDefined(acc) {
            return;
        }
        let lType: vehicleELightType = vehicleELightType.Head;
        switch channelId {
            case 0: lType = vehicleELightType.Head; break;
            case 1: lType = vehicleELightType.Brake; break;
            case 2: lType = vehicleELightType.Interior; break;
            default: lType = vehicleELightType.Utility; break;
        }
        if preset <= 0 {
            acc.ResetLightColor(lType, 0.1);
            return;
        }
        let c: Color = this.MakePresetColor(preset);
        acc.SetLightColor(lType, c, 0.1, true);
    }

    public func ApplyLightPresetToVehicle(veh: ref<VehicleObject>, preset: Int32) -> Void {
        if !IsDefined(veh) {
            return;
        }
        this.ApplyLightChannelToVehicle(veh, 0, preset);
        this.ApplyLightChannelToVehicle(veh, 1, preset);
        this.ApplyLightChannelToVehicle(veh, 2, preset);
        this.ApplyLightChannelToVehicle(veh, 3, preset);
    }

    public func CycleCamberPreset() -> Int32 {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        let veh: ref<VehicleObject> = this.GetActivePlayerVehicle();
        if !IsDefined(veh) || !IsDefined(stateSys) {
            return 0;
        }
        let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
        if slot < 0 {
            return 0;
        }
        let nextCamber: Int32 = (stateSys.GetFact(Cb2079Facts.SlotCamber(slot)) + 1) % 4;
        stateSys.SetFact(Cb2079Facts.SlotCamber(slot), nextCamber);
        this.ApplyCamberToVehicle(veh, nextCamber);
        if IsDefined(hudSys) {
            hudSys.ShowBanner("STANCE / CAMBER LEVEL " + IntToString(nextCamber) + " APPLIED");
        }
        return nextCamber;
    }

    public func ApplyCamberToVehicle(veh: ref<VehicleObject>, level: Int32) -> Void {
        if !IsDefined(veh) {
            return;
        }
        let deg: Float = 0.0;
        switch level {
            case 1: deg = -3.0; break;
            case 2: deg = -6.5; break;
            case 3: deg = -10.0; break;
            default: deg = 0.0; break;
        }
        let feat: ref<AnimFeature_CamberData> = new AnimFeature_CamberData();
        feat.leftFrontCamber = deg;
        feat.rightFrontCamber = deg;
        feat.leftBackCamber = deg * 1.15;
        feat.rightBackCamber = deg * 1.15;
        AnimationControllerComponent.ApplyFeatureToReplicate(veh, n"wheel_data", feat);
    }

    public func GetBodykitMaxIndex(slot: Int32) -> Int32 {
        if slot >= 0 && slot <= 4 {
            return 4;
        }
        return 3;
    }

    public func GetBodykitDisplayName(slot: Int32, kitIdx: Int32) -> String {
        if kitIdx <= 0 {
            return "STOCK";
        }
        if slot == 0 || slot == 1 {
            switch kitIdx {
                case 1: return "STREET DUCKTAIL";
                case 2: return "TOUGE WIDEBODY TE37";
                case 3: return "TUNER GT 10-SPOKE";
                default: return "CYBER TURBOFAN";
            }
        } else if slot == 2 {
            switch kitIdx {
                case 1: return "RALLY GROUP-B FLARES";
                case 2: return "TARMAC GT WING";
                case 3: return "STREET MESH SPEC";
                default: return "CYBER TURBOFAN";
            }
        } else if slot == 3 {
            switch kitIdx {
                case 1: return "INTERCEPTOR LOUVERS";
                case 2: return "MUSCLE WIDEBODY";
                case 3: return "PURSUIT GT WING";
                default: return "CYBER TURBOFAN";
            }
        } else if slot == 4 {
            switch kitIdx {
                case 1: return "ROCKET DUCKTAIL";
                case 2: return "TOUGE TE37 WIDEBODY";
                case 3: return "DRIFT TUNER GT";
                default: return "CYBER TURBOFAN";
            }
        }
        return "KIT #" + IntToString(kitIdx);
    }

    public func CycleBodykitAppearance() -> Int32 {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        let veh: ref<VehicleObject> = this.GetActivePlayerVehicle();
        if !IsDefined(veh) || !IsDefined(stateSys) {
            return 0;
        }
        let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
        if slot < 0 {
            return 0;
        }
        let modCount: Int32 = this.GetBodykitMaxIndex(slot) + 1;
        let nextKit: Int32 = (stateSys.GetFact(Cb2079Facts.SlotBodykit(slot)) + 1) % modCount;
        stateSys.SetFact(Cb2079Facts.SlotBodykit(slot), nextKit);
        this.ApplyBodykitToVehicle(veh, slot, nextKit);
        if IsDefined(hudSys) {
            hudSys.ShowBanner("BODYKIT: " + this.GetBodykitDisplayName(slot, nextKit));
        }
        return nextKit;
    }

    public func ApplyBodykitToVehicle(veh: ref<VehicleObject>, slot: Int32, kitIdx: Int32) -> Void {
        if !IsDefined(veh) {
            return;
        }
        if kitIdx <= 0 {
            let rec: wref<Vehicle_Record> = TweakDBInterface.GetVehicleRecord(veh.GetRecordID());
            if IsDefined(rec) && NotEquals(rec.AppearanceName(), n"") {
                veh.ScheduleAppearanceChange(rec.AppearanceName());
            }
            return;
        }
        let appName: CName = n"default";
        if slot == 0 || slot == 1 {
            switch kitIdx {
                case 1: appName = n"cb2079_maimai_street_ducktail"; break;
                case 2: appName = n"cb2079_maimai_touge_te37"; break;
                case 3: appName = n"cb2079_maimai_tuner_gt"; break;
                default: appName = n"cb2079_maimai_cyber_turbo"; break;
            }
        } else if slot == 2 {
            switch kitIdx {
                case 1: appName = n"cb2079_galena_rally_groupb"; break;
                case 2: appName = n"cb2079_galena_tarmac_gt"; break;
                case 3: appName = n"cb2079_galena_street_mesh"; break;
                default: appName = n"cb2079_galena_cyber_turbo"; break;
            }
        } else if slot == 3 {
            switch kitIdx {
                case 1: appName = n"cb2079_hella_interceptor"; break;
                case 2: appName = n"cb2079_hella_muscle_wide"; break;
                case 3: appName = n"cb2079_hella_pursuit_gt"; break;
                default: appName = n"cb2079_hella_cyber_turbo"; break;
            }
        } else if slot == 4 {
            switch kitIdx {
                case 1: appName = n"cb2079_hozuki_rocket_ducktail"; break;
                case 2: appName = n"cb2079_hozuki_touge_te37"; break;
                case 3: appName = n"cb2079_hozuki_drift_tuner"; break;
                default: appName = n"cb2079_hozuki_cyber_turbo"; break;
            }
        }
        if NotEquals(appName, n"default") {
            veh.ScheduleAppearanceChange(appName);
        }
    }

    public func ExecuteResprayHeatDrop() -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        let veh: ref<VehicleObject> = this.GetActivePlayerVehicle();
        if !IsDefined(veh) || !IsDefined(stateSys) {
            return false;
        }
        if Cb2079Facts.IsCooldownActive(gi, Cb2079Facts.ResprayCdDay(), Cb2079Facts.ResprayCdSec()) {
            if IsDefined(hudSys) { hudSys.ShowBanner("RESPRAY COOLDOWN ACTIVE"); }
            return false;
        }
        let prevSys: ref<PreventionSystem> = GameInstance.GetScriptableSystemsContainer(gi).Get(n"PreventionSystem") as PreventionSystem;
        if IsDefined(prevSys) && prevSys.Cb2079HasActiveViewers() {
            if IsDefined(hudSys) { hudSys.ShowBanner("BREAK NCPD LINE OF SIGHT BEFORE RESPRAY"); }
            return false;
        }
        if !stateSys.TrySpendMoney(1000) {
            if IsDefined(hudSys) { hudSys.ShowBanner("NEED 1000 E$ FOR HEAT-DROP RESPRAY"); }
            return false;
        }
        let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
        if slot >= 0 {
            let nextPaint: Int32 = (stateSys.GetFact(Cb2079Facts.SlotPaint(slot)) + 1) % 6;
            stateSys.SetFact(Cb2079Facts.SlotPaint(slot), nextPaint);
            this.ApplyPaintPresetToVehicle(veh, nextPaint);
        }
        Cb2079Facts.SetCooldownSeconds(gi, Cb2079Facts.ResprayCdDay(), Cb2079Facts.ResprayCdSec(), 300);
        if IsDefined(prevSys) {
            let deesc: ref<PreventionForceDeescalateRequest> = new PreventionForceDeescalateRequest();
            deesc.fakeBlinkingDuration = 0.0;
            deesc.telemetryInfo = "Cb2079Respray";
            prevSys.QueueRequest(deesc);
        }
        if IsDefined(hudSys) { hudSys.ShowBanner("RESPRAY COMPLETE - NCPD HEAT CLEARED (-1000 E$)"); }
        return true;
    }

    public func ApplyPaintPresetToVehicle(veh: ref<VehicleObject>, paintIdx: Int32) -> Void {
        if !IsDefined(veh) {
            return;
        }
        let vc: ref<VehicleComponent> = veh.GetVehicleComponent();
        if !IsDefined(vc) {
            return;
        }
        if paintIdx <= 0 {
            vc.DisableCurrentCustomization();
            return;
        }
        let pri: Color;
        let sec: Color;
        pri.Alpha = Cast<Uint8>(255);
        sec.Alpha = Cast<Uint8>(255);
        switch paintIdx {
            case 1: // Midnight Carbon
                pri.Red = Cast<Uint8>(20);  pri.Green = Cast<Uint8>(24);  pri.Blue = Cast<Uint8>(32);
                sec.Red = Cast<Uint8>(0);   sec.Green = Cast<Uint8>(220); sec.Blue = Cast<Uint8>(255);
                break;
            case 2: // Arasaka Crimson
                pri.Red = Cast<Uint8>(190); pri.Green = Cast<Uint8>(16);  pri.Blue = Cast<Uint8>(28);
                sec.Red = Cast<Uint8>(20);  sec.Green = Cast<Uint8>(20);  sec.Blue = Cast<Uint8>(24);
                break;
            case 3: // Edgerunner Yellow
                pri.Red = Cast<Uint8>(245); pri.Green = Cast<Uint8>(205); pri.Blue = Cast<Uint8>(12);
                sec.Red = Cast<Uint8>(28);  sec.Green = Cast<Uint8>(28);  sec.Blue = Cast<Uint8>(34);
                break;
            case 4: // Rockport Silver-Blue
                pri.Red = Cast<Uint8>(210); pri.Green = Cast<Uint8>(220); pri.Blue = Cast<Uint8>(232);
                sec.Red = Cast<Uint8>(24);  sec.Green = Cast<Uint8>(85);  sec.Blue = Cast<Uint8>(215);
                break;
            case 5: // Tokyo Drift Magenta
                pri.Red = Cast<Uint8>(230); pri.Green = Cast<Uint8>(22);  pri.Blue = Cast<Uint8>(132);
                sec.Red = Cast<Uint8>(25);  sec.Green = Cast<Uint8>(18);  sec.Blue = Cast<Uint8>(38);
                break;
            case 6: // Toxic Lime
                pri.Red = Cast<Uint8>(65);  pri.Green = Cast<Uint8>(235); pri.Blue = Cast<Uint8>(60);
                sec.Red = Cast<Uint8>(18);  sec.Green = Cast<Uint8>(24);  sec.Blue = Cast<Uint8>(20);
                break;
            case 7: // Pearl White & Gold
                pri.Red = Cast<Uint8>(242); pri.Green = Cast<Uint8>(240); pri.Blue = Cast<Uint8>(235);
                sec.Red = Cast<Uint8>(218); sec.Green = Cast<Uint8>(175); sec.Blue = Cast<Uint8>(55);
                break;
            default: // Stealth Matte Slate
                pri.Red = Cast<Uint8>(48);  pri.Green = Cast<Uint8>(56);  pri.Blue = Cast<Uint8>(68);
                sec.Red = Cast<Uint8>(255); sec.Green = Cast<Uint8>(95);  sec.Blue = Cast<Uint8>(25);
                break;
        }
        vc.Cb2079ApplyGenericPaint(pri, sec);
    }

    public func ApplyPursuitArmorToVehicle(veh: ref<VehicleObject>, armorLvl: Int32) -> Void {
        if !IsDefined(veh) || armorLvl <= 0 {
            return;
        }
        let eid: EntityID = veh.GetEntityID();
        if ArrayContains(this.m_armorAppliedEntities, eid) {
            return;
        }
        let mult: Float = 1.0;
        switch armorLvl {
            case 1: mult = 1.35; break;
            case 2: mult = 1.75; break;
            default: mult = 2.30; break;
        }
        let gi: GameInstance = this.GetGameInstance();
        let statsSys: ref<StatsSystem> = GameInstance.GetStatsSystem(gi);
        let poolsSys: ref<StatPoolsSystem> = GameInstance.GetStatPoolsSystem(gi);
        if IsDefined(statsSys) {
            let mod: ref<gameStatModifierData> = RPGManager.CreateStatModifier(gamedataStatType.Health, gameStatModifierType.Multiplier, mult);
            statsSys.AddModifier(Cast<StatsObjectID>(eid), mod);
        }
        if IsDefined(poolsSys) {
            poolsSys.RequestSettingStatPoolMaxValue(Cast<StatsObjectID>(eid), gamedataStatPoolType.Health, veh);
        }
        ArrayPush(this.m_armorAppliedEntities, eid);
    }

    // Desk-usable slot-parameterized modular & visual shop API (works unmounted from V's apartment!)
    public func GetModularUpgradeCost(catId: Int32, currentLevel: Int32) -> Int32 {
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

    public func UpgradeSlotModularPart(slot: Int32, catId: Int32) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) || slot < 0 || slot > 14 || catId < 0 || catId > 5 {
            return false;
        }
        if stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let curLvl: Int32 = stateSys.GetSlotModularPart(slot, catId);
        if curLvl >= 3 {
            return false;
        }
        let cost: Int32 = this.GetModularUpgradeCost(catId, curLvl);
        if !stateSys.TrySpendMoney(cost) {
            return false;
        }
        stateSys.SetSlotModularPart(slot, catId, curLvl + 1);

        let mountedVeh: ref<VehicleObject> = this.GetActivePlayerVehicle();
        let isMountedInSlot: Bool = IsDefined(mountedVeh) && stateSys.GetSlotForRecord(mountedVeh.GetRecordID()) == slot;
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);

        // Auto-promote beater TweakXL tier (Slots 1..4) from modular sum
        if slot >= 1 && slot <= 4 {
            let curTier: Int32 = stateSys.GetSlotTier(slot);
            let derivedTier: Int32 = stateSys.ComputeDerivedBeaterTier(slot);
            if derivedTier > curTier {
                stateSys.SetFact(Cb2079Facts.SlotTier(slot), derivedTier);
                let nextRec: String = stateSys.GetRecordStringForSlotAndTier(slot, derivedTier);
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
                    // Unmounted swap (Apartment desk or standing at open hood): revoke old tier & enable new tier silently
                    stateSys.RevokeAllRecordsForSlot(slot);
                    let vs2: ref<VehicleSystem> = GameInstance.GetVehicleSystem(gi);
                    if IsDefined(vs2) {
                        vs2.EnablePlayerVehicle(nextRec, true, false);
                    }
                    if IsDefined(liveVeh) {
                        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
                        if IsDefined(hudSys) {
                            hudSys.ShowBanner("TIER T" + IntToString(derivedTier) + " UNLOCKED - RE-SUMMON FOR NEW CHASSIS SPEC");
                        }
                    }
                }
            }
        }
        if IsDefined(liveVeh) && catId == 5 {
            ArrayRemove(this.m_armorAppliedEntities, liveVeh.GetEntityID());
            this.ApplyPursuitArmorToVehicle(liveVeh, curLvl + 1);
        }
        return true;
    }

    public func SetSlotPaintPreset(slot: Int32, paintIdx: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > 14 || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let clamped: Int32 = Clamp(paintIdx, 0, 8);
        stateSys.SetFact(Cb2079Facts.SlotPaint(slot), clamped);
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            this.ApplyPaintPresetToVehicle(liveVeh, clamped);
        }
        return true;
    }

    public func SetSlotLightChannelPreset(slot: Int32, channelId: Int32, preset: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > 14 || channelId < 0 || channelId > 3 || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let clamped: Int32 = Clamp(preset, 0, 6);
        stateSys.SetSlotLightChannel(slot, channelId, clamped);
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            this.ApplyLightChannelToVehicle(liveVeh, channelId, clamped);
        }
        return true;
    }

    public func SetSlotCamberLevel(slot: Int32, level: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > 14 || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let clamped: Int32 = Clamp(level, 0, 3);
        stateSys.SetFact(Cb2079Facts.SlotCamber(slot), clamped);
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            this.ApplyCamberToVehicle(liveVeh, clamped);
        }
        return true;
    }

    public func SetSlotBodykitPreset(slot: Int32, kitIdx: Int32) -> Bool {
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || slot < 0 || slot > 14 || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        let clamped: Int32 = Clamp(kitIdx, 0, this.GetBodykitMaxIndex(slot));
        stateSys.SetFact(Cb2079Facts.SlotBodykit(slot), clamped);
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            this.ApplyBodykitToVehicle(liveVeh, slot, clamped);
        }
        return true;
    }

    public func RepairSlotBodywork(slot: Int32) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) || slot < 0 || slot > 14 || stateSys.IsSlotLostOrImpounded(slot) {
            return false;
        }
        if !stateSys.TrySpendMoney(750) {
            return false;
        }
        let liveVeh: ref<VehicleObject> = this.ResolveLiveVehicleForSlot(slot);
        if IsDefined(liveVeh) {
            liveVeh.DestructionResetGrid();
            liveVeh.DestructionResetGlass();
        }
        return true;
    }

    public func RepairVehicleDirect(veh: ref<VehicleObject>) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(veh) || !IsDefined(stateSys) {
            return false;
        }
        if !stateSys.TrySpendMoney(750) {
            return false;
        }
        veh.DestructionResetGrid();
        veh.DestructionResetGlass();
        return true;
    }

    public func ExecuteResprayHeatDropDirect(veh: ref<VehicleObject>, nextPaint: Int32) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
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
        this.ApplyPaintPresetToVehicle(veh, Clamp(nextPaint, 1, 8));
        Cb2079Facts.SetCooldownSeconds(gi, Cb2079Facts.ResprayCdDay(), Cb2079Facts.ResprayCdSec(), 300);
        if IsDefined(prevSys) {
            let deesc: ref<PreventionForceDeescalateRequest> = new PreventionForceDeescalateRequest();
            deesc.fakeBlinkingDuration = 0.0;
            deesc.telemetryInfo = "Cb2079EcuRespray";
            prevSys.QueueRequest(deesc);
        }
        return true;
    }

    public func ExecuteResprayHeatDropForSlot(slot: Int32) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) || slot < 0 || slot > 14 || stateSys.IsSlotLostOrImpounded(slot) {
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
        this.SetSlotPaintPreset(slot, nextPaint);
        Cb2079Facts.SetCooldownSeconds(gi, Cb2079Facts.ResprayCdDay(), Cb2079Facts.ResprayCdSec(), 300);
        if IsDefined(prevSys) {
            let deesc: ref<PreventionForceDeescalateRequest> = new PreventionForceDeescalateRequest();
            deesc.fakeBlinkingDuration = 0.0;
            deesc.telemetryInfo = "Cb2079DeskRespray";
            prevSys.QueueRequest(deesc);
        }
        return true;
    }

    public func ApplyPersistedSlotCustomizations(veh: ref<VehicleObject>) -> Void {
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
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) {
            return;
        }
        let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
        if slot < 0 {
            return;
        }
        let paintIdx: Int32 = stateSys.GetFact(Cb2079Facts.SlotPaint(slot));
        if paintIdx > 0 {
            this.ApplyPaintPresetToVehicle(veh, paintIdx);
        }
        let legacyLight: Int32 = stateSys.GetFact(Cb2079Facts.SlotLightPreset(slot));
        let ch: Int32 = 0;
        while ch < 4 {
            let chPreset: Int32 = stateSys.GetSlotLightChannel(slot, ch);
            let effective: Int32 = chPreset > 0 ? chPreset : legacyLight;
            if effective > 0 {
                this.ApplyLightChannelToVehicle(veh, ch, effective);
            }
            ch += 1;
        }
        let camberLvl: Int32 = stateSys.GetFact(Cb2079Facts.SlotCamber(slot));
        if camberLvl > 0 {
            this.ApplyCamberToVehicle(veh, camberLvl);
        }
        let kitIdx: Int32 = stateSys.GetFact(Cb2079Facts.SlotBodykit(slot));
        if kitIdx > 0 {
            this.ApplyBodykitToVehicle(veh, slot, kitIdx);
        }
        let armorLvl: Int32 = stateSys.GetSlotModularPart(slot, 5);
        if armorLvl > 0 {
            this.ApplyPursuitArmorToVehicle(veh, armorLvl);
        }
    }
}

@wrapMethod(VehicleComponent)
protected cb func OnVehicleLightSetupEvent(evt: ref<VehicleLightSetupEvent>) -> Bool {
    let ret: Bool = wrappedMethod(evt);
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) {
        let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(veh.GetGame());
        if IsDefined(garageSys) {
            let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(veh.GetGame());
            if IsDefined(stateSys) {
                let slot: Int32 = stateSys.GetSlotForRecord(veh.GetRecordID());
                if slot >= 0 {
                    let legacyLight: Int32 = stateSys.GetFact(Cb2079Facts.SlotLightPreset(slot));
                    let ch: Int32 = 0;
                    while ch < 4 {
                        let chPreset: Int32 = stateSys.GetSlotLightChannel(slot, ch);
                        let effective: Int32 = chPreset > 0 ? chPreset : legacyLight;
                        if effective > 0 {
                            garageSys.ApplyLightChannelToVehicle(veh, ch, effective);
                        }
                        ch += 1;
                    }
                }
            }
        }
    }
    return ret;
}

@wrapMethod(VehicleObject)
protected cb func OnGameAttached() -> Bool {
    let ret: Bool = wrappedMethod();
    let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(this.GetGame());
    if IsDefined(garageSys) {
        let req: ref<Cb2079VehicleAttachRequest> = new Cb2079VehicleAttachRequest();
        req.vehicle = this;
        req.recordId = this.GetRecordID();
        garageSys.QueueRequest(req);
    }
    return ret;
}
