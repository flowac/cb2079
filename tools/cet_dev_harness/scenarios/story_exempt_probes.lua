-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (story_exempt_probes)
-- Story-owned vehicle exempt-split, real ECU entry, dynamic slots, and special-vehicle negative controls.

return function(register, shared)
    local JOHNNY_RECORD = "Vehicle.v_sport2_porsche_911turbo_player"
    local STORY = {
        { key = "johnny911", record = JOHNNY_RECORD, bike = false },
        { key = "johnny911cabrio", record = "Vehicle.v_sport2_porsche_911turbo_cabrio_player", bike = false },
        { key = "delamaincortes", record = "Vehicle.v_standard2_villefort_cortes_delamain_player", bike = false },
        { key = "scorpionapollo", record = "Vehicle.v_sportbike3_brennan_apollo_nomad_player", bike = true },
        { key = "jackiearch", record = "Vehicle.v_sportbike2_arch_jackie_player", bike = true },
        { key = "jackiearchtuned", record = "Vehicle.v_sportbike2_arch_jackie_tuned_player", bike = true }
    }
    local SPECIAL = {
        { key = "basilisk", record = "Vehicle.v_militech_basilisk" },
        { key = "delamaintaxi", record = "Vehicle.v_delamain_taxi" }
    }
    local QUEST_CONTROL_RECORD = "Vehicle.v_standard25_thorton_colby_pickup_nomad_quest"

    local function hashEq(recordId, recordName)
        if recordId == nil then return false end
        local ok, eq = pcall(function()
            local a = recordId.hash
            local b = TweakDBID.new(recordName).hash
            return a ~= nil and b ~= nil and tostring(a) == tostring(b)
        end)
        return ok and eq == true
    end

    local function sameVehicle(a, b)
        if a == nil or b == nil then return false end
        local ok, eq = pcall(function() return a:GetEntityID().hash == b:GetEntityID().hash end)
        return ok and eq == true
    end

    local function rawFact(slot, suffix)
        return Game.GetQuestsSystem():GetFact(CName.new("cb2079_s" .. tostring(slot) .. "_" .. suffix))
    end

    local function cleanupActive(ctx, helpers)
        local d = ctx.data
        local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
        local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
        local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
        if uiSys then
            pcall(function()
                if uiSys:IsEcuLaptopOpen() or uiSys:HasActiveEcuController() then uiSys:CloseEcuLaptop() end
            end)
        end
        local a = d.active
        if a then
            local v = a.veh
            if v and garageSys then
                pcall(function()
                    if v:IsAttached() and v:IsPlayerDriver() then garageSys:UnmountPlayerFromVehicle(v) end
                end)
            end
            if v and a.doorOpened then
                pcall(function()
                    local vc = v:GetVehicleComponent()
                    if vc then
                        if a.trunkFallback then
                            vc:Cb2079DispatchRealTrunkEvent(false)
                        else
                            vc:Cb2079DispatchRealHoodEvent(false)
                        end
                    end
                end)
            end
            if a.kind == "story" then
                local vs = Game.GetVehicleSystem()
                if vs then pcall(function() vs:DespawnPlayerVehicle(GarageVehicleID.Resolve(a.record)) end) end
            end
            if v and exEntitySpawner and exEntitySpawner.Despawn then
                pcall(function()
                    if v:IsAttached() and hashEq(v:GetRecordID(), a.record) then exEntitySpawner.Despawn(v) end
                end)
            end
            d.active = nil
        end
        if garageSys then pcall(function() garageSys:ClearEcuTargetVehicle() end) end
        if stateSys then
            for rec, slot in pairs(d.allocatedSlots or {}) do
                if tonumber(slot) ~= nil and tonumber(slot) >= 17 then
                    pcall(function() stateSys:ResetSlotCustomFacts(tonumber(slot)) end)
                    d.allocatedSlots[rec] = nil
                end
            end
            if d.originalHoodRequired ~= nil then
                pcall(function() stateSys:SetHoodRequiredForEcu(d.originalHoodRequired) end)
            end
        end
    end

    local function abortProbe(ctx, helpers, message)
        cleanupActive(ctx, helpers)
        return "abort", tostring(message)
    end

    local function positionForEcu(v, trunkFallback)
        local player = Game.GetPlayer()
        local vp = v:GetWorldPosition()
        local vr = v:GetWorldRight()
        local vf = v:GetWorldForward()
        local dir = trunkFallback and -1.0 or 1.0
        local px = vp.x + vr.x * 2.0 + vf.x * (0.6 * dir)
        local py = vp.y + vr.y * 2.0 + vf.y * (0.6 * dir)
        local yawDeg = math.deg(math.atan2(-(vp.x - px), vp.y - py))
        Game.GetTeleportationFacility():Teleport(player, Vector4.new(px, py, vp.z + 0.15, 1.0), EulerAngles.new(0.0, 0.0, yawDeg))
    end

    local function storySpawnStep(spec, helpers)
        return {
            name = "summon_settle_" .. spec.key,
            timeoutSec = 45.0,
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local vs = Game.GetVehicleSystem()
                if not garageSys or not vs then return "abort", "Missing garage/VehicleSystem for " .. spec.record end
                local a = ctx.data.active
                if not a then
                    if not TweakDB:GetRecord(TweakDBID.new(spec.record)) then
                        return "abort", "Missing story TweakDB record " .. spec.record
                    end
                    a = { kind = "story", key = spec.key, record = spec.record, bike = spec.bike, spawnRequested = true }
                    ctx.data.active = a
                    vs:SpawnPlayerVehicle(spec.bike and gamedataVehicleType.Bike or gamedataVehicleType.Car, TweakDBID.new(spec.record), false)
                    return "wait"
                end
                local v = a.veh
                if not v or not v:IsAttached() then
                    local cand = garageSys:GetLastAttachedVehicle()
                    if cand and cand:IsAttached() and hashEq(cand:GetRecordID(), spec.record) then
                        v = cand
                        a.veh = v
                        a.settleT = ctx.stepElapsed
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(15.0)
                    end
                    return "wait"
                end
                v:ForceBrakesUntilStoppedOrFor(15.0)
                if (ctx.stepElapsed - (a.settleT or 0)) < 3.0 then return "wait" end
                local vz = math.abs(v:GetLinearVelocity().z)
                if vz > 0.25 then return "wait" end
                return "done", string.format("%s player-garage summon attached and settled >=3s (verticalSpeed=%.3f)", spec.record, vz)
            end
        }
    end

    local function storyGateStep(spec, helpers)
        return {
            name = "verify_exempt_split_" .. spec.key,
            timeoutSec = 15.0,
            fn = function(ctx, _)
                local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local a = ctx.data.active
                local v = a and a.veh or nil
                if not stateSys or not garageSys or not v or not v:IsAttached() then
                    return "abort", "Missing story vehicle/systems for " .. spec.record
                end
                local recId = v:GetRecordID()
                local ps = v:GetVehiclePS()
                if not ps then return "abort", "VehicleComponentPS missing for " .. spec.record end
                local questOk, questMarked = pcall(function() return ps:IsMarkedAsQuest() end)
                if not questOk then return "abort", "IsMarkedAsQuest call failed for " .. spec.record end
                local playerOwned = v:IsPlayerVehicle() or ps:GetIsPlayerVehicle()
                local nonModRec = stateSys:IsNonModdableSpecialVehicle(recId)
                local legacyWrapper = stateSys:IsVehicleRecordExempt(recId)
                local nonModObj = stateSys:IsNonModdableSpecialVehicleObject(v)
                local exemptObj = stateSys:IsExemptVehicleObject(v)
                local ecuEligible = ps:Cb2079IsEcuEligible()
                if not playerOwned then return "abort", "Summoned story instance is not genuinely player-owned: " .. spec.record end
                if nonModRec ~= false or legacyWrapper ~= false or nonModObj ~= false or exemptObj ~= true then
                    return "abort", string.format("Story exempt-split mismatch %s nonModRec=%s wrapper=%s nonModObj=%s exemptObj=%s",
                        spec.record, tostring(nonModRec), tostring(legacyWrapper), tostring(nonModObj), tostring(exemptObj))
                end
                if ecuEligible ~= (not spec.bike) then
                    return "abort", string.format("ECU eligibility mismatch %s bike=%s eligible=%s", spec.record, tostring(spec.bike), tostring(ecuEligible))
                end
                local slot = stateSys:GetOrAllocateSlotForRecord(recId, true)
                if slot < 17 then return "abort", "Story dynamic slot allocation failed for " .. spec.record .. ": " .. tostring(slot) end
                a.slot = slot
                if (ctx.data.preexistingSlots[spec.record] or -1) < 0 then ctx.data.allocatedSlots[spec.record] = slot end
                if not spec.bike then
                    garageSys:TrackPlayerVehicle(v)
                    if not garageSys:IsPlayerVehicleTracked(v) then
                        return "abort", "TrackPlayerVehicle rejected story car " .. spec.record
                    end
                end
                ctx.data.results[spec.key] = {
                    record = spec.record,
                    questMarked = questMarked == true,
                    playerOwned = playerOwned,
                    nonModRec = nonModRec,
                    legacyWrapper = legacyWrapper,
                    nonModObj = nonModObj,
                    exemptObj = exemptObj,
                    ecuEligible = ecuEligible,
                    slot = slot,
                    bike = spec.bike
                }
                if spec.record == JOHNNY_RECORD then
                    local stock = {
                        rideRaw = rawFact(slot, "rheight_mm10"),
                        rearRideRaw = rawFact(slot, "rrheight_mm10"),
                        camberRaw = rawFact(slot, "camber_deg"),
                        wheelSize = stateSys:GetSlotWheelSize(slot),
                        rimStyle = stateSys:GetSlotRimStyle(slot)
                    }
                    a.stock = stock
                    if stock.rideRaw ~= 0 or stock.rearRideRaw ~= 0 or stock.camberRaw ~= 0 or stock.wheelSize ~= 0 or stock.rimStyle ~= 0 then
                        return "abort", string.format("Johnny 911 slot %d was not stock before tuning: ride=%d rear=%d camber=%d ws=%d rim=%d",
                            slot, stock.rideRaw, stock.rearRideRaw, stock.camberRaw, stock.wheelSize, stock.rimStyle)
                    end
                end
                return "done", string.format("%s gates PASS questMarked=%s playerOwned=true slot=%d ecuEligible=%s",
                    spec.record, tostring(questMarked), slot, tostring(ecuEligible))
            end
        }
    end

    local function storyEcuStep(spec, helpers)
        return {
            name = "real_hood_trunk_ecu_" .. spec.key,
            timeoutSec = 50.0,
            fn = function(ctx, _)
                local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                local a = ctx.data.active
                local v = a and a.veh or nil
                if not stateSys or not garageSys or not uiSys or not v or not v:IsAttached() then
                    return "abort", "Missing story car/systems before ECU for " .. spec.record
                end
                local ps = v:GetVehiclePS()
                local vc = v:GetVehicleComponent()
                if not ps or not vc then return "abort", "Story car PS/VehicleComponent missing for " .. spec.record end
                if a.trunkFallback == nil then a.trunkFallback = vc:Cb2079IsTrunkFallbackCar() == true end
                if not a.ecuPhase then
                    positionForEcu(v, a.trunkFallback)
                    a.ecuPhase = "position"
                    a.phaseT = ctx.stepElapsed
                    return "wait"
                end
                local elapsed = ctx.stepElapsed - (a.phaseT or 0)
                if a.ecuPhase == "position" then
                    if elapsed < 3.0 then return "wait" end
                    local action = a.trunkFallback and vc:Cb2079FindRealTrunkEcuAction() or vc:Cb2079FindRealHoodEcuAction()
                    if not action or action:Cb2079GetChoiceCaption() ~= "Open ECU Laptop" then
                        return "abort", "Real hood/trunk ECU action missing for " .. spec.record
                    end
                    local dispatchOk = a.trunkFallback and vc:Cb2079DispatchRealTrunkEvent(true) or vc:Cb2079DispatchRealHoodEvent(true)
                    if not dispatchOk then return "abort", "Real door dispatch failed for " .. spec.record end
                    a.doorOpened = true
                    a.ecuPhase = "door"
                    a.phaseT = ctx.stepElapsed
                    return "wait"
                end
                if a.ecuPhase == "door" then
                    local doorState = a.trunkFallback and vc:Cb2079GetTrunkDoorStateInt() or vc:Cb2079GetHoodDoorStateInt()
                    a.doorState = doorState
                    if doorState ~= 1 then
                        if elapsed >= 3.0 and not a.doorRetried then
                            a.doorRetried = true
                            local retryOk = a.trunkFallback and vc:Cb2079DispatchRealTrunkEvent(true) or vc:Cb2079DispatchRealHoodEvent(true)
                            if not retryOk then return "abort", "Real door retry dispatch failed for " .. spec.record end
                            a.phaseT = ctx.stepElapsed
                            return "wait"
                        end
                        if elapsed < 6.0 then return "wait" end
                        return "abort", "Real hood/trunk did not reach open door state 1 for " .. spec.record .. ": " .. tostring(doorState)
                    end
                    if elapsed < 3.0 then return "wait" end
                    if not garageSys:IsVehicleHoodReadyForEcu(v) then
                        return "abort", "Story car not ECU-ready after real door open for " .. spec.record
                    end
                    if not uiSys:OpenEcuLaptopForVehicle(v) then
                        return "abort", "OpenEcuLaptopForVehicle returned false for " .. spec.record
                    end
                    a.ecuPhase = "modal"
                    a.phaseT = ctx.stepElapsed
                    return "wait"
                end
                if a.ecuPhase == "modal" then
                    local modalReady = uiSys:IsEcuLaptopOpen() and uiSys:HasActiveEcuController() and uiSys:IsEcuRootVisible()
                    if not modalReady then return "wait" end
                    if elapsed < 1.0 then return "wait" end
                    local boundVeh = uiSys:GetEcuLaptopVehicle()
                    if not sameVehicle(boundVeh, v) then return "abort", "ECU target vehicle binding mismatch for " .. spec.record end
                    if stateSys:GetSlotForRecord(v:GetRecordID()) ~= a.slot then
                        return "abort", "ECU dynamic slot changed for " .. spec.record
                    end
                    if spec.record ~= JOHNNY_RECORD then
                        ctx.data.results[spec.key].doorState = a.doorState
                        ctx.data.results[spec.key].trunkFallback = a.trunkFallback
                        ctx.data.results[spec.key].modalOpen = true
                        return "done", string.format("%s real %s state=1 + ECU modal/root/target PASS slot=%d",
                            spec.record, a.trunkFallback and "trunk" or "hood", a.slot)
                    end
                    local rig = v:FindComponentByName(CName.new("deformation_rig"))
                    if not rig then return "abort", "Johnny 911 deformation_rig missing before ride-height tune" end
                    a.rigZ0 = rig:GetLocalPosition().z
                    if not garageSys:SetSlotRideHeightMm5(a.slot, 10) then
                        return "abort", "SetSlotRideHeightMm5 failed for Johnny 911"
                    end
                    a.ecuPhase = "tune"
                    a.phaseT = ctx.stepElapsed
                    return "wait"
                end
                if a.ecuPhase == "tune" then
                    if elapsed < 3.0 then return "wait" end
                    local rideRaw = rawFact(a.slot, "rheight_mm10")
                    local rearRideRaw = rawFact(a.slot, "rrheight_mm10")
                    local rideGetter = stateSys:GetSlotRideHeightMm5(a.slot)
                    local rearGetter = stateSys:GetSlotRearRideHeightMm5(a.slot)
                    if rideRaw ~= 36 or rearRideRaw ~= 36 or rideGetter ~= 10 or rearGetter ~= 10 then
                        return "abort", string.format("Johnny 911 tune facts mismatch slot=%d raw=%d/%d getter=%d/%d",
                            a.slot, rideRaw, rearRideRaw, rideGetter, rearGetter)
                    end
                    local rig = v:FindComponentByName(CName.new("deformation_rig"))
                    if not rig then return "abort", "Johnny 911 deformation_rig missing after ride-height tune" end
                    local rigZ1 = rig:GetLocalPosition().z
                    local rigDelta = rigZ1 - (a.rigZ0 or 0.0)
                    if rigDelta < 0.04 then
                        return "abort", string.format("Johnny 911 runtime ride-height delta too small: before=%.4f after=%.4f delta=%.4f",
                            a.rigZ0 or 0.0, rigZ1, rigDelta)
                    end
                    garageSys:TrackPlayerVehicle(v)
                    if not garageSys:IsPlayerVehicleTracked(v) or not sameVehicle(garageSys:ResolveLiveVehicleForSlot(a.slot), v) then
                        return "abort", "Johnny 911 garage tracking/live-slot resolution failed after tune"
                    end
                    if not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() or not uiSys:IsEcuRootVisible() then
                        return "abort", "Johnny 911 ECU modal did not stay live across tune"
                    end
                    local r = ctx.data.results[spec.key]
                    r.doorState = a.doorState
                    r.trunkFallback = a.trunkFallback
                    r.modalOpen = true
                    r.tune = { slot = a.slot, beforeRaw = a.stock.rideRaw, afterRaw = rideRaw, rearAfterRaw = rearRideRaw,
                        rideSteps = rideGetter, rearRideSteps = rearGetter, rigZ0 = a.rigZ0, rigZ1 = rigZ1, rigDelta = rigDelta,
                        tracked = true }
                    return "done", string.format("Johnny 911 stock->tuned PASS slot=%d rawRide=%d->%d rear=%d rigDelta=%.4f tracked=true",
                        a.slot, a.stock.rideRaw, rideRaw, rearRideRaw, rigDelta)
                end
                return "abort", "Unknown ECU phase for " .. spec.record .. ": " .. tostring(a.ecuPhase)
            end
        }
    end

    local function storyCleanupStep(spec, helpers)
        return {
            name = "close_cleanup_" .. spec.key,
            timeoutSec = 15.0,
            fn = function(ctx, _)
                local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                local a = ctx.data.active
                local v = a and a.veh or nil
                if not a then return "abort", "Missing active story cleanup state for " .. spec.record end
                if not a.cleanupStarted then
                    a.cleanupStarted = true
                    a.cleanupT = ctx.stepElapsed
                    if uiSys and (uiSys:IsEcuLaptopOpen() or uiSys:HasActiveEcuController()) then uiSys:CloseEcuLaptop() end
                    if v and a.doorOpened then
                        local vc = v:GetVehicleComponent()
                        if vc then
                            if a.trunkFallback then vc:Cb2079DispatchRealTrunkEvent(false) else vc:Cb2079DispatchRealHoodEvent(false) end
                        end
                    end
                    return "wait"
                end
                if (ctx.stepElapsed - (a.cleanupT or 0)) < 3.0 then return "wait" end
                if uiSys and (uiSys:IsEcuLaptopOpen() or uiSys:HasActiveEcuController()) then
                    return "abort", "ECU laptop did not close for " .. spec.record
                end
                if v and a.doorOpened then
                    local vc = v:GetVehicleComponent()
                    local doorState = vc and (a.trunkFallback and vc:Cb2079GetTrunkDoorStateInt() or vc:Cb2079GetHoodDoorStateInt()) or -1
                    if doorState == 1 then return "abort", "Real hood/trunk did not close for " .. spec.record end
                end
                cleanupActive(ctx, helpers)
                return "done", spec.record .. " ECU/door closed where applicable, vehicle despawned, new-slot tune facts reset"
            end
        }
    end

    local function specialSpawnStep(spec, helpers)
        return {
            name = "spawn_settle_negative_" .. spec.key,
            timeoutSec = 40.0,
            fn = function(ctx, _)
                local player = Game.GetPlayer()
                if not player or not exEntitySpawner or not exEntitySpawner.SpawnRecord then
                    return "abort", "Missing player/exEntitySpawner for " .. spec.record
                end
                local a = ctx.data.active
                if not a then
                    if not TweakDB:GetRecord(TweakDBID.new(spec.record)) then
                        if spec.key == "questordinary" then
                            ctx.data.results.questordinary = { record = spec.record, tested = false, questMarked = false,
                                note = "Quest-control record unavailable on Patch 2.51; optional ECU-open quest assertion skipped" }
                            return "done", "Optional quest-control record unavailable; skip reported without weakening required story/special assertions"
                        end
                        return "abort", "Missing negative-control record " .. spec.record
                    end
                    local pp = player:GetWorldPosition()
                    local pf = player:GetWorldForward()
                    local xf = WorldTransform.new()
                    WorldTransform.SetPosition(xf, Vector4.new(pp.x + pf.x * 8.0, pp.y + pf.y * 8.0, pp.z + 0.15, 1.0))
                    WorldTransform.SetOrientation(xf, player:GetWorldOrientation())
                    local okSpawn, eid = pcall(function() return exEntitySpawner.SpawnRecord(spec.record, xf) end)
                    if not okSpawn or not eid then return "abort", "exEntitySpawner failed for " .. spec.record end
                    ctx.data.active = { kind = "special", key = spec.key, record = spec.record, eid = eid }
                    return "wait"
                end
                local v = a.veh
                if not v or not v:IsAttached() then
                    v = Game.FindEntityByID(a.eid)
                    if v and v:IsAttached() then
                        a.veh = v
                        a.settleT = ctx.stepElapsed
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(15.0)
                    end
                    return "wait"
                end
                if (ctx.stepElapsed - (a.settleT or 0)) < 3.0 then return "wait" end
                return "done", spec.record .. " non-player negative control attached and settled >=3s"
            end
        }
    end

    local function specialGateStep(spec, helpers)
        return {
            name = "verify_negative_" .. spec.key,
            timeoutSec = 15.0,
            fn = function(ctx, _)
                local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                local a = ctx.data.active
                local v = a and a.veh or nil
                if not stateSys or not garageSys or not uiSys or not v or not v:IsAttached() then
                    return "abort", "Missing negative-control vehicle/systems for " .. spec.record
                end
                local recId = v:GetRecordID()
                local ps = v:GetVehiclePS()
                if not ps then return "abort", "Negative-control VehicleComponentPS missing for " .. spec.record end
                local nonModRec = stateSys:IsNonModdableSpecialVehicle(recId)
                local legacyWrapper = stateSys:IsVehicleRecordExempt(recId)
                local nonModObj = stateSys:IsNonModdableSpecialVehicleObject(v)
                local exemptObj = stateSys:IsExemptVehicleObject(v)
                local ecuEligible = ps:Cb2079IsEcuEligible()
                local slotTrue = stateSys:GetOrAllocateSlotForRecord(recId, true)
                local slotFalse = stateSys:GetOrAllocateSlotForRecord(recId, false)
                garageSys:TrackPlayerVehicle(v)
                local tracked = garageSys:IsPlayerVehicleTracked(v)
                if not nonModRec or not legacyWrapper or not nonModObj or not exemptObj or ecuEligible or slotTrue ~= -1 or slotFalse ~= -1 or tracked then
                    return "abort", string.format("Special gate mismatch %s rec=%s wrapper=%s obj=%s exempt=%s ecu=%s slots=%d/%d tracked=%s",
                        spec.record, tostring(nonModRec), tostring(legacyWrapper), tostring(nonModObj), tostring(exemptObj),
                        tostring(ecuEligible), slotTrue, slotFalse, tostring(tracked))
                end
                local opened = uiSys:OpenEcuLaptopForVehicle(v)
                if opened or uiSys:IsEcuLaptopOpen() then return "abort", "Special vehicle opened ECU laptop: " .. spec.record end
                ctx.data.results[spec.key] = { record = spec.record, nonModRec = nonModRec, legacyWrapper = legacyWrapper,
                    nonModObj = nonModObj, exemptObj = exemptObj, ecuEligible = ecuEligible, slotTrue = slotTrue,
                    slotFalse = slotFalse, tracked = tracked, openReturned = opened }
                cleanupActive(ctx, helpers)
                return "done", spec.record .. " special record/object/ECU/slot/tracking/OpenEcuLaptop negative controls PASS"
            end
        }
    end

    register("probe_story_car_exempt_split", function(helpers, params)
        local name = "probe_story_car_exempt_split"
        local steps = {
            helpers.waitGameplayReadyStep("story_exempt_wait_ready", 3.0),
            {
                name = "story_exempt_state_and_record_gates",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local vs = Game.GetVehicleSystem()
                    if not stateSys or not garageSys or not uiSys or not vs then return "abort", "Missing story-exempt systems" end
                    if not stateSys:IsStateRestored() then return "wait" end
                    ctx.data.results = {}
                    ctx.data.preexistingSlots = {}
                    ctx.data.allocatedSlots = {}
                    ctx.data.originalHoodRequired = stateSys:IsHoodRequiredForEcu()
                    stateSys:SetHoodRequiredForEcu(false)
                    if uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
                    for _, spec in ipairs(STORY) do
                        local recId = TweakDBID.new(spec.record)
                        if stateSys:IsNonModdableSpecialVehicle(recId) ~= false or stateSys:IsVehicleRecordExempt(recId) ~= false then
                            return "abort", "Record-level story exempt-split mismatch for " .. spec.record
                        end
                        ctx.data.preexistingSlots[spec.record] = stateSys:GetSlotForRecord(recId)
                        vs:EnablePlayerVehicle(spec.record, true, false)
                    end
                    for _, spec in ipairs(SPECIAL) do
                        local recId = TweakDBID.new(spec.record)
                        if not stateSys:IsNonModdableSpecialVehicle(recId) or not stateSys:IsVehicleRecordExempt(recId) then
                            return "abort", "Record-level special exempt mismatch for " .. spec.record
                        end
                    end
                    return "done", "Six story record gates and two special record gates verified; story garage unlocks enabled without revocation"
                end
            },
            {
                name = "story_exempt_prepare_open_road",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not garageSys or not garageSys:PrepareShowcaseStage() then return "abort", "PrepareShowcaseStage failed for story-exempt probe" end
                    return "done", "Open-road story/special spawn stage prepared"
                end
            },
            helpers.waitGameplayReadyStep("story_exempt_wait_stage_3s", 3.0)
        }
        for _, spec in ipairs(STORY) do
            table.insert(steps, storySpawnStep(spec, helpers))
            table.insert(steps, storyGateStep(spec, helpers))
            if not spec.bike then table.insert(steps, storyEcuStep(spec, helpers)) end
            table.insert(steps, storyCleanupStep(spec, helpers))
        end
        for _, spec in ipairs(SPECIAL) do
            table.insert(steps, specialSpawnStep(spec, helpers))
            table.insert(steps, specialGateStep(spec, helpers))
        end
        table.insert(steps, specialSpawnStep({ key = "questordinary", record = QUEST_CONTROL_RECORD }, helpers))
        table.insert(steps, {
            name = "verify_quest_marked_nonplayer_control",
            timeoutSec = 15.0,
            fn = function(ctx, _)
                local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                local a = ctx.data.active
                local v = a and a.veh or nil
                if not a and ctx.data.results.questordinary and ctx.data.results.questordinary.tested == false then
                    return "done", "Optional quest-control skip already recorded: " .. tostring(ctx.data.results.questordinary.note)
                end
                if not stateSys or not uiSys or not v or not v:IsAttached() then return "abort", "Missing quest-control vehicle/systems" end
                local ps = v:GetVehiclePS()
                if not ps then return "abort", "Quest-control VehicleComponentPS missing" end
                local recId = v:GetRecordID()
                local slotFalse = stateSys:GetOrAllocateSlotForRecord(recId, false)
                if slotFalse ~= -1 then return "abort", "Non-player quest control allocated a slot with isPlayerCar=false: " .. tostring(slotFalse) end
                local questOk, questMarked = pcall(function() return ps:IsMarkedAsQuest() end)
                if not questOk then return "abort", "Quest-control IsMarkedAsQuest call failed" end
                if questMarked then
                    if not stateSys:IsNonModdableSpecialVehicleObject(v) or ps:Cb2079IsEcuEligible() then
                        return "abort", "Quest-marked non-player car passed the moddability/ECU gate"
                    end
                    local opened = uiSys:OpenEcuLaptopForVehicle(v)
                    if opened or uiSys:IsEcuLaptopOpen() then return "abort", "Quest-marked non-player car opened ECU laptop" end
                    ctx.data.results.questordinary = { record = QUEST_CONTROL_RECORD, tested = true, questMarked = true,
                        slotFalse = slotFalse, openReturned = opened }
                    cleanupActive(ctx, helpers)
                    return "done", "Quest-marked non-player ordinary car slot=false and OpenEcuLaptopForVehicle=false PASS"
                end
                ctx.data.results.questordinary = { record = QUEST_CONTROL_RECORD, tested = false, questMarked = false,
                    slotFalse = slotFalse, note = "Spawned record was not quest-marked; ECU-open quest assertion skipped as permitted" }
                cleanupActive(ctx, helpers)
                return "done", "Non-player slot=false PASS; quest flag absent on quest-suffix record, ECU-open quest assertion skipped and reported"
            end
        })
        table.insert(steps, {
            name = "story_exempt_final_audit",
            timeoutSec = 10.0,
            fn = function(ctx, _)
                cleanupActive(ctx, helpers)
                local storyCount = 0
                for _, spec in ipairs(STORY) do if ctx.data.results[spec.key] then storyCount = storyCount + 1 end end
                if storyCount ~= 6 or not ctx.data.results.basilisk or not ctx.data.results.delamaintaxi then
                    return "abort", string.format("Story-exempt result incomplete: story=%d/6 basilisk=%s taxi=%s",
                        storyCount, tostring(ctx.data.results.basilisk ~= nil), tostring(ctx.data.results.delamaintaxi ~= nil))
                end
                local tune = ctx.data.results.johnny911 and ctx.data.results.johnny911.tune or nil
                if not tune or tune.afterRaw ~= 36 or tune.tracked ~= true then return "abort", "Johnny 911 tune/tracking result missing" end
                local questResult = ctx.data.results.questordinary or {}
                return "done", string.format("STORY_EXEMPT_SPLIT_PASS story=6/6 carsECU=3/3 bikesCarOnlyECU=3/3 special=2/2 johnnySlot=%d rawRide=%d->%d rigDelta=%.4f questControlTested=%s",
                    tune.slot, tune.beforeRaw, tune.afterRaw, tune.rigDelta, tostring(questResult.tested == true))
            end
        })
        for _, step in ipairs(steps) do
            if type(step) == "table" and type(step.fn) == "function" then
                local innerFn = step.fn
                local cap = tonumber(step.timeoutSec) or 20.0
                local stepLabel = tostring(step.name)
                step.fn = function(ctx, task)
                    local okCall, status, msg = pcall(innerFn, ctx, task)
                    if not okCall then return abortProbe(ctx, helpers, "Step exception (" .. stepLabel .. "): " .. tostring(status)) end
                    if status == "abort" then return abortProbe(ctx, helpers, tostring(msg or ("Abort in " .. stepLabel))) end
                    if status == "wait" and ctx.stepElapsed >= math.max(1.0, cap - 1.5) then
                        return abortProbe(ctx, helpers, "Step near-timeout guard (" .. stepLabel .. ")")
                    end
                    return status, msg
                end
            end
        end
        return steps
    end)
end
