-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (pursuit_and_cyberware)
-- Loaded via loadfile("scenarios/pursuit_and_cyberware.lua") by scenarios.lua.

return function(register, shared)
    local assertTrue = shared.assertTrue

    register("pursuit_hud_roadblock_spikes", function(helpers, params)
        local name = "pursuit_hud_roadblock_spikes"
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.6),
            {
                name = "prepare_pursuit_stage",
                fn = function(_, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not stateSys or not garageSys then
                        return "abort", "Missing StateSystem or GarageTuningSystem"
                    end
                    stateSys:EnsureInitialized()
                    stateSys:ResetSlotCustomFacts(3)
                    stateSys:SetSlotTireSidewall(3, 0)
                    local prevSys = Game.GetScriptableSystemsContainer():Get("PreventionSystem")
                    if prevSys and prevSys:GetHeatStageAsInt() > 0 then
                        local deesc = PreventionForceDeescalateRequest.new()
                        deesc.fakeBlinkingDuration = 0.0
                        deesc.telemetryInfo = "Cb2079PursuitPreReset"
                        prevSys:QueueRequest(deesc)
                    end
                    if not garageSys:PrepareShowcaseStage() then
                        return "abort", "PrepareShowcaseStage() failed for pursuit_hud_roadblock_spikes"
                    end
                    garageSys:SetShowcaseTime(16, 30)
                    return "done", "Prepared verified city road stage at 16:30"
                end
            },
            helpers.waitDelayStep("wait_stage_stream", 1.2),
            {
                name = "setup_pursuit_stage_and_spawn_car",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if not stateSys or not garageSys or not pursuitSys or not driftSys then
                        return "abort", "Missing required systems for pursuit_hud_roadblock_spikes"
                    end
                    if not ctx.data.inited then
                        ctx.data.inited = true
                        if not garageSys:SpawnBeaterForShowcase(3) then
                            return "abort", "SpawnBeaterForShowcase(3) failed"
                        end
                        return "wait"
                    end
                    local v = ctx.data.normalVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 3 then
                            v = cand
                            ctx.data.normalVeh = v
                            garageSys:StageShowcaseVehicle(v, 3, 0, 5.0, 0.0)
                            v:ForceBrakesUntilStoppedOrFor(1.5)
                            garageSys:MountPlayerInVehicle(v)
                            driftSys:EnsureTickLoopStarted()
                            return "wait"
                        end
                        return "wait"
                    end
                    if not v:IsPlayerMounted() then
                        garageSys:MountPlayerInVehicle(v)
                        return "wait"
                    end
                    if pursuitSys:IsPlayerVehicleSpikeProof(v) then
                        return "abort", "Normal tire Hella unexpectedly flagged spike-proof"
                    end
                    return "done", "Mounted normal-tire Hella on verified city road"
                end
            },
            helpers.waitDelayStep("wait_after_mount", 0.6),
            {
                name = "trigger_heat2_and_verify_pursuit_hud",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local hudSys = helpers.getSystem("Edgerunners2079HudSystem")
                    local prevSys = Game.GetScriptableSystemsContainer():Get("PreventionSystem")
                    if not pursuitSys or not hudSys or not prevSys then
                        return "abort", "Missing pursuit/hud/prevention system"
                    end
                    if not ctx.data.heatQueued then
                        ctx.data.heatQueued = true
                        pursuitSys:TriggerWantedLevelForTest(2)
                        return "wait"
                    end
                    if not pursuitSys:IsPursuitActive() or not hudSys:IsPursuitHudVisible() then
                        if ctx.stepElapsed > 10.0 then
                            return "abort", string.format("Pursuit HUD did not activate: heat=%d active=%s hudVis=%s hudAtt=%s pRoot=%s state=%d gate=[%s]", prevSys:GetHeatStageAsInt(), tostring(pursuitSys:IsPursuitActive()), tostring(hudSys:IsPursuitHudVisible()), tostring(hudSys:IsOverlayAttached()), tostring(hudSys:IsPursuitRootDefined()), pursuitSys:GetPursuitStateInt(), pursuitSys:GetHudGateDebug())
                        end
                        return "wait"
                    end
                    if not ctx.data.recordedInfractions then
                        ctx.data.recordedInfractions = true
                        pursuitSys:RecordInfraction("SPEEDING", 500)
                        pursuitSys:RecordInfraction("DAMAGE TO PROPERTY", 1250)
                        pursuitSys:RecordInfraction("RAMMING NCPD", 2500)
                        return "wait"
                    end
                    local op = hudSys:GetPursuitHudOpacity()
                    local infr = pursuitSys:GetInfractionsCount()
                    local cost = pursuitSys:GetCostToState()
                    local bounty = pursuitSys:GetBounty()
                    if op < 0.95 then
                        return "abort", string.format("Pursuit HUD opacity too low: %.2f", op)
                    end
                    if infr < 3 or cost < 4250 or bounty <= cost then
                        return "abort", string.format("Infraction/Cost/Bounty mismatch: infr=%d cost=%d bounty=%d", infr, cost, bounty)
                    end
                    return "done", string.format("Pursuit HUD visible (op=%.2f) header='%s' infr=%d cost=$%d bounty=$%d", op, hudSys:GetPursuitHeaderText(), infr, cost, bounty)
                end
            },
            helpers.waitDelayStep("wait_pursuit_hud_render", 0.6),
            helpers.requestScreenshotStep(name, "pursuit_hud_active", { requireCapture = true }),
            {
                name = "spawn_dynamic_roadblock_and_stage_view",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local v = ctx.data.normalVeh
                    if not pursuitSys or not v or not v:IsAttached() then
                        return "abort", "Missing pursuitSys or mounted car"
                    end
                    if pursuitSys:GetActiveSpikeStripCount() < 1 then
                        if not pursuitSys:IsRoadblockSpawnPending() then
                            ctx.data.rbAttempts = (ctx.data.rbAttempts or 0) + 1
                            if ctx.data.rbAttempts > 5 then
                                return "abort", "SpawnRoadblockForTest failed after 5 attempts"
                            end
                            local reqId = pursuitSys:SpawnRoadblockForTest(22.0, 75.0)
                            if reqId == 0 then
                                return "abort", "SpawnRoadblockForTest returned requestID=0"
                            end
                        end
                        return "wait"
                    end
                    -- Cruiser & 3D spike strip are already placed broadside 16m directly ahead of player car (no long teleport fade!)
                    local c = pursuitSys:GetActiveSpikeStripCenter(0)
                    local vFwd = v:GetWorldForward()
                    local fLen = math.sqrt(vFwd.x * vFwd.x + vFwd.y * vFwd.y)
                    local fx = fLen > 0.001 and (vFwd.x / fLen) or 0.0
                    local fy = fLen > 0.001 and (vFwd.y / fLen) or 1.0
                    ctx.data.stripCenter = { x = c.x, y = c.y, z = c.z }
                    ctx.data.stripNorm = { x = fx, y = fy }
                    ctx.data.approachYaw = math.deg(math.atan2(fy, fx)) - 90.0
                    v:ForceBrakesUntilStoppedOrFor(0.5)
                    return "done", string.format("Roadblock spawned 16m ahead (activeStrips=%d, side=%.0f, center=%.1f,%.1f,%.1f)", pursuitSys:GetActiveSpikeStripCount(), pursuitSys:GetActiveSpikeStripSideSign(0), c.x, c.y, c.z)
                end
            },
            helpers.waitDelayStep("wait_roadblock_visual_settle", 1.5),
            helpers.requestScreenshotStep(name, "roadblock_spike_strip_3d", { requireCapture = true }),
            {
                name = "drive_normal_car_across_spike_strip",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local v = ctx.data.normalVeh
                    if not pursuitSys or not v or not v:IsAttached() then
                        return "abort", "Missing pursuitSys or normalVeh"
                    end
                    if not ctx.data.driveStripRefreshed then
                        ctx.data.driveStripRefreshed = true
                        if pursuitSys:GetActiveSpikeStripCount() >= 1 then
                            local cLive = pursuitSys:GetActiveSpikeStripCenter(0)
                            ctx.data.stripCenter = { x = cLive.x, y = cLive.y, z = cLive.z }
                        end
                    end
                    local c = ctx.data.stripCenter
                    local n = ctx.data.stripNorm
                    local yaw = ctx.data.approachYaw or 0.0
                    -- Smooth real-time 4.5 m/s roll right across the spike strip (stop immediately on puncture so car stays upright!)
                    local dist = -3.8 + (ctx.stepElapsed * 4.5)
                    if dist <= 4.2 then
                        local pos = Vector4.new(c.x + n.x * dist, c.y + n.y * dist, c.z + 0.18, 1.0)
                        Game.GetTeleportationFacility():Teleport(v, pos, EulerAngles.new(0.0, 0.0, yaw))
                    end
                    local hits = pursuitSys:GetSpikeStripsHitCount()
                    local popped = pursuitSys:GetBrokenTiresPoppedCount()
                    if hits >= 1 and popped >= 1 then
                        ctx.data.poppedBeforeKnobby = popped
                        v:ForceBrakesUntilStoppedOrFor(3.0)
                        return "done", string.format("Swept OBB punctured normal tires! hits=%d popped=%d dbg=[%s] ticker='%s'", hits, popped, pursuitSys:GetLastTireToggleDebug(), pursuitSys:GetLastTickerText())
                    end
                    if ctx.stepElapsed > 3.5 then
                        return "abort", string.format("Normal car crossed strip without puncture (hits=%d popped=%d activeStrips=%d tireDbg=[%s])", hits, popped, pursuitSys:GetActiveSpikeStripCount(), pursuitSys:GetLastTireToggleDebug())
                    end
                    return "wait"
                end
            },
            helpers.waitDelayStep("wait_flat_tire_render", 0.9),
            helpers.requestScreenshotStep(name, "spike_strip_flat_tire", { requireCapture = true }),
            {
                name = "verify_knobby_spike_immunity",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local kv = ctx.data.normalVeh
                    if not stateSys or not garageSys or not pursuitSys or not kv or not kv:IsAttached() then
                        return "abort", "Missing systems or mounted vehicle for knobby immunity test"
                    end
                    if not ctx.data.equippedKnobbies then
                        ctx.data.equippedKnobbies = true
                        stateSys:SetSlotTireSidewall(3, 3)
                        garageSys:ApplyPersistedSlotCustomizations(kv)
                        if not pursuitSys:IsPlayerVehicleSpikeProof(kv) then
                            return "abort", "Knobby-equipped Slot 3 Hella not recognized as spike-proof"
                        end
                        return "wait"
                    end
                    -- Reuse existing active roadblock strip (resetting its poppedMask) or spawn one if pruned!
                    local curStrips = pursuitSys:GetActiveSpikeStripCount()
                    if curStrips < 1 then
                        if not pursuitSys:IsRoadblockSpawnPending() then
                            ctx.data.kRbAttempts = (ctx.data.kRbAttempts or 0) + 1
                            if ctx.data.kRbAttempts > 5 then
                                return "abort", "Knobby roadblock spawn failed after 5 attempts"
                            end
                            pursuitSys:SpawnRoadblockForTest(22.0, 75.0)
                        end
                        return "wait"
                    end
                    if not ctx.data.kStripReset then
                        ctx.data.kStripReset = true
                        pursuitSys:ResetActiveSpikeStripsForTest()
                        ctx.data.kCrossStart = ctx.stepElapsed
                        local c0 = pursuitSys:GetActiveSpikeStripCenter(0)
                        ctx.data.kCenter = { x = c0.x, y = c0.y, z = c0.z }
                        return "wait"
                    end
                    local c = ctx.data.kCenter or ctx.data.stripCenter
                    local n = ctx.data.stripNorm
                    local yaw = ctx.data.approachYaw or 0.0
                    local kElapsed = ctx.stepElapsed - (ctx.data.kCrossStart or ctx.stepElapsed)
                    local dist = -3.8 + (kElapsed * 4.5)
                    if dist <= 4.2 then
                        Game.GetTeleportationFacility():Teleport(kv, Vector4.new(c.x + n.x * dist, c.y + n.y * dist, c.z + 0.22, 1.0), EulerAngles.new(0.0, 0.0, yaw))
                    end
                    local poppedNow = pursuitSys:GetBrokenTiresPoppedCount()
                    local poppedBefore = ctx.data.poppedBeforeKnobby or 0
                    if poppedNow > poppedBefore then
                        return "abort", string.format("Knobby-equipped vehicle suffered a flat tire! popped=%d->%d", poppedBefore, poppedNow)
                    end
                    local defl = pursuitSys:GetSpikeStripsDeflectedCount()
                    if defl >= 1 then
                        return "done", string.format("Off-Road Knobbies rolled over spikes with 0 new punctures! deflected=%d ticker='%s'", defl, pursuitSys:GetLastTickerText())
                    end
                    if kElapsed > 3.5 then
                        return "abort", string.format("Knobby car crossed strip without triggering deflection (activeStrips=%d)", curStrips)
                    end
                    return "wait"
                end
            },
            {
                name = "evade_and_verify_summary_and_facts",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local hudSys = helpers.getSystem("Edgerunners2079HudSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local prevSys = Game.GetScriptableSystemsContainer():Get("PreventionSystem")
                    if not pursuitSys or not hudSys or not stateSys or not prevSys then
                        return "abort", "Missing systems for evade check"
                    end
                    if not ctx.data.deescSent or (prevSys:GetHeatStageAsInt() > 0 and ctx.stepElapsed > (ctx.data.lastDeescT or 0.0) + 1.0) then
                        ctx.data.deescSent = true
                        ctx.data.lastDeescT = ctx.stepElapsed
                        pursuitSys:ClearWantedLevelForTest()
                        return "wait"
                    end
                    if not hudSys:GetPursuitSummaryVisible() then
                        return "wait"
                    end
                    local bestB = stateSys:GetFact(CName.new("cb2079_best_pursuit_bounty"))
                    local totInfr = stateSys:GetFact(CName.new("cb2079_total_infractions"))
                    if bestB <= 0 or totInfr <= 0 then
                        return "abort", string.format("Pursuit facts did not persist: bestBounty=%d totalInfr=%d", bestB, totInfr)
                    end
                    return "done", string.format("PURSUIT EVADED summary visible! bestBounty=$%d totalInfr=%d header='%s'", bestB, totInfr, hudSys:GetPursuitHeaderText())
                end
            },
            {
                name = "cleanup_pursuit_scenario",
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if stateSys then
                        stateSys:ResetSlotCustomFacts(3)
                    end
                    if garageSys then
                        garageSys:DespawnShowcaseVehicle(3)
                    end
                    ctx.data.normalVeh = nil
                    ctx.data.knobbyVeh = nil
                    return "done", "Cleaned up pursuit_hud_roadblock_spikes"
                end
            },
            helpers.waitDelayStep("wait_post_pursuit", 0.8)
        }
    end)

    register("police_db_and_chase_cam", function(helpers, params)
        local name = "police_db_and_chase_cam"
        return {
            helpers.waitGameplayReadyStep("wait_gameplay_ready"),
            {
                name = "stage_car_and_clear_police_db",
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if not stateSys or not garageSys or not pursuitSys or not driftSys then
                        return "abort", "Missing required systems for police_db_and_chase_cam"
                    end
                    local pl = Game.GetPlayer()
                    if pl then
                        local op = pl:GetWorldPosition()
                        ctx.data.savedPos = Vector4.new(op.x, op.y, op.z, 1.0)
                        ctx.data.savedYaw = pl:GetWorldYaw()
                    end
                    pursuitSys:ClearWantedLevelForTest()
                    stateSys:ClearPoliceDbForTest()
                    if stateSys:IsChaseCamAutoFollow() or driftSys:IsChaseCamAssistEnabled() then
                        return "abort", string.format("Expected NFS Chase Cam default OFF! state=%s drift=%s", tostring(stateSys:IsChaseCamAutoFollow()), tostring(driftSys:IsChaseCamAssistEnabled()))
                    end
                    if (not stateSys:IsUnlimitedNosEnabled()) or (not driftSys:IsUnlimitedNosActive()) then
                        return "abort", string.format("Expected Unlimited NOS default ON! state=%s drift=%s", tostring(stateSys:IsUnlimitedNosEnabled()), tostring(driftSys:IsUnlimitedNosActive()))
                    end
                    stateSys:ResetSlotCustomFacts(3)
                    if not garageSys:PrepareShowcaseStage() then
                        return "abort", "PrepareShowcaseStage() failed"
                    end
                    garageSys:SetShowcaseTime(14, 0)
                    driftSys:EnsureTickLoopStarted()
                    return "done", "Police DB cleared, verified defaults (Chase Cam=OFF, Unlimited NOS=ON), showcase road staged"
                end
            },
            helpers.waitDelayStep("wait_stage_stream", 1.2),
            {
                name = "spawn_mount_hella_and_run_pursuit",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    if not stateSys or not garageSys or not pursuitSys then return "abort", "Missing refs" end
                    if not ctx.data.spawned then
                        ctx.data.spawned = true
                        if not garageSys:SpawnBeaterForShowcase(3) then
                            return "abort", "SpawnBeaterForShowcase(3) failed"
                        end
                        return "wait"
                    end
                    if not ctx.data.mounted then
                        local v = garageSys:GetLastAttachedVehicle()
                        if v and v:IsAttached() and stateSys:GetSlotForRecord(v:GetRecordID()) == 3 then
                            ctx.data.veh = v
                            garageSys:StageShowcaseVehicle(v, 3, 0, 5.0, 0.0)
                            v:ForceBrakesUntilStoppedOrFor(1.5)
                            garageSys:MountPlayerInVehicle(v)
                            ctx.data.mounted = true
                            ctx.data.mountTime = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.mountTime or 0.0)) < 1.0 then
                        return "wait"
                    end
                    if not ctx.data.wantedSent then
                        ctx.data.wantedSent = true
                        pursuitSys:TriggerWantedLevelForTest(3)
                        return "wait"
                    end
                    if not pursuitSys:IsPursuitActive() then
                        return "wait"
                    end
                    -- Record distinct typed infractions + speed sample during live pursuit
                    pursuitSys:RecordInfractionTyped(0, "SPEEDING", 500)
                    pursuitSys:RecordInfractionTyped(1, "EXCESSIVE SPEEDING", 1500)
                    pursuitSys:RecordInfractionTyped(2, "RECKLESS DRIVING", 1000)
                    pursuitSys:RecordInfractionTyped(3, "DAMAGE TO PROPERTY", 1250)
                    pursuitSys:RecordInfractionTyped(3, "PROPERTY IMPACT", 750)
                    pursuitSys:RecordInfractionTyped(5, "RAMMING NCPD", 2500)
                    pursuitSys:RecordInfractionTyped(8, "ROADBLOCK BREACHED", 3000)
                    pursuitSys:RecordSpeedSampleForTest(128)
                    return "done", string.format("Live pursuit active: cost=$%d bounty=$%d infr=%d", pursuitSys:GetCostToState(), pursuitSys:GetBounty(), pursuitSys:GetInfractionsCount())
                end
            },
            {
                name = "evade_and_verify_police_db_persistence",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local prevSys = Game.GetScriptableSystemsContainer():Get("PreventionSystem")
                    if not stateSys or not pursuitSys or not prevSys then return "abort", "Missing refs" end
                    if not ctx.data.evadeSent or (prevSys:GetHeatStageAsInt() > 0 and ctx.stepElapsed > (ctx.data.lastEvadeT or 0.0) + 1.0) then
                        ctx.data.evadeSent = true
                        ctx.data.lastEvadeT = ctx.stepElapsed
                        pursuitSys:ClearWantedLevelForTest()
                        return "wait"
                    end
                    if pursuitSys:IsPursuitActive() or prevSys:GetHeatStageAsInt() > 0 then
                        return "wait"
                    end
                    local tot = stateSys:GetDbPursuitsTotal()
                    local esc = stateSys:GetDbPursuitsEscaped()
                    local cost = stateSys:GetDbTotalCost()
                    local bnt = stateSys:GetDbTotalBounty()
                    local mph = stateSys:GetDbTopSpeedMph()
                    local heat = stateSys:GetDbPeakHeat()
                    local propCnt = stateSys:GetViolationCount(3)
                    local propFine = stateSys:GetViolationTotalFine(3)
                    local warrant = stateSys:GetWarrantStandingTitle()
                    local caseCnt = stateSys:GetPursuitCaseCount()
                    local c0Cost = stateSys:GetPursuitCaseCost(0)
                    local c0Inf = stateSys:GetPursuitCaseInf(0)
                    if tot < 1 or esc < 1 or cost < 10500 or bnt <= 10500 or mph < 128 or heat < 3 then
                        return "abort", string.format("Police DB summary mismatch: tot=%d esc=%d cost=%d bnt=%d mph=%d heat=%d", tot, esc, cost, bnt, mph, heat)
                    end
                    if propCnt ~= 2 or propFine ~= 2000 then
                        return "abort", string.format("Property damage reconciliation failed: cnt=%d fine=%d (expected 2 / 2000)", propCnt, propFine)
                    end
                    if warrant == "CLEAN RECORD" or caseCnt < 1 or c0Cost < 10500 or c0Inf < 7 then
                        return "abort", string.format("Warrant/Case #1 mismatch: warrant='%s' cases=%d c0Cost=%d c0Inf=%d", tostring(warrant), caseCnt, c0Cost, c0Inf)
                    end
                    return "done", string.format("Police DB persisted! tot=%d esc=%d cost=$%d bnt=$%d mph=%d warrant='%s' cases=%d", tot, esc, cost, bnt, mph, tostring(warrant), caseCnt)
                end
            },
            {
                name = "open_ecu_verify_chase_toggle_and_rap_sheet_tab",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local v = ctx.data.veh
                    if not stateSys or not garageSys or not driftSys or not uiSys or not v or not v:IsAttached() then
                        return "abort", "Missing refs for ECU Rap Sheet check"
                    end
                    if not ctx.data.ecuUnmounted then
                        ctx.data.ecuUnmounted = true
                        garageSys:UnmountPlayerFromVehicle(v)
                        ctx.data.unmountT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.unmountT or 0.0)) < 0.8 then
                        return "wait"
                    end
                    if not ctx.data.ecuOpened then
                        ctx.data.ecuOpened = true
                        if not uiSys:OpenEcuLaptopForVehicle(v) then
                            return "abort", "OpenEcuLaptopForVehicle failed"
                        end
                        return "wait"
                    end
                    if not uiSys:HasActiveEcuController() then
                        return "wait"
                    end
                    -- Toggle NFS Chase Cam ON -> OFF -> ON via ECU Tab 0 action 31 (starts OFF by default!)
                    if stateSys:IsChaseCamAutoFollow() or driftSys:IsChaseCamAssistEnabled() then
                        return "abort", "Chase Cam was unexpectedly ON before ECU toggle"
                    end
                    if not uiSys:InvokeEcuAction(31, 0, 0) then
                        return "abort", "ECU Chase Cam toggle ON (action 31) failed"
                    end
                    if not stateSys:IsChaseCamAutoFollow() or not driftSys:IsChaseCamAssistEnabled() then
                        return "abort", "Chase Cam remained OFF after ECU toggle ON"
                    end
                    if not uiSys:InvokeEcuAction(31, 0, 0) then
                        return "abort", "ECU Chase Cam toggle OFF (action 31) failed"
                    end
                    if stateSys:IsChaseCamAutoFollow() or driftSys:IsChaseCamAssistEnabled() then
                        return "abort", "Chase Cam remained ON after ECU toggle OFF"
                    end
                    if not uiSys:InvokeEcuAction(31, 0, 0) then
                        return "abort", "ECU Chase Cam re-enable ON (action 31) failed"
                    end
                    if not stateSys:IsChaseCamAutoFollow() or not driftSys:IsChaseCamAssistEnabled() then
                        return "abort", "Chase Cam remained OFF after ECU re-enable ON"
                    end
                    -- Toggle Unlimited NOS OFF -> ON via ECU Tab 0 action 56 (starts ON by default!)
                    if not stateSys:IsUnlimitedNosEnabled() or not driftSys:IsUnlimitedNosActive() then
                        return "abort", "Unlimited NOS was unexpectedly OFF before ECU action 56"
                    end
                    if not uiSys:InvokeEcuAction(56, 0, 0) then
                        return "abort", "ECU Unlimited NOS toggle OFF (action 56) failed"
                    end
                    if stateSys:IsUnlimitedNosEnabled() or driftSys:IsUnlimitedNosActive() then
                        return "abort", "Unlimited NOS remained ON after ECU action 56 OFF"
                    end
                    if not uiSys:InvokeEcuAction(56, 0, 0) then
                        return "abort", "ECU Unlimited NOS toggle ON (action 56) failed"
                    end
                    if not stateSys:IsUnlimitedNosEnabled() or not driftSys:IsUnlimitedNosActive() then
                        return "abort", "Unlimited NOS remained OFF after ECU action 56 ON"
                    end
                    -- Switch to ECU Tab 3 ([3] RAP SHEET)
                    if not uiSys:InvokeEcuAction(1, 3, 0) then
                        return "abort", "ECU switch to Tab 3 (RAP SHEET) failed"
                    end
                    local tab = uiSys:GetEcuActiveTab()
                    local vis = uiSys:IsEcuRootVisible()
                    local op = uiSys:GetEcuRootOpacity()
                    local ch = uiSys:GetEcuChildCount()
                    if tab ~= 3 or not vis or op < 0.9 or ch < 25 then
                        return "abort", string.format("ECU Tab 3 render assert failed: tab=%d vis=%s op=%.2f children=%d", tab, tostring(vis), op, ch)
                    end
                    return "done", string.format("ECU Chase Cam (31) & Unlimited NOS (56) toggles OK; Tab 3 RAP SHEET rendered (vis=true op=%.2f children=%d)", op, ch)
                end
            },
            helpers.waitDelayStep("wait_ecu_rap_sheet_frame", 0.6),
            helpers.requestScreenshotStep(name, "ecu_rap_sheet_tab", { requireCapture = true }),
            {
                name = "close_ecu_and_verify_tweakdb_camera_and_chase_cam_driving",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.veh
                    if not uiSys or not garageSys or not driftSys or not v or not v:IsAttached() then
                        return "abort", "Missing refs for Chase Cam driving check"
                    end
                    if not ctx.data.ecuClosed then
                        ctx.data.ecuClosed = true
                        uiSys:CloseEcuLaptop()
                        -- Verify live TweakDB camera flats
                        local defCoef = TweakDB:GetFlat("Camera.VehicleTPP_DefaultParams.drivingDirectionCompensationSpeedCoef")
                        local defAuto = TweakDB:GetFlat("Camera.VehicleTPP_DefaultParams.autoCenterSpeed")
                        local wideCoef = TweakDB:GetFlat("Cb2079.Camera_CarbonWide.drivingDirectionCompensationSpeedCoef")
                        local fppT = TweakDB:GetFlat("fppCameraParamSets.Vehicle.headingResetTimeout")
                        if math.abs((tonumber(defCoef) or 0) - 2.0) > 0.05
                            or math.abs((tonumber(defAuto) or 0) - 14.0) > 0.1
                            or math.abs((tonumber(wideCoef) or 0) - 2.0) > 0.05
                            or math.abs((tonumber(fppT) or 0) - 0.25) > 0.02 then
                            return "abort", string.format("TweakDB camera flat mismatch: defCoef=%s defAuto=%s wideCoef=%s fppT=%s", tostring(defCoef), tostring(defAuto), tostring(wideCoef), tostring(fppT))
                        end
                        garageSys:MountPlayerInVehicle(v)
                        ctx.data.remountT = ctx.stepElapsed
                        ctx.data.srBefore = driftSys:GetChaseCamSoftResetCount()
                        return "wait"
                    end
                    local elapsedDrive = ctx.stepElapsed - (ctx.data.remountT or 0.0)
                    if elapsedDrive < 0.8 then
                        return "wait"
                    end
                    if not ctx.data.tppSent then
                        ctx.data.tppSent = true
                        pcall(function()
                            local pl = Game.GetPlayer()
                            if pl then
                                local ce = vehicleRequestCameraPerspectiveEvent.new()
                                ce.cameraPerspective = vehicleCameraPerspective.TPPMedium
                                pl:QueueEvent(ce)
                            end
                        end)
                    end
                    -- Apply gentle forward + turning impulse so speed >= 1.5 m/s in TPP
                    local fwd = v:GetWorldForward()
                    local right = v:GetWorldRight()
                    local imp = PhysicalImpulseEvent.new()
                    imp.radius = 2.0
                    local vp = v:GetWorldPosition()
                    imp.worldPosition = Vector3.new(vp.x, vp.y, vp.z + 0.35)
                    imp.worldImpulse = Vector3.new((fwd.x * 1600.0) + (right.x * 350.0), (fwd.y * 1600.0) + (right.y * 350.0), 0.0)
                    v:QueueEvent(imp)
                    local srNow = driftSys:GetChaseCamSoftResetCount()
                    if srNow > (ctx.data.srBefore or 0) + 1 then
                        return "done", string.format("TweakDB camera flats verified & NFS Chase Cam soft-reset active (%d -> %d)", ctx.data.srBefore or 0, srNow)
                    end
                    if elapsedDrive > 6.0 then
                        return "abort", string.format("Chase Cam soft-reset did not increment while driving in TPP (before=%d now=%d)", ctx.data.srBefore or 0, srNow)
                    end
                    return "wait"
                end
            },
            helpers.requestScreenshotStep(name, "nfs_chase_cam_driving", { requireCapture = true }),
            {
                name = "verify_manual_cam_grace_window",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if not driftSys then return "abort", "Missing DriftPhysicsSystem" end
                    if not ctx.data.graceTriggered then
                        ctx.data.graceTriggered = true
                        driftSys:NotifyManualCamInputForTest()
                        ctx.data.graceStartT = ctx.stepElapsed
                        ctx.data.srAtGrace = driftSys:GetChaseCamSoftResetCount()
                        local rem = driftSys:GetChaseCamManualGraceRemaining()
                        if rem <= 0.1 then
                            return "abort", string.format("Manual cam grace remaining too low: %.3f", rem)
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.graceStartT or 0.0)) < 0.25 then
                        return "wait"
                    end
                    local srAfter = driftSys:GetChaseCamSoftResetCount()
                    if srAfter ~= (ctx.data.srAtGrace or 0) then
                        return "abort", string.format("Soft-reset fired during 0.45s manual cam grace (%d -> %d)", ctx.data.srAtGrace or 0, srAfter)
                    end
                    return "done", string.format("0.45s manual free-look grace paused soft-reset cleanly (count stayed %d)", srAfter)
                end
            },
            {
                name = "teleport_to_h10_and_open_browser_ncpd_db_tab",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local pl = Game.GetPlayer()
                    if not garageSys or not uiSys or not pl then return "abort", "Missing refs" end
                    if not ctx.data.h10Moved then
                        ctx.data.h10Moved = true
                        if ctx.data.veh and ctx.data.veh:IsAttached() then
                            garageSys:UnmountPlayerFromVehicle(ctx.data.veh)
                        end
                        garageSys:DespawnShowcaseVehicle(3)
                        ctx.data.veh = nil
                        local h10Pos = Vector4.new(-1382.20, 1270.59, 123.06, 1.0)
                        Game.GetTeleportationFacility():Teleport(pl, h10Pos, EulerAngles.new(0.0, 0.0, 0.0))
                        ctx.data.h10T = ctx.stepElapsed
                        return "wait"
                    end
                    local el = ctx.stepElapsed - (ctx.data.h10T or 0.0)
                    if el < 1.8 then
                        return "wait"
                    end
                    if not ctx.data.zoomedIn then
                        if uiSys:SetApartmentComputerZoomForTest(true) then
                            ctx.data.zoomedIn = true
                            ctx.data.zoomT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.zoomT or 0.0)) < 0.9 then
                        return "wait"
                    end
                    if not ctx.data.browserOpened then
                        if uiSys:OpenApartmentBrowserShopForTest() then
                            ctx.data.browserOpened = true
                            ctx.data.openT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if not uiSys:HasActiveBrowserShop() then
                        return "wait"
                    end
                    if not ctx.data.tab3Checked then
                        local stateSysB = helpers.getSystem("Edgerunners2079StateSystem")
                        if not uiSys:SelectBrowserShopTab(3) then
                            return "abort", "SelectBrowserShopTab(3) failed"
                        end
                        if not uiSys:InvokeBrowserShopAction(38, 0, 0) then
                            return "abort", "Browser Tab 3 Unlimited NOS toggle OFF (action 38) failed"
                        end
                        if stateSysB and stateSysB:IsUnlimitedNosEnabled() then
                            return "abort", "Unlimited NOS remained ON after Browser action 38 OFF"
                        end
                        if not uiSys:InvokeBrowserShopAction(38, 0, 0) then
                            return "abort", "Browser Tab 3 Unlimited NOS toggle ON (action 38) failed"
                        end
                        if stateSysB and (not stateSysB:IsUnlimitedNosEnabled()) then
                            return "abort", "Unlimited NOS remained OFF after Browser action 38 ON"
                        end
                        ctx.data.tab3Checked = true
                        return "wait"
                    end
                    if not ctx.data.tab4Selected then
                        if not uiSys:SelectBrowserShopTab(4) then
                            return "abort", "SelectBrowserShopTab(4) failed"
                        end
                        ctx.data.tab4Selected = true
                        return "wait"
                    end
                    local tab = uiSys:GetBrowserShopActiveTab()
                    local vis = uiSys:IsBrowserShopRootVisible()
                    local op = uiSys:GetBrowserShopRootOpacity()
                    local ch = uiSys:GetBrowserShopChildCount()
                    if tab ~= 4 or not vis or op < 0.9 or ch < 25 then
                        return "abort", string.format("Browser Tab 4 render assert failed: tab=%d vis=%s op=%.2f children=%d", tab, tostring(vis), op, ch)
                    end
                    return "done", string.format("Apartment Browser Tab 4 [NCPD DB] rendered inside fullscreen H10 monitor (vis=true op=%.2f children=%d)", op, ch)
                end
            },
            helpers.waitDelayStep("wait_browser_ncpd_db_frame", 0.8),
            helpers.requestScreenshotStep(name, "browser_ncpd_db_tab", { requireCapture = true }),
            {
                name = "exit_h10_computer_zoom",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if uiSys then
                        uiSys:SetApartmentComputerZoomForTest(false)
                    end
                    return "done", "Requested exit from H10 computer zoom"
                end
            },
            helpers.waitDelayStep("wait_exit_computer_zoom", 0.9),
            {
                name = "cleanup_police_db_and_chase_cam",
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local pl = Game.GetPlayer()
                    if pursuitSys then
                        pursuitSys:ClearWantedLevelForTest()
                    end
                    if stateSys then
                        stateSys:ResetSlotCustomFacts(3)
                        stateSys:SetChaseCamAutoFollow(false)
                        stateSys:SetUnlimitedNosEnabled(true)
                    end
                    if pl and ctx.data.savedPos then
                        Game.GetTeleportationFacility():Teleport(pl, ctx.data.savedPos, EulerAngles.new(0.0, 0.0, ctx.data.savedYaw or 0.0))
                    end
                    return "done", "Cleared wanted level and restored player position"
                end
            },
            helpers.waitDelayStep("wait_post_police_db", 3.0)
        }
    end)

    register("cyberware_barrier_hop_and_spike_reflex", function(helpers, params)
        local name = "cyberware_barrier_hop_and_spike_reflex"
        return {
            helpers.waitGameplayReadyStep("wait_gameplay_ready"),
            {
                name = "stage_road_and_mount_hella",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if not stateSys or not garageSys or not pursuitSys or not driftSys then
                        return "abort", "Missing required systems for cyberware_barrier_hop_and_spike_reflex"
                    end
                    if not ctx.data.staged then
                        ctx.data.staged = true
                        local pl = Game.GetPlayer()
                        if pl then
                            local op = pl:GetWorldPosition()
                            ctx.data.savedPos = Vector4.new(op.x, op.y, op.z, 1.0)
                            ctx.data.savedYaw = pl:GetWorldYaw()
                        end
                        pursuitSys:ClearWantedLevelForTest()
                        stateSys:ResetSlotCustomFacts(3)
                        driftSys:StopDriveSlowMoForTest()
                        driftSys:ResetDriveSlowMoCooldownForTest()
                        driftSys:ResetHopTelemetryForTest()
                        driftSys:SetSteerTestOverride(false, 0.0)
                        driftSys:SetCyberwareTestOverride(0)
                        if not garageSys:PrepareShowcaseStage() then
                            return "abort", "PrepareShowcaseStage() failed"
                        end
                        garageSys:SetShowcaseTime(14, 0)
                        driftSys:EnsureTickLoopStarted()
                        ctx.data.stageT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.stageT or 0.0)) < 1.0 then
                        return "wait"
                    end
                    if not ctx.data.spawned then
                        ctx.data.spawned = true
                        if not garageSys:SpawnBeaterForShowcase(3) then
                            return "abort", "SpawnBeaterForShowcase(3) failed"
                        end
                        return "wait"
                    end
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 3 then
                            v = cand
                            ctx.data.veh = v
                            garageSys:StageShowcaseVehicle(v, 3, 0, 5.0, 0.0)
                            v:ForceBrakesUntilStoppedOrFor(1.0)
                            garageSys:MountPlayerInVehicle(v)
                            ctx.data.mountT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if not v:IsPlayerMounted() then
                        garageSys:MountPlayerInVehicle(v)
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.mountT or 0.0)) < 0.8 then
                        return "wait"
                    end
                    local rf = v:GetWorldForward()
                    local rLen = math.sqrt(rf.x * rf.x + rf.y * rf.y)
                    ctx.data.roadFwd = { x = rLen > 0.001 and (rf.x / rLen) or 0.0, y = rLen > 0.001 and (rf.y / rLen) or 1.0 }
                    ctx.data.roadYaw = v:GetWorldYaw()
                    pcall(function()
                        local pl = Game.GetPlayer()
                        if pl then
                            local ce = vehicleRequestCameraPerspectiveEvent.new()
                            ce.cameraPerspective = vehicleCameraPerspective.TPPMedium
                            pl:QueueEvent(ce)
                        end
                    end)
                    return "done", "Mounted Slot 3 Hella in TPPMedium on showcase road"
                end
            },
            {
                name = "verify_unequipped_cyberware_gate_blocks_slowmo_and_spike_reflex",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local v = ctx.data.veh
                    if not driftSys or not pursuitSys or not v or not v:IsAttached() then
                        return "abort", "Missing refs for unequipped gate check"
                    end
                    if not ctx.data.gateChecked then
                        ctx.data.gateChecked = true
                        driftSys:SetCyberwareTestOverride(-1)
                        driftSys:ResetDriveSlowMoCooldownForTest()
                        local manualOk = driftSys:TriggerManualDriveSlowMoForTest()
                        local dil = driftSys:GetGlobalTimeDilationForTest()
                        if manualOk or driftSys:IsDriveSlowMoActive() or driftSys:IsDriveSlowMoDilationActiveInEngine() or dil < 0.95 then
                            return "abort", string.format("Unequipped driver unexpectedly entered slow-mo! manualOk=%s active=%s dil=%.2f", tostring(manualOk), tostring(driftSys:IsDriveSlowMoActive()), dil)
                        end
                        pursuitSys:ResetSpikeAutoKerenzikovCountForTest()
                        return "wait"
                    end
                    if pursuitSys:GetActiveSpikeStripCount() < 1 then
                        if not pursuitSys:IsRoadblockSpawnPending() then
                            ctx.data.rbAtt = (ctx.data.rbAtt or 0) + 1
                            if ctx.data.rbAtt > 5 then
                                return "abort", "SpawnRoadblockForTest failed after 5 attempts"
                            end
                            pursuitSys:SpawnRoadblockForTest(22.0, 75.0)
                        end
                        return "wait"
                    end
                    if not ctx.data.unequipApproachStart then
                        ctx.data.unequipApproachStart = ctx.stepElapsed
                        local c = pursuitSys:GetActiveSpikeStripCenter(0)
                        local vFwd = v:GetWorldForward()
                        local fLen = math.sqrt(vFwd.x * vFwd.x + vFwd.y * vFwd.y)
                        local fx = fLen > 0.001 and (vFwd.x / fLen) or 0.0
                        local fy = fLen > 0.001 and (vFwd.y / fLen) or 1.0
                        ctx.data.stripCenter = { x = c.x, y = c.y, z = c.z }
                        ctx.data.stripFwd = { x = fx, y = fy }
                        ctx.data.approachYaw = math.deg(math.atan2(fy, fx)) - 90.0
                        -- Place 8.5m ahead of strip facing it and give 10 m/s push (within 10m & >=6 m/s)
                        Game.GetTeleportationFacility():Teleport(v, Vector4.new(c.x - fx * 8.5, c.y - fy * 8.5, c.z + 0.25, 1.0), EulerAngles.new(0.0, 0.0, ctx.data.approachYaw))
                        return "wait"
                    end
                    local el = ctx.stepElapsed - ctx.data.unequipApproachStart
                    if el < 0.35 then
                        local fx = ctx.data.stripFwd.x
                        local fy = ctx.data.stripFwd.y
                        local vp = v:GetWorldPosition()
                        local imp = PhysicalImpulseEvent.new()
                        imp.radius = 1.5
                        imp.worldPosition = Vector3.new(vp.x, vp.y, vp.z + 0.35)
                        imp.worldImpulse = Vector3.new(fx * 6500.0, fy * 6500.0, 0.0)
                        v:QueueEvent(imp)
                        return "wait"
                    end
                    v:ForceBrakesUntilStoppedOrFor(0.8)
                    local cnt = pursuitSys:GetSpikeAutoKerenzikovCount()
                    if cnt ~= 0 or driftSys:IsDriveSlowMoActive() then
                        return "abort", string.format("Unequipped driver triggered spike auto-Kerenzikov! count=%d active=%s", cnt, tostring(driftSys:IsDriveSlowMoActive()))
                    end
                    return "done", "Unequipped cyberware gate blocked manual slow-mo and spike-strip auto-Kerenzikov (count=0, dil=1.0)"
                end
            },
            {
                name = "verify_manual_slowmo_toggle_and_unmount_failsafe",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.veh
                    if not driftSys or not garageSys or not v or not v:IsAttached() then
                        return "abort", "Missing refs for manual slow-mo test"
                    end
                    if not ctx.data.mStep then
                        ctx.data.mStep = 1
                        driftSys:SetCyberwareTestOverride(1)
                        driftSys:ResetDriveSlowMoCooldownForTest()
                        local okOn = driftSys:TriggerManualDriveSlowMoForTest()
                        local tsAct = driftSys:IsDriveSlowMoDilationActiveInEngine()
                        if not okOn or not driftSys:IsDriveSlowMoActive() or not tsAct then
                            return "abort", string.format("Manual slow-mo failed to engage: okOn=%s active=%s tsAct=%s", tostring(okOn), tostring(driftSys:IsDriveSlowMoActive()), tostring(tsAct))
                        end
                        ctx.data.mT = ctx.stepElapsed
                        return "wait"
                    end
                    if ctx.data.mStep == 1 then
                        local el1 = ctx.stepElapsed - ctx.data.mT
                        local dil = driftSys:GetDriveSlowMoDilationForTest()
                        if dil >= 0.5 then
                            if el1 < 1.0 then return "wait" end
                            return "abort", string.format("Manual slow-mo dilation did not drop < 0.5 within 1.0s: dil=%.2f active=%s tsAct=%s", dil, tostring(driftSys:IsDriveSlowMoActive()), tostring(driftSys:IsDriveSlowMoDilationActiveInEngine()))
                        end
                        if el1 < 0.15 then return "wait" end
                        local okOff = driftSys:TriggerManualDriveSlowMoForTest()
                        if not okOff or driftSys:IsDriveSlowMoActive() then
                            return "abort", string.format("Manual slow-mo toggle OFF failed: okOff=%s active=%s", tostring(okOff), tostring(driftSys:IsDriveSlowMoActive()))
                        end
                        ctx.data.mStep = 15
                        ctx.data.mT = ctx.stepElapsed
                        return "wait"
                    end
                    if ctx.data.mStep == 15 then
                        -- Allow KerenzikovEaseOut curve to finish ramping back to 1.0
                        if driftSys:IsDriveSlowMoDilationActiveInEngine() then
                            if (ctx.stepElapsed - ctx.data.mT) < 1.5 then return "wait" end
                            return "abort", "Manual slow-mo toggle OFF: cb2079_drv_slowmo stayed active > 1.5s after UnsetTimeDilation"
                        end
                        -- Now test unmount fail-safe
                        driftSys:ResetDriveSlowMoCooldownForTest()
                        local okOn2 = driftSys:TriggerManualDriveSlowMoForTest()
                        if not okOn2 or not driftSys:IsDriveSlowMoDilationActiveInEngine() then
                            return "abort", "Failed to re-engage manual slow-mo for unmount fail-safe test"
                        end
                        garageSys:UnmountPlayerFromVehicle(v)
                        ctx.data.mStep = 2
                        ctx.data.mT = ctx.stepElapsed
                        return "wait"
                    end
                    if ctx.data.mStep == 2 then
                        local el2 = ctx.stepElapsed - ctx.data.mT
                        if el2 < 0.4 then return "wait" end
                        if driftSys:IsDriveSlowMoActive() or driftSys:IsDriveSlowMoDilationActiveInEngine() then
                            if el2 < 2.0 then return "wait" end
                            return "abort", string.format("Unmount fail-safe did NOT clear cb2079_drv_slowmo within 2.0s! active=%s tsAct=%s", tostring(driftSys:IsDriveSlowMoActive()), tostring(driftSys:IsDriveSlowMoDilationActiveInEngine()))
                        end
                        garageSys:MountPlayerInVehicle(v)
                        ctx.data.mStep = 3
                        ctx.data.mT = ctx.stepElapsed
                        return "wait"
                    end
                    if not v:IsPlayerMounted() or (ctx.stepElapsed - ctx.data.mT) < 0.6 then
                        return "wait"
                    end
                    return "done", "Manual slow-mo engage (0.30x), manual toggle-off, and unmount fail-safe all verified clean"
                end
            },
            {
                name = "verify_spike_strip_auto_kerenzikov_reflex",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local v = ctx.data.veh
                    if not driftSys or not pursuitSys or not v or not v:IsAttached() then
                        return "abort", "Missing refs for spike auto-Kerenzikov"
                    end
                    if pursuitSys:GetActiveSpikeStripCount() < 1 then
                        if not pursuitSys:IsRoadblockSpawnPending() then
                            ctx.data.rbAtt2 = (ctx.data.rbAtt2 or 0) + 1
                            if ctx.data.rbAtt2 > 5 then
                                return "abort", "Respawn roadblock for auto-Kerenzikov failed after 5 attempts"
                            end
                            pursuitSys:SpawnRoadblockForTest(22.0, 75.0)
                        end
                        return "wait"
                    end
                    if not ctx.data.spikeInit then
                        ctx.data.spikeInit = true
                        driftSys:SetCyberwareTestOverride(1)
                        driftSys:StopDriveSlowMoForTest()
                        driftSys:ResetDriveSlowMoCooldownForTest()
                        pursuitSys:ResetActiveSpikeStripsForTest()
                        pursuitSys:ResetSpikeAutoKerenzikovCountForTest()
                        local c = pursuitSys:GetActiveSpikeStripCenter(0)
                        local fx = ctx.data.roadFwd.x
                        local fy = ctx.data.roadFwd.y
                        local yaw = math.deg(math.atan2(fy, fx)) - 90.0
                        ctx.data.stripCenter = { x = c.x, y = c.y, z = c.z }
                        ctx.data.stripFwd = { x = fx, y = fy }
                        ctx.data.approachYaw = yaw
                        Game.GetTeleportationFacility():Teleport(v, Vector4.new(c.x - fx * 16.0, c.y - fy * 16.0, c.z + 0.25, 1.0), EulerAngles.new(0.0, 0.0, yaw))
                        ctx.data.spikeStartT = ctx.stepElapsed
                        return "wait"
                    end
                    local elSpike = ctx.stepElapsed - ctx.data.spikeStartT
                    if elSpike < 0.25 then
                        return "wait"
                    end
                    if not ctx.data.spikePostTpReset then
                        ctx.data.spikePostTpReset = true
                        pursuitSys:ResetActiveSpikeStripsForTest()
                    end
                    local cnt = pursuitSys:GetSpikeAutoKerenzikovCount()
                    if cnt >= 1 and driftSys:IsDriveSlowMoActive() and driftSys:IsDriveSlowMoDilationActiveInEngine() then
                        v:ForceBrakesUntilStoppedOrFor(1.2)
                        local dil = driftSys:GetDriveSlowMoDilationForTest()
                        return "done", string.format("Spike-strip auto-Kerenzikov triggered! count=%d dil=%.2f", cnt, dil)
                    end
                    -- Smooth capped ~14 m/s cruise directly toward live strip center from 16m out
                    local cLive = pursuitSys:GetActiveSpikeStripCenter(0)
                    local vp = v:GetWorldPosition()
                    if driftSys:GetCurrentVehicleSpeed() < 14.0 then
                        local tx = cLive.x - vp.x
                        local ty = cLive.y - vp.y
                        local tLen = math.sqrt(tx * tx + ty * ty)
                        local dirX = tLen > 0.1 and (tx / tLen) or ctx.data.roadFwd.x
                        local dirY = tLen > 0.1 and (ty / tLen) or ctx.data.roadFwd.y
                        local imp = PhysicalImpulseEvent.new()
                        imp.radius = 1.5
                        imp.worldPosition = Vector3.new(vp.x, vp.y, vp.z + 0.35)
                        imp.worldImpulse = Vector3.new(dirX * 8000.0, dirY * 8000.0, 0.0)
                        v:QueueEvent(imp)
                    end
                    if (ctx.stepElapsed - ctx.data.spikeStartT) > 4.5 then
                        local cNow = pursuitSys:GetActiveSpikeStripCenter(0)
                        local dx = cNow.x - vp.x
                        local dy = cNow.y - vp.y
                        local dNow = math.sqrt(dx * dx + dy * dy)
                        return "abort", string.format("Spike-strip auto-Kerenzikov did not trigger (count=%d active=%s spd=%.1f strips=%d dist=%.1f dbg=[%s])", cnt, tostring(driftSys:IsDriveSlowMoActive()), driftSys:GetCurrentVehicleSpeed(), pursuitSys:GetActiveSpikeStripCount(), dNow, pursuitSys:GetLastSpikeReflexDebug())
                    end
                    return "wait"
                end
            },
            helpers.requestScreenshotStep(name, "spike_reflex_kerenzikov", { requireCapture = true }),
            {
                name = "stage_adjacent_car_and_launch_anime_hop",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.veh
                    if not stateSys or not garageSys or not driftSys or not v or not v:IsAttached() then
                        return "abort", "Missing refs for anime barrier hop"
                    end
                    if not ctx.data.hopObsSpawned then
                        ctx.data.hopObsSpawned = true
                        driftSys:StopDriveSlowMoForTest()
                        if not garageSys:SpawnBeaterForShowcase(2) then
                            return "abort", "SpawnBeaterForShowcase(2) failed for obstacle car"
                        end
                        return "wait"
                    end
                    local obs = ctx.data.obsVeh
                    if not obs or not obs:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 2 then
                            obs = cand
                            ctx.data.obsVeh = obs
                            -- Stage player car cleanly back along the open showcase road (clear of roadblock) and obstacle Galena +2.35m to its RIGHT
                            local c = ctx.data.stripCenter
                            local fx = ctx.data.stripFwd.x
                            local fy = ctx.data.stripFwd.y
                            local yaw = ctx.data.approachYaw or v:GetWorldYaw()
                            local clearPos = Vector4.new(c.x - fx * 24.0, c.y - fy * 24.0, c.z + 0.25, 1.0)
                            Game.GetTeleportationFacility():Teleport(v, clearPos, EulerAngles.new(0.0, 0.0, yaw))
                            v:ForceBrakesUntilStoppedOrFor(0.5)
                            local rx = fy
                            local ry = -fx
                            -- Place obstacle Galena +2.25m right and +1.2m ahead (at 0.25x Sandevistan dilation, 0.14s hold travels ~0.43m forward right alongside Galena's door!)
                            local obsPos = Vector4.new(clearPos.x + rx * 2.25 + fx * 1.2, clearPos.y + ry * 2.25 + fy * 1.2, clearPos.z, 1.0)
                            Game.GetTeleportationFacility():Teleport(obs, obsPos, EulerAngles.new(0.0, 0.0, yaw))
                            obs:ForceBrakesUntilStoppedOrFor(5.0)
                            ctx.data.hopStageT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.hopStageT or 0.0)) < 0.7 then
                        return "wait"
                    end
                    if not ctx.data.hopObsPlaced then
                        -- Re-snap obstacle Galena directly beside player car after VehicleSystem summon-arrival settles
                        local sp = v:GetWorldPosition()
                        local sr = v:GetWorldRight()
                        local sf = v:GetWorldForward()
                        local yaw = v:GetWorldYaw()
                        local targetObsPos = Vector4.new(sp.x + sr.x * 2.25 + sf.x * 1.4, sp.y + sr.y * 2.25 + sf.y * 1.4, sp.z + 0.15, 1.0)
                        Game.GetTeleportationFacility():Teleport(obs, targetObsPos, EulerAngles.new(0.0, 0.0, yaw))
                        obs:ForceBrakesUntilStoppedOrFor(6.0)
                        obs:TurnEngineOn(false)
                        ctx.data.hopObsPlaced = true
                        ctx.data.hopObsPlaceT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.hopObsPlaceT or 0.0)) < 0.35 then
                        return "wait"
                    end
                    if not ctx.data.hopArmed then
                        local sp = v:GetWorldPosition()
                        local op = obs:GetWorldPosition()
                        local distObs = math.sqrt((op.x - sp.x)^2 + (op.y - sp.y)^2)
                        if distObs > 6.0 then
                            -- One more snap if summon AI still dragged it
                            local sr = v:GetWorldRight()
                            local sf = v:GetWorldForward()
                            Game.GetTeleportationFacility():Teleport(obs, Vector4.new(sp.x + sr.x * 2.25 + sf.x * 1.4, sp.y + sr.y * 2.25 + sf.y * 1.4, sp.z + 0.15, 1.0), EulerAngles.new(0.0, 0.0, v:GetWorldYaw()))
                            obs:ForceBrakesUntilStoppedOrFor(6.0)
                            ctx.data.hopObsPlaceT = ctx.stepElapsed
                            return "wait"
                        end
                        ctx.data.hopArmed = true
                        local sr = v:GetWorldRight()
                        local sf = v:GetWorldForward()
                        ctx.data.hopStartPos = { x = sp.x, y = sp.y, z = sp.z }
                        ctx.data.hopStartRight = { x = sr.x, y = sr.y }
                        ctx.data.hopStartFwd = { x = sf.x, y = sf.y }
                        driftSys:SetCyberwareTestOverride(2)
                        driftSys:ResetDriveSlowMoCooldownForTest()
                        driftSys:ResetHopTelemetryForTest()
                        local okSm = driftSys:TriggerManualDriveSlowMoForTest()
                        if not okSm then
                            return "abort", "Failed to engage Sandevistan driving slow-mo for barrier hop"
                        end
                        driftSys:SetSteerTestOverride(true, 1.0)
                        ctx.data.hopArmT = ctx.stepElapsed
                        return "wait"
                    end
                    local hopCnt = driftSys:GetBarrierHopCount()
                    local curPos = v:GetWorldPosition()
                    local dz = curPos.z - ctx.data.hopStartPos.z
                    if hopCnt >= 1 and dz >= 1.40 then
                        driftSys:SetSteerTestOverride(false, 0.0)
                        return "done", string.format("Anime barrier hop soaring mid-air! count=%d dz=+%.2fm inAir=%s isVeh=%s dbg=[%s]", hopCnt, dz, tostring(v:IsInAir()), tostring(driftSys:GetLastHopWasVehicle()), driftSys:GetLastHopDebug())
                    end
                    if hopCnt == 0 then
                        -- Maintain steady ~11-13 m/s alongside obstacle Galena while steering RIGHT (+1.0)
                        if driftSys:GetCurrentVehicleSpeed() < 12.0 then
                            local sf = ctx.data.hopStartFwd
                            local imp = PhysicalImpulseEvent.new()
                            imp.radius = 1.5
                            imp.worldPosition = Vector3.new(curPos.x, curPos.y, curPos.z + 0.35)
                            imp.worldImpulse = Vector3.new(sf.x * 7500.0, sf.y * 7500.0, 0.0)
                            v:QueueEvent(imp)
                        end
                    end
                    if (ctx.stepElapsed - ctx.data.hopArmT) > 5.0 then
                        driftSys:SetSteerTestOverride(false, 0.0)
                        local op = obs:GetWorldPosition()
                        local dR = (op.x - curPos.x) * ctx.data.hopStartRight.x + (op.y - curPos.y) * ctx.data.hopStartRight.y
                        local dF = (op.x - curPos.x) * ctx.data.hopStartFwd.x + (op.y - curPos.y) * ctx.data.hopStartFwd.y
                        return "abort", string.format("Anime barrier hop did not launch! count=%d spd=%.1f dz=%.2f obsRel=(R=%.2f,F=%.2f) dbg=[%s]", hopCnt, driftSys:GetCurrentVehicleSpeed(), dz, dR, dF, driftSys:GetLastHopDebug())
                    end
                    return "wait"
                end
            },
            helpers.requestScreenshotStep(name, "anime_barrier_hop_midair", { requireCapture = true }),
            {
                name = "verify_hop_peak_lateral_vault_and_upright_landing",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.veh
                    if not driftSys or not v or not v:IsAttached() then
                        return "abort", "Missing refs for landing check"
                    end
                    if not ctx.data.landStartT then
                        ctx.data.landStartT = ctx.stepElapsed
                        -- End slow-mo after mid-air capture so touchdown completes briskly
                        driftSys:StopDriveSlowMoForTest()
                    end
                    if v:IsInAir() or driftSys:IsHopAirActive() then
                        if (ctx.stepElapsed - ctx.data.landStartT) > 6.0 then
                            return "abort", "Vehicle stayed airborne > 6s after barrier hop"
                        end
                        return "wait"
                    end
                    local peakZ = driftSys:GetLastHopPeakZ()
                    local startZ = ctx.data.hopStartPos.z
                    local gainZ = peakZ - startZ
                    local lp = v:GetWorldPosition()
                    local dx = lp.x - ctx.data.hopStartPos.x
                    local dy = lp.y - ctx.data.hopStartPos.y
                    local latVault = dx * ctx.data.hopStartRight.x + dy * ctx.data.hopStartRight.y
                    local flipped = v:IsFlippedOver()
                    if gainZ < 1.2 then
                        return "abort", string.format("Hop peakZ gain too low: +%.2fm (expected >= +1.20m)", gainZ)
                    end
                    if latVault < 1.5 then
                        return "abort", string.format("Lateral vault along +right too small: %.2fm (expected >= 1.50m; check TurnX sign!)", latVault)
                    end
                    if flipped then
                        return "abort", "Vehicle flipped over on barrier hop touchdown!"
                    end
                    return "done", string.format("Clean upright 4-wheel touchdown! peakZ=+%.2fm latVault=+%.2fm flipped=false", gainZ, latVault)
                end
            },
            {
                name = "cleanup_cyberware_hop_scenario",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not ctx.data.cleanStarted then
                        ctx.data.cleanStarted = true
                        ctx.data.cleanT = ctx.stepElapsed
                        if driftSys then
                            driftSys:StopDriveSlowMoForTest()
                            driftSys:SetCyberwareTestOverride(0)
                            driftSys:SetSteerTestOverride(false, 0.0)
                        end
                        if pursuitSys then
                            pursuitSys:ClearWantedLevelForTest()
                        end
                        if garageSys then
                            if ctx.data.veh and ctx.data.veh:IsAttached() then
                                garageSys:UnmountPlayerFromVehicle(ctx.data.veh)
                            end
                            garageSys:DespawnShowcaseVehicle(2)
                            garageSys:DespawnShowcaseVehicle(3)
                        end
                        if stateSys then
                            stateSys:ResetSlotCustomFacts(3)
                        end
                        local pl = Game.GetPlayer()
                        if pl and ctx.data.savedPos then
                            Game.GetTeleportationFacility():Teleport(pl, ctx.data.savedPos, EulerAngles.new(0.0, 0.0, ctx.data.savedYaw or 0.0))
                        end
                        return "wait"
                    end
                    if driftSys and driftSys:IsDriveSlowMoDilationActiveInEngine() then
                        if (ctx.stepElapsed - ctx.data.cleanT) < 2.0 then return "wait" end
                        return "abort", "cb2079_drv_slowmo remained active > 2.0s after cleanup!"
                    end
                    return "done", "Cleaned up cyberware_barrier_hop_and_spike_reflex with 0 stuck dilation"
                end
            },
            helpers.waitDelayStep("wait_post_hop_cleanup", 1.8)
        }
    end)

end
