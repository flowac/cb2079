module Edgerunners2079

// Engine-Bay ECU Laptop Interaction, Zero-Overlap Hood/Trunk Prompts,
// Player-Car Hood Alarm Suppression, and Future 3D Prop Hook (cb2079_ecu_laptop)

public class Cb2079OpenEcuLaptopAction extends ActionBool {
    public func SetProperties() -> Void {
        this.actionName = n"Cb2079OpenEcuHood";
        this.prop = DeviceActionPropertyFunctions.SetUpProperty_Bool(this.actionName, true, n"LocKey#23293", n"LocKey#23293");
    }

    public func Cb2079SetPromptCaption(label: String) -> Void {
        InteractionChoiceCaption.Clear(this.interactionChoice.captionParts);
        InteractionChoiceCaption.AddTextPart(this.interactionChoice.captionParts, label);
    }

    public func CompleteAction(gameInstance: GameInstance) -> Void {
        let veh: ref<VehicleObject> = GameInstance.FindEntityByID(gameInstance, this.GetRequesterID()) as VehicleObject;
        if IsDefined(veh) {
            let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(gameInstance);
            if IsDefined(uiSys) {
                uiSys.OpenEcuLaptopForVehicle(veh);
            }
        }
    }
}

public class Cb2079AutoOpenEcuCallback extends DelayCallback {
    public let uiSys: wref<Edgerunners2079GarageUI>;
    public let vehicle: wref<VehicleObject>;
    public let generation: Int32;

    public func Call() -> Void {
        let ui: ref<Edgerunners2079GarageUI> = this.uiSys;
        if !IsDefined(ui) || this.generation != ui.GetAutoOpenEcuGen() {
            return;
        }
        let veh: ref<VehicleObject> = this.vehicle;
        if !IsDefined(veh) || !veh.IsAttached() {
            return;
        }
        let gi: GameInstance = veh.GetGame();
        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        if !IsDefined(ps) || NotEquals(ps.GetDoorState(EVehicleDoor.hood), VehicleDoorState.Open) {
            return;
        }
        let player: ref<PlayerPuppet> = GetPlayer(gi);
        if !IsDefined(player) || player.IsInCombat() || IsDefined(player.GetMountedVehicle()) {
            return;
        }
        if Cb2079QuestExemptions.IsExemptSceneForDrivingPenalty(gi, player) {
            return;
        }
        let dist: Float = Vector4.Distance(player.GetWorldPosition(), veh.GetWorldPosition());
        if dist > 6.5 {
            return;
        }
        if !ui.IsEcuLaptopOpen() {
            ui.OpenEcuLaptopForVehicle(veh);
        }
    }
}

@addMethod(VehicleComponentPS)
public func Cb2079IsEcuEligible() -> Bool {
    let owner: ref<VehicleObject> = this.GetOwnerEntity();
    if !IsDefined(owner) || owner.IsCrowdVehicle() {
        return false;
    }
    if !(this.GetIsPlayerVehicle() || owner.IsPlayerVehicle()) {
        return false;
    }
    if Cb2079QuestExemptions.IsExemptVehicleObject(owner) {
        return false;
    }
    return true;
}

@addMethod(VehicleComponentPS)
private func ActionCb2079OpenEcuLaptop(useTrunkFallback: Bool) -> ref<Cb2079OpenEcuLaptopAction> {
    let action: ref<Cb2079OpenEcuLaptopAction> = new Cb2079OpenEcuLaptopAction();
    action.clearanceLevel = DefaultActionsParametersHolder.GetInteractiveClearance();
    action.SetUp(this);
    action.SetProperties();
    action.AddDeviceName(this.GetDeviceName());
    let empty: array<ref<DeviceAction>>;
    let recName: String = useTrunkFallback ? "Cb2079OpenEcuTrunk" : "Cb2079OpenEcuHood";
    action.CreateInteraction(empty, recName);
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
    if Equals(this.GetDoorState(EVehicleDoor.hood), VehicleDoorState.Open) {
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

@wrapMethod(VehicleComponent)
protected cb func OnOpenHood(evt: ref<VehicleOpenHood>) -> Bool {
    let ret: Bool = wrappedMethod(evt);
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) && !veh.IsCrowdVehicle() {
        let ps: ref<VehicleComponentPS> = this.GetPS();
        let isPlayerCar: Bool = veh.IsPlayerVehicle() || (IsDefined(ps) && ps.GetIsPlayerVehicle());
        if isPlayerCar && !Cb2079QuestExemptions.IsExemptVehicleObject(veh) {
            this.Cb2079SetEcuLaptopVisible(true);
            let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(veh.GetGame());
            if IsDefined(uiSys) {
                uiSys.ScheduleAutoOpenEcu(veh);
            }
        }
    }
    return ret;
}

@wrapMethod(VehicleComponent)
protected cb func OnCloseHood(evt: ref<VehicleCloseHood>) -> Bool {
    let ret: Bool = wrappedMethod(evt);
    this.Cb2079SetEcuLaptopVisible(false);
    let veh: ref<VehicleObject> = this.GetVehicle();
    if IsDefined(veh) {
        let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(veh.GetGame());
        if IsDefined(uiSys) {
            uiSys.CancelPendingAutoOpenEcu();
            if uiSys.IsEcuLaptopOpen() && Equals(uiSys.GetEcuLaptopVehicle(), veh) {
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
        let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(veh.GetGame());
        if IsDefined(uiSys) {
            uiSys.CancelPendingAutoOpenEcu();
        }
    }
    return ret;
}
