-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (wheelie_exp_m4_probes)
-- Loaded via loadfile("scenarios/wheelie_exp_m4_probes.lua") by scenarios.lua.
-- Modular 1-behavior atomic probes for F3/F8:
--   1) probe_wheelie_exp_30_60_mph  : 0..1.0s exponential 0->20->15 deg curve + 30..60 HUD mph -> 6.0 deg taper + warm-sweep params.curve
--   2) probe_wheelie_sparks_capture : Kinematic rear-bumper wheelie sparks visual capture (pure in-RAM HUD hiding)

return function(register, shared)
    local function measureRunwayClearDist(carPos, carFwd, maxDist)
        local sqs = Game.GetSpatialQueriesSystem()
        if not sqs or type(sqs.SyncRaycastByCollisionGroup) ~= "function" then return maxDist, "no_sqs" end
        local fLen = math.sqrt(carFwd.x * carFwd.x + carFwd.y * carFwd.y)
        local fx = fLen > 0.001 and (carFwd.x / fLen) or 0.0
        local fy = fLen > 0.001 and (carFwd.y / fLen) or 1.0
        local fz = math.max(-0.12, math.min(0.12, carFwd.z or 0.0))
        local groups = { "Static", "Terrain", "Collider", "PlayerBlocker" }
        local heights = { 0.85, 1.35 }
        local prevD, prevZ = 3.8, carPos.z
        for _, segD in ipairs({ 25.0, 50.0, 75.0, 100.0, maxDist }) do
            if segD > prevD and segD <= maxDist then
                local nx, ny = carPos.x + fx * segD, carPos.y + fy * segD
                local nextZ = prevZ + fz * (segD - prevD)
                for _, gGrp in ipairs({ "Static", "Terrain" }) do
                    local okG, hitG, trG = pcall(function()
                        return sqs:SyncRaycastByCollisionGroup(
                            Vector4.new(nx, ny, prevZ + 6.0, 1.0), Vector4.new(nx, ny, prevZ - 6.0, 1.0),
                            CName.new(gGrp), false, false
                        )
                    end)
                    if okG and hitG == true and trG and trG.position then nextZ = trG.position.z; break end
                end
                local segMin, segHit = segD, nil
                for _, hz in ipairs(heights) do
                    local p0 = Vector4.new(carPos.x + fx * prevD, carPos.y + fy * prevD, prevZ + hz, 1.0)
                    local p1 = Vector4.new(nx, ny, nextZ + hz, 1.0)
                    for _, grp in ipairs(groups) do
                        local ok, hit, tr = pcall(function()
                            return sqs:SyncRaycastByCollisionGroup(p0, p1, CName.new(grp), false, false)
                        end)
                        if ok and hit == true and tr and tr.position then
                            local d = math.sqrt((tr.position.x - carPos.x)^2 + (tr.position.y - carPos.y)^2)
                            if d < segMin then segMin = d; segHit = string.format("%s@z+%.2f=%.1fm", grp, hz, d) end
                        end
                    end
                end
                if segHit then return segMin, segHit end
                prevD, prevZ = segD, nextZ
            end
        end
        return maxDist, "clear"
    end

    local function wrapCleanup(steps, cleanupFn)
        for _, step in ipairs(steps) do
            if type(step) == "table" and type(step.fn) == "function" then
                local innerFn, cap, lbl = step.fn, tonumber(step.timeoutSec) or 20.0, tostring(step.name)
                step.fn = function(ctx, dt)
                    local ok, st, msg = pcall(innerFn, ctx, dt)
                    if not ok then cleanupFn(ctx); return "abort", "Step exception (" .. lbl .. "): " .. tostring(st) end
                    if st == "abort" then cleanupFn(ctx); return "abort", tostring(msg or ("Abort in " .. lbl)) end
                    if st == "wait" and ctx.stepElapsed >= math.max(1.0, cap - 1.5) then cleanupFn(ctx); return "abort", "Step near-timeout (" .. lbl .. ")" end
                    return st, msg
                end
            end
        end
        return steps
    end

    local function cleanupHella(helpers, ctx)
        pcall(function() helpers.setHudHidden(false) end)
        pcall(function() helpers.resetFppCamera() end)
        local d = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
        local g = helpers.getSystem("Edgerunners2079GarageTuningSystem")
        local s = helpers.getSystem("Edgerunners2079StateSystem")
        local pl = Game.GetPlayer()
        if d then
            pcall(function()
                d:SetNosHoldForTest(false); d:StopNosPurge(); d:StopNosWheelie()
                d:StopWheelieSparks(); d:ResetWheelieTuneForTest()
            end)
        end
        if g and pl then
            pcall(function() local mv = pl:GetMountedVehicle(); if mv then g:UnmountPlayerFromVehicle(mv) end end)
            pcall(function() g:DespawnShowcaseVehicle(3) end)
        end
        if s then pcall(function() s:ResetSlotCustomFacts(3) end) end
        if ctx and ctx.data then ctx.data.veh = nil end
    end

    local function prepRoadStep(helpers, stepName, hour, minute)
        return {
            name = stepName, timeoutSec = 22.0,
            fn = function(ctx, _)
                local g = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local s = helpers.getSystem("Edgerunners2079StateSystem")
                local d = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                local p = helpers.getSystem("Edgerunners2079PursuitSystem")
                local pl = Game.GetPlayer()
                if not g or not s or not pl then return "abort", "Missing systems" end
                if not ctx.data.tpSent then
                    ctx.data.tpSent = true; ctx.data.tpT = ctx.stepElapsed
                    if d then d:SetNosHoldForTest(false); d:StopNosWheelie(); d:ResetWheelieTuneForTest(); d:ResetWheelieSparkTelemetryForTest() end
                    if p then p:ClearWantedLevelForTest() end
                    Game.GetTeleportationFacility():Teleport(pl, Vector4.new(-1206.0, -960.0, 22.0, 1.0), EulerAngles.new(0, 0, 0))
                    return "wait"
                end
                if (ctx.stepElapsed - ctx.data.tpT) < 0.8 then return "wait" end
                if not ctx.data.stagePrepped then
                    ctx.data.stagePrepped = true
                    g:PrepareShowcaseStage()
                    if hour ~= nil then g:SetShowcaseTime(hour, minute or 0) end
                    s:ResetSlotCustomFacts(3)
                    ctx.data.simStart = nil; ctx.data.wallStart = nil
                    return "wait"
                end
                if helpers.isPreGameNow() or helpers.isInMenuNow() then ctx.data.simStart = nil; return "wait" end
                local simNow = helpers.getSimTimeSec()
                if simNow <= 0.0 then return "wait" end
                if not ctx.data.simStart then
                    ctx.data.simStart = simNow; ctx.data.wallStart = ctx.stepElapsed
                    if p then p:ClearWantedLevelForTest() end
                    return "wait"
                end
                if (simNow - ctx.data.simStart) < 1.5 or (ctx.stepElapsed - ctx.data.wallStart) < 1.5 then return "wait" end
                return "done", "Road straight stage ready"
            end
        }
    end

    local function summonHellaStep(helpers, stepName, minRunwayM)
        return {
            name = stepName, timeoutSec = 35.0,
            fn = function(ctx, _)
                local g = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local d = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                local pl = Game.GetPlayer()
                if not g or not d or not pl then return "abort", "Missing systems" end
                if not ctx.data.spawned then
                    ctx.data.spawned = true
                    local prevV = g:GetLastAttachedVehicle()
                    ctx.data.prevHash = (prevV and prevV:IsAttached()) and prevV:GetEntityID().hash or nil
                    g:SpawnBeaterForShowcase(3)
                    return "wait"
                end
                local v = ctx.data.veh
                if not v or not v:IsAttached() then
                    local cand = g:GetLastAttachedVehicle()
                    if cand and cand:IsAttached() and (not ctx.data.prevHash or cand:GetEntityID().hash ~= ctx.data.prevHash) then
                        v = cand; ctx.data.veh = v
                    else return "wait" end
                end
                if not ctx.data.aiYielded then
                    local vp, pp = v:GetWorldPosition(), pl:GetWorldPosition()
                    local d2 = math.sqrt((vp.x - pp.x)^2 + (vp.y - pp.y)^2)
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x^2 + vel.y^2)
                    if not ctx.data.aiStartT then ctx.data.aiStartT = ctx.stepElapsed end
                    if d2 > 4.5 then Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + 2.2, vp.y, vp.z + 0.25, 1.0), EulerAngles.new(0, 0, 0)) end
                    v:ForceBrakesUntilStoppedOrFor(1.0)
                    if d2 <= 5.5 and spd <= 0.35 then
                        if not ctx.data.aiStopT then ctx.data.aiStopT = ctx.stepElapsed end
                        if (ctx.stepElapsed - ctx.data.aiStopT) >= 0.60 then ctx.data.aiYielded = true; ctx.data.aiYieldedAt = ctx.stepElapsed end
                    else
                        ctx.data.aiStopT = nil
                        if (ctx.stepElapsed - ctx.data.aiStartT) > 8.0 then ctx.data.aiYielded = true; ctx.data.aiYieldedAt = ctx.stepElapsed end
                    end
                    return "wait"
                end
                if (ctx.stepElapsed - ctx.data.aiYieldedAt) < 0.45 then return "wait" end
                if not d:IsNosWheelieEligible(v) then return "abort", "Hella should be wheelie-eligible (RWD)" end
                local clearDist, hitInfo = measureRunwayClearDist(v:GetWorldPosition(), v:GetWorldForward(), minRunwayM + 15.0)
                if clearDist < minRunwayM then
                    return "abort", string.format("Runway blocked: %.1fm (<%.0fm) hit=%s", clearDist, minRunwayM, tostring(hitInfo))
                end
                return "done", string.format("Hella settled (runway=%.1fm)", clearDist)
            end
        }
    end

    local function mountCalmStep(helpers, stepName)
        return {
            name = stepName, timeoutSec = 25.0,
            fn = function(ctx, _)
                local g = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local d = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                local pl, v = Game.GetPlayer(), ctx.data.veh
                if not g or not d or not pl or not v or not v:IsAttached() then return "abort", "Missing Hella" end
                local m = pl:GetMountedVehicle()
                if not m or not m:IsPlayerDriver() then
                    if not ctx.data.mntT or (ctx.stepElapsed - ctx.data.mntT) >= 2.0 then
                        ctx.data.mntT = ctx.stepElapsed; v:ForceBrakesUntilStoppedOrFor(0.05); g:MountPlayerInVehicle(v)
                    end
                    return "wait"
                end
                if not ctx.data.mountedAt then
                    ctx.data.mountedAt = ctx.stepElapsed; ctx.data.liveFrames = 0; ctx.data.simAtMount = helpers.getSimTimeSec()
                    v:TurnEngineOn(true); v:ForceBrakesUntilStoppedOrFor(0.01); return "wait"
                end
                local velG, vfG = v:GetLinearVelocity(), v:GetWorldForward()
                local spdG = math.sqrt(velG.x^2 + velG.y^2)
                local vfMagG = math.sqrt(vfG.x^2 + vfG.y^2 + vfG.z^2)
                local pG = vfMagG >= 0.5 and math.deg(math.asin(math.max(-1.0, math.min(1.0, vfG.z / vfMagG)))) or 99.0
                if vfMagG >= 0.9 and (helpers.getSimTimeSec() - ctx.data.simAtMount) > 0.0 then ctx.data.liveFrames = ctx.data.liveFrames + 1 end
                local calmG = (vfMagG >= 0.9) and (ctx.data.liveFrames >= 10) and (spdG <= 0.30) and (math.abs(velG.z) <= 0.25) and (math.abs(pG) <= 4.0)
                if calmG then ctx.data.gndCalmStart = ctx.data.gndCalmStart or ctx.stepElapsed else ctx.data.gndCalmStart = nil end
                local mEl = ctx.stepElapsed - ctx.data.mountedAt
                local gHeld = ctx.data.gndCalmStart and (ctx.stepElapsed - ctx.data.gndCalmStart) or 0.0
                if mEl >= 12.0 and not ctx.data.brkClrT then return "abort", "Calm gate timed out" end
                if not ctx.data.brkClrT then
                    if mEl < 1.50 or gHeld < 0.50 then return "wait" end
                    ctx.data.brkClrT = ctx.stepElapsed; v:TurnEngineOn(true); v:ForceBrakesUntilStoppedOrFor(0.01); return "wait"
                end
                if (ctx.stepElapsed - ctx.data.brkClrT) < 0.06 then return "wait" end
                v:TurnEngineOn(true); d:EnsureTickLoopStarted(); d:SetNitrousChargeForTest(100.0)
                return "done", "Mounted & calm Hella ready"
            end
        }
    end

    register("probe_wheelie_exp_30_60_mph", function(helpers, params)
        local curve = type(params) == "table" and params.curve or nil
        local steps = {
            helpers.waitGameplayReadyStep("wait_ready", 3.0),
            prepRoadStep(helpers, "prep_road_exp_wheelie", 13, 0),
            helpers.waitGameplayReadyStep("wait_post_stage_exp_wheelie", 3.0),
            summonHellaStep(helpers, "summon_hella_exp_wheelie", 100.0),
            helpers.waitGameplayReadyStep("wait_hella_ready_exp", 0.5),
            mountCalmStep(helpers, "mount_hella_exp_wheelie"),
            {
                name = "apply_curve_and_verify_targets", timeoutSec = 6.0,
                fn = function(ctx, _)
                    local d = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if not d then return "abort", "Missing DriftPhysicsSystem" end
                    d:ResetWheelieTuneForTest()
                    if type(curve) == "table" then
                        d:SetWheelieLaunchCurveForTest(
                            tonumber(curve.riseSec) or 1.0, tonumber(curve.expK) or 2.8,
                            tonumber(curve.peakDeg) or 20.0, tonumber(curve.dropSec) or 0.25,
                            tonumber(curve.holdDeg) or 15.0, tonumber(curve.taperEndDeg) or 6.0
                        )
                        if curve.taperStartMph or curve.cutoffMph then
                            d:SetWheelieEnvelopeForTest(tonumber(curve.taperStartMph) or 30.0, tonumber(curve.cutoffMph) or 60.0, tonumber(curve.holdFloorMul) or 0.96, tonumber(curve.fwdBoostMul) or 0.95)
                        end
                        if curve.settleRate then d:SetWheelieTuneForTest(0.85, 0.22, 1.60, 18.0, 22.0, tonumber(curve.settleRate), 29.0) end
                    end
                    local t20, t30, t45, t59, t60 = d:GetWheelieTargetDegForTest(20.0), d:GetWheelieTargetDegForTest(30.0), d:GetWheelieTargetDegForTest(45.0), d:GetWheelieTargetDegForTest(59.9), d:GetWheelieTargetDegForTest(60.0)
                    if not curve and (math.abs(t20 - 15.0) > 0.1 or math.abs(t30 - 15.0) > 0.1 or math.abs(t45 - 10.5) > 0.2 or t59 > 6.3 or t59 < 5.7 or t60 ~= 0.0) then
                        return "abort", string.format("Target curve mismatch: %.1f/%.1f/%.1f/%.1f/%.1f", t20, t30, t45, t59, t60)
                    end
                    return "done", string.format("Targets OK: 20=%.1f 30=%.1f 45=%.1f 59.9=%.1f 60=%.1f", t20, t30, t45, t59, t60)
                end
            },
            helpers.requestKeyPulseStep("wake_w_exp", "W", { holdMs = 1800 }),
            {
                name = "launch_gate_engage_nos_exp", timeoutSec = 5.0,
                fn = function(ctx, _)
                    local d, v = helpers.getSystem("Edgerunners2079DriftPhysicsSystem"), ctx.data.veh
                    if not d or not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x^2 + vel.y^2)
                    if spd >= 2.2 then
                        local hud0 = d:GetVehicleHudSpeedMph(v, spd)
                        ctx.data.expSt = {
                            maxPitch = -99.0, tPeak = 0.0, pitchAt035 = nil, maxSpd = spd, maxHudMph = hud0,
                            saw30_45 = false, minPitch30_45 = 99.0, saw45_60 = false, minPitch45_60 = 99.0,
                            sawCutoffDrop = false, tCutoff = nil, tHit2AfterCut = nil, minAfterCut = 999.0, maxReb = 0.0,
                            pts = {}, lastSamp = -1.0, prevSpd = spd, prevT = 0.0, collisionErr = nil, trig0 = d:GetNosWheelieTriggerCount()
                        }
                        d:SetNosHoldForTest(true)
                        return "done", string.format("Park-lock released (spd=%.2f hud=%.1f mph) -> NOS ON", spd, hud0)
                    elseif spd < 2.2 and ctx.stepElapsed >= 0.55 and not ctx.data.wakeRetryDone then
                        ctx.data.wakeRetryDone = true; v:TurnEngineOn(true); v:ForceBrakesUntilStoppedOrFor(0.01)
                        local vf, vp = v:GetWorldForward(), v:GetWorldPosition()
                        local mass = math.max(650.0, math.min(2600.0, v:GetTotalMass()))
                        local evt = PhysicalImpulseEvent.new(); evt.radius = 1.5
                        evt.worldPosition = Vector3.new(vp.x, vp.y, vp.z + 0.35)
                        evt.worldImpulse = Vector3.new(vf.x * 8.5 * mass, vf.y * 8.5 * mass, 0.55 * mass)
                        v:QueueEvent(evt); return "wait"
                    elseif ctx.stepElapsed >= 1.50 then
                        return "abort", string.format("Park-lock stuck (spd=%.2f)", spd)
                    end
                    return "wait"
                end
            },
            helpers.requestKeyPulseStep("drive_exp_wheelie_30_to_60", "W", {
                holdMs = 7000,
                onTick = function(ctx, el)
                    local d, v, st = helpers.getSystem("Edgerunners2079DriftPhysicsSystem"), ctx.data.veh, ctx.data.expSt
                    if not d or not v or not v:IsAttached() or not st then return end
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x^2 + vel.y^2)
                    local hudMph, rp = d:GetVehicleHudSpeedMph(v, spd), d:GetNosWheelieRelPitchDeg()
                    local act, sett, holdEl = d:IsNosWheelieActive(), d:IsNosWheelieSettling(), d:GetNosWheelieHoldElapsed()
                    if act and not st.collisionErr and (el - st.prevT) <= 0.25 and (spd - st.prevSpd) < -4.0 then
                        st.collisionErr = string.format("Collision during wheelie: %.1f->%.1f in %.2fs", st.prevSpd, spd, el - st.prevT)
                    end
                    st.prevSpd, st.prevT = spd, el
                    if st.pitchAt035 == nil and holdEl >= 0.35 then st.pitchAt035 = rp end
                    if rp > st.maxPitch then st.maxPitch = rp; st.tPeak = holdEl > 0.0 and holdEl or el end
                    if spd > st.maxSpd then st.maxSpd = spd end
                    if hudMph > st.maxHudMph then st.maxHudMph = hudMph end
                    if hudMph >= 30.0 and hudMph < 45.0 and act then st.saw30_45 = true; if rp < st.minPitch30_45 then st.minPitch30_45 = rp end end
                    if hudMph >= 45.0 and hudMph < 60.0 and act then st.saw45_60 = true; if rp < st.minPitch45_60 then st.minPitch45_60 = rp end end
                    if hudMph >= 60.0 and not act and not st.sawCutoffDrop and st.maxPitch >= 10.0 then st.sawCutoffDrop = true; st.tCutoff = el end
                    if st.sawCutoffDrop then
                        if st.tHit2AfterCut == nil and rp <= 2.0 then st.tHit2AfterCut = el - st.tCutoff; st.minAfterCut = rp end
                        if st.tHit2AfterCut ~= nil then
                            if rp < st.minAfterCut then st.minAfterCut = rp end
                            if (rp - st.minAfterCut) > st.maxReb then st.maxReb = rp - st.minAfterCut end
                        end
                    end
                    if (el - st.lastSamp) >= 0.12 then
                        st.lastSamp = el
                        table.insert(st.pts, string.format("%.2f(h%.2f):%.1f@%.1fmph(%s)", el, holdEl, rp, hudMph, act and "A" or (sett and "S" or "0")))
                    end
                end
            }),
            {
                name = "assert_exp_wheelie_30_60", timeoutSec = 6.0,
                fn = function(ctx, _)
                    local d, v, st = helpers.getSystem("Edgerunners2079DriftPhysicsSystem"), ctx.data.veh, ctx.data.expSt
                    if not d or not v or not v:IsAttached() or not st then return "abort", "Missing telemetry" end
                    if st.sawCutoffDrop and st.tHit2AfterCut == nil and ctx.stepElapsed < 1.2 then
                        local rp = d:GetNosWheelieRelPitchDeg()
                        if rp <= 2.0 then st.tHit2AfterCut = (7.0 - (st.tCutoff or 7.0)) + ctx.stepElapsed; st.minAfterCut = rp end
                        return "wait"
                    end
                    d:SetNosHoldForTest(false); d:StopNosWheelie(); v:ForceBrakesUntilStoppedOrFor(5.0)
                    local trigD, traceStr = d:GetNosWheelieTriggerCount() - st.trig0, table.concat(st.pts, " ")
                    ctx.data.trace = st.pts
                    if st.collisionErr then return "abort", st.collisionErr .. " | " .. traceStr end
                    if trigD ~= 1 then return "abort", "trigDelta=" .. tostring(trigD) .. " | " .. traceStr end
                    if st.pitchAt035 == nil or st.pitchAt035 > 6.0 then return "abort", string.format("Not slow-start (p035=%s) | %s", tostring(st.pitchAt035), traceStr) end
                    if st.maxPitch < 17.0 or st.maxPitch > 21.5 or st.tPeak < 0.75 or st.tPeak > 1.45 then return "abort", string.format("Peak OOB: %.1f@%.2fs | %s", st.maxPitch, st.tPeak, traceStr) end
                    if st.maxHudMph < 60.0 or not st.saw45_60 or st.minPitch45_60 >= 11.5 then return "abort", string.format("30-60 taper fail: maxHud=%.1f min45_60=%.1f | %s", st.maxHudMph, st.minPitch45_60, traceStr) end
                    if not st.sawCutoffDrop or st.tHit2AfterCut == nil or st.tHit2AfterCut > 0.85 or st.maxReb > 2.6 then return "abort", string.format("60 mph drop fail: tHit2=%s reb=%.2f | %s", tostring(st.tHit2AfterCut), st.maxReb, traceStr) end
                    return "done", string.format("EXP WHEELIE 30-60 PASS: p035=%.1f max=%.1f@%.2fs min30_45=%.1f min45_60=%.1f tHit2=%.2fs reb=%.2f", st.pitchAt035, st.maxPitch, st.tPeak, st.minPitch30_45, st.minPitch45_60, st.tHit2AfterCut, st.maxReb)
                end
            },
            { name = "cleanup_exp_wheelie", fn = function(ctx, _) cleanupHella(helpers, ctx); return "done", "Cleaned up" end }
        }
        return wrapCleanup(steps, function(ctx) cleanupHella(helpers, ctx) end)
    end)

    register("probe_wheelie_sparks_capture", function(helpers, params)
        local name = "probe_wheelie_sparks_capture"
        local hour = (type(params) == "table" and tonumber(params.hour)) or 21
        local steps = {
            helpers.waitGameplayReadyStep("wait_ready", 3.0),
            prepRoadStep(helpers, "prep_road_sparks", hour, 30),
            helpers.waitGameplayReadyStep("wait_post_stage_sparks", 3.0),
            summonHellaStep(helpers, "summon_hella_sparks", 90.0),
            helpers.waitGameplayReadyStep("wait_hella_ready_sparks", 0.5),
            mountCalmStep(helpers, "mount_hella_sparks"),
            {
                name = "hide_hud_in_ram_sparks", timeoutSec = 8.0,
                fn = function(ctx, _)
                    if not ctx.data.tppReq then
                        ctx.data.tppReq = true
                        pcall(function()
                            local pl, ce = Game.GetPlayer(), vehicleRequestCameraPerspectiveEvent.new()
                            ce.cameraPerspective = vehicleCameraPerspective.TPPClose
                            if pl then pl:QueueEvent(ce) end
                        end)
                    end
                    local okHud, rootHops, forced = helpers.setHudHidden(true)
                    if okHud ~= true or forced ~= true or (rootHops or 0) <= 0 then
                        if ctx.stepElapsed < 4.0 then return "wait" end
                        return "abort", string.format("In-RAM HUD hide failed: ok=%s hops=%s forced=%s", tostring(okHud), tostring(rootHops), tostring(forced))
                    end
                    if ctx.stepElapsed < 0.65 then return "wait" end
                    return "done", string.format("HUD hidden in-RAM + TPPClose active (hops=%d)", rootHops)
                end
            },
            helpers.requestScreenshotStep(name, "sparks_00_pre_launch_tpp", { requireCapture = true }),
            helpers.requestKeyPulseStep("wake_w_sparks", "W", { holdMs = 1800 }),
            {
                name = "launch_gate_sparks", timeoutSec = 5.0,
                fn = function(ctx, _)
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x^2 + vel.y^2)
                    if spd >= 2.2 then
                        return "done", string.format("Hella rolling (spd=%.2f m/s) -> ready for wheelie sparks", spd)
                    elseif not ctx.data.spWakeImpDone and ctx.stepElapsed >= 0.45 then
                        ctx.data.spWakeImpDone = true
                        v:TurnEngineOn(true); v:ForceBrakesUntilStoppedOrFor(0.01)
                        local vf, vp = v:GetWorldForward(), v:GetWorldPosition()
                        local mass = math.max(650.0, math.min(2600.0, v:GetTotalMass()))
                        local evt = PhysicalImpulseEvent.new(); evt.radius = 1.5
                        evt.worldPosition = Vector3.new(vp.x, vp.y, vp.z + 0.35)
                        evt.worldImpulse = Vector3.new(vf.x * 8.5 * mass, vf.y * 8.5 * mass, 0.45 * mass)
                        v:QueueEvent(evt); return "wait"
                    elseif ctx.stepElapsed >= 1.80 then
                        return "abort", string.format("Hella park-lock stuck before wheelie sparks (spd=%.2f)", spd)
                    end
                    return "wait"
                end
            },
            {
                name = "engage_nos_and_wait_sparks", timeoutSec = 8.0,
                fn = function(ctx, _)
                    local d, v = helpers.getSystem("Edgerunners2079DriftPhysicsSystem"), ctx.data.veh
                    if not d or not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    if not ctx.data.nosOn then
                        ctx.data.nosOn = true; d:ResetWheelieSparkTelemetryForTest()
                        if not d:SetNosHoldForTest(true) then return "abort", "SetNosHoldForTest(true) returned false" end
                        ctx.data.spT = ctx.stepElapsed; return "wait"
                    end
                    local spAct, spCnt, rp, clr = d:IsWheelieSparksActive(), d:GetWheelieSparkPulseCount(), d:GetNosWheelieRelPitchDeg(), d:GetWheelieBumperClearanceM()
                    if spAct and spCnt >= 2 and rp >= 13.0 then
                        ctx.data.spPitch, ctx.data.spClear = rp, clr
                        return "done", string.format("Wheelie sparks ACTIVE: pitch=%.1f clear=%.3fm pulses=%d", rp, clr, spCnt)
                    end
                    if (ctx.stepElapsed - ctx.data.spT) > 4.5 then
                        return "abort", string.format("Wheelie sparks did not ignite: act=%s cnt=%d pitch=%.1f clear=%.3f", tostring(spAct), spCnt, rp, clr)
                    end
                    return "wait"
                end
            },
            helpers.requestScreenshotStep(name, "sparks_01_peak_scrape", { requireCapture = true }),
            {
                name = "hold_for_second_spark_frame", timeoutSec = 4.0,
                fn = function(ctx, _)
                    if ctx.stepElapsed < 0.35 then return "wait" end
                    local d = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    return "done", string.format("Second spark frame ready (pulses=%d)", d and d:GetWheelieSparkPulseCount() or 0)
                end
            },
            helpers.requestScreenshotStep(name, "sparks_02_sustained_scrape", { requireCapture = true }),
            {
                name = "release_nos_verify_sparks_stop", timeoutSec = 8.0,
                fn = function(ctx, _)
                    local d = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if not d then return "abort", "Missing DriftPhysicsSystem" end
                    if not ctx.data.relSent then ctx.data.relSent = true; ctx.data.relT = ctx.stepElapsed; d:SetNosHoldForTest(false); return "wait" end
                    if d:IsWheelieSparksActive() or d:IsNosWheelieSettling() then
                        if (ctx.stepElapsed - ctx.data.relT) > 5.0 then return "abort", "Sparks did not stop after release" end
                        return "wait"
                    end
                    return "done", string.format("Sparks stopped cleanly (peakPitch=%.1f clear=%.3fm pulses=%d)", ctx.data.spPitch or 0, ctx.data.spClear or 0, d:GetWheelieSparkPulseCount())
                end
            },
            helpers.requestScreenshotStep(name, "sparks_03_settled_off", { requireCapture = true }),
            { name = "cleanup_sparks_probe", fn = function(ctx, _) cleanupHella(helpers, ctx); return "done", "Cleaned up" end }
        }
        return wrapCleanup(steps, function(ctx) cleanupHella(helpers, ctx) end)
    end)
end
