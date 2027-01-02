-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (ecu_ux_m4_probes)
-- F6/F9 atomic ECU UX probes (<= 500 lines):
--   1. probe_ecu_weapon_and_range_ux : weapon-drawn [R] + HUD pill, 4.0m (3.85m) vs 5.5m reject, mounted reject
--   2. probe_ecu_walk_around_mode    : Free-Walk / Cursor Inspect ([TAB]/action 59), live WASD move while ECU open,
--                                      >15m auto-close, and [ESC]/[R] close+reopen with 0 stuck tokens/crashes.

return function(register, shared)
    local function setPlayerLateral(pl, v, distM, yawOffset)
        local vp, vr = v:GetWorldPosition(), v:GetWorldRight()
        Game.GetTeleportationFacility():Teleport(
            pl,
            Vector4.new(vp.x + vr.x * distM, vp.y + vr.y * distM, vp.z + 0.15, 1.0),
            EulerAngles.new(0, 0, v:GetWorldYaw() + (yawOffset or 90.0))
        )
    end

    local function holsterWeapon(pl)
        local eqSys = pl and Game.GetScriptableSystemsContainer():Get("EquipmentSystem") or nil
        if eqSys then
            local req = EquipmentSystemWeaponManipulationRequest.new()
            req.owner = pl
            req.requestType = EquipmentManipulationAction.UnequipWeapon
            eqSys:QueueRequest(req)
        end
    end

    local function cleanupEcuProbe(helpers, ctx, slot)
        local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
        local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
        local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
        if uiSys and uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
        holsterWeapon(Game.GetPlayer())
        local v = ctx and ctx.data and ctx.data.veh or nil
        if v and v:IsAttached() then
            if garageSys and v:IsPlayerMounted() then garageSys:UnmountPlayerFromVehicle(v) end
            if ctx.data.isDirectSpawn then
                pcall(function() exEntitySpawner.Despawn(v) end)
            elseif garageSys and slot then
                garageSys:DespawnShowcaseVehicle(slot)
            end
        elseif garageSys and slot then
            garageSys:DespawnShowcaseVehicle(slot)
        end
        if stateSys and slot then
            stateSys:SetHoodRequiredForEcu(false)
            stateSys:ResetSlotCustomFacts(slot)
        end
    end

    local function buildStageHellaSteps(helpers, slot, useDirectOnLot)
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "stage_initial",
                timeoutSec = 15.0,
                fn = function(_, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not stateSys or not garageSys or not uiSys then return "abort", "Missing core systems" end
                    if uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
                    if pursuitSys then pursuitSys:ClearWantedLevelForTest() end
                    garageSys:DespawnShowcaseVehicle(slot)
                    stateSys:ResetSlotCustomFacts(slot)
                    stateSys:SetHoodRequiredForEcu(false)
                    if useDirectOnLot then
                        if not garageSys:PrepareShowcaseLotStage() then return "abort", "PrepareShowcaseLotStage() failed" end
                    else
                        if not garageSys:PrepareShowcaseStage() then return "abort", "PrepareShowcaseStage() failed" end
                    end
                    garageSys:SetShowcaseTime(12, 30)
                    return "done", useDirectOnLot and "Initial GIM parking deck stage requested" or "Initial flat-road stage requested"
                end
            },
            helpers.waitGameplayReadyStep("wait_stage_settle", 3.0),
            {
                name = "spawn_and_stage_hella",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not stateSys or not garageSys or not pl then return "abort", "Missing systems or player" end
                    if not ctx.data.recalledStage then
                        ctx.data.recalledStage = true
                        if useDirectOnLot then
                            garageSys:PrepareShowcaseLotStage()
                        else
                            garageSys:PrepareShowcaseStage()
                        end
                        garageSys:SetShowcaseTime(12, 30)
                        ctx.data.lotT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.lotT or 0)) < 0.5 then return "wait" end
                    if useDirectOnLot then
                        if not ctx.data.spawned then
                            ctx.data.spawned, ctx.data.isDirectSpawn = true, true
                            local pp, pf = pl:GetWorldPosition(), pl:GetWorldForward()
                            local xf = WorldTransform.new()
                            WorldTransform.SetPosition(xf, Vector4.new(pp.x + pf.x * 5.2, pp.y + pf.y * 5.2, pp.z + 0.25, 1.0))
                            WorldTransform.SetOrientation(xf, pl:GetWorldOrientation())
                            ctx.data.directEid = exEntitySpawner.SpawnRecord("Vehicle.cb2079_hella_t0", xf)
                            return "wait"
                        end
                        local v = ctx.data.veh
                        if not v or not v:IsAttached() then
                            local cand = ctx.data.directEid and Game.FindEntityByID(ctx.data.directEid) or nil
                            if cand and cand:IsAttached() then
                                v = cand; ctx.data.veh = v
                                helpers.protectEntity(v)
                                v:TurnEngineOn(false)
                                v:ForceBrakesUntilStoppedOrFor(30.0)
                                ctx.data.stT = ctx.stepElapsed
                            end
                            return "wait"
                        end
                        if (ctx.stepElapsed - (ctx.data.stT or 0)) < 0.7 then return "wait" end
                        return "done", "Directly spawned Slot " .. tostring(slot) .. " Hella cleanly on GIM deck"
                    end
                    if not ctx.data.spawned then
                        ctx.data.spawned = true
                        if not garageSys:SpawnBeaterForShowcase(slot) then return "abort", "SpawnBeaterForShowcase failed" end
                        return "wait"
                    end
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == slot then
                            v = cand; ctx.data.veh = v
                            helpers.protectEntity(v)
                            setPlayerLateral(pl, v, 2.5, 0.0)
                            v:ForceBrakesUntilStoppedOrFor(1.0)
                        end
                        return "wait"
                    end
                    if not ctx.data.aiYielded then
                        local vp, pp = v:GetWorldPosition(), pl:GetWorldPosition()
                        local d2 = math.sqrt((vp.x - pp.x) ^ 2 + (vp.y - pp.y) ^ 2)
                        local vel = v:GetLinearVelocity()
                        local spd = math.sqrt(vel.x ^ 2 + vel.y ^ 2)
                        if d2 > 4.5 then setPlayerLateral(pl, v, 2.4, 0.0) end
                        v:ForceBrakesUntilStoppedOrFor(1.0)
                        if spd <= 0.35 then
                            ctx.data.calmT = ctx.data.calmT or ctx.stepElapsed
                            if (ctx.stepElapsed - ctx.data.calmT) >= 0.45 then
                                ctx.data.aiYielded = true
                                v:TurnEngineOn(false)
                                v:ForceBrakesUntilStoppedOrFor(20.0)
                                ctx.data.stT = ctx.stepElapsed
                            end
                        else
                            ctx.data.calmT = nil
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.stT or 0)) < 0.5 then return "wait" end
                    return "done", "Staged Slot " .. tostring(slot) .. " Hella cleanly on road stage"
                end
            }
        }
    end

    -- Atomic Probe 1: Weapon-Drawn [R] Access + 4.0m Range vs 5.5m Reject
    register("probe_ecu_weapon_and_range_ux", function(helpers, _)
        local slot = 3
        local steps = buildStageHellaSteps(helpers, slot, false)
        local function abortClean(ctx, msg) cleanupEcuProbe(helpers, ctx, slot); return "abort", msg end

        table.insert(steps, {
            name = "verify_constants_equip_draw_weapon_and_hint",
            timeoutSec = 10.0,
            fn = function(ctx, _)
                local driftSys, hudSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem"), helpers.getSystem("Edgerunners2079HudSystem")
                local pl, v = Game.GetPlayer(), ctx.data.veh
                if not driftSys or not hudSys or not pl or not v or not v:IsAttached() then return abortClean(ctx, "Missing refs") end
                local ts, eqSys = Game.GetTransactionSystem(), Game.GetScriptableSystemsContainer():Get("EquipmentSystem")
                if not ctx.data.weapInit then
                    local proxR, closeR = driftSys:GetEcuProximityRadiusForTest(), driftSys:GetEcuAutoCloseRadiusForTest()
                    if math.abs(proxR - 4.0) > 0.01 or math.abs(closeR - 15.0) > 0.01 then
                        return abortClean(ctx, string.format("Bad ECU radii: prox=%.2f close=%.2f", proxR, closeR))
                    end
                    setPlayerLateral(pl, v, 2.6, 90.0)
                    local weapId = ItemID.FromTDBID(TweakDBID.new("Items.Preset_Lexington_Default"))
                    if ts and not ts:HasItem(pl, weapId) then ts:GiveItem(pl, weapId, 1) end
                    ctx.data.weapInit, ctx.data.weapId, ctx.data.wT0 = true, weapId, ctx.stepElapsed
                    return "wait"
                end
                if not ctx.data.weapEq then
                    if (ctx.stepElapsed - ctx.data.wT0) < 0.25 then return "wait" end
                    ctx.data.weapEq, ctx.data.wEqT = true, ctx.stepElapsed
                    local iData = ts and ts:GetItemData(pl, ctx.data.weapId) or nil
                    local liveId = iData and iData:GetID() or ctx.data.weapId
                    ctx.data.liveWeapId = liveId
                    if eqSys then
                        local er = EquipRequest.new()
                        er.owner, er.itemID, er.slotIndex, er.addToInventory = pl, liveId, 0, true
                        eqSys:QueueRequest(er)
                        local dr = DrawItemRequest.new()
                        dr.owner, dr.itemID = pl, liveId
                        eqSys:QueueRequest(dr)
                    end
                    return "wait"
                end
                local eqEl = ctx.stepElapsed - ctx.data.wEqT
                local activeW = GameObject.GetActiveWeapon(pl)
                if not activeW and eqEl >= 1.5 and not ctx.data.weapFb1 and eqSys then
                    ctx.data.weapFb1 = true
                    local r1 = EquipmentSystemWeaponManipulationRequest.new()
                    r1.owner, r1.requestType = pl, EquipmentManipulationAction.RequestWeaponSlot1
                    eqSys:QueueRequest(r1)
                elseif not activeW and eqEl >= 3.0 and not ctx.data.weapFb2 and eqSys then
                    ctx.data.weapFb2 = true
                    local r2 = EquipmentSystemWeaponManipulationRequest.new()
                    r2.owner, r2.requestType = pl, EquipmentManipulationAction.RequestLastUsedOrFirstAvailableWeapon
                    eqSys:QueueRequest(r2)
                    local dr2 = DrawItemRequest.new()
                    dr2.owner, dr2.itemID = pl, ctx.data.liveWeapId or ctx.data.weapId
                    eqSys:QueueRequest(dr2)
                end
                local hintVis = hudSys:GetEcuHintVisible()
                if activeW ~= nil then
                    ctx.data.wDrawnT = ctx.data.wDrawnT or ctx.stepElapsed
                    if (ctx.stepElapsed - ctx.data.wDrawnT) >= 1.25 and hintVis then
                        return "done", "Radii OK (4.0m/15.0m); weapon drawn & settled 1.25s + HUD pill visible='" .. tostring(hudSys:GetEcuHintText()) .. "'"
                    end
                else
                    ctx.data.wDrawnT = nil
                end
                if (ctx.stepElapsed - ctx.data.wT0) >= 9.0 then
                    return abortClean(ctx, string.format("Failed weapon draw / ECU hint poll: activeW=%s hintVis=%s", tostring(activeW ~= nil), tostring(hintVis)))
                end
                return "wait"
            end
        })
        table.insert(steps, helpers.waitSimAdvancingNoExclusivePopupStep("wait_weapon_ecu_unfrozen", 8.0))
        table.insert(steps, helpers.requestKeyPulseStep("f6_phys_r_weapon_drawn", "R", { holdMs = 650 }))
        table.insert(steps, helpers.waitDelayStep("wait_weapon_ecu_open", 0.6))
        table.insert(steps, {
            name = "assert_weapon_drawn_r_opened_ecu",
            timeoutSec = 8.0,
            fn = function(ctx, _)
                local uiSys, pl = helpers.getSystem("Edgerunners2079GarageUI"), Game.GetPlayer()
                if not uiSys or not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() or not uiSys:IsEcuRootVisible() then
                    if ctx.stepElapsed < 2.5 then return "wait" end
                    return abortClean(ctx, string.format("Physical [R] failed to open ECU while holding weapon! open=%s ctrl=%s vis=%s w=%s tr=[%s] blk=%s",
                        tostring(uiSys and uiSys:IsEcuLaptopOpen()), tostring(uiSys and uiSys:HasActiveEcuController()),
                        tostring(uiSys and uiSys:IsEcuRootVisible()), tostring(pl and GameObject.GetActiveWeapon(pl) ~= nil),
                        tostring(uiSys and uiSys:GetLastReloadTraceForTest()), tostring(uiSys and uiSys:DescribeEcuOpenBlockerForTest())))
                end
                local op, ch = uiSys:GetEcuRootOpacity(), uiSys:GetEcuChildCount()
                if op < 0.95 or ch < 10 or helpers.isInMenuNow() then
                    return abortClean(ctx, string.format("ECU render/menu fail: op=%.2f ch=%d inMenu=%s", op, ch, tostring(helpers.isInMenuNow())))
                end
                return "done", string.format("Weapon-drawn [R] opened ECU cleanly (op=%.2f ch=%d inMenu=false)", op, ch)
            end
        })
        table.insert(steps, helpers.requestKeyPulseStep("f6_phys_esc_weapon_close", "ESC"))
        table.insert(steps, helpers.waitDelayStep("wait_weapon_ecu_close", 0.5))
        table.insert(steps, {
            name = "move_to_385m_inside_4m_radius",
            timeoutSec = 8.0,
            fn = function(ctx, _)
                local uiSys, pl, v = helpers.getSystem("Edgerunners2079GarageUI"), Game.GetPlayer(), ctx.data.veh
                if not uiSys or not pl or not v or not v:IsAttached() then return abortClean(ctx, "Missing refs") end
                if uiSys:IsEcuLaptopOpen() or uiSys:HasActiveEcuController() then return abortClean(ctx, "ESC did not close weapon-drawn ECU") end
                holsterWeapon(pl)
                setPlayerLateral(pl, v, 3.85, 90.0) -- 3.853m 3D (> 3.0m old, <= 4.0m new)
                return "done", "Closed ECU, holstered, moved to 3.85m (<= 4.0m)"
            end
        })
        table.insert(steps, helpers.waitDelayStep("wait_385m_hint_poll", 0.7))
        table.insert(steps, helpers.requestKeyPulseStep("f6_phys_r_at_385m", "R", { holdMs = 180 }))
        table.insert(steps, helpers.waitDelayStep("wait_385m_open", 0.6))
        table.insert(steps, {
            name = "assert_385m_open_ok",
            timeoutSec = 8.0,
            fn = function(ctx, _)
                local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                if not uiSys or not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() or not uiSys:IsEcuRootVisible() then
                    if ctx.stepElapsed < 2.5 then return "wait" end
                    return abortClean(ctx, "Physical [R] failed to open ECU at 3.85m (<= 4.0m)!")
                end
                return "done", "Extended +1.0m proximity (3.85m <= 4.0m) opened ECU cleanly"
            end
        })
        table.insert(steps, helpers.requestKeyPulseStep("f6_phys_esc_385m_close", "ESC"))
        table.insert(steps, helpers.waitDelayStep("wait_385m_close", 0.5))
        table.insert(steps, {
            name = "move_to_55m_outside_4m_radius",
            timeoutSec = 8.0,
            fn = function(ctx, _)
                local uiSys, pl, v = helpers.getSystem("Edgerunners2079GarageUI"), Game.GetPlayer(), ctx.data.veh
                if not uiSys or not pl or not v then return abortClean(ctx, "Missing refs") end
                if uiSys:IsEcuLaptopOpen() then return abortClean(ctx, "ESC did not close 3.85m ECU") end
                setPlayerLateral(pl, v, 5.5, 90.0)
                return "done", "Moved to 5.5m (> 4.0m radius)"
            end
        })
        table.insert(steps, helpers.waitDelayStep("wait_55m_hint_clear", 0.5))
        table.insert(steps, helpers.requestKeyPulseStep("f6_phys_r_at_55m_reject", "R", { holdMs = 500 }))
        table.insert(steps, helpers.waitDelayStep("wait_55m_reject_check", 0.5))
        table.insert(steps, {
            name = "assert_55m_rejected_and_mount_car",
            timeoutSec = 10.0,
            fn = function(ctx, _)
                local uiSys, hudSys = helpers.getSystem("Edgerunners2079GarageUI"), helpers.getSystem("Edgerunners2079HudSystem")
                local garageSys, v = helpers.getSystem("Edgerunners2079GarageTuningSystem"), ctx.data.veh
                if not uiSys or not garageSys or not v then return abortClean(ctx, "Missing refs") end
                if uiSys:IsEcuLaptopOpen() then return abortClean(ctx, "BUG: [R] opened ECU at 5.5m (> 4.0m)!") end
                if hudSys and hudSys:GetEcuHintVisible() then return abortClean(ctx, "BUG: HUD pill visible at 5.5m (> 4.0m)!") end
                if not ctx.data.mntSent then ctx.data.mntSent = true; garageSys:MountPlayerInVehicle(v); return "wait" end
                if not v:IsPlayerMounted() then return "wait" end
                return "done", "5.5m reject PASS; mounted car for mounted negative control"
            end
        })
        table.insert(steps, helpers.waitDelayStep("wait_mounted_neg", 0.5))
        table.insert(steps, helpers.requestKeyPulseStep("f6_phys_r_mounted_reject", "R", { holdMs = 180 }))
        table.insert(steps, helpers.waitDelayStep("wait_mounted_reject_check", 0.45))
        table.insert(steps, {
            name = "assert_mounted_rejected_and_cleanup",
            timeoutSec = 8.0,
            fn = function(ctx, _)
                local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                local openMounted = uiSys and uiSys:IsEcuLaptopOpen() or false
                cleanupEcuProbe(helpers, ctx, slot)
                if openMounted then return "abort", "BUG: Physical [R] opened ECU while mounted!" end
                return "done", "Mounted [R] negative control PASS; cleaned up"
            end
        })
        return steps
    end)

    -- Atomic Probe 2: Walk-Around Mode While ECU Open + >15m Auto-Close + Reopen
    register("probe_ecu_walk_around_mode", function(helpers, _)
        local name, slot = "probe_ecu_walk_around_mode", 3
        local steps = buildStageHellaSteps(helpers, slot, false)
        local function abortClean(ctx, msg) cleanupEcuProbe(helpers, ctx, slot); return "abort", msg end

        table.insert(steps, {
            name = "position_player_near_car",
            timeoutSec = 8.0,
            fn = function(ctx, _)
                local pl, v = Game.GetPlayer(), ctx.data.veh
                if not pl or not v or not v:IsAttached() then return abortClean(ctx, "Missing player/veh") end
                setPlayerLateral(pl, v, 2.8, 0.0) -- parallel lane beside car for unobstructed W walk
                return "done", "Positioned V 2.8m beside Hella with clear forward walking lane"
            end
        })
        table.insert(steps, helpers.waitDelayStep("wait_pos_settle", 0.5))
        table.insert(steps, helpers.requestKeyPulseStep("f6_walk_open_r", "R", { holdMs = 180 }))
        table.insert(steps, helpers.waitDelayStep("wait_walk_ecu_open", 0.6))
        table.insert(steps, {
            name = "assert_cursor_mode_initial",
            timeoutSec = 8.0,
            fn = function(ctx, _)
                local uiSys, pl, v = helpers.getSystem("Edgerunners2079GarageUI"), Game.GetPlayer(), ctx.data.veh
                if not uiSys or not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() or not uiSys:IsEcuRootVisible() then
                    if ctx.stepElapsed < 2.5 then return "wait" end
                    local d = (pl and v and v:IsAttached()) and Vector4.Distance(pl:GetWorldPosition(), v:GetWorldPosition()) or -1.0
                    return abortClean(ctx, string.format("Physical [R] did not open ECU in Cursor Mode! open=%s ctrl=%s vis=%s dist=%.2f blk=%s",
                        tostring(uiSys and uiSys:IsEcuLaptopOpen()), tostring(uiSys and uiSys:HasActiveEcuController()),
                        tostring(uiSys and uiSys:IsEcuRootVisible()), d, tostring(uiSys and uiSys:DescribeEcuOpenBlockerForTest())))
                end
                if uiSys:GetEcuRootOpacity() < 0.95 or uiSys:GetEcuChildCount() < 10 then
                    return abortClean(ctx, string.format("ECU render fail: op=%.2f ch=%d", uiSys:GetEcuRootOpacity(), uiSys:GetEcuChildCount()))
                end
                if uiSys:IsEcuWalkModeActive() or not uiSys:IsEcuModalContextPushed() or helpers.isInMenuNow() then
                    return abortClean(ctx, string.format("Expected Cursor Mode: walk=%s modal=%s inMenu=%s",
                        tostring(uiSys:IsEcuWalkModeActive()), tostring(uiSys:IsEcuModalContextPushed()), tostring(helpers.isInMenuNow())))
                end
                return "done", "Initial Cursor Mode OK (modal=true, walk=false, inMenu=false)"
            end
        })
        table.insert(steps, helpers.requestKeyPulseStep("f6_tab_enter_walk_mode", "TAB"))
        table.insert(steps, helpers.waitDelayStep("wait_walk_mode_on", 0.45))
        table.insert(steps, {
            name = "assert_walk_mode_active_and_record_pos",
            timeoutSec = 8.0,
            fn = function(ctx, _)
                local uiSys, pl = helpers.getSystem("Edgerunners2079GarageUI"), Game.GetPlayer()
                if not uiSys or not pl then return abortClean(ctx, "Missing refs") end
                if not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() or not uiSys:IsEcuRootVisible() or uiSys:GetEcuRootOpacity() < 0.95 then
                    return abortClean(ctx, "ECU drawer lost after [TAB] entering Walk Mode!")
                end
                if not uiSys:IsEcuWalkModeActive() or uiSys:IsEcuModalContextPushed() or helpers.isInMenuNow() then
                    return abortClean(ctx, string.format("Walk Mode mismatch: walk=%s modal=%s inMenu=%s",
                        tostring(uiSys:IsEcuWalkModeActive()), tostring(uiSys:IsEcuModalContextPushed()), tostring(helpers.isInMenuNow())))
                end
                local p0 = pl:GetWorldPosition()
                ctx.data.walkStart = { x = p0.x, y = p0.y, z = p0.z }
                return "done", string.format("Walk Mode ON via [TAB] (modal=false); start=(%.2f, %.2f)", p0.x, p0.y)
            end
        })
        table.insert(steps, helpers.requestKeyPulseStep("f6_hold_w_walk_with_ecu_open", "W", { holdMs = 950 }))
        table.insert(steps, helpers.waitDelayStep("wait_walk_move_settle", 0.35))
        table.insert(steps, {
            name = "assert_wasd_displacement_with_ecu_open",
            timeoutSec = 8.0,
            fn = function(ctx, _)
                local uiSys, pl = helpers.getSystem("Edgerunners2079GarageUI"), Game.GetPlayer()
                if not uiSys or not pl or not ctx.data.walkStart then return abortClean(ctx, "Missing refs/pos") end
                local p1 = pl:GetWorldPosition()
                local dx, dy = p1.x - ctx.data.walkStart.x, p1.y - ctx.data.walkStart.y
                local dist2d = math.sqrt(dx * dx + dy * dy)
                if dist2d < 1.0 then
                    return abortClean(ctx, string.format("V failed to walk with W while ECU open! dist2d=%.3fm (<1.0m)", dist2d))
                end
                if not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() or not uiSys:IsEcuRootVisible() or uiSys:GetEcuRootOpacity() < 0.95 then
                    return abortClean(ctx, "ECU drawer closed/dimmed during WASD walk-around!")
                end
                if not uiSys:IsEcuWalkModeActive() or helpers.isInMenuNow() then
                    return abortClean(ctx, string.format("Unexpected state after walk: walk=%s inMenu=%s",
                        tostring(uiSys:IsEcuWalkModeActive()), tostring(helpers.isInMenuNow())))
                end
                ctx.data.walkDistM = dist2d
                return "done", string.format("WASD walk PASS: moved %.2fm while left-side ECU drawer stayed live", dist2d)
            end
        })
        table.insert(steps, helpers.requestScreenshotStep(name, "f6_ecu_walk_mode_open", { requireCapture = true }))
        table.insert(steps, helpers.requestKeyPulseStep("f6_tab_return_cursor_mode", "TAB"))
        table.insert(steps, helpers.waitDelayStep("wait_cursor_mode_return", 0.45))
        table.insert(steps, {
            name = "assert_cursor_return_and_live_mutation",
            timeoutSec = 8.0,
            fn = function(ctx, _)
                local uiSys, stateSys = helpers.getSystem("Edgerunners2079GarageUI"), helpers.getSystem("Edgerunners2079StateSystem")
                if not uiSys or not stateSys then return abortClean(ctx, "Missing refs") end
                if not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() or not uiSys:IsEcuRootVisible() then
                    return abortClean(ctx, "ECU drawer lost returning to Cursor Mode via [TAB]!")
                end
                if uiSys:IsEcuWalkModeActive() or not uiSys:IsEcuModalContextPushed() or helpers.isInMenuNow() then
                    return abortClean(ctx, string.format("Cursor return failed: walk=%s modal=%s inMenu=%s",
                        tostring(uiSys:IsEcuWalkModeActive()), tostring(uiSys:IsEcuModalContextPushed()), tostring(helpers.isInMenuNow())))
                end
                if not uiSys:InvokeEcuAction(1, 2, 0) or not uiSys:InvokeEcuAction(7, slot, 2) or stateSys:GetSlotPaint(slot) ~= 2 then
                    return abortClean(ctx, "ECU Tab 2 paint mutation failed after Walk -> Cursor round-trip!")
                end
                return "done", "Returned to Cursor Mode via [TAB]; Tab 2 paint mutation persisted"
            end
        })
        table.insert(steps, helpers.requestKeyPulseStep("f6_esc_close_ecu", "ESC"))
        table.insert(steps, helpers.waitDelayStep("wait_esc_close", 0.5))
        table.insert(steps, {
            name = "assert_closed_and_reposition_for_reopen",
            timeoutSec = 8.0,
            fn = function(ctx, _)
                local uiSys, pl, v = helpers.getSystem("Edgerunners2079GarageUI"), Game.GetPlayer(), ctx.data.veh
                if not uiSys or not pl or not v or not v:IsAttached() then return abortClean(ctx, "Missing refs") end
                if uiSys:IsEcuLaptopOpen() or uiSys:HasActiveEcuController() then
                    return abortClean(ctx, "Physical [ESC] failed to close ECU after Walk/Cursor round-trip!")
                end
                setPlayerLateral(pl, v, 2.5, 90.0)
                return "done", "ESC close PASS (0 stuck tokens); ready for [R] reopen + >15m auto-close"
            end
        })
        table.insert(steps, helpers.waitDelayStep("wait_reopen_pos", 0.4))
        table.insert(steps, helpers.requestKeyPulseStep("f6_r_reopen_ecu", "R", { holdMs = 180 }))
        table.insert(steps, helpers.waitDelayStep("wait_r_reopen", 0.6))
        table.insert(steps, {
            name = "assert_reopen_enter_walk_and_move_17m",
            timeoutSec = 8.0,
            fn = function(ctx, _)
                local uiSys, pl, v = helpers.getSystem("Edgerunners2079GarageUI"), Game.GetPlayer(), ctx.data.veh
                if not uiSys or not pl or not v or not v:IsAttached() then return abortClean(ctx, "Missing refs") end
                if not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() or not uiSys:IsEcuRootVisible() then
                    return abortClean(ctx, "Physical [R] reopen failed (stuck-token latch regression)!")
                end
                if not uiSys:InvokeEcuAction(59, 1, 0) or not uiSys:IsEcuWalkModeActive() then
                    return abortClean(ctx, "ECU action 59 (Walk Mode ON) failed on reopened controller!")
                end
                setPlayerLateral(pl, v, 17.5, 90.0) -- > 15.0m auto-close radius
                return "done", "Reopened cleanly, enabled Walk Mode via action 59, moved 17.5m (>15m)"
            end
        })
        table.insert(steps, helpers.waitDelayStep("wait_17m_autoclose", 0.7))
        table.insert(steps, {
            name = "assert_15m_autoclose_and_cleanup",
            timeoutSec = 8.0,
            fn = function(ctx, _)
                local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                local stillOpen = uiSys and (uiSys:IsEcuLaptopOpen() or uiSys:HasActiveEcuController()) or false
                cleanupEcuProbe(helpers, ctx, slot)
                if stillOpen then return "abort", "ECU failed to auto-close after walking > 15.0m away!" end
                return "done", "Auto-close (>15.0m) PASS; 0 stuck tokens/crashes; cleaned up"
            end
        })
        return steps
    end)
end
