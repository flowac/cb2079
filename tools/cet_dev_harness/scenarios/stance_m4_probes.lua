-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (stance_m4_probes)
-- Loaded via loadfile("scenarios/stance_m4_probes.lua") by scenarios.lua.
-- Modular 1-behavior atomic probes for F2/F7:
--   1) probe_wheel_sizes_5tier_closeup      (0.65 / 0.85 / 1.00 / 1.10 / 1.25 Path A1 + unlinked + close-ups)
--   2) probe_wheel_offset_200mm_closeup     (-50..+200mm / -10..+40 steps + coaxial spinner + close-ups)
--   3) probe_lifted_driver_seating_tpp_fpp  (lifted & unlinked rake driver seat/camera telemetry + TPP & FPP shots)

return function(register, shared)
    local function tryWorldPosFromComp(comp)
        if not comp then return nil end
        local ok, res = pcall(function()
            local m = comp:GetLocalToWorld()
            return (m and m.W) and { x = m.W.x, y = m.W.y, z = m.W.z } or nil
        end)
        return ok and res or nil
    end

    local function getCompVsY(v, cname)
        local c = v:FindComponentByName(CName.new(cname))
        if not c then return nil, false end
        local en = false
        pcall(function() en = c:IsEnabled() == true end)
        local ok, vs = pcall(function() return c.visualScale end)
        return (ok and vs) and vs.y or nil, en
    end

    local function aimWheelCloseUp(helpers, pl, v, compName, camDist, fwdBias, fovDeg)
        camDist, fwdBias, fovDeg = camDist or 2.05, fwdBias or 0.14, fovDeg or 54.0
        local vp, vr, vf = v:GetWorldPosition(), v:GetWorldRight(), v:GetWorldForward()
        local wp = tryWorldPosFromComp(v:FindComponentByName(CName.new(compName)))
            or { x = vp.x - vr.x * 0.85, y = vp.y - vr.y * 0.85, z = vp.z + 0.36 }
        local bodyClearY = 0.55
        local effDist = camDist + bodyClearY
        local cx, cy, cz = wp.x - vr.x * effDist + vf.x * fwdBias, wp.y - vr.y * effDist + vf.y * fwdBias, vp.z
        local dx, dy = wp.x - cx, wp.y - cy
        local lookYaw = math.deg(math.atan2(dy, dx)) - 90.0
        Game.GetTeleportationFacility():Teleport(pl, Vector4.new(cx, cy, cz, 1.0), EulerAngles.new(0.0, 0.0, lookYaw))
        pcall(function()
            local cam = pl:GetFPPCameraComponent()
            if cam then
                local targetZ = wp.z + 0.04
                local useDropZ = math.max(-1.18, math.min(-0.65, targetZ - (cz + 1.60)))
                cam:SetLocalPosition(Vector4.new(0.0, bodyClearY, useDropZ, 0.0))
                local horiz = math.max(0.25, math.sqrt(dx * dx + dy * dy) - bodyClearY)
                local hp = math.atan2(targetZ - (cz + 1.60 + useDropZ), horiz) * 0.5
                cam:SetLocalOrientation(Quaternion.new(math.sin(hp), 0.0, 0.0, math.cos(hp)))
                cam:SetFOV(fovDeg); helpers.markFppCameraDirty()
            end
        end)
        return wp
    end

    local function makeStageLotBeaterSteps(helpers, slot, tagPrefix)
        return {
            helpers.waitGameplayReadyStep(tagPrefix .. "_wait_ready_0", 3.0),
            {
                name = tagPrefix .. "_prep_lot_1", timeoutSec = 10.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not stateSys or not garageSys then return "abort", "Missing systems" end
                    garageSys:DespawnShowcaseVehicle(slot); stateSys:ResetSlotCustomFacts(slot)
                    garageSys:ResetStanceDriverBridgeForTest(); garageSys:ClearMountedDriverStanceBridge()
                    garageSys:PrepareShowcaseLotStage(); garageSys:SetShowcaseTime(12, 30)
                    return "done", "Initial PrepareShowcaseLotStage invoked"
                end
            },
            helpers.waitGameplayReadyStep(tagPrefix .. "_wait_lot_settle", 3.0),
            {
                name = tagPrefix .. "_restage_lot_and_spawn", timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not stateSys or not garageSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.lotRestaged then
                        ctx.data.lotRestaged = true; garageSys:PrepareShowcaseLotStage()
                        garageSys:SetShowcaseTime(12, 30); ctx.data.lotT = ctx.stepElapsed; return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.lotT) < 0.8 then return "wait" end
                    if not ctx.data.spawned then
                        ctx.data.spawned, ctx.data.isDirectSpawn = true, true
                        local pp, pf = pl:GetWorldPosition(), pl:GetWorldForward()
                        local xf = WorldTransform.new()
                        WorldTransform.SetPosition(xf, Vector4.new(pp.x + pf.x * 5.2, pp.y + pf.y * 5.2, pp.z + 0.25, 1.0))
                        WorldTransform.SetOrientation(xf, pl:GetWorldOrientation())
                        local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord("Vehicle.cb2079_hella_t0", xf) end)
                        if not ok or not eid then return "abort", "Direct spawn Vehicle.cb2079_hella_t0 failed" end
                        ctx.data.directEid = eid; return "wait"
                    end
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then
                        local cand = Game.FindEntityByID(ctx.data.directEid)
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == slot then
                            v = cand; ctx.data.veh = v
                            garageSys:StageShowcaseVehicle(v, slot, 0, 5.2, 0.0); garageSys:SetEcuTargetVehicle(v)
                            v:TurnEngineOn(false); v:ForceBrakesUntilStoppedOrFor(45.0); ctx.data.setT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.setT or 0)) < 1.6 then return "wait" end
                    local vp = v:GetWorldPosition()
                    if vp.z < 24.0 then return "abort", string.format("Showcase lot deck Z too low (%.2fm < 24.0m)", vp.z) end
                    return "done", string.format("Beater slot %d staged on sunlit GIM deck at z=%.2f", slot, vp.z)
                end
            }
        }
    end

    local function cleanupBeater(helpers, ctx, slot)
        local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
        local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
        local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
        if uiSys and uiSys:IsEcuLaptopOpen() then pcall(function() uiSys:CloseEcuLaptop() end) end
        if garageSys then
            pcall(function() garageSys:UnmountPlayerFromVehicle(ctx.data.veh) end)
            pcall(function() garageSys:ClearMountedDriverStanceBridge() end)
            pcall(function() garageSys:ResetStanceDriverBridgeForTest() end)
            if ctx.data.isDirectSpawn and ctx.data.veh and exEntitySpawner and exEntitySpawner.Despawn then
                pcall(function() exEntitySpawner.Despawn(ctx.data.veh) end)
            else
                pcall(function() garageSys:DespawnShowcaseVehicle(slot) end)
            end
        end
        if stateSys then pcall(function() stateSys:ResetSlotCustomFacts(slot) end) end
        pcall(function() helpers.setHudHidden(false) end)
        pcall(function() helpers.resetFppCamera() end)
        ctx.data.veh, ctx.data.directEid = nil, nil
    end

    -- 1. Atomic Probe: 5 Wheel Sizes (0.65 / 0.85 / 1.00 / 1.10 / 1.25) + Unlinked
    register("probe_wheel_sizes_5tier_closeup", function(helpers, params)
        local name, slot = "probe_wheel_sizes_5tier_closeup", 3
        local steps = makeStageLotBeaterSteps(helpers, slot, "ws5")
        local sizeSpecs = {
            { ws = 3, mul = 0.65, tag = "ws5_01_065", lbl = "0.65x" },
            { ws = 1, mul = 0.85, tag = "ws5_02_085", lbl = "0.85x" },
            { ws = 0, mul = 1.00, tag = "ws5_03_100", lbl = "1.00x" },
            { ws = 2, mul = 1.10, tag = "ws5_04_110", lbl = "1.10x" },
            { ws = 4, mul = 1.25, tag = "ws5_05_125", lbl = "1.25x" },
        }
        table.insert(steps, {
            name = "ws5_setup_custom_rim_and_ecu", timeoutSec = 15.0,
            fn = function(ctx, _)
                local uiSys, v = helpers.getSystem("Edgerunners2079GarageUI"), ctx.data.veh
                if not uiSys or not v then return "abort", "Missing refs" end
                if not ctx.data.rimBaseSet then
                    local rc = v:FindComponentByName(CName.new("cb2079_rim_1_std_fl"))
                    if not rc then return "abort", "Missing cb2079_rim_1_std_fl on Hella" end
                    ctx.data.baseRimY, ctx.data.hubZByWs, ctx.data.rimBaseSet = rc.visualScale.y, {}, true
                    uiSys:OpenEcuLaptopForVehicle(v); ctx.data.ecuT = ctx.stepElapsed; return "wait"
                end
                if not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() then
                    if (ctx.stepElapsed - ctx.data.ecuT) > 6.0 then cleanupBeater(helpers, ctx, slot); return "abort", "ECU modal failed to open on Hella" end
                    return "wait"
                end
                uiSys:InvokeEcuAction(1, 1, 0); uiSys:InvokeEcuAction(30, slot, 1); uiSys:CloseEcuLaptop()
                helpers.setHudHidden(true)
                return "done", string.format("Hella TE37 base visualScale.y=%.4f ready", ctx.data.baseRimY)
            end
        })
        for _, spec in ipairs(sizeSpecs) do
            table.insert(steps, {
                name = "ws5_apply_" .. spec.tag, timeoutSec = 12.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl, v = Game.GetPlayer(), ctx.data.veh
                    if not garageSys or not stateSys or not v then cleanupBeater(helpers, ctx, slot); return "abort", "Missing refs" end
                    local k = "set_" .. spec.tag
                    if not ctx.data[k] then
                        ctx.data[k] = true; garageSys:SetTuneAxleWheelSize(v, slot, 0, spec.ws)
                        ctx.data[k .. "_t"] = ctx.stepElapsed; return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data[k .. "_t"]) < 0.75 then return "wait" end
                    local curWs, ry, ron = stateSys:GetSlotWheelSize(slot), getCompVsY(v, "cb2079_rim_1_std_fl")
                    local ratio = (ry and ctx.data.baseRimY > 0.01) and (ry / ctx.data.baseRimY) or -1.0
                    if curWs ~= spec.ws or not ron or math.abs(ratio - spec.mul) > 0.025 then
                        cleanupBeater(helpers, ctx, slot)
                        return "abort", string.format("Size %s (ws=%d) failed: fact=%d on=%s ratio=%.3f (exp %.2f)", spec.lbl, spec.ws, curWs, tostring(ron), ratio, spec.mul)
                    end
                    local wp = aimWheelCloseUp(helpers, pl, v, "cb2079_rim_1_std_fl", 2.25, 0.14, 52.0)
                    ctx.data.hubZByWs["ws_" .. tostring(spec.ws)] = wp and wp.z or nil
                    if not ctx.data[k .. "_f"] then ctx.data[k .. "_f"] = true; ctx.data[k .. "_ft"] = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data[k .. "_ft"]) < 0.55 then return "wait" end
                    return "done", string.format("Wheel size %s PASS: ws=%d ratio=%.3f hubZ=%.4f", spec.lbl, curWs, ratio, ctx.data.hubZByWs["ws_" .. tostring(spec.ws)] or -1)
                end
            })
            table.insert(steps, helpers.requestScreenshotStep(name, spec.tag, { requireCapture = true }))
        end
        table.insert(steps, {
            name = "ws5_assert_monotonic_and_unlinked_extremes", timeoutSec = 10.0,
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                local v = ctx.data.veh
                if not garageSys or not stateSys or not v then cleanupBeater(helpers, ctx, slot); return "abort", "Missing refs" end
                if not ctx.data.unlSet then
                    local hz = ctx.data.hubZByWs
                    if hz["ws_3"] and hz["ws_1"] and hz["ws_0"] and hz["ws_2"] and hz["ws_4"] then
                        if not (hz["ws_3"] < hz["ws_1"] - 0.015 and hz["ws_1"] < hz["ws_0"] - 0.010 and hz["ws_0"] < hz["ws_2"] - 0.008 and hz["ws_2"] < hz["ws_4"] - 0.012) then
                            cleanupBeater(helpers, ctx, slot)
                            return "abort", string.format("5-size hub Z not monotonic: 0.65=%.4f 0.85=%.4f 1.00=%.4f 1.10=%.4f 1.25=%.4f",
                                hz["ws_3"], hz["ws_1"], hz["ws_0"], hz["ws_2"], hz["ws_4"])
                        end
                    end
                    ctx.data.unlSet = true; garageSys:SetTuneAxlesUnlinked(v, slot, true)
                    garageSys:SetTuneAxleWheelSize(v, slot, 0, 3); garageSys:SetTuneAxleWheelSize(v, slot, 1, 4)
                    ctx.data.unlT = ctx.stepElapsed; return "wait"
                end
                if (ctx.stepElapsed - ctx.data.unlT) < 0.75 then return "wait" end
                local fWs, rWs = stateSys:GetSlotWheelSize(slot), stateSys:GetSlotRearWheelSize(slot)
                if fWs ~= 3 or rWs ~= 4 then
                    cleanupBeater(helpers, ctx, slot)
                    return "abort", string.format("Unlinked extreme wheel size fact mismatch: fWs=%d rWs=%d (exp 3,4)", fWs, rWs)
                end
                cleanupBeater(helpers, ctx, slot)
                return "done", "All 5 wheel sizes (0.65/0.85/1.00/1.10/1.25) monotonic hub Z + unlinked (3,4) persistence PASS"
            end
        })
        return steps
    end)

    -- 2. Atomic Probe: +200mm Wheel Offset (-10..+40 steps, +11 bias -> 1..51)
    register("probe_wheel_offset_200mm_closeup", function(helpers, params)
        local name, slot = "probe_wheel_offset_200mm_closeup", 3
        local steps = makeStageLotBeaterSteps(helpers, slot, "wo200")
        local offSpecs = {
            { stepVal = 0,  tag = "wo200_01_stock",     lbl = "0mm",         fwd = 0.95 },
            { stepVal = 20, tag = "wo200_02_p100",      lbl = "+100mm",      fwd = 0.95 },
            { stepVal = 40, tag = "wo200_03_p200",      lbl = "+200mm",      fwd = 0.95 },
            { stepVal = 40, tag = "wo200_04_p200_side", lbl = "+200mm side", fwd = 0.14 },
        }
        table.insert(steps, {
            name = "wo200_equip_spinner_and_check_clamps", timeoutSec = 15.0,
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                local uiSys, v = helpers.getSystem("Edgerunners2079GarageUI"), ctx.data.veh
                if not garageSys or not stateSys or not uiSys or not v then cleanupBeater(helpers, ctx, slot); return "abort", "Missing refs" end
                if not ctx.data.woOpen then
                    ctx.data.woOpen = true; garageSys:SetSlotRimStyle(slot, 5); garageSys:SetSlotSpinnerStyle(slot, 1)
                    uiSys:OpenEcuLaptopForVehicle(v); ctx.data.woT = ctx.stepElapsed; return "wait"
                end
                if not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() then
                    if (ctx.stepElapsed - ctx.data.woT) > 6.0 then cleanupBeater(helpers, ctx, slot); return "abort", "ECU failed to open" end
                    return "wait"
                end
                uiSys:InvokeEcuAction(1, 1, 0); uiSys:InvokeEcuAction(36, slot, 55)
                if stateSys:GetSlotWheelOffset(slot) ~= 40 then cleanupBeater(helpers, ctx, slot); return "abort", "Offset +55 did not clamp to +40" end
                uiSys:InvokeEcuAction(36, slot, -20)
                if stateSys:GetSlotWheelOffset(slot) ~= -10 then cleanupBeater(helpers, ctx, slot); return "abort", "Offset -20 did not clamp to -10" end
                garageSys:SetTuneAxlesUnlinked(v, slot, true); garageSys:SetTuneOffset(v, slot, 0, 40); garageSys:SetTuneOffset(v, slot, 1, 20)
                if stateSys:GetSlotWheelOffset(slot) ~= 40 or stateSys:GetSlotRearWheelOffset(slot) ~= 20 then
                    cleanupBeater(helpers, ctx, slot); return "abort", "Unlinked offset F/R mismatch"
                end
                garageSys:SetTuneAxlesUnlinked(v, slot, false); uiSys:CloseEcuLaptop(); helpers.setHudHidden(true)
                return "done", "ECU offset clamps (-10..+40 -> -50..+200mm) and unlinked F=+40/R=+20 persistence PASS"
            end
        })
        for _, spec in ipairs(offSpecs) do
            table.insert(steps, {
                name = "wo200_apply_" .. spec.tag, timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl, v = Game.GetPlayer(), ctx.data.veh
                    if not garageSys or not stateSys or not v then cleanupBeater(helpers, ctx, slot); return "abort", "Missing refs" end
                    local k = "off_" .. spec.tag
                    if not ctx.data[k] then
                        ctx.data[k] = true; garageSys:SetTuneOffset(v, slot, 0, spec.stepVal)
                        aimWheelCloseUp(helpers, pl, v, "cb2079_rim_5_std_fl", 2.15, spec.fwd, 52.0)
                        ctx.data[k .. "_t"] = ctx.stepElapsed; return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data[k .. "_t"]) < 0.65 then return "wait" end
                    if stateSys:GetSlotWheelOffset(slot) ~= spec.stepVal then
                        cleanupBeater(helpers, ctx, slot); return "abort", "Offset mismatch at " .. spec.lbl
                    end
                    return "done", string.format("Wheel offset %s (step=%d) applied with DUB spinner", spec.lbl, spec.stepVal)
                end
            })
            table.insert(steps, helpers.requestScreenshotStep(name, spec.tag, { requireCapture = true }))
        end
        table.insert(steps, {
            name = "wo200_cleanup", timeoutSec = 6.0,
            fn = function(ctx, _) cleanupBeater(helpers, ctx, slot); return "done", "+200mm wheel offset probe cleaned up" end
        })
        return steps
    end)

    -- 3. Atomic Probe: Lifted & Unlinked Rake Driver Seating (TPP + FPP Telemetry)
    register("probe_lifted_driver_seating_tpp_fpp", function(helpers, params)
        local name, slot = "probe_lifted_driver_seating_tpp_fpp", 3
        local steps = {
            helpers.waitGameplayReadyStep("seat_wait_ready_0", 3.0),
            {
                name = "seat_prep_road_stage", timeoutSec = 22.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not stateSys or not garageSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.tpSent then
                        ctx.data.tpSent, ctx.data.tpT = true, ctx.stepElapsed
                        garageSys:DespawnShowcaseVehicle(slot); stateSys:ResetSlotCustomFacts(slot)
                        garageSys:ResetStanceDriverBridgeForTest(); garageSys:ClearMountedDriverStanceBridge()
                        Game.GetTeleportationFacility():Teleport(pl, Vector4.new(-1206.0, -960.0, 22.0, 1.0), EulerAngles.new(0, 0, 0))
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.tpT) < 0.8 then return "wait" end
                    if not ctx.data.stPrepped then
                        ctx.data.stPrepped = true; garageSys:PrepareShowcaseStage(); garageSys:SetShowcaseTime(12, 30)
                        return "done", "Road straight stage prepared for driver mount"
                    end
                    return "wait"
                end
            },
            helpers.waitGameplayReadyStep("seat_wait_stage_settle", 3.0),
            {
                name = "seat_summon_and_park_hella", timeoutSec = 35.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not stateSys or not garageSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.spawned then ctx.data.spawned = true; garageSys:SpawnBeaterForShowcase(slot); return "wait" end
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == slot then
                            v = cand; ctx.data.veh = v; ctx.data.aiT0 = ctx.stepElapsed
                        else return "wait" end
                    end
                    local vp, pp = v:GetWorldPosition(), pl:GetWorldPosition()
                    local d2 = math.sqrt((vp.x - pp.x)^2 + (vp.y - pp.y)^2)
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x^2 + vel.y^2)
                    if d2 > 4.5 then Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + 2.2, vp.y, vp.z + 0.25, 1.0), EulerAngles.new(0, 0, 0)) end
                    v:ForceBrakesUntilStoppedOrFor(30.0)
                    if d2 <= 5.5 and spd <= 0.35 then
                        ctx.data.stopT = ctx.data.stopT or ctx.stepElapsed
                        if (ctx.stepElapsed - ctx.data.stopT) >= 0.6 then return "done", string.format("Hella settled for mount at z=%.2f", vp.z) end
                    elseif (ctx.stepElapsed - ctx.data.aiT0) > 8.0 then
                        return "done", string.format("Hella settled (fallback) at z=%.2f", vp.z)
                    else ctx.data.stopT = nil end
                    return "wait"
                end
            }
        }
        local function setCamPerspective(isFpp)
            pcall(function()
                local pl, ce = Game.GetPlayer(), vehicleRequestCameraPerspectiveEvent.new()
                ce.cameraPerspective = isFpp and vehicleCameraPerspective.FPP or vehicleCameraPerspective.TPPClose
                if pl then pl:QueueEvent(ce) end
            end)
        end
        table.insert(steps, {
            name = "seat_mount_driver_and_apply_bridge", timeoutSec = 15.0,
            fn = function(ctx, _)
                local garageSys, pl, v = helpers.getSystem("Edgerunners2079GarageTuningSystem"), Game.GetPlayer(), ctx.data.veh
                if not garageSys or not pl or not v then cleanupBeater(helpers, ctx, slot); return "abort", "Missing refs" end
                if not ctx.data.mounted then
                    ctx.data.mounted, ctx.data.seatTelemetry = true, {}
                    if type(params) == "table" and type(params.bridge) == "table" then
                        local b = params.bridge
                        garageSys:SetStanceDriverBridgeForTest(
                            tonumber(b.pivotY) or 0.0, tonumber(b.pivotZ) or 0.0, tonumber(b.pitchCapRad) or 0.28,
                            tonumber(b.camLiftGainZ) or 0.0, tonumber(b.camPitchGainY) or 0.0,
                            tonumber(b.camPitchGainZ) or 0.0, tonumber(b.camPitchAngleGain) or -0.55
                        )
                    end
                    garageSys:MountPlayerInVehicle(v); ctx.data.mntT = ctx.stepElapsed; return "wait"
                end
                if not v:IsPlayerDriver() then
                    if (ctx.stepElapsed - ctx.data.mntT) > 8.0 then cleanupBeater(helpers, ctx, slot); return "abort", "Mount driver failed" end
                    return "wait"
                end
                if (ctx.stepElapsed - ctx.data.mntT) < 1.2 then return "wait" end
                helpers.setHudHidden(true)
                return "done", "Driver mounted in Hella for lifted/unlinked seating telemetry"
            end
        })
        local poses = {
            { key = "stock",     fRh = 0,  rRh = 0,   capture = true,  tppTag = "seat_01_stock_tpp",   fppTag = "seat_02_stock_fpp" },
            { key = "lift500",   fRh = 50, rRh = 50,  capture = true,  tppTag = "seat_03_lift500_tpp", fppTag = "seat_04_lift500_fpp" },
            { key = "front50",   fRh = 50, rRh = 0,   capture = false },
            { key = "rear50",    fRh = 0,  rRh = 50,  capture = false },
            { key = "rake50m25", fRh = 50, rRh = -25, capture = true,  tppTag = "seat_05_rake_tpp",    fppTag = "seat_06_rake_fpp" },
        }
        for _, pose in ipairs(poses) do
            table.insert(steps, {
                name = "seat_pose_" .. pose.key .. "_tpp", timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys, v = helpers.getSystem("Edgerunners2079GarageTuningSystem"), ctx.data.veh
                    if not garageSys or not v then cleanupBeater(helpers, ctx, slot); return "abort", "Missing refs" end
                    local k = "p_" .. pose.key
                    if not ctx.data[k] then
                        ctx.data[k] = true; garageSys:SetTuneAxlesUnlinked(v, slot, pose.fRh ~= pose.rRh)
                        garageSys:SetTuneRideHeight(v, slot, 0, pose.fRh); garageSys:SetTuneRideHeight(v, slot, 1, pose.rRh)
                        setCamPerspective(false); ctx.data[k .. "_t"] = ctx.stepElapsed; return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data[k .. "_t"]) < 0.75 then return "wait" end
                    local tel = garageSys:GetStanceDriverSeatTelemetryJson(v)
                    ctx.data.seatTelemetry[pose.key .. "_tpp"] = tel
                    if not tel or tel == "{}" then cleanupBeater(helpers, ctx, slot); return "abort", "Empty seat telemetry at " .. pose.key end
                    local pl = Game.GetPlayer()
                    local pz = pl and pl:GetWorldPosition().z or 0.0
                    local cz = (pl and tryWorldPosFromComp(pl:GetFPPCameraComponent()) or { z = 0.0 }).z
                    ctx.data["z_" .. pose.key] = { plZ = pz, camZ = cz }
                    if pose.key == "lift500" and ctx.data.z_stock then
                        local dPl, dCam = pz - ctx.data.z_stock.plZ, cz - ctx.data.z_stock.camZ
                        if math.abs(dPl - 0.50) > 0.03 or math.abs(dCam - 0.50) > 0.03 then
                            cleanupBeater(helpers, ctx, slot)
                            return "abort", string.format("lift500 tracking drift >30mm: dPl=%.4f dCam=%.4f (exp 0.50)", dPl, dCam)
                        end
                    end
                    return "done", string.format("Pose %s (F=%d,R=%d) TPP telemetry=%s", pose.key, pose.fRh, pose.rRh, tel)
                end
            })
            if pose.capture then
                table.insert(steps, helpers.requestScreenshotStep(name, pose.tppTag, { requireCapture = true }))
                table.insert(steps, {
                    name = "seat_pose_" .. pose.key .. "_fpp", timeoutSec = 8.0,
                    fn = function(ctx, _)
                        local garageSys, v = helpers.getSystem("Edgerunners2079GarageTuningSystem"), ctx.data.veh
                        if not garageSys or not v then cleanupBeater(helpers, ctx, slot); return "abort", "Missing refs" end
                        local k = "pf_" .. pose.key
                        if not ctx.data[k] then ctx.data[k] = true; setCamPerspective(true); ctx.data[k .. "_t"] = ctx.stepElapsed; return "wait" end
                        if (ctx.stepElapsed - ctx.data[k .. "_t"]) < 0.75 then return "wait" end
                        local tel = garageSys:GetStanceDriverSeatTelemetryJson(v)
                        ctx.data.seatTelemetry[pose.key .. "_fpp"] = tel
                        if string.find(tel or "", '"isTpp":false', 1, true) == nil then
                            cleanupBeater(helpers, ctx, slot); return "abort", "FPP did not activate at " .. pose.key
                        end
                        if pose.key == "rake50m25" and (type(params) ~= "table" or type(params.bridge) ~= "table") then
                            local pl = Game.GetPlayer()
                            local cq = pl and pl:GetFPPCameraComponent() and pl:GetFPPCameraComponent():GetLocalOrientation() or nil
                            local cPitchDeg = cq and math.deg(2.0 * math.atan2(cq.i, cq.r)) or 0.0
                            if cPitchDeg > -4.0 or cPitchDeg < -8.5 then
                                cleanupBeater(helpers, ctx, slot)
                                return "abort", string.format("Calibrated rake FPP pitch out of range: %.2f deg (exp -8.5..-4.0)", cPitchDeg)
                            end
                        end
                        return "done", string.format("Pose %s FPP telemetry=%s", pose.key, tel)
                    end
                })
                table.insert(steps, helpers.requestScreenshotStep(name, pose.fppTag, { requireCapture = true }))
            end
        end
        table.insert(steps, {
            name = "seat_remount_while_lifted_500", timeoutSec = 18.0,
            fn = function(ctx, _)
                local garageSys, pl, v = helpers.getSystem("Edgerunners2079GarageTuningSystem"), Game.GetPlayer(), ctx.data.veh
                if not garageSys or not pl or not v then cleanupBeater(helpers, ctx, slot); return "abort", "Missing refs" end
                if not ctx.data.rmPhase then
                    ctx.data.rmPhase, ctx.data.rmT = "unmount", ctx.stepElapsed
                    garageSys:SetTuneAxlesUnlinked(v, slot, false); garageSys:SetTuneRideHeight(v, slot, 0, 50)
                    garageSys:UnmountPlayerFromVehicle(v); return "wait"
                end
                if ctx.data.rmPhase == "unmount" then
                    if v:IsPlayerMounted() or (ctx.stepElapsed - ctx.data.rmT) < 0.9 then return "wait" end
                    ctx.data.rmPhase, ctx.data.rmT = "remount", ctx.stepElapsed; garageSys:MountPlayerInVehicle(v); return "wait"
                end
                if not v:IsPlayerDriver() then
                    if (ctx.stepElapsed - ctx.data.rmT) > 8.0 then cleanupBeater(helpers, ctx, slot); return "abort", "Remount while lifted failed" end
                    return "wait"
                end
                if not ctx.data.rmFppSent then
                    if (ctx.stepElapsed - ctx.data.rmT) < 1.1 then return "wait" end
                    ctx.data.rmFppSent, ctx.data.rmFppT = true, ctx.stepElapsed; setCamPerspective(true); return "wait"
                end
                if (ctx.stepElapsed - ctx.data.rmFppT) < 0.75 then return "wait" end
                local tel = garageSys:GetStanceDriverSeatTelemetryJson(v)
                ctx.data.seatTelemetry["remount_lift500_fpp"] = tel
                local pz, cz = pl:GetWorldPosition().z, (tryWorldPosFromComp(pl:GetFPPCameraComponent()) or { z = 0.0 }).z
                if ctx.data.z_stock then
                    local dPl, dCam = pz - ctx.data.z_stock.plZ, cz - ctx.data.z_stock.camZ
                    if math.abs(dPl - 0.50) > 0.03 or math.abs(dCam - 0.50) > 0.03 then
                        cleanupBeater(helpers, ctx, slot)
                        return "abort", string.format("Remount-while-lifted drift >30mm: dPl=%.4f dCam=%.4f (exp 0.50)", dPl, dCam)
                    end
                end
                return "done", string.format("Remount-while-lifted FPP telemetry=%s", tel)
            end
        })
        table.insert(steps, helpers.requestScreenshotStep(name, "seat_07_remount_lift500_fpp", { requireCapture = true }))
        table.insert(steps, {
            name = "seat_cleanup_and_reset_bridge", timeoutSec = 8.0,
            fn = function(ctx, _) cleanupBeater(helpers, ctx, slot); return "done", "Lifted/unlinked driver seating TPP+FPP probe cleaned up" end
        })
        return steps
    end)
end
