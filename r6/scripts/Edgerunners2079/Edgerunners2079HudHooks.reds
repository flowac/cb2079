// Global-namespace HUD controller wraps (mirrors Patch 2.51 cb2076 HUD root capture)
import Edgerunners2079.*

@wrapMethod(HUDProgressBarController)
protected cb func OnInitialize() -> Bool {
    let ret: Bool = wrappedMethod();
    let player: ref<GameObject> = this.GetPlayerControlledObject();
    if IsDefined(player) {
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(player.GetGame());
        if IsDefined(hudSys) {
            hudSys.RegisterHudRootCandidate(this.GetRootCompoundWidget());
        }
    }
    return ret;
}

@wrapMethod(BaseSubtitlesGameController)
protected cb func OnPlayerAttach(playerPuppet: ref<GameObject>) -> Bool {
    let ret: Bool = wrappedMethod(playerPuppet);
    if IsDefined(playerPuppet) {
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(playerPuppet.GetGame());
        if IsDefined(hudSys) {
            hudSys.RegisterHudRootCandidate(this.GetRootCompoundWidget());
        }
    }
    return ret;
}

@wrapMethod(MinimapContainerController)
protected cb func OnInitialize() -> Bool {
    let ret: Bool = wrappedMethod();
    let player: ref<GameObject> = this.GetPlayerControlledObject();
    if !IsDefined(player) {
        player = this.GetOwnerEntity() as GameObject;
    }
    if IsDefined(player) {
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(player.GetGame());
        if IsDefined(hudSys) {
            hudSys.RegisterHudRootCandidate(this.GetRootCompoundWidget());
        }
    }
    return ret;
}

@wrapMethod(MinimapContainerController)
protected cb func OnPlayerAttach(player: ref<GameObject>) -> Bool {
    let ret: Bool = wrappedMethod(player);
    if IsDefined(player) {
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(player.GetGame());
        if IsDefined(hudSys) {
            hudSys.RegisterHudRootCandidate(this.GetRootCompoundWidget());
        }
    }
    return ret;
}

@wrapMethod(healthbarWidgetGameController)
protected cb func OnInitialize() -> Bool {
    let ret: Bool = wrappedMethod();
    let playerObj: ref<GameObject> = this.m_playerObject;
    if !IsDefined(playerObj) {
        playerObj = this.GetOwnerEntity() as GameObject;
    }
    if !IsDefined(playerObj) {
        playerObj = this.GetPlayerControlledObject();
    }
    if IsDefined(playerObj) {
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(playerObj.GetGame());
        if IsDefined(hudSys) {
            hudSys.RegisterHudRootCandidate(this.GetRootCompoundWidget());
        }
    }
    return ret;
}

@wrapMethod(healthbarWidgetGameController)
protected cb func OnUpdateHealthBarVisibility() -> Bool {
    let ret: Bool = wrappedMethod();
    let playerObj: ref<GameObject> = this.m_playerObject;
    if !IsDefined(playerObj) {
        playerObj = this.GetOwnerEntity() as GameObject;
    }
    if !IsDefined(playerObj) {
        playerObj = this.GetPlayerControlledObject();
    }
    if IsDefined(playerObj) {
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(playerObj.GetGame());
        if IsDefined(hudSys) && !hudSys.HasStableRoot() {
            hudSys.RegisterHudRootCandidate(this.GetRootCompoundWidget());
        }
    }
    return ret;
}

@wrapMethod(healthbarWidgetGameController)
protected cb func OnPlayerAttach(playerGameObject: ref<GameObject>) -> Bool {
    let ret: Bool = wrappedMethod(playerGameObject);
    if IsDefined(playerGameObject) {
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(playerGameObject.GetGame());
        if IsDefined(hudSys) {
            hudSys.RegisterHudRootCandidate(this.GetRootCompoundWidget());
        }
    }
    return ret;
}

@wrapMethod(QuestTrackerGameController)
protected cb func OnInitialize() -> Bool {
    let ret: Bool = wrappedMethod();
    let player: ref<GameObject> = this.m_player;
    if !IsDefined(player) {
        player = this.GetPlayerControlledObject();
    }
    if IsDefined(player) {
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(player.GetGame());
        if IsDefined(hudSys) {
            hudSys.RegisterHudRootCandidate(this.GetRootCompoundWidget());
        }
    }
    return ret;
}

@wrapMethod(QuestTrackerGameController)
private func UpdateTrackerData() -> Void {
    wrappedMethod();
    let player: ref<GameObject> = this.m_player;
    if !IsDefined(player) {
        player = this.GetPlayerControlledObject();
    }
    if IsDefined(player) {
        let hudSys: ref<Edgerunners2079HudSystem> = Edgerunners2079HudSystem.Get(player.GetGame());
        if IsDefined(hudSys) && !hudSys.HasStableRoot() {
            hudSys.RegisterHudRootCandidate(this.GetRootCompoundWidget());
        }
    }
}
