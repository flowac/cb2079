-- Cyberpunk 2079: CET 1.39 GITL Scenario Submodule (iconic_panam_probes)
-- Panam War Horse callable B1 ECU gates and A2 mounted-turret aim/fire probes.

return function(register, shared)
    local PANAM_RECORD = "Vehicle.cb2079_panam_warhorse_player"
    local PANAM_APPEARANCE = "v_standard3_thorton_mackinaw_nomad__basic_01_panams_truck"
    local PANAM_ICON = "UIIcon.thorton_mackinaw_nomad_saguaro"
    local PANAM_ICON_PART = "thorton_mackinaw_nomad_saguaro"
    local PANAM_LOCKEY = "Edgerunners2079_Veh_PanamWarhorse"
    local PANAM_LOCKEY_HASH = "9712462020180653080"
    local PANAM_DATA_PACKAGE = "Cb2079.VehicleDataPackage_PanamWarhorse"
    local PANAM_TURRET = "Vehicle.PanamTurret"

    local function flatText(value)
        if value == nil then return "" end
        if type(value) == "string" or type(value) == "number" then return tostring(value) end
        local okP, pval = pcall(function() return value.path end)
        if okP and type(pval) == "string" and pval ~= "" then return pval end
        local okD, dval = pcall(function() return value.DepotPath end)
        if okD and type(dval) == "string" and dval ~= "" then return dval end
        local ok, inner = pcall(function() return value.value end)
        if ok and (type(inner) == "string" or type(inner) == "number") and tostring(inner) ~= "" then return tostring(inner) end
        local okTs, ts = pcall(function() return value:ToString() end)
        if okTs and type(ts) == "string" and ts ~= "" and not string.find(ts, "userdata:", 1, true) then return ts end
        local okStr, strV = pcall(function() return tostring(value) end)
        if okStr then return strV end
        return ""
    end

    local function tdbHashEq(v, expectedRec)
        if v == nil then return false end
        local ok, eq = pcall(function()
            local a = v.hash
            local b = TweakDBID.new(expectedRec).hash
            return a ~= nil and b ~= nil and tostring(a) == tostring(b)
        end)
        return ok and eq == true
    end

    local function entityPathText(rec, recordName)
        local okM, mv = pcall(function() return rec:EntityTemplatePath() end)
        local s1 = okM and flatText(mv) or ""
        if s1 ~= "" and not string.find(s1, "userdata:", 1, true) then return s1 end
        local s2 = flatText(TweakDB:GetFlat(tostring(recordName or PANAM_RECORD) .. ".entityTemplatePath"))
        if s2 ~= "" then return s2 end
        return s1
    end

    local function newTelemetry()
        return {
            questMarked = false,
            questCallOk = false,
            nonModRec = false,
            nonModObj = false,
            ecuElig = false,
            wrapperExempt = false,
            hoodRequired = false,
            hoodReady = false,
            mounted = false,
            mountSettleSec = 0.0,
            unmounted = false,
            realAction = false,
            actionCaption = "",
            hasLaptopComp = false,
            hoodDoorState = -1,
            hoodDispatchOk = false,
            modalOpen = false,
            slot = -1
        }
    end

    local function telemetryText(d)
        d = d or {}
        return string.format(
            "questMarked=%s questCallOk=%s nonModRec=%s nonModObj=%s ecuElig=%s wrapperExempt=%s hoodRequired=%s hoodReady=%s mounted=%s mountSettle=%.2f unmounted=%s realAction=%s caption=%s hasLaptopComp=%s hoodDoorState=%s hoodDispatchOk=%s modalOpen=%s slot=%s",
            tostring(d.questMarked), tostring(d.questCallOk), tostring(d.nonModRec),
            tostring(d.nonModObj), tostring(d.ecuElig), tostring(d.wrapperExempt),
            tostring(d.hoodRequired), tostring(d.hoodReady), tostring(d.mounted),
            tonumber(d.mountSettleSec) or 0.0, tostring(d.unmounted), tostring(d.realAction),
            tostring(d.actionCaption), tostring(d.hasLaptopComp), tostring(d.hoodDoorState),
            tostring(d.hoodDispatchOk), tostring(d.modalOpen), tostring(d.slot))
    end

    local function panamArrayValues(arr)
        local values = {}
        if arr == nil then return values end
        local okN, n = pcall(function() return #arr end)
        if okN and type(n) == "number" and n > 0 then
            for i = 1, n do
                local okItem, item = pcall(function() return arr[i] end)
                if okItem and item ~= nil then table.insert(values, item) end
            end
            return values
        end
        if type(arr) == "table" then
            local okPairs = pcall(function()
                for _, item in pairs(arr) do
                    if item ~= nil then table.insert(values, item) end
                end
            end)
            if not okPairs then values = {} end
        end
        return values
    end

    local function verifyPanamRecord(stateSys)
        local rec = TweakDB:GetRecord(PANAM_RECORD)
        if not rec then return nil, "Missing TweakDB record " .. PANAM_RECORD end
        local recId = TweakDBID.new(PANAM_RECORD)
        local info = {}
        info.entityPath = entityPathText(rec, PANAM_RECORD)
        info.appearance = flatText(TweakDB:GetFlat(PANAM_RECORD .. ".appearanceName"))
        info.icon = flatText(TweakDB:GetFlat(PANAM_RECORD .. ".icon"))
        info.displayName = flatText(TweakDB:GetFlat(PANAM_RECORD .. ".displayName"))
        info.priority = flatText(TweakDB:GetFlat(PANAM_RECORD .. ".priority"))
        info.dataPackage = flatText(TweakDB:GetFlat(PANAM_RECORD .. ".vehDataPackage"))
        info.driverCombat = flatText(TweakDB:GetFlat(PANAM_DATA_PACKAGE .. ".driverCombat"))
        info.iconAtlasPart = flatText(TweakDB:GetFlat(PANAM_ICON .. ".atlasPartName"))
        info.iconRecordExists = TweakDB:GetRecord(PANAM_ICON) ~= nil

        if not string.find(string.lower(info.entityPath), "panam_vehicle%.ent") and not string.find(info.entityPath, "userdata:", 1, true) then
            return nil, "Panam entityTemplatePath mismatch: " .. tostring(info.entityPath)
        end
        if info.appearance ~= PANAM_APPEARANCE then
            return nil, "Panam appearance flat mismatch: " .. tostring(info.appearance)
        end
        local okIconRaw, iconRaw = pcall(function() return TweakDB:GetFlat(PANAM_RECORD .. ".icon") end)
        if not (okIconRaw and tdbHashEq(iconRaw, PANAM_ICON)) and info.icon ~= PANAM_ICON and info.icon ~= PANAM_ICON_PART and info.icon:sub(-#PANAM_ICON_PART) ~= PANAM_ICON_PART then
            return nil, "Panam icon flat mismatch: " .. tostring(info.icon)
        end
        if not info.iconRecordExists then
            return nil, "Missing Panam summon icon record " .. PANAM_ICON
        end
        if string.find(info.displayName, PANAM_LOCKEY_HASH, 1, true) then
            info.displayNameSource = "hash"
        elseif string.find(info.displayName, PANAM_LOCKEY, 1, true) then
            info.displayNameSource = "key"
        elseif info.displayName ~= "" and not string.find(info.displayName, "userdata:", 1, true) then
            info.displayNameSource = "resolved"
        else
            return nil, "Panam displayName is empty/unresolved: " .. tostring(info.displayName)
        end
        if string.find(info.priority, "Quest", 1, true) then
            return nil, "Panam priority must be Regular/non-Quest: " .. tostring(info.priority)
        end
        local okPkgRaw, pkgRaw = pcall(function() return TweakDB:GetFlat(PANAM_RECORD .. ".vehDataPackage") end)
        if not (okPkgRaw and tdbHashEq(pkgRaw, PANAM_DATA_PACKAGE)) and info.dataPackage ~= PANAM_DATA_PACKAGE and info.dataPackage:sub(-#PANAM_DATA_PACKAGE) ~= PANAM_DATA_PACKAGE then
            return nil, "Panam vehDataPackage mismatch: " .. tostring(info.dataPackage)
        end
        local okDcRaw, dcRaw = pcall(function() return TweakDB:GetFlat(PANAM_DATA_PACKAGE .. ".driverCombat") end)
        if not (okDcRaw and tdbHashEq(dcRaw, "DriverCombatTypes.MountedWeapons")) and not string.find(info.driverCombat, "MountedWeapons", 1, true) then
            return nil, "Panam driverCombat is not MountedWeapons: " .. tostring(info.driverCombat)
        end

        info.weaponFlatFound = false
        local targetHash = nil
        pcall(function() targetHash = recId.hash end)
        local turretHash = nil
        pcall(function() turretHash = TweakDBID.new(PANAM_TURRET).hash end)
        local okWeapons, weaponFlat = pcall(function() return TweakDB:GetFlat(PANAM_RECORD .. ".weapons") end)
        info.weaponFlatValues = {}
        if okWeapons then
            for _, weaponId in ipairs(panamArrayValues(weaponFlat)) do
                local weaponText = flatText(weaponId)
                table.insert(info.weaponFlatValues, weaponText)
                local weaponHash = nil
                pcall(function() weaponHash = weaponId.hash end)
                if tdbHashEq(weaponId, PANAM_TURRET) or string.find(weaponText, PANAM_TURRET, 1, true) or string.find(weaponText, "PanamTurret", 1, true)
                    or (weaponHash ~= nil and turretHash ~= nil and tostring(weaponHash) == tostring(turretHash)) then
                    info.weaponFlatFound = true
                end
            end
        end
        if not info.weaponFlatFound then
            return nil, "Panam weapons flat lacks Vehicle.PanamTurret: " .. table.concat(info.weaponFlatValues, ",")
        end

        info.heroLore = false
        info.heroLoreSource = "none"
        if stateSys then
            local okHero, hero = pcall(function() return stateSys:IsHeroLoreModdableVehicle(recId) end)
            if okHero and hero == true then
                info.heroLore = true
                info.heroLoreSource = "stateSys"
            end
        end
        if not info.heroLore then
            local okHero, hero = pcall(function() return Cb2079QuestExemptions.IsHeroLoreModdableVehicle(recId) end)
            if okHero and hero == true then
                info.heroLore = true
                info.heroLoreSource = "Cb2079QuestExemptions"
            end
        end
        if not info.heroLore then
            return nil, "Panam record missing from IsHeroLoreModdableVehicle"
        end

        local vs = Game.GetVehicleSystem()
        if not vs then return nil, "Missing VehicleSystem for Panam unlock" end
        local okEnable, enableErr = pcall(function() vs:EnablePlayerVehicle(PANAM_RECORD, true, false) end)
        if not okEnable then return nil, "EnablePlayerVehicle(Panam) failed: " .. tostring(enableErr) end
        return info, nil
    end

    local atan2Compat = math.atan2 or function(y, x) return math.atan(y, x) end

    local function quaternionYaw(q)
        if not q then return nil end
        local ok, yaw = pcall(function()
            local fx = 2.0 * (q.i * q.k + q.j * q.r)
            local fy = 1.0 - 2.0 * (q.i * q.i + q.j * q.j)
            return math.deg(atan2Compat(fx, fy))
        end)
        if ok and type(yaw) == "number" then return yaw end
        return nil
    end

    local function cameraAimAngles()
        local ok, yaw, pitch = pcall(function()
            local f = Game.GetCameraSystem():GetActiveCameraForward()
            local fx, fy, fz = tonumber(f.x), tonumber(f.y), tonumber(f.z)
            local yawDeg = math.deg(atan2Compat(fx, fy))
            local pitchDeg = math.deg(math.asin(math.max(-1.0, math.min(1.0, fz))))
            return yawDeg, pitchDeg
        end)
        if ok then return yaw, pitch end
        return nil, nil
    end

    local function wrappedYawDelta(a, b)
        if type(a) ~= "number" or type(b) ~= "number" then return 0.0 end
        return (b - a + 540.0) % 360.0 - 180.0
    end

    local function snapshotPanamWeapons(v)
        local snap = { armed = false, count = 0, items = {}, itemText = "", offsetsText = "", primaryAmmo = nil, diag = "" }
        if not v then return snap end
        pcall(function() snap.armed = v:IsArmedVehicle() == true end)
        local arr = nil
        local diagParts = {}
        local res1 = { pcall(function() return v:GetActiveWeapons() end) }
        for ri = 2, #res1 do
            local rv = res1[ri]
            local rl = -1
            pcall(function() rl = #rv end)
            table.insert(diagParts, string.format("r%d:%s:#%d", ri - 1, type(rv), tonumber(rl) or -1))
            if type(rv) == "table" or type(rv) == "userdata" then
                if #panamArrayValues(rv) > 0 or not arr then arr = rv end
            end
        end
        local out = {}
        local res2 = { pcall(function() v:GetActiveWeapons(out) end) }
        local outN = 0
        pcall(function() outN = #out end)
        table.insert(diagParts, string.format("passOut:%s:ok=%s", tostring(outN), tostring(res2[1])))
        if outN > 0 and #panamArrayValues(arr) == 0 then arr = out end
        snap.diag = table.concat(diagParts, ",")
        local weapons = panamArrayValues(arr)
        snap.count = #weapons
        local vehiclePos = nil
        pcall(function() vehiclePos = v:GetWorldPosition() end)
        local itemParts, offsetParts = {}, {}
        for i, w in ipairs(weapons) do
            local item = { index = i, itemId = "", weaponType = "", yaw = nil, ammo = nil, capacity = nil, dx = nil, dy = nil, dz = nil }
            pcall(function() item.itemId = flatText(w:GetItemID()) end)
            pcall(function() item.weaponType = flatText(WeaponObject.GetWeaponType(w:GetItemID())) end)
            pcall(function() item.yaw = quaternionYaw(w:GetWorldOrientation()) end)
            pcall(function()
                local pos = w:GetWorldPosition()
                if vehiclePos and pos then
                    item.dx = pos.x - vehiclePos.x
                    item.dy = pos.y - vehiclePos.y
                    item.dz = pos.z - vehiclePos.z
                end
            end)
            pcall(function() item.ammo = tonumber(WeaponObject.GetMagazineAmmoCount(w)) end)
            pcall(function() item.capacity = tonumber(WeaponObject.GetMagazineCapacity(w)) end)
            if snap.primaryAmmo == nil and type(item.ammo) == "number" then snap.primaryAmmo = item.ammo end
            table.insert(snap.items, item)
            table.insert(itemParts, string.format("%d:%s:type=%s:yaw=%s:ammo=%s/%s", i,
                tostring(item.itemId), tostring(item.weaponType), tostring(item.yaw), tostring(item.ammo), tostring(item.capacity)))
            if item.dx ~= nil then
                table.insert(offsetParts, string.format("%d:(%.2f,%.2f,%.2f)", i, item.dx, item.dy, item.dz))
            else
                table.insert(offsetParts, tostring(i) .. ":(na)")
            end
        end
        snap.itemText = table.concat(itemParts, "|")
        snap.offsetsText = table.concat(offsetParts, "|")
        return snap
    end

    local function panamDriverCombatValue()
        local ok, value = pcall(function() return EnumInt(gamePSMVehicle.DriverCombat) end)
        if ok and tonumber(value) ~= nil then return tonumber(value) end
        return 6
    end

    local function readPanamMountedState(driverCombatVal)
        local out = { vehState = -1, dcWeaponType = -1, mountedDriver = false, driverCombatTpp = false, fact = -1 }
        local player = Game.GetPlayer()
        if not player then return out end
        pcall(function()
            local defs = GetAllBlackboardDefs().PlayerStateMachine
            local bb = Game.GetBlackboardSystem():GetLocalInstanced(player:GetEntityID(), defs)
            out.vehState = tonumber(bb:GetInt(defs.Vehicle)) or -1
            out.dcWeaponType = tonumber(bb:GetInt(defs.DriverCombatWeaponType)) or -1
            pcall(function() out.mountedDriver = bb:GetBool(defs.MountedToVehicleInDriverSeat) == true end)
            pcall(function() out.driverCombatTpp = bb:GetBool(defs.IsDriverCombatInTPP) == true end)
        end)
        local okFact, fact = pcall(function()
            return Game.GetQuestsSystem():GetFactStr(CName.new("player_tried_veh_combat_mounted_weapons"))
        end)
        if not okFact or tonumber(fact) == nil then
            okFact, fact = pcall(function()
                return Game.GetQuestsSystem():GetFact(CName.new("player_tried_veh_combat_mounted_weapons"))
            end)
        end
        if okFact and tonumber(fact) ~= nil then out.fact = tonumber(fact) end
        out.driverCombatVal = driverCombatVal
        return out
    end

    local function readPanamGates(v, stateSys, garageSys, d)
        if not v or not stateSys or not garageSys then return false, "Missing Panam vehicle/state/garage for gates" end
        local ps = v:GetVehiclePS()
        if not ps then return false, "Panam VehicleComponentPS missing" end
        local questOk, questValue = pcall(function() return ps:IsMarkedAsQuest() end)
        d.questCallOk = questOk
        d.questMarked = questOk and questValue == true or false
        if not questOk then return false, "Panam IsMarkedAsQuest call failed; quest flag is UNKNOWN" end
        if d.questMarked then return false, "Panam spawned car is unexpectedly quest-marked" end
        local okGates, err = pcall(function()
            d.nonModRec = stateSys:IsNonModdableSpecialVehicle(v:GetRecordID())
            d.nonModObj = stateSys:IsNonModdableSpecialVehicleObject(v)
            d.ecuElig = ps:Cb2079IsEcuEligible()
            d.wrapperExempt = stateSys:IsVehicleRecordExempt(v:GetRecordID())
            d.hoodRequired = stateSys:IsHoodRequiredForEcu()
            d.hoodReady = garageSys:IsVehicleHoodReadyForEcu(v)
        end)
        if not okGates then return false, "Panam moddability/ECU gate call failed: " .. tostring(err) end
        if d.nonModRec ~= false or d.nonModObj ~= false or d.ecuElig ~= true or d.wrapperExempt ~= false then
            return false, "Panam moddability/exempt gate mismatch"
        end
        if not d.hoodRequired and not d.hoodReady then
            return false, "Panam hood not ECU-ready with requireHood=false"
        end
        return true, nil
    end

    local function cleanupPanam(ctx, helpers)
        if ctx.data.panamCleaned then return end
        ctx.data.panamCleaned = true
        ctx.data.shotWindowOpen = false
        local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
        local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
        local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
        if uiSys then
            pcall(function() if uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end end)
        end
        local v = ctx.data.pVeh
        if v and garageSys then
            pcall(function()
                if v:IsAttached() and v:IsPlayerDriver() then garageSys:UnmountPlayerFromVehicle(v) end
            end)
        end
        if ctx.data.panamSpawnRequested then
            local vs = Game.GetVehicleSystem()
            if vs then pcall(function() vs:DespawnPlayerVehicle(GarageVehicleID.Resolve(PANAM_RECORD)) end) end
            if v and exEntitySpawner and exEntitySpawner.Despawn then
                pcall(function()
                    if v:IsAttached() and v:GetRecordID().hash == TweakDBID.new(PANAM_RECORD).hash then
                        exEntitySpawner.Despawn(v)
                    end
                end)
            end
        end
        local slot = tonumber(ctx.data.panamSlot) or -1
        if stateSys and slot >= 17 and slot <= 127 and (tonumber(ctx.data.preexistingSlot) or -1) < 0 then
            pcall(function() stateSys:ResetSlotCustomFacts(slot) end)
        end
        ctx.data.pVeh = nil
    end

    local function panamSettleStep(label, seconds)
        return {
            name = label,
            timeoutSec = 8.0,
            fn = function(ctx, _)
                if ctx.stepElapsed >= (seconds or 1.5) then return "done" end
                return "wait"
            end
        }
    end

    register("probe_iconic_callables_panam", function(helpers, params)
        local name = "probe_iconic_callables_panam"

        local function abortPanamB1(ctx, message)
            cleanupPanam(ctx, helpers)
            return "abort", tostring(message) .. " | " .. telemetryText(ctx.data.b1Panam)
        end

        local steps = {
            helpers.waitGameplayReadyStep("panam_b1_wait_ready", 3.0),
            {
                name = "wait_panam_b1_state_restored",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not stateSys then return "abort", "Missing Edgerunners2079StateSystem" end
                    if not ctx.data.b1Panam then ctx.data.b1Panam = newTelemetry() end
                    if ctx.data.preexistingSlot == nil then
                        ctx.data.preexistingSlot = stateSys:GetSlotForRecord(TweakDBID.new(PANAM_RECORD))
                    end
                    if not stateSys:IsStateRestored() then return "wait" end
                    return "done", "Panam B1 gameplay ready >=3s and state restored"
                end
            },
            {
                name = "verify_panam_b1_record_icon_name",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local info, err = verifyPanamRecord(stateSys)
                    if not info then return "abort", err end
                    local d = ctx.data.b1Panam
                    d.entityPath = info.entityPath
                    d.appearanceFlat = info.appearance
                    d.iconFlat = info.icon
                    d.iconAtlasPart = info.iconAtlasPart
                    d.displayName = info.displayName
                    d.heroLore = info.heroLore
                    return "done", string.format(
                        "Panam record OK path=%s appearance=%s icon=%s atlas=%s displayName=%s via=%s priority=%s package=%s driverCombat=%s weapons=%s heroLore=%s",
                        info.entityPath, info.appearance, info.icon, info.iconAtlasPart, info.displayName,
                        info.displayNameSource, info.priority, info.dataPackage, info.driverCombat,
                        table.concat(info.weaponFlatValues, ","), info.heroLoreSource)
                end
            },
            {
                name = "stage_panam_b1_open_road",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not garageSys or not uiSys or not Game.GetPlayer() then
                        return "abort", "Missing garage/UI/player for Panam B1 road stage"
                    end
                    if uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
                    if not garageSys:PrepareShowcaseStage() then
                        return "abort", "PrepareShowcaseStage failed for Panam B1"
                    end
                    return "done", "Open-road Panam B1 stage prepared"
                end
            },
            helpers.waitGameplayReadyStep("wait_panam_b1_stage_3s", 3.0),
            {
                name = "summon_and_settle_panam_b1",
                timeoutSec = 35.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local vs = Game.GetVehicleSystem()
                    if not garageSys or not vs then return "abort", "Missing garage/VehicleSystem for Panam B1" end
                    if not ctx.data.panamSpawnRequested then
                        ctx.data.panamSpawnRequested = true
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, TweakDBID.new(PANAM_RECORD), false)
                        return "wait"
                    end
                    local v = ctx.data.pVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and cand:GetRecordID().hash == TweakDBID.new(PANAM_RECORD).hash then
                            v = cand
                            ctx.data.pVeh = v
                        else
                            return "wait"
                        end
                    end
                    if not ctx.data.panamSettleT then
                        v:TurnEngineOn(false)
                        v:ForceBrakesUntilStoppedOrFor(10.0)
                        ctx.data.panamSettleT = ctx.stepElapsed
                        return "wait"
                    end
                    v:ForceBrakesUntilStoppedOrFor(10.0)
                    local settleSec = ctx.stepElapsed - ctx.data.panamSettleT
                    local vz = math.abs(v:GetLinearVelocity().z)
                    local d = ctx.data.b1Panam
                    d.summonSettleSec = settleSec
                    d.verticalSpeed = vz
                    if settleSec < 3.0 or vz > 0.2 then return "wait" end
                    local weapons = snapshotPanamWeapons(v)
                    d.armed = weapons.armed
                    d.activeWeaponCount = weapons.count
                    d.activeWeaponsB1 = weapons.itemText
                    return "done", string.format(
                        "Panam B1 attached and settled %.2fs verticalSpeed=%.3f armed=%s activeWeaponCount=%d (telemetry only) weapons=%s",
                        settleSec, vz, tostring(weapons.armed), weapons.count, weapons.itemText)
                end
            },
            helpers.waitGameplayReadyStep("wait_panam_b1_summon_3s", 3.0),
            {
                name = "verify_panam_b1_appearance_and_mount",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.pVeh
                    local d = ctx.data.b1Panam
                    if not stateSys or not garageSys or not v or not v:IsAttached() then
                        return "abort", "Missing Panam/systems before B1 appearance/mount"
                    end
                    if not ctx.data.panamFlagsChecked then
                        local okAppearance, appearanceValue = pcall(function() return v:GetCurrentAppearanceName() end)
                        local actualAppearance = okAppearance and flatText(appearanceValue) or ""
                        d.actualAppearance = actualAppearance
                        if not okAppearance or actualAppearance ~= PANAM_APPEARANCE then
                            return "abort", "Summoned Panam appearance mismatch: " .. tostring(actualAppearance)
                        end
                        d.slot = stateSys:GetOrAllocateSlotForRecord(v:GetRecordID(), true)
                        ctx.data.panamSlot = d.slot
                        if d.slot < 17 or d.slot > 127 then
                            return "abort", "Panam B1 dynamic slot not allocated via GetOrAllocateSlotForRecord: " .. tostring(d.slot)
                        end
                        ctx.data.panamFlagsChecked = true
                        return "wait"
                    end
                    if not ctx.data.panamMountRequested then
                        ctx.data.panamMountRequested = true
                        local okMount, mountRet = pcall(function() return garageSys:MountPlayerInVehicle(v) end)
                        d.mountCallOk = okMount
                        d.mountReturn = tostring(mountRet)
                        if not okMount or mountRet == false then
                            return "abort", "MountPlayerInVehicle failed for Panam B1: " .. tostring(mountRet)
                        end
                        return "wait"
                    end
                    if not v:IsPlayerDriver() then return "wait" end
                    d.mounted = true
                    return "done", "Panam B1 driver mount confirmed mountReturn=" .. tostring(d.mountReturn)
                end
            },
            helpers.waitGameplayReadyStep("wait_panam_b1_mount_3s", 3.0),
            {
                name = "verify_panam_b1_mounted_gates_and_unmount",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local player = Game.GetPlayer()
                    local v = ctx.data.pVeh
                    local d = ctx.data.b1Panam
                    if not stateSys or not garageSys or not player or not v or not v:IsAttached() then
                        return "abort", "Missing Panam/system/player before B1 mounted gates"
                    end
                    if not ctx.data.panamUnmountRequested then
                        if not v:IsPlayerDriver() then return "abort", "Panam B1 driver mount lost during >=3s settle" end
                        d.mountSettleSec = 3.0
                        local gatesOk, gatesErr = readPanamGates(v, stateSys, garageSys, d)
                        if not gatesOk then return "abort", gatesErr end
                        ctx.data.panamUnmountRequested = true
                        garageSys:UnmountPlayerFromVehicle(v)
                        ctx.data.panamUnmountT = ctx.stepElapsed
                        return "wait"
                    end
                    if player:GetMountedVehicle() ~= nil or (ctx.stepElapsed - ctx.data.panamUnmountT) < 1.0 then return "wait" end
                    d.unmounted = true
                    return "done", "Panam B1 appearance/gates/mount/unmount PASS mountReturn=" .. tostring(d.mountReturn) .. " | " .. telemetryText(d)
                end
            },
            {
                name = "frame_panam_b1_exterior",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local player = Game.GetPlayer()
                    local v = ctx.data.pVeh
                    if not player or not v or not v:IsAttached() then return "abort", "Missing player/Panam for B1 exterior" end
                    local vp = v:GetWorldPosition()
                    local vr = v:GetWorldRight()
                    local vf = v:GetWorldForward()
                    local px = vp.x + vr.x * 5.0 + vf.x * 1.2
                    local py = vp.y + vr.y * 5.0 + vf.y * 1.2
                    local pz = vp.z + 0.35
                    local yawDeg = math.deg(atan2Compat(-(vp.x - px), vp.y - py))
                    Game.GetTeleportationFacility():Teleport(player, Vector4.new(px, py, pz, 1.0), EulerAngles.new(0.0, 0.0, yawDeg))
                    return "done", "Panam B1 exterior framed 5m off side"
                end
            },
            helpers.waitGameplayReadyStep("wait_panam_b1_exterior_3s", 3.0),
            helpers.requestScreenshotStep(name, "b1_panam_exterior", { requireCapture = true }),
            {
                name = "position_panam_b1_hood_ecu",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local player = Game.GetPlayer()
                    local v = ctx.data.pVeh
                    if not player or not v or not v:IsAttached() then return "abort", "Missing player/Panam for B1 hood position" end
                    local vp = v:GetWorldPosition()
                    local vr = v:GetWorldRight()
                    local vf = v:GetWorldForward()
                    local vc = v:GetVehicleComponent()
                    local trunkFallback = vc and vc:Cb2079IsTrunkFallbackCar() or false
                    local dir = trunkFallback and -1.0 or 1.0
                    local px = vp.x + vr.x * 2.0 + vf.x * (0.6 * dir)
                    local py = vp.y + vr.y * 2.0 + vf.y * (0.6 * dir)
                    local pz = vp.z + 0.15
                    local yawDeg = math.deg(atan2Compat(-(vp.x - px), vp.y - py))
                    Game.GetTeleportationFacility():Teleport(player, Vector4.new(px, py, pz, 1.0), EulerAngles.new(0.0, 0.0, yawDeg))
                    return "done", "Panam B1 player positioned for " .. (trunkFallback and "trunk fallback" or "hood") .. " ECU"
                end
            },
            helpers.waitGameplayReadyStep("wait_panam_b1_hood_position_3s", 3.0),
            {
                name = "open_and_verify_panam_b1_hood_ecu",
                timeoutSec = 35.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local player = Game.GetPlayer()
                    local v = ctx.data.pVeh
                    local d = ctx.data.b1Panam
                    if not stateSys or not garageSys or not uiSys or not player or not v or not v:IsAttached() then
                        return "abort", "Missing Panam/system/player/UI before B1 ECU"
                    end
                    local ps = v:GetVehiclePS()
                    local vc = v:GetVehicleComponent()
                    if not ps or not vc then return "abort", "Panam B1 PS/VehicleComponent missing" end
                    d.ecuElig = ps:Cb2079IsEcuEligible()
                    if not d.ecuElig then return "abort", "Panam B1 ECU eligibility lost" end
                    if not ctx.data.panamRealActionChecked then
                        d.trunkFallback = vc:Cb2079IsTrunkFallbackCar() == true
                        local action = d.trunkFallback and vc:Cb2079FindRealTrunkEcuAction() or vc:Cb2079FindRealHoodEcuAction()
                        d.realAction = action ~= nil
                        d.actionCaption = action and action:Cb2079GetChoiceCaption() or ""
                        if not action or d.actionCaption ~= "Open ECU Laptop" then
                            return "abort", "Real " .. (d.trunkFallback and "GetTrunkActions (NoHood fallback)" or "GetHoodActions") .. " ECU action missing/wrong on Panam"
                        end
                        d.hasLaptopComp = vc:Cb2079HasEcuLaptopComponent()
                        if not d.hasLaptopComp then return "abort", "Panam missing cb2079_ecu_laptop component from AllCars patch" end
                        d.hoodDoorState = d.trunkFallback and vc:Cb2079GetTrunkDoorStateInt() or vc:Cb2079GetHoodDoorStateInt()
                        ctx.data.panamRealActionChecked = true
                    end
                    if d.trunkFallback then
                        local laptopEnabled = vc:Cb2079IsEcuLaptopEnabled()
                        if not laptopEnabled then
                            if not ctx.data.panamTrunkDispatchT then
                                d.hoodDispatchOk = vc:Cb2079DispatchRealTrunkEvent(true)
                                ctx.data.panamTrunkDispatchT = ctx.stepElapsed
                                return "wait"
                            end
                            local sinceT = ctx.stepElapsed - ctx.data.panamTrunkDispatchT
                            if sinceT >= 3.0 and not ctx.data.panamTrunkRetried then
                                ctx.data.panamTrunkRetried = true
                                d.hoodDispatchOk = vc:Cb2079DispatchRealTrunkEvent(true)
                                return "wait"
                            end
                            if sinceT < 6.0 then return "wait" end
                            d.hoodDoorState = vc:Cb2079GetTrunkDoorStateInt()
                            return "abort", "Real Panam trunk fallback did not enable ECU laptop prop (trunkDoorState=" .. tostring(d.hoodDoorState) .. ")"
                        end
                        if ctx.data.panamTrunkDispatchT and (ctx.stepElapsed - ctx.data.panamTrunkDispatchT) < 1.5 then
                            d.hoodDoorState = vc:Cb2079GetTrunkDoorStateInt()
                            return "wait"
                        end
                        d.hoodDoorState = vc:Cb2079GetTrunkDoorStateInt()
                        d.hoodReady = garageSys:IsVehicleHoodReadyForEcu(v)
                        if not d.hoodReady then return "abort", "Panam B1 trunk-fallback ECU readiness failed" end
                    else
                        if d.hoodDoorState ~= 1 then
                            if not ctx.data.panamHoodDispatchT then
                                d.hoodDispatchOk = vc:Cb2079DispatchRealHoodEvent(true)
                                ctx.data.panamHoodDispatchT = ctx.stepElapsed
                                return "wait"
                            end
                            d.hoodDoorState = vc:Cb2079GetHoodDoorStateInt()
                            if d.hoodDoorState ~= 1 and (ctx.stepElapsed - ctx.data.panamHoodDispatchT) >= 2.0 and not ctx.data.panamHoodRetried then
                                ctx.data.panamHoodRetried = true
                                d.hoodDispatchOk = vc:Cb2079DispatchRealHoodEvent(true)
                                ctx.data.panamHoodDispatchT = ctx.stepElapsed
                                return "wait"
                            end
                            if d.hoodDoorState ~= 1 then
                                if (ctx.stepElapsed - ctx.data.panamHoodDispatchT) < 3.0 then return "wait" end
                                return "abort", "Real Panam hood did not open"
                            end
                        end
                        if ctx.data.panamHoodDispatchT and (ctx.stepElapsed - ctx.data.panamHoodDispatchT) < 1.0 then
                            return "wait"
                        end
                        d.hoodDoorState = vc:Cb2079GetHoodDoorStateInt()
                        d.hoodReady = garageSys:IsVehicleHoodReadyForEcu(v)
                        if not d.hoodReady then return "abort", "Panam B1 hood ECU readiness failed" end
                    end
                    if not ctx.data.panamModalOpenRequested then
                        ctx.data.panamModalOpenRequested = true
                        if not uiSys:OpenEcuLaptopForVehicle(v) then
                            return "abort", "OpenEcuLaptopForVehicle returned false for Panam B1"
                        end
                        return "wait"
                    end
                    local modalReady = uiSys:IsEcuLaptopOpen() and uiSys:HasActiveEcuController() and uiSys:IsEcuRootVisible()
                    if not modalReady then return "wait" end
                    if not ctx.data.panamModalReadyT then
                        ctx.data.panamModalReadyT = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.panamModalReadyT) < 1.0 then return "wait" end
                    d.modalOpen = true
                    d.slot = stateSys:GetSlotForRecord(v:GetRecordID())
                    ctx.data.panamSlot = d.slot
                    if d.slot < 17 or d.slot > 127 then return "abort", "Panam B1 did not allocate a dynamic ECU slot" end
                    local modeLabel = d.trunkFallback and "real trunk-fallback action + trunk + laptop prop + ECU modal" or "real hood action + hood + ECU modal"
                    return "done", "Panam B1 " .. modeLabel .. " + dynamic slot PASS | " .. telemetryText(d)
                end
            },
            helpers.requestScreenshotStep(name, "b1_panam_ecu_modal_open", { requireCapture = true }),
            helpers.requestKeyPulseStep("panam_b1_ecu_esc", "ESC", { holdMs = 140, requireAck = true }),
            helpers.waitGameplayReadyStep("wait_panam_b1_close_settle", 3.0),
            {
                name = "verify_panam_b1_ecu_closed",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not uiSys or uiSys:IsEcuLaptopOpen() or uiSys:HasActiveEcuController() then
                        return "abort", "Physical ESC did not close Panam B1 ECU"
                    end
                    ctx.data.b1Panam.modalOpen = false
                    if ctx.data.b1Panam.trunkFallback then
                        local v2 = ctx.data.pVeh
                        if v2 then pcall(function() v2:GetVehicleComponent():Cb2079DispatchRealTrunkEvent(false) end) end
                    end
                    return "done", "Panam B1 ECU closed cleanly | " .. telemetryText(ctx.data.b1Panam)
                end
            },
            {
                name = "cleanup_panam_b1_callable",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    cleanupPanam(ctx, helpers)
                    return "done", "Panam B1 cleanup complete | " .. telemetryText(ctx.data.b1Panam)
                end
            }
        }
        for _, step in ipairs(steps) do
            if type(step) == "table" and type(step.fn) == "function" then
                local innerFn = step.fn
                local cap = tonumber(step.timeoutSec) or 20.0
                local stepLabel = tostring(step.name)
                step.fn = function(ctx, task)
                    local okCall, status, msg = pcall(innerFn, ctx, task)
                    if not okCall then return abortPanamB1(ctx, "Step exception (" .. stepLabel .. "): " .. tostring(status)) end
                    if status == "abort" then return abortPanamB1(ctx, tostring(msg or ("Abort in " .. stepLabel))) end
                    if status == "wait" and ctx.stepElapsed >= math.max(1.0, cap - 1.5) then
                        return abortPanamB1(ctx, "Step near-timeout guard (" .. stepLabel .. ")")
                    end
                    return status, msg
                end
            end
        end
        return steps
    end)

    register("probe_panam_turret_control", function(helpers, params)
        local name = "probe_panam_turret_control"
        local tdata = nil

        local function a2Summary(d)
            d = d or {}
            return string.format(
                "armed=%s weaponCount=%s weaponCountIn=%s weaponItemIn=%s enteredVia=%s vehStateIn=%s factIn=%s mountedOk=%s weaponAimDelta=%.2f camAimDelta=%.2f turretMeshRotates=%s shotEvents=%s ammoBefore/After=%s/%s stillMountedAfterFire=%s ecuElig=%s questMarked=%s shotObserveOk=%s",
                tostring(d.armed), tostring(d.weaponCount), tostring(d.weaponCountIn), tostring(d.activeWeaponsIn or ""),
                tostring(d.enteredVia or "none"), tostring(d.vehStateIn), tostring(d.factIn), tostring(d.mountedStateOk),
                tonumber(d.weaponAimDeltaDeg) or 0.0, tonumber(d.camAimDeltaDeg) or 0.0,
                tostring(d.turretMeshRotatesWithMouse), tostring(d.shotEvents), tostring(d.ammoBefore), tostring(d.ammoAfter),
                tostring(d.stillMountedAfterFire), tostring(d.ecuElig), tostring(d.questMarked), tostring(d.shotObserveOk))
        end

        local function abortPanamA2(ctx, message)
            ctx.data.shotWindowOpen = false
            cleanupPanam(ctx, helpers)
            return "abort", "A2_TURRET_RESULT " .. tostring(message) .. " | " .. a2Summary(ctx.data.a2)
        end

        local function captureA2Entry(ctx, keyName)
            local d = ctx.data.a2
            local state = readPanamMountedState(d.driverCombatVal)
            local weapons = snapshotPanamWeapons(ctx.data.pVeh)
            d.vehStateIn = state.vehState
            d.dcWeaponTypeIn = state.dcWeaponType
            d.factIn = state.fact
            d.mountedDriverIn = state.mountedDriver
            d.driverCombatTppIn = state.driverCombatTpp
            d.activeWeaponsIn = weapons.itemText
            d.weaponOffsetsIn = weapons.offsetsText
            d.weaponCountIn = weapons.count
            d.mountedStateOk = (state.vehState == d.driverCombatVal or state.fact > (tonumber(d.fact0) or 0))
            if d.mountedStateOk then d.enteredVia = keyName end
            return state, weapons
        end

        local function entryPollStep(label, keyName, limitSec, isFinal)
            return {
                name = label,
                timeoutSec = limitSec + 3.0,
                fn = function(ctx, _)
                    local d = ctx.data.a2
                    if d.mountedStateOk then
                        return "done", "Already in mounted combat; preserving enteredVia=" .. tostring(d.enteredVia) .. " vehState=" .. tostring(readPanamMountedState(d.driverCombatVal).vehState)
                    end
                    local state = readPanamMountedState(d.driverCombatVal)
                    local transitionSeen = state.vehState == d.driverCombatVal
                        or (state.fact > (tonumber(d.fact0) or 0) and state.vehState ~= (tonumber(d.vehState0) or -1))
                    if transitionSeen then
                        local _, weapons = captureA2Entry(ctx, keyName)
                        d.mountedStateOk = true
                        d.enteredVia = keyName
                        return "done", string.format("Panam entered mounted combat via=%s vehState=%s fact=%s dcWeaponType=%s weapons=%s offsets=%s diag=%s",
                            tostring(d.enteredVia), tostring(d.vehStateIn), tostring(d.factIn), tostring(d.dcWeaponTypeIn),
                            d.activeWeaponsIn, d.weaponOffsetsIn, tostring(weapons.diag))
                    end
                    if ctx.stepElapsed >= limitSec then
                        local _, weapons = captureA2Entry(ctx, keyName)
                        if isFinal then
                            return "abort", string.format(
                                "Panam did not enter mounted combat enteredVia=%s vehState0=%s vehStateIn=%s DRIVER_COMBAT_VAL=%s fact0=%s factIn=%s weaponCount=%s diag=%s",
                                tostring(d.enteredVia), tostring(d.vehState0), tostring(d.vehStateIn), tostring(d.driverCombatVal),
                                tostring(d.fact0), tostring(d.factIn), tostring(weapons.count), tostring(weapons.diag))
                        end
                        return "done", "Mounted combat not observed after " .. keyName .. "; trying next physical binding"
                    end
                    return "wait"
                end
            }
        end

        local function conditionalMountKeyStep(label, keyName)
        local ks = helpers.requestKeyPulseStep(label, keyName, { holdMs = 140, requireAck = true })
        local innerFn = ks.fn
        return {
            name = label,
            timeoutSec = ks.timeoutSec or 14.0,
            abortOnTimeout = true,
            fn = function(ctx, task)
                local d = ctx.data.a2
                if d and d.mountedStateOk then return "done", "Already in mounted combat; skipping " .. keyName end
                return innerFn(ctx, task)
            end
        }
    end

    local function a2StillMounted(ctx)
            local d = ctx.data.a2
            local v = ctx.data.pVeh
            if not v then return false, nil, nil end
            local state = readPanamMountedState(d.driverCombatVal)
            local weapons = snapshotPanamWeapons(v)
            local okDriver = false
            pcall(function() okDriver = v:IsAttached() and v:IsPlayerDriver() end)
            local mounted = okDriver and (state.vehState == d.driverCombatVal or state.mountedDriver or d.mountedStateOk == true)
            return mounted, state, weapons
        end

        local steps = {
            helpers.waitGameplayReadyStep("panam_a2_wait_ready", 3.0),
            {
                name = "wait_panam_a2_state_restored",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    tdata = ctx.data
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not stateSys then return "abort", "Missing Edgerunners2079StateSystem" end
                    if not ctx.data.a2 then
                        ctx.data.a2 = newTelemetry()
                        ctx.data.a2.driverCombatVal = panamDriverCombatValue()
                        ctx.data.a2.enteredVia = "none"
                    end
                    tdata = ctx.data
                    if ctx.data.preexistingSlot == nil then
                        ctx.data.preexistingSlot = stateSys:GetSlotForRecord(TweakDBID.new(PANAM_RECORD))
                    end
                    if stateSys:IsMeleeOnlyEnabled() then
                        return "abort", "A2 aborted: melee-only mode is ON; mounted weapons are intentionally disarmed"
                    end
                    if ctx.data.shotObserveOk == nil then
                        local okObserve, observeErr = pcall(Observe, "VehicleComponent", "OnWeaponShootEvent", function(_self, _evt)
                            if tdata and tdata.shotWindowOpen then
                                tdata.shotEvents = (tdata.shotEvents or 0) + 1
                            end
                        end)
                        ctx.data.shotObserveOk = okObserve
                        ctx.data.a2.shotObserveOk = okObserve
                        ctx.data.a2.shotObserveError = okObserve and "" or tostring(observeErr)
                    end
                    if not stateSys:IsStateRestored() then return "wait" end
                    return "done", "Panam A2 ready >=3s, state restored, meleeOnly=false, DRIVER_COMBAT_VAL=" .. tostring(ctx.data.a2.driverCombatVal) .. ", shotObserveOk=" .. tostring(ctx.data.shotObserveOk)
                end
            },
            {
                name = "verify_panam_a2_record_icon_name",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local info, err = verifyPanamRecord(stateSys)
                    if not info then return "abort", err end
                    local d = ctx.data.a2
                    d.displayName = info.displayName
                    d.displayNameSource = info.displayNameSource
                    d.heroLore = info.heroLore
                    return "done", string.format(
                        "Panam A2 record OK path=%s appearance=%s icon=%s displayName=%s via=%s priority=%s package=%s driverCombat=%s weapons=%s heroLore=%s",
                        info.entityPath, info.appearance, info.icon, info.displayName, info.displayNameSource, info.priority,
                        info.dataPackage, info.driverCombat, table.concat(info.weaponFlatValues, ","), info.heroLoreSource)
                end
            },
            {
                name = "stage_panam_a2_open_road",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    if not garageSys or not uiSys or not Game.GetPlayer() then return "abort", "Missing garage/UI/player for Panam A2" end
                    if uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
                    if not garageSys:PrepareShowcaseStage() then return "abort", "PrepareShowcaseStage failed for Panam A2" end
                    return "done", "Open-road Panam A2 stage prepared"
                end
            },
            helpers.waitGameplayReadyStep("wait_panam_a2_stage_3s", 3.0),
            {
                name = "summon_and_settle_panam_a2",
                timeoutSec = 35.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local vs = Game.GetVehicleSystem()
                    if not garageSys or not vs then return "abort", "Missing garage/VehicleSystem for Panam A2" end
                    if not ctx.data.panamSpawnRequested then
                        ctx.data.panamSpawnRequested = true
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, TweakDBID.new(PANAM_RECORD), false)
                        return "wait"
                    end
                    local v = ctx.data.pVeh
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and cand:GetRecordID().hash == TweakDBID.new(PANAM_RECORD).hash then
                            v = cand
                            ctx.data.pVeh = v
                        else
                            return "wait"
                        end
                    end
                    if not ctx.data.panamSettleT then
                        v:TurnEngineOn(true)
                        v:ForceBrakesUntilStoppedOrFor(10.0)
                        ctx.data.panamSettleT = ctx.stepElapsed
                        return "wait"
                    end
                    v:TurnEngineOn(true)
                    v:ForceBrakesUntilStoppedOrFor(10.0)
                    local settleSec = ctx.stepElapsed - ctx.data.panamSettleT
                    local vz = math.abs(v:GetLinearVelocity().z)
                    ctx.data.a2.summonSettleSec = settleSec
                    ctx.data.a2.verticalSpeed = vz
                    if settleSec < 3.0 or vz > 0.2 then return "wait" end
                    return "done", string.format("Panam A2 attached, engine ON, settled %.2fs verticalSpeed=%.3f", settleSec, vz)
                end
            },
            helpers.waitGameplayReadyStep("wait_panam_a2_summon_3s", 3.0),
            {
                name = "verify_panam_a2_native_weapons",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local v = ctx.data.pVeh
                    if not v or not v:IsAttached() then return "abort", "Panam missing before native weapon verification" end
                    local d = ctx.data.a2
                    local comp = nil
                    pcall(function() comp = v:FindComponentByName(CName.new("EntitySpawner7754")) end)
                    d.entitySpawner7754Found = comp ~= nil
                    d.entitySpawner7754Enabled = false
                    if comp then pcall(function() d.entitySpawner7754Enabled = comp:IsEnabled() == true end) end
                    local weapons = snapshotPanamWeapons(v)
                    d.armed = weapons.armed
                    d.weaponCount = weapons.count
                    d.weaponItem = weapons.itemText
                    d.weaponOffsets = weapons.offsetsText
                    d.activeWeapons0 = weapons.itemText
                    d.ammo0 = weapons.primaryAmmo
                    if weapons.armed or ctx.stepElapsed >= 12.0 then
                        return "done", string.format("Panam pre-mount weapon snapshot armed=%s preCount=%d EntitySpawner7754=%s/%s weapons=%s offsets=%s diag=%s (continuing to mount to test active weapons)",
                            tostring(weapons.armed), weapons.count, tostring(d.entitySpawner7754Found), tostring(d.entitySpawner7754Enabled), weapons.itemText, weapons.offsetsText, tostring(weapons.diag))
                    end
                    return "wait"
                end
            },
            {
                name = "mount_panam_a2_driver",
                timeoutSec = 20.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.pVeh
                    if not garageSys or not v or not v:IsAttached() then return "abort", "Missing garage/Panam before A2 mount" end
                    if not ctx.data.panamMountRequested then
                        ctx.data.panamMountRequested = true
                        local okMount, mountRet = pcall(function() return garageSys:MountPlayerInVehicle(v) end)
                        ctx.data.a2.mountCallOk = okMount
                        ctx.data.a2.mountReturn = tostring(mountRet)
                        if not okMount or mountRet == false then return "abort", "MountPlayerInVehicle failed for Panam A2: " .. tostring(mountRet) end
                        return "wait"
                    end
                    if not v:IsPlayerDriver() then return "wait" end
                    ctx.data.a2.mounted = true
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if stateSys then
                        ctx.data.a2.slot = stateSys:GetSlotForRecord(v:GetRecordID())
                        ctx.data.panamSlot = ctx.data.a2.slot
                    end
                    return "done", "Panam A2 player is driver; beginning >=3s gameplay-ready mount settle"
                end
            },
            helpers.waitGameplayReadyStep("wait_panam_a2_mount_3s", 3.0),
            {
                name = "baseline_panam_a2_mounted_combat",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local v = ctx.data.pVeh
                    if not stateSys or not garageSys or not v or not v:IsPlayerDriver() then return "abort", "Panam A2 driver/gates unavailable at baseline" end
                    local d = ctx.data.a2
                    local gatesOk, gatesErr = readPanamGates(v, stateSys, garageSys, d)
                    if not gatesOk then return "abort", gatesErr end
                    local state = readPanamMountedState(d.driverCombatVal)
                    local weapons = snapshotPanamWeapons(v)
                    d.vehState0 = state.vehState
                    d.dcWeaponType0 = state.dcWeaponType
                    d.fact0 = state.fact
                    d.mountedDriver0 = state.mountedDriver
                    d.mountSettleSec = 3.0
                    d.activeWeapons0 = weapons.itemText
                    d.ammo0 = weapons.primaryAmmo
                    d.weaponCountAfterMount = weapons.count
                    return "done", string.format("Panam A2 baseline vehState0=%s dcWeaponType0=%s fact0=%s mountedDriver=%s weapons=%s offsets=%s | %s",
                        tostring(d.vehState0), tostring(d.dcWeaponType0), tostring(d.fact0), tostring(d.mountedDriver0),
                        weapons.itemText, weapons.offsetsText, telemetryText(d))
                end
            },
            conditionalMountKeyStep("panam_enter_alt", "ALT"),
            entryPollStep("poll_panam_enter_alt", "ALT", 5.0, false),
            conditionalMountKeyStep("panam_enter_1", "1"),
            entryPollStep("poll_panam_enter_1", "1", 4.0, false),
            conditionalMountKeyStep("panam_enter_b", "B"),
            entryPollStep("poll_panam_enter_b", "B", 4.0, true),
            {
                name = "baseline_panam_a2_manual_aim",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local mounted, state, weapons = a2StillMounted(ctx)
                    if not mounted then return "abort", "Panam not still mounted before manual aim" end
                    local player = Game.GetPlayer()
                    local d = ctx.data.a2
                    d.yawA = weapons.items[1] and weapons.items[1].yaw or nil
                    d.camYawA, d.camPitchA = cameraAimAngles()
                    d.vehStateAimA = state.vehState
                    return "done", string.format("Panam aim baseline yawA=%s camYawA=%s vehState=%s weapons=%s offsets=%s",
                        tostring(d.yawA), tostring(d.camYawA), tostring(state.vehState), weapons.itemText, weapons.offsetsText)
                end
            },
            helpers.requestMouseStep("panam_aim_left", { dx = -420, dy = -30, steps = 14 }, { requireAck = true }),
            panamSettleStep("wait_panam_aim_left_1_5s", 1.5),
            {
                name = "sample_panam_a2_aim_left",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local mounted, state, weapons = a2StillMounted(ctx)
                    local player = Game.GetPlayer()
                    local d = ctx.data.a2
                    d.mountedAfterAimLeft = mounted
                    d.yawB = weapons.items[1] and weapons.items[1].yaw or nil
                    d.camYawB, d.camPitchB = cameraAimAngles()
                    d.camPitchDelta1 = tonumber(d.camPitchB) and tonumber(d.camPitchA) and (d.camPitchB - d.camPitchA) or 0.0
                    d.yawDelta1 = wrappedYawDelta(d.yawA, d.yawB)
                    d.camYawDelta1 = wrappedYawDelta(d.camYawA, d.camYawB)
                    d.activeWeaponsAimLeft = weapons.itemText
                    if not mounted then return "abort", "Panam exited mounted combat during left aim" end
                    return "done", string.format("Panam aim left yawB=%s camYawB=%s yawDelta1=%.2f camYawDelta1=%.2f vehState=%s",
                        tostring(d.yawB), tostring(d.camYawB), d.yawDelta1, d.camYawDelta1, tostring(state.vehState))
                end
            },
            helpers.requestMouseStep("panam_aim_right", { dx = 840, dy = 60, steps = 20 }, { requireAck = true }),
            panamSettleStep("wait_panam_aim_right_1_5s", 1.5),
            {
                name = "sample_panam_a2_aim_right",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local mounted, state, weapons = a2StillMounted(ctx)
                    local player = Game.GetPlayer()
                    local d = ctx.data.a2
                    d.mountedAfterAimRight = mounted
                    d.yawC = weapons.items[1] and weapons.items[1].yaw or nil
                    d.camYawC, d.camPitchC = cameraAimAngles()
                    d.camPitchDelta2 = tonumber(d.camPitchC) and tonumber(d.camPitchB) and (d.camPitchC - d.camPitchB) or 0.0
                    d.yawDelta2 = wrappedYawDelta(d.yawB, d.yawC)
                    d.camYawDelta2 = wrappedYawDelta(d.camYawB, d.camYawC)
                    d.weaponAimDeltaDeg = math.abs(d.yawDelta1 or 0.0) + math.abs(d.yawDelta2 or 0.0)
                    d.camAimDeltaDeg = math.abs(d.camYawDelta1 or 0.0) + math.abs(d.camYawDelta2 or 0.0) + math.abs(d.camPitchDelta1 or 0.0) + math.abs(d.camPitchDelta2 or 0.0)
                    d.turretMeshRotatesWithMouse = d.weaponAimDeltaDeg >= 3.0
                    d.aimPass = mounted and (d.weaponAimDeltaDeg >= 3.0 or d.camAimDeltaDeg >= 8.0)
                    d.activeWeaponsAimRight = weapons.itemText
                    d.vehStateAfterAim = state.vehState
                    return "done", string.format("Panam aim result mounted=%s weaponAimDelta=%.2f camAimDelta=%.2f turretMeshRotates=%s aimPass=%s yawC=%s camYawC=%s weapons=%s offsets=%s",
                        tostring(mounted), d.weaponAimDeltaDeg, d.camAimDeltaDeg, tostring(d.turretMeshRotatesWithMouse),
                        tostring(d.aimPass), tostring(d.yawC), tostring(d.camYawC), weapons.itemText, weapons.offsetsText)
                end
            },
            helpers.requestScreenshotStep(name, "a2_panam_mounted_aim", { requireCapture = true }),
            {
                name = "prepare_panam_a2_fire",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local mounted, _, weapons = a2StillMounted(ctx)
                    if not mounted then return "abort", "Panam not mounted before physical fire test" end
                    ctx.data.shotEvents = 0
                    ctx.data.shotWindowOpen = true
                    ctx.data.a2.ammoBefore = weapons.primaryAmmo
                    ctx.data.a2.weaponCountBeforeFire = weapons.count
                    return "done", "Panam fire window open shotEvents=0 ammoBefore=" .. tostring(weapons.primaryAmmo)
                end
            },
            helpers.requestMouseStep("panam_fire_burst", { button = "LEFT", holdMs = 1300 }, { requireAck = true }),
            panamSettleStep("wait_panam_fire_burst_1s", 1.0),
            helpers.requestMouseStep("panam_fire_burst_aimed", { dx = 180, dy = -20, steps = 8, button = "LEFT", holdMs = 900 }, { requireAck = true }),
            {
                name = "measure_panam_a2_fire",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    ctx.data.shotWindowOpen = false
                    local mounted, state, weapons = a2StillMounted(ctx)
                    local d = ctx.data.a2
                    d.shotEvents = tonumber(ctx.data.shotEvents) or 0
                    d.ammoAfter = weapons.primaryAmmo
                    d.stillMountedAfterFire = mounted
                    d.vehStateAfterFire = state.vehState
                    d.activeWeaponsAfterFire = weapons.itemText
                    local ammoDropped = type(d.ammoBefore) == "number" and type(d.ammoAfter) == "number" and d.ammoBefore > d.ammoAfter
                    d.firePassed = d.shotEvents >= 1 or ammoDropped
                    return "done", string.format("Panam fire result shotEvents=%d ammoBefore/After=%s/%s ammoDropped=%s stillMountedAfterFire=%s vehState=%s firePass=%s",
                        d.shotEvents, tostring(d.ammoBefore), tostring(d.ammoAfter), tostring(ammoDropped), tostring(mounted),
                        tostring(state.vehState), tostring(d.firePassed))
                end
            },
            helpers.requestScreenshotStep(name, "a2_panam_fire_after", { requireCapture = true }),
            helpers.requestKeyPulseStep("panam_exit_mounted_b", "B", { holdMs = 140, requireAck = false }),
            {
                name = "unmount_panam_a2",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local player = Game.GetPlayer()
                    local v = ctx.data.pVeh
                    if not garageSys or not player or not v then return "abort", "Missing garage/player/Panam during A2 unmount" end
                    if not ctx.data.panamUnmountRequested then
                        ctx.data.panamUnmountRequested = true
                        pcall(function() garageSys:UnmountPlayerFromVehicle(v) end)
                        ctx.data.panamUnmountT = ctx.stepElapsed
                        return "wait"
                    end
                    if player:GetMountedVehicle() ~= nil or (ctx.stepElapsed - ctx.data.panamUnmountT) < 1.0 then return "wait" end
                    ctx.data.a2.unmounted = true
                    return "done", "Panam A2 unmounted after physical B exit"
                end
            },
            {
                name = "frame_panam_a2_exterior_turret",
                timeoutSec = 12.0,
                fn = function(ctx, _)
                    local player = Game.GetPlayer()
                    local v = ctx.data.pVeh
                    if not player or not v or not v:IsAttached() then return "abort", "Missing player/Panam for A2 exterior turret shot" end
                    local vp = v:GetWorldPosition()
                    local vr = v:GetWorldRight()
                    local vf = v:GetWorldForward()
                    local px = vp.x + vr.x * 5.0 + vf.x * 1.2
                    local py = vp.y + vr.y * 5.0 + vf.y * 1.2
                    local pz = vp.z + 0.35
                    local yawDeg = math.deg(atan2Compat(-(vp.x - px), vp.y - py))
                    Game.GetTeleportationFacility():Teleport(player, Vector4.new(px, py, pz, 1.0), EulerAngles.new(0.0, 0.0, yawDeg))
                    return "done", "Panam A2 roof-turret exterior framed"
                end
            },
            helpers.waitGameplayReadyStep("wait_panam_a2_exterior_3s", 3.0),
            helpers.requestScreenshotStep(name, "a2_panam_exterior_turret", { requireCapture = true }),
            {
                name = "result_panam_a2_turret_control",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local d = ctx.data.a2
                    local v = ctx.data.pVeh
                    if v then
                        local okFinalGates, finalErr = pcall(function()
                            local ps = v:GetVehiclePS()
                            d.ecuElig = ps:Cb2079IsEcuEligible() == true
                            d.questMarked = ps:IsMarkedAsQuest() == true
                            d.questCallOk = true
                        end)
                        if not okFinalGates then
                            d.ecuElig = false
                            d.questCallOk = false
                            d.finalGateError = tostring(finalErr)
                        end
                    else
                        d.ecuElig = false
                        d.questCallOk = false
                    end
                    local corePass = d.armed == true and (tonumber(d.weaponCountIn) or 0) > 0
                        and d.mountedStateOk == true and d.aimPass == true and d.firePassed == true
                        and d.stillMountedAfterFire == true and d.ecuElig == true
                        and d.questCallOk == true and d.questMarked == false
                    cleanupPanam(ctx, helpers)
                    if corePass then return "done", "A2_TURRET_RESULT PASS | " .. a2Summary(d) end
                    return "abort", string.format(
                        "FAIL core contract armed=%s weaponCountIn=%s mountedOk=%s aimPass=%s firePass=%s stillMountedAfterFire=%s ecuElig=%s questCallOk=%s questMarked=%s",
                        tostring(d.armed), tostring(d.weaponCountIn), tostring(d.mountedStateOk), tostring(d.aimPass),
                        tostring(d.firePassed), tostring(d.stillMountedAfterFire), tostring(d.ecuElig),
                        tostring(d.questCallOk), tostring(d.questMarked))
                end
            }
        }
        for _, step in ipairs(steps) do
            if type(step) == "table" and type(step.fn) == "function" then
                local innerFn = step.fn
                local cap = tonumber(step.timeoutSec) or 20.0
                local stepLabel = tostring(step.name)
                step.fn = function(ctx, task)
                    tdata = ctx.data
                    local okCall, status, msg = pcall(innerFn, ctx, task)
                    if not okCall then return abortPanamA2(ctx, "Step exception (" .. stepLabel .. "): " .. tostring(status)) end
                    if status == "abort" then return abortPanamA2(ctx, tostring(msg or ("Abort in " .. stepLabel))) end
                    if status == "wait" and ctx.stepElapsed >= math.max(1.0, cap - 1.5) then
                        return abortPanamA2(ctx, "Step near-timeout guard (" .. stepLabel .. ")")
                    end
                    return status, msg
                end
            end
        end
        return steps
    end)

    register("probe_panam_turret_melee_only", function(helpers, params)
        local name = "probe_panam_turret_melee_only"
        local function moSummary(d)
            d = d or {}
            return string.format(
                "initialMelee=%s offEntered=%s offVehState=%s onBlocked=%s onMaxVehState=%s onSamples=%s onShots=%s onAmmo=%s->%s onStillDriver=%s sceneTier=%s offReentered=%s cleanupDone=%s",
                tostring(d.initialMelee), tostring(d.offEntered), tostring(d.offVehStateIn), tostring(d.blockedOn),
                tostring(d.onMaxVehState), tostring(d.onSamples), tostring(d.onShots), tostring(d.onAmmoBefore),
                tostring(d.onAmmoAfter), tostring(d.onStillDriver), tostring(d.sceneTier), tostring(d.offReentered),
                tostring(d.cleanupDone))
        end
        local function moRestoreState(ctx)
            ctx.data.moFireWindow = false
            local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
            local initial = (ctx.data.mo and ctx.data.mo.initialMelee == true)
            if stateSys then pcall(function() stateSys:SetMeleeOnlyEnabled(initial) end) end
            if not ctx.data.panamCleaned then cleanupPanam(ctx, helpers) end
        end
        local function moAbort(ctx, msg)
            moRestoreState(ctx)
            return "abort", "PANAM_MELEE_ONLY_FAIL " .. tostring(msg) .. " | " .. moSummary(ctx.data.mo)
        end
        local function moConditionalKey(label, keyName, flagField)
            local ks = helpers.requestKeyPulseStep(label, keyName, { holdMs = 140, requireAck = true })
            local innerFn = ks.fn
            return {
                name = label,
                timeoutSec = ks.timeoutSec or 14.0,
                abortOnTimeout = true,
                fn = function(ctx, task)
                    local d = ctx.data.mo
                    if d and d[flagField] then return "done", "Skipping " .. keyName .. " (already satisfied)" end
                    return innerFn(ctx, task)
                end
            }
        end
        local function moPollOff(label, limitSec, doneField, keyLabel)
            return {
                name = label,
                timeoutSec = limitSec + 3.0,
                fn = function(ctx, _)
                    local d = ctx.data.mo
                    local state = readPanamMountedState(d.dcv)
                    if state.vehState == d.dcv then
                        d[doneField] = true
                        d.offVehStateIn = state.vehState
                        return "done", "Mounted combat state reached (" .. doneField .. ") via " .. keyLabel .. " vehState=" .. tostring(state.vehState)
                    end
                    if ctx.stepElapsed >= limitSec then
                        if doneField == "offEntered" and not ctx.data.moOffFallbackDone then
                            return "done", "Mounted combat not observed via " .. keyLabel .. " within window; trying fallback binding"
                        end
                        return "done", "Mounted combat not observed via " .. keyLabel .. " in this poll window"
                    end
                    return "wait"
                end
            }
        end
        local function moPollBlock(label, limitSec)
            return {
                name = label,
                timeoutSec = limitSec + 3.0,
                fn = function(ctx, _)
                    local d = ctx.data.mo
                    local state = readPanamMountedState(d.dcv)
                    local st = tonumber(state.vehState) or -1
                    d.onSamples = (tonumber(d.onSamples) or 0) + 1
                    if st > (tonumber(d.onMaxVehState) or -1) then d.onMaxVehState = st end
                    if st == d.dcv then
                        return "abort", string.format("Melee-only ON failed to block mounted turret state: vehState=%d dcv=%d after %.2fs", st, d.dcv, ctx.stepElapsed)
                    end
                    if ctx.stepElapsed >= limitSec then return "done" end
                    return "wait"
                end
            }
        end
        local function moWaitDriveAndUnmount(label, doUnmount, timeoutSec)
            return {
                name = label,
                timeoutSec = timeoutSec,
                fn = function(ctx, _)
                    local d = ctx.data.mo
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local player = Game.GetPlayer()
                    local v = ctx.data.pVeh
                    if not v or not garageSys or not player then return "abort", "Missing vehicle/garage/player during drive/unmount wait" end
                    local state = readPanamMountedState(d.dcv)
                    if state.vehState == d.dcv then
                        ctx.data.moDriveSince = nil
                        return "wait"
                    end
                    if not ctx.data.moDriveSince then
                        ctx.data.moDriveSince = ctx.stepElapsed
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.moDriveSince) < 1.5 then return "wait" end
                    if doUnmount then
                        if not ctx.data.moUnmounted then
                            if v:IsPlayerDriver() or player:GetMountedVehicle() ~= nil then
                                pcall(function() garageSys:UnmountPlayerFromVehicle(v) end)
                            end
                            ctx.data.moUnmountT = ctx.stepElapsed
                            ctx.data.moUnmounted = true
                            return "wait"
                        end
                        if player:GetMountedVehicle() ~= nil or (ctx.stepElapsed - ctx.data.moUnmountT) < 1.5 then
                            return "wait"
                        end
                    end
                    ctx.data.moDriveSince = nil
                    ctx.data.moUnmounted = nil
                    return "done", "Back in drive PSM" .. (doUnmount and " and unmounted" or "")
                end
            }
        end

        local steps = {
            helpers.waitGameplayReadyStep("panam_mo_wait_ready", 3.0),
            {
                name = "init_panam_melee_only_probe",
                timeoutSec = 25.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    if not stateSys then return "abort", "Missing Edgerunners2079StateSystem" end
                    if not stateSys:IsStateRestored() then return "wait" end
                    if not ctx.data.mo then
                        ctx.data.preexistingSlot = stateSys:GetSlotForRecord(TweakDBID.new(PANAM_RECORD))
                        ctx.data.mo = {
                            dcv = panamDriverCombatValue(),
                            initialMelee = stateSys:IsMeleeOnlyEnabled() == true,
                            onSamples = 0,
                            onMaxVehState = -1,
                            onShots = 0
                        }
                    end
                    local d = ctx.data.mo
                    stateSys:SetMeleeOnlyEnabled(false)
                    if stateSys:IsMeleeOnlyEnabled() then return "abort", "Failed to clear melee_only at probe start" end
                    if ctx.data.moObserveOk == nil then
                        local okObserve = pcall(Observe, "VehicleComponent", "OnWeaponShootEvent", function(_self, _evt)
                            if ctx.data.moFireWindow then
                                ctx.data.moShots = (tonumber(ctx.data.moShots) or 0) + 1
                            end
                        end)
                        ctx.data.moObserveOk = okObserve
                    end
                    return "done", string.format("Panam melee-only probe initialized dcv=%s initialMelee=%s observe=%s",
                        tostring(d.dcv), tostring(d.initialMelee), tostring(ctx.data.moObserveOk))
                end
            },
            {
                name = "stage_panam_melee_only_open_road",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local uiSys = helpers.getSystem("Edgerunners2079GarageUI")
                    local vs = Game.GetVehicleSystem()
                    if not garageSys or not uiSys or not vs or not Game.GetPlayer() then return "abort", "Missing garage/UI/VehicleSystem/player" end
                    if uiSys:IsEcuLaptopOpen() then uiSys:CloseEcuLaptop() end
                    if not garageSys:PrepareShowcaseStage() then return "abort", "PrepareShowcaseStage failed for Panam melee-only probe" end
                    vs:EnablePlayerVehicle(PANAM_RECORD, true, false)
                    return "done", "Open-road stage prepared and Panam enabled"
                end
            },
            helpers.waitGameplayReadyStep("wait_panam_mo_stage_3s", 3.0),
            {
                name = "summon_and_settle_panam_melee_only",
                timeoutSec = 35.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local vs = Game.GetVehicleSystem()
                    local v = ctx.data.pVeh
                    if not garageSys or not vs then return "abort", "Missing garage/VehicleSystem for Panam summon" end
                    if not ctx.data.panamSpawnRequested then
                        ctx.data.panamSpawnRequested = true
                        vs:SpawnPlayerVehicle(gamedataVehicleType.Car, TweakDBID.new(PANAM_RECORD), false)
                        return "wait"
                    end
                    if not v or not v:IsAttached() then
                        local cand = garageSys:GetLastAttachedVehicle()
                        if cand and cand:IsAttached() and cand:GetRecordID().hash == TweakDBID.new(PANAM_RECORD).hash then
                            v = cand
                            ctx.data.pVeh = v
                        else
                            return "wait"
                        end
                    end
                    if not ctx.data.moSummonSettleT then
                        v:TurnEngineOn(true)
                        v:ForceBrakesUntilStoppedOrFor(10.0)
                        ctx.data.moSummonSettleT = ctx.stepElapsed
                        return "wait"
                    end
                    v:TurnEngineOn(true)
                    v:ForceBrakesUntilStoppedOrFor(10.0)
                    if (ctx.stepElapsed - ctx.data.moSummonSettleT) < 3.0 or math.abs(v:GetLinearVelocity().z) > 0.2 then return "wait" end
                    return "done", "Panam attached and settled >=3s for melee-only probe"
                end
            },
            helpers.waitGameplayReadyStep("wait_panam_mo_summon_3s", 3.0),
            {
                name = "mount_panam_melee_only_driver",
                timeoutSec = 30.0,
                fn = function(ctx, _)
                    local garageSys = helpers.getSystem("Edgerunners2079GarageTuningSystem")
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.pVeh
                    if not garageSys or not v or not v:IsAttached() then return "abort", "Missing garage/Panam for mount" end
                    if not ctx.data.moMountRequested then
                        ctx.data.moMountRequested = true
                        local okM, retM = pcall(function() return garageSys:MountPlayerInVehicle(v) end)
                        if not okM or retM == false then return "abort", "MountPlayerInVehicle failed: " .. tostring(retM) end
                        return "wait"
                    end
                    if not v:IsPlayerDriver() then return "wait" end
                    if not ctx.data.moMountSettleT then
                        ctx.data.moMountSettleT = ctx.stepElapsed
                        if stateSys then ctx.data.panamSlot = stateSys:GetSlotForRecord(v:GetRecordID()) end
                        return "wait"
                    end
                    if (ctx.stepElapsed - ctx.data.moMountSettleT) < 3.0 then return "wait" end
                    return "done", "Player is Panam driver with >=3s settle before turret tests"
                end
            },
            helpers.waitGameplayReadyStep("wait_panam_mo_mount_3s", 3.0),
            {
                name = "record_off_baseline_state",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.pVeh
                    if not stateSys or stateSys:IsMeleeOnlyEnabled() then return "abort", "melee_only must be OFF at baseline" end
                    local st = readPanamMountedState(ctx.data.mo.dcv)
                    ctx.data.mo.offVehState0 = st.vehState
                    if st.vehState == ctx.data.mo.dcv then return "abort", "Already in DriverCombat before OFF baseline key" end
                    return "done", "OFF baseline drive vehState=" .. tostring(st.vehState)
                end
            },
            moConditionalKey("panam_mo_off_key_alt", "ALT", "offEntered"),
            moPollOff("panam_mo_off_poll_alt", 4.5, "offEntered", "ALT"),
            moConditionalKey("panam_mo_off_key_1", "1", "offEntered"),
            moPollOff("panam_mo_off_poll_1", 4.0, "offEntered", "1"),
            {
                name = "verify_melee_off_turret_works",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local d = ctx.data.mo
                    local v = ctx.data.pVeh
                    local weapons = snapshotPanamWeapons(v)
                    d.offWeaponCountIn = weapons.count
                    if not d.offEntered or weapons.count <= 0 then
                        return "abort", string.format("Expected Panam turret active with melee_only OFF: entered=%s weaponCount=%d", tostring(d.offEntered), weapons.count)
                    end
                    return "done", "melee_only OFF turret entered + weapon materialized (" .. moSummary(d) .. ")"
                end
            },
            helpers.requestKeyPulseStep("panam_mo_exit_combat_b", "B", { holdMs = 140, requireAck = false }),
            moWaitDriveAndUnmount("panam_mo_return_to_drive_before_on", false, 15.0),
            {
                name = "enable_melee_only_for_turret",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local v = ctx.data.pVeh
                    if not stateSys or not v then return "abort", "Missing stateSys/Panam before enabling melee_only" end
                    stateSys:SetMeleeOnlyEnabled(true)
                    if not stateSys:IsMeleeOnlyEnabled() then return "abort", "SetMeleeOnlyEnabled(true) did not stick" end
                    local d = ctx.data.mo
                    pcall(function()
                        local defs = GetAllBlackboardDefs().PlayerStateMachine
                        local bb = Game.GetBlackboardSystem():GetLocalInstanced(Game.GetPlayer():GetEntityID(), defs)
                        d.sceneTier = tonumber(bb:GetInt(defs.SceneTier)) or -1
                    end)
                    if (tonumber(d.sceneTier) or 0) >= 3 then return "abort", "SceneTier >= 3 exempts combat lockout; refusing to run in exempt scene" end
                    local weapons = snapshotPanamWeapons(v)
                    d.onAmmoBefore = weapons.primaryAmmo
                    d.onWeaponCountBefore = weapons.count
                    ctx.data.moShots = 0
                    d.onSamples = 0
                    d.onMaxVehState = -1
                    ctx.data.moFireWindow = false
                    return "done", string.format("melee_only ON sceneTier=%s onAmmoBefore=%s weapons=%s", tostring(d.sceneTier), tostring(d.onAmmoBefore), weapons.itemText)
                end
            },
            moPollBlock("panam_mo_on_block_initial_settle", 1.5),
            moConditionalKey("panam_mo_on_key_alt", "ALT", "neverFlag"),
            moPollBlock("panam_mo_on_block_after_alt", 4.0),
            moConditionalKey("panam_mo_on_key_1", "1", "neverFlag"),
            moPollBlock("panam_mo_on_block_after_1", 2.5),
            {
                name = "open_melee_only_fire_window",
                timeoutSec = 5.0,
                fn = function(ctx, _)
                    ctx.data.moShots = 0
                    ctx.data.moFireWindow = true
                    return "done", "Fire window open during melee_only ON"
                end
            },
            helpers.requestMouseStep("panam_mo_on_left_mouse_fire", { button = "LEFT", holdMs = 700 }, { requireAck = true }),
            moPollBlock("panam_mo_on_block_after_fire", 1.5),
            {
                name = "verify_melee_only_turret_blocked",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    ctx.data.moFireWindow = false
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    local d = ctx.data.mo
                    local v = ctx.data.pVeh
                    if not v or not v:IsAttached() or not v:IsPlayerDriver() then
                        return "abort", "Player no longer Panam driver during melee_only block test"
                    end
                    local st = readPanamMountedState(d.dcv)
                    local weapons = snapshotPanamWeapons(v)
                    d.onAmmoAfter = weapons.primaryAmmo
                    d.onShots = tonumber(ctx.data.moShots) or 0
                    d.onStillDriver = v:IsPlayerDriver() == true
                    local ammoDropped = type(d.onAmmoBefore) == "number" and type(d.onAmmoAfter) == "number" and d.onAmmoAfter < d.onAmmoBefore
                    if st.vehState == d.dcv or d.onShots > 0 or ammoDropped then
                        return "abort", string.format("Turret fired or entered combat during melee_only ON: vehState=%s shots=%d ammo=%s->%s",
                            tostring(st.vehState), d.onShots, tostring(d.onAmmoBefore), tostring(d.onAmmoAfter))
                    end
                    d.blockedOn = stateSys:IsMeleeOnlyEnabled() == true
                    if not d.blockedOn then return "abort", "melee_only fact cleared unexpectedly during block window" end
                    return "done", "melee_only ON suppressed turret mount and fire (" .. moSummary(d) .. ")"
                end
            },
            {
                name = "disable_melee_only_for_restore_check",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    stateSys:SetMeleeOnlyEnabled(false)
                    if stateSys:IsMeleeOnlyEnabled() then return "abort", "Failed to clear melee_only for restore check" end
                    return "done", "melee_only restored OFF"
                end
            },
            panamSettleStep("panam_mo_off_restore_settle_1s", 1.0),
            moConditionalKey("panam_mo_reentry_key_alt", "ALT", "offReentered"),
            moPollOff("panam_mo_reentry_poll_alt", 4.5, "offReentered", "ALT"),
            moConditionalKey("panam_mo_reentry_key_1", "1", "offReentered"),
            moPollOff("panam_mo_reentry_poll_1", 4.0, "offReentered", "1"),
            {
                name = "verify_melee_off_turret_restored",
                timeoutSec = 10.0,
                fn = function(ctx, _)
                    local d = ctx.data.mo
                    if not d.offReentered then return "abort", "Panam turret did not re-enter mounted combat after melee_only OFF" end
                    return "done", "Panam turret re-entered after melee_only OFF (" .. moSummary(d) .. ")"
                end
            },
            helpers.requestKeyPulseStep("panam_mo_exit_combat_final_b", "B", { holdMs = 140, requireAck = false }),
            moWaitDriveAndUnmount("panam_mo_final_unmount", true, 20.0),
            {
                name = "cleanup_panam_melee_only_result",
                timeoutSec = 15.0,
                fn = function(ctx, _)
                    local stateSys = helpers.getSystem("Edgerunners2079StateSystem")
                    moRestoreState(ctx)
                    ctx.data.mo.cleanupDone = true
                    if not stateSys or stateSys:IsMeleeOnlyEnabled() ~= ctx.data.mo.initialMelee then
                        return "abort", "Initial melee_only fact not restored in cleanup"
                    end
                    local d = ctx.data.mo
                    if d.offEntered and d.blockedOn and d.offReentered then
                        return "done", "PANAM_MELEE_ONLY_PASS | " .. moSummary(d)
                    end
                    return "abort", "Core melee-only turret assertions incomplete | " .. moSummary(d)
                end
            }
        }
        for _, step in ipairs(steps) do
            if type(step) == "table" and type(step.fn) == "function" then
                local innerFn = step.fn
                local cap = tonumber(step.timeoutSec) or 20.0
                local stepLabel = tostring(step.name)
                step.fn = function(ctx, task)
                    local okCall, status, msg = pcall(innerFn, ctx, task)
                    if not okCall then return moAbort(ctx, "Step exception (" .. stepLabel .. "): " .. tostring(status)) end
                    if status == "abort" then return moAbort(ctx, tostring(msg or ("Abort in " .. stepLabel))) end
                    if status == "wait" and ctx.stepElapsed >= math.max(1.0, cap - 1.5) then
                        return moAbort(ctx, "Step near-timeout guard (" .. stepLabel .. ")")
                    end
                    return status, msg
                end
            end
        end
        return steps
    end)
end
