-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (iconic_callable_probes)
-- Run 4 B1: atomic per-car Judy and Ozob callable record, summon, mount, hood ECU, and cleanup probes.

return function(register, shared)
    local JUDY_RECORD = "Vehicle.cb2079_judy_van_player"
    local JUDY_APPEARANCE = "villefort_columbus__basic_judys_van"
    local JUDY_ICON = "UIIcon.villefort_columbus__basic_player_01"
    local JUDY_ICON_PART = "villefort_columbus__basic_player_01"
    local JUDY_LOCKEY = "Edgerunners2079_Veh_JudyVan"

    local function flatText(value)
        if value == nil then return "" end
        if type(value) == "string" then return value end
        local ok, inner = pcall(function() return value.value end)
        if ok and type(inner) == "string" and inner ~= "" then return inner end
        local okTs, ts = pcall(function() return value:ToString() end)
        if okTs and type(ts) == "string" and ts ~= "" then return ts end
        local okStr, strV = pcall(function() return tostring(value) end)
        if okStr then return strV end
        return ""
    end

    local function entityPathText(rec, recordName)
        local okM, mv = pcall(function() return rec:EntityTemplatePath() end)
        local s1 = okM and flatText(mv) or ""
        if s1 ~= "" and not string.find(s1, "userdata:", 1, true) then return s1 end
        local s2 = flatText(TweakDB:GetFlat(tostring(recordName or JUDY_RECORD) .. ".entityTemplatePath"))
        if s2 ~= "" then return s2 end
        return s1
    end

    local function newTelemetry()
        return {
            questMarked = false,
            questCallOk = false,
            nonModRec = false,
            nonModObj = false,
            ecuElig = false,
            wrapperExempt = false,
            hoodRequired = false,
            hoodReady = false,
            mounted = false,
            mountSettleSec = 0.0,
            unmounted = false,
            realAction = false,
            actionCaption = "",
            hasLaptopComp = false,
            hoodDoorState = -1,
            hoodDispatchOk = false,
            modalOpen = false,
            slot = -1
        }
    end

    local function telemetryText(d)
        d = d or {}
        return string.format(
            "questMarked=%s questCallOk=%s nonModRec=%s nonModObj=%s ecuElig=%s wrapperExempt=%s hoodRequired=%s hoodReady=%s mounted=%s mountSettle=%.2f unmounted=%s realAction=%s caption=%s hasLaptopComp=%s hoodDoorState=%s hoodDispatchOk=%s modalOpen=%s slot=%s",
            tostring(d.questMarked), tostring(d.questCallOk), tostring(d.nonModRec),
            tostring(d.nonModObj), tostring(d.ecuElig), tostring(d.wrapperExempt),
            tostring(d.hoodRequired), tostring(d.hoodReady), tostring(d.mounted),
            tonumber(d.mountSettleSec) or 0.0, tostring(d.unmounted), tostring(d.realAction),
            tostring(d.actionCaption), tostring(d.hasLaptopComp), tostring(d.hoodDoorState),
            tostring(d.hoodDispatchOk), tostring(d.modalOpen), tostring(d.slot))
    end

    local function cleanupJudy(ctx, helpers)
        if ctx.data.judyCleaned then return end
        ctx.data.judyCleaned = true
        local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
        local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
        local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
        if uiSys and uiSys:IsEcuLaptopOpen() then pcall(function() uiSys:CloseEcuLaptop() end) end
        local v = ctx.data.jVeh
        if v and garageSys then
            pcall(function()
                if v:IsAttached() and v:IsPlayerDriver() then garageSys:UnmountPlayerFromVehicle(v) end
            end)
        end
        if ctx.data.spawnRequested then
            local vs = Game.GetVehicleSystem()
            if vs then pcall(function() vs:DespawnPlayerVehicle(GarageVehicleID.Resolve(JUDY_RECORD)) end) end
            if v and exEntitySpawner and exEntitySpawner.Despawn then
                pcall(function()
                    if v:IsAttached() and v:GetRecordID().hash == TweakDBID.new(JUDY_RECORD).hash then
                        exEntitySpawner.Despawn(v)
                    end
                end)
            end
        end
        local d = ctx.data.b1Judy
        local slot = d and tonumber(d.slot) or -1
        if stateSys and slot >= 17 and slot <= 127 and (ctx.data.preexistingSlot or -1) < 0 then
            pcall(function() stateSys:ResetSlotCustomFacts(slot) end)
        end
        ctx.data.jVeh = nil
    end

    local function abortJudy(ctx, helpers, message)
        cleanupJudy(ctx, helpers)
        return "abort", message .. " | " .. telemetryText(ctx.data.b1Judy)
    end

    register("probe_iconic_callables_judy", function(helpers, params)
        local name = "probe_iconic_callables_judy"
        local steps = {
            helpers.waitGameplayReadyStep("wait_ready", 3.0),
            {
                name = "wait_judy_state_restored",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not stateSys then return "abort", "Missing Edgerunners2079StateSystem" end
                    if not ctx.data.b1Judy then ctx.data.b1Judy = newTelemetry() end
                    if ctx.data.preexistingSlot == nil then
                        ctx.data.preexistingSlot = stateSys:GetSlotForRecord(TweakDBID.new(JUDY_RECORD))
                    end
                    if not stateSys:IsStateRestored() then return "wait" end
                    return "done", "Gameplay ready >=3s and state restore latch released"
                end
            },
            {
                name = "verify_judy_record_icon_name",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local rec = TweakDB:GetRecord(JUDY_RECORD)
                    if not rec then return "abort", "Missing TweakDB record " .. JUDY_RECORD end
                    local entityPath = entityPathText(rec)
                    local appearance = flatText(TweakDB:GetFlat(JUDY_RECORD .. ".appearanceName"))
                    local icon = flatText(TweakDB:GetFlat(JUDY_RECORD .. ".icon"))
                    local displayName = flatText(TweakDB:GetFlat(JUDY_RECORD .. ".displayName"))
                    local iconRec = TweakDB:GetRecord(JUDY_ICON)
                    local atlasPart = flatText(TweakDB:GetFlat(JUDY_ICON .. ".atlasPartName"))
                    ctx.data.b1Judy.entityPath = entityPath
                    ctx.data.b1Judy.appearanceFlat = appearance
                    ctx.data.b1Judy.iconFlat = icon
                    ctx.data.b1Judy.iconAtlasPart = atlasPart
                    ctx.data.b1Judy.displayName = displayName
                    if not string.find(string.lower(entityPath), "judy_van%.ent") and not string.find(string.lower(entityPath), "userdata:", 1, true) then
                        return "abort", "Judy entityTemplatePath mismatch: " .. entityPath
                    end
                    if appearance ~= JUDY_APPEARANCE then
                        return "abort", "Judy appearance flat mismatch: " .. appearance
                    end
                    if icon ~= JUDY_ICON_PART and icon:sub(-#JUDY_ICON_PART) ~= JUDY_ICON_PART then
                        return "abort", "Judy icon flat mismatch: " .. icon
                    end
                    if not iconRec or atlasPart == "" or atlasPart ~= JUDY_ICON_PART then
                        return "abort", "Judy summon icon record/atlasPartName invalid: " .. atlasPart
                    end
                    local hashMatch = string.find(displayName, "3895124024493387913", 1, true) ~= nil
                    if not hashMatch and not string.find(displayName, JUDY_LOCKEY, 1, true) then
                        return "abort", "Judy displayName LocKey mismatch: " .. displayName
                    end
                    local vs = Game.GetVehicleSystem()
                    if not vs then return "abort", "Missing VehicleSystem for Judy unlock" end
                    vs:EnablePlayerVehicle(JUDY_RECORD, true, false)
                    return "done", string.format("Judy record OK path=%s appearance=%s icon=%s atlas=%s displayName=%s",
                        entityPath, appearance, icon, atlasPart, displayName)
                end
            },
            {
                name = "stage_judy_open_road",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not garageSys or not uiSys or not Game.GetPlayer() then
                        return "abort", "Missing garage/UI/player for Judy road stage"
                    end
                    if uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
                    if not garageSys:PrepareShowcaseStage() then
                        return "abort", "PrepareShowcaseStage failed for Judy"
                    end
                    return "done", "Open-road Judy summon stage prepared"
                end
            },
            helpers.waitGameplayReadyStep("wait_judy_stage_3s", 3.0),
            {
                name = "summon_and_settle_judy",
                timeoutSec = 35.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local vs = Game.GetVehicleSystem()
                    if not garageSys or not vs then return abortJudy(ctx, helpers, "Missing garage/VehicleSystem") end
                    if not ctx.data.spawnRequested then
                        ctx.data.spawnRequested = true
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, TweakDBID.new(JUDY_RECORD), false)
                        return "wait"
                    end
                    local v = ctx.data.jVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and cand:GetRecordID().hash == TweakDBID.new(JUDY_RECORD).hash then
                            v = cand
                            ctx.data.jVeh = v
                        else
                            return "wait"
                        end
                    end
                    if not ctx.data.jSettleT then
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(10.0)
                        ctx.data.jSettleT = ctx.stepElapsed
                        return "wait"
                    end
                    v:ForceBrakesUntilStoppedOrFor(10.0)
                    local settleSec = ctx.stepElapsed - ctx.data.jSettleT
                    local vz = math.abs(v:GetLinearVelocity().z)
                    ctx.data.b1Judy.summonSettleSec = settleSec
                    ctx.data.b1Judy.verticalSpeed = vz
                    if settleSec < 3.0 or vz > 0.2 then return "wait" end
                    return "done", string.format("Judy attached and settled %.2fs verticalSpeed=%.3f | %s",
                        settleSec, vz, telemetryText(ctx.data.b1Judy))
                end
            },
            {
                name = "verify_judy_default_tune",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.jVeh
                    if not stateSys or not garageSys or not v or not v:IsAttached() then
                        return abortJudy(ctx, helpers, "Missing Judy/systems in default tune check")
                    end
                    local slot = stateSys:GetSlotForRecord(v:GetRecordID())
                    if slot < 17 or slot > 127 then
                        return abortJudy(ctx, helpers, "Judy default dynamic slot not allocated: " .. tostring(slot))
                    end
                    local ws = stateSys:GetSlotWheelSize(slot)
                    local rs = stateSys:GetSlotRimStyle(slot)
                    local sw = stateSys:GetSlotTireSidewall(slot)
                    local sp = stateSys:GetSlotSpinnerStyle(slot)
                    local rhF = stateSys:GetSlotRideHeightMm5(slot)
                    local rhR = stateSys:GetSlotRearRideHeightMm5(slot)
                    local camF = stateSys:GetSlotCamber(slot)
                    local camR = stateSys:GetSlotRearCamber(slot)
                    local unl = stateSys:GetSlotAxlesUnlinked(slot)
                    local stanceSel = stateSys:GetSlotStance(slot)
                    local factsMsg = string.format("ws=%d rs=%d sw=%d sp=%d rh=%d/%d cam=%d/%d unl=%s stanceSel=%d slot=%d",
                        ws, rs, sw, sp, rhF, rhR, camF, camR, tostring(unl), stanceSel, slot)
                    if ws ~= 1 or rs ~= 8 or sw ~= 1 or sp ~= 2 or rhF ~= -5 or rhR ~= -5 or camF ~= -30 or camR ~= -30 or unl ~= false then
                        return abortJudy(ctx, helpers, "Judy default tune facts mismatch: " .. factsMsg)
                    end
                    local missing = {}
                    for _, suffix in ipairs({ "fl", "fr", "bl", "br" }) do
                        for _, prefix in ipairs({ "cb2079_rim_8_std_", "cb2079_tsw_thin_std_", "cb2079_spinner_6_std_" }) do
                            local cn = prefix .. suffix
                            local comp = v:FindComponentByName(CName.new(cn))
                            if not comp or not comp:IsEnabled() then
                                table.insert(missing, cn)
                            end
                        end
                    end
                    if #missing > 0 then
                        if ctx.stepElapsed >= 6.0 and not ctx.data.defReappliedOnce then
                            ctx.data.defReappliedOnce = true
                            garageSys:ApplyWheelSizeForSlotToVehicle(v, slot)
                        end
                        if ctx.stepElapsed >= 14.0 then
                            return abortJudy(ctx, helpers, "Judy default runtime components not enabled: " .. table.concat(missing, ",") .. " | " .. factsMsg)
                        end
                        return "wait"
                    end
                    ctx.data.judyDefSummary = factsMsg
                    return "done", "Judy default tune facts + 12/12 live components PASS (" .. factsMsg .. ")"
                end
            },
            {
                name = "verify_judy_appearance_flags_and_mount",
                timeoutSec = 35.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local player = Game.GetPlayer()
                    local v = ctx.data.jVeh
                    local d = ctx.data.b1Judy
                    if not stateSys or not garageSys or not player or not v or not v:IsAttached() then
                        return abortJudy(ctx, helpers, "Missing Judy/system/player before flag checks")
                    end
                    if not ctx.data.flagsChecked then
                        local okAppearance, appearanceValue = pcall(function() return v:GetCurrentAppearanceName() end)
                        local actualAppearance = okAppearance and flatText(appearanceValue) or ""
                        d.actualAppearance = actualAppearance
                        if not okAppearance or actualAppearance ~= JUDY_APPEARANCE then
                            return abortJudy(ctx, helpers, "Summoned Judy appearance mismatch: " .. tostring(actualAppearance))
                        end
                        local ps = v:GetVehiclePS()
                        if not ps then return abortJudy(ctx, helpers, "Judy VehicleComponentPS missing") end
                        local questOk, questValue = pcall(function() return ps:IsMarkedAsQuest() end)
                        d.questCallOk = questOk
                        d.questMarked = questOk and questValue == true or false
                        d.nonModRec = stateSys:IsNonModdableSpecialVehicle(v:GetRecordID())
                        d.nonModObj = stateSys:IsNonModdableSpecialVehicleObject(v)
                        d.ecuElig = ps:Cb2079IsEcuEligible()
                        d.wrapperExempt = stateSys:IsVehicleRecordExempt(v:GetRecordID())
                        d.hoodRequired = stateSys:IsHoodRequiredForEcu()
                        d.hoodReady = garageSys:IsVehicleHoodReadyForEcu(v)
                        if d.questCallOk ~= true or d.nonModRec ~= false or d.nonModObj ~= false or d.ecuElig ~= true or d.wrapperExempt ~= false then
                            return abortJudy(ctx, helpers, "Judy moddability/exempt gate mismatch")
                        end
                        if not d.hoodRequired and not d.hoodReady then
                            return abortJudy(ctx, helpers, "Judy hood not ECU-ready with requireHood=false")
                        end
                        ctx.data.flagsChecked = true
                        return "wait", "Judy gates logged; quest flag does not disable player-owned ECU"
                    end
                    if not ctx.data.mountRequested then
                        ctx.data.mountRequested = true
                        garageSys:MountPlayerInVehicle(v)
                        return "wait"
                    end
                    if not ctx.data.unmountRequested then
                        if v:IsPlayerDriver() then
                            if not ctx.data.jMountT then
                                ctx.data.jMountT = ctx.stepElapsed
                                d.mounted = true
                                return "wait"
                            end
                            d.mountSettleSec = ctx.stepElapsed - ctx.data.jMountT
                            if d.mountSettleSec < 3.0 then return "wait" end
                        else
                            return "wait"
                        end
                        ctx.data.unmountRequested = true
                        garageSys:UnmountPlayerFromVehicle(v)
                        ctx.data.jUnmountT = ctx.stepElapsed
                        return "wait"
                    end
                    if player:GetMountedVehicle() ~= nil or (ctx.stepElapsed - ctx.data.jUnmountT) < 1.0 then
                        return "wait"
                    end
                    d.unmounted = true
                    return "done", "Judy appearance/gates/mount/unmount PASS | " .. telemetryText(d)
                end
            },
            {
                name = "open_and_verify_judy_hood_ecu",
                timeoutSec = 30.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local player = Game.GetPlayer()
                    local v = ctx.data.jVeh
                    local d = ctx.data.b1Judy
                    if not stateSys or not garageSys or not uiSys or not player or not v or not v:IsAttached() then
                        return abortJudy(ctx, helpers, "Missing Judy/system/player/UI before hood ECU")
                    end
                    if not ctx.data.ecuPosT then
                        local vp = v:GetWorldPosition()
                        local vr = v:GetWorldRight()
                        local vf = v:GetWorldForward()
                        local px = vp.x + vr.x * 2.0 + vf.x * 0.6
                        local py = vp.y + vr.y * 2.0 + vf.y * 0.6
                        local pz = vp.z + 0.15
                        local lookX = vp.x - px
                        local lookY = vp.y - py
                        local yawDeg = math.deg(math.atan2(-lookX, lookY))
                        Game.GetTeleportationFacility():Teleport(player, Vector4.new(px, py, pz, 1.0), EulerAngles.new(0.0, 0.0, yawDeg))
                        ctx.data.ecuPosT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.ecuPosT) < 3.0 then return "wait" end
                    local ps = v:GetVehiclePS()
                    local vc = v:GetVehicleComponent()
                    if not ps or not vc then return abortJudy(ctx, helpers, "Judy PS/VehicleComponent missing") end
                    d.ecuElig = ps:Cb2079IsEcuEligible()
                    if not d.ecuElig then return abortJudy(ctx, helpers, "Judy ECU eligibility lost") end
                    if not ctx.data.realActionChecked then
                        local action = vc:Cb2079FindRealHoodEcuAction()
                        d.realAction = action ~= nil
                        d.actionCaption = action and action:Cb2079GetChoiceCaption() or ""
                        if not action or d.actionCaption ~= "Open ECU Laptop" then
                            return abortJudy(ctx, helpers, "Real GetHoodActions ECU action missing/wrong")
                        end
                        d.hasLaptopComp = vc:Cb2079HasEcuLaptopComponent()
                        d.hoodDoorState = vc:Cb2079GetHoodDoorStateInt()
                        ctx.data.realActionChecked = true
                    end
                    if d.hoodDoorState ~= 1 then
                        if not ctx.data.hoodDispatchT then
                            d.hoodDispatchOk = vc:Cb2079DispatchRealHoodEvent(true)
                            ctx.data.hoodDispatchT = ctx.stepElapsed
                            return "wait"
                        end
                        d.hoodDoorState = vc:Cb2079GetHoodDoorStateInt()
                        if d.hoodDoorState ~= 1 and (ctx.stepElapsed - ctx.data.hoodDispatchT) >= 2.0 and not ctx.data.hoodRetried then
                            ctx.data.hoodRetried = true
                            d.hoodDispatchOk = vc:Cb2079DispatchRealHoodEvent(true)
                            ctx.data.hoodDispatchT = ctx.stepElapsed
                            return "wait"
                        end
                        if d.hoodDoorState ~= 1 then
                            if (ctx.stepElapsed - ctx.data.hoodDispatchT) < 3.0 then return "wait" end
                            return abortJudy(ctx, helpers, "Real Judy hood did not open")
                        end
                    end
                    if ctx.data.hoodDispatchT and (ctx.stepElapsed - ctx.data.hoodDispatchT) < 1.0 then
                        return "wait"
                    end
                    d.hoodDoorState = vc:Cb2079GetHoodDoorStateInt()
                    d.hoodReady = garageSys:IsVehicleHoodReadyForEcu(v)
                    if not d.hoodReady then return abortJudy(ctx, helpers, "Judy hood ECU readiness failed") end
                    if not ctx.data.modalOpenRequested then
                        ctx.data.modalOpenRequested = true
                        if not uiSys:OpenEcuLaptopForVehicle(v) then
                            return abortJudy(ctx, helpers, "OpenEcuLaptopForVehicle returned false for Judy")
                        end
                        return "wait"
                    end
                    local modalReady = uiSys:IsEcuLaptopOpen() and uiSys:HasActiveEcuController() and uiSys:IsEcuRootVisible()
                    if not modalReady then return "wait" end
                    if not ctx.data.modalReadyT then
                        ctx.data.modalReadyT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.modalReadyT) < 1.0 then return "wait" end
                    d.modalOpen = true
                    d.slot = stateSys:GetSlotForRecord(v:GetRecordID())
                    if d.slot < 17 or d.slot > 127 then
                        return abortJudy(ctx, helpers, "Judy did not allocate a dynamic ECU slot")
                    end
                    return "done", "Judy real hood action + hood + ECU modal + dynamic slot PASS | " .. telemetryText(d)
                end
            },
            helpers.requestScreenshotStep(name, "b1_judy_hood_ecu_open", { requireCapture = true }),
            helpers.requestKeyPulseStep("judy_ecu_esc", "ESC"),
            helpers.waitGameplayReadyStep("wait_judy_close_settle", 3.0),
            {
                name = "verify_judy_ecu_closed",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not uiSys or uiSys:IsEcuLaptopOpen() or uiSys:HasActiveEcuController() then
                        return abortJudy(ctx, helpers, "Physical ESC did not close Judy ECU")
                    end
                    ctx.data.b1Judy.modalOpen = false
                    return "done", "Judy ECU closed cleanly | " .. telemetryText(ctx.data.b1Judy)
                end
            },
            {
                name = "cleanup_judy_callable",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    cleanupJudy(ctx, helpers)
                    return "done", "Judy-only cleanup complete (" .. tostring(ctx.data.judyDefSummary or "noDefSummary") .. ") | " .. telemetryText(ctx.data.b1Judy)
                end
            }
        }
        for _, step in ipairs(steps) do
            if type(step) == "table" and type(step.fn) == "function" then
                local innerFn = step.fn
                local cap = tonumber(step.timeoutSec) or 20.0
                local stepLabel = tostring(step.name)
                step.fn = function(ctx, task)
                    local status, msg = innerFn(ctx, task)
                    if status == "abort" then
                        return abortJudy(ctx, helpers, tostring(msg or ("Abort in " .. stepLabel)))
                    end
                    if status == "wait" and ctx.stepElapsed >= math.max(1.0, cap - 1.5) then
                        return abortJudy(ctx, helpers, "Step near-timeout guard (" .. stepLabel .. ")")
                    end
                    return status, msg
                end
            end
        end
        return steps
    end)

    register("probe_iconic_callables_ozob", function(helpers, params)
        local name = "probe_iconic_callables_ozob"
        local OZ_RECORD = "Vehicle.cb2079_ozob_van_player"
        local OZ_APPEARANCE = "mahir_supron__basic_tap_tap"
        local OZ_ICON = "UIIcon.mahir_supron__basic_player_01"
        local OZ_ICON_PART = "mahir_supron__basic_player_01"
        local OZ_LOCKEY = "Edgerunners2079_Veh_OzobClownVan"
        local OZ_HASH_STR = "8274097942340986944"

        local function cleanupOz(ctx)
            if ctx.data.ozCleaned then return end
            ctx.data.ozCleaned = true
            local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
            local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
            if uiSys and uiSys:IsEcuLaptopOpen() then pcall(function() uiSys:CloseEcuLaptop() end) end
            local v = ctx.data.oVeh
            if v and garageSys then
                pcall(function()
                    if v:IsAttached() and v:IsPlayerDriver() then garageSys:UnmountPlayerFromVehicle(v) end
                end)
            end
            if ctx.data.oSpawnRequested then
                local vs = Game.GetVehicleSystem()
                if vs then pcall(function() vs:DespawnPlayerVehicle(GarageVehicleID.Resolve(OZ_RECORD)) end) end
                if v and exEntitySpawner and exEntitySpawner.Despawn then
                    pcall(function()
                        if v:IsAttached() and v:GetRecordID().hash == TweakDBID.new(OZ_RECORD).hash then
                            exEntitySpawner.Despawn(v)
                        end
                    end)
                end
            end
            ctx.data.oVeh = nil
        end

        local function abortOz(ctx, message)
            cleanupOz(ctx)
            return "abort", message .. " | " .. telemetryText(ctx.data.b1Oz)
        end

        local steps = {
            helpers.waitGameplayReadyStep("wait_oz_ready", 3.0),
            {
                name = "wait_ozob_state_restored",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not stateSys then return "abort", "Missing Edgerunners2079StateSystem" end
                    if not ctx.data.b1Oz then ctx.data.b1Oz = newTelemetry() end
                    if not stateSys:IsStateRestored() then return "wait" end
                    return "done", "Gameplay ready >=3s and state restore latch released for Ozob"
                end
            },
            {
                name = "verify_ozob_record_icon_name",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local rec = TweakDB:GetRecord(OZ_RECORD)
                    if not rec then return abortOz(ctx, "Missing TweakDB record " .. OZ_RECORD) end
                    local entityPath = entityPathText(rec, OZ_RECORD)
                    local appearance = flatText(TweakDB:GetFlat(OZ_RECORD .. ".appearanceName"))
                    local icon = flatText(TweakDB:GetFlat(OZ_RECORD .. ".icon"))
                    local displayName = flatText(TweakDB:GetFlat(OZ_RECORD .. ".displayName"))
                    local iconRec = TweakDB:GetRecord(OZ_ICON)
                    local atlasPart = flatText(TweakDB:GetFlat(OZ_ICON .. ".atlasPartName"))
                    local d = ctx.data.b1Oz
                    d.entityPath = entityPath
                    d.appearanceFlat = appearance
                    d.iconFlat = icon
                    d.iconAtlasPart = atlasPart
                    d.displayName = displayName
                    if not string.find(string.lower(entityPath), "mahir_supron_01__basic_01%.ent") and not string.find(string.lower(entityPath), "userdata:", 1, true) then
                        return abortOz(ctx, "Ozob entityTemplatePath mismatch: " .. entityPath)
                    end
                    if appearance ~= OZ_APPEARANCE then
                        return abortOz(ctx, "Ozob appearance flat mismatch: " .. appearance)
                    end
                    if icon ~= OZ_ICON_PART and icon:sub(-#OZ_ICON_PART) ~= OZ_ICON_PART then
                        return abortOz(ctx, "Ozob icon flat mismatch: " .. icon)
                    end
                    if not iconRec or atlasPart ~= OZ_ICON_PART then
                        return abortOz(ctx, "Ozob summon icon record/atlasPartName invalid: " .. atlasPart)
                    end
                    local hashMatch = string.find(displayName, OZ_HASH_STR, 1, true) ~= nil
                    if not hashMatch and not string.find(displayName, OZ_LOCKEY, 1, true) then
                        return abortOz(ctx, "Ozob displayName LocKey mismatch: " .. displayName)
                    end
                    local vs = Game.GetVehicleSystem()
                    if not vs then return abortOz(ctx, "Missing VehicleSystem for Ozob unlock") end
                    vs:EnablePlayerVehicle(OZ_RECORD, true, false)
                    return "done", string.format("Ozob record OK appearance=%s icon=%s atlas=%s displayName=%s", appearance, icon, atlasPart, displayName)
                end
            },
            {
                name = "stage_ozob_open_road",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not garageSys or not uiSys or not Game.GetPlayer() then
                        return abortOz(ctx, "Missing garage/UI/player for Ozob road stage")
                    end
                    if uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
                    if not garageSys:PrepareShowcaseStage() then
                        return abortOz(ctx, "PrepareShowcaseStage failed for Ozob")
                    end
                    return "done", "Open-road Ozob summon stage prepared"
                end
            },
            helpers.waitGameplayReadyStep("wait_ozob_stage_3s", 3.0),
            {
                name = "summon_and_settle_ozob",
                timeoutSec = 35.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local vs = Game.GetVehicleSystem()
                    if not garageSys or not vs then return abortOz(ctx, "Missing garage/VehicleSystem for Ozob") end
                    if not ctx.data.oSpawnRequested then
                        ctx.data.oSpawnRequested = true
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, TweakDBID.new(OZ_RECORD), false)
                        return "wait"
                    end
                    local v = ctx.data.oVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and cand:GetRecordID().hash == TweakDBID.new(OZ_RECORD).hash then
                            v = cand
                            ctx.data.oVeh = v
                        else
                            return "wait"
                        end
                    end
                    if not ctx.data.oSettleT then
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(10.0)
                        ctx.data.oSettleT = ctx.stepElapsed
                        return "wait"
                    end
                    v:ForceBrakesUntilStoppedOrFor(10.0)
                    local settleSec = ctx.stepElapsed - ctx.data.oSettleT
                    local vz = math.abs(v:GetLinearVelocity().z)
                    ctx.data.b1Oz.summonSettleSec = settleSec
                    ctx.data.b1Oz.verticalSpeed = vz
                    if settleSec < 3.0 or vz > 0.2 then return "wait" end
                    return "done", string.format("Ozob attached and settled %.2fs verticalSpeed=%.3f", settleSec, vz)
                end
            },
            {
                name = "verify_ozob_default_tune",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.oVeh
                    if not stateSys or not garageSys or not v or not v:IsAttached() then
                        return abortOz(ctx, "Missing Ozob/systems in default tune check")
                    end
                    local slot = stateSys:GetSlotForRecord(v:GetRecordID())
                    if slot < 17 or slot > 127 then
                        return abortOz(ctx, "Ozob default dynamic slot not allocated: " .. tostring(slot))
                    end
                    local ws = stateSys:GetSlotWheelSize(slot)
                    local rws = stateSys:GetSlotRearWheelSize(slot)
                    local rs = stateSys:GetSlotRimStyle(slot)
                    local rrs = stateSys:GetSlotRearRimStyle(slot)
                    local sw = stateSys:GetSlotTireSidewall(slot)
                    local rsw = stateSys:GetSlotRearTireSidewall(slot)
                    local rhF = stateSys:GetSlotRideHeightMm5(slot)
                    local rhR = stateSys:GetSlotRearRideHeightMm5(slot)
                    local unl = stateSys:GetSlotAxlesUnlinked(slot)
                    local factsMsg = string.format("ws=%d/%d rs=%d/%d sw=%d/%d rh=%d/%d unl=%s slot=%d",
                        ws, rws, rs, rrs, sw, rsw, rhF, rhR, tostring(unl), slot)
                    if ws ~= 1 or rws ~= 1 or rs ~= 2 or rrs ~= 2 or sw ~= 3 or rsw ~= 3 or rhF ~= 20 or rhR ~= 20 or unl ~= false then
                        return abortOz(ctx, "Ozob default tune facts mismatch: " .. factsMsg)
                    end
                    local missing = {}
                    for _, suffix in ipairs({ "fl", "fr", "bl", "br" }) do
                        for _, prefix in ipairs({ "cb2079_rim_2_std_", "cb2079_tsw_knob_std_" }) do
                            local cn = prefix .. suffix
                            local comp = v:FindComponentByName(CName.new(cn))
                            if not comp or not comp:IsEnabled() then
                                table.insert(missing, cn)
                            end
                        end
                    end
                    if #missing > 0 then
                        if ctx.stepElapsed >= 6.0 and not ctx.data.ozDefReappliedOnce then
                            ctx.data.ozDefReappliedOnce = true
                            garageSys:ApplyWheelSizeForSlotToVehicle(v, slot)
                        end
                        if ctx.stepElapsed >= 14.0 then
                            return abortOz(ctx, "Ozob default runtime components not enabled: " .. table.concat(missing, ",") .. " | " .. factsMsg)
                        end
                        return "wait"
                    end
                    ctx.data.ozDefSummary = factsMsg
                    return "done", "Ozob default tune facts + 8/8 live rim/tire components PASS (" .. factsMsg .. ")"
                end
            },
            {
                name = "verify_ozob_appearance_flags_and_mount",
                timeoutSec = 35.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local player = Game.GetPlayer()
                    local v = ctx.data.oVeh
                    local d = ctx.data.b1Oz
                    if not stateSys or not garageSys or not player or not v or not v:IsAttached() then
                        return abortOz(ctx, "Missing Ozob/system/player before flag checks")
                    end
                    if not ctx.data.oFlagsChecked then
                        local okAppearance, appearanceValue = pcall(function() return v:GetCurrentAppearanceName() end)
                        local actualAppearance = okAppearance and flatText(appearanceValue) or ""
                        d.actualAppearance = actualAppearance
                        if not okAppearance or actualAppearance ~= OZ_APPEARANCE then
                            return abortOz(ctx, "Summoned Ozob appearance mismatch: " .. tostring(actualAppearance))
                        end
                        local ps = v:GetVehiclePS()
                        if not ps then return abortOz(ctx, "Ozob VehicleComponentPS missing") end
                        local questOk, questValue = pcall(function() return ps:IsMarkedAsQuest() end)
                        d.questCallOk = questOk
                        d.questMarked = questOk and questValue == true or false
                        d.nonModRec = stateSys:IsNonModdableSpecialVehicle(v:GetRecordID())
                        d.nonModObj = stateSys:IsNonModdableSpecialVehicleObject(v)
                        d.ecuElig = ps:Cb2079IsEcuEligible()
                        d.wrapperExempt = stateSys:IsVehicleRecordExempt(v:GetRecordID())
                        d.hoodRequired = stateSys:IsHoodRequiredForEcu()
                        d.hoodReady = garageSys:IsVehicleHoodReadyForEcu(v)
                        if d.questCallOk ~= true or d.nonModRec ~= false or d.nonModObj ~= false or d.ecuElig ~= true or d.wrapperExempt ~= false then
                            return abortOz(ctx, "Ozob moddability/exempt gate mismatch")
                        end
                        if not d.hoodRequired and not d.hoodReady then
                            return abortOz(ctx, "Ozob hood not ECU-ready with requireHood=false")
                        end
                        ctx.data.oFlagsChecked = true
                        return "wait"
                    end
                    if not ctx.data.oMountRequested then
                        ctx.data.oMountRequested = true
                        garageSys:MountPlayerInVehicle(v)
                        return "wait"
                    end
                    if not ctx.data.oUnmountRequested then
                        if v:IsPlayerDriver() then
                            if not ctx.data.oMountT then
                                ctx.data.oMountT = ctx.stepElapsed
                                d.mounted = true
                                return "wait"
                            end
                            d.mountSettleSec = ctx.stepElapsed - ctx.data.oMountT
                            if d.mountSettleSec < 3.0 then return "wait" end
                        else
                            return "wait"
                        end
                        ctx.data.oUnmountRequested = true
                        garageSys:UnmountPlayerFromVehicle(v)
                        ctx.data.oUnmountT = ctx.stepElapsed
                        return "wait"
                    end
                    if player:GetMountedVehicle() ~= nil or (ctx.stepElapsed - ctx.data.oUnmountT) < 1.0 then
                        return "wait"
                    end
                    d.unmounted = true
                    return "done", "Ozob appearance/gates/mount/unmount PASS | " .. telemetryText(d)
                end
            },
            {
                name = "frame_ozob_lift_for_shot",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local v = ctx.data.oVeh
                    if not pl or not v or not v:IsAttached() then return abortOz(ctx, "Missing player/Ozob for lift framing") end
                    if not ctx.data.ozFrameT then
                        local vp = v:GetWorldPosition()
                        local vr = v:GetWorldRight()
                        local vf = v:GetWorldForward()
                        local px = vp.x + vr.x * 5.0 + vf.x * 1.2
                        local py = vp.y + vr.y * 5.0 + vf.y * 1.2
                        local pz = vp.z + 0.35
                        local yawDeg = math.deg(math.atan2(-(vp.x - px), vp.y - py))
                        Game.GetTeleportationFacility():Teleport(pl, Vector4.new(px, py, pz, 1.0), EulerAngles.new(0.0, 0.0, yawDeg))
                        ctx.data.ozFrameT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.ozFrameT) < 3.0 then return "wait" end
                    return "done", "Player positioned 5m off Ozob side and settled >=3s for lift/rim/tire shot"
                end
            },
            helpers.requestScreenshotStep(name, "b1_ozob_lift_wheels", { requireCapture = true }),
            {
                name = "open_and_verify_ozob_hood_ecu",
                timeoutSec = 30.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local player = Game.GetPlayer()
                    local v = ctx.data.oVeh
                    local d = ctx.data.b1Oz
                    if not stateSys or not garageSys or not uiSys or not player or not v or not v:IsAttached() then
                        return abortOz(ctx, "Missing Ozob/system/player/UI before hood ECU")
                    end
                    if not ctx.data.oEcuPosT then
                        local vp = v:GetWorldPosition()
                        local vr = v:GetWorldRight()
                        local vf = v:GetWorldForward()
                        local px = vp.x + vr.x * 2.0 + vf.x * 0.6
                        local py = vp.y + vr.y * 2.0 + vf.y * 0.6
                        local pz = vp.z + 0.15
                        local lookX = vp.x - px
                        local lookY = vp.y - py
                        local yawDeg = math.deg(math.atan2(-lookX, lookY))
                        Game.GetTeleportationFacility():Teleport(player, Vector4.new(px, py, pz, 1.0), EulerAngles.new(0.0, 0.0, yawDeg))
                        ctx.data.oEcuPosT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.oEcuPosT) < 3.0 then return "wait" end
                    local ps = v:GetVehiclePS()
                    local vc = v:GetVehicleComponent()
                    if not ps or not vc then return abortOz(ctx, "Ozob PS/VehicleComponent missing") end
                    d.ecuElig = ps:Cb2079IsEcuEligible()
                    if not d.ecuElig then return abortOz(ctx, "Ozob ECU eligibility lost") end
                    if not ctx.data.oRealActionChecked then
                        local action = vc:Cb2079FindRealHoodEcuAction()
                        d.realAction = action ~= nil
                        d.actionCaption = action and action:Cb2079GetChoiceCaption() or ""
                        if not action or d.actionCaption ~= "Open ECU Laptop" then
                            return abortOz(ctx, "Real GetHoodActions ECU action missing/wrong on Ozob")
                        end
                        d.hasLaptopComp = vc:Cb2079HasEcuLaptopComponent()
                        d.hoodDoorState = vc:Cb2079GetHoodDoorStateInt()
                        ctx.data.oRealActionChecked = true
                    end
                    if d.hoodDoorState ~= 1 then
                        if not ctx.data.oHoodDispatchT then
                            d.hoodDispatchOk = vc:Cb2079DispatchRealHoodEvent(true)
                            ctx.data.oHoodDispatchT = ctx.stepElapsed
                            return "wait"
                        end
                        d.hoodDoorState = vc:Cb2079GetHoodDoorStateInt()
                        if d.hoodDoorState ~= 1 and (ctx.stepElapsed - ctx.data.oHoodDispatchT) >= 2.0 and not ctx.data.oHoodRetried then
                            ctx.data.oHoodRetried = true
                            d.hoodDispatchOk = vc:Cb2079DispatchRealHoodEvent(true)
                            ctx.data.oHoodDispatchT = ctx.stepElapsed
                            return "wait"
                        end
                        if d.hoodDoorState ~= 1 then
                            if (ctx.stepElapsed - ctx.data.oHoodDispatchT) < 3.0 then return "wait" end
                            return abortOz(ctx, "Real Ozob hood did not open")
                        end
                    end
                    if ctx.data.oHoodDispatchT and (ctx.stepElapsed - ctx.data.oHoodDispatchT) < 1.0 then
                        return "wait"
                    end
                    d.hoodDoorState = vc:Cb2079GetHoodDoorStateInt()
                    d.hoodReady = garageSys:IsVehicleHoodReadyForEcu(v)
                    if not d.hoodReady then return abortOz(ctx, "Ozob hood ECU readiness failed") end
                    if not ctx.data.oModalOpenRequested then
                        ctx.data.oModalOpenRequested = true
                        if not uiSys:OpenEcuLaptopForVehicle(v) then
                            return abortOz(ctx, "OpenEcuLaptopForVehicle returned false for Ozob")
                        end
                        return "wait"
                    end
                    local modalReady = uiSys:IsEcuLaptopOpen() and uiSys:HasActiveEcuController() and uiSys:IsEcuRootVisible()
                    if not modalReady then return "wait" end
                    if not ctx.data.oModalReadyT then
                        ctx.data.oModalReadyT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.oModalReadyT) < 1.0 then return "wait" end
                    d.modalOpen = true
                    d.slot = stateSys:GetSlotForRecord(v:GetRecordID())
                    if d.slot < 17 or d.slot > 127 then
                        return abortOz(ctx, "Ozob did not allocate a dynamic ECU slot")
                    end
                    return "done", "Ozob real hood action + hood + ECU modal + dynamic slot PASS | " .. telemetryText(d)
                end
            },
            helpers.requestScreenshotStep(name, "b1_ozob_hood_ecu_open", { requireCapture = true }),
            helpers.requestKeyPulseStep("ozob_ecu_esc", "ESC"),
            helpers.waitGameplayReadyStep("wait_ozob_close_settle", 3.0),
            {
                name = "verify_ozob_ecu_closed",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not uiSys or uiSys:IsEcuLaptopOpen() or uiSys:HasActiveEcuController() then
                        return abortOz(ctx, "Physical ESC did not close Ozob ECU")
                    end
                    ctx.data.b1Oz.modalOpen = false
                    return "done", "Ozob ECU closed cleanly | " .. telemetryText(ctx.data.b1Oz)
                end
            },
            {
                name = "cleanup_ozob_callable",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    cleanupOz(ctx)
                    return "done", "Ozob-only cleanup complete (" .. tostring(ctx.data.ozDefSummary or "noDefSummary") .. ") | " .. telemetryText(ctx.data.b1Oz)
                end
            }
        }
        for _, step in ipairs(steps) do
            if type(step) == "table" and type(step.fn) == "function" then
                local innerFn = step.fn
                local cap = tonumber(step.timeoutSec) or 20.0
                local stepLabel = tostring(step.name)
                step.fn = function(ctx, task)
                    local status, msg = innerFn(ctx, task)
                    if status == "abort" then
                        return abortOz(ctx, tostring(msg or ("Abort in " .. stepLabel)))
                    end
                    if status == "wait" and ctx.stepElapsed >= math.max(1.0, cap - 1.5) then
                        return abortOz(ctx, "Step near-timeout guard (" .. stepLabel .. ")")
                    end
                    return status, msg
                end
            end
        end
        return steps
    end)
end
