-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (universal_wheel_size_probes)
-- Loaded via loadfile("scenarios/universal_wheel_size_probes.lua") by scenarios.lua.
-- Covers Step 0 runtime visualScale feasibility gate and Path A1 universal wheel-size / 50-60 mph wheelie probe.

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
        camDist = camDist or 2.05
        fwdBias = fwdBias or 0.14
        fovDeg = fovDeg or 54.0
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
                -- Aim slightly above hub center so full wheel (top to bottom), fender arch clearance,
                -- and tire-to-ground contact patch all sit cleanly centered inside 16:9 horizontal FOV.
                local targetZ = wp.z + 0.08
                local useDropZ = eyeDropZ
                if useDropZ == nil then
                    useDropZ = math.max(-1.18, math.min(-0.65, targetZ - (cz + 1.60)))
                end
                cam:SetLocalPosition(Vector4.new(0.0, 0.0, useDropZ, 0.0))
                local eyeZ = cz + 1.60 + useDropZ
                local hDist = math.max(0.25, math.sqrt(dx * dx + dy * dy))
                local pitchRad = math.atan2(targetZ - eyeZ, hDist)
                local hp = pitchRad * 0.5
                cam:SetLocalOrientation(Quaternion.new(math.sin(hp), 0.0, 0.0, math.cos(hp)))
                cam:SetFOV(fovDeg)
                helpers.markFppCameraDirty()
                camOk = true
            end
        end)
        return wp, camOk
    end

    -- =========================================================================
    -- Step 0 Zero-Deploy Feasibility Gate: Runtime visualScale on Patch 2.51
    -- Tests 0.85x / 1.00x / 1.12x YZ scaling (X invariant) across:
    --   (A) MaiMai custom rim_2 + tsw_thick (plain, Toggle, Toggle+TempHide) & spinner_5
    --   (B) MaiMai vanilla stock wheel_fl_02 + tire_01_fl_a
    --   (C) Javelina (hasTier1w: false) vanilla stock wheel + tire
    -- =========================================================================
    register("probe_step0_runtime_wheel_scale", function(helpers, params)
        local name = "probe_step0_runtime_wheel_scale"
        local function compInfo(v, cname)
            local c = v:FindComponentByName(CName.new(cname))
            if not c then return nil end
            local cls = "?"
            pcall(function()
                local cn = c:GetClassName()
                cls = (cn and cn.value) and tostring(cn.value) or tostring(cn)
            end)
            local en = nil
            pcall(function() en = c:IsEnabled() end)
            local okVs, vs = pcall(function() return c.visualScale end)
            local vsTbl = (okVs and vs) and { x = vs.x, y = vs.y, z = vs.z } or nil
            local hasSls = false
            pcall(function() hasSls = (type(c.SetLocalScale) == "function") end)
            local wp = tryWorldPosFromComp(c)
            return { comp = c, name = cname, className = cls, enabled = en, vs = vsTbl, hasSetLocalScale = hasSls, worldPos = wp }
        end

        local function fmtVs(vs)
            if not vs then return "nil" end
            return string.format("%.4f,%.4f,%.4f", vs.x, vs.y, vs.z)
        end

        local function findFirstEnabled(v, names)
            for _, cn in ipairs(names) do
                local info = compInfo(v, cn)
                if info and info.enabled == true then return info end
            end
            for _, cn in ipairs(names) do
                local info = compInfo(v, cn)
                if info then return info end
            end
            return nil
        end

        local function makeScaleStep(stepName, vehKey, targetSpecsFn, mul, mode, logTag)
            -- mode: "plain" | "toggle" | "toggle_hide"
            return {
                name = stepName,
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local v = ctx.data[vehKey]
                    if not v or not v:IsAttached() then return "abort", "Missing vehicle " .. vehKey end
                    local stKey = "sc_" .. stepName
                    local st = ctx.data[stKey]
                    local specs = targetSpecsFn(ctx, v)
                    if not specs or #specs == 0 then return "abort", stepName .. ": no target components" end
                    if not st then
                        st = { phase = 0, t0 = ctx.stepElapsed }
                        ctx.data[stKey] = st
                        if mode == "plain" then
                            local res = {}
                            for _, sp in ipairs(specs) do
                                local c = v:FindComponentByName(CName.new(sp.name))
                                if c and sp.baseVs then
                                    local okW, errW = pcall(function()
                                        c.visualScale = Vector3.new(sp.baseVs.x, sp.baseVs.y * mul, sp.baseVs.z * mul)
                                    end)
                                    local okR, vsA = pcall(function() return c.visualScale end)
                                    local okSls = false
                                    if sp.trySls then
                                        okSls = pcall(function() c:SetLocalScale(Vector4.new(sp.baseVs.x, sp.baseVs.y * mul, sp.baseVs.z * mul, 1.0)) end)
                                    end
                                    table.insert(res, string.format("%s(w=%s err=%s after=%s sls=%s en=%s)",
                                        sp.name, tostring(okW), tostring(errW),
                                        (okR and vsA) and fmtVs(vsA) or "nil", tostring(okSls), tostring(c:IsEnabled())))
                                end
                            end
                            st.phase = 2
                            st.tDone = ctx.stepElapsed
                            st.summary = table.concat(res, "; ")
                            return "wait"
                        else
                            -- Phase 0: disable first on frame N so engine tears down render proxy
                            for _, sp in ipairs(specs) do
                                local c = v:FindComponentByName(CName.new(sp.name))
                                if c then
                                    pcall(function() c:Toggle(false) end)
                                    if mode == "toggle_hide" then
                                        pcall(function() c:TemporaryHide(true) end)
                                    end
                                end
                            end
                            st.phase = 1
                            st.tOff = ctx.stepElapsed
                            return "wait"
                        end
                    end
                    if st.phase == 1 then
                        if (ctx.stepElapsed - st.tOff) < 0.20 then return "wait" end
                        local res = {}
                        for _, sp in ipairs(specs) do
                            local c = v:FindComponentByName(CName.new(sp.name))
                            if c and sp.baseVs then
                                local okW, errW = pcall(function()
                                    c.visualScale = Vector3.new(sp.baseVs.x, sp.baseVs.y * mul, sp.baseVs.z * mul)
                                end)
                                pcall(function() c:Toggle(true) end)
                                if mode == "toggle_hide" then
                                    pcall(function() c:TemporaryHide(false) end)
                                end
                                local okR, vsA = pcall(function() return c.visualScale end)
                                table.insert(res, string.format("%s(w=%s err=%s after=%s en=%s)",
                                    sp.name, tostring(okW), tostring(errW),
                                    (okR and vsA) and fmtVs(vsA) or "nil", tostring(c:IsEnabled())))
                            end
                        end
                        st.phase = 2
                        st.tDone = ctx.stepElapsed
                        st.summary = table.concat(res, "; ")
                        return "wait"
                    end
                    if (ctx.stepElapsed - st.tDone) < 0.55 then return "wait" end
                    -- Re-read after settle
                    local post = {}
                    for _, sp in ipairs(specs) do
                        local inf = compInfo(v, sp.name)
                        if inf then
                            table.insert(post, string.format("%s[cls=%s en=%s vs=%s]",
                                sp.name, inf.className, tostring(inf.enabled), fmtVs(inf.vs)))
                        end
                    end
                    local line = string.format("%s(mul=%.2f mode=%s): %s | post: %s",
                        logTag, mul, mode, tostring(st.summary), table.concat(post, "; "))
                    table.insert(ctx.data.step0Log, line)
                    return "done", line
                end
            }
        end

        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prep_step0_stage",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    stateSys:ResetSlotCustomFacts(1)
                    stateSys:ResetSlotCustomFacts(15)
                    garageSys:DespawnShowcaseVehicle(1)
                    local stray = garageSys:GetLastAttachedVehicle()
                    if stray and stray:IsAttached() then despawnDirect(stray) end
                    garageSys:PrepareShowcaseLotStage()
                    garageSys:SetShowcaseTime(13, 30)
                    ctx.data.step0Log = {}
                    return "done", "Step 0 daylight lot stage requested"
                end
            },
            helpers.waitGameplayReadyStep("wait_post_stage_s0", 2.0),
            makePostStageSettleStep(helpers, "settle_stage_s0", "s0Stage"),
            {
                name = "hide_hud_s0",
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
            -- Part A: MaiMai custom rim_2 + tsw_thick
            {
                name = "s0_spawn_maimai_custom",
                timeoutSec = 22.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.mm1Eid then
                        local eid, err = spawnDirectCar(pl, "Vehicle.v_standard2_makigai_maimai_player", ctx.data.s0StagePos, ctx.data.s0StageYaw)
                        if not eid then return "abort", err end
                        ctx.data.mm1Eid = eid
                        return "wait"
                    end
                    local v = Game.FindEntityByID(ctx.data.mm1Eid)
                    if not v or not v:IsAttached() then return "wait" end
                    ctx.data.mm1Veh = v
                    if not ctx.data.mm1AttachT then
                        ctx.data.mm1AttachT = ctx.stepElapsed
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(60.0)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mm1AttachT) < 0.90 then return "wait" end
                    if not ctx.data.mm1Tuned then
                        ctx.data.mm1Tuned = true
                        garageSys:StageShowcaseVehicle(v, 1, -1, 4.6, 95.0)
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(60.0)
                        garageSys:SetTuneRimStyle(v, 1, 2)
                        garageSys:SetTuneTireSidewall(v, 1, 2)
                        ctx.data.mm1TuneT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mm1TuneT) < 0.85 then return "wait" end
                    local r2 = compInfo(v, "cb2079_rim_2_std_fl")
                    local t2 = compInfo(v, "cb2079_tsw_thick_std_fl")
                    if not r2 or not r2.enabled or not t2 or not t2.enabled then
                        return "abort", string.format("MaiMai custom comps not enabled: r2=%s t2=%s", tostring(r2 and r2.enabled), tostring(t2 and t2.enabled))
                    end
                    ctx.data.mmCustSpecs = {
                        { name = "cb2079_rim_2_std_fl", baseVs = r2.vs, trySls = true },
                        { name = "cb2079_tsw_thick_std_fl", baseVs = t2.vs, trySls = true },
                    }
                    if not ctx.data.mm1Framed then
                        ctx.data.mm1Framed = true
                        aimWheelCloseUp(helpers, pl, v, "cb2079_rim_2_std_fl", 1.24, 0.16, -1.24, 44.0)
                        ctx.data.mm1FT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mm1FT) < 0.65 then return "wait" end
                    local line = string.format("MM_CUST_BASE: rim2[cls=%s vs=%s sls=%s] thick[cls=%s vs=%s sls=%s]",
                        r2.className, fmtVs(r2.vs), tostring(r2.hasSetLocalScale),
                        t2.className, fmtVs(t2.vs), tostring(t2.hasSetLocalScale))
                    table.insert(ctx.data.step0Log, line)
                    return "done", line
                end
            },
            helpers.requestScreenshotStep(name, "s0_01_mm_cust_100", { requireCapture = true }),
            makeScaleStep("s0_mm_cust_085_plain", "mm1Veh", function(ctx) return ctx.data.mmCustSpecs end, 0.85, "plain", "MM_CUST_085_PLAIN"),
            helpers.requestScreenshotStep(name, "s0_02_mm_cust_085_plain", { requireCapture = true }),
            makeScaleStep("s0_mm_cust_085_tog", "mm1Veh", function(ctx) return ctx.data.mmCustSpecs end, 0.85, "toggle", "MM_CUST_085_TOG"),
            helpers.requestScreenshotStep(name, "s0_03_mm_cust_085_tog", { requireCapture = true }),
            makeScaleStep("s0_mm_cust_112_toghide", "mm1Veh", function(ctx) return ctx.data.mmCustSpecs end, 1.12, "toggle_hide", "MM_CUST_112_TOGHIDE"),
            helpers.requestScreenshotStep(name, "s0_04_mm_cust_112_toghide", { requireCapture = true }),
            -- Spinner (rim_5 + spinner_5 + tsw_thick) at 1.12x
            {
                name = "s0_mm_switch_spinner_112",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.mm1Veh
                    if not garageSys or not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    if not ctx.data.spInit then
                        ctx.data.spInit = true
                        -- Restore rim_2 & thick to 1.00x before switching
                        for _, sp in ipairs(ctx.data.mmCustSpecs or {}) do
                            local c = v:FindComponentByName(CName.new(sp.name))
                            if c and sp.baseVs then
                                pcall(function() c.visualScale = Vector3.new(sp.baseVs.x, sp.baseVs.y, sp.baseVs.z) end)
                            end
                        end
                        garageSys:SetTuneRimStyle(v, 1, 5)
                        garageSys:SetTuneSpinnerStyle(v, 1, 1)
                        garageSys:SetTuneTireSidewall(v, 1, 2)
                        ctx.data.spT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.spT) < 0.75 then return "wait" end
                    local r5 = compInfo(v, "cb2079_rim_5_std_fl")
                    local s5 = compInfo(v, "cb2079_spinner_5_std_fl")
                    local t2 = compInfo(v, "cb2079_tsw_thick_std_fl")
                    if not r5 or not r5.enabled or not s5 or not s5.enabled or not t2 or not t2.enabled then
                        return "abort", string.format("Spinner comps OFF: r5=%s s5=%s t2=%s", tostring(r5 and r5.enabled), tostring(s5 and s5.enabled), tostring(t2 and t2.enabled))
                    end
                    ctx.data.mmSpinSpecs = {
                        { name = "cb2079_rim_5_std_fl", baseVs = r5.vs },
                        { name = "cb2079_spinner_5_std_fl", baseVs = s5.vs },
                        { name = "cb2079_tsw_thick_std_fl", baseVs = t2.vs },
                    }
                    local line = string.format("MM_SPIN_BASE: r5=%s s5=%s t2=%s", fmtVs(r5.vs), fmtVs(s5.vs), fmtVs(t2.vs))
                    table.insert(ctx.data.step0Log, line)
                    return "done", line
                end
            },
            makeScaleStep("s0_mm_spin_112_tog", "mm1Veh", function(ctx) return ctx.data.mmSpinSpecs end, 1.12, "toggle", "MM_SPIN_112_TOG"),
            helpers.requestScreenshotStep(name, "s0_05_mm_spin_112_tog", { requireCapture = true }),
            -- Part B: Fresh MaiMai vanilla stock wheel_fl_02 + tire_01_fl_a
            {
                name = "s0_spawn_maimai_stock",
                timeoutSec = 22.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not pl then return "abort", "Missing systems" end
                    if ctx.data.mm1Veh then despawnDirect(ctx.data.mm1Veh); ctx.data.mm1Veh = nil end
                    if not ctx.data.mm2Reset then
                        ctx.data.mm2Reset = true
                        stateSys:ResetSlotCustomFacts(1)
                        helpers.resetFppCamera()
                        Game.GetTeleportationFacility():Teleport(pl, ctx.data.s0StagePos, EulerAngles.new(0.0, 0.0, ctx.data.s0StageYaw))
                        ctx.data.mm2ResetT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mm2ResetT) < 0.35 then return "wait" end
                    if not ctx.data.mm2Eid then
                        local eid, err = spawnDirectCar(pl, "Vehicle.v_standard2_makigai_maimai_player", ctx.data.s0StagePos, ctx.data.s0StageYaw)
                        if not eid then return "abort", err end
                        ctx.data.mm2Eid = eid
                        return "wait"
                    end
                    local v = Game.FindEntityByID(ctx.data.mm2Eid)
                    if not v or not v:IsAttached() then return "wait" end
                    ctx.data.mm2Veh = v
                    if not ctx.data.mm2AttachT then
                        ctx.data.mm2AttachT = ctx.stepElapsed
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(60.0)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mm2AttachT) < 1.0 then return "wait" end
                    if not ctx.data.mm2Staged then
                        ctx.data.mm2Staged = true
                        garageSys:StageShowcaseVehicle(v, 1, -1, 4.6, 95.0)
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(60.0)
                        ctx.data.mm2StageT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mm2StageT) < 0.45 then return "wait" end
                    local w = findFirstEnabled(v, { "wheel_fl_02", "wheel_01_fl_a", "wheel_fl_01" })
                    local t = findFirstEnabled(v, { "tire_01_fl_a", "tire_01_fl", "tire_fl_01" })
                    if (not w or not w.enabled or not t or not t.enabled) and (ctx.stepElapsed - ctx.data.mm2StageT) < 2.2 then
                        return "wait"
                    end
                    if not w or not w.enabled or not t or not t.enabled then
                        return "abort", string.format("MaiMai stock wheel/tire OFF: w=%s t=%s", tostring(w and w.enabled), tostring(t and t.enabled))
                    end
                    ctx.data.mmStockSpecs = {
                        { name = w.name, baseVs = w.vs, trySls = true },
                        { name = t.name, baseVs = t.vs, trySls = true },
                    }
                    if not ctx.data.mm2Framed then
                        ctx.data.mm2Framed = true
                        aimWheelCloseUp(helpers, pl, v, w.name, 1.24, 0.16, -1.24, 44.0)
                        ctx.data.mm2FT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mm2FT) < 0.65 then return "wait" end
                    local line = string.format("MM_STOCK_BASE: %s[cls=%s vs=%s sls=%s] %s[cls=%s vs=%s sls=%s]",
                        w.name, w.className, fmtVs(w.vs), tostring(w.hasSetLocalScale),
                        t.name, t.className, fmtVs(t.vs), tostring(t.hasSetLocalScale))
                    table.insert(ctx.data.step0Log, line)
                    return "done", line
                end
            },
            helpers.requestScreenshotStep(name, "s0_06_mm_stock_100", { requireCapture = true }),
            makeScaleStep("s0_mm_stock_085_tog", "mm2Veh", function(ctx) return ctx.data.mmStockSpecs end, 0.85, "toggle", "MM_STOCK_085_TOG"),
            helpers.requestScreenshotStep(name, "s0_07_mm_stock_085", { requireCapture = true }),
            makeScaleStep("s0_mm_stock_112_toghide", "mm2Veh", function(ctx) return ctx.data.mmStockSpecs end, 1.12, "toggle_hide", "MM_STOCK_112_TOGHIDE"),
            helpers.requestScreenshotStep(name, "s0_08_mm_stock_112", { requireCapture = true }),
            -- Part C: Slot 15 Javelina (hasTier1w: false) vanilla stock wheel + tire
            {
                name = "s0_spawn_javelina_stock",
                timeoutSec = 22.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing systems" end
                    if ctx.data.mm2Veh then despawnDirect(ctx.data.mm2Veh); ctx.data.mm2Veh = nil end
                    if not ctx.data.javReset then
                        ctx.data.javReset = true
                        helpers.resetFppCamera()
                        Game.GetTeleportationFacility():Teleport(pl, ctx.data.s0StagePos, EulerAngles.new(0.0, 0.0, ctx.data.s0StageYaw))
                        ctx.data.javResetT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.javResetT) < 0.35 then return "wait" end
                    if not ctx.data.javEid then
                        local eid, err = spawnDirectCar(pl, "Vehicle.v_sport2_quadra_type66_nomad_player", ctx.data.s0StagePos, ctx.data.s0StageYaw)
                        if not eid then return "abort", err end
                        ctx.data.javEid = eid
                        return "wait"
                    end
                    local v = Game.FindEntityByID(ctx.data.javEid)
                    if not v or not v:IsAttached() then return "wait" end
                    ctx.data.javVeh = v
                    if not ctx.data.javAttachT then
                        ctx.data.javAttachT = ctx.stepElapsed
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(60.0)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.javAttachT) < 1.0 then return "wait" end
                    if not ctx.data.javStaged then
                        ctx.data.javStaged = true
                        garageSys:StageShowcaseVehicle(v, 15, -1, 5.5, 95.0)
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(60.0)
                        ctx.data.javStageT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.javStageT) < 0.45 then return "wait" end
                    local w = findFirstEnabled(v, { "wheel_01_fl_a", "wheel_02_fl_a", "wheel_fl_01", "wheel_fl_02", "wheel_fl_03", "wheel_01_fl" })
                    local t = findFirstEnabled(v, { "tire_01_fl_a", "tire_02_fl_a", "tire_01_fl", "tire_fl_01" })
                    if (not w or not w.enabled or not t or not t.enabled) and (ctx.stepElapsed - ctx.data.javStageT) < 2.2 then
                        return "wait"
                    end
                    if not w or not w.enabled or not t or not t.enabled then
                        return "abort", string.format("Javelina stock wheel/tire OFF: w=%s t=%s", tostring(w and w.name), tostring(t and t.name))
                    end
                    ctx.data.javStockSpecs = {
                        { name = w.name, baseVs = w.vs, trySls = true },
                        { name = t.name, baseVs = t.vs, trySls = true },
                    }
                    if not ctx.data.javFramed then
                        ctx.data.javFramed = true
                        aimWheelCloseUp(helpers, pl, v, w.name, 1.58, 0.22, -1.10, 46.0)
                        ctx.data.javFT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.javFT) < 0.65 then return "wait" end
                    local line = string.format("JAV_STOCK_BASE: %s[cls=%s vs=%s sls=%s] %s[cls=%s vs=%s sls=%s]",
                        w.name, w.className, fmtVs(w.vs), tostring(w.hasSetLocalScale),
                        t.name, t.className, fmtVs(t.vs), tostring(t.hasSetLocalScale))
                    table.insert(ctx.data.step0Log, line)
                    return "done", line
                end
            },
            helpers.requestScreenshotStep(name, "s0_09_jav_stock_100", { requireCapture = true }),
            makeScaleStep("s0_jav_stock_085_tog", "javVeh", function(ctx) return ctx.data.javStockSpecs end, 0.85, "toggle", "JAV_STOCK_085_TOG"),
            helpers.requestScreenshotStep(name, "s0_10_jav_stock_085", { requireCapture = true }),
            makeScaleStep("s0_jav_stock_112_toghide", "javVeh", function(ctx) return ctx.data.javStockSpecs end, 1.12, "toggle_hide", "JAV_STOCK_112_TOGHIDE"),
            helpers.requestScreenshotStep(name, "s0_11_jav_stock_112", { requireCapture = true }),
            {
                name = "cleanup_step0",
                fn = function(ctx, _)
                    helpers.resetFppCamera()
                    helpers.setHudHidden(false)
                    despawnDirect(ctx.data.mm1Veh)
                    despawnDirect(ctx.data.mm2Veh)
                    despawnDirect(ctx.data.javVeh)
                    ctx.data.mm1Veh = nil; ctx.data.mm2Veh = nil; ctx.data.javVeh = nil
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if stateSys then
                        stateSys:ResetSlotCustomFacts(1)
                        stateSys:ResetSlotCustomFacts(15)
                    end
                    return "done", "Step 0 complete: " .. table.concat(ctx.data.step0Log or {}, " || ")
                end
            }
        }
    end)

    -- =========================================================================
    -- Focused Verification Probe: Path A1 Universal Wheel Size + #1708 Matrix Fixes
    -- Uses 100% open sunlit flat GIM top deck (-2263.2,-1962.3,27.26, 11:30 midday sun
    -- directly on FL wheel face) + fixed full-wheel aimWheelCloseUp framing.
    -- =========================================================================
    register("probe_universal_wheel_size", function(helpers, params)
        local name = "probe_universal_wheel_size"

        local function isCompOn(v, cname)
            local c = v:FindComponentByName(CName.new(cname))
            return c ~= nil and c:IsEnabled() == true
        end

        local function getCompVsY(v, cname)
            local c = v:FindComponentByName(CName.new(cname))
            if not c then return nil, false end
            local ok, vs = pcall(function() return c.visualScale end)
            return (ok and vs) and vs.y or nil, (c:IsEnabled() == true)
        end

        local function findFirstEnabledName(v, cands)
            for _, cn in ipairs(cands) do
                if isCompOn(v, cn) then return cn end
            end
            for _, cn in ipairs(cands) do
                if v:FindComponentByName(CName.new(cn)) ~= nil then return cn end
            end
            return nil
        end

        local function raycastHit(fromPos, toPos, grpName)
            local sqs = Game.GetSpatialQueriesSystem()
            if not sqs or type(sqs.SyncRaycastByCollisionGroup) ~= "function" then return false, nil end
            local ok, hit, tr = pcall(function()
                return sqs:SyncRaycastByCollisionGroup(fromPos, toPos, CName.new(grpName), false, false)
            end)
            if ok and hit == true and tr ~= nil and tr.position then
                return true, { x = tr.position.x, y = tr.position.y, z = tr.position.z }
            end
            return false, nil
        end

        local function findOpenSunlitSpot(fallbackPos)
            -- Check open sunlit Pacifica GIM main lot pads (far from overpass/canopy) with upward sky raycast (+1.5m -> +48m)
            local cands = {
                { x = -2278.2, y = -1992.3, z = 20.6 },
                { x = -2292.0, y = -1992.3, z = 20.6 },
                { x = -2278.2, y = -2008.0, z = 20.6 },
                { x = -2292.0, y = -2008.0, z = 20.6 },
                { x = -2263.2, y = -1992.3, z = 20.6 },
                { x = fallbackPos.x, y = fallbackPos.y, z = fallbackPos.z },
            }
            for _, c in ipairs(cands) do
                local gHit, gPos = raycastHit(Vector4.new(c.x, c.y, c.z + 12.0, 1.0), Vector4.new(c.x, c.y, c.z - 12.0, 1.0), "Static")
                if not gHit then
                    gHit, gPos = raycastHit(Vector4.new(c.x, c.y, c.z + 12.0, 1.0), Vector4.new(c.x, c.y, c.z - 12.0, 1.0), "Terrain")
                end
                if gHit and gPos then
                    -- Verify 5-point open sky (+1.5m -> +48m) so zero overpass/canopy casts shadow on the car
                    local skyClear = true
                    local checks = { {0, 0}, {3, 0}, {-3, 0}, {0, 3}, {0, -3} }
                    for _, off in ipairs(checks) do
                        local shS = raycastHit(
                            Vector4.new(gPos.x + off[1], gPos.y + off[2], gPos.z + 1.5, 1.0),
                            Vector4.new(gPos.x + off[1], gPos.y + off[2], gPos.z + 48.0, 1.0),
                            "Static"
                        )
                        if shS then skyClear = false; break end
                    end
                    if skyClear then
                        return Vector4.new(gPos.x, gPos.y, gPos.z + 0.15, 1.0), true
                    end
                end
            end
            return fallbackPos, false
        end

        local function spawnAtSunlitSpot(pl, recStr, lotPos)
            -- Orient car facing West (Yaw = +90 deg) so FL left-hand wheel faces SOUTH directly into 11:30 midday sun!
            local carYaw = 90.0
            local halfY = math.rad(carYaw) * 0.5
            local xf = WorldTransform.new()
            WorldTransform.SetPosition(xf, Vector4.new(lotPos.x, lotPos.y, lotPos.z + 0.15, 1.0))
            WorldTransform.SetOrientation(xf, Quaternion.new(0.0, 0.0, math.sin(halfY), math.cos(halfY)))
            if not exEntitySpawner or not exEntitySpawner.SpawnRecord then
                return nil, "exEntitySpawner unavailable"
            end
            local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord(recStr, xf) end)
            if not ok or not eid then return nil, "Failed spawning " .. tostring(recStr) end
            return eid, nil
        end

        local function getRigPitchDeg(v)
            local dr = v:FindComponentByName(CName.new("deformation_rig"))
            if not dr then return nil end
            local ok, q = pcall(function() return dr:GetLocalOrientation() end)
            if not ok or not q then return nil end
            return math.deg(2.0 * math.atan2(q.i, q.r))
        end

        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prep_sunlit_lot",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    stateSys:ResetSlotCustomFacts(1)
                    stateSys:ResetSlotCustomFacts(3)
                    stateSys:ResetSlotCustomFacts(15)
                    garageSys:DespawnShowcaseVehicle(1)
                    garageSys:DespawnShowcaseVehicle(3)
                    local stray = garageSys:GetLastAttachedVehicle()
                    if stray and stray:IsAttached() then despawnDirect(stray) end
                    garageSys:PrepareShowcaseLotStage()
                    garageSys:SetShowcaseTime(11, 30)
                    ctx.data.wszLogs = {}
                    return "done", "Requested Pacifica GIM showcase sector (11:30 midday sun)"
                end
            },
            helpers.waitGameplayReadyStep("wait_post_lot_tp", 2.0),
            makePostStageSettleStep(helpers, "settle_lot_sector", "rawLot"),
            {
                name = "pick_open_sunlit_pad_and_hide_hud",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.sunPadPicked then
                        ctx.data.sunPadPicked = true
                        -- Now that Pacifica static collision is fully streamed, re-call PrepareShowcaseLotStage()
                        -- so V lands squarely ON TOP of the verified sunlit open-sky GIM concrete deck (-2263.2,-1962.3,27.26)
                        -- (preventing the cross-city stream-in drop onto the lower overpass road at z=11.59).
                        garageSys:PrepareShowcaseLotStage()
                        garageSys:SetShowcaseTime(11, 30)
                        ctx.data.sunPadT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.sunPadT) < 0.7 then return "wait" end
                    if not ctx.data.sunLotPos then
                        local pp = pl:GetWorldPosition()
                        if pp.z < 26.0 or pp.z > 29.5 then
                            return "abort", string.format("Did not land on open-sky Pacifica GIM top deck (got z=%.2f, expected 26.0..29.5)", pp.z)
                        end
                        ctx.data.sunLotPos = Vector4.new(pp.x, pp.y, pp.z, 1.0)
                        ctx.data.sunSkyOk = true
                        -- Place player 4.5m South of car pad looking North
                        Game.GetTeleportationFacility():Teleport(
                            pl,
                            Vector4.new(pp.x, pp.y - 4.5, pp.z + 0.10, 1.0),
                            EulerAngles.new(0.0, 0.0, 0.0)
                        )
                        ctx.data.sunStepT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.sunStepT) < 0.45 then return "wait" end
                    local okHud, rootHops, hudSysForced = helpers.setHudHidden(true)
                    if okHud ~= true or hudSysForced ~= true or (rootHops or 0) <= 0 then
                        if ctx.stepElapsed < 5.0 then return "wait" end
                        return "abort", string.format("HUD hide failed: ok=%s hops=%s forced=%s", tostring(okHud), tostring(rootHops), tostring(hudSysForced))
                    end
                    return "done", string.format("Open sunlit GIM top deck ready (%.1f,%.1f,%.2f skyClear=%s hops=%d)",
                        ctx.data.sunLotPos.x, ctx.data.sunLotPos.y, ctx.data.sunLotPos.z, tostring(ctx.data.sunSkyOk), rootHops)
                end
            },
            -- Part 1: Player MaiMai (slot 1) unlinked + THICK + custom rim (rs=2) via real ECU actions (44,45,29,30,25)
            {
                name = "mm_ecu_unlinked_thick_rs2_small",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local pl = Game.GetPlayer()
                    if not garageSys or not uiSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.mmEid then
                        local eid, err = spawnAtSunlitSpot(pl, "Vehicle.v_standard2_makigai_maimai_player", ctx.data.sunLotPos)
                        if not eid then return "abort", err end
                        ctx.data.mmEid = eid
                        return "wait"
                    end
                    local v = Game.FindEntityByID(ctx.data.mmEid)
                    if not v or not v:IsAttached() then return "wait" end
                    ctx.data.mmVeh = v
                    if not ctx.data.mmSettled then
                        ctx.data.mmSettled = true
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(60.0)
                        ctx.data.mmSetT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mmSetT) < 0.9 then return "wait" end
                    if not ctx.data.mmEcuOpen then
                        if (not isCompOn(v, "wheel_fl_02") or not isCompOn(v, "wheel_bl_02") or not isCompOn(v, "tire_01_fl_a") or not isCompOn(v, "tire_01_bl_a"))
                           and (ctx.stepElapsed - ctx.data.mmSetT) < 3.0 then
                            return "wait"
                        end
                        ctx.data.mmEcuOpen = true
                        local r2c = v:FindComponentByName(CName.new("cb2079_rim_2_std_fl"))
                        local t2c = v:FindComponentByName(CName.new("cb2079_tsw_thick_std_fl"))
                        local r2b = v:FindComponentByName(CName.new("cb2079_rim_2_std_bl"))
                        if not r2c or not t2c or not r2b then return "abort", "MaiMai custom rim/thick comps missing" end
                        ctx.data.mmBaseRimY = r2c.visualScale.y
                        ctx.data.mmBaseTswY = t2c.visualScale.y
                        ctx.data.mmBaseRearRimY = r2b.visualScale.y
                        uiSys:OpenEcuLaptopForVehicle(v)
                        ctx.data.mmEcuT = ctx.stepElapsed
                        return "wait"
                    end
                    if not ctx.data.mmSmDone then
                        if not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() then
                            if (ctx.stepElapsed - ctx.data.mmEcuT) > 6.0 then return "abort", "ECU failed to open on MaiMai" end
                            return "wait"
                        end
                        ctx.data.mmSmDone = true
                        uiSys:InvokeEcuAction(1, 1, 0)  -- Tab 1 STANCE
                        uiSys:InvokeEcuAction(44, 1, 1) -- Unlink axles
                        uiSys:InvokeEcuAction(45, 0, 0) -- Edit FRONT axle
                        uiSys:InvokeEcuAction(29, 1, 2) -- Front THICK tire
                        uiSys:InvokeEcuAction(30, 1, 2) -- Front custom rim rs=2
                        uiSys:InvokeEcuAction(25, 1, 1) -- Front wheel size SMALL (0.85x)
                        uiSys:CloseEcuLaptop()
                        ctx.data.mmSmT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mmSmT) < 0.75 then return "wait" end
                    local rY, rOn = getCompVsY(v, "cb2079_rim_2_std_fl")
                    local tY, tOn = getCompVsY(v, "cb2079_tsw_thick_std_fl")
                    local rRatio = (rY and ctx.data.mmBaseRimY > 0.01) and (rY / ctx.data.mmBaseRimY) or -1
                    local tRatio = (tY and ctx.data.mmBaseTswY > 0.01) and (tY / ctx.data.mmBaseTswY) or -1
                    if not rOn or not tOn or math.abs(rRatio - 0.85) > 0.02 or math.abs(tRatio - 0.85) > 0.02 then
                        return "abort", string.format("MaiMai unlinked rs=2+thick SMALL failed: rOn=%s rRatio=%.3f tOn=%s tRatio=%.3f",
                            tostring(rOn), rRatio, tostring(tOn), tRatio)
                    end
                    if isCompOn(v, "cb2079_wheel_sm_fl") or isCompOn(v, "cb2079_tsw_thick_sm_fl") then
                        return "abort", "Legacy _sm_ comp leaked ON under Path A1!"
                    end
                    -- Rear must remain stock 1.00x (both rim AND tire ON, unlinked isolation)
                    if not isCompOn(v, "wheel_bl_02") or not isCompOn(v, "tire_01_bl_a") or garageSys:GetTuneRearWheelSize(v, 1) ~= 0 then
                        return "abort", string.format("MaiMai unlinked rear stock wheel/tire missing! wBl=%s tBl=%s rWs=%d",
                            tostring(isCompOn(v, "wheel_bl_02")), tostring(isCompOn(v, "tire_01_bl_a")), garageSys:GetTuneRearWheelSize(v, 1))
                    end
                    local wpSm = tryWorldPosFromComp(v:FindComponentByName(CName.new("cb2079_rim_2_std_fl")))
                    ctx.data.mmHubZSm = wpSm and wpSm.z or nil
                    if not ctx.data.mmSmFramed then
                        ctx.data.mmSmFramed = true
                        aimWheelCloseUp(helpers, pl, v, "cb2079_rim_2_std_fl", 1.95, 0.12, nil, 54.0)
                        ctx.data.mmSmFT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mmSmFT) < 0.6 then return "wait" end
                    return "done", string.format("MaiMai unlinked rs=2+thick SMALL PASS: rRatio=%.3f tRatio=%.3f hubZ=%.4f", rRatio, tRatio, ctx.data.mmHubZSm or -1)
                end
            },
            helpers.requestScreenshotStep(name, "wsz_01_mm_unlink_rs2_thick_sm", { requireCapture = true }),
            {
                name = "mm_ecu_unlinked_thick_rs2_stock",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.mmVeh
                    if not ctx.data.mmStdSet then
                        ctx.data.mmStdSet = true
                        garageSys:SetTuneAxleWheelSize(v, 1, 0, 0) -- Front STOCK (1.00x)
                        ctx.data.mmStdT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mmStdT) < 0.75 then return "wait" end
                    local rY, rOn = getCompVsY(v, "cb2079_rim_2_std_fl")
                    local tY, tOn = getCompVsY(v, "cb2079_tsw_thick_std_fl")
                    local rRatio = (rY and ctx.data.mmBaseRimY > 0.01) and (rY / ctx.data.mmBaseRimY) or -1
                    local tRatio = (tY and ctx.data.mmBaseTswY > 0.01) and (tY / ctx.data.mmBaseTswY) or -1
                    if not rOn or not tOn or math.abs(rRatio - 1.00) > 0.02 or math.abs(tRatio - 1.00) > 0.02 then
                        return "abort", string.format("MaiMai unlinked rs=2+thick STOCK failed: rOn=%s rRatio=%.3f tOn=%s tRatio=%.3f",
                            tostring(rOn), rRatio, tostring(tOn), tRatio)
                    end
                    if not isCompOn(v, "wheel_bl_02") or not isCompOn(v, "tire_01_bl_a") then
                        return "abort", "MaiMai unlinked rear stock wheel/tire turned OFF on Front STOCK!"
                    end
                    local wpStd = tryWorldPosFromComp(v:FindComponentByName(CName.new("cb2079_rim_2_std_fl")))
                    ctx.data.mmHubZStd = wpStd and wpStd.z or nil
                    return "done", string.format("MaiMai unlinked rs=2+thick STOCK PASS: rRatio=%.3f tRatio=%.3f hubZ=%.4f", rRatio, tRatio, ctx.data.mmHubZStd or -1)
                end
            },
            helpers.requestScreenshotStep(name, "wsz_02_mm_unlink_rs2_thick_std", { requireCapture = true }),
            {
                name = "mm_ecu_unlinked_thick_rs2_big",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.mmVeh
                    if not ctx.data.mmLgSet then
                        ctx.data.mmLgSet = true
                        garageSys:SetTuneAxleWheelSize(v, 1, 0, 2) -- Front BIG (1.12x)
                        ctx.data.mmLgT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mmLgT) < 0.75 then return "wait" end
                    local rY, rOn = getCompVsY(v, "cb2079_rim_2_std_fl")
                    local tY, tOn = getCompVsY(v, "cb2079_tsw_thick_std_fl")
                    local rRatio = (rY and ctx.data.mmBaseRimY > 0.01) and (rY / ctx.data.mmBaseRimY) or -1
                    local tRatio = (tY and ctx.data.mmBaseTswY > 0.01) and (tY / ctx.data.mmBaseTswY) or -1
                    if not rOn or not tOn or math.abs(rRatio - 1.12) > 0.02 or math.abs(tRatio - 1.12) > 0.02 then
                        return "abort", string.format("MaiMai unlinked rs=2+thick BIG failed: rOn=%s rRatio=%.3f tOn=%s tRatio=%.3f",
                            tostring(rOn), rRatio, tostring(tOn), tRatio)
                    end
                    if not isCompOn(v, "wheel_bl_02") or not isCompOn(v, "tire_01_bl_a") then
                        return "abort", "MaiMai unlinked rear stock wheel/tire turned OFF on Front BIG!"
                    end
                    local wpLg = tryWorldPosFromComp(v:FindComponentByName(CName.new("cb2079_rim_2_std_fl")))
                    ctx.data.mmHubZLg = wpLg and wpLg.z or nil
                    -- Monotonic zPreview ground-contact check: hub Z rises as tire grows (0.85 < 1.00 < 1.12)
                    if ctx.data.mmHubZSm and ctx.data.mmHubZStd and ctx.data.mmHubZLg then
                        if not (ctx.data.mmHubZSm < ctx.data.mmHubZStd - 0.015 and ctx.data.mmHubZStd < ctx.data.mmHubZLg - 0.012) then
                            return "abort", string.format("MaiMai hub Z not monotonic for zPreview ground contact: sm=%.4f std=%.4f lg=%.4f",
                                ctx.data.mmHubZSm, ctx.data.mmHubZStd, ctx.data.mmHubZLg)
                        end
                    end
                    return "done", string.format("MaiMai unlinked rs=2+thick BIG PASS: rRatio=%.3f tRatio=%.3f hubZ=(%.4f<%.4f<%.4f)",
                        rRatio, tRatio, ctx.data.mmHubZSm or -1, ctx.data.mmHubZStd or -1, ctx.data.mmHubZLg or -1)
                end
            },
            helpers.requestScreenshotStep(name, "wsz_03_mm_unlink_rs2_thick_lg", { requireCapture = true }),
            -- Part 2: Spinner at 1.12x + Bug #1 (rs=5->0 clears spinnerStyle) + Bug #2 (linked rs=2, ws=2 parity)
            {
                name = "mm_spinner_big_and_matrix_bugs",
                timeoutSec = 14.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.mmVeh
                    if not ctx.data.mmSpPhase then
                        ctx.data.mmSpPhase = "spin_big"
                        local r5c = v:FindComponentByName(CName.new("cb2079_rim_5_std_fl"))
                        local s5c = v:FindComponentByName(CName.new("cb2079_spinner_5_std_fl"))
                        ctx.data.mmBaseR5Y = r5c and r5c.visualScale.y or 0.6654
                        ctx.data.mmBaseS5Y = s5c and s5c.visualScale.y or 0.6654
                        garageSys:SetTuneAxleRimStyle(v, 1, 0, 5) -- auto-sets sp=1, keeps ws=2 BIG
                        ctx.data.mmSpT = ctx.stepElapsed
                        return "wait"
                    end
                    if ctx.data.mmSpPhase == "spin_big" then
                        if (ctx.stepElapsed - ctx.data.mmSpT) < 0.75 then return "wait" end
                        local r5Y, r5On = getCompVsY(v, "cb2079_rim_5_std_fl")
                        local s5Y, s5On = getCompVsY(v, "cb2079_spinner_5_std_fl")
                        if not r5On or not s5On or math.abs((r5Y / ctx.data.mmBaseR5Y) - 1.12) > 0.02 or math.abs((s5Y / ctx.data.mmBaseS5Y) - 1.12) > 0.02 then
                            return "abort", string.format("MaiMai spinner+barrel BIG 1.12x failed: r5On=%s(%.3f) s5On=%s(%.3f)",
                                tostring(r5On), r5Y and (r5Y / ctx.data.mmBaseR5Y) or -1, tostring(s5On), s5Y and (s5Y / ctx.data.mmBaseS5Y) or -1)
                        end
                        if not isCompOn(v, "wheel_bl_02") or not isCompOn(v, "tire_01_bl_a") then
                            return "abort", "MaiMai unlinked rear stock wheel/tire turned OFF on Front DUB spinner BIG!"
                        end
                        return "done", "MaiMai unlinked DUB spinner + barrel + thick BIG (1.12x) PASS"
                    end
                    return "wait"
                end
            },
            helpers.requestScreenshotStep(name, "wsz_04_mm_unlink_spin5_thick_lg", { requireCapture = true }),
            {
                name = "mm_bug1_rs0_clears_spinner_and_bug2_relink",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.mmVeh
                    if not ctx.data.b1Phase then
                        ctx.data.b1Phase = "revert_oem"
                        garageSys:SetTuneAxleRimStyle(v, 1, 0, 0) -- Revert to OEM STOCK -> MUST clear spinnerStyle=0!
                        ctx.data.b1T = ctx.stepElapsed
                        return "wait"
                    end
                    if ctx.data.b1Phase == "revert_oem" then
                        if (ctx.stepElapsed - ctx.data.b1T) < 0.75 then return "wait" end
                        local fSp = garageSys:GetTuneFrontSpinnerStyle(v, 1)
                        if fSp ~= 0 or isCompOn(v, "cb2079_spinner_5_std_fl") or isCompOn(v, "cb2079_rim_5_std_fl") or not isCompOn(v, "wheel_fl_02") then
                            return "abort", string.format("Bug #1 FAIL: rs=5->0 left spinner stuck! fSp=%d spOn=%s r5On=%s oemOn=%s",
                                fSp, tostring(isCompOn(v, "cb2079_spinner_5_std_fl")), tostring(isCompOn(v, "cb2079_rim_5_std_fl")), tostring(isCompOn(v, "wheel_fl_02")))
                        end
                        -- Now test Bug #2: Re-link axles with rs=2, sw=2, ws=2 -> both front & rear scale 1.12x & effWs==2
                        ctx.data.b1Phase = "relink_both"
                        garageSys:SetTuneAxleRimStyle(v, 1, 0, 2)
                        garageSys:SetTuneAxlesUnlinked(v, 1, false)
                        ctx.data.b1T = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.b1T) < 0.75 then return "wait" end
                    local effF = garageSys:GetEffectiveAxleWheelSize(v, 1, 0)
                    local effR = garageSys:GetEffectiveAxleWheelSize(v, 1, 1)
                    local fY, fOn = getCompVsY(v, "cb2079_rim_2_std_fl")
                    local rY, rOn = getCompVsY(v, "cb2079_rim_2_std_bl")
                    if effF ~= 2 or effR ~= 2 or not fOn or not rOn or math.abs((fY / ctx.data.mmBaseRimY) - 1.12) > 0.02 or math.abs((rY / ctx.data.mmBaseRearRimY) - 1.12) > 0.02 then
                        return "abort", string.format("Bug #2 FAIL: re-link rs=2+thick+BIG mismatch eff=(%d,%d) fOn=%s(%.3f) rOn=%s(%.3f)",
                            effF, effR, tostring(fOn), fY and (fY / ctx.data.mmBaseRimY) or -1, tostring(rOn), rY and (rY / ctx.data.mmBaseRearRimY) or -1)
                    end
                    return "done", "Bug #1 (rs=5->0 clears spinnerStyle=0 + OEM restored) & Bug #2 (re-link rs=2+thick+BIG both axles 1.12x) PASS"
                end
            },
            -- Part 3a: Any-Car Support — Slot 15 Javelina (hasTier1w: false) unlinked Small / Big on stock wheels & tires
            {
                name = "javelina_anycar_wheel_size_small",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if ctx.data.mmVeh then despawnDirect(ctx.data.mmVeh); ctx.data.mmVeh = nil end
                    if not ctx.data.javEid then
                        helpers.resetFppCamera()
                        local eid, err = spawnAtSunlitSpot(pl, "Vehicle.v_sport2_quadra_type66_nomad_player", ctx.data.sunLotPos)
                        if not eid then return "abort", err end
                        ctx.data.javEid = eid
                        return "wait"
                    end
                    local v = Game.FindEntityByID(ctx.data.javEid)
                    if not v or not v:IsAttached() then return "wait" end
                    ctx.data.javVeh = v
                    if not ctx.data.javSettled then
                        ctx.data.javSettled = true
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(60.0)
                        ctx.data.javSetT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.javSetT) < 1.0 then return "wait" end
                    if not ctx.data.javSmSet then
                        local wName = findFirstEnabledName(v, { "wheel_01_fl_a", "wheel_fl_01", "wheel_fl_02" })
                        local tName = findFirstEnabledName(v, { "tire_01_fl_a", "tire_01_fl", "tire_fl_01" })
                        local wRear = findFirstEnabledName(v, { "wheel_01_bl_a", "wheel_bl_01", "wheel_bl_02" })
                        if not wName or not tName or not wRear then
                            if (ctx.stepElapsed - ctx.data.javSetT) < 2.5 then return "wait" end
                            return "abort", "Javelina stock wheels not streamed"
                        end
                        local vc = v:GetVehicleComponent()
                        if not vc or not vc:Cb2079HasWheelSizeHardwareForAxle(false) or not vc:Cb2079HasWheelSizeHardwareForAxle(true) then
                            return "abort", "Javelina (hasTier1w:false) rejected by Cb2079HasWheelSizeHardwareForAxle!"
                        end
                        ctx.data.javWName = wName
                        ctx.data.javTName = tName
                        ctx.data.javWRear = wRear
                        ctx.data.javBaseWY = getCompVsY(v, wName)
                        ctx.data.javBaseTY = getCompVsY(v, tName)
                        ctx.data.javBaseWRY = getCompVsY(v, wRear)
                        ctx.data.javSmSet = true
                        garageSys:SetTuneAxlesUnlinked(v, 15, true)
                        garageSys:SetTuneAxleWheelSize(v, 15, 0, 1) -- Front SMALL (0.85x), Rear stays STOCK (1.00x)
                        ctx.data.javSmT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.javSmT) < 0.75 then return "wait" end
                    local wY, wOn = getCompVsY(v, ctx.data.javWName)
                    local tY, tOn = getCompVsY(v, ctx.data.javTName)
                    local wrY, wrOn = getCompVsY(v, ctx.data.javWRear)
                    if not wOn or not tOn or not wrOn
                       or math.abs((wY / ctx.data.javBaseWY) - 0.85) > 0.02
                       or math.abs((tY / ctx.data.javBaseTY) - 0.85) > 0.02
                       or math.abs((wrY / ctx.data.javBaseWRY) - 1.00) > 0.02 then
                        return "abort", string.format("Javelina unlinked SMALL failed: w=%.3f t=%.3f rear=%.3f",
                            wY and (wY / ctx.data.javBaseWY) or -1, tY and (tY / ctx.data.javBaseTY) or -1, wrY and (wrY / ctx.data.javBaseWRY) or -1)
                    end
                    if not ctx.data.javSmFramed then
                        ctx.data.javSmFramed = true
                        aimWheelCloseUp(helpers, pl, v, ctx.data.javWName, 2.25, 0.14, nil, 54.0)
                        ctx.data.javSmFT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.javSmFT) < 0.6 then return "wait" end
                    return "done", string.format("Javelina (hasTier1w:false) unlinked Front SMALL PASS: w=%.3f t=%.3f rear=%.3f",
                        wY / ctx.data.javBaseWY, tY / ctx.data.javBaseTY, wrY / ctx.data.javBaseWRY)
                end
            },
            helpers.requestScreenshotStep(name, "wsz_05_jav_stock_sm", { requireCapture = true }),
            {
                name = "javelina_anycar_wheel_size_big",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.javVeh
                    if not ctx.data.javLgSet then
                        ctx.data.javLgSet = true
                        garageSys:SetTuneAxleWheelSize(v, 15, 0, 2) -- Front BIG (1.12x)
                        ctx.data.javLgT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.javLgT) < 0.75 then return "wait" end
                    local wY, wOn = getCompVsY(v, ctx.data.javWName)
                    local tY, tOn = getCompVsY(v, ctx.data.javTName)
                    if not wOn or not tOn or math.abs((wY / ctx.data.javBaseWY) - 1.12) > 0.02 or math.abs((tY / ctx.data.javBaseTY) - 1.12) > 0.02 then
                        return "abort", string.format("Javelina Front BIG failed: w=%.3f t=%.3f",
                            wY and (wY / ctx.data.javBaseWY) or -1, tY and (tY / ctx.data.javBaseTY) or -1)
                    end
                    return "done", string.format("Javelina (hasTier1w:false) Front BIG PASS: w=%.3f t=%.3f", wY / ctx.data.javBaseWY, tY / ctx.data.javBaseTY)
                end
            },
            helpers.requestScreenshotStep(name, "wsz_06_jav_stock_lg", { requireCapture = true }),
            -- Part 3b: Non-owned Street/Traffic Car (slot < 0) ECU wheel size + Bug #3 ReapplyStreetTuneToVehicle
            {
                name = "street_car_wheel_size_and_reapply",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if ctx.data.javVeh then despawnDirect(ctx.data.javVeh); ctx.data.javVeh = nil end
                    if not ctx.data.stEid then
                        helpers.resetFppCamera()
                        local cands = {
                            "Vehicle.v_standard2_villefort_cortes_poor",
                            "Vehicle.v_standard2_archer_hella_poor",
                            "Vehicle.v_standard2_thorton_galena_poor",
                            "Vehicle.v_standard2_archer_hella_police",
                        }
                        local chosen = nil
                        for _, r in ipairs(cands) do
                            if TweakDB:GetRecord(TweakDBID.new(r)) ~= nil then chosen = r; break end
                        end
                        if not chosen then
                            local allV = TweakDB:GetRecords("gamedataVehicle_Record")
                            if allV then
                                for _, rec in ipairs(allV) do
                                    local nm = tostring(rec:GetID().value)
                                    if string.find(nm, "v_standard2_", 1, true) and not string.find(nm, "_player", 1, true) and not string.find(nm, "cb2079", 1, true) then
                                        chosen = nm; break
                                    end
                                end
                            end
                        end
                        if not chosen then return "abort", "No street car record found" end
                        ctx.data.stRec = chosen
                        local eid, err = spawnAtSunlitSpot(pl, chosen, ctx.data.sunLotPos)
                        if not eid then return "abort", err end
                        ctx.data.stEid = eid
                        return "wait"
                    end
                    local v = Game.FindEntityByID(ctx.data.stEid)
                    if not v or not v:IsAttached() then return "wait" end
                    ctx.data.stVeh = v
                    if not ctx.data.stSettled then
                        ctx.data.stSettled = true
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(60.0)
                        ctx.data.stSetT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.stSetT) < 1.0 then return "wait" end
                    if not ctx.data.stTuned then
                        -- Guard against *_poor random burnt_01 wreck appearance (0 wheels)
                        local appNm = ""
                        pcall(function() local an = v:GetCurrentAppearanceName(); appNm = (an and an.value) and tostring(an.value) or "" end)
                        local wName = findFirstEnabledName(v, { "wheel_01_fl_a", "wheel_fl_01", "wheel_fl_02", "wheel_fl_03", "wheel_02_fl_a" })
                        if (string.find(string.lower(appNm), "burnt", 1, true) or not wName) and not ctx.data.stAppFix then
                            ctx.data.stAppFix = true
                            local cleanApp = string.find(ctx.data.stRec, "cortes", 1, true) and "villefort_cortes__basic_01"
                                or (string.find(ctx.data.stRec, "galena", 1, true) and "thorton_galena__basic_01" or "archer_hella__basic_01")
                            pcall(function() v:ScheduleAppearanceChange(CName.new(cleanApp)) end)
                            ctx.data.stSetT = ctx.stepElapsed
                            return "wait"
                        end
                        if not wName then
                            if (ctx.stepElapsed - ctx.data.stSetT) < 2.5 then return "wait" end
                            return "abort", "Street car stock wheel not found (app=" .. tostring(appNm) .. ")"
                        end
                        ctx.data.stWName = wName
                        ctx.data.stBaseWY = getCompVsY(v, wName)
                        ctx.data.stTuned = true
                        garageSys:SetTuneAxlesUnlinked(v, -1, true)
                        garageSys:SetTuneAxleWheelSize(v, -1, 0, 2) -- Front BIG (1.12x)
                        garageSys:SetTuneAxleWheelSize(v, -1, 1, 1) -- Rear SMALL (0.85x)
                        garageSys:SetTuneAxleTireSidewall(v, -1, 0, 2) -- Front THICK
                        -- Test Bug #3: ReapplyStreetTuneToVehicle preserves street wheels/rims/sidewalls/stance
                        garageSys:ReapplyStreetTuneToVehicle(v)
                        ctx.data.stTuneT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.stTuneT) < 0.8 then return "wait" end
                    local wY, wOn = getCompVsY(v, ctx.data.stWName)
                    if not wOn or math.abs((wY / ctx.data.stBaseWY) - 1.12) > 0.02 then
                        return "abort", string.format("Street car BIG 1.12x + ReapplyStreetTuneToVehicle failed: on=%s ratio=%.3f",
                            tostring(wOn), wY and (wY / ctx.data.stBaseWY) or -1)
                    end
                    if not ctx.data.stFramed then
                        ctx.data.stFramed = true
                        aimWheelCloseUp(helpers, pl, v, ctx.data.stWName, 2.15, 0.14, nil, 54.0)
                        ctx.data.stFT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.stFT) < 0.6 then return "wait" end
                    return "done", string.format("Street car (%s, slot<0) unlinked BIG(1.12x) + ReapplyStreetTuneToVehicle PASS", tostring(ctx.data.stRec))
                end
            },
            helpers.requestScreenshotStep(name, "wsz_07_street_big", { requireCapture = true }),
            {
                name = "cleanup_universal_wsz_probe",
                fn = function(ctx, _)
                    helpers.resetFppCamera()
                    helpers.setHudHidden(false)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    despawnDirect(ctx.data.mmVeh); despawnDirect(ctx.data.javVeh); despawnDirect(ctx.data.stVeh)
                    ctx.data.mmVeh = nil; ctx.data.javVeh = nil; ctx.data.stVeh = nil
                    if stateSys then stateSys:ResetSlotCustomFacts(1); stateSys:ResetSlotCustomFacts(15) end
                    return "done", "Cleaned up probe_universal_wheel_size"
                end
            }
        }
    end)

    -- =========================================================================
    -- Standalone Fail-Closed Wheelie Probe: 50-60 HUD MPH Decay & 60 HUD MPH Abrupt Drop
    -- Summons Hella from Vista Del Rey straight anchor, lets summon AI settle right on the
    -- straight road (zero Teleport(veh) ignore), verifies >=100m road-following runway ahead,
    -- then runs W wake + NOS + 6.5s W hold logging both spdMs and vanilla HUD MPH.
    -- =========================================================================
    register("probe_wheelie_50_60_drop", function(helpers, params)
        local function measureRunwayClearDist(carPos, carFwd, maxDist)
            local sqs = Game.GetSpatialQueriesSystem()
            if not sqs or type(sqs.SyncRaycastByCollisionGroup) ~= "function" then
                return maxDist, "no_sqs"
            end
            local fLen = math.sqrt(carFwd.x * carFwd.x + carFwd.y * carFwd.y)
            local fx = fLen > 0.001 and (carFwd.x / fLen) or 0.0
            local fy = fLen > 0.001 and (carFwd.y / fLen) or 1.0
            local fz = math.max(-0.12, math.min(0.12, carFwd.z or 0.0))
            local groups = { "Static", "Terrain", "Collider", "PlayerBlocker" }
            local heights = { 0.85, 1.35 }
            local prevD = 3.8
            local prevZ = carPos.z
            local segs = { 25.0, 50.0, 75.0, 100.0, maxDist }
            for _, segD in ipairs(segs) do
                if segD > prevD and segD <= maxDist then
                    local nx = carPos.x + fx * segD
                    local ny = carPos.y + fy * segD
                    local nextZ = prevZ + fz * (segD - prevD)
                    for _, gGrp in ipairs({ "Static", "Terrain" }) do
                        local okG, hitG, trG = pcall(function()
                            return sqs:SyncRaycastByCollisionGroup(
                                Vector4.new(nx, ny, prevZ + 6.0, 1.0),
                                Vector4.new(nx, ny, prevZ - 6.0, 1.0),
                                CName.new(gGrp), false, false
                            )
                        end)
                        if okG and hitG == true and trG ~= nil and trG.position then
                            nextZ = trG.position.z
                            break
                        end
                    end
                    local segMin = segD
                    local segHit = nil
                    for _, hz in ipairs(heights) do
                        local p0 = Vector4.new(carPos.x + fx * prevD, carPos.y + fy * prevD, prevZ + hz, 1.0)
                        local p1 = Vector4.new(nx, ny, nextZ + hz, 1.0)
                        for _, grp in ipairs(groups) do
                            local ok, hit, tr = pcall(function()
                                return sqs:SyncRaycastByCollisionGroup(p0, p1, CName.new(grp), false, false)
                            end)
                            if ok and hit == true and tr ~= nil and tr.position then
                                local dx = tr.position.x - carPos.x
                                local dy = tr.position.y - carPos.y
                                local d = math.sqrt(dx * dx + dy * dy)
                                if d < segMin then
                                    segMin = d
                                    segHit = string.format("%s@z+%.2f=%.1fm", grp, hz, d)
                                end
                            end
                        end
                    end
                    if segHit then
                        return segMin, segHit
                    end
                    prevD = segD
                    prevZ = nextZ
                end
            end
            return maxDist, "clear"
        end

        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prep_stage_wheelie_50_60",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.tpSent then
                        ctx.data.tpSent = true
                        ctx.data.tpT = ctx.stepElapsed
                        if driftSys then driftSys:ResetWheelieTuneForTest() end
                        if pursuitSys then pursuitSys:ClearWantedLevelForTest() end
                        Game.GetTeleportationFacility():Teleport(pl, Vector4.new(-1206.0, -960.0, 22.0, 1.0), EulerAngles.new(0.0, 0.0, 0.0))
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.tpT) < 0.8 then return "wait" end
                    if not ctx.data.stagePrepped then
                        ctx.data.stagePrepped = true
                        garageSys:PrepareShowcaseStage()
                        stateSys:ResetSlotCustomFacts(3)
                        ctx.data.simStart = nil
                        ctx.data.wallStart = nil
                        return "wait"
                    end
                    if helpers.isPreGameNow() or helpers.isInMenuNow() then
                        ctx.data.simStart = nil
                        ctx.data.wallStart = nil
                        return "wait"
                    end
                    local simNow = EngineTime.ToFloat(Game.GetSimTime())
                    if simNow <= 0.0 then return "wait" end
                    if not ctx.data.simStart then
                        ctx.data.simStart = simNow
                        ctx.data.wallStart = ctx.stepElapsed
                        if pursuitSys then pursuitSys:ClearWantedLevelForTest() end
                        return "wait"
                    end
                    if (simNow - ctx.data.simStart) < 1.5 or (ctx.stepElapsed - ctx.data.wallStart) < 1.5 then return "wait" end
                    return "done", "Stage ready (wanted cleared + Vista Del Rey straight settled) for 50-60 HUD mph wheelie probe"
                end
            },
            helpers.waitGameplayReadyStep("wait_post_stage_wheelie", 1.5),
            {
                name = "summon_hella_and_verify_road_runway",
                timeoutSec = 35.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not driftSys or not stateSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.spawned then
                        ctx.data.spawned = true
                        local prevV = garageSys:GetLastAttachedVehicle()
                        ctx.data.prevHash = (prevV and prevV:IsAttached()) and prevV:GetEntityID().hash or nil
                        garageSys:SpawnBeaterForShowcase(3)
                        return "wait"
                    end
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and (not ctx.data.prevHash or cand:GetEntityID().hash ~= ctx.data.prevHash) then
                            v = cand; ctx.data.veh = v
                        else
                            return "wait"
                        end
                    end
                    -- Keep player within 2.5m of summoned car while braking until speed <= 0.35 m/s continuously for >= 0.6s
                    -- so Patch 2.51 summon autopilot finishes arrival cleanly right on the straight road (no Teleport(v) ignore!).
                    if not ctx.data.aiYielded then
                        local vp = v:GetWorldPosition()
                        local pp = pl:GetWorldPosition()
                        local d2 = math.sqrt((vp.x - pp.x)^2 + (vp.y - pp.y)^2)
                        local vel = v:GetLinearVelocity()
                        local spd = math.sqrt(vel.x^2 + vel.y^2)
                        if not ctx.data.aiStartT then ctx.data.aiStartT = ctx.stepElapsed end
                        if d2 > 4.5 then
                            Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + 2.2, vp.y, vp.z + 0.25, 1.0), EulerAngles.new(0, 0, 0))
                        end
                        v:ForceBrakesUntilStoppedOrFor(1.0)
                        if d2 <= 5.5 and spd <= 0.35 then
                            if not ctx.data.aiStopT then ctx.data.aiStopT = ctx.stepElapsed end
                            if (ctx.stepElapsed - ctx.data.aiStopT) >= 0.60 then
                                ctx.data.aiYielded = true
                                ctx.data.aiYieldedAt = ctx.stepElapsed
                            end
                        else
                            ctx.data.aiStopT = nil
                            if (ctx.stepElapsed - ctx.data.aiStartT) > 8.0 then
                                ctx.data.aiYielded = true
                                ctx.data.aiYieldedAt = ctx.stepElapsed
                            end
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.aiYieldedAt) < 0.45 then return "wait" end
                    if not driftSys:IsNosWheelieEligible(v) then
                        return "abort", "Hella should be wheelie-eligible (RWD)"
                    end
                    local vp = v:GetWorldPosition()
                    local vf = v:GetWorldForward()
                    local carYaw = v:GetWorldYaw()
                    local clearDist, hitInfo = measureRunwayClearDist(vp, vf, 115.0)
                    if clearDist < 100.0 then
                        return "abort", string.format("Settled summon road heading blocked: clearDist=%.1fm (<100m) hit=%s pos=(%.1f,%.1f,%.2f) yaw=%.0f",
                            clearDist, tostring(hitInfo), vp.x, vp.y, vp.z, carYaw)
                    end
                    return "done", string.format("Summoned Hella settled on open road heading (pos=%.1f,%.1f,%.2f yaw=%.0f runway=%.1fm %s)",
                        vp.x, vp.y, vp.z, carYaw, clearDist, tostring(hitInfo))
                end
            },
            helpers.waitGameplayReadyStep("wait_hella_staged_ready", 0.5),
            {
                name = "mount_and_settle_hella",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.veh
                    if not garageSys or not driftSys or not pl or not v or not v:IsAttached() then return "abort", "Missing Hella for mount" end
                    local m = pl:GetMountedVehicle()
                    if not m or not m:IsPlayerDriver() then
                        if not ctx.data.mntT or (ctx.stepElapsed - ctx.data.mntT) >= 2.0 then
                            ctx.data.mntT = ctx.stepElapsed
                            v:ForceBrakesUntilStoppedOrFor(0.05)
                            garageSys:MountPlayerInVehicle(v)
                        end
                        return "wait"
                    end
                    if not ctx.data.mountedAt then
                        ctx.data.mountedAt = ctx.stepElapsed
                        ctx.data.gndCalmStart = nil
                        ctx.data.liveFrames = 0
                        ctx.data.simAtMount = helpers.getSimTimeSec()
                        v:TurnEngineOn(true)
                        v:ForceBrakesUntilStoppedOrFor(0.01)
                        return "wait"
                    end
                    local velG = v:GetLinearVelocity()
                    local spdG = math.sqrt(velG.x * velG.x + velG.y * velG.y)
                    local vfG = v:GetWorldForward()
                    local vfMagG = math.sqrt(vfG.x * vfG.x + vfG.y * vfG.y + vfG.z * vfG.z)
                    local pG = vfMagG >= 0.5 and math.deg(math.asin(math.max(-1.0, math.min(1.0, vfG.z / vfMagG)))) or 99.0
                    local simNowG = helpers.getSimTimeSec()
                    local simDeltaG = simNowG - (ctx.data.simAtMount or 0.0)
                    if vfMagG >= 0.9 and simDeltaG > 0.0 then
                        ctx.data.liveFrames = (ctx.data.liveFrames or 0) + 1
                    end
                    local calmG = (vfMagG >= 0.9) and ((ctx.data.liveFrames or 0) >= 10) and (spdG <= 0.30) and (math.abs(velG.z) <= 0.25) and (math.abs(pG) <= 4.0)
                    if calmG then
                        if not ctx.data.gndCalmStart then ctx.data.gndCalmStart = ctx.stepElapsed end
                    else
                        ctx.data.gndCalmStart = nil
                    end
                    local mEl = ctx.stepElapsed - ctx.data.mountedAt
                    local gHeld = ctx.data.gndCalmStart and (ctx.stepElapsed - ctx.data.gndCalmStart) or 0.0
                    if mEl >= 12.0 and (not ctx.data.brkClrT) then
                        return "abort", string.format("Hella grounded settle gate timed out (vf=%.2f spd=%.2f vz=%.2f p=%.1f live=%d)",
                            vfMagG, spdG, velG.z, pG, ctx.data.liveFrames or 0)
                    end
                    if not ctx.data.brkClrT then
                        if mEl < 1.50 or gHeld < 0.50 then return "wait" end
                        ctx.data.brkClrT = ctx.stepElapsed
                        v:TurnEngineOn(true)
                        v:ForceBrakesUntilStoppedOrFor(0.01)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.brkClrT) < 0.06 then return "wait" end
                    v:TurnEngineOn(true)
                    driftSys:ResetWheelieTuneForTest()
                    driftSys:EnsureTickLoopStarted()
                    driftSys:SetNitrousChargeForTest(100.0)
                    local vp = v:GetWorldPosition()
                    return "done", string.format("Mounted & calm Hella ready (%.1f,%.1f,%.2f yaw=%.0f)", vp.x, vp.y, vp.z, v:GetWorldYaw())
                end
            },
            helpers.requestKeyPulseStep("wheelie_wake_w", "W", { holdMs = 1200 }),
            {
                name = "launch_gate_and_engage_nos",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.veh
                    if not driftSys or not v or not v:IsAttached() then return "abort", "Missing Hella in launch gate" end
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                    if spd >= 2.2 then
                        local hud0 = driftSys:GetVehicleHudSpeedMph(v, spd)
                        ctx.data.whSt = {
                            maxPitch = -99.0, maxSpd = spd, maxHudMph = hud0,
                            pitchUnder50 = -99.0, minPitch50_60 = 99.0, saw50_60 = false,
                            sawCutoffDrop = false, tCutoff = nil, tHit2AfterCut = nil,
                            minAfterCut = 999.0, maxReb = 0.0, pts = {}, lastSamp = -1.0,
                            prevSpd = spd, prevT = 0.0, collisionErr = nil,
                            trig0 = driftSys:GetNosWheelieTriggerCount()
                        }
                        driftSys:SetNosHoldForTest(true)
                        return "done", string.format("Park-lock released (spd=%.2f m/s hud=%.1f mph) -> NOS engaged", spd, hud0)
                    elseif spd < 0.5 and ctx.stepElapsed >= 0.55 and not ctx.data.wakeRetryDone then
                        ctx.data.wakeRetryDone = true
                        v:TurnEngineOn(true)
                        v:ForceBrakesUntilStoppedOrFor(0.01)
                        local vf = v:GetWorldForward()
                        local vp = v:GetWorldPosition()
                        local mass = math.max(650.0, math.min(2600.0, v:GetTotalMass()))
                        local evt = PhysicalImpulseEvent.new()
                        evt.radius = 1.5
                        evt.worldPosition = Vector3.new(vp.x, vp.y, vp.z + 0.35)
                        evt.worldImpulse = Vector3.new(vf.x * 8.5 * mass, vf.y * 8.5 * mass, 0.55 * mass)
                        v:QueueEvent(evt)
                        return "wait"
                    elseif ctx.stepElapsed >= 1.50 then
                        return "abort", string.format("park-lock not released (spd=%.2f < 2.2 after 1.5s)", spd)
                    end
                    return "wait"
                end
            },
            helpers.requestKeyPulseStep("drive_wheelie_50_to_60_mph", "W", {
                holdMs = 6500,
                onTick = function(ctx, el)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.veh
                    local st = ctx.data.whSt
                    if not driftSys or not v or not v:IsAttached() or not st then return end
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x^2 + vel.y^2)
                    local hudMph = driftSys:GetVehicleHudSpeedMph(v, spd)
                    local rp = driftSys:GetNosWheelieRelPitchDeg()
                    local act = driftSys:IsNosWheelieActive()
                    local sett = driftSys:IsNosWheelieSettling()
                    local vp = v:GetWorldPosition()
                    local yaw = v:GetWorldYaw()
                    if act and not st.collisionErr and (el - st.prevT) <= 0.25 and (spd - st.prevSpd) < -4.0 then
                        st.collisionErr = string.format("Collision signature during active wheelie: spd %.1f->%.1f (hud=%.1f) in %.2fs at (%.1f,%.1f,%.2f yaw=%.0f)",
                            st.prevSpd, spd, hudMph, el - st.prevT, vp.x, vp.y, vp.z, yaw)
                    end
                    st.prevSpd = spd
                    st.prevT = el
                    if rp > st.maxPitch then st.maxPitch = rp end
                    if spd > st.maxSpd then st.maxSpd = spd end
                    if hudMph > st.maxHudMph then st.maxHudMph = hudMph end
                    if hudMph < 50.0 and rp > st.pitchUnder50 then st.pitchUnder50 = rp end
                    if hudMph >= 50.0 and hudMph < 60.0 and act then
                        st.saw50_60 = true
                        if rp < st.minPitch50_60 then st.minPitch50_60 = rp end
                    end
                    if hudMph >= 60.0 and not act and not st.sawCutoffDrop and (st.maxPitch >= 10.0) then
                        st.sawCutoffDrop = true
                        st.tCutoff = el
                    end
                    if st.sawCutoffDrop then
                        if st.tHit2AfterCut == nil and rp <= 2.0 then
                            st.tHit2AfterCut = el - st.tCutoff
                            st.minAfterCut = rp
                        end
                        if st.tHit2AfterCut ~= nil then
                            if rp < st.minAfterCut then st.minAfterCut = rp end
                            if (rp - st.minAfterCut) > st.maxReb then st.maxReb = rp - st.minAfterCut end
                        end
                    end
                    if (el - st.lastSamp) >= 0.16 then
                        st.lastSamp = el
                        table.insert(st.pts, string.format("%.2f:%.1f@%.1fms/%.1fmph(%s)[%.0f,%.0f,y%.0f]",
                            el, rp, spd, hudMph, act and "A" or (sett and "S" or "0"), vp.x, vp.y, yaw))
                    end
                end
            }),
            {
                name = "assert_wheelie_50_60_curve_and_drop",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.veh
                    local st = ctx.data.whSt
                    if not driftSys or not v or not v:IsAttached() or not st then return "abort", "Missing Hella or wheelie telemetry" end
                    if st.sawCutoffDrop and st.tHit2AfterCut == nil and ctx.stepElapsed < 1.2 then
                        local rp = driftSys:GetNosWheelieRelPitchDeg()
                        if rp <= 2.0 then
                            st.tHit2AfterCut = (6.5 - (st.tCutoff or 6.5)) + ctx.stepElapsed
                            st.minAfterCut = rp
                        end
                        return "wait"
                    end
                    driftSys:SetNosHoldForTest(false)
                    driftSys:StopNosWheelie()
                    v:ForceBrakesUntilStoppedOrFor(5.0)
                    local trigD = driftSys:GetNosWheelieTriggerCount() - st.trig0
                    local traceStr = table.concat(st.pts, " ")
                    if st.collisionErr then
                        return "abort", st.collisionErr .. " | " .. traceStr
                    end
                    if trigD ~= 1 then
                        return "abort", string.format("Wheelie trigDelta=%d != 1 | %s", trigD, traceStr)
                    end
                    if st.maxPitch < 15.0 or st.maxPitch > 21.5 then
                        return "abort", string.format("Wheelie launch maxPitch=%.1f out of [15.0, 21.5] | %s", st.maxPitch, traceStr)
                    end
                    if st.maxHudMph < 60.0 then
                        return "abort", string.format("Hella did not reach 60.0 HUD mph during W+NOS hold (maxHudMph=%.1f maxSpd=%.1f m/s) | %s", st.maxHudMph, st.maxSpd, traceStr)
                    end
                    if not st.saw50_60 then
                        return "abort", string.format("Missing active wheelie samples in 50..60 HUD mph decay band! maxHudMph=%.1f maxSpd=%.1f | %s", st.maxHudMph, st.maxSpd, traceStr)
                    end
                    if st.minPitch50_60 >= 13.5 then
                        return "abort", string.format("Wheelie did not decay across 50..60 HUD mph (minPitch50_60=%.1f >= 13.5) | %s", st.minPitch50_60, traceStr)
                    end
                    if not st.sawCutoffDrop or st.tHit2AfterCut == nil or st.tHit2AfterCut > 0.85 or st.maxReb > 2.6 then
                        return "abort", string.format("60 HUD mph cutoff abrupt drop failed: sawCut=%s tHit2=%s reb=%.2f maxHudMph=%.1f maxSpd=%.1f | %s",
                            tostring(st.sawCutoffDrop), tostring(st.tHit2AfterCut), st.maxReb, st.maxHudMph, st.maxSpd, traceStr)
                    end
                    return "done", string.format("Wheelie 50-60 HUD MPH FAIL-CLOSED PASS: maxP=%.1f under50=%.1f min50_60=%.1f maxHudMph=%.1f maxSpd=%.1fms sawCut=%s tHit2=%.2fs reb=%.2f | %s",
                        st.maxPitch, st.pitchUnder50, st.minPitch50_60, st.maxHudMph, st.maxSpd, tostring(st.sawCutoffDrop), st.tHit2AfterCut, st.maxReb, traceStr)
                end
            },
            {
                name = "cleanup_wheelie_50_60_drop",
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if driftSys then
                        driftSys:SetNosHoldForTest(false)
                        driftSys:StopNosWheelie()
                        driftSys:ResetWheelieTuneForTest()
                    end
                    if garageSys and pl and pl:GetMountedVehicle() then
                        garageSys:UnmountPlayerFromVehicle(pl:GetMountedVehicle())
                    end
                    if garageSys then garageSys:DespawnShowcaseVehicle(3) end
                    if stateSys then stateSys:ResetSlotCustomFacts(3) end
                    ctx.data.veh = nil
                    return "done", "Cleaned up probe_wheelie_50_60_drop"
                end
            }
        }
    end)
end
