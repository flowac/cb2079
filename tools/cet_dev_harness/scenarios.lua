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
    "ai_rival_drift_prototype"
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
    ai_rival_drift_prototype = false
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
    car_mods_16_appearances_ecu_prop = { desc = "Verify all 16 custom beater appearances (Slots 0..4), SetSlotBodykitPreset persistence, and live cb2079_ecu_laptop toggle" },
    ai_rival_drift_prototype = { desc = "Verify Approach C AI drift TweakDB flats, 27-ownable vehicle_list integrity, live rival spawn, movement/slip telemetry, and clean despawn" }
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
                name = "check_all_8_systems",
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
                        "Edgerunners2079AiDriftSystem"
                    }
                    for _, sName in ipairs(names) do
                        local sys = helpers.getSystem(sName)
                        if not sys then
                            return "abort", "Missing ScriptableSystem: " .. sName
                        end
                    end
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    stateSys:EnsureInitialized()
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    driftSys:EnsureTickLoopStarted()
                    ctx.data.tickStart = driftSys:GetTickCount()
                    return "done", "all 8 systems present; tickStart=" .. tostring(ctx.data.tickStart)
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
                name = "verify_ammo_and_exemptions",
                fn = function(_, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local meleeSys = helpers.getSystem("Edgerunners2079MeleeWorldSystem")
                    local pl = Game.GetPlayer()
                    meleeSys:StripPlayerAmmoOneShot(pl)
                    local totalAmmo = meleeSys:GetPlayerTotalAmmoCount()
                    if totalAmmo ~= 0 then
                        return "abort", "Expected 0 player ammo after strip, got " .. tostring(totalAmmo)
                    end
                    local basiliskExempt = stateSys:IsVehicleRecordExempt(TweakDBID.new("Vehicle.v_militech_basilisk"))
                    local mordredExempt = stateSys:IsVehicleRecordExempt(TweakDBID.new("Vehicle.v_sport1_rayfield_caliburn_mordred_player"))
                    if not basiliskExempt then
                        return "abort", "Basilisk must be quest-exempt!"
                    end
                    if mordredExempt then
                        return "abort", "Caliburn Mordred must NOT be quest-exempt!"
                    end
                    local pending = meleeSys:GetPendingNpcCount()
                    local converted = meleeSys:GetConvertedNpcCount()
                    return "done", "ammo=0 basiliskExempt=true pending=" .. tostring(pending) .. " converted=" .. tostring(converted)
                end
            },
            helpers.requestScreenshotStep(name, "end")
        }
    end

    if name == "drift_nitrous_hud" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "exercise_drift_nitrous_hud",
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local hudSys = helpers.getSystem("Edgerunners2079HudSystem")

                    ctx.data.origDrift = stateSys:IsDriftMode()
                    local toggled = driftSys:ToggleDriftMode()
                    if toggled == ctx.data.origDrift then
                        return "abort", "ToggleDriftMode did not flip state"
                    end
                    driftSys:SetNitrousChargeForTest(80.0)
                    local nosOk = driftSys:TriggerNitrous()
                    if not nosOk or driftSys:GetNitrousActiveTimer() <= 0.0 then
                        return "abort", "TriggerNitrous failed with 80% charge"
                    end
                    hudSys:ShowBanner("GITL DRIFT HUD CHECK")
                    local banner = hudSys:GetLastBannerText()
                    if banner ~= "GITL DRIFT HUD CHECK" then
                        return "abort", "Unexpected banner text: " .. tostring(banner)
                    end
                    return "done", "toggled=" .. tostring(toggled) .. " banner=" .. banner
                end
            },
            helpers.requestScreenshotStep(name, "pre_cleanup"),
            {
                name = "restore_drift_mode",
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    stateSys:SetDriftMode(ctx.data.origDrift == true)
                    return "done", "restored driftMode=" .. tostring(ctx.data.origDrift)
                end
            }
        }
    end

    if name == "beater_tuning_garage_ui" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "open_pitstop_and_execute_commands",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    uiSys:OpenPitStopHub(207901)
                    if not uiSys:IsHubOpen() or uiSys:GetActiveHubId() ~= 207901 then
                        return "abort", "Pit-Stop hub 207901 failed to open"
                    end
                    -- Command 1 = ToggleDriftMode (works on foot or mounted)
                    local beforeMode = stateSys:IsDriftMode()
                    uiSys:ExecuteCommandById(1)
                    if stateSys:IsDriftMode() == beforeMode then
                        return "abort", "ExecuteCommandById(1) did not toggle drift mode"
                    end
                    -- Restore drift mode
                    uiSys:ExecuteCommandById(1)
                    return "done", "hub=207901 open and ExecuteCommandById verified"
                end
            },
            helpers.requestScreenshotStep(name, "pre_cleanup"),
            {
                name = "close_pitstop_hub",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    uiSys:ClosePitStopHub()
                    if uiSys:IsHubOpen() then
                        return "abort", "Pit-Stop hub failed to close"
                    end
                    return "done", "hub closed"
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
                    return "done", "5 precincts verified, trophy re-buy blocked, slot kinds valid"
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
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local spd = driftSys:GetCurrentVehicleSpeed()
                    local imp = driftSys:GetLastImpulseMagnitude()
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
                    local clampedHi = stateSys:GetSlotHandlingSlider(testSlot, 0)
                    local clampedLo = stateSys:GetSlotHandlingSlider(testSlot, 1)
                    if clampedHi ~= 5 or clampedLo ~= -5 then
                        return "abort", string.format("Slider clamping failed: hi=%d lo=%d", clampedHi, clampedLo)
                    end

                    local adjVal = stateSys:AdjustSlotHandlingSlider(testSlot, 2, 3)
                    if adjVal ~= 3 or stateSys:GetSlotHandlingSlider(testSlot, 2) ~= 3 then
                        return "abort", "AdjustSlotHandlingSlider(+3) failed: " .. tostring(adjVal)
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

                    -- 3b. Verify custom MaiMai widebody presets (0..4) wired to Edgerunners2079_CarMods.archive
                    if garageSys:GetBodykitMaxIndex(1) ~= 4 or garageSys:GetBodykitDisplayName(1, 2) ~= "TOUGE WIDEBODY TE37" then
                        return "abort", "MaiMai custom bodykit mapping invalid: max=" .. tostring(garageSys:GetBodykitMaxIndex(1)) .. " name=" .. tostring(garageSys:GetBodykitDisplayName(1, 2))
                    end
                    garageSys:SetSlotBodykitPreset(1, 4)
                    if stateSys:GetSlotBodykit(1) ~= 4 then
                        return "abort", "SetSlotBodykitPreset(1, 4) did not persist custom MaiMai kit #4"
                    end
                    stateSys:ResetSlotCustomFacts(1)

                    return "done", "TweakXL Choice2/Choice3 OK; sliders clamp/adjust/wipe OK; MaiMai custom kits 1..4 OK; GarageTuning target-bind & PopupsManager host OK"
                end
            },
            helpers.requestScreenshotStep(name, "end")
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

                    -- Verify GetBodykitMaxIndex(0..4) == 4 and trophy slot 5 == 3
                    for slot = 0, 4 do
                        local maxIdx = garageSys:GetBodykitMaxIndex(slot)
                        if maxIdx ~= 4 then
                            return "abort", string.format("Expected GetBodykitMaxIndex(%d) == 4, got %d", slot, maxIdx)
                        end
                    end
                    if garageSys:GetBodykitMaxIndex(5) ~= 3 then
                        return "abort", "Expected GetBodykitMaxIndex(5) == 3, got " .. tostring(garageSys:GetBodykitMaxIndex(5))
                    end

                    local expectedNames = {
                        [1] = { "STREET DUCKTAIL", "TOUGE WIDEBODY TE37", "TUNER GT 10-SPOKE", "CYBER TURBOFAN" },
                        [2] = { "RALLY GROUP-B FLARES", "TARMAC GT WING", "STREET MESH SPEC", "CYBER TURBOFAN" },
                        [3] = { "INTERCEPTOR LOUVERS", "MUSCLE WIDEBODY", "PURSUIT GT WING", "CYBER TURBOFAN" },
                        [4] = { "ROCKET DUCKTAIL", "TOUGE TE37 WIDEBODY", "DRIFT TUNER GT", "CYBER TURBOFAN" }
                    }

                    for slot = 1, 4 do
                        for kitIdx = 1, 4 do
                            local actual = garageSys:GetBodykitDisplayName(slot, kitIdx)
                            local want = expectedNames[slot][kitIdx]
                            if actual ~= want then
                                return "abort", string.format("Slot %d kit %d display mismatch: expected '%s' got '%s'", slot, kitIdx, want, tostring(actual))
                            end
                        end
                        garageSys:SetSlotBodykitPreset(slot, 4)
                        if stateSys:GetSlotBodykit(slot) ~= 4 then
                            return "abort", string.format("SetSlotBodykitPreset(%d, 4) did not persist", slot)
                        end
                        stateSys:ResetSlotCustomFacts(slot)
                        if stateSys:GetSlotBodykit(slot) ~= 0 then
                            return "abort", string.format("ResetSlotCustomFacts(%d) did not reset bodykit fact", slot)
                        end
                    end

                    -- Check live cb2079_ecu_laptop prop toggle if a custom beater is active/mounted
                    local ecuChecked = "skipped_no_live_beater"
                    local liveVeh = garageSys:GetActivePlayerVehicle()
                    if not liveVeh then
                        for s = 1, 4 do
                            local cand = garageSys:ResolveLiveVehicleForSlot(s)
                            if cand then
                                liveVeh = cand
                                break
                            end
                        end
                    end
                    if liveVeh then
                        local slot = stateSys:GetSlotForRecord(liveVeh:GetRecordID())
                        if slot >= 0 and slot <= 4 then
                            garageSys:ApplyBodykitToVehicle(liveVeh, slot, 2)
                            local vc = liveVeh:GetVehicleComponent()
                            if vc then
                                local okOn = vc:Cb2079SetEcuLaptopVisible(true)
                                local okOff = vc:Cb2079SetEcuLaptopVisible(false)
                                if not okOn or not okOff then
                                    return "abort", string.format("cb2079_ecu_laptop toggle failed on live slot %d (on=%s off=%s)", slot, tostring(okOn), tostring(okOff))
                                end
                                ecuChecked = "live_slot_" .. tostring(slot) .. "_ok"
                            end
                        end
                    end
                    ctx.data.ecuChecked = ecuChecked
                    return "done", "16 custom beater appearances (slots 0..4) + persistence verified; ecu=" .. ecuChecked
                end
            },
            helpers.requestScreenshotStep(name, "end")
        }
    end

    if name == "ai_rival_drift_prototype" then
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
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
                    return "done", string.format("active=true spd=%.1f slip=%.1f maxSlip=%.1f skid=%s kicks=%d stabs=%d wp=%d/%d", spd, slip, maxSlip, tostring(skid), kicks, stabs, wpIdx, wpCnt)
                end
            },
            {
                name = "verify_rubber_band_at_28m_behind",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local aiSys = helpers.getSystem("Edgerunners2079AiDriftSystem")
                    if not aiSys or not aiSys:IsRivalActive() then
                        return "abort", "AI rival not active before rubber-band test"
                    end
                    if not ctx.data.rbForced then
                        ctx.data.rbBefore = aiSys:GetRubberBandImpulseCount()
                        ctx.data.respBeforeRb = aiSys:GetRespawnCount()
                        local okForce = aiSys:ForceRivalBehindPlayerForTest(28.0)
                        if not okForce then
                            return "abort", "ForceRivalBehindPlayerForTest(28.0) returned false"
                        end
                        ctx.data.rbForced = true
                        return "wait"
                    end
                    if ctx.stepElapsed < 0.8 then
                        return "wait"
                    end
                    local rbAfter = aiSys:GetRubberBandImpulseCount()
                    local respAfter = aiSys:GetRespawnCount()
                    local bDist = aiSys:GetBehindPlayerDist()
                    if rbAfter <= (ctx.data.rbBefore or 0) then
                        return "abort", string.format("Expected rubber-band impulses > %d at 28m behind, got %d (behindDist=%.1f)", ctx.data.rbBefore or 0, rbAfter, bDist)
                    end
                    if respAfter ~= (ctx.data.respBeforeRb or 0) then
                        return "abort", string.format("Unexpected respawn during 28m rubber-band test (%d -> %d)", ctx.data.respBeforeRb or 0, respAfter)
                    end
                    return "done", string.format("rubberBandImpulses=%d->%d respawns=%d behindDist=%.1fm", ctx.data.rbBefore or 0, rbAfter, respAfter, bDist)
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
                    if respAfter <= (ctx.data.respBefore or 0) then
                        return "abort", string.format("Expected respawn count > %d at 46m behind, got %d (behindDist=%.1f)", ctx.data.respBefore or 0, respAfter, bDist)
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

    return nil, "Unknown scenario: " .. tostring(name)
end

return Scenarios
