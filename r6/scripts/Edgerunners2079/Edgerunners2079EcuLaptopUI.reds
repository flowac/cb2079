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
    // 29=SetTireSidewall (paramA=slot, paramB=0..3), 30=SetRimStyle (paramA=slot, paramB=0..8),
    // 31=ToggleChaseCam, 32=ToggleRequireHood, 33=ToggleMeleeOnly,
    // 34=SetHandlingSliderDirect (paramA=sliderId, paramB=val),
    // 35=AdjustCamberDeg (paramA=slot, paramB=deltaDeg),
    // 36=SetWheelOffsetDirect (paramA=slot, paramB=step -10..+40),
    // 37=SetDecalAxisDirect (paramA=axis 0..3, paramB=targetVal),
    // 38=UpgradeAllParts (paramA=slot),
    // 39=AdjustRideHeight (paramA=slot, paramB=delta),
    // 40=SetRideHeightDirect (paramA=slot, paramB=step -25..+50),
    // 41=SetSpinnerStyle (paramA=slot, paramB=0..6),
    // 42=AdjustSpinnerSpeed (paramA=slot, paramB=deltaPct),
    // 43=SetSpinnerSpeedDirect (paramA=slot, paramB=pct 25..300),
    // 44..55=AxleUnlink/AeroStyling/DoubleWing/Festive, 56=ToggleUnlimitedNos,
    // 57=SetHorn (paramA=slot, paramB=1..4), 58=TestHornPreview (paramA=slot),
    // 59=SetWalkMode (paramA: 0=toggle, 1=walk, 2=cursor)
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
public func Cb2079DescribeEcuOpenBlockerForTest() -> String {
    let canShow: Bool = this.CanShowExclusivePopUp();
    let activeTokens: String = "";
    if IsDefined(this.m_cb2079EcuToken) { activeTokens += "ecu,"; }
    if IsDefined(this.m_tutorialToken) { activeTokens += "tutorial,"; }
    if IsDefined(this.m_vehicleRadioToken) { activeTokens += "vehicleRadio,"; }
    if IsDefined(this.m_vehiclesManagerToken) { activeTokens += "vehiclesMgr,"; }
    if IsDefined(this.m_vehicleVisualCustomizationSelectorToken) { activeTokens += "carColor,"; }
    if IsDefined(this.m_twintoneOverride) { activeTokens += "twintone,"; }
    if IsDefined(this.m_frameSwitcherToken) { activeTokens += "frameSwitcher,"; }
    if IsDefined(this.m_shardToken) { activeTokens += "shard,"; }
    if IsDefined(this.m_phoneMessageToken) { activeTokens += "phoneMsg,"; }
    if IsDefined(this.m_codexToken) { activeTokens += "codex,"; }
    if IsDefined(this.m_ponrToken) { activeTokens += "ponr,"; }
    if IsDefined(this.m_patchNotesToken) { activeTokens += "patchNotes,"; }
    if IsDefined(this.m_expansionToken) { activeTokens += "expansion,"; }
    if Equals(activeTokens, "") { activeTokens = "none"; }

    let dilationActive: Bool = false;
    let dilationVal: Float = 1.0;
    let isPaused: Bool = false;
    let simNow: Float = 0.0;
    let player: ref<GameObject> = this.GetPlayerControlledObject();
    if IsDefined(player) {
        let gi: GameInstance = player.GetGame();
        simNow = EngineTime.ToFloat(GameInstance.GetSimTime(gi));
        let ts: ref<TimeSystem> = GameInstance.GetTimeSystem(gi);
        if IsDefined(ts) {
            dilationActive = ts.IsTimeDilationActive();
            dilationVal = ts.GetActiveTimeDilation();
            isPaused = ts.IsPausedState();
        }
    }
    return "canShow=" + ToString(canShow)
        + " inMenu=" + ToString(this.m_isInMenu)
        + " photo=" + ToString(this.m_isInPhotoMode)
        + " phone=" + ToString(this.m_isOnPhone)
        + " blocking=" + ToString(this.m_isBlockingPopupOpened)
        + " activePopUp=" + ToString(this.m_activePopUp)
        + " tokens=" + activeTokens
        + " dilationActive=" + ToString(dilationActive)
        + " dilation=" + FloatToStringPrec(dilationVal, 3)
        + " paused=" + ToString(isPaused)
        + " sim=" + FloatToStringPrec(simNow, 3);
}

@addMethod(PopupsManager)
public func Cb2079ShowEcuLaptop(veh: ref<VehicleObject>, slot: Int32) -> Bool {
    if !IsDefined(veh) || !veh.IsAttached() {
        return false;
    }
    let gi: GameInstance = veh.GetGame();
    let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
    if !IsDefined(stateSys) || !stateSys.IsStateRestored() {
        let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(gi);
        if IsDefined(garageSys) {
            garageSys.ClearEcuTargetVehicle();
        }
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(gi);
        if IsDefined(hudSys) {
            hudSys.ShowBanner("ECU LAPTOP INITIALIZING - RETRY WHEN READY");
        }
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
    data.isBlocking = false;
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
private let m_cb2079WalkMode: Bool;

@addField(ShardNotificationController)
private let m_cb2079WalkToggleEngTime: Float;

@addField(ShardNotificationController)
private let m_cb2079InputRegistered: Bool;

@addField(ShardNotificationController)
private let m_cb2079EcuRoot: wref<inkCanvas>;

@addField(ShardNotificationController)
private let m_cb2079EcuTab: Int32; // 0=DRIVE, 1=STANCE & WHEELS, 2=BODY & STYLE, 3=PARTS, 4=RAP SHEET

@addField(ShardNotificationController)
private let m_cb2079EcuPopup: Int32; // 0=none, 1=Paint, 2=Camber, 3=Stance, 4=Bodykit, 5..8=LightCh 0..3, 9=Decals, 10=WheelSize, 11=TireSidewall, 12=FrontSplitter, 13=RearSpoiler

@addField(ShardNotificationController)
private let m_cb2079EditAxle: Int32; // 0=FRONT AXLE, 1=REAR AXLE (used when axles unlinked)

@addField(ShardNotificationController)
private let m_cb2079EcuToast: String;

@addField(ShardNotificationController)
private let m_cb2079DirectPaint: Int32;

@addField(ShardNotificationController)
private let m_cb2079DirectLight0: Int32;

@addField(ShardNotificationController)
private let m_cb2079DirectLight1: Int32;

@addField(ShardNotificationController)
private let m_cb2079DirectLight2: Int32;

@addField(ShardNotificationController)
private let m_cb2079DirectLight3: Int32;

@addField(ShardNotificationController)
private let m_cb2079HighlightedPreset: Int32; // 0=none, 1=CARBON DRIFT, 2=APEX GRIP

@addMethod(ShardNotificationController)
public func Cb2079GetHighlightedPreset() -> Int32 {
    return this.m_cb2079HighlightedPreset;
}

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
private func Cb2079AddSteppedSliderRow(
    parent: ref<inkCompoundWidget>,
    title: String,
    valueText: String,
    x: Float,
    y: Float,
    totalW: Float,
    curVal: Int32,
    minVal: Int32,
    maxVal: Int32,
    segStep: Int32,
    fineStep: Int32,
    stepAction: Int32,
    stepParamA: Int32,
    directAction: Int32,
    directParamA: Int32,
    showReset: Bool
) -> Void {
    let cyan: HDRColor = this.Cb2079MakeColor(0.05, 0.90, 1.0, 1.0);
    let yellow: HDRColor = this.Cb2079MakeColor(0.98, 0.82, 0.12, 1.0);
    let white: HDRColor = this.Cb2079MakeColor(0.95, 0.96, 0.98, 1.0);
    let btnBg: HDRColor = this.Cb2079MakeColor(0.18, 0.24, 0.34, 1.0);
    let segOffBg: HDRColor = this.Cb2079MakeColor(0.11, 0.14, 0.20, 0.96);
    let segZeroBg: HDRColor = this.Cb2079MakeColor(0.20, 0.25, 0.34, 0.98);

    // Header line: label left + current value right
    this.Cb2079AddText(parent, title, x, y, 15, yellow);
    this.Cb2079AddText(parent, valueText, x + totalW - 220.0, y, 15, curVal == 0 ? white : cyan);

    let rowY: Float = y + 22.0;
    let btnW: Float = 44.0;
    let btnH: Float = 28.0;
    let rstW: Float = showReset ? 44.0 : 0.0;
    let gap: Float = 6.0;

    // [-] fine-step button
    this.Cb2079AddButton(parent, "-", x, rowY, btnW, btnH, btnBg, white, stepAction, stepParamA, -fineStep);

    let trackX: Float = x + btnW + gap;
    let trackW: Float = totalW - (btnW * 2.0) - (gap * 2.0) - (showReset ? (rstW + gap) : 0.0);
    let safeStep: Int32 = segStep > 0 ? segStep : 1;
    let segCount: Int32 = ((maxVal - minVal) / safeStep) + 1;
    if segCount < 2 { segCount = 2; }
    let segGap: Float = 2.0;
    let segW: Float = (trackW - (segGap * Cast<Float>(segCount - 1))) / Cast<Float>(segCount);

    let i: Int32 = 0;
    while i < segCount {
        let segVal: Int32 = Clamp(minVal + (i * safeStep), minVal, maxVal);
        let sx: Float = trackX + Cast<Float>(i) * (segW + segGap);
        let isActive: Bool = Abs(curVal - segVal) <= (safeStep / 2);
        let isZero: Bool = segVal == 0;
        let isBetweenZeroAndCur: Bool = (curVal > 0 && segVal > 0 && segVal <= curVal) || (curVal < 0 && segVal < 0 && segVal >= curVal);

        let col: HDRColor = segOffBg;
        if isActive {
            col = white;
        } else if isBetweenZeroAndCur {
            col = curVal > 0 ? cyan : yellow;
        } else if isZero {
            col = segZeroBg;
        }

        let seg: ref<inkRectangle> = new inkRectangle();
        seg.SetSize(this.Cb2079MakeVec2(MaxF(6.0, segW), btnH));
        seg.SetMargin(this.Cb2079MakeMargin(sx, rowY, 0.0, 0.0));
        seg.SetAnchor(inkEAnchor.TopLeft);
        seg.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
        seg.SetTintColor(col);
        seg.SetInteractive(true);

        let sData: ref<Cb2079EcuActionData> = new Cb2079EcuActionData();
        sData.actionType = directAction;
        sData.paramA = directParamA;
        sData.paramB = segVal;
        seg.SetUserData(sData);
        seg.RegisterToCallback(n"OnRelease", this, n"OnCb2079EcuButtonRelease");
        seg.Reparent(parent);

        if isZero && !isActive {
            this.Cb2079AddRect(parent, sx + (segW * 0.5) - 1.0, rowY + 3.0, 2.0, btnH - 6.0, white);
        }
        i += 1;
    }

    // [+] fine-step button
    let plusX: Float = trackX + trackW + gap;
    this.Cb2079AddButton(parent, "+", plusX, rowY, btnW, btnH, btnBg, white, stepAction, stepParamA, fineStep);

    // Optional [0] reset pill
    if showReset {
        this.Cb2079AddButton(parent, "0", plusX + btnW + gap, rowY, rstW, btnH, this.Cb2079MakeColor(0.14, 0.24, 0.34, 0.96), yellow, directAction, directParamA, 0);
    }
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
    let muted: HDRColor = this.Cb2079MakeColor(0.65, 0.72, 0.80, 1.0);
    let signStr: String = val > 0 ? ("+" + IntToString(val)) : IntToString(val);
    this.Cb2079AddSteppedSliderRow(
        parent,
        title + " [" + signStr + "]",
        readout,
        x, y, 640.0,
        val, -5, 5, 1, 1,
        4, sliderId,
        34, sliderId,
        true
    );
    this.Cb2079AddText(parent, leftLabel, x + 50.0, y + 54.0, 13, muted);
    this.Cb2079AddText(parent, rightLabel, x + 460.0, y + 54.0, 13, muted);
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
public func Cb2079IsWalkMode() -> Bool {
    return this.m_cb2079EcuActive && this.m_cb2079WalkMode;
}

@addMethod(ShardNotificationController)
public func Cb2079IsModalContextPushed() -> Bool {
    return this.m_cb2079EcuActive && this.m_cb2079EcuContextPushed;
}

@addMethod(ShardNotificationController)
public func Cb2079SetWalkMode(enable: Bool) -> Bool {
    if !this.m_cb2079EcuActive || this.m_cb2079AbortedNullData {
        return false;
    }
    let player: ref<PlayerPuppet> = this.m_player;
    if !IsDefined(player) {
        player = this.GetPlayerControlledObject() as PlayerPuppet;
    }
    if !IsDefined(player) {
        return false;
    }
    if enable == this.m_cb2079WalkMode {
        return true;
    }
    let gi: GameInstance = player.GetGame();
    let nowEng: Float = EngineTime.ToFloat(GameInstance.GetEngineTime(gi));
    let sinceToggle: Float = nowEng - this.m_cb2079WalkToggleEngTime;
    if this.m_cb2079WalkToggleEngTime > 0.0 && sinceToggle >= 0.0 && sinceToggle < 0.20 {
        return false;
    }
    let uiSystem: ref<UISystem> = GameInstance.GetUISystem(gi);
    if !IsDefined(uiSystem) {
        return false;
    }
    this.m_cb2079WalkToggleEngTime = nowEng;
    if enable {
        if this.m_cb2079EcuContextPushed {
            uiSystem.PopGameContext(UIGameContext.ModalPopup);
            this.m_cb2079EcuContextPushed = false;
        }
        let hideCur: ref<inkGameNotificationLayer_SetCursorVisibility> = new inkGameNotificationLayer_SetCursorVisibility();
        hideCur.Init(false);
        this.QueueEvent(hideCur);
        this.m_cb2079WalkMode = true;
        this.m_cb2079EcuPopup = 0;
        this.m_cb2079EcuToast = "WALK MODE: WASD + MOUSE TO INSPECT CAR. [TAB]/[R] CURSOR, [ESC] CLOSE.";
    } else {
        if !this.m_cb2079EcuContextPushed {
            uiSystem.PushGameContext(UIGameContext.ModalPopup);
            this.m_cb2079EcuContextPushed = true;
        }
        let showCur: ref<inkGameNotificationLayer_SetCursorVisibility> = new inkGameNotificationLayer_SetCursorVisibility();
        showCur.Init(true);
        this.QueueEvent(showCur);
        this.m_cb2079WalkMode = false;
        this.m_cb2079EcuToast = "CURSOR MODE: CLICK ECU CONTROLS OR PRESS [TAB] TO WALK AROUND.";
    }
    this.Cb2079RenderEcuConsole();
    return true;
}

@addMethod(ShardNotificationController)
private func Cb2079CleanupEcuSession() -> Void {
    let player: ref<PlayerPuppet> = this.m_player;
    if !IsDefined(player) {
        player = this.GetPlayerControlledObject() as PlayerPuppet;
    }
    this.m_cb2079WalkMode = false;
    this.m_cb2079WalkToggleEngTime = 0.0;
    if IsDefined(player) {
        if this.m_cb2079InputRegistered {
            player.UnregisterInputListener(this);
            this.m_cb2079InputRegistered = false;
        }
        let gi: GameInstance = player.GetGame();
        let uiSystem: ref<UISystem> = GameInstance.GetUISystem(gi);
        if IsDefined(uiSystem) && this.m_cb2079EcuContextPushed {
            uiSystem.PopGameContext(UIGameContext.ModalPopup);
            this.m_cb2079EcuContextPushed = false;
        }
        let hornSys: ref<Edgerunners2079HornSystem> = Edgerunners2079HornSystem.Get(gi);
        if IsDefined(hornSys) {
            hornSys.StopEcuHornPreview();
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
    if !this.m_cb2079InputRegistered {
        player.RegisterInputListener(this, n"popup_goto");
        player.RegisterInputListener(this, n"toggle_comparison_tooltip");
        player.RegisterInputListener(this, n"sort_list");
        player.RegisterInputListener(this, n"display_filter_drawer");
        player.RegisterInputListener(this, n"VisionHold");
        this.m_cb2079InputRegistered = true;
    }
    let gi: GameInstance = player.GetGame();
    let uiSystem: ref<UISystem> = GameInstance.GetUISystem(gi);
    if IsDefined(uiSystem) && !this.m_cb2079EcuContextPushed && !this.m_cb2079WalkMode {
        uiSystem.PushGameContext(UIGameContext.ModalPopup);
        this.m_cb2079EcuContextPushed = true;
    }
    if !this.m_cb2079WalkMode {
        let initCur: ref<inkGameNotificationLayer_SetCursorVisibility> = new inkGameNotificationLayer_SetCursorVisibility();
        initCur.Init(true);
        this.QueueEvent(initCur);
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
            let hornSys: ref<Edgerunners2079HornSystem> = Edgerunners2079HornSystem.Get(gi);
            if IsDefined(hornSys) {
                hornSys.PrepareVehicleHornEmitter(veh);
            }
        }
    }
    let firstRender: Bool = !IsDefined(this.m_cb2079EcuRoot);
    if firstRender {
        this.m_cb2079WalkToggleEngTime = EngineTime.ToFloat(GameInstance.GetEngineTime(gi));
    }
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
private func BuildTabStanceSpinnerSection(
    canvas: ref<inkCanvas>,
    garageSys: ref<Edgerunners2079GarageTuningSystem>,
    vcVeh: ref<VehicleComponent>,
    slot: Int32,
    axlesUnlinked: Bool,
    editAxle: Int32,
    fSp: Int32,
    rSp: Int32,
    fSpSpd: Int32,
    rSpSpd: Int32,
    hasSpinnerHw: Bool,
    startY: Float,
    btnBg: HDRColor,
    activeBg: HDRColor,
    cyan: HDRColor,
    yellow: HDRColor,
    white: HDRColor,
    muted: HDRColor
) -> Float {
    let curY: Float = startY;
    let isRearEdit: Bool = axlesUnlinked && editAxle == 1;
    let curSp: Int32 = isRearEdit ? rSp : fSp;
    let curSpSpd: Int32 = isRearEdit ? rSpSpd : fSpSpd;
    if hasSpinnerHw && IsDefined(vcVeh) {
        let spHdr: String = axlesUnlinked
            ? ((isRearEdit ? "REAR SPINNER" : "FRONT SPINNER") + " (F:" + garageSys.GetSpinnerStyleDisplayName(fSp) + " | R:" + garageSys.GetSpinnerStyleDisplayName(rSp) + ")")
            : "SPINNER OVERLAY (FWD / REV ON ALL RIMS)";
        this.Cb2079AddText(canvas, spHdr, 20.0, curY, 12, axlesUnlinked ? (isRearEdit ? yellow : cyan) : yellow);
        let availStyles: array<Int32>;
        ArrayPush(availStyles, 0);
        let sCheck: Int32 = 1;
        while sCheck <= 6 {
            if vcVeh.Cb2079HasSpinnerStyleForAxle(sCheck, isRearEdit) {
                ArrayPush(availStyles, sCheck);
            }
            sCheck += 1;
        }
        let nAvail: Int32 = ArraySize(availStyles);
        let idx: Int32 = 0;
        while idx < nAvail {
            let spStyle: Int32 = availStyles[idx];
            let sCol: Int32 = idx % 3;
            let sRow: Int32 = idx / 3;
            let spX: Float = 20.0 + Cast<Float>(sCol) * 216.0;
            let spY: Float = curY + 16.0 + Cast<Float>(sRow) * 30.0;
            let spSel: Bool = curSp == spStyle;
            this.Cb2079AddButton(canvas, garageSys.GetSpinnerStyleDisplayName(spStyle), spX, spY, 208.0, 26.0, spSel ? activeBg : btnBg, spSel ? cyan : white, 41, slot, spStyle);
            if spSel { this.Cb2079AddOutline(canvas, spX, spY, 208.0, 26.0, 2.0, cyan); }
            idx += 1;
        }
        let nRows: Int32 = (nAvail + 2) / 3;
        curY += 16.0 + Cast<Float>(nRows) * 30.0 + 4.0;

        let spSpdTxt: String = axlesUnlinked
            ? ("F:" + IntToString(fSpSpd) + "% / R:" + IntToString(rSpSpd) + "%")
            : (curSpSpd > 0 ? ("+" + IntToString(curSpSpd) + "% FWD") : (curSpSpd < 0 ? (IntToString(curSpSpd) + "% REV") : "0% STOP"));
        let spSpdHdr: String = axlesUnlinked
            ? (isRearEdit ? "REAR SPINNER SPEED (-300..+300%)" : "FRONT SPINNER SPEED (-300..+300%)")
            : "SPINNER SPEED (-300% REV .. +300% FWD)";
        this.Cb2079AddSteppedSliderRow(
            canvas,
            spSpdHdr,
            spSpdTxt,
            20.0, curY, 640.0,
            curSpSpd, -300, 300, 50, 25,
            42, slot,
            43, slot,
            true
        );
        curY += 56.0;
    } else {
        this.Cb2079AddText(canvas, "SPINNER OVERLAY: NO BRAKE SLOTS ON THIS CHASSIS", 20.0, curY + 6.0, 13, muted);
        curY += 32.0;
    }
    return curY;
}

@addMethod(ShardNotificationController)
private func BuildTabStanceWheelSizeSection(
    canvas: ref<inkCanvas>,
    garageSys: ref<Edgerunners2079GarageTuningSystem>,
    slot: Int32,
    isBeater: Bool,
    hasWheelSizeHw: Bool,
    axlesUnlinked: Bool,
    editAxle: Int32,
    curStance: Int32,
    fWs: Int32,
    rWs: Int32,
    curWs: Int32,
    curY: Float,
    btnBg: HDRColor,
    activeBg: HDRColor,
    cyan: HDRColor,
    yellow: HDRColor,
    white: HDRColor
) -> Float {
    let axleHdrCol: HDRColor = axlesUnlinked ? (editAxle == 1 ? yellow : cyan) : yellow;
    let y: Float = curY;
    if isBeater {
        this.Cb2079AddText(canvas, "QUICK STANCE (BEATER PHYSICS)", 20.0, y, 12, yellow);
        let stIdx: Int32 = 0;
        while stIdx <= 2 {
            let stX: Float = 20.0 + Cast<Float>(stIdx) * 216.0;
            let stSel: Bool = !axlesUnlinked && curStance == stIdx;
            this.Cb2079AddButton(canvas, garageSys.GetStanceDisplayName(stIdx), stX, y + 15.0, 208.0, 24.0, stSel ? activeBg : btnBg, stSel ? yellow : white, 16, slot, stIdx);
            if stSel { this.Cb2079AddOutline(canvas, stX, y + 15.0, 208.0, 24.0, 2.0, yellow); }
            stIdx += 1;
        }
        y += 42.0;
    }
    if isBeater || hasWheelSizeHw {
        let wsHdr: String = axlesUnlinked
            ? ((editAxle == 1 ? "REAR" : "FRONT") + " RIM SIZE (F:" + garageSys.GetWheelSizeShortLabel(fWs) + " | R:" + garageSys.GetWheelSizeShortLabel(rWs) + ")")
            : "RIM SIZE (0.65x / 0.85x / 1.0x / 1.1x / 1.25x - ALL CARS)";
        this.Cb2079AddText(canvas, wsHdr, 20.0, y, 12, axleHdrCol);
        // Sorted UI button display order: [3 (0.65), 1 (0.85), 0 (1.0), 2 (1.1), 4 (1.25)]
        let wsOrd: array<Int32>;
        ArrayPush(wsOrd, 3);
        ArrayPush(wsOrd, 1);
        ArrayPush(wsOrd, 0);
        ArrayPush(wsOrd, 2);
        ArrayPush(wsOrd, 4);
        let wi: Int32 = 0;
        while wi < 5 {
            let wv: Int32 = wsOrd[wi];
            let wx: Float = 20.0 + Cast<Float>(wi) * 129.5;
            let wSel: Bool = curWs == wv;
            this.Cb2079AddButton(canvas, garageSys.GetWheelSizeShortLabel(wv), wx, y + 15.0, 122.0, 26.0, wSel ? activeBg : btnBg, wSel ? cyan : white, 25, slot, wv);
            if wSel { this.Cb2079AddOutline(canvas, wx, y + 15.0, 122.0, 26.0, 2.0, cyan); }
            wi += 1;
        }
        y += 45.0;
    }
    return y;
}

@addMethod(ShardNotificationController)
private func BuildTabBodyHornSection(
    canvas: ref<inkCanvas>,
    garageSys: ref<Edgerunners2079GarageTuningSystem>,
    hornSys: ref<Edgerunners2079HornSystem>,
    veh: ref<VehicleObject>,
    slot: Int32,
    panelBg: HDRColor,
    btnBg: HDRColor,
    activeBg: HDRColor,
    cyan: HDRColor,
    yellow: HDRColor,
    white: HDRColor,
    muted: HDRColor
) -> Void {
    let rawHorn: Int32 = IsDefined(garageSys) ? garageSys.GetTuneHornRaw(veh, slot) : 0;
    let effHorn: Int32 = IsDefined(hornSys) ? hornSys.GetEffectiveHornForVehicleAndSlot(veh, slot) : 1;
    let effName: String = IsDefined(hornSys) ? hornSys.GetHornDisplayName(effHorn) : "STOCK";

    // Positioned cleanly in Tab 2 open region y=584..820 above footer toast (y=836)
    this.Cb2079AddText(canvas, "CUSTOM HORN (3D VEHICLE AUDIO)", 20.0, 590.0, 14, yellow);
    let modeBadge: String = rawHorn == 0 ? "CAR DEFAULT" : "SAVED CHOICE";
    this.Cb2079AddText(canvas, modeBadge, 540.0, 590.0, 13, rawHorn == 0 ? muted : cyan);

    this.Cb2079AddRect(canvas, 20.0, 612.0, 640.0, 114.0, panelBg);

    let labels: array<String>;
    ArrayPush(labels, "STOCK");
    ArrayPush(labels, "DIXIE");
    ArrayPush(labels, "CLOWN");
    ArrayPush(labels, "AIR HORN");

    let hi: Int32 = 0;
    while hi < 4 {
        let hornId: Int32 = hi + 1;
        let bx: Float = 30.0 + Cast<Float>(hi) * 157.0;
        let isSel: Bool = effHorn == hornId;
        this.Cb2079AddButton(canvas, labels[hi], bx, 622.0, 149.0, 38.0, isSel ? activeBg : btnBg, isSel ? cyan : white, 57, slot, hornId);
        if isSel {
            this.Cb2079AddOutline(canvas, bx, 622.0, 149.0, 38.0, 2.0, cyan);
        }
        hi += 1;
    }

    this.Cb2079AddText(canvas, "ACTIVE HORN: " + effName, 30.0, 678.0, 15, cyan);
    this.Cb2079AddText(canvas, "PRESS [Z] IN DRIVER SEAT", 30.0, 700.0, 12, muted);
    this.Cb2079AddButton(canvas, "[TEST HORN]", 438.0, 674.0, 212.0, 40.0, activeBg, yellow, 58, slot, 0);
    this.Cb2079AddOutline(canvas, 438.0, 674.0, 212.0, 40.0, 2.0, yellow);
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

    let panelW: Float = 680.0;
    let panelH: Float = 880.0;

    let canvas: ref<inkCanvas> = new inkCanvas();
    canvas.SetName(n"ui2079_ecu_laptop");
    canvas.SetAnchor(inkEAnchor.TopLeft);
    canvas.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
    canvas.SetRenderTransformPivot(this.Cb2079MakeVec2(0.0, 0.0));
    canvas.SetSize(this.Cb2079MakeVec2(panelW, panelH));
    canvas.SetMargin(this.Cb2079MakeMargin(24.0, 110.0, 0.0, 0.0));
    canvas.SetVisible(true);
    canvas.SetOpacity(1.0);
    canvas.SetScale(this.Cb2079MakeVec2(1.0, 1.0));
    canvas.Reparent(rootCompound);
    this.m_cb2079EcuRoot = canvas;

    // Compact 680px left-edge terminal drawer (leaves >65% of live 3D car completely unobstructed!)
    let bg: ref<inkRectangle> = new inkRectangle();
    bg.SetAnchor(inkEAnchor.TopLeft);
    bg.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
    bg.SetSize(this.Cb2079MakeVec2(panelW, panelH));
    bg.SetTintColor(this.Cb2079MakeColor(0.04, 0.06, 0.10, 0.90));
    bg.SetInteractive(!this.m_cb2079WalkMode);
    bg.Reparent(canvas);

    let topAccent: ref<inkRectangle> = new inkRectangle();
    topAccent.SetAnchor(inkEAnchor.TopLeft);
    topAccent.SetAnchorPoint(this.Cb2079MakeVec2(0.0, 0.0));
    topAccent.SetSize(this.Cb2079MakeVec2(panelW, 4.0));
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
    let veh: ref<VehicleObject> = this.m_data.m_cb2079Vehicle;
    let vcVeh: ref<VehicleComponent> = IsDefined(veh) ? veh.GetVehicleComponent() : null;
    let isRegistered: Bool = slot >= 0 && slot <= Cb2079Facts.MaxSlot();
    let isBeater: Bool = slot >= 1 && slot <= 4;
    let carTitle: String = "";
    if slot >= 0 && slot <= 16 {
        carTitle = stateSys.GetSlotDisplayName(slot);
    } else if IsDefined(veh) {
        let vRecHdr: wref<Vehicle_Record> = TweakDBInterface.GetVehicleRecord(veh.GetRecordID());
        if IsDefined(vRecHdr) {
            carTitle = GetLocalizedTextByKey(vRecHdr.DisplayName());
        }
    }
    if Equals(carTitle, "") {
        carTitle = isRegistered ? ("PLAYER CAR #" + IntToString(slot)) : "STREET CHASSIS";
    }
    let badge: String = "";
    if slot >= 1 && slot <= 4 {
        badge = "PLAYER SLOT #" + IntToString(slot) + "  |  BEATER TIER T" + IntToString(stateSys.GetSlotTier(slot));
    } else if slot >= 0 && slot <= 16 {
        badge = "PLAYER SLOT #" + IntToString(slot) + "  |  SPECIAL";
    } else if slot >= 17 && slot <= Cb2079Facts.MaxSlot() {
        badge = "PLAYER SLOT #" + IntToString(slot) + "  |  PERSISTENT POOL";
    } else {
        badge = "STREET / LIVE TUNE  |  ALL TABS UNLOCKED";
    }

    // Compact Header (680px wide)
    this.Cb2079AddText(canvas, "2079 ECU // " + carTitle, 20.0, 12.0, 19, cyan);
    this.Cb2079AddText(canvas, badge, 20.0, 38.0, 14, yellow);
    this.Cb2079AddText(canvas, IntToString(stateSys.GetPlayerMoney()) + " E$", 430.0, 12.0, 17, yellow);
    let walkBtnLbl: String = this.m_cb2079WalkMode ? "[TAB] CURSOR" : "[TAB] WALK";
    this.Cb2079AddButton(canvas, walkBtnLbl, 394.0, 34.0, 140.0, 30.0, this.m_cb2079WalkMode ? activeBg : btnBg, this.m_cb2079WalkMode ? cyan : white, 59, 0, 0);
    if this.m_cb2079WalkMode { this.Cb2079AddOutline(canvas, 394.0, 34.0, 140.0, 30.0, 2.0, cyan); }
    this.Cb2079AddButton(canvas, "[X] CLOSE", 540.0, 34.0, 120.0, 30.0, dangerBg, white, 2, 0, 0);

    // 5 Clean Sub-tabs fitting inside 20..660 (5 * 124 + 4 * 5 = 640px)
    this.Cb2079AddButton(canvas, "DRIVE",  20.0,  76.0, 124.0, 34.0, this.m_cb2079EcuTab == 0 ? activeBg : panelBg, this.m_cb2079EcuTab == 0 ? cyan : white, 1, 0, 0);
    this.Cb2079AddButton(canvas, "STANCE", 149.0, 76.0, 124.0, 34.0, this.m_cb2079EcuTab == 1 ? activeBg : panelBg, this.m_cb2079EcuTab == 1 ? cyan : white, 1, 1, 0);
    this.Cb2079AddButton(canvas, "BODY",   278.0, 76.0, 124.0, 34.0, this.m_cb2079EcuTab == 2 ? activeBg : panelBg, this.m_cb2079EcuTab == 2 ? cyan : white, 1, 2, 0);
    this.Cb2079AddButton(canvas, "PARTS",  407.0, 76.0, 124.0, 34.0, this.m_cb2079EcuTab == 3 ? activeBg : panelBg, this.m_cb2079EcuTab == 3 ? cyan : white, 1, 3, 0);
    this.Cb2079AddButton(canvas, "RAP",    536.0, 76.0, 124.0, 34.0, this.m_cb2079EcuTab == 4 ? activeBg : panelBg, this.m_cb2079EcuTab == 4 ? yellow : white, 1, 4, 0);

    let axlesUnlinked: Bool = garageSys.GetTuneAxlesUnlinked(veh, slot);
    let editAxle: Int32 = axlesUnlinked ? Clamp(this.m_cb2079EditAxle, 0, 1) : 0;
    let fCamber: Int32 = garageSys.GetTuneFrontCamber(veh, slot);
    let rCamber: Int32 = garageSys.GetTuneRearCamber(veh, slot);
    let fWheelOff: Int32 = garageSys.GetTuneFrontOffset(veh, slot);
    let rWheelOff: Int32 = garageSys.GetTuneRearOffset(veh, slot);
    let fRideHeight: Int32 = garageSys.GetTuneFrontRideHeight(veh, slot);
    let rRideHeight: Int32 = garageSys.GetTuneRearRideHeight(veh, slot);
    let curCamber: Int32 = editAxle == 1 ? rCamber : fCamber;
    let curWheelOff: Int32 = editAxle == 1 ? rWheelOff : fWheelOff;
    let curRideHeight: Int32 = editAxle == 1 ? rRideHeight : fRideHeight;
    let curStance: Int32 = isBeater ? stateSys.GetSlotStance(slot) : 0;
    let fWs: Int32 = garageSys.GetTuneFrontWheelSize(veh, slot);
    let rWs: Int32 = garageSys.GetTuneRearWheelSize(veh, slot);
    let fSw: Int32 = garageSys.GetTuneFrontTireSidewall(veh, slot);
    let rSw: Int32 = garageSys.GetTuneRearTireSidewall(veh, slot);
    let fRs: Int32 = garageSys.GetTuneFrontRimStyle(veh, slot);
    let rRs: Int32 = garageSys.GetTuneRearRimStyle(veh, slot);
    let fSp: Int32 = garageSys.GetTuneFrontSpinnerStyle(veh, slot);
    let rSp: Int32 = garageSys.GetTuneRearSpinnerStyle(veh, slot);
    let fSpSpd: Int32 = garageSys.GetTuneFrontSpinnerSpeedPct(veh, slot);
    let rSpSpd: Int32 = garageSys.GetTuneRearSpinnerSpeedPct(veh, slot);
    let curWs: Int32 = (axlesUnlinked && editAxle == 1) ? rWs : fWs;
    let curSw: Int32 = (axlesUnlinked && editAxle == 1) ? rSw : fSw;
    let curRs: Int32 = (axlesUnlinked && editAxle == 1) ? rRs : fRs;
    let activeAxleRear: Bool = axlesUnlinked && (editAxle == 1);
    let hasWheelHw: Bool = isBeater || (IsDefined(vcVeh) && vcVeh.Cb2079HasCustomWheelHardware());
    let hasWheelSizeHw: Bool = isBeater || (IsDefined(vcVeh) && vcVeh.Cb2079HasWheelSizeHardwareForAxle(activeAxleRear));
    let hasSpinnerHw: Bool = IsDefined(vcVeh) && vcVeh.Cb2079HasSpinnerComponents();

    if this.m_cb2079EcuTab == 0 {
        // TAB 0: DRIVE & HANDLING (Unlocked on ALL cars: Beaters, Trophies, Pool 17..127 & Street!)
        let chaseCamOn: Bool = stateSys.IsChaseCamAutoFollow();
        let chaseLabel: String = chaseCamOn ? "[X] NFS CAM (ON)" : "[ ] NFS CAM (OFF)";
        let unlimitedNosOn: Bool = stateSys.IsUnlimitedNosEnabled();
        let unlimitedNosLabel: String = unlimitedNosOn ? "[X] UNLIMITED NOS (ON)" : "[ ] UNLIMITED NOS (OFF)";
        let requireHoodOn: Bool = stateSys.IsHoodRequiredForEcu();
        let requireHoodLabel: String = requireHoodOn ? "[REQ HOOD: ON]" : "[REQ HOOD: OFF]";
        let meleeOnlyOn: Bool = stateSys.IsMeleeOnlyEnabled();
        let meleeOnlyLabel: String = meleeOnlyOn ? "[MELEE-ONLY: ON]" : "[MELEE-ONLY: OFF]";

        let tDrift: Int32 = garageSys.GetTuneHandlingSlider(veh, slot, 0);
        let tAero: Int32 = garageSys.GetTuneHandlingSlider(veh, slot, 2);
        let engLvl: Int32 = garageSys.GetTuneModularPart(veh, slot, 0);
        let trnLvl: Int32 = garageSys.GetTuneModularPart(veh, slot, 1);

        let isDriftPreset: Bool = (tDrift == 3 && tAero == -1);
        let isGripPreset: Bool = (tDrift == -3 && tAero == 2);
        this.m_cb2079HighlightedPreset = isDriftPreset ? 1 : (isGripPreset ? 2 : 0);

        this.Cb2079AddText(canvas, "DRIVE MODE PRESETS", 20.0, 122.0, 15, yellow);
        this.Cb2079AddButton(canvas, "CARBON DRIFT (+3/-1)", 20.0, 146.0, 314.0, 38.0, isDriftPreset ? activeBg : btnBg, isDriftPreset ? cyan : white, 3, 1, 0);
        if isDriftPreset { this.Cb2079AddOutline(canvas, 20.0, 146.0, 314.0, 38.0, 2.0, cyan); }
        this.Cb2079AddButton(canvas, "APEX GRIP (-3/+2)", 346.0, 146.0, 314.0, 38.0, isGripPreset ? activeBg : btnBg, isGripPreset ? cyan : white, 3, 2, 0);
        if isGripPreset { this.Cb2079AddOutline(canvas, 346.0, 146.0, 314.0, 38.0, 2.0, cyan); }

        let carryPct: Int32 = Cast<Int32>(((1.0 + Cast<Float>(trnLvl) * 0.15) * (1.0 + Cast<Float>(tDrift) * 0.08)) * 100.0);
        let slipCeil: Int32 = 62 + tDrift * 2;
        let aeroPct: Int32 = Cast<Int32>((1.0 + Cast<Float>(tAero) * 0.10) * 100.0);
        let topSpdKmh: Int32 = Cast<Int32>((68.0 + Cast<Float>(engLvl) * 6.5 - Cast<Float>(tAero) * 1.0) * 3.6);

        let driftReadout: String = "CARRY " + IntToString(carryPct) + "% | SLIP " + IntToString(slipCeil) + " DEG";
        let aeroReadout: String = "DOWN " + IntToString(aeroPct) + "% | CAP " + IntToString(topSpdKmh) + " KM/H";

        this.Cb2079AddSliderRow(canvas, "DRIFT BALANCE", "TIGHT / GRIP", "LOOSE / ANGLE", driftReadout, 0, tDrift, 20.0, 204.0);
        this.Cb2079AddSliderRow(canvas, "AERO DOWNFORCE", "LOW DRAG", "HIGH DOWNFORCE", aeroReadout, 2, tAero, 20.0, 300.0);

        this.Cb2079AddText(canvas, unlimitedNosOn ? "NOS: UNLIMITED (STRENGTH SCALES WITH NITROUS & ENGINE PARTS)" : "NOS: 10s BURN (STRENGTH SCALES WITH NITROUS & ENGINE PARTS)", 20.0, 398.0, 14, muted);
        this.Cb2079AddButton(canvas, chaseLabel, 20.0, 428.0, 314.0, 38.0, chaseCamOn ? activeBg : btnBg, chaseCamOn ? cyan : white, 31, 0, 0);
        if chaseCamOn { this.Cb2079AddOutline(canvas, 20.0, 428.0, 314.0, 38.0, 2.0, cyan); }
        this.Cb2079AddButton(canvas, unlimitedNosLabel, 346.0, 428.0, 314.0, 38.0, unlimitedNosOn ? activeBg : btnBg, unlimitedNosOn ? cyan : white, 56, 0, 0);
        if unlimitedNosOn { this.Cb2079AddOutline(canvas, 346.0, 428.0, 314.0, 38.0, 2.0, cyan); }
        this.Cb2079AddButton(canvas, requireHoodLabel, 20.0, 476.0, 314.0, 38.0, requireHoodOn ? activeBg : btnBg, requireHoodOn ? yellow : white, 32, 0, 0);
        this.Cb2079AddButton(canvas, meleeOnlyLabel, 346.0, 476.0, 314.0, 38.0, meleeOnlyOn ? activeBg : btnBg, meleeOnlyOn ? yellow : white, 33, 0, 0);
        this.Cb2079AddButton(canvas, "RESET HANDLING (0 / 0)", 20.0, 524.0, 640.0, 38.0, btnBg, yellow, 5, slot, 0);
        this.Cb2079AddText(canvas, "Click any bar segment directly or tap [-] / [+] for fine steps.", 20.0, 576.0, 14, white);
    } else if this.m_cb2079EcuTab == 1 {
        // TAB 1: DUAL-AXLE STANCE & UNIVERSAL WHEELS (fits cleanly inside 680x880!)
        let linkLbl: String = axlesUnlinked ? "[LINK AXLES: OFF]" : "[LINK AXLES: ON]";
        this.Cb2079AddButton(canvas, linkLbl, 20.0, 114.0, 210.0, 28.0, axlesUnlinked ? activeBg : btnBg, axlesUnlinked ? yellow : cyan, 44, slot, axlesUnlinked ? 0 : 1);
        if axlesUnlinked {
            this.Cb2079AddOutline(canvas, 20.0, 114.0, 210.0, 28.0, 2.0, yellow);
            this.Cb2079AddButton(canvas, "[EDIT: FRONT AXLE]", 238.0, 114.0, 206.0, 28.0, editAxle == 0 ? activeBg : btnBg, editAxle == 0 ? cyan : white, 45, 0, 0);
            if editAxle == 0 { this.Cb2079AddOutline(canvas, 238.0, 114.0, 206.0, 28.0, 2.0, cyan); }
            this.Cb2079AddButton(canvas, "[EDIT: REAR AXLE]", 452.0, 114.0, 208.0, 28.0, editAxle == 1 ? activeBg : btnBg, editAxle == 1 ? yellow : white, 45, 1, 0);
            if editAxle == 1 { this.Cb2079AddOutline(canvas, 452.0, 114.0, 208.0, 28.0, 2.0, yellow); }
        } else {
            this.Cb2079AddText(canvas, "FRONT & REAR AXLES LINKED (TAP TO UNLINK)", 242.0, 120.0, 13, muted);
        }

        let camValTxt: String = axlesUnlinked
            ? ("F:" + IntToString(fCamber) + " / R:" + IntToString(rCamber) + " DEG")
            : garageSys.GetCamberDisplayName(curCamber);
        let offValTxt: String = axlesUnlinked
            ? ("F:" + IntToString(fWheelOff * 5) + " / R:" + IntToString(rWheelOff * 5) + "mm")
            : garageSys.GetWheelOffsetDisplayName(curWheelOff);
        let rhValTxt: String = axlesUnlinked
            ? ("F:" + IntToString(fRideHeight * 10) + " / R:" + IntToString(rRideHeight * 10) + "mm")
            : garageSys.GetRideHeightDisplayName(curRideHeight);

        this.Cb2079AddSteppedSliderRow(
            canvas,
            axlesUnlinked ? (editAxle == 1 ? "REAR CAMBER (-30..+30)" : "FRONT CAMBER (-30..+30)") : "CAMBER (-30 \\ / ... +30 / \\)",
            camValTxt,
            20.0, 148.0, 640.0,
            curCamber, -30, 30, 5, 1,
            35, slot,
            15, slot,
            true
        );

        this.Cb2079AddSteppedSliderRow(
            canvas,
            axlesUnlinked ? (editAxle == 1 ? "REAR WHEEL OFFSET" : "FRONT WHEEL OFFSET") : "WHEEL OFFSET (-50..+200mm)",
            offValTxt,
            20.0, 204.0, 640.0,
            curWheelOff, -10, 40, 5, 1,
            27, slot,
            36, slot,
            true
        );

        this.Cb2079AddSteppedSliderRow(
            canvas,
            axlesUnlinked ? (editAxle == 1 ? "REAR RIDE HEIGHT" : "FRONT RIDE HEIGHT") : "RIDE HEIGHT (-250..+500mm)",
            rhValTxt,
            20.0, 260.0, 640.0,
            curRideHeight, -25, 50, 5, 1,
            39, slot,
            40, slot,
            true
        );

        let curY: Float = 318.0;
        let axleHdrCol: HDRColor = axlesUnlinked ? (editAxle == 1 ? yellow : cyan) : yellow;
        curY = this.BuildTabStanceWheelSizeSection(
            canvas, garageSys, slot, isBeater, hasWheelSizeHw, axlesUnlinked, editAxle, curStance, fWs, rWs, curWs, curY,
            btnBg, activeBg, cyan, yellow, white
        );

        if hasWheelHw {
            let swNames: array<String>;
            ArrayPush(swNames, "NORMAL"); ArrayPush(swNames, "ULTRA THIN"); ArrayPush(swNames, "THICK"); ArrayPush(swNames, "KNOBBY");
            let swHdr: String = axlesUnlinked
                ? ((editAxle == 1 ? "REAR" : "FRONT") + " TIRE SIDEWALL (F:" + swNames[Clamp(fSw, 0, 3)] + " | R:" + swNames[Clamp(rSw, 0, 3)] + ")")
                : "TIRE SIDEWALL (ZERO BEAD GAP - 4W & 6W)";
            this.Cb2079AddText(canvas, swHdr, 20.0, curY, 12, axleHdrCol);
            let swi: Int32 = 0;
            while swi < 4 {
                let swx: Float = 20.0 + Cast<Float>(swi) * 162.0;
                let swSel: Bool = curSw == swi;
                this.Cb2079AddButton(canvas, swNames[swi], swx, curY + 16.0, 154.0, 26.0, swSel ? activeBg : btnBg, swSel ? yellow : white, 29, slot, swi);
                if swSel { this.Cb2079AddOutline(canvas, swx, curY + 16.0, 154.0, 26.0, 2.0, yellow); }
                swi += 1;
            }
            curY += 48.0;

            let rsHdr: String = axlesUnlinked
                ? ((editAxle == 1 ? "REAR" : "FRONT") + " WHEEL STYLE (F:" + garageSys.GetRimStyleDisplayName(fRs) + " | R:" + garageSys.GetRimStyleDisplayName(rRs) + ")")
                : "WHEEL STYLE (3x3 - ALL CARS)";
            this.Cb2079AddText(canvas, rsHdr, 20.0, curY, 12, axleHdrCol);
            let rsIdx: Int32 = 0;
            while rsIdx <= 8 {
                let rCol: Int32 = rsIdx % 3;
                let rRow: Int32 = rsIdx / 3;
                let rx: Float = 20.0 + Cast<Float>(rCol) * 216.0;
                let ry: Float = curY + 16.0 + Cast<Float>(rRow) * 32.0;
                let rSel: Bool = curRs == rsIdx;
                this.Cb2079AddButton(canvas, garageSys.GetRimStyleDisplayName(rsIdx), rx, ry, 208.0, 28.0, rSel ? activeBg : btnBg, rSel ? cyan : white, 30, slot, rsIdx);
                if rSel { this.Cb2079AddOutline(canvas, rx, ry, 208.0, 28.0, 2.0, cyan); }
                rsIdx += 1;
            }
            curY += 118.0;
        }

        if hasWheelHw || hasSpinnerHw {
            curY = this.BuildTabStanceSpinnerSection(
                canvas, garageSys, vcVeh, slot, axlesUnlinked, editAxle, fSp, rSp, fSpSpd, rSpSpd, hasSpinnerHw, curY,
                btnBg, activeBg, cyan, yellow, white, muted
            );
            if isBeater && hasWheelHw {
                this.Cb2079AddButton(canvas, "RE-SUMMON WITH PHYSICS", 20.0, curY, 360.0, 30.0, activeBg, cyan, 26, slot, 0);
            }
        } else {
            this.Cb2079AddText(canvas, "Dual-Axle Camber, Offset & Ride Height work live on this chassis!", 20.0, curY + 12.0, 14, cyan);
        }
    } else if this.m_cb2079EcuTab == 2 {
        // TAB 2: BODY & AERO (Independent Front Splitter 0..4, Rear Spoiler 0..7, Paint, Lights/Underglow, Decals)
        let curPaint: Int32 = garageSys.GetTunePaint(veh, slot);
        let curSplitter: Int32 = garageSys.GetTuneFrontSplitter(veh, slot);
        let curSpoiler: Int32 = garageSys.GetTuneRearSpoiler(veh, slot);
        let curStockDecals: Bool = garageSys.GetTuneStockDecalsEnabled(veh, slot);
        let curDecalStyle: Int32 = isBeater ? stateSys.GetSlotDecalStyle(slot) : 0;
        let curDecalSize: Int32 = isBeater ? stateSys.GetSlotDecalSize(slot) : 0;
        let curDecalZone: Int32 = isBeater ? stateSys.GetSlotDecalZone(slot) : 0;
        let l0: Int32 = garageSys.GetTuneLightChannel(veh, slot, 0);
        let l1: Int32 = garageSys.GetTuneLightChannel(veh, slot, 1);
        let l2: Int32 = garageSys.GetTuneLightChannel(veh, slot, 2);
        let l3: Int32 = garageSys.GetTuneLightChannel(veh, slot, 3);
        let hasUgHw: Bool = garageSys.HasUnderglowHardware(veh);
        let hasAeroHw: Bool = IsDefined(vcVeh) && vcVeh.Cb2079HasAeroHardware();

        if this.m_cb2079EcuPopup == 0 {
            this.Cb2079AddText(canvas, "AERO, PAINT, DECALS & LIGHTING (PICKERS STAY OPEN)", 20.0, 118.0, 14, yellow);

            // Paint row
            this.Cb2079AddRect(canvas, 20.0, 140.0, 640.0, 38.0, panelBg);
            this.Cb2079AddText(canvas, "PAINT", 30.0, 149.0, 14, yellow);
            this.Cb2079AddRect(canvas, 170.0, 147.0, 32.0, 24.0, this.Cb2079ColorToHDR(garageSys.GetPaintPresetPrimaryColor(curPaint)));
            this.Cb2079AddRect(canvas, 202.0, 147.0, 16.0, 24.0, this.Cb2079ColorToHDR(garageSys.GetPaintPresetSecondaryColor(curPaint)));
            this.Cb2079AddOutline(canvas, 170.0, 147.0, 48.0, 24.0, 2.0, white);
            this.Cb2079AddText(canvas, garageSys.GetPaintPresetName(curPaint), 230.0, 149.0, 14, white);
            this.Cb2079AddButton(canvas, "OPEN >", 538.0, 145.0, 114.0, 28.0, btnBg, cyan, 14, 1, 0);

            // Front Splitter row (0..4 + [WELD] / [XMAS] badges)
            this.Cb2079AddRect(canvas, 20.0, 184.0, 640.0, 38.0, panelBg);
            this.Cb2079AddText(canvas, "FRONT SPLITTER", 30.0, 193.0, 14, yellow);
            let fSpLabel: String = hasAeroHw ? garageSys.GetFrontSplitterDisplayName(curSplitter) : "NO AERO HW";
            if hasAeroHw && curSplitter > 0 {
                if garageSys.GetTuneFrontSplitterWelded(veh, slot) { fSpLabel = fSpLabel + " [WELD]"; }
                if garageSys.GetTuneFrontSplitterXmas(veh, slot) { fSpLabel = fSpLabel + " [XMAS]"; }
            }
            this.Cb2079AddText(canvas, fSpLabel, 184.0, 193.0, 13, hasAeroHw ? white : muted);
            if hasAeroHw {
                this.Cb2079AddButton(canvas, "OPEN >", 538.0, 189.0, 114.0, 28.0, btnBg, cyan, 14, 12, 0);
            }

            // Rear Spoiler row (0..7 + [WELD] / [XMAS] / +STACK badges)
            this.Cb2079AddRect(canvas, 20.0, 228.0, 640.0, 38.0, panelBg);
            this.Cb2079AddText(canvas, "REAR SPOILER", 30.0, 237.0, 14, yellow);
            let rSlLabel: String = hasAeroHw ? garageSys.GetRearSpoilerDisplayName(curSpoiler) : "NO AERO HW";
            if hasAeroHw {
                let curDw0: Int32 = garageSys.GetTuneDoubleWingStyle(veh, slot);
                if curDw0 > 0 {
                    rSlLabel = rSlLabel + " +STK(+" + IntToString(garageSys.GetTuneDoubleWingHeightCm(veh, slot)) + "cm)";
                }
                if (curSpoiler > 0 || curDw0 > 0) && garageSys.GetTuneRearSpoilerWelded(veh, slot) { rSlLabel = rSlLabel + " [WELD]"; }
                if (curSpoiler > 0 || curDw0 > 0) && garageSys.GetTuneRearSpoilerXmas(veh, slot) { rSlLabel = rSlLabel + " [XMAS]"; }
                if IsDefined(veh) && IsDefined(veh.FindComponentByName(n"cb2079_xmas_hero_wrap_a")) && garageSys.GetTuneEvenMoreFestive(veh, slot) {
                    rSlLabel = rSlLabel + " [+FESTIVE]";
                }
            }
            this.Cb2079AddText(canvas, rSlLabel, 184.0, 237.0, 13, hasAeroHw ? white : muted);
            if hasAeroHw {
                this.Cb2079AddButton(canvas, "OPEN >", 538.0, 233.0, 114.0, 28.0, btnBg, cyan, 14, 13, 0);
            }

            // Decals row
            this.Cb2079AddRect(canvas, 20.0, 272.0, 640.0, 38.0, panelBg);
            this.Cb2079AddText(canvas, "DECALS", 30.0, 281.0, 14, yellow);
            let decalSummary: String = curStockDecals ? "STOCK ON" : "STOCK OFF";
            if isBeater {
                decalSummary = decalSummary + " | " + garageSys.GetDecalStyleName(curDecalStyle);
            }
            this.Cb2079AddText(canvas, decalSummary, 184.0, 281.0, 14, white);
            this.Cb2079AddButton(canvas, "OPEN >", 538.0, 277.0, 114.0, 28.0, btnBg, cyan, 14, 9, 0);

            // Independent Light Channels
            this.Cb2079AddText(canvas, "LIGHT CHANNELS & UNDERGLOW", 20.0, 322.0, 14, yellow);
            let chNames: array<String>;
            ArrayPush(chNames, "HEAD LIGHTS"); ArrayPush(chNames, "BRAKE LIGHTS"); ArrayPush(chNames, "INTERIOR"); ArrayPush(chNames, "UNDERGLOW");
            let chVals: array<Int32>;
            ArrayPush(chVals, l0); ArrayPush(chVals, l1); ArrayPush(chVals, l2); ArrayPush(chVals, l3);

            let ci: Int32 = 0;
            while ci < 4 {
                let ry: Float = 344.0 + Cast<Float>(ci) * 44.0;
                this.Cb2079AddRect(canvas, 20.0, ry, 640.0, 38.0, panelBg);
                this.Cb2079AddText(canvas, chNames[ci], 30.0, ry + 9.0, 14, cyan);
                this.Cb2079AddRect(canvas, 174.0, ry + 7.0, 36.0, 24.0, this.Cb2079ColorToHDR(garageSys.GetLightPresetColor(chVals[ci])));
                this.Cb2079AddOutline(canvas, 174.0, ry + 7.0, 36.0, 24.0, 2.0, white);
                let lName: String = garageSys.GetLightPresetName(chVals[ci]);
                if ci == 3 && !hasUgHw { lName = "NO UNDERGLOW HW"; }
                this.Cb2079AddText(canvas, lName, 222.0, ry + 9.0, 14, (ci == 3 && !hasUgHw) ? muted : white);
                this.Cb2079AddButton(canvas, "OPEN >", 538.0, ry + 5.0, 114.0, 28.0, btnBg, cyan, 14, 5 + ci, 0);
                ci += 1;
            }

            this.Cb2079AddButton(canvas, "REPAIR BODY (750 E$)", 20.0, 534.0, 314.0, 40.0, activeBg, white, 11, slot, 0);
            this.Cb2079AddButton(canvas, "RESPRAY HEAT-DROP (1000)", 346.0, 534.0, 314.0, 40.0, activeBg, yellow, 12, slot, 0);

            let hornSysTab2: ref<Edgerunners2079HornSystem> = Edgerunners2079HornSystem.Get(gi);
            this.BuildTabBodyHornSection(canvas, garageSys, hornSysTab2, veh, slot, panelBg, btnBg, activeBg, cyan, yellow, white, muted);
        } else {
            let pTitle: String = "SELECTOR";
            if this.m_cb2079EcuPopup == 1 { pTitle = "PAINT SWATCHES (LIVE)"; }
            else if this.m_cb2079EcuPopup == 12 { pTitle = "FRONT SPLITTER (LIVE ZERO-FLARE AERO)"; }
            else if this.m_cb2079EcuPopup == 13 { pTitle = "REAR SPOILER (LIVE ZERO-FLARE AERO)"; }
            else if this.m_cb2079EcuPopup == 5 { pTitle = "HEAD LIGHTS RGB"; }
            else if this.m_cb2079EcuPopup == 6 { pTitle = "BRAKE LIGHTS RGB"; }
            else if this.m_cb2079EcuPopup == 7 { pTitle = "INTERIOR LIGHTS RGB"; }
            else if this.m_cb2079EcuPopup == 8 { pTitle = hasUgHw ? "UNDERGLOW NEON RGB" : "UNDERGLOW (NO HW ON CHASSIS)"; }
            else if this.m_cb2079EcuPopup == 9 { pTitle = "DECALS & POSITIONING"; }

            this.Cb2079AddText(canvas, pTitle, 20.0, 124.0, 17, yellow);
            this.Cb2079AddButton(canvas, "[< BACK]", 520.0, 118.0, 140.0, 34.0, activeBg, white, 14, 0, 0);

            if this.m_cb2079EcuPopup == 1 {
                let pIdx: Int32 = 0;
                while pIdx <= 8 {
                    let col: Int32 = pIdx % 3;
                    let row: Int32 = pIdx / 3;
                    let sx: Float = 20.0 + Cast<Float>(col) * 216.0;
                    let sy: Float = 166.0 + Cast<Float>(row) * 136.0;
                    let cardBg: HDRColor = curPaint == pIdx ? activeBg : panelBg;
                    this.Cb2079AddButton(canvas, "", sx, sy, 208.0, 124.0, cardBg, white, 7, slot, pIdx);
                    this.Cb2079AddRect(canvas, sx + 8.0, sy + 8.0, 134.0, 68.0, this.Cb2079ColorToHDR(garageSys.GetPaintPresetPrimaryColor(pIdx)));
                    this.Cb2079AddRect(canvas, sx + 142.0, sy + 8.0, 58.0, 68.0, this.Cb2079ColorToHDR(garageSys.GetPaintPresetSecondaryColor(pIdx)));
                    this.Cb2079AddOutline(canvas, sx + 8.0, sy + 8.0, 192.0, 68.0, 2.0, white);
                    this.Cb2079AddText(canvas, garageSys.GetPaintPresetName(pIdx), sx + 8.0, sy + 88.0, 14, curPaint == pIdx ? cyan : white);
                    if curPaint == pIdx { this.Cb2079AddOutline(canvas, sx, sy, 208.0, 124.0, 3.0, cyan); }
                    pIdx += 1;
                }
            } else if this.m_cb2079EcuPopup == 12 {
                this.Cb2079RenderPopupFrontSplitter(canvas, garageSys, veh, slot, curSplitter, btnBg, activeBg, cyan, yellow, white);
            } else if this.m_cb2079EcuPopup == 13 {
                this.Cb2079RenderPopupRearSpoiler(canvas, garageSys, veh, slot, curSpoiler, btnBg, activeBg, panelBg, cyan, yellow, white);
            } else if this.m_cb2079EcuPopup >= 5 && this.m_cb2079EcuPopup <= 8 {
                let chId: Int32 = this.m_cb2079EcuPopup - 5;
                let curChVal: Int32 = garageSys.GetTuneLightChannel(veh, slot, chId);
                let lp: Int32 = 0;
                while lp <= 6 {
                    let col: Int32 = lp % 3;
                    let row: Int32 = lp / 3;
                    let sx: Float = 20.0 + Cast<Float>(col) * 216.0;
                    let sy: Float = 166.0 + Cast<Float>(row) * 130.0;
                    let isSel: Bool = curChVal == lp;
                    this.Cb2079AddButton(canvas, "", sx, sy, 208.0, 118.0, isSel ? activeBg : panelBg, white, 18, chId, lp);
                    this.Cb2079AddRect(canvas, sx + 8.0, sy + 8.0, 192.0, 62.0, this.Cb2079ColorToHDR(garageSys.GetLightPresetColor(lp)));
                    this.Cb2079AddOutline(canvas, sx + 8.0, sy + 8.0, 192.0, 62.0, 2.0, white);
                    this.Cb2079AddText(canvas, garageSys.GetLightPresetName(lp), sx + 8.0, sy + 82.0, 14, isSel ? cyan : white);
                    if isSel {
                        this.Cb2079AddOutline(canvas, sx, sy, 208.0, 118.0, 3.0, cyan);
                    }
                    lp += 1;
                }
            } else if this.m_cb2079EcuPopup == 9 {
                // Popup 9: DECALS (Stock toggle + Style/Size/Zone + 4 Clickable Stepped Sliders for U/V/N/Rot)
                this.Cb2079AddRect(canvas, 20.0, 162.0, 640.0, 42.0, panelBg);
                this.Cb2079AddText(canvas, "FACTORY STOCK DECALS", 30.0, 173.0, 15, yellow);
                let sdLabel: String = curStockDecals ? "STOCK: ON" : "STOCK: OFF";
                this.Cb2079AddButton(canvas, sdLabel, 474.0, 167.0, 178.0, 32.0, curStockDecals ? activeBg : btnBg, curStockDecals ? cyan : white, 19, slot, curStockDecals ? 0 : 1);

                if slot >= 1 && slot <= 4 {
                    this.Cb2079AddText(canvas, "CUSTOM RELIEF DECAL STYLE", 20.0, 212.0, 14, yellow);
                    let stLabels: array<String>;
                    ArrayPush(stLabels, "NONE");
                    ArrayPush(stLabels, "STRIPES");
                    ArrayPush(stLabels, "NUM 79");
                    ArrayPush(stLabels, "CYBER");
                    ArrayPush(stLabels, "SLASH");
                    let si: Int32 = 0;
                    while si <= 4 {
                        let bx: Float = 20.0 + Cast<Float>(si) * 129.0;
                        let isSel: Bool = curDecalStyle == si;
                        this.Cb2079AddButton(canvas, stLabels[si], bx, 232.0, 123.0, 34.0, isSel ? activeBg : btnBg, isSel ? cyan : white, 20, slot, si);
                        if isSel { this.Cb2079AddOutline(canvas, bx, 232.0, 123.0, 34.0, 2.0, cyan); }
                        si += 1;
                    }

                    // Size selector (SM=1, MD=0, LG=2)
                    this.Cb2079AddText(canvas, "SIZE", 20.0, 274.0, 14, yellow);
                    let szBtns: array<Int32>;
                    ArrayPush(szBtns, 1);
                    ArrayPush(szBtns, 0);
                    ArrayPush(szBtns, 2);
                    let szi: Int32 = 0;
                    while szi < 3 {
                        let sv: Int32 = szBtns[szi];
                        let bx2: Float = 20.0 + Cast<Float>(szi) * 216.0;
                        let isSel2: Bool = curDecalSize == sv;
                        this.Cb2079AddButton(canvas, garageSys.GetDecalSizeName(sv), bx2, 294.0, 208.0, 32.0, isSel2 ? activeBg : btnBg, isSel2 ? cyan : white, 21, slot, sv);
                        if isSel2 { this.Cb2079AddOutline(canvas, bx2, 294.0, 208.0, 32.0, 2.0, cyan); }
                        szi += 1;
                    }

                    // Zone selector (0=HOOD, 1=ROOF, 2=L-DOOR, 3=R-DOOR)
                    this.Cb2079AddText(canvas, "PANEL ZONE", 20.0, 334.0, 14, yellow);
                    let zi: Int32 = 0;
                    while zi <= 3 {
                        let bx3: Float = 20.0 + Cast<Float>(zi) * 162.0;
                        let isSel3: Bool = curDecalZone == zi;
                        this.Cb2079AddButton(canvas, garageSys.GetDecalZoneName(zi), bx3, 354.0, 154.0, 32.0, isSel3 ? activeBg : btnBg, isSel3 ? yellow : white, 22, slot, zi);
                        if isSel3 { this.Cb2079AddOutline(canvas, bx3, 354.0, 154.0, 32.0, 2.0, yellow); }
                        zi += 1;
                    }

                    // 4 Clickable Stepped Sliders for Decal U / V / N / Rotation
                    let uLim: Int32 = (curDecalZone >= 2) ? 7 : 6;
                    let vLim: Int32 = (curDecalZone >= 2) ? 4 : 5;
                    let dU: Int32 = stateSys.GetSlotDecalU(slot);
                    let dV: Int32 = stateSys.GetSlotDecalV(slot);
                    let dN: Int32 = stateSys.GetSlotDecalN(slot);
                    let dR: Int32 = stateSys.GetSlotDecalRot(slot);

                    this.Cb2079AddSteppedSliderRow(canvas, "U SLIDE (LATERAL)", IntToString(dU * 4) + " cm", 20.0, 398.0, 640.0, dU, -uLim, uLim, 1, 1, 23, 0, 37, 0, true);
                    this.Cb2079AddSteppedSliderRow(canvas, "V SLIDE (FORE/AFT)", IntToString(dV * 4) + " cm", 20.0, 464.0, 640.0, dV, -vLim, vLim, 1, 1, 23, 1, 37, 1, true);
                    this.Cb2079AddSteppedSliderRow(canvas, "N LIFT (FLUSHNESS)", IntToString(dN * 2) + " mm", 20.0, 530.0, 640.0, dN, -2, 4, 1, 1, 23, 2, 37, 2, true);
                    this.Cb2079AddSteppedSliderRow(canvas, "ROTATION (-180..+180)", IntToString(dR * 15) + " DEG", 20.0, 596.0, 640.0, dR, -12, 12, 2, 1, 23, 3, 37, 3, true);

                    this.Cb2079AddButton(canvas, "RESET DECAL POSITION", 20.0, 672.0, 300.0, 38.0, activeBg, yellow, 24, slot, 0);
                } else {
                    this.Cb2079AddText(canvas, "Custom 3D decal plates are available on Beaters 1-4.", 20.0, 224.0, 15, muted);
                }
            }
        }
    } else if this.m_cb2079EcuTab == 3 {
        // TAB 3: MODULAR PERFORMANCE PARTS (Unlocked on ALL cars: Beaters, Trophies, Pool 17..127 & Street!)
        let maxAllCost: Int32 = isRegistered ? garageSys.GetUpgradeAllSlotModularCost(slot) : 0;
        let anyBelowMax: Bool = false;
        let chkC: Int32 = 0;
        while chkC < 6 {
            if garageSys.GetTuneModularPart(veh, slot, chkC) < 3 { anyBelowMax = true; }
            chkC += 1;
        }
        let maxAllLabel: String = anyBelowMax
            ? (isRegistered ? ("[MAX ALL PARTS (" + IntToString(maxAllCost) + " E$)]") : "[MAX ALL PARTS (STREET LIVE TUNE)]")
            : "[ALL PARTS MAXED AT SUPERPRO]";
        this.Cb2079AddButton(canvas, maxAllLabel, 20.0, 124.0, 640.0, 38.0, anyBelowMax ? activeBg : panelBg, anyBelowMax ? yellow : cyan, 38, slot, 0);
        if anyBelowMax { this.Cb2079AddOutline(canvas, 20.0, 124.0, 640.0, 38.0, 2.0, yellow); }

        let cat: Int32 = 0;
        while cat < 6 {
            let col: Int32 = cat / 3;
            let row: Int32 = cat % 3;
            let cx: Float = 20.0 + Cast<Float>(col) * 326.0;
            let cy: Float = 176.0 + Cast<Float>(row) * 96.0;
            let lvl: Int32 = garageSys.GetTuneModularPart(veh, slot, cat);
            let cost: Int32 = isRegistered ? garageSys.GetModularUpgradeCost(cat, lvl) : 0;
            this.Cb2079AddText(canvas, this.Cb2079CategoryName(cat) + " - " + this.Cb2079StageLabel(lvl), cx, cy, 15, white);
            let btnTxt: String = lvl >= 3 ? "MAXED [SUPERPRO]" : (isRegistered ? ("INSTALL (" + IntToString(cost) + " E$)") : "UPGRADE STAGE (LIVE)");
            this.Cb2079AddButton(canvas, btnTxt, cx, cy + 24.0, 314.0, 36.0, lvl >= 3 ? panelBg : btnBg, cyan, 6, slot, cat);
            cat += 1;
        }
        let baseSpd: Int32 = isBeater ? (26 + slot * 4) : 60;
        let baseAcc: Int32 = isBeater ? (24 + slot * 4) : 58;
        let baseDrf: Int32 = isBeater ? (30 + slot * 3) : 56;
        let baseArm: Int32 = isBeater ? (22 + slot * 3) : 48;
        let pEng: Int32 = garageSys.GetTuneModularPart(veh, slot, 0);
        let pTrn: Int32 = garageSys.GetTuneModularPart(veh, slot, 1);
        let pNos: Int32 = garageSys.GetTuneModularPart(veh, slot, 2);
        let pSus: Int32 = garageSys.GetTuneModularPart(veh, slot, 3);
        let pBrk: Int32 = garageSys.GetTuneModularPart(veh, slot, 4);
        let pArm: Int32 = garageSys.GetTuneModularPart(veh, slot, 5);
        this.Cb2079AddStatBar(canvas, "TOP SPEED", Clamp(baseSpd + pEng * 12 + pTrn * 6 + pNos * 5, 0, 100), 20.0, 480.0, 310.0, cyan);
        this.Cb2079AddStatBar(canvas, "ACCEL", Clamp(baseAcc + pEng * 9 + pTrn * 8 + pNos * 7 + pBrk * 2, 0, 100), 350.0, 480.0, 310.0, yellow);
        this.Cb2079AddStatBar(canvas, "DRIFT", Clamp(baseDrf + pTrn * 9 + pSus * 9 + pBrk * 5, 0, 100), 20.0, 538.0, 310.0, this.Cb2079MakeColor(0.95, 0.25, 0.72, 1.0));
        this.Cb2079AddStatBar(canvas, "ARMOR", Clamp(baseArm + pArm * 18 + pBrk * 4, 0, 100), 350.0, 538.0, 310.0, this.Cb2079MakeColor(0.28, 0.95, 0.45, 1.0));
    } else {
        // TAB 4: NCPD RAP SHEET (compact 640px wide)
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

        if liveChase {
            this.Cb2079AddRect(canvas, 20.0, 122.0, 640.0, 38.0, this.Cb2079MakeColor(0.32, 0.08, 0.12, 0.96));
            this.Cb2079AddOutline(canvas, 20.0, 122.0, 640.0, 38.0, 2.0, crimson);
            this.Cb2079AddText(canvas, "! PURSUIT | COST $" + IntToString(pursuitSys.GetCostToState()) + " | BOUNTY $" + IntToString(pursuitSys.GetBounty()), 30.0, 132.0, 15, white);
        } else {
            this.Cb2079AddRect(canvas, 20.0, 122.0, 640.0, 38.0, cardBg);
            this.Cb2079AddRect(canvas, 20.0, 122.0, 640.0, 3.0, wColor);
            this.Cb2079AddText(canvas, "NCPD RAP SHEET  //  WARRANT:", 30.0, 132.0, 15, cyan);
            this.Cb2079AddRect(canvas, 394.0, 127.0, 256.0, 28.0, this.Cb2079MakeColor(0.13, 0.15, 0.22, 1.0));
            this.Cb2079AddOutline(canvas, 394.0, 127.0, 256.0, 28.0, 2.0, wColor);
            this.Cb2079AddText(canvas, wTitle, 404.0, 132.0, 14, wColor);
        }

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

        // Compact 2x3 KPI cards (3 * 208 + 2 * 8 = 640px)
        this.Cb2079AddRect(canvas, 20.0, 168.0, 208.0, 46.0, cardBg);
        this.Cb2079AddText(canvas, "PURSUITS (T/E/B)", 28.0, 173.0, 11, muted);
        this.Cb2079AddText(canvas, IntToString(kTot) + " | " + IntToString(kEsc) + "E/" + IntToString(kBst) + "B", 28.0, 190.0, 15, white);

        this.Cb2079AddRect(canvas, 236.0, 168.0, 208.0, 46.0, cardBg);
        this.Cb2079AddText(canvas, "COST TO STATE", 244.0, 173.0, 11, muted);
        this.Cb2079AddText(canvas, "$" + IntToString(kCost), 244.0, 190.0, 15, yellow);

        this.Cb2079AddRect(canvas, 452.0, 168.0, 208.0, 46.0, cardBg);
        this.Cb2079AddText(canvas, "LIFETIME BOUNTY", 460.0, 173.0, 11, muted);
        this.Cb2079AddText(canvas, "$" + IntToString(kBnt), 460.0, 190.0, 15, cyan);

        this.Cb2079AddRect(canvas, 20.0, 222.0, 208.0, 46.0, cardBg);
        this.Cb2079AddText(canvas, "TOP / LONGEST", 28.0, 227.0, 11, muted);
        this.Cb2079AddText(canvas, IntToString(kMph) + "MPH | " + this.Cb2079FormatMMSS(kLong), 28.0, 244.0, 14, cyan);

        this.Cb2079AddRect(canvas, 236.0, 222.0, 208.0, 46.0, cardBg);
        this.Cb2079AddText(canvas, "HEAT / ROADBLOCKS", 244.0, 227.0, 11, muted);
        this.Cb2079AddText(canvas, "x" + IntToString(kHeat) + " | RB " + IntToString(kRb), 244.0, 244.0, 14, yellow);

        this.Cb2079AddRect(canvas, 452.0, 222.0, 208.0, 46.0, cardBg);
        this.Cb2079AddText(canvas, "SPIKES (E/D/H)", 460.0, 227.0, 11, muted);
        this.Cb2079AddText(canvas, IntToString(kSpEvd) + "/" + IntToString(kSpDef) + "/" + IntToString(kSpHit), 460.0, 244.0, 14, amber);

        this.Cb2079AddText(canvas, "TRAFFIC VIOLATIONS (10 CATEGORIES)", 20.0, 278.0, 13, yellow);
        let vc: Int32 = 0;
        while vc < 10 {
            let vCol: Int32 = vc / 5;
            let vRow: Int32 = vc % 5;
            let vx: Float = 20.0 + Cast<Float>(vCol) * 324.0;
            let vy: Float = 298.0 + Cast<Float>(vRow) * 34.0;
            let vCnt: Int32 = stateSys.GetViolationCount(vc);
            let vFine: Int32 = stateSys.GetViolationTotalFine(vc);
            let hasAny: Bool = vCnt > 0 || (vc == 9 && (kSpDef > 0 || kSpHit > 0));

            this.Cb2079AddRect(canvas, vx, vy, 316.0, 30.0, rowBg);
            this.Cb2079AddRect(canvas, vx, vy, 3.0, 30.0, hasAny ? cyan : panelBg);
            let vLabel: String = vc == 9 ? "SPIKES (E/D/H)" : stateSys.GetViolationLabel(vc);
            let vCntStr: String = vc == 9
                ? (IntToString(kSpEvd) + "/" + IntToString(kSpDef) + "/" + IntToString(kSpHit))
                : ("x" + IntToString(vCnt));
            this.Cb2079AddText(canvas, vLabel, vx + 8.0, vy + 6.0, 12, hasAny ? white : dimRow);
            this.Cb2079AddText(canvas, vCntStr, vx + 174.0, vy + 6.0, 12, hasAny ? cyan : dimRow);
            this.Cb2079AddText(canvas, "$" + IntToString(vFine), vx + 240.0, vy + 6.0, 12, hasAny ? yellow : dimRow);
            vc += 1;
        }

        this.Cb2079AddText(canvas, "RECENT PURSUIT CASES", 20.0, 480.0, 13, yellow);
        this.Cb2079AddRect(canvas, 20.0, 500.0, 640.0, 22.0, panelBg);
        this.Cb2079AddText(canvas, "CASE", 26.0, 503.0, 11, muted);
        this.Cb2079AddText(canvas, "STATUS", 80.0, 503.0, 11, muted);
        this.Cb2079AddText(canvas, "HEAT", 160.0, 503.0, 11, muted);
        this.Cb2079AddText(canvas, "TIME", 210.0, 503.0, 11, muted);
        this.Cb2079AddText(canvas, "COST", 274.0, 503.0, 11, muted);
        this.Cb2079AddText(canvas, "BOUNTY", 358.0, 503.0, 11, muted);
        this.Cb2079AddText(canvas, "VEHICLE", 456.0, 503.0, 11, muted);

        let cr: Int32 = 0;
        while cr < 5 {
            let cy: Float = 528.0 + Cast<Float>(cr) * 42.0;
            let cMeta: Int32 = stateSys.GetPursuitCaseMeta(cr);
            let cOut: Int32 = Edgerunners2079StateSystem.UnpackCaseOutcome(cMeta);
            this.Cb2079AddRect(canvas, 20.0, cy, 640.0, 36.0, rowBg);
            if cOut > 0 {
                let cSeq: Int32 = Edgerunners2079StateSystem.UnpackCaseSeq(cMeta);
                let cHeat: Int32 = Edgerunners2079StateSystem.UnpackCaseHeat(cMeta);
                let cSlot: Int32 = Edgerunners2079StateSystem.UnpackCaseVehSlot(cMeta);
                let cDur: Int32 = stateSys.GetPursuitCaseDur(cr);
                let cCost: Int32 = stateSys.GetPursuitCaseCost(cr);
                let cBnt: Int32 = stateSys.GetPursuitCaseBounty(cr);
                let isEsc: Bool = cOut == 1;
                this.Cb2079AddRect(canvas, 20.0, cy, 3.0, 36.0, isEsc ? green : crimson);
                this.Cb2079AddText(canvas, "#" + IntToString(cSeq), 26.0, cy + 9.0, 13, white);
                this.Cb2079AddText(canvas, isEsc ? "ESCAPED" : "BUSTED", 80.0, cy + 9.0, 13, isEsc ? green : crimson);
                this.Cb2079AddText(canvas, "x" + IntToString(cHeat), 160.0, cy + 9.0, 13, yellow);
                this.Cb2079AddText(canvas, this.Cb2079FormatMMSS(cDur), 210.0, cy + 9.0, 13, white);
                this.Cb2079AddText(canvas, "$" + IntToString(cCost), 274.0, cy + 9.0, 13, white);
                this.Cb2079AddText(canvas, "$" + IntToString(cBnt), 358.0, cy + 9.0, 13, yellow);
                this.Cb2079AddText(canvas, stateSys.GetShortVehicleLabelForSlot(cSlot), 456.0, cy + 9.0, 13, white);
            } else {
                this.Cb2079AddText(canvas, "--   NO CASE FILED   --", 26.0, cy + 9.0, 13, dimRow);
            }
            cr += 1;
        }
    }

    // Footer Toast
    let toast: String = this.m_cb2079WalkMode
        ? "WALK MODE: WASD + MOUSE TO INSPECT CAR. [TAB]/[R] CURSOR, [ESC] CLOSE."
        : (NotEquals(this.m_cb2079EcuToast, "")
            ? this.m_cb2079EcuToast
            : "CONNECTED TO ECU. [TAB] WALK AROUND CAR. [ESC] DISCONNECT.");
    this.Cb2079AddText(canvas, toast, 20.0, 836.0, 14, this.m_cb2079WalkMode ? cyan : yellow);
}

@addMethod(ShardNotificationController)
private func Cb2079RenderPopupFrontSplitter(
    canvas: ref<inkCanvas>,
    garageSys: ref<Edgerunners2079GarageTuningSystem>,
    veh: ref<VehicleObject>,
    slot: Int32,
    curSplitter: Int32,
    btnBg: HDRColor,
    activeBg: HDRColor,
    cyan: HDRColor,
    yellow: HDRColor,
    white: HDRColor
) -> Void {
    let spK: Int32 = 0;
    while spK <= 7 {
        let sCol: Int32 = spK % 2;
        let sRow: Int32 = spK / 2;
        let kx: Float = 20.0 + Cast<Float>(sCol) * 326.0;
        let ky: Float = 164.0 + Cast<Float>(sRow) * 52.0;
        let isSel: Bool = curSplitter == spK;
        this.Cb2079AddButton(canvas, "[" + IntToString(spK) + "] " + garageSys.GetFrontSplitterDisplayName(spK), kx, ky, 314.0, 44.0, isSel ? activeBg : btnBg, isSel ? cyan : white, 46, slot, spK);
        if isSel { this.Cb2079AddOutline(canvas, kx, ky, 314.0, 44.0, 2.0, cyan); }
        spK += 1;
    }
    this.Cb2079AddText(canvas, "AERO STYLING (INDEPENDENT - STACKABLE)", 20.0, 392.0, 14, yellow);
    let fWeldOn: Bool = garageSys.GetTuneFrontSplitterWelded(veh, slot);
    let fXmasOn: Bool = garageSys.GetTuneFrontSplitterXmas(veh, slot);
    this.Cb2079AddButton(canvas, fWeldOn ? "[X] WELDED SEAMS (ON)" : "[ ] WELDED SEAMS (OFF)", 20.0, 422.0, 312.0, 44.0, fWeldOn ? activeBg : btnBg, fWeldOn ? yellow : white, 48, slot, fWeldOn ? 0 : 1);
    if fWeldOn { this.Cb2079AddOutline(canvas, 20.0, 422.0, 312.0, 44.0, 2.0, yellow); }
    this.Cb2079AddButton(canvas, fXmasOn ? "[X] XMAS LIGHTS (ON)" : "[ ] XMAS LIGHTS (OFF)", 348.0, 422.0, 312.0, 44.0, fXmasOn ? activeBg : btnBg, fXmasOn ? cyan : white, 49, slot, fXmasOn ? 0 : 1);
    if fXmasOn { this.Cb2079AddOutline(canvas, 348.0, 422.0, 312.0, 44.0, 2.0, cyan); }
}

@addMethod(ShardNotificationController)
private func Cb2079RenderPopupRearSpoiler(
    canvas: ref<inkCanvas>,
    garageSys: ref<Edgerunners2079GarageTuningSystem>,
    veh: ref<VehicleObject>,
    slot: Int32,
    curSpoiler: Int32,
    btnBg: HDRColor,
    activeBg: HDRColor,
    panelBg: HDRColor,
    cyan: HDRColor,
    yellow: HDRColor,
    white: HDRColor
) -> Void {
    let slK: Int32 = 0;
    while slK <= 9 {
        let rCol: Int32 = slK % 2;
        let rRow: Int32 = slK / 2;
        let kx2: Float = 20.0 + Cast<Float>(rCol) * 326.0;
        let ky2: Float = 160.0 + Cast<Float>(rRow) * 46.0;
        let isSel2: Bool = curSpoiler == slK;
        this.Cb2079AddButton(canvas, "[" + IntToString(slK) + "] " + garageSys.GetRearSpoilerDisplayName(slK), kx2, ky2, 314.0, 40.0, isSel2 ? activeBg : btnBg, isSel2 ? cyan : white, 47, slot, slK);
        if isSel2 { this.Cb2079AddOutline(canvas, kx2, ky2, 314.0, 40.0, 2.0, cyan); }
        slK += 1;
    }
    this.Cb2079AddText(canvas, "REAR AERO STYLING (INDEPENDENT)", 20.0, 408.0, 13, yellow);
    let rWeldOn: Bool = garageSys.GetTuneRearSpoilerWelded(veh, slot);
    let rXmasOn: Bool = garageSys.GetTuneRearSpoilerXmas(veh, slot);
    let hasHeroWrap: Bool = IsDefined(veh) && IsDefined(veh.FindComponentByName(n"cb2079_xmas_hero_wrap_a"));
    if hasHeroWrap {
        let festiveOn: Bool = garageSys.GetTuneEvenMoreFestive(veh, slot);
        this.Cb2079AddButton(canvas, rWeldOn ? "[X] WELDED" : "[ ] WELDED", 20.0, 434.0, 198.0, 42.0, rWeldOn ? activeBg : btnBg, rWeldOn ? yellow : white, 50, slot, rWeldOn ? 0 : 1);
        if rWeldOn { this.Cb2079AddOutline(canvas, 20.0, 434.0, 198.0, 42.0, 2.0, yellow); }
        this.Cb2079AddButton(canvas, rXmasOn ? "[X] XMAS LIGHTS" : "[ ] XMAS LIGHTS", 226.0, 434.0, 206.0, 42.0, rXmasOn ? activeBg : btnBg, rXmasOn ? cyan : white, 51, slot, rXmasOn ? 0 : 1);
        if rXmasOn { this.Cb2079AddOutline(canvas, 226.0, 434.0, 206.0, 42.0, 2.0, cyan); }
        this.Cb2079AddButton(canvas, festiveOn ? "[X] EVEN MORE FESTIVE" : "[ ] EVEN MORE FESTIVE", 440.0, 434.0, 220.0, 42.0, festiveOn ? activeBg : btnBg, festiveOn ? yellow : white, 55, slot, festiveOn ? 0 : 1);
        if festiveOn { this.Cb2079AddOutline(canvas, 440.0, 434.0, 220.0, 42.0, 2.0, yellow); }
    } else {
        this.Cb2079AddButton(canvas, rWeldOn ? "[X] WELDED (ON)" : "[ ] WELDED (OFF)", 20.0, 434.0, 312.0, 42.0, rWeldOn ? activeBg : btnBg, rWeldOn ? yellow : white, 50, slot, rWeldOn ? 0 : 1);
        if rWeldOn { this.Cb2079AddOutline(canvas, 20.0, 434.0, 312.0, 42.0, 2.0, yellow); }
        this.Cb2079AddButton(canvas, rXmasOn ? "[X] XMAS LIGHTS (ON)" : "[ ] XMAS LIGHTS (OFF)", 348.0, 434.0, 312.0, 42.0, rXmasOn ? activeBg : btnBg, rXmasOn ? cyan : white, 51, slot, rXmasOn ? 0 : 1);
        if rXmasOn { this.Cb2079AddOutline(canvas, 348.0, 434.0, 312.0, 42.0, 2.0, cyan); }
    }

    let curDw: Int32 = garageSys.GetTuneDoubleWingStyle(veh, slot);
    let curDwH: Int32 = garageSys.GetTuneDoubleWingHeightCm(veh, slot);
    this.Cb2079AddText(canvas, "STACKED UPPER WING (DOUBLE REAR WING)", 20.0, 492.0, 13, yellow);
    let dwK: Int32 = 0;
    while dwK <= 5 {
        let dwX: Float = 20.0 + Cast<Float>(dwK) * 107.0;
        let dwSel: Bool = curDw == dwK;
        this.Cb2079AddButton(canvas, garageSys.GetDoubleWingDisplayName(dwK), dwX, 518.0, 102.0, 38.0, dwSel ? activeBg : btnBg, dwSel ? cyan : white, 52, slot, dwK);
        if dwSel { this.Cb2079AddOutline(canvas, dwX, 518.0, 102.0, 38.0, 2.0, cyan); }
        dwK += 1;
    }

    this.Cb2079AddText(canvas, "STACK HEIGHT: +" + IntToString(curDwH) + " CM  (+20..+100 CM)", 20.0, 574.0, 13, yellow);
    this.Cb2079AddButton(canvas, "-10", 20.0, 598.0, 56.0, 38.0, btnBg, white, 53, slot, -10);
    this.Cb2079AddButton(canvas, "-5", 80.0, 598.0, 48.0, 38.0, btnBg, white, 53, slot, -5);
    let hStep: Int32 = 0;
    while hStep < 9 {
        let hVal: Int32 = 20 + hStep * 10;
        let hx: Float = 136.0 + Cast<Float>(hStep) * 45.0;
        let hSel: Bool = curDwH >= hVal && curDwH < (hVal + 10);
        this.Cb2079AddButton(canvas, IntToString(hVal), hx, 598.0, 41.0, 38.0, hSel ? activeBg : panelBg, hSel ? cyan : white, 54, slot, hVal);
        if hSel { this.Cb2079AddOutline(canvas, hx, 598.0, 41.0, 38.0, 2.0, cyan); }
        hStep += 1;
    }
    this.Cb2079AddButton(canvas, "+5", 548.0, 598.0, 48.0, 38.0, btnBg, white, 53, slot, 5);
    this.Cb2079AddButton(canvas, "+10", 600.0, 598.0, 60.0, 38.0, btnBg, white, 53, slot, 10);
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
    let isRegistered: Bool = slot >= 0 && slot <= Cb2079Facts.MaxSlot();
    let axlesUnlinked: Bool = IsDefined(garageSys) && garageSys.GetTuneAxlesUnlinked(veh, slot);
    let editAxle: Int32 = axlesUnlinked ? Clamp(this.m_cb2079EditAxle, 0, 1) : 0;

    switch actionType {
        case 1:
            this.m_cb2079EcuTab = Clamp(paramA, 0, 4);
            this.m_cb2079EcuPopup = 0;
            break;
        case 2:
            this.Cb2079CloseEcuModal();
            return true;
        case 3:
            if IsDefined(driftSys) {
                let nowDrift: Bool = false;
                if paramA == 1 {
                    nowDrift = driftSys.ApplyDriveModePresetForVehicle(veh, slot, true);
                } else if paramA == 2 {
                    nowDrift = driftSys.ApplyDriveModePresetForVehicle(veh, slot, false);
                } else {
                    nowDrift = driftSys.ToggleDriftMode();
                }
                this.m_cb2079EcuToast = nowDrift ? "PRESET: CARBON DRIFT (DRIFT +3 / AERO -1)" : "PRESET: APEX GRIP (DRIFT -3 / AERO +2)";
            }
            break;
        case 4:
            if IsDefined(garageSys) {
                let curSl: Int32 = garageSys.GetTuneHandlingSlider(veh, slot, paramA);
                let newVal: Int32 = Clamp(curSl + paramB, -5, 5);
                garageSys.SetTuneHandlingSlider(veh, slot, paramA, newVal);
                this.m_cb2079EcuToast = "ECU SLIDER UPDATED TO " + (newVal > 0 ? ("+" + IntToString(newVal)) : IntToString(newVal));
            }
            break;
        case 5:
            if IsDefined(garageSys) {
                garageSys.SetTuneHandlingSlider(veh, slot, 0, 0);
                garageSys.SetTuneHandlingSlider(veh, slot, 2, 0);
                this.m_cb2079EcuToast = "ECU HANDLING MAP RESET TO STOCK (0 / 0)";
            }
            break;
        case 6:
            if isRegistered && IsDefined(garageSys) && garageSys.UpgradeSlotModularPart(slot, paramB) {
                this.m_cb2079EcuToast = "INSTALLED " + this.Cb2079CategoryName(paramB) + " ON SLOT #" + IntToString(slot);
            } else if !isRegistered && IsDefined(garageSys) && IsDefined(veh) {
                let curP: Int32 = garageSys.GetTuneModularPart(veh, -1, paramB);
                if curP < 3 {
                    garageSys.SetTuneModularPart(veh, -1, paramB, curP + 1);
                    this.m_cb2079EcuToast = "STREET LIVE UPGRADE: " + this.Cb2079CategoryName(paramB) + " -> " + this.Cb2079StageLabel(curP + 1);
                } else {
                    this.m_cb2079EcuToast = this.Cb2079CategoryName(paramB) + " ALREADY MAXED [SUPERPRO]";
                }
            } else {
                this.m_cb2079EcuToast = "UPGRADE BLOCKED (INSUFFICIENT EDDIES, MAXED, OR SLOT LOST)";
            }
            break;
        case 7:
            if IsDefined(garageSys) {
                garageSys.SetTunePaint(veh, slot, paramB);
                this.m_cb2079EcuToast = "APPLIED CRYSTALCOAT PAINT #" + IntToString(paramB);
            }
            break;
        case 8:
            if IsDefined(garageSys) {
                let curC: Int32 = editAxle == 1 ? garageSys.GetTuneRearCamber(veh, slot) : garageSys.GetTuneFrontCamber(veh, slot);
                let nextC: Int32 = curC == 0 ? -5 : (curC == -5 ? -10 : (curC == -10 ? -20 : 0));
                garageSys.SetTuneCamber(veh, slot, editAxle, nextC);
                this.m_cb2079EcuToast = "CAMBER: " + garageSys.GetCamberDisplayName(nextC);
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
                let okS13: Bool = axlesUnlinked
                    ? garageSys.SetSlotAxleStancePreset(veh, slot, editAxle, nextS)
                    : garageSys.SetSlotStancePreset(slot, nextS);
                if okS13 {
                    this.m_cb2079EcuToast = "RIDE HEIGHT STANCE: " + garageSys.GetStanceDisplayName(nextS) + " (AUTO-CAMBER PAIRED)";
                } else {
                    this.m_cb2079EcuToast = "STANCE CHANGE BLOCKED (SLOT LOST OR IMPOUNDED)";
                }
            }
            break;
        case 14:
            this.m_cb2079EcuPopup = Clamp(paramA, 0, 13);
            break;
        case 15:
            if IsDefined(garageSys) {
                let cVal: Int32 = Clamp(paramB, -30, 30);
                garageSys.SetTuneCamber(veh, slot, editAxle, cVal);
                this.m_cb2079EcuToast = "CAMBER: " + garageSys.GetCamberDisplayName(cVal);
            }
            this.m_cb2079EcuPopup = 0;
            break;
        case 16:
            if slot >= 1 && slot <= 4 && IsDefined(garageSys) {
                let sVal: Int32 = Clamp(paramB, 0, 2);
                let okS16: Bool = axlesUnlinked
                    ? garageSys.SetSlotAxleStancePreset(veh, slot, editAxle, sVal)
                    : garageSys.SetSlotStancePreset(slot, sVal);
                if okS16 {
                    this.m_cb2079EcuToast = "STANCE: " + garageSys.GetStanceDisplayName(sVal);
                } else {
                    this.m_cb2079EcuToast = "STANCE CHANGE BLOCKED";
                }
            }
            break;
        case 17:
            if isRegistered && IsDefined(garageSys) {
                let kVal: Int32 = Clamp(paramB, 0, garageSys.GetBodykitMaxIndex(slot));
                garageSys.SetSlotBodykitPreset(slot, kVal);
                this.m_cb2079EcuToast = "BODYKIT: " + garageSys.GetBodykitDisplayName(slot, kVal);
            }
            break;
        case 18:
            if IsDefined(garageSys) {
                let lVal: Int32 = Clamp(paramB, 0, 6);
                garageSys.SetTuneLightChannel(veh, slot, paramA, lVal);
                this.m_cb2079EcuToast = "LIGHT CH #" + IntToString(paramA) + ": " + garageSys.GetLightPresetName(lVal);
            }
            break;
        case 19:
            if IsDefined(garageSys) {
                let enableSd: Bool = paramB != 0;
                garageSys.SetTuneStockDecalsEnabled(veh, slot, enableSd);
                this.m_cb2079EcuToast = enableSd ? "STOCK DECALS: ON" : "STOCK DECALS: OFF";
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
            if IsDefined(garageSys) {
                let wsVal: Int32 = Clamp(paramB, 0, 4);
                if garageSys.SetTuneAxleWheelSize(veh, slot, editAxle, wsVal) {
                    let effWs: Int32 = garageSys.GetEffectiveAxleWheelSize(veh, slot, editAxle);
                    if effWs == wsVal {
                        this.m_cb2079EcuToast = "WHEEL SIZE: " + garageSys.GetWheelSizeDisplayName(effWs);
                    } else {
                        this.m_cb2079EcuToast = "WHEEL SIZE UNAVAILABLE ON THIS CHASSIS (KEPT " + garageSys.GetWheelSizeDisplayName(effWs) + ")";
                    }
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
            if IsDefined(garageSys) {
                let curOff: Int32 = editAxle == 1 ? garageSys.GetTuneRearOffset(veh, slot) : garageSys.GetTuneFrontOffset(veh, slot);
                let nextOff: Int32 = Clamp(curOff + paramB, -10, 40);
                garageSys.SetTuneOffset(veh, slot, editAxle, nextOff);
                this.m_cb2079EcuToast = "WHEEL OFFSET: " + garageSys.GetWheelOffsetDisplayName(nextOff);
            }
            break;
        case 28:
            if IsDefined(garageSys) {
                garageSys.SetTuneOffset(veh, slot, editAxle, 0);
                this.m_cb2079EcuToast = "WHEEL OFFSET RESET: 0mm (STOCK)";
            }
            break;
        case 29:
            if IsDefined(garageSys) {
                let swVal: Int32 = Clamp(paramB, 0, 3);
                if garageSys.SetTuneAxleTireSidewall(veh, slot, editAxle, swVal) {
                    let effSw: Int32 = garageSys.GetEffectiveAxleTireSidewall(veh, slot, editAxle);
                    if effSw == swVal {
                        this.m_cb2079EcuToast = "TIRE SIDEWALL: " + garageSys.GetTireSidewallDisplayName(effSw);
                    } else {
                        this.m_cb2079EcuToast = "TIRE SIDEWALL UNAVAILABLE ON THIS CHASSIS (KEPT " + garageSys.GetTireSidewallDisplayName(effSw) + ")";
                    }
                }
            }
            break;
        case 30:
            if IsDefined(garageSys) {
                let rsVal: Int32 = Clamp(paramB, 0, 8);
                if garageSys.SetTuneAxleRimStyle(veh, slot, editAxle, rsVal) {
                    let effRs: Int32 = garageSys.GetEffectiveAxleRimStyle(veh, slot, editAxle);
                    if effRs == rsVal || (rsVal == 0 && effRs == 0) {
                        this.m_cb2079EcuToast = "WHEEL STYLE: " + garageSys.GetRimStyleDisplayName(effRs);
                    } else {
                        this.m_cb2079EcuToast = "WHEEL STYLE UNAVAILABLE ON THIS CHASSIS (KEPT " + garageSys.GetRimStyleDisplayName(effRs) + ")";
                    }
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
        case 34:
            if IsDefined(garageSys) {
                let directVal: Int32 = Clamp(paramB, -5, 5);
                garageSys.SetTuneHandlingSlider(veh, slot, paramA, directVal);
                this.m_cb2079EcuToast = "ECU SLIDER SET TO " + (directVal > 0 ? ("+" + IntToString(directVal)) : IntToString(directVal));
            }
            break;
        case 35:
            if IsDefined(garageSys) {
                let curC: Int32 = editAxle == 1 ? garageSys.GetTuneRearCamber(veh, slot) : garageSys.GetTuneFrontCamber(veh, slot);
                let nextDeg: Int32 = Clamp(curC + paramB, -30, 30);
                garageSys.SetTuneCamber(veh, slot, editAxle, nextDeg);
                this.m_cb2079EcuToast = "CAMBER: " + garageSys.GetCamberDisplayName(nextDeg);
            }
            break;
        case 36:
            if IsDefined(garageSys) {
                let dirOff: Int32 = Clamp(paramB, -10, 40);
                garageSys.SetTuneOffset(veh, slot, editAxle, dirOff);
                this.m_cb2079EcuToast = "WHEEL OFFSET: " + garageSys.GetWheelOffsetDisplayName(dirOff);
            }
            break;
        case 37:
            if slot >= 1 && slot <= 4 && IsDefined(garageSys) {
                garageSys.SetSlotDecalAxis(slot, paramA, paramB);
                this.m_cb2079EcuToast = "DECAL POSITION UPDATED LIVE";
            }
            break;
        case 38:
            if isRegistered && IsDefined(garageSys) && garageSys.UpgradeAllSlotModularParts(slot) {
                this.m_cb2079EcuToast = "ALL PARTS MAXED AT SUPERPRO ON SLOT #" + IntToString(slot);
            } else if !isRegistered && IsDefined(garageSys) && garageSys.MaxAllPartsForVehicle(veh, -1) {
                this.m_cb2079EcuToast = "ALL STREET PARTS MAXED AT SUPERPRO (LIVE)";
            } else {
                this.m_cb2079EcuToast = "MAX ALL BLOCKED (INSUFFICIENT EDDIES, ALREADY MAXED, OR SLOT LOST)";
            }
            break;
        case 39:
            if IsDefined(garageSys) {
                let curRh: Int32 = editAxle == 1 ? garageSys.GetTuneRearRideHeight(veh, slot) : garageSys.GetTuneFrontRideHeight(veh, slot);
                let nextRh: Int32 = Clamp(curRh + paramB, -25, 50);
                garageSys.SetTuneRideHeight(veh, slot, editAxle, nextRh);
                this.m_cb2079EcuToast = "RIDE HEIGHT: " + garageSys.GetRideHeightDisplayName(nextRh);
            }
            break;
        case 40:
            if IsDefined(garageSys) {
                let dirRh: Int32 = Clamp(paramB, -25, 50);
                garageSys.SetTuneRideHeight(veh, slot, editAxle, dirRh);
                this.m_cb2079EcuToast = "RIDE HEIGHT: " + garageSys.GetRideHeightDisplayName(dirRh);
            }
            break;
        case 41:
            if IsDefined(garageSys) {
                let spVal: Int32 = Clamp(paramB, 0, 6);
                if garageSys.SetTuneAxleSpinnerStyle(veh, slot, editAxle, spVal) {
                    this.m_cb2079EcuToast = "SPINNER OVERLAY: " + garageSys.GetSpinnerStyleDisplayName(spVal);
                }
            }
            break;
        case 42:
            if IsDefined(garageSys) {
                let curSpd: Int32 = editAxle == 1 ? garageSys.GetTuneRearSpinnerSpeedPct(veh, slot) : garageSys.GetTuneFrontSpinnerSpeedPct(veh, slot);
                let nextSpd: Int32 = Clamp(curSpd + paramB, -300, 300);
                garageSys.SetTuneAxleSpinnerSpeedPct(veh, slot, editAxle, nextSpd);
                this.m_cb2079EcuToast = "SPINNER SPEED: " + (nextSpd > 0 ? ("+" + IntToString(nextSpd) + "% FWD") : (nextSpd < 0 ? (IntToString(nextSpd) + "% REV") : "0% STOP"));
            }
            break;
        case 43:
            if IsDefined(garageSys) {
                let dirSpd: Int32 = Clamp(paramB, -300, 300);
                garageSys.SetTuneAxleSpinnerSpeedPct(veh, slot, editAxle, dirSpd);
                this.m_cb2079EcuToast = "SPINNER SPEED: " + (dirSpd > 0 ? ("+" + IntToString(dirSpd) + "% FWD") : (dirSpd < 0 ? (IntToString(dirSpd) + "% REV") : "0% STOP"));
            }
            break;
        case 44:
            if IsDefined(garageSys) {
                let wantUnlink: Bool = paramB != 0;
                garageSys.SetTuneAxlesUnlinked(veh, slot, wantUnlink);
                this.m_cb2079EcuToast = wantUnlink ? "AXLES UNLINKED: FULL FRONT & REAR STANCE + WHEELS" : "AXLES LINKED: SYNCED FRONT & REAR";
            }
            break;
        case 45:
            this.m_cb2079EditAxle = Clamp(paramA, 0, 1);
            this.m_cb2079EcuToast = this.m_cb2079EditAxle == 1 ? "EDITING: REAR AXLE" : "EDITING: FRONT AXLE";
            break;
        case 46:
            if IsDefined(garageSys) {
                let spIdx2: Int32 = Clamp(paramB, 0, 7);
                garageSys.SetTuneFrontSplitter(veh, slot, spIdx2);
                this.m_cb2079EcuToast = "FRONT SPLITTER: " + garageSys.GetFrontSplitterDisplayName(spIdx2);
            }
            break;
        case 47:
            if IsDefined(garageSys) {
                let slIdx2: Int32 = Clamp(paramB, 0, 9);
                garageSys.SetTuneRearSpoiler(veh, slot, slIdx2);
                this.m_cb2079EcuToast = "REAR SPOILER: " + garageSys.GetRearSpoilerDisplayName(slIdx2);
            }
            break;
        case 48:
            if IsDefined(garageSys) {
                let en48: Bool = paramB != 0;
                garageSys.SetTuneFrontSplitterWelded(veh, slot, en48);
                this.m_cb2079EcuToast = en48 ? "FRONT SPLITTER: [WELDED] ON" : "FRONT SPLITTER: [WELDED] OFF";
            }
            break;
        case 49:
            if IsDefined(garageSys) {
                let en49: Bool = paramB != 0;
                garageSys.SetTuneFrontSplitterXmas(veh, slot, en49);
                this.m_cb2079EcuToast = en49 ? "FRONT SPLITTER: [XMAS LIGHTS] ON" : "FRONT SPLITTER: [XMAS LIGHTS] OFF";
            }
            break;
        case 50:
            if IsDefined(garageSys) {
                let en50: Bool = paramB != 0;
                garageSys.SetTuneRearSpoilerWelded(veh, slot, en50);
                this.m_cb2079EcuToast = en50 ? "REAR SPOILER: [WELDED] ON" : "REAR SPOILER: [WELDED] OFF";
            }
            break;
        case 51:
            if IsDefined(garageSys) {
                let en51: Bool = paramB != 0;
                garageSys.SetTuneRearSpoilerXmas(veh, slot, en51);
                this.m_cb2079EcuToast = en51 ? "REAR SPOILER: [XMAS LIGHTS] ON" : "REAR SPOILER: [XMAS LIGHTS] OFF";
            }
            break;
        case 52:
            if IsDefined(garageSys) {
                let dwStyle: Int32 = Clamp(paramB, 0, 5);
                garageSys.SetTuneDoubleWingStyle(veh, slot, dwStyle);
                this.m_cb2079EcuToast = "STACKED UPPER WING: " + garageSys.GetDoubleWingDisplayName(dwStyle);
            }
            break;
        case 53:
            if IsDefined(garageSys) {
                let curH: Int32 = garageSys.GetTuneDoubleWingHeightCm(veh, slot);
                let nextH: Int32 = Clamp(curH + paramB, 20, 100);
                garageSys.SetTuneDoubleWingHeightCm(veh, slot, nextH);
                this.m_cb2079EcuToast = "STACK HEIGHT: +" + IntToString(nextH) + " CM";
            }
            break;
        case 54:
            if IsDefined(garageSys) {
                let directH: Int32 = Clamp(paramB, 20, 100);
                garageSys.SetTuneDoubleWingHeightCm(veh, slot, directH);
                this.m_cb2079EcuToast = "STACK HEIGHT: +" + IntToString(directH) + " CM";
            }
            break;
        case 55:
            if IsDefined(garageSys) {
                let en55: Bool = paramB != 0;
                garageSys.SetTuneEvenMoreFestive(veh, slot, en55);
                this.m_cb2079EcuToast = en55 ? "HERO WRAP: [EVEN MORE FESTIVE] ON" : "HERO WRAP: [EVEN MORE FESTIVE] OFF";
            }
            break;
        case 56:
            if IsDefined(stateSys) {
                let nextUnlNos: Bool = !stateSys.IsUnlimitedNosEnabled();
                stateSys.SetUnlimitedNosEnabled(nextUnlNos);
                this.m_cb2079EcuToast = nextUnlNos ? "UNLIMITED NOS: ON (ZERO DRAIN ON BOOST & PURGE)" : "UNLIMITED NOS: OFF (10s FULL-TANK BURN & REGEN)";
            }
            break;
        case 57:
            if IsDefined(garageSys) {
                let hVal: Int32 = Clamp(paramB, 1, 4);
                garageSys.SetTuneHorn(veh, slot, hVal);
                let hornSys57: ref<Edgerunners2079HornSystem> = Edgerunners2079HornSystem.Get(gi);
                if IsDefined(hornSys57) {
                    hornSys57.StopEcuHornPreview();
                    this.m_cb2079EcuToast = "HORN SET TO: " + hornSys57.GetHornDisplayName(hVal);
                } else {
                    this.m_cb2079EcuToast = "HORN UPDATED";
                }
            }
            break;
        case 58:
            let hornSys58: ref<Edgerunners2079HornSystem> = Edgerunners2079HornSystem.Get(gi);
            if IsDefined(hornSys58) && IsDefined(veh) {
                let playedHorn: Int32 = hornSys58.TriggerEcuHornPreview(veh, slot);
                this.m_cb2079EcuToast = "TESTING HORN: " + hornSys58.GetHornDisplayName(playedHorn);
            } else {
                this.m_cb2079EcuToast = "HORN TEST UNAVAILABLE (NO TARGET VEHICLE)";
            }
            break;
        case 59:
            let wantWalk59: Bool = paramA == 1 ? true : (paramA == 2 ? false : !this.m_cb2079WalkMode);
            this.Cb2079SetWalkMode(wantWalk59);
            return true;
        default:
            return false;
    }

    this.Cb2079RenderEcuConsole();
    return true;
}

@addMethod(ShardNotificationController)
protected cb func OnCb2079EcuButtonRelease(evt: ref<inkPointerEvent>) -> Bool {
    if !this.m_cb2079EcuActive || this.m_cb2079WalkMode || !IsDefined(evt) || evt.IsHandled() {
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
        this.m_cb2079WalkMode = false;
        this.m_cb2079WalkToggleEngTime = 0.0;
        this.m_cb2079InputRegistered = false;
        this.m_cb2079EcuTab = 0;
        this.m_cb2079EcuPopup = 0;
        this.m_cb2079EditAxle = 0;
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

@addMethod(ShardNotificationController)
protected cb func OnAction(action: ListenerAction, consumer: ListenerActionConsumer) -> Bool {
    if this.m_cb2079AbortedNullData || !this.m_cb2079EcuActive {
        return false;
    }
    if ListenerAction.IsButtonJustPressed(action) || Equals(ListenerAction.GetType(action), gameinputActionType.BUTTON_RELEASED) {
        let actName: CName = ListenerAction.GetName(action);
        if Equals(actName, n"popup_goto") || Equals(actName, n"toggle_comparison_tooltip") || Equals(actName, n"sort_list") || Equals(actName, n"display_filter_drawer") || Equals(actName, n"VisionHold") {
            if this.Cb2079SetWalkMode(!this.m_cb2079WalkMode) {
                ListenerActionConsumer.Consume(consumer);
                ListenerActionConsumer.DontSendReleaseEvent(consumer);
                return true;
            }
        }
    }
    return false;
}

@wrapMethod(ShardNotificationController)
protected cb func OnRelease(evt: ref<inkPointerEvent>) -> Bool {
    if this.m_cb2079AbortedNullData {
        return false;
    }
    if this.m_cb2079EcuActive {
        if evt.IsAction(n"OpenPauseMenu") || evt.IsAction(n"cancel") {
            evt.Handle();
            let escPlayer: ref<GameObject> = this.GetPlayerControlledObject();
            if IsDefined(escPlayer) {
                let escUiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(escPlayer.GetGame());
                if IsDefined(escUiSys) {
                    escUiSys.MarkEcuEscHandled();
                }
            }
            if !this.m_cb2079WalkMode && this.m_cb2079EcuPopup != 0 {
                this.m_cb2079EcuPopup = 0;
                this.Cb2079RenderEcuConsole();
            } else {
                this.Cb2079CloseEcuModal();
            }
            return true;
        }
        if evt.IsAction(n"popup_goto") || evt.IsAction(n"VisionHold") || evt.IsAction(n"toggle_comparison_tooltip") || evt.IsAction(n"sort_list") || evt.IsAction(n"display_filter_drawer") {
            evt.Handle();
            this.Cb2079SetWalkMode(!this.m_cb2079WalkMode);
            return true;
        }
        return false;
    }
    return wrappedMethod(evt);
}

// Prevent [ESC] (OpenPauseMenu) from leaking into the game Pause Menu while the non-blocking ECU drawer
// is open (Cursor Mode or Walk Mode) or on the same release frame that closed the ECU / sub-popup.
@wrapMethod(gameuiInGameMenuGameController)
protected cb func OnAction(action: ListenerAction, consumer: ListenerActionConsumer) -> Bool {
    if Equals(ListenerAction.GetName(action), n"OpenPauseMenu") {
        let p: ref<GameObject> = this.GetPlayerControlledObject();
        if IsDefined(p) {
            let gi: GameInstance = p.GetGame();
            let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(gi);
            if IsDefined(uiSys) {
                if uiSys.IsEcuLaptopOpen() {
                    if Equals(ListenerAction.GetType(action), gameinputActionType.BUTTON_RELEASED) {
                        uiSys.CloseEcuLaptop();
                    }
                    ListenerActionConsumer.Consume(consumer);
                    return true;
                }
                let lastClose: Float = uiSys.GetLastEcuCloseEngineTime();
                if lastClose > 0.0 {
                    let sinceClose: Float = EngineTime.ToFloat(GameInstance.GetEngineTime(gi)) - lastClose;
                    if sinceClose >= 0.0 && sinceClose < 0.35 {
                        ListenerActionConsumer.Consume(consumer);
                        return true;
                    }
                }
            }
        }
    }
    return wrappedMethod(action, consumer);
}
