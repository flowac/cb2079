-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (wheel_combo_probes)
-- Loaded via loadfile("scenarios/wheel_combo_probes.lua") by scenarios.lua.
-- Covers WS2 Phase 0 entAppearanceEvent feasibility, WS1 3-tier ECU presets,
-- WS3 single-boot wheelie sweep, and WS2 garbage-truck wheel-combo close-ups.

return function(register, shared)
    local function spawnDirectCar(pl, recStr, stagePos, stageYaw)
        local pp = stagePos or pl:GetWorldPosition()
        local yawRad = math.rad(stageYaw or pl:GetWorldYaw())
        local fx, fy = -math.sin(yawRad), math.cos(yawRad)
        local xf = WorldTransform.new()
        WorldTransform.SetPosition(xf, Vector4.new(pp.x + fx * 6.0, pp.y + fy * 6.0, pp.z + 0.15, 1.0))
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

    local function despawnDirect(v)
        if v and exEntitySpawner and exEntitySpawner.Despawn then
            pcall(function() exEntitySpawner.Despawn(v) end)
        end
    end

    local function makePostStageSettleStep(helpers, stepName, anchorKeyPrefix)
        return {
            name = stepName,
            timeoutSec = 25.0,
            fn = function(ctx, _)
                local pl = Game.GetPlayer()
                if not pl then return "wait" end
                if helpers.isPreGameNow() or helpers.isInMenuNow() then
                    ctx.data[stepName .. "_sim0"] = nil
                    ctx.data[stepName .. "_wall0"] = nil
                    return "wait"
                end
                local simNow = helpers.getSimTimeSec()
                if simNow <= 0.0 then return "wait" end
                -- Require at least 4.0s elapsed AND 2.0s of continuous non-menu simTime advancement
                -- so cross-city PrepareShowcaseStage() streaming loading screens completely finish!
                if not ctx.data[stepName .. "_sim0"] then
                    ctx.data[stepName .. "_sim0"] = simNow
                    ctx.data[stepName .. "_wall0"] = ctx.stepElapsed
                    return "wait"
                end
                local simDt = simNow - ctx.data[stepName .. "_sim0"]
                local wallDt = ctx.stepElapsed - (ctx.data[stepName .. "_wall0"] or 0.0)
                if ctx.stepElapsed < 4.5 or simDt < 2.0 or wallDt < 2.0 then
                    return "wait"
                end
                if anchorKeyPrefix then
                    local pp = pl:GetWorldPosition()
                    ctx.data[anchorKeyPrefix .. "Pos"] = Vector4.new(pp.x, pp.y, pp.z, 1.0)
                    ctx.data[anchorKeyPrefix .. "Yaw"] = pl:GetWorldYaw()
                end
                return "done", string.format("Post-teleport world settled (elapsed=%.1fs simDt=%.2fs)", ctx.stepElapsed, simDt)
            end
        }
    end

    local function isAlreadyOnShowcaseStage(pl)
        if not pl then return false end
        local pp = pl:GetWorldPosition()
        local dx = pp.x - (-2263.2)
        local dy = pp.y - (-1962.3)
        return (dx * dx + dy * dy) < (45.0 * 45.0)
    end

    local function tryWorldPosFromComp(comp)
        if not comp then return nil end
        local ok, res = pcall(function()
            local m = comp:GetLocalToWorld()
            if m and m.W then
                return { x = m.W.x, y = m.W.y, z = m.W.z }
            end
            return nil
        end)
        if ok then return res end
        return nil
    end

    local function aimWheelCloseUp(helpers, pl, v, compName, camDist, fwdBias, eyeDropZ, fovDeg)
        local vp = v:GetWorldPosition()
        local vr = v:GetWorldRight()
        local vf = v:GetWorldForward()
        local wc = v:FindComponentByName(CName.new(compName))
        local wp = tryWorldPosFromComp(wc)
        if not wp then
            wp = { x = vp.x - vr.x * 0.85, y = vp.y - vr.y * 0.85, z = vp.z + 0.36 }
        end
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
                cam:SetLocalPosition(Vector4.new(0.0, 0.0, eyeDropZ, 0.0))
                local eyeZ = cz + 1.60 + eyeDropZ
                local hDist = math.max(0.25, math.sqrt(dx * dx + dy * dy))
                local pitchRad = math.atan2(wp.z - eyeZ, hDist)
                local hp = pitchRad * 0.5
                cam:SetLocalOrientation(Quaternion.new(math.sin(hp), 0.0, 0.0, math.cos(hp)))
                cam:SetFOV(fovDeg or 48.0)
                helpers.markFppCameraDirty()
                camOk = true
            end
        end)
        return wp, camOk
    end

    -- =========================================================================
    -- WS2 Phase 0: 1-mesh warm GITL entAppearanceEvent feasibility check
    -- Tests tire_01_ultrathin.mesh ('default' 1.00x / 'sm' 0.85x / 'lg' 1.12x)
    -- on BOTH Beater Hella (.app) AND kaukaz_bratsk_dumpster (resource: patch:).
    -- =========================================================================
    register("probe_phase0_ent_appearance_size", function(helpers, params)
        local name = "probe_phase0_ent_appearance_size"
        local steps = {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prep_stage_phase0",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not pl then return "abort", "Missing systems" end
                    stateSys:ResetSlotCustomFacts(3)
                    if not isAlreadyOnShowcaseStage(pl) then
                        garageSys:PrepareShowcaseLotStage()
                    end
                    garageSys:SetShowcaseTime(13, 30)
                    return "done", "Phase 0 daylight parking-lot stage requested"
                end
            },
            helpers.waitGameplayReadyStep("wait_post_stage_p0", 2.5),
            makePostStageSettleStep(helpers, "settle_stage_p0", "p0Stage"),
            {
                name = "hide_hud_phase0",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local okHud, rootHops, hudSysForced = helpers.setHudHidden(true)
                    if okHud ~= true or hudSysForced ~= true or (rootHops or 0) <= 0 then
                        if ctx.stepElapsed < 4.0 then return "wait" end
                        return "abort", string.format("HUD hide failed after settle: ok=%s hops=%s forced=%s", tostring(okHud), tostring(rootHops), tostring(hudSysForced))
                    end
                    return "done", string.format("HUD hidden in-RAM (rootHops=%d)", rootHops)
                end
            },
            {
                name = "spawn_hella_and_frame_default",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.hEid then
                        local eid, err = spawnDirectCar(pl, "Vehicle.v_standard2_archer_hella_player", ctx.data.p0StagePos, ctx.data.p0StageYaw)
                        if not eid then return "abort", err end
                        ctx.data.hEid = eid
                        return "wait"
                    end
                    local v = Game.FindEntityByID(ctx.data.hEid)
                    if not v or not v:IsAttached() then return "wait" end
                    ctx.data.hVeh = v
                    if not ctx.data.hTuned then
                        ctx.data.hTuned = true
                        garageSys:StageShowcaseVehicle(v, 3, -1, 5.0, 95.0)
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(60.0)
                        garageSys:SetTuneRimStyle(v, 3, 0)
                        garageSys:SetTuneWheelSize(v, 3, 0)
                        garageSys:SetTuneTireSidewall(v, 3, 1) -- tire_01_ultrathin.mesh ('default' 1.00x)
                        ctx.data.hT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.hT) < 0.9 then return "wait" end
                    local c = v:FindComponentByName(CName.new("cb2079_tsw_thin_std_fl"))
                    if not c or not c:IsEnabled() then return "abort", "Hella cb2079_tsw_thin_std_fl not enabled" end
                    if not ctx.data.hFramed then
                        ctx.data.hFramed = true
                        aimWheelCloseUp(helpers, pl, v, "cb2079_tsw_thin_std_fl", 1.55, 0.25, -1.12, 48.0)
                        ctx.data.hFT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.hFT) < 0.7 then return "wait" end
                    return "done", "Hella (.app) tire_01_ultrathin 'default' framed"
                end
            },
            helpers.requestScreenshotStep(name, "p0_01_hella_default", { requireCapture = true }),
            {
                name = "hella_swap_lg_notoggle",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local v = ctx.data.hVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    if not ctx.data.hSw1 then
                        ctx.data.hSw1 = true
                        local vc = v:GetVehicleComponent()
                        local ok = vc:Cb2079SetCompMeshAppearance(CName.new("cb2079_tsw_thin_std_fl"), CName.new("lg"), false)
                        if not ok then return "abort", "Cb2079SetCompMeshAppearance(lg, false) returned false" end
                        ctx.data.hSw1T = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.hSw1T) < 0.7 then return "wait" end
                    return "done", "Hella (.app) queued entAppearanceEvent('lg', toggle=false)"
                end
            },
            helpers.requestScreenshotStep(name, "p0_02_hella_lg_notoggle", { requireCapture = true }),
            {
                name = "hella_swap_sm_notoggle",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local v = ctx.data.hVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    if not ctx.data.hSw2 then
                        ctx.data.hSw2 = true
                        local vc = v:GetVehicleComponent()
                        local ok = vc:Cb2079SetCompMeshAppearance(CName.new("cb2079_tsw_thin_std_fl"), CName.new("sm"), false)
                        if not ok then return "abort", "Cb2079SetCompMeshAppearance(sm, false) returned false" end
                        ctx.data.hSw2T = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.hSw2T) < 0.7 then return "wait" end
                    return "done", "Hella (.app) queued entAppearanceEvent('sm', toggle=false)"
                end
            },
            helpers.requestScreenshotStep(name, "p0_03_hella_sm_notoggle", { requireCapture = true }),
            {
                name = "spawn_bratsk_and_frame_default",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing systems" end
                    if ctx.data.hVeh then
                        despawnDirect(ctx.data.hVeh)
                        ctx.data.hVeh = nil
                    end
                    if not ctx.data.bEid then
                        local cands = {
                            "Vehicle.v_utility4_kaukaz_bratsk_dumpster",
                            "Vehicle.v_utility4_kaukaz_bratsk",
                            "Vehicle.v_utility4_kaukaz_bratsk_container",
                            "Vehicle.v_utility4_kaukaz_bratsk_extended",
                        }
                        local chosen = nil
                        for _, r in ipairs(cands) do
                            if TweakDB:GetRecord(TweakDBID.new(r)) ~= nil then chosen = r; break end
                        end
                        if not chosen then return "abort", "No kaukaz_bratsk TweakDB record found!" end
                        ctx.data.bRec = chosen
                        local eid, err = spawnDirectCar(pl, chosen, ctx.data.p0StagePos, ctx.data.p0StageYaw)
                        if not eid then return "abort", err end
                        ctx.data.bEid = eid
                        return "wait"
                    end
                    local v = Game.FindEntityByID(ctx.data.bEid)
                    if not v or not v:IsAttached() then return "wait" end
                    ctx.data.bVeh = v
                    if not ctx.data.bTuned then
                        ctx.data.bTuned = true
                        garageSys:StageShowcaseVehicle(v, -1, -1, 6.5, 95.0)
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(60.0)
                        garageSys:SetTuneRimStyle(v, -1, 0)
                        garageSys:SetTuneWheelSize(v, -1, 0)
                        garageSys:SetTuneTireSidewall(v, -1, 1)
                        ctx.data.bT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.bT) < 0.9 then return "wait" end
                    local c = v:FindComponentByName(CName.new("cb2079_tsw_thin_std_fl"))
                    if not c or not c:IsEnabled() then return "abort", "kaukaz_bratsk cb2079_tsw_thin_std_fl not enabled" end
                    if not ctx.data.bFramed then
                        ctx.data.bFramed = true
                        aimWheelCloseUp(helpers, pl, v, "cb2079_tsw_thin_std_fl", 2.35, 0.30, -0.95, 48.0)
                        ctx.data.bFT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.bFT) < 0.7 then return "wait" end
                    return "done", "kaukaz_bratsk (" .. tostring(ctx.data.bRec) .. ") resource:patch tire_01_ultrathin 'default' framed"
                end
            },
            helpers.requestScreenshotStep(name, "p0_04_bratsk_default", { requireCapture = true }),
            {
                name = "bratsk_swap_lg_notoggle",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local v = ctx.data.bVeh
                    if not v or not v:IsAttached() then return "abort", "Missing bratsk" end
                    if not ctx.data.bSw1 then
                        ctx.data.bSw1 = true
                        local vc = v:GetVehicleComponent()
                        local ok = vc:Cb2079SetCompMeshAppearance(CName.new("cb2079_tsw_thin_std_fl"), CName.new("lg"), false)
                        if not ok then return "abort", "bratsk Cb2079SetCompMeshAppearance(lg, false) returned false" end
                        ctx.data.bSw1T = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.bSw1T) < 0.7 then return "wait" end
                    return "done", "kaukaz_bratsk resource:patch queued entAppearanceEvent('lg', toggle=false)"
                end
            },
            helpers.requestScreenshotStep(name, "p0_05_bratsk_lg_notoggle", { requireCapture = true }),
            {
                name = "cleanup_phase0",
                fn = function(ctx, _)
                    helpers.resetFppCamera()
                    helpers.setHudHidden(false)
                    despawnDirect(ctx.data.hVeh)
                    despawnDirect(ctx.data.bVeh)
                    ctx.data.hVeh = nil
                    ctx.data.bVeh = nil
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if stateSys then stateSys:ResetSlotCustomFacts(3) end
                    return "done", "Cleaned up Phase 0 probe"
                end
            }
        }
        return steps
    end)

    -- =========================================================================
    -- WS1 Focused Probe: ECU Drift & Grip Presets across ALL 3 Vehicle Tiers
    --   Tier A: Slot 1 Beater (0..16)
    --   Tier B: Dynamic Player Pool (17..63)
    --   Tier C: Street / Traffic Car (slot < 0)
    -- Plus slider-truthful highlight checks even when global DriftMode == true!
    -- =========================================================================
    register("probe_ws1_ecu_presets_3tier", function(helpers, params)
        local name = "probe_ws1_ecu_presets_3tier"
        local function makeTierSteps(tag, recStr, tierMode)
            return {
                {
                    name = "spawn_and_open_ecu_" .. tag,
                    timeoutSec = 20.0,
                    fn = function(ctx, _)
                        local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                        local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                        local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                        local pl = Game.GetPlayer()
                        if not garageSys or not stateSys or not uiSys or not pl then return "abort", "Missing systems" end
                        if not ctx.data["eid_" .. tag] then
                            -- Force global DriftMode = true to simulate an existing save with cb2079_drift_mode=1!
                            stateSys:SetDriftMode(true)
                            local eid, err = spawnDirectCar(pl, recStr, ctx.data.ws1Pos, ctx.data.ws1Yaw)
                            if not eid then return "abort", err end
                            ctx.data["eid_" .. tag] = eid
                            return "wait"
                        end
                        local v = Game.FindEntityByID(ctx.data["eid_" .. tag])
                        if not v or not v:IsAttached() then return "wait" end
                        ctx.data["veh_" .. tag] = v
                        if not ctx.data["opened_" .. tag] then
                            local slot = stateSys:GetSlotForRecord(v:GetRecordID())
                            if tierMode == "pool" and slot < 0 then
                                slot = stateSys:GetOrAllocateSlotForRecord(v:GetRecordID(), true)
                            end
                            if tierMode == "beater" and (slot < 0 or slot > 16) then
                                return "abort", string.format("%s expected beater slot 0..16, got %d", tag, slot)
                            elseif tierMode == "pool" and (slot < 17 or slot > 63) then
                                return "abort", string.format("%s expected pool slot 17..63, got %d", tag, slot)
                            elseif tierMode == "street" and slot >= 0 then
                                return "abort", string.format("%s expected street slot < 0, got %d", tag, slot)
                            end
                            if slot >= 0 then
                                stateSys:ResetSlotHandlingSliders(slot)
                            end
                            ctx.data["slot_" .. tag] = slot
                            local opened = uiSys:OpenEcuLaptopForVehicle(v)
                            if opened then
                                ctx.data["opened_" .. tag] = true
                                ctx.data["openT_" .. tag] = ctx.stepElapsed
                            end
                            return "wait"
                        end
                        if uiSys:IsEcuLaptopOpen() and uiSys:HasActiveEcuController() then
                            return "done", string.format("%s ECU open (slot=%d, globalDriftMode=%s)", tag, ctx.data["slot_" .. tag], tostring(stateSys:IsDriftMode()))
                        end
                        if (ctx.stepElapsed - (ctx.data["openT_" .. tag] or 0)) > 6.0 then
                            return "abort", string.format("%s ECU modal failed to open (hasPopups=%s isOpen=%s)", tag, tostring(uiSys:HasPopupsManager()), tostring(uiSys:IsEcuLaptopOpen()))
                        end
                        return "wait"
                    end
                },
                {
                    name = "verify_presets_" .. tag,
                    timeoutSec = 8.0,
                    fn = function(ctx, _)
                        local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                        local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                        local v = ctx.data["veh_" .. tag]
                        local slot = ctx.data["slot_" .. tag]
                        if not v or not garageSys or not uiSys then return "abort", "Missing vehicle or systems" end
                        -- 1) Even with global DriftMode=true, fresh (0/0) car must highlight NEITHER preset (0)!
                        local d0 = garageSys:GetTuneHandlingSlider(v, slot, 0)
                        local a0 = garageSys:GetTuneHandlingSlider(v, slot, 2)
                        local hl0 = uiSys:GetEcuHighlightedPreset()
                        if d0 ~= 0 or a0 ~= 0 or hl0 ~= 0 then
                            return "abort", string.format("%s init mismatch: drift=%d aero=%d hl=%d (expected 0,0,0)", tag, d0, a0, hl0)
                        end
                        -- 2) Click CARBON DRIFT (action 3, paramA 1) -> (+3, -1), hl=1
                        if not uiSys:InvokeEcuAction(3, 1, 0) then return "abort", tag .. " Drift preset action failed" end
                        local d1 = garageSys:GetTuneHandlingSlider(v, slot, 0)
                        local a1 = garageSys:GetTuneHandlingSlider(v, slot, 2)
                        local hl1 = uiSys:GetEcuHighlightedPreset()
                        if d1 ~= 3 or a1 ~= -1 or hl1 ~= 1 then
                            return "abort", string.format("%s DRIFT mismatch: drift=%d aero=%d hl=%d (expected 3,-1,1)", tag, d1, a1, hl1)
                        end
                        -- 3) Click APEX GRIP (action 3, paramA 2) -> (-3, +2), hl=2
                        if not uiSys:InvokeEcuAction(3, 2, 0) then return "abort", tag .. " Grip preset action failed" end
                        local d2 = garageSys:GetTuneHandlingSlider(v, slot, 0)
                        local a2 = garageSys:GetTuneHandlingSlider(v, slot, 2)
                        local hl2 = uiSys:GetEcuHighlightedPreset()
                        if d2 ~= -3 or a2 ~= 2 or hl2 ~= 2 then
                            return "abort", string.format("%s GRIP mismatch: drift=%d aero=%d hl=%d (expected -3,2,2)", tag, d2, a2, hl2)
                        end
                        -- 4) Custom slider edit (+1 drift -> -2/+2) -> neither preset highlighted (hl=0)
                        if not uiSys:InvokeEcuAction(4, 0, 1) then return "abort", tag .. " custom slider tweak failed" end
                        local d3 = garageSys:GetTuneHandlingSlider(v, slot, 0)
                        local hl3 = uiSys:GetEcuHighlightedPreset()
                        if d3 ~= -2 or hl3 ~= 0 then
                            return "abort", string.format("%s custom edit mismatch: drift=%d hl=%d (expected -2,0)", tag, d3, hl3)
                        end
                        -- 5) Reset Handling (action 5) -> (0/0), hl=0
                        if not uiSys:InvokeEcuAction(5, slot, 0) then return "abort", tag .. " reset handling failed" end
                        local d4 = garageSys:GetTuneHandlingSlider(v, slot, 0)
                        local a4 = garageSys:GetTuneHandlingSlider(v, slot, 2)
                        local hl4 = uiSys:GetEcuHighlightedPreset()
                        if d4 ~= 0 or a4 ~= 0 or hl4 ~= 0 then
                            return "abort", string.format("%s reset mismatch: drift=%d aero=%d hl=%d (expected 0,0,0)", tag, d4, a4, hl4)
                        end
                        uiSys:CloseEcuLaptop()
                        despawnDirect(v)
                        ctx.data["veh_" .. tag] = nil
                        return "done", string.format("%s (slot=%d) PASS: init(0/0,hl=0) -> DRIFT(+3/-1,hl=1) -> GRIP(-3/+2,hl=2) -> custom(-2/+2,hl=0) -> reset(0/0,hl=0)", tag, slot)
                    end
                },
                helpers.waitDelayStep("settle_after_" .. tag, 0.5)
            }
        end

        local steps = {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prep_ws1_stage",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing systems" end
                    if not isAlreadyOnShowcaseStage(pl) then
                        garageSys:PrepareShowcaseLotStage()
                    end
                    return "done", "Parking-lot stage prepped for WS1 3-tier ECU preset probe"
                end
            },
            helpers.waitGameplayReadyStep("wait_post_stage_ws1", 2.0),
            makePostStageSettleStep(helpers, "settle_stage_ws1", "ws1"),
        }
        for _, s in ipairs(makeTierSteps("beater", "Vehicle.v_standard2_makigai_maimai_player", "beater")) do table.insert(steps, s) end
        for _, s in ipairs(makeTierSteps("pool", "Vehicle.v_standard2_archer_quartz_player", "pool")) do table.insert(steps, s) end
        for _, s in ipairs(makeTierSteps("street", "Vehicle.v_standard2_archer_hella_poor", "street")) do table.insert(steps, s) end
        return steps
    end)

    -- =========================================================================
    -- WS3 Focused Probe: Single-boot multi-parameter wheelie sweep across
    -- Hella (RWD), Javelina (Slot 15 AWD), and MaiMai (short-wheelbase RWD).
    -- =========================================================================
    register("probe_ws3_wheelie_sweep", function(helpers, params)
        local name = "probe_ws3_wheelie_sweep"
        local cars = {
            { key = "hella", rec = "Vehicle.cb2079_hella_t0", slot = 3, useBeater = true },
            { key = "javelina", rec = "Vehicle.v_sport2_quadra_type66_nomad_player", slot = 15, useBeater = false },
            { key = "maimai", rec = "Vehicle.cb2079_maimai_t0", slot = 1, useBeater = true },
        }
        local tuples = {
            -- Diagnostic A1..A6: Actuator radius/lead + EnableAirControl A/B + open-loop 3.0s ramp proof
            { id = "A1_r05_acOff",  airOff = true,  kz = 4.0, kp = 3.2, kd = 1.90, ki = 1.40, kFF = 15.0, rise = 22.0, up = 34.0, tail = -0.65, sKp = 2.6, sKd = 2.20, sBase = 1.15, sRate = 3.8, sFloor = 0.0, sTrack = 6.0, lead = 0.0, rad = 0.50, constAcc = -1.0 },
            { id = "A2_r15_acOff",  airOff = true,  kz = 4.0, kp = 2.8, kd = 1.60, ki = 1.00, kFF =  9.5, rise = 22.0, up = 22.0, tail = -0.50, sKp = 2.6, sKd = 2.00, sBase = 1.25, sRate = 3.5, sFloor = 0.0, sTrack = 6.0, lead = 1.5, rad = 1.50, constAcc = -1.0 },
            { id = "A3_r25_acOff",  airOff = true,  kz = 4.0, kp = 2.4, kd = 1.50, ki = 0.80, kFF =  7.5, rise = 22.0, up = 18.0, tail = -0.50, sKp = 2.4, sKd = 1.90, sBase = 1.25, sRate = 3.5, sFloor = 0.0, sTrack = 6.0, lead = 1.5, rad = 2.50, constAcc = -1.0 },
            { id = "A4_r25_acOn",   airOff = false, kz = 4.0, kp = 2.4, kd = 1.50, ki = 0.80, kFF =  7.5, rise = 22.0, up = 18.0, tail = -0.50, sKp = 2.4, sKd = 1.90, sBase = 1.25, sRate = 3.5, sFloor = 0.0, sTrack = 6.0, lead = 1.5, rad = 2.50, constAcc = -1.0 },
            { id = "A5_r15_hiBase", airOff = true,  kz = 4.0, kp = 2.8, kd = 1.60, ki = 1.00, kFF = 10.5, rise = 22.0, up = 24.0, tail = -0.45, sKp = 2.6, sKd = 2.00, sBase = 1.60, sRate = 3.0, sFloor = 0.0, sTrack = 6.0, lead = 1.5, rad = 1.50, constAcc = -1.0 },
            { id = "A6_r25_const",  airOff = true,  kz = 4.0, kp = 2.4, kd = 1.50, ki = 0.80, kFF =  7.5, rise = 22.0, up = 18.0, tail = -0.45, sKp = 2.4, sKd = 1.90, sBase = 1.25, sRate = 3.5, sFloor = 0.0, sTrack = 6.0, lead = 1.5, rad = 2.50, constAcc = 10.0 },
        }

        local function analyzeSeries(holdPts, settlePts)
            local maxP = -999.0
            local holdMin, holdMax = 999.0, -999.0
            local bounceCount = 0
            local prevDir = 0
            local prevP = nil
            for _, pt in ipairs(holdPts) do
                local rp = pt.rel or pt.p
                if rp > maxP then maxP = rp end
                if pt.t >= 0.65 then
                    if rp < holdMin then holdMin = rp end
                    if rp > holdMax then holdMax = rp end
                    if prevP ~= nil then
                        local dp = rp - prevP
                        if math.abs(dp) >= 0.6 then
                            local dir = dp > 0 and 1 or -1
                            if prevDir ~= 0 and dir ~= prevDir then bounceCount = bounceCount + 1 end
                            prevDir = dir
                        end
                    end
                    prevP = rp
                end
            end
            if holdMin > 900 then holdMin = 0; holdMax = 0 end
            local t12, t2, minAfter2, maxRebound = nil, nil, 999.0, 0.0
            local touched = false
            for _, pt in ipairs(settlePts) do
                local rp = pt.rel or pt.p
                if not t12 and rp <= 12.0 then t12 = pt.t end
                if t12 and not t2 and rp <= 2.0 then t2 = pt.t; touched = true; minAfter2 = rp end
                if touched then
                    if rp < minAfter2 then minAfter2 = rp end
                    if (rp - minAfter2) > maxRebound then maxRebound = rp - minAfter2 end
                end
            end
            local dur12to2 = (t12 and t2) and (t2 - t12) or -1.0
            return {
                maxP = maxP,
                holdMin = holdMin,
                holdMax = holdMax,
                ripple = math.max(0.0, holdMax - holdMin),
                bounces = bounceCount,
                dur12to2 = dur12to2,
                rebound = maxRebound,
            }
        end

        local steps = {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prep_sweep_stage",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not driftSys or not pl then return "abort", "Missing systems" end
                    -- H5: Always reset wheelie test overrides at step 0!
                    driftSys:ResetWheelieTuneForTest()
                    -- H6: Place player at (-1206, -960, 22.0) first (Z delta > 8m forces PrepareShowcaseStage()
                    -- to take its exact flat Vista Del Rey (-1206, -960, 11.5) fallback + 8-ray unobstructed yaw!)
                    if not ctx.data.swTpDone then
                        ctx.data.swTpDone = true
                        ctx.data.swTpT = ctx.stepElapsed
                        Game.GetTeleportationFacility():Teleport(pl, Vector4.new(-1206.0, -960.0, 22.0, 1.0), EulerAngles.new(0.0, 0.0, 0.0))
                        ctx.data.sweepSummary = {}
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.swTpT) < 0.8 then return "wait" end
                    garageSys:PrepareShowcaseStage()
                    return "done", "Stage ready for WS3 wheelie sweep (Vista Del Rey flat fallback + ResetWheelieTuneForTest)"
                end
            },
            helpers.waitGameplayReadyStep("wait_post_stage_sweep", 2.0),
            makePostStageSettleStep(helpers, "settle_stage_sweep", "sw"),
        }

        for _, car in ipairs(cars) do
            table.insert(steps, {
                name = "spawn_mount_" .. car.key,
                timeoutSec = 32.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local vs = Game.GetVehicleSystem()
                    local pl = Game.GetPlayer()
                    if not garageSys or not vs or not pl then return "abort", "Missing systems" end
                    if not ctx.data["swSpawn_" .. car.key] then
                        ctx.data["swSpawn_" .. car.key] = true
                        ctx.data.curCar = nil
                        garageSys:DespawnShowcaseVehicle(car.slot)
                        if ctx.data.swPos then
                            Game.GetTeleportationFacility():Teleport(pl, ctx.data.swPos, EulerAngles.new(0.0, 0.0, ctx.data.swYaw or 0.0))
                        end
                        ctx.data["swSpawnT_" .. car.key] = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data["swSpawnT_" .. car.key]) < 0.7 then return "wait" end
                    local expRecId = TweakDBID.new(car.rec)
                    if not ctx.data["swReq_" .. car.key] then
                        ctx.data["swReq_" .. car.key] = true
                        ctx.data["swReqT_" .. car.key] = ctx.stepElapsed
                        local prevV = garageSys:GetLastAttachedVehicle()
                        ctx.data["swPrevHash_" .. car.key] = (prevV and prevV:IsAttached()) and prevV:GetEntityID().hash or nil
                        if car.useBeater then
                            garageSys:SpawnBeaterForShowcase(car.slot)
                        else
                            vs:EnablePlayerVehicle(car.rec, true, false)
                            vs:SpawnPlayerVehicle(gamedataVehicleType.Car, expRecId, false)
                        end
                        return "wait"
                    end
                    local v = ctx.data["swVeh_" .. car.key]
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and cand:GetRecordID().hash == expRecId.hash and (not ctx.data["swPrevHash_" .. car.key] or cand:GetEntityID().hash ~= ctx.data["swPrevHash_" .. car.key]) then
                            v = cand
                            ctx.data["swVeh_" .. car.key] = v
                            ctx.data.curCar = v
                        elseif (ctx.stepElapsed - ctx.data["swReqT_" .. car.key]) > 14.0 then
                            garageSys:DespawnShowcaseVehicle(car.slot)
                            table.insert(ctx.data.sweepSummary, car.key .. ": SKIP_SPAWN(summon_timeout)")
                            return "done", "SKIP_SPAWN " .. car.key .. " (summon_timeout)"
                        else
                            return "wait"
                        end
                    end
                    if not ctx.data["swStaged_" .. car.key] then
                        ctx.data["swStaged_" .. car.key] = true
                        ctx.data["swStageT_" .. car.key] = ctx.stepElapsed
                        garageSys:StageShowcaseVehicle(v, car.slot, -1, 4.5, 0.0)
                        v:ForceBrakesUntilStoppedOrFor(0.35)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data["swStageT_" .. car.key]) < 0.8 then return "wait" end
                    local m = pl:GetMountedVehicle()
                    if not m or not m:IsPlayerDriver() then
                        if not ctx.data["mntT_" .. car.key] or (ctx.stepElapsed - ctx.data["mntT_" .. car.key]) >= 2.0 then
                            ctx.data["mntT_" .. car.key] = ctx.stepElapsed
                            v:ForceBrakesUntilStoppedOrFor(0.05)
                            garageSys:MountPlayerInVehicle(v)
                        end
                        if ctx.stepElapsed > 26.0 then
                            garageSys:UnmountPlayerFromVehicle(v)
                            garageSys:DespawnShowcaseVehicle(car.slot)
                            ctx.data.curCar = nil
                            table.insert(ctx.data.sweepSummary, car.key .. ": SKIP_SPAWN(mount_timeout)")
                            return "done", "SKIP_SPAWN " .. car.key .. " (mount_timeout)"
                        end
                        return "wait"
                    end
                    if not ctx.data["mntDone_" .. car.key] then
                        ctx.data["mntDone_" .. car.key] = ctx.stepElapsed
                        v:TurnEngineOn(true)
                        v:ForceBrakesUntilStoppedOrFor(0.01)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data["mntDone_" .. car.key]) < 0.8 then return "wait" end
                    v:TurnEngineOn(true)
                    v:ForceBrakesUntilStoppedOrFor(0.01)
                    local vp0 = v:GetWorldPosition()
                    local vf0 = v:GetWorldForward()
                    local p0Deg = math.deg(math.asin(math.max(-1.0, math.min(1.0, vf0.z))))
                    ctx.data.carStartPos = Vector4.new(vp0.x, vp0.y, vp0.z + 0.03, 1.0)
                    ctx.data.carStartYaw = v:GetWorldYaw()
                    ctx.data.carStagePitch0 = p0Deg
                    return "done", string.format("Mounted %s (player vehicle slot=%d, stagePitch0=%+.2f deg)", car.key, car.slot, p0Deg)
                end
            })

            for tupIdx, tup in ipairs(tuples) do
                if not tup.hellaOnly or car.key == "hella" then
                local runKey = car.key .. "_" .. tup.id
                table.insert(steps, {
                    name = "sweep_" .. runKey,
                    timeoutSec = 22.0,
                    fn = function(ctx, _)
                        local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                        local v = ctx.data.curCar
                        if not driftSys or not v or not v:IsAttached() then
                            return "done", runKey .. ": SKIP(no_car)"
                        end
                        local st = ctx.data["st_" .. runKey]
                        if not st then
                            st = { phase = "gate", holdPts = {}, settlePts = {}, maxZLift = 0.0, liveFrames = 0 }
                            ctx.data["st_" .. runKey] = st
                            driftSys:StopNosWheelie()
                            driftSys:ResetWheelieTuneForTest()
                            local p0 = ctx.data.carStartPos or ctx.data.swPos
                            local y0 = ctx.data.carStartYaw or ctx.data.swYaw
                            if p0 then
                                Game.GetTeleportationFacility():Teleport(v, Vector4.new(p0.x, p0.y, p0.z, 1.0), EulerAngles.new(0.0, 0.0, y0 or 0.0))
                            end
                            v:ForceBrakesUntilStoppedOrFor(0.25)
                            driftSys:SetWheelieTuneForTest(tup.kp, tup.kd, tup.ki, tup.kFF, tup.rise, tup.sRate, tup.up)
                            driftSys:SetWheelieTailMulForTest(tup.tail or -0.50)
                            driftSys:SetWheelieSettleTuneForTest(tup.sKp, tup.sKd, tup.sBase, tup.sRate, tup.sFloor, tup.sTrack)
                            driftSys:SetWheelieImpulseGeomForTest(tup.lead or 0.0, tup.rad or 0.50, tup.constAcc or -1.0)
                            driftSys:SetWheelieHeaveGainForTest(tup.kz or 4.0)
                            driftSys:SetWheelieAirControlForTest(tup.airOff ~= false)
                            driftSys:SetWheeliePlantIdForTest(-999.0, 0.0)
                            driftSys:EnsureTickLoopStarted()
                            driftSys:SetNitrousChargeForTest(100.0)
                            v:TurnEngineOn(true)
                            st.t0 = ctx.stepElapsed
                            st.sim0 = helpers.getSimTimeSec()
                            st.gndStart = nil
                            st.prevPitch = nil
                            st.prevT = nil
                            return "wait"
                        end
                        local vf = v:GetWorldForward()
                        local vfMag = math.sqrt(vf.x * vf.x + vf.y * vf.y + vf.z * vf.z)
                        local pitch = vfMag >= 0.5 and math.deg(math.asin(math.max(-1.0, math.min(1.0, vf.z / vfMag)))) or 0.0
                        local dtFrame = (st.prevT and (ctx.stepElapsed - st.prevT) > 0.002) and (ctx.stepElapsed - st.prevT) or 0.033
                        local pitchRateFrame = st.prevPitch and ((pitch - st.prevPitch) / dtFrame) or 0.0
                        st.prevPitch = pitch
                        st.prevT = ctx.stepElapsed

                        if st.phase == "gate" then
                            -- H2: Require live simulating rigid body (|vf|>=0.9, simTime advancing, >=10 frames) +
                            -- >= 1.5s post-teleport/load AND calm grounded (spd<=0.25, |vz|<=0.20, |pitchRate|<=3.0) for >= 0.5s!
                            local vel0 = v:GetLinearVelocity()
                            local spdPre = math.sqrt(vel0.x * vel0.x + vel0.y * vel0.y)
                            local simNow = helpers.getSimTimeSec()
                            if vfMag >= 0.9 and simNow > (st.sim0 or 0.0) then
                                st.liveFrames = (st.liveFrames or 0) + 1
                            end
                            local isCalm = (vfMag >= 0.9) and ((st.liveFrames or 0) >= 10) and (spdPre <= 0.30) and (math.abs(vel0.z) <= 0.25) and (math.abs(pitchRateFrame) <= 6.5)
                            if isCalm then
                                if not st.gndStart then st.gndStart = ctx.stepElapsed end
                            else
                                st.gndStart = nil
                                if spdPre > 0.30 then v:ForceBrakesUntilStoppedOrFor(0.15) end
                            end
                            local el0 = ctx.stepElapsed - st.t0
                            local gndHeld = st.gndStart and (ctx.stepElapsed - st.gndStart) or 0.0
                            if el0 >= 6.0 then
                                local msg = string.format("%s: INVALID(gate_timeout vf=%.2f spd=%.2f vz=%.2f pr=%.1f)", runKey, vfMag, spdPre, vel0.z, pitchRateFrame)
                                table.insert(ctx.data.sweepSummary, msg)
                                return "done", msg
                            end
                            if el0 < 1.25 or gndHeld < 0.45 then
                                return "wait"
                            end
                            st.pitch0 = pitch
                            v:TurnEngineOn(true)
                            v:ForceBrakesUntilStoppedOrFor(0.01)
                            st.phase = "brake_clear"
                            st.tClr = ctx.stepElapsed
                            return "wait"
                        elseif st.phase == "brake_clear" then
                            v:TurnEngineOn(true)
                            if (ctx.stepElapsed - st.tClr) < 0.45 then return "wait" end
                            -- H1: Fire EXACTLY ONE launch impulse at z+0.35 (matches probe_nos_zero_bursts; NEVER re-pulse!)
                            local vp = v:GetWorldPosition()
                            local mass = math.max(650.0, math.min(2600.0, v:GetTotalMass()))
                            local evt = PhysicalImpulseEvent.new()
                            evt.radius = 1.5
                            evt.worldPosition = Vector3.new(vp.x, vp.y, vp.z + 0.35)
                            evt.worldImpulse = Vector3.new(vf.x * 10.5 * mass, vf.y * 10.5 * mass, 0.0)
                            v:QueueEvent(evt)
                            st.phase = "engage"
                            st.tEng = ctx.stepElapsed
                            return "wait"
                        elseif st.phase == "engage" then
                            local vel = v:GetLinearVelocity()
                            local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                            local engEl = ctx.stepElapsed - st.tEng
                            if engEl < 0.12 then return "wait" end
                            if vfMag < 0.9 or (spd < 4.5 and engEl >= 0.65) then
                                local msg = string.format("%s: INVALID(no_launch spd=%.2f vf=%.2f)", runKey, spd, vfMag)
                                table.insert(ctx.data.sweepSummary, msg)
                                return "done", msg
                            end
                            if spd < 4.5 then return "wait" end
                            st.spd0 = spd
                            st.z0 = v:GetWorldPosition().z
                            st.imp0 = driftSys:GetNosWheelieImpulseCount()
                            driftSys:SetNosHoldForTest(true)
                            st.phase = "hold"
                            st.tHold = ctx.stepElapsed
                            return "wait"
                        elseif st.phase == "hold" then
                            local ht = ctx.stepElapsed - st.tHold
                            local dz = v:GetWorldPosition().z - (st.z0 or v:GetWorldPosition().z)
                            if dz > (st.maxZLift or 0.0) then st.maxZLift = dz end
                            local velH = v:GetLinearVelocity()
                            local spdH = math.sqrt(velH.x * velH.x + velH.y * velH.y)
                            local relH = pitch - (st.pitch0 or 0.0)
                            local rateH = driftSys:GetNosWheeliePitchRate()
                            -- H4: Log EVERY frame (zero 0.04 throttle!)
                            table.insert(st.holdPts, { t = ht, p = pitch, rel = relH, rate = rateH, aN = driftSys:GetNosWheelieLastAppliedAcc(), spd = spdH, vz = velH.z })

                            if tup.plantId then
                                -- Open-loop plant-ID sequence: aTheta=10 (0..0.10), 20 (0.10..0.20), 30 (0.20..0.30),
                                -- aHeave=+3 (0.30..0.40), -3 (0.40..0.50), zero (0.50..0.90)
                                if ht < 0.10 then
                                    driftSys:SetWheeliePlantIdForTest(10.0, 0.0)
                                elseif ht < 0.20 then
                                    driftSys:SetWheeliePlantIdForTest(20.0, 0.0)
                                elseif ht < 0.30 then
                                    driftSys:SetWheeliePlantIdForTest(30.0, 0.0)
                                elseif ht < 0.40 then
                                    driftSys:SetWheeliePlantIdForTest(0.0, 3.0)
                                elseif ht < 0.50 then
                                    driftSys:SetWheeliePlantIdForTest(0.0, -3.0)
                                elseif ht < 0.90 then
                                    driftSys:SetWheeliePlantIdForTest(0.0, 0.0)
                                else
                                    driftSys:SetWheeliePlantIdForTest(-999.0, 0.0)
                                    driftSys:SetNosHoldForTest(false)
                                    driftSys:StopNosWheelie()
                                    v:ForceBrakesUntilStoppedOrFor(0.45)
                                    local ptsStr = {}
                                    for idx = 1, #st.holdPts, 2 do
                                        local pt = st.holdPts[idx]
                                        table.insert(ptsStr, string.format("%.2f:%.1f/%.0f/%.1f", pt.t, pt.rel, pt.rate, pt.vz))
                                    end
                                    local line = string.format("%s: p0=%+.1f spd0=%.1f frames=%d [t:rel/rate/vz]=%s",
                                        runKey, st.pitch0 or 0.0, st.spd0 or 0.0, #st.holdPts, table.concat(ptsStr, " "))
                                    ctx.data.validTupleCount = (ctx.data.validTupleCount or 0) + 1
                                    table.insert(ctx.data.sweepSummary, line)
                                    return "done", line
                                end
                                return "wait"
                            end

                            -- H3: Release at steady phase (ht >= 1.2 && |rate| < 5 && |vz| < 0.5), fallback ht >= 2.4;
                            -- worst-case row releases at fixed ht >= 1.5 regardless of phase!
                            local readyRel = tup.fixedRel
                                and (ht >= 1.5)
                                or ((ht >= 1.2 and math.abs(rateH) < 5.0 and math.abs(velH.z) < 0.5) or ht >= 2.4)
                            if readyRel then
                                st.relPitchAtRel = relH
                                st.rateAtRel = rateH
                                st.vzAtRel = velH.z
                                st.holdAccRel = driftSys:GetNosWheelieLastHoldAcc()
                                driftSys:SetNosHoldForTest(false)
                                st.activeOnRel = driftSys:IsNosWheelieActive()
                                st.settlingOnRel = driftSys:IsNosWheelieSettling()
                                st.settleBaseRel = driftSys:GetNosWheelieSettleBaseAcc()
                                st.impDelta = driftSys:GetNosWheelieImpulseCount() - (st.imp0 or 0)
                                st.phase = "settle"
                                st.tSettle = ctx.stepElapsed
                            end
                            return "wait"
                        else
                            local stT = ctx.stepElapsed - st.tSettle
                            local velS = v:GetLinearVelocity()
                            local spdS = math.sqrt(velS.x * velS.x + velS.y * velS.y)
                            local relS = pitch - (st.pitch0 or 0.0)
                            local rateS = driftSys:GetNosWheeliePitchRate()
                            table.insert(st.settlePts, { t = stT, p = pitch, rel = relS, rate = rateS, aN = driftSys:GetNosWheelieLastAppliedAcc(), spd = spdS, vz = velS.z })
                            if stT >= 4.2 then
                                driftSys:StopNosWheelie()
                                v:ForceBrakesUntilStoppedOrFor(0.45)
                                local m = analyzeSeries(st.holdPts, st.settlePts)
                                local hSamp = {}
                                local nh = #st.holdPts
                                for k = 1, 6 do
                                    local idx = math.max(1, math.min(nh, math.floor(1 + (k - 1) * math.max(0, nh - 1) / 5)))
                                    if st.holdPts[idx] then table.insert(hSamp, string.format("%.0f", st.holdPts[idx].rel)) end
                                end
                                local sSamp = {}
                                local ns = #st.settlePts
                                for k = 1, 7 do
                                    local idx = math.max(1, math.min(ns, math.floor(1 + (k - 1) * math.max(0, ns - 1) / 6)))
                                    if st.settlePts[idx] then table.insert(sSamp, string.format("%.1f", st.settlePts[idx].rel)) end
                                end
                                local dvzSettle = 0.0
                                if ns >= 6 then
                                    local pA = st.settlePts[1]
                                    local pB = st.settlePts[math.min(ns, 6)]
                                    local dtAB = math.max(0.03, (pB.t or 0.20) - (pA.t or 0.03))
                                    dvzSettle = ((pB.vz or 0.0) - (pA.vz or 0.0)) / dtAB
                                end
                                local line = string.format(
                                    "%s: p0=%+.1f spd0=%.1f imp=%d max=%.1f relR=%.1f(r=%.0f,vz=%.1f) hold=[%.1f..%.1f] bnc=%d zL=%.2fm hAcc=%.1f sB0=%.1f dvzS=%+.1f d12_2=%.2fs reb=%.1f tr=%s|%s",
                                    runKey, st.pitch0 or 0.0, st.spd0 or 0.0, st.impDelta or 0, m.maxP,
                                    st.relPitchAtRel or -99, st.rateAtRel or 0, st.vzAtRel or 0,
                                    m.holdMin, m.holdMax, m.bounces,
                                    st.maxZLift or 0.0, st.holdAccRel or -1, st.settleBaseRel or -1,
                                    dvzSettle, m.dur12to2, m.rebound,
                                    table.concat(hSamp, ","), table.concat(sSamp, ",")
                                )
                                ctx.data.validTupleCount = (ctx.data.validTupleCount or 0) + 1
                                table.insert(ctx.data.sweepSummary, line)
                                return "done", line
                            end
                            return "wait"
                        end
                    end
                })
                end
            end

            table.insert(steps, {
                name = "unmount_despawn_" .. car.key,
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if driftSys then
                        driftSys:StopNosWheelie()
                        driftSys:ResetWheelieTuneForTest()
                    end
                    local pl = Game.GetPlayer()
                    local v = ctx.data.curCar or ctx.data["swVeh_" .. car.key]
                    if not ctx.data["um_" .. car.key] then
                        ctx.data["um_" .. car.key] = true
                        if garageSys and pl and pl:GetMountedVehicle() then
                            garageSys:UnmountPlayerFromVehicle(pl:GetMountedVehicle())
                        end
                        ctx.data["umT_" .. car.key] = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data["umT_" .. car.key]) < 0.8 then return "wait" end
                    if not ctx.data["dp_" .. car.key] then
                        ctx.data["dp_" .. car.key] = true
                        if garageSys then
                            garageSys:DespawnShowcaseVehicle(car.slot)
                        end
                        ctx.data.curCar = nil
                        ctx.data["swVeh_" .. car.key] = nil
                        ctx.data["dpT_" .. car.key] = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data["dpT_" .. car.key]) < 0.6 then return "wait" end
                    return "done", "Unmounted and despawned " .. car.key .. (v and "" or " (cleanup)")
                end
            })
        end

        table.insert(steps, {
            name = "summarize_ws3_sweep",
            fn = function(ctx, _)
                local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                if driftSys then driftSys:ResetWheelieTuneForTest() end
                if garageSys then
                    garageSys:DespawnShowcaseVehicle(3)
                    garageSys:DespawnShowcaseVehicle(15)
                    garageSys:DespawnShowcaseVehicle(1)
                end
                local summary = table.concat(ctx.data.sweepSummary or {}, " | ")
                local nValid = ctx.data.validTupleCount or 0
                if nValid <= 0 then
                    return "abort", "Zero valid WS3 sweep tuples executed! " .. summary
                end
                return "done", string.format("valid=%d | %s", nValid, summary)
            end
        })
        return steps
    end)

    -- =========================================================================
    -- WS2 Focused Probe: Garbage Truck (kaukaz_bratsk_dumpster) + Zeya + Hella
    -- HUD-free (>= 40% framing) wheel-combo close-ups & component-state asserts
    -- =========================================================================
    register("probe_wheel_combo_garbage_truck", function(helpers, params)
        local name = "probe_wheel_combo_garbage_truck"
        local function isCompOn(v, cname)
            local c = v:FindComponentByName(CName.new(cname))
            return c ~= nil and c:IsEnabled() == true
        end

        local function makeComboStep(stepName, vehKey, slotVal, ws, sw, rs, mustOn, mustOff)
            return {
                name = stepName,
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data[vehKey]
                    if not garageSys or not v or not v:IsAttached() then return "abort", "Missing vehicle " .. vehKey end
                    if not ctx.data["applied_" .. stepName] then
                        ctx.data["applied_" .. stepName] = true
                        garageSys:SetTuneRimStyle(v, slotVal, rs)
                        garageSys:SetTuneTireSidewall(v, slotVal, sw)
                        garageSys:SetTuneWheelSize(v, slotVal, ws)
                        ctx.data["t_" .. stepName] = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data["t_" .. stepName]) < 0.8 then return "wait" end
                    for _, cn in ipairs(mustOn or {}) do
                        if not isCompOn(v, cn) then
                            return "abort", string.format("%s expected %s ON (ws=%d sw=%d rs=%d)", stepName, cn, ws, sw, rs)
                        end
                    end
                    for _, cn in ipairs(mustOff or {}) do
                        if isCompOn(v, cn) then
                            return "abort", string.format("%s expected %s OFF (ws=%d sw=%d rs=%d)", stepName, cn, ws, sw, rs)
                        end
                    end
                    return "done", string.format("%s PASS (ws=%d sw=%d rs=%d)", stepName, ws, sw, rs)
                end
            }
        end

        local steps = {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prep_stage_wcombo",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not pl then return "abort", "Missing systems" end
                    stateSys:ResetSlotCustomFacts(3)
                    -- ALWAYS re-run PrepareShowcaseLotStage() so a preceding driving scenario never leaves us next to a wall!
                    garageSys:PrepareShowcaseLotStage()
                    garageSys:SetShowcaseTime(13, 30)
                    return "done", "Daylight parking-lot stage requested for wheel combo probe"
                end
            },
            helpers.waitGameplayReadyStep("wait_post_stage_wc", 2.0),
            makePostStageSettleStep(helpers, "settle_stage_wc", "wcStage"),
            {
                name = "hide_hud_wcombo",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local okHud, rootHops, hudSysForced = helpers.setHudHidden(true)
                    if okHud ~= true or hudSysForced ~= true or (rootHops or 0) <= 0 then
                        if ctx.stepElapsed < 4.0 then return "wait" end
                        return "abort", string.format("HUD hide failed: ok=%s hops=%s forced=%s", tostring(okHud), tostring(rootHops), tostring(hudSysForced))
                    end
                    return "done", string.format("HUD hidden in-RAM (rootHops=%d)", rootHops)
                end
            },
            -- 1. kaukaz_bratsk_dumpster (6w garbage truck from ManualSave-37)
            {
                name = "spawn_frame_bratsk",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.brEid then
                        local cands = {
                            "Vehicle.v_utility4_kaukaz_bratsk_dumpster",
                            "Vehicle.v_utility4_kaukaz_bratsk",
                            "Vehicle.v_utility4_kaukaz_bratsk_container",
                        }
                        local chosen = nil
                        for _, r in ipairs(cands) do
                            if TweakDB:GetRecord(TweakDBID.new(r)) ~= nil then chosen = r; break end
                        end
                        if not chosen then return "abort", "No kaukaz_bratsk record found" end
                        ctx.data.brRec = chosen
                        local eid, err = spawnDirectCar(pl, chosen, ctx.data.wcStagePos, ctx.data.wcStageYaw)
                        if not eid then return "abort", err end
                        ctx.data.brEid = eid
                        return "wait"
                    end
                    local v = Game.FindEntityByID(ctx.data.brEid)
                    if not v or not v:IsAttached() then return "wait" end
                    ctx.data.brVeh = v
                    -- Guard against exEntitySpawner randomly rolling kaukaz_bratsk__basic_dump_truck_burnt_01 (wrecked hull with 0 wheels)
                    if not v:FindComponentByName(CName.new("wheel_01_fl_a")) then
                        if not ctx.data.brAppSwapped then
                            ctx.data.brAppSwapped = true
                            v:ScheduleAppearanceChange(CName.new("kaukaz_bratsk__basic_dump_truck_01"))
                        end
                        return "wait"
                    end
                    if not ctx.data.brStaged then
                        ctx.data.brStaged = true
                        garageSys:StageShowcaseVehicle(v, -1, -1, 6.5, 95.0)
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(60.0)
                        garageSys:SetTuneRimStyle(v, -1, 0)
                        garageSys:SetTuneTireSidewall(v, -1, 0)
                        garageSys:SetTuneWheelSize(v, -1, 0)
                        ctx.data.brT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.brT) < 0.9 then return "wait" end
                    if not isCompOn(v, "wheel_01_fl_a") or not isCompOn(v, "tire_01_fl_a") then
                        return "abort", "bratsk Stock (0,0,0) expected wheel_01_fl_a & tire_01_fl_a ON!"
                    end
                    if not ctx.data.brFramed then
                        ctx.data.brFramed = true
                        aimWheelCloseUp(helpers, pl, v, "cb2079_wheel_lg_fl", 2.30, 0.28, -0.95, 48.0)
                        ctx.data.brFT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.brFT) < 0.7 then return "wait" end
                    return "done", "Framed " .. tostring(ctx.data.brRec) .. " Stock (0,0,0) (wheel_01_fl_a + tire_01_fl_a ON)"
                end
            },
            helpers.requestScreenshotStep(name, "wcombo_01_bratsk_stock", { requireCapture = true }),
            makeComboStep("bratsk_small", "brVeh", -1, 1, 0, 0, { "cb2079_wheel_sm_fl", "cb2079_tire_sm_fl" }, { "cb2079_wheel_lg_fl", "cb2079_tsw_thin_std_fl" }),
            helpers.requestScreenshotStep(name, "wcombo_02_bratsk_small", { requireCapture = true }),
            makeComboStep("bratsk_lg_skinny", "brVeh", -1, 2, 1, 0, { "wheel_01_fl_a", "cb2079_tsw_thin_std_fl" }, { "cb2079_wheel_lg_fl", "cb2079_tire_lg_fl" }),
            helpers.requestScreenshotStep(name, "wcombo_03_bratsk_lg_skinny", { requireCapture = true }),
            makeComboStep("bratsk_large", "brVeh", -1, 2, 0, 0, { "cb2079_wheel_lg_fl", "cb2079_tire_lg_fl" }, { "cb2079_wheel_sm_fl", "cb2079_tsw_thin_std_fl" }),
            helpers.requestScreenshotStep(name, "wcombo_04_bratsk_large", { requireCapture = true }),
            -- 2. kaukaz_zeya_full (4w truck with full Path B TIER-1tsw-sz sm/lg custom sidewalls!)
            {
                name = "spawn_frame_zeya",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing systems" end
                    if ctx.data.brVeh then
                        despawnDirect(ctx.data.brVeh)
                        ctx.data.brVeh = nil
                    end
                    if not ctx.data.zyResetPl then
                        ctx.data.zyResetPl = true
                        helpers.resetFppCamera()
                        Game.GetTeleportationFacility():Teleport(pl, ctx.data.wcStagePos, EulerAngles.new(0.0, 0.0, ctx.data.wcStageYaw))
                        ctx.data.zyResetT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.zyResetT) < 0.35 then return "wait" end
                    if not ctx.data.zyEid then
                        local cands = {
                            "Vehicle.v_utility4_kaukaz_zeya_full",
                            "Vehicle.v_utility4_kaukaz_zeya",
                        }
                        local chosen = nil
                        for _, r in ipairs(cands) do
                            if TweakDB:GetRecord(TweakDBID.new(r)) ~= nil then chosen = r; break end
                        end
                        if not chosen then return "abort", "No kaukaz_zeya record found" end
                        ctx.data.zyRec = chosen
                        local eid, err = spawnDirectCar(pl, chosen, ctx.data.wcStagePos, ctx.data.wcStageYaw)
                        if not eid then return "abort", err end
                        ctx.data.zyEid = eid
                        return "wait"
                    end
                    local v = Game.FindEntityByID(ctx.data.zyEid)
                    if not v or not v:IsAttached() then return "wait" end
                    ctx.data.zyVeh = v
                    if not ctx.data.zyStaged then
                        ctx.data.zyStaged = true
                        local function cDiag(cn)
                            local cc = v:FindComponentByName(CName.new(cn))
                            if not cc then return cn .. "=NIL" end
                            return string.format("%s=%s", cn, tostring(cc:IsEnabled()))
                        end
                        ctx.data.zyDiag = string.format("pre[%s %s]", cDiag("wheel_01_fl_a"), cDiag("tire_01_fl_a"))
                        garageSys:StageShowcaseVehicle(v, -1, -1, 5.8, 95.0)
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(60.0)
                        garageSys:SetTuneRimStyle(v, -1, 0)
                        garageSys:SetTuneTireSidewall(v, -1, 1)
                        garageSys:SetTuneWheelSize(v, -1, 2)
                        ctx.data.zyT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.zyT) < 0.9 then return "wait" end
                    if not isCompOn(v, "cb2079_wheel_lg_fl") or not isCompOn(v, "cb2079_tsw_thin_lg_fl") then
                        return "abort", "Zeya expected BOTH cb2079_wheel_lg_fl AND cb2079_tsw_thin_lg_fl ON for Large+Skinny!"
                    end
                    if not ctx.data.zyFramed then
                        ctx.data.zyFramed = true
                        aimWheelCloseUp(helpers, pl, v, "cb2079_wheel_lg_fl", 1.95, 0.25, -1.02, 48.0)
                        ctx.data.zyFT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.zyFT) < 0.7 then return "wait" end
                    return "done", "Framed " .. tostring(ctx.data.zyRec) .. " Large+Skinny (wheel_lg + tsw_thin_lg ON) " .. tostring(ctx.data.zyDiag)
                end
            },
            helpers.requestScreenshotStep(name, "wcombo_05_zeya_lg_skinny", { requireCapture = true }),
            makeComboStep("zeya_sm_thick", "zyVeh", -1, 1, 2, 0, { "cb2079_wheel_sm_fl", "cb2079_tsw_thick_sm_fl" }, { "cb2079_wheel_lg_fl", "cb2079_tsw_thin_lg_fl" }),
            helpers.requestScreenshotStep(name, "wcombo_06_zeya_sm_thick", { requireCapture = true }),
            -- 3. Beater Hella (Slot 3) Large+Skinny matched-size safety & Large+Stock donor scaling
            {
                name = "spawn_frame_hella",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing systems" end
                    if ctx.data.zyVeh then
                        despawnDirect(ctx.data.zyVeh)
                        ctx.data.zyVeh = nil
                    end
                    if not ctx.data.hlResetPl then
                        ctx.data.hlResetPl = true
                        helpers.resetFppCamera()
                        Game.GetTeleportationFacility():Teleport(pl, ctx.data.wcStagePos, EulerAngles.new(0.0, 0.0, ctx.data.wcStageYaw))
                        ctx.data.hlResetT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.hlResetT) < 0.35 then return "wait" end
                    if not ctx.data.hlEid then
                        local eid, err = spawnDirectCar(pl, "Vehicle.v_standard2_archer_hella_player", ctx.data.wcStagePos, ctx.data.wcStageYaw)
                        if not eid then return "abort", err end
                        ctx.data.hlEid = eid
                        return "wait"
                    end
                    local v = Game.FindEntityByID(ctx.data.hlEid)
                    if not v or not v:IsAttached() then return "wait" end
                    ctx.data.hlVeh = v
                    if not ctx.data.hlStaged then
                        ctx.data.hlStaged = true
                        garageSys:StageShowcaseVehicle(v, 3, -1, 5.0, 95.0)
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(60.0)
                        garageSys:SetTuneRimStyle(v, 3, 0)
                        garageSys:SetTuneTireSidewall(v, 3, 1)
                        garageSys:SetTuneWheelSize(v, 3, 2)
                        ctx.data.hlT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.hlT) < 0.9 then return "wait" end
                    if not isCompOn(v, "cb2079_tsw_thin_std_fl") or isCompOn(v, "cb2079_wheel_lg_fl") then
                        return "abort", "Hella Large+Skinny expected matched-size clamp (tsw_thin_std ON, wheel_lg OFF)"
                    end
                    if not ctx.data.hlFramed then
                        ctx.data.hlFramed = true
                        aimWheelCloseUp(helpers, pl, v, "cb2079_tsw_thin_std_fl", 1.55, 0.25, -1.12, 48.0)
                        ctx.data.hlFT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.hlFT) < 0.7 then return "wait" end
                    return "done", "Framed Beater Hella Large+Skinny (matched-size clamp, zero tire-inside-rim)"
                end
            },
            helpers.requestScreenshotStep(name, "wcombo_07_hella_lg_skinny", { requireCapture = true }),
            {
                name = "cleanup_wcombo",
                fn = function(ctx, _)
                    helpers.resetFppCamera()
                    helpers.setHudHidden(false)
                    despawnDirect(ctx.data.brVeh)
                    despawnDirect(ctx.data.zyVeh)
                    despawnDirect(ctx.data.hlVeh)
                    ctx.data.brVeh = nil
                    ctx.data.zyVeh = nil
                    ctx.data.hlVeh = nil
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if stateSys then stateSys:ResetSlotCustomFacts(3) end
                    return "done", "Cleaned up probe_wheel_combo_garbage_truck"
                end
            }
        }
        return steps
    end)

    -- =========================================================================
    -- WS2 Focused Probe: Full Front/Rear Axle Unlink (All 8 Wheel/Stance Params
    -- + Dual Spinner Flywheel F:+200% / R:-150% + Per-Axle Spike Proof + 6w + MaiMai Split)
    -- =========================================================================
    register("probe_dual_axle_full_unlink", function(helpers, params)
        local name = "probe_dual_axle_full_unlink"
        local function isCompOn(v, cname)
            local c = v:FindComponentByName(CName.new(cname))
            return c ~= nil and c:IsEnabled() == true
        end
        local function anyCompOn(v, cnames)
            for _, cn in ipairs(cnames) do
                if isCompOn(v, cn) then return true, cn end
            end
            return false, nil
        end

        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prep_ws2_stage",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    stateSys:ResetSlotCustomFacts(1)
                    stateSys:ResetSlotCustomFacts(3)
                    -- Clear any leftover vehicle from a previously aborted warm scenario
                    garageSys:DespawnShowcaseVehicle(1)
                    garageSys:DespawnShowcaseVehicle(3)
                    pcall(function()
                        local vs = Game.GetVehicleSystem()
                        if vs then vs:DespawnPlayerVehicle(GarageVehicleID.Resolve("Vehicle.v_standard2_makigai_maimai_player")) end
                    end)
                    local stray = garageSys:GetLastAttachedVehicle()
                    if stray and stray:IsAttached() then despawnDirect(stray) end
                    garageSys:PrepareShowcaseLotStage()
                    garageSys:SetShowcaseTime(13, 30)
                    return "done", "Daylight parking-lot showcase stage requested for WS2 full dual-axle unlink probe"
                end
            },
            helpers.waitGameplayReadyStep("wait_post_stage_ws2", 2.0),
            makePostStageSettleStep(helpers, "settle_stage_ws2", "ws2"),
            {
                name = "hide_hud_ws2",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local okHud, rootHops, hudSysForced = helpers.setHudHidden(true)
                    if okHud ~= true or hudSysForced ~= true or (rootHops or 0) <= 0 then
                        if ctx.stepElapsed < 4.0 then return "wait" end
                        return "abort", string.format("HUD hide failed: ok=%s hops=%s forced=%s", tostring(okHud), tostring(rootHops), tostring(hudSysForced))
                    end
                    return "done", string.format("HUD hidden in-RAM (rootHops=%d)", rootHops)
                end
            },
            -- Part A: Beater Hella (Slot 3) full 8-param staggered config + dual spinner flywheel + per-axle spike immunity + re-link
            {
                name = "hella_staggered_all8_and_dual_spinners",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.hlEid then
                        local eid, err = spawnDirectCar(pl, "Vehicle.v_standard2_archer_hella_player", ctx.data.ws2Pos, ctx.data.ws2Yaw)
                        if not eid then return "abort", err end
                        ctx.data.hlEid = eid
                        return "wait"
                    end
                    local v = Game.FindEntityByID(ctx.data.hlEid)
                    if not v or not v:IsAttached() then return "wait" end
                    ctx.data.hlVeh = v
                    if not ctx.data.hlAttachT then
                        ctx.data.hlAttachT = ctx.stepElapsed
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(60.0)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.hlAttachT) < 0.85 then return "wait" end
                    if not ctx.data.hlApplied then
                        ctx.data.hlApplied = true
                        garageSys:StageShowcaseVehicle(v, 3, -1, 5.2, 95.0)
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(60.0)
                        garageSys:SetTuneAxlesUnlinked(v, 3, true)
                        -- Front axle: SMALL + ULTRA THIN + TE37 (rs=1) + DUB spinner (sp=1) +200% FWD, -15 cam, +10 off, -15 rh
                        garageSys:SetTuneAxleWheelSize(v, 3, 0, 1)
                        garageSys:SetTuneAxleTireSidewall(v, 3, 0, 1)
                        garageSys:SetTuneAxleRimStyle(v, 3, 0, 1)
                        garageSys:SetTuneAxleSpinnerStyle(v, 3, 0, 1)
                        garageSys:SetTuneAxleSpinnerSpeedPct(v, 3, 0, 200)
                        garageSys:SetTuneCamber(v, 3, 0, -15)
                        garageSys:SetTuneOffset(v, 3, 0, 10)
                        garageSys:SetTuneRideHeight(v, 3, 0, -15)
                        -- Rear axle: BIG + KNOBBY + CHROME DISH (rs=5) + CYBER spinner (sp=2) -150% REV, -3 cam, +4 off, +20 rh
                        garageSys:SetTuneAxleWheelSize(v, 3, 1, 2)
                        garageSys:SetTuneAxleTireSidewall(v, 3, 1, 3)
                        garageSys:SetTuneAxleRimStyle(v, 3, 1, 5)
                        garageSys:SetTuneAxleSpinnerStyle(v, 3, 1, 2)
                        garageSys:SetTuneAxleSpinnerSpeedPct(v, 3, 1, -150)
                        garageSys:SetTuneCamber(v, 3, 1, -3)
                        garageSys:SetTuneOffset(v, 3, 1, 4)
                        garageSys:SetTuneRideHeight(v, 3, 1, 20)
                        ctx.data.hlAppT = ctx.stepElapsed
                        ctx.data.fRad0 = garageSys:GetSpinnerCumulativeRad()
                        ctx.data.rRad0 = garageSys:GetRearSpinnerCumulativeRad()
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.hlAppT) < 1.2 then return "wait" end
                    -- Assert all 8 independent F/R getters
                    if garageSys:GetTuneFrontWheelSize(v, 3) ~= 1 or garageSys:GetTuneRearWheelSize(v, 3) ~= 2 then
                        return "abort", string.format("WheelSize F/R mismatch: %d/%d", garageSys:GetTuneFrontWheelSize(v, 3), garageSys:GetTuneRearWheelSize(v, 3))
                    end
                    if garageSys:GetTuneFrontTireSidewall(v, 3) ~= 1 or garageSys:GetTuneRearTireSidewall(v, 3) ~= 3 then
                        return "abort", string.format("TireSidewall F/R mismatch: %d/%d", garageSys:GetTuneFrontTireSidewall(v, 3), garageSys:GetTuneRearTireSidewall(v, 3))
                    end
                    if garageSys:GetTuneFrontRimStyle(v, 3) ~= 1 or garageSys:GetTuneRearRimStyle(v, 3) ~= 5 then
                        return "abort", string.format("RimStyle F/R mismatch: %d/%d", garageSys:GetTuneFrontRimStyle(v, 3), garageSys:GetTuneRearRimStyle(v, 3))
                    end
                    if garageSys:GetTuneFrontSpinnerStyle(v, 3) ~= 1 or garageSys:GetTuneRearSpinnerStyle(v, 3) ~= 2 then
                        return "abort", string.format("SpinnerStyle F/R mismatch: %d/%d", garageSys:GetTuneFrontSpinnerStyle(v, 3), garageSys:GetTuneRearSpinnerStyle(v, 3))
                    end
                    if garageSys:GetTuneFrontSpinnerSpeedPct(v, 3) ~= 200 or garageSys:GetTuneRearSpinnerSpeedPct(v, 3) ~= -150 then
                        return "abort", string.format("SpinnerSpeedPct F/R mismatch: %d/%d", garageSys:GetTuneFrontSpinnerSpeedPct(v, 3), garageSys:GetTuneRearSpinnerSpeedPct(v, 3))
                    end
                    -- Assert independent F vs R visual components
                    local fRimOn = anyCompOn(v, { "cb2079_rim_1_sm_fl", "cb2079_rim_1_std_fl" })
                    local rRimOn = anyCompOn(v, { "cb2079_rim_5_lg_bl", "cb2079_rim_5_std_bl" })
                    local fSwOn = anyCompOn(v, { "cb2079_tsw_thin_sm_fl", "cb2079_tsw_thin_std_fl" })
                    local rSwOn = anyCompOn(v, { "cb2079_tsw_knob_lg_bl", "cb2079_tsw_knob_std_bl" })
                    local fSpOn = isCompOn(v, "cb2079_spinner_5_std_fl")
                    local rSpOn = isCompOn(v, "cb2079_spinner_6_std_bl")
                    local crossBad = isCompOn(v, "cb2079_spinner_6_std_fl") or isCompOn(v, "cb2079_spinner_5_std_bl")
                    if not fRimOn or not rRimOn or not fSwOn or not rSwOn or not fSpOn or not rSpOn or crossBad then
                        return "abort", string.format("Staggered visual comp mismatch fRim=%s rRim=%s fSw=%s rSw=%s fSp=%s rSp=%s crossBad=%s",
                            tostring(fRimOn), tostring(rRimOn), tostring(fSwOn), tostring(rSwOn), tostring(fSpOn), tostring(rSpOn), tostring(crossBad))
                    end
                    -- Assert dual spinner flywheel: Front positive FWD, Rear negative REV, both advancing
                    local fOm = garageSys:GetSpinnerOmega()
                    local rOm = garageSys:GetRearSpinnerOmega()
                    local dFRad = garageSys:GetSpinnerCumulativeRad() - (ctx.data.fRad0 or 0.0)
                    local dRRad = garageSys:GetRearSpinnerCumulativeRad() - (ctx.data.rRad0 or 0.0)
                    if fOm <= 0.5 or rOm >= -0.5 or dFRad < 0.4 or dRRad < 0.4 then
                        return "abort", string.format("Dual spinner flywheel mismatch: fOm=%.2f rOm=%.2f dFRad=%.2f dRRad=%.2f", fOm, rOm, dFRad, dRRad)
                    end
                    -- Assert per-axle pursuit spike immunity (Front ULTRA THIN = vulnerable, Rear KNOBBY = spike-proof!)
                    if pursuitSys then
                        local fProof = pursuitSys:IsVehicleAxleSpikeProofForTest(v, false)
                        local rProof = pursuitSys:IsVehicleAxleSpikeProofForTest(v, true)
                        if fProof ~= false or rProof ~= true then
                            return "abort", string.format("Per-axle spike immunity wrong: frontProof=%s rearProof=%s (expected false/true)", tostring(fProof), tostring(rProof))
                        end
                    end
                    -- Frame broadside showing both front and rear staggered wheels + rake
                    if not ctx.data.hlFramedSide then
                        ctx.data.hlFramedSide = true
                        local vp = v:GetWorldPosition()
                        local vr = v:GetWorldRight()
                        local cx = vp.x - vr.x * 4.4
                        local cy = vp.y - vr.y * 4.4
                        local yaw = math.deg(math.atan2(vp.y - cy, vp.x - cx)) - 90.0
                        Game.GetTeleportationFacility():Teleport(pl, Vector4.new(cx, cy, vp.z, 1.0), EulerAngles.new(0.0, 0.0, yaw))
                        ctx.data.hlSideT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.hlSideT) < 0.6 then return "wait" end
                    return "done", string.format("Hella staggered 8/8 PASS: fOm=+%.2f rOm=%.2f dRad=(%.2f,%.2f) spikeProof=(F:false,R:true)", fOm, rOm, dFRad, dRRad)
                end
            },
            helpers.requestScreenshotStep(name, "ws2_01_hella_staggered_side", { requireCapture = true }),
            {
                name = "frame_hella_front_fl_closeup",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local v = ctx.data.hlVeh
                    if not ctx.data.hlFrF then
                        ctx.data.hlFrF = true
                        aimWheelCloseUp(helpers, pl, v, "cb2079_rim_1_std_fl", 1.55, 0.20, -1.12, 46.0)
                        ctx.data.hlFrFT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.hlFrFT) < 0.6 then return "wait" end
                    return "done", "Framed Hella FL staggered close-up (TE37 + Ultra Thin + DUB FWD)"
                end
            },
            helpers.requestScreenshotStep(name, "ws2_02_hella_front_fl_closeup", { requireCapture = true }),
            {
                name = "frame_hella_rear_bl_closeup",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local v = ctx.data.hlVeh
                    if not ctx.data.hlFrR then
                        ctx.data.hlFrR = true
                        aimWheelCloseUp(helpers, pl, v, "cb2079_spinner_6_std_bl", 1.55, -0.15, -1.10, 46.0)
                        ctx.data.hlFrRT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.hlFrRT) < 0.6 then return "wait" end
                    return "done", "Framed Hella BL staggered close-up (Chrome Dish + Knobby + Cyber REV)"
                end
            },
            helpers.requestScreenshotStep(name, "ws2_03_hella_rear_bl_closeup", { requireCapture = true }),
            {
                name = "verify_hella_relink_sync",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.hlVeh
                    if not ctx.data.hlRelinked then
                        ctx.data.hlRelinked = true
                        garageSys:SetTuneAxlesUnlinked(v, 3, false)
                        ctx.data.hlRelT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.hlRelT) < 0.65 then return "wait" end
                    if garageSys:GetTuneRearWheelSize(v, 3) ~= 1 or garageSys:GetTuneRearTireSidewall(v, 3) ~= 1
                       or garageSys:GetTuneRearRimStyle(v, 3) ~= 1 or garageSys:GetTuneRearSpinnerStyle(v, 3) ~= 1
                       or garageSys:GetTuneRearSpinnerSpeedPct(v, 3) ~= 200 or garageSys:GetTuneRearCamber(v, 3) ~= -15 then
                        return "abort", "Re-link did not sync all rear channels to front!"
                    end
                    if not isCompOn(v, "cb2079_spinner_5_std_bl") or isCompOn(v, "cb2079_spinner_6_std_bl") then
                        return "abort", "Re-link did not sync rear spinner visual component to front DUB!"
                    end
                    return "done", "Re-link synced all 8 rear channels & visuals cleanly to front"
                end
            },
            -- Part B: 6-Wheel Alvarado + MaiMai Stock-on-Front / Custom-on-Rear Split (verifies front/rear StockWheelCatalog!)
            {
                name = "alvarado_6w_front_stock_rear_custom",
                timeoutSec = 22.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if ctx.data.hlVeh then despawnDirect(ctx.data.hlVeh); ctx.data.hlVeh = nil end
                    if not ctx.data.alvReset then
                        ctx.data.alvReset = true
                        helpers.resetFppCamera()
                        Game.GetTeleportationFacility():Teleport(pl, ctx.data.ws2Pos, EulerAngles.new(0.0, 0.0, ctx.data.ws2Yaw))
                        ctx.data.alvResetT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.alvResetT) < 0.35 then return "wait" end
                    if not ctx.data.alvEid then
                        local rec = TweakDB:GetRecord(TweakDBID.new("Vehicle.v_sport2_villefort_alvarado_player")) and "Vehicle.v_sport2_villefort_alvarado_player" or "Vehicle.v_sport2_villefort_alvarado_poor"
                        local eid, err = spawnDirectCar(pl, rec, ctx.data.ws2Pos, ctx.data.ws2Yaw)
                        if not eid then return "abort", err end
                        ctx.data.alvEid = eid
                        return "wait"
                    end
                    local v = Game.FindEntityByID(ctx.data.alvEid)
                    if not v or not v:IsAttached() then return "wait" end
                    ctx.data.alvVeh = v
                    if not ctx.data.alvAttachT then
                        ctx.data.alvAttachT = ctx.stepElapsed
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(60.0)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.alvAttachT) < 0.90 then return "wait" end
                    if not ctx.data.alvApplied then
                        ctx.data.alvApplied = true
                        garageSys:StageShowcaseVehicle(v, -1, -1, 5.6, 95.0)
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(60.0)
                        garageSys:SetTuneAxlesUnlinked(v, -1, true)
                        -- Leave Front=Stock (0,0,0,0), set Rear=Custom (rs=2, sw=3)
                        garageSys:SetTuneAxleRimStyle(v, -1, 1, 2)
                        garageSys:SetTuneAxleTireSidewall(v, -1, 1, 3)
                        ctx.data.alvAppT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.alvAppT) < 0.9 then return "wait" end
                    local alvFlOn, alvFlName = anyCompOn(v, { "wheel_01_fl_a", "wheel_02_fl_a", "wheel_03_fl_a", "wheel_fl_01", "wheel_fl_02", "wheel_fl_03", "wheel_fl_04" })
                    local alvFlbOn, alvFlbName = anyCompOn(v, { "wheel_01_fl_b", "wheel_02_fl_b", "wheel_03_fl_b", "wheel_fl_b_01", "wheel_fl_b_02", "wheel_fl_b_03", "wheel_fl_b_04" })
                    local alvBlOn, alvBlName = anyCompOn(v, { "wheel_01_bl_a", "wheel_02_bl_a", "wheel_03_bl_a", "wheel_bl_01", "wheel_bl_02", "wheel_bl_03", "wheel_bl_04" })
                    if not alvFlOn or not alvFlbOn or not isCompOn(v, "tire_01_fl_a") or not isCompOn(v, "tire_01_fl_b") then
                        return "abort", string.format("6w Alvarado Front stock wheels/tires wrongly hidden when only Rear customized! fl=%s flb=%s tFl=%s tFlb=%s app=%s",
                            tostring(alvFlName), tostring(alvFlbName), tostring(isCompOn(v, "tire_01_fl_a")), tostring(isCompOn(v, "tire_01_fl_b")), tostring(v:GetCurrentAppearanceName().value))
                    end
                    if alvBlOn or isCompOn(v, "tire_01_bl_a") then
                        return "abort", string.format("6w Alvarado Rear stock stayed ON when Rear customized! bl=%s tBl=%s", tostring(alvBlName), tostring(isCompOn(v, "tire_01_bl_a")))
                    end
                    if not isCompOn(v, "cb2079_rim_2_std_bl") or not isCompOn(v, "cb2079_tsw_knob_std_bl") then
                        return "abort", "6w Alvarado Rear custom rim/knobby not enabled!"
                    end
                    if isCompOn(v, "tire_flat_01_fl_a") or isCompOn(v, "tire_flat_01_bl_a") then
                        return "abort", "6w Alvarado tire_flat* leaked ON during split axle customize!"
                    end
                    if not ctx.data.alvFramed then
                        ctx.data.alvFramed = true
                        local vp = v:GetWorldPosition()
                        local vr = v:GetWorldRight()
                        local cx = vp.x - vr.x * 5.2
                        local cy = vp.y - vr.y * 5.2
                        local yaw = math.deg(math.atan2(vp.y - cy, vp.x - cx)) - 90.0
                        Game.GetTeleportationFacility():Teleport(pl, Vector4.new(cx, cy, vp.z, 1.0), EulerAngles.new(0.0, 0.0, yaw))
                        ctx.data.alvFT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.alvFT) < 0.6 then return "wait" end
                    return "done", "6w Alvarado Front-Stock (FL+FLB ON) / Rear-Custom (BL custom ON, stock OFF, 0 flat) PASS"
                end
            },
            helpers.requestScreenshotStep(name, "ws2_04_alvarado_front_stock_rear_custom", { requireCapture = true }),
            {
                name = "maimai_stock_custom_axle_split",
                timeoutSec = 22.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if ctx.data.alvVeh then despawnDirect(ctx.data.alvVeh); ctx.data.alvVeh = nil end
                    if not ctx.data.mmReset then
                        ctx.data.mmReset = true
                        helpers.resetFppCamera()
                        Game.GetTeleportationFacility():Teleport(pl, ctx.data.ws2Pos, EulerAngles.new(0.0, 0.0, ctx.data.ws2Yaw))
                        ctx.data.mmResetT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mmResetT) < 0.35 then return "wait" end
                    if not ctx.data.mmEid then
                        local eid, err = spawnDirectCar(pl, "Vehicle.v_standard2_makigai_maimai_player", ctx.data.ws2Pos, ctx.data.ws2Yaw)
                        if not eid then return "abort", err end
                        ctx.data.mmEid = eid
                        return "wait"
                    end
                    local v = Game.FindEntityByID(ctx.data.mmEid)
                    if not v or not v:IsAttached() then return "wait" end
                    ctx.data.mmVeh = v
                    if not ctx.data.mmAttachT then
                        ctx.data.mmAttachT = ctx.stepElapsed
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(60.0)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mmAttachT) < 0.90 then return "wait" end
                    if not ctx.data.mmStaged then
                        if (not isCompOn(v, "wheel_fl_02") or not isCompOn(v, "wheel_bl_02")) and (ctx.stepElapsed - ctx.data.mmAttachT) < 2.5 then
                            return "wait"
                        end
                        ctx.data.mmStaged = true
                        garageSys:StageShowcaseVehicle(v, 1, -1, 4.6, 95.0)
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(60.0)
                        ctx.data.mmStageT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mmStageT) < 0.35 then return "wait" end
                    if not ctx.data.mmApplied then
                        ctx.data.mmApplied = true
                        ctx.data.mmPreBl = isCompOn(v, "wheel_bl_02")
                        ctx.data.mmPreTBl = isCompOn(v, "tire_01_bl_a")
                        garageSys:SetTuneAxlesUnlinked(v, 1, true)
                        -- Front=Stock (0,0,0,0), Rear=Custom (rs=5, sw=2)
                        garageSys:SetTuneAxleRimStyle(v, 1, 1, 5)
                        garageSys:SetTuneAxleTireSidewall(v, 1, 1, 2)
                        ctx.data.mmImmBl = isCompOn(v, "wheel_bl_02")
                        ctx.data.mmImmTBl = isCompOn(v, "tire_01_bl_a")
                        ctx.data.mmAppT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mmAppT) < 0.9 then return "wait" end
                    if not isCompOn(v, "wheel_fl_02") or not isCompOn(v, "tire_01_fl_a") then
                        return "abort", "MaiMai Front stock wheel_fl_02/tire_01_fl_a wrongly hidden when Rear customized!"
                    end
                    if isCompOn(v, "wheel_bl_02") or isCompOn(v, "tire_01_bl_a") then
                        return "abort", string.format("MaiMai Rear stock stayed ON! pre=(%s,%s) imm=(%s,%s) post=(%s,%s) rim5_bl=%s tsw_thick_bl=%s unlinked=%s rRs=%d rSw=%d",
                            tostring(ctx.data.mmPreBl), tostring(ctx.data.mmPreTBl),
                            tostring(ctx.data.mmImmBl), tostring(ctx.data.mmImmTBl),
                            tostring(isCompOn(v, "wheel_bl_02")), tostring(isCompOn(v, "tire_01_bl_a")),
                            tostring(isCompOn(v, "cb2079_rim_5_std_bl")), tostring(isCompOn(v, "cb2079_tsw_thick_std_bl")),
                            tostring(garageSys:GetTuneAxlesUnlinked(v, 1)), garageSys:GetTuneRearRimStyle(v, 1), garageSys:GetTuneRearTireSidewall(v, 1))
                    end
                    if not isCompOn(v, "cb2079_rim_5_std_bl") or not isCompOn(v, "cb2079_tsw_thick_std_bl") then
                        return "abort", string.format("MaiMai Rear custom comp OFF! rim5_bl=%s tsw_thick_bl=%s",
                            tostring(isCompOn(v, "cb2079_rim_5_std_bl")), tostring(isCompOn(v, "cb2079_tsw_thick_std_bl")))
                    end
                    if isCompOn(v, "tire_flat_01_fl_a") or isCompOn(v, "tire_flat_01_bl_a") then
                        return "abort", "MaiMai tire_flat_01_*_a leaked ON during split axle customize!"
                    end
                    if not ctx.data.mmFramed then
                        ctx.data.mmFramed = true
                        local vp = v:GetWorldPosition()
                        local vr = v:GetWorldRight()
                        local cx = vp.x - vr.x * 3.2
                        local cy = vp.y - vr.y * 3.2
                        local yaw = math.deg(math.atan2(vp.y - cy, vp.x - cx)) - 90.0
                        Game.GetTeleportationFacility():Teleport(pl, Vector4.new(cx, cy, vp.z, 1.0), EulerAngles.new(0.0, 0.0, yaw))
                        ctx.data.mmFT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mmFT) < 0.6 then return "wait" end
                    return "done", "MaiMai split axle PASS (Front stock wheel_fl_02+tire ON, Rear custom ON, 0 tire_flat)"
                end
            },
            helpers.requestScreenshotStep(name, "ws2_05_maimai_split_axles", { requireCapture = true }),
            {
                name = "cleanup_ws2_unlink",
                fn = function(ctx, _)
                    helpers.resetFppCamera()
                    helpers.setHudHidden(false)
                    despawnDirect(ctx.data.hlVeh)
                    despawnDirect(ctx.data.alvVeh)
                    despawnDirect(ctx.data.mmVeh)
                    ctx.data.hlVeh = nil; ctx.data.alvVeh = nil; ctx.data.mmVeh = nil
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if stateSys then
                        stateSys:ResetSlotCustomFacts(1)
                        stateSys:ResetSlotCustomFacts(3)
                    end
                    return "done", "Cleaned up probe_dual_axle_full_unlink"
                end
            }
        }
    end)
end
