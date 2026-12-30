-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (aero_and_hero_probes)
-- Loaded via loadfile("scenarios/aero_and_hero_probes.lua") by scenarios.lua.

return function(register, shared)
    local assertTrue = shared.assertTrue

    register("aero_styling_double_wing_e2e", function(helpers, params)
        local name = "aero_styling_double_wing_e2e"
        local function frameCar(pl, v, backDist, rightDist, upDist)
            local vp = v:GetWorldPosition()
            local vf = v:GetWorldForward()
            local vr = v:GetWorldRight()
            local cx = vp.x - vf.x * backDist + vr.x * rightDist
            local cy = vp.y - vf.y * backDist + vr.y * rightDist
            local yawDeg = math.deg(math.atan2(-(vp.x - cx), vp.y - cy))
            Game.GetTeleportationFacility():Teleport(
                pl,
                Vector4.new(cx, cy, vp.z + upDist, 1.0),
                EulerAngles.new(0.0, 0.0, yawDeg)
            )
        end

        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prep_stage_day",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.prepped then
                        ctx.data.prepped = true
                        Game.GetTimeSystem():SetGameTimeByHMS(13, 0, 0)
                        garageSys:PrepareShowcaseStage()
                        stateSys:ResetSlotCustomFacts(3)
                        return "wait"
                    end
                    if ctx.stepElapsed < 1.2 then return "wait" end
                    return "done", "Prepared day stage (13:00)"
                end
            },
            {
                name = "spawn_hella_e2e",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not garageSys then return "abort", "Missing GarageTuningSystem" end
                    if not ctx.data.hellaSpawned then
                        ctx.data.hellaSpawned = true
                        if not garageSys:SpawnBeaterForShowcase(3) then
                            return "abort", "SpawnBeaterForShowcase(3) failed"
                        end
                        return "wait"
                    end
                    local cand = garageSys:GetLastAttachedVehicle()
                    if cand and cand:IsAttached() then
                        ctx.data.hellaVeh = cand
                        return "done", "Hella attached"
                    end
                    return "wait"
                end
            },
            {
                name = "stage_hella_gp1_guardrail_splitter",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.hellaVeh
                    if not garageSys or not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    if not ctx.data.staged then
                        ctx.data.staged = true
                        garageSys:StageShowcaseVehicle(v, 3, -1, 5.0, 140.0)
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(20.0)
                        return "wait"
                    end
                    if ctx.stepElapsed < 0.8 then return "wait" end
                    garageSys:SetEcuTargetVehicle(v)
                    garageSys:SetTuneRimStyle(v, 3, 1)
                    garageSys:SetTuneTireSidewall(v, 3, 2)
                    garageSys:SetTuneFrontSplitter(v, 3, 5)
                    local c5 = v:FindComponentByName(CName.new("cb2079_splitter_5"))
                    if not c5 or not c5:IsEnabled() then return "abort", "cb2079_splitter_5 not enabled" end
                    frameCar(pl, v, -4.3, 2.7, 0.45)
                    return "done", "GP-1 Guardrail Front Splitter #5 enabled & framed"
                end
            },
            { name = "settle_gp1", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.5 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "gp1_hella_day_guardrail_splitter", { requireCapture = true }),
            {
                name = "gp2a_carbon_plow",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.hellaVeh
                    garageSys:SetTuneFrontSplitter(v, 3, 6)
                    local c6 = v:FindComponentByName(CName.new("cb2079_splitter_6"))
                    if not c6 or not c6:IsEnabled() then return "abort", "cb2079_splitter_6 not enabled" end
                    return "done", "GP-2a Pro Carbon Front Plow #6 enabled"
                end
            },
            { name = "settle_gp2a", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.5 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "gp2a_hella_day_carbon_plow", { requireCapture = true }),
            {
                name = "gp2b_guardrail_plow",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.hellaVeh
                    garageSys:SetTuneFrontSplitter(v, 3, 7)
                    local c7 = v:FindComponentByName(CName.new("cb2079_splitter_7"))
                    if not c7 or not c7:IsEnabled() then return "abort", "cb2079_splitter_7 not enabled" end
                    return "done", "GP-2b Guardrail Front Plow #7 enabled"
                end
            },
            { name = "settle_gp2b", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.5 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "gp2b_hella_day_guardrail_plow", { requireCapture = true }),
            {
                name = "qa2a_clkgtr_stack_20cm",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.hellaVeh
                    garageSys:SetTuneRearSpoiler(v, 3, 7)
                    garageSys:SetTuneRearSpoilerWelded(v, 3, true)
                    garageSys:SetTuneDoubleWingStyle(v, 3, 4)
                    garageSys:SetTuneDoubleWingHeightCm(v, 3, 20)
                    local cs7 = v:FindComponentByName(CName.new("cb2079_spoiler_7"))
                    local csw4 = v:FindComponentByName(CName.new("cb2079_stack_wing_4"))
                    local cslv = v:FindComponentByName(CName.new("cb2079_stack_sleeve"))
                    local cwclk = v:FindComponentByName(CName.new("cb2079_weld_rear_clk"))
                    if not cs7 or not cs7:IsEnabled() or not csw4 or not csw4:IsEnabled() or not cslv or not cslv:IsEnabled() or not cwclk or not cwclk:IsEnabled() then
                        return "abort", "CLK GTR + Stack Wing #4 + Sleeve + Welds missing/disabled"
                    end
                    ctx.data.z20 = csw4:GetLocalPosition().z
                    frameCar(pl, v, 4.6, 2.8, 0.75)
                    return "done", string.format("QA-2a CLK GTR + Stack #4 @ +20cm (z=%.3f)", ctx.data.z20)
                end
            },
            { name = "settle_qa2a", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.5 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "qa2a_hella_clkgtr_stack_20cm", { requireCapture = true }),
            {
                name = "qa2b_clkgtr_stack_80cm",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.hellaVeh
                    garageSys:SetTuneDoubleWingHeightCm(v, 3, 80)
                    local csw4 = v:FindComponentByName(CName.new("cb2079_stack_wing_4"))
                    local z80 = csw4:GetLocalPosition().z
                    local dz = z80 - (ctx.data.z20 or 0.0)
                    if dz < 0.55 then
                        return "abort", string.format("Double wing lift failed: dZ=%.3f < 0.55", dz)
                    end
                    return "done", string.format("QA-2b CLK GTR + Stack #4 @ +80cm (z=%.3f, dZ=+%.3fm)", z80, dz)
                end
            },
            { name = "settle_qa2b", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.5 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "qa2b_hella_clkgtr_stack_80cm", { requireCapture = true }),
            {
                name = "gp5_open_ecu_popup12",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local v = ctx.data.hellaVeh
                    if not ctx.data.ecuOpened then
                        ctx.data.ecuOpened = true
                        uiSys:OpenEcuLaptopForVehicle(v)
                        return "wait"
                    end
                    if not (uiSys:IsEcuLaptopOpen() and uiSys:HasActiveEcuController()) then return "wait" end
                    if not ctx.data.p12Done then
                        ctx.data.p12Done = true
                        uiSys:InvokeEcuAction(1, 2, 0)
                        uiSys:InvokeEcuAction(14, 12, 0)
                        ctx.data.p12T = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.p12T) < 0.45 then return "wait" end
                    return "done", "GP-5a ECU Tab 2 Popup 12 rendered"
                end
            },
            helpers.requestScreenshotStep(name, "gp5a_ecu_popup12_front_splitter", { requireCapture = true }),
            {
                name = "gp5_switch_popup13",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not ctx.data.p13Done then
                        ctx.data.p13Done = true
                        uiSys:InvokeEcuAction(14, 13, 0)
                        ctx.data.p13T = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.p13T) < 0.45 then return "wait" end
                    return "done", "GP-5b ECU Tab 2 Popup 13 rendered"
                end
            },
            helpers.requestScreenshotStep(name, "gp5b_ecu_popup13_rear_spoiler", { requireCapture = true }),
            {
                name = "gp3_night_festive_plow",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.hellaVeh
                    if uiSys and uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
                    Game.GetTimeSystem():SetGameTimeByHMS(22, 30, 0)
                    garageSys:SetTuneFrontSplitter(v, 3, 7)
                    garageSys:SetTuneFrontSplitterWelded(v, 3, true)
                    garageSys:SetTuneFrontSplitterXmas(v, 3, true)
                    local cwp = v:FindComponentByName(CName.new("cb2079_weld_plow"))
                    local cxp = v:FindComponentByName(CName.new("cb2079_xmas_plow_a"))
                    if not cwp or not cwp:IsEnabled() or not cxp or not cxp:IsEnabled() then
                        return "abort", "Plow weld or xmas_plow_a not enabled"
                    end
                    frameCar(pl, v, -4.2, 2.5, 0.45)
                    return "done", "GP-3 Night Festive Welded Guardrail Plow #7 enabled"
                end
            },
            { name = "settle_gp3", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.7 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "gp3_hella_night_festive_plow", { requireCapture = true }),
            {
                name = "qa1_night_wicker_welded_xmas",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.hellaVeh
                    garageSys:SetTuneRearSpoiler(v, 3, 6)
                    garageSys:SetTuneDoubleWingStyle(v, 3, 0)
                    garageSys:SetTuneRearSpoilerWelded(v, 3, true)
                    garageSys:SetTuneRearSpoilerXmas(v, 3, true)
                    local cl = v:FindComponentByName(CName.new("cb2079_xmas_lip_a"))
                    local cc = v:FindComponentByName(CName.new("cb2079_xmas_cord"))
                    local ct1 = v:FindComponentByName(CName.new("cb2079_xmas_tail_1"))
                    local cw = v:FindComponentByName(CName.new("cb2079_weld_rear_lip"))
                    if not cl or not cl:IsEnabled() or not cc or not cc:IsEnabled() or not ct1 or not ct1:IsEnabled() or not cw or not cw:IsEnabled() then
                        return "abort", "QA-1 Wicker Bill Welded/Xmas/Cord/Tail missing or disabled"
                    end
                    -- Rear-left 3/4 view to see 360-wrap Wicker Bill + Shrinkwrap orange cord into rear-left window + dangling tail
                    frameCar(pl, v, 4.1, -2.7, 0.55)
                    return "done", "QA-1 Night Hella Wicker Bill + Welded + Xmas 360 + Cord + Tail enabled"
                end
            },
            { name = "settle_qa1", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.7 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "qa1_hella_night_wicker_welded_xmas", { requireCapture = true }),
            {
                name = "gp4_night_festive_guardrail_combo",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.hellaVeh
                    garageSys:SetTuneRearSpoiler(v, 3, 9)
                    garageSys:SetTuneDoubleWingStyle(v, 3, 5)
                    garageSys:SetTuneDoubleWingHeightCm(v, 3, 55)
                    garageSys:SetTuneRearSpoilerWelded(v, 3, true)
                    garageSys:SetTuneRearSpoilerXmas(v, 3, true)
                    local cs9 = v:FindComponentByName(CName.new("cb2079_spoiler_9"))
                    local csw5 = v:FindComponentByName(CName.new("cb2079_stack_wing_5"))
                    local cxw = v:FindComponentByName(CName.new("cb2079_xmas_wing_a"))
                    if not cs9 or not cs9:IsEnabled() or not csw5 or not csw5:IsEnabled() or not cxw or not cxw:IsEnabled() then
                        return "abort", "GP-4 Festive Guardrail Combo comps missing/disabled"
                    end
                    return "done", "GP-4 Panel 04 Festive Guardrail Combo (#9 + Stack #5 @ +55cm + Welded + Xmas) enabled"
                end
            },
            { name = "settle_gp4", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.7 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "gp4_hella_night_festive_guardrail_combo", { requireCapture = true }),
            {
                name = "qa4_mount_and_whip_tail",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.hellaVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    if not ctx.data.qa4Mounted then
                        ctx.data.qa4Mounted = true
                        ctx.data.flickerStart = driftSys:GetXmasFlickerToggleCount()
                        v:ForceBrakesUntilStoppedOrFor(0.0)
                        v:TurnEngineOn(true)
                        garageSys:MountPlayerInVehicle(v)
                        return "wait"
                    end
                    local pl = Game.GetPlayer()
                    if not pl or not pl:GetMountedVehicle() then return "wait" end
                    -- Apply forward speed impulse via Patch 2.51 PhysicalImpulseEvent to drive aerodynamic tail whip cleanly
                    local vf = v:GetWorldForward()
                    local vp = v:GetWorldPosition()
                    local evt = PhysicalImpulseEvent.new()
                    evt.radius = 2.5
                    evt.worldPosition = Vector3.new(vp.x, vp.y, vp.z)
                    evt.worldImpulse = Vector3.new(vf.x * 26000.0, vf.y * 26000.0, 0.0)
                    v:QueueEvent(evt)
                    local pitch = driftSys:GetXmasTailTipPitchDeg()
                    local flips = driftSys:GetXmasFlickerToggleCount()
                    if pitch >= 35.0 and flips >= 5 and ctx.stepElapsed >= 1.8 then
                        return "done", string.format("QA-4 Whipping tail PASS: tipPitch=%.1f deg (>=35), flickerToggles=%d (>=5)", pitch, flips)
                    end
                    if ctx.stepElapsed >= 6.0 then
                        return "abort", string.format("QA-4 telemetry short: tipPitch=%.1f deg, flickerToggles=%d", pitch, flips)
                    end
                    return "wait"
                end
            },
            helpers.requestScreenshotStep(name, "qa4_hella_highspeed_whipping_tail", { requireCapture = true }),
            {
                name = "qa4_unmount_and_despawn_hella",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.hellaVeh
                    if not ctx.data.qa4Unmounted then
                        ctx.data.qa4Unmounted = true
                        if v and v:IsAttached() then
                            v:ForceBrakesUntilStoppedOrFor(5.0)
                            garageSys:UnmountPlayerFromVehicle(v)
                        end
                        pcall(function() Game.GetPreventionSystem():ChangeHeatStage(EPreventionHeatStage.Heat_0, "qa3_clear") end)
                        return "wait"
                    end
                    if ctx.stepElapsed < 1.2 then return "wait" end
                    garageSys:DespawnShowcaseVehicle(3)
                    stateSys:ResetSlotCustomFacts(3)
                    ctx.data.hellaVeh = nil
                    garageSys:PrepareShowcaseStage()
                    return "done", "Cleaned up Hella + cleared heat before QA-3 hero lore vehicles"
                end
            },
            {
                name = "qa3_panam_warhorse_shrinkwrap",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.panamSpawned then
                        ctx.data.panamSpawned = true
                        Game.GetTimeSystem():SetGameTimeByHMS(13, 30, 0)
                        local cands = { "Vehicle.v_standard3_thorton_mackinaw_nomad_panam", "Vehicle.q103_panam_vehicle", "Vehicle.panam_vehicle", "Vehicle.q114_panam_vehicle" }
                        local chosen = nil
                        for _, r in ipairs(cands) do
                            if TweakDB:GetRecord(TweakDBID.new(r)) ~= nil then chosen = r; break end
                        end
                        if not chosen then return "abort", "No Panam vehicle TweakDB record found" end
                        ctx.data.panamRec = chosen
                        local recId = TweakDBID.new(chosen)
                        local pp = pl:GetWorldPosition()
                        local pf = pl:GetWorldForward()
                        local xform = WorldTransform.new()
                        WorldTransform.SetPosition(xform, Vector4.new(pp.x + pf.x * 7.5, pp.y + pf.y * 7.5, pp.z + 0.05, 1.0))
                        WorldTransform.SetOrientation(xform, pl:GetWorldOrientation())
                        if exEntitySpawner and exEntitySpawner.SpawnRecord then
                            local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord(chosen, xform) end)
                            if ok and eid then
                                ctx.data.panamEntId = eid
                                ctx.data.panamMode = "ex"
                                return "wait"
                            end
                        end
                        local prev = Game.GetPreventionSpawnSystem()
                        if prev then
                            local strat = SearchFromAnywhereStrategyRequest.Create(Vector2.new(8.0, 26.0), Vector2.new(0.0, 60.0))
                            local ok, reqId = pcall(function() return prev:RequestChaseVehicle(recId, {}, strat) end)
                            if ok and reqId then
                                ctx.data.panamReqId = reqId
                                ctx.data.panamMode = "chase"
                                return "wait"
                            end
                        end
                        return "abort", "Both exEntitySpawner and RequestChaseVehicle failed for " .. tostring(chosen)
                    end
                    local ent = ctx.data.panamVeh
                    if not ent or not ent:IsAttached() then
                        if ctx.data.panamEntId then
                            ent = Game.FindEntityByID(ctx.data.panamEntId)
                        end
                        if not ent or not ent:IsAttached() then
                            local cand = garageSys:GetLastAttachedVehicle()
                            if cand and cand:IsAttached() and cand:GetRecordID().hash == TweakDBID.new(ctx.data.panamRec).hash then
                                ent = cand
                            end
                        end
                        if ent and ent:IsAttached() then
                            ctx.data.panamVeh = ent
                        else
                            if ctx.stepElapsed >= 20.0 then
                                return "abort", "Panam spawn timeout rec=" .. tostring(ctx.data.panamRec) .. " mode=" .. tostring(ctx.data.panamMode)
                            end
                            return "wait"
                        end
                    end
                    ent:TurnEngineOn(false)
                    ent:ForceBrakesUntilStoppedOrFor(15.0)
                    if not ctx.data.panamStopT then ctx.data.panamStopT = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.panamStopT) < 0.8 then return "wait" end
                    if stateSys:IsVehicleRecordExempt(ent:GetRecordID()) then
                        return "abort", "Panam Warhorse still marked exempt!"
                    end
                    garageSys:SetEcuTargetVehicle(ent)
                    garageSys:SetTuneRearSpoiler(ent, -1, 6)
                    garageSys:SetTuneRearSpoilerXmas(ent, -1, true)
                    garageSys:SetTuneEvenMoreFestive(ent, -1, true)
                    local cord = ent:FindComponentByName(CName.new("cb2079_xmas_cord"))
                    local wrap = ent:FindComponentByName(CName.new("cb2079_xmas_hero_wrap"))
                    if not cord or not cord:IsEnabled() or not wrap or not wrap:IsEnabled() then
                        return "abort", "Panam Warhorse cb2079_xmas_cord or cb2079_xmas_hero_wrap missing/disabled"
                    end
                    frameCar(pl, ent, 4.4, -3.1, 0.85)
                    return "done", "QA-3a Panam Warhorse (" .. tostring(ctx.data.panamRec) .. ", mode=" .. tostring(ctx.data.panamMode) .. ") Shrinkwrap cord + Even More Festive PASS"
                end
            },
            { name = "settle_qa3a", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.6 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "qa3a_panam_warhorse_shrinkwrap", { requireCapture = true }),
            {
                name = "qa3_judy_van_shrinkwrap",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.panamCleaned then
                        ctx.data.panamCleaned = true
                        if ctx.data.panamMode == "ex" and ctx.data.panamVeh and exEntitySpawner and exEntitySpawner.Despawn then
                            pcall(function() exEntitySpawner.Despawn(ctx.data.panamVeh) end)
                        elseif ctx.data.panamVeh then
                            pcall(function() Game.GetPreventionSpawnSystem():RequestDespawn(ctx.data.panamVeh:GetEntityID()) end)
                        end
                        ctx.data.panamVeh = nil
                        ctx.data.panamEntId = nil
                    end
                    if not ctx.data.judySpawned then
                        ctx.data.judySpawned = true
                        local cands = { "Vehicle.judy_van", "Vehicle.sq030_judy_van", "Vehicle.q105_judy_van", "Vehicle.v_standard25_villefort_columbus_judy_van", "Vehicle.q003_judy_van" }
                        local chosen = nil
                        local chosenFallback = nil
                        for _, r in ipairs(cands) do
                            local rec = TweakDB:GetRecord(TweakDBID.new(r))
                            if rec ~= nil then
                                if not chosenFallback then chosenFallback = r end
                                local ep = tostring(TweakDB:GetFlat(r .. ".entityTemplatePath") or "")
                                if string.find(string.lower(ep), "judy_van", 1, true) then
                                    chosen = r
                                    break
                                end
                            end
                        end
                        if not chosen then
                            local allV = TweakDB:GetRecords("gamedataVehicle_Record")
                            if allV then
                                for _, rec in ipairs(allV) do
                                    local ep = tostring(rec:EntityTemplatePath() or "")
                                    if string.find(string.lower(ep), "judy_van", 1, true) then
                                        chosen = rec:GetID().value
                                        break
                                    end
                                end
                            end
                        end
                        chosen = chosen or chosenFallback
                        if not chosen then return "abort", "No Judy Van TweakDB record found" end
                        ctx.data.judyRec = chosen
                        local recId = TweakDBID.new(chosen)
                        local pp = pl:GetWorldPosition()
                        local pf = pl:GetWorldForward()
                        local xform = WorldTransform.new()
                        WorldTransform.SetPosition(xform, Vector4.new(pp.x + pf.x * 7.5, pp.y + pf.y * 7.5, pp.z + 0.05, 1.0))
                        WorldTransform.SetOrientation(xform, pl:GetWorldOrientation())
                        if exEntitySpawner and exEntitySpawner.SpawnRecord then
                            local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord(chosen, xform) end)
                            if ok and eid then
                                ctx.data.judyEntId = eid
                                ctx.data.judyMode = "ex"
                                return "wait"
                            end
                        end
                        local prev = Game.GetPreventionSpawnSystem()
                        if prev then
                            local strat = SearchFromAnywhereStrategyRequest.Create(Vector2.new(8.0, 26.0), Vector2.new(0.0, 60.0))
                            local ok, reqId = pcall(function() return prev:RequestChaseVehicle(recId, {}, strat) end)
                            if ok and reqId then
                                ctx.data.judyReqId = reqId
                                ctx.data.judyMode = "chase"
                                return "wait"
                            end
                        end
                        return "abort", "Both exEntitySpawner and RequestChaseVehicle failed for " .. tostring(chosen)
                    end
                    local ent = ctx.data.judyVeh
                    if not ent or not ent:IsAttached() then
                        if ctx.data.judyEntId then
                            ent = Game.FindEntityByID(ctx.data.judyEntId)
                        end
                        if not ent or not ent:IsAttached() then
                            local cand = garageSys:GetLastAttachedVehicle()
                            if cand and cand:IsAttached() and cand:GetRecordID().hash == TweakDBID.new(ctx.data.judyRec).hash then
                                ent = cand
                            end
                        end
                        if ent and ent:IsAttached() then
                            ctx.data.judyVeh = ent
                        else
                            if ctx.stepElapsed >= 20.0 then
                                return "abort", "Judy spawn timeout rec=" .. tostring(ctx.data.judyRec) .. " mode=" .. tostring(ctx.data.judyMode)
                            end
                            return "wait"
                        end
                    end
                    ent:TurnEngineOn(false)
                    ent:ForceBrakesUntilStoppedOrFor(15.0)
                    if not ctx.data.judyStopT then ctx.data.judyStopT = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.judyStopT) < 0.8 then return "wait" end
                    if stateSys:IsVehicleRecordExempt(ent:GetRecordID()) then
                        return "abort", "Judy Van still marked exempt!"
                    end
                    garageSys:SetEcuTargetVehicle(ent)
                    garageSys:SetTuneRearSpoiler(ent, -1, 6)
                    garageSys:SetTuneRearSpoilerXmas(ent, -1, true)
                    garageSys:SetTuneEvenMoreFestive(ent, -1, true)
                    local cord = ent:FindComponentByName(CName.new("cb2079_xmas_cord"))
                    local wrap = ent:FindComponentByName(CName.new("cb2079_xmas_hero_wrap"))
                    if not cord or not cord:IsEnabled() or not wrap or not wrap:IsEnabled() then
                        return "abort", "Judy Van cb2079_xmas_cord or cb2079_xmas_hero_wrap missing/disabled"
                    end
                    frameCar(pl, ent, 4.6, -3.2, 0.95)
                    return "done", "QA-3b Judy Van (" .. tostring(ctx.data.judyRec) .. ", mode=" .. tostring(ctx.data.judyMode) .. ") Shrinkwrap cord + Even More Festive PASS"
                end
            },
            { name = "settle_qa3b", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.6 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "qa3b_judy_van_shrinkwrap", { requireCapture = true }),
            {
                name = "cleanup_e2e",
                fn = function(ctx, _)
                    if ctx.data.judyMode == "ex" and ctx.data.judyVeh and exEntitySpawner and exEntitySpawner.Despawn then
                        pcall(function() exEntitySpawner.Despawn(ctx.data.judyVeh) end)
                    elseif ctx.data.judyVeh then
                        pcall(function() Game.GetPreventionSpawnSystem():RequestDespawn(ctx.data.judyVeh:GetEntityID()) end)
                    end
                    return "done", "Cleaned up aero_styling_double_wing_e2e"
                end
            }
        }
    end)

    register("qa3_hero_lore_probe", function(helpers, params)
        local name = "qa3_hero_lore_probe"
        local function frameHero(pl, veh, distBack, distSide, dz)
            local vp = veh:GetWorldPosition()
            local vf = veh:GetWorldForward()
            local vr = veh:GetWorldRight()
            local camPos = Vector4.new(vp.x - vf.x * distBack + vr.x * distSide, vp.y - vf.y * distBack + vr.y * distSide, vp.z + dz, 1.0)
            local lookDir = Vector4.new(vp.x - camPos.x, vp.y - camPos.y, (vp.z + 0.55) - camPos.z, 0.0)
            local yawDeg = math.deg(math.atan2(-lookDir.x, lookDir.y))
            Game.GetTeleportationFacility():Teleport(pl, camPos, EulerAngles.new(0.0, 0.0, yawDeg))
        end
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "stage_hero_probe",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    garageSys:PrepareShowcaseLotStage()
                    Game.GetTimeSystem():SetGameTimeByHMS(13, 30, 0)
                    return "done", "Staged parking-lot showcase for QA-3 hero lore probe"
                end
            },
            helpers.waitGameplayReadyStep("wait_post_stage_qa3", 2.5),
            {
                name = "qa3_panam",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.pSpawn then
                        ctx.data.pSpawn = true
                        local cands = { "Vehicle.v_standard3_thorton_mackinaw_nomad_panam", "Vehicle.q103_panam_vehicle", "Vehicle.panam_vehicle", "Vehicle.q114_panam_vehicle" }
                        local chosen = nil
                        for _, r in ipairs(cands) do
                            if TweakDB:GetRecord(TweakDBID.new(r)) ~= nil then chosen = r; break end
                        end
                        if not chosen then return "abort", "No Panam TweakDB record found" end
                        ctx.data.pRec = chosen
                        local recId = TweakDBID.new(chosen)
                        local pp = pl:GetWorldPosition()
                        local pf = pl:GetWorldForward()
                        local xform = WorldTransform.new()
                        WorldTransform.SetPosition(xform, Vector4.new(pp.x + pf.x * 7.5, pp.y + pf.y * 7.5, pp.z + 0.05, 1.0))
                        WorldTransform.SetOrientation(xform, pl:GetWorldOrientation())
                        if exEntitySpawner and exEntitySpawner.SpawnRecord then
                            local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord(chosen, xform) end)
                            if ok and eid then ctx.data.pEid = eid; ctx.data.pMode = "ex"; return "wait" end
                        end
                        local prev = Game.GetPreventionSpawnSystem()
                        local strat = SearchFromAnywhereStrategyRequest.Create(Vector2.new(8.0, 26.0), Vector2.new(0.0, 60.0))
                        local ok, reqId = pcall(function() return prev:RequestChaseVehicle(recId, {}, strat) end)
                        if ok and reqId then ctx.data.pMode = "chase"; return "wait" end
                        return "abort", "Failed spawning " .. tostring(chosen)
                    end
                    local ent = ctx.data.pVeh
                    if not ent or not ent:IsAttached() then
                        if ctx.data.pEid then ent = Game.FindEntityByID(ctx.data.pEid) end
                        if not ent or not ent:IsAttached() then
                            local cand = garageSys:GetLastAttachedVehicle()
                            if cand and cand:IsAttached() and cand:GetRecordID().hash == TweakDBID.new(ctx.data.pRec).hash then ent = cand end
                        end
                        if ent and ent:IsAttached() then ctx.data.pVeh = ent else return "wait" end
                    end
                    local pvel = ent:GetLinearVelocity()
                    if math.abs(pvel.z) > 0.15 and ctx.stepElapsed < 4.0 then return "wait" end
                    ent:TurnEngineOn(false)
                    ent:ForceBrakesUntilStoppedOrFor(15.0)
                    if not ctx.data.pT then ctx.data.pT = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.pT) < 0.8 then return "wait" end
                    if stateSys:IsVehicleRecordExempt(ent:GetRecordID()) then return "abort", "Panam exempt!" end
                    garageSys:SetEcuTargetVehicle(ent)
                    garageSys:SetTuneRearSpoiler(ent, -1, 6)
                    garageSys:SetTuneRearSpoilerXmas(ent, -1, true)
                    garageSys:SetTuneEvenMoreFestive(ent, -1, true)
                    local cord = ent:FindComponentByName(CName.new("cb2079_xmas_cord"))
                    local wrap = ent:FindComponentByName(CName.new("cb2079_xmas_hero_wrap"))
                    if not cord or not cord:IsEnabled() or not wrap or not wrap:IsEnabled() then
                        return "abort", "Panam cord/wrap missing/disabled"
                    end
                    frameHero(pl, ent, 4.4, -3.1, 0.85)
                    return "done", "QA-3a Panam PASS (" .. tostring(ctx.data.pRec) .. ", mode=" .. tostring(ctx.data.pMode) .. ")"
                end
            },
            { name = "settle_p", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.6 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "qa3a_panam_warhorse_shrinkwrap", { requireCapture = true }),
            {
                name = "qa3_judy",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.pClean then
                        ctx.data.pClean = true
                        if ctx.data.pMode == "ex" and ctx.data.pVeh and exEntitySpawner and exEntitySpawner.Despawn then
                            pcall(function() exEntitySpawner.Despawn(ctx.data.pVeh) end)
                        elseif ctx.data.pVeh then
                            pcall(function() Game.GetPreventionSpawnSystem():RequestDespawn(ctx.data.pVeh:GetEntityID()) end)
                        end
                    end
                    if not ctx.data.jSpawn then
                        ctx.data.jSpawn = true
                        local cands = { "Vehicle.judy_van", "Vehicle.sq030_judy_van", "Vehicle.q105_judy_van", "Vehicle.v_standard25_villefort_columbus_judy_van", "Vehicle.q003_judy_van" }
                        local chosen = nil
                        local chosenFallback = nil
                        for _, r in ipairs(cands) do
                            local rec = TweakDB:GetRecord(TweakDBID.new(r))
                            if rec ~= nil then
                                if not chosenFallback then chosenFallback = r end
                                local ep = tostring(TweakDB:GetFlat(r .. ".entityTemplatePath") or "")
                                if string.find(string.lower(ep), "judy_van", 1, true) then
                                    chosen = r
                                    break
                                end
                            end
                        end
                        if not chosen then
                            local allV = TweakDB:GetRecords("gamedataVehicle_Record")
                            if allV then
                                for _, rec in ipairs(allV) do
                                    local ep = tostring(rec:EntityTemplatePath() or "")
                                    if string.find(string.lower(ep), "judy_van", 1, true) then
                                        chosen = rec:GetID().value
                                        break
                                    end
                                end
                            end
                        end
                        chosen = chosen or chosenFallback
                        if not chosen then return "abort", "No Judy TweakDB record found" end
                        ctx.data.jRec = chosen
                        local recId = TweakDBID.new(chosen)
                        local pp = pl:GetWorldPosition()
                        local pf = pl:GetWorldForward()
                        local xform = WorldTransform.new()
                        WorldTransform.SetPosition(xform, Vector4.new(pp.x + pf.x * 7.5, pp.y + pf.y * 7.5, pp.z + 0.05, 1.0))
                        WorldTransform.SetOrientation(xform, pl:GetWorldOrientation())
                        if exEntitySpawner and exEntitySpawner.SpawnRecord then
                            local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord(chosen, xform) end)
                            if ok and eid then ctx.data.jEid = eid; ctx.data.jMode = "ex"; return "wait" end
                        end
                        local prev = Game.GetPreventionSpawnSystem()
                        local strat = SearchFromAnywhereStrategyRequest.Create(Vector2.new(8.0, 26.0), Vector2.new(0.0, 60.0))
                        local ok, reqId = pcall(function() return prev:RequestChaseVehicle(recId, {}, strat) end)
                        if ok and reqId then ctx.data.jMode = "chase"; return "wait" end
                        return "abort", "Failed spawning " .. tostring(chosen)
                    end
                    local ent = ctx.data.jVeh
                    if not ent or not ent:IsAttached() then
                        if ctx.data.jEid then ent = Game.FindEntityByID(ctx.data.jEid) end
                        if not ent or not ent:IsAttached() then
                            local cand = garageSys:GetLastAttachedVehicle()
                            if cand and cand:IsAttached() and cand:GetRecordID().hash == TweakDBID.new(ctx.data.jRec).hash then ent = cand end
                        end
                        if ent and ent:IsAttached() then ctx.data.jVeh = ent else return "wait" end
                    end
                    local jvel = ent:GetLinearVelocity()
                    if math.abs(jvel.z) > 0.15 and ctx.stepElapsed < 4.0 then return "wait" end
                    ent:TurnEngineOn(false)
                    ent:ForceBrakesUntilStoppedOrFor(15.0)
                    if not ctx.data.jT then ctx.data.jT = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.jT) < 0.8 then return "wait" end
                    if stateSys:IsVehicleRecordExempt(ent:GetRecordID()) then return "abort", "Judy exempt! rec=" .. tostring(ctx.data.jRec) end
                    garageSys:SetEcuTargetVehicle(ent)
                    garageSys:SetTuneRearSpoiler(ent, -1, 6)
                    garageSys:SetTuneRearSpoilerXmas(ent, -1, true)
                    garageSys:SetTuneEvenMoreFestive(ent, -1, true)
                    local cord = ent:FindComponentByName(CName.new("cb2079_xmas_cord"))
                    local wrap = ent:FindComponentByName(CName.new("cb2079_xmas_hero_wrap"))
                    if not cord or not cord:IsEnabled() or not wrap or not wrap:IsEnabled() then
                        return "abort", string.format("Judy cord/wrap missing/disabled (rec=%s cord=%s/%s wrap=%s/%s)",
                            tostring(ctx.data.jRec), tostring(cord ~= nil), tostring(cord and cord:IsEnabled()),
                            tostring(wrap ~= nil), tostring(wrap and wrap:IsEnabled()))
                    end
                    frameHero(pl, ent, 4.6, -3.2, 0.95)
                    return "done", "QA-3b Judy PASS (" .. tostring(ctx.data.jRec) .. ", mode=" .. tostring(ctx.data.jMode) .. ")"
                end
            },
            { name = "settle_j", timeoutSec = 5.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.6 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "qa3b_judy_van_shrinkwrap", { requireCapture = true }),
            {
                name = "cleanup_probe",
                fn = function(ctx, _)
                    if ctx.data.jMode == "ex" and ctx.data.jVeh and exEntitySpawner and exEntitySpawner.Despawn then
                        pcall(function() exEntitySpawner.Despawn(ctx.data.jVeh) end)
                    elseif ctx.data.jVeh then
                        pcall(function() Game.GetPreventionSpawnSystem():RequestDespawn(ctx.data.jVeh:GetEntityID()) end)
                    end
                    return "done", "Cleaned up qa3_hero_lore_probe"
                end
            }
        }
    end)

end
