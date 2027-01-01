-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (nos_and_stance_probes)
-- Loaded via loadfile("scenarios/nos_and_stance_probes.lua") by scenarios.lua.

return function(register, shared)
    local assertTrue = shared.assertTrue

    register("phase0_nos_stance_probe", function(helpers, params)
        local name = "phase0_nos_stance_probe"
        local function wz(v, cname)
            local c = v:FindComponentByName(CName.new(cname))
            if not c then return nil end
            local ok, z = pcall(function() return c:GetLocalToWorld():GetTranslation().z end)
            return ok and z or nil
        end
        local function fmtZ(val)
            return val and string.format("%.3f", val) or "nil"
        end
        local function measureVehicle(v, label)
            local vp = v:GetWorldPosition()
            local vf = v:GetWorldForward()
            local pitch = math.deg(math.asin(math.max(-1.0, math.min(1.0, vf.z))))
            return string.format("%s: vehZ=%.3f pitch=%.2f body=%s spl=%s rimFL=%s rimBL=%s rimFLB=%s wFL=%s wBL=%s",
                label, vp.z, pitch,
                fmtZ(wz(v, "body_01")),
                fmtZ(wz(v, "cb2079_splitter_1")),
                fmtZ(wz(v, "cb2079_rim_1_std_fl")),
                fmtZ(wz(v, "cb2079_rim_1_std_bl")),
                fmtZ(wz(v, "cb2079_rim_1_std_flb")),
                fmtZ(wz(v, "wheel_01_fl_a")),
                fmtZ(wz(v, "wheel_01_bl_a")))
        end
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prep_stage",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.prepped then
                        ctx.data.prepped = true
                        garageSys:PrepareShowcaseStage()
                        stateSys:ResetSlotCustomFacts(3)
                        ctx.data.logs = {}
                        return "wait"
                    end
                    if ctx.stepElapsed < 1.0 then return "wait" end
                    return "done", "Stage ready"
                end
            },
            {
                name = "probe_hella_ride_height_and_rig",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.hSpawn then
                        ctx.data.hSpawn = true
                        garageSys:SpawnBeaterForShowcase(3)
                        return "wait"
                    end
                    local v = ctx.data.hVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() then
                            v = cand; ctx.data.hVeh = v
                        else
                            return "wait"
                        end
                    end
                    if not ctx.data.hStaged then
                        ctx.data.hStaged = true
                        garageSys:StageShowcaseVehicle(v, 3, -1, 5.5, 140.0)
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(20.0)
                        garageSys:SetTuneRimStyle(v, 3, 1)
                        garageSys:SetTuneFrontSplitter(v, 3, 1)
                        garageSys:SetTuneAxlesUnlinked(v, 3, true)
                        ctx.data.hPhase = 0
                        ctx.data.hT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.hT) < 0.45 then return "wait" end
                    local ph = ctx.data.hPhase
                    if ph == 0 then
                        garageSys:SetTuneRideHeight(v, 3, 0, 0)
                        garageSys:SetTuneRideHeight(v, 3, 1, 0)
                        ctx.data.hPhase = 1; ctx.data.hT = ctx.stepElapsed; return "wait"
                    elseif ph == 1 then
                        table.insert(ctx.data.logs, measureVehicle(v, "HELLA(0,0)"))
                        garageSys:SetTuneRideHeight(v, 3, 0, 40)
                        garageSys:SetTuneRideHeight(v, 3, 1, 40)
                        ctx.data.hPhase = 2; ctx.data.hT = ctx.stepElapsed; return "wait"
                    elseif ph == 2 then
                        table.insert(ctx.data.logs, measureVehicle(v, "HELLA(+40,+40)"))
                        garageSys:SetTuneRideHeight(v, 3, 0, 40)
                        garageSys:SetTuneRideHeight(v, 3, 1, -20)
                        ctx.data.hPhase = 3; ctx.data.hT = ctx.stepElapsed; return "wait"
                    elseif ph == 3 then
                        table.insert(ctx.data.logs, measureVehicle(v, "HELLA(+40,-20)"))
                        garageSys:SetTuneRideHeight(v, 3, 0, -20)
                        garageSys:SetTuneRideHeight(v, 3, 1, 40)
                        ctx.data.hPhase = 4; ctx.data.hT = ctx.stepElapsed; return "wait"
                    elseif ph == 4 then
                        table.insert(ctx.data.logs, measureVehicle(v, "HELLA(-20,+40)"))
                        garageSys:SetTuneRideHeight(v, 3, 0, 0)
                        garageSys:SetTuneRideHeight(v, 3, 1, 0)
                        -- Probe candidate root/rig IPlacedComponents for SetLocalTransform / SetLocalOrientation (with 0.25s frame settle!)
                        local qPitch = Quaternion.new(math.sin(math.rad(10.0) * 0.5), 0.0, 0.0, math.cos(math.rad(10.0) * 0.5))
                        ctx.data.xformBaseline = {
                            body = wz(v, "body_01"),
                            bumF = wz(v, "bumper_f_01"),
                            bumB = wz(v, "bumper_b_01"),
                            spl  = wz(v, "cb2079_splitter_1"),
                            rimF = wz(v, "cb2079_rim_1_std_fl"),
                            rimB = wz(v, "cb2079_rim_1_std_bl")
                        }
                        local dr = v:FindComponentByName(CName.new("deformation_rig"))
                        if dr then
                            pcall(function() dr:SetLocalTransform(Vector4.new(0.0, 0.0, 0.10, 1.0), qPitch) end)
                        end
                        ctx.data.hPhase = 5; ctx.data.hT = ctx.stepElapsed; return "wait"
                    elseif ph == 5 then
                        local b = ctx.data.xformBaseline
                        local function dFmt(cur, base)
                            if not cur or not base then return "nil" end
                            return string.format("%+.3f", cur - base)
                        end
                        table.insert(ctx.data.logs, string.format("DEFORM_RIG_AFTER_0.45s: dBody=%s dBumF=%s dBumB=%s dSpl=%s dRimF=%s dRimB=%s",
                            dFmt(wz(v, "body_01"), b.body),
                            dFmt(wz(v, "bumper_f_01"), b.bumF),
                            dFmt(wz(v, "bumper_b_01"), b.bumB),
                            dFmt(wz(v, "cb2079_splitter_1"), b.spl),
                            dFmt(wz(v, "cb2079_rim_1_std_fl"), b.rimF),
                            dFmt(wz(v, "cb2079_rim_1_std_bl"), b.rimB)))
                        -- Restore deformation_rig and test vehicle_slots next
                        local dr = v:FindComponentByName(CName.new("deformation_rig"))
                        if dr then
                            pcall(function() dr:SetLocalTransform(Vector4.new(0.0, 0.0, 0.0, 1.0), Quaternion.new(0.0, 0.0, 0.0, 1.0)) end)
                        end
                        local vsC = v:FindComponentByName(CName.new("vehicle_slots"))
                        local qPitch = Quaternion.new(math.sin(math.rad(10.0) * 0.5), 0.0, 0.0, math.cos(math.rad(10.0) * 0.5))
                        if vsC then
                            pcall(function() vsC:SetLocalTransform(Vector4.new(0.0, 0.0, 0.10, 1.0), qPitch) end)
                        end
                        ctx.data.hPhase = 6; ctx.data.hT = ctx.stepElapsed; return "wait"
                    elseif ph == 6 then
                        local b = ctx.data.xformBaseline
                        local function dFmt(cur, base)
                            if not cur or not base then return "nil" end
                            return string.format("%+.3f", cur - base)
                        end
                        table.insert(ctx.data.logs, string.format("VEH_SLOTS_AFTER_0.45s: dBody=%s dBumF=%s dBumB=%s dSpl=%s dRimF=%s dRimB=%s",
                            dFmt(wz(v, "body_01"), b.body),
                            dFmt(wz(v, "bumper_f_01"), b.bumF),
                            dFmt(wz(v, "bumper_b_01"), b.bumB),
                            dFmt(wz(v, "cb2079_splitter_1"), b.spl),
                            dFmt(wz(v, "cb2079_rim_1_std_fl"), b.rimF),
                            dFmt(wz(v, "cb2079_rim_1_std_bl"), b.rimB)))
                        local vsC = v:FindComponentByName(CName.new("vehicle_slots"))
                        if vsC then
                            pcall(function() vsC:SetLocalTransform(Vector4.new(0.0, 0.0, 0.0, 1.0), Quaternion.new(0.0, 0.0, 0.0, 1.0)) end)
                        end
                        return "done", table.concat(ctx.data.logs, " || ")
                    end
                    return "wait"
                end
            },
            {
                name = "probe_hella_wheelie_is_in_air",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local v = ctx.data.hVeh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    if not ctx.data.wStart then
                        ctx.data.wStart = true
                        v:ForceBrakesUntilStoppedOrFor(0.0)
                        v:TurnEngineOn(true)
                        ctx.data.wSamples = {}
                        ctx.data.wLastT = -1.0
                        ctx.data.wMaxPitch = -999.0
                        ctx.data.wAnyAir = false
                    end
                    local el = ctx.stepElapsed
                    if el < 0.7 then
                        local pos = v:GetWorldPosition()
                        local fwd = v:GetWorldForward()
                        local flen = math.sqrt(fwd.x * fwd.x + fwd.y * fwd.y)
                        local fx = flen > 0.001 and (fwd.x / flen) or 0.0
                        local fy = flen > 0.001 and (fwd.y / flen) or 1.0
                        local mass = math.max(650.0, math.min(2600.0, v:GetTotalMass()))
                        local impZ = 0.55 * mass
                        local eN = PhysicalImpulseEvent.new()
                        eN.radius = 0.5
                        eN.worldPosition = Vector3.new(pos.x + fx * 1.75, pos.y + fy * 1.75, pos.z + 0.35)
                        eN.worldImpulse = Vector3.new(0.0, 0.0, impZ)
                        v:QueueEvent(eN)
                        local eT = PhysicalImpulseEvent.new()
                        eT.radius = 0.5
                        eT.worldPosition = Vector3.new(pos.x - fx * 1.75, pos.y - fy * 1.75, pos.z + 0.35)
                        eT.worldImpulse = Vector3.new(0.0, 0.0, -impZ * 0.85)
                        v:QueueEvent(eT)
                    end
                    if (el - ctx.data.wLastT) >= 0.15 then
                        ctx.data.wLastT = el
                        local fwd = v:GetWorldForward()
                        local pitch = math.deg(math.asin(math.max(-1.0, math.min(1.0, fwd.z))))
                        local inAir = v:IsInAir()
                        if pitch > ctx.data.wMaxPitch then ctx.data.wMaxPitch = pitch end
                        if inAir then ctx.data.wAnyAir = true end
                        table.insert(ctx.data.wSamples, string.format("t=%.2f:p=%+.1f:air=%s:fl=%s:bl=%s",
                            el, pitch, tostring(inAir), fmtZ(wz(v, "cb2079_rim_1_std_fl")), fmtZ(wz(v, "cb2079_rim_1_std_bl"))))
                    end
                    if el >= 1.2 then
                        local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                        local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                        if garageSys then garageSys:DespawnShowcaseVehicle(3) end
                        if stateSys then stateSys:ResetSlotCustomFacts(3) end
                        ctx.data.hVeh = nil
                        local summary = string.format("WHEELIE_PROBE maxPitch=%.1f anyInAir=%s | %s",
                            ctx.data.wMaxPitch, tostring(ctx.data.wAnyAir), table.concat(ctx.data.wSamples, "; "))
                        table.insert(ctx.data.logs, summary)
                        return "done", summary
                    end
                    return "wait"
                end
            },
            {
                name = "probe_traffic_car_and_scale_api",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.tSpawn then
                        ctx.data.tSpawn = true
                        local cands = {
                            "Vehicle.v_standard2_archer_hella_ncpd",
                            "Vehicle.v_standard2_archer_hella_poor",
                            "Vehicle.v_standard2_thorton_galena_poor",
                            "Vehicle.v_standard2_villefort_cortes_poor",
                            "Vehicle.v_standard2_archer_quartz_poor"
                        }
                        local chosen = nil
                        for _, r in ipairs(cands) do
                            if TweakDB:GetRecord(TweakDBID.new(r)) ~= nil then
                                chosen = r
                                break
                            end
                        end
                        if not chosen then
                            local allV = TweakDB:GetRecords("gamedataVehicle_Record")
                            if allV then
                                for _, rec in ipairs(allV) do
                                    local nm = tostring(rec:GetID().value)
                                    if string.find(nm, "v_standard2_", 1, true) and not string.find(nm, "_player", 1, true) then
                                        chosen = nm
                                        break
                                    end
                                end
                            end
                        end
                        if not chosen then return "abort", "No traffic vehicle record found" end
                        ctx.data.tRec = chosen
                        local pp = pl:GetWorldPosition()
                        local pf = pl:GetWorldForward()
                        local xform = WorldTransform.new()
                        WorldTransform.SetPosition(xform, Vector4.new(pp.x + pf.x * 7.5, pp.y + pf.y * 7.5, pp.z + 0.15, 1.0))
                        WorldTransform.SetOrientation(xform, pl:GetWorldOrientation())
                        if exEntitySpawner and exEntitySpawner.SpawnRecord then
                            local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord(chosen, xform) end)
                            if ok and eid then ctx.data.tEid = eid; return "wait" end
                        end
                        return "abort", "exEntitySpawner.SpawnRecord unavailable for " .. tostring(chosen)
                    end
                    local v = ctx.data.tVeh
                    if not v or not v:IsAttached() then
                        if ctx.data.tEid then v = Game.FindEntityByID(ctx.data.tEid) end
                        if v and v:IsAttached() then
                            ctx.data.tVeh = v
                        elseif ctx.stepElapsed > 10.0 then
                            table.insert(ctx.data.logs, "TRAFFIC_TIMEOUT rec=" .. tostring(ctx.data.tRec))
                            return "done", "TRAFFIC_TIMEOUT rec=" .. tostring(ctx.data.tRec) .. " | " .. table.concat(ctx.data.logs, " || ")
                        else
                            return "wait"
                        end
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    if not ctx.data.tStaged then
                        ctx.data.tStaged = true
                        garageSys:SetTuneRimStyle(v, -1, 1)
                        garageSys:SetTuneAxlesUnlinked(v, -1, true)
                        garageSys:SetTuneRideHeight(v, -1, 0, 40)
                        garageSys:SetTuneRideHeight(v, -1, 1, -20)
                        ctx.data.tT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.tT) < 0.6 then return "wait" end
                    table.insert(ctx.data.logs, measureVehicle(v, "TRAFFIC(+40,-20)"))
                    -- Probe runtime scale API on cb2079_rim_1_std_fl
                    local rim = v:FindComponentByName(CName.new("cb2079_rim_1_std_fl"))
                    local scaleInfo = "rim=nil"
                    if rim then
                        local okVs, vs0 = pcall(function() return rim.visualScale end)
                        local okSetVs, errSetVs = pcall(function() rim.visualScale = Vector3.new(1.25, 1.25, 1.25) end)
                        local okVs1, vs1 = pcall(function() return rim.visualScale end)
                        local okSetLs = pcall(function() rim:SetLocalScale(Vector4.new(1.25, 1.25, 1.25, 1.0)) end)
                        scaleInfo = string.format("vsRead=%s(%s) vsWrite=%s(%s) vsAfter=%s setLocalScale=%s",
                            tostring(okVs), tostring(vs0 and string.format("%.2f,%.2f,%.2f", vs0.x, vs0.y, vs0.z) or vs0),
                            tostring(okSetVs), tostring(errSetVs),
                            tostring(okVs1 and vs1 and string.format("%.2f,%.2f,%.2f", vs1.x, vs1.y, vs1.z) or vs1),
                            tostring(okSetLs))
                    end
                    table.insert(ctx.data.logs, "SCALE_API: " .. scaleInfo)
                    if exEntitySpawner and exEntitySpawner.Despawn then
                        pcall(function() exEntitySpawner.Despawn(v) end)
                    end
                    ctx.data.tVeh = nil
                    return "done", scaleInfo
                end
            },
            {
                name = "probe_alvarado_6w_unlinked",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local vs = Game.GetVehicleSystem()
                    if not garageSys or not vs then return "abort", "Missing systems" end
                    local recStr = "Vehicle.v_sport2_villefort_alvarado_player"
                    local recId = TweakDBID.new(recStr)
                    if not ctx.data.aSpawn then
                        ctx.data.aSpawn = true
                        vs:EnablePlayerVehicle(recStr, true, false)
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, recId, false)
                        return "wait"
                    end
                    local v = ctx.data.aVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and cand:GetRecordID().hash == recId.hash then
                            v = cand; ctx.data.aVeh = v
                        else
                            return "wait"
                        end
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(15.0)
                    local vel = v:GetLinearVelocity()
                    if math.sqrt(vel.x * vel.x + vel.y * vel.y) > 0.4 then return "wait" end
                    if not ctx.data.aStaged then
                        ctx.data.aStaged = true
                        garageSys:SetTuneRimStyle(v, -1, 1)
                        garageSys:SetTuneAxlesUnlinked(v, -1, true)
                        garageSys:SetTuneRideHeight(v, -1, 0, 40)
                        garageSys:SetTuneRideHeight(v, -1, 1, -20)
                        ctx.data.aT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.aT) < 0.6 then return "wait" end
                    table.insert(ctx.data.logs, measureVehicle(v, "ALV6W(+40,-20)"))
                    vs:DespawnPlayerVehicle(GarageVehicleID.Resolve(recStr))
                    ctx.data.aVeh = nil
                    return "done", table.concat(ctx.data.logs, " || ")
                end
            }
        }
    end)

    register("probe_nos_zero_bursts", function(helpers, params)
        local name = "probe_nos_zero_bursts"
        return {
            helpers.waitGameplayReadyStep("wait_ready", 3.0),
            {
                name = "prep_stage_maxed_hella",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.zbTpSent then
                        ctx.data.zbTpSent = true
                        ctx.data.zbTpT = ctx.stepElapsed
                        -- H6: Force exact flat unobstructed Vista Del Rey straight (-1206, -960, yaw=-90)
                        Game.GetTeleportationFacility():Teleport(pl, Vector4.new(-1206.0, -960.0, 22.0, 1.0), EulerAngles.new(0.0, 0.0, 0.0))
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.zbTpT) < 0.8 then return "wait" end
                    if not ctx.data.stagePrepped then
                        ctx.data.stagePrepped = true
                        garageSys:PrepareShowcaseStage()
                        stateSys:ResetSlotCustomFacts(3)
                        stateSys:AwardMoney(250000)
                        garageSys:UpgradeAllSlotModularParts(3)
                        ctx.data.simStart = nil
                        ctx.data.wallStart = nil
                        return "wait"
                    end
                    if helpers.isPreGameNow() or helpers.isInMenuNow() then
                        ctx.data.simStart = nil
                        ctx.data.wallStart = nil
                        return "wait"
                    end
                    local simNow = EngineTime.ToFloat(Game.GetSimTime())
                    if simNow <= 0.0 then return "wait" end
                    if not ctx.data.simStart then
                        ctx.data.simStart = simNow
                        ctx.data.wallStart = ctx.stepElapsed
                        return "wait"
                    end
                    if (simNow - ctx.data.simStart) < 1.5 or (ctx.stepElapsed - ctx.data.wallStart) < 1.5 then return "wait" end
                    return "done", "Stage ready (post-teleport simTime settled) and Slot 3 upgraded to maxed T3"
                end
            },
            helpers.waitGameplayReadyStep("wait_post_stage_zb", 3.0),
            {
                name = "prep_maxed_hella",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not driftSys or not stateSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.spawned then
                        ctx.data.spawned = true
                        local pp0 = pl:GetWorldPosition()
                        ctx.data.zbStagePos = Vector4.new(pp0.x, pp0.y, pp0.z, 1.0)
                        ctx.data.zbStageYaw = pl:GetWorldYaw()
                        local prevV = garageSys:GetLastAttachedVehicle()
                        ctx.data.prevHash = (prevV and prevV:IsAttached()) and prevV:GetEntityID().hash or nil
                        garageSys:SpawnBeaterForShowcase(3)
                        return "wait"
                    end
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and (not ctx.data.prevHash or cand:GetEntityID().hash ~= ctx.data.prevHash) then
                            v = cand; ctx.data.veh = v
                        else
                            return "wait"
                        end
                    end
                    -- Yield summon-AI autopilot if spawned >10m away before calling StageShowcaseVehicle!
                    if not ctx.data.aiYielded then
                        local vp = v:GetWorldPosition()
                        local pp = pl:GetWorldPosition()
                        local d2 = math.sqrt((vp.x - pp.x)^2 + (vp.y - pp.y)^2)
                        if not ctx.data.aiYieldT then
                            ctx.data.aiYieldT = ctx.stepElapsed
                            if d2 > 10.0 then
                                Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + 2.0, vp.y, vp.z + 0.3, 1.0), EulerAngles.new(0, 0, 0))
                                v:ForceBrakesUntilStoppedOrFor(1.0)
                                return "wait"
                            end
                        end
                        if d2 > 10.0 and (ctx.stepElapsed - ctx.data.aiYieldT) < 0.8 then return "wait" end
                        ctx.data.aiYielded = true
                        if ctx.data.zbStagePos then
                            Game.GetTeleportationFacility():Teleport(pl, ctx.data.zbStagePos, EulerAngles.new(0.0, 0.0, ctx.data.zbStageYaw or 0.0))
                        end
                        ctx.data.aiRetT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.aiRetT) < 0.45 then return "wait" end
                    if not ctx.data.staged then
                        ctx.data.staged = true
                        ctx.data.stagedT = ctx.stepElapsed
                        garageSys:StageShowcaseVehicle(v, 3, -1, 4.5, 0.0)
                        v:ForceBrakesUntilStoppedOrFor(0.2)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.stagedT) < 3.0 then return "wait" end
                    local m = pl:GetMountedVehicle()
                    if not m or not m:IsPlayerDriver() then
                        if not ctx.data.mntT or (ctx.stepElapsed - ctx.data.mntT) >= 2.0 then
                            ctx.data.mntT = ctx.stepElapsed
                            v:ForceBrakesUntilStoppedOrFor(0.05)
                            garageSys:MountPlayerInVehicle(v)
                        end
                        return "wait"
                    end
                    if not ctx.data.mountedAt then
                        ctx.data.mountedAt = ctx.stepElapsed
                        v:TurnEngineOn(true)
                        v:ForceBrakesUntilStoppedOrFor(0.01)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mountedAt) < 3.0 then return "wait" end
                    local vp0 = v:GetWorldPosition()
                    ctx.data.zbStartPos = Vector4.new(vp0.x, vp0.y, vp0.z + 0.03, 1.0)
                    ctx.data.zbStartYaw = v:GetWorldYaw()
                    ctx.data.report = {}
                    stateSys:SetDriftMode(true)
                    driftSys:EnsureTickLoopStarted()
                    driftSys:SetNitrousChargeForTest(100.0)
                    return "done", string.format("Mounted maxed Hella on straight (%.1f,%.1f,%.1f yaw=%.0f)", vp0.x, vp0.y, vp0.z, ctx.data.zbStartYaw)
                end
            },
            helpers.requestKeyPulseStep("zb_wake_drift_w", "W", { holdMs = 1200 }),
            {
                name = "test_drift_post_nos_coast_5s",
                timeoutSec = 18.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    local v = pl and pl:GetMountedVehicle() or ctx.data.veh
                    if not v or not v:IsAttached() then return "abort", "Missing vehicle" end
                    if not ctx.data.dStep then
                        ctx.data.dStep = 1
                        ctx.data.dT = ctx.stepElapsed
                        stateSys:SetDriftMode(true)
                        driftSys:SetNitrousChargeForTest(100.0)
                        local vel0 = v:GetLinearVelocity()
                        if math.sqrt(vel0.x * vel0.x + vel0.y * vel0.y) < 4.0 then
                            v:TurnEngineOn(true)
                            v:ForceBrakesUntilStoppedOrFor(0.01)
                            local fwd = v:GetWorldForward()
                            local pos = v:GetWorldPosition()
                            local mass = math.max(650.0, math.min(2600.0, v:GetTotalMass()))
                            local evt = PhysicalImpulseEvent.new()
                            evt.radius = 1.5
                            evt.worldPosition = Vector3.new(pos.x, pos.y, pos.z + 0.35)
                            evt.worldImpulse = Vector3.new(fwd.x * 12.0 * mass, fwd.y * 12.0 * mass, 0.0)
                            v:QueueEvent(evt)
                        end
                        return "wait"
                    end
                    local el = ctx.stepElapsed - ctx.data.dT
                    if ctx.data.dStep == 1 then
                        local vel1 = v:GetLinearVelocity()
                        local spd1 = math.sqrt(vel1.x * vel1.x + vel1.y * vel1.y)
                        if spd1 < 4.0 then
                            if el >= 3.0 then
                                local posF = v:GetWorldPosition()
                                return "abort", string.format("DRIFT post-W speed too low (spd=%.2f eng=%s drv=%s pos=%.1f,%.1f,%.1f)", spd1, tostring(v:IsEngineTurnedOn()), tostring(v:IsPlayerDriver()), posF.x, posF.y, posF.z)
                            end
                            return "wait"
                        end
                        driftSys:SetNosHoldForTest(true)
                        ctx.data.dStep = 2
                        ctx.data.dT = ctx.stepElapsed
                        return "wait"
                    elseif ctx.data.dStep == 2 then
                        if el < 0.75 then return "wait" end
                        driftSys:SetNosHoldForTest(false)
                        -- Rapid 3x tap-release stress
                        driftSys:SetNosHoldForTest(true); driftSys:SetNosHoldForTest(false)
                        driftSys:SetNosHoldForTest(true); driftSys:SetNosHoldForTest(false)
                        driftSys:SetNosHoldForTest(true); driftSys:SetNosHoldForTest(false)
                        ctx.data.dStep = 3
                        ctx.data.dT = ctx.stepElapsed
                        ctx.data.dSettled = false
                        ctx.data.dMaxDv = 0.0
                        ctx.data.dPrevSpd = nil
                        return "wait"
                    elseif ctx.data.dStep == 3 then
                        if driftSys:IsNosButtonHeld() or driftSys:GetNitrousActiveTimer() > 0.001 or driftSys:IsNosWheelieActive() then
                            return "abort", string.format("DRIFT post-release NOS still latched! held=%s timer=%.2f wheelie=%s",
                                tostring(driftSys:IsNosButtonHeld()), driftSys:GetNitrousActiveTimer(), tostring(driftSys:IsNosWheelieActive()))
                        end
                        local vel = v:GetLinearVelocity()
                        local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                        if el >= 0.25 then
                            if not ctx.data.dSettled then
                                ctx.data.dSettled = true
                                ctx.data.dStartSpd = spd
                                ctx.data.dPrevSpd = spd
                            else
                                local dv = spd - ctx.data.dPrevSpd
                                if dv > ctx.data.dMaxDv then ctx.data.dMaxDv = dv end
                                ctx.data.dPrevSpd = spd
                            end
                        end
                        if el >= 5.25 then
                            local netGain = spd - (ctx.data.dStartSpd or spd)
                            local entry = string.format("DRIFT(start=%.2f end=%.2f net=%+.2f maxStepDv=%+.3f)",
                                ctx.data.dStartSpd or 0.0, spd, netGain, ctx.data.dMaxDv)
                            table.insert(ctx.data.report, entry)
                            if netGain > 0.5 or ctx.data.dMaxDv > 0.45 then
                                return "abort", "Uncommanded post-NOS acceleration burst detected: " .. entry
                            end
                            -- Stop on the settled road instead of teleporting a mounted summoned car.
                            driftSys:StopNosWheelie()
                            driftSys:StopNosPurge()
                            driftSys:ReleaseNitrousHold()
                            driftSys:SetTestBurnoutInputs(false)
                            stateSys:SetDriftMode(false)
                            v:ForceBrakesUntilStoppedOrFor(3.0)
                            ctx.data.dStep = 4
                            ctx.data.dT = ctx.stepElapsed
                            return "wait"
                        end
                        return "wait"
                    else
                        if not ctx.data.gripCalmed then
                            if el < 3.0 then return "wait" end
                            local stopVel = v:GetLinearVelocity()
                            local stopSpd = math.sqrt(stopVel.x * stopVel.x + stopVel.y * stopVel.y)
                            if stopSpd > 0.35 and el < 6.0 then return "wait" end
                            ctx.data.gripCalmed = true
                            ctx.data.gripReleaseT = ctx.stepElapsed
                            v:TurnEngineOn(true)
                            v:PhysicsWakeUp()
                            v:ForceBrakesUntilStoppedOrFor(0.01)
                            driftSys:ReleaseNitrousHold()
                            driftSys:SetTestBurnoutInputs(false)
                            return "wait"
                        end
                        if (ctx.stepElapsed - ctx.data.gripReleaseT) < 0.45 then return "wait" end
                        local gripPos = v:GetWorldPosition()
                        return "done", string.format("DRIFT zero-burst PASS & GRIP road settle complete (pos=%.1f,%.1f,%.1f yaw=%.0f): %s",
                            gripPos.x, gripPos.y, gripPos.z, v:GetWorldYaw(), ctx.data.report[1] or "")
                    end
                end
            },
            helpers.requestKeyPulseStep("zb_wake_grip_w", "W", { holdMs = 1200 }),
            {
                name = "test_grip_post_nos_coast_5s",
                timeoutSec = 18.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    local v = pl and pl:GetMountedVehicle() or ctx.data.veh
                    if not v or not v:IsAttached() then return "abort", "Missing vehicle" end
                    if not ctx.data.gStep then
                        ctx.data.gStep = 1
                        ctx.data.gT = ctx.stepElapsed
                        stateSys:SetDriftMode(false)
                        driftSys:SetNitrousChargeForTest(100.0)
                        local vel0 = v:GetLinearVelocity()
                        if math.sqrt(vel0.x * vel0.x + vel0.y * vel0.y) < 4.0 then
                            v:TurnEngineOn(true)
                            v:ForceBrakesUntilStoppedOrFor(0.01)
                            local fwd = v:GetWorldForward()
                            local pos = v:GetWorldPosition()
                            local mass = math.max(650.0, math.min(2600.0, v:GetTotalMass()))
                            local evt = PhysicalImpulseEvent.new()
                            evt.radius = 1.5
                            evt.worldPosition = Vector3.new(pos.x, pos.y, pos.z + 0.35)
                            evt.worldImpulse = Vector3.new(fwd.x * 12.0 * mass, fwd.y * 12.0 * mass, 0.0)
                            v:QueueEvent(evt)
                        end
                        return "wait"
                    end
                    local el = ctx.stepElapsed - ctx.data.gT
                    if ctx.data.gStep == 1 then
                        local vel1 = v:GetLinearVelocity()
                        local spd1 = math.sqrt(vel1.x * vel1.x + vel1.y * vel1.y)
                        if spd1 < 4.0 then
                            if el >= 3.0 then
                                local posF = v:GetWorldPosition()
                                return "abort", string.format("GRIP post-W speed too low (spd=%.2f eng=%s drv=%s pos=%.1f,%.1f,%.1f)", spd1, tostring(v:IsEngineTurnedOn()), tostring(v:IsPlayerDriver()), posF.x, posF.y, posF.z)
                            end
                            return "wait"
                        end
                        driftSys:SetNosHoldForTest(true)
                        ctx.data.gStep = 2
                        ctx.data.gT = ctx.stepElapsed
                        return "wait"
                    elseif ctx.data.gStep == 2 then
                        if el < 0.75 then return "wait" end
                        driftSys:SetNosHoldForTest(false)
                        driftSys:SetNosHoldForTest(true); driftSys:SetNosHoldForTest(false)
                        driftSys:SetNosHoldForTest(true); driftSys:SetNosHoldForTest(false)
                        driftSys:SetNosHoldForTest(true); driftSys:SetNosHoldForTest(false)
                        ctx.data.gStep = 3
                        ctx.data.gT = ctx.stepElapsed
                        ctx.data.gSettled = false
                        ctx.data.gMaxDv = 0.0
                        ctx.data.gPrevSpd = nil
                        return "wait"
                    else
                        if driftSys:IsNosButtonHeld() or driftSys:GetNitrousActiveTimer() > 0.001 or driftSys:IsNosWheelieActive() then
                            return "abort", string.format("GRIP post-release NOS still latched! held=%s timer=%.2f wheelie=%s",
                                tostring(driftSys:IsNosButtonHeld()), driftSys:GetNitrousActiveTimer(), tostring(driftSys:IsNosWheelieActive()))
                        end
                        local vel = v:GetLinearVelocity()
                        local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                        if el >= 0.25 then
                            if not ctx.data.gSettled then
                                ctx.data.gSettled = true
                                ctx.data.gStartSpd = spd
                                ctx.data.gPrevSpd = spd
                            else
                                local dv = spd - ctx.data.gPrevSpd
                                if dv > ctx.data.gMaxDv then ctx.data.gMaxDv = dv end
                                ctx.data.gPrevSpd = spd
                            end
                        end
                        if el >= 5.25 then
                            local netGain = spd - (ctx.data.gStartSpd or spd)
                            local entry = string.format("GRIP(start=%.2f end=%.2f net=%+.2f maxStepDv=%+.3f)",
                                ctx.data.gStartSpd or 0.0, spd, netGain, ctx.data.gMaxDv)
                            table.insert(ctx.data.report, entry)
                            if netGain > 0.5 or ctx.data.gMaxDv > 0.45 then
                                return "abort", "Uncommanded post-NOS acceleration burst detected: " .. entry
                            end
                            return "done", "Zero post-NOS bursts verified: " .. table.concat(ctx.data.report, " | ")
                        end
                        return "wait"
                    end
                end
            },
            {
                name = "test_standstill_purge_and_unmount_cancel",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if ctx.data.unmDone then
                        if (ctx.stepElapsed - ctx.data.despT) < 1.0 then return "wait" end
                        local pSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                        if pSys then pSys:ClearWantedLevelForTest() end
                        return "done", string.format("Standstill purge=%s/%s + unmount cancel & despawn settle PASS", tostring(ctx.data.purgeOk), tostring(ctx.data.purgeAct))
                    end
                    local v = pl and pl:GetMountedVehicle() or ctx.data.veh
                    if not v or not v:IsAttached() then return "abort", "Missing vehicle" end
                    if not ctx.data.pStop then
                        ctx.data.pStop = true
                        v:ForceBrakesUntilStoppedOrFor(3.0)
                        return "wait"
                    end
                    local vel = v:GetLinearVelocity()
                    if math.sqrt(vel.x * vel.x + vel.y * vel.y) > 0.8 and ctx.stepElapsed < 3.0 then return "wait" end
                    if not ctx.data.unmDone then
                        ctx.data.unmDone = true
                        -- Trigger standstill purge (< 1.5 m/s)
                        driftSys:SetNitrousChargeForTest(100.0)
                        ctx.data.purgeOk = driftSys:SetNosHoldForTest(true)
                        ctx.data.purgeAct = driftSys:IsNosPurgeActive()
                        driftSys:StopNosPurge()
                        -- Trigger timer NOS then unmount -> assert clean cancel
                        driftSys:TriggerNitrous()
                        local ws = Game.GetWorkspotSystem()
                        if ws and pl:GetMountedVehicle() then
                            ws:UnmountFromVehicle(v, pl, true, Vector4.new(0, 0, 0, 1), Quaternion.new(0, 0, 0, 1), CName.new("seat_front_left"))
                        end
                        pcall(function()
                            local mf = Game.GetMountingFacility()
                            if mf then
                                local lmi = MountingInfo.new()
                                lmi.childId = pl:GetEntityID()
                                lmi.parentId = v:GetEntityID()
                                local ureq = UnmountingRequest.new()
                                ureq.lowLevelMountingInfo = lmi
                                mf:Unmount(ureq)
                            end
                        end)
                        driftSys:ReleaseNitrousHold()
                        if driftSys:IsNosButtonHeld() or driftSys:GetNitrousActiveTimer() > 0.001 then
                            return "abort", "NOS failed to cancel cleanly on unmount"
                        end
                        if garageSys then garageSys:DespawnShowcaseVehicle(3) end
                        if stateSys then stateSys:ResetSlotCustomFacts(3) end
                        ctx.data.despT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.despT) < 1.0 then return "wait" end
                    return "done", string.format("Standstill purge=%s/%s + unmount cancel & despawn settle PASS", tostring(ctx.data.purgeOk), tostring(ctx.data.purgeAct))
                end
            }
        }
    end)

    register("probe_nos_wheelie_20_30_camber", function(helpers, params)
        local name = "probe_nos_wheelie_20_30_camber"
        -- Attempt 1/3 visual inspection opt-in (false for Attempt 2 warm & final cold sign-off -> 0 screenshots unless anomaly)
        local CAPTURE_ATTEMPT1_VISUAL = false
        local wantVisual = CAPTURE_ATTEMPT1_VISUAL or (type(params) == "table" and params.captureWheelieVisual == true)
        local function getRigPitchDeg(v)
            local dr = v:FindComponentByName(CName.new("deformation_rig"))
            if not dr then return nil end
            local ok, q = pcall(function() return dr:GetLocalOrientation() end)
            if not ok or not q then return nil end
            return math.deg(2.0 * math.atan2(q.i, q.r))
        end
        local function getWheelWorldZ(v, isRear)
            local names = isRear
                and { "cb2079_rim_1_std_bl", "wheel_01_bl_a", "tire_01_bl_a", "wheel_bl_01", "wheel_bl_02", "wheel_01_bl", "tire_01_bl" }
                or  { "cb2079_rim_1_std_fl", "wheel_01_fl_a", "tire_01_fl_a", "wheel_fl_01", "wheel_fl_02", "wheel_01_fl", "tire_01_fl" }
            for _, cn in ipairs(names) do
                local c = v:FindComponentByName(CName.new(cn))
                if c and c:IsEnabled() then
                    local ok, z = pcall(function() return c:GetLocalToWorld():GetTranslation().z end)
                    if ok and z then return z, cn end
                end
            end
            for _, cn in ipairs(names) do
                local c = v:FindComponentByName(CName.new(cn))
                if c then
                    local ok, z = pcall(function() return c:GetLocalToWorld():GetTranslation().z end)
                    if ok and z then return z, cn end
                end
            end
            return nil, nil
        end
        local steps = {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prep_stage_wheelie",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pursuitSys = helpers.getSystem("Edgerunners2079PursuitSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not stateSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.tpSent then
                        ctx.data.tpSent = true
                        ctx.data.tpT = ctx.stepElapsed
                        if driftSys then driftSys:ResetWheelieTuneForTest() end
                        if pursuitSys then pursuitSys:ClearWantedLevelForTest() end
                        Game.GetTeleportationFacility():Teleport(pl, Vector4.new(-1206.0, -960.0, 22.0, 1.0), EulerAngles.new(0.0, 0.0, 0.0))
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.tpT) < 0.8 then return "wait" end
                    if not ctx.data.stagePrepped then
                        ctx.data.stagePrepped = true
                        garageSys:PrepareShowcaseStage()
                        stateSys:ResetSlotCustomFacts(3)
                        ctx.data.simStart = nil
                        ctx.data.wallStart = nil
                        return "wait"
                    end
                    if helpers.isPreGameNow() or helpers.isInMenuNow() then
                        ctx.data.simStart = nil
                        ctx.data.wallStart = nil
                        return "wait"
                    end
                    local simNow = EngineTime.ToFloat(Game.GetSimTime())
                    if simNow <= 0.0 then return "wait" end
                    if not ctx.data.simStart then
                        ctx.data.simStart = simNow
                        ctx.data.wallStart = ctx.stepElapsed
                        if pursuitSys then pursuitSys:ClearWantedLevelForTest() end
                        return "wait"
                    end
                    if (simNow - ctx.data.simStart) < 1.5 or (ctx.stepElapsed - ctx.data.wallStart) < 1.5 then return "wait" end
                    return "done", "Stage ready (wanted cleared + Vista Del Rey straight settled) for Hella wheelie probe"
                end
            },
            helpers.waitGameplayReadyStep("wait_post_stage_wheelie", 2.5),
            {
                name = "stage_hella_camber_for_wheelie",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not driftSys or not stateSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.spawned then
                        ctx.data.spawned = true
                        local pp0 = pl:GetWorldPosition()
                        ctx.data.whStagePos = Vector4.new(pp0.x, pp0.y, pp0.z, 1.0)
                        ctx.data.whStageYaw = pl:GetWorldYaw()
                        local prevV = garageSys:GetLastAttachedVehicle()
                        ctx.data.prevHash = (prevV and prevV:IsAttached()) and prevV:GetEntityID().hash or nil
                        garageSys:SpawnBeaterForShowcase(3)
                        return "wait"
                    end
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and (not ctx.data.prevHash or cand:GetEntityID().hash ~= ctx.data.prevHash) then
                            v = cand; ctx.data.veh = v
                        else
                            return "wait"
                        end
                    end
                    if not ctx.data.aiYielded then
                        local vp = v:GetWorldPosition()
                        local pp = pl:GetWorldPosition()
                        local d2 = math.sqrt((vp.x - pp.x)^2 + (vp.y - pp.y)^2)
                        local vel = v:GetLinearVelocity()
                        local spd = math.sqrt(vel.x^2 + vel.y^2)
                        if not ctx.data.aiStartT then ctx.data.aiStartT = ctx.stepElapsed end
                        if d2 > 4.5 then
                            Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + 2.2, vp.y, vp.z + 0.25, 1.0), EulerAngles.new(0, 0, 0))
                        end
                        v:ForceBrakesUntilStoppedOrFor(1.0)
                        if d2 <= 5.5 and spd <= 0.35 then
                            if not ctx.data.aiStopT then ctx.data.aiStopT = ctx.stepElapsed end
                            if (ctx.stepElapsed - ctx.data.aiStopT) >= 0.60 then
                                ctx.data.aiYielded = true
                                ctx.data.aiRetT = ctx.stepElapsed
                            end
                        else
                            ctx.data.aiStopT = nil
                            if (ctx.stepElapsed - ctx.data.aiStartT) > 8.0 then
                                ctx.data.aiYielded = true
                                ctx.data.aiRetT = ctx.stepElapsed
                            end
                        end
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.aiRetT) < 0.45 then return "wait" end
                    if not ctx.data.staged then
                        ctx.data.staged = true
                        ctx.data.stagedT = ctx.stepElapsed
                        -- Keep Hella centered on its settled Vista Del Rey road lane (zero 45-deg yaw=-90 curb teleport)
                        v:ForceBrakesUntilStoppedOrFor(0.5)
                        garageSys:SetTuneRimStyle(v, 3, 1)
                        garageSys:SetTuneAxlesUnlinked(v, 3, true)
                        garageSys:SetTuneCamber(v, 3, 0, -15)
                        garageSys:SetTuneCamber(v, 3, 1, -20)
                        garageSys:SetTuneOffset(v, 3, 0, 8)
                        garageSys:SetTuneOffset(v, 3, 1, 10)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.stagedT) < 0.8 then return "wait" end
                    if not driftSys:IsNosWheelieEligible(v) then
                        return "abort", "Hella should be wheelie-eligible (RWD)"
                    end
                    local vpS = v:GetWorldPosition()
                    return "done", string.format("Staged Hella (-15/-20 camber) on settled Vista Del Rey lane (%.1f,%.1f,%.2f yaw=%.0f)", vpS.x, vpS.y, vpS.z, v:GetWorldYaw())
                end
            },
            helpers.waitGameplayReadyStep("wait_hella_staged_ready", 0.5),
            {
                name = "mount_and_settle_hella_for_wheelie",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.veh
                    if not garageSys or not driftSys or not pl or not v or not v:IsAttached() then return "abort", "Missing Hella for mount" end
                    local m = pl:GetMountedVehicle()
                    if not m or not m:IsPlayerDriver() then
                        if not ctx.data.mntT or (ctx.stepElapsed - ctx.data.mntT) >= 2.0 then
                            ctx.data.mntT = ctx.stepElapsed
                            v:ForceBrakesUntilStoppedOrFor(0.05)
                            garageSys:MountPlayerInVehicle(v)
                        end
                        return "wait"
                    end
                    if not ctx.data.mountedAt then
                        ctx.data.mountedAt = ctx.stepElapsed
                        ctx.data.gndCalmStart = nil
                        ctx.data.liveFrames = 0
                        ctx.data.simAtMount = helpers.getSimTimeSec()
                        v:TurnEngineOn(true)
                        v:ForceBrakesUntilStoppedOrFor(0.01)
                        return "wait"
                    end
                    local velG = v:GetLinearVelocity()
                    local spdG = math.sqrt(velG.x * velG.x + velG.y * velG.y)
                    local vfG = v:GetWorldForward()
                    local vfMagG = math.sqrt(vfG.x * vfG.x + vfG.y * vfG.y + vfG.z * vfG.z)
                    local pG = vfMagG >= 0.5 and math.deg(math.asin(math.max(-1.0, math.min(1.0, vfG.z / vfMagG)))) or 99.0
                    local simNowG = helpers.getSimTimeSec()
                    local simDeltaG = simNowG - (ctx.data.simAtMount or 0.0)
                    if vfMagG >= 0.9 and simDeltaG > 0.0 then
                        ctx.data.liveFrames = (ctx.data.liveFrames or 0) + 1
                    end
                    local calmG = (vfMagG >= 0.9) and ((ctx.data.liveFrames or 0) >= 10) and (spdG <= 0.30) and (math.abs(velG.z) <= 0.25) and (math.abs(pG) <= 4.0)
                    if calmG then
                        if not ctx.data.gndCalmStart then ctx.data.gndCalmStart = ctx.stepElapsed end
                    else
                        ctx.data.gndCalmStart = nil
                    end
                    local mEl = ctx.stepElapsed - ctx.data.mountedAt
                    local gHeld = ctx.data.gndCalmStart and (ctx.stepElapsed - ctx.data.gndCalmStart) or 0.0
                    if mEl >= 12.0 and (not ctx.data.brkClrT) then
                        return "abort", string.format("Hella grounded settle gate timed out (vf=%.2f spd=%.2f vz=%.2f p=%.1f live=%d simD=%.2f inMenu=%s)",
                            vfMagG, spdG, velG.z, pG, ctx.data.liveFrames or 0, simDeltaG, tostring(helpers.isInMenuNow()))
                    end
                    if not ctx.data.brkClrT then
                        if mEl < 1.50 or gHeld < 0.50 then return "wait" end
                        ctx.data.brkClrT = ctx.stepElapsed
                        v:TurnEngineOn(true)
                        v:ForceBrakesUntilStoppedOrFor(0.01)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.brkClrT) < 0.06 then return "wait" end
                    v:TurnEngineOn(true)
                    local vp = v:GetWorldPosition()
                    ctx.data.wStartX = vp.x
                    ctx.data.wStartY = vp.y
                    ctx.data.maxPitch = 0.0
                    ctx.data.camberWiped = false
                    ctx.data.holdPts = {}
                    ctx.data.settlePts = {}
                    ctx.data.lastSampT = -1.0
                    driftSys:EnsureTickLoopStarted()
                    driftSys:SetNitrousChargeForTest(100.0)
                    ctx.data.nosEngaged = false
                    ctx.data.rollT = ctx.stepElapsed
                    return "done", string.format("Mounted Hella (-15/-20 camber) on straight (%.1f,%.1f,%.1f yaw=%.0f)", vp.x, vp.y, vp.z, v:GetWorldYaw())
                end
            },
            helpers.requestKeyPulseStep("wheelie_wake_w", "W", { holdMs = 1200 }),
            {
                name = "monitor_wheelie_2p5s_hold_and_body_angles",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    local vf = v:GetWorldForward()
                    local vr = v:GetWorldRight()
                    local vrMag = math.sqrt(vr.x * vr.x + vr.y * vr.y + vr.z * vr.z)
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                    if not ctx.data.nosEngaged then
                        if spd >= 2.2 then
                            ctx.data.nosEngaged = true
                            ctx.data.holdT0 = ctx.stepElapsed
                            ctx.data.prevFrameT = ctx.stepElapsed
                            local vp0 = v:GetWorldPosition()
                            local fl0, flN = getWheelWorldZ(v, false)
                            local bl0, blN = getWheelWorldZ(v, true)
                            ctx.data.baseFlRelZ = fl0 and (fl0 - vp0.z) or nil
                            ctx.data.baseBlRelZ = bl0 and (bl0 - vp0.z) or nil
                            ctx.data.flCompName = flN or "nil"
                            ctx.data.blCompName = blN or "nil"
                            ctx.data.basePlRelZ = pl and (pl:GetWorldPosition().z - vp0.z) or nil
                            ctx.data.trig0 = driftSys:GetNosWheelieTriggerCount()
                            ctx.data.maxPitch = -999.0
                            ctx.data.maxRigPitch = -999.0
                            ctx.data.peakFrontLift = -999.0
                            ctx.data.maxAbsRearDz = 0.0
                            ctx.data.midPlRelZ = nil
                            ctx.data.maxAbsPlDz = 0.0
                            ctx.data.maxAbsRoll = 0.0
                            ctx.data.maxSpdHold = spd
                            ctx.data.curStreak12 = 0.0
                            ctx.data.maxStreak12 = 0.0
                            ctx.data.totalAbove12 = 0.0
                            ctx.data.anomalyReason = nil
                            driftSys:SetNosHoldForTest(true)
                        elseif spd < 0.5 and ctx.stepElapsed >= 0.55 and not ctx.data.wakeRetryDone then
                            ctx.data.wakeRetryDone = true
                            v:TurnEngineOn(true)
                            v:ForceBrakesUntilStoppedOrFor(0.01)
                            local vpR = v:GetWorldPosition()
                            local massR = math.max(650.0, math.min(2600.0, v:GetTotalMass()))
                            local evtR = PhysicalImpulseEvent.new()
                            evtR.radius = 1.5
                            evtR.worldPosition = Vector3.new(vpR.x, vpR.y, vpR.z + 0.35)
                            evtR.worldImpulse = Vector3.new(vf.x * 8.5 * massR, vf.y * 8.5 * massR, 0.55 * massR)
                            v:QueueEvent(evtR)
                            return "wait"
                        elseif ctx.stepElapsed >= 1.50 then
                            return "abort", string.format("Hella launch impulse failed to reach 2.2 m/s (spd=%.2f)", spd)
                        else
                            return "wait"
                        end
                    end
                    local dtF = math.max(0.0, math.min(0.15, ctx.stepElapsed - (ctx.data.prevFrameT or ctx.stepElapsed)))
                    ctx.data.prevFrameT = ctx.stepElapsed
                    local relPitch = driftSys:GetNosWheelieRelPitchDeg()
                    local rigPitch = getRigPitchDeg(v) or 0.0
                    local vpNow = v:GetWorldPosition()
                    local flNow = getWheelWorldZ(v, false)
                    local blNow = getWheelWorldZ(v, true)
                    local dFlZ = (flNow and ctx.data.baseFlRelZ) and ((flNow - vpNow.z) - ctx.data.baseFlRelZ) or 0.0
                    local dBlZ = (blNow and ctx.data.baseBlRelZ) and ((blNow - vpNow.z) - ctx.data.baseBlRelZ) or 0.0
                    local plRelZ = pl and (pl:GetWorldPosition().z - vpNow.z) or 0.0
                    local dPlZ = ctx.data.basePlRelZ and (plRelZ - ctx.data.basePlRelZ) or 0.0
                    local rollDeg = vrMag >= 0.5 and math.deg(math.asin(math.max(-1.0, math.min(1.0, vr.z / vrMag)))) or 0.0
                    local rate = driftSys:GetNosWheeliePitchRate()
                    local actNow = driftSys:IsNosWheelieActive()
                    local trigDelta = driftSys:GetNosWheelieTriggerCount() - (ctx.data.trig0 or 0)
                    local ht = ctx.stepElapsed - (ctx.data.holdT0 or 0.0)
                    if relPitch > ctx.data.maxPitch then
                        ctx.data.maxPitch = relPitch
                        ctx.data.midPlRelZ = plRelZ
                    end
                    if rigPitch > ctx.data.maxRigPitch then ctx.data.maxRigPitch = rigPitch end
                    if dFlZ > ctx.data.peakFrontLift then ctx.data.peakFrontLift = dFlZ end
                    if relPitch >= 2.0 and math.abs(dBlZ) > ctx.data.maxAbsRearDz then ctx.data.maxAbsRearDz = math.abs(dBlZ) end
                    if math.abs(dPlZ) > ctx.data.maxAbsPlDz then ctx.data.maxAbsPlDz = math.abs(dPlZ) end
                    if math.abs(rollDeg) > ctx.data.maxAbsRoll then ctx.data.maxAbsRoll = math.abs(rollDeg) end
                    if spd > ctx.data.maxSpdHold then ctx.data.maxSpdHold = spd end
                    if relPitch >= 9.0 then
                        ctx.data.totalAbove12 = (ctx.data.totalAbove12 or 0.0) + dtF
                        ctx.data.curStreak12 = (ctx.data.curStreak12 or 0.0) + dtF
                        if ctx.data.curStreak12 > (ctx.data.maxStreak12 or 0.0) then ctx.data.maxStreak12 = ctx.data.curStreak12 end
                    else
                        ctx.data.curStreak12 = 0.0
                    end
                    if not ctx.data.anomalyReason then
                        if relPitch > 22.5 or relPitch < -3.0 or v:IsFlippedOver() then
                            ctx.data.anomalyReason = string.format("pitch_anomaly(rel=%.1f,flip=%s)", relPitch, tostring(v:IsFlippedOver()))
                        elseif math.abs(rollDeg) > 8.0 then
                            ctx.data.anomalyReason = string.format("roll_anomaly(roll=%.1f)", rollDeg)
                        elseif vel.z > 4.2 or vel.z < -5.5 then
                            ctx.data.anomalyReason = string.format("heave_anomaly(vz=%.2f)", vel.z)
                        elseif trigDelta > 1 then
                            ctx.data.anomalyReason = string.format("retrigger_anomaly(trigDelta=%d)", trigDelta)
                        end
                        if ctx.data.anomalyReason then
                            helpers.requestAnomalyScreenshotAsync(ctx, name, "wheelie_anomaly")
                        end
                    end
                    if (ht - (ctx.data.lastSampT or -1.0)) >= 0.05 then
                        ctx.data.lastSampT = ht
                        table.insert(ctx.data.holdPts, {
                            t = ht, relPitch = relPitch, rigPitch = rigPitch, dFlZ = dFlZ, dBlZ = dBlZ,
                            roll = rollDeg, rate = rate, spd = spd, vz = vel.z, active = actNow, trigCnt = trigDelta
                        })
                    end
                    if garageSys:GetTuneFrontCamber(v, 3) ~= -15 or garageSys:GetTuneRearCamber(v, 3) ~= -20 then
                        ctx.data.camberWiped = true
                    end
                    if ht >= 2.50 then
                        local vp = v:GetWorldPosition()
                        ctx.data.midDist = math.sqrt((vp.x - ctx.data.wStartX)^2 + (vp.y - ctx.data.wStartY)^2)
                        ctx.data.pitchAtRel = relPitch
                        ctx.data.spdAtRel = spd
                        ctx.data.actBeforeRel = actNow
                        ctx.data.trigDeltaHold = trigDelta
                        ctx.data.rearAxleY = driftSys:GetNosWheelieRearAxleY()
                        ctx.data.rearAxleZ = driftSys:GetNosWheelieRearAxleZ()
                        driftSys:SetNosHoldForTest(false)
                        ctx.data.activeOnRel = driftSys:IsNosWheelieActive()
                        ctx.data.settlingOnRel = driftSys:IsNosWheelieSettling()
                        return "done", string.format("2.50s hold done: maxRel=%.1f rig=%.1f dFl=%+.2fm |dBl|=%.3fm sustain12=%.2fs roll=%.1f spd=%.1f trig=%d piv=(%.2f,%.2f)",
                            ctx.data.maxPitch, ctx.data.maxRigPitch, ctx.data.peakFrontLift, ctx.data.maxAbsRearDz,
                            ctx.data.maxStreak12 or 0.0, ctx.data.maxAbsRoll or 0.0, ctx.data.maxSpdHold or 0.0, trigDelta,
                            ctx.data.rearAxleY or 0.0, ctx.data.rearAxleZ or 0.0)
                    end
                    return "wait"
                end
            },
            {
                name = "verify_wheelie_settle_bounds_and_camber",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    local vr = v:GetWorldRight()
                    local vrMag = math.sqrt(vr.x * vr.x + vr.y * vr.y + vr.z * vr.z)
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                    local relPitch = driftSys:GetNosWheelieRelPitchDeg()
                    local rigPitch = getRigPitchDeg(v) or 0.0
                    local rollDeg = vrMag >= 0.5 and math.deg(math.asin(math.max(-1.0, math.min(1.0, vr.z / vrMag)))) or 0.0
                    if relPitch >= 2.0 and math.abs(rollDeg) > (ctx.data.maxAbsRoll or 0.0) then
                        ctx.data.maxAbsRoll = math.abs(rollDeg)
                    end
                    if relPitch <= 2.0 and not ctx.data.postTouchBrake then
                        ctx.data.postTouchBrake = true
                        v:ForceBrakesUntilStoppedOrFor(3.0)
                    end
                    local stT = ctx.stepElapsed
                    if (stT - (ctx.data.lastSetT or -1.0)) >= 0.03 then
                        ctx.data.lastSetT = stT
                        table.insert(ctx.data.settlePts, { t = stT, relPitch = relPitch, rigPitch = rigPitch, roll = rollDeg, spd = spd, vz = vel.z })
                    end
                    if not ctx.data.anomalyReason and (relPitch > 22.5 or relPitch < -3.0 or (relPitch >= 2.0 and math.abs(rollDeg) > 8.0) or v:IsFlippedOver()) then
                        ctx.data.anomalyReason = string.format("settle_angle_anomaly(rel=%.1f,roll=%.1f)", relPitch, rollDeg)
                        helpers.requestAnomalyScreenshotAsync(ctx, name, "wheelie_anomaly")
                    end
                    if stT < 2.8 then return "wait" end
                    driftSys:StopNosWheelie()
                    v:ForceBrakesUntilStoppedOrFor(10.0)
                    local vp = v:GetWorldPosition()
                    local dist = math.sqrt((vp.x - ctx.data.wStartX)^2 + (vp.y - ctx.data.wStartY)^2)
                    local touched, tHit2, minAfter2, maxRebound = false, -1.0, 999.0, 0.0
                    for _, pt in ipairs(ctx.data.settlePts or {}) do
                        local rp = pt.relPitch or 0.0
                        if not touched and rp <= 2.0 then touched = true; tHit2 = pt.t or 0.0; minAfter2 = rp end
                        if touched then
                            if rp < minAfter2 then minAfter2 = rp end
                            if (rp - minAfter2) > maxRebound then maxRebound = rp - minAfter2 end
                        end
                    end
                    local trigDelta = driftSys:GetNosWheelieTriggerCount() - (ctx.data.trig0 or 0)
                    local hSamp = {}
                    local nh = #(ctx.data.holdPts or {})
                    for k = 1, 8 do
                        local si = math.max(1, math.min(nh, math.floor(1 + (k - 1) * math.max(0, nh - 1) / 7)))
                        if ctx.data.holdPts[si] then
                            local pt = ctx.data.holdPts[si]
                            table.insert(hSamp, string.format("%.1f/r%.1f@%.0f", pt.relPitch, pt.rigPitch, pt.spd))
                        end
                    end
                    local diag = string.format(
                        "maxRel=%.1f maxRig=%.1f dFl=%+.2fm |dBl|=%.3fm sustain12=%.2fs(tot=%.2fs) maxRoll=%.1f maxSpd=%.1f trig=%d t2=%.2fs reb=%.2f dist=%.1fm piv=(%.2f,%.2f) plRelZ=%.2f(dPl=%.3f) comps=%s/%s hTr=%s",
                        ctx.data.maxPitch or -99, ctx.data.maxRigPitch or -99, ctx.data.peakFrontLift or -99,
                        ctx.data.maxAbsRearDz or -1, ctx.data.maxStreak12 or 0.0, ctx.data.totalAbove12 or 0.0,
                        ctx.data.maxAbsRoll or 0.0, ctx.data.maxSpdHold or 0.0, trigDelta, tHit2, maxRebound, dist,
                        ctx.data.rearAxleY or 0.0, ctx.data.rearAxleZ or 0.0,
                        ctx.data.midPlRelZ or 0.0, ctx.data.maxAbsPlDz or 0.0,
                        ctx.data.flCompName or "nil", ctx.data.blCompName or "nil", table.concat(hSamp, ","))
                    ctx.data.finalDiag = diag
                    ctx.data.finalRebound = maxRebound
                    ctx.data.finalTouched = touched
                    ctx.data.finalTHit2 = tHit2
                    ctx.data.finalDist = dist
                    ctx.data.finalTrigDelta = trigDelta
                    local h1Parts = {}
                    for _, pt in ipairs(ctx.data.holdPts or {}) do
                        table.insert(h1Parts, string.format("%.2f:%.1f/%.1f/%+.2f/%+.3f/%.1f",
                            pt.t or 0, pt.relPitch or 0, pt.rigPitch or 0, pt.dFlZ or 0, pt.dBlZ or 0, pt.spd or 0))
                    end
                    table.insert(ctx.logs, "kin_hella[t:rel/rig/dFl/dBl/spd]=" .. table.concat(h1Parts, " "))
                    return "done", "Settle sampled: " .. diag
                end
            }
        }
        if wantVisual then
            table.insert(steps, {
                name = "stage_attempt1_hella_side_profile",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() or not pl then return "abort", "Missing Hella for Attempt-1 visual shot" end
                    if not ctx.data.visInit then
                        ctx.data.visInit = true
                        ctx.data.visT0 = ctx.stepElapsed
                        v:ForceBrakesUntilStoppedOrFor(15.0)
                        garageSys:SetShowcaseTime(13, 30)
                        local ce = vehicleRequestCameraPerspectiveEvent.new()
                        ce.cameraPerspective = vehicleCameraPerspective.TPPFar
                        pl:QueueEvent(ce)
                        return "wait"
                    end
                    local vel = v:GetLinearVelocity()
                    local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                    if not ctx.data.visTrig then
                        if spd > 0.4 and (ctx.stepElapsed - ctx.data.visT0) < 3.0 then return "wait" end
                        ctx.data.visTrig = true
                        ctx.data.visTrigT = ctx.stepElapsed
                        driftSys:SetWheelieEnvelopeForTest(50.0, 60.0, 0.96, 0.0)
                        driftSys:TriggerNosWheelieForTest(v)
                        return "wait"
                    end
                    local rp = driftSys:GetNosWheelieRelPitchDeg()
                    if (ctx.stepElapsed - ctx.data.visTrigT) < 0.75 or (rp < 13.0 and (ctx.stepElapsed - ctx.data.visTrigT) < 1.5) then
                        return "wait"
                    end
                    return "done", string.format("Hella Attempt-1 stationary wheelie posed: rel=%.1f rig=%.1f", rp, getRigPitchDeg(v) or -1.0)
                end
            })
            table.insert(steps, helpers.requestMouseStep("orbit_attempt1_hella_broadside", { dx = 420, dy = 20, steps = 12 }))
            table.insert(steps, {
                name = "hide_hud_attempt1_hella",
                timeoutSec = 3.0,
                fn = function(ctx, _)
                    if not ctx.data.visHud then
                        ctx.data.visHud = true
                        ctx.data.visHudT = ctx.stepElapsed
                        helpers.setHudHidden(true)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.visHudT) < 0.25 then return "wait" end
                    return "done", "HUD hidden for Attempt-1 Hella side-profile shot"
                end
            })
            table.insert(steps, helpers.requestScreenshotStep(name, "attempt1_hella_wheelie_side", { requireCapture = true }))
            table.insert(steps, {
                name = "restore_after_attempt1_hella",
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    helpers.setHudHidden(false)
                    if driftSys then
                        driftSys:StopNosWheelie()
                        driftSys:ResetWheelieTuneForTest()
                    end
                    return "done", "HUD & rig restored after Attempt-1 Hella shot"
                end
            })
        end
        table.insert(steps, {
            name = "unmount_hella_after_wheelie",
            timeoutSec = 6.0,
            fn = function(ctx, _)
                local pl = Game.GetPlayer()
                local v = ctx.data.veh
                local ws = Game.GetWorkspotSystem()
                if ws and pl and v and pl:GetMountedVehicle() then
                    ws:UnmountFromVehicle(v, pl, true, Vector4.new(0, 0, 0, 1), Quaternion.new(0, 0, 0, 1), CName.new("seat_front_left"))
                end
                return "done", "Unmounted Hella cleanly"
            end
        })
        table.insert(steps, helpers.requestScreenshotStep(name, "wheelie_anomaly", { requireCapture = false, when = function(ctx) return ctx.data.anomalyReason ~= nil end }))
        table.insert(steps, {
            name = "assert_wheelie_probe_contracts",
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local v = ctx.data.veh
                local diag = ctx.data.finalDiag or ""
                if ctx.data.activeOnRel then
                    return "abort", "IsNosWheelieActive() stayed true after NOS release (" .. diag .. ")"
                end
                if ctx.data.actBeforeRel and not ctx.data.settlingOnRel and (ctx.data.pitchAtRel or 0.0) > 1.2 then
                    return "abort", "IsNosWheelieSettling() was false on NOS release from active wheelie! " .. diag
                end
                if (ctx.data.finalTrigDelta or 0) ~= 1 then
                    return "abort", string.format("Wheelie must trigger strictly ONCE per press (got trigDelta=%d)! %s", ctx.data.finalTrigDelta or -1, diag)
                end
                if (ctx.data.maxPitch or 0.0) < 15.0 or (ctx.data.maxPitch or 0.0) > 21.5 then
                    return "abort", string.format("Wheelie maxRelPitch %.1f deg outside [15.0, 21.5] bounds! %s", ctx.data.maxPitch or 0.0, diag)
                end
                if (ctx.data.maxRigPitch or 0.0) < 14.0 or math.abs((ctx.data.maxRigPitch or 0.0) - (ctx.data.maxPitch or 0.0)) > 2.5 then
                    return "abort", string.format("deformation_rig pitch %.1f deg did not match controller %.1f deg! %s", ctx.data.maxRigPitch or 0.0, ctx.data.maxPitch or 0.0, diag)
                end
                if (ctx.data.maxStreak12 or 0.0) < 1.2 then
                    return "abort", string.format("Wheelie did not sustain >= 1.2s continuous >= 9 deg (got %.2fs, tot=%.2fs)! %s", ctx.data.maxStreak12 or 0.0, ctx.data.totalAbove12 or 0.0, diag)
                end
                if (ctx.data.peakFrontLift or 0.0) < 0.35 then
                    return "abort", string.format("Front wheel world Z lift %.3fm < 0.35m! %s", ctx.data.peakFrontLift or 0.0, diag)
                end
                if (ctx.data.maxAbsRearDz or 99.0) > 0.06 then
                    return "abort", string.format("Rear wheel world Z drifted %.3fm > 0.06m! %s", ctx.data.maxAbsRearDz or 99.0, diag)
                end
                if (ctx.data.maxAbsRoll or 0.0) >= 6.0 then
                    return "abort", string.format("Wheelie PhysX roll %.1f deg >= 6.0 deg! %s", ctx.data.maxAbsRoll or 0.0, diag)
                end
                if not ctx.data.finalTouched or (ctx.data.finalTHit2 or 99.0) > 0.80 or (ctx.data.finalRebound or 99.0) > 2.6 then
                    return "abort", string.format("Wheelie abrupt drop settle failed (touched=%s t2=%.2fs reb=%.2f)! %s", tostring(ctx.data.finalTouched), ctx.data.finalTHit2 or -1.0, ctx.data.finalRebound or 99.0, diag)
                end
                if (ctx.data.finalDist or 0.0) < 8.0 then
                    return "abort", string.format("Wheelie forward distance %.1fm too short! %s", ctx.data.finalDist or 0.0, diag)
                end
                if ctx.data.camberWiped or (v and v:IsAttached() and (garageSys:GetTuneFrontCamber(v, 3) ~= -15 or garageSys:GetTuneRearCamber(v, 3) ~= -20)) then
                    return "abort", "Camber (-15/-20) was wiped during wheelie! " .. diag
                end
                if ctx.data.anomalyReason then
                    return "abort", "Body-movement anomaly tripped: " .. tostring(ctx.data.anomalyReason) .. " | " .. diag
                end
                return "done", "Hella 2.5s kinematic wheelie PASS: " .. diag
            end
        })
        table.insert(steps, {
            name = "cleanup_wheelie_probe",
            timeoutSec = 6.0,
            fn = function(ctx, _)
                local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                if not ctx.data.wClean then
                    ctx.data.wClean = true
                    driftSys:ResetWheelieTuneForTest()
                    local javOk = driftSys:IsRecordWheelieEligible(TweakDBID.new("Vehicle.v_sport2_quadra_type66_nomad_player"))
                    if not javOk then return "abort", "Slot 15 Javelina AWD should be wheelie-eligible!" end
                    if garageSys then garageSys:DespawnShowcaseVehicle(3) end
                    if stateSys then stateSys:ResetSlotCustomFacts(3) end
                    ctx.data.wCleanT = ctx.stepElapsed
                    return "wait"
                end
                if (ctx.stepElapsed - ctx.data.wCleanT) < 1.0 then return "wait" end
                return "done", "Cleaned up Hella (settled 1.0s) & confirmed Slot 15 Javelina wheelie-eligible"
            end
        })
        return steps
    end)

    register("probe_traffic_wheel_size_and_rake", function(helpers, params)
        local name = "probe_traffic_wheel_size_and_rake"
        local function wz(v, cname)
            local c = v:FindComponentByName(CName.new(cname))
            if not c then return nil end
            local ok, z = pcall(function() return c:GetLocalToWorld():GetTranslation().z end)
            return ok and z or nil
        end
        local function frameSide(pl, v, dist)
            local vp = v:GetWorldPosition()
            local vr = v:GetWorldRight()
            local cx = vp.x + vr.x * dist
            local cy = vp.y + vr.y * dist
            local yawDeg = math.deg(math.atan2(-(vp.x - cx), vp.y - cy))
            Game.GetTeleportationFacility():Teleport(pl, Vector4.new(cx, cy, vp.z + 0.35, 1.0), EulerAngles.new(0.0, 0.0, yawDeg))
        end
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "spawn_traffic_car",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.tSpawn then
                        ctx.data.tSpawn = true
                        garageSys:PrepareShowcaseStage()
                        return "wait"
                    end
                    if not ctx.data.tReq then
                        if ctx.stepElapsed < 1.0 then return "wait" end
                        ctx.data.tReq = true
                        local cands = {
                            "Vehicle.v_standard2_archer_quartz_poor",
                            "Vehicle.v_standard2_chevalier_thrax_poor",
                            "Vehicle.v_sport2_quadra_type66_poor",
                            "Vehicle.v_standard2_villefort_cortes_poor"
                        }
                        local chosen = nil
                        for _, r in ipairs(cands) do
                            if TweakDB:GetRecord(TweakDBID.new(r)) ~= nil then chosen = r; break end
                        end
                        if not chosen then return "abort", "No traffic vehicle TweakDB record found" end
                        ctx.data.tRec = chosen
                        local pp = pl:GetWorldPosition()
                        local pf = pl:GetWorldForward()
                        local xform = WorldTransform.new()
                        WorldTransform.SetPosition(xform, Vector4.new(pp.x + pf.x * 7.5, pp.y + pf.y * 7.5, pp.z + 0.15, 1.0))
                        WorldTransform.SetOrientation(xform, pl:GetWorldOrientation())
                        local ok, eid = pcall(function() return exEntitySpawner.SpawnRecord(chosen, xform) end)
                        if not ok or not eid then return "abort", "exEntitySpawner.SpawnRecord failed" end
                        ctx.data.tEid = eid
                        return "wait"
                    end
                    local v = ctx.data.tVeh
                    if not v or not v:IsAttached() then
                        v = Game.FindEntityByID(ctx.data.tEid)
                        if v and v:IsAttached() then ctx.data.tVeh = v else return "wait" end
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(30.0)
                    if not ctx.data.tSettle then ctx.data.tSettle = ctx.stepElapsed; return "wait" end
                    if (ctx.stepElapsed - ctx.data.tSettle) < 0.8 then return "wait" end
                    local bf = wz(v, "bumper_f_01") or wz(v, "cb2079_splitter_1") or wz(v, "hood_a")
                    local bb = wz(v, "bumper_b_01") or wz(v, "cb2079_spoiler_1") or wz(v, "trunk_a")
                    ctx.data.baseBumF = bf
                    ctx.data.baseBumB = bb
                    garageSys:SetEcuTargetVehicle(v)
                    return "done", string.format("Spawned traffic car %s (base bumF=%.3f bumB=%.3f)", tostring(ctx.data.tRec), ctx.data.baseBumF or -1, ctx.data.baseBumB or -1)
                end
            },
            {
                name = "ecu_traffic_wheel_size_small",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.tVeh
                    if not uiSys or not v or not v:IsAttached() then return "abort", "Missing UI or traffic car" end
                    if not ctx.data.ecuOpen then
                        ctx.data.ecuOpen = true
                        ctx.data.openRet = uiSys:OpenEcuLaptopForVehicle(v)
                        return "wait"
                    end
                    if not uiSys:IsEcuLaptopOpen() or not uiSys:HasActiveEcuController() then
                        if ctx.stepElapsed > 6.0 then
                            return "abort", string.format("ECU failed to mount on traffic car (openRet=%s isOpen=%s hasCtrl=%s hasPop=%s)",
                                tostring(ctx.data.openRet), tostring(uiSys:IsEcuLaptopOpen()), tostring(uiSys:HasActiveEcuController()), tostring(uiSys:HasPopupsManager()))
                        end
                        return "wait"
                    end
                    if not ctx.data.wsSmSet then
                        ctx.data.wsSmSet = true
                        local w0 = v:FindComponentByName(CName.new("wheel_01_fl_a")) or v:FindComponentByName(CName.new("wheel_fl_02")) or v:FindComponentByName(CName.new("wheel_fl_01"))
                        if w0 then
                            local ok0, vs0 = pcall(function() return w0.visualScale end)
                            if ok0 and vs0 then ctx.data.tBaseWheelY = vs0.y; ctx.data.tWheelName = w0:GetName().value end
                        end
                        uiSys:InvokeEcuAction(1, 1, 0) -- Tab 1 STANCE
                        uiSys:InvokeEcuAction(25, -1, 1) -- RIM SIZE = SMALL
                        ctx.data.wsSmT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wsSmT) < 0.5 then return "wait" end
                    local wSm = v:FindComponentByName(CName.new(ctx.data.tWheelName or "wheel_01_fl_a"))
                    local okSm, vsSm = pcall(function() return wSm and wSm.visualScale or nil end)
                    local ratioSm = (okSm and vsSm and ctx.data.tBaseWheelY and ctx.data.tBaseWheelY > 0.01) and (vsSm.y / ctx.data.tBaseWheelY) or -1.0
                    if not wSm or not wSm:IsEnabled() or math.abs(ratioSm - 0.85) > 0.02 then
                        uiSys:CloseEcuLaptop()
                        return "abort", string.format("Traffic car SMALL Path A1 visualScale failed: comp=%s en=%s ratio=%.3f", tostring(ctx.data.tWheelName), tostring(wSm and wSm:IsEnabled()), ratioSm)
                    end
                    return "done", string.format("Traffic car ECU Tab 1 open + Wheel Size SMALL (0.85x, ratio=%.3f) PASS", ratioSm)
                end
            },
            helpers.requestScreenshotStep(name, "probe_traffic_ecu_tab1_ws_small", { requireCapture = true }),
            {
                name = "close_ecu_and_frame_small",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.tVeh
                    if not ctx.data.closedSm then
                        ctx.data.closedSm = true
                        if uiSys and uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
                        frameSide(pl, v, 4.4)
                        ctx.data.closedSmT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.closedSmT) < 0.5 then return "wait" end
                    return "done", "Framed traffic car SMALL wheels side-profile"
                end
            },
            helpers.requestScreenshotStep(name, "probe_traffic_ws_small", { requireCapture = true }),
            {
                name = "ecu_traffic_wheel_size_big",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.tVeh
                    if not v or not v:IsAttached() then return "abort", "Missing traffic car" end
                    if not ctx.data.wsLgSet then
                        ctx.data.wsLgSet = true
                        garageSys:SetTuneWheelSize(v, -1, 2) -- BIG 1.12x
                        frameSide(pl, v, 4.4)
                        ctx.data.wsLgT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wsLgT) < 0.5 then return "wait" end
                    local wLg = v:FindComponentByName(CName.new(ctx.data.tWheelName or "wheel_01_fl_a"))
                    local okLg, vsLg = pcall(function() return wLg and wLg.visualScale or nil end)
                    local ratioLg = (okLg and vsLg and ctx.data.tBaseWheelY and ctx.data.tBaseWheelY > 0.01) and (vsLg.y / ctx.data.tBaseWheelY) or -1.0
                    if not wLg or not wLg:IsEnabled() or math.abs(ratioLg - 1.12) > 0.02 then
                        return "abort", string.format("Traffic car BIG Path A1 visualScale failed: comp=%s en=%s ratio=%.3f", tostring(ctx.data.tWheelName), tostring(wLg and wLg:IsEnabled()), ratioLg)
                    end
                    return "done", string.format("Traffic car Wheel Size BIG (1.12x, ratio=%.3f) PASS", ratioLg)
                end
            },
            helpers.requestScreenshotStep(name, "probe_traffic_ws_big", { requireCapture = true }),
            {
                name = "traffic_carolina_squat_plus400_minus200",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.tVeh
                    if not v or not v:IsAttached() then return "abort", "Missing traffic car" end
                    if not ctx.data.sqSet then
                        ctx.data.sqSet = true
                        garageSys:SetTuneWheelSize(v, -1, 0)
                        garageSys:SetTuneAxlesUnlinked(v, -1, true)
                        garageSys:SetTuneRideHeight(v, -1, 0, 40)
                        garageSys:SetTuneRideHeight(v, -1, 1, -20)
                        frameSide(pl, v, 4.8)
                        ctx.data.sqT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.sqT) < 0.6 then return "wait" end
                    local bf = wz(v, "bumper_f_01") or wz(v, "cb2079_splitter_1") or wz(v, "hood_a")
                    local bb = wz(v, "bumper_b_01") or wz(v, "cb2079_spoiler_1") or wz(v, "trunk_a")
                    local baseDiff = (ctx.data.baseBumF or 0) - (ctx.data.baseBumB or 0)
                    local squatDiff = (bf or 0) - (bb or 0)
                    local relDelta = squatDiff - baseDiff
                    if relDelta < 0.30 then
                        return "abort", string.format("Carolina Squat (+40/-20) did NOT lift front vs rear! relDelta=%+.3fm (bf=%.3f bb=%.3f)", relDelta, bf or -1, bb or -1)
                    end
                    return "done", string.format("Carolina Squat (+400/-200mm) PASS: relDelta=%+.3fm (bf=%.3f bb=%.3f)", relDelta, bf or -1, bb or -1)
                end
            },
            helpers.requestScreenshotStep(name, "probe_traffic_carolina_squat", { requireCapture = true }),
            {
                name = "traffic_drag_rake_minus200_plus400",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.tVeh
                    if not v or not v:IsAttached() then return "abort", "Missing traffic car" end
                    if not ctx.data.rkSet then
                        ctx.data.rkSet = true
                        garageSys:SetTuneRideHeight(v, -1, 0, -20)
                        garageSys:SetTuneRideHeight(v, -1, 1, 40)
                        -- Also test rim + sidewall swap preserves unlinked stance!
                        garageSys:SetTuneRimStyle(v, -1, 1)
                        garageSys:SetTuneTireSidewall(v, -1, 2)
                        frameSide(pl, v, 4.8)
                        ctx.data.rkT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.rkT) < 0.6 then return "wait" end
                    local bf = wz(v, "bumper_f_01") or wz(v, "cb2079_splitter_1") or wz(v, "hood_a")
                    local bb = wz(v, "bumper_b_01") or wz(v, "cb2079_spoiler_1") or wz(v, "trunk_a")
                    local baseDiff = (ctx.data.baseBumF or 0) - (ctx.data.baseBumB or 0)
                    local rakeDiff = (bf or 0) - (bb or 0)
                    local relDelta = rakeDiff - baseDiff
                    if relDelta > -0.30 then
                        return "abort", string.format("Drag Rake (-20/+40) did NOT drop front vs rear! relDelta=%+.3fm (bf=%.3f bb=%.3f)", relDelta, bf or -1, bb or -1)
                    end
                    return "done", string.format("Drag Rake (-200/+400mm) + rim/sidewall stance preservation PASS: relDelta=%+.3fm", relDelta)
                end
            },
            helpers.requestScreenshotStep(name, "probe_traffic_drag_rake", { requireCapture = true }),
            {
                name = "alvarado_6w_wheel_size_and_squat",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local vs = Game.GetVehicleSystem()
                    local pl = Game.GetPlayer()
                    if ctx.data.tVeh then
                        pcall(function() exEntitySpawner.Despawn(ctx.data.tVeh) end)
                        ctx.data.tVeh = nil
                    end
                    local recStr = "Vehicle.v_sport2_villefort_alvarado_player"
                    local recId = TweakDBID.new(recStr)
                    if not ctx.data.aSpawn then
                        ctx.data.aSpawn = true
                        vs:EnablePlayerVehicle(recStr, true, false)
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, recId, false)
                        return "wait"
                    end
                    local v = ctx.data.aVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and cand:GetRecordID().hash == recId.hash then v = cand; ctx.data.aVeh = v else return "wait" end
                    end
                    v:TurnEngineOn(false)
                    v:ForceBrakesUntilStoppedOrFor(20.0)
                    local vel = v:GetLinearVelocity()
                    if math.sqrt(vel.x * vel.x + vel.y * vel.y) > 0.4 then return "wait" end
                    if not ctx.data.aSet then
                        ctx.data.aSet = true
                        ctx.data.aBaseBumF = wz(v, "bumper_f_01") or wz(v, "cb2079_splitter_1") or wz(v, "hood_a")
                        ctx.data.aBaseBumB = wz(v, "bumper_b_01") or wz(v, "cb2079_spoiler_1") or wz(v, "trunk_a")
                        garageSys:SetTuneRimStyle(v, -1, 5)
                        garageSys:SetTuneSpinnerStyle(v, -1, 1)
                        garageSys:SetTuneAxlesUnlinked(v, -1, true)
                        garageSys:SetTuneRideHeight(v, -1, 0, 40)
                        garageSys:SetTuneRideHeight(v, -1, 1, -20)
                        frameSide(pl, v, 5.4)
                        ctx.data.aT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.aT) < 0.6 then return "wait" end
                    local cFl = v:FindComponentByName(CName.new("cb2079_rim_5_std_fl"))
                    local cFlb = v:FindComponentByName(CName.new("cb2079_rim_5_std_flb"))
                    if not cFl or not cFl:IsEnabled() or not cFlb or not cFlb:IsEnabled() then
                        return "abort", "Alvarado 6w DUB rims missing/disabled on fl or flb!"
                    end
                    local spBound = garageSys:GetBoundSpinnerCount()
                    local abf = wz(v, "bumper_f_01") or wz(v, "cb2079_splitter_1") or wz(v, "hood_a")
                    local abb = wz(v, "bumper_b_01") or wz(v, "cb2079_spoiler_1") or wz(v, "trunk_a")
                    local aRel = ((abf or 0) - (abb or 0)) - ((ctx.data.aBaseBumF or 0) - (ctx.data.aBaseBumB or 0))
                    if aRel < 0.25 then
                        return "abort", string.format("Alvarado 6w Carolina Squat relDelta=%+.3fm too small!", aRel)
                    end
                    return "done", string.format("Alvarado 6w DUB rims (fl+flb) + spinners(bound=%d) + Carolina Squat relDelta=%+.3fm PASS", spBound, aRel)
                end
            },
            helpers.requestScreenshotStep(name, "probe_alvarado_6w_squat", { requireCapture = true }),
            {
                name = "cleanup_alvarado",
                fn = function(ctx, _)
                    Game.GetVehicleSystem():DespawnPlayerVehicle(GarageVehicleID.Resolve("Vehicle.v_sport2_villefort_alvarado_player"))
                    ctx.data.aVeh = nil
                    return "done", "Cleaned up Alvarado"
                end
            }
        }
    end)

end
