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
                    garageSys:PrepareShowcaseStage()
                    garageSys:SetShowcaseTime(13, 30)
                    ctx.data.p0Diag = {}
                    return "done", "Daylight showcase stage requested for WS1 MaiMai default-wheel regression"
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
                    local simNow = helpers.getSimTimeSec()
                    if simNow <= 0.0 then return "wait" end
                    if not ctx.data.p0Sim0 then ctx.data.p0Sim0 = simNow; return "wait" end
                    if (simNow - ctx.data.p0Sim0) < 1.2 then return "wait" end
                    local pp = pl:GetWorldPosition()
                    ctx.data.p0StagePos = Vector4.new(pp.x, pp.y, pp.z, 1.0)
                    ctx.data.p0StageYaw = pl:GetWorldYaw()
                    return "done", string.format("Stage settled at (%.1f,%.1f,%.1f)", pp.x, pp.y, pp.z)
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
                    if spd <= 0.35 then
                        if not st.stoppedSince then st.stoppedSince = ctx.stepElapsed end
                    else
                        st.stoppedSince = nil
                    end
                    local settled = st.stoppedSince and ((ctx.stepElapsed - st.stoppedSince) >= 0.45)
                    if settled or (ctx.stepElapsed - st.tPark) >= 3.5 then
                        Game.GetTeleportationFacility():Teleport(pl, ctx.data.p0StagePos, EulerAngles.new(0.0, 0.0, ctx.data.p0StageYaw or 0.0))
                        -- Pass kitIdx = -1 so ZERO artificial ScheduleAppearanceChange occurs (tests exact organic V-key summon!)
                        garageSys:StageShowcaseVehicle(v, 1, -1, 4.5, 95.0)
                        st.phase = "stage_settle"
                        st.tStage = ctx.stepElapsed
                        st.nearSince = nil
                        st.lastRetry = ctx.stepElapsed
                    end
                    return "wait"
                elseif st.phase == "stage_settle" then
                    local v = st.veh
                    if not v or not v:IsAttached() then return "abort", "Summoned MaiMai detached during stage" end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    local vp = v:GetWorldPosition()
                    local pp = pl:GetWorldPosition()
                    local dist2D = math.sqrt((vp.x - pp.x)^2 + (vp.y - pp.y)^2)
                    -- Guard against Patch 2.51 >60m wheel distance-LOD culling if summon AI ignored initial teleport
                    if dist2D > 10.0 then
                        st.nearSince = nil
                        if (ctx.stepElapsed - (st.lastRetry or 0)) >= 0.5 then
                            st.lastRetry = ctx.stepElapsed
                            Game.GetTeleportationFacility():Teleport(pl, ctx.data.p0StagePos, EulerAngles.new(0.0, 0.0, ctx.data.p0StageYaw or 0.0))
                            garageSys:StageShowcaseVehicle(v, 1, -1, 4.5, 95.0)
                        end
                        if (ctx.stepElapsed - st.tStage) < 6.0 then return "wait" end
                    else
                        if not st.nearSince then st.nearSince = ctx.stepElapsed end
                        if (ctx.stepElapsed - st.nearSince) < 1.1 then return "wait" end
                    end
                    local isPl = false
                    pcall(function() isPl = v:IsPlayerVehicle() end)
                    local snap = snapshotVehicleWheels(v, "Vehicle.v_standard2_makigai_maimai_player[VS]", 1)
                    snap.isPlayerVehicle = isPl
                    snap.playerDistM = dist2D
                    ctx.data.p0Diag.maimai_vs_player = snap
                    st.vsSnap = snap
                    st.summary = snap.summary .. string.format(" isPlayerVeh=%s dist=%.1fm", tostring(isPl), dist2D)
                    aimWheelCloseUp(pl, v, anchorsFL, 1.25, 0.22, -1.24, 44.0)
                    st.phase = "frame_wait"
                    st.tFrame = ctx.stepElapsed
                    return "wait"
                else
                    if (ctx.stepElapsed - st.tFrame) < 0.6 then return "wait" end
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
end
