module Edgerunners2079

public enum Cb2079GarageCommand {
    None = 0,
    ToggleDriftMode = 1,
    TriggerNitrous = 2,
    UpgradeBeaterTier = 3,
    RepairBodywork = 4,
    CycleNeonLights = 5,
    CycleCamber = 6,
    CycleBodykit = 7,
    ResprayHeatDrop = 8,
    LaunchNextBlacklist = 9,
    RebuyMaiMai = 10,
    RebuyGalena = 11,
    RebuyHella = 12,
    RebuyHozuki = 13,
    ClaimLoaner = 14
}

public class Edgerunners2079GarageUI extends ScriptableSystem {
    private let m_activeHubId: Int32;
    private let m_selectedIdx: Int32;
    private let m_hubOpen: Bool;
    private let m_pendingBrowserUrl: String;
    private let m_popupsManager: wref<PopupsManager>;
    private let m_ecuController: wref<ShardNotificationController>;
    private let m_ecuLaptopOpen: Bool;
    private let m_lastEcuCloseEngineTime: Float;
    private let m_ecuVehicle: wref<VehicleObject>;
    private let m_ecuSlot: Int32;
    private let m_computerController: wref<ComputerInkGameController>;
    private let m_browserController: wref<BrowserController>;
    private let m_reloadSeenCount: Int32;
    private let m_lastReloadTrace: String;

    public static func Get(gi: GameInstance) -> ref<Edgerunners2079GarageUI> {
        return GameInstance.GetScriptableSystemsContainer(gi).Get(n"Edgerunners2079.Edgerunners2079GarageUI") as Edgerunners2079GarageUI;
    }

    public func OnDetach() -> Void {
        this.m_reloadSeenCount = 0;
        this.m_lastReloadTrace = "";
        this.m_hubOpen = false;
        this.m_activeHubId = 0;
        this.m_selectedIdx = 0;
        this.m_pendingBrowserUrl = "";
        this.m_popupsManager = null;
        this.m_ecuController = null;
        this.m_ecuLaptopOpen = false;
        this.m_lastEcuCloseEngineTime = 0.0;
        this.m_ecuVehicle = null;
        this.m_ecuSlot = -1;
        this.m_computerController = null;
        this.m_browserController = null;
    }

    public func RegisterComputerController(ctrl: ref<ComputerInkGameController>) -> Void {
        this.m_computerController = ctrl;
    }

    public func UnregisterComputerController(ctrl: ref<ComputerInkGameController>) -> Void {
        if Equals(this.m_computerController, ctrl) {
            this.m_computerController = null;
        }
    }

    public func RegisterBrowserController(ctrl: ref<BrowserController>) -> Void {
        this.m_browserController = ctrl;
    }

    public func UnregisterBrowserController(ctrl: ref<BrowserController>) -> Void {
        if Equals(this.m_browserController, ctrl) {
            this.m_browserController = null;
        }
    }

    public func HasActiveBrowserShop() -> Bool {
        let ctrl: ref<BrowserController> = this.m_browserController;
        return IsDefined(ctrl) && IsDefined(ctrl.Cb2079GetShopRoot());
    }

    public func IsBrowserShopRootVisible() -> Bool {
        let ctrl: ref<BrowserController> = this.m_browserController;
        if !IsDefined(ctrl) { return false; }
        let root: wref<inkCanvas> = ctrl.Cb2079GetShopRoot();
        return IsDefined(root) && root.IsVisible();
    }

    public func GetBrowserShopRootOpacity() -> Float {
        let ctrl: ref<BrowserController> = this.m_browserController;
        if !IsDefined(ctrl) { return 0.0; }
        let root: wref<inkCanvas> = ctrl.Cb2079GetShopRoot();
        return IsDefined(root) ? root.GetOpacity() : 0.0;
    }

    public func GetBrowserShopChildCount() -> Int32 {
        let ctrl: ref<BrowserController> = this.m_browserController;
        if !IsDefined(ctrl) { return 0; }
        let root: wref<inkCanvas> = ctrl.Cb2079GetShopRoot();
        return IsDefined(root) ? root.GetNumChildren() : 0;
    }

    public func GetBrowserShopActiveTab() -> Int32 {
        let ctrl: ref<BrowserController> = this.m_browserController;
        return IsDefined(ctrl) ? ctrl.Cb2079GetSelectedTab() : -1;
    }

    public func SelectBrowserShopTab(tabIdx: Int32) -> Bool {
        let ctrl: ref<BrowserController> = this.m_browserController;
        if !IsDefined(ctrl) {
            return false;
        }
        return ctrl.Cb2079SelectTabForTest(tabIdx);
    }

    public func InvokeBrowserShopAction(actionType: Int32, paramA: Int32, paramB: Int32) -> Bool {
        let ctrl: ref<BrowserController> = this.m_browserController;
        if !IsDefined(ctrl) {
            return false;
        }
        return ctrl.Cb2079ExecuteShopActionForTest(actionType, paramA, paramB);
    }

    public func OpenApartmentBrowserShopForTest() -> Bool {
        let comp: ref<ComputerInkGameController> = this.m_computerController;
        if IsDefined(comp) {
            this.RequestOpenBrowserShop();
            comp.Cb2079OpenInternetForTest();
            return true;
        }
        let br: ref<BrowserController> = this.m_browserController;
        if IsDefined(br) {
            br.Cb2079OpenShopDirectForTest();
            return true;
        }
        return false;
    }

    public func SetApartmentComputerZoomForTest(zoomIn: Bool) -> Bool {
        let comp: ref<ComputerInkGameController> = this.m_computerController;
        if !IsDefined(comp) {
            return false;
        }
        let dev: ref<Computer> = comp.GetOwnerEntity() as Computer;
        if !IsDefined(dev) {
            return false;
        }
        dev.Cb2079SetComputerZoomForTest(zoomIn);
        return true;
    }

    public func RegisterEcuController(ctrl: ref<ShardNotificationController>) -> Void {
        this.m_ecuController = ctrl;
    }

    public func UnregisterEcuController(ctrl: ref<ShardNotificationController>) -> Void {
        if Equals(this.m_ecuController, ctrl) {
            this.m_ecuController = null;
        }
    }

    public func HasActiveEcuController() -> Bool {
        let ctrl: ref<ShardNotificationController> = this.m_ecuController;
        return IsDefined(ctrl) && ctrl.Cb2079IsEcuActive();
    }

    public func IsEcuRootVisible() -> Bool {
        let ctrl: ref<ShardNotificationController> = this.m_ecuController;
        return IsDefined(ctrl) && ctrl.Cb2079IsRootVisible();
    }

    public func GetEcuRootOpacity() -> Float {
        let ctrl: ref<ShardNotificationController> = this.m_ecuController;
        return IsDefined(ctrl) ? ctrl.Cb2079GetRootOpacity() : 0.0;
    }

    public func GetEcuChildCount() -> Int32 {
        let ctrl: ref<ShardNotificationController> = this.m_ecuController;
        return IsDefined(ctrl) ? ctrl.Cb2079GetChildCount() : 0;
    }

    public func GetEcuActiveTab() -> Int32 {
        let ctrl: ref<ShardNotificationController> = this.m_ecuController;
        return IsDefined(ctrl) ? ctrl.Cb2079GetActiveTab() : -1;
    }

    public func GetEcuLastToast() -> String {
        let ctrl: ref<ShardNotificationController> = this.m_ecuController;
        return IsDefined(ctrl) ? ctrl.Cb2079GetLastToast() : "";
    }

    public func GetEcuOpenPopup() -> Int32 {
        let ctrl: ref<ShardNotificationController> = this.m_ecuController;
        return IsDefined(ctrl) ? ctrl.Cb2079GetOpenPopup() : 0;
    }

    public func GetEcuPanelWidth() -> Float {
        let ctrl: ref<ShardNotificationController> = this.m_ecuController;
        return IsDefined(ctrl) ? ctrl.Cb2079GetPanelWidth() : 0.0;
    }

    public func GetEcuHighlightedPreset() -> Int32 {
        let ctrl: ref<ShardNotificationController> = this.m_ecuController;
        return IsDefined(ctrl) ? ctrl.Cb2079GetHighlightedPreset() : -1;
    }

    public func IsEcuWalkModeActive() -> Bool {
        let ctrl: ref<ShardNotificationController> = this.m_ecuController;
        return IsDefined(ctrl) && ctrl.Cb2079IsWalkMode();
    }

    public func IsEcuModalContextPushed() -> Bool {
        let ctrl: ref<ShardNotificationController> = this.m_ecuController;
        return IsDefined(ctrl) && ctrl.Cb2079IsModalContextPushed();
    }

    public func SetEcuWalkMode(enable: Bool) -> Bool {
        let ctrl: ref<ShardNotificationController> = this.m_ecuController;
        if !IsDefined(ctrl) {
            return false;
        }
        return ctrl.Cb2079SetWalkMode(enable);
    }

    public func ToggleEcuWalkMode() -> Bool {
        let ctrl: ref<ShardNotificationController> = this.m_ecuController;
        if !IsDefined(ctrl) {
            return false;
        }
        return ctrl.Cb2079SetWalkMode(!ctrl.Cb2079IsWalkMode());
    }

    public func InvokeEcuAction(actionType: Int32, paramA: Int32, paramB: Int32) -> Bool {
        let ctrl: ref<ShardNotificationController> = this.m_ecuController;
        if !IsDefined(ctrl) {
            return false;
        }
        return ctrl.Cb2079ExecuteEcuAction(actionType, paramA, paramB);
    }

    public func RegisterPopupsManager(mgr: ref<PopupsManager>) -> Void {
        this.m_popupsManager = mgr;
    }

    public func UnregisterPopupsManager(mgr: ref<PopupsManager>) -> Void {
        if Equals(this.m_popupsManager, mgr) {
            this.m_popupsManager = null;
            this.m_ecuController = null;
            this.m_ecuLaptopOpen = false;
            this.m_ecuVehicle = null;
            this.m_ecuSlot = -1;
            let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(this.GetGameInstance());
            if IsDefined(garageSys) {
                garageSys.ClearEcuTargetVehicle();
            }
        }
    }

    public func HasPopupsManager() -> Bool {
        let mgr: ref<PopupsManager> = this.m_popupsManager;
        return IsDefined(mgr);
    }

    public func DescribeEcuOpenBlockerForTest() -> String {
        let mgr: ref<PopupsManager> = this.m_popupsManager;
        if !IsDefined(mgr) {
            return "noPopupsManager";
        }
        let gi: GameInstance = this.GetGameInstance();
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let restored: Bool = IsDefined(stateSys) && stateSys.IsStateRestored();
        return mgr.Cb2079DescribeEcuOpenBlockerForTest()
            + " ecuOpen=" + ToString(this.m_ecuLaptopOpen)
            + " ecuCtrl=" + ToString(this.HasActiveEcuController())
            + " restored=" + ToString(restored);
    }

    public func IsEcuLaptopOpen() -> Bool {
        return this.m_ecuLaptopOpen;
    }

    public func GetEcuLaptopSlot() -> Int32 {
        return this.m_ecuSlot;
    }

    public func GetEcuLaptopVehicle() -> ref<VehicleObject> {
        let veh: ref<VehicleObject> = this.m_ecuVehicle;
        if IsDefined(veh) && veh.IsAttached() {
            return veh;
        }
        return null;
    }

    public func NotifyEcuLaptopOpened(veh: ref<VehicleObject>, slot: Int32) -> Void {
        this.m_ecuLaptopOpen = true;
        this.m_ecuVehicle = veh;
        this.m_ecuSlot = slot;
    }

    public func MarkEcuEscHandled() -> Void {
        this.m_lastEcuCloseEngineTime = EngineTime.ToFloat(GameInstance.GetEngineTime(this.GetGameInstance()));
    }

    public func GetLastEcuCloseEngineTime() -> Float {
        return this.m_lastEcuCloseEngineTime;
    }

    public func RecordReloadTrace(msg: String) -> Void {
        this.m_reloadSeenCount += 1;
        this.m_lastReloadTrace = msg;
    }

    public func GetLastReloadTraceForTest() -> String {
        return "cnt=" + IntToString(this.m_reloadSeenCount) + " last=" + this.m_lastReloadTrace;
    }

    public func NotifyEcuLaptopClosed() -> Void {
        this.MarkEcuEscHandled();
        this.m_ecuController = null;
        this.m_ecuLaptopOpen = false;
        this.m_ecuVehicle = null;
        this.m_ecuSlot = -1;
        let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(this.GetGameInstance());
        if IsDefined(garageSys) {
            garageSys.ClearEcuTargetVehicle();
        }
    }

    public func OpenEcuLaptopForVehicle(veh: ref<VehicleObject>) -> Bool {
        if !IsDefined(veh) || !veh.IsAttached() {
            return false;
        }
        if Cb2079QuestExemptions.IsNonModdableSpecialVehicleObject(veh) {
            return false;
        }
        let gi: GameInstance = this.GetGameInstance();
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        let mgr: ref<PopupsManager> = this.m_popupsManager;
        if !IsDefined(mgr) {
            if IsDefined(hudSys) {
                hudSys.ShowBanner("ECU LAPTOP UNAVAILABLE - POPUPS HOST NOT READY");
            }
            return false;
        }
        if this.m_ecuLaptopOpen || mgr.Cb2079IsEcuOpenOrPending() {
            return true;
        }
        if this.m_hubOpen {
            this.ClosePitStopHub();
        }
        let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
        let ps: ref<VehicleComponentPS> = veh.GetVehiclePS();
        let isPlayerCar: Bool = veh.IsPlayerVehicle() || (IsDefined(ps) && ps.GetIsPlayerVehicle());
        let slot: Int32 = IsDefined(stateSys) ? stateSys.GetOrAllocateSlotForRecord(veh.GetRecordID(), isPlayerCar) : -1;
        let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(gi);
        if IsDefined(garageSys) {
            garageSys.SetEcuTargetVehicle(veh);
        }
        let opened: Bool = mgr.Cb2079ShowEcuLaptop(veh, slot);
        if opened {
            this.NotifyEcuLaptopOpened(veh, slot);
        } else {
            if IsDefined(garageSys) {
                garageSys.ClearEcuTargetVehicle();
            }
            if IsDefined(hudSys) && IsDefined(stateSys) && stateSys.IsStateRestored() {
                hudSys.ShowBanner("ECU LAPTOP BLOCKED - CLOSE ACTIVE POPUP AND RETRY [R]");
            }
        }
        return opened;
    }

    public func CloseEcuLaptop() -> Void {
        let mgr: ref<PopupsManager> = this.m_popupsManager;
        if IsDefined(mgr) {
            mgr.Cb2079CloseEcuLaptop();
        }
        this.NotifyEcuLaptopClosed();
    }

    public func RequestOpenBrowserShop() -> Void {
        this.m_pendingBrowserUrl = "NETdir://2079garage.nc";
    }

    public func ConsumePendingBrowserUrl() -> String {
        let u: String = this.m_pendingBrowserUrl;
        this.m_pendingBrowserUrl = "";
        return u;
    }

    public func IsHubOpen() -> Bool {
        return this.m_hubOpen && this.m_activeHubId >= 207901 && this.m_activeHubId <= 207999;
    }

    public func GetActiveHubId() -> Int32 { return this.m_activeHubId; }
    public func GetSelectedIndex() -> Int32 { return this.m_selectedIdx; }

    public func ExecuteCommandById(cmdId: Int32) -> Bool {
        switch cmdId {
            case 1:  return this.ExecuteCommand(Cb2079GarageCommand.ToggleDriftMode);
            case 2:  return this.ExecuteCommand(Cb2079GarageCommand.TriggerNitrous);
            case 3:  return this.ExecuteCommand(Cb2079GarageCommand.UpgradeBeaterTier);
            case 4:  return this.ExecuteCommand(Cb2079GarageCommand.RepairBodywork);
            case 5:  return this.ExecuteCommand(Cb2079GarageCommand.CycleNeonLights);
            case 6:  return this.ExecuteCommand(Cb2079GarageCommand.CycleCamber);
            case 7:  return this.ExecuteCommand(Cb2079GarageCommand.CycleBodykit);
            case 8:  return this.ExecuteCommand(Cb2079GarageCommand.ResprayHeatDrop);
            case 9:  return this.ExecuteCommand(Cb2079GarageCommand.LaunchNextBlacklist);
            case 10: return this.ExecuteCommand(Cb2079GarageCommand.RebuyMaiMai);
            case 11: return this.ExecuteCommand(Cb2079GarageCommand.RebuyGalena);
            case 12: return this.ExecuteCommand(Cb2079GarageCommand.RebuyHella);
            case 13: return this.ExecuteCommand(Cb2079GarageCommand.RebuyHozuki);
            case 14: return this.ExecuteCommand(Cb2079GarageCommand.ClaimLoaner);
            default: return false;
        }
    }

    // Authoritative Command Dispatcher (shared by DialogChoiceHubs AND Computer OS "2079 GARAGE" tab)
    public func ExecuteCommand(cmd: Cb2079GarageCommand) -> Bool {
        let gi: GameInstance = this.GetGameInstance();
        let driftSys: ref<Edgerunners2079DriftPhysicsSystem> = Edgerunners2079DriftPhysicsSystem.Get(gi);
        let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(gi);
        let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(gi);
        let blSys: ref<Edgerunners2079BlacklistSystem> = Edgerunners2079BlacklistSystem.Get(gi);

        switch cmd {
            case Cb2079GarageCommand.ToggleDriftMode:
                return IsDefined(driftSys) && driftSys.ToggleDriftMode();
            case Cb2079GarageCommand.TriggerNitrous:
                return IsDefined(driftSys) && driftSys.TriggerNitrous();
            case Cb2079GarageCommand.UpgradeBeaterTier:
                return IsDefined(garageSys) && garageSys.UpgradeCurrentBeaterTier();
            case Cb2079GarageCommand.RepairBodywork:
                return IsDefined(garageSys) && garageSys.RepairCurrentVehicleBodywork();
            case Cb2079GarageCommand.CycleNeonLights:
                if IsDefined(garageSys) { garageSys.CycleNeonLightPreset(); return true; }
                return false;
            case Cb2079GarageCommand.CycleCamber:
                if IsDefined(garageSys) { garageSys.CycleCamberPreset(); return true; }
                return false;
            case Cb2079GarageCommand.CycleBodykit:
                if IsDefined(garageSys) { garageSys.CycleBodykitAppearance(); return true; }
                return false;
            case Cb2079GarageCommand.ResprayHeatDrop:
                return IsDefined(garageSys) && garageSys.ExecuteResprayHeatDrop();
            case Cb2079GarageCommand.LaunchNextBlacklist:
                return IsDefined(blSys) && blSys.LaunchNextBlacklistRace();
            case Cb2079GarageCommand.RebuyMaiMai:
                return IsDefined(lossSys) && lossSys.RebuyBeaterSlot(1);
            case Cb2079GarageCommand.RebuyGalena:
                return IsDefined(lossSys) && lossSys.RebuyBeaterSlot(2);
            case Cb2079GarageCommand.RebuyHella:
                return IsDefined(lossSys) && lossSys.RebuyBeaterSlot(3);
            case Cb2079GarageCommand.RebuyHozuki:
                return IsDefined(lossSys) && lossSys.RebuyBeaterSlot(4);
            case Cb2079GarageCommand.ClaimLoaner:
                return IsDefined(lossSys) && lossSys.ClaimLoanerBeater();
            default:
                return false;
        }
    }

    public func BuildActiveDialogChoiceHubs() -> DialogChoiceHubs {
        let hubsData: DialogChoiceHubs;
        if this.m_hubOpen && this.m_activeHubId >= 207901 && this.m_activeHubId <= 207999 {
            let hubData: ListChoiceHubData;
            hubData.id = this.m_activeHubId;
            hubData.activityState = EVisualizerActivityState.Active;
            hubData.title = this.GetHubTitle(this.m_activeHubId);
            hubData.choices = this.BuildChoicesForHub(this.m_activeHubId);
            ArrayPush(hubsData.choiceHubs, hubData);
        }
        return hubsData;
    }

    // Authoritative DialogChoiceHubs (207901..207999): writes ActiveChoiceHubID & SelectedIndex BEFORE DialogChoiceHubs
    public func OpenPitStopHub(hubId: Int32) -> Void {
        let gi: GameInstance = this.GetGameInstance();
        let bb: ref<IBlackboard> = GameInstance.GetBlackboardSystem(gi).Get(GetAllBlackboardDefs().UIInteractions);
        if !IsDefined(bb) {
            return;
        }
        let targetHub: Int32 = Clamp(hubId, 207901, 207905);
        this.m_activeHubId = targetHub;
        this.m_selectedIdx = 0;
        this.m_hubOpen = true;

        let hubData: ListChoiceHubData;
        hubData.id = targetHub;
        hubData.activityState = EVisualizerActivityState.Active;
        hubData.title = this.GetHubTitle(targetHub);
        hubData.choices = this.BuildChoicesForHub(targetHub);

        let hubsData: DialogChoiceHubs;
        ArrayPush(hubsData.choiceHubs, hubData);

        bb.SetInt(GetAllBlackboardDefs().UIInteractions.ActiveChoiceHubID, targetHub, true);
        bb.SetInt(GetAllBlackboardDefs().UIInteractions.SelectedIndex, 0, true);
        bb.SetVariant(GetAllBlackboardDefs().UIInteractions.DialogChoiceHubs, ToVariant(hubsData), true);
    }

    public func ClosePitStopHub() -> Void {
        let gi: GameInstance = this.GetGameInstance();
        let bb: ref<IBlackboard> = GameInstance.GetBlackboardSystem(gi).Get(GetAllBlackboardDefs().UIInteractions);
        this.m_hubOpen = false;
        this.m_activeHubId = 0;
        if IsDefined(bb) {
            let emptyHubs: DialogChoiceHubs;
            bb.SetInt(GetAllBlackboardDefs().UIInteractions.ActiveChoiceHubID, -1, true);
            bb.SetInt(GetAllBlackboardDefs().UIInteractions.SelectedIndex, 0, true);
            bb.SetVariant(GetAllBlackboardDefs().UIInteractions.DialogChoiceHubs, ToVariant(emptyHubs), true);
        }
    }

    private func GetHubTitle(hubId: Int32) -> String {
        switch hubId {
            case 207902: return "2079 PERFORMANCE & TIERS";
            case 207903: return "2079 VISUAL STUDIO";
            case 207904: return "2079 BLACKLIST LADDER";
            case 207905: return "2079 RE-BUY & LOANER";
            default:     return "2079 PIT-STOP GARAGE";
        }
    }

    private func MakeChoice(label: String) -> ListChoiceData {
        let c: ListChoiceData;
        c.localizedName = label;
        c.inputActionName = n"Choice1";
        return c;
    }

    private func BuildChoicesForHub(hubId: Int32) -> array<ListChoiceData> {
        let list: array<ListChoiceData>;
        if hubId == 207901 {
            ArrayPush(list, this.MakeChoice("Toggle Grip / Carbon Drift Mode"));
            ArrayPush(list, this.MakeChoice("Upgrade Current Beater Tier (t0 -> t3)"));
            ArrayPush(list, this.MakeChoice("Visual Studio (Lights / Camber / Bodykit / Respray)"));
            ArrayPush(list, this.MakeChoice("Launch Next Blacklist Pink-Slip Race"));
            ArrayPush(list, this.MakeChoice("Dealership Re-Buy & Free Loaner MaiMai"));
            ArrayPush(list, this.MakeChoice("Close Pit-Stop"));
        } else if hubId == 207903 {
            ArrayPush(list, this.MakeChoice("Cycle Neon / Light RGB Preset"));
            ArrayPush(list, this.MakeChoice("Cycle Stance / Camber Level"));
            ArrayPush(list, this.MakeChoice("Cycle Bodykit Appearance"));
            ArrayPush(list, this.MakeChoice("Repair Bodywork & Glass (750 E$)"));
            ArrayPush(list, this.MakeChoice("Respray Heat-Drop (1000 E$, Out of Sight)"));
            ArrayPush(list, this.MakeChoice("Back"));
        } else if hubId == 207905 {
            ArrayPush(list, this.MakeChoice("Claim Free Loaner MaiMai (0 E$, if 0 cars owned)"));
            ArrayPush(list, this.MakeChoice("Re-Buy Stock MaiMai t0 (4000 E$)"));
            ArrayPush(list, this.MakeChoice("Re-Buy Stock Galena t0 (6500 E$)"));
            ArrayPush(list, this.MakeChoice("Re-Buy Stock Hella t0 (8000 E$)"));
            ArrayPush(list, this.MakeChoice("Re-Buy Stock Hozuki t0 (11000 E$)"));
            ArrayPush(list, this.MakeChoice("Back"));
        } else {
            ArrayPush(list, this.MakeChoice("Launch Next Blacklist Race"));
            ArrayPush(list, this.MakeChoice("Back"));
        }
        return list;
    }

    public func HandleHubSelection(choiceIndex: Int32) -> Void {
        if !this.m_hubOpen {
            return;
        }
        if this.m_activeHubId == 207901 {
            switch choiceIndex {
                case 0: this.ExecuteCommand(Cb2079GarageCommand.ToggleDriftMode); this.ClosePitStopHub(); break;
                case 1: this.ExecuteCommand(Cb2079GarageCommand.UpgradeBeaterTier); this.ClosePitStopHub(); break;
                case 2: this.OpenPitStopHub(207903); break;
                case 3: this.ExecuteCommand(Cb2079GarageCommand.LaunchNextBlacklist); this.ClosePitStopHub(); break;
                case 4: this.OpenPitStopHub(207905); break;
                default: this.ClosePitStopHub(); break;
            }
        } else if this.m_activeHubId == 207903 {
            switch choiceIndex {
                case 0: this.ExecuteCommand(Cb2079GarageCommand.CycleNeonLights); break;
                case 1: this.ExecuteCommand(Cb2079GarageCommand.CycleCamber); break;
                case 2: this.ExecuteCommand(Cb2079GarageCommand.CycleBodykit); break;
                case 3: this.ExecuteCommand(Cb2079GarageCommand.RepairBodywork); break;
                case 4: this.ExecuteCommand(Cb2079GarageCommand.ResprayHeatDrop); this.ClosePitStopHub(); break;
                default: this.OpenPitStopHub(207901); break;
            }
        } else if this.m_activeHubId == 207905 {
            switch choiceIndex {
                case 0: this.ExecuteCommand(Cb2079GarageCommand.ClaimLoaner); this.ClosePitStopHub(); break;
                case 1: this.ExecuteCommand(Cb2079GarageCommand.RebuyMaiMai); this.ClosePitStopHub(); break;
                case 2: this.ExecuteCommand(Cb2079GarageCommand.RebuyGalena); this.ClosePitStopHub(); break;
                case 3: this.ExecuteCommand(Cb2079GarageCommand.RebuyHella); this.ClosePitStopHub(); break;
                case 4: this.ExecuteCommand(Cb2079GarageCommand.RebuyHozuki); this.ClosePitStopHub(); break;
                default: this.OpenPitStopHub(207901); break;
            }
        } else {
            this.ClosePitStopHub();
        }
    }

    public static func IsPositionInPlayerApartment(pos: Vector4) -> Bool {
        // Exact 5-apartment cylinder anchors (18.0m 2D radius, 6.5m half-height Z):
        // H10, Corpo Plaza, The Glen, Northside, Japantown
        let a: Vector4;
        a.W = 1.0;

        a.X = -1382.20; a.Y = 1270.59; a.Z = 123.06;
        if Vector4.Distance2D(pos, a) <= 18.0 && AbsF(pos.Z - a.Z) <= 6.5 { return true; }

        a.X = -1606.57; a.Y = 359.04; a.Z = 49.42;
        if Vector4.Distance2D(pos, a) <= 18.0 && AbsF(pos.Z - a.Z) <= 6.5 { return true; }

        a.X = -1525.41; a.Y = -969.75; a.Z = 87.37;
        if Vector4.Distance2D(pos, a) <= 18.0 && AbsF(pos.Z - a.Z) <= 6.5 { return true; }

        a.X = -1504.78; a.Y = 2228.61; a.Z = 22.27;
        if Vector4.Distance2D(pos, a) <= 18.0 && AbsF(pos.Z - a.Z) <= 6.5 { return true; }

        a.X = -784.79; a.Y = 978.12; a.Z = 28.21;
        if Vector4.Distance2D(pos, a) <= 18.0 && AbsF(pos.Z - a.Z) <= 6.5 { return true; }

        return false;
    }

    public func IsCurrentPlayerInApartment() -> Bool {
        let player: ref<PlayerPuppet> = GetPlayer(this.GetGameInstance());
        return IsDefined(player) && Edgerunners2079GarageUI.IsPositionInPlayerApartment(player.GetWorldPosition());
    }

    public func CheckApartmentCylinder(x: Float, y: Float, z: Float) -> Bool {
        let p: Vector4;
        p.X = x; p.Y = y; p.Z = z; p.W = 1.0;
        return Edgerunners2079GarageUI.IsPositionInPlayerApartment(p);
    }
}

// Protect injected 207901..207999 hubs from native DialogVisualizerLogic wipes.
// Co-existence (proven Patch 2.51 pattern): re-inject active hub into value and pass through to wrappedMethod.
@wrapMethod(InteractionUIBase)
protected cb func OnDialogsData(value: Variant) -> Bool {
    let player: ref<GameObject> = this.GetPlayerControlledObject();
    if IsDefined(player) {
        let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(player.GetGame());
        if IsDefined(uiSys) && uiSys.IsHubOpen() {
            let incoming: DialogChoiceHubs = FromVariant<DialogChoiceHubs>(value);
            if ArraySize(incoming.choiceHubs) == 0 {
                let customHubs: DialogChoiceHubs = uiSys.BuildActiveDialogChoiceHubs();
                value = ToVariant(customHubs);
            }
        }
    }
    return wrappedMethod(value);
}

@wrapMethod(dialogWidgetGameController)
protected cb func OnDialogsActivateHub(activeHubId: Int32) -> Bool {
    if activeHubId <= 0 {
        let player: ref<GameObject> = this.GetPlayerControlledObject();
        if IsDefined(player) {
            let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(player.GetGame());
            if IsDefined(uiSys) && uiSys.IsHubOpen() {
                let customId: Int32 = uiSys.GetActiveHubId();
                let hubCount: Int32 = ArraySize(this.m_data.choiceHubs);
                if hubCount == 0 || (hubCount == 1 && this.m_data.choiceHubs[0].id == customId) {
                    activeHubId = customId;
                }
            }
        }
    }
    return wrappedMethod(activeHubId);
}

@wrapMethod(dialogWidgetGameController)
protected cb func OnDialogsSelectIndex(index: Int32) -> Bool {
    if index < 0 {
        let player: ref<GameObject> = this.GetPlayerControlledObject();
        if IsDefined(player) {
            let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(player.GetGame());
            if IsDefined(uiSys) && uiSys.IsHubOpen() {
                let customId: Int32 = uiSys.GetActiveHubId();
                let hubCount: Int32 = ArraySize(this.m_data.choiceHubs);
                if hubCount == 0 || (hubCount == 1 && this.m_data.choiceHubs[0].id == customId) {
                    index = uiSys.GetSelectedIndex();
                }
            }
        }
    }
    return wrappedMethod(index);
}

// Secondary Safe-House Computer OS "2079 GARAGE" Tab (scoped strictly to V's 5 Night City apartments; co-exists with sibling mods)
@addMethod(ComputerControllerPS)
private func Cb2079IsPlayerInApartment(pos: Vector4) -> Bool {
    return Edgerunners2079GarageUI.IsPositionInPlayerApartment(pos);
}

@addMethod(ComputerControllerPS)
private func Cb2079InjectGarageMenuButton(pkgs: array<SComputerMenuButtonWidgetPackage>) -> array<SComputerMenuButtonWidgetPackage> {
    if ArraySize(pkgs) == 0 {
        return pkgs;
    }
    let gi: GameInstance = this.GetGameInstance();
    if !GameInstance.IsValid(gi) {
        return pkgs;
    }
    let ps: ref<PlayerSystem> = GameInstance.GetPlayerSystem(gi);
    let player: ref<GameObject> = IsDefined(ps) ? ps.GetLocalPlayerMainGameObject() : null;
    if !IsDefined(player) || !this.Cb2079IsPlayerInApartment(player.GetWorldPosition()) {
        return pkgs;
    }

    let insertAt: Int32 = ArraySize(pkgs);
    let i: Int32 = 0;
    while i < ArraySize(pkgs) {
        if Equals(pkgs[i].widgetName, "cb2079_garage") {
            return pkgs;
        }
        if Equals(pkgs[i].widgetName, "internet") {
            insertAt = i;
        }
        i += 1;
    }

    let garagePkg: SComputerMenuButtonWidgetPackage = pkgs[0];
    garagePkg.displayName = "2079 GARAGE";
    garagePkg.widgetName = "cb2079_garage";
    garagePkg.counter = 0;
    garagePkg.ownerID = this.GetID();
    ArrayInsert(pkgs, insertAt, garagePkg);
    return pkgs;
}

@wrapMethod(ComputerControllerPS)
public func GetMenuButtonWidgets() -> array<SComputerMenuButtonWidgetPackage> {
    return this.Cb2079InjectGarageMenuButton(wrappedMethod());
}

@wrapMethod(ComputerControllerPS)
public func GetMainMenuButtonWidgets() -> array<SComputerMenuButtonWidgetPackage> {
    return this.Cb2079InjectGarageMenuButton(wrappedMethod());
}

@addMethod(Computer)
public func Cb2079SetComputerZoomForTest(zoomIn: Bool) -> Void {
    let ps: ref<ComputerControllerPS> = this.GetDevicePS();
    let player: ref<PlayerPuppet> = GetPlayer(this.GetGame());
    if !IsDefined(ps) || !IsDefined(player) {
        return;
    }
    if zoomIn {
        ps.SetIsInSleepMode(false);
        if !ps.IsAdvancedInteractionModeOn() {
            let act: ref<ToggleZoomInteraction> = ps.ActionToggleZoomInteraction();
            if IsDefined(act) {
                this.ExecuteAction(act, player);
            }
        }
    } else {
        this.SetZoomBlackboardValues(false, 0.5);
        this.RemoveHudButtonHelper();
        this.RegisterPlayerInputListener(false);
        this.ToggleCameraZoom(false);
        ps.SetAdvancedInteractionModeOn(false);
        this.RefreshInteraction(gamedeviceRequestType.Direct, player);
    }
}

@addMethod(ComputerInkGameController)
public func Cb2079OpenInternetForTest() -> Void {
    this.ShowInternet();
}

@wrapMethod(ComputerInkGameController)
protected func SetupWidgets() -> Void {
    wrappedMethod();
    let player: ref<GameObject> = this.GetPlayerControlledObject();
    if IsDefined(player) {
        let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(player.GetGame());
        if IsDefined(uiSys) && uiSys.IsCurrentPlayerInApartment() {
            uiSys.RegisterComputerController(this);
        }
    }
}

@wrapMethod(ComputerInkGameController)
private func ShowMenuByName(elementName: String) -> Void {
    if Equals(elementName, "cb2079_garage") {
        let player: ref<GameObject> = this.GetPlayerControlledObject();
        if IsDefined(player) {
            let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(player.GetGame());
            if IsDefined(uiSys) {
                uiSys.RegisterComputerController(this);
                uiSys.RequestOpenBrowserShop();
            }
        }
        this.ShowInternet();
        return;
    }
    wrappedMethod(elementName);
}

@wrapMethod(ComputerInkGameController)
protected cb func OnUninitialize() -> Bool {
    let player: ref<GameObject> = this.GetPlayerControlledObject();
    if IsDefined(player) {
        let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(player.GetGame());
        if IsDefined(uiSys) {
            uiSys.UnregisterComputerController(this);
            if uiSys.IsHubOpen() {
                uiSys.ClosePitStopHub();
            }
        }
    }
    return wrappedMethod();
}
