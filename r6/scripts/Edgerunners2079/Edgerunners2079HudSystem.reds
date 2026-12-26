module Edgerunners2079

public class Edgerunners2079HudSystem extends ScriptableSystem {
    private let m_rootCanvas: wref<inkCompoundWidget>;
    private let m_rootHops: Int32;
    private let m_overlayRoot: wref<inkCanvas>;
    private let m_modeText: wref<inkText>;
    private let m_driftText: wref<inkText>;
    private let m_nitrousText: wref<inkText>;
    private let m_bustedText: wref<inkText>;
    private let m_raceText: wref<inkText>;
    private let m_overlayVisible: Bool;
    private let m_lastModeText: String;
    private let m_lastDriftText: String;
    private let m_lastNitrousText: String;
    private let m_lastBustedText: String;
    private let m_lastRaceText: String;
    private let m_lastBanner: String;

    public static func Get(gi: GameInstance) -> ref<Edgerunners2079HudSystem> {
        return GameInstance.GetScriptableSystemsContainer(gi).Get(n"Edgerunners2079.Edgerunners2079HudSystem") as Edgerunners2079HudSystem;
    }

    public func OnDetach() -> Void {
        this.m_rootCanvas = null;
        this.m_rootHops = 0;
        this.m_overlayRoot = null;
        this.m_modeText = null;
        this.m_driftText = null;
        this.m_nitrousText = null;
        this.m_bustedText = null;
        this.m_raceText = null;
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
        let cur: wref<inkWidget> = startWidget;
        if !IsDefined(cur) {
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
        canvas.SetMargin(this.MakeMargin(0.0, 90.0, 48.0, 0.0));
        canvas.SetVisible(false);
        canvas.Reparent(parentRoot);
        this.m_overlayRoot = canvas;

        this.m_modeText = this.CreateHudLine(canvas, n"hud2079_mode", 0.0, 26, this.MakeColor(0.1, 0.92, 1.0, 1.0));
        this.m_driftText = this.CreateHudLine(canvas, n"hud2079_drift", 34.0, 30, this.MakeColor(1.0, 0.85, 0.1, 1.0));
        this.m_nitrousText = this.CreateHudLine(canvas, n"hud2079_nos", 70.0, 24, this.MakeColor(0.3, 1.0, 0.45, 1.0));
        this.m_bustedText = this.CreateHudLine(canvas, n"hud2079_busted", 104.0, 28, this.MakeColor(1.0, 0.18, 0.22, 1.0));
        this.m_raceText = this.CreateHudLine(canvas, n"hud2079_race", 140.0, 24, this.MakeColor(1.0, 0.95, 0.95, 1.0));
    }

    private func CreateHudLine(parent: ref<inkCanvas>, name: CName, yOffset: Float, fontSize: Int32, color: HDRColor) -> ref<inkText> {
        let txt: ref<inkText> = new inkText();
        txt.SetName(name);
        txt.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        txt.SetFontStyle(n"Bold");
        txt.SetFontSize(fontSize);
        txt.SetTintColor(color);
        txt.SetMargin(this.MakeMargin(0.0, yOffset, 0.0, 0.0));
        txt.SetAnchor(inkEAnchor.TopRight);
        txt.SetHorizontalAlignment(textHorizontalAlignment.Right);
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
    public func GetRootHops() -> Int32 { return this.m_rootHops; }
    public func IsOverlayVisible() -> Bool { return this.m_overlayVisible; }
    public func GetLastModeText() -> String { return this.m_lastModeText; }
    public func GetLastDriftText() -> String { return this.m_lastDriftText; }
    public func GetLastNitrousText() -> String { return this.m_lastNitrousText; }
    public func GetLastBustedText() -> String { return this.m_lastBustedText; }
    public func GetLastRaceText() -> String { return this.m_lastRaceText; }
    public func GetLastBannerText() -> String { return this.m_lastBanner; }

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
        this.m_overlayVisible = inVehicle;
        this.m_lastModeText = isDriftMode ? "[2079] CARBON DRIFT" : "[2079] APEX GRIP";
        this.m_lastDriftText = driftScore > 0 ? ("DRIFT " + IntToString(driftScore) + "  x" + FloatToStringPrec(driftMult, 1) + "  (" + IntToString(Cast<Int32>(slipDeg)) + " deg)") : "";
        this.m_lastNitrousText = "NOS: " + IntToString(Cast<Int32>(nitrousPct)) + "%";
        this.m_lastBustedText = bustedProg > 0.01 ? ("BUSTED: " + IntToString(Cast<Int32>(bustedProg * 100.0)) + "%") : "";
        this.m_lastRaceText = raceStatus;

        let root: ref<inkCanvas> = this.m_overlayRoot;
        if !IsDefined(root) {
            return;
        }
        root.SetVisible(inVehicle);
        if !inVehicle {
            return;
        }
        let modeW: ref<inkText> = this.m_modeText;
        if IsDefined(modeW) {
            modeW.SetText(this.m_lastModeText);
        }
        let driftW: ref<inkText> = this.m_driftText;
        if IsDefined(driftW) {
            driftW.SetText(this.m_lastDriftText);
        }
        let nosW: ref<inkText> = this.m_nitrousText;
        if IsDefined(nosW) {
            nosW.SetText(this.m_lastNitrousText);
        }
        let bustW: ref<inkText> = this.m_bustedText;
        if IsDefined(bustW) {
            bustW.SetText(this.m_lastBustedText);
        }
        let raceW: ref<inkText> = this.m_raceText;
        if IsDefined(raceW) {
            raceW.SetText(this.m_lastRaceText);
        }
    }
}

// Primary HUD root capture: BaseSubtitlesGameController (walk up <= 16 parent hops)
@wrapMethod(BaseSubtitlesGameController)
protected cb func OnPlayerAttach(playerPuppet: ref<GameObject>) -> Bool {
    let ret: Bool = wrappedMethod(playerPuppet);
    if IsDefined(playerPuppet) {
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(playerPuppet.GetGame());
        if IsDefined(hudSys) {
            hudSys.RegisterHudRootCandidate(this.GetRootWidget());
        }
    }
    return ret;
}

// Fallback HUD root capture: healthbarWidgetGameController
@wrapMethod(healthbarWidgetGameController)
protected cb func OnPlayerAttach(playerGameObject: ref<GameObject>) -> Bool {
    let ret: Bool = wrappedMethod(playerGameObject);
    if IsDefined(playerGameObject) {
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(playerGameObject.GetGame());
        if IsDefined(hudSys) {
            hudSys.RegisterHudRootCandidate(this.GetRootWidget());
        }
    }
    return ret;
}
