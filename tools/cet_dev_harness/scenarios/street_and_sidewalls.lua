-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (street_and_sidewalls)
-- Loaded via loadfile("scenarios/street_and_sidewalls.lua") by scenarios.lua.

return function(register, shared)
    local assertTrue = shared.assertTrue

    register("burnout_street_race_and_ncpd_star", function(helpers, params)
        local name = "burnout_street_race_and_ncpd_star"
        local function advanceRaceVehiclesToWaypoint(streetSys, playerVeh, wp)
            local tp = Game.GetTeleportationFacility()
            if not tp or not wp or Vector4.IsXYZZero(wp) then return end
            local pPos = playerVeh:GetWorldPosition()
            local dx = wp.x - pPos.x
            local dy = wp.y - pPos.y
            local len = math.sqrt(dx * dx + dy * dy)
            local fx, fy = len > 0.001 and dx / len or 0.0, len > 0.001 and dy / len or 1.0
            local yaw = math.deg(math.atan2(fy, fx)) - 90.0
            tp:Teleport(playerVeh, Vector4.new(wp.x, wp.y, wp.z + 0.15, 1.0), EulerAngles.new(0.0, 0.0, 0.0))
            playerVeh:ForceBrakesUntilStoppedOrFor(3.0)
            local rival = streetSys:GetRivalVehicle()
            if rival and rival:IsAttached() then
                tp:Teleport(rival, Vector4.new(wp.x - fx * 40.0 + fy * 3.8, wp.y - fy * 40.0 - fx * 3.8, wp.z + 0.15, 1.0), EulerAngles.new(0.0, 0.0, yaw))
                rival:ForceBrakesUntilStoppedOrFor(0.1)
            end
        end
        return {
            helpers.waitGameplayReadyStep("wait_gameplay_ready"),
            {
                name = "teleport_to_city_intersection_for_burnout",
                fn = function(_, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local streetSys = helpers.getSystem("Edgerunners2079StreetRaceSystem")
                    if not garageSys or not streetSys then
                        return "abort", "Missing GarageTuningSystem or StreetRaceSystem"
                    end
                    streetSys:AbortActiveRace()
                    streetSys:ClearCooldownForTest()
                    local prevSys = Game.GetScriptableSystemsContainer():Get("PreventionSystem")
                    if prevSys and prevSys:GetHeatStageAsInt() > 0 then
                        local deesc = PreventionForceDeescalateRequest.new()
                        deesc.fakeBlinkingDuration = 0.0
                        deesc.telemetryInfo = "Cb2079TestReset"
                        prevSys:QueueRequest(deesc)
                    end
                    local tp = Game.GetTeleportationFacility()
                    if not garageSys:PrepareShowcaseStage() then
                        return "abort", "PrepareShowcaseStage() failed for burnout_street_race_and_ncpd_star"
                    end
                    garageSys:SetShowcaseTime(14, 0)
                    return "done", "staged on verified city road & reset wanted level"
                end
            },
            helpers.waitDelayStep("wait_intersection_stream", 1.2),
            {
                name = "stage_at_intersection_and_mount_hella",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    if not ctx.data.inited then
                        ctx.data.inited = true
                        stateSys:ResetSlotCustomFacts(3)
                        if not garageSys:SpawnBeaterForShowcase(3) then
                            return "abort", "SpawnBeaterForShowcase(3) failed"
                        end
                        return "wait"
                    end
                    local v = garageSys:GetLastAttachedVehicle()
                    if v and v:IsAttached() and stateSys:GetSlotForRecord(v:GetRecordID()) == 3 then
                        ctx.data.playerVeh = v
                        garageSys:StageShowcaseVehicle(v, 3, 0, 5.0, 0.0)
                        local rp = v:GetWorldPosition()
                        ctx.data.roadX = rp.x
                        ctx.data.roadY = rp.y
                        ctx.data.roadZ = rp.z
                        v:ForceBrakesUntilStoppedOrFor(2.0)
                        garageSys:MountPlayerInVehicle(v)
                        return "done", "Hella staged on verified city road and player mounted"
                    end
                    return "wait"
                end
            },
            helpers.waitDelayStep("wait_mount_settle", 1.2),
            {
                name = "hold_burnout_trigger_street_race_1",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local streetSys = helpers.getSystem("Edgerunners2079StreetRaceSystem")
                    if not driftSys or not streetSys then return "abort", "Missing Drift or StreetRaceSystem" end
                    if not ctx.data.burnout1Started then
                        ctx.data.burnout1Started = true
                        ctx.data.tickCnt0 = driftSys:GetTickCount()
                        streetSys:ClearCooldownForTest()
                        driftSys:EnsureTickLoopStarted()
                        driftSys:SetTestBurnoutInputs(true)
                        return "wait"
                    end
                    local st = streetSys:GetStateInt()
                    if st >= 2 then
                        driftSys:SetTestBurnoutInputs(false)
                        ctx.data.race1RivalKind = streetSys:GetRivalKindInt()
                        ctx.data.race1IsNcpd = streetSys:IsRivalNcpd()
                        ctx.data.race1Type = streetSys:GetRaceTypeInt()
                        return "done", string.format("Burnout triggered race #1: state=%d type=%d rivalKind=%d isNcpd=%s dbg=%s", st, ctx.data.race1Type, ctx.data.race1RivalKind, tostring(ctx.data.race1IsNcpd), tostring(streetSys:GetLastTriggerDebug()))
                    end
                    if ctx.stepElapsed > 13.5 then
                        driftSys:SetTestBurnoutInputs(false)
                        local pl = Game.GetPlayer()
                        local mv = pl and pl:GetMountedVehicle() or nil
                        return "abort", string.format("Burnout #1 did not start (state=%d dbg=%s tickRun=%s tick=%d->%d mounted=%s)", st, tostring(streetSys:GetLastTriggerDebug()), tostring(driftSys:IsTickLoopRunning()), ctx.data.tickCnt0 or 0, driftSys:GetTickCount(), tostring(mv ~= nil))
                    end
                    return "wait"
                end
            },
            helpers.requestScreenshotStep(name, "street_race_start", { requireCapture = true }),
            {
                name = "complete_race_1_and_verify_reward_and_stars",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local streetSys = helpers.getSystem("Edgerunners2079StreetRaceSystem")
                    local v = ctx.data.playerVeh
                    if not streetSys or not v then return "abort", "Missing refs" end
                    local st = streetSys:GetStateInt()
                    if st == 2 then
                        return "wait"
                    end
                    if st == 3 then
                        -- Keep the live rival within the non-combat despawn bubble during synthetic waypoint jumps.
                        local curWp = streetSys:GetWaypointIndex()
                        if ctx.data.lastWpIdx1 ~= curWp then
                            ctx.data.lastWpIdx1 = curWp
                            advanceRaceVehiclesToWaypoint(streetSys, v, streetSys:GetActiveWaypointPos())
                        end
                        return "wait"
                    end
                    if st == 0 and streetSys:GetLastWinnerInt() == 1 then
                        if not ctx.data.returnedToRoad1 and ctx.data.roadX then
                            ctx.data.returnedToRoad1 = true
                            local tp = Game.GetTeleportationFacility()
                            if tp then
                                tp:Teleport(v, Vector4.new(ctx.data.roadX, ctx.data.roadY, ctx.data.roadZ + 0.15, 1.0), EulerAngles.new(0.0, 0.0, 0.0))
                            end
                            local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                            if garageSys then
                                garageSys:FullRepairVehicle(v)
                            end
                        end
                        v:ForceBrakesUntilStoppedOrFor(4.0)
                        local prevSys = Game.GetScriptableSystemsContainer():Get("PreventionSystem")
                        local heat = prevSys and prevSys:GetHeatStageAsInt() or -1
                        local expected1 = ctx.data.race1IsNcpd and 1 or 0
                        if heat ~= expected1 then
                            -- SetWantedLevel is queued asynchronously via QueueRequest; wait up to 1.5s after finish
                            if not ctx.data.win1Time then ctx.data.win1Time = ctx.stepElapsed end
                            if (ctx.stepElapsed - ctx.data.win1Time) < 1.5 then
                                return "wait"
                            end
                            return "abort", string.format("Expected exact wanted star=%d after race #1 (isNcpd=%s), got heat=%d", expected1, tostring(ctx.data.race1IsNcpd), heat)
                        end
                        ctx.data.heatAfter1 = heat
                        return "done", string.format("Race #1 won! isNcpd=%s wantedHeat=%d", tostring(ctx.data.race1IsNcpd), heat)
                    end
                    if ctx.stepElapsed > 12.0 then
                        local pl = Game.GetPlayer()
                        local mv = pl and pl:GetMountedVehicle() or nil
                        streetSys:AbortActiveRace()
                        return "abort", string.format("Race #1 stalled: st=%d wp=%d lastWp=%s lastWinner=%d driver=%s mounted=%s dbg=%s dist=%.1f",
                            st, streetSys:GetWaypointIndex(), tostring(ctx.data.lastWpIdx1), streetSys:GetLastWinnerInt(),
                            tostring(v:IsPlayerDriver()), tostring(mv ~= nil), tostring(streetSys:GetLastTriggerDebug()),
                            streetSys:GetRivalDistance())
                    end
                    return "wait"
                end
            },
            helpers.waitDelayStep("wait_win_star_hud", 1.1),
            helpers.requestScreenshotStep(name, "street_race_win_star", { requireCapture = true }),
            {
                name = "verify_ncpd_star_increment_second_race",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local streetSys = helpers.getSystem("Edgerunners2079StreetRaceSystem")
                    local v = ctx.data.playerVeh
                    if not driftSys or not streetSys or not v then return "abort", "Missing refs" end
                    if not ctx.data.race2Started then
                        ctx.data.race2Started = true
                        streetSys:ClearCooldownForTest()
                        v:ForceBrakesUntilStoppedOrFor(3.0)
                        driftSys:EnsureTickLoopStarted()
                        driftSys:SetTestBurnoutInputs(true)
                        return "wait"
                    end
                    local st = streetSys:GetStateInt()
                    if st == 2 then
                        driftSys:SetTestBurnoutInputs(false)
                        ctx.data.race2IsNcpd = streetSys:IsRivalNcpd()
                        return "wait"
                    end
                    if st == 3 then
                        driftSys:SetTestBurnoutInputs(false)
                        ctx.data.race2IsNcpd = streetSys:IsRivalNcpd()
                        local curWp2 = streetSys:GetWaypointIndex()
                        if ctx.data.lastWpIdx2 ~= curWp2 then
                            ctx.data.lastWpIdx2 = curWp2
                            advanceRaceVehiclesToWaypoint(streetSys, v, streetSys:GetActiveWaypointPos())
                        end
                        return "wait"
                    end
                    if st == 0 and streetSys:GetCompletedRaceCount() >= 2 then
                        driftSys:SetTestBurnoutInputs(false)
                        local prevSys = Game.GetScriptableSystemsContainer():Get("PreventionSystem")
                        local heat2 = prevSys and prevSys:GetHeatStageAsInt() or -1
                        local expectedHeat = (ctx.data.heatAfter1 or 0) + (ctx.data.race2IsNcpd and 1 or 0)
                        if heat2 ~= expectedHeat then
                            if not ctx.data.win2Time then ctx.data.win2Time = ctx.stepElapsed end
                            if (ctx.stepElapsed - ctx.data.win2Time) < 1.5 then
                                return "wait"
                            end
                            return "abort", string.format("Race #2 wanted heat mismatch: expected=%d got=%d (isNcpd=%s)", expectedHeat, heat2, tostring(ctx.data.race2IsNcpd))
                        end
                        return "done", string.format("Race #2 won! heat=%d->%d (isNcpd=%s)", ctx.data.heatAfter1 or 0, heat2, tostring(ctx.data.race2IsNcpd))
                    end
                    if ctx.stepElapsed > 22.0 then
                        driftSys:SetTestBurnoutInputs(false)
                        return "abort", string.format("Race #2 timeout: state=%d completed=%d dbg=%s", st, streetSys:GetCompletedRaceCount(), tostring(streetSys:GetLastTriggerDebug()))
                    end
                    return "wait"
                end
            },
            {
                name = "cleanup_street_race_scenario",
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local streetSys = helpers.getSystem("Edgerunners2079StreetRaceSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if driftSys then driftSys:SetTestBurnoutInputs(false) end
                    if streetSys then streetSys:AbortActiveRace() end
                    local prevSys = Game.GetScriptableSystemsContainer():Get("PreventionSystem")
                    if prevSys and prevSys:GetHeatStageAsInt() > 0 then
                        local deesc = PreventionForceDeescalateRequest.new()
                        deesc.fakeBlinkingDuration = 0.0
                        deesc.telemetryInfo = "Cb2079TestCleanup"
                        prevSys:QueueRequest(deesc)
                    end
                    if garageSys then
                        if ctx.data.playerVeh then
                            garageSys:UnmountPlayerFromVehicle(ctx.data.playerVeh)
                        end
                        garageSys:DespawnShowcaseVehicle(3)
                    end
                    ctx.data.playerVeh = nil
                    return "done", "Street race scenario cleaned up and wanted level cleared"
                end
            },
            helpers.waitDelayStep("wait_post_street_race_calm", 1.2)
        }
    end)

    register("wheel_offset_and_tire_sidewalls_ecu", function(helpers, params)
        local name = "wheel_offset_and_tire_sidewalls_ecu"
        return {
            helpers.waitGameplayReadyStep("wait_gameplay_ready"),
            {
                name = "prepare_daylight_stage_wo_tsw",
                fn = function(_, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    stateSys:ResetSlotCustomFacts(3)
                    stateSys:SetSlotWheelOffset(15, 0)
                    garageSys:SetShowcaseTime(13, 30)
                    if not garageSys:PrepareShowcaseStage() then
                        return "abort", "PrepareShowcaseStage() failed"
                    end
                    return "done", "daylight stage prepared for wheel offset & tire sidewalls"
                end
            },
            helpers.waitDelayStep("wait_wo_stage_settle", 0.9),
            {
                name = "stage_hella_spinner_for_offset",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.stagedSpinner then
                        ctx.data.stagedSpinner = true
                        if not garageSys:SpawnBeaterForShowcase(3) then
                            return "abort", "SpawnBeaterForShowcase(3) failed"
                        end
                        return "wait"
                    end
                    local v = garageSys:GetLastAttachedVehicle()
                    if v and v:IsAttached() and stateSys:GetSlotForRecord(v:GetRecordID()) == 3 then
                        ctx.data.veh = v
                        -- Kit 5 Dub Spinner at crisp front-3/4 angle so wheel poke/tuck & spinner alignment are clearly visible
                        garageSys:StageShowcaseVehicle(v, 3, 5, 4.6, 136.0)
                        v:ForceBrakesUntilStoppedOrFor(12.0)
                        return "done", "Hella Kit 5 Dub Spinner staged at front-3/4"
                    end
                    return "wait"
                end
            },
            helpers.waitDelayStep("wait_hella_spinner_stream", 1.2),
            {
                name = "open_hood_and_ecu_for_offset",
                fn = function(ctx, _)
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    local vc = v:GetVehicleComponent()
                    if not vc then return "abort", "Missing VehicleComponent" end
                    if not vc:Cb2079DispatchRealHoodEvent(true) then
                        return "abort", "Cb2079DispatchRealHoodEvent(true) failed"
                    end
                    return "done", "Hella hood opened"
                end
            },
            helpers.waitDelayStep("wait_wo_hood_open", 0.9),
            {
                name = "trigger_real_ecu_wo",
                fn = function(ctx, _)
                    local v = ctx.data.veh
                    if not v then return "abort", "Missing Hella" end
                    local vc = v:GetVehicleComponent()
                    local ecuAct = vc and vc:Cb2079FindRealHoodEcuAction() or nil
                    if not ecuAct then return "abort", "Missing Cb2079OpenEcuLaptopAction" end
                    if not ecuAct:Cb2079TriggerProcessRPGAction(v) then
                        return "abort", "Cb2079TriggerProcessRPGAction failed"
                    end
                    return "done", "Real Hood ECU opened"
                end
            },
            helpers.waitDelayStep("wait_wo_ecu_open", 0.6),
            {
                name = "ecu_set_offset_minus5_tuck",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not uiSys or not stateSys then return "abort", "Missing systems" end
                    if not uiSys:IsEcuLaptopOpen() or not uiSys:IsEcuRootVisible() or uiSys:GetEcuRootOpacity() < 0.95 then
                        return "abort", "ECU rendered UI assertion failed"
                    end
                    if not uiSys:InvokeEcuAction(1, 2, 0) then
                        return "abort", "Failed to switch ECU to Tab 2 (VISUALS)"
                    end
                    for _ = 1, 5 do
                        uiSys:InvokeEcuAction(27, 3, -1)
                    end
                    if stateSys:GetSlotWheelOffset(3) ~= -5 then
                        return "abort", "Expected Slot 3 wheel_offset == -5, got " .. tostring(stateSys:GetSlotWheelOffset(3))
                    end
                    return "done", "ECU Wheel Offset set to -5 (-60mm TUCK)"
                end
            },
            helpers.waitDelayStep("wait_tuck_render", 0.4),
            helpers.requestScreenshotStep(name, "wo_hella_spinner_tuck_m5", { requireCapture = true }),
            {
                name = "ecu_set_offset_plus5_poke",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not uiSys or not stateSys then return "abort", "Missing systems" end
                    uiSys:InvokeEcuAction(28, 3, 0)
                    if stateSys:GetSlotWheelOffset(3) ~= 0 then
                        return "abort", "Reset Wheel Offset failed"
                    end
                    for _ = 1, 5 do
                        uiSys:InvokeEcuAction(27, 3, 1)
                    end
                    if stateSys:GetSlotWheelOffset(3) ~= 5 then
                        return "abort", "Expected Slot 3 wheel_offset == +5, got " .. tostring(stateSys:GetSlotWheelOffset(3))
                    end
                    return "done", "ECU Wheel Offset set to +5 (+60mm POKE) on Hella Dub Spinner"
                end
            },
            helpers.waitDelayStep("wait_poke_render", 0.4),
            helpers.requestScreenshotStep(name, "wo_hella_spinner_poke_p5", { requireCapture = true }),
            {
                name = "switch_to_kit2_side_profile",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.veh
                    if not uiSys or not garageSys or not v then return "abort", "Missing refs" end
                    -- Reset offset to 0 and stage Kit 2 (keep SlotBodykit=0 so _wkn re-summon streams vanilla body cleanly before close-range Kit 2 swap)
                    uiSys:InvokeEcuAction(28, 3, 0)
                    garageSys:StageShowcaseVehicle(v, 3, 2, 4.4, 92.0)
                    v:ForceBrakesUntilStoppedOrFor(12.0)
                    return "done", "Hella Kit 2 staged in side-profile (waiting for appearance stream)"
                end
            },
            helpers.waitDelayStep("wait_kit2_stream_settle", 1.3),
            {
                name = "ecu_select_small_steelie_street",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.veh
                    if not uiSys or not stateSys or not v then return "abort", "Missing systems or Hella" end
                    if not uiSys:InvokeEcuAction(14, 10, 0) or uiSys:GetEcuOpenPopup() ~= 10 then
                        return "abort", "Failed to open ECU Popup 10 (WHEEL SIZE)"
                    end
                    if not uiSys:InvokeEcuAction(25, 3, 1) or stateSys:GetSlotWheelSize(3) ~= 1 then
                        return "abort", "Failed to select SMALL (1) wheel size"
                    end
                    if not uiSys:InvokeEcuAction(30, 3, 7) or stateSys:GetSlotRimStyle(3) ~= 7 then
                        return "abort", "Failed to select PAINTED STEELIE rim style (action 30, style 7)"
                    end
                    local steelieComp = v:FindComponentByName(CName.new("cb2079_rim_7_std_fl"))
                    local wheelSmComp = v:FindComponentByName(CName.new("cb2079_wheel_sm_fl"))
                    if not steelieComp or not steelieComp:IsEnabled() then
                        return "abort", "Expected cb2079_rim_7_std_fl ON for Painted Steelie"
                    end
                    if wheelSmComp and wheelSmComp:IsEnabled() then
                        return "abort", "Expected legacy cb2079_wheel_sm_fl OFF under Path A1 runtime visualScale"
                    end
                    local okVs, vs = pcall(function() return steelieComp.visualScale end)
                    if not okVs or not vs or vs.y <= 0.0 then
                        return "abort", "Expected readable visualScale on cb2079_rim_7_std_fl"
                    end
                    return "done", string.format("Selected SMALL + PAINTED STEELIE: cb2079_rim_7_std_fl=ON (vs=%.3f,%.3f,%.3f), legacy cb2079_wheel_sm_fl=OFF", vs.x, vs.y, vs.z)
                end
            },
            helpers.waitDelayStep("wait_small_steelie_render", 0.5),
            helpers.requestScreenshotStep(name, "tsw_hella_small_steelie", { requireCapture = true }),
            {
                name = "open_popup11_and_select_normal_tire",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not uiSys then return "abort", "Missing GarageUI" end
                    uiSys:InvokeEcuAction(25, 3, 0)
                    uiSys:InvokeEcuAction(30, 3, 0)
                    if not uiSys:InvokeEcuAction(14, 11, 0) or uiSys:GetEcuOpenPopup() ~= 11 then
                        return "abort", "Failed to open ECU Popup 11 (TIRE SIDEWALL)"
                    end
                    uiSys:InvokeEcuAction(29, 3, 0)
                    return "done", "Popup 11 open, NORMAL (1.00x) active"
                end
            },
            helpers.waitDelayStep("wait_tsw_normal", 0.5),
            helpers.requestScreenshotStep(name, "tsw_hella_normal", { requireCapture = true }),
            {
                name = "ecu_select_ultrathin_sidewall",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not uiSys or not stateSys then return "abort", "Missing systems" end
                    if not uiSys:InvokeEcuAction(29, 3, 1) or stateSys:GetSlotTireSidewall(3) ~= 1 then
                        return "abort", "Failed to select ULTRA THIN (1) sidewall"
                    end
                    if stateSys:GetSlotWheelSize(3) ~= 0 then
                        return "abort", "Zero bead-gap invariant violated: wheelSize != 0 when sidewall=1"
                    end
                    return "done", "Selected ULTRA THIN (0.88x) via ECU Popup 11"
                end
            },
            helpers.waitDelayStep("wait_tsw_thin", 0.5),
            helpers.requestScreenshotStep(name, "tsw_hella_ultrathin", { requireCapture = true }),
            {
                name = "ecu_select_thick_sidewall",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not uiSys or not stateSys then return "abort", "Missing systems" end
                    if not uiSys:InvokeEcuAction(29, 3, 2) or stateSys:GetSlotTireSidewall(3) ~= 2 then
                        return "abort", "Failed to select THICK (2) sidewall"
                    end
                    return "done", "Selected THICK (1.10x) via ECU Popup 11"
                end
            },
            helpers.waitDelayStep("wait_tsw_thick", 0.5),
            helpers.requestScreenshotStep(name, "tsw_hella_thick", { requireCapture = true }),
            {
                name = "ecu_select_knobby_live_preview",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.veh
                    if not uiSys or not stateSys or not v then return "abort", "Missing systems or Hella" end
                    if not uiSys:InvokeEcuAction(29, 3, 3) or stateSys:GetSlotTireSidewall(3) ~= 3 then
                        return "abort", "Failed to select ROCK-CRAWLER KNOBBIES (3) sidewall"
                    end
                    local tswKn = v:FindComponentByName(CName.new("cb2079_tsw_knob_std_fl"))
                    local tswSh = v:FindComponentByName(CName.new("cb2079_tswsh_knob_fl"))
                    if not tswKn or not tswKn:IsEnabled() then
                        return "abort", "Expected cb2079_tsw_knob_std_fl ON for Rock-Crawler Knobbies"
                    end
                    if tswSh and tswSh:IsEnabled() then
                        return "abort", "Expected cb2079_tswsh_knob_fl OFF so mud lugs are never occluded"
                    end
                    return "done", "Selected ROCK-CRAWLER KNOBBIES (cb2079_tsw_knob_std_fl=ON) live in ECU"
                end
            },
            helpers.waitDelayStep("wait_tsw_knobby_live", 0.5),
            helpers.requestScreenshotStep(name, "tsw_hella_knobby_live", { requireCapture = true }),
            {
                name = "ecu_resummon_knobby_physics",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not uiSys then return "abort", "Missing GarageUI" end
                    -- Clear old showcase Hella out of the street & wait 0.6s before re-summoning _wkn so VehicleSystem doesn't drop same-frame spawn
                    if not ctx.data.wknCleared then
                        ctx.data.wknCleared = true
                        ctx.data.wknClearT = ctx.stepElapsed
                        local oldV = ctx.data.veh
                        if oldV and oldV:IsAttached() then
                            local tp = Game.GetTeleportationFacility()
                            if tp then
                                local op = oldV:GetWorldPosition()
                                tp:Teleport(oldV, Vector4.new(op.x + 80.0, op.y + 80.0, op.z + 1.0, 1.0), EulerAngles.new(0.0, 0.0, 0.0))
                            end
                        end
                        if garageSys then
                            garageSys:DespawnShowcaseVehicle(3)
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wknClearT) < 0.6 then return "wait" end
                    if not uiSys:InvokeEcuAction(26, 3, 0) then
                        return "abort", "Failed to invoke RE-SUMMON WITH PHYSICS (Action 26) for _wkn"
                    end
                    return "done", "Triggered physics re-summon (_wkn)"
                end
            },
            {
                name = "wait_knobby_wkn_spawn_and_park_ai",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not uiSys or not pl then return "abort", "Missing systems" end
                    if uiSys:IsEcuLaptopOpen() then
                        return "wait"
                    end
                    if not ctx.data.woStagePos then
                        local p0 = pl:GetWorldPosition()
                        ctx.data.woStagePos = Vector4.new(p0.x, p0.y, p0.z, 1.0)
                        ctx.data.woStageYaw = pl:GetWorldYaw()
                    end
                    local v = ctx.data.knobbyVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        local knComp = (cand and cand:IsAttached()) and cand:FindComponentByName(CName.new("cb2079_tsw_knob_std_fl")) or nil
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 3 and knComp and knComp:IsEnabled() then
                            v = cand
                            ctx.data.knobbyVeh = v
                        else
                            if ctx.stepElapsed >= 16.0 then
                                local cSlot = (cand and cand:IsAttached()) and stateSys:GetSlotForRecord(cand:GetRecordID()) or -1
                                return "abort", string.format("wait_knobby_wkn: no attached Slot 3 knobby (cand=%s slot=%d knOn=%s ecuOpen=%s)", tostring(cand ~= nil), cSlot, tostring(knComp and knComp:IsEnabled()), tostring(uiSys:IsEcuLaptopOpen()))
                            end
                            return "wait"
                        end
                    end
                    -- Stand 2.5m beside _wkn Hella (throttled >= 1.0s if > 4.5m away) until summon AI parks & streams LOD0!
                    local vPos = v:GetWorldPosition()
                    local pPos = pl:GetWorldPosition()
                    local dPV = math.sqrt((vPos.x - pPos.x)^2 + (vPos.y - pPos.y)^2)
                    if dPV > 4.5 and (not ctx.data.tpKnobbyT or (ctx.stepElapsed - ctx.data.tpKnobbyT) >= 1.0) then
                        ctx.data.tpKnobbyT = ctx.stepElapsed
                        Game.GetTeleportationFacility():Teleport(
                            pl,
                            Vector4.new(vPos.x + 2.5, vPos.y, vPos.z + 0.3, 1.0),
                            EulerAngles.new(0.0, 0.0, ctx.data.woStageYaw or 0.0)
                        )
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y + vel.z * vel.z)
                    if spd < 0.8 then
                        if not ctx.data.knobbyStopT then ctx.data.knobbyStopT = ctx.stepElapsed end
                        if (ctx.stepElapsed - ctx.data.knobbyStopT) >= 0.45 and ctx.stepElapsed >= 0.8 then
                            return "done", string.format("_wkn Hella summon AI parked & body streamed (spd=%.2f)", spd)
                        end
                    else
                        ctx.data.knobbyStopT = nil
                    end
                    if ctx.stepElapsed >= 16.0 then
                        return "abort", string.format("wait_knobby_wkn: attached but not stopped (spd=%.2f dPV=%.1f)", spd, dPV)
                    end
                    return "wait"
                end
            },
            {
                name = "return_stage_knobby_wkn",
                fn = function(ctx, _)
                    local v = ctx.data.knobbyVeh
                    local pl = Game.GetPlayer()
                    if not v or not v:IsAttached() or not pl then
                        return "abort", "Missing _wkn Hella or player before return_stage"
                    end
                    if ctx.data.woStagePos then
                        Game.GetTeleportationFacility():Teleport(
                            pl,
                            ctx.data.woStagePos,
                            EulerAngles.new(0.0, 0.0, ctx.data.woStageYaw or 0.0)
                        )
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    return "done", "Player returned to woStagePos (separate frame before StageShowcaseVehicle)"
                end
            },
            helpers.waitDelayStep("wait_knobby_player_return", 0.3),
            {
                name = "pose_knobby_wkn_side_profile",
                fn = function(ctx, _)
                    local v = ctx.data.knobbyVeh
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not v or not v:IsAttached() or not garageSys then
                        return "abort", "Missing _wkn Hella before side-profile pose"
                    end
                    garageSys:StageShowcaseVehicle(v, 3, 2, 4.5, 92.0)
                    return "done", "_wkn Hella posed in side-profile at 4.5m with Kit 2"
                end
            },
            helpers.waitDelayStep("wait_knobby_side_profile_render", 2.5),
            helpers.requestScreenshotStep(name, "tsw_hella_knobby_side_profile", { requireCapture = true }),
            {
                name = "pose_knobby_wkn_on_stage",
                fn = function(ctx, _)
                    local v = ctx.data.knobbyVeh
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not v or not v:IsAttached() or not garageSys then
                        return "abort", "Missing _wkn Hella before 3/4 pose"
                    end
                    garageSys:StageShowcaseVehicle(v, 3, 2, 4.9, 122.0)
                    return "done", "_wkn Hella posed dead-center at 4.9m front-side 3/4 with Kit 2"
                end
            },
            helpers.waitDelayStep("wait_knobby_kit2_render", 1.0),
            helpers.requestScreenshotStep(name, "tsw_hella_knobby_physics", { requireCapture = true }),
            {
                name = "verify_knobby_tweakdb_and_mount_asphalt",
                fn = function(ctx, _)
                    local v = ctx.data.knobbyVeh
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if not v or not v:IsAttached() or not garageSys or not driftSys then
                        return "abort", "Missing _wkn Hella or systems for friction verification"
                    end
                    local rec = TweakDB:GetRecord(v:GetRecordID())
                    local knFmap = TweakDB:GetRecord(TweakDBID.new("Cb2079.WheelsFrictionMap_Knobby"))
                    if not knFmap then
                        return "abort", "TweakDB Cb2079.WheelsFrictionMap_Knobby missing!"
                    end
                    local defP = knFmap:DefaultFrictionPreset()
                    if not defP then
                        return "abort", "WheelsFrictionMap_Knobby.DefaultFrictionPreset is nil"
                    end
                    local latM = defP:FrictionLatMultiplier()
                    local longM = defP:FrictionLongMultiplier()
                    if latM > 0.65 or longM > 0.75 then
                        return "abort", string.format("Knobby asphalt friction too high: lat=%.2f long=%.2f", latM, longM)
                    end
                    local knMesh = v:FindComponentByName(CName.new("cb2079_tsw_knob_std_fl"))
                    if not knMesh or not knMesh:IsEnabled() then
                        knMesh = v:FindComponentByName(CName.new("cb2079_tsw_knob_fl"))
                    end
                    if not knMesh or not knMesh:IsEnabled() then
                        return "abort", "Re-summoned Slot 3 knobby mesh is OFF!"
                    end
                    ctx.data.knobbyFricMsg = string.format("WheelsFrictionMap_Knobby OK (lat=%.2f, long=%.2f) + orthogonal knobby mesh ON", latM, longM)
                    -- Align cleanly in the paved street lane (off the curb) and start DriftPhysicsSystem tick loop
                    garageSys:StageShowcaseVehicle(v, 3, -1, 3.6, 0.0)
                    driftSys:EnsureTickLoopStarted()
                    ctx.data.knobbyMountAttempts = 1
                    ctx.data.knobbyMountRet = garageSys:MountPlayerInVehicle(v)
                    return "done", ctx.data.knobbyFricMsg .. "; mounting player on paved road for Layer-B check"
                end
            },
            {
                name = "verify_knobby_layerb_asphalt_active",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.knobbyVeh
                    if not driftSys or not garageSys or not pl or not v then
                        return "abort", "Missing systems for Layer-B asphalt verification"
                    end
                    driftSys:EnsureTickLoopStarted()
                    local mounted = pl:GetMountedVehicle()
                    if mounted and mounted:IsPlayerDriver() and driftSys:IsKnobbyAsphaltTractionReduced() then
                        garageSys:UnmountPlayerFromVehicle(v)
                        return "done", "Layer-B DriftPhysicsSystem.IsKnobbyAsphaltTractionReduced() == true on paved road"
                    end
                    if ctx.stepElapsed > 1.5 and (ctx.data.knobbyMountAttempts or 1) < 2 and v:IsAttached() then
                        ctx.data.knobbyMountAttempts = 2
                        ctx.data.knobbyMountRet = garageSys:MountPlayerInVehicle(v)
                    end
                    if ctx.stepElapsed > 7.5 then
                        local hasM = mounted ~= nil
                        local isDrv = hasM and mounted:IsPlayerDriver() or false
                        local onPav = v:IsOnPavement()
                        local inLane = v:IsInTrafficLane()
                        local inAir = v:IsInAir()
                        local isRed = driftSys:IsKnobbyAsphaltTractionReduced()
                        local vp = v:GetWorldPosition()
                        local kDbg = driftSys:GetKnobbyDebugState()
                        return "abort", string.format(
                            "Layer-B knobby asphalt check timed out: ret=%s mounted=%s isDrv=%s onPav=%s inLane=%s inAir=%s reduced=%s pos=(%.1f,%.1f,%.1f) dbg=[%s]",
                            tostring(ctx.data.knobbyMountRet), tostring(hasM), tostring(isDrv),
                            tostring(onPav), tostring(inLane), tostring(inAir), tostring(isRed),
                            vp.x, vp.y, vp.z, tostring(kDbg)
                        )
                    end
                    return "wait"
                end
            },
            helpers.waitDelayStep("wait_knobby_unmount_settle", 0.7),
            {
                name = "spawn_and_park_ai_slot15_javelina",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local vs = Game.GetVehicleSystem()
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not vs or not pl then return "abort", "Missing systems" end
                    if not ctx.data.spawnedJav then
                        ctx.data.spawnedJav = true
                        garageSys:DespawnShowcaseVehicle(3)
                        stateSys:SetSlotWheelOffset(15, 5)
                        vs:EnablePlayerVehicle("Vehicle.v_sport2_quadra_type66_nomad_player", true, false)
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, TweakDBID.new("Vehicle.v_sport2_quadra_type66_nomad_player"), false)
                        return "wait"
                    end
                    local v = ctx.data.javVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 15 then
                            v = cand
                            ctx.data.javVeh = v
                        else
                            return "wait"
                        end
                    end
                    -- Stand 2.5m beside Slot 15 Javelina until summon AI hits <5m arrival, shuts off, and streams full LOD0 body!
                    local vPos = v:GetWorldPosition()
                    Game.GetTeleportationFacility():Teleport(
                        pl,
                        Vector4.new(vPos.x + 2.5, vPos.y, vPos.z + 0.3, 1.0),
                        EulerAngles.new(0.0, 0.0, ctx.data.woStageYaw or 0.0)
                    )
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y + vel.z * vel.z)
                    if spd < 0.5 then
                        if not ctx.data.javStopT then ctx.data.javStopT = ctx.stepElapsed end
                        if (ctx.stepElapsed - ctx.data.javStopT) >= 0.45 and ctx.stepElapsed >= 0.8 then
                            if stateSys:GetSlotWheelOffset(15) ~= 5 then
                                return "abort", "Slot 15 Javelina wheel_offset did not persist"
                            end
                            return "done", string.format("Slot 15 Javelina summon AI parked & body streamed (spd=%.2f)", spd)
                        end
                    else
                        ctx.data.javStopT = nil
                    end
                    return "wait"
                end
            },
            {
                name = "return_stage_javelina",
                fn = function(ctx, _)
                    local v = ctx.data.javVeh
                    local pl = Game.GetPlayer()
                    if not v or not v:IsAttached() or not pl then
                        return "abort", "Missing Slot 15 Javelina or player before return_stage"
                    end
                    if ctx.data.woStagePos then
                        Game.GetTeleportationFacility():Teleport(
                            pl,
                            ctx.data.woStagePos,
                            EulerAngles.new(0.0, 0.0, ctx.data.woStageYaw or 0.0)
                        )
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    return "done", "Player returned to woStagePos (separate frame before Javelina pose)"
                end
            },
            helpers.waitDelayStep("wait_javelina_player_return", 0.3),
            {
                name = "pose_javelina_on_stage",
                fn = function(ctx, _)
                    local v = ctx.data.javVeh
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not v or not v:IsAttached() or not garageSys then
                        return "abort", "Missing Slot 15 Javelina before pose"
                    end
                    garageSys:StageShowcaseVehicle(v, 15, -1, 4.8, 132.0)
                    garageSys:ApplyWheelStanceToVehicle(v, 0, 5)
                    return "done", "Slot 15 Javelina posed dead-center at 4.8m front-3/4 with +5 (+60mm) offset"
                end
            },
            helpers.waitDelayStep("wait_javelina_render", 1.2),
            helpers.requestScreenshotStep(name, "wo_javelina_poke_p5", { requireCapture = true }),
            {
                name = "cleanup_wo_tsw_scenario",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if garageSys then
                        garageSys:DespawnShowcaseVehicle(3)
                        garageSys:DespawnShowcaseVehicle(15)
                    end
                    if stateSys then
                        stateSys:ResetSlotCustomFacts(3)
                        stateSys:SetSlotWheelOffset(15, 0)
                    end
                    ctx.data.veh = nil
                    ctx.data.knobbyVeh = nil
                    ctx.data.javVeh = nil
                    return "done", "Cleaned up wheel offset & tire sidewall scenario and despawned Slot 3 + Slot 15"
                end
            },
            helpers.waitDelayStep("wait_post_wo_tsw", 0.8)
        }
    end)

end
