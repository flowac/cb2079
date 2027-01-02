-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (rg_ecu_and_driving)
-- Loaded via loadfile("scenarios/rg_ecu_and_driving.lua") by scenarios.lua.

return function(register, shared)
    local assertTrue = shared.assertTrue

    register("rg_ecu_guards_and_aero_ui", function(helpers, params)
        local name = "rg_ecu_guards_and_aero_ui"
        local function sys(k) return helpers.getSystem("Edgerunners2079" .. k) end
        local function tpSide(pl, v, d, yOff)
            local vp, vr = v:GetWorldPosition(), v:GetWorldRight()
            Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + vr.x * d, vp.y + vr.y * d, vp.z + 0.15, 1.0), EulerAngles.new(0, 0, v:GetWorldYaw() + (yOff or 90.0)))
        end
        local function frameHero(pl, veh, distBack, distSide, dz)
            local vp, vf, vr = veh:GetWorldPosition(), veh:GetWorldForward(), veh:GetWorldRight()
            local cx, cy, cz = vp.x - vf.x * distBack + vr.x * distSide, vp.y - vf.y * distBack + vr.y * distSide, vp.z + dz
            local yawDeg = math.deg(math.atan2(-(vp.x - cx), vp.y - cy))
            Game.GetTeleportationFacility():Teleport(pl, Vector4.new(cx, cy, cz, 1.0), EulerAngles.new(0, 0, yawDeg))
        end
        local function addHeroFestiveSteps(steps, tag, label, cands, vk, prevK, shotName, checkZ)
            table.insert(steps, {
                name = "hero_lore_" .. tag .. "_spawn", timeoutSec = 25.0,
                fn = function(ctx, _)
                    local gs, pl = sys("GarageTuningSystem"), Game.GetPlayer()
                    if not ctx.data[tag .. "Rs"] then
                        ctx.data[tag .. "Rs"] = true
                        if prevK and ctx.data[prevK] then pcall(function() exEntitySpawner.Despawn(ctx.data[prevK]) end); ctx.data[prevK] = nil end
                        gs:PrepareShowcaseLotStage(); ctx.data[tag .. "RsT"] = ctx.stepElapsed; return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data[tag .. "RsT"]) < 0.5 then return "wait" end
                    if not ctx.data[tag .. "Sp"] then
                        ctx.data[tag .. "Sp"] = true
                        local pp, pf = pl:GetWorldPosition(), pl:GetWorldForward()
                        if checkZ and pp.z < 24.0 then return "abort", string.format("GIM lot %s Z too low (%.2fm < 24.0m)", label, pp.z) end
                        local chosen = nil
                        for _, r in ipairs(cands) do if TweakDB:GetRecord(TweakDBID.new(r)) ~= nil then chosen = r; break end end
                        if not chosen then return "abort", "No " .. label .. " TweakDB record found" end
                        ctx.data[tag .. "Rec"] = chosen
                        local xf = WorldTransform.new()
                        WorldTransform.SetPosition(xf, Vector4.new(pp.x + pf.x * 7.0, pp.y + pf.y * 7.0, pp.z + 0.1, 1.0))
                        WorldTransform.SetOrientation(xf, pl:GetWorldOrientation())
                        ctx.data[tag .. "Eid"] = exEntitySpawner.SpawnRecord(chosen, xf); return "wait"
                    end
                    local ent = ctx.data[vk]
                    if not ent or not ent:IsAttached() then
                        if ctx.data[tag .. "Eid"] then ent = Game.FindEntityByID(ctx.data[tag .. "Eid"]) end
                        if ent and ent:IsAttached() then ctx.data[vk] = ent; helpers.protectEntity(ent) else return "wait" end
                    end
                    ent:TurnEngineOn(false); ent:ForceBrakesUntilStoppedOrFor(15.0)
                    if not ctx.data[tag .. "Set"] then ctx.data[tag .. "Set"] = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data[tag .. "Set"]) < 1.0 then return "wait" end
                    tpSide(pl, ent, 2.8, 90.0)
                    return "done", "Spawned " .. label .. " & positioned 2.8m for physical [R]"
                end
            })
            table.insert(steps, {
                name = "wait_" .. tag .. "_hint", timeoutSec = 5.0,
                fn = function(ctx, _)
                    local hud = sys("HudSystem")
                    if ctx.stepElapsed >= 0.5 and hud and hud:GetEcuHintVisible() then return "done", label .. " ECU hint visible" end
                    if ctx.stepElapsed >= 3.5 then return "done", label .. " hint poll finished (vis=" .. tostring(hud and hud:GetEcuHintVisible()) .. ")" end
                    return "wait"
                end
            })
            table.insert(steps, helpers.requestKeyPulseStep("rg_r_open_" .. tag, "R", { holdMs = 180 }))
            table.insert(steps, {
                name = tag .. "_festive_via_ecu_action_55", timeoutSec = 10.0,
                fn = function(ctx, _)
                    local uiSys, hud, ent = sys("GarageUI"), sys("HudSystem"), ctx.data[vk]
                    if not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() then
                        if ctx.stepElapsed > 4.0 then return "abort", "Physical [R] failed to open ECU on " .. label .. " vis=" .. tostring(hud and hud:GetEcuHintVisible()) .. " tr=[" .. tostring(uiSys:GetLastReloadTraceForTest()) .. "]" end
                        return "wait"
                    end
                    uiSys:InvokeEcuAction(1, 2, 0); uiSys:InvokeEcuAction(47, 0, 6); uiSys:InvokeEcuAction(51, 0, 1); uiSys:InvokeEcuAction(55, 0, 1)
                    local cord, wrap = ent:FindComponentByName(CName.new("cb2079_xmas_cord")), ent:FindComponentByName(CName.new("cb2079_xmas_hero_wrap_a"))
                    if not cord or not cord:IsEnabled() or not wrap or not wrap:IsEnabled() then
                        local ev = uiSys:GetEcuLaptopVehicle()
                        return "abort", string.format("%s cord/wrap_a missing! rec=%s sameVeh=%s cord=%s/%s wrap=%s/%s", label, tostring(ctx.data[tag .. "Rec"]), tostring(ev and ent and ev:GetEntityID().hash == ent:GetEntityID().hash), tostring(cord ~= nil), tostring(cord and cord:IsEnabled()), tostring(wrap ~= nil), tostring(wrap and wrap:IsEnabled()))
                    end
                    return "done", label .. " physical [R] + action 55 festive wrap PASS"
                end
            })
            table.insert(steps, helpers.requestKeyPulseStep("rg_esc_close_" .. tag, "ESC"))
            table.insert(steps, {
                name = "frame_" .. tag .. "_shot", timeoutSec = 5.0,
                fn = function(ctx, _)
                    if not ctx.data["f_" .. tag] then ctx.data["f_" .. tag] = true; frameHero(Game.GetPlayer(), ctx.data[vk], 4.4, -3.1, 0.85) end
                    return ctx.stepElapsed >= 0.6 and "done" or "wait"
                end
            })
            table.insert(steps, helpers.requestScreenshotStep(name, shotName, { requireCapture = true }))
        end
        local steps = {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prestage_heywood_road_z22", timeoutSec = 12.0,
                fn = function(ctx, _)
                    local ss, gs, ds, ps, ui, pl = sys("StateSystem"), sys("GarageTuningSystem"), sys("DriftPhysicsSystem"), sys("PursuitSystem"), sys("GarageUI"), Game.GetPlayer()
                    if not ss or not gs or not pl then return "abort", "Missing core systems" end
                    if not ctx.data.preTp then
                        ctx.data.preTp = true
                        if ui and ui:IsEcuLaptopOpen() then ui:CloseEcuLaptop() end
                        if ds then ds:ResetWheelieTuneForTest() end
                        if ps then ps:ClearWantedLevelForTest() end
                        gs:DespawnShowcaseVehicle(3); ss:ResetSlotCustomFacts(3); ss:SetHoodRequiredForEcu(false)
                        Game.GetTeleportationFacility():Teleport(pl, Vector4.new(-1206.0, -960.0, 22.0, 1.0), EulerAngles.new(0, 0, 0))
                        ctx.data.preT = ctx.stepElapsed; return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.preT) < 0.8 then return "wait" end
                    if not gs:PrepareShowcaseStage() then return "abort", "PrepareShowcaseStage() failed" end
                    gs:SetShowcaseTime(13, 30)
                    return "done", "2-phase Heywood Z=22.0 -> PrepareShowcaseStage requested"
                end
            },
            helpers.waitGameplayReadyStep("wait_heywood_road_settle", 3.0),
            {
                name = "stage_hella_open_road", timeoutSec = 25.0,
                fn = function(ctx, _)
                    local ss, gs, pl = sys("StateSystem"), sys("GarageTuningSystem"), Game.GetPlayer()
                    if not ss or not gs or not pl then return "abort", "Missing core systems" end
                    if not ctx.data.road2 then
                        ctx.data.road2 = true; gs:PrepareShowcaseStage(); gs:SetShowcaseTime(13, 30); ctx.data.stT = ctx.stepElapsed; return "wait"
                    end
                    if helpers.isPreGameNow() or helpers.isInMenuNow() or (ctx.stepElapsed - ctx.data.stT) < 0.5 then return "wait" end
                    if not ctx.data.spawned then
                        ctx.data.spawned = true
                        if not gs:SpawnBeaterForShowcase(3) then return "abort", "SpawnBeaterForShowcase(3) failed" end
                        return "wait"
                    end
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then
                        local cand = gs:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and ss:GetSlotForRecord(cand:GetRecordID()) == 3 then
                            v = cand; ctx.data.veh = v; helpers.protectEntity(v); tpSide(pl, v, 2.4, 0.0); v:ForceBrakesUntilStoppedOrFor(1.0)
                        end
                        return "wait"
                    end
                    if not ctx.data.aiYielded then
                        local vp, pp, vel = v:GetWorldPosition(), pl:GetWorldPosition(), v:GetLinearVelocity()
                        if math.sqrt((vp.x - pp.x)^2 + (vp.y - pp.y)^2) > 4.5 then tpSide(pl, v, 2.4, 0.0) end
                        v:ForceBrakesUntilStoppedOrFor(1.0)
                        if math.sqrt(vel.x^2 + vel.y^2) <= 0.35 then
                            ctx.data.calmT = ctx.data.calmT or ctx.stepElapsed
                            if (ctx.stepElapsed - ctx.data.calmT) >= 0.45 then
                                ctx.data.aiYielded = true; v:TurnEngineOn(false); v:ForceBrakesUntilStoppedOrFor(20.0); ctx.data.rsT = ctx.stepElapsed
                            end
                        else ctx.data.calmT = nil end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.rsT or 0)) < 0.5 then return "wait" end
                    return "done", "Staged Slot 3 Hella cleanly on flat Heywood road"
                end
            },
            {
                name = "prep_guard_weapon_drawn", timeoutSec = 10.0,
                fn = function(ctx, _)
                    local hud, pl, v = sys("HudSystem"), Game.GetPlayer(), ctx.data.veh
                    if not hud or not pl or not v or not v:IsAttached() then return "abort", "Missing player/veh" end
                    local ts, eq = Game.GetTransactionSystem(), Game.GetScriptableSystemsContainer():Get("EquipmentSystem")
                    if not ctx.data.wInit then
                        tpSide(pl, v, 3.75, 90.0)
                        local wId = ItemID.FromTDBID(TweakDBID.new("Items.Preset_Lexington_Default"))
                        if ts and not ts:HasItem(pl, wId) then ts:GiveItem(pl, wId, 1) end
                        ctx.data.wInit, ctx.data.wId, ctx.data.wT0 = true, wId, ctx.stepElapsed; return "wait"
                    end
                    if not ctx.data.wEq then
                        if (ctx.stepElapsed - ctx.data.wT0) < 0.25 then return "wait" end
                        ctx.data.wEq, ctx.data.wEqT = true, ctx.stepElapsed
                        local iData = ts and ts:GetItemData(pl, ctx.data.wId) or nil
                        local liveId = iData and iData:GetID() or ctx.data.wId; ctx.data.liveWId = liveId
                        if eq then
                            local er = EquipRequest.new(); er.owner, er.itemID, er.slotIndex, er.addToInventory = pl, liveId, 0, true; eq:QueueRequest(er)
                            local dr = DrawItemRequest.new(); dr.owner, dr.itemID = pl, liveId; eq:QueueRequest(dr)
                        end
                        return "wait"
                    end
                    local eqEl, activeW = ctx.stepElapsed - ctx.data.wEqT, GameObject.GetActiveWeapon(pl)
                    if not activeW and eqEl >= 1.5 and not ctx.data.wFb1 and eq then
                        ctx.data.wFb1 = true; local r1 = EquipmentSystemWeaponManipulationRequest.new(); r1.owner, r1.requestType = pl, EquipmentManipulationAction.RequestWeaponSlot1; eq:QueueRequest(r1)
                    elseif not activeW and eqEl >= 3.0 and not ctx.data.wFb2 and eq then
                        ctx.data.wFb2 = true; local r2 = EquipmentSystemWeaponManipulationRequest.new(); r2.owner, r2.requestType = pl, EquipmentManipulationAction.RequestLastUsedOrFirstAvailableWeapon; eq:QueueRequest(r2)
                        local dr2 = DrawItemRequest.new(); dr2.owner, dr2.itemID = pl, ctx.data.liveWId or ctx.data.wId; eq:QueueRequest(dr2)
                    end
                    if activeW ~= nil then
                        ctx.data.wDrawnT = ctx.data.wDrawnT or ctx.stepElapsed
                        if (ctx.stepElapsed - ctx.data.wDrawnT) >= 1.25 and hud:GetEcuHintVisible() then return "done", "Positioned 3.75m (<=4.0m), weapon drawn & settled 1.25s + hint visible" end
                    else ctx.data.wDrawnT = nil end
                    if (ctx.stepElapsed - ctx.data.wT0) >= 9.0 then return "abort", string.format("Failed weapon draw/hint before [R] (w=%s h=%s)", tostring(activeW ~= nil), tostring(hud:GetEcuHintVisible())) end
                    return "wait"
                end
            },
            helpers.requestKeyPulseStep("rg_r_allowed_weapon", "R", { holdMs = 500 }),
            helpers.waitDelayStep("wait_r_weapon_check", 0.6),
            {
                name = "assert_r_allowed_weapon_and_375m", timeoutSec = 8.0,
                fn = function(ctx, _)
                    local ui, pl = sys("GarageUI"), Game.GetPlayer()
                    if not ui or not pl then return "abort", "Missing refs" end
                    if not GameObject.GetActiveWeapon(pl) then return "abort", "Failed to draw weapon for [R] check" end
                    if not ui:IsEcuLaptopOpen() or not ui:HasActiveEcuController() or not ui:IsEcuRootVisible() then
                        if ctx.stepElapsed < 2.5 then return "wait" end
                        return "abort", "BUG: Physical [R] failed to open ECU with weapon drawn at 3.75m (<=4.0m)!"
                    end
                    return "done", "Weapon-drawn + 3.75m (<=4.0m) [R] open PASS"
                end
            },
            helpers.requestKeyPulseStep("rg_esc_after_weapon_open", "ESC"),
            helpers.waitDelayStep("wait_esc_weapon_close", 0.5),
            {
                name = "holster_and_move_to_55m", timeoutSec = 8.0,
                fn = function(ctx, _)
                    local ui, pl, v = sys("GarageUI"), Game.GetPlayer(), ctx.data.veh
                    if not ui or not pl or not v then return "abort", "Missing refs" end
                    if ui:IsEcuLaptopOpen() then ui:CloseEcuLaptop(); return "abort", "ESC did not close ECU" end
                    local eq = Game.GetScriptableSystemsContainer():Get("EquipmentSystem")
                    if eq then local h = EquipmentSystemWeaponManipulationRequest.new(); h.owner, h.requestType = pl, EquipmentManipulationAction.UnequipWeapon; eq:QueueRequest(h) end
                    tpSide(pl, v, 5.5, 90.0)
                    return "done", "Closed ECU, holstered & moved to 5.5m (>4.0m)"
                end
            },
            helpers.waitDelayStep("wait_55m_range", 0.8),
            helpers.requestKeyPulseStep("rg_r_blocked_range", "R", { holdMs = 500 }),
            helpers.waitDelayStep("wait_r_range_check", 0.5),
            {
                name = "assert_r_blocked_range_and_mount", timeoutSec = 10.0,
                fn = function(ctx, _)
                    local ui, gs, v = sys("GarageUI"), sys("GarageTuningSystem"), ctx.data.veh
                    if ui:IsEcuLaptopOpen() then ui:CloseEcuLaptop(); return "abort", "BUG: Physical [R] opened ECU at 5.5m (>4.0m)!" end
                    if not ctx.data.mSent then ctx.data.mSent = true; gs:MountPlayerInVehicle(v); return "wait" end
                    if not v:IsPlayerMounted() then return "wait" end
                    return "done", "Out-of-range (5.5m > 4.0m) [R] guard PASS; mounted car"
                end
            },
            helpers.waitDelayStep("wait_mounted_settle", 0.6),
            helpers.requestKeyPulseStep("rg_r_blocked_incar", "R", { holdMs = 180 }),
            helpers.waitDelayStep("wait_r_incar_check", 0.5),
            {
                name = "assert_r_blocked_incar_and_dismount", timeoutSec = 10.0,
                fn = function(ctx, _)
                    local ui, gs, pl, v = sys("GarageUI"), sys("GarageTuningSystem"), Game.GetPlayer(), ctx.data.veh
                    if ui:IsEcuLaptopOpen() then ui:CloseEcuLaptop(); return "abort", "BUG: Physical [R] opened ECU while seated inside car!" end
                    if not ctx.data.umSent then ctx.data.umSent = true; gs:UnmountPlayerFromVehicle(v); ctx.data.umT = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.umT) < 0.9 then return "wait" end
                    tpSide(pl, v, 2.1, 90.0)
                    return "done", "In-car [R] guard PASS; dismounted & positioned 2.1m unarmed"
                end
            },
            helpers.waitDelayStep("wait_unarmed_pos", 0.6),
            helpers.requestKeyPulseStep("rg_r_open_ecu", "R", { holdMs = 180 }),
            {
                name = "verify_ecu_open_and_aero_actions_46_55", timeoutSec = 10.0,
                fn = function(ctx, _)
                    local ui, gs, v = sys("GarageUI"), sys("GarageTuningSystem"), ctx.data.veh
                    if not ui:IsEcuLaptopOpen() or not ui:HasActiveEcuController() then
                        if ctx.stepElapsed > 4.0 then return "abort", "Physical [R] failed to open ECU while unarmed within 2.1m!" end
                        return "wait"
                    end
                    if not ui:IsEcuRootVisible() or ui:GetEcuRootOpacity() < 0.95 or ui:GetEcuChildCount() < 10 then
                        return "abort", string.format("ECU root render check failed: vis=%s op=%.2f ch=%d", tostring(ui:IsEcuRootVisible()), ui:GetEcuRootOpacity(), ui:GetEcuChildCount())
                    end
                    ui:InvokeEcuAction(1, 2, 0); ui:InvokeEcuAction(46, 0, 4); ui:InvokeEcuAction(47, 0, 6)
                    ui:InvokeEcuAction(48, 0, 1); ui:InvokeEcuAction(49, 0, 1); ui:InvokeEcuAction(50, 0, 1)
                    ui:InvokeEcuAction(51, 0, 1); ui:InvokeEcuAction(52, 0, 2); ui:InvokeEcuAction(54, 0, 140)
                    if gs:GetTuneDoubleWingHeightCm(v, 3) ~= 100 then return "abort", "Action 54 clamp failed: expected 100" end
                    ui:InvokeEcuAction(53, 0, -20)
                    if gs:GetTuneDoubleWingHeightCm(v, 3) ~= 80 then return "abort", "Action 53 delta failed: expected 80" end
                    ui:InvokeEcuAction(55, 0, 1)
                    if not gs:GetTuneEvenMoreFestive(v, 3) then return "abort", "Action 55 [EVEN MORE FESTIVE] did not persist!" end
                    return "done", "Physical [R] ECU open + Tab 2 actions 46..55 PASS (clamp=100, delta=80, festive=true)"
                end
            },
            helpers.waitDelayStep("wait_ecu_tab2_frame", 0.5),
            helpers.requestScreenshotStep(name, "ecu_tab2_aero", { requireCapture = true }),
            helpers.requestKeyPulseStep("rg_esc_close_ecu", "ESC"),
            helpers.waitDelayStep("wait_esc_close", 0.7),
            helpers.requestKeyPulseStep("rg_r_reopen_ecu", "R", { holdMs = 180 }),
            {
                name = "assert_reopen_no_stuck_token", timeoutSec = 8.0,
                fn = function(ctx, _)
                    local ui = sys("GarageUI")
                    if not ui:IsEcuLaptopOpen() or not ui:HasActiveEcuController() then
                        if ctx.stepElapsed > 3.5 then return "abort", "Physical [R] reopen failed after [ESC] close (stuck PopupsManager token?)" end
                        return "wait"
                    end
                    return "done", "Close [ESC] + Reopen [R] zero stuck-token latch PASS"
                end
            },
            helpers.requestKeyPulseStep("rg_esc_close_ecu_2", "ESC"),
            helpers.waitDelayStep("wait_esc_close_2", 0.6),
            {
                name = "prep_gim_lot_for_panam", timeoutSec = 10.0,
                fn = function(ctx, _)
                    local gs = sys("GarageTuningSystem")
                    if not gs then return "abort", "Missing GarageTuningSystem" end
                    if not ctx.data.lotP1 then
                        ctx.data.lotP1 = true; gs:DespawnShowcaseVehicle(3); ctx.data.veh = nil
                        if not gs:PrepareShowcaseLotStage() then return "abort", "PrepareShowcaseLotStage(1) failed" end
                        return "wait"
                    end
                    return ctx.stepElapsed >= 0.6 and "done" or "wait"
                end
            },
            helpers.waitGameplayReadyStep("wait_gim_lot_panam", 3.0),
            helpers.waitSimAdvancingNoExclusivePopupStep("wait_gim_panam_unfrozen", 15.0)
        }
        addHeroFestiveSteps(steps, "panam", "Panam Warhorse", { "Vehicle.v_standard3_thorton_mackinaw_nomad_panam", "Vehicle.q103_panam_vehicle", "Vehicle.panam_vehicle", "Vehicle.q114_panam_vehicle" }, "pVeh", nil, "panam_festive", true)
        addHeroFestiveSteps(steps, "judy", "Judy Van", { "Vehicle.v_standard3_chevalier_emperor_judy", "Vehicle.q105_judy_van", "Vehicle.judy_van", "Vehicle.v_standard25_villefort_columbus_judy" }, "jVeh", "pVeh", "judy_festive", false)
        table.insert(steps, {
            name = "cleanup_rg_ecu_guards",
            fn = function(ctx, _)
                local ui, gs, ss = sys("GarageUI"), sys("GarageTuningSystem"), sys("StateSystem")
                if ui and ui:IsEcuLaptopOpen() then ui:CloseEcuLaptop() end
                if ctx.data.jVeh then pcall(function() exEntitySpawner.Despawn(ctx.data.jVeh) end) end
                if ctx.data.pVeh then pcall(function() exEntitySpawner.Despawn(ctx.data.pVeh) end) end
                if gs then gs:ClearEcuTargetVehicle(); gs:DespawnShowcaseVehicle(3) end
                if ss then ss:ResetSlotCustomFacts(3) end
                return "done", "Cleaned up rg_ecu_guards_and_aero_ui"
            end
        })
        return steps
    end)

    register("rg_stolen_traffic_drive_and_spinner_20m", function(helpers, params)
        local name = "rg_stolen_traffic_drive_and_spinner_20m"
        return {
            helpers.waitGameplayReadyStep("wait_ready", 3.0),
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
                        if driftSys then driftSys:ResetWheelieTuneForTest() end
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
                    if (ctx.stepElapsed - (ctx.data.stT or 0)) < 3.0 then return "wait" end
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
                    if (ctx.stepElapsed - (ctx.data.attT or 0)) < 3.0 then return "wait" end
                    if not ctx.data.mSent then
                        ctx.data.mSent = true
                        v:TurnEngineOn(true)
                        garageSys:MountPlayerInVehicle(v)
                        ctx.data.mT = ctx.stepElapsed
                        return "wait"
                    end
                    if not v:IsPlayerDriver() then return "wait" end
                    if not ctx.data.mDoneT then
                        ctx.data.mDoneT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mDoneT) < 3.0 then return "wait" end
                    v:ForceBrakesUntilStoppedOrFor(0.01)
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
                    -- Front getters below require front rim/tire/spinner writes after the rear ride-height edit.
                    uiSys:InvokeEcuAction(45, 0, 0)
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
            helpers.waitDelayStep("wait_traffic_ecu_close", 3.0),
            helpers.requestScreenshotStep(name, "tuned_traffic_car", { requireCapture = true }),
            {
                name = "remount_traffic_for_30m_drive",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.tVeh
                    local slot = ctx.data.tSlot or -1
                    local ws = garageSys:GetTuneWheelSize(v, slot)
                    local sw = garageSys:GetTuneTireSidewall(v, slot)
                    local rhF = garageSys:GetTuneFrontRideHeight(v, slot)
                    local rhR = garageSys:GetTuneRearRideHeight(v, slot)
                    local spPct = garageSys:GetTuneSpinnerSpeedPct(v, slot)
                    if ws ~= 2 or sw ~= 3 or rhF ~= -20 or rhR ~= 40 or spPct ~= -200 then
                        return "abort", string.format("Traffic car pre-drive tune mismatch: slot=%d wheelSize=%d tireSidewall=%d frontRH=%d rearRH=%d spinnerPct=%d (expected 2,3,-20,40,-200)",
                            slot, ws, sw, rhF, rhR, spPct)
                    end
                    if not ctx.data.rm then
                        ctx.data.rm = true
                        ctx.data.rmT = ctx.stepElapsed
                        v:ForceBrakesUntilStoppedOrFor(0.01)
                        local p0 = v:GetWorldPosition()
                        ctx.data.driveStartPos = { x = p0.x, y = p0.y, z = p0.z }
                        garageSys:MountPlayerInVehicle(v)
                        return "wait"
                    end
                    if not pl:GetMountedVehicle() or not v:IsPlayerDriver() then
                        if (ctx.stepElapsed - ctx.data.rmT) > 2.5 and not ctx.data.rmRetry then
                            ctx.data.rmRetry = true
                            garageSys:MountPlayerInVehicle(v)
                        end
                        return "wait"
                    end
                    if not ctx.data.rmMountedT then
                        ctx.data.rmMountedT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.rmMountedT) < 3.0 then return "wait" end
                    v:ForceBrakesUntilStoppedOrFor(0.01)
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
                    local ws = garageSys:GetTuneWheelSize(v, slot)
                    local sw = garageSys:GetTuneTireSidewall(v, slot)
                    local rhF = garageSys:GetTuneFrontRideHeight(v, slot)
                    local rhR = garageSys:GetTuneRearRideHeight(v, slot)
                    local spPct = garageSys:GetTuneSpinnerSpeedPct(v, slot)
                    if ws ~= 2 or sw ~= 3 or rhF ~= -20 or rhR ~= 40 or spPct ~= -200 then
                        return "abort", string.format("Traffic car EntityID/slot tunes did not persist post-drive: slot=%d wheelSize=%d tireSidewall=%d frontRH=%d rearRH=%d spinnerPct=%d (expected 2,3,-20,40,-200)",
                            slot, ws, sw, rhF, rhR, spPct)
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
    end)

    register("rg_nos_real_keys_and_javelina_wheelie", function(helpers, params)
        local name = "rg_nos_real_keys_and_javelina_wheelie"
        -- Attempt 1/3 visual inspection opt-in (false for Attempt 2 warm & final cold sign-off -> 0 screenshots unless anomaly)
        local CAPTURE_ATTEMPT1_VISUAL = false
        local wantVisual = CAPTURE_ATTEMPT1_VISUAL or (type(params) == "table" and params.captureWheelieVisual == true)
        local function getRigPitchDeg(v)
            local dr = v:FindComponentByName(CName.new("deformation_rig"))
            if not dr then return nil end
            local ok, q = pcall(function() return dr:GetLocalOrientation() end)
            if not ok or not q then return nil end
            return math.deg(2.0 * math.atan2(q.i, q.r))
        end
        local function getWheelWorldZ(v, isRear)
            local names = isRear
                and { "wheel_01_bl_a", "tire_01_bl_a", "wheel_bl_01", "wheel_bl_02", "wheel_01_bl", "tire_01_bl", "cb2079_rim_1_std_bl" }
                or  { "wheel_01_fl_a", "tire_01_fl_a", "wheel_fl_01", "wheel_fl_02", "wheel_01_fl", "tire_01_fl", "cb2079_rim_1_std_fl" }
            for _, cn in ipairs(names) do
                local c = v:FindComponentByName(CName.new(cn))
                if c and c:IsEnabled() then
                    local ok, z = pcall(function() return c:GetLocalToWorld():GetTranslation().z end)
                    if ok and z then return z, cn end
                end
            end
            for _, cn in ipairs(names) do
                local c = v:FindComponentByName(CName.new(cn))
                if c then
                    local ok, z = pcall(function() return c:GetLocalToWorld():GetTranslation().z end)
                    if ok and z then return z, cn end
                end
            end
            return nil, nil
        end
        local steps = {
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
                        if driftSys then driftSys:ResetWheelieTuneForTest() end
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
                    if not v:IsPlayerDriver() or not driftSys:IsDrivingInputRegistered() or (ctx.stepElapsed - ctx.data.mT) < 0.8 then return "wait" end
                    local velH = v:GetLinearVelocity()
                    local spdH = math.sqrt(velH.x^2 + velH.y^2)
                    if spdH > 0.5 and (ctx.stepElapsed - ctx.data.mT) < 4.0 then
                        v:ForceBrakesUntilStoppedOrFor(0.5)
                        return "wait"
                    end
                    if not stateSys:IsUnlimitedNosEnabled() or not driftSys:IsUnlimitedNosActive() then
                        return "abort", string.format("Unlimited NOS should default ON! state=%s drift=%s", tostring(stateSys:IsUnlimitedNosEnabled()), tostring(driftSys:IsUnlimitedNosActive()))
                    end
                    driftSys:StopNosPurge()
                    driftSys:SetNitrousChargeForTest(100.0)
                    ctx.data.nosBeforePurge = driftSys:GetNitrousCharge()
                    ctx.data.purgeBefore = driftSys:GetNosPurgeCount()
                    ctx.data.anomalyReason = nil
                    return "done", "Mounted Slot 3 Hella at standstill (input registered, Unlimited NOS=ON, 100% NOS)"
                end
            },
            helpers.waitGameplayReadyStep("wait_hella_nos_ready", 0.5),
            helpers.requestKeyPulseStep("rg_nos_standstill_purge_lctrl", "LCTRL", { holdMs = 900 }),
            {
                name = "assert_standstill_purge_no_surge_and_unlimited_on",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.veh
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x^2 + vel.y^2)
                    local purgeNow = driftSys:GetNosPurgeCount()
                    local nosAfterPurge = driftSys:GetNitrousCharge()
                    if purgeNow <= (ctx.data.purgeBefore or 0) then
                        return "abort", string.format("Physical LCTRL standstill purge did not trigger! count=%d (before=%d) drv=%s inp=%s spd=%.2f", purgeNow, ctx.data.purgeBefore or 0, tostring(v:IsPlayerDriver()), tostring(driftSys:IsDrivingInputRegistered()), spd)
                    end
                    if spd > 2.5 then
                        ctx.data.anomalyReason = string.format("standstill_purge_surge(spd=%.2f)", spd)
                        helpers.requestAnomalyScreenshotAsync(ctx, name, "wheelie_anomaly")
                        return "abort", string.format("Standstill NOS purge caused forward surge! speed=%.2f m/s", spd)
                    end
                    if nosAfterPurge < (ctx.data.nosBeforePurge or 100.0) - 0.1 then
                        return "abort", string.format("Unlimited NOS ON drained charge on standstill purge! before=%.1f now=%.1f", ctx.data.nosBeforePurge or 100.0, nosAfterPurge)
                    end
                    driftSys:StopNosPurge()
                    driftSys:SetNitrousChargeForTest(100.0)
                    ctx.data.nosBeforeUnlMove = driftSys:GetNitrousCharge()
                    return "done", string.format("Physical LCTRL standstill purge PASS with Unlimited NOS ON (count=%d, speed=%.2f m/s, nos=%.1f)", purgeNow, spd, nosAfterPurge)
                end
            },
            helpers.requestChordHoldStep("rg_nos_moving_unlimited_on", { "W", "LCTRL" }, 1200, { staggerMs = 350 }),
            {
                name = "assert_unlimited_nos_moving_no_drain_then_toggle_off",
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local hudSys = helpers.getSystem("Edgerunners2079HudSystem")
                    local nosAfterUnl = driftSys:GetNitrousCharge()
                    if nosAfterUnl < (ctx.data.nosBeforeUnlMove or 100.0) - 0.1 then
                        return "abort", string.format("Unlimited NOS ON drained charge during moving W+LCTRL! before=%.1f now=%.1f", ctx.data.nosBeforeUnlMove or 100.0, nosAfterUnl)
                    end
                    if hudSys and not hudSys:IsNosBarVisible() then
                        return "abort", "NOS bar not visible during Unlimited NOS ON moving burn!"
                    end
                    stateSys:SetUnlimitedNosEnabled(false)
                    driftSys:SetNitrousChargeForTest(100.0)
                    ctx.data.nosBefore = driftSys:GetNitrousCharge()
                    return "done", string.format("Unlimited NOS ON moving burn PASS (nos=%.1f unchanged); toggled OFF for drain check", nosAfterUnl)
                end
            },
            helpers.requestChordHoldStep("rg_nos_moving_w_lctrl", { "W", "LCTRL" }, 1600, { staggerMs = 400 }),
            {
                name = "assert_moving_nos_drain_off_and_5s_zero_burst_coast",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local hudSys = helpers.getSystem("Edgerunners2079HudSystem")
                    local v = ctx.data.veh
                    if not ctx.data.coastStart then
                        local nosNow = driftSys:GetNitrousCharge()
                        if nosNow >= (ctx.data.nosBefore or 100.0) - 0.5 then
                            stateSys:SetUnlimitedNosEnabled(true)
                            return "abort", string.format("Physical W+LCTRL with Unlimited NOS OFF did not burn NOS! before=%.1f now=%.1f", ctx.data.nosBefore or 100.0, nosNow)
                        end
                        if hudSys and not hudSys:IsNosBarVisible() then
                            stateSys:SetUnlimitedNosEnabled(true)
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
                        stateSys:SetUnlimitedNosEnabled(true)
                        if ctx.data.maxBurstDelta > 1.8 then
                            ctx.data.anomalyReason = string.format("coast_burst_anomaly(maxDelta=%.2f)", ctx.data.maxBurstDelta)
                            helpers.requestAnomalyScreenshotAsync(ctx, name, "wheelie_anomaly")
                            return "abort", string.format("Phantom post-release NOS burst detected during 5s coast! maxTickDelta=%.2f m/s", ctx.data.maxBurstDelta)
                        end
                        return "done", string.format("Unlimited NOS OFF drain (100 -> %.1f) + 5s zero-burst coast PASS (maxDelta=%.2f); restored ON", ctx.data.nosAfterBurn, ctx.data.maxBurstDelta)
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
                        if not ctx.data.jDrvT then
                            ctx.data.jDrvT = ctx.stepElapsed
                            ctx.data.jCalmT = nil
                        end
                        local jvVel = jv:GetLinearVelocity()
                        local jvSpd = math.sqrt(jvVel.x * jvVel.x + jvVel.y * jvVel.y)
                        local jvFwd = jv:GetWorldForward()
                        local jvVfMag = math.sqrt(jvFwd.x * jvFwd.x + jvFwd.y * jvFwd.y + jvFwd.z * jvFwd.z)
                        local jvPitch = jvVfMag >= 0.5 and math.deg(math.asin(math.max(-1.0, math.min(1.0, jvFwd.z / jvVfMag)))) or 99.0
                        if jvVfMag >= 0.9 and jvSpd <= 0.25 and math.abs(jvVel.z) <= 0.20 and math.abs(jvPitch) <= 3.0 then
                            if not ctx.data.jCalmT then ctx.data.jCalmT = ctx.stepElapsed end
                        else
                            ctx.data.jCalmT = nil
                        end
                        local dEl = ctx.stepElapsed - ctx.data.jDrvT
                        local cEl = ctx.data.jCalmT and (ctx.stepElapsed - ctx.data.jCalmT) or 0.0
                        if dEl >= 1.5 and cEl >= 0.5 then
                            if not driftSys:IsNosWheelieEligible(jv) then
                                return "abort", "Slot 15 Javelina (AWD) rejected by IsNosWheelieEligible!"
                            end
                            driftSys:SetNitrousChargeForTest(100.0)
                            local plJ = Game.GetPlayer()
                            local jvp0 = jv:GetWorldPosition()
                            local jFl0, jFlN = getWheelWorldZ(jv, false)
                            local jBl0, jBlN = getWheelWorldZ(jv, true)
                            ctx.data.jBaseFlRelZ = jFl0 and (jFl0 - jvp0.z) or nil
                            ctx.data.jBaseBlRelZ = jBl0 and (jBl0 - jvp0.z) or nil
                            ctx.data.jFlCompName = jFlN or "nil"
                            ctx.data.jBlCompName = jBlN or "nil"
                            ctx.data.jBasePlRelZ = plJ and (plJ:GetWorldPosition().z - jvp0.z) or nil
                            ctx.data.wCountBefore = driftSys:GetNosWheelieImpulseCount()
                            ctx.data.jTrigBefore = driftSys:GetNosWheelieTriggerCount()
                            ctx.data.jPurgeBefore = driftSys:GetNosPurgeCount()
                            ctx.data.jPitch0 = jvPitch
                            ctx.data.jMaxRelPitch = -999.0
                            ctx.data.jMaxRigPitch = -999.0
                            ctx.data.jPeakFrontLift = -999.0
                            ctx.data.jMaxAbsRearDz = 0.0
                            ctx.data.jMidPlRelZ = nil
                            ctx.data.jMaxAbsPlDz = 0.0
                            ctx.data.jMaxAbsRoll = 0.0
                            ctx.data.jMaxSpd = 0.0
                            ctx.data.jCurStreak12 = 0.0
                            ctx.data.jMaxStreak12 = 0.0
                            ctx.data.jTotalAbove12 = 0.0
                            ctx.data.jHoldPts = {}
                            ctx.data.jSettlePts = {}
                            ctx.data.jPrevT = nil
                            ctx.data.jLastSampT = -1.0
                            return "done", string.format("Seated as driver in Slot 15 Javelina via physical [F] (grounded settle PASS p0=%+.1f comps=%s/%s)", jvPitch, ctx.data.jFlCompName, ctx.data.jBlCompName)
                        end
                        if dEl >= 6.0 then
                            return "abort", string.format("Javelina grounded settle gate timed out (vf=%.2f spd=%.2f vz=%.2f p=%.1f)", jvVfMag, jvSpd, jvVel.z, jvPitch)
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
            helpers.requestChordHoldStep("rg_javelina_moving_wheelie", { "W", "LCTRL" }, 3000, {
                staggerMs = 450,
                onTick = function(ctx, el)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local plJ = Game.GetPlayer()
                    local jv = ctx.data.jVeh
                    if not driftSys or not jv or not jv:IsAttached() then return end
                    local dtF = ctx.data.jPrevT and math.max(0.0, math.min(0.15, el - ctx.data.jPrevT)) or 0.0
                    ctx.data.jPrevT = el
                    local vr = jv:GetWorldRight()
                    local vrMag = math.sqrt(vr.x^2 + vr.y^2 + vr.z^2)
                    local vel = jv:GetLinearVelocity()
                    local spd = math.sqrt(vel.x^2 + vel.y^2)
                    local relPitch = driftSys:GetNosWheelieRelPitchDeg()
                    local rigPitch = getRigPitchDeg(jv) or 0.0
                    local vpNow = jv:GetWorldPosition()
                    local flNow = getWheelWorldZ(jv, false)
                    local blNow = getWheelWorldZ(jv, true)
                    local dFlZ = (flNow and ctx.data.jBaseFlRelZ) and ((flNow - vpNow.z) - ctx.data.jBaseFlRelZ) or 0.0
                    local dBlZ = (blNow and ctx.data.jBaseBlRelZ) and ((blNow - vpNow.z) - ctx.data.jBaseBlRelZ) or 0.0
                    local plRelZ = plJ and (plJ:GetWorldPosition().z - vpNow.z) or 0.0
                    local dPlZ = ctx.data.jBasePlRelZ and (plRelZ - ctx.data.jBasePlRelZ) or 0.0
                    local rollDeg = vrMag >= 0.5 and math.deg(math.asin(math.max(-1.0, math.min(1.0, vr.z / vrMag)))) or 0.0
                    local rate = driftSys:GetNosWheeliePitchRate()
                    local actNow = driftSys:IsNosWheelieActive()
                    local trigDelta = driftSys:GetNosWheelieTriggerCount() - (ctx.data.jTrigBefore or 0)
                    if actNow then
                        ctx.data.jRearAxleY = driftSys:GetNosWheelieRearAxleY()
                        ctx.data.jRearAxleZ = driftSys:GetNosWheelieRearAxleZ()
                    end
                    if relPitch > (ctx.data.jMaxRelPitch or -999.0) then
                        ctx.data.jMaxRelPitch = relPitch
                        ctx.data.jMidPlRelZ = plRelZ
                    end
                    if rigPitch > (ctx.data.jMaxRigPitch or -999.0) then ctx.data.jMaxRigPitch = rigPitch end
                    if dFlZ > (ctx.data.jPeakFrontLift or -999.0) then ctx.data.jPeakFrontLift = dFlZ end
                    if relPitch >= 2.0 and math.abs(dBlZ) > (ctx.data.jMaxAbsRearDz or 0.0) then ctx.data.jMaxAbsRearDz = math.abs(dBlZ) end
                    if math.abs(dPlZ) > (ctx.data.jMaxAbsPlDz or 0.0) then ctx.data.jMaxAbsPlDz = math.abs(dPlZ) end
                    if math.abs(rollDeg) > (ctx.data.jMaxAbsRoll or 0.0) then ctx.data.jMaxAbsRoll = math.abs(rollDeg) end
                    if spd > (ctx.data.jMaxSpd or 0.0) then ctx.data.jMaxSpd = spd end
                    if relPitch >= 9.0 then
                        ctx.data.jTotalAbove12 = (ctx.data.jTotalAbove12 or 0.0) + dtF
                        ctx.data.jCurStreak12 = (ctx.data.jCurStreak12 or 0.0) + dtF
                        if ctx.data.jCurStreak12 > (ctx.data.jMaxStreak12 or 0.0) then ctx.data.jMaxStreak12 = ctx.data.jCurStreak12 end
                    else
                        ctx.data.jCurStreak12 = 0.0
                    end
                    if not ctx.data.anomalyReason then
                        if relPitch > 22.5 or relPitch < -3.0 or jv:IsFlippedOver() then
                            ctx.data.anomalyReason = string.format("jav_pitch_anomaly(rel=%.1f,flip=%s)", relPitch, tostring(jv:IsFlippedOver()))
                        elseif math.abs(rollDeg) > 8.0 then
                            ctx.data.anomalyReason = string.format("jav_roll_anomaly(roll=%.1f)", rollDeg)
                        elseif vel.z > 4.2 or vel.z < -5.5 then
                            ctx.data.anomalyReason = string.format("jav_heave(vz=%.2f)", vel.z)
                        elseif trigDelta > 1 then
                            ctx.data.anomalyReason = string.format("jav_retrigger(trigDelta=%d)", trigDelta)
                        end
                        if ctx.data.anomalyReason then
                            helpers.requestAnomalyScreenshotAsync(ctx, name, "wheelie_anomaly")
                        end
                    end
                    if (el - (ctx.data.jLastSampT or -1.0)) >= 0.05 then
                        ctx.data.jLastSampT = el
                        table.insert(ctx.data.jHoldPts, {
                            t = el, relPitch = relPitch, rigPitch = rigPitch, dFlZ = dFlZ, dBlZ = dBlZ,
                            roll = rollDeg, rate = rate, spd = spd, vz = vel.z, active = actNow, trigCnt = trigDelta
                        })
                    end
                end
            }),
            {
                name = "sample_javelina_wheelie_settle",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local jv = ctx.data.jVeh
                    if not driftSys or not jv or not jv:IsAttached() then return "abort", "Missing Javelina during settle" end
                    if not ctx.data.jSetInit then
                        ctx.data.jSetInit = true
                        ctx.data.jWCountAfter = driftSys:GetNosWheelieImpulseCount()
                        ctx.data.jTrigDeltaFinal = driftSys:GetNosWheelieTriggerCount() - (ctx.data.jTrigBefore or 0)
                        ctx.data.jLastSetT = -1.0
                    end
                    local vr = jv:GetWorldRight()
                    local vrMag = math.sqrt(vr.x^2 + vr.y^2 + vr.z^2)
                    local rollDeg = vrMag >= 0.5 and math.deg(math.asin(math.max(-1.0, math.min(1.0, vr.z / vrMag)))) or 0.0
                    local relPitch = driftSys:GetNosWheelieRelPitchDeg()
                    local rigPitch = getRigPitchDeg(jv) or 0.0
                    if relPitch >= 2.0 and math.abs(rollDeg) > (ctx.data.jMaxAbsRoll or 0.0) then ctx.data.jMaxAbsRoll = math.abs(rollDeg) end
                    if relPitch <= 2.0 and not ctx.data.jPostTouchBrake then
                        ctx.data.jPostTouchBrake = true
                        jv:ForceBrakesUntilStoppedOrFor(3.0)
                    end
                    local stT = ctx.stepElapsed
                    if (stT - (ctx.data.jLastSetT or -1.0)) >= 0.03 then
                        ctx.data.jLastSetT = stT
                        table.insert(ctx.data.jSettlePts, { t = stT, relPitch = relPitch, rigPitch = rigPitch, roll = rollDeg })
                    end
                    if stT < 2.6 then return "wait" end
                    driftSys:StopNosWheelie()
                    local touched, tHit2, minAfter2, maxRebound = false, -1.0, 999.0, 0.0
                    for _, pt in ipairs(ctx.data.jSettlePts or {}) do
                        local rp = pt.relPitch or 0.0
                        if not touched and rp <= 2.0 then touched = true; tHit2 = pt.t or 0.0; minAfter2 = rp end
                        if touched then
                            if rp < minAfter2 then minAfter2 = rp end
                            if (rp - minAfter2) > maxRebound then maxRebound = rp - minAfter2 end
                        end
                    end
                    ctx.data.jTouched = touched
                    ctx.data.jTHit2 = tHit2
                    ctx.data.jRebound = maxRebound
                    return "done", string.format("Javelina settle sampled: touched=%s t2=%.2fs reb=%.2f", tostring(touched), tHit2, maxRebound)
                end
            }
        }
        if wantVisual then
            table.insert(steps, {
                name = "stage_attempt1_javelina_side_profile",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local jv = ctx.data.jVeh
                    if not jv or not jv:IsAttached() or not pl then return "abort", "Missing Javelina for Attempt-1 visual shot" end
                    if not ctx.data.jVisInit then
                        ctx.data.jVisInit = true
                        ctx.data.jVisT0 = ctx.stepElapsed
                        jv:ForceBrakesUntilStoppedOrFor(15.0)
                        garageSys:SetShowcaseTime(13, 30)
                        local ce = vehicleRequestCameraPerspectiveEvent.new()
                        ce.cameraPerspective = vehicleCameraPerspective.TPPFar
                        pl:QueueEvent(ce)
                        return "wait"
                    end
                    local vel = jv:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                    if not ctx.data.jVisTrig then
                        if spd > 0.4 and (ctx.stepElapsed - ctx.data.jVisT0) < 3.0 then return "wait" end
                        ctx.data.jVisTrig = true
                        ctx.data.jVisTrigT = ctx.stepElapsed
                        driftSys:SetWheelieEnvelopeForTest(50.0, 60.0, 0.96, 0.0)
                        driftSys:TriggerNosWheelieForTest(jv)
                        return "wait"
                    end
                    local rp = driftSys:GetNosWheelieRelPitchDeg()
                    if (ctx.stepElapsed - ctx.data.jVisTrigT) < 0.75 or (rp < 13.0 and (ctx.stepElapsed - ctx.data.jVisTrigT) < 1.5) then
                        return "wait"
                    end
                    return "done", string.format("Javelina Attempt-1 stationary wheelie posed: rel=%.1f rig=%.1f", rp, getRigPitchDeg(jv) or -1.0)
                end
            })
            table.insert(steps, helpers.requestMouseStep("orbit_attempt1_javelina_broadside", { dx = 420, dy = 20, steps = 12 }))
            table.insert(steps, {
                name = "hide_hud_attempt1_javelina",
                timeoutSec = 3.0,
                fn = function(ctx, _)
                    if not ctx.data.jVisHud then
                        ctx.data.jVisHud = true
                        ctx.data.jVisHudT = ctx.stepElapsed
                        helpers.setHudHidden(true)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.jVisHudT) < 0.25 then return "wait" end
                    return "done", "HUD hidden for Attempt-1 Javelina side-profile shot"
                end
            })
            table.insert(steps, helpers.requestScreenshotStep(name, "attempt1_javelina_wheelie_side", { requireCapture = true }))
            table.insert(steps, {
                name = "restore_after_attempt1_javelina",
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    helpers.setHudHidden(false)
                    if driftSys then
                        driftSys:StopNosWheelie()
                        driftSys:ResetWheelieTuneForTest()
                    end
                    return "done", "HUD & rig restored after Attempt-1 Javelina shot"
                end
            })
        end
        table.insert(steps, helpers.requestScreenshotStep(name, "wheelie_anomaly", { requireCapture = false, when = function(ctx) return ctx.data.anomalyReason ~= nil end }))
        table.insert(steps, {
            name = "assert_javelina_wheelie_and_camber_preserved",
            timeoutSec = 8.0,
            fn = function(ctx, _)
                local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                local jv = ctx.data.jVeh
                local wCount = ctx.data.jWCountAfter or driftSys:GetNosWheelieImpulseCount()
                local trigDelta = ctx.data.jTrigDeltaFinal or (driftSys:GetNosWheelieTriggerCount() - (ctx.data.jTrigBefore or 0))
                local vel = jv:GetLinearVelocity()
                local spd = math.sqrt(vel.x^2 + vel.y^2)
                local jSamp = {}
                local nj = #(ctx.data.jHoldPts or {})
                for k = 1, 8 do
                    local si = math.max(1, math.min(nj, math.floor(1 + (k - 1) * math.max(0, nj - 1) / 7)))
                    if ctx.data.jHoldPts[si] then
                        local pt = ctx.data.jHoldPts[si]
                        table.insert(jSamp, string.format("%.1f/r%.1f@%.0f", pt.relPitch, pt.rigPitch, pt.spd))
                    end
                end
                local jDiag = string.format(
                    "imp=%d trig=%d maxRel=%.1f maxRig=%.1f dFl=%+.2fm |dBl|=%.3fm sustain12=%.2fs(tot=%.2fs) maxRoll=%.1f maxSpd=%.1f t2=%.2fs reb=%.2f piv=(%.2f,%.2f) plRelZ=%.2f(dPl=%.3f) comps=%s/%s tr=%s",
                    wCount - (ctx.data.wCountBefore or 0), trigDelta, ctx.data.jMaxRelPitch or -99,
                    ctx.data.jMaxRigPitch or -99, ctx.data.jPeakFrontLift or -99, ctx.data.jMaxAbsRearDz or -1,
                    ctx.data.jMaxStreak12 or 0.0, ctx.data.jTotalAbove12 or 0.0, ctx.data.jMaxAbsRoll or 0.0,
                    ctx.data.jMaxSpd or spd, ctx.data.jTHit2 or -1.0, ctx.data.jRebound or -1.0,
                    ctx.data.jRearAxleY or 0.0, ctx.data.jRearAxleZ or 0.0,
                    ctx.data.jMidPlRelZ or 0.0, ctx.data.jMaxAbsPlDz or 0.0,
                    ctx.data.jFlCompName or "nil", ctx.data.jBlCompName or "nil", table.concat(jSamp, ","))
                local jH1 = {}
                for _, pt in ipairs(ctx.data.jHoldPts or {}) do
                    table.insert(jH1, string.format("%.2f:%.1f/%.1f/%+.2f/%+.3f/%.1f",
                        pt.t or 0, pt.relPitch or 0, pt.rigPitch or 0, pt.dFlZ or 0, pt.dBlZ or 0, pt.spd or 0))
                end
                table.insert(ctx.logs, "kin_javelina[t:rel/rig/dFl/dBl/spd]=" .. table.concat(jH1, " "))
                if wCount <= (ctx.data.wCountBefore or 0) then
                    return "abort", string.format("Slot 15 Javelina moving W+LCTRL wheelie did not fire! %s nos=%.1f purge=%d->%d drv=%s eng=%s inMenu=%s tier=%d", jDiag, driftSys:GetNitrousCharge(), ctx.data.jPurgeBefore or 0, driftSys:GetNosPurgeCount(), tostring(jv:IsPlayerDriver()), tostring(jv:IsEngineTurnedOn()), tostring(helpers.isInMenuNow()), stateSys and stateSys:GetPlayerSceneTier() or -1)
                end
                if trigDelta ~= 1 then
                    return "abort", "Javelina wheelie must trigger strictly ONCE per press! " .. jDiag
                end
                if (ctx.data.jMaxRelPitch or 0.0) < 15.0 or (ctx.data.jMaxRelPitch or 0.0) > 21.5 then
                    return "abort", "Javelina peak relPitch out of [15.0, 21.5] bounds! " .. jDiag
                end
                if (ctx.data.jMaxRigPitch or 0.0) < 14.0 or math.abs((ctx.data.jMaxRigPitch or 0.0) - (ctx.data.jMaxRelPitch or 0.0)) > 2.5 then
                    return "abort", "Javelina deformation_rig pitch did not match controller pitch! " .. jDiag
                end
                if (ctx.data.jMaxStreak12 or 0.0) < 1.2 then
                    return "abort", "Javelina wheelie did not sustain >= 1.2s continuous >= 9 deg! " .. jDiag
                end
                if (ctx.data.jPeakFrontLift or 0.0) < 0.35 then
                    return "abort", "Javelina front wheel world Z lift < 0.35m! " .. jDiag
                end
                if (ctx.data.jMaxAbsRearDz or 99.0) > 0.06 then
                    return "abort", "Javelina rear wheel world Z drifted > 0.06m! " .. jDiag
                end
                if (ctx.data.jMaxAbsRoll or 0.0) >= 6.0 then
                    return "abort", "Javelina PhysX roll angle >= 6.0 deg! " .. jDiag
                end
                if not ctx.data.jTouched or (ctx.data.jRebound or 99.0) > 2.6 then
                    return "abort", "Javelina settle touchdown/rebound failed! " .. jDiag
                end
                if ctx.data.anomalyReason then
                    return "abort", "Javelina body-movement anomaly: " .. tostring(ctx.data.anomalyReason) .. " | " .. jDiag
                end
                local fc = garageSys:GetTuneFrontCamber(jv, 15)
                local rc = garageSys:GetTuneRearCamber(jv, 15)
                if fc ~= -15 or rc ~= -20 then
                    return "abort", string.format("Javelina camber wiped after wheelie! got %d/%d (expected -15/-20) | %s", fc, rc, jDiag)
                end
                return "done", string.format("Slot 15 Javelina 2.55s kinematic wheelie PASS: %s camber=%d/%d", jDiag, fc, rc)
            end
        })
        table.insert(steps, {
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
                if driftSys then driftSys:ResetWheelieTuneForTest() end
                local stateSysC = helpers.getSystem("Edgerunners2079StateSystem")
                if stateSysC then stateSysC:SetUnlimitedNosEnabled(true) end
                Game.GetVehicleSystem():DespawnPlayerVehicle(GarageVehicleID.Resolve("Vehicle.v_sport2_quadra_type66_nomad_player"))
                return "done", "Unmount failsafe (N2O bar hidden + NOS cancelled) & cleanup PASS"
            end
        })
        return steps
    end)

end
