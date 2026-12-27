module Edgerunners2079

// Native Engine-Bay ECU Tuning Laptop Modal (Zero Extra Dependencies)
// Hosted on vanilla PopupsManager + ShardNotificationController (unpaused live world view,
// native mouse/gamepad cursor, scoped strictly to the interacted VehicleObject).
// Zero bare GetGameInstance() inside OnInitialize/inkLogicController; resolves GameInstance via playerPuppet.GetGame().

public class Cb2079EcuActionData extends inkUserData {
    // 1=SelectTab, 2=Close, 3=DriveModePreset (paramA: 0=toggle, 1=Drift, 2=Grip), 4=AdjustSlider, 5=ResetSliders,
    // 6=UpgradePart, 7=SetPaint, 8=CycleCamber, 9=CycleBodykit, 10=CycleLightCh,
    // 11=Repair, 12=Respray, 13=CycleStance,
    // 14=OpenPopup (0=close, 1=Paint, 2=Camber, 3=Stance, 4=Bodykit, 5..8=LightCh0..3, 9=Decals, 10=WheelSize, 11=TireSidewall),
    // 15=SetCamber, 16=SetStance, 17=SetBodykit, 18=SetLightCh (paramA=ch, paramB=preset),
    // 19=ToggleStockDecals, 20=SetDecalStyle, 21=SetDecalSize, 22=SetDecalZone,
    // 23=NudgeDecal (paramA=axis 0..3, paramB=delta), 24=ResetDecalPos, 25=SetWheelSize, 26=ResummonPhysics,
    // 27=AdjustWheelOffset (paramA=slot, paramB=delta), 28=ResetWheelOffset (paramA=slot),
    // 29=SetTireSidewall (paramA=slot, paramB=0..3), 30=SetRimStyle (paramA=slot, paramB=0..1)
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

@addField(PopupsManager)
private let m_cb2079EcuSpawnSimTime: Float;

@addMethod(PopupsManager)
private func Cb2079GetSimTimeNow() -> Float {
    let player: ref<GameObject> = this.GetPlayerControlledObject();
    if !IsDefined(player) {
        return 0.0;
    }
    return EngineTime.ToFloat(GameInstance.GetSimTime(player.GetGame()));
}

@addMethod(PopupsManager)
public func Cb2079IsEcuOpenOrPending() -> Bool {
    if !IsDefined(this.m_cb2079EcuToken) {
        return false;
    }
    let playerChk: ref<GameObject> = this.GetPlayerControlledObject();
    if IsDefined(playerChk) {
        let gi: GameInstance = playerChk.GetGame();
        let uiChk: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(gi);
        if IsDefined(uiChk) && uiChk.HasActiveEcuController() {
            return true;
        }
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(gi));
        let elapsed: Float = nowSim - this.m_cb2079EcuSpawnSimTime;
        if elapsed >= 0.0 && elapsed < 2.0 {
            return true;
        }
    }
    return false;
}

@addMethod(PopupsManager)
public func Cb2079ShowEcuLaptop(veh: ref<VehicleObject>, slot: Int32) -> Bool {
    if !IsDefined(veh) || !veh.IsAttached() {
        return false;
    }
    // Idempotent open/pending guard: never cancel a token mid-spawn (<2.0s grace window);
    // only self-heal once >=2.0s elapsed with no live controller mounted.
    if IsDefined(this.m_cb2079EcuToken) {
        if this.Cb2079IsEcuOpenOrPending() {
            return true;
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
    data.title = "";
    data.text = "";
    data.isCrypted = false;
    data.m_cb2079IsEcuLaptop = true;
    data.m_cb2079Vehicle = veh;
    data.m_cb2079Slot = slot;
    let tok: ref<inkGameNotificationToken> = this.ShowGameNotification(data);
    if !IsDefined(tok) {
        return false;
    }
    this.m_cb2079EcuToken = tok;
    this.m_cb2079EcuSpawnSimTime = this.Cb2079GetSimTimeNow();
    this.m_cb2079EcuToken.RegisterListener(this, n"OnCb2079EcuLaptopClosed");
    if IsDefined(this.m_cb2079EcuToken) {
        this.m_isBlockingPopupOpened = true;
    }
    return true;
}

@addMethod(PopupsManager)
public func Cb2079CloseEcuLaptop() -> Void {
    if IsDefined(this.m_cb2079EcuToken) {
        let tok: ref<inkGameNotificationToken> = this.m_cb2079EcuToken;
        this.m_cb2079EcuToken = null;
        this.m_cb2079EcuSpawnSimTime = 0.0;
        this.m_isBlockingPopupOpened = false;
        tok.TriggerCallback(null);
    }
}

@addMethod(PopupsManager)
protected cb func OnCb2079EcuLaptopClosed(data: ref<inkGameNotificationData>) -> Bool {
    this.m_cb2079EcuToken = null;
    this.m_cb2079EcuSpawnSimTime = 0.0;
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
private let m_cb2079AbortedNullData: Bool;

@addField(ShardNotificationController)
private let m_cb2079EcuContextPushed: Bool;

@addField(ShardNotificationController)
private let m_cb2079EcuRoot: wref<inkCanvas>;

@addField(ShardNotificationController)
private let m_cb2079EcuTab: Int32; // 0=ECU Handling, 1=Modular Parts, 2=Live Visuals

@addField(ShardNotificationController)
private let m_cb2079EcuPopup: Int32; // 0=none, 1=Paint, 2=Camber, 3=Stance, 4=Bodykit, 5..8=LightCh 0..3, 9=Decals, 10=WheelSize, 11=TireSidewall

@addField(ShardNotificationController)
private let m_cb2079DirectStockDecalsOff: Bool;

@addField(ShardNotificationController)
private let m_cb2079EcuToast: String;

@addField(ShardNotificationController)
private let m_cb2079DirectPaint: Int32;

@addField(ShardNotificationController)
private let m_cb2079DirectCamber: Int32;

@addField(ShardNotificationController)
private let m_cb2079DirectWheelOffset: Int32;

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
private func Cb2079ColorToHDR(c: Color) -> HDRColor {
    return this.Cb2079MakeColor(
        Cast<Float>(c.Red) / 255.0,
        Cast<Float>(c.Green) / 255.0,
        Cast<Float>(c.Blue) / 255.0,
        1.0
    );
}

@addMethod(ShardNotificationController)
private func Cb2079AddOutline(parent: ref<inkCompoundWidget>, x: Float, y: Float, w: Float, h: Float, thick: Float, color: HDRColor) -> Void {
    let top: ref<inkRectangle> = new inkRectangle();
    top.SetSize(this.Cb2079MakeVec2(w, thick));
    top.SetMargin(this.Cb2079MakeMargin(x, y, 0.0, 0.0));
    top.SetAnchor(inkEAnchor.TopLeft);
    top.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
    top.SetTintColor(color);
    top.SetInteractive(false);
    top.Reparent(parent);

    let bot: ref<inkRectangle> = new inkRectangle();
    bot.SetSize(this.Cb2079MakeVec2(w, thick));
    bot.SetMargin(this.Cb2079MakeMargin(x, y + h - thick, 0.0, 0.0));
    bot.SetAnchor(inkEAnchor.TopLeft);
    bot.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
    bot.SetTintColor(color);
    bot.SetInteractive(false);
    bot.Reparent(parent);

    let left: ref<inkRectangle> = new inkRectangle();
    left.SetSize(this.Cb2079MakeVec2(thick, h));
    left.SetMargin(this.Cb2079MakeMargin(x, y, 0.0, 0.0));
    left.SetAnchor(inkEAnchor.TopLeft);
    left.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
    left.SetTintColor(color);
    left.SetInteractive(false);
    left.Reparent(parent);

    let right: ref<inkRectangle> = new inkRectangle();
    right.SetSize(this.Cb2079MakeVec2(thick, h));
    right.SetMargin(this.Cb2079MakeMargin(x + w - thick, y, 0.0, 0.0));
    right.SetAnchor(inkEAnchor.TopLeft);
    right.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
    right.SetTintColor(color);
    right.SetInteractive(false);
    right.Reparent(parent);
}

@addMethod(ShardNotificationController)
private func Cb2079AddRect(parent: ref<inkCompoundWidget>, x: Float, y: Float, w: Float, h: Float, color: HDRColor) -> ref<inkRectangle> {
    let r: ref<inkRectangle> = new inkRectangle();
    r.SetSize(this.Cb2079MakeVec2(w, h));
    r.SetMargin(this.Cb2079MakeMargin(x, y, 0.0, 0.0));
    r.SetAnchor(inkEAnchor.TopLeft);
    r.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
    r.SetTintColor(color);
    r.SetInteractive(false);
    r.Reparent(parent);
    return r;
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
    this.Cb2079AddText(parent, title + "  [" + signStr + "]", x, y, 19, yellow);
    this.Cb2079AddText(parent, readout, x + 280.0, y + 2.0, 15, cyan);

    this.Cb2079AddButton(parent, "[-]", x, y + 30.0, 56.0, 36.0, btnBg, white, 4, sliderId, -1);

    let trackX: Float = x + 66.0;
    let trackW: Float = 648.0;
    let trackY: Float = y + 40.0;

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

    this.Cb2079AddButton(parent, "[+]", trackX + trackW + 10.0, y + 30.0, 56.0, 36.0, btnBg, white, 4, sliderId, 1);

    this.Cb2079AddText(parent, leftLabel, trackX, y + 70.0, 14, muted);
    this.Cb2079AddText(parent, "STOCK (0)", centerX - 34.0, y + 70.0, 14, muted);
    this.Cb2079AddText(parent, rightLabel, trackX + trackW - 140.0, y + 70.0, 14, muted);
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
public func Cb2079GetOpenPopup() -> Int32 {
    return this.m_cb2079EcuPopup;
}

@addMethod(ShardNotificationController)
public func Cb2079GetPanelWidth() -> Float {
    let canvas: wref<inkCanvas> = this.m_cb2079EcuRoot;
    if !IsDefined(canvas) {
        return 0.0;
    }
    let sz: Vector2 = canvas.GetSize();
    let sc: Vector2 = canvas.GetScale();
    return sz.X * sc.X;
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
private func Cb2079FormatMMSS(totalSec: Int32) -> String {
    let clamped: Int32 = Max(0, totalSec);
    let mins: Int32 = clamped / 60;
    let secs: Int32 = clamped % 60;
    let mStr: String = mins < 10 ? ("0" + IntToString(mins)) : IntToString(mins);
    let sStr: String = secs < 10 ? ("0" + IntToString(secs)) : IntToString(secs);
    return mStr + ":" + sStr;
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

    let panelW: Float = 820.0;
    let panelH: Float = 880.0;

    let canvas: ref<inkCanvas> = new inkCanvas();
    canvas.SetName(n"ui2079_ecu_laptop");
    canvas.SetAnchor(inkEAnchor.TopLeft);
    canvas.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
    canvas.SetRenderTransformPivot(this.Cb2079MakeVec2(0.0, 0.0));
    canvas.SetSize(this.Cb2079MakeVec2(panelW, panelH));
    canvas.SetMargin(this.Cb2079MakeMargin(40.0, 140.0, 0.0, 0.0));
    canvas.SetVisible(true);
    canvas.SetOpacity(1.0);
    canvas.SetScale(this.Cb2079MakeVec2(1.10, 1.10));
    canvas.Reparent(rootCompound);
    this.m_cb2079EcuRoot = canvas;

    // Compact left-edge terminal drawer (leaves >70% of right viewport & live car unobstructed!)
    let bg: ref<inkRectangle> = new inkRectangle();
    bg.SetAnchor(inkEAnchor.TopLeft);
    bg.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
    bg.SetSize(this.Cb2079MakeVec2(panelW, panelH));
    bg.SetTintColor(this.Cb2079MakeColor(0.04, 0.06, 0.10, 0.92));
    bg.SetInteractive(true);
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
    let muted: HDRColor = this.Cb2079MakeColor(0.65, 0.72, 0.80, 1.0);
    let panelBg: HDRColor = this.Cb2079MakeColor(0.11, 0.15, 0.22, 0.96);
    let activeBg: HDRColor = this.Cb2079MakeColor(0.16, 0.38, 0.48, 0.98);
    let btnBg: HDRColor = this.Cb2079MakeColor(0.18, 0.23, 0.32, 0.96);
    let dangerBg: HDRColor = this.Cb2079MakeColor(0.42, 0.12, 0.16, 0.96);

    let slot: Int32 = this.m_data.m_cb2079Slot;
    let isRegistered: Bool = slot >= 0 && slot <= 15;
    let carTitle: String = isRegistered ? stateSys.GetSlotDisplayName(slot) : "UNREGISTERED CHASSIS";
    let badge: String = isRegistered
        ? ("SLOT #" + IntToString(slot) + ((slot >= 1 && slot <= 4) ? ("  |  TIER T" + IntToString(stateSys.GetSlotTier(slot))) : "  |  SPECIAL"))
        : "UNREGISTERED CHASSIS  |  LIVE VISUALS & REPAIR ONLY";

    // Compact Header
    this.Cb2079AddText(canvas, "2079 ECU // " + carTitle, 20.0, 14.0, 21, cyan);
    this.Cb2079AddText(canvas, badge, 20.0, 42.0, 15, yellow);
    this.Cb2079AddText(canvas, IntToString(stateSys.GetPlayerMoney()) + " E$", 536.0, 14.0, 19, yellow);
    this.Cb2079AddButton(canvas, "[X] CLOSE (ESC)", 646.0, 40.0, 154.0, 32.0, dangerBg, white, 2, 0, 0);

    // Compact Sub-tabs (4 tabs fitting cleanly inside 20..800: 4*189 + 3*8 = 780px)
    this.Cb2079AddButton(canvas, "[0] HANDLING", 20.0, 82.0, 189.0, 36.0, this.m_cb2079EcuTab == 0 ? activeBg : panelBg, white, 1, 0, 0);
    this.Cb2079AddButton(canvas, "[1] PARTS", 217.0, 82.0, 189.0, 36.0, this.m_cb2079EcuTab == 1 ? activeBg : panelBg, white, 1, 1, 0);
    this.Cb2079AddButton(canvas, "[2] VISUALS", 414.0, 82.0, 189.0, 36.0, this.m_cb2079EcuTab == 2 ? activeBg : panelBg, white, 1, 2, 0);
    this.Cb2079AddButton(canvas, "[3] RAP SHEET", 611.0, 82.0, 189.0, 36.0, this.m_cb2079EcuTab == 3 ? activeBg : panelBg, this.m_cb2079EcuTab == 3 ? yellow : white, 1, 3, 0);

    if this.m_cb2079EcuTab == 0 {
        let driftMode: Bool = stateSys.IsDriftMode();
        let chaseCamOn: Bool = stateSys.IsChaseCamAutoFollow();
        let chaseLabel: String = chaseCamOn ? "[NFS CHASE CAM: ON]" : "[NFS CHASE CAM: OFF]";
        let requireHoodOn: Bool = stateSys.IsHoodRequiredForEcu();
        let requireHoodLabel: String = requireHoodOn ? "[ECU REQUIRE HOOD: ON]" : "[ECU REQUIRE HOOD: OFF]";
        let meleeOnlyOn: Bool = stateSys.IsMeleeOnlyEnabled();
        let meleeOnlyLabel: String = meleeOnlyOn ? "[MELEE-ONLY WORLD: ON]" : "[MELEE-ONLY WORLD: OFF]";
        this.Cb2079AddText(canvas, "DRIVE MODE PRESETS (AUTO-SETS HANDLING SLIDERS)", 20.0, 134.0, 16, yellow);
        this.Cb2079AddButton(canvas, "CARBON DRIFT  (DRIFT +3 / AERO -1)", 20.0, 162.0, 384.0, 42.0, driftMode ? activeBg : btnBg, driftMode ? cyan : white, 3, 1, 0);
        if driftMode { this.Cb2079AddOutline(canvas, 20.0, 162.0, 384.0, 42.0, 3.0, cyan); }
        this.Cb2079AddButton(canvas, "APEX GRIP  (DRIFT -3 / AERO +2)", 416.0, 162.0, 384.0, 42.0, !driftMode ? activeBg : btnBg, !driftMode ? cyan : white, 3, 2, 0);
        if !driftMode { this.Cb2079AddOutline(canvas, 416.0, 162.0, 384.0, 42.0, 3.0, cyan); }

        if !isRegistered {
            this.Cb2079AddText(canvas, "ECU HANDLING MAPS REQUIRE A REGISTERED 2079 GARAGE SLOT (0-15).", 20.0, 236.0, 19, yellow);
            this.Cb2079AddText(canvas, "Switch to [2] VISUALS for live paint/camber/repair, or [3] RAP SHEET.", 20.0, 272.0, 16, white);
            this.Cb2079AddButton(canvas, chaseLabel, 20.0, 324.0, 384.0, 40.0, chaseCamOn ? activeBg : btnBg, chaseCamOn ? cyan : white, 31, 0, 0);
            if chaseCamOn { this.Cb2079AddOutline(canvas, 20.0, 324.0, 384.0, 40.0, 2.0, cyan); }
            this.Cb2079AddButton(canvas, requireHoodLabel, 416.0, 324.0, 384.0, 40.0, requireHoodOn ? activeBg : btnBg, requireHoodOn ? yellow : white, 32, 0, 0);
            if requireHoodOn { this.Cb2079AddOutline(canvas, 416.0, 324.0, 384.0, 40.0, 2.0, yellow); }
            this.Cb2079AddButton(canvas, meleeOnlyLabel, 20.0, 376.0, 384.0, 40.0, meleeOnlyOn ? activeBg : btnBg, meleeOnlyOn ? yellow : white, 33, 0, 0);
            if meleeOnlyOn { this.Cb2079AddOutline(canvas, 20.0, 376.0, 384.0, 40.0, 2.0, yellow); }
        } else {
            let tDrift: Int32 = stateSys.GetSlotHandlingSlider(slot, 0);
            let tAero: Int32 = stateSys.GetSlotHandlingSlider(slot, 2);

            let engLvl: Int32 = stateSys.GetSlotModularPart(slot, 0);
            let trnLvl: Int32 = stateSys.GetSlotModularPart(slot, 1);

            let carryPct: Int32 = Cast<Int32>(((1.0 + Cast<Float>(trnLvl) * 0.15) * (1.0 + Cast<Float>(tDrift) * 0.08)) * 100.0);
            let slipCeil: Int32 = 62 + tDrift * 2;
            let aeroPct: Int32 = Cast<Int32>((1.0 + Cast<Float>(tAero) * 0.10) * 100.0);
            let topSpdKmh: Int32 = Cast<Int32>((58.0 + Cast<Float>(engLvl) * 6.0 - Cast<Float>(tAero) * 1.2) * 3.6);

            let driftReadout: String = "CARRY " + IntToString(carryPct) + "%  |  SLIP CEIL " + IntToString(slipCeil) + " DEG";
            let aeroReadout: String = "DOWNFORCE " + IntToString(aeroPct) + "%  |  TOP CAP " + IntToString(topSpdKmh) + " KM/H";

            this.Cb2079AddSliderRow(canvas, "DRIFT BALANCE", "TIGHT / GRIP", "LOOSE / ANGLE", driftReadout, 0, tDrift, 20.0, 232.0);
            this.Cb2079AddSliderRow(canvas, "AERO DOWNFORCE", "LOW DRAG / TOP", "HIGH DOWNFORCE", aeroReadout, 2, tAero, 20.0, 366.0);

            this.Cb2079AddText(canvas, "NITROUS: FIXED 10.0s FULL-TANK BURN (STRENGTH SCALES WITH NITROUS & ENGINE PARTS)", 20.0, 496.0, 15, muted);
            this.Cb2079AddButton(canvas, "[RESET HANDLING TO STOCK (0 / 0)]", 20.0, 536.0, 384.0, 40.0, btnBg, yellow, 5, slot, 0);
            this.Cb2079AddButton(canvas, chaseLabel, 416.0, 536.0, 384.0, 40.0, chaseCamOn ? activeBg : btnBg, chaseCamOn ? cyan : white, 31, 0, 0);
            if chaseCamOn { this.Cb2079AddOutline(canvas, 416.0, 536.0, 384.0, 40.0, 2.0, cyan); }
            this.Cb2079AddButton(canvas, requireHoodLabel, 20.0, 588.0, 384.0, 40.0, requireHoodOn ? activeBg : btnBg, requireHoodOn ? yellow : white, 32, 0, 0);
            if requireHoodOn { this.Cb2079AddOutline(canvas, 20.0, 588.0, 384.0, 40.0, 2.0, yellow); }
            this.Cb2079AddButton(canvas, meleeOnlyLabel, 416.0, 588.0, 384.0, 40.0, meleeOnlyOn ? activeBg : btnBg, meleeOnlyOn ? yellow : white, 33, 0, 0);
            if meleeOnlyOn { this.Cb2079AddOutline(canvas, 416.0, 588.0, 384.0, 40.0, 2.0, yellow); }
            this.Cb2079AddText(canvas, "Fine-tune [-] / [+] freely after choosing a Drive Mode preset.", 20.0, 644.0, 15, white);
        }
    } else if this.m_cb2079EcuTab == 1 {
        if !isRegistered {
            this.Cb2079AddText(canvas, "MODULAR PART UPGRADES REQUIRE A REGISTERED 2079 GARAGE SLOT (0-15).", 20.0, 156.0, 19, yellow);
            this.Cb2079AddText(canvas, "Purchase a Core Beater (1-4), win a Trophy (5-14), or unlock Javelina (15).", 20.0, 192.0, 16, white);
        } else {
            let cat: Int32 = 0;
            while cat < 6 {
                let col: Int32 = cat / 3;
                let row: Int32 = cat % 3;
                let cx: Float = 20.0 + Cast<Float>(col) * 396.0;
                let cy: Float = 138.0 + Cast<Float>(row) * 110.0;
                let lvl: Int32 = stateSys.GetSlotModularPart(slot, cat);
                let cost: Int32 = garageSys.GetModularUpgradeCost(cat, lvl);
                this.Cb2079AddText(canvas, this.Cb2079CategoryName(cat) + " - " + this.Cb2079StageLabel(lvl), cx, cy, 17, white);
                let btnTxt: String = lvl >= 3 ? "MAXED [SUPERPRO]" : ("INSTALL (" + IntToString(cost) + " E$)");
                this.Cb2079AddButton(canvas, btnTxt, cx, cy + 28.0, 384.0, 38.0, lvl >= 3 ? panelBg : btnBg, cyan, 6, slot, cat);
                cat += 1;
            }
            // Live 4 stat bars in clean 2x2 grid
            this.Cb2079AddStatBar(canvas, "TOP SPEED", stateSys.ComputeSlotStatRating(slot, 0), 20.0, 496.0, 380.0, cyan);
            this.Cb2079AddStatBar(canvas, "ACCEL", stateSys.ComputeSlotStatRating(slot, 1), 420.0, 496.0, 380.0, yellow);
            this.Cb2079AddStatBar(canvas, "DRIFT", stateSys.ComputeSlotStatRating(slot, 2), 20.0, 554.0, 380.0, this.Cb2079MakeColor(0.95, 0.25, 0.72, 1.0));
            this.Cb2079AddStatBar(canvas, "ARMOR", stateSys.ComputeSlotStatRating(slot, 3), 420.0, 554.0, 380.0, this.Cb2079MakeColor(0.28, 0.95, 0.45, 1.0));
        }
    } else if this.m_cb2079EcuTab == 2 {
        // Tab 2: LIVE VISUALS (clickable popup pickers & RGB swatch grids — zero [CYCLE] buttons!)
        let curPaint: Int32 = isRegistered ? stateSys.GetSlotPaint(slot) : this.m_cb2079DirectPaint;
        let curCamber: Int32 = isRegistered ? stateSys.GetSlotCamber(slot) : this.m_cb2079DirectCamber;
        let curWheelOff: Int32 = isRegistered ? stateSys.GetSlotWheelOffset(slot) : this.m_cb2079DirectWheelOffset;
        let curKit: Int32 = isRegistered ? stateSys.GetSlotBodykit(slot) : 0;
        let curStance: Int32 = (slot >= 1 && slot <= 4) ? stateSys.GetSlotStance(slot) : 0;
        let curWs: Int32 = (slot >= 1 && slot <= 4) ? stateSys.GetSlotWheelSize(slot) : 0;
        let curSw: Int32 = (slot >= 1 && slot <= 4) ? stateSys.GetSlotTireSidewall(slot) : 0;
        let curStockDecals: Bool = isRegistered ? stateSys.GetSlotStockDecalsEnabled(slot) : !this.m_cb2079DirectStockDecalsOff;
        let curDecalStyle: Int32 = (slot >= 1 && slot <= 4) ? stateSys.GetSlotDecalStyle(slot) : 0;
        let curDecalSize: Int32 = (slot >= 1 && slot <= 4) ? stateSys.GetSlotDecalSize(slot) : 0;
        let curDecalZone: Int32 = (slot >= 1 && slot <= 4) ? stateSys.GetSlotDecalZone(slot) : 0;
        let l0: Int32 = isRegistered ? stateSys.GetSlotLightChannel(slot, 0) : this.Cb2079GetDirectLight(0);
        let l1: Int32 = isRegistered ? stateSys.GetSlotLightChannel(slot, 1) : this.Cb2079GetDirectLight(1);
        let l2: Int32 = isRegistered ? stateSys.GetSlotLightChannel(slot, 2) : this.Cb2079GetDirectLight(2);
        let l3: Int32 = isRegistered ? stateSys.GetSlotLightChannel(slot, 3) : this.Cb2079GetDirectLight(3);

        if this.m_cb2079EcuPopup == 0 {
            this.Cb2079AddText(canvas, "BODY, STANCE, DECALS & WHEELS", 20.0, 128.0, 15, yellow);

            // Paint row
            this.Cb2079AddRect(canvas, 20.0, 150.0, 780.0, 36.0, panelBg);
            this.Cb2079AddText(canvas, "PAINT", 32.0, 158.0, 15, yellow);
            this.Cb2079AddRect(canvas, 170.0, 155.0, 34.0, 24.0, this.Cb2079ColorToHDR(garageSys.GetPaintPresetPrimaryColor(curPaint)));
            this.Cb2079AddRect(canvas, 204.0, 155.0, 16.0, 24.0, this.Cb2079ColorToHDR(garageSys.GetPaintPresetSecondaryColor(curPaint)));
            this.Cb2079AddOutline(canvas, 170.0, 155.0, 50.0, 24.0, 2.0, white);
            this.Cb2079AddText(canvas, garageSys.GetPaintPresetName(curPaint), 232.0, 158.0, 15, white);
            this.Cb2079AddButton(canvas, "SELECT >", 650.0, 153.0, 140.0, 30.0, btnBg, cyan, 14, 1, 0);

            // Camber row
            this.Cb2079AddRect(canvas, 20.0, 191.0, 780.0, 36.0, panelBg);
            this.Cb2079AddText(canvas, "CAMBER", 32.0, 199.0, 15, yellow);
            this.Cb2079AddText(canvas, garageSys.GetCamberDisplayName(curCamber), 170.0, 199.0, 15, white);
            this.Cb2079AddButton(canvas, "SELECT >", 650.0, 194.0, 140.0, 30.0, btnBg, cyan, 14, 2, 0);

            // Wheel Offset row (ALL cars: Slots 0..15 incl. Javelina + Unregistered)
            this.Cb2079AddRect(canvas, 20.0, 232.0, 780.0, 36.0, panelBg);
            this.Cb2079AddText(canvas, "WHEEL OFFSET", 32.0, 240.0, 15, yellow);
            this.Cb2079AddText(canvas, garageSys.GetWheelOffsetDisplayName(curWheelOff), 170.0, 240.0, 15, curWheelOff == 0 ? white : cyan);
            this.Cb2079AddButton(canvas, "[-]", 544.0, 235.0, 68.0, 30.0, btnBg, yellow, 27, slot, -1);
            this.Cb2079AddButton(canvas, "[+]", 620.0, 235.0, 68.0, 30.0, btnBg, yellow, 27, slot, 1);
            this.Cb2079AddButton(canvas, "RST", 696.0, 235.0, 94.0, 30.0, activeBg, white, 28, slot, 0);

            // Stance row
            this.Cb2079AddRect(canvas, 20.0, 273.0, 780.0, 36.0, panelBg);
            this.Cb2079AddText(canvas, "STANCE", 32.0, 281.0, 15, yellow);
            if slot >= 1 && slot <= 4 {
                this.Cb2079AddText(canvas, garageSys.GetStanceDisplayName(curStance), 170.0, 281.0, 15, white);
                this.Cb2079AddButton(canvas, "SELECT >", 650.0, 276.0, 140.0, 30.0, btnBg, yellow, 14, 3, 0);
            } else {
                this.Cb2079AddText(canvas, "BEATERS 1-4 ONLY", 170.0, 281.0, 14, muted);
            }

            // Bodykit row
            this.Cb2079AddRect(canvas, 20.0, 314.0, 780.0, 36.0, panelBg);
            this.Cb2079AddText(canvas, "BODYKIT", 32.0, 322.0, 15, yellow);
            if isRegistered {
                this.Cb2079AddText(canvas, garageSys.GetBodykitDisplayName(slot, curKit), 170.0, 322.0, 15, white);
                this.Cb2079AddButton(canvas, "SELECT >", 650.0, 317.0, 140.0, 30.0, btnBg, cyan, 14, 4, 0);
            } else {
                this.Cb2079AddText(canvas, "REGISTERED SLOTS ONLY", 170.0, 322.0, 14, muted);
            }

            // Decals row (Stock toggle on ALL cars + Live custom plate & positioning on Beaters 1-4)
            this.Cb2079AddRect(canvas, 20.0, 355.0, 780.0, 36.0, panelBg);
            this.Cb2079AddText(canvas, "DECALS", 32.0, 363.0, 15, yellow);
            let decalSummary: String = curStockDecals ? "STOCK ON" : "STOCK OFF";
            if slot >= 1 && slot <= 4 {
                decalSummary = decalSummary + " | " + garageSys.GetDecalStyleName(curDecalStyle);
            }
            this.Cb2079AddText(canvas, decalSummary, 170.0, 363.0, 15, white);
            this.Cb2079AddButton(canvas, "SELECT >", 650.0, 358.0, 140.0, 30.0, btnBg, cyan, 14, 9, 0);

            // Wheel Size row (Beaters 1-4)
            this.Cb2079AddRect(canvas, 20.0, 396.0, 780.0, 36.0, panelBg);
            this.Cb2079AddText(canvas, "WHEEL SIZE", 32.0, 404.0, 15, yellow);
            if slot >= 1 && slot <= 4 {
                this.Cb2079AddText(canvas, garageSys.GetWheelSizeDisplayName(curWs), 170.0, 404.0, 15, white);
                this.Cb2079AddButton(canvas, "SELECT >", 650.0, 399.0, 140.0, 30.0, btnBg, yellow, 14, 10, 0);
            } else {
                this.Cb2079AddText(canvas, "BEATERS 1-4 ONLY", 170.0, 404.0, 14, muted);
            }

            // Tire Sidewall row (Beaters 1-4)
            this.Cb2079AddRect(canvas, 20.0, 437.0, 780.0, 36.0, panelBg);
            this.Cb2079AddText(canvas, "TIRE SIDEWALL", 32.0, 445.0, 15, yellow);
            if slot >= 1 && slot <= 4 {
                this.Cb2079AddText(canvas, garageSys.GetTireSidewallDisplayName(curSw), 170.0, 445.0, 15, curSw > 0 ? cyan : white);
                this.Cb2079AddButton(canvas, "SELECT >", 650.0, 440.0, 140.0, 30.0, btnBg, yellow, 14, 11, 0);
            } else {
                this.Cb2079AddText(canvas, "BEATERS 1-4 ONLY", 170.0, 445.0, 14, muted);
            }

            // Independent Light Channels (each with live RGB mini swatch + [SELECT >])
            this.Cb2079AddText(canvas, "INDEPENDENT LIGHT CHANNELS", 20.0, 482.0, 14, yellow);

            let chNames: array<String>;
            ArrayPush(chNames, "HEAD LIGHTS");
            ArrayPush(chNames, "BRAKE LIGHTS");
            ArrayPush(chNames, "INTERIOR");
            ArrayPush(chNames, "UNDERGLOW");
            let chVals: array<Int32>;
            ArrayPush(chVals, l0);
            ArrayPush(chVals, l1);
            ArrayPush(chVals, l2);
            ArrayPush(chVals, l3);

            let ci: Int32 = 0;
            while ci < 4 {
                let ry: Float = 504.0 + Cast<Float>(ci) * 42.0;
                this.Cb2079AddRect(canvas, 20.0, ry, 780.0, 36.0, panelBg);
                this.Cb2079AddText(canvas, chNames[ci], 32.0, ry + 8.0, 14, cyan);
                this.Cb2079AddRect(canvas, 196.0, ry + 6.0, 38.0, 24.0, this.Cb2079ColorToHDR(garageSys.GetLightPresetColor(chVals[ci])));
                this.Cb2079AddOutline(canvas, 196.0, ry + 6.0, 38.0, 24.0, 2.0, white);
                this.Cb2079AddText(canvas, garageSys.GetLightPresetName(chVals[ci]), 248.0, ry + 8.0, 14, white);
                this.Cb2079AddButton(canvas, "SELECT >", 650.0, ry + 3.0, 140.0, 30.0, btnBg, cyan, 14, 5 + ci, 0);
                ci += 1;
            }

            this.Cb2079AddButton(canvas, "REPAIR BODYWORK (750 E$)", 20.0, 682.0, 384.0, 42.0, activeBg, white, 11, slot, 0);
            this.Cb2079AddButton(canvas, "HEAT-DROP RESPRAY (1000 E$)", 416.0, 682.0, 384.0, 42.0, activeBg, yellow, 12, slot, 0);
        } else {
            // Active Picker Popup (clean body swap inside left drawer — zero pass-through clicks!)
            let pTitle: String = "SELECTOR";
            if this.m_cb2079EcuPopup == 1 { pTitle = "CRYSTALCOAT PAINT SWATCHES (LIVE PREVIEW)"; }
            else if this.m_cb2079EcuPopup == 2 { pTitle = "WHEEL CAMBER STANCE"; }
            else if this.m_cb2079EcuPopup == 3 { pTitle = "RIDE HEIGHT STANCE (BEATERS 1-4)"; }
            else if this.m_cb2079EcuPopup == 4 { pTitle = "BODYKIT & WHEELS PRESET"; }
            else if this.m_cb2079EcuPopup == 5 { pTitle = "HEAD LIGHTS RGB SWATCHES"; }
            else if this.m_cb2079EcuPopup == 6 { pTitle = "BRAKE LIGHTS RGB SWATCHES"; }
            else if this.m_cb2079EcuPopup == 7 { pTitle = "INTERIOR LIGHTS RGB SWATCHES"; }
            else if this.m_cb2079EcuPopup == 8 { pTitle = "UNDERGLOW NEON RGB SWATCHES"; }
            else if this.m_cb2079EcuPopup == 9 { pTitle = "DECALS & LIVE CUSTOM POSITIONING"; }
            else if this.m_cb2079EcuPopup == 10 { pTitle = "WHEEL SIZE & TIRE PHYSICS (BEATERS 1-4)"; }
            else if this.m_cb2079EcuPopup == 11 { pTitle = "TIRE SIDEWALL & OFF-ROAD KNOBBIES (BEATERS 1-4)"; }

            this.Cb2079AddText(canvas, pTitle, 20.0, 136.0, 18, yellow);
            this.Cb2079AddButton(canvas, "[< BACK / DONE]", 620.0, 130.0, 180.0, 36.0, activeBg, white, 14, 0, 0);

            if this.m_cb2079EcuPopup == 1 {
                // 3x3 Dual-Tone RGB Paint Swatch Grid (0..8)
                let pIdx: Int32 = 0;
                while pIdx <= 8 {
                    let col: Int32 = pIdx % 3;
                    let row: Int32 = pIdx / 3;
                    let sx: Float = 20.0 + Cast<Float>(col) * 266.0;
                    let sy: Float = 184.0 + Cast<Float>(row) * 144.0;
                    let cardBg: HDRColor = curPaint == pIdx ? activeBg : panelBg;
                    this.Cb2079AddButton(canvas, "", sx, sy, 248.0, 128.0, cardBg, white, 7, slot, pIdx);
                    this.Cb2079AddRect(canvas, sx + 10.0, sy + 10.0, 162.0, 68.0, this.Cb2079ColorToHDR(garageSys.GetPaintPresetPrimaryColor(pIdx)));
                    this.Cb2079AddRect(canvas, sx + 172.0, sy + 10.0, 66.0, 68.0, this.Cb2079ColorToHDR(garageSys.GetPaintPresetSecondaryColor(pIdx)));
                    this.Cb2079AddOutline(canvas, sx + 10.0, sy + 10.0, 228.0, 68.0, 2.0, white);
                    this.Cb2079AddText(canvas, garageSys.GetPaintPresetName(pIdx), sx + 10.0, sy + 90.0, 15, curPaint == pIdx ? cyan : white);
                    if curPaint == pIdx {
                        this.Cb2079AddOutline(canvas, sx, sy, 248.0, 128.0, 3.0, cyan);
                    }
                    pIdx += 1;
                }
            } else if this.m_cb2079EcuPopup == 2 {
                let cLvl: Int32 = 0;
                while cLvl <= 3 {
                    let cy: Float = 188.0 + Cast<Float>(cLvl) * 66.0;
                    let isSel: Bool = curCamber == cLvl;
                    this.Cb2079AddButton(canvas, garageSys.GetCamberDisplayName(cLvl), 20.0, cy, 780.0, 54.0, isSel ? activeBg : btnBg, isSel ? cyan : white, 15, slot, cLvl);
                    if isSel { this.Cb2079AddOutline(canvas, 20.0, cy, 780.0, 54.0, 3.0, cyan); }
                    cLvl += 1;
                }
            } else if this.m_cb2079EcuPopup == 3 {
                let st: Int32 = 0;
                while st <= 2 {
                    let sy: Float = 188.0 + Cast<Float>(st) * 66.0;
                    let isSel: Bool = curStance == st;
                    this.Cb2079AddButton(canvas, garageSys.GetStanceDisplayName(st), 20.0, sy, 780.0, 54.0, isSel ? activeBg : btnBg, isSel ? yellow : white, 16, slot, st);
                    if isSel { this.Cb2079AddOutline(canvas, 20.0, sy, 780.0, 54.0, 3.0, yellow); }
                    st += 1;
                }
            } else if this.m_cb2079EcuPopup == 4 {
                let maxKit: Int32 = garageSys.GetBodykitMaxIndex(slot);
                let k: Int32 = 0;
                while k <= maxKit {
                    let ky: Float = 184.0 + Cast<Float>(k) * 58.0;
                    let isSel: Bool = curKit == k;
                    this.Cb2079AddButton(canvas, "[" + IntToString(k) + "] " + garageSys.GetBodykitDisplayName(slot, k), 20.0, ky, 780.0, 48.0, isSel ? activeBg : btnBg, isSel ? cyan : white, 17, slot, k);
                    if isSel { this.Cb2079AddOutline(canvas, 20.0, ky, 780.0, 48.0, 3.0, cyan); }
                    k += 1;
                }
            } else if this.m_cb2079EcuPopup >= 5 && this.m_cb2079EcuPopup <= 8 {
                let chId: Int32 = this.m_cb2079EcuPopup - 5;
                let curChVal: Int32 = isRegistered ? stateSys.GetSlotLightChannel(slot, chId) : this.Cb2079GetDirectLight(chId);
                let lp: Int32 = 0;
                while lp <= 6 {
                    let col: Int32 = lp % 3;
                    let row: Int32 = lp / 3;
                    let sx: Float = 20.0 + Cast<Float>(col) * 266.0;
                    let sy: Float = 184.0 + Cast<Float>(row) * 136.0;
                    let isSel: Bool = curChVal == lp;
                    this.Cb2079AddButton(canvas, "", sx, sy, 248.0, 120.0, isSel ? activeBg : panelBg, white, 18, chId, lp);
                    this.Cb2079AddRect(canvas, sx + 10.0, sy + 10.0, 228.0, 62.0, this.Cb2079ColorToHDR(garageSys.GetLightPresetColor(lp)));
                    this.Cb2079AddOutline(canvas, sx + 10.0, sy + 10.0, 228.0, 62.0, 2.0, white);
                    this.Cb2079AddText(canvas, garageSys.GetLightPresetName(lp), sx + 10.0, sy + 84.0, 15, isSel ? cyan : white);
                    if isSel {
                        this.Cb2079AddOutline(canvas, sx, sy, 248.0, 120.0, 3.0, cyan);
                    }
                    lp += 1;
                }
            } else if this.m_cb2079EcuPopup == 9 {
                // Popup 9: DECALS (Stock Decals ON/OFF for ALL cars + Custom Plates & Live Position for Beaters 1-4)
                this.Cb2079AddRect(canvas, 20.0, 180.0, 780.0, 46.0, panelBg);
                this.Cb2079AddText(canvas, "FACTORY STOCK DECALS (ALL CARS)", 32.0, 192.0, 16, yellow);
                let sdLabel: String = curStockDecals ? "STOCK DECALS: ON" : "STOCK DECALS: OFF";
                this.Cb2079AddButton(canvas, sdLabel, 540.0, 185.0, 248.0, 36.0, curStockDecals ? activeBg : btnBg, curStockDecals ? cyan : white, 19, slot, curStockDecals ? 0 : 1);

                if slot >= 1 && slot <= 4 {
                    // Style selector (0..4)
                    this.Cb2079AddText(canvas, "CUSTOM RELIEF DECAL STYLE (LIVE 3D PREVIEW)", 20.0, 238.0, 15, yellow);
                    let stLabels: array<String>;
                    ArrayPush(stLabels, "NONE");
                    ArrayPush(stLabels, "STRIPES");
                    ArrayPush(stLabels, "NUM 79");
                    ArrayPush(stLabels, "CYBER");
                    ArrayPush(stLabels, "SLASH");
                    let si: Int32 = 0;
                    while si <= 4 {
                        let bx: Float = 20.0 + Cast<Float>(si) * 158.0;
                        let isSel: Bool = curDecalStyle == si;
                        this.Cb2079AddButton(canvas, stLabels[si], bx, 262.0, 148.0, 38.0, isSel ? activeBg : btnBg, isSel ? cyan : white, 20, slot, si);
                        if isSel { this.Cb2079AddOutline(canvas, bx, 262.0, 148.0, 38.0, 2.0, cyan); }
                        si += 1;
                    }

                    // Size selector (SM=1, MD=0, LG=2)
                    this.Cb2079AddText(canvas, "DECAL SIZE", 20.0, 312.0, 15, yellow);
                    let szBtns: array<Int32>;
                    ArrayPush(szBtns, 1);
                    ArrayPush(szBtns, 0);
                    ArrayPush(szBtns, 2);
                    let szi: Int32 = 0;
                    while szi < 3 {
                        let sv: Int32 = szBtns[szi];
                        let bx2: Float = 20.0 + Cast<Float>(szi) * 264.0;
                        let isSel2: Bool = curDecalSize == sv;
                        this.Cb2079AddButton(canvas, garageSys.GetDecalSizeName(sv), bx2, 336.0, 250.0, 38.0, isSel2 ? activeBg : btnBg, isSel2 ? cyan : white, 21, slot, sv);
                        if isSel2 { this.Cb2079AddOutline(canvas, bx2, 336.0, 250.0, 38.0, 2.0, cyan); }
                        szi += 1;
                    }

                    // Zone selector (0=HOOD, 1=ROOF, 2=L-DOOR, 3=R-DOOR)
                    this.Cb2079AddText(canvas, "PANEL ZONE", 20.0, 386.0, 15, yellow);
                    let zi: Int32 = 0;
                    while zi <= 3 {
                        let bx3: Float = 20.0 + Cast<Float>(zi) * 198.0;
                        let isSel3: Bool = curDecalZone == zi;
                        this.Cb2079AddButton(canvas, garageSys.GetDecalZoneName(zi), bx3, 410.0, 186.0, 38.0, isSel3 ? activeBg : btnBg, isSel3 ? yellow : white, 22, slot, zi);
                        if isSel3 { this.Cb2079AddOutline(canvas, bx3, 410.0, 186.0, 38.0, 2.0, yellow); }
                        zi += 1;
                    }

                    // Live Custom Positioning & Rotation Nudge Pad
                    let dU: Int32 = stateSys.GetSlotDecalU(slot);
                    let dV: Int32 = stateSys.GetSlotDecalV(slot);
                    let dN: Int32 = stateSys.GetSlotDecalN(slot);
                    let dR: Int32 = stateSys.GetSlotDecalRot(slot);
                    this.Cb2079AddText(canvas, "LIVE POSITION & ROTATION (CLAMPED TO PANEL)", 20.0, 462.0, 15, yellow);

                    // U Slide
                    this.Cb2079AddRect(canvas, 20.0, 488.0, 780.0, 40.0, panelBg);
                    this.Cb2079AddText(canvas, "U SLIDE (LATERAL): " + IntToString(dU * 4) + " cm", 32.0, 498.0, 15, white);
                    this.Cb2079AddButton(canvas, "[-]", 580.0, 491.0, 96.0, 34.0, btnBg, cyan, 23, 0, -1);
                    this.Cb2079AddButton(canvas, "[+]", 690.0, 491.0, 96.0, 34.0, btnBg, cyan, 23, 0, 1);

                    // V Slide
                    this.Cb2079AddRect(canvas, 20.0, 534.0, 780.0, 40.0, panelBg);
                    this.Cb2079AddText(canvas, "V SLIDE (FORE/AFT): " + IntToString(dV * 4) + " cm", 32.0, 544.0, 15, white);
                    this.Cb2079AddButton(canvas, "[-]", 580.0, 537.0, 96.0, 34.0, btnBg, cyan, 23, 1, -1);
                    this.Cb2079AddButton(canvas, "[+]", 690.0, 537.0, 96.0, 34.0, btnBg, cyan, 23, 1, 1);

                    // N Lift
                    this.Cb2079AddRect(canvas, 20.0, 580.0, 780.0, 40.0, panelBg);
                    this.Cb2079AddText(canvas, "N LIFT (FLUSHNESS): " + IntToString(dN * 2) + " mm", 32.0, 590.0, 15, white);
                    this.Cb2079AddButton(canvas, "[-]", 580.0, 583.0, 96.0, 34.0, btnBg, cyan, 23, 2, -1);
                    this.Cb2079AddButton(canvas, "[+]", 690.0, 583.0, 96.0, 34.0, btnBg, cyan, 23, 2, 1);

                    // Rotation
                    this.Cb2079AddRect(canvas, 20.0, 626.0, 780.0, 40.0, panelBg);
                    this.Cb2079AddText(canvas, "ROTATION: " + IntToString(dR * 15) + " DEG", 32.0, 636.0, 15, white);
                    this.Cb2079AddButton(canvas, "[-15]", 580.0, 629.0, 96.0, 34.0, btnBg, yellow, 23, 3, -1);
                    this.Cb2079AddButton(canvas, "[+15]", 690.0, 629.0, 96.0, 34.0, btnBg, yellow, 23, 3, 1);

                    this.Cb2079AddButton(canvas, "RESET DECAL POSITION", 20.0, 680.0, 360.0, 40.0, activeBg, yellow, 24, slot, 0);
                } else {
                    this.Cb2079AddText(canvas, "CUSTOM 3D DECAL PLATES & POSITIONING ARE AVAILABLE ON BEATERS 1-4.", 20.0, 250.0, 16, muted);
                }
            } else if this.m_cb2079EcuPopup == 10 {
                // Popup 10: WHEEL SIZE (SMALL / STOCK / LARGE + SMALL RIM STYLE + RE-SUMMON WITH PHYSICS)
                let curRs10: Int32 = stateSys.GetSlotRimStyle(slot);
                let wsOrder: array<Int32>;
                ArrayPush(wsOrder, 1);
                ArrayPush(wsOrder, 0);
                ArrayPush(wsOrder, 2);
                let wi: Int32 = 0;
                while wi < 3 {
                    let wv: Int32 = wsOrder[wi];
                    let wy: Float = 192.0 + Cast<Float>(wi) * 70.0;
                    let isSelW: Bool = curWs == wv;
                    this.Cb2079AddButton(canvas, garageSys.GetWheelSizeDisplayName(wv), 20.0, wy, 780.0, 56.0, isSelW ? activeBg : btnBg, isSelW ? yellow : white, 25, slot, wv);
                    if isSelW { this.Cb2079AddOutline(canvas, 20.0, wy, 780.0, 56.0, 3.0, yellow); }
                    wi += 1;
                }
                this.Cb2079AddText(canvas, "SMALL RIM STYLE (FOR SMALL 0.88x & ROCK-CRAWLER KNOBBIES):", 20.0, 412.0, 15, cyan);
                let isKit10: Bool = curRs10 == 0;
                let isStl10: Bool = curRs10 == 1;
                this.Cb2079AddButton(canvas, "[KIT RIM]", 20.0, 440.0, 380.0, 48.0, isKit10 ? activeBg : btnBg, isKit10 ? yellow : white, 30, slot, 0);
                if isKit10 { this.Cb2079AddOutline(canvas, 20.0, 440.0, 380.0, 48.0, 3.0, yellow); }
                this.Cb2079AddButton(canvas, "[STEELIE (HOLES)]", 420.0, 440.0, 380.0, 48.0, isStl10 ? activeBg : btnBg, isStl10 ? yellow : white, 30, slot, 1);
                if isStl10 { this.Cb2079AddOutline(canvas, 420.0, 440.0, 380.0, 48.0, 3.0, yellow); }
                this.Cb2079AddText(canvas, "VISUALS UPDATE LIVE. RE-SUMMON TO APPLY MATCHING TIRE RADIUS PHYSICS.", 20.0, 504.0, 15, muted);
                this.Cb2079AddButton(canvas, "RE-SUMMON WITH PHYSICS", 20.0, 536.0, 420.0, 46.0, activeBg, cyan, 26, slot, 0);
            } else if this.m_cb2079EcuPopup == 11 {
                // Popup 11: TIRE SIDEWALL (NORMAL / ULTRA THIN / THICK / ROCK-CRAWLER KNOBBIES + SMALL RIM STYLE)
                let curRs11: Int32 = stateSys.GetSlotRimStyle(slot);
                let swi: Int32 = 0;
                while swi < 4 {
                    let sy: Float = 192.0 + Cast<Float>(swi) * 68.0;
                    let isSelSw: Bool = curSw == swi;
                    this.Cb2079AddButton(canvas, garageSys.GetTireSidewallDisplayName(swi), 20.0, sy, 780.0, 54.0, isSelSw ? activeBg : btnBg, isSelSw ? yellow : white, 29, slot, swi);
                    if isSelSw { this.Cb2079AddOutline(canvas, 20.0, sy, 780.0, 54.0, 3.0, yellow); }
                    swi += 1;
                }
                this.Cb2079AddText(canvas, "SMALL RIM STYLE (ROCK-CRAWLER KNOBBIES & SMALL STREET):", 20.0, 474.0, 15, cyan);
                let isKit11: Bool = curRs11 == 0;
                let isStl11: Bool = curRs11 == 1;
                this.Cb2079AddButton(canvas, "[KIT RIM]", 20.0, 502.0, 380.0, 48.0, isKit11 ? activeBg : btnBg, isKit11 ? yellow : white, 30, slot, 0);
                if isKit11 { this.Cb2079AddOutline(canvas, 20.0, 502.0, 380.0, 48.0, 3.0, yellow); }
                this.Cb2079AddButton(canvas, "[STEELIE (HOLES)]", 420.0, 502.0, 380.0, 48.0, isStl11 ? activeBg : btnBg, isStl11 ? yellow : white, 30, slot, 1);
                if isStl11 { this.Cb2079AddOutline(canvas, 420.0, 502.0, 380.0, 48.0, 3.0, yellow); }
                this.Cb2079AddText(canvas, "KNOBBIES: SMALL RIM + HIGH CRAWLER LIFT + REDUCED ASPHALT GRIP + 100% SPIKE-STRIP IMMUNITY.", 20.0, 566.0, 14, muted);
                this.Cb2079AddButton(canvas, "RE-SUMMON WITH PHYSICS", 20.0, 598.0, 420.0, 46.0, activeBg, cyan, 26, slot, 0);
            }
        }
    } else {
        // Tab 3: NCPD RAP SHEET (works cleanly on BOTH registered and unregistered cars)
        let pursuitSys: ref<Edgerunners2079PursuitSystem> = Edgerunners2079PursuitSystem.Get(gi);
        let liveChase: Bool = IsDefined(pursuitSys) && pursuitSys.IsPursuitActive();
        let cardBg: HDRColor = this.Cb2079MakeColor(0.08, 0.11, 0.17, 0.96);
        let rowBg: HDRColor = this.Cb2079MakeColor(0.09, 0.13, 0.19, 0.96);
        let dimRow: HDRColor = this.Cb2079MakeColor(0.42, 0.48, 0.56, 1.0);
        let crimson: HDRColor = this.Cb2079MakeColor(0.95, 0.22, 0.28, 1.0);
        let green: HDRColor = this.Cb2079MakeColor(0.24, 0.92, 0.56, 1.0);
        let amber: HDRColor = this.Cb2079MakeColor(1.0, 0.62, 0.14, 1.0);

        let wTier: Int32 = stateSys.GetWarrantStandingTier();
        let wTitle: String = stateSys.GetWarrantStandingTitle();
        let wColor: HDRColor = green;
        if wTier == 1 { wColor = yellow; }
        else if wTier == 2 { wColor = amber; }
        else if wTier == 3 { wColor = this.Cb2079MakeColor(0.98, 0.28, 0.58, 1.0); }
        else if wTier >= 4 { wColor = crimson; }

        // Header or Live Pursuit Alert banner
        if liveChase {
            this.Cb2079AddRect(canvas, 20.0, 128.0, 780.0, 40.0, this.Cb2079MakeColor(0.32, 0.08, 0.12, 0.96));
            this.Cb2079AddOutline(canvas, 20.0, 128.0, 780.0, 40.0, 2.0, crimson);
            this.Cb2079AddText(canvas, "! ACTIVE PURSUIT  |  COST $" + IntToString(pursuitSys.GetCostToState()) + "  |  BOUNTY $" + IntToString(pursuitSys.GetBounty()), 34.0, 138.0, 17, white);
        } else {
            this.Cb2079AddRect(canvas, 20.0, 128.0, 780.0, 40.0, cardBg);
            this.Cb2079AddRect(canvas, 20.0, 128.0, 780.0, 3.0, wColor);
            this.Cb2079AddText(canvas, "NCPD RAP SHEET  //  WARRANT STANDING:", 32.0, 138.0, 17, cyan);
            this.Cb2079AddRect(canvas, 514.0, 134.0, 274.0, 28.0, this.Cb2079MakeColor(0.13, 0.15, 0.22, 1.0));
            this.Cb2079AddOutline(canvas, 514.0, 134.0, 274.0, 28.0, 2.0, wColor);
            this.Cb2079AddText(canvas, wTitle, 526.0, 139.0, 15, wColor);
        }

        // Compact 2x3 KPI cards (3 * 254 + 2 * 9 = 780px)
        let kTot: Int32 = stateSys.GetDbPursuitsTotal();
        let kEsc: Int32 = stateSys.GetDbPursuitsEscaped();
        let kBst: Int32 = stateSys.GetDbPursuitsBusted();
        let kCost: Int32 = stateSys.GetDbTotalCost();
        let kBnt: Int32 = stateSys.GetDbTotalBounty();
        let kMph: Int32 = stateSys.GetDbTopSpeedMph();
        let kLong: Int32 = stateSys.GetDbLongestSec();
        let kHeat: Int32 = stateSys.GetDbPeakHeat();
        let kRb: Int32 = stateSys.GetViolationCount(8);
        let kSpEvd: Int32 = stateSys.GetDbSpikesEvaded();
        let kSpDef: Int32 = stateSys.GetDbSpikesDeflected();
        let kSpHit: Int32 = stateSys.GetDbSpikesHit();

        // Row 0 (y=176)
        this.Cb2079AddRect(canvas, 20.0, 176.0, 254.0, 48.0, cardBg);
        this.Cb2079AddText(canvas, "PURSUITS (TOT / ESC / BUST)", 30.0, 182.0, 12, muted);
        this.Cb2079AddText(canvas, IntToString(kTot) + "  |  " + IntToString(kEsc) + "E / " + IntToString(kBst) + "B", 30.0, 199.0, 17, white);

        this.Cb2079AddRect(canvas, 283.0, 176.0, 254.0, 48.0, cardBg);
        this.Cb2079AddText(canvas, "LIFETIME COST TO STATE", 293.0, 182.0, 12, muted);
        this.Cb2079AddText(canvas, "$" + IntToString(kCost), 293.0, 199.0, 17, yellow);

        this.Cb2079AddRect(canvas, 546.0, 176.0, 254.0, 48.0, cardBg);
        this.Cb2079AddText(canvas, "LIFETIME BOUNTY", 556.0, 182.0, 12, muted);
        this.Cb2079AddText(canvas, "$" + IntToString(kBnt), 556.0, 199.0, 17, cyan);

        // Row 1 (y=232)
        this.Cb2079AddRect(canvas, 20.0, 232.0, 254.0, 48.0, cardBg);
        this.Cb2079AddText(canvas, "TOP SPEED / LONGEST", 30.0, 238.0, 12, muted);
        this.Cb2079AddText(canvas, IntToString(kMph) + " MPH  |  " + this.Cb2079FormatMMSS(kLong), 30.0, 255.0, 16, cyan);

        this.Cb2079AddRect(canvas, 283.0, 232.0, 254.0, 48.0, cardBg);
        this.Cb2079AddText(canvas, "PEAK HEAT / ROADBLOCKS", 293.0, 238.0, 12, muted);
        this.Cb2079AddText(canvas, "HEAT x" + IntToString(kHeat) + "  |  RB " + IntToString(kRb), 293.0, 255.0, 16, yellow);

        this.Cb2079AddRect(canvas, 546.0, 232.0, 254.0, 48.0, cardBg);
        this.Cb2079AddText(canvas, "SPIKES (EVD / DFL / HIT)", 556.0, 238.0, 12, muted);
        this.Cb2079AddText(canvas, IntToString(kSpEvd) + " / " + IntToString(kSpDef) + " / " + IntToString(kSpHit), 556.0, 255.0, 16, amber);

        // Compact 2-col x 5-row Violations Breakdown (all 10 categories)
        this.Cb2079AddText(canvas, "TRAFFIC VIOLATIONS (ALL 10 NCPD CATEGORIES)", 20.0, 290.0, 14, yellow);
        let vc: Int32 = 0;
        while vc < 10 {
            let vCol: Int32 = vc / 5;
            let vRow: Int32 = vc % 5;
            let vx: Float = 20.0 + Cast<Float>(vCol) * 395.0;
            let vy: Float = 312.0 + Cast<Float>(vRow) * 36.0;
            let vCnt: Int32 = stateSys.GetViolationCount(vc);
            let vFine: Int32 = stateSys.GetViolationTotalFine(vc);
            let hasAny: Bool = vCnt > 0 || (vc == 9 && (kSpDef > 0 || kSpHit > 0));

            this.Cb2079AddRect(canvas, vx, vy, 385.0, 32.0, rowBg);
            this.Cb2079AddRect(canvas, vx, vy, 3.0, 32.0, hasAny ? cyan : panelBg);
            let vLabel: String = vc == 9 ? "SPIKE STRIPS (E/D/H)" : stateSys.GetViolationLabel(vc);
            let vCntStr: String = vc == 9
                ? (IntToString(kSpEvd) + "/" + IntToString(kSpDef) + "/" + IntToString(kSpHit))
                : ("x" + IntToString(vCnt));
            this.Cb2079AddText(canvas, vLabel, vx + 10.0, vy + 7.0, 14, hasAny ? white : dimRow);
            this.Cb2079AddText(canvas, vCntStr, vx + 210.0, vy + 7.0, 14, hasAny ? cyan : dimRow);
            this.Cb2079AddText(canvas, "$" + IntToString(vFine), vx + 292.0, vy + 7.0, 14, hasAny ? yellow : dimRow);
            vc += 1;
        }

        // Compact 5-Case Recent Pursuit Log (newest first)
        this.Cb2079AddText(canvas, "RECENT PURSUIT CASES (NEWEST FIRST)", 20.0, 504.0, 14, yellow);
        this.Cb2079AddRect(canvas, 20.0, 526.0, 780.0, 24.0, panelBg);
        this.Cb2079AddText(canvas, "CASE", 28.0, 530.0, 12, muted);
        this.Cb2079AddText(canvas, "STATUS", 92.0, 530.0, 12, muted);
        this.Cb2079AddText(canvas, "HEAT", 184.0, 530.0, 12, muted);
        this.Cb2079AddText(canvas, "TIME", 240.0, 530.0, 12, muted);
        this.Cb2079AddText(canvas, "COST", 310.0, 530.0, 12, muted);
        this.Cb2079AddText(canvas, "BOUNTY", 406.0, 530.0, 12, muted);
        this.Cb2079AddText(canvas, "INFR", 510.0, 530.0, 12, muted);
        this.Cb2079AddText(canvas, "VEHICLE", 574.0, 530.0, 12, muted);

        let cr: Int32 = 0;
        while cr < 5 {
            let cy: Float = 556.0 + Cast<Float>(cr) * 44.0;
            let cMeta: Int32 = stateSys.GetPursuitCaseMeta(cr);
            let cOut: Int32 = Edgerunners2079StateSystem.UnpackCaseOutcome(cMeta);
            this.Cb2079AddRect(canvas, 20.0, cy, 780.0, 38.0, rowBg);
            if cOut > 0 {
                let cSeq: Int32 = Edgerunners2079StateSystem.UnpackCaseSeq(cMeta);
                let cHeat: Int32 = Edgerunners2079StateSystem.UnpackCaseHeat(cMeta);
                let cSlot: Int32 = Edgerunners2079StateSystem.UnpackCaseVehSlot(cMeta);
                let cDur: Int32 = stateSys.GetPursuitCaseDur(cr);
                let cCost: Int32 = stateSys.GetPursuitCaseCost(cr);
                let cBnt: Int32 = stateSys.GetPursuitCaseBounty(cr);
                let cInf: Int32 = stateSys.GetPursuitCaseInf(cr);
                let isEsc: Bool = cOut == 1;
                this.Cb2079AddRect(canvas, 20.0, cy, 3.0, 38.0, isEsc ? green : crimson);
                this.Cb2079AddText(canvas, "#" + IntToString(cSeq), 28.0, cy + 10.0, 14, white);
                this.Cb2079AddText(canvas, isEsc ? "ESCAPED" : "BUSTED", 92.0, cy + 10.0, 14, isEsc ? green : crimson);
                this.Cb2079AddText(canvas, "x" + IntToString(cHeat), 184.0, cy + 10.0, 14, yellow);
                this.Cb2079AddText(canvas, this.Cb2079FormatMMSS(cDur), 240.0, cy + 10.0, 14, white);
                this.Cb2079AddText(canvas, "$" + IntToString(cCost), 310.0, cy + 10.0, 14, white);
                this.Cb2079AddText(canvas, "$" + IntToString(cBnt), 406.0, cy + 10.0, 14, yellow);
                this.Cb2079AddText(canvas, IntToString(cInf), 510.0, cy + 10.0, 14, cyan);
                this.Cb2079AddText(canvas, stateSys.GetShortVehicleLabelForSlot(cSlot), 574.0, cy + 10.0, 14, white);
            } else {
                this.Cb2079AddText(canvas, "--   NO CASE FILED   --", 28.0, cy + 10.0, 14, dimRow);
            }
            cr += 1;
        }
    }

    // Footer Toast
    let toast: String = NotEquals(this.m_cb2079EcuToast, "")
        ? this.m_cb2079EcuToast
        : "CONNECTED TO ECU. CHANGES APPLY LIVE TO THIS CAR. ESC TO DISCONNECT.";
    this.Cb2079AddText(canvas, toast, 20.0, 836.0, 15, yellow);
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
    let isRegistered: Bool = slot >= 0 && slot <= 15;

    switch actionType {
        case 1:
            this.m_cb2079EcuTab = Clamp(paramA, 0, 3);
            this.m_cb2079EcuPopup = 0;
            break;
        case 2:
            this.Cb2079CloseEcuModal();
            return true;
        case 3:
            if IsDefined(driftSys) {
                let nowDrift: Bool = false;
                if paramA == 1 {
                    nowDrift = driftSys.ApplyDriveModePreset(slot, true);
                } else if paramA == 2 {
                    nowDrift = driftSys.ApplyDriveModePreset(slot, false);
                } else {
                    nowDrift = driftSys.ToggleDriftMode();
                }
                this.m_cb2079EcuToast = nowDrift ? "PRESET: CARBON DRIFT (DRIFT +3 / AERO -1)" : "PRESET: APEX GRIP (DRIFT -3 / AERO +2)";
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
                this.m_cb2079EcuToast = "ECU HANDLING MAP RESET TO STOCK (0 / 0)";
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
                garageSys.ApplyWheelStanceToVehicle(veh, this.m_cb2079DirectCamber, this.m_cb2079DirectWheelOffset);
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
        case 14:
            this.m_cb2079EcuPopup = Clamp(paramA, 0, 11);
            break;
        case 15:
            if isRegistered && IsDefined(garageSys) {
                let cVal: Int32 = Clamp(paramB, 0, 3);
                garageSys.SetSlotCamberLevel(slot, cVal);
                this.m_cb2079EcuToast = "CAMBER: " + garageSys.GetCamberDisplayName(cVal);
            } else if IsDefined(garageSys) && IsDefined(veh) {
                this.m_cb2079DirectCamber = Clamp(paramB, 0, 3);
                garageSys.ApplyWheelStanceToVehicle(veh, this.m_cb2079DirectCamber, this.m_cb2079DirectWheelOffset);
                this.m_cb2079EcuToast = "LIVE CAMBER: " + garageSys.GetCamberDisplayName(this.m_cb2079DirectCamber);
            }
            this.m_cb2079EcuPopup = 0;
            break;
        case 16:
            if slot >= 1 && slot <= 4 && IsDefined(garageSys) {
                let sVal: Int32 = Clamp(paramB, 0, 2);
                if garageSys.SetSlotStancePreset(slot, sVal) {
                    this.m_cb2079EcuToast = "STANCE: " + garageSys.GetStanceDisplayName(sVal) + " (AUTO-CAMBER PAIRED)";
                } else {
                    this.m_cb2079EcuToast = "STANCE CHANGE BLOCKED";
                }
            }
            this.m_cb2079EcuPopup = 0;
            break;
        case 17:
            if isRegistered && IsDefined(garageSys) {
                let kVal: Int32 = Clamp(paramB, 0, garageSys.GetBodykitMaxIndex(slot));
                garageSys.SetSlotBodykitPreset(slot, kVal);
                this.m_cb2079EcuToast = "BODYKIT: " + garageSys.GetBodykitDisplayName(slot, kVal);
            }
            this.m_cb2079EcuPopup = 0;
            break;
        case 18:
            if isRegistered && IsDefined(garageSys) {
                let lVal: Int32 = Clamp(paramB, 0, 6);
                garageSys.SetSlotLightChannelPreset(slot, paramA, lVal);
                this.m_cb2079EcuToast = "LIGHT CH #" + IntToString(paramA) + ": " + garageSys.GetLightPresetName(lVal);
            } else if IsDefined(garageSys) && IsDefined(veh) {
                let dlVal: Int32 = Clamp(paramB, 0, 6);
                this.Cb2079SetDirectLight(paramA, dlVal);
                garageSys.ApplyLightChannelToVehicle(veh, paramA, dlVal);
                this.m_cb2079EcuToast = "LIVE LIGHT CH #" + IntToString(paramA) + ": " + garageSys.GetLightPresetName(dlVal);
            }
            break;
        case 19:
            if isRegistered && IsDefined(garageSys) {
                let enableSd: Bool = paramB != 0;
                garageSys.SetSlotStockDecalsEnabled(slot, enableSd);
                this.m_cb2079EcuToast = enableSd ? "STOCK DECALS: ON" : "STOCK DECALS: OFF";
            } else if IsDefined(veh) {
                let enableSd2: Bool = paramB != 0;
                this.m_cb2079DirectStockDecalsOff = !enableSd2;
                let vcSd: ref<VehicleComponent> = veh.GetVehicleComponent();
                if IsDefined(vcSd) {
                    vcSd.Cb2079SetStockDecalsEnabled(enableSd2);
                }
                this.m_cb2079EcuToast = enableSd2 ? "LIVE STOCK DECALS: ON" : "LIVE STOCK DECALS: OFF";
            }
            break;
        case 20:
            if slot >= 1 && slot <= 4 && IsDefined(garageSys) {
                garageSys.SetSlotDecalStyle(slot, paramB);
                this.m_cb2079EcuToast = "DECAL: " + garageSys.GetDecalStyleName(paramB);
            }
            break;
        case 21:
            if slot >= 1 && slot <= 4 && IsDefined(garageSys) {
                garageSys.SetSlotDecalSize(slot, paramB);
                this.m_cb2079EcuToast = "DECAL SIZE: " + garageSys.GetDecalSizeName(paramB);
            }
            break;
        case 22:
            if slot >= 1 && slot <= 4 && IsDefined(garageSys) {
                garageSys.SetSlotDecalZone(slot, paramB);
                this.m_cb2079EcuToast = "DECAL ZONE: " + garageSys.GetDecalZoneName(paramB);
            }
            break;
        case 23:
            if slot >= 1 && slot <= 4 && IsDefined(garageSys) {
                garageSys.NudgeSlotDecal(slot, paramA, paramB);
                this.m_cb2079EcuToast = "DECAL POSITION UPDATED LIVE";
            }
            break;
        case 24:
            if slot >= 1 && slot <= 4 && IsDefined(garageSys) {
                garageSys.ResetSlotDecalPosition(slot);
                this.m_cb2079EcuToast = "DECAL POSITION RESET TO PANEL CENTER";
            }
            break;
        case 25:
            if slot >= 1 && slot <= 4 && IsDefined(garageSys) {
                let wsVal: Int32 = Clamp(paramB, 0, 2);
                if garageSys.SetSlotWheelSizePreset(slot, wsVal) {
                    this.m_cb2079EcuToast = "WHEEL SIZE: " + garageSys.GetWheelSizeDisplayName(wsVal);
                }
            }
            break;
        case 26:
            if slot >= 1 && slot <= 4 && IsDefined(garageSys) {
                garageSys.ResummonSlotVehicleWithPhysics(slot);
                this.Cb2079CloseEcuModal();
                return true;
            }
            break;
        case 27:
            if isRegistered && IsDefined(garageSys) {
                let nextOff: Int32 = garageSys.AdjustSlotWheelOffset(slot, paramB);
                this.m_cb2079EcuToast = "WHEEL OFFSET: " + garageSys.GetWheelOffsetDisplayName(nextOff);
            } else if IsDefined(garageSys) && IsDefined(veh) {
                this.m_cb2079DirectWheelOffset = Clamp(this.m_cb2079DirectWheelOffset + paramB, -5, 5);
                garageSys.ApplyWheelStanceToVehicle(veh, this.m_cb2079DirectCamber, this.m_cb2079DirectWheelOffset);
                this.m_cb2079EcuToast = "LIVE WHEEL OFFSET: " + garageSys.GetWheelOffsetDisplayName(this.m_cb2079DirectWheelOffset);
            }
            break;
        case 28:
            if isRegistered && IsDefined(garageSys) {
                garageSys.SetSlotWheelOffset(slot, 0);
                this.m_cb2079EcuToast = "WHEEL OFFSET RESET: 0mm (STOCK)";
            } else if IsDefined(garageSys) && IsDefined(veh) {
                this.m_cb2079DirectWheelOffset = 0;
                garageSys.ApplyWheelStanceToVehicle(veh, this.m_cb2079DirectCamber, 0);
                this.m_cb2079EcuToast = "LIVE WHEEL OFFSET RESET: 0mm (STOCK)";
            }
            break;
        case 29:
            if slot >= 1 && slot <= 4 && IsDefined(garageSys) {
                let swVal: Int32 = Clamp(paramB, 0, 3);
                if garageSys.SetSlotTireSidewallPreset(slot, swVal) {
                    this.m_cb2079EcuToast = "TIRE SIDEWALL: " + garageSys.GetTireSidewallDisplayName(swVal);
                }
            }
            break;
        case 30:
            if slot >= 1 && slot <= 4 && IsDefined(garageSys) {
                let rsVal: Int32 = Clamp(paramB, 0, 1);
                if garageSys.SetSlotRimStyle(slot, rsVal) {
                    this.m_cb2079EcuToast = "SMALL RIM STYLE: " + garageSys.GetRimStyleDisplayName(rsVal);
                }
            }
            break;
        case 31:
            if IsDefined(stateSys) {
                let nextCam: Bool = !stateSys.IsChaseCamAutoFollow();
                stateSys.SetChaseCamAutoFollow(nextCam);
                this.m_cb2079EcuToast = nextCam ? "NFS CHASE FOLLOW CAMERA: ON (SMOOTH AUTO-ALIGN)" : "NFS CHASE FOLLOW CAMERA: OFF (MANUAL FREE-LOOK)";
            }
            break;
        case 32:
            if IsDefined(stateSys) {
                let nextReqHood: Bool = !stateSys.IsHoodRequiredForEcu();
                stateSys.SetHoodRequiredForEcu(nextReqHood);
                this.m_cb2079EcuToast = nextReqHood ? "ECU REQUIRE HOOD: ON (MUST OPEN HOOD/TRUNK FIRST)" : "ECU REQUIRE HOOD: OFF (ALWAYS AVAILABLE NEAR CAR)";
            }
            break;
        case 33:
            if IsDefined(stateSys) {
                let nextMelee: Bool = !stateSys.IsMeleeOnlyEnabled();
                stateSys.SetMeleeOnlyEnabled(nextMelee);
                if nextMelee {
                    let meleeSys: ref<Edgerunners2079MeleeWorldSystem> = Edgerunners2079MeleeWorldSystem.Get(gi);
                    if IsDefined(meleeSys) && IsDefined(player) {
                        meleeSys.StripPlayerAmmoOneShot(player);
                    }
                    this.m_cb2079EcuToast = "MELEE-ONLY WORLD: ON (RUN toggle_melee_only.ps1 -Enable + RESTART FOR LOOT/CARS)";
                } else {
                    this.m_cb2079EcuToast = "MELEE-ONLY WORLD: OFF (VANILLA GUNPLAY RESTORED)";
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
    let initRootW: wref<inkWidget> = this.GetRootWidget();
    let data: ref<ShardReadPopupData> = IsDefined(initRootW) ? (initRootW.GetUserData(n"ShardReadPopupData") as ShardReadPopupData) : null;
    if !IsDefined(data) {
        // Token was cancelled mid-spawn (null UserData): NEVER call wrappedMethod() (prevents 0xAA6312 NULL+0x14 in GetLocalizedText)
        this.m_cb2079EcuActive = false;
        this.m_cb2079AbortedNullData = true;
        if IsDefined(initRootW) {
            initRootW.SetVisible(false);
        }
        let pAbort: ref<GameObject> = this.GetPlayerControlledObject();
        if IsDefined(pAbort) {
            let uiAbort: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(pAbort.GetGame());
            if IsDefined(uiAbort) && !uiAbort.HasActiveEcuController() {
                uiAbort.NotifyEcuLaptopClosed();
            }
        }
        return false;
    }
    this.m_cb2079AbortedNullData = false;
    if data.m_cb2079IsEcuLaptop {
        this.m_data = data;
        this.m_cb2079EcuActive = true;
        this.m_cb2079EcuContextPushed = false;
        this.m_cb2079EcuTab = 0;
        this.m_cb2079EcuPopup = 0;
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
    if this.m_cb2079AbortedNullData {
        return true;
    }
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
    if this.m_cb2079AbortedNullData {
        this.m_cb2079AbortedNullData = false;
        return true;
    }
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
    if this.m_cb2079AbortedNullData {
        return false;
    }
    if this.m_cb2079EcuActive {
        if evt.IsAction(n"OpenPauseMenu") || evt.IsAction(n"cancel") {
            evt.Handle();
            if this.m_cb2079EcuPopup != 0 {
                this.m_cb2079EcuPopup = 0;
                this.Cb2079RenderEcuConsole();
            } else {
                this.Cb2079CloseEcuModal();
            }
            return true;
        }
        return false;
    }
    return wrappedMethod(evt);
}
