-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (core_gameplay)
-- Loaded via loadfile("scenarios/core_gameplay.lua") by scenarios.lua.

return function(register, shared)
    local assertTrue = shared.assertTrue

    register("smoke_systems", function(helpers, params)
        local name = "smoke_systems"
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
    end)

    register("zero_ammo_melee", function(helpers, params)
        local name = "zero_ammo_melee"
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
    end)

    register("drift_nitrous_hud", function(helpers, params)
        local name = "drift_nitrous_hud"
        return {
            helpers.waitGameplayReadyStep("wait_ready", 3.0),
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
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys then return "abort", "Missing GarageTuningSystem" end
                    if not ctx.data.hudPreClean then
                        ctx.data.hudPreClean = true
                        if uiSys then
                            if uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
                            if uiSys:IsHubOpen() then uiSys:ClosePitStopHub() end
                        end
                        if driftSys then
                            driftSys:StopNosWheelie()
                            driftSys:StopNosPurge()
                            driftSys:ReleaseNitrousHold()
                            driftSys:SetTestBurnoutInputs(false)
                        end
                        if pursuitSys then pursuitSys:ClearWantedLevelForTest() end
                        local mounted = pl and pl:GetMountedVehicle() or nil
                        if mounted then
                            mounted:ForceBrakesUntilStoppedOrFor(0.01)
                            garageSys:UnmountPlayerFromVehicle(mounted)
                        end
                        garageSys:ClearEcuTargetVehicle()
                        garageSys:DespawnShowcaseVehicle(1)
                        garageSys:DespawnShowcaseVehicle(3)
                        ctx.data.hudVeh = nil
                        return "wait"
                    end
                    if ctx.stepElapsed < 0.5 then return "wait" end
                    if not garageSys:PrepareShowcaseStage() then
                        return "abort", "PrepareShowcaseStage() failed for drift_nitrous_hud"
                    end
                    return "done", "open-road stage prepared after UI, vehicle, brake, and wanted cleanup"
                end
            },
            helpers.waitGameplayReadyStep("wait_hud_stage_settle", 3.0),
            {
                name = "spawn_and_mount_for_hud_nos_bar",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not pl then
                        return "abort", "Missing GarageTuningSystem, StateSystem, or player"
                    end
                    if not ctx.data.hudVehSpawned then
                        ctx.data.hudVehSpawned = true
                        if not garageSys:SpawnBeaterForShowcase(1) then
                            return "abort", "SpawnBeaterForShowcase(1) failed for HUD NOS bar test"
                        end
                        return "wait"
                    end
                    local v = ctx.data.hudVeh
                    if not v or not v:IsAttached() then
                        v = garageSys:ResolveLiveVehicleForSlot(1)
                        if not v or not v:IsAttached() or stateSys:GetSlotForRecord(v:GetRecordID()) ~= 1 then
                            local latest = garageSys:GetLastAttachedVehicle()
                            if latest and latest:IsAttached() and stateSys:GetSlotForRecord(latest:GetRecordID()) == 1 then
                                v = latest
                            end
                        end
                    end
                    if v and v:IsAttached() and stateSys:GetSlotForRecord(v:GetRecordID()) == 1 then
                        ctx.data.hudVeh = v
                        if not ctx.data.hudVehStaged then
                            ctx.data.hudVehStaged = true
                            ctx.data.hudVehAttachT = ctx.stepElapsed
                            garageSys:StageShowcaseVehicle(v, 1, 0, 4.0, 0.0)
                            v:ForceBrakesUntilStoppedOrFor(15.0)
                            return "wait"
                        end
                        if (ctx.stepElapsed - ctx.data.hudVehAttachT) < 3.0 then return "wait" end
                        if not ctx.data.hudMountReq then
                            ctx.data.hudMountReq = true
                            ctx.data.hudMountReqT = ctx.stepElapsed
                            v:ForceBrakesUntilStoppedOrFor(0.01)
                            garageSys:MountPlayerInVehicle(v)
                            return "wait"
                        end
                        local mounted = pl:GetMountedVehicle()
                        if mounted and v:IsPlayerDriver() then
                            return "done", "mounted MaiMai for live driving HUD + NOS bar capture"
                        end
                        if not ctx.data.hudMountRetried and (ctx.stepElapsed - ctx.data.hudMountReqT) >= 3.0 then
                            ctx.data.hudMountRetried = true
                            garageSys:MountPlayerInVehicle(v)
                        end
                        return "wait"
                    end
                    if not ctx.data.hudSpawnRetried and ctx.stepElapsed >= 6.0 then
                        ctx.data.hudSpawnRetried = true
                        garageSys:DespawnShowcaseVehicle(1)
                        if not garageSys:SpawnBeaterForShowcase(1) then
                            return "abort", "SpawnBeaterForShowcase(1) retry failed for HUD NOS bar test"
                        end
                    end
                    return "wait"
                end
            },
            helpers.waitDelayStep("wait_hud_mount_settle", 3.0),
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
    end)

    register("beater_tuning_garage_ui", function(helpers, params)
        local name = "beater_tuning_garage_ui"
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prepare_pitstop_stage",
                timeoutSec = 12.0,
                fn = function(_, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    garageSys:PrepareShowcaseLotStage()
                    stateSys:ResetSlotCustomFacts(1)
                    stateSys:AwardMoney(5000)
                    return "done", "Teleported to Pit-Stop parking-lot showcase stage"
                end
            },
            helpers.waitGameplayReadyStep("wait_post_stage_teleport", 2.5),
            {
                name = "settle_pitstop_stage",
                timeoutSec = 18.0,
                fn = function(ctx, _)
                    if helpers.isPreGameNow() or helpers.isInMenuNow() then
                        ctx.data.pitstopSim0 = nil
                        return "wait"
                    end
                    local simNow = helpers.getSimTimeSec()
                    if simNow <= 0.0 then return "wait" end
                    if not ctx.data.pitstopSim0 then
                        ctx.data.pitstopSim0 = simNow
                        return "wait"
                    end
                    if (simNow - ctx.data.pitstopSim0) < 1.0 then
                        return "wait"
                    end
                    return "done", string.format("Post-teleport streaming settled (simDelta=%.2fs)", simNow - ctx.data.pitstopSim0)
                end
            },
            {
                name = "prepare_pitstop_stage_and_spawn_maimai",
                timeoutSec = 18.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    if not ctx.data.pitstopSpawned then
                        ctx.data.pitstopSpawned = true
                        if not garageSys:SpawnBeaterForShowcase(1) then
                            return "abort", "SpawnBeaterForShowcase(1) failed for Pit-Stop UI test"
                        end
                        return "wait"
                    end
                    if not ctx.data.pitstopRetried and ctx.stepElapsed >= 7.0 then
                        ctx.data.pitstopRetried = true
                        garageSys:SpawnBeaterForShowcase(1)
                    end
                    local v = garageSys:ResolveLiveVehicleForSlot(1)
                    if not v or not v:IsAttached() then
                        local la = garageSys:GetLastAttachedVehicle()
                        if la and la:IsAttached() and stateSys:GetSlotForRecord(la:GetRecordID()) == 1 then
                            v = la
                        end
                    end
                    if v and v:IsAttached() and stateSys:GetSlotForRecord(v:GetRecordID()) == 1 then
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
    end)

    register("loss_submersion_busted_loaner", function(helpers, params)
        local name = "loss_submersion_busted_loaner"
        return {
            helpers.waitGameplayReadyStep("wait_ready", 3.0),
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
                    if not garageSys or not garageSys:PrepareShowcaseLotStage() then
                        return "abort", "PrepareShowcaseLotStage failed for HP clamp test"
                    end
                    return "done", "parking-lot stage prepared for live HP clamp smoke/fire test"
                end
            },
            helpers.waitGameplayReadyStep("wait_hp_stage_settle", 3.0),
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
            helpers.waitDelayStep("wait_hp_beater_stream", 3.0),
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
                name = "prepare_unowned_npc_open_road",
                fn = function(_, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not garageSys or not garageSys:PrepareShowcaseStage() then
                        return "abort", "PrepareShowcaseStage failed for unowned NPC road spawn"
                    end
                    helpers.setTrafficSuppressed(false)
                    return "done", "open-road stage prepared with native Prevention/traffic spawning enabled"
                end
            },
            helpers.waitGameplayReadyStep("wait_unowned_npc_road_settle", 3.0),
            {
                name = "spawn_unowned_npc_car_for_hp_diff",
                timeoutSec = 30.0,
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    if not pl or not exEntitySpawner or not exEntitySpawner.SpawnRecord then
                        return "abort", "Missing player or exEntitySpawner for unowned HP differential probe"
                    end
                    if not ctx.data.unownedSpawnReq then
                        local rec = "Vehicle.v_standard2_archer_quartz"
                        if not TweakDB:GetRecord(TweakDBID.new(rec)) then
                            rec = "Vehicle.v_standard2_makigai_maimai"
                        end
                        local pp = pl:GetWorldPosition()
                        local pf = pl:GetWorldForward()
                        local xf = WorldTransform.new()
                        WorldTransform.SetPosition(xf, Vector4.new(pp.x + pf.x * 8.0, pp.y + pf.y * 8.0, pp.z + 0.15, 1.0))
                        WorldTransform.SetOrientation(xf, pl:GetWorldOrientation())
                        local okSp, eid = pcall(function() return exEntitySpawner.SpawnRecord(rec, xf) end)
                        if not okSp or not eid then
                            return "abort", "exEntitySpawner failed to spawn unowned NPC car: " .. tostring(rec)
                        end
                        ctx.data.unownedSpawnReq = true
                        ctx.data.unownedEid = eid
                        ctx.data.unownedRec = rec
                        return "wait"
                    end
                    local npcVeh = ctx.data.unownedNpcVeh
                    if not npcVeh or not npcVeh:IsAttached() then
                        npcVeh = Game.FindEntityByID(ctx.data.unownedEid)
                        if npcVeh and npcVeh:IsAttached() then
                            ctx.data.unownedNpcVeh = npcVeh
                            ctx.data.unownedAttachT = ctx.stepElapsed
                            npcVeh:TurnEngineOn(false)
                            npcVeh:ForceBrakesUntilStoppedOrFor(15.0)
                        end
                        return "wait"
                    end
                    if not ctx.data.unownedAttachT then ctx.data.unownedAttachT = ctx.stepElapsed end
                    local el = ctx.stepElapsed - ctx.data.unownedAttachT
                    if el < 3.0 then
                        npcVeh:ForceBrakesUntilStoppedOrFor(15.0)
                        return "wait"
                    end
                    return "done", string.format("Unowned NPC car %s attached and streamed %.2fs for HP differential test", tostring(ctx.data.unownedRec), el)
                end
            },
            helpers.waitDelayStep("wait_unowned_npc_stream", 3.0),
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
                    if exEntitySpawner and exEntitySpawner.Despawn then
                        pcall(function() exEntitySpawner.Despawn(v) end)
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
    end)

    register("blacklist_progression_pinkslip", function(helpers, params)
        local name = "blacklist_progression_pinkslip"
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
    end)

    register("apartment_browser_modular_shop", function(helpers, params)
        local name = "apartment_browser_modular_shop"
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
    end)

    register("perf_scaling_and_routes", function(helpers, params)
        local name = "perf_scaling_and_routes"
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
    end)

end
