module Edgerunners2079

public class Edgerunners2079HudSystem extends ScriptableSystem {
    private let m_rootCanvas: wref<inkCompoundWidget>;
    private let m_rootHops: Int32;
    private let m_regCalls: Int32;
    private let m_regNullStart: Int32;
    private let m_overlayRoot: ref<inkCanvas>;
    private let m_modeText: ref<inkText>;
    private let m_driftText: ref<inkText>;
    private let m_nitrousText: ref<inkText>;
    private let m_bustedText: ref<inkText>;
    private let m_raceText: ref<inkText>;
    private let m_nosBarTrack: ref<inkRectangle>;
    private let m_nosBarFill: ref<inkRectangle>;
    private let m_nosBarFillWidth: Float;
    private let m_nosBarActive: Bool;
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
        if IsDefined(this.m_overlayRoot) {
            let parent: wref<inkCompoundWidget> = this.m_overlayRoot.GetParentWidget() as inkCompoundWidget;
            if IsDefined(parent) {
                parent.RemoveChild(this.m_overlayRoot);
            }
        }
        if IsDefined(this.m_ecuHintRoot) {
            let hParent: wref<inkCompoundWidget> = this.m_ecuHintRoot.GetParentWidget() as inkCompoundWidget;
            if IsDefined(hParent) {
                hParent.RemoveChild(this.m_ecuHintRoot);
            }
        }
        this.m_rootCanvas = null;
        this.m_rootHops = 0;
        this.m_regCalls = 0;
        this.m_regNullStart = 0;
        this.m_overlayRoot = null;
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
        if IsDefined(this.m_ecuHintRoot) {
            let oldHParent: wref<inkCompoundWidget> = this.m_ecuHintRoot.GetParentWidget() as inkCompoundWidget;
            if IsDefined(oldHParent) {
                oldHParent.RemoveChild(this.m_ecuHintRoot);
            }
        }
        this.m_rootCanvas = topCompound;
        this.m_rootHops = hops;
        this.BuildOverlayWidgets(topCompound);
    }

    private func BuildOverlayWidgets(parentRoot: ref<inkCompoundWidget>) -> Void {
        let existing: ref<inkWidget> = parentRoot.GetWidgetByPathName(n"hud2079_root");
        if IsDefined(existing) {
            parentRoot.RemoveChild(existing);
        }

        let canvas: ref<inkCanvas> = new inkCanvas();
        canvas.SetName(n"hud2079_root");
        canvas.SetAnchor(inkEAnchor.TopRight);
        let hudAp: Vector2;
        hudAp.X = 1.0;
        hudAp.Y = 0.0;
        canvas.SetAnchorPoint(hudAp);
        canvas.SetSize(460.0, 204.0);
        canvas.SetMargin(this.MakeMargin(0.0, 96.0, 680.0, 0.0));
        canvas.SetVisible(false);

        let hudBg: ref<inkRectangle> = new inkRectangle();
        hudBg.SetName(n"ui2079_hud_bg");
        hudBg.SetAnchor(inkEAnchor.TopLeft);
        hudBg.SetSize(460.0, 204.0);
        hudBg.SetTintColor(this.MakeColor(0.03, 0.06, 0.11, 0.72));
        hudBg.Reparent(canvas);

        let hudAccent: ref<inkRectangle> = new inkRectangle();
        hudAccent.SetName(n"ui2079_hud_accent");
        hudAccent.SetAnchor(inkEAnchor.TopLeft);
        hudAccent.SetSize(4.0, 204.0);
        hudAccent.SetTintColor(this.MakeColor(0.08, 0.92, 1.0, 0.95));
        hudAccent.Reparent(canvas);

        this.m_modeText = this.CreateHudLine(canvas, n"hud2079_mode", 10.0, 24, this.MakeColor(0.1, 0.92, 1.0, 1.0));
        this.m_driftText = this.CreateHudLine(canvas, n"hud2079_drift", 42.0, 28, this.MakeColor(1.0, 0.85, 0.1, 1.0));
        this.m_nitrousText = this.CreateHudLine(canvas, n"hud2079_nos", 78.0, 22, this.MakeColor(0.3, 1.0, 0.45, 1.0));

        // Dedicated visual NOS charge bar directly below NOS label (left-to-right fill, zero new inkBorder)
        let nosBarTrack: ref<inkRectangle> = new inkRectangle();
        nosBarTrack.SetName(n"ui2079_nos_bar_track");
        nosBarTrack.SetAnchor(inkEAnchor.TopLeft);
        nosBarTrack.SetMargin(this.MakeMargin(18.0, 110.0, 0.0, 0.0));
        nosBarTrack.SetSize(220.0, 14.0);
        nosBarTrack.SetTintColor(this.MakeColor(0.06, 0.09, 0.14, 0.92));
        nosBarTrack.Reparent(canvas);
        this.m_nosBarTrack = nosBarTrack;

        let nosBarFill: ref<inkRectangle> = new inkRectangle();
        nosBarFill.SetName(n"ui2079_nos_bar_fill");
        nosBarFill.SetAnchor(inkEAnchor.TopLeft);
        nosBarFill.SetMargin(this.MakeMargin(18.0, 110.0, 0.0, 0.0));
        nosBarFill.SetSize(110.0, 14.0);
        nosBarFill.SetTintColor(this.MakeColor(0.08, 0.92, 1.0, 1.0));
        nosBarFill.Reparent(canvas);
        this.m_nosBarFill = nosBarFill;
        this.m_nosBarFillWidth = 110.0;
        this.m_nosBarActive = false;

        let nosBorderTop: ref<inkRectangle> = new inkRectangle();
        nosBorderTop.SetName(n"ui2079_nos_bar_top");
        nosBorderTop.SetAnchor(inkEAnchor.TopLeft);
        nosBorderTop.SetMargin(this.MakeMargin(18.0, 109.0, 0.0, 0.0));
        nosBorderTop.SetSize(220.0, 2.0);
        nosBorderTop.SetTintColor(this.MakeColor(0.10, 0.92, 1.0, 0.80));
        nosBorderTop.Reparent(canvas);

        let nosBorderBot: ref<inkRectangle> = new inkRectangle();
        nosBorderBot.SetName(n"ui2079_nos_bar_bot");
        nosBorderBot.SetAnchor(inkEAnchor.TopLeft);
        nosBorderBot.SetMargin(this.MakeMargin(18.0, 123.0, 0.0, 0.0));
        nosBorderBot.SetSize(220.0, 2.0);
        nosBorderBot.SetTintColor(this.MakeColor(0.10, 0.92, 1.0, 0.80));
        nosBorderBot.Reparent(canvas);

        this.m_bustedText = this.CreateHudLine(canvas, n"hud2079_busted", 132.0, 26, this.MakeColor(1.0, 0.18, 0.22, 1.0));
        this.m_raceText = this.CreateHudLine(canvas, n"hud2079_race", 166.0, 22, this.MakeColor(1.0, 0.95, 0.95, 1.0));

        parentRoot.AddChildWidget(canvas);
        this.m_overlayRoot = canvas;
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

    public func UpdateNosBar(nosCharge: Float, maxNos: Float, nosActive: Bool) -> Void {
        let denom: Float = maxNos > 1.0 ? maxNos : 100.0;
        let frac: Float = ClampF(nosCharge / denom, 0.0, 1.0);
        let fillW: Float = frac * 220.0;
        this.m_nosBarFillWidth = fillW;
        this.m_nosBarActive = nosActive;
        let fill: ref<inkRectangle> = this.m_nosBarFill;
        if IsDefined(fill) {
            fill.SetSize(MaxF(0.0, fillW), 14.0);
            if nosActive {
                fill.SetTintColor(this.MakeColor(1.0, 0.58, 0.08, 1.0));
            } else {
                fill.SetTintColor(this.MakeColor(0.08, 0.92, 1.0, 1.0));
            }
        }
    }

    public func UpdateEcuHint(visible: Bool, text: String) -> Void {
        this.m_ecuHintVisible = visible;
        this.m_ecuHintLastText = visible ? text : "";
        let root: ref<inkCanvas> = this.m_ecuHintRoot;
        if IsDefined(root) {
            root.SetVisible(visible);
        }
        let txt: ref<inkText> = this.m_ecuHintText;
        if IsDefined(txt) && visible {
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
        if !inVehicle && !this.m_overlayVisible {
            return;
        }
        let root: ref<inkCanvas> = this.m_overlayRoot;
        let visChanged: Bool = (inVehicle != this.m_overlayVisible) || !this.m_hasRenderedTelemetry;
        this.m_overlayVisible = inVehicle;
        if !inVehicle {
            if IsDefined(root) {
                root.SetVisible(false);
            }
            return;
        }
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
            let modeW: ref<inkText> = this.m_modeText;
            if IsDefined(modeW) { modeW.SetText(this.m_lastModeText); }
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
            this.m_lastNitrousText = "NOS: " + IntToString(nosInt) + "%";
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
        this.m_hasRenderedTelemetry = true;
    }
}
