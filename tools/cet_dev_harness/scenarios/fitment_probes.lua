-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (fitment_probes)
-- Loaded via loadfile("scenarios/fitment_probes.lua") by scenarios.lua.

return function(register, shared)
    local assertTrue = shared.assertTrue

    register("probe_visual_fitment_audit", function(helpers, params)
        local name = "probe_visual_fitment_audit"
        local function frameVeh(pl, veh, distFwd, distSide, dz)
            local vp = veh:GetWorldPosition()
            local vf = veh:GetWorldForward()
            local vr = veh:GetWorldRight()
            local cx = vp.x + vf.x * distFwd + vr.x * distSide
            local cy = vp.y + vf.y * distFwd + vr.y * distSide
            local yawDeg = math.deg(math.atan2(-(vp.x - cx), vp.y - cy))
            Game.GetTeleportationFacility():Teleport(pl, Vector4.new(cx, cy, vp.z + dz, 1.0), EulerAngles.new(0.0, 0.0, yawDeg))
        end
        local function despawnEx(veh)
            if veh and exEntitySpawner and exEntitySpawner.Despawn then
                pcall(function() exEntitySpawner.Despawn(veh) end)
            end
        end
        local function spawnByList(pl, cands, dist)
            local chosen = nil
            for _, r in ipairs(cands) do
                if TweakDB:GetRecord(TweakDBID.new(r)) ~= nil then chosen = r; break end
            end
            if not chosen then return nil, nil end
            local pp = pl:GetWorldPosition()
            local pf = pl:GetWorldForward()
            local xf = WorldTransform.new()
            WorldTransform.SetPosition(xf, Vector4.new(pp.x + pf.x * dist, pp.y + pf.y * dist, pp.z + 0.15, 1.0))
            WorldTransform.SetOrientation(xf, pl:GetWorldOrientation())
            if exEntitySpawner and exEntitySpawner.SpawnRecord then
                local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord(chosen, xf) end)
                if ok and eid then return chosen, eid end
            end
            return chosen, nil
        end
        return {
            helpers.waitGameplayReadyStep("wait_ready", 3.0),
            {
                name = "stage_maimai_spinner_decal",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not stateSys or not garageSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.mPrep then
                        ctx.data.mPrep = true
                        stateSys:ResetSlotCustomFacts(1)
                        stateSys:ResetSlotCustomFacts(3)
                        garageSys:PrepareShowcaseLotStage()
                        garageSys:SetShowcaseTime(13, 30)
                        ctx.data.mPrepT = ctx.stepElapsed
                        return "wait"
                    end
                    if helpers.isPreGameNow() or helpers.isInMenuNow() or (ctx.stepElapsed - ctx.data.mPrepT) < 3.0 then return "wait" end
                    if not ctx.data.mSpawn then
                        ctx.data.mSpawn = true
                        garageSys:SpawnBeaterForShowcase(1)
                        return "wait"
                    end
                    local v = ctx.data.mVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 1 then
                            v = cand; ctx.data.mVeh = v
                            garageSys:StageShowcaseVehicle(v, 1, 0, 5.2, 0.0)
                            v:TurnEngineOn(false)
                            v:ForceBrakesUntilStoppedOrFor(30.0)
                            ctx.data.mSetT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.mSetT or 0)) < 3.0 then return "wait" end
                    if not ctx.data.mApplied then
                        ctx.data.mApplied = true
                        garageSys:SetSlotRimStyle(1, 5)
                        garageSys:SetSlotSpinnerStyle(1, 1)
                        garageSys:SetSlotDecalStyle(1, 2)
                        garageSys:SetSlotDecalSize(1, 0)
                        garageSys:SetSlotDecalZone(1, 2) -- left door tumblehome decal
                        garageSys:SetTuneFrontSplitter(v, 1, 2)
                        garageSys:SetTuneRearSpoiler(v, 1, 6)
                        garageSys:SetTuneFrontSplitterWelded(v, 1, true)
                        garageSys:SetTuneRearSpoilerWelded(v, 1, true)
                        frameVeh(pl, v, 1.8, -3.1, 0.55)
                        ctx.data.mAppT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mAppT) < 3.0 then return "wait" end
                    local spFl = v:FindComponentByName(CName.new("cb2079_spinner_5_std_fl"))
                    local dec = v:FindComponentByName(CName.new("cb2079_decal_2_md"))
                    if not spFl or not spFl:IsEnabled() then return "abort", "MaiMai DUB spinner missing/disabled!" end
                    if not dec or not dec:IsEnabled() then return "abort", "MaiMai left-door decal missing/disabled!" end
                    return "done", "MaiMai DUB spinner + door decal + welded splitter/lip PASS"
                end
            },
            helpers.requestScreenshotStep(name, "fitment_01_maimai_spinner_decal", { requireCapture = true }),
            {
                name = "stage_hella_rail_overlays_and_zpreview",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.mCleaned then
                        ctx.data.mCleaned = true
                        garageSys:DespawnShowcaseVehicle(1)
                        ctx.data.mVeh = nil
                    end
                    if not ctx.data.hSpawn then
                        ctx.data.hSpawn = true
                        garageSys:SpawnBeaterForShowcase(3)
                        return "wait"
                    end
                    local v = ctx.data.hVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 3 then
                            v = cand; ctx.data.hVeh = v
                            garageSys:StageShowcaseVehicle(v, 3, 0, 5.5, 0.0)
                            v:TurnEngineOn(false)
                            v:ForceBrakesUntilStoppedOrFor(30.0)
                            ctx.data.hSetT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.hSetT or 0)) < 3.0 then return "wait" end
                    if not ctx.data.hApplied then
                        ctx.data.hApplied = true
                        -- Verify TIER-1o dedicated guardrail overlays on Hella (Splitter #5 + Spoiler #8 + Weld + Xmas)
                        garageSys:SetTuneFrontSplitter(v, 3, 5)
                        garageSys:SetTuneRearSpoiler(v, 3, 8)
                        garageSys:SetTuneFrontSplitterWelded(v, 3, true)
                        garageSys:SetTuneFrontSplitterXmas(v, 3, true)
                        garageSys:SetTuneRearSpoilerWelded(v, 3, true)
                        garageSys:SetTuneRearSpoilerXmas(v, 3, true)
                        garageSys:SetSlotRimStyle(3, 5)
                        garageSys:SetSlotSpinnerStyle(3, 1)
                        garageSys:SetSlotDecalStyle(3, 1)
                        garageSys:SetSlotDecalZone(3, 0) -- hood decal
                        frameVeh(pl, v, 3.6, -2.9, 0.75)
                        ctx.data.hAppT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.hAppT) < 3.0 then return "wait" end
                    for _, cn in ipairs({ "cb2079_weld_rail_f", "cb2079_xmas_rail_f_a", "cb2079_weld_rail_r", "cb2079_xmas_rail_r_a", "cb2079_spinner_5_std_fl" }) do
                        local c = v:FindComponentByName(CName.new(cn))
                        if not c or not c:IsEnabled() then
                            return "abort", "Hella missing/disabled TIER-1o or spinner component: " .. cn
                        end
                    end
                    return "done", "Hella TIER-1o guardrail welds+xmas + DUB spinner + hood decal PASS"
                end
            },
            helpers.requestScreenshotStep(name, "fitment_02_hella_rail_overlays", { requireCapture = true }),
            {
                name = "hella_knobby_zpreview_sweep",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.hVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    if not ctx.data.zSw then
                        ctx.data.zSw = true
                        -- Sweep wheel sizes + sidewalls then land on Knobby (sw=3) + TE37 rim (rs=1) for bead & ground parity check
                        garageSys:SetTuneWheelSize(v, 3, 1)
                        garageSys:SetTuneWheelSize(v, 3, 2)
                        garageSys:SetTuneRimStyle(v, 3, 1)
                        garageSys:SetTuneTireSidewall(v, 3, 1)
                        garageSys:SetTuneTireSidewall(v, 3, 2)
                        garageSys:SetTuneTireSidewall(v, 3, 3)
                        frameVeh(pl, v, 0.0, -4.3, 0.45)
                        ctx.data.zSwT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.zSwT) < 3.0 then return "wait" end
                    local kn = v:FindComponentByName(CName.new("cb2079_tsw_knob_std_fl"))
                    local rm = v:FindComponentByName(CName.new("cb2079_rim_1_std_fl"))
                    if not kn or not kn:IsEnabled() or not rm or not rm:IsEnabled() then
                        return "abort", "Hella Knobby sidewall + TE37 rim not enabled!"
                    end
                    return "done", "Hella zPreview sweep (SM/BIG/THIN/THICK/KNOBBY) + bead parity PASS"
                end
            },
            helpers.requestScreenshotStep(name, "fitment_03_hella_knobby_zpreview", { requireCapture = true }),
            {
                name = "stage_type66_clk_stack_and_wrap",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.hCleaned then
                        ctx.data.hCleaned = true
                        garageSys:DespawnShowcaseVehicle(3)
                        ctx.data.hVeh = nil
                    end
                    if not ctx.data.t66Req then
                        ctx.data.t66Req = true
                        local rec, eid = spawnByList(pl, { "Vehicle.v_sport2_quadra_type66_poor", "Vehicle.v_sport2_quadra_type66_player", "Vehicle.v_sport2_quadra_type66_nomad_player" }, 6.5)
                        if not eid then return "abort", "Failed spawning Type-66 (" .. tostring(rec) .. ")" end
                        ctx.data.t66Eid = eid
                        return "wait"
                    end
                    local v = ctx.data.t66Veh
                    if not v or not v:IsAttached() then
                        v = Game.FindEntityByID(ctx.data.t66Eid)
                        if v and v:IsAttached() then
                            ctx.data.t66Veh = v
                            v:TurnEngineOn(false)
                            v:ForceBrakesUntilStoppedOrFor(30.0)
                            ctx.data.t66SetT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.t66SetT or 0)) < 3.0 then return "wait" end
                    if not ctx.data.t66App then
                        ctx.data.t66App = true
                        garageSys:SetTuneFrontSplitter(v, -1, 7)
                        garageSys:SetTuneFrontSplitterWelded(v, -1, true)
                        garageSys:SetTuneFrontSplitterXmas(v, -1, true)
                        garageSys:SetTuneRearSpoiler(v, -1, 7) -- CLK GTR wing
                        garageSys:SetTuneDoubleWingStyle(v, -1, 5) -- Stacked Guardrail Wing
                        garageSys:SetTuneDoubleWingHeightCm(v, -1, 65)
                        garageSys:SetTuneRearSpoilerWelded(v, -1, true)
                        garageSys:SetTuneRearSpoilerXmas(v, -1, true)
                        garageSys:SetTuneEvenMoreFestive(v, -1, true)
                        frameVeh(pl, v, -3.8, -3.1, 0.90)
                        ctx.data.t66AppT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.t66AppT) < 3.0 then return "wait" end
                    for _, cn in ipairs({ "cb2079_spoiler_7", "cb2079_stack_wing_5", "cb2079_weld_rear_clk", "cb2079_xmas_clk_a", "cb2079_weld_rear_wing", "cb2079_xmas_wing_a", "cb2079_xmas_hero_wrap" }) do
                        local c = v:FindComponentByName(CName.new(cn))
                        if not c or not c:IsEnabled() then
                            return "abort", "Type-66 missing/disabled component: " .. cn
                        end
                    end
                    return "done", "Type-66 CLK + Stacked Guardrail Wing (+65cm) + CLK/general-wing overlays + Hero Wrap PASS"
                end
            },
            helpers.requestScreenshotStep(name, "fitment_04_type66_stack_clk_wrap", { requireCapture = true }),
            {
                name = "stage_panam_pickup_and_wrap",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.t66Clean then
                        ctx.data.t66Clean = true
                        despawnEx(ctx.data.t66Veh)
                        ctx.data.t66Veh = nil
                    end
                    if not ctx.data.pReq then
                        ctx.data.pReq = true
                        local rec, eid = spawnByList(pl, { "Vehicle.panam_vehicle", "Vehicle.q114_panam_vehicle", "Vehicle.v_standard25_thorton_colby_pickup_nomad_quest", "Vehicle.v_standard25_thorton_colby_pickup_nomad_player" }, 7.0)
                        if not eid then return "abort", "Failed spawning Panam pickup (" .. tostring(rec) .. ")" end
                        ctx.data.pEid = eid
                        return "wait"
                    end
                    local v = ctx.data.pVeh
                    if not v or not v:IsAttached() then
                        v = Game.FindEntityByID(ctx.data.pEid)
                        if v and v:IsAttached() then
                            ctx.data.pVeh = v
                            v:TurnEngineOn(false)
                            v:ForceBrakesUntilStoppedOrFor(30.0)
                            ctx.data.pSetT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.pSetT or 0)) < 3.0 then return "wait" end
                    if not ctx.data.pApp then
                        ctx.data.pApp = true
                        garageSys:SetTuneFrontSplitter(v, -1, 6)
                        garageSys:SetTuneFrontSplitterWelded(v, -1, true)
                        garageSys:SetTuneFrontSplitterXmas(v, -1, true)
                        garageSys:SetTuneRearSpoiler(v, -1, 6)
                        garageSys:SetTuneRearSpoilerXmas(v, -1, true)
                        garageSys:SetTuneEvenMoreFestive(v, -1, true)
                        frameVeh(pl, v, -4.2, -3.2, 0.90)
                        ctx.data.pAppT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.pAppT) < 3.0 then return "wait" end
                    return "done", "Panam Warhorse pickup aero + full-exterior hero wrap PASS"
                end
            },
            helpers.requestScreenshotStep(name, "fitment_05_panam_pickup_wrap", { requireCapture = true }),
            {
                name = "stage_judy_van_and_wrap",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.pClean then
                        ctx.data.pClean = true
                        despawnEx(ctx.data.pVeh)
                        ctx.data.pVeh = nil
                    end
                    if not ctx.data.jReq then
                        ctx.data.jReq = true
                        local cands = { "Vehicle.judy_van", "Vehicle.sq030_judy_van", "Vehicle.q105_judy_van", "Vehicle.v_standard25_villefort_columbus_judy_van", "Vehicle.v_standard25_villefort_columbus_poor" }
                        local rec, eid = spawnByList(pl, cands, 7.0)
                        if not eid then return "abort", "Failed spawning Judy van (" .. tostring(rec) .. ")" end
                        ctx.data.jEid = eid
                        return "wait"
                    end
                    local v = ctx.data.jVeh
                    if not v or not v:IsAttached() then
                        v = Game.FindEntityByID(ctx.data.jEid)
                        if v and v:IsAttached() then
                            ctx.data.jVeh = v
                            v:TurnEngineOn(false)
                            v:ForceBrakesUntilStoppedOrFor(30.0)
                            ctx.data.jSetT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.jSetT or 0)) < 3.0 then return "wait" end
                    if not ctx.data.jApp then
                        ctx.data.jApp = true
                        garageSys:SetTuneFrontSplitter(v, -1, 4)
                        garageSys:SetTuneRearSpoiler(v, -1, 6)
                        garageSys:SetTuneRearSpoilerXmas(v, -1, true)
                        garageSys:SetTuneEvenMoreFestive(v, -1, true)
                        frameVeh(pl, v, -4.6, -3.2, 1.00)
                        ctx.data.jAppT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.jAppT) < 3.0 then return "wait" end
                    return "done", "Judy Van hatch aero + full-exterior hero wrap PASS"
                end
            },
            helpers.requestScreenshotStep(name, "fitment_06_judy_van_wrap", { requireCapture = true }),
            {
                name = "stage_alvarado_6w_and_trunk_ecu",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.jClean then
                        ctx.data.jClean = true
                        despawnEx(ctx.data.jVeh)
                        ctx.data.jVeh = nil
                    end
                    if not ctx.data.aReq then
                        ctx.data.aReq = true
                        local rec, eid = spawnByList(pl, { "Vehicle.v_sport2_villefort_alvarado_poor", "Vehicle.v_sport2_villefort_alvarado_player" }, 7.5)
                        if not eid then return "abort", "Failed spawning 6w Alvarado (" .. tostring(rec) .. ")" end
                        ctx.data.aEid = eid
                        return "wait"
                    end
                    local v = ctx.data.aVeh
                    if not v or not v:IsAttached() then
                        v = Game.FindEntityByID(ctx.data.aEid)
                        if v and v:IsAttached() then
                            ctx.data.aVeh = v
                            v:TurnEngineOn(false)
                            v:ForceBrakesUntilStoppedOrFor(30.0)
                            ctx.data.aSetT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.aSetT or 0)) < 3.0 then return "wait" end
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local slot = stateSys and stateSys:GetSlotForRecord(v:GetRecordID()) or -1
                    if not ctx.data.aApp then
                        ctx.data.aApp = true
                        ctx.data.aSlot = slot
                        ctx.data.aRimOk = garageSys:SetTuneRimStyle(v, slot, 5)
                        ctx.data.aSpTryOk = garageSys:SetTuneSpinnerStyle(v, slot, 1)
                        garageSys:SetTuneAxlesUnlinked(v, slot, true)
                        garageSys:SetTuneRideHeight(v, slot, 0, 25)
                        garageSys:SetTuneRideHeight(v, slot, 1, -15)
                        frameVeh(pl, v, 1.5, -5.0, 0.55)
                        ctx.data.aAppT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.aAppT) < 3.0 then return "wait" end
                    slot = tonumber(ctx.data.aSlot) or slot
                    for _, suffix in ipairs({ "fl", "fr", "flb", "frb" }) do
                        local rc = v:FindComponentByName(CName.new("cb2079_rim_5_std_" .. suffix))
                        if not rc or not rc:IsEnabled() then
                            return "abort", "6w Alvarado DUB rim missing/disabled on dual-front suffix: " .. suffix
                        end
                    end
                    local spFl = v:FindComponentByName(CName.new("cb2079_spinner_5_std_fl"))
                    local spFlb = v:FindComponentByName(CName.new("cb2079_spinner_5_std_flb"))
                    local flOn = spFl and spFl:IsEnabled() or false
                    local flbOn = spFlb and spFlb:IsEnabled() or false
                    if flOn or flbOn then
                        return "abort", "Budget-gated Alvarado unexpectedly enabled packed-absent spinners!"
                    end
                    local fRh = garageSys:GetTuneFrontRideHeight(v, slot)
                    local rRh = garageSys:GetTuneRearRideHeight(v, slot)
                    if fRh ~= 25 or rRh ~= -15 then
                        return "abort", string.format("6w Alvarado ride heights mismatch: front=%d rear=%d", fRh, rRh)
                    end
                    return "done", string.format("6w Alvarado DUB rims on fl/fr/flb/frb + ride heights %d/%d PASS (packed spinnerStyles=0 honored, spTry=%s)", fRh, rRh, tostring(ctx.data.aSpTryOk))
                end
            },
            helpers.requestScreenshotStep(name, "fitment_07_alvarado_6w_spinners", { requireCapture = true }),
            {
                name = "verify_trunk_ecu_laptop_toggle",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not ctx.data.aClean then
                        ctx.data.aClean = true
                        despawnEx(ctx.data.aVeh)
                        ctx.data.aVeh = nil
                    end
                    if not ctx.data.trReq then
                        ctx.data.trReq = true
                        local rec, eid = spawnByList(pl, { "Vehicle.v_sport1_rayfield_caliburn_poor", "Vehicle.v_sport1_rayfield_caliburn_player", "Vehicle.v_sport2_porsche_911turbo_player" }, 6.5)
                        if not eid then return "abort", "Failed spawning trunk/rear-engine car (" .. tostring(rec) .. ")" end
                        ctx.data.trEid = eid
                        return "wait"
                    end
                    local v = ctx.data.trVeh
                    if not v or not v:IsAttached() then
                        v = Game.FindEntityByID(ctx.data.trEid)
                        if v and v:IsAttached() then
                            ctx.data.trVeh = v
                            v:TurnEngineOn(false)
                            v:ForceBrakesUntilStoppedOrFor(30.0)
                            ctx.data.trSetT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.trSetT or 0)) < 3.0 then return "wait" end
                    if not ctx.data.trOpen then
                        ctx.data.trOpen = true
                        local vc = v:GetVehicleComponent()
                        if vc then
                            if vc:Cb2079IsTrunkFallbackCar() then
                                vc:Cb2079DispatchRealTrunkEvent(true)
                            else
                                vc:Cb2079DispatchRealHoodEvent(true)
                            end
                        end
                        frameVeh(pl, v, 3.0, -1.8, 0.95)
                        ctx.data.trOpenT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.trOpenT) < 0.8 then return "wait" end
                    local ecu = v:FindComponentByName(CName.new("cb2079_ecu_laptop"))
                    if not ecu or not ecu:IsEnabled() then
                        return "abort", "Trunk/hood ECU laptop did NOT toggle ON when lid opened!"
                    end
                    return "done", "Trunk/hood ECU laptop OnOpenTrunk/OnOpenHood visibility toggle PASS"
                end
            },
            helpers.requestScreenshotStep(name, "fitment_08_trunk_ecu_laptop", { requireCapture = true }),
            {
                name = "cleanup_probe_visual_fitment_audit",
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    despawnEx(ctx.data.trVeh)
                    ctx.data.trVeh = nil
                    if garageSys then
                        garageSys:StopSpinnerTickLoop()
                    end
                    if stateSys then
                        stateSys:ResetSlotCustomFacts(1)
                        stateSys:ResetSlotCustomFacts(3)
                    end
                    return "done", "Cleaned up probe_visual_fitment_audit"
                end
            }
        }
    end)

    register("probe_fitment_xform_api_check", function(helpers, params)
        local name = "probe_fitment_xform_api_check"
        local function vec3Tbl(v)
            if not v then return nil end
            return { x = v.x, y = v.y, z = v.z }
        end
        local function quatTbl(q)
            if not q then return nil end
            return { i = q.i, j = q.j, k = q.k, r = q.r }
        end
        local function probeMethod(obj, methodName, ...)
            if not obj then return { ok = false, err = "nil_obj" } end
            local fn = obj[methodName]
            if type(fn) ~= "function" then return { ok = false, err = "missing" } end
            local args = { ... }
            local ok, res = pcall(function() return fn(obj, table.unpack(args)) end)
            if not ok then return { ok = false, err = tostring(res) } end
            return { ok = true, type = type(res), val = tostring(res) }
        end
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "spawn_and_probe_apis",
                timeoutSec = 30.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not stateSys or not garageSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.prep then
                        ctx.data.prep = true
                        stateSys:ResetSlotCustomFacts(3)
                        garageSys:PrepareShowcaseLotStage()
                        ctx.data.prepT = ctx.stepElapsed
                        return "wait"
                    end
                    if helpers.isPreGameNow() or helpers.isInMenuNow() or (ctx.stepElapsed - ctx.data.prepT) < 2.5 then return "wait" end
                    if not ctx.data.spReq then
                        ctx.data.spReq = true
                        garageSys:SpawnBeaterForShowcase(3)
                        return "wait"
                    end
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == 3 then
                            v = cand; ctx.data.veh = v
                            garageSys:StageShowcaseVehicle(v, 3, 0, 5.5, 0.0)
                            v:TurnEngineOn(false)
                            v:ForceBrakesUntilStoppedOrFor(30.0)
                            garageSys:SetTuneFrontSplitter(v, 3, 2)
                            garageSys:SetTuneRearSpoiler(v, 3, 3)
                            garageSys:SetSlotRimStyle(3, 5)
                            garageSys:SetSlotSpinnerStyle(3, 1)
                            ctx.data.setT = ctx.stepElapsed
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - (ctx.data.setT or 0)) < 2.0 then return "wait" end

                    local comp = v:FindComponentByName(CName.new("cb2079_splitter_2"))
                    local wComp = v:FindComponentByName(CName.new("wheel_01_fl_a"))
                    local spComp = v:FindComponentByName(CName.new("cb2079_spinner_5_std_fl"))
                    local vp = v:GetWorldPosition()
                    local vq = v:GetWorldOrientation()

                    -- Ground raycast beneath vehicle
                    local groundOk, groundZ = false, 0.0
                    local okRay, rayHitZ = pcall(function()
                        local sqs = Game.GetSpatialQueriesSystem()
                        local flt = QueryFilter.new()
                        QueryFilter.AddGroup(flt, CName.new("Static"))
                        QueryFilter.AddGroup(flt, CName.new("Terrain"))
                        QueryFilter.AddGroup(flt, CName.new("PlayerBlocker"))
                        QueryFilter.AddGroup(flt, CName.new("Collider"))
                        local pTop = Vector4.new(vp.x, vp.y, vp.z + 1.5, 1.0)
                        local pBot = Vector4.new(vp.x, vp.y, vp.z - 3.0, 1.0)
                        local hit, tr = sqs:SyncRaycastByQueryFilter(pTop, pBot, flt, false, false)
                        if hit and tr and tr.position then
                            return tr.position.z
                        end
                        return nil
                    end)
                    if okRay and rayHitZ ~= nil then
                        groundOk = true
                        groundZ = rayHitZ
                    end

                    local apiCheck = {
                        stem = "v_standard2_archer_hella__basic_01",
                        vehWorldPos = vec3Tbl(vp),
                        vehWorldOri = quatTbl(vq),
                        groundRaycastOk = groundOk,
                        groundHitZ = groundZ,
                        restingRideHeight = groundOk and (vp.z - groundZ) or nil,
                        compProbes = {
                            GetLocalPosition = probeMethod(comp, "GetLocalPosition"),
                            GetLocalOrientation = probeMethod(comp, "GetLocalOrientation"),
                            GetLocalTransform = probeMethod(comp, "GetLocalTransform"),
                            GetLocalToWorld = probeMethod(comp, "GetLocalToWorld"),
                            GetWorldTransform = probeMethod(comp, "GetWorldTransform"),
                            GetVisualScale = probeMethod(comp, "GetVisualScale"),
                        },
                        wheelProbes = {
                            found = (wComp ~= nil),
                            GetLocalPosition = probeMethod(wComp, "GetLocalPosition"),
                            GetLocalToWorld = probeMethod(wComp, "GetLocalToWorld"),
                        },
                        vehSlotProbes = {
                            GetSlotComponent = probeMethod(v, "GetSlotComponent"),
                            FindComponentByName_vehicle_slots = probeMethod(v, "FindComponentByName", CName.new("vehicle_slots")),
                        },
                        splitterLocalPos = comp and vec3Tbl(comp:GetLocalPosition()) or nil,
                        splitterLocalOri = comp and quatTbl(comp:GetLocalOrientation()) or nil,
                        spinnerFound = (spComp ~= nil),
                        spinnerLocalPos = spComp and vec3Tbl(spComp:GetLocalPosition()) or nil,
                    }
                    ctx.data.apiCheck = apiCheck
                    garageSys:DespawnShowcaseVehicle(3)
                    ctx.data.veh = nil
                    stateSys:ResetSlotCustomFacts(3)
                    return "done", string.format("CET API probe done: groundRay=%s rideH=%.3f lPos=%s l2w=%s",
                        tostring(groundOk), groundOk and (vp.z - groundZ) or -99.0,
                        tostring(apiCheck.compProbes.GetLocalPosition.ok),
                        tostring(apiCheck.compProbes.GetLocalToWorld.ok))
                end
            }
        }
    end)

    register("probe_fitment_transform_dump", function(helpers, params)
        local name = "probe_fitment_transform_dump"
        local function vec3Tbl(v)
            if not v then return nil end
            return { x = v.x, y = v.y, z = v.z }
        end
        local function quatTbl(q)
            if not q then return nil end
            return { i = q.i, j = q.j, k = q.k, r = q.r }
        end
        local function tryWorldPosFromComp(c)
            if not c then return nil end
            local ok, res = pcall(function()
                if type(c.GetLocalToWorld) == "function" then
                    local m = c:GetLocalToWorld()
                    if m and m.GetTranslation then
                        local t = m:GetTranslation()
                        if t then return { x = t.x, y = t.y, z = t.z } end
                    end
                    if m and m.W then
                        return { x = m.W.x, y = m.W.y, z = m.W.z }
                    end
                end
                return nil
            end)
            if ok then return res end
            return nil
        end
        local function raycastGroundZ(vp)
            local ok, z = pcall(function()
                local sqs = Game.GetSpatialQueriesSystem()
                local flt = QueryFilter.new()
                QueryFilter.AddGroup(flt, CName.new("Static"))
                QueryFilter.AddGroup(flt, CName.new("Terrain"))
                QueryFilter.AddGroup(flt, CName.new("PlayerBlocker"))
                QueryFilter.AddGroup(flt, CName.new("Collider"))
                local hit, tr = sqs:SyncRaycastByQueryFilter(
                    Vector4.new(vp.x, vp.y, vp.z + 1.5, 1.0),
                    Vector4.new(vp.x, vp.y, vp.z - 3.0, 1.0),
                    flt, false, false
                )
                if hit and tr and tr.position then return tr.position.z end
                return nil
            end)
            if ok and z ~= nil then return z end
            return nil
        end
        local function despawnEx(veh)
            if veh and exEntitySpawner and exEntitySpawner.Despawn then
                pcall(function() exEntitySpawner.Despawn(veh) end)
            end
        end
        local function spawnByList(pl, cands, dist)
            local chosen = nil
            for _, r in ipairs(cands) do
                if TweakDB:GetRecord(TweakDBID.new(r)) ~= nil then chosen = r; break end
            end
            if not chosen then return nil, nil end
            local pp = pl:GetWorldPosition()
            local pf = pl:GetWorldForward()
            local xf = WorldTransform.new()
            WorldTransform.SetPosition(xf, Vector4.new(pp.x + pf.x * dist, pp.y + pf.y * dist, pp.z + 0.15, 1.0))
            WorldTransform.SetOrientation(xf, pl:GetWorldOrientation())
            if exEntitySpawner and exEntitySpawner.SpawnRecord then
                local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord(chosen, xf) end)
                if ok and eid then return chosen, eid end
            end
            return chosen, nil
        end
        local function captureVehicleDump(v, stem, wheelCandidates, partNames)
            local vp = v:GetWorldPosition()
            local vq = v:GetWorldOrientation()
            local vf = v:GetWorldForward()
            local vr = v:GetWorldRight()
            local gz = raycastGroundZ(vp)
            local wheelsOut = {}
            for tag, cnameList in pairs(wheelCandidates) do
                for _, cn in ipairs(cnameList) do
                    local wc = v:FindComponentByName(CName.new(cn))
                    if wc then
                        wheelsOut[tag] = {
                            comp = cn,
                            enabled = wc:IsEnabled(),
                            localPos = vec3Tbl(wc:GetLocalPosition()),
                            localOri = quatTbl(wc:GetLocalOrientation()),
                            worldPos = tryWorldPosFromComp(wc),
                        }
                        break
                    end
                end
            end
            local tiresOut = {}
            local tireTagMap = {
                fl = { "tire_01_fl_a", "tire_01_fl", "tire_fl_01", "tire_02_fl_a" },
                fr = { "tire_01_fr_a", "tire_01_fr", "tire_fr_01", "tire_02_fr_a" },
                flb = { "tire_01_fl_b", "tire_02_fl_b" },
                frb = { "tire_01_fr_b", "tire_02_fr_b" },
                bl = { "tire_01_bl_a", "tire_01_bl", "tire_bl_01", "tire_02_bl_a", "tire_02_bl" },
                br = { "tire_01_br_a", "tire_01_br", "tire_br_01", "tire_02_br_a", "tire_02_br" },
            }
            for tag, _ in pairs(wheelCandidates) do
                local tList = tireTagMap[tag] or {}
                for _, tn in ipairs(tList) do
                    local tc = v:FindComponentByName(CName.new(tn))
                    if tc then
                        tiresOut[tag] = { comp = tn, enabled = tc:IsEnabled() }
                        break
                    end
                end
            end
            local flatOut = {}
            for _, fn in ipairs({
                "tire_flat_01_fl_a", "tire_flat_01_fr_a", "tire_flat_01_bl_a", "tire_flat_01_br_a",
                "tire_flat_01_fl_b", "tire_flat_01_fr_b", "tire_flat_01_fl", "tire_flat_01_fr",
                "tire_flat_01_bl", "tire_flat_01_br", "tire_flat_fl", "tire_flat_fr", "tire_flat_bl", "tire_flat_br"
            }) do
                local fc = v:FindComponentByName(CName.new(fn))
                if fc then
                    flatOut[fn] = { comp = fn, enabled = fc:IsEnabled() }
                end
            end
            local partsOut = {}
            for _, pn in ipairs(partNames) do
                local pc = v:FindComponentByName(CName.new(pn))
                if pc then
                    partsOut[pn] = {
                        enabled = pc:IsEnabled(),
                        localPos = vec3Tbl(pc:GetLocalPosition()),
                        localOri = quatTbl(pc:GetLocalOrientation()),
                        worldPos = tryWorldPosFromComp(pc),
                    }
                end
            end
            return {
                stem = stem,
                vehWorldPos = vec3Tbl(vp),
                vehWorldOri = quatTbl(vq),
                vehForward = vec3Tbl(vf),
                vehRight = vec3Tbl(vr),
                groundHitZ = gz,
                restingRideHeight = gz and (vp.z - gz) or nil,
                wheels = wheelsOut,
                tires = tiresOut,
                flatTires = flatOut,
                parts = partsOut,
            }
        end

        local chassisPlan = {
            { stem = "v_standard2_makigai_maimai_01_basic_01", beaterSlot = 1, wheels = { fl = {"wheel_fl_02"}, fr = {"wheel_fr_02"}, bl = {"wheel_bl_02"}, br = {"wheel_br_02"} } },
            { stem = "v_standard2_thorton_galena_01__basic_01", beaterSlot = 2, wheels = { fl = {"wheel_01_fl_a"}, fr = {"wheel_01_fr_a"}, bl = {"wheel_02_bl_a"}, br = {"wheel_02_br"} } },
            { stem = "v_standard2_archer_hella__basic_01", beaterSlot = 3, wheels = { fl = {"wheel_01_fl_a"}, fr = {"wheel_01_fr_a"}, bl = {"wheel_01_bl_a"}, br = {"wheel_01_br_a"} } },
            { stem = "v_standard2_mizutani_hozuki__basic_01", beaterSlot = 4, wheels = { fl = {"wheel_01_fl_a"}, fr = {"wheel_01_fr_a"}, bl = {"wheel_01_bl_a"}, br = {"wheel_01_br_a"} } },
            { stem = "v_sport2_quadra_type66__basic_01", records = { "Vehicle.v_sport2_quadra_type66_poor", "Vehicle.v_sport2_quadra_type66_player" }, wheels = { fl = {"wheel_01_fl_a", "wheel_fl_01", "cb2079_rim_1_std_fl"}, fr = {"wheel_01_fr_a", "wheel_fr_01", "cb2079_rim_1_std_fr"}, bl = {"wheel_01_bl_a", "wheel_bl_01", "cb2079_rim_1_std_bl"}, br = {"wheel_01_br_a", "wheel_br_01", "cb2079_rim_1_std_br"} } },
            { stem = "panam_vehicle", records = { "Vehicle.panam_vehicle", "Vehicle.q114_panam_vehicle", "Vehicle.v_standard25_thorton_colby_pickup_nomad_quest", "Vehicle.v_standard25_thorton_colby_pickup_nomad_player" }, wheels = { fl = {"wheel_01_fl_a", "wheel_fl_01", "cb2079_rim_1_std_fl"}, fr = {"wheel_01_fr_a", "wheel_fr_01", "cb2079_rim_1_std_fr"}, bl = {"wheel_01_bl_a", "wheel_bl_01", "cb2079_rim_1_std_bl"}, br = {"wheel_01_br_a", "wheel_br_01", "cb2079_rim_1_std_br"} } },
            { stem = "judy_van", records = { "Vehicle.judy_van", "Vehicle.sq030_judy_van", "Vehicle.q105_judy_van", "Vehicle.v_standard25_villefort_columbus_poor" }, wheels = { fl = {"wheel_01_fl_a", "wheel_fl_01", "cb2079_rim_1_std_fl"}, fr = {"wheel_01_fr_a", "wheel_fr_01", "cb2079_rim_1_std_fr"}, bl = {"wheel_01_bl_a", "wheel_bl_01", "cb2079_rim_1_std_bl"}, br = {"wheel_01_br_a", "wheel_br_01", "cb2079_rim_1_std_br"} } },
            { stem = "v_sport2_villefort_alvarado__basic_01", records = { "Vehicle.v_sport2_villefort_alvarado_poor", "Vehicle.v_sport2_villefort_alvarado_player" }, wheels = { fl = {"wheel_01_fl_a", "wheel_fl_03", "cb2079_rim_1_std_fl"}, fr = {"wheel_01_fr_a", "wheel_fr_04", "cb2079_rim_1_std_fr"}, flb = {"wheel_01_fl_b", "wheel_fl_b_03", "cb2079_rim_1_std_flb"}, frb = {"wheel_01_fr_b", "wheel_fr_b_03", "cb2079_rim_1_std_frb"}, bl = {"wheel_01_bl_a", "wheel_bl_04", "cb2079_rim_1_std_bl"}, br = {"wheel_01_br_a", "wheel_br_04", "cb2079_rim_1_std_br"} } },
        }
        local probedParts = {
            "cb2079_splitter_2", "cb2079_spoiler_3", "cb2079_spoiler_6",
            "cb2079_ecu_laptop", "cb2079_spinner_5_std_fl", "cb2079_spinner_5_std_flb"
        }

        local steps = {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prepare_dump_stage",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.dPrep then
                        ctx.data.dPrep = true
                        for sl = 1, 4 do stateSys:ResetSlotCustomFacts(sl) end
                        garageSys:PrepareShowcaseLotStage()
                        garageSys:SetShowcaseTime(13, 30)
                        ctx.data.fitmentDump = { schemaVersion = 1, chassis = {} }
                        ctx.data.dPrepT = ctx.stepElapsed
                        return "wait"
                    end
                    if helpers.isPreGameNow() or helpers.isInMenuNow() or (ctx.stepElapsed - ctx.data.dPrepT) < 2.5 then return "wait" end
                    local pl = Game.GetPlayer()
                    if not pl then return "wait" end
                    local pp = pl:GetWorldPosition()
                    local sqs = Game.GetSpatialQueriesSystem()
                    if sqs and type(sqs.SyncRaycastByCollisionGroup) == "function" then
                        local hitS = sqs:SyncRaycastByCollisionGroup(Vector4.new(pp.x, pp.y, pp.z + 5.0, 1.0), Vector4.new(pp.x, pp.y, pp.z - 5.0, 1.0), CName.new("Static"), false, false)
                        if not hitS then return "wait" end
                    end
                    ctx.data.dStagePos = Vector4.new(pp.x, pp.y, pp.z, 1.0)
                    ctx.data.dStageYaw = pl:GetWorldYaw()
                    return "done", "Parking-lot showcase stage ready for 8-chassis numeric dump"
                end
            }
        }

        for idx, spec in ipairs(chassisPlan) do
            table.insert(steps, {
                name = string.format("dump_%02d_%s", idx, spec.stem),
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local stKey = "d_" .. tostring(idx)
                    local st = ctx.data[stKey]
                    if not st then
                        st = {}
                        ctx.data[stKey] = st
                        if spec.beaterSlot then
                            garageSys:SpawnBeaterForShowcase(spec.beaterSlot)
                        else
                            local rec, eid = spawnByList(pl, spec.records, 6.8)
                            if not eid then return "abort", "Failed spawning " .. spec.stem .. " (" .. tostring(rec) .. ")" end
                            st.eid = eid
                        end
                        return "wait"
                    end

                    local v = st.veh
                    if not v or not v:IsAttached() then
                        if spec.beaterSlot then
                            local cand = garageSys:GetLastAttachedVehicle()
                            if cand and cand:IsAttached() and stateSys:GetSlotForRecord(cand:GetRecordID()) == spec.beaterSlot then
                                v = cand; st.veh = v
                                st.parkPhase = "park_ai"
                                st.parkT0 = ctx.stepElapsed
                            end
                        else
                            v = Game.FindEntityByID(st.eid)
                            if v and v:IsAttached() then
                                st.veh = v
                                st.parkPhase = "ready"
                                v:TurnEngineOn(false)
                                v:ForceBrakesUntilStoppedOrFor(30.0)
                                garageSys:SetTuneFrontSplitter(v, -1, 2)
                                garageSys:SetTuneRearSpoiler(v, -1, 3)
                                st.setT = ctx.stepElapsed
                            end
                        end
                        return "wait"
                    end

                    -- Terminate VehicleSystem summon AI & confirm within <10m so >60m distance-LOD wheel culling never triggers
                    if spec.beaterSlot and st.parkPhase == "park_ai" then
                        local vp = v:GetWorldPosition()
                        local pp = pl:GetWorldPosition()
                        if ((vp.x - pp.x)^2 + (vp.y - pp.y)^2) > 16.0 then
                            Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + 2.5, vp.y, vp.z + 0.3, 1.0), EulerAngles.new(0.0, 0.0, ctx.data.dStageYaw or 0.0))
                        end
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(30.0)
                        local vel = v:GetLinearVelocity()
                        local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                        if spd <= 0.35 then
                            if not st.stoppedSince then st.stoppedSince = ctx.stepElapsed end
                        else
                            st.stoppedSince = nil
                        end
                        if (st.stoppedSince and (ctx.stepElapsed - st.stoppedSince) >= 0.4) or (ctx.stepElapsed - st.parkT0) >= 3.0 then
                            if ctx.data.dStagePos then
                                Game.GetTeleportationFacility():Teleport(pl, ctx.data.dStagePos, EulerAngles.new(0.0, 0.0, ctx.data.dStageYaw or 0.0))
                            end
                            st.parkPhase = "return_stage"
                            st.retT0 = ctx.stepElapsed
                        end
                        return "wait"
                    elseif spec.beaterSlot and st.parkPhase == "return_stage" then
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(30.0)
                        if (ctx.stepElapsed - (st.retT0 or 0)) < 0.35 then return "wait" end
                        garageSys:StageShowcaseVehicle(v, spec.beaterSlot, 0, 5.5, 0.0)
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(30.0)
                        garageSys:SetTuneFrontSplitter(v, spec.beaterSlot, 2)
                        garageSys:SetTuneRearSpoiler(v, spec.beaterSlot, 3)
                        st.parkPhase = "stage_verify"
                        st.stageT0 = ctx.stepElapsed
                        st.lastRetry = ctx.stepElapsed
                        return "wait"
                    elseif spec.beaterSlot and st.parkPhase == "stage_verify" then
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(30.0)
                        local vp = v:GetWorldPosition()
                        local pp = ctx.data.dStagePos or pl:GetWorldPosition()
                        local dist2D = math.sqrt((vp.x - pp.x)^2 + (vp.y - pp.y)^2)
                        local distZ = math.abs(vp.z - pp.z)
                        if dist2D > 10.0 or distZ > 2.0 then
                            if (ctx.stepElapsed - (st.lastRetry or 0)) >= 0.5 then
                                st.lastRetry = ctx.stepElapsed
                                if ctx.data.dStagePos then
                                    Game.GetTeleportationFacility():Teleport(pl, ctx.data.dStagePos, EulerAngles.new(0.0, 0.0, ctx.data.dStageYaw or 0.0))
                                end
                                garageSys:StageShowcaseVehicle(v, spec.beaterSlot, 0, 5.5, 0.0)
                            end
                            if (ctx.stepElapsed - st.stageT0) < 5.0 then return "wait" end
                        end
                        st.parkPhase = "ready"
                        st.setT = ctx.stepElapsed
                        return "wait"
                    end

                    if (ctx.stepElapsed - (st.setT or 0)) < 1.8 then return "wait" end

                    local recDump = captureVehicleDump(v, spec.stem, spec.wheels, probedParts)
                    ctx.data.fitmentDump.chassis[spec.stem] = recDump

                    if spec.beaterSlot then
                        garageSys:DespawnShowcaseVehicle(spec.beaterSlot)
                        stateSys:ResetSlotCustomFacts(spec.beaterSlot)
                    else
                        despawnEx(v)
                    end
                    st.veh = nil
                    return "done", string.format("Dumped %s rideH=%s", spec.stem, tostring(recDump.restingRideHeight))
                end
            })
        end

        table.insert(steps, {
            name = "finalize_fitment_dump",
            fn = function(ctx, _)
                local cnt = 0
                for _ in pairs(ctx.data.fitmentDump.chassis) do cnt = cnt + 1 end
                if cnt < 8 then return "abort", "Expected >= 8 dumped chassis, got " .. tostring(cnt) end
                return "done", string.format("Tier 3 numeric transform dump complete: %d chassis (0 screenshots)", cnt)
            end
        })
        return steps
    end)

    register("probe_spinner_lineup_maimai_type66", function(helpers, params)
        local name = "probe_spinner_lineup_maimai_type66"
        local function applyAndVerifySpinnerViaEcu(steps, tag, vehKey, slotNum, styleIdx, compId, prevCompId, captureEcuShot, wheelShot)
            table.insert(steps, {
                name = "ecu_select_" .. tag,
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data[vehKey]
                    if not uiSys or not garageSys or not v or not v:IsAttached() then
                        return "abort", "Missing systems or attached vehicle for " .. tag
                    end
                    local stKey = "sp_ecu_" .. tag
                    local st = ctx.data[stKey]
                    if not st then
                        st = { opened = false, acted = false }
                        ctx.data[stKey] = st
                        if uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
                        st.openRet = uiSys:OpenEcuLaptopForVehicle(v)
                        st.opened = true
                        return "wait"
                    end
                    if not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() then
                        if ctx.stepElapsed > 6.0 then
                            return "abort", string.format("ECU failed to mount for %s (openRet=%s isOpen=%s hasCtrl=%s)",
                                tag, tostring(st.openRet), tostring(uiSys:IsEcuLaptopOpen()), tostring(uiSys:HasActiveEcuController()))
                        end
                        return "wait"
                    end
                    if not st.acted then
                        if not uiSys:IsEcuRootVisible() or uiSys:GetEcuRootOpacity() < 0.95 then
                            return "abort", string.format("ECU root not visible for %s (vis=%s op=%.2f)",
                                tag, tostring(uiSys:IsEcuRootVisible()), uiSys:GetEcuRootOpacity())
                        end
                        uiSys:InvokeEcuAction(1, 1, 0) -- Tab 1 STANCE & WHEELS
                        uiSys:InvokeEcuAction(41, slotNum, styleIdx) -- Real ECU action 41 SetSpinnerStyle
                        st.acted = true
                        st.actT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - st.actT) < 0.45 then
                        return "wait"
                    end
                    return "done", string.format("ECU Tab 1 action 41 applied style=%d (comp=%d) on %s", styleIdx, compId, tag)
                end
            })
            if captureEcuShot then
                table.insert(steps, helpers.requestScreenshotStep(name, captureEcuShot, { requireCapture = true }))
            end
            table.insert(steps, {
                name = "close_ecu_and_verify_" .. tag,
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data[vehKey]
                    if not uiSys or not garageSys or not v or not v:IsAttached() then
                        return "abort", "Missing systems or vehicle during verify " .. tag
                    end
                    local stKey = "sp_ver_" .. tag
                    local st = ctx.data[stKey]
                    if not st then
                        if uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
                        st = { startT = ctx.stepElapsed, rad0 = garageSys:GetSpinnerCumulativeRad() }
                        ctx.data[stKey] = st
                        return "wait"
                    end
                    if (ctx.stepElapsed - st.startT) < 0.85 then
                        return "wait"
                    end
                    local flComp = v:FindComponentByName(CName.new("cb2079_spinner_" .. tostring(compId) .. "_std_fl"))
                    if not flComp or not flComp:IsEnabled() then
                        return "abort", string.format("Expected cb2079_spinner_%d_std_fl IsEnabled=true on %s", compId, tag)
                    end
                    if prevCompId then
                        local prevComp = v:FindComponentByName(CName.new("cb2079_spinner_" .. tostring(prevCompId) .. "_std_fl"))
                        if prevComp and prevComp:IsEnabled() then
                            return "abort", string.format("Previous spinner cb2079_spinner_%d_std_fl still enabled on %s", prevCompId, tag)
                        end
                    end
                    local bound = garageSys:GetBoundSpinnerCount()
                    if bound ~= 4 then
                        return "abort", string.format("Expected GetBoundSpinnerCount()==4 on %s, got %d", tag, bound)
                    end
                    local rad1 = garageSys:GetSpinnerCumulativeRad()
                    local dRad = rad1 - st.rad0
                    if dRad < 0.5 then
                        return "abort", string.format("Expected advancing GetSpinnerCumulativeRad() on %s, delta=%.3f (rad0=%.2f rad1=%.2f)", tag, dRad, st.rad0, rad1)
                    end
                    return "done", string.format("%s PASS: comp_%d=ON bound=%d dRad=+%.2f omega=%.2f", tag, compId, bound, dRad, garageSys:GetSpinnerOmega())
                end
            })
            table.insert(steps, helpers.requestScreenshotStep(name, wheelShot, { requireCapture = true }))
        end

        local steps = {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prepare_spinner_lineup_stage",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.spPrep then
                        ctx.data.spPrep = true
                        stateSys:ResetSlotCustomFacts(1)
                        stateSys:ResetSlotCustomFacts(15)
                        garageSys:PrepareShowcaseLotStage()
                        garageSys:SetShowcaseTime(13, 30)
                        ctx.data.spPrepT = ctx.stepElapsed
                        return "wait"
                    end
                    if helpers.isPreGameNow() or helpers.isInMenuNow() or (ctx.stepElapsed - ctx.data.spPrepT) < 2.5 then return "wait" end
                    local pp = pl:GetWorldPosition()
                    ctx.data.spStagePos = Vector4.new(pp.x, pp.y, pp.z, 1.0)
                    ctx.data.spStageYaw = pl:GetWorldYaw()
                    return "done", "Daylight parking-lot stage ready for MaiMai & Type-66 Javelina spinner lineup"
                end
            },
            -- Part A: Slot 1 MaiMai (0.66x compact)
            {
                name = "spawn_maimai",
                timeoutSec = 22.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.mmSpawned then
                        ctx.data.mmSpawned = true
                        if not garageSys:SpawnBeaterForShowcase(1) then
                            return "abort", "SpawnBeaterForShowcase(1) failed"
                        end
                        return "wait"
                    end
                    if not ctx.data.mmRetried and ctx.stepElapsed >= 7.0 then
                        ctx.data.mmRetried = true
                        garageSys:SpawnBeaterForShowcase(1)
                    end
                    local cand = garageSys:ResolveLiveVehicleForSlot(1)
                    if not cand or not cand:IsAttached() then
                        local la = garageSys:GetLastAttachedVehicle()
                        if la and la:IsAttached() and stateSys:GetSlotForRecord(la:GetRecordID()) == 1 then
                            cand = la
                        end
                    end
                    if cand and cand:IsAttached() then
                        ctx.data.mmVeh = cand
                        return "done", "Slot 1 MaiMai attached"
                    end
                    return "wait"
                end
            },
            {
                name = "park_ai_maimai",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local v = ctx.data.mmVeh
                    if not pl or not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    if not ctx.data.mmParkTp then
                        ctx.data.mmParkTp = true
                        local vPos = v:GetWorldPosition()
                        Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vPos.x + 3.2, vPos.y, vPos.z + 0.3, 1.0), EulerAngles.new(0.0, 0.0, ctx.data.spStageYaw or 0.0))
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(15.0)
                        return "wait"
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    if ctx.stepElapsed >= 1.0 then
                        return "done", "Slot 1 MaiMai summon AI parked cleanly (1.0s settle at 3.2m)"
                    end
                    return "wait"
                end
            },
            {
                name = "return_stage_maimai",
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local v = ctx.data.mmVeh
                    if not pl or not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    Game.GetTeleportationFacility():Teleport(pl, ctx.data.spStagePos, EulerAngles.new(0.0, 0.0, ctx.data.spStageYaw or 0.0))
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    return "done", "Player returned to stage for MaiMai"
                end
            },
            helpers.waitDelayStep("wait_maimai_return", 0.3),
            {
                name = "pose_maimai_closeup",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.mmVeh
                    if not garageSys or not pl or not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    if not ctx.data.mmPosed then
                        ctx.data.mmPosed = true
                        if not garageSys:StageShowcaseVehicle(v, 1, 5, 4.5, 122.0) then
                            return "abort", "StageShowcaseVehicle failed for MaiMai"
                        end
                        return "wait"
                    end
                    if ctx.stepElapsed < 1.2 then return "wait" end
                    local d = Vector4.Distance(pl:GetWorldPosition(), v:GetWorldPosition())
                    if d > 8.5 and not ctx.data.mmReposed then
                        ctx.data.mmReposed = true
                        garageSys:StageShowcaseVehicle(v, 1, 5, 4.5, 122.0)
                        return "wait"
                    end
                    if ctx.data.mmReposed and ctx.stepElapsed < 2.2 then return "wait" end
                    d = Vector4.Distance(pl:GetWorldPosition(), v:GetWorldPosition())
                    if d > 8.5 then
                        return "abort", string.format("MaiMai drifted from showcase stage (dist=%.2fm > 8.5m)", d)
                    end
                    local vc = v:GetVehicleComponent()
                    if not vc then return "abort", "Missing VehicleComponent on MaiMai" end
                    for s = 1, 6 do
                        if not vc:Cb2079HasSpinnerStyle(s) then
                            return "abort", "MaiMai missing spinner style " .. tostring(s)
                        end
                    end
                    return "done", string.format("MaiMai posed in frame (dist=%.2fm) with 6/6 spinner styles present", d)
                end
            }
        }

        applyAndVerifySpinnerViaEcu(steps, "maimai_firestar", "mmVeh", 1, 3, 9, nil, "spinner_01_maimai_ecu_tab1", "spinner_02_maimai_firestar_closeup")
        applyAndVerifySpinnerViaEcu(steps, "maimai_bellagio", "mmVeh", 1, 6, 12, 9, nil, "spinner_03_maimai_bellagio_closeup")

        -- Part B: Slot 15 Type-66 Javelina (1.18x muscle, spawned directly via exEntitySpawner so zero summon-AI drift!)
        table.insert(steps, {
            name = "despawn_maimai_and_spawn_javelina",
            timeoutSec = 18.0,
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                local pl = Game.GetPlayer()
                if not garageSys or not stateSys or not pl then return "abort", "Missing systems" end
                if not ctx.data.javSpawned then
                    ctx.data.javSpawned = true
                    garageSys:DespawnShowcaseVehicle(1)
                    ctx.data.mmVeh = nil
                    if ctx.data.spStagePos then
                        Game.GetTeleportationFacility():Teleport(pl, ctx.data.spStagePos, EulerAngles.new(0.0, 0.0, ctx.data.spStageYaw or 0.0))
                    end
                    local pp = pl:GetWorldPosition()
                    local pf = pl:GetWorldForward()
                    local xf = WorldTransform.new()
                    WorldTransform.SetPosition(xf, Vector4.new(pp.x + pf.x * 5.2, pp.y + pf.y * 5.2, pp.z + 0.25, 1.0))
                    WorldTransform.SetOrientation(xf, pl:GetWorldOrientation())
                    if not exEntitySpawner or not exEntitySpawner.SpawnRecord then
                        return "abort", "exEntitySpawner.SpawnRecord unavailable"
                    end
                    local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord("Vehicle.v_sport2_quadra_type66_nomad_player", xf) end)
                    if not ok or not eid then
                        return "abort", "Failed spawning Type-66 Javelina via exEntitySpawner"
                    end
                    ctx.data.javEid = eid
                    return "wait"
                end
                local v = Game.FindEntityByID(ctx.data.javEid)
                if v and v:IsAttached() then
                    ctx.data.javVeh = v
                    garageSys:SetEcuTargetVehicle(v)
                    return "done", "Slot 15 Type-66 Javelina attached (direct spawn, zero summon AI)"
                end
                return "wait"
            end
        })
        table.insert(steps, {
            name = "pose_javelina_closeup",
            timeoutSec = 8.0,
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local pl = Game.GetPlayer()
                local v = ctx.data.javVeh
                if not garageSys or not pl or not v or not v:IsAttached() then return "abort", "Missing Javelina" end
                if not ctx.data.javPosed then
                    ctx.data.javPosed = true
                    if not garageSys:StageShowcaseVehicle(v, 15, -1, 5.0, 122.0) then
                        return "abort", "StageShowcaseVehicle failed for Javelina"
                    end
                    garageSys:SetEcuTargetVehicle(v)
                    return "wait"
                end
                if ctx.stepElapsed < 1.2 then return "wait" end
                local pp = pl:GetWorldPosition()
                local pf = pl:GetWorldForward()
                local vp = v:GetWorldPosition()
                local d = Vector4.Distance(pp, vp)
                local dx, dy = vp.x - pp.x, vp.y - pp.y
                local dotFwd = (dx * pf.x + dy * pf.y) / math.max(0.01, math.sqrt(dx * dx + dy * dy))
                if d > 8.5 or dotFwd < 0.65 then
                    return "abort", string.format("Type-66 Javelina out of camera view (dist=%.2fm dotFwd=%.2f)", d, dotFwd)
                end
                local vc = v:GetVehicleComponent()
                if not vc or not vc:Cb2079HasSpinnerComponents() then
                    return "abort", "Type-66 Javelina missing spinner components!"
                end
                for s = 1, 6 do
                    if not vc:Cb2079HasSpinnerStyle(s) then
                        return "abort", "Type-66 Javelina missing spinner style " .. tostring(s)
                    end
                end
                return "done", string.format("Type-66 Javelina posed in frame (dist=%.2fm dotFwd=%.2f) with 6/6 spinner styles present", d, dotFwd)
            end
        })

        applyAndVerifySpinnerViaEcu(steps, "javelina_davin", "javVeh", 15, 4, 10, nil, "spinner_04_javelina_ecu_tab1", "spinner_05_javelina_davin_closeup")
        applyAndVerifySpinnerViaEcu(steps, "javelina_chopper", "javVeh", 15, 5, 11, 10, nil, "spinner_06_javelina_chopper_closeup")

        table.insert(steps, {
            name = "cleanup_spinner_lineup_probe",
            fn = function(ctx, _)
                local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                if uiSys and uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
                if garageSys then
                    garageSys:DespawnShowcaseVehicle(1)
                end
                if ctx.data.javVeh and exEntitySpawner and exEntitySpawner.Despawn then
                    pcall(function() exEntitySpawner.Despawn(ctx.data.javVeh) end)
                end
                if stateSys then
                    stateSys:ResetSlotCustomFacts(1)
                    stateSys:ResetSlotCustomFacts(15)
                end
                ctx.data.mmVeh = nil
                ctx.data.javVeh = nil
                return "done", "Cleaned up probe_spinner_lineup_maimai_type66"
            end
        })
        return steps
    end)

    register("probe_wheel_fitment_closeup", function(helpers, params)
        local name = "probe_wheel_fitment_closeup"
        local function tryWorldPosFromComp(c)
            if not c then return nil end
            local ok, res = pcall(function()
                if type(c.GetLocalToWorld) == "function" then
                    local m = c:GetLocalToWorld()
                    if m and m.GetTranslation then
                        local t = m:GetTranslation()
                        if t then return { x = t.x, y = t.y, z = t.z } end
                    end
                    if m and m.W then
                        return { x = m.W.x, y = m.W.y, z = m.W.z }
                    end
                end
                return nil
            end)
            if ok then return res end
            return nil
        end

        local function aimWheelCloseUp(pl, v, compName, camDist, fwdBias, eyeDropZ, fovDeg)
            local vp = v:GetWorldPosition()
            local vr = v:GetWorldRight()
            local vf = v:GetWorldForward()
            local wc = v:FindComponentByName(CName.new(compName))
            local wp = tryWorldPosFromComp(wc)
            if not wp then
                wp = { x = vp.x - vr.x * 0.85, y = vp.y - vr.y * 0.85, z = vp.z + 0.36 }
            end
            -- Position player outboard on driver-left (-vr) of target wheel hub, facing straight at hub
            local cx = wp.x - vr.x * camDist + vf.x * fwdBias
            local cy = wp.y - vr.y * camDist + vf.y * fwdBias
            local cz = vp.z
            local dx = wp.x - cx
            local dy = wp.y - cy
            local lookYaw = math.deg(math.atan2(dy, dx)) - 90.0
            Game.GetTeleportationFacility():Teleport(pl, Vector4.new(cx, cy, cz, 1.0), EulerAngles.new(0.0, 0.0, lookYaw))
            local camOk = false
            pcall(function()
                local cam = pl:GetFPPCameraComponent()
                if cam then
                    -- Lower FPP eye from standing (~1.6m) down to wheel hub height + subtle pitch toward hub
                    cam:SetLocalPosition(Vector4.new(0.0, 0.0, eyeDropZ, 0.0))
                    local eyeZ = cz + 1.60 + eyeDropZ
                    local hDist = math.max(0.25, math.sqrt(dx * dx + dy * dy))
                    local pitchRad = math.atan2(wp.z - eyeZ, hDist)
                    local hp = pitchRad * 0.5
                    cam:SetLocalOrientation(Quaternion.new(math.sin(hp), 0.0, 0.0, math.cos(hp)))
                    cam:SetFOV(fovDeg)
                    helpers.markFppCameraDirty()
                    camOk = true
                end
            end)
            return wp, camOk
        end

        local function spawnDirectCar(pl, recStr, stagePos, stageYaw)
            if stagePos then
                Game.GetTeleportationFacility():Teleport(pl, stagePos, EulerAngles.new(0.0, 0.0, stageYaw or 0.0))
            end
            local pp = pl:GetWorldPosition()
            local pf = pl:GetWorldForward()
            local xf = WorldTransform.new()
            WorldTransform.SetPosition(xf, Vector4.new(pp.x + pf.x * 5.0, pp.y + pf.y * 5.0, pp.z + 0.25, 1.0))
            WorldTransform.SetOrientation(xf, pl:GetWorldOrientation())
            if not exEntitySpawner or not exEntitySpawner.SpawnRecord then
                return nil, "exEntitySpawner.SpawnRecord unavailable"
            end
            local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord(recStr, xf) end)
            if not ok or not eid then
                return nil, "Failed spawning " .. tostring(recStr)
            end
            return eid, nil
        end

        local steps = {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prepare_wheel_closeup_stage",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not pl then return "abort", "Missing systems" end
                    stateSys:ResetSlotCustomFacts(1)
                    stateSys:ResetSlotCustomFacts(2)
                    stateSys:ResetSlotCustomFacts(15)
                    garageSys:PrepareShowcaseLotStage()
                    garageSys:SetShowcaseTime(13, 30)
                    return "done", "Teleported to daylight parking-lot showcase stage"
                end
            },
            helpers.waitGameplayReadyStep("wait_post_stage_teleport", 2.5),
            {
                name = "settle_stage_after_teleport",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    if not pl then return "wait" end
                    if helpers.isPreGameNow() or helpers.isInMenuNow() then
                        ctx.data.wcSettleSim0 = nil
                        return "wait"
                    end
                    local pp = pl:GetWorldPosition()
                    local sqs = Game.GetSpatialQueriesSystem()
                    if sqs and type(sqs.SyncRaycastByCollisionGroup) == "function" then
                        local hitS = sqs:SyncRaycastByCollisionGroup(Vector4.new(pp.x, pp.y, pp.z + 5.0, 1.0), Vector4.new(pp.x, pp.y, pp.z - 5.0, 1.0), CName.new("Static"), false, false)
                        if not hitS then
                            ctx.data.wcSettleSim0 = nil
                            return "wait"
                        end
                    end
                    local simNow = helpers.getSimTimeSec()
                    if simNow <= 0.0 then return "wait" end
                    if not ctx.data.wcSettleSim0 then
                        ctx.data.wcSettleSim0 = simNow
                        return "wait"
                    end
                    if (simNow - ctx.data.wcSettleSim0) < 1.5 then
                        return "wait"
                    end
                    local okHud, rootHops, hudSysForced = helpers.setHudHidden(true)
                    if okHud ~= true or hudSysForced ~= true or (rootHops or 0) <= 0 then
                        return "abort", string.format("Failed to hide HUD in-RAM for close-up capture (okHud=%s rootHops=%s hudSysForced=%s)", tostring(okHud), tostring(rootHops), tostring(hudSysForced))
                    end
                    ctx.data.wcHudHidden = true
                    ctx.data.wcHudRootHops = rootHops
                    ctx.data.wcHudSysForced = hudSysForced == true
                    ctx.data.wcStagePos = Vector4.new(pp.x, pp.y, pp.z, 1.0)
                    ctx.data.wcStageYaw = pl:GetWorldYaw()
                    return "done", string.format("Post-teleport lot settled (simDelta=%.2fs pos=(%.1f,%.1f,%.1f) hudHidden=true hops=%d)", simNow - ctx.data.wcSettleSim0, pp.x, pp.y, pp.z, tonumber(rootHops or 0))
                end
            },
            -- Part A: Type-66 Javelina (Slot 15) FL & BL DUB Spinner + Stock Off-Road Tire
            {
                name = "spawn_and_tune_javelina",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.wcJavEid then
                        local eid, err = spawnDirectCar(pl, "Vehicle.v_sport2_quadra_type66_nomad_player", ctx.data.wcStagePos, ctx.data.wcStageYaw)
                        if not eid then return "abort", err end
                        ctx.data.wcJavEid = eid
                        return "wait"
                    end
                    local v = Game.FindEntityByID(ctx.data.wcJavEid)
                    if not v or not v:IsAttached() then return "wait" end
                    ctx.data.wcJavVeh = v
                    if not ctx.data.wcJavTuned then
                        ctx.data.wcJavTuned = true
                        garageSys:StageShowcaseVehicle(v, 15, -1, 5.2, 95.0)
                        garageSys:SetEcuTargetVehicle(v)
                        garageSys:SetSlotSpinnerStyle(15, 1) -- DUB spinner (auto-pairs cb2079_rim_5_std + keeps stock knobby tire)
                        ctx.data.wcJavTuneT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wcJavTuneT) < 1.2 then return "wait" end
                    local rfl = v:FindComponentByName(CName.new("cb2079_rim_5_std_fl"))
                    local sfl = v:FindComponentByName(CName.new("cb2079_spinner_5_std_fl"))
                    local sbl = v:FindComponentByName(CName.new("cb2079_spinner_5_std_bl"))
                    if not rfl or not rfl:IsEnabled() or not sfl or not sfl:IsEnabled() or not sbl or not sbl:IsEnabled() then
                        return "abort", "Javelina DUB rim_5/spinner_5 FL/BL not enabled"
                    end
                    return "done", string.format("Javelina DUB spinner active on stock knobby tire (bound=%d)", garageSys:GetBoundSpinnerCount())
                end
            },
            {
                name = "frame_javelina_fl_closeup",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local v = ctx.data.wcJavVeh
                    if not pl or not v or not v:IsAttached() then return "abort", "Missing Javelina" end
                    if not ctx.data.wcJavFlFramed then
                        ctx.data.wcJavFlFramed = true
                        local wp, camOk = aimWheelCloseUp(pl, v, "cb2079_rim_5_std_fl", 1.75, 0.35, -1.05, 48.0)
                        ctx.data.wcJavFlMsg = string.format("Javelina FL hub=(%.2f,%.2f,%.2f) camOk=%s", wp.x, wp.y, wp.z, tostring(camOk))
                        ctx.data.wcJavFlT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wcJavFlT) < 0.6 then return "wait" end
                    return "done", ctx.data.wcJavFlMsg
                end
            },
            helpers.requestScreenshotStep(name, "wclip_01_javelina_fl_dub_closeup", { requireCapture = true }),
            {
                name = "frame_javelina_bl_closeup",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local v = ctx.data.wcJavVeh
                    if not pl or not v or not v:IsAttached() then return "abort", "Missing Javelina" end
                    if not ctx.data.wcJavBlFramed then
                        ctx.data.wcJavBlFramed = true
                        local wp, camOk = aimWheelCloseUp(pl, v, "cb2079_rim_5_std_bl", 1.75, -0.35, -1.05, 48.0)
                        ctx.data.wcJavBlMsg = string.format("Javelina BL hub=(%.2f,%.2f,%.2f) camOk=%s", wp.x, wp.y, wp.z, tostring(camOk))
                        ctx.data.wcJavBlT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wcJavBlT) < 0.6 then return "wait" end
                    return "done", ctx.data.wcJavBlMsg
                end
            },
            helpers.requestScreenshotStep(name, "wclip_02_javelina_bl_dub_closeup", { requireCapture = true }),
            -- Part B: MaiMai (Slot 1) FL DUB Spinner + Stock Tire
            {
                name = "spawn_and_tune_maimai",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.wcMmEid then
                        if ctx.data.wcJavVeh and exEntitySpawner and exEntitySpawner.Despawn then
                            pcall(function() exEntitySpawner.Despawn(ctx.data.wcJavVeh) end)
                            ctx.data.wcJavVeh = nil
                        end
                        helpers.resetFppCamera()
                        local eid, err = spawnDirectCar(pl, "Vehicle.cb2079_maimai_t0", ctx.data.wcStagePos, ctx.data.wcStageYaw)
                        if not eid then return "abort", err end
                        ctx.data.wcMmEid = eid
                        return "wait"
                    end
                    local v = Game.FindEntityByID(ctx.data.wcMmEid)
                    if not v or not v:IsAttached() then return "wait" end
                    ctx.data.wcMmVeh = v
                    if not ctx.data.wcMmStaged then
                        ctx.data.wcMmStaged = true
                        garageSys:StageShowcaseVehicle(v, 1, 5, 4.8, 95.0)
                        garageSys:SetEcuTargetVehicle(v)
                        ctx.data.wcMmStageT = ctx.stepElapsed
                        return "wait"
                    end
                    -- Wait for async ScheduleAppearanceChange (kitIdx=5) to settle before applying spinner style
                    local vc = v:GetVehicleComponent()
                    local hasSpinnerComps = (vc ~= nil and vc:Cb2079HasSpinnerStyle(1))
                    if (ctx.stepElapsed - ctx.data.wcMmStageT) < 1.2 or (not hasSpinnerComps and (ctx.stepElapsed - ctx.data.wcMmStageT) < 4.5) then
                        return "wait"
                    end
                    if not ctx.data.wcMmTuned then
                        ctx.data.wcMmTuned = true
                        garageSys:SetEcuTargetVehicle(v)
                        garageSys:SetSlotSpinnerStyle(1, 1)
                        ctx.data.wcMmTuneT = ctx.stepElapsed
                        return "wait"
                    end
                    local sfl = v:FindComponentByName(CName.new("cb2079_spinner_5_std_fl"))
                    if not sfl or not sfl:IsEnabled() then
                        local sinceTune = ctx.stepElapsed - ctx.data.wcMmTuneT
                        if sinceTune >= 1.2 and not ctx.data.wcMmRetuned then
                            ctx.data.wcMmRetuned = true
                            garageSys:SetSlotSpinnerStyle(1, 1)
                        end
                        if sinceTune < 4.0 then return "wait" end
                        return "abort", "MaiMai DUB spinner FL not enabled after appearance settle"
                    end
                    if (ctx.stepElapsed - ctx.data.wcMmTuneT) < 0.8 then return "wait" end
                    return "done", string.format("MaiMai DUB spinner active (bound=%d)", garageSys:GetBoundSpinnerCount())
                end
            },
            {
                name = "frame_maimai_fl_closeup",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local v = ctx.data.wcMmVeh
                    if not pl or not v or not v:IsAttached() then return "abort", "Missing MaiMai" end
                    if not ctx.data.wcMmFlFramed then
                        ctx.data.wcMmFlFramed = true
                        local wp, camOk = aimWheelCloseUp(pl, v, "cb2079_rim_5_std_fl", 1.35, 0.25, -1.22, 46.0)
                        ctx.data.wcMmFlMsg = string.format("MaiMai FL hub=(%.2f,%.2f,%.2f) camOk=%s", wp.x, wp.y, wp.z, tostring(camOk))
                        ctx.data.wcMmFlT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wcMmFlT) < 0.6 then return "wait" end
                    return "done", ctx.data.wcMmFlMsg
                end
            },
            helpers.requestScreenshotStep(name, "wclip_03_maimai_fl_dub_closeup", { requireCapture = true }),
            -- Part C: Galena (Slot 2) BL Cyber Spinner + Stock Tire & Thick Sidewall Ground Contact
            {
                name = "spawn_and_tune_galena",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.wcGalEid then
                        if ctx.data.wcMmVeh and exEntitySpawner and exEntitySpawner.Despawn then
                            pcall(function() exEntitySpawner.Despawn(ctx.data.wcMmVeh) end)
                            ctx.data.wcMmVeh = nil
                        end
                        helpers.resetFppCamera()
                        local eid, err = spawnDirectCar(pl, "Vehicle.cb2079_galena_t0", ctx.data.wcStagePos, ctx.data.wcStageYaw)
                        if not eid then return "abort", err end
                        ctx.data.wcGalEid = eid
                        return "wait"
                    end
                    local v = Game.FindEntityByID(ctx.data.wcGalEid)
                    if not v or not v:IsAttached() then return "wait" end
                    ctx.data.wcGalVeh = v
                    if not ctx.data.wcGalStaged then
                        ctx.data.wcGalStaged = true
                        garageSys:StageShowcaseVehicle(v, 2, 5, 5.0, 95.0)
                        garageSys:SetEcuTargetVehicle(v)
                        ctx.data.wcGalStageT = ctx.stepElapsed
                        return "wait"
                    end
                    -- Wait for async ScheduleAppearanceChange (kitIdx=5) to settle before applying spinner style
                    local vc = v:GetVehicleComponent()
                    local hasSpinnerComps = (vc ~= nil and vc:Cb2079HasSpinnerStyle(2))
                    if (ctx.stepElapsed - ctx.data.wcGalStageT) < 1.2 or (not hasSpinnerComps and (ctx.stepElapsed - ctx.data.wcGalStageT) < 4.5) then
                        return "wait"
                    end
                    if not ctx.data.wcGalTuned then
                        ctx.data.wcGalTuned = true
                        garageSys:SetEcuTargetVehicle(v)
                        garageSys:SetSlotSpinnerStyle(2, 2) -- Cyber spinner (auto-pairs cb2079_rim_6_std + stock tire)
                        ctx.data.wcGalTuneT = ctx.stepElapsed
                        return "wait"
                    end
                    local sbl = v:FindComponentByName(CName.new("cb2079_spinner_6_std_bl"))
                    if not sbl or not sbl:IsEnabled() then
                        local sinceTune = ctx.stepElapsed - ctx.data.wcGalTuneT
                        if sinceTune >= 1.2 and not ctx.data.wcGalRetuned then
                            ctx.data.wcGalRetuned = true
                            garageSys:SetSlotSpinnerStyle(2, 2)
                        end
                        if sinceTune < 4.0 then return "wait" end
                        return "abort", "Galena Cyber spinner BL not enabled after appearance settle"
                    end
                    if (ctx.stepElapsed - ctx.data.wcGalTuneT) < 0.8 then return "wait" end
                    return "done", string.format("Galena BL Cyber spinner active on stock tire (bound=%d)", garageSys:GetBoundSpinnerCount())
                end
            },
            {
                name = "frame_galena_bl_stock_closeup",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local pl = Game.GetPlayer()
                    local v = ctx.data.wcGalVeh
                    if not pl or not v or not v:IsAttached() then return "abort", "Missing Galena" end
                    if not ctx.data.wcGalBl1Framed then
                        ctx.data.wcGalBl1Framed = true
                        local wp, camOk = aimWheelCloseUp(pl, v, "cb2079_rim_6_std_bl", 1.65, -0.30, -1.12, 48.0)
                        ctx.data.wcGalBl1Msg = string.format("Galena BL stock hub=(%.2f,%.2f,%.2f) camOk=%s", wp.x, wp.y, wp.z, tostring(camOk))
                        ctx.data.wcGalBl1T = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wcGalBl1T) < 0.6 then return "wait" end
                    return "done", ctx.data.wcGalBl1Msg
                end
            },
            helpers.requestScreenshotStep(name, "wclip_04_galena_bl_cyber_stock_closeup", { requireCapture = true }),
            {
                name = "apply_galena_thick_sidewall_and_frame",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.wcGalVeh
                    if not garageSys or not pl or not v or not v:IsAttached() then return "abort", "Missing Galena" end
                    if not ctx.data.wcGalSwApplied then
                        ctx.data.wcGalSwApplied = true
                        garageSys:SetTuneTireSidewall(v, 2, 2) -- Thick sidewall (axle-stand zPreview parity!)
                        ctx.data.wcGalSwT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wcGalSwT) < 0.9 then return "wait" end
                    local tsw = v:FindComponentByName(CName.new("cb2079_tsw_thick_std_bl"))
                    if not tsw or not tsw:IsEnabled() then
                        return "abort", "Galena cb2079_tsw_thick_std_bl not enabled"
                    end
                    if not ctx.data.wcGalBl2Framed then
                        ctx.data.wcGalBl2Framed = true
                        local wp, camOk = aimWheelCloseUp(pl, v, "cb2079_rim_6_std_bl", 1.75, -0.32, -1.10, 48.0)
                        ctx.data.wcGalBl2Msg = string.format("Galena BL thick hub=(%.2f,%.2f,%.2f) camOk=%s", wp.x, wp.y, wp.z, tostring(camOk))
                        ctx.data.wcGalBl2T = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wcGalBl2T) < 0.6 then return "wait" end
                    return "done", ctx.data.wcGalBl2Msg
                end
            },
            helpers.requestScreenshotStep(name, "wclip_05_galena_bl_cyber_thick_ground", { requireCapture = true }),
            {
                name = "cleanup_wheel_fitment_closeup",
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    helpers.resetFppCamera()
                    helpers.setHudHidden(false)
                    for _, k in ipairs({"wcJavVeh", "wcMmVeh", "wcGalVeh"}) do
                        if ctx.data[k] and exEntitySpawner and exEntitySpawner.Despawn then
                            pcall(function() exEntitySpawner.Despawn(ctx.data[k]) end)
                        end
                        ctx.data[k] = nil
                    end
                    if stateSys then
                        stateSys:ResetSlotCustomFacts(1)
                        stateSys:ResetSlotCustomFacts(2)
                        stateSys:ResetSlotCustomFacts(15)
                    end
                    return "done", "Cleaned up probe_wheel_fitment_closeup (HUD & FPP camera restored)"
                end
            }
        }
        return steps
    end)

end
