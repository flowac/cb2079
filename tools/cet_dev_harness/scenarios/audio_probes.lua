-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (audio_probes)
-- Milestone 1 A1: Codeware + Audioware co-install boot, 3D vehicle emitter playback,
-- Stop mid-play, loop persistence, pause menu and ECU modal playback, emitter detach cleanup.
-- All Audioware calls go through typed REDscript instance wrappers on GarageTuningSystem.

return function(register, shared)
    local SOUND_NAME = "cb2079_a1_probe_tone"
    local UNKNOWN_SOUND = "cb2079_a1_missing_id_control"
    local EMITTER_TAG = "Edgerunners2079"
    local AUX_TAG = "Edgerunners2079Aux"
    local TEST_RECORD = "Vehicle.v_sport2_porsche_911turbo_player"

    local function hashEq(a, b)
        if a == nil or b == nil then return false end
        local ok, eq = pcall(function() return tostring(a.hash) == tostring(b.hash) end)
        return ok and eq == true
    end

    local function getGarage(helpers)
        return helpers.getSystem("Edgerunners2079GarageTuningSystem")
    end

    local function posOf(garageSys, ev)
        if garageSys == nil or ev == nil then return nil, "nil system or handle" end
        local ok, p = pcall(function() return garageSys:Cb2079A1EventPosition(ev) end)
        if not ok then return nil, tostring(p) end
        if type(p) ~= "number" then return nil, "non-number position" end
        return p, nil
    end

    local function stopHandle(garageSys, ev)
        if garageSys ~= nil and ev ~= nil then
            pcall(function() garageSys:Cb2079A1EventStop(ev) end)
        end
    end

    -- Measurement windows are < clip duration (1.5s): a playing handle changes position by
    -- w or (L - w), both inside (0.15, 1.25); paused/stopped handles change by < 0.05s.
    local function posAdvancing(a, b)
        if a == nil or b == nil or a < 0 or b < 0 then return false end
        local d = math.abs(b - a)
        return d > 0.15 and d < 1.25
    end

    local function posFrozenOrGone(a, b)
        if a == nil or b == nil then return false end
        if a < 0 and b < 0 then return true end
        if a >= 0 and b >= 0 and math.abs(b - a) < 0.05 then return true end
        return false
    end

    local function describeEcuBlocker(helpers) return helpers.describeEcuOpenBlocker() end

    local function isEidAttached(eid)
        if eid == nil then return false end
        local okE, ent = pcall(function() return Game.FindEntityByID(eid) end)
        if not okE or ent == nil then return false end
        local okA, att = pcall(function() return ent:IsAttached() == true end)
        return okA and att
    end

    local function tryOpenEcuBounded(st, ctx, uiSys, v, helpers, tag, failPrefix)
        local attemptsKey, tryTKey = tag .. "Attempts", tag .. "LastTryT"
        local attempts = st[attemptsKey] or 0
        if attempts > 0 and (ctx.stepElapsed - (st[tryTKey] or 0)) < 2.0 then return "wait", nil end
        st[attemptsKey] = attempts + 1
        st[tryTKey] = ctx.stepElapsed
        if uiSys:OpenEcuLaptopForVehicle(v) then return "opened", nil end
        local desc = helpers.describeEcuOpenBlocker()
        if st[attemptsKey] < 3 and helpers.isEcuBlockerTransient(desc) then
            table.insert(ctx.logs, string.format("%s_retry_%d: transient blocker | sim=%.3f | %s", tag, st[attemptsKey], helpers.getSimTimeSec(), desc))
            return "wait", nil
        end
        return "abort", string.format("%s (attempt=%d) | sim=%.3f | %s", failPrefix, st[attemptsKey], helpers.getSimTimeSec(), desc)
    end

    local function wrapStepsWithCleanup(steps, cleanupFn)
        for _, step in ipairs(steps) do
            if type(step) == "table" and type(step.fn) == "function" then
                local innerFn, cap, stepLabel = step.fn, tonumber(step.timeoutSec) or 20.0, tostring(step.name)
                step.fn = function(ctx, dt)
                    local okCall, status, msg = pcall(innerFn, ctx, dt)
                    if not okCall then cleanupFn(); return "abort", "Step exception (" .. stepLabel .. "): " .. tostring(status) end
                    if status == "abort" then cleanupFn(); return "abort", tostring(msg or ("Abort in " .. stepLabel)) end
                    if status == "wait" and ctx.stepElapsed >= math.max(1.0, cap - 1.5) then cleanupFn(); return "abort", "Step near-timeout guard (" .. stepLabel .. ")" end
                    return status, msg
                end
            end
        end
        return steps
    end

    local function isReg(garageSys, tagStr)
        if garageSys == nil or tagStr == nil then return false end
        local ok, res = pcall(function() return garageSys:Cb2079A1IsEmitterRegistered(tagStr) end)
        return ok and res == true
    end

    local function positionBesideCar(veh, lateralOffset, forwardOffset)
        local player = Game.GetPlayer()
        local vp = veh:GetWorldPosition()
        local vr = veh:GetWorldRight()
        local vf = veh:GetWorldForward()
        local px = vp.x + vr.x * lateralOffset + vf.x * forwardOffset
        local py = vp.y + vr.y * lateralOffset + vf.y * forwardOffset
        local yawDeg = math.deg(math.atan2(-(vp.x - px), vp.y - py))
        Game.GetTeleportationFacility():Teleport(player, Vector4.new(px, py, vp.z + 0.15, 1.0), EulerAngles.new(0.0, 0.0, yawDeg))
    end

    local function cleanupActive(state, helpers)
        local g = state.garageSys or getGarage(helpers)
        stopHandle(g, state.evLoop); state.evLoop = nil
        stopHandle(g, state.evPrev); state.evPrev = nil
        stopHandle(g, state.evS); state.evS = nil
        stopHandle(g, state.evDet); state.evDet = nil
        if g and state.vehId then
            if state.sndStr then pcall(function() g:Cb2079A1StopOnEmitter(state.sndStr, state.tagStr) end) end
            if state.tagStr then pcall(function() g:Cb2079A1UnregisterEmitter(state.tagStr) end) end
            if state.auxTagStr then pcall(function() g:Cb2079A1UnregisterEmitter(state.auxTagStr) end) end
        end
        local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
        local garageSys = getGarage(helpers)
        local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
        if uiSys then
            pcall(function()
                if uiSys:IsEcuLaptopOpen() or uiSys:HasActiveEcuController() then uiSys:CloseEcuLaptop() end
            end)
        end
        if garageSys then pcall(function() garageSys:ClearEcuTargetVehicle() end) end
        local v = state.veh
        if v then
            local stillAttached = false
            pcall(function() stillAttached = v:IsAttached() == true end)
            if stillAttached and state.doorOpened then
                pcall(function()
                    local vc = v:GetVehicleComponent()
                    if vc then
                        if state.trunkFallback then vc:Cb2079DispatchRealTrunkEvent(false)
                        else vc:Cb2079DispatchRealHoodEvent(false) end
                    end
                end)
            end
            if stillAttached then
                pcall(function()
                    local vs = Game.GetVehicleSystem()
                    if vs then vs:DespawnPlayerVehicle(GarageVehicleID.Resolve(TEST_RECORD)) end
                end)
                pcall(function()
                    if exEntitySpawner and exEntitySpawner.Despawn and v:IsAttached() then exEntitySpawner.Despawn(v) end
                end)
            end
            state.veh = nil
        end
        if stateSys and state.hoodReqChanged and state.origHoodReq ~= nil then
            pcall(function() stateSys:SetHoodRequiredForEcu(state.origHoodReq) end)
            state.hoodReqChanged = false
        end
        if stateSys and state.preSlot ~= nil and tonumber(state.preSlot) ~= nil and tonumber(state.preSlot) < 0
            and state.allocatedSlot ~= nil and tonumber(state.allocatedSlot) >= 17 then
            pcall(function() stateSys:ResetSlotCustomFacts(tonumber(state.allocatedSlot)) end)
            state.allocatedSlot = nil
        end
    end

    register("probe_audioware_codeware_boot", function(helpers, params)
        local state = { phase = nil, phaseT = 0.0 }

        local steps = {
            helpers.waitGameplayReadyStep("a1_wait_gameplay_ready", 3.0),

            {
                name = "a1_boot_codeware_and_systems",
                timeoutSec = 30.0,
                fn = function(ctx, _)
                    if state.bootDone then return "done", "boot co-install checks complete" end
                    local container = Game.GetScriptableSystemsContainer()
                    if not container then return "abort", "ScriptableSystemsContainer missing" end
                    local cwLoc = container:Get("Codeware.Localization.LocalizationSystem")
                    local awSub = container:Get("Audioware.SubtitleSubSystem")
                    local s76 = container:Get("Edgerunners2076.EdgerunnersStateSystem")
                    local s78 = container:Get("Edgerunners2078.Edgerunners2078StateSystem")
                    local s79 = helpers.getSystem("Edgerunners2079StateSystem")
                    local g = getGarage(helpers)
                    if cwLoc == nil then return "abort", "Codeware LocalizationSystem not attached in container" end
                    if awSub == nil then return "abort", "Audioware.SubtitleSubSystem not attached in container" end
                    if s76 == nil or s78 == nil then
                        return "abort", string.format("Sibling mods missing from container: cb2076=%s cb2078=%s",
                            tostring(s76 ~= nil), tostring(s78 ~= nil))
                    end
                    if s79 == nil or g == nil then return "abort", "cb2079 state/garage system missing" end
                    if not exEntitySpawner or not exEntitySpawner.SpawnRecord then
                        return "abort", "Codeware exEntitySpawner.SpawnRecord unavailable from Lua"
                    end
                    if not TweakDB:GetRecord(TweakDBID.new(TEST_RECORD)) then
                        return "abort", "Missing TweakDB record " .. TEST_RECORD
                    end
                    local verOk, verStr = pcall(function() return g:Cb2079A1AudioVersion() end)
                    if not verOk or type(verStr) ~= "string" or verStr == "" then
                        return "abort", "AudioSystemExt.Version() wrapper failed: " .. tostring(verStr)
                    end
                    state.garageSys = g
                    state.extVersion = verStr
                    state.sndStr = SOUND_NAME
                    state.unkStr = UNKNOWN_SOUND
                    state.tagStr = EMITTER_TAG
                    state.auxTagStr = AUX_TAG
                    local hoodOk, hoodOrig = pcall(function() return s79:IsHoodRequiredForEcu() end)
                    if hoodOk then
                        state.origHoodReq = hoodOrig
                        s79:SetHoodRequiredForEcu(false)
                        state.hoodReqChanged = true
                    end
                    local slotOk, preSlot = pcall(function() return s79:GetSlotForRecord(TweakDBID.new(TEST_RECORD)) end)
                    state.preSlot = slotOk and preSlot or -1
                    ctx.data.results = {
                        audiowareVersionString = verStr,
                        codewareSystem = true,
                        audiowareSystem = true,
                        cb2076System = true,
                        cb2078System = true
                    }
                    state.bootDone = true
                    return "done", "A1 boot co-install OK: Codeware + Audioware + cb2076 + cb2078 + cb2079 systems attached, Audioware Version()=" .. verStr
                end
            },

            {
                name = "a1_spawn_player_car",
                timeoutSec = 50.0,
                fn = function(ctx, _)
                    local g = state.garageSys
                    local vs = Game.GetVehicleSystem()
                    if not vs or not g then return "abort", "VehicleSystem or GarageTuningSystem missing for summon" end
                    local v = state.veh
                    if not v or not v:IsAttached() then
                        local cand = g:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and hashEq(cand:GetRecordID(), TweakDBID.new(TEST_RECORD)) then
                            v = cand
                            state.veh = v
                            state.vehId = v:GetEntityID()
                            g:Cb2079A1SetProbeTarget(v)
                            state.attachT = ctx.stepElapsed
                            pcall(function() v:TurnEngineOn(false) end)
                            pcall(function() v:ForceBrakesUntilStoppedOrFor(15.0) end)
                        else
                            if not state.spawnRequested then
                                vs:SpawnPlayerVehicle(gamedataVehicleType.Car, TweakDBID.new(TEST_RECORD), false)
                                state.spawnRequested = true
                                state.spawnT = ctx.stepElapsed
                            elseif ctx.stepElapsed - state.spawnT > 25.0 and not state.spawnRetried then
                                state.spawnRetried = true
                                state.spawnT = ctx.stepElapsed
                                vs:SpawnPlayerVehicle(gamedataVehicleType.Car, TweakDBID.new(TEST_RECORD), false)
                            end
                            return "wait"
                        end
                    end
                    if not v or not v:IsAttached() then return "abort", "Summoned vehicle detached during settle" end
                    pcall(function() v:ForceBrakesUntilStoppedOrFor(15.0) end)
                    local vz = math.abs(v:GetLinearVelocity().z)
                    if (ctx.stepElapsed - (state.attachT or ctx.stepElapsed)) < 3.5 or vz > 0.3 then return "wait" end
                    return "done", "Player-garage summon attached and settled >=3.5s"
                end
            },

            {
                name = "a1_teleport_beside_car",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    if state.tpDone then return "done", "already positioned beside car" end
                    positionBesideCar(state.veh, 3.0, 0.5)
                    state.tpDone = true
                    return "done", "Player teleported beside probe vehicle"
                end
            },
            helpers.waitGameplayReadyStep("a1_wait_after_tp", 3.0),

            {
                name = "a1_manifest_register_unregister",
                timeoutSec = 30.0,
                fn = function(ctx, _)
                    local g = state.garageSys
                    if not state.manifestChecked then
                        local durOk, dur = pcall(function() return g:Cb2079A1AudioDuration(state.sndStr) end)
                        if not durOk or type(dur) ~= "number" then return "abort", "AudioDuration wrapper failed: " .. tostring(dur) end
                        local unkOk, unk = pcall(function() return g:Cb2079A1AudioDuration(state.unkStr) end)
                        if not unkOk or type(unk) ~= "number" then return "abort", "AudioDuration unknown-id wrapper failed: " .. tostring(unk) end
                        if dur < 1.0 or dur > 2.0 then
                            return "abort", string.format("Manifest sound duration unexpected: %.3f (expected ~1.500s)", dur)
                        end
                        if unk >= 0 then
                            return "abort", "Duration() returned non-negative for unregistered ID: " .. tostring(unk)
                        end
                        state.dur = dur
                        local cntOk, baseCount = pcall(function() return g:Cb2079A1EmittersCount() end)
                        state.baseCount = cntOk and baseCount or 0
                        ctx.data.results.durationSec = dur
                        ctx.data.results.unknownDurationSec = unk
                        ctx.data.results.emittersCountBaseline = state.baseCount
                        state.manifestChecked = true
                    end
                    if not state.regStarted then
                        local regOk, regRet = pcall(function() return g:Cb2079A1RegisterEmitter(state.tagStr) end)
                        if not regOk then return "abort", "RegisterEmitter wrapper threw: " .. tostring(regRet) end
                        state.regRawRet = regRet == true
                        state.regStarted = true
                        state.phaseT = ctx.stepElapsed
                        return "wait"
                    end
                    if not isReg(g, state.tagStr) then
                        if ctx.stepElapsed - state.phaseT > 6.0 then return "abort", "Main emitter tag not registered after RegisterEmitter" end
                        return "wait"
                    end
                    ctx.data.results.registerRawReturn = state.regRawRet
                    if not state.auxStage then state.auxStage = "startAux" end
                    if state.auxStage == "startAux" then
                        local auxOk, auxRet = pcall(function() return g:Cb2079A1RegisterEmitter(state.auxTagStr) end)
                        if not auxOk then return "abort", "Aux RegisterEmitter threw: " .. tostring(auxRet) end
                        state.auxRegRet = auxRet == true
                        state.auxStage = "waitAuxReg"
                        state.auxT = ctx.stepElapsed
                        return "wait"
                    elseif state.auxStage == "waitAuxReg" then
                        if isReg(g, state.auxTagStr) then
                            local uOk, uRet = pcall(function() return g:Cb2079A1UnregisterEmitter(state.auxTagStr) end)
                            if not uOk then return "abort", "UnregisterEmitter threw: " .. tostring(uRet) end
                            state.auxUnregRet = uRet == true
                            state.auxStage = "waitAuxUnreg"
                            state.auxT = ctx.stepElapsed
                            return "wait"
                        end
                        if ctx.stepElapsed - state.auxT > 6.0 then return "abort", "Aux tag registration never became visible" end
                        return "wait"
                    elseif state.auxStage == "waitAuxUnreg" then
                        if not isReg(g, state.auxTagStr) then
                            state.explicitUnregOk = state.auxRegRet and state.auxUnregRet
                            if not isReg(g, state.tagStr) then
                                return "abort", "Main emitter tag lost when unregistering aux tag"
                            end
                            ctx.data.results.explicitUnregisterRawReturns = state.explicitUnregOk
                            return "done", string.format("Manifest Duration=%.3fs verified (unknown=%.1f); RegisterEmitter/IsRegisteredEmitter true, explicit UnregisterEmitter raw=%s aux clean, rawReg=%s",
                                state.dur, ctx.data.results.unknownDurationSec, tostring(state.auxUnregRet), tostring(state.regRawRet))
                        end
                        if ctx.stepElapsed - state.auxT > 6.0 then return "abort", "Aux tag remained registered after UnregisterEmitter" end
                        return "wait"
                    end
                    return "wait"
                end
            },

            {
                name = "a1_loop_on_emitter",
                timeoutSec = 35.0,
                fn = function(ctx, _)
                    local g = state.garageSys
                    local lphase = state.loopPhase
                    if lphase == nil then
                        local ev = g:Cb2079A1PlayLoopOnVehicle(state.veh, state.sndStr, state.tagStr)
                        if ev == nil then return "abort", "Cb2079A1PlayLoopOnVehicle returned nil" end
                        state.evLoop = ev
                        state.loopPhase = "waitFirstPos"
                        state.loopPhaseT = ctx.stepElapsed
                        return "wait"
                    elseif lphase == "waitFirstPos" then
                        local p, pErr = posOf(g, state.evLoop)
                        if p == nil then return "abort", "loop handle Position error: " .. tostring(pErr) end
                        if p >= 0 then
                            state.sA = p
                            state.loopPlayStartT = ctx.stepElapsed
                            state.loopPhase = "win1"
                            state.loopPhaseT = ctx.stepElapsed
                            return "wait"
                        end
                        if ctx.stepElapsed - state.loopPhaseT > 6.0 then
                            return "abort", "Loop handle Position() stayed <0 for 6s after QueueEvent (spatial emitter playback not starting)"
                        end
                        return "wait"
                    elseif lphase == "win1" then
                        if ctx.stepElapsed - state.loopPhaseT < 0.7 then return "wait" end
                        local sB = posOf(g, state.evLoop)
                        if not posAdvancing(state.sA, sB) then
                            return "abort", string.format("Initial emitter playback not advancing: p1=%s p2=%s", tostring(state.sA), tostring(sB))
                        end
                        state.loopPhase = "pastNaturalEnd"
                        state.loopPhaseT = ctx.stepElapsed
                        return "wait"
                    elseif lphase == "pastNaturalEnd" then
                        local playSec = ctx.stepElapsed - state.loopPlayStartT
                        local targetSec = math.max(3.5, 2.6 * state.dur)
                        if playSec < targetSec then return "wait" end
                        local cA = posOf(g, state.evLoop)
                        state.cA = cA
                        state.loopPlaySeconds = playSec
                        state.loopPhase = "win2"
                        state.loopPhaseT = ctx.stepElapsed
                        return "wait"
                    elseif lphase == "win2" then
                        if ctx.stepElapsed - state.loopPhaseT < 0.7 then return "wait" end
                        local cB = posOf(g, state.evLoop)
                        if not posAdvancing(state.cA, cB) then
                            return "abort", string.format("Loop sound stopped or froze past clip duration: playSec=%.2f p1=%s p2=%s dur=%.2f",
                                state.loopPlaySeconds, tostring(state.cA), tostring(cB), state.dur)
                        end
                        state.loopOk = true
                        ctx.data.results.loopVerified = true
                        ctx.data.results.loopPlaySeconds = state.loopPlaySeconds
                        return "done", string.format("Spatial 3D emitter loop via AudioSettingsExt.loop verified: position advancing after %.2fs (>2x clip %.3fs)", state.loopPlaySeconds, state.dur)
                    end
                    return "wait"
                end
            },

            helpers.requestKeyPulseStep("a1_pause_open_esc", "ESC", { holdMs = 120 }),
            {
                name = "a1_pause_freeze_measure",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local g = state.garageSys
                    local inMenu = helpers.isInMenuNow()
                    if not inMenu then
                        if state.pauseSeen then
                            return "abort", "Pause menu closed unexpectedly during freeze measurement"
                        end
                        if ctx.stepElapsed < 6.0 then return "wait" end
                        return "abort", "IsInMenu blackboard never became true after ESC pause pulse"
                    end
                    state.pauseSeen = true
                    if not state.menuInT then state.menuInT = ctx.stepElapsed end
                    local inSec = ctx.stepElapsed - state.menuInT
                    if not state.pauseP1 then
                        if inSec < 2.0 then return "wait" end
                        local p = posOf(g, state.evLoop)
                        if p == nil then return "abort", "Position error inside pause menu" end
                        if p < 0 then
                            if inSec > 5.0 then return "abort", "Loop handle Position() <0 inside pause menu (handle lost on pause)" end
                            return "wait"
                        end
                        state.pauseP1 = p
                        state.pauseWinT = ctx.stepElapsed
                        return "wait"
                    end
                    if ctx.stepElapsed - state.pauseWinT < 0.75 then return "wait" end
                    local p2 = posOf(g, state.evLoop)
                    if p2 == nil or p2 < 0 then return "abort", "Loop handle Position invalid on second pause sample: " .. tostring(p2) end
                    local delta = math.abs(p2 - state.pauseP1)
                    state.pauseDelta = delta
                    if delta >= 0.06 then
                        return "abort", string.format("Position advanced by %.4fs during pause menu (expected paused playback)", delta)
                    end
                    state.pauseFrozen = true
                    ctx.data.results.pauseInMenu = true
                    ctx.data.results.pausePosDeltaSec = delta
                    return "done", string.format("Pause menu pauses Audioware emitter playback: |posDelta|=%.4fs over 0.75s window", delta)
                end
            },
            helpers.requestKeyPulseStep("a1_pause_close_esc", "ESC", { holdMs = 120 }),
            helpers.waitGameplayReadyStep("a1_after_pause_close_ready", 3.0),

            {
                name = "a1_pause_resume_check",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local g = state.garageSys
                    if not state.resA then
                        local p = posOf(g, state.evLoop)
                        if p == nil or p < 0 then return "abort", "Loop handle lost after pause menu resume: " .. tostring(p) end
                        state.resA = p
                        state.resT = ctx.stepElapsed
                        return "wait"
                    end
                    if ctx.stepElapsed - state.resT < 0.75 then return "wait" end
                    local rB = posOf(g, state.evLoop)
                    if not posAdvancing(state.resA, rB) then
                        return "abort", string.format("Emitter sound did not resume after pause menu closed: p1=%s p2=%s", tostring(state.resA), tostring(rB))
                    end
                    state.resumeDelta = math.abs(rB - state.resA)
                    ctx.data.results.resumeAfterPauseDeltaSec = state.resumeDelta
                    return "done", string.format("Audioware loop resumed after pause menu close (delta=%.3fs)", state.resumeDelta)
                end
            },

            {
                name = "a1_ecu_teleport_hood",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    if state.ecuTpDone then return "done", "already at hood spot" end
                    local v = state.veh
                    local vc = v:GetVehicleComponent()
                    state.trunkFallback = (vc and vc:Cb2079IsTrunkFallbackCar()) == true
                    local dir = state.trunkFallback and -1.0 or 1.0
                    positionBesideCar(v, 2.0, 0.6 * dir)
                    state.ecuTpDone = true
                    return "done", "Player positioned at hood/trunk for real ECU modal"
                end
            },
            helpers.waitGameplayReadyStep("a1_ecu_post_tp_ready", 3.0),
            helpers.waitSimAdvancingNoExclusivePopupStep("a1_ecu_post_tp_sim_ready", 8.0),

            {
                name = "a1_ecu_open_modal",
                timeoutSec = 50.0,
                fn = function(ctx, _)
                    if not state.closeTracersInstalled then
                        state.closeTrace = {}
                        state.probeCtx = ctx
                        local targets = {
                            { "Edgerunners2079GarageUI", "CloseEcuLaptop" },
                            { "Edgerunners2079GarageUI", "NotifyEcuLaptopClosed" },
                            { "PopupsManager", "Cb2079CloseEcuLaptop" },
                            { "PopupsManager", "Cb2079ShowEcuLaptop" },
                            { "PopupsManager", "HideExclusivePopUps" },
                            { "PopupsManager", "OnCb2079EcuLaptopClosed" },
                            { "ShardNotificationController", "Cb2079CloseEcuModal" },
                            { "ShardNotificationController", "OnUninitialize" },
                            { "ShardNotificationController", "OnInitialize" },
                            { "PopupsManager", "OnPlayerDetach" },
                            { "Edgerunners2079GarageUI", "NotifyEcuLaptopOpened" }
                        }
                        for _, t in ipairs(targets) do
                            local cls, mth = t[1], t[2]
                            local ok = pcall(function()
                                Observe(cls, mth, function(self)
                                    local c = state.probeCtx
                                    local sec = c and c.stepElapsed or -1
                                    local inM = helpers.isInMenuNow()
                                    table.insert(state.closeTrace, string.format("%s.%s@%.3f(menu=%s)", mth, cls, sec, tostring(inM)))
                                end)
                            end)
                            table.insert(state.closeTrace, (ok and "obsOK:" or "obsFAIL:") .. mth)
                        end
                        state.closeTracersInstalled = true
                    end
                    local v = state.veh
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = getGarage(helpers)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not uiSys or not garageSys or not stateSys or not v or not v:IsAttached() then
                        return "abort", "Missing UI/garage/state system or vehicle for ECU modal"
                    end
                    local vc = v:GetVehicleComponent()
                    if not vc then return "abort", "VehicleComponent missing for ECU modal" end
                    local ep = state.ecuPhase
                    if ep == nil then
                        local dOk = false
                        if state.trunkFallback then dOk = vc:Cb2079DispatchRealTrunkEvent(true)
                        else dOk = vc:Cb2079DispatchRealHoodEvent(true) end
                        if not dOk then return "abort", "Real hood/trunk open dispatch returned false" end
                        state.doorOpened = true
                        state.ecuPhase = "door"
                        state.ecuT = ctx.stepElapsed
                        state.doorRetry = false
                        return "wait"
                    elseif ep == "door" then
                        local doorState = state.trunkFallback and vc:Cb2079GetTrunkDoorStateInt() or vc:Cb2079GetHoodDoorStateInt()
                        local elapsed = ctx.stepElapsed - state.ecuT
                        if doorState ~= 1 then
                            if elapsed >= 3.0 and not state.doorRetry then
                                state.doorRetry = true
                                if state.trunkFallback then vc:Cb2079DispatchRealTrunkEvent(true) else vc:Cb2079DispatchRealHoodEvent(true) end
                                state.ecuT = ctx.stepElapsed
                                return "wait"
                            end
                            if elapsed < 7.0 then return "wait" end
                            return "abort", "Hood/trunk door never reached open state 1: " .. tostring(doorState)
                        end
                        if elapsed < 3.0 then return "wait" end
                        if not garageSys:IsVehicleHoodReadyForEcu(v) then
                            if elapsed > 12.0 then return "abort", "IsVehicleHoodReadyForEcu stayed false" end
                            return "wait"
                        end
                        if not uiSys:OpenEcuLaptopForVehicle(v) then
                            return "abort", "OpenEcuLaptopForVehicle returned false for probe car | " .. describeEcuBlocker(helpers)
                        end
                        state.ecuPhase = "modal"
                        state.ecuModalStartT = ctx.stepElapsed
                        return "wait"
                    elseif ep == "modal" then
                        state.probeCtx = ctx
                        local modalReady = uiSys:IsEcuLaptopOpen() and uiSys:HasActiveEcuController() and uiSys:IsEcuRootVisible()
                        if not modalReady then
                            state.modalReadyT = nil
                            return "wait"
                        end
                        if not state.modalReadyT then
                            state.modalReadyT = ctx.stepElapsed
                            return "wait"
                        end
                        if (ctx.stepElapsed - state.modalReadyT) < 1.0 then return "wait" end
                        local sOk, slot = pcall(function() return stateSys:GetSlotForRecord(v:GetRecordID()) end)
                        if sOk then state.allocatedSlot = slot end
                        state.ecuOpened = true
                        return "done", "Real ECU laptop modal fully mounted and visible on probe vehicle (controller + root ready)"
                    end
                    return "wait"
                end
            },

            {
                name = "a1_ecu_modal_playback",
                timeoutSec = 40.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not uiSys then return "abort", "GarageUI system missing during ECU playback check" end
                    if state.ecuModPhase ~= "closing" and not uiSys:IsEcuLaptopOpen() then
                        local traceTxt = state.closeTrace and table.concat(state.closeTrace, " | ") or "no trace"
                        return "abort", "ECU laptop modal closed before playback check completed (phase=" .. tostring(state.ecuModPhase) .. " stepT=" .. string.format("%.3f", ctx.stepElapsed) .. "): " .. traceTxt
                    end
                    local g = state.garageSys
                    local mp = state.ecuModPhase
                    if mp == nil then
                        if state.ecuInMenu == nil then state.ecuInMenu = helpers.isInMenuNow() end
                        if ctx.stepElapsed < 1.5 then return "wait" end
                        local eA = posOf(g, state.evLoop)
                        if eA == nil or eA < 0 then return "abort", "Sustained loop handle lost before ECU modal measurement: " .. tostring(eA) end
                        state.ecuA = eA
                        state.ecuModPhase = "win"
                        state.ecuModT = ctx.stepElapsed
                        return "wait"
                    elseif mp == "win" then
                        if ctx.stepElapsed - state.ecuModT < 0.8 then return "wait" end
                        local eB = posOf(g, state.evLoop)
                        if not posAdvancing(state.ecuA, eB) then
                            return "abort", string.format("Emitter loop did not keep advancing in ECU modal: p1=%s p2=%s inMenu=%s",
                                tostring(state.ecuA), tostring(eB), tostring(state.ecuInMenu))
                        end
                        state.ecuDelta = math.abs(eB - state.ecuA)
                        state.ecuModPhase = "prevStart"
                        return "wait"
                    elseif mp == "prevStart" then
                        local evPrev = g:Cb2079A1PlayOnceOnVehicle(state.veh, state.sndStr, state.tagStr)
                        if evPrev == nil then return "abort", "ECU preview Cb2079A1PlayOnceOnVehicle returned nil" end
                        state.evPrev = evPrev
                        state.ecuModPhase = "prevWait"
                        state.ecuModT = ctx.stepElapsed
                        return "wait"
                    elseif mp == "prevWait" then
                        if ctx.stepElapsed - (state.lastPosPollT or 0) < 0.2 then return "wait" end
                        state.lastPosPollT = ctx.stepElapsed
                        local p, pErr = posOf(g, state.evPrev)
                        if p == nil then return "abort", "ECU preview Position error: " .. tostring(pErr) end
                        if p >= 0 then
                            state.prevA = p
                            state.ecuModPhase = "prevWin"
                            state.ecuModT = ctx.stepElapsed
                            return "wait"
                        end
                        if ctx.stepElapsed - state.ecuModT > 4.0 then
                            return "abort", "New preview sound Position() stayed <0 while ECU modal open (TEST HORN in modal would fail)"
                        end
                        return "wait"
                    elseif mp == "prevWin" then
                        if ctx.stepElapsed - state.ecuModT < 0.65 then return "wait" end
                        local prB = posOf(g, state.evPrev)
                        if not posAdvancing(state.prevA, prB) then
                            return "abort", string.format("ECU preview handle not advancing: p1=%s p2=%s", tostring(state.prevA), tostring(prB))
                        end
                        state.prevDelta = math.abs(prB - state.prevA)
                        stopHandle(g, state.evPrev)
                        state.evPrev = nil
                        local lpA = posOf(g, state.evLoop)
                        if lpA == nil or lpA < 0 then return "abort", "Main loop handle gone before per-handle stop check" end
                        state.mainAfterPrevStopA = lpA
                        state.ecuModPhase = "mainIsolation"
                        state.ecuModT = ctx.stepElapsed
                        return "wait"
                    elseif mp == "mainIsolation" then
                        if ctx.stepElapsed - state.ecuModT < 0.65 then return "wait" end
                        local lpB = posOf(g, state.evLoop)
                        if not posAdvancing(state.mainAfterPrevStopA, lpB) then
                            return "abort", "Stopping preview handle also stopped sustained loop on same emitter (handle Stop not isolated)"
                        end
                        uiSys:CloseEcuLaptop()
                        local v = state.veh
                        if v then
                            pcall(function()
                                local vc = v:GetVehicleComponent()
                                if vc then
                                    if state.trunkFallback then vc:Cb2079DispatchRealTrunkEvent(false)
                                    else vc:Cb2079DispatchRealHoodEvent(false) end
                                end
                            end)
                        end
                        state.ecuModPhase = "closing"
                        state.ecuModT = ctx.stepElapsed
                        return "wait"
                    elseif mp == "closing" then
                        if not uiSys:IsEcuLaptopOpen() and (ctx.stepElapsed - state.ecuModT) >= 2.0 and not helpers.isInMenuNow() then
                            state.ecuPlayOk = true
                            ctx.data.results.ecuModalDeltaSec = state.ecuDelta
                            ctx.data.results.ecuModalInMenuBlackboard = state.ecuInMenu
                            ctx.data.results.ecuPreviewDeltaSec = state.prevDelta
                            ctx.data.results.ecuHandleStopIsolated = true
                            return "done", string.format("ECU modal: loop kept playing (delta=%.3fs, IsInMenu=%s), new preview played (delta=%.3fs), per-handle Stop isolated, modal closed cleanly",
                                state.ecuDelta, tostring(state.ecuInMenu), state.prevDelta)
                        end
                        if ctx.stepElapsed - state.ecuModT > 12.0 then
                            return "abort", "ECU modal failed to close cleanly after CloseEcuLaptop"
                        end
                        return "wait"
                    end
                    return "wait"
                end
            },

            {
                name = "a1_stop_on_emitter_cuts_loop",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local g = state.garageSys
                    local sp = state.soePhase
                    if sp == nil then
                        local l1 = posOf(g, state.evLoop)
                        if l1 == nil or l1 < 0 then return "abort", "Sustained loop not alive before StopOnEmitter test" end
                        state.soeA = l1
                        state.soePhase = "preWin"
                        state.soeT = ctx.stepElapsed
                        return "wait"
                    elseif sp == "preWin" then
                        if ctx.stepElapsed - state.soeT < 0.6 then return "wait" end
                        local l2 = posOf(g, state.evLoop)
                        if not posAdvancing(state.soeA, l2) then return "abort", "Loop not advancing right before StopOnEmitter" end
                        local soOk, soErr = pcall(function() g:Cb2079A1StopOnEmitter(state.sndStr, state.tagStr) end)
                        if not soOk then return "abort", "StopOnEmitter wrapper threw: " .. tostring(soErr) end
                        state.soePhase = "settle"
                        state.soeT = ctx.stepElapsed
                        return "wait"
                    elseif sp == "settle" then
                        if ctx.stepElapsed - state.soeT < 0.6 then return "wait" end
                        local z1 = posOf(g, state.evLoop)
                        if z1 == nil then return "abort", "Position error after StopOnEmitter" end
                        state.soeZ1 = z1
                        state.soePhase = "win"
                        state.soeT = ctx.stepElapsed
                        return "wait"
                    elseif sp == "win" then
                        if ctx.stepElapsed - state.soeT < 0.75 then return "wait" end
                        local z2 = posOf(g, state.evLoop)
                        if z2 == nil or not posFrozenOrGone(state.soeZ1, z2) then
                            return "abort", string.format("StopOnEmitter did not stop sustained loop: z1=%s z2=%s", tostring(state.soeZ1), tostring(z2))
                        end
                        state.stopOnEmitterOk = true
                        state.evLoop = nil
                        ctx.data.results.stopOnEmitterCutLoop = true
                        return "done", string.format("AudioSystemExt.StopOnEmitter cut sustained loop mid-play (positions %s -> %s)", tostring(state.soeZ1), tostring(z2))
                    end
                    return "wait"
                end
            },

            {
                name = "a1_stop_handle_mid_play",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local g = state.garageSys
                    local hp = state.hsPhase
                    if hp == nil then
                        local evS = g:Cb2079A1PlayOnceOnVehicle(state.veh, state.sndStr, state.tagStr)
                        if evS == nil then return "abort", "non-loop Cb2079A1PlayOnceOnVehicle returned nil" end
                        state.evS = evS
                        state.hsPhase = "waitPos"
                        state.hsT = ctx.stepElapsed
                        return "wait"
                    elseif hp == "waitPos" then
                        local p, pErr = posOf(g, state.evS)
                        if p == nil then return "abort", "non-loop handle Position error: " .. tostring(pErr) end
                        if p >= 0 then
                            state.qA = p
                            state.hsPhase = "preWin"
                            state.hsT = ctx.stepElapsed
                            return "wait"
                        end
                        if ctx.stepElapsed - state.hsT > 4.0 then return "abort", "non-loop handle Position stayed <0 after QueueEvent" end
                        return "wait"
                    elseif hp == "preWin" then
                        if ctx.stepElapsed - state.hsT < 0.4 then return "wait" end
                        local qB = posOf(g, state.evS)
                        if not posAdvancing(state.qA, qB) then
                            return "abort", string.format("Non-loop handle not advancing before Stop: qA=%s qB=%s", tostring(state.qA), tostring(qB))
                        end
                        if qB >= state.dur - 0.05 then
                            return "abort", string.format("Non-loop handle already at clip end before Stop (test window missed): qB=%.3f dur=%.3f", qB, state.dur)
                        end
                        stopHandle(g, state.evS)
                        state.stopBeforePos = qB
                        state.hsPhase = "stopSettle"
                        state.hsT = ctx.stepElapsed
                        return "wait"
                    elseif hp == "stopSettle" then
                        if ctx.stepElapsed - state.hsT < 0.5 then return "wait" end
                        local m1 = posOf(g, state.evS)
                        if m1 == nil then return "abort", "Position error after handle Stop" end
                        state.m1 = m1
                        state.hsPhase = "stopWin"
                        state.hsT = ctx.stepElapsed
                        return "wait"
                    elseif hp == "stopWin" then
                        if ctx.stepElapsed - state.hsT < 0.7 then return "wait" end
                        local m2 = posOf(g, state.evS)
                        if m2 == nil or not posFrozenOrGone(state.m1, m2) then
                            return "abort", string.format("ev:Stop() did not cut clip mid-play: m1=%s m2=%s", tostring(state.m1), tostring(m2))
                        end
                        if state.m1 >= 0 and state.m1 >= state.dur - 0.02 then
                            return "abort", string.format("Handle position reached natural end instead of stopping early: m1=%.3f dur=%.3f", state.m1, state.dur)
                        end
                        local poOk, poErr = pcall(function() g:Cb2079A1PlayOnEmitter(state.sndStr, state.tagStr) end)
                        if not poOk then return "abort", "PlayOnEmitter wrapper threw: " .. tostring(poErr) end
                        pcall(function() g:Cb2079A1StopOnEmitter(state.sndStr, state.tagStr) end)
                        state.stopHandleOk = true
                        state.evS = nil
                        ctx.data.results.stopHandleCutMidPlay = true
                        ctx.data.results.stopHandlePosAtStop = state.stopBeforePos
                        ctx.data.results.playOnEmitterSmokeOk = true
                        return "done", string.format("ev:Stop() cut non-loop clip mid-play (froze/gone at %s, started from %.3fs < dur %.3fs); PlayOnEmitter+StopOnEmitter clean",
                            tostring(state.m1), state.stopBeforePos, state.dur)
                    end
                    return "wait"
                end
            },

            {
                name = "a1_emitter_auto_unregister_on_despawn",
                timeoutSec = 40.0,
                fn = function(ctx, _)
                    local g = state.garageSys
                    local dp = state.detPhase
                    if dp == nil then
                        stopHandle(g, state.evLoop)
                        state.evLoop = nil
                        if not isReg(g, state.tagStr) then
                            return "abort", "Main emitter not registered before detach test"
                        end
                        local evDet = g:Cb2079A1PlayLoopOnVehicle(state.veh, state.sndStr, state.tagStr)
                        if evDet == nil then return "abort", "detach-loop play returned nil" end
                        state.evDet = evDet
                        state.detPhase = "waitPlay"
                        state.detT = ctx.stepElapsed
                        return "wait"
                    elseif dp == "waitPlay" then
                        local p = posOf(g, state.evDet)
                        if p and p >= 0 then
                            local v = state.veh
                            if not v or not v:IsAttached() then return "abort", "Vehicle detached before despawn request" end
                            pcall(function()
                                local vs = Game.GetVehicleSystem()
                                if vs then vs:DespawnPlayerVehicle(GarageVehicleID.Resolve(TEST_RECORD)) end
                            end)
                            state.detPhase = "waitEntityGone"
                            state.detT = ctx.stepElapsed
                            return "wait"
                        end
                        if ctx.stepElapsed - state.detT > 4.0 then return "abort", "detach-test loop sound failed to start playing before despawn" end
                        return "wait"
                    elseif dp == "waitEntityGone" then
                        local ent = state.vehId and Game.FindEntityByID(state.vehId) or nil
                        local attachedNow = false
                        if ent then pcall(function() attachedNow = ent:IsAttached() end) end
                        local v = state.veh
                        if (v and v:IsAttached()) or attachedNow then
                            pcall(function()
                                local vs = Game.GetVehicleSystem()
                                if vs then vs:DespawnPlayerVehicle(GarageVehicleID.Resolve(TEST_RECORD)) end
                            end)
                            pcall(function()
                                if exEntitySpawner and exEntitySpawner.Despawn then exEntitySpawner.Despawn(v or ent) end
                            end)
                            if ctx.stepElapsed - state.detT > 12.0 then
                                return "abort", "Vehicle entity still attached in world after repeated DespawnPlayerVehicle + exEntitySpawner.Despawn"
                            end
                            return "wait"
                        end
                        if ent ~= nil then
                            if ctx.stepElapsed - state.detT > 12.0 then
                                return "abort", "Vehicle entity still resolved by Game.FindEntityByID (detached) after repeated despawn"
                            end
                            return "wait"
                        end
                        state.veh = nil
                        state.detPhase = "settleUnpaused"
                        state.detT = ctx.stepElapsed
                        return "wait"
                    elseif dp == "settleUnpaused" then
                        if helpers.isInMenuNow() then
                            state.detT = ctx.stepElapsed
                            return "wait"
                        end
                        if ctx.stepElapsed - state.detT < 2.5 then return "wait" end
                        local stillReg = isReg(g, state.tagStr)
                        if stillReg then
                            if ctx.stepElapsed - state.detT > 10.0 then
                                return "abort", "Vehicle entity despawned (unresolved by FindEntityByID) but emitter still IsRegisteredEmitter after 10s unpaused sync"
                            end
                            return "wait"
                        end
                        state.detPhase = "confirm"
                        state.detT = ctx.stepElapsed
                        return "wait"
                    elseif dp == "confirm" then
                        if ctx.stepElapsed - state.detT < 0.6 then return "wait" end
                        if isReg(g, state.tagStr) then
                            return "abort", "Emitter reappeared as registered after auto-unregister"
                        end
                        local detPosAfter = posOf(g, state.evDet)
                        stopHandle(g, state.evDet)
                        state.evDet = nil
                        local countAfter = 0
                        pcall(function() countAfter = g:Cb2079A1EmittersCount() end)
                        state.autoUnregOk = true
                        ctx.data.results.autoUnregisterOnDespawn = true
                        ctx.data.results.emittersCountAfterDespawn = countAfter
                        ctx.data.results.handlePositionAfterDespawn = detPosAfter or -1
                        return "done", string.format("Vehicle despawn auto-unregistered active emitter (entity confirmed gone via FindEntityByID, IsRegisteredEmitter=false twice unpaused; handle pos after=%s; EmittersCount %d -> %d)",
                            tostring(detPosAfter), state.baseCount, countAfter)
                    end
                    return "wait"
                end
            },

            {
                name = "a1_final_cleanup_audit",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    cleanupActive(state, helpers)
                    if helpers.isInMenuNow() then return "abort", "Game left in menu state at end of A1 probe" end
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if uiSys and uiSys:IsEcuLaptopOpen() then return "abort", "ECU laptop still open at end of A1 probe" end
                    local r = ctx.data.results
                    local checks = {
                        durationOk = r.durationSec ~= nil,
                        regOk = isReg(state.garageSys, state.tagStr) == false and r.registerRawReturn ~= nil,
                        explicitUnregOk = state.explicitUnregOk == true,
                        loopOk = state.loopOk == true,
                        pauseFrozen = state.pauseFrozen == true,
                        resumeOk = state.resumeDelta ~= nil,
                        ecuPlayOk = state.ecuPlayOk == true,
                        stopOnEmitterOk = state.stopOnEmitterOk == true,
                        stopHandleOk = state.stopHandleOk == true,
                        autoUnregOk = state.autoUnregOk == true
                    }
                    for k, okV in pairs(checks) do
                        if not okV then return "abort", "Final audit missing pass flag: " .. k end
                    end
                    local summary = string.format(
                        "A1_AUDIO_BOOT_PASS ver=%s dur=%.3f codeware=true cb2076=true cb2078=true regCall=RegisterEmitter playCall=PlayOnEmitter/DynamicEmitterEvent(loop via AudioSettingsExt.loop) pauseFrozen=true(pauseDelta=%.4f) resumeAfterPause=true ecuModalPlay=true(ecuDelta=%.3f inMenu=%s previewDelta=%.3f handleStopIsolated=true) stopOnEmitter=true stopHandleMidPlay=true(at=%.3f) explicitUnreg=%s autoUnregOnDespawn=true",
                        tostring(state.extVersion), state.dur, state.pauseDelta, state.ecuDelta, tostring(state.ecuInMenu), state.prevDelta,
                        state.stopBeforePos or 0, tostring(state.explicitUnregOk))
                    return "done", summary
                end
            }
        }

        local freshStartStep = {
            name = "a1_fresh_pause_loop_start",
            timeoutSec = 20.0,
            fn = function(ctx, _)
            local g = state.garageSys
            if not state.fpHandleStarted then
                local ev = g:Cb2079A1PlayLoopOnVehicle(state.veh, state.sndStr, state.tagStr)
                if ev == nil then return "abort", "Fresh pause-loop play returned nil" end
                state.evLoop = ev
                state.fpHandleStarted = true
                state.fpT = ctx.stepElapsed
                return "wait"
            end
            if not state.fpA then
                local p1 = posOf(g, state.evLoop)
                if p1 and p1 >= 0 then
                    state.fpA = p1
                    state.fpT2 = ctx.stepElapsed
                    return "wait"
                end
                if ctx.stepElapsed - state.fpT > 6.0 then return "abort", "Fresh pause loop Position stayed <0" end
                return "wait"
            end
            if ctx.stepElapsed - state.fpT2 < 0.7 then return "wait" end
            local p2 = posOf(g, state.evLoop)
            if not posAdvancing(state.fpA, p2) then return "abort", "Fresh pause loop not advancing before ESC" end
            return "done", "Fresh loop handle playing and advancing for pause test"
            end
        }

        local byName = {}
        for _, s in ipairs(steps) do byName[s.name] = s end
        local order = {
            "a1_wait_gameplay_ready",
            "a1_boot_codeware_and_systems",
            "a1_spawn_player_car",
            "a1_teleport_beside_car",
            "a1_wait_after_tp",
            "a1_manifest_register_unregister",
            "a1_loop_on_emitter",
            "a1_ecu_teleport_hood",
            "a1_ecu_post_tp_ready",
            "a1_ecu_post_tp_sim_ready",
            "a1_ecu_open_modal",
            "a1_ecu_modal_playback",
            "a1_stop_on_emitter_cuts_loop",
            "a1_stop_handle_mid_play",
            "a1_fresh_pause_loop_start",
            "a1_pause_open_esc",
            "a1_pause_freeze_measure",
            "a1_pause_close_esc",
            "a1_after_pause_close_ready",
            "a1_pause_resume_check",
            "a1_emitter_auto_unregister_on_despawn",
            "a1_final_cleanup_audit"
        }
        byName["a1_fresh_pause_loop_start"] = freshStartStep
        local orderedSteps = {}
        for _, name in ipairs(order) do
            local st = byName[name]
            if not st then error("audio_probes: missing step " .. name) end
            table.insert(orderedSteps, st)
        end
        return wrapStepsWithCleanup(orderedSteps, function() cleanupActive(state, helpers) end)
    end)

    -- =========================================================================
    -- Milestone 3 C1: Per-car horn defaults, explicit STOCK override, real [Z]
    -- horn intercept, stim broadcast, AIR HORN release stop & mid-hold unmount
    -- =========================================================================
    register("probe_horn_defaults_and_intercept", function(helpers, params)
        local ROWLEY_REC = "Vehicle.v_sport2_quadra_type66_player"
        local OZOB_VAN_REC = "Vehicle.cb2079_ozob_van_player"
        local OZOB_TROPHY_REC = "Vehicle.cb2079_trophy_08_ozob"
        local MAIMAI_REC = "Vehicle.v_standard2_makigai_maimai_player"
        local st = {
            rowleyVeh = nil,
            ozobVeh = nil,
            origRowleyHorn = 0,
            rowleySpawned = false,
            ozobSpawned = false,
            airHoldSawActive = false,
            airHoldMaxPos = -1.0,
            unmountMidHoldTriggered = false,
            unmountFailsafeBefore = 0
        }

        local function cleanupC1()
            local hornSys = helpers.getSystem("Edgerunners2079HornSystem")
            local garageSys = getGarage(helpers)
            local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
            local vs = Game.GetVehicleSystem()
            local function despawnOne(v, rec)
                if v then
                    pcall(function()
                        if hornSys and v:IsAttached() then hornSys:StopAllHornsForVehicle(v, false) end
                    end)
                    pcall(function()
                        if garageSys and v:IsAttached() and v:IsPlayerDriver() then
                            garageSys:UnmountPlayerFromVehicle(v)
                        end
                    end)
                end
                if vs and rec then
                    pcall(function() vs:DespawnPlayerVehicle(GarageVehicleID.Resolve(rec)) end)
                end
            end
            despawnOne(st.rowleyVeh, st.rowleySpawned and ROWLEY_REC or nil)
            despawnOne(st.ozobVeh, st.ozobSpawned and OZOB_VAN_REC or nil)
            if stateSys then
                pcall(function() stateSys:SetSlotHorn(16, st.origRowleyHorn or 0) end)
            end
            st.rowleyVeh = nil
            st.ozobVeh = nil
        end

        local steps = {
            helpers.waitGameplayReadyStep("c1_wait_ready", 3.0),
            {
                name = "c1_verify_default_horn_table",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local hornSys = helpers.getSystem("Edgerunners2079HornSystem")
                    local garageSys = getGarage(helpers)
                    if not stateSys or not hornSys or not garageSys then
                        return "abort", "Missing state/horn/garage system"
                    end
                    if not stateSys:IsStateRestored() then return "wait" end
                    local dRowley = hornSys:GetDefaultHornForRecordString(ROWLEY_REC)
                    local dOzobVan = hornSys:GetDefaultHornForRecordString(OZOB_VAN_REC)
                    local dOzobTrophy = hornSys:GetDefaultHornForRecordString(OZOB_TROPHY_REC)
                    local dMaiMai = hornSys:GetDefaultHornForRecordString(MAIMAI_REC)
                    if dRowley ~= 2 or dOzobVan ~= 3 or dOzobTrophy ~= 3 or dMaiMai ~= 1 then
                        return "abort", string.format("Default horn mismatch rowley=%d ozobVan=%d ozobTrophy=%d maimai=%d",
                            dRowley, dOzobVan, dOzobTrophy, dMaiMai)
                    end
                    st.origRowleyHorn = stateSys:GetSlotHorn(16)
                    stateSys:SetSlotHorn(16, 0)
                    hornSys:ResetTelemetryForTest()
                    if not garageSys:PrepareShowcaseStage() then
                        return "abort", "PrepareShowcaseStage failed"
                    end
                    return "done", string.format("Default table PASS: rowley=%d(DIXIE) ozobVan=%d(CLOWN) ozobTrophy=%d(CLOWN) maimai=%d(STOCK)",
                        dRowley, dOzobVan, dOzobTrophy, dMaiMai)
                end
            },
            helpers.waitGameplayReadyStep("c1_wait_post_stage", 3.0),
            {
                name = "c1_summon_and_mount_ozob",
                timeoutSec = 45.0,
                fn = function(ctx, _)
                    local garageSys = getGarage(helpers)
                    local hornSys = helpers.getSystem("Edgerunners2079HornSystem")
                    local vs = Game.GetVehicleSystem()
                    if not garageSys or not hornSys or not vs then return "abort", "Missing systems" end
                    if not st.ozobSpawned then
                        st.ozobSpawned = true
                        vs:EnablePlayerVehicle(OZOB_VAN_REC, true, false)
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, TweakDBID.new(OZOB_VAN_REC), false)
                        return "wait"
                    end
                    local v = st.ozobVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and hashEq(cand:GetRecordID(), TweakDBID.new(OZOB_VAN_REC)) then
                            v = cand
                            st.ozobVeh = v
                            st.ozobEid = v:GetEntityID()
                            st.ozobAttachT = ctx.stepElapsed
                            pcall(function() v:ForceBrakesUntilStoppedOrFor(15.0) end)
                        else
                            return "wait"
                        end
                    end
                    if (ctx.stepElapsed - (st.ozobAttachT or 0)) < 2.5 then return "wait" end
                    if not st.ozobMountSent then
                        st.ozobMountSent = true
                        garageSys:MountPlayerInVehicle(v)
                        return "wait"
                    end
                    if not v:IsPlayerDriver() then return "wait" end
                    if not st.ozobMountedT then
                        st.ozobMountedT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - st.ozobMountedT) < 2.5 then return "wait" end
                    if not hornSys:IsVehicleHornEmitterRegistered(v) then
                        if (ctx.stepElapsed - st.ozobMountedT) < 8.0 then return "wait" end
                        return "abort", "Ozob Van horn emitter not registered after mount"
                    end
                    local effOz = hornSys:GetEffectiveHornForVehicle(v)
                    if effOz ~= 3 then
                        return "abort", "Expected Ozob Clown Van default effective horn=3 (CLOWN), got " .. tostring(effOz)
                    end
                    st.preClownIntercepts = hornSys:GetCustomInterceptCount()
                    return "done", "Mounted Ozob Clown Van (effHorn=3 CLOWN, emitter registered)"
                end
            },
            helpers.requestKeyPulseStep("c1_ozob_clown_z_tap", "Z", { holdMs = 150 }),
            {
                name = "c1_verify_ozob_clown_and_despawn",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local hornSys = helpers.getSystem("Edgerunners2079HornSystem")
                    local garageSys = getGarage(helpers)
                    local vs = Game.GetVehicleSystem()
                    if not hornSys or not garageSys or not vs then return "abort", "Missing systems" end
                    if not st.ozobVerified then
                        local ic = hornSys:GetCustomInterceptCount()
                        local evName = hornSys:GetLastPlayedEventName()
                        if ic <= (st.preClownIntercepts or 0) then
                            if ctx.stepElapsed < 1.5 then return "wait" end
                            local psOz = st.ozobVeh and st.ozobVeh:GetVehiclePS() or nil
                            local hornEn = psOz and psOz:IsHornEnabled() or false
                            local isDrv = st.ozobVeh and st.ozobVeh:IsPlayerDriver() or false
                            return "abort", string.format("Physical [Z] on Ozob Van did not trigger CLOWN intercept (ic=%d pre=%d nc=%d ny=%d held=%s hornEn=%s drv=%s eff=%d last=%s)",
                                ic, st.preClownIntercepts or 0, hornSys:GetNativePassThroughCount(), hornSys:GetGamepadNosYieldCount(),
                                tostring(hornSys:IsDriverHornHeld()), tostring(hornEn), tostring(isDrv),
                                st.ozobVeh and hornSys:GetEffectiveHornForVehicle(st.ozobVeh) or -1,
                                tostring(evName))
                        end
                        if evName ~= "cb2079_horn_clown" then
                            return "abort", "Expected cb2079_horn_clown on Ozob Van, got " .. tostring(evName)
                        end
                        local vcOz = st.ozobVeh and st.ozobVeh:GetVehicleComponent() or nil
                        if vcOz and vcOz:Cb2079IsNativeHornOn() then
                            return "abort", "Native m_hornOn latched during Ozob CLOWN intercept"
                        end
                        st.ozobVerified = true
                        if st.ozobVeh and st.ozobVeh:IsAttached() then
                            hornSys:StopAllHornsForVehicle(st.ozobVeh, false)
                            garageSys:UnmountPlayerFromVehicle(st.ozobVeh)
                        end
                        st.ozobUnmountT = ctx.stepElapsed
                        return "wait"
                    end
                    local pl = Game.GetPlayer()
                    if (pl and pl:GetMountedVehicle() ~= nil) or (ctx.stepElapsed - (st.ozobUnmountT or 0)) < 1.0 then
                        return "wait"
                    end
                    pcall(function() vs:DespawnPlayerVehicle(GarageVehicleID.Resolve(OZOB_VAN_REC)) end)
                    st.ozobVeh = nil
                    st.ozobSpawned = false
                    return "done", "Ozob Clown Van CLOWN intercept PASS and despawned"
                end
            },
            {
                name = "c1_summon_and_mount_rowley",
                timeoutSec = 45.0,
                fn = function(ctx, _)
                    local garageSys = getGarage(helpers)
                    local hornSys = helpers.getSystem("Edgerunners2079HornSystem")
                    local vs = Game.GetVehicleSystem()
                    if not garageSys or not hornSys or not vs then return "abort", "Missing systems" end
                    if not st.rowleySpawned then
                        st.rowleySpawned = true
                        vs:EnablePlayerVehicle(ROWLEY_REC, true, false)
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, TweakDBID.new(ROWLEY_REC), false)
                        return "wait"
                    end
                    local v = st.rowleyVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and hashEq(cand:GetRecordID(), TweakDBID.new(ROWLEY_REC)) then
                            v = cand
                            st.rowleyVeh = v
                            st.rowleyEid = v:GetEntityID()
                            st.rowleyAttachT = ctx.stepElapsed
                            pcall(function() v:ForceBrakesUntilStoppedOrFor(15.0) end)
                        else
                            return "wait"
                        end
                    end
                    if (ctx.stepElapsed - (st.rowleyAttachT or 0)) < 2.5 then return "wait" end
                    if not st.rowleyMountSent then
                        st.rowleyMountSent = true
                        garageSys:MountPlayerInVehicle(v)
                        return "wait"
                    end
                    if not v:IsPlayerDriver() then return "wait" end
                    if not st.rowleyMountedT then
                        st.rowleyMountedT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - st.rowleyMountedT) < 1.5 then return "wait" end
                    local eff = hornSys:GetEffectiveHornForVehicle(v)
                    if eff ~= 2 then
                        return "abort", "Expected Jen Rowley default effective horn=2 (DIXIE), got " .. tostring(eff)
                    end
                    if not hornSys:IsVehicleHornEmitterRegistered(v) then
                        hornSys:PrepareVehicleHornEmitter(v)
                        if (ctx.stepElapsed - st.rowleyMountedT) < 3.0 then return "wait" end
                        return "abort", "Rowley horn emitter not registered after mount"
                    end
                    st.preDixieIntercepts = hornSys:GetCustomInterceptCount()
                    st.preDixieStims = hornSys:GetStimBroadcastCount()
                    return "done", "Mounted Jen Rowley (Slot 16, effHorn=2 DIXIE, emitter registered)"
                end
            },
            helpers.requestKeyPulseStep("c1_rowley_dixie_z_tap", "Z", {
                holdMs = 150,
                onTick = function(ctx, el)
                    local hornSys = helpers.getSystem("Edgerunners2079HornSystem")
                    if hornSys then
                        local ic = hornSys:GetCustomInterceptCount()
                        local p = hornSys:GetActiveHornPosition()
                        if ic > (st.preDixieIntercepts or 0) and not st.dixieSawDuringTap then
                            st.dixieSawDuringTap = true
                            table.insert(ctx.logs, string.format("dixie_during_tap t=%.3f ic=%d pos=%.3f held=%s reg=%s",
                                el or 0, ic, p or -9, tostring(hornSys:IsDriverHornHeld()),
                                tostring(st.rowleyVeh and hornSys:IsVehicleHornEmitterRegistered(st.rowleyVeh))))
                        end
                    end
                end
            }),
            {
                name = "c1_verify_rowley_dixie_intercept",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local hornSys = helpers.getSystem("Edgerunners2079HornSystem")
                    if not hornSys then return "abort", "Missing hornSys" end
                    local ic = hornSys:GetCustomInterceptCount()
                    local sc = hornSys:GetStimBroadcastCount()
                    local evName = hornSys:GetLastPlayedEventName()
                    if ic <= (st.preDixieIntercepts or 0) then
                        if ctx.stepElapsed < 1.5 then return "wait" end
                        return "abort", "Physical [Z] did not trigger custom DIXIE intercept (count=" .. tostring(ic) .. ")"
                    end
                    local vcRowley = st.rowleyVeh and st.rowleyVeh:GetVehicleComponent() or nil
                    if vcRowley and vcRowley:Cb2079IsNativeHornOn() then
                        return "abort", "Native m_hornOn was unexpectedly latched during custom DIXIE intercept"
                    end
                    if evName ~= "cb2079_horn_dixie" then
                        return "abort", "Expected cb2079_horn_dixie, got " .. tostring(evName)
                    end
                    if sc <= (st.preDixieStims or 0) then
                        return "abort", "StimBroadcasterComponent.TriggerSingleBroadcast did not fire on custom horn"
                    end
                    -- Verify DIXIE phrase keeps playing past key release (2.385s clip)
                    local pNow = hornSys:GetActiveHornPosition()
                    if not st.dixiePosA then
                        if pNow < 0 then
                            if ctx.stepElapsed < 0.8 then return "wait" end
                            return "abort", string.format("DIXIE handle position negative immediately after tap: %.3f", pNow)
                        end
                        st.dixiePosA = pNow
                        st.dixieT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - st.dixieT) < 0.45 then return "wait" end
                    local posB = hornSys:GetActiveHornPosition()
                    if not (posB > st.dixiePosA + 0.15) then
                        return "abort", string.format("DIXIE did not continue playing after release: posA=%.3f posB=%.3f", st.dixiePosA, posB)
                    end
                    return "done", string.format("Rowley DIXIE intercept PASS (ic=%d stim=%d pos=%.3f->%.3f)", ic, sc, st.dixiePosA, posB)
                end
            },
            {
                name = "c1_set_rowley_explicit_stock",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local hornSys = helpers.getSystem("Edgerunners2079HornSystem")
                    local v = st.rowleyVeh
                    if not stateSys or not hornSys or not v then return "abort", "Missing state/horn/rowley" end
                    hornSys:StopAllHornsForVehicle(v, false)
                    stateSys:SetSlotHorn(16, 1)
                    local raw = stateSys:GetSlotHorn(16)
                    local eff = hornSys:GetEffectiveHornForVehicle(v)
                    if raw ~= 1 or eff ~= 1 then
                        return "abort", string.format("Explicit STOCK did not stick on Rowley: raw=%d eff=%d", raw, eff)
                    end
                    st.preStockNative = hornSys:GetNativePassThroughCount()
                    st.preStockCustom = hornSys:GetCustomInterceptCount()
                    return "done", "Rowley explicit STOCK=1 stuck (raw=1 eff=1)"
                end
            },
            helpers.requestKeyPulseStep("c1_rowley_stock_z_tap", "Z", { holdMs = 150 }),
            {
                name = "c1_verify_rowley_stock_passthrough",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local hornSys = helpers.getSystem("Edgerunners2079HornSystem")
                    if not stateSys or not hornSys then return "abort", "Missing state/horn" end
                    local nc = hornSys:GetNativePassThroughCount()
                    local cc = hornSys:GetCustomInterceptCount()
                    if nc <= (st.preStockNative or 0) then
                        if ctx.stepElapsed < 1.5 then return "wait" end
                        return "abort", "Explicit STOCK did not pass through to native horn (nativeCount=" .. tostring(nc) .. ")"
                    end
                    if cc ~= (st.preStockCustom or 0) then
                        return "abort", "Explicit STOCK unexpectedly fired custom intercept"
                    end
                    -- Switch Rowley to AIR HORN (4) for sustained hold + release stop test
                    stateSys:SetSlotHorn(16, 4)
                    if hornSys:GetEffectiveHornForVehicle(st.rowleyVeh) ~= 4 then
                        return "abort", "Failed switching Rowley to AIR HORN (4)"
                    end
                    st.preAirStopCount = hornSys:GetAirHornReleaseStopCount()
                    st.airHoldSawActive = false
                    st.airHoldMaxPos = -1.0
                    return "done", "Rowley explicit STOCK native pass-through PASS; switched to AIR HORN (4)"
                end
            },
            helpers.requestKeyPulseStep("c1_airhorn_hold_and_release", "Z", {
                holdMs = 1000,
                onTick = function(_)
                    local hornSys = helpers.getSystem("Edgerunners2079HornSystem")
                    if hornSys then
                        if hornSys:IsAirHornLoopActive() then
                            st.airHoldSawActive = true
                        end
                        local p = hornSys:GetActiveHornPosition()
                        if p and p > st.airHoldMaxPos then
                            st.airHoldMaxPos = p
                        end
                    end
                end
            }),
            {
                name = "c1_verify_airhorn_stopped_on_release",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local hornSys = helpers.getSystem("Edgerunners2079HornSystem")
                    if not hornSys then return "abort", "Missing hornSys" end
                    if not st.airHoldSawActive or st.airHoldMaxPos < 0.15 then
                        return "abort", string.format("AIR HORN did not play while held: sawActive=%s maxPos=%.3f",
                            tostring(st.airHoldSawActive), st.airHoldMaxPos)
                    end
                    if ctx.stepElapsed < 0.25 then return "wait" end
                    local stopCnt = hornSys:GetAirHornReleaseStopCount()
                    local stillLoop = hornSys:IsAirHornLoopActive()
                    local posAfter = hornSys:GetActiveHornPosition()
                    if stopCnt <= (st.preAirStopCount or 0) or stillLoop or posAfter >= 0.0 then
                        return "abort", string.format("AIR HORN did not stop on release: stopCnt=%d stillLoop=%s posAfter=%.3f",
                            stopCnt, tostring(stillLoop), posAfter)
                    end
                    st.unmountFailsafeBefore = hornSys:GetFailsafeStopCount()
                    st.unmountMidHoldTriggered = false
                    return "done", string.format("AIR HORN held (maxPos=%.3f) and stopped on release PASS (stopCnt=%d)", st.airHoldMaxPos, stopCnt)
                end
            },
            helpers.requestKeyPulseStep("c1_airhorn_mid_hold_unmount", "Z", {
                holdMs = 1000,
                onTick = function(_)
                    if st.unmountMidHoldTriggered then return end
                    local hornSys = helpers.getSystem("Edgerunners2079HornSystem")
                    local garageSys = getGarage(helpers)
                    if hornSys and garageSys and st.rowleyVeh and hornSys:IsAirHornLoopActive() and hornSys:GetActiveHornPosition() > 0.15 then
                        st.unmountMidHoldTriggered = true
                        garageSys:UnmountPlayerFromVehicle(st.rowleyVeh)
                    end
                end
            }),
            {
                name = "c1_verify_unmount_failsafe_and_cleanup",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local hornSys = helpers.getSystem("Edgerunners2079HornSystem")
                    if not hornSys then return "abort", "Missing hornSys" end
                    if not st.unmountMidHoldTriggered then
                        return "abort", "Mid-hold unmount never triggered during AIR HORN hold"
                    end
                    if hornSys:IsAirHornLoopActive() or hornSys:GetFailsafeStopCount() <= st.unmountFailsafeBefore then
                        if ctx.stepElapsed < 3.0 then return "wait" end
                        return "abort", string.format("Unmount fail-safe did not stop AIR HORN: loop=%s fsCnt=%d before=%d",
                            tostring(hornSys:IsAirHornLoopActive()), hornSys:GetFailsafeStopCount(), st.unmountFailsafeBefore)
                    end
                    local ic = hornSys:GetCustomInterceptCount()
                    local sc = hornSys:GetStimBroadcastCount()
                    local fs = hornSys:GetFailsafeStopCount()
                    cleanupC1()
                    return "done", string.format("C1 PASS: Ozob CLOWN + Rowley DIXIE + explicit STOCK + AIR HORN release/unmount fail-safe (ic=%d stim=%d fs=%d) | sim=%.3f | %s",
                        ic, sc, fs, helpers.getSimTimeSec(), describeEcuBlocker(helpers))
                end
            },
            {
                name = "c1_pre_dismiss_settle", timeoutSec = 4.0,
                fn = function(ctx, _)
                    local desc = describeEcuBlocker(helpers)
                    if helpers.isEcuBlockerClean(desc) then return "done", string.format("No active popup after C1 cleanup | sim=%.3f | %s", helpers.getSimTimeSec(), desc) end
                    if ctx.stepElapsed < 0.6 then return "wait" end
                    return "done", string.format("Popup active after C1 mid-hold unmount; ready for player ESC dismiss | sim=%.3f | %s", helpers.getSimTimeSec(), desc)
                end
            },
            helpers.requestKeyPulseStep("c1_dismiss_blocker_esc_1", "ESC", { holdMs = 100, when = function(_) return not helpers.isEcuBlockerClean(describeEcuBlocker(helpers)) end }),
            {
                name = "c1_post_dismiss_settle_1", timeoutSec = 4.0,
                fn = function(ctx, _)
                    local desc = describeEcuBlocker(helpers)
                    if helpers.isEcuBlockerClean(desc) then return "done", string.format("Blocker dismissed cleanly after ESC #1 | sim=%.3f | %s", helpers.getSimTimeSec(), desc) end
                    if ctx.stepElapsed < 1.2 then return "wait" end
                    return "done", string.format("Post-ESC #1 settle state | sim=%.3f | %s", helpers.getSimTimeSec(), desc)
                end
            },
            helpers.requestKeyPulseStep("c1_dismiss_blocker_esc_2", "ESC", { holdMs = 100, when = function(_) return not helpers.isEcuBlockerClean(describeEcuBlocker(helpers)) end }),
            {
                name = "c1_teardown_settle", timeoutSec = 10.0,
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local mounted, ozobAtt, rowleyAtt = (pl ~= nil and pl:GetMountedVehicle() ~= nil), isEidAttached(st.ozobEid), isEidAttached(st.rowleyEid)
                    local desc, simNow = describeEcuBlocker(helpers), helpers.getSimTimeSec()
                    if (not mounted) and (not ozobAtt) and (not rowleyAtt) and helpers.isEcuBlockerClean(desc) then
                        if st.teardownBaseSim == nil then
                            st.teardownBaseSim, st.teardownBaseReal = simNow, ctx.stepElapsed
                        else
                            local realDt, simDt = ctx.stepElapsed - st.teardownBaseReal, simNow - st.teardownBaseSim
                            if realDt >= 0.5 and simDt >= 0.3 then
                                return "done", string.format("C1 teardown clean (unmounted, both vehicles detached, sim=%.3f +%.3fs/%.2fs) | %s", simNow, simDt, realDt, desc)
                            end
                        end
                    else
                        st.teardownBaseSim, st.teardownBaseReal = nil, nil
                    end
                    if ctx.stepElapsed >= 8.2 then
                        local simDt = (st.teardownBaseSim ~= nil) and (simNow - st.teardownBaseSim) or 0.0
                        return "abort", string.format("C1 teardown settle failed (mounted=%s ozobAtt=%s rowleyAtt=%s sim=%.3f delta=%.3f) | %s", tostring(mounted), tostring(ozobAtt), tostring(rowleyAtt), simNow, simDt, desc)
                    end
                    return "wait"
                end
            }
        }
        return wrapStepsWithCleanup(steps, cleanupC1)
    end)

    -- =========================================================================
    -- Milestone 3 C2: Real Engine-Bay ECU Tab 2 HORN selector, [TEST HORN]
    -- bounded preview (custom + STOCK native pulse), persistence & clean reopen
    -- =========================================================================
    register("probe_ecu_horn_selector_preview", function(helpers, params)
        local name = "probe_ecu_horn_selector_preview"
        local ROWLEY_REC = "Vehicle.v_sport2_quadra_type66_player"
        local st = {
            veh = nil,
            spawned = false,
            origRowleyHorn = 0,
            origHoodReq = nil,
            hoodReqChanged = false
        }

        local function cleanupC2()
            local hornSys = helpers.getSystem("Edgerunners2079HornSystem")
            local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
            local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
            local vs = Game.GetVehicleSystem()
            if hornSys then pcall(function() hornSys:StopEcuHornPreview() end) end
            if uiSys then
                pcall(function()
                    if uiSys:IsEcuLaptopOpen() or uiSys:HasActiveEcuController() then uiSys:CloseEcuLaptop() end
                end)
            end
            if vs and st.spawned then
                pcall(function() vs:DespawnPlayerVehicle(GarageVehicleID.Resolve(ROWLEY_REC)) end)
            end
            if stateSys then
                pcall(function() stateSys:SetSlotHorn(16, st.origRowleyHorn or 0) end)
                if st.hoodReqChanged and st.origHoodReq ~= nil then
                    pcall(function() stateSys:SetHoodRequiredForEcu(st.origHoodReq) end)
                    st.hoodReqChanged = false
                end
            end
            st.veh = nil
        end

        local steps = {
            helpers.waitGameplayReadyStep("c2_wait_ready", 3.0),
            helpers.waitSimAdvancingNoExclusivePopupStep("c2_wait_sim_ready", 8.0),
            {
                name = "c2_stage_showcase",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = getGarage(helpers)
                    local hornSys = helpers.getSystem("Edgerunners2079HornSystem")
                    if not stateSys or not garageSys or not hornSys then
                        return "abort", "Missing core/horn systems"
                    end
                    if not stateSys:IsStateRestored() then return "wait" end
                    st.origRowleyHorn = stateSys:GetSlotHorn(16)
                    stateSys:SetSlotHorn(16, 0)
                    st.origHoodReq = stateSys:IsHoodRequiredForEcu()
                    stateSys:SetHoodRequiredForEcu(false)
                    st.hoodReqChanged = true
                    hornSys:ResetTelemetryForTest()
                    if not garageSys:PrepareShowcaseStage() then
                        return "abort", "PrepareShowcaseStage failed"
                    end
                    garageSys:SetShowcaseTime(13, 30)
                    return "done", string.format("Showcase stage prepared | sim=%.3f | %s",
                        helpers.getSimTimeSec(), describeEcuBlocker(helpers))
                end
            },
            helpers.waitGameplayReadyStep("c2_wait_post_stage", 3.0),
            helpers.waitSimAdvancingNoExclusivePopupStep("c2_wait_post_stage_sim", 8.0),
            {
                name = "c2_summon_rowley",
                timeoutSec = 40.0,
                fn = function(ctx, _)
                    local garageSys = getGarage(helpers)
                    local vs = Game.GetVehicleSystem()
                    if not garageSys or not vs then
                        return "abort", "Missing garage/vehicle system"
                    end
                    if not st.spawned then
                        st.spawned = true
                        vs:EnablePlayerVehicle(ROWLEY_REC, true, false)
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, TweakDBID.new(ROWLEY_REC), false)
                        return "wait"
                    end
                    local v = st.veh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and hashEq(cand:GetRecordID(), TweakDBID.new(ROWLEY_REC)) then
                            v = cand
                            st.veh = v
                            st.attachT = ctx.stepElapsed
                            pcall(function() v:TurnEngineOn(false) end)
                            pcall(function() v:ForceBrakesUntilStoppedOrFor(15.0) end)
                        else
                            return "wait"
                        end
                    end
                    if (ctx.stepElapsed - (st.attachT or 0)) < 3.0 then return "wait" end
                    positionBesideCar(v, 2.4, 0.8)
                    return "done", string.format("Rowley staged and player positioned beside car for ECU Tab 2 | sim=%.3f | %s",
                        helpers.getSimTimeSec(), describeEcuBlocker(helpers))
                end
            },
            helpers.waitGameplayReadyStep("c2_wait_post_tp", 3.0),
            helpers.waitSimAdvancingNoExclusivePopupStep("c2_wait_post_tp_sim", 8.0),
            {
                name = "c2_open_ecu_tab2_default_check",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local hornSys = helpers.getSystem("Edgerunners2079HornSystem")
                    local v = st.veh
                    if not uiSys or not stateSys or not hornSys or not v or not v:IsAttached() then
                        return "abort", "Missing UI/state/horn/veh"
                    end
                    if not st.openSent then
                        local res, errMsg = tryOpenEcuBounded(st, ctx, uiSys, v, helpers, "c2_open", "OpenEcuLaptopForVehicle returned false")
                        if res == "abort" then return "abort", errMsg end
                        if res == "opened" then st.openSent = true end
                        return "wait"
                    end
                    local ready = uiSys:IsEcuLaptopOpen() and uiSys:HasActiveEcuController()
                        and uiSys:IsEcuRootVisible() and uiSys:GetEcuRootOpacity() >= 0.95
                        and uiSys:GetEcuChildCount() > 0
                    if not ready then return "wait" end
                    if not st.tab2Switched then
                        st.tab2Switched = true
                        if not uiSys:InvokeEcuAction(1, 2, 0) then
                            return "abort", "Failed switching ECU to Tab 2"
                        end
                        st.tab2T = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - st.tab2T) < 0.8 then return "wait" end
                    if uiSys:GetEcuActiveTab() ~= 2 then
                        return "abort", "ECU active tab is not 2: " .. tostring(uiSys:GetEcuActiveTab())
                    end
                    local raw0 = stateSys:GetSlotHorn(16)
                    local eff0 = hornSys:GetEffectiveHornForVehicleAndSlot(v, 16)
                    if raw0 ~= 0 or eff0 ~= 2 then
                        return "abort", string.format("Expected Rowley unset default raw=0 eff=2(DIXIE), got raw=%d eff=%d", raw0, eff0)
                    end
                    return "done", string.format("ECU Tab 2 open (root visible, childCount=%s, Rowley default DIXIE highlighted) | sim=%.3f | %s",
                        tostring(uiSys:GetEcuChildCount()), helpers.getSimTimeSec(), describeEcuBlocker(helpers))
                end
            },
            helpers.requestScreenshotStep(name, "c2_ecu_tab2_horn_default", { requireCapture = true }),
            {
                name = "c2_select_airhorn_and_preview_bounded",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local hornSys = helpers.getSystem("Edgerunners2079HornSystem")
                    if not uiSys or not stateSys or not hornSys then return "abort", "Missing systems" end
                    if not st.airSelected then
                        st.airSelected = true
                        if not uiSys:InvokeEcuAction(57, 16, 4) then
                            return "abort", "InvokeEcuAction(57, 16, 4) failed"
                        end
                        if stateSys:GetSlotHorn(16) ~= 4 then
                            return "abort", "Slot 16 horn fact did not update to 4 (AIR HORN)"
                        end
                        st.prePreviewCnt = hornSys:GetPreviewPlayCount()
                        if not uiSys:InvokeEcuAction(58, 16, 0) then
                            return "abort", "InvokeEcuAction(58, 16, 0) [TEST HORN] failed"
                        end
                        st.airPrevT = ctx.stepElapsed
                        return "wait"
                    end
                    local elapsed = ctx.stepElapsed - st.airPrevT
                    if not st.airPrevPosA then
                        local p = hornSys:GetPreviewHornPosition()
                        if p >= 0.05 then
                            st.airPrevPosA = p
                            st.airPrevPosAT = ctx.stepElapsed
                        elseif elapsed > 1.0 then
                            return "abort", "AIR HORN [TEST HORN] preview did not start playing (pos=" .. tostring(p) .. ")"
                        end
                        return "wait"
                    end
                    if not st.airPrevAdvanced then
                        if (ctx.stepElapsed - st.airPrevPosAT) < 0.35 then return "wait" end
                        local pB = hornSys:GetPreviewHornPosition()
                        if not (pB > st.airPrevPosA + 0.12) then
                            return "abort", string.format("AIR HORN preview did not advance: %.3f -> %.3f", st.airPrevPosA, pB)
                        end
                        st.airPrevPosB = pB
                        st.airPrevAdvanced = true
                        return "wait"
                    end
                    -- Verify bounded auto-stop cuts AIR HORN preview cleanly (1.40s timer -> <= 2.5s)
                    local pEnd = hornSys:GetPreviewHornPosition()
                    if pEnd >= 0.0 then
                        if elapsed < 3.0 then return "wait" end
                        return "abort", "AIR HORN [TEST HORN] preview did not auto-stop within 3.0s (pos=" .. tostring(pEnd) .. ")"
                    end
                    return "done", string.format("AIR HORN selected & bounded [TEST HORN] preview PASS (pos %.3f->%.3f then auto-stopped)",
                        st.airPrevPosA, st.airPrevPosB)
                end
            },
            helpers.requestScreenshotStep(name, "c2_ecu_tab2_horn_airhorn", { requireCapture = true }),
            {
                name = "c2_test_stock_native_preview_and_set_clown",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local hornSys = helpers.getSystem("Edgerunners2079HornSystem")
                    if not uiSys or not stateSys or not hornSys then return "abort", "Missing systems" end
                    if not st.stockTested then
                        st.stockTested = true
                        if not uiSys:InvokeEcuAction(57, 16, 1) or stateSys:GetSlotHorn(16) ~= 1 then
                            return "abort", "Failed selecting STOCK (1) in ECU Tab 2"
                        end
                        if not uiSys:InvokeEcuAction(58, 16, 0) then
                            return "abort", "Failed clicking [TEST HORN] for STOCK"
                        end
                        if not hornSys:IsPreviewNativeHornActive() then
                            return "abort", "STOCK [TEST HORN] did not activate native horn pulse"
                        end
                        st.stockPrevT = ctx.stepElapsed
                        return "wait"
                    end
                    if hornSys:IsPreviewNativeHornActive() then
                        if (ctx.stepElapsed - st.stockPrevT) < 1.2 then return "wait" end
                        return "abort", "STOCK [TEST HORN] native horn pulse did not auto-stop after 0.35s"
                    end
                    -- Finally pick CLOWN (3) to verify persistence across close + reopen
                    if not uiSys:InvokeEcuAction(57, 16, 3) or stateSys:GetSlotHorn(16) ~= 3 then
                        return "abort", "Failed selecting CLOWN (3) before close/reopen"
                    end
                    return "done", "STOCK 0.35s native preview PASS; selected CLOWN (3) before close"
                end
            },
            helpers.requestKeyPulseStep("c2_ecu_close_esc", "ESC"),
            helpers.waitGameplayReadyStep("c2_wait_after_close", 3.0),
            helpers.waitSimAdvancingNoExclusivePopupStep("c2_wait_after_close_sim", 8.0),
            {
                name = "c2_reopen_verify_persisted_and_cleanup",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local hornSys = helpers.getSystem("Edgerunners2079HornSystem")
                    local v = st.veh
                    if not uiSys or not stateSys or not hornSys or not v then return "abort", "Missing systems" end
                    if not st.reopenSent then
                        if uiSys:IsEcuLaptopOpen() or uiSys:HasActiveEcuController() then return "abort", "Physical ESC did not close ECU modal" end
                        local res, errMsg = tryOpenEcuBounded(st, ctx, uiSys, v, helpers, "c2_reopen", "Re-opening ECU modal failed")
                        if res == "abort" then return "abort", errMsg end
                        if res == "opened" then st.reopenSent = true end
                        return "wait"
                    end
                    if not (uiSys:IsEcuLaptopOpen() and uiSys:HasActiveEcuController() and uiSys:IsEcuRootVisible()) then return "wait" end
                    uiSys:InvokeEcuAction(1, 2, 0)
                    local rawAfter, effAfter = stateSys:GetSlotHorn(16), hornSys:GetEffectiveHornForVehicleAndSlot(v, 16)
                    if rawAfter ~= 3 or effAfter ~= 3 then
                        return "abort", string.format("Horn choice did not persist across close/reopen: raw=%d eff=%d", rawAfter, effAfter)
                    end
                    cleanupC2()
                    return "done", string.format("C2 PASS: ECU Tab 2 HORN selector, bounded custom/native [TEST HORN] previews, and close/reopen persistence verified | sim=%.3f | %s",
                        helpers.getSimTimeSec(), describeEcuBlocker(helpers))
                end
            }
        }
        return wrapStepsWithCleanup(steps, cleanupC2)
    end)
end
