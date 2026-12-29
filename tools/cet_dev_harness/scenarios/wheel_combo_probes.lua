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
        local dx = pp.x - (-1206.0)
        local dy = pp.y - (-960.0)
        return (dx * dx + dy * dy) < (120.0 * 120.0)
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
                        garageSys:PrepareShowcaseStage()
                    end
                    garageSys:SetShowcaseTime(13, 30)
                    return "done", "Phase 0 daylight stage requested"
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
                        garageSys:PrepareShowcaseStage()
                    end
                    return "done", "Stage prepped for WS1 3-tier ECU preset probe"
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
            { key = "hella", rec = "Vehicle.v_standard2_archer_hella_player", slot = 3 },
            { key = "javelina", rec = "Vehicle.v_sport2_quadra_type66_nomad_player", slot = 15 },
            { key = "maimai", rec = "Vehicle.v_standard2_makigai_maimai_player", slot = 1 },
        }
        local tuples = {
            { id = "H1_velbrake", kp = 6.0, kd = 1.40, ki = 0.18, kFF = 10.6, rise = 34.0, settle = 12.5, up = 32.0 },
            { id = "H2_crit",     kp = 6.4, kd = 1.45, ki = 0.20, kFF = 11.0, rise = 36.0, settle = 12.5, up = 35.0 },
            { id = "H3_strong",   kp = 7.0, kd = 1.50, ki = 0.24, kFF = 11.5, rise = 38.0, settle = 12.0, up = 38.0 },
        }

        local function analyzeSeries(holdPts, settlePts)
            local maxP = -999.0
            local holdMin, holdMax = 999.0, -999.0
            local bounceCount = 0
            local prevDir = 0
            local prevP = nil
            for _, pt in ipairs(holdPts) do
                if pt.p > maxP then maxP = pt.p end
                if pt.t >= 0.65 then
                    if pt.p < holdMin then holdMin = pt.p end
                    if pt.p > holdMax then holdMax = pt.p end
                    if prevP ~= nil then
                        local dp = pt.p - prevP
                        if math.abs(dp) >= 0.6 then
                            local dir = dp > 0 and 1 or -1
                            if prevDir ~= 0 and dir ~= prevDir then bounceCount = bounceCount + 1 end
                            prevDir = dir
                        end
                    end
                    prevP = pt.p
                end
            end
            if holdMin > 900 then holdMin = 0; holdMax = 0 end
            local t12, t2, minAfter2, maxRebound = nil, nil, 999.0, 0.0
            local touched = false
            for _, pt in ipairs(settlePts) do
                if not t12 and pt.p <= 12.0 then t12 = pt.t end
                if t12 and not t2 and pt.p <= 2.0 then t2 = pt.t; touched = true; minAfter2 = pt.p end
                if touched then
                    if pt.p < minAfter2 then minAfter2 = pt.p end
                    if (pt.p - minAfter2) > maxRebound then maxRebound = pt.p - minAfter2 end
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
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing GarageTuningSystem" end
                    -- ALWAYS re-run PrepareShowcaseStage() so player yaw aligns cleanly down the 32m clear road!
                    garageSys:PrepareShowcaseStage()
                    ctx.data.sweepSummary = {}
                    return "done", "Stage ready for WS3 wheelie sweep (road-aligned)"
                end
            },
            helpers.waitGameplayReadyStep("wait_post_stage_sweep", 2.0),
            makePostStageSettleStep(helpers, "settle_stage_sweep", "sw"),
        }

        for _, car in ipairs(cars) do
            table.insert(steps, {
                name = "spawn_mount_" .. car.key,
                timeoutSec = 30.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing systems" end
                    local recId = TweakDBID.new(car.rec)
                    if not ctx.data["swSpawn_" .. car.key] then
                        ctx.data["swSpawn_" .. car.key] = true
                        -- Always return player to the clean road-aligned swPos/swYaw before spawning each car!
                        if ctx.data.swPos then
                            Game.GetTeleportationFacility():Teleport(pl, ctx.data.swPos, EulerAngles.new(0.0, 0.0, ctx.data.swYaw or 0.0))
                        end
                        local prevV = garageSys:GetLastAttachedVehicle()
                        ctx.data["swPrevHash_" .. car.key] = (prevV and prevV:IsAttached()) and prevV:GetEntityID().hash or nil
                        if car.slot >= 1 and car.slot <= 4 then
                            garageSys:SpawnBeaterForShowcase(car.slot)
                        else
                            local vs = Game.GetVehicleSystem()
                            vs:EnablePlayerVehicle(car.rec, true, false)
                            vs:SpawnPlayerVehicle(gamedataVehicleType.Car, recId, false)
                            ctx.data["swSummonT_" .. car.key] = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    local v = ctx.data["swVeh_" .. car.key]
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() then
                            local isNew = (not ctx.data["swPrevHash_" .. car.key]) or (cand:GetEntityID().hash ~= ctx.data["swPrevHash_" .. car.key])
                            local recMatch = (car.slot >= 1 and car.slot <= 4) or (cand:GetRecordID().hash == recId.hash)
                            if isNew and recMatch then
                                v = cand
                                ctx.data["swVeh_" .. car.key] = v
                                ctx.data.curCar = v
                                if car.slot > 4 then
                                    local vp = v:GetWorldPosition()
                                    Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + 2.8, vp.y, vp.z + 0.3, 1.0), EulerAngles.new(0.0, 0.0, 0.0))
                                    v:ForceBrakesUntilStoppedOrFor(10.0)
                                    ctx.data["swArrT_" .. car.key] = ctx.stepElapsed
                                end
                            end
                        end
                        -- Fallback to exEntitySpawner if VehicleSystem summon takes > 10s
                        if (not v or not v:IsAttached()) and car.slot > 4 and not ctx.data["swFb_" .. car.key] and (ctx.stepElapsed - (ctx.data["swSummonT_" .. car.key] or 0)) > 10.0 then
                            ctx.data["swFb_" .. car.key] = true
                            local eid = spawnDirectCar(pl, car.rec, ctx.data.swPos, ctx.data.swYaw)
                            ctx.data["swFbEid_" .. car.key] = eid
                        end
                        if ctx.data["swFbEid_" .. car.key] then
                            local fv = Game.FindEntityByID(ctx.data["swFbEid_" .. car.key])
                            if fv and fv:IsAttached() then
                                ctx.data["swVeh_" .. car.key] = fv
                                ctx.data.curCar = fv
                                ctx.data["swArrDone_" .. car.key] = true
                            end
                        end
                        return "wait"
                    end
                    if car.slot > 4 and not ctx.data["swArrDone_" .. car.key] then
                        if (ctx.stepElapsed - (ctx.data["swArrT_" .. car.key] or 0)) < 1.0 then return "wait" end
                        ctx.data["swArrDone_" .. car.key] = true
                        Game.GetTeleportationFacility():Teleport(pl, ctx.data.swPos, EulerAngles.new(0.0, 0.0, ctx.data.swYaw))
                        return "wait"
                    end
                    if not ctx.data["swStaged_" .. car.key] then
                        ctx.data["swStaged_" .. car.key] = true
                        ctx.data["swStageT_" .. car.key] = ctx.stepElapsed
                        garageSys:StageShowcaseVehicle(v, car.slot, -1, 4.5, 0.0)
                        v:ForceBrakesUntilStoppedOrFor(0.5)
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
                        return "wait"
                    end
                    if not ctx.data["mntDone_" .. car.key] then
                        ctx.data["mntDone_" .. car.key] = ctx.stepElapsed
                        v:ForceBrakesUntilStoppedOrFor(0.0)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data["mntDone_" .. car.key]) < 0.7 then return "wait" end
                    v:TurnEngineOn(true)
                    v:ForceBrakesUntilStoppedOrFor(0.0)
                    local vp0 = v:GetWorldPosition()
                    ctx.data.carStartPos = Vector4.new(vp0.x, vp0.y, vp0.z + 0.05, 1.0)
                    ctx.data.carStartYaw = v:GetWorldYaw()
                    ctx.data.carFirstTup = true
                    return "done", "Mounted " .. car.key
                end
            })

            for tupIdx, tup in ipairs(tuples) do
                local runKey = car.key .. "_" .. tup.id
                table.insert(steps, {
                    name = "sweep_" .. runKey,
                    timeoutSec = 14.0,
                    fn = function(ctx, _)
                        local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                        local v = ctx.data.curCar
                        if not driftSys or not v or not v:IsAttached() then return "abort", "Missing car/driftSys" end
                        local st = ctx.data["st_" .. runKey]
                        if not st then
                            st = { phase = "launch", holdPts = {}, settlePts = {}, lastSampleT = -1.0 }
                            ctx.data["st_" .. runKey] = st
                            driftSys:StopNosWheelie()
                            if tupIdx > 1 then
                                local p0 = ctx.data.carStartPos or ctx.data.swPos
                                local y0 = ctx.data.carStartYaw or ctx.data.swYaw
                                Game.GetTeleportationFacility():Teleport(v, Vector4.new(p0.x, p0.y, p0.z, 1.0), EulerAngles.new(0.0, 0.0, y0))
                                v:ForceBrakesUntilStoppedOrFor(0.25)
                            else
                                v:ForceBrakesUntilStoppedOrFor(0.01)
                            end
                            driftSys:SetWheelieTuneForTest(tup.kp, tup.kd, tup.ki, tup.kFF, tup.rise, tup.settle, tup.up)
                            driftSys:EnsureTickLoopStarted()
                            driftSys:SetNitrousChargeForTest(100.0)
                            v:TurnEngineOn(true)
                            st.t0 = ctx.stepElapsed
                            return "wait"
                        end
                        local vf = v:GetWorldForward()
                        local pitch = math.deg(math.asin(math.max(-1.0, math.min(1.0, vf.z))))
                        if st.phase == "launch" then
                            if (ctx.stepElapsed - st.t0) < 0.70 then return "wait" end
                            local vel0 = v:GetLinearVelocity()
                            local spdPre = math.sqrt(vel0.x * vel0.x + vel0.y * vel0.y)
                            if (spdPre > 1.0 or math.abs(pitch) > 5.0) and (ctx.stepElapsed - st.t0) < 1.8 then
                                v:ForceBrakesUntilStoppedOrFor(0.15)
                                return "wait"
                            end
                            v:TurnEngineOn(true)
                            v:ForceBrakesUntilStoppedOrFor(0.0)
                            local vp = v:GetWorldPosition()
                            local mass = math.max(650.0, math.min(2600.0, v:GetTotalMass()))
                            local evt = PhysicalImpulseEvent.new()
                            evt.radius = 1.5
                            -- Apply low (Z+0.05) so short-wheelbase cars (MaiMai) do not pitch nose-down -11 deg on launch!
                            evt.worldPosition = Vector3.new(vp.x, vp.y, vp.z + 0.05)
                            evt.worldImpulse = Vector3.new(vf.x * 7.5 * mass, vf.y * 7.5 * mass, 0.0)
                            v:QueueEvent(evt)
                            st.phase = "engage"
                            st.tEng = ctx.stepElapsed
                            return "wait"
                        elseif st.phase == "engage" then
                            local vel = v:GetLinearVelocity()
                            local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                            if (ctx.stepElapsed - st.tEng) < 0.22 then return "wait" end
                            if (spd < 3.5 or math.abs(pitch) > 4.5) and (ctx.stepElapsed - st.tEng) < 1.50 then
                                v:TurnEngineOn(true)
                                v:ForceBrakesUntilStoppedOrFor(0.0)
                                if spd < 4.0 then
                                    local vp = v:GetWorldPosition()
                                    local mass = math.max(650.0, math.min(2600.0, v:GetTotalMass()))
                                    local evt = PhysicalImpulseEvent.new()
                                    evt.radius = 1.5
                                    evt.worldPosition = Vector3.new(vp.x, vp.y, vp.z + 0.05)
                                    evt.worldImpulse = Vector3.new(vf.x * 7.5 * mass, vf.y * 7.5 * mass, 0.0)
                                    v:QueueEvent(evt)
                                end
                                return "wait"
                            end
                            st.spd0 = spd
                            st.imp0 = driftSys:GetNosWheelieImpulseCount()
                            driftSys:SetNosHoldForTest(true)
                            st.phase = "hold"
                            st.tHold = ctx.stepElapsed
                            st.lastSampleT = -1.0
                            return "wait"
                        elseif st.phase == "hold" then
                            local ht = ctx.stepElapsed - st.tHold
                            if (ht - st.lastSampleT) >= 0.04 then
                                st.lastSampleT = ht
                                table.insert(st.holdPts, { t = ht, p = pitch })
                            end
                            if ht >= 2.1 then
                                driftSys:SetNosHoldForTest(false)
                                st.activeOnRel = driftSys:IsNosWheelieActive()
                                st.settlingOnRel = driftSys:IsNosWheelieSettling()
                                st.impDelta = driftSys:GetNosWheelieImpulseCount() - (st.imp0 or 0)
                                st.phase = "settle"
                                st.tSettle = ctx.stepElapsed
                                st.lastSampleT = -1.0
                            end
                            return "wait"
                        else
                            local stT = ctx.stepElapsed - st.tSettle
                            if (stT - st.lastSampleT) >= 0.04 then
                                st.lastSampleT = stT
                                table.insert(st.settlePts, { t = stT, p = pitch })
                            end
                            if stT >= 1.65 then
                                driftSys:StopNosWheelie()
                                v:ForceBrakesUntilStoppedOrFor(0.35)
                                local m = analyzeSeries(st.holdPts, st.settlePts)
                                local hSamp = {}
                                local nh = #st.holdPts
                                for k = 1, 6 do
                                    local idx = math.max(1, math.min(nh, math.floor(1 + (k - 1) * (nh - 1) / 5)))
                                    if st.holdPts[idx] then table.insert(hSamp, string.format("%.0f", st.holdPts[idx].p)) end
                                end
                                local sSamp = {}
                                local ns = #st.settlePts
                                for k = 1, 5 do
                                    local idx = math.max(1, math.min(ns, math.floor(1 + (k - 1) * (ns - 1) / 4)))
                                    if st.settlePts[idx] then table.insert(sSamp, string.format("%.0f", st.settlePts[idx].p)) end
                                end
                                local line = string.format(
                                    "%s: spd0=%.1f imp=%d max=%.1f hold=[%.1f..%.1f] rip=%.1f bnc=%d actRel=%s setRel=%s d12_2=%.2fs reb=%.1f tr=%s|%s",
                                    runKey, st.spd0 or 0.0, st.impDelta or 0, m.maxP, m.holdMin, m.holdMax, m.ripple, m.bounces,
                                    tostring(st.activeOnRel), tostring(st.settlingOnRel), m.dur12to2, m.rebound,
                                    table.concat(hSamp, ","), table.concat(sSamp, ",")
                                )
                                table.insert(ctx.data.sweepSummary, line)
                                return "done", line
                            end
                            return "wait"
                        end
                    end
                })
            end

            table.insert(steps, {
                name = "unmount_despawn_" .. car.key,
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local v = ctx.data.curCar
                    if not ctx.data["um_" .. car.key] then
                        ctx.data["um_" .. car.key] = true
                        if v and pl and pl:GetMountedVehicle() then
                            local ws = Game.GetWorkspotSystem()
                            if ws then
                                pcall(function() ws:UnmountFromVehicle(v, pl, true, Vector4.new(0, 0, 0, 1), Quaternion.new(0, 0, 0, 1), CName.new("seat_front_left")) end)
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
                        end
                        ctx.data["umT_" .. car.key] = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data["umT_" .. car.key]) < 0.6 then return "wait" end
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if car.slot >= 1 and car.slot <= 4 and garageSys then
                        garageSys:DespawnShowcaseVehicle(car.slot)
                    else
                        pcall(function() Game.GetVehicleSystem():DespawnPlayerVehicle(GarageVehicleID.Resolve(car.rec)) end)
                    end
                    ctx.data.curCar = nil
                    return "done", "Despawned " .. car.key
                end
            })
        end

        table.insert(steps, {
            name = "summarize_ws3_sweep",
            fn = function(ctx, _)
                local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                if driftSys then driftSys:ResetWheelieTuneForTest() end
                return "done", table.concat(ctx.data.sweepSummary or {}, " | ")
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
                    -- ALWAYS re-run PrepareShowcaseStage() so a preceding driving scenario never leaves us next to a wall!
                    garageSys:PrepareShowcaseStage()
                    garageSys:SetShowcaseTime(13, 30)
                    return "done", "Daylight stage requested for wheel combo probe"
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
end
