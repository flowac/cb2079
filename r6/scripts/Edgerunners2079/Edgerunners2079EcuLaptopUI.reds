module Edgerunners2079

// Native Engine-Bay ECU Tuning Laptop Modal (Zero Extra Dependencies)
// Hosted on vanilla PopupsManager + ShardNotificationController (unpaused live world view,
// native mouse/gamepad cursor, scoped strictly to the interacted VehicleObject).
// Zero bare GetGameInstance() inside OnInitialize/inkLogicController; resolves GameInstance via playerPuppet.GetGame().

public class Cb2079EcuActionData extends inkUserData {
    // 1=SelectTab, 2=Close, 3=ToggleDriftMode, 4=AdjustSlider, 5=ResetSliders,
    // 6=UpgradePart, 7=SetPaint, 8=CycleCamber, 9=CycleBodykit, 10=CycleLightCh,
    // 11=Repair, 12=Respray, 13=CycleStance
    public let actionType: Int32;
    public let paramA: Int32;
    public let paramB: Int32;
}

@addField(ShardReadPopupData)
public let m_cb2079IsEcuLaptop: Bool;

@addField(ShardReadPopupData)
public let m_cb2079Vehicle: wref<VehicleObject>;

@addField(ShardReadPopupData)
public let m_cb2079Slot: Int32;

@addField(PopupsManager)
private let m_cb2079EcuToken: ref<inkGameNotificationToken>;

@addMethod(PopupsManager)
public func Cb2079ShowEcuLaptop(veh: ref<VehicleObject>, slot: Int32) -> Bool {
    if !IsDefined(veh) || !veh.IsAttached() {
        return false;
    }
    // Self-healing token guard: if an orphaned/stale token exists with no live controller, clear it instead of wedging [R]
    if IsDefined(this.m_cb2079EcuToken) {
        let playerChk: ref<GameObject> = this.GetPlayerControlledObject();
        let hasLiveCtrl: Bool = false;
        if IsDefined(playerChk) {
            let uiChk: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(playerChk.GetGame());
            if IsDefined(uiChk) {
                hasLiveCtrl = uiChk.HasActiveEcuController();
            }
        }
        if hasLiveCtrl {
            return false;
        }
        this.Cb2079CloseEcuLaptop();
    }
    if !this.CanShowExclusivePopUp() {
        return false;
    }
    let data: ref<ShardReadPopupData> = new ShardReadPopupData();
    data.notificationName = n"base\\gameplay\\gui\\widgets\\notifications\\shard_notification.inkwidget";
    data.queueName = n"shards";
    data.requiredGameState = n"inkGameState";
    data.isBlocking = true;
    data.useCursor = true;
    data.m_cb2079IsEcuLaptop = true;
    data.m_cb2079Vehicle = veh;
    data.m_cb2079Slot = slot;
    let tok: ref<inkGameNotificationToken> = this.ShowGameNotification(data);
    if !IsDefined(tok) {
        return false;
    }
    this.m_cb2079EcuToken = tok;
    this.m_cb2079EcuToken.RegisterListener(this, n"OnCb2079EcuLaptopClosed");
    this.m_isBlockingPopupOpened = true;
    return true;
}

@addMethod(PopupsManager)
public func Cb2079CloseEcuLaptop() -> Void {
    if IsDefined(this.m_cb2079EcuToken) {
        let tok: ref<inkGameNotificationToken> = this.m_cb2079EcuToken;
        this.m_cb2079EcuToken = null;
        this.m_isBlockingPopupOpened = false;
        tok.TriggerCallback(null);
    }
}

@addMethod(PopupsManager)
protected cb func OnCb2079EcuLaptopClosed(data: ref<inkGameNotificationData>) -> Bool {
    this.m_cb2079EcuToken = null;
    this.m_isBlockingPopupOpened = false;
    let player: ref<GameObject> = this.GetPlayerControlledObject();
    if IsDefined(player) {
        let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(player.GetGame());
        if IsDefined(uiSys) {
            uiSys.NotifyEcuLaptopClosed();
        }
    }
    return true;
}

@wrapMethod(PopupsManager)
protected cb func OnPlayerAttach(playerPuppet: ref<GameObject>) -> Bool {
    let ret: Bool = wrappedMethod(playerPuppet);
    if IsDefined(playerPuppet) {
        let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(playerPuppet.GetGame());
        if IsDefined(uiSys) {
            uiSys.RegisterPopupsManager(this);
        }
    }
    return ret;
}

@wrapMethod(PopupsManager)
protected cb func OnPlayerDetach(playerPuppet: ref<GameObject>) -> Bool {
    this.Cb2079CloseEcuLaptop();
    if IsDefined(playerPuppet) {
        let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(playerPuppet.GetGame());
        if IsDefined(uiSys) {
            uiSys.UnregisterPopupsManager(this);
        }
    }
    return wrappedMethod(playerPuppet);
}

@wrapMethod(PopupsManager)
private func HideExclusivePopUps() -> Void {
    this.Cb2079CloseEcuLaptop();
    wrappedMethod();
}

// ===========================================================================
// ShardNotificationController Host for Engine-Bay ECU Laptop
// ===========================================================================

@addField(ShardNotificationController)
private let m_cb2079EcuActive: Bool;

@addField(ShardNotificationController)
private let m_cb2079EcuContextPushed: Bool;

@addField(ShardNotificationController)
private let m_cb2079EcuRoot: wref<inkCanvas>;

@addField(ShardNotificationController)
private let m_cb2079EcuTab: Int32; // 0=ECU Handling, 1=Modular Parts, 2=Live Visuals

@addField(ShardNotificationController)
private let m_cb2079EcuToast: String;

@addField(ShardNotificationController)
private let m_cb2079DirectPaint: Int32;

@addField(ShardNotificationController)
private let m_cb2079DirectCamber: Int32;

@addField(ShardNotificationController)
private let m_cb2079DirectLight0: Int32;

@addField(ShardNotificationController)
private let m_cb2079DirectLight1: Int32;

@addField(ShardNotificationController)
private let m_cb2079DirectLight2: Int32;

@addField(ShardNotificationController)
private let m_cb2079DirectLight3: Int32;

@addMethod(ShardNotificationController)
private func Cb2079MakeColor(r: Float, g: Float, b: Float, a: Float) -> HDRColor {
    let c: HDRColor;
    c.Red = r; c.Green = g; c.Blue = b; c.Alpha = a;
    return c;
}

@addMethod(ShardNotificationController)
private func Cb2079MakeMargin(l: Float, t: Float, r: Float, b: Float) -> inkMargin {
    let m: inkMargin;
    m.left = l; m.top = t; m.right = r; m.bottom = b;
    return m;
}

@addMethod(ShardNotificationController)
private func Cb2079MakeVec2(x: Float, y: Float) -> Vector2 {
    let v: Vector2;
    v.X = x; v.Y = y;
    return v;
}

@addMethod(ShardNotificationController)
private func Cb2079AddText(parent: ref<inkCompoundWidget>, label: String, x: Float, y: Float, size: Int32, color: HDRColor) -> ref<inkText> {
    let t: ref<inkText> = new inkText();
    t.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    t.SetFontStyle(n"Bold");
    t.SetFontSize(size);
    t.SetTintColor(color);
    t.SetText(label);
    t.SetMargin(this.Cb2079MakeMargin(x, y, 0.0, 0.0));
    t.SetAnchor(inkEAnchor.TopLeft);
    t.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
    t.SetInteractive(false);
    t.Reparent(parent);
    return t;
}

@addMethod(ShardNotificationController)
private func Cb2079AddButton(
    parent: ref<inkCompoundWidget>,
    label: String,
    x: Float,
    y: Float,
    w: Float,
    h: Float,
    bgColor: HDRColor,
    textColor: HDRColor,
    actionType: Int32,
    paramA: Int32,
    paramB: Int32
) -> ref<inkRectangle> {
    let btn: ref<inkRectangle> = new inkRectangle();
    btn.SetSize(this.Cb2079MakeVec2(w, h));
    btn.SetMargin(this.Cb2079MakeMargin(x, y, 0.0, 0.0));
    btn.SetAnchor(inkEAnchor.TopLeft);
    btn.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
    btn.SetTintColor(bgColor);
    btn.SetInteractive(true);

    let data: ref<Cb2079EcuActionData> = new Cb2079EcuActionData();
    data.actionType = actionType;
    data.paramA = paramA;
    data.paramB = paramB;
    btn.SetUserData(data);
    btn.RegisterToCallback(n"OnRelease", this, n"OnCb2079EcuButtonRelease");
    btn.Reparent(parent);

    this.Cb2079AddText(parent, label, x + 12.0, y + 7.0, 18, textColor);
    return btn;
}

@addMethod(ShardNotificationController)
private func Cb2079AddStatBar(parent: ref<inkCompoundWidget>, label: String, value: Int32, x: Float, y: Float, maxW: Float, fillColor: HDRColor) -> Void {
    this.Cb2079AddText(parent, label + " " + IntToString(value), x, y, 16, this.Cb2079MakeColor(0.85, 0.90, 0.95, 1.0));
    let bg: ref<inkRectangle> = new inkRectangle();
    bg.SetSize(this.Cb2079MakeVec2(maxW, 10.0));
    bg.SetMargin(this.Cb2079MakeMargin(x, y + 20.0, 0.0, 0.0));
    bg.SetAnchor(inkEAnchor.TopLeft);
    bg.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
    bg.SetTintColor(this.Cb2079MakeColor(0.12, 0.14, 0.18, 1.0));
    bg.SetInteractive(false);
    bg.Reparent(parent);

    let fillW: Float = MaxF(4.0, (Cast<Float>(Clamp(value, 0, 100)) / 100.0) * maxW);
    let fg: ref<inkRectangle> = new inkRectangle();
    fg.SetSize(this.Cb2079MakeVec2(fillW, 10.0));
    fg.SetMargin(this.Cb2079MakeMargin(x, y + 20.0, 0.0, 0.0));
    fg.SetAnchor(inkEAnchor.TopLeft);
    fg.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
    fg.SetTintColor(fillColor);
    fg.SetInteractive(false);
    fg.Reparent(parent);
}

@addMethod(ShardNotificationController)
private func Cb2079AddSliderRow(
    parent: ref<inkCompoundWidget>,
    title: String,
    leftLabel: String,
    rightLabel: String,
    readout: String,
    sliderId: Int32,
    val: Int32,
    x: Float,
    y: Float
) -> Void {
    let cyan: HDRColor = this.Cb2079MakeColor(0.05, 0.90, 1.0, 1.0);
    let yellow: HDRColor = this.Cb2079MakeColor(0.98, 0.82, 0.12, 1.0);
    let white: HDRColor = this.Cb2079MakeColor(0.95, 0.96, 0.98, 1.0);
    let muted: HDRColor = this.Cb2079MakeColor(0.65, 0.72, 0.80, 1.0);
    let btnBg: HDRColor = this.Cb2079MakeColor(0.18, 0.24, 0.34, 1.0);

    let signStr: String = val > 0 ? ("+" + IntToString(val)) : IntToString(val);
    this.Cb2079AddText(parent, title + "  [" + signStr + "]", x, y, 21, yellow);
    this.Cb2079AddText(parent, readout, x + 360.0, y + 2.0, 17, cyan);

    this.Cb2079AddButton(parent, "[-]", x, y + 32.0, 56.0, 36.0, btnBg, white, 4, sliderId, -1);

    let trackX: Float = x + 68.0;
    let trackW: Float = 520.0;
    let trackY: Float = y + 42.0;

    let track: ref<inkRectangle> = new inkRectangle();
    track.SetSize(this.Cb2079MakeVec2(trackW, 16.0));
    track.SetMargin(this.Cb2079MakeMargin(trackX, trackY, 0.0, 0.0));
    track.SetAnchor(inkEAnchor.TopLeft);
    track.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
    track.SetTintColor(this.Cb2079MakeColor(0.11, 0.14, 0.19, 1.0));
    track.SetInteractive(false);
    track.Reparent(parent);

    // Center tick (0 = stock neutral)
    let centerX: Float = trackX + (trackW * 0.5);
    let tick: ref<inkRectangle> = new inkRectangle();
    tick.SetSize(this.Cb2079MakeVec2(4.0, 24.0));
    tick.SetMargin(this.Cb2079MakeMargin(centerX - 2.0, trackY - 4.0, 0.0, 0.0));
    tick.SetAnchor(inkEAnchor.TopLeft);
    tick.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
    tick.SetTintColor(white);
    tick.SetInteractive(false);
    tick.Reparent(parent);

    // Centered-zero fill bar
    let clamped: Int32 = Clamp(val, -5, 5);
    if clamped != 0 {
        let halfW: Float = trackW * 0.5;
        let magW: Float = (Cast<Float>(Abs(clamped)) / 5.0) * halfW;
        let fillX: Float = clamped > 0 ? centerX : (centerX - magW);
        let fillColor: HDRColor = clamped > 0 ? cyan : yellow;
        let fill: ref<inkRectangle> = new inkRectangle();
        fill.SetSize(this.Cb2079MakeVec2(magW, 16.0));
        fill.SetMargin(this.Cb2079MakeMargin(fillX, trackY, 0.0, 0.0));
        fill.SetAnchor(inkEAnchor.TopLeft);
        fill.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
        fill.SetTintColor(fillColor);
        fill.SetInteractive(false);
        fill.Reparent(parent);
    }

    this.Cb2079AddButton(parent, "[+]", trackX + trackW + 12.0, y + 32.0, 56.0, 36.0, btnBg, white, 4, sliderId, 1);

    this.Cb2079AddText(parent, leftLabel, trackX, y + 72.0, 15, muted);
    this.Cb2079AddText(parent, "STOCK (0)", centerX - 36.0, y + 72.0, 15, muted);
    this.Cb2079AddText(parent, rightLabel, trackX + trackW - 150.0, y + 72.0, 15, muted);
}

@addMethod(ShardNotificationController)
private func Cb2079StageLabel(lvl: Int32) -> String {
    switch lvl {
        case 1: return "STREET [1/3]";
        case 2: return "PRO [2/3]";
        case 3: return "SUPERPRO [3/3]";
        default: return "STOCK [0/3]";
    }
}

@addMethod(ShardNotificationController)
private func Cb2079CategoryName(catId: Int32) -> String {
    switch catId {
        case 0: return "ENGINE / TURBO";
        case 1: return "TRANSMISSION / DIFF";
        case 2: return "NITROUS SYSTEM";
        case 3: return "SUSPENSION / TIRES";
        case 4: return "BRAKES / WEIGHT";
        case 5: return "PURSUIT ARMOR";
        default: return "PART";
    }
}

@addMethod(ShardNotificationController)
private func Cb2079GetDirectLight(ch: Int32) -> Int32 {
    switch ch {
        case 0: return this.m_cb2079DirectLight0;
        case 1: return this.m_cb2079DirectLight1;
        case 2: return this.m_cb2079DirectLight2;
        default: return this.m_cb2079DirectLight3;
    }
}

@addMethod(ShardNotificationController)
private func Cb2079SetDirectLight(ch: Int32, preset: Int32) -> Void {
    switch ch {
        case 0: this.m_cb2079DirectLight0 = preset; break;
        case 1: this.m_cb2079DirectLight1 = preset; break;
        case 2: this.m_cb2079DirectLight2 = preset; break;
        default: this.m_cb2079DirectLight3 = preset; break;
    }
}

@addMethod(ShardNotificationController)
public func Cb2079IsEcuActive() -> Bool {
    return this.m_cb2079EcuActive;
}

@addMethod(ShardNotificationController)
public func Cb2079IsRootVisible() -> Bool {
    let rootW: wref<inkWidget> = this.GetRootWidget();
    let canvas: wref<inkCanvas> = this.m_cb2079EcuRoot;
    return this.m_cb2079EcuActive && IsDefined(rootW) && rootW.IsVisible() && IsDefined(canvas) && canvas.IsVisible();
}

@addMethod(ShardNotificationController)
public func Cb2079GetRootOpacity() -> Float {
    let rootW: wref<inkWidget> = this.GetRootWidget();
    let canvas: wref<inkCanvas> = this.m_cb2079EcuRoot;
    if !IsDefined(rootW) || !IsDefined(canvas) {
        return 0.0;
    }
    return MinF(rootW.GetOpacity(), canvas.GetOpacity());
}

@addMethod(ShardNotificationController)
public func Cb2079GetChildCount() -> Int32 {
    let canvas: wref<inkCanvas> = this.m_cb2079EcuRoot;
    return IsDefined(canvas) ? canvas.GetNumChildren() : 0;
}

@addMethod(ShardNotificationController)
public func Cb2079GetActiveTab() -> Int32 {
    return this.m_cb2079EcuTab;
}

@addMethod(ShardNotificationController)
public func Cb2079GetLastToast() -> String {
    return this.m_cb2079EcuToast;
}

@addMethod(ShardNotificationController)
private func Cb2079HideVanillaChildren(rootCompound: ref<inkCompoundWidget>) -> Void {
    if !IsDefined(rootCompound) {
        return;
    }
    let count: Int32 = rootCompound.GetNumChildren();
    let i: Int32 = 0;
    while i < count {
        let child: wref<inkWidget> = rootCompound.GetWidgetByIndex(i);
        if IsDefined(child) && NotEquals(child.GetName(), n"ui2079_ecu_laptop") {
            child.SetVisible(false);
        }
        i += 1;
    }
}

@addMethod(ShardNotificationController)
private func Cb2079CleanupEcuSession() -> Void {
    let player: ref<PlayerPuppet> = this.m_player;
    if !IsDefined(player) {
        player = this.GetPlayerControlledObject() as PlayerPuppet;
    }
    if IsDefined(player) {
        let gi: GameInstance = player.GetGame();
        let uiSystem: ref<UISystem> = GameInstance.GetUISystem(gi);
        if IsDefined(uiSystem) && this.m_cb2079EcuContextPushed {
            uiSystem.PopGameContext(UIGameContext.ModalPopup);
            this.m_cb2079EcuContextPushed = false;
        }
        let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(gi);
        if IsDefined(uiSys) {
            uiSys.UnregisterEcuController(this);
            uiSys.NotifyEcuLaptopClosed();
        }
    }
}

@addMethod(ShardNotificationController)
private func Cb2079AttachEcuSession(player: ref<PlayerPuppet>) -> Void {
    if !this.m_cb2079EcuActive || !IsDefined(player) {
        return;
    }
    this.m_player = player;
    let gi: GameInstance = player.GetGame();
    let uiSystem: ref<UISystem> = GameInstance.GetUISystem(gi);
    if IsDefined(uiSystem) && !this.m_cb2079EcuContextPushed {
        uiSystem.PushGameContext(UIGameContext.ModalPopup);
        this.m_cb2079EcuContextPushed = true;
    }
    let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(gi);
    if IsDefined(uiSys) {
        uiSys.RegisterEcuController(this);
    }
    let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(gi);
    if IsDefined(garageSys) && IsDefined(this.m_data) {
        let veh: ref<VehicleObject> = this.m_data.m_cb2079Vehicle;
        if IsDefined(veh) {
            garageSys.SetEcuTargetVehicle(veh);
        }
    }
    let firstRender: Bool = !IsDefined(this.m_cb2079EcuRoot);
    this.Cb2079RenderEcuConsole();
    if firstRender {
        this.PlaySound(n"ShardPanel", n"OnOpen");
    }
}

@addMethod(ShardNotificationController)
private func Cb2079CloseEcuModal() -> Void {
    this.PlaySound(n"ShardPanel", n"OnClose");
    this.Cb2079CleanupEcuSession();
    if IsDefined(this.m_data) && IsDefined(this.m_data.token) {
        this.m_data.token.TriggerCallback(this.m_data);
    }
}

@addMethod(ShardNotificationController)
private func Cb2079RenderEcuConsole() -> Void {
    let player: ref<PlayerPuppet> = this.m_player;
    if !IsDefined(player) || !IsDefined(this.m_data) {
        return;
    }
    let gi: GameInstance = player.GetGame();
    let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
    let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(gi);
    if !IsDefined(stateSys) || !IsDefined(garageSys) {
        return;
    }

    let rootWidget: wref<inkWidget> = this.GetRootWidget();
    let rootCompound: ref<inkCompoundWidget> = this.GetRootCompoundWidget();
    if !IsDefined(rootCompound) {
        return;
    }
    if IsDefined(rootWidget) {
        rootWidget.SetVisible(true);
        rootWidget.SetOpacity(1.0);
        rootWidget.SetScale(this.Cb2079MakeVec2(1.0, 1.0));
        rootWidget.SetAnchor(inkEAnchor.Fill);
        rootWidget.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
        rootWidget.SetMargin(this.Cb2079MakeMargin(0.0, 0.0, 0.0, 0.0));
        rootWidget.SetTranslation(this.Cb2079MakeVec2(0.0, 0.0));
    }
    rootCompound.SetVisible(true);
    rootCompound.SetOpacity(1.0);
    rootCompound.SetScale(this.Cb2079MakeVec2(1.0, 1.0));
    rootCompound.SetAnchor(inkEAnchor.Fill);
    rootCompound.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
    rootCompound.SetMargin(this.Cb2079MakeMargin(0.0, 0.0, 0.0, 0.0));
    rootCompound.SetTranslation(this.Cb2079MakeVec2(0.0, 0.0));
    this.Cb2079HideVanillaChildren(rootCompound);

    if IsDefined(this.m_cb2079EcuRoot) {
        rootCompound.RemoveChild(this.m_cb2079EcuRoot);
        this.m_cb2079EcuRoot = null;
    }

    let panelW: Float = 1040.0;
    let panelH: Float = 740.0;

    let canvas: ref<inkCanvas> = new inkCanvas();
    canvas.SetName(n"ui2079_ecu_laptop");
    canvas.SetAnchor(inkEAnchor.TopLeft);
    canvas.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
    canvas.SetRenderTransformPivot(this.Cb2079MakeVec2(0.0, 0.0));
    canvas.SetSize(this.Cb2079MakeVec2(panelW, panelH));
    canvas.SetMargin(this.Cb2079MakeMargin(120.0, 220.0, 0.0, 0.0));
    canvas.SetVisible(true);
    canvas.SetOpacity(1.0);
    canvas.SetScale(this.Cb2079MakeVec2(1.45, 1.45));
    canvas.Reparent(rootCompound);
    this.m_cb2079EcuRoot = canvas;

    // Translucent terminal shell (world stays live & unblurred behind right half!)
    let bg: ref<inkRectangle> = new inkRectangle();
    bg.SetAnchor(inkEAnchor.TopLeft);
    bg.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
    bg.SetSize(this.Cb2079MakeVec2(panelW, panelH));
    bg.SetTintColor(this.Cb2079MakeColor(0.04, 0.06, 0.10, 0.90));
    bg.SetInteractive(false);
    bg.Reparent(canvas);

    let topAccent: ref<inkRectangle> = new inkRectangle();
    topAccent.SetAnchor(inkEAnchor.TopLeft);
    topAccent.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
    topAccent.SetSize(this.Cb2079MakeVec2(panelW, 5.0));
    topAccent.SetTintColor(this.Cb2079MakeColor(0.05, 0.90, 1.0, 1.0));
    topAccent.SetInteractive(false);
    topAccent.Reparent(canvas);

    let cyan: HDRColor = this.Cb2079MakeColor(0.05, 0.90, 1.0, 1.0);
    let yellow: HDRColor = this.Cb2079MakeColor(0.98, 0.82, 0.12, 1.0);
    let white: HDRColor = this.Cb2079MakeColor(0.95, 0.96, 0.98, 1.0);
    let panelBg: HDRColor = this.Cb2079MakeColor(0.11, 0.15, 0.22, 0.96);
    let activeBg: HDRColor = this.Cb2079MakeColor(0.16, 0.38, 0.48, 0.98);
    let btnBg: HDRColor = this.Cb2079MakeColor(0.18, 0.23, 0.32, 0.96);
    let dangerBg: HDRColor = this.Cb2079MakeColor(0.42, 0.12, 0.16, 0.96);

    let slot: Int32 = this.m_data.m_cb2079Slot;
    let isRegistered: Bool = slot >= 0 && slot <= 14;
    let carTitle: String = isRegistered ? stateSys.GetSlotDisplayName(slot) : "UNREGISTERED CHASSIS";
    let badge: String = isRegistered
        ? ("SLOT #" + IntToString(slot) + ((slot >= 1 && slot <= 4) ? ("  |  TIER T" + IntToString(stateSys.GetSlotTier(slot))) : "  |  SPECIAL"))
        : "UNREGISTERED CHASSIS  |  LIVE VISUALS & REPAIR ONLY";

    // Header
    this.Cb2079AddText(canvas, "2079 ENGINE-BAY ECU TERMINAL // " + carTitle, 24.0, 18.0, 24, cyan);
    this.Cb2079AddText(canvas, badge, 24.0, 48.0, 17, yellow);
    this.Cb2079AddText(canvas, "EDDIES: " + IntToString(stateSys.GetPlayerMoney()) + " E$", 580.0, 20.0, 22, yellow);

    let driftMode: Bool = stateSys.IsDriftMode();
    let modeLabel: String = driftMode ? "MODE: CARBON DRIFT" : "MODE: APEX GRIP";
    this.Cb2079AddButton(canvas, modeLabel, 580.0, 48.0, 230.0, 34.0, driftMode ? activeBg : btnBg, cyan, 3, 0, 0);
    this.Cb2079AddButton(canvas, "[X] DISCONNECT (ESC)", 822.0, 48.0, 196.0, 34.0, dangerBg, white, 2, 0, 0);

    // Sub-tabs
    this.Cb2079AddButton(canvas, "[0] ECU HANDLING", 24.0, 96.0, 320.0, 38.0, this.m_cb2079EcuTab == 0 ? activeBg : panelBg, white, 1, 0, 0);
    this.Cb2079AddButton(canvas, "[1] MODULAR PARTS", 360.0, 96.0, 320.0, 38.0, this.m_cb2079EcuTab == 1 ? activeBg : panelBg, white, 1, 1, 0);
    this.Cb2079AddButton(canvas, "[2] LIVE VISUALS", 696.0, 96.0, 320.0, 38.0, this.m_cb2079EcuTab == 2 ? activeBg : panelBg, white, 1, 2, 0);

    if this.m_cb2079EcuTab == 0 {
        if !isRegistered {
            this.Cb2079AddText(canvas, "ECU HANDLING MAPS REQUIRE A REGISTERED 2079 GARAGE SLOT (0-14).", 24.0, 168.0, 22, yellow);
            this.Cb2079AddText(canvas, "Switch to [2] LIVE VISUALS to apply live paint, camber, lights, or repair on this chassis.", 24.0, 208.0, 18, white);
        } else {
            let tDrift: Int32 = stateSys.GetSlotHandlingSlider(slot, 0);
            let tNos: Int32 = stateSys.GetSlotHandlingSlider(slot, 1);
            let tAero: Int32 = stateSys.GetSlotHandlingSlider(slot, 2);

            let engLvl: Int32 = stateSys.GetSlotModularPart(slot, 0);
            let trnLvl: Int32 = stateSys.GetSlotModularPart(slot, 1);

            let carryPct: Int32 = Cast<Int32>(((1.0 + Cast<Float>(trnLvl) * 0.15) * (1.0 + Cast<Float>(tDrift) * 0.08)) * 100.0);
            let slipCeil: Int32 = 62 + tDrift * 2;
            let nosPwrPct: Int32 = Cast<Int32>((1.0 + Cast<Float>(tNos) * 0.07) * 100.0);
            let nosBurnTenths: Int32 = Cast<Int32>((20.0 / (1.0 + Cast<Float>(tNos) * 0.08)) + 0.5);
            let aeroPct: Int32 = Cast<Int32>((1.0 + Cast<Float>(tAero) * 0.10) * 100.0);
            let topSpdKmh: Int32 = Cast<Int32>((58.0 + Cast<Float>(engLvl) * 6.0 - Cast<Float>(tAero) * 1.2) * 3.6);

            let driftReadout: String = "CARRY " + IntToString(carryPct) + "%  |  SLIP CEIL " + IntToString(slipCeil) + " DEG";
            let nosReadout: String = "THRUST " + IntToString(nosPwrPct) + "%  |  BURN " + IntToString(nosBurnTenths / 10) + "." + IntToString(nosBurnTenths % 10) + "S";
            let aeroReadout: String = "DOWNFORCE " + IntToString(aeroPct) + "%  |  TOP CAP " + IntToString(topSpdKmh) + " KM/H";

            this.Cb2079AddSliderRow(canvas, "DRIFT BALANCE", "TIGHT / GRIP", "LOOSE / ANGLE", driftReadout, 0, tDrift, 24.0, 160.0);
            this.Cb2079AddSliderRow(canvas, "NITROUS BALANCE", "LONG BURN", "MAX THRUST", nosReadout, 1, tNos, 24.0, 290.0);
            this.Cb2079AddSliderRow(canvas, "AERO DOWNFORCE", "LOW DRAG / TOP", "HIGH DOWNFORCE", aeroReadout, 2, tAero, 24.0, 420.0);

            this.Cb2079AddButton(canvas, "[RESET HANDLING TO STOCK (0 / 0 / 0)]", 24.0, 560.0, 380.0, 40.0, btnBg, yellow, 5, slot, 0);
            this.Cb2079AddText(canvas, "Changes save immediately to this car's ECU map and sync with V's Apartment Browser.", 424.0, 570.0, 16, white);
        }
    } else if this.m_cb2079EcuTab == 1 {
        if !isRegistered {
            this.Cb2079AddText(canvas, "MODULAR PART UPGRADES REQUIRE A REGISTERED 2079 GARAGE SLOT (0-14).", 24.0, 168.0, 22, yellow);
            this.Cb2079AddText(canvas, "Purchase a Core Beater (Slots 1-4) or win a Blacklist Trophy (Slots 5-14) to install upgrades.", 24.0, 208.0, 18, white);
        } else {
            let cat: Int32 = 0;
            while cat < 6 {
                let col: Int32 = cat / 3;
                let row: Int32 = cat % 3;
                let cx: Float = 24.0 + Cast<Float>(col) * 500.0;
                let cy: Float = 156.0 + Cast<Float>(row) * 114.0;
                let lvl: Int32 = stateSys.GetSlotModularPart(slot, cat);
                let cost: Int32 = garageSys.GetModularUpgradeCost(cat, lvl);
                this.Cb2079AddText(canvas, this.Cb2079CategoryName(cat) + "  -  " + this.Cb2079StageLabel(lvl), cx, cy, 20, white);
                let btnTxt: String = lvl >= 3 ? "MAXED [SUPERPRO]" : ("INSTALL NEXT (" + IntToString(cost) + " E$)");
                this.Cb2079AddButton(canvas, btnTxt, cx, cy + 32.0, 460.0, 38.0, lvl >= 3 ? panelBg : btnBg, cyan, 6, slot, cat);
                cat += 1;
            }
            // Live 4 stat bars across bottom
            this.Cb2079AddStatBar(canvas, "TOP SPEED", stateSys.ComputeSlotStatRating(slot, 0), 24.0, 520.0, 225.0, cyan);
            this.Cb2079AddStatBar(canvas, "ACCEL", stateSys.ComputeSlotStatRating(slot, 1), 274.0, 520.0, 225.0, yellow);
            this.Cb2079AddStatBar(canvas, "DRIFT", stateSys.ComputeSlotStatRating(slot, 2), 524.0, 520.0, 225.0, this.Cb2079MakeColor(0.95, 0.25, 0.72, 1.0));
            this.Cb2079AddStatBar(canvas, "ARMOR", stateSys.ComputeSlotStatRating(slot, 3), 774.0, 520.0, 225.0, this.Cb2079MakeColor(0.28, 0.95, 0.45, 1.0));
        }
    } else {
        // Tab 2: LIVE VISUALS (works on BOTH registered slots AND unregistered player cars!)
        let curPaint: Int32 = isRegistered ? stateSys.GetSlotPaint(slot) : this.m_cb2079DirectPaint;
        let curCamber: Int32 = isRegistered ? stateSys.GetSlotCamber(slot) : this.m_cb2079DirectCamber;
        let curKit: Int32 = isRegistered ? stateSys.GetSlotBodykit(slot) : 0;

        this.Cb2079AddText(canvas, "LIVE CRYSTALCOAT PAINT (0=STOCK, 1-8 CURATED)", 24.0, 152.0, 20, yellow);
        let pIdx: Int32 = 0;
        while pIdx <= 8 {
            let px: Float = 24.0 + Cast<Float>(pIdx % 3) * 336.0;
            let py: Float = 186.0 + Cast<Float>(pIdx / 3) * 46.0;
            let pLabel: String = pIdx == 0 ? "PAINT: 0 (STOCK)" : ("PAINT #" + IntToString(pIdx));
            let pBg: HDRColor = curPaint == pIdx ? activeBg : btnBg;
            this.Cb2079AddButton(canvas, pLabel, px, py, 320.0, 38.0, pBg, white, 7, slot, pIdx);
            pIdx += 1;
        }

        this.Cb2079AddText(canvas, "LIVE STANCE, BODYKIT & INDEPENDENT LIGHT CHANNELS", 24.0, 336.0, 20, yellow);
        this.Cb2079AddButton(canvas, "CAMBER: LVL " + IntToString(curCamber) + " [CYCLE]", 24.0, 372.0, 320.0, 38.0, btnBg, white, 8, slot, 0);
        if slot >= 1 && slot <= 4 {
            let curStance: Int32 = stateSys.GetSlotStance(slot);
            this.Cb2079AddButton(canvas, "STANCE: " + garageSys.GetStanceDisplayName(curStance) + " [CYCLE]", 360.0, 372.0, 320.0, 38.0, btnBg, yellow, 13, slot, 0);
        } else {
            this.Cb2079AddText(canvas, "STANCE: BEATERS 1-4 ONLY", 368.0, 380.0, 17, white);
        }
        if isRegistered {
            let kitLbl: String = IsDefined(garageSys) ? garageSys.GetBodykitDisplayName(slot, curKit) : ("#" + IntToString(curKit));
            this.Cb2079AddButton(canvas, "BODYKIT: " + kitLbl + " [CYCLE]", 696.0, 372.0, 320.0, 38.0, btnBg, white, 9, slot, 0);
        } else {
            this.Cb2079AddText(canvas, "BODYKIT: SLOTS 1-4 ONLY", 704.0, 380.0, 17, white);
        }

        let l0: Int32 = isRegistered ? stateSys.GetSlotLightChannel(slot, 0) : this.Cb2079GetDirectLight(0);
        let l1: Int32 = isRegistered ? stateSys.GetSlotLightChannel(slot, 1) : this.Cb2079GetDirectLight(1);
        let l2: Int32 = isRegistered ? stateSys.GetSlotLightChannel(slot, 2) : this.Cb2079GetDirectLight(2);
        let l3: Int32 = isRegistered ? stateSys.GetSlotLightChannel(slot, 3) : this.Cb2079GetDirectLight(3);

        this.Cb2079AddButton(canvas, "HEAD LIGHTS: #" + IntToString(l0), 24.0, 424.0, 488.0, 38.0, btnBg, cyan, 10, slot, 0);
        this.Cb2079AddButton(canvas, "BRAKE LIGHTS: #" + IntToString(l1), 528.0, 424.0, 488.0, 38.0, btnBg, cyan, 10, slot, 1);
        this.Cb2079AddButton(canvas, "INTERIOR LIGHTS: #" + IntToString(l2), 24.0, 476.0, 488.0, 38.0, btnBg, cyan, 10, slot, 2);
        this.Cb2079AddButton(canvas, "UNDERGLOW: #" + IntToString(l3), 528.0, 476.0, 488.0, 38.0, btnBg, cyan, 10, slot, 3);

        this.Cb2079AddButton(canvas, "REPAIR BODYWORK & GLASS (750 E$)", 24.0, 540.0, 488.0, 42.0, activeBg, white, 11, slot, 0);
        this.Cb2079AddButton(canvas, "HEAT-DROP RESPRAY (1000 E$)", 528.0, 540.0, 488.0, 42.0, activeBg, yellow, 12, slot, 0);
    }

    // Footer Toast
    let toast: String = NotEquals(this.m_cb2079EcuToast, "")
        ? this.m_cb2079EcuToast
        : "CONNECTED TO VEHICLE ECU. CHANGES APPLY LIVE TO THIS CHASSIS. PRESS ESC TO DISCONNECT.";
    this.Cb2079AddText(canvas, toast, 24.0, 694.0, 17, yellow);
}

@addMethod(ShardNotificationController)
public func Cb2079ExecuteEcuAction(actionType: Int32, paramA: Int32, paramB: Int32) -> Bool {
    if !this.m_cb2079EcuActive {
        return false;
    }
    let player: ref<PlayerPuppet> = this.m_player;
    if !IsDefined(player) {
        player = this.GetPlayerControlledObject() as PlayerPuppet;
    }
    if !IsDefined(player) || !IsDefined(this.m_data) {
        return false;
    }
    let gi: GameInstance = player.GetGame();
    let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
    let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(gi);
    let driftSys: ref<Edgerunners2079DriftPhysicsSystem> = Edgerunners2079DriftPhysicsSystem.Get(gi);
    let veh: ref<VehicleObject> = this.m_data.m_cb2079Vehicle;
    let slot: Int32 = this.m_data.m_cb2079Slot;
    let isRegistered: Bool = slot >= 0 && slot <= 14;

    switch actionType {
        case 1:
            this.m_cb2079EcuTab = Clamp(paramA, 0, 2);
            break;
        case 2:
            this.Cb2079CloseEcuModal();
            return true;
        case 3:
            if IsDefined(driftSys) {
                let nowDrift: Bool = driftSys.ToggleDriftMode();
                this.m_cb2079EcuToast = nowDrift ? "DRIVE MODE: CARBON DRIFT ENGAGED" : "DRIVE MODE: APEX GRIP ENGAGED";
            }
            break;
        case 4:
            if isRegistered && IsDefined(stateSys) {
                let newVal: Int32 = stateSys.AdjustSlotHandlingSlider(slot, paramA, paramB);
                this.m_cb2079EcuToast = "ECU SLIDER UPDATED TO " + (newVal > 0 ? ("+" + IntToString(newVal)) : IntToString(newVal));
            }
            break;
        case 5:
            if isRegistered && IsDefined(stateSys) {
                stateSys.ResetSlotHandlingSliders(slot);
                this.m_cb2079EcuToast = "ECU HANDLING MAP RESET TO STOCK (0 / 0 / 0)";
            }
            break;
        case 6:
            if isRegistered && IsDefined(garageSys) && garageSys.UpgradeSlotModularPart(slot, paramB) {
                this.m_cb2079EcuToast = "INSTALLED " + this.Cb2079CategoryName(paramB) + " ON SLOT #" + IntToString(slot);
            } else {
                this.m_cb2079EcuToast = "UPGRADE BLOCKED (INSUFFICIENT EDDIES, MAXED, OR SLOT LOST)";
            }
            break;
        case 7:
            if isRegistered && IsDefined(garageSys) {
                garageSys.SetSlotPaintPreset(slot, paramB);
                this.m_cb2079EcuToast = "APPLIED CRYSTALCOAT PAINT #" + IntToString(paramB);
            } else if IsDefined(garageSys) && IsDefined(veh) {
                this.m_cb2079DirectPaint = Clamp(paramB, 0, 8);
                garageSys.ApplyPaintPresetToVehicle(veh, this.m_cb2079DirectPaint);
                this.m_cb2079EcuToast = "LIVE PAINT #" + IntToString(this.m_cb2079DirectPaint) + " APPLIED (UNREGISTERED)";
            }
            break;
        case 8:
            if isRegistered && IsDefined(stateSys) && IsDefined(garageSys) {
                let nextC: Int32 = (stateSys.GetSlotCamber(slot) + 1) % 4;
                garageSys.SetSlotCamberLevel(slot, nextC);
                this.m_cb2079EcuToast = "STANCE CAMBER SET TO LVL " + IntToString(nextC);
            } else if IsDefined(garageSys) && IsDefined(veh) {
                this.m_cb2079DirectCamber = (this.m_cb2079DirectCamber + 1) % 4;
                garageSys.ApplyCamberToVehicle(veh, this.m_cb2079DirectCamber);
                this.m_cb2079EcuToast = "LIVE CAMBER LVL " + IntToString(this.m_cb2079DirectCamber) + " APPLIED";
            }
            break;
        case 9:
            if isRegistered && IsDefined(stateSys) && IsDefined(garageSys) {
                let modCount: Int32 = garageSys.GetBodykitMaxIndex(slot) + 1;
                let nextK: Int32 = (stateSys.GetSlotBodykit(slot) + 1) % modCount;
                garageSys.SetSlotBodykitPreset(slot, nextK);
                this.m_cb2079EcuToast = "BODYKIT: " + garageSys.GetBodykitDisplayName(slot, nextK);
            }
            break;
        case 10:
            if isRegistered && IsDefined(stateSys) && IsDefined(garageSys) {
                let nextL: Int32 = (stateSys.GetSlotLightChannel(slot, paramB) + 1) % 7;
                garageSys.SetSlotLightChannelPreset(slot, paramB, nextL);
                this.m_cb2079EcuToast = "LIGHT CHANNEL #" + IntToString(paramB) + " SET TO PRESET " + IntToString(nextL);
            } else if IsDefined(garageSys) && IsDefined(veh) {
                let nextDirectL: Int32 = (this.Cb2079GetDirectLight(paramB) + 1) % 7;
                this.Cb2079SetDirectLight(paramB, nextDirectL);
                garageSys.ApplyLightChannelToVehicle(veh, paramB, nextDirectL);
                this.m_cb2079EcuToast = "LIVE LIGHT CH #" + IntToString(paramB) + " PRESET " + IntToString(nextDirectL);
            }
            break;
        case 11:
            if isRegistered && IsDefined(garageSys) && garageSys.RepairSlotBodywork(slot) {
                this.m_cb2079EcuToast = "BODYWORK & GLASS REPAIRED (-750 E$)";
            } else if !isRegistered && IsDefined(garageSys) && IsDefined(veh) && garageSys.RepairVehicleDirect(veh) {
                this.m_cb2079EcuToast = "BODYWORK & GLASS REPAIRED (-750 E$)";
            } else {
                this.m_cb2079EcuToast = "REPAIR FAILED (NEED 750 E$)";
            }
            break;
        case 12:
            if isRegistered && IsDefined(garageSys) && garageSys.ExecuteResprayHeatDropForSlot(slot) {
                this.m_cb2079EcuToast = "HEAT-DROP RESPRAY COMPLETE (-1000 E$)";
            } else if !isRegistered && IsDefined(garageSys) && IsDefined(veh) {
                let nextP: Int32 = (this.m_cb2079DirectPaint % 8) + 1;
                if garageSys.ExecuteResprayHeatDropDirect(veh, nextP) {
                    this.m_cb2079DirectPaint = nextP;
                    this.m_cb2079EcuToast = "HEAT-DROP RESPRAY COMPLETE (-1000 E$)";
                } else {
                    this.m_cb2079EcuToast = "RESPRAY BLOCKED (COOLDOWN, NCPD LOS, OR NEED 1000 E$)";
                }
            } else {
                this.m_cb2079EcuToast = "RESPRAY BLOCKED (COOLDOWN, NCPD LOS, OR NEED 1000 E$)";
            }
            break;
        case 13:
            if slot >= 1 && slot <= 4 && IsDefined(stateSys) && IsDefined(garageSys) {
                let nextS: Int32 = (stateSys.GetSlotStance(slot) + 1) % 3;
                if garageSys.SetSlotStancePreset(slot, nextS) {
                    this.m_cb2079EcuToast = "RIDE HEIGHT STANCE: " + garageSys.GetStanceDisplayName(nextS) + " (AUTO-CAMBER PAIRED)";
                } else {
                    this.m_cb2079EcuToast = "STANCE CHANGE BLOCKED (SLOT LOST OR IMPOUNDED)";
                }
            }
            break;
        default:
            return false;
    }

    this.Cb2079RenderEcuConsole();
    return true;
}

@addMethod(ShardNotificationController)
protected cb func OnCb2079EcuButtonRelease(evt: ref<inkPointerEvent>) -> Bool {
    if !this.m_cb2079EcuActive || !IsDefined(evt) || evt.IsHandled() {
        return false;
    }
    if !(evt.IsAction(n"click") || evt.IsAction(n"click_devices") || evt.IsAction(n"tap")) {
        return false;
    }
    let target: wref<inkWidget> = evt.GetTarget();
    if !IsDefined(target) {
        return false;
    }
    let data: ref<Cb2079EcuActionData> = target.GetUserData(n"Edgerunners2079.Cb2079EcuActionData") as Cb2079EcuActionData;
    if !IsDefined(data) {
        return false;
    }
    if this.Cb2079ExecuteEcuAction(data.actionType, data.paramA, data.paramB) {
        evt.Handle();
        return true;
    }
    return false;
}

@wrapMethod(ShardNotificationController)
protected cb func OnInitialize() -> Bool {
    let data: ref<ShardReadPopupData> = this.GetRootWidget().GetUserData(n"ShardReadPopupData") as ShardReadPopupData;
    if IsDefined(data) && data.m_cb2079IsEcuLaptop {
        this.m_data = data;
        this.m_cb2079EcuActive = true;
        this.m_cb2079EcuContextPushed = false;
        this.m_cb2079EcuTab = 0;
        this.m_cb2079EcuToast = "";
        this.RegisterToGlobalInputCallback(n"OnPostOnRelease", this, n"OnRelease");
        let rootW: wref<inkWidget> = this.GetRootWidget();
        if IsDefined(rootW) {
            rootW.SetVisible(true);
            rootW.SetOpacity(1.0);
            rootW.SetScale(this.Cb2079MakeVec2(1.0, 1.0));
        }
        let rootCompound: ref<inkCompoundWidget> = this.GetRootCompoundWidget();
        if IsDefined(rootCompound) {
            rootCompound.SetVisible(true);
            rootCompound.SetOpacity(1.0);
            rootCompound.SetScale(this.Cb2079MakeVec2(1.0, 1.0));
            this.Cb2079HideVanillaChildren(rootCompound);
        }
        let attachedPlayer: ref<PlayerPuppet> = this.GetPlayerControlledObject() as PlayerPuppet;
        if IsDefined(attachedPlayer) {
            this.Cb2079AttachEcuSession(attachedPlayer);
        }
        return true;
    }
    return wrappedMethod();
}

@wrapMethod(ShardNotificationController)
protected cb func OnPlayerAttach(playerPuppet: ref<GameObject>) -> Bool {
    if this.m_cb2079EcuActive {
        let player: ref<PlayerPuppet> = playerPuppet as PlayerPuppet;
        if IsDefined(player) {
            this.Cb2079AttachEcuSession(player);
        }
        return true;
    }
    return wrappedMethod(playerPuppet);
}

@wrapMethod(ShardNotificationController)
protected cb func OnUninitialize() -> Bool {
    if this.m_cb2079EcuActive {
        this.UnregisterFromGlobalInputCallback(n"OnPostOnRelease", this, n"OnRelease");
        this.Cb2079CleanupEcuSession();
        this.m_cb2079EcuActive = false;
        return true;
    }
    return wrappedMethod();
}

@wrapMethod(ShardNotificationController)
protected cb func OnRelease(evt: ref<inkPointerEvent>) -> Bool {
    if this.m_cb2079EcuActive {
        if evt.IsAction(n"OpenPauseMenu") || evt.IsAction(n"cancel") {
            evt.Handle();
            this.Cb2079CloseEcuModal();
            return true;
        }
        return false;
    }
    return wrappedMethod(evt);
}
