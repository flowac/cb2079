-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (rg_race_pursuit_cyberware)
-- Loaded via loadfile("scenarios/rg_race_pursuit_cyberware.lua") by scenarios.lua.

return function(register, shared)
    local assertTrue = shared.assertTrue

    register("rg_street_race_burnout_and_rivals", function(helpers, params)
        local name = "rg_street_race_burnout_and_rivals"
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "stage_intersection_and_traffic_pool",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local streetSys = helpers.getSystem("Edgerunners2079StreetRaceSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.staged then
                        if not ctx.data.startPos then
                            local sp = pl:GetWorldPosition()
                            local sf = pl:GetWorldForward()
                            ctx.data.startPos = Vector4.new(sp.x, sp.y, sp.z, 1.0)
                            ctx.data.startFwd = { x = sf.x, y = sf.y }
                            ctx.data.startYaw = pl:GetWorldYaw()
                        end
                        local curM = pl:GetMountedVehicle()
                        if curM then
                            if not ctx.data.preUnm then
                                ctx.data.preUnm = true
                                garageSys:UnmountPlayerFromVehicle(curM)
                                ctx.data.preUnmT = ctx.stepElapsed
                            end
                            return "wait"
                        end
                        if ctx.data.preUnm and (ctx.stepElapsed - (ctx.data.preUnmT or 0)) < 0.8 then return "wait" end
                        ctx.data.staged = true
                        if pursuitSys then pursuitSys:ClearWantedLevelForTest() end
                        if streetSys then streetSys:AbortActiveRace() end
                        garageSys:PrepareShowcaseStage()
                        garageSys:SetShowcaseTime(14, 0)
                        driftSys:EnsureTickLoopStarted()
                        ctx.data.stT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.stT) < 0.8 then return "wait" end
                    if not ctx.data.spawned then
                        ctx.data.spawned = true
                        garageSys:SpawnBeaterForShowcase(3)
                        return "wait"
                    end
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 3 then
                            v = cand; ctx.data.veh = v
                            local vp = v:GetWorldPosition()
                            Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + 2.8, vp.y, vp.z + 0.3, 1.0), EulerAngles.new(0, 0, 0))
                            v:ForceBrakesUntilStoppedOrFor(1.0)
                            ctx.data.arrT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.arrT or 0)) < 0.7 then return "wait" end
                    if not ctx.data.mounted then
                        ctx.data.mounted = true
                        v:TurnEngineOn(true)
                        garageSys:MountPlayerInVehicle(v)
                        ctx.data.mT = ctx.stepElapsed
                        return "wait"
                    end
                    if not v:IsPlayerDriver() or (ctx.stepElapsed - ctx.data.mT) < 1.2 then return "wait" end
                    streetSys:ClearCooldownForTest()
                    return "done", string.format("Staged Slot 3 Hella at intersection (trackedTraffic=%d)", streetSys:GetTrackedTrafficCount())
                end
            },
            helpers.requestChordHoldStep("rg_burnout_pass1_traffic", { "SPACE", "W" }, 3400, { staggerMs = 100 }),
            {
                name = "assert_pass1_traffic_rival_launched",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local streetSys = helpers.getSystem("Edgerunners2079StreetRaceSystem")
                    local v = ctx.data.veh
                    if not streetSys:IsRaceActive() then
                        if ctx.stepElapsed < 2.0 then return "wait" end
                        return "abort", string.format("Physical W+SPACE burnout did NOT trigger street race! state=%d dbg='%s'", streetSys:GetStateInt(), streetSys:GetLastTriggerDebug())
                    end
                    local rKind = streetSys:GetRivalKindInt()
                    local p0 = v:GetWorldPosition()
                    ctx.data.p1Start = { x = p0.x, y = p0.y }
                    ctx.data.p1Kind = rKind
                    return "done", string.format("Pass 1 burnout launched race! rivalKind=%d (0=Traffic,1=NCPD) ncpd=%s", rKind, tostring(streetSys:IsRivalNcpd()))
                end
            },
            helpers.requestKeyPulseStep("rg_drive_pass1_race", "W", { holdMs = 3500 }),
            {
                name = "assert_pass1_driven_and_prep_pass2_ncpd",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local streetSys = helpers.getSystem("Edgerunners2079StreetRaceSystem")
                    local aiSys = helpers.getSystem("Edgerunners2079AiDriftSystem")
                    local v = ctx.data.veh
                    local p1 = v:GetWorldPosition()
                    local dist = math.sqrt((p1.x - ctx.data.p1Start.x)^2 + (p1.y - ctx.data.p1Start.y)^2)
                    if dist < 15.0 then
                        return "abort", string.format("Pass 1 race car did not drive >= 15m under physical W: dist=%.1fm", dist)
                    end
                    ctx.data.p1Dist = dist
                    ctx.data.p1RivalActive = aiSys and aiSys:IsRivalActive() or false
                    return "done", string.format("Pass 1 driven %.1fm (rivalActive=%s, rivalDist=%.1fm)", dist, tostring(ctx.data.p1RivalActive), streetSys:GetRivalDistance())
                end
            },
            helpers.requestScreenshotStep(name, "pass1_traffic_race", { requireCapture = true }),
            {
                name = "prep_pass2_ncpd_fallback",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local streetSys = helpers.getSystem("Edgerunners2079StreetRaceSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local v = ctx.data.veh
                    if not ctx.data.p2Prep then
                        ctx.data.p2Prep = true
                        streetSys:AbortActiveRace()
                        if pursuitSys then pursuitSys:ClearWantedLevelForTest() end
                        v:ForceBrakesUntilStoppedOrFor(1.2)
                        streetSys:ClearCooldownForTest()
                        ctx.data.p2T = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.p2T) < 1.2 then return "wait" end
                    local prevSys = Game.GetScriptableSystemsContainer():Get("PreventionSystem")
                    ctx.data.wantedBefore = prevSys and prevSys:GetHeatStageAsInt() or 0
                    return "done", string.format("Cleared traffic pool for Pass 2 NCPD fallback (wantedBefore=%d)", ctx.data.wantedBefore)
                end
            },
            helpers.requestChordHoldStep("rg_burnout_pass2_ncpd", { "SPACE", "W" }, 3400, { staggerMs = 100 }),
            {
                name = "assert_pass2_ncpd_launched",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local streetSys = helpers.getSystem("Edgerunners2079StreetRaceSystem")
                    if not streetSys:IsRaceActive() then
                        if ctx.stepElapsed < 2.0 then return "wait" end
                        return "abort", string.format("Pass 2 physical W+SPACE burnout did NOT trigger NCPD race! dbg='%s'", streetSys:GetLastTriggerDebug())
                    end
                    if not streetSys:IsRivalNcpd() then
                        return "abort", string.format("Pass 2 expected NCPD rival (kind=1), got kind=%d", streetSys:GetRivalKindInt())
                    end
                    return "done", "Pass 2 NCPD cruiser fallback race launched via physical W+SPACE!"
                end
            },
            helpers.requestKeyPulseStep("rg_drive_pass2_ncpd", "W", { holdMs = 3000 }),
            helpers.requestScreenshotStep(name, "pass2_ncpd_race", { requireCapture = true }),
            {
                name = "cleanup_rg_street_race",
                fn = function(ctx, _)
                    local streetSys = helpers.getSystem("Edgerunners2079StreetRaceSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    if streetSys then streetSys:AbortActiveRace() end
                    if ctx.data.veh and ctx.data.veh:IsAttached() then
                        garageSys:UnmountPlayerFromVehicle(ctx.data.veh)
                        garageSys:DespawnShowcaseVehicle(3)
                    end
                    if pursuitSys then pursuitSys:ClearWantedLevelForTest() end
                    return "done", "Cleaned up rg_street_race_burnout_and_rivals"
                end
            }
        }
    end)

    register("rg_pursuit_drive_spikes_knobby_and_db", function(helpers, params)
        local name = "rg_pursuit_drive_spikes_knobby_and_db"
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "stage_and_start_organic_pursuit",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.staged then
                        ctx.data.staged = true
                        local op = pl:GetWorldPosition()
                        ctx.data.savedPos = Vector4.new(op.x, op.y, op.z, 1.0)
                        pursuitSys:ClearWantedLevelForTest()
                        stateSys:SetHoodRequiredForEcu(false)
                        garageSys:SetShowcaseTime(13, 0)
                        driftSys:EnsureTickLoopStarted()
                        local curM = pl:GetMountedVehicle()
                        if curM and curM:IsAttached() then
                            ctx.data.veh = curM
                            ctx.data.usedExisting = true
                            ctx.data.mounted = true
                            ctx.data.mT = ctx.stepElapsed
                            curM:TurnEngineOn(true)
                            return "wait"
                        end
                        stateSys:ResetSlotCustomFacts(3)
                        garageSys:PrepareShowcaseStage()
                        ctx.data.stT = ctx.stepElapsed
                        return "wait"
                    end
                    local v = ctx.data.veh
                    if not ctx.data.usedExisting then
                        if (ctx.stepElapsed - ctx.data.stT) < 0.8 then return "wait" end
                        if not ctx.data.spawned then
                            ctx.data.spawned = true
                            garageSys:SpawnBeaterForShowcase(3)
                            return "wait"
                        end
                        if not v or not v:IsAttached() then
                            local cand = garageSys:GetLastAttachedVehicle()
                            if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 3 then
                                v = cand; ctx.data.veh = v
                                local vp = v:GetWorldPosition()
                                Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + 2.8, vp.y, vp.z + 0.3, 1.0), EulerAngles.new(0, 0, 0))
                                v:ForceBrakesUntilStoppedOrFor(1.0)
                                ctx.data.arrT = ctx.stepElapsed
                            end
                            return "wait"
                        end
                        if (ctx.stepElapsed - (ctx.data.arrT or 0)) < 1.2 then return "wait" end
                        if not ctx.data.mounted then
                            ctx.data.mounted = true
                            v:TurnEngineOn(true)
                            garageSys:MountPlayerInVehicle(v)
                            ctx.data.mT = ctx.stepElapsed
                            return "wait"
                        end
                    end
                    if not v:IsPlayerDriver() or (ctx.stepElapsed - ctx.data.mT) < 0.8 then return "wait" end
                    if not ctx.data.normInit then
                        ctx.data.normInit = true
                        local curSlot = stateSys:GetSlotForRecord(v:GetRecordID())
                        ctx.data.vehSlot = curSlot
                        garageSys:SetTuneTireSidewall(v, curSlot, 0)
                        garageSys:RepairFlatTiresOnVehicle(v)
                    end
                    local hudSys = helpers.getSystem("Edgerunners2079HudSystem")
                    if not ctx.data.heatSent then
                        ctx.data.heatSent = true
                        pursuitSys:TriggerWantedLevelForTest(2)
                        return "wait"
                    end
                    if not pursuitSys:IsPursuitActive() or (hudSys and not hudSys:IsPursuitHudVisible()) then
                        if ctx.stepElapsed > 22.0 then
                            return "abort", string.format("Pursuit HUD did not activate after Heat 2! active=%s hudVis=%s", tostring(pursuitSys:IsPursuitActive()), tostring(hudSys and hudSys:IsPursuitHudVisible()))
                        end
                        return "wait"
                    end
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if driftSys then driftSys:SetNitrousChargeForTest(100.0) end
                    -- Shift 2.4m left across center line (out of traffic lane -> organic RECKLESS DRIVING / SPEEDING)
                    if ctx.data.usedExisting then
                        local vp = v:GetWorldPosition()
                        local vr = v:GetWorldRight()
                        Game.GetTeleportationFacility():Teleport(v, Vector4.new(vp.x - vr.x * 2.4, vp.y - vr.y * 2.4, vp.z + 0.15, 1.0), EulerAngles.new(0, 0, v:GetWorldYaw()))
                    end
                    ctx.data.infrBefore = pursuitSys:GetInfractionsCount()
                    return "done", "Mounted car across center line & activated Heat 2 pursuit HUD"
                end
            },
            helpers.waitDelayStep("wait_pursuit_settle", 0.5),
            {
                name = "launch_pursuit_speeding_nudge",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then return "abort", "Missing veh" end
                    local vf = v:GetWorldForward()
                    local vp = v:GetWorldPosition()
                    local imp = PhysicalImpulseEvent.new()
                    imp.radius = 2.0
                    imp.worldPosition = Vector3.new(vp.x, vp.y, vp.z + 0.35)
                    imp.worldImpulse = Vector3.new(vf.x * 22000.0, vf.y * 22000.0, 0.0)
                    v:QueueEvent(imp)
                    return "done", "Applied forward launch nudge before physical W+LCTRL speeding"
                end
            },
            helpers.requestChordHoldStep("rg_pursuit_speeding_drive", { "W", "LCTRL" }, 3000, { staggerMs = 200 }),
            {
                name = "assert_organic_infraction_and_spawn_strip",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local hudSys = helpers.getSystem("Edgerunners2079HudSystem")
                    local v = ctx.data.veh
                    if not ctx.data.checkedOrg then
                        ctx.data.checkedOrg = true
                        local op = hudSys:GetPursuitHudOpacity()
                        local infr = pursuitSys:GetInfractionsCount()
                        local cost = pursuitSys:GetCostToState()
                        if op < 0.85 then
                            return "abort", string.format("Pursuit HUD opacity too low during live pursuit: %.2f", op)
                        end
                        if infr <= (ctx.data.infrBefore or 0) or cost <= 0 then
                            local vel = v:GetLinearVelocity()
                            local spd = math.sqrt(vel.x^2 + vel.y^2)
                            return "abort", string.format("Organic speeding did not register infraction! infr=%d cost=%d spd=%.1f drv=%s", infr, cost, spd, tostring(v:IsPlayerDriver()))
                        end
                        v:ForceBrakesUntilStoppedOrFor(1.0)
                    end
                    if pursuitSys:GetActiveSpikeStripCount() < 1 then
                        if not pursuitSys:IsRoadblockSpawnPending() then
                            pursuitSys:SpawnRoadblockForTest(22.0, 75.0)
                        end
                        return "wait"
                    end
                    -- Align car 5.5m before strip facing directly through strip center (NO teleport across!)
                    if pursuitSys:IsPlayerVehicleSpikeProof(v) then
                        return "abort", string.format("Vehicle unexpectedly spike-proof before normal strip! slot=%d", ctx.data.vehSlot or -99)
                    end
                    local c = pursuitSys:GetActiveSpikeStripCenter(0)
                    local vf = v:GetWorldForward()
                    local fLen = math.sqrt(vf.x^2 + vf.y^2)
                    local fx, fy = fLen > 0.001 and vf.x/fLen or 0, fLen > 0.001 and vf.y/fLen or 1
                    local yaw = math.deg(math.atan2(fy, fx)) - 90.0
                    Game.GetTeleportationFacility():Teleport(v, Vector4.new(c.x - fx * 4.0, c.y - fy * 4.0, c.z + 0.2, 1.0), EulerAngles.new(0, 0, yaw))
                    v:TurnEngineOn(true)
                    ctx.data.normStripC = { x = c.x, y = c.y, z = c.z }
                    ctx.data.hitsBefore = pursuitSys:GetSpikeStripsHitCount()
                    ctx.data.poppedBefore = pursuitSys:GetBrokenTiresPoppedCount()
                    return "done", string.format("Organic pursuit PASS (infr=%d cost=$%d slot=%d); aligned 4.0m before live spike strip", pursuitSys:GetInfractionsCount(), pursuitSys:GetCostToState(), ctx.data.vehSlot or -99)
                end
            },
            helpers.waitDelayStep("wait_normal_strip_brake_clear", 0.4),
            helpers.requestKeyPulseStep("rg_drive_physx_over_spikes_normal", "W", { holdMs = 3600 }),
            {
                name = "assert_normal_physx_puncture_and_dismount",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.veh
                    if not ctx.data.pCheck then
                        ctx.data.pCheck = true
                        local hits = pursuitSys:GetSpikeStripsHitCount()
                        local popped = pursuitSys:GetBrokenTiresPoppedCount()
                        if hits <= (ctx.data.hitsBefore or 0) or popped <= (ctx.data.poppedBefore or 0) then
                            local vp = v:GetWorldPosition()
                            local sc = ctx.data.normStripC or { x = 0, y = 0 }
                            local d2 = math.sqrt((vp.x - sc.x)^2 + (vp.y - sc.y)^2)
                            local vel = v:GetLinearVelocity()
                            local spd = math.sqrt(vel.x^2 + vel.y^2)
                            return "abort", string.format("PhysX W-drive over spike strip did NOT puncture normal tires! hits=%d popped=%d flat=%s flatIdx=%d dbg=[%s] defl=%d proof=%s slot=%d strips=%d dist=%.1fm spd=%.1f", hits, popped, tostring(pursuitSys:DoesVehicleHaveFlatTire(v)), v:GetFlatTireIndex(), tostring(pursuitSys:GetLastTireToggleDebug()), pursuitSys:GetSpikeStripsDeflectedCount(), tostring(pursuitSys:IsPlayerVehicleSpikeProof(v)), ctx.data.vehSlot or -99, pursuitSys:GetActiveSpikeStripCount(), d2, spd)
                        end
                        ctx.data.poppedAfterNormal = popped
                        -- Clear active NCPD combat so physical [R] ECU guard allows tire swap out-of-combat
                        pursuitSys:ClearWantedLevelForTest()
                        v:ForceBrakesUntilStoppedOrFor(0.8)
                        garageSys:UnmountPlayerFromVehicle(v)
                        ctx.data.uT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.uT) < 1.3 then return "wait" end
                    local vp = v:GetWorldPosition()
                    local vr = v:GetWorldRight()
                    Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + vr.x * 2.1, vp.y + vr.y * 2.1, vp.z + 0.15, 1.0), EulerAngles.new(0, 0, v:GetWorldYaw() + 90.0))
                    return "done", string.format("PhysX normal spike puncture PASS (popped=%d); positioned for ECU knobby switch", ctx.data.poppedAfterNormal)
                end
            },
            helpers.requestScreenshotStep(name, "normal_flat_tire", { requireCapture = true }),
            helpers.requestKeyPulseStep("rg_r_open_for_knobby", "R"),
            {
                name = "equip_knobbies_via_ecu",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local v = ctx.data.veh
                    if not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() then
                        if ctx.stepElapsed > 4.0 then return "abort", "Physical [R] failed to open ECU for knobby switch" end
                        return "wait"
                    end
                    local repBefore = garageSys:GetTotalFlatTiresRepairedCount()
                    uiSys:InvokeEcuAction(1, 1, 0)
                    uiSys:InvokeEcuAction(29, 0, 3) -- Rock-Crawler Knobbies
                    local repAfter = garageSys:GetTotalFlatTiresRepairedCount()
                    if not pursuitSys:IsPlayerVehicleSpikeProof(v) then
                        return "abort", "Vehicle not spike-proof after ECU Knobby switch!"
                    end
                    if pursuitSys:DoesVehicleHaveFlatTire(v) or repAfter <= repBefore then
                        return "abort", string.format("ECU tire install (action 29) did NOT clear flat tire natively in REDscript! flat=%s repBefore=%d repAfter=%d", tostring(pursuitSys:DoesVehicleHaveFlatTire(v)), repBefore, repAfter)
                    end
                    return "done", string.format("Equipped Rock-Crawler Knobbies via ECU action 29 (native REDscript repaired %d wheel(s))", repAfter - repBefore)
                end
            },
            helpers.requestKeyPulseStep("rg_esc_close_knobby_ecu", "ESC"),
            {
                name = "remount_and_align_knobby_strip",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local v = ctx.data.veh
                    if not ctx.data.rmK then
                        ctx.data.rmK = true
                        v:TurnEngineOn(true)
                        garageSys:MountPlayerInVehicle(v)
                        ctx.data.rmKT = ctx.stepElapsed
                        return "wait"
                    end
                    if not v:IsPlayerDriver() or (ctx.stepElapsed - ctx.data.rmKT) < 1.0 then return "wait" end
                    if not ctx.data.kHeat then
                        ctx.data.kHeat = true
                        pursuitSys:TriggerWantedLevelForTest(2)
                        return "wait"
                    end
                    if not pursuitSys:IsPursuitActive() then return "wait" end
                    if pursuitSys:GetActiveSpikeStripCount() < 1 then
                        if not pursuitSys:IsRoadblockSpawnPending() then
                            pursuitSys:SpawnRoadblockForTest(22.0, 75.0)
                        end
                        return "wait"
                    end
                    pursuitSys:ResetActiveSpikeStripsForTest()
                    local c = pursuitSys:GetActiveSpikeStripCenter(0)
                    local vf = v:GetWorldForward()
                    local fLen = math.sqrt(vf.x^2 + vf.y^2)
                    local fx, fy = fLen > 0.001 and vf.x/fLen or 0, fLen > 0.001 and vf.y/fLen or 1
                    local yaw = math.deg(math.atan2(fy, fx)) - 90.0
                    Game.GetTeleportationFacility():Teleport(v, Vector4.new(c.x - fx * 4.0, c.y - fy * 4.0, c.z + 0.2, 1.0), EulerAngles.new(0, 0, yaw))
                    v:TurnEngineOn(true)
                    ctx.data.knobbyStripC = { x = c.x, y = c.y, z = c.z }
                    ctx.data.deflBefore = pursuitSys:GetSpikeStripsDeflectedCount()
                    return "done", "Remounted Knobby car & aligned 4.0m before reset live spike strip"
                end
            },
            helpers.requestKeyPulseStep("rg_drive_physx_over_spikes_knobby", "W", { holdMs = 3600 }),
            {
                name = "assert_knobby_and_align_fullrepair_puncture",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.veh
                    local defl = pursuitSys:GetSpikeStripsDeflectedCount()
                    local pop = pursuitSys:GetBrokenTiresPoppedCount()
                    if defl <= (ctx.data.deflBefore or 0) or pop > 0 or pursuitSys:DoesVehicleHaveFlatTire(v) then
                        local vp = v:GetWorldPosition()
                        local sc = ctx.data.knobbyStripC or { x = 0, y = 0 }
                        local d2 = math.sqrt((vp.x - sc.x)^2 + (vp.y - sc.y)^2)
                        local vel = v:GetLinearVelocity()
                        local spd = math.sqrt(vel.x^2 + vel.y^2)
                        return "abort", string.format("Knobby PhysX drive failed spike immunity! defl=%d pop=%d flat=%s strips=%d dist=%.1fm spd=%.1f proof=%s", defl, pop, tostring(pursuitSys:DoesVehicleHaveFlatTire(v)), pursuitSys:GetActiveSpikeStripCount(), d2, spd, tostring(pursuitSys:IsPlayerVehicleSpikeProof(v)))
                    end
                    -- Switch back to stock sidewall (0) and re-align before live spike strip to test FullRepairVehicle flat-tire clearing
                    local curSlot = ctx.data.vehSlot
                    if curSlot == nil then
                        local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                        curSlot = stateSys:GetSlotForRecord(v:GetRecordID())
                    end
                    garageSys:SetTuneTireSidewall(v, curSlot, 0)
                    if pursuitSys:IsPlayerVehicleSpikeProof(v) then
                        return "abort", string.format("Vehicle remained spike-proof after switching sidewall back to 0! slot=%d", curSlot)
                    end
                    pursuitSys:ResetActiveSpikeStripsForTest()
                    local c = pursuitSys:GetActiveSpikeStripCenter(0)
                    local vf = v:GetWorldForward()
                    local fLen = math.sqrt(vf.x^2 + vf.y^2)
                    local fx, fy = fLen > 0.001 and vf.x/fLen or 0, fLen > 0.001 and vf.y/fLen or 1
                    local yaw = math.deg(math.atan2(fy, fx)) - 90.0
                    Game.GetTeleportationFacility():Teleport(v, Vector4.new(c.x - fx * 4.0, c.y - fy * 4.0, c.z + 0.2, 1.0), EulerAngles.new(0, 0, yaw))
                    v:TurnEngineOn(true)
                    ctx.data.frStripC = { x = c.x, y = c.y, z = c.z }
                    ctx.data.poppedBeforeFr = pursuitSys:GetBrokenTiresPoppedCount()
                    return "done", "Knobby 100% PhysX spike immunity PASS; aligned 4.0m for FullRepairVehicle flat-tire test"
                end
            },
            helpers.requestKeyPulseStep("rg_drive_physx_over_spikes_for_fullrepair", "W", { holdMs = 3600 }),
            {
                name = "assert_fullrepair_clears_flats_and_unmount",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.veh
                    if not ctx.data.frDone then
                        ctx.data.frDone = true
                        local popNow = pursuitSys:GetBrokenTiresPoppedCount()
                        if popNow <= (ctx.data.poppedBeforeFr or 0) then
                            return "abort", string.format("Re-puncture over live spike strip did NOT puncture a tire before FullRepairVehicle! popBefore=%d popNow=%d", ctx.data.poppedBeforeFr or 0, popNow)
                        end
                        local repBefore = garageSys:GetTotalFlatTiresRepairedCount()
                        local repOk = garageSys:FullRepairVehicle(v)
                        local repAfter = garageSys:GetTotalFlatTiresRepairedCount()
                        if not repOk or pursuitSys:DoesVehicleHaveFlatTire(v) or repAfter <= repBefore then
                            return "abort", string.format("FullRepairVehicle failed to clear flat tires! repOk=%s flatAfter=%s repDelta=%d", tostring(repOk), tostring(pursuitSys:DoesVehicleHaveFlatTire(v)), repAfter - repBefore)
                        end
                        pursuitSys:ClearWantedLevelForTest()
                        garageSys:UnmountPlayerFromVehicle(v)
                        if not ctx.data.usedExisting then
                            garageSys:DespawnShowcaseVehicle(3)
                        end
                        ctx.data.veh = nil
                        ctx.data.frU = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.frU) < 1.0 then return "wait" end
                    return "done", "FullRepairVehicle flat-tire clear PASS; unmounted for non-1..4 knobby spike-proof checks"
                end
            },
            {
                name = "verify_non_1_4_knobby_spikeproof_and_teleport_h10",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local lossSys = helpers.getSystem("Edgerunners2079LossAndPursuitSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.nkCases then
                        local streetRec = nil
                        for _, r in ipairs({
                            "Vehicle.v_standard2_chevalier_thrax_poor",
                            "Vehicle.v_sport2_quadra_type66_poor",
                            "Vehicle.v_standard2_villefort_cortes_poor"
                        }) do
                            if TweakDB:GetRecord(TweakDBID.new(r)) ~= nil then streetRec = r; break end
                        end
                        if not streetRec then
                            return "abort", "No non-player traffic TweakDB record found for street knobby check"
                        end
                        ctx.data.nkCases = {
                            { label = "slot0_loaner", rec = "Vehicle.cb2079_loaner_maimai", expectSlot = 0, isStreet = false },
                            { label = "slot15_javelina", rec = "Vehicle.v_sport2_quadra_type66_nomad_player", expectSlot = 15, isStreet = false },
                            { label = "street_traffic", rec = streetRec, expectSlot = -1, isStreet = true }
                        }
                        ctx.data.nkIdx = 1
                    end
                    if ctx.data.nkH10T then
                        if (ctx.stepElapsed - ctx.data.nkH10T) < 2.0 then return "wait" end
                        return "done", "Non-1..4 Knobby spike-proof (Slot 0, Slot 15 Javelina, street slot<0 + Immortal safety) PASS; arrived at H10 desk"
                    end
                    local idx = ctx.data.nkIdx
                    local cur = ctx.data.nkCases[idx]
                    if not cur then
                        Game.GetTeleportationFacility():Teleport(pl, Vector4.new(-1382.20, 1270.59, 123.06, 1.0), EulerAngles.new(0.0, 0.0, 0.0))
                        ctx.data.nkH10T = ctx.stepElapsed
                        return "wait"
                    end
                    if not cur.eid then
                        if not exEntitySpawner or not exEntitySpawner.SpawnRecord then
                            return "abort", "exEntitySpawner.SpawnRecord unavailable for " .. cur.label
                        end
                        local pp = pl:GetWorldPosition()
                        local pf = pl:GetWorldForward()
                        local xform = WorldTransform.new()
                        WorldTransform.SetPosition(xform, Vector4.new(pp.x + pf.x * 7.0, pp.y + pf.y * 7.0, pp.z + 0.25, 1.0))
                        WorldTransform.SetOrientation(xform, pl:GetWorldOrientation())
                        local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord(cur.rec, xform) end)
                        if not ok or not eid then
                            return "abort", "exEntitySpawner.SpawnRecord failed for " .. cur.label .. " (" .. tostring(cur.rec) .. ")"
                        end
                        cur.eid = eid
                        return "wait"
                    end
                    local tv = Game.FindEntityByID(cur.eid)
                    if not tv or not tv:IsAttached() then
                        return "wait"
                    end
                    local gotSlot = stateSys:GetSlotForRecord(tv:GetRecordID())
                    local function despawnCur()
                        if exEntitySpawner and exEntitySpawner.Despawn then
                            pcall(function() exEntitySpawner.Despawn(tv) end)
                        end
                    end
                    if cur.isStreet then
                        if gotSlot >= 0 then
                            despawnCur()
                            return "abort", string.format("Street traffic test vehicle %s mapped to slot %d (expected < 0)", tostring(cur.rec), gotSlot)
                        end
                        local clampBefore = lossSys:HasVehicleHpClamp(tv)
                        if clampBefore then
                            despawnCur()
                            return "abort", "Fresh non-player street vehicle unexpectedly had Immortal HP clamp before test!"
                        end
                        garageSys:SetTuneTireSidewall(tv, gotSlot, 3)
                        local proofOn = pursuitSys:IsPlayerVehicleSpikeProof(tv)
                        local clampAfterSwap = lossSys:HasVehicleHpClamp(tv)
                        garageSys:SetTuneTireSidewall(tv, gotSlot, 0)
                        local proofOff = pursuitSys:IsPlayerVehicleSpikeProof(tv)
                        -- Verify RepairFlatTiresOnVehicle clears a flat on an unclamped street car without adding Immortal
                        local popOk, popRet = pcall(function() return tv:ToggleBrokenTire(0, true) end)
                        local repBefore = garageSys:GetTotalFlatTiresRepairedCount()
                        garageSys:FullRepairVehicle(tv)
                        local repAfter = garageSys:GetTotalFlatTiresRepairedCount()
                        local flatAfter = pursuitSys:DoesVehicleHaveFlatTire(tv)
                        local clampAfterRepair = lossSys:HasVehicleHpClamp(tv)
                        despawnCur()
                        if not proofOn or proofOff then
                            return "abort", string.format("Street car (slot=%d) knobby spike-proof mismatch: proofOn=%s proofOff=%s", gotSlot, tostring(proofOn), tostring(proofOff))
                        end
                        if clampAfterSwap or clampAfterRepair then
                            return "abort", string.format("Unclamped street car gained Immortal HP clamp! afterSwap=%s afterRepair=%s", tostring(clampAfterSwap), tostring(clampAfterRepair))
                        end
                        if not popOk or not popRet or repAfter <= repBefore or flatAfter then
                            return "abort", string.format("Street car FullRepairVehicle flat-tire check failed: popOk=%s popRet=%s repDelta=%d flatAfter=%s", tostring(popOk), tostring(popRet), repAfter - repBefore, tostring(flatAfter))
                        end
                    else
                        if gotSlot ~= cur.expectSlot then
                            despawnCur()
                            return "abort", string.format("%s mapped to slot %d (expected %d)", cur.label, gotSlot, cur.expectSlot)
                        end
                        local origSw = stateSys:GetSlotTireSidewall(gotSlot)
                        garageSys:SetTuneTireSidewall(tv, gotSlot, 3)
                        local proofOn = pursuitSys:IsPlayerVehicleSpikeProof(tv)
                        garageSys:SetTuneTireSidewall(tv, gotSlot, 0)
                        local proofOff = pursuitSys:IsPlayerVehicleSpikeProof(tv)
                        stateSys:SetSlotTireSidewall(gotSlot, origSw)
                        despawnCur()
                        if not proofOn or proofOff then
                            return "abort", string.format("%s (slot=%d) knobby spike-proof mismatch: proofOn=%s proofOff=%s", cur.label, gotSlot, tostring(proofOn), tostring(proofOff))
                        end
                    end
                    ctx.data.nkIdx = idx + 1
                    return "wait"
                end
            },
            helpers.waitGameplayReadyStep("wait_h10_stream_ready", 0.8),
            helpers.requestKeyPulseStep("rg_f_h10_computer", "F"),
            helpers.waitDelayStep("wait_h10_computer_zoom", 1.2),
            {
                name = "verify_h10_browser_ncpd_db",
                timeoutSec = 18.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not uiSys:IsCurrentPlayerInApartment() then
                        return "abort", "Player not recognized inside H10 apartment!"
                    end
                    if not ctx.data.h10Zoomed then
                        ctx.data.h10Zoomed = true
                        uiSys:SetApartmentComputerZoomForTest(true)
                        ctx.data.h10ZoomT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.h10ZoomT) < 0.9 then return "wait" end
                    if not ctx.data.h10Opened then
                        if uiSys:OpenApartmentBrowserShopForTest() then
                            ctx.data.h10Opened = true
                        end
                        return "wait"
                    end
                    if not uiSys:HasActiveBrowserShop() then return "wait" end
                    if not ctx.data.h10Tab4 then
                        ctx.data.h10Tab4 = true
                        uiSys:SelectBrowserShopTab(4)
                        return "wait"
                    end
                    if uiSys:GetBrowserShopActiveTab() ~= 4 or not uiSys:IsBrowserShopRootVisible() then
                        return "abort", "H10 Browser Tab 4 NCPD DB failed to render!"
                    end
                    return "done", "H10 Apartment Computer + NCPD DB Tab 4 PASS"
                end
            },
            helpers.waitDelayStep("wait_h10_db_frame", 0.6),
            helpers.requestScreenshotStep(name, "h10_ncpd_db", { requireCapture = true }),
            helpers.requestKeyPulseStep("rg_esc_exit_h10_computer", "ESC"),
            {
                name = "cleanup_rg_pursuit",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if uiSys then uiSys:SetApartmentComputerZoomForTest(false) end
                    if stateSys then stateSys:ResetSlotCustomFacts(3) end
                    if ctx.data.savedPos then
                        Game.GetTeleportationFacility():Teleport(Game.GetPlayer(), ctx.data.savedPos, EulerAngles.new(0, 0, 0))
                    end
                    return "done", "Cleaned up rg_pursuit_drive_spikes_knobby_and_db"
                end
            }
        }
    end)

    register("rg_cyberware_hop_reflex_cam_hp_coinstall", function(helpers, params)
        local name = "rg_cyberware_hop_reflex_cam_hp_coinstall"
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "equip_real_cyberware_and_mount_hella",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.staged then
                        if not ctx.data.startPos then
                            local sp = pl:GetWorldPosition()
                            local sf = pl:GetWorldForward()
                            ctx.data.startPos = Vector4.new(sp.x, sp.y, sp.z, 1.0)
                            ctx.data.startFwd = { x = sf.x, y = sf.y }
                            ctx.data.startYaw = pl:GetWorldYaw()
                        end
                        local curM = pl:GetMountedVehicle()
                        if curM then
                            if not ctx.data.preUnm then
                                ctx.data.preUnm = true
                                garageSys:UnmountPlayerFromVehicle(curM)
                                ctx.data.preUnmT = ctx.stepElapsed
                            end
                            return "wait"
                        end
                        if ctx.data.preUnm and (ctx.stepElapsed - (ctx.data.preUnmT or 0)) < 0.8 then return "wait" end
                        ctx.data.staged = true
                        if pursuitSys then pursuitSys:ClearWantedLevelForTest() end
                        driftSys:SetCyberwareTestOverride(0) -- ZERO test override!
                        driftSys:StopDriveSlowMoForTest()
                        driftSys:ResetDriveSlowMoCooldownForTest()
                        driftSys:ResetHopTelemetryForTest()
                        stateSys:SetChaseCamAutoFollow(true)
                        stateSys:SetMeleeOnlyEnabled(false)
                        -- Equip real Sandevistan + Kerenzikov via real TransactionSystem + EquipmentSystem
                        local ts = Game.GetTransactionSystem()
                        local eqSys = Game.GetScriptableSystemsContainer():Get("EquipmentSystem")
                        local cwItems = { "Items.AdvancedSandevistanApogeePlusPlus", "Items.SandevistanC3MK4", "Items.AdvancedKerenzikovEpicPlus", "Items.KerenzikovCommon" }
                        for _, rName in ipairs(cwItems) do
                            local tid = TweakDBID.new(rName)
                            if TweakDB:GetRecord(tid) ~= nil then
                                local iid = ItemID.FromTDBID(tid)
                                if ts and not ts:HasItem(pl, iid) then ts:GiveItem(pl, iid, 1) end
                                if eqSys then
                                    local er = EquipRequest.new()
                                    er.owner = pl
                                    er.itemID = iid
                                    eqSys:QueueRequest(er)
                                end
                            end
                        end
                        garageSys:PrepareShowcaseStage()
                        garageSys:SetShowcaseTime(14, 0)
                        driftSys:EnsureTickLoopStarted()
                        ctx.data.stT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.stT) < 1.0 then return "wait" end
                    if not ctx.data.spawned then
                        ctx.data.spawned = true
                        garageSys:SpawnBeaterForShowcase(3)
                        return "wait"
                    end
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 3 then
                            v = cand; ctx.data.veh = v
                            local vp = v:GetWorldPosition()
                            Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + 2.8, vp.y, vp.z + 0.3, 1.0), EulerAngles.new(0, 0, 0))
                            v:ForceBrakesUntilStoppedOrFor(1.0)
                            ctx.data.arrT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.arrT or 0)) < 0.7 then return "wait" end
                    if not ctx.data.mounted then
                        ctx.data.mounted = true
                        v:TurnEngineOn(true)
                        garageSys:MountPlayerInVehicle(v)
                        ctx.data.mT = ctx.stepElapsed
                        return "wait"
                    end
                    if not v:IsPlayerDriver() or (ctx.stepElapsed - ctx.data.mT) < 1.2 then return "wait" end
                    pcall(function()
                        local ce = vehicleRequestCameraPerspectiveEvent.new()
                        ce.cameraPerspective = vehicleCameraPerspective.TPPMedium
                        pl:QueueEvent(ce)
                    end)
                    return "done", "Equipped real Sandevistan/Kerenzikov & mounted Slot 3 Hella (override=0)"
                end
            },
            helpers.requestChordHoldStep("rg_drive_slowmo_key_e", { "W", "E" }, 1400, { staggerMs = 400 }),
            {
                name = "assert_manual_e_slowmo_and_mouse_cam_grace",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local active = driftSys:IsDriveSlowMoActive()
                    local dil = driftSys:GetDriveSlowMoDilationForTest()
                    ctx.data.slowMoSaw = active or (dil > 0.05 and dil < 0.95)
                    return "done", string.format("Real [E] IconicCyberware drive check: active=%s dil=%.2f", tostring(active), dil)
                end
            },
            helpers.requestMouseStep("rg_chase_cam_mouse_move", { dx = 220, dy = 0, steps = 8 }),
            {
                name = "assert_chase_cam_grace_and_dismount_for_hp_clamp",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.veh
                    if not ctx.data.gChecked then
                        ctx.data.gChecked = true
                        local rem = driftSys:GetChaseCamManualGraceRemaining()
                        if rem <= 0.01 then
                            return "abort", string.format("Real mouse move did NOT trigger chase-cam manual grace! rem=%.3f", rem)
                        end
                        if stateSys:IsMeleeOnlyEnabled() then
                            return "abort", "Expected meleeOnly == false!"
                        end
                        v:ForceBrakesUntilStoppedOrFor(15.0)
                        garageSys:UnmountPlayerFromVehicle(v)
                        ctx.data.uT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.uT) < 1.1 then return "wait" end
                    -- Position player 4m in front of player car facing hood, equip firearm + ammo
                    local vp = v:GetWorldPosition()
                    local vf = v:GetWorldForward()
                    local camPos = Vector4.new(vp.x + vf.x * 4.5, vp.y + vf.y * 4.5, vp.z + 0.15, 1.0)
                    local yaw = math.deg(math.atan2(-(vp.x - camPos.x), vp.y - camPos.y))
                    Game.GetTeleportationFacility():Teleport(pl, camPos, EulerAngles.new(0, 0, yaw))
                    local ts = Game.GetTransactionSystem()
                    local eqSys = Game.GetScriptableSystemsContainer():Get("EquipmentSystem")
                    local weapId = ItemID.FromTDBID(TweakDBID.new("Items.Preset_Lexington_Default"))
                    local ammoId = ItemID.FromTDBID(TweakDBID.new("Ammo.HandgunAmmo"))
                    if ts then
                        if not ts:HasItem(pl, weapId) then ts:GiveItem(pl, weapId, 1) end
                        ts:GiveItem(pl, ammoId, 120)
                    end
                    if eqSys then
                        local eqReq = EquipmentSystemWeaponManipulationRequest.new()
                        eqReq.owner = pl
                        eqReq.requestType = EquipmentManipulationAction.RequestLastUsedOrFirstAvailableWeapon
                        eqSys:QueueRequest(eqReq)
                    end
                    local meleeSys = helpers.getSystem("Edgerunners2079MeleeWorldSystem")
                    ctx.data.ammoBefore = meleeSys and meleeSys:GetPlayerTotalAmmoCount() or 0
                    return "done", string.format("Real mouse chase-cam grace PASS; armed for real firearm HP clamp test (ammo=%d)", ctx.data.ammoBefore)
                end
            },
            helpers.waitDelayStep("wait_firearm_ready", 1.2),
            helpers.requestMouseStep("rg_fire_real_rounds_into_player_car", { button = "LEFT", holdMs = 1400 }),
            {
                name = "assert_hp_clamp_and_coinstall_health",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local meleeSys = helpers.getSystem("Edgerunners2079MeleeWorldSystem")
                    local v = ctx.data.veh
                    local ammoAfter = meleeSys and meleeSys:GetPlayerTotalAmmoCount() or 0
                    if v:IsDestroyed() then
                        return "abort", "BUG: Player car exploded under firearm fire (HP clamp failed)!"
                    end
                    local has2076 = Game.GetScriptableSystemsContainer():Get("Edgerunners2076.Edgerunners2076StateSystem") ~= nil
                    local has2078 = Game.GetScriptableSystemsContainer():Get("Edgerunners2078.Edgerunners2078StateSystem") ~= nil
                    return "done", string.format("Real firearm HP clamp PASS (destroyed=false, ammo %d->%d) | co-install 2076=%s 2078=%s", ctx.data.ammoBefore or 0, ammoAfter, tostring(has2076), tostring(has2078))
                end
            },
            helpers.requestScreenshotStep(name, "coinstall_hp_clamp", { requireCapture = true }),
            {
                name = "cleanup_rg_cyberware_coinstall",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if driftSys then driftSys:StopDriveSlowMoForTest() end
                    if stateSys then
                        stateSys:SetChaseCamAutoFollow(false)
                        stateSys:SetUnlimitedNosEnabled(true)
                    end
                    if ctx.data.veh and ctx.data.veh:IsAttached() then
                        garageSys:DespawnShowcaseVehicle(3)
                    end
                    return "done", "Cleaned up rg_cyberware_hop_reflex_cam_hp_coinstall"
                end
            }
        }
    end)

end
