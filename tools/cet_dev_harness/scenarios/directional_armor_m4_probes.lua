-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (directional_armor_m4_probes)
-- F5/F9 Modular 1-behavior atomic probe:
--   probe_directional_collision_armor : Live PhysX front/rear collision armor (Guardrail Front Plow #7,
--     Guardrail Spoiler #8 / Wicker Bill #6 / Stacked Rail #5) vs unarmored negative controls and
--     non-impact cb2079_hp_clamp (20% floor) preservation on Pacifica GIM deck.
-- Loaded via loadfile("scenarios/directional_armor_m4_probes.lua") by scenarios.lua.

return function(register, shared)
    local function wrapCleanup(steps, cleanupFn)
        for _, step in ipairs(steps) do
            if type(step) == "table" and type(step.fn) == "function" then
                local innerFn = step.fn
                local cap = tonumber(step.timeoutSec) or 20.0
                local lbl = tostring(step.name)
                step.fn = function(ctx, dt)
                    local ok, st, msg = pcall(innerFn, ctx, dt)
                    if not ok then
                        cleanupFn(ctx)
                        return "abort", "Step exception (" .. lbl .. "): " .. tostring(st)
                    end
                    if st == "abort" then
                        cleanupFn(ctx)
                        return "abort", tostring(msg or ("Abort in " .. lbl))
                    end
                    if st == "wait" and ctx.stepElapsed >= math.max(1.0, cap - 1.5) then
                        cleanupFn(ctx)
                        return "abort", "Step near-timeout (" .. lbl .. ")"
                    end
                    return st, msg
                end
            end
        end
        return steps
    end

    local function cleanupArmorProbe(helpers, ctx)
        pcall(function() helpers.setHudHidden(false) end)
        local g, s, pl = helpers.getSystem("Edgerunners2079GarageTuningSystem"), helpers.getSystem("Edgerunners2079StateSystem"), Game.GetPlayer()
        if ctx and ctx.data and ctx.data.anvil then
            pcall(function() exEntitySpawner.Despawn(ctx.data.anvil) end); ctx.data.anvil = nil
        end
        if ctx and ctx.data and ctx.data.anvilId then
            pcall(function() local e = Game.FindEntityByID(ctx.data.anvilId); if e then exEntitySpawner.Despawn(e) end end); ctx.data.anvilId = nil
        end
        if g and pl then
            pcall(function() local mv = pl:GetMountedVehicle(); if mv then g:UnmountPlayerFromVehicle(mv) end end)
            pcall(function() g:DespawnShowcaseVehicle(3) end)
        end
        if s then pcall(function() s:ResetSlotCustomFacts(3) end) end
        if ctx and ctx.data then ctx.data.veh = nil end
    end

    local function aimCamera(helpers, pl, cx, cy, cz, tx, ty, tz, fov, bodyClearY, dropCam)
        local dx, dy = tx - cx, ty - cy
        local lookYaw = math.deg(math.atan2(dy, dx)) - 90.0
        Game.GetTeleportationFacility():Teleport(pl, Vector4.new(cx, cy, cz, 1.0), EulerAngles.new(0.0, 0.0, lookYaw))
        pcall(function()
            local cam = pl:GetFPPCameraComponent()
            if cam then
                local useDropZ = dropCam and math.max(-1.18, math.min(-0.35, tz + 0.20 - (cz + 1.60))) or 0.0
                cam:SetLocalPosition(Vector4.new(0.0, bodyClearY, useDropZ, 0.0))
                local horiz = math.max(0.25, math.sqrt(dx * dx + dy * dy) - bodyClearY)
                local hp = math.atan2(tz - (cz + 1.60 + useDropZ), horiz) * 0.5
                cam:SetLocalOrientation(Quaternion.new(math.sin(hp), 0.0, 0.0, math.cos(hp)))
                cam:SetFOV(fov)
                helpers.markFppCameraDirty()
            end
        end)
    end

    local function frameFrontCloseup(helpers, pl, v)
        local vp, vf, vr = v:GetWorldPosition(), v:GetWorldForward(), v:GetWorldRight()
        local tx, ty, tz = vp.x + vf.x * 2.15, vp.y + vf.y * 2.15, vp.z + 0.52
        aimCamera(helpers, pl, tx + vf.x * 2.35 + vr.x * 1.15, ty + vf.y * 2.35 + vr.y * 1.15, vp.z, tx, ty, tz, 52.0, 0.55, true)
    end

    local function frameRearCloseup(helpers, pl, v)
        local vp, vf, vr = v:GetWorldPosition(), v:GetWorldForward(), v:GetWorldRight()
        local tx, ty, tz = vp.x - vf.x * 2.10, vp.y - vf.y * 2.10, vp.z + 0.72
        aimCamera(helpers, pl, tx - vf.x * 2.40 + vr.x * 1.15, ty - vf.y * 2.40 + vr.y * 1.15, vp.z, tx, ty, tz, 52.0, 0.55, true)
    end

    local function frameImpactObserver(helpers, pl, v, isRear)
        local vp, vf, vr = v:GetWorldPosition(), v:GetWorldForward(), v:GetWorldRight()
        local dirSign = isRear and -1.0 or 1.0
        local mx, my, mz = vp.x + vf.x * dirSign * 2.30, vp.y + vf.y * dirSign * 2.30, vp.z + 0.85
        local cx = mx - vr.x * 5.6 - vf.x * dirSign * 1.2
        local cy = my - vr.y * 5.6 - vf.y * dirSign * 1.2
        aimCamera(helpers, pl, cx, cy, vp.z + 0.25, mx, my, mz, 62.0, 0.45, false)
    end

    local function makeCloseupStep(helpers, stepName, frameFn, label)
        return {
            name = stepName,
            timeoutSec = 8.0,
            fn = function(ctx, _)
                local v, anvil = ctx.data.veh, ctx.data.anvil
                if not v or not v:IsAttached() then return "abort", "Missing Hella" end
                local tp = Game.GetTeleportationFacility()
                local cs = ctx.data[stepName]
                local base = ctx.data.anchorPos or v:GetWorldPosition()
                local pPos = Vector4.new(base.x, base.y, base.z + 0.08, 1.0)
                local pYaw = ctx.data.anchorYaw or v:GetWorldYaw()
                if not cs then
                    cs = { t0 = ctx.stepElapsed, calmT = nil }
                    ctx.data[stepName] = cs
                    local rad = math.rad(pYaw)
                    local rx, ry = math.cos(rad), math.sin(rad)
                    if anvil and anvil:IsAttached() then
                        tp:Teleport(anvil, Vector4.new(base.x - rx * 18.0, base.y - ry * 18.0, base.z + 0.15, 1.0), EulerAngles.new(0.0, 0.0, pYaw))
                        anvil:TurnEngineOn(false); anvil:ForceBrakesUntilStoppedOrFor(60.0)
                    end
                    tp:Teleport(v, pPos, EulerAngles.new(0.0, 0.0, pYaw))
                    v:ForceBrakesUntilStoppedOrFor(0.5)
                    return "wait"
                end
                local up, vel = v:GetWorldUp(), v:GetLinearVelocity()
                local spd = math.sqrt(vel.x * vel.x + vel.y * vel.y + vel.z * vel.z)
                local el = ctx.stepElapsed - cs.t0
                if up.z < 0.92 then
                    if el < 1.5 then
                        tp:Teleport(v, pPos, EulerAngles.new(0.0, 0.0, pYaw))
                        v:ForceBrakesUntilStoppedOrFor(0.5)
                        cs.calmT = nil
                        return "wait"
                    end
                    return "abort", string.format("%s Hella failed to re-level upright (up.z=%.2f)", stepName, up.z)
                end
                if spd <= 0.25 then
                    cs.calmT = cs.calmT or ctx.stepElapsed
                    if (ctx.stepElapsed - cs.calmT) < 0.30 then return "wait" end
                elseif el < 1.5 then
                    cs.calmT = nil
                    return "wait"
                end
                if not helpers.setHudHidden(true) then return "abort", "Pure in-RAM HUD hide failed" end
                frameFn(helpers, Game.GetPlayer(), v)
                return "done", string.format("%s (up.z=%.2f spd=%.2f)", label, up.z, spd)
            end
        }
    end

    local function checkNoDisableBanner(helpers)
        local hudSys = helpers.getSystem("Edgerunners2079HudSystem")
        if hudSys then
            local b = tostring(hudSys:GetLastBannerText() or "")
            if string.find(string.upper(b), "VEHICLE DISABLED", 1, true) then return false, b end
        end
        return true, ""
    end

    local function placeVehicleAndAnvilForCrash(ctx, v, anvil, isRear, distM)
        local tp = Game.GetTeleportationFacility()
        local basePos = ctx.data.anchorPos or v:GetWorldPosition()
        local baseYaw = ctx.data.anchorYaw or v:GetWorldYaw()
        tp:Teleport(v, basePos, EulerAngles.new(0.0, 0.0, baseYaw))
        v:TurnEngineOn(true)
        v:ForceBrakesUntilStoppedOrFor(0.01)
        local rad = math.rad(baseYaw)
        local fx, fy = -math.sin(rad), math.cos(rad)
        local dirSign = isRear and -1.0 or 1.0
        tp:Teleport(anvil, Vector4.new(basePos.x + fx * dirSign * distM, basePos.y + fy * dirSign * distM, basePos.z + 0.15, 1.0), EulerAngles.new(0.0, 0.0, baseYaw + 90.0))
        anvil:TurnEngineOn(false)
        anvil:ForceBrakesUntilStoppedOrFor(60.0)
    end

    local function makeImpactStep(helpers, stepName, cfg)
        return {
            name = stepName,
            timeoutSec = 18.0,
            fn = function(ctx, _)
                local g = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                local lossSys = helpers.getSystem("Edgerunners2079LossAndPursuitSystem")
                local v, anvil = ctx.data.veh, ctx.data.anvil
                if not g or not lossSys or not v or not v:IsAttached() or not anvil or not anvil:IsAttached() then
                    return "abort", "Missing systems or vehicles in " .. stepName
                end
                local st = ctx.data[stepName]
                if not st then
                    st = { phase = "setup", t0 = ctx.stepElapsed, peakSpd = 0.0, wakeChecked = false, wakeFired = false }
                    ctx.data[stepName] = st
                    g:SetTuneFrontSplitter(v, 3, cfg.sp)
                    g:SetTuneRearSpoiler(v, 3, cfg.sl)
                    g:SetTuneDoubleWingStyle(v, 3, cfg.dw)
                    g:FullRepairVehicle(v)
                    lossSys:ResetDirectionalArmorTelemetryForTest()
                    placeVehicleAndAnvilForCrash(ctx, v, anvil, cfg.isRear, 4.75)
                    frameImpactObserver(helpers, Game.GetPlayer(), v, cfg.isRear)
                    return "wait"
                end

                if st.phase == "setup" then
                    if (ctx.stepElapsed - st.t0) < 0.65 then return "wait" end
                    local hasF, hasR = lossSys:HasFrontCollisionArmor(v), lossSys:HasRearCollisionArmor(v)
                    if hasF ~= cfg.expectFrontArmor or hasR ~= cfg.expectRearArmor then
                        return "abort", string.format("%s armor mismatch: F=%s/%s R=%s/%s (sp=%d sl=%d dw=%d)", stepName, tostring(hasF), tostring(cfg.expectFrontArmor), tostring(hasR), tostring(cfg.expectRearArmor), cfg.sp, cfg.sl, cfg.dw)
                    end
                    st.hpBefore = lossSys:GetVehicleHealthPercent(v)
                    if st.hpBefore < 95.0 then
                        g:FullRepairVehicle(v)
                        if (ctx.stepElapsed - st.t0) < 2.2 then return "wait" end
                        return "abort", string.format("%s FullRepairVehicle did not restore HP: %.1f", stepName, st.hpBefore)
                    end
                    local vp, vf, vyaw = v:GetWorldPosition(), v:GetWorldForward(), v:GetWorldYaw()
                    if (vf.x * vf.x + vf.y * vf.y) < 0.81 then
                        if (ctx.stepElapsed - st.t0) < 2.4 then return "wait" end
                        return "abort", string.format("%s vehicle forward vector not live: (%.2f,%.2f)", stepName, vf.x, vf.y)
                    end
                    if ctx.data.anchorPos then
                        local ad2 = math.sqrt((vp.x - ctx.data.anchorPos.x) ^ 2 + (vp.y - ctx.data.anchorPos.y) ^ 2)
                        if ad2 > 2.5 then
                            ctx.data.anchorPos = Vector4.new(vp.x, vp.y, vp.z + 0.10, 1.0)
                            ctx.data.anchorYaw = vyaw
                        end
                    end
                    local dirSign = cfg.isRear and -1.0 or 1.0
                    local aPos = Vector4.new(vp.x + vf.x * dirSign * 4.75, vp.y + vf.y * dirSign * 4.75, vp.z + 0.05, 1.0)
                    Game.GetTeleportationFacility():Teleport(anvil, aPos, EulerAngles.new(0.0, 0.0, vyaw + 90.0))
                    anvil:TurnEngineOn(false)
                    anvil:ForceBrakesUntilStoppedOrFor(60.0)
                    frameImpactObserver(helpers, Game.GetPlayer(), v, cfg.isRear)
                    st.phase = "release"
                    st.tRelease = ctx.stepElapsed
                    return "wait"
                end

                if st.phase == "release" then
                    if (ctx.stepElapsed - st.tRelease) < 0.50 then return "wait" end
                    local vp, vf = v:GetWorldPosition(), v:GetWorldForward()
                    local dirSign = cfg.isRear and -1.0 or 1.0
                    local mag = 35000.0
                    local imp = PhysicalImpulseEvent.new()
                    imp.radius = 2.5
                    imp.worldPosition = Vector3.new(vp.x, vp.y, vp.z + 0.15)
                    imp.worldImpulse = Vector3.new(vf.x * dirSign * mag, vf.y * dirSign * mag, 0.0)
                    v:QueueEvent(imp)
                    st.phase = "impact_wait"
                    st.tImp = ctx.stepElapsed
                    st.dirSign = dirSign
                    st.aPos0 = anvil:GetWorldPosition()
                    return "wait"
                end

                if st.phase == "impact_wait" then
                    local vel, vf = v:GetLinearVelocity(), v:GetWorldForward()
                    local dirSign = st.dirSign or (cfg.isRear and -1.0 or 1.0)
                    local closingSpd = (vel.x * vf.x + vel.y * vf.y) * dirSign
                    if closingSpd > st.peakSpd then st.peakSpd = closingSpd end
                    local dtImp = ctx.stepElapsed - st.tImp
                    if (not st.wakeChecked) and dtImp >= 0.12 then
                        st.wakeChecked = true
                        if closingSpd < 8.0 and st.peakSpd < 8.0 and (vf.x * vf.x + vf.y * vf.y) >= 0.81 then
                            local vp = v:GetWorldPosition()
                            v:TurnEngineOn(true)
                            v:ForceBrakesUntilStoppedOrFor(0.01)
                            local imp2 = PhysicalImpulseEvent.new()
                            imp2.radius = 2.5
                            imp2.worldPosition = Vector3.new(vp.x, vp.y, vp.z + 0.15)
                            imp2.worldImpulse = Vector3.new(vf.x * dirSign * 42000.0, vf.y * dirSign * 42000.0, 0.0)
                            v:QueueEvent(imp2)
                            st.wakeFired = true
                            st.tImp = ctx.stepElapsed
                            return "wait"
                        end
                    end
                    if dtImp < 1.05 then return "wait" end
                    v:ForceBrakesUntilStoppedOrFor(0.35)
                    local vp2, ap2 = v:GetWorldPosition(), anvil:GetWorldPosition()
                    local postDist2D = math.sqrt((vp2.x - ap2.x) ^ 2 + (vp2.y - ap2.y) ^ 2)
                    local aDisp = st.aPos0 and math.sqrt((ap2.x - st.aPos0.x) ^ 2 + (ap2.y - st.aPos0.y) ^ 2) or -1
                    local gms = Game.GetGodModeSystem()
                    local vInv = gms and gms:HasGodMode(v:GetEntityID(), gameGodModeType.Invulnerable) or false
                    local vImm = gms and gms:HasGodMode(v:GetEntityID(), gameGodModeType.Immortal) or false
                    local aHp = lossSys:GetVehicleHealthPercent(anvil)
                    local ps = v:GetVehiclePS()
                    if v:IsDestroyed() or (ps and ps:GetIsDestroyed()) then
                        return "abort", string.format("%s Hella destroyed! isDest=%s peakSpd=%.2f postDist2D=%.2f", stepName, tostring(v:IsDestroyed()), st.peakSpd, postDist2D)
                    end
                    local okBan, badBan = checkNoDisableBanner(helpers)
                    if not okBan then return "abort", string.format("%s unexpected disable banner: %s", stepName, badBan) end
                    local hpAfter = lossSys:GetVehicleHealthPercent(v)
                    local hpDrop = st.hpBefore - hpAfter
                    local blkGrid, blkHp = lossSys:GetArmorBlockedGridCount(), lossSys:GetArmorBlockedImpactHpCount()
                    local passGrid, passHp = lossSys:GetArmorPassThroughGridCount(), lossSys:GetArmorPassThroughImpactHpCount()
                    local lastFace, lastSup = lossSys:GetArmorLastGridFace(), lossSys:GetArmorLastGridSuppressed()

                    if cfg.expectSuppressed then
                        if blkGrid < 1 then
                            return "abort", string.format("%s expected blkGrid>=1, got blkGrid=%d passGrid=%d face=%d hp=%.2f->%.2f peakSpd=%.2f postDist2D=%.2f wake=%s vInv=%s aDisp=%.2f aHp=%.1f dz=%.2f", stepName, blkGrid, passGrid, lastFace, st.hpBefore, hpAfter, st.peakSpd, postDist2D, tostring(st.wakeFired), tostring(vInv), aDisp, aHp, ap2.z - vp2.z)
                        end
                        if hpDrop > 0.25 then
                            return "abort", string.format("%s armored face lost HP! hp=%.2f->%.2f drop=%.2f blkGrid=%d blkHp=%d face=%d peakSpd=%.2f postDist2D=%.2f", stepName, st.hpBefore, hpAfter, hpDrop, blkGrid, blkHp, lastFace, st.peakSpd, postDist2D)
                        end
                        return "done", string.format("%s PASS (ARMORED): hp=%.2f->%.2f drop=%.2f blkGrid=%d blkHp=%d passGrid=%d face=%d sup=%s peakSpd=%.2f dist=%.2f wake=%s", stepName, st.hpBefore, hpAfter, hpDrop, blkGrid, blkHp, passGrid, lastFace, tostring(lastSup), st.peakSpd, postDist2D, tostring(st.wakeFired))
                    else
                        if hpDrop < 0.5 then
                            return "abort", string.format("%s negative control did NOT lose HP! hp=%.2f->%.2f blkGrid=%d passGrid=%d passHp=%d face=%d peakSpd=%.2f postDist2D=%.2f wake=%s vInv=%s vImm=%s aDisp=%.2f aHp=%.1f dz=%.2f app=%s", stepName, st.hpBefore, hpAfter, blkGrid, passGrid, passHp, lastFace, st.peakSpd, postDist2D, tostring(st.wakeFired), tostring(vInv), tostring(vImm), aDisp, aHp, ap2.z - vp2.z, tostring(anvil:GetCurrentAppearanceName().value))
                        end
                        if blkGrid ~= 0 or blkHp ~= 0 then
                            return "abort", string.format("%s negative control falsely suppressed hit! blkGrid=%d blkHp=%d peakSpd=%.2f postDist2D=%.2f", stepName, blkGrid, blkHp, st.peakSpd, postDist2D)
                        end
                        return "done", string.format("%s PASS (UNARMORED NEG): hp=%.2f->%.2f drop=%.2f passGrid=%d passHp=%d face=%d peakSpd=%.2f dist=%.2f wake=%s", stepName, st.hpBefore, hpAfter, hpDrop, passGrid, passHp, lastFace, st.peakSpd, postDist2D, tostring(st.wakeFired))
                    end
                end
                return "wait"
            end
        }
    end

    register("probe_directional_collision_armor", function(helpers, params)
        local name = "probe_directional_collision_armor"
        local steps = {
            helpers.waitGameplayReadyStep("wait_ready_init", 3.0),
            {
                name = "stage_road_1",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local g = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local s = helpers.getSystem("Edgerunners2079StateSystem")
                    local pl = Game.GetPlayer()
                    if not g or not s or not pl then return "abort", "Missing GarageTuningSystem/StateSystem/player" end
                    if not ctx.data.lotPre then
                        ctx.data.lotPre = true
                        ctx.data.lotPreT = ctx.stepElapsed
                        Game.GetTimeSystem():SetGameTimeByHMS(12, 30, 0)
                        g:DespawnShowcaseVehicle(3)
                        s:ResetSlotCustomFacts(3)
                        Game.GetTeleportationFacility():Teleport(pl, Vector4.new(-1206.0, -960.0, 22.0, 1.0), EulerAngles.new(0.0, 0.0, 0.0))
                        return "wait"
                    end
                    if not ctx.data.lot1 then
                        if (ctx.stepElapsed - ctx.data.lotPreT) < 0.6 then return "wait" end
                        ctx.data.lot1 = true
                        ctx.data.lot1T = ctx.stepElapsed
                        g:PrepareShowcaseStage()
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.lot1T) < 0.8 then return "wait" end
                    return "done", "2-phase Heywood flat-road stage teleport complete"
                end
            },
            helpers.waitGameplayReadyStep("wait_after_lot1", 3.0),
            {
                name = "spawn_hella_and_anvil",
                timeoutSec = 40.0,
                fn = function(ctx, _)
                    local g = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local pl = Game.GetPlayer()
                    if not g or not pl then return "abort", "Missing GarageTuningSystem/player" end
                    if not ctx.data.restaged then
                        ctx.data.restaged = true
                        g:PrepareShowcaseStage()
                        if not g:SpawnBeaterForShowcase(3) then return "abort", "SpawnBeaterForShowcase(3) failed" end
                        return "wait"
                    end
                    local v = ctx.data.veh
                    if not v or not v:IsAttached() then
                        local cand = g:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() then
                            v = cand
                            ctx.data.veh = v
                            ctx.data.attachT = ctx.stepElapsed
                            helpers.protectEntity(v)
                        else
                            return "wait"
                        end
                    end
                    if not ctx.data.aiYielded then
                        local vp, vf = v:GetWorldPosition(), v:GetWorldForward()
                        local pp, vel = pl:GetWorldPosition(), v:GetLinearVelocity()
                        local d2 = math.sqrt((vp.x - pp.x) ^ 2 + (vp.y - pp.y) ^ 2)
                        local spd = math.sqrt(vel.x ^ 2 + vel.y ^ 2)
                        local vfLive = (vf.x * vf.x + vf.y * vf.y) >= 0.81
                        if d2 > 4.5 then
                            Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + 2.4, vp.y, vp.z + 0.25, 1.0), EulerAngles.new(0, 0, 0))
                            ctx.data.calmT = nil
                        end
                        v:ForceBrakesUntilStoppedOrFor(0.35)
                        if (ctx.stepElapsed - (ctx.data.attachT or 0)) >= 1.0 and vfLive and d2 <= 4.5 and spd <= 0.25 and math.abs(vel.z) <= 0.20 then
                            ctx.data.calmT = (ctx.data.calmT or ctx.stepElapsed)
                            if (ctx.stepElapsed - ctx.data.calmT) >= 0.6 then
                                ctx.data.aiYielded = true
                                v:ForceBrakesUntilStoppedOrFor(0.35)
                                local xform = WorldTransform.new()
                                xform:SetPosition(Vector4.new(vp.x + vf.x * 5.2, vp.y + vf.y * 5.2, vp.z + 0.15, 1.0))
                                xform:SetOrientationEuler(EulerAngles.new(0.0, 0.0, v:GetWorldYaw() + 90.0))
                                ctx.data.anvilId = exEntitySpawner.SpawnRecord("Vehicle.v_utility4_kaukaz_zeya_full", xform)
                            end
                        else
                            ctx.data.calmT = nil
                        end
                        return "wait"
                    end
                    local anvil = ctx.data.anvil
                    if not anvil or not anvil:IsAttached() then
                        if ctx.data.anvilId then
                            local ent = Game.FindEntityByID(ctx.data.anvilId)
                            if ent and ent:IsAttached() then
                                anvil = ent
                                ctx.data.anvil = anvil
                                helpers.protectEntity(anvil)
                                local an = tostring(anvil:GetCurrentAppearanceName().value or ""):lower()
                                if string.find(an, "burnt", 1, true) or not anvil:FindComponentByName(CName.new("wheel_01_fl_a")) then
                                    anvil:ScheduleAppearanceChange(CName.new("kaukaz_zeya__basic_zeya_hazmat_01"))
                                end
                                anvil:TurnEngineOn(false)
                                anvil:ForceBrakesUntilStoppedOrFor(60.0)
                                ctx.data.stageT = ctx.stepElapsed
                            else
                                return "wait"
                            end
                        else
                            return "abort", "Anvil SpawnRecord returned nil"
                        end
                    end
                    if (ctx.stepElapsed - (ctx.data.stageT or 0)) < 0.5 then return "wait" end
                    local vp, vr = v:GetWorldPosition(), v:GetWorldRight()
                    ctx.data.anchorPos = Vector4.new(vp.x, vp.y, vp.z + 0.10, 1.0)
                    ctx.data.anchorYaw = v:GetWorldYaw()
                    Game.GetTeleportationFacility():Teleport(pl, Vector4.new(vp.x + vr.x * 5.5, vp.y + vr.y * 5.5, vp.z + 0.25, 1.0), EulerAngles.new(0.0, 0.0, v:GetWorldYaw() + 90.0))
                    return "done", string.format("Hella & Kaukaz anvil staged on road (z=%.2f)", vp.z)
                end
            },
            helpers.waitGameplayReadyStep("wait_after_hella_yield", 2.5),
            -- 1. Negative Control: Unarmored front impact loses HP
            makeImpactStep(helpers, "crash_1_unarmored_front_neg", { sp = 0, sl = 0, dw = 0, isRear = false, expectFrontArmor = false, expectRearArmor = false, expectSuppressed = false }),
            -- 2. Armored Front (sp=7 Guardrail Front Plow): 0 HP loss & 0 front crumple
            makeImpactStep(helpers, "crash_2_armored_front_plow", { sp = 7, sl = 0, dw = 0, isRear = false, expectFrontArmor = true, expectRearArmor = false, expectSuppressed = true }),
            makeCloseupStep(helpers, "frame_post_crash_front_plow", frameFrontCloseup, "Framed post-crash armored Guardrail Front Plow close-up"),
            { name = "settle_front_shot", timeoutSec = 4.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.55 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "f5_front_plow_post_crash_closeup", { requireCapture = true }),
            {
                name = "unhide_hud_after_shot",
                fn = function(ctx, _)
                    helpers.setHudHidden(false)
                    local v = ctx.data.veh
                    if v and v:IsAttached() then frameImpactObserver(helpers, Game.GetPlayer(), v, true) end
                    return "done", "HUD restored and camera aimed for rear crashes"
                end
            },
            -- 3. Negative Control: Unarmored rear impact while front-only plow installed STILL loses HP (framed dead-center)
            makeImpactStep(helpers, "crash_3_front_only_rear_neg", { sp = 7, sl = 0, dw = 0, isRear = true, expectFrontArmor = true, expectRearArmor = false, expectSuppressed = false }),
            helpers.requestScreenshotStep(name, "f10_rear_unarmored_impact_inframe", { requireCapture = true }),
            -- 4. Armored Rear (sl=8 Guardrail Spoiler): 0 HP loss & 0 rear crumple (framed dead-center)
            makeImpactStep(helpers, "crash_4_armored_rear_guardrail", { sp = 0, sl = 8, dw = 0, isRear = true, expectFrontArmor = false, expectRearArmor = true, expectSuppressed = true }),
            helpers.requestScreenshotStep(name, "f10_rear_guardrail_impact_inframe", { requireCapture = true }),
            makeCloseupStep(helpers, "frame_post_crash_rear_guardrail", frameRearCloseup, "Framed post-crash armored rear Guardrail Spoiler close-up"),
            { name = "settle_rear_shot", timeoutSec = 4.0, fn = function(ctx, _) return ctx.stepElapsed >= 0.55 and "done" or "wait" end },
            helpers.requestScreenshotStep(name, "f5_rear_guardrail_post_crash_closeup", { requireCapture = true }),
            { name = "unhide_hud_after_rear_shot", fn = function(_, _) helpers.setHudHidden(false); return "done", "HUD restored" end },
            -- 5. Predicate matrix + non-impact damage (999%) + water event non-destroy & zero disable banner
            {
                name = "verify_predicates_and_non_impact_clamp", timeoutSec = 12.0,
                fn = function(ctx, _)
                    local g, lossSys, v = helpers.getSystem("Edgerunners2079GarageTuningSystem"), helpers.getSystem("Edgerunners2079LossAndPursuitSystem"), ctx.data.veh
                    if not g or not lossSys or not v or not v:IsAttached() then return "abort", "Missing systems/Hella" end
                    if not ctx.data.predChecked then
                        ctx.data.predChecked = true
                        for sp = 0, 7 do
                            g:SetTuneFrontSplitter(v, 3, sp)
                            if lossSys:HasFrontCollisionArmor(v) ~= (sp == 5 or sp == 6 or sp == 7) then return "abort", "Front armor mismatch sp=" .. sp end
                        end
                        for _, rc in ipairs({ {0,0,false},{5,3,false},{7,4,false},{6,0,true},{8,0,true},{9,0,true},{0,5,true} }) do
                            g:SetTuneRearSpoiler(v, 3, rc[1]); g:SetTuneDoubleWingStyle(v, 3, rc[2])
                            if lossSys:HasRearCollisionArmor(v) ~= rc[3] then return "abort", string.format("Rear armor mismatch sl=%d dw=%d", rc[1], rc[2]) end
                        end
                        g:SetTuneFrontSplitter(v, 3, 7); g:SetTuneRearSpoiler(v, 3, 8); g:SetTuneDoubleWingStyle(v, 3, 5); g:FullRepairVehicle(v)
                        ctx.data.predRepairT = ctx.stepElapsed; return "wait"
                    end
                    if not ctx.data.dmgSentT then
                        if (ctx.stepElapsed - ctx.data.predRepairT) < 0.45 then return "wait" end
                        local hpPre = lossSys:GetVehicleHealthPercent(v)
                        if hpPre < 95.0 then return "abort", string.format("Pre-clamp HP too low: %.2f", hpPre) end
                        ctx.data.hpPreClamp = hpPre; lossSys:ApplyTestDamageToVehicle(v, 999.0); ctx.data.dmgSentT = ctx.stepElapsed; return "wait"
                    end
                    if not ctx.data.waterSentT then
                        if (ctx.stepElapsed - ctx.data.dmgSentT) < 0.65 then return "wait" end
                        local hpClamped = lossSys:GetVehicleHealthPercent(v)
                        if v:IsDestroyed() or hpClamped < 17.0 or hpClamped > 26.0 then return "abort", string.format("Non-impact clamp broken: hp=%.2f->%.2f dest=%s", ctx.data.hpPreClamp or -1, hpClamped, tostring(v:IsDestroyed())) end
                        ctx.data.hpClamped = hpClamped; local we = VehicleWaterEvent.new(); we.isInWater = true; v:QueueEvent(we); ctx.data.waterSentT = ctx.stepElapsed; return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.waterSentT) < 0.45 then return "wait" end
                    local ps = v:GetVehiclePS()
                    local isDest, isSub = v:IsDestroyed() or (ps and ps:GetIsDestroyed()), ps and ps:GetIsSubmerged() or false
                    local okBan, badBan = checkNoDisableBanner(helpers)
                    if isDest or isSub or lossSys:GetSubmersionTimer() > 0.0 or lossSys:HasSubmergedVehicle() or not okBan then
                        return "abort", string.format("Water/disable guard failed: dest=%s sub=%s subT=%.2f hasSub=%s ban=%s", tostring(isDest), tostring(isSub), lossSys:GetSubmersionTimer(), tostring(lossSys:HasSubmergedVehicle()), badBan)
                    end
                    return "done", string.format("Predicates + 999%% clamp (%.2f%%->%.2f%%) + water event non-destroy + 0 disable banner PASS", ctx.data.hpPreClamp or -1, ctx.data.hpClamped or -1)
                end
            },
            { name = "cleanup_directional_armor_probe", fn = function(ctx, _) cleanupArmorProbe(helpers, ctx); return "done", "Cleaned up probe_directional_collision_armor" end }
        }
        return wrapCleanup(steps, function(ctx) cleanupArmorProbe(helpers, ctx) end)
    end)
end
