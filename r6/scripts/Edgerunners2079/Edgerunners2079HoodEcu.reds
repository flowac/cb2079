module Edgerunners2079

// Engine-Bay ECU Laptop Interaction, Zero-Overlap Hood/Trunk Prompts,
// Player-Car Hood Alarm Suppression, and Future 3D Prop Hook (cb2079_ecu_laptop)

public class Cb2079OpenEcuLaptopAction extends ActionBool {
    private let m_useTrunkFallback: Bool;

    public func SetProperties(useTrunkFallback: Bool) -> Void {
        this.m_useTrunkFallback = useTrunkFallback;
        this.actionName = useTrunkFallback ? n"Cb2079OpenEcuTrunk" : n"Cb2079OpenEcuHood";
        this.prop = DeviceActionPropertyFunctions.SetUpProperty_Bool(this.actionName, true, n"LocKey#Edgerunners2079_OpenEcuLaptop", n"LocKey#Edgerunners2079_OpenEcuLaptop");
    }

    public func GetTweakDBChoiceRecord() -> String {
        return this.m_useTrunkFallback ? "Cb2079OpenEcuTrunk" : "Cb2079OpenEcuHood";
    }

    public func GetTweakDBChoiceID() -> TweakDBID {
        return this.m_useTrunkFallback ? t"Interactions.Cb2079OpenEcuTrunk" : t"Interactions.Cb2079OpenEcuHood";
    }

    public func Cb2079SetPromptCaption(label: String) -> Void {
        InteractionChoiceCaption.Clear(this.interactionChoice.captionParts);
        this.interactionChoice.caption = label;
    }

    public func Cb2079GetChoiceCaption() -> String {
        return this.interactionChoice.caption;
    }

    public func Cb2079GetChoiceTweakName() -> String {
        return this.interactionChoice.choiceMetaData.tweakDBName;
    }

    public func Cb2079TriggerProcessRPGAction(veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(veh) {
            return false;
        }
        this.ProcessRPGAction(veh.GetGame(), null);
        return true;
    }

    public func ProcessRPGAction(gameInstance: GameInstance, opt gameplayRoleComponent: ref<GameplayRoleComponent>) -> Void {
        this.CompleteAction(gameInstance);
    }

    public func CompleteAction(gameInstance: GameInstance) -> Void {
        let veh: ref<VehicleObject> = GameInstance.FindEntityByID(gameInstance, this.GetRequesterID()) as VehicleObject;
        if !IsDefined(veh) {
            let pidEntityId: EntityID = PersistentID.ExtractEntityID(this.GetPersistentID());
            if EntityID.IsDefined(pidEntityId) {
                veh = GameInstance.FindEntityByID(gameInstance, pidEntityId) as VehicleObject;
            }
        }
        if IsDefined(veh) {
            let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(gameInstance);
            if IsDefined(uiSys) && !uiSys.IsEcuLaptopOpen() {
                uiSys.OpenEcuLaptopForVehicle(veh);
            }
        }
    }
}

@addMethod(VehicleComponentPS)
public func Cb2079IsEcuEligible() -> Bool {
    let owner: ref<VehicleObject> = this.GetOwnerEntity();
    if !IsDefined(owner) || !IsDefined(owner as CarObject) {
        return false;
    }
    if Cb2079QuestExemptions.IsNonModdableSpecialVehicleObject(owner) {
        return false;
    }
    return true;
}

@addMethod(VehicleComponentPS)
private func ActionCb2079OpenEcuLaptop(useTrunkFallback: Bool) -> ref<Cb2079OpenEcuLaptopAction> {
    let action: ref<Cb2079OpenEcuLaptopAction> = new Cb2079OpenEcuLaptopAction();
    action.clearanceLevel = DefaultActionsParametersHolder.GetInteractiveClearance();
    action.SetUp(this);
    action.SetProperties(useTrunkFallback);
    action.AddDeviceName(this.GetDeviceName());
    let empty: array<ref<DeviceAction>>;
    let recName: String = useTrunkFallback ? "Cb2079OpenEcuTrunk" : "Cb2079OpenEcuHood";
    let recID: TweakDBID = useTrunkFallback ? t"Interactions.Cb2079OpenEcuTrunk" : t"Interactions.Cb2079OpenEcuHood";
    action.CreateInteraction(empty, recName, recID);
    action.interactionChoice.choiceMetaData.tweakDBName = recName;
    action.Cb2079SetPromptCaption("Open ECU Laptop");
    return action;
}

// Hood layer: Choice2 ("Open ECU Laptop") alongside vanilla CloseHood (Choice1_Hold) once hood is open
@wrapMethod(VehicleComponentPS)
public func GetHoodActions(actions: script_ref<array<ref<DeviceAction>>>, const context: script_ref<VehicleActionsContext>) -> Void {
    wrappedMethod(actions, context);
    if !this.Cb2079IsEcuEligible() {
        return;
    }
    let owner: ref<VehicleObject> = this.GetOwnerEntity();
    if !IsDefined(owner as CarObject) || owner.MatchVisualTag(n"NoHood") {
        return;
    }
    if Equals(this.GetDoorInteractionState(EVehicleDoor.hood), VehicleDoorInteractionState.Disabled) {
        return;
    }
    let hoodState: VehicleDoorState = this.GetDoorState(EVehicleDoor.hood);
    if Equals(hoodState, VehicleDoorState.Detached) {
        return;
    }
    let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(owner.GetGame());
    let requireHood: Bool = IsDefined(stateSys) && stateSys.IsHoodRequiredForEcu();
    if !requireHood || Equals(hoodState, VehicleDoorState.Open) {
        ArrayPush(Deref(actions), this.ActionCb2079OpenEcuLaptop(false));
    }
}

// Trunk layer fallback: Choice3 ("Open ECU Laptop") when car has NoHood, detached hood, or disabled hood interaction
@wrapMethod(VehicleComponentPS)
public func GetTrunkActions(actions: script_ref<array<ref<DeviceAction>>>, const context: script_ref<VehicleActionsContext>) -> Void {
    wrappedMethod(actions, context);
    if !this.Cb2079IsEcuEligible() {
        return;
    }
    let owner: ref<VehicleObject> = this.GetOwnerEntity();
    if !IsDefined(owner as CarObject) || owner.MatchVisualTag(n"NoTrunk") {
        return;
    }
    if Equals(this.GetDoorInteractionState(EVehicleDoor.trunk), VehicleDoorInteractionState.Disabled) {
        return;
    }
    if this.m_isPlayerPerformingBodyDisposal || this.IsPlayerCarryingBody(true) {
        return;
    }
    let needsTrunkFallback: Bool = owner.MatchVisualTag(n"NoHood")
        || Equals(this.GetDoorState(EVehicleDoor.hood), VehicleDoorState.Detached)
        || Equals(this.GetDoorInteractionState(EVehicleDoor.hood), VehicleDoorInteractionState.Disabled);
    if needsTrunkFallback {
        ArrayPush(Deref(actions), this.ActionCb2079OpenEcuLaptop(true));
    }
}

// Suppress vanilla security-area ALARM when popping the hood of a player-owned vehicle (non-destructive @wrapMethod)
@wrapMethod(VehicleComponentPS)
public func OnOpenHood(evt: ref<VehicleOpenHood>) -> EntityNotificationType {
    let owner: ref<VehicleObject> = this.GetOwnerEntity();
    if IsDefined(owner) && (this.GetIsPlayerVehicle() || owner.IsPlayerVehicle()) {
        this.SetDoorState(EVehicleDoor.hood, VehicleDoorState.Open, false);
        return EntityNotificationType.SendThisEventToEntity;
    }
    return wrappedMethod(evt);
}

// Suppress vanilla security-area DEESCALATE when closing the hood of a player-owned vehicle (non-destructive @wrapMethod)
@wrapMethod(VehicleComponentPS)
public func OnCloseHood(evt: ref<VehicleCloseHood>) -> EntityNotificationType {
    let owner: ref<VehicleObject> = this.GetOwnerEntity();
    if IsDefined(owner) && (this.GetIsPlayerVehicle() || owner.IsPlayerVehicle()) {
        this.SetDoorState(EVehicleDoor.hood, VehicleDoorState.Closed, false);
        return EntityNotificationType.SendThisEventToEntity;
    }
    return wrappedMethod(evt);
}

// Clean hook ready for future Blender/ArchiveXL 3D engine-bay laptop mesh component ("cb2079_ecu_laptop")
@addMethod(VehicleComponent)
public func Cb2079SetEcuLaptopVisible(visible: Bool) -> Bool {
    let comp: ref<IComponent> = this.FindComponentByName(n"cb2079_ecu_laptop");
    if IsDefined(comp) {
        comp.Toggle(visible);
        return true;
    }
    return false;
}

@addMethod(VehicleComponent)
public func Cb2079HasEcuLaptopComponent() -> Bool {
    return IsDefined(this.FindComponentByName(n"cb2079_ecu_laptop"));
}

@addMethod(VehicleComponent)
public func Cb2079IsEcuLaptopEnabled() -> Bool {
    let comp: ref<IComponent> = this.FindComponentByName(n"cb2079_ecu_laptop");
    return IsDefined(comp) && comp.IsEnabled();
}

@addMethod(VehicleComponent)
public func Cb2079GetHoodDoorStateInt() -> Int32 {
    let ps: ref<VehicleComponentPS> = this.GetPS();
    if !IsDefined(ps) {
        return -1;
    }
    return EnumInt(ps.GetDoorState(EVehicleDoor.hood));
}

@addMethod(VehicleComponent)
public func Cb2079DispatchRealHoodEvent(openHood: Bool) -> Bool {
    let veh: ref<VehicleObject> = this.GetVehicle();
    let ps: ref<VehicleComponentPS> = this.GetPS();
    if !IsDefined(veh) || !IsDefined(ps) {
        return false;
    }
    let pers: ref<GamePersistencySystem> = GameInstance.GetPersistencySystem(veh.GetGame());
    if !IsDefined(pers) {
        return false;
    }
    if openHood {
        let evtOpen: ref<VehicleOpenHood> = new VehicleOpenHood();
        pers.QueuePSEvent(ps.GetID(), ps.GetClassName(), evtOpen);
    } else {
        let evtClose: ref<VehicleCloseHood> = new VehicleCloseHood();
        pers.QueuePSEvent(ps.GetID(), ps.GetClassName(), evtClose);
    }
    return true;
}

@addMethod(VehicleComponent)
public func Cb2079FindRealHoodEcuAction() -> ref<Cb2079OpenEcuLaptopAction> {
    let veh: ref<VehicleObject> = this.GetVehicle();
    let ps: ref<VehicleComponentPS> = this.GetPS();
    if !IsDefined(veh) || !IsDefined(ps) {
        return null;
    }
    let player: ref<PlayerPuppet> = GetPlayer(veh.GetGame());
    let actions: array<ref<DeviceAction>>;
    let ctx: VehicleActionsContext;
    ctx.processInitiatorObject = player;
    ctx.requestorID = veh.GetEntityID();
    ps.GetHoodActions(actions, ctx);
    let i: Int32 = 0;
    while i < ArraySize(actions) {
        let ecuAct: ref<Cb2079OpenEcuLaptopAction> = actions[i] as Cb2079OpenEcuLaptopAction;
        if IsDefined(ecuAct) {
            return ecuAct;
        }
        i += 1;
    }
    return null;
}

@addMethod(VehicleComponent)
public func Cb2079FindRealTrunkEcuAction() -> ref<Cb2079OpenEcuLaptopAction> {
    let veh: ref<VehicleObject> = this.GetVehicle();
    let ps: ref<VehicleComponentPS> = this.GetPS();
    if !IsDefined(veh) || !IsDefined(ps) {
        return null;
    }
    let player: ref<PlayerPuppet> = GetPlayer(veh.GetGame());
    let actions: array<ref<DeviceAction>>;
    let ctx: VehicleActionsContext;
    ctx.processInitiatorObject = player;
    ctx.requestorID = veh.GetEntityID();
    ps.GetTrunkActions(actions, ctx);
    let i: Int32 = 0;
    while i < ArraySize(actions) {
        let ecuAct: ref<Cb2079OpenEcuLaptopAction> = actions[i] as Cb2079OpenEcuLaptopAction;
        if IsDefined(ecuAct) {
            return ecuAct;
        }
        i += 1;
    }
    return null;
}

@addMethod(VehicleComponent)
public func Cb2079GetTrunkDoorStateInt() -> Int32 {
    let ps: ref<VehicleComponentPS> = this.GetPS();
    if !IsDefined(ps) {
        return -1;
    }
    return EnumInt(ps.GetDoorState(EVehicleDoor.trunk));
}

@addMethod(VehicleComponent)
public func Cb2079DispatchRealTrunkEvent(openTrunk: Bool) -> Bool {
    let veh: ref<VehicleObject> = this.GetVehicle();
    let ps: ref<VehicleComponentPS> = this.GetPS();
    if !IsDefined(veh) || !IsDefined(ps) {
        return false;
    }
    let pers: ref<GamePersistencySystem> = GameInstance.GetPersistencySystem(veh.GetGame());
    if !IsDefined(pers) {
        return false;
    }
    if openTrunk {
        let evtOpen: ref<VehicleOpenTrunk> = new VehicleOpenTrunk();
        pers.QueuePSEvent(ps.GetID(), ps.GetClassName(), evtOpen);
    } else {
        let evtClose: ref<VehicleCloseTrunk> = new VehicleCloseTrunk();
        pers.QueuePSEvent(ps.GetID(), ps.GetClassName(), evtClose);
    }
    return true;
}

@addMethod(VehicleComponent)
public func Cb2079IsTrunkFallbackCar() -> Bool {
    let veh: ref<VehicleObject> = this.GetVehicle();
    let ps: ref<VehicleComponentPS> = this.GetPS();
    if !IsDefined(veh) || !IsDefined(ps) {
        return false;
    }
    return veh.MatchVisualTag(n"NoHood")
        || Equals(ps.GetDoorState(EVehicleDoor.hood), VehicleDoorState.Detached)
        || Equals(ps.GetDoorInteractionState(EVehicleDoor.hood), VehicleDoorInteractionState.Disabled);
}

@wrapMethod(VehicleComponent)
protected cb func OnOpenHood(evt: ref<VehicleOpenHood>) -> Bool {
    let ret: Bool = wrappedMethod(evt);
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) && veh.IsAttached() && IsDefined(veh as CarObject) {
        if !Cb2079QuestExemptions.IsNonModdableSpecialVehicleObject(veh) {
            this.Cb2079SetEcuLaptopVisible(true);
        }
    }
    return ret;
}

@wrapMethod(VehicleComponent)
protected cb func OnCloseHood(evt: ref<VehicleCloseHood>) -> Bool {
    let ret: Bool = wrappedMethod(evt);
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) && veh.IsAttached() {
        this.Cb2079SetEcuLaptopVisible(false);
        let gi: GameInstance = veh.GetGame();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if IsDefined(stateSys) && stateSys.IsHoodRequiredForEcu() {
            let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(gi);
            if IsDefined(uiSys) && uiSys.IsEcuLaptopOpen() && Equals(uiSys.GetEcuLaptopVehicle(), veh) {
                uiSys.CloseEcuLaptop();
            }
        }
    }
    return ret;
}

@wrapMethod(VehicleComponent)
protected cb func OnOpenTrunk(evt: ref<VehicleOpenTrunk>) -> Bool {
    let ret: Bool = wrappedMethod(evt);
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) && veh.IsAttached() && IsDefined(veh as CarObject) && this.Cb2079IsTrunkFallbackCar() {
        if !Cb2079QuestExemptions.IsNonModdableSpecialVehicleObject(veh) {
            this.Cb2079SetEcuLaptopVisible(true);
        }
    }
    return ret;
}

@wrapMethod(VehicleComponent)
protected cb func OnCloseTrunk(evt: ref<VehicleCloseTrunk>) -> Bool {
    let ret: Bool = wrappedMethod(evt);
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) && veh.IsAttached() && this.Cb2079IsTrunkFallbackCar() {
        this.Cb2079SetEcuLaptopVisible(false);
        let gi: GameInstance = veh.GetGame();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        if IsDefined(stateSys) && stateSys.IsHoodRequiredForEcu() {
            let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(gi);
            if IsDefined(uiSys) && uiSys.IsEcuLaptopOpen() && Equals(uiSys.GetEcuLaptopVehicle(), veh) {
                uiSys.CloseEcuLaptop();
            }
        }
    }
    return ret;
}

@wrapMethod(VehicleComponent)
protected cb func OnVehicleFinishedMountingEvent(evt: ref<VehicleFinishedMountingEvent>) -> Bool {
    let ret: Bool = wrappedMethod(evt);
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) && veh.IsPlayerDriver() {
        this.Cb2079SetEcuLaptopVisible(false);
        let gi: GameInstance = veh.GetGame();
        let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(gi);
        if IsDefined(garageSys) {
            garageSys.TrackLastMountedVehicle(veh);
        }
        let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(gi);
        if IsDefined(uiSys) && uiSys.IsEcuLaptopOpen() {
            uiSys.CloseEcuLaptop();
        }
    }
    return ret;
}

// Register vanilla Hold-[R] (Choice2_Hold, 0.3s) on PlayerPuppet so holding [R] opens ECU
// even while a weapon is drawn (zero conflict with [F] trunk/stash or tap-[R] reload).
@wrapMethod(PlayerPuppet)
protected cb func OnGameAttached() -> Bool {
    let ret: Bool = wrappedMethod();
    this.RegisterInputListener(this, n"Choice2_Hold");
    return ret;
}

// Tight-proximity [R] (tap Reload / hold Choice2_Hold 0.3s) shortcut on foot within 4.0m of a player/street car
// (tap [R] unarmed or hold [R] with weapon drawn outside combat; blocked while mounted, in combat, or in exempt scenes).
// Also handles [TAB]/[R]/[ESC] while ECU is open in Free-Walk Inspect mode.
@wrapMethod(PlayerPuppet)
protected cb func OnAction(action: ListenerAction, consumer: ListenerActionConsumer) -> Bool {
    let actName: CName = ListenerAction.GetName(action);
    let actType: gameinputActionType = ListenerAction.GetType(action);
    let isPressed: Bool = ListenerAction.IsButtonJustPressed(action) || Equals(actType, gameinputActionType.BUTTON_PRESSED);
    let isHoldDone: Bool = Equals(actType, gameinputActionType.BUTTON_HOLD_COMPLETE);
    let isEcuTrigger: Bool = (Equals(actName, n"Reload") && isPressed)
        || (Equals(actName, n"Choice2_Hold") && isHoldDone);
    let isTabWalk: Bool = Equals(actName, n"VisionHold") && isPressed;
    let isEscClose: Bool = (Equals(actName, n"OpenPauseMenu") || Equals(actName, n"cancel")) && isPressed;
    let isTraceInterest: Bool = Equals(actName, n"Reload") || Equals(actName, n"reload")
        || Equals(actName, n"Choice2") || Equals(actName, n"Choice2_Hold");
    if isEcuTrigger || isTabWalk || isEscClose || isTraceInterest {
        let gi: GameInstance = this.GetGame();
        let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(gi);
        if IsDefined(uiSys) && uiSys.IsEcuLaptopOpen() && uiSys.IsEcuWalkModeActive() {
            if isTabWalk || isEcuTrigger {
                uiSys.SetEcuWalkMode(false);
                ListenerActionConsumer.Consume(consumer);
                ListenerActionConsumer.DontSendReleaseEvent(consumer);
                return true;
            }
            if isEscClose {
                uiSys.CloseEcuLaptop();
                ListenerActionConsumer.Consume(consumer);
                ListenerActionConsumer.DontSendReleaseEvent(consumer);
                return true;
            }
        }
        if isTraceInterest && !isEcuTrigger && IsDefined(uiSys) && !uiSys.IsEcuLaptopOpen() && !IsDefined(this.GetMountedVehicle()) && !this.IsInCombat() {
            uiSys.RecordReloadTrace(NameToString(actName) + ":" + ToString(actType));
        }
        if isEcuTrigger && !IsDefined(this.GetMountedVehicle()) && !this.IsInCombat() {
            if !Cb2079QuestExemptions.IsExemptSceneForOnFootEcu(gi, this) {
                if IsDefined(uiSys) && !uiSys.IsEcuLaptopOpen() && !uiSys.IsHubOpen() {
                    let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(gi);
                    if IsDefined(garageSys) {
                        let nearVeh: ref<VehicleObject> = garageSys.FindNearestOpenHoodPlayerVehicle(this, Edgerunners2079DriftPhysicsSystem.GetEcuProximityRadius());
                        if IsDefined(nearVeh) {
                            let opened: Bool = uiSys.OpenEcuLaptopForVehicle(nearVeh);
                            uiSys.RecordReloadTrace(NameToString(actName) + ":" + ToString(actType) + ":opened=" + ToString(opened));
                            if opened {
                                ListenerActionConsumer.Consume(consumer);
                                ListenerActionConsumer.DontSendReleaseEvent(consumer);
                                return true;
                            }
                        } else {
                            uiSys.RecordReloadTrace(NameToString(actName) + ":" + ToString(actType) + ":near=false");
                        }
                    }
                }
            }
        }
    }
    return wrappedMethod(action, consumer);
}
