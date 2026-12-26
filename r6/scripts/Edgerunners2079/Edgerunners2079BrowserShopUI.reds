module Edgerunners2079

// V's Apartment Browser (NETdir://2079garage.nc) Modular Car Mod & Visual Shop
// Zero bare GetGameInstance() inside BrowserController/WebPage/inkLogicController!
// Resolves GameInstance strictly via this.GetOwnerGameObject().GetGame().

public class Cb2079ShopActionData extends inkUserData {
    public let actionType: Int32; // 1=SelectSlot, 2=SelectTab, 3=UpgradePart, 4=SetPaint, 5=CycleLightCh, 6=CycleCamber, 7=CycleBodykit, 8=Repair, 9=Respray, 10=RebuySlot, 11=ClaimLoaner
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
private let m_cb2079SelectedTab: Int32; // 0=Performance, 1=Visuals, 2=Blacklist/Rebuy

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

    // Top Sub-Tabs
    this.Cb2079AddButton(root, "[PERFORMANCE]", 380.0, 56.0, 220.0, 36.0, this.m_cb2079SelectedTab == 0 ? activeBg : panelBg, white, 2, 0, 0);
    this.Cb2079AddButton(root, "[VISUALS & STANCE]", 610.0, 56.0, 240.0, 36.0, this.m_cb2079SelectedTab == 1 ? activeBg : panelBg, white, 2, 1, 0);
    this.Cb2079AddButton(root, "[BLACKLIST & RE-BUY]", 860.0, 56.0, 250.0, 36.0, this.m_cb2079SelectedTab == 2 ? activeBg : panelBg, white, 2, 2, 0);

    // Left Rail: Garage Roster (Slots 0..4 + active/defeated Trophies 5..14)
    this.Cb2079AddText(root, "GARAGE ROSTER (SLOTS 0-14)", 24.0, 62.0, 20, yellow);
    let slotY: Float = 96.0;
    let s: Int32 = 0;
    while s <= 14 {
        let showSlot: Bool = (s <= 4) || stateSys.IsSlotUnlockedOwned(s) || stateSys.IsSlotLostOrImpounded(s);
        if showSlot && slotY < 510.0 {
            let statusTag: String = "OWNED";
            if stateSys.IsSlotImpounded(s) { statusTag = "IMPOUND"; }
            else if stateSys.IsSlotLost(s) { statusTag = "TOTALED"; }
            else if !stateSys.IsSlotUnlockedOwned(s) { statusTag = "LOCKED"; }
            let tierStr: String = (s >= 1 && s <= 4) ? (" T" + IntToString(stateSys.GetSlotTier(s))) : "";
            let rowLabel: String = "[" + IntToString(s) + "] " + stateSys.GetSlotDisplayName(s) + tierStr + " (" + statusTag + ")";
            let rBg: HDRColor = (s == this.m_cb2079SelectedSlot) ? activeBg : panelBg;
            this.Cb2079AddButton(root, rowLabel, 24.0, slotY, 336.0, 30.0, rBg, white, 1, s, 0);
            slotY += 34.0;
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
        this.Cb2079AddButton(root, "CAMBER: LVL " + IntToString(stateSys.GetSlotCamber(sel)) + " [CYCLE]", 380.0, 326.0, 340.0, 36.0, btnBg, white, 6, sel, 0);
        this.Cb2079AddButton(root, "BODYKIT: #" + IntToString(stateSys.GetSlotBodykit(sel)) + " [CYCLE]", 740.0, 326.0, 340.0, 36.0, btnBg, white, 7, sel, 0);

        this.Cb2079AddButton(root, "HEAD LIGHTS: #" + IntToString(stateSys.GetSlotLightChannel(sel, 0)), 380.0, 376.0, 340.0, 36.0, btnBg, cyan, 5, sel, 0);
        this.Cb2079AddButton(root, "BRAKE LIGHTS: #" + IntToString(stateSys.GetSlotLightChannel(sel, 1)), 740.0, 376.0, 340.0, 36.0, btnBg, cyan, 5, sel, 1);
        this.Cb2079AddButton(root, "INTERIOR LIGHTS: #" + IntToString(stateSys.GetSlotLightChannel(sel, 2)), 380.0, 426.0, 340.0, 36.0, btnBg, cyan, 5, sel, 2);
        this.Cb2079AddButton(root, "UNDERGLOW / UTILITY: #" + IntToString(stateSys.GetSlotLightChannel(sel, 3)), 740.0, 426.0, 340.0, 36.0, btnBg, cyan, 5, sel, 3);

        this.Cb2079AddButton(root, "REPAIR BODYWORK (750 E$)", 380.0, 490.0, 340.0, 40.0, activeBg, white, 8, sel, 0);
        this.Cb2079AddButton(root, "HEAT-DROP RESPRAY (1000 E$)", 740.0, 490.0, 340.0, 40.0, activeBg, yellow, 9, sel, 0);
    } else {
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
                let nextK: Int32 = (stateSys.GetSlotBodykit(data.paramA) + 1) % 4;
                garageSys.SetSlotBodykitPreset(data.paramA, nextK);
                this.m_cb2079ToastMsg = "BODYKIT PRESET SET TO #" + IntToString(nextK);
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
