-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (ecu_and_appearances)
-- Loaded via loadfile("scenarios/ecu_and_appearances.lua") by scenarios.lua.

return function(register, shared)
    local assertTrue = shared.assertTrue

    register("hood_ecu_laptop_tuning", function(helpers, params)
        local name = "hood_ecu_laptop_tuning"
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "verify_hood_ecu_and_sliders",
                fn = function(_, _)
                    -- 1. Verify TweakXL InteractionChoice records & non-overlapping slots
                    local hoodRec = TweakDB:GetRecord("Interactions.Cb2079OpenEcuHood")
                    local trunkRec = TweakDB:GetRecord("Interactions.Cb2079OpenEcuTrunk")
                    if not hoodRec or not trunkRec then
                        return "abort", "Missing TweakDB ECU interaction record (Cb2079OpenEcuHood / Cb2079OpenEcuTrunk)"
                    end
                    local hoodAction = TweakDB:GetFlat("Interactions.Cb2079OpenEcuHood.action")
                    local trunkAction = TweakDB:GetFlat("Interactions.Cb2079OpenEcuTrunk.action")
                    if hoodAction ~= "Choice2" or trunkAction ~= "Choice3" then
                        return "abort", string.format("Unexpected ECU interaction slots: hood=%s trunk=%s", tostring(hoodAction), tostring(trunkAction))
                    end

                    -- 2. Verify per-slot Handling Tuning sliders (clamping, adjust, reset, ResetSlotCustomFacts wipe)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not stateSys or not garageSys or not uiSys then
                        return "abort", "Missing StateSystem / GarageTuningSystem / GarageUI"
                    end

                    local testSlot = 1
                    stateSys:ResetSlotHandlingSliders(testSlot)
                    if stateSys:GetSlotHandlingSlider(testSlot, 0) ~= 0
                        or stateSys:GetSlotHandlingSlider(testSlot, 1) ~= 0
                        or stateSys:GetSlotHandlingSlider(testSlot, 2) ~= 0 then
                        return "abort", "ResetSlotHandlingSliders failed to zero all 3 sliders"
                    end

                    stateSys:SetSlotHandlingSlider(testSlot, 0, 99)
                    stateSys:SetSlotHandlingSlider(testSlot, 1, -99)
                    stateSys:SetSlotHandlingSlider(testSlot, 2, -99)
                    local clampedHi = stateSys:GetSlotHandlingSlider(testSlot, 0)
                    local nosNoop = stateSys:GetSlotHandlingSlider(testSlot, 1)
                    local clampedLo = stateSys:GetSlotHandlingSlider(testSlot, 2)
                    if clampedHi ~= 5 or nosNoop ~= 0 or clampedLo ~= -5 then
                        return "abort", string.format("Slider clamping failed: hi=%d nosNoop=%d lo=%d", clampedHi, nosNoop, clampedLo)
                    end

                    local adjVal = stateSys:AdjustSlotHandlingSlider(testSlot, 2, 3)
                    if adjVal ~= -2 or stateSys:GetSlotHandlingSlider(testSlot, 2) ~= -2 then
                        return "abort", "AdjustSlotHandlingSlider(2, +3 from -5) failed: " .. tostring(adjVal)
                    end

                    stateSys:ResetSlotCustomFacts(testSlot)
                    if stateSys:GetSlotHandlingSlider(testSlot, 0) ~= 0
                        or stateSys:GetSlotHandlingSlider(testSlot, 1) ~= 0
                        or stateSys:GetSlotHandlingSlider(testSlot, 2) ~= 0 then
                        return "abort", "ResetSlotCustomFacts failed to zero handling sliders"
                    end

                    -- 3. Verify GarageTuningSystem target-vehicle binding & GarageUI PopupsManager host health
                    garageSys:ClearEcuTargetVehicle()
                    if garageSys:HasEcuTargetVehicle() then
                        return "abort", "ClearEcuTargetVehicle did not clear target vehicle"
                    end
                    if not uiSys:HasPopupsManager() then
                        return "abort", "PopupsManager hook did not register with Edgerunners2079GarageUI"
                    end
                    if uiSys:IsEcuLaptopOpen() then
                        uiSys:CloseEcuLaptop()
                    end
                    if uiSys:IsEcuLaptopOpen() then
                        return "abort", "CloseEcuLaptop did not reset IsEcuLaptopOpen"
                    end

                    -- 3b. Verify custom MaiMai widebody & spinner presets (0..5) wired to Edgerunners2079_CarMods.archive
                    if garageSys:GetBodykitMaxIndex(1) ~= 5 or garageSys:GetBodykitDisplayName(1, 2) ~= "TOUGE WIDEBODY TE37" or garageSys:GetBodykitDisplayName(1, 5) ~= "DUB SPINNER" then
                        return "abort", "MaiMai custom bodykit mapping invalid: max=" .. tostring(garageSys:GetBodykitMaxIndex(1)) .. " name2=" .. tostring(garageSys:GetBodykitDisplayName(1, 2)) .. " name5=" .. tostring(garageSys:GetBodykitDisplayName(1, 5))
                    end
                    garageSys:SetSlotBodykitPreset(1, 5)
                    if stateSys:GetSlotBodykit(1) ~= 5 then
                        return "abort", "SetSlotBodykitPreset(1, 5) did not persist custom MaiMai kit #5"
                    end

                    -- 3c. Verify Ride-Height Stance TweakDB flats (Slammed -55mm / Lifted +110mm) & auto-paired camber
                    local slamOff = TweakDB:GetFlat("Cb2079.WheelSetup_FrontSharp_Slammed.wheelsVerticalOffset") or 0
                    local liftOff = TweakDB:GetFlat("Cb2079.WheelSetup_FrontSharp_Lifted.wheelsVerticalOffset") or 0
                    local slamDroop = TweakDB:GetFlat("Cb2079.WheelSetup_FrontSharp_Slammed.visualSuspensionDroop") or 0
                    local liftDroop = TweakDB:GetFlat("Cb2079.WheelSetup_FrontSharp_Lifted.visualSuspensionDroop") or 0
                    if math.abs(slamOff - (-0.055)) > 0.002 or math.abs(liftOff - 0.11) > 0.002 or math.abs(slamDroop - 0.10) > 0.002 or math.abs(liftDroop - 0.16) > 0.002 then
                        return "abort", string.format("Stance TweakDB flats mismatch: slam=%.3f/%.3f lift=%.3f/%.3f", slamOff, slamDroop, liftOff, liftDroop)
                    end
                    if not TweakDB:GetRecord("Vehicle.cb2079_maimai_t0_slammed") or not TweakDB:GetRecord("Vehicle.cb2079_galena_t0_lifted") then
                        return "abort", "Missing slammed/lifted beater TweakDB records"
                    end
                    if not garageSys:SetSlotStancePreset(1, 1) or stateSys:GetSlotStance(1) ~= 1 or stateSys:GetSlotRideHeightMm5(1) ~= -6 then
                        return "abort", string.format("Slammed stance ride-height sync failed: stance=%d rh=%d", stateSys:GetSlotStance(1), stateSys:GetSlotRideHeightMm5(1))
                    end
                    if not garageSys:SetSlotStancePreset(1, 2) or stateSys:GetSlotStance(1) ~= 2 or stateSys:GetSlotRideHeightMm5(1) ~= 11 then
                        return "abort", string.format("Lifted stance ride-height sync failed: stance=%d rh=%d", stateSys:GetSlotStance(1), stateSys:GetSlotRideHeightMm5(1))
                    end
                    if not garageSys:SetSlotStancePreset(1, 0) or stateSys:GetSlotStance(1) ~= 0 or stateSys:GetSlotCamber(1) ~= 0 then
                        return "abort", string.format("Stock stance reset failed: stance=%d camber=%d", stateSys:GetSlotStance(1), stateSys:GetSlotCamber(1))
                    end
                    stateSys:ResetSlotCustomFacts(1)

                    return "done", "TweakXL Choice2/Choice3 OK; sliders clamp/adjust/wipe OK; MaiMai custom kits 1..5 OK; Slammed/Lifted stance + auto-camber OK; GarageTuning & PopupsManager OK"
                end
            },
            {
                name = "prepare_daylight_stage_for_ecu",
                fn = function(_, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not garageSys or not garageSys:PrepareShowcaseLotStage() then
                        return "abort", "PrepareShowcaseLotStage() failed for hood_ecu_laptop_tuning"
                    end
                    return "done", "daylight parking-lot stage prepared"
                end
            },
            helpers.waitGameplayReadyStep("wait_ecu_stage_settle", 2.5),
            {
                name = "spawn_stock_maimai_for_ecu",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    if not ctx.data.ecuMaiMaiSpawned then
                        ctx.data.ecuMaiMaiSpawned = true
                        stateSys:ResetSlotCustomFacts(1)
                        if not garageSys:SpawnBeaterForShowcase(1) then
                            return "abort", "SpawnBeaterForShowcase(1) failed for ECU flow"
                        end
                        return "wait"
                    end
                    local v = garageSys:GetLastAttachedVehicle()
                    if v and stateSys:GetSlotForRecord(v:GetRecordID()) == 1 then
                        ctx.data.ecuVeh = v
                        -- Stage rear-facing closely (~1.9m) so V faces the engine bay (hood_a) directly and renders the live world interaction prompt
                        if not garageSys:StageShowcaseVehicle(v, 1, 0, 1.9, 0.0) then
                            return "abort", "StageShowcaseVehicle(kit=0, rear-facing close) failed"
                        end
                        v:ForceBrakesUntilStoppedOrFor(10.0)
                        return "done", "stock MaiMai (kit=0) staged rear-facing at 1.9m (live prompt range)"
                    end
                    return "wait"
                end
            },
            helpers.waitDelayStep("wait_stock_maimai_stream", 1.2),
            {
                name = "verify_same_frame_double_open_race_closed_hood",
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local player = Game.GetPlayer()
                    local v = ctx.data.ecuVeh
                    if not stateSys or not garageSys or not uiSys or not player or not v then
                        return "abort", "Missing systems, player, or ecuVeh"
                    end
                    if stateSys:IsHoodRequiredForEcu() then
                        return "abort", "Expected cb2079_ecu_require_hood to default OFF (false)!"
                    end
                    local vc = v:GetVehicleComponent()
                    if not vc then
                        return "abort", "Missing VehicleComponent"
                    end
                    local nearClosed = garageSys:FindNearestOpenHoodPlayerVehicle(player, 4.0)
                    if not nearClosed then
                        return "abort", "Default requireHood=OFF: FindNearestOpenHoodPlayerVehicle returned nil on closed-hood car!"
                    end
                    local closedAct = vc:Cb2079FindRealHoodEcuAction()
                    if not closedAct then
                        return "abort", "Default requireHood=OFF: GetHoodActions did not return Cb2079OpenEcuLaptopAction on closed hood!"
                    end
                    if closedAct:Cb2079GetChoiceCaption() ~= "Open ECU Laptop" then
                        return "abort", "Closed-hood action caption mismatch: " .. tostring(closedAct:Cb2079GetChoiceCaption())
                    end
                    -- Same-frame double-call race: call OpenEcuLaptopForVehicle twice back-to-back before OnInitialize runs
                    local ok1 = uiSys:OpenEcuLaptopForVehicle(v)
                    local ok2 = uiSys:OpenEcuLaptopForVehicle(v)
                    if not ok1 or not ok2 then
                        return "abort", string.format("Same-frame double-call race failed: ok1=%s ok2=%s", tostring(ok1), tostring(ok2))
                    end
                    return "done", "same-frame double-call OpenEcuLaptopForVehicle(v) x2 returned true/true (zero token cancel)"
                end
            },
            helpers.waitDelayStep("wait_double_call_ecu_modal", 0.5),
            {
                name = "verify_double_call_modal_mounted",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not uiSys or not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() or not uiSys:IsEcuRootVisible() then
                        return "abort", "ECU modal failed to mount cleanly after same-frame double-call race!"
                    end
                    return "done", "ECU modal mounted cleanly after same-frame double-call race"
                end
            },
            helpers.requestKeyPulseStep("phys_esc_after_double_call", "ESC"),
            helpers.waitDelayStep("wait_esc_after_double_call", 0.45),
            {
                name = "verify_closed_after_double_call_esc",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not uiSys or uiSys:IsEcuLaptopOpen() or uiSys:HasActiveEcuController() then
                        return "abort", "Physical ESC did not close ECU modal after double-call race!"
                    end
                    return "done", "physical ESC closed ECU modal cleanly"
                end
            },
            -- Physical [R] key press with hood CLOSED (fires BOTH OnAction(Reload) AND Choice2 on same keypress!)
            helpers.requestKeyPulseStep("phys_r_closed_hood", "R"),
            helpers.waitDelayStep("wait_phys_r_closed_hood_modal", 0.6),
            {
                name = "verify_phys_r_closed_hood_modal_mounted",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not uiSys or not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() or not uiSys:IsEcuRootVisible() then
                        return "abort", "Physical [R] press with closed hood did not mount ECU modal cleanly!"
                    end
                    return "done", "physical [R] press (closed hood) mounted ECU modal cleanly with 0 crash"
                end
            },
            helpers.requestKeyPulseStep("phys_esc_closed_hood", "ESC"),
            helpers.waitDelayStep("wait_phys_esc_closed_hood", 0.45),
            {
                name = "verify_phys_esc_closed_hood_and_dispatch_real_open_hood",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local v = ctx.data.ecuVeh
                    if not uiSys or not v or not v:IsAttached() then
                        return "abort", "Stock MaiMai or GarageUI missing after physical R/ESC closed-hood check"
                    end
                    if uiSys:IsEcuLaptopOpen() or uiSys:HasActiveEcuController() then
                        return "abort", "Physical [ESC] did not close closed-hood ECU modal!"
                    end
                    local vc = v:GetVehicleComponent()
                    if not vc then
                        return "abort", "Missing VehicleComponent on stock MaiMai"
                    end
                    if not vc:Cb2079HasEcuLaptopComponent() then
                        return "abort", "Stock MaiMai (cb2079_maimai_stock.app) missing cb2079_ecu_laptop component!"
                    end
                    if vc:Cb2079IsEcuLaptopEnabled() then
                        return "abort", "cb2079_ecu_laptop must start disabled before opening hood!"
                    end
                    if not vc:Cb2079DispatchRealHoodEvent(true) then
                        return "abort", "Cb2079DispatchRealHoodEvent(true) failed"
                    end
                    return "done", "physical [ESC] closed modal cleanly; dispatched real VehicleOpenHood event"
                end
            },
            helpers.waitDelayStep("wait_real_hood_open_no_auto_takeover", 0.85),
            {
                name = "verify_hood_open_3d_laptop_and_zero_auto_open",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local v = ctx.data.ecuVeh
                    if not v or not uiSys then
                        return "abort", "Missing vehicle or GarageUI"
                    end
                    local vc = v:GetVehicleComponent()
                    if not vc then
                        return "abort", "Missing VehicleComponent"
                    end
                    local doorState = vc:Cb2079GetHoodDoorStateInt()
                    local laptopOn = vc:Cb2079IsEcuLaptopEnabled()
                    local modalOpen = uiSys:IsEcuLaptopOpen()
                    if doorState ~= 1 then
                        return "abort", "Expected hood doorState == 1 (Open), got " .. tostring(doorState)
                    end
                    if not laptopOn then
                        return "abort", "Real VehicleOpenHood did not toggle cb2079_ecu_laptop visible on stock MaiMai!"
                    end
                    if modalOpen then
                        return "abort", "Unexpected auto-open takeover! Modal must wait for explicit [R] Open ECU Laptop"
                    end
                    return "done", "hood=Open, 3D cb2079_ecu_laptop=visible, autoOpen=false (zero race)"
                end
            },
            helpers.requestScreenshotStep(name, "hood_ecu_stock_maimai_open", { requireCapture = true }),
            {
                name = "verify_onfoot_ecu_hint_and_anywhere_tracking",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local hudSys = helpers.getSystem("Edgerunners2079HudSystem")
                    local player = Game.GetPlayer()
                    local v = ctx.data.ecuVeh
                    if not garageSys or not hudSys or not player or not v then
                        return "abort", "Missing systems, player, or ecuVeh"
                    end
                    local nearV = garageSys:FindNearestOpenHoodPlayerVehicle(player, 4.0)
                    if not nearV then
                        return "abort", "FindNearestOpenHoodPlayerVehicle(player, 4.0) returned nil while standing near open-hood MaiMai!"
                    end
                    if not hudSys:GetEcuHintVisible() then
                        return "abort", "Expected on-foot HUD hint '[R] OPEN ECU TERMINAL' visible near open-hood car!"
                    end
                    return "done", "anywhere-near-car tracking OK & HUD hint='" .. tostring(hudSys:GetEcuHintText()) .. "'"
                end
            },
            {
                name = "query_real_hood_actions_before_phys_r",
                fn = function(ctx, _)
                    local v = ctx.data.ecuVeh
                    if not v then
                        return "abort", "Missing stock MaiMai"
                    end
                    local vc = v:GetVehicleComponent()
                    if not vc then
                        return "abort", "Missing VehicleComponent"
                    end
                    local ecuAct = vc:Cb2079FindRealHoodEcuAction()
                    if not ecuAct then
                        return "abort", "VehicleComponentPS.GetHoodActions did not return Cb2079OpenEcuLaptopAction!"
                    end
                    local caption = ecuAct:Cb2079GetChoiceCaption()
                    local twkName = ecuAct:Cb2079GetChoiceTweakName()
                    if caption ~= "Open ECU Laptop" then
                        return "abort", "Unexpected hood action caption: expected 'Open ECU Laptop', got '" .. tostring(caption) .. "'"
                    end
                    if twkName ~= "Cb2079OpenEcuHood" and twkName ~= "Interactions.Cb2079OpenEcuHood" then
                        return "abort", "Unexpected hood action tweakDBName: " .. tostring(twkName)
                    end
                    return "done", "real GetHoodActions -> caption='Open ECU Laptop' (Choice2); ready for physical [R]"
                end
            },
            helpers.requestKeyPulseStep("phys_r_open_hood", "R"),
            helpers.waitDelayStep("wait_ecu_modal_mount", 0.6),
            {
                name = "verify_rendered_ecu_modal_state",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not uiSys or not garageSys then
                        return "abort", "Missing GarageUI or GarageTuningSystem"
                    end
                    local isOpen = uiSys:IsEcuLaptopOpen()
                    local hasCtrl = uiSys:HasActiveEcuController()
                    local rootVis = uiSys:IsEcuRootVisible()
                    local rootOp = uiSys:GetEcuRootOpacity()
                    local children = uiSys:GetEcuChildCount()
                    local panelW = uiSys:GetEcuPanelWidth()
                    local hasTarget = garageSys:HasEcuTargetVehicle()
                    if not isOpen or not hasCtrl or not rootVis or rootOp < 0.95 or children <= 0 or not hasTarget or panelW <= 0 or panelW > 960.0 then
                        return "abort", string.format(
                            "ECU modal render check failed: open=%s ctrl=%s vis=%s opacity=%.2f children=%d panelW=%.1f targetVeh=%s",
                            tostring(isOpen), tostring(hasCtrl), tostring(rootVis), rootOp, children, panelW, tostring(hasTarget)
                        )
                    end
                    return "done", string.format("Compact ECU modal live: vis=true opacity=%.2f children=%d panelW=%.1f targetVeh=true", rootOp, children, panelW)
                end
            },
            helpers.requestScreenshotStep(name, "hood_ecu_modal_open", { requireCapture = true }),
            {
                name = "exercise_ecu_presets_popups_and_swatches",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not uiSys or not stateSys then
                        return "abort", "Missing GarageUI or StateSystem"
                    end
                    -- 1. Verify deprecated sliderId=1 (Nitrous Balance) is a strict no-op returning 0
                    if stateSys:AdjustSlotHandlingSlider(1, 1, 3) ~= 0 or stateSys:GetSlotHandlingSlider(1, 1) ~= 0 then
                        return "abort", "sliderId=1 must be a no-op returning 0!"
                    end
                    -- 1b. Verify neither preset is highlighted at default (0 / 0)
                    if uiSys:GetEcuHighlightedPreset() ~= 0 then
                        return "abort", string.format("Default (0/0) must highlight neither preset (got %d)!", uiSys:GetEcuHighlightedPreset())
                    end
                    -- 2. Verify Drive Mode presets visibly move handling sliders & update highlight truthfully:
                    --    CARBON DRIFT -> Drift +3, Aero -1 (hl=1); APEX GRIP -> Drift -3, Aero +2 (hl=2)
                    if not uiSys:InvokeEcuAction(3, 1, 0) or stateSys:GetSlotHandlingSlider(1, 0) ~= 3 or stateSys:GetSlotHandlingSlider(1, 2) ~= -1 or uiSys:GetEcuHighlightedPreset() ~= 1 then
                        return "abort", string.format("CARBON DRIFT preset failed: drift=%d aero=%d hl=%d", stateSys:GetSlotHandlingSlider(1, 0), stateSys:GetSlotHandlingSlider(1, 2), uiSys:GetEcuHighlightedPreset())
                    end
                    if not uiSys:InvokeEcuAction(3, 2, 0) or stateSys:GetSlotHandlingSlider(1, 0) ~= -3 or stateSys:GetSlotHandlingSlider(1, 2) ~= 2 or uiSys:GetEcuHighlightedPreset() ~= 2 then
                        return "abort", string.format("APEX GRIP preset failed: drift=%d aero=%d hl=%d", stateSys:GetSlotHandlingSlider(1, 0), stateSys:GetSlotHandlingSlider(1, 2), uiSys:GetEcuHighlightedPreset())
                    end
                    -- 3. Switch to Tab 2 (Live Visuals) and open Paint 3x3 RGB Swatch Grid Popup (popup=1)
                    if not uiSys:InvokeEcuAction(1, 2, 0) or uiSys:GetEcuActiveTab() ~= 2 then
                        return "abort", "ECU tab switch to Tab 2 (Live Visuals) failed"
                    end
                    if not uiSys:InvokeEcuAction(14, 1, 0) or uiSys:GetEcuOpenPopup() ~= 1 then
                        return "abort", "ECU Paint RGB swatch popup (14, 1, 0) did not open!"
                    end
                    -- Apply CrystalCoat Paint #3 directly from swatch grid (stays open for live auditioning)
                    if not uiSys:InvokeEcuAction(7, 1, 3) or stateSys:GetSlotPaint(1) ~= 3 then
                        return "abort", "ECU Paint #3 swatch click failed"
                    end
                    return "done", "sliderId1=0, DRIFT(+3/-1), GRIP(-3/+2), Paint RGB popup=1 open & Paint #3 applied"
                end
            },
            helpers.requestScreenshotStep(name, "hood_ecu_paint_swatch_grid", { requireCapture = true }),
            {
                name = "exercise_ecu_popup_camber_lights_and_kit_swap",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not uiSys or not stateSys then
                        return "abort", "Missing GarageUI or StateSystem"
                    end
                    -- Direct Camber set (actionType=15, level=2) -> closes popup to 0
                    if not uiSys:InvokeEcuAction(15, 1, 2) or stateSys:GetSlotCamber(1) ~= 2 or uiSys:GetEcuOpenPopup() ~= 0 then
                        return "abort", "ECU direct SetCamber(2) failed"
                    end
                    -- Direct Underglow channel set (actionType=18, ch=3, preset=2 Hot Magenta)
                    if not uiSys:InvokeEcuAction(18, 3, 2) or stateSys:GetSlotLightChannel(1, 3) ~= 2 then
                        return "abort", "ECU direct SetLightCh(3, 2) failed"
                    end
                    -- Direct Bodykit set (actionType=17, kit=1 STREET DUCKTAIL) while hood is open
                    if not uiSys:InvokeEcuAction(17, 1, 1) or stateSys:GetSlotBodykit(1) ~= 1 then
                        return "abort", "ECU direct SetBodykit(1) failed"
                    end
                    local toast = uiSys:GetEcuLastToast()
                    if not toast or toast == "" then
                        return "abort", "Expected non-empty ECU toast after UI mutations"
                    end
                    return "done", "camber=2 underglow=2 kit=1 toast='" .. tostring(toast) .. "'"
                end
            },
            helpers.waitDelayStep("wait_post_kit_swap_ecu_resync", 0.6),
            {
                name = "verify_3d_laptop_enable_strict_hood_and_close_hood",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.ecuVeh
                    if not v or not v:IsAttached() or not uiSys or not stateSys then
                        return "abort", "Vehicle or systems missing after kit swap"
                    end
                    local vc = v:GetVehicleComponent()
                    if not vc or not vc:Cb2079IsEcuLaptopEnabled() then
                        return "abort", "3D cb2079_ecu_laptop vanished after bodykit swap while hood was open!"
                    end
                    -- Switch back to Tab 0 and toggle cb2079_ecu_require_hood = ON via ECU actionType=32
                    uiSys:InvokeEcuAction(1, 0, 0)
                    if not uiSys:InvokeEcuAction(32, 0, 0) or not stateSys:IsHoodRequiredForEcu() then
                        return "abort", "ECU Tab 0 actionType=32 failed to enable cb2079_ecu_require_hood!"
                    end
                    if not vc:Cb2079DispatchRealHoodEvent(false) then
                        stateSys:SetHoodRequiredForEcu(false)
                        return "abort", "Cb2079DispatchRealHoodEvent(false) failed"
                    end
                    return "done", "3D laptop survived kit swap; enabled strict requireHood=1; dispatched real VehicleCloseHood"
                end
            },
            helpers.waitDelayStep("wait_real_hood_close", 0.5),
            {
                name = "verify_strict_close_blocks_closed_hood_and_reopen_zero_stuck_token",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local player = Game.GetPlayer()
                    local v = ctx.data.ecuVeh
                    if not v or not uiSys or not garageSys or not stateSys or not player then
                        if stateSys then stateSys:SetHoodRequiredForEcu(false) end
                        return "abort", "Missing vehicle, player, or systems"
                    end
                    local vc = v:GetVehicleComponent()
                    if not vc then
                        stateSys:SetHoodRequiredForEcu(false)
                        return "abort", "Missing VehicleComponent"
                    end
                    if uiSys:IsEcuLaptopOpen() or uiSys:HasActiveEcuController() or vc:Cb2079IsEcuLaptopEnabled() then
                        stateSys:SetHoodRequiredForEcu(false)
                        return "abort", string.format("Strict hood close did not clean up modal/3D laptop: open=%s ctrl=%s prop=%s",
                            tostring(uiSys:IsEcuLaptopOpen()), tostring(uiSys:HasActiveEcuController()), tostring(vc:Cb2079IsEcuLaptopEnabled()))
                    end
                    -- With requireHood=1 and hood closed, both FindNearestOpenHoodPlayerVehicle and GetHoodActions must block
                    if garageSys:FindNearestOpenHoodPlayerVehicle(player, 4.0) ~= nil then
                        stateSys:SetHoodRequiredForEcu(false)
                        return "abort", "Strict requireHood=1 must return nil from FindNearestOpenHoodPlayerVehicle on closed hood!"
                    end
                    if vc:Cb2079FindRealHoodEcuAction() ~= nil then
                        stateSys:SetHoodRequiredForEcu(false)
                        return "abort", "Strict requireHood=1 must return nil from GetHoodActions on closed hood!"
                    end
                    -- Re-open hood to prove zero stuck-token latch regression
                    vc:Cb2079DispatchRealHoodEvent(true)
                    return "done", "strict requireHood=1 auto-closed modal & blocked closed hood; re-opening hood for re-trigger check"
                end
            },
            helpers.waitDelayStep("wait_reopen_hood", 0.5),
            helpers.requestKeyPulseStep("phys_r_reopen_hood", "R"),
            helpers.waitDelayStep("wait_reopen_modal", 0.6),
            {
                name = "verify_reopen_and_restore_require_hood",
                fn = function(_, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not uiSys or not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() then
                        if stateSys then stateSys:SetHoodRequiredForEcu(false) end
                        return "abort", "Physical [R] reopen ECU modal failed (stuck token latch regression!)"
                    end
                    -- Restore cb2079_ecu_require_hood = OFF (0) via Tab 0 actionType=32
                    uiSys:InvokeEcuAction(32, 0, 0)
                    if stateSys and stateSys:IsHoodRequiredForEcu() then
                        stateSys:SetHoodRequiredForEcu(false)
                        return "abort", "ECU actionType=32 failed to restore cb2079_ecu_require_hood = OFF!"
                    end
                    return "done", "physical [R] reopen verified (zero stuck-token latch); restored requireHood=OFF"
                end
            },
            helpers.requestKeyPulseStep("phys_esc_final_close", "ESC"),
            helpers.waitDelayStep("wait_phys_esc_final_close", 0.45),
            {
                name = "verify_final_esc_close_and_cleanup_ecu",
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.ecuVeh
                    if not uiSys or uiSys:IsEcuLaptopOpen() or uiSys:HasActiveEcuController() then
                        if uiSys then uiSys:CloseEcuLaptop() end
                        return "abort", "Final physical [ESC] did not close reopened ECU modal!"
                    end
                    if v and v:IsAttached() then
                        local vc = v:GetVehicleComponent()
                        if vc then vc:Cb2079DispatchRealHoodEvent(false) end
                    end
                    if stateSys then stateSys:ResetSlotCustomFacts(1) end
                    return "done", "final physical [ESC] closed ECU cleanly & dispatched VehicleCloseHood"
                end
            },
            helpers.waitDelayStep("wait_ecu_close_before_despawn", 0.4),
            {
                name = "despawn_ecu_maimai_after_close",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if garageSys then garageSys:DespawnShowcaseVehicle(1) end
                    ctx.data.ecuVeh = nil
                    return "done", "despawned MaiMai cleanly after VehicleCloseHood settled"
                end
            }
        }
    end)

    register("car_mods_16_appearances_ecu_prop", function(helpers, params)
        local name = "car_mods_16_appearances_ecu_prop"
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "verify_16_custom_appearances_and_persistence",
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if not stateSys or not garageSys then
                        return "abort", "Missing StateSystem or GarageTuningSystem"
                    end

                    -- Verify GetBodykitMaxIndex(0..4) == 5 and trophy slot 5 == 3
                    for slot = 0, 4 do
                        local maxIdx = garageSys:GetBodykitMaxIndex(slot)
                        if maxIdx ~= 5 then
                            return "abort", string.format("Expected GetBodykitMaxIndex(%d) == 5, got %d", slot, maxIdx)
                        end
                    end
                    if garageSys:GetBodykitMaxIndex(5) ~= 3 then
                        return "abort", "Expected GetBodykitMaxIndex(5) == 3, got " .. tostring(garageSys:GetBodykitMaxIndex(5))
                    end

                    local expectedNames = {
                        [1] = { "STREET DUCKTAIL", "TOUGE WIDEBODY TE37", "TUNER GT 10-SPOKE", "CYBER TURBOFAN", "DUB SPINNER" },
                        [2] = { "RALLY GROUP-B FLARES", "TARMAC GT WING", "STREET MESH SPEC", "CYBER TURBOFAN", "CYBER SPINNER" },
                        [3] = { "INTERCEPTOR LOUVERS", "MUSCLE WIDEBODY", "PURSUIT GT WING", "CYBER TURBOFAN", "DUB SPINNER" },
                        [4] = { "ROCKET DUCKTAIL", "TOUGE TE37 WIDEBODY", "DRIFT TUNER GT", "CYBER TURBOFAN", "CYBER SPINNER" }
                    }

                    for slot = 1, 4 do
                        for kitIdx = 1, 5 do
                            local actual = garageSys:GetBodykitDisplayName(slot, kitIdx)
                            local want = expectedNames[slot][kitIdx]
                            if actual ~= want then
                                return "abort", string.format("Slot %d kit %d display mismatch: expected '%s' got '%s'", slot, kitIdx, want, tostring(actual))
                            end
                        end
                        garageSys:SetSlotBodykitPreset(slot, 5)
                        if stateSys:GetSlotBodykit(slot) ~= 5 then
                            return "abort", string.format("SetSlotBodykitPreset(%d, 5) did not persist", slot)
                        end
                        stateSys:ResetSlotCustomFacts(slot)
                        if stateSys:GetSlotBodykit(slot) ~= 0 then
                            return "abort", string.format("ResetSlotCustomFacts(%d) did not reset bodykit fact", slot)
                        end
                    end

                    return "done", "20 custom beater appearances (slots 0..4) + persistence verified"
                end
            },
            {
                name = "prepare_stage_for_ecu_prop",
                fn = function(_, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if garageSys then
                        garageSys:PrepareShowcaseLotStage()
                    end
                    return "done", "parking-lot stage prepared for live ECU prop test"
                end
            },
            helpers.waitGameplayReadyStep("wait_ecu_prop_stage_settle", 2.5),
            {
                name = "spawn_live_maimai_for_stock_and_custom_ecu_prop",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then
                        return "abort", "Missing GarageTuningSystem or StateSystem"
                    end
                    if not ctx.data.propTestSpawned then
                        ctx.data.propTestSpawned = true
                        stateSys:ResetSlotCustomFacts(1)
                        if not garageSys:SpawnBeaterForShowcase(1) then
                            return "abort", "SpawnBeaterForShowcase(1) failed for live ECU prop test"
                        end
                        return "wait"
                    end
                    local v = garageSys:GetLastAttachedVehicle()
                    if v and stateSys:GetSlotForRecord(v:GetRecordID()) == 1 then
                        ctx.data.propVeh = v
                        garageSys:StageShowcaseVehicle(v, 1, 0, 3.2, 0.0)
                        v:ForceBrakesUntilStoppedOrFor(10.0)
                        return "done", "live MaiMai (stock kit=0) staged rear-facing"
                    end
                    return "wait"
                end
            },
            helpers.waitDelayStep("wait_prop_stock_stream", 1.2),
            {
                name = "open_hood_stock_kit0",
                fn = function(ctx, _)
                    local v = ctx.data.propVeh
                    local vc = v and v:GetVehicleComponent() or nil
                    if not vc or not vc:Cb2079HasEcuLaptopComponent() then
                        return "abort", "Stock MaiMai missing cb2079_ecu_laptop component"
                    end
                    vc:Cb2079DispatchRealHoodEvent(true)
                    return "done", "dispatched real VehicleOpenHood on stock kit=0"
                end
            },
            helpers.waitDelayStep("wait_prop_stock_open", 0.6),
            {
                name = "verify_stock_open_and_close_then_swap_kit2",
                timeoutSec = 4.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.propVeh
                    local vc = v and v:GetVehicleComponent() or nil
                    if not vc then
                        return "abort", "Missing VehicleComponent on stock kit=0"
                    end
                    if not vc:Cb2079IsEcuLaptopEnabled() then
                        if ctx.stepElapsed < 3.0 then
                            if ctx.stepElapsed > 1.0 and not ctx.data.propStockRetried then
                                ctx.data.propStockRetried = true
                                vc:Cb2079DispatchRealHoodEvent(true)
                            end
                            return "wait"
                        end
                        return "abort", string.format(
                            "Real VehicleOpenHood did not enable cb2079_ecu_laptop on stock kit=0 (att=%s isPlayer=%s hoodState=%d hasComp=%s)",
                            tostring(v:IsAttached()), tostring(v:IsPlayerVehicle()), vc:Cb2079GetHoodDoorStateInt(), tostring(vc:Cb2079HasEcuLaptopComponent())
                        )
                    end
                    vc:Cb2079DispatchRealHoodEvent(false)
                    garageSys:ApplyBodykitToVehicle(v, 1, 2)
                    return "done", "stock kit=0 ECU prop verified; closed hood & swapping to custom kit=2"
                end
            },
            helpers.waitDelayStep("wait_prop_kit2_stream", 1.2),
            {
                name = "open_hood_custom_kit2",
                fn = function(ctx, _)
                    local v = ctx.data.propVeh
                    local vc = v and v:GetVehicleComponent() or nil
                    if not vc or not vc:Cb2079HasEcuLaptopComponent() then
                        return "abort", "Custom kit=2 MaiMai missing cb2079_ecu_laptop component"
                    end
                    if vc:Cb2079IsEcuLaptopEnabled() then
                        return "abort", "cb2079_ecu_laptop should be disabled while hood is closed on kit=2"
                    end
                    vc:Cb2079DispatchRealHoodEvent(true)
                    return "done", "dispatched real VehicleOpenHood on custom kit=2"
                end
            },
            helpers.waitDelayStep("wait_prop_kit2_open", 0.6),
            {
                name = "verify_kit2_open",
                timeoutSec = 4.0,
                fn = function(ctx, _)
                    local v = ctx.data.propVeh
                    local vc = v and v:GetVehicleComponent() or nil
                    if not vc then
                        return "abort", "Missing VehicleComponent on custom kit=2"
                    end
                    if not vc:Cb2079IsEcuLaptopEnabled() then
                        if ctx.stepElapsed < 3.0 then
                            if ctx.stepElapsed > 1.0 and not ctx.data.propKit2Retried then
                                ctx.data.propKit2Retried = true
                                vc:Cb2079DispatchRealHoodEvent(true)
                            end
                            return "wait"
                        end
                        return "abort", "Real VehicleOpenHood did not enable cb2079_ecu_laptop on custom kit=2"
                    end
                    return "done", "custom kit=2 ECU prop toggle verified"
                end
            },
            helpers.requestScreenshotStep(name, "end", { requireCapture = true }),
            {
                name = "cleanup_ecu_prop_test",
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.propVeh
                    if v and v:IsAttached() then
                        local vc = v:GetVehicleComponent()
                        if vc then vc:Cb2079DispatchRealHoodEvent(false) end
                    end
                    if stateSys then stateSys:ResetSlotCustomFacts(1) end
                    if garageSys then garageSys:DespawnShowcaseVehicle(1) end
                    ctx.data.propVeh = nil
                    return "done", "closed hood and despawned MaiMai cleanly"
                end
            }
        }
    end)

    register("ai_rival_drift_prototype", function(helpers, params)
        local name = "ai_rival_drift_prototype"
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prepare_open_road",
                fn = function(_, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    if garageSys then
                        garageSys:PrepareShowcaseStage()
                    end
                    return "done", "positioned player on open road (32m clear yaw)"
                end
            },
            helpers.waitDelayStep("wait_open_road_settle", 0.4),
            {
                name = "verify_ai_drift_tweakdb_and_launch",
                fn = function(_, _)
                    local frontLat = TweakDB:GetFlat("Cb2079.WheelSetup_AI_FrontGrip.frictionMulLateral") or 0
                    local rearLat = TweakDB:GetFlat("Cb2079.WheelSetup_AI_RearDrift.frictionMulLateral") or 0
                    local rearSlipFx = TweakDB:GetFlat("Cb2079.WheelSetup_AI_RearDrift.tireLateralSlipEffectsMul") or 0
                    local rotExceed = TweakDB:GetFlat("Cb2079.RotationLimiter_AI_Drift.driftExceededAngle") or 0
                    if math.abs(frontLat - 1.25) > 0.01 then
                        return "abort", "Unexpected AI FrontGrip frictionMulLateral: " .. tostring(frontLat)
                    end
                    if rearLat < 0.62 or rearLat > 0.72 then
                        return "abort", "Unexpected AI RearDrift frictionMulLateral (expected 0.62..0.72): " .. tostring(rearLat)
                    end
                    if math.abs(rearSlipFx - 2.8) > 0.01 then
                        return "abort", "Unexpected AI RearDrift tireLateralSlipEffectsMul: " .. tostring(rearSlipFx)
                    end
                    if math.abs(rotExceed - 44.0) > 0.1 then
                        return "abort", "Unexpected AI RotationLimiter driftExceededAngle: " .. tostring(rotExceed)
                    end
                    for _, rid in ipairs({ "Vehicle.cb2079_ai_rival_drift", "Vehicle.cb2079_ai_rival_touge", "Vehicle.cb2079_ai_rival_prototype" }) do
                        if not TweakDB:GetRecord(rid) then
                            return "abort", "Missing AI rival TweakDB record: " .. rid
                        end
                    end

                    -- Verify 27-ownable Vehicle.vehicle_list.list does NOT include AI rival records
                    local vehList = TweakDB:GetFlat("Vehicle.vehicle_list.list")
                    if vehList then
                        for _, entry in ipairs(vehList) do
                            local s = tostring(entry)
                            if string.find(s, "cb2079_ai_rival", 1, true) then
                                return "abort", "Non-ownable AI rival leaked into Vehicle.vehicle_list.list: " .. s
                            end
                        end
                    end

                    local aiSys = helpers.getSystem("Edgerunners2079AiDriftSystem")
                    if not aiSys then
                        return "abort", "Missing Edgerunners2079AiDriftSystem"
                    end
                    local launched = aiSys:StartPrototypeAtPlayerRoad()
                    if not launched then
                        return "abort", "StartPrototypeAtPlayerRoad() returned false"
                    end
                    return "done", string.format("TweakDB flats OK (front=%.2f rear=%.2f fx=%.1f lim=%.1f); rival spawn requested", frontLat, rearLat, rearSlipFx, rotExceed)
                end
            },
            {
                name = "wait_ai_rival_active_and_observe",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local aiSys = helpers.getSystem("Edgerunners2079AiDriftSystem")
                    if not aiSys then
                        return "abort", "Missing Edgerunners2079AiDriftSystem"
                    end
                    if not aiSys:IsRivalActive() then
                        return "wait"
                    end
                    if not ctx.data.activeAt then
                        ctx.data.activeAt = ctx.stepElapsed
                    end
                    if (ctx.stepElapsed - ctx.data.activeAt) < 4.5 then
                        return "wait"
                    end
                    local spd = aiSys:GetRivalSpeed()
                    local slip = aiSys:GetRivalSlipDeg()
                    local maxSlip = aiSys:GetRivalMaxSlipDeg()
                    local skid = aiSys:IsRivalSkidding()
                    local kicks = aiSys:GetKickerImpulseCount()
                    local stabs = aiSys:GetStabilizerImpulseCount()
                    local wpIdx = aiSys:GetRivalWaypointIndex()
                    local wpCnt = aiSys:GetRivalWaypointCount()
                    if wpCnt <= 0 then
                        return "abort", "AI rival has 0 waypoints after spawn"
                    end
                    if spd < 0.0 or maxSlip < 0.0 then
                        return "abort", string.format("Invalid negative AI rival telemetry: spd=%.1f maxSlip=%.1f", spd, maxSlip)
                    end
                    return "done", string.format("active=true spd=%.1f slip=%.1f maxSlip=%.1f skid=%s kicks=%d stabs=%d wp=%d/%d", spd, slip, maxSlip, tostring(skid), kicks, stabs, wpIdx, wpCnt)
                end
            },
            {
                name = "verify_rubber_band_at_28m_behind",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local aiSys = helpers.getSystem("Edgerunners2079AiDriftSystem")
                    if not aiSys or not aiSys:IsRivalActive() then
                        return "abort", "AI rival not active before 28m rubber-band test"
                    end
                    if not ctx.data.rb28Forced then
                        ctx.data.rb28Before = aiSys:GetRubberBandImpulseCount()
                        ctx.data.respBefore28 = aiSys:GetRespawnCount()
                        ctx.data.peakAccel28 = 0.0
                        local okForce = aiSys:ForceRivalBehindPlayerForTest(28.0)
                        if not okForce then
                            return "abort", "ForceRivalBehindPlayerForTest(28.0) returned false"
                        end
                        ctx.data.rb28Forced = true
                        return "wait"
                    end
                    local curA = aiSys:GetLastRubberBandAccel()
                    if curA > (ctx.data.peakAccel28 or 0.0) then
                        ctx.data.peakAccel28 = curA
                    end
                    if ctx.stepElapsed < 0.8 then
                        return "wait"
                    end
                    local rbAfter = aiSys:GetRubberBandImpulseCount()
                    local respAfter = aiSys:GetRespawnCount()
                    local bDist = aiSys:GetBehindPlayerDist()
                    local spd = aiSys:GetRivalSpeed()
                    local slip = aiSys:GetRivalSlipDeg()
                    if rbAfter <= (ctx.data.rb28Before or 0) or (ctx.data.peakAccel28 or 0.0) <= 2.5 then
                        return "abort", string.format("Expected strong rubber-band at 28m behind (rb=%d->%d peakAccel=%.2f behindDist=%.1f spd=%.1f slip=%.1f)", ctx.data.rb28Before or 0, rbAfter, ctx.data.peakAccel28 or 0.0, bDist, spd, slip)
                    end
                    if respAfter ~= (ctx.data.respBefore28 or 0) then
                        return "abort", string.format("Unexpected respawn during 28m rubber-band test (%d -> %d)", ctx.data.respBefore28 or 0, respAfter)
                    end
                    return "done", string.format("rb28=%d->%d peakAccel28=%.2f behindDist=%.1fm", ctx.data.rb28Before or 0, rbAfter, ctx.data.peakAccel28 or 0.0, bDist)
                end
            },
            {
                name = "verify_rubber_band_at_5m_behind",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local aiSys = helpers.getSystem("Edgerunners2079AiDriftSystem")
                    if not aiSys or not aiSys:IsRivalActive() then
                        return "abort", "AI rival not active before 5m rubber-band test"
                    end
                    if not ctx.data.rb5Forced then
                        ctx.data.rb5Before = aiSys:GetRubberBandImpulseCount()
                        ctx.data.respBefore5 = aiSys:GetRespawnCount()
                        ctx.data.peakAccel5 = 0.0
                        local okForce = aiSys:ForceRivalBehindPlayerForTest(5.0)
                        if not okForce then
                            return "abort", "ForceRivalBehindPlayerForTest(5.0) returned false"
                        end
                        ctx.data.rb5Forced = true
                        return "wait"
                    end
                    local curA = aiSys:GetLastRubberBandAccel()
                    if curA > (ctx.data.peakAccel5 or 0.0) then
                        ctx.data.peakAccel5 = curA
                    end
                    if ctx.stepElapsed < 0.8 then
                        return "wait"
                    end
                    local rbAfter = aiSys:GetRubberBandImpulseCount()
                    local respAfter = aiSys:GetRespawnCount()
                    local bDist = aiSys:GetBehindPlayerDist()
                    local spd = aiSys:GetRivalSpeed()
                    local slip = aiSys:GetRivalSlipDeg()
                    local peak5 = ctx.data.peakAccel5 or 0.0
                    local peak28 = ctx.data.peakAccel28 or 99.0
                    if rbAfter <= (ctx.data.rb5Before or 0) or peak5 <= 0.0 or peak5 >= peak28 then
                        return "abort", string.format("Expected lowest catch-up at 5m behind (0 < %.2f < %.2f, rb=%d->%d behindDist=%.1f spd=%.1f slip=%.1f)", peak5, peak28, ctx.data.rb5Before or 0, rbAfter, bDist, spd, slip)
                    end
                    if respAfter ~= (ctx.data.respBefore5 or 0) then
                        return "abort", string.format("Unexpected respawn during 5m rubber-band test (%d -> %d)", ctx.data.respBefore5 or 0, respAfter)
                    end
                    return "done", string.format("rb5=%d->%d peakAccel5=%.2f (< %.2f) behindDist=%.1fm", ctx.data.rb5Before or 0, rbAfter, peak5, peak28, bDist)
                end
            },
            {
                name = "verify_rubber_band_off_26m_ahead",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local aiSys = helpers.getSystem("Edgerunners2079AiDriftSystem")
                    if not aiSys or not aiSys:IsRivalActive() then
                        return "abort", "AI rival not active before 26m ahead test"
                    end
                    if not ctx.data.rbAheadForced then
                        ctx.data.rbAheadBefore = aiSys:GetRubberBandImpulseCount()
                        ctx.data.peakAccelAhead = 0.0
                        local okForce = aiSys:ForceRivalBehindPlayerForTest(-26.0)
                        if not okForce then
                            return "abort", "ForceRivalBehindPlayerForTest(-26.0) returned false"
                        end
                        ctx.data.rbAheadForced = true
                        return "wait"
                    end
                    local curA = aiSys:GetLastRubberBandAccel()
                    if curA > (ctx.data.peakAccelAhead or 0.0) then
                        ctx.data.peakAccelAhead = curA
                    end
                    if ctx.stepElapsed < 0.8 then
                        return "wait"
                    end
                    local rbAfter = aiSys:GetRubberBandImpulseCount()
                    local bDist = aiSys:GetBehindPlayerDist()
                    local spd = aiSys:GetRivalSpeed()
                    local slip = aiSys:GetRivalSlipDeg()
                    if rbAfter ~= (ctx.data.rbAheadBefore or 0) or (ctx.data.peakAccelAhead or 0.0) > 0.001 then
                        return "abort", string.format("Expected rubber-band OFF at 26m ahead (rb=%d->%d peakAccel=%.2f behindDist=%.1f spd=%.1f slip=%.1f)", ctx.data.rbAheadBefore or 0, rbAfter, ctx.data.peakAccelAhead or 0.0, bDist, spd, slip)
                    end
                    return "done", string.format("rbAhead=%d->%d peakAccel=0.00 behindDist=%.1fm", ctx.data.rbAheadBefore or 0, rbAfter, bDist)
                end
            },
            {
                name = "verify_respawn_at_46m_behind",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local aiSys = helpers.getSystem("Edgerunners2079AiDriftSystem")
                    if not aiSys or not aiSys:IsRivalActive() then
                        return "abort", "AI rival not active before >40m respawn test"
                    end
                    if not ctx.data.respForced then
                        ctx.data.respBefore = aiSys:GetRespawnCount()
                        local okForce = aiSys:ForceRivalBehindPlayerForTest(46.0)
                        if not okForce then
                            return "abort", "ForceRivalBehindPlayerForTest(46.0) returned false"
                        end
                        ctx.data.respForced = true
                        return "wait"
                    end
                    if ctx.stepElapsed < 0.8 then
                        return "wait"
                    end
                    local respAfter = aiSys:GetRespawnCount()
                    local bDist = aiSys:GetBehindPlayerDist()
                    local spd = aiSys:GetRivalSpeed()
                    local slip = aiSys:GetRivalSlipDeg()
                    if respAfter <= (ctx.data.respBefore or 0) then
                        return "abort", string.format("Expected respawn count > %d at 46m behind, got %d (behindDist=%.1f spd=%.1f slip=%.1f)", ctx.data.respBefore or 0, respAfter, bDist, spd, slip)
                    end
                    if bDist > 38.0 then
                        return "abort", string.format("Expected rival brought back near ~30m behind (<=38m), got %.1fm", bDist)
                    end
                    return "done", string.format("respawns=%d->%d behindDist=%.1fm", ctx.data.respBefore or 0, respAfter, bDist)
                end
            },
            helpers.requestScreenshotStep(name, "pre_cleanup"),
            {
                name = "cleanup_ai_rival",
                fn = function(_, _)
                    local aiSys = helpers.getSystem("Edgerunners2079AiDriftSystem")
                    if aiSys then
                        aiSys:StopAndDespawnRival()
                        if aiSys:IsRivalActive() or aiSys:IsRivalSpawnPending() then
                            return "abort", "StopAndDespawnRival did not clear active/pending state"
                        end
                    end
                    return "done", "AI rival despawned cleanly"
                end
            }
        }
    end)

end
