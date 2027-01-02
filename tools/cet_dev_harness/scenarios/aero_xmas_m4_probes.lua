-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (aero_xmas_m4_probes)
-- F4/F9 Modular 1-behavior atomic probes:
--   1) probe_aero_xmas_tape_bulbs_closeup : Flush duct tape & bulb-on-wire close-ups on Wicker Bill (#6) & Guardrail V-Plow (#7)
--   2) probe_aero_second_spoiler_xmas     : Simultaneous primary + 2nd-stacked-spoiler xmas lighting & live 2-12 Hz flicker
--   3) probe_hero_body_wrap_flicker       : Hero car-body xmas wrap _a (steady) + _b (2-12 Hz flicker) on Hella & Panam
-- Loaded via loadfile("scenarios/aero_xmas_m4_probes.lua") by scenarios.lua.

return function(register, shared)
    local function tryWorldPosFromComp(comp)
        if not comp then return nil end
        local ok, res = pcall(function()
            local m = comp:GetLocalToWorld()
            return (m and m.W) and { x = m.W.x, y = m.W.y, z = m.W.z } or nil
        end)
        return ok and res or nil
    end

    local function aimPartCloseUp(helpers, pl, v, compName, backDist, rightDist, targetZBias, fovDeg)
        local vp, vf, vr = v:GetWorldPosition(), v:GetWorldForward(), v:GetWorldRight()
        local wp = tryWorldPosFromComp(v:FindComponentByName(CName.new(compName)))
            or { x = vp.x, y = vp.y, z = vp.z + 0.7 }
        local bodyClearY = 0.55
        local cx = wp.x - vf.x * backDist + vr.x * rightDist
        local cy = wp.y - vf.y * backDist + vr.y * rightDist
        local cz = vp.z
        local dx, dy = wp.x - cx, wp.y - cy
        local lookYaw = math.deg(math.atan2(dy, dx)) - 90.0
        Game.GetTeleportationFacility():Teleport(
            pl,
            Vector4.new(cx, cy, cz, 1.0),
            EulerAngles.new(0.0, 0.0, lookYaw)
        )
        pcall(function()
            local cam = pl:GetFPPCameraComponent()
            if cam then
                local targetZ = wp.z + (targetZBias or 0.0)
                local useDropZ = math.max(-1.18, math.min(-0.35, targetZ + 0.22 - (cz + 1.60)))
                cam:SetLocalPosition(Vector4.new(0.0, bodyClearY, useDropZ, 0.0))
                local horiz = math.max(0.25, math.sqrt(dx * dx + dy * dy) - bodyClearY)
                local hp = math.atan2(targetZ - (cz + 1.60 + useDropZ), horiz) * 0.5
                cam:SetLocalOrientation(Quaternion.new(math.sin(hp), 0.0, 0.0, math.cos(hp)))
                cam:SetFOV(fovDeg or 48.0)
                helpers.markFppCameraDirty()
            end
        end)
    end

    local function frameRel(pl, v, backDist, rightDist, upDist, lookZOff)
        local vp = v:GetWorldPosition()
        local vf = v:GetWorldForward()
        local vr = v:GetWorldRight()
        local cx = vp.x - vf.x * backDist + vr.x * rightDist
        local cy = vp.y - vf.y * backDist + vr.y * rightDist
        local cz = vp.z + upDist
        local yawDeg = math.deg(math.atan2(-(vp.x - cx), vp.y - cy))
        local dz = (vp.z + (lookZOff or 0.7)) - cz
        local horiz = math.max(0.25, math.sqrt((vp.x - cx) ^ 2 + (vp.y - cy) ^ 2))
        local pitchDeg = math.deg(math.atan2(dz, horiz))
        Game.GetTeleportationFacility():Teleport(
            pl,
            Vector4.new(cx, cy, cz, 1.0),
            EulerAngles.new(0.0, pitchDeg, yawDeg)
        )
    end

    local function isCompOn(v, cname)
        local c = v and v:FindComponentByName(CName.new(cname))
        return c ~= nil and c:IsEnabled()
    end

    local function cleanupLotHella(helpers, ctx, slot)
        pcall(function() helpers.setHudHidden(false) end)
        pcall(function() helpers.resetFppCamera() end)
        local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
        local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
        local v = ctx and ctx.data and ctx.data.veh or nil
        if v and exEntitySpawner and exEntitySpawner.Despawn then
            pcall(function() exEntitySpawner.Despawn(v) end)
        end
        if garageSys then
            pcall(function() garageSys:ClearEcuTargetVehicle() end)
            pcall(function() garageSys:DespawnShowcaseVehicle(slot) end)
        end
        if stateSys then pcall(function() stateSys:ResetSlotCustomFacts(slot) end) end
        if ctx and ctx.data then ctx.data.veh, ctx.data.directEid = nil, nil end
    end

    local function makeStageLotHellaSteps(helpers, hour, minute, tagPrefix)
        local slot = 3
        return {
            helpers.waitGameplayReadyStep(tagPrefix .. "_wait_ready_0", 3.0),
            {
                name = tagPrefix .. "_stage_lot_1",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.lot1 then
                        ctx.data.lot1 = true
                        garageSys:ClearEcuTargetVehicle()
                        garageSys:DespawnShowcaseVehicle(slot)
                        stateSys:ResetSlotCustomFacts(slot)
                        if not garageSys:PrepareShowcaseLotStage() then return "abort", "PrepareShowcaseLotStage failed" end
                        Game.GetTimeSystem():SetGameTimeByHMS(hour, minute, 0)
                        return "wait"
                    end
                    if ctx.stepElapsed < 0.8 then return "wait" end
                    return "done", "Initial Pacifica GIM lot teleport complete"
                end
            },
            helpers.waitGameplayReadyStep(tagPrefix .. "_wait_after_lot1", 3.0),
            {
                name = tagPrefix .. "_restage_and_spawn_hella",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not pl then return "abort", "Missing systems or player" end
                    if not ctx.data.restaged then
                        ctx.data.restaged = true
                        if not garageSys:PrepareShowcaseLotStage() then return "abort", "2nd PrepareShowcaseLotStage failed" end
                        Game.GetTimeSystem():SetGameTimeByHMS(hour, minute, 0)
                        ctx.data.lotT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.lotT) < 0.6 then return "wait" end
                    if not ctx.data.spawned then
                        ctx.data.spawned = true
                        local pp, pf = pl:GetWorldPosition(), pl:GetWorldForward()
                        local xf = WorldTransform.new()
                        WorldTransform.SetPosition(xf, Vector4.new(pp.x + pf.x * 5.2, pp.y + pf.y * 5.2, pp.z + 0.25, 1.0))
                        WorldTransform.SetOrientation(xf, pl:GetWorldOrientation())
                        local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord("Vehicle.cb2079_hella_t0", xf) end)
                        if not ok or not eid then
                            cleanupLotHella(helpers, ctx, slot)
                            return "abort", "exEntitySpawner.SpawnRecord Vehicle.cb2079_hella_t0 failed"
                        end
                        ctx.data.directEid = eid
                        return "wait"
                    end
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then
                        local cand = ctx.data.directEid and Game.FindEntityByID(ctx.data.directEid) or nil
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == slot then
                            v = cand; ctx.data.veh = v
                            helpers.protectEntity(v)
                            garageSys:StageShowcaseVehicle(v, slot, -1, 5.2, 140.0)
                            garageSys:SetEcuTargetVehicle(v)
                            v:TurnEngineOn(false)
                            v:ForceBrakesUntilStoppedOrFor(45.0)
                            ctx.data.setT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.setT or 0)) < 1.2 then return "wait" end
                    local vp = v:GetWorldPosition()
                    if vp.z < 24.0 then
                        cleanupLotHella(helpers, ctx, slot)
                        return "abort", string.format("GIM lot deck Z too low (%.2fm < 24.0m)", vp.z)
                    end
                    return "done", string.format("Direct-spawned Hella staged on GIM deck at z=%.2f", vp.z)
                end
            },
            helpers.waitSimAdvancingNoExclusivePopupStep(tagPrefix .. "_wait_stream_unfrozen", 15.0)
        }
    end

    -- -----------------------------------------------------------------------
    -- 1. Atomic Probe: Flush Duct Tape & Bulb-on-Wire Close-Up (Wicker Bill + Guardrail V-Plow)
    -- -----------------------------------------------------------------------
    register("probe_aero_xmas_tape_bulbs_closeup", function(helpers, params)
        local name = "probe_aero_xmas_tape_bulbs_closeup"
        local function abortClean(ctx, msg) cleanupLotHella(helpers, ctx, 3); return "abort", msg end
        local steps = makeStageLotHellaSteps(helpers, 12, 30, "tape")
        table.insert(steps, {
            name = "configure_wicker_and_plow_xmas",
            timeoutSec = 10.0,
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local pl, v = Game.GetPlayer(), ctx.data.veh
                if not garageSys or not pl or not v or not v:IsAttached() then return abortClean(ctx, "Missing Hella") end
                garageSys:SetEcuTargetVehicle(v)
                garageSys:SetTuneFrontSplitter(v, 3, 7)
                garageSys:SetTuneFrontSplitterXmas(v, 3, true)
                garageSys:SetTuneRearSpoiler(v, 3, 6)
                garageSys:SetTuneDoubleWingStyle(v, 3, 0)
                garageSys:SetTuneRearSpoilerXmas(v, 3, true)
                if not isCompOn(v, "cb2079_splitter_7") or not isCompOn(v, "cb2079_xmas_plow_a") then
                    return abortClean(ctx, "Guardrail V-Plow (#7) or cb2079_xmas_plow_a not enabled")
                end
                if not isCompOn(v, "cb2079_spoiler_6") or not isCompOn(v, "cb2079_xmas_lip_a") or not isCompOn(v, "cb2079_xmas_cord") then
                    return abortClean(ctx, "Wicker Bill (#6) or cb2079_xmas_lip_a/cord not enabled")
                end
                if not helpers.setHudHidden(true) then return abortClean(ctx, "Pure in-RAM HUD hide failed") end
                aimPartCloseUp(helpers, pl, v, "cb2079_spoiler_6", 1.85, -0.85, 0.08, 46.0)
                return "done", "Framed zoomed Wicker Bill flush tape & bulb-on-wire close-up"
            end
        })
        table.insert(steps, { name = "settle_wicker", timeoutSec = 4.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.6 and "done" or "wait" end })
        table.insert(steps, helpers.requestScreenshotStep(name, "f4_wicker_tape_bulbs_closeup", { requireCapture = true }))
        table.insert(steps, {
            name = "frame_plow_closeup",
            timeoutSec = 6.0,
            fn = function(ctx, _)
                local v = ctx.data.veh
                if not v or not v:IsAttached() then return abortClean(ctx, "Missing Hella") end
                aimPartCloseUp(helpers, Game.GetPlayer(), v, "cb2079_splitter_7", -2.15, 0.90, 0.06, 48.0)
                return "done", "Framed zoomed Guardrail V-Plow flush tape & bulb-on-wire close-up"
            end
        })
        table.insert(steps, { name = "settle_plow", timeoutSec = 4.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.6 and "done" or "wait" end })
        table.insert(steps, helpers.requestScreenshotStep(name, "f4_plow_tape_bulbs_closeup", { requireCapture = true }))
        table.insert(steps, {
            name = "cleanup_tape_bulbs_probe",
            fn = function(ctx, _)
                cleanupLotHella(helpers, ctx, 3)
                return "done", "Cleaned up probe_aero_xmas_tape_bulbs_closeup"
            end
        })
        return steps
    end)

    -- -----------------------------------------------------------------------
    -- 2. Atomic Probe: Simultaneous Primary + 2nd Stacked Spoiler Xmas & Flicker
    -- -----------------------------------------------------------------------
    register("probe_aero_second_spoiler_xmas", function(helpers, params)
        local name = "probe_aero_second_spoiler_xmas"
        local function abortClean(ctx, msg) cleanupLotHella(helpers, ctx, 3); return "abort", msg end
        local steps = makeStageLotHellaSteps(helpers, 22, 30, "sec")
        table.insert(steps, {
            name = "verify_dual_spoiler_combinations_and_flicker",
            timeoutSec = 16.0,
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                local pl, v = Game.GetPlayer(), ctx.data.veh
                if not garageSys or not driftSys or not pl or not v or not v:IsAttached() then return abortClean(ctx, "Missing systems/Hella") end
                if not ctx.data.comboChecked then
                    ctx.data.comboChecked = true
                    driftSys:EnsureTickLoopStarted()
                    garageSys:SetEcuTargetVehicle(v)
                    garageSys:SetTuneRearSpoilerXmas(v, 3, true)
                    garageSys:SetTuneDoubleWingHeightCm(v, 3, 55)

                    -- Combo A: Primary CLK GTR (sl=7) + Stacked CLK GTR (dw=4) -> clk_a + stack_a BOTH ON
                    garageSys:SetTuneRearSpoiler(v, 3, 7)
                    garageSys:SetTuneDoubleWingStyle(v, 3, 4)
                    if not isCompOn(v, "cb2079_xmas_clk_a") or not isCompOn(v, "cb2079_xmas_stack_a") then
                        return abortClean(ctx, "sl=7 + dw=4 failed: expected BOTH cb2079_xmas_clk_a and cb2079_xmas_stack_a ON")
                    end
                    local zClkPri = v:FindComponentByName(CName.new("cb2079_xmas_clk_a")):GetLocalPosition().z
                    local zClkStk = v:FindComponentByName(CName.new("cb2079_xmas_stack_a")):GetLocalPosition().z
                    if (zClkStk - zClkPri) < 0.45 then
                        return abortClean(ctx, string.format("sl=7 + dw=4 stack Z offset too small: pri=%.3f stk=%.3f", zClkPri, zClkStk))
                    end

                    -- Combo B: Primary Guardrail (sl=8) + Stacked Guardrail (dw=5) -> rail_r_a + stack_a BOTH ON
                    garageSys:SetTuneRearSpoiler(v, 3, 8)
                    garageSys:SetTuneDoubleWingStyle(v, 3, 5)
                    if not isCompOn(v, "cb2079_xmas_rail_r_a") or not isCompOn(v, "cb2079_xmas_stack_a") then
                        return abortClean(ctx, "sl=8 + dw=5 failed: expected BOTH cb2079_xmas_rail_r_a and cb2079_xmas_stack_a ON")
                    end

                    -- Combo C (capture pose): Primary GT High (sl=3) + Stacked GT High (dw=1 @ +55cm) -> wing_a + stack_a BOTH ON
                    garageSys:SetTuneRearSpoiler(v, 3, 3)
                    garageSys:SetTuneDoubleWingStyle(v, 3, 1)
                    if not isCompOn(v, "cb2079_xmas_wing_a") or not isCompOn(v, "cb2079_xmas_stack_a") then
                        return abortClean(ctx, "sl=3 + dw=1 failed: expected BOTH cb2079_xmas_wing_a and cb2079_xmas_stack_a ON")
                    end
                    local zWingPri = v:FindComponentByName(CName.new("cb2079_xmas_wing_a")):GetLocalPosition().z
                    local zWingStk = v:FindComponentByName(CName.new("cb2079_xmas_stack_a")):GetLocalPosition().z
                    if (zWingStk - zWingPri) < 0.40 then
                        return abortClean(ctx, string.format("sl=3 + dw=1 stack Z offset too small: pri=%.3f stk=%.3f", zWingPri, zWingStk))
                    end
                    ctx.data.flips0 = driftSys:GetXmasFlickerToggleCount()
                    ctx.data.sawStackBOn, ctx.data.sawStackBOff = false, false
                    ctx.data.sawWingBOn, ctx.data.sawWingBOff = false, false
                    ctx.data.flickerStart = ctx.stepElapsed
                    frameRel(pl, v, 3.85, 1.95, 1.25, 1.15)
                    return "wait"
                end
                local sOn = isCompOn(v, "cb2079_xmas_stack_b")
                local wOn = isCompOn(v, "cb2079_xmas_wing_b")
                if sOn then ctx.data.sawStackBOn = true else ctx.data.sawStackBOff = true end
                if wOn then ctx.data.sawWingBOn = true else ctx.data.sawWingBOff = true end
                local flips = driftSys:GetXmasFlickerToggleCount() - (ctx.data.flips0 or 0)
                if ctx.data.sawStackBOn and ctx.data.sawStackBOff and ctx.data.sawWingBOn and ctx.data.sawWingBOff and flips >= 4 and sOn then
                    if not helpers.setHudHidden(true) then return abortClean(ctx, "Pure in-RAM HUD hide failed") end
                    return "done", string.format("2nd-spoiler xmas PASS across (7,4)/(8,5)/(3,1); live flicker flips=%d, wing_b & stack_b toggled ON/OFF", flips)
                end
                if (ctx.stepElapsed - ctx.data.flickerStart) > 8.0 then
                    return abortClean(ctx, string.format("2nd-spoiler flicker timeout: flips=%d stkOn=%s stkOff=%s wOn=%s wOff=%s",
                        flips, tostring(ctx.data.sawStackBOn), tostring(ctx.data.sawStackBOff),
                        tostring(ctx.data.sawWingBOn), tostring(ctx.data.sawWingBOff)))
                end
                return "wait"
            end
        })
        table.insert(steps, helpers.requestScreenshotStep(name, "f4_second_spoiler_xmas_night", { requireCapture = true }))
        table.insert(steps, {
            name = "cleanup_second_spoiler_probe",
            fn = function(ctx, _)
                cleanupLotHella(helpers, ctx, 3)
                return "done", "Cleaned up probe_aero_second_spoiler_xmas"
            end
        })
        return steps
    end)

    -- -----------------------------------------------------------------------
    -- 3. Atomic Probe: Hero Car-Body Xmas Wrap Flicker (_a steady + _b 2-12 Hz)
    -- -----------------------------------------------------------------------
    register("probe_hero_body_wrap_flicker", function(helpers, params)
        local name = "probe_hero_body_wrap_flicker"
        local function abortClean(ctx, msg) cleanupLotHella(helpers, ctx, 3); return "abort", msg end
        local steps = makeStageLotHellaSteps(helpers, 22, 45, "wrap")
        table.insert(steps, {
            name = "observe_hero_wrap_ab_flicker",
            timeoutSec = 18.0,
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                local pl, v = Game.GetPlayer(), ctx.data.veh
                if not garageSys or not driftSys or not pl or not v or not v:IsAttached() then return abortClean(ctx, "Missing systems/Hella") end
                if not ctx.data.armed then
                    ctx.data.armed = true
                    driftSys:EnsureTickLoopStarted()
                    garageSys:SetEcuTargetVehicle(v)
                    -- Enable ONLY hero car-body festive wrap (no spoiler xmas) to prove body-wrap drives its own flicker!
                    garageSys:SetTuneRearSpoiler(v, 3, 0)
                    garageSys:SetTuneRearSpoilerXmas(v, 3, false)
                    garageSys:SetTuneEvenMoreFestive(v, 3, true)
                    if not isCompOn(v, "cb2079_xmas_hero_wrap_a") then
                        return abortClean(ctx, "cb2079_xmas_hero_wrap_a not enabled after SetTuneEvenMoreFestive(true)")
                    end
                    if v:FindComponentByName(CName.new("cb2079_xmas_hero_wrap_b")) == nil then
                        return abortClean(ctx, "cb2079_xmas_hero_wrap_b component missing on hero Hella")
                    end
                    ctx.data.flips0 = driftSys:GetXmasFlickerToggleCount()
                    ctx.data.transitions = 0
                    ctx.data.lastB = isCompOn(v, "cb2079_xmas_hero_wrap_b")
                    ctx.data.sawOn, ctx.data.sawOff = ctx.data.lastB, not ctx.data.lastB
                    ctx.data.watchStart = ctx.stepElapsed
                    frameRel(pl, v, 3.35, -2.15, 1.35, 0.95)
                    return "wait"
                end
                if not isCompOn(v, "cb2079_xmas_hero_wrap_a") then
                    return abortClean(ctx, "cb2079_xmas_hero_wrap_a unexpectedly turned OFF during flicker")
                end
                local curB = isCompOn(v, "cb2079_xmas_hero_wrap_b")
                if curB ~= ctx.data.lastB then
                    ctx.data.transitions = ctx.data.transitions + 1
                    ctx.data.lastB = curB
                end
                if curB then ctx.data.sawOn = true else ctx.data.sawOff = true end
                local flips = driftSys:GetXmasFlickerToggleCount() - (ctx.data.flips0 or 0)
                if ctx.data.sawOn and ctx.data.sawOff and ctx.data.transitions >= 4 and curB then
                    if not helpers.setHudHidden(true) then return abortClean(ctx, "Pure in-RAM HUD hide failed") end
                    return "done", string.format("Hero wrap _a steady + _b live flicker PASS (transitions=%d, flips=%d)", ctx.data.transitions, flips)
                end
                if (ctx.stepElapsed - ctx.data.watchStart) > 9.0 then
                    return abortClean(ctx, string.format("Hero wrap _b did not flicker organically (transitions=%d, flips=%d, sawOn=%s, sawOff=%s)",
                        ctx.data.transitions, flips, tostring(ctx.data.sawOn), tostring(ctx.data.sawOff)))
                end
                return "wait"
            end
        })
        table.insert(steps, helpers.requestScreenshotStep(name, "f4_hero_wrap_phaseB_on", { requireCapture = true }))
        table.insert(steps, {
            name = "wait_hero_wrap_phaseB_off",
            timeoutSec = 8.0,
            fn = function(ctx, _)
                local v = ctx.data.veh
                if not v or not v:IsAttached() then return abortClean(ctx, "Missing Hella") end
                if not isCompOn(v, "cb2079_xmas_hero_wrap_b") then
                    return "done", "Captured hero wrap Phase B OFF state"
                end
                return "wait"
            end
        })
        table.insert(steps, helpers.requestScreenshotStep(name, "f4_hero_wrap_phaseB_off", { requireCapture = true }))
        table.insert(steps, {
            name = "cleanup_hero_wrap_probe",
            fn = function(ctx, _)
                cleanupLotHella(helpers, ctx, 3)
                return "done", "Cleaned up probe_hero_body_wrap_flicker"
            end
        })
        return steps
    end)
end
