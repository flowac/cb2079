module Edgerunners2079

public class Edgerunners2079GarageTuningSystem extends ScriptableSystem {
    public static func Get(gi: GameInstance) -> ref<Edgerunners2079GarageTuningSystem> {
        return GameInstance.GetScriptableSystemsContainer(gi).Get(n"Edgerunners2079.Edgerunners2079GarageTuningSystem") as Edgerunners2079GarageTuningSystem;
    }

    public func OnDetach() -> Void {
        // Teardown-safe: no native despawn calls here.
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
        let curTier: Int32 = stateSys.GetFact(Cb2079Facts.SlotTier(slot));
        if curTier >= 3 {
            if IsDefined(hudSys) { hudSys.ShowBanner("ALREADY AT BLACKLIST APEX TIER 3"); }
            return false;
        }
        let cost: Int32 = this.GetUpgradeCostForNextTier(curTier);
        if !stateSys.TrySpendMoney(cost) {
            if IsDefined(hudSys) { hudSys.ShowBanner("NEED " + IntToString(cost) + " E$ FOR TIER " + IntToString(curTier + 1)); }
            return false;
        }

        let nextTier: Int32 = curTier + 1;
        stateSys.SetFact(Cb2079Facts.SlotTier(slot), nextTier);
        if nextTier == 3 {
            stateSys.SetFact(Cb2079Facts.SlotArmor(slot), 3);
        }

        // Clean unmount before revoking old beater chassis, then enable & spawn upgraded tier record
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        if IsDefined(player) && veh.IsPlayerMounted() {
            veh.ForceBrakesUntilStoppedOrFor(1.0);
            let ws: ref<WorkspotGameSystem> = GameInstance.GetWorkspotSystem(gi);
            if IsDefined(ws) {
                let zeroPos: Vector4;
                let identQuat: Quaternion;
                identQuat.r = 1.0;
                ws.UnmountFromVehicle(veh, player, true, zeroPos, identQuat, n"seat_front_left");
            }
        }
        stateSys.RevokeAllRecordsForSlot(slot);
        let nextRec: String = stateSys.GetRecordStringForSlotAndTier(slot, nextTier);
        let vs: ref<VehicleSystem> = GameInstance.GetVehicleSystem(gi);
        if IsDefined(vs) {
            vs.EnablePlayerVehicle(nextRec, true, false);
            vs.SpawnPlayerVehicle(gamedataVehicleType.Car, TDBID.Create(nextRec), false);
        }
        if IsDefined(hudSys) {
            hudSys.ShowBanner("UPGRADED " + stateSys.GetSlotDisplayName(slot) + " TO TIER " + IntToString(nextTier));
        }
        return true;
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

    public func ApplyLightPresetToVehicle(veh: ref<VehicleObject>, preset: Int32) -> Void {
        if !IsDefined(veh) || preset <= 0 {
            return;
        }
        let acc: ref<vehicleController> = veh.GetAccessoryController();
        if !IsDefined(acc) {
            return;
        }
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
        acc.SetLightColor(vehicleELightType.Head, c, 0.1, true);
        acc.SetLightColor(vehicleELightType.Brake, c, 0.1, true);
        acc.SetLightColor(vehicleELightType.Interior, c, 0.1, true);
        acc.SetLightColor(vehicleELightType.Utility, c, 0.1, true);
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
        let nextKit: Int32 = (stateSys.GetFact(Cb2079Facts.SlotBodykit(slot)) + 1) % 4;
        stateSys.SetFact(Cb2079Facts.SlotBodykit(slot), nextKit);
        this.ApplyBodykitToVehicle(veh, slot, nextKit);
        if IsDefined(hudSys) {
            hudSys.ShowBanner("BODYKIT PRESET #" + IntToString(nextKit) + " APPLIED");
        }
        return nextKit;
    }

    public func ApplyBodykitToVehicle(veh: ref<VehicleObject>, slot: Int32, kitIdx: Int32) -> Void {
        if !IsDefined(veh) || kitIdx <= 0 {
            return;
        }
        let appName: CName = n"default";
        if slot == 1 {
            switch kitIdx {
                case 1: appName = n"makigai_maimai__basic_player_01"; break;
                case 2: appName = n"makigai_maimai__basic_tyger_claws_01"; break;
                default: appName = n"makigai_maimai__basic_ncpd_01"; break;
            }
        } else if slot == 2 {
            switch kitIdx {
                case 1: appName = n"thorton_galena__basic_player_01"; break;
                case 2: appName = n"thorton_galena__basic_bobas_01"; break;
                default: appName = n"thorton_galena__basic_gt_01"; break;
            }
        } else if slot == 3 {
            switch kitIdx {
                case 1: appName = n"archer_hella__basic_player_01"; break;
                case 2: appName = n"archer_hella__basic_police_01"; break;
                default: appName = n"archer_hella__basic_combat_cab_01"; break;
            }
        } else if slot == 4 {
            switch kitIdx {
                case 1: appName = n"mizutani_hozuki__basic_sti_01"; break;
                case 2: appName = n"mizutani_hozuki__basic_premium_01"; break;
                default: appName = n"mizutani_hozuki__basic_tyger_claws_01"; break;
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
        if !IsDefined(veh) || paintIdx <= 0 {
            return;
        }
        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        if IsDefined(ps) {
            ps.SetVehicleVisualCustomizationActive(true);
        }
    }

    public func ApplyPersistedSlotCustomizations(veh: ref<VehicleObject>) -> Void {
        if !IsDefined(veh) {
            return;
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
        let lightPreset: Int32 = stateSys.GetFact(Cb2079Facts.SlotLightPreset(slot));
        if lightPreset > 0 {
            this.ApplyLightPresetToVehicle(veh, lightPreset);
        }
        let camberLvl: Int32 = stateSys.GetFact(Cb2079Facts.SlotCamber(slot));
        if camberLvl > 0 {
            this.ApplyCamberToVehicle(veh, camberLvl);
        }
        let kitIdx: Int32 = stateSys.GetFact(Cb2079Facts.SlotBodykit(slot));
        if kitIdx > 0 {
            this.ApplyBodykitToVehicle(veh, slot, kitIdx);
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
                    let lightPreset: Int32 = stateSys.GetFact(Cb2079Facts.SlotLightPreset(slot));
                    if lightPreset > 0 {
                        garageSys.ApplyLightPresetToVehicle(veh, lightPreset);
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
