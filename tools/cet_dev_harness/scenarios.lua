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
    "probe_wheel_fitment_closeup",
    "probe_phase0_ent_appearance_size",
    "probe_ws1_ecu_presets_3tier",
    "probe_ws3_wheelie_sweep",
    "probe_wheel_combo_garbage_truck",
    "probe_maimai_default_wheels",
    "probe_dual_axle_full_unlink",
    "probe_parking_lot_survey",
    "probe_step0_runtime_wheel_scale",
    "probe_universal_wheel_size",
    "probe_wheelie_50_60_drop",
    "b2_stage_slot_over63_tune",
    "b2_verify_persistence_reapplied",
    "b2_save_staged_slot",
    "probe_iconic_callables_judy",
    "probe_iconic_callables_ozob",
    "probe_iconic_callables_panam",
    "probe_panam_turret_control",
    "probe_story_car_exempt_split",
    "probe_panam_turret_melee_only",
    "probe_audioware_codeware_boot",
    "probe_horn_defaults_and_intercept",
    "probe_ecu_horn_selector_preview",
    "callable_seed_stage_user_edits",
    "callable_seed_verify_reload_persisted",
    "probe_wheel_sizes_5tier_closeup",
    "probe_wheel_offset_200mm_closeup",
    "probe_lifted_driver_seating_tpp_fpp",
    "probe_wheelie_exp_30_60_mph",
    "probe_nos_spatial_audio",
    "probe_wheelie_sparks_capture",
    "probe_aero_xmas_tape_bulbs_closeup",
    "probe_aero_second_spoiler_xmas",
    "probe_hero_body_wrap_flicker",
    "probe_directional_collision_armor",
    "probe_ecu_weapon_and_range_ux",
    "probe_ecu_walk_around_mode"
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
    probe_wheel_fitment_closeup = true,
    probe_phase0_ent_appearance_size = true,
    probe_ws1_ecu_presets_3tier = true,
    probe_ws3_wheelie_sweep = true,
    probe_wheel_combo_garbage_truck = true,
    probe_maimai_default_wheels = true,
    probe_dual_axle_full_unlink = true,
    probe_parking_lot_survey = false,
    probe_step0_runtime_wheel_scale = true,
    probe_universal_wheel_size = true,
    probe_wheelie_50_60_drop = true,
    b2_stage_slot_over63_tune = true,
    b2_verify_persistence_reapplied = false,
    b2_save_staged_slot = false,
    probe_iconic_callables_judy = true,
    probe_iconic_callables_ozob = true,
    probe_iconic_callables_panam = true,
    probe_panam_turret_control = true,
    probe_story_car_exempt_split = true,
    probe_panam_turret_melee_only = true,
    probe_audioware_codeware_boot = false,
    probe_horn_defaults_and_intercept = true,
    probe_ecu_horn_selector_preview = true,
    callable_seed_stage_user_edits = true,
    callable_seed_verify_reload_persisted = false,
    probe_wheel_sizes_5tier_closeup = true,
    probe_wheel_offset_200mm_closeup = true,
    probe_lifted_driver_seating_tpp_fpp = true,
    probe_wheelie_exp_30_60_mph = true,
    probe_nos_spatial_audio = true,
    probe_wheelie_sparks_capture = true,
    probe_aero_xmas_tape_bulbs_closeup = true,
    probe_aero_second_spoiler_xmas = true,
    probe_hero_body_wrap_flicker = true,
    probe_directional_collision_armor = true,
    probe_ecu_weapon_and_range_ux = true,
    probe_ecu_walk_around_mode = true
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
    probe_visual_fitment_audit = { desc = "Focused visual fitment audit: beater spinners/decals/zPreview, TIER-1o guardrail & CLK overlays, Type-66 fastback stacked wing, Panam pickup & Judy van hero wraps, 6w Alvarado dual-front rims (packed zero-spinner guard), and trunk/hood ECU laptop" },
    probe_fitment_xform_api_check = { desc = "Tier 3 Step 3a: 1-feature Patch 2.51 CET 1.39 transform/slot/raycast API feasibility probe on 1 settled vehicle (zero screenshots)" },
    probe_fitment_transform_dump = { desc = "Tier 3 Step 3b: Warm numeric transform dump across 8 representative chassis (wheel hubs, resting ride height, attached custom parts, zero screenshots)" },
    probe_spinner_lineup_maimai_type66 = { desc = "Focused early-2000s spinner lineup probe on MaiMai (Slot 1) and Type-66 Javelina (Slot 15): real ECU Tab 1 action 41 across moderate & fat styles, 4-corner binding, 60Hz flywheel rad advance, and zoomed daylight close-up screenshots" },
    probe_wheel_fitment_closeup = { desc = "Focused HUD-free zoomed wheel close-up probe (>=40% wheel framing) on Type-66 Javelina (FL & BL DUB spinner + stock knobby tire), MaiMai (FL DUB spinner), and Galena (BL Cyber spinner + stock & thick sidewall ground contact)" },
    probe_phase0_ent_appearance_size = { desc = "WS2 Phase 0: 1-mesh warm GITL feasibility probe for live entAppearanceEvent default/sm/lg swap on Beater Hella (.app) and kaukaz_bratsk (resource: patch:)" },
    probe_ws1_ecu_presets_3tier = { desc = "WS1 Focused Probe: Verify ECU Drift/Grip preset slider updates & slider-truthful highlights across all 3 tiers (Slot 1 beater, Slot 17..127 dynamic player pool, and slot < 0 street car)" },
    probe_ws3_wheelie_sweep = { desc = "WS3 Focused Probe: Single-boot multi-parameter NOS wheelie sweep across Hella (RWD), Javelina (Slot 15 AWD), and MaiMai (short-wheelbase RWD) logging full pitch(t) time-series & smoothness metrics" },
    probe_wheel_combo_garbage_truck = { desc = "WS2 Focused Probe: HUD-free (>= 40% framing) wheel-combo close-ups & matched-size component assertions on kaukaz_bratsk_dumpster, kaukaz_zeya_full, and Beater Hella" },
    probe_maimai_default_wheels = { desc = "WS1 Phase 0 / Regression Probe: Default stock wheels & custom->stock round-trip across MaiMai matrix + tire_flat/entMeshComponent/quartz cohort discriminators with >= 40% HUD-free wheel close-ups" },
    probe_dual_axle_full_unlink = { desc = "WS2 Focused Probe: Full 8-parameter front/rear axle unlink, simultaneous F:+200% FWD / R:-150% REV dual spinner flywheel, per-axle spike immunity, re-link sync, and 6w Alvarado + MaiMai front/rear StockWheelCatalog split" },
    probe_parking_lot_survey = { desc = "Phase 0 pure-Lua survey of candidate sunlit flat open Night City / Badlands parking lots measuring 12x12m flatness, 360-deg clearance, sky openness, traffic-lane status, and wide 3/4 lot screenshots" },
    probe_step0_runtime_wheel_scale = { desc = "Step 0 zero-deploy feasibility gate: test runtime visualScale (0.85x/1.00x/1.12x, plain vs Toggle vs Toggle+TemporaryHide) on MaiMai custom rim+thick+spinner, MaiMai stock wheel+tire, and Javelina stock wheel+tire" },
    probe_universal_wheel_size = { desc = "Focused Path A1 universal wheel-size probe on sunlit GIM top deck: MaiMai unlinked+thick+custom rim/spinner Small/Stock/Big, rs=5->0 spinner reset, linked zPreview parity, Javelina (hasTier1w:false) & street car (slot<0) wheel size + reapply" },
    probe_wheelie_50_60_drop = { desc = "Standalone fail-closed 50-60 mph NOS wheelie decay & 60 mph abrupt drop telemetry probe with verified >=110m unobstructed straight runway and park-lock release gate" },
    b2_stage_slot_over63_tune = { desc = "B2 warm batch 1: attach, mount, and park an Alvarado in dynamic slot 64 with custom wheels/rims and record pre-save runtime visualScale sidecar for b2_save_staged_slot + b2_verify_persistence_reapplied" },
    b2_verify_persistence_reapplied = { desc = "B2 warm batch 2: after load_save, verify slot 64 tune facts and attached runtime rim/scale reapply with bounded fail-closed checks" },
    b2_save_staged_slot = { desc = "B2 staged-slot save step: refuses non-journaled slot tokens and overwrites only the exact-matched currentStagedSlot via OverrideSave (run between two warm batches)" },
    probe_iconic_callables_judy = { desc = "B1 Run 4 Judy callable: record/icon/LocKey, road summon and >=3s settles, custom default tune + 12 live components, appearance, mount, exempt-split gates, real hood ECU modal, dynamic slot, screenshot, and cleanup" },
    probe_iconic_callables_ozob = { desc = "B1 Run 4 Ozob callable: record/icon/LocKey, road summon and >=3s settles, custom lift/BBS/rock-crawl default tune + 8 live components, Tap-Tap appearance, mount, exempt-split gates, real hood ECU modal, dynamic slot, screenshots, and cleanup" },
    probe_iconic_callables_panam = { desc = "B1 Panam Warhorse callable: record/icon/LocKey, MountedWeapons flats, road summon and >=3s settles, appearance, mount, quest/exempt-split gates, real hood ECU modal, dynamic slot, screenshots, and cleanup" },
    probe_panam_turret_control = { desc = "A2 Panam Warhorse turret control: native weapon materialization, physical mounted-combat entry, manual mouse aim while driving, physical fire telemetry, screenshots, and cleanup" },
    probe_story_car_exempt_split = { desc = "Six story-owned records: exempt-split object gates, car-only ECU eligibility, real hood/trunk modal and dynamic slots, Johnny 911 stock-to-tuned tracking, plus Basilisk/taxi and non-player negative controls" },
    probe_panam_turret_melee_only = { desc = "Panam Warhorse melee-only turret disarm gate: turret works with cb2079_melee_only OFF, stays in drive state with zero shots/ammo drop while ON, and re-enters mounted combat when OFF again" },
    probe_audioware_codeware_boot = { desc = "A1 Audioware/Codeware co-install boot (no -modded) with 1-sound audios.yml: RegisterEmitter 3D emitter playback, loop, Stop mid-play, pause-menu freeze/resume, ECU modal play/preview, explicit and despawn auto-unregister" },
    probe_horn_defaults_and_intercept = { desc = "M3 C1 Custom Horns: per-car defaults (Rowley DIXIE, Ozob Van/Alvarado CLOWN, MaiMai STOCK), explicit STOCK override, real [Z] intercept + stim broadcast, AIR HORN release stop & mid-hold unmount fail-safe" },
    probe_ecu_horn_selector_preview = { desc = "M3 C2 ECU Tab 2 HORN selector & [TEST HORN]: default highlight without AUTO, actionIds 57/58, bounded custom AIR HORN & 0.35s STOCK native previews, Tab 2 screenshots, and close/reopen persistence" },
    callable_seed_stage_user_edits = { desc = "F2+F5 reload-persistence batch 1: verify one-time silent Judy/Ozob seeded defaults, apply distinct ECU & horn user edits, and write callable_edits_expected.txt sidecar for b2_save_staged_slot" },
    callable_seed_verify_reload_persisted = { desc = "F2+F5 reload-persistence batch 3: after OverrideSave + ReloadSave, verify Judy & Ozob user ECU edits and explicit horn overrides survived OnRestored without overwrite" },
    probe_wheel_sizes_5tier_closeup = { desc = "F2/F7 atomic probe: verify all 5 Path A1 wheel sizes (0.65/0.85/1.00/1.10/1.25), monotonic hub Z, unlinked (3,4) persistence, and >=40% HUD-free close-ups" },
    probe_wheel_offset_200mm_closeup = { desc = "F2/F7 atomic probe: verify -50..+200mm (-10..+40) wheel offset clamps, unlinked F=+40/R=+20 persistence, coaxial DUB spinner poke, and close-ups" },
    probe_lifted_driver_seating_tpp_fpp = { desc = "F2/F7 atomic probe: measure lifted & unlinked rake driver seat/camera/rig telemetry across 5 stances with optional *ForTest bridge vector and TPP+FPP screenshots" },
    probe_wheelie_exp_30_60_mph = { desc = "F3/F8 atomic probe: verify 0..1.0s slow-start exponential 0->20->15 deg wheelie launch, 30..60 HUD mph -> 6.0 deg gradual taper, and 60 mph gravity drop with optional warm-sweep params.curve" },
    probe_nos_spatial_audio = { desc = "F3/F8 atomic probe: verify Audioware 1.12.3 3D spatial NOS boost loop & standstill purge playback on Edgerunners2079Nos emitter plus release, mid-boost unmount, and despawn cleanup" },
    probe_wheelie_sparks_capture = { desc = "F3/F8 atomic probe: verify kinematic rear-bumper wheelie sparks (visualPitch + overhang geometry, collision_back_l/r) with pure in-RAM HUD hiding and visual capture" },
    probe_aero_xmas_tape_bulbs_closeup = { desc = "F4/F9 atomic probe: verify flush duct tape & bulb-on-wire attachment on Wicker Bill (#6) and Guardrail V-Plow (#7) with pure in-RAM HUD-free close-ups" },
    probe_aero_second_spoiler_xmas = { desc = "F4/F9 atomic probe: verify simultaneous primary + 2nd-stacked-spoiler xmas lighting & 2-12 Hz flicker across (7,4), (8,5), and (3,1) with night visual QA" },
    probe_hero_body_wrap_flicker = { desc = "F4/F9 atomic probe: verify split hero car-body xmas wrap cb2079_xmas_hero_wrap_a (steady) + _b (organic 2-12 Hz flicker) with Phase B ON/OFF night shots" },
    probe_directional_collision_armor = { desc = "F5/F9 atomic probe: verify live PhysX front/rear collision armor (sp 5/6/7, sl 6/8/9, dw 5) blocks crumple & HP loss vs unarmored negative controls while preserving non-impact cb2079_hp_clamp" },
    probe_ecu_weapon_and_range_ux = { desc = "F6/F9 atomic probe: verify weapon-drawn [R] ECU open + HUD pill outside combat, +1m 4.0m proximity (3.85m pass) vs 5.5m reject, and mounted negative control" },
    probe_ecu_walk_around_mode = { desc = "F6/F9 atomic probe: verify Free-Walk / Cursor Inspect mode ([TAB]/action 59) with live WASD displacement while left-side 680x880 ECU drawer stays open (IsInMenu==false), >15m auto-close, and [ESC]/[R] reopen" }
}

local function assertTrue(cond, msg)
    if not cond then
        return false, msg
    end
    return true, nil
end

local SHARED = {
    assertTrue = assertTrue
}

local SUBMODULES = {
    "core_gameplay",
    "ecu_and_appearances",
    "visual_showcase_and_decals",
    "street_and_sidewalls",
    "pursuit_and_cyberware",
    "e2e_and_allcars_aero",
    "aero_and_hero_probes",
    "nos_and_stance_probes",
    "rg_ecu_and_driving",
    "rg_race_pursuit_cyberware",
    "fitment_probes",
    "wheel_combo_probes",
    "ws1_wheel_probes",
    "universal_wheel_size_probes",
    "persistence_probes",
    "iconic_callable_probes",
    "iconic_panam_probes",
    "story_exempt_probes",
    "audio_probes",
    "stance_m4_probes",
    "wheelie_exp_m4_probes",
    "nos_audio_m4_probes",
    "aero_xmas_m4_probes",
    "directional_armor_m4_probes",
    "ecu_ux_m4_probes"
}

local BUILDERS = {}

local function registerScenario(scName, fn)
    if type(scName) ~= "string" or scName == "" then
        error("scenarios.lua: invalid scenario name in register()")
    end
    if type(fn) ~= "function" then
        error("scenarios.lua: builder for '" .. scName .. "' must be a function")
    end
    if BUILDERS[scName] ~= nil then
        error("scenarios.lua: duplicate scenario builder '" .. scName .. "'")
    end
    BUILDERS[scName] = fn
end

for _, modName in ipairs(SUBMODULES) do
    local relPath = "scenarios/" .. modName .. ".lua"
    local chunk, loadErr = loadfile(relPath)
    if not chunk then
        error("scenarios.lua: failed to loadfile('" .. relPath .. "'): " .. tostring(loadErr))
    end
    local okExec, regFnOrErr = pcall(chunk)
    if not okExec then
        error("scenarios.lua: runtime error executing '" .. relPath .. "': " .. tostring(regFnOrErr))
    end
    if type(regFnOrErr) ~= "function" then
        error("scenarios.lua: '" .. relPath .. "' must return a register(registerFn, shared) function")
    end
    local okReg, regErr = pcall(regFnOrErr, registerScenario, SHARED)
    if not okReg then
        error("scenarios.lua: registration error in '" .. relPath .. "': " .. tostring(regErr))
    end
end

-- Fail-closed completeness validation: every catalog entry must have a registered builder
local catalogSet = {}
for _, scName in ipairs(Scenarios.catalog) do
    catalogSet[scName] = true
    if BUILDERS[scName] == nil then
        error("scenarios.lua: missing builder for catalog scenario '" .. tostring(scName) .. "'")
    end
end
for scName, _ in pairs(BUILDERS) do
    if not catalogSet[scName] then
        error("scenarios.lua: registered builder '" .. tostring(scName) .. "' is missing from Scenarios.catalog")
    end
end

function Scenarios.build(name, helpers, params)
    params = params or {}
    local builder = BUILDERS[name]
    if type(builder) == "function" then
        return builder(helpers, params)
    end
    return nil, "Unknown scenario: " .. tostring(name)
end

return Scenarios
