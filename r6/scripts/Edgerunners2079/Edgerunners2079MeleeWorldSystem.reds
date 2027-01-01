module Edgerunners2079

public class Cb2079NpcConvertDelayCallback extends DelayCallback {
    public let system: wref<Edgerunners2079MeleeWorldSystem>;
    public let npc: wref<NPCPuppet>;
    public let entityId: EntityID;
    public let generation: Int32;

    public func Call() -> Void {
        let sys: ref<Edgerunners2079MeleeWorldSystem> = this.system;
        if IsDefined(sys) {
            sys.ExecuteDeferredNpcConversion(this.npc, this.entityId, this.generation);
        }
    }
}

public class Edgerunners2079MeleeWorldSystem extends ScriptableSystem {
    private let m_pendingNpcs: array<EntityID>;
    private let m_convertedNpcs: array<EntityID>;
    private let m_delayGen: Int32;

    public static func Get(gi: GameInstance) -> ref<Edgerunners2079MeleeWorldSystem> {
        return GameInstance.GetScriptableSystemsContainer(gi).Get(n"Edgerunners2079.Edgerunners2079MeleeWorldSystem") as Edgerunners2079MeleeWorldSystem;
    }

    public func OnRestored(saveVersion: Int32, gameVersion: Int32) -> Void {
        this.m_delayGen += 1;
        ArrayClear(this.m_pendingNpcs);
        ArrayClear(this.m_convertedNpcs);
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) || !stateSys.IsMeleeOnlyEnabled() {
            return;
        }
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        if IsDefined(player) {
            this.StripPlayerAmmoOneShot(player);
        }
    }

    public func OnDetach() -> Void {
        this.m_delayGen += 1;
        ArrayClear(this.m_pendingNpcs);
        ArrayClear(this.m_convertedNpcs);
    }

    public func StripPlayerAmmoOneShot(player: ref<PlayerPuppet>) -> Void {
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) || !stateSys.IsMeleeOnlyEnabled() {
            return;
        }
        if !IsDefined(player) || Cb2079QuestExemptions.IsExemptSceneForCombat(gi, player) {
            return;
        }
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(gi);
        if !IsDefined(ts) {
            return;
        }
        let ammoIds: array<TweakDBID>;
        ArrayPush(ammoIds, t"Ammo.HandgunAmmo");
        ArrayPush(ammoIds, t"Ammo.RifleAmmo");
        ArrayPush(ammoIds, t"Ammo.ShotgunAmmo");
        ArrayPush(ammoIds, t"Ammo.SniperAmmo");
        ArrayPush(ammoIds, t"Ammo.Special");
        let i: Int32 = 0;
        while i < ArraySize(ammoIds) {
            let qid: ItemID = ItemID.CreateQuery(ammoIds[i]);
            let qty: Int32 = ts.GetItemQuantity(player, qid);
            if qty > 0 {
                ts.RemoveItem(player, qid, qty);
            }
            i += 1;
        }
    }

    public func ClearNpcTracking(entityId: EntityID) -> Void {
        ArrayRemove(this.m_pendingNpcs, entityId);
        ArrayRemove(this.m_convertedNpcs, entityId);
    }

    private func OnCb2079NpcDeathCleanupRequest(request: ref<Cb2079NpcDeathCleanupRequest>) -> Void {
        if IsDefined(request) {
            this.ClearNpcTracking(request.entityId);
        }
    }

    private func OnCb2079NpcMeleeConvertRequest(request: ref<Cb2079NpcMeleeConvertRequest>) -> Void {
        if !IsDefined(request) {
            return;
        }
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(this.GetGameInstance());
        if !IsDefined(stateSys) || !stateSys.IsMeleeOnlyEnabled() {
            return;
        }
        let eid: EntityID = request.entityId;
        if ArrayContains(this.m_pendingNpcs, eid) || ArrayContains(this.m_convertedNpcs, eid) {
            return;
        }
        let npc: ref<NPCPuppet> = request.npc;
        if !IsDefined(npc) || !npc.IsAttached() || npc.IsDead() {
            return;
        }
        if Cb2079QuestExemptions.IsExemptNpc(npc) {
            return;
        }
        while ArraySize(this.m_pendingNpcs) >= 256 {
            ArrayErase(this.m_pendingNpcs, 0);
        }
        ArrayPush(this.m_pendingNpcs, eid);
        let cb: ref<Cb2079NpcConvertDelayCallback> = new Cb2079NpcConvertDelayCallback();
        cb.system = this;
        cb.npc = npc;
        cb.entityId = eid;
        cb.generation = this.m_delayGen;
        GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(cb, 0.35, false);
    }

    public func ExecuteDeferredNpcConversion(npcRef: wref<NPCPuppet>, entityId: EntityID, gen: Int32) -> Void {
        if gen != this.m_delayGen {
            return;
        }
        ArrayRemove(this.m_pendingNpcs, entityId);
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if !IsDefined(stateSys) || !stateSys.IsMeleeOnlyEnabled() {
            return;
        }
        let npc: ref<NPCPuppet> = npcRef;
        if !IsDefined(npc) || !npc.IsAttached() || npc.IsDead() {
            return;
        }
        if Cb2079QuestExemptions.IsExemptNpc(npc) {
            return;
        }
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(gi);
        if !IsDefined(ts) {
            return;
        }
        let items: array<wref<gameItemData>>;
        ts.GetItemList(npc, items);
        let removedRanged: Bool = false;
        let i: Int32 = 0;
        while i < ArraySize(items) {
            let itemData: ref<gameItemData> = items[i];
            if IsDefined(itemData) {
                let itemID: ItemID = itemData.GetID();
                if WeaponObject.IsRanged(itemID) {
                    ts.RemoveItem(npc, itemID, itemData.GetQuantity());
                    removedRanged = true;
                }
            }
            i += 1;
        }
        if removedRanged {
            let meleeTdb: TweakDBID = this.SelectFactionMeleePreset(npc);
            let meleeId: ItemID = ItemID.FromTDBID(meleeTdb);
            ts.GiveItem(npc, meleeId, 1);
            ts.AddItemToSlot(npc, t"AttachmentSlots.WeaponRight", meleeId);
        }
        if !ArrayContains(this.m_convertedNpcs, entityId) {
            while ArraySize(this.m_convertedNpcs) >= 256 {
                ArrayErase(this.m_convertedNpcs, 0);
            }
            ArrayPush(this.m_convertedNpcs, entityId);
        }
    }

    private func SelectFactionMeleePreset(npc: ref<NPCPuppet>) -> TweakDBID {
        let rec: wref<Character_Record> = npc.GetRecord();
        if IsDefined(rec) {
            let aff: wref<Affiliation_Record> = rec.Affiliation();
            if IsDefined(aff) {
                let affType: gamedataAffiliation = aff.Type();
                if Equals(affType, gamedataAffiliation.NCPD) || Equals(affType, gamedataAffiliation.NetWatch) {
                    return t"Items.Preset_Baton_Alpha";
                }
                if Equals(affType, gamedataAffiliation.TygerClaws) || Equals(affType, gamedataAffiliation.Arasaka) {
                    return t"Items.Preset_Katana_Default";
                }
                if Equals(affType, gamedataAffiliation.Maelstrom) || Equals(affType, gamedataAffiliation.Animals) {
                    return t"Items.Preset_Baseball_Bat_Default";
                }
                if Equals(affType, gamedataAffiliation.VoodooBoys) || Equals(affType, gamedataAffiliation.Valentinos) {
                    return t"Items.Preset_Machete_Default";
                }
            }
        }
        return t"Items.Preset_Knife_Default";
    }

    // Thin CET 1.39 Lua-callable instance getters
    public func GetPendingNpcCount() -> Int32 { return ArraySize(this.m_pendingNpcs); }
    public func GetConvertedNpcCount() -> Int32 { return ArraySize(this.m_convertedNpcs); }
    public func IsNpcConverted(entityId: EntityID) -> Bool { return ArrayContains(this.m_convertedNpcs, entityId); }
    public func GetActiveDelayCount() -> Int32 { return 0; }

    public func GetPlayerTotalAmmoCount() -> Int32 {
        let gi: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        if !IsDefined(player) {
            return 0;
        }
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(gi);
        if !IsDefined(ts) {
            return 0;
        }
        let total: Int32 = 0;
        total += ts.GetItemQuantity(player, ItemID.CreateQuery(t"Ammo.HandgunAmmo"));
        total += ts.GetItemQuantity(player, ItemID.CreateQuery(t"Ammo.RifleAmmo"));
        total += ts.GetItemQuantity(player, ItemID.CreateQuery(t"Ammo.ShotgunAmmo"));
        total += ts.GetItemQuantity(player, ItemID.CreateQuery(t"Ammo.SniperAmmo"));
        total += ts.GetItemQuantity(player, ItemID.CreateQuery(t"Ammo.Special"));
        return total;
    }
}

// One-shot ammo strip on player attach (gated by cb2079_melee_only)
@wrapMethod(PlayerPuppet)
protected cb func OnGameAttached() -> Bool {
    let ret: Bool = wrappedMethod();
    let gi: GameInstance = this.GetGame();
    let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
    if IsDefined(stateSys) && stateSys.IsMeleeOnlyEnabled() {
        let meleeSys: ref<Edgerunners2079MeleeWorldSystem> = Edgerunners2079MeleeWorldSystem.Get(gi);
        if IsDefined(meleeSys) {
            meleeSys.StripPlayerAmmoOneShot(this);
        }
    }
    return ret;
}

// Block ranged weapons in player equipment system outside exempt scenes when melee-only is enabled
@wrapMethod(EquipmentSystemPlayerData)
public final func CheckWeaponAgainstGameplayRestrictions(weaponItem: ItemID, opt suppressDriverWarnings: Bool, opt isLeftWeapon: Bool) -> Bool {
    let allowed: Bool = wrappedMethod(weaponItem, suppressDriverWarnings, isLeftWeapon);
    if !allowed {
        return false;
    }
    let owner: ref<PlayerPuppet> = this.m_owner as PlayerPuppet;
    if IsDefined(owner) {
        let gi: GameInstance = owner.GetGame();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if IsDefined(stateSys) && stateSys.IsMeleeOnlyEnabled() && !Cb2079QuestExemptions.IsExemptSceneForCombat(gi, owner) {
            if WeaponObject.IsRanged(weaponItem) {
                return false;
            }
        }
    }
    return true;
}

// Block entry into DriverCombat firearms / mounted vehicle weapons from driving outside exempt scenes when melee-only is enabled
@wrapMethod(DriveDecisions)
public const func ToDriverCombatFirearms(const stateContext: ref<StateContext>, const scriptInterface: ref<StateGameScriptInterface>) -> Bool {
    let player: ref<PlayerPuppet> = scriptInterface.executionOwner as PlayerPuppet;
    if IsDefined(player) {
        let gi: GameInstance = scriptInterface.GetGame();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if IsDefined(stateSys) && stateSys.IsMeleeOnlyEnabled() && !Cb2079QuestExemptions.IsExemptSceneForCombat(gi, player) {
            return false;
        }
    }
    return wrappedMethod(stateContext, scriptInterface);
}

@wrapMethod(DriveDecisions)
public const func ToDriverCombatMountedWeapons(const stateContext: ref<StateContext>, const scriptInterface: ref<StateGameScriptInterface>) -> Bool {
    let player: ref<PlayerPuppet> = scriptInterface.executionOwner as PlayerPuppet;
    if IsDefined(player) {
        let gi: GameInstance = scriptInterface.GetGame();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if IsDefined(stateSys) && stateSys.IsMeleeOnlyEnabled() && !Cb2079QuestExemptions.IsExemptSceneForCombat(gi, player) {
            return false;
        }
    }
    return wrappedMethod(stateContext, scriptInterface);
}

// Eject safety net if already inside DriverCombat when melee-only turns on (ToDrive == true forces transition back to drive)
@wrapMethod(DriverCombatFirearmsDecisions)
public const func ToDrive(const stateContext: ref<StateContext>, const scriptInterface: ref<StateGameScriptInterface>) -> Bool {
    let player: ref<PlayerPuppet> = scriptInterface.executionOwner as PlayerPuppet;
    if IsDefined(player) {
        let gi: GameInstance = scriptInterface.GetGame();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if IsDefined(stateSys) && stateSys.IsMeleeOnlyEnabled() && !Cb2079QuestExemptions.IsExemptSceneForCombat(gi, player) {
            return true;
        }
    }
    return wrappedMethod(stateContext, scriptInterface);
}

@wrapMethod(DriverCombatMountedWeaponsDecisions)
public const func ToDrive(const stateContext: ref<StateContext>, const scriptInterface: ref<StateGameScriptInterface>) -> Bool {
    let player: ref<PlayerPuppet> = scriptInterface.executionOwner as PlayerPuppet;
    if IsDefined(player) {
        let gi: GameInstance = scriptInterface.GetGame();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if IsDefined(stateSys) && stateSys.IsMeleeOnlyEnabled() && !Cb2079QuestExemptions.IsExemptSceneForCombat(gi, player) {
            return true;
        }
    }
    return wrappedMethod(stateContext, scriptInterface);
}

// Worker-thread safe NPC hooks: strictly read-only fast filter -> marshal via global-namespace request
@wrapMethod(NPCPuppet)
protected cb func OnGameAttached() -> Bool {
    let ret: Bool = wrappedMethod();
    let gi: GameInstance = this.GetGame();
    let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
    if IsDefined(stateSys) && stateSys.IsMeleeOnlyEnabled() {
        if Equals(this.GetNPCType(), gamedataNPCType.Human) && !Cb2079QuestExemptions.IsExemptNpc(this) {
            let sys: ref<Edgerunners2079MeleeWorldSystem> = Edgerunners2079MeleeWorldSystem.Get(gi);
            if IsDefined(sys) {
                let req: ref<Cb2079NpcMeleeConvertRequest> = new Cb2079NpcMeleeConvertRequest();
                req.npc = this;
                req.entityId = this.GetEntityID();
                sys.QueueRequest(req);
            }
        }
    }
    return ret;
}

@wrapMethod(NPCPuppet)
protected cb func OnItemAddedToSlot(evt: ref<ItemAddedToSlot>) -> Bool {
    let ret: Bool = wrappedMethod(evt);
    if IsDefined(evt) && WeaponObject.IsRanged(evt.GetItemID()) {
        let gi: GameInstance = this.GetGame();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if IsDefined(stateSys) && stateSys.IsMeleeOnlyEnabled() {
            if Equals(this.GetNPCType(), gamedataNPCType.Human) && !Cb2079QuestExemptions.IsExemptNpc(this) {
                let sys: ref<Edgerunners2079MeleeWorldSystem> = Edgerunners2079MeleeWorldSystem.Get(gi);
                if IsDefined(sys) {
                    let req: ref<Cb2079NpcMeleeConvertRequest> = new Cb2079NpcMeleeConvertRequest();
                    req.npc = this;
                    req.entityId = this.GetEntityID();
                    sys.QueueRequest(req);
                }
            }
        }
    }
    return ret;
}

@wrapMethod(NPCPuppet)
protected cb func OnDeath(evt: ref<gameDeathEvent>) -> Bool {
    let ret: Bool = wrappedMethod(evt);
    let sys: ref<Edgerunners2079MeleeWorldSystem> = Edgerunners2079MeleeWorldSystem.Get(this.GetGame());
    if IsDefined(sys) {
        let req: ref<Cb2079NpcDeathCleanupRequest> = new Cb2079NpcDeathCleanupRequest();
        req.entityId = this.GetEntityID();
        sys.QueueRequest(req);
    }
    return ret;
}
