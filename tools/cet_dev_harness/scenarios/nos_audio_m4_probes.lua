-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (nos_audio_m4_probes)
-- Loaded via loadfile("scenarios/nos_audio_m4_probes.lua") by scenarios.lua.
-- Atomic probe for F3/F8: Audioware 1.12.3 3D spatial NOS boost loop & standstill purge
-- Strictly invokes REDscript wrappers on Edgerunners2079DriftPhysicsSystem (zero Audioware Lua calls).

return function(register, shared)
    local function posAdvancing(a, b, maxClip)
        if a == nil or b == nil or a < 0 or b < 0 then return false end
        local d = math.abs(b - a)
        return d > 0.12 and d < (maxClip - 0.10)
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

    local function cleanupAudio(helpers, ctx)
        local d = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
        local g = helpers.getSystem("Edgerunners2079GarageTuningSystem")
        local s = helpers.getSystem("Edgerunners2079StateSystem")
        local pl = Game.GetPlayer()
        if d then
            pcall(function()
                d:SetNosHoldForTest(false); d:StopNosPurge(); d:StopNosWheelie(); d:ResetWheelieTuneForTest()
            end)
        end
        if g and pl then
            pcall(function() local mv = pl:GetMountedVehicle(); if mv then g:UnmountPlayerFromVehicle(mv) end end)
            pcall(function() g:DespawnShowcaseVehicle(3) end)
        end
        if s then pcall(function() s:ResetSlotCustomFacts(3) end) end
        if ctx and ctx.data then ctx.data.veh = nil end
    end

    register("probe_nos_spatial_audio", function(helpers, params)
        local steps = {
            helpers.waitGameplayReadyStep("wait_ready", 3.0),
            {
                name = "nos_audio_manifest_durations", timeoutSec = 10.0,
                fn = function(ctx, _)
                    local d = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if not d then return "abort", "Missing DriftPhysicsSystem" end
                    local dBoost = d:GetNosClipDurationForTest("cb2079_nos_boost_loop")
                    local dPurge = d:GetNosClipDurationForTest("cb2079_nos_purge")
                    if dBoost < 1.8 or dBoost > 2.2 then return "abort", string.format("cb2079_nos_boost_loop dur %.3f OOB [1.8,2.2]", dBoost) end
                    if dPurge < 1.2 or dPurge > 1.6 then return "abort", string.format("cb2079_nos_purge dur %.3f OOB [1.2,1.6]", dPurge) end
                    ctx.data.dBoost, ctx.data.dPurge = dBoost, dPurge
                    return "done", string.format("Audioware NOS durations OK: boost=%.3fs purge=%.3fs", dBoost, dPurge)
                end
            },
            {
                name = "prep_road_nos_audio", timeoutSec = 22.0,
                fn = function(ctx, _)
                    local g = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local s = helpers.getSystem("Edgerunners2079StateSystem")
                    local d = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local p = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local pl = Game.GetPlayer()
                    if not g or not s or not pl then return "abort", "Missing systems" end
                    if not ctx.data.tpSent then
                        ctx.data.tpSent = true; ctx.data.tpT = ctx.stepElapsed
                        if d then d:SetNosHoldForTest(false); d:StopNosPurge(); d:ResetNosAudioTelemetryForTest() end
                        if p then p:ClearWantedLevelForTest() end
                        Game.GetTeleportationFacility():Teleport(pl, Vector4.new(-1206.0, -960.0, 22.0, 1.0), EulerAngles.new(0, 0, 0))
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.tpT) < 0.8 then return "wait" end
                    if not ctx.data.stagePrepped then
                        ctx.data.stagePrepped = true; g:PrepareShowcaseStage(); s:ResetSlotCustomFacts(3)
                        ctx.data.simStart = nil; ctx.data.wallStart = nil; return "wait"
                    end
                    if helpers.isPreGameNow() or helpers.isInMenuNow() then ctx.data.simStart = nil; return "wait" end
                    local simNow = helpers.getSimTimeSec()
                    if simNow <= 0.0 then return "wait" end
                    if not ctx.data.simStart then ctx.data.simStart = simNow; ctx.data.wallStart = ctx.stepElapsed; return "wait" end
                    if (simNow - ctx.data.simStart) < 1.5 or (ctx.stepElapsed - ctx.data.wallStart) < 1.5 then return "wait" end
                    return "done", "Road stage ready for NOS audio probe"
                end
            },
            helpers.waitGameplayReadyStep("wait_post_stage_nos_audio", 3.0),
            {
                name = "summon_and_mount_hella_nos_audio", timeoutSec = 40.0,
                fn = function(ctx, _)
                    local g = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local d = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pl = Game.GetPlayer()
                    if not g or not d or not pl then return "abort", "Missing systems" end
                    if not ctx.data.spawned then
                        ctx.data.spawned = true
                        local prevV = g:GetLastAttachedVehicle()
                        ctx.data.prevHash = (prevV and prevV:IsAttached()) and prevV:GetEntityID().hash or nil
                        g:SpawnBeaterForShowcase(3); return "wait"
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
                            ctx.data.aiStopT = ctx.data.aiStopT or ctx.stepElapsed
                            if (ctx.stepElapsed - ctx.data.aiStopT) >= 0.50 then ctx.data.aiYielded = true end
                        else
                            ctx.data.aiStopT = nil
                            if (ctx.stepElapsed - ctx.data.aiStartT) > 8.0 then ctx.data.aiYielded = true end
                        end
                        return "wait"
                    end
                    local m = pl:GetMountedVehicle()
                    if not m or not m:IsPlayerDriver() then
                        if not ctx.data.mntT or (ctx.stepElapsed - ctx.data.mntT) >= 2.0 then
                            ctx.data.mntT = ctx.stepElapsed; v:ForceBrakesUntilStoppedOrFor(0.05); g:MountPlayerInVehicle(v)
                        end
                        return "wait"
                    end
                    if not ctx.data.mountedAt then
                        ctx.data.mountedAt = ctx.stepElapsed; v:TurnEngineOn(true); v:ForceBrakesUntilStoppedOrFor(0.01); return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mountedAt) < 1.2 then return "wait" end
                    d:EnsureTickLoopStarted(); d:SetNitrousChargeForTest(100.0)
                    return "done", "Hella mounted & ready"
                end
            },
            {
                name = "nos_audio_purge_oneshot_and_stop", timeoutSec = 16.0,
                fn = function(ctx, _)
                    local d, v = helpers.getSystem("Edgerunners2079DriftPhysicsSystem"), ctx.data.veh
                    if not d or not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    local ph = ctx.data.pPhase
                    if ph == nil then
                        if not d:IsNosEmitterRegistered(v) then d:PrepareVehicleNosEmitter(v) end
                        ctx.data.pStart0 = d:GetNosAudioPurgeStartCount()
                        if not d:TriggerNosPurgeForTest(v) then return "abort", "TriggerNosPurgeForTest returned false" end
                        ctx.data.pPhase = "waitPos"; ctx.data.pT = ctx.stepElapsed; return "wait"
                    elseif ph == "waitPos" then
                        local pos = d:GetNosPurgeAudioPosition()
                        if pos >= 0.0 then ctx.data.pPosA = pos; ctx.data.pPhase = "win"; ctx.data.pT = ctx.stepElapsed; return "wait" end
                        if (ctx.stepElapsed - ctx.data.pT) > 3.5 then return "abort", "cb2079_nos_purge Position() stayed <0" end
                        return "wait"
                    elseif ph == "win" then
                        if (ctx.stepElapsed - ctx.data.pT) < 0.45 then return "wait" end
                        local posB = d:GetNosPurgeAudioPosition()
                        if not posAdvancing(ctx.data.pPosA, posB, ctx.data.dPurge or 1.4) then
                            return "abort", string.format("NOS purge position did not advance: %.3f->%.3f", ctx.data.pPosA, posB)
                        end
                        d:StopNosPurge(); ctx.data.pPhase = "stopped"; ctx.data.pT = ctx.stepElapsed; return "wait"
                    elseif ph == "stopped" then
                        if (ctx.stepElapsed - ctx.data.pT) < 0.25 then return "wait" end
                        if d:GetNosPurgeAudioPosition() >= 0.0 or (d:GetNosAudioPurgeStartCount() - ctx.data.pStart0) < 1 or not d:IsNosEmitterRegistered(v) then
                            return "abort", "NOS purge stop/registration check failed"
                        end
                        return "done", "NOS purge 3D spatial one-shot PASS"
                    end
                    return "wait"
                end
            },
            helpers.requestKeyPulseStep("wake_w_nos_audio", "W", { holdMs = 1800 }),
            {
                name = "launch_gate_nos_audio", timeoutSec = 5.0,
                fn = function(ctx, _)
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x^2 + vel.y^2)
                    if spd >= 2.2 then
                        return "done", string.format("Hella rolling (spd=%.2f m/s) -> ready for moving NOS boost audio", spd)
                    elseif not ctx.data.audioWakeImpDone and ctx.stepElapsed >= 0.45 then
                        ctx.data.audioWakeImpDone = true
                        v:TurnEngineOn(true); v:ForceBrakesUntilStoppedOrFor(0.01)
                        local vf, vp = v:GetWorldForward(), v:GetWorldPosition()
                        local mass = math.max(650.0, math.min(2600.0, v:GetTotalMass()))
                        local evt = PhysicalImpulseEvent.new(); evt.radius = 1.5
                        evt.worldPosition = Vector3.new(vp.x, vp.y, vp.z + 0.35)
                        evt.worldImpulse = Vector3.new(vf.x * 8.5 * mass, vf.y * 8.5 * mass, 0.45 * mass)
                        v:QueueEvent(evt); return "wait"
                    elseif ctx.stepElapsed >= 1.80 then
                        return "abort", string.format("Hella park-lock stuck before NOS boost audio (spd=%.2f)", spd)
                    end
                    return "wait"
                end
            },
            {
                name = "nos_audio_boost_loop_release_and_unmount", timeoutSec = 22.0,
                fn = function(ctx, _)
                    local d = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local g = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.veh
                    if not d or not g or not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    local ph = ctx.data.bPhase
                    if ph == nil then
                        ctx.data.bStop0, ctx.data.fs0 = d:GetNosAudioBoostStopCount(), d:GetNosAudioFailsafeStopCount()
                        if not d:SetNosHoldForTest(true) then return "abort", "SetNosHoldForTest(true) returned false" end
                        ctx.data.bPhase = "waitPos"; ctx.data.bT = ctx.stepElapsed; return "wait"
                    elseif ph == "waitPos" then
                        local pos = d:GetNosBoostAudioPosition()
                        if pos >= 0.0 then ctx.data.bPosA = pos; ctx.data.bStartWall = ctx.stepElapsed; ctx.data.bPhase = "win1"; ctx.data.bT = ctx.stepElapsed; return "wait" end
                        if (ctx.stepElapsed - ctx.data.bT) > 4.0 then return "abort", "cb2079_nos_boost_loop Position() stayed <0" end
                        return "wait"
                    elseif ph == "win1" then
                        if (ctx.stepElapsed - ctx.data.bT) < 0.55 then return "wait" end
                        local posB = d:GetNosBoostAudioPosition()
                        if not posAdvancing(ctx.data.bPosA, posB, ctx.data.dBoost or 2.0) then return "abort", string.format("Boost loop stalled: %.3f->%.3f", ctx.data.bPosA, posB) end
                        ctx.data.bPhase = "pastLoop"; return "wait"
                    elseif ph == "pastLoop" then
                        if (ctx.stepElapsed - ctx.data.bStartWall) < 2.45 then return "wait" end
                        ctx.data.bPosC = d:GetNosBoostAudioPosition(); ctx.data.bPhase = "win2"; ctx.data.bT = ctx.stepElapsed; return "wait"
                    elseif ph == "win2" then
                        if (ctx.stepElapsed - ctx.data.bT) < 0.50 then return "wait" end
                        local posD = d:GetNosBoostAudioPosition()
                        if not posAdvancing(ctx.data.bPosC, posD, ctx.data.dBoost or 2.0) then return "abort", string.format("Boost loop failed after wrap: %.3f->%.3f", ctx.data.bPosC, posD) end
                        d:SetNosHoldForTest(false); ctx.data.bPhase = "checkRel"; ctx.data.bT = ctx.stepElapsed; return "wait"
                    elseif ph == "checkRel" then
                        if (ctx.stepElapsed - ctx.data.bT) < 0.25 then return "wait" end
                        if d:IsNosBoostAudioActive() or d:GetNosBoostAudioPosition() >= 0.0 or (d:GetNosAudioBoostStopCount() - ctx.data.bStop0) < 1 then
                            return "abort", "Boost audio did not stop on release"
                        end
                        d:TriggerNitrous(); ctx.data.bPhase = "waitRe"; ctx.data.bT = ctx.stepElapsed; return "wait"
                    elseif ph == "waitRe" then
                        if not d:IsNosBoostAudioActive() then
                            if (ctx.stepElapsed - ctx.data.bT) > 3.0 then return "abort", "TriggerNitrous did not restart boost audio" end
                            return "wait"
                        end
                        g:UnmountPlayerFromVehicle(v); ctx.data.bPhase = "checkUnm"; ctx.data.bT = ctx.stepElapsed; return "wait"
                    elseif ph == "checkUnm" then
                        local pl = Game.GetPlayer()
                        if pl and pl:GetMountedVehicle() then
                            if (ctx.stepElapsed - ctx.data.bT) > 5.0 then return "abort", "Unmount timed out" end
                            return "wait"
                        end
                        if d:IsNosBoostAudioActive() or d:GetNosBoostAudioPosition() >= 0.0 then return "abort", "Boost audio leaked after unmount" end
                        local fsD = d:GetNosAudioFailsafeStopCount() - ctx.data.fs0
                        if fsD < 1 then return "abort", "Mid-boost unmount did not increment failsafeStopCount" end
                        return "done", string.format("NOS boost loop (>2.45s), release stop & unmount fail-safe PASS (fsD=%d)", fsD)
                    end
                    return "wait"
                end
            },
            {
                name = "nos_audio_despawn_cleanup", timeoutSec = 10.0,
                fn = function(ctx, _)
                    local d, g, v = helpers.getSystem("Edgerunners2079DriftPhysicsSystem"), helpers.getSystem("Edgerunners2079GarageTuningSystem"), ctx.data.veh
                    if not ctx.data.despSent then
                        ctx.data.despSent = true; ctx.data.despT = ctx.stepElapsed
                        if g then g:DespawnShowcaseVehicle(3) end
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.despT) < 2.8 then
                        if v and v:IsAttached() then return "wait" end
                        if d and v and d:IsNosEmitterRegistered(v) then return "wait" end
                    end
                    if v and v:IsAttached() and d and d:IsNosEmitterRegistered(v) then return "abort", "NOS emitter remained registered after despawn" end
                    cleanupAudio(helpers, ctx)
                    return "done", "Despawn & OnGameDetach NOS emitter cleanup PASS"
                end
            }
        }
        return wrapCleanup(steps, function(ctx) cleanupAudio(helpers, ctx) end)
    end)
end
