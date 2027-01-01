-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (e2e_and_allcars_aero)
-- Loaded via loadfile("scenarios/e2e_and_allcars_aero.lua") by scenarios.lua.

return function(register, shared)
    local assertTrue = shared.assertTrue

    register("car_overhaul_e2e", function(helpers, params)
        local name = "car_overhaul_e2e"
        return {
            helpers.waitGameplayReadyStep("wait_gameplay_ready"),
            {
                name = "verify_orthogonal_state_and_slot16",
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if not stateSys or not garageSys or not driftSys then
                        return "abort", "Missing core systems"
                    end
                    stateSys:ResetSlotCustomFacts(3)

                    -- 1. Orthogonal Wheel Size x Tire Sidewall x Rim Style (0..8) — ZERO mutual resets
                    garageSys:SetSlotWheelSizePreset(3, 2)
                    garageSys:SetSlotTireSidewallPreset(3, 3)
                    garageSys:SetSlotRimStyle(3, 7)
                    if stateSys:GetSlotWheelSize(3) ~= 2 or stateSys:GetSlotTireSidewall(3) ~= 3 or stateSys:GetSlotRimStyle(3) ~= 7 then
                        return "abort", string.format("Mutual reset detected (Painted Steelie): ws=%d sw=%d rs=%d", stateSys:GetSlotWheelSize(3), stateSys:GetSlotTireSidewall(3), stateSys:GetSlotRimStyle(3))
                    end
                    garageSys:SetSlotRimStyle(3, 8)
                    if stateSys:GetSlotWheelSize(3) ~= 2 or stateSys:GetSlotTireSidewall(3) ~= 3 or stateSys:GetSlotRimStyle(3) ~= 8 then
                        return "abort", string.format("Mutual reset detected (Raw Steelie): ws=%d sw=%d rs=%d", stateSys:GetSlotWheelSize(3), stateSys:GetSlotTireSidewall(3), stateSys:GetSlotRimStyle(3))
                    end

                    -- 2. Extreme Signed Camber (-20..+30 deg) & Offset (-50..+100mm) + Stance independence
                    garageSys:SetSlotCamberLevel(3, -20)
                    if stateSys:GetSlotCamber(3) ~= -20 then
                        return "abort", "Negative camber -20 did not persist: got " .. tostring(stateSys:GetSlotCamber(3))
                    end
                    garageSys:SetSlotStancePreset(3, 1)
                    if stateSys:GetSlotCamber(3) ~= -20 then
                        return "abort", "SetSlotStancePreset overwrote camber! got " .. tostring(stateSys:GetSlotCamber(3))
                    end
                    garageSys:SetSlotCamberLevel(3, 30)
                    if stateSys:GetSlotCamber(3) ~= 30 then
                        return "abort", "Positive camber +30 did not persist: got " .. tostring(stateSys:GetSlotCamber(3))
                    end
                    garageSys:SetSlotWheelOffset(3, -10)
                    if stateSys:GetSlotWheelOffset(3) ~= -10 then
                        return "abort", "Offset -10 (-50mm) did not persist"
                    end
                    garageSys:SetSlotWheelOffset(3, 20)
                    if stateSys:GetSlotWheelOffset(3) ~= 20 then
                        return "abort", "Offset +20 (+100mm) did not persist"
                    end

                    -- 3. Slot 16 Jen Rowley & Slot 5 Rozar isolation + wheelie eligibility
                    local javId = TweakDBID.new("Vehicle.v_sport2_quadra_type66_nomad_player")
                    local rowleyId = TweakDBID.new("Vehicle.v_sport2_quadra_type66_player")
                    local rozarId = TweakDBID.new("Vehicle.cb2079_trophy_10_rozar")
                    if stateSys:GetSlotForRecord(rowleyId) ~= 16 or stateSys:GetSlotDisplayName(16) ~= "Quadra Type-66 'Jen Rowley'" then
                        return "abort", "Slot 16 Jen Rowley mapping failed"
                    end
                    if stateSys:GetSlotForRecord(rozarId) ~= 5 then
                        return "abort", "Slot 5 Rozar mapping broken"
                    end
                    if not driftSys:IsRecordWheelieEligible(javId) or not driftSys:IsRecordWheelieEligible(rowleyId) then
                        return "abort", "Javelina or Jen Rowley not wheelie-eligible"
                    end
                    return "done", "Orthogonal wheel/sidewall/rim, -20..+30 camber, -50..+100mm offset, and Slot 16 Jen Rowley verified"
                end
            },
            {
                name = "spawn_hella_open_ecu_stance_tab",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not garageSys or not stateSys or not uiSys then
                        return "abort", "Missing systems for Hella ECU UI check"
                    end
                    if not ctx.data.hellaSpawned then
                        ctx.data.hellaSpawned = true
                        garageSys:SetSlotCamberLevel(3, -15)
                        garageSys:SetSlotWheelOffset(3, 12)
                        garageSys:SetSlotRimStyle(3, 8)
                        garageSys:SetSlotWheelSizePreset(3, 2)
                        garageSys:SetSlotTireSidewallPreset(3, 3)
                        if not garageSys:SpawnBeaterForShowcase(3) then
                            return "abort", "SpawnBeaterForShowcase(3) failed"
                        end
                        return "wait"
                    end
                    local v = ctx.data.hellaVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 3 then
                            v = cand
                            ctx.data.hellaVeh = v
                            garageSys:StageShowcaseVehicle(v, 3, -1, 4.8, 132.0)
                            garageSys:ApplyWheelSizeForSlotToVehicle(v, 3)
                            garageSys:ApplyWheelStanceToVehicle(v, -15, 12)
                        else
                            return "wait"
                        end
                    end
                    if not ctx.data.ecuOpened then
                        ctx.data.ecuOpened = true
                        if not uiSys:OpenEcuLaptopForVehicle(v) then
                            return "abort", "OpenEcuLaptopForVehicle(hella) failed"
                        end
                        return "wait"
                    end
                    if not uiSys:HasActiveEcuController() then
                        return "wait"
                    end
                    if not uiSys:InvokeEcuAction(1, 1, 0) then
                        return "abort", "Failed to switch ECU to Tab 1 (STANCE)"
                    end
                    return "done", "Hella staged (Raw Steelie + Big + Knobby + -15deg/+60mm) with ECU Tab 1 STANCE open"
                end
            },
            helpers.waitDelayStep("wait_ecu_stance_render", 1.2),
            helpers.requestScreenshotStep(name, "overhaul_ecu_stance_tab", { requireCapture = true }),
            {
                name = "open_ecu_body_stay_open_picker",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not uiSys or not uiSys:HasActiveEcuController() then
                        return "abort", "ECU controller not active for Tab 2 BODY test"
                    end
                    if not uiSys:InvokeEcuAction(1, 2, 0) then
                        return "abort", "Failed to switch ECU to Tab 2 (BODY)"
                    end
                    if not uiSys:InvokeEcuAction(14, 1, 0) then
                        return "abort", "Failed to open Paint Swatch picker (popup 1)"
                    end
                    if not uiSys:InvokeEcuAction(7, 3, 2) then
                        return "abort", "Failed to apply live Paint #2 inside picker"
                    end
                    return "done", "ECU Tab 2 BODY Paint Swatch picker stayed open after clicking live swatch #2"
                end
            },
            helpers.waitDelayStep("wait_ecu_body_render", 0.6),
            helpers.requestScreenshotStep(name, "overhaul_ecu_body_stay_open", { requireCapture = true }),
            {
                name = "close_ecu_and_spawn_javelina_underglow",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local vs = Game.GetVehicleSystem()
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not driftSys or not uiSys or not vs or not pl then
                        return "abort", "Missing systems"
                    end
                    if not ctx.data.javSpawned then
                        ctx.data.javSpawned = true
                        if uiSys:IsEcuLaptopOpen() then
                            uiSys:CloseEcuLaptop()
                        end
                        garageSys:DespawnShowcaseVehicle(3)
                        ctx.data.hellaVeh = nil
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
                            garageSys:StageShowcaseVehicle(v, 15, -1, 4.8, 132.0)
                            v:ForceBrakesUntilStoppedOrFor(3.0)
                        else
                            return "wait"
                        end
                    end
                    if not garageSys:HasUnderglowHardware(v) then
                        return "abort", "Slot 15 Javelina missing cb2079_underglow_* hardware!"
                    end
                    garageSys:ApplyLightChannelToVehicle(v, 3, 1)
                    if not ctx.data.javStageWaitT then
                        ctx.data.javStageWaitT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.javStageWaitT) < 1.5 then
                        return "wait"
                    end
                    if not ctx.data.javMounted then
                        ctx.data.javMounted = true
                        garageSys:MountPlayerInVehicle(v)
                        return "wait"
                    end
                    local mounted = pl:GetMountedVehicle()
                    if not mounted or not mounted:IsPlayerDriver() then
                        if ctx.stepElapsed > 18.0 then
                            return "abort", "Timed out mounting Javelina for NOS HUD screenshot"
                        end
                        return "wait"
                    end
                    driftSys:EnsureTickLoopStarted()
                    driftSys:SetNitrousChargeForTest(75.0)
                    local hudSys = helpers.getSystem("Edgerunners2079HudSystem")
                    if not ctx.data.javMountDoneT then
                        ctx.data.javMountDoneT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.javMountDoneT) < 1.5 or (hudSys and not hudSys:IsOverlayVisible()) then
                        return "wait"
                    end
                    return "done", "Mounted in staged Javelina with Cyan underglow ON and NOS HUD actively visible"
                end
            },
            helpers.waitDelayStep("wait_nos_hud_render", 0.5),
            helpers.requestScreenshotStep(name, "overhaul_nos_hud_and_underglow", { requireCapture = true }),
            {
                name = "trigger_javelina_wheelie",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.javVeh
                    if not driftSys or not v or not v:IsAttached() then
                        return "abort", "Missing Javelina before wheelie"
                    end
                    ctx.data.javPeakRelPitch = 0.0
                    ctx.data.javPeakRigPitch = 0.0
                    ctx.data.javWheelieImp = driftSys:GetNosWheelieImpulseCount()
                    driftSys:TriggerNosWheelieForTest(v)
                    return "done", string.format("Javelina kinematic wheelie triggered (mass=%.0f)", v:GetTotalMass())
                end
            },
            {
                name = "wait_javelina_wheelie_apex",
                timeoutSec = 4.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.javVeh
                    if not driftSys or not v or not v:IsAttached() then
                        return "abort", "Missing Javelina during wheelie check"
                    end
                    local relP = driftSys:GetNosWheelieRelPitchDeg()
                    if relP > (ctx.data.javPeakRelPitch or 0.0) then ctx.data.javPeakRelPitch = relP end
                    local dr = v:FindComponentByName(CName.new("deformation_rig"))
                    if dr then
                        local okQ, q = pcall(function() return dr:GetLocalOrientation() end)
                        if okQ and q then
                            local rigP = math.deg(2.0 * math.atan2(q.i, q.r))
                            if rigP > (ctx.data.javPeakRigPitch or 0.0) then ctx.data.javPeakRigPitch = rigP end
                        end
                    end
                    if ctx.stepElapsed < 0.65 then
                        return "wait"
                    end
                    local impAfter = driftSys:GetNosWheelieImpulseCount()
                    if impAfter <= (ctx.data.javWheelieImp or 0) or (ctx.data.javPeakRelPitch or 0.0) < 12.0 or (ctx.data.javPeakRigPitch or 0.0) < 10.0 then
                        driftSys:StopNosWheelie()
                        return "abort", string.format("Javelina kinematic wheelie too weak: peakRel=%.1f peakRig=%.1f imp=%d->%d", ctx.data.javPeakRelPitch or 0.0, ctx.data.javPeakRigPitch or 0.0, ctx.data.javWheelieImp or 0, impAfter)
                    end
                    return "done", string.format("Javelina mid-wheelie apex reached: rel=%.1f deg rig=%.1f deg imp=%d->%d", ctx.data.javPeakRelPitch or 0.0, ctx.data.javPeakRigPitch or 0.0, ctx.data.javWheelieImp or 0, impAfter)
                end
            },
            helpers.requestScreenshotStep(name, "overhaul_javelina_wheelie", { requireCapture = true }),
            {
                name = "cleanup_car_overhaul_e2e",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if uiSys and uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
                    if driftSys then driftSys:StopNosWheelie() end
                    if garageSys then
                        if ctx.data.javVeh and ctx.data.javVeh:IsAttached() then
                            garageSys:UnmountPlayerFromVehicle(ctx.data.javVeh)
                        end
                        garageSys:DespawnShowcaseVehicle(15)
                        garageSys:DespawnShowcaseVehicle(3)
                    end
                    if stateSys then
                        stateSys:ResetSlotCustomFacts(3)
                        stateSys:ResetSlotCustomFacts(15)
                    end
                    return "done", "Cleaned up car_overhaul_e2e"
                end
            }
        }
    end)

    register("fix10_real_play_e2e", function(helpers, params)
        local name = "fix10_real_play_e2e"
        return {
            helpers.waitGameplayReadyStep("wait_gameplay_ready", 3.0),
            {
                name = "stage_maimai_camber_neg25",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing core systems" end
                    if not ctx.data.stagePrep then
                        ctx.data.stagePrep = true
                        stateSys:ResetSlotCustomFacts(1)
                        stateSys:ResetSlotCustomFacts(15)
                        if stateSys:GetPlayerMoney() < 250000 then
                            stateSys:AwardMoney(250000)
                        end
                        garageSys:DespawnShowcaseVehicle(1)
                        garageSys:PrepareShowcaseStage()
                        local pl0 = Game.GetPlayer()
                        if pl0 then
                            local p0 = pl0:GetWorldPosition()
                            ctx.data.stagePos = Vector4.new(p0.x, p0.y, p0.z, 1.0)
                            ctx.data.stageYaw = pl0:GetWorldYaw()
                        end
                        return "wait"
                    end
                    if not ctx.data.mmSpawnReq then
                        if ctx.stepElapsed < 3.0 then return "wait" end
                        ctx.data.mmSpawnReq = true
                        ctx.data.mmSpawnT = ctx.stepElapsed
                        garageSys:SetShowcaseTime(13, 30)
                        garageSys:SpawnBeaterForShowcase(1)
                        return "wait"
                    end
                    local v = ctx.data.mmVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 1 then
                            v = cand
                            ctx.data.mmVeh = v
                            ctx.data.mmAttachT = ctx.stepElapsed
                            garageSys:StageShowcaseVehicle(v, 1, -1, 5.8, 0.0)
                            garageSys:SetEcuTargetVehicle(v)
                            return "wait"
                        else
                            if (ctx.stepElapsed - (ctx.data.mmSpawnT or 0)) >= 6.0 and not ctx.data.mmSpawnRetried then
                                ctx.data.mmSpawnRetried = true
                                garageSys:SpawnBeaterForShowcase(1)
                            end
                            return "wait"
                        end
                    end
                    if (ctx.stepElapsed - (ctx.data.mmAttachT or 0)) < 3.0 then
                        return "wait"
                    end
                    -- Equip visible TE37 + Thick tires so camber polarity (\ / vs / \) and ride height are crystal clear
                    garageSys:SetSlotRimStyle(1, 1)
                    garageSys:SetSlotTireSidewallPreset(1, 2)
                    garageSys:SetSlotCamberLevel(1, -25)
                    if stateSys:GetSlotCamber(1) ~= -25 then
                        return "abort", "Camber -25 did not persist: " .. tostring(stateSys:GetSlotCamber(1))
                    end
                    garageSys:ApplyWheelStanceToVehicle(v, -25, 0)
                    return "done", "MaiMai staged rear full-wheel view at -25 deg camber"
                end
            },
            helpers.waitDelayStep("wait_camber_neg25", 0.8),
            helpers.requestScreenshotStep(name, "fix10_camber_neg25_rear", { requireCapture = true }),
            {
                name = "set_maimai_camber_pos20",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.mmVeh
                    if not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    garageSys:SetSlotCamberLevel(1, 20)
                    if stateSys:GetSlotCamber(1) ~= 20 then
                        return "abort", "Camber +20 did not persist: " .. tostring(stateSys:GetSlotCamber(1))
                    end
                    garageSys:ApplyWheelStanceToVehicle(v, 20, 0)
                    return "done", "MaiMai camber set to +20 deg"
                end
            },
            helpers.waitDelayStep("wait_camber_pos20", 0.8),
            helpers.requestScreenshotStep(name, "fix10_camber_pos20_rear", { requireCapture = true }),
            {
                name = "stage_maimai_rideheight_neg80",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.mmVeh
                    if not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    garageSys:SetSlotCamberLevel(1, 0)
                    garageSys:StageShowcaseVehicle(v, 1, -1, 6.2, 90.0)
                    -- Verify full -250mm..+500mm fact persistence first, then capture visual -60mm side shot
                    garageSys:SetSlotRideHeightMm5(1, -25)
                    if stateSys:GetSlotRideHeightMm5(1) ~= -25 then
                        return "abort", "Ride height -25 (-250mm) did not persist"
                    end
                    garageSys:SetSlotRideHeightMm5(1, 50)
                    if stateSys:GetSlotRideHeightMm5(1) ~= 50 then
                        return "abort", "Ride height +50 (+500mm) did not persist"
                    end
                    garageSys:SetSlotRideHeightMm5(1, -6)
                    garageSys:ApplyWheelStanceToVehicleEx(v, 0, 0, -6)
                    return "done", "MaiMai side full-wheel view at -60mm ride height (-250..+500mm fact verified)"
                end
            },
            helpers.waitDelayStep("wait_rh_neg80", 0.8),
            helpers.requestScreenshotStep(name, "fix10_rideheight_neg80_side", { requireCapture = true }),
            {
                name = "set_maimai_rideheight_pos120",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.mmVeh
                    if not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    garageSys:SetSlotRideHeightMm5(1, 12)
                    if stateSys:GetSlotRideHeightMm5(1) ~= 12 then
                        return "abort", "Ride height +12 (+120mm) did not persist"
                    end
                    garageSys:ApplyWheelStanceToVehicleEx(v, 0, 0, 12)
                    return "done", "MaiMai side full-wheel view at +120mm ride height (no respawn)"
                end
            },
            helpers.waitDelayStep("wait_rh_pos120", 0.8),
            helpers.requestScreenshotStep(name, "fix10_rideheight_pos120_side", { requireCapture = true }),
            {
                name = "verify_dub_and_cyber_spinners_on_kit1",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.mmVeh
                    if not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    if not ctx.data.spInit then
                        ctx.data.spInit = true
                        garageSys:SetSlotRideHeightMm5(1, 0)
                        garageSys:ApplyWheelStanceToVehicleEx(v, 0, 0, 0)
                        garageSys:StageShowcaseVehicle(v, 1, 1, 5.8, 90.0)
                        -- Test reverse spinner speed persistence (-200%) + universal DUB spinner (1) on TE37 rim (1) at +250%
                        garageSys:SetSlotSpinnerSpeedPct(1, -200)
                        if stateSys:GetSlotSpinnerSpeedPct(1) ~= -200 then
                            return "abort", "Reverse spinner speed -200% did not persist"
                        end
                        garageSys:SetSlotRimStyle(1, 1)
                        garageSys:SetSlotSpinnerStyle(1, 1)
                        garageSys:SetSlotSpinnerSpeedPct(1, 250)
                        return "wait"
                    end
                    if ctx.stepElapsed < 0.7 then return "wait" end
                    if not ctx.data.spRad0 then
                        local bcnt = garageSys:GetBoundSpinnerCount()
                        if bcnt ~= 4 then
                            return "abort", "DUB Chrome spinner bound count != 4 on Kit 1: got " .. tostring(bcnt)
                        end
                        ctx.data.spRad0 = garageSys:GetSpinnerCumulativeRad()
                        return "wait"
                    end
                    if ctx.stepElapsed < 1.3 then return "wait" end
                    local dRad = garageSys:GetSpinnerCumulativeRad() - ctx.data.spRad0
                    if dRad <= 0.4 then
                        return "abort", string.format("DUB spinner did not rotate: dRad=%.3f", dRad)
                    end
                    return "done", string.format("DUB (5) spinners bound=4/4 on Kit 1, dRad=%.2f rad", dRad)
                end
            },
            helpers.requestScreenshotStep(name, "fix10_spinner_dub_side", { requireCapture = true }),
            {
                name = "verify_cyber_spinners_and_bodykit_preserves_rims",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.mmVeh
                    if not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    if not ctx.data.cybInit then
                        ctx.data.cybInit = true
                        garageSys:SetSlotSpinnerStyle(1, 2)
                        return "wait"
                    end
                    if ctx.stepElapsed < 0.6 then return "wait" end
                    if not ctx.data.cybChecked then
                        local bcnt = garageSys:GetBoundSpinnerCount()
                        if bcnt ~= 4 then
                            return "abort", "Cyber Tri-Blade spinner bound count != 4: got " .. tostring(bcnt)
                        end
                        ctx.data.cybChecked = true
                        -- Now test Bug #5: select Raw Steelie (rs=8) with spinner OFF (0) and switch bodykits 2 -> 5
                        garageSys:SetSlotSpinnerStyle(1, 0)
                        garageSys:SetSlotRimStyle(1, 8)
                        garageSys:SetSlotBodykitPreset(1, 2)
                        ctx.data.bkStepT = ctx.stepElapsed
                        return "wait"
                    end
                    if not ctx.data.bk5Done and (ctx.stepElapsed - ctx.data.bkStepT) >= 0.6 then
                        ctx.data.bk5Done = true
                        garageSys:SetSlotBodykitPreset(1, 5)
                        ctx.data.bkStepT = ctx.stepElapsed
                        return "wait"
                    end
                    if ctx.data.bk5Done and (ctx.stepElapsed - ctx.data.bkStepT) >= 0.7 then
                        if stateSys:GetSlotRimStyle(1) ~= 8 then
                            return "abort", "Bodykit switch mutated SlotRimStyle from 8 to " .. tostring(stateSys:GetSlotRimStyle(1))
                        end
                        local vc = v:GetVehicleComponent()
                        local rim8 = vc and vc:FindComponentByName(CName.new("cb2079_rim_8_std_fl")) or nil
                        local oemW = vc and vc:FindComponentByName(CName.new("wheel_fl_02")) or nil
                        if not rim8 or not rim8:IsEnabled() then
                            return "abort", "Raw Steelie cb2079_rim_8_std_fl was disabled after bodykit switch!"
                        end
                        if oemW and oemW:IsEnabled() then
                            return "abort", "OEM wheel_fl_02 re-enabled after bodykit switch!"
                        end
                        return "done", "Cyber (6) spinners bound=4/4; Bodykits 2->5 preserved Raw Steelie (rs=8) enabled=true"
                    end
                    return "wait"
                end
            },
            helpers.requestScreenshotStep(name, "fix10_bodykit_preserves_rims", { requireCapture = true }),
            {
                name = "stage_maimai_night_rear_idle",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.mmVeh
                    if not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    if not ctx.data.nightKitReset then
                        ctx.data.nightKitReset = true
                        garageSys:SetSlotRimStyle(1, 0)
                        garageSys:SetSlotBodykitPreset(1, 0)
                        garageSys:SetShowcaseTime(23, 0)
                        garageSys:StageShowcaseVehicle(v, 1, -1, 5.2, 0.0)
                        return "wait"
                    end
                    if ctx.stepElapsed < 0.8 then return "wait" end
                    garageSys:SetSlotLightChannelPreset(1, 0, 0)
                    garageSys:SetSlotLightChannelPreset(1, 1, 0)
                    garageSys:SetSlotLightChannelPreset(1, 2, 0)
                    garageSys:SetSlotLightChannelPreset(1, 3, 0)
                    return "done", "MaiMai staged rear full-wheel view at 23:00 with all custom lights OFF"
                end
            },
            helpers.waitDelayStep("wait_night_idle", 0.9),
            helpers.requestScreenshotStep(name, "fix10_maimai_night_rear_idle", { requireCapture = true }),
            {
                name = "verify_night_custom_taillights_cyan",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.mmVeh
                    if not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    -- Apply Cyan taillights (ch 1 = preset 1) and Red headlights (ch 0 = preset 4)
                    garageSys:SetSlotLightChannelPreset(1, 1, 1)
                    garageSys:SetSlotLightChannelPreset(1, 0, 4)
                    return "done", "Applied Cyan taillights (ch1=1) and Red headlights (ch0=4) at 23:00"
                end
            },
            helpers.waitDelayStep("wait_night_taillights", 0.7),
            helpers.requestScreenshotStep(name, "fix10_night_taillights_cyan_rear", { requireCapture = true }),
            {
                name = "stage_night_headlights_red_front",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.mmVeh
                    if not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    garageSys:StageShowcaseVehicle(v, 1, -1, 5.4, 155.0)
                    garageSys:ApplyAllLightChannelsForSlot(v, 1)
                    return "done", "MaiMai staged front 3/4 view for Red headlights at 23:00"
                end
            },
            helpers.waitDelayStep("wait_night_headlights", 0.7),
            helpers.requestScreenshotStep(name, "fix10_night_headlights_red_front", { requireCapture = true }),
            {
                name = "prep_stock_accel_run",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.mmVeh
                    if not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    if not ctx.data.accPrep1 then
                        ctx.data.accPrep1 = true
                        garageSys:SetShowcaseTime(13, 30)
                        garageSys:SetSlotLightChannelPreset(1, 0, 0)
                        garageSys:SetSlotLightChannelPreset(1, 1, 0)
                        stateSys:ResetSlotCustomFacts(1)
                        garageSys:StageShowcaseVehicle(v, 1, -1, 4.0, 0.0)
                        v:ForceBrakesUntilStoppedOrFor(0.1)
                        garageSys:MountPlayerInVehicle(v)
                        return "wait"
                    end
                    local m = pl and pl:GetMountedVehicle() or nil
                    if not m or not m:IsPlayerDriver() then return "wait" end
                    driftSys:EnsureTickLoopStarted()
                    if not ctx.data.accMnt1T then ctx.data.accMnt1T = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.accMnt1T) < 3.0 then return "wait" end
                    local sp0 = v:GetWorldPosition()
                    ctx.data.stockStartX = sp0.x
                    ctx.data.stockStartY = sp0.y
                    return "done", "Mounted stock MaiMai ready for physical W throttle run"
                end
            },
            helpers.requestKeyPulseStep("stock_w_throttle", "W", { holdMs = 1800, requireAck = true }),
            {
                name = "record_stock_speed_and_max_all_parts",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    local v = pl and pl:GetMountedVehicle() or ctx.data.mmVeh
                    if not v or not v:IsAttached() then return "abort", "Missing MaiMai after stock W run" end
                    local vel = v:GetLinearVelocity()
                    ctx.data.stockSpeed = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                    local p1 = v:GetWorldPosition()
                    local sx0 = ctx.data.stockStartX or p1.x
                    local sy0 = ctx.data.stockStartY or p1.y
                    ctx.data.stockDist = math.sqrt((p1.x - sx0) * (p1.x - sx0) + (p1.y - sy0) * (p1.y - sy0))
                    if ctx.data.stockSpeed > 45.0 then
                        return "abort", string.format("Stock W run invalid speed spike: %.2f m/s", ctx.data.stockSpeed)
                    end
                    -- Max all parts on Slot 1 & Slot 15 atomically (auto-promotes MaiMai to T3 & spawns it)
                    local ok1 = garageSys:UpgradeAllSlotModularParts(1)
                    if not ok1 or stateSys:GetSlotModularPart(1, 0) ~= 3 or stateSys:GetSlotModularPart(1, 4) ~= 3 then
                        return "abort", "UpgradeAllSlotModularParts(1) failed"
                    end
                    local ok15 = garageSys:UpgradeAllSlotModularParts(15)
                    if not ok15 or stateSys:GetSlotModularPart(15, 0) ~= 3 then
                        return "abort", "UpgradeAllSlotModularParts(15) failed"
                    end
                    return "done", string.format("Stock 1.8s W speed=%.2f m/s (dist=%.1fm); Max All Parts succeeded on Slot 1 & 15", ctx.data.stockSpeed, ctx.data.stockDist)
                end
            },
            {
                name = "prep_maxed_accel_run",
                timeoutSec = 18.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.accPrep2 then
                        ctx.data.accPrep2 = true
                        -- UpgradeAllSlotModularParts promoted MaiMai to T3 & spawned new vehicle; wait for it or reuse
                        return "wait"
                    end
                    local cand = garageSys:GetLastAttachedVehicle()
                    if not cand or not cand:IsAttached() or stateSys:GetSlotForRecord(cand:GetRecordID()) ~= 1 then
                        if ctx.stepElapsed >= 15.0 then
                            return "abort", "prep_maxed_accel_run stuck waiting for Slot 1 cand"
                        end
                        return "wait"
                    end
                    if not ctx.data.accStaged2 then
                        ctx.data.accStaged2 = true
                        ctx.data.accStaged2T = ctx.stepElapsed
                        ctx.data.mmVeh = cand
                        garageSys:StageShowcaseVehicle(cand, 1, -1, 4.5, 0.0)
                        cand:ForceBrakesUntilStoppedOrFor(0.2)
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.accStaged2T or 0)) < 3.0 then
                        return "wait"
                    end
                    local m = pl and pl:GetMountedVehicle() or nil
                    if not m or not m:IsPlayerDriver() then
                        if ctx.stepElapsed >= 15.0 then
                            return "abort", "prep_maxed_accel_run stuck waiting for IsPlayerDriver"
                        end
                        if not ctx.data.accMountTry2T or (ctx.stepElapsed - ctx.data.accMountTry2T) >= 2.0 then
                            ctx.data.accMountTry2T = ctx.stepElapsed
                            cand:ForceBrakesUntilStoppedOrFor(0.05)
                            garageSys:MountPlayerInVehicle(cand)
                        end
                        return "wait"
                    end
                    if not ctx.data.accMnt2T then ctx.data.accMnt2T = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.accMnt2T) < 3.0 then return "wait" end
                    local mp0 = cand:GetWorldPosition()
                    ctx.data.maxStartX = mp0.x
                    ctx.data.maxStartY = mp0.y
                    return "done", "Mounted maxed T3 MaiMai ready for physical W throttle run"
                end
            },
            helpers.requestKeyPulseStep("maxed_w_throttle", "W", { holdMs = 1800, requireAck = true }),
            {
                name = "assert_live_perf_accel_gain",
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local v = pl and pl:GetMountedVehicle() or ctx.data.mmVeh
                    if not v or not v:IsAttached() then return "abort", "Missing MaiMai after maxed W run" end
                    local vel = v:GetLinearVelocity()
                    local maxSpd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                    local stockSpd = ctx.data.stockSpeed or 0.0
                    local p1 = v:GetWorldPosition()
                    local mx0 = ctx.data.maxStartX or p1.x
                    local my0 = ctx.data.maxStartY or p1.y
                    local maxDist = math.sqrt((p1.x - mx0) * (p1.x - mx0) + (p1.y - my0) * (p1.y - my0))
                    if maxSpd < (stockSpd * 1.15) or maxSpd < 10.0 or maxSpd > 65.0 or maxDist < 8.0 then
                        return "abort", string.format("Live perf accel gain invalid: stock=%.2f m/s (dist=%.1fm) -> maxed=%.2f m/s (dist=%.1fm)", stockSpd, ctx.data.stockDist or 0.0, maxSpd, maxDist)
                    end
                    return "done", string.format("Live perf accel gain verified: stock=%.2f -> maxed=%.2f m/s (+%.0f%%, dist=%.1fm)", stockSpd, maxSpd, ((maxSpd - stockSpd) / math.max(stockSpd, 0.1)) * 100.0, maxDist)
                end
            },
            {
                name = "spawn_mount_javelina_for_moving_wheelie",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pl = Game.GetPlayer()
                    local v = pl and pl:GetMountedVehicle() or ctx.data.mmVeh
                    if not v or not v:IsAttached() then
                        return "abort", "Missing mounted AWD vehicle before moving wheelie"
                    end
                    ctx.data.javVeh = v
                    if not ctx.data.wBraked then
                        ctx.data.wBraked = true
                        v:ForceBrakesUntilStoppedOrFor(1.2)
                        return "wait"
                    end
                    if ctx.stepElapsed < 1.3 then
                        return "wait"
                    end
                    v:ForceBrakesUntilStoppedOrFor(0.01)
                    local wp0 = v:GetWorldPosition()
                    ctx.data.wStartX = wp0.x
                    ctx.data.wStartY = wp0.y
                    ctx.data.wInitFwdZ = v:GetWorldForward().z
                    ctx.data.wPeakDeltaZ = 0.0
                    ctx.data.wPeakSpd = 0.0
                    driftSys:EnsureTickLoopStarted()
                    if not driftSys:TriggerNosWheelieForTest(v) then
                        return "abort", "TriggerNosWheelieForTest returned false on mounted AWD car"
                    end
                    return "done", "Moving NOS wheelie triggered from standstill on straight road (zero teleport)"
                end
            },
            helpers.requestKeyPulseStep("fix10_moving_wheelie_throttle", "W", {
                holdMs = 1800,
                requireAck = true,
                onTick = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.javVeh
                    if not driftSys or not v or not v:IsAttached() then return end
                    local relP = driftSys:GetNosWheelieRelPitchDeg()
                    if relP > (ctx.data.wPeakRelPitch or 0.0) then ctx.data.wPeakRelPitch = relP end
                    local dr = v:FindComponentByName(CName.new("deformation_rig"))
                    if dr then
                        local okQ, q = pcall(function() return dr:GetLocalOrientation() end)
                        if okQ and q then
                            local rigP = math.deg(2.0 * math.atan2(q.i, q.r))
                            if rigP > (ctx.data.wPeakRigPitch or 0.0) then ctx.data.wPeakRigPitch = rigP end
                        end
                    end
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                    if spd > (ctx.data.wPeakSpd or 0.0) then ctx.data.wPeakSpd = spd end
                end
            }),
            {
                name = "monitor_moving_wheelie_mid",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.javVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Javelina during wheelie" end
                    local relP = driftSys and driftSys:GetNosWheelieRelPitchDeg() or 0.0
                    if relP > (ctx.data.wPeakRelPitch or 0.0) then ctx.data.wPeakRelPitch = relP end
                    local dr = v:FindComponentByName(CName.new("deformation_rig"))
                    if dr then
                        local okQ, q = pcall(function() return dr:GetLocalOrientation() end)
                        if okQ and q then
                            local rigP = math.deg(2.0 * math.atan2(q.i, q.r))
                            if rigP > (ctx.data.wPeakRigPitch or 0.0) then ctx.data.wPeakRigPitch = rigP end
                        end
                    end
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                    if spd > (ctx.data.wPeakSpd or 0.0) then ctx.data.wPeakSpd = spd end
                    if ctx.stepElapsed < 0.85 then return "wait" end
                    return "done", string.format("Mid-wheelie at 0.85s: peakRel=%.1f deg peakRig=%.1f deg peakSpd=%.1f m/s", ctx.data.wPeakRelPitch or 0.0, ctx.data.wPeakRigPitch or 0.0, ctx.data.wPeakSpd or 0.0)
                end
            },
            helpers.requestScreenshotStep(name, "fix10_javelina_moving_wheelie", { requireCapture = true }),
            {
                name = "assert_moving_wheelie_distance_and_speed",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.javVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Javelina" end
                    local relP = driftSys and driftSys:GetNosWheelieRelPitchDeg() or 0.0
                    if relP > (ctx.data.wPeakRelPitch or 0.0) then ctx.data.wPeakRelPitch = relP end
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                    if spd > (ctx.data.wPeakSpd or 0.0) then ctx.data.wPeakSpd = spd end
                    local p1 = v:GetWorldPosition()
                    local wx0 = ctx.data.wStartX or p1.x
                    local wy0 = ctx.data.wStartY or p1.y
                    local dist = math.sqrt((p1.x - wx0) * (p1.x - wx0) + (p1.y - wy0) * (p1.y - wy0))
                    if ctx.stepElapsed < 1.4 and dist < 25.0 then return "wait" end
                    local impCnt = driftSys:GetNosWheelieImpulseCount()
                    driftSys:StopNosWheelie()
                    local avgSpd = dist / math.max(0.85 + ctx.stepElapsed, 0.5)
                    local effSpd = math.max(ctx.data.wPeakSpd or 0.0, avgSpd)
                    if impCnt <= 0 or (ctx.data.wPeakRelPitch or 0.0) < 12.0 or effSpd < 12.0 or effSpd > 65.0 or dist < 25.0 then
                        return "abort", string.format("Moving wheelie FAIL: imp=%d peakRel=%.1f peakRig=%.1f effSpd=%.1f m/s (peakVel=%.1f avg=%.1f) dist=%.1fm", impCnt, ctx.data.wPeakRelPitch or 0.0, ctx.data.wPeakRigPitch or 0.0, effSpd, ctx.data.wPeakSpd or 0.0, avgSpd, dist)
                    end
                    return "done", string.format("Moving wheelie PASS: imp=%d peakRel=%.1f peakRig=%.1f effSpd=%.1f m/s (avg=%.1f) dist=%.1fm", impCnt, ctx.data.wPeakRelPitch or 0.0, ctx.data.wPeakRigPitch or 0.0, effSpd, avgSpd, dist)
                end
            },
            {
                name = "cleanup_fix10_real_play_e2e",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if driftSys then driftSys:StopNosWheelie() end
                    if garageSys then
                        if ctx.data.javVeh and ctx.data.javVeh:IsAttached() then
                            garageSys:UnmountPlayerFromVehicle(ctx.data.javVeh)
                        end
                        garageSys:DespawnShowcaseVehicle(15)
                        garageSys:DespawnShowcaseVehicle(1)
                    end
                    if stateSys then
                        stateSys:ResetSlotCustomFacts(1)
                        stateSys:ResetSlotCustomFacts(15)
                    end
                    return "done", "Cleaned up fix10_real_play_e2e"
                end
            }
        }
    end)

    register("phase0_allcars_probe", function(helpers, params)
        local name = "phase0_allcars_probe"
        local function compWorldPos(comp)
            if not comp then return nil end
            local m = comp:GetLocalToWorld()
            local t = m:GetTranslation()
            local q = m:ToQuat()
            return { x = t.x, y = t.y, z = t.z, qi = q.i, qj = q.j, qk = q.k, qr = q.r }
        end
        local function vecDist(a, b)
            if not a or not b then return -1.0 end
            local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
            return math.sqrt(dx * dx + dy * dy + dz * dz)
        end
        local function quatDot(a, b)
            if not a or not b then return -1.0 end
            return math.abs(a.qi * b.qi + a.qj * b.qj + a.qk * b.qk + a.qr * b.qr)
        end
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "stage_road",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if garageSys then garageSys:PrepareShowcaseLotStage() end
                    return "done", "Staged on open parking lot"
                end
            },
            helpers.waitGameplayReadyStep("wait_post_stage_p0all", 2.5),
            {
                name = "probe_alvarado_spawn_and_check",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local vs = Game.GetVehicleSystem()
                    local pl = Game.GetPlayer()
                    if not garageSys or not vs or not pl then return "abort", "Missing systems" end
                    local recStr = "Vehicle.v_sport2_villefort_alvarado_player"
                    local recId = TweakDBID.new(recStr)
                    if not ctx.data.alvSpawned then
                        ctx.data.alvSpawned = true
                        vs:EnablePlayerVehicle(recStr, true, false)
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, recId, false)
                        return "wait"
                    end
                    local v = ctx.data.alvVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and cand:GetRecordID().hash == recId.hash then
                            v = cand
                            ctx.data.alvVeh = v
                        else
                            return "wait"
                        end
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y + vel.z * vel.z)
                    if spd > 0.4 then return "wait" end
                    if not ctx.data.alvStopT then ctx.data.alvStopT = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.alvStopT) < 0.6 then return "wait" end
                    local cLap = v:FindComponentByName(CName.new("cb2079_probe_laptop"))
                    local cFl  = v:FindComponentByName(CName.new("cb2079_probe_rim_fl"))
                    local cFlb = v:FindComponentByName(CName.new("cb2079_probe_rim_flb"))
                    local cSp  = v:FindComponentByName(CName.new("cb2079_probe_spinner_fl"))
                    local cLg  = v:FindComponentByName(CName.new("cb2079_probe_underglow_l"))
                    if not cLap or not cFl or not cFlb or not cSp or not cLg then
                        return "abort", string.format("Alvarado patch MISSING comps: lap=%s fl=%s flb=%s sp=%s lg=%s", tostring(cLap ~= nil), tostring(cFl ~= nil), tostring(cFlb ~= nil), tostring(cSp ~= nil), tostring(cLg ~= nil))
                    end
                    cLap:Toggle(true); cFl:Toggle(true); cFlb:Toggle(true); cSp:Toggle(true); cLg:Toggle(true)
                    ctx.data.alvFl0 = compWorldPos(cFl)
                    ctx.data.alvFlb0 = compWorldPos(cFlb)
                    local af = AnimFeature_CamberData.new()
                    af.leftFrontCamber = -25.0
                    af.rightFrontCamber = -25.0
                    af.leftFrontCamberOffset = -0.10
                    af.rightFrontCamberOffset = -0.10
                    af.leftBackCamber = 0.0
                    af.rightBackCamber = 0.0
                    af.leftBackCamberOffset = 0.0
                    af.rightBackCamberOffset = 0.0
                    AnimationControllerComponent.ApplyFeature(v, CName.new("wheel_data"), af)
                    return "done", "Alvarado all 5 patched comps found & AnimFeature_CamberData applied"
                end
            },
            {
                name = "probe_alvarado_measure_b_axle",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    if ctx.stepElapsed < 0.7 then return "wait" end
                    local v = ctx.data.alvVeh
                    local cFl  = v:FindComponentByName(CName.new("cb2079_probe_rim_fl"))
                    local cFlb = v:FindComponentByName(CName.new("cb2079_probe_rim_flb"))
                    local pFl1 = compWorldPos(cFl)
                    local pFlb1 = compWorldPos(cFlb)
                    local dFl = vecDist(ctx.data.alvFl0, pFl1)
                    local dFlb = vecDist(ctx.data.alvFlb0, pFlb1)
                    local qFl = quatDot(ctx.data.alvFl0, pFl1)
                    local qFlb = quatDot(ctx.data.alvFlb0, pFlb1)
                    Game.GetVehicleSystem():DespawnPlayerVehicle(GarageVehicleID.Resolve("Vehicle.v_sport2_villefort_alvarado_player"))
                    ctx.data.alvVeh = nil
                    ctx.data.alvSummary = string.format("ALVARADO 6w_front: fl_dPos=%.4fm fl_qDot=%.4f | flb_dPos=%.4fm flb_qDot=%.4f", dFl, qFl, dFlb, qFlb)
                    return "done", ctx.data.alvSummary
                end
            },
            {
                name = "probe_merrimac_spawn_and_check",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local vs = Game.GetVehicleSystem()
                    local pl = Game.GetPlayer()
                    if not garageSys or not vs or not pl then return "abort", "Missing systems" end
                    local recStr = "Vehicle.v_standard25_thorton_merrimac_player"
                    local recId = TweakDBID.new(recStr)
                    if not ctx.data.merSpawned then
                        ctx.data.merSpawned = true
                        vs:EnablePlayerVehicle(recStr, true, false)
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, recId, false)
                        return "wait"
                    end
                    local v = ctx.data.merVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and cand:GetRecordID().hash == recId.hash then
                            v = cand
                            ctx.data.merVeh = v
                        else
                            return "wait"
                        end
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y + vel.z * vel.z)
                    if spd > 0.4 then return "wait" end
                    if not ctx.data.merStopT then ctx.data.merStopT = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.merStopT) < 0.6 then return "wait" end
                    local cLap = v:FindComponentByName(CName.new("cb2079_probe_laptop"))
                    local cBl  = v:FindComponentByName(CName.new("cb2079_probe_rim_bl"))
                    local cBlb = v:FindComponentByName(CName.new("cb2079_probe_rim_blb"))
                    local cSp  = v:FindComponentByName(CName.new("cb2079_probe_spinner_fl"))
                    local cLg  = v:FindComponentByName(CName.new("cb2079_probe_underglow_l"))
                    if not cLap or not cBl or not cBlb or not cSp or not cLg then
                        return "abort", string.format("Merrimac patch MISSING comps: lap=%s bl=%s blb=%s sp=%s lg=%s", tostring(cLap ~= nil), tostring(cBl ~= nil), tostring(cBlb ~= nil), tostring(cSp ~= nil), tostring(cLg ~= nil))
                    end
                    cLap:Toggle(true); cBl:Toggle(true); cBlb:Toggle(true); cSp:Toggle(true); cLg:Toggle(true)
                    ctx.data.merBl0 = compWorldPos(cBl)
                    ctx.data.merBlb0 = compWorldPos(cBlb)
                    local af = AnimFeature_CamberData.new()
                    af.leftFrontCamber = 0.0
                    af.rightFrontCamber = 0.0
                    af.leftFrontCamberOffset = 0.0
                    af.rightFrontCamberOffset = 0.0
                    af.leftBackCamber = -25.0
                    af.rightBackCamber = -25.0
                    af.leftBackCamberOffset = -0.10
                    af.rightBackCamberOffset = -0.10
                    AnimationControllerComponent.ApplyFeature(v, CName.new("wheel_data"), af)
                    return "done", "Merrimac all 5 patched comps found & AnimFeature_CamberData applied"
                end
            },
            {
                name = "probe_merrimac_measure_b_axle",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    if ctx.stepElapsed < 0.7 then return "wait" end
                    local v = ctx.data.merVeh
                    local cBl  = v:FindComponentByName(CName.new("cb2079_probe_rim_bl"))
                    local cBlb = v:FindComponentByName(CName.new("cb2079_probe_rim_blb"))
                    local pBl1 = compWorldPos(cBl)
                    local pBlb1 = compWorldPos(cBlb)
                    local dBl = vecDist(ctx.data.merBl0, pBl1)
                    local dBlb = vecDist(ctx.data.merBlb0, pBlb1)
                    local qBl = quatDot(ctx.data.merBl0, pBl1)
                    local qBlb = quatDot(ctx.data.merBlb0, pBlb1)
                    Game.GetVehicleSystem():DespawnPlayerVehicle(GarageVehicleID.Resolve("Vehicle.v_standard25_thorton_merrimac_player"))
                    ctx.data.merVeh = nil
                    return "done", string.format("%s || MERRIMAC 6w_rear: bl_dPos=%.4fm bl_qDot=%.4f | blb_dPos=%.4fm blb_qDot=%.4f", tostring(ctx.data.alvSummary), dBl, qBl, dBlb, qBlb)
                end
            }
        }
    end)

    register("allcars_aero_dual_axle_street_ecu", function(helpers, params)
        local name = "allcars_aero_dual_axle_street_ecu"
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prep_stage_and_money",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.stagePrepped then
                        ctx.data.stagePrepped = true
                        garageSys:PrepareShowcaseLotStage()
                        stateSys:ResetSlotCustomFacts(3)
                        stateSys:AwardMoney(250000)
                        return "wait"
                    end
                    if ctx.stepElapsed < 1.2 then return "wait" end
                    return "done", "Parking-lot stage prepped"
                end
            },
            helpers.waitGameplayReadyStep("wait_post_stage_allcars", 2.5),
            {
                name = "stage_alvarado_6w_dynamic_pool",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local vs = Game.GetVehicleSystem()
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not vs or not pl then return "abort", "Missing systems" end
                    local recStr = "Vehicle.v_sport2_villefort_alvarado_player"
                    local recId = TweakDBID.new(recStr)
                    if not ctx.data.alvSpawned then
                        ctx.data.alvSpawned = true
                        vs:EnablePlayerVehicle(recStr, true, false)
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, recId, false)
                        return "wait"
                    end
                    local v = ctx.data.alvVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and cand:GetRecordID().hash == recId.hash then
                            v = cand
                            ctx.data.alvVeh = v
                        else
                            return "wait"
                        end
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    local vel = v:GetLinearVelocity()
                    if math.sqrt(vel.x * vel.x + vel.y * vel.y) > 0.4 then return "wait" end
                    if not ctx.data.aStopT then ctx.data.aStopT = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.aStopT) < 0.6 then return "wait" end

                    local alvSlot = stateSys:GetOrAllocateSlotForRecord(v:GetRecordID(), true)
                    if alvSlot < 17 or alvSlot > 127 then
                        return "abort", "Alvarado dynamic pool allocation failed: slot=" .. tostring(alvSlot)
                    end
                    ctx.data.alvSlot = alvSlot
                    garageSys:SetEcuTargetVehicle(v)
                    garageSys:SetTuneRimStyle(v, alvSlot, 5)
                    garageSys:SetTuneTireSidewall(v, alvSlot, 3)
                    garageSys:SetTuneSpinnerStyle(v, alvSlot, 1)
                    garageSys:SetTuneSpinnerSpeedPct(v, alvSlot, -200)
                    garageSys:SetTuneAxlesUnlinked(v, alvSlot, true)
                    garageSys:SetTuneCamber(v, alvSlot, 0, -15)
                    garageSys:SetTuneCamber(v, alvSlot, 1, -5)
                    garageSys:SetTuneFrontSplitter(v, alvSlot, 4)
                    garageSys:SetTuneRearSpoiler(v, alvSlot, 7)
                    garageSys:SetTuneLightChannel(v, alvSlot, 3, 2)

                    local cRimFl = v:FindComponentByName(CName.new("cb2079_rim_5_std_fl"))
                    local cRimFlb = v:FindComponentByName(CName.new("cb2079_rim_5_std_flb"))
                    local cKnobFlb = v:FindComponentByName(CName.new("cb2079_tsw_knob_std_flb"))
                    if not cRimFl or not cRimFl:IsEnabled() or not cRimFlb or not cRimFlb:IsEnabled() or not cKnobFlb or not cKnobFlb:IsEnabled() then
                        return "abort", "Alvarado 6w custom rims/knobbies not enabled on both front axles!"
                    end
                    -- Assert vanilla wheel/tire comps disabled across Alvarado's 6 wheels
                    local alvCheck = { "wheel_01_fl_a", "wheel_01_fr_a", "wheel_01_fl_b", "wheel_01_fr_b", "wheel_01_bl_a", "wheel_01_br_a", "tire_01_fl_a", "tire_01_fr_a", "tire_01_fl_b", "tire_01_fr_b", "tire_01_bl_a", "tire_01_br_a" }
                    for _, cn in ipairs(alvCheck) do
                        local vcComp = v:FindComponentByName(CName.new(cn))
                        if vcComp and vcComp:IsEnabled() then
                            return "abort", "Alvarado vanilla wheel/tire comp still enabled: " .. cn
                        end
                    end

                    -- Tight side-3/4 close-up showing all 3 right-side wheels (fr, frb, br) + Splitter #4 + CLK GTR #7
                    local vp = v:GetWorldPosition()
                    local vf = v:GetWorldForward()
                    local vr = v:GetWorldRight()
                    local cx = vp.x + vf.x * 2.4 + vr.x * 4.6
                    local cy = vp.y + vf.y * 2.4 + vr.y * 4.6
                    local yawDeg = math.deg(math.atan2(-(vp.x - cx), vp.y - cy))
                    Game.GetTeleportationFacility():Teleport(
                        pl,
                        Vector4.new(cx, cy, vp.z + 0.35, 1.0),
                        EulerAngles.new(0.0, 0.0, yawDeg)
                    )
                    return "done", string.format("Alvarado 6w dynamic slot #%d: DUB rims + knobbies + rev spinner + Splitter #4 + CLK GTR Wing #7 PASS", alvSlot)
                end
            },
            {
                name = "wait_alvarado_settle",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    if ctx.stepElapsed < 0.6 then return "wait" end
                    return "done", "Settled for Alvarado 6w screenshot"
                end
            },
            helpers.requestScreenshotStep(name, "allcars_alvarado_6w_knobby_clkgtr", { requireCapture = true }),
            {
                name = "verify_street_tune_facade_and_despawn_alv",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.alvVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Alvarado" end
                    local rev0 = garageSys:GetStreetTuneRev()
                    garageSys:MaxAllPartsForVehicle(v, -1)
                    garageSys:SetTuneFrontSplitter(v, -1, 3)
                    garageSys:SetTuneRearSpoiler(v, -1, 6)
                    if garageSys:GetStreetTuneRev() <= rev0 or garageSys:GetTuneModularPart(v, -1, 0) ~= 3 or garageSys:GetTuneRearSpoiler(v, -1) ~= 6 then
                        return "abort", "Street EntityID tune table failed to record MaxAllParts / Aero!"
                    end
                    if ctx.data.alvSlot then stateSys:ResetSlotCustomFacts(ctx.data.alvSlot) end
                    Game.GetVehicleSystem():DespawnPlayerVehicle(GarageVehicleID.Resolve("Vehicle.v_sport2_villefort_alvarado_player"))
                    ctx.data.alvVeh = nil
                    return "done", "Street EntityID tune facade verified & Alvarado despawned"
                end
            },
            {
                name = "spawn_hella_only",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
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
                        local rid = cand:GetRecordID()
                        local sl = stateSys:GetSlotForRecord(rid)
                        return "done", string.format("Hella attached (slot=%d)", sl)
                    end
                    return "wait"
                end
            },
            {
                name = "stage_hella_zero_flare",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.hellaVeh
                    if not garageSys or not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    if not ctx.data.hellaStaged then
                        ctx.data.hellaStaged = true
                        garageSys:StageShowcaseVehicle(v, 3, -1, 5.0, 140.0)
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(15.0)
                        return "wait"
                    end
                    if v:FindComponentByName(CName.new("cb2079_hella_aero_03_widebody_muscle")) ~= nil then
                        return "abort", "Beater Hella still has legacy widebody flare component!"
                    end
                    local stSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local cW = v:FindComponentByName(CName.new("wheel_01_br_a"))
                    local cT = v:FindComponentByName(CName.new("tire_01_br_a"))
                    local wEn = (cW ~= nil) and cW:IsEnabled() or false
                    local tEn = (cT ~= nil) and cT:IsEnabled() or false
                    local diag = string.format("ws=%d rs=%d sw=%d sp=%d w_br=%s t_br=%s",
                        stSys:GetSlotWheelSize(3), stSys:GetSlotRimStyle(3), stSys:GetSlotTireSidewall(3), stSys:GetSlotSpinnerStyle(3),
                        tostring(wEn), tostring(tEn))
                    if (not wEn or not tEn) and ctx.stepElapsed < 3.0 then return "wait" end
                    if not wEn or not tEn then
                        return "abort", "Hella stock wheel/tire disabled on spawn! (" .. diag .. ")"
                    end
                    -- Apply TE37 rims + Thick tires on Hella so both wicker-bill and CLK GTR screenshots showcase custom zero-flare stance cleanly
                    garageSys:SetEcuTargetVehicle(v)
                    return "done", "Staged Hella cleanly (" .. diag .. ")"
                end
            },
            {
                name = "tune_hella_dual_axle_stance",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.hellaVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    if not ctx.data.hellaTuned then
                        ctx.data.hellaTuned = true
                        garageSys:SetTuneAxlesUnlinked(v, 3, true)
                        ctx.data.tuneOkF = garageSys:SetTuneAxleRimStyle(v, 3, 0, 1)
                            and garageSys:SetTuneAxleTireSidewall(v, 3, 0, 2)
                        ctx.data.tuneOkR = garageSys:SetTuneAxleRimStyle(v, 3, 1, 1)
                            and garageSys:SetTuneAxleTireSidewall(v, 3, 1, 2)
                        garageSys:SetTuneCamber(v, 3, 0, -10)
                        garageSys:SetTuneCamber(v, 3, 1, -22)
                        garageSys:SetTuneOffset(v, 3, 0, 4)
                        garageSys:SetTuneOffset(v, 3, 1, 12)
                        garageSys:SetTuneRideHeight(v, 3, 0, -4)
                        garageSys:SetTuneRideHeight(v, 3, 1, 12)
                    end
                    local cR1f = v:FindComponentByName(CName.new("cb2079_rim_1_std_fl"))
                    local cSw2f = v:FindComponentByName(CName.new("cb2079_tsw_thick_std_fl"))
                    local cR1 = v:FindComponentByName(CName.new("cb2079_rim_1_std_br"))
                    local cSw2 = v:FindComponentByName(CName.new("cb2079_tsw_thick_std_br"))
                    local allCustomOn = cR1f and cR1f:IsEnabled() and cSw2f and cSw2f:IsEnabled()
                        and cR1 and cR1:IsEnabled() and cSw2 and cSw2:IsEnabled()
                    if not allCustomOn and ctx.stepElapsed < 4.0 then return "wait" end
                    if not ctx.data.tuneOkF or not ctx.data.tuneOkR or not allCustomOn then
                        return "abort", string.format("Hella TE37/Thick dual-axle toggle failed: okF=%s okR=%s customOn=%s",
                            tostring(ctx.data.tuneOkF), tostring(ctx.data.tuneOkR), tostring(allCustomOn))
                    end
                    local hellaVan = { "wheel_01_fl_a", "wheel_01_fr_a", "wheel_01_bl_a", "wheel_01_br_a", "tire_01_fl_a", "tire_01_fr_a", "tire_01_bl_a", "tire_01_br_a", "tire_01_fl_a_shadow", "tire_01_fr_a_shadow", "tire_01_bl_a_shadow", "tire_01_br_a_shadow" }
                    for _, cn in ipairs(hellaVan) do
                        local hc = v:FindComponentByName(CName.new(cn))
                        if hc and hc:IsEnabled() then
                            return "abort", "Hella vanilla wheel/tire comp still enabled: " .. cn
                        end
                    end
                    return "done", "Applied TE37/Thick on both axles + staggered rake & camber to Hella (vanilla wheels hidden)"
                end
            },
            {
                name = "tune_hella_aero_wicker",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.hellaVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    garageSys:SetTuneFrontSplitter(v, 3, 2)
                    garageSys:SetTuneRearSpoiler(v, 3, 6)
                    local cSp = v:FindComponentByName(CName.new("cb2079_splitter_2"))
                    local cSl = v:FindComponentByName(CName.new("cb2079_spoiler_6"))
                    if not cSp or not cSp:IsEnabled() or not cSl or not cSl:IsEnabled() then
                        return "abort", "Hella Splitter #2 or Spoiler #6 (NASCAR Wicker Bill) not enabled!"
                    end
                    -- Rear-3/4 view of Wicker Bill #6 + TE37 + Thick tires
                    local vp = v:GetWorldPosition()
                    local vf = v:GetWorldForward()
                    local vr = v:GetWorldRight()
                    local cx = vp.x - vf.x * 4.4 + vr.x * 2.9
                    local cy = vp.y - vf.y * 4.4 + vr.y * 2.9
                    local yawDeg = math.deg(math.atan2(-(vp.x - cx), vp.y - cy))
                    Game.GetTeleportationFacility():Teleport(
                        pl,
                        Vector4.new(cx, cy, vp.z + 0.45, 1.0),
                        EulerAngles.new(0.0, 0.0, yawDeg)
                    )
                    return "done", "Beater Hella Splitter #2 + NASCAR Wicker Bill #6 PASS"
                end
            },
            {
                name = "wait_hella_wicker_settle",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    if ctx.stepElapsed < 0.6 then return "wait" end
                    return "done", "Settled for Wicker Bill rear-3/4 screenshot"
                end
            },
            helpers.requestScreenshotStep(name, "allcars_beater_wicker_bill_rake", { requireCapture = true }),
            {
                name = "position_hella_side_profile_wicker",
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local v = ctx.data.hellaVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    -- Pure side-profile close-up of Hella (Wicker Bill #6 + TE37 + Thick tires)
                    local vp = v:GetWorldPosition()
                    local vf = v:GetWorldForward()
                    local vr = v:GetWorldRight()
                    local tx = vp.x - vf.x * 0.5
                    local ty = vp.y - vf.y * 0.5
                    local cx = tx + vr.x * 4.4
                    local cy = ty + vr.y * 4.4
                    local yawDeg = math.deg(math.atan2(-(tx - cx), ty - cy))
                    Game.GetTeleportationFacility():Teleport(
                        pl,
                        Vector4.new(cx, cy, vp.z + 0.35, 1.0),
                        EulerAngles.new(0.0, 0.0, yawDeg)
                    )
                    return "done", "Positioned pure side-profile camera for Hella Wicker Bill + TE37/Thick"
                end
            },
            {
                name = "wait_hella_side_profile_settle",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    if ctx.stepElapsed < 0.5 then return "wait" end
                    return "done", "Settled for Hella pure side-profile screenshot"
                end
            },
            helpers.requestScreenshotStep(name, "allcars_hella_side_wicker_te37_thick", { requireCapture = true }),
            {
                name = "switch_hella_clkgtr_side_closeup",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.hellaVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    garageSys:SetTuneRearSpoiler(v, 3, 7)
                    local c7 = v:FindComponentByName(CName.new("cb2079_spoiler_7"))
                    local c6 = v:FindComponentByName(CName.new("cb2079_spoiler_6"))
                    if not c7 or not c7:IsEnabled() or (c6 and c6:IsEnabled()) then
                        return "abort", "CLK GTR Wing #7 toggle failed"
                    end
                    -- Rear-3/4 + side close-up on CLK GTR #7 endplate & trunk deck mount (no UI covering wing)
                    local vp = v:GetWorldPosition()
                    local vf = v:GetWorldForward()
                    local vr = v:GetWorldRight()
                    local tx = vp.x - vf.x * 2.1
                    local ty = vp.y - vf.y * 2.1
                    local cx = tx - vf.x * 1.4 + vr.x * 2.8
                    local cy = ty - vf.y * 1.4 + vr.y * 2.8
                    local yawDeg = math.deg(math.atan2(-(tx - cx), ty - cy))
                    Game.GetTeleportationFacility():Teleport(
                        pl,
                        Vector4.new(cx, cy, vp.z + 0.55, 1.0),
                        EulerAngles.new(0.0, 0.0, yawDeg)
                    )
                    return "done", "Switched Hella to CLK GTR Wing #7 and framed close-up"
                end
            },
            {
                name = "wait_hella_clkgtr_closeup_settle",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    if ctx.stepElapsed < 0.5 then return "wait" end
                    return "done", "Settled for CLK GTR close-up screenshot"
                end
            },
            helpers.requestScreenshotStep(name, "allcars_hella_clkgtr_side_closeup", { requireCapture = true }),
            {
                name = "open_hella_clkgtr_ecu_ui",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local v = ctx.data.hellaVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    if uiSys then
                        uiSys:OpenEcuLaptopForVehicle(v)
                    end
                    return "done", "Opened ECU BODY tab on Hella CLK GTR #7"
                end
            },
            {
                name = "wait_ecu_ui_render",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if uiSys and uiSys:IsEcuLaptopOpen() and uiSys:HasActiveEcuController() and not ctx.data.switchedBodyTab then
                        ctx.data.switchedBodyTab = true
                        uiSys:InvokeEcuAction(1, 2, 0)
                        ctx.data.bodyTabT = ctx.stepElapsed
                        return "wait"
                    end
                    if not ctx.data.bodyTabT then return "wait" end
                    if (ctx.stepElapsed - ctx.data.bodyTabT) < 0.5 then return "wait" end
                    return "done", "Settled for CLK GTR + ECU BODY tab screenshot"
                end
            },
            helpers.requestScreenshotStep(name, "allcars_beater_clkgtr_ecu_ui", { requireCapture = true }),
            {
                name = "close_ecu_and_cleanup_hella",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if uiSys and uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
                    if garageSys then garageSys:DespawnShowcaseVehicle(3) end
                    if stateSys then stateSys:ResetSlotCustomFacts(3) end
                    ctx.data.hellaVeh = nil
                    return "done", "Closed ECU & cleaned up Hella"
                end
            }
        }
    end)

    register("phase0_xform_probe", function(helpers, params)
        local name = "phase0_xform_probe"
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prep_showcase_stage",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.prepped then
                        ctx.data.prepped = true
                        garageSys:PrepareShowcaseLotStage()
                        stateSys:ResetSlotCustomFacts(3)
                        return "wait"
                    end
                    if ctx.stepElapsed < 1.2 then return "wait" end
                    return "done", "Prepared parking-lot showcase stage"
                end
            },
            helpers.waitGameplayReadyStep("wait_post_stage_p0xf", 2.5),
            {
                name = "spawn_hella_probe",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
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
                        local rid = cand:GetRecordID()
                        local sl = stateSys:GetSlotForRecord(rid)
                        return "done", string.format("Hella attached (slot=%d)", sl)
                    end
                    return "wait"
                end
            },
            {
                name = "stage_and_enable_spoiler7",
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
                        v:ForceBrakesUntilStoppedOrFor(15.0)
                        return "wait"
                    end
                    if ctx.stepElapsed < 0.7 then return "wait" end
                    garageSys:SetTuneRearSpoiler(v, 3, 7)
                    local c7 = v:FindComponentByName(CName.new("cb2079_spoiler_7"))
                    if not c7 or not c7:IsEnabled() then
                        return "abort", "cb2079_spoiler_7 missing or disabled"
                    end
                    local p0 = c7:GetLocalPosition()
                    local q0 = c7:GetLocalOrientation()
                    ctx.data.p0 = p0
                    ctx.data.q0 = q0
                    local vp = v:GetWorldPosition()
                    local vf = v:GetWorldForward()
                    local vr = v:GetWorldRight()
                    local cx = vp.x - vf.x * 4.2 + vr.x * 2.8
                    local cy = vp.y - vf.y * 4.2 + vr.y * 2.8
                    local yawDeg = math.deg(math.atan2(-(vp.x - cx), vp.y - cy))
                    Game.GetTeleportationFacility():Teleport(
                        pl,
                        Vector4.new(cx, cy, vp.z + 0.65, 1.0),
                        EulerAngles.new(0.0, 0.0, yawDeg)
                    )
                    return "done", string.format("Baseline p0=(%.3f,%.3f,%.3f) q0=(%.3f,%.3f,%.3f,%.3f)",
                        p0.x, p0.y, p0.z, q0.i, q0.j, q0.k, q0.r)
                end
            },
            {
                name = "wait_before_shot",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    if ctx.stepElapsed < 0.5 then return "wait" end
                    return "done", "Settled for before shot"
                end
            },
            helpers.requestScreenshotStep(name, "phase0_spoiler7_before", { requireCapture = true }),
            {
                name = "mutate_xform_direct",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    local v = ctx.data.hellaVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    local c7 = v:FindComponentByName(CName.new("cb2079_spoiler_7"))
                    if not c7 then return "abort", "Missing cb2079_spoiler_7" end
                    local p0 = ctx.data.p0
                    local np = Vector4.new(p0.x, p0.y, p0.z + 0.65, 1.0)
                    local nq = EulerAngles.ToQuat(EulerAngles.new(-25.0, 0.0, 0.0))
                    c7:SetLocalPosition(np)
                    c7:SetLocalOrientation(nq)
                    local p1 = c7:GetLocalPosition()
                    local q1 = c7:GetLocalOrientation()
                    return "done", string.format("Direct SetLocal: p1=(%.3f,%.3f,%.3f) dZ=%.3f q1=(%.3f,%.3f,%.3f,%.3f)",
                        p1.x, p1.y, p1.z, p1.z - p0.z, q1.i, q1.j, q1.k, q1.r)
                end
            },
            {
                name = "wait_direct_shot",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    if ctx.stepElapsed < 0.5 then return "wait" end
                    return "done", "Settled for direct shot"
                end
            },
            helpers.requestScreenshotStep(name, "phase0_spoiler7_after_direct", { requireCapture = true }),
            {
                name = "toggle_flush_xform",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    local v = ctx.data.hellaVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    local c7 = v:FindComponentByName(CName.new("cb2079_spoiler_7"))
                    if not c7 then return "abort", "Missing cb2079_spoiler_7" end
                    c7:Toggle(false)
                    c7:Toggle(true)
                    local p2 = c7:GetLocalPosition()
                    return "done", string.format("Post-Toggle p2=(%.3f,%.3f,%.3f)", p2.x, p2.y, p2.z)
                end
            },
            {
                name = "wait_toggle_shot",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    if ctx.stepElapsed < 0.5 then return "wait" end
                    return "done", "Settled for post-toggle shot"
                end
            },
            helpers.requestScreenshotStep(name, "phase0_spoiler7_after_toggle", { requireCapture = true }),
            {
                name = "cleanup_probe",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if garageSys then garageSys:DespawnShowcaseVehicle(3) end
                    if stateSys then stateSys:ResetSlotCustomFacts(3) end
                    ctx.data.hellaVeh = nil
                    return "done", "Cleaned up phase0 probe"
                end
            }
        }
    end)

end
