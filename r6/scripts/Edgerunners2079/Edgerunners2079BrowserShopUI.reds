module Edgerunners2079

// V's Apartment Browser (NETdir://2079garage.nc) Modular Car Mod & Visual Shop
// Zero bare GetGameInstance() inside BrowserController/WebPage/inkLogicController!
// Resolves GameInstance strictly via this.GetOwnerGameObject().GetGame().

public class Cb2079ShopActionData extends inkUserData {
    // 1=SelectSlot, 2=SelectTab, 3=UpgradePart, 4=SetPaint, 5=CycleLightCh, 6=CycleCamber, 7=CycleBodykit,
    // 8=Repair, 9=Respray, 10=RebuySlot, 11=ClaimLoaner, 12=AdjustSlider, 13=ResetSliders, 14=CycleStance,
    // 15=OpenPopup (0..11), 16=SetCamber, 17=SetStance, 18=SetBodykit, 19=SetLightCh, 20=ApplyDriveModePreset,
    // 21=ToggleStockDecals, 22=SetDecalStyle, 23=SetDecalSize, 24=SetDecalZone, 25=NudgeDecal, 26=ResetDecalPos,
    // 27=SetWheelSize, 28=ResummonPhysics, 29=AdjustWheelOffset, 30=ResetWheelOffset, 31=SetTireSidewall, 32=SetRimStyle,
    // 33=ToggleChaseCam, 34=ToggleRequireHood, 35=ToggleMeleeOnly, 36=SetAxlesUnlinked, 37=SelectEditAxle, 38=ToggleUnlimitedNos
    public let actionType: Int32;
    public let paramA: Int32;
    public let paramB: Int32;
}

@addField(BrowserController)
private let m_cb2079ShopActive: Bool;

@addField(BrowserController)
private let m_cb2079ShopRoot: wref<inkCanvas>;

@addField(BrowserController)
private let m_cb2079SelectedSlot: Int32;

@addField(BrowserController)
private let m_cb2079SelectedTab: Int32; // 0=Performance, 1=Visuals, 2=Blacklist/Rebuy, 3=Handling, 4=NCPD DB

@addField(BrowserController)
private let m_cb2079ShopPopup: Int32; // 0=none, 1=Paint, 2=Camber, 3=Stance, 4=Bodykit, 5..8=LightCh 0..3, 9=Decals, 10=WheelSize

@addField(BrowserController)
private let m_cb2079ToastMsg: String;

@addField(BrowserController)
private let m_cb2079EditAxle: Int32; // 0=Front, 1=Rear when axles unlinked

@addMethod(BrowserController)
private func Cb2079MakeColor(r: Float, g: Float, b: Float, a: Float) -> HDRColor {
    let c: HDRColor;
    c.Red = r; c.Green = g; c.Blue = b; c.Alpha = a;
    return c;
}

@addMethod(BrowserController)
private func Cb2079ColorToHDR(c: Color) -> HDRColor {
    return this.Cb2079MakeColor(
        Cast<Float>(c.Red) / 255.0,
        Cast<Float>(c.Green) / 255.0,
        Cast<Float>(c.Blue) / 255.0,
        1.0
    );
}

@addMethod(BrowserController)
private func Cb2079AddRect(parent: ref<inkCompoundWidget>, x: Float, y: Float, w: Float, h: Float, color: HDRColor) -> ref<inkRectangle> {
    let r: ref<inkRectangle> = new inkRectangle();
    r.SetSize(this.Cb2079MakeVec2(w, h));
    r.SetMargin(this.Cb2079MakeMargin(x, y, 0.0, 0.0));
    r.SetAnchor(inkEAnchor.TopLeft);
    r.SetTintColor(color);
    r.SetInteractive(false);
    r.Reparent(parent);
    return r;
}

@addMethod(BrowserController)
private func Cb2079AddOutline(parent: ref<inkCompoundWidget>, x: Float, y: Float, w: Float, h: Float, thick: Float, color: HDRColor) -> Void {
    this.Cb2079AddRect(parent, x, y, w, thick, color);
    this.Cb2079AddRect(parent, x, y + h - thick, w, thick, color);
    this.Cb2079AddRect(parent, x, y, thick, h, color);
    this.Cb2079AddRect(parent, x + w - thick, y, thick, h, color);
}

@addMethod(BrowserController)
private func Cb2079MakeMargin(l: Float, t: Float, r: Float, b: Float) -> inkMargin {
    let m: inkMargin;
    m.left = l; m.top = t; m.right = r; m.bottom = b;
    return m;
}

@addMethod(BrowserController)
private func Cb2079MakeVec2(x: Float, y: Float) -> Vector2 {
    let v: Vector2;
    v.X = x; v.Y = y;
    return v;
}

@addMethod(BrowserController)
private func Cb2079AddText(parent: ref<inkCompoundWidget>, label: String, x: Float, y: Float, size: Int32, color: HDRColor) -> ref<inkText> {
    let t: ref<inkText> = new inkText();
    t.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    t.SetFontStyle(n"Bold");
    t.SetFontSize(size);
    t.SetTintColor(color);
    t.SetText(label);
    t.SetMargin(this.Cb2079MakeMargin(x, y, 0.0, 0.0));
    t.SetAnchor(inkEAnchor.TopLeft);
    t.SetInteractive(false);
    t.Reparent(parent);
    return t;
}

@addMethod(BrowserController)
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
    btn.SetTintColor(bgColor);
    btn.SetInteractive(true);

    let data: ref<Cb2079ShopActionData> = new Cb2079ShopActionData();
    data.actionType = actionType;
    data.paramA = paramA;
    data.paramB = paramB;
    btn.SetUserData(data);
    btn.RegisterToCallback(n"OnRelease", this, n"OnCb2079ShopButtonRelease");
    btn.Reparent(parent);

    this.Cb2079AddText(parent, label, x + 10.0, y + 6.0, 18, textColor);
    return btn;
}

@addMethod(BrowserController)
private func Cb2079AddStatBar(parent: ref<inkCompoundWidget>, label: String, value: Int32, x: Float, y: Float, maxW: Float, fillColor: HDRColor) -> Void {
    this.Cb2079AddText(parent, label + " " + IntToString(value), x, y, 16, this.Cb2079MakeColor(0.85, 0.90, 0.95, 1.0));
    let bg: ref<inkRectangle> = new inkRectangle();
    bg.SetSize(this.Cb2079MakeVec2(maxW, 10.0));
    bg.SetMargin(this.Cb2079MakeMargin(x, y + 20.0, 0.0, 0.0));
    bg.SetAnchor(inkEAnchor.TopLeft);
    bg.SetTintColor(this.Cb2079MakeColor(0.12, 0.14, 0.18, 1.0));
    bg.SetInteractive(false);
    bg.Reparent(parent);

    let fillW: Float = MaxF(4.0, (Cast<Float>(Clamp(value, 0, 100)) / 100.0) * maxW);
    let fg: ref<inkRectangle> = new inkRectangle();
    fg.SetSize(this.Cb2079MakeVec2(fillW, 10.0));
    fg.SetMargin(this.Cb2079MakeMargin(x, y + 20.0, 0.0, 0.0));
    fg.SetAnchor(inkEAnchor.TopLeft);
    fg.SetTintColor(fillColor);
    fg.SetInteractive(false);
    fg.Reparent(parent);
}

@addMethod(BrowserController)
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
    let btnBg: HDRColor = this.Cb2079MakeColor(0.18, 0.22, 0.30, 1.0);

    let signStr: String = val > 0 ? ("+" + IntToString(val)) : IntToString(val);
    this.Cb2079AddText(parent, title + "  [" + signStr + "]", x, y, 20, yellow);
    this.Cb2079AddText(parent, readout, x + 310.0, y + 2.0, 16, cyan);

    this.Cb2079AddButton(parent, "[-]", x, y + 32.0, 54.0, 36.0, btnBg, white, 12, sliderId, -1);

    let trackX: Float = x + 66.0;
    let trackW: Float = 480.0;
    let trackY: Float = y + 42.0;

    let track: ref<inkRectangle> = new inkRectangle();
    track.SetSize(this.Cb2079MakeVec2(trackW, 14.0));
    track.SetMargin(this.Cb2079MakeMargin(trackX, trackY, 0.0, 0.0));
    track.SetAnchor(inkEAnchor.TopLeft);
    track.SetTintColor(this.Cb2079MakeColor(0.12, 0.14, 0.18, 1.0));
    track.SetInteractive(false);
    track.Reparent(parent);

    let centerX: Float = trackX + (trackW * 0.5);
    let tick: ref<inkRectangle> = new inkRectangle();
    tick.SetSize(this.Cb2079MakeVec2(4.0, 22.0));
    tick.SetMargin(this.Cb2079MakeMargin(centerX - 2.0, trackY - 4.0, 0.0, 0.0));
    tick.SetAnchor(inkEAnchor.TopLeft);
    tick.SetTintColor(white);
    tick.SetInteractive(false);
    tick.Reparent(parent);

    let clamped: Int32 = Clamp(val, -5, 5);
    if clamped != 0 {
        let halfW: Float = trackW * 0.5;
        let magW: Float = (Cast<Float>(Abs(clamped)) / 5.0) * halfW;
        let fillX: Float = clamped > 0 ? centerX : (centerX - magW);
        let fill: ref<inkRectangle> = new inkRectangle();
        fill.SetSize(this.Cb2079MakeVec2(magW, 14.0));
        fill.SetMargin(this.Cb2079MakeMargin(fillX, trackY, 0.0, 0.0));
        fill.SetAnchor(inkEAnchor.TopLeft);
        fill.SetTintColor(clamped > 0 ? cyan : yellow);
        fill.SetInteractive(false);
        fill.Reparent(parent);
    }

    this.Cb2079AddButton(parent, "[+]", trackX + trackW + 12.0, y + 32.0, 54.0, 36.0, btnBg, white, 12, sliderId, 1);

    this.Cb2079AddText(parent, leftLabel, trackX, y + 72.0, 14, muted);
    this.Cb2079AddText(parent, "STOCK (0)", centerX - 34.0, y + 72.0, 14, muted);
    this.Cb2079AddText(parent, rightLabel, trackX + trackW - 140.0, y + 72.0, 14, muted);
}

@addMethod(BrowserController)
private func Cb2079StageLabel(lvl: Int32) -> String {
    switch lvl {
        case 1: return "STREET [1/3]";
        case 2: return "PRO [2/3]";
        case 3: return "SUPERPRO [3/3]";
        default: return "STOCK [0/3]";
    }
}

@addMethod(BrowserController)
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

@addMethod(BrowserController)
private func Cb2079FormatMMSS(totalSec: Int32) -> String {
    let clamped: Int32 = Max(0, totalSec);
    let mins: Int32 = clamped / 60;
    let secs: Int32 = clamped % 60;
    let mStr: String = mins < 10 ? ("0" + IntToString(mins)) : IntToString(mins);
    let sStr: String = secs < 10 ? ("0" + IntToString(secs)) : IntToString(secs);
    return mStr + ":" + sStr;
}

@addMethod(BrowserController)
public func Cb2079SelectTabForTest(tabIdx: Int32) -> Bool {
    if !this.m_cb2079ShopActive {
        return false;
    }
    this.m_cb2079SelectedTab = Clamp(tabIdx, 0, 4);
    this.m_cb2079ShopPopup = 0;
    this.Cb2079RenderShopPage();
    return true;
}

@addMethod(BrowserController)
public func Cb2079GetShopRoot() -> wref<inkCanvas> {
    return this.m_cb2079ShopRoot;
}

@addMethod(BrowserController)
public func Cb2079GetSelectedTab() -> Int32 {
    return this.m_cb2079SelectedTab;
}

@addMethod(BrowserController)
public func Cb2079OpenShopDirectForTest() -> Void {
    this.Cb2079RenderShopPage();
}

@addMethod(BrowserController)
private func Cb2079RenderShopPage() -> Void {
    let owner: ref<Computer> = this.GetOwnerGameObject();
    if !IsDefined(owner) {
        return;
    }
    let gi: GameInstance = owner.GetGame();
    let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
    let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(gi);
    let blSys: ref<Edgerunners2079BlacklistSystem> = Edgerunners2079BlacklistSystem.Get(gi);
    if !IsDefined(stateSys) || !IsDefined(garageSys) {
        return;
    }

    let contentRoot: ref<inkCompoundWidget> = inkWidgetRef.Get(this.m_pageContentRoot) as inkCompoundWidget;
    if !IsDefined(contentRoot) {
        return;
    }
    if IsDefined(this.m_cb2079ShopRoot) {
        contentRoot.RemoveChild(this.m_cb2079ShopRoot);
        this.m_cb2079ShopRoot = null;
    }

    if this.m_cb2079SelectedSlot < 0 || this.m_cb2079SelectedSlot > 16 {
        this.m_cb2079SelectedSlot = 1;
    }

    let root: ref<inkCanvas> = new inkCanvas();
    root.SetName(n"ui2079_browser_shop");
    root.SetAnchor(inkEAnchor.Fill);
    root.Reparent(contentRoot);
    this.m_cb2079ShopRoot = root;
    this.m_cb2079ShopActive = true;
    let uiSysReg: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(gi);
    if IsDefined(uiSysReg) {
        uiSysReg.RegisterBrowserController(this);
    }

    let bg: ref<inkRectangle> = new inkRectangle();
    bg.SetSize(this.Cb2079MakeVec2(1280.0, 760.0));
    bg.SetTintColor(this.Cb2079MakeColor(0.05, 0.06, 0.09, 0.98));
    bg.SetInteractive(false);
    bg.Reparent(root);

    let cyan: HDRColor = this.Cb2079MakeColor(0.05, 0.90, 1.0, 1.0);
    let yellow: HDRColor = this.Cb2079MakeColor(0.98, 0.82, 0.12, 1.0);
    let white: HDRColor = this.Cb2079MakeColor(0.95, 0.96, 0.98, 1.0);
    let panelBg: HDRColor = this.Cb2079MakeColor(0.11, 0.14, 0.20, 1.0);
    let activeBg: HDRColor = this.Cb2079MakeColor(0.16, 0.36, 0.44, 1.0);
    let btnBg: HDRColor = this.Cb2079MakeColor(0.18, 0.22, 0.30, 1.0);

    // Header
    this.Cb2079AddText(root, "NETdir://2079garage.nc // MODULAR TUNER & VISUAL STUDIO", 24.0, 16.0, 26, cyan);
    this.Cb2079AddText(root, "EDDIES: " + IntToString(stateSys.GetPlayerMoney()) + " E$", 960.0, 18.0, 24, yellow);

    // Top Sub-Tabs (5 tabs fitting cleanly within 380..1247: w=167, gap=8)
    this.Cb2079AddButton(root, "[PERFORMANCE]", 380.0, 56.0, 167.0, 36.0, this.m_cb2079SelectedTab == 0 ? activeBg : panelBg, white, 2, 0, 0);
    this.Cb2079AddButton(root, "[VISUALS]", 555.0, 56.0, 167.0, 36.0, this.m_cb2079SelectedTab == 1 ? activeBg : panelBg, white, 2, 1, 0);
    this.Cb2079AddButton(root, "[BLACKLIST]", 730.0, 56.0, 167.0, 36.0, this.m_cb2079SelectedTab == 2 ? activeBg : panelBg, white, 2, 2, 0);
    this.Cb2079AddButton(root, "[HANDLING]", 905.0, 56.0, 167.0, 36.0, this.m_cb2079SelectedTab == 3 ? activeBg : panelBg, white, 2, 3, 0);
    this.Cb2079AddButton(root, "[NCPD DB]", 1080.0, 56.0, 167.0, 36.0, this.m_cb2079SelectedTab == 4 ? activeBg : panelBg, this.m_cb2079SelectedTab == 4 ? yellow : white, 2, 4, 0);

    // Left Rail: Garage Roster (Slots 0..4 + active/defeated Trophies 5..14 + Vanilla Javelina 15 & Jen Rowley 16)
    this.Cb2079AddText(root, "GARAGE ROSTER (SLOTS 0-16)", 24.0, 62.0, 20, yellow);
    let unlockedMask: Int32 = stateSys.GetUnlockedSlotMask();
    let slotY: Float = 92.0;
    let s: Int32 = 0;
    while s <= 16 {
        let isOwned: Bool = (unlockedMask & Edgerunners2079StateSystem.SlotBit(s)) != 0;
        let showSlot: Bool = (s <= 4) || isOwned || stateSys.IsSlotLostOrImpounded(s);
        if showSlot && slotY < 512.0 {
            let statusTag: String = isOwned ? "OWNED" : "LOCKED";
            let tierStr: String = (s >= 1 && s <= 4) ? (" T" + IntToString(stateSys.GetSlotTier(s))) : "";
            let rowLabel: String = "[" + IntToString(s) + "] " + stateSys.GetSlotDisplayName(s) + tierStr + " (" + statusTag + ")";
            let rBg: HDRColor = (s == this.m_cb2079SelectedSlot) ? activeBg : panelBg;
            this.Cb2079AddButton(root, rowLabel, 24.0, slotY, 336.0, 22.0, rBg, white, 1, s, 0);
            slotY += 25.0;
        }
        s += 1;
    }

    // Live Stat Rating Bars for Selected Slot
    let sel: Int32 = this.m_cb2079SelectedSlot;
    this.Cb2079AddStatBar(root, "TOP SPEED", stateSys.ComputeSlotStatRating(sel, 0), 24.0, 526.0, 320.0, cyan);
    this.Cb2079AddStatBar(root, "ACCEL", stateSys.ComputeSlotStatRating(sel, 1), 24.0, 566.0, 320.0, yellow);
    this.Cb2079AddStatBar(root, "DRIFT", stateSys.ComputeSlotStatRating(sel, 2), 24.0, 606.0, 320.0, this.Cb2079MakeColor(0.95, 0.25, 0.72, 1.0));
    this.Cb2079AddStatBar(root, "ARMOR", stateSys.ComputeSlotStatRating(sel, 3), 24.0, 646.0, 320.0, this.Cb2079MakeColor(0.28, 0.95, 0.45, 1.0));

    // Right Pane Content
    if this.m_cb2079SelectedTab == 0 {
        let tierInfo: String = (sel >= 1 && sel <= 4) ? ("CHASSIS TIER: T" + IntToString(stateSys.GetSlotTier(sel)) + " (AUTO-PROMOTES AT SUM 3/8/13)") : "SPECIAL / TROPHY CHASSIS";
        this.Cb2079AddText(root, stateSys.GetSlotDisplayName(sel) + "  |  " + tierInfo, 380.0, 108.0, 20, yellow);
        let cat: Int32 = 0;
        while cat < 6 {
            let cy: Float = 148.0 + Cast<Float>(cat) * 82.0;
            let lvl: Int32 = stateSys.GetSlotModularPart(sel, cat);
            let cost: Int32 = garageSys.GetModularUpgradeCost(cat, lvl);
            this.Cb2079AddText(root, this.Cb2079CategoryName(cat) + "  -  " + this.Cb2079StageLabel(lvl), 380.0, cy, 20, white);
            let btnTxt: String = lvl >= 3 ? "MAXED [SUPERPRO]" : ("INSTALL NEXT (" + IntToString(cost) + " E$)");
            this.Cb2079AddButton(root, btnTxt, 380.0, cy + 28.0, 340.0, 36.0, lvl >= 3 ? panelBg : btnBg, cyan, 3, sel, cat);
            cat += 1;
        }
    } else if this.m_cb2079SelectedTab == 1 {
        let axlesUnlinked: Bool = stateSys.GetSlotAxlesUnlinked(sel);
        let editAxle: Int32 = axlesUnlinked ? Clamp(this.m_cb2079EditAxle, 0, 1) : 0;
        let isRearEdit: Bool = axlesUnlinked && editAxle == 1;
        let curPaint: Int32 = stateSys.GetSlotPaint(sel);
        let fCamber: Int32 = stateSys.GetSlotCamber(sel);
        let rCamber: Int32 = stateSys.GetSlotRearCamber(sel);
        let curCamber: Int32 = isRearEdit ? rCamber : fCamber;
        let fWheelOff: Int32 = stateSys.GetSlotWheelOffset(sel);
        let rWheelOff: Int32 = stateSys.GetSlotRearWheelOffset(sel);
        let curWheelOff: Int32 = isRearEdit ? rWheelOff : fWheelOff;
        let curStance: Int32 = (sel >= 1 && sel <= 4) ? stateSys.GetSlotStance(sel) : 0;
        let curKit: Int32 = stateSys.GetSlotBodykit(sel);
        let fWs: Int32 = stateSys.GetSlotWheelSize(sel);
        let rWs: Int32 = stateSys.GetSlotRearWheelSize(sel);
        let curWs: Int32 = isRearEdit ? rWs : fWs;
        let fSw: Int32 = stateSys.GetSlotTireSidewall(sel);
        let rSw: Int32 = stateSys.GetSlotRearTireSidewall(sel);
        let curSw: Int32 = isRearEdit ? rSw : fSw;
        let fRs: Int32 = stateSys.GetSlotRimStyle(sel);
        let rRs: Int32 = stateSys.GetSlotRearRimStyle(sel);
        let curRs: Int32 = isRearEdit ? rRs : fRs;
        let curStockDecals: Bool = stateSys.GetSlotStockDecalsEnabled(sel);
        let curDecalStyle: Int32 = (sel >= 1 && sel <= 4) ? stateSys.GetSlotDecalStyle(sel) : 0;
        let curDecalSize: Int32 = (sel >= 1 && sel <= 4) ? stateSys.GetSlotDecalSize(sel) : 0;
        let curDecalZone: Int32 = (sel >= 1 && sel <= 4) ? stateSys.GetSlotDecalZone(sel) : 0;
        let muted: HDRColor = this.Cb2079MakeColor(0.65, 0.72, 0.80, 1.0);

        if this.m_cb2079ShopPopup == 0 {
            this.Cb2079AddText(root, "BODY, STANCE & WHEELS", 380.0, 99.0, 15, yellow);
            let linkLblB: String = axlesUnlinked ? "[AXLES: UNLINKED]" : "[AXLES: LINKED]";
            this.Cb2079AddButton(root, linkLblB, 660.0, 94.0, 210.0, 26.0, axlesUnlinked ? activeBg : btnBg, axlesUnlinked ? yellow : cyan, 36, sel, axlesUnlinked ? 0 : 1);
            if axlesUnlinked {
                this.Cb2079AddOutline(root, 660.0, 94.0, 210.0, 26.0, 2.0, yellow);
                this.Cb2079AddButton(root, "[EDIT: FRONT]", 880.0, 94.0, 180.0, 26.0, editAxle == 0 ? activeBg : btnBg, editAxle == 0 ? cyan : white, 37, 0, 0);
                if editAxle == 0 { this.Cb2079AddOutline(root, 880.0, 94.0, 180.0, 26.0, 2.0, cyan); }
                this.Cb2079AddButton(root, "[EDIT: REAR]", 1070.0, 94.0, 180.0, 26.0, editAxle == 1 ? activeBg : btnBg, editAxle == 1 ? yellow : white, 37, 1, 0);
                if editAxle == 1 { this.Cb2079AddOutline(root, 1070.0, 94.0, 180.0, 26.0, 2.0, yellow); }
            }

            // Paint row
            this.Cb2079AddRect(root, 380.0, 124.0, 870.0, 31.0, panelBg);
            this.Cb2079AddText(root, "PAINT", 394.0, 130.0, 15, yellow);
            this.Cb2079AddRect(root, 540.0, 128.0, 34.0, 22.0, this.Cb2079ColorToHDR(garageSys.GetPaintPresetPrimaryColor(curPaint)));
            this.Cb2079AddRect(root, 574.0, 128.0, 16.0, 22.0, this.Cb2079ColorToHDR(garageSys.GetPaintPresetSecondaryColor(curPaint)));
            this.Cb2079AddOutline(root, 540.0, 128.0, 50.0, 22.0, 2.0, white);
            this.Cb2079AddText(root, garageSys.GetPaintPresetName(curPaint), 604.0, 130.0, 15, white);
            this.Cb2079AddButton(root, "SELECT >", 1094.0, 126.0, 144.0, 27.0, btnBg, cyan, 15, 1, 0);

            // Camber row
            this.Cb2079AddRect(root, 380.0, 159.0, 870.0, 31.0, panelBg);
            this.Cb2079AddText(root, axlesUnlinked ? (isRearEdit ? "REAR CAMBER" : "FRONT CAMBER") : "CAMBER", 394.0, 165.0, 15, axlesUnlinked ? (isRearEdit ? yellow : cyan) : yellow);
            let camSumB: String = axlesUnlinked
                ? ("F:" + IntToString(fCamber) + " / R:" + IntToString(rCamber) + " DEG")
                : garageSys.GetCamberDisplayName(curCamber);
            this.Cb2079AddText(root, camSumB, 540.0, 165.0, 15, white);
            this.Cb2079AddButton(root, "SELECT >", 1094.0, 161.0, 144.0, 27.0, btnBg, cyan, 15, 2, 0);

            // Wheel Offset row (ALL slots 0..15 incl. Javelina)
            this.Cb2079AddRect(root, 380.0, 194.0, 870.0, 31.0, panelBg);
            this.Cb2079AddText(root, axlesUnlinked ? (isRearEdit ? "REAR OFFSET" : "FRONT OFFSET") : "WHEEL OFFSET", 394.0, 200.0, 15, axlesUnlinked ? (isRearEdit ? yellow : cyan) : yellow);
            let offSumB: String = axlesUnlinked
                ? ("F:" + IntToString(fWheelOff * 5) + " / R:" + IntToString(rWheelOff * 5) + "mm")
                : garageSys.GetWheelOffsetDisplayName(curWheelOff);
            this.Cb2079AddText(root, offSumB, 540.0, 200.0, 15, curWheelOff == 0 ? white : cyan);
            this.Cb2079AddButton(root, "[-]", 978.0, 196.0, 74.0, 27.0, btnBg, yellow, 29, sel, -1);
            this.Cb2079AddButton(root, "[+]", 1060.0, 196.0, 74.0, 27.0, btnBg, yellow, 29, sel, 1);
            this.Cb2079AddButton(root, "RST", 1142.0, 196.0, 96.0, 27.0, activeBg, white, 30, sel, 0);

            // Stance row
            this.Cb2079AddRect(root, 380.0, 229.0, 870.0, 31.0, panelBg);
            this.Cb2079AddText(root, "STANCE", 394.0, 235.0, 15, yellow);
            if sel >= 1 && sel <= 4 {
                this.Cb2079AddText(root, garageSys.GetStanceDisplayName(curStance), 540.0, 235.0, 15, white);
                this.Cb2079AddButton(root, "SELECT >", 1094.0, 231.0, 144.0, 27.0, btnBg, yellow, 15, 3, 0);
            } else {
                this.Cb2079AddText(root, "BEATERS 1-4 ONLY", 540.0, 235.0, 14, muted);
            }

            // Bodykit row
            this.Cb2079AddRect(root, 380.0, 264.0, 870.0, 31.0, panelBg);
            this.Cb2079AddText(root, "BODYKIT", 394.0, 270.0, 15, yellow);
            this.Cb2079AddText(root, garageSys.GetBodykitDisplayName(sel, curKit), 540.0, 270.0, 15, white);
            this.Cb2079AddButton(root, "SELECT >", 1094.0, 266.0, 144.0, 27.0, btnBg, cyan, 15, 4, 0);

            // Decals row
            this.Cb2079AddRect(root, 380.0, 299.0, 870.0, 31.0, panelBg);
            this.Cb2079AddText(root, "DECALS", 394.0, 305.0, 15, yellow);
            let sdSum: String = curStockDecals ? "STOCK ON" : "STOCK OFF";
            if sel >= 1 && sel <= 4 {
                sdSum = sdSum + " | " + garageSys.GetDecalStyleName(curDecalStyle);
            }
            this.Cb2079AddText(root, sdSum, 540.0, 305.0, 15, white);
            this.Cb2079AddButton(root, "SELECT >", 1094.0, 301.0, 144.0, 27.0, btnBg, cyan, 15, 9, 0);

            // Wheel Size & Rim Style row (ALL slots 0..127)
            this.Cb2079AddRect(root, 380.0, 334.0, 870.0, 31.0, panelBg);
            this.Cb2079AddText(root, axlesUnlinked ? (isRearEdit ? "REAR WHEELS" : "FRONT WHEELS") : "WHEEL / RIM", 394.0, 340.0, 15, axlesUnlinked ? (isRearEdit ? yellow : cyan) : yellow);
            let wsSumB: String = axlesUnlinked
                ? ("F:" + garageSys.GetWheelSizeDisplayName(fWs) + "/" + garageSys.GetRimStyleDisplayName(fRs) + " | R:" + garageSys.GetWheelSizeDisplayName(rWs) + "/" + garageSys.GetRimStyleDisplayName(rRs))
                : (garageSys.GetWheelSizeDisplayName(curWs) + " | " + garageSys.GetRimStyleDisplayName(curRs));
            this.Cb2079AddText(root, wsSumB, 540.0, 340.0, 14, white);
            this.Cb2079AddButton(root, "SELECT >", 1094.0, 336.0, 144.0, 27.0, btnBg, yellow, 15, 10, 0);

            // Tire Sidewall row (ALL slots 0..127)
            this.Cb2079AddRect(root, 380.0, 369.0, 870.0, 31.0, panelBg);
            this.Cb2079AddText(root, axlesUnlinked ? (isRearEdit ? "REAR TIRE" : "FRONT TIRE") : "TIRE SIDEWALL", 394.0, 375.0, 15, axlesUnlinked ? (isRearEdit ? yellow : cyan) : yellow);
            let swSumB: String = axlesUnlinked
                ? ("F:" + garageSys.GetTireSidewallDisplayName(fSw) + " | R:" + garageSys.GetTireSidewallDisplayName(rSw))
                : garageSys.GetTireSidewallDisplayName(curSw);
            this.Cb2079AddText(root, swSumB, 540.0, 375.0, 14, curSw > 0 ? cyan : white);
            this.Cb2079AddButton(root, "SELECT >", 1094.0, 371.0, 144.0, 27.0, btnBg, yellow, 15, 11, 0);

            // Independent Light Channels
            this.Cb2079AddText(root, "INDEPENDENT LIGHT CHANNELS", 380.0, 408.0, 15, yellow);
            let chNames: array<String>;
            ArrayPush(chNames, "HEAD LIGHTS");
            ArrayPush(chNames, "BRAKE LIGHTS");
            ArrayPush(chNames, "INTERIOR");
            ArrayPush(chNames, "UNDERGLOW");
            let ci: Int32 = 0;
            while ci < 4 {
                let ry: Float = 430.0 + Cast<Float>(ci) * 37.0;
                let lv: Int32 = stateSys.GetSlotLightChannel(sel, ci);
                this.Cb2079AddRect(root, 380.0, ry, 870.0, 33.0, panelBg);
                this.Cb2079AddText(root, chNames[ci], 394.0, ry + 7.0, 14, cyan);
                this.Cb2079AddRect(root, 558.0, ry + 5.0, 38.0, 22.0, this.Cb2079ColorToHDR(garageSys.GetLightPresetColor(lv)));
                this.Cb2079AddOutline(root, 558.0, ry + 5.0, 38.0, 22.0, 2.0, white);
                this.Cb2079AddText(root, garageSys.GetLightPresetName(lv), 610.0, ry + 7.0, 14, white);
                this.Cb2079AddButton(root, "SELECT >", 1094.0, ry + 3.0, 144.0, 27.0, btnBg, cyan, 15, 5 + ci, 0);
                ci += 1;
            }

            this.Cb2079AddButton(root, "REPAIR BODYWORK (750 E$)", 380.0, 586.0, 424.0, 40.0, activeBg, white, 8, sel, 0);
            this.Cb2079AddButton(root, "HEAT-DROP RESPRAY (1000 E$)", 826.0, 586.0, 424.0, 40.0, activeBg, yellow, 9, sel, 0);
        } else {
            let pTitle: String = "SELECTOR";
            if this.m_cb2079ShopPopup == 1 { pTitle = "CRYSTALCOAT PAINT SWATCHES"; }
            else if this.m_cb2079ShopPopup == 2 { pTitle = "WHEEL CAMBER STANCE"; }
            else if this.m_cb2079ShopPopup == 3 { pTitle = "RIDE HEIGHT STANCE (BEATERS 1-4)"; }
            else if this.m_cb2079ShopPopup == 4 { pTitle = "BODYKIT & WHEELS PRESET"; }
            else if this.m_cb2079ShopPopup == 5 { pTitle = "HEAD LIGHTS RGB SWATCHES"; }
            else if this.m_cb2079ShopPopup == 6 { pTitle = "BRAKE LIGHTS RGB SWATCHES"; }
            else if this.m_cb2079ShopPopup == 7 { pTitle = "INTERIOR LIGHTS RGB SWATCHES"; }
            else if this.m_cb2079ShopPopup == 8 { pTitle = "UNDERGLOW NEON RGB SWATCHES"; }
            else if this.m_cb2079ShopPopup == 9 { pTitle = "DECALS & CUSTOM POSITIONING"; }
            else if this.m_cb2079ShopPopup == 10 { pTitle = "WHEEL SIZE (SMALL / STOCK / BIG)"; }
            else if this.m_cb2079ShopPopup == 11 { pTitle = "TIRE SIDEWALL & OFF-ROAD KNOBBIES (ALL CARS)"; }

            this.Cb2079AddText(root, pTitle, 380.0, 112.0, 19, yellow);
            this.Cb2079AddButton(root, "[< BACK / DONE]", 1068.0, 106.0, 182.0, 36.0, activeBg, white, 15, 0, 0);

            if this.m_cb2079ShopPopup == 1 {
                let pIdx: Int32 = 0;
                while pIdx <= 8 {
                    let col: Int32 = pIdx % 3;
                    let row: Int32 = pIdx / 3;
                    let sx: Float = 380.0 + Cast<Float>(col) * 294.0;
                    let sy: Float = 158.0 + Cast<Float>(row) * 144.0;
                    let isSel: Bool = curPaint == pIdx;
                    this.Cb2079AddButton(root, "", sx, sy, 276.0, 128.0, isSel ? activeBg : panelBg, white, 4, sel, pIdx);
                    this.Cb2079AddRect(root, sx + 10.0, sy + 10.0, 180.0, 68.0, this.Cb2079ColorToHDR(garageSys.GetPaintPresetPrimaryColor(pIdx)));
                    this.Cb2079AddRect(root, sx + 190.0, sy + 10.0, 76.0, 68.0, this.Cb2079ColorToHDR(garageSys.GetPaintPresetSecondaryColor(pIdx)));
                    this.Cb2079AddOutline(root, sx + 10.0, sy + 10.0, 256.0, 68.0, 2.0, white);
                    this.Cb2079AddText(root, garageSys.GetPaintPresetName(pIdx), sx + 10.0, sy + 90.0, 15, isSel ? cyan : white);
                    if isSel { this.Cb2079AddOutline(root, sx, sy, 276.0, 128.0, 3.0, cyan); }
                    pIdx += 1;
                }
            } else if this.m_cb2079ShopPopup == 2 {
                let cPresets: array<Int32>;
                ArrayPush(cPresets, 0);
                ArrayPush(cPresets, -5);
                ArrayPush(cPresets, -12);
                ArrayPush(cPresets, -20);
                let ci2: Int32 = 0;
                while ci2 < ArraySize(cPresets) {
                    let cDeg: Int32 = cPresets[ci2];
                    let cy: Float = 164.0 + Cast<Float>(ci2) * 64.0;
                    let isSel: Bool = curCamber == cDeg;
                    this.Cb2079AddButton(root, garageSys.GetCamberDisplayName(cDeg), 380.0, cy, 870.0, 52.0, isSel ? activeBg : btnBg, isSel ? cyan : white, 16, sel, cDeg);
                    if isSel { this.Cb2079AddOutline(root, 380.0, cy, 870.0, 52.0, 3.0, cyan); }
                    ci2 += 1;
                }
            } else if this.m_cb2079ShopPopup == 3 {
                let st: Int32 = 0;
                while st <= 2 {
                    let sy: Float = 164.0 + Cast<Float>(st) * 64.0;
                    let isSel: Bool = curStance == st;
                    this.Cb2079AddButton(root, garageSys.GetStanceDisplayName(st), 380.0, sy, 870.0, 52.0, isSel ? activeBg : btnBg, isSel ? yellow : white, 17, sel, st);
                    if isSel { this.Cb2079AddOutline(root, 380.0, sy, 870.0, 52.0, 3.0, yellow); }
                    st += 1;
                }
            } else if this.m_cb2079ShopPopup == 4 {
                let maxKit: Int32 = garageSys.GetBodykitMaxIndex(sel);
                let k: Int32 = 0;
                while k <= maxKit {
                    let ky: Float = 160.0 + Cast<Float>(k) * 58.0;
                    let isSel: Bool = curKit == k;
                    this.Cb2079AddButton(root, "[" + IntToString(k) + "] " + garageSys.GetBodykitDisplayName(sel, k), 380.0, ky, 870.0, 48.0, isSel ? activeBg : btnBg, isSel ? cyan : white, 18, sel, k);
                    if isSel { this.Cb2079AddOutline(root, 380.0, ky, 870.0, 48.0, 3.0, cyan); }
                    k += 1;
                }
            } else if this.m_cb2079ShopPopup >= 5 && this.m_cb2079ShopPopup <= 8 {
                let chId: Int32 = this.m_cb2079ShopPopup - 5;
                let curChVal: Int32 = stateSys.GetSlotLightChannel(sel, chId);
                let lp: Int32 = 0;
                while lp <= 6 {
                    let col: Int32 = lp % 3;
                    let row: Int32 = lp / 3;
                    let sx: Float = 380.0 + Cast<Float>(col) * 294.0;
                    let sy: Float = 158.0 + Cast<Float>(row) * 136.0;
                    let isSel: Bool = curChVal == lp;
                    this.Cb2079AddButton(root, "", sx, sy, 276.0, 120.0, isSel ? activeBg : panelBg, white, 19, chId, lp);
                    this.Cb2079AddRect(root, sx + 10.0, sy + 10.0, 256.0, 62.0, this.Cb2079ColorToHDR(garageSys.GetLightPresetColor(lp)));
                    this.Cb2079AddOutline(root, sx + 10.0, sy + 10.0, 256.0, 62.0, 2.0, white);
                    this.Cb2079AddText(root, garageSys.GetLightPresetName(lp), sx + 10.0, sy + 84.0, 15, isSel ? cyan : white);
                    if isSel { this.Cb2079AddOutline(root, sx, sy, 276.0, 120.0, 3.0, cyan); }
                    lp += 1;
                }
            } else if this.m_cb2079ShopPopup == 9 {
                this.Cb2079AddRect(root, 380.0, 156.0, 870.0, 42.0, panelBg);
                this.Cb2079AddText(root, "FACTORY STOCK DECALS (ALL CARS)", 394.0, 166.0, 16, yellow);
                let sdLbl: String = curStockDecals ? "STOCK DECALS: ON" : "STOCK DECALS: OFF";
                this.Cb2079AddButton(root, sdLbl, 980.0, 160.0, 258.0, 34.0, curStockDecals ? activeBg : btnBg, curStockDecals ? cyan : white, 21, sel, curStockDecals ? 0 : 1);

                if sel >= 1 && sel <= 4 {
                    this.Cb2079AddText(root, "CUSTOM RELIEF DECAL STYLE", 380.0, 210.0, 15, yellow);
                    let stLabels: array<String>;
                    ArrayPush(stLabels, "NONE");
                    ArrayPush(stLabels, "STRIPES");
                    ArrayPush(stLabels, "NUM 79");
                    ArrayPush(stLabels, "CYBER");
                    ArrayPush(stLabels, "SLASH");
                    let si: Int32 = 0;
                    while si <= 4 {
                        let bx: Float = 380.0 + Cast<Float>(si) * 176.0;
                        let isSel: Bool = curDecalStyle == si;
                        this.Cb2079AddButton(root, stLabels[si], bx, 232.0, 164.0, 36.0, isSel ? activeBg : btnBg, isSel ? cyan : white, 22, sel, si);
                        if isSel { this.Cb2079AddOutline(root, bx, 232.0, 164.0, 36.0, 2.0, cyan); }
                        si += 1;
                    }

                    this.Cb2079AddText(root, "SIZE & PANEL ZONE", 380.0, 280.0, 15, yellow);
                    let szBtns: array<Int32>;
                    ArrayPush(szBtns, 1);
                    ArrayPush(szBtns, 0);
                    ArrayPush(szBtns, 2);
                    let szi: Int32 = 0;
                    while szi < 3 {
                        let sv: Int32 = szBtns[szi];
                        let bx2: Float = 380.0 + Cast<Float>(szi) * 294.0;
                        let isSel2: Bool = curDecalSize == sv;
                        this.Cb2079AddButton(root, garageSys.GetDecalSizeName(sv), bx2, 302.0, 276.0, 36.0, isSel2 ? activeBg : btnBg, isSel2 ? cyan : white, 23, sel, sv);
                        if isSel2 { this.Cb2079AddOutline(root, bx2, 302.0, 276.0, 36.0, 2.0, cyan); }
                        szi += 1;
                    }

                    let zi: Int32 = 0;
                    while zi <= 3 {
                        let bx3: Float = 380.0 + Cast<Float>(zi) * 220.0;
                        let isSel3: Bool = curDecalZone == zi;
                        this.Cb2079AddButton(root, garageSys.GetDecalZoneName(zi), bx3, 348.0, 208.0, 36.0, isSel3 ? activeBg : btnBg, isSel3 ? yellow : white, 24, sel, zi);
                        if isSel3 { this.Cb2079AddOutline(root, bx3, 348.0, 208.0, 36.0, 2.0, yellow); }
                        zi += 1;
                    }

                    let dU: Int32 = stateSys.GetSlotDecalU(sel);
                    let dV: Int32 = stateSys.GetSlotDecalV(sel);
                    let dN: Int32 = stateSys.GetSlotDecalN(sel);
                    let dR: Int32 = stateSys.GetSlotDecalRot(sel);
                    this.Cb2079AddText(root, "POSITION & ROTATION (OPEN HOOD ECU FOR LIVE 3D PREVIEW)", 380.0, 398.0, 15, yellow);

                    this.Cb2079AddRect(root, 380.0, 422.0, 870.0, 38.0, panelBg);
                    this.Cb2079AddText(root, "U SLIDE: " + IntToString(dU * 4) + " cm", 394.0, 431.0, 15, white);
                    this.Cb2079AddButton(root, "[-]", 1020.0, 425.0, 104.0, 32.0, btnBg, cyan, 25, 0, -1);
                    this.Cb2079AddButton(root, "[+]", 1134.0, 425.0, 104.0, 32.0, btnBg, cyan, 25, 0, 1);

                    this.Cb2079AddRect(root, 380.0, 466.0, 870.0, 38.0, panelBg);
                    this.Cb2079AddText(root, "V SLIDE: " + IntToString(dV * 4) + " cm", 394.0, 475.0, 15, white);
                    this.Cb2079AddButton(root, "[-]", 1020.0, 469.0, 104.0, 32.0, btnBg, cyan, 25, 1, -1);
                    this.Cb2079AddButton(root, "[+]", 1134.0, 469.0, 104.0, 32.0, btnBg, cyan, 25, 1, 1);

                    this.Cb2079AddRect(root, 380.0, 510.0, 870.0, 38.0, panelBg);
                    this.Cb2079AddText(root, "N LIFT: " + IntToString(dN * 2) + " mm", 394.0, 519.0, 15, white);
                    this.Cb2079AddButton(root, "[-]", 1020.0, 513.0, 104.0, 32.0, btnBg, cyan, 25, 2, -1);
                    this.Cb2079AddButton(root, "[+]", 1134.0, 513.0, 104.0, 32.0, btnBg, cyan, 25, 2, 1);

                    this.Cb2079AddRect(root, 380.0, 554.0, 870.0, 38.0, panelBg);
                    this.Cb2079AddText(root, "ROTATION: " + IntToString(dR * 15) + " DEG", 394.0, 563.0, 15, white);
                    this.Cb2079AddButton(root, "[-15]", 1020.0, 557.0, 104.0, 32.0, btnBg, yellow, 25, 3, -1);
                    this.Cb2079AddButton(root, "[+15]", 1134.0, 557.0, 104.0, 32.0, btnBg, yellow, 25, 3, 1);

                    this.Cb2079AddButton(root, "RESET DECAL POSITION", 380.0, 604.0, 340.0, 38.0, activeBg, yellow, 26, sel, 0);
                } else {
                    this.Cb2079AddText(root, "CUSTOM 3D DECAL PLATES ARE AVAILABLE ON BEATERS 1-4.", 380.0, 224.0, 16, muted);
                }
            } else if this.m_cb2079ShopPopup == 10 {
                let wsOrder: array<Int32>;
                ArrayPush(wsOrder, 3);
                ArrayPush(wsOrder, 1);
                ArrayPush(wsOrder, 0);
                ArrayPush(wsOrder, 2);
                ArrayPush(wsOrder, 4);
                let wi: Int32 = 0;
                while wi < 5 {
                    let wv: Int32 = wsOrder[wi];
                    let wx10: Float = 380.0 + Cast<Float>(wi) * 176.0;
                    let isSelW: Bool = curWs == wv;
                    this.Cb2079AddButton(root, garageSys.GetWheelSizeShortLabel(wv), wx10, 164.0, 166.0, 46.0, isSelW ? activeBg : btnBg, isSelW ? yellow : white, 27, sel, wv);
                    if isSelW { this.Cb2079AddOutline(root, wx10, 164.0, 166.0, 46.0, 3.0, yellow); }
                    wi += 1;
                }
                let rimHdr10: String = axlesUnlinked
                    ? ((isRearEdit ? "REAR" : "FRONT") + " WHEEL STYLE (3x3 - ALL CARS):")
                    : "WHEEL STYLE (3x3 - ALL CARS):";
                this.Cb2079AddText(root, rimHdr10, 380.0, 226.0, 15, axlesUnlinked ? (isRearEdit ? yellow : cyan) : cyan);
                let rs10: Int32 = 0;
                while rs10 <= 8 {
                    let rc10: Int32 = rs10 % 3;
                    let rr10: Int32 = rs10 / 3;
                    let rx10: Float = 380.0 + Cast<Float>(rc10) * 294.0;
                    let ry10: Float = 254.0 + Cast<Float>(rr10) * 52.0;
                    let isSelR10: Bool = curRs == rs10;
                    this.Cb2079AddButton(root, garageSys.GetRimStyleDisplayName(rs10), rx10, ry10, 282.0, 42.0, isSelR10 ? activeBg : btnBg, isSelR10 ? cyan : white, 32, sel, rs10);
                    if isSelR10 { this.Cb2079AddOutline(root, rx10, ry10, 282.0, 42.0, 2.0, cyan); }
                    rs10 += 1;
                }
                this.Cb2079AddText(root, "SUMMON OUTDOORS TO APPLY UPDATED TIRE RADIUS PHYSICS.", 380.0, 426.0, 15, muted);
            } else if this.m_cb2079ShopPopup == 11 {
                let swi: Int32 = 0;
                while swi < 4 {
                    let sy: Float = 164.0 + Cast<Float>(swi) * 54.0;
                    let isSelSw: Bool = curSw == swi;
                    this.Cb2079AddButton(root, garageSys.GetTireSidewallDisplayName(swi), 380.0, sy, 870.0, 44.0, isSelSw ? activeBg : btnBg, isSelSw ? yellow : white, 31, sel, swi);
                    if isSelSw { this.Cb2079AddOutline(root, 380.0, sy, 870.0, 44.0, 3.0, yellow); }
                    swi += 1;
                }
                let rimHdr11: String = axlesUnlinked
                    ? ((isRearEdit ? "REAR" : "FRONT") + " WHEEL STYLE (3x3 - ALL CARS):")
                    : "WHEEL STYLE (3x3 - ALL CARS):";
                this.Cb2079AddText(root, rimHdr11, 380.0, 388.0, 15, axlesUnlinked ? (isRearEdit ? yellow : cyan) : cyan);
                let rs11: Int32 = 0;
                while rs11 <= 8 {
                    let rc11: Int32 = rs11 % 3;
                    let rr11: Int32 = rs11 / 3;
                    let rx11: Float = 380.0 + Cast<Float>(rc11) * 294.0;
                    let ry11: Float = 414.0 + Cast<Float>(rr11) * 48.0;
                    let isSelR11: Bool = curRs == rs11;
                    this.Cb2079AddButton(root, garageSys.GetRimStyleDisplayName(rs11), rx11, ry11, 282.0, 40.0, isSelR11 ? activeBg : btnBg, isSelR11 ? cyan : white, 32, sel, rs11);
                    if isSelR11 { this.Cb2079AddOutline(root, rx11, ry11, 282.0, 40.0, 2.0, cyan); }
                    rs11 += 1;
                }
                this.Cb2079AddText(root, "KNOBBIES: HIGH CRAWLER LIFT + REDUCED ASPHALT GRIP + PER-AXLE SPIKE-STRIP IMMUNITY.", 380.0, 568.0, 14, muted);
            }
        }
    } else if this.m_cb2079SelectedTab == 2 {
        this.Cb2079AddText(root, "BLACKLIST LADDER (#10 ROZAR -> #1 YORINOBU)", 380.0, 108.0, 20, yellow);
        if IsDefined(blSys) {
            let r: Int32 = 10;
            let row: Int32 = 0;
            while r >= 1 {
                let ry: Float = 144.0 + Cast<Float>(row) * 32.0;
                let defeated: Bool = stateSys.GetFact(Cb2079Facts.BlacklistDefeatedFact(r)) > 0;
                let line: String = "#" + IntToString(r) + " " + blSys.GetBossName(r) + " | WAGER " + IntToString(blSys.GetBossWager(r)) + " E$ | " + (defeated ? "DEFEATED" : "ACTIVE");
                this.Cb2079AddText(root, line, 380.0, ry, 18, defeated ? cyan : white);
                r -= 1;
                row += 1;
            }
        }
        this.Cb2079AddText(root, "BEATER RE-BUY (STOCK T0) & ANTI-SOFTLOCK LOANER", 380.0, 480.0, 20, yellow);
        this.Cb2079AddButton(root, "RE-BUY MAIMAI (4000 E$)", 380.0, 514.0, 220.0, 36.0, btnBg, white, 10, 1, 0);
        this.Cb2079AddButton(root, "RE-BUY GALENA (6500 E$)", 610.0, 514.0, 220.0, 36.0, btnBg, white, 10, 2, 0);
        this.Cb2079AddButton(root, "RE-BUY HELLA (8000 E$)", 840.0, 514.0, 220.0, 36.0, btnBg, white, 10, 3, 0);
        this.Cb2079AddButton(root, "RE-BUY HOZUKI (11000 E$)", 380.0, 560.0, 240.0, 36.0, btnBg, white, 10, 4, 0);
        this.Cb2079AddButton(root, "CLAIM LOANER MAIMAI (0 E$)", 640.0, 560.0, 300.0, 36.0, activeBg, yellow, 11, 0, 0);
    } else if this.m_cb2079SelectedTab == 3 {
        let tDrift: Int32 = stateSys.GetSlotHandlingSlider(sel, 0);
        let tAero: Int32 = stateSys.GetSlotHandlingSlider(sel, 2);
        let isDriftPreset: Bool = (tDrift == 3 && tAero == -1);
        let isGripPreset: Bool = (tDrift == -3 && tAero == 2);

        this.Cb2079AddText(root, stateSys.GetSlotDisplayName(sel) + "  |  DRIVE MODE PRESETS & ECU HANDLING", 380.0, 108.0, 19, yellow);
        this.Cb2079AddButton(root, "[CARBON DRIFT] (DRIFT +3 / AERO -1)", 380.0, 142.0, 424.0, 40.0, isDriftPreset ? activeBg : btnBg, isDriftPreset ? cyan : white, 20, sel, 1);
        if isDriftPreset { this.Cb2079AddOutline(root, 380.0, 142.0, 424.0, 40.0, 3.0, cyan); }
        this.Cb2079AddButton(root, "[APEX GRIP] (DRIFT -3 / AERO +2)", 826.0, 142.0, 424.0, 40.0, isGripPreset ? activeBg : btnBg, isGripPreset ? cyan : white, 20, sel, 0);
        if isGripPreset { this.Cb2079AddOutline(root, 826.0, 142.0, 424.0, 40.0, 3.0, cyan); }

        let engLvl: Int32 = stateSys.GetSlotModularPart(sel, 0);
        let trnLvl: Int32 = stateSys.GetSlotModularPart(sel, 1);

        let carryPct: Int32 = Cast<Int32>(((1.0 + Cast<Float>(trnLvl) * 0.15) * (1.0 + Cast<Float>(tDrift) * 0.08)) * 100.0);
        let slipCeil: Int32 = 62 + tDrift * 2;
        let aeroPct: Int32 = Cast<Int32>((1.0 + Cast<Float>(tAero) * 0.10) * 100.0);
        let topSpdKmh: Int32 = Cast<Int32>((68.0 + Cast<Float>(engLvl) * 6.5 - Cast<Float>(tAero) * 1.0) * 3.6);

        let driftReadout: String = "CARRY " + IntToString(carryPct) + "% | CEIL " + IntToString(slipCeil) + " DEG";
        let aeroReadout: String = "AERO " + IntToString(aeroPct) + "% | CAP " + IntToString(topSpdKmh) + " KM/H";

        this.Cb2079AddSliderRow(root, "DRIFT BALANCE", "TIGHT / GRIP", "LOOSE / ANGLE", driftReadout, 0, tDrift, 380.0, 206.0);
        this.Cb2079AddSliderRow(root, "AERO DOWNFORCE", "LOW DRAG / TOP", "HIGH DOWNFORCE", aeroReadout, 2, tAero, 380.0, 336.0);

        let chaseCamOn: Bool = stateSys.IsChaseCamAutoFollow();
        let chaseLabel: String = chaseCamOn ? "[X] NFS CHASE CAM (ON)" : "[ ] NFS CHASE CAM (OFF)";
        let unlimitedNosOn: Bool = stateSys.IsUnlimitedNosEnabled();
        let unlimitedNosLabel: String = unlimitedNosOn ? "[X] UNLIMITED NOS (ON)" : "[ ] UNLIMITED NOS (OFF)";
        this.Cb2079AddText(root, unlimitedNosOn ? "NITROUS: UNLIMITED (STRENGTH SCALES WITH NITROUS & ENGINE PARTS)" : "NITROUS: FIXED 10.0s FULL-TANK BURN (SCALES WITH NITROUS & ENGINE PARTS)", 380.0, 466.0, 15, this.Cb2079MakeColor(0.65, 0.72, 0.80, 1.0));
        this.Cb2079AddButton(root, chaseLabel, 380.0, 504.0, 424.0, 40.0, chaseCamOn ? activeBg : btnBg, chaseCamOn ? cyan : white, 33, 0, 0);
        if chaseCamOn { this.Cb2079AddOutline(root, 380.0, 504.0, 424.0, 40.0, 2.0, cyan); }
        this.Cb2079AddButton(root, unlimitedNosLabel, 826.0, 504.0, 424.0, 40.0, unlimitedNosOn ? activeBg : btnBg, unlimitedNosOn ? cyan : white, 38, 0, 0);
        if unlimitedNosOn { this.Cb2079AddOutline(root, 826.0, 504.0, 424.0, 40.0, 2.0, cyan); }
        let requireHoodOn: Bool = stateSys.IsHoodRequiredForEcu();
        let requireHoodLabel: String = requireHoodOn ? "[ECU REQUIRE HOOD: ON]" : "[ECU REQUIRE HOOD: OFF]";
        this.Cb2079AddButton(root, requireHoodLabel, 380.0, 556.0, 424.0, 40.0, requireHoodOn ? activeBg : btnBg, requireHoodOn ? yellow : white, 34, 0, 0);
        if requireHoodOn { this.Cb2079AddOutline(root, 380.0, 556.0, 424.0, 40.0, 2.0, yellow); }
        let meleeOnlyOn: Bool = stateSys.IsMeleeOnlyEnabled();
        let meleeOnlyLabel: String = meleeOnlyOn ? "[MELEE-ONLY WORLD: ON]" : "[MELEE-ONLY WORLD: OFF]";
        this.Cb2079AddButton(root, meleeOnlyLabel, 826.0, 556.0, 424.0, 40.0, meleeOnlyOn ? activeBg : btnBg, meleeOnlyOn ? yellow : white, 35, 0, 0);
        if meleeOnlyOn { this.Cb2079AddOutline(root, 826.0, 556.0, 424.0, 40.0, 2.0, yellow); }
        this.Cb2079AddButton(root, "[RESET HANDLING TO STOCK (0 / 0)]", 380.0, 608.0, 870.0, 40.0, btnBg, yellow, 13, sel, 0);
    } else if this.m_cb2079SelectedTab == 4 {
        // Tab 4: NCPD CrimeNet Police Violations DB & Rolling 5-Case Rap Sheet
        let muted: HDRColor = this.Cb2079MakeColor(0.62, 0.70, 0.78, 1.0);
        let dimRow: HDRColor = this.Cb2079MakeColor(0.42, 0.48, 0.56, 1.0);
        let cardBg: HDRColor = this.Cb2079MakeColor(0.08, 0.11, 0.16, 1.0);
        let rowBg: HDRColor = this.Cb2079MakeColor(0.09, 0.12, 0.18, 1.0);
        let crimson: HDRColor = this.Cb2079MakeColor(0.95, 0.22, 0.28, 1.0);
        let green: HDRColor = this.Cb2079MakeColor(0.24, 0.92, 0.56, 1.0);
        let amber: HDRColor = this.Cb2079MakeColor(1.0, 0.62, 0.14, 1.0);

        let warrantTier: Int32 = stateSys.GetWarrantStandingTier();
        let warrantTitle: String = stateSys.GetWarrantStandingTitle();
        let warrantColor: HDRColor = green;
        if warrantTier == 1 { warrantColor = yellow; }
        else if warrantTier == 2 { warrantColor = amber; }
        else if warrantTier == 3 { warrantColor = this.Cb2079MakeColor(0.98, 0.28, 0.58, 1.0); }
        else if warrantTier >= 4 { warrantColor = crimson; }

        // CrimeNet header strip
        this.Cb2079AddRect(root, 380.0, 102.0, 870.0, 42.0, this.Cb2079MakeColor(0.07, 0.10, 0.16, 1.0));
        this.Cb2079AddRect(root, 380.0, 102.0, 870.0, 3.0, warrantColor);
        this.Cb2079AddText(root, "NCPD CRIMENET // VIOLATIONS & PURSUIT RAP SHEET", 394.0, 112.0, 19, cyan);
        this.Cb2079AddRect(root, 962.0, 109.0, 276.0, 28.0, this.Cb2079MakeColor(0.13, 0.15, 0.22, 1.0));
        this.Cb2079AddOutline(root, 962.0, 109.0, 276.0, 28.0, 2.0, warrantColor);
        this.Cb2079AddText(root, warrantTitle, 974.0, 114.0, 16, warrantColor);

        // 4-Card KPI strip (4 * 210 + 3 * 10 = 870px)
        let kTot: Int32 = stateSys.GetDbPursuitsTotal();
        let kEsc: Int32 = stateSys.GetDbPursuitsEscaped();
        let kBst: Int32 = stateSys.GetDbPursuitsBusted();
        let kCost: Int32 = stateSys.GetDbTotalCost();
        let kBnt: Int32 = stateSys.GetDbTotalBounty();
        let kMph: Int32 = stateSys.GetDbTopSpeedMph();
        let kLong: Int32 = stateSys.GetDbLongestSec();
        let kHeat: Int32 = stateSys.GetDbPeakHeat();
        let kSpEvd: Int32 = stateSys.GetDbSpikesEvaded();
        let kSpDef: Int32 = stateSys.GetDbSpikesDeflected();
        let kSpHit: Int32 = stateSys.GetDbSpikesHit();

        this.Cb2079AddRect(root, 380.0, 152.0, 210.0, 64.0, cardBg);
        this.Cb2079AddOutline(root, 380.0, 152.0, 210.0, 64.0, 1.0, panelBg);
        this.Cb2079AddText(root, "PURSUITS (TOT / ESC / BUST)", 390.0, 160.0, 12, muted);
        this.Cb2079AddText(root, IntToString(kTot) + "  |  " + IntToString(kEsc) + "E / " + IntToString(kBst) + "B", 390.0, 182.0, 20, white);

        this.Cb2079AddRect(root, 600.0, 152.0, 210.0, 64.0, cardBg);
        this.Cb2079AddOutline(root, 600.0, 152.0, 210.0, 64.0, 1.0, panelBg);
        this.Cb2079AddText(root, "LIFETIME FINES / BOUNTY", 610.0, 160.0, 12, muted);
        this.Cb2079AddText(root, "$" + IntToString(kCost) + " / $" + IntToString(kBnt), 610.0, 184.0, 16, yellow);

        this.Cb2079AddRect(root, 820.0, 152.0, 210.0, 64.0, cardBg);
        this.Cb2079AddOutline(root, 820.0, 152.0, 210.0, 64.0, 1.0, panelBg);
        this.Cb2079AddText(root, "TOP SPEED / LONGEST", 830.0, 160.0, 12, muted);
        this.Cb2079AddText(root, IntToString(kMph) + " MPH  |  " + this.Cb2079FormatMMSS(kLong), 830.0, 183.0, 17, cyan);

        this.Cb2079AddRect(root, 1040.0, 152.0, 210.0, 64.0, cardBg);
        this.Cb2079AddOutline(root, 1040.0, 152.0, 210.0, 64.0, 1.0, panelBg);
        this.Cb2079AddText(root, "PEAK HEAT / SPIKES (E/D/H)", 1050.0, 160.0, 12, muted);
        this.Cb2079AddText(root, "x" + IntToString(kHeat) + "  |  " + IntToString(kSpEvd) + "/" + IntToString(kSpDef) + "/" + IntToString(kSpHit), 1050.0, 183.0, 17, amber);

        // 2-col x 5-row Itemized Traffic Violations (all 10 NFS MW categories)
        this.Cb2079AddText(root, "ITEMIZED TRAFFIC VIOLATIONS (LIFETIME NCPD CITATIONS)", 380.0, 226.0, 14, yellow);
        let vc: Int32 = 0;
        while vc < 10 {
            let vCol: Int32 = vc / 5;
            let vRow: Int32 = vc % 5;
            let vx: Float = 380.0 + Cast<Float>(vCol) * 440.0;
            let vy: Float = 248.0 + Cast<Float>(vRow) * 36.0;
            let vCnt: Int32 = stateSys.GetViolationCount(vc);
            let vFine: Int32 = stateSys.GetViolationTotalFine(vc);
            let hasAny: Bool = vCnt > 0 || (vc == 9 && (kSpDef > 0 || kSpHit > 0));

            this.Cb2079AddRect(root, vx, vy, 430.0, 32.0, rowBg);
            this.Cb2079AddRect(root, vx, vy, 3.0, 32.0, hasAny ? cyan : panelBg);
            let vLabel: String = vc == 9 ? "SPIKE STRIPS (E/D/H)" : stateSys.GetViolationLabel(vc);
            let vCntStr: String = vc == 9
                ? (IntToString(kSpEvd) + "/" + IntToString(kSpDef) + "/" + IntToString(kSpHit))
                : ("x" + IntToString(vCnt));
            this.Cb2079AddText(root, vLabel, vx + 12.0, vy + 7.0, 15, hasAny ? white : dimRow);
            this.Cb2079AddText(root, vCntStr, vx + 236.0, vy + 7.0, 15, hasAny ? cyan : dimRow);
            this.Cb2079AddText(root, "$" + IntToString(vFine), vx + 322.0, vy + 7.0, 15, hasAny ? yellow : dimRow);
            vc += 1;
        }

        // Rolling 5-Case Pursuit Case Log (newest first)
        this.Cb2079AddText(root, "RECENT PURSUIT CASE LOG (NEWEST FIRST)", 380.0, 438.0, 14, yellow);
        this.Cb2079AddRect(root, 380.0, 460.0, 870.0, 26.0, panelBg);
        this.Cb2079AddText(root, "CASE", 390.0, 465.0, 13, muted);
        this.Cb2079AddText(root, "STATUS", 462.0, 465.0, 13, muted);
        this.Cb2079AddText(root, "HEAT", 564.0, 465.0, 13, muted);
        this.Cb2079AddText(root, "TIME", 626.0, 465.0, 13, muted);
        this.Cb2079AddText(root, "COST", 704.0, 465.0, 13, muted);
        this.Cb2079AddText(root, "BOUNTY", 804.0, 465.0, 13, muted);
        this.Cb2079AddText(root, "INFR", 916.0, 465.0, 13, muted);
        this.Cb2079AddText(root, "VEHICLE", 984.0, 465.0, 13, muted);

        let cr: Int32 = 0;
        while cr < 5 {
            let cy: Float = 490.0 + Cast<Float>(cr) * 36.0;
            let cMeta: Int32 = stateSys.GetPursuitCaseMeta(cr);
            let cOut: Int32 = Edgerunners2079StateSystem.UnpackCaseOutcome(cMeta);
            this.Cb2079AddRect(root, 380.0, cy, 870.0, 32.0, rowBg);
            if cOut > 0 {
                let cSeq: Int32 = Edgerunners2079StateSystem.UnpackCaseSeq(cMeta);
                let cHeat: Int32 = Edgerunners2079StateSystem.UnpackCaseHeat(cMeta);
                let cSlot: Int32 = Edgerunners2079StateSystem.UnpackCaseVehSlot(cMeta);
                let cDur: Int32 = stateSys.GetPursuitCaseDur(cr);
                let cCost: Int32 = stateSys.GetPursuitCaseCost(cr);
                let cBnt: Int32 = stateSys.GetPursuitCaseBounty(cr);
                let cInf: Int32 = stateSys.GetPursuitCaseInf(cr);
                let isEsc: Bool = cOut == 1;
                this.Cb2079AddRect(root, 380.0, cy, 3.0, 32.0, isEsc ? green : crimson);
                this.Cb2079AddText(root, "#" + IntToString(cSeq), 390.0, cy + 7.0, 14, white);
                this.Cb2079AddText(root, isEsc ? "ESCAPED" : "BUSTED", 462.0, cy + 7.0, 14, isEsc ? green : crimson);
                this.Cb2079AddText(root, "x" + IntToString(cHeat), 564.0, cy + 7.0, 14, yellow);
                this.Cb2079AddText(root, this.Cb2079FormatMMSS(cDur), 626.0, cy + 7.0, 14, white);
                this.Cb2079AddText(root, "$" + IntToString(cCost), 704.0, cy + 7.0, 14, white);
                this.Cb2079AddText(root, "$" + IntToString(cBnt), 804.0, cy + 7.0, 14, yellow);
                this.Cb2079AddText(root, IntToString(cInf), 916.0, cy + 7.0, 14, cyan);
                this.Cb2079AddText(root, stateSys.GetShortVehicleLabelForSlot(cSlot), 984.0, cy + 7.0, 14, white);
            } else {
                this.Cb2079AddText(root, "--   NO CASE FILED   --", 390.0, cy + 7.0, 14, dimRow);
            }
            cr += 1;
        }
    }

    // Footer Toast
    let toast: String = NotEquals(this.m_cb2079ToastMsg, "") ? this.m_cb2079ToastMsg : "SELECT A CAR & INSTALL MODS FROM V'S DESK. PERMANENT LOSS WIPES ALL PARTS.";
    this.Cb2079AddText(root, toast, 24.0, 710.0, 18, yellow);
}

@addMethod(BrowserController)
protected cb func OnCb2079ShopButtonRelease(evt: ref<inkPointerEvent>) -> Bool {
    if !IsDefined(evt) || evt.IsHandled() {
        return false;
    }
    if !(evt.IsAction(n"click") || evt.IsAction(n"click_devices") || evt.IsAction(n"tap")) {
        return false;
    }
    let target: wref<inkWidget> = evt.GetTarget();
    if !IsDefined(target) {
        return false;
    }
    let data: ref<Cb2079ShopActionData> = target.GetUserData(n"Edgerunners2079.Cb2079ShopActionData") as Cb2079ShopActionData;
    if !IsDefined(data) {
        return false;
    }
    let owner: ref<Computer> = this.GetOwnerGameObject();
    if !IsDefined(owner) {
        return false;
    }
    let gi: GameInstance = owner.GetGame();
    let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
    let garageSys: ref<Edgerunners2079GarageTuningSystem> = Edgerunners2079GarageTuningSystem.Get(gi);
    let lossSys: ref<Edgerunners2079LossAndPursuitSystem> = Edgerunners2079LossAndPursuitSystem.Get(gi);

    let axlesUnlinkedClick: Bool = IsDefined(stateSys) && stateSys.GetSlotAxlesUnlinked(this.m_cb2079SelectedSlot);
    let editAxleClick: Int32 = axlesUnlinkedClick ? Clamp(this.m_cb2079EditAxle, 0, 1) : 0;

    switch data.actionType {
        case 1:
            this.m_cb2079SelectedSlot = data.paramA;
            this.m_cb2079ShopPopup = 0;
            this.m_cb2079ToastMsg = "SELECTED SLOT " + IntToString(data.paramA);
            break;
        case 2:
            this.m_cb2079SelectedTab = data.paramA;
            this.m_cb2079ShopPopup = 0;
            break;
        case 3:
            if IsDefined(garageSys) && garageSys.UpgradeSlotModularPart(data.paramA, data.paramB) {
                this.m_cb2079ToastMsg = "INSTALLED " + this.Cb2079CategoryName(data.paramB) + "! Summon outdoors to deploy!";
            } else {
                this.m_cb2079ToastMsg = "UPGRADE BLOCKED (INSUFFICIENT EDDIES OR MAXED)";
            }
            break;
        case 4:
            if IsDefined(garageSys) && garageSys.SetSlotPaintPreset(data.paramA, data.paramB) {
                this.m_cb2079ToastMsg = "PAINT PRESET #" + IntToString(data.paramB) + " SAVED TO SLOT " + IntToString(data.paramA);
            }
            break;
        case 5:
            if IsDefined(stateSys) && IsDefined(garageSys) {
                let nextL: Int32 = (stateSys.GetSlotLightChannel(data.paramA, data.paramB) + 1) % 7;
                garageSys.SetSlotLightChannelPreset(data.paramA, data.paramB, nextL);
                this.m_cb2079ToastMsg = "LIGHT CHANNEL #" + IntToString(data.paramB) + " SET TO PRESET " + IntToString(nextL);
            }
            break;
        case 6:
            if IsDefined(stateSys) && IsDefined(garageSys) {
                let curC: Int32 = (axlesUnlinkedClick && editAxleClick == 1) ? stateSys.GetSlotRearCamber(data.paramA) : stateSys.GetSlotCamber(data.paramA);
                let nextC: Int32 = curC == 0 ? -3 : (curC == -3 ? -6 : (curC == -6 ? -10 : 0));
                garageSys.SetTuneCamber(null, data.paramA, editAxleClick, nextC);
                this.m_cb2079ToastMsg = "CAMBER: " + garageSys.GetCamberDisplayName(nextC);
            }
            break;
        case 7:
            if IsDefined(stateSys) && IsDefined(garageSys) {
                let modCount: Int32 = garageSys.GetBodykitMaxIndex(data.paramA) + 1;
                let nextK: Int32 = (stateSys.GetSlotBodykit(data.paramA) + 1) % modCount;
                garageSys.SetSlotBodykitPreset(data.paramA, nextK);
                this.m_cb2079ToastMsg = "BODYKIT: " + garageSys.GetBodykitDisplayName(data.paramA, nextK);
            }
            break;
        case 8:
            if IsDefined(garageSys) && garageSys.RepairSlotBodywork(data.paramA) {
                this.m_cb2079ToastMsg = "BODYWORK REPAIRED (-750 E$)";
            } else {
                this.m_cb2079ToastMsg = "REPAIR FAILED (NEED 750 E$)";
            }
            break;
        case 9:
            if IsDefined(garageSys) && garageSys.ExecuteResprayHeatDropForSlot(data.paramA) {
                this.m_cb2079ToastMsg = "HEAT-DROP RESPRAY COMPLETE (-1000 E$)";
            } else {
                this.m_cb2079ToastMsg = "RESPRAY BLOCKED (COOLDOWN, NCPD LOS, OR NEED 1000 E$)";
            }
            break;
        case 10:
            if IsDefined(lossSys) && lossSys.RebuyBeaterSlot(data.paramA) {
                this.m_cb2079ToastMsg = "PURCHASED FRESH STOCK T0 BEATER!";
            } else {
                this.m_cb2079ToastMsg = "RE-BUY FAILED (INSUFFICIENT EDDIES OR TROPHY LOCKED)";
            }
            break;
        case 11:
            if IsDefined(lossSys) && lossSys.ClaimLoanerBeater() {
                this.m_cb2079ToastMsg = "LOANER MAIMAI DELIVERED (0 E$)!";
            } else {
                this.m_cb2079ToastMsg = "LOANER UNAVAILABLE (YOU ALREADY OWN AN ACTIVE CAR)";
            }
            break;
        case 12:
            if IsDefined(stateSys) {
                let newVal: Int32 = stateSys.AdjustSlotHandlingSlider(this.m_cb2079SelectedSlot, data.paramA, data.paramB);
                this.m_cb2079ToastMsg = "HANDLING SLIDER #" + IntToString(data.paramA) + " SET TO " + (newVal > 0 ? ("+" + IntToString(newVal)) : IntToString(newVal));
            }
            break;
        case 13:
            if IsDefined(stateSys) {
                stateSys.ResetSlotHandlingSliders(data.paramA);
                this.m_cb2079ToastMsg = "SLOT " + IntToString(data.paramA) + " HANDLING SLIDERS RESET TO STOCK (0 / 0)";
            }
            break;
        case 14:
            if data.paramA >= 1 && data.paramA <= 4 && IsDefined(stateSys) && IsDefined(garageSys) {
                let nextS: Int32 = (stateSys.GetSlotStance(data.paramA) + 1) % 3;
                let okS14: Bool = axlesUnlinkedClick
                    ? garageSys.SetSlotAxleStancePreset(null, data.paramA, editAxleClick, nextS)
                    : garageSys.SetSlotStancePreset(data.paramA, nextS);
                if okS14 {
                    this.m_cb2079ToastMsg = "RIDE HEIGHT STANCE: " + garageSys.GetStanceDisplayName(nextS) + " (AUTO-CAMBER PAIRED)";
                } else {
                    this.m_cb2079ToastMsg = "STANCE CHANGE BLOCKED (SLOT UNAVAILABLE)";
                }
            }
            break;
        case 15:
            this.m_cb2079ShopPopup = Clamp(data.paramA, 0, 11);
            break;
        case 16:
            if IsDefined(garageSys) {
                let cVal: Int32 = Clamp(data.paramB, -30, 30);
                garageSys.SetTuneCamber(null, data.paramA, editAxleClick, cVal);
                this.m_cb2079ToastMsg = "CAMBER: " + garageSys.GetCamberDisplayName(cVal);
            }
            break;
        case 17:
            if data.paramA >= 1 && data.paramA <= 4 && IsDefined(garageSys) {
                let sVal: Int32 = Clamp(data.paramB, 0, 2);
                let okS17: Bool = axlesUnlinkedClick
                    ? garageSys.SetSlotAxleStancePreset(null, data.paramA, editAxleClick, sVal)
                    : garageSys.SetSlotStancePreset(data.paramA, sVal);
                if okS17 {
                    this.m_cb2079ToastMsg = "STANCE: " + garageSys.GetStanceDisplayName(sVal) + " (AUTO-CAMBER PAIRED)";
                } else {
                    this.m_cb2079ToastMsg = "STANCE CHANGE BLOCKED";
                }
            }
            this.m_cb2079ShopPopup = 0;
            break;
        case 18:
            if IsDefined(garageSys) {
                let kVal: Int32 = Clamp(data.paramB, 0, garageSys.GetBodykitMaxIndex(data.paramA));
                garageSys.SetSlotBodykitPreset(data.paramA, kVal);
                this.m_cb2079ToastMsg = "BODYKIT: " + garageSys.GetBodykitDisplayName(data.paramA, kVal);
            }
            this.m_cb2079ShopPopup = 0;
            break;
        case 19:
            if IsDefined(garageSys) {
                let lVal: Int32 = Clamp(data.paramB, 0, 6);
                garageSys.SetSlotLightChannelPreset(this.m_cb2079SelectedSlot, data.paramA, lVal);
                this.m_cb2079ToastMsg = "LIGHT CH #" + IntToString(data.paramA) + ": " + garageSys.GetLightPresetName(lVal);
            }
            break;
        case 20:
            let driftSys: ref<Edgerunners2079DriftPhysicsSystem> = Edgerunners2079DriftPhysicsSystem.Get(gi);
            if IsDefined(driftSys) {
                let isDrift: Bool = data.paramB != 0;
                driftSys.ApplyDriveModePreset(data.paramA, isDrift);
                this.m_cb2079ToastMsg = isDrift ? "PRESET: CARBON DRIFT (DRIFT +3 / AERO -1)" : "PRESET: APEX GRIP (DRIFT -3 / AERO +2)";
            }
            break;
        case 21:
            if IsDefined(garageSys) {
                let enableSd: Bool = data.paramB != 0;
                garageSys.SetSlotStockDecalsEnabled(data.paramA, enableSd);
                this.m_cb2079ToastMsg = enableSd ? "STOCK DECALS: ON" : "STOCK DECALS: OFF";
            }
            break;
        case 22:
            if data.paramA >= 1 && data.paramA <= 4 && IsDefined(garageSys) {
                garageSys.SetSlotDecalStyle(data.paramA, data.paramB);
                this.m_cb2079ToastMsg = "DECAL: " + garageSys.GetDecalStyleName(data.paramB);
            }
            break;
        case 23:
            if data.paramA >= 1 && data.paramA <= 4 && IsDefined(garageSys) {
                garageSys.SetSlotDecalSize(data.paramA, data.paramB);
                this.m_cb2079ToastMsg = "DECAL SIZE: " + garageSys.GetDecalSizeName(data.paramB);
            }
            break;
        case 24:
            if data.paramA >= 1 && data.paramA <= 4 && IsDefined(garageSys) {
                garageSys.SetSlotDecalZone(data.paramA, data.paramB);
                this.m_cb2079ToastMsg = "DECAL ZONE: " + garageSys.GetDecalZoneName(data.paramB);
            }
            break;
        case 25:
            if this.m_cb2079SelectedSlot >= 1 && this.m_cb2079SelectedSlot <= 4 && IsDefined(garageSys) {
                garageSys.NudgeSlotDecal(this.m_cb2079SelectedSlot, data.paramA, data.paramB);
                this.m_cb2079ToastMsg = "DECAL POSITION SAVED";
            }
            break;
        case 26:
            if data.paramA >= 1 && data.paramA <= 4 && IsDefined(garageSys) {
                garageSys.ResetSlotDecalPosition(data.paramA);
                this.m_cb2079ToastMsg = "DECAL POSITION RESET";
            }
            break;
        case 27:
            if data.paramA >= 0 && data.paramA <= Cb2079Facts.MaxSlot() && IsDefined(garageSys) {
                let wsVal: Int32 = Clamp(data.paramB, 0, 4);
                if garageSys.SetSlotAxleWheelSizePreset(data.paramA, editAxleClick, wsVal) {
                    let effWs: Int32 = garageSys.GetEffectiveAxleWheelSize(null, data.paramA, editAxleClick);
                    if effWs == wsVal {
                        this.m_cb2079ToastMsg = "WHEEL SIZE: " + garageSys.GetWheelSizeDisplayName(effWs);
                    } else {
                        this.m_cb2079ToastMsg = "WHEEL SIZE UNAVAILABLE ON THIS CHASSIS (KEPT " + garageSys.GetWheelSizeDisplayName(effWs) + ")";
                    }
                }
            }
            break;
        case 29:
            if IsDefined(stateSys) && IsDefined(garageSys) {
                let curOff: Int32 = (axlesUnlinkedClick && editAxleClick == 1) ? stateSys.GetSlotRearWheelOffset(data.paramA) : stateSys.GetSlotWheelOffset(data.paramA);
                let nextOff: Int32 = Clamp(curOff + data.paramB, -10, 40);
                garageSys.SetTuneOffset(null, data.paramA, editAxleClick, nextOff);
                this.m_cb2079ToastMsg = "WHEEL OFFSET: " + garageSys.GetWheelOffsetDisplayName(nextOff);
            }
            break;
        case 30:
            if IsDefined(garageSys) {
                garageSys.SetTuneOffset(null, data.paramA, editAxleClick, 0);
                this.m_cb2079ToastMsg = "WHEEL OFFSET RESET: 0mm (STOCK)";
            }
            break;
        case 31:
            if data.paramA >= 0 && data.paramA <= Cb2079Facts.MaxSlot() && IsDefined(garageSys) {
                let swVal: Int32 = Clamp(data.paramB, 0, 3);
                if garageSys.SetSlotAxleTireSidewallPreset(data.paramA, editAxleClick, swVal) {
                    let effSw: Int32 = garageSys.GetEffectiveAxleTireSidewall(null, data.paramA, editAxleClick);
                    if effSw == swVal {
                        this.m_cb2079ToastMsg = "TIRE SIDEWALL: " + garageSys.GetTireSidewallDisplayName(effSw);
                    } else {
                        this.m_cb2079ToastMsg = "TIRE SIDEWALL UNAVAILABLE ON THIS CHASSIS (KEPT " + garageSys.GetTireSidewallDisplayName(effSw) + ")";
                    }
                }
            }
            break;
        case 32:
            if data.paramA >= 0 && data.paramA <= Cb2079Facts.MaxSlot() && IsDefined(garageSys) {
                let rsVal: Int32 = Clamp(data.paramB, 0, 8);
                if garageSys.SetSlotAxleRimStyle(data.paramA, editAxleClick, rsVal) {
                    let effRs: Int32 = garageSys.GetEffectiveAxleRimStyle(null, data.paramA, editAxleClick);
                    if effRs == rsVal {
                        this.m_cb2079ToastMsg = "WHEEL STYLE: " + garageSys.GetRimStyleDisplayName(effRs);
                    } else {
                        this.m_cb2079ToastMsg = "WHEEL STYLE UNAVAILABLE ON THIS CHASSIS (KEPT " + garageSys.GetRimStyleDisplayName(effRs) + ")";
                    }
                }
            }
            break;
        case 33:
            if IsDefined(stateSys) {
                let nextCam: Bool = !stateSys.IsChaseCamAutoFollow();
                stateSys.SetChaseCamAutoFollow(nextCam);
                this.m_cb2079ToastMsg = nextCam ? "NFS CHASE FOLLOW CAMERA: ON (SMOOTH AUTO-ALIGN)" : "NFS CHASE FOLLOW CAMERA: OFF (MANUAL FREE-LOOK)";
            }
            break;
        case 34:
            if IsDefined(stateSys) {
                let nextReqHood: Bool = !stateSys.IsHoodRequiredForEcu();
                stateSys.SetHoodRequiredForEcu(nextReqHood);
                this.m_cb2079ToastMsg = nextReqHood ? "ECU REQUIRE HOOD: ON (MUST OPEN HOOD/TRUNK FIRST)" : "ECU REQUIRE HOOD: OFF (ALWAYS AVAILABLE NEAR CAR)";
            }
            break;
        case 35:
            if IsDefined(stateSys) {
                let nextMelee: Bool = !stateSys.IsMeleeOnlyEnabled();
                stateSys.SetMeleeOnlyEnabled(nextMelee);
                if nextMelee {
                    let meleeSys: ref<Edgerunners2079MeleeWorldSystem> = Edgerunners2079MeleeWorldSystem.Get(gi);
                    let player: ref<PlayerPuppet> = GetPlayer(gi);
                    if IsDefined(meleeSys) && IsDefined(player) {
                        meleeSys.StripPlayerAmmoOneShot(player);
                    }
                    this.m_cb2079ToastMsg = "MELEE-ONLY WORLD: ON (RUN toggle_melee_only.ps1 -Enable + RESTART FOR LOOT/CARS)";
                } else {
                    this.m_cb2079ToastMsg = "MELEE-ONLY WORLD: OFF (VANILLA GUNPLAY RESTORED)";
                }
            }
            break;
        case 36:
            if IsDefined(garageSys) {
                let wantUnlinkB: Bool = data.paramB != 0;
                garageSys.SetTuneAxlesUnlinked(null, data.paramA, wantUnlinkB);
                this.m_cb2079ToastMsg = wantUnlinkB ? "AXLES UNLINKED: FULL FRONT & REAR STANCE + WHEELS" : "AXLES LINKED: SYNCED FRONT & REAR";
            }
            break;
        case 37:
            this.m_cb2079EditAxle = Clamp(data.paramA, 0, 1);
            this.m_cb2079ToastMsg = this.m_cb2079EditAxle == 1 ? "EDITING: REAR AXLE" : "EDITING: FRONT AXLE";
            break;
        case 38:
            if IsDefined(stateSys) {
                let nextUnlNos: Bool = !stateSys.IsUnlimitedNosEnabled();
                stateSys.SetUnlimitedNosEnabled(nextUnlNos);
                this.m_cb2079ToastMsg = nextUnlNos ? "UNLIMITED NOS: ON (ZERO DRAIN ON BOOST & PURGE)" : "UNLIMITED NOS: OFF (10s FULL-TANK BURN & REGEN)";
            }
            break;
        default:
            break;
    }

    evt.Handle();
    this.Cb2079RenderShopPage();
    return true;
}

@addMethod(BrowserController)
public func Cb2079ExecuteShopActionForTest(actionType: Int32, paramA: Int32, paramB: Int32) -> Bool {
    if !this.m_cb2079ShopActive {
        return false;
    }
    let owner: ref<Computer> = this.GetOwnerGameObject();
    if !IsDefined(owner) {
        return false;
    }
    let gi: GameInstance = owner.GetGame();
    let stateSys: ref<Edgerunners2079StateSystem> = Edgerunners2079StateSystem.Get(gi);
    if actionType == 33 {
        if IsDefined(stateSys) {
            let nextCam: Bool = !stateSys.IsChaseCamAutoFollow();
            stateSys.SetChaseCamAutoFollow(nextCam);
            this.m_cb2079ToastMsg = nextCam ? "NFS CHASE FOLLOW CAMERA: ON (SMOOTH AUTO-ALIGN)" : "NFS CHASE FOLLOW CAMERA: OFF (MANUAL FREE-LOOK)";
        }
        this.Cb2079RenderShopPage();
        return true;
    }
    if actionType == 38 {
        if IsDefined(stateSys) {
            let nextUnl: Bool = !stateSys.IsUnlimitedNosEnabled();
            stateSys.SetUnlimitedNosEnabled(nextUnl);
            this.m_cb2079ToastMsg = nextUnl ? "UNLIMITED NOS: ON (ZERO DRAIN ON BOOST & PURGE)" : "UNLIMITED NOS: OFF (10s FULL-TANK BURN & REGEN)";
        }
        this.Cb2079RenderShopPage();
        return true;
    }
    return false;
}

// Intercept NETdir://2079garage.nc before TryGetWebsiteData (avoids page_not_found)
@wrapMethod(BrowserController)
private func LoadWebPage(const address: script_ref<String>) -> Void {
    let targetAddr: String = Deref(address);
    let owner: ref<Computer> = this.GetOwnerGameObject();
    if IsDefined(owner) {
        let uiSys: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(owner.GetGame());
        if IsDefined(uiSys) {
            let pending: String = uiSys.ConsumePendingBrowserUrl();
            if NotEquals(pending, "") {
                targetAddr = pending;
            }
        }
    }
    if Equals(targetAddr, "NETdir://2079garage.nc") {
        if IsDefined(this.m_webPageSpawnRequest) {
            this.m_webPageSpawnRequest.Cancel();
            this.m_webPageSpawnRequest = null;
        }
        this.UnloadCurrentWebsite();
        this.m_currentRequestedPage = null;
        inkTextRef.SetText(this.m_addressText, "NETdir://2079garage.nc");
        this.Cb2079RenderShopPage();
        return;
    }
    wrappedMethod(address);
}

// Safe UnloadCurrentWebsite guard (avoids vanilla L216 null-deref on m_currentPage.GetController() as WebPage)
@wrapMethod(BrowserController)
private func UnloadCurrentWebsite() -> Void {
    if this.m_cb2079ShopActive {
        let contentRoot: ref<inkCompoundWidget> = inkWidgetRef.Get(this.m_pageContentRoot) as inkCompoundWidget;
        if IsDefined(contentRoot) && IsDefined(this.m_cb2079ShopRoot) {
            contentRoot.RemoveChild(this.m_cb2079ShopRoot);
        }
        this.m_cb2079ShopRoot = null;
        this.m_cb2079ShopActive = false;
        this.m_cb2079ShopPopup = 0;
        this.m_currentPage = null;
        let ownerUn: ref<Computer> = this.GetOwnerGameObject();
        if IsDefined(ownerUn) {
            let uiSysUn: ref<Edgerunners2079GarageUI> = Edgerunners2079GarageUI.Get(ownerUn.GetGame());
            if IsDefined(uiSysUn) {
                uiSysUn.UnregisterBrowserController(this);
            }
        }
        return;
    }
    wrappedMethod();
}

// Preserve NETdir://ncity.pub on browser Home button
@wrapMethod(BrowserController)
private func OnHomeButtonPressed(e: ref<inkPointerEvent>) -> Void {
    if this.m_cb2079ShopActive {
        this.UnloadCurrentWebsite();
    }
    wrappedMethod(e);
}

// Inject clickable "2079 GARAGE" bookmark onto NETdir://ncity.pub
@wrapMethod(WebPage)
private func FillPageFromScripts(const address: script_ref<String>, journalManager: ref<JournalManager>) -> Void {
    wrappedMethod(address, journalManager);
    if Equals(Deref(address), "NETdir://ncity.pub") {
        let slotNum: Int32 = 1;
        while slotNum <= 60 {
            let imgName: CName = StringToName("ImageLink" + IntToString(slotNum));
            let w: wref<inkWidget> = this.GetWidget(imgName);
            if IsDefined(w) && !w.IsVisible() {
                this.SetSlot(slotNum, "2079 GARAGE", "NETdir://2079garage.nc", r"base\\gameplay\\gui\\common\\icons\\mappin_icons.inkatlas", n"car");
                break;
            }
            slotNum += 1;
        }
    }
}
