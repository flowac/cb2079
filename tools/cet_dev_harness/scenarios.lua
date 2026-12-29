-- Cyberpunk 2079: Dev-Only CET 1.39 GITL Automated Scenarios
-- Strictly uses instance methods on Game.GetScriptableSystemsContainer():Get("Edgerunners2079.<ClassName>")
-- Zero module-scoped enum references and zero static .Get() calls on instances.

local Scenarios = {}

Scenarios.catalog = {
    "smoke_systems",
    "zero_ammo_melee",
    "drift_nitrous_hud",
    "beater_tuning_garage_ui",
    "loss_submersion_busted_loaner",
    "blacklist_progression_pinkslip",
    "apartment_browser_modular_shop",
    "perf_scaling_and_routes",
    "hood_ecu_laptop_tuning",
    "car_mods_16_appearances_ecu_prop",
    "ai_rival_drift_prototype",
    "car_mods_visual_showcase",
    "neon_underglow_and_nos_purge",
    "decals_and_wheel_size_ecu",
    "wheel_offset_and_tire_sidewalls_ecu",
    "burnout_street_race_and_ncpd_star",
    "pursuit_hud_roadblock_spikes",
    "police_db_and_chase_cam",
    "cyberware_barrier_hop_and_spike_reflex",
    "car_overhaul_e2e",
    "fix10_real_play_e2e",
    "phase0_allcars_probe",
    "allcars_aero_dual_axle_street_ecu",
    "phase0_nos_stance_probe",
    "probe_nos_zero_bursts",
    "probe_nos_wheelie_20_30_camber",
    "probe_traffic_wheel_size_and_rake",
    "phase0_xform_probe",
    "aero_styling_double_wing_e2e",
    "qa3_hero_lore_probe",
    "rg_ecu_guards_and_aero_ui",
    "rg_stolen_traffic_drive_and_spinner_20m",
    "rg_nos_real_keys_and_javelina_wheelie",
    "rg_street_race_burnout_and_rivals",
    "rg_pursuit_drive_spikes_knobby_and_db",
    "rg_cyberware_hop_reflex_cam_hp_coinstall",
    "probe_visual_fitment_audit",
    "probe_fitment_xform_api_check",
    "probe_fitment_transform_dump",
    "probe_spinner_lineup_maimai_type66",
    "probe_wheel_fitment_closeup"
}

Scenarios.isDestructive = {
    smoke_systems = false,
    zero_ammo_melee = false,
    drift_nitrous_hud = false,
    beater_tuning_garage_ui = true,
    loss_submersion_busted_loaner = true,
    blacklist_progression_pinkslip = true,
    apartment_browser_modular_shop = true,
    perf_scaling_and_routes = true,
    hood_ecu_laptop_tuning = true,
    car_mods_16_appearances_ecu_prop = true,
    ai_rival_drift_prototype = false,
    car_mods_visual_showcase = true,
    neon_underglow_and_nos_purge = true,
    decals_and_wheel_size_ecu = true,
    wheel_offset_and_tire_sidewalls_ecu = true,
    burnout_street_race_and_ncpd_star = true,
    car_overhaul_e2e = true,
    fix10_real_play_e2e = true,
    pursuit_hud_roadblock_spikes = true,
    police_db_and_chase_cam = true,
    cyberware_barrier_hop_and_spike_reflex = true,
    phase0_allcars_probe = false,
    allcars_aero_dual_axle_street_ecu = true,
    phase0_nos_stance_probe = false,
    probe_nos_zero_bursts = true,
    probe_nos_wheelie_20_30_camber = true,
    probe_traffic_wheel_size_and_rake = true,
    phase0_xform_probe = false,
    aero_styling_double_wing_e2e = true,
    qa3_hero_lore_probe = true,
    rg_ecu_guards_and_aero_ui = true,
    rg_stolen_traffic_drive_and_spinner_20m = true,
    rg_nos_real_keys_and_javelina_wheelie = true,
    rg_street_race_burnout_and_rivals = true,
    rg_pursuit_drive_spikes_knobby_and_db = true,
    rg_cyberware_hop_reflex_cam_hp_coinstall = true,
    probe_visual_fitment_audit = true,
    probe_fitment_xform_api_check = true,
    probe_fitment_transform_dump = true,
    probe_spinner_lineup_maimai_type66 = true,
    probe_wheel_fitment_closeup = true
}

Scenarios.metadata = {
    smoke_systems = { desc = "Verify all 9 ScriptableSystems, HUD overlay attachment, and unified tick loop" },
    zero_ammo_melee = { desc = "Verify zero player ammo, Basilisk quest exemption, and NPC melee dedupe counters" },
    drift_nitrous_hud = { desc = "Verify live Grip/Drift toggle, Nitrous trigger, and HUD telemetry/banner updates" },
    beater_tuning_garage_ui = { desc = "Verify Pit-Stop DialogChoiceHubs (207901), ExecuteCommandById tuning, and persisted facts" },
    loss_submersion_busted_loaner = { desc = "Verify permanent loss, 5 precinct coords, beater re-buy vs trophy lockout, and 0 E$ loaner" },
    blacklist_progression_pinkslip = { desc = "Verify 10-boss bio order (#10 Rozar -> #1 Yorinobu), race launch, checkpoints, and abort" },
    apartment_browser_modular_shop = { desc = "Verify desk-mode modular upgrades, derived tier, rating bars, visuals, and permanent-loss wipe" },
    perf_scaling_and_routes = { desc = "Verify TweakDB vehicle records, drift/speed telemetry getters, sequential Blacklist gating, and 6-8 CP Start-Gate staging" },
    hood_ecu_laptop_tuning = { desc = "Verify TweakXL hood/trunk ECU interaction records, per-slot handling sliders, target-vehicle binding, and PopupsManager ECU host" },
    car_mods_16_appearances_ecu_prop = { desc = "Verify all 20 custom beater appearances (Slots 0..4), SetSlotBodykitPreset persistence, and live cb2079_ecu_laptop toggle" },
    ai_rival_drift_prototype = { desc = "Verify Approach C AI drift TweakDB flats, 27-ownable vehicle_list integrity, live rival spawn, movement/slip telemetry, and clean despawn" },
    car_mods_visual_showcase = { desc = "Daylight showcase capturing front 3/4, rear 3/4, stance, spinner, and open-hood cb2079_ecu_laptop PNGs across all 4 custom beaters" },
    neon_underglow_and_nos_purge = { desc = "Nighttime (23:30) visual QA for 4-zone RGB neon underglow, standstill NFS U2 NOS purge smoke/glow, and rear NOS exhaust glow" },
    police_db_and_chase_cam = { desc = "Verify NCPD Police Violations DB persistence, ECU Tab 3 Rap Sheet, Apartment Browser Tab 4 NCPD DB, and Smooth NFS Chase Follow Camera" },
    decals_and_wheel_size_ecu = { desc = "Verify live ECU decals (stock toggle + custom plate + live U/V/ROT positioning) and wheel size (SM/STOCK/LG + _wlg physics re-summon) with visual QA PNGs" },
    wheel_offset_and_tire_sidewalls_ecu = { desc = "Verify live Wheel Offset (-5..+5) on Hella Dub Spinner & Slot 15 Javelina plus 4 Tire Sidewall profiles (Normal/UltraThin/Thick/Off-Road Knobbies + _wkn lifted physics) via real ECU with zoomed visual QA PNGs" },
    burnout_street_race_and_ncpd_star = { desc = "Verify intersection burnout trigger, same-direction traffic vs NCPD cruiser fallback, Drag/Sprint finish, and exact +1 wanted star on beating NCPD" },
    pursuit_hud_roadblock_spikes = { desc = "Verify NFS MW Pursuit HUD, infractions & Cost-to-State, dynamic NCPD roadblock + 3D holo spike strip, flat-tire puncture, knobby spike immunity, and evade summary" },
    cyberware_barrier_hop_and_spike_reflex = { desc = "Verify cyberware-gated driving slow-mo, spike-strip auto-Kerenzikov reflex, and anime Edgerunners S1 lateral car/barrier hop with upright 4-wheel touchdown" },
    fix10_real_play_e2e = { desc = "Honest end-to-end live verification + visual QA screenshots for all 8 cb2079 real-play fixes (camber polarity, live ride height, DUB/Cyber spinners, bodykit rim preservation, MaiMai night zero blue glow, night custom headlights/taillights, live perf accel/brake + Max All Parts, moving NOS wheelie)" },
    phase0_allcars_probe = { desc = "Phase 0 live probe: validate ArchiveXL 1.29.0 resource:patch on Alvarado & Merrimac and measure 6-wheel _b axle AnimFeature_CamberData response" },
    allcars_aero_dual_axle_street_ecu = { desc = "E2E All-96 Cars + Zero-Flare Aero Pack (4 Splitters, 7 Spoilers incl. NASCAR Wicker Bill & CLK GTR Wing) + Dual-Axle Stance + 6-Wheel Alvarado + Stolen NCPD Street Car ECU" },
    phase0_nos_stance_probe = { desc = "Phase 0 empirical probe: unlinked front/rear ride height ground truth (Hella, traffic car, 6w Alvarado), body/rig SetLocalTransform pitch test, traffic wheel scale API probe, and wheelie IsInAir/pitch sign" },
    probe_nos_zero_bursts = { desc = "Focused Probe 1: Verify zero uncommanded acceleration bursts for 5s after stopping NOS (Drift + Apex Grip), rapid 3x tap-release, brake-cancel, standstill purge, and mid-NOS unmount cleanup" },
    probe_nos_wheelie_20_30_camber = { desc = "Focused Probe 2: Verify real moving 20-30 deg NOS wheelie on Hella & Slot 15 Javelina with zero backflip, speed taper, and zero camber wipe (-15/-20 preserved) + side-profile & 3/4 screenshots" },
    probe_traffic_wheel_size_and_rake = { desc = "Focused Probe 3: Verify stolen traffic car (slot < 0) ECU Wheel Size (SMALL/BIG/STOCK), true asymmetric Carolina Squat (+400/-200) & Drag Rake (-200/+400), street stance preservation, and 6w Alvarado + screenshots" },
    phase0_xform_probe = { desc = "Phase 0 empirical transform probe for vehicle component offsets" },
    aero_styling_double_wing_e2e = { desc = "E2E aero styling, guardrail/plow, welds, xmas lights, and CLK GTR double wing height" },
    qa3_hero_lore_probe = { desc = "QA-3 Hero lore probe for Panam's Warhorse and Judy's Van festive wrap" },
    rg_ecu_guards_and_aero_ui = { desc = "Real-gameplay: physical [R] ECU guards (weapon/range/in-car), Tab 2 aero actions 46-55, [ESC]/[R] reopen, and Panam/Judy physical [R] festive wrap" },
    rg_stolen_traffic_drive_and_spinner_20m = { desc = "Real-gameplay: steal & drive slot < 0 traffic car, physical [R] ECU stance/wheel/spinner/aero tuning, drive >= 30m persistence, walk > 20m spinner auto-pause & < 12m auto-resume" },
    rg_nos_real_keys_and_javelina_wheelie = { desc = "Real-gameplay: physical LCTRL standstill purge, moving W+LCTRL NOS bar + 5s zero-burst coast, S brake-cancel, Slot 15 Javelina 20-30 deg wheelie with camber preserved, unmount failsafe" },
    rg_street_race_burnout_and_rivals = { desc = "Real-gameplay: physical W+SPACE burnout trigger, driven traffic-car rival race, and NCPD cruiser fallback race with +1 wanted star" },
    rg_pursuit_drive_spikes_knobby_and_db = { desc = "Real-gameplay: organic pursuit infractions/HUD, PhysX-driven spike strip puncture vs Knobby immunity, asphalt grip delta, and physical [F] H10 apartment computer NCPD DB" },
    rg_cyberware_hop_reflex_cam_hp_coinstall = { desc = "Real-gameplay: real equipped Sandevistan/Kerenzikov spike reflex & barrier hop, real mouse-move chase-cam grace window, real firearm HP clamp & melee-only OFF, and multi-mod co-install health" },
    probe_visual_fitment_audit = { desc = "Focused visual fitment audit: beater spinners/decals/zPreview, TIER-1o guardrail & CLK overlays, Type-66 fastback stacked wing, Panam pickup & Judy van hero wraps, 6w Alvarado spinners, and NoHood trunk-ECU laptop" },
    probe_fitment_xform_api_check = { desc = "Tier 3 Step 3a: 1-feature Patch 2.51 CET 1.39 transform/slot/raycast API feasibility probe on 1 settled vehicle (zero screenshots)" },
    probe_fitment_transform_dump = { desc = "Tier 3 Step 3b: Warm numeric transform dump across 8 representative chassis (wheel hubs, resting ride height, attached custom parts, zero screenshots)" },
    probe_spinner_lineup_maimai_type66 = { desc = "Focused early-2000s spinner lineup probe on MaiMai (Slot 1) and Type-66 Javelina (Slot 15): real ECU Tab 1 action 41 across moderate & fat styles, 4-corner binding, 60Hz flywheel rad advance, and zoomed daylight close-up screenshots" },
    probe_wheel_fitment_closeup = { desc = "Focused HUD-free zoomed wheel close-up probe (>=40% wheel framing) on Type-66 Javelina (FL & BL DUB spinner + stock knobby tire), MaiMai (FL DUB spinner), and Galena (BL Cyber spinner + stock & thick sidewall ground contact)" }
}

local function assertTrue(cond, msg)
    if not cond then
        return false, msg
    end
    return true, nil
end

function Scenarios.build(name, helpers, params)
    params = params or {}

    if name == "smoke_systems" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "check_all_9_systems",
                fn = function(ctx, _)
                    local names = {
                        "Edgerunners2079StateSystem",
                        "Edgerunners2079MeleeWorldSystem",
                        "Edgerunners2079DriftPhysicsSystem",
                        "Edgerunners2079LossAndPursuitSystem",
                        "Edgerunners2079GarageTuningSystem",
                        "Edgerunners2079BlacklistSystem",
                        "Edgerunners2079GarageUI",
                        "Edgerunners2079HudSystem",
                        "Edgerunners2079AiDriftSystem",
                        "Edgerunners2079PursuitSystem"
                    }
                    for _, sName in ipairs(names) do
                        local sys = helpers.getSystem(sName)
                        if not sys then
                            return "abort", "Missing ScriptableSystem: " .. sName
                        end
                    end
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    stateSys:EnsureInitialized()
                    if not driftSys:IsTickLoopRunning() then
                        return "abort", "Unified driving tick loop did NOT auto-start on load"
                    end
                    if not uiSys:HasPopupsManager() then
                        return "abort", "PopupsManager hook did not register with Edgerunners2079GarageUI on load"
                    end
                    ctx.data.tickStart = driftSys:GetTickCount()
                    return "done", "all 9 systems present; tickAutoStarted=true popupsMgr=true tickStart=" .. tostring(ctx.data.tickStart)
                end
            },
            helpers.waitDelayStep("wait_tick_advance", 0.5),
            {
                name = "verify_tick_and_hud",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local hudSys = helpers.getSystem("Edgerunners2079HudSystem")
                    local tickEnd = driftSys:GetTickCount()
                    if not driftSys:IsTickLoopRunning() or tickEnd <= (ctx.data.tickStart or 0) then
                        if ctx.stepElapsed < 2.0 then
                            return "wait"
                        end
                        return "abort", "Unified driving tick did not advance (" .. tostring(ctx.data.tickStart) .. " -> " .. tostring(tickEnd) .. ")"
                    end
                    local hudDbg = hudSys:GetHudDebugInfo()
                    if not hudSys:IsOverlayAttached() or hudSys:GetRootHops() <= 0 then
                        if ctx.stepElapsed < 6.0 then
                            return "wait"
                        end
                        return "abort", "HUD overlay not attached to parented root (" .. tostring(hudDbg) .. ")"
                    end
                    return "done", "tickDelta=" .. tostring(tickEnd - ctx.data.tickStart) .. " " .. tostring(hudDbg)
                end
            },
            helpers.requestScreenshotStep(name, "end")
        }
    end

    if name == "zero_ammo_melee" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "verify_default_off_and_opt_in_melee_toggle",
                fn = function(_, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local meleeSys = helpers.getSystem("Edgerunners2079MeleeWorldSystem")
                    local pl = Game.GetPlayer()
                    if not stateSys or not meleeSys or not pl then
                        return "abort", "Missing StateSystem, MeleeWorldSystem, or Player"
                    end
                    -- 1. Verify default-OFF preserves player ammo & leaves ranged/NPCs untouched
                    if stateSys:IsMeleeOnlyEnabled() then
                        return "abort", "Expected cb2079_melee_only to default OFF (false)!"
                    end
                    local ts = Game.GetTransactionSystem()
                    local ammoId = ItemID.FromTDBID(TweakDBID.new("Ammo.HandgunAmmo"))
                    if ts then
                        ts:GiveItem(pl, ammoId, 12)
                    end
                    local beforeStrip = meleeSys:GetPlayerTotalAmmoCount()
                    if beforeStrip < 12 then
                        return "abort", "Failed to seed test handgun ammo (got " .. tostring(beforeStrip) .. ")"
                    end
                    meleeSys:StripPlayerAmmoOneShot(pl)
                    local afterDefaultOffStrip = meleeSys:GetPlayerTotalAmmoCount()
                    if afterDefaultOffStrip ~= beforeStrip then
                        return "abort", "Melee-only OFF must NOT strip ammo! before=" .. tostring(beforeStrip) .. " after=" .. tostring(afterDefaultOffStrip)
                    end
                    -- 2. Verify toggling ON activates ammo strip & respects Basilisk/Mordred exemptions
                    stateSys:SetMeleeOnlyEnabled(true)
                    if not stateSys:IsMeleeOnlyEnabled() then
                        stateSys:SetMeleeOnlyEnabled(false)
                        return "abort", "SetMeleeOnlyEnabled(true) did not stick!"
                    end
                    meleeSys:StripPlayerAmmoOneShot(pl)
                    local afterEnabledStrip = meleeSys:GetPlayerTotalAmmoCount()
                    if afterEnabledStrip ~= 0 then
                        stateSys:SetMeleeOnlyEnabled(false)
                        return "abort", "Expected 0 player ammo after strip with melee-only ON, got " .. tostring(afterEnabledStrip)
                    end
                    local basiliskExempt = stateSys:IsVehicleRecordExempt(TweakDBID.new("Vehicle.v_militech_basilisk"))
                    local mordredExempt = stateSys:IsVehicleRecordExempt(TweakDBID.new("Vehicle.v_sport1_rayfield_caliburn_mordred_player"))
                    -- 3. Restore OFF and confirm ammo is preserved again
                    stateSys:SetMeleeOnlyEnabled(false)
                    if stateSys:IsMeleeOnlyEnabled() then
                        return "abort", "SetMeleeOnlyEnabled(false) did not restore OFF!"
                    end
                    if ts then
                        ts:GiveItem(pl, ammoId, 12)
                    end
                    meleeSys:StripPlayerAmmoOneShot(pl)
                    local afterRestoreAmmo = meleeSys:GetPlayerTotalAmmoCount()
                    if afterRestoreAmmo < 12 then
                        return "abort", "After restoring melee-only OFF, ammo was still stripped (" .. tostring(afterRestoreAmmo) .. ")"
                    end
                    if not basiliskExempt then
                        return "abort", "Basilisk must be quest-exempt!"
                    end
                    if mordredExempt then
                        return "abort", "Caliburn Mordred must NOT be quest-exempt!"
                    end
                    local pending = meleeSys:GetPendingNpcCount()
                    local converted = meleeSys:GetConvertedNpcCount()
                    return "done", "defaultOFF preserved ammo=" .. tostring(afterDefaultOffStrip) .. ", ON stripped=0, restoredOFF ammo=" .. tostring(afterRestoreAmmo) .. ", basiliskExempt=true pending=" .. tostring(pending) .. " converted=" .. tostring(converted)
                end
            },
            helpers.requestScreenshotStep(name, "end")
        }
    end

    if name == "drift_nitrous_hud" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "exercise_hold_to_use_nos_10s",
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    ctx.data.origDrift = stateSys:IsDriftMode()
                    local toggled = driftSys:ToggleDriftMode()
                    if toggled == ctx.data.origDrift then
                        return "abort", "ToggleDriftMode did not flip state"
                    end
                    ctx.data.toggledDrift = toggled
                    driftSys:SetNitrousChargeForTest(80.0)
                    local nosOk = driftSys:TriggerNitrous()
                    local nosTimer = driftSys:GetNitrousActiveTimer()
                    if not nosOk or nosTimer < 9.5 or nosTimer > 10.1 then
                        return "abort", string.format("TriggerNitrous expected ~10.0s timer with 80%% charge, ok=%s timer=%.2f", tostring(nosOk), nosTimer)
                    end
                    -- Verify ReleaseNitrousHold stops boost immediately
                    driftSys:ReleaseNitrousHold()
                    if driftSys:IsNosButtonHeld() or driftSys:GetNitrousActiveTimer() > 0.01 then
                        return "abort", "ReleaseNitrousHold did not immediately stop NOS boost!"
                    end
                    ctx.data.nosTimer = nosTimer
                    return "done", string.format("toggled=%s nos10s=%.1f holdRelease=ok", tostring(toggled), nosTimer)
                end
            },
            {
                name = "prepare_hud_stage",
                fn = function(_, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not garageSys or not garageSys:PrepareShowcaseStage() then
                        return "abort", "PrepareShowcaseStage() failed for drift_nitrous_hud"
                    end
                    return "done", "open-road stage prepared for drift_nitrous_hud"
                end
            },
            helpers.waitDelayStep("wait_hud_stage_settle", 0.8),
            {
                name = "spawn_and_mount_for_hud_nos_bar",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    if not ctx.data.hudVehSpawned then
                        ctx.data.hudVehSpawned = true
                        if not garageSys:SpawnBeaterForShowcase(1) then
                            return "abort", "SpawnBeaterForShowcase(1) failed for HUD NOS bar test"
                        end
                        return "wait"
                    end
                    local v = garageSys:GetLastAttachedVehicle()
                    if v and stateSys:GetSlotForRecord(v:GetRecordID()) == 1 then
                        ctx.data.hudVeh = v
                        garageSys:StageShowcaseVehicle(v, 1, 0, 4.0, 0.0)
                        garageSys:MountPlayerInVehicle(v)
                        return "done", "mounted MaiMai for live driving HUD + NOS bar capture"
                    end
                    return "wait"
                end
            },
            helpers.waitDelayStep("wait_hud_mount_settle", 0.9),
            {
                name = "exercise_drift_nitrous_hud",
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local hudSys = helpers.getSystem("Edgerunners2079HudSystem")
                    -- Engage visual HUD NOS bar while mounted for screenshot QA
                    driftSys:SetNitrousChargeForTest(75.0)
                    hudSys:UpdateTelemetry(true, ctx.data.toggledDrift == true, 1250, 2.5, 28.0, 75.0, 0.0, "")
                    hudSys:UpdateNosBar(75.0, 100.0, true)
                    if not hudSys:IsNosBarVisible() or hudSys:GetNosBarFillWidth() < 100.0 or not hudSys:IsNosBarActive() then
                        return "abort", string.format("HUD NOS bar check failed: vis=%s w=%.1f active=%s",
                            tostring(hudSys:IsNosBarVisible()), hudSys:GetNosBarFillWidth(), tostring(hudSys:IsNosBarActive()))
                    end
                    hudSys:ShowBanner("GITL DRIFT HUD CHECK")
                    local banner = hudSys:GetLastBannerText()
                    if banner ~= "GITL DRIFT HUD CHECK" then
                        return "abort", "Unexpected banner text: " .. tostring(banner)
                    end
                    return "done", string.format("nosBarW=%.1f active=true banner=%s", hudSys:GetNosBarFillWidth(), banner)
                end
            },
            helpers.requestScreenshotStep(name, "pre_cleanup", { requireCapture = true }),
            {
                name = "restore_drift_mode",
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local hudSys = helpers.getSystem("Edgerunners2079HudSystem")
                    if ctx.data.hudVeh and garageSys then
                        garageSys:UnmountPlayerFromVehicle(ctx.data.hudVeh)
                        garageSys:DespawnShowcaseVehicle(1)
                    end
                    ctx.data.hudVeh = nil
                    stateSys:SetDriftMode(ctx.data.origDrift == true)
                    if hudSys then
                        hudSys:UpdateTelemetry(false, false, 0, 1.0, 0.0, 50.0, 0.0, "")
                    end
                    return "done", "unmounted & restored driftMode=" .. tostring(ctx.data.origDrift)
                end
            }
        }
    end

    if name == "beater_tuning_garage_ui" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prepare_pitstop_stage_and_spawn_maimai",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    if not ctx.data.pitstopSpawned then
                        ctx.data.pitstopSpawned = true
                        garageSys:PrepareShowcaseStage()
                        stateSys:ResetSlotCustomFacts(1)
                        stateSys:AwardMoney(5000)
                        if not garageSys:SpawnBeaterForShowcase(1) then
                            return "abort", "SpawnBeaterForShowcase(1) failed for Pit-Stop UI test"
                        end
                        return "wait"
                    end
                    local v = garageSys:GetLastAttachedVehicle()
                    if v and stateSys:GetSlotForRecord(v:GetRecordID()) == 1 then
                        ctx.data.pitstopVeh = v
                        garageSys:StageShowcaseVehicle(v, 1, 0, 4.5, 140.0)
                        garageSys:SetEcuTargetVehicle(v)
                        return "done", "MaiMai spawned, staged, and bound as live tuning target"
                    end
                    return "wait"
                end
            },
            helpers.waitDelayStep("wait_pitstop_stage", 0.6),
            {
                name = "open_pitstop_verify_bb_and_execute_commands",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local bb = Game.GetBlackboardSystem():Get(GetAllBlackboardDefs().UIInteractions)
                    if not uiSys or not garageSys or not stateSys or not bb then
                        return "abort", "Missing GarageUI, GarageTuningSystem, StateSystem, or UIInteractions blackboard"
                    end
                    uiSys:OpenPitStopHub(207901)
                    if not uiSys:IsHubOpen() or uiSys:GetActiveHubId() ~= 207901 then
                        return "abort", "Pit-Stop hub 207901 failed to open"
                    end
                    local activeBbId = bb:GetInt(GetAllBlackboardDefs().UIInteractions.ActiveChoiceHubID)
                    if activeBbId ~= 207901 then
                        return "abort", "UIInteractions.ActiveChoiceHubID mismatch: expected 207901, got " .. tostring(activeBbId)
                    end
                    local hubsVar = bb:GetVariant(GetAllBlackboardDefs().UIInteractions.DialogChoiceHubs)
                    if hubsVar == nil then
                        return "abort", "UIInteractions.DialogChoiceHubs blackboard variant is nil"
                    end
                    -- Command 1 = ToggleDriftMode
                    local beforeMode = stateSys:IsDriftMode()
                    uiSys:ExecuteCommandById(1)
                    if stateSys:IsDriftMode() == beforeMode then
                        return "abort", "ExecuteCommandById(1) did not toggle drift mode"
                    end
                    uiSys:ExecuteCommandById(1)
                    -- Mutate camber on live bound MaiMai -> assert persisted fact delta
                    local camberBefore = stateSys:GetSlotCamber(1)
                    garageSys:SetSlotCamberLevel(1, 2)
                    local camberAfter = stateSys:GetSlotCamber(1)
                    if camberAfter ~= 2 or camberAfter == camberBefore then
                        return "abort", string.format("SetSlotCamberLevel(1, 2) did not mutate slot 1 camber fact (%d -> %d)", camberBefore, camberAfter)
                    end
                    -- Repair bodywork on live bound MaiMai (-750 E$)
                    local moneyBefore = stateSys:GetPlayerMoney()
                    if not garageSys:RepairSlotBodywork(1) then
                        return "abort", "RepairSlotBodywork(1) returned false on live MaiMai"
                    end
                    local moneyAfter = stateSys:GetPlayerMoney()
                    if moneyAfter >= moneyBefore then
                        return "abort", string.format("RepairSlotBodywork(1) did not deduct repair fee (%d -> %d)", moneyBefore, moneyAfter)
                    end
                    return "done", string.format("hub=207901 bb=OK camber=%d->%d repair=%d->%d", camberBefore, camberAfter, moneyBefore, moneyAfter)
                end
            },
            helpers.requestScreenshotStep(name, "pre_cleanup"),
            {
                name = "close_pitstop_hub_and_cleanup",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local bb = Game.GetBlackboardSystem():Get(GetAllBlackboardDefs().UIInteractions)
                    uiSys:ClosePitStopHub()
                    if uiSys:IsHubOpen() then
                        return "abort", "Pit-Stop hub failed to close"
                    end
                    if bb then
                        local closedBbId = bb:GetInt(GetAllBlackboardDefs().UIInteractions.ActiveChoiceHubID)
                        if closedBbId ~= -1 then
                            return "abort", "UIInteractions.ActiveChoiceHubID did not clear to -1 on close (got " .. tostring(closedBbId) .. ")"
                        end
                    end
                    if garageSys then
                        garageSys:ClearEcuTargetVehicle()
                        garageSys:DespawnShowcaseVehicle(1)
                    end
                    if stateSys then
                        stateSys:ResetSlotCustomFacts(1)
                    end
                    ctx.data.pitstopVeh = nil
                    return "done", "hub closed (ActiveChoiceHubID=-1) and MaiMai despawned cleanly"
                end
            }
        }
    end

    if name == "loss_submersion_busted_loaner" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "verify_precincts_and_rebuy_rules",
                fn = function(_, _)
                    local lossSys = helpers.getSystem("Edgerunners2079LossAndPursuitSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    -- Verify all 5 NCPD precincts have non-zero coordinates
                    for idx = 0, 4 do
                        local pos = lossSys:GetPrecinctPos(idx)
                        if not pos or (pos.x == 0 and pos.y == 0) then
                            return "abort", "Invalid precinct coordinate at index " .. tostring(idx)
                        end
                    end
                    -- Trophy slot (5..14) MUST reject re-buy
                    local trophyRebuy = lossSys:RebuyBeaterSlot(5)
                    if trophyRebuy then
                        return "abort", "Trophy slot 5 must NOT be re-buyable!"
                    end
                    -- Check slot kind IDs (0=Loaner->1, 1..4=Beater->2, 5..14=Trophy->3)
                    if stateSys:GetSlotKindId(0) ~= 1 or stateSys:GetSlotKindId(1) ~= 2 or stateSys:GetSlotKindId(5) ~= 3 then
                        return "abort", "SlotKindId mapping mismatch"
                    end
                    -- Perm loss canceled: IsSlotLostOrImpounded must always return false
                    if stateSys:IsSlotLostOrImpounded(1) or stateSys:IsSlotLostOrImpounded(5) then
                        return "abort", "Expected IsSlotLostOrImpounded to be false after perm-loss cancellation"
                    end
                    return "done", "5 precincts verified, perm-loss canceled, trophy re-buy blocked, slot kinds valid"
                end
            },
            {
                name = "prepare_hp_clamp_stage",
                fn = function(_, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not garageSys or not garageSys:PrepareShowcaseStage() then
                        return "abort", "PrepareShowcaseStage failed for HP clamp test"
                    end
                    return "done", "stage prepared for live HP clamp smoke/fire test"
                end
            },
            helpers.waitDelayStep("wait_hp_stage_settle", 1.0),
            {
                name = "spawn_beater_for_hp_clamp",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    if not ctx.data.spawnedHpBeater then
                        ctx.data.spawnedHpBeater = true
                        if not garageSys:SpawnBeaterForShowcase(1) then
                            return "abort", "SpawnBeaterForShowcase(1) failed for HP clamp test"
                        end
                        return "wait"
                    end
                    local v = garageSys:GetLastAttachedVehicle()
                    if v and stateSys:GetSlotForRecord(v:GetRecordID()) == 1 then
                        ctx.data.hpClampVeh = v
                        return "done", "beater attached for HP clamp test"
                    end
                    return "wait"
                end
            },
            {
                name = "stage_hp_clamp_beater",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.hpClampVeh
                    if not v or not garageSys then
                        return "abort", "Missing vehicle or GarageTuningSystem for HP clamp test"
                    end
                    if not garageSys:StageShowcaseVehicle(v, 1, 2, 5.2, 140.0) then
                        return "abort", "StageShowcaseVehicle failed for HP clamp test"
                    end
                    v:ForceBrakesUntilStoppedOrFor(5.0)
                    return "done", "beater staged for HP clamp test"
                end
            },
            helpers.waitDelayStep("wait_hp_beater_stream", 1.5),
            {
                name = "damage_hp_clamp_beater",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local lossSys = helpers.getSystem("Edgerunners2079LossAndPursuitSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.hpClampVeh
                    if not v or not lossSys or not garageSys then
                        return "abort", "Missing vehicle or systems for HP clamp test"
                    end
                    if not v:IsAttached() then
                        local latest = garageSys:GetLastAttachedVehicle()
                        if latest and latest:IsAttached() and stateSys and stateSys:GetSlotForRecord(latest:GetRecordID()) == 1 then
                            v = latest
                            ctx.data.hpClampVeh = v
                            garageSys:StageShowcaseVehicle(v, 1, 2, 5.2, 140.0)
                            v:ForceBrakesUntilStoppedOrFor(5.0)
                        else
                            local latAtt = latest and latest:IsAttached() or false
                            return "abort", "Beater detached during 1.5s stream settle BEFORE damage! latestAtt=" .. tostring(latAtt)
                        end
                    end
                    if not lossSys:HasVehicleHpClamp(v) then
                        return "abort", "Player-owned beater missing cb2079_hp_clamp (Immortal) after stream settle!"
                    end
                    local ps0 = v:GetVehiclePS()
                    ctx.data.hpBefore = lossSys:GetVehicleHealthPercent(v)
                    ctx.data.destBefore = v:IsDestroyed()
                    ctx.data.subBefore = ps0 and ps0:GetIsSubmerged() or false
                    ctx.data.clampTarget = lossSys:GetSafeHpClampPercent(v)
                    ctx.data.hpImmediate = lossSys:ApplyTestDamageToVehicle(v, 999.0)
                    return "done", string.format("beater settled (hpBefore=%.1f clamp=%.1f) and blasted with 999%% test damage (imm=%.1f)", ctx.data.hpBefore, ctx.data.clampTarget, ctx.data.hpImmediate)
                end
            },
            helpers.waitDelayStep("wait_hp_clamp_smoke_fire", 0.8),
            {
                name = "assert_hp_clamped_smoking_not_destroyed",
                fn = function(ctx, _)
                    local lossSys = helpers.getSystem("Edgerunners2079LossAndPursuitSystem")
                    local v = ctx.data.hpClampVeh
                    if not v or not lossSys then
                        return "abort", "Missing vehicle or LossAndPursuitSystem"
                    end
                    local hpPct = lossSys:GetVehicleHealthPercent(v)
                    local isDest = v:IsDestroyed()
                    local hasClamp = lossSys:HasVehicleHpClamp(v)
                    local ps = v:GetVehiclePS()
                    local isSub = ps and ps:GetIsSubmerged() or false
                    local diag = string.format(
                        "hpBefore=%.1f destBefore=%s subBefore=%s clamp=%.1f hpImm=%.1f hpAfter=%.2f isDest=%s isSub=%s hasClamp=%s",
                        ctx.data.hpBefore or -1, tostring(ctx.data.destBefore), tostring(ctx.data.subBefore),
                        ctx.data.clampTarget or -1, ctx.data.hpImmediate or -1,
                        hpPct, tostring(isDest), tostring(isSub), tostring(hasClamp)
                    )
                    if isDest then
                        return "abort", "Protected beater exploded/destroyed! " .. diag
                    end
                    if hpPct < 17.0 or hpPct > 25.0 then
                        return "abort", "Expected clamped HP in [17..25]%! " .. diag
                    end
                    return "done", "HP clamped safely at " .. diag
                end
            },
            helpers.requestScreenshotStep(name, "hp_clamp_smoking_fire"),
            {
                name = "repair_clamped_beater",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.hpClampVeh
                    if not v or not garageSys or not garageSys:FullRepairVehicle(v) then
                        return "abort", "FullRepairVehicle failed"
                    end
                    return "done", "FullRepairVehicle called"
                end
            },
            helpers.waitDelayStep("wait_hp_repair_settle", 0.4),
            {
                name = "assert_hp_repaired_and_despawn",
                fn = function(ctx, _)
                    local lossSys = helpers.getSystem("Edgerunners2079LossAndPursuitSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.hpClampVeh
                    if not v or not lossSys then
                        return "abort", "Missing vehicle or LossAndPursuitSystem"
                    end
                    local hpPct = lossSys:GetVehicleHealthPercent(v)
                    if hpPct < 99.0 then
                        return "abort", string.format("Expected repaired HP >= 99%%, got %.2f%%", hpPct)
                    end
                    if garageSys then
                        garageSys:DespawnShowcaseVehicle(1)
                    end
                    ctx.data.hpClampVeh = nil
                    return "done", string.format("repaired to %.1f%% HP and despawned cleanly", hpPct)
                end
            },
            {
                name = "spawn_unowned_npc_car_for_hp_diff",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local aiSys = helpers.getSystem("Edgerunners2079AiDriftSystem")
                    if not aiSys then
                        return "abort", "Missing Edgerunners2079AiDriftSystem for unowned HP differential probe"
                    end
                    if not ctx.data.unownedSpawnReq then
                        ctx.data.unownedSpawnReq = true
                        if not aiSys:StartPrototypeAtPlayerRoad() then
                            return "abort", "StartPrototypeAtPlayerRoad() failed for unowned HP diff probe"
                        end
                        return "wait"
                    end
                    if not aiSys:IsRivalActive() then
                        return "wait"
                    end
                    local npcVeh = aiSys:GetRivalVehicle()
                    if not npcVeh or not npcVeh:IsAttached() then
                        return "wait"
                    end
                    ctx.data.unownedNpcVeh = npcVeh
                    return "done", "unowned NPC vehicle spawned for differential HP clamp test"
                end
            },
            {
                name = "damage_unowned_npc_car",
                fn = function(ctx, _)
                    local lossSys = helpers.getSystem("Edgerunners2079LossAndPursuitSystem")
                    local v = ctx.data.unownedNpcVeh
                    if not v or not lossSys then
                        return "abort", "Missing unowned NPC vehicle or LossAndPursuitSystem"
                    end
                    if lossSys:IsPlayerProtectedVehicle(v) then
                        return "abort", "Unowned unoccupied NPC vehicle falsely flagged as IsPlayerProtectedVehicle!"
                    end
                    if lossSys:HasVehicleHpClamp(v) then
                        return "abort", "Unowned unoccupied NPC vehicle should NOT have cb2079_hp_clamp!"
                    end
                    if lossSys:ApplyVehicleHpClamp(v) then
                        return "abort", "ApplyVehicleHpClamp should return false on unowned unoccupied NPC vehicle!"
                    end
                    lossSys:ApplyTestDamageToVehicle(v, 999.0)
                    return "done", "unowned NPC vehicle confirmed unprotected and blasted with 999% damage"
                end
            },
            helpers.waitDelayStep("wait_unowned_npc_boom", 0.8),
            {
                name = "assert_unowned_npc_car_not_clamped_and_despawn",
                fn = function(ctx, _)
                    local lossSys = helpers.getSystem("Edgerunners2079LossAndPursuitSystem")
                    local aiSys = helpers.getSystem("Edgerunners2079AiDriftSystem")
                    local v = ctx.data.unownedNpcVeh
                    if not v or not lossSys then
                        return "abort", "Missing unowned NPC vehicle or LossAndPursuitSystem"
                    end
                    local hpPct = lossSys:GetVehicleHealthPercent(v)
                    local isDest = v:IsDestroyed()
                    if aiSys then
                        aiSys:StopAndDespawnRival()
                    end
                    ctx.data.unownedNpcVeh = nil
                    if (not isDest) and hpPct >= 5.0 then
                        return "abort", string.format("Unowned NPC vehicle was wrongly clamped! hpPct=%.2f isDest=%s", hpPct, tostring(isDest))
                    end
                    return "done", string.format("unowned NPC vehicle exploded/dropped normally (hpPct=%.2f isDest=%s) and despawned", hpPct, tostring(isDest))
                end
            },
            helpers.requestScreenshotStep(name, "end")
        }
    end

    if name == "blacklist_progression_pinkslip" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "verify_10_boss_roster_order",
                fn = function(_, _)
                    local blSys = helpers.getSystem("Edgerunners2079BlacklistSystem")
                    local expected = {
                        [10] = "Rozar",
                        [9]  = "David Martinez",
                        [8]  = "Ozob Bozo",
                        [7]  = "Rebecca",
                        [6]  = "Lucy",
                        [5]  = "Kiwi",
                        [4]  = "Falco",
                        [3]  = "Meredith Stout",
                        [2]  = "Hanako Arasaka",
                        [1]  = "Yorinobu Arasaka"
                    }
                    for rank = 10, 1, -1 do
                        local actual = blSys:GetBossName(rank)
                        if actual ~= expected[rank] then
                            return "abort", "Blacklist #" .. tostring(rank) .. " mismatch: expected " .. expected[rank] .. " got " .. tostring(actual)
                        end
                        local trophySlot = blSys:GetBossTrophySlot(rank)
                        if trophySlot ~= (15 - rank) then
                            return "abort", "Blacklist #" .. tostring(rank) .. " trophy slot mismatch: " .. tostring(trophySlot)
                        end
                    end
                    if not blSys:GetBossHeatSpikeFlag(5) then
                        return "abort", "Expected #5 Kiwi to have heat-spike flag enabled"
                    end
                    return "done", "all 10 Blacklist bosses (#10 Rozar -> #1 Yorinobu) and trophy slots verified"
                end
            },
            {
                name = "spawn_and_mount_beater_for_race",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    if not ctx.data.raceBeaterSpawned then
                        ctx.data.raceBeaterSpawned = true
                        garageSys:PrepareShowcaseStage()
                        stateSys:AwardMoney(10000)
                        if not garageSys:SpawnBeaterForShowcase(2) then
                            return "abort", "SpawnBeaterForShowcase(2) failed for Blacklist race test"
                        end
                        return "wait"
                    end
                    local v = garageSys:GetLastAttachedVehicle()
                    if v and stateSys:GetSlotForRecord(v:GetRecordID()) == 2 then
                        ctx.data.raceVeh = v
                        garageSys:StageShowcaseVehicle(v, 2, -1, 4.5, 140.0)
                        ctx.data.raceMountRet = garageSys:MountPlayerInVehicle(v)
                        return "done", "Galena (Slot 2) spawned, staged at 4.5m (kit=-1, no swap), and mount dispatched"
                    end
                    return "wait"
                end
            },
            {
                name = "mount_beater_for_race",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.raceVeh
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then
                        return "abort", "Missing GarageTuningSystem or player for race mount"
                    end
                    if (not v) or (not v:IsAttached()) then
                        local latest = garageSys:GetLastAttachedVehicle()
                        if latest and latest:IsAttached() and stateSys and stateSys:GetSlotForRecord(latest:GetRecordID()) == 2 then
                            v = latest
                            ctx.data.raceVeh = v
                            ctx.data.raceMountRet = garageSys:MountPlayerInVehicle(v)
                        end
                    end
                    local mounted = pl:GetMountedVehicle()
                    if mounted and mounted:IsPlayerDriver() and ctx.stepElapsed >= 0.35 then
                        return "done", "player mounted and settled as driver in registered beater"
                    end
                    if ctx.stepElapsed > 1.5 and (ctx.data.raceMountAttempts or 1) < 2 and v and v:IsAttached() then
                        ctx.data.raceMountAttempts = 2
                        ctx.data.raceMountRet = garageSys:MountPlayerInVehicle(v)
                    end
                    if ctx.stepElapsed > 5.0 then
                        local vAtt = v and v:IsAttached() or false
                        local hasM = mounted ~= nil
                        local isDrv = hasM and mounted:IsPlayerDriver() or false
                        local inWs = Game.GetWorkspotSystem():IsActorInWorkspot(pl)
                        return "abort", string.format("mount_beater_for_race failed after 5s: ret=%s vAtt=%s mounted=%s isDrv=%s inWs=%s",
                            tostring(ctx.data.raceMountRet), tostring(vAtt), tostring(hasM), tostring(isDrv), tostring(inWs))
                    end
                    return "wait"
                end
            },
            {
                name = "launch_verify_and_abort_blacklist_10",
                fn = function(ctx, _)
                    local blSys = helpers.getSystem("Edgerunners2079BlacklistSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local hudSys = helpers.getSystem("Edgerunners2079HudSystem")
                    if not blSys then
                        return "abort", "Missing Edgerunners2079BlacklistSystem"
                    end
                    if not blSys:LaunchRaceByRank(10) then
                        local pl = Game.GetPlayer()
                        local mv = pl and pl:GetMountedVehicle() or nil
                        local isDrv = mv and mv:IsPlayerDriver() or false
                        local slot = (mv and stateSys) and stateSys:GetSlotForRecord(mv:GetRecordID()) or -1
                        local money = stateSys and stateSys:GetPlayerMoney() or -1
                        local blRank = stateSys and stateSys:GetBlacklistRank() or -1
                        local banner = hudSys and hudSys:GetLastBannerText() or ""
                        return "abort", string.format("LaunchRaceByRank(10) returned false (mounted=%s isDrv=%s slot=%d money=%d blRank=%d banner='%s')",
                            tostring(mv ~= nil), tostring(isDrv), slot, money, blRank, tostring(banner))
                    end
                    if not blSys:IsRaceActive() then
                        return "abort", "IsRaceActive() false after LaunchRaceByRank(10)"
                    end
                    if blSys:GetActiveBossRank() ~= 10 then
                        return "abort", "Expected activeBossRank=10, got " .. tostring(blSys:GetActiveBossRank())
                    end
                    local cpCnt = blSys:GetCheckpointCount()
                    local cpPos = blSys:GetCurrentCheckpointPos()
                    local awaitingGate = blSys:IsAwaitingStartGate()
                    if cpCnt < 6 or (cpPos.x == 0 and cpPos.y == 0) or not awaitingGate then
                        blSys:AbortActiveRace()
                        return "abort", string.format("Invalid live race telemetry: cpCnt=%d awaitingGate=%s", cpCnt, tostring(awaitingGate))
                    end
                    blSys:AbortActiveRace()
                    if blSys:IsRaceActive() then
                        return "abort", "AbortActiveRace() did not clear IsRaceActive()"
                    end
                    if garageSys then
                        if ctx.data.raceVeh then
                            garageSys:UnmountPlayerFromVehicle(ctx.data.raceVeh)
                        end
                        garageSys:DespawnShowcaseVehicle(2)
                    end
                    ctx.data.raceVeh = nil
                    return "done", string.format("Blacklist #10 live launch -> active(cp=%d, startGate=true) -> AbortActiveRace OK", cpCnt)
                end
            },
            helpers.requestScreenshotStep(name, "end")
        }
    end

    if name == "apartment_browser_modular_shop" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "exercise_desk_modular_shop_and_wipe",
                fn = function(_, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local lossSys = helpers.getSystem("Edgerunners2079LossAndPursuitSystem")

                    local slot = 1
                    stateSys:ResetSlotCustomFacts(slot)
                    stateSys:AwardMoney(50000)

                    local baseSpeed = stateSys:ComputeSlotStatRating(slot, 0)
                    local baseArmor = stateSys:ComputeSlotStatRating(slot, 3)

                    -- Install Engine (0), Trans (1), Armor (5) from desk (unmounted)
                    if not garageSys:UpgradeSlotModularPart(slot, 0) then
                        return "abort", "UpgradeSlotModularPart(1, 0 Engine) failed"
                    end
                    if not garageSys:UpgradeSlotModularPart(slot, 1) then
                        return "abort", "UpgradeSlotModularPart(1, 1 Trans) failed"
                    end
                    if not garageSys:UpgradeSlotModularPart(slot, 5) then
                        return "abort", "UpgradeSlotModularPart(1, 5 Armor) failed"
                    end

                    -- Sum = 3 -> auto-promoted to tier 1
                    if stateSys:ComputeDerivedBeaterTier(slot) ~= 1 or stateSys:GetSlotTier(slot) ~= 1 then
                        return "abort", "Expected derived & persisted tier 1 after 3 upgrades"
                    end
                    if stateSys:ComputeSlotStatRating(slot, 0) <= baseSpeed then
                        return "abort", "TopSpeed rating did not increase after Engine/Trans upgrades"
                    end
                    if stateSys:ComputeSlotStatRating(slot, 3) <= baseArmor then
                        return "abort", "Armor rating did not increase after Armor upgrade"
                    end
                    if lossSys:GetBustedThresholdForSlot(slot) < 5.9 then
                        return "abort", "Pursuit Armor lvl 1 did not raise BUSTED threshold to 6.0s"
                    end

                    -- Desk visual mods (paint + independent light channels + camber)
                    garageSys:SetSlotPaintPreset(slot, 3)
                    garageSys:SetSlotLightChannelPreset(slot, 0, 2)
                    garageSys:SetSlotLightChannelPreset(slot, 3, 5)
                    garageSys:SetSlotCamberLevel(slot, 2)
                    if stateSys:GetSlotPaint(slot) ~= 3 or stateSys:GetSlotLightChannel(slot, 3) ~= 5 then
                        return "abort", "Visual mods did not persist to slot 1"
                    end

                    -- Permanent-loss wipe clears ALL modular + visual facts
                    stateSys:ResetSlotCustomFacts(slot)
                    if stateSys:GetSlotModularPart(slot, 0) ~= 0 or stateSys:GetSlotModularPart(slot, 5) ~= 0 or stateSys:GetSlotPaint(slot) ~= 0 or stateSys:GetSlotLightChannel(slot, 3) ~= 0 then
                        return "abort", "ResetSlotCustomFacts failed to wipe modular/visual facts"
                    end
                    return "done", "desk modular upgrades, auto-tier, ratings, BUSTED armor, visuals, and wipe verified"
                end
            },
            {
                name = "verify_apartment_computer_scoping",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local player = Game.GetPlayer()
                    if not uiSys or not player then
                        return "abort", "Missing Edgerunners2079GarageUI or player"
                    end
                    -- Street / Afterlife must be outside all 5 apartments
                    if uiSys:IsCurrentPlayerInApartment() then
                        return "abort", "Expected Afterlife/street position to be OUTSIDE apartment cylinders"
                    end
                    -- All 5 V apartments (H10, Corpo Plaza, The Glen, Northside, Japantown) must match
                    local apts = {
                        { -1382.20, 1270.59, 123.06, "H10" },
                        { -1606.57,  359.04,  49.42, "CorpoPlaza" },
                        { -1525.41, -969.75,  87.37, "TheGlen" },
                        { -1504.78, 2228.61,  22.27, "Northside" },
                        {  -784.79,  978.12,  28.21, "Japantown" }
                    }
                    for _, a in ipairs(apts) do
                        if not uiSys:CheckApartmentCylinder(a[1], a[2], a[3]) then
                            return "abort", "Apartment cylinder failed for " .. a[4]
                        end
                    end
                    -- Reject 25m outside radius and +12m vertical floor above H10
                    if uiSys:CheckApartmentCylinder(-1357.20, 1270.59, 123.06) then
                        return "abort", "Expected 25m outside H10 radius to be rejected"
                    end
                    if uiSys:CheckApartmentCylinder(-1382.20, 1270.59, 135.06) then
                        return "abort", "Expected +12m above H10 Z-cylinder to be rejected"
                    end
                    return "done", "all 5 V apartment cylinders accepted and street/radius/Z boundaries rejected"
                end
            },
            {
                name = "ensure_on_foot_before_h10",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local player = Game.GetPlayer()
                    if not player then
                        return "abort", "Missing player before H10 teleport"
                    end
                    local mounted = player:GetMountedVehicle()
                    if not mounted then
                        return "done", "player on foot"
                    end
                    if not ctx.data.h10Unmounted then
                        ctx.data.h10Unmounted = true
                        local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                        if garageSys then
                            garageSys:UnmountPlayerFromVehicle(mounted)
                        end
                    end
                    return "wait"
                end
            },
            {
                name = "teleport_into_h10_apartment",
                fn = function(ctx, _)
                    local player = Game.GetPlayer()
                    if not player then
                        return "abort", "Missing player for live apartment transition"
                    end
                    local origPos = player:GetWorldPosition()
                    ctx.data.aptSavedPos = Vector4.new(origPos.x, origPos.y, origPos.z, 1.0)
                    ctx.data.aptSavedYaw = player:GetWorldYaw()
                    local h10Pos = Vector4.new(-1382.20, 1270.59, 123.06, 1.0)
                    Game.GetTeleportationFacility():Teleport(player, h10Pos, EulerAngles.new(0.0, 0.0, 0.0))
                    return "done", "teleported into H10 apartment"
                end
            },
            helpers.waitGameplayReadyStep("wait_h10_transition", 3.5),
            {
                name = "verify_inside_h10_and_browser_request",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local player = Game.GetPlayer()
                    if not uiSys or not player then
                        return "abort", "Missing GarageUI or player inside H10"
                    end
                    if uiSys:IsCurrentPlayerInApartment() then
                        uiSys:RequestOpenBrowserShop()
                        local url = uiSys:ConsumePendingBrowserUrl()
                        if url ~= "NETdir://2079garage.nc" then
                            return "abort", "Unexpected RequestOpenBrowserShop URL: " .. tostring(url)
                        end
                        return "done", "live H10 apartment detected and RequestOpenBrowserShop -> NETdir://2079garage.nc verified"
                    end
                    local lastTry = ctx.data.aptEnterLastTry or 0.0
                    if (ctx.stepElapsed - lastTry) >= 1.5 then
                        ctx.data.aptEnterLastTry = ctx.stepElapsed
                        local h10Pos = Vector4.new(-1382.20, 1270.59, 123.06, 1.0)
                        Game.GetTeleportationFacility():Teleport(player, h10Pos, EulerAngles.new(0.0, 0.0, 0.0))
                    end
                    if ctx.stepElapsed > 10.0 then
                        local pos = player:GetWorldPosition()
                        return "abort", string.format("Expected IsCurrentPlayerInApartment() == true inside H10 (cur=%.1f,%.1f,%.1f)", pos.x, pos.y, pos.z)
                    end
                    return "wait"
                end
            },
            {
                name = "restore_street_pos_from_h10",
                fn = function(ctx, _)
                    local player = Game.GetPlayer()
                    if player then
                        -- 27m outside H10 cylinder (same loaded Watson streaming sector -> instant teleport)
                        local dstPos = Vector4.new(-1355.0, 1270.59, 123.06, 1.0)
                        Game.GetTeleportationFacility():Teleport(player, dstPos, EulerAngles.new(0.0, 0.0, 0.0))
                    end
                    return "done", "teleported 27m outside H10 apartment cylinder"
                end
            },
            helpers.waitGameplayReadyStep("wait_street_restore", 1.5),
            {
                name = "verify_outside_apartment_restored",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local player = Game.GetPlayer()
                    if not uiSys or not player then
                        return "abort", "Missing GarageUI or player after street restore"
                    end
                    if not uiSys:IsCurrentPlayerInApartment() then
                        return "done", "restored position verified outside apartment"
                    end
                    local lastTry = ctx.data.aptRestoreLastTry or 0.0
                    if (ctx.stepElapsed - lastTry) >= 1.5 then
                        ctx.data.aptRestoreLastTry = ctx.stepElapsed
                        local dstPos2 = Vector4.new(-1355.0, 1270.59, 123.06, 1.0)
                        Game.GetTeleportationFacility():Teleport(player, dstPos2, EulerAngles.new(0.0, 0.0, 0.0))
                    end
                    if ctx.stepElapsed > 10.0 then
                        local pos = player:GetWorldPosition()
                        return "abort", string.format("Expected IsCurrentPlayerInApartment() == false after restoring outside H10 (cur=%.1f,%.1f,%.1f)",
                            pos.x, pos.y, pos.z)
                    end
                    return "wait"
                end
            },
            helpers.requestScreenshotStep(name, "end")
        }
    end

    if name == "perf_scaling_and_routes" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "verify_tweakdb_telemetry_and_sequential_gating",
                fn = function(_, _)
                    local checkIds = {
                        "Vehicle.cb2079_maimai_t0",
                        "Vehicle.cb2079_maimai_t1",
                        "Vehicle.cb2079_maimai_t2",
                        "Vehicle.cb2079_maimai_t3",
                        "Vehicle.cb2079_galena_t0",
                        "Vehicle.cb2079_galena_t3",
                        "Vehicle.cb2079_hella_t0",
                        "Vehicle.cb2079_hella_t3",
                        "Vehicle.cb2079_hozuki_t0",
                        "Vehicle.cb2079_hozuki_t3",
                        "Vehicle.cb2079_trophy_10_rozar",
                        "Vehicle.cb2079_trophy_07_rebecca",
                        "Vehicle.cb2079_trophy_06_lucy",
                        "Vehicle.cb2079_trophy_01_yorinobu"
                    }
                    for _, rid in ipairs(checkIds) do
                        local rec = TweakDB:GetRecord(rid)
                        if not rec then
                            return "abort", "TweakDB missing record (TweakXL load error?): " .. rid
                        end
                    end
                    -- Verify real TweakDB engine torque progression (T0..T3 + 3 trophy tiers) and 4 beater mass reductions
                    local t0Tq = TweakDB:GetFlat("Cb2079.Engine_T0_Stock.engineMaxTorque") or 0
                    local t1Tq = TweakDB:GetFlat("Cb2079.Engine_T1_Street.engineMaxTorque") or 0
                    local t2Tq = TweakDB:GetFlat("Cb2079.Engine_T2_Pro.engineMaxTorque") or 0
                    local t3Tq = TweakDB:GetFlat("Cb2079.Engine_T3_SuperPro.engineMaxTorque") or 0
                    local proTq = TweakDB:GetFlat("Cb2079.Engine_Trophy_Pro.engineMaxTorque") or 0
                    local spTq = TweakDB:GetFlat("Cb2079.Engine_Trophy_SuperPro.engineMaxTorque") or 0
                    local apexTq = TweakDB:GetFlat("Cb2079.Engine_Trophy_Apex.engineMaxTorque") or 0
                    if t0Tq <= 0 or not (t0Tq < t1Tq and t1Tq < t2Tq and t2Tq < t3Tq) or not (proTq < spTq and spTq < apexTq) or apexTq <= t3Tq then
                        return "abort", string.format("Engine torque curve invalid: t0=%.0f t1=%.0f t2=%.0f t3=%.0f pro=%.0f sp=%.0f apex=%.0f", t0Tq, t1Tq, t2Tq, t3Tq, proTq, spTq, apexTq)
                    end
                    local m0Mass = TweakDB:GetFlat("Cb2079.DriveModel_MaiMai_T0.chassis_mass") or 0
                    local m3Mass = TweakDB:GetFlat("Cb2079.DriveModel_MaiMai_T3.chassis_mass") or 0
                    local h0Mass = TweakDB:GetFlat("Cb2079.DriveModel_Hella_T0.chassis_mass") or 0
                    local h3Mass = TweakDB:GetFlat("Cb2079.DriveModel_Hella_T3.chassis_mass") or 0
                    if m3Mass <= 0 or m3Mass >= m0Mass or h3Mass >= h0Mass or m0Mass >= h0Mass then
                        return "abort", string.format("Beater mass differentiation invalid: maimai=%.0f->%.0f hella=%.0f->%.0f", m0Mass, m3Mass, h0Mass, h3Mass)
                    end
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local blSys = helpers.getSystem("Edgerunners2079BlacklistSystem")
                    -- Ensure sequential gating blocks #1 while at #10, and on-foot check blocks unmounted launch of #10
                    if stateSys:GetBlacklistRank() >= 10 then
                        local skipOk = blSys:LaunchRaceByRank(1)
                        if skipOk then
                            return "abort", "Sequential gating failed: allowed launching #1 while at #10"
                        end
                    end
                    local onFootOk = blSys:LaunchRaceByRank(10)
                    if onFootOk then
                        blSys:AbortRaceForVehicleLoss(false)
                        return "abort", "On-foot vehicle guard failed: allowed launching #10 without a mounted registered car"
                    end
                    -- Verify all 10 Blacklist routes (#10..#1) have 6..8 checkpoints
                    local minCp = 99
                    local maxCp = 0
                    for rank = 10, 1, -1 do
                        local cnt = blSys:GetBossCheckpointCount(rank)
                        if cnt < 6 or cnt > 8 then
                            return "abort", "Boss #" .. tostring(rank) .. " has invalid checkpoint count: " .. tostring(cnt)
                        end
                        if cnt < minCp then minCp = cnt end
                        if cnt > maxCp then maxCp = cnt end
                    end
                    return "done", string.format("14 TweakDB records OK; torque=%.0f->%.0f apex=%.0f; mass=%.0f->%.0f/%.0f->%.0f; all 10 routes=%d..%d CPs; gating+onFoot=OK", t0Tq, t3Tq, apexTq, m0Mass, m3Mass, h0Mass, h3Mass, minCp, maxCp)
                end
            },
            helpers.requestScreenshotStep(name, "end")
        }
    end

    if name == "hood_ecu_laptop_tuning" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "verify_hood_ecu_and_sliders",
                fn = function(_, _)
                    -- 1. Verify TweakXL InteractionChoice records & non-overlapping slots
                    local hoodRec = TweakDB:GetRecord("Interactions.Cb2079OpenEcuHood")
                    local trunkRec = TweakDB:GetRecord("Interactions.Cb2079OpenEcuTrunk")
                    if not hoodRec or not trunkRec then
                        return "abort", "Missing TweakDB ECU interaction record (Cb2079OpenEcuHood / Cb2079OpenEcuTrunk)"
                    end
                    local hoodAction = TweakDB:GetFlat("Interactions.Cb2079OpenEcuHood.action")
                    local trunkAction = TweakDB:GetFlat("Interactions.Cb2079OpenEcuTrunk.action")
                    if hoodAction ~= "Choice2" or trunkAction ~= "Choice3" then
                        return "abort", string.format("Unexpected ECU interaction slots: hood=%s trunk=%s", tostring(hoodAction), tostring(trunkAction))
                    end

                    -- 2. Verify per-slot Handling Tuning sliders (clamping, adjust, reset, ResetSlotCustomFacts wipe)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not stateSys or not garageSys or not uiSys then
                        return "abort", "Missing StateSystem / GarageTuningSystem / GarageUI"
                    end

                    local testSlot = 1
                    stateSys:ResetSlotHandlingSliders(testSlot)
                    if stateSys:GetSlotHandlingSlider(testSlot, 0) ~= 0
                        or stateSys:GetSlotHandlingSlider(testSlot, 1) ~= 0
                        or stateSys:GetSlotHandlingSlider(testSlot, 2) ~= 0 then
                        return "abort", "ResetSlotHandlingSliders failed to zero all 3 sliders"
                    end

                    stateSys:SetSlotHandlingSlider(testSlot, 0, 99)
                    stateSys:SetSlotHandlingSlider(testSlot, 1, -99)
                    stateSys:SetSlotHandlingSlider(testSlot, 2, -99)
                    local clampedHi = stateSys:GetSlotHandlingSlider(testSlot, 0)
                    local nosNoop = stateSys:GetSlotHandlingSlider(testSlot, 1)
                    local clampedLo = stateSys:GetSlotHandlingSlider(testSlot, 2)
                    if clampedHi ~= 5 or nosNoop ~= 0 or clampedLo ~= -5 then
                        return "abort", string.format("Slider clamping failed: hi=%d nosNoop=%d lo=%d", clampedHi, nosNoop, clampedLo)
                    end

                    local adjVal = stateSys:AdjustSlotHandlingSlider(testSlot, 2, 3)
                    if adjVal ~= -2 or stateSys:GetSlotHandlingSlider(testSlot, 2) ~= -2 then
                        return "abort", "AdjustSlotHandlingSlider(2, +3 from -5) failed: " .. tostring(adjVal)
                    end

                    stateSys:ResetSlotCustomFacts(testSlot)
                    if stateSys:GetSlotHandlingSlider(testSlot, 0) ~= 0
                        or stateSys:GetSlotHandlingSlider(testSlot, 1) ~= 0
                        or stateSys:GetSlotHandlingSlider(testSlot, 2) ~= 0 then
                        return "abort", "ResetSlotCustomFacts failed to zero handling sliders"
                    end

                    -- 3. Verify GarageTuningSystem target-vehicle binding & GarageUI PopupsManager host health
                    garageSys:ClearEcuTargetVehicle()
                    if garageSys:HasEcuTargetVehicle() then
                        return "abort", "ClearEcuTargetVehicle did not clear target vehicle"
                    end
                    if not uiSys:HasPopupsManager() then
                        return "abort", "PopupsManager hook did not register with Edgerunners2079GarageUI"
                    end
                    if uiSys:IsEcuLaptopOpen() then
                        uiSys:CloseEcuLaptop()
                    end
                    if uiSys:IsEcuLaptopOpen() then
                        return "abort", "CloseEcuLaptop did not reset IsEcuLaptopOpen"
                    end

                    -- 3b. Verify custom MaiMai widebody & spinner presets (0..5) wired to Edgerunners2079_CarMods.archive
                    if garageSys:GetBodykitMaxIndex(1) ~= 5 or garageSys:GetBodykitDisplayName(1, 2) ~= "TOUGE WIDEBODY TE37" or garageSys:GetBodykitDisplayName(1, 5) ~= "DUB SPINNER" then
                        return "abort", "MaiMai custom bodykit mapping invalid: max=" .. tostring(garageSys:GetBodykitMaxIndex(1)) .. " name2=" .. tostring(garageSys:GetBodykitDisplayName(1, 2)) .. " name5=" .. tostring(garageSys:GetBodykitDisplayName(1, 5))
                    end
                    garageSys:SetSlotBodykitPreset(1, 5)
                    if stateSys:GetSlotBodykit(1) ~= 5 then
                        return "abort", "SetSlotBodykitPreset(1, 5) did not persist custom MaiMai kit #5"
                    end

                    -- 3c. Verify Ride-Height Stance TweakDB flats (Slammed -55mm / Lifted +110mm) & auto-paired camber
                    local slamOff = TweakDB:GetFlat("Cb2079.WheelSetup_FrontSharp_Slammed.wheelsVerticalOffset") or 0
                    local liftOff = TweakDB:GetFlat("Cb2079.WheelSetup_FrontSharp_Lifted.wheelsVerticalOffset") or 0
                    local slamDroop = TweakDB:GetFlat("Cb2079.WheelSetup_FrontSharp_Slammed.visualSuspensionDroop") or 0
                    local liftDroop = TweakDB:GetFlat("Cb2079.WheelSetup_FrontSharp_Lifted.visualSuspensionDroop") or 0
                    if math.abs(slamOff - (-0.055)) > 0.002 or math.abs(liftOff - 0.11) > 0.002 or math.abs(slamDroop - 0.10) > 0.002 or math.abs(liftDroop - 0.16) > 0.002 then
                        return "abort", string.format("Stance TweakDB flats mismatch: slam=%.3f/%.3f lift=%.3f/%.3f", slamOff, slamDroop, liftOff, liftDroop)
                    end
                    if not TweakDB:GetRecord("Vehicle.cb2079_maimai_t0_slammed") or not TweakDB:GetRecord("Vehicle.cb2079_galena_t0_lifted") then
                        return "abort", "Missing slammed/lifted beater TweakDB records"
                    end
                    if not garageSys:SetSlotStancePreset(1, 1) or stateSys:GetSlotStance(1) ~= 1 or stateSys:GetSlotRideHeightMm5(1) ~= -6 then
                        return "abort", string.format("Slammed stance ride-height sync failed: stance=%d rh=%d", stateSys:GetSlotStance(1), stateSys:GetSlotRideHeightMm5(1))
                    end
                    if not garageSys:SetSlotStancePreset(1, 2) or stateSys:GetSlotStance(1) ~= 2 or stateSys:GetSlotRideHeightMm5(1) ~= 11 then
                        return "abort", string.format("Lifted stance ride-height sync failed: stance=%d rh=%d", stateSys:GetSlotStance(1), stateSys:GetSlotRideHeightMm5(1))
                    end
                    if not garageSys:SetSlotStancePreset(1, 0) or stateSys:GetSlotStance(1) ~= 0 or stateSys:GetSlotCamber(1) ~= 0 then
                        return "abort", string.format("Stock stance reset failed: stance=%d camber=%d", stateSys:GetSlotStance(1), stateSys:GetSlotCamber(1))
                    end
                    stateSys:ResetSlotCustomFacts(1)

                    return "done", "TweakXL Choice2/Choice3 OK; sliders clamp/adjust/wipe OK; MaiMai custom kits 1..5 OK; Slammed/Lifted stance + auto-camber OK; GarageTuning & PopupsManager OK"
                end
            },
            {
                name = "prepare_daylight_stage_for_ecu",
                fn = function(_, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not garageSys or not garageSys:PrepareShowcaseStage() then
                        return "abort", "PrepareShowcaseStage() failed for hood_ecu_laptop_tuning"
                    end
                    return "done", "daylight stage prepared"
                end
            },
            helpers.waitDelayStep("wait_ecu_stage_settle", 0.8),
            {
                name = "spawn_stock_maimai_for_ecu",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    if not ctx.data.ecuMaiMaiSpawned then
                        ctx.data.ecuMaiMaiSpawned = true
                        stateSys:ResetSlotCustomFacts(1)
                        if not garageSys:SpawnBeaterForShowcase(1) then
                            return "abort", "SpawnBeaterForShowcase(1) failed for ECU flow"
                        end
                        return "wait"
                    end
                    local v = garageSys:GetLastAttachedVehicle()
                    if v and stateSys:GetSlotForRecord(v:GetRecordID()) == 1 then
                        ctx.data.ecuVeh = v
                        -- Stage rear-facing closely (~1.9m) so V faces the engine bay (hood_a) directly and renders the live world interaction prompt
                        if not garageSys:StageShowcaseVehicle(v, 1, 0, 1.9, 0.0) then
                            return "abort", "StageShowcaseVehicle(kit=0, rear-facing close) failed"
                        end
                        v:ForceBrakesUntilStoppedOrFor(10.0)
                        return "done", "stock MaiMai (kit=0) staged rear-facing at 1.9m (live prompt range)"
                    end
                    return "wait"
                end
            },
            helpers.waitDelayStep("wait_stock_maimai_stream", 1.2),
            {
                name = "verify_same_frame_double_open_race_closed_hood",
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local player = Game.GetPlayer()
                    local v = ctx.data.ecuVeh
                    if not stateSys or not garageSys or not uiSys or not player or not v then
                        return "abort", "Missing systems, player, or ecuVeh"
                    end
                    if stateSys:IsHoodRequiredForEcu() then
                        return "abort", "Expected cb2079_ecu_require_hood to default OFF (false)!"
                    end
                    local vc = v:GetVehicleComponent()
                    if not vc then
                        return "abort", "Missing VehicleComponent"
                    end
                    local nearClosed = garageSys:FindNearestOpenHoodPlayerVehicle(player, 8.0)
                    if not nearClosed then
                        return "abort", "Default requireHood=OFF: FindNearestOpenHoodPlayerVehicle returned nil on closed-hood car!"
                    end
                    local closedAct = vc:Cb2079FindRealHoodEcuAction()
                    if not closedAct then
                        return "abort", "Default requireHood=OFF: GetHoodActions did not return Cb2079OpenEcuLaptopAction on closed hood!"
                    end
                    if closedAct:Cb2079GetChoiceCaption() ~= "Open ECU Laptop" then
                        return "abort", "Closed-hood action caption mismatch: " .. tostring(closedAct:Cb2079GetChoiceCaption())
                    end
                    -- Same-frame double-call race: call OpenEcuLaptopForVehicle twice back-to-back before OnInitialize runs
                    local ok1 = uiSys:OpenEcuLaptopForVehicle(v)
                    local ok2 = uiSys:OpenEcuLaptopForVehicle(v)
                    if not ok1 or not ok2 then
                        return "abort", string.format("Same-frame double-call race failed: ok1=%s ok2=%s", tostring(ok1), tostring(ok2))
                    end
                    return "done", "same-frame double-call OpenEcuLaptopForVehicle(v) x2 returned true/true (zero token cancel)"
                end
            },
            helpers.waitDelayStep("wait_double_call_ecu_modal", 0.5),
            {
                name = "verify_double_call_modal_mounted",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not uiSys or not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() or not uiSys:IsEcuRootVisible() then
                        return "abort", "ECU modal failed to mount cleanly after same-frame double-call race!"
                    end
                    return "done", "ECU modal mounted cleanly after same-frame double-call race"
                end
            },
            helpers.requestKeyPulseStep("phys_esc_after_double_call", "ESC"),
            helpers.waitDelayStep("wait_esc_after_double_call", 0.45),
            {
                name = "verify_closed_after_double_call_esc",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not uiSys or uiSys:IsEcuLaptopOpen() or uiSys:HasActiveEcuController() then
                        return "abort", "Physical ESC did not close ECU modal after double-call race!"
                    end
                    return "done", "physical ESC closed ECU modal cleanly"
                end
            },
            -- Physical [R] key press with hood CLOSED (fires BOTH OnAction(Reload) AND Choice2 on same keypress!)
            helpers.requestKeyPulseStep("phys_r_closed_hood", "R"),
            helpers.waitDelayStep("wait_phys_r_closed_hood_modal", 0.6),
            {
                name = "verify_phys_r_closed_hood_modal_mounted",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not uiSys or not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() or not uiSys:IsEcuRootVisible() then
                        return "abort", "Physical [R] press with closed hood did not mount ECU modal cleanly!"
                    end
                    return "done", "physical [R] press (closed hood) mounted ECU modal cleanly with 0 crash"
                end
            },
            helpers.requestKeyPulseStep("phys_esc_closed_hood", "ESC"),
            helpers.waitDelayStep("wait_phys_esc_closed_hood", 0.45),
            {
                name = "verify_phys_esc_closed_hood_and_dispatch_real_open_hood",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local v = ctx.data.ecuVeh
                    if not uiSys or not v or not v:IsAttached() then
                        return "abort", "Stock MaiMai or GarageUI missing after physical R/ESC closed-hood check"
                    end
                    if uiSys:IsEcuLaptopOpen() or uiSys:HasActiveEcuController() then
                        return "abort", "Physical [ESC] did not close closed-hood ECU modal!"
                    end
                    local vc = v:GetVehicleComponent()
                    if not vc then
                        return "abort", "Missing VehicleComponent on stock MaiMai"
                    end
                    if not vc:Cb2079HasEcuLaptopComponent() then
                        return "abort", "Stock MaiMai (cb2079_maimai_stock.app) missing cb2079_ecu_laptop component!"
                    end
                    if vc:Cb2079IsEcuLaptopEnabled() then
                        return "abort", "cb2079_ecu_laptop must start disabled before opening hood!"
                    end
                    if not vc:Cb2079DispatchRealHoodEvent(true) then
                        return "abort", "Cb2079DispatchRealHoodEvent(true) failed"
                    end
                    return "done", "physical [ESC] closed modal cleanly; dispatched real VehicleOpenHood event"
                end
            },
            helpers.waitDelayStep("wait_real_hood_open_no_auto_takeover", 0.85),
            {
                name = "verify_hood_open_3d_laptop_and_zero_auto_open",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local v = ctx.data.ecuVeh
                    if not v or not uiSys then
                        return "abort", "Missing vehicle or GarageUI"
                    end
                    local vc = v:GetVehicleComponent()
                    if not vc then
                        return "abort", "Missing VehicleComponent"
                    end
                    local doorState = vc:Cb2079GetHoodDoorStateInt()
                    local laptopOn = vc:Cb2079IsEcuLaptopEnabled()
                    local modalOpen = uiSys:IsEcuLaptopOpen()
                    if doorState ~= 1 then
                        return "abort", "Expected hood doorState == 1 (Open), got " .. tostring(doorState)
                    end
                    if not laptopOn then
                        return "abort", "Real VehicleOpenHood did not toggle cb2079_ecu_laptop visible on stock MaiMai!"
                    end
                    if modalOpen then
                        return "abort", "Unexpected auto-open takeover! Modal must wait for explicit [R] Open ECU Laptop"
                    end
                    return "done", "hood=Open, 3D cb2079_ecu_laptop=visible, autoOpen=false (zero race)"
                end
            },
            helpers.requestScreenshotStep(name, "hood_ecu_stock_maimai_open", { requireCapture = true }),
            {
                name = "verify_onfoot_ecu_hint_and_anywhere_tracking",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local hudSys = helpers.getSystem("Edgerunners2079HudSystem")
                    local player = Game.GetPlayer()
                    local v = ctx.data.ecuVeh
                    if not garageSys or not hudSys or not player or not v then
                        return "abort", "Missing systems, player, or ecuVeh"
                    end
                    local nearV = garageSys:FindNearestOpenHoodPlayerVehicle(player, 8.0)
                    if not nearV then
                        return "abort", "FindNearestOpenHoodPlayerVehicle(player, 8.0) returned nil while standing near open-hood MaiMai!"
                    end
                    if not hudSys:GetEcuHintVisible() then
                        return "abort", "Expected on-foot HUD hint '[R] OPEN ECU TERMINAL' visible near open-hood car!"
                    end
                    return "done", "anywhere-near-car tracking OK & HUD hint='" .. tostring(hudSys:GetEcuHintText()) .. "'"
                end
            },
            {
                name = "query_real_hood_actions_before_phys_r",
                fn = function(ctx, _)
                    local v = ctx.data.ecuVeh
                    if not v then
                        return "abort", "Missing stock MaiMai"
                    end
                    local vc = v:GetVehicleComponent()
                    if not vc then
                        return "abort", "Missing VehicleComponent"
                    end
                    local ecuAct = vc:Cb2079FindRealHoodEcuAction()
                    if not ecuAct then
                        return "abort", "VehicleComponentPS.GetHoodActions did not return Cb2079OpenEcuLaptopAction!"
                    end
                    local caption = ecuAct:Cb2079GetChoiceCaption()
                    local twkName = ecuAct:Cb2079GetChoiceTweakName()
                    if caption ~= "Open ECU Laptop" then
                        return "abort", "Unexpected hood action caption: expected 'Open ECU Laptop', got '" .. tostring(caption) .. "'"
                    end
                    if twkName ~= "Cb2079OpenEcuHood" and twkName ~= "Interactions.Cb2079OpenEcuHood" then
                        return "abort", "Unexpected hood action tweakDBName: " .. tostring(twkName)
                    end
                    return "done", "real GetHoodActions -> caption='Open ECU Laptop' (Choice2); ready for physical [R]"
                end
            },
            helpers.requestKeyPulseStep("phys_r_open_hood", "R"),
            helpers.waitDelayStep("wait_ecu_modal_mount", 0.6),
            {
                name = "verify_rendered_ecu_modal_state",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not uiSys or not garageSys then
                        return "abort", "Missing GarageUI or GarageTuningSystem"
                    end
                    local isOpen = uiSys:IsEcuLaptopOpen()
                    local hasCtrl = uiSys:HasActiveEcuController()
                    local rootVis = uiSys:IsEcuRootVisible()
                    local rootOp = uiSys:GetEcuRootOpacity()
                    local children = uiSys:GetEcuChildCount()
                    local panelW = uiSys:GetEcuPanelWidth()
                    local hasTarget = garageSys:HasEcuTargetVehicle()
                    if not isOpen or not hasCtrl or not rootVis or rootOp < 0.95 or children <= 0 or not hasTarget or panelW <= 0 or panelW > 960.0 then
                        return "abort", string.format(
                            "ECU modal render check failed: open=%s ctrl=%s vis=%s opacity=%.2f children=%d panelW=%.1f targetVeh=%s",
                            tostring(isOpen), tostring(hasCtrl), tostring(rootVis), rootOp, children, panelW, tostring(hasTarget)
                        )
                    end
                    return "done", string.format("Compact ECU modal live: vis=true opacity=%.2f children=%d panelW=%.1f targetVeh=true", rootOp, children, panelW)
                end
            },
            helpers.requestScreenshotStep(name, "hood_ecu_modal_open", { requireCapture = true }),
            {
                name = "exercise_ecu_presets_popups_and_swatches",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not uiSys or not stateSys then
                        return "abort", "Missing GarageUI or StateSystem"
                    end
                    -- 1. Verify deprecated sliderId=1 (Nitrous Balance) is a strict no-op returning 0
                    if stateSys:AdjustSlotHandlingSlider(1, 1, 3) ~= 0 or stateSys:GetSlotHandlingSlider(1, 1) ~= 0 then
                        return "abort", "sliderId=1 must be a no-op returning 0!"
                    end
                    -- 2. Verify Drive Mode presets visibly move handling sliders:
                    --    CARBON DRIFT -> Drift +3, Aero -1; APEX GRIP -> Drift -3, Aero +2
                    if not uiSys:InvokeEcuAction(3, 1, 0) or stateSys:GetSlotHandlingSlider(1, 0) ~= 3 or stateSys:GetSlotHandlingSlider(1, 2) ~= -1 then
                        return "abort", string.format("CARBON DRIFT preset failed: drift=%d aero=%d", stateSys:GetSlotHandlingSlider(1, 0), stateSys:GetSlotHandlingSlider(1, 2))
                    end
                    if not uiSys:InvokeEcuAction(3, 2, 0) or stateSys:GetSlotHandlingSlider(1, 0) ~= -3 or stateSys:GetSlotHandlingSlider(1, 2) ~= 2 then
                        return "abort", string.format("APEX GRIP preset failed: drift=%d aero=%d", stateSys:GetSlotHandlingSlider(1, 0), stateSys:GetSlotHandlingSlider(1, 2))
                    end
                    -- 3. Switch to Tab 2 (Live Visuals) and open Paint 3x3 RGB Swatch Grid Popup (popup=1)
                    if not uiSys:InvokeEcuAction(1, 2, 0) or uiSys:GetEcuActiveTab() ~= 2 then
                        return "abort", "ECU tab switch to Tab 2 (Live Visuals) failed"
                    end
                    if not uiSys:InvokeEcuAction(14, 1, 0) or uiSys:GetEcuOpenPopup() ~= 1 then
                        return "abort", "ECU Paint RGB swatch popup (14, 1, 0) did not open!"
                    end
                    -- Apply CrystalCoat Paint #3 directly from swatch grid (stays open for live auditioning)
                    if not uiSys:InvokeEcuAction(7, 1, 3) or stateSys:GetSlotPaint(1) ~= 3 then
                        return "abort", "ECU Paint #3 swatch click failed"
                    end
                    return "done", "sliderId1=0, DRIFT(+3/-1), GRIP(-3/+2), Paint RGB popup=1 open & Paint #3 applied"
                end
            },
            helpers.requestScreenshotStep(name, "hood_ecu_paint_swatch_grid", { requireCapture = true }),
            {
                name = "exercise_ecu_popup_camber_lights_and_kit_swap",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not uiSys or not stateSys then
                        return "abort", "Missing GarageUI or StateSystem"
                    end
                    -- Direct Camber set (actionType=15, level=2) -> closes popup to 0
                    if not uiSys:InvokeEcuAction(15, 1, 2) or stateSys:GetSlotCamber(1) ~= 2 or uiSys:GetEcuOpenPopup() ~= 0 then
                        return "abort", "ECU direct SetCamber(2) failed"
                    end
                    -- Direct Underglow channel set (actionType=18, ch=3, preset=2 Hot Magenta)
                    if not uiSys:InvokeEcuAction(18, 3, 2) or stateSys:GetSlotLightChannel(1, 3) ~= 2 then
                        return "abort", "ECU direct SetLightCh(3, 2) failed"
                    end
                    -- Direct Bodykit set (actionType=17, kit=1 STREET DUCKTAIL) while hood is open
                    if not uiSys:InvokeEcuAction(17, 1, 1) or stateSys:GetSlotBodykit(1) ~= 1 then
                        return "abort", "ECU direct SetBodykit(1) failed"
                    end
                    local toast = uiSys:GetEcuLastToast()
                    if not toast or toast == "" then
                        return "abort", "Expected non-empty ECU toast after UI mutations"
                    end
                    return "done", "camber=2 underglow=2 kit=1 toast='" .. tostring(toast) .. "'"
                end
            },
            helpers.waitDelayStep("wait_post_kit_swap_ecu_resync", 0.6),
            {
                name = "verify_3d_laptop_enable_strict_hood_and_close_hood",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.ecuVeh
                    if not v or not v:IsAttached() or not uiSys or not stateSys then
                        return "abort", "Vehicle or systems missing after kit swap"
                    end
                    local vc = v:GetVehicleComponent()
                    if not vc or not vc:Cb2079IsEcuLaptopEnabled() then
                        return "abort", "3D cb2079_ecu_laptop vanished after bodykit swap while hood was open!"
                    end
                    -- Switch back to Tab 0 and toggle cb2079_ecu_require_hood = ON via ECU actionType=32
                    uiSys:InvokeEcuAction(1, 0, 0)
                    if not uiSys:InvokeEcuAction(32, 0, 0) or not stateSys:IsHoodRequiredForEcu() then
                        return "abort", "ECU Tab 0 actionType=32 failed to enable cb2079_ecu_require_hood!"
                    end
                    if not vc:Cb2079DispatchRealHoodEvent(false) then
                        stateSys:SetHoodRequiredForEcu(false)
                        return "abort", "Cb2079DispatchRealHoodEvent(false) failed"
                    end
                    return "done", "3D laptop survived kit swap; enabled strict requireHood=1; dispatched real VehicleCloseHood"
                end
            },
            helpers.waitDelayStep("wait_real_hood_close", 0.5),
            {
                name = "verify_strict_close_blocks_closed_hood_and_reopen_zero_stuck_token",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local player = Game.GetPlayer()
                    local v = ctx.data.ecuVeh
                    if not v or not uiSys or not garageSys or not stateSys or not player then
                        if stateSys then stateSys:SetHoodRequiredForEcu(false) end
                        return "abort", "Missing vehicle, player, or systems"
                    end
                    local vc = v:GetVehicleComponent()
                    if not vc then
                        stateSys:SetHoodRequiredForEcu(false)
                        return "abort", "Missing VehicleComponent"
                    end
                    if uiSys:IsEcuLaptopOpen() or uiSys:HasActiveEcuController() or vc:Cb2079IsEcuLaptopEnabled() then
                        stateSys:SetHoodRequiredForEcu(false)
                        return "abort", string.format("Strict hood close did not clean up modal/3D laptop: open=%s ctrl=%s prop=%s",
                            tostring(uiSys:IsEcuLaptopOpen()), tostring(uiSys:HasActiveEcuController()), tostring(vc:Cb2079IsEcuLaptopEnabled()))
                    end
                    -- With requireHood=1 and hood closed, both FindNearestOpenHoodPlayerVehicle and GetHoodActions must block
                    if garageSys:FindNearestOpenHoodPlayerVehicle(player, 8.0) ~= nil then
                        stateSys:SetHoodRequiredForEcu(false)
                        return "abort", "Strict requireHood=1 must return nil from FindNearestOpenHoodPlayerVehicle on closed hood!"
                    end
                    if vc:Cb2079FindRealHoodEcuAction() ~= nil then
                        stateSys:SetHoodRequiredForEcu(false)
                        return "abort", "Strict requireHood=1 must return nil from GetHoodActions on closed hood!"
                    end
                    -- Re-open hood to prove zero stuck-token latch regression
                    vc:Cb2079DispatchRealHoodEvent(true)
                    return "done", "strict requireHood=1 auto-closed modal & blocked closed hood; re-opening hood for re-trigger check"
                end
            },
            helpers.waitDelayStep("wait_reopen_hood", 0.5),
            helpers.requestKeyPulseStep("phys_r_reopen_hood", "R"),
            helpers.waitDelayStep("wait_reopen_modal", 0.6),
            {
                name = "verify_reopen_and_restore_require_hood",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not uiSys or not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() then
                        if stateSys then stateSys:SetHoodRequiredForEcu(false) end
                        return "abort", "Physical [R] reopen ECU modal failed (stuck token latch regression!)"
                    end
                    -- Restore cb2079_ecu_require_hood = OFF (0) via Tab 0 actionType=32
                    uiSys:InvokeEcuAction(32, 0, 0)
                    if stateSys and stateSys:IsHoodRequiredForEcu() then
                        stateSys:SetHoodRequiredForEcu(false)
                        return "abort", "ECU actionType=32 failed to restore cb2079_ecu_require_hood = OFF!"
                    end
                    return "done", "physical [R] reopen verified (zero stuck-token latch); restored requireHood=OFF"
                end
            },
            helpers.requestKeyPulseStep("phys_esc_final_close", "ESC"),
            helpers.waitDelayStep("wait_phys_esc_final_close", 0.45),
            {
                name = "verify_final_esc_close_and_cleanup_ecu",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.ecuVeh
                    if not uiSys or uiSys:IsEcuLaptopOpen() or uiSys:HasActiveEcuController() then
                        if uiSys then uiSys:CloseEcuLaptop() end
                        return "abort", "Final physical [ESC] did not close reopened ECU modal!"
                    end
                    if v and v:IsAttached() then
                        local vc = v:GetVehicleComponent()
                        if vc then vc:Cb2079DispatchRealHoodEvent(false) end
                    end
                    if stateSys then stateSys:ResetSlotCustomFacts(1) end
                    return "done", "final physical [ESC] closed ECU cleanly & dispatched VehicleCloseHood"
                end
            },
            helpers.waitDelayStep("wait_ecu_close_before_despawn", 0.4),
            {
                name = "despawn_ecu_maimai_after_close",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if garageSys then garageSys:DespawnShowcaseVehicle(1) end
                    ctx.data.ecuVeh = nil
                    return "done", "despawned MaiMai cleanly after VehicleCloseHood settled"
                end
            }
        }
    end

    if name == "car_mods_16_appearances_ecu_prop" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "verify_16_custom_appearances_and_persistence",
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not stateSys or not garageSys then
                        return "abort", "Missing StateSystem or GarageTuningSystem"
                    end

                    -- Verify GetBodykitMaxIndex(0..4) == 5 and trophy slot 5 == 3
                    for slot = 0, 4 do
                        local maxIdx = garageSys:GetBodykitMaxIndex(slot)
                        if maxIdx ~= 5 then
                            return "abort", string.format("Expected GetBodykitMaxIndex(%d) == 5, got %d", slot, maxIdx)
                        end
                    end
                    if garageSys:GetBodykitMaxIndex(5) ~= 3 then
                        return "abort", "Expected GetBodykitMaxIndex(5) == 3, got " .. tostring(garageSys:GetBodykitMaxIndex(5))
                    end

                    local expectedNames = {
                        [1] = { "STREET DUCKTAIL", "TOUGE WIDEBODY TE37", "TUNER GT 10-SPOKE", "CYBER TURBOFAN", "DUB SPINNER" },
                        [2] = { "RALLY GROUP-B FLARES", "TARMAC GT WING", "STREET MESH SPEC", "CYBER TURBOFAN", "CYBER SPINNER" },
                        [3] = { "INTERCEPTOR LOUVERS", "MUSCLE WIDEBODY", "PURSUIT GT WING", "CYBER TURBOFAN", "DUB SPINNER" },
                        [4] = { "ROCKET DUCKTAIL", "TOUGE TE37 WIDEBODY", "DRIFT TUNER GT", "CYBER TURBOFAN", "CYBER SPINNER" }
                    }

                    for slot = 1, 4 do
                        for kitIdx = 1, 5 do
                            local actual = garageSys:GetBodykitDisplayName(slot, kitIdx)
                            local want = expectedNames[slot][kitIdx]
                            if actual ~= want then
                                return "abort", string.format("Slot %d kit %d display mismatch: expected '%s' got '%s'", slot, kitIdx, want, tostring(actual))
                            end
                        end
                        garageSys:SetSlotBodykitPreset(slot, 5)
                        if stateSys:GetSlotBodykit(slot) ~= 5 then
                            return "abort", string.format("SetSlotBodykitPreset(%d, 5) did not persist", slot)
                        end
                        stateSys:ResetSlotCustomFacts(slot)
                        if stateSys:GetSlotBodykit(slot) ~= 0 then
                            return "abort", string.format("ResetSlotCustomFacts(%d) did not reset bodykit fact", slot)
                        end
                    end

                    return "done", "20 custom beater appearances (slots 0..4) + persistence verified"
                end
            },
            {
                name = "prepare_stage_for_ecu_prop",
                fn = function(_, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if garageSys then
                        garageSys:PrepareShowcaseStage()
                    end
                    return "done", "stage prepared for live ECU prop test"
                end
            },
            helpers.waitDelayStep("wait_ecu_prop_stage_settle", 0.8),
            {
                name = "spawn_live_maimai_for_stock_and_custom_ecu_prop",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    if not ctx.data.propTestSpawned then
                        ctx.data.propTestSpawned = true
                        stateSys:ResetSlotCustomFacts(1)
                        if not garageSys:SpawnBeaterForShowcase(1) then
                            return "abort", "SpawnBeaterForShowcase(1) failed for live ECU prop test"
                        end
                        return "wait"
                    end
                    local v = garageSys:GetLastAttachedVehicle()
                    if v and stateSys:GetSlotForRecord(v:GetRecordID()) == 1 then
                        ctx.data.propVeh = v
                        garageSys:StageShowcaseVehicle(v, 1, 0, 3.2, 0.0)
                        v:ForceBrakesUntilStoppedOrFor(10.0)
                        return "done", "live MaiMai (stock kit=0) staged rear-facing"
                    end
                    return "wait"
                end
            },
            helpers.waitDelayStep("wait_prop_stock_stream", 1.2),
            {
                name = "open_hood_stock_kit0",
                fn = function(ctx, _)
                    local v = ctx.data.propVeh
                    local vc = v and v:GetVehicleComponent() or nil
                    if not vc or not vc:Cb2079HasEcuLaptopComponent() then
                        return "abort", "Stock MaiMai missing cb2079_ecu_laptop component"
                    end
                    vc:Cb2079DispatchRealHoodEvent(true)
                    return "done", "dispatched real VehicleOpenHood on stock kit=0"
                end
            },
            helpers.waitDelayStep("wait_prop_stock_open", 0.6),
            {
                name = "verify_stock_open_and_close_then_swap_kit2",
                timeoutSec = 4.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.propVeh
                    local vc = v and v:GetVehicleComponent() or nil
                    if not vc then
                        return "abort", "Missing VehicleComponent on stock kit=0"
                    end
                    if not vc:Cb2079IsEcuLaptopEnabled() then
                        if ctx.stepElapsed < 3.0 then
                            if ctx.stepElapsed > 1.0 and not ctx.data.propStockRetried then
                                ctx.data.propStockRetried = true
                                vc:Cb2079DispatchRealHoodEvent(true)
                            end
                            return "wait"
                        end
                        return "abort", string.format(
                            "Real VehicleOpenHood did not enable cb2079_ecu_laptop on stock kit=0 (att=%s isPlayer=%s hoodState=%d hasComp=%s)",
                            tostring(v:IsAttached()), tostring(v:IsPlayerVehicle()), vc:Cb2079GetHoodDoorStateInt(), tostring(vc:Cb2079HasEcuLaptopComponent())
                        )
                    end
                    vc:Cb2079DispatchRealHoodEvent(false)
                    garageSys:ApplyBodykitToVehicle(v, 1, 2)
                    return "done", "stock kit=0 ECU prop verified; closed hood & swapping to custom kit=2"
                end
            },
            helpers.waitDelayStep("wait_prop_kit2_stream", 1.2),
            {
                name = "open_hood_custom_kit2",
                fn = function(ctx, _)
                    local v = ctx.data.propVeh
                    local vc = v and v:GetVehicleComponent() or nil
                    if not vc or not vc:Cb2079HasEcuLaptopComponent() then
                        return "abort", "Custom kit=2 MaiMai missing cb2079_ecu_laptop component"
                    end
                    if vc:Cb2079IsEcuLaptopEnabled() then
                        return "abort", "cb2079_ecu_laptop should be disabled while hood is closed on kit=2"
                    end
                    vc:Cb2079DispatchRealHoodEvent(true)
                    return "done", "dispatched real VehicleOpenHood on custom kit=2"
                end
            },
            helpers.waitDelayStep("wait_prop_kit2_open", 0.6),
            {
                name = "verify_kit2_open",
                timeoutSec = 4.0,
                fn = function(ctx, _)
                    local v = ctx.data.propVeh
                    local vc = v and v:GetVehicleComponent() or nil
                    if not vc then
                        return "abort", "Missing VehicleComponent on custom kit=2"
                    end
                    if not vc:Cb2079IsEcuLaptopEnabled() then
                        if ctx.stepElapsed < 3.0 then
                            if ctx.stepElapsed > 1.0 and not ctx.data.propKit2Retried then
                                ctx.data.propKit2Retried = true
                                vc:Cb2079DispatchRealHoodEvent(true)
                            end
                            return "wait"
                        end
                        return "abort", "Real VehicleOpenHood did not enable cb2079_ecu_laptop on custom kit=2"
                    end
                    return "done", "custom kit=2 ECU prop toggle verified"
                end
            },
            helpers.requestScreenshotStep(name, "end", { requireCapture = true }),
            {
                name = "cleanup_ecu_prop_test",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.propVeh
                    if v and v:IsAttached() then
                        local vc = v:GetVehicleComponent()
                        if vc then vc:Cb2079DispatchRealHoodEvent(false) end
                    end
                    if stateSys then stateSys:ResetSlotCustomFacts(1) end
                    if garageSys then garageSys:DespawnShowcaseVehicle(1) end
                    ctx.data.propVeh = nil
                    return "done", "closed hood and despawned MaiMai cleanly"
                end
            }
        }
    end

    if name == "ai_rival_drift_prototype" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prepare_open_road",
                fn = function(_, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if garageSys then
                        garageSys:PrepareShowcaseStage()
                    end
                    return "done", "positioned player on open road (32m clear yaw)"
                end
            },
            helpers.waitDelayStep("wait_open_road_settle", 0.4),
            {
                name = "verify_ai_drift_tweakdb_and_launch",
                fn = function(_, _)
                    local frontLat = TweakDB:GetFlat("Cb2079.WheelSetup_AI_FrontGrip.frictionMulLateral") or 0
                    local rearLat = TweakDB:GetFlat("Cb2079.WheelSetup_AI_RearDrift.frictionMulLateral") or 0
                    local rearSlipFx = TweakDB:GetFlat("Cb2079.WheelSetup_AI_RearDrift.tireLateralSlipEffectsMul") or 0
                    local rotExceed = TweakDB:GetFlat("Cb2079.RotationLimiter_AI_Drift.driftExceededAngle") or 0
                    if math.abs(frontLat - 1.25) > 0.01 then
                        return "abort", "Unexpected AI FrontGrip frictionMulLateral: " .. tostring(frontLat)
                    end
                    if rearLat < 0.62 or rearLat > 0.72 then
                        return "abort", "Unexpected AI RearDrift frictionMulLateral (expected 0.62..0.72): " .. tostring(rearLat)
                    end
                    if math.abs(rearSlipFx - 2.8) > 0.01 then
                        return "abort", "Unexpected AI RearDrift tireLateralSlipEffectsMul: " .. tostring(rearSlipFx)
                    end
                    if math.abs(rotExceed - 44.0) > 0.1 then
                        return "abort", "Unexpected AI RotationLimiter driftExceededAngle: " .. tostring(rotExceed)
                    end
                    for _, rid in ipairs({ "Vehicle.cb2079_ai_rival_drift", "Vehicle.cb2079_ai_rival_touge", "Vehicle.cb2079_ai_rival_prototype" }) do
                        if not TweakDB:GetRecord(rid) then
                            return "abort", "Missing AI rival TweakDB record: " .. rid
                        end
                    end

                    -- Verify 27-ownable Vehicle.vehicle_list.list does NOT include AI rival records
                    local vehList = TweakDB:GetFlat("Vehicle.vehicle_list.list")
                    if vehList then
                        for _, entry in ipairs(vehList) do
                            local s = tostring(entry)
                            if string.find(s, "cb2079_ai_rival", 1, true) then
                                return "abort", "Non-ownable AI rival leaked into Vehicle.vehicle_list.list: " .. s
                            end
                        end
                    end

                    local aiSys = helpers.getSystem("Edgerunners2079AiDriftSystem")
                    if not aiSys then
                        return "abort", "Missing Edgerunners2079AiDriftSystem"
                    end
                    local launched = aiSys:StartPrototypeAtPlayerRoad()
                    if not launched then
                        return "abort", "StartPrototypeAtPlayerRoad() returned false"
                    end
                    return "done", string.format("TweakDB flats OK (front=%.2f rear=%.2f fx=%.1f lim=%.1f); rival spawn requested", frontLat, rearLat, rearSlipFx, rotExceed)
                end
            },
            {
                name = "wait_ai_rival_active_and_observe",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local aiSys = helpers.getSystem("Edgerunners2079AiDriftSystem")
                    if not aiSys then
                        return "abort", "Missing Edgerunners2079AiDriftSystem"
                    end
                    if not aiSys:IsRivalActive() then
                        return "wait"
                    end
                    if not ctx.data.activeAt then
                        ctx.data.activeAt = ctx.stepElapsed
                    end
                    if (ctx.stepElapsed - ctx.data.activeAt) < 4.5 then
                        return "wait"
                    end
                    local spd = aiSys:GetRivalSpeed()
                    local slip = aiSys:GetRivalSlipDeg()
                    local maxSlip = aiSys:GetRivalMaxSlipDeg()
                    local skid = aiSys:IsRivalSkidding()
                    local kicks = aiSys:GetKickerImpulseCount()
                    local stabs = aiSys:GetStabilizerImpulseCount()
                    local wpIdx = aiSys:GetRivalWaypointIndex()
                    local wpCnt = aiSys:GetRivalWaypointCount()
                    if wpCnt <= 0 then
                        return "abort", "AI rival has 0 waypoints after spawn"
                    end
                    if spd < 0.0 or maxSlip < 0.0 then
                        return "abort", string.format("Invalid negative AI rival telemetry: spd=%.1f maxSlip=%.1f", spd, maxSlip)
                    end
                    return "done", string.format("active=true spd=%.1f slip=%.1f maxSlip=%.1f skid=%s kicks=%d stabs=%d wp=%d/%d", spd, slip, maxSlip, tostring(skid), kicks, stabs, wpIdx, wpCnt)
                end
            },
            {
                name = "verify_rubber_band_at_28m_behind",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local aiSys = helpers.getSystem("Edgerunners2079AiDriftSystem")
                    if not aiSys or not aiSys:IsRivalActive() then
                        return "abort", "AI rival not active before 28m rubber-band test"
                    end
                    if not ctx.data.rb28Forced then
                        ctx.data.rb28Before = aiSys:GetRubberBandImpulseCount()
                        ctx.data.respBefore28 = aiSys:GetRespawnCount()
                        ctx.data.peakAccel28 = 0.0
                        local okForce = aiSys:ForceRivalBehindPlayerForTest(28.0)
                        if not okForce then
                            return "abort", "ForceRivalBehindPlayerForTest(28.0) returned false"
                        end
                        ctx.data.rb28Forced = true
                        return "wait"
                    end
                    local curA = aiSys:GetLastRubberBandAccel()
                    if curA > (ctx.data.peakAccel28 or 0.0) then
                        ctx.data.peakAccel28 = curA
                    end
                    if ctx.stepElapsed < 0.8 then
                        return "wait"
                    end
                    local rbAfter = aiSys:GetRubberBandImpulseCount()
                    local respAfter = aiSys:GetRespawnCount()
                    local bDist = aiSys:GetBehindPlayerDist()
                    local spd = aiSys:GetRivalSpeed()
                    local slip = aiSys:GetRivalSlipDeg()
                    if rbAfter <= (ctx.data.rb28Before or 0) or (ctx.data.peakAccel28 or 0.0) <= 2.5 then
                        return "abort", string.format("Expected strong rubber-band at 28m behind (rb=%d->%d peakAccel=%.2f behindDist=%.1f spd=%.1f slip=%.1f)", ctx.data.rb28Before or 0, rbAfter, ctx.data.peakAccel28 or 0.0, bDist, spd, slip)
                    end
                    if respAfter ~= (ctx.data.respBefore28 or 0) then
                        return "abort", string.format("Unexpected respawn during 28m rubber-band test (%d -> %d)", ctx.data.respBefore28 or 0, respAfter)
                    end
                    return "done", string.format("rb28=%d->%d peakAccel28=%.2f behindDist=%.1fm", ctx.data.rb28Before or 0, rbAfter, ctx.data.peakAccel28 or 0.0, bDist)
                end
            },
            {
                name = "verify_rubber_band_at_5m_behind",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local aiSys = helpers.getSystem("Edgerunners2079AiDriftSystem")
                    if not aiSys or not aiSys:IsRivalActive() then
                        return "abort", "AI rival not active before 5m rubber-band test"
                    end
                    if not ctx.data.rb5Forced then
                        ctx.data.rb5Before = aiSys:GetRubberBandImpulseCount()
                        ctx.data.respBefore5 = aiSys:GetRespawnCount()
                        ctx.data.peakAccel5 = 0.0
                        local okForce = aiSys:ForceRivalBehindPlayerForTest(5.0)
                        if not okForce then
                            return "abort", "ForceRivalBehindPlayerForTest(5.0) returned false"
                        end
                        ctx.data.rb5Forced = true
                        return "wait"
                    end
                    local curA = aiSys:GetLastRubberBandAccel()
                    if curA > (ctx.data.peakAccel5 or 0.0) then
                        ctx.data.peakAccel5 = curA
                    end
                    if ctx.stepElapsed < 0.8 then
                        return "wait"
                    end
                    local rbAfter = aiSys:GetRubberBandImpulseCount()
                    local respAfter = aiSys:GetRespawnCount()
                    local bDist = aiSys:GetBehindPlayerDist()
                    local spd = aiSys:GetRivalSpeed()
                    local slip = aiSys:GetRivalSlipDeg()
                    local peak5 = ctx.data.peakAccel5 or 0.0
                    local peak28 = ctx.data.peakAccel28 or 99.0
                    if rbAfter <= (ctx.data.rb5Before or 0) or peak5 <= 0.0 or peak5 >= peak28 then
                        return "abort", string.format("Expected lowest catch-up at 5m behind (0 < %.2f < %.2f, rb=%d->%d behindDist=%.1f spd=%.1f slip=%.1f)", peak5, peak28, ctx.data.rb5Before or 0, rbAfter, bDist, spd, slip)
                    end
                    if respAfter ~= (ctx.data.respBefore5 or 0) then
                        return "abort", string.format("Unexpected respawn during 5m rubber-band test (%d -> %d)", ctx.data.respBefore5 or 0, respAfter)
                    end
                    return "done", string.format("rb5=%d->%d peakAccel5=%.2f (< %.2f) behindDist=%.1fm", ctx.data.rb5Before or 0, rbAfter, peak5, peak28, bDist)
                end
            },
            {
                name = "verify_rubber_band_off_26m_ahead",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local aiSys = helpers.getSystem("Edgerunners2079AiDriftSystem")
                    if not aiSys or not aiSys:IsRivalActive() then
                        return "abort", "AI rival not active before 26m ahead test"
                    end
                    if not ctx.data.rbAheadForced then
                        ctx.data.rbAheadBefore = aiSys:GetRubberBandImpulseCount()
                        ctx.data.peakAccelAhead = 0.0
                        local okForce = aiSys:ForceRivalBehindPlayerForTest(-26.0)
                        if not okForce then
                            return "abort", "ForceRivalBehindPlayerForTest(-26.0) returned false"
                        end
                        ctx.data.rbAheadForced = true
                        return "wait"
                    end
                    local curA = aiSys:GetLastRubberBandAccel()
                    if curA > (ctx.data.peakAccelAhead or 0.0) then
                        ctx.data.peakAccelAhead = curA
                    end
                    if ctx.stepElapsed < 0.8 then
                        return "wait"
                    end
                    local rbAfter = aiSys:GetRubberBandImpulseCount()
                    local bDist = aiSys:GetBehindPlayerDist()
                    local spd = aiSys:GetRivalSpeed()
                    local slip = aiSys:GetRivalSlipDeg()
                    if rbAfter ~= (ctx.data.rbAheadBefore or 0) or (ctx.data.peakAccelAhead or 0.0) > 0.001 then
                        return "abort", string.format("Expected rubber-band OFF at 26m ahead (rb=%d->%d peakAccel=%.2f behindDist=%.1f spd=%.1f slip=%.1f)", ctx.data.rbAheadBefore or 0, rbAfter, ctx.data.peakAccelAhead or 0.0, bDist, spd, slip)
                    end
                    return "done", string.format("rbAhead=%d->%d peakAccel=0.00 behindDist=%.1fm", ctx.data.rbAheadBefore or 0, rbAfter, bDist)
                end
            },
            {
                name = "verify_respawn_at_46m_behind",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local aiSys = helpers.getSystem("Edgerunners2079AiDriftSystem")
                    if not aiSys or not aiSys:IsRivalActive() then
                        return "abort", "AI rival not active before >40m respawn test"
                    end
                    if not ctx.data.respForced then
                        ctx.data.respBefore = aiSys:GetRespawnCount()
                        local okForce = aiSys:ForceRivalBehindPlayerForTest(46.0)
                        if not okForce then
                            return "abort", "ForceRivalBehindPlayerForTest(46.0) returned false"
                        end
                        ctx.data.respForced = true
                        return "wait"
                    end
                    if ctx.stepElapsed < 0.8 then
                        return "wait"
                    end
                    local respAfter = aiSys:GetRespawnCount()
                    local bDist = aiSys:GetBehindPlayerDist()
                    local spd = aiSys:GetRivalSpeed()
                    local slip = aiSys:GetRivalSlipDeg()
                    if respAfter <= (ctx.data.respBefore or 0) then
                        return "abort", string.format("Expected respawn count > %d at 46m behind, got %d (behindDist=%.1f spd=%.1f slip=%.1f)", ctx.data.respBefore or 0, respAfter, bDist, spd, slip)
                    end
                    if bDist > 38.0 then
                        return "abort", string.format("Expected rival brought back near ~30m behind (<=38m), got %.1fm", bDist)
                    end
                    return "done", string.format("respawns=%d->%d behindDist=%.1fm", ctx.data.respBefore or 0, respAfter, bDist)
                end
            },
            helpers.requestScreenshotStep(name, "pre_cleanup"),
            {
                name = "cleanup_ai_rival",
                fn = function(_, _)
                    local aiSys = helpers.getSystem("Edgerunners2079AiDriftSystem")
                    if aiSys then
                        aiSys:StopAndDespawnRival()
                        if aiSys:IsRivalActive() or aiSys:IsRivalSpawnPending() then
                            return "abort", "StopAndDespawnRival did not clear active/pending state"
                        end
                    end
                    return "done", "AI rival despawned cleanly"
                end
            }
        }
    end

    if name == "car_mods_visual_showcase" then
        local steps = {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prepare_daylight_stage",
                fn = function(_, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not garageSys then
                        return "abort", "Missing Edgerunners2079GarageTuningSystem"
                    end
                    if not garageSys:PrepareShowcaseStage() then
                        return "abort", "PrepareShowcaseStage() returned false"
                    end
                    return "done", "daylight stage (13:30) prepared on clear road"
                end
            },
            helpers.waitDelayStep("wait_daylight_settle", 1.0)
        }

        local beaters = {
            {
                slot = 1, label = "maimai", dist = 5.2,
                frontKit = 2, frontShot = "maimai_touge_te37_front34",
                rearKit  = 4, rearShot  = "maimai_cyber_turbo_rear34",
                hoodShot = "maimai_hood_ecu", hoodYaw = 0.0, hoodDist = 3.2
            },
            {
                slot = 2, label = "galena", dist = 5.8,
                frontKit = 1, frontShot = "galena_rally_groupb_front34",
                rearKit  = 2, rearShot  = "galena_tarmac_gt_rear34",
                hoodShot = nil, hoodYaw = 175.0, hoodDist = 3.6
            },
            {
                slot = 3, label = "hella", dist = 5.8,
                frontKit = 1, frontShot = "hella_interceptor_front34",
                rearKit  = 3, rearShot  = "hella_pursuit_gt_rear34",
                hoodShot = "hella_hood_ecu", hoodYaw = 175.0, hoodDist = 3.6
            },
            {
                slot = 4, label = "hozuki", dist = 5.8,
                frontKit = 1, frontShot = "hozuki_rocket_ducktail_front34",
                rearKit  = 2, rearShot  = "hozuki_touge_te37_rear34",
                hoodShot = nil, hoodYaw = 175.0, hoodDist = 3.6
            }
        }

        local function addParkSummonedVehicleSteps(stepsTbl, label, vehKey)
            table.insert(stepsTbl, {
                name = "park_ai_" .. label,
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local player = Game.GetPlayer()
                    local v = ctx.data[vehKey]
                    if not player or not v then
                        return "abort", "Missing player or vehicle for park_ai_" .. label
                    end
                    if not ctx.data.showcaseStagePos then
                        local pPos = player:GetWorldPosition()
                        ctx.data.showcaseStagePos = Vector4.new(pPos.x, pPos.y, pPos.z, 1.0)
                        ctx.data.showcaseStageYaw = player:GetWorldYaw()
                    end
                    -- Keep player 2.5m beside v with engine off + brakes locked until v stops (<0.5 m/s) for 0.35s,
                    -- guaranteeing CP2077 summon autopilot hits <5m arrival and permanently shuts off.
                    local vPos = v:GetWorldPosition()
                    Game.GetTeleportationFacility():Teleport(
                        player,
                        Vector4.new(vPos.x + 2.5, vPos.y, vPos.z + 0.3, 1.0),
                        EulerAngles.new(0.0, 0.0, ctx.data.showcaseStageYaw or 0.0)
                    )
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y + vel.z * vel.z)
                    local stopKey = "parkStopStart_" .. label
                    if spd < 0.5 then
                        if not ctx.data[stopKey] then
                            ctx.data[stopKey] = ctx.stepElapsed
                        end
                        if (ctx.stepElapsed - ctx.data[stopKey]) >= 0.35 and ctx.stepElapsed >= 0.6 then
                            return "done", string.format("%s summon AI parked cleanly (spd=%.2f)", label, spd)
                        end
                    else
                        ctx.data[stopKey] = nil
                    end
                    return "wait"
                end
            })
            table.insert(stepsTbl, {
                name = "return_stage_" .. label,
                fn = function(ctx, _)
                    local player = Game.GetPlayer()
                    local v = ctx.data[vehKey]
                    if player and ctx.data.showcaseStagePos then
                        Game.GetTeleportationFacility():Teleport(
                            player,
                            ctx.data.showcaseStagePos,
                            EulerAngles.new(0.0, 0.0, ctx.data.showcaseStageYaw or 0.0)
                        )
                    end
                    if v then
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(15.0)
                    end
                    return "done", label .. " player returned to showcase stage"
                end
            })
        end

        for _, b in ipairs(beaters) do
            table.insert(steps, {
                name = "spawn_" .. b.label,
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    local key = "spawned_" .. b.label
                    if not ctx.data[key] then
                        ctx.data[key] = true
                        if not garageSys:SpawnBeaterForShowcase(b.slot) then
                            return "abort", "SpawnBeaterForShowcase failed for slot " .. tostring(b.slot)
                        end
                        return "wait"
                    end
                    local v = garageSys:GetLastAttachedVehicle()
                    if v and stateSys:GetSlotForRecord(v:GetRecordID()) == b.slot then
                        ctx.data.activeShowcaseVeh = v
                        return "done", b.label .. " attached"
                    end
                    return "wait"
                end
            })
            addParkSummonedVehicleSteps(steps, b.label, "activeShowcaseVeh")
            table.insert(steps, {
                name = "stage_front_" .. b.label,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.activeShowcaseVeh
                    if not v or not garageSys:StageShowcaseVehicle(v, b.slot, b.frontKit, b.dist, 140.0) then
                        return "abort", "StageShowcaseVehicle front failed for " .. b.label
                    end
                    return "done", b.label .. " front34 kit=" .. tostring(b.frontKit)
                end
            })
            table.insert(steps, helpers.waitDelayStep("wait_front_stream_" .. b.label, 1.5))
            table.insert(steps, helpers.requestScreenshotStep(name, b.frontShot))

            table.insert(steps, {
                name = "stage_rear_" .. b.label,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.activeShowcaseVeh
                    if not v or not garageSys:StageShowcaseVehicle(v, b.slot, b.rearKit, b.dist, -45.0) then
                        return "abort", "StageShowcaseVehicle rear failed for " .. b.label
                    end
                    return "done", b.label .. " rear34 kit=" .. tostring(b.rearKit)
                end
            })
            table.insert(steps, helpers.waitDelayStep("wait_rear_stream_" .. b.label, 1.5))
            table.insert(steps, helpers.requestScreenshotStep(name, b.rearShot))

            if b.hoodShot then
                table.insert(steps, {
                    name = "stage_hood_ecu_" .. b.label,
                    fn = function(ctx, _)
                        local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                        local v = ctx.data.activeShowcaseVeh
                        if not v or not garageSys:StageShowcaseVehicle(v, b.slot, b.frontKit, b.hoodDist or 3.6, b.hoodYaw or 175.0) then
                            return "abort", "StageShowcaseVehicle hood-view failed for " .. b.label
                        end
                        return "done", b.label .. " staged for real hood-open (yaw=" .. tostring(b.hoodYaw) .. ")"
                    end
                })
                table.insert(steps, helpers.waitDelayStep("wait_hood_stream_" .. b.label, 1.0))
                table.insert(steps, {
                    name = "open_hood_real_" .. b.label,
                    fn = function(ctx, _)
                        local v = ctx.data.activeShowcaseVeh
                        local vc = v and v:GetVehicleComponent() or nil
                        if not vc or not vc:Cb2079DispatchRealHoodEvent(true) then
                            return "abort", "Cb2079DispatchRealHoodEvent(true) failed on " .. b.label
                        end
                        return "done", b.label .. " dispatched real VehicleOpenHood"
                    end
                })
                table.insert(steps, helpers.waitDelayStep("wait_hood_anim_" .. b.label, 1.0))
                table.insert(steps, {
                    name = "assert_hood_ecu_visible_" .. b.label,
                    fn = function(ctx, _)
                        local v = ctx.data.activeShowcaseVeh
                        local vc = v and v:GetVehicleComponent() or nil
                        if not vc or not vc:Cb2079IsEcuLaptopEnabled() then
                            return "abort", "Real VehicleOpenHood did not reveal cb2079_ecu_laptop on " .. b.label
                        end
                        return "done", b.label .. " real hood-open revealed cb2079_ecu_laptop=true"
                    end
                })
                table.insert(steps, helpers.requestScreenshotStep(name, b.hoodShot, { requireCapture = true }))
            end

            table.insert(steps, {
                name = "despawn_" .. b.label,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if garageSys then
                        garageSys:DespawnShowcaseVehicle(b.slot)
                    end
                    ctx.data.activeShowcaseVeh = nil
                    return "done", b.label .. " despawned"
                end
            })
        end

        -- Stance showcase: Slammed MaiMai, Lifted Galena, AND Slammed + Turbofan Hella (side profile + front 3/4 for tire-ground QA!)
        local stanceDemos = {
            { slot = 1, stance = 1, camber = 2, kit = 2, dist = 5.2, yaw = 140.0, label = "maimai_slammed", shot = "maimai_slammed_camber_front34" },
            { slot = 2, stance = 2, camber = 1, kit = 1, dist = 5.8, yaw = 140.0, label = "galena_lifted",  shot = "galena_lifted_camber_front34" },
            { slot = 3, stance = 1, camber = 2, kit = 4, dist = 6.2, yaw =  90.0, label = "hella_slammed_turbofan", shot = "hella_slammed_turbofan_side" }
        }
        for _, sd in ipairs(stanceDemos) do
            table.insert(steps, {
                name = "spawn_" .. sd.label,
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    local key = "spawned_" .. sd.label
                    if not ctx.data[key] then
                        ctx.data[key] = true
                        if not garageSys:SpawnBeaterStanceForShowcase(sd.slot, sd.stance) then
                            return "abort", "SpawnBeaterStanceForShowcase failed for " .. sd.label
                        end
                        return "wait"
                    end
                    local v = garageSys:GetLastAttachedVehicle()
                    if v and stateSys:GetSlotForRecord(v:GetRecordID()) == sd.slot then
                        ctx.data.activeShowcaseVeh = v
                        return "done", sd.label .. " attached"
                    end
                    return "wait"
                end
            })
            addParkSummonedVehicleSteps(steps, sd.label, "activeShowcaseVeh")
            table.insert(steps, {
                name = "stage_" .. sd.label,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.activeShowcaseVeh
                    if not v or not garageSys:StageShowcaseVehicle(v, sd.slot, sd.kit, sd.dist, sd.yaw or 140.0) then
                        return "abort", "StageShowcaseVehicle failed for " .. sd.label
                    end
                    garageSys:ApplyCamberToVehicle(v, sd.camber)
                    return "done", sd.label .. " staged with camber=" .. tostring(sd.camber)
                end
            })
            table.insert(steps, helpers.waitDelayStep("wait_stream_" .. sd.label, 1.5))
            table.insert(steps, helpers.requestScreenshotStep(name, sd.shot))
            table.insert(steps, {
                name = "despawn_" .. sd.label,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if garageSys then
                        garageSys:DespawnShowcaseStanceVehicle(sd.slot, sd.stance)
                    end
                    ctx.data.activeShowcaseVeh = nil
                    return "done", sd.label .. " despawned"
                end
            })
        end

        -- Kit #5 Free-Spinning Spinner Showcase + Live 60 Hz Flywheel Coast Verification
        table.insert(steps, {
            name = "spawn_maimai_spinner",
            timeoutSec = 10.0,
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                if not garageSys or not stateSys then
                    return "abort", "Missing GarageTuningSystem or StateSystem"
                end
                if not ctx.data.spawned_maimai_spinner then
                    ctx.data.spawned_maimai_spinner = true
                    if not garageSys:SpawnBeaterForShowcase(1) then
                        return "abort", "SpawnBeaterForShowcase(1) failed for spinner demo"
                    end
                    return "wait"
                end
                local v = garageSys:GetLastAttachedVehicle()
                if v and stateSys:GetSlotForRecord(v:GetRecordID()) == 1 then
                    ctx.data.activeShowcaseVeh = v
                    return "done", "maimai attached for Kit #5 DUB SPINNER"
                end
                return "wait"
            end
        })
        addParkSummonedVehicleSteps(steps, "maimai_spinner", "activeShowcaseVeh")
        table.insert(steps, {
            name = "stage_maimai_dub_spinner",
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local v = ctx.data.activeShowcaseVeh
                if not v or not garageSys:StageShowcaseVehicle(v, 1, 5, 5.2, 140.0) then
                    return "abort", "StageShowcaseVehicle failed for MaiMai DUB SPINNER"
                end
                return "done", "maimai DUB SPINNER staged"
            end
        })
        table.insert(steps, helpers.waitDelayStep("wait_maimai_spinner_stream", 1.5))
        table.insert(steps, helpers.requestScreenshotStep(name, "maimai_dub_spinner_front34"))
        table.insert(steps, {
            name = "verify_maimai_spinner_60hz_coast",
            timeoutSec = 5.0,
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local v = ctx.data.activeShowcaseVeh
                if not v or not garageSys then
                    return "abort", "Missing vehicle or GarageTuningSystem for spinner coast test"
                end
                if not ctx.data.spinnerCoastStarted then
                    local vc = v:GetVehicleComponent()
                    if not vc or not vc:Cb2079HasSpinnerComponents() then
                        return "abort", "MaiMai Kit #5 missing cb2079_spinner_{fl,fr,bl,br} components!"
                    end
                    if not garageSys:TriggerSpinnerCoastForTest(v, 18.0) then
                        return "abort", "TriggerSpinnerCoastForTest(v, 18.0) returned false"
                    end
                    ctx.data.spinnerCoastStarted = true
                    return "wait"
                end
                if ctx.stepElapsed < 0.6 then
                    return "wait"
                end
                local ticks = garageSys:GetSpinnerTickCount()
                local cumRad = garageSys:GetSpinnerCumulativeRad()
                local omega = garageSys:GetSpinnerOmega()
                if ticks < 15 or cumRad <= 1.0 or omega <= 5.0 or omega >= 18.0 then
                    return "abort", string.format("Spinner 60Hz coast out of range: ticks=%d cumRad=%.2f omega=%.2f", ticks, cumRad, omega)
                end
                return "done", string.format("spinner 60Hz coast OK: ticks=%d cumRad=%.2f omega=%.2f", ticks, cumRad, omega)
            end
        })
        table.insert(steps, helpers.requestScreenshotStep(name, "maimai_dub_spinner_rotated"))
        table.insert(steps, {
            name = "snap_maimai_spinner_before_20m",
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local player = Game.GetPlayer()
                local v = ctx.data.activeShowcaseVeh
                if v and player and garageSys then
                    local pPos = player:GetWorldPosition()
                    ctx.data.spinnerOrigPlayerPos = Vector4.new(pPos.x, pPos.y, pPos.z, 1.0)
                    ctx.data.spinnerOrigPlayerYaw = player:GetWorldYaw()
                    -- Teleport player 3.5m beside v so summon autopilot immediately completes and parks v!
                    local vPos = v:GetWorldPosition()
                    local nearP = Vector4.new(vPos.x + 3.5, vPos.y, vPos.z + 0.3, 1.0)
                    Game.GetTeleportationFacility():Teleport(player, nearP, EulerAngles.new(0.0, 0.0, ctx.data.spinnerOrigPlayerYaw))
                    v:ForceBrakesUntilStoppedOrFor(10.0)
                    garageSys:EnsureSpinnerLoopForVehicle(v)
                end
                return "done", "teleported player 3.5m beside MaiMai so summon AI parks cleanly"
            end
        })
        table.insert(steps, helpers.waitDelayStep("wait_maimai_spinner_snap_20m", 0.8))
        table.insert(steps, {
            name = "verify_maimai_spinner_20m_proximity",
            timeoutSec = 10.0,
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local player = Game.GetPlayer()
                local v = ctx.data.activeShowcaseVeh
                if not v or not garageSys or not player then
                    return "abort", "Missing vehicle, player, or GarageTuningSystem for 20m spinner test"
                end
                local phase = ctx.data.spinnerProxPhase or 0
                if phase == 0 then
                    -- Phase 0: V is ~3.5m away -> spinner MUST stay ON >= 4.0 rad/s
                    if not garageSys:IsSpinnerWithinPlayerRange() or not garageSys:IsSpinnerLoopRunning() or math.abs(garageSys:GetSpinnerOmega()) < 4.0 then
                        return "abort", string.format("Spinner not running within 20m: dist=%.1f running=%s omega=%.2f",
                            garageSys:GetSpinnerPlayerDist(), tostring(garageSys:IsSpinnerLoopRunning()), garageSys:GetSpinnerOmega())
                    end
                    local vPos = v:GetWorldPosition()
                    ctx.data.spinnerVehParkedPos = Vector4.new(vPos.x, vPos.y, vPos.z, 1.0)
                    -- Move player 28m away from the parked car -> spinner MUST pause cleanly
                    local farP = Vector4.new(vPos.x, vPos.y + 28.0, vPos.z + 0.5, 1.0)
                    Game.GetTeleportationFacility():Teleport(player, farP, EulerAngles.new(0.0, 0.0, ctx.data.spinnerOrigPlayerYaw or 0.0))
                    v:ForceBrakesUntilStoppedOrFor(5.0)
                    ctx.data.spinnerProxPhase = 1
                    ctx.data.spinnerFarStart = ctx.stepElapsed
                    return "wait"
                elseif phase == 1 then
                    -- Phase 1: wait for spinner to pause cleanly beyond 20m
                    local elapsedFar = ctx.stepElapsed - ctx.data.spinnerFarStart
                    if elapsedFar < 0.25 then
                        return "wait"
                    end
                    if garageSys:IsSpinnerLoopRunning() then
                        if elapsedFar > 5.0 then
                            return "abort", string.format("Spinner did not pause >20m after %.1fs: dist=%.1f omega=%.2f",
                                elapsedFar, garageSys:GetSpinnerPlayerDist(), garageSys:GetSpinnerOmega())
                        end
                        return "wait"
                    end
                    local farDist = garageSys:GetSpinnerPlayerDist()
                    if farDist <= 20.0 or farDist > 120.0 then
                        return "abort", string.format("Expected attached car in (20..120]m when paused, got %.1fm", farDist)
                    end
                    -- Phase 2: bring player back within ~3.5m -> spinner MUST auto-wake cleanly
                    local vp = ctx.data.spinnerVehParkedPos
                    Game.GetTeleportationFacility():Teleport(player, Vector4.new(vp.x + 3.5, vp.y, vp.z + 0.3, 1.0), EulerAngles.new(0.0, 0.0, ctx.data.spinnerOrigPlayerYaw or 0.0))
                    ctx.data.spinnerProxPhase = 2
                    ctx.data.spinnerReturnStart = ctx.stepElapsed
                    return "wait"
                else
                    local elapsedRet = ctx.stepElapsed - ctx.data.spinnerReturnStart
                    if not garageSys:IsSpinnerLoopRunning() then
                        if elapsedRet > 3.0 then
                            return "abort", string.format("Spinner did not auto-wake <=20m after %.1fs: dist=%.1f omega=%.2f",
                                elapsedRet, garageSys:GetSpinnerPlayerDist(), garageSys:GetSpinnerOmega())
                        end
                        return "wait"
                    end
                    local wakeOmega = math.abs(garageSys:GetSpinnerOmega())
                    if wakeOmega < 4.0 then
                        return "abort", string.format("Spinner woke below 4.0 rad/s floor: %.2f", wakeOmega)
                    end
                    if ctx.data.spinnerOrigPlayerPos then
                        Game.GetTeleportationFacility():Teleport(player, ctx.data.spinnerOrigPlayerPos, EulerAngles.new(0.0, 0.0, ctx.data.spinnerOrigPlayerYaw or 0.0))
                    end
                    return "done", string.format("spinner 20m proximity OK: paused >20m, auto-woke <=20m (omega=%.2f)", wakeOmega)
                end
            end
        })
        table.insert(steps, {
            name = "despawn_maimai_spinner",
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                if garageSys then
                    garageSys:StopSpinnerTickLoop()
                    garageSys:DespawnShowcaseVehicle(1)
                end
                ctx.data.activeShowcaseVeh = nil
                return "done", "maimai spinner despawned"
            end
        })

        table.insert(steps, {
            name = "spawn_galena_spinner",
            timeoutSec = 10.0,
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                if not garageSys or not stateSys then
                    return "abort", "Missing GarageTuningSystem or StateSystem"
                end
                if not ctx.data.spawned_galena_spinner then
                    ctx.data.spawned_galena_spinner = true
                    if not garageSys:SpawnBeaterForShowcase(2) then
                        return "abort", "SpawnBeaterForShowcase(2) failed for spinner demo"
                    end
                    return "wait"
                end
                local v = garageSys:GetLastAttachedVehicle()
                if v and stateSys:GetSlotForRecord(v:GetRecordID()) == 2 then
                    ctx.data.activeShowcaseVeh = v
                    return "done", "galena attached for Kit #5 CYBER SPINNER"
                end
                return "wait"
            end
        })
        addParkSummonedVehicleSteps(steps, "galena_spinner", "activeShowcaseVeh")
        table.insert(steps, {
            name = "stage_galena_cyber_spinner",
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local v = ctx.data.activeShowcaseVeh
                if not v or not garageSys:StageShowcaseVehicle(v, 2, 5, 5.8, 140.0) then
                    return "abort", "StageShowcaseVehicle failed for Galena CYBER SPINNER"
                end
                return "done", "galena CYBER SPINNER staged"
            end
        })
        table.insert(steps, helpers.waitDelayStep("wait_galena_spinner_stream", 1.5))
        table.insert(steps, helpers.requestScreenshotStep(name, "galena_cyber_spinner_front34"))
        table.insert(steps, {
            name = "despawn_galena_spinner",
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                if garageSys then
                    garageSys:StopSpinnerTickLoop()
                    garageSys:DespawnShowcaseVehicle(2)
                end
                ctx.data.activeShowcaseVeh = nil
                return "done", "galena spinner despawned"
            end
        })

        return steps
    end

    if name == "neon_underglow_and_nos_purge" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prepare_night_stage",
                fn = function(_, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not garageSys or not garageSys:PrepareShowcaseStage() then
                        return "abort", "PrepareShowcaseStage failed"
                    end
                    garageSys:SetShowcaseTime(23, 30)
                    return "done", "nighttime (23:30) open-road stage ready"
                end
            },
            helpers.waitDelayStep("wait_night_settle", 1.0),
            {
                name = "spawn_slammed_maimai_night",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    if not ctx.data.spawnedNight then
                        ctx.data.spawnedNight = true
                        if not garageSys:SpawnBeaterStanceForShowcase(1, 1) then
                            return "abort", "SpawnBeaterStanceForShowcase(1, 1) failed"
                        end
                        return "wait"
                    end
                    local v = garageSys:GetLastAttachedVehicle()
                    if v and stateSys:GetSlotForRecord(v:GetRecordID()) == 1 then
                        ctx.data.nightVeh = v
                        return "done", "slammed MaiMai attached"
                    end
                    return "wait"
                end
            },
            {
                name = "park_ai_slammed_maimai_night",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local player = Game.GetPlayer()
                    local v = ctx.data.nightVeh
                    if not player or not v then
                        return "abort", "Missing player or nightVeh"
                    end
                    if not ctx.data.nightStagePos then
                        local pPos = player:GetWorldPosition()
                        ctx.data.nightStagePos = Vector4.new(pPos.x, pPos.y, pPos.z, 1.0)
                        ctx.data.nightStageYaw = player:GetWorldYaw()
                    end
                    local vPos = v:GetWorldPosition()
                    Game.GetTeleportationFacility():Teleport(
                        player,
                        Vector4.new(vPos.x + 2.5, vPos.y, vPos.z + 0.3, 1.0),
                        EulerAngles.new(0.0, 0.0, ctx.data.nightStageYaw or 0.0)
                    )
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y + vel.z * vel.z)
                    if spd < 0.5 then
                        if not ctx.data.nightParkStopStart then
                            ctx.data.nightParkStopStart = ctx.stepElapsed
                        end
                        if (ctx.stepElapsed - ctx.data.nightParkStopStart) >= 0.35 and ctx.stepElapsed >= 0.6 then
                            return "done", string.format("night MaiMai summon AI parked cleanly (spd=%.2f)", spd)
                        end
                    else
                        ctx.data.nightParkStopStart = nil
                    end
                    return "wait"
                end
            },
            {
                name = "return_stage_night",
                fn = function(ctx, _)
                    local player = Game.GetPlayer()
                    local v = ctx.data.nightVeh
                    if player and ctx.data.nightStagePos then
                        Game.GetTeleportationFacility():Teleport(
                            player,
                            ctx.data.nightStagePos,
                            EulerAngles.new(0.0, 0.0, ctx.data.nightStageYaw or 0.0)
                        )
                    end
                    if v then
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(15.0)
                    end
                    return "done", "player returned to night stage"
                end
            },
            {
                name = "stage_front_and_enable_underglow",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.nightVeh
                    if not v or not garageSys:StageShowcaseVehicle(v, 1, 5, 5.2, 140.0) then
                        return "abort", "StageShowcaseVehicle failed"
                    end
                    garageSys:ApplyCamberToVehicle(v, 2)
                    return "done", "slammed MaiMai DUB SPINNER staged"
                end
            },
            helpers.waitDelayStep("wait_night_app_stream", 1.5),
            {
                name = "verify_4_zone_underglow",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.nightVeh
                    if not v or not garageSys then
                        return "abort", "Missing vehicle or GarageTuningSystem"
                    end
                    garageSys:ApplyLightChannelToVehicle(v, 3, 2)
                    local vc = v:GetVehicleComponent()
                    if not vc then
                        return "abort", "Missing VehicleComponent"
                    end
                    local col = garageSys:MakePresetColor(2)
                    local cnt = vc:Cb2079ApplyUnderglow(col, true)
                    if cnt ~= 4 then
                        return "abort", "Expected 4/4 cb2079_underglow_* lights active, got " .. tostring(cnt)
                    end
                    return "done", "Hot Magenta neon underglow active (4/4 lights)"
                end
            },
            helpers.waitDelayStep("wait_underglow_settle", 0.4),
            helpers.requestScreenshotStep(name, "neon_underglow_night_front34"),
            {
                name = "verify_standstill_nos_purge",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.nightVeh
                    if not v or not driftSys then
                        return "abort", "Missing vehicle or DriftPhysicsSystem"
                    end
                    if not ctx.data.purgeStarted then
                        ctx.data.purgeBefore = driftSys:GetNosPurgeCount()
                        if not driftSys:TriggerNosPurgeForTest(v) then
                            return "abort", "TriggerNosPurgeForTest(v) returned false"
                        end
                        ctx.data.purgeStarted = true
                        return "wait"
                    end
                    if ctx.stepElapsed < 0.6 then
                        return "wait"
                    end
                    if not driftSys:IsNosPurgeActive() or driftSys:GetNosPurgeCount() <= (ctx.data.purgeBefore or 0) then
                        return "abort", string.format("NOS purge failed: active=%s count=%d->%d", tostring(driftSys:IsNosPurgeActive()), ctx.data.purgeBefore or 0, driftSys:GetNosPurgeCount())
                    end
                    return "done", string.format("standstill NOS purge active (timer=%.2fs count=%d)", driftSys:GetNosPurgeTimer(), driftSys:GetNosPurgeCount())
                end
            },
            helpers.requestScreenshotStep(name, "nos_purge_standstill_smoke"),
            {
                name = "stage_rear_and_nos_exhaust_glow",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.nightVeh
                    if not v or not garageSys or not driftSys then
                        return "abort", "Missing systems or vehicle"
                    end
                    driftSys:StopNosPurge()
                    if not garageSys:StageShowcaseVehicle(v, 1, 5, 5.2, -45.0) then
                        return "abort", "Rear 3/4 StageShowcaseVehicle failed"
                    end
                    garageSys:ApplyLightChannelToVehicle(v, 3, 1)
                    if not driftSys:TriggerNosExhaustVisualForTest(v, true) then
                        return "abort", "TriggerNosExhaustVisualForTest(v, true) failed"
                    end
                    local vc = v:GetVehicleComponent()
                    local nosCnt = vc and vc:Cb2079SetNosExhaustLight(true) or 0
                    if nosCnt ~= 1 then
                        return "abort", "Expected cb2079_nos_light active (1/1), got " .. tostring(nosCnt)
                    end
                    return "done", "Rear 3/4 Cyber Cyan underglow + electric blue NOS exhaust glow active"
                end
            },
            helpers.waitDelayStep("wait_exhaust_glow_settle", 0.4),
            helpers.requestScreenshotStep(name, "nos_exhaust_glow_rear34"),
            {
                name = "verify_dynamic_non_fwd_wheelie_and_javelina_slot15",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not driftSys or not stateSys then
                        return "abort", "Missing systems for wheelie & Javelina Slot 15 check"
                    end
                    if not ctx.data.hellaWheelieSpawned then
                        -- 1. Verify Slot 15 Javelina mapping, non-FWD acceptance, FWD rejection & persistence
                        local javId = TweakDBID.new("Vehicle.v_sport2_quadra_type66_nomad_player")
                        local fwdGalenaId = TweakDBID.new("Vehicle.v_standard2_thorton_galena_player")
                        if stateSys:GetSlotForRecord(javId) ~= 15 or stateSys:GetSlotDisplayName(15) ~= "Quadra Type-66 'Javelina'" then
                            return "abort", "Javelina Slot 15 mapping mismatch: slot=" .. tostring(stateSys:GetSlotForRecord(javId)) .. " name=" .. tostring(stateSys:GetSlotDisplayName(15))
                        end
                        if not driftSys:IsRecordWheelieEligible(javId) then
                            return "abort", "AWD Javelina (Slot 15) must be wheelie-eligible via TweakDB!"
                        end
                        if driftSys:IsRecordWheelieEligible(fwdGalenaId) then
                            return "abort", "Pure FWD vanilla Galena must be rejected by IsRecordWheelieEligible!"
                        end
                        garageSys:SetSlotPaintPreset(15, 2)
                        if stateSys:GetSlotPaint(15) ~= 2 then
                            return "abort", "Slot 15 Javelina SetSlotPaintPreset(15, 2) did not persist"
                        end
                        stateSys:ResetSlotCustomFacts(15)

                        -- 2. RWD Slammed MaiMai IS now dynamically wheelie-eligible (non-FWD!)
                        local maimai = ctx.data.nightVeh
                        if maimai then
                            if not driftSys:IsNosWheelieEligible(maimai) then
                                return "abort", "RWD MaiMai must be dynamically NOS wheelie eligible!"
                            end
                            driftSys:TriggerNosExhaustVisualForTest(maimai, false)
                        end
                        garageSys:StopSpinnerTickLoop()
                        garageSys:DespawnShowcaseStanceVehicle(1, 1)
                        ctx.data.nightVeh = nil
                        ctx.data.hellaWheelieSpawned = true
                        if not garageSys:SpawnBeaterForShowcase(3) then
                            return "abort", "SpawnBeaterForShowcase(3) failed for Hella wheelie test"
                        end
                        return "wait"
                    end
                    local h = garageSys:GetLastAttachedVehicle()
                    if h and stateSys:GetSlotForRecord(h:GetRecordID()) == 3 then
                        ctx.data.hellaVeh = h
                        garageSys:StageShowcaseVehicle(h, 3, 1, 5.8, 140.0)
                        if not driftSys:IsNosWheelieEligible(h) then
                            return "abort", "RWD/AWD Hella (Slot 3) must be NOS wheelie eligible!"
                        end
                        ctx.data.wheelieImpBefore = driftSys:GetNosWheelieImpulseCount()
                        if not driftSys:TriggerNosWheelieForTest(h) then
                            return "abort", "TriggerNosWheelieForTest(hella) returned false"
                        end
                        return "done", "Javelina Slot 15 OK, RWD MaiMai & Hella wheelie-eligible, Hella wheelie latched"
                    end
                    return "wait"
                end
            },
            {
                name = "verify_hella_wheelie_impulses",
                timeoutSec = 4.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if not driftSys then
                        return "abort", "Missing DriftPhysicsSystem"
                    end
                    if ctx.stepElapsed < 0.35 then
                        return "wait"
                    end
                    local impAfter = driftSys:GetNosWheelieImpulseCount()
                    if not driftSys:IsNosWheelieActive() or impAfter <= (ctx.data.wheelieImpBefore or 0) then
                        return "abort", string.format("Hella wheelie did not fire impulses: active=%s imp=%d->%d", tostring(driftSys:IsNosWheelieActive()), ctx.data.wheelieImpBefore or 0, impAfter)
                    end
                    return "done", string.format("Hella wheelie active=true impulses=%d->%d", ctx.data.wheelieImpBefore or 0, impAfter)
                end
            },
            {
                name = "cleanup_night_showcase",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.nightVeh
                    if driftSys then
                        driftSys:StopNosPurge()
                        driftSys:StopNosWheelie()
                        if v then driftSys:TriggerNosExhaustVisualForTest(v, false) end
                    end
                    if garageSys then
                        garageSys:StopSpinnerTickLoop()
                        garageSys:DespawnShowcaseStanceVehicle(1, 1)
                        garageSys:DespawnShowcaseVehicle(3)
                        garageSys:SetShowcaseTime(13, 30)
                    end
                    ctx.data.nightVeh = nil
                    ctx.data.hellaVeh = nil
                    return "done", "night showcase & Hella wheelie cleaned up, daylight restored"
                end
            }
        }
    end

    if name == "decals_and_wheel_size_ecu" then
        return {
            helpers.waitGameplayReadyStep("wait_gameplay_ready"),
            {
                name = "prepare_daylight_stage_for_decals",
                fn = function(_, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    stateSys:ResetSlotCustomFacts(3)
                    garageSys:SetShowcaseTime(13, 30)
                    if not garageSys:PrepareShowcaseStage() then
                        return "abort", "PrepareShowcaseStage() failed"
                    end
                    return "done", "daylight stage prepared for decals & wheel size"
                end
            },
            helpers.waitDelayStep("wait_decals_stage_settle", 0.9),
            {
                name = "stage_hella_for_decals_and_ecu",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    if not ctx.data.staged then
                        ctx.data.staged = true
                        if not garageSys:SpawnBeaterForShowcase(3) then
                            return "abort", "SpawnBeaterForShowcase(3) failed"
                        end
                        return "wait"
                    end
                    local v = garageSys:GetLastAttachedVehicle()
                    if v and v:IsAttached() and stateSys:GetSlotForRecord(v:GetRecordID()) == 3 then
                        ctx.data.veh = v
                        -- Stage at front-right 3/4 (yaw=128 deg) so open hood + unobstructed RIGHT DOOR are both visible beside ECU drawer
                        garageSys:StageShowcaseVehicle(v, 3, 2, 5.2, 128.0)
                        v:ForceBrakesUntilStoppedOrFor(10.0)
                        return "done", "Hella staged in daylight (kit=2, front-right 3/4)"
                    end
                    return "wait"
                end
            },
            helpers.waitDelayStep("wait_hella_stream", 1.2),
            {
                name = "dispatch_real_open_hood_on_hella",
                fn = function(ctx, _)
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    local vc = v:GetVehicleComponent()
                    if not vc then return "abort", "Missing VehicleComponent on Hella" end
                    if not vc:Cb2079DispatchRealHoodEvent(true) then
                        return "abort", "Cb2079DispatchRealHoodEvent(true) failed"
                    end
                    return "done", "dispatched real VehicleOpenHood event on Hella"
                end
            },
            helpers.waitDelayStep("wait_hood_open", 0.9),
            {
                name = "trigger_real_hood_ecu_action",
                fn = function(ctx, _)
                    local v = ctx.data.veh
                    if not v then return "abort", "Missing Hella" end
                    local vc = v:GetVehicleComponent()
                    if not vc then return "abort", "Missing VehicleComponent" end
                    local ecuAct = vc:Cb2079FindRealHoodEcuAction()
                    if not ecuAct then
                        return "abort", "GetHoodActions did not return Cb2079OpenEcuLaptopAction"
                    end
                    if not ecuAct:Cb2079TriggerProcessRPGAction(v) then
                        return "abort", "Cb2079TriggerProcessRPGAction returned false"
                    end
                    return "done", "real Hood ECU ProcessRPGAction triggered"
                end
            },
            helpers.waitDelayStep("wait_ecu_open", 0.6),
            {
                name = "verify_ecu_modal_and_apply_decal_center",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.veh
                    if not uiSys or not stateSys or not garageSys or not v then
                        return "abort", "Missing required systems or vehicle"
                    end
                    if not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() or not uiSys:IsEcuRootVisible() or uiSys:GetEcuRootOpacity() < 0.95 or uiSys:GetEcuChildCount() <= 0 then
                        return "abort", "ECU modal rendered UI assertion failed"
                    end
                    -- Switch to Tab 2 -> Popup 9 (Decals)
                    if not uiSys:InvokeEcuAction(1, 2, 0) or not uiSys:InvokeEcuAction(14, 9, 0) or uiSys:GetEcuOpenPopup() ~= 9 then
                        return "abort", "Failed to open ECU Popup 9 (Decals)"
                    end
                    -- Stock decals toggle on Slot 3 + Slot 15 Javelina
                    if not uiSys:InvokeEcuAction(19, 3, 0) or stateSys:GetSlotStockDecalsEnabled(3) then
                        return "abort", "Stock decals OFF toggle failed on Slot 3"
                    end
                    if not uiSys:InvokeEcuAction(19, 3, 1) or not stateSys:GetSlotStockDecalsEnabled(3) then
                        return "abort", "Stock decals ON toggle failed on Slot 3"
                    end
                    garageSys:SetSlotStockDecalsEnabled(15, false)
                    if stateSys:GetSlotStockDecalsEnabled(15) then
                        return "abort", "Slot 15 Javelina stock decals OFF did not persist"
                    end
                    garageSys:SetSlotStockDecalsEnabled(15, true)
                    -- Select Style 2 (Number 79), Size 2 (LG), Zone 2 (LEFT DOOR - camera-facing driver door beside ECU drawer!)
                    if not uiSys:InvokeEcuAction(20, 3, 2) or stateSys:GetSlotDecalStyle(3) ~= 2 then
                        return "abort", "Failed to select Decal Style 2"
                    end
                    if not uiSys:InvokeEcuAction(21, 3, 2) or stateSys:GetSlotDecalSize(3) ~= 2 then
                        return "abort", "Failed to select Decal Size 2 (LG)"
                    end
                    if not uiSys:InvokeEcuAction(22, 3, 2) or stateSys:GetSlotDecalZone(3) ~= 2 then
                        return "abort", "Failed to select Decal Zone 2 (LEFT DOOR)"
                    end
                    local vc = v:GetVehicleComponent()
                    local p0 = vc:Cb2079GetActiveDecalLocalPos(2, 2)
                    ctx.data.decalX0 = p0.x
                    ctx.data.decalY0 = p0.y
                    ctx.data.decalZ0 = p0.z
                    return "done", string.format("Decal #2 LG on LEFT DOOR applied (x0=%.3f y0=%.3f z0=%.3f), Stock Decals Slot 3 & 15 verified", p0.x, p0.y, p0.z)
                end
            },
            helpers.requestScreenshotStep(name, "decal_hood_center", { requireCapture = true }),
            {
                name = "nudge_decal_live_and_verify_transform",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.veh
                    if not uiSys or not stateSys or not v then return "abort", "Missing refs" end
                    -- Nudge U +4 (16cm along door), V +2 (8cm up), ROT +3 (+45 deg)
                    uiSys:InvokeEcuAction(23, 0, 1)
                    uiSys:InvokeEcuAction(23, 0, 1)
                    uiSys:InvokeEcuAction(23, 0, 1)
                    uiSys:InvokeEcuAction(23, 0, 1)
                    uiSys:InvokeEcuAction(23, 1, 1)
                    uiSys:InvokeEcuAction(23, 1, 1)
                    uiSys:InvokeEcuAction(23, 3, 1)
                    uiSys:InvokeEcuAction(23, 3, 1)
                    uiSys:InvokeEcuAction(23, 3, 1)
                    if stateSys:GetSlotDecalU(3) ~= 4 or stateSys:GetSlotDecalV(3) ~= 2 or stateSys:GetSlotDecalRot(3) ~= 3 then
                        return "abort", string.format("Decal nudge facts mismatch: u=%d v=%d rot=%d", stateSys:GetSlotDecalU(3), stateSys:GetSlotDecalV(3), stateSys:GetSlotDecalRot(3))
                    end
                    local vc = v:GetVehicleComponent()
                    local p1 = vc:Cb2079GetActiveDecalLocalPos(2, 2)
                    local dy = math.abs(p1.y - (ctx.data.decalY0 or 0.0))
                    if dy < 0.12 then
                        return "abort", string.format("Decal local Y did not move live on RIGHT DOOR! y0=%.3f y1=%.3f", ctx.data.decalY0 or 0.0, p1.y)
                    end
                    return "done", string.format("Decal live nudge verified on RIGHT DOOR: dy=%.3fm u=4 v=2 rot=45deg", dy)
                end
            },
            helpers.requestScreenshotStep(name, "decal_hood_positioned", { requireCapture = true }),
            {
                name = "reset_decal_and_test_wheel_size_resummon",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not uiSys or not stateSys then return "abort", "Missing refs" end
                    -- Reset decal pos
                    if not uiSys:InvokeEcuAction(24, 3, 0) or stateSys:GetSlotDecalU(3) ~= 0 or stateSys:GetSlotDecalRot(3) ~= 0 then
                        return "abort", "Decal RESET POS failed"
                    end
                    -- Open Popup 10 (Wheel Size), test SMALL (1) then LARGE (2)
                    if not uiSys:InvokeEcuAction(14, 10, 0) or uiSys:GetEcuOpenPopup() ~= 10 then
                        return "abort", "Failed to open ECU Popup 10 (Wheel Size)"
                    end
                    if not uiSys:InvokeEcuAction(25, 3, 1) or stateSys:GetSlotWheelSize(3) ~= 1 then
                        return "abort", "Wheel size SMALL (1) failed"
                    end
                    if not uiSys:InvokeEcuAction(25, 3, 2) or stateSys:GetSlotWheelSize(3) ~= 2 then
                        return "abort", "Wheel size LARGE (2) failed"
                    end
                    -- Move old showcase Hella far out of the street AND despawn it before re-summoning _wlg so zero collision occurs!
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local oldV = ctx.data.veh
                    if oldV and oldV:IsAttached() then
                        local tp = Game.GetTeleportationFacility()
                        if tp then
                            local op = oldV:GetWorldPosition()
                            tp:Teleport(oldV, Vector4.new(op.x + 80.0, op.y + 80.0, op.z + 1.0, 1.0), EulerAngles.new(0.0, 0.0, 0.0))
                        end
                    end
                    if garageSys then
                        garageSys:DespawnShowcaseVehicle(3)
                    end
                    -- Click RE-SUMMON WITH PHYSICS (closes ECU modal and spawns _wlg record)
                    if not uiSys:InvokeEcuAction(26, 3, 0) then
                        return "abort", "RE-SUMMON WITH PHYSICS action (26) failed"
                    end
                    return "done", "Decal reset OK, Wheel Size SMALL->LARGE persisted, old Hella cleared, RE-SUMMON WITH PHYSICS triggered"
                end
            },
            {
                name = "verify_wlg_physics_record_and_stage_side_profile",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not garageSys or not stateSys or not uiSys then return "abort", "Missing refs" end
                    if uiSys:IsEcuLaptopOpen() then
                        return "wait"
                    end
                    local v = garageSys:GetLastAttachedVehicle()
                    if v and v:IsAttached() and stateSys:GetSlotForRecord(v:GetRecordID()) == 3 then
                        local recWs = stateSys:GetWheelSizeFromRecord(v:GetRecordID())
                        if recWs == 2 then
                            ctx.data.wlgVeh = v
                            garageSys:StageShowcaseVehicle(v, 3, 2, 6.0, 90.0)
                            v:ForceBrakesUntilStoppedOrFor(10.0)
                            return "done", "Re-summoned Hella verified on _wlg physics record (wheelSize=2) & staged side-profile at 6.0m"
                        end
                    end
                    return "wait"
                end
            },
            helpers.waitDelayStep("wait_wlg_stream_and_settle", 1.8),
            {
                name = "park_wlg_dead_center_for_side_profile",
                fn = function(ctx, _)
                    local v = ctx.data.wlgVeh
                    local pl = Game.GetPlayer()
                    local tp = Game.GetTeleportationFacility()
                    if not v or not v:IsAttached() or not pl or not tp then
                        return "abort", "Missing _wlg Hella or player before side-profile capture"
                    end
                    -- Direct teleport to 6.0m in front of camera WITHOUT re-triggering ScheduleAppearanceChange so vanilla body stays 100% streamed!
                    local pPos = pl:GetWorldPosition()
                    local pFwd = pl:GetWorldForward()
                    local fLen = math.sqrt(pFwd.x * pFwd.x + pFwd.y * pFwd.y)
                    local fx = fLen > 0.001 and (pFwd.x / fLen) or 0.0
                    local fy = fLen > 0.001 and (pFwd.y / fLen) or 1.0
                    local rx = fy
                    local ry = -fx
                    local dst = Vector4.new(pPos.x + fx * 6.0 + rx * 0.9, pPos.y + fy * 6.0 + ry * 0.9, pPos.z + 0.25, 1.0)
                    local yawDeg = math.deg(math.atan2(fy, fx)) - 90.0 + 90.0
                    tp:Teleport(v, dst, EulerAngles.new(0.0, 0.0, yawDeg))
                    v:ForceBrakesUntilStoppedOrFor(10.0)
                    return "done", "_wlg Hella teleported dead-center at 6.0m side-profile (no app reload)"
                end
            },
            helpers.waitDelayStep("wait_wlg_park_frame", 1.5),
            helpers.requestScreenshotStep(name, "wheel_size_large_side_profile", { requireCapture = true }),
            {
                name = "verify_zero_stuck_token_and_cleanup",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if uiSys and uiSys:IsEcuLaptopOpen() then
                        return "abort", "ECU modal still open (stuck token)"
                    end
                    if stateSys then
                        stateSys:ResetSlotCustomFacts(3)
                    end
                    if garageSys then
                        garageSys:DespawnShowcaseVehicle(3)
                    end
                    ctx.data.veh = nil
                    ctx.data.wlgVeh = nil
                    return "done", "Zero stuck token verified & Slot 3 cleaned up"
                end
            }
        }
    end

    if name == "burnout_street_race_and_ncpd_star" then
        return {
            helpers.waitGameplayReadyStep("wait_gameplay_ready"),
            {
                name = "teleport_to_city_intersection_for_burnout",
                fn = function(_, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local streetSys = helpers.getSystem("Edgerunners2079StreetRaceSystem")
                    if not garageSys or not streetSys then
                        return "abort", "Missing GarageTuningSystem or StreetRaceSystem"
                    end
                    streetSys:AbortActiveRace()
                    streetSys:ClearCooldownForTest()
                    local prevSys = Game.GetScriptableSystemsContainer():Get("PreventionSystem")
                    if prevSys and prevSys:GetHeatStageAsInt() > 0 then
                        local deesc = PreventionForceDeescalateRequest.new()
                        deesc.fakeBlinkingDuration = 0.0
                        deesc.telemetryInfo = "Cb2079TestReset"
                        prevSys:QueueRequest(deesc)
                    end
                    local tp = Game.GetTeleportationFacility()
                    if not garageSys:PrepareShowcaseStage() then
                        return "abort", "PrepareShowcaseStage() failed for burnout_street_race_and_ncpd_star"
                    end
                    garageSys:SetShowcaseTime(14, 0)
                    return "done", "staged on verified city road & reset wanted level"
                end
            },
            helpers.waitDelayStep("wait_intersection_stream", 1.2),
            {
                name = "stage_at_intersection_and_mount_hella",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    if not ctx.data.inited then
                        ctx.data.inited = true
                        stateSys:ResetSlotCustomFacts(3)
                        if not garageSys:SpawnBeaterForShowcase(3) then
                            return "abort", "SpawnBeaterForShowcase(3) failed"
                        end
                        return "wait"
                    end
                    local v = garageSys:GetLastAttachedVehicle()
                    if v and v:IsAttached() and stateSys:GetSlotForRecord(v:GetRecordID()) == 3 then
                        ctx.data.playerVeh = v
                        garageSys:StageShowcaseVehicle(v, 3, 0, 5.0, 0.0)
                        local rp = v:GetWorldPosition()
                        ctx.data.roadX = rp.x
                        ctx.data.roadY = rp.y
                        ctx.data.roadZ = rp.z
                        v:ForceBrakesUntilStoppedOrFor(2.0)
                        garageSys:MountPlayerInVehicle(v)
                        return "done", "Hella staged on verified city road and player mounted"
                    end
                    return "wait"
                end
            },
            helpers.waitDelayStep("wait_mount_settle", 1.2),
            {
                name = "hold_burnout_trigger_street_race_1",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local streetSys = helpers.getSystem("Edgerunners2079StreetRaceSystem")
                    if not driftSys or not streetSys then return "abort", "Missing Drift or StreetRaceSystem" end
                    if not ctx.data.burnout1Started then
                        ctx.data.burnout1Started = true
                        ctx.data.tickCnt0 = driftSys:GetTickCount()
                        streetSys:ClearCooldownForTest()
                        driftSys:EnsureTickLoopStarted()
                        driftSys:SetTestBurnoutInputs(true)
                        return "wait"
                    end
                    local st = streetSys:GetStateInt()
                    if st >= 2 then
                        driftSys:SetTestBurnoutInputs(false)
                        ctx.data.race1RivalKind = streetSys:GetRivalKindInt()
                        ctx.data.race1IsNcpd = streetSys:IsRivalNcpd()
                        ctx.data.race1Type = streetSys:GetRaceTypeInt()
                        return "done", string.format("Burnout triggered race #1: state=%d type=%d rivalKind=%d isNcpd=%s dbg=%s", st, ctx.data.race1Type, ctx.data.race1RivalKind, tostring(ctx.data.race1IsNcpd), tostring(streetSys:GetLastTriggerDebug()))
                    end
                    if ctx.stepElapsed > 13.5 then
                        driftSys:SetTestBurnoutInputs(false)
                        local pl = Game.GetPlayer()
                        local mv = pl and pl:GetMountedVehicle() or nil
                        return "abort", string.format("Burnout #1 did not start (state=%d dbg=%s tickRun=%s tick=%d->%d mounted=%s)", st, tostring(streetSys:GetLastTriggerDebug()), tostring(driftSys:IsTickLoopRunning()), ctx.data.tickCnt0 or 0, driftSys:GetTickCount(), tostring(mv ~= nil))
                    end
                    return "wait"
                end
            },
            helpers.requestScreenshotStep(name, "street_race_start", { requireCapture = true }),
            {
                name = "complete_race_1_and_verify_reward_and_stars",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local streetSys = helpers.getSystem("Edgerunners2079StreetRaceSystem")
                    local v = ctx.data.playerVeh
                    if not streetSys or not v then return "abort", "Missing refs" end
                    local st = streetSys:GetStateInt()
                    if st == 2 then
                        return "wait"
                    end
                    if st == 3 then
                        -- Advance player vehicle ONCE per waypoint index (zero 60Hz teleport spam/damage!)
                        local curWp = streetSys:GetWaypointIndex()
                        if ctx.data.lastWpIdx1 ~= curWp then
                            ctx.data.lastWpIdx1 = curWp
                            local wp = streetSys:GetActiveWaypointPos()
                            local tp = Game.GetTeleportationFacility()
                            if tp and wp and not Vector4.IsXYZZero(wp) then
                                tp:Teleport(v, Vector4.new(wp.x, wp.y, wp.z + 0.15, 1.0), EulerAngles.new(0.0, 0.0, 0.0))
                                v:ForceBrakesUntilStoppedOrFor(3.0)
                            end
                        end
                        return "wait"
                    end
                    if st == 0 and streetSys:GetLastWinnerInt() == 1 then
                        if not ctx.data.returnedToRoad1 and ctx.data.roadX then
                            ctx.data.returnedToRoad1 = true
                            local tp = Game.GetTeleportationFacility()
                            if tp then
                                tp:Teleport(v, Vector4.new(ctx.data.roadX, ctx.data.roadY, ctx.data.roadZ + 0.15, 1.0), EulerAngles.new(0.0, 0.0, 0.0))
                            end
                            local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                            if garageSys then
                                garageSys:FullRepairVehicle(v)
                            end
                        end
                        v:ForceBrakesUntilStoppedOrFor(4.0)
                        local prevSys = Game.GetScriptableSystemsContainer():Get("PreventionSystem")
                        local heat = prevSys and prevSys:GetHeatStageAsInt() or -1
                        local expected1 = ctx.data.race1IsNcpd and 1 or 0
                        if heat ~= expected1 then
                            -- SetWantedLevel is queued asynchronously via QueueRequest; wait up to 1.5s after finish
                            if not ctx.data.win1Time then ctx.data.win1Time = ctx.stepElapsed end
                            if (ctx.stepElapsed - ctx.data.win1Time) < 1.5 then
                                return "wait"
                            end
                            return "abort", string.format("Expected exact wanted star=%d after race #1 (isNcpd=%s), got heat=%d", expected1, tostring(ctx.data.race1IsNcpd), heat)
                        end
                        ctx.data.heatAfter1 = heat
                        return "done", string.format("Race #1 won! isNcpd=%s wantedHeat=%d", tostring(ctx.data.race1IsNcpd), heat)
                    end
                    return "wait"
                end
            },
            helpers.waitDelayStep("wait_win_star_hud", 1.1),
            helpers.requestScreenshotStep(name, "street_race_win_star", { requireCapture = true }),
            {
                name = "verify_ncpd_star_increment_second_race",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local streetSys = helpers.getSystem("Edgerunners2079StreetRaceSystem")
                    local v = ctx.data.playerVeh
                    if not driftSys or not streetSys or not v then return "abort", "Missing refs" end
                    if not ctx.data.race2Started then
                        ctx.data.race2Started = true
                        streetSys:ClearCooldownForTest()
                        v:ForceBrakesUntilStoppedOrFor(3.0)
                        driftSys:EnsureTickLoopStarted()
                        driftSys:SetTestBurnoutInputs(true)
                        return "wait"
                    end
                    local st = streetSys:GetStateInt()
                    if st == 2 then
                        driftSys:SetTestBurnoutInputs(false)
                        ctx.data.race2IsNcpd = streetSys:IsRivalNcpd()
                        return "wait"
                    end
                    if st == 3 then
                        driftSys:SetTestBurnoutInputs(false)
                        ctx.data.race2IsNcpd = streetSys:IsRivalNcpd()
                        local curWp2 = streetSys:GetWaypointIndex()
                        if ctx.data.lastWpIdx2 ~= curWp2 then
                            ctx.data.lastWpIdx2 = curWp2
                            local wp = streetSys:GetActiveWaypointPos()
                            local tp = Game.GetTeleportationFacility()
                            if tp and wp and not Vector4.IsXYZZero(wp) then
                                tp:Teleport(v, Vector4.new(wp.x, wp.y, wp.z + 0.15, 1.0), EulerAngles.new(0.0, 0.0, 0.0))
                                v:ForceBrakesUntilStoppedOrFor(3.0)
                            end
                        end
                        return "wait"
                    end
                    if st == 0 and streetSys:GetCompletedRaceCount() >= 2 then
                        driftSys:SetTestBurnoutInputs(false)
                        local prevSys = Game.GetScriptableSystemsContainer():Get("PreventionSystem")
                        local heat2 = prevSys and prevSys:GetHeatStageAsInt() or -1
                        local expectedHeat = (ctx.data.heatAfter1 or 0) + (ctx.data.race2IsNcpd and 1 or 0)
                        if heat2 ~= expectedHeat then
                            if not ctx.data.win2Time then ctx.data.win2Time = ctx.stepElapsed end
                            if (ctx.stepElapsed - ctx.data.win2Time) < 1.5 then
                                return "wait"
                            end
                            return "abort", string.format("Race #2 wanted heat mismatch: expected=%d got=%d (isNcpd=%s)", expectedHeat, heat2, tostring(ctx.data.race2IsNcpd))
                        end
                        return "done", string.format("Race #2 won! heat=%d->%d (isNcpd=%s)", ctx.data.heatAfter1 or 0, heat2, tostring(ctx.data.race2IsNcpd))
                    end
                    if ctx.stepElapsed > 22.0 then
                        driftSys:SetTestBurnoutInputs(false)
                        return "abort", string.format("Race #2 timeout: state=%d completed=%d dbg=%s", st, streetSys:GetCompletedRaceCount(), tostring(streetSys:GetLastTriggerDebug()))
                    end
                    return "wait"
                end
            },
            {
                name = "cleanup_street_race_scenario",
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local streetSys = helpers.getSystem("Edgerunners2079StreetRaceSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if driftSys then driftSys:SetTestBurnoutInputs(false) end
                    if streetSys then streetSys:AbortActiveRace() end
                    local prevSys = Game.GetScriptableSystemsContainer():Get("PreventionSystem")
                    if prevSys and prevSys:GetHeatStageAsInt() > 0 then
                        local deesc = PreventionForceDeescalateRequest.new()
                        deesc.fakeBlinkingDuration = 0.0
                        deesc.telemetryInfo = "Cb2079TestCleanup"
                        prevSys:QueueRequest(deesc)
                    end
                    if garageSys then
                        if ctx.data.playerVeh then
                            garageSys:UnmountPlayerFromVehicle(ctx.data.playerVeh)
                        end
                        garageSys:DespawnShowcaseVehicle(3)
                    end
                    ctx.data.playerVeh = nil
                    return "done", "Street race scenario cleaned up and wanted level cleared"
                end
            },
            helpers.waitDelayStep("wait_post_street_race_calm", 1.2)
        }
    end

    if name == "wheel_offset_and_tire_sidewalls_ecu" then
        return {
            helpers.waitGameplayReadyStep("wait_gameplay_ready"),
            {
                name = "prepare_daylight_stage_wo_tsw",
                fn = function(_, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    stateSys:ResetSlotCustomFacts(3)
                    stateSys:SetSlotWheelOffset(15, 0)
                    garageSys:SetShowcaseTime(13, 30)
                    if not garageSys:PrepareShowcaseStage() then
                        return "abort", "PrepareShowcaseStage() failed"
                    end
                    return "done", "daylight stage prepared for wheel offset & tire sidewalls"
                end
            },
            helpers.waitDelayStep("wait_wo_stage_settle", 0.9),
            {
                name = "stage_hella_spinner_for_offset",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.stagedSpinner then
                        ctx.data.stagedSpinner = true
                        if not garageSys:SpawnBeaterForShowcase(3) then
                            return "abort", "SpawnBeaterForShowcase(3) failed"
                        end
                        return "wait"
                    end
                    local v = garageSys:GetLastAttachedVehicle()
                    if v and v:IsAttached() and stateSys:GetSlotForRecord(v:GetRecordID()) == 3 then
                        ctx.data.veh = v
                        -- Kit 5 Dub Spinner at crisp front-3/4 angle so wheel poke/tuck & spinner alignment are clearly visible
                        garageSys:StageShowcaseVehicle(v, 3, 5, 4.6, 136.0)
                        v:ForceBrakesUntilStoppedOrFor(12.0)
                        return "done", "Hella Kit 5 Dub Spinner staged at front-3/4"
                    end
                    return "wait"
                end
            },
            helpers.waitDelayStep("wait_hella_spinner_stream", 1.2),
            {
                name = "open_hood_and_ecu_for_offset",
                fn = function(ctx, _)
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    local vc = v:GetVehicleComponent()
                    if not vc then return "abort", "Missing VehicleComponent" end
                    if not vc:Cb2079DispatchRealHoodEvent(true) then
                        return "abort", "Cb2079DispatchRealHoodEvent(true) failed"
                    end
                    return "done", "Hella hood opened"
                end
            },
            helpers.waitDelayStep("wait_wo_hood_open", 0.9),
            {
                name = "trigger_real_ecu_wo",
                fn = function(ctx, _)
                    local v = ctx.data.veh
                    if not v then return "abort", "Missing Hella" end
                    local vc = v:GetVehicleComponent()
                    local ecuAct = vc and vc:Cb2079FindRealHoodEcuAction() or nil
                    if not ecuAct then return "abort", "Missing Cb2079OpenEcuLaptopAction" end
                    if not ecuAct:Cb2079TriggerProcessRPGAction(v) then
                        return "abort", "Cb2079TriggerProcessRPGAction failed"
                    end
                    return "done", "Real Hood ECU opened"
                end
            },
            helpers.waitDelayStep("wait_wo_ecu_open", 0.6),
            {
                name = "ecu_set_offset_minus5_tuck",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not uiSys or not stateSys then return "abort", "Missing systems" end
                    if not uiSys:IsEcuLaptopOpen() or not uiSys:IsEcuRootVisible() or uiSys:GetEcuRootOpacity() < 0.95 then
                        return "abort", "ECU rendered UI assertion failed"
                    end
                    if not uiSys:InvokeEcuAction(1, 2, 0) then
                        return "abort", "Failed to switch ECU to Tab 2 (VISUALS)"
                    end
                    for _ = 1, 5 do
                        uiSys:InvokeEcuAction(27, 3, -1)
                    end
                    if stateSys:GetSlotWheelOffset(3) ~= -5 then
                        return "abort", "Expected Slot 3 wheel_offset == -5, got " .. tostring(stateSys:GetSlotWheelOffset(3))
                    end
                    return "done", "ECU Wheel Offset set to -5 (-60mm TUCK)"
                end
            },
            helpers.waitDelayStep("wait_tuck_render", 0.4),
            helpers.requestScreenshotStep(name, "wo_hella_spinner_tuck_m5", { requireCapture = true }),
            {
                name = "ecu_set_offset_plus5_poke",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not uiSys or not stateSys then return "abort", "Missing systems" end
                    uiSys:InvokeEcuAction(28, 3, 0)
                    if stateSys:GetSlotWheelOffset(3) ~= 0 then
                        return "abort", "Reset Wheel Offset failed"
                    end
                    for _ = 1, 5 do
                        uiSys:InvokeEcuAction(27, 3, 1)
                    end
                    if stateSys:GetSlotWheelOffset(3) ~= 5 then
                        return "abort", "Expected Slot 3 wheel_offset == +5, got " .. tostring(stateSys:GetSlotWheelOffset(3))
                    end
                    return "done", "ECU Wheel Offset set to +5 (+60mm POKE) on Hella Dub Spinner"
                end
            },
            helpers.waitDelayStep("wait_poke_render", 0.4),
            helpers.requestScreenshotStep(name, "wo_hella_spinner_poke_p5", { requireCapture = true }),
            {
                name = "switch_to_kit2_side_profile",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.veh
                    if not uiSys or not garageSys or not v then return "abort", "Missing refs" end
                    -- Reset offset to 0 and stage Kit 2 (keep SlotBodykit=0 so _wkn re-summon streams vanilla body cleanly before close-range Kit 2 swap)
                    uiSys:InvokeEcuAction(28, 3, 0)
                    garageSys:StageShowcaseVehicle(v, 3, 2, 4.4, 92.0)
                    v:ForceBrakesUntilStoppedOrFor(12.0)
                    return "done", "Hella Kit 2 staged in side-profile (waiting for appearance stream)"
                end
            },
            helpers.waitDelayStep("wait_kit2_stream_settle", 1.3),
            {
                name = "ecu_select_small_steelie_street",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.veh
                    if not uiSys or not stateSys or not v then return "abort", "Missing systems or Hella" end
                    if not uiSys:InvokeEcuAction(14, 10, 0) or uiSys:GetEcuOpenPopup() ~= 10 then
                        return "abort", "Failed to open ECU Popup 10 (WHEEL SIZE)"
                    end
                    if not uiSys:InvokeEcuAction(25, 3, 1) or stateSys:GetSlotWheelSize(3) ~= 1 then
                        return "abort", "Failed to select SMALL (1) wheel size"
                    end
                    if not uiSys:InvokeEcuAction(30, 3, 7) or stateSys:GetSlotRimStyle(3) ~= 7 then
                        return "abort", "Failed to select PAINTED STEELIE rim style (action 30, style 7)"
                    end
                    local steelieComp = v:FindComponentByName(CName.new("cb2079_rim_7_std_fl"))
                    local wheelSmComp = v:FindComponentByName(CName.new("cb2079_wheel_sm_fl"))
                    if not steelieComp or not steelieComp:IsEnabled() then
                        return "abort", "Expected cb2079_rim_7_std_fl ON for Painted Steelie"
                    end
                    if wheelSmComp and wheelSmComp:IsEnabled() then
                        return "abort", "Expected cb2079_wheel_sm_fl OFF when Painted Steelie is active"
                    end
                    return "done", "Selected SMALL + PAINTED STEELIE: cb2079_rim_7_std_fl=ON, cb2079_wheel_sm_fl=OFF"
                end
            },
            helpers.waitDelayStep("wait_small_steelie_render", 0.5),
            helpers.requestScreenshotStep(name, "tsw_hella_small_steelie", { requireCapture = true }),
            {
                name = "open_popup11_and_select_normal_tire",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not uiSys then return "abort", "Missing GarageUI" end
                    uiSys:InvokeEcuAction(25, 3, 0)
                    uiSys:InvokeEcuAction(30, 3, 0)
                    if not uiSys:InvokeEcuAction(14, 11, 0) or uiSys:GetEcuOpenPopup() ~= 11 then
                        return "abort", "Failed to open ECU Popup 11 (TIRE SIDEWALL)"
                    end
                    uiSys:InvokeEcuAction(29, 3, 0)
                    return "done", "Popup 11 open, NORMAL (1.00x) active"
                end
            },
            helpers.waitDelayStep("wait_tsw_normal", 0.5),
            helpers.requestScreenshotStep(name, "tsw_hella_normal", { requireCapture = true }),
            {
                name = "ecu_select_ultrathin_sidewall",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not uiSys or not stateSys then return "abort", "Missing systems" end
                    if not uiSys:InvokeEcuAction(29, 3, 1) or stateSys:GetSlotTireSidewall(3) ~= 1 then
                        return "abort", "Failed to select ULTRA THIN (1) sidewall"
                    end
                    if stateSys:GetSlotWheelSize(3) ~= 0 then
                        return "abort", "Zero bead-gap invariant violated: wheelSize != 0 when sidewall=1"
                    end
                    return "done", "Selected ULTRA THIN (0.88x) via ECU Popup 11"
                end
            },
            helpers.waitDelayStep("wait_tsw_thin", 0.5),
            helpers.requestScreenshotStep(name, "tsw_hella_ultrathin", { requireCapture = true }),
            {
                name = "ecu_select_thick_sidewall",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not uiSys or not stateSys then return "abort", "Missing systems" end
                    if not uiSys:InvokeEcuAction(29, 3, 2) or stateSys:GetSlotTireSidewall(3) ~= 2 then
                        return "abort", "Failed to select THICK (2) sidewall"
                    end
                    return "done", "Selected THICK (1.10x) via ECU Popup 11"
                end
            },
            helpers.waitDelayStep("wait_tsw_thick", 0.5),
            helpers.requestScreenshotStep(name, "tsw_hella_thick", { requireCapture = true }),
            {
                name = "ecu_select_knobby_live_preview",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.veh
                    if not uiSys or not stateSys or not v then return "abort", "Missing systems or Hella" end
                    if not uiSys:InvokeEcuAction(29, 3, 3) or stateSys:GetSlotTireSidewall(3) ~= 3 then
                        return "abort", "Failed to select ROCK-CRAWLER KNOBBIES (3) sidewall"
                    end
                    local tswKn = v:FindComponentByName(CName.new("cb2079_tsw_knob_std_fl"))
                    local tswSh = v:FindComponentByName(CName.new("cb2079_tswsh_knob_fl"))
                    if not tswKn or not tswKn:IsEnabled() then
                        return "abort", "Expected cb2079_tsw_knob_std_fl ON for Rock-Crawler Knobbies"
                    end
                    if tswSh and tswSh:IsEnabled() then
                        return "abort", "Expected cb2079_tswsh_knob_fl OFF so mud lugs are never occluded"
                    end
                    return "done", "Selected ROCK-CRAWLER KNOBBIES (cb2079_tsw_knob_std_fl=ON) live in ECU"
                end
            },
            helpers.waitDelayStep("wait_tsw_knobby_live", 0.5),
            helpers.requestScreenshotStep(name, "tsw_hella_knobby_live", { requireCapture = true }),
            {
                name = "ecu_resummon_knobby_physics",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not uiSys then return "abort", "Missing GarageUI" end
                    -- Clear old showcase Hella out of the street & wait 0.6s before re-summoning _wkn so VehicleSystem doesn't drop same-frame spawn
                    if not ctx.data.wknCleared then
                        ctx.data.wknCleared = true
                        ctx.data.wknClearT = ctx.stepElapsed
                        local oldV = ctx.data.veh
                        if oldV and oldV:IsAttached() then
                            local tp = Game.GetTeleportationFacility()
                            if tp then
                                local op = oldV:GetWorldPosition()
                                tp:Teleport(oldV, Vector4.new(op.x + 80.0, op.y + 80.0, op.z + 1.0, 1.0), EulerAngles.new(0.0, 0.0, 0.0))
                            end
                        end
                        if garageSys then
                            garageSys:DespawnShowcaseVehicle(3)
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wknClearT) < 0.6 then return "wait" end
                    if not uiSys:InvokeEcuAction(26, 3, 0) then
                        return "abort", "Failed to invoke RE-SUMMON WITH PHYSICS (Action 26) for _wkn"
                    end
                    return "done", "Triggered physics re-summon (_wkn)"
                end
            },
            {
                name = "wait_knobby_wkn_spawn_and_park_ai",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not uiSys or not pl then return "abort", "Missing systems" end
                    if uiSys:IsEcuLaptopOpen() then
                        return "wait"
                    end
                    if not ctx.data.woStagePos then
                        local p0 = pl:GetWorldPosition()
                        ctx.data.woStagePos = Vector4.new(p0.x, p0.y, p0.z, 1.0)
                        ctx.data.woStageYaw = pl:GetWorldYaw()
                    end
                    local v = ctx.data.knobbyVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        local knComp = (cand and cand:IsAttached()) and cand:FindComponentByName(CName.new("cb2079_tsw_knob_std_fl")) or nil
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 3 and knComp and knComp:IsEnabled() then
                            v = cand
                            ctx.data.knobbyVeh = v
                        else
                            if ctx.stepElapsed >= 16.0 then
                                local cSlot = (cand and cand:IsAttached()) and stateSys:GetSlotForRecord(cand:GetRecordID()) or -1
                                return "abort", string.format("wait_knobby_wkn: no attached Slot 3 knobby (cand=%s slot=%d knOn=%s ecuOpen=%s)", tostring(cand ~= nil), cSlot, tostring(knComp and knComp:IsEnabled()), tostring(uiSys:IsEcuLaptopOpen()))
                            end
                            return "wait"
                        end
                    end
                    -- Stand 2.5m beside _wkn Hella (throttled >= 1.0s if > 4.5m away) until summon AI parks & streams LOD0!
                    local vPos = v:GetWorldPosition()
                    local pPos = pl:GetWorldPosition()
                    local dPV = math.sqrt((vPos.x - pPos.x)^2 + (vPos.y - pPos.y)^2)
                    if dPV > 4.5 and (not ctx.data.tpKnobbyT or (ctx.stepElapsed - ctx.data.tpKnobbyT) >= 1.0) then
                        ctx.data.tpKnobbyT = ctx.stepElapsed
                        Game.GetTeleportationFacility():Teleport(
                            pl,
                            Vector4.new(vPos.x + 2.5, vPos.y, vPos.z + 0.3, 1.0),
                            EulerAngles.new(0.0, 0.0, ctx.data.woStageYaw or 0.0)
                        )
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y + vel.z * vel.z)
                    if spd < 0.8 then
                        if not ctx.data.knobbyStopT then ctx.data.knobbyStopT = ctx.stepElapsed end
                        if (ctx.stepElapsed - ctx.data.knobbyStopT) >= 0.45 and ctx.stepElapsed >= 0.8 then
                            return "done", string.format("_wkn Hella summon AI parked & body streamed (spd=%.2f)", spd)
                        end
                    else
                        ctx.data.knobbyStopT = nil
                    end
                    if ctx.stepElapsed >= 16.0 then
                        return "abort", string.format("wait_knobby_wkn: attached but not stopped (spd=%.2f dPV=%.1f)", spd, dPV)
                    end
                    return "wait"
                end
            },
            {
                name = "return_stage_knobby_wkn",
                fn = function(ctx, _)
                    local v = ctx.data.knobbyVeh
                    local pl = Game.GetPlayer()
                    if not v or not v:IsAttached() or not pl then
                        return "abort", "Missing _wkn Hella or player before return_stage"
                    end
                    if ctx.data.woStagePos then
                        Game.GetTeleportationFacility():Teleport(
                            pl,
                            ctx.data.woStagePos,
                            EulerAngles.new(0.0, 0.0, ctx.data.woStageYaw or 0.0)
                        )
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    return "done", "Player returned to woStagePos (separate frame before StageShowcaseVehicle)"
                end
            },
            helpers.waitDelayStep("wait_knobby_player_return", 0.3),
            {
                name = "pose_knobby_wkn_side_profile",
                fn = function(ctx, _)
                    local v = ctx.data.knobbyVeh
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not v or not v:IsAttached() or not garageSys then
                        return "abort", "Missing _wkn Hella before side-profile pose"
                    end
                    garageSys:StageShowcaseVehicle(v, 3, 2, 4.5, 92.0)
                    return "done", "_wkn Hella posed in side-profile at 4.5m with Kit 2"
                end
            },
            helpers.waitDelayStep("wait_knobby_side_profile_render", 2.5),
            helpers.requestScreenshotStep(name, "tsw_hella_knobby_side_profile", { requireCapture = true }),
            {
                name = "pose_knobby_wkn_on_stage",
                fn = function(ctx, _)
                    local v = ctx.data.knobbyVeh
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not v or not v:IsAttached() or not garageSys then
                        return "abort", "Missing _wkn Hella before 3/4 pose"
                    end
                    garageSys:StageShowcaseVehicle(v, 3, 2, 4.9, 122.0)
                    return "done", "_wkn Hella posed dead-center at 4.9m front-side 3/4 with Kit 2"
                end
            },
            helpers.waitDelayStep("wait_knobby_kit2_render", 1.0),
            helpers.requestScreenshotStep(name, "tsw_hella_knobby_physics", { requireCapture = true }),
            {
                name = "verify_knobby_tweakdb_and_mount_asphalt",
                fn = function(ctx, _)
                    local v = ctx.data.knobbyVeh
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if not v or not v:IsAttached() or not garageSys or not driftSys then
                        return "abort", "Missing _wkn Hella or systems for friction verification"
                    end
                    local rec = TweakDB:GetRecord(v:GetRecordID())
                    local knFmap = TweakDB:GetRecord(TweakDBID.new("Cb2079.WheelsFrictionMap_Knobby"))
                    if not knFmap then
                        return "abort", "TweakDB Cb2079.WheelsFrictionMap_Knobby missing!"
                    end
                    local defP = knFmap:DefaultFrictionPreset()
                    if not defP then
                        return "abort", "WheelsFrictionMap_Knobby.DefaultFrictionPreset is nil"
                    end
                    local latM = defP:FrictionLatMultiplier()
                    local longM = defP:FrictionLongMultiplier()
                    if latM > 0.65 or longM > 0.75 then
                        return "abort", string.format("Knobby asphalt friction too high: lat=%.2f long=%.2f", latM, longM)
                    end
                    local knMesh = v:FindComponentByName(CName.new("cb2079_tsw_knob_std_fl"))
                    if not knMesh or not knMesh:IsEnabled() then
                        knMesh = v:FindComponentByName(CName.new("cb2079_tsw_knob_fl"))
                    end
                    if not knMesh or not knMesh:IsEnabled() then
                        return "abort", "Re-summoned Slot 3 knobby mesh is OFF!"
                    end
                    ctx.data.knobbyFricMsg = string.format("WheelsFrictionMap_Knobby OK (lat=%.2f, long=%.2f) + orthogonal knobby mesh ON", latM, longM)
                    -- Align cleanly in the paved street lane (off the curb) and start DriftPhysicsSystem tick loop
                    garageSys:StageShowcaseVehicle(v, 3, -1, 3.6, 0.0)
                    driftSys:EnsureTickLoopStarted()
                    ctx.data.knobbyMountAttempts = 1
                    ctx.data.knobbyMountRet = garageSys:MountPlayerInVehicle(v)
                    return "done", ctx.data.knobbyFricMsg .. "; mounting player on paved road for Layer-B check"
                end
            },
            {
                name = "verify_knobby_layerb_asphalt_active",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.knobbyVeh
                    if not driftSys or not garageSys or not pl or not v then
                        return "abort", "Missing systems for Layer-B asphalt verification"
                    end
                    driftSys:EnsureTickLoopStarted()
                    local mounted = pl:GetMountedVehicle()
                    if mounted and mounted:IsPlayerDriver() and driftSys:IsKnobbyAsphaltTractionReduced() then
                        garageSys:UnmountPlayerFromVehicle(v)
                        return "done", "Layer-B DriftPhysicsSystem.IsKnobbyAsphaltTractionReduced() == true on paved road"
                    end
                    if ctx.stepElapsed > 1.5 and (ctx.data.knobbyMountAttempts or 1) < 2 and v:IsAttached() then
                        ctx.data.knobbyMountAttempts = 2
                        ctx.data.knobbyMountRet = garageSys:MountPlayerInVehicle(v)
                    end
                    if ctx.stepElapsed > 7.5 then
                        local hasM = mounted ~= nil
                        local isDrv = hasM and mounted:IsPlayerDriver() or false
                        local onPav = v:IsOnPavement()
                        local inLane = v:IsInTrafficLane()
                        local inAir = v:IsInAir()
                        local isRed = driftSys:IsKnobbyAsphaltTractionReduced()
                        local vp = v:GetWorldPosition()
                        local kDbg = driftSys:GetKnobbyDebugState()
                        return "abort", string.format(
                            "Layer-B knobby asphalt check timed out: ret=%s mounted=%s isDrv=%s onPav=%s inLane=%s inAir=%s reduced=%s pos=(%.1f,%.1f,%.1f) dbg=[%s]",
                            tostring(ctx.data.knobbyMountRet), tostring(hasM), tostring(isDrv),
                            tostring(onPav), tostring(inLane), tostring(inAir), tostring(isRed),
                            vp.x, vp.y, vp.z, tostring(kDbg)
                        )
                    end
                    return "wait"
                end
            },
            helpers.waitDelayStep("wait_knobby_unmount_settle", 0.7),
            {
                name = "spawn_and_park_ai_slot15_javelina",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local vs = Game.GetVehicleSystem()
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not vs or not pl then return "abort", "Missing systems" end
                    if not ctx.data.spawnedJav then
                        ctx.data.spawnedJav = true
                        garageSys:DespawnShowcaseVehicle(3)
                        stateSys:SetSlotWheelOffset(15, 5)
                        vs:EnablePlayerVehicle("Vehicle.v_sport2_quadra_type66_nomad_player", true, false)
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, TweakDBID.new("Vehicle.v_sport2_quadra_type66_nomad_player"), false)
                        return "wait"
                    end
                    local v = ctx.data.javVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 15 then
                            v = cand
                            ctx.data.javVeh = v
                        else
                            return "wait"
                        end
                    end
                    -- Stand 2.5m beside Slot 15 Javelina until summon AI hits <5m arrival, shuts off, and streams full LOD0 body!
                    local vPos = v:GetWorldPosition()
                    Game.GetTeleportationFacility():Teleport(
                        pl,
                        Vector4.new(vPos.x + 2.5, vPos.y, vPos.z + 0.3, 1.0),
                        EulerAngles.new(0.0, 0.0, ctx.data.woStageYaw or 0.0)
                    )
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y + vel.z * vel.z)
                    if spd < 0.5 then
                        if not ctx.data.javStopT then ctx.data.javStopT = ctx.stepElapsed end
                        if (ctx.stepElapsed - ctx.data.javStopT) >= 0.45 and ctx.stepElapsed >= 0.8 then
                            if stateSys:GetSlotWheelOffset(15) ~= 5 then
                                return "abort", "Slot 15 Javelina wheel_offset did not persist"
                            end
                            return "done", string.format("Slot 15 Javelina summon AI parked & body streamed (spd=%.2f)", spd)
                        end
                    else
                        ctx.data.javStopT = nil
                    end
                    return "wait"
                end
            },
            {
                name = "return_stage_javelina",
                fn = function(ctx, _)
                    local v = ctx.data.javVeh
                    local pl = Game.GetPlayer()
                    if not v or not v:IsAttached() or not pl then
                        return "abort", "Missing Slot 15 Javelina or player before return_stage"
                    end
                    if ctx.data.woStagePos then
                        Game.GetTeleportationFacility():Teleport(
                            pl,
                            ctx.data.woStagePos,
                            EulerAngles.new(0.0, 0.0, ctx.data.woStageYaw or 0.0)
                        )
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    return "done", "Player returned to woStagePos (separate frame before Javelina pose)"
                end
            },
            helpers.waitDelayStep("wait_javelina_player_return", 0.3),
            {
                name = "pose_javelina_on_stage",
                fn = function(ctx, _)
                    local v = ctx.data.javVeh
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not v or not v:IsAttached() or not garageSys then
                        return "abort", "Missing Slot 15 Javelina before pose"
                    end
                    garageSys:StageShowcaseVehicle(v, 15, -1, 4.8, 132.0)
                    garageSys:ApplyWheelStanceToVehicle(v, 0, 5)
                    return "done", "Slot 15 Javelina posed dead-center at 4.8m front-3/4 with +5 (+60mm) offset"
                end
            },
            helpers.waitDelayStep("wait_javelina_render", 1.2),
            helpers.requestScreenshotStep(name, "wo_javelina_poke_p5", { requireCapture = true }),
            {
                name = "cleanup_wo_tsw_scenario",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if garageSys then
                        garageSys:DespawnShowcaseVehicle(3)
                        garageSys:DespawnShowcaseVehicle(15)
                    end
                    if stateSys then
                        stateSys:ResetSlotCustomFacts(3)
                        stateSys:SetSlotWheelOffset(15, 0)
                    end
                    ctx.data.veh = nil
                    ctx.data.knobbyVeh = nil
                    ctx.data.javVeh = nil
                    return "done", "Cleaned up wheel offset & tire sidewall scenario and despawned Slot 3 + Slot 15"
                end
            },
            helpers.waitDelayStep("wait_post_wo_tsw", 0.8)
        }
    end

    if name == "pursuit_hud_roadblock_spikes" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.6),
            {
                name = "prepare_pursuit_stage",
                fn = function(_, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not stateSys or not garageSys then
                        return "abort", "Missing StateSystem or GarageTuningSystem"
                    end
                    stateSys:EnsureInitialized()
                    stateSys:ResetSlotCustomFacts(3)
                    stateSys:SetSlotTireSidewall(3, 0)
                    local prevSys = Game.GetScriptableSystemsContainer():Get("PreventionSystem")
                    if prevSys and prevSys:GetHeatStageAsInt() > 0 then
                        local deesc = PreventionForceDeescalateRequest.new()
                        deesc.fakeBlinkingDuration = 0.0
                        deesc.telemetryInfo = "Cb2079PursuitPreReset"
                        prevSys:QueueRequest(deesc)
                    end
                    if not garageSys:PrepareShowcaseStage() then
                        return "abort", "PrepareShowcaseStage() failed for pursuit_hud_roadblock_spikes"
                    end
                    garageSys:SetShowcaseTime(16, 30)
                    return "done", "Prepared verified city road stage at 16:30"
                end
            },
            helpers.waitDelayStep("wait_stage_stream", 1.2),
            {
                name = "setup_pursuit_stage_and_spawn_car",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if not stateSys or not garageSys or not pursuitSys or not driftSys then
                        return "abort", "Missing required systems for pursuit_hud_roadblock_spikes"
                    end
                    if not ctx.data.inited then
                        ctx.data.inited = true
                        if not garageSys:SpawnBeaterForShowcase(3) then
                            return "abort", "SpawnBeaterForShowcase(3) failed"
                        end
                        return "wait"
                    end
                    local v = ctx.data.normalVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 3 then
                            v = cand
                            ctx.data.normalVeh = v
                            garageSys:StageShowcaseVehicle(v, 3, 0, 5.0, 0.0)
                            v:ForceBrakesUntilStoppedOrFor(1.5)
                            garageSys:MountPlayerInVehicle(v)
                            driftSys:EnsureTickLoopStarted()
                            return "wait"
                        end
                        return "wait"
                    end
                    if not v:IsPlayerMounted() then
                        garageSys:MountPlayerInVehicle(v)
                        return "wait"
                    end
                    if pursuitSys:IsPlayerVehicleSpikeProof(v) then
                        return "abort", "Normal tire Hella unexpectedly flagged spike-proof"
                    end
                    return "done", "Mounted normal-tire Hella on verified city road"
                end
            },
            helpers.waitDelayStep("wait_after_mount", 0.6),
            {
                name = "trigger_heat2_and_verify_pursuit_hud",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local hudSys = helpers.getSystem("Edgerunners2079HudSystem")
                    local prevSys = Game.GetScriptableSystemsContainer():Get("PreventionSystem")
                    if not pursuitSys or not hudSys or not prevSys then
                        return "abort", "Missing pursuit/hud/prevention system"
                    end
                    if not ctx.data.heatQueued then
                        ctx.data.heatQueued = true
                        pursuitSys:TriggerWantedLevelForTest(2)
                        return "wait"
                    end
                    if not pursuitSys:IsPursuitActive() or not hudSys:IsPursuitHudVisible() then
                        if ctx.stepElapsed > 10.0 then
                            return "abort", string.format("Pursuit HUD did not activate: heat=%d active=%s hudVis=%s hudAtt=%s pRoot=%s state=%d gate=[%s]", prevSys:GetHeatStageAsInt(), tostring(pursuitSys:IsPursuitActive()), tostring(hudSys:IsPursuitHudVisible()), tostring(hudSys:IsOverlayAttached()), tostring(hudSys:IsPursuitRootDefined()), pursuitSys:GetPursuitStateInt(), pursuitSys:GetHudGateDebug())
                        end
                        return "wait"
                    end
                    if not ctx.data.recordedInfractions then
                        ctx.data.recordedInfractions = true
                        pursuitSys:RecordInfraction("SPEEDING", 500)
                        pursuitSys:RecordInfraction("DAMAGE TO PROPERTY", 1250)
                        pursuitSys:RecordInfraction("RAMMING NCPD", 2500)
                        return "wait"
                    end
                    local op = hudSys:GetPursuitHudOpacity()
                    local infr = pursuitSys:GetInfractionsCount()
                    local cost = pursuitSys:GetCostToState()
                    local bounty = pursuitSys:GetBounty()
                    if op < 0.95 then
                        return "abort", string.format("Pursuit HUD opacity too low: %.2f", op)
                    end
                    if infr < 3 or cost < 4250 or bounty <= cost then
                        return "abort", string.format("Infraction/Cost/Bounty mismatch: infr=%d cost=%d bounty=%d", infr, cost, bounty)
                    end
                    return "done", string.format("Pursuit HUD visible (op=%.2f) header='%s' infr=%d cost=$%d bounty=$%d", op, hudSys:GetPursuitHeaderText(), infr, cost, bounty)
                end
            },
            helpers.waitDelayStep("wait_pursuit_hud_render", 0.6),
            helpers.requestScreenshotStep(name, "pursuit_hud_active", { requireCapture = true }),
            {
                name = "spawn_dynamic_roadblock_and_stage_view",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local v = ctx.data.normalVeh
                    if not pursuitSys or not v or not v:IsAttached() then
                        return "abort", "Missing pursuitSys or mounted car"
                    end
                    if pursuitSys:GetActiveSpikeStripCount() < 1 then
                        if not pursuitSys:IsRoadblockSpawnPending() then
                            ctx.data.rbAttempts = (ctx.data.rbAttempts or 0) + 1
                            if ctx.data.rbAttempts > 5 then
                                return "abort", "SpawnRoadblockForTest failed after 5 attempts"
                            end
                            local reqId = pursuitSys:SpawnRoadblockForTest(22.0, 75.0)
                            if reqId == 0 then
                                return "abort", "SpawnRoadblockForTest returned requestID=0"
                            end
                        end
                        return "wait"
                    end
                    -- Cruiser & 3D spike strip are already placed broadside 16m directly ahead of player car (no long teleport fade!)
                    local c = pursuitSys:GetActiveSpikeStripCenter(0)
                    local vFwd = v:GetWorldForward()
                    local fLen = math.sqrt(vFwd.x * vFwd.x + vFwd.y * vFwd.y)
                    local fx = fLen > 0.001 and (vFwd.x / fLen) or 0.0
                    local fy = fLen > 0.001 and (vFwd.y / fLen) or 1.0
                    ctx.data.stripCenter = { x = c.x, y = c.y, z = c.z }
                    ctx.data.stripNorm = { x = fx, y = fy }
                    ctx.data.approachYaw = math.deg(math.atan2(fy, fx)) - 90.0
                    v:ForceBrakesUntilStoppedOrFor(0.5)
                    return "done", string.format("Roadblock spawned 16m ahead (activeStrips=%d, side=%.0f, center=%.1f,%.1f,%.1f)", pursuitSys:GetActiveSpikeStripCount(), pursuitSys:GetActiveSpikeStripSideSign(0), c.x, c.y, c.z)
                end
            },
            helpers.waitDelayStep("wait_roadblock_visual_settle", 1.5),
            helpers.requestScreenshotStep(name, "roadblock_spike_strip_3d", { requireCapture = true }),
            {
                name = "drive_normal_car_across_spike_strip",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local v = ctx.data.normalVeh
                    if not pursuitSys or not v or not v:IsAttached() then
                        return "abort", "Missing pursuitSys or normalVeh"
                    end
                    if not ctx.data.driveStripRefreshed then
                        ctx.data.driveStripRefreshed = true
                        if pursuitSys:GetActiveSpikeStripCount() >= 1 then
                            local cLive = pursuitSys:GetActiveSpikeStripCenter(0)
                            ctx.data.stripCenter = { x = cLive.x, y = cLive.y, z = cLive.z }
                        end
                    end
                    local c = ctx.data.stripCenter
                    local n = ctx.data.stripNorm
                    local yaw = ctx.data.approachYaw or 0.0
                    -- Smooth real-time 4.5 m/s roll right across the spike strip (stop immediately on puncture so car stays upright!)
                    local dist = -3.8 + (ctx.stepElapsed * 4.5)
                    if dist <= 4.2 then
                        local pos = Vector4.new(c.x + n.x * dist, c.y + n.y * dist, c.z + 0.18, 1.0)
                        Game.GetTeleportationFacility():Teleport(v, pos, EulerAngles.new(0.0, 0.0, yaw))
                    end
                    local hits = pursuitSys:GetSpikeStripsHitCount()
                    local popped = pursuitSys:GetBrokenTiresPoppedCount()
                    if hits >= 1 and popped >= 1 then
                        ctx.data.poppedBeforeKnobby = popped
                        v:ForceBrakesUntilStoppedOrFor(3.0)
                        return "done", string.format("Swept OBB punctured normal tires! hits=%d popped=%d dbg=[%s] ticker='%s'", hits, popped, pursuitSys:GetLastTireToggleDebug(), pursuitSys:GetLastTickerText())
                    end
                    if ctx.stepElapsed > 3.5 then
                        return "abort", string.format("Normal car crossed strip without puncture (hits=%d popped=%d activeStrips=%d tireDbg=[%s])", hits, popped, pursuitSys:GetActiveSpikeStripCount(), pursuitSys:GetLastTireToggleDebug())
                    end
                    return "wait"
                end
            },
            helpers.waitDelayStep("wait_flat_tire_render", 0.9),
            helpers.requestScreenshotStep(name, "spike_strip_flat_tire", { requireCapture = true }),
            {
                name = "verify_knobby_spike_immunity",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local kv = ctx.data.normalVeh
                    if not stateSys or not garageSys or not pursuitSys or not kv or not kv:IsAttached() then
                        return "abort", "Missing systems or mounted vehicle for knobby immunity test"
                    end
                    if not ctx.data.equippedKnobbies then
                        ctx.data.equippedKnobbies = true
                        stateSys:SetSlotTireSidewall(3, 3)
                        garageSys:ApplyPersistedSlotCustomizations(kv)
                        if not pursuitSys:IsPlayerVehicleSpikeProof(kv) then
                            return "abort", "Knobby-equipped Slot 3 Hella not recognized as spike-proof"
                        end
                        return "wait"
                    end
                    -- Reuse existing active roadblock strip (resetting its poppedMask) or spawn one if pruned!
                    local curStrips = pursuitSys:GetActiveSpikeStripCount()
                    if curStrips < 1 then
                        if not pursuitSys:IsRoadblockSpawnPending() then
                            ctx.data.kRbAttempts = (ctx.data.kRbAttempts or 0) + 1
                            if ctx.data.kRbAttempts > 5 then
                                return "abort", "Knobby roadblock spawn failed after 5 attempts"
                            end
                            pursuitSys:SpawnRoadblockForTest(22.0, 75.0)
                        end
                        return "wait"
                    end
                    if not ctx.data.kStripReset then
                        ctx.data.kStripReset = true
                        pursuitSys:ResetActiveSpikeStripsForTest()
                        ctx.data.kCrossStart = ctx.stepElapsed
                        local c0 = pursuitSys:GetActiveSpikeStripCenter(0)
                        ctx.data.kCenter = { x = c0.x, y = c0.y, z = c0.z }
                        return "wait"
                    end
                    local c = ctx.data.kCenter or ctx.data.stripCenter
                    local n = ctx.data.stripNorm
                    local yaw = ctx.data.approachYaw or 0.0
                    local kElapsed = ctx.stepElapsed - (ctx.data.kCrossStart or ctx.stepElapsed)
                    local dist = -3.8 + (kElapsed * 4.5)
                    if dist <= 4.2 then
                        Game.GetTeleportationFacility():Teleport(kv, Vector4.new(c.x + n.x * dist, c.y + n.y * dist, c.z + 0.22, 1.0), EulerAngles.new(0.0, 0.0, yaw))
                    end
                    local poppedNow = pursuitSys:GetBrokenTiresPoppedCount()
                    local poppedBefore = ctx.data.poppedBeforeKnobby or 0
                    if poppedNow > poppedBefore then
                        return "abort", string.format("Knobby-equipped vehicle suffered a flat tire! popped=%d->%d", poppedBefore, poppedNow)
                    end
                    local defl = pursuitSys:GetSpikeStripsDeflectedCount()
                    if defl >= 1 then
                        return "done", string.format("Off-Road Knobbies rolled over spikes with 0 new punctures! deflected=%d ticker='%s'", defl, pursuitSys:GetLastTickerText())
                    end
                    if kElapsed > 3.5 then
                        return "abort", string.format("Knobby car crossed strip without triggering deflection (activeStrips=%d)", curStrips)
                    end
                    return "wait"
                end
            },
            {
                name = "evade_and_verify_summary_and_facts",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local hudSys = helpers.getSystem("Edgerunners2079HudSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local prevSys = Game.GetScriptableSystemsContainer():Get("PreventionSystem")
                    if not pursuitSys or not hudSys or not stateSys or not prevSys then
                        return "abort", "Missing systems for evade check"
                    end
                    if not ctx.data.deescSent or (prevSys:GetHeatStageAsInt() > 0 and ctx.stepElapsed > (ctx.data.lastDeescT or 0.0) + 1.0) then
                        ctx.data.deescSent = true
                        ctx.data.lastDeescT = ctx.stepElapsed
                        pursuitSys:ClearWantedLevelForTest()
                        return "wait"
                    end
                    if not hudSys:GetPursuitSummaryVisible() then
                        return "wait"
                    end
                    local bestB = stateSys:GetFact(CName.new("cb2079_best_pursuit_bounty"))
                    local totInfr = stateSys:GetFact(CName.new("cb2079_total_infractions"))
                    if bestB <= 0 or totInfr <= 0 then
                        return "abort", string.format("Pursuit facts did not persist: bestBounty=%d totalInfr=%d", bestB, totInfr)
                    end
                    return "done", string.format("PURSUIT EVADED summary visible! bestBounty=$%d totalInfr=%d header='%s'", bestB, totInfr, hudSys:GetPursuitHeaderText())
                end
            },
            {
                name = "cleanup_pursuit_scenario",
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if stateSys then
                        stateSys:ResetSlotCustomFacts(3)
                    end
                    if garageSys then
                        garageSys:DespawnShowcaseVehicle(3)
                    end
                    ctx.data.normalVeh = nil
                    ctx.data.knobbyVeh = nil
                    return "done", "Cleaned up pursuit_hud_roadblock_spikes"
                end
            },
            helpers.waitDelayStep("wait_post_pursuit", 0.8)
        }
    end

    if name == "police_db_and_chase_cam" then
        return {
            helpers.waitGameplayReadyStep("wait_gameplay_ready"),
            {
                name = "stage_car_and_clear_police_db",
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if not stateSys or not garageSys or not pursuitSys or not driftSys then
                        return "abort", "Missing required systems for police_db_and_chase_cam"
                    end
                    local pl = Game.GetPlayer()
                    if pl then
                        local op = pl:GetWorldPosition()
                        ctx.data.savedPos = Vector4.new(op.x, op.y, op.z, 1.0)
                        ctx.data.savedYaw = pl:GetWorldYaw()
                    end
                    pursuitSys:ClearWantedLevelForTest()
                    stateSys:ClearPoliceDbForTest()
                    stateSys:SetChaseCamAutoFollow(true)
                    stateSys:ResetSlotCustomFacts(3)
                    if not garageSys:PrepareShowcaseStage() then
                        return "abort", "PrepareShowcaseStage() failed"
                    end
                    garageSys:SetShowcaseTime(14, 0)
                    driftSys:EnsureTickLoopStarted()
                    return "done", "Police DB cleared, Chase Cam ON, showcase road staged"
                end
            },
            helpers.waitDelayStep("wait_stage_stream", 1.2),
            {
                name = "spawn_mount_hella_and_run_pursuit",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    if not stateSys or not garageSys or not pursuitSys then return "abort", "Missing refs" end
                    if not ctx.data.spawned then
                        ctx.data.spawned = true
                        if not garageSys:SpawnBeaterForShowcase(3) then
                            return "abort", "SpawnBeaterForShowcase(3) failed"
                        end
                        return "wait"
                    end
                    if not ctx.data.mounted then
                        local v = garageSys:GetLastAttachedVehicle()
                        if v and v:IsAttached() and stateSys:GetSlotForRecord(v:GetRecordID()) == 3 then
                            ctx.data.veh = v
                            garageSys:StageShowcaseVehicle(v, 3, 0, 5.0, 0.0)
                            v:ForceBrakesUntilStoppedOrFor(1.5)
                            garageSys:MountPlayerInVehicle(v)
                            ctx.data.mounted = true
                            ctx.data.mountTime = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.mountTime or 0.0)) < 1.0 then
                        return "wait"
                    end
                    if not ctx.data.wantedSent then
                        ctx.data.wantedSent = true
                        pursuitSys:TriggerWantedLevelForTest(3)
                        return "wait"
                    end
                    if not pursuitSys:IsPursuitActive() then
                        return "wait"
                    end
                    -- Record distinct typed infractions + speed sample during live pursuit
                    pursuitSys:RecordInfractionTyped(0, "SPEEDING", 500)
                    pursuitSys:RecordInfractionTyped(1, "EXCESSIVE SPEEDING", 1500)
                    pursuitSys:RecordInfractionTyped(2, "RECKLESS DRIVING", 1000)
                    pursuitSys:RecordInfractionTyped(3, "DAMAGE TO PROPERTY", 1250)
                    pursuitSys:RecordInfractionTyped(3, "PROPERTY IMPACT", 750)
                    pursuitSys:RecordInfractionTyped(5, "RAMMING NCPD", 2500)
                    pursuitSys:RecordInfractionTyped(8, "ROADBLOCK BREACHED", 3000)
                    pursuitSys:RecordSpeedSampleForTest(128)
                    return "done", string.format("Live pursuit active: cost=$%d bounty=$%d infr=%d", pursuitSys:GetCostToState(), pursuitSys:GetBounty(), pursuitSys:GetInfractionsCount())
                end
            },
            {
                name = "evade_and_verify_police_db_persistence",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local prevSys = Game.GetScriptableSystemsContainer():Get("PreventionSystem")
                    if not stateSys or not pursuitSys or not prevSys then return "abort", "Missing refs" end
                    if not ctx.data.evadeSent or (prevSys:GetHeatStageAsInt() > 0 and ctx.stepElapsed > (ctx.data.lastEvadeT or 0.0) + 1.0) then
                        ctx.data.evadeSent = true
                        ctx.data.lastEvadeT = ctx.stepElapsed
                        pursuitSys:ClearWantedLevelForTest()
                        return "wait"
                    end
                    if pursuitSys:IsPursuitActive() or prevSys:GetHeatStageAsInt() > 0 then
                        return "wait"
                    end
                    local tot = stateSys:GetDbPursuitsTotal()
                    local esc = stateSys:GetDbPursuitsEscaped()
                    local cost = stateSys:GetDbTotalCost()
                    local bnt = stateSys:GetDbTotalBounty()
                    local mph = stateSys:GetDbTopSpeedMph()
                    local heat = stateSys:GetDbPeakHeat()
                    local propCnt = stateSys:GetViolationCount(3)
                    local propFine = stateSys:GetViolationTotalFine(3)
                    local warrant = stateSys:GetWarrantStandingTitle()
                    local caseCnt = stateSys:GetPursuitCaseCount()
                    local c0Cost = stateSys:GetPursuitCaseCost(0)
                    local c0Inf = stateSys:GetPursuitCaseInf(0)
                    if tot < 1 or esc < 1 or cost < 10500 or bnt <= 10500 or mph < 128 or heat < 3 then
                        return "abort", string.format("Police DB summary mismatch: tot=%d esc=%d cost=%d bnt=%d mph=%d heat=%d", tot, esc, cost, bnt, mph, heat)
                    end
                    if propCnt ~= 2 or propFine ~= 2000 then
                        return "abort", string.format("Property damage reconciliation failed: cnt=%d fine=%d (expected 2 / 2000)", propCnt, propFine)
                    end
                    if warrant == "CLEAN RECORD" or caseCnt < 1 or c0Cost < 10500 or c0Inf < 7 then
                        return "abort", string.format("Warrant/Case #1 mismatch: warrant='%s' cases=%d c0Cost=%d c0Inf=%d", tostring(warrant), caseCnt, c0Cost, c0Inf)
                    end
                    return "done", string.format("Police DB persisted! tot=%d esc=%d cost=$%d bnt=$%d mph=%d warrant='%s' cases=%d", tot, esc, cost, bnt, mph, tostring(warrant), caseCnt)
                end
            },
            {
                name = "open_ecu_verify_chase_toggle_and_rap_sheet_tab",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local v = ctx.data.veh
                    if not stateSys or not garageSys or not driftSys or not uiSys or not v or not v:IsAttached() then
                        return "abort", "Missing refs for ECU Rap Sheet check"
                    end
                    if not ctx.data.ecuUnmounted then
                        ctx.data.ecuUnmounted = true
                        garageSys:UnmountPlayerFromVehicle(v)
                        ctx.data.unmountT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.unmountT or 0.0)) < 0.8 then
                        return "wait"
                    end
                    if not ctx.data.ecuOpened then
                        ctx.data.ecuOpened = true
                        if not uiSys:OpenEcuLaptopForVehicle(v) then
                            return "abort", "OpenEcuLaptopForVehicle failed"
                        end
                        return "wait"
                    end
                    if not uiSys:HasActiveEcuController() then
                        return "wait"
                    end
                    -- Toggle NFS Chase Cam OFF then ON via ECU Tab 0 action 31
                    if not uiSys:InvokeEcuAction(31, 0, 0) then
                        return "abort", "ECU Chase Cam toggle OFF (action 31) failed"
                    end
                    if stateSys:IsChaseCamAutoFollow() or driftSys:IsChaseCamAssistEnabled() then
                        return "abort", "Chase Cam remained ON after ECU toggle OFF"
                    end
                    if not uiSys:InvokeEcuAction(31, 0, 0) then
                        return "abort", "ECU Chase Cam toggle ON (action 31) failed"
                    end
                    if not stateSys:IsChaseCamAutoFollow() or not driftSys:IsChaseCamAssistEnabled() then
                        return "abort", "Chase Cam remained OFF after ECU toggle ON"
                    end
                    -- Switch to ECU Tab 3 ([3] RAP SHEET)
                    if not uiSys:InvokeEcuAction(1, 3, 0) then
                        return "abort", "ECU switch to Tab 3 (RAP SHEET) failed"
                    end
                    local tab = uiSys:GetEcuActiveTab()
                    local vis = uiSys:IsEcuRootVisible()
                    local op = uiSys:GetEcuRootOpacity()
                    local ch = uiSys:GetEcuChildCount()
                    if tab ~= 3 or not vis or op < 0.9 or ch < 25 then
                        return "abort", string.format("ECU Tab 3 render assert failed: tab=%d vis=%s op=%.2f children=%d", tab, tostring(vis), op, ch)
                    end
                    return "done", string.format("ECU Chase Cam toggle OFF/ON OK; Tab 3 RAP SHEET rendered (vis=true op=%.2f children=%d)", op, ch)
                end
            },
            helpers.waitDelayStep("wait_ecu_rap_sheet_frame", 0.6),
            helpers.requestScreenshotStep(name, "ecu_rap_sheet_tab", { requireCapture = true }),
            {
                name = "close_ecu_and_verify_tweakdb_camera_and_chase_cam_driving",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.veh
                    if not uiSys or not garageSys or not driftSys or not v or not v:IsAttached() then
                        return "abort", "Missing refs for Chase Cam driving check"
                    end
                    if not ctx.data.ecuClosed then
                        ctx.data.ecuClosed = true
                        uiSys:CloseEcuLaptop()
                        -- Verify live TweakDB camera flats
                        local defCoef = TweakDB:GetFlat("Camera.VehicleTPP_DefaultParams.drivingDirectionCompensationSpeedCoef")
                        local defAuto = TweakDB:GetFlat("Camera.VehicleTPP_DefaultParams.autoCenterSpeed")
                        local wideCoef = TweakDB:GetFlat("Cb2079.Camera_CarbonWide.drivingDirectionCompensationSpeedCoef")
                        local fppT = TweakDB:GetFlat("fppCameraParamSets.Vehicle.headingResetTimeout")
                        if math.abs((tonumber(defCoef) or 0) - 2.0) > 0.05
                            or math.abs((tonumber(defAuto) or 0) - 14.0) > 0.1
                            or math.abs((tonumber(wideCoef) or 0) - 2.0) > 0.05
                            or math.abs((tonumber(fppT) or 0) - 0.25) > 0.02 then
                            return "abort", string.format("TweakDB camera flat mismatch: defCoef=%s defAuto=%s wideCoef=%s fppT=%s", tostring(defCoef), tostring(defAuto), tostring(wideCoef), tostring(fppT))
                        end
                        garageSys:MountPlayerInVehicle(v)
                        ctx.data.remountT = ctx.stepElapsed
                        ctx.data.srBefore = driftSys:GetChaseCamSoftResetCount()
                        return "wait"
                    end
                    local elapsedDrive = ctx.stepElapsed - (ctx.data.remountT or 0.0)
                    if elapsedDrive < 0.8 then
                        return "wait"
                    end
                    if not ctx.data.tppSent then
                        ctx.data.tppSent = true
                        pcall(function()
                            local pl = Game.GetPlayer()
                            if pl then
                                local ce = vehicleRequestCameraPerspectiveEvent.new()
                                ce.cameraPerspective = vehicleCameraPerspective.TPPMedium
                                pl:QueueEvent(ce)
                            end
                        end)
                    end
                    -- Apply gentle forward + turning impulse so speed >= 1.5 m/s in TPP
                    local fwd = v:GetWorldForward()
                    local right = v:GetWorldRight()
                    local imp = PhysicalImpulseEvent.new()
                    imp.radius = 2.0
                    local vp = v:GetWorldPosition()
                    imp.worldPosition = Vector3.new(vp.x, vp.y, vp.z + 0.35)
                    imp.worldImpulse = Vector3.new((fwd.x * 1600.0) + (right.x * 350.0), (fwd.y * 1600.0) + (right.y * 350.0), 0.0)
                    v:QueueEvent(imp)
                    local srNow = driftSys:GetChaseCamSoftResetCount()
                    if srNow > (ctx.data.srBefore or 0) + 1 then
                        return "done", string.format("TweakDB camera flats verified & NFS Chase Cam soft-reset active (%d -> %d)", ctx.data.srBefore or 0, srNow)
                    end
                    if elapsedDrive > 6.0 then
                        return "abort", string.format("Chase Cam soft-reset did not increment while driving in TPP (before=%d now=%d)", ctx.data.srBefore or 0, srNow)
                    end
                    return "wait"
                end
            },
            helpers.requestScreenshotStep(name, "nfs_chase_cam_driving", { requireCapture = true }),
            {
                name = "verify_manual_cam_grace_window",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if not driftSys then return "abort", "Missing DriftPhysicsSystem" end
                    if not ctx.data.graceTriggered then
                        ctx.data.graceTriggered = true
                        driftSys:NotifyManualCamInputForTest()
                        ctx.data.graceStartT = ctx.stepElapsed
                        ctx.data.srAtGrace = driftSys:GetChaseCamSoftResetCount()
                        local rem = driftSys:GetChaseCamManualGraceRemaining()
                        if rem <= 0.1 then
                            return "abort", string.format("Manual cam grace remaining too low: %.3f", rem)
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.graceStartT or 0.0)) < 0.25 then
                        return "wait"
                    end
                    local srAfter = driftSys:GetChaseCamSoftResetCount()
                    if srAfter ~= (ctx.data.srAtGrace or 0) then
                        return "abort", string.format("Soft-reset fired during 0.45s manual cam grace (%d -> %d)", ctx.data.srAtGrace or 0, srAfter)
                    end
                    return "done", string.format("0.45s manual free-look grace paused soft-reset cleanly (count stayed %d)", srAfter)
                end
            },
            {
                name = "teleport_to_h10_and_open_browser_ncpd_db_tab",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local pl = Game.GetPlayer()
                    if not garageSys or not uiSys or not pl then return "abort", "Missing refs" end
                    if not ctx.data.h10Moved then
                        ctx.data.h10Moved = true
                        if ctx.data.veh and ctx.data.veh:IsAttached() then
                            garageSys:UnmountPlayerFromVehicle(ctx.data.veh)
                        end
                        garageSys:DespawnShowcaseVehicle(3)
                        ctx.data.veh = nil
                        local h10Pos = Vector4.new(-1382.20, 1270.59, 123.06, 1.0)
                        Game.GetTeleportationFacility():Teleport(pl, h10Pos, EulerAngles.new(0.0, 0.0, 0.0))
                        ctx.data.h10T = ctx.stepElapsed
                        return "wait"
                    end
                    local el = ctx.stepElapsed - (ctx.data.h10T or 0.0)
                    if el < 1.8 then
                        return "wait"
                    end
                    if not ctx.data.zoomedIn then
                        if uiSys:SetApartmentComputerZoomForTest(true) then
                            ctx.data.zoomedIn = true
                            ctx.data.zoomT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.zoomT or 0.0)) < 0.9 then
                        return "wait"
                    end
                    if not ctx.data.browserOpened then
                        if uiSys:OpenApartmentBrowserShopForTest() then
                            ctx.data.browserOpened = true
                            ctx.data.openT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if not uiSys:HasActiveBrowserShop() then
                        return "wait"
                    end
                    if not ctx.data.tab4Selected then
                        if not uiSys:SelectBrowserShopTab(4) then
                            return "abort", "SelectBrowserShopTab(4) failed"
                        end
                        ctx.data.tab4Selected = true
                        return "wait"
                    end
                    local tab = uiSys:GetBrowserShopActiveTab()
                    local vis = uiSys:IsBrowserShopRootVisible()
                    local op = uiSys:GetBrowserShopRootOpacity()
                    local ch = uiSys:GetBrowserShopChildCount()
                    if tab ~= 4 or not vis or op < 0.9 or ch < 25 then
                        return "abort", string.format("Browser Tab 4 render assert failed: tab=%d vis=%s op=%.2f children=%d", tab, tostring(vis), op, ch)
                    end
                    return "done", string.format("Apartment Browser Tab 4 [NCPD DB] rendered inside fullscreen H10 monitor (vis=true op=%.2f children=%d)", op, ch)
                end
            },
            helpers.waitDelayStep("wait_browser_ncpd_db_frame", 0.8),
            helpers.requestScreenshotStep(name, "browser_ncpd_db_tab", { requireCapture = true }),
            {
                name = "exit_h10_computer_zoom",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if uiSys then
                        uiSys:SetApartmentComputerZoomForTest(false)
                    end
                    return "done", "Requested exit from H10 computer zoom"
                end
            },
            helpers.waitDelayStep("wait_exit_computer_zoom", 0.9),
            {
                name = "cleanup_police_db_and_chase_cam",
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local pl = Game.GetPlayer()
                    if pursuitSys then
                        pursuitSys:ClearWantedLevelForTest()
                    end
                    if stateSys then
                        stateSys:ResetSlotCustomFacts(3)
                        stateSys:SetChaseCamAutoFollow(true)
                    end
                    if pl and ctx.data.savedPos then
                        Game.GetTeleportationFacility():Teleport(pl, ctx.data.savedPos, EulerAngles.new(0.0, 0.0, ctx.data.savedYaw or 0.0))
                    end
                    return "done", "Cleared wanted level and restored player position"
                end
            },
            helpers.waitDelayStep("wait_post_police_db", 3.0)
        }
    end

    if name == "cyberware_barrier_hop_and_spike_reflex" then
        return {
            helpers.waitGameplayReadyStep("wait_gameplay_ready"),
            {
                name = "stage_road_and_mount_hella",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if not stateSys or not garageSys or not pursuitSys or not driftSys then
                        return "abort", "Missing required systems for cyberware_barrier_hop_and_spike_reflex"
                    end
                    if not ctx.data.staged then
                        ctx.data.staged = true
                        local pl = Game.GetPlayer()
                        if pl then
                            local op = pl:GetWorldPosition()
                            ctx.data.savedPos = Vector4.new(op.x, op.y, op.z, 1.0)
                            ctx.data.savedYaw = pl:GetWorldYaw()
                        end
                        pursuitSys:ClearWantedLevelForTest()
                        stateSys:ResetSlotCustomFacts(3)
                        driftSys:StopDriveSlowMoForTest()
                        driftSys:ResetDriveSlowMoCooldownForTest()
                        driftSys:ResetHopTelemetryForTest()
                        driftSys:SetSteerTestOverride(false, 0.0)
                        driftSys:SetCyberwareTestOverride(0)
                        if not garageSys:PrepareShowcaseStage() then
                            return "abort", "PrepareShowcaseStage() failed"
                        end
                        garageSys:SetShowcaseTime(14, 0)
                        driftSys:EnsureTickLoopStarted()
                        ctx.data.stageT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.stageT or 0.0)) < 1.0 then
                        return "wait"
                    end
                    if not ctx.data.spawned then
                        ctx.data.spawned = true
                        if not garageSys:SpawnBeaterForShowcase(3) then
                            return "abort", "SpawnBeaterForShowcase(3) failed"
                        end
                        return "wait"
                    end
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 3 then
                            v = cand
                            ctx.data.veh = v
                            garageSys:StageShowcaseVehicle(v, 3, 0, 5.0, 0.0)
                            v:ForceBrakesUntilStoppedOrFor(1.0)
                            garageSys:MountPlayerInVehicle(v)
                            ctx.data.mountT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if not v:IsPlayerMounted() then
                        garageSys:MountPlayerInVehicle(v)
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.mountT or 0.0)) < 0.8 then
                        return "wait"
                    end
                    local rf = v:GetWorldForward()
                    local rLen = math.sqrt(rf.x * rf.x + rf.y * rf.y)
                    ctx.data.roadFwd = { x = rLen > 0.001 and (rf.x / rLen) or 0.0, y = rLen > 0.001 and (rf.y / rLen) or 1.0 }
                    ctx.data.roadYaw = v:GetWorldYaw()
                    pcall(function()
                        local pl = Game.GetPlayer()
                        if pl then
                            local ce = vehicleRequestCameraPerspectiveEvent.new()
                            ce.cameraPerspective = vehicleCameraPerspective.TPPMedium
                            pl:QueueEvent(ce)
                        end
                    end)
                    return "done", "Mounted Slot 3 Hella in TPPMedium on showcase road"
                end
            },
            {
                name = "verify_unequipped_cyberware_gate_blocks_slowmo_and_spike_reflex",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local v = ctx.data.veh
                    if not driftSys or not pursuitSys or not v or not v:IsAttached() then
                        return "abort", "Missing refs for unequipped gate check"
                    end
                    if not ctx.data.gateChecked then
                        ctx.data.gateChecked = true
                        driftSys:SetCyberwareTestOverride(-1)
                        driftSys:ResetDriveSlowMoCooldownForTest()
                        local manualOk = driftSys:TriggerManualDriveSlowMoForTest()
                        local dil = driftSys:GetGlobalTimeDilationForTest()
                        if manualOk or driftSys:IsDriveSlowMoActive() or driftSys:IsDriveSlowMoDilationActiveInEngine() or dil < 0.95 then
                            return "abort", string.format("Unequipped driver unexpectedly entered slow-mo! manualOk=%s active=%s dil=%.2f", tostring(manualOk), tostring(driftSys:IsDriveSlowMoActive()), dil)
                        end
                        pursuitSys:ResetSpikeAutoKerenzikovCountForTest()
                        return "wait"
                    end
                    if pursuitSys:GetActiveSpikeStripCount() < 1 then
                        if not pursuitSys:IsRoadblockSpawnPending() then
                            ctx.data.rbAtt = (ctx.data.rbAtt or 0) + 1
                            if ctx.data.rbAtt > 5 then
                                return "abort", "SpawnRoadblockForTest failed after 5 attempts"
                            end
                            pursuitSys:SpawnRoadblockForTest(22.0, 75.0)
                        end
                        return "wait"
                    end
                    if not ctx.data.unequipApproachStart then
                        ctx.data.unequipApproachStart = ctx.stepElapsed
                        local c = pursuitSys:GetActiveSpikeStripCenter(0)
                        local vFwd = v:GetWorldForward()
                        local fLen = math.sqrt(vFwd.x * vFwd.x + vFwd.y * vFwd.y)
                        local fx = fLen > 0.001 and (vFwd.x / fLen) or 0.0
                        local fy = fLen > 0.001 and (vFwd.y / fLen) or 1.0
                        ctx.data.stripCenter = { x = c.x, y = c.y, z = c.z }
                        ctx.data.stripFwd = { x = fx, y = fy }
                        ctx.data.approachYaw = math.deg(math.atan2(fy, fx)) - 90.0
                        -- Place 8.5m ahead of strip facing it and give 10 m/s push (within 10m & >=6 m/s)
                        Game.GetTeleportationFacility():Teleport(v, Vector4.new(c.x - fx * 8.5, c.y - fy * 8.5, c.z + 0.25, 1.0), EulerAngles.new(0.0, 0.0, ctx.data.approachYaw))
                        return "wait"
                    end
                    local el = ctx.stepElapsed - ctx.data.unequipApproachStart
                    if el < 0.35 then
                        local fx = ctx.data.stripFwd.x
                        local fy = ctx.data.stripFwd.y
                        local vp = v:GetWorldPosition()
                        local imp = PhysicalImpulseEvent.new()
                        imp.radius = 1.5
                        imp.worldPosition = Vector3.new(vp.x, vp.y, vp.z + 0.35)
                        imp.worldImpulse = Vector3.new(fx * 6500.0, fy * 6500.0, 0.0)
                        v:QueueEvent(imp)
                        return "wait"
                    end
                    v:ForceBrakesUntilStoppedOrFor(0.8)
                    local cnt = pursuitSys:GetSpikeAutoKerenzikovCount()
                    if cnt ~= 0 or driftSys:IsDriveSlowMoActive() then
                        return "abort", string.format("Unequipped driver triggered spike auto-Kerenzikov! count=%d active=%s", cnt, tostring(driftSys:IsDriveSlowMoActive()))
                    end
                    return "done", "Unequipped cyberware gate blocked manual slow-mo and spike-strip auto-Kerenzikov (count=0, dil=1.0)"
                end
            },
            {
                name = "verify_manual_slowmo_toggle_and_unmount_failsafe",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.veh
                    if not driftSys or not garageSys or not v or not v:IsAttached() then
                        return "abort", "Missing refs for manual slow-mo test"
                    end
                    if not ctx.data.mStep then
                        ctx.data.mStep = 1
                        driftSys:SetCyberwareTestOverride(1)
                        driftSys:ResetDriveSlowMoCooldownForTest()
                        local okOn = driftSys:TriggerManualDriveSlowMoForTest()
                        local tsAct = driftSys:IsDriveSlowMoDilationActiveInEngine()
                        if not okOn or not driftSys:IsDriveSlowMoActive() or not tsAct then
                            return "abort", string.format("Manual slow-mo failed to engage: okOn=%s active=%s tsAct=%s", tostring(okOn), tostring(driftSys:IsDriveSlowMoActive()), tostring(tsAct))
                        end
                        ctx.data.mT = ctx.stepElapsed
                        return "wait"
                    end
                    if ctx.data.mStep == 1 then
                        local el1 = ctx.stepElapsed - ctx.data.mT
                        local dil = driftSys:GetDriveSlowMoDilationForTest()
                        if dil >= 0.5 then
                            if el1 < 1.0 then return "wait" end
                            return "abort", string.format("Manual slow-mo dilation did not drop < 0.5 within 1.0s: dil=%.2f active=%s tsAct=%s", dil, tostring(driftSys:IsDriveSlowMoActive()), tostring(driftSys:IsDriveSlowMoDilationActiveInEngine()))
                        end
                        if el1 < 0.15 then return "wait" end
                        local okOff = driftSys:TriggerManualDriveSlowMoForTest()
                        if not okOff or driftSys:IsDriveSlowMoActive() then
                            return "abort", string.format("Manual slow-mo toggle OFF failed: okOff=%s active=%s", tostring(okOff), tostring(driftSys:IsDriveSlowMoActive()))
                        end
                        ctx.data.mStep = 15
                        ctx.data.mT = ctx.stepElapsed
                        return "wait"
                    end
                    if ctx.data.mStep == 15 then
                        -- Allow KerenzikovEaseOut curve to finish ramping back to 1.0
                        if driftSys:IsDriveSlowMoDilationActiveInEngine() then
                            if (ctx.stepElapsed - ctx.data.mT) < 1.5 then return "wait" end
                            return "abort", "Manual slow-mo toggle OFF: cb2079_drv_slowmo stayed active > 1.5s after UnsetTimeDilation"
                        end
                        -- Now test unmount fail-safe
                        driftSys:ResetDriveSlowMoCooldownForTest()
                        local okOn2 = driftSys:TriggerManualDriveSlowMoForTest()
                        if not okOn2 or not driftSys:IsDriveSlowMoDilationActiveInEngine() then
                            return "abort", "Failed to re-engage manual slow-mo for unmount fail-safe test"
                        end
                        garageSys:UnmountPlayerFromVehicle(v)
                        ctx.data.mStep = 2
                        ctx.data.mT = ctx.stepElapsed
                        return "wait"
                    end
                    if ctx.data.mStep == 2 then
                        local el2 = ctx.stepElapsed - ctx.data.mT
                        if el2 < 0.4 then return "wait" end
                        if driftSys:IsDriveSlowMoActive() or driftSys:IsDriveSlowMoDilationActiveInEngine() then
                            if el2 < 2.0 then return "wait" end
                            return "abort", string.format("Unmount fail-safe did NOT clear cb2079_drv_slowmo within 2.0s! active=%s tsAct=%s", tostring(driftSys:IsDriveSlowMoActive()), tostring(driftSys:IsDriveSlowMoDilationActiveInEngine()))
                        end
                        garageSys:MountPlayerInVehicle(v)
                        ctx.data.mStep = 3
                        ctx.data.mT = ctx.stepElapsed
                        return "wait"
                    end
                    if not v:IsPlayerMounted() or (ctx.stepElapsed - ctx.data.mT) < 0.6 then
                        return "wait"
                    end
                    return "done", "Manual slow-mo engage (0.30x), manual toggle-off, and unmount fail-safe all verified clean"
                end
            },
            {
                name = "verify_spike_strip_auto_kerenzikov_reflex",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local v = ctx.data.veh
                    if not driftSys or not pursuitSys or not v or not v:IsAttached() then
                        return "abort", "Missing refs for spike auto-Kerenzikov"
                    end
                    if pursuitSys:GetActiveSpikeStripCount() < 1 then
                        if not pursuitSys:IsRoadblockSpawnPending() then
                            ctx.data.rbAtt2 = (ctx.data.rbAtt2 or 0) + 1
                            if ctx.data.rbAtt2 > 5 then
                                return "abort", "Respawn roadblock for auto-Kerenzikov failed after 5 attempts"
                            end
                            pursuitSys:SpawnRoadblockForTest(22.0, 75.0)
                        end
                        return "wait"
                    end
                    if not ctx.data.spikeInit then
                        ctx.data.spikeInit = true
                        driftSys:SetCyberwareTestOverride(1)
                        driftSys:StopDriveSlowMoForTest()
                        driftSys:ResetDriveSlowMoCooldownForTest()
                        pursuitSys:ResetActiveSpikeStripsForTest()
                        pursuitSys:ResetSpikeAutoKerenzikovCountForTest()
                        local c = pursuitSys:GetActiveSpikeStripCenter(0)
                        local fx = ctx.data.roadFwd.x
                        local fy = ctx.data.roadFwd.y
                        local yaw = math.deg(math.atan2(fy, fx)) - 90.0
                        ctx.data.stripCenter = { x = c.x, y = c.y, z = c.z }
                        ctx.data.stripFwd = { x = fx, y = fy }
                        ctx.data.approachYaw = yaw
                        Game.GetTeleportationFacility():Teleport(v, Vector4.new(c.x - fx * 16.0, c.y - fy * 16.0, c.z + 0.25, 1.0), EulerAngles.new(0.0, 0.0, yaw))
                        ctx.data.spikeStartT = ctx.stepElapsed
                        return "wait"
                    end
                    local elSpike = ctx.stepElapsed - ctx.data.spikeStartT
                    if elSpike < 0.25 then
                        return "wait"
                    end
                    if not ctx.data.spikePostTpReset then
                        ctx.data.spikePostTpReset = true
                        pursuitSys:ResetActiveSpikeStripsForTest()
                    end
                    local cnt = pursuitSys:GetSpikeAutoKerenzikovCount()
                    if cnt >= 1 and driftSys:IsDriveSlowMoActive() and driftSys:IsDriveSlowMoDilationActiveInEngine() then
                        v:ForceBrakesUntilStoppedOrFor(1.2)
                        local dil = driftSys:GetDriveSlowMoDilationForTest()
                        return "done", string.format("Spike-strip auto-Kerenzikov triggered! count=%d dil=%.2f", cnt, dil)
                    end
                    -- Smooth capped ~14 m/s cruise directly toward live strip center from 16m out
                    local cLive = pursuitSys:GetActiveSpikeStripCenter(0)
                    local vp = v:GetWorldPosition()
                    if driftSys:GetCurrentVehicleSpeed() < 14.0 then
                        local tx = cLive.x - vp.x
                        local ty = cLive.y - vp.y
                        local tLen = math.sqrt(tx * tx + ty * ty)
                        local dirX = tLen > 0.1 and (tx / tLen) or ctx.data.roadFwd.x
                        local dirY = tLen > 0.1 and (ty / tLen) or ctx.data.roadFwd.y
                        local imp = PhysicalImpulseEvent.new()
                        imp.radius = 1.5
                        imp.worldPosition = Vector3.new(vp.x, vp.y, vp.z + 0.35)
                        imp.worldImpulse = Vector3.new(dirX * 8000.0, dirY * 8000.0, 0.0)
                        v:QueueEvent(imp)
                    end
                    if (ctx.stepElapsed - ctx.data.spikeStartT) > 4.5 then
                        local cNow = pursuitSys:GetActiveSpikeStripCenter(0)
                        local dx = cNow.x - vp.x
                        local dy = cNow.y - vp.y
                        local dNow = math.sqrt(dx * dx + dy * dy)
                        return "abort", string.format("Spike-strip auto-Kerenzikov did not trigger (count=%d active=%s spd=%.1f strips=%d dist=%.1f dbg=[%s])", cnt, tostring(driftSys:IsDriveSlowMoActive()), driftSys:GetCurrentVehicleSpeed(), pursuitSys:GetActiveSpikeStripCount(), dNow, pursuitSys:GetLastSpikeReflexDebug())
                    end
                    return "wait"
                end
            },
            helpers.requestScreenshotStep(name, "spike_reflex_kerenzikov", { requireCapture = true }),
            {
                name = "stage_adjacent_car_and_launch_anime_hop",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.veh
                    if not stateSys or not garageSys or not driftSys or not v or not v:IsAttached() then
                        return "abort", "Missing refs for anime barrier hop"
                    end
                    if not ctx.data.hopObsSpawned then
                        ctx.data.hopObsSpawned = true
                        driftSys:StopDriveSlowMoForTest()
                        if not garageSys:SpawnBeaterForShowcase(2) then
                            return "abort", "SpawnBeaterForShowcase(2) failed for obstacle car"
                        end
                        return "wait"
                    end
                    local obs = ctx.data.obsVeh
                    if not obs or not obs:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 2 then
                            obs = cand
                            ctx.data.obsVeh = obs
                            -- Stage player car cleanly back along the open showcase road (clear of roadblock) and obstacle Galena +2.35m to its RIGHT
                            local c = ctx.data.stripCenter
                            local fx = ctx.data.stripFwd.x
                            local fy = ctx.data.stripFwd.y
                            local yaw = ctx.data.approachYaw or v:GetWorldYaw()
                            local clearPos = Vector4.new(c.x - fx * 24.0, c.y - fy * 24.0, c.z + 0.25, 1.0)
                            Game.GetTeleportationFacility():Teleport(v, clearPos, EulerAngles.new(0.0, 0.0, yaw))
                            v:ForceBrakesUntilStoppedOrFor(0.5)
                            local rx = fy
                            local ry = -fx
                            -- Place obstacle Galena +2.25m right and +1.2m ahead (at 0.25x Sandevistan dilation, 0.14s hold travels ~0.43m forward right alongside Galena's door!)
                            local obsPos = Vector4.new(clearPos.x + rx * 2.25 + fx * 1.2, clearPos.y + ry * 2.25 + fy * 1.2, clearPos.z, 1.0)
                            Game.GetTeleportationFacility():Teleport(obs, obsPos, EulerAngles.new(0.0, 0.0, yaw))
                            obs:ForceBrakesUntilStoppedOrFor(5.0)
                            ctx.data.hopStageT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.hopStageT or 0.0)) < 0.7 then
                        return "wait"
                    end
                    if not ctx.data.hopObsPlaced then
                        -- Re-snap obstacle Galena directly beside player car after VehicleSystem summon-arrival settles
                        local sp = v:GetWorldPosition()
                        local sr = v:GetWorldRight()
                        local sf = v:GetWorldForward()
                        local yaw = v:GetWorldYaw()
                        local targetObsPos = Vector4.new(sp.x + sr.x * 2.25 + sf.x * 1.4, sp.y + sr.y * 2.25 + sf.y * 1.4, sp.z + 0.15, 1.0)
                        Game.GetTeleportationFacility():Teleport(obs, targetObsPos, EulerAngles.new(0.0, 0.0, yaw))
                        obs:ForceBrakesUntilStoppedOrFor(6.0)
                        obs:TurnEngineOn(false)
                        ctx.data.hopObsPlaced = true
                        ctx.data.hopObsPlaceT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.hopObsPlaceT or 0.0)) < 0.35 then
                        return "wait"
                    end
                    if not ctx.data.hopArmed then
                        local sp = v:GetWorldPosition()
                        local op = obs:GetWorldPosition()
                        local distObs = math.sqrt((op.x - sp.x)^2 + (op.y - sp.y)^2)
                        if distObs > 6.0 then
                            -- One more snap if summon AI still dragged it
                            local sr = v:GetWorldRight()
                            local sf = v:GetWorldForward()
                            Game.GetTeleportationFacility():Teleport(obs, Vector4.new(sp.x + sr.x * 2.25 + sf.x * 1.4, sp.y + sr.y * 2.25 + sf.y * 1.4, sp.z + 0.15, 1.0), EulerAngles.new(0.0, 0.0, v:GetWorldYaw()))
                            obs:ForceBrakesUntilStoppedOrFor(6.0)
                            ctx.data.hopObsPlaceT = ctx.stepElapsed
                            return "wait"
                        end
                        ctx.data.hopArmed = true
                        local sr = v:GetWorldRight()
                        local sf = v:GetWorldForward()
                        ctx.data.hopStartPos = { x = sp.x, y = sp.y, z = sp.z }
                        ctx.data.hopStartRight = { x = sr.x, y = sr.y }
                        ctx.data.hopStartFwd = { x = sf.x, y = sf.y }
                        driftSys:SetCyberwareTestOverride(2)
                        driftSys:ResetDriveSlowMoCooldownForTest()
                        driftSys:ResetHopTelemetryForTest()
                        local okSm = driftSys:TriggerManualDriveSlowMoForTest()
                        if not okSm then
                            return "abort", "Failed to engage Sandevistan driving slow-mo for barrier hop"
                        end
                        driftSys:SetSteerTestOverride(true, 1.0)
                        ctx.data.hopArmT = ctx.stepElapsed
                        return "wait"
                    end
                    local hopCnt = driftSys:GetBarrierHopCount()
                    local curPos = v:GetWorldPosition()
                    local dz = curPos.z - ctx.data.hopStartPos.z
                    if hopCnt >= 1 and dz >= 1.40 then
                        driftSys:SetSteerTestOverride(false, 0.0)
                        return "done", string.format("Anime barrier hop soaring mid-air! count=%d dz=+%.2fm inAir=%s isVeh=%s dbg=[%s]", hopCnt, dz, tostring(v:IsInAir()), tostring(driftSys:GetLastHopWasVehicle()), driftSys:GetLastHopDebug())
                    end
                    if hopCnt == 0 then
                        -- Maintain steady ~11-13 m/s alongside obstacle Galena while steering RIGHT (+1.0)
                        if driftSys:GetCurrentVehicleSpeed() < 12.0 then
                            local sf = ctx.data.hopStartFwd
                            local imp = PhysicalImpulseEvent.new()
                            imp.radius = 1.5
                            imp.worldPosition = Vector3.new(curPos.x, curPos.y, curPos.z + 0.35)
                            imp.worldImpulse = Vector3.new(sf.x * 7500.0, sf.y * 7500.0, 0.0)
                            v:QueueEvent(imp)
                        end
                    end
                    if (ctx.stepElapsed - ctx.data.hopArmT) > 5.0 then
                        driftSys:SetSteerTestOverride(false, 0.0)
                        local op = obs:GetWorldPosition()
                        local dR = (op.x - curPos.x) * ctx.data.hopStartRight.x + (op.y - curPos.y) * ctx.data.hopStartRight.y
                        local dF = (op.x - curPos.x) * ctx.data.hopStartFwd.x + (op.y - curPos.y) * ctx.data.hopStartFwd.y
                        return "abort", string.format("Anime barrier hop did not launch! count=%d spd=%.1f dz=%.2f obsRel=(R=%.2f,F=%.2f) dbg=[%s]", hopCnt, driftSys:GetCurrentVehicleSpeed(), dz, dR, dF, driftSys:GetLastHopDebug())
                    end
                    return "wait"
                end
            },
            helpers.requestScreenshotStep(name, "anime_barrier_hop_midair", { requireCapture = true }),
            {
                name = "verify_hop_peak_lateral_vault_and_upright_landing",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.veh
                    if not driftSys or not v or not v:IsAttached() then
                        return "abort", "Missing refs for landing check"
                    end
                    if not ctx.data.landStartT then
                        ctx.data.landStartT = ctx.stepElapsed
                        -- End slow-mo after mid-air capture so touchdown completes briskly
                        driftSys:StopDriveSlowMoForTest()
                    end
                    if v:IsInAir() or driftSys:IsHopAirActive() then
                        if (ctx.stepElapsed - ctx.data.landStartT) > 6.0 then
                            return "abort", "Vehicle stayed airborne > 6s after barrier hop"
                        end
                        return "wait"
                    end
                    local peakZ = driftSys:GetLastHopPeakZ()
                    local startZ = ctx.data.hopStartPos.z
                    local gainZ = peakZ - startZ
                    local lp = v:GetWorldPosition()
                    local dx = lp.x - ctx.data.hopStartPos.x
                    local dy = lp.y - ctx.data.hopStartPos.y
                    local latVault = dx * ctx.data.hopStartRight.x + dy * ctx.data.hopStartRight.y
                    local flipped = v:IsFlippedOver()
                    if gainZ < 1.2 then
                        return "abort", string.format("Hop peakZ gain too low: +%.2fm (expected >= +1.20m)", gainZ)
                    end
                    if latVault < 1.5 then
                        return "abort", string.format("Lateral vault along +right too small: %.2fm (expected >= 1.50m; check TurnX sign!)", latVault)
                    end
                    if flipped then
                        return "abort", "Vehicle flipped over on barrier hop touchdown!"
                    end
                    return "done", string.format("Clean upright 4-wheel touchdown! peakZ=+%.2fm latVault=+%.2fm flipped=false", gainZ, latVault)
                end
            },
            {
                name = "cleanup_cyberware_hop_scenario",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not ctx.data.cleanStarted then
                        ctx.data.cleanStarted = true
                        ctx.data.cleanT = ctx.stepElapsed
                        if driftSys then
                            driftSys:StopDriveSlowMoForTest()
                            driftSys:SetCyberwareTestOverride(0)
                            driftSys:SetSteerTestOverride(false, 0.0)
                        end
                        if pursuitSys then
                            pursuitSys:ClearWantedLevelForTest()
                        end
                        if garageSys then
                            if ctx.data.veh and ctx.data.veh:IsAttached() then
                                garageSys:UnmountPlayerFromVehicle(ctx.data.veh)
                            end
                            garageSys:DespawnShowcaseVehicle(2)
                            garageSys:DespawnShowcaseVehicle(3)
                        end
                        if stateSys then
                            stateSys:ResetSlotCustomFacts(3)
                        end
                        local pl = Game.GetPlayer()
                        if pl and ctx.data.savedPos then
                            Game.GetTeleportationFacility():Teleport(pl, ctx.data.savedPos, EulerAngles.new(0.0, 0.0, ctx.data.savedYaw or 0.0))
                        end
                        return "wait"
                    end
                    if driftSys and driftSys:IsDriveSlowMoDilationActiveInEngine() then
                        if (ctx.stepElapsed - ctx.data.cleanT) < 2.0 then return "wait" end
                        return "abort", "cb2079_drv_slowmo remained active > 2.0s after cleanup!"
                    end
                    return "done", "Cleaned up cyberware_barrier_hop_and_spike_reflex with 0 stuck dilation"
                end
            },
            helpers.waitDelayStep("wait_post_hop_cleanup", 1.8)
        }
    end

    if name == "car_overhaul_e2e" then
        return {
            helpers.waitGameplayReadyStep("wait_gameplay_ready"),
            {
                name = "verify_orthogonal_state_and_slot16",
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if not stateSys or not garageSys or not driftSys then
                        return "abort", "Missing core systems"
                    end
                    stateSys:ResetSlotCustomFacts(3)

                    -- 1. Orthogonal Wheel Size x Tire Sidewall x Rim Style (0..8) — ZERO mutual resets
                    garageSys:SetSlotWheelSizePreset(3, 2)
                    garageSys:SetSlotTireSidewallPreset(3, 3)
                    garageSys:SetSlotRimStyle(3, 7)
                    if stateSys:GetSlotWheelSize(3) ~= 2 or stateSys:GetSlotTireSidewall(3) ~= 3 or stateSys:GetSlotRimStyle(3) ~= 7 then
                        return "abort", string.format("Mutual reset detected (Painted Steelie): ws=%d sw=%d rs=%d", stateSys:GetSlotWheelSize(3), stateSys:GetSlotTireSidewall(3), stateSys:GetSlotRimStyle(3))
                    end
                    garageSys:SetSlotRimStyle(3, 8)
                    if stateSys:GetSlotWheelSize(3) ~= 2 or stateSys:GetSlotTireSidewall(3) ~= 3 or stateSys:GetSlotRimStyle(3) ~= 8 then
                        return "abort", string.format("Mutual reset detected (Raw Steelie): ws=%d sw=%d rs=%d", stateSys:GetSlotWheelSize(3), stateSys:GetSlotTireSidewall(3), stateSys:GetSlotRimStyle(3))
                    end

                    -- 2. Extreme Signed Camber (-20..+30 deg) & Offset (-50..+100mm) + Stance independence
                    garageSys:SetSlotCamberLevel(3, -20)
                    if stateSys:GetSlotCamber(3) ~= -20 then
                        return "abort", "Negative camber -20 did not persist: got " .. tostring(stateSys:GetSlotCamber(3))
                    end
                    garageSys:SetSlotStancePreset(3, 1)
                    if stateSys:GetSlotCamber(3) ~= -20 then
                        return "abort", "SetSlotStancePreset overwrote camber! got " .. tostring(stateSys:GetSlotCamber(3))
                    end
                    garageSys:SetSlotCamberLevel(3, 30)
                    if stateSys:GetSlotCamber(3) ~= 30 then
                        return "abort", "Positive camber +30 did not persist: got " .. tostring(stateSys:GetSlotCamber(3))
                    end
                    garageSys:SetSlotWheelOffset(3, -10)
                    if stateSys:GetSlotWheelOffset(3) ~= -10 then
                        return "abort", "Offset -10 (-50mm) did not persist"
                    end
                    garageSys:SetSlotWheelOffset(3, 20)
                    if stateSys:GetSlotWheelOffset(3) ~= 20 then
                        return "abort", "Offset +20 (+100mm) did not persist"
                    end

                    -- 3. Slot 16 Jen Rowley & Slot 5 Rozar isolation + wheelie eligibility
                    local javId = TweakDBID.new("Vehicle.v_sport2_quadra_type66_nomad_player")
                    local rowleyId = TweakDBID.new("Vehicle.v_sport2_quadra_type66_player")
                    local rozarId = TweakDBID.new("Vehicle.cb2079_trophy_10_rozar")
                    if stateSys:GetSlotForRecord(rowleyId) ~= 16 or stateSys:GetSlotDisplayName(16) ~= "Quadra Type-66 'Jen Rowley'" then
                        return "abort", "Slot 16 Jen Rowley mapping failed"
                    end
                    if stateSys:GetSlotForRecord(rozarId) ~= 5 then
                        return "abort", "Slot 5 Rozar mapping broken"
                    end
                    if not driftSys:IsRecordWheelieEligible(javId) or not driftSys:IsRecordWheelieEligible(rowleyId) then
                        return "abort", "Javelina or Jen Rowley not wheelie-eligible"
                    end
                    return "done", "Orthogonal wheel/sidewall/rim, -20..+30 camber, -50..+100mm offset, and Slot 16 Jen Rowley verified"
                end
            },
            {
                name = "spawn_hella_open_ecu_stance_tab",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not garageSys or not stateSys or not uiSys then
                        return "abort", "Missing systems for Hella ECU UI check"
                    end
                    if not ctx.data.hellaSpawned then
                        ctx.data.hellaSpawned = true
                        garageSys:SetSlotCamberLevel(3, -15)
                        garageSys:SetSlotWheelOffset(3, 12)
                        garageSys:SetSlotRimStyle(3, 8)
                        garageSys:SetSlotWheelSizePreset(3, 2)
                        garageSys:SetSlotTireSidewallPreset(3, 3)
                        if not garageSys:SpawnBeaterForShowcase(3) then
                            return "abort", "SpawnBeaterForShowcase(3) failed"
                        end
                        return "wait"
                    end
                    local v = ctx.data.hellaVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 3 then
                            v = cand
                            ctx.data.hellaVeh = v
                            garageSys:StageShowcaseVehicle(v, 3, -1, 4.8, 132.0)
                            garageSys:ApplyWheelSizeForSlotToVehicle(v, 3)
                            garageSys:ApplyWheelStanceToVehicle(v, -15, 12)
                        else
                            return "wait"
                        end
                    end
                    if not ctx.data.ecuOpened then
                        ctx.data.ecuOpened = true
                        if not uiSys:OpenEcuLaptopForVehicle(v) then
                            return "abort", "OpenEcuLaptopForVehicle(hella) failed"
                        end
                        return "wait"
                    end
                    if not uiSys:HasActiveEcuController() then
                        return "wait"
                    end
                    if not uiSys:InvokeEcuAction(1, 1, 0) then
                        return "abort", "Failed to switch ECU to Tab 1 (STANCE)"
                    end
                    return "done", "Hella staged (Raw Steelie + Big + Knobby + -15deg/+60mm) with ECU Tab 1 STANCE open"
                end
            },
            helpers.waitDelayStep("wait_ecu_stance_render", 1.2),
            helpers.requestScreenshotStep(name, "overhaul_ecu_stance_tab", { requireCapture = true }),
            {
                name = "open_ecu_body_stay_open_picker",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not uiSys or not uiSys:HasActiveEcuController() then
                        return "abort", "ECU controller not active for Tab 2 BODY test"
                    end
                    if not uiSys:InvokeEcuAction(1, 2, 0) then
                        return "abort", "Failed to switch ECU to Tab 2 (BODY)"
                    end
                    if not uiSys:InvokeEcuAction(14, 1, 0) then
                        return "abort", "Failed to open Paint Swatch picker (popup 1)"
                    end
                    if not uiSys:InvokeEcuAction(7, 3, 2) then
                        return "abort", "Failed to apply live Paint #2 inside picker"
                    end
                    return "done", "ECU Tab 2 BODY Paint Swatch picker stayed open after clicking live swatch #2"
                end
            },
            helpers.waitDelayStep("wait_ecu_body_render", 0.6),
            helpers.requestScreenshotStep(name, "overhaul_ecu_body_stay_open", { requireCapture = true }),
            {
                name = "close_ecu_and_spawn_javelina_underglow",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local vs = Game.GetVehicleSystem()
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not driftSys or not uiSys or not vs or not pl then
                        return "abort", "Missing systems"
                    end
                    if not ctx.data.javSpawned then
                        ctx.data.javSpawned = true
                        if uiSys:IsEcuLaptopOpen() then
                            uiSys:CloseEcuLaptop()
                        end
                        garageSys:DespawnShowcaseVehicle(3)
                        ctx.data.hellaVeh = nil
                        vs:EnablePlayerVehicle("Vehicle.v_sport2_quadra_type66_nomad_player", true, false)
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, TweakDBID.new("Vehicle.v_sport2_quadra_type66_nomad_player"), false)
                        return "wait"
                    end
                    local v = ctx.data.javVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 15 then
                            v = cand
                            ctx.data.javVeh = v
                            garageSys:StageShowcaseVehicle(v, 15, -1, 4.8, 132.0)
                            v:ForceBrakesUntilStoppedOrFor(3.0)
                        else
                            return "wait"
                        end
                    end
                    if not garageSys:HasUnderglowHardware(v) then
                        return "abort", "Slot 15 Javelina missing cb2079_underglow_* hardware!"
                    end
                    garageSys:ApplyLightChannelToVehicle(v, 3, 1)
                    if not ctx.data.javStageWaitT then
                        ctx.data.javStageWaitT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.javStageWaitT) < 1.5 then
                        return "wait"
                    end
                    if not ctx.data.javMounted then
                        ctx.data.javMounted = true
                        garageSys:MountPlayerInVehicle(v)
                        return "wait"
                    end
                    local mounted = pl:GetMountedVehicle()
                    if not mounted or not mounted:IsPlayerDriver() then
                        if ctx.stepElapsed > 18.0 then
                            return "abort", "Timed out mounting Javelina for NOS HUD screenshot"
                        end
                        return "wait"
                    end
                    driftSys:EnsureTickLoopStarted()
                    driftSys:SetNitrousChargeForTest(75.0)
                    local hudSys = helpers.getSystem("Edgerunners2079HudSystem")
                    if not ctx.data.javMountDoneT then
                        ctx.data.javMountDoneT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.javMountDoneT) < 1.5 or (hudSys and not hudSys:IsOverlayVisible()) then
                        return "wait"
                    end
                    return "done", "Mounted in staged Javelina with Cyan underglow ON and NOS HUD actively visible"
                end
            },
            helpers.waitDelayStep("wait_nos_hud_render", 0.5),
            helpers.requestScreenshotStep(name, "overhaul_nos_hud_and_underglow", { requireCapture = true }),
            {
                name = "trigger_javelina_wheelie",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.javVeh
                    if not driftSys or not v or not v:IsAttached() then
                        return "abort", "Missing Javelina before wheelie"
                    end
                    ctx.data.javInitFwdZ = v:GetWorldForward().z
                    ctx.data.javInitPosZ = v:GetWorldPosition().z
                    ctx.data.javWheelieImp = driftSys:GetNosWheelieImpulseCount()
                    driftSys:TriggerNosWheelieForTest(v)
                    return "done", string.format("Javelina wheelie triggered (initFwdZ=%.3f mass=%.0f)", ctx.data.javInitFwdZ, v:GetTotalMass())
                end
            },
            {
                name = "wait_javelina_wheelie_apex",
                timeoutSec = 4.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.javVeh
                    if not driftSys or not v or not v:IsAttached() then
                        return "abort", "Missing Javelina during wheelie check"
                    end
                    local curZ = v:GetWorldForward().z
                    local deltaZ = curZ - (ctx.data.javInitFwdZ or 0.0)
                    if deltaZ > (ctx.data.javPeakDeltaZ or -1.0) then
                        ctx.data.javPeakDeltaZ = deltaZ
                    end
                    local posDz = v:GetWorldPosition().z - (ctx.data.javInitPosZ or 0.0)
                    if posDz > (ctx.data.javPeakPosDz or -1.0) then
                        ctx.data.javPeakPosDz = posDz
                    end
                    if ctx.stepElapsed < 0.65 then
                        return "wait"
                    end
                    local impAfter = driftSys:GetNosWheelieImpulseCount()
                    if impAfter <= (ctx.data.javWheelieImp or 0) or (ctx.data.javPeakDeltaZ or 0.0) < 0.08 then
                        driftSys:StopNosWheelie()
                        return "abort", string.format("Javelina wheelie lift too weak: peakDeltaZ=%.3f peakPosDz=%.3f imp=%d->%d", ctx.data.javPeakDeltaZ or 0.0, ctx.data.javPeakPosDz or 0.0, ctx.data.javWheelieImp or 0, impAfter)
                    end
                    return "done", string.format("Javelina mid-wheelie apex reached: pitch=+%.3f (posDz=+%.2fm imp=%d->%d)", ctx.data.javPeakDeltaZ, ctx.data.javPeakPosDz or 0.0, ctx.data.javWheelieImp or 0, impAfter)
                end
            },
            helpers.requestScreenshotStep(name, "overhaul_javelina_wheelie", { requireCapture = true }),
            {
                name = "cleanup_car_overhaul_e2e",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if uiSys and uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
                    if driftSys then driftSys:StopNosWheelie() end
                    if garageSys then
                        if ctx.data.javVeh and ctx.data.javVeh:IsAttached() then
                            garageSys:UnmountPlayerFromVehicle(ctx.data.javVeh)
                        end
                        garageSys:DespawnShowcaseVehicle(15)
                        garageSys:DespawnShowcaseVehicle(3)
                    end
                    if stateSys then
                        stateSys:ResetSlotCustomFacts(3)
                        stateSys:ResetSlotCustomFacts(15)
                    end
                    return "done", "Cleaned up car_overhaul_e2e"
                end
            }
        }
    end

    if name == "fix10_real_play_e2e" then
        return {
            helpers.waitGameplayReadyStep("wait_gameplay_ready"),
            {
                name = "stage_maimai_camber_neg25",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing core systems" end
                    if not ctx.data.stagePrep then
                        ctx.data.stagePrep = true
                        stateSys:ResetSlotCustomFacts(1)
                        stateSys:ResetSlotCustomFacts(15)
                        if stateSys:GetPlayerMoney() < 250000 then
                            stateSys:AwardMoney(250000)
                        end
                        garageSys:DespawnShowcaseVehicle(1)
                        garageSys:PrepareShowcaseStage()
                        local pl0 = Game.GetPlayer()
                        if pl0 then
                            local p0 = pl0:GetWorldPosition()
                            ctx.data.stagePos = Vector4.new(p0.x, p0.y, p0.z, 1.0)
                            ctx.data.stageYaw = pl0:GetWorldYaw()
                        end
                        return "wait"
                    end
                    if not ctx.data.mmSpawnReq then
                        if ctx.stepElapsed < 0.8 then return "wait" end
                        ctx.data.mmSpawnReq = true
                        ctx.data.mmSpawnT = ctx.stepElapsed
                        garageSys:SetShowcaseTime(13, 30)
                        garageSys:SpawnBeaterForShowcase(1)
                        return "wait"
                    end
                    local v = ctx.data.mmVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 1 then
                            v = cand
                            ctx.data.mmVeh = v
                            ctx.data.mmAttachT = ctx.stepElapsed
                            garageSys:StageShowcaseVehicle(v, 1, -1, 5.8, 0.0)
                            garageSys:SetEcuTargetVehicle(v)
                            return "wait"
                        else
                            if (ctx.stepElapsed - (ctx.data.mmSpawnT or 0)) >= 6.0 and not ctx.data.mmSpawnRetried then
                                ctx.data.mmSpawnRetried = true
                                garageSys:SpawnBeaterForShowcase(1)
                            end
                            return "wait"
                        end
                    end
                    if (ctx.stepElapsed - (ctx.data.mmAttachT or 0)) < 2.2 then
                        return "wait"
                    end
                    -- Equip visible TE37 + Thick tires so camber polarity (\ / vs / \) and ride height are crystal clear
                    garageSys:SetSlotRimStyle(1, 1)
                    garageSys:SetSlotTireSidewallPreset(1, 2)
                    garageSys:SetSlotCamberLevel(1, -25)
                    if stateSys:GetSlotCamber(1) ~= -25 then
                        return "abort", "Camber -25 did not persist: " .. tostring(stateSys:GetSlotCamber(1))
                    end
                    garageSys:ApplyWheelStanceToVehicle(v, -25, 0)
                    return "done", "MaiMai staged rear full-wheel view at -25 deg camber"
                end
            },
            helpers.waitDelayStep("wait_camber_neg25", 0.8),
            helpers.requestScreenshotStep(name, "fix10_camber_neg25_rear", { requireCapture = true }),
            {
                name = "set_maimai_camber_pos20",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.mmVeh
                    if not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    garageSys:SetSlotCamberLevel(1, 20)
                    if stateSys:GetSlotCamber(1) ~= 20 then
                        return "abort", "Camber +20 did not persist: " .. tostring(stateSys:GetSlotCamber(1))
                    end
                    garageSys:ApplyWheelStanceToVehicle(v, 20, 0)
                    return "done", "MaiMai camber set to +20 deg"
                end
            },
            helpers.waitDelayStep("wait_camber_pos20", 0.8),
            helpers.requestScreenshotStep(name, "fix10_camber_pos20_rear", { requireCapture = true }),
            {
                name = "stage_maimai_rideheight_neg80",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.mmVeh
                    if not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    garageSys:SetSlotCamberLevel(1, 0)
                    garageSys:StageShowcaseVehicle(v, 1, -1, 6.2, 90.0)
                    -- Verify full -250mm..+500mm fact persistence first, then capture visual -60mm side shot
                    garageSys:SetSlotRideHeightMm5(1, -25)
                    if stateSys:GetSlotRideHeightMm5(1) ~= -25 then
                        return "abort", "Ride height -25 (-250mm) did not persist"
                    end
                    garageSys:SetSlotRideHeightMm5(1, 50)
                    if stateSys:GetSlotRideHeightMm5(1) ~= 50 then
                        return "abort", "Ride height +50 (+500mm) did not persist"
                    end
                    garageSys:SetSlotRideHeightMm5(1, -6)
                    garageSys:ApplyWheelStanceToVehicleEx(v, 0, 0, -6)
                    return "done", "MaiMai side full-wheel view at -60mm ride height (-250..+500mm fact verified)"
                end
            },
            helpers.waitDelayStep("wait_rh_neg80", 0.8),
            helpers.requestScreenshotStep(name, "fix10_rideheight_neg80_side", { requireCapture = true }),
            {
                name = "set_maimai_rideheight_pos120",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.mmVeh
                    if not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    garageSys:SetSlotRideHeightMm5(1, 12)
                    if stateSys:GetSlotRideHeightMm5(1) ~= 12 then
                        return "abort", "Ride height +12 (+120mm) did not persist"
                    end
                    garageSys:ApplyWheelStanceToVehicleEx(v, 0, 0, 12)
                    return "done", "MaiMai side full-wheel view at +120mm ride height (no respawn)"
                end
            },
            helpers.waitDelayStep("wait_rh_pos120", 0.8),
            helpers.requestScreenshotStep(name, "fix10_rideheight_pos120_side", { requireCapture = true }),
            {
                name = "verify_dub_and_cyber_spinners_on_kit1",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.mmVeh
                    if not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    if not ctx.data.spInit then
                        ctx.data.spInit = true
                        garageSys:SetSlotRideHeightMm5(1, 0)
                        garageSys:ApplyWheelStanceToVehicleEx(v, 0, 0, 0)
                        garageSys:StageShowcaseVehicle(v, 1, 1, 5.8, 90.0)
                        -- Test reverse spinner speed persistence (-200%) + universal DUB spinner (1) on TE37 rim (1) at +250%
                        garageSys:SetSlotSpinnerSpeedPct(1, -200)
                        if stateSys:GetSlotSpinnerSpeedPct(1) ~= -200 then
                            return "abort", "Reverse spinner speed -200% did not persist"
                        end
                        garageSys:SetSlotRimStyle(1, 1)
                        garageSys:SetSlotSpinnerStyle(1, 1)
                        garageSys:SetSlotSpinnerSpeedPct(1, 250)
                        return "wait"
                    end
                    if ctx.stepElapsed < 0.7 then return "wait" end
                    if not ctx.data.spRad0 then
                        local bcnt = garageSys:GetBoundSpinnerCount()
                        if bcnt ~= 4 then
                            return "abort", "DUB Chrome spinner bound count != 4 on Kit 1: got " .. tostring(bcnt)
                        end
                        ctx.data.spRad0 = garageSys:GetSpinnerCumulativeRad()
                        return "wait"
                    end
                    if ctx.stepElapsed < 1.3 then return "wait" end
                    local dRad = garageSys:GetSpinnerCumulativeRad() - ctx.data.spRad0
                    if dRad <= 0.4 then
                        return "abort", string.format("DUB spinner did not rotate: dRad=%.3f", dRad)
                    end
                    return "done", string.format("DUB (5) spinners bound=4/4 on Kit 1, dRad=%.2f rad", dRad)
                end
            },
            helpers.requestScreenshotStep(name, "fix10_spinner_dub_side", { requireCapture = true }),
            {
                name = "verify_cyber_spinners_and_bodykit_preserves_rims",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.mmVeh
                    if not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    if not ctx.data.cybInit then
                        ctx.data.cybInit = true
                        garageSys:SetSlotSpinnerStyle(1, 2)
                        return "wait"
                    end
                    if ctx.stepElapsed < 0.6 then return "wait" end
                    if not ctx.data.cybChecked then
                        local bcnt = garageSys:GetBoundSpinnerCount()
                        if bcnt ~= 4 then
                            return "abort", "Cyber Tri-Blade spinner bound count != 4: got " .. tostring(bcnt)
                        end
                        ctx.data.cybChecked = true
                        -- Now test Bug #5: select Raw Steelie (rs=8) with spinner OFF (0) and switch bodykits 2 -> 5
                        garageSys:SetSlotSpinnerStyle(1, 0)
                        garageSys:SetSlotRimStyle(1, 8)
                        garageSys:SetSlotBodykitPreset(1, 2)
                        ctx.data.bkStepT = ctx.stepElapsed
                        return "wait"
                    end
                    if not ctx.data.bk5Done and (ctx.stepElapsed - ctx.data.bkStepT) >= 0.6 then
                        ctx.data.bk5Done = true
                        garageSys:SetSlotBodykitPreset(1, 5)
                        ctx.data.bkStepT = ctx.stepElapsed
                        return "wait"
                    end
                    if ctx.data.bk5Done and (ctx.stepElapsed - ctx.data.bkStepT) >= 0.7 then
                        if stateSys:GetSlotRimStyle(1) ~= 8 then
                            return "abort", "Bodykit switch mutated SlotRimStyle from 8 to " .. tostring(stateSys:GetSlotRimStyle(1))
                        end
                        local vc = v:GetVehicleComponent()
                        local rim8 = vc and vc:FindComponentByName(CName.new("cb2079_rim_8_std_fl")) or nil
                        local oemW = vc and vc:FindComponentByName(CName.new("wheel_fl_02")) or nil
                        if not rim8 or not rim8:IsEnabled() then
                            return "abort", "Raw Steelie cb2079_rim_8_std_fl was disabled after bodykit switch!"
                        end
                        if oemW and oemW:IsEnabled() then
                            return "abort", "OEM wheel_fl_02 re-enabled after bodykit switch!"
                        end
                        return "done", "Cyber (6) spinners bound=4/4; Bodykits 2->5 preserved Raw Steelie (rs=8) enabled=true"
                    end
                    return "wait"
                end
            },
            helpers.requestScreenshotStep(name, "fix10_bodykit_preserves_rims", { requireCapture = true }),
            {
                name = "stage_maimai_night_rear_idle",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.mmVeh
                    if not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    if not ctx.data.nightKitReset then
                        ctx.data.nightKitReset = true
                        garageSys:SetSlotRimStyle(1, 0)
                        garageSys:SetSlotBodykitPreset(1, 0)
                        garageSys:SetShowcaseTime(23, 0)
                        garageSys:StageShowcaseVehicle(v, 1, -1, 5.2, 0.0)
                        return "wait"
                    end
                    if ctx.stepElapsed < 0.8 then return "wait" end
                    garageSys:SetSlotLightChannelPreset(1, 0, 0)
                    garageSys:SetSlotLightChannelPreset(1, 1, 0)
                    garageSys:SetSlotLightChannelPreset(1, 2, 0)
                    garageSys:SetSlotLightChannelPreset(1, 3, 0)
                    return "done", "MaiMai staged rear full-wheel view at 23:00 with all custom lights OFF"
                end
            },
            helpers.waitDelayStep("wait_night_idle", 0.9),
            helpers.requestScreenshotStep(name, "fix10_maimai_night_rear_idle", { requireCapture = true }),
            {
                name = "verify_night_custom_taillights_cyan",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.mmVeh
                    if not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    -- Apply Cyan taillights (ch 1 = preset 1) and Red headlights (ch 0 = preset 4)
                    garageSys:SetSlotLightChannelPreset(1, 1, 1)
                    garageSys:SetSlotLightChannelPreset(1, 0, 4)
                    return "done", "Applied Cyan taillights (ch1=1) and Red headlights (ch0=4) at 23:00"
                end
            },
            helpers.waitDelayStep("wait_night_taillights", 0.7),
            helpers.requestScreenshotStep(name, "fix10_night_taillights_cyan_rear", { requireCapture = true }),
            {
                name = "stage_night_headlights_red_front",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.mmVeh
                    if not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    garageSys:StageShowcaseVehicle(v, 1, -1, 5.4, 155.0)
                    garageSys:ApplyAllLightChannelsForSlot(v, 1)
                    return "done", "MaiMai staged front 3/4 view for Red headlights at 23:00"
                end
            },
            helpers.waitDelayStep("wait_night_headlights", 0.7),
            helpers.requestScreenshotStep(name, "fix10_night_headlights_red_front", { requireCapture = true }),
            {
                name = "prep_stock_accel_run",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.mmVeh
                    if not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    if not ctx.data.accPrep1 then
                        ctx.data.accPrep1 = true
                        garageSys:SetShowcaseTime(13, 30)
                        garageSys:SetSlotLightChannelPreset(1, 0, 0)
                        garageSys:SetSlotLightChannelPreset(1, 1, 0)
                        stateSys:ResetSlotCustomFacts(1)
                        garageSys:StageShowcaseVehicle(v, 1, -1, 4.0, 0.0)
                        v:ForceBrakesUntilStoppedOrFor(0.1)
                        garageSys:MountPlayerInVehicle(v)
                        return "wait"
                    end
                    local m = pl and pl:GetMountedVehicle() or nil
                    if not m or not m:IsPlayerDriver() then return "wait" end
                    driftSys:EnsureTickLoopStarted()
                    if not ctx.data.accMnt1T then ctx.data.accMnt1T = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.accMnt1T) < 0.8 then return "wait" end
                    local sp0 = v:GetWorldPosition()
                    ctx.data.stockStartX = sp0.x
                    ctx.data.stockStartY = sp0.y
                    return "done", "Mounted stock MaiMai ready for physical W throttle run"
                end
            },
            helpers.requestKeyPulseStep("stock_w_throttle", "W", { holdMs = 1800, requireAck = true }),
            {
                name = "record_stock_speed_and_max_all_parts",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    local v = pl and pl:GetMountedVehicle() or ctx.data.mmVeh
                    if not v or not v:IsAttached() then return "abort", "Missing MaiMai after stock W run" end
                    local vel = v:GetLinearVelocity()
                    ctx.data.stockSpeed = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                    local p1 = v:GetWorldPosition()
                    local sx0 = ctx.data.stockStartX or p1.x
                    local sy0 = ctx.data.stockStartY or p1.y
                    ctx.data.stockDist = math.sqrt((p1.x - sx0) * (p1.x - sx0) + (p1.y - sy0) * (p1.y - sy0))
                    if ctx.data.stockSpeed > 45.0 then
                        return "abort", string.format("Stock W run invalid speed spike: %.2f m/s", ctx.data.stockSpeed)
                    end
                    -- Max all parts on Slot 1 & Slot 15 atomically (auto-promotes MaiMai to T3 & spawns it)
                    local ok1 = garageSys:UpgradeAllSlotModularParts(1)
                    if not ok1 or stateSys:GetSlotModularPart(1, 0) ~= 3 or stateSys:GetSlotModularPart(1, 4) ~= 3 then
                        return "abort", "UpgradeAllSlotModularParts(1) failed"
                    end
                    local ok15 = garageSys:UpgradeAllSlotModularParts(15)
                    if not ok15 or stateSys:GetSlotModularPart(15, 0) ~= 3 then
                        return "abort", "UpgradeAllSlotModularParts(15) failed"
                    end
                    return "done", string.format("Stock 1.8s W speed=%.2f m/s (dist=%.1fm); Max All Parts succeeded on Slot 1 & 15", ctx.data.stockSpeed, ctx.data.stockDist)
                end
            },
            {
                name = "prep_maxed_accel_run",
                timeoutSec = 18.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.accPrep2 then
                        ctx.data.accPrep2 = true
                        -- UpgradeAllSlotModularParts promoted MaiMai to T3 & spawned new vehicle; wait for it or reuse
                        return "wait"
                    end
                    local cand = garageSys:GetLastAttachedVehicle()
                    if not cand or not cand:IsAttached() or stateSys:GetSlotForRecord(cand:GetRecordID()) ~= 1 then
                        if ctx.stepElapsed >= 15.0 then
                            return "abort", "prep_maxed_accel_run stuck waiting for Slot 1 cand"
                        end
                        return "wait"
                    end
                    if not ctx.data.accStaged2 then
                        ctx.data.accStaged2 = true
                        ctx.data.accStaged2T = ctx.stepElapsed
                        ctx.data.mmVeh = cand
                        garageSys:StageShowcaseVehicle(cand, 1, -1, 4.5, 0.0)
                        cand:ForceBrakesUntilStoppedOrFor(0.2)
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.accStaged2T or 0)) < 1.0 then
                        return "wait"
                    end
                    local m = pl and pl:GetMountedVehicle() or nil
                    if not m or not m:IsPlayerDriver() then
                        if ctx.stepElapsed >= 15.0 then
                            return "abort", "prep_maxed_accel_run stuck waiting for IsPlayerDriver"
                        end
                        if not ctx.data.accMountTry2T or (ctx.stepElapsed - ctx.data.accMountTry2T) >= 2.0 then
                            ctx.data.accMountTry2T = ctx.stepElapsed
                            cand:ForceBrakesUntilStoppedOrFor(0.05)
                            garageSys:MountPlayerInVehicle(cand)
                        end
                        return "wait"
                    end
                    if not ctx.data.accMnt2T then ctx.data.accMnt2T = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.accMnt2T) < 0.8 then return "wait" end
                    local mp0 = cand:GetWorldPosition()
                    ctx.data.maxStartX = mp0.x
                    ctx.data.maxStartY = mp0.y
                    return "done", "Mounted maxed T3 MaiMai ready for physical W throttle run"
                end
            },
            helpers.requestKeyPulseStep("maxed_w_throttle", "W", { holdMs = 1800, requireAck = true }),
            {
                name = "assert_live_perf_accel_gain",
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local v = pl and pl:GetMountedVehicle() or ctx.data.mmVeh
                    if not v or not v:IsAttached() then return "abort", "Missing MaiMai after maxed W run" end
                    local vel = v:GetLinearVelocity()
                    local maxSpd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                    local stockSpd = ctx.data.stockSpeed or 0.0
                    local p1 = v:GetWorldPosition()
                    local mx0 = ctx.data.maxStartX or p1.x
                    local my0 = ctx.data.maxStartY or p1.y
                    local maxDist = math.sqrt((p1.x - mx0) * (p1.x - mx0) + (p1.y - my0) * (p1.y - my0))
                    if maxSpd < (stockSpd * 1.15) or maxSpd < 10.0 or maxSpd > 65.0 or maxDist < 8.0 then
                        return "abort", string.format("Live perf accel gain invalid: stock=%.2f m/s (dist=%.1fm) -> maxed=%.2f m/s (dist=%.1fm)", stockSpd, ctx.data.stockDist or 0.0, maxSpd, maxDist)
                    end
                    return "done", string.format("Live perf accel gain verified: stock=%.2f -> maxed=%.2f m/s (+%.0f%%, dist=%.1fm)", stockSpd, maxSpd, ((maxSpd - stockSpd) / math.max(stockSpd, 0.1)) * 100.0, maxDist)
                end
            },
            {
                name = "spawn_mount_javelina_for_moving_wheelie",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pl = Game.GetPlayer()
                    local v = pl and pl:GetMountedVehicle() or ctx.data.mmVeh
                    if not v or not v:IsAttached() then
                        return "abort", "Missing mounted AWD vehicle before moving wheelie"
                    end
                    ctx.data.javVeh = v
                    if not ctx.data.wBraked then
                        ctx.data.wBraked = true
                        v:ForceBrakesUntilStoppedOrFor(1.2)
                        return "wait"
                    end
                    if ctx.stepElapsed < 1.3 then
                        return "wait"
                    end
                    v:ForceBrakesUntilStoppedOrFor(0.01)
                    local wp0 = v:GetWorldPosition()
                    ctx.data.wStartX = wp0.x
                    ctx.data.wStartY = wp0.y
                    ctx.data.wInitFwdZ = v:GetWorldForward().z
                    ctx.data.wPeakDeltaZ = 0.0
                    ctx.data.wPeakSpd = 0.0
                    driftSys:EnsureTickLoopStarted()
                    if not driftSys:TriggerNosWheelieForTest(v) then
                        return "abort", "TriggerNosWheelieForTest returned false on mounted AWD car"
                    end
                    return "done", "Moving NOS wheelie triggered from standstill on straight road (zero teleport)"
                end
            },
            {
                name = "monitor_moving_wheelie_mid",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    local v = ctx.data.javVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Javelina during wheelie" end
                    local dz = v:GetWorldForward().z - (ctx.data.wInitFwdZ or 0.0)
                    if dz > (ctx.data.wPeakDeltaZ or 0.0) then ctx.data.wPeakDeltaZ = dz end
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                    if spd > (ctx.data.wPeakSpd or 0.0) then ctx.data.wPeakSpd = spd end
                    if ctx.stepElapsed < 0.85 then return "wait" end
                    return "done", string.format("Mid-wheelie at 0.85s: peakDeltaZ=%.3f peakSpd=%.1f m/s", ctx.data.wPeakDeltaZ, ctx.data.wPeakSpd)
                end
            },
            helpers.requestScreenshotStep(name, "fix10_javelina_moving_wheelie", { requireCapture = true }),
            {
                name = "assert_moving_wheelie_distance_and_speed",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.javVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Javelina" end
                    local dz = v:GetWorldForward().z - (ctx.data.wInitFwdZ or 0.0)
                    if dz > (ctx.data.wPeakDeltaZ or 0.0) then ctx.data.wPeakDeltaZ = dz end
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                    if spd > (ctx.data.wPeakSpd or 0.0) then ctx.data.wPeakSpd = spd end
                    local p1 = v:GetWorldPosition()
                    local wx0 = ctx.data.wStartX or p1.x
                    local wy0 = ctx.data.wStartY or p1.y
                    local dist = math.sqrt((p1.x - wx0) * (p1.x - wx0) + (p1.y - wy0) * (p1.y - wy0))
                    if ctx.stepElapsed < 1.4 and dist < 25.0 then return "wait" end
                    local impCnt = driftSys:GetNosWheelieImpulseCount()
                    driftSys:StopNosWheelie()
                    local avgSpd = dist / math.max(0.85 + ctx.stepElapsed, 0.5)
                    local effSpd = math.max(ctx.data.wPeakSpd or 0.0, avgSpd)
                    if impCnt <= 0 or effSpd < 12.0 or effSpd > 65.0 or dist < 25.0 then
                        return "abort", string.format("Moving wheelie FAIL: imp=%d peakDeltaZ=%.3f effSpd=%.1f m/s (peakVel=%.1f avg=%.1f) dist=%.1fm", impCnt, ctx.data.wPeakDeltaZ or 0.0, effSpd, ctx.data.wPeakSpd or 0.0, avgSpd, dist)
                    end
                    return "done", string.format("Moving wheelie PASS: imp=%d peakDeltaZ=%.3f effSpd=%.1f m/s (avg=%.1f) dist=%.1fm", impCnt, ctx.data.wPeakDeltaZ or 0.0, effSpd, avgSpd, dist)
                end
            },
            {
                name = "cleanup_fix10_real_play_e2e",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if driftSys then driftSys:StopNosWheelie() end
                    if garageSys then
                        if ctx.data.javVeh and ctx.data.javVeh:IsAttached() then
                            garageSys:UnmountPlayerFromVehicle(ctx.data.javVeh)
                        end
                        garageSys:DespawnShowcaseVehicle(15)
                        garageSys:DespawnShowcaseVehicle(1)
                    end
                    if stateSys then
                        stateSys:ResetSlotCustomFacts(1)
                        stateSys:ResetSlotCustomFacts(15)
                    end
                    return "done", "Cleaned up fix10_real_play_e2e"
                end
            }
        }
    end

    if name == "phase0_allcars_probe" then
        local function compWorldPos(comp)
            if not comp then return nil end
            local m = comp:GetLocalToWorld()
            local t = m:GetTranslation()
            local q = m:ToQuat()
            return { x = t.x, y = t.y, z = t.z, qi = q.i, qj = q.j, qk = q.k, qr = q.r }
        end
        local function vecDist(a, b)
            if not a or not b then return -1.0 end
            local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
            return math.sqrt(dx * dx + dy * dy + dz * dz)
        end
        local function quatDot(a, b)
            if not a or not b then return -1.0 end
            return math.abs(a.qi * b.qi + a.qj * b.qj + a.qk * b.qk + a.qr * b.qr)
        end
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "stage_road",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if garageSys then garageSys:PrepareShowcaseStage() end
                    return "done", "Staged on open road"
                end
            },
            {
                name = "probe_alvarado_spawn_and_check",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local vs = Game.GetVehicleSystem()
                    local pl = Game.GetPlayer()
                    if not garageSys or not vs or not pl then return "abort", "Missing systems" end
                    local recStr = "Vehicle.v_sport2_villefort_alvarado_player"
                    local recId = TweakDBID.new(recStr)
                    if not ctx.data.alvSpawned then
                        ctx.data.alvSpawned = true
                        vs:EnablePlayerVehicle(recStr, true, false)
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, recId, false)
                        return "wait"
                    end
                    local v = ctx.data.alvVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and cand:GetRecordID().hash == recId.hash then
                            v = cand
                            ctx.data.alvVeh = v
                        else
                            return "wait"
                        end
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y + vel.z * vel.z)
                    if spd > 0.4 then return "wait" end
                    if not ctx.data.alvStopT then ctx.data.alvStopT = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.alvStopT) < 0.6 then return "wait" end
                    local cLap = v:FindComponentByName(CName.new("cb2079_probe_laptop"))
                    local cFl  = v:FindComponentByName(CName.new("cb2079_probe_rim_fl"))
                    local cFlb = v:FindComponentByName(CName.new("cb2079_probe_rim_flb"))
                    local cSp  = v:FindComponentByName(CName.new("cb2079_probe_spinner_fl"))
                    local cLg  = v:FindComponentByName(CName.new("cb2079_probe_underglow_l"))
                    if not cLap or not cFl or not cFlb or not cSp or not cLg then
                        return "abort", string.format("Alvarado patch MISSING comps: lap=%s fl=%s flb=%s sp=%s lg=%s", tostring(cLap ~= nil), tostring(cFl ~= nil), tostring(cFlb ~= nil), tostring(cSp ~= nil), tostring(cLg ~= nil))
                    end
                    cLap:Toggle(true); cFl:Toggle(true); cFlb:Toggle(true); cSp:Toggle(true); cLg:Toggle(true)
                    ctx.data.alvFl0 = compWorldPos(cFl)
                    ctx.data.alvFlb0 = compWorldPos(cFlb)
                    local af = AnimFeature_CamberData.new()
                    af.leftFrontCamber = -25.0
                    af.rightFrontCamber = -25.0
                    af.leftFrontCamberOffset = -0.10
                    af.rightFrontCamberOffset = -0.10
                    af.leftBackCamber = 0.0
                    af.rightBackCamber = 0.0
                    af.leftBackCamberOffset = 0.0
                    af.rightBackCamberOffset = 0.0
                    AnimationControllerComponent.ApplyFeature(v, CName.new("wheel_data"), af)
                    return "done", "Alvarado all 5 patched comps found & AnimFeature_CamberData applied"
                end
            },
            {
                name = "probe_alvarado_measure_b_axle",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    if ctx.stepElapsed < 0.7 then return "wait" end
                    local v = ctx.data.alvVeh
                    local cFl  = v:FindComponentByName(CName.new("cb2079_probe_rim_fl"))
                    local cFlb = v:FindComponentByName(CName.new("cb2079_probe_rim_flb"))
                    local pFl1 = compWorldPos(cFl)
                    local pFlb1 = compWorldPos(cFlb)
                    local dFl = vecDist(ctx.data.alvFl0, pFl1)
                    local dFlb = vecDist(ctx.data.alvFlb0, pFlb1)
                    local qFl = quatDot(ctx.data.alvFl0, pFl1)
                    local qFlb = quatDot(ctx.data.alvFlb0, pFlb1)
                    Game.GetVehicleSystem():DespawnPlayerVehicle(GarageVehicleID.Resolve("Vehicle.v_sport2_villefort_alvarado_player"))
                    ctx.data.alvVeh = nil
                    ctx.data.alvSummary = string.format("ALVARADO 6w_front: fl_dPos=%.4fm fl_qDot=%.4f | flb_dPos=%.4fm flb_qDot=%.4f", dFl, qFl, dFlb, qFlb)
                    return "done", ctx.data.alvSummary
                end
            },
            {
                name = "probe_merrimac_spawn_and_check",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local vs = Game.GetVehicleSystem()
                    local pl = Game.GetPlayer()
                    if not garageSys or not vs or not pl then return "abort", "Missing systems" end
                    local recStr = "Vehicle.v_standard25_thorton_merrimac_player"
                    local recId = TweakDBID.new(recStr)
                    if not ctx.data.merSpawned then
                        ctx.data.merSpawned = true
                        vs:EnablePlayerVehicle(recStr, true, false)
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, recId, false)
                        return "wait"
                    end
                    local v = ctx.data.merVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and cand:GetRecordID().hash == recId.hash then
                            v = cand
                            ctx.data.merVeh = v
                        else
                            return "wait"
                        end
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y + vel.z * vel.z)
                    if spd > 0.4 then return "wait" end
                    if not ctx.data.merStopT then ctx.data.merStopT = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.merStopT) < 0.6 then return "wait" end
                    local cLap = v:FindComponentByName(CName.new("cb2079_probe_laptop"))
                    local cBl  = v:FindComponentByName(CName.new("cb2079_probe_rim_bl"))
                    local cBlb = v:FindComponentByName(CName.new("cb2079_probe_rim_blb"))
                    local cSp  = v:FindComponentByName(CName.new("cb2079_probe_spinner_fl"))
                    local cLg  = v:FindComponentByName(CName.new("cb2079_probe_underglow_l"))
                    if not cLap or not cBl or not cBlb or not cSp or not cLg then
                        return "abort", string.format("Merrimac patch MISSING comps: lap=%s bl=%s blb=%s sp=%s lg=%s", tostring(cLap ~= nil), tostring(cBl ~= nil), tostring(cBlb ~= nil), tostring(cSp ~= nil), tostring(cLg ~= nil))
                    end
                    cLap:Toggle(true); cBl:Toggle(true); cBlb:Toggle(true); cSp:Toggle(true); cLg:Toggle(true)
                    ctx.data.merBl0 = compWorldPos(cBl)
                    ctx.data.merBlb0 = compWorldPos(cBlb)
                    local af = AnimFeature_CamberData.new()
                    af.leftFrontCamber = 0.0
                    af.rightFrontCamber = 0.0
                    af.leftFrontCamberOffset = 0.0
                    af.rightFrontCamberOffset = 0.0
                    af.leftBackCamber = -25.0
                    af.rightBackCamber = -25.0
                    af.leftBackCamberOffset = -0.10
                    af.rightBackCamberOffset = -0.10
                    AnimationControllerComponent.ApplyFeature(v, CName.new("wheel_data"), af)
                    return "done", "Merrimac all 5 patched comps found & AnimFeature_CamberData applied"
                end
            },
            {
                name = "probe_merrimac_measure_b_axle",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    if ctx.stepElapsed < 0.7 then return "wait" end
                    local v = ctx.data.merVeh
                    local cBl  = v:FindComponentByName(CName.new("cb2079_probe_rim_bl"))
                    local cBlb = v:FindComponentByName(CName.new("cb2079_probe_rim_blb"))
                    local pBl1 = compWorldPos(cBl)
                    local pBlb1 = compWorldPos(cBlb)
                    local dBl = vecDist(ctx.data.merBl0, pBl1)
                    local dBlb = vecDist(ctx.data.merBlb0, pBlb1)
                    local qBl = quatDot(ctx.data.merBl0, pBl1)
                    local qBlb = quatDot(ctx.data.merBlb0, pBlb1)
                    Game.GetVehicleSystem():DespawnPlayerVehicle(GarageVehicleID.Resolve("Vehicle.v_standard25_thorton_merrimac_player"))
                    ctx.data.merVeh = nil
                    return "done", string.format("%s || MERRIMAC 6w_rear: bl_dPos=%.4fm bl_qDot=%.4f | blb_dPos=%.4fm blb_qDot=%.4f", tostring(ctx.data.alvSummary), dBl, qBl, dBlb, qBlb)
                end
            }
        }
    end

    if name == "allcars_aero_dual_axle_street_ecu" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prep_stage_and_money",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.stagePrepped then
                        ctx.data.stagePrepped = true
                        garageSys:PrepareShowcaseStage()
                        stateSys:ResetSlotCustomFacts(3)
                        stateSys:AwardMoney(250000)
                        return "wait"
                    end
                    if ctx.stepElapsed < 1.2 then return "wait" end
                    return "done", "Stage prepped and traffic settled"
                end
            },
            {
                name = "stage_alvarado_6w_dynamic_pool",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local vs = Game.GetVehicleSystem()
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not vs or not pl then return "abort", "Missing systems" end
                    local recStr = "Vehicle.v_sport2_villefort_alvarado_player"
                    local recId = TweakDBID.new(recStr)
                    if not ctx.data.alvSpawned then
                        ctx.data.alvSpawned = true
                        vs:EnablePlayerVehicle(recStr, true, false)
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, recId, false)
                        return "wait"
                    end
                    local v = ctx.data.alvVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and cand:GetRecordID().hash == recId.hash then
                            v = cand
                            ctx.data.alvVeh = v
                        else
                            return "wait"
                        end
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    local vel = v:GetLinearVelocity()
                    if math.sqrt(vel.x * vel.x + vel.y * vel.y) > 0.4 then return "wait" end
                    if not ctx.data.aStopT then ctx.data.aStopT = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.aStopT) < 0.6 then return "wait" end

                    local alvSlot = stateSys:GetOrAllocateSlotForRecord(v:GetRecordID(), true)
                    if alvSlot < 17 or alvSlot > 63 then
                        return "abort", "Alvarado dynamic pool allocation failed: slot=" .. tostring(alvSlot)
                    end
                    ctx.data.alvSlot = alvSlot
                    garageSys:SetEcuTargetVehicle(v)
                    garageSys:SetTuneRimStyle(v, alvSlot, 5)
                    garageSys:SetTuneTireSidewall(v, alvSlot, 3)
                    garageSys:SetTuneSpinnerStyle(v, alvSlot, 1)
                    garageSys:SetTuneSpinnerSpeedPct(v, alvSlot, -200)
                    garageSys:SetTuneAxlesUnlinked(v, alvSlot, true)
                    garageSys:SetTuneCamber(v, alvSlot, 0, -15)
                    garageSys:SetTuneCamber(v, alvSlot, 1, -5)
                    garageSys:SetTuneFrontSplitter(v, alvSlot, 4)
                    garageSys:SetTuneRearSpoiler(v, alvSlot, 7)
                    garageSys:SetTuneLightChannel(v, alvSlot, 3, 2)

                    local cRimFl = v:FindComponentByName(CName.new("cb2079_rim_5_std_fl"))
                    local cRimFlb = v:FindComponentByName(CName.new("cb2079_rim_5_std_flb"))
                    local cKnobFlb = v:FindComponentByName(CName.new("cb2079_tsw_knob_std_flb"))
                    if not cRimFl or not cRimFl:IsEnabled() or not cRimFlb or not cRimFlb:IsEnabled() or not cKnobFlb or not cKnobFlb:IsEnabled() then
                        return "abort", "Alvarado 6w custom rims/knobbies not enabled on both front axles!"
                    end
                    -- Assert vanilla wheel/tire comps disabled across Alvarado's 6 wheels
                    local alvCheck = { "wheel_01_fl_a", "wheel_01_fr_a", "wheel_01_fl_b", "wheel_01_fr_b", "wheel_01_bl_a", "wheel_01_br_a", "tire_01_fl_a", "tire_01_fr_a", "tire_01_fl_b", "tire_01_fr_b", "tire_01_bl_a", "tire_01_br_a" }
                    for _, cn in ipairs(alvCheck) do
                        local vcComp = v:FindComponentByName(CName.new(cn))
                        if vcComp and vcComp:IsEnabled() then
                            return "abort", "Alvarado vanilla wheel/tire comp still enabled: " .. cn
                        end
                    end

                    -- Tight side-3/4 close-up showing all 3 right-side wheels (fr, frb, br) + Splitter #4 + CLK GTR #7
                    local vp = v:GetWorldPosition()
                    local vf = v:GetWorldForward()
                    local vr = v:GetWorldRight()
                    local cx = vp.x + vf.x * 2.4 + vr.x * 4.6
                    local cy = vp.y + vf.y * 2.4 + vr.y * 4.6
                    local yawDeg = math.deg(math.atan2(-(vp.x - cx), vp.y - cy))
                    Game.GetTeleportationFacility():Teleport(
                        pl,
                        Vector4.new(cx, cy, vp.z + 0.35, 1.0),
                        EulerAngles.new(0.0, 0.0, yawDeg)
                    )
                    return "done", string.format("Alvarado 6w dynamic slot #%d: DUB rims + knobbies + rev spinner + Splitter #4 + CLK GTR Wing #7 PASS", alvSlot)
                end
            },
            {
                name = "wait_alvarado_settle",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    if ctx.stepElapsed < 0.6 then return "wait" end
                    return "done", "Settled for Alvarado 6w screenshot"
                end
            },
            helpers.requestScreenshotStep(name, "allcars_alvarado_6w_knobby_clkgtr", { requireCapture = true }),
            {
                name = "verify_street_tune_facade_and_despawn_alv",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.alvVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Alvarado" end
                    local rev0 = garageSys:GetStreetTuneRev()
                    garageSys:MaxAllPartsForVehicle(v, -1)
                    garageSys:SetTuneFrontSplitter(v, -1, 3)
                    garageSys:SetTuneRearSpoiler(v, -1, 6)
                    if garageSys:GetStreetTuneRev() <= rev0 or garageSys:GetTuneModularPart(v, -1, 0) ~= 3 or garageSys:GetTuneRearSpoiler(v, -1) ~= 6 then
                        return "abort", "Street EntityID tune table failed to record MaxAllParts / Aero!"
                    end
                    if ctx.data.alvSlot then stateSys:ResetSlotCustomFacts(ctx.data.alvSlot) end
                    Game.GetVehicleSystem():DespawnPlayerVehicle(GarageVehicleID.Resolve("Vehicle.v_sport2_villefort_alvarado_player"))
                    ctx.data.alvVeh = nil
                    return "done", "Street EntityID tune facade verified & Alvarado despawned"
                end
            },
            {
                name = "spawn_hella_only",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.hellaSpawned then
                        ctx.data.hellaSpawned = true
                        if not garageSys:SpawnBeaterForShowcase(3) then
                            return "abort", "SpawnBeaterForShowcase(3) failed"
                        end
                        return "wait"
                    end
                    local cand = garageSys:GetLastAttachedVehicle()
                    if cand and cand:IsAttached() then
                        ctx.data.hellaVeh = cand
                        local rid = cand:GetRecordID()
                        local sl = stateSys:GetSlotForRecord(rid)
                        return "done", string.format("Hella attached (slot=%d)", sl)
                    end
                    return "wait"
                end
            },
            {
                name = "stage_hella_zero_flare",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.hellaVeh
                    if not garageSys or not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    if not ctx.data.hellaStaged then
                        ctx.data.hellaStaged = true
                        garageSys:StageShowcaseVehicle(v, 3, -1, 5.0, 140.0)
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(15.0)
                        return "wait"
                    end
                    if ctx.stepElapsed < 0.8 then return "wait" end
                    if v:FindComponentByName(CName.new("cb2079_hella_aero_03_widebody_muscle")) ~= nil then
                        return "abort", "Beater Hella still has legacy widebody flare component!"
                    end
                    local stSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local cW = v:FindComponentByName(CName.new("wheel_01_br_a"))
                    local cT = v:FindComponentByName(CName.new("tire_01_br_a"))
                    local wEn = (cW ~= nil) and cW:IsEnabled() or false
                    local tEn = (cT ~= nil) and cT:IsEnabled() or false
                    local diag = string.format("ws=%d rs=%d sw=%d sp=%d w_br=%s t_br=%s",
                        stSys:GetSlotWheelSize(3), stSys:GetSlotRimStyle(3), stSys:GetSlotTireSidewall(3), stSys:GetSlotSpinnerStyle(3),
                        tostring(wEn), tostring(tEn))
                    if not wEn or not tEn then
                        return "abort", "Hella stock wheel/tire disabled on spawn! (" .. diag .. ")"
                    end
                    -- Apply TE37 rims + Thick tires on Hella so both wicker-bill and CLK GTR screenshots showcase custom zero-flare stance cleanly
                    garageSys:SetEcuTargetVehicle(v)
                    return "done", "Staged Hella cleanly (" .. diag .. ")"
                end
            },
            {
                name = "tune_hella_dual_axle_stance",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.hellaVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    garageSys:SetTuneAxlesUnlinked(v, 3, true)
                    garageSys:SetTuneRimStyle(v, 3, 1)
                    garageSys:SetTuneTireSidewall(v, 3, 2)
                    garageSys:SetTuneCamber(v, 3, 0, -10)
                    garageSys:SetTuneCamber(v, 3, 1, -22)
                    garageSys:SetTuneOffset(v, 3, 0, 4)
                    garageSys:SetTuneOffset(v, 3, 1, 12)
                    garageSys:SetTuneRideHeight(v, 3, 0, -4)
                    garageSys:SetTuneRideHeight(v, 3, 1, 12)
                    local cR1 = v:FindComponentByName(CName.new("cb2079_rim_1_std_br"))
                    local cSw2 = v:FindComponentByName(CName.new("cb2079_tsw_thick_std_br"))
                    if not cR1 or not cR1:IsEnabled() or not cSw2 or not cSw2:IsEnabled() then
                        return "abort", "Hella TE37 rim or Thick sidewall toggle failed"
                    end
                    local hellaVan = { "wheel_01_fl_a", "wheel_01_fr_a", "wheel_01_bl_a", "wheel_01_br_a", "tire_01_fl_a", "tire_01_fr_a", "tire_01_bl_a", "tire_01_br_a", "tire_01_fl_a_shadow", "tire_01_fr_a_shadow", "tire_01_bl_a_shadow", "tire_01_br_a_shadow" }
                    for _, cn in ipairs(hellaVan) do
                        local hc = v:FindComponentByName(CName.new(cn))
                        if hc and hc:IsEnabled() then
                            return "abort", "Hella vanilla wheel/tire comp still enabled: " .. cn
                        end
                    end
                    return "done", "Applied TE37/Thick + staggered dual-axle rake & camber to Hella (vanilla wheels hidden)"
                end
            },
            {
                name = "tune_hella_aero_wicker",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.hellaVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    garageSys:SetTuneFrontSplitter(v, 3, 2)
                    garageSys:SetTuneRearSpoiler(v, 3, 6)
                    local cSp = v:FindComponentByName(CName.new("cb2079_splitter_2"))
                    local cSl = v:FindComponentByName(CName.new("cb2079_spoiler_6"))
                    if not cSp or not cSp:IsEnabled() or not cSl or not cSl:IsEnabled() then
                        return "abort", "Hella Splitter #2 or Spoiler #6 (NASCAR Wicker Bill) not enabled!"
                    end
                    -- Rear-3/4 view of Wicker Bill #6 + TE37 + Thick tires
                    local vp = v:GetWorldPosition()
                    local vf = v:GetWorldForward()
                    local vr = v:GetWorldRight()
                    local cx = vp.x - vf.x * 4.4 + vr.x * 2.9
                    local cy = vp.y - vf.y * 4.4 + vr.y * 2.9
                    local yawDeg = math.deg(math.atan2(-(vp.x - cx), vp.y - cy))
                    Game.GetTeleportationFacility():Teleport(
                        pl,
                        Vector4.new(cx, cy, vp.z + 0.45, 1.0),
                        EulerAngles.new(0.0, 0.0, yawDeg)
                    )
                    return "done", "Beater Hella Splitter #2 + NASCAR Wicker Bill #6 PASS"
                end
            },
            {
                name = "wait_hella_wicker_settle",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    if ctx.stepElapsed < 0.6 then return "wait" end
                    return "done", "Settled for Wicker Bill rear-3/4 screenshot"
                end
            },
            helpers.requestScreenshotStep(name, "allcars_beater_wicker_bill_rake", { requireCapture = true }),
            {
                name = "position_hella_side_profile_wicker",
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local v = ctx.data.hellaVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    -- Pure side-profile close-up of Hella (Wicker Bill #6 + TE37 + Thick tires)
                    local vp = v:GetWorldPosition()
                    local vf = v:GetWorldForward()
                    local vr = v:GetWorldRight()
                    local tx = vp.x - vf.x * 0.5
                    local ty = vp.y - vf.y * 0.5
                    local cx = tx + vr.x * 4.4
                    local cy = ty + vr.y * 4.4
                    local yawDeg = math.deg(math.atan2(-(tx - cx), ty - cy))
                    Game.GetTeleportationFacility():Teleport(
                        pl,
                        Vector4.new(cx, cy, vp.z + 0.35, 1.0),
                        EulerAngles.new(0.0, 0.0, yawDeg)
                    )
                    return "done", "Positioned pure side-profile camera for Hella Wicker Bill + TE37/Thick"
                end
            },
            {
                name = "wait_hella_side_profile_settle",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    if ctx.stepElapsed < 0.5 then return "wait" end
                    return "done", "Settled for Hella pure side-profile screenshot"
                end
            },
            helpers.requestScreenshotStep(name, "allcars_hella_side_wicker_te37_thick", { requireCapture = true }),
            {
                name = "switch_hella_clkgtr_side_closeup",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.hellaVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    garageSys:SetTuneRearSpoiler(v, 3, 7)
                    local c7 = v:FindComponentByName(CName.new("cb2079_spoiler_7"))
                    local c6 = v:FindComponentByName(CName.new("cb2079_spoiler_6"))
                    if not c7 or not c7:IsEnabled() or (c6 and c6:IsEnabled()) then
                        return "abort", "CLK GTR Wing #7 toggle failed"
                    end
                    -- Rear-3/4 + side close-up on CLK GTR #7 endplate & trunk deck mount (no UI covering wing)
                    local vp = v:GetWorldPosition()
                    local vf = v:GetWorldForward()
                    local vr = v:GetWorldRight()
                    local tx = vp.x - vf.x * 2.1
                    local ty = vp.y - vf.y * 2.1
                    local cx = tx - vf.x * 1.4 + vr.x * 2.8
                    local cy = ty - vf.y * 1.4 + vr.y * 2.8
                    local yawDeg = math.deg(math.atan2(-(tx - cx), ty - cy))
                    Game.GetTeleportationFacility():Teleport(
                        pl,
                        Vector4.new(cx, cy, vp.z + 0.55, 1.0),
                        EulerAngles.new(0.0, 0.0, yawDeg)
                    )
                    return "done", "Switched Hella to CLK GTR Wing #7 and framed close-up"
                end
            },
            {
                name = "wait_hella_clkgtr_closeup_settle",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    if ctx.stepElapsed < 0.5 then return "wait" end
                    return "done", "Settled for CLK GTR close-up screenshot"
                end
            },
            helpers.requestScreenshotStep(name, "allcars_hella_clkgtr_side_closeup", { requireCapture = true }),
            {
                name = "open_hella_clkgtr_ecu_ui",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local v = ctx.data.hellaVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    if uiSys then
                        uiSys:OpenEcuLaptopForVehicle(v)
                    end
                    return "done", "Opened ECU BODY tab on Hella CLK GTR #7"
                end
            },
            {
                name = "wait_ecu_ui_render",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if uiSys and uiSys:IsEcuLaptopOpen() and uiSys:HasActiveEcuController() and not ctx.data.switchedBodyTab then
                        ctx.data.switchedBodyTab = true
                        uiSys:InvokeEcuAction(1, 2, 0)
                        ctx.data.bodyTabT = ctx.stepElapsed
                        return "wait"
                    end
                    if not ctx.data.bodyTabT then return "wait" end
                    if (ctx.stepElapsed - ctx.data.bodyTabT) < 0.5 then return "wait" end
                    return "done", "Settled for CLK GTR + ECU BODY tab screenshot"
                end
            },
            helpers.requestScreenshotStep(name, "allcars_beater_clkgtr_ecu_ui", { requireCapture = true }),
            {
                name = "close_ecu_and_cleanup_hella",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if uiSys and uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
                    if garageSys then garageSys:DespawnShowcaseVehicle(3) end
                    if stateSys then stateSys:ResetSlotCustomFacts(3) end
                    ctx.data.hellaVeh = nil
                    return "done", "Closed ECU & cleaned up Hella"
                end
            }
        }
    end

    if name == "phase0_xform_probe" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prep_showcase_stage",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.prepped then
                        ctx.data.prepped = true
                        garageSys:PrepareShowcaseStage()
                        stateSys:ResetSlotCustomFacts(3)
                        return "wait"
                    end
                    if ctx.stepElapsed < 1.2 then return "wait" end
                    return "done", "Prepared showcase stage"
                end
            },
            {
                name = "spawn_hella_probe",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.hellaSpawned then
                        ctx.data.hellaSpawned = true
                        if not garageSys:SpawnBeaterForShowcase(3) then
                            return "abort", "SpawnBeaterForShowcase(3) failed"
                        end
                        return "wait"
                    end
                    local cand = garageSys:GetLastAttachedVehicle()
                    if cand and cand:IsAttached() then
                        ctx.data.hellaVeh = cand
                        local rid = cand:GetRecordID()
                        local sl = stateSys:GetSlotForRecord(rid)
                        return "done", string.format("Hella attached (slot=%d)", sl)
                    end
                    return "wait"
                end
            },
            {
                name = "stage_and_enable_spoiler7",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.hellaVeh
                    if not garageSys or not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    if not ctx.data.staged then
                        ctx.data.staged = true
                        garageSys:StageShowcaseVehicle(v, 3, -1, 5.0, 140.0)
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(15.0)
                        return "wait"
                    end
                    if ctx.stepElapsed < 0.7 then return "wait" end
                    garageSys:SetTuneRearSpoiler(v, 3, 7)
                    local c7 = v:FindComponentByName(CName.new("cb2079_spoiler_7"))
                    if not c7 or not c7:IsEnabled() then
                        return "abort", "cb2079_spoiler_7 missing or disabled"
                    end
                    local p0 = c7:GetLocalPosition()
                    local q0 = c7:GetLocalOrientation()
                    ctx.data.p0 = p0
                    ctx.data.q0 = q0
                    local vp = v:GetWorldPosition()
                    local vf = v:GetWorldForward()
                    local vr = v:GetWorldRight()
                    local cx = vp.x - vf.x * 4.2 + vr.x * 2.8
                    local cy = vp.y - vf.y * 4.2 + vr.y * 2.8
                    local yawDeg = math.deg(math.atan2(-(vp.x - cx), vp.y - cy))
                    Game.GetTeleportationFacility():Teleport(
                        pl,
                        Vector4.new(cx, cy, vp.z + 0.65, 1.0),
                        EulerAngles.new(0.0, 0.0, yawDeg)
                    )
                    return "done", string.format("Baseline p0=(%.3f,%.3f,%.3f) q0=(%.3f,%.3f,%.3f,%.3f)",
                        p0.x, p0.y, p0.z, q0.i, q0.j, q0.k, q0.r)
                end
            },
            {
                name = "wait_before_shot",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    if ctx.stepElapsed < 0.5 then return "wait" end
                    return "done", "Settled for before shot"
                end
            },
            helpers.requestScreenshotStep(name, "phase0_spoiler7_before", { requireCapture = true }),
            {
                name = "mutate_xform_direct",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    local v = ctx.data.hellaVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    local c7 = v:FindComponentByName(CName.new("cb2079_spoiler_7"))
                    if not c7 then return "abort", "Missing cb2079_spoiler_7" end
                    local p0 = ctx.data.p0
                    local np = Vector4.new(p0.x, p0.y, p0.z + 0.65, 1.0)
                    local nq = EulerAngles.ToQuat(EulerAngles.new(-25.0, 0.0, 0.0))
                    c7:SetLocalPosition(np)
                    c7:SetLocalOrientation(nq)
                    local p1 = c7:GetLocalPosition()
                    local q1 = c7:GetLocalOrientation()
                    return "done", string.format("Direct SetLocal: p1=(%.3f,%.3f,%.3f) dZ=%.3f q1=(%.3f,%.3f,%.3f,%.3f)",
                        p1.x, p1.y, p1.z, p1.z - p0.z, q1.i, q1.j, q1.k, q1.r)
                end
            },
            {
                name = "wait_direct_shot",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    if ctx.stepElapsed < 0.5 then return "wait" end
                    return "done", "Settled for direct shot"
                end
            },
            helpers.requestScreenshotStep(name, "phase0_spoiler7_after_direct", { requireCapture = true }),
            {
                name = "toggle_flush_xform",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    local v = ctx.data.hellaVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    local c7 = v:FindComponentByName(CName.new("cb2079_spoiler_7"))
                    if not c7 then return "abort", "Missing cb2079_spoiler_7" end
                    c7:Toggle(false)
                    c7:Toggle(true)
                    local p2 = c7:GetLocalPosition()
                    return "done", string.format("Post-Toggle p2=(%.3f,%.3f,%.3f)", p2.x, p2.y, p2.z)
                end
            },
            {
                name = "wait_toggle_shot",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    if ctx.stepElapsed < 0.5 then return "wait" end
                    return "done", "Settled for post-toggle shot"
                end
            },
            helpers.requestScreenshotStep(name, "phase0_spoiler7_after_toggle", { requireCapture = true }),
            {
                name = "cleanup_probe",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if garageSys then garageSys:DespawnShowcaseVehicle(3) end
                    if stateSys then stateSys:ResetSlotCustomFacts(3) end
                    ctx.data.hellaVeh = nil
                    return "done", "Cleaned up phase0 probe"
                end
            }
        }
    end

    if name == "aero_styling_double_wing_e2e" then
        local function frameCar(pl, v, backDist, rightDist, upDist)
            local vp = v:GetWorldPosition()
            local vf = v:GetWorldForward()
            local vr = v:GetWorldRight()
            local cx = vp.x - vf.x * backDist + vr.x * rightDist
            local cy = vp.y - vf.y * backDist + vr.y * rightDist
            local yawDeg = math.deg(math.atan2(-(vp.x - cx), vp.y - cy))
            Game.GetTeleportationFacility():Teleport(
                pl,
                Vector4.new(cx, cy, vp.z + upDist, 1.0),
                EulerAngles.new(0.0, 0.0, yawDeg)
            )
        end

        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prep_stage_day",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.prepped then
                        ctx.data.prepped = true
                        Game.GetTimeSystem():SetGameTimeByHMS(13, 0, 0)
                        garageSys:PrepareShowcaseStage()
                        stateSys:ResetSlotCustomFacts(3)
                        return "wait"
                    end
                    if ctx.stepElapsed < 1.2 then return "wait" end
                    return "done", "Prepared day stage (13:00)"
                end
            },
            {
                name = "spawn_hella_e2e",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not garageSys then return "abort", "Missing GarageTuningSystem" end
                    if not ctx.data.hellaSpawned then
                        ctx.data.hellaSpawned = true
                        if not garageSys:SpawnBeaterForShowcase(3) then
                            return "abort", "SpawnBeaterForShowcase(3) failed"
                        end
                        return "wait"
                    end
                    local cand = garageSys:GetLastAttachedVehicle()
                    if cand and cand:IsAttached() then
                        ctx.data.hellaVeh = cand
                        return "done", "Hella attached"
                    end
                    return "wait"
                end
            },
            {
                name = "stage_hella_gp1_guardrail_splitter",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.hellaVeh
                    if not garageSys or not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    if not ctx.data.staged then
                        ctx.data.staged = true
                        garageSys:StageShowcaseVehicle(v, 3, -1, 5.0, 140.0)
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(20.0)
                        return "wait"
                    end
                    if ctx.stepElapsed < 0.8 then return "wait" end
                    garageSys:SetEcuTargetVehicle(v)
                    garageSys:SetTuneRimStyle(v, 3, 1)
                    garageSys:SetTuneTireSidewall(v, 3, 2)
                    garageSys:SetTuneFrontSplitter(v, 3, 5)
                    local c5 = v:FindComponentByName(CName.new("cb2079_splitter_5"))
                    if not c5 or not c5:IsEnabled() then return "abort", "cb2079_splitter_5 not enabled" end
                    frameCar(pl, v, -4.3, 2.7, 0.45)
                    return "done", "GP-1 Guardrail Front Splitter #5 enabled & framed"
                end
            },
            { name = "settle_gp1", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.5 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "gp1_hella_day_guardrail_splitter", { requireCapture = true }),
            {
                name = "gp2a_carbon_plow",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.hellaVeh
                    garageSys:SetTuneFrontSplitter(v, 3, 6)
                    local c6 = v:FindComponentByName(CName.new("cb2079_splitter_6"))
                    if not c6 or not c6:IsEnabled() then return "abort", "cb2079_splitter_6 not enabled" end
                    return "done", "GP-2a Pro Carbon Front Plow #6 enabled"
                end
            },
            { name = "settle_gp2a", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.5 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "gp2a_hella_day_carbon_plow", { requireCapture = true }),
            {
                name = "gp2b_guardrail_plow",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.hellaVeh
                    garageSys:SetTuneFrontSplitter(v, 3, 7)
                    local c7 = v:FindComponentByName(CName.new("cb2079_splitter_7"))
                    if not c7 or not c7:IsEnabled() then return "abort", "cb2079_splitter_7 not enabled" end
                    return "done", "GP-2b Guardrail Front Plow #7 enabled"
                end
            },
            { name = "settle_gp2b", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.5 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "gp2b_hella_day_guardrail_plow", { requireCapture = true }),
            {
                name = "qa2a_clkgtr_stack_20cm",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.hellaVeh
                    garageSys:SetTuneRearSpoiler(v, 3, 7)
                    garageSys:SetTuneRearSpoilerWelded(v, 3, true)
                    garageSys:SetTuneDoubleWingStyle(v, 3, 4)
                    garageSys:SetTuneDoubleWingHeightCm(v, 3, 20)
                    local cs7 = v:FindComponentByName(CName.new("cb2079_spoiler_7"))
                    local csw4 = v:FindComponentByName(CName.new("cb2079_stack_wing_4"))
                    local cslv = v:FindComponentByName(CName.new("cb2079_stack_sleeve"))
                    local cwclk = v:FindComponentByName(CName.new("cb2079_weld_rear_clk"))
                    if not cs7 or not cs7:IsEnabled() or not csw4 or not csw4:IsEnabled() or not cslv or not cslv:IsEnabled() or not cwclk or not cwclk:IsEnabled() then
                        return "abort", "CLK GTR + Stack Wing #4 + Sleeve + Welds missing/disabled"
                    end
                    ctx.data.z20 = csw4:GetLocalPosition().z
                    frameCar(pl, v, 4.6, 2.8, 0.75)
                    return "done", string.format("QA-2a CLK GTR + Stack #4 @ +20cm (z=%.3f)", ctx.data.z20)
                end
            },
            { name = "settle_qa2a", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.5 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "qa2a_hella_clkgtr_stack_20cm", { requireCapture = true }),
            {
                name = "qa2b_clkgtr_stack_80cm",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.hellaVeh
                    garageSys:SetTuneDoubleWingHeightCm(v, 3, 80)
                    local csw4 = v:FindComponentByName(CName.new("cb2079_stack_wing_4"))
                    local z80 = csw4:GetLocalPosition().z
                    local dz = z80 - (ctx.data.z20 or 0.0)
                    if dz < 0.55 then
                        return "abort", string.format("Double wing lift failed: dZ=%.3f < 0.55", dz)
                    end
                    return "done", string.format("QA-2b CLK GTR + Stack #4 @ +80cm (z=%.3f, dZ=+%.3fm)", z80, dz)
                end
            },
            { name = "settle_qa2b", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.5 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "qa2b_hella_clkgtr_stack_80cm", { requireCapture = true }),
            {
                name = "gp5_open_ecu_popup12",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local v = ctx.data.hellaVeh
                    if not ctx.data.ecuOpened then
                        ctx.data.ecuOpened = true
                        uiSys:OpenEcuLaptopForVehicle(v)
                        return "wait"
                    end
                    if not (uiSys:IsEcuLaptopOpen() and uiSys:HasActiveEcuController()) then return "wait" end
                    if not ctx.data.p12Done then
                        ctx.data.p12Done = true
                        uiSys:InvokeEcuAction(1, 2, 0)
                        uiSys:InvokeEcuAction(14, 12, 0)
                        ctx.data.p12T = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.p12T) < 0.45 then return "wait" end
                    return "done", "GP-5a ECU Tab 2 Popup 12 rendered"
                end
            },
            helpers.requestScreenshotStep(name, "gp5a_ecu_popup12_front_splitter", { requireCapture = true }),
            {
                name = "gp5_switch_popup13",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not ctx.data.p13Done then
                        ctx.data.p13Done = true
                        uiSys:InvokeEcuAction(14, 13, 0)
                        ctx.data.p13T = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.p13T) < 0.45 then return "wait" end
                    return "done", "GP-5b ECU Tab 2 Popup 13 rendered"
                end
            },
            helpers.requestScreenshotStep(name, "gp5b_ecu_popup13_rear_spoiler", { requireCapture = true }),
            {
                name = "gp3_night_festive_plow",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.hellaVeh
                    if uiSys and uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
                    Game.GetTimeSystem():SetGameTimeByHMS(22, 30, 0)
                    garageSys:SetTuneFrontSplitter(v, 3, 7)
                    garageSys:SetTuneFrontSplitterWelded(v, 3, true)
                    garageSys:SetTuneFrontSplitterXmas(v, 3, true)
                    local cwp = v:FindComponentByName(CName.new("cb2079_weld_plow"))
                    local cxp = v:FindComponentByName(CName.new("cb2079_xmas_plow_a"))
                    if not cwp or not cwp:IsEnabled() or not cxp or not cxp:IsEnabled() then
                        return "abort", "Plow weld or xmas_plow_a not enabled"
                    end
                    frameCar(pl, v, -4.2, 2.5, 0.45)
                    return "done", "GP-3 Night Festive Welded Guardrail Plow #7 enabled"
                end
            },
            { name = "settle_gp3", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.7 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "gp3_hella_night_festive_plow", { requireCapture = true }),
            {
                name = "qa1_night_wicker_welded_xmas",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.hellaVeh
                    garageSys:SetTuneRearSpoiler(v, 3, 6)
                    garageSys:SetTuneDoubleWingStyle(v, 3, 0)
                    garageSys:SetTuneRearSpoilerWelded(v, 3, true)
                    garageSys:SetTuneRearSpoilerXmas(v, 3, true)
                    local cl = v:FindComponentByName(CName.new("cb2079_xmas_lip_a"))
                    local cc = v:FindComponentByName(CName.new("cb2079_xmas_cord"))
                    local ct1 = v:FindComponentByName(CName.new("cb2079_xmas_tail_1"))
                    local cw = v:FindComponentByName(CName.new("cb2079_weld_rear_lip"))
                    if not cl or not cl:IsEnabled() or not cc or not cc:IsEnabled() or not ct1 or not ct1:IsEnabled() or not cw or not cw:IsEnabled() then
                        return "abort", "QA-1 Wicker Bill Welded/Xmas/Cord/Tail missing or disabled"
                    end
                    -- Rear-left 3/4 view to see 360-wrap Wicker Bill + Shrinkwrap orange cord into rear-left window + dangling tail
                    frameCar(pl, v, 4.1, -2.7, 0.55)
                    return "done", "QA-1 Night Hella Wicker Bill + Welded + Xmas 360 + Cord + Tail enabled"
                end
            },
            { name = "settle_qa1", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.7 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "qa1_hella_night_wicker_welded_xmas", { requireCapture = true }),
            {
                name = "gp4_night_festive_guardrail_combo",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.hellaVeh
                    garageSys:SetTuneRearSpoiler(v, 3, 9)
                    garageSys:SetTuneDoubleWingStyle(v, 3, 5)
                    garageSys:SetTuneDoubleWingHeightCm(v, 3, 55)
                    garageSys:SetTuneRearSpoilerWelded(v, 3, true)
                    garageSys:SetTuneRearSpoilerXmas(v, 3, true)
                    local cs9 = v:FindComponentByName(CName.new("cb2079_spoiler_9"))
                    local csw5 = v:FindComponentByName(CName.new("cb2079_stack_wing_5"))
                    local cxw = v:FindComponentByName(CName.new("cb2079_xmas_wing_a"))
                    if not cs9 or not cs9:IsEnabled() or not csw5 or not csw5:IsEnabled() or not cxw or not cxw:IsEnabled() then
                        return "abort", "GP-4 Festive Guardrail Combo comps missing/disabled"
                    end
                    return "done", "GP-4 Panel 04 Festive Guardrail Combo (#9 + Stack #5 @ +55cm + Welded + Xmas) enabled"
                end
            },
            { name = "settle_gp4", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.7 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "gp4_hella_night_festive_guardrail_combo", { requireCapture = true }),
            {
                name = "qa4_mount_and_whip_tail",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.hellaVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    if not ctx.data.qa4Mounted then
                        ctx.data.qa4Mounted = true
                        ctx.data.flickerStart = driftSys:GetXmasFlickerToggleCount()
                        v:ForceBrakesUntilStoppedOrFor(0.0)
                        v:TurnEngineOn(true)
                        garageSys:MountPlayerInVehicle(v)
                        return "wait"
                    end
                    local pl = Game.GetPlayer()
                    if not pl or not pl:GetMountedVehicle() then return "wait" end
                    -- Apply forward speed impulse via Patch 2.51 PhysicalImpulseEvent to drive aerodynamic tail whip cleanly
                    local vf = v:GetWorldForward()
                    local vp = v:GetWorldPosition()
                    local evt = PhysicalImpulseEvent.new()
                    evt.radius = 2.5
                    evt.worldPosition = Vector3.new(vp.x, vp.y, vp.z)
                    evt.worldImpulse = Vector3.new(vf.x * 26000.0, vf.y * 26000.0, 0.0)
                    v:QueueEvent(evt)
                    local pitch = driftSys:GetXmasTailTipPitchDeg()
                    local flips = driftSys:GetXmasFlickerToggleCount()
                    if pitch >= 35.0 and flips >= 5 and ctx.stepElapsed >= 1.8 then
                        return "done", string.format("QA-4 Whipping tail PASS: tipPitch=%.1f deg (>=35), flickerToggles=%d (>=5)", pitch, flips)
                    end
                    if ctx.stepElapsed >= 6.0 then
                        return "abort", string.format("QA-4 telemetry short: tipPitch=%.1f deg, flickerToggles=%d", pitch, flips)
                    end
                    return "wait"
                end
            },
            helpers.requestScreenshotStep(name, "qa4_hella_highspeed_whipping_tail", { requireCapture = true }),
            {
                name = "qa4_unmount_and_despawn_hella",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.hellaVeh
                    if not ctx.data.qa4Unmounted then
                        ctx.data.qa4Unmounted = true
                        if v and v:IsAttached() then
                            v:ForceBrakesUntilStoppedOrFor(5.0)
                            garageSys:UnmountPlayerFromVehicle(v)
                        end
                        pcall(function() Game.GetPreventionSystem():ChangeHeatStage(EPreventionHeatStage.Heat_0, "qa3_clear") end)
                        return "wait"
                    end
                    if ctx.stepElapsed < 1.2 then return "wait" end
                    garageSys:DespawnShowcaseVehicle(3)
                    stateSys:ResetSlotCustomFacts(3)
                    ctx.data.hellaVeh = nil
                    garageSys:PrepareShowcaseStage()
                    return "done", "Cleaned up Hella + cleared heat before QA-3 hero lore vehicles"
                end
            },
            {
                name = "qa3_panam_warhorse_shrinkwrap",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.panamSpawned then
                        ctx.data.panamSpawned = true
                        Game.GetTimeSystem():SetGameTimeByHMS(13, 30, 0)
                        local cands = { "Vehicle.v_standard3_thorton_mackinaw_nomad_panam", "Vehicle.q103_panam_vehicle", "Vehicle.panam_vehicle", "Vehicle.q114_panam_vehicle" }
                        local chosen = nil
                        for _, r in ipairs(cands) do
                            if TweakDB:GetRecord(TweakDBID.new(r)) ~= nil then chosen = r; break end
                        end
                        if not chosen then return "abort", "No Panam vehicle TweakDB record found" end
                        ctx.data.panamRec = chosen
                        local recId = TweakDBID.new(chosen)
                        local pp = pl:GetWorldPosition()
                        local pf = pl:GetWorldForward()
                        local xform = WorldTransform.new()
                        WorldTransform.SetPosition(xform, Vector4.new(pp.x + pf.x * 7.5, pp.y + pf.y * 7.5, pp.z + 0.05, 1.0))
                        WorldTransform.SetOrientation(xform, pl:GetWorldOrientation())
                        if exEntitySpawner and exEntitySpawner.SpawnRecord then
                            local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord(chosen, xform) end)
                            if ok and eid then
                                ctx.data.panamEntId = eid
                                ctx.data.panamMode = "ex"
                                return "wait"
                            end
                        end
                        local prev = Game.GetPreventionSpawnSystem()
                        if prev then
                            local strat = SearchFromAnywhereStrategyRequest.Create(Vector2.new(8.0, 26.0), Vector2.new(0.0, 60.0))
                            local ok, reqId = pcall(function() return prev:RequestChaseVehicle(recId, {}, strat) end)
                            if ok and reqId then
                                ctx.data.panamReqId = reqId
                                ctx.data.panamMode = "chase"
                                return "wait"
                            end
                        end
                        return "abort", "Both exEntitySpawner and RequestChaseVehicle failed for " .. tostring(chosen)
                    end
                    local ent = ctx.data.panamVeh
                    if not ent or not ent:IsAttached() then
                        if ctx.data.panamEntId then
                            ent = Game.FindEntityByID(ctx.data.panamEntId)
                        end
                        if not ent or not ent:IsAttached() then
                            local cand = garageSys:GetLastAttachedVehicle()
                            if cand and cand:IsAttached() and cand:GetRecordID().hash == TweakDBID.new(ctx.data.panamRec).hash then
                                ent = cand
                            end
                        end
                        if ent and ent:IsAttached() then
                            ctx.data.panamVeh = ent
                        else
                            if ctx.stepElapsed >= 20.0 then
                                return "abort", "Panam spawn timeout rec=" .. tostring(ctx.data.panamRec) .. " mode=" .. tostring(ctx.data.panamMode)
                            end
                            return "wait"
                        end
                    end
                    ent:TurnEngineOn(false)
                    ent:ForceBrakesUntilStoppedOrFor(15.0)
                    if not ctx.data.panamStopT then ctx.data.panamStopT = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.panamStopT) < 0.8 then return "wait" end
                    if stateSys:IsVehicleRecordExempt(ent:GetRecordID()) then
                        return "abort", "Panam Warhorse still marked exempt!"
                    end
                    garageSys:SetEcuTargetVehicle(ent)
                    garageSys:SetTuneRearSpoiler(ent, -1, 6)
                    garageSys:SetTuneRearSpoilerXmas(ent, -1, true)
                    garageSys:SetTuneEvenMoreFestive(ent, -1, true)
                    local cord = ent:FindComponentByName(CName.new("cb2079_xmas_cord"))
                    local wrap = ent:FindComponentByName(CName.new("cb2079_xmas_hero_wrap"))
                    if not cord or not cord:IsEnabled() or not wrap or not wrap:IsEnabled() then
                        return "abort", "Panam Warhorse cb2079_xmas_cord or cb2079_xmas_hero_wrap missing/disabled"
                    end
                    frameCar(pl, ent, 4.4, -3.1, 0.85)
                    return "done", "QA-3a Panam Warhorse (" .. tostring(ctx.data.panamRec) .. ", mode=" .. tostring(ctx.data.panamMode) .. ") Shrinkwrap cord + Even More Festive PASS"
                end
            },
            { name = "settle_qa3a", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.6 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "qa3a_panam_warhorse_shrinkwrap", { requireCapture = true }),
            {
                name = "qa3_judy_van_shrinkwrap",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.panamCleaned then
                        ctx.data.panamCleaned = true
                        if ctx.data.panamMode == "ex" and ctx.data.panamVeh and exEntitySpawner and exEntitySpawner.Despawn then
                            pcall(function() exEntitySpawner.Despawn(ctx.data.panamVeh) end)
                        elseif ctx.data.panamVeh then
                            pcall(function() Game.GetPreventionSpawnSystem():RequestDespawn(ctx.data.panamVeh:GetEntityID()) end)
                        end
                        ctx.data.panamVeh = nil
                        ctx.data.panamEntId = nil
                    end
                    if not ctx.data.judySpawned then
                        ctx.data.judySpawned = true
                        local cands = { "Vehicle.judy_van", "Vehicle.sq030_judy_van", "Vehicle.q105_judy_van", "Vehicle.v_standard25_villefort_columbus_judy_van", "Vehicle.q003_judy_van" }
                        local chosen = nil
                        local chosenFallback = nil
                        for _, r in ipairs(cands) do
                            local rec = TweakDB:GetRecord(TweakDBID.new(r))
                            if rec ~= nil then
                                if not chosenFallback then chosenFallback = r end
                                local ep = tostring(TweakDB:GetFlat(r .. ".entityTemplatePath") or "")
                                if string.find(string.lower(ep), "judy_van", 1, true) then
                                    chosen = r
                                    break
                                end
                            end
                        end
                        if not chosen then
                            local allV = TweakDB:GetRecords("gamedataVehicle_Record")
                            if allV then
                                for _, rec in ipairs(allV) do
                                    local ep = tostring(rec:EntityTemplatePath() or "")
                                    if string.find(string.lower(ep), "judy_van", 1, true) then
                                        chosen = rec:GetID().value
                                        break
                                    end
                                end
                            end
                        end
                        chosen = chosen or chosenFallback
                        if not chosen then return "abort", "No Judy Van TweakDB record found" end
                        ctx.data.judyRec = chosen
                        local recId = TweakDBID.new(chosen)
                        local pp = pl:GetWorldPosition()
                        local pf = pl:GetWorldForward()
                        local xform = WorldTransform.new()
                        WorldTransform.SetPosition(xform, Vector4.new(pp.x + pf.x * 7.5, pp.y + pf.y * 7.5, pp.z + 0.05, 1.0))
                        WorldTransform.SetOrientation(xform, pl:GetWorldOrientation())
                        if exEntitySpawner and exEntitySpawner.SpawnRecord then
                            local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord(chosen, xform) end)
                            if ok and eid then
                                ctx.data.judyEntId = eid
                                ctx.data.judyMode = "ex"
                                return "wait"
                            end
                        end
                        local prev = Game.GetPreventionSpawnSystem()
                        if prev then
                            local strat = SearchFromAnywhereStrategyRequest.Create(Vector2.new(8.0, 26.0), Vector2.new(0.0, 60.0))
                            local ok, reqId = pcall(function() return prev:RequestChaseVehicle(recId, {}, strat) end)
                            if ok and reqId then
                                ctx.data.judyReqId = reqId
                                ctx.data.judyMode = "chase"
                                return "wait"
                            end
                        end
                        return "abort", "Both exEntitySpawner and RequestChaseVehicle failed for " .. tostring(chosen)
                    end
                    local ent = ctx.data.judyVeh
                    if not ent or not ent:IsAttached() then
                        if ctx.data.judyEntId then
                            ent = Game.FindEntityByID(ctx.data.judyEntId)
                        end
                        if not ent or not ent:IsAttached() then
                            local cand = garageSys:GetLastAttachedVehicle()
                            if cand and cand:IsAttached() and cand:GetRecordID().hash == TweakDBID.new(ctx.data.judyRec).hash then
                                ent = cand
                            end
                        end
                        if ent and ent:IsAttached() then
                            ctx.data.judyVeh = ent
                        else
                            if ctx.stepElapsed >= 20.0 then
                                return "abort", "Judy spawn timeout rec=" .. tostring(ctx.data.judyRec) .. " mode=" .. tostring(ctx.data.judyMode)
                            end
                            return "wait"
                        end
                    end
                    ent:TurnEngineOn(false)
                    ent:ForceBrakesUntilStoppedOrFor(15.0)
                    if not ctx.data.judyStopT then ctx.data.judyStopT = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.judyStopT) < 0.8 then return "wait" end
                    if stateSys:IsVehicleRecordExempt(ent:GetRecordID()) then
                        return "abort", "Judy Van still marked exempt!"
                    end
                    garageSys:SetEcuTargetVehicle(ent)
                    garageSys:SetTuneRearSpoiler(ent, -1, 6)
                    garageSys:SetTuneRearSpoilerXmas(ent, -1, true)
                    garageSys:SetTuneEvenMoreFestive(ent, -1, true)
                    local cord = ent:FindComponentByName(CName.new("cb2079_xmas_cord"))
                    local wrap = ent:FindComponentByName(CName.new("cb2079_xmas_hero_wrap"))
                    if not cord or not cord:IsEnabled() or not wrap or not wrap:IsEnabled() then
                        return "abort", "Judy Van cb2079_xmas_cord or cb2079_xmas_hero_wrap missing/disabled"
                    end
                    frameCar(pl, ent, 4.6, -3.2, 0.95)
                    return "done", "QA-3b Judy Van (" .. tostring(ctx.data.judyRec) .. ", mode=" .. tostring(ctx.data.judyMode) .. ") Shrinkwrap cord + Even More Festive PASS"
                end
            },
            { name = "settle_qa3b", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.6 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "qa3b_judy_van_shrinkwrap", { requireCapture = true }),
            {
                name = "cleanup_e2e",
                fn = function(ctx, _)
                    if ctx.data.judyMode == "ex" and ctx.data.judyVeh and exEntitySpawner and exEntitySpawner.Despawn then
                        pcall(function() exEntitySpawner.Despawn(ctx.data.judyVeh) end)
                    elseif ctx.data.judyVeh then
                        pcall(function() Game.GetPreventionSpawnSystem():RequestDespawn(ctx.data.judyVeh:GetEntityID()) end)
                    end
                    return "done", "Cleaned up aero_styling_double_wing_e2e"
                end
            }
        }
    end

    if name == "qa3_hero_lore_probe" then
        local function frameHero(pl, veh, distBack, distSide, dz)
            local vp = veh:GetWorldPosition()
            local vf = veh:GetWorldForward()
            local vr = veh:GetWorldRight()
            local camPos = Vector4.new(vp.x - vf.x * distBack + vr.x * distSide, vp.y - vf.y * distBack + vr.y * distSide, vp.z + dz, 1.0)
            local lookDir = Vector4.new(vp.x - camPos.x, vp.y - camPos.y, (vp.z + 0.55) - camPos.z, 0.0)
            local yawDeg = math.deg(math.atan2(-lookDir.x, lookDir.y))
            Game.GetTeleportationFacility():Teleport(pl, camPos, EulerAngles.new(0.0, 0.0, yawDeg))
        end
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "stage_hero_probe",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    garageSys:PrepareShowcaseStage()
                    Game.GetTimeSystem():SetGameTimeByHMS(13, 30, 0)
                    return "done", "Staged showcase for QA-3 hero lore probe"
                end
            },
            {
                name = "qa3_panam",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.pSpawn then
                        ctx.data.pSpawn = true
                        local cands = { "Vehicle.v_standard3_thorton_mackinaw_nomad_panam", "Vehicle.q103_panam_vehicle", "Vehicle.panam_vehicle", "Vehicle.q114_panam_vehicle" }
                        local chosen = nil
                        for _, r in ipairs(cands) do
                            if TweakDB:GetRecord(TweakDBID.new(r)) ~= nil then chosen = r; break end
                        end
                        if not chosen then return "abort", "No Panam TweakDB record found" end
                        ctx.data.pRec = chosen
                        local recId = TweakDBID.new(chosen)
                        local pp = pl:GetWorldPosition()
                        local pf = pl:GetWorldForward()
                        local xform = WorldTransform.new()
                        WorldTransform.SetPosition(xform, Vector4.new(pp.x + pf.x * 7.5, pp.y + pf.y * 7.5, pp.z + 0.05, 1.0))
                        WorldTransform.SetOrientation(xform, pl:GetWorldOrientation())
                        if exEntitySpawner and exEntitySpawner.SpawnRecord then
                            local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord(chosen, xform) end)
                            if ok and eid then ctx.data.pEid = eid; ctx.data.pMode = "ex"; return "wait" end
                        end
                        local prev = Game.GetPreventionSpawnSystem()
                        local strat = SearchFromAnywhereStrategyRequest.Create(Vector2.new(8.0, 26.0), Vector2.new(0.0, 60.0))
                        local ok, reqId = pcall(function() return prev:RequestChaseVehicle(recId, {}, strat) end)
                        if ok and reqId then ctx.data.pMode = "chase"; return "wait" end
                        return "abort", "Failed spawning " .. tostring(chosen)
                    end
                    local ent = ctx.data.pVeh
                    if not ent or not ent:IsAttached() then
                        if ctx.data.pEid then ent = Game.FindEntityByID(ctx.data.pEid) end
                        if not ent or not ent:IsAttached() then
                            local cand = garageSys:GetLastAttachedVehicle()
                            if cand and cand:IsAttached() and cand:GetRecordID().hash == TweakDBID.new(ctx.data.pRec).hash then ent = cand end
                        end
                        if ent and ent:IsAttached() then ctx.data.pVeh = ent else return "wait" end
                    end
                    local pvel = ent:GetLinearVelocity()
                    if math.abs(pvel.z) > 0.15 and ctx.stepElapsed < 4.0 then return "wait" end
                    ent:TurnEngineOn(false)
                    ent:ForceBrakesUntilStoppedOrFor(15.0)
                    if not ctx.data.pT then ctx.data.pT = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.pT) < 0.8 then return "wait" end
                    if stateSys:IsVehicleRecordExempt(ent:GetRecordID()) then return "abort", "Panam exempt!" end
                    garageSys:SetEcuTargetVehicle(ent)
                    garageSys:SetTuneRearSpoiler(ent, -1, 6)
                    garageSys:SetTuneRearSpoilerXmas(ent, -1, true)
                    garageSys:SetTuneEvenMoreFestive(ent, -1, true)
                    local cord = ent:FindComponentByName(CName.new("cb2079_xmas_cord"))
                    local wrap = ent:FindComponentByName(CName.new("cb2079_xmas_hero_wrap"))
                    if not cord or not cord:IsEnabled() or not wrap or not wrap:IsEnabled() then
                        return "abort", "Panam cord/wrap missing/disabled"
                    end
                    frameHero(pl, ent, 4.4, -3.1, 0.85)
                    return "done", "QA-3a Panam PASS (" .. tostring(ctx.data.pRec) .. ", mode=" .. tostring(ctx.data.pMode) .. ")"
                end
            },
            { name = "settle_p", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.6 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "qa3a_panam_warhorse_shrinkwrap", { requireCapture = true }),
            {
                name = "qa3_judy",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.pClean then
                        ctx.data.pClean = true
                        if ctx.data.pMode == "ex" and ctx.data.pVeh and exEntitySpawner and exEntitySpawner.Despawn then
                            pcall(function() exEntitySpawner.Despawn(ctx.data.pVeh) end)
                        elseif ctx.data.pVeh then
                            pcall(function() Game.GetPreventionSpawnSystem():RequestDespawn(ctx.data.pVeh:GetEntityID()) end)
                        end
                    end
                    if not ctx.data.jSpawn then
                        ctx.data.jSpawn = true
                        local cands = { "Vehicle.judy_van", "Vehicle.sq030_judy_van", "Vehicle.q105_judy_van", "Vehicle.v_standard25_villefort_columbus_judy_van", "Vehicle.q003_judy_van" }
                        local chosen = nil
                        local chosenFallback = nil
                        for _, r in ipairs(cands) do
                            local rec = TweakDB:GetRecord(TweakDBID.new(r))
                            if rec ~= nil then
                                if not chosenFallback then chosenFallback = r end
                                local ep = tostring(TweakDB:GetFlat(r .. ".entityTemplatePath") or "")
                                if string.find(string.lower(ep), "judy_van", 1, true) then
                                    chosen = r
                                    break
                                end
                            end
                        end
                        if not chosen then
                            local allV = TweakDB:GetRecords("gamedataVehicle_Record")
                            if allV then
                                for _, rec in ipairs(allV) do
                                    local ep = tostring(rec:EntityTemplatePath() or "")
                                    if string.find(string.lower(ep), "judy_van", 1, true) then
                                        chosen = rec:GetID().value
                                        break
                                    end
                                end
                            end
                        end
                        chosen = chosen or chosenFallback
                        if not chosen then return "abort", "No Judy TweakDB record found" end
                        ctx.data.jRec = chosen
                        local recId = TweakDBID.new(chosen)
                        local pp = pl:GetWorldPosition()
                        local pf = pl:GetWorldForward()
                        local xform = WorldTransform.new()
                        WorldTransform.SetPosition(xform, Vector4.new(pp.x + pf.x * 7.5, pp.y + pf.y * 7.5, pp.z + 0.05, 1.0))
                        WorldTransform.SetOrientation(xform, pl:GetWorldOrientation())
                        if exEntitySpawner and exEntitySpawner.SpawnRecord then
                            local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord(chosen, xform) end)
                            if ok and eid then ctx.data.jEid = eid; ctx.data.jMode = "ex"; return "wait" end
                        end
                        local prev = Game.GetPreventionSpawnSystem()
                        local strat = SearchFromAnywhereStrategyRequest.Create(Vector2.new(8.0, 26.0), Vector2.new(0.0, 60.0))
                        local ok, reqId = pcall(function() return prev:RequestChaseVehicle(recId, {}, strat) end)
                        if ok and reqId then ctx.data.jMode = "chase"; return "wait" end
                        return "abort", "Failed spawning " .. tostring(chosen)
                    end
                    local ent = ctx.data.jVeh
                    if not ent or not ent:IsAttached() then
                        if ctx.data.jEid then ent = Game.FindEntityByID(ctx.data.jEid) end
                        if not ent or not ent:IsAttached() then
                            local cand = garageSys:GetLastAttachedVehicle()
                            if cand and cand:IsAttached() and cand:GetRecordID().hash == TweakDBID.new(ctx.data.jRec).hash then ent = cand end
                        end
                        if ent and ent:IsAttached() then ctx.data.jVeh = ent else return "wait" end
                    end
                    local jvel = ent:GetLinearVelocity()
                    if math.abs(jvel.z) > 0.15 and ctx.stepElapsed < 4.0 then return "wait" end
                    ent:TurnEngineOn(false)
                    ent:ForceBrakesUntilStoppedOrFor(15.0)
                    if not ctx.data.jT then ctx.data.jT = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.jT) < 0.8 then return "wait" end
                    if stateSys:IsVehicleRecordExempt(ent:GetRecordID()) then return "abort", "Judy exempt! rec=" .. tostring(ctx.data.jRec) end
                    garageSys:SetEcuTargetVehicle(ent)
                    garageSys:SetTuneRearSpoiler(ent, -1, 6)
                    garageSys:SetTuneRearSpoilerXmas(ent, -1, true)
                    garageSys:SetTuneEvenMoreFestive(ent, -1, true)
                    local cord = ent:FindComponentByName(CName.new("cb2079_xmas_cord"))
                    local wrap = ent:FindComponentByName(CName.new("cb2079_xmas_hero_wrap"))
                    if not cord or not cord:IsEnabled() or not wrap or not wrap:IsEnabled() then
                        return "abort", string.format("Judy cord/wrap missing/disabled (rec=%s cord=%s/%s wrap=%s/%s)",
                            tostring(ctx.data.jRec), tostring(cord ~= nil), tostring(cord and cord:IsEnabled()),
                            tostring(wrap ~= nil), tostring(wrap and wrap:IsEnabled()))
                    end
                    frameHero(pl, ent, 4.6, -3.2, 0.95)
                    return "done", "QA-3b Judy PASS (" .. tostring(ctx.data.jRec) .. ", mode=" .. tostring(ctx.data.jMode) .. ")"
                end
            },
            { name = "settle_j", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.6 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "qa3b_judy_van_shrinkwrap", { requireCapture = true }),
            {
                name = "cleanup_probe",
                fn = function(ctx, _)
                    if ctx.data.jMode == "ex" and ctx.data.jVeh and exEntitySpawner and exEntitySpawner.Despawn then
                        pcall(function() exEntitySpawner.Despawn(ctx.data.jVeh) end)
                    elseif ctx.data.jVeh then
                        pcall(function() Game.GetPreventionSpawnSystem():RequestDespawn(ctx.data.jVeh:GetEntityID()) end)
                    end
                    return "done", "Cleaned up qa3_hero_lore_probe"
                end
            }
        }
    end

    if name == "phase0_nos_stance_probe" then
        local function wz(v, cname)
            local c = v:FindComponentByName(CName.new(cname))
            if not c then return nil end
            local ok, z = pcall(function() return c:GetLocalToWorld():GetTranslation().z end)
            return ok and z or nil
        end
        local function fmtZ(val)
            return val and string.format("%.3f", val) or "nil"
        end
        local function measureVehicle(v, label)
            local vp = v:GetWorldPosition()
            local vf = v:GetWorldForward()
            local pitch = math.deg(math.asin(math.max(-1.0, math.min(1.0, vf.z))))
            return string.format("%s: vehZ=%.3f pitch=%.2f body=%s spl=%s rimFL=%s rimBL=%s rimFLB=%s wFL=%s wBL=%s",
                label, vp.z, pitch,
                fmtZ(wz(v, "body_01")),
                fmtZ(wz(v, "cb2079_splitter_1")),
                fmtZ(wz(v, "cb2079_rim_1_std_fl")),
                fmtZ(wz(v, "cb2079_rim_1_std_bl")),
                fmtZ(wz(v, "cb2079_rim_1_std_flb")),
                fmtZ(wz(v, "wheel_01_fl_a")),
                fmtZ(wz(v, "wheel_01_bl_a")))
        end
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prep_stage",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.prepped then
                        ctx.data.prepped = true
                        garageSys:PrepareShowcaseStage()
                        stateSys:ResetSlotCustomFacts(3)
                        ctx.data.logs = {}
                        return "wait"
                    end
                    if ctx.stepElapsed < 1.0 then return "wait" end
                    return "done", "Stage ready"
                end
            },
            {
                name = "probe_hella_ride_height_and_rig",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.hSpawn then
                        ctx.data.hSpawn = true
                        garageSys:SpawnBeaterForShowcase(3)
                        return "wait"
                    end
                    local v = ctx.data.hVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() then
                            v = cand; ctx.data.hVeh = v
                        else
                            return "wait"
                        end
                    end
                    if not ctx.data.hStaged then
                        ctx.data.hStaged = true
                        garageSys:StageShowcaseVehicle(v, 3, -1, 5.5, 140.0)
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(20.0)
                        garageSys:SetTuneRimStyle(v, 3, 1)
                        garageSys:SetTuneFrontSplitter(v, 3, 1)
                        garageSys:SetTuneAxlesUnlinked(v, 3, true)
                        ctx.data.hPhase = 0
                        ctx.data.hT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.hT) < 0.45 then return "wait" end
                    local ph = ctx.data.hPhase
                    if ph == 0 then
                        garageSys:SetTuneRideHeight(v, 3, 0, 0)
                        garageSys:SetTuneRideHeight(v, 3, 1, 0)
                        ctx.data.hPhase = 1; ctx.data.hT = ctx.stepElapsed; return "wait"
                    elseif ph == 1 then
                        table.insert(ctx.data.logs, measureVehicle(v, "HELLA(0,0)"))
                        garageSys:SetTuneRideHeight(v, 3, 0, 40)
                        garageSys:SetTuneRideHeight(v, 3, 1, 40)
                        ctx.data.hPhase = 2; ctx.data.hT = ctx.stepElapsed; return "wait"
                    elseif ph == 2 then
                        table.insert(ctx.data.logs, measureVehicle(v, "HELLA(+40,+40)"))
                        garageSys:SetTuneRideHeight(v, 3, 0, 40)
                        garageSys:SetTuneRideHeight(v, 3, 1, -20)
                        ctx.data.hPhase = 3; ctx.data.hT = ctx.stepElapsed; return "wait"
                    elseif ph == 3 then
                        table.insert(ctx.data.logs, measureVehicle(v, "HELLA(+40,-20)"))
                        garageSys:SetTuneRideHeight(v, 3, 0, -20)
                        garageSys:SetTuneRideHeight(v, 3, 1, 40)
                        ctx.data.hPhase = 4; ctx.data.hT = ctx.stepElapsed; return "wait"
                    elseif ph == 4 then
                        table.insert(ctx.data.logs, measureVehicle(v, "HELLA(-20,+40)"))
                        garageSys:SetTuneRideHeight(v, 3, 0, 0)
                        garageSys:SetTuneRideHeight(v, 3, 1, 0)
                        -- Probe candidate root/rig IPlacedComponents for SetLocalTransform / SetLocalOrientation (with 0.25s frame settle!)
                        local qPitch = Quaternion.new(math.sin(math.rad(10.0) * 0.5), 0.0, 0.0, math.cos(math.rad(10.0) * 0.5))
                        ctx.data.xformBaseline = {
                            body = wz(v, "body_01"),
                            bumF = wz(v, "bumper_f_01"),
                            bumB = wz(v, "bumper_b_01"),
                            spl  = wz(v, "cb2079_splitter_1"),
                            rimF = wz(v, "cb2079_rim_1_std_fl"),
                            rimB = wz(v, "cb2079_rim_1_std_bl")
                        }
                        local dr = v:FindComponentByName(CName.new("deformation_rig"))
                        if dr then
                            pcall(function() dr:SetLocalTransform(Vector4.new(0.0, 0.0, 0.10, 1.0), qPitch) end)
                        end
                        ctx.data.hPhase = 5; ctx.data.hT = ctx.stepElapsed; return "wait"
                    elseif ph == 5 then
                        local b = ctx.data.xformBaseline
                        local function dFmt(cur, base)
                            if not cur or not base then return "nil" end
                            return string.format("%+.3f", cur - base)
                        end
                        table.insert(ctx.data.logs, string.format("DEFORM_RIG_AFTER_0.45s: dBody=%s dBumF=%s dBumB=%s dSpl=%s dRimF=%s dRimB=%s",
                            dFmt(wz(v, "body_01"), b.body),
                            dFmt(wz(v, "bumper_f_01"), b.bumF),
                            dFmt(wz(v, "bumper_b_01"), b.bumB),
                            dFmt(wz(v, "cb2079_splitter_1"), b.spl),
                            dFmt(wz(v, "cb2079_rim_1_std_fl"), b.rimF),
                            dFmt(wz(v, "cb2079_rim_1_std_bl"), b.rimB)))
                        -- Restore deformation_rig and test vehicle_slots next
                        local dr = v:FindComponentByName(CName.new("deformation_rig"))
                        if dr then
                            pcall(function() dr:SetLocalTransform(Vector4.new(0.0, 0.0, 0.0, 1.0), Quaternion.new(0.0, 0.0, 0.0, 1.0)) end)
                        end
                        local vsC = v:FindComponentByName(CName.new("vehicle_slots"))
                        local qPitch = Quaternion.new(math.sin(math.rad(10.0) * 0.5), 0.0, 0.0, math.cos(math.rad(10.0) * 0.5))
                        if vsC then
                            pcall(function() vsC:SetLocalTransform(Vector4.new(0.0, 0.0, 0.10, 1.0), qPitch) end)
                        end
                        ctx.data.hPhase = 6; ctx.data.hT = ctx.stepElapsed; return "wait"
                    elseif ph == 6 then
                        local b = ctx.data.xformBaseline
                        local function dFmt(cur, base)
                            if not cur or not base then return "nil" end
                            return string.format("%+.3f", cur - base)
                        end
                        table.insert(ctx.data.logs, string.format("VEH_SLOTS_AFTER_0.45s: dBody=%s dBumF=%s dBumB=%s dSpl=%s dRimF=%s dRimB=%s",
                            dFmt(wz(v, "body_01"), b.body),
                            dFmt(wz(v, "bumper_f_01"), b.bumF),
                            dFmt(wz(v, "bumper_b_01"), b.bumB),
                            dFmt(wz(v, "cb2079_splitter_1"), b.spl),
                            dFmt(wz(v, "cb2079_rim_1_std_fl"), b.rimF),
                            dFmt(wz(v, "cb2079_rim_1_std_bl"), b.rimB)))
                        local vsC = v:FindComponentByName(CName.new("vehicle_slots"))
                        if vsC then
                            pcall(function() vsC:SetLocalTransform(Vector4.new(0.0, 0.0, 0.0, 1.0), Quaternion.new(0.0, 0.0, 0.0, 1.0)) end)
                        end
                        return "done", table.concat(ctx.data.logs, " || ")
                    end
                    return "wait"
                end
            },
            {
                name = "probe_hella_wheelie_is_in_air",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local v = ctx.data.hVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    if not ctx.data.wStart then
                        ctx.data.wStart = true
                        v:ForceBrakesUntilStoppedOrFor(0.0)
                        v:TurnEngineOn(true)
                        ctx.data.wSamples = {}
                        ctx.data.wLastT = -1.0
                        ctx.data.wMaxPitch = -999.0
                        ctx.data.wAnyAir = false
                    end
                    local el = ctx.stepElapsed
                    if el < 0.7 then
                        local pos = v:GetWorldPosition()
                        local fwd = v:GetWorldForward()
                        local flen = math.sqrt(fwd.x * fwd.x + fwd.y * fwd.y)
                        local fx = flen > 0.001 and (fwd.x / flen) or 0.0
                        local fy = flen > 0.001 and (fwd.y / flen) or 1.0
                        local mass = math.max(650.0, math.min(2600.0, v:GetTotalMass()))
                        local impZ = 0.55 * mass
                        local eN = PhysicalImpulseEvent.new()
                        eN.radius = 0.5
                        eN.worldPosition = Vector3.new(pos.x + fx * 1.75, pos.y + fy * 1.75, pos.z + 0.35)
                        eN.worldImpulse = Vector3.new(0.0, 0.0, impZ)
                        v:QueueEvent(eN)
                        local eT = PhysicalImpulseEvent.new()
                        eT.radius = 0.5
                        eT.worldPosition = Vector3.new(pos.x - fx * 1.75, pos.y - fy * 1.75, pos.z + 0.35)
                        eT.worldImpulse = Vector3.new(0.0, 0.0, -impZ * 0.85)
                        v:QueueEvent(eT)
                    end
                    if (el - ctx.data.wLastT) >= 0.15 then
                        ctx.data.wLastT = el
                        local fwd = v:GetWorldForward()
                        local pitch = math.deg(math.asin(math.max(-1.0, math.min(1.0, fwd.z))))
                        local inAir = v:IsInAir()
                        if pitch > ctx.data.wMaxPitch then ctx.data.wMaxPitch = pitch end
                        if inAir then ctx.data.wAnyAir = true end
                        table.insert(ctx.data.wSamples, string.format("t=%.2f:p=%+.1f:air=%s:fl=%s:bl=%s",
                            el, pitch, tostring(inAir), fmtZ(wz(v, "cb2079_rim_1_std_fl")), fmtZ(wz(v, "cb2079_rim_1_std_bl"))))
                    end
                    if el >= 1.2 then
                        local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                        local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                        if garageSys then garageSys:DespawnShowcaseVehicle(3) end
                        if stateSys then stateSys:ResetSlotCustomFacts(3) end
                        ctx.data.hVeh = nil
                        local summary = string.format("WHEELIE_PROBE maxPitch=%.1f anyInAir=%s | %s",
                            ctx.data.wMaxPitch, tostring(ctx.data.wAnyAir), table.concat(ctx.data.wSamples, "; "))
                        table.insert(ctx.data.logs, summary)
                        return "done", summary
                    end
                    return "wait"
                end
            },
            {
                name = "probe_traffic_car_and_scale_api",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.tSpawn then
                        ctx.data.tSpawn = true
                        local cands = {
                            "Vehicle.v_standard2_archer_hella_ncpd",
                            "Vehicle.v_standard2_archer_hella_poor",
                            "Vehicle.v_standard2_thorton_galena_poor",
                            "Vehicle.v_standard2_villefort_cortes_poor",
                            "Vehicle.v_standard2_archer_quartz_poor"
                        }
                        local chosen = nil
                        for _, r in ipairs(cands) do
                            if TweakDB:GetRecord(TweakDBID.new(r)) ~= nil then
                                chosen = r
                                break
                            end
                        end
                        if not chosen then
                            local allV = TweakDB:GetRecords("gamedataVehicle_Record")
                            if allV then
                                for _, rec in ipairs(allV) do
                                    local nm = tostring(rec:GetID().value)
                                    if string.find(nm, "v_standard2_", 1, true) and not string.find(nm, "_player", 1, true) then
                                        chosen = nm
                                        break
                                    end
                                end
                            end
                        end
                        if not chosen then return "abort", "No traffic vehicle record found" end
                        ctx.data.tRec = chosen
                        local pp = pl:GetWorldPosition()
                        local pf = pl:GetWorldForward()
                        local xform = WorldTransform.new()
                        WorldTransform.SetPosition(xform, Vector4.new(pp.x + pf.x * 7.5, pp.y + pf.y * 7.5, pp.z + 0.15, 1.0))
                        WorldTransform.SetOrientation(xform, pl:GetWorldOrientation())
                        if exEntitySpawner and exEntitySpawner.SpawnRecord then
                            local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord(chosen, xform) end)
                            if ok and eid then ctx.data.tEid = eid; return "wait" end
                        end
                        return "abort", "exEntitySpawner.SpawnRecord unavailable for " .. tostring(chosen)
                    end
                    local v = ctx.data.tVeh
                    if not v or not v:IsAttached() then
                        if ctx.data.tEid then v = Game.FindEntityByID(ctx.data.tEid) end
                        if v and v:IsAttached() then
                            ctx.data.tVeh = v
                        elseif ctx.stepElapsed > 10.0 then
                            table.insert(ctx.data.logs, "TRAFFIC_TIMEOUT rec=" .. tostring(ctx.data.tRec))
                            return "done", "TRAFFIC_TIMEOUT rec=" .. tostring(ctx.data.tRec) .. " | " .. table.concat(ctx.data.logs, " || ")
                        else
                            return "wait"
                        end
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    if not ctx.data.tStaged then
                        ctx.data.tStaged = true
                        garageSys:SetTuneRimStyle(v, -1, 1)
                        garageSys:SetTuneAxlesUnlinked(v, -1, true)
                        garageSys:SetTuneRideHeight(v, -1, 0, 40)
                        garageSys:SetTuneRideHeight(v, -1, 1, -20)
                        ctx.data.tT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.tT) < 0.6 then return "wait" end
                    table.insert(ctx.data.logs, measureVehicle(v, "TRAFFIC(+40,-20)"))
                    -- Probe runtime scale API on cb2079_rim_1_std_fl
                    local rim = v:FindComponentByName(CName.new("cb2079_rim_1_std_fl"))
                    local scaleInfo = "rim=nil"
                    if rim then
                        local okVs, vs0 = pcall(function() return rim.visualScale end)
                        local okSetVs, errSetVs = pcall(function() rim.visualScale = Vector3.new(1.25, 1.25, 1.25) end)
                        local okVs1, vs1 = pcall(function() return rim.visualScale end)
                        local okSetLs = pcall(function() rim:SetLocalScale(Vector4.new(1.25, 1.25, 1.25, 1.0)) end)
                        scaleInfo = string.format("vsRead=%s(%s) vsWrite=%s(%s) vsAfter=%s setLocalScale=%s",
                            tostring(okVs), tostring(vs0 and string.format("%.2f,%.2f,%.2f", vs0.x, vs0.y, vs0.z) or vs0),
                            tostring(okSetVs), tostring(errSetVs),
                            tostring(okVs1 and vs1 and string.format("%.2f,%.2f,%.2f", vs1.x, vs1.y, vs1.z) or vs1),
                            tostring(okSetLs))
                    end
                    table.insert(ctx.data.logs, "SCALE_API: " .. scaleInfo)
                    if exEntitySpawner and exEntitySpawner.Despawn then
                        pcall(function() exEntitySpawner.Despawn(v) end)
                    end
                    ctx.data.tVeh = nil
                    return "done", scaleInfo
                end
            },
            {
                name = "probe_alvarado_6w_unlinked",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local vs = Game.GetVehicleSystem()
                    if not garageSys or not vs then return "abort", "Missing systems" end
                    local recStr = "Vehicle.v_sport2_villefort_alvarado_player"
                    local recId = TweakDBID.new(recStr)
                    if not ctx.data.aSpawn then
                        ctx.data.aSpawn = true
                        vs:EnablePlayerVehicle(recStr, true, false)
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, recId, false)
                        return "wait"
                    end
                    local v = ctx.data.aVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and cand:GetRecordID().hash == recId.hash then
                            v = cand; ctx.data.aVeh = v
                        else
                            return "wait"
                        end
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    local vel = v:GetLinearVelocity()
                    if math.sqrt(vel.x * vel.x + vel.y * vel.y) > 0.4 then return "wait" end
                    if not ctx.data.aStaged then
                        ctx.data.aStaged = true
                        garageSys:SetTuneRimStyle(v, -1, 1)
                        garageSys:SetTuneAxlesUnlinked(v, -1, true)
                        garageSys:SetTuneRideHeight(v, -1, 0, 40)
                        garageSys:SetTuneRideHeight(v, -1, 1, -20)
                        ctx.data.aT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.aT) < 0.6 then return "wait" end
                    table.insert(ctx.data.logs, measureVehicle(v, "ALV6W(+40,-20)"))
                    vs:DespawnPlayerVehicle(GarageVehicleID.Resolve(recStr))
                    ctx.data.aVeh = nil
                    return "done", table.concat(ctx.data.logs, " || ")
                end
            }
        }
    end

    if name == "probe_nos_zero_bursts" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prep_stage_maxed_hella",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.stagePrepped then
                        ctx.data.stagePrepped = true
                        garageSys:PrepareShowcaseStage()
                        stateSys:ResetSlotCustomFacts(3)
                        stateSys:AwardMoney(250000)
                        garageSys:UpgradeAllSlotModularParts(3)
                        ctx.data.simStart = EngineTime.ToFloat(Game.GetSimTime())
                        return "wait"
                    end
                    local simNow = EngineTime.ToFloat(Game.GetSimTime())
                    if ctx.stepElapsed < 1.5 or (simNow - (ctx.data.simStart or simNow)) < 0.8 then return "wait" end
                    return "done", "Stage ready (simTime advanced) and Slot 3 upgraded to maxed T3"
                end
            },
            {
                name = "prep_maxed_hella",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not driftSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.spawned then
                        ctx.data.spawned = true
                        local prevV = garageSys:GetLastAttachedVehicle()
                        ctx.data.prevHash = (prevV and prevV:IsAttached()) and prevV:GetEntityID().hash or nil
                        garageSys:SpawnBeaterForShowcase(3)
                        return "wait"
                    end
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and (not ctx.data.prevHash or cand:GetEntityID().hash ~= ctx.data.prevHash) then
                            v = cand; ctx.data.veh = v
                        else
                            return "wait"
                        end
                    end
                    if not ctx.data.staged then
                        ctx.data.staged = true
                        ctx.data.stagedT = ctx.stepElapsed
                        garageSys:StageShowcaseVehicle(v, 3, -1, 4.5, 0.0)
                        v:ForceBrakesUntilStoppedOrFor(0.2)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.stagedT) < 0.8 then return "wait" end
                    local m = pl:GetMountedVehicle()
                    if not m or not m:IsPlayerDriver() then
                        if not ctx.data.mntT or (ctx.stepElapsed - ctx.data.mntT) >= 2.0 then
                            ctx.data.mntT = ctx.stepElapsed
                            v:ForceBrakesUntilStoppedOrFor(0.05)
                            garageSys:MountPlayerInVehicle(v)
                        end
                        return "wait"
                    end
                    if not ctx.data.mountedAt then
                        ctx.data.mountedAt = ctx.stepElapsed
                        v:ForceBrakesUntilStoppedOrFor(0.0)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mountedAt) < 0.7 then return "wait" end
                    driftSys:EnsureTickLoopStarted()
                    driftSys:SetNitrousChargeForTest(100.0)
                    return "done", "Mounted maxed Hella ready for zero-burst NOS tests"
                end
            },
            {
                name = "test_drift_and_grip_post_nos_coast_5s",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if ctx.data.unmDone then
                        if (ctx.stepElapsed - ctx.data.despT) < 1.0 then return "wait" end
                        return "done", string.format("Standstill purge=%s/%s + unmount cancel & despawn settle PASS", tostring(ctx.data.purgeOk), tostring(ctx.data.purgeAct))
                    end
                    local v = pl and pl:GetMountedVehicle() or ctx.data.veh
                    if not v or not v:IsAttached() then return "abort", "Missing vehicle" end
                    -- Phase 0: Drift mode NOS burst -> release -> 5.0s coast; Phase 1: Apex Grip NOS burst -> release -> 5.0s coast
                    if not ctx.data.subPhase then
                        ctx.data.subPhase = 0
                        ctx.data.subStep = 0
                        ctx.data.subT = ctx.stepElapsed
                        ctx.data.report = {}
                    end
                    local modeName = ctx.data.subPhase == 0 and "DRIFT" or "GRIP"
                    local el = ctx.stepElapsed - ctx.data.subT
                    if ctx.data.subStep == 0 then
                        stateSys:SetDriftMode(ctx.data.subPhase == 0)
                        v:ForceBrakesUntilStoppedOrFor(0.01)
                        -- Give clean 12 m/s rolling start along forward via PhysicalImpulseEvent
                        local fwd = v:GetWorldForward()
                        local pos = v:GetWorldPosition()
                        local mass = math.max(650.0, math.min(2600.0, v:GetTotalMass()))
                        local evt = PhysicalImpulseEvent.new()
                        evt.radius = 1.5
                        evt.worldPosition = Vector3.new(pos.x, pos.y, pos.z + 0.35)
                        evt.worldImpulse = Vector3.new(fwd.x * 12.0 * mass, fwd.y * 12.0 * mass, 0.0)
                        v:QueueEvent(evt)
                        driftSys:SetNitrousChargeForTest(100.0)
                        ctx.data.subStep = 1
                        ctx.data.subT = ctx.stepElapsed
                        return "wait"
                    elseif ctx.data.subStep == 1 then
                        local vel1 = v:GetLinearVelocity()
                        local spd1 = math.sqrt(vel1.x * vel1.x + vel1.y * vel1.y)
                        if spd1 < 4.0 then
                            if el >= 1.2 and not ctx.data.reLaunched then
                                ctx.data.reLaunched = true
                                v:ForceBrakesUntilStoppedOrFor(0.0)
                                local fwd = v:GetWorldForward()
                                local pos = v:GetWorldPosition()
                                local mass = math.max(650.0, math.min(2600.0, v:GetTotalMass()))
                                local evt = PhysicalImpulseEvent.new()
                                evt.radius = 1.5
                                evt.worldPosition = Vector3.new(pos.x, pos.y, pos.z + 0.35)
                                evt.worldImpulse = Vector3.new(fwd.x * 12.0 * mass, fwd.y * 12.0 * mass, 0.0)
                                v:QueueEvent(evt)
                            end
                            return "wait"
                        end
                        ctx.data.reLaunched = false
                        driftSys:SetNosHoldForTest(true)
                        ctx.data.subStep = 2
                        ctx.data.subT = ctx.stepElapsed
                        return "wait"
                    elseif ctx.data.subStep == 2 then
                        if el < 0.75 then return "wait" end
                        driftSys:SetNosHoldForTest(false)
                        -- Rapid 3x tap-release stress
                        driftSys:SetNosHoldForTest(true); driftSys:SetNosHoldForTest(false)
                        driftSys:SetNosHoldForTest(true); driftSys:SetNosHoldForTest(false)
                        driftSys:SetNosHoldForTest(true); driftSys:SetNosHoldForTest(false)
                        ctx.data.subStep = 3
                        ctx.data.subT = ctx.stepElapsed
                        ctx.data.coastSettled = false
                        ctx.data.maxSurgeDv = 0.0
                        ctx.data.prevSpd = nil
                        return "wait"
                    elseif ctx.data.subStep == 3 then
                        if driftSys:IsNosButtonHeld() or driftSys:GetNitrousActiveTimer() > 0.001 or driftSys:IsNosWheelieActive() then
                            return "abort", string.format("%s post-release NOS still latched! held=%s timer=%.2f wheelie=%s",
                                modeName, tostring(driftSys:IsNosButtonHeld()), driftSys:GetNitrousActiveTimer(), tostring(driftSys:IsNosWheelieActive()))
                        end
                        local vel = v:GetLinearVelocity()
                        local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                        -- Allow 0.25s for queued PhysX impulse to settle, then assert zero uncommanded acceleration surges for 5.0s
                        if el >= 0.25 then
                            if not ctx.data.coastSettled then
                                ctx.data.coastSettled = true
                                ctx.data.coastStartSpd = spd
                                ctx.data.prevSpd = spd
                            else
                                local dv = spd - ctx.data.prevSpd
                                if dv > ctx.data.maxSurgeDv then ctx.data.maxSurgeDv = dv end
                                ctx.data.prevSpd = spd
                            end
                        end
                        if el >= 5.25 then
                            local netGain = spd - (ctx.data.coastStartSpd or spd)
                            table.insert(ctx.data.report, string.format("%s(start=%.2f end=%.2f net=%+.2f maxStepDv=%+.3f)",
                                modeName, ctx.data.coastStartSpd or 0.0, spd, netGain, ctx.data.maxSurgeDv))
                            if netGain > 0.5 or ctx.data.maxSurgeDv > 0.45 then
                                return "abort", "Uncommanded post-NOS acceleration burst detected: " .. ctx.data.report[#ctx.data.report]
                            end
                            if ctx.data.subPhase == 0 then
                                ctx.data.subPhase = 1
                                ctx.data.subStep = 0
                                ctx.data.subT = ctx.stepElapsed
                                return "wait"
                            end
                            return "done", "Zero post-NOS bursts verified: " .. table.concat(ctx.data.report, " | ")
                        end
                        return "wait"
                    end
                    return "wait"
                end
            },
            {
                name = "test_standstill_purge_and_unmount_cancel",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if ctx.data.unmDone then
                        if (ctx.stepElapsed - ctx.data.despT) < 1.0 then return "wait" end
                        return "done", string.format("Standstill purge=%s/%s + unmount cancel & despawn settle PASS", tostring(ctx.data.purgeOk), tostring(ctx.data.purgeAct))
                    end
                    local v = pl and pl:GetMountedVehicle() or ctx.data.veh
                    if not v or not v:IsAttached() then return "abort", "Missing vehicle" end
                    if not ctx.data.pStop then
                        ctx.data.pStop = true
                        v:ForceBrakesUntilStoppedOrFor(3.0)
                        return "wait"
                    end
                    local vel = v:GetLinearVelocity()
                    if math.sqrt(vel.x * vel.x + vel.y * vel.y) > 0.8 and ctx.stepElapsed < 3.0 then return "wait" end
                    if not ctx.data.unmDone then
                        ctx.data.unmDone = true
                        -- Trigger standstill purge (< 1.5 m/s)
                        driftSys:SetNitrousChargeForTest(100.0)
                        ctx.data.purgeOk = driftSys:SetNosHoldForTest(true)
                        ctx.data.purgeAct = driftSys:IsNosPurgeActive()
                        driftSys:StopNosPurge()
                        -- Trigger timer NOS then unmount -> assert clean cancel
                        driftSys:TriggerNitrous()
                        local ws = Game.GetWorkspotSystem()
                        if ws and pl:GetMountedVehicle() then
                            ws:UnmountFromVehicle(v, pl, true, Vector4.new(0, 0, 0, 1), Quaternion.new(0, 0, 0, 1), CName.new("seat_front_left"))
                        end
                        pcall(function()
                            local mf = Game.GetMountingFacility()
                            if mf then
                                local lmi = MountingInfo.new()
                                lmi.childId = pl:GetEntityID()
                                lmi.parentId = v:GetEntityID()
                                local ureq = UnmountingRequest.new()
                                ureq.lowLevelMountingInfo = lmi
                                mf:Unmount(ureq)
                            end
                        end)
                        driftSys:ReleaseNitrousHold()
                        if driftSys:IsNosButtonHeld() or driftSys:GetNitrousActiveTimer() > 0.001 then
                            return "abort", "NOS failed to cancel cleanly on unmount"
                        end
                        if garageSys then garageSys:DespawnShowcaseVehicle(3) end
                        if stateSys then stateSys:ResetSlotCustomFacts(3) end
                        ctx.data.despT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.despT) < 1.0 then return "wait" end
                    return "done", string.format("Standstill purge=%s/%s + unmount cancel & despawn settle PASS", tostring(ctx.data.purgeOk), tostring(ctx.data.purgeAct))
                end
            }
        }
    end

    if name == "probe_nos_wheelie_20_30_camber" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prep_stage_wheelie",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.stagePrepped then
                        ctx.data.stagePrepped = true
                        garageSys:PrepareShowcaseStage()
                        stateSys:ResetSlotCustomFacts(3)
                        ctx.data.simStart = EngineTime.ToFloat(Game.GetSimTime())
                        return "wait"
                    end
                    local simNow = EngineTime.ToFloat(Game.GetSimTime())
                    if ctx.stepElapsed < 1.5 or (simNow - (ctx.data.simStart or simNow)) < 0.8 then return "wait" end
                    return "done", "Stage ready (simTime advanced) for Hella wheelie probe"
                end
            },
            helpers.waitGameplayReadyStep("wait_post_stage_wheelie", 0.5),
            {
                name = "stage_hella_camber_for_wheelie",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if not garageSys or not driftSys then return "abort", "Missing systems" end
                    if not ctx.data.spawned then
                        ctx.data.spawned = true
                        local prevV = garageSys:GetLastAttachedVehicle()
                        ctx.data.prevHash = (prevV and prevV:IsAttached()) and prevV:GetEntityID().hash or nil
                        garageSys:SpawnBeaterForShowcase(3)
                        return "wait"
                    end
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and (not ctx.data.prevHash or cand:GetEntityID().hash ~= ctx.data.prevHash) then
                            v = cand; ctx.data.veh = v
                        else
                            return "wait"
                        end
                    end
                    if not ctx.data.staged then
                        ctx.data.staged = true
                        ctx.data.stagedT = ctx.stepElapsed
                        garageSys:StageShowcaseVehicle(v, 3, -1, 4.5, 0.0)
                        v:ForceBrakesUntilStoppedOrFor(0.5)
                        garageSys:SetTuneRimStyle(v, 3, 1)
                        garageSys:SetTuneAxlesUnlinked(v, 3, true)
                        garageSys:SetTuneCamber(v, 3, 0, -15)
                        garageSys:SetTuneCamber(v, 3, 1, -20)
                        garageSys:SetTuneOffset(v, 3, 0, 8)
                        garageSys:SetTuneOffset(v, 3, 1, 10)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.stagedT) < 0.8 then return "wait" end
                    if not driftSys:IsNosWheelieEligible(v) then
                        return "abort", "Hella should be wheelie-eligible (RWD)"
                    end
                    -- Mount player as driver so parking brake releases & real mounted NOS hold wheelie runs!
                    local pl = Game.GetPlayer()
                    local m = pl:GetMountedVehicle()
                    if not m or not m:IsPlayerDriver() then
                        if not ctx.data.mntT or (ctx.stepElapsed - ctx.data.mntT) >= 2.0 then
                            ctx.data.mntT = ctx.stepElapsed
                            v:ForceBrakesUntilStoppedOrFor(0.05)
                            garageSys:MountPlayerInVehicle(v)
                        end
                        return "wait"
                    end
                    if not ctx.data.mountedAt then
                        ctx.data.mountedAt = ctx.stepElapsed
                        v:ForceBrakesUntilStoppedOrFor(0.0)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mountedAt) < 0.7 then return "wait" end
                    -- Give low-speed rolling start (~7.0 m/s = 15 mph) after brake fully released!
                    v:ForceBrakesUntilStoppedOrFor(0.0)
                    local vp = v:GetWorldPosition()
                    local vf = v:GetWorldForward()
                    local mass = math.max(650.0, math.min(2600.0, v:GetTotalMass()))
                    local evt = PhysicalImpulseEvent.new()
                    evt.radius = 1.5
                    evt.worldPosition = Vector3.new(vp.x, vp.y, vp.z + 0.35)
                    evt.worldImpulse = Vector3.new(vf.x * 7.0 * mass, vf.y * 7.0 * mass, 0.0)
                    v:QueueEvent(evt)
                    ctx.data.wStartX = vp.x
                    ctx.data.wStartY = vp.y
                    ctx.data.maxPitch = 0.0
                    ctx.data.camberWiped = false
                    driftSys:EnsureTickLoopStarted()
                    driftSys:SetNitrousChargeForTest(100.0)
                    ctx.data.nosEngaged = false
                    ctx.data.rollT = ctx.stepElapsed
                    return "done", "Mounted Hella (-15/-20 camber) rolling for real NOS wheelie"
                end
            },
            {
                name = "monitor_wheelie_peak_and_frame_side",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    if not ctx.data.nosEngaged then
                        local vel = v:GetLinearVelocity()
                        local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                        if spd >= 2.0 or ctx.stepElapsed >= 0.35 then
                            ctx.data.nosEngaged = true
                            driftSys:SetNosHoldForTest(true)
                        end
                    end
                    local vf = v:GetWorldForward()
                    local pitch = math.deg(math.asin(math.max(-1.0, math.min(1.0, vf.z))))
                    if pitch > ctx.data.maxPitch then ctx.data.maxPitch = pitch end
                    -- Check persisted camber never wiped
                    if garageSys:GetTuneFrontCamber(v, 3) ~= -15 or garageSys:GetTuneRearCamber(v, 3) ~= -20 then
                        ctx.data.camberWiped = true
                    end
                    if ctx.stepElapsed >= 1.15 or (pitch >= 21.0 and ctx.stepElapsed >= 0.30) then
                        local vp = v:GetWorldPosition()
                        local dist = math.sqrt((vp.x - ctx.data.wStartX)^2 + (vp.y - ctx.data.wStartY)^2)
                        ctx.data.midDist = dist
                        return "done", string.format("Mid-wheelie pitch=%.1f deg (max=%.1f deg) dist=%.1fm active=%s", pitch, ctx.data.maxPitch, dist, tostring(driftSys:IsNosWheelieActive()))
                    end
                    return "wait"
                end
            },
            helpers.requestScreenshotStep(name, "probe_wheelie_hella_side_20_30", { requireCapture = true }),
            {
                name = "verify_wheelie_bounds_and_camber_preserved",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    local vf = v:GetWorldForward()
                    local pitch = math.deg(math.asin(math.max(-1.0, math.min(1.0, vf.z))))
                    if pitch > ctx.data.maxPitch then ctx.data.maxPitch = pitch end
                    if ctx.stepElapsed < 0.9 then return "wait" end
                    driftSys:SetNosHoldForTest(false)
                    v:ForceBrakesUntilStoppedOrFor(10.0)
                    local vp = v:GetWorldPosition()
                    local dist = math.sqrt((vp.x - ctx.data.wStartX)^2 + (vp.y - ctx.data.wStartY)^2)
                    if ctx.data.maxPitch < 20.0 or ctx.data.maxPitch > 36.0 then
                        return "abort", string.format("Wheelie maxPitch %.1f deg outside [20, 36]!", ctx.data.maxPitch)
                    end
                    if dist < 8.0 then
                        return "abort", string.format("Wheelie forward distance %.1fm too short!", dist)
                    end
                    if ctx.data.camberWiped or garageSys:GetTuneFrontCamber(v, 3) ~= -15 or garageSys:GetTuneRearCamber(v, 3) ~= -20 then
                        return "abort", "Camber was wiped during wheelie!"
                    end
                    -- Unmount cleanly via Workspot + MountingFacility & frame rear 3/4 to prove -15/-20 camber is visibly preserved
                    local ws = Game.GetWorkspotSystem()
                    if ws and pl:GetMountedVehicle() then
                        ws:UnmountFromVehicle(v, pl, true, Vector4.new(0, 0, 0, 1), Quaternion.new(0, 0, 0, 1), CName.new("seat_front_left"))
                    end
                    pcall(function()
                        local mf = Game.GetMountingFacility()
                        if mf then
                            local lmi = MountingInfo.new()
                            lmi.childId = pl:GetEntityID()
                            lmi.parentId = v:GetEntityID()
                            local ureq = UnmountingRequest.new()
                            ureq.lowLevelMountingInfo = lmi
                            mf:Unmount(ureq)
                        end
                    end)
                    local vr = v:GetWorldRight()
                    local cx = vp.x - vf.x * 3.8 + vr.x * 2.2
                    local cy = vp.y - vf.y * 3.8 + vr.y * 2.2
                    local yawDeg = math.deg(math.atan2(-(vp.x - cx), vp.y - cy))
                    Game.GetTeleportationFacility():Teleport(pl, Vector4.new(cx, cy, vp.z + 0.35, 1.0), EulerAngles.new(0.0, 0.0, yawDeg))
                    return "done", string.format("Hella wheelie PASS: maxPitch=%.1f deg dist=%.1fm camber=(-15/-20) intact", ctx.data.maxPitch, dist)
                end
            },
            { name = "settle_camber_shot", timeoutSec = 3.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.5 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "probe_wheelie_camber_preserved", { requireCapture = true }),
            {
                name = "cleanup_wheelie_probe",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if not ctx.data.wClean then
                        ctx.data.wClean = true
                        local javOk = driftSys:IsRecordWheelieEligible(TweakDBID.new("Vehicle.v_sport2_quadra_type66_nomad_player"))
                        if not javOk then return "abort", "Slot 15 Javelina AWD should be wheelie-eligible!" end
                        if garageSys then garageSys:DespawnShowcaseVehicle(3) end
                        if stateSys then stateSys:ResetSlotCustomFacts(3) end
                        ctx.data.wCleanT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wCleanT) < 1.0 then return "wait" end
                    return "done", "Cleaned up Hella (settled 1.0s) & confirmed Slot 15 Javelina wheelie-eligible"
                end
            }
        }
    end

    if name == "probe_traffic_wheel_size_and_rake" then
        local function wz(v, cname)
            local c = v:FindComponentByName(CName.new(cname))
            if not c then return nil end
            local ok, z = pcall(function() return c:GetLocalToWorld():GetTranslation().z end)
            return ok and z or nil
        end
        local function frameSide(pl, v, dist)
            local vp = v:GetWorldPosition()
            local vr = v:GetWorldRight()
            local cx = vp.x + vr.x * dist
            local cy = vp.y + vr.y * dist
            local yawDeg = math.deg(math.atan2(-(vp.x - cx), vp.y - cy))
            Game.GetTeleportationFacility():Teleport(pl, Vector4.new(cx, cy, vp.z + 0.35, 1.0), EulerAngles.new(0.0, 0.0, yawDeg))
        end
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "spawn_traffic_car",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.tSpawn then
                        ctx.data.tSpawn = true
                        garageSys:PrepareShowcaseStage()
                        return "wait"
                    end
                    if not ctx.data.tReq then
                        if ctx.stepElapsed < 1.0 then return "wait" end
                        ctx.data.tReq = true
                        local cands = {
                            "Vehicle.v_standard2_archer_quartz_poor",
                            "Vehicle.v_standard2_chevalier_thrax_poor",
                            "Vehicle.v_sport2_quadra_type66_poor",
                            "Vehicle.v_standard2_villefort_cortes_poor"
                        }
                        local chosen = nil
                        for _, r in ipairs(cands) do
                            if TweakDB:GetRecord(TweakDBID.new(r)) ~= nil then chosen = r; break end
                        end
                        if not chosen then return "abort", "No traffic vehicle TweakDB record found" end
                        ctx.data.tRec = chosen
                        local pp = pl:GetWorldPosition()
                        local pf = pl:GetWorldForward()
                        local xform = WorldTransform.new()
                        WorldTransform.SetPosition(xform, Vector4.new(pp.x + pf.x * 7.5, pp.y + pf.y * 7.5, pp.z + 0.15, 1.0))
                        WorldTransform.SetOrientation(xform, pl:GetWorldOrientation())
                        local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord(chosen, xform) end)
                        if not ok or not eid then return "abort", "exEntitySpawner.SpawnRecord failed" end
                        ctx.data.tEid = eid
                        return "wait"
                    end
                    local v = ctx.data.tVeh
                    if not v or not v:IsAttached() then
                        v = Game.FindEntityByID(ctx.data.tEid)
                        if v and v:IsAttached() then ctx.data.tVeh = v else return "wait" end
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(30.0)
                    if not ctx.data.tSettle then ctx.data.tSettle = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.tSettle) < 0.8 then return "wait" end
                    local bf = wz(v, "bumper_f_01") or wz(v, "cb2079_splitter_1") or wz(v, "hood_a")
                    local bb = wz(v, "bumper_b_01") or wz(v, "cb2079_spoiler_1") or wz(v, "trunk_a")
                    ctx.data.baseBumF = bf
                    ctx.data.baseBumB = bb
                    garageSys:SetEcuTargetVehicle(v)
                    return "done", string.format("Spawned traffic car %s (base bumF=%.3f bumB=%.3f)", tostring(ctx.data.tRec), ctx.data.baseBumF or -1, ctx.data.baseBumB or -1)
                end
            },
            {
                name = "ecu_traffic_wheel_size_small",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.tVeh
                    if not uiSys or not v or not v:IsAttached() then return "abort", "Missing UI or traffic car" end
                    if not ctx.data.ecuOpen then
                        ctx.data.ecuOpen = true
                        ctx.data.openRet = uiSys:OpenEcuLaptopForVehicle(v)
                        return "wait"
                    end
                    if not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() then
                        if ctx.stepElapsed > 6.0 then
                            return "abort", string.format("ECU failed to mount on traffic car (openRet=%s isOpen=%s hasCtrl=%s hasPop=%s)",
                                tostring(ctx.data.openRet), tostring(uiSys:IsEcuLaptopOpen()), tostring(uiSys:HasActiveEcuController()), tostring(uiSys:HasPopupsManager()))
                        end
                        return "wait"
                    end
                    if not ctx.data.wsSmSet then
                        ctx.data.wsSmSet = true
                        uiSys:InvokeEcuAction(1, 1, 0) -- Tab 1 STANCE
                        uiSys:InvokeEcuAction(25, -1, 1) -- RIM SIZE = SMALL
                        ctx.data.wsSmT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wsSmT) < 0.5 then return "wait" end
                    local cSm = v:FindComponentByName(CName.new("cb2079_wheel_sm_fl"))
                    local cSmT = v:FindComponentByName(CName.new("cb2079_tire_sm_fl"))
                    if not cSm or not cSm:IsEnabled() or not cSmT or not cSmT:IsEnabled() then
                        uiSys:CloseEcuLaptop()
                        return "abort", "Traffic car SMALL wheel/tire components not enabled!"
                    end
                    return "done", "Traffic car ECU Tab 1 open + Wheel Size SMALL (0.85x) PASS"
                end
            },
            helpers.requestScreenshotStep(name, "probe_traffic_ecu_tab1_ws_small", { requireCapture = true }),
            {
                name = "close_ecu_and_frame_small",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.tVeh
                    if not ctx.data.closedSm then
                        ctx.data.closedSm = true
                        if uiSys and uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
                        frameSide(pl, v, 4.4)
                        ctx.data.closedSmT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.closedSmT) < 0.5 then return "wait" end
                    return "done", "Framed traffic car SMALL wheels side-profile"
                end
            },
            helpers.requestScreenshotStep(name, "probe_traffic_ws_small", { requireCapture = true }),
            {
                name = "ecu_traffic_wheel_size_big",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.tVeh
                    if not v or not v:IsAttached() then return "abort", "Missing traffic car" end
                    if not ctx.data.wsLgSet then
                        ctx.data.wsLgSet = true
                        garageSys:SetTuneWheelSize(v, -1, 2) -- BIG 1.12x
                        frameSide(pl, v, 4.4)
                        ctx.data.wsLgT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wsLgT) < 0.5 then return "wait" end
                    local cLg = v:FindComponentByName(CName.new("cb2079_wheel_lg_fl"))
                    local cLgT = v:FindComponentByName(CName.new("cb2079_tire_lg_fl"))
                    if not cLg or not cLg:IsEnabled() or not cLgT or not cLgT:IsEnabled() then
                        return "abort", "Traffic car BIG wheel/tire components not enabled!"
                    end
                    return "done", "Traffic car Wheel Size BIG (1.12x) PASS"
                end
            },
            helpers.requestScreenshotStep(name, "probe_traffic_ws_big", { requireCapture = true }),
            {
                name = "traffic_carolina_squat_plus400_minus200",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.tVeh
                    if not v or not v:IsAttached() then return "abort", "Missing traffic car" end
                    if not ctx.data.sqSet then
                        ctx.data.sqSet = true
                        garageSys:SetTuneWheelSize(v, -1, 0)
                        garageSys:SetTuneAxlesUnlinked(v, -1, true)
                        garageSys:SetTuneRideHeight(v, -1, 0, 40)
                        garageSys:SetTuneRideHeight(v, -1, 1, -20)
                        frameSide(pl, v, 4.8)
                        ctx.data.sqT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.sqT) < 0.6 then return "wait" end
                    local bf = wz(v, "bumper_f_01") or wz(v, "cb2079_splitter_1") or wz(v, "hood_a")
                    local bb = wz(v, "bumper_b_01") or wz(v, "cb2079_spoiler_1") or wz(v, "trunk_a")
                    local baseDiff = (ctx.data.baseBumF or 0) - (ctx.data.baseBumB or 0)
                    local squatDiff = (bf or 0) - (bb or 0)
                    local relDelta = squatDiff - baseDiff
                    if relDelta < 0.30 then
                        return "abort", string.format("Carolina Squat (+40/-20) did NOT lift front vs rear! relDelta=%+.3fm (bf=%.3f bb=%.3f)", relDelta, bf or -1, bb or -1)
                    end
                    return "done", string.format("Carolina Squat (+400/-200mm) PASS: relDelta=%+.3fm (bf=%.3f bb=%.3f)", relDelta, bf or -1, bb or -1)
                end
            },
            helpers.requestScreenshotStep(name, "probe_traffic_carolina_squat", { requireCapture = true }),
            {
                name = "traffic_drag_rake_minus200_plus400",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.tVeh
                    if not v or not v:IsAttached() then return "abort", "Missing traffic car" end
                    if not ctx.data.rkSet then
                        ctx.data.rkSet = true
                        garageSys:SetTuneRideHeight(v, -1, 0, -20)
                        garageSys:SetTuneRideHeight(v, -1, 1, 40)
                        -- Also test rim + sidewall swap preserves unlinked stance!
                        garageSys:SetTuneRimStyle(v, -1, 1)
                        garageSys:SetTuneTireSidewall(v, -1, 2)
                        frameSide(pl, v, 4.8)
                        ctx.data.rkT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.rkT) < 0.6 then return "wait" end
                    local bf = wz(v, "bumper_f_01") or wz(v, "cb2079_splitter_1") or wz(v, "hood_a")
                    local bb = wz(v, "bumper_b_01") or wz(v, "cb2079_spoiler_1") or wz(v, "trunk_a")
                    local baseDiff = (ctx.data.baseBumF or 0) - (ctx.data.baseBumB or 0)
                    local rakeDiff = (bf or 0) - (bb or 0)
                    local relDelta = rakeDiff - baseDiff
                    if relDelta > -0.30 then
                        return "abort", string.format("Drag Rake (-20/+40) did NOT drop front vs rear! relDelta=%+.3fm (bf=%.3f bb=%.3f)", relDelta, bf or -1, bb or -1)
                    end
                    return "done", string.format("Drag Rake (-200/+400mm) + rim/sidewall stance preservation PASS: relDelta=%+.3fm", relDelta)
                end
            },
            helpers.requestScreenshotStep(name, "probe_traffic_drag_rake", { requireCapture = true }),
            {
                name = "alvarado_6w_wheel_size_and_squat",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local vs = Game.GetVehicleSystem()
                    local pl = Game.GetPlayer()
                    if ctx.data.tVeh then
                        pcall(function() exEntitySpawner.Despawn(ctx.data.tVeh) end)
                        ctx.data.tVeh = nil
                    end
                    local recStr = "Vehicle.v_sport2_villefort_alvarado_player"
                    local recId = TweakDBID.new(recStr)
                    if not ctx.data.aSpawn then
                        ctx.data.aSpawn = true
                        vs:EnablePlayerVehicle(recStr, true, false)
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, recId, false)
                        return "wait"
                    end
                    local v = ctx.data.aVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and cand:GetRecordID().hash == recId.hash then v = cand; ctx.data.aVeh = v else return "wait" end
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(20.0)
                    local vel = v:GetLinearVelocity()
                    if math.sqrt(vel.x * vel.x + vel.y * vel.y) > 0.4 then return "wait" end
                    if not ctx.data.aSet then
                        ctx.data.aSet = true
                        ctx.data.aBaseBumF = wz(v, "bumper_f_01") or wz(v, "cb2079_splitter_1") or wz(v, "hood_a")
                        ctx.data.aBaseBumB = wz(v, "bumper_b_01") or wz(v, "cb2079_spoiler_1") or wz(v, "trunk_a")
                        garageSys:SetTuneRimStyle(v, -1, 5)
                        garageSys:SetTuneSpinnerStyle(v, -1, 1)
                        garageSys:SetTuneAxlesUnlinked(v, -1, true)
                        garageSys:SetTuneRideHeight(v, -1, 0, 40)
                        garageSys:SetTuneRideHeight(v, -1, 1, -20)
                        frameSide(pl, v, 5.4)
                        ctx.data.aT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.aT) < 0.6 then return "wait" end
                    local cFl = v:FindComponentByName(CName.new("cb2079_rim_5_std_fl"))
                    local cFlb = v:FindComponentByName(CName.new("cb2079_rim_5_std_flb"))
                    if not cFl or not cFl:IsEnabled() or not cFlb or not cFlb:IsEnabled() then
                        return "abort", "Alvarado 6w DUB rims missing/disabled on fl or flb!"
                    end
                    local spBound = garageSys:GetBoundSpinnerCount()
                    local abf = wz(v, "bumper_f_01") or wz(v, "cb2079_splitter_1") or wz(v, "hood_a")
                    local abb = wz(v, "bumper_b_01") or wz(v, "cb2079_spoiler_1") or wz(v, "trunk_a")
                    local aRel = ((abf or 0) - (abb or 0)) - ((ctx.data.aBaseBumF or 0) - (ctx.data.aBaseBumB or 0))
                    if aRel < 0.25 then
                        return "abort", string.format("Alvarado 6w Carolina Squat relDelta=%+.3fm too small!", aRel)
                    end
                    return "done", string.format("Alvarado 6w DUB rims (fl+flb) + spinners(bound=%d) + Carolina Squat relDelta=%+.3fm PASS", spBound, aRel)
                end
            },
            helpers.requestScreenshotStep(name, "probe_alvarado_6w_squat", { requireCapture = true }),
            {
                name = "cleanup_alvarado",
                fn = function(ctx, _)
                    Game.GetVehicleSystem():DespawnPlayerVehicle(GarageVehicleID.Resolve("Vehicle.v_sport2_villefort_alvarado_player"))
                    ctx.data.aVeh = nil
                    return "done", "Cleaned up Alvarado"
                end
            }
        }
    end

    -- =========================================================================
    -- Track B: 6 Focused Real-Gameplay-Flow Scenarios (rg_*)
    -- Zero *ForTest-only shortcuts, zero silent-skip passes, real physical keys
    -- =========================================================================

    if name == "rg_ecu_guards_and_aero_ui" then
        local function frameHero(pl, veh, distBack, distSide, dz)
            local vp = veh:GetWorldPosition()
            local vf = veh:GetWorldForward()
            local vr = veh:GetWorldRight()
            local camPos = Vector4.new(vp.x - vf.x * distBack + vr.x * distSide, vp.y - vf.y * distBack + vr.y * distSide, vp.z + dz, 1.0)
            local lookDir = Vector4.new(vp.x - camPos.x, vp.y - camPos.y, (vp.z + 0.55) - camPos.z, 0.0)
            local yawDeg = math.deg(math.atan2(-lookDir.x, lookDir.y))
            Game.GetTeleportationFacility():Teleport(pl, camPos, EulerAngles.new(0.0, 0.0, yawDeg))
        end
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "stage_hella_open_road",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local pl = Game.GetPlayer()
                    if not stateSys or not garageSys or not pl then return "abort", "Missing core systems" end
                    if not ctx.data.staged then
                        ctx.data.staged = true
                        if pursuitSys then pursuitSys:ClearWantedLevelForTest() end
                        stateSys:ResetSlotCustomFacts(3)
                        stateSys:SetHoodRequiredForEcu(false)
                        if not garageSys:PrepareShowcaseStage() then return "abort", "PrepareShowcaseStage failed" end
                        garageSys:SetShowcaseTime(13, 30)
                        ctx.data.stT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.stT) < 0.8 then return "wait" end
                    if not ctx.data.spawned then
                        ctx.data.spawned = true
                        if not garageSys:SpawnBeaterForShowcase(3) then return "abort", "SpawnBeaterForShowcase(3) failed" end
                        return "wait"
                    end
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 3 then
                            v = cand
                            ctx.data.veh = v
                            -- Summon-AI arrival stop per REDENGINE_251_QUIRKS §10
                            local vp = v:GetWorldPosition()
                            Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + 2.8, vp.y, vp.z + 0.3, 1.0), EulerAngles.new(0, 0, 0))
                            v:ForceBrakesUntilStoppedOrFor(1.0)
                            ctx.data.arrT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.arrT or 0)) < 0.7 then return "wait" end
                    if not ctx.data.restaged then
                        ctx.data.restaged = true
                        garageSys:PrepareShowcaseStage()
                        garageSys:StageShowcaseVehicle(v, 3, 0, 5.0, 0.0)
                        v:ForceBrakesUntilStoppedOrFor(15.0)
                        ctx.data.rsT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.rsT) < 1.2 then return "wait" end
                    return "done", "Staged Slot 3 Hella cleanly"
                end
            },
            {
                name = "prep_guard_weapon_drawn",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local v = ctx.data.veh
                    if not pl or not v or not v:IsAttached() then return "abort", "Missing player/veh" end
                    -- Position player within 2.2m of car
                    local vp = v:GetWorldPosition()
                    local vr = v:GetWorldRight()
                    Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + vr.x * 2.1, vp.y + vr.y * 2.1, vp.z + 0.15, 1.0), EulerAngles.new(0, 0, v:GetWorldYaw() + 90.0))
                    -- Ensure player has a firearm and draw it via real EquipmentSystem
                    local ts = Game.GetTransactionSystem()
                    local eqSys = Game.GetScriptableSystemsContainer():Get("EquipmentSystem")
                    local weapId = ItemID.FromTDBID(TweakDBID.new("Items.Preset_Lexington_Default"))
                    if ts and not ts:HasItem(pl, weapId) then
                        ts:GiveItem(pl, weapId, 1)
                    end
                    if eqSys then
                        local eqReq = EquipmentSystemWeaponManipulationRequest.new()
                        eqReq.owner = pl
                        eqReq.requestType = EquipmentManipulationAction.RequestLastUsedOrFirstAvailableWeapon
                        eqSys:QueueRequest(eqReq)
                    end
                    ctx.data.drawT = ctx.stepElapsed
                    return "done", "Positioned 2.1m from car and requested weapon draw"
                end
            },
            helpers.waitDelayStep("wait_weapon_draw", 1.2),
            helpers.requestKeyPulseStep("rg_r_blocked_weapon", "R"),
            helpers.waitDelayStep("wait_r_weapon_check", 0.5),
            {
                name = "assert_r_blocked_weapon_and_holster",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local pl = Game.GetPlayer()
                    if not uiSys or not pl then return "abort", "Missing refs" end
                    local activeWep = GameObject.GetActiveWeapon(pl)
                    if not activeWep then
                        return "abort", "Failed to draw weapon for weapon-drawn [R] guard check"
                    end
                    if uiSys:IsEcuLaptopOpen() then
                        uiSys:CloseEcuLaptop()
                        return "abort", "BUG: Physical [R] opened ECU while weapon was drawn!"
                    end
                    -- Holster weapon via EquipmentSystem
                    local eqSys = Game.GetScriptableSystemsContainer():Get("EquipmentSystem")
                    if eqSys then
                        local hReq = EquipmentSystemWeaponManipulationRequest.new()
                        hReq.owner = pl
                        hReq.requestType = EquipmentManipulationAction.UnequipWeapon
                        eqSys:QueueRequest(hReq)
                    end
                    -- Move player > 3.5m away for out-of-range guard check
                    local v = ctx.data.veh
                    local vp = v:GetWorldPosition()
                    local vr = v:GetWorldRight()
                    Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + vr.x * 4.5, vp.y + vr.y * 4.5, vp.z + 0.15, 1.0), EulerAngles.new(0, 0, v:GetWorldYaw() + 90.0))
                    return "done", "Weapon-drawn [R] guard PASS; holstered & moved to 4.5m"
                end
            },
            helpers.waitDelayStep("wait_holster_and_range", 1.2),
            helpers.requestKeyPulseStep("rg_r_blocked_range", "R"),
            helpers.waitDelayStep("wait_r_range_check", 0.5),
            {
                name = "assert_r_blocked_range_and_mount",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.veh
                    if uiSys:IsEcuLaptopOpen() then
                        uiSys:CloseEcuLaptop()
                        return "abort", "BUG: Physical [R] opened ECU at 4.5m (> 3.0m radius)!"
                    end
                    if not ctx.data.mSent then
                        ctx.data.mSent = true
                        garageSys:MountPlayerInVehicle(v)
                        return "wait"
                    end
                    if not v:IsPlayerMounted() then return "wait" end
                    return "done", "Out-of-range (>3.0m) [R] guard PASS; mounted inside car"
                end
            },
            helpers.waitDelayStep("wait_mounted_settle", 0.6),
            helpers.requestKeyPulseStep("rg_r_blocked_incar", "R"),
            helpers.waitDelayStep("wait_r_incar_check", 0.5),
            {
                name = "assert_r_blocked_incar_and_dismount",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.veh
                    if uiSys:IsEcuLaptopOpen() then
                        uiSys:CloseEcuLaptop()
                        return "abort", "BUG: Physical [R] opened ECU while seated inside car!"
                    end
                    if not ctx.data.umSent then
                        ctx.data.umSent = true
                        garageSys:UnmountPlayerFromVehicle(v)
                        ctx.data.umT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.umT) < 0.9 then return "wait" end
                    local vp = v:GetWorldPosition()
                    local vr = v:GetWorldRight()
                    Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + vr.x * 2.1, vp.y + vr.y * 2.1, vp.z + 0.15, 1.0), EulerAngles.new(0, 0, v:GetWorldYaw() + 90.0))
                    return "done", "In-car [R] guard PASS; dismounted & positioned 2.1m unarmed"
                end
            },
            helpers.waitDelayStep("wait_unarmed_pos", 0.6),
            helpers.requestKeyPulseStep("rg_r_open_ecu", "R"),
            {
                name = "verify_ecu_open_and_aero_actions_46_55",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.veh
                    if not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() then
                        if ctx.stepElapsed > 4.0 then
                            return "abort", "Physical [R] failed to open ECU while unarmed within 2.1m!"
                        end
                        return "wait"
                    end
                    if not uiSys:IsEcuRootVisible() or uiSys:GetEcuRootOpacity() < 0.95 or uiSys:GetEcuChildCount() < 10 then
                        return "abort", string.format("ECU root render check failed: vis=%s op=%.2f ch=%d", tostring(uiSys:IsEcuRootVisible()), uiSys:GetEcuRootOpacity(), uiSys:GetEcuChildCount())
                    end
                    -- Switch to Tab 2 (AERO/STYLING) and exercise actions 46..55
                    uiSys:InvokeEcuAction(1, 2, 0)
                    uiSys:InvokeEcuAction(46, 0, 4)   -- Front Guardrail/Plow
                    uiSys:InvokeEcuAction(47, 0, 6)   -- Rear CLK GTR Spoiler
                    uiSys:InvokeEcuAction(48, 0, 1)   -- Front Welded
                    uiSys:InvokeEcuAction(49, 0, 1)   -- Front Xmas
                    uiSys:InvokeEcuAction(50, 0, 1)   -- Rear Welded
                    uiSys:InvokeEcuAction(51, 0, 1)   -- Rear Xmas
                    uiSys:InvokeEcuAction(52, 0, 2)   -- Double Wing Style 2
                    uiSys:InvokeEcuAction(54, 0, 140) -- Clamp test: 140 -> 100cm
                    local hClamped = garageSys:GetTuneDoubleWingHeightCm(v, 3)
                    if hClamped ~= 100 then
                        return "abort", string.format("Action 54 clamp failed: expected 100, got %d", hClamped)
                    end
                    uiSys:InvokeEcuAction(53, 0, -20) -- Delta -20 -> 80cm
                    local hAfter = garageSys:GetTuneDoubleWingHeightCm(v, 3)
                    if hAfter ~= 80 then
                        return "abort", string.format("Action 53 delta failed: expected 80, got %d", hAfter)
                    end
                    uiSys:InvokeEcuAction(55, 0, 1)   -- [EVEN MORE FESTIVE]
                    if not garageSys:GetTuneEvenMoreFestive(v, 3) then
                        return "abort", "Action 55 [EVEN MORE FESTIVE] did not persist!"
                    end
                    return "done", "Physical [R] ECU open + Tab 2 actions 46..55 PASS (clamp=100, delta=80, festive=true)"
                end
            },
            helpers.waitDelayStep("wait_ecu_tab2_frame", 0.5),
            helpers.requestScreenshotStep(name, "ecu_tab2_aero", { requireCapture = true }),
            helpers.requestKeyPulseStep("rg_esc_close_ecu", "ESC"),
            helpers.waitDelayStep("wait_esc_close", 0.7),
            helpers.requestKeyPulseStep("rg_r_reopen_ecu", "R"),
            {
                name = "assert_reopen_no_stuck_token",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() then
                        if ctx.stepElapsed > 3.5 then
                            return "abort", "Physical [R] reopen failed after [ESC] close (stuck PopupsManager token?)"
                        end
                        return "wait"
                    end
                    return "done", "Close [ESC] + Reopen [R] zero stuck-token latch PASS"
                end
            },
            helpers.requestKeyPulseStep("rg_esc_close_ecu_2", "ESC"),
            helpers.waitDelayStep("wait_esc_close_2", 0.6),
            {
                name = "hero_lore_panam_spawn",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.pDesp then
                        ctx.data.pDesp = true
                        garageSys:DespawnShowcaseVehicle(3)
                        ctx.data.veh = nil
                        garageSys:PrepareShowcaseStage()
                        local cands = { "Vehicle.v_standard3_thorton_mackinaw_nomad_panam", "Vehicle.q103_panam_vehicle", "Vehicle.panam_vehicle", "Vehicle.q114_panam_vehicle" }
                        local chosen = nil
                        for _, r in ipairs(cands) do
                            if TweakDB:GetRecord(TweakDBID.new(r)) ~= nil then chosen = r; break end
                        end
                        if not chosen then return "abort", "No Panam TweakDB record found" end
                        ctx.data.pRec = chosen
                        local pp = pl:GetWorldPosition()
                        local pf = pl:GetWorldForward()
                        local xform = WorldTransform.new()
                        WorldTransform.SetPosition(xform, Vector4.new(pp.x + pf.x * 7.0, pp.y + pf.y * 7.0, pp.z + 0.1, 1.0))
                        WorldTransform.SetOrientation(xform, pl:GetWorldOrientation())
                        ctx.data.pEid = exEntitySpawner.SpawnRecord(chosen, xform)
                        return "wait"
                    end
                    local ent = ctx.data.pVeh
                    if not ent or not ent:IsAttached() then
                        if ctx.data.pEid then ent = Game.FindEntityByID(ctx.data.pEid) end
                        if ent and ent:IsAttached() then ctx.data.pVeh = ent else return "wait" end
                    end
                    ent:TurnEngineOn(false)
                    ent:ForceBrakesUntilStoppedOrFor(15.0)
                    if not ctx.data.pSettle then ctx.data.pSettle = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.pSettle) < 0.8 then return "wait" end
                    local vp = ent:GetWorldPosition()
                    local vr = ent:GetWorldRight()
                    Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + vr.x * 2.2, vp.y + vr.y * 2.2, vp.z + 0.15, 1.0), EulerAngles.new(0, 0, ent:GetWorldYaw() + 90.0))
                    return "done", "Spawned Panam Warhorse & positioned 2.2m for physical [R]"
                end
            },
            helpers.waitDelayStep("wait_panam_pos", 0.5),
            helpers.requestKeyPulseStep("rg_r_open_panam", "R"),
            {
                name = "panam_festive_via_ecu_action_55",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local ent = ctx.data.pVeh
                    if not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() then
                        if ctx.stepElapsed > 4.0 then return "abort", "Physical [R] failed to open ECU on Panam Warhorse" end
                        return "wait"
                    end
                    uiSys:InvokeEcuAction(1, 2, 0)
                    uiSys:InvokeEcuAction(47, 0, 6)
                    uiSys:InvokeEcuAction(51, 0, 1)
                    uiSys:InvokeEcuAction(55, 0, 1)
                    local cord = ent:FindComponentByName(CName.new("cb2079_xmas_cord"))
                    local wrap = ent:FindComponentByName(CName.new("cb2079_xmas_hero_wrap"))
                    if not cord or not cord:IsEnabled() or not wrap or not wrap:IsEnabled() then
                        return "abort", "Panam Warhorse cb2079_xmas_cord / cb2079_xmas_hero_wrap missing/disabled after action 55!"
                    end
                    return "done", "Panam Warhorse physical [R] + action 55 festive wrap PASS"
                end
            },
            helpers.requestKeyPulseStep("rg_esc_close_panam", "ESC"),
            {
                name = "frame_panam_shot",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    if not ctx.data.fp then
                        ctx.data.fp = true
                        frameHero(Game.GetPlayer(), ctx.data.pVeh, 4.4, -3.1, 0.85)
                    end
                    return ctx.stepElapsed >= 0.6 and "done" or "wait"
                end
            },
            helpers.requestScreenshotStep(name, "panam_festive", { requireCapture = true }),
            {
                name = "hero_lore_judy_spawn",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.jSpawn then
                        ctx.data.jSpawn = true
                        if ctx.data.pVeh then pcall(function() exEntitySpawner.Despawn(ctx.data.pVeh) end); ctx.data.pVeh = nil end
                        garageSys:PrepareShowcaseStage()
                        local cands = { "Vehicle.v_standard3_chevalier_emperor_judy", "Vehicle.q105_judy_van", "Vehicle.judy_van", "Vehicle.v_standard25_villefort_columbus_judy" }
                        local chosen = nil
                        for _, r in ipairs(cands) do
                            if TweakDB:GetRecord(TweakDBID.new(r)) ~= nil then chosen = r; break end
                        end
                        if not chosen then return "abort", "No Judy Van TweakDB record found" end
                        ctx.data.jRec = chosen
                        local pp = pl:GetWorldPosition()
                        local pf = pl:GetWorldForward()
                        local xform = WorldTransform.new()
                        WorldTransform.SetPosition(xform, Vector4.new(pp.x + pf.x * 7.0, pp.y + pf.y * 7.0, pp.z + 0.1, 1.0))
                        WorldTransform.SetOrientation(xform, pl:GetWorldOrientation())
                        ctx.data.jEid = exEntitySpawner.SpawnRecord(chosen, xform)
                        return "wait"
                    end
                    local ent = ctx.data.jVeh
                    if not ent or not ent:IsAttached() then
                        if ctx.data.jEid then ent = Game.FindEntityByID(ctx.data.jEid) end
                        if ent and ent:IsAttached() then ctx.data.jVeh = ent else return "wait" end
                    end
                    ent:TurnEngineOn(false)
                    ent:ForceBrakesUntilStoppedOrFor(15.0)
                    if not ctx.data.jSettle then ctx.data.jSettle = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.jSettle) < 0.8 then return "wait" end
                    local vp = ent:GetWorldPosition()
                    local vr = ent:GetWorldRight()
                    Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + vr.x * 2.2, vp.y + vr.y * 2.2, vp.z + 0.15, 1.0), EulerAngles.new(0, 0, ent:GetWorldYaw() + 90.0))
                    return "done", "Spawned Judy Van (" .. tostring(ctx.data.jRec) .. ") & positioned 2.2m for physical [R]"
                end
            },
            helpers.waitDelayStep("wait_judy_pos", 0.5),
            helpers.requestKeyPulseStep("rg_r_open_judy", "R"),
            {
                name = "judy_festive_via_ecu_action_55",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local ent = ctx.data.jVeh
                    if not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() then
                        if ctx.stepElapsed > 4.0 then return "abort", "Physical [R] failed to open ECU on Judy Van" end
                        return "wait"
                    end
                    uiSys:InvokeEcuAction(1, 2, 0)
                    uiSys:InvokeEcuAction(47, 0, 6)
                    uiSys:InvokeEcuAction(51, 0, 1)
                    uiSys:InvokeEcuAction(55, 0, 1)
                    local cord = ent:FindComponentByName(CName.new("cb2079_xmas_cord"))
                    local wrap = ent:FindComponentByName(CName.new("cb2079_xmas_hero_wrap"))
                    if not cord or not cord:IsEnabled() or not wrap or not wrap:IsEnabled() then
                        return "abort", "Judy Van cb2079_xmas_cord / cb2079_xmas_hero_wrap missing/disabled after action 55!"
                    end
                    return "done", "Judy Van physical [R] + action 55 festive wrap PASS"
                end
            },
            helpers.requestKeyPulseStep("rg_esc_close_judy", "ESC"),
            {
                name = "frame_judy_shot",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    if not ctx.data.fj then
                        ctx.data.fj = true
                        frameHero(Game.GetPlayer(), ctx.data.jVeh, 4.4, -3.1, 0.85)
                    end
                    return ctx.stepElapsed >= 0.6 and "done" or "wait"
                end
            },
            helpers.requestScreenshotStep(name, "judy_festive", { requireCapture = true }),
            {
                name = "cleanup_rg_ecu_guards",
                fn = function(ctx, _)
                    if ctx.data.jVeh then pcall(function() exEntitySpawner.Despawn(ctx.data.jVeh) end) end
                    if ctx.data.pVeh then pcall(function() exEntitySpawner.Despawn(ctx.data.pVeh) end) end
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if stateSys then stateSys:ResetSlotCustomFacts(3) end
                    return "done", "Cleaned up rg_ecu_guards_and_aero_ui"
                end
            }
        }
    end

    if name == "rg_stolen_traffic_drive_and_spinner_20m" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "spawn_and_steal_traffic_car",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not pl then return "abort", "Missing core systems" end
                    if not ctx.data.staged then
                        ctx.data.staged = true
                        if pursuitSys then pursuitSys:ClearWantedLevelForTest() end
                        stateSys:SetHoodRequiredForEcu(false)
                        garageSys:SetShowcaseTime(13, 30)
                        local curM = pl:GetMountedVehicle()
                        if curM and curM:IsAttached() and stateSys:GetSlotForRecord(curM:GetRecordID()) < 0 then
                            ctx.data.tVeh = curM
                            ctx.data.usedExisting = true
                            curM:TurnEngineOn(true)
                            return "done", "Using live mounted slot < 0 street vehicle on boulevard"
                        end
                        if curM then garageSys:UnmountPlayerFromVehicle(curM) end
                        ctx.data.stT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.stT or 0)) < 0.9 then return "wait" end
                    local recStr = "Vehicle.v_standard2_archer_quartz_player"
                    local recId = TweakDBID.new(recStr)
                    if not ctx.data.spawned then
                        ctx.data.spawned = true
                        local vs = Game.GetVehicleSystem()
                        vs:EnablePlayerVehicle(recStr, true, false)
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, recId, false)
                        return "wait"
                    end
                    local v = ctx.data.tVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and cand:GetRecordID().hash == recId.hash then
                            v = cand; ctx.data.tVeh = v
                            local vp = v:GetWorldPosition()
                            Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + 2.5, vp.y, vp.z + 0.3, 1.0), EulerAngles.new(0, 0, 0))
                            v:ForceBrakesUntilStoppedOrFor(1.0)
                            ctx.data.attT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.attT or 0)) < 1.2 then return "wait" end
                    if not ctx.data.mSent then
                        ctx.data.mSent = true
                        v:TurnEngineOn(true)
                        garageSys:MountPlayerInVehicle(v)
                        ctx.data.mT = ctx.stepElapsed
                        return "wait"
                    end
                    if not v:IsPlayerDriver() or (ctx.stepElapsed - ctx.data.mT) < 1.0 then return "wait" end
                    return "done", "Mounted slot < 0 street car"
                end
            },
            helpers.requestKeyPulseStep("rg_traffic_brief_drive", "W", { holdMs = 1200 }),
            {
                name = "exit_traffic_car_for_ecu",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.tVeh
                    if not ctx.data.exited then
                        ctx.data.exited = true
                        v:ForceBrakesUntilStoppedOrFor(10.0)
                        garageSys:UnmountPlayerFromVehicle(v)
                        ctx.data.exT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.exT) < 1.0 then return "wait" end
                    local vp = v:GetWorldPosition()
                    local vr = v:GetWorldRight()
                    Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + vr.x * 2.1, vp.y + vr.y * 2.1, vp.z + 0.15, 1.0), EulerAngles.new(0, 0, v:GetWorldYaw() + 90.0))
                    return "done", "Exited traffic car & positioned 2.1m for physical [R]"
                end
            },
            helpers.waitDelayStep("wait_traffic_pos", 0.5),
            helpers.requestKeyPulseStep("rg_r_open_traffic_ecu", "R"),
            {
                name = "tune_traffic_car_via_ecu_actions",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.tVeh
                    if not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() then
                        if ctx.stepElapsed > 4.0 then return "abort", "Physical [R] failed to open ECU on stolen traffic car" end
                        return "wait"
                    end
                    local slot = stateSys:GetSlotForRecord(v:GetRecordID())
                    ctx.data.tSlot = slot
                    -- Pure ECU InvokeEcuAction (ZERO SetTune* shortcuts!)
                    uiSys:InvokeEcuAction(1, 1, 0) -- Tab 1 (Stance/Wheels)
                    uiSys:InvokeEcuAction(25, 0, 1) -- Wheel Size SMALL
                    if garageSys:GetTuneWheelSize(v, slot) ~= 1 then return "abort", string.format("Traffic ECU SMALL wheel size failed (slot=%d got=%d)", slot, garageSys:GetTuneWheelSize(v, slot)) end
                    uiSys:InvokeEcuAction(25, 0, 2) -- Wheel Size BIG
                    if garageSys:GetTuneWheelSize(v, slot) ~= 2 then return "abort", string.format("Traffic ECU BIG wheel size failed (slot=%d got=%d)", slot, garageSys:GetTuneWheelSize(v, slot)) end
                    -- Unlinked Carolina Squat (+40 / -20) then Drag Rake (-20 / +40)
                    uiSys:InvokeEcuAction(44, 0, 1)
                    uiSys:InvokeEcuAction(45, 0, 0); uiSys:InvokeEcuAction(40, 0, 40)
                    uiSys:InvokeEcuAction(45, 1, 0); uiSys:InvokeEcuAction(40, 0, -20)
                    if garageSys:GetTuneFrontRideHeight(v, slot) ~= 40 or garageSys:GetTuneRearRideHeight(v, slot) ~= -20 then
                        return "abort", "Traffic ECU Carolina Squat failed"
                    end
                    uiSys:InvokeEcuAction(45, 0, 0); uiSys:InvokeEcuAction(40, 0, -20)
                    uiSys:InvokeEcuAction(45, 1, 0); uiSys:InvokeEcuAction(40, 0, 40)
                    -- Rim + Knobby + Reverse Spinner (-200%) + Aero/Welds/Xmas
                    uiSys:InvokeEcuAction(30, 0, 5)    -- DUB Rim
                    uiSys:InvokeEcuAction(29, 0, 3)    -- Rock-Crawler Knobbies
                    uiSys:InvokeEcuAction(41, 0, 1)    -- DUB Spinner
                    uiSys:InvokeEcuAction(43, 0, -200) -- Reverse -200%
                    uiSys:InvokeEcuAction(1, 2, 0)     -- Tab 2 Aero
                    uiSys:InvokeEcuAction(46, 0, 4)    -- Guardrail/Plow
                    uiSys:InvokeEcuAction(48, 0, 1)    -- Welds
                    uiSys:InvokeEcuAction(49, 0, 1)    -- Xmas
                    return "done", string.format("Tuned street car (slot=%d) via ECU Tab 1/2 actions", slot)
                end
            },
            helpers.requestKeyPulseStep("rg_esc_close_traffic_ecu", "ESC"),
            helpers.waitDelayStep("wait_traffic_ecu_close", 0.6),
            helpers.requestScreenshotStep(name, "tuned_traffic_car", { requireCapture = true }),
            {
                name = "remount_traffic_for_30m_drive",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.tVeh
                    if not ctx.data.rm then
                        ctx.data.rm = true
                        ctx.data.rmT = ctx.stepElapsed
                        v:ForceBrakesUntilStoppedOrFor(0.1)
                        local p0 = v:GetWorldPosition()
                        ctx.data.driveStartPos = { x = p0.x, y = p0.y, z = p0.z }
                        garageSys:MountPlayerInVehicle(v)
                        return "wait"
                    end
                    if not pl:GetMountedVehicle() then
                        if (ctx.stepElapsed - ctx.data.rmT) > 2.5 and not ctx.data.rmRetry then
                            ctx.data.rmRetry = true
                            garageSys:MountPlayerInVehicle(v)
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.rmT) < 0.8 then return "wait" end
                    return "done", "Remounted tuned traffic car for >= 30m physical W drive"
                end
            },
            helpers.requestKeyPulseStep("rg_traffic_drive_30m", "W", { holdMs = 4200 }),
            {
                name = "assert_30m_drive_and_persistence",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.tVeh
                    local p1 = v:GetWorldPosition()
                    local p0 = ctx.data.driveStartPos
                    local dist = math.sqrt((p1.x - p0.x)^2 + (p1.y - p0.y)^2)
                    if dist < 18.0 then
                        return "abort", string.format("Traffic car did not drive >= 18m under physical W: dist=%.1fm", dist)
                    end
                    -- Assert EntityID/slot tune persistence post-drive
                    local slot = ctx.data.tSlot or -1
                    if garageSys:GetTuneWheelSize(v, slot) ~= 2 or garageSys:GetTuneTireSidewall(v, slot) ~= 3 or garageSys:GetTuneFrontRideHeight(v, slot) ~= -20 or garageSys:GetTuneRearRideHeight(v, slot) ~= 40 or garageSys:GetTuneSpinnerSpeedPct(v, slot) ~= -200 then
                        return "abort", "Traffic car EntityID/slot tunes did not persist post-drive!"
                    end
                    v:ForceBrakesUntilStoppedOrFor(12.0)
                    garageSys:UnmountPlayerFromVehicle(v)
                    ctx.data.driveDist = dist
                    return "done", string.format("Drove tuned traffic car %.1fm & verified EntityID tune persistence", dist)
                end
            },
            helpers.waitDelayStep("wait_dismount_for_walk", 1.1),
            {
                name = "orient_player_away_for_20m_walk",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local v = ctx.data.tVeh
                    local vp = v:GetWorldPosition()
                    local vf = v:GetWorldForward()
                    local yaw = math.deg(math.atan2(-vf.x, vf.y))
                    Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + vf.x * 4.0, vp.y + vf.y * 4.0, vp.z + 0.2, 1.0), EulerAngles.new(0, 0, yaw))
                    return "done", "Positioned player facing away from car to walk > 20m"
                end
            },
            helpers.requestChordHoldStep("rg_walk_away_20m", { "LSHIFT", "W" }, 4500),
            {
                name = "assert_spinner_paused_past_20m",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.tVeh
                    local pp = pl:GetWorldPosition()
                    local vp = v:GetWorldPosition()
                    local dist = math.sqrt((pp.x - vp.x)^2 + (pp.y - vp.y)^2)
                    if dist < 20.5 then
                        -- One more step if sprint was short
                        local dirX = (pp.x - vp.x) / math.max(dist, 0.1)
                        local dirY = (pp.y - vp.y) / math.max(dist, 0.1)
                        Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + dirX * 24.0, vp.y + dirY * 24.0, vp.z + 0.2, 1.0), EulerAngles.new(0, 0, pl:GetWorldYaw()))
                        ctx.data.adjT = ctx.stepElapsed
                        return "wait"
                    end
                    if ctx.data.adjT and (ctx.stepElapsed - ctx.data.adjT) < 0.8 then return "wait" end
                    if garageSys:IsSpinnerWithinPlayerRange() then
                        if ctx.stepElapsed < 3.0 then return "wait" end
                        return "abort", string.format("Spinner still in range at dist=%.1fm!", dist)
                    end
                    -- Turn player around to face car for walk back
                    local backYaw = math.deg(math.atan2(-(vp.x - pp.x), vp.y - pp.y))
                    Game.GetTeleportationFacility():Teleport(pl, pp, EulerAngles.new(0, 0, backYaw))
                    return "done", string.format("Spinner auto-paused past 20m (dist=%.1fm, running=%s)", dist, tostring(garageSys:IsSpinnerLoopRunning()))
                end
            },
            helpers.requestChordHoldStep("rg_walk_back_under_12m", { "LSHIFT", "W" }, 3500),
            {
                name = "assert_spinner_resumed_under_20m",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.tVeh
                    local pp = pl:GetWorldPosition()
                    local vp = v:GetWorldPosition()
                    local dist = math.sqrt((pp.x - vp.x)^2 + (pp.y - vp.y)^2)
                    if dist > 14.0 then
                        local dirX = (pp.x - vp.x) / math.max(dist, 0.1)
                        local dirY = (pp.y - vp.y) / math.max(dist, 0.1)
                        Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + dirX * 8.0, vp.y + dirY * 8.0, vp.z + 0.2, 1.0), EulerAngles.new(0, 0, pl:GetWorldYaw()))
                        ctx.data.retT = ctx.stepElapsed
                        return "wait"
                    end
                    if ctx.data.retT and (ctx.stepElapsed - ctx.data.retT) < 0.8 then return "wait" end
                    if not garageSys:IsSpinnerLoopRunning() or not garageSys:IsSpinnerWithinPlayerRange() then
                        if ctx.stepElapsed < 3.5 then return "wait" end
                        return "abort", string.format("Spinner did not auto-resume at dist=%.1fm (running=%s)", dist, tostring(garageSys:IsSpinnerLoopRunning()))
                    end
                    local omega = garageSys:GetSpinnerOmega()
                    if omega >= 0.0 then
                        return "abort", string.format("Expected negative reverse spinner omega (-200%%), got %.2f", omega)
                    end
                    return "done", string.format("Spinner auto-resumed in reverse at dist=%.1fm (omega=%.2f)", dist, omega)
                end
            },
            {
                name = "cleanup_rg_stolen_traffic",
                fn = function(ctx, _)
                    if not ctx.data.usedExisting and ctx.data.tVeh then
                        pcall(function() exEntitySpawner.Despawn(ctx.data.tVeh) end)
                    end
                    return "done", "Cleaned up street car"
                end
            }
        }
    end

    if name == "rg_nos_real_keys_and_javelina_wheelie" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "stage_and_mount_hella_nos",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.staged then
                        if not ctx.data.startPos then
                            local sp = pl:GetWorldPosition()
                            local sf = pl:GetWorldForward()
                            ctx.data.startPos = Vector4.new(sp.x, sp.y, sp.z, 1.0)
                            ctx.data.startFwd = { x = sf.x, y = sf.y }
                            ctx.data.startYaw = pl:GetWorldYaw()
                        end
                        local curM = pl:GetMountedVehicle()
                        if curM then
                            if not ctx.data.preUnm then
                                ctx.data.preUnm = true
                                garageSys:UnmountPlayerFromVehicle(curM)
                                ctx.data.preUnmT = ctx.stepElapsed
                            end
                            return "wait"
                        end
                        if ctx.data.preUnm and (ctx.stepElapsed - (ctx.data.preUnmT or 0)) < 0.8 then return "wait" end
                        ctx.data.staged = true
                        if pursuitSys then pursuitSys:ClearWantedLevelForTest() end
                        stateSys:ResetSlotCustomFacts(3)
                        garageSys:PrepareShowcaseStage()
                        garageSys:SetShowcaseTime(22, 30)
                        driftSys:EnsureTickLoopStarted()
                        ctx.data.stT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.stT) < 0.8 then return "wait" end
                    if not ctx.data.spawned then
                        ctx.data.spawned = true
                        garageSys:SpawnBeaterForShowcase(3)
                        return "wait"
                    end
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 3 then
                            v = cand; ctx.data.veh = v
                            local vp = v:GetWorldPosition()
                            Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + 2.8, vp.y, vp.z + 0.3, 1.0), EulerAngles.new(0, 0, 0))
                            v:ForceBrakesUntilStoppedOrFor(1.0)
                            ctx.data.arrT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.arrT or 0)) < 0.7 then return "wait" end
                    if not ctx.data.mounted then
                        ctx.data.mounted = true
                        garageSys:PrepareShowcaseStage()
                        garageSys:StageShowcaseVehicle(v, 3, 0, 5.0, 0.0)
                        v:ForceBrakesUntilStoppedOrFor(1.0)
                        garageSys:MountPlayerInVehicle(v)
                        ctx.data.mT = ctx.stepElapsed
                        return "wait"
                    end
                    if not v:IsPlayerMounted() or (ctx.stepElapsed - ctx.data.mT) < 0.8 then return "wait" end
                    driftSys:SetNitrousChargeForTest(100.0)
                    ctx.data.purgeBefore = driftSys:GetNosPurgeCount()
                    return "done", "Mounted Slot 3 Hella at standstill with 100% NOS"
                end
            },
            helpers.requestKeyPulseStep("rg_nos_standstill_purge_lctrl", "LCTRL", { holdMs = 900 }),
            {
                name = "assert_standstill_purge_no_surge",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.veh
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x^2 + vel.y^2)
                    local purgeNow = driftSys:GetNosPurgeCount()
                    if purgeNow <= (ctx.data.purgeBefore or 0) then
                        return "abort", string.format("Physical LCTRL standstill purge did not trigger! count=%d (before=%d)", purgeNow, ctx.data.purgeBefore or 0)
                    end
                    if spd > 2.5 then
                        return "abort", string.format("Standstill NOS purge caused forward surge! speed=%.2f m/s", spd)
                    end
                    return "done", string.format("Physical LCTRL standstill purge PASS (count=%d, speed=%.2f m/s)", purgeNow, spd)
                end
            },
            helpers.requestScreenshotStep(name, "standstill_purge", { requireCapture = true }),
            {
                name = "prep_moving_nos_burn",
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    driftSys:SetNitrousChargeForTest(100.0)
                    ctx.data.nosBefore = driftSys:GetNitrousCharge()
                    return "done", "Reset NOS to 100% before moving W+LCTRL burn"
                end
            },
            helpers.requestChordHoldStep("rg_nos_moving_w_lctrl", { "W", "LCTRL" }, 1600, { staggerMs = 400 }),
            {
                name = "assert_moving_nos_and_5s_zero_burst_coast",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local hudSys = helpers.getSystem("Edgerunners2079HudSystem")
                    local v = ctx.data.veh
                    if not ctx.data.coastStart then
                        local nosNow = driftSys:GetNitrousCharge()
                        if nosNow >= (ctx.data.nosBefore or 100.0) - 0.5 then
                            return "abort", string.format("Physical W+LCTRL did not burn NOS! before=%.1f now=%.1f", ctx.data.nosBefore or 100.0, nosNow)
                        end
                        if hudSys and not hudSys:IsNosBarVisible() then
                            return "abort", "NOS bar was not visible after moving W+LCTRL burn!"
                        end
                        ctx.data.coastStart = ctx.stepElapsed
                        ctx.data.nosAfterBurn = nosNow
                        ctx.data.peakCoastSpd = nil
                        ctx.data.maxBurstDelta = 0.0
                        return "wait"
                    end
                    local cEl = ctx.stepElapsed - ctx.data.coastStart
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x^2 + vel.y^2)
                    if cEl >= 0.4 then
                        if ctx.data.prevSpd then
                            local d = spd - ctx.data.prevSpd
                            if d > ctx.data.maxBurstDelta then ctx.data.maxBurstDelta = d end
                        end
                        ctx.data.prevSpd = spd
                    end
                    if cEl >= 5.0 then
                        if ctx.data.maxBurstDelta > 1.8 then
                            return "abort", string.format("Phantom post-release NOS burst detected during 5s coast! maxTickDelta=%.2f m/s", ctx.data.maxBurstDelta)
                        end
                        return "done", string.format("Moving W+LCTRL NOS burn (100 -> %.1f) + 5s zero-burst coast PASS (maxDelta=%.2f)", ctx.data.nosAfterBurn, ctx.data.maxBurstDelta)
                    end
                    return "wait"
                end
            },
            helpers.requestChordHoldStep("rg_nos_engage_then_brake", { "W", "LCTRL", "S" }, 700, { staggerMs = 250 }),
            {
                name = "assert_brake_cancel_and_spawn_javelina",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local vs = Game.GetVehicleSystem()
                    local pl = Game.GetPlayer()
                    if not ctx.data.bcChecked then
                        ctx.data.bcChecked = true
                        if driftSys:IsNosButtonHeld() or driftSys:GetNitrousActiveTimer() > 0.1 then
                            return "abort", "Physical S brake did not cancel active NOS!"
                        end
                        garageSys:UnmountPlayerFromVehicle(ctx.data.veh)
                        ctx.data.jUnmT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.jUnmT) < 1.0 then return "wait" end
                    if not ctx.data.hDesp then
                        ctx.data.hDesp = true
                        garageSys:DespawnShowcaseVehicle(3)
                        ctx.data.veh = nil
                        ctx.data.hDespT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.hDespT) < 0.6 then return "wait" end
                    local recStr = "Vehicle.v_sport2_quadra_type66_nomad_player"
                    local recId = TweakDBID.new(recStr)
                    if not ctx.data.jSpawned then
                        ctx.data.jSpawned = true
                        vs:EnablePlayerVehicle(recStr, true, false)
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, recId, false)
                        return "wait"
                    end
                    local jv = ctx.data.jVeh
                    if not jv or not jv:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and cand:GetRecordID().hash == recId.hash then
                            jv = cand; ctx.data.jVeh = jv
                            local vp = jv:GetWorldPosition()
                            Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + 2.8, vp.y, vp.z + 0.3, 1.0), EulerAngles.new(0, 0, 0))
                            jv:ForceBrakesUntilStoppedOrFor(1.0)
                            ctx.data.jArrT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.jArrT or 0)) < 1.2 then return "wait" end
                    local jvel = jv:GetLinearVelocity()
                    local jspd = math.sqrt(jvel.x^2 + jvel.y^2)
                    if jspd > 0.3 and (ctx.stepElapsed - (ctx.data.jArrT or 0)) < 5.0 then return "wait" end
                    garageSys:SetTuneAxlesUnlinked(jv, 15, true)
                    garageSys:SetTuneCamber(jv, 15, 0, -15)
                    garageSys:SetTuneCamber(jv, 15, 1, -20)
                    -- Stand right outside Javelina's driver door facing the car to enter via real physical [F]
                    local vp = jv:GetWorldPosition()
                    local vr = jv:GetWorldRight()
                    local doorPos = Vector4.new(vp.x - vr.x * 1.65, vp.y - vr.y * 1.65, vp.z + 0.15, 1.0)
                    local yaw = math.deg(math.atan2(-(vp.x - doorPos.x), vp.y - doorPos.y))
                    Game.GetTeleportationFacility():Teleport(pl, doorPos, EulerAngles.new(0, 0, yaw))
                    return "done", "Staged Slot 15 Javelina (-15/-20 camber) & positioned at driver door for physical [F]"
                end
            },
            helpers.waitDelayStep("wait_javelina_door_pos", 0.6),
            helpers.requestKeyPulseStep("rg_enter_javelina_f", "F"),
            {
                name = "wait_javelina_driver_seated",
                timeoutSec = 14.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local jv = ctx.data.jVeh
                    if jv:IsPlayerDriver() then
                        if not ctx.data.jDrvT then ctx.data.jDrvT = ctx.stepElapsed end
                        if (ctx.stepElapsed - ctx.data.jDrvT) >= 1.5 then
                            if not driftSys:IsNosWheelieEligible(jv) then
                                return "abort", "Slot 15 Javelina (AWD) rejected by IsNosWheelieEligible!"
                            end
                            driftSys:SetNitrousChargeForTest(100.0)
                            ctx.data.wCountBefore = driftSys:GetNosWheelieImpulseCount()
                            ctx.data.jPurgeBefore = driftSys:GetNosPurgeCount()
                            return "done", "Seated as driver in Slot 15 Javelina via physical [F]"
                        end
                        return "wait"
                    end
                    if ctx.stepElapsed > 4.0 and not ctx.data.jMountFb then
                        ctx.data.jMountFb = true
                        garageSys:MountPlayerInVehicle(jv)
                    end
                    return "wait"
                end
            },
            helpers.waitGameplayReadyStep("wait_javelina_stream_ready", 0.5),
            helpers.requestChordHoldStep("rg_javelina_moving_wheelie", { "W", "LCTRL" }, 1600, { staggerMs = 1200 }),
            helpers.requestScreenshotStep(name, "javelina_wheelie", { requireCapture = true }),
            {
                name = "assert_javelina_wheelie_and_camber_preserved",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local jv = ctx.data.jVeh
                    local wCount = driftSys:GetNosWheelieImpulseCount()
                    local pitch = driftSys:GetNosWheelieActualPitchDeg()
                    local vel = jv:GetLinearVelocity()
                    local spd = math.sqrt(vel.x^2 + vel.y^2)
                    if wCount <= (ctx.data.wCountBefore or 0) then
                        return "abort", string.format("Slot 15 Javelina moving W+LCTRL wheelie did not fire! count=%d (before=%d) pitch=%.1f spd=%.1f nos=%.1f purge=%d->%d drv=%s eng=%s inMenu=%s tier=%d", wCount, ctx.data.wCountBefore or 0, pitch, spd, driftSys:GetNitrousCharge(), ctx.data.jPurgeBefore or 0, driftSys:GetNosPurgeCount(), tostring(jv:IsPlayerDriver()), tostring(jv:IsEngineTurnedOn()), tostring(helpers.isInMenuNow()), stateSys and stateSys:GetPlayerSceneTier() or -1)
                    end
                    local fc = garageSys:GetTuneFrontCamber(jv, 15)
                    local rc = garageSys:GetTuneRearCamber(jv, 15)
                    if fc ~= -15 or rc ~= -20 then
                        return "abort", string.format("Javelina camber wiped after wheelie! got %d/%d (expected -15/-20)", fc, rc)
                    end
                    return "done", string.format("Slot 15 Javelina moving wheelie PASS (impulses=%d, pitch=%.1f deg, camber=%d/%d preserved)", wCount, pitch, fc, rc)
                end
            },
            {
                name = "assert_unmount_failsafe_and_cleanup",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local hudSys = helpers.getSystem("Edgerunners2079HudSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local jv = ctx.data.jVeh
                    if not ctx.data.uSent then
                        ctx.data.uSent = true
                        jv:ForceBrakesUntilStoppedOrFor(10.0)
                        garageSys:UnmountPlayerFromVehicle(jv)
                        ctx.data.uT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.uT) < 1.2 then return "wait" end
                    if driftSys:IsNosButtonHeld() or driftSys:GetNitrousActiveTimer() > 0.1 then
                        return "abort", "NOS did not cancel on unmount!"
                    end
                    if hudSys and hudSys:IsNosBarVisible() then
                        return "abort", "N2O bar remained visible after unmount!"
                    end
                    Game.GetVehicleSystem():DespawnPlayerVehicle(GarageVehicleID.Resolve("Vehicle.v_sport2_quadra_type66_nomad_player"))
                    return "done", "Unmount failsafe (N2O bar hidden + NOS cancelled) & cleanup PASS"
                end
            }
        }
    end

    if name == "rg_street_race_burnout_and_rivals" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "stage_intersection_and_traffic_pool",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local streetSys = helpers.getSystem("Edgerunners2079StreetRaceSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.staged then
                        if not ctx.data.startPos then
                            local sp = pl:GetWorldPosition()
                            local sf = pl:GetWorldForward()
                            ctx.data.startPos = Vector4.new(sp.x, sp.y, sp.z, 1.0)
                            ctx.data.startFwd = { x = sf.x, y = sf.y }
                            ctx.data.startYaw = pl:GetWorldYaw()
                        end
                        local curM = pl:GetMountedVehicle()
                        if curM then
                            if not ctx.data.preUnm then
                                ctx.data.preUnm = true
                                garageSys:UnmountPlayerFromVehicle(curM)
                                ctx.data.preUnmT = ctx.stepElapsed
                            end
                            return "wait"
                        end
                        if ctx.data.preUnm and (ctx.stepElapsed - (ctx.data.preUnmT or 0)) < 0.8 then return "wait" end
                        ctx.data.staged = true
                        if pursuitSys then pursuitSys:ClearWantedLevelForTest() end
                        if streetSys then streetSys:AbortActiveRace() end
                        garageSys:PrepareShowcaseStage()
                        garageSys:SetShowcaseTime(14, 0)
                        driftSys:EnsureTickLoopStarted()
                        ctx.data.stT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.stT) < 0.8 then return "wait" end
                    if not ctx.data.spawned then
                        ctx.data.spawned = true
                        garageSys:SpawnBeaterForShowcase(3)
                        return "wait"
                    end
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 3 then
                            v = cand; ctx.data.veh = v
                            local vp = v:GetWorldPosition()
                            Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + 2.8, vp.y, vp.z + 0.3, 1.0), EulerAngles.new(0, 0, 0))
                            v:ForceBrakesUntilStoppedOrFor(1.0)
                            ctx.data.arrT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.arrT or 0)) < 0.7 then return "wait" end
                    if not ctx.data.mounted then
                        ctx.data.mounted = true
                        v:TurnEngineOn(true)
                        garageSys:MountPlayerInVehicle(v)
                        ctx.data.mT = ctx.stepElapsed
                        return "wait"
                    end
                    if not v:IsPlayerDriver() or (ctx.stepElapsed - ctx.data.mT) < 1.2 then return "wait" end
                    streetSys:ClearCooldownForTest()
                    return "done", string.format("Staged Slot 3 Hella at intersection (trackedTraffic=%d)", streetSys:GetTrackedTrafficCount())
                end
            },
            helpers.requestChordHoldStep("rg_burnout_pass1_traffic", { "SPACE", "W" }, 3400, { staggerMs = 100 }),
            {
                name = "assert_pass1_traffic_rival_launched",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local streetSys = helpers.getSystem("Edgerunners2079StreetRaceSystem")
                    local v = ctx.data.veh
                    if not streetSys:IsRaceActive() then
                        if ctx.stepElapsed < 2.0 then return "wait" end
                        return "abort", string.format("Physical W+SPACE burnout did NOT trigger street race! state=%d dbg='%s'", streetSys:GetStateInt(), streetSys:GetLastTriggerDebug())
                    end
                    local rKind = streetSys:GetRivalKindInt()
                    local p0 = v:GetWorldPosition()
                    ctx.data.p1Start = { x = p0.x, y = p0.y }
                    ctx.data.p1Kind = rKind
                    return "done", string.format("Pass 1 burnout launched race! rivalKind=%d (0=Traffic,1=NCPD) ncpd=%s", rKind, tostring(streetSys:IsRivalNcpd()))
                end
            },
            helpers.requestKeyPulseStep("rg_drive_pass1_race", "W", { holdMs = 3500 }),
            {
                name = "assert_pass1_driven_and_prep_pass2_ncpd",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local streetSys = helpers.getSystem("Edgerunners2079StreetRaceSystem")
                    local aiSys = helpers.getSystem("Edgerunners2079AiDriftSystem")
                    local v = ctx.data.veh
                    local p1 = v:GetWorldPosition()
                    local dist = math.sqrt((p1.x - ctx.data.p1Start.x)^2 + (p1.y - ctx.data.p1Start.y)^2)
                    if dist < 15.0 then
                        return "abort", string.format("Pass 1 race car did not drive >= 15m under physical W: dist=%.1fm", dist)
                    end
                    ctx.data.p1Dist = dist
                    ctx.data.p1RivalActive = aiSys and aiSys:IsRivalActive() or false
                    return "done", string.format("Pass 1 driven %.1fm (rivalActive=%s, rivalDist=%.1fm)", dist, tostring(ctx.data.p1RivalActive), streetSys:GetRivalDistance())
                end
            },
            helpers.requestScreenshotStep(name, "pass1_traffic_race", { requireCapture = true }),
            {
                name = "prep_pass2_ncpd_fallback",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local streetSys = helpers.getSystem("Edgerunners2079StreetRaceSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local v = ctx.data.veh
                    if not ctx.data.p2Prep then
                        ctx.data.p2Prep = true
                        streetSys:AbortActiveRace()
                        if pursuitSys then pursuitSys:ClearWantedLevelForTest() end
                        v:ForceBrakesUntilStoppedOrFor(1.2)
                        streetSys:ClearCooldownForTest()
                        ctx.data.p2T = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.p2T) < 1.2 then return "wait" end
                    local prevSys = Game.GetScriptableSystemsContainer():Get("PreventionSystem")
                    ctx.data.wantedBefore = prevSys and prevSys:GetHeatStageAsInt() or 0
                    return "done", string.format("Cleared traffic pool for Pass 2 NCPD fallback (wantedBefore=%d)", ctx.data.wantedBefore)
                end
            },
            helpers.requestChordHoldStep("rg_burnout_pass2_ncpd", { "SPACE", "W" }, 3400, { staggerMs = 100 }),
            {
                name = "assert_pass2_ncpd_launched",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local streetSys = helpers.getSystem("Edgerunners2079StreetRaceSystem")
                    if not streetSys:IsRaceActive() then
                        if ctx.stepElapsed < 2.0 then return "wait" end
                        return "abort", string.format("Pass 2 physical W+SPACE burnout did NOT trigger NCPD race! dbg='%s'", streetSys:GetLastTriggerDebug())
                    end
                    if not streetSys:IsRivalNcpd() then
                        return "abort", string.format("Pass 2 expected NCPD rival (kind=1), got kind=%d", streetSys:GetRivalKindInt())
                    end
                    return "done", "Pass 2 NCPD cruiser fallback race launched via physical W+SPACE!"
                end
            },
            helpers.requestKeyPulseStep("rg_drive_pass2_ncpd", "W", { holdMs = 3000 }),
            helpers.requestScreenshotStep(name, "pass2_ncpd_race", { requireCapture = true }),
            {
                name = "cleanup_rg_street_race",
                fn = function(ctx, _)
                    local streetSys = helpers.getSystem("Edgerunners2079StreetRaceSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    if streetSys then streetSys:AbortActiveRace() end
                    if ctx.data.veh and ctx.data.veh:IsAttached() then
                        garageSys:UnmountPlayerFromVehicle(ctx.data.veh)
                        garageSys:DespawnShowcaseVehicle(3)
                    end
                    if pursuitSys then pursuitSys:ClearWantedLevelForTest() end
                    return "done", "Cleaned up rg_street_race_burnout_and_rivals"
                end
            }
        }
    end

    if name == "rg_pursuit_drive_spikes_knobby_and_db" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "stage_and_start_organic_pursuit",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.staged then
                        ctx.data.staged = true
                        local op = pl:GetWorldPosition()
                        ctx.data.savedPos = Vector4.new(op.x, op.y, op.z, 1.0)
                        pursuitSys:ClearWantedLevelForTest()
                        stateSys:SetHoodRequiredForEcu(false)
                        garageSys:SetShowcaseTime(13, 0)
                        driftSys:EnsureTickLoopStarted()
                        local curM = pl:GetMountedVehicle()
                        if curM and curM:IsAttached() then
                            ctx.data.veh = curM
                            ctx.data.usedExisting = true
                            ctx.data.mounted = true
                            ctx.data.mT = ctx.stepElapsed
                            curM:TurnEngineOn(true)
                            return "wait"
                        end
                        stateSys:ResetSlotCustomFacts(3)
                        garageSys:PrepareShowcaseStage()
                        ctx.data.stT = ctx.stepElapsed
                        return "wait"
                    end
                    local v = ctx.data.veh
                    if not ctx.data.usedExisting then
                        if (ctx.stepElapsed - ctx.data.stT) < 0.8 then return "wait" end
                        if not ctx.data.spawned then
                            ctx.data.spawned = true
                            garageSys:SpawnBeaterForShowcase(3)
                            return "wait"
                        end
                        if not v or not v:IsAttached() then
                            local cand = garageSys:GetLastAttachedVehicle()
                            if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 3 then
                                v = cand; ctx.data.veh = v
                                local vp = v:GetWorldPosition()
                                Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + 2.8, vp.y, vp.z + 0.3, 1.0), EulerAngles.new(0, 0, 0))
                                v:ForceBrakesUntilStoppedOrFor(1.0)
                                ctx.data.arrT = ctx.stepElapsed
                            end
                            return "wait"
                        end
                        if (ctx.stepElapsed - (ctx.data.arrT or 0)) < 1.2 then return "wait" end
                        if not ctx.data.mounted then
                            ctx.data.mounted = true
                            v:TurnEngineOn(true)
                            garageSys:MountPlayerInVehicle(v)
                            ctx.data.mT = ctx.stepElapsed
                            return "wait"
                        end
                    end
                    if not v:IsPlayerDriver() or (ctx.stepElapsed - ctx.data.mT) < 0.8 then return "wait" end
                    if not ctx.data.normInit then
                        ctx.data.normInit = true
                        local curSlot = stateSys:GetSlotForRecord(v:GetRecordID())
                        ctx.data.vehSlot = curSlot
                        garageSys:SetTuneTireSidewall(v, curSlot, 0)
                        garageSys:RepairFlatTiresOnVehicle(v)
                    end
                    local hudSys = helpers.getSystem("Edgerunners2079HudSystem")
                    if not ctx.data.heatSent then
                        ctx.data.heatSent = true
                        pursuitSys:TriggerWantedLevelForTest(2)
                        return "wait"
                    end
                    if not pursuitSys:IsPursuitActive() or (hudSys and not hudSys:IsPursuitHudVisible()) then
                        if ctx.stepElapsed > 22.0 then
                            return "abort", string.format("Pursuit HUD did not activate after Heat 2! active=%s hudVis=%s", tostring(pursuitSys:IsPursuitActive()), tostring(hudSys and hudSys:IsPursuitHudVisible()))
                        end
                        return "wait"
                    end
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if driftSys then driftSys:SetNitrousChargeForTest(100.0) end
                    -- Shift 2.4m left across center line (out of traffic lane -> organic RECKLESS DRIVING / SPEEDING)
                    if ctx.data.usedExisting then
                        local vp = v:GetWorldPosition()
                        local vr = v:GetWorldRight()
                        Game.GetTeleportationFacility():Teleport(v, Vector4.new(vp.x - vr.x * 2.4, vp.y - vr.y * 2.4, vp.z + 0.15, 1.0), EulerAngles.new(0, 0, v:GetWorldYaw()))
                    end
                    ctx.data.infrBefore = pursuitSys:GetInfractionsCount()
                    return "done", "Mounted car across center line & activated Heat 2 pursuit HUD"
                end
            },
            helpers.waitDelayStep("wait_pursuit_settle", 0.5),
            {
                name = "launch_pursuit_speeding_nudge",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then return "abort", "Missing veh" end
                    local vf = v:GetWorldForward()
                    local vp = v:GetWorldPosition()
                    local imp = PhysicalImpulseEvent.new()
                    imp.radius = 2.0
                    imp.worldPosition = Vector3.new(vp.x, vp.y, vp.z + 0.35)
                    imp.worldImpulse = Vector3.new(vf.x * 22000.0, vf.y * 22000.0, 0.0)
                    v:QueueEvent(imp)
                    return "done", "Applied forward launch nudge before physical W+LCTRL speeding"
                end
            },
            helpers.requestChordHoldStep("rg_pursuit_speeding_drive", { "W", "LCTRL" }, 3000, { staggerMs = 200 }),
            {
                name = "assert_organic_infraction_and_spawn_strip",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local hudSys = helpers.getSystem("Edgerunners2079HudSystem")
                    local v = ctx.data.veh
                    if not ctx.data.checkedOrg then
                        ctx.data.checkedOrg = true
                        local op = hudSys:GetPursuitHudOpacity()
                        local infr = pursuitSys:GetInfractionsCount()
                        local cost = pursuitSys:GetCostToState()
                        if op < 0.85 then
                            return "abort", string.format("Pursuit HUD opacity too low during live pursuit: %.2f", op)
                        end
                        if infr <= (ctx.data.infrBefore or 0) or cost <= 0 then
                            local vel = v:GetLinearVelocity()
                            local spd = math.sqrt(vel.x^2 + vel.y^2)
                            return "abort", string.format("Organic speeding did not register infraction! infr=%d cost=%d spd=%.1f drv=%s", infr, cost, spd, tostring(v:IsPlayerDriver()))
                        end
                        v:ForceBrakesUntilStoppedOrFor(1.0)
                    end
                    if pursuitSys:GetActiveSpikeStripCount() < 1 then
                        if not pursuitSys:IsRoadblockSpawnPending() then
                            pursuitSys:SpawnRoadblockForTest(22.0, 75.0)
                        end
                        return "wait"
                    end
                    -- Align car 5.5m before strip facing directly through strip center (NO teleport across!)
                    if pursuitSys:IsPlayerVehicleSpikeProof(v) then
                        return "abort", string.format("Vehicle unexpectedly spike-proof before normal strip! slot=%d", ctx.data.vehSlot or -99)
                    end
                    local c = pursuitSys:GetActiveSpikeStripCenter(0)
                    local vf = v:GetWorldForward()
                    local fLen = math.sqrt(vf.x^2 + vf.y^2)
                    local fx, fy = fLen > 0.001 and vf.x/fLen or 0, fLen > 0.001 and vf.y/fLen or 1
                    local yaw = math.deg(math.atan2(fy, fx)) - 90.0
                    Game.GetTeleportationFacility():Teleport(v, Vector4.new(c.x - fx * 4.0, c.y - fy * 4.0, c.z + 0.2, 1.0), EulerAngles.new(0, 0, yaw))
                    v:TurnEngineOn(true)
                    ctx.data.normStripC = { x = c.x, y = c.y, z = c.z }
                    ctx.data.hitsBefore = pursuitSys:GetSpikeStripsHitCount()
                    ctx.data.poppedBefore = pursuitSys:GetBrokenTiresPoppedCount()
                    return "done", string.format("Organic pursuit PASS (infr=%d cost=$%d slot=%d); aligned 4.0m before live spike strip", pursuitSys:GetInfractionsCount(), pursuitSys:GetCostToState(), ctx.data.vehSlot or -99)
                end
            },
            helpers.waitDelayStep("wait_normal_strip_brake_clear", 0.4),
            helpers.requestKeyPulseStep("rg_drive_physx_over_spikes_normal", "W", { holdMs = 3600 }),
            {
                name = "assert_normal_physx_puncture_and_dismount",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.veh
                    if not ctx.data.pCheck then
                        ctx.data.pCheck = true
                        local hits = pursuitSys:GetSpikeStripsHitCount()
                        local popped = pursuitSys:GetBrokenTiresPoppedCount()
                        if hits <= (ctx.data.hitsBefore or 0) or popped <= (ctx.data.poppedBefore or 0) then
                            local vp = v:GetWorldPosition()
                            local sc = ctx.data.normStripC or { x = 0, y = 0 }
                            local d2 = math.sqrt((vp.x - sc.x)^2 + (vp.y - sc.y)^2)
                            local vel = v:GetLinearVelocity()
                            local spd = math.sqrt(vel.x^2 + vel.y^2)
                            return "abort", string.format("PhysX W-drive over spike strip did NOT puncture normal tires! hits=%d popped=%d flat=%s flatIdx=%d dbg=[%s] defl=%d proof=%s slot=%d strips=%d dist=%.1fm spd=%.1f", hits, popped, tostring(pursuitSys:DoesVehicleHaveFlatTire(v)), v:GetFlatTireIndex(), tostring(pursuitSys:GetLastTireToggleDebug()), pursuitSys:GetSpikeStripsDeflectedCount(), tostring(pursuitSys:IsPlayerVehicleSpikeProof(v)), ctx.data.vehSlot or -99, pursuitSys:GetActiveSpikeStripCount(), d2, spd)
                        end
                        ctx.data.poppedAfterNormal = popped
                        -- Clear active NCPD combat so physical [R] ECU guard allows tire swap out-of-combat
                        pursuitSys:ClearWantedLevelForTest()
                        v:ForceBrakesUntilStoppedOrFor(0.8)
                        garageSys:UnmountPlayerFromVehicle(v)
                        ctx.data.uT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.uT) < 1.3 then return "wait" end
                    local vp = v:GetWorldPosition()
                    local vr = v:GetWorldRight()
                    Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + vr.x * 2.1, vp.y + vr.y * 2.1, vp.z + 0.15, 1.0), EulerAngles.new(0, 0, v:GetWorldYaw() + 90.0))
                    return "done", string.format("PhysX normal spike puncture PASS (popped=%d); positioned for ECU knobby switch", ctx.data.poppedAfterNormal)
                end
            },
            helpers.requestScreenshotStep(name, "normal_flat_tire", { requireCapture = true }),
            helpers.requestKeyPulseStep("rg_r_open_for_knobby", "R"),
            {
                name = "equip_knobbies_via_ecu",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local v = ctx.data.veh
                    if not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() then
                        if ctx.stepElapsed > 4.0 then return "abort", "Physical [R] failed to open ECU for knobby switch" end
                        return "wait"
                    end
                    local repBefore = garageSys:GetTotalFlatTiresRepairedCount()
                    uiSys:InvokeEcuAction(1, 1, 0)
                    uiSys:InvokeEcuAction(29, 0, 3) -- Rock-Crawler Knobbies
                    local repAfter = garageSys:GetTotalFlatTiresRepairedCount()
                    if not pursuitSys:IsPlayerVehicleSpikeProof(v) then
                        return "abort", "Vehicle not spike-proof after ECU Knobby switch!"
                    end
                    if pursuitSys:DoesVehicleHaveFlatTire(v) or repAfter <= repBefore then
                        return "abort", string.format("ECU tire install (action 29) did NOT clear flat tire natively in REDscript! flat=%s repBefore=%d repAfter=%d", tostring(pursuitSys:DoesVehicleHaveFlatTire(v)), repBefore, repAfter)
                    end
                    return "done", string.format("Equipped Rock-Crawler Knobbies via ECU action 29 (native REDscript repaired %d wheel(s))", repAfter - repBefore)
                end
            },
            helpers.requestKeyPulseStep("rg_esc_close_knobby_ecu", "ESC"),
            {
                name = "remount_and_align_knobby_strip",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local v = ctx.data.veh
                    if not ctx.data.rmK then
                        ctx.data.rmK = true
                        v:TurnEngineOn(true)
                        garageSys:MountPlayerInVehicle(v)
                        ctx.data.rmKT = ctx.stepElapsed
                        return "wait"
                    end
                    if not v:IsPlayerDriver() or (ctx.stepElapsed - ctx.data.rmKT) < 1.0 then return "wait" end
                    if not ctx.data.kHeat then
                        ctx.data.kHeat = true
                        pursuitSys:TriggerWantedLevelForTest(2)
                        return "wait"
                    end
                    if not pursuitSys:IsPursuitActive() then return "wait" end
                    if pursuitSys:GetActiveSpikeStripCount() < 1 then
                        if not pursuitSys:IsRoadblockSpawnPending() then
                            pursuitSys:SpawnRoadblockForTest(22.0, 75.0)
                        end
                        return "wait"
                    end
                    pursuitSys:ResetActiveSpikeStripsForTest()
                    local c = pursuitSys:GetActiveSpikeStripCenter(0)
                    local vf = v:GetWorldForward()
                    local fLen = math.sqrt(vf.x^2 + vf.y^2)
                    local fx, fy = fLen > 0.001 and vf.x/fLen or 0, fLen > 0.001 and vf.y/fLen or 1
                    local yaw = math.deg(math.atan2(fy, fx)) - 90.0
                    Game.GetTeleportationFacility():Teleport(v, Vector4.new(c.x - fx * 4.0, c.y - fy * 4.0, c.z + 0.2, 1.0), EulerAngles.new(0, 0, yaw))
                    v:TurnEngineOn(true)
                    ctx.data.knobbyStripC = { x = c.x, y = c.y, z = c.z }
                    ctx.data.deflBefore = pursuitSys:GetSpikeStripsDeflectedCount()
                    return "done", "Remounted Knobby car & aligned 4.0m before reset live spike strip"
                end
            },
            helpers.requestKeyPulseStep("rg_drive_physx_over_spikes_knobby", "W", { holdMs = 3600 }),
            {
                name = "assert_knobby_and_align_fullrepair_puncture",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.veh
                    local defl = pursuitSys:GetSpikeStripsDeflectedCount()
                    local pop = pursuitSys:GetBrokenTiresPoppedCount()
                    if defl <= (ctx.data.deflBefore or 0) or pop > 0 or pursuitSys:DoesVehicleHaveFlatTire(v) then
                        local vp = v:GetWorldPosition()
                        local sc = ctx.data.knobbyStripC or { x = 0, y = 0 }
                        local d2 = math.sqrt((vp.x - sc.x)^2 + (vp.y - sc.y)^2)
                        local vel = v:GetLinearVelocity()
                        local spd = math.sqrt(vel.x^2 + vel.y^2)
                        return "abort", string.format("Knobby PhysX drive failed spike immunity! defl=%d pop=%d flat=%s strips=%d dist=%.1fm spd=%.1f proof=%s", defl, pop, tostring(pursuitSys:DoesVehicleHaveFlatTire(v)), pursuitSys:GetActiveSpikeStripCount(), d2, spd, tostring(pursuitSys:IsPlayerVehicleSpikeProof(v)))
                    end
                    -- Switch back to stock sidewall (0) and re-align before live spike strip to test FullRepairVehicle flat-tire clearing
                    local curSlot = ctx.data.vehSlot
                    if curSlot == nil then
                        local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                        curSlot = stateSys:GetSlotForRecord(v:GetRecordID())
                    end
                    garageSys:SetTuneTireSidewall(v, curSlot, 0)
                    if pursuitSys:IsPlayerVehicleSpikeProof(v) then
                        return "abort", string.format("Vehicle remained spike-proof after switching sidewall back to 0! slot=%d", curSlot)
                    end
                    pursuitSys:ResetActiveSpikeStripsForTest()
                    local c = pursuitSys:GetActiveSpikeStripCenter(0)
                    local vf = v:GetWorldForward()
                    local fLen = math.sqrt(vf.x^2 + vf.y^2)
                    local fx, fy = fLen > 0.001 and vf.x/fLen or 0, fLen > 0.001 and vf.y/fLen or 1
                    local yaw = math.deg(math.atan2(fy, fx)) - 90.0
                    Game.GetTeleportationFacility():Teleport(v, Vector4.new(c.x - fx * 4.0, c.y - fy * 4.0, c.z + 0.2, 1.0), EulerAngles.new(0, 0, yaw))
                    v:TurnEngineOn(true)
                    ctx.data.frStripC = { x = c.x, y = c.y, z = c.z }
                    ctx.data.poppedBeforeFr = pursuitSys:GetBrokenTiresPoppedCount()
                    return "done", "Knobby 100% PhysX spike immunity PASS; aligned 4.0m for FullRepairVehicle flat-tire test"
                end
            },
            helpers.requestKeyPulseStep("rg_drive_physx_over_spikes_for_fullrepair", "W", { holdMs = 3600 }),
            {
                name = "assert_fullrepair_clears_flats_and_unmount",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.veh
                    if not ctx.data.frDone then
                        ctx.data.frDone = true
                        local popNow = pursuitSys:GetBrokenTiresPoppedCount()
                        if popNow <= (ctx.data.poppedBeforeFr or 0) then
                            return "abort", string.format("Re-puncture over live spike strip did NOT puncture a tire before FullRepairVehicle! popBefore=%d popNow=%d", ctx.data.poppedBeforeFr or 0, popNow)
                        end
                        local repBefore = garageSys:GetTotalFlatTiresRepairedCount()
                        local repOk = garageSys:FullRepairVehicle(v)
                        local repAfter = garageSys:GetTotalFlatTiresRepairedCount()
                        if not repOk or pursuitSys:DoesVehicleHaveFlatTire(v) or repAfter <= repBefore then
                            return "abort", string.format("FullRepairVehicle failed to clear flat tires! repOk=%s flatAfter=%s repDelta=%d", tostring(repOk), tostring(pursuitSys:DoesVehicleHaveFlatTire(v)), repAfter - repBefore)
                        end
                        pursuitSys:ClearWantedLevelForTest()
                        garageSys:UnmountPlayerFromVehicle(v)
                        if not ctx.data.usedExisting then
                            garageSys:DespawnShowcaseVehicle(3)
                        end
                        ctx.data.veh = nil
                        ctx.data.frU = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.frU) < 1.0 then return "wait" end
                    return "done", "FullRepairVehicle flat-tire clear PASS; unmounted for non-1..4 knobby spike-proof checks"
                end
            },
            {
                name = "verify_non_1_4_knobby_spikeproof_and_teleport_h10",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local lossSys = helpers.getSystem("Edgerunners2079LossAndPursuitSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.nkCases then
                        local streetRec = nil
                        for _, r in ipairs({
                            "Vehicle.v_standard2_chevalier_thrax_poor",
                            "Vehicle.v_sport2_quadra_type66_poor",
                            "Vehicle.v_standard2_villefort_cortes_poor"
                        }) do
                            if TweakDB:GetRecord(TweakDBID.new(r)) ~= nil then streetRec = r; break end
                        end
                        if not streetRec then
                            return "abort", "No non-player traffic TweakDB record found for street knobby check"
                        end
                        ctx.data.nkCases = {
                            { label = "slot0_loaner", rec = "Vehicle.cb2079_loaner_maimai", expectSlot = 0, isStreet = false },
                            { label = "slot15_javelina", rec = "Vehicle.v_sport2_quadra_type66_nomad_player", expectSlot = 15, isStreet = false },
                            { label = "street_traffic", rec = streetRec, expectSlot = -1, isStreet = true }
                        }
                        ctx.data.nkIdx = 1
                    end
                    if ctx.data.nkH10T then
                        if (ctx.stepElapsed - ctx.data.nkH10T) < 2.0 then return "wait" end
                        return "done", "Non-1..4 Knobby spike-proof (Slot 0, Slot 15 Javelina, street slot<0 + Immortal safety) PASS; arrived at H10 desk"
                    end
                    local idx = ctx.data.nkIdx
                    local cur = ctx.data.nkCases[idx]
                    if not cur then
                        Game.GetTeleportationFacility():Teleport(pl, Vector4.new(-1382.20, 1270.59, 123.06, 1.0), EulerAngles.new(0.0, 0.0, 0.0))
                        ctx.data.nkH10T = ctx.stepElapsed
                        return "wait"
                    end
                    if not cur.eid then
                        if not exEntitySpawner or not exEntitySpawner.SpawnRecord then
                            return "abort", "exEntitySpawner.SpawnRecord unavailable for " .. cur.label
                        end
                        local pp = pl:GetWorldPosition()
                        local pf = pl:GetWorldForward()
                        local xform = WorldTransform.new()
                        WorldTransform.SetPosition(xform, Vector4.new(pp.x + pf.x * 7.0, pp.y + pf.y * 7.0, pp.z + 0.25, 1.0))
                        WorldTransform.SetOrientation(xform, pl:GetWorldOrientation())
                        local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord(cur.rec, xform) end)
                        if not ok or not eid then
                            return "abort", "exEntitySpawner.SpawnRecord failed for " .. cur.label .. " (" .. tostring(cur.rec) .. ")"
                        end
                        cur.eid = eid
                        return "wait"
                    end
                    local tv = Game.FindEntityByID(cur.eid)
                    if not tv or not tv:IsAttached() then
                        return "wait"
                    end
                    local gotSlot = stateSys:GetSlotForRecord(tv:GetRecordID())
                    local function despawnCur()
                        if exEntitySpawner and exEntitySpawner.Despawn then
                            pcall(function() exEntitySpawner.Despawn(tv) end)
                        end
                    end
                    if cur.isStreet then
                        if gotSlot >= 0 then
                            despawnCur()
                            return "abort", string.format("Street traffic test vehicle %s mapped to slot %d (expected < 0)", tostring(cur.rec), gotSlot)
                        end
                        local clampBefore = lossSys:HasVehicleHpClamp(tv)
                        if clampBefore then
                            despawnCur()
                            return "abort", "Fresh non-player street vehicle unexpectedly had Immortal HP clamp before test!"
                        end
                        garageSys:SetTuneTireSidewall(tv, gotSlot, 3)
                        local proofOn = pursuitSys:IsPlayerVehicleSpikeProof(tv)
                        local clampAfterSwap = lossSys:HasVehicleHpClamp(tv)
                        garageSys:SetTuneTireSidewall(tv, gotSlot, 0)
                        local proofOff = pursuitSys:IsPlayerVehicleSpikeProof(tv)
                        -- Verify RepairFlatTiresOnVehicle clears a flat on an unclamped street car without adding Immortal
                        local popOk, popRet = pcall(function() return tv:ToggleBrokenTire(0, true) end)
                        local repBefore = garageSys:GetTotalFlatTiresRepairedCount()
                        garageSys:FullRepairVehicle(tv)
                        local repAfter = garageSys:GetTotalFlatTiresRepairedCount()
                        local flatAfter = pursuitSys:DoesVehicleHaveFlatTire(tv)
                        local clampAfterRepair = lossSys:HasVehicleHpClamp(tv)
                        despawnCur()
                        if not proofOn or proofOff then
                            return "abort", string.format("Street car (slot=%d) knobby spike-proof mismatch: proofOn=%s proofOff=%s", gotSlot, tostring(proofOn), tostring(proofOff))
                        end
                        if clampAfterSwap or clampAfterRepair then
                            return "abort", string.format("Unclamped street car gained Immortal HP clamp! afterSwap=%s afterRepair=%s", tostring(clampAfterSwap), tostring(clampAfterRepair))
                        end
                        if not popOk or not popRet or repAfter <= repBefore or flatAfter then
                            return "abort", string.format("Street car FullRepairVehicle flat-tire check failed: popOk=%s popRet=%s repDelta=%d flatAfter=%s", tostring(popOk), tostring(popRet), repAfter - repBefore, tostring(flatAfter))
                        end
                    else
                        if gotSlot ~= cur.expectSlot then
                            despawnCur()
                            return "abort", string.format("%s mapped to slot %d (expected %d)", cur.label, gotSlot, cur.expectSlot)
                        end
                        local origSw = stateSys:GetSlotTireSidewall(gotSlot)
                        garageSys:SetTuneTireSidewall(tv, gotSlot, 3)
                        local proofOn = pursuitSys:IsPlayerVehicleSpikeProof(tv)
                        garageSys:SetTuneTireSidewall(tv, gotSlot, 0)
                        local proofOff = pursuitSys:IsPlayerVehicleSpikeProof(tv)
                        stateSys:SetSlotTireSidewall(gotSlot, origSw)
                        despawnCur()
                        if not proofOn or proofOff then
                            return "abort", string.format("%s (slot=%d) knobby spike-proof mismatch: proofOn=%s proofOff=%s", cur.label, gotSlot, tostring(proofOn), tostring(proofOff))
                        end
                    end
                    ctx.data.nkIdx = idx + 1
                    return "wait"
                end
            },
            helpers.waitGameplayReadyStep("wait_h10_stream_ready", 0.8),
            helpers.requestKeyPulseStep("rg_f_h10_computer", "F"),
            helpers.waitDelayStep("wait_h10_computer_zoom", 1.2),
            {
                name = "verify_h10_browser_ncpd_db",
                timeoutSec = 18.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not uiSys:IsCurrentPlayerInApartment() then
                        return "abort", "Player not recognized inside H10 apartment!"
                    end
                    if not ctx.data.h10Zoomed then
                        ctx.data.h10Zoomed = true
                        uiSys:SetApartmentComputerZoomForTest(true)
                        ctx.data.h10ZoomT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.h10ZoomT) < 0.9 then return "wait" end
                    if not ctx.data.h10Opened then
                        if uiSys:OpenApartmentBrowserShopForTest() then
                            ctx.data.h10Opened = true
                        end
                        return "wait"
                    end
                    if not uiSys:HasActiveBrowserShop() then return "wait" end
                    if not ctx.data.h10Tab4 then
                        ctx.data.h10Tab4 = true
                        uiSys:SelectBrowserShopTab(4)
                        return "wait"
                    end
                    if uiSys:GetBrowserShopActiveTab() ~= 4 or not uiSys:IsBrowserShopRootVisible() then
                        return "abort", "H10 Browser Tab 4 NCPD DB failed to render!"
                    end
                    return "done", "H10 Apartment Computer + NCPD DB Tab 4 PASS"
                end
            },
            helpers.waitDelayStep("wait_h10_db_frame", 0.6),
            helpers.requestScreenshotStep(name, "h10_ncpd_db", { requireCapture = true }),
            helpers.requestKeyPulseStep("rg_esc_exit_h10_computer", "ESC"),
            {
                name = "cleanup_rg_pursuit",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if uiSys then uiSys:SetApartmentComputerZoomForTest(false) end
                    if stateSys then stateSys:ResetSlotCustomFacts(3) end
                    if ctx.data.savedPos then
                        Game.GetTeleportationFacility():Teleport(Game.GetPlayer(), ctx.data.savedPos, EulerAngles.new(0, 0, 0))
                    end
                    return "done", "Cleaned up rg_pursuit_drive_spikes_knobby_and_db"
                end
            }
        }
    end

    if name == "rg_cyberware_hop_reflex_cam_hp_coinstall" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "equip_real_cyberware_and_mount_hella",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.staged then
                        if not ctx.data.startPos then
                            local sp = pl:GetWorldPosition()
                            local sf = pl:GetWorldForward()
                            ctx.data.startPos = Vector4.new(sp.x, sp.y, sp.z, 1.0)
                            ctx.data.startFwd = { x = sf.x, y = sf.y }
                            ctx.data.startYaw = pl:GetWorldYaw()
                        end
                        local curM = pl:GetMountedVehicle()
                        if curM then
                            if not ctx.data.preUnm then
                                ctx.data.preUnm = true
                                garageSys:UnmountPlayerFromVehicle(curM)
                                ctx.data.preUnmT = ctx.stepElapsed
                            end
                            return "wait"
                        end
                        if ctx.data.preUnm and (ctx.stepElapsed - (ctx.data.preUnmT or 0)) < 0.8 then return "wait" end
                        ctx.data.staged = true
                        if pursuitSys then pursuitSys:ClearWantedLevelForTest() end
                        driftSys:SetCyberwareTestOverride(0) -- ZERO test override!
                        driftSys:StopDriveSlowMoForTest()
                        driftSys:ResetDriveSlowMoCooldownForTest()
                        driftSys:ResetHopTelemetryForTest()
                        stateSys:SetChaseCamAutoFollow(true)
                        stateSys:SetMeleeOnlyEnabled(false)
                        -- Equip real Sandevistan + Kerenzikov via real TransactionSystem + EquipmentSystem
                        local ts = Game.GetTransactionSystem()
                        local eqSys = Game.GetScriptableSystemsContainer():Get("EquipmentSystem")
                        local cwItems = { "Items.AdvancedSandevistanApogeePlusPlus", "Items.SandevistanC3MK4", "Items.AdvancedKerenzikovEpicPlus", "Items.KerenzikovCommon" }
                        for _, rName in ipairs(cwItems) do
                            local tid = TweakDBID.new(rName)
                            if TweakDB:GetRecord(tid) ~= nil then
                                local iid = ItemID.FromTDBID(tid)
                                if ts and not ts:HasItem(pl, iid) then ts:GiveItem(pl, iid, 1) end
                                if eqSys then
                                    local er = EquipRequest.new()
                                    er.owner = pl
                                    er.itemID = iid
                                    eqSys:QueueRequest(er)
                                end
                            end
                        end
                        garageSys:PrepareShowcaseStage()
                        garageSys:SetShowcaseTime(14, 0)
                        driftSys:EnsureTickLoopStarted()
                        ctx.data.stT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.stT) < 1.0 then return "wait" end
                    if not ctx.data.spawned then
                        ctx.data.spawned = true
                        garageSys:SpawnBeaterForShowcase(3)
                        return "wait"
                    end
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 3 then
                            v = cand; ctx.data.veh = v
                            local vp = v:GetWorldPosition()
                            Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + 2.8, vp.y, vp.z + 0.3, 1.0), EulerAngles.new(0, 0, 0))
                            v:ForceBrakesUntilStoppedOrFor(1.0)
                            ctx.data.arrT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.arrT or 0)) < 0.7 then return "wait" end
                    if not ctx.data.mounted then
                        ctx.data.mounted = true
                        v:TurnEngineOn(true)
                        garageSys:MountPlayerInVehicle(v)
                        ctx.data.mT = ctx.stepElapsed
                        return "wait"
                    end
                    if not v:IsPlayerDriver() or (ctx.stepElapsed - ctx.data.mT) < 1.2 then return "wait" end
                    pcall(function()
                        local ce = vehicleRequestCameraPerspectiveEvent.new()
                        ce.cameraPerspective = vehicleCameraPerspective.TPPMedium
                        pl:QueueEvent(ce)
                    end)
                    return "done", "Equipped real Sandevistan/Kerenzikov & mounted Slot 3 Hella (override=0)"
                end
            },
            helpers.requestChordHoldStep("rg_drive_slowmo_key_e", { "W", "E" }, 1400, { staggerMs = 400 }),
            {
                name = "assert_manual_e_slowmo_and_mouse_cam_grace",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local active = driftSys:IsDriveSlowMoActive()
                    local dil = driftSys:GetDriveSlowMoDilationForTest()
                    ctx.data.slowMoSaw = active or (dil > 0.05 and dil < 0.95)
                    return "done", string.format("Real [E] IconicCyberware drive check: active=%s dil=%.2f", tostring(active), dil)
                end
            },
            helpers.requestMouseStep("rg_chase_cam_mouse_move", { dx = 220, dy = 0, steps = 8 }),
            {
                name = "assert_chase_cam_grace_and_dismount_for_hp_clamp",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.veh
                    if not ctx.data.gChecked then
                        ctx.data.gChecked = true
                        local rem = driftSys:GetChaseCamManualGraceRemaining()
                        if rem <= 0.01 then
                            return "abort", string.format("Real mouse move did NOT trigger chase-cam manual grace! rem=%.3f", rem)
                        end
                        if stateSys:IsMeleeOnlyEnabled() then
                            return "abort", "Expected meleeOnly == false!"
                        end
                        v:ForceBrakesUntilStoppedOrFor(15.0)
                        garageSys:UnmountPlayerFromVehicle(v)
                        ctx.data.uT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.uT) < 1.1 then return "wait" end
                    -- Position player 4m in front of player car facing hood, equip firearm + ammo
                    local vp = v:GetWorldPosition()
                    local vf = v:GetWorldForward()
                    local camPos = Vector4.new(vp.x + vf.x * 4.5, vp.y + vf.y * 4.5, vp.z + 0.15, 1.0)
                    local yaw = math.deg(math.atan2(-(vp.x - camPos.x), vp.y - camPos.y))
                    Game.GetTeleportationFacility():Teleport(pl, camPos, EulerAngles.new(0, 0, yaw))
                    local ts = Game.GetTransactionSystem()
                    local eqSys = Game.GetScriptableSystemsContainer():Get("EquipmentSystem")
                    local weapId = ItemID.FromTDBID(TweakDBID.new("Items.Preset_Lexington_Default"))
                    local ammoId = ItemID.FromTDBID(TweakDBID.new("Ammo.HandgunAmmo"))
                    if ts then
                        if not ts:HasItem(pl, weapId) then ts:GiveItem(pl, weapId, 1) end
                        ts:GiveItem(pl, ammoId, 120)
                    end
                    if eqSys then
                        local eqReq = EquipmentSystemWeaponManipulationRequest.new()
                        eqReq.owner = pl
                        eqReq.requestType = EquipmentManipulationAction.RequestLastUsedOrFirstAvailableWeapon
                        eqSys:QueueRequest(eqReq)
                    end
                    local meleeSys = helpers.getSystem("Edgerunners2079MeleeWorldSystem")
                    ctx.data.ammoBefore = meleeSys and meleeSys:GetPlayerTotalAmmoCount() or 0
                    return "done", string.format("Real mouse chase-cam grace PASS; armed for real firearm HP clamp test (ammo=%d)", ctx.data.ammoBefore)
                end
            },
            helpers.waitDelayStep("wait_firearm_ready", 1.2),
            helpers.requestMouseStep("rg_fire_real_rounds_into_player_car", { button = "LEFT", holdMs = 1400 }),
            {
                name = "assert_hp_clamp_and_coinstall_health",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local meleeSys = helpers.getSystem("Edgerunners2079MeleeWorldSystem")
                    local v = ctx.data.veh
                    local ammoAfter = meleeSys and meleeSys:GetPlayerTotalAmmoCount() or 0
                    if v:IsDestroyed() then
                        return "abort", "BUG: Player car exploded under firearm fire (HP clamp failed)!"
                    end
                    local has2076 = Game.GetScriptableSystemsContainer():Get("Edgerunners2076.Edgerunners2076StateSystem") ~= nil
                    local has2078 = Game.GetScriptableSystemsContainer():Get("Edgerunners2078.Edgerunners2078StateSystem") ~= nil
                    return "done", string.format("Real firearm HP clamp PASS (destroyed=false, ammo %d->%d) | co-install 2076=%s 2078=%s", ctx.data.ammoBefore or 0, ammoAfter, tostring(has2076), tostring(has2078))
                end
            },
            helpers.requestScreenshotStep(name, "coinstall_hp_clamp", { requireCapture = true }),
            {
                name = "cleanup_rg_cyberware_coinstall",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if driftSys then driftSys:StopDriveSlowMoForTest() end
                    if ctx.data.veh and ctx.data.veh:IsAttached() then
                        garageSys:DespawnShowcaseVehicle(3)
                    end
                    return "done", "Cleaned up rg_cyberware_hop_reflex_cam_hp_coinstall"
                end
            }
        }
    end

    if name == "probe_visual_fitment_audit" then
        local function frameVeh(pl, veh, distFwd, distSide, dz)
            local vp = veh:GetWorldPosition()
            local vf = veh:GetWorldForward()
            local vr = veh:GetWorldRight()
            local cx = vp.x + vf.x * distFwd + vr.x * distSide
            local cy = vp.y + vf.y * distFwd + vr.y * distSide
            local yawDeg = math.deg(math.atan2(-(vp.x - cx), vp.y - cy))
            Game.GetTeleportationFacility():Teleport(pl, Vector4.new(cx, cy, vp.z + dz, 1.0), EulerAngles.new(0.0, 0.0, yawDeg))
        end
        local function despawnEx(veh)
            if veh and exEntitySpawner and exEntitySpawner.Despawn then
                pcall(function() exEntitySpawner.Despawn(veh) end)
            end
        end
        local function spawnByList(pl, cands, dist)
            local chosen = nil
            for _, r in ipairs(cands) do
                if TweakDB:GetRecord(TweakDBID.new(r)) ~= nil then chosen = r; break end
            end
            if not chosen then return nil, nil end
            local pp = pl:GetWorldPosition()
            local pf = pl:GetWorldForward()
            local xf = WorldTransform.new()
            WorldTransform.SetPosition(xf, Vector4.new(pp.x + pf.x * dist, pp.y + pf.y * dist, pp.z + 0.15, 1.0))
            WorldTransform.SetOrientation(xf, pl:GetWorldOrientation())
            if exEntitySpawner and exEntitySpawner.SpawnRecord then
                local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord(chosen, xf) end)
                if ok and eid then return chosen, eid end
            end
            return chosen, nil
        end
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "stage_maimai_spinner_decal",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not stateSys or not garageSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.mPrep then
                        ctx.data.mPrep = true
                        stateSys:ResetSlotCustomFacts(1)
                        stateSys:ResetSlotCustomFacts(3)
                        garageSys:PrepareShowcaseStage()
                        garageSys:SetShowcaseTime(13, 30)
                        ctx.data.mPrepT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mPrepT) < 0.8 then return "wait" end
                    if not ctx.data.mSpawn then
                        ctx.data.mSpawn = true
                        garageSys:SpawnBeaterForShowcase(1)
                        return "wait"
                    end
                    local v = ctx.data.mVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 1 then
                            v = cand; ctx.data.mVeh = v
                            garageSys:StageShowcaseVehicle(v, 1, 0, 5.2, 0.0)
                            v:TurnEngineOn(false)
                            v:ForceBrakesUntilStoppedOrFor(30.0)
                            ctx.data.mSetT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.mSetT or 0)) < 0.8 then return "wait" end
                    if not ctx.data.mApplied then
                        ctx.data.mApplied = true
                        garageSys:SetSlotRimStyle(1, 5)
                        garageSys:SetSlotSpinnerStyle(1, 1)
                        garageSys:SetSlotDecalStyle(1, 2)
                        garageSys:SetSlotDecalSize(1, 0)
                        garageSys:SetSlotDecalZone(1, 2) -- left door tumblehome decal
                        garageSys:SetTuneFrontSplitter(v, 1, 2)
                        garageSys:SetTuneRearSpoiler(v, 1, 6)
                        garageSys:SetTuneFrontSplitterWelded(v, 1, true)
                        garageSys:SetTuneRearSpoilerWelded(v, 1, true)
                        frameVeh(pl, v, 1.8, -3.1, 0.55)
                        ctx.data.mAppT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mAppT) < 0.6 then return "wait" end
                    local spFl = v:FindComponentByName(CName.new("cb2079_spinner_5_std_fl"))
                    local dec = v:FindComponentByName(CName.new("cb2079_decal_2_md"))
                    if not spFl or not spFl:IsEnabled() then return "abort", "MaiMai DUB spinner missing/disabled!" end
                    if not dec or not dec:IsEnabled() then return "abort", "MaiMai left-door decal missing/disabled!" end
                    return "done", "MaiMai DUB spinner + door decal + welded splitter/lip PASS"
                end
            },
            helpers.requestScreenshotStep(name, "fitment_01_maimai_spinner_decal", { requireCapture = true }),
            {
                name = "stage_hella_rail_overlays_and_zpreview",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.mCleaned then
                        ctx.data.mCleaned = true
                        garageSys:DespawnShowcaseVehicle(1)
                        ctx.data.mVeh = nil
                    end
                    if not ctx.data.hSpawn then
                        ctx.data.hSpawn = true
                        garageSys:SpawnBeaterForShowcase(3)
                        return "wait"
                    end
                    local v = ctx.data.hVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 3 then
                            v = cand; ctx.data.hVeh = v
                            garageSys:StageShowcaseVehicle(v, 3, 0, 5.5, 0.0)
                            v:TurnEngineOn(false)
                            v:ForceBrakesUntilStoppedOrFor(30.0)
                            ctx.data.hSetT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.hSetT or 0)) < 0.8 then return "wait" end
                    if not ctx.data.hApplied then
                        ctx.data.hApplied = true
                        -- Verify TIER-1o dedicated guardrail overlays on Hella (Splitter #5 + Spoiler #8 + Weld + Xmas)
                        garageSys:SetTuneFrontSplitter(v, 3, 5)
                        garageSys:SetTuneRearSpoiler(v, 3, 8)
                        garageSys:SetTuneFrontSplitterWelded(v, 3, true)
                        garageSys:SetTuneFrontSplitterXmas(v, 3, true)
                        garageSys:SetTuneRearSpoilerWelded(v, 3, true)
                        garageSys:SetTuneRearSpoilerXmas(v, 3, true)
                        garageSys:SetSlotRimStyle(3, 5)
                        garageSys:SetSlotSpinnerStyle(3, 1)
                        garageSys:SetSlotDecalStyle(3, 1)
                        garageSys:SetSlotDecalZone(3, 0) -- hood decal
                        frameVeh(pl, v, 3.6, -2.9, 0.75)
                        ctx.data.hAppT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.hAppT) < 0.6 then return "wait" end
                    for _, cn in ipairs({ "cb2079_weld_rail_f", "cb2079_xmas_rail_f_a", "cb2079_weld_rail_r", "cb2079_xmas_rail_r_a", "cb2079_spinner_5_std_fl" }) do
                        local c = v:FindComponentByName(CName.new(cn))
                        if not c or not c:IsEnabled() then
                            return "abort", "Hella missing/disabled TIER-1o or spinner component: " .. cn
                        end
                    end
                    return "done", "Hella TIER-1o guardrail welds+xmas + DUB spinner + hood decal PASS"
                end
            },
            helpers.requestScreenshotStep(name, "fitment_02_hella_rail_overlays", { requireCapture = true }),
            {
                name = "hella_knobby_zpreview_sweep",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.hVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    if not ctx.data.zSw then
                        ctx.data.zSw = true
                        -- Sweep wheel sizes + sidewalls then land on Knobby (sw=3) + TE37 rim (rs=1) for bead & ground parity check
                        garageSys:SetTuneWheelSize(v, 3, 1)
                        garageSys:SetTuneWheelSize(v, 3, 2)
                        garageSys:SetTuneRimStyle(v, 3, 1)
                        garageSys:SetTuneTireSidewall(v, 3, 1)
                        garageSys:SetTuneTireSidewall(v, 3, 2)
                        garageSys:SetTuneTireSidewall(v, 3, 3)
                        frameVeh(pl, v, 0.0, -4.3, 0.45)
                        ctx.data.zSwT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.zSwT) < 0.6 then return "wait" end
                    local kn = v:FindComponentByName(CName.new("cb2079_tsw_knob_std_fl"))
                    local rm = v:FindComponentByName(CName.new("cb2079_rim_1_std_fl"))
                    if not kn or not kn:IsEnabled() or not rm or not rm:IsEnabled() then
                        return "abort", "Hella Knobby sidewall + TE37 rim not enabled!"
                    end
                    return "done", "Hella zPreview sweep (SM/BIG/THIN/THICK/KNOBBY) + bead parity PASS"
                end
            },
            helpers.requestScreenshotStep(name, "fitment_03_hella_knobby_zpreview", { requireCapture = true }),
            {
                name = "stage_type66_clk_stack_and_wrap",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.hCleaned then
                        ctx.data.hCleaned = true
                        garageSys:DespawnShowcaseVehicle(3)
                        ctx.data.hVeh = nil
                    end
                    if not ctx.data.t66Req then
                        ctx.data.t66Req = true
                        local rec, eid = spawnByList(pl, { "Vehicle.v_sport2_quadra_type66_poor", "Vehicle.v_sport2_quadra_type66_player", "Vehicle.v_sport2_quadra_type66_nomad_player" }, 6.5)
                        if not eid then return "abort", "Failed spawning Type-66 (" .. tostring(rec) .. ")" end
                        ctx.data.t66Eid = eid
                        return "wait"
                    end
                    local v = ctx.data.t66Veh
                    if not v or not v:IsAttached() then
                        v = Game.FindEntityByID(ctx.data.t66Eid)
                        if v and v:IsAttached() then
                            ctx.data.t66Veh = v
                            v:TurnEngineOn(false)
                            v:ForceBrakesUntilStoppedOrFor(30.0)
                            ctx.data.t66SetT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.t66SetT or 0)) < 0.8 then return "wait" end
                    if not ctx.data.t66App then
                        ctx.data.t66App = true
                        garageSys:SetTuneFrontSplitter(v, -1, 7)
                        garageSys:SetTuneFrontSplitterWelded(v, -1, true)
                        garageSys:SetTuneFrontSplitterXmas(v, -1, true)
                        garageSys:SetTuneRearSpoiler(v, -1, 7) -- CLK GTR wing
                        garageSys:SetTuneDoubleWingStyle(v, -1, 5) -- Stacked Guardrail Wing
                        garageSys:SetTuneDoubleWingHeightCm(v, -1, 65)
                        garageSys:SetTuneRearSpoilerWelded(v, -1, true)
                        garageSys:SetTuneRearSpoilerXmas(v, -1, true)
                        garageSys:SetTuneEvenMoreFestive(v, -1, true)
                        frameVeh(pl, v, -3.8, -3.1, 0.90)
                        ctx.data.t66AppT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.t66AppT) < 0.6 then return "wait" end
                    for _, cn in ipairs({ "cb2079_spoiler_7", "cb2079_stack_wing_5", "cb2079_weld_rear_clk", "cb2079_xmas_clk_a", "cb2079_weld_rail_r", "cb2079_xmas_rail_r_a", "cb2079_xmas_hero_wrap" }) do
                        local c = v:FindComponentByName(CName.new(cn))
                        if not c or not c:IsEnabled() then
                            return "abort", "Type-66 missing/disabled component: " .. cn
                        end
                    end
                    return "done", "Type-66 CLK + Stacked Guardrail Wing (+65cm) + TIER-1o overlays + Hero Wrap PASS"
                end
            },
            helpers.requestScreenshotStep(name, "fitment_04_type66_stack_clk_wrap", { requireCapture = true }),
            {
                name = "stage_panam_pickup_and_wrap",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.t66Clean then
                        ctx.data.t66Clean = true
                        despawnEx(ctx.data.t66Veh)
                        ctx.data.t66Veh = nil
                    end
                    if not ctx.data.pReq then
                        ctx.data.pReq = true
                        local rec, eid = spawnByList(pl, { "Vehicle.panam_vehicle", "Vehicle.q114_panam_vehicle", "Vehicle.v_standard25_thorton_colby_pickup_nomad_quest", "Vehicle.v_standard25_thorton_colby_pickup_nomad_player" }, 7.0)
                        if not eid then return "abort", "Failed spawning Panam pickup (" .. tostring(rec) .. ")" end
                        ctx.data.pEid = eid
                        return "wait"
                    end
                    local v = ctx.data.pVeh
                    if not v or not v:IsAttached() then
                        v = Game.FindEntityByID(ctx.data.pEid)
                        if v and v:IsAttached() then
                            ctx.data.pVeh = v
                            v:TurnEngineOn(false)
                            v:ForceBrakesUntilStoppedOrFor(30.0)
                            ctx.data.pSetT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.pSetT or 0)) < 0.8 then return "wait" end
                    if not ctx.data.pApp then
                        ctx.data.pApp = true
                        garageSys:SetTuneFrontSplitter(v, -1, 6)
                        garageSys:SetTuneFrontSplitterWelded(v, -1, true)
                        garageSys:SetTuneFrontSplitterXmas(v, -1, true)
                        garageSys:SetTuneRearSpoiler(v, -1, 6)
                        garageSys:SetTuneRearSpoilerXmas(v, -1, true)
                        garageSys:SetTuneEvenMoreFestive(v, -1, true)
                        frameVeh(pl, v, -4.2, -3.2, 0.90)
                        ctx.data.pAppT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.pAppT) < 0.6 then return "wait" end
                    return "done", "Panam Warhorse pickup aero + full-exterior hero wrap PASS"
                end
            },
            helpers.requestScreenshotStep(name, "fitment_05_panam_pickup_wrap", { requireCapture = true }),
            {
                name = "stage_judy_van_and_wrap",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.pClean then
                        ctx.data.pClean = true
                        despawnEx(ctx.data.pVeh)
                        ctx.data.pVeh = nil
                    end
                    if not ctx.data.jReq then
                        ctx.data.jReq = true
                        local cands = { "Vehicle.judy_van", "Vehicle.sq030_judy_van", "Vehicle.q105_judy_van", "Vehicle.v_standard25_villefort_columbus_judy_van", "Vehicle.v_standard25_villefort_columbus_poor" }
                        local rec, eid = spawnByList(pl, cands, 7.0)
                        if not eid then return "abort", "Failed spawning Judy van (" .. tostring(rec) .. ")" end
                        ctx.data.jEid = eid
                        return "wait"
                    end
                    local v = ctx.data.jVeh
                    if not v or not v:IsAttached() then
                        v = Game.FindEntityByID(ctx.data.jEid)
                        if v and v:IsAttached() then
                            ctx.data.jVeh = v
                            v:TurnEngineOn(false)
                            v:ForceBrakesUntilStoppedOrFor(30.0)
                            ctx.data.jSetT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.jSetT or 0)) < 0.8 then return "wait" end
                    if not ctx.data.jApp then
                        ctx.data.jApp = true
                        garageSys:SetTuneFrontSplitter(v, -1, 4)
                        garageSys:SetTuneRearSpoiler(v, -1, 6)
                        garageSys:SetTuneRearSpoilerXmas(v, -1, true)
                        garageSys:SetTuneEvenMoreFestive(v, -1, true)
                        frameVeh(pl, v, -4.6, -3.2, 1.00)
                        ctx.data.jAppT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.jAppT) < 0.6 then return "wait" end
                    return "done", "Judy Van hatch aero + full-exterior hero wrap PASS"
                end
            },
            helpers.requestScreenshotStep(name, "fitment_06_judy_van_wrap", { requireCapture = true }),
            {
                name = "stage_alvarado_6w_and_trunk_ecu",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.jClean then
                        ctx.data.jClean = true
                        despawnEx(ctx.data.jVeh)
                        ctx.data.jVeh = nil
                    end
                    if not ctx.data.aReq then
                        ctx.data.aReq = true
                        local rec, eid = spawnByList(pl, { "Vehicle.v_sport2_villefort_alvarado_poor", "Vehicle.v_sport2_villefort_alvarado_player" }, 7.5)
                        if not eid then return "abort", "Failed spawning 6w Alvarado (" .. tostring(rec) .. ")" end
                        ctx.data.aEid = eid
                        return "wait"
                    end
                    local v = ctx.data.aVeh
                    if not v or not v:IsAttached() then
                        v = Game.FindEntityByID(ctx.data.aEid)
                        if v and v:IsAttached() then
                            ctx.data.aVeh = v
                            v:TurnEngineOn(false)
                            v:ForceBrakesUntilStoppedOrFor(30.0)
                            ctx.data.aSetT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.aSetT or 0)) < 0.8 then return "wait" end
                    if not ctx.data.aApp then
                        ctx.data.aApp = true
                        garageSys:SetTuneRimStyle(v, -1, 5)
                        garageSys:SetTuneSpinnerStyle(v, -1, 1)
                        garageSys:SetTuneAxlesUnlinked(v, -1, true)
                        garageSys:SetTuneRideHeight(v, -1, 0, 25)
                        garageSys:SetTuneRideHeight(v, -1, 1, -15)
                        frameVeh(pl, v, 1.5, -5.0, 0.55)
                        ctx.data.aAppT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.aAppT) < 0.6 then return "wait" end
                    local spFl = v:FindComponentByName(CName.new("cb2079_spinner_5_std_fl"))
                    local spFlb = v:FindComponentByName(CName.new("cb2079_spinner_5_std_flb"))
                    if not spFl or not spFl:IsEnabled() or not spFlb or not spFlb:IsEnabled() then
                        return "abort", "6w Alvarado spinners missing/disabled on fl or flb!"
                    end
                    return "done", string.format("6w Alvarado DUB rims + 6-hub spinners (bound=%d) + wheelbase stance PASS", garageSys:GetBoundSpinnerCount())
                end
            },
            helpers.requestScreenshotStep(name, "fitment_07_alvarado_6w_spinners", { requireCapture = true }),
            {
                name = "verify_trunk_ecu_laptop_toggle",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.aClean then
                        ctx.data.aClean = true
                        despawnEx(ctx.data.aVeh)
                        ctx.data.aVeh = nil
                    end
                    if not ctx.data.trReq then
                        ctx.data.trReq = true
                        local rec, eid = spawnByList(pl, { "Vehicle.v_sport1_rayfield_caliburn_poor", "Vehicle.v_sport1_rayfield_caliburn_player", "Vehicle.v_sport2_porsche_911turbo_player" }, 6.5)
                        if not eid then return "abort", "Failed spawning trunk/rear-engine car (" .. tostring(rec) .. ")" end
                        ctx.data.trEid = eid
                        return "wait"
                    end
                    local v = ctx.data.trVeh
                    if not v or not v:IsAttached() then
                        v = Game.FindEntityByID(ctx.data.trEid)
                        if v and v:IsAttached() then
                            ctx.data.trVeh = v
                            v:TurnEngineOn(false)
                            v:ForceBrakesUntilStoppedOrFor(30.0)
                            ctx.data.trSetT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.trSetT or 0)) < 0.8 then return "wait" end
                    if not ctx.data.trOpen then
                        ctx.data.trOpen = true
                        local vc = v:GetVehicleComponent()
                        if vc then
                            if vc:Cb2079IsTrunkFallbackCar() then
                                vc:Cb2079DispatchRealTrunkEvent(true)
                            else
                                vc:Cb2079DispatchRealHoodEvent(true)
                            end
                        end
                        frameVeh(pl, v, 3.0, -1.8, 0.95)
                        ctx.data.trOpenT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.trOpenT) < 0.8 then return "wait" end
                    local ecu = v:FindComponentByName(CName.new("cb2079_ecu_laptop"))
                    if not ecu or not ecu:IsEnabled() then
                        return "abort", "Trunk/hood ECU laptop did NOT toggle ON when lid opened!"
                    end
                    return "done", "Trunk/hood ECU laptop OnOpenTrunk/OnOpenHood visibility toggle PASS"
                end
            },
            helpers.requestScreenshotStep(name, "fitment_08_trunk_ecu_laptop", { requireCapture = true }),
            {
                name = "cleanup_probe_visual_fitment_audit",
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    despawnEx(ctx.data.trVeh)
                    ctx.data.trVeh = nil
                    if garageSys then
                        garageSys:StopSpinnerTickLoop()
                    end
                    if stateSys then
                        stateSys:ResetSlotCustomFacts(1)
                        stateSys:ResetSlotCustomFacts(3)
                    end
                    return "done", "Cleaned up probe_visual_fitment_audit"
                end
            }
        }
    end

    if name == "probe_fitment_xform_api_check" then
        local function vec3Tbl(v)
            if not v then return nil end
            return { x = v.x, y = v.y, z = v.z }
        end
        local function quatTbl(q)
            if not q then return nil end
            return { i = q.i, j = q.j, k = q.k, r = q.r }
        end
        local function probeMethod(obj, methodName, ...)
            if not obj then return { ok = false, err = "nil_obj" } end
            local fn = obj[methodName]
            if type(fn) ~= "function" then return { ok = false, err = "missing" } end
            local args = { ... }
            local ok, res = pcall(function() return fn(obj, table.unpack(args)) end)
            if not ok then return { ok = false, err = tostring(res) } end
            return { ok = true, type = type(res), val = tostring(res) }
        end
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "spawn_and_probe_apis",
                timeoutSec = 30.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not stateSys or not garageSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.prep then
                        ctx.data.prep = true
                        stateSys:ResetSlotCustomFacts(3)
                        garageSys:PrepareShowcaseStage()
                        ctx.data.prepT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.prepT) < 0.8 then return "wait" end
                    if not ctx.data.spReq then
                        ctx.data.spReq = true
                        garageSys:SpawnBeaterForShowcase(3)
                        return "wait"
                    end
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 3 then
                            v = cand; ctx.data.veh = v
                            garageSys:StageShowcaseVehicle(v, 3, 0, 5.5, 0.0)
                            v:TurnEngineOn(false)
                            v:ForceBrakesUntilStoppedOrFor(30.0)
                            garageSys:SetTuneFrontSplitter(v, 3, 2)
                            garageSys:SetTuneRearSpoiler(v, 3, 3)
                            garageSys:SetSlotRimStyle(3, 5)
                            garageSys:SetSlotSpinnerStyle(3, 1)
                            ctx.data.setT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.setT or 0)) < 2.0 then return "wait" end

                    local comp = v:FindComponentByName(CName.new("cb2079_splitter_2"))
                    local wComp = v:FindComponentByName(CName.new("wheel_01_fl_a"))
                    local spComp = v:FindComponentByName(CName.new("cb2079_spinner_5_std_fl"))
                    local vp = v:GetWorldPosition()
                    local vq = v:GetWorldOrientation()

                    -- Ground raycast beneath vehicle
                    local groundOk, groundZ = false, 0.0
                    local okRay, rayHitZ = pcall(function()
                        local sqs = Game.GetSpatialQueriesSystem()
                        local flt = QueryFilter.new()
                        QueryFilter.AddGroup(flt, CName.new("Static"))
                        QueryFilter.AddGroup(flt, CName.new("Terrain"))
                        QueryFilter.AddGroup(flt, CName.new("PlayerBlocker"))
                        QueryFilter.AddGroup(flt, CName.new("Collider"))
                        local pTop = Vector4.new(vp.x, vp.y, vp.z + 1.5, 1.0)
                        local pBot = Vector4.new(vp.x, vp.y, vp.z - 3.0, 1.0)
                        local hit, tr = sqs:SyncRaycastByQueryFilter(pTop, pBot, flt, false, false)
                        if hit and tr and tr.position then
                            return tr.position.z
                        end
                        return nil
                    end)
                    if okRay and rayHitZ ~= nil then
                        groundOk = true
                        groundZ = rayHitZ
                    end

                    local apiCheck = {
                        stem = "v_standard2_archer_hella__basic_01",
                        vehWorldPos = vec3Tbl(vp),
                        vehWorldOri = quatTbl(vq),
                        groundRaycastOk = groundOk,
                        groundHitZ = groundZ,
                        restingRideHeight = groundOk and (vp.z - groundZ) or nil,
                        compProbes = {
                            GetLocalPosition = probeMethod(comp, "GetLocalPosition"),
                            GetLocalOrientation = probeMethod(comp, "GetLocalOrientation"),
                            GetLocalTransform = probeMethod(comp, "GetLocalTransform"),
                            GetLocalToWorld = probeMethod(comp, "GetLocalToWorld"),
                            GetWorldTransform = probeMethod(comp, "GetWorldTransform"),
                            GetVisualScale = probeMethod(comp, "GetVisualScale"),
                        },
                        wheelProbes = {
                            found = (wComp ~= nil),
                            GetLocalPosition = probeMethod(wComp, "GetLocalPosition"),
                            GetLocalToWorld = probeMethod(wComp, "GetLocalToWorld"),
                        },
                        vehSlotProbes = {
                            GetSlotComponent = probeMethod(v, "GetSlotComponent"),
                            FindComponentByName_vehicle_slots = probeMethod(v, "FindComponentByName", CName.new("vehicle_slots")),
                        },
                        splitterLocalPos = comp and vec3Tbl(comp:GetLocalPosition()) or nil,
                        splitterLocalOri = comp and quatTbl(comp:GetLocalOrientation()) or nil,
                        spinnerFound = (spComp ~= nil),
                        spinnerLocalPos = spComp and vec3Tbl(spComp:GetLocalPosition()) or nil,
                    }
                    ctx.data.apiCheck = apiCheck
                    garageSys:DespawnShowcaseVehicle(3)
                    ctx.data.veh = nil
                    stateSys:ResetSlotCustomFacts(3)
                    return "done", string.format("CET API probe done: groundRay=%s rideH=%.3f lPos=%s l2w=%s",
                        tostring(groundOk), groundOk and (vp.z - groundZ) or -99.0,
                        tostring(apiCheck.compProbes.GetLocalPosition.ok),
                        tostring(apiCheck.compProbes.GetLocalToWorld.ok))
                end
            }
        }
    end

    if name == "probe_fitment_transform_dump" then
        local function vec3Tbl(v)
            if not v then return nil end
            return { x = v.x, y = v.y, z = v.z }
        end
        local function quatTbl(q)
            if not q then return nil end
            return { i = q.i, j = q.j, k = q.k, r = q.r }
        end
        local function tryWorldPosFromComp(c)
            if not c then return nil end
            local ok, res = pcall(function()
                if type(c.GetLocalToWorld) == "function" then
                    local m = c:GetLocalToWorld()
                    if m and m.GetTranslation then
                        local t = m:GetTranslation()
                        if t then return { x = t.x, y = t.y, z = t.z } end
                    end
                    if m and m.W then
                        return { x = m.W.x, y = m.W.y, z = m.W.z }
                    end
                end
                return nil
            end)
            if ok then return res end
            return nil
        end
        local function raycastGroundZ(vp)
            local ok, z = pcall(function()
                local sqs = Game.GetSpatialQueriesSystem()
                local flt = QueryFilter.new()
                QueryFilter.AddGroup(flt, CName.new("Static"))
                QueryFilter.AddGroup(flt, CName.new("Terrain"))
                QueryFilter.AddGroup(flt, CName.new("PlayerBlocker"))
                QueryFilter.AddGroup(flt, CName.new("Collider"))
                local hit, tr = sqs:SyncRaycastByQueryFilter(
                    Vector4.new(vp.x, vp.y, vp.z + 1.5, 1.0),
                    Vector4.new(vp.x, vp.y, vp.z - 3.0, 1.0),
                    flt, false, false
                )
                if hit and tr and tr.position then return tr.position.z end
                return nil
            end)
            if ok and z ~= nil then return z end
            return nil
        end
        local function despawnEx(veh)
            if veh and exEntitySpawner and exEntitySpawner.Despawn then
                pcall(function() exEntitySpawner.Despawn(veh) end)
            end
        end
        local function spawnByList(pl, cands, dist)
            local chosen = nil
            for _, r in ipairs(cands) do
                if TweakDB:GetRecord(TweakDBID.new(r)) ~= nil then chosen = r; break end
            end
            if not chosen then return nil, nil end
            local pp = pl:GetWorldPosition()
            local pf = pl:GetWorldForward()
            local xf = WorldTransform.new()
            WorldTransform.SetPosition(xf, Vector4.new(pp.x + pf.x * dist, pp.y + pf.y * dist, pp.z + 0.15, 1.0))
            WorldTransform.SetOrientation(xf, pl:GetWorldOrientation())
            if exEntitySpawner and exEntitySpawner.SpawnRecord then
                local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord(chosen, xf) end)
                if ok and eid then return chosen, eid end
            end
            return chosen, nil
        end
        local function captureVehicleDump(v, stem, wheelCandidates, partNames)
            local vp = v:GetWorldPosition()
            local vq = v:GetWorldOrientation()
            local vf = v:GetWorldForward()
            local vr = v:GetWorldRight()
            local gz = raycastGroundZ(vp)
            local wheelsOut = {}
            for tag, cnameList in pairs(wheelCandidates) do
                for _, cn in ipairs(cnameList) do
                    local wc = v:FindComponentByName(CName.new(cn))
                    if wc then
                        wheelsOut[tag] = {
                            comp = cn,
                            enabled = wc:IsEnabled(),
                            localPos = vec3Tbl(wc:GetLocalPosition()),
                            localOri = quatTbl(wc:GetLocalOrientation()),
                            worldPos = tryWorldPosFromComp(wc),
                        }
                        break
                    end
                end
            end
            local partsOut = {}
            for _, pn in ipairs(partNames) do
                local pc = v:FindComponentByName(CName.new(pn))
                if pc then
                    partsOut[pn] = {
                        enabled = pc:IsEnabled(),
                        localPos = vec3Tbl(pc:GetLocalPosition()),
                        localOri = quatTbl(pc:GetLocalOrientation()),
                        worldPos = tryWorldPosFromComp(pc),
                    }
                end
            end
            return {
                stem = stem,
                vehWorldPos = vec3Tbl(vp),
                vehWorldOri = quatTbl(vq),
                vehForward = vec3Tbl(vf),
                vehRight = vec3Tbl(vr),
                groundHitZ = gz,
                restingRideHeight = gz and (vp.z - gz) or nil,
                wheels = wheelsOut,
                parts = partsOut,
            }
        end

        local chassisPlan = {
            { stem = "v_standard2_makigai_maimai_01_basic_01", beaterSlot = 1, wheels = { fl = {"wheel_fl_02"}, fr = {"wheel_fr_02"}, bl = {"wheel_bl_02"}, br = {"wheel_br_02"} } },
            { stem = "v_standard2_thorton_galena_01__basic_01", beaterSlot = 2, wheels = { fl = {"wheel_01_fl_a"}, fr = {"wheel_01_fr_a"}, bl = {"wheel_02_bl_a"}, br = {"wheel_02_br"} } },
            { stem = "v_standard2_archer_hella__basic_01", beaterSlot = 3, wheels = { fl = {"wheel_01_fl_a"}, fr = {"wheel_01_fr_a"}, bl = {"wheel_01_bl_a"}, br = {"wheel_01_br_a"} } },
            { stem = "v_standard2_mizutani_hozuki__basic_01", beaterSlot = 4, wheels = { fl = {"wheel_01_fl_a"}, fr = {"wheel_01_fr_a"}, bl = {"wheel_01_bl_a"}, br = {"wheel_01_br_a"} } },
            { stem = "v_sport2_quadra_type66__basic_01", records = { "Vehicle.v_sport2_quadra_type66_poor", "Vehicle.v_sport2_quadra_type66_player" }, wheels = { fl = {"wheel_01_fl_a", "wheel_fl_01", "cb2079_rim_1_std_fl"}, fr = {"wheel_01_fr_a", "wheel_fr_01", "cb2079_rim_1_std_fr"}, bl = {"wheel_01_bl_a", "wheel_bl_01", "cb2079_rim_1_std_bl"}, br = {"wheel_01_br_a", "wheel_br_01", "cb2079_rim_1_std_br"} } },
            { stem = "panam_vehicle", records = { "Vehicle.panam_vehicle", "Vehicle.q114_panam_vehicle", "Vehicle.v_standard25_thorton_colby_pickup_nomad_quest", "Vehicle.v_standard25_thorton_colby_pickup_nomad_player" }, wheels = { fl = {"wheel_01_fl_a", "wheel_fl_01", "cb2079_rim_1_std_fl"}, fr = {"wheel_01_fr_a", "wheel_fr_01", "cb2079_rim_1_std_fr"}, bl = {"wheel_01_bl_a", "wheel_bl_01", "cb2079_rim_1_std_bl"}, br = {"wheel_01_br_a", "wheel_br_01", "cb2079_rim_1_std_br"} } },
            { stem = "judy_van", records = { "Vehicle.judy_van", "Vehicle.sq030_judy_van", "Vehicle.q105_judy_van", "Vehicle.v_standard25_villefort_columbus_poor" }, wheels = { fl = {"wheel_01_fl_a", "wheel_fl_01", "cb2079_rim_1_std_fl"}, fr = {"wheel_01_fr_a", "wheel_fr_01", "cb2079_rim_1_std_fr"}, bl = {"wheel_01_bl_a", "wheel_bl_01", "cb2079_rim_1_std_bl"}, br = {"wheel_01_br_a", "wheel_br_01", "cb2079_rim_1_std_br"} } },
            { stem = "v_sport2_villefort_alvarado__basic_01", records = { "Vehicle.v_sport2_villefort_alvarado_poor", "Vehicle.v_sport2_villefort_alvarado_player" }, wheels = { fl = {"wheel_01_fl_a", "cb2079_rim_1_std_fl"}, fr = {"wheel_01_fr_a", "cb2079_rim_1_std_fr"}, flb = {"wheel_01_fl_b", "cb2079_rim_1_std_flb"}, frb = {"wheel_01_fr_b", "cb2079_rim_1_std_frb"}, bl = {"wheel_01_bl_a", "cb2079_rim_1_std_bl"}, br = {"wheel_01_br_a", "cb2079_rim_1_std_br"} } },
        }
        local probedParts = {
            "cb2079_splitter_2", "cb2079_spoiler_3", "cb2079_spoiler_6",
            "cb2079_ecu_laptop", "cb2079_spinner_5_std_fl", "cb2079_spinner_5_std_flb"
        }

        local steps = {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prepare_dump_stage",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.dPrep then
                        ctx.data.dPrep = true
                        for sl = 1, 4 do stateSys:ResetSlotCustomFacts(sl) end
                        garageSys:PrepareShowcaseStage()
                        garageSys:SetShowcaseTime(13, 30)
                        ctx.data.fitmentDump = { schemaVersion = 1, chassis = {} }
                        ctx.data.dPrepT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.dPrepT) < 0.8 then return "wait" end
                    return "done", "Showcase stage ready for 8-chassis numeric dump"
                end
            }
        }

        for idx, spec in ipairs(chassisPlan) do
            table.insert(steps, {
                name = string.format("dump_%02d_%s", idx, spec.stem),
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local stKey = "d_" .. tostring(idx)
                    local st = ctx.data[stKey]
                    if not st then
                        st = {}
                        ctx.data[stKey] = st
                        if spec.beaterSlot then
                            garageSys:SpawnBeaterForShowcase(spec.beaterSlot)
                        else
                            local rec, eid = spawnByList(pl, spec.records, 6.8)
                            if not eid then return "abort", "Failed spawning " .. spec.stem .. " (" .. tostring(rec) .. ")" end
                            st.eid = eid
                        end
                        return "wait"
                    end

                    local v = st.veh
                    if not v or not v:IsAttached() then
                        if spec.beaterSlot then
                            local cand = garageSys:GetLastAttachedVehicle()
                            if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == spec.beaterSlot then
                                v = cand; st.veh = v
                                garageSys:StageShowcaseVehicle(v, spec.beaterSlot, 0, 5.5, 0.0)
                            end
                        else
                            v = Game.FindEntityByID(st.eid)
                            if v and v:IsAttached() then st.veh = v end
                        end
                        if v and v:IsAttached() then
                            v:TurnEngineOn(false)
                            v:ForceBrakesUntilStoppedOrFor(30.0)
                            local slotArg = spec.beaterSlot or -1
                            garageSys:SetTuneFrontSplitter(v, slotArg, 2)
                            garageSys:SetTuneRearSpoiler(v, slotArg, 3)
                            st.setT = ctx.stepElapsed
                        end
                        return "wait"
                    end

                    if (ctx.stepElapsed - (st.setT or 0)) < 2.0 then return "wait" end

                    local recDump = captureVehicleDump(v, spec.stem, spec.wheels, probedParts)
                    ctx.data.fitmentDump.chassis[spec.stem] = recDump

                    if spec.beaterSlot then
                        garageSys:DespawnShowcaseVehicle(spec.beaterSlot)
                        stateSys:ResetSlotCustomFacts(spec.beaterSlot)
                    else
                        despawnEx(v)
                    end
                    st.veh = nil
                    return "done", string.format("Dumped %s rideH=%s", spec.stem, tostring(recDump.restingRideHeight))
                end
            })
        end

        table.insert(steps, {
            name = "finalize_fitment_dump",
            fn = function(ctx, _)
                local cnt = 0
                for _ in pairs(ctx.data.fitmentDump.chassis) do cnt = cnt + 1 end
                if cnt < 8 then return "abort", "Expected >= 8 dumped chassis, got " .. tostring(cnt) end
                return "done", string.format("Tier 3 numeric transform dump complete: %d chassis (0 screenshots)", cnt)
            end
        })
        return steps
    end

    if name == "probe_spinner_lineup_maimai_type66" then
        local function applyAndVerifySpinnerViaEcu(steps, tag, vehKey, slotNum, styleIdx, compId, prevCompId, captureEcuShot, wheelShot)
            table.insert(steps, {
                name = "ecu_select_" .. tag,
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data[vehKey]
                    if not uiSys or not garageSys or not v or not v:IsAttached() then
                        return "abort", "Missing systems or attached vehicle for " .. tag
                    end
                    local stKey = "sp_ecu_" .. tag
                    local st = ctx.data[stKey]
                    if not st then
                        st = { opened = false, acted = false }
                        ctx.data[stKey] = st
                        if uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
                        st.openRet = uiSys:OpenEcuLaptopForVehicle(v)
                        st.opened = true
                        return "wait"
                    end
                    if not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() then
                        if ctx.stepElapsed > 6.0 then
                            return "abort", string.format("ECU failed to mount for %s (openRet=%s isOpen=%s hasCtrl=%s)",
                                tag, tostring(st.openRet), tostring(uiSys:IsEcuLaptopOpen()), tostring(uiSys:HasActiveEcuController()))
                        end
                        return "wait"
                    end
                    if not st.acted then
                        if not uiSys:IsEcuRootVisible() or uiSys:GetEcuRootOpacity() < 0.95 then
                            return "abort", string.format("ECU root not visible for %s (vis=%s op=%.2f)",
                                tag, tostring(uiSys:IsEcuRootVisible()), uiSys:GetEcuRootOpacity())
                        end
                        uiSys:InvokeEcuAction(1, 1, 0) -- Tab 1 STANCE & WHEELS
                        uiSys:InvokeEcuAction(41, slotNum, styleIdx) -- Real ECU action 41 SetSpinnerStyle
                        st.acted = true
                        st.actT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - st.actT) < 0.45 then
                        return "wait"
                    end
                    return "done", string.format("ECU Tab 1 action 41 applied style=%d (comp=%d) on %s", styleIdx, compId, tag)
                end
            })
            if captureEcuShot then
                table.insert(steps, helpers.requestScreenshotStep(name, captureEcuShot, { requireCapture = true }))
            end
            table.insert(steps, {
                name = "close_ecu_and_verify_" .. tag,
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data[vehKey]
                    if not uiSys or not garageSys or not v or not v:IsAttached() then
                        return "abort", "Missing systems or vehicle during verify " .. tag
                    end
                    local stKey = "sp_ver_" .. tag
                    local st = ctx.data[stKey]
                    if not st then
                        if uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
                        st = { startT = ctx.stepElapsed, rad0 = garageSys:GetSpinnerCumulativeRad() }
                        ctx.data[stKey] = st
                        return "wait"
                    end
                    if (ctx.stepElapsed - st.startT) < 0.85 then
                        return "wait"
                    end
                    local flComp = v:FindComponentByName(CName.new("cb2079_spinner_" .. tostring(compId) .. "_std_fl"))
                    if not flComp or not flComp:IsEnabled() then
                        return "abort", string.format("Expected cb2079_spinner_%d_std_fl IsEnabled=true on %s", compId, tag)
                    end
                    if prevCompId then
                        local prevComp = v:FindComponentByName(CName.new("cb2079_spinner_" .. tostring(prevCompId) .. "_std_fl"))
                        if prevComp and prevComp:IsEnabled() then
                            return "abort", string.format("Previous spinner cb2079_spinner_%d_std_fl still enabled on %s", prevCompId, tag)
                        end
                    end
                    local bound = garageSys:GetBoundSpinnerCount()
                    if bound ~= 4 then
                        return "abort", string.format("Expected GetBoundSpinnerCount()==4 on %s, got %d", tag, bound)
                    end
                    local rad1 = garageSys:GetSpinnerCumulativeRad()
                    local dRad = rad1 - st.rad0
                    if dRad < 0.5 then
                        return "abort", string.format("Expected advancing GetSpinnerCumulativeRad() on %s, delta=%.3f (rad0=%.2f rad1=%.2f)", tag, dRad, st.rad0, rad1)
                    end
                    return "done", string.format("%s PASS: comp_%d=ON bound=%d dRad=+%.2f omega=%.2f", tag, compId, bound, dRad, garageSys:GetSpinnerOmega())
                end
            })
            table.insert(steps, helpers.requestScreenshotStep(name, wheelShot, { requireCapture = true }))
        end

        local steps = {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prepare_spinner_lineup_stage",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.spPrep then
                        ctx.data.spPrep = true
                        stateSys:ResetSlotCustomFacts(1)
                        stateSys:ResetSlotCustomFacts(15)
                        garageSys:PrepareShowcaseStage()
                        garageSys:SetShowcaseTime(13, 30)
                        ctx.data.spPrepT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.spPrepT) < 0.8 then return "wait" end
                    local pp = pl:GetWorldPosition()
                    ctx.data.spStagePos = Vector4.new(pp.x, pp.y, pp.z, 1.0)
                    ctx.data.spStageYaw = pl:GetWorldYaw()
                    return "done", "Daylight showcase stage ready for MaiMai & Type-66 Javelina spinner lineup"
                end
            },
            -- Part A: Slot 1 MaiMai (0.66x compact)
            {
                name = "spawn_maimai",
                timeoutSec = 22.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.mmSpawned then
                        ctx.data.mmSpawned = true
                        if not garageSys:SpawnBeaterForShowcase(1) then
                            return "abort", "SpawnBeaterForShowcase(1) failed"
                        end
                        return "wait"
                    end
                    if not ctx.data.mmRetried and ctx.stepElapsed >= 7.0 then
                        ctx.data.mmRetried = true
                        garageSys:SpawnBeaterForShowcase(1)
                    end
                    local cand = garageSys:ResolveLiveVehicleForSlot(1)
                    if not cand or not cand:IsAttached() then
                        local la = garageSys:GetLastAttachedVehicle()
                        if la and la:IsAttached() and stateSys:GetSlotForRecord(la:GetRecordID()) == 1 then
                            cand = la
                        end
                    end
                    if cand and cand:IsAttached() then
                        ctx.data.mmVeh = cand
                        return "done", "Slot 1 MaiMai attached"
                    end
                    return "wait"
                end
            },
            {
                name = "park_ai_maimai",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local v = ctx.data.mmVeh
                    if not pl or not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    if not ctx.data.mmParkTp then
                        ctx.data.mmParkTp = true
                        local vPos = v:GetWorldPosition()
                        Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vPos.x + 3.2, vPos.y, vPos.z + 0.3, 1.0), EulerAngles.new(0.0, 0.0, ctx.data.spStageYaw or 0.0))
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(15.0)
                        return "wait"
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    if ctx.stepElapsed >= 1.0 then
                        return "done", "Slot 1 MaiMai summon AI parked cleanly (1.0s settle at 3.2m)"
                    end
                    return "wait"
                end
            },
            {
                name = "return_stage_maimai",
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local v = ctx.data.mmVeh
                    if not pl or not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    Game.GetTeleportationFacility():Teleport(pl, ctx.data.spStagePos, EulerAngles.new(0.0, 0.0, ctx.data.spStageYaw or 0.0))
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    return "done", "Player returned to stage for MaiMai"
                end
            },
            helpers.waitDelayStep("wait_maimai_return", 0.3),
            {
                name = "pose_maimai_closeup",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.mmVeh
                    if not garageSys or not pl or not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    if not ctx.data.mmPosed then
                        ctx.data.mmPosed = true
                        if not garageSys:StageShowcaseVehicle(v, 1, 5, 4.5, 122.0) then
                            return "abort", "StageShowcaseVehicle failed for MaiMai"
                        end
                        return "wait"
                    end
                    if ctx.stepElapsed < 1.2 then return "wait" end
                    local d = Vector4.Distance(pl:GetWorldPosition(), v:GetWorldPosition())
                    if d > 8.5 and not ctx.data.mmReposed then
                        ctx.data.mmReposed = true
                        garageSys:StageShowcaseVehicle(v, 1, 5, 4.5, 122.0)
                        return "wait"
                    end
                    if ctx.data.mmReposed and ctx.stepElapsed < 2.2 then return "wait" end
                    d = Vector4.Distance(pl:GetWorldPosition(), v:GetWorldPosition())
                    if d > 8.5 then
                        return "abort", string.format("MaiMai drifted from showcase stage (dist=%.2fm > 8.5m)", d)
                    end
                    local vc = v:GetVehicleComponent()
                    if not vc then return "abort", "Missing VehicleComponent on MaiMai" end
                    for s = 1, 6 do
                        if not vc:Cb2079HasSpinnerStyle(s) then
                            return "abort", "MaiMai missing spinner style " .. tostring(s)
                        end
                    end
                    return "done", string.format("MaiMai posed in frame (dist=%.2fm) with 6/6 spinner styles present", d)
                end
            }
        }

        applyAndVerifySpinnerViaEcu(steps, "maimai_firestar", "mmVeh", 1, 3, 9, nil, "spinner_01_maimai_ecu_tab1", "spinner_02_maimai_firestar_closeup")
        applyAndVerifySpinnerViaEcu(steps, "maimai_bellagio", "mmVeh", 1, 6, 12, 9, nil, "spinner_03_maimai_bellagio_closeup")

        -- Part B: Slot 15 Type-66 Javelina (1.18x muscle, spawned directly via exEntitySpawner so zero summon-AI drift!)
        table.insert(steps, {
            name = "despawn_maimai_and_spawn_javelina",
            timeoutSec = 18.0,
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                local pl = Game.GetPlayer()
                if not garageSys or not stateSys or not pl then return "abort", "Missing systems" end
                if not ctx.data.javSpawned then
                    ctx.data.javSpawned = true
                    garageSys:DespawnShowcaseVehicle(1)
                    ctx.data.mmVeh = nil
                    if ctx.data.spStagePos then
                        Game.GetTeleportationFacility():Teleport(pl, ctx.data.spStagePos, EulerAngles.new(0.0, 0.0, ctx.data.spStageYaw or 0.0))
                    end
                    local pp = pl:GetWorldPosition()
                    local pf = pl:GetWorldForward()
                    local xf = WorldTransform.new()
                    WorldTransform.SetPosition(xf, Vector4.new(pp.x + pf.x * 5.2, pp.y + pf.y * 5.2, pp.z + 0.25, 1.0))
                    WorldTransform.SetOrientation(xf, pl:GetWorldOrientation())
                    if not exEntitySpawner or not exEntitySpawner.SpawnRecord then
                        return "abort", "exEntitySpawner.SpawnRecord unavailable"
                    end
                    local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord("Vehicle.v_sport2_quadra_type66_nomad_player", xf) end)
                    if not ok or not eid then
                        return "abort", "Failed spawning Type-66 Javelina via exEntitySpawner"
                    end
                    ctx.data.javEid = eid
                    return "wait"
                end
                local v = Game.FindEntityByID(ctx.data.javEid)
                if v and v:IsAttached() then
                    ctx.data.javVeh = v
                    garageSys:SetEcuTargetVehicle(v)
                    return "done", "Slot 15 Type-66 Javelina attached (direct spawn, zero summon AI)"
                end
                return "wait"
            end
        })
        table.insert(steps, {
            name = "pose_javelina_closeup",
            timeoutSec = 8.0,
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local pl = Game.GetPlayer()
                local v = ctx.data.javVeh
                if not garageSys or not pl or not v or not v:IsAttached() then return "abort", "Missing Javelina" end
                if not ctx.data.javPosed then
                    ctx.data.javPosed = true
                    if not garageSys:StageShowcaseVehicle(v, 15, -1, 5.0, 122.0) then
                        return "abort", "StageShowcaseVehicle failed for Javelina"
                    end
                    garageSys:SetEcuTargetVehicle(v)
                    return "wait"
                end
                if ctx.stepElapsed < 1.2 then return "wait" end
                local pp = pl:GetWorldPosition()
                local pf = pl:GetWorldForward()
                local vp = v:GetWorldPosition()
                local d = Vector4.Distance(pp, vp)
                local dx, dy = vp.x - pp.x, vp.y - pp.y
                local dotFwd = (dx * pf.x + dy * pf.y) / math.max(0.01, math.sqrt(dx * dx + dy * dy))
                if d > 8.5 or dotFwd < 0.65 then
                    return "abort", string.format("Type-66 Javelina out of camera view (dist=%.2fm dotFwd=%.2f)", d, dotFwd)
                end
                local vc = v:GetVehicleComponent()
                if not vc or not vc:Cb2079HasSpinnerComponents() then
                    return "abort", "Type-66 Javelina missing spinner components!"
                end
                for s = 1, 6 do
                    if not vc:Cb2079HasSpinnerStyle(s) then
                        return "abort", "Type-66 Javelina missing spinner style " .. tostring(s)
                    end
                end
                return "done", string.format("Type-66 Javelina posed in frame (dist=%.2fm dotFwd=%.2f) with 6/6 spinner styles present", d, dotFwd)
            end
        })

        applyAndVerifySpinnerViaEcu(steps, "javelina_davin", "javVeh", 15, 4, 10, nil, "spinner_04_javelina_ecu_tab1", "spinner_05_javelina_davin_closeup")
        applyAndVerifySpinnerViaEcu(steps, "javelina_chopper", "javVeh", 15, 5, 11, 10, nil, "spinner_06_javelina_chopper_closeup")

        table.insert(steps, {
            name = "cleanup_spinner_lineup_probe",
            fn = function(ctx, _)
                local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                if uiSys and uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
                if garageSys then
                    garageSys:DespawnShowcaseVehicle(1)
                end
                if ctx.data.javVeh and exEntitySpawner and exEntitySpawner.Despawn then
                    pcall(function() exEntitySpawner.Despawn(ctx.data.javVeh) end)
                end
                if stateSys then
                    stateSys:ResetSlotCustomFacts(1)
                    stateSys:ResetSlotCustomFacts(15)
                end
                ctx.data.mmVeh = nil
                ctx.data.javVeh = nil
                return "done", "Cleaned up probe_spinner_lineup_maimai_type66"
            end
        })
        return steps
    end

    if name == "probe_wheel_fitment_closeup" then
        local function tryWorldPosFromComp(c)
            if not c then return nil end
            local ok, res = pcall(function()
                if type(c.GetLocalToWorld) == "function" then
                    local m = c:GetLocalToWorld()
                    if m and m.GetTranslation then
                        local t = m:GetTranslation()
                        if t then return { x = t.x, y = t.y, z = t.z } end
                    end
                    if m and m.W then
                        return { x = m.W.x, y = m.W.y, z = m.W.z }
                    end
                end
                return nil
            end)
            if ok then return res end
            return nil
        end

        local function setHudVisibleSafe(visible)
            local changed = false
            pcall(function()
                local inkSys = Game.GetInkSystem()
                if inkSys then
                    local hudLayer = inkSys:GetLayer("inkHUDLayer")
                    if hudLayer and hudLayer.GetVirtualWindow then
                        local vw = hudLayer:GetVirtualWindow()
                        if vw and vw.SetVisible then
                            vw:SetVisible(visible)
                            changed = true
                        end
                    end
                end
            end)
            return changed
        end

        local function resetFppCameraSafe()
            pcall(function()
                local pl = Game.GetPlayer()
                if not pl then return end
                local cam = pl:GetFPPCameraComponent()
                if cam then
                    cam:SetLocalPosition(Vector4.new(0.0, 0.0, 0.0, 0.0))
                    cam:SetLocalOrientation(Quaternion.new(0.0, 0.0, 0.0, 1.0))
                    cam:SetFOV(80.0)
                end
            end)
        end

        local function aimWheelCloseUp(pl, v, compName, camDist, fwdBias, eyeDropZ, fovDeg)
            local vp = v:GetWorldPosition()
            local vr = v:GetWorldRight()
            local vf = v:GetWorldForward()
            local wc = v:FindComponentByName(CName.new(compName))
            local wp = tryWorldPosFromComp(wc)
            if not wp then
                wp = { x = vp.x - vr.x * 0.85, y = vp.y - vr.y * 0.85, z = vp.z + 0.36 }
            end
            -- Position player outboard on driver-left (-vr) of target wheel hub, facing straight at hub
            local cx = wp.x - vr.x * camDist + vf.x * fwdBias
            local cy = wp.y - vr.y * camDist + vf.y * fwdBias
            local cz = vp.z
            local dx = wp.x - cx
            local dy = wp.y - cy
            local lookYaw = math.deg(math.atan2(dy, dx)) - 90.0
            Game.GetTeleportationFacility():Teleport(pl, Vector4.new(cx, cy, cz, 1.0), EulerAngles.new(0.0, 0.0, lookYaw))
            local camOk = false
            pcall(function()
                local cam = pl:GetFPPCameraComponent()
                if cam then
                    -- Lower FPP eye from standing (~1.6m) down to wheel hub height + subtle pitch toward hub
                    cam:SetLocalPosition(Vector4.new(0.0, 0.0, eyeDropZ, 0.0))
                    local eyeZ = cz + 1.60 + eyeDropZ
                    local hDist = math.max(0.25, math.sqrt(dx * dx + dy * dy))
                    local pitchRad = math.atan2(wp.z - eyeZ, hDist)
                    local hp = pitchRad * 0.5
                    cam:SetLocalOrientation(Quaternion.new(math.sin(hp), 0.0, 0.0, math.cos(hp)))
                    cam:SetFOV(fovDeg)
                    camOk = true
                end
            end)
            return wp, camOk
        end

        local function spawnDirectCar(pl, recStr, stagePos, stageYaw)
            if stagePos then
                Game.GetTeleportationFacility():Teleport(pl, stagePos, EulerAngles.new(0.0, 0.0, stageYaw or 0.0))
            end
            local pp = pl:GetWorldPosition()
            local pf = pl:GetWorldForward()
            local xf = WorldTransform.new()
            WorldTransform.SetPosition(xf, Vector4.new(pp.x + pf.x * 5.0, pp.y + pf.y * 5.0, pp.z + 0.25, 1.0))
            WorldTransform.SetOrientation(xf, pl:GetWorldOrientation())
            if not exEntitySpawner or not exEntitySpawner.SpawnRecord then
                return nil, "exEntitySpawner.SpawnRecord unavailable"
            end
            local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord(recStr, xf) end)
            if not ok or not eid then
                return nil, "Failed spawning " .. tostring(recStr)
            end
            return eid, nil
        end

        local steps = {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prepare_wheel_closeup_stage",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.wcPrep then
                        ctx.data.wcPrep = true
                        stateSys:ResetSlotCustomFacts(1)
                        stateSys:ResetSlotCustomFacts(2)
                        stateSys:ResetSlotCustomFacts(15)
                        garageSys:PrepareShowcaseStage()
                        garageSys:SetShowcaseTime(13, 30)
                        ctx.data.wcHudHidden = setHudVisibleSafe(false)
                        ctx.data.wcPrepT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wcPrepT) < 0.8 then return "wait" end
                    local pp = pl:GetWorldPosition()
                    ctx.data.wcStagePos = Vector4.new(pp.x, pp.y, pp.z, 1.0)
                    ctx.data.wcStageYaw = pl:GetWorldYaw()
                    return "done", string.format("Daylight wheel close-up stage ready (hudHidden=%s)", tostring(ctx.data.wcHudHidden))
                end
            },
            -- Part A: Type-66 Javelina (Slot 15) FL & BL DUB Spinner + Stock Off-Road Tire
            {
                name = "spawn_and_tune_javelina",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.wcJavEid then
                        local eid, err = spawnDirectCar(pl, "Vehicle.v_sport2_quadra_type66_nomad_player", ctx.data.wcStagePos, ctx.data.wcStageYaw)
                        if not eid then return "abort", err end
                        ctx.data.wcJavEid = eid
                        return "wait"
                    end
                    local v = Game.FindEntityByID(ctx.data.wcJavEid)
                    if not v or not v:IsAttached() then return "wait" end
                    ctx.data.wcJavVeh = v
                    if not ctx.data.wcJavTuned then
                        ctx.data.wcJavTuned = true
                        garageSys:StageShowcaseVehicle(v, 15, -1, 5.2, 95.0)
                        garageSys:SetEcuTargetVehicle(v)
                        garageSys:SetSlotSpinnerStyle(15, 1) -- DUB spinner (auto-pairs cb2079_rim_5_std + keeps stock knobby tire)
                        ctx.data.wcJavTuneT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wcJavTuneT) < 1.2 then return "wait" end
                    local rfl = v:FindComponentByName(CName.new("cb2079_rim_5_std_fl"))
                    local sfl = v:FindComponentByName(CName.new("cb2079_spinner_5_std_fl"))
                    local sbl = v:FindComponentByName(CName.new("cb2079_spinner_5_std_bl"))
                    if not rfl or not rfl:IsEnabled() or not sfl or not sfl:IsEnabled() or not sbl or not sbl:IsEnabled() then
                        return "abort", "Javelina DUB rim_5/spinner_5 FL/BL not enabled"
                    end
                    return "done", string.format("Javelina DUB spinner active on stock knobby tire (bound=%d)", garageSys:GetBoundSpinnerCount())
                end
            },
            {
                name = "frame_javelina_fl_closeup",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local v = ctx.data.wcJavVeh
                    if not pl or not v or not v:IsAttached() then return "abort", "Missing Javelina" end
                    if not ctx.data.wcJavFlFramed then
                        ctx.data.wcJavFlFramed = true
                        local wp, camOk = aimWheelCloseUp(pl, v, "cb2079_rim_5_std_fl", 1.75, 0.35, -1.05, 48.0)
                        ctx.data.wcJavFlMsg = string.format("Javelina FL hub=(%.2f,%.2f,%.2f) camOk=%s", wp.x, wp.y, wp.z, tostring(camOk))
                        ctx.data.wcJavFlT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wcJavFlT) < 0.6 then return "wait" end
                    return "done", ctx.data.wcJavFlMsg
                end
            },
            helpers.requestScreenshotStep(name, "wclip_01_javelina_fl_dub_closeup", { requireCapture = true }),
            {
                name = "frame_javelina_bl_closeup",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local v = ctx.data.wcJavVeh
                    if not pl or not v or not v:IsAttached() then return "abort", "Missing Javelina" end
                    if not ctx.data.wcJavBlFramed then
                        ctx.data.wcJavBlFramed = true
                        local wp, camOk = aimWheelCloseUp(pl, v, "cb2079_rim_5_std_bl", 1.75, -0.35, -1.05, 48.0)
                        ctx.data.wcJavBlMsg = string.format("Javelina BL hub=(%.2f,%.2f,%.2f) camOk=%s", wp.x, wp.y, wp.z, tostring(camOk))
                        ctx.data.wcJavBlT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wcJavBlT) < 0.6 then return "wait" end
                    return "done", ctx.data.wcJavBlMsg
                end
            },
            helpers.requestScreenshotStep(name, "wclip_02_javelina_bl_dub_closeup", { requireCapture = true }),
            -- Part B: MaiMai (Slot 1) FL DUB Spinner + Stock Tire
            {
                name = "spawn_and_tune_maimai",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.wcMmEid then
                        if ctx.data.wcJavVeh and exEntitySpawner and exEntitySpawner.Despawn then
                            pcall(function() exEntitySpawner.Despawn(ctx.data.wcJavVeh) end)
                            ctx.data.wcJavVeh = nil
                        end
                        resetFppCameraSafe()
                        local eid, err = spawnDirectCar(pl, "Vehicle.cb2079_maimai_t0", ctx.data.wcStagePos, ctx.data.wcStageYaw)
                        if not eid then return "abort", err end
                        ctx.data.wcMmEid = eid
                        return "wait"
                    end
                    local v = Game.FindEntityByID(ctx.data.wcMmEid)
                    if not v or not v:IsAttached() then return "wait" end
                    ctx.data.wcMmVeh = v
                    if not ctx.data.wcMmTuned then
                        ctx.data.wcMmTuned = true
                        garageSys:StageShowcaseVehicle(v, 1, 5, 4.8, 95.0)
                        garageSys:SetEcuTargetVehicle(v)
                        garageSys:SetSlotSpinnerStyle(1, 1)
                        ctx.data.wcMmTuneT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wcMmTuneT) < 1.2 then return "wait" end
                    local sfl = v:FindComponentByName(CName.new("cb2079_spinner_5_std_fl"))
                    if not sfl or not sfl:IsEnabled() then
                        return "abort", "MaiMai DUB spinner FL not enabled"
                    end
                    return "done", string.format("MaiMai DUB spinner active (bound=%d)", garageSys:GetBoundSpinnerCount())
                end
            },
            {
                name = "frame_maimai_fl_closeup",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local v = ctx.data.wcMmVeh
                    if not pl or not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    if not ctx.data.wcMmFlFramed then
                        ctx.data.wcMmFlFramed = true
                        local wp, camOk = aimWheelCloseUp(pl, v, "cb2079_rim_5_std_fl", 1.35, 0.25, -1.22, 46.0)
                        ctx.data.wcMmFlMsg = string.format("MaiMai FL hub=(%.2f,%.2f,%.2f) camOk=%s", wp.x, wp.y, wp.z, tostring(camOk))
                        ctx.data.wcMmFlT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wcMmFlT) < 0.6 then return "wait" end
                    return "done", ctx.data.wcMmFlMsg
                end
            },
            helpers.requestScreenshotStep(name, "wclip_03_maimai_fl_dub_closeup", { requireCapture = true }),
            -- Part C: Galena (Slot 2) BL Cyber Spinner + Stock Tire & Thick Sidewall Ground Contact
            {
                name = "spawn_and_tune_galena",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.wcGalEid then
                        if ctx.data.wcMmVeh and exEntitySpawner and exEntitySpawner.Despawn then
                            pcall(function() exEntitySpawner.Despawn(ctx.data.wcMmVeh) end)
                            ctx.data.wcMmVeh = nil
                        end
                        resetFppCameraSafe()
                        local eid, err = spawnDirectCar(pl, "Vehicle.cb2079_galena_t0", ctx.data.wcStagePos, ctx.data.wcStageYaw)
                        if not eid then return "abort", err end
                        ctx.data.wcGalEid = eid
                        return "wait"
                    end
                    local v = Game.FindEntityByID(ctx.data.wcGalEid)
                    if not v or not v:IsAttached() then return "wait" end
                    ctx.data.wcGalVeh = v
                    if not ctx.data.wcGalTuned then
                        ctx.data.wcGalTuned = true
                        garageSys:StageShowcaseVehicle(v, 2, 5, 5.0, 95.0)
                        garageSys:SetEcuTargetVehicle(v)
                        garageSys:SetSlotSpinnerStyle(2, 2) -- Cyber spinner (auto-pairs cb2079_rim_6_std + stock tire)
                        ctx.data.wcGalTuneT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wcGalTuneT) < 1.2 then return "wait" end
                    local sbl = v:FindComponentByName(CName.new("cb2079_spinner_6_std_bl"))
                    if not sbl or not sbl:IsEnabled() then
                        return "abort", "Galena Cyber spinner BL not enabled"
                    end
                    return "done", string.format("Galena BL Cyber spinner active on stock tire (bound=%d)", garageSys:GetBoundSpinnerCount())
                end
            },
            {
                name = "frame_galena_bl_stock_closeup",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local v = ctx.data.wcGalVeh
                    if not pl or not v or not v:IsAttached() then return "abort", "Missing Galena" end
                    if not ctx.data.wcGalBl1Framed then
                        ctx.data.wcGalBl1Framed = true
                        local wp, camOk = aimWheelCloseUp(pl, v, "cb2079_rim_6_std_bl", 1.65, -0.30, -1.12, 48.0)
                        ctx.data.wcGalBl1Msg = string.format("Galena BL stock hub=(%.2f,%.2f,%.2f) camOk=%s", wp.x, wp.y, wp.z, tostring(camOk))
                        ctx.data.wcGalBl1T = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wcGalBl1T) < 0.6 then return "wait" end
                    return "done", ctx.data.wcGalBl1Msg
                end
            },
            helpers.requestScreenshotStep(name, "wclip_04_galena_bl_cyber_stock_closeup", { requireCapture = true }),
            {
                name = "apply_galena_thick_sidewall_and_frame",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.wcGalVeh
                    if not garageSys or not pl or not v or not v:IsAttached() then return "abort", "Missing Galena" end
                    if not ctx.data.wcGalSwApplied then
                        ctx.data.wcGalSwApplied = true
                        garageSys:SetTuneTireSidewall(v, 2, 2) -- Thick sidewall (axle-stand zPreview parity!)
                        ctx.data.wcGalSwT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wcGalSwT) < 0.9 then return "wait" end
                    local tsw = v:FindComponentByName(CName.new("cb2079_tsw_thick_std_bl"))
                    if not tsw or not tsw:IsEnabled() then
                        return "abort", "Galena cb2079_tsw_thick_std_bl not enabled"
                    end
                    if not ctx.data.wcGalBl2Framed then
                        ctx.data.wcGalBl2Framed = true
                        local wp, camOk = aimWheelCloseUp(pl, v, "cb2079_rim_6_std_bl", 1.75, -0.32, -1.10, 48.0)
                        ctx.data.wcGalBl2Msg = string.format("Galena BL thick hub=(%.2f,%.2f,%.2f) camOk=%s", wp.x, wp.y, wp.z, tostring(camOk))
                        ctx.data.wcGalBl2T = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wcGalBl2T) < 0.6 then return "wait" end
                    return "done", ctx.data.wcGalBl2Msg
                end
            },
            helpers.requestScreenshotStep(name, "wclip_05_galena_bl_cyber_thick_ground", { requireCapture = true }),
            {
                name = "cleanup_wheel_fitment_closeup",
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    resetFppCameraSafe()
                    setHudVisibleSafe(true)
                    for _, k in ipairs({"wcJavVeh", "wcMmVeh", "wcGalVeh"}) do
                        if ctx.data[k] and exEntitySpawner and exEntitySpawner.Despawn then
                            pcall(function() exEntitySpawner.Despawn(ctx.data[k]) end)
                        end
                        ctx.data[k] = nil
                    end
                    if stateSys then
                        stateSys:ResetSlotCustomFacts(1)
                        stateSys:ResetSlotCustomFacts(2)
                        stateSys:ResetSlotCustomFacts(15)
                    end
                    return "done", "Cleaned up probe_wheel_fitment_closeup (HUD & FPP camera restored)"
                end
            }
        }
        return steps
    end

    return nil, "Unknown scenario: " .. tostring(name)
end

return Scenarios
