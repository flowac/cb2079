-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (visual_showcase_and_decals)
-- Loaded via loadfile("scenarios/visual_showcase_and_decals.lua") by scenarios.lua.

return function(register, shared)
    local assertTrue = shared.assertTrue

    register("car_mods_visual_showcase", function(helpers, params)
        local name = "car_mods_visual_showcase"
        local steps = {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prepare_daylight_stage",
                fn = function(_, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not garageSys then
                        return "abort", "Missing Edgerunners2079GarageTuningSystem"
                    end
                    if not garageSys:PrepareShowcaseLotStage() then
                        return "abort", "PrepareShowcaseLotStage() returned false"
                    end
                    return "done", "daylight stage (13:30) prepared on open parking lot"
                end
            },
            helpers.waitGameplayReadyStep("wait_daylight_settle", 2.5)
        }

        local beaters = {
            {
                slot = 1, label = "maimai", dist = 5.2,
                frontKit = 2, frontShot = "maimai_touge_te37_front34",
                rearKit  = 4, rearShot  = "maimai_cyber_turbo_rear34",
                hoodShot = "maimai_hood_ecu", hoodYaw = 0.0, hoodDist = 3.2
            },
            {
                slot = 2, label = "galena", dist = 5.8,
                frontKit = 1, frontShot = "galena_rally_groupb_front34",
                rearKit  = 2, rearShot  = "galena_tarmac_gt_rear34",
                hoodShot = nil, hoodYaw = 175.0, hoodDist = 3.6
            },
            {
                slot = 3, label = "hella", dist = 5.8,
                frontKit = 1, frontShot = "hella_interceptor_front34",
                rearKit  = 3, rearShot  = "hella_pursuit_gt_rear34",
                hoodShot = "hella_hood_ecu", hoodYaw = 175.0, hoodDist = 3.6
            },
            {
                slot = 4, label = "hozuki", dist = 5.8,
                frontKit = 1, frontShot = "hozuki_rocket_ducktail_front34",
                rearKit  = 2, rearShot  = "hozuki_touge_te37_rear34",
                hoodShot = nil, hoodYaw = 175.0, hoodDist = 3.6
            }
        }

        local function addParkSummonedVehicleSteps(stepsTbl, label, vehKey)
            table.insert(stepsTbl, {
                name = "park_ai_" .. label,
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local player = Game.GetPlayer()
                    local v = ctx.data[vehKey]
                    if not player or not v then
                        return "abort", "Missing player or vehicle for park_ai_" .. label
                    end
                    if not ctx.data.showcaseStagePos then
                        local pPos = player:GetWorldPosition()
                        ctx.data.showcaseStagePos = Vector4.new(pPos.x, pPos.y, pPos.z, 1.0)
                        ctx.data.showcaseStageYaw = player:GetWorldYaw()
                    end
                    -- Keep player 2.5m beside v with engine off + brakes locked until v stops (<0.5 m/s) for 0.35s,
                    -- guaranteeing CP2077 summon autopilot hits <5m arrival and permanently shuts off.
                    local vPos = v:GetWorldPosition()
                    Game.GetTeleportationFacility():Teleport(
                        player,
                        Vector4.new(vPos.x + 2.5, vPos.y, vPos.z + 0.3, 1.0),
                        EulerAngles.new(0.0, 0.0, ctx.data.showcaseStageYaw or 0.0)
                    )
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y + vel.z * vel.z)
                    local stopKey = "parkStopStart_" .. label
                    if spd < 0.5 then
                        if not ctx.data[stopKey] then
                            ctx.data[stopKey] = ctx.stepElapsed
                        end
                        if (ctx.stepElapsed - ctx.data[stopKey]) >= 0.35 and ctx.stepElapsed >= 0.6 then
                            return "done", string.format("%s summon AI parked cleanly (spd=%.2f)", label, spd)
                        end
                    else
                        ctx.data[stopKey] = nil
                    end
                    return "wait"
                end
            })
            table.insert(stepsTbl, {
                name = "return_stage_" .. label,
                fn = function(ctx, _)
                    local player = Game.GetPlayer()
                    local v = ctx.data[vehKey]
                    if player and ctx.data.showcaseStagePos then
                        Game.GetTeleportationFacility():Teleport(
                            player,
                            ctx.data.showcaseStagePos,
                            EulerAngles.new(0.0, 0.0, ctx.data.showcaseStageYaw or 0.0)
                        )
                    end
                    if v then
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(15.0)
                    end
                    return "done", label .. " player returned to showcase stage"
                end
            })
        end

        for _, b in ipairs(beaters) do
            table.insert(steps, {
                name = "spawn_" .. b.label,
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    local key = "spawned_" .. b.label
                    if not ctx.data[key] then
                        ctx.data[key] = true
                        if not garageSys:SpawnBeaterForShowcase(b.slot) then
                            return "abort", "SpawnBeaterForShowcase failed for slot " .. tostring(b.slot)
                        end
                        return "wait"
                    end
                    local v = garageSys:GetLastAttachedVehicle()
                    if v and stateSys:GetSlotForRecord(v:GetRecordID()) == b.slot then
                        ctx.data.activeShowcaseVeh = v
                        return "done", b.label .. " attached"
                    end
                    return "wait"
                end
            })
            addParkSummonedVehicleSteps(steps, b.label, "activeShowcaseVeh")
            table.insert(steps, {
                name = "stage_front_" .. b.label,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.activeShowcaseVeh
                    if not v or not garageSys:StageShowcaseVehicle(v, b.slot, b.frontKit, b.dist, 140.0) then
                        return "abort", "StageShowcaseVehicle front failed for " .. b.label
                    end
                    return "done", b.label .. " front34 kit=" .. tostring(b.frontKit)
                end
            })
            table.insert(steps, helpers.waitDelayStep("wait_front_stream_" .. b.label, 1.5))
            table.insert(steps, helpers.requestScreenshotStep(name, b.frontShot))

            table.insert(steps, {
                name = "stage_rear_" .. b.label,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.activeShowcaseVeh
                    if not v or not garageSys:StageShowcaseVehicle(v, b.slot, b.rearKit, b.dist, -45.0) then
                        return "abort", "StageShowcaseVehicle rear failed for " .. b.label
                    end
                    return "done", b.label .. " rear34 kit=" .. tostring(b.rearKit)
                end
            })
            table.insert(steps, helpers.waitDelayStep("wait_rear_stream_" .. b.label, 1.5))
            table.insert(steps, helpers.requestScreenshotStep(name, b.rearShot))

            if b.hoodShot then
                table.insert(steps, {
                    name = "stage_hood_ecu_" .. b.label,
                    fn = function(ctx, _)
                        local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                        local v = ctx.data.activeShowcaseVeh
                        if not v or not garageSys:StageShowcaseVehicle(v, b.slot, b.frontKit, b.hoodDist or 3.6, b.hoodYaw or 175.0) then
                            return "abort", "StageShowcaseVehicle hood-view failed for " .. b.label
                        end
                        return "done", b.label .. " staged for real hood-open (yaw=" .. tostring(b.hoodYaw) .. ")"
                    end
                })
                table.insert(steps, helpers.waitDelayStep("wait_hood_stream_" .. b.label, 1.0))
                table.insert(steps, {
                    name = "open_hood_real_" .. b.label,
                    fn = function(ctx, _)
                        local v = ctx.data.activeShowcaseVeh
                        local vc = v and v:GetVehicleComponent() or nil
                        if not vc or not vc:Cb2079DispatchRealHoodEvent(true) then
                            return "abort", "Cb2079DispatchRealHoodEvent(true) failed on " .. b.label
                        end
                        return "done", b.label .. " dispatched real VehicleOpenHood"
                    end
                })
                table.insert(steps, helpers.waitDelayStep("wait_hood_anim_" .. b.label, 1.0))
                table.insert(steps, {
                    name = "assert_hood_ecu_visible_" .. b.label,
                    fn = function(ctx, _)
                        local v = ctx.data.activeShowcaseVeh
                        local vc = v and v:GetVehicleComponent() or nil
                        if not vc or not vc:Cb2079IsEcuLaptopEnabled() then
                            return "abort", "Real VehicleOpenHood did not reveal cb2079_ecu_laptop on " .. b.label
                        end
                        return "done", b.label .. " real hood-open revealed cb2079_ecu_laptop=true"
                    end
                })
                table.insert(steps, helpers.requestScreenshotStep(name, b.hoodShot, { requireCapture = true }))
            end

            table.insert(steps, {
                name = "despawn_" .. b.label,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if garageSys then
                        garageSys:DespawnShowcaseVehicle(b.slot)
                    end
                    ctx.data.activeShowcaseVeh = nil
                    return "done", b.label .. " despawned"
                end
            })
        end

        -- Stance showcase: Slammed MaiMai, Lifted Galena, AND Slammed + Turbofan Hella (side profile + front 3/4 for tire-ground QA!)
        local stanceDemos = {
            { slot = 1, stance = 1, camber = 2, kit = 2, dist = 5.2, yaw = 140.0, label = "maimai_slammed", shot = "maimai_slammed_camber_front34" },
            { slot = 2, stance = 2, camber = 1, kit = 1, dist = 5.8, yaw = 140.0, label = "galena_lifted",  shot = "galena_lifted_camber_front34" },
            { slot = 3, stance = 1, camber = 2, kit = 4, dist = 6.2, yaw =  90.0, label = "hella_slammed_turbofan", shot = "hella_slammed_turbofan_side" }
        }
        for _, sd in ipairs(stanceDemos) do
            table.insert(steps, {
                name = "spawn_" .. sd.label,
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    local key = "spawned_" .. sd.label
                    if not ctx.data[key] then
                        ctx.data[key] = true
                        if not garageSys:SpawnBeaterStanceForShowcase(sd.slot, sd.stance) then
                            return "abort", "SpawnBeaterStanceForShowcase failed for " .. sd.label
                        end
                        return "wait"
                    end
                    local v = garageSys:GetLastAttachedVehicle()
                    if v and stateSys:GetSlotForRecord(v:GetRecordID()) == sd.slot then
                        ctx.data.activeShowcaseVeh = v
                        return "done", sd.label .. " attached"
                    end
                    return "wait"
                end
            })
            addParkSummonedVehicleSteps(steps, sd.label, "activeShowcaseVeh")
            table.insert(steps, {
                name = "stage_" .. sd.label,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.activeShowcaseVeh
                    if not v or not garageSys:StageShowcaseVehicle(v, sd.slot, sd.kit, sd.dist, sd.yaw or 140.0) then
                        return "abort", "StageShowcaseVehicle failed for " .. sd.label
                    end
                    garageSys:ApplyCamberToVehicle(v, sd.camber)
                    return "done", sd.label .. " staged with camber=" .. tostring(sd.camber)
                end
            })
            table.insert(steps, helpers.waitDelayStep("wait_stream_" .. sd.label, 1.5))
            table.insert(steps, helpers.requestScreenshotStep(name, sd.shot))
            table.insert(steps, {
                name = "despawn_" .. sd.label,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if garageSys then
                        garageSys:DespawnShowcaseStanceVehicle(sd.slot, sd.stance)
                    end
                    ctx.data.activeShowcaseVeh = nil
                    return "done", sd.label .. " despawned"
                end
            })
        end

        -- Kit #5 Free-Spinning Spinner Showcase + Live 60 Hz Flywheel Coast Verification
        table.insert(steps, {
            name = "spawn_maimai_spinner",
            timeoutSec = 10.0,
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                if not garageSys or not stateSys then
                    return "abort", "Missing GarageTuningSystem or StateSystem"
                end
                if not ctx.data.spawned_maimai_spinner then
                    ctx.data.spawned_maimai_spinner = true
                    if not garageSys:SpawnBeaterForShowcase(1) then
                        return "abort", "SpawnBeaterForShowcase(1) failed for spinner demo"
                    end
                    return "wait"
                end
                local v = garageSys:GetLastAttachedVehicle()
                if v and stateSys:GetSlotForRecord(v:GetRecordID()) == 1 then
                    ctx.data.activeShowcaseVeh = v
                    return "done", "maimai attached for Kit #5 DUB SPINNER"
                end
                return "wait"
            end
        })
        addParkSummonedVehicleSteps(steps, "maimai_spinner", "activeShowcaseVeh")
        table.insert(steps, {
            name = "stage_maimai_dub_spinner",
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local v = ctx.data.activeShowcaseVeh
                if not v or not garageSys:StageShowcaseVehicle(v, 1, 5, 5.2, 140.0) then
                    return "abort", "StageShowcaseVehicle failed for MaiMai DUB SPINNER"
                end
                return "done", "maimai DUB SPINNER staged"
            end
        })
        table.insert(steps, helpers.waitDelayStep("wait_maimai_spinner_stream", 1.5))
        table.insert(steps, helpers.requestScreenshotStep(name, "maimai_dub_spinner_front34"))
        table.insert(steps, {
            name = "verify_maimai_spinner_60hz_coast",
            timeoutSec = 5.0,
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local v = ctx.data.activeShowcaseVeh
                if not v or not garageSys then
                    return "abort", "Missing vehicle or GarageTuningSystem for spinner coast test"
                end
                if not ctx.data.spinnerCoastStarted then
                    local vc = v:GetVehicleComponent()
                    if not vc or not vc:Cb2079HasSpinnerComponents() then
                        return "abort", "MaiMai Kit #5 missing cb2079_spinner_{fl,fr,bl,br} components!"
                    end
                    if not garageSys:TriggerSpinnerCoastForTest(v, 18.0) then
                        return "abort", "TriggerSpinnerCoastForTest(v, 18.0) returned false"
                    end
                    ctx.data.spinnerCoastStarted = true
                    return "wait"
                end
                if ctx.stepElapsed < 0.6 then
                    return "wait"
                end
                local ticks = garageSys:GetSpinnerTickCount()
                local cumRad = garageSys:GetSpinnerCumulativeRad()
                local omega = garageSys:GetSpinnerOmega()
                if ticks < 15 or cumRad <= 1.0 or omega <= 5.0 or omega >= 18.0 then
                    return "abort", string.format("Spinner 60Hz coast out of range: ticks=%d cumRad=%.2f omega=%.2f", ticks, cumRad, omega)
                end
                return "done", string.format("spinner 60Hz coast OK: ticks=%d cumRad=%.2f omega=%.2f", ticks, cumRad, omega)
            end
        })
        table.insert(steps, helpers.requestScreenshotStep(name, "maimai_dub_spinner_rotated"))
        table.insert(steps, {
            name = "snap_maimai_spinner_before_20m",
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local player = Game.GetPlayer()
                local v = ctx.data.activeShowcaseVeh
                if v and player and garageSys then
                    local pPos = player:GetWorldPosition()
                    ctx.data.spinnerOrigPlayerPos = Vector4.new(pPos.x, pPos.y, pPos.z, 1.0)
                    ctx.data.spinnerOrigPlayerYaw = player:GetWorldYaw()
                    -- Teleport player 3.5m beside v so summon autopilot immediately completes and parks v!
                    local vPos = v:GetWorldPosition()
                    local nearP = Vector4.new(vPos.x + 3.5, vPos.y, vPos.z + 0.3, 1.0)
                    Game.GetTeleportationFacility():Teleport(player, nearP, EulerAngles.new(0.0, 0.0, ctx.data.spinnerOrigPlayerYaw))
                    v:ForceBrakesUntilStoppedOrFor(10.0)
                    garageSys:EnsureSpinnerLoopForVehicle(v)
                end
                return "done", "teleported player 3.5m beside MaiMai so summon AI parks cleanly"
            end
        })
        table.insert(steps, helpers.waitDelayStep("wait_maimai_spinner_snap_20m", 0.8))
        table.insert(steps, {
            name = "verify_maimai_spinner_20m_proximity",
            timeoutSec = 10.0,
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local player = Game.GetPlayer()
                local v = ctx.data.activeShowcaseVeh
                if not v or not garageSys or not player then
                    return "abort", "Missing vehicle, player, or GarageTuningSystem for 20m spinner test"
                end
                local phase = ctx.data.spinnerProxPhase or 0
                if phase == 0 then
                    -- Phase 0: V is ~3.5m away -> spinner MUST stay ON >= 4.0 rad/s
                    if not garageSys:IsSpinnerWithinPlayerRange() or not garageSys:IsSpinnerLoopRunning() or math.abs(garageSys:GetSpinnerOmega()) < 4.0 then
                        return "abort", string.format("Spinner not running within 20m: dist=%.1f running=%s omega=%.2f",
                            garageSys:GetSpinnerPlayerDist(), tostring(garageSys:IsSpinnerLoopRunning()), garageSys:GetSpinnerOmega())
                    end
                    local vPos = v:GetWorldPosition()
                    ctx.data.spinnerVehParkedPos = Vector4.new(vPos.x, vPos.y, vPos.z, 1.0)
                    -- Move player 28m away from the parked car -> spinner MUST pause cleanly
                    local farP = Vector4.new(vPos.x, vPos.y + 28.0, vPos.z + 0.5, 1.0)
                    Game.GetTeleportationFacility():Teleport(player, farP, EulerAngles.new(0.0, 0.0, ctx.data.spinnerOrigPlayerYaw or 0.0))
                    v:ForceBrakesUntilStoppedOrFor(5.0)
                    ctx.data.spinnerProxPhase = 1
                    ctx.data.spinnerFarStart = ctx.stepElapsed
                    return "wait"
                elseif phase == 1 then
                    -- Phase 1: wait for spinner to pause cleanly beyond 20m
                    local elapsedFar = ctx.stepElapsed - ctx.data.spinnerFarStart
                    if elapsedFar < 0.25 then
                        return "wait"
                    end
                    if garageSys:IsSpinnerLoopRunning() then
                        if elapsedFar > 5.0 then
                            return "abort", string.format("Spinner did not pause >20m after %.1fs: dist=%.1f omega=%.2f",
                                elapsedFar, garageSys:GetSpinnerPlayerDist(), garageSys:GetSpinnerOmega())
                        end
                        return "wait"
                    end
                    local farDist = garageSys:GetSpinnerPlayerDist()
                    if farDist <= 20.0 or farDist > 120.0 then
                        return "abort", string.format("Expected attached car in (20..120]m when paused, got %.1fm", farDist)
                    end
                    -- Phase 2: bring player back within ~3.5m -> spinner MUST auto-wake cleanly
                    local vp = ctx.data.spinnerVehParkedPos
                    Game.GetTeleportationFacility():Teleport(player, Vector4.new(vp.x + 3.5, vp.y, vp.z + 0.3, 1.0), EulerAngles.new(0.0, 0.0, ctx.data.spinnerOrigPlayerYaw or 0.0))
                    ctx.data.spinnerProxPhase = 2
                    ctx.data.spinnerReturnStart = ctx.stepElapsed
                    return "wait"
                else
                    local elapsedRet = ctx.stepElapsed - ctx.data.spinnerReturnStart
                    if not garageSys:IsSpinnerLoopRunning() then
                        if elapsedRet > 3.0 then
                            return "abort", string.format("Spinner did not auto-wake <=20m after %.1fs: dist=%.1f omega=%.2f",
                                elapsedRet, garageSys:GetSpinnerPlayerDist(), garageSys:GetSpinnerOmega())
                        end
                        return "wait"
                    end
                    local wakeOmega = math.abs(garageSys:GetSpinnerOmega())
                    if wakeOmega < 4.0 then
                        return "abort", string.format("Spinner woke below 4.0 rad/s floor: %.2f", wakeOmega)
                    end
                    if ctx.data.spinnerOrigPlayerPos then
                        Game.GetTeleportationFacility():Teleport(player, ctx.data.spinnerOrigPlayerPos, EulerAngles.new(0.0, 0.0, ctx.data.spinnerOrigPlayerYaw or 0.0))
                    end
                    return "done", string.format("spinner 20m proximity OK: paused >20m, auto-woke <=20m (omega=%.2f)", wakeOmega)
                end
            end
        })
        table.insert(steps, {
            name = "despawn_maimai_spinner",
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                if garageSys then
                    garageSys:StopSpinnerTickLoop()
                    garageSys:DespawnShowcaseVehicle(1)
                end
                ctx.data.activeShowcaseVeh = nil
                return "done", "maimai spinner despawned"
            end
        })

        table.insert(steps, {
            name = "spawn_galena_spinner",
            timeoutSec = 10.0,
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                if not garageSys or not stateSys then
                    return "abort", "Missing GarageTuningSystem or StateSystem"
                end
                if not ctx.data.spawned_galena_spinner then
                    ctx.data.spawned_galena_spinner = true
                    if not garageSys:SpawnBeaterForShowcase(2) then
                        return "abort", "SpawnBeaterForShowcase(2) failed for spinner demo"
                    end
                    return "wait"
                end
                local v = garageSys:GetLastAttachedVehicle()
                if v and stateSys:GetSlotForRecord(v:GetRecordID()) == 2 then
                    ctx.data.activeShowcaseVeh = v
                    return "done", "galena attached for Kit #5 CYBER SPINNER"
                end
                return "wait"
            end
        })
        addParkSummonedVehicleSteps(steps, "galena_spinner", "activeShowcaseVeh")
        table.insert(steps, {
            name = "stage_galena_cyber_spinner",
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local v = ctx.data.activeShowcaseVeh
                if not v or not garageSys:StageShowcaseVehicle(v, 2, 5, 5.8, 140.0) then
                    return "abort", "StageShowcaseVehicle failed for Galena CYBER SPINNER"
                end
                return "done", "galena CYBER SPINNER staged"
            end
        })
        table.insert(steps, helpers.waitDelayStep("wait_galena_spinner_stream", 1.5))
        table.insert(steps, helpers.requestScreenshotStep(name, "galena_cyber_spinner_front34"))
        table.insert(steps, {
            name = "despawn_galena_spinner",
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                if garageSys then
                    garageSys:StopSpinnerTickLoop()
                    garageSys:DespawnShowcaseVehicle(2)
                end
                ctx.data.activeShowcaseVeh = nil
                return "done", "galena spinner despawned"
            end
        })

        return steps
    end)

    register("neon_underglow_and_nos_purge", function(helpers, params)
        local name = "neon_underglow_and_nos_purge"
        return {
            helpers.waitGameplayReadyStep("wait_ready", 3.0),
            {
                name = "prepare_night_stage",
                fn = function(_, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not garageSys or not garageSys:PrepareShowcaseStage() then
                        return "abort", "PrepareShowcaseStage failed"
                    end
                    garageSys:SetShowcaseTime(23, 30)
                    return "done", "nighttime (23:30) open-road stage ready"
                end
            },
            helpers.waitGameplayReadyStep("wait_night_settle", 3.0),
            {
                name = "spawn_slammed_maimai_night",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    if not ctx.data.nightSpawnClean then
                        ctx.data.nightSpawnClean = true
                        garageSys:DespawnShowcaseStanceVehicle(1, 1)
                        ctx.data.nightVeh = nil
                    end
                    if not ctx.data.spawnedNight then
                        ctx.data.spawnedNight = true
                        if not garageSys:SpawnBeaterStanceForShowcase(1, 1) then
                            return "abort", "SpawnBeaterStanceForShowcase(1, 1) failed"
                        end
                        return "wait"
                    end
                    local v = garageSys:ResolveLiveVehicleForSlot(1)
                    if not v or not v:IsAttached() or stateSys:GetSlotForRecord(v:GetRecordID()) ~= 1 then
                        local latest = garageSys:GetLastAttachedVehicle()
                        if latest and latest:IsAttached() and stateSys:GetSlotForRecord(latest:GetRecordID()) == 1 then
                            v = latest
                        end
                    end
                    if v and v:IsAttached() and stateSys:GetSlotForRecord(v:GetRecordID()) == 1 then
                        ctx.data.nightVeh = v
                        if not ctx.data.nightAttachT then
                            ctx.data.nightAttachT = ctx.stepElapsed
                            return "wait"
                        end
                        if (ctx.stepElapsed - ctx.data.nightAttachT) < 3.0 then return "wait" end
                        return "done", "slammed MaiMai attached and streamed for 3.0s"
                    end
                    if not ctx.data.nightSpawnRetried and ctx.stepElapsed >= 6.0 then
                        ctx.data.nightSpawnRetried = true
                        garageSys:DespawnShowcaseStanceVehicle(1, 1)
                        if not garageSys:SpawnBeaterStanceForShowcase(1, 1) then
                            return "abort", "SpawnBeaterStanceForShowcase(1, 1) retry failed"
                        end
                    end
                    return "wait"
                end
            },
            {
                name = "park_ai_slammed_maimai_night",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local player = Game.GetPlayer()
                    local v = ctx.data.nightVeh
                    if not player or not v then
                        return "abort", "Missing player or nightVeh"
                    end
                    if not ctx.data.nightStagePos then
                        local pPos = player:GetWorldPosition()
                        ctx.data.nightStagePos = Vector4.new(pPos.x, pPos.y, pPos.z, 1.0)
                        ctx.data.nightStageYaw = player:GetWorldYaw()
                    end
                    local vPos = v:GetWorldPosition()
                    Game.GetTeleportationFacility():Teleport(
                        player,
                        Vector4.new(vPos.x + 2.5, vPos.y, vPos.z + 0.3, 1.0),
                        EulerAngles.new(0.0, 0.0, ctx.data.nightStageYaw or 0.0)
                    )
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y + vel.z * vel.z)
                    if spd < 0.5 then
                        if not ctx.data.nightParkStopStart then
                            ctx.data.nightParkStopStart = ctx.stepElapsed
                        end
                        if (ctx.stepElapsed - ctx.data.nightParkStopStart) >= 0.35 and ctx.stepElapsed >= 0.6 then
                            return "done", string.format("night MaiMai summon AI parked cleanly (spd=%.2f)", spd)
                        end
                    else
                        ctx.data.nightParkStopStart = nil
                    end
                    return "wait"
                end
            },
            {
                name = "return_stage_night",
                fn = function(ctx, _)
                    local player = Game.GetPlayer()
                    local v = ctx.data.nightVeh
                    if player and ctx.data.nightStagePos then
                        Game.GetTeleportationFacility():Teleport(
                            player,
                            ctx.data.nightStagePos,
                            EulerAngles.new(0.0, 0.0, ctx.data.nightStageYaw or 0.0)
                        )
                    end
                    if v then
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(15.0)
                    end
                    return "done", "player returned to night stage"
                end
            },
            {
                name = "stage_front_and_enable_underglow",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.nightVeh
                    if not v or not garageSys:StageShowcaseVehicle(v, 1, 5, 5.2, 140.0) then
                        return "abort", "StageShowcaseVehicle failed"
                    end
                    garageSys:ApplyCamberToVehicle(v, 2)
                    return "done", "slammed MaiMai DUB SPINNER staged"
                end
            },
            helpers.waitDelayStep("wait_night_app_stream", 3.0),
            {
                name = "verify_4_zone_underglow",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.nightVeh
                    if not v or not garageSys then
                        return "abort", "Missing vehicle or GarageTuningSystem"
                    end
                    garageSys:ApplyLightChannelToVehicle(v, 3, 2)
                    local vc = v:GetVehicleComponent()
                    if not vc then
                        return "abort", "Missing VehicleComponent"
                    end
                    local col = garageSys:MakePresetColor(2)
                    local cnt = vc:Cb2079ApplyUnderglow(col, true)
                    if cnt ~= 4 then
                        return "abort", "Expected 4/4 cb2079_underglow_* lights active, got " .. tostring(cnt)
                    end
                    return "done", "Hot Magenta neon underglow active (4/4 lights)"
                end
            },
            helpers.waitDelayStep("wait_underglow_settle", 0.4),
            helpers.requestScreenshotStep(name, "neon_underglow_night_front34"),
            {
                name = "verify_standstill_nos_purge",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.nightVeh
                    if not v or not driftSys then
                        return "abort", "Missing vehicle or DriftPhysicsSystem"
                    end
                    if not ctx.data.purgeStarted then
                        ctx.data.purgeBefore = driftSys:GetNosPurgeCount()
                        if not driftSys:TriggerNosPurgeForTest(v) then
                            return "abort", "TriggerNosPurgeForTest(v) returned false"
                        end
                        ctx.data.purgeStarted = true
                        return "wait"
                    end
                    if ctx.stepElapsed < 0.6 then
                        return "wait"
                    end
                    if not driftSys:IsNosPurgeActive() or driftSys:GetNosPurgeCount() <= (ctx.data.purgeBefore or 0) then
                        return "abort", string.format("NOS purge failed: active=%s count=%d->%d", tostring(driftSys:IsNosPurgeActive()), ctx.data.purgeBefore or 0, driftSys:GetNosPurgeCount())
                    end
                    return "done", string.format("standstill NOS purge active (timer=%.2fs count=%d)", driftSys:GetNosPurgeTimer(), driftSys:GetNosPurgeCount())
                end
            },
            helpers.requestScreenshotStep(name, "nos_purge_standstill_smoke"),
            {
                name = "stage_rear_and_nos_exhaust_glow",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.nightVeh
                    if not v or not garageSys or not driftSys then
                        return "abort", "Missing systems or vehicle"
                    end
                    driftSys:StopNosPurge()
                    if not garageSys:StageShowcaseVehicle(v, 1, 5, 5.2, -45.0) then
                        return "abort", "Rear 3/4 StageShowcaseVehicle failed"
                    end
                    garageSys:ApplyLightChannelToVehicle(v, 3, 1)
                    if not driftSys:TriggerNosExhaustVisualForTest(v, true) then
                        return "abort", "TriggerNosExhaustVisualForTest(v, true) failed"
                    end
                    local vc = v:GetVehicleComponent()
                    local nosCnt = vc and vc:Cb2079SetNosExhaustLight(true) or 0
                    if nosCnt ~= 1 then
                        return "abort", "Expected cb2079_nos_light active (1/1), got " .. tostring(nosCnt)
                    end
                    return "done", "Rear 3/4 Cyber Cyan underglow + electric blue NOS exhaust glow active"
                end
            },
            helpers.waitDelayStep("wait_exhaust_glow_settle", 0.4),
            helpers.requestScreenshotStep(name, "nos_exhaust_glow_rear34"),
            {
                name = "verify_dynamic_non_fwd_wheelie_and_javelina_slot15",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not driftSys or not stateSys then
                        return "abort", "Missing systems for wheelie & Javelina Slot 15 check"
                    end
                    if not ctx.data.hellaWheelieSpawned then
                        -- 1. Verify Slot 15 Javelina mapping, non-FWD acceptance, FWD rejection & persistence
                        local javId = TweakDBID.new("Vehicle.v_sport2_quadra_type66_nomad_player")
                        local fwdGalenaId = TweakDBID.new("Vehicle.v_standard2_thorton_galena_player")
                        if stateSys:GetSlotForRecord(javId) ~= 15 or stateSys:GetSlotDisplayName(15) ~= "Quadra Type-66 'Javelina'" then
                            return "abort", "Javelina Slot 15 mapping mismatch: slot=" .. tostring(stateSys:GetSlotForRecord(javId)) .. " name=" .. tostring(stateSys:GetSlotDisplayName(15))
                        end
                        if not driftSys:IsRecordWheelieEligible(javId) then
                            return "abort", "AWD Javelina (Slot 15) must be wheelie-eligible via TweakDB!"
                        end
                        if driftSys:IsRecordWheelieEligible(fwdGalenaId) then
                            return "abort", "Pure FWD vanilla Galena must be rejected by IsRecordWheelieEligible!"
                        end
                        garageSys:SetSlotPaintPreset(15, 2)
                        if stateSys:GetSlotPaint(15) ~= 2 then
                            return "abort", "Slot 15 Javelina SetSlotPaintPreset(15, 2) did not persist"
                        end
                        stateSys:ResetSlotCustomFacts(15)

                        -- 2. RWD Slammed MaiMai IS now dynamically wheelie-eligible (non-FWD!)
                        local maimai = ctx.data.nightVeh
                        if maimai then
                            if not driftSys:IsNosWheelieEligible(maimai) then
                                return "abort", "RWD MaiMai must be dynamically NOS wheelie eligible!"
                            end
                            driftSys:TriggerNosExhaustVisualForTest(maimai, false)
                        end
                        garageSys:StopSpinnerTickLoop()
                        garageSys:DespawnShowcaseStanceVehicle(1, 1)
                        ctx.data.nightVeh = nil
                        ctx.data.hellaWheelieSpawned = true
                        if not garageSys:SpawnBeaterForShowcase(3) then
                            return "abort", "SpawnBeaterForShowcase(3) failed for Hella wheelie test"
                        end
                        return "wait"
                    end
                    local h = garageSys:ResolveLiveVehicleForSlot(3)
                    if not h or not h:IsAttached() or stateSys:GetSlotForRecord(h:GetRecordID()) ~= 3 then
                        local latest = garageSys:GetLastAttachedVehicle()
                        if latest and latest:IsAttached() and stateSys:GetSlotForRecord(latest:GetRecordID()) == 3 then
                            h = latest
                        end
                    end
                    if h and h:IsAttached() and stateSys:GetSlotForRecord(h:GetRecordID()) == 3 then
                        ctx.data.hellaVeh = h
                        ctx.data.hellaAttachT = ctx.stepElapsed
                        if not driftSys:IsNosWheelieEligible(h) then
                            return "abort", "RWD/AWD Hella (Slot 3) must be NOS wheelie eligible!"
                        end
                        return "done", "Javelina Slot 15 OK, RWD MaiMai & Hella wheelie-eligible, Hella attached"
                    end
                    return "wait"
                end
            },
            {
                name = "settle_and_stage_hella_for_wheelie",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local h = ctx.data.hellaVeh
                    if not garageSys or not pl or not h or not h:IsAttached() then
                        return "abort", "Missing Hella before wheelie staging"
                    end
                    local hp = h:GetWorldPosition()
                    Game.GetTeleportationFacility():Teleport(pl, Vector4.new(hp.x + 2.5, hp.y, hp.z + 0.3, 1.0), EulerAngles.new(0.0, 0.0, pl:GetWorldYaw()))
                    h:TurnEngineOn(false)
                    h:ForceBrakesUntilStoppedOrFor(15.0)
                    local vel = h:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                    if spd <= 0.35 then
                        if not ctx.data.hellaCalmT then ctx.data.hellaCalmT = ctx.stepElapsed end
                    else
                        ctx.data.hellaCalmT = nil
                    end
                    if (ctx.stepElapsed - (ctx.data.hellaAttachT or 0)) < 3.0 or not ctx.data.hellaCalmT or (ctx.stepElapsed - ctx.data.hellaCalmT) < 0.4 then
                        return "wait"
                    end
                    if not garageSys:StageShowcaseVehicle(h, 3, 1, 5.8, 140.0) then
                        return "abort", "StageShowcaseVehicle failed for settled Hella"
                    end
                    h:ForceBrakesUntilStoppedOrFor(15.0)
                    return "done", string.format("Hella summon AI parked (spd=%.2f) and staged after >=3.0s stream settle", spd)
                end
            },
            helpers.waitGameplayReadyStep("wait_hella_wheelie_stage_ready", 3.0),
            {
                name = "trigger_hella_wheelie_after_settle",
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local h = ctx.data.hellaVeh
                    if not driftSys or not h or not h:IsAttached() then
                        return "abort", "Missing Hella for wheelie trigger"
                    end
                    driftSys:StopNosPurge()
                    driftSys:StopNosWheelie()
                    h:ForceBrakesUntilStoppedOrFor(0.01)
                    ctx.data.wheelieImpBefore = driftSys:GetNosWheelieImpulseCount()
                    if not driftSys:TriggerNosWheelieForTest(h) then
                        return "abort", "TriggerNosWheelieForTest(hella) returned false"
                    end
                    return "done", "Hella wheelie latched after parked staging and 3.0s post-stage settle"
                end
            },
            {
                name = "verify_hella_wheelie_impulses",
                timeoutSec = 4.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if not driftSys then
                        return "abort", "Missing DriftPhysicsSystem"
                    end
                    if ctx.stepElapsed < 0.35 then
                        return "wait"
                    end
                    local impAfter = driftSys:GetNosWheelieImpulseCount()
                    if not driftSys:IsNosWheelieActive() or impAfter <= (ctx.data.wheelieImpBefore or 0) then
                        local h = ctx.data.hellaVeh
                        local vel = h and h:IsAttached() and h:GetLinearVelocity() or nil
                        local spd = vel and math.sqrt(vel.x * vel.x + vel.y * vel.y) or -1.0
                        return "abort", string.format("Hella wheelie did not fire impulses: active=%s imp=%d->%d settling=%s rel=%.1f timer=%.2f spd=%.2f drv=%s flip=%s inMenu=%s",
                            tostring(driftSys:IsNosWheelieActive()), ctx.data.wheelieImpBefore or 0, impAfter,
                            tostring(driftSys:IsNosWheelieSettling()), driftSys:GetNosWheelieRelPitchDeg(), driftSys:GetNitrousActiveTimer(), spd,
                            tostring(h and h:IsPlayerDriver()), tostring(h and h:IsFlippedOver()), tostring(helpers.isInMenuNow()))
                    end
                    return "done", string.format("Hella wheelie active=true impulses=%d->%d", ctx.data.wheelieImpBefore or 0, impAfter)
                end
            },
            {
                name = "cleanup_night_showcase",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.nightVeh
                    if driftSys then
                        driftSys:StopNosPurge()
                        driftSys:StopNosWheelie()
                        if v then driftSys:TriggerNosExhaustVisualForTest(v, false) end
                    end
                    if garageSys then
                        garageSys:StopSpinnerTickLoop()
                        garageSys:DespawnShowcaseStanceVehicle(1, 1)
                        garageSys:DespawnShowcaseVehicle(3)
                        garageSys:SetShowcaseTime(13, 30)
                    end
                    ctx.data.nightVeh = nil
                    ctx.data.hellaVeh = nil
                    return "done", "night showcase & Hella wheelie cleaned up, daylight restored"
                end
            }
        }
    end)

    register("decals_and_wheel_size_ecu", function(helpers, params)
        local name = "decals_and_wheel_size_ecu"
        return {
            helpers.waitGameplayReadyStep("wait_gameplay_ready"),
            {
                name = "prepare_daylight_stage_for_decals",
                fn = function(_, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    stateSys:ResetSlotCustomFacts(3)
                    garageSys:SetShowcaseTime(13, 30)
                    if not garageSys:PrepareShowcaseLotStage() then
                        return "abort", "PrepareShowcaseLotStage() failed"
                    end
                    return "done", "daylight parking-lot stage prepared for decals & wheel size"
                end
            },
            helpers.waitGameplayReadyStep("wait_decals_stage_settle", 2.5),
            {
                name = "stage_hella_for_decals_and_ecu",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    if not ctx.data.staged then
                        ctx.data.staged = true
                        if not garageSys:SpawnBeaterForShowcase(3) then
                            return "abort", "SpawnBeaterForShowcase(3) failed"
                        end
                        return "wait"
                    end
                    local v = garageSys:GetLastAttachedVehicle()
                    if v and v:IsAttached() and stateSys:GetSlotForRecord(v:GetRecordID()) == 3 then
                        ctx.data.veh = v
                        -- Stage at front-right 3/4 (yaw=128 deg) so open hood + unobstructed RIGHT DOOR are both visible beside ECU drawer
                        garageSys:StageShowcaseVehicle(v, 3, 2, 5.2, 128.0)
                        v:ForceBrakesUntilStoppedOrFor(10.0)
                        return "done", "Hella staged in daylight (kit=2, front-right 3/4)"
                    end
                    return "wait"
                end
            },
            helpers.waitDelayStep("wait_hella_stream", 1.2),
            {
                name = "dispatch_real_open_hood_on_hella",
                fn = function(ctx, _)
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    local vc = v:GetVehicleComponent()
                    if not vc then return "abort", "Missing VehicleComponent on Hella" end
                    if not vc:Cb2079DispatchRealHoodEvent(true) then
                        return "abort", "Cb2079DispatchRealHoodEvent(true) failed"
                    end
                    return "done", "dispatched real VehicleOpenHood event on Hella"
                end
            },
            helpers.waitDelayStep("wait_hood_open", 0.9),
            {
                name = "trigger_real_hood_ecu_action",
                fn = function(ctx, _)
                    local v = ctx.data.veh
                    if not v then return "abort", "Missing Hella" end
                    local vc = v:GetVehicleComponent()
                    if not vc then return "abort", "Missing VehicleComponent" end
                    local ecuAct = vc:Cb2079FindRealHoodEcuAction()
                    if not ecuAct then
                        return "abort", "GetHoodActions did not return Cb2079OpenEcuLaptopAction"
                    end
                    if not ecuAct:Cb2079TriggerProcessRPGAction(v) then
                        return "abort", "Cb2079TriggerProcessRPGAction returned false"
                    end
                    return "done", "real Hood ECU ProcessRPGAction triggered"
                end
            },
            helpers.waitDelayStep("wait_ecu_open", 0.6),
            {
                name = "verify_ecu_modal_and_apply_decal_center",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.veh
                    if not uiSys or not stateSys or not garageSys or not v then
                        return "abort", "Missing required systems or vehicle"
                    end
                    if not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() or not uiSys:IsEcuRootVisible() or uiSys:GetEcuRootOpacity() < 0.95 or uiSys:GetEcuChildCount() <= 0 then
                        return "abort", "ECU modal rendered UI assertion failed"
                    end
                    -- Switch to Tab 2 -> Popup 9 (Decals)
                    if not uiSys:InvokeEcuAction(1, 2, 0) or not uiSys:InvokeEcuAction(14, 9, 0) or uiSys:GetEcuOpenPopup() ~= 9 then
                        return "abort", "Failed to open ECU Popup 9 (Decals)"
                    end
                    -- Stock decals toggle on Slot 3 + Slot 15 Javelina
                    if not uiSys:InvokeEcuAction(19, 3, 0) or stateSys:GetSlotStockDecalsEnabled(3) then
                        return "abort", "Stock decals OFF toggle failed on Slot 3"
                    end
                    if not uiSys:InvokeEcuAction(19, 3, 1) or not stateSys:GetSlotStockDecalsEnabled(3) then
                        return "abort", "Stock decals ON toggle failed on Slot 3"
                    end
                    garageSys:SetSlotStockDecalsEnabled(15, false)
                    if stateSys:GetSlotStockDecalsEnabled(15) then
                        return "abort", "Slot 15 Javelina stock decals OFF did not persist"
                    end
                    garageSys:SetSlotStockDecalsEnabled(15, true)
                    -- Select Style 2 (Number 79), Size 2 (LG), Zone 2 (LEFT DOOR - camera-facing driver door beside ECU drawer!)
                    if not uiSys:InvokeEcuAction(20, 3, 2) or stateSys:GetSlotDecalStyle(3) ~= 2 then
                        return "abort", "Failed to select Decal Style 2"
                    end
                    if not uiSys:InvokeEcuAction(21, 3, 2) or stateSys:GetSlotDecalSize(3) ~= 2 then
                        return "abort", "Failed to select Decal Size 2 (LG)"
                    end
                    if not uiSys:InvokeEcuAction(22, 3, 2) or stateSys:GetSlotDecalZone(3) ~= 2 then
                        return "abort", "Failed to select Decal Zone 2 (LEFT DOOR)"
                    end
                    local vc = v:GetVehicleComponent()
                    local p0 = vc:Cb2079GetActiveDecalLocalPos(2, 2)
                    ctx.data.decalX0 = p0.x
                    ctx.data.decalY0 = p0.y
                    ctx.data.decalZ0 = p0.z
                    return "done", string.format("Decal #2 LG on LEFT DOOR applied (x0=%.3f y0=%.3f z0=%.3f), Stock Decals Slot 3 & 15 verified", p0.x, p0.y, p0.z)
                end
            },
            helpers.requestScreenshotStep(name, "decal_hood_center", { requireCapture = true }),
            {
                name = "nudge_decal_live_and_verify_transform",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.veh
                    if not uiSys or not stateSys or not v then return "abort", "Missing refs" end
                    -- Nudge U +4 (16cm along door), V +2 (8cm up), ROT +3 (+45 deg)
                    uiSys:InvokeEcuAction(23, 0, 1)
                    uiSys:InvokeEcuAction(23, 0, 1)
                    uiSys:InvokeEcuAction(23, 0, 1)
                    uiSys:InvokeEcuAction(23, 0, 1)
                    uiSys:InvokeEcuAction(23, 1, 1)
                    uiSys:InvokeEcuAction(23, 1, 1)
                    uiSys:InvokeEcuAction(23, 3, 1)
                    uiSys:InvokeEcuAction(23, 3, 1)
                    uiSys:InvokeEcuAction(23, 3, 1)
                    if stateSys:GetSlotDecalU(3) ~= 4 or stateSys:GetSlotDecalV(3) ~= 2 or stateSys:GetSlotDecalRot(3) ~= 3 then
                        return "abort", string.format("Decal nudge facts mismatch: u=%d v=%d rot=%d", stateSys:GetSlotDecalU(3), stateSys:GetSlotDecalV(3), stateSys:GetSlotDecalRot(3))
                    end
                    local vc = v:GetVehicleComponent()
                    local p1 = vc:Cb2079GetActiveDecalLocalPos(2, 2)
                    local dy = math.abs(p1.y - (ctx.data.decalY0 or 0.0))
                    if dy < 0.12 then
                        return "abort", string.format("Decal local Y did not move live on RIGHT DOOR! y0=%.3f y1=%.3f", ctx.data.decalY0 or 0.0, p1.y)
                    end
                    return "done", string.format("Decal live nudge verified on RIGHT DOOR: dy=%.3fm u=4 v=2 rot=45deg", dy)
                end
            },
            helpers.requestScreenshotStep(name, "decal_hood_positioned", { requireCapture = true }),
            {
                name = "reset_decal_and_test_wheel_size_resummon",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not uiSys or not stateSys then return "abort", "Missing refs" end
                    -- Reset decal pos
                    if not uiSys:InvokeEcuAction(24, 3, 0) or stateSys:GetSlotDecalU(3) ~= 0 or stateSys:GetSlotDecalRot(3) ~= 0 then
                        return "abort", "Decal RESET POS failed"
                    end
                    -- Open Popup 10 (Wheel Size), test SMALL (1) then LARGE (2)
                    if not uiSys:InvokeEcuAction(14, 10, 0) or uiSys:GetEcuOpenPopup() ~= 10 then
                        return "abort", "Failed to open ECU Popup 10 (Wheel Size)"
                    end
                    if not uiSys:InvokeEcuAction(25, 3, 1) or stateSys:GetSlotWheelSize(3) ~= 1 then
                        return "abort", "Wheel size SMALL (1) failed"
                    end
                    if not uiSys:InvokeEcuAction(25, 3, 2) or stateSys:GetSlotWheelSize(3) ~= 2 then
                        return "abort", "Wheel size LARGE (2) failed"
                    end
                    -- Move old showcase Hella far out of the street AND despawn it before re-summoning _wlg so zero collision occurs!
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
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
                    -- Click RE-SUMMON WITH PHYSICS (closes ECU modal and spawns _wlg record)
                    if not uiSys:InvokeEcuAction(26, 3, 0) then
                        return "abort", "RE-SUMMON WITH PHYSICS action (26) failed"
                    end
                    return "done", "Decal reset OK, Wheel Size SMALL->LARGE persisted, old Hella cleared, RE-SUMMON WITH PHYSICS triggered"
                end
            },
            {
                name = "verify_wlg_physics_record_and_stage_side_profile",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not garageSys or not stateSys or not uiSys then return "abort", "Missing refs" end
                    if uiSys:IsEcuLaptopOpen() then
                        return "wait"
                    end
                    local v = garageSys:GetLastAttachedVehicle()
                    if v and v:IsAttached() and stateSys:GetSlotForRecord(v:GetRecordID()) == 3 then
                        local recWs = stateSys:GetWheelSizeFromRecord(v:GetRecordID())
                        if recWs == 2 then
                            ctx.data.wlgVeh = v
                            garageSys:StageShowcaseVehicle(v, 3, 2, 6.0, 90.0)
                            v:ForceBrakesUntilStoppedOrFor(10.0)
                            return "done", "Re-summoned Hella verified on _wlg physics record (wheelSize=2) & staged side-profile at 6.0m"
                        end
                    end
                    return "wait"
                end
            },
            helpers.waitDelayStep("wait_wlg_stream_and_settle", 1.8),
            {
                name = "park_wlg_dead_center_for_side_profile",
                fn = function(ctx, _)
                    local v = ctx.data.wlgVeh
                    local pl = Game.GetPlayer()
                    local tp = Game.GetTeleportationFacility()
                    if not v or not v:IsAttached() or not pl or not tp then
                        return "abort", "Missing _wlg Hella or player before side-profile capture"
                    end
                    -- Direct teleport to 6.0m in front of camera WITHOUT re-triggering ScheduleAppearanceChange so vanilla body stays 100% streamed!
                    local pPos = pl:GetWorldPosition()
                    local pFwd = pl:GetWorldForward()
                    local fLen = math.sqrt(pFwd.x * pFwd.x + pFwd.y * pFwd.y)
                    local fx = fLen > 0.001 and (pFwd.x / fLen) or 0.0
                    local fy = fLen > 0.001 and (pFwd.y / fLen) or 1.0
                    local rx = fy
                    local ry = -fx
                    local dst = Vector4.new(pPos.x + fx * 6.0 + rx * 0.9, pPos.y + fy * 6.0 + ry * 0.9, pPos.z + 0.25, 1.0)
                    local yawDeg = math.deg(math.atan2(fy, fx)) - 90.0 + 90.0
                    tp:Teleport(v, dst, EulerAngles.new(0.0, 0.0, yawDeg))
                    v:ForceBrakesUntilStoppedOrFor(10.0)
                    return "done", "_wlg Hella teleported dead-center at 6.0m side-profile (no app reload)"
                end
            },
            helpers.waitDelayStep("wait_wlg_park_frame", 1.5),
            helpers.requestScreenshotStep(name, "wheel_size_large_side_profile", { requireCapture = true }),
            {
                name = "verify_zero_stuck_token_and_cleanup",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if uiSys and uiSys:IsEcuLaptopOpen() then
                        return "abort", "ECU modal still open (stuck token)"
                    end
                    if stateSys then
                        stateSys:ResetSlotCustomFacts(3)
                    end
                    if garageSys then
                        garageSys:DespawnShowcaseVehicle(3)
                    end
                    ctx.data.veh = nil
                    ctx.data.wlgVeh = nil
                    return "done", "Zero stuck token verified & Slot 3 cleaned up"
                end
            }
        }
    end)

end
