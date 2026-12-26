module Edgerunners2079

// V's Apartment Browser (NETdir://2079garage.nc) Modular Car Mod & Visual Shop
// Zero bare GetGameInstance() inside BrowserController/WebPage/inkLogicController!
// Resolves GameInstance strictly via this.GetOwnerGameObject().GetGame().

public class Cb2079ShopActionData extends inkUserData {
    public let actionType: Int32; // 1=SelectSlot, 2=SelectTab, 3=UpgradePart, 4=SetPaint, 5=CycleLightCh, 6=CycleCamber, 7=CycleBodykit, 8=Repair, 9=Respray, 10=RebuySlot, 11=ClaimLoaner, 12=AdjustSlider, 13=ResetSliders, 14=CycleStance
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
private let m_cb2079SelectedTab: Int32; // 0=Performance, 1=Visuals, 2=Blacklist/Rebuy, 3=Handling Tuning

@addField(BrowserController)
private let m_cb2079ToastMsg: String;

@addMethod(BrowserController)
private func Cb2079MakeColor(r: Float, g: Float, b: Float, a: Float) -> HDRColor {
    let c: HDRColor;
    c.Red = r; c.Green = g; c.Blue = b; c.Alpha = a;
    return c;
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

    if this.m_cb2079SelectedSlot < 0 || this.m_cb2079SelectedSlot > 14 {
        this.m_cb2079SelectedSlot = 1;
    }

    let root: ref<inkCanvas> = new inkCanvas();
    root.SetName(n"ui2079_browser_shop");
    root.SetAnchor(inkEAnchor.Fill);
    root.Reparent(contentRoot);
    this.m_cb2079ShopRoot = root;
    this.m_cb2079ShopActive = true;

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

    // Top Sub-Tabs (4 tabs fitting cleanly within 380..1250)
    this.Cb2079AddButton(root, "[PERFORMANCE]", 380.0, 56.0, 196.0, 36.0, this.m_cb2079SelectedTab == 0 ? activeBg : panelBg, white, 2, 0, 0);
    this.Cb2079AddButton(root, "[VISUALS & STANCE]", 586.0, 56.0, 212.0, 36.0, this.m_cb2079SelectedTab == 1 ? activeBg : panelBg, white, 2, 1, 0);
    this.Cb2079AddButton(root, "[BLACKLIST & RE-BUY]", 808.0, 56.0, 224.0, 36.0, this.m_cb2079SelectedTab == 2 ? activeBg : panelBg, white, 2, 2, 0);
    this.Cb2079AddButton(root, "[HANDLING TUNING]", 1042.0, 56.0, 214.0, 36.0, this.m_cb2079SelectedTab == 3 ? activeBg : panelBg, white, 2, 3, 0);

    // Left Rail: Garage Roster (Slots 0..4 + active/defeated Trophies 5..14; 1 single snapshot mask, fits all 15 slots above y=526)
    this.Cb2079AddText(root, "GARAGE ROSTER (SLOTS 0-14)", 24.0, 62.0, 20, yellow);
    let unlockedMask: Int32 = stateSys.GetUnlockedSlotMask();
    let slotY: Float = 94.0;
    let s: Int32 = 0;
    while s <= 14 {
        let isOwned: Bool = (unlockedMask & Edgerunners2079StateSystem.SlotBit(s)) != 0;
        let showSlot: Bool = (s <= 4) || isOwned || stateSys.IsSlotLostOrImpounded(s);
        if showSlot && slotY < 515.0 {
            let statusTag: String = "OWNED";
            if stateSys.IsSlotImpounded(s) { statusTag = "IMPOUND"; }
            else if stateSys.IsSlotLost(s) { statusTag = "TOTALED"; }
            else if !isOwned { statusTag = "LOCKED"; }
            let tierStr: String = (s >= 1 && s <= 4) ? (" T" + IntToString(stateSys.GetSlotTier(s))) : "";
            let rowLabel: String = "[" + IntToString(s) + "] " + stateSys.GetSlotDisplayName(s) + tierStr + " (" + statusTag + ")";
            let rBg: HDRColor = (s == this.m_cb2079SelectedSlot) ? activeBg : panelBg;
            this.Cb2079AddButton(root, rowLabel, 24.0, slotY, 336.0, 24.0, rBg, white, 1, s, 0);
            slotY += 27.0;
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
        this.Cb2079AddText(root, "CRYSTALCOAT PAINT SWATCHES (0=STOCK, 1-8 CURATED)", 380.0, 108.0, 20, yellow);
        let pIdx: Int32 = 0;
        while pIdx <= 8 {
            let px: Float = 380.0 + Cast<Float>(pIdx % 3) * 240.0;
            let py: Float = 144.0 + Cast<Float>(pIdx / 3) * 44.0;
            let pLabel: String = pIdx == 0 ? "PAINT: 0 (STOCK)" : ("PAINT #" + IntToString(pIdx));
            let pBg: HDRColor = stateSys.GetSlotPaint(sel) == pIdx ? activeBg : btnBg;
            this.Cb2079AddButton(root, pLabel, px, py, 225.0, 36.0, pBg, white, 4, sel, pIdx);
            pIdx += 1;
        }

        this.Cb2079AddText(root, "STANCE, BODYKIT & INDEPENDENT LIGHT CHANNELS", 380.0, 290.0, 20, yellow);
        this.Cb2079AddButton(root, "CAMBER: LVL " + IntToString(stateSys.GetSlotCamber(sel)) + " [CYCLE]", 380.0, 326.0, 232.0, 36.0, btnBg, white, 6, sel, 0);
        if sel >= 1 && sel <= 4 {
            this.Cb2079AddButton(root, "STANCE: " + garageSys.GetStanceDisplayName(stateSys.GetSlotStance(sel)) + " [CYCLE]", 624.0, 326.0, 232.0, 36.0, btnBg, yellow, 14, sel, 0);
        } else {
            this.Cb2079AddText(root, "STANCE: BEATERS 1-4", 632.0, 334.0, 16, white);
        }
        let kitLbl: String = IsDefined(garageSys) ? garageSys.GetBodykitDisplayName(sel, stateSys.GetSlotBodykit(sel)) : ("#" + IntToString(stateSys.GetSlotBodykit(sel)));
        this.Cb2079AddButton(root, "BODYKIT: " + kitLbl + " [CYCLE]", 868.0, 326.0, 240.0, 36.0, btnBg, white, 7, sel, 0);

        this.Cb2079AddButton(root, "HEAD LIGHTS: #" + IntToString(stateSys.GetSlotLightChannel(sel, 0)), 380.0, 376.0, 340.0, 36.0, btnBg, cyan, 5, sel, 0);
        this.Cb2079AddButton(root, "BRAKE LIGHTS: #" + IntToString(stateSys.GetSlotLightChannel(sel, 1)), 740.0, 376.0, 340.0, 36.0, btnBg, cyan, 5, sel, 1);
        this.Cb2079AddButton(root, "INTERIOR LIGHTS: #" + IntToString(stateSys.GetSlotLightChannel(sel, 2)), 380.0, 426.0, 340.0, 36.0, btnBg, cyan, 5, sel, 2);
        this.Cb2079AddButton(root, "UNDERGLOW: #" + IntToString(stateSys.GetSlotLightChannel(sel, 3)), 740.0, 426.0, 340.0, 36.0, btnBg, cyan, 5, sel, 3);

        this.Cb2079AddButton(root, "REPAIR BODYWORK (750 E$)", 380.0, 490.0, 340.0, 40.0, activeBg, white, 8, sel, 0);
        this.Cb2079AddButton(root, "HEAT-DROP RESPRAY (1000 E$)", 740.0, 490.0, 340.0, 40.0, activeBg, yellow, 9, sel, 0);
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
        this.Cb2079AddText(root, stateSys.GetSlotDisplayName(sel) + "  |  ECU HANDLING SLIDERS (SYNCED WITH ENGINE-BAY LAPTOP)", 380.0, 108.0, 19, yellow);
        let tDrift: Int32 = stateSys.GetSlotHandlingSlider(sel, 0);
        let tNos: Int32 = stateSys.GetSlotHandlingSlider(sel, 1);
        let tAero: Int32 = stateSys.GetSlotHandlingSlider(sel, 2);

        let engLvl: Int32 = stateSys.GetSlotModularPart(sel, 0);
        let trnLvl: Int32 = stateSys.GetSlotModularPart(sel, 1);

        let carryPct: Int32 = Cast<Int32>(((1.0 + Cast<Float>(trnLvl) * 0.15) * (1.0 + Cast<Float>(tDrift) * 0.08)) * 100.0);
        let slipCeil: Int32 = 62 + tDrift * 2;
        let nosPwrPct: Int32 = Cast<Int32>((1.0 + Cast<Float>(tNos) * 0.07) * 100.0);
        let nosBurnTenths: Int32 = Cast<Int32>((20.0 / (1.0 + Cast<Float>(tNos) * 0.08)) + 0.5);
        let aeroPct: Int32 = Cast<Int32>((1.0 + Cast<Float>(tAero) * 0.10) * 100.0);
        let topSpdKmh: Int32 = Cast<Int32>((58.0 + Cast<Float>(engLvl) * 6.0 - Cast<Float>(tAero) * 1.2) * 3.6);

        let driftReadout: String = "CARRY " + IntToString(carryPct) + "% | CEIL " + IntToString(slipCeil) + " DEG";
        let nosReadout: String = "THRUST " + IntToString(nosPwrPct) + "% | BURN " + IntToString(nosBurnTenths / 10) + "." + IntToString(nosBurnTenths % 10) + "S";
        let aeroReadout: String = "AERO " + IntToString(aeroPct) + "% | CAP " + IntToString(topSpdKmh) + " KM/H";

        this.Cb2079AddSliderRow(root, "DRIFT BALANCE", "TIGHT / GRIP", "LOOSE / ANGLE", driftReadout, 0, tDrift, 380.0, 152.0);
        this.Cb2079AddSliderRow(root, "NITROUS BALANCE", "LONG BURN", "MAX THRUST", nosReadout, 1, tNos, 380.0, 278.0);
        this.Cb2079AddSliderRow(root, "AERO DOWNFORCE", "LOW DRAG / TOP", "HIGH DOWNFORCE", aeroReadout, 2, tAero, 380.0, 404.0);

        this.Cb2079AddButton(root, "[RESET HANDLING TO STOCK (0 / 0 / 0)]", 380.0, 540.0, 380.0, 40.0, btnBg, yellow, 13, sel, 0);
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

    switch data.actionType {
        case 1:
            this.m_cb2079SelectedSlot = data.paramA;
            this.m_cb2079ToastMsg = "SELECTED SLOT " + IntToString(data.paramA);
            break;
        case 2:
            this.m_cb2079SelectedTab = data.paramA;
            break;
        case 3:
            if IsDefined(garageSys) && garageSys.UpgradeSlotModularPart(data.paramA, data.paramB) {
                this.m_cb2079ToastMsg = "INSTALLED " + this.Cb2079CategoryName(data.paramB) + "! Summon outdoors to deploy!";
            } else {
                this.m_cb2079ToastMsg = "UPGRADE BLOCKED (INSUFFICIENT EDDIES, MAXED, OR CAR LOST)";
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
                let nextC: Int32 = (stateSys.GetSlotCamber(data.paramA) + 1) % 4;
                garageSys.SetSlotCamberLevel(data.paramA, nextC);
                this.m_cb2079ToastMsg = "CAMBER STANCE SET TO LEVEL " + IntToString(nextC);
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
                this.m_cb2079ToastMsg = "SLOT " + IntToString(data.paramA) + " HANDLING SLIDERS RESET TO STOCK (0/0/0)";
            }
            break;
        case 14:
            if data.paramA >= 1 && data.paramA <= 4 && IsDefined(stateSys) && IsDefined(garageSys) {
                let nextS: Int32 = (stateSys.GetSlotStance(data.paramA) + 1) % 3;
                if garageSys.SetSlotStancePreset(data.paramA, nextS) {
                    this.m_cb2079ToastMsg = "RIDE HEIGHT STANCE: " + garageSys.GetStanceDisplayName(nextS) + " (AUTO-CAMBER PAIRED)";
                } else {
                    this.m_cb2079ToastMsg = "STANCE CHANGE BLOCKED (SLOT LOST OR IMPOUNDED)";
                }
            }
            break;
        default:
            break;
    }

    evt.Handle();
    this.Cb2079RenderShopPage();
    return true;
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
        this.m_currentPage = null;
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
