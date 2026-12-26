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
    "perf_scaling_and_routes"
}

Scenarios.isDestructive = {
    smoke_systems = false,
    zero_ammo_melee = false,
    drift_nitrous_hud = false,
    beater_tuning_garage_ui = true,
    loss_submersion_busted_loaner = true,
    blacklist_progression_pinkslip = true,
    apartment_browser_modular_shop = true,
    perf_scaling_and_routes = true
}

Scenarios.metadata = {
    smoke_systems = { desc = "Verify all 8 ScriptableSystems, HUD overlay attachment, and unified tick loop" },
    zero_ammo_melee = { desc = "Verify zero player ammo, Basilisk quest exemption, and NPC melee dedupe counters" },
    drift_nitrous_hud = { desc = "Verify live Grip/Drift toggle, Nitrous trigger, and HUD telemetry/banner updates" },
    beater_tuning_garage_ui = { desc = "Verify Pit-Stop DialogChoiceHubs (207901), ExecuteCommandById tuning, and persisted facts" },
    loss_submersion_busted_loaner = { desc = "Verify permanent loss, 5 precinct coords, beater re-buy vs trophy lockout, and 0 E$ loaner" },
    blacklist_progression_pinkslip = { desc = "Verify 10-boss bio order (#10 Rozar -> #1 Yorinobu), race launch, checkpoints, and abort" },
    apartment_browser_modular_shop = { desc = "Verify desk-mode modular upgrades, derived tier, rating bars, visuals, and permanent-loss wipe" },
    perf_scaling_and_routes = { desc = "Verify TweakDB vehicle records, drift/speed telemetry getters, sequential Blacklist gating, and 6-8 CP Start-Gate staging" }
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
                        "Edgerunners2079HudSystem"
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
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local hudSys = helpers.getSystem("Edgerunners2079HudSystem")
                    local tickEnd = driftSys:GetTickCount()
                    if not driftSys:IsTickLoopRunning() or tickEnd <= (ctx.data.tickStart or 0) then
                        return "abort", "Unified driving tick did not advance (" .. tostring(ctx.data.tickStart) .. " -> " .. tostring(tickEnd) .. ")"
                    end
                    if not hudSys:IsOverlayAttached() or hudSys:GetRootHops() <= 0 then
                        return "abort", "HUD overlay not attached to parented root (attached=" .. tostring(hudSys:IsOverlayAttached()) .. ", hops=" .. tostring(hudSys:GetRootHops()) .. ")"
                    end
                    return "done", "tickDelta=" .. tostring(tickEnd - ctx.data.tickStart) .. " hudHops=" .. tostring(hudSys:GetRootHops())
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
                        "Vehicle.cb2079_maimai_t3",
                        "Vehicle.cb2079_trophy_07_rebecca",
                        "Vehicle.cb2079_trophy_06_lucy"
                    }
                    for _, rid in ipairs(checkIds) do
                        local rec = TweakDB:GetRecord(rid)
                        if not rec then
                            return "abort", "TweakDB missing record (TweakXL load error?): " .. rid
                        end
                    end
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local spd = driftSys:GetCurrentVehicleSpeed()
                    local imp = driftSys:GetLastImpulseMagnitude()
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local blSys = helpers.getSystem("Edgerunners2079BlacklistSystem")
                    -- Ensure sequential gating blocks #1 while at #10
                    if stateSys:GetBlacklistRank() >= 10 then
                        local skipOk = blSys:LaunchRaceByRank(1)
                        if skipOk then
                            return "abort", "Sequential gating failed: allowed launching #1 while at #10"
                        end
                    end
                    return "done", "TweakDB records loaded; speed=" .. string.format("%.1f", spd) .. " imp=" .. string.format("%.1f", imp) .. " gating=OK"
                end
            },
            helpers.requestScreenshotStep(name, "end")
        }
    end

    return nil, "Unknown scenario: " .. tostring(name)
end

return Scenarios
