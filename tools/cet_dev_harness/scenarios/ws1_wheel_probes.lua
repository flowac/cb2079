-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (ws1_wheel_probes)
-- Loaded via loadfile("scenarios/ws1_wheel_probes.lua") by scenarios.lua.
-- Covers WS1 MaiMai & fleet default stock-wheel + tire_flat* regression gates.

return function(register, shared)
    register("probe_maimai_default_wheels", function(helpers, params)
        local name = "probe_maimai_default_wheels"
        local function vec3Tbl(v)
            if not v then return nil end
            return { x = v.x, y = v.y, z = v.z }
        end
        local function tryWorldPosFromComp(c)
            if not c then return nil end
            local ok, res = pcall(function()
                if type(c.GetLocalToWorld) == "function" then
                    local m = c:GetLocalToWorld()
                    if m and m.GetTranslation then
                        local t = m:GetTranslation()
                        if t then return { x = t.x, y = t.y, z = t.z } end
                    end
                    if m and m.W then
                        return { x = m.W.x, y = m.W.y, z = m.W.z }
                    end
                end
                return nil
            end)
            if ok then return res end
            return nil
        end
        local function inspectComp(c, cnameStr)
            if not c then return nil end
            local cls = "?"
            pcall(function()
                local cn = c:GetClassName()
                cls = (cn and cn.value) and tostring(cn.value) or tostring(cn)
            end)
            local en = nil
            pcall(function() en = c:IsEnabled() end)
            local lp = nil
            pcall(function() lp = vec3Tbl(c:GetLocalPosition()) end)
            local wp = tryWorldPosFromComp(c)
            local cm = nil
            pcall(function() cm = tostring(c.chunkMask) end)
            local vis = nil
            pcall(function()
                if type(c.IsTemporarilyHidden) == "function" then
                    vis = c:IsTemporarilyHidden()
                end
            end)
            return {
                name = cnameStr,
                className = cls,
                enabled = en,
                chunkMask = cm,
                tempHidden = vis,
                localPos = lp,
                worldPos = wp,
            }
        end
        local probeCompNames = {
            "wheel_fl_02", "wheel_fr_02", "wheel_bl_02", "wheel_br_02",
            "wheel_fl_03", "wheel_fr_03", "wheel_bl_03", "wheel_br_03",
            "wheel_fl_04", "wheel_fr_04", "wheel_bl_04", "wheel_br_04",
            "wheel_fl_b_03", "wheel_fr_b_03", "wheel_fl_b_04", "wheel_fr_b_04",
            "wheel_01_fl_a", "wheel_01_fr_a", "wheel_01_bl_a", "wheel_01_br_a",
            "wheel_01_fl_b", "wheel_01_fr_b", "wheel_01_bl_b", "wheel_01_br_b",
            "wheel_02_fl_a", "wheel_02_fr_a", "wheel_02_bl_a", "wheel_02_br_a",
            "wheel_03_fl_a", "wheel_03_fr_a", "wheel_03_bl_a", "wheel_03_br_a",
            "wheel_fl_01", "wheel_fr_01", "wheel_bl_01", "wheel_br_01",
            "v_standard3_makigai_tanishi__ext01_wheel_03",
            "v_standard3_makigai_tanishi__ext01_tire_01",
            "tire_01_fl_a", "tire_01_fr_a", "tire_01_bl_a", "tire_01_br_a",
            "tire_01_fl_b", "tire_01_fr_b", "tire_01_bl_b", "tire_01_br_b",
            "tire_01_fl", "tire_01_fr", "tire_01_bl", "tire_01_br",
            "tire_fl_01", "tire_fr_01", "tire_bl_01", "tire_br_01",
            "tire_02_fl_a", "tire_02_fr_a", "tire_02_bl_a", "tire_02_br_a",
            "tire_flat_01_fl_a", "tire_flat_01_fr_a", "tire_flat_01_bl_a", "tire_flat_01_br_a",
            "tire_flat_01_fl_b", "tire_flat_01_fr_b", "tire_flat_01_bl_b", "tire_flat_01_br_b",
            "tire_flat_01_fl", "tire_flat_01_fr", "tire_flat_01_bl", "tire_flat_01_br",
            "tire_flat_02_fl_a", "tire_flat_02_fr_a", "tire_flat_02_bl_a", "tire_flat_02_br_a",
            "tire_flat_02_fl", "tire_flat_02_fr", "tire_flat_02_bl", "tire_flat_02_br",
            "tire_flat_03_fl_a", "tire_flat_03_fr_a", "tire_flat_03_bl_a", "tire_flat_03_br_a",
            "brake_fl", "brake_fr", "brake_bl", "brake_br",
            "cb2079_rim_2_std_fl", "cb2079_tsw_thick_std_fl",
            "cb2079_rim_1_std_fl", "cb2079_wheel_sm_fl", "cb2079_tire_sm_fl",
        }
        local function snapshotVehicleWheels(v, recName, slotNum)
            local appName = "?"
            pcall(function()
                local an = v:GetCurrentAppearanceName()
                appName = (an and an.value) and tostring(an.value) or tostring(an)
            end)
            local flatIdx = -99
            pcall(function()
                if type(v.GetFlatTireIndex) == "function" then
                    flatIdx = v:GetFlatTireIndex()
                end
            end)
            local totalComps = -1
            local found = {}
            local seen = {}
            local okList, compList = pcall(function() return v:GetComponents() end)
            if okList and type(compList) == "table" then
                totalComps = #compList
                for _, c in ipairs(compList) do
                    local cn = ""
                    pcall(function()
                        local n = c:GetName()
                        cn = (n and n.value) and tostring(n.value) or tostring(n)
                    end)
                    local lo = string.lower(cn)
                    if string.find(lo, "wheel", 1, true) or string.find(lo, "tire", 1, true)
                       or string.find(lo, "brake_fl", 1, true) or string.find(lo, "cb2079_rim_2", 1, true)
                       or string.find(lo, "cb2079_tsw_thick", 1, true) then
                        if not string.find(lo, "shadow", 1, true) and not string.find(lo, "cb2079_spinner", 1, true)
                           and not string.find(lo, "steering", 1, true) then
                            seen[cn] = true
                            found[cn] = inspectComp(c, cn)
                        end
                    end
                end
            end
            for _, cn in ipairs(probeCompNames) do
                if not seen[cn] then
                    local c = v:FindComponentByName(CName.new(cn))
                    if c then
                        seen[cn] = true
                        found[cn] = inspectComp(c, cn)
                    end
                end
            end
            -- Compact summary string for fast reading in logs
            local wSum, tSum, fSum = {}, {}, {}
            local wheelOn, wheelOff, tireOn, tireOff, flatOn = 0, 0, 0, 0, 0
            local badList = {}
            for cn, info in pairs(found) do
                local lo = string.lower(cn)
                local tag = string.format("%s(%s,en=%s,cm=%s)", cn, tostring(info.className), tostring(info.enabled), tostring(info.chunkMask))
                local isSpare = string.find(lo, "spare", 1, true) or string.find(lo, "trunk", 1, true) or string.find(lo, "back_0", 1, true)
                local isAxleComp = string.find(lo, "_fl", 1, true) or string.find(lo, "_fr", 1, true)
                    or string.find(lo, "_bl", 1, true) or string.find(lo, "_br", 1, true)
                    or string.find(lo, "fl_", 1, true) or string.find(lo, "fr_", 1, true)
                    or string.find(lo, "bl_", 1, true) or string.find(lo, "br_", 1, true)
                if string.find(lo, "tire_flat", 1, true) then
                    table.insert(fSum, tag)
                    if info.enabled == true then
                        flatOn = flatOn + 1
                        table.insert(badList, "FLAT_ON:" .. cn)
                    end
                elseif string.find(lo, "tire", 1, true) and not string.find(lo, "cb2079_", 1, true) then
                    table.insert(tSum, tag)
                    if isAxleComp and not isSpare then
                        if info.enabled == true then tireOn = tireOn + 1 else tireOff = tireOff + 1; table.insert(badList, "TIRE_OFF:" .. cn) end
                    end
                elseif string.find(lo, "wheel", 1, true) and not string.find(lo, "cb2079_", 1, true) then
                    table.insert(wSum, tag)
                    if isAxleComp and not isSpare and not string.find(lo, "cover", 1, true) and not string.find(lo, "arch", 1, true) and not string.find(lo, "well", 1, true) then
                        if info.enabled == true then wheelOn = wheelOn + 1 else wheelOff = wheelOff + 1; table.insert(badList, "WHEEL_OFF:" .. cn) end
                    end
                end
            end
            table.sort(wSum); table.sort(tSum); table.sort(fSum); table.sort(badList)
            return {
                record = recName,
                slot = slotNum,
                appearance = appName,
                flatTireIndex = flatIdx,
                totalComponents = totalComps,
                wheelOn = wheelOn,
                wheelOff = wheelOff,
                tireOn = tireOn,
                tireOff = tireOff,
                flatOn = flatOn,
                badList = badList,
                components = found,
                summary = string.format("app=%s slot=%d comps=%d flatIdx=%s W=%d/%d T=%d/%d FLAT_ON=%d | W=[%s] | T=[%s] | FLAT=[%s]",
                    appName, slotNum, totalComps, tostring(flatIdx), wheelOn, wheelOn + wheelOff, tireOn, tireOn + tireOff, flatOn,
                    table.concat(wSum, "; "), table.concat(tSum, "; "), table.concat(fSum, "; "))
            }
        end
        local function assertStockWheelsClean(snap, label)
            if not snap then return false, label .. ": nil snapshot" end
            if (snap.flatOn or 0) > 0 then
                return false, string.format("%s: %d tire_flat* component(s) enabled (%s) | %s", label, snap.flatOn, table.concat(snap.badList or {}, ","), tostring(snap.summary))
            end
            if (snap.wheelOn or 0) < 4 or (snap.wheelOff or 0) > 0 then
                return false, string.format("%s: stock wheel visibility broken (on=%d off=%d bad=%s) | %s", label, snap.wheelOn or 0, snap.wheelOff or 0, table.concat(snap.badList or {}, ","), tostring(snap.summary))
            end
            if (snap.tireOn or 0) < 4 or (snap.tireOff or 0) > 0 then
                return false, string.format("%s: stock tire visibility broken (on=%d off=%d bad=%s) | %s", label, snap.tireOn or 0, snap.tireOff or 0, table.concat(snap.badList or {}, ","), tostring(snap.summary))
            end
            return true, nil
        end
        local function aimWheelCloseUp(pl, v, anchorNames, camDist, fwdBias, eyeDropZ, fovDeg)
            local vp = v:GetWorldPosition()
            local vr = v:GetWorldRight()
            local vf = v:GetWorldForward()
            local wp = nil
            local usedComp = "fallback"
            for _, cn in ipairs(anchorNames) do
                local wc = v:FindComponentByName(CName.new(cn))
                local p = tryWorldPosFromComp(wc)
                if p and math.abs(p.x - vp.x) + math.abs(p.y - vp.y) > 0.15 then
                    wp = p
                    usedComp = cn
                    break
                end
            end
            if not wp then
                wp = { x = vp.x - vr.x * 0.80 + vf.x * 0.80, y = vp.y - vr.y * 0.80 + vf.y * 0.80, z = vp.z + 0.30 }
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
                    cam:SetFOV(fovDeg)
                    helpers.markFppCameraDirty()
                    camOk = true
                end
            end)
            return wp, usedComp, camOk
        end
        local function spawnFirstValid(pl, cands, stagePos, stageYaw)
            if stagePos then
                Game.GetTeleportationFacility():Teleport(pl, stagePos, EulerAngles.new(0.0, 0.0, stageYaw or 0.0))
            end
            local chosen = nil
            for _, r in ipairs(cands) do
                if TweakDB:GetRecord(TweakDBID.new(r)) ~= nil then chosen = r; break end
            end
            if not chosen then return nil, nil, "No valid TweakDB record in list" end
            local pp = pl:GetWorldPosition()
            local pf = pl:GetWorldForward()
            local xf = WorldTransform.new()
            WorldTransform.SetPosition(xf, Vector4.new(pp.x + pf.x * 5.0, pp.y + pf.y * 5.0, pp.z + 0.25, 1.0))
            WorldTransform.SetOrientation(xf, pl:GetWorldOrientation())
            if not exEntitySpawner or not exEntitySpawner.SpawnRecord then
                return chosen, nil, "exEntitySpawner.SpawnRecord unavailable"
            end
            local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord(chosen, xf) end)
            if not ok or not eid then
                return chosen, nil, "Failed spawning " .. tostring(chosen)
            end
            return chosen, eid, nil
        end

        local anchorsFL = {
            "wheel_fl_02", "wheel_01_fl_a", "wheel_fl_01", "tire_01_fl_a", "tire_01_fl",
            "cb2079_rim_1_std_fl", "brake_fl", "cb2079_rim_2_std_fl"
        }

        local matrix = {
            { tag = "maimai_player",  cands = { "Vehicle.v_standard2_makigai_maimai_player" },                                          doRT = true,  shotDef = "p0_01_maimai_player_def_fl",  shotRT = "p0_02_maimai_player_rt_fl",  camDist = 1.25, eyeDropZ = -1.24, fov = 44.0 },
            { tag = "maimai_loaner",  cands = { "Vehicle.cb2079_loaner_maimai" },                                                       doRT = true,  shotDef = "p0_03_maimai_loaner_def_fl",  shotRT = "p0_04_maimai_loaner_rt_fl",  camDist = 1.25, eyeDropZ = -1.24, fov = 44.0 },
            { tag = "maimai_t0",      cands = { "Vehicle.cb2079_maimai_t0" },                                                           doRT = false, shotDef = "p0_05_maimai_t0_def_fl",      shotRT = nil,                         camDist = 1.25, eyeDropZ = -1.24, fov = 44.0 },
            { tag = "maimai_street",  cands = { "Vehicle.v_standard2_makigai_maimai_urban", "Vehicle.v_standard2_makigai_maimai", "Vehicle.v_standard2_makigai_maimai_poor" }, doRT = true, shotDef = "p0_06_maimai_street_def_fl", shotRT = "p0_07_maimai_street_rt_fl", camDist = 1.25, eyeDropZ = -1.24, fov = 44.0 },
            { tag = "alvarado_p",     cands = { "Vehicle.v_sport2_villefort_alvarado_player", "Vehicle.v_sport2_villefort_alvarado_poor" }, doRT = true, shotDef = "p0_08_alvarado_def_fl",      shotRT = "p0_09_alvarado_rt_fl",       camDist = 1.60, eyeDropZ = -1.10, fov = 46.0 },
            { tag = "supron_p",       cands = { "Vehicle.v_standard25_mahir_supron_player", "Vehicle.v_standard25_mahir_supron_poor" }, doRT = true,  shotDef = nil,                         shotRT = "p0_10_supron_rt_fl",         camDist = 1.55, eyeDropZ = -1.10, fov = 46.0 },
            { tag = "colby_kurtz",    cands = { "Vehicle.v_standard25_thorton_colby_pickup_kurtz_player", "Vehicle.v_standard25_thorton_colby_pickup_kurtz" }, doRT = true, shotDef = nil,     shotRT = "p0_11_colby_kurtz_rt_fl",    camDist = 1.65, eyeDropZ = -1.08, fov = 46.0 },
            { tag = "tanishi_p",      cands = { "Vehicle.v_standard3_makigai_tanishi_player", "Vehicle.v_standard3_makigai_tanishi_basic", "Vehicle.v_standard3_makigai_tanishi_hfs" }, doRT = true, shotDef = nil, shotRT = "p0_12_tanishi_rt_fl", camDist = 2.05, eyeDropZ = -0.95, fov = 46.0 },
            { tag = "mackinaw_cour",  cands = { "Vehicle.v_standard3_thorton_mackinaw_courier", "Vehicle.v_standard3_thorton_mackinaw_02_courier", "Vehicle.v_standard3_thorton_mackinaw_ncu_player", "Vehicle.v_standard3_thorton_mackinaw_player", "Vehicle.v_standard3_thorton_mackinaw_poor" }, doRT = true, shotDef = nil, shotRT = "p0_13_mackinaw_rt_fl", camDist = 1.75, eyeDropZ = -1.02, fov = 46.0 },
            { tag = "hella_ctrl",     cands = { "Vehicle.v_standard2_archer_hella_player" },                                            doRT = true,  shotDef = "p0_14_hella_ctrl_def_fl",   shotRT = "p0_15_hella_ctrl_rt_fl",     camDist = 1.55, eyeDropZ = -1.10, fov = 46.0 },
        }

        local steps = {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prepare_p0_maimai_stage",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not pl then return "abort", "Missing systems" end
                    stateSys:ResetSlotCustomFacts(0)
                    stateSys:ResetSlotCustomFacts(1)
                    stateSys:ResetSlotCustomFacts(3)
                    garageSys:PrepareShowcaseLotStage()
                    garageSys:SetShowcaseTime(13, 30)
                    ctx.data.p0Diag = {}
                    return "done", "Daylight parking-lot showcase stage requested for WS1 MaiMai default-wheel regression"
                end
            },
            helpers.waitGameplayReadyStep("wait_post_stage_teleport", 2.5),
            {
                name = "settle_p0_stage",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    if not pl or helpers.isPreGameNow() or helpers.isInMenuNow() then
                        ctx.data.p0Sim0 = nil
                        return "wait"
                    end
                    local pp = pl:GetWorldPosition()
                    local sqs = Game.GetSpatialQueriesSystem()
                    if sqs and type(sqs.SyncRaycastByCollisionGroup) == "function" then
                        local hitS = sqs:SyncRaycastByCollisionGroup(Vector4.new(pp.x, pp.y, pp.z + 5.0, 1.0), Vector4.new(pp.x, pp.y, pp.z - 5.0, 1.0), CName.new("Static"), false, false)
                        if not hitS then
                            ctx.data.p0Sim0 = nil
                            return "wait"
                        end
                    end
                    local simNow = helpers.getSimTimeSec()
                    if simNow <= 0.0 then return "wait" end
                    if not ctx.data.p0Sim0 then ctx.data.p0Sim0 = simNow; return "wait" end
                    if (simNow - ctx.data.p0Sim0) < 1.5 then return "wait" end
                    ctx.data.p0StagePos = Vector4.new(pp.x, pp.y, pp.z, 1.0)
                    ctx.data.p0StageYaw = pl:GetWorldYaw()
                    return "done", string.format("Parking-lot stage settled at (%.1f,%.1f,%.1f)", pp.x, pp.y, pp.z)
                end
            },
            {
                name = "hide_hud_p0_maimai",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local okHud, rootHops, hudSysForced = helpers.setHudHidden(true)
                    if okHud ~= true or hudSysForced ~= true or (rootHops or 0) <= 0 then
                        if ctx.stepElapsed < 4.0 then return "wait" end
                        return "abort", string.format("Failed in-RAM HUD hide (ok=%s hops=%s forced=%s)", tostring(okHud), tostring(rootHops), tostring(hudSysForced))
                    end
                    return "done", string.format("HUD hidden in-RAM (rootHops=%d)", tonumber(rootHops or 0))
                end
            }
        }

        for _, spec in ipairs(matrix) do
            table.insert(steps, {
                name = "p0_spawn_default_" .. spec.tag,
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not pl then return "abort", "Missing systems" end
                    local stKey = "p0st_" .. spec.tag
                    local st = ctx.data[stKey]
                    if not st then
                        if ctx.data.p0CurVeh and exEntitySpawner and exEntitySpawner.Despawn then
                            pcall(function() exEntitySpawner.Despawn(ctx.data.p0CurVeh) end)
                            ctx.data.p0CurVeh = nil
                        end
                        helpers.resetFppCamera()
                        local rec, eid, err = spawnFirstValid(pl, spec.cands, ctx.data.p0StagePos, ctx.data.p0StageYaw)
                        if not eid then
                            ctx.data.p0Diag[spec.tag] = { skipped = true, err = tostring(err), record = tostring(rec) }
                            return "done", "SKIP " .. spec.tag .. ": " .. tostring(err)
                        end
                        st = { rec = rec, eid = eid, staged = false, framed = false }
                        ctx.data[stKey] = st
                        return "wait"
                    end
                    local v = Game.FindEntityByID(st.eid)
                    if not v or not v:IsAttached() then return "wait" end
                    ctx.data.p0CurVeh = v
                    st.veh = v
                    if not st.staged then
                        st.staged = true
                        st.slot = stateSys:GetSlotForRecord(v:GetRecordID())
                        if st.slot >= 0 then
                            stateSys:ResetSlotCustomFacts(st.slot)
                        end
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(30.0)
                        st.stageT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - st.stageT) < 1.2 then return "wait" end
                    if not st.framed then
                        st.framed = true
                        local snap = snapshotVehicleWheels(v, st.rec, st.slot)
                        ctx.data.p0Diag[spec.tag] = { defaultState = snap }
                        st.defSnap = snap
                        st.defSummary = snap.summary
                        if spec.shotDef then
                            local _, usedComp, _ = aimWheelCloseUp(pl, v, anchorsFL, spec.camDist, 0.22, spec.eyeDropZ, spec.fov)
                            st.defAnchor = usedComp
                            st.frameT = ctx.stepElapsed
                            return "wait"
                        end
                    end
                    if spec.shotDef and (ctx.stepElapsed - (st.frameT or 0)) < 0.55 then return "wait" end
                    -- Re-snapshot after close-up framing so cold-boot >60m distance-LOD proxy streaming settles
                    local snapNow = snapshotVehicleWheels(v, st.rec, st.slot)
                    if snapNow.wheelOn == 0 and snapNow.tireOn == 0 and snapNow.flatOn == 0 and (ctx.stepElapsed - (st.frameT or st.stageT or 0)) < 2.0 then
                        return "wait"
                    end
                    ctx.data.p0Diag[spec.tag] = { defaultState = snapNow }
                    st.defSnap = snapNow
                    st.defSummary = snapNow.summary
                    local okDef, errDef = assertStockWheelsClean(st.defSnap, "DEF " .. spec.tag)
                    if not okDef then return "abort", errDef end
                    return "done", string.format("DEF %s (%s): %s", spec.tag, tostring(st.rec), tostring(st.defSummary))
                end
            })
            if spec.shotDef then
                table.insert(steps, helpers.requestScreenshotStep(name, spec.shotDef, { requireCapture = true }))
            end
            if spec.doRT then
                table.insert(steps, {
                    name = "p0_roundtrip_" .. spec.tag,
                    timeoutSec = 15.0,
                    fn = function(ctx, _)
                        local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                        local pl = Game.GetPlayer()
                        local st = ctx.data["p0st_" .. spec.tag]
                        if not st or not st.veh or not st.veh:IsAttached() then
                            return "done", "SKIP RT " .. spec.tag .. " (not spawned)"
                        end
                        local v = st.veh
                        if not st.rtCustom then
                            st.rtCustom = true
                            garageSys:SetTuneRimStyle(v, st.slot, 2)
                            garageSys:SetTuneTireSidewall(v, st.slot, 2)
                            st.rtT1 = ctx.stepElapsed
                            return "wait"
                        end
                        if (ctx.stepElapsed - st.rtT1) < 0.65 then return "wait" end
                        if not st.rtStock then
                            st.rtStock = true
                            st.customSnap = snapshotVehicleWheels(v, st.rec, st.slot)
                            garageSys:SetTuneRimStyle(v, st.slot, 0)
                            garageSys:SetTuneTireSidewall(v, st.slot, 0)
                            st.rtT2 = ctx.stepElapsed
                            return "wait"
                        end
                        if (ctx.stepElapsed - st.rtT2) < 0.85 then return "wait" end
                        if not st.rtFramed then
                            st.rtFramed = true
                            local snap = snapshotVehicleWheels(v, st.rec, st.slot)
                            ctx.data.p0Diag[spec.tag].customState = st.customSnap
                            ctx.data.p0Diag[spec.tag].roundTripState = snap
                            st.rtSnap = snap
                            st.rtSummary = snap.summary
                            if spec.shotRT then
                                aimWheelCloseUp(pl, v, anchorsFL, spec.camDist, 0.22, spec.eyeDropZ, spec.fov)
                                st.rtFrameT = ctx.stepElapsed
                                return "wait"
                            end
                        end
                        if spec.shotRT and (ctx.stepElapsed - (st.rtFrameT or 0)) < 0.55 then return "wait" end
                        local okRt, errRt = assertStockWheelsClean(st.rtSnap, "RT " .. spec.tag)
                        if not okRt then return "abort", errRt end
                        return "done", string.format("RT %s: %s", spec.tag, tostring(st.rtSummary))
                    end
                })
                if spec.shotRT then
                    table.insert(steps, helpers.requestScreenshotStep(name, spec.shotRT, { requireCapture = true }))
                end
            end
        end

        -- Real player VehicleSystem.SpawnPlayerVehicle summon test (IsPlayerVehicle()==true -> OnGameAttached runs!)
        table.insert(steps, {
            name = "p0_vs_summon_maimai_player",
            timeoutSec = 25.0,
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                local pl = Game.GetPlayer()
                if not garageSys or not stateSys or not pl then return "abort", "Missing systems" end
                local st = ctx.data.p0VsPlayer
                if not st then
                    if ctx.data.p0CurVeh and exEntitySpawner and exEntitySpawner.Despawn then
                        pcall(function() exEntitySpawner.Despawn(ctx.data.p0CurVeh) end)
                        ctx.data.p0CurVeh = nil
                    end
                    helpers.resetFppCamera()
                    if ctx.data.p0StagePos then
                        Game.GetTeleportationFacility():Teleport(pl, ctx.data.p0StagePos, EulerAngles.new(0.0, 0.0, ctx.data.p0StageYaw or 0.0))
                    end
                    stateSys:ResetSlotCustomFacts(1)
                    local vs = Game.GetVehicleSystem()
                    vs:EnablePlayerVehicle("Vehicle.v_standard2_makigai_maimai_player", true, false)
                    vs:SpawnPlayerVehicle(gamedataVehicleType.Car, TweakDBID.new("Vehicle.v_standard2_makigai_maimai_player"), false)
                    st = { phase = "wait_attach", t0 = ctx.stepElapsed }
                    ctx.data.p0VsPlayer = st
                    return "wait"
                end
                if st.phase == "wait_attach" then
                    local cand = garageSys:GetLastAttachedVehicle()
                    if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 1 then
                        st.veh = cand
                        st.phase = "park_ai"
                        st.tPark = ctx.stepElapsed
                        st.stoppedSince = nil
                    end
                    return "wait"
                elseif st.phase == "park_ai" then
                    local v = st.veh
                    if not v or not v:IsAttached() then return "abort", "Summoned MaiMai detached during park" end
                    -- Track player within 2.5m of summoned vehicle so summon AI completes arrival & yields control
                    local vPos = v:GetWorldPosition()
                    local pPos = pl:GetWorldPosition()
                    local dSq = (vPos.x - pPos.x)^2 + (vPos.y - pPos.y)^2
                    if dSq > 16.0 then
                        Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vPos.x + 2.5, vPos.y, vPos.z + 0.3, 1.0), EulerAngles.new(0.0, 0.0, ctx.data.p0StageYaw or 0.0))
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                    if spd <= 0.15 then
                        if not st.stoppedSince then st.stoppedSince = ctx.stepElapsed end
                    else
                        st.stoppedSince = nil
                    end
                    local settled = st.stoppedSince and ((ctx.stepElapsed - st.stoppedSince) >= 0.55)
                    if settled or (ctx.stepElapsed - st.tPark) >= 4.0 then
                        Game.GetTeleportationFacility():Teleport(pl, ctx.data.p0StagePos, EulerAngles.new(0.0, 0.0, ctx.data.p0StageYaw or 0.0))
                        st.phase = "return_to_lot"
                        st.tRet = ctx.stepElapsed
                        st.lastRetTp = ctx.stepElapsed
                    end
                    return "wait"
                elseif st.phase == "return_to_lot" then
                    local v = st.veh
                    if not v or not v:IsAttached() then return "abort", "Summoned MaiMai detached during lot return" end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    local pp = pl:GetWorldPosition()
                    local sp = ctx.data.p0StagePos
                    local dRet = math.sqrt((pp.x - sp.x)^2 + (pp.y - sp.y)^2 + (pp.z - sp.z)^2)
                    if dRet > 2.5 then
                        if (ctx.stepElapsed - (st.lastRetTp or 0)) >= 0.45 then
                            st.lastRetTp = ctx.stepElapsed
                            Game.GetTeleportationFacility():Teleport(pl, sp, EulerAngles.new(0.0, 0.0, ctx.data.p0StageYaw or 0.0))
                        end
                        if (ctx.stepElapsed - st.tRet) < 4.0 then return "wait" end
                        return "abort", string.format("Player failed to return to GIM lot stage (dRet=%.1fm)", dRet)
                    end
                    if (ctx.stepElapsed - st.tRet) < 0.35 then return "wait" end
                    -- Pass kitIdx = -1 so ZERO artificial ScheduleAppearanceChange occurs (tests exact organic V-key summon!)
                    garageSys:StageShowcaseVehicle(v, 1, -1, 4.5, 95.0)
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(30.0)
                    st.phase = "stage_settle"
                    st.tStage = ctx.stepElapsed
                    st.nearSince = nil
                    st.lastRetry = ctx.stepElapsed
                    return "wait"
                elseif st.phase == "stage_settle" then
                    local v = st.veh
                    if not v or not v:IsAttached() then return "abort", "Summoned MaiMai detached during stage" end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(30.0)
                    local vp = v:GetWorldPosition()
                    local sp = ctx.data.p0StagePos
                    local dist2D = math.sqrt((vp.x - sp.x)^2 + (vp.y - sp.y)^2)
                    local distZ = math.abs(vp.z - sp.z)
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y + vel.z * vel.z)
                    -- Require MaiMai actually arrived UP ON the GIM lot deck (not left on the lower road) and is fully stopped
                    if dist2D > 10.0 or distZ > 2.0 then
                        st.nearSince = nil
                        if (ctx.stepElapsed - (st.lastRetry or 0)) >= 0.5 then
                            st.lastRetry = ctx.stepElapsed
                            Game.GetTeleportationFacility():Teleport(pl, sp, EulerAngles.new(0.0, 0.0, ctx.data.p0StageYaw or 0.0))
                            garageSys:StageShowcaseVehicle(v, 1, -1, 4.5, 95.0)
                        end
                        if (ctx.stepElapsed - st.tStage) < 6.0 then return "wait" end
                        return "abort", string.format("Summoned MaiMai failed to stage onto GIM lot deck (dist2D=%.1fm distZ=%.1fm)", dist2D, distZ)
                    else
                        if spd > 0.15 then
                            st.nearSince = nil
                            return "wait"
                        end
                        if not st.nearSince then st.nearSince = ctx.stepElapsed end
                        if (ctx.stepElapsed - st.nearSince) < 1.0 then return "wait" end
                    end
                    local isPl = false
                    pcall(function() isPl = v:IsPlayerVehicle() end)
                    local snap = snapshotVehicleWheels(v, "Vehicle.v_standard2_makigai_maimai_player[VS]", 1)
                    snap.isPlayerVehicle = isPl
                    snap.playerDistM = dist2D
                    snap.lotDeltaZ = distZ
                    ctx.data.p0Diag.maimai_vs_player = snap
                    st.vsSnap = snap
                    st.summary = snap.summary .. string.format(" isPlayerVeh=%s dist=%.1fm dZ=%.2fm spd=%.2f", tostring(isPl), dist2D, distZ, spd)
                    aimWheelCloseUp(pl, v, anchorsFL, 1.25, 0.22, -1.24, 44.0)
                    st.phase = "frame_wait"
                    st.tFrame = ctx.stepElapsed
                    return "wait"
                else
                    if (ctx.stepElapsed - st.tFrame) < 0.65 then return "wait" end
                    local okVs, errVs = assertStockWheelsClean(st.vsSnap, "VS_SUMMON maimai_player")
                    if not okVs then return "abort", errVs end
                    return "done", "VS_SUMMON maimai_player PASS: " .. tostring(st.summary)
                end
            end
        })
        table.insert(steps, helpers.requestScreenshotStep(name, "p0_16_maimai_vs_summon_fl", { requireCapture = true }))
        table.insert(steps, {
            name = "p0_vs_maimai_ws_and_kit_rt",
            timeoutSec = 20.0,
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local pl = Game.GetPlayer()
                local st = ctx.data.p0VsPlayer
                if not st or not st.veh or not st.veh:IsAttached() then return "abort", "Missing VS MaiMai" end
                local v = st.veh
                v:TurnEngineOn(false)
                v:ForceBrakesUntilStoppedOrFor(30.0)
                if not st.kitPhase then
                    st.kitPhase = "ws_sm"
                    garageSys:SetTuneWheelSize(v, 1, 1)
                    st.kt = ctx.stepElapsed
                    return "wait"
                elseif st.kitPhase == "ws_sm" then
                    if (ctx.stepElapsed - st.kt) < 0.7 then return "wait" end
                    st.smSnap = snapshotVehicleWheels(v, "Vehicle.v_standard2_makigai_maimai_player[VS_WS1]", 1)
                    garageSys:SetTuneWheelSize(v, 1, 0)
                    garageSys:SetSlotBodykitPreset(1, 1)
                    st.kitPhase = "kit1"
                    st.kt = ctx.stepElapsed
                    return "wait"
                elseif st.kitPhase == "kit1" then
                    if (ctx.stepElapsed - st.kt) < 1.5 then return "wait" end
                    st.kit1Snap = snapshotVehicleWheels(v, "Vehicle.v_standard2_makigai_maimai_player[VS_KIT1]", 1)
                    garageSys:SetSlotBodykitPreset(1, 0)
                    st.kitPhase = "kit0"
                    st.kt = ctx.stepElapsed
                    return "wait"
                elseif st.kitPhase == "kit0" then
                    if (ctx.stepElapsed - st.kt) < 1.5 then return "wait" end
                    st.kit0Snap = snapshotVehicleWheels(v, "Vehicle.v_standard2_makigai_maimai_player[VS_KIT0]", 1)
                    ctx.data.p0Diag.maimai_vs_ws1 = st.smSnap
                    ctx.data.p0Diag.maimai_vs_kit1 = st.kit1Snap
                    ctx.data.p0Diag.maimai_vs_kit0 = st.kit0Snap
                    aimWheelCloseUp(pl, v, anchorsFL, 1.25, 0.22, -1.24, 44.0)
                    st.kitPhase = "frame"
                    st.kt = ctx.stepElapsed
                    return "wait"
                else
                    if (ctx.stepElapsed - st.kt) < 0.6 then return "wait" end
                    local okK0, errK0 = assertStockWheelsClean(st.kit0Snap, "VS_KIT0_RT")
                    if not okK0 then return "abort", errK0 end
                    return "done", "VS_KIT0_RT PASS: " .. tostring(st.kit0Snap.summary) .. " | KIT1: " .. tostring(st.kit1Snap.summary)
                end
            end
        })
        table.insert(steps, helpers.requestScreenshotStep(name, "p0_17_maimai_vs_after_kit_rt_fl", { requireCapture = true }))

        table.insert(steps, {
            name = "cleanup_p0_maimai_diag",
            fn = function(ctx, _)
                local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                helpers.resetFppCamera()
                helpers.setHudHidden(false)
                if ctx.data.p0CurVeh and exEntitySpawner and exEntitySpawner.Despawn then
                    pcall(function() exEntitySpawner.Despawn(ctx.data.p0CurVeh) end)
                end
                ctx.data.p0CurVeh = nil
                pcall(function()
                    local vs = Game.GetVehicleSystem()
                    vs:DespawnPlayerVehicle(GarageVehicleID.Resolve("Vehicle.v_standard2_makigai_maimai_player"))
                end)
                if garageSys then
                    garageSys:DespawnShowcaseVehicle(1)
                end
                if stateSys then
                    stateSys:ResetSlotCustomFacts(0)
                    stateSys:ResetSlotCustomFacts(1)
                    stateSys:ResetSlotCustomFacts(3)
                end
                return "done", "WS1 MaiMai & cohort default-wheel regression complete (HUD & FPP restored)"
            end
        })
        return steps
    end)

    register("probe_parking_lot_survey", function(helpers, params)
        local name = "probe_parking_lot_survey"
        local candidates = {
            { id = "lot1_pacifica_gim",        label = "Pacifica GIM Main Lot",   x = -2278.2, y = -1992.3, z = 20.6,  yaw = 135.0 },
            { id = "lot2_badlands_sunset_mtl", label = "Badlands Sunset Motel",   x = 3602.9,  y = -879.5,  z = 119.5, yaw = 180.0 },
            { id = "lot4_rancho_north_lot",    label = "Rancho Coronado North",   x = -498.2,  y = -1850.8, z = 7.4,   yaw = 0.0   },
            { id = "lot5_watson_northside",    label = "Watson Northside Yard",   x = -1465.0, y = 2235.0,  z = 22.3,  yaw = 45.0  },
        }

        local GROUPS_GROUND = { "Static", "Terrain" }
        local GROUPS_OBST   = { "Static", "Terrain", "PlayerBlocker", "Collider" }

        local function despawnCur(ctx)
            if ctx.data.lotCurVeh and exEntitySpawner and exEntitySpawner.Despawn then
                pcall(function() exEntitySpawner.Despawn(ctx.data.lotCurVeh) end)
            end
            ctx.data.lotCurVeh = nil
        end

        local function raycastHit(fromPos, toPos, groups)
            local bestDist = nil
            local bestPos = nil
            local sqs = Game.GetSpatialQueriesSystem()
            if not sqs or type(sqs.SyncRaycastByCollisionGroup) ~= "function" then
                return false, nil, nil
            end
            for _, grpName in ipairs(groups) do
                local okCall, hit, tr = pcall(function()
                    return sqs:SyncRaycastByCollisionGroup(fromPos, toPos, CName.new(grpName), false, false)
                end)
                if okCall and hit == true and tr ~= nil then
                    local isVal = true
                    pcall(function()
                        if TraceResult and type(TraceResult.IsValid) == "function" then
                            isVal = TraceResult.IsValid(tr)
                        end
                    end)
                    if isVal and tr.position then
                        local tp = tr.position
                        local dx = tp.x - fromPos.x
                        local dy = tp.y - fromPos.y
                        local dz = tp.z - fromPos.z
                        local d = math.sqrt(dx * dx + dy * dy + dz * dz)
                        if bestDist == nil or d < bestDist then
                            bestDist = d
                            bestPos = { x = tp.x, y = tp.y, z = tp.z }
                        end
                    end
                end
            end
            if bestPos ~= nil then
                return true, bestDist, bestPos
            end
            return false, nil, nil
        end

        local function raycastGroundZ(gx, gy, refZ, halfSpan)
            local span = halfSpan or 40.0
            local hit, _, pos = raycastHit(
                Vector4.new(gx, gy, refZ + span, 1.0),
                Vector4.new(gx, gy, refZ - span, 1.0),
                GROUPS_GROUND
            )
            if hit and pos then
                return pos.z, true
            end
            return nil, false
        end

        local function probeClearance360(cx, cy, gz)
            local min08, min16 = 20.0, 20.0
            local bestYaw, bestClear = 0.0, -1.0
            local skyHit, skyHitDist = raycastHit(
                Vector4.new(cx, cy, gz + 1.5, 1.0),
                Vector4.new(cx, cy, gz + 40.0, 1.0),
                GROUPS_GROUND
            )
            local skyClear = (not skyHit)
            local skyDist = skyHit and skyHitDist or 38.5
            for k = 0, 7 do
                local ang = math.rad(k * 45.0)
                local dx = math.cos(ang)
                local dy = math.sin(ang)
                local h08, d08 = raycastHit(
                    Vector4.new(cx, cy, gz + 0.8, 1.0),
                    Vector4.new(cx + dx * 20.0, cy + dy * 20.0, gz + 0.8, 1.0),
                    GROUPS_OBST
                )
                local c08 = h08 and d08 or 20.0
                if c08 < min08 then min08 = c08 end

                local h16, d16 = raycastHit(
                    Vector4.new(cx, cy, gz + 1.6, 1.0),
                    Vector4.new(cx + dx * 20.0, cy + dy * 20.0, gz + 1.6, 1.0),
                    GROUPS_OBST
                )
                local c16 = h16 and d16 or 20.0
                if c16 < min16 then min16 = c16 end
                if c16 > bestClear then
                    bestClear = c16
                    bestYaw = math.deg(math.atan2(dy, dx)) - 90.0
                end
            end
            return min08, min16, skyClear, skyDist, bestYaw, bestClear
        end

        local function measureFlatness12m(cx, cy, gz)
            local gridOffsets = {
                { -6, -6 }, { 0, -6 }, { 6, -6 },
                { -6,  0 }, { 0,  0 }, { 6,  0 },
                { -6,  6 }, { 0,  6 }, { 6,  6 },
                {  5,  0 }, { -5, 0 }, { 0,  5 }, { 0, -5 }
            }
            local minGz, maxGz = gz, gz
            local maxAbsDz = 0.0
            local hitCount = 0
            for _, off in ipairs(gridOffsets) do
                local gVal, gHit = raycastGroundZ(cx + off[1], cy + off[2], gz, 12.0)
                if gHit and gVal then
                    hitCount = hitCount + 1
                    if gVal < minGz then minGz = gVal end
                    if gVal > maxGz then maxGz = gVal end
                    local adz = math.abs(gVal - gz)
                    if adz > maxAbsDz then maxAbsDz = adz end
                end
            end
            return hitCount, (maxGz - minGz), maxAbsDz
        end

        local function findBestOpenSpotNear(seedX, seedY, seedZ)
            -- Evaluate 5x5 neighborhood (-30..+30m, 15m step) to slide into the dead-center
            -- of the flattest, widest-open sunlit asphalt pad near each landmark.
            local best = nil
            local offsets = { 0, -15, 15, -30, 30 }
            for _, ox in ipairs(offsets) do
                for _, oy in ipairs(offsets) do
                    local px = seedX + ox
                    local py = seedY + oy
                    local gz, hit = raycastGroundZ(px, py, seedZ, 40.0)
                    if hit and gz and math.abs(gz - seedZ) <= 20.0 then
                        local skyHit = raycastHit(
                            Vector4.new(px, py, gz + 1.5, 1.0),
                            Vector4.new(px, py, gz + 40.0, 1.0),
                            GROUPS_GROUND
                        )
                        local skyClear = (not skyHit)
                        local cHit = 0
                        local maxDz = 0.0
                        for _, co in ipairs({ { -6, -6 }, { 6, -6 }, { -6, 6 }, { 6, 6 } }) do
                            local cg, ch = raycastGroundZ(px + co[1], py + co[2], gz, 10.0)
                            if ch and cg then
                                cHit = cHit + 1
                                local adz = math.abs(cg - gz)
                                if adz > maxDz then maxDz = adz end
                            end
                        end
                        if cHit == 4 then
                            local min08 = 20.0
                            local min16 = 20.0
                            for k = 0, 7 do
                                local ang = math.rad(k * 45.0)
                                local dx = math.cos(ang)
                                local dy = math.sin(ang)
                                local h08, d08 = raycastHit(
                                    Vector4.new(px, py, gz + 0.8, 1.0),
                                    Vector4.new(px + dx * 20.0, py + dy * 20.0, gz + 0.8, 1.0),
                                    GROUPS_OBST
                                )
                                local v08 = h08 and d08 or 20.0
                                if v08 < min08 then min08 = v08 end
                                local h16, d16 = raycastHit(
                                    Vector4.new(px, py, gz + 1.6, 1.0),
                                    Vector4.new(px + dx * 20.0, py + dy * 20.0, gz + 1.6, 1.0),
                                    GROUPS_OBST
                                )
                                local v16 = h16 and d16 or 20.0
                                if v16 < min16 then min16 = v16 end
                            end
                            local score = (skyClear and 120.0 or 0.0)
                                + math.min(min08, 20.0) * 2.5
                                + math.min(min16, 20.0) * 2.0
                                - maxDz * 100.0
                                - (maxDz > 0.12 and 60.0 or 0.0)
                            if best == nil or score > best.score then
                                best = { x = px, y = py, gz = gz, score = score, skyClear = skyClear, min08 = min08, min16 = min16, maxDz = maxDz }
                            end
                        end
                    end
                end
            end
            return best
        end

        local function aimWideLotShot(pl, v, groundZ, fovDeg)
            local vp = v:GetWorldPosition()
            local vf = v:GetWorldForward()
            local vr = v:GetWorldRight()
            local quads = {
                { fwd =  5.4, side = -5.2 },
                { fwd =  5.4, side =  5.2 },
                { fwd = -5.4, side = -5.2 },
                { fwd = -5.4, side =  5.2 },
            }
            local chosen = quads[1]
            local camGz = groundZ
            for _, q in ipairs(quads) do
                local tx = vp.x + vf.x * q.fwd + vr.x * q.side
                local ty = vp.y + vf.y * q.fwd + vr.y * q.side
                local gVal, gHit = raycastGroundZ(tx, ty, groundZ, 8.0)
                local useZ = (gHit and gVal) and gVal or groundZ
                local eyeFrom = Vector4.new(tx, ty, useZ + 2.35, 1.0)
                local carTarget = Vector4.new(vp.x, vp.y, vp.z + 0.85, 1.0)
                local totalDist = math.sqrt((carTarget.x - eyeFrom.x)^2 + (carTarget.y - eyeFrom.y)^2 + (carTarget.z - eyeFrom.z)^2)
                local losHit, losDist = raycastHit(eyeFrom, carTarget, GROUPS_OBST)
                if (not losHit) or (losDist and losDist >= totalDist - 1.8) then
                    chosen = q
                    camGz = useZ
                    break
                end
            end
            local cx = vp.x + vf.x * chosen.fwd + vr.x * chosen.side
            local cy = vp.y + vf.y * chosen.fwd + vr.y * chosen.side
            local cz = camGz + 0.15
            local dx = vp.x - cx
            local dy = vp.y - cy
            local lookYaw = math.deg(math.atan2(dy, dx)) - 90.0
            Game.GetTeleportationFacility():Teleport(pl, Vector4.new(cx, cy, cz, 1.0), EulerAngles.new(0.0, 0.0, lookYaw))
            pcall(function()
                local cam = pl:GetFPPCameraComponent()
                if cam then
                    local camLift = 0.85
                    cam:SetLocalPosition(Vector4.new(0.0, 0.0, camLift, 0.0))
                    local eyeZ = cz + 1.60 + camLift
                    local hDist = math.max(0.5, math.sqrt(dx * dx + dy * dy))
                    local pitchRad = math.atan2((vp.z + 0.70) - eyeZ, hDist)
                    local hp = pitchRad * 0.5
                    cam:SetLocalOrientation(Quaternion.new(math.sin(hp), 0.0, 0.0, math.cos(hp)))
                    cam:SetFOV(fovDeg)
                    helpers.markFppCameraDirty()
                end
            end)
        end

        local steps = {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "init_lot_survey",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not garageSys then return "abort", "Missing GarageTuningSystem" end
                    garageSys:SetShowcaseTime(13, 30)
                    ctx.data.lotSurvey = {}
                    ctx.data.lotShots = 0
                    ctx.data.lotValid = 0
                    local okHud, rootHops, hudSysForced = helpers.setHudHidden(true)
                    if okHud ~= true or hudSysForced ~= true or (rootHops or 0) <= 0 then
                        if ctx.stepElapsed < 4.0 then return "wait" end
                        return "abort", string.format("Failed in-RAM HUD hide (ok=%s hops=%s forced=%s)", tostring(okHud), tostring(rootHops), tostring(hudSysForced))
                    end
                    return "done", "Lot survey initialized (13:30 daylight, HUD hidden in-RAM)"
                end
            }
        }

        for idx, cand in ipairs(candidates) do
            table.insert(steps, {
                name = "tp_" .. cand.id,
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing player/garageSys" end
                    despawnCur(ctx)
                    helpers.resetFppCamera()
                    garageSys:SetShowcaseTime(13, 30)
                    Game.GetTeleportationFacility():Teleport(
                        pl,
                        Vector4.new(cand.x, cand.y, cand.z + 1.5, 1.0),
                        EulerAngles.new(0.0, 0.0, cand.yaw)
                    )
                    ctx.data["stream_" .. cand.id] = nil
                    return "done", string.format("Teleported to %s (%.1f, %.1f, %.1f)", cand.id, cand.x, cand.y, cand.z)
                end
            })
            table.insert(steps, helpers.waitGameplayReadyStep("ready_" .. cand.id, 2.5))
            table.insert(steps, {
                name = "wait_stream_" .. cand.id,
                timeoutSec = 16.0,
                abortOnTimeout = false,
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    if not pl or helpers.isPreGameNow() or helpers.isInMenuNow() then
                        ctx.data["stream_" .. cand.id] = nil
                        return "wait"
                    end
                    local pp = pl:GetWorldPosition()
                    local d2 = math.sqrt((pp.x - cand.x)^2 + (pp.y - cand.y)^2)
                    if d2 > 40.0 then
                        ctx.data["stream_" .. cand.id] = nil
                        return "wait"
                    end
                    local gz, gHit = raycastGroundZ(cand.x, cand.y, cand.z, 40.0)
                    if not gHit then
                        ctx.data["stream_" .. cand.id] = nil
                        return "wait"
                    end
                    local simNow = helpers.getSimTimeSec()
                    if simNow <= 0.0 then return "wait" end
                    local st = ctx.data["stream_" .. cand.id]
                    if not st then
                        st = { sim0 = simNow, gz = gz }
                        ctx.data["stream_" .. cand.id] = st
                        return "wait"
                    end
                    if (simNow - st.sim0) < 2.2 then return "wait" end
                    -- Re-verify HUD hidden after any cross-district loading screen fade
                    helpers.setHudHidden(true)
                    return "done", string.format("Sector streamed for %s (seedGz=%.2f, playerDist=%.1fm)", cand.id, gz, d2)
                end
            })
            table.insert(steps, {
                name = "survey_" .. cand.id,
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing player/garageSys" end
                    local stKey = "lotst_" .. cand.id
                    local st = ctx.data[stKey]
                    if not st then
                        local best = findBestOpenSpotNear(cand.x, cand.y, cand.z)
                        if not best then
                            ctx.data.lotSurvey[cand.id] = { id = cand.id, label = cand.label, ok = false, reason = "no_ground_hit" }
                            return "done", "WARN " .. cand.id .. ": no valid ground raycast hit in 60x60m neighborhood"
                        end
                        local hitCount, spanZ, maxAbsDz = measureFlatness12m(best.x, best.y, best.gz)
                        local min08, min16, skyClear, skyDist, bestYaw, bestClear = probeClearance360(best.x, best.y, best.gz)
                        local stageYaw = (bestClear and bestClear > 0) and bestYaw or cand.yaw

                        Game.GetTeleportationFacility():Teleport(pl, Vector4.new(best.x, best.y, best.gz + 0.20, 1.0), EulerAngles.new(0.0, 0.0, stageYaw))
                        local halfYaw = math.rad(stageYaw) * 0.5
                        local xf = WorldTransform.new()
                        WorldTransform.SetPosition(xf, Vector4.new(best.x, best.y, best.gz + 0.25, 1.0))
                        WorldTransform.SetOrientation(xf, Quaternion.new(0.0, 0.0, math.sin(halfYaw), math.cos(halfYaw)))
                        if not exEntitySpawner or not exEntitySpawner.SpawnRecord then
                            return "abort", "exEntitySpawner.SpawnRecord unavailable"
                        end
                        local okSp, eid = pcall(function() return exEntitySpawner.SpawnRecord("Vehicle.v_standard2_archer_hella_player", xf) end)
                        if not okSp or not eid then
                            ctx.data.lotSurvey[cand.id] = { id = cand.id, label = cand.label, ok = false, reason = "spawn_failed" }
                            return "done", "WARN " .. cand.id .. ": spawn_failed"
                        end
                        st = {
                            eid = eid,
                            phase = "wait_attach",
                            t0 = ctx.stepElapsed,
                            optX = best.x,
                            optY = best.y,
                            centerGz = best.gz,
                            gridHitCount = hitCount,
                            gridSpanZ = spanZ,
                            maxAbsDz = maxAbsDz,
                            minClear08 = min08,
                            minClear16 = min16,
                            skyClear = skyClear,
                            skyDist = skyDist,
                            stageYaw = stageYaw,
                            bestClearDist = bestClear,
                        }
                        ctx.data[stKey] = st
                        return "wait"
                    end
                    local v = Game.FindEntityByID(st.eid)
                    if st.phase == "wait_attach" then
                        if not v or not v:IsAttached() then
                            if (ctx.stepElapsed - st.t0) > 8.0 then
                                ctx.data.lotSurvey[cand.id] = { id = cand.id, label = cand.label, ok = false, reason = "attach_timeout" }
                                return "done", "WARN " .. cand.id .. ": attach_timeout"
                            end
                            return "wait"
                        end
                        ctx.data.lotCurVeh = v
                        st.veh = v
                        Game.GetTeleportationFacility():Teleport(
                            v,
                            Vector4.new(st.optX, st.optY, st.centerGz + 0.25, 1.0),
                            EulerAngles.new(0.0, 0.0, st.stageYaw)
                        )
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(30.0)
                        st.phase = "settle_phys"
                        st.tSettle = ctx.stepElapsed
                        return "wait"
                    elseif st.phase == "settle_phys" then
                        if not v or not v:IsAttached() then
                            ctx.data.lotSurvey[cand.id] = { id = cand.id, label = cand.label, ok = false, reason = "detached_during_settle" }
                            return "done", "WARN " .. cand.id .. ": detached"
                        end
                        if (ctx.stepElapsed - st.tSettle) < 1.2 then return "wait" end
                        local vp = v:GetWorldPosition()
                        local vf = v:GetWorldForward()
                        local vr = v:GetWorldRight()
                        local pitchDeg = math.deg(math.asin(math.max(-1.0, math.min(1.0, vf.z))))
                        local rollDeg = math.deg(math.asin(math.max(-1.0, math.min(1.0, vr.z))))
                        local vehDzFromGround = math.abs(vp.z - st.centerGz)
                        local vehDist2D = math.sqrt((vp.x - st.optX)^2 + (vp.y - st.optY)^2)
                        local inTrafficLane = nil
                        local onPavement = nil
                        local wheelOk = false
                        pcall(function() inTrafficLane = v:IsInTrafficLane() end)
                        pcall(function() onPavement = v:IsOnPavement() end)
                        pcall(function()
                            local wc = v:FindComponentByName(CName.new("wheel_01_fl_a"))
                            wheelOk = (wc ~= nil and wc:IsEnabled() == true)
                        end)
                        local groundedOk = (vehDzFromGround <= 0.55) and (vehDist2D <= 3.0)
                        local rec = {
                            id = cand.id,
                            label = cand.label,
                            ok = groundedOk,
                            seedX = cand.x,
                            seedY = cand.y,
                            seedZ = cand.z,
                            optX = st.optX,
                            optY = st.optY,
                            groundZ = st.centerGz,
                            stageYaw = st.stageYaw,
                            vehX = vp.x,
                            vehY = vp.y,
                            vehZ = vp.z,
                            vehDzFromGround = vehDzFromGround,
                            vehDist2D = vehDist2D,
                            gridHitCount = st.gridHitCount,
                            gridSpanZ = st.gridSpanZ,
                            maxAbsDz = st.maxAbsDz,
                            pitchDeg = pitchDeg,
                            rollDeg = rollDeg,
                            inTrafficLane = inTrafficLane,
                            onPavement = onPavement,
                            wheelOk = wheelOk,
                            minClear08 = st.minClear08,
                            minClear16 = st.minClear16,
                            skyClear = st.skyClear,
                            skyDist = st.skyDist,
                            bestClearDist = st.bestClearDist,
                        }
                        ctx.data.lotSurvey[cand.id] = rec
                        st.rec = rec
                        if groundedOk and st.skyClear and st.maxAbsDz <= 0.15 and inTrafficLane == false then
                            ctx.data.lotValid = (ctx.data.lotValid or 0) + 1
                        end
                        aimWideLotShot(pl, v, st.centerGz, 68.0)
                        st.phase = "frame_wait"
                        st.tFrame = ctx.stepElapsed
                        return "wait"
                    else
                        if (ctx.stepElapsed - st.tFrame) < 0.75 then return "wait" end
                        ctx.data.lotShots = (ctx.data.lotShots or 0) + 1
                        local r = st.rec
                        return "done", string.format(
                            "%s opt=(%.1f,%.1f,gz=%.2f,yaw=%.0f): maxDz=%.3fm span=%.3fm hits=%d/13 vehDz=%.2fm pitch=%.2f roll=%.2f lane=%s pav=%s c08=%.1f c16=%.1f sky=%s ok=%s",
                            cand.id, r.optX, r.optY, r.groundZ, r.stageYaw, r.maxAbsDz, r.gridSpanZ, r.gridHitCount,
                            r.vehDzFromGround, r.pitchDeg, r.rollDeg, tostring(r.inTrafficLane), tostring(r.onPavement),
                            r.minClear08 or -1, r.minClear16 or -1, tostring(r.skyClear), tostring(r.ok)
                        )
                    end
                end
            })
            table.insert(steps, helpers.requestScreenshotStep(name, string.format("lot_%02d_%s", idx, cand.id), { requireCapture = true }))
        end

        table.insert(steps, {
            name = "cleanup_lot_survey",
            fn = function(ctx, _)
                despawnCur(ctx)
                helpers.resetFppCamera()
                helpers.setHudHidden(false)
                if (ctx.data.lotShots or 0) < 4 then
                    return "abort", string.format("Lot survey captured too few screenshots (%d < 4)", tonumber(ctx.data.lotShots or 0))
                end
                if (ctx.data.lotValid or 0) < 1 then
                    return "abort", string.format("Lot survey found 0 grounded open-sky flat off-lane candidates (shots=%d)", tonumber(ctx.data.lotShots or 0))
                end
                return "done", string.format("Lot survey complete (%d/%d captured, %d valid open flat lots)", tonumber(ctx.data.lotShots or 0), #candidates, tonumber(ctx.data.lotValid or 0))
            end
        })
        return steps
    end)
end
