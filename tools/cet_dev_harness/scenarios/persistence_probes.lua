-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (persistence_probes)
-- B2 warm flow: batch 1 stages slot >63 tune and parks/mounts, separate save step writes
-- ONLY the journaled staged slot, then batch 2 reloads at batch start and verifies reapply.
-- Expected runtime scale is handed off via b2_expected.txt sidecar, never Lua RAM.

return function(register, shared)
    local TARGET_RECORD = "Vehicle.v_sport2_villefort_alvarado_player"
    local TARGET_SLOT = 64
    local EXPECTED_WHEEL_SIZE = 2
    local EXPECTED_RIM_STYLE = 1
    local RIM_COMPONENT = "cb2079_rim_1_std_fl"
    local EXPECTED_FILE = "b2_expected.txt"

    local function getSystems(helpers)
        local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
        local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
        return stateSys, garageSys
    end

    local function readRimScale(veh)
        if not veh or not veh:IsAttached() then
            return false, nil, nil, nil, "target vehicle not attached"
        end
        local rim = veh:FindComponentByName(CName.new(RIM_COMPONENT))
        if not rim then
            return false, nil, nil, nil, "missing component " .. RIM_COMPONENT
        end
        local okS, sc = pcall(function() return rim.visualScale end)
        if not okS or not sc then
            return false, nil, nil, nil, "visualScale unreadable"
        end
        return rim:IsEnabled(), sc.x, sc.y, sc.z, string.format("rimEnabled=%s scale=(%.4f,%.4f,%.4f)", tostring(rim:IsEnabled()), sc.x, sc.y, sc.z)
    end

    local function readTargetSlotToken()
        local fh = io.open("b2_save_slot.txt", "rb")
        if not fh then return nil, "b2_save_slot.txt missing in CET mod dir" end
        local slot = fh:read("*l")
        fh:close()
        slot = slot and slot:gsub("%s+$", "") or nil
        if not slot or not slot:match("^ManualSave%-9%d%d$") then
            return nil, "invalid slot token in b2_save_slot.txt: " .. tostring(slot)
        end
        return slot
    end

    register("b2_stage_slot_over63_tune", function(helpers, params)
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "stage_open_lot",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local stateSys, garageSys = getSystems(helpers)
                    if not stateSys or not garageSys then
                        return "abort", "Missing state/garage systems"
                    end
                    stateSys:ResetSlotCustomFacts(TARGET_SLOT)
                    garageSys:PrepareShowcaseLotStage()
                    return "done", "Requested settled lot for B2 slot-over63 staging"
                end
            },
            helpers.waitGameplayReadyStep("wait_post_stage", 2.5),
            {
                name = "summon_force_slot_and_tune",
                timeoutSec = 45.0,
                fn = function(ctx, _)
                    local stateSys, garageSys = getSystems(helpers)
                    local vs = Game.GetVehicleSystem()
                    if not stateSys or not garageSys or not vs then
                        return "abort", "Missing state/garage/vehicle systems"
                    end
                    if not ctx.data.nextLogAt or ctx.stepElapsed >= ctx.data.nextLogAt then
                        ctx.data.nextLogAt = ctx.stepElapsed + 3.0
                        table.insert(ctx.logs, string.format("stage_tick t=%.1f veh=%s restored=%s tuned=%s",
                            ctx.stepElapsed, tostring(ctx.data.targetVehicle ~= nil),
                            tostring(stateSys:IsStateRestored()), tostring(ctx.data.tuneRequested)))
                    end
                    if not ctx.data.spawnRequested then
                        ctx.data.spawnRequested = true
                        vs:EnablePlayerVehicle(TARGET_RECORD, true, false)
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, TweakDBID.new(TARGET_RECORD), false)
                        return "wait"
                    end
                    local veh = ctx.data.targetVehicle
                    if not veh or not veh:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and cand:GetRecordID().hash == TweakDBID.new(TARGET_RECORD).hash then
                            veh = cand
                            ctx.data.targetVehicle = veh
                        else
                            return "wait"
                        end
                    end
                    if not ctx.data.tuneRequested then
                        if not stateSys:IsStateRestored() then
                            return "wait"
                        end
                        local en0, _, sy0, sz0, det0 = readRimScale(veh)
                        if not sy0 then return "wait", det0 end
                        ctx.data.stockY = sy0
                        ctx.data.stockZ = sz0
                        if not stateSys:ForceDynamicSlotForRecordForTest(veh:GetRecordID(), TARGET_SLOT) then
                            return "abort", "Failed forcing target record into dynamic slot " .. tostring(TARGET_SLOT)
                        end
                        garageSys:SetEcuTargetVehicle(veh)
                        local okWheel = garageSys:SetTuneWheelSize(veh, TARGET_SLOT, EXPECTED_WHEEL_SIZE)
                        local okRim = garageSys:SetTuneRimStyle(veh, TARGET_SLOT, EXPECTED_RIM_STYLE)
                        if not okWheel or not okRim then
                            return "abort", string.format("Tune setters failed: wheel=%s rim=%s", tostring(okWheel), tostring(okRim))
                        end
                        ctx.data.tuneRequested = true
                        ctx.data.tuneAt = ctx.stepElapsed
                        ctx.data.tuneFactsAt = ctx.stepElapsed
                        return "wait"
                    end

                    veh:TurnEngineOn(false)
                    veh:ForceBrakesUntilStoppedOrFor(30.0)
                    local slot = stateSys:GetSlotForRecord(veh:GetRecordID())
                    local wheelFact = stateSys:GetSlotWheelSize(TARGET_SLOT)
                    local rimFact = stateSys:GetSlotRimStyle(TARGET_SLOT)
                    if slot ~= TARGET_SLOT or wheelFact ~= EXPECTED_WHEEL_SIZE or rimFact ~= EXPECTED_RIM_STYLE then
                        if ctx.stepElapsed - (ctx.data.tuneFactsAt or 0) < 6.0 then return "wait" end
                        return "abort", string.format("Pre-save fact mismatch: slot=%s wheel=%s rim=%s",
                            tostring(slot), tostring(wheelFact), tostring(rimFact))
                    end
                    local enabled, sx, sy, sz, detail = readRimScale(veh)
                    if not enabled or not sy or (ctx.stepElapsed - (ctx.data.tuneAt or 0)) < 2.0 then
                        return "wait", detail
                    end
                    if math.abs(sy - (ctx.data.stockY or sy)) < 0.03 then
                        return "wait", "Scale delta too small vs stock: " .. detail
                    end
                    local vel = veh:GetLinearVelocity()
                    local speed = math.sqrt(vel.x * vel.x + vel.y * vel.y + vel.z * vel.z)
                    if speed > 0.25 then
                        ctx.data.parkedSince = nil
                        return "wait"
                    end
                    if not ctx.data.parkedSince then
                        ctx.data.parkedSince = ctx.stepElapsed
                        return "wait"
                    end
                    if ctx.stepElapsed - ctx.data.parkedSince < 0.75 then
                        return "wait"
                    end
                    if not ctx.data.mountDone then
                        garageSys:MountPlayerInVehicle(veh)
                        ctx.data.mountTriedAt = ctx.stepElapsed
                        ctx.data.mountDone = true
                        return "wait"
                    end
                    local pl = Game.GetPlayer()
                    local mv = pl and pl:GetMountedVehicle() or nil
                    local mountedOk = false
                    if mv and mv:IsAttached() then
                        mountedOk = (mv:GetEntityID().hash == veh:GetEntityID().hash)
                    end
                    if not mountedOk then
                        if ctx.stepElapsed - (ctx.data.mountTriedAt or 0) > 8.0 then
                            return "abort", "Player did not mount staged vehicle before save"
                        end
                        return "wait"
                    end
                    ctx.data.finalSy = sy
                    ctx.data.finalSz = sz
                    ctx.data.finalSx = sx
                    return "done", string.format("Staged attached+mounted %s slot=%d wheel=%d rim=%d %s",
                        TARGET_RECORD, slot, wheelFact, rimFact, detail)
                end
            },
            {
                name = "write_expected_sidecar",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local line = string.format("%.5f,%.5f,%.5f,%.5f,%.5f,%d",
                        ctx.data.finalSx, ctx.data.finalSy, ctx.data.finalSz,
                        ctx.data.stockY, ctx.data.stockZ, TARGET_SLOT)
                    local fh = io.open(EXPECTED_FILE, "wb")
                    if not fh then return "abort", "Cannot write " .. EXPECTED_FILE end
                    fh:write(line .. "\n")
                    fh:close()
                    return "done", "Wrote expected pre-save scale sidecar " .. line
                end
            }
        }
    end)

    register("b2_save_staged_slot", function(helpers, params)
        local pauseInst = nil
        local saveMenuInst = nil
        local slotList = nil
        local slotListReceived = false
        local captureEnabled = false
        local targetSlot = nil

        return {
            {
                name = "guard_and_register",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local slot, err = readTargetSlotToken()
                    if not slot then
                        return "abort", "Save guard refused: " .. tostring(err)
                    end
                    if helpers.isInMenuNow() then
                        return "abort", "Save step requires gameplay baseline (menu currently open)"
                    end
                    targetSlot = slot
                    ctx.data.stagedSlot = slot

                    Observe("PauseMenuGameController", "OnInitialize", function(self)
                        pauseInst = self
                    end)
                    Observe("gameuiInGameMenuGameController", "OnInitialize", function(self)
                        if pauseInst == nil then pauseInst = self end
                    end)
                    Observe("SaveGameMenuGameController", "OnInitialize", function(self)
                        saveMenuInst = self
                    end)
                    Observe("SaveGameMenuGameController", "OnSavesForSaveReady", function(_self, saves)
                        if not captureEnabled then return end
                        local list = {}
                        local nOk, n = pcall(function() return #saves end)
                        if nOk and type(n) == "number" then
                            for k = 1, n do
                                local okIt, v = pcall(function() return saves[k] end)
                                if okIt and v ~= nil then table.insert(list, tostring(v)) end
                            end
                        end
                        slotList = list
                        slotListReceived = true
                    end)
                    return "done", "Save guard passed for " .. slot .. "; observers registered"
                end
            },
            helpers.requestKeyPulseStep("esc_open_pause_for_save", "ESC"),
            {
                name = "open_save_menu_for_save",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    if not ctx.data.openTried then
                        if ctx.stepElapsed < 2.0 then return "wait" end
                        if not pauseInst then
                            return "abort", "PauseMenuGameController instance not captured after ESC"
                        end
                        local ok1, err1 = pcall(function() return pauseInst:HandlePressToSaveGame(nil) end)
                        if not ok1 then
                            return "abort", "HandlePressToSaveGame failed: " .. tostring(err1)
                        end
                        ctx.data.openTried = true
                        ctx.data.openAt = ctx.stepElapsed
                        return "wait"
                    end
                    local sinceOpen = ctx.stepElapsed - (ctx.data.openAt or 0)
                    if saveMenuInst ~= nil and sinceOpen >= 2.5 then
                        return "done", "SaveGameMenuGameController open"
                    end
                    if sinceOpen >= 10.0 then
                        return "abort", "SaveGameMenuGameController did not initialize within window"
                    end
                    return "wait"
                end
            },
            {
                name = "resolve_exact_save_index",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    if not ctx.data.reqSent then
                        captureEnabled = true
                        local h = Game.GetSystemRequestsHandler()
                        local okRS, errRS = pcall(function() return h:RequestSavesForSave() end)
                        if not okRS then
                            return "abort", "RequestSavesForSave failed: " .. tostring(errRS)
                        end
                        ctx.data.reqSent = true
                        return "wait"
                    end
                    if not slotListReceived then
                        if ctx.stepElapsed < 8.0 then return "wait" end
                        return "abort", "OnSavesForSaveReady did not fire after RequestSavesForSave"
                    end
                    captureEnabled = false
                    local matches = {}
                    for k, name in ipairs(slotList or {}) do
                        if name == targetSlot then
                            table.insert(matches, k - 1)
                        end
                    end
                    ctx.data.listLen = #(slotList or {})
                    if #matches ~= 1 then
                        return "abort", string.format("Refusing OverrideSave: expected 1 exact match for %s, got %d (listLen=%d)",
                            tostring(targetSlot), #matches, ctx.data.listLen)
                    end
                    ctx.data.saveIndex = matches[1]
                    return "done", string.format("Resolved %s to save-list index %d of %d", targetSlot, ctx.data.saveIndex, ctx.data.listLen)
                end
            },
            {
                name = "dispatch_override_save",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    if ctx.data.overrideSent then return "done", "OverrideSave already dispatched" end
                    local idx = ctx.data.saveIndex
                    if type(idx) ~= "number" or idx < 0 then
                        return "abort", "Invalid saveIndex for OverrideSave: " .. tostring(idx)
                    end
                    local h = Game.GetSystemRequestsHandler()
                    local okC, errC = pcall(function() return h:OverrideSave(idx) end)
                    if not okC then
                        return "abort", "OverrideSave(" .. tostring(idx) .. ") threw: " .. tostring(errC)
                    end
                    ctx.data.overrideSent = true
                    return "done", "Dispatched OverrideSave(" .. tostring(idx) .. ") for " .. tostring(targetSlot)
                end
            },
            {
                name = "settle_after_save",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    if ctx.stepElapsed < 5.0 then return "wait" end
                    return "done", string.format("Post-save settle complete for %s index=%d listLen=%d",
                        tostring(ctx.data.stagedSlot), ctx.data.saveIndex, ctx.data.listLen)
                end
            }
        }
    end)

    register("b2_verify_persistence_reapplied", function(helpers, params)
        return {
            helpers.waitGameplayReadyStep("wait_ready_after_load", 0.5),
            {
                name = "verify_reloaded_slot_and_facts",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not stateSys then return "abort", "Missing state system" end
                    if not stateSys:IsStateRestored() then
                        if ctx.stepElapsed < 6.0 then return "wait" end
                        return "abort", "m_stateRestored latch never opened after reload"
                    end
                    local recordId = TweakDBID.new(TARGET_RECORD)
                    local slot = stateSys:GetSlotForRecord(recordId)
                    local wheelFact = stateSys:GetSlotWheelSize(TARGET_SLOT)
                    local rimFact = stateSys:GetSlotRimStyle(TARGET_SLOT)
                    if slot ~= TARGET_SLOT or slot < 64 then
                        if ctx.stepElapsed < 5.0 then return "wait" end
                        return "abort", "Reloaded target record mapping mismatch: slot=" .. tostring(slot)
                    end
                    if wheelFact ~= EXPECTED_WHEEL_SIZE or rimFact ~= EXPECTED_RIM_STYLE then
                        if ctx.stepElapsed < 5.0 then return "wait" end
                        return "abort", string.format("Reloaded tune facts mismatch: wheel=%s expected=%d rim=%s expected=%d",
                            tostring(wheelFact), EXPECTED_WHEEL_SIZE, tostring(rimFact), EXPECTED_RIM_STYLE)
                    end
                    local fh = io.open(EXPECTED_FILE, "rb")
                    if not fh then return "abort", "Missing " .. EXPECTED_FILE .. " sidecar" end
                    local line = (fh:read("*l") or ""):gsub("%s+$", "")
                    fh:close()
                    local sx, sy, sz, stockY, stockZ, sideSlot = line:match("^([%d%.%-]+),([%d%.%-]+),([%d%.%-]+),([%d%.%-]+),([%d%.%-]+),(%d+)$")
                    if not sy then return "abort", "Malformed expected sidecar: " .. tostring(line) end
                    if tonumber(sideSlot) ~= TARGET_SLOT then
                        return "abort", "Sidecar slot mismatch: " .. tostring(sideSlot)
                    end
                    ctx.data.expTunedY = tonumber(sy)
                    ctx.data.expTunedZ = tonumber(sz)
                    ctx.data.expStockY = tonumber(stockY)
                    return "done", string.format("Reloaded slot=%d facts wheel/rim=%d/%d sidecar tunedY=%.4f stockY=%.4f",
                        slot, wheelFact, rimFact, ctx.data.expTunedY, ctx.data.expStockY)
                end
            },
            {
                name = "verify_attached_runtime_reapply",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys, garageSys = getSystems(helpers)
                    if not stateSys or not garageSys then
                        return "abort", "Missing state/garage systems"
                    end
                    local veh = garageSys:ResolveLiveVehicleForSlot(TARGET_SLOT)
                    if not veh or not veh:IsAttached() then
                        if ctx.stepElapsed < 15.0 then return "wait" end
                        return "abort", "Target car not attached after post-restore reapply window"
                    end
                    if veh:GetRecordID().hash ~= TweakDBID.new(TARGET_RECORD).hash then
                        if ctx.stepElapsed < 15.0 then return "wait" end
                        return "abort", "Attached slot vehicle has wrong record: " .. tostring(veh:GetRecordID())
                    end
                    local enabled, _, sy, sz, detail = readRimScale(veh)
                    local scaleOk = enabled and sy and
                        math.abs(sy - ctx.data.expTunedY) <= 0.02 and
                        math.abs(sz - ctx.data.expTunedZ) <= 0.02 and
                        math.abs(sy - ctx.data.expStockY) > 0.03
                    if scaleOk then
                        return "done", string.format("B2 PASS slot=%d facts persisted; attached runtime matches pre-save tune (%s vs expectedY=%.4f)",
                            TARGET_SLOT, detail, ctx.data.expTunedY)
                    end
                    if ctx.stepElapsed < 15.0 then return "wait" end
                    return "abort", "Persisted tune was not reapplied to attached runtime car: " .. tostring(detail)
                end
            }
        }
    end)

    -- =========================================================================
    -- F2 + F5 3-batch OverrideSave + ReloadSave persistence probe for Judy/Ozob
    -- one-time silent callable seeding + user ECU edit & horn preservation
    -- =========================================================================
    local CALLABLE_SIDECAR = "callable_edits_expected.txt"
    local JUDY_REC = "Vehicle.cb2079_judy_van_player"
    local OZOB_REC = "Vehicle.cb2079_ozob_van_player"

    register("callable_seed_stage_user_edits", function(helpers, params)
        return {
            helpers.waitGameplayReadyStep("cs_wait_ready", 3.0),
            {
                name = "cs_verify_initial_seed_and_apply_user_edits",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local hornSys = helpers.getSystem("Edgerunners2079HornSystem")
                    if not stateSys or not hornSys then
                        return "abort", "Missing state/horn systems"
                    end
                    if not stateSys:IsStateRestored() then return "wait" end
                    if not stateSys:IsJudyCallableSeeded() or not stateSys:IsOzobCallableSeeded() then
                        return "abort", string.format("Callable seeded facts not latched on fresh load: judy=%s ozob=%s",
                            tostring(stateSys:IsJudyCallableSeeded()), tostring(stateSys:IsOzobCallableSeeded()))
                    end
                    local jSlot = stateSys:GetSlotForRecord(TweakDBID.new(JUDY_REC))
                    local oSlot = stateSys:GetSlotForRecord(TweakDBID.new(OZOB_REC))
                    if jSlot < 17 or jSlot > 127 or oSlot < 17 or oSlot > 127 or jSlot == oSlot then
                        return "abort", string.format("Invalid Judy/Ozob slots: jSlot=%d oSlot=%d", jSlot, oSlot)
                    end
                    -- Verify initial silent seeded defaults before applying user edits
                    if stateSys:GetSlotRimStyle(jSlot) ~= 8 or stateSys:GetSlotSpinnerStyle(jSlot) ~= 2 or stateSys:GetSlotCamber(jSlot) ~= -30 or stateSys:GetSlotRideHeightMm5(jSlot) ~= -5 then
                        return "abort", string.format("Judy initial seeded defaults mismatch (slot=%d rs=%d sp=%d cam=%d rh=%d)",
                            jSlot, stateSys:GetSlotRimStyle(jSlot), stateSys:GetSlotSpinnerStyle(jSlot), stateSys:GetSlotCamber(jSlot), stateSys:GetSlotRideHeightMm5(jSlot))
                    end
                    if stateSys:GetSlotRimStyle(oSlot) ~= 2 or stateSys:GetSlotTireSidewall(oSlot) ~= 3 or stateSys:GetSlotRideHeightMm5(oSlot) ~= 20 then
                        return "abort", string.format("Ozob initial seeded defaults mismatch (slot=%d rs=%d sw=%d rh=%d)",
                            oSlot, stateSys:GetSlotRimStyle(oSlot), stateSys:GetSlotTireSidewall(oSlot), stateSys:GetSlotRideHeightMm5(oSlot))
                    end
                    -- Apply distinct player ECU edits + explicit horn overrides to both cars
                    stateSys:SetSlotRimStyle(jSlot, 3)
                    stateSys:SetSlotRearRimStyle(jSlot, 3)
                    stateSys:SetSlotSpinnerStyle(jSlot, 0)
                    stateSys:SetSlotRearSpinnerStyle(jSlot, 0)
                    stateSys:SetSlotCamberDeg(jSlot, -10)
                    stateSys:SetSlotRearCamberDeg(jSlot, -10)
                    stateSys:SetSlotRideHeightMm5(jSlot, 5)
                    stateSys:SetSlotRearRideHeightMm5(jSlot, 5)
                    stateSys:SetSlotHorn(jSlot, 4) -- AIR HORN

                    stateSys:SetSlotRimStyle(oSlot, 1)
                    stateSys:SetSlotRearRimStyle(oSlot, 1)
                    stateSys:SetSlotTireSidewall(oSlot, 2)
                    stateSys:SetSlotRearTireSidewall(oSlot, 2)
                    stateSys:SetSlotRideHeightMm5(oSlot, -10)
                    stateSys:SetSlotRearRideHeightMm5(oSlot, -10)
                    stateSys:SetSlotHorn(oSlot, 1) -- Explicit STOCK overriding Ozob CLOWN default

                    local fh = io.open(CALLABLE_SIDECAR, "wb")
                    if not fh then return "abort", "Cannot write " .. CALLABLE_SIDECAR end
                    fh:write(string.format("%d,%d\n", jSlot, oSlot))
                    fh:close()
                    return "done", string.format("Verified initial Judy/Ozob seeds and staged user ECU + horn edits (jSlot=%d oSlot=%d)", jSlot, oSlot)
                end
            }
        }
    end)

    register("callable_seed_verify_reload_persisted", function(helpers, params)
        return {
            helpers.waitGameplayReadyStep("cs_wait_ready_after_reload", 3.0),
            {
                name = "cs_verify_user_edits_survived_reload",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local hornSys = helpers.getSystem("Edgerunners2079HornSystem")
                    if not stateSys or not hornSys then
                        return "abort", "Missing state/horn systems"
                    end
                    if not stateSys:IsStateRestored() then return "wait" end
                    if not stateSys:IsJudyCallableSeeded() or not stateSys:IsOzobCallableSeeded() then
                        return "abort", "Seeded latch facts lost after reload"
                    end
                    local fh = io.open(CALLABLE_SIDECAR, "rb")
                    if not fh then return "abort", "Missing " .. CALLABLE_SIDECAR end
                    local line = (fh:read("*l") or ""):gsub("%s+$", "")
                    fh:close()
                    local jsStr, osStr = line:match("^(%d+),(%d+)$")
                    local expJ = tonumber(jsStr)
                    local expO = tonumber(osStr)
                    if not expJ or not expO then return "abort", "Malformed sidecar: " .. tostring(line) end

                    local jSlot = stateSys:GetSlotForRecord(TweakDBID.new(JUDY_REC))
                    local oSlot = stateSys:GetSlotForRecord(TweakDBID.new(OZOB_REC))
                    if jSlot ~= expJ or oSlot ~= expO then
                        return "abort", string.format("Reloaded slots mismatch: j=%d(exp %d) o=%d(exp %d)", jSlot, expJ, oSlot, expO)
                    end
                    -- Assert Judy user edits were NOT clobbered back to default preset (rs=8/sp=2/cam=-30/rh=-5)
                    local jRs = stateSys:GetSlotRimStyle(jSlot)
                    local jSp = stateSys:GetSlotSpinnerStyle(jSlot)
                    local jCam = stateSys:GetSlotCamber(jSlot)
                    local jRh = stateSys:GetSlotRideHeightMm5(jSlot)
                    local jHorn = stateSys:GetSlotHorn(jSlot)
                    if jRs ~= 3 or jSp ~= 0 or jCam ~= -10 or jRh ~= 5 or jHorn ~= 4 then
                        return "abort", string.format("Judy edits clobbered on reload: rs=%d sp=%d cam=%d rh=%d horn=%d", jRs, jSp, jCam, jRh, jHorn)
                    end
                    -- Assert Ozob user edits + explicit STOCK=1 horn were NOT clobbered back to default preset (rs=2/sw=3/rh=20/CLOWN)
                    local oRs = stateSys:GetSlotRimStyle(oSlot)
                    local oSw = stateSys:GetSlotTireSidewall(oSlot)
                    local oRh = stateSys:GetSlotRideHeightMm5(oSlot)
                    local oHorn = stateSys:GetSlotHorn(oSlot)
                    if oRs ~= 1 or oSw ~= 2 or oRh ~= -10 or oHorn ~= 1 then
                        return "abort", string.format("Ozob edits clobbered on reload: rs=%d sw=%d rh=%d horn=%d", oRs, oSw, oRh, oHorn)
                    end
                    return "done", string.format("PASS: Judy(slot=%d rs=3 sp=0 cam=-10 rh=5 horn=4) & Ozob(slot=%d rs=1 sw=2 rh=-10 horn=1 STOCK) user edits survived OverrideSave+ReloadSave intact",
                        jSlot, oSlot)
                end
            }
        }
    end)
end
