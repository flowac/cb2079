module Edgerunners2079

public enum Cb2079SlotKind {
    None = 0,
    Loaner = 1,
    Beater = 2,
    Trophy = 3
}

public class Cb2079Facts {
    public static func MaxSlot() -> Int32 { return 127; }
    public static func Initialized() -> CName { return n"cb2079_initialized"; }
    public static func DriftMode() -> CName { return n"cb2079_drift_mode"; }
    public static func BlacklistRank() -> CName { return n"cb2079_blacklist_rank"; }
    public static func BestDriftScore() -> CName { return n"cb2079_best_drift_score"; }
    public static func TotalBusted() -> CName { return n"cb2079_total_busted"; }
    public static func TotalLostCars() -> CName { return n"cb2079_total_lost_cars"; }
    public static func ResprayCdDay() -> CName { return n"cb2079_respray_cd_day"; }
    public static func ResprayCdSec() -> CName { return n"cb2079_respray_cd_sec"; }
    public static func LoanerCdDay() -> CName { return n"cb2079_loaner_cd_day"; }
    public static func LoanerCdSec() -> CName { return n"cb2079_loaner_cd_sec"; }
    public static func BestPursuitBounty() -> CName { return n"cb2079_best_pursuit_bounty"; }
    public static func BestCostToState() -> CName { return n"cb2079_best_cost_to_state"; }
    public static func TotalInfractions() -> CName { return n"cb2079_total_infractions"; }
    public static func TotalRoadblocksBreached() -> CName { return n"cb2079_total_roadblocks_breached"; }
    public static func ChaseCamOn() -> CName { return n"cb2079_chase_cam_on"; }
    public static func UnlimitedNosOff() -> CName { return n"cb2079_unlimited_nos_off"; }
    public static func RequireHoodForEcu() -> CName { return n"cb2079_ecu_require_hood"; }
    public static func MeleeOnlyEnabled() -> CName { return n"cb2079_melee_only"; }
    public static func JudyCallableSeeded() -> CName { return n"cb2079_judy_callable_seeded"; }
    public static func OzobCallableSeeded() -> CName { return n"cb2079_ozob_callable_seeded"; }

    // NCPD Police Violations DB — Lifetime summary facts
    public static func DbPursuitsTotal() -> CName { return n"cb2079_db_pursuits_total"; }
    public static func DbPursuitsEscaped() -> CName { return n"cb2079_db_pursuits_escaped"; }
    public static func DbPursuitsBusted() -> CName { return n"cb2079_db_pursuits_busted"; }
    public static func DbTotalCost() -> CName { return n"cb2079_db_total_cost"; }
    public static func DbTotalBounty() -> CName { return n"cb2079_db_total_bounty"; }
    public static func DbLongestSec() -> CName { return n"cb2079_db_longest_sec"; }
    public static func DbTopSpeedMph() -> CName { return n"cb2079_db_top_speed_mph"; }
    public static func DbPeakHeat() -> CName { return n"cb2079_db_peak_heat"; }
    public static func DbCaseHead() -> CName { return n"cb2079_db_case_head"; }
    public static func DbCaseSeq() -> CName { return n"cb2079_db_case_seq"; }

    // NCPD Police Violations DB — 10 NFS MW violation categories (13 facts)
    public static func DbViolSpeeding() -> CName { return n"cb2079_db_v_speeding"; }
    public static func DbViolExcessSpeed() -> CName { return n"cb2079_db_v_excess_speed"; }
    public static func DbViolReckless() -> CName { return n"cb2079_db_v_reckless"; }
    public static func DbViolProperty() -> CName { return n"cb2079_db_v_property"; }
    public static func DbViolPropertyCost() -> CName { return n"cb2079_db_v_property_cost"; }
    public static func DbViolHitRun() -> CName { return n"cb2079_db_v_hit_run"; }
    public static func DbViolRamNcpd() -> CName { return n"cb2079_db_v_ram_ncpd"; }
    public static func DbViolNcpdDmg() -> CName { return n"cb2079_db_v_ncpd_dmg"; }
    public static func DbViolNcpdDis() -> CName { return n"cb2079_db_v_ncpd_dis"; }
    public static func DbViolRoadblock() -> CName { return n"cb2079_db_v_roadblock"; }
    public static func DbViolSpikesEvaded() -> CName { return n"cb2079_db_v_spikes_evaded"; }
    public static func DbViolSpikesDeflected() -> CName { return n"cb2079_db_v_spikes_deflected"; }
    public static func DbViolSpikesHit() -> CName { return n"cb2079_db_v_spikes_hit"; }

    public static func DbViolFact(code: Int32) -> CName {
        switch code {
            case 0: return Cb2079Facts.DbViolSpeeding();
            case 1: return Cb2079Facts.DbViolExcessSpeed();
            case 2: return Cb2079Facts.DbViolReckless();
            case 3: return Cb2079Facts.DbViolProperty();
            case 4: return Cb2079Facts.DbViolHitRun();
            case 5: return Cb2079Facts.DbViolRamNcpd();
            case 6: return Cb2079Facts.DbViolNcpdDmg();
            case 7: return Cb2079Facts.DbViolNcpdDis();
            case 8: return Cb2079Facts.DbViolRoadblock();
            case 9: return Cb2079Facts.DbViolSpikesEvaded();
            default: return Cb2079Facts.DbViolSpeeding();
        }
    }

    // Rolling 5-case pursuit history ring buffer (ph0..ph4, literal CNames)
    public static func PursuitHistMeta(idx: Int32) -> CName {
        switch idx {
            case 0: return n"cb2079_ph0_meta";
            case 1: return n"cb2079_ph1_meta";
            case 2: return n"cb2079_ph2_meta";
            case 3: return n"cb2079_ph3_meta";
            default: return n"cb2079_ph4_meta";
        }
    }

    public static func PursuitHistDur(idx: Int32) -> CName {
        switch idx {
            case 0: return n"cb2079_ph0_dur";
            case 1: return n"cb2079_ph1_dur";
            case 2: return n"cb2079_ph2_dur";
            case 3: return n"cb2079_ph3_dur";
            default: return n"cb2079_ph4_dur";
        }
    }

    public static func PursuitHistCost(idx: Int32) -> CName {
        switch idx {
            case 0: return n"cb2079_ph0_cost";
            case 1: return n"cb2079_ph1_cost";
            case 2: return n"cb2079_ph2_cost";
            case 3: return n"cb2079_ph3_cost";
            default: return n"cb2079_ph4_cost";
        }
    }

    public static func PursuitHistBounty(idx: Int32) -> CName {
        switch idx {
            case 0: return n"cb2079_ph0_bounty";
            case 1: return n"cb2079_ph1_bounty";
            case 2: return n"cb2079_ph2_bounty";
            case 3: return n"cb2079_ph3_bounty";
            default: return n"cb2079_ph4_bounty";
        }
    }

    public static func PursuitHistInf(idx: Int32) -> CName {
        switch idx {
            case 0: return n"cb2079_ph0_inf";
            case 1: return n"cb2079_ph1_inf";
            case 2: return n"cb2079_ph2_inf";
            case 3: return n"cb2079_ph3_inf";
            default: return n"cb2079_ph4_inf";
        }
    }

    public static func BlacklistDefeatedFact(rank: Int32) -> CName {
        switch rank {
            case 10: return n"cb2079_bl_defeated_10";
            case 9:  return n"cb2079_bl_defeated_09";
            case 8:  return n"cb2079_bl_defeated_08";
            case 7:  return n"cb2079_bl_defeated_07";
            case 6:  return n"cb2079_bl_defeated_06";
            case 5:  return n"cb2079_bl_defeated_05";
            case 4:  return n"cb2079_bl_defeated_04";
            case 3:  return n"cb2079_bl_defeated_03";
            case 2:  return n"cb2079_bl_defeated_02";
            case 1:  return n"cb2079_bl_defeated_01";
            default: return n"cb2079_bl_defeated_10";
        }
    }

    public static func SlotTier(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_tier");
    }

    public static func SlotLost(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_lost");
    }

    public static func SlotImpounded(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_impounded");
    }

    public static func SlotCamber(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_camber");
    }

    public static func SlotCamberDeg(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_camber_deg");
    }

    public static func SlotStance(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_stance");
    }

    public static func SlotBodykit(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_bodykit");
    }

    public static func SlotPaint(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_paint");
    }

    public static func SlotLightPreset(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_light_preset");
    }

    public static func SlotArmor(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_armor");
    }

    public static func SlotEngine(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_engine");
    }

    public static func SlotTrans(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_trans");
    }

    public static func SlotNitrous(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_nitrous");
    }

    public static func SlotSusp(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_susp");
    }

    public static func SlotBrakes(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_brakes");
    }

    public static func SlotLightHead(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_light_head");
    }

    public static func SlotLightBrake(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_light_brake");
    }

    public static func SlotLightInterior(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_light_interior");
    }

    public static func SlotLightUtility(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_light_utility");
    }

    public static func SlotTuneDrift(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_tune_drift");
    }

    public static func SlotTuneNos(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_tune_nos");
    }

    public static func SlotTuneAero(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_tune_aero");
    }

    public static func SlotDecalStock(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_decal_stock");
    }

    public static func SlotDecal(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_decal");
    }

    public static func SlotDecalSize(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_decal_size");
    }

    public static func SlotDecalZone(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_decal_zone");
    }

    public static func SlotDecalU(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_decal_u");
    }

    public static func SlotDecalV(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_decal_v");
    }

    public static func SlotDecalN(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_decal_n");
    }

    public static func SlotDecalRot(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_decal_rot");
    }

    public static func SlotWheelSize(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_wheel_size");
    }

    public static func SlotWheelOffset(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_wheel_offset");
    }

    public static func SlotWheelOffsetMm5(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_woff_mm5");
    }

    public static func SlotRideHeightMm5(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_rheight_mm10");
    }

    public static func SlotSpinnerStyle(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_spinner_style");
    }

    public static func SlotSpinnerSpeedPct(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_spinner_spd");
    }

    public static func SlotTireSidewall(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_tire_sidewall");
    }

    public static func SlotRimStyle(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_rim_style");
    }

    public static func SlotTdbLo(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_tdb_lo");
    }

    public static func SlotTdbHi(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_tdb_hi");
    }

    public static func SlotTdbTop(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_tdb_top");
    }

    public static func SlotRearCamberDeg(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_rcamber_deg");
    }

    public static func SlotRearWheelOffsetMm5(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_rwoff_mm5");
    }

    public static func SlotRearRideHeightMm5(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_rrheight_mm10");
    }

    public static func SlotRearWheelSize(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_rwheel_size");
    }

    public static func SlotRearTireSidewall(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_rtire_sidewall");
    }

    public static func SlotRearRimStyle(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_rrim_style");
    }

    public static func SlotRearSpinnerStyle(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_rspinner_style");
    }

    public static func SlotRearSpinnerSpeedPct(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_rspinner_spd");
    }

    public static func SlotAxlesUnlinked(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_axles_unlink");
    }

    public static func SlotFrontSplitter(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_fsplitter");
    }

    public static func SlotRearSpoiler(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_rspoiler");
    }

    public static func SlotFrontSplitterWelded(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_fsplit_weld");
    }

    public static func SlotFrontSplitterXmas(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_fsplit_xmas");
    }

    public static func SlotRearSpoilerWelded(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_rspoil_weld");
    }

    public static func SlotRearSpoilerXmas(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_rspoil_xmas");
    }

    public static func SlotDoubleWingStyle(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_dwing_style");
    }

    public static func SlotDoubleWingHeightCm(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_dwing_hcm");
    }

    public static func SlotEvenMoreFestive(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_even_festive");
    }

    public static func SlotHorn(slot: Int32) -> CName {
        return StringToName("cb2079_s" + IntToString(slot) + "_horn");
    }

    public static func IsCooldownActive(gi: GameInstance, dayFact: CName, secFact: CName) -> Bool {
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(gi);
        let expDay: Int32 = qs.GetFact(dayFact);
        let expSec: Int32 = qs.GetFact(secFact);
        if expDay <= 0 && expSec <= 0 {
            return false;
        }
        let now: GameTime = GameInstance.GetTimeSystem(gi).GetGameTime();
        let nowDay: Int32 = GameTime.Days(now);
        let nowSec: Int32 = GameTime.Hours(now) * 3600 + GameTime.Minutes(now) * 60 + GameTime.Seconds(now);
        return nowDay < expDay || (nowDay == expDay && nowSec < expSec);
    }

    public static func SetCooldownSeconds(gi: GameInstance, dayFact: CName, secFact: CName, durationSeconds: Int32) -> Void {
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(gi);
        let now: GameTime = GameInstance.GetTimeSystem(gi).GetGameTime();
        let nowDay: Int32 = GameTime.Days(now);
        let nowSec: Int32 = GameTime.Hours(now) * 3600 + GameTime.Minutes(now) * 60 + GameTime.Seconds(now);
        let totalSec: Int32 = nowSec + durationSeconds;
        let extraDays: Int32 = totalSec / 86400;
        let remSec: Int32 = totalSec - (extraDays * 86400);
        qs.SetFact(dayFact, nowDay + extraDays);
        qs.SetFact(secFact, remSec);
    }
}

public class Cb2079QuestExemptions {
    public static func IsNonModdableSpecialVehicle(recordID: TweakDBID) -> Bool {
        return recordID == t"Vehicle.v_militech_basilisk"
            || recordID == t"Vehicle.v_delamain_taxi";
    }

    public static func IsStoryProtectedOwnedVehicle(recordID: TweakDBID) -> Bool {
        return recordID == t"Vehicle.v_sport2_porsche_911turbo_player"
            || recordID == t"Vehicle.v_sport2_porsche_911turbo_cabrio_player"
            || recordID == t"Vehicle.v_standard2_villefort_cortes_delamain_player"
            || recordID == t"Vehicle.v_sportbike3_brennan_apollo_nomad_player"
            || recordID == t"Vehicle.v_sportbike2_arch_jackie_player"
            || recordID == t"Vehicle.v_sportbike2_arch_jackie_tuned_player";
    }

    // Legacy union for non-modding loss/pursuit/race protection only.
    public static func IsExemptVehicle(recordID: TweakDBID) -> Bool {
        return Cb2079QuestExemptions.IsNonModdableSpecialVehicle(recordID)
            || Cb2079QuestExemptions.IsStoryProtectedOwnedVehicle(recordID);
    }

    public static func IsHeroLoreModdableVehicle(recordID: TweakDBID) -> Bool {
        if recordID == t"Vehicle.v_standard3_thorton_mackinaw_nomad_panam"
            || recordID == t"Vehicle.panam_vehicle"
            || recordID == t"Vehicle.q103_panam_vehicle"
            || recordID == t"Vehicle.q114_panam_vehicle"
            || recordID == t"Vehicle.v_standard25_villefort_columbus_judy_van"
            || recordID == t"Vehicle.judy_van"
            || recordID == t"Vehicle.sq030_judy_van"
            || recordID == t"Vehicle.q105_judy_van"
            // Callable hero vehicles inherit quest-era templates but are player-owned and moddable.
            || recordID == t"Vehicle.cb2079_judy_van_player"
            || recordID == t"Vehicle.cb2079_ozob_van_player"
            || recordID == t"Vehicle.cb2079_panam_warhorse_player" {
            return true;
        }
        return false;
    }

    public static func IsNonModdableSpecialVehicleObject(veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(veh) {
            return true;
        }
        let recId: TweakDBID = veh.GetRecordID();
        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        let bypassQuestFlag: Bool = Cb2079QuestExemptions.IsHeroLoreModdableVehicle(recId)
            || Cb2079QuestExemptions.IsStoryProtectedOwnedVehicle(recId)
            || veh.IsPlayerVehicle()
            || (IsDefined(ps) && ps.GetIsPlayerVehicle());
        if !bypassQuestFlag && IsDefined(ps) && ps.IsMarkedAsQuest() {
            return true;
        }
        if Cb2079QuestExemptions.IsNonModdableSpecialVehicle(recId) {
            return true;
        }
        return false;
    }

    public static func IsExemptVehicleObject(veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(veh) {
            return true;
        }
        let recId: TweakDBID = veh.GetRecordID();
        if Cb2079QuestExemptions.IsHeroLoreModdableVehicle(recId) {
            return false;
        }
        if Cb2079QuestExemptions.IsExemptVehicle(recId) {
            return true;
        }
        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        if IsDefined(ps) && ps.IsMarkedAsQuest() {
            return true;
        }
        return false;
    }

    public static func IsExemptSiblingModNpc(recId: TweakDBID) -> Bool {
        // Explicit compile-time TDBIDs for sibling Edgerunners 2076 & 2078 NPCs (release-build safe)
        if recId == t"Character.Edgerunners2076_David"
            || recId == t"Character.Edgerunners2076_Falco"
            || recId == t"Character.Edgerunners2076_Faraday"
            || recId == t"Character.Edgerunners2076_H10BoxingBot"
            || recId == t"Character.Edgerunners2076_Kiwi"
            || recId == t"Character.Edgerunners2076_Lucy"
            || recId == t"Character.Edgerunners2076_LucyNetWatch_Handgun"
            || recId == t"Character.Edgerunners2076_LucyNetWatch_Rifle"
            || recId == t"Character.Edgerunners2076_Maine"
            || recId == t"Character.Edgerunners2076_MaineMaxTac_GunnerMb"
            || recId == t"Character.Edgerunners2076_MaineMaxTac_MeleeMa"
            || recId == t"Character.Edgerunners2076_MaineMaxTac_RifleMa"
            || recId == t"Character.Edgerunners2076_MaineMaxTac_RifleWa"
            || recId == t"Character.Edgerunners2076_MaineMaxTac_ShotgunMa"
            || recId == t"Character.Edgerunners2076_MaineMaxTac_SniperWa"
            || recId == t"Character.Edgerunners2076_MaxTac_Gunner"
            || recId == t"Character.Edgerunners2076_MaxTac_Melee"
            || recId == t"Character.Edgerunners2076_MaxTac_Rifle"
            || recId == t"Character.Edgerunners2076_MaxTac_Sniper"
            || recId == t"Character.Edgerunners2076_MikoshiHeavy_HMG"
            || recId == t"Character.Edgerunners2076_MikoshiHeavy_Terminator"
            || recId == t"Character.Edgerunners2076_MikoshiMech_Minotaur"
            || recId == t"Character.Edgerunners2076_MikoshiNetrunner_Ma"
            || recId == t"Character.Edgerunners2076_MikoshiNetrunner_Wa"
            || recId == t"Character.Edgerunners2076_MikoshiNinja_Katana"
            || recId == t"Character.Edgerunners2076_MikoshiNinja_Mantis"
            || recId == t"Character.Edgerunners2076_Mitch"
            || recId == t"Character.Edgerunners2076_NetWatch_Handgun"
            || recId == t"Character.Edgerunners2076_NetWatch_Netrunner"
            || recId == t"Character.Edgerunners2076_NetWatch_Rifle"
            || recId == t"Character.Edgerunners2076_NetWatch_Shotgun"
            || recId == t"Character.Edgerunners2076_Ozob"
            || recId == t"Character.Edgerunners2076_Panam"
            || recId == t"Character.Edgerunners2076_Rebecca"
            || recId == t"Character.Edgerunners2076_Rogue"
            || recId == t"Character.Edgerunners2076_TraumaGuard"
            || recId == t"Character.Edgerunners2076_TraumaMedic"
            || recId == t"Character.Edgerunners2076_Weyland"
            || recId == t"Character.Edgerunners2076_Wraith_Rifle"
            || recId == t"Character.Edgerunners2076_Wraith_SMG"
            || recId == t"Character.Edgerunners2078_Arasaka_Elite"
            || recId == t"Character.Edgerunners2078_Arasaka_Guard"
            || recId == t"Character.Edgerunners2078_FlatheadProxy"
            || recId == t"Character.Edgerunners2078_Hanako"
            || recId == t"Character.Edgerunners2078_Judy"
            || recId == t"Character.Edgerunners2078_Kiwi"
            || recId == t"Character.Edgerunners2078_Lucy"
            || recId == t"Character.Edgerunners2078_Maelstrom_Grunt_MA"
            || recId == t"Character.Edgerunners2078_Maelstrom_Grunt_WA"
            || recId == t"Character.Edgerunners2078_Meredith"
            || recId == t"Character.Edgerunners2078_Militech_Escort"
            || recId == t"Character.Edgerunners2078_Rebecca"
            || recId == t"Character.Edgerunners2078_Royce"
            || recId == t"Character.Edgerunners2078_Takemura"
            || recId == t"Character.Edgerunners2078_Warmup_Grunt_MA"
            || recId == t"Character.Edgerunners2078_Warmup_Grunt_WA"
            || recId == t"Character.Edgerunners2078_WeakKing"
            || recId == t"Character.Edgerunners2078_Yorinobu" {
            return true;
        }
        return false;
    }

    public static func IsExemptNpc(npc: ref<NPCPuppet>) -> Bool {
        if !IsDefined(npc) {
            return true;
        }
        if npc.IsVendor() || npc.IsPaperdoll() || npc.IsCrowd() || npc.IsBoss() {
            return true;
        }
        if npc.IsQuest() {
            return true;
        }
        if Cb2079QuestExemptions.IsExemptSiblingModNpc(npc.GetRecordID()) {
            return true;
        }
        return false;
    }

    public static func GetSceneTier(player: ref<PlayerPuppet>) -> Int32 {
        if !IsDefined(player) {
            return 1;
        }
        let psmBB: ref<IBlackboard> = player.GetPlayerStateMachineBlackboard();
        if !IsDefined(psmBB) {
            return 1;
        }
        return psmBB.GetInt(GetAllBlackboardDefs().PlayerStateMachine.SceneTier);
    }

    public static func IsExemptSceneForCombat(gi: GameInstance, player: ref<PlayerPuppet>) -> Bool {
        if !IsDefined(player) {
            return true;
        }
        let tier: Int32 = Cb2079QuestExemptions.GetSceneTier(player);
        if tier >= 3 {
            return true;
        }
        let bdSys: ref<BraindanceSystem> = GameInstance.GetScriptableSystemsContainer(gi).Get(n"BraindanceSystem") as BraindanceSystem;
        if IsDefined(bdSys) && bdSys.GetIsInBraindance() {
            return true;
        }
        if StatusEffectSystem.ObjectHasStatusEffect(player, t"GameplayRestriction.CyberspacePresence") {
            return true;
        }
        return false;
    }

    public static func IsExemptSceneForDrivingPenalty(gi: GameInstance, player: ref<PlayerPuppet>) -> Bool {
        if !IsDefined(player) {
            return true;
        }
        // Allow SceneTier 1 (gameplay) & SceneTier 2 (holo calls / casual banter), block scripted cutscenes (tier >= 3)
        let tier: Int32 = Cb2079QuestExemptions.GetSceneTier(player);
        if tier >= 3 {
            return true;
        }
        let bdSys: ref<BraindanceSystem> = GameInstance.GetScriptableSystemsContainer(gi).Get(n"BraindanceSystem") as BraindanceSystem;
        if IsDefined(bdSys) && bdSys.GetIsInBraindance() {
            return true;
        }
        let bbSys: ref<BlackboardSystem> = GameInstance.GetBlackboardSystem(gi);
        if IsDefined(bbSys) {
            let uiBB: ref<IBlackboard> = bbSys.Get(GetAllBlackboardDefs().UI_System);
            if IsDefined(uiBB) && uiBB.GetBool(GetAllBlackboardDefs().UI_System.IsInMenu) {
                return true;
            }
        }
        let pmSys: ref<PhotoModeSystem> = GameInstance.GetPhotoModeSystem(gi);
        if IsDefined(pmSys) && pmSys.IsPhotoModeActive() {
            return true;
        }
        return false;
    }

    public static func IsExemptSceneForOnFootEcu(gi: GameInstance, player: ref<PlayerPuppet>) -> Bool {
        if !IsDefined(player) {
            return true;
        }
        // Allow SceneTier 1 (gameplay) & SceneTier 2 (casual walking banter), block cutscenes (tier >= 3)
        let tier: Int32 = Cb2079QuestExemptions.GetSceneTier(player);
        if tier >= 3 {
            return true;
        }
        let bdSys: ref<BraindanceSystem> = GameInstance.GetScriptableSystemsContainer(gi).Get(n"BraindanceSystem") as BraindanceSystem;
        if IsDefined(bdSys) && bdSys.GetIsInBraindance() {
            return true;
        }
        if StatusEffectSystem.ObjectHasStatusEffect(player, t"GameplayRestriction.CyberspacePresence") {
            return true;
        }
        let bbSys: ref<BlackboardSystem> = GameInstance.GetBlackboardSystem(gi);
        if IsDefined(bbSys) {
            let uiBB: ref<IBlackboard> = bbSys.Get(GetAllBlackboardDefs().UI_System);
            if IsDefined(uiBB) && uiBB.GetBool(GetAllBlackboardDefs().UI_System.IsInMenu) {
                return true;
            }
        }
        let pmSys: ref<PhotoModeSystem> = GameInstance.GetPhotoModeSystem(gi);
        if IsDefined(pmSys) && pmSys.IsPhotoModeActive() {
            return true;
        }
        return false;
    }
}

public class Edgerunners2079StateSystem extends ScriptableSystem {
    private let m_stateRevision: Int32;
    private let m_dynSlotNums: array<Uint64>;
    private let m_dynPoolLoaded: Bool;
    // REDscript Bool fields default false; only full fresh init or OnRestored opens allocation.
    private let m_stateRestored: Bool;
    private let m_freshStatePending: Bool;

    public static func Get(gi: GameInstance) -> ref<Edgerunners2079StateSystem> {
        return GameInstance.GetScriptableSystemsContainer(gi).Get(n"Edgerunners2079.Edgerunners2079StateSystem") as Edgerunners2079StateSystem;
    }

    public func GetStateRevision() -> Int32 {
        return this.m_stateRevision;
    }

    public func RefreshDynPoolCache() -> Void {
        ArrayClear(this.m_dynSlotNums);
        let base30: Uint64 = 1073741824ul;
        let ds: Int32 = 17;
        while ds <= Cb2079Facts.MaxSlot() {
            let lo: Int32 = this.GetFact(Cb2079Facts.SlotTdbLo(ds));
            if lo > 0 {
                let hi: Int32 = this.GetFact(Cb2079Facts.SlotTdbHi(ds));
                let top: Int32 = this.GetFact(Cb2079Facts.SlotTdbTop(ds));
                let loU: Uint64 = Cast<Uint64>(lo - 1);
                let hiU: Uint64 = hi > 0 ? Cast<Uint64>(hi - 1) : 0ul;
                let topU: Uint64 = top > 0 ? Cast<Uint64>(top - 1) : 0ul;
                ArrayPush(this.m_dynSlotNums, loU + hiU * base30 + topU * base30 * base30);
            } else {
                ArrayPush(this.m_dynSlotNums, 0ul);
            }
            ds += 1;
        }
        this.m_dynPoolLoaded = true;
    }

    public func OnAttach() -> Void {
        this.m_stateRestored = false;
        this.m_freshStatePending = false;
        let freshInit: Bool = this.EnsureInitialized();
        this.RefreshDynPoolCache();
        // OnAttach can also see Initialized=0 before a restored save's facts arrive.
        // Defer the new-game opening to the main-thread queue; OnRestored cancels it.
        if freshInit {
            this.m_freshStatePending = true;
            let req: ref<Cb2079FinalizeFreshStateRequest> = new Cb2079FinalizeFreshStateRequest();
            this.QueueRequest(req);
        }
    }

    public func OnRestored(saveVersion: Int32, gameVersion: Int32) -> Void {
        this.m_stateRestored = false;
        this.m_freshStatePending = false;
        this.m_stateRevision += 1;
        this.EnsureInitialized();
        this.RefreshDynPoolCache();
        this.m_stateRestored = true;
        this.ReconcileGarageSlots();
        let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(this.GetGameInstance());
        if IsDefined(garageSys) {
            let req: ref<Cb2079ReapplyAttachedVehiclesRequest> = new Cb2079ReapplyAttachedVehiclesRequest();
            garageSys.QueueRequest(req);
        }
    }

    public func OnDetach() -> Void {
        ArrayClear(this.m_dynSlotNums);
        this.m_dynPoolLoaded = false;
        this.m_stateRestored = false;
        this.m_freshStatePending = false;
        // Teardown-safe: never touch PreventionSpawnSystem or VehicleSystem despawners here.
    }

    public func EnsureInitialized() -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(gi);
        let freshInit: Bool = qs.GetFact(Cb2079Facts.Initialized()) <= 0;
        if freshInit {
            qs.SetFact(Cb2079Facts.Initialized(), 1);
            qs.SetFact(Cb2079Facts.BlacklistRank(), 10);
            qs.SetFact(Cb2079Facts.DriftMode(), 0);
            qs.SetFact(n"vvc_visual_customization_for_all_vehicles", 1);
        } else {
            if qs.GetFact(n"vvc_visual_customization_for_all_vehicles") <= 0 {
                qs.SetFact(n"vvc_visual_customization_for_all_vehicles", 1);
            }
        }
        let vs: ref<VehicleSystem> = GameInstance.GetVehicleSystem(gi);
        if IsDefined(vs) {
            vs.EnablePlayerVehicle("Vehicle.cb2079_judy_van_player", true, false);
            vs.EnablePlayerVehicle("Vehicle.cb2079_ozob_van_player", true, false);
            vs.EnablePlayerVehicle("Vehicle.cb2079_panam_warhorse_player", true, false);
        }
        return freshInit;
    }

    private func OnCb2079FinalizeFreshStateRequest(request: ref<Cb2079FinalizeFreshStateRequest>) -> Void {
        if !IsDefined(request) || !this.m_freshStatePending {
            return;
        }
        this.RefreshDynPoolCache();
        this.m_freshStatePending = false;
        this.m_stateRestored = true;
        this.ReconcileGarageSlots();
        let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(this.GetGameInstance());
        if IsDefined(garageSys) {
            let req: ref<Cb2079ReapplyAttachedVehiclesRequest> = new Cb2079ReapplyAttachedVehiclesRequest();
            garageSys.QueueRequest(req);
        }
    }

    public func IsStateRestored() -> Bool {
        return this.m_stateRestored;
    }

    public func GetFact(factName: CName) -> Int32 {
        return GameInstance.GetQuestsSystem(this.GetGameInstance()).GetFact(factName);
    }

    public func SetFact(factName: CName, value: Int32) -> Void {
        GameInstance.GetQuestsSystem(this.GetGameInstance()).SetFact(factName, value);
        this.m_stateRevision += 1;
    }

    public func IsDriftMode() -> Bool {
        return this.GetFact(Cb2079Facts.DriftMode()) > 0;
    }

    public func SetDriftMode(enabled: Bool) -> Void {
        this.SetFact(Cb2079Facts.DriftMode(), enabled ? 1 : 0);
    }

    public func IsChaseCamAutoFollow() -> Bool {
        return this.GetFact(Cb2079Facts.ChaseCamOn()) > 0;
    }

    public func SetChaseCamAutoFollow(enabled: Bool) -> Void {
        this.SetFact(Cb2079Facts.ChaseCamOn(), enabled ? 1 : 0);
    }

    public func IsUnlimitedNosEnabled() -> Bool {
        return this.GetFact(Cb2079Facts.UnlimitedNosOff()) <= 0;
    }

    public func SetUnlimitedNosEnabled(enabled: Bool) -> Void {
        this.SetFact(Cb2079Facts.UnlimitedNosOff(), enabled ? 0 : 1);
    }

    public func IsHoodRequiredForEcu() -> Bool {
        return this.GetFact(Cb2079Facts.RequireHoodForEcu()) > 0;
    }

    public func SetHoodRequiredForEcu(enabled: Bool) -> Void {
        this.SetFact(Cb2079Facts.RequireHoodForEcu(), enabled ? 1 : 0);
    }

    public func IsMeleeOnlyEnabled() -> Bool {
        return this.GetFact(Cb2079Facts.MeleeOnlyEnabled()) > 0;
    }

    public func SetMeleeOnlyEnabled(enabled: Bool) -> Void {
        this.SetFact(Cb2079Facts.MeleeOnlyEnabled(), enabled ? 1 : 0);
    }

    public func IsJudyCallableSeeded() -> Bool {
        return this.GetFact(Cb2079Facts.JudyCallableSeeded()) > 0;
    }

    public func IsOzobCallableSeeded() -> Bool {
        return this.GetFact(Cb2079Facts.OzobCallableSeeded()) > 0;
    }

    // Overflow-safe cumulative fact add (capped at 2,000,000,000)
    public func AddFactClamped(factName: CName, delta: Int32) -> Int32 {
        let cur: Int32 = Max(0, this.GetFact(factName));
        let addVal: Int32 = Max(0, delta);
        let cap: Int32 = 2000000000;
        let next: Int32 = (addVal >= (cap - cur)) ? cap : (cur + addVal);
        this.SetFact(factName, next);
        return next;
    }

    // Signed Int32-safe ph{i}_meta pack/unpack (bit 31 always 0; slots >= 17 remap to 31/UNREG)
    public static func PackCaseMeta(caseSeq: Int32, vehSlot: Int32, peakHeat: Int32, outcome: Int32) -> Int32 {
        let safeSlot: Int32 = (vehSlot >= 0 && vehSlot <= 16) ? vehSlot : 31;
        return (Clamp(caseSeq, 0, 2097151) * 1024)
            + (safeSlot * 32)
            + (Clamp(peakHeat, 0, 7) * 4)
            + Clamp(outcome, 0, 3);
    }

    public static func UnpackCaseOutcome(meta: Int32) -> Int32 {
        if meta <= 0 { return 0; }
        return meta % 4;
    }

    public static func UnpackCaseHeat(meta: Int32) -> Int32 {
        if meta <= 0 { return 0; }
        return (meta / 4) % 8;
    }

    public static func UnpackCaseVehSlot(meta: Int32) -> Int32 {
        if meta <= 0 { return 16; }
        return (meta / 32) % 32;
    }

    public static func UnpackCaseSeq(meta: Int32) -> Int32 {
        if meta <= 0 { return 0; }
        return meta / 1024;
    }

    // NCPD Police Violations DB — Single-source-of-truth Read API
    public func GetDbPursuitsTotal() -> Int32 { return Max(0, this.GetFact(Cb2079Facts.DbPursuitsTotal())); }
    public func GetDbPursuitsEscaped() -> Int32 { return Max(0, this.GetFact(Cb2079Facts.DbPursuitsEscaped())); }
    public func GetDbPursuitsBusted() -> Int32 { return Max(0, this.GetFact(Cb2079Facts.DbPursuitsBusted())); }
    public func GetDbTotalCost() -> Int32 { return Max(0, this.GetFact(Cb2079Facts.DbTotalCost())); }
    public func GetDbTotalBounty() -> Int32 { return Max(0, this.GetFact(Cb2079Facts.DbTotalBounty())); }
    public func GetDbLongestSec() -> Int32 { return Max(0, this.GetFact(Cb2079Facts.DbLongestSec())); }
    public func GetDbTopSpeedMph() -> Int32 { return Max(0, this.GetFact(Cb2079Facts.DbTopSpeedMph())); }
    public func GetDbPeakHeat() -> Int32 { return Max(0, this.GetFact(Cb2079Facts.DbPeakHeat())); }
    public func GetDbSpikesEvaded() -> Int32 { return Max(0, this.GetFact(Cb2079Facts.DbViolSpikesEvaded())); }
    public func GetDbSpikesDeflected() -> Int32 { return Max(0, this.GetFact(Cb2079Facts.DbViolSpikesDeflected())); }
    public func GetDbSpikesHit() -> Int32 { return Max(0, this.GetFact(Cb2079Facts.DbViolSpikesHit())); }

    public func GetViolationLabel(code: Int32) -> String {
        switch code {
            case 0: return "SPEEDING";
            case 1: return "EXCESSIVE SPEEDING";
            case 2: return "RECKLESS / OFF-ROAD";
            case 3: return "PROPERTY DAMAGE";
            case 4: return "HIT & RUN / TRAFFIC";
            case 5: return "RAMMING NCPD";
            case 6: return "NCPD VEH DAMAGED";
            case 7: return "NCPD UNIT DISABLED";
            case 8: return "ROADBLOCK BREACHED";
            case 9: return "SPIKE STRIPS";
            default: return "UNKNOWN";
        }
    }

    public func GetViolationCount(code: Int32) -> Int32 {
        if code < 0 || code > 9 { return 0; }
        return Max(0, this.GetFact(Cb2079Facts.DbViolFact(code)));
    }

    public func GetViolationTotalFine(code: Int32) -> Int32 {
        if code == 3 {
            return Max(0, this.GetFact(Cb2079Facts.DbViolPropertyCost()));
        }
        let count: Int32 = this.GetViolationCount(code);
        if count <= 0 {
            return 0;
        }
        let unitFine: Int32 = 0;
        switch code {
            case 0: unitFine = 500; break;
            case 1: unitFine = 1500; break;
            case 2: unitFine = 1000; break;
            case 4: unitFine = 1250; break;
            case 5: unitFine = 2500; break;
            case 6: unitFine = 1000; break;
            case 7: unitFine = 10000; break;
            case 8: unitFine = 3000; break;
            case 9: unitFine = 2000; break;
            default: unitFine = 0; break;
        }
        if unitFine <= 0 {
            return 0;
        }
        let cap: Int32 = 2000000000;
        if count >= (cap / unitFine) {
            return cap;
        }
        return count * unitFine;
    }

    public func GetWarrantStandingTier() -> Int32 {
        let total: Int32 = this.GetDbPursuitsTotal();
        let bounty: Int32 = this.GetDbTotalBounty();
        let cost: Int32 = this.GetDbTotalCost();
        if total <= 0 && bounty <= 0 && cost <= 0 {
            return 0;
        }
        if bounty >= 250000 || cost >= 100000 {
            return 4;
        }
        if bounty >= 100000 || cost >= 40000 {
            return 3;
        }
        if bounty >= 30000 || cost >= 12000 {
            return 2;
        }
        return 1;
    }

    public func GetWarrantStandingTitle() -> String {
        switch this.GetWarrantStandingTier() {
            case 0: return "CLEAN RECORD";
            case 1: return "PERSON OF INTEREST";
            case 2: return "STREET MENACE";
            case 3: return "HIGH-VALUE TARGET";
            default: return "MOST WANTED #1";
        }
    }

    private func GetPursuitCaseRingIndex(rankIdx: Int32) -> Int32 {
        let head: Int32 = ((this.GetFact(Cb2079Facts.DbCaseHead()) % 5) + 5) % 5;
        return (((head - 1 - rankIdx) % 5) + 5) % 5;
    }

    public func GetPursuitCaseCount() -> Int32 {
        let count: Int32 = 0;
        let r: Int32 = 0;
        while r < 5 {
            if Edgerunners2079StateSystem.UnpackCaseOutcome(this.GetPursuitCaseMeta(r)) > 0 {
                count += 1;
            }
            r += 1;
        }
        return count;
    }

    public func GetPursuitCaseMeta(rankIdx: Int32) -> Int32 {
        if rankIdx < 0 || rankIdx >= 5 { return 0; }
        return this.GetFact(Cb2079Facts.PursuitHistMeta(this.GetPursuitCaseRingIndex(rankIdx)));
    }

    public func GetPursuitCaseDur(rankIdx: Int32) -> Int32 {
        if rankIdx < 0 || rankIdx >= 5 { return 0; }
        return Max(0, this.GetFact(Cb2079Facts.PursuitHistDur(this.GetPursuitCaseRingIndex(rankIdx))));
    }

    public func GetPursuitCaseCost(rankIdx: Int32) -> Int32 {
        if rankIdx < 0 || rankIdx >= 5 { return 0; }
        return Max(0, this.GetFact(Cb2079Facts.PursuitHistCost(this.GetPursuitCaseRingIndex(rankIdx))));
    }

    public func GetPursuitCaseBounty(rankIdx: Int32) -> Int32 {
        if rankIdx < 0 || rankIdx >= 5 { return 0; }
        return Max(0, this.GetFact(Cb2079Facts.PursuitHistBounty(this.GetPursuitCaseRingIndex(rankIdx))));
    }

    public func GetPursuitCaseInf(rankIdx: Int32) -> Int32 {
        if rankIdx < 0 || rankIdx >= 5 { return 0; }
        return Max(0, this.GetFact(Cb2079Facts.PursuitHistInf(this.GetPursuitCaseRingIndex(rankIdx))));
    }

    public func GetShortVehicleLabelForSlot(vehSlot: Int32) -> String {
        switch vehSlot {
            case 0:  return "LOANER";
            case 1:  return "MAIMAI";
            case 2:  return "GALENA";
            case 3:  return "HELLA";
            case 4:  return "HOZUKI";
            case 5:  return "BL#10 ROZAR";
            case 6:  return "BL#9 DAVID";
            case 7:  return "BL#8 OZOB";
            case 8:  return "BL#7 REBECCA";
            case 9:  return "BL#6 LUCY";
            case 10: return "BL#5 KIWI";
            case 11: return "BL#4 FALCO";
            case 12: return "BL#3 MEREDITH";
            case 13: return "BL#2 HANAKO";
            case 14: return "BL#1 YORINOBU";
            case 15: return "JAVELINA";
            case 16: return "JEN ROWLEY";
            default: return "UNREG";
        }
    }

    public func ClearPoliceDbForTest() -> Void {
        this.SetFact(Cb2079Facts.BestPursuitBounty(), 0);
        this.SetFact(Cb2079Facts.BestCostToState(), 0);
        this.SetFact(Cb2079Facts.TotalInfractions(), 0);
        this.SetFact(Cb2079Facts.TotalRoadblocksBreached(), 0);
        this.SetFact(Cb2079Facts.DbPursuitsTotal(), 0);
        this.SetFact(Cb2079Facts.DbPursuitsEscaped(), 0);
        this.SetFact(Cb2079Facts.DbPursuitsBusted(), 0);
        this.SetFact(Cb2079Facts.DbTotalCost(), 0);
        this.SetFact(Cb2079Facts.DbTotalBounty(), 0);
        this.SetFact(Cb2079Facts.DbLongestSec(), 0);
        this.SetFact(Cb2079Facts.DbTopSpeedMph(), 0);
        this.SetFact(Cb2079Facts.DbPeakHeat(), 0);
        this.SetFact(Cb2079Facts.DbCaseHead(), 0);
        this.SetFact(Cb2079Facts.DbCaseSeq(), 0);
        let c: Int32 = 0;
        while c < 10 {
            this.SetFact(Cb2079Facts.DbViolFact(c), 0);
            c += 1;
        }
        this.SetFact(Cb2079Facts.DbViolPropertyCost(), 0);
        this.SetFact(Cb2079Facts.DbViolSpikesDeflected(), 0);
        this.SetFact(Cb2079Facts.DbViolSpikesHit(), 0);
        let i: Int32 = 0;
        while i < 5 {
            this.SetFact(Cb2079Facts.PursuitHistMeta(i), 0);
            this.SetFact(Cb2079Facts.PursuitHistDur(i), 0);
            this.SetFact(Cb2079Facts.PursuitHistCost(i), 0);
            this.SetFact(Cb2079Facts.PursuitHistBounty(i), 0);
            this.SetFact(Cb2079Facts.PursuitHistInf(i), 0);
            i += 1;
        }
    }

    public func GetBlacklistRank() -> Int32 {
        let r: Int32 = this.GetFact(Cb2079Facts.BlacklistRank());
        if r < 0 {
            return 0;
        }
        return r;
    }

    public func GetSlotKind(slot: Int32) -> Cb2079SlotKind {
        if slot == 0 {
            return Cb2079SlotKind.Loaner;
        }
        if slot >= 1 && slot <= 4 {
            return Cb2079SlotKind.Beater;
        }
        if slot >= 5 && slot <= 16 {
            return Cb2079SlotKind.Trophy;
        }
        return Cb2079SlotKind.None;
    }

    public func GetSlotForRecord(recordID: TweakDBID) -> Int32 {
        if Cb2079QuestExemptions.IsNonModdableSpecialVehicle(recordID) {
            return -1;
        }
        // Slot 0: Loaner
        if recordID == t"Vehicle.cb2079_loaner_maimai" { return 0; }
        // Slots 1..4: Vanilla base records
        if recordID == t"Vehicle.v_standard2_makigai_maimai_player" { return 1; }
        if recordID == t"Vehicle.v_standard2_thorton_galena_player" { return 2; }
        if recordID == t"Vehicle.v_standard2_archer_hella_player"   { return 3; }
        if recordID == t"Vehicle.v_standard2_mizutani_hozuki_player" { return 4; }
        // Slots 1..4: Deterministic tier x stance x wheelSize + off-road knobby (_wkn) matrix (permanently in sync with RevokeAllRecordsForSlot)
        let s: Int32 = 1;
        while s <= 4 {
            let t: Int32 = 0;
            while t <= 3 {
                if recordID == TDBID.Create(this.GetRecordStringForSlotAndTier(s, t) + "_wkn") {
                    return s;
                }
                let st: Int32 = 0;
                while st <= 2 {
                    let ws: Int32 = 0;
                    while ws <= 2 {
                        let recStr: String = this.GetRecordStringForSlotTierStanceAndWheelSize(s, t, st, ws);
                        if recordID == TDBID.Create(recStr) {
                            return s;
                        }
                        ws += 1;
                    }
                    st += 1;
                }
                t += 1;
            }
            s += 1;
        }
        // Slots 5..14: Blacklist Trophies (#10 Rozar -> #1 Yorinobu)
        if recordID == t"Vehicle.cb2079_trophy_10_rozar"    { return 5; }
        if recordID == t"Vehicle.cb2079_trophy_09_david"    { return 6; }
        if recordID == t"Vehicle.cb2079_trophy_08_ozob"     { return 7; }
        if recordID == t"Vehicle.cb2079_trophy_07_rebecca"  { return 8; }
        if recordID == t"Vehicle.cb2079_trophy_06_lucy"     { return 9; }
        if recordID == t"Vehicle.cb2079_trophy_05_kiwi"     { return 10; }
        if recordID == t"Vehicle.cb2079_trophy_04_falco"    { return 11; }
        if recordID == t"Vehicle.cb2079_trophy_03_meredith" { return 12; }
        if recordID == t"Vehicle.cb2079_trophy_02_hanako"   { return 13; }
        if recordID == t"Vehicle.cb2079_trophy_01_yorinobu" { return 14; }
        // Slot 15: Pure Vanilla Quadra Type-66 'Javelina' (never duplicated or revoked)
        if recordID == t"Vehicle.v_sport2_quadra_type66_nomad_player" { return 15; }
        // Slot 16: Pure Vanilla Quadra Type-66 'Jen Rowley' (never duplicated or revoked)
        if recordID == t"Vehicle.v_sport2_quadra_type66_player" { return 16; }
        // Dynamic Player Pool Slots 17..127 (lock-free in-memory cache; zero QuestsSystem/StringToName calls on lookup!)
        let num: Uint64 = TDBID.ToNumber(recordID);
        if num != 0ul && this.m_dynPoolLoaded {
            let cnt: Int32 = ArraySize(this.m_dynSlotNums);
            let idx: Int32 = 0;
            while idx < cnt {
                if this.m_dynSlotNums[idx] == num {
                    return 17 + idx;
                }
                idx += 1;
            }
        }
        return -1;
    }

    public func GetOrAllocateSlotForRecord(recordID: TweakDBID, isPlayerCar: Bool) -> Int32 {
        // GarageUI.OpenEcuLaptopForVehicle and the Lua allocation probes both pass through
        // this gate. Fixed-slot lookups also stay closed until fresh init/restore completes.
        if !this.m_stateRestored {
            return -1;
        }
        if !this.m_dynPoolLoaded {
            this.RefreshDynPoolCache();
        }
        let existing: Int32 = this.GetSlotForRecord(recordID);
        if existing >= 0 {
            return existing;
        }
        if !isPlayerCar || Cb2079QuestExemptions.IsNonModdableSpecialVehicle(recordID) {
            return -1;
        }
        let num: Uint64 = TDBID.ToNumber(recordID);
        if num == 0ul {
            return -1;
        }
        let base30: Uint64 = 1073741824ul;
        let wantLo: Int32 = Cast<Int32>(num % base30) + 1;
        let rem1: Uint64 = num / base30;
        let wantHi: Int32 = Cast<Int32>(rem1 % base30) + 1;
        let wantTop: Int32 = Cast<Int32>((rem1 / base30) % 16ul) + 1;
        let ds: Int32 = 17;
        while ds <= Cb2079Facts.MaxSlot() {
            let idx: Int32 = ds - 17;
            if idx < ArraySize(this.m_dynSlotNums) && this.m_dynSlotNums[idx] == 0ul {
                this.SetFact(Cb2079Facts.SlotTdbLo(ds), wantLo);
                this.SetFact(Cb2079Facts.SlotTdbHi(ds), wantHi);
                this.SetFact(Cb2079Facts.SlotTdbTop(ds), wantTop);
                this.m_dynSlotNums[idx] = num;
                return ds;
            }
            ds += 1;
        }
        return -1;
    }

    // Dev-only deterministic staging helper: moves a dynamic record without filling lower slots.
    public func ForceDynamicSlotForRecordForTest(recordID: TweakDBID, slot: Int32) -> Bool {
        if !this.m_stateRestored || slot < 17 || slot > Cb2079Facts.MaxSlot() {
            return false;
        }
        let existing: Int32 = this.GetSlotForRecord(recordID);
        if existing >= 0 && existing < 17 {
            return false;
        }
        let num: Uint64 = TDBID.ToNumber(recordID);
        if num == 0ul {
            return false;
        }
        if !this.m_dynPoolLoaded {
            this.RefreshDynPoolCache();
        }
        let ds: Int32 = 17;
        while ds <= Cb2079Facts.MaxSlot() {
            let clearIdx: Int32 = ds - 17;
            if ds != slot && clearIdx < ArraySize(this.m_dynSlotNums) && this.m_dynSlotNums[clearIdx] == num {
                this.SetFact(Cb2079Facts.SlotTdbLo(ds), 0);
                this.SetFact(Cb2079Facts.SlotTdbHi(ds), 0);
                this.SetFact(Cb2079Facts.SlotTdbTop(ds), 0);
                this.m_dynSlotNums[clearIdx] = 0ul;
            }
            ds += 1;
        }
        let base30: Uint64 = 1073741824ul;
        let wantLo: Int32 = Cast<Int32>(num % base30) + 1;
        let rem1: Uint64 = num / base30;
        let wantHi: Int32 = Cast<Int32>(rem1 % base30) + 1;
        let wantTop: Int32 = Cast<Int32>((rem1 / base30) % 16ul) + 1;
        this.SetFact(Cb2079Facts.SlotTdbLo(slot), wantLo);
        this.SetFact(Cb2079Facts.SlotTdbHi(slot), wantHi);
        this.SetFact(Cb2079Facts.SlotTdbTop(slot), wantTop);
        let targetIdx: Int32 = slot - 17;
        if targetIdx >= ArraySize(this.m_dynSlotNums) {
            return false;
        }
        this.m_dynSlotNums[targetIdx] = num;
        return this.GetSlotForRecord(recordID) == slot;
    }

    public func GetRecordStringForSlotAndTier(slot: Int32, tier: Int32) -> String {
        let clampedTier: Int32 = Clamp(tier, 0, 3);
        switch slot {
            case 0: return "Vehicle.cb2079_loaner_maimai";
            case 1: return "Vehicle.cb2079_maimai_t" + IntToString(clampedTier);
            case 2: return "Vehicle.cb2079_galena_t" + IntToString(clampedTier);
            case 3: return "Vehicle.cb2079_hella_t" + IntToString(clampedTier);
            case 4: return "Vehicle.cb2079_hozuki_t" + IntToString(clampedTier);
            case 5: return "Vehicle.cb2079_trophy_10_rozar";
            case 6: return "Vehicle.cb2079_trophy_09_david";
            case 7: return "Vehicle.cb2079_trophy_08_ozob";
            case 8: return "Vehicle.cb2079_trophy_07_rebecca";
            case 9: return "Vehicle.cb2079_trophy_06_lucy";
            case 10: return "Vehicle.cb2079_trophy_05_kiwi";
            case 11: return "Vehicle.cb2079_trophy_04_falco";
            case 12: return "Vehicle.cb2079_trophy_03_meredith";
            case 13: return "Vehicle.cb2079_trophy_02_hanako";
            case 14: return "Vehicle.cb2079_trophy_01_yorinobu";
            case 15: return "Vehicle.v_sport2_quadra_type66_nomad_player";
            case 16: return "Vehicle.v_sport2_quadra_type66_player";
            default: return "";
        }
    }

    public func GetRecordStringForSlotTierAndStance(slot: Int32, tier: Int32, stance: Int32) -> String {
        let baseRec: String = this.GetRecordStringForSlotAndTier(slot, tier);
        if slot >= 1 && slot <= 4 && NotEquals(baseRec, "") {
            let clampedStance: Int32 = Clamp(stance, 0, 2);
            if clampedStance == 1 {
                return baseRec + "_slammed";
            }
            if clampedStance == 2 {
                return baseRec + "_lifted";
            }
        }
        return baseRec;
    }

    public func GetRecordStringForSlotTierStanceAndWheelSize(slot: Int32, tier: Int32, stance: Int32, wheelSize: Int32) -> String {
        let baseRec: String = this.GetRecordStringForSlotTierAndStance(slot, tier, stance);
        if slot >= 1 && slot <= 4 && NotEquals(baseRec, "") {
            let clampedWs: Int32 = Clamp(wheelSize, 0, 4);
            if clampedWs == 1 || clampedWs == 3 {
                return baseRec + "_wsm";
            }
            if clampedWs == 2 || clampedWs == 4 {
                return baseRec + "_wlg";
            }
        }
        return baseRec;
    }

    public func GetRecordStringForSlotConfig(slot: Int32, tier: Int32, stance: Int32, wheelSize: Int32, tireSidewall: Int32) -> String {
        // Orthogonal: rim size and ride-height stance are NEVER clobbered by tire sidewall choice
        return this.GetRecordStringForSlotTierStanceAndWheelSize(slot, tier, stance, wheelSize);
    }

    // Returns spawned physics radius class: 0=Stock(1.00x), 1=Small/UltraThin(0.88x), 2=Large/Thick(1.10x), 3=Knobby(1.24x)
    public func GetPhysicsRadiusClassFromRecord(recordID: TweakDBID) -> Int32 {
        let s: Int32 = 1;
        while s <= 4 {
            let t: Int32 = 0;
            while t <= 3 {
                if recordID == TDBID.Create(this.GetRecordStringForSlotAndTier(s, t) + "_wkn") {
                    return 3;
                }
                let st: Int32 = 0;
                while st <= 2 {
                    if recordID == TDBID.Create(this.GetRecordStringForSlotTierStanceAndWheelSize(s, t, st, 1)) {
                        return 1;
                    }
                    if recordID == TDBID.Create(this.GetRecordStringForSlotTierStanceAndWheelSize(s, t, st, 2)) {
                        return 2;
                    }
                    st += 1;
                }
                t += 1;
            }
            s += 1;
        }
        return 0;
    }

    public func GetWheelSizeFromRecord(recordID: TweakDBID) -> Int32 {
        let rc: Int32 = this.GetPhysicsRadiusClassFromRecord(recordID);
        if rc == 1 || rc == 2 {
            return rc;
        }
        return 0;
    }

    public func GetVanillaBaseRecordString(slot: Int32) -> String {
        switch slot {
            case 1: return "Vehicle.v_standard2_makigai_maimai_player";
            case 2: return "Vehicle.v_standard2_thorton_galena_player";
            case 3: return "Vehicle.v_standard2_archer_hella_player";
            case 4: return "Vehicle.v_standard2_mizutani_hozuki_player";
            case 15: return "Vehicle.v_sport2_quadra_type66_nomad_player";
            case 16: return "Vehicle.v_sport2_quadra_type66_player";
            default: return "";
        }
    }

    public func GetSlotDisplayName(slot: Int32) -> String {
        switch slot {
            case 0: return "Loaner MaiMai Beater";
            case 1: return "Makigai MaiMai P126";
            case 2: return "Thorton Galena G240";
            case 3: return "Archer Hella EC-D";
            case 4: return "Mizutani Hozuki";
            case 5: return "#10 Rozar's Type-66";
            case 6: return "#9 David's Shion";
            case 7: return "#8 Ozob's Alvarado";
            case 8: return "#7 Rebecca's Hoon";
            case 9: return "#6 Lucy's Semimaru";
            case 10: return "#5 Kiwi's Stealth Shion";
            case 11: return "#4 Falco's 640 TS";
            case 12: return "#3 Meredith's Sport R-7";
            case 13: return "#2 Hanako's Caliburn";
            case 14: return "#1 Yorinobu's Outlaw";
            case 15: return "Quadra Type-66 'Javelina'";
            case 16: return "Quadra Type-66 'Jen Rowley'";
            default: return "Unknown Slot";
        }
    }

    public func IsSlotLostOrImpounded(slot: Int32) -> Bool {
        // Permanent car loss canceled: player-owned vehicles use non-lethal HP clamp instead
        return false;
    }

    public func ResetSlotCustomFacts(slot: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() {
            return;
        }
        this.SetFact(Cb2079Facts.SlotTier(slot), 0);
        this.SetFact(Cb2079Facts.SlotCamber(slot), 0);
        this.SetFact(Cb2079Facts.SlotCamberDeg(slot), 0);
        this.SetFact(Cb2079Facts.SlotRearCamberDeg(slot), 0);
        this.SetFact(Cb2079Facts.SlotStance(slot), 0);
        this.SetFact(Cb2079Facts.SlotBodykit(slot), 0);
        this.SetFact(Cb2079Facts.SlotFrontSplitter(slot), 0);
        this.SetFact(Cb2079Facts.SlotRearSpoiler(slot), 0);
        this.SetFact(Cb2079Facts.SlotFrontSplitterWelded(slot), 0);
        this.SetFact(Cb2079Facts.SlotFrontSplitterXmas(slot), 0);
        this.SetFact(Cb2079Facts.SlotRearSpoilerWelded(slot), 0);
        this.SetFact(Cb2079Facts.SlotRearSpoilerXmas(slot), 0);
        this.SetFact(Cb2079Facts.SlotDoubleWingStyle(slot), 0);
        this.SetFact(Cb2079Facts.SlotDoubleWingHeightCm(slot), 0);
        this.SetFact(Cb2079Facts.SlotEvenMoreFestive(slot), 0);
        this.SetFact(Cb2079Facts.SlotPaint(slot), 0);
        this.SetFact(Cb2079Facts.SlotLightPreset(slot), 0);
        this.SetFact(Cb2079Facts.SlotLightHead(slot), 0);
        this.SetFact(Cb2079Facts.SlotLightBrake(slot), 0);
        this.SetFact(Cb2079Facts.SlotLightInterior(slot), 0);
        this.SetFact(Cb2079Facts.SlotLightUtility(slot), 0);
        this.SetFact(Cb2079Facts.SlotArmor(slot), 0);
        this.SetFact(Cb2079Facts.SlotEngine(slot), 0);
        this.SetFact(Cb2079Facts.SlotTrans(slot), 0);
        this.SetFact(Cb2079Facts.SlotNitrous(slot), 0);
        this.SetFact(Cb2079Facts.SlotSusp(slot), 0);
        this.SetFact(Cb2079Facts.SlotBrakes(slot), 0);
        this.SetFact(Cb2079Facts.SlotTuneDrift(slot), 0);
        this.SetFact(Cb2079Facts.SlotTuneNos(slot), 0);
        this.SetFact(Cb2079Facts.SlotTuneAero(slot), 0);
        this.SetFact(Cb2079Facts.SlotDecalStock(slot), 0);
        this.SetFact(Cb2079Facts.SlotDecal(slot), 0);
        this.SetFact(Cb2079Facts.SlotDecalSize(slot), 0);
        this.SetFact(Cb2079Facts.SlotDecalZone(slot), 0);
        this.SetFact(Cb2079Facts.SlotDecalU(slot), 0);
        this.SetFact(Cb2079Facts.SlotDecalV(slot), 0);
        this.SetFact(Cb2079Facts.SlotDecalN(slot), 0);
        this.SetFact(Cb2079Facts.SlotDecalRot(slot), 0);
        this.SetFact(Cb2079Facts.SlotWheelSize(slot), 0);
        this.SetFact(Cb2079Facts.SlotRearWheelSize(slot), 0);
        this.SetFact(Cb2079Facts.SlotWheelOffset(slot), 0);
        this.SetFact(Cb2079Facts.SlotWheelOffsetMm5(slot), 0);
        this.SetFact(Cb2079Facts.SlotRearWheelOffsetMm5(slot), 0);
        this.SetFact(Cb2079Facts.SlotRideHeightMm5(slot), 0);
        this.SetFact(Cb2079Facts.SlotRearRideHeightMm5(slot), 0);
        this.SetFact(Cb2079Facts.SlotAxlesUnlinked(slot), 0);
        this.SetFact(Cb2079Facts.SlotSpinnerStyle(slot), 0);
        this.SetFact(Cb2079Facts.SlotRearSpinnerStyle(slot), 0);
        this.SetFact(Cb2079Facts.SlotSpinnerSpeedPct(slot), 0);
        this.SetFact(Cb2079Facts.SlotRearSpinnerSpeedPct(slot), 0);
        this.SetFact(Cb2079Facts.SlotTireSidewall(slot), 0);
        this.SetFact(Cb2079Facts.SlotRearTireSidewall(slot), 0);
        this.SetFact(Cb2079Facts.SlotRimStyle(slot), 0);
        this.SetFact(Cb2079Facts.SlotRearRimStyle(slot), 0);
        this.SetFact(Cb2079Facts.SlotHorn(slot), 0);
    }

    public func RevokeAllRecordsForSlot(slot: Int32) -> Void {
        // Slots 15+ (Javelina, Jen Rowley, & dynamic player pool 17..127) are pure vanilla — never revoke or mutate vanilla ownership!
        if slot >= 15 {
            return;
        }
        let gi: GameInstance = this.GetGameInstance();
        let vs: ref<VehicleSystem> = GameInstance.GetVehicleSystem(gi);
        if !IsDefined(vs) {
            return;
        }
        let vanillaBase: String = this.GetVanillaBaseRecordString(slot);
        if NotEquals(vanillaBase, "") {
            vs.UnregisterPlayerVehicle(GarageVehicleID.Resolve(vanillaBase));
            vs.EnablePlayerVehicle(vanillaBase, false, true);
        }
        if slot >= 1 && slot <= 4 {
            let t: Int32 = 0;
            while t <= 3 {
                let wknRec: String = this.GetRecordStringForSlotAndTier(slot, t) + "_wkn";
                vs.UnregisterPlayerVehicle(GarageVehicleID.Resolve(wknRec));
                vs.EnablePlayerVehicle(wknRec, false, true);
                let st: Int32 = 0;
                while st <= 2 {
                    let ws: Int32 = 0;
                    while ws <= 2 {
                        let recStr: String = this.GetRecordStringForSlotTierStanceAndWheelSize(slot, t, st, ws);
                        vs.UnregisterPlayerVehicle(GarageVehicleID.Resolve(recStr));
                        vs.EnablePlayerVehicle(recStr, false, true);
                        ws += 1;
                    }
                    st += 1;
                }
                t += 1;
            }
        } else {
            let singleRec: String = this.GetRecordStringForSlotAndTier(slot, 0);
            if NotEquals(singleRec, "") {
                vs.UnregisterPlayerVehicle(GarageVehicleID.Resolve(singleRec));
                vs.EnablePlayerVehicle(singleRec, false, true);
            }
        }
    }

    public func ReconcileGarageSlots() -> Void {
        // Clear any stale legacy SlotLost/SlotImpounded facts from older saves (perm loss canceled)
        let slot: Int32 = 0;
        while slot <= 16 {
            if this.GetFact(Cb2079Facts.SlotLost(slot)) > 0 {
                this.SetFact(Cb2079Facts.SlotLost(slot), 0);
            }
            if this.GetFact(Cb2079Facts.SlotImpounded(slot)) > 0 {
                this.SetFact(Cb2079Facts.SlotImpounded(slot), 0);
            }
            slot += 1;
        }
        let vs: ref<VehicleSystem> = GameInstance.GetVehicleSystem(this.GetGameInstance());
        if IsDefined(vs) {
            vs.EnablePlayerVehicle("Vehicle.cb2079_judy_van_player", true, false);
            vs.EnablePlayerVehicle("Vehicle.cb2079_ozob_van_player", true, false);
            vs.EnablePlayerVehicle("Vehicle.cb2079_panam_warhorse_player", true, false);
        }
        this.ApplyJudyCallableDefaultTune();
        this.ApplyOzobCallableDefaultTune();
    }

    private func ApplyJudyCallableDefaultTune() -> Void {
        if !this.m_stateRestored {
            return;
        }
        if this.GetFact(Cb2079Facts.JudyCallableSeeded()) > 0 {
            return;
        }
        let slot: Int32 = this.GetOrAllocateSlotForRecord(TDBID.Create("Vehicle.cb2079_judy_van_player"), true);
        if slot < 17 || slot > Cb2079Facts.MaxSlot() {
            return;
        }
        // One-time silent default seed via pure StateSystem facts (zero HUD banners; stance untouched).
        this.SetSlotAxlesUnlinked(slot, false);
        this.SetSlotRimStyle(slot, 8);
        this.SetSlotRearRimStyle(slot, 8);
        this.SetSlotTireSidewall(slot, 1);
        this.SetSlotRearTireSidewall(slot, 1);
        this.SetSlotWheelSize(slot, 1);
        this.SetSlotRearWheelSize(slot, 1);
        this.SetSlotSpinnerStyle(slot, 2);
        this.SetSlotRearSpinnerStyle(slot, 2);
        this.SetSlotCamberDeg(slot, -30);
        this.SetSlotRearCamberDeg(slot, -30);
        this.SetSlotRideHeightMm5(slot, -5);
        this.SetSlotRearRideHeightMm5(slot, -5);
        this.SetFact(Cb2079Facts.JudyCallableSeeded(), 1);
    }

    private func ApplyOzobCallableDefaultTune() -> Void {
        if !this.m_stateRestored {
            return;
        }
        if this.GetFact(Cb2079Facts.OzobCallableSeeded()) > 0 {
            return;
        }
        let slot: Int32 = this.GetOrAllocateSlotForRecord(TDBID.Create("Vehicle.cb2079_ozob_van_player"), true);
        if slot < 17 || slot > Cb2079Facts.MaxSlot() {
            return;
        }
        // One-time silent default seed via pure StateSystem facts (zero HUD banners; stance, camber and spinner untouched).
        this.SetSlotAxlesUnlinked(slot, false);
        this.SetSlotWheelSize(slot, 1);
        this.SetSlotRearWheelSize(slot, 1);
        this.SetSlotRimStyle(slot, 2);
        this.SetSlotRearRimStyle(slot, 2);
        this.SetSlotTireSidewall(slot, 3);
        this.SetSlotRearTireSidewall(slot, 3);
        this.SetSlotRideHeightMm5(slot, 20);
        this.SetSlotRearRideHeightMm5(slot, 20);
        this.SetFact(Cb2079Facts.OzobCallableSeeded(), 1);
    }

    public func CountActiveOwnedSlots() -> Int32 {
        let gi: GameInstance = this.GetGameInstance();
        let vs: ref<VehicleSystem> = GameInstance.GetVehicleSystem(gi);
        if !IsDefined(vs) {
            return 0;
        }
        let unlocked: array<PlayerVehicle>;
        vs.GetPlayerUnlockedVehicles(unlocked);
        let seenSlots: array<Int32>;
        let i: Int32 = 0;
        while i < ArraySize(unlocked) {
            let s: Int32 = this.GetSlotForRecord(unlocked[i].recordID);
            if s >= 0 && !this.IsSlotLostOrImpounded(s) {
                if !ArrayContains(seenSlots, s) {
                    ArrayPush(seenSlots, s);
                }
            }
            i += 1;
        }
        return ArraySize(seenSlots);
    }

    public func GetPlayerMoney() -> Int32 {
        let gi: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        if !IsDefined(player) {
            return 0;
        }
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(gi);
        return ts.GetItemQuantity(player, MarketSystem.Money());
    }

    public func TrySpendMoney(amount: Int32) -> Bool {
        if amount <= 0 {
            return true;
        }
        let gi: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        if !IsDefined(player) {
            return false;
        }
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(gi);
        let bal: Int32 = ts.GetItemQuantity(player, MarketSystem.Money());
        if bal < amount {
            return false;
        }
        ts.RemoveItem(player, MarketSystem.Money(), amount);
        return true;
    }

    public func AwardMoney(amount: Int32) -> Void {
        if amount <= 0 {
            return;
        }
        let gi: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        if !IsDefined(player) {
            return;
        }
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(gi);
        ts.GiveItem(player, MarketSystem.Money(), amount);
    }

    // Thin CET 1.39 Lua-callable instance wrappers (no module-scoped enums or static-on-instance calls)
    public func IsPlayerCombatExempt() -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        return Cb2079QuestExemptions.IsExemptSceneForCombat(gi, GetPlayer(gi));
    }

    public func IsPlayerDrivingPenaltyExempt() -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        return Cb2079QuestExemptions.IsExemptSceneForDrivingPenalty(gi, GetPlayer(gi));
    }

    public func GetPlayerSceneTier() -> Int32 {
        return Cb2079QuestExemptions.GetSceneTier(GetPlayer(this.GetGameInstance()));
    }

    public func IsVehicleRecordExempt(recordID: TweakDBID) -> Bool {
        return Cb2079QuestExemptions.IsNonModdableSpecialVehicle(recordID);
    }

    public func IsNonModdableSpecialVehicle(recordID: TweakDBID) -> Bool {
        return Cb2079QuestExemptions.IsNonModdableSpecialVehicle(recordID);
    }

    public func IsNonModdableSpecialVehicleObject(veh: ref<VehicleObject>) -> Bool {
        return Cb2079QuestExemptions.IsNonModdableSpecialVehicleObject(veh);
    }

    public func IsExemptVehicleObject(veh: ref<VehicleObject>) -> Bool {
        return Cb2079QuestExemptions.IsExemptVehicleObject(veh);
    }

    public func IsHeroLoreModdableVehicle(recordID: TweakDBID) -> Bool {
        return Cb2079QuestExemptions.IsHeroLoreModdableVehicle(recordID);
    }

    public func GetSlotKindId(slot: Int32) -> Int32 {
        if slot == 0 { return 1; }
        if slot >= 1 && slot <= 4 { return 2; }
        if slot >= 5 && slot <= 16 { return 3; }
        return 0;
    }

    public func IsSlotLost(slot: Int32) -> Bool {
        if slot < 0 || slot > 16 { return false; }
        return this.GetFact(Cb2079Facts.SlotLost(slot)) > 0;
    }

    public func IsSlotImpounded(slot: Int32) -> Bool {
        if slot < 0 || slot > 16 { return false; }
        return this.GetFact(Cb2079Facts.SlotImpounded(slot)) > 0;
    }

    public func GetSlotTier(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        return this.GetFact(Cb2079Facts.SlotTier(slot));
    }

    // Signed camber in degrees (-30..+30 deg), stored biased (+31 -> 1..61) with legacy 0..3 fallback
    public func GetSlotCamber(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        let rawDeg: Int32 = this.GetFact(Cb2079Facts.SlotCamberDeg(slot));
        if rawDeg >= 1 && rawDeg <= 61 {
            return Clamp(rawDeg - 31, -30, 30);
        }
        let legacy: Int32 = this.GetFact(Cb2079Facts.SlotCamber(slot));
        if legacy == 1 { return -3; }
        if legacy == 2 { return -6; }
        if legacy == 3 { return -10; }
        return 0;
    }

    public func SetSlotCamberDeg(slot: Int32, deg: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        let clamped: Int32 = Clamp(deg, -30, 30);
        this.SetFact(Cb2079Facts.SlotCamberDeg(slot), clamped + 31);
        this.SetFact(Cb2079Facts.SlotCamber(slot), 0);
    }

    public func GetSlotAxlesUnlinked(slot: Int32) -> Bool {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return false; }
        return this.GetFact(Cb2079Facts.SlotAxlesUnlinked(slot)) != 0;
    }

    public func SetSlotAxlesUnlinked(slot: Int32, unlinked: Bool) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        if unlinked && !this.GetSlotAxlesUnlinked(slot) {
            // Seed ALL 8 rear channels from front on initial unlink so car doesn't jump
            this.SetSlotRearCamberDeg(slot, this.GetSlotCamber(slot));
            this.SetSlotRearWheelOffset(slot, this.GetSlotWheelOffset(slot));
            this.SetSlotRearRideHeightMm5(slot, this.GetSlotRideHeightMm5(slot));
            this.SetSlotRearWheelSize(slot, this.GetSlotWheelSize(slot));
            this.SetSlotRearTireSidewall(slot, this.GetSlotTireSidewall(slot));
            this.SetSlotRearRimStyle(slot, this.GetSlotRimStyle(slot));
            this.SetSlotRearSpinnerStyle(slot, this.GetSlotSpinnerStyle(slot));
            this.SetSlotRearSpinnerSpeedPct(slot, this.GetSlotSpinnerSpeedPct(slot));
        }
        this.SetFact(Cb2079Facts.SlotAxlesUnlinked(slot), unlinked ? 1 : 0);
    }

    public func GetSlotRearCamber(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        if !this.GetSlotAxlesUnlinked(slot) { return this.GetSlotCamber(slot); }
        let rawDeg: Int32 = this.GetFact(Cb2079Facts.SlotRearCamberDeg(slot));
        if rawDeg >= 1 && rawDeg <= 61 {
            return Clamp(rawDeg - 31, -30, 30);
        }
        return this.GetSlotCamber(slot);
    }

    public func SetSlotRearCamberDeg(slot: Int32, deg: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotRearCamberDeg(slot), Clamp(deg, -30, 30) + 31);
    }

    public func GetSlotRearWheelOffset(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        if !this.GetSlotAxlesUnlinked(slot) { return this.GetSlotWheelOffset(slot); }
        let raw: Int32 = this.GetFact(Cb2079Facts.SlotRearWheelOffsetMm5(slot));
        if raw >= 1 && raw <= 51 {
            return Clamp(raw - 11, -10, 40);
        }
        return this.GetSlotWheelOffset(slot);
    }

    public func SetSlotRearWheelOffset(slot: Int32, offsetStep: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotRearWheelOffsetMm5(slot), Clamp(offsetStep, -10, 40) + 11);
    }

    public func GetSlotRearRideHeightMm5(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        if !this.GetSlotAxlesUnlinked(slot) { return this.GetSlotRideHeightMm5(slot); }
        let raw: Int32 = this.GetFact(Cb2079Facts.SlotRearRideHeightMm5(slot));
        if raw >= 1 && raw <= 76 {
            return Clamp(raw - 26, -25, 50);
        }
        return this.GetSlotRideHeightMm5(slot);
    }

    public func SetSlotRearRideHeightMm5(slot: Int32, step10mm: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotRearRideHeightMm5(slot), Clamp(step10mm, -25, 50) + 26);
    }

    public func GetSlotFrontSplitter(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        return Clamp(this.GetFact(Cb2079Facts.SlotFrontSplitter(slot)), 0, 7);
    }

    public func SetSlotFrontSplitter(slot: Int32, idx: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotFrontSplitter(slot), Clamp(idx, 0, 7));
    }

    public func GetSlotRearSpoiler(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        return Clamp(this.GetFact(Cb2079Facts.SlotRearSpoiler(slot)), 0, 9);
    }

    public func SetSlotRearSpoiler(slot: Int32, idx: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotRearSpoiler(slot), Clamp(idx, 0, 9));
    }

    public func GetSlotFrontSplitterWelded(slot: Int32) -> Bool {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return false; }
        return this.GetFact(Cb2079Facts.SlotFrontSplitterWelded(slot)) != 0;
    }

    public func SetSlotFrontSplitterWelded(slot: Int32, enabled: Bool) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotFrontSplitterWelded(slot), enabled ? 1 : 0);
    }

    public func GetSlotFrontSplitterXmas(slot: Int32) -> Bool {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return false; }
        return this.GetFact(Cb2079Facts.SlotFrontSplitterXmas(slot)) != 0;
    }

    public func SetSlotFrontSplitterXmas(slot: Int32, enabled: Bool) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotFrontSplitterXmas(slot), enabled ? 1 : 0);
    }

    public func GetSlotRearSpoilerWelded(slot: Int32) -> Bool {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return false; }
        return this.GetFact(Cb2079Facts.SlotRearSpoilerWelded(slot)) != 0;
    }

    public func SetSlotRearSpoilerWelded(slot: Int32, enabled: Bool) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotRearSpoilerWelded(slot), enabled ? 1 : 0);
    }

    public func GetSlotRearSpoilerXmas(slot: Int32) -> Bool {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return false; }
        return this.GetFact(Cb2079Facts.SlotRearSpoilerXmas(slot)) != 0;
    }

    public func SetSlotRearSpoilerXmas(slot: Int32, enabled: Bool) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotRearSpoilerXmas(slot), enabled ? 1 : 0);
    }

    public func GetSlotDoubleWingStyle(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        return Clamp(this.GetFact(Cb2079Facts.SlotDoubleWingStyle(slot)), 0, 5);
    }

    public func SetSlotDoubleWingStyle(slot: Int32, style: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotDoubleWingStyle(slot), Clamp(style, 0, 5));
    }

    public func GetSlotDoubleWingHeightCm(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 45; }
        let raw: Int32 = this.GetFact(Cb2079Facts.SlotDoubleWingHeightCm(slot));
        if raw <= 0 {
            return 45;
        }
        return Clamp(raw, 20, 100);
    }

    public func SetSlotDoubleWingHeightCm(slot: Int32, heightCm: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotDoubleWingHeightCm(slot), Clamp(heightCm, 20, 100));
    }

    public func GetSlotEvenMoreFestive(slot: Int32) -> Bool {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return false; }
        return this.GetFact(Cb2079Facts.SlotEvenMoreFestive(slot)) != 0;
    }

    public func SetSlotEvenMoreFestive(slot: Int32, enabled: Bool) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotEvenMoreFestive(slot), enabled ? 1 : 0);
    }

    public func GetSlotStance(slot: Int32) -> Int32 {
        if slot < 1 || slot > 4 { return 0; }
        return Clamp(this.GetFact(Cb2079Facts.SlotStance(slot)), 0, 2);
    }

    public func GetSlotBodykit(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        return this.GetFact(Cb2079Facts.SlotBodykit(slot));
    }

    public func GetSlotPaint(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        return this.GetFact(Cb2079Facts.SlotPaint(slot));
    }

    public func GetSlotLightPreset(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        return this.GetFact(Cb2079Facts.SlotLightPreset(slot));
    }

    public func GetSlotArmor(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        return this.GetFact(Cb2079Facts.SlotArmor(slot));
    }

    public func IsResprayCooldownActive() -> Bool {
        return Cb2079Facts.IsCooldownActive(this.GetGameInstance(), Cb2079Facts.ResprayCdDay(), Cb2079Facts.ResprayCdSec());
    }

    public func GetActivePlayerVehicleSlot() -> Int32 {
        let player: ref<PlayerPuppet> = GetPlayer(this.GetGameInstance());
        if !IsDefined(player) {
            return -1;
        }
        let veh: ref<VehicleObject> = player.GetMountedVehicle();
        if !IsDefined(veh) {
            return -1;
        }
        return this.GetSlotForRecord(veh.GetRecordID());
    }

    // Modular performance part getters/setters (catId: 0=Engine, 1=Trans, 2=Nitrous, 3=Susp, 4=Brakes, 5=Armor)
    public func GetSlotModularPart(slot: Int32, catId: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        switch catId {
            case 0: return Clamp(this.GetFact(Cb2079Facts.SlotEngine(slot)), 0, 3);
            case 1: return Clamp(this.GetFact(Cb2079Facts.SlotTrans(slot)), 0, 3);
            case 2: return Clamp(this.GetFact(Cb2079Facts.SlotNitrous(slot)), 0, 3);
            case 3: return Clamp(this.GetFact(Cb2079Facts.SlotSusp(slot)), 0, 3);
            case 4: return Clamp(this.GetFact(Cb2079Facts.SlotBrakes(slot)), 0, 3);
            case 5: return Clamp(this.GetFact(Cb2079Facts.SlotArmor(slot)), 0, 3);
            default: return 0;
        }
    }

    public func SetSlotModularPart(slot: Int32, catId: Int32, level: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        let lv: Int32 = Clamp(level, 0, 3);
        switch catId {
            case 0: this.SetFact(Cb2079Facts.SlotEngine(slot), lv); break;
            case 1: this.SetFact(Cb2079Facts.SlotTrans(slot), lv); break;
            case 2: this.SetFact(Cb2079Facts.SlotNitrous(slot), lv); break;
            case 3: this.SetFact(Cb2079Facts.SlotSusp(slot), lv); break;
            case 4: this.SetFact(Cb2079Facts.SlotBrakes(slot), lv); break;
            case 5: this.SetFact(Cb2079Facts.SlotArmor(slot), lv); break;
            default: break;
        }
    }

    // Independent light-channel getters/setters (channelId: 0=Head, 1=Brake, 2=Interior, 3=Utility)
    public func GetSlotLightChannel(slot: Int32, channelId: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        switch channelId {
            case 0: return Clamp(this.GetFact(Cb2079Facts.SlotLightHead(slot)), 0, 6);
            case 1: return Clamp(this.GetFact(Cb2079Facts.SlotLightBrake(slot)), 0, 6);
            case 2: return Clamp(this.GetFact(Cb2079Facts.SlotLightInterior(slot)), 0, 6);
            case 3: return Clamp(this.GetFact(Cb2079Facts.SlotLightUtility(slot)), 0, 6);
            default: return 0;
        }
    }

    public func SetSlotLightChannel(slot: Int32, channelId: Int32, preset: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        let p: Int32 = Clamp(preset, 0, 6);
        switch channelId {
            case 0: this.SetFact(Cb2079Facts.SlotLightHead(slot), p); break;
            case 1: this.SetFact(Cb2079Facts.SlotLightBrake(slot), p); break;
            case 2: this.SetFact(Cb2079Facts.SlotLightInterior(slot), p); break;
            case 3: this.SetFact(Cb2079Facts.SlotLightUtility(slot), p); break;
            default: break;
        }
    }

    // Per-slot ECU Handling Tuning sliders (sliderId: 0=Drift Balance, 1=Deprecated no-op, 2=Aero Downforce; range -5..+5, 0=neutral stock)
    public func GetSlotHandlingSlider(slot: Int32, sliderId: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        switch sliderId {
            case 0: return Clamp(this.GetFact(Cb2079Facts.SlotTuneDrift(slot)), -5, 5);
            case 1: return 0;
            case 2: return Clamp(this.GetFact(Cb2079Facts.SlotTuneAero(slot)), -5, 5);
            default: return 0;
        }
    }

    public func SetSlotHandlingSlider(slot: Int32, sliderId: Int32, val: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        let clamped: Int32 = Clamp(val, -5, 5);
        switch sliderId {
            case 0: this.SetFact(Cb2079Facts.SlotTuneDrift(slot), clamped); break;
            case 1: break;
            case 2: this.SetFact(Cb2079Facts.SlotTuneAero(slot), clamped); break;
            default: break;
        }
    }

    public func AdjustSlotHandlingSlider(slot: Int32, sliderId: Int32, delta: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() || sliderId < 0 || sliderId > 2 || sliderId == 1 { return 0; }
        let nextVal: Int32 = Clamp(this.GetSlotHandlingSlider(slot, sliderId) + delta, -5, 5);
        this.SetSlotHandlingSlider(slot, sliderId, nextVal);
        return nextVal;
    }

    public func ResetSlotHandlingSliders(slot: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotTuneDrift(slot), 0);
        this.SetFact(Cb2079Facts.SlotTuneNos(slot), 0);
        this.SetFact(Cb2079Facts.SlotTuneAero(slot), 0);
    }

    // Per-slot Wheel Size (0=STOCK 1.00x, 1=SMALL 0.85x, 2=BIG 1.10x, 3=TINY 0.65x, 4=XL 1.25x; ALL player slots 0..127)
    public func GetSlotWheelSize(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        return Clamp(this.GetFact(Cb2079Facts.SlotWheelSize(slot)), 0, 4);
    }

    public func SetSlotWheelSize(slot: Int32, wheelSize: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotWheelSize(slot), Clamp(wheelSize, 0, 4));
    }

    // Per-slot Wheel Offset (-10..+40 at 5mm/step -> -50..+200mm; biased +11 -> 1..51; ALL slots 0..127)
    public func GetSlotWheelOffset(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        let raw: Int32 = this.GetFact(Cb2079Facts.SlotWheelOffsetMm5(slot));
        if raw >= 1 && raw <= 51 {
            return Clamp(raw - 11, -10, 40);
        }
        let legacy: Int32 = this.GetFact(Cb2079Facts.SlotWheelOffset(slot));
        if legacy != 0 {
            return Clamp(legacy * 2, -10, 40);
        }
        return 0;
    }

    public func SetSlotWheelOffset(slot: Int32, offsetStep: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        let clamped: Int32 = Clamp(offsetStep, -10, 40);
        this.SetFact(Cb2079Facts.SlotWheelOffsetMm5(slot), clamped + 11);
        this.SetFact(Cb2079Facts.SlotWheelOffset(slot), 0);
    }

    // Per-slot Live Ride Height (-25..+50 at 10mm/step -> -250..+500mm; biased +26 -> 1..76; ALL slots 0..127)
    public func GetSlotRideHeightMm5(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        let raw: Int32 = this.GetFact(Cb2079Facts.SlotRideHeightMm5(slot));
        if raw >= 1 && raw <= 76 {
            return Clamp(raw - 26, -25, 50);
        }
        return 0;
    }

    public func SetSlotRideHeightMm5(slot: Int32, step10mm: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        let clamped: Int32 = Clamp(step10mm, -25, 50);
        this.SetFact(Cb2079Facts.SlotRideHeightMm5(slot), clamped + 26);
    }

    // Per-slot Independent Spinner Overlay (ALL slots 0..127: 0=OFF, 1=DUB CHROME, 2=CYBER TRI-BLADE, 3=LEXANI FIRESTAR, 4=DAVIN REVOLUTION, 5=DUB CHOPPER, 6=DUB BELLAGIO)
    public func GetSlotSpinnerStyle(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        return Clamp(this.GetFact(Cb2079Facts.SlotSpinnerStyle(slot)), 0, 6);
    }

    public func SetSlotSpinnerStyle(slot: Int32, style: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotSpinnerStyle(slot), Clamp(style, 0, 6));
    }

    // Per-slot Spinner Speed % (-300..+300%, default +100%, stored biased +301 -> 1..601; 0=unset -> +100)
    public func GetSlotSpinnerSpeedPct(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 100; }
        let raw: Int32 = this.GetFact(Cb2079Facts.SlotSpinnerSpeedPct(slot));
        if raw >= 1 && raw <= 601 {
            return Clamp(raw - 301, -300, 300);
        }
        return 100;
    }

    public func SetSlotSpinnerSpeedPct(slot: Int32, pct: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        let clamped: Int32 = Clamp(pct, -300, 300);
        this.SetFact(Cb2079Facts.SlotSpinnerSpeedPct(slot), clamped + 301);
    }

    // Per-slot Tire Sidewall (ALL slots 0..127: 0=NORMAL, 1=ULTRA THIN, 2=THICK, 3=OFF-ROAD KNOBBIES)
    public func GetSlotTireSidewall(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        return Clamp(this.GetFact(Cb2079Facts.SlotTireSidewall(slot)), 0, 3);
    }

    public func SetSlotTireSidewall(slot: Int32, sidewall: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotTireSidewall(slot), Clamp(sidewall, 0, 3));
    }

    // Per-slot Orthogonal Wheel Style (ALL slots 0..127: 0=STOCK, 1=TE37, 2=MESH, 3=TUNER10, 4=TURBOFAN, 5=DUB, 6=CYBER, 7=PAINTED STEELIE, 8=RAW STEELIE)
    public func GetSlotRimStyle(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        return Clamp(this.GetFact(Cb2079Facts.SlotRimStyle(slot)), 0, 8);
    }

    public func SetSlotRimStyle(slot: Int32, rimStyle: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotRimStyle(slot), Clamp(rimStyle, 0, 8));
    }

    // Per-slot Custom Horn (ALL slots 0..127: 0=unset/car-default, 1=STOCK, 2=DIXIE, 3=CLOWN, 4=AIR HORN)
    public func GetSlotHorn(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        return Clamp(this.GetFact(Cb2079Facts.SlotHorn(slot)), 0, 4);
    }

    public func SetSlotHorn(slot: Int32, horn: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotHorn(slot), Clamp(horn, 0, 4));
    }

    // Per-slot Rear Axle Wheel/Tire/Rim/Spinner Facts (biased storage -> legacy saves cleanly fall back to front until edited)
    public func GetSlotRearWheelSize(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        if !this.GetSlotAxlesUnlinked(slot) { return this.GetSlotWheelSize(slot); }
        let raw: Int32 = this.GetFact(Cb2079Facts.SlotRearWheelSize(slot));
        if raw >= 1 && raw <= 5 { return Clamp(raw - 1, 0, 4); }
        return this.GetSlotWheelSize(slot);
    }

    public func SetSlotRearWheelSize(slot: Int32, wheelSize: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotRearWheelSize(slot), Clamp(wheelSize, 0, 4) + 1);
    }

    public func GetSlotRearTireSidewall(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        if !this.GetSlotAxlesUnlinked(slot) { return this.GetSlotTireSidewall(slot); }
        let raw: Int32 = this.GetFact(Cb2079Facts.SlotRearTireSidewall(slot));
        if raw >= 1 && raw <= 4 { return Clamp(raw - 1, 0, 3); }
        return this.GetSlotTireSidewall(slot);
    }

    public func SetSlotRearTireSidewall(slot: Int32, sidewall: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotRearTireSidewall(slot), Clamp(sidewall, 0, 3) + 1);
    }

    public func GetSlotRearRimStyle(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        if !this.GetSlotAxlesUnlinked(slot) { return this.GetSlotRimStyle(slot); }
        let raw: Int32 = this.GetFact(Cb2079Facts.SlotRearRimStyle(slot));
        if raw >= 1 && raw <= 9 { return Clamp(raw - 1, 0, 8); }
        return this.GetSlotRimStyle(slot);
    }

    public func SetSlotRearRimStyle(slot: Int32, rimStyle: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotRearRimStyle(slot), Clamp(rimStyle, 0, 8) + 1);
    }

    public func GetSlotRearSpinnerStyle(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 0; }
        if !this.GetSlotAxlesUnlinked(slot) { return this.GetSlotSpinnerStyle(slot); }
        let raw: Int32 = this.GetFact(Cb2079Facts.SlotRearSpinnerStyle(slot));
        if raw >= 1 && raw <= 7 { return Clamp(raw - 1, 0, 6); }
        return this.GetSlotSpinnerStyle(slot);
    }

    public func SetSlotRearSpinnerStyle(slot: Int32, style: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotRearSpinnerStyle(slot), Clamp(style, 0, 6) + 1);
    }

    public func GetSlotRearSpinnerSpeedPct(slot: Int32) -> Int32 {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return 100; }
        if !this.GetSlotAxlesUnlinked(slot) { return this.GetSlotSpinnerSpeedPct(slot); }
        let raw: Int32 = this.GetFact(Cb2079Facts.SlotRearSpinnerSpeedPct(slot));
        if raw >= 1 && raw <= 601 { return Clamp(raw - 301, -300, 300); }
        return this.GetSlotSpinnerSpeedPct(slot);
    }

    public func SetSlotRearSpinnerSpeedPct(slot: Int32, pct: Int32) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotRearSpinnerSpeedPct(slot), Clamp(pct, -300, 300) + 301);
    }

    public func HasAnySlotWheelCustom(slot: Int32) -> Bool {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return false; }
        return this.GetSlotWheelSize(slot) > 0 || this.GetSlotRearWheelSize(slot) > 0
            || this.GetSlotTireSidewall(slot) > 0 || this.GetSlotRearTireSidewall(slot) > 0
            || this.GetSlotRimStyle(slot) > 0 || this.GetSlotRearRimStyle(slot) > 0
            || this.GetSlotSpinnerStyle(slot) > 0 || this.GetSlotRearSpinnerStyle(slot) > 0;
    }

    // Per-slot Decals (Stock decals toggle works on all slots 0..127; custom plates on Beaters 1..4)
    public func GetSlotStockDecalsEnabled(slot: Int32) -> Bool {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return true; }
        return this.GetFact(Cb2079Facts.SlotDecalStock(slot)) == 0;
    }

    public func SetSlotStockDecalsEnabled(slot: Int32, enabled: Bool) -> Void {
        if slot < 0 || slot > Cb2079Facts.MaxSlot() { return; }
        this.SetFact(Cb2079Facts.SlotDecalStock(slot), enabled ? 0 : 1);
    }

    public func GetSlotDecalStyle(slot: Int32) -> Int32 {
        if slot < 1 || slot > 4 { return 0; }
        return Clamp(this.GetFact(Cb2079Facts.SlotDecal(slot)), 0, 4);
    }

    public func GetSlotDecalSize(slot: Int32) -> Int32 {
        if slot < 1 || slot > 4 { return 0; }
        return Clamp(this.GetFact(Cb2079Facts.SlotDecalSize(slot)), 0, 2);
    }

    public func GetSlotDecalZone(slot: Int32) -> Int32 {
        if slot < 1 || slot > 4 { return 0; }
        return Clamp(this.GetFact(Cb2079Facts.SlotDecalZone(slot)), 0, 3);
    }

    public func GetSlotDecalU(slot: Int32) -> Int32 {
        if slot < 1 || slot > 4 { return 0; }
        return Clamp(this.GetFact(Cb2079Facts.SlotDecalU(slot)), -8, 8);
    }

    public func GetSlotDecalV(slot: Int32) -> Int32 {
        if slot < 1 || slot > 4 { return 0; }
        return Clamp(this.GetFact(Cb2079Facts.SlotDecalV(slot)), -8, 8);
    }

    public func GetSlotDecalN(slot: Int32) -> Int32 {
        if slot < 1 || slot > 4 { return 0; }
        return Clamp(this.GetFact(Cb2079Facts.SlotDecalN(slot)), -2, 4);
    }

    public func GetSlotDecalRot(slot: Int32) -> Int32 {
        if slot < 1 || slot > 4 { return 0; }
        return Clamp(this.GetFact(Cb2079Facts.SlotDecalRot(slot)), -12, 12);
    }

    public func ResetSlotDecalTransform(slot: Int32) -> Void {
        if slot < 1 || slot > 4 { return; }
        this.SetFact(Cb2079Facts.SlotDecalU(slot), 0);
        this.SetFact(Cb2079Facts.SlotDecalV(slot), 0);
        this.SetFact(Cb2079Facts.SlotDecalN(slot), 0);
        this.SetFact(Cb2079Facts.SlotDecalRot(slot), 0);
    }

    // Derive beater chassis tier (0..3) from sum of the 6 modular levels (0..18)
    public func ComputeDerivedBeaterTier(slot: Int32) -> Int32 {
        if slot < 1 || slot > 4 { return 0; }
        let total: Int32 = this.GetSlotModularPart(slot, 0)
            + this.GetSlotModularPart(slot, 1)
            + this.GetSlotModularPart(slot, 2)
            + this.GetSlotModularPart(slot, 3)
            + this.GetSlotModularPart(slot, 4)
            + this.GetSlotModularPart(slot, 5);
        if total >= 13 { return 3; }
        if total >= 8  { return 2; }
        if total >= 3  { return 1; }
        return 0;
    }

    // Live 0..100 rating bars (statId: 0=TopSpeed, 1=Accel, 2=Drift, 3=Armor)
    public func ComputeSlotStatRating(slot: Int32, statId: Int32) -> Int32 {
        let baseSpeed: Int32 = (slot >= 5) ? 62 : (slot == 0 ? 22 : (26 + slot * 4));
        let baseAccel: Int32 = (slot >= 5) ? 60 : (slot == 0 ? 20 : (24 + slot * 4));
        let baseDrift: Int32 = (slot >= 5) ? 58 : (slot == 0 ? 28 : (30 + slot * 3));
        let baseArmor: Int32 = (slot >= 5) ? 48 : (slot == 0 ? 18 : (22 + slot * 3));

        let eng: Int32 = this.GetSlotModularPart(slot, 0);
        let trn: Int32 = this.GetSlotModularPart(slot, 1);
        let nos: Int32 = this.GetSlotModularPart(slot, 2);
        let sus: Int32 = this.GetSlotModularPart(slot, 3);
        let brk: Int32 = this.GetSlotModularPart(slot, 4);
        let arm: Int32 = this.GetSlotModularPart(slot, 5);

        switch statId {
            case 0: return Clamp(baseSpeed + eng * 12 + trn * 6 + nos * 5, 0, 100);
            case 1: return Clamp(baseAccel + eng * 9 + trn * 8 + nos * 7 + brk * 2, 0, 100);
            case 2: return Clamp(baseDrift + trn * 9 + sus * 9 + brk * 5, 0, 100);
            case 3: return Clamp(baseArmor + arm * 18 + brk * 4, 0, 100);
            default: return 0;
        }
    }

    public static func SlotBit(slot: Int32) -> Int32 {
        switch slot {
            case 0: return 1;
            case 1: return 2;
            case 2: return 4;
            case 3: return 8;
            case 4: return 16;
            case 5: return 32;
            case 6: return 64;
            case 7: return 128;
            case 8: return 256;
            case 9: return 512;
            case 10: return 1024;
            case 11: return 2048;
            case 12: return 4096;
            case 13: return 8192;
            case 14: return 16384;
            case 15: return 32768;
            case 16: return 65536;
            default: return 0;
        }
    }

    public func GetUnlockedSlotMask() -> Int32 {
        let gi: GameInstance = this.GetGameInstance();
        let vs: ref<VehicleSystem> = GameInstance.GetVehicleSystem(gi);
        if !IsDefined(vs) {
            return 0;
        }
        let unlocked: array<PlayerVehicle>;
        vs.GetPlayerUnlockedVehicles(unlocked);
        let mask: Int32 = 0;
        let i: Int32 = 0;
        while i < ArraySize(unlocked) {
            let s: Int32 = this.GetSlotForRecord(unlocked[i].recordID);
            if s >= 0 && s <= 16 && !this.IsSlotLostOrImpounded(s) {
                mask = mask | Edgerunners2079StateSystem.SlotBit(s);
            }
            i += 1;
        }
        return mask;
    }

    public func IsSlotUnlockedOwned(slot: Int32) -> Bool {
        if slot < 0 || slot > 16 || this.IsSlotLostOrImpounded(slot) {
            return false;
        }
        return (this.GetUnlockedSlotMask() & Edgerunners2079StateSystem.SlotBit(slot)) != 0;
    }
}
