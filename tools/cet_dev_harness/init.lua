-- Cyberpunk 2079: Dev-Only CET 1.39 GITL Live Test Harness (Edgerunners2079Dev)
-- File-RPC v2 (2.0.0) + Start-Screen / Save-Load Observers + SimTime Readiness Barrier + Manual ImGui Panel

local MOD_MARKER = "Edgerunners2079Dev"
local RPC_VERSION = "2.0.0"

local FILE_CMD = "gitl_cmd.json"
local FILE_RESULT = "gitl_result.json"
local FILE_READY = "gitl_ready.json"
local FILE_SS_REQ = "gitl_screenshot_req.json"
local FILE_SS_ACK = "gitl_screenshot_ack.json"
local FILE_INPUT_REQ = "gitl_input_req.json"
local FILE_INPUT_ACK = "gitl_input_ack.json"

local Scenarios = nil
local lastScenarioLoadError = nil
local showOverlay = false
local statusLines = {}

local rpc = {
    pollAccum = 0.0, hbAccum = 0.0,
    inEngagement = false, inInitUser = false, inInitialLoading = false,
    loadingSkipReady = false, onMainMenu = false,
    simAdvancing = false, simAdvancingTicks = 0, lastSimStamp = -1.0,
    saveController = nil, systemRequestsHandler = nil,
    savesList = {}, saveMetaByName = {}, saveMetaByIndex = {}, savesGen = 0,
    activeTask = nil, lastResultId = "",
    hudForcedHidden = false, fppCameraDirty = false,
    qaTrafficSuppressed = false, qaTrafficWasSuppressed = false,
    qaTrafficSweepAccum = 0.0, qaTrafficSweeps = 0, qaClearedVehicles = 0, qaClearedPeds = 0,
    qaProtectedEntities = {}, qaProtectedCount = 0, qaSavedGameOptions = {}, qaLastGameOptionsApplied = {},
    qaLastSweepPos = nil, qaSweepLastErr = nil,
    qaPreventionDisabled = false, qaPreventionWasDisabled = false,
    qaClearedWantedCount = 0, qaLastWantedClearClock = -999.0,
    splineRec = { active = false, routeName = "route_01", minDist = 10.0, lastPos = nil, points = {}, outFile = "gitl_spline_route_01.json" }
}

local function logInfo(msg)
    local line = string.format("[%s] %s", MOD_MARKER, tostring(msg))
    print(line)
    table.insert(statusLines, line)
    if #statusLines > 40 then
        table.remove(statusLines, 1)
    end
end

local function reloadScenarios()
    local chunk, loadErr = loadfile("scenarios.lua")
    if not chunk then
        Scenarios = nil
        lastScenarioLoadError = "loadfile error: " .. tostring(loadErr)
        logInfo("Failed to load scenarios.lua: " .. lastScenarioLoadError)
        return false, lastScenarioLoadError
    end
    local okExec, modOrErr = pcall(chunk)
    if not okExec then
        Scenarios = nil
        lastScenarioLoadError = "exec error: " .. tostring(modOrErr)
        logInfo("Failed to execute scenarios.lua: " .. lastScenarioLoadError)
        return false, lastScenarioLoadError
    end
    if type(modOrErr) ~= "table" or type(modOrErr.build) ~= "function" then
        Scenarios = nil
        lastScenarioLoadError = "scenarios.lua did not return a table with a build() function"
        logInfo(lastScenarioLoadError)
        return false, lastScenarioLoadError
    end
    Scenarios = modOrErr
    lastScenarioLoadError = nil
    return true, nil
end

local function getLiveRequestsHandler()
    local ok, h = pcall(function() return Game.GetSystemRequestsHandler() end)
    if ok and h then
        rpc.systemRequestsHandler = h
        return h
    end
    return rpc.systemRequestsHandler
end

local function isFiniteNumber(v)
    return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function sanitizeForJson(val, depth)
    depth = depth or 0
    if depth > 8 then
        return tostring(val)
    end
    local t = type(val)
    if t == "nil" or t == "boolean" or t == "string" then
        return val
    elseif t == "number" then
        if not isFiniteNumber(val) then return 0 end
        return val
    elseif t == "table" then
        local out = {}
        for k, v in pairs(val) do
            local key = (type(k) == "number" or type(k) == "string") and k or tostring(k)
            out[key] = sanitizeForJson(v, depth + 1)
        end
        return out
    else
        local okVec, x, y, z = pcall(function() return val.x, val.y, val.z end)
        if okVec and isFiniteNumber(x) and isFiniteNumber(y) and isFiniteNumber(z) then
            return { x = x, y = y, z = z }
        end
        return tostring(val)
    end
end

local function writeJsonAtomic(path, payload)
    local okEnc, encoded = pcall(function() return json.encode(sanitizeForJson(payload, 0)) end)
    if not okEnc or type(encoded) ~= "string" then
        return false
    end
    local tmpPath = path .. ".tmp"
    local fh = io.open(tmpPath, "wb")
    if not fh then
        return false
    end
    fh:write(encoded)
    fh:flush()
    fh:close()
    for _ = 1, 3 do
        os.remove(path)
        local okRen = os.rename(tmpPath, path)
        if okRen then
            return true
        end
    end
    os.remove(tmpPath)
    return false
end

local function readAndConsumeJsonFile(path)
    local fh = io.open(path, "rb")
    if not fh then
        return nil
    end
    local raw = fh:read("*a")
    fh:close()
    os.remove(path)
    if not raw or raw == "" then
        return nil
    end
    local ok, parsed = pcall(function() return json.decode(raw) end)
    if ok and type(parsed) == "table" then
        return parsed
    end
    return nil
end

local function isPreGameNow()
    local ok, val = pcall(function()
        return Game.GetSystemRequestsHandler():IsPreGame()
    end)
    if ok then return val == true end
    return true
end

local function isInMenuNow()
    local ok, val = pcall(function()
        local bb = Game.GetBlackboardSystem():Get(GetAllBlackboardDefs().UI_System)
        return bb:GetBool(GetAllBlackboardDefs().UI_System.IsInMenu)
    end)
    if ok then return val == true end
    return false
end

local function getSimTimeSec()
    local ok, val = pcall(function()
        return EngineTime.ToFloat(Game.GetSimTime())
    end)
    if ok and isFiniteNumber(val) then
        return val
    end
    return -1.0
end

local function getSystem(shortName)
    local ok, sys = pcall(function()
        return Game.GetScriptableSystemsContainer():Get("Edgerunners2079." .. shortName)
    end)
    if ok then return sys end
    return nil
end

local function describeEcuOpenBlockerInternal()
    local uiSys = getSystem("Edgerunners2079GarageUI")
    if not uiSys then return "noGarageUI" end
    local ok, desc = pcall(function() return uiSys:DescribeEcuOpenBlockerForTest() end)
    return (ok and type(desc) == "string" and desc ~= "") and desc or ("descErr:" .. tostring(desc))
end

local ECU_BLOCKING_TOKENS = {
    "ecu,", "tutorial,", "vehicleRadio,", "vehiclesMgr,", "carColor,",
    "twintone,", "frameSwitcher,", "shard,", "codex,", "ponr,", "patchNotes,", "expansion,"
}

local function isEcuBlockerCleanInternal(desc)
    if type(desc) ~= "string" then return false end
    for _, req in ipairs({ "canShow=true", "blocking=false", "inMenu=false", "dilationActive=false", "paused=false", "restored=true" }) do
        if desc:find(req, 1, true) == nil then return false end
    end
    for _, tok in ipairs(ECU_BLOCKING_TOKENS) do
        if desc:find(tok, 1, true) ~= nil then return false end
    end
    return true
end

local function isEcuBlockerTransientInternal(desc)
    if type(desc) ~= "string" then return false end
    for _, tok in ipairs({ "restored=false", "dilationActive=true", "vehicleRadio,", "tutorial,", "vehiclesMgr,", "inMenu=true" }) do
        if desc:find(tok, 1, true) ~= nil then return true end
    end
    return false
end

local function getPlayerPosTable()
    local ok, p = pcall(function()
        local pl = Game.GetPlayer()
        if not pl then return nil end
        local pos = pl:GetWorldPosition()
        return { x = pos.x, y = pos.y, z = pos.z }
    end)
    if ok then return p end
    return nil
end

local function buildLiveSnapshot()
    local stateSys = getSystem("Edgerunners2079StateSystem")
    local driftSys = getSystem("Edgerunners2079DriftPhysicsSystem")
    local hudSys = getSystem("Edgerunners2079HudSystem")
    local lossSys = getSystem("Edgerunners2079LossAndPursuitSystem")
    local blSys = getSystem("Edgerunners2079BlacklistSystem")
    local meleeSys = getSystem("Edgerunners2079MeleeWorldSystem")
    local uiSys = getSystem("Edgerunners2079GarageUI")
    local aiSys = getSystem("Edgerunners2079AiDriftSystem")
    local streetSys = getSystem("Edgerunners2079StreetRaceSystem")
    local pursuitSys = getSystem("Edgerunners2079PursuitSystem")

    local snap = {
        simTime = getSimTimeSec(), isPreGame = isPreGameNow(), inMenu = isInMenuNow(), playerPos = getPlayerPosTable(),
        systemsPresent = {
            state = stateSys ~= nil, drift = driftSys ~= nil, hud = hudSys ~= nil, loss = lossSys ~= nil,
            blacklist = blSys ~= nil, melee = meleeSys ~= nil, garageUI = uiSys ~= nil,
            garageTuning = getSystem("Edgerunners2079GarageTuningSystem") ~= nil,
            aiDrift = aiSys ~= nil, streetRace = streetSys ~= nil, pursuit = pursuitSys ~= nil
        }
    }
    if stateSys then
        pcall(function()
            snap.blacklistRank = stateSys:GetBlacklistRank()
            snap.driftMode = stateSys:IsDriftMode()
            snap.activeOwnedSlots = stateSys:CountActiveOwnedSlots()
            snap.activeVehSlot = stateSys:GetActivePlayerVehicleSlot()
            snap.sceneTier = stateSys:GetPlayerSceneTier()
            snap.chaseCamAutoFollow = stateSys:IsChaseCamAutoFollow()
            snap.unlimitedNos = stateSys:IsUnlimitedNosEnabled()
            snap.meleeOnly = stateSys:IsMeleeOnlyEnabled()
        end)
    end
    if driftSys then
        pcall(function()
            snap.tickRunning = driftSys:IsTickLoopRunning()
            snap.tickCount = driftSys:GetTickCount()
            snap.nitrous = driftSys:GetNitrousCharge()
            snap.nosPurgeActive = driftSys:IsNosPurgeActive()
            snap.nosWheelieActive = driftSys:IsNosWheelieActive()
            snap.nosWheeliePitch = driftSys:GetNosWheelieActualPitchDeg()
            snap.nosWheelieTriggers = driftSys:GetNosWheelieTriggerCount()
            snap.slowMoActive = driftSys:IsDriveSlowMoActive()
            snap.slowMoDilation = driftSys:GetDriveSlowMoDilationForTest()
        end)
    end
    if hudSys then
        pcall(function()
            snap.hudAttached = hudSys:IsOverlayAttached()
            snap.hudRootHops = hudSys:GetRootHops()
            snap.lastBanner = hudSys:GetLastBannerText()
            snap.nosBarVisible = hudSys:IsNosBarVisible()
            snap.pursuitHudVisible = hudSys:IsPursuitHudVisible()
            snap.pursuitHudOpacity = hudSys:GetPursuitHudOpacity()
            snap.pursuitHeader = hudSys:GetPursuitHeaderText()
            snap.pursuitStats = hudSys:GetPursuitStatsText()
            snap.pursuitTicker = hudSys:GetPursuitTickerText()
            snap.hudForceHidden = hudSys:IsForceHiddenForCapture()
        end)
    end
    if pursuitSys then
        pcall(function()
            snap.pursuitState = pursuitSys:GetPursuitStateInt()
            snap.pursuitCost = pursuitSys:GetCostToState()
            snap.pursuitBounty = pursuitSys:GetBounty()
            snap.pursuitInfractions = pursuitSys:GetInfractionsCount()
            snap.pursuitActiveStrips = pursuitSys:GetActiveSpikeStripCount()
            snap.pursuitSpikesHit = pursuitSys:GetSpikeStripsHitCount()
            snap.pursuitSpikesDeflected = pursuitSys:GetSpikeStripsDeflectedCount()
        end)
    end
    if meleeSys then
        pcall(function()
            snap.playerAmmo = meleeSys:GetPlayerTotalAmmoCount()
            snap.convertedNpcs = meleeSys:GetConvertedNpcCount()
        end)
    end
    if lossSys then
        pcall(function()
            snap.bustedTimer = lossSys:GetBustedTimer()
            snap.submersionTimer = lossSys:GetSubmersionTimer()
        end)
    end
    if blSys then
        pcall(function()
            snap.raceActive = blSys:IsRaceActive()
            snap.activeBossRank = blSys:GetActiveBossRank()
        end)
    end
    if aiSys then
        pcall(function()
            snap.aiRivalActive = aiSys:IsRivalActive()
            snap.aiBehindDist = aiSys:GetBehindPlayerDist()
            snap.aiRbImpulses = aiSys:GetRubberBandImpulseCount()
            snap.aiLastRbAccel = aiSys:GetLastRubberBandAccel()
            snap.aiRespawns = aiSys:GetRespawnCount()
        end)
    end
    if streetSys then
        pcall(function()
            snap.streetRaceActive = streetSys:IsRaceActive()
            snap.streetRaceState = streetSys:GetStateInt()
            snap.streetRaceType = streetSys:GetRaceTypeInt()
            snap.streetRivalKind = streetSys:GetRivalKindInt()
            snap.streetRivalNcpd = streetSys:IsRivalNcpd()
            snap.streetRivalDist = streetSys:GetRivalDistance()
            snap.streetTrackedTraffic = streetSys:GetTrackedTrafficCount()
            snap.streetLastWinner = streetSys:GetLastWinnerInt()
        end)
    end
    pcall(function()
        local prevSys = Game.GetScriptableSystemsContainer():Get("PreventionSystem")
        if prevSys then
            snap.wantedLevel = prevSys:GetHeatStageAsInt()
        end
    end)
    local garageSys = getSystem("Edgerunners2079GarageTuningSystem")
    if uiSys then
        pcall(function()
            snap.ecuOpen = uiSys:IsEcuLaptopOpen()
            snap.ecuControllerActive = uiSys:HasActiveEcuController()
            snap.ecuWalkMode = uiSys:IsEcuWalkModeActive()
            snap.ecuModalContextPushed = uiSys:IsEcuModalContextPushed()
            snap.ecuRootVisible = uiSys:IsEcuRootVisible()
            snap.ecuRootOpacity = uiSys:GetEcuRootOpacity()
            snap.ecuTab = uiSys:GetEcuActiveTab()
            snap.hasPopupsManager = uiSys:HasPopupsManager()
            snap.ecuOpenBlocker = uiSys:DescribeEcuOpenBlockerForTest()
            snap.hubOpen = uiSys:IsHubOpen()
            snap.activeHubId = uiSys:GetActiveHubId()
        end)
    end
    if garageSys then
        pcall(function()
            snap.ecuHasTargetVeh = garageSys:HasEcuTargetVehicle()
            snap.spinnerRunning = garageSys:IsSpinnerLoopRunning()
            snap.spinnerOmega = garageSys:GetSpinnerOmega()
            snap.spinnerDist = garageSys:GetSpinnerPlayerDist()
            local veh = garageSys:GetEcuTargetVehicle() or garageSys:GetActivePlayerVehicle() or garageSys:GetLastAttachedVehicle()
            if veh and veh:IsAttached() then
                local vc = veh:GetVehicleComponent()
                if vc then
                    snap.activeVehHoodOpen = (vc:Cb2079GetHoodDoorStateInt() == 1)
                end
                local slot = -1
                if stateSys then
                    slot = stateSys:GetSlotForRecord(veh:GetRecordID())
                    snap.targetVehSlot = slot
                    snap.isTrafficCar = (slot < 0)
                    snap.wheelSizeRecord = stateSys:GetWheelSizeFromRecord(veh:GetRecordID())
                    snap.wheelSizeLive = garageSys:GetTuneWheelSize(veh, slot)
                    snap.rimStyle = garageSys:GetTuneRimStyle(veh, slot)
                    snap.tireSidewall = garageSys:GetTuneTireSidewall(veh, slot)
                    snap.axlesUnlinked = garageSys:GetTuneAxlesUnlinked(veh, slot)
                    snap.frontCamber = garageSys:GetTuneFrontCamber(veh, slot)
                    snap.rearCamber = garageSys:GetTuneRearCamber(veh, slot)
                    snap.frontOffset = garageSys:GetTuneFrontOffset(veh, slot)
                    snap.rearOffset = garageSys:GetTuneRearOffset(veh, slot)
                    snap.frontRideHeight = garageSys:GetTuneFrontRideHeight(veh, slot)
                    snap.rearRideHeight = garageSys:GetTuneRearRideHeight(veh, slot)
                    snap.frontSplitter = garageSys:GetTuneFrontSplitter(veh, slot)
                    snap.rearSpoiler = garageSys:GetTuneRearSpoiler(veh, slot)
                    snap.doubleWingStyle = garageSys:GetTuneDoubleWingStyle(veh, slot)
                    snap.doubleWingHeight = garageSys:GetTuneDoubleWingHeightCm(veh, slot)
                    snap.welded = garageSys:GetTuneFrontSplitterWelded(veh, slot) or garageSys:GetTuneRearSpoilerWelded(veh, slot)
                    snap.xmas = garageSys:GetTuneFrontSplitterXmas(veh, slot) or garageSys:GetTuneRearSpoilerXmas(veh, slot)
                    snap.evenMoreFestive = garageSys:GetTuneEvenMoreFestive(veh, slot)
                    snap.decalStock = garageSys:GetTuneStockDecalsEnabled(veh, slot)
                    if slot >= 1 and slot <= 4 then
                        snap.decalStyle = stateSys:GetSlotDecalStyle(slot)
                        snap.decalSize = stateSys:GetSlotDecalSize(slot)
                        snap.decalZone = stateSys:GetSlotDecalZone(slot)
                        snap.decalU = stateSys:GetSlotDecalU(slot)
                        snap.decalV = stateSys:GetSlotDecalV(slot)
                        snap.decalN = stateSys:GetSlotDecalN(slot)
                        snap.decalRot = stateSys:GetSlotDecalRot(slot)
                        snap.wheelSizeFact = stateSys:GetSlotWheelSize(slot)
                    else
                        snap.wheelSizeFact = snap.wheelSizeLive
                    end
                end
            end
        end)
    end
    snap.qaTrafficSuppressed = (rpc.qaTrafficSuppressed == true)
    snap.qaTrafficWasSuppressed = (rpc.qaTrafficWasSuppressed == true)
    snap.qaTrafficSweeps = rpc.qaTrafficSweeps or 0
    snap.qaClearedVehicles = rpc.qaClearedVehicles or 0
    snap.qaClearedPeds = rpc.qaClearedPeds or 0
    snap.qaProtectedCount = rpc.qaProtectedCount or 0
    snap.qaPreventionDisabled = (rpc.qaPreventionDisabled == true)
    snap.qaPreventionWasDisabled = (rpc.qaPreventionWasDisabled == true)
    snap.qaClearedWantedCount = rpc.qaClearedWantedCount or 0
    if type(rpc.qaLastGameOptionsApplied) == "table" and #rpc.qaLastGameOptionsApplied > 0 then
        snap.qaGameOptionsApplied = rpc.qaLastGameOptionsApplied
    end
    if rpc.qaSweepLastErr ~= nil then
        snap.qaSweepLastErr = tostring(rpc.qaSweepLastErr)
    end
    return snap
end

local function writeHeartbeat()
    writeJsonAtomic(FILE_READY, {
        ready = true,
        mod = MOD_MARKER,
        rpcVersion = RPC_VERSION,
        scenariosLoaded = Scenarios ~= nil,
        inEngagement = rpc.inEngagement,
        inInitUser = rpc.inInitUser,
        inInitialLoading = rpc.inInitialLoading,
        loadingSkipReady = rpc.loadingSkipReady,
        onMainMenu = rpc.onMainMenu,
        simAdvancing = rpc.simAdvancing,
        isPreGame = isPreGameNow(),
        inMenu = isInMenuNow(),
        activeTask = rpc.activeTask and rpc.activeTask.name or "",
        activeStep = (rpc.activeTask and rpc.activeTask.steps[rpc.activeTask.stepIdx]) and tostring(rpc.activeTask.steps[rpc.activeTask.stepIdx].name or "") or "",
        activeStepIdx = rpc.activeTask and rpc.activeTask.stepIdx or 0,
        pidTime = os.clock()
    })
end

local function writeRpcResult(id, ok, message, extra)
    local payload = {
        id = tostring(id or ""),
        ok = ok == true,
        message = tostring(message or ""),
        timestamp = os.clock(),
        snapshot = buildLiveSnapshot()
    }
    if type(extra) == "table" then
        for k, v in pairs(extra) do
            payload[k] = v
        end
    end
    rpc.lastResultId = payload.id
    writeJsonAtomic(FILE_RESULT, payload)
end

local function startAsyncTask(id, name, steps, timeoutSec)
    if rpc.activeTask ~= nil then
        writeRpcResult(id, false, "Busy running active task: " .. tostring(rpc.activeTask.name))
        return false
    end
    rpc.activeTask = {
        id = tostring(id or ""),
        name = tostring(name or "task"),
        steps = steps or {},
        stepIdx = 1,
        elapsed = 0.0,
        stepElapsed = 0.0,
        timeoutSec = tonumber(timeoutSec) or 60.0,
        data = {},
        logs = {}
    }
    writeHeartbeat()
    return true
end

-- Pure in-RAM HUD hiding via Edgerunners2079HudSystem.SetForceHiddenForCapture (m_rootCanvas.SetOpacity(0.0/1.0) on inkHUDLayer virtual window root).
-- NEVER mutate Game.GetSettingsSystem() /interface/hud or call ConfirmChanges(), which writes global %LOCALAPPDATA%\CD Projekt Red\Cyberpunk 2077\UserSettings.json and would leave the human player's HUD disabled if the process crashes or is killed mid-capture.
local function setHudHiddenInternal(hidden)
    local wantHide = (hidden == true)
    local rootHops = 0
    local hudSysForced = false
    local hudSys = getSystem("Edgerunners2079HudSystem")
    if hudSys then
        pcall(function()
            hudSys:SetForceHiddenForCapture(wantHide)
            rootHops = tonumber(hudSys:GetRootHops()) or 0
            hudSysForced = (hudSys:IsForceHiddenForCapture() == true)
        end)
    end
    rpc.hudForcedHidden = hudSysForced
    if wantHide then
        local ok = (hudSys ~= nil) and hudSysForced and (rootHops > 0)
        return ok, rootHops, hudSysForced
    else
        local ok = (hudSys == nil) or (not hudSysForced)
        return ok, rootHops, hudSysForced
    end
end

local function resetFppCameraInternal()
    local okReset = false
    pcall(function()
        local pl = Game.GetPlayer()
        if not pl then return end
        local cam = pl:GetFPPCameraComponent()
        if cam then
            cam:SetLocalPosition(Vector4.new(0.0, 0.0, 0.0, 0.0))
            cam:SetLocalOrientation(Quaternion.new(0.0, 0.0, 0.0, 1.0))
            cam:SetFOV(80.0)
            okReset = true
        end
    end)
    rpc.fppCameraDirty = false
    return okReset
end

-- Visual-QA ambient traffic & crowd suppression (pure in-RAM, zero UserSettings.json writes).
local QA_TRAFFIC_NEVER_SUPPRESS = {
    burnout_street_race_and_ncpd_star = true, rg_street_race_burnout_and_rivals = true,
    pursuit_hud_roadblock_spikes = true, rg_pursuit_drive_spikes_knobby_and_db = true,
    police_db_and_chase_cam = true, cyberware_barrier_hop_and_spike_reflex = true,
    rg_cyberware_hop_reflex_cam_hp_coinstall = true, ai_rival_drift_prototype = true,
    rg_stolen_traffic_drive_and_spinner_20m = true, probe_traffic_wheel_size_and_rake = true,
    loss_submersion_busted_loaner = true
}

local QA_TRAFFIC_SUPPRESS_SCENARIOS = {
    car_mods_visual_showcase = true, aero_styling_double_wing_e2e = true, fix10_real_play_e2e = true,
    wheel_offset_and_tire_sidewalls_ecu = true, probe_visual_fitment_audit = true,
    probe_wheel_combo_garbage_truck = true, probe_wheel_fitment_closeup = true,
    probe_phase0_ent_appearance_size = true, allcars_aero_dual_axle_street_ecu = true,
    probe_maimai_default_wheels = true, car_overhaul_e2e = true, hood_ecu_laptop_tuning = true,
    neon_underglow_and_nos_purge = true, decals_and_wheel_size_ecu = true, phase0_xform_probe = true,
    rg_ecu_guards_and_aero_ui = true, qa3_hero_lore_probe = true, probe_spinner_lineup_maimai_type66 = true,
    probe_nos_wheelie_20_30_camber = true, rg_nos_real_keys_and_javelina_wheelie = true,
    drift_nitrous_hud = true, beater_tuning_garage_ui = true, car_mods_16_appearances_ecu_prop = true,
    blacklist_progression_pinkslip = true, probe_nos_zero_bursts = true,
    probe_fitment_transform_dump = true, probe_ws3_wheelie_sweep = true
}

local QA_GAMEOPTION_CANDIDATES = {
    { grp = "Crowd", opt = "Enabled", suppressVal = false },
    { grp = "Crowd", opt = "EnablePedestrians", suppressVal = false },
    { grp = "Crowd", opt = "EnableVehicles", suppressVal = false },
    { grp = "Traffic", opt = "Enabled", suppressVal = false },
    { grp = "Traffic", opt = "StopSpawn", suppressVal = true }
}

local function shouldAutoSuppressTraffic(scName, params)
    if type(params) == "table" then
        if params.suppressTraffic == true then return true end
        if params.suppressTraffic == false then return false end
    end
    if QA_TRAFFIC_NEVER_SUPPRESS[scName] then return false end
    return (QA_TRAFFIC_SUPPRESS_SCENARIOS[scName] == true)
        or (scName:match("^probe_") ~= nil)
        or (scName:find("showcase", 1, true) ~= nil)
end

local function entityIdKey(entOrId)
    if entOrId == nil then return nil end
    if type(entOrId) == "string" or type(entOrId) == "number" then
        local s = tostring(entOrId)
        return (s ~= "" and s ~= "0" and s ~= "0ULL") and s or nil
    end
    local okDirect, dh = pcall(function() return entOrId.hash end)
    if okDirect and dh ~= nil then
        local s = tostring(dh)
        if s ~= "" and s ~= "0" and s ~= "0ULL" then return s end
    end
    local okEnt, eh = pcall(function()
        local eid = entOrId:GetEntityID()
        return (eid ~= nil and eid.hash ~= nil) and tostring(eid.hash) or nil
    end)
    if okEnt and eh ~= nil and eh ~= "" and eh ~= "0" and eh ~= "0ULL" then return eh end
    return nil
end

local function protectQaEntity(entOrId)
    local key = entityIdKey(entOrId)
    if not key then return false end
    if not rpc.qaProtectedEntities[key] then
        rpc.qaProtectedEntities[key] = true
        rpc.qaProtectedCount = (rpc.qaProtectedCount or 0) + 1
    end
    return true
end

local exSpawnerHookInstalled = false

local function installExEntitySpawnerHook()
    if exSpawnerHookInstalled or exEntitySpawner == nil then return end
    local okWrap, wrapErr = pcall(function()
        local origEx = exEntitySpawner
        if type(origEx) == "table" and origEx._cb2079QaWrapped then
            exSpawnerHookInstalled = true
            return
        end
        local proxy = {
            _cb2079QaWrapped = true,
            SpawnRecord = function(...)
                local eid = origEx.SpawnRecord(...)
                if rpc.activeTask ~= nil and eid ~= nil then protectQaEntity(eid) end
                return eid
            end,
            Spawn = function(...)
                local eid = origEx.Spawn(...)
                if rpc.activeTask ~= nil and eid ~= nil then protectQaEntity(eid) end
                return eid
            end,
            Despawn = function(...)
                return origEx.Despawn(...)
            end
        }
        setmetatable(proxy, {
            __index = function(_, k) return origEx[k] end
        })
        exEntitySpawner = proxy
        exSpawnerHookInstalled = true
    end)
    if not okWrap then
        logInfo("WARN: installExEntitySpawnerHook failed: " .. tostring(wrapErr))
    end
end

local function isProtectedQaNpc(npc, npcKey, pss)
    if not npc or (npcKey and rpc.qaProtectedEntities[npcKey]) then return true end
    local okChk, protected = pcall(function()
        if npc:IsPlayer() or npc:IsQuest() or npc:IsVendor() or npc:IsPrevention() or npc:IsDead() then return true end
        if not npc:IsCrowd() then return true end
        if pss then
            local nid = npc:GetEntityID()
            if nid and pss:IsEntityRegistered(nid) then return true end
        end
        local att = npc:GetAttitudeAgent()
        if att then
            local grp = att:GetAttitudeGroup()
            if grp and tostring(grp.value) == "cb2079_ai_rival" then return true end
        end
        return false
    end)
    return (not okChk) or (protected == true)
end

local function isProtectedQaVehicle(veh, vehKey, mountedKey, pss, garageTrackedKeys)
    if not veh then return true end
    if vehKey and (rpc.qaProtectedEntities[vehKey] or (mountedKey and vehKey == mountedKey) or (garageTrackedKeys and garageTrackedKeys[vehKey])) then
        return true
    end
    local okChk, protected = pcall(function()
        -- Always check player/protected ownership BEFORE IsCrowdVehicle (2.51 false-positive guard)
        if veh:IsPlayerVehicle() or veh:IsPlayerMounted() or veh:IsQuest() or veh:IsPrevention() then return true end
        local vps = veh:GetVehiclePS()
        if vps and vps:GetIsPlayerVehicle() then return true end
        if veh:IsA("vehicleAVBaseObject") or veh:IsA("AVObject") then return true end
        if pss then
            local vid = veh:GetEntityID()
            if vid and pss:IsEntityRegistered(vid) then return true end
        end
        return (not veh:IsCrowdVehicle())
    end)
    return (not okChk) or (protected == true)
end

local function resetQaSuppressionCounters()
    rpc.qaProtectedEntities = {}; rpc.qaProtectedCount = 0; rpc.qaLastGameOptionsApplied = {}
    rpc.qaTrafficWasSuppressed = false; rpc.qaTrafficSweeps = 0; rpc.qaClearedVehicles = 0; rpc.qaClearedPeds = 0
    rpc.qaPreventionWasDisabled = false; rpc.qaClearedWantedCount = 0; rpc.qaLastWantedClearClock = -999.0; rpc.qaSweepLastErr = nil
end

local function setQaPreventionHold(disableHold)
    if isPreGameNow() then
        if not disableHold then rpc.qaPreventionDisabled = false end
        return false
    end
    local ok, queued = pcall(function()
        local prevSys = Game.GetScriptableSystemsContainer():Get("PreventionSystem")
        if not prevSys then return false end
        local req = TogglePreventionSystem.new(); req.isActive = (not disableHold); req.sourceName = CName.new("cb2079_qa_suppress")
        prevSys:QueueRequest(req); return true
    end)
    if disableHold then
        if ok and queued then rpc.qaPreventionDisabled = true; rpc.qaPreventionWasDisabled = true end
    else rpc.qaPreventionDisabled = false end
    return (ok and queued == true)
end

local function clearQaWantedHeatIfActive(throttled)
    if isPreGameNow() then return false end
    local nowClk = os.clock()
    if throttled and (nowClk - (rpc.qaLastWantedClearClock or -999.0)) < 1.0 then return false end
    local prevSys, pursuitSys, heat, chasing, pursuitActive = nil, nil, 0, false, false
    pcall(function()
        prevSys = Game.GetScriptableSystemsContainer():Get("PreventionSystem")
        if prevSys then heat = tonumber(prevSys:GetHeatStageAsInt()) or 0; chasing = (prevSys:IsChasingPlayer() == true) end
    end)
    pcall(function()
        pursuitSys = getSystem("Edgerunners2079PursuitSystem")
        if pursuitSys then pursuitActive = (pursuitSys:IsPursuitActive() == true) end
    end)
    if not (heat > 0 or chasing or pursuitActive) then return false end
    rpc.qaLastWantedClearClock = nowClk
    pcall(function()
        if pursuitSys then pursuitSys:ClearWantedLevelForTest()
        elseif prevSys then
            local offR = TogglePreventionSystem.new(); offR.isActive = false; offR.sourceName = CName.new("cb2079_qa_heat_clear"); prevSys:QueueRequest(offR)
            local onR = TogglePreventionSystem.new(); onR.isActive = true; onR.sourceName = CName.new("cb2079_qa_heat_clear"); prevSys:QueueRequest(onR)
        end
    end)
    rpc.qaClearedWantedCount = (rpc.qaClearedWantedCount or 0) + 1
    if rpc.qaTrafficSuppressed then setQaPreventionHold(true) end
    return true
end

local function sweepQaAmbientTrafficAndCrowds()
    if isPreGameNow() or isInMenuNow() or rpc.inInitialLoading then return end
    if rpc.qaTrafficSuppressed then clearQaWantedHeatIfActive(true); if not rpc.qaPreventionDisabled then setQaPreventionHold(true) end end
    local pl = Game.GetPlayer()
    if not pl then return end
    rpc.qaTrafficSweeps = (rpc.qaTrafficSweeps or 0) + 1
    local okPos, vp = pcall(function() return pl:GetWorldPosition() end)
    if okPos and vp then rpc.qaLastSweepPos = { x = vp.x, y = vp.y, z = vp.z } end

    local okSweep, sweepErr = pcall(function()
        local ts = Game.GetTargetingSystem()
        if not ts then return end
        local pss = Game.GetPreventionSpawnSystem()
        local ws = Game.GetWorkspotSystem()
        local mf = Game.GetMountingFacility()
        local mountedKey = entityIdKey(pl:GetMountedVehicle())
        local garageTrackedKeys = {}
        local garageSys = getSystem("Edgerunners2079GarageTuningSystem")
        if garageSys then
            pcall(function()
                for _, v in ipairs({
                    garageSys:GetEcuTargetVehicle(), garageSys:GetActivePlayerVehicle(),
                    garageSys:GetLastAttachedVehicle(), garageSys:GetLastMountedVehicle()
                }) do
                    local k = entityIdKey(v)
                    if k then garageTrackedKeys[k] = true end
                end
            end)
        end

        local query = TSQ_ALL()
        query.testedSet = TargetingSet.Complete
        query.maxDistance = 85.0
        query.filterObjectByDistance = true
        query.includeSecondaryTargets = true
        query.ignoreInstigator = true

        local okParts, r1, r2 = pcall(function() return ts:GetTargetParts(pl, query) end)
        if not okParts then
            if not rpc.qaSweepLastErr then rpc.qaSweepLastErr = "GetTargetParts: " .. tostring(r1) end
            return
        end
        local parts = (type(r2) == "table" and r2) or (type(r1) == "table" and r1) or nil
        if type(parts) ~= "table" then return end

        local seen = {}
        for i = 1, #parts do
            local part = parts[i]
            local okComp, comp = pcall(function() return TS_TargetPartInfo.GetComponent(part) end)
            if (not okComp or not comp) and part then okComp, comp = pcall(function() return part:GetComponent() end) end
            local okEnt, go = false, nil
            if okComp and comp then
                okEnt, go = pcall(function() return comp:GetEntity() end)
            end
            local entKey = (okEnt and go) and entityIdKey(go) or nil
            if entKey and not seen[entKey] then
                seen[entKey] = true
                local isVeh = false
                pcall(function() isVeh = go:IsA("vehicleBaseObject") or go:IsA("VehicleObject") end)
                if isVeh then
                    if not isProtectedQaVehicle(go, entKey, mountedKey, pss, garageTrackedKeys) then
                        local vehID = go:GetEntityID()
                        local occList, occSeen = {}, {}
                        pcall(function()
                            local _, p1, p2 = pcall(function() return VehicleComponent.GetAllPassengers(vehID, true) end)
                            local plist = (type(p2) == "table" and p2) or (type(p1) == "table" and p1) or nil
                            if plist then
                                for j = 1, #plist do
                                    local o = plist[j]
                                    local okk = entityIdKey(o)
                                    if o and okk and not occSeen[okk] then occSeen[okk] = true; table.insert(occList, o) end
                                end
                            end
                        end)
                        pcall(function()
                            local drv = VehicleComponent.GetDriverMounted(vehID)
                            local dk = entityIdKey(drv)
                            if drv and dk and not occSeen[dk] then occSeen[dk] = true; table.insert(occList, drv) end
                        end)

                        local safeToClear = true
                        for j = 1, #occList do
                            local occ = occList[j]
                            local isNpc = false
                            pcall(function() isNpc = occ:IsA("NPCPuppet") end)
                            if (not isNpc) or isProtectedQaNpc(occ, entityIdKey(occ), pss) then safeToClear = false; break end
                        end
                        if safeToClear then
                            pcall(function() go:ForceBrakesUntilStoppedOrFor(5.0); go:TurnEngineOn(false) end)
                            for j = 1, #occList do
                                local occ = occList[j]
                                pcall(function()
                                    if ws then ws:UnmountFromVehicle(go, occ, true); ws:StopNpcInWorkspot(occ) end
                                    if mf then
                                        local info = mf:GetMountingInfoSingleWithObjects(occ)
                                        if info and IMountingFacility.InfoIsComplete(info) then
                                            local ureq = UnmountingRequest.new()
                                            ureq.lowLevelMountingInfo = info
                                            local md = MountEventData.new()
                                            md.isInstant = true; md.ignoreHLS = true
                                            ureq.mountData = md
                                            mf:Unmount(ureq)
                                        end
                                    end
                                    EntityGameInterface.Destroy(occ:GetEntity())
                                end)
                            end
                            local okDest, destErr = pcall(function() EntityGameInterface.Destroy(go:GetEntity()) end)
                            if okDest then
                                rpc.qaClearedVehicles = (rpc.qaClearedVehicles or 0) + 1
                            elseif not rpc.qaSweepLastErr then
                                rpc.qaSweepLastErr = "DestroyVeh: " .. tostring(destErr)
                            end
                        end
                    end
                else
                    local isNpc = false
                    pcall(function() isNpc = go:IsA("NPCPuppet") end)
                    if isNpc and not isProtectedQaNpc(go, entKey, pss) then
                        local mounted = false
                        pcall(function() mounted = (VehicleComponent.IsMountedToVehicle(go) == true) end)
                        if not mounted then
                            local okDest, destErr = pcall(function() EntityGameInterface.Destroy(go:GetEntity()) end)
                            if okDest then
                                rpc.qaClearedPeds = (rpc.qaClearedPeds or 0) + 1
                            elseif not rpc.qaSweepLastErr then
                                rpc.qaSweepLastErr = "DestroyPed: " .. tostring(destErr)
                            end
                        end
                    end
                end
            end
        end
    end)
    if not okSweep then rpc.qaSweepLastErr = tostring(sweepErr) end
end

-- Pure in-RAM traffic/crowd suppression toggle (zero UserSettings.json writes).
local function setTrafficSuppressedInternal(suppress)
    local want = (suppress == true)
    local wasActive = (rpc.qaTrafficSuppressed == true)
    rpc.qaTrafficSuppressed = want
    rpc.qaTrafficSweepAccum = 0.0
    rpc.qaLastSweepPos = nil
    if want then
        rpc.qaTrafficWasSuppressed = true
        pcall(function()
            local pl, gms = Game.GetPlayer(), Game.GetGodModeSystem()
            if pl and gms then gms:AddGodMode(pl:GetEntityID(), gameGodModeType.Invulnerable, CName.new("cb2079_qa_suppress")) end
        end)
        if not isPreGameNow() then
            clearQaWantedHeatIfActive(false); if not rpc.qaPreventionDisabled then setQaPreventionHold(true) end
            pcall(function() local p = Game.GetScriptableSystemsContainer():Get("PreventionSystem"); if p then local r = TogglePreventionCrowdSpawns.new(); r.toggle = false; p:QueueRequest(r) end end)
        end
        if (not wasActive) and GameOptions and GameOptions.Get and GameOptions.SetBool then
            rpc.qaSavedGameOptions = {}
            for _, cand in ipairs(QA_GAMEOPTION_CANDIDATES) do
                pcall(function()
                    local raw = GameOptions.Get(cand.grp, cand.opt)
                    if raw == "true" or raw == "false" then
                        table.insert(rpc.qaSavedGameOptions, { grp = cand.grp, opt = cand.opt, orig = (raw == "true") })
                        table.insert(rpc.qaLastGameOptionsApplied, cand.grp .. "/" .. cand.opt .. ":" .. raw .. "->" .. tostring(cand.suppressVal))
                        GameOptions.SetBool(cand.grp, cand.opt, cand.suppressVal)
                    end
                end)
            end
        end
        sweepQaAmbientTrafficAndCrowds()
    elseif wasActive or rpc.qaPreventionDisabled then
        if wasActive then pcall(function() local pl, gms = Game.GetPlayer(), Game.GetGodModeSystem(); if pl and gms then gms:RemoveGodMode(pl:GetEntityID(), gameGodModeType.Invulnerable, CName.new("cb2079_qa_suppress")) end end) end
        if not isPreGameNow() then
            clearQaWantedHeatIfActive(false); if rpc.qaPreventionDisabled then setQaPreventionHold(false) end
            if wasActive then pcall(function() local p = Game.GetScriptableSystemsContainer():Get("PreventionSystem"); if p then local r = TogglePreventionCrowdSpawns.new(); r.toggle = true; p:QueueRequest(r) end end) end
        end
        rpc.qaPreventionDisabled = false
        if GameOptions and GameOptions.SetBool and type(rpc.qaSavedGameOptions) == "table" then
            for _, saved in ipairs(rpc.qaSavedGameOptions) do pcall(GameOptions.SetBool, saved.grp, saved.opt, saved.orig) end
        end
        rpc.qaSavedGameOptions = {}
    end
    return true
end

local function cleanupActiveTaskState()
    if rpc.hudForcedHidden then
        pcall(setHudHiddenInternal, false)
    else
        local hudSys = getSystem("Edgerunners2079HudSystem")
        if hudSys then
            pcall(function()
                if hudSys:IsForceHiddenForCapture() then
                    hudSys:SetForceHiddenForCapture(false)
                end
            end)
        end
    end
    if rpc.fppCameraDirty then
        pcall(resetFppCameraInternal)
    end
    if rpc.qaTrafficSuppressed or rpc.qaPreventionDisabled or (#(rpc.qaSavedGameOptions or {}) > 0) then
        pcall(setTrafficSuppressedInternal, false)
    end
    rpc.qaProtectedEntities = {}
    rpc.qaLastSweepPos = nil
end

local function tickActiveTask(dt)
    local task = rpc.activeTask
    if not task then
        return
    end
    task.elapsed = task.elapsed + dt
    task.stepElapsed = task.stepElapsed + dt

    if task.elapsed > task.timeoutSec then
        local tId = task.id
        local tName = task.name
        local logs = task.logs
        rpc.activeTask = nil
        cleanupActiveTaskState()
        writeRpcResult(tId, false, "Task timeout after " .. string.format("%.1fs", task.elapsed) .. " in " .. tName, { logs = logs })
        writeHeartbeat()
        return
    end

    local step = task.steps[task.stepIdx]
    if not step then
        local tId = task.id
        local logs = task.logs
        local data = task.data
        rpc.activeTask = nil
        cleanupActiveTaskState()
        writeRpcResult(tId, true, "OK", { logs = logs, data = data })
        writeHeartbeat()
        return
    end
    if task.lastHeartbeatStepIdx ~= task.stepIdx then
        task.lastHeartbeatStepIdx = task.stepIdx
        writeHeartbeat()
    end

    local okCall, status, msg = pcall(step.fn, task, dt)
    if not okCall then
        local tId = task.id
        local logs = task.logs
        rpc.activeTask = nil
        cleanupActiveTaskState()
        writeRpcResult(tId, false, "Step exception (" .. tostring(step.name) .. "): " .. tostring(status), { logs = logs })
        writeHeartbeat()
        return
    end

    if status == "wait" then
        if step.timeoutSec and task.stepElapsed > step.timeoutSec then
            if step.abortOnTimeout ~= false then
                local tId = task.id
                local logs = task.logs
                table.insert(logs, string.format("_timeout_diag: simTime=%.2f inMenu=%s isPreGame=%s qaSupp=%s sweeps=%d veh=%d ped=%d prot=%d err=%s",
                    getSimTimeSec(), tostring(isInMenuNow()), tostring(isPreGameNow()), tostring(rpc.qaTrafficSuppressed),
                    rpc.qaTrafficSweeps or 0, rpc.qaClearedVehicles or 0, rpc.qaClearedPeds or 0,
                    rpc.qaProtectedCount or 0, tostring(rpc.qaSweepLastErr or "none")))
                rpc.activeTask = nil
                cleanupActiveTaskState()
                writeRpcResult(tId, false, "Step timeout (" .. tostring(step.name) .. ")", { logs = logs })
                writeHeartbeat()
                return
            else
                task.stepIdx = task.stepIdx + 1
                task.stepElapsed = 0.0
            end
        end
    elseif status == "abort" then
        local tId = task.id
        local logs = task.logs
        rpc.activeTask = nil
        cleanupActiveTaskState()
        writeRpcResult(tId, false, tostring(msg or ("Aborted in " .. tostring(step.name))), { logs = logs })
        writeHeartbeat()
    else
        if msg then
            table.insert(task.logs, tostring(step.name) .. ": " .. tostring(msg))
        end
        task.stepIdx = task.stepIdx + 1
        task.stepElapsed = 0.0
    end
end

local function makeHelpers()
    return {
        getSystem = getSystem,
        isPreGameNow = isPreGameNow,
        isInMenuNow = isInMenuNow,
        getSimTimeSec = getSimTimeSec,
        describeEcuOpenBlocker = describeEcuOpenBlockerInternal,
        isEcuBlockerClean = isEcuBlockerCleanInternal,
        isEcuBlockerTransient = isEcuBlockerTransientInternal,
        setHudHidden = setHudHiddenInternal,
        setTrafficSuppressed = setTrafficSuppressedInternal,
        isTrafficSuppressed = function()
            return rpc.qaTrafficSuppressed == true
        end,
        protectEntity = protectQaEntity,
        markFppCameraDirty = function()
            rpc.fppCameraDirty = true
        end,
        resetFppCamera = function()
            return resetFppCameraInternal()
        end,
        requestAnomalyScreenshotAsync = function(ctx, scenarioName, phase)
            if not ctx or not ctx.data then return false end
            if ctx.data._anomalyShotSent then return false end
            ctx.data._anomalyShotSent = true
            ctx.data._anomalyShotId = tostring(ctx.id) .. "_" .. tostring(phase or "anomaly")
            os.remove(FILE_SS_ACK)
            writeJsonAtomic(FILE_SS_REQ, {
                id = ctx.data._anomalyShotId,
                scenario = tostring(scenarioName),
                phase = tostring(phase or "anomaly")
            })
            return true
        end,
        requestScreenshotStep = function(scenarioName, phase, opts)
            local requireCapture = (opts == true) or (type(opts) == "table" and opts.requireCapture == true)
            local whenFn = (type(opts) == "table" and type(opts.when) == "function") and opts.when or nil
            return {
                name = "screenshot_" .. tostring(phase),
                timeoutSec = 10.0,
                abortOnTimeout = requireCapture,
                fn = function(ctx, _)
                    if not ctx.data._ssReqSent then
                        if whenFn and (not whenFn(ctx)) then
                            return "done", "screenshot skipped (no anomaly)"
                        end
                        if ctx.data._anomalyShotSent and ctx.data._anomalyShotId then
                            ctx.data._ssReqSent = true
                            ctx.data._ssReqId = ctx.data._anomalyShotId
                            return "wait"
                        end
                        ctx.data._ssReqSent = true
                        ctx.data._ssReqId = tostring(ctx.id) .. "_" .. tostring(phase)
                        os.remove(FILE_SS_ACK)
                        writeJsonAtomic(FILE_SS_REQ, {
                            id = ctx.data._ssReqId,
                            scenario = tostring(scenarioName),
                            phase = tostring(phase)
                        })
                        return "wait"
                    end
                    local ack = readAndConsumeJsonFile(FILE_SS_ACK)
                    if ack and tostring(ack.id) == ctx.data._ssReqId then
                        ctx.data._ssReqSent = nil
                        if requireCapture and ack.ok ~= true then
                            return "abort", "Required screenshot failed: " .. tostring(phase)
                        end
                        return "done", "screenshot ack ok=" .. tostring(ack.ok)
                    end
                    if ctx.stepElapsed >= 8.0 then
                        ctx.data._ssReqSent = nil
                        if requireCapture then
                            return "abort", "Required screenshot timed out (no ack): " .. tostring(phase)
                        end
                        return "done", "screenshot ack fallback"
                    end
                    return "wait"
                end
            }
        end,
        requestKeyPulseStep = function(label, keySpec, opts)
            local requireAck = true
            local onTick = nil
            local whenFn = nil
            if type(opts) == "table" then
                if opts.requireAck == false then requireAck = false end
                if type(opts.onTick) == "function" then onTick = opts.onTick end
                if type(opts.when) == "function" then whenFn = opts.when end
            end
            local keyName = type(keySpec) == "string" and keySpec or (type(keySpec) == "table" and tostring(keySpec.key or "") or "")
            local vkNum = type(keySpec) == "table" and tonumber(keySpec.vk) or 0
            local scanNum = type(keySpec) == "table" and tonumber(keySpec.scan) or 0
            local isExt = type(keySpec) == "table" and (keySpec.isExtended == true) or false
            local holdMs = type(opts) == "table" and tonumber(opts.holdMs) or 0
            return {
                name = label or ("key_pulse_" .. tostring(keyName)),
                timeoutSec = 12.0 + (holdMs / 1000.0),
                abortOnTimeout = requireAck,
                fn = function(ctx, _)
                    if not ctx.data._inReqSent then
                        if whenFn and (not whenFn(ctx)) then
                            return "done", "key pulse skipped (condition false)"
                        end
                        ctx.data._inReqSent = true
                        ctx.data._inReqId = tostring(ctx.id) .. "_" .. tostring(label or keyName)
                        os.remove(FILE_INPUT_ACK)
                        writeJsonAtomic(FILE_INPUT_REQ, {
                            id = ctx.data._inReqId,
                            key = keyName,
                            vk = vkNum,
                            scan = scanNum,
                            isExtended = isExt,
                            holdMs = holdMs
                        })
                        return "wait"
                    end
                    if onTick then onTick(ctx, ctx.stepElapsed) end
                    local ack = readAndConsumeJsonFile(FILE_INPUT_ACK)
                    if ack and tostring(ack.id) == ctx.data._inReqId then
                        ctx.data._inReqSent = nil
                        if requireAck and ack.ok ~= true then
                            return "abort", "Physical key pulse failed: " .. tostring(label or keyName)
                        end
                        return "done", "key pulse ack key=" .. tostring(keyName) .. " ok=" .. tostring(ack.ok)
                    end
                    if ctx.stepElapsed >= (8.0 + (holdMs / 1000.0)) then
                        ctx.data._inReqSent = nil
                        if requireAck then
                            return "abort", "Physical key pulse timed out (no ack): " .. tostring(label or keyName)
                        end
                        return "done", "key pulse ack fallback"
                    end
                    return "wait"
                end
            }
        end,
        requestChordHoldStep = function(label, keysList, holdMs, opts)
            local requireAck = true
            local staggerMs = 0
            local onTick = nil
            if type(opts) == "table" then
                if opts.requireAck == false then requireAck = false end
                if opts.staggerMs then staggerMs = tonumber(opts.staggerMs) or 0 end
                if type(opts.onTick) == "function" then onTick = opts.onTick end
            end
            holdMs = tonumber(holdMs) or 300
            return {
                name = label or "chord_hold",
                timeoutSec = 14.0 + (holdMs / 1000.0),
                abortOnTimeout = requireAck,
                fn = function(ctx, _)
                    if not ctx.data._inReqSent then
                        ctx.data._inReqSent = true
                        ctx.data._inReqId = tostring(ctx.id) .. "_" .. tostring(label or "chord")
                        os.remove(FILE_INPUT_ACK)
                        writeJsonAtomic(FILE_INPUT_REQ, {
                            id = ctx.data._inReqId,
                            key = table.concat(keysList or {}, "+"),
                            keys = keysList or {},
                            holdMs = holdMs,
                            staggerMs = staggerMs
                        })
                        return "wait"
                    end
                    if onTick then onTick(ctx, ctx.stepElapsed) end
                    local ack = readAndConsumeJsonFile(FILE_INPUT_ACK)
                    if ack and tostring(ack.id) == ctx.data._inReqId then
                        ctx.data._inReqSent = nil
                        if requireAck and ack.ok ~= true then
                            return "abort", "Physical chord hold failed: " .. tostring(label)
                        end
                        return "done", "chord hold ack keys=" .. table.concat(keysList or {}, "+") .. " ok=" .. tostring(ack.ok)
                    end
                    if ctx.stepElapsed >= (10.0 + (holdMs / 1000.0)) then
                        ctx.data._inReqSent = nil
                        if requireAck then
                            return "abort", "Physical chord hold timed out (no ack): " .. tostring(label)
                        end
                        return "done", "chord hold ack fallback"
                    end
                    return "wait"
                end
            }
        end,
        requestMouseStep = function(label, mouseSpec, opts)
            local requireAck = true
            if type(opts) == "table" and opts.requireAck == false then requireAck = false end
            local dx = type(mouseSpec) == "table" and (tonumber(mouseSpec.dx) or 0) or 0
            local dy = type(mouseSpec) == "table" and (tonumber(mouseSpec.dy) or 0) or 0
            local steps = type(mouseSpec) == "table" and (tonumber(mouseSpec.steps) or 1) or 1
            local btn = type(mouseSpec) == "table" and tostring(mouseSpec.button or "") or ""
            local holdMs = type(mouseSpec) == "table" and (tonumber(mouseSpec.holdMs) or 0) or 0
            return {
                name = label or "mouse_action",
                timeoutSec = 12.0 + (holdMs / 1000.0),
                abortOnTimeout = requireAck,
                fn = function(ctx, _)
                    if not ctx.data._inReqSent then
                        ctx.data._inReqSent = true
                        ctx.data._inReqId = tostring(ctx.id) .. "_" .. tostring(label or "mouse")
                        os.remove(FILE_INPUT_ACK)
                        writeJsonAtomic(FILE_INPUT_REQ, {
                            id = ctx.data._inReqId,
                            key = "MOUSE_" .. btn,
                            mouseDx = dx,
                            mouseDy = dy,
                            mouseSteps = steps,
                            mouseButton = btn,
                            holdMs = holdMs
                        })
                        return "wait"
                    end
                    local ack = readAndConsumeJsonFile(FILE_INPUT_ACK)
                    if ack and tostring(ack.id) == ctx.data._inReqId then
                        ctx.data._inReqSent = nil
                        if requireAck and ack.ok ~= true then
                            return "abort", "Physical mouse action failed: " .. tostring(label)
                        end
                        return "done", "mouse ack ok=" .. tostring(ack.ok)
                    end
                    if ctx.stepElapsed >= (8.0 + (holdMs / 1000.0)) then
                        ctx.data._inReqSent = nil
                        if requireAck then
                            return "abort", "Physical mouse action timed out (no ack): " .. tostring(label)
                        end
                        return "done", "mouse ack fallback"
                    end
                    return "wait"
                end
            }
        end,
        waitDelayStep = function(label, sec)
            return {
                name = label or "wait_delay",
                timeoutSec = (sec or 1.0) + 5.0,
                fn = function(ctx, _)
                    if ctx.stepElapsed >= (sec or 1.0) then
                        return "done"
                    end
                    return "wait"
                end
            }
        end,
        waitGameplayReadyStep = function(label, minSec)
            return {
                name = label or "wait_gameplay_ready",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    if ctx.stepElapsed < math.max(3.0, tonumber(minSec) or 3.0) then
                        return "wait"
                    end
                    if not isPreGameNow() and not isInMenuNow() and not rpc.inInitialLoading and rpc.simAdvancing and Game.GetPlayer() ~= nil then
                        return "done"
                    end
                    return "wait"
                end
            }
        end,
        waitSimAdvancingNoExclusivePopupStep = function(label, budgetSec)
            local stepName, budget, baseSim, baseReal = (label or "wait_sim_advancing_no_exclusive_popup"), math.max(2.0, tonumber(budgetSec) or 8.0), nil, nil
            return {
                name = stepName, timeoutSec = budget + 2.0,
                fn = function(ctx, _)
                    local simNow, desc = getSimTimeSec(), describeEcuOpenBlockerInternal()
                    local readyNow = (not isPreGameNow()) and (not isInMenuNow()) and (not rpc.inInitialLoading) and (Game.GetPlayer() ~= nil) and isEcuBlockerCleanInternal(desc)
                    if not readyNow then
                        baseSim, baseReal = nil, nil
                    elseif baseSim == nil then
                        baseSim, baseReal = simNow, ctx.stepElapsed
                    else
                        local realDt, simDt = ctx.stepElapsed - baseReal, simNow - baseSim
                        if realDt >= 0.5 and simDt >= 0.3 then
                            return "done", string.format("sim advancing + no exclusive popup (sim=%.3f +%.3fs/%.2fs) | %s", simNow, simDt, realDt, desc)
                        end
                    end
                    if ctx.stepElapsed >= budget then
                        return "abort", string.format("Sim/popup readiness gate failed (%s) after %.1fs (sim=%.3f delta=%.3f) | %s", stepName, ctx.stepElapsed, simNow, (baseSim ~= nil) and (simNow - baseSim) or 0.0, desc)
                    end
                    return "wait"
                end
            }
        end
    }
end

local function buildLoadSaveSteps(saveName)
    local target = tostring(saveName or "")
    return {
        {
            name = "goto_main_menu_if_needed",
            timeoutSec = 20.0,
            fn = function(ctx, _)
                if isPreGameNow() then
                    return "done", "already pre-game"
                end
                if not ctx.data.sentMainMenu then
                    ctx.data.sentMainMenu = true
                    rpc.saveController = nil
                    rpc.savesList = {}
                    rpc.saveMetaByName = {}
                    rpc.saveMetaByIndex = {}
                    local h = getLiveRequestsHandler()
                    if h then
                        pcall(function() h:GotoMainMenu() end)
                    end
                end
                return "wait"
            end
        },
        {
            name = "request_saves_for_load",
            timeoutSec = 25.0,
            fn = function(ctx, _)
                if rpc.saveController == nil then
                    return "wait"
                end
                if not ctx.data.requestedSaves then
                    ctx.data.requestedSaves = true
                    ctx.data.requestedGen = rpc.savesGen
                    ctx.data.lastReqAt = ctx.stepElapsed
                    local h = getLiveRequestsHandler()
                    if h then
                        pcall(function() h:RequestSavesForLoad() end)
                    end
                end
                if rpc.savesGen > ctx.data.requestedGen then
                    return "done", "saves count=" .. tostring(#rpc.savesList)
                end
                if (ctx.stepElapsed - (ctx.data.lastReqAt or 0.0)) >= 2.5 then
                    ctx.data.lastReqAt = ctx.stepElapsed
                    local h = getLiveRequestsHandler()
                    if h then
                        pcall(function() h:RequestSavesForLoad() end)
                    end
                end
                return "wait"
            end
        },
        {
            name = "dispatch_load_save",
            timeoutSec = 15.0,
            fn = function(ctx, _)
                local foundIdx = -1
                for i, name in ipairs(rpc.savesList) do
                    if tostring(name) == target then
                        foundIdx = i - 1
                        break
                    end
                end
                if foundIdx < 0 then
                    return "abort", "Save slot not found in savesList: " .. target
                end
                local h = getLiveRequestsHandler()
                if not h then
                    return "abort", "SystemRequestsHandler unavailable"
                end
                rpc.simAdvancing = false
                rpc.simAdvancingTicks = 0
                rpc.lastSimStamp = -1.0
                local okLoad = pcall(function() h:LoadSavedGame(foundIdx) end)
                if not okLoad then
                    return "abort", "LoadSavedGame threw for index " .. tostring(foundIdx)
                end
                return "done", "dispatched LoadSavedGame(" .. tostring(foundIdx) .. ")"
            end
        },
        {
            name = "wait_sim_advancing_barrier",
            timeoutSec = 90.0,
            fn = function(ctx, _)
                if ctx.stepElapsed < 2.0 then
                    return "wait"
                end
                if not isPreGameNow() and not isInMenuNow() and not rpc.inInitialLoading and rpc.simAdvancing and Game.GetPlayer() ~= nil then
                    ctx.data.simReadyAt = ctx.data.simReadyAt or ctx.stepElapsed
                    if (ctx.stepElapsed - ctx.data.simReadyAt) >= 3.0 then return "done", "gameplay ready +3s asset settle simTime=" .. string.format("%.2f", getSimTimeSec()) end
                end
                return "wait"
            end
        }
    }
end

local function sampleSplineRecorder()
    local rec = rpc.splineRec
    if not rec or not rec.active then
        return
    end
    if isPreGameNow() or isInMenuNow() or rpc.inInitialLoading then
        return
    end
    local okSample, pt = pcall(function()
        local pl = Game.GetPlayer()
        if not pl then return nil end
        local veh = pl:GetMountedVehicle()
        local src = veh or pl
        local pos = src:GetWorldPosition()
        local fwd = src:GetWorldForward()
        local yaw = math.deg(math.atan2(fwd.y, fwd.x))
        local spd = 0.0
        if veh then
            local vel = veh:GetLinearVelocity()
            spd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
        end
        return {
            x = pos.x,
            y = pos.y,
            z = pos.z,
            yaw = yaw,
            speed = spd,
            t = getSimTimeSec()
        }
    end)
    if not okSample or not pt then
        return
    end
    if rec.lastPos then
        local dx = pt.x - rec.lastPos.x
        local dy = pt.y - rec.lastPos.y
        local dz = pt.z - rec.lastPos.z
        local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
        if dist < (rec.minDist or 10.0) then
            return
        end
    end
    rec.lastPos = { x = pt.x, y = pt.y, z = pt.z }
    table.insert(rec.points, pt)
end

local function dumpSplineRecorder(customOutFile)
    local rec = rpc.splineRec
    local outPath = tostring(customOutFile or rec.outFile or ("gitl_spline_" .. tostring(rec.routeName or "route") .. ".json"))
    rec.outFile = outPath
    local okWrite = writeJsonAtomic(outPath, {
        routeName = rec.routeName,
        minDist = rec.minDist,
        pointCount = #rec.points,
        points = rec.points
    })
    return okWrite, outPath, #rec.points
end

local function handleRpcCommand(cmd)
    local id = cmd.id or tostring(os.clock())
    local action = tostring(cmd.action or "")
    if action == "ping" or action == "status" then
        writeRpcResult(id, true, "pong", {
            rpcVersion = RPC_VERSION,
            scenariosLoaded = (Scenarios ~= nil),
            scenarioLoadError = lastScenarioLoadError,
            scenarios = (Scenarios and Scenarios.catalog) or {}
        })
    elseif action == "cancel" then
        rpc.activeTask = nil
        cleanupActiveTaskState()
        writeRpcResult(id, true, "cancelled")
    elseif action == "reload_scenarios" then
        if rpc.activeTask ~= nil then
            writeRpcResult(id, false, "Busy running active task: " .. tostring(rpc.activeTask.name))
            return
        end
        local okRel, relErr = reloadScenarios()
        writeRpcResult(id, okRel, okRel and "scenarios_reloaded" or tostring(relErr), {
            scenariosLoaded = (Scenarios ~= nil),
            scenarioLoadError = lastScenarioLoadError
        })
    elseif action == "dump_live" then
        writeRpcResult(id, true, "snapshot")
    elseif action == "list_saves" then
        writeRpcResult(id, true, "saves", { saves = rpc.savesList })
    elseif action == "set_facts" then
        local qs = Game.GetQuestsSystem()
        if qs and type(cmd.facts) == "table" then
            for k, v in pairs(cmd.facts) do
                pcall(function() qs:SetFactStr(tostring(k), tonumber(v) or 0) end)
            end
            writeRpcResult(id, true, "facts updated")
        else
            writeRpcResult(id, false, "QuestsSystem or facts table missing")
        end
    elseif action == "teleport" then
        local pl = Game.GetPlayer()
        if pl and cmd.x and cmd.y and cmd.z then
            local pos = Vector4.new(tonumber(cmd.x), tonumber(cmd.y), tonumber(cmd.z), 1.0)
            local rot = EulerAngles.new(0, 0, tonumber(cmd.yaw) or 0)
            pcall(function() Game.GetTeleportationFacility():Teleport(pl, pos, rot) end)
            startAsyncTask(id, "teleport", { makeHelpers().waitGameplayReadyStep("wait_post_tp", 2.0) }, 25.0)
        else
            writeRpcResult(id, false, "Missing player or teleport coordinates")
        end
    elseif action == "load_save" then
        startAsyncTask(id, "load_save:" .. tostring(cmd.saveName), buildLoadSaveSteps(cmd.saveName), tonumber(cmd.timeoutSec) or 120.0)
    elseif action == "run_scenario" then
        if rpc.activeTask ~= nil then
            writeRpcResult(id, false, "Busy running active task: " .. tostring(rpc.activeTask.name))
            return
        end
        local okRel, relErr = reloadScenarios()
        if not okRel or not Scenarios then
            writeRpcResult(id, false, "scenarios.lua reload failed: " .. tostring(relErr or lastScenarioLoadError or "unknown"))
            return
        end
        local scName = tostring(cmd.scenario or "")
        installExEntitySpawnerHook()
        resetQaSuppressionCounters()
        local okBuild, steps, err = pcall(Scenarios.build, scName, makeHelpers(), cmd.params or {})
        if not okBuild then
            writeRpcResult(id, false, "scenarios.lua build error: " .. tostring(steps))
            return
        end
        if not steps then
            writeRpcResult(id, false, tostring(err or ("Unknown scenario: " .. scName)))
            return
        end
        local started = startAsyncTask(id, "scenario:" .. scName, steps, tonumber(cmd.timeoutSec) or 90.0)
        if started and shouldAutoSuppressTraffic(scName, cmd.params) then
            pcall(setTrafficSuppressedInternal, true)
        end
    elseif action == "start_spline_rec" then
        local routeName = tostring(cmd.routeName or "route_01")
        local minDist = tonumber(cmd.minDist) or 10.0
        if minDist < 1.0 then minDist = 1.0 end
        rpc.splineRec.active = true
        rpc.splineRec.routeName = routeName
        rpc.splineRec.minDist = minDist
        rpc.splineRec.lastPos = nil
        rpc.splineRec.points = {}
        rpc.splineRec.outFile = tostring(cmd.outFile or ("gitl_spline_" .. routeName .. ".json"))
        logInfo("Spline recorder started: " .. routeName .. " (minDist=" .. string.format("%.1f", minDist) .. "m)")
        writeRpcResult(id, true, "spline_rec_started", { routeName = routeName, minDist = minDist, outFile = rpc.splineRec.outFile })
    elseif action == "stop_spline_rec" then
        rpc.splineRec.active = false
        local okW, outPath, cnt = dumpSplineRecorder(cmd.outFile)
        logInfo("Spline recorder stopped: " .. tostring(cnt) .. " pts -> " .. outPath)
        writeRpcResult(id, okW, okW and "spline_rec_stopped" or "spline_rec_write_failed", { pointCount = cnt, outFile = outPath })
    elseif action == "dump_spline_rec" then
        local okW, outPath, cnt = dumpSplineRecorder(cmd.outFile)
        writeRpcResult(id, okW, okW and "spline_rec_dumped" or "spline_rec_write_failed", { pointCount = cnt, outFile = outPath, points = rpc.splineRec.points })
    elseif action == "exit_game" then
        writeRpcResult(id, true, "exiting")
        local hExit = getLiveRequestsHandler()
        if hExit then
            pcall(function() hExit:ExitGame() end)
        end
    else
        writeRpcResult(id, false, "Unknown action: " .. action)
    end
end

local function registerSaveLoadObservers()
    -- Native RTTI name: gameuiInGameMenuGameController (NOT bare inGameMenuGameController)
    Observe("gameuiInGameMenuGameController", "OnInitialize", function(self) pcall(function() rpc.systemRequestsHandler = self:GetSystemRequestsHandler() end) end)
    Observe("SingleplayerMenuGameController", "OnInitialize", function(self) rpc.onMainMenu = true; rpc.saveController = self; writeHeartbeat() end)
    Observe("SingleplayerMenuGameController", "OnUninitialize", function(_) rpc.onMainMenu = false; rpc.saveController = nil; writeHeartbeat() end)
    Observe("LoadGameMenuGameController", "OnInitialize", function(self) rpc.saveController = self end)
    Observe("LoadGameMenuGameController", "OnUninitialize", function(_) rpc.saveController = nil end)
    -- Never let OnQuickLoadSavesReady overwrite savesList; only observe OnSavesForLoadReady
    local function onSavesReady(_, saves)
        rpc.savesList = {}
        if saves then for i = 1, #saves do table.insert(rpc.savesList, tostring(saves[i])) end end
        rpc.savesGen = rpc.savesGen + 1
    end
    Observe("LoadGameMenuGameController", "OnSavesForLoadReady", onSavesReady)
    Observe("SingleplayerMenuGameController", "OnSavesForLoadReady", onSavesReady)
    Observe("EngagementScreenGameController", "OnInitialize", function(_) rpc.inEngagement = true; writeHeartbeat() end)
    Observe("EngagementScreenGameController", "OnUninitialize", function(_) rpc.inEngagement = false; writeHeartbeat() end)
    Observe("InitializeUserScreenGameController", "OnInitialize", function(_) rpc.inInitUser = true; writeHeartbeat() end)
    Observe("InitializeUserScreenGameController", "OnUninitialize", function(_) rpc.inInitUser = false; writeHeartbeat() end)
    Observe("InitialLoadingScreenLogicController", "OnInitialize", function(_)
        rpc.inInitialLoading = true; rpc.loadingSkipReady = false; rpc.simAdvancing = false; rpc.simAdvancingTicks = 0; rpc.lastSimStamp = -1.0; writeHeartbeat()
    end)
    Observe("InitialLoadingScreenLogicController", "OnUninitialize", function(_) rpc.inInitialLoading = false; rpc.loadingSkipReady = false; writeHeartbeat() end)
    Observe("InitialLoadingScreenLogicController", "OnAnimReadyForLoadingSkipEvent", function(_) rpc.loadingSkipReady = true; writeHeartbeat() end)
    Observe("PatchNotesGameController", "OnInitialize", function(self) pcall(function() self:Close() end) end)
end

registerForEvent("onInit", function()
    installExEntitySpawnerHook()
    local okSc, _ = reloadScenarios()
    if okSc and Scenarios then
        logInfo("Loaded scenarios.lua via loadfile (" .. tostring(#(Scenarios.catalog or {})) .. " scenarios)")
    end
    registerSaveLoadObservers()
    writeHeartbeat()
end)

registerForEvent("onShutdown", function()
    pcall(cleanupActiveTaskState)
end)

registerForEvent("onUpdate", function(rawDt)
    local dt = tonumber(rawDt) or 0.016
    if dt > 0.25 then dt = 0.25 end
    if dt < 0.0 then dt = 0.0 end

    -- Track post-load readiness via EngineTime.ToFloat(Game.GetSimTime())
    if not isPreGameNow() and not isInMenuNow() and not rpc.inInitialLoading then
        local simNow = getSimTimeSec()
        if simNow > 0.0 and simNow > rpc.lastSimStamp then
            rpc.lastSimStamp = simNow
            rpc.simAdvancingTicks = rpc.simAdvancingTicks + 1
            if rpc.simAdvancingTicks >= 3 then
                local wasStale = (not rpc.simAdvancing) or rpc.inInitialLoading or rpc.loadingSkipReady or rpc.inEngagement or rpc.inInitUser
                rpc.simAdvancing = true
                if wasStale then
                    rpc.inInitialLoading = false
                    rpc.loadingSkipReady = false
                    rpc.inEngagement = false
                    rpc.inInitUser = false
                    writeHeartbeat()
                end
            end
        end
    end

    rpc.pollAccum = rpc.pollAccum + dt
    if rpc.pollAccum >= 0.15 then
        rpc.pollAccum = 0.0
        local cmd = readAndConsumeJsonFile(FILE_CMD)
        if cmd then
            local okRpc, errRpc = pcall(handleRpcCommand, cmd)
            if not okRpc then
                writeRpcResult(cmd.id or "error", false, "Unhandled RPC error: " .. tostring(errRpc))
            end
        end
    end

    if rpc.activeTask ~= nil then
        tickActiveTask(dt)
    end

    if rpc.qaTrafficSuppressed and not isPreGameNow() and not isInMenuNow() and not rpc.inInitialLoading then
        local forceSweep = false
        local okTp, vp = pcall(function()
            local pl = Game.GetPlayer()
            return pl and pl:GetWorldPosition() or nil
        end)
        if okTp and vp then
            if rpc.qaLastSweepPos == nil then
                forceSweep = true
            else
                local dx = vp.x - rpc.qaLastSweepPos.x
                local dy = vp.y - rpc.qaLastSweepPos.y
                local dz = vp.z - rpc.qaLastSweepPos.z
                if (dx * dx + dy * dy + dz * dz) > 100.0 then
                    forceSweep = true
                end
            end
        end
        rpc.qaTrafficSweepAccum = rpc.qaTrafficSweepAccum + dt
        if forceSweep or rpc.qaTrafficSweepAccum >= 0.25 then
            rpc.qaTrafficSweepAccum = 0.0
            sweepQaAmbientTrafficAndCrowds()
        end
    end

    if rpc.splineRec and rpc.splineRec.active then
        sampleSplineRecorder()
    end

    rpc.hbAccum = rpc.hbAccum + dt
    local hbInterval = (rpc.inEngagement or rpc.inInitUser or rpc.inInitialLoading or rpc.loadingSkipReady or rpc.activeTask ~= nil) and 0.5 or 2.0
    if rpc.hbAccum >= hbInterval then
        rpc.hbAccum = 0.0
        writeHeartbeat()
    end
end)

registerForEvent("onOverlayOpen", function() showOverlay = true end)
registerForEvent("onOverlayClose", function() showOverlay = false end)

registerForEvent("onDraw", function()
    if not showOverlay then return end
    if ImGui.Begin("Cyberpunk 2079 Dev Harness (GITL v" .. RPC_VERSION .. ")") then
        ImGui.Text("SimTime: " .. string.format("%.2f", getSimTimeSec()) .. " | Ready: " .. tostring(rpc.simAdvancing))
        if ImGui.Button("Toggle Drift/Grip") then
            local d = getSystem("Edgerunners2079DriftPhysicsSystem")
            if d then pcall(function() d:ToggleDriftMode() end) end
        end
        ImGui.SameLine()
        if ImGui.Button("Open Pit-Stop Hub") then
            local u = getSystem("Edgerunners2079GarageUI")
            if u then pcall(function() u:OpenPitStopHub(207901) end) end
        end
        ImGui.SameLine()
        if ImGui.Button("Claim Loaner") then
            local l = getSystem("Edgerunners2079LossAndPursuitSystem")
            if l then pcall(function() l:ClaimLoanerBeater() end) end
        end
        ImGui.Separator()
        ImGui.Text("Spline Waypoint Recorder: " .. (rpc.splineRec.active and "REC" or "IDLE") .. " | Pts: " .. tostring(#rpc.splineRec.points))
        if ImGui.Button("Start Spline Rec") then
            rpc.splineRec.active = true
            rpc.splineRec.lastPos = nil
            rpc.splineRec.points = {}
            logInfo("ImGui spline recorder started (" .. tostring(rpc.splineRec.routeName) .. ")")
        end
        ImGui.SameLine()
        if ImGui.Button("Stop Spline Rec") then
            rpc.splineRec.active = false
            logInfo("ImGui spline recorder stopped (" .. tostring(#rpc.splineRec.points) .. " pts)")
        end
        ImGui.SameLine()
        if ImGui.Button("Save Spline JSON") then
            local okW, outPath, cnt = dumpSplineRecorder(nil)
            logInfo("Saved spline JSON ok=" .. tostring(okW) .. " pts=" .. tostring(cnt) .. " file=" .. outPath)
        end
        ImGui.SameLine()
        if ImGui.Button("Reload scenarios.lua") then
            if rpc.activeTask == nil then
                local okRel, relErr = reloadScenarios()
                logInfo(okRel and "Reloaded scenarios.lua" or ("Reload failed: " .. tostring(relErr)))
            end
        end
        if lastScenarioLoadError then
            ImGui.Text("Scenario load error: " .. tostring(lastScenarioLoadError))
        end
        if Scenarios and type(Scenarios.catalog) == "table" and type(Scenarios.build) == "function" then
            ImGui.Separator()
            ImGui.Text("Manual Scenarios:")
            for _, scName in ipairs(Scenarios.catalog) do
                if ImGui.Button("Run: " .. scName) then
                    if rpc.activeTask == nil then
                        installExEntitySpawnerHook()
                        resetQaSuppressionCounters()
                        local okB, steps = pcall(Scenarios.build, scName, makeHelpers(), {})
                        if okB and steps then
                            local started = startAsyncTask("imgui_" .. scName, scName, steps, 90.0)
                            if started and shouldAutoSuppressTraffic(scName, nil) then
                                pcall(setTrafficSuppressedInternal, true)
                            end
                        end
                    end
                end
            end
        end
        ImGui.Separator()
        for _, ln in ipairs(statusLines) do
            ImGui.Text(ln)
        end
    end
    ImGui.End()
end)
