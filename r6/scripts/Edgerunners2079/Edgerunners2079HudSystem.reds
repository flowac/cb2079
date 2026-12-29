module Edgerunners2079

public class Edgerunners2079HudSystem extends ScriptableSystem {
    private let m_rootCanvas: wref<inkCompoundWidget>;
    private let m_rootHops: Int32;
    private let m_regCalls: Int32;
    private let m_regNullStart: Int32;
    private let m_overlayRoot: ref<inkCanvas>;
    private let m_statusRoot: ref<inkCanvas>;
    private let m_modeText: ref<inkText>;
    private let m_driftText: ref<inkText>;
    private let m_nitrousText: ref<inkText>;
    private let m_bustedText: ref<inkText>;
    private let m_raceText: ref<inkText>;
    private let m_nosBarTrack: ref<inkRectangle>;
    private let m_nosBarFill: ref<inkRectangle>;
    private let m_nosBarFillWidth: Float;
    private let m_nosBarActive: Bool;
    private let m_statusVisible: Bool;
    private let m_ecuHintRoot: ref<inkCanvas>;
    private let m_ecuHintText: ref<inkText>;
    private let m_ecuHintVisible: Bool;
    private let m_ecuHintLastText: String;
    private let m_overlayVisible: Bool;
    private let m_lastModeText: String;
    private let m_lastDriftText: String;
    private let m_lastNitrousText: String;
    private let m_lastBustedText: String;
    private let m_lastRaceText: String;
    private let m_lastBanner: String;
    private let m_hasRenderedTelemetry: Bool;
    private let m_lastDriftMode: Bool;
    private let m_lastDriftScore: Int32;
    private let m_lastMultTenths: Int32;
    private let m_lastSlipInt: Int32;
    private let m_lastNosInt: Int32;
    private let m_lastBustPct: Int32;
    private let m_pursuitRoot: ref<inkCanvas>;
    private let m_pursuitTopBar: ref<inkRectangle>;
    private let m_pursuitHeaderText: ref<inkText>;
    private let m_pursuitStatsText: ref<inkText>;
    private let m_pursuitBarTrack: ref<inkRectangle>;
    private let m_pursuitBarFill: ref<inkRectangle>;
    private let m_pursuitBarLabel: ref<inkText>;
    private let m_pursuitTickerText: ref<inkText>;
    private let m_pursuitVisible: Bool;
    private let m_pursuitSummaryMode: Bool;
    private let m_pursuitOpacity: Float;
    private let m_lastPursuitHeader: String;
    private let m_lastPursuitStats: String;
    private let m_lastPursuitBarLabel: String;
    private let m_lastPursuitTicker: String;
    private let m_lastPursuitBarWidth: Float;
    private let m_lastPursuitBarMode: Int32;
    private let m_forceHiddenForCapture: Bool;

    public static func Get(gi: GameInstance) -> ref<Edgerunners2079HudSystem> {
        let sc: ref<ScriptableSystemsContainer> = GameInstance.GetScriptableSystemsContainer(gi);
        if !IsDefined(sc) {
            return null;
        }
        let sys: ref<Edgerunners2079HudSystem> = sc.Get(n"Edgerunners2079.Edgerunners2079HudSystem") as Edgerunners2079HudSystem;
        if !IsDefined(sys) {
            sys = sc.Get(n"Edgerunners2079HudSystem") as Edgerunners2079HudSystem;
        }
        return sys;
    }

    public func OnDetach() -> Void {
        if this.m_forceHiddenForCapture && IsDefined(this.m_rootCanvas) && this.m_rootHops > 0 {
            this.m_rootCanvas.SetOpacity(1.0);
        }
        this.m_forceHiddenForCapture = false;
        if IsDefined(this.m_overlayRoot) {
            let parent: wref<inkCompoundWidget> = this.m_overlayRoot.GetParentWidget() as inkCompoundWidget;
            if IsDefined(parent) {
                parent.RemoveChild(this.m_overlayRoot);
            }
        }
        if IsDefined(this.m_statusRoot) {
            let sParent: wref<inkCompoundWidget> = this.m_statusRoot.GetParentWidget() as inkCompoundWidget;
            if IsDefined(sParent) {
                sParent.RemoveChild(this.m_statusRoot);
            }
        }
        if IsDefined(this.m_ecuHintRoot) {
            let hParent: wref<inkCompoundWidget> = this.m_ecuHintRoot.GetParentWidget() as inkCompoundWidget;
            if IsDefined(hParent) {
                hParent.RemoveChild(this.m_ecuHintRoot);
            }
        }
        if IsDefined(this.m_pursuitRoot) {
            let pParent: wref<inkCompoundWidget> = this.m_pursuitRoot.GetParentWidget() as inkCompoundWidget;
            if IsDefined(pParent) {
                pParent.RemoveChild(this.m_pursuitRoot);
            }
        }
        this.m_rootCanvas = null;
        this.m_rootHops = 0;
        this.m_regCalls = 0;
        this.m_regNullStart = 0;
        this.m_overlayRoot = null;
        this.m_statusRoot = null;
        this.m_statusVisible = false;
        this.m_modeText = null;
        this.m_driftText = null;
        this.m_nitrousText = null;
        this.m_bustedText = null;
        this.m_raceText = null;
        this.m_nosBarTrack = null;
        this.m_nosBarFill = null;
        this.m_nosBarFillWidth = 0.0;
        this.m_nosBarActive = false;
        this.m_ecuHintRoot = null;
        this.m_ecuHintText = null;
        this.m_ecuHintVisible = false;
        this.m_ecuHintLastText = "";
        this.m_overlayVisible = false;
        this.m_hasRenderedTelemetry = false;
        this.m_pursuitRoot = null;
        this.m_pursuitTopBar = null;
        this.m_pursuitHeaderText = null;
        this.m_pursuitStatsText = null;
        this.m_pursuitBarTrack = null;
        this.m_pursuitBarFill = null;
        this.m_pursuitBarLabel = null;
        this.m_pursuitTickerText = null;
        this.m_pursuitVisible = false;
        this.m_pursuitSummaryMode = false;
        this.m_pursuitOpacity = 0.0;
        this.m_lastPursuitHeader = "";
        this.m_lastPursuitStats = "";
        this.m_lastPursuitBarLabel = "";
        this.m_lastPursuitTicker = "";
        this.m_lastPursuitBarWidth = -1.0;
        this.m_lastPursuitBarMode = -1;
    }

    public func ShowBanner(messageText: String) -> Void {
        this.m_lastBanner = messageText;
        let gi: GameInstance = this.GetGameInstance();
        let bb: ref<IBlackboard> = GameInstance.GetBlackboardSystem(gi).Get(GetAllBlackboardDefs().UI_Notifications);
        if !IsDefined(bb) {
            return;
        }
        let msg: SimpleScreenMessage;
        msg.isShown = true;
        msg.duration = 4.0;
        msg.message = messageText;
        msg.isInstant = true;
        msg.type = SimpleMessageType.Neutral;
        bb.SetVariant(GetAllBlackboardDefs().UI_Notifications.OnscreenMessage, ToVariant(msg), true);
    }

    public func RegisterHudRootCandidate(startWidget: wref<inkWidget>) -> Void {
        this.m_regCalls += 1;
        let cur: wref<inkWidget> = startWidget;
        if !IsDefined(cur) {
            this.m_regNullStart += 1;
            return;
        }
        let hops: Int32 = 0;
        let topCompound: wref<inkCompoundWidget> = cur as inkCompoundWidget;
        while hops < 16 {
            let parentW: wref<inkWidget> = cur.GetParentWidget();
            if !IsDefined(parentW) {
                break;
            }
            cur = parentW;
            let asComp: wref<inkCompoundWidget> = cur as inkCompoundWidget;
            if IsDefined(asComp) {
                topCompound = asComp;
            }
            hops += 1;
        }
        if !IsDefined(topCompound) {
            return;
        }
        // Never overwrite an established full-screen root (hops > 0) with an unparented widget (hops == 0)
        if IsDefined(this.m_rootCanvas) && this.m_rootHops > 0 && hops == 0 {
            return;
        }
        if IsDefined(this.m_rootCanvas) && this.m_rootHops >= hops && IsDefined(this.m_overlayRoot) {
            return;
        }
        if IsDefined(this.m_overlayRoot) {
            let oldParent: wref<inkCompoundWidget> = this.m_overlayRoot.GetParentWidget() as inkCompoundWidget;
            if IsDefined(oldParent) {
                oldParent.RemoveChild(this.m_overlayRoot);
            }
        }
        if IsDefined(this.m_statusRoot) {
            let oldSParent: wref<inkCompoundWidget> = this.m_statusRoot.GetParentWidget() as inkCompoundWidget;
            if IsDefined(oldSParent) {
                oldSParent.RemoveChild(this.m_statusRoot);
            }
        }
        if IsDefined(this.m_ecuHintRoot) {
            let oldHParent: wref<inkCompoundWidget> = this.m_ecuHintRoot.GetParentWidget() as inkCompoundWidget;
            if IsDefined(oldHParent) {
                oldHParent.RemoveChild(this.m_ecuHintRoot);
            }
        }
        if IsDefined(this.m_pursuitRoot) {
            let oldPParent: wref<inkCompoundWidget> = this.m_pursuitRoot.GetParentWidget() as inkCompoundWidget;
            if IsDefined(oldPParent) {
                oldPParent.RemoveChild(this.m_pursuitRoot);
            }
        }
        this.m_rootCanvas = topCompound;
        this.m_rootHops = hops;
        this.BuildOverlayWidgets(topCompound);
        if this.m_forceHiddenForCapture && this.m_rootHops > 0 {
            topCompound.SetOpacity(0.0);
        }
    }

    private func BuildOverlayWidgets(parentRoot: ref<inkCompoundWidget>) -> Void {
        let existing: ref<inkWidget> = parentRoot.GetWidgetByPathName(n"hud2079_root");
        if IsDefined(existing) {
            parentRoot.RemoveChild(existing);
        }
        let existingStatus: ref<inkWidget> = parentRoot.GetWidgetByPathName(n"hud2079_status_root");
        if IsDefined(existingStatus) {
            parentRoot.RemoveChild(existingStatus);
        }

        // Sleek single-row horizontal NOS strip tucked cleanly above/beside the vanilla speedometer (BottomLeft)
        let canvas: ref<inkCanvas> = new inkCanvas();
        canvas.SetName(n"hud2079_root");
        canvas.SetAnchor(inkEAnchor.BottomLeft);
        let hudAp: Vector2;
        hudAp.X = 0.0;
        hudAp.Y = 1.0;
        canvas.SetAnchorPoint(hudAp);
        canvas.SetSize(244.0, 24.0);
        canvas.SetMargin(this.MakeMargin(88.0, 0.0, 0.0, 520.0));
        canvas.SetVisible(false);

        let hudBg: ref<inkRectangle> = new inkRectangle();
        hudBg.SetName(n"ui2079_hud_bg");
        hudBg.SetAnchor(inkEAnchor.TopLeft);
        hudBg.SetSize(244.0, 24.0);
        hudBg.SetTintColor(this.MakeColor(0.03, 0.05, 0.09, 0.78));
        hudBg.Reparent(canvas);

        let hudAccent: ref<inkRectangle> = new inkRectangle();
        hudAccent.SetName(n"ui2079_hud_accent");
        hudAccent.SetAnchor(inkEAnchor.TopLeft);
        hudAccent.SetSize(3.0, 24.0);
        hudAccent.SetTintColor(this.MakeColor(0.08, 0.92, 1.0, 0.95));
        hudAccent.Reparent(canvas);

        let tagTxt: ref<inkText> = new inkText();
        tagTxt.SetName(n"hud2079_nos_tag");
        tagTxt.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        tagTxt.SetFontStyle(n"Bold");
        tagTxt.SetFontSize(15);
        tagTxt.SetTintColor(this.MakeColor(0.10, 0.94, 1.0, 1.0));
        tagTxt.SetMargin(this.MakeMargin(9.0, 3.0, 0.0, 0.0));
        tagTxt.SetAnchor(inkEAnchor.TopLeft);
        tagTxt.SetText("N2O");
        tagTxt.Reparent(canvas);

        let nosBarTrack: ref<inkRectangle> = new inkRectangle();
        nosBarTrack.SetName(n"ui2079_nos_bar_track");
        nosBarTrack.SetAnchor(inkEAnchor.TopLeft);
        nosBarTrack.SetMargin(this.MakeMargin(42.0, 7.0, 0.0, 0.0));
        nosBarTrack.SetSize(156.0, 10.0);
        nosBarTrack.SetTintColor(this.MakeColor(0.08, 0.12, 0.18, 0.94));
        nosBarTrack.Reparent(canvas);
        this.m_nosBarTrack = nosBarTrack;

        let nosBarFill: ref<inkRectangle> = new inkRectangle();
        nosBarFill.SetName(n"ui2079_nos_bar_fill");
        nosBarFill.SetAnchor(inkEAnchor.TopLeft);
        nosBarFill.SetMargin(this.MakeMargin(42.0, 7.0, 0.0, 0.0));
        nosBarFill.SetSize(78.0, 10.0);
        nosBarFill.SetTintColor(this.MakeColor(0.08, 0.92, 1.0, 1.0));
        nosBarFill.Reparent(canvas);
        this.m_nosBarFill = nosBarFill;
        this.m_nosBarFillWidth = 78.0;
        this.m_nosBarActive = false;

        let nosPctTxt: ref<inkText> = new inkText();
        nosPctTxt.SetName(n"hud2079_nos");
        nosPctTxt.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        nosPctTxt.SetFontStyle(n"Bold");
        nosPctTxt.SetFontSize(15);
        nosPctTxt.SetTintColor(this.MakeColor(0.86, 0.96, 1.0, 1.0));
        nosPctTxt.SetMargin(this.MakeMargin(204.0, 3.0, 0.0, 0.0));
        nosPctTxt.SetAnchor(inkEAnchor.TopLeft);
        nosPctTxt.SetText("100%");
        nosPctTxt.Reparent(canvas);
        this.m_nitrousText = nosPctTxt;

        parentRoot.AddChildWidget(canvas);
        this.m_overlayRoot = canvas;
        this.m_modeText = null;

        // Compact dynamic event strip (Drift / Busted / Race) — auto-hidden (0px clutter) during normal cruising
        let statusCanvas: ref<inkCanvas> = new inkCanvas();
        statusCanvas.SetName(n"hud2079_status_root");
        statusCanvas.SetAnchor(inkEAnchor.TopRight);
        let stAp: Vector2;
        stAp.X = 1.0;
        stAp.Y = 0.0;
        statusCanvas.SetAnchorPoint(stAp);
        statusCanvas.SetSize(420.0, 96.0);
        statusCanvas.SetMargin(this.MakeMargin(0.0, 196.0, 680.0, 0.0));
        statusCanvas.SetVisible(false);

        let stBg: ref<inkRectangle> = new inkRectangle();
        stBg.SetName(n"hud2079_status_bg");
        stBg.SetAnchor(inkEAnchor.TopLeft);
        stBg.SetSize(420.0, 96.0);
        stBg.SetTintColor(this.MakeColor(0.03, 0.05, 0.10, 0.72));
        stBg.Reparent(statusCanvas);

        let stAcc: ref<inkRectangle> = new inkRectangle();
        stAcc.SetName(n"hud2079_status_acc");
        stAcc.SetAnchor(inkEAnchor.TopLeft);
        stAcc.SetSize(3.0, 96.0);
        stAcc.SetTintColor(this.MakeColor(1.0, 0.84, 0.10, 0.95));
        stAcc.Reparent(statusCanvas);

        this.m_driftText = this.CreateHudLine(statusCanvas, n"hud2079_drift", 8.0, 24, this.MakeColor(1.0, 0.85, 0.1, 1.0));
        this.m_bustedText = this.CreateHudLine(statusCanvas, n"hud2079_busted", 38.0, 22, this.MakeColor(1.0, 0.18, 0.22, 1.0));
        this.m_raceText = this.CreateHudLine(statusCanvas, n"hud2079_race", 66.0, 20, this.MakeColor(1.0, 0.95, 0.95, 1.0));

        parentRoot.AddChildWidget(statusCanvas);
        this.m_statusRoot = statusCanvas;
        this.m_statusVisible = false;
        this.m_hasRenderedTelemetry = false;

        // Standalone on-foot ECU hint pill (independent of driving telemetry m_overlayRoot)
        let existingHint: ref<inkWidget> = parentRoot.GetWidgetByPathName(n"ui2079_ecu_hint_root");
        if IsDefined(existingHint) {
            parentRoot.RemoveChild(existingHint);
        }
        let hintRoot: ref<inkCanvas> = new inkCanvas();
        hintRoot.SetName(n"ui2079_ecu_hint_root");
        hintRoot.SetAnchor(inkEAnchor.BottomCenter);
        let hintAp: Vector2;
        hintAp.X = 0.5;
        hintAp.Y = 1.0;
        hintRoot.SetAnchorPoint(hintAp);
        hintRoot.SetMargin(this.MakeMargin(0.0, 0.0, 0.0, 148.0));
        hintRoot.SetSize(380.0, 44.0);
        hintRoot.SetVisible(false);

        let hintBg: ref<inkRectangle> = new inkRectangle();
        hintBg.SetName(n"ui2079_ecu_hint_bg");
        hintBg.SetSize(380.0, 44.0);
        hintBg.SetTintColor(this.MakeColor(0.04, 0.07, 0.12, 0.88));
        hintBg.Reparent(hintRoot);

        let hintBar: ref<inkRectangle> = new inkRectangle();
        hintBar.SetName(n"ui2079_ecu_hint_bar");
        hintBar.SetSize(6.0, 44.0);
        hintBar.SetTintColor(this.MakeColor(0.08, 0.92, 1.0, 1.0));
        hintBar.Reparent(hintRoot);

        let hintTxt: ref<inkText> = new inkText();
        hintTxt.SetName(n"ui2079_ecu_hint_text");
        hintTxt.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        hintTxt.SetFontStyle(n"Bold");
        hintTxt.SetFontSize(22);
        hintTxt.SetTintColor(this.MakeColor(0.10, 0.95, 1.0, 1.0));
        hintTxt.SetMargin(this.MakeMargin(22.0, 9.0, 0.0, 0.0));
        hintTxt.SetText("[R] OPEN ECU TERMINAL");
        hintTxt.Reparent(hintRoot);

        parentRoot.AddChildWidget(hintRoot);
        this.m_ecuHintRoot = hintRoot;
        this.m_ecuHintText = hintTxt;
        this.m_ecuHintVisible = false;
        this.m_ecuHintLastText = "";

        // NFS MW-style Tactical Pursuit HUD Strip (TopCenter, clear of minimap/wanted stars/hud2079_root/subtitles)
        let existingPursuit: ref<inkWidget> = parentRoot.GetWidgetByPathName(n"hud2079_pursuit_root");
        if IsDefined(existingPursuit) {
            parentRoot.RemoveChild(existingPursuit);
        }
        let pRoot: ref<inkCanvas> = new inkCanvas();
        pRoot.SetName(n"hud2079_pursuit_root");
        pRoot.SetAnchor(inkEAnchor.TopCenter);
        let pAp: Vector2;
        pAp.X = 0.5;
        pAp.Y = 0.0;
        pRoot.SetAnchorPoint(pAp);
        pRoot.SetMargin(this.MakeMargin(0.0, 28.0, 0.0, 0.0));
        pRoot.SetSize(660.0, 148.0);
        pRoot.SetOpacity(1.0);
        pRoot.SetVisible(false);

        let pBg: ref<inkRectangle> = new inkRectangle();
        pBg.SetName(n"hud2079_pursuit_bg");
        pBg.SetAnchor(inkEAnchor.TopLeft);
        pBg.SetSize(660.0, 148.0);
        pBg.SetTintColor(this.MakeColor(0.03, 0.04, 0.08, 0.84));
        pBg.Reparent(pRoot);

        let pTopBar: ref<inkRectangle> = new inkRectangle();
        pTopBar.SetName(n"hud2079_pursuit_topbar");
        pTopBar.SetAnchor(inkEAnchor.TopLeft);
        pTopBar.SetSize(660.0, 4.0);
        pTopBar.SetTintColor(this.MakeColor(1.0, 0.16, 0.22, 0.98));
        pTopBar.Reparent(pRoot);
        this.m_pursuitTopBar = pTopBar;

        let pBotBar: ref<inkRectangle> = new inkRectangle();
        pBotBar.SetName(n"hud2079_pursuit_botbar");
        pBotBar.SetAnchor(inkEAnchor.TopLeft);
        pBotBar.SetMargin(this.MakeMargin(0.0, 146.0, 0.0, 0.0));
        pBotBar.SetSize(660.0, 2.0);
        pBotBar.SetTintColor(this.MakeColor(1.0, 0.58, 0.12, 0.72));
        pBotBar.Reparent(pRoot);

        this.m_pursuitHeaderText = this.CreateHudLine(pRoot, n"hud2079_pursuit_header", 10.0, 23, this.MakeColor(1.0, 0.94, 0.72, 1.0));
        this.m_pursuitStatsText = this.CreateHudLine(pRoot, n"hud2079_pursuit_stats", 42.0, 20, this.MakeColor(0.24, 0.94, 1.0, 1.0));

        let pTrack: ref<inkRectangle> = new inkRectangle();
        pTrack.SetName(n"hud2079_pursuit_bar_track");
        pTrack.SetAnchor(inkEAnchor.TopLeft);
        pTrack.SetMargin(this.MakeMargin(18.0, 74.0, 0.0, 0.0));
        pTrack.SetSize(624.0, 20.0);
        pTrack.SetTintColor(this.MakeColor(0.06, 0.08, 0.14, 0.94));
        pTrack.Reparent(pRoot);
        this.m_pursuitBarTrack = pTrack;

        let pFill: ref<inkRectangle> = new inkRectangle();
        pFill.SetName(n"hud2079_pursuit_bar_fill");
        pFill.SetAnchor(inkEAnchor.TopLeft);
        pFill.SetMargin(this.MakeMargin(18.0, 74.0, 0.0, 0.0));
        pFill.SetSize(0.0, 20.0);
        pFill.SetTintColor(this.MakeColor(1.0, 0.58, 0.08, 0.96));
        pFill.Reparent(pRoot);
        this.m_pursuitBarFill = pFill;

        this.m_pursuitBarLabel = this.CreateHudLine(pRoot, n"hud2079_pursuit_bar_label", 74.0, 16, this.MakeColor(1.0, 1.0, 1.0, 1.0));
        this.m_pursuitTickerText = this.CreateHudLine(pRoot, n"hud2079_pursuit_ticker", 104.0, 22, this.MakeColor(1.0, 0.68, 0.14, 1.0));

        parentRoot.AddChildWidget(pRoot);
        this.m_pursuitRoot = pRoot;
        this.m_pursuitVisible = false;
        this.m_pursuitSummaryMode = false;
        this.m_pursuitOpacity = 0.0;
        this.m_lastPursuitHeader = "";
        this.m_lastPursuitStats = "";
        this.m_lastPursuitBarLabel = "";
        this.m_lastPursuitTicker = "";
        this.m_lastPursuitBarWidth = -1.0;
        this.m_lastPursuitBarMode = -1;
    }

    private func CreateHudLine(parent: ref<inkCanvas>, name: CName, yOffset: Float, fontSize: Int32, color: HDRColor) -> ref<inkText> {
        let txt: ref<inkText> = new inkText();
        txt.SetName(name);
        txt.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        txt.SetFontStyle(n"Bold");
        txt.SetFontSize(fontSize);
        txt.SetTintColor(color);
        txt.SetMargin(this.MakeMargin(18.0, yOffset, 0.0, 0.0));
        txt.SetAnchor(inkEAnchor.TopLeft);
        txt.SetHorizontalAlignment(textHorizontalAlignment.Left);
        txt.Reparent(parent);
        return txt;
    }

    private func MakeMargin(l: Float, t: Float, r: Float, b: Float) -> inkMargin {
        let m: inkMargin;
        m.left = l; m.top = t; m.right = r; m.bottom = b;
        return m;
    }

    private func MakeColor(r: Float, g: Float, b: Float, a: Float) -> HDRColor {
        let c: HDRColor;
        c.Red = r; c.Green = g; c.Blue = b; c.Alpha = a;
        return c;
    }

    public func IsOverlayAttached() -> Bool { return IsDefined(this.m_overlayRoot); }
    public func HasStableRoot() -> Bool { return this.m_rootHops > 0 && IsDefined(this.m_overlayRoot); }
    public func GetRootHops() -> Int32 { return this.m_rootHops; }
    public func GetHudDebugInfo() -> String {
        return "calls=" + IntToString(this.m_regCalls)
            + " nullW=" + IntToString(this.m_regNullStart)
            + " rootDef=" + BoolToString(IsDefined(this.m_rootCanvas))
            + " ovDef=" + BoolToString(IsDefined(this.m_overlayRoot))
            + " hops=" + IntToString(this.m_rootHops)
            + " mode=" + this.m_lastModeText;
    }
    public func IsOverlayVisible() -> Bool { return this.m_overlayVisible; }
    public func GetLastModeText() -> String { return this.m_lastModeText; }
    public func GetLastDriftText() -> String { return this.m_lastDriftText; }
    public func GetLastNitrousText() -> String { return this.m_lastNitrousText; }
    public func GetLastBustedText() -> String { return this.m_lastBustedText; }
    public func GetLastRaceText() -> String { return this.m_lastRaceText; }
    public func GetLastBannerText() -> String { return this.m_lastBanner; }
    public func GetEcuHintVisible() -> Bool { return this.m_ecuHintVisible; }
    public func GetEcuHintText() -> String { return this.m_ecuHintLastText; }
    public func GetNosBarFillWidth() -> Float { return this.m_nosBarFillWidth; }
    public func IsNosBarVisible() -> Bool { return this.m_overlayVisible && IsDefined(this.m_nosBarFill); }
    public func IsNosBarActive() -> Bool { return this.m_nosBarActive; }
    public func IsPursuitHudVisible() -> Bool { return this.m_pursuitVisible && IsDefined(this.m_pursuitRoot); }
    public func IsPursuitRootDefined() -> Bool { return IsDefined(this.m_pursuitRoot); }
    public func GetPursuitHudOpacity() -> Float { return this.m_pursuitOpacity; }
    public func GetPursuitHeaderText() -> String { return this.m_lastPursuitHeader; }
    public func GetPursuitStatsText() -> String { return this.m_lastPursuitStats; }
    public func GetPursuitTickerText() -> String { return this.m_lastPursuitTicker; }
    public func GetPursuitSummaryVisible() -> Bool { return this.m_pursuitVisible && this.m_pursuitSummaryMode; }
    public func GetPursuitBarWidth() -> Float { return this.m_lastPursuitBarWidth; }
    public func IsForceHiddenForCapture() -> Bool { return this.m_forceHiddenForCapture; }

    public func SetForceHiddenForCapture(hidden: Bool) -> Void {
        this.m_forceHiddenForCapture = hidden;
        if hidden {
            this.m_overlayVisible = false;
            this.m_statusVisible = false;
            this.m_ecuHintVisible = false;
            this.m_pursuitVisible = false;
            this.m_pursuitSummaryMode = false;
            this.m_pursuitOpacity = 0.0;
            if IsDefined(this.m_overlayRoot) {
                this.m_overlayRoot.SetVisible(false);
            }
            if IsDefined(this.m_statusRoot) {
                this.m_statusRoot.SetVisible(false);
            }
            if IsDefined(this.m_ecuHintRoot) {
                this.m_ecuHintRoot.SetVisible(false);
            }
            if IsDefined(this.m_pursuitRoot) {
                this.m_pursuitRoot.SetVisible(false);
            }
            if IsDefined(this.m_rootCanvas) && this.m_rootHops > 0 {
                this.m_rootCanvas.SetOpacity(0.0);
            }
        } else {
            if IsDefined(this.m_rootCanvas) && this.m_rootHops > 0 {
                this.m_rootCanvas.SetOpacity(1.0);
            }
            this.m_hasRenderedTelemetry = false;
        }
    }

    public func HidePursuitHud() -> Void {
        if !this.m_pursuitVisible {
            return;
        }
        this.m_pursuitVisible = false;
        this.m_pursuitSummaryMode = false;
        this.m_pursuitOpacity = 0.0;
        let root: ref<inkCanvas> = this.m_pursuitRoot;
        if IsDefined(root) {
            root.SetVisible(false);
        }
    }

    public func UpdatePursuitHud(
        visible: Bool,
        summaryMode: Bool,
        headerText: String,
        statsText: String,
        barLabel: String,
        barFrac: Float,
        barMode: Int32,
        tickerText: String
    ) -> Void {
        if !visible || this.m_forceHiddenForCapture {
            this.HidePursuitHud();
            return;
        }
        let root: ref<inkCanvas> = this.m_pursuitRoot;
        if !IsDefined(root) {
            return;
        }
        let visChanged: Bool = !this.m_pursuitVisible || (summaryMode != this.m_pursuitSummaryMode);
        this.m_pursuitVisible = true;
        this.m_pursuitSummaryMode = summaryMode;
        this.m_pursuitOpacity = 1.0;
        if visChanged {
            root.SetOpacity(1.0);
            root.SetVisible(true);
        }
        if visChanged || NotEquals(headerText, this.m_lastPursuitHeader) {
            this.m_lastPursuitHeader = headerText;
            let hw: ref<inkText> = this.m_pursuitHeaderText;
            if IsDefined(hw) { hw.SetText(headerText); }
        }
        if visChanged || NotEquals(statsText, this.m_lastPursuitStats) {
            this.m_lastPursuitStats = statsText;
            let sw: ref<inkText> = this.m_pursuitStatsText;
            if IsDefined(sw) { sw.SetText(statsText); }
        }
        if visChanged || NotEquals(barLabel, this.m_lastPursuitBarLabel) {
            this.m_lastPursuitBarLabel = barLabel;
            let blw: ref<inkText> = this.m_pursuitBarLabel;
            if IsDefined(blw) { blw.SetText(barLabel); }
        }
        if visChanged || NotEquals(tickerText, this.m_lastPursuitTicker) {
            this.m_lastPursuitTicker = tickerText;
            let tw: ref<inkText> = this.m_pursuitTickerText;
            if IsDefined(tw) { tw.SetText(tickerText); }
        }
        let fillW: Float = ClampF(barFrac, 0.0, 1.0) * 624.0;
        if visChanged || AbsF(fillW - this.m_lastPursuitBarWidth) >= 1.0 {
            this.m_lastPursuitBarWidth = fillW;
            let fw: ref<inkRectangle> = this.m_pursuitBarFill;
            if IsDefined(fw) { fw.SetSize(MaxF(0.0, fillW), 20.0); }
        }
        if visChanged || barMode != this.m_lastPursuitBarMode {
            this.m_lastPursuitBarMode = barMode;
            let fw2: ref<inkRectangle> = this.m_pursuitBarFill;
            let tb: ref<inkRectangle> = this.m_pursuitTopBar;
            let barCol: HDRColor = this.MakeColor(1.0, 0.58, 0.08, 0.96);
            let topCol: HDRColor = this.MakeColor(1.0, 0.22, 0.24, 0.98);
            if barMode == 1 {
                barCol = this.MakeColor(0.10, 0.92, 0.68, 0.96);
                topCol = this.MakeColor(0.10, 0.92, 0.78, 0.98);
            } else if barMode == 2 {
                barCol = this.MakeColor(1.0, 0.14, 0.18, 1.0);
                topCol = this.MakeColor(1.0, 0.10, 0.14, 1.0);
            } else if barMode == 3 {
                barCol = this.MakeColor(0.22, 1.0, 0.44, 0.96);
                topCol = this.MakeColor(0.22, 1.0, 0.44, 0.98);
            }
            if IsDefined(fw2) { fw2.SetTintColor(barCol); }
            if IsDefined(tb) { tb.SetTintColor(topCol); }
        }
    }

    public func UpdateNosBar(nosCharge: Float, maxNos: Float, nosActive: Bool) -> Void {
        let denom: Float = maxNos > 1.0 ? maxNos : 100.0;
        let frac: Float = ClampF(nosCharge / denom, 0.0, 1.0);
        let fillW: Float = frac * 156.0;
        this.m_nosBarFillWidth = fillW;
        this.m_nosBarActive = nosActive;
        let fill: ref<inkRectangle> = this.m_nosBarFill;
        if IsDefined(fill) {
            fill.SetSize(MaxF(0.0, fillW), 10.0);
            if nosActive {
                fill.SetTintColor(this.MakeColor(1.0, 0.56, 0.08, 1.0));
            } else if frac < 0.10 {
                fill.SetTintColor(this.MakeColor(0.85, 0.18, 0.22, 0.90));
            } else {
                fill.SetTintColor(this.MakeColor(0.08, 0.92, 1.0, 1.0));
            }
        }
    }

    public func UpdateEcuHint(visible: Bool, text: String) -> Void {
        let effVisible: Bool = visible && !this.m_forceHiddenForCapture;
        this.m_ecuHintVisible = effVisible;
        this.m_ecuHintLastText = effVisible ? text : "";
        let root: ref<inkCanvas> = this.m_ecuHintRoot;
        if IsDefined(root) {
            root.SetVisible(effVisible);
        }
        let txt: ref<inkText> = this.m_ecuHintText;
        if IsDefined(txt) && effVisible {
            txt.SetText(text);
        }
    }

    public func UpdateTelemetry(
        inVehicle: Bool,
        isDriftMode: Bool,
        driftScore: Int32,
        driftMult: Float,
        slipDeg: Float,
        nitrousPct: Float,
        bustedProg: Float,
        raceStatus: String
    ) -> Void {
        let root: ref<inkCanvas> = this.m_overlayRoot;
        if !inVehicle || this.m_forceHiddenForCapture {
            this.m_overlayVisible = false;
            this.m_statusVisible = false;
            if IsDefined(root) {
                root.SetVisible(false);
            }
            if IsDefined(this.m_statusRoot) {
                this.m_statusRoot.SetVisible(false);
            }
            return;
        }
        let visChanged: Bool = (inVehicle != this.m_overlayVisible) || !this.m_hasRenderedTelemetry;
        this.m_overlayVisible = inVehicle;
        if !IsDefined(root) {
            return;
        }
        if visChanged {
            root.SetVisible(true);
        }

        let multTenths: Int32 = Cast<Int32>((driftMult * 10.0) + 0.5);
        let slipInt: Int32 = Cast<Int32>(slipDeg);
        let nosInt: Int32 = Cast<Int32>(nitrousPct);
        let bustPct: Int32 = bustedProg > 0.01 ? Cast<Int32>(bustedProg * 100.0) : 0;

        if visChanged || isDriftMode != this.m_lastDriftMode {
            this.m_lastDriftMode = isDriftMode;
            this.m_lastModeText = isDriftMode ? "[2079] CARBON DRIFT" : "[2079] APEX GRIP";
        }
        if visChanged || driftScore != this.m_lastDriftScore || multTenths != this.m_lastMultTenths || slipInt != this.m_lastSlipInt {
            this.m_lastDriftScore = driftScore;
            this.m_lastMultTenths = multTenths;
            this.m_lastSlipInt = slipInt;
            this.m_lastDriftText = driftScore > 0 ? ("DRIFT " + IntToString(driftScore) + "  x" + FloatToStringPrec(driftMult, 1) + "  (" + IntToString(slipInt) + " deg)") : "";
            let driftW: ref<inkText> = this.m_driftText;
            if IsDefined(driftW) { driftW.SetText(this.m_lastDriftText); }
        }
        if visChanged || nosInt != this.m_lastNosInt {
            this.m_lastNosInt = nosInt;
            this.m_lastNitrousText = IntToString(nosInt) + "%";
            let nosW: ref<inkText> = this.m_nitrousText;
            if IsDefined(nosW) { nosW.SetText(this.m_lastNitrousText); }
        }
        if visChanged || bustPct != this.m_lastBustPct {
            this.m_lastBustPct = bustPct;
            this.m_lastBustedText = bustPct > 0 ? ("BUSTED: " + IntToString(bustPct) + "%") : "";
            let bustW: ref<inkText> = this.m_bustedText;
            if IsDefined(bustW) { bustW.SetText(this.m_lastBustedText); }
        }
        if visChanged || NotEquals(raceStatus, this.m_lastRaceText) {
            this.m_lastRaceText = raceStatus;
            let raceW: ref<inkText> = this.m_raceText;
            if IsDefined(raceW) { raceW.SetText(this.m_lastRaceText); }
        }
        let wantStatus: Bool = driftScore > 0 || bustPct > 0 || NotEquals(raceStatus, "");
        if visChanged || wantStatus != this.m_statusVisible {
            this.m_statusVisible = wantStatus;
            let sRoot: ref<inkCanvas> = this.m_statusRoot;
            if IsDefined(sRoot) {
                sRoot.SetVisible(wantStatus);
            }
        }
        this.m_hasRenderedTelemetry = true;
    }
}
