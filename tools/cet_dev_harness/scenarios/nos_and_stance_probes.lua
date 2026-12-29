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
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prep_stage_maxed_hella",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.stagePrepped then
                        ctx.data.stagePrepped = true
                        garageSys:PrepareShowcaseStage()
                        stateSys:ResetSlotCustomFacts(3)
                        stateSys:AwardMoney(250000)
                        garageSys:UpgradeAllSlotModularParts(3)
                        ctx.data.simStart = EngineTime.ToFloat(Game.GetSimTime())
                        return "wait"
                    end
                    local simNow = EngineTime.ToFloat(Game.GetSimTime())
                    if ctx.stepElapsed < 1.5 or (simNow - (ctx.data.simStart or simNow)) < 0.8 then return "wait" end
                    return "done", "Stage ready (simTime advanced) and Slot 3 upgraded to maxed T3"
                end
            },
            {
                name = "prep_maxed_hella",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local pl = Game.GetPlayer()
                    if not garageSys or not driftSys or not pl then return "abort", "Missing systems" end
                    if not ctx.data.spawned then
                        ctx.data.spawned = true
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
                    if not ctx.data.staged then
                        ctx.data.staged = true
                        ctx.data.stagedT = ctx.stepElapsed
                        garageSys:StageShowcaseVehicle(v, 3, -1, 4.5, 0.0)
                        v:ForceBrakesUntilStoppedOrFor(0.2)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.stagedT) < 0.8 then return "wait" end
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
                        v:ForceBrakesUntilStoppedOrFor(0.0)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mountedAt) < 0.7 then return "wait" end
                    driftSys:EnsureTickLoopStarted()
                    driftSys:SetNitrousChargeForTest(100.0)
                    return "done", "Mounted maxed Hella ready for zero-burst NOS tests"
                end
            },
            {
                name = "test_drift_and_grip_post_nos_coast_5s",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if ctx.data.unmDone then
                        if (ctx.stepElapsed - ctx.data.despT) < 1.0 then return "wait" end
                        return "done", string.format("Standstill purge=%s/%s + unmount cancel & despawn settle PASS", tostring(ctx.data.purgeOk), tostring(ctx.data.purgeAct))
                    end
                    local v = pl and pl:GetMountedVehicle() or ctx.data.veh
                    if not v or not v:IsAttached() then return "abort", "Missing vehicle" end
                    -- Phase 0: Drift mode NOS burst -> release -> 5.0s coast; Phase 1: Apex Grip NOS burst -> release -> 5.0s coast
                    if not ctx.data.subPhase then
                        ctx.data.subPhase = 0
                        ctx.data.subStep = 0
                        ctx.data.subT = ctx.stepElapsed
                        ctx.data.report = {}
                    end
                    local modeName = ctx.data.subPhase == 0 and "DRIFT" or "GRIP"
                    local el = ctx.stepElapsed - ctx.data.subT
                    if ctx.data.subStep == 0 then
                        stateSys:SetDriftMode(ctx.data.subPhase == 0)
                        v:ForceBrakesUntilStoppedOrFor(0.01)
                        -- Give clean 12 m/s rolling start along forward via PhysicalImpulseEvent
                        local fwd = v:GetWorldForward()
                        local pos = v:GetWorldPosition()
                        local mass = math.max(650.0, math.min(2600.0, v:GetTotalMass()))
                        local evt = PhysicalImpulseEvent.new()
                        evt.radius = 1.5
                        evt.worldPosition = Vector3.new(pos.x, pos.y, pos.z + 0.35)
                        evt.worldImpulse = Vector3.new(fwd.x * 12.0 * mass, fwd.y * 12.0 * mass, 0.0)
                        v:QueueEvent(evt)
                        driftSys:SetNitrousChargeForTest(100.0)
                        ctx.data.subStep = 1
                        ctx.data.subT = ctx.stepElapsed
                        return "wait"
                    elseif ctx.data.subStep == 1 then
                        local vel1 = v:GetLinearVelocity()
                        local spd1 = math.sqrt(vel1.x * vel1.x + vel1.y * vel1.y)
                        if spd1 < 4.0 then
                            if el >= 1.2 and not ctx.data.reLaunched then
                                ctx.data.reLaunched = true
                                v:ForceBrakesUntilStoppedOrFor(0.0)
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
                        ctx.data.reLaunched = false
                        driftSys:SetNosHoldForTest(true)
                        ctx.data.subStep = 2
                        ctx.data.subT = ctx.stepElapsed
                        return "wait"
                    elseif ctx.data.subStep == 2 then
                        if el < 0.75 then return "wait" end
                        driftSys:SetNosHoldForTest(false)
                        -- Rapid 3x tap-release stress
                        driftSys:SetNosHoldForTest(true); driftSys:SetNosHoldForTest(false)
                        driftSys:SetNosHoldForTest(true); driftSys:SetNosHoldForTest(false)
                        driftSys:SetNosHoldForTest(true); driftSys:SetNosHoldForTest(false)
                        ctx.data.subStep = 3
                        ctx.data.subT = ctx.stepElapsed
                        ctx.data.coastSettled = false
                        ctx.data.maxSurgeDv = 0.0
                        ctx.data.prevSpd = nil
                        return "wait"
                    elseif ctx.data.subStep == 3 then
                        if driftSys:IsNosButtonHeld() or driftSys:GetNitrousActiveTimer() > 0.001 or driftSys:IsNosWheelieActive() then
                            return "abort", string.format("%s post-release NOS still latched! held=%s timer=%.2f wheelie=%s",
                                modeName, tostring(driftSys:IsNosButtonHeld()), driftSys:GetNitrousActiveTimer(), tostring(driftSys:IsNosWheelieActive()))
                        end
                        local vel = v:GetLinearVelocity()
                        local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                        -- Allow 0.25s for queued PhysX impulse to settle, then assert zero uncommanded acceleration surges for 5.0s
                        if el >= 0.25 then
                            if not ctx.data.coastSettled then
                                ctx.data.coastSettled = true
                                ctx.data.coastStartSpd = spd
                                ctx.data.prevSpd = spd
                            else
                                local dv = spd - ctx.data.prevSpd
                                if dv > ctx.data.maxSurgeDv then ctx.data.maxSurgeDv = dv end
                                ctx.data.prevSpd = spd
                            end
                        end
                        if el >= 5.25 then
                            local netGain = spd - (ctx.data.coastStartSpd or spd)
                            table.insert(ctx.data.report, string.format("%s(start=%.2f end=%.2f net=%+.2f maxStepDv=%+.3f)",
                                modeName, ctx.data.coastStartSpd or 0.0, spd, netGain, ctx.data.maxSurgeDv))
                            if netGain > 0.5 or ctx.data.maxSurgeDv > 0.45 then
                                return "abort", "Uncommanded post-NOS acceleration burst detected: " .. ctx.data.report[#ctx.data.report]
                            end
                            if ctx.data.subPhase == 0 then
                                ctx.data.subPhase = 1
                                ctx.data.subStep = 0
                                ctx.data.subT = ctx.stepElapsed
                                return "wait"
                            end
                            return "done", "Zero post-NOS bursts verified: " .. table.concat(ctx.data.report, " | ")
                        end
                        return "wait"
                    end
                    return "wait"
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
        return {
            helpers.waitGameplayReadyStep("wait_ready", 0.5),
            {
                name = "prep_stage_wheelie",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not garageSys or not stateSys then return "abort", "Missing systems" end
                    if not ctx.data.stagePrepped then
                        ctx.data.stagePrepped = true
                        garageSys:PrepareShowcaseStage()
                        stateSys:ResetSlotCustomFacts(3)
                        ctx.data.simStart = EngineTime.ToFloat(Game.GetSimTime())
                        return "wait"
                    end
                    local simNow = EngineTime.ToFloat(Game.GetSimTime())
                    if ctx.stepElapsed < 1.5 or (simNow - (ctx.data.simStart or simNow)) < 0.8 then return "wait" end
                    return "done", "Stage ready (simTime advanced) for Hella wheelie probe"
                end
            },
            helpers.waitGameplayReadyStep("wait_post_stage_wheelie", 0.5),
            {
                name = "stage_hella_camber_for_wheelie",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if not garageSys or not driftSys then return "abort", "Missing systems" end
                    if not ctx.data.spawned then
                        ctx.data.spawned = true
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
                    if not ctx.data.staged then
                        ctx.data.staged = true
                        ctx.data.stagedT = ctx.stepElapsed
                        garageSys:StageShowcaseVehicle(v, 3, -1, 4.5, 0.0)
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
                    -- Mount player as driver so parking brake releases & real mounted NOS hold wheelie runs!
                    local pl = Game.GetPlayer()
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
                        v:ForceBrakesUntilStoppedOrFor(0.0)
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.mountedAt) < 0.7 then return "wait" end
                    -- Give low-speed rolling start (~7.0 m/s = 15 mph) at low Z+0.05 after brake fully released!
                    v:TurnEngineOn(true)
                    v:ForceBrakesUntilStoppedOrFor(0.0)
                    local vp = v:GetWorldPosition()
                    local vf = v:GetWorldForward()
                    local mass = math.max(650.0, math.min(2600.0, v:GetTotalMass()))
                    local evt = PhysicalImpulseEvent.new()
                    evt.radius = 1.5
                    evt.worldPosition = Vector3.new(vp.x, vp.y, vp.z + 0.05)
                    evt.worldImpulse = Vector3.new(vf.x * 7.5 * mass, vf.y * 7.5 * mass, 0.0)
                    v:QueueEvent(evt)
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
                    return "done", "Mounted Hella (-15/-20 camber) rolling for smooth <= 20 deg NOS wheelie"
                end
            },
            {
                name = "monitor_wheelie_peak_and_frame_side",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    if not ctx.data.nosEngaged then
                        local vel = v:GetLinearVelocity()
                        local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                        if spd >= 2.5 or ctx.stepElapsed >= 0.35 then
                            ctx.data.nosEngaged = true
                            ctx.data.holdT0 = ctx.stepElapsed
                            driftSys:SetNosHoldForTest(true)
                        end
                    end
                    local vf = v:GetWorldForward()
                    local pitch = math.deg(math.asin(math.max(-1.0, math.min(1.0, vf.z))))
                    if pitch > ctx.data.maxPitch then ctx.data.maxPitch = pitch end
                    if ctx.data.nosEngaged then
                        local ht = ctx.stepElapsed - (ctx.data.holdT0 or 0.0)
                        if (ht - (ctx.data.lastSampT or -1.0)) >= 0.04 then
                            ctx.data.lastSampT = ht
                            table.insert(ctx.data.holdPts, { t = ht, p = pitch })
                        end
                    end
                    -- Check persisted camber never wiped
                    if garageSys:GetTuneFrontCamber(v, 3) ~= -15 or garageSys:GetTuneRearCamber(v, 3) ~= -20 then
                        ctx.data.camberWiped = true
                    end
                    if ctx.stepElapsed >= 1.25 or (pitch >= 16.5 and ctx.stepElapsed >= 0.55) then
                        local vp = v:GetWorldPosition()
                        local dist = math.sqrt((vp.x - ctx.data.wStartX)^2 + (vp.y - ctx.data.wStartY)^2)
                        ctx.data.midDist = dist
                        return "done", string.format("Mid-wheelie pitch=%.1f deg (max=%.1f deg) dist=%.1fm active=%s", pitch, ctx.data.maxPitch, dist, tostring(driftSys:IsNosWheelieActive()))
                    end
                    return "wait"
                end
            },
            helpers.requestScreenshotStep(name, "probe_wheelie_hella_side_20_30", { requireCapture = true }),
            {
                name = "verify_wheelie_bounds_and_camber_preserved",
                timeoutSec = 8.0,
                fn = function(ctx, _)
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                    local vf = v:GetWorldForward()
                    local pitch = math.deg(math.asin(math.max(-1.0, math.min(1.0, vf.z))))
                    if pitch > ctx.data.maxPitch then ctx.data.maxPitch = pitch end
                    if not ctx.data.nosReleased then
                        if (ctx.stepElapsed - (ctx.data.lastHold2T or -1.0)) >= 0.04 then
                            ctx.data.lastHold2T = ctx.stepElapsed
                            table.insert(ctx.data.holdPts, { t = 1.2 + ctx.stepElapsed, p = pitch })
                        end
                        if ctx.stepElapsed < 0.75 then return "wait" end
                        ctx.data.nosReleased = true
                        ctx.data.relT = ctx.stepElapsed
                        driftSys:SetNosHoldForTest(false)
                        ctx.data.activeOnRel = driftSys:IsNosWheelieActive()
                        ctx.data.settlingOnRel = driftSys:IsNosWheelieSettling()
                        ctx.data.lastSetT = -1.0
                        return "wait"
                    end
                    local stT = ctx.stepElapsed - ctx.data.relT
                    if (stT - (ctx.data.lastSetT or -1.0)) >= 0.04 then
                        ctx.data.lastSetT = stT
                        table.insert(ctx.data.settlePts, { t = stT, p = pitch })
                    end
                    if stT < 1.45 then return "wait" end
                    driftSys:StopNosWheelie()
                    v:ForceBrakesUntilStoppedOrFor(10.0)
                    local vp = v:GetWorldPosition()
                    local dist = math.sqrt((vp.x - ctx.data.wStartX)^2 + (vp.y - ctx.data.wStartY)^2)
                    -- Analyze post-touchdown settle rebound
                    local touched, minAfter2, maxRebound = false, 999.0, 0.0
                    for _, pt in ipairs(ctx.data.settlePts or {}) do
                        if not touched and pt.p <= 2.0 then touched = true; minAfter2 = pt.p end
                        if touched then
                            if pt.p < minAfter2 then minAfter2 = pt.p end
                            if (pt.p - minAfter2) > maxRebound then maxRebound = pt.p - minAfter2 end
                        end
                    end
                    if ctx.data.activeOnRel then
                        return "abort", "IsNosWheelieActive() stayed true after NOS release (breaks zero-burst contract)!"
                    end
                    if ctx.data.maxPitch < 14.0 or ctx.data.maxPitch > 22.0 then
                        return "abort", string.format("Wheelie maxPitch %.1f deg outside smooth [14.0, 22.0] bounds!", ctx.data.maxPitch)
                    end
                    if maxRebound > 3.5 then
                        return "abort", string.format("Wheelie post-touchdown rebound %.1f deg > 3.5 deg!", maxRebound)
                    end
                    if dist < 8.0 then
                        return "abort", string.format("Wheelie forward distance %.1fm too short!", dist)
                    end
                    if ctx.data.camberWiped or garageSys:GetTuneFrontCamber(v, 3) ~= -15 or garageSys:GetTuneRearCamber(v, 3) ~= -20 then
                        return "abort", "Camber was wiped during wheelie!"
                    end
                    -- Unmount cleanly via Workspot + MountingFacility & frame rear 3/4 to prove -15/-20 camber is visibly preserved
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
                    local vr = v:GetWorldRight()
                    local cx = vp.x - vf.x * 3.8 + vr.x * 2.2
                    local cy = vp.y - vf.y * 3.8 + vr.y * 2.2
                    local yawDeg = math.deg(math.atan2(-(vp.x - cx), vp.y - cy))
                    Game.GetTeleportationFacility():Teleport(pl, Vector4.new(cx, cy, vp.z + 0.35, 1.0), EulerAngles.new(0.0, 0.0, yawDeg))
                    return "done", string.format("Hella smooth wheelie PASS: maxPitch=%.1f deg actRel=%s setRel=%s reb=%.1f deg dist=%.1fm camber=(-15/-20) intact", ctx.data.maxPitch, tostring(ctx.data.activeOnRel), tostring(ctx.data.settlingOnRel), maxRebound, dist)
                end
            },
            { name = "settle_camber_shot", timeoutSec = 3.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.5 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "probe_wheelie_camber_preserved", { requireCapture = true }),
            {
                name = "cleanup_wheelie_probe",
                timeoutSec = 6.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local driftSys = helpers.getSystem("Edgerunners2079DriftPhysicsSystem")
                    if not ctx.data.wClean then
                        ctx.data.wClean = true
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
            }
        }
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
                        uiSys:InvokeEcuAction(1, 1, 0) -- Tab 1 STANCE
                        uiSys:InvokeEcuAction(25, -1, 1) -- RIM SIZE = SMALL
                        ctx.data.wsSmT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.wsSmT) < 0.5 then return "wait" end
                    local cSm = v:FindComponentByName(CName.new("cb2079_wheel_sm_fl"))
                    local cSmT = v:FindComponentByName(CName.new("cb2079_tire_sm_fl"))
                    if not cSm or not cSm:IsEnabled() or not cSmT or not cSmT:IsEnabled() then
                        uiSys:CloseEcuLaptop()
                        return "abort", "Traffic car SMALL wheel/tire components not enabled!"
                    end
                    return "done", "Traffic car ECU Tab 1 open + Wheel Size SMALL (0.85x) PASS"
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
                    local cLg = v:FindComponentByName(CName.new("cb2079_wheel_lg_fl"))
                    local cLgT = v:FindComponentByName(CName.new("cb2079_tire_lg_fl"))
                    if not cLg or not cLg:IsEnabled() or not cLgT or not cLgT:IsEnabled() then
                        return "abort", "Traffic car BIG wheel/tire components not enabled!"
                    end
                    return "done", "Traffic car Wheel Size BIG (1.12x) PASS"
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
