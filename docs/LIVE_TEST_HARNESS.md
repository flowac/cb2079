# Cyberpunk 2079 - Dev-Only CET 1.39 GITL Live Test Harness

> **Runtime Dependency Stance**: CET 1.39 (`tools/cet_dev_harness/`) is strictly **dev-only** for automated Game-in-the-Loop (GITL) verification. The shipping Cyberpunk 2079 mod (`r6/scripts/Edgerunners2079/` + `r6/tweaks/Edgerunners2079/`) remains zero-extra-dep (`RED4ext 1.32.0+`, `REDscript 1.0.5+`, `TweakXL 1.13.0+`, `ArchiveXL 1.29.0+`; zero `Codeware`).

## 1. Architecture & File-RPC v2 (`2.0.0`)

The harness deploys only `init.lua` and `scenarios.lua` into `<GameDir>\bin\x64\plugins\cyber_engine_tweaks\mods\Edgerunners2079Dev\` via `tools/deploy_to_gamedir.ps1`.

- **`gitl_cmd.json`** (host -> Lua): Polled every `0.15s` in `onUpdate` (`dt` clamped to `<= 0.25s`), consumed and deleted atomically.
- **`gitl_result.json`** (Lua -> host): Atomic `.tmp` rename containing `{ id, ok, message, timestamp, snapshot, logs, data }`.
- **`gitl_ready.json`** (Lua -> host): Heartbeat tracking `inEngagement`, `inInitUser`, `inInitialLoading`, `loadingSkipReady`, `onMainMenu`, `simAdvancing`, `isPreGame`, `inMenu`.
- **`gitl_screenshot_req.json` / `gitl_screenshot_ack.json`**: Pre-cleanup DPI-aware screenshot handshake with 8x8 (64-pixel) black-frame rejection.

## 2. Start-Screen Dismissal & Readiness Barrier

- **Observers**: `EngagementScreenGameController`, `InitializeUserScreenGameController`, `InitialLoadingScreenLogicController` (`OnAnimReadyForLoadingSkipEvent`), `PatchNotesGameController` (`Close()`), `gameuiInGameMenuGameController` (native RTTI name), and `SingleplayerMenuGameController` / `LoadGameMenuGameController` (`OnSavesForLoadReady` only; never overwritten by `OnQuickLoadSavesReady`).
- **Foreground-Guarded `VK_SPACE`**: During engagement or `loadingSkipReady`, `run_live_tests.ps1` invokes `Cb2079WindowCaptureV2.SendSpacePulse(hWnd, true)` which verifies `GetForegroundWindow() == hWnd` **before** calling `SendInput` with scancode `0x39` ("Press Space to Continue"), preventing keystroke leaks into other apps.
- **Readiness Barrier**: Tracks post-load simulation progress via `EngineTime.ToFloat(Game.GetSimTime())` (requiring 3 advancing ticks with `UI_System.IsInMenu == false`).

## 3. Save Safety & Multi-Agent Timeshare (`cp_lock.ps1`)

- **Save Journal**: Before staging any disposable fixture into an unused `ManualSave-9xx` slot, `run_live_tests.ps1` backs up pre-existing `AutoSave-*`/`QuickSave-*`/`PointOfNoReturnSave-*`/`EndGameSave-*` slots to zip and atomically writes `%LOCALAPPDATA%\cp_broker\saves\active_save_journal.json` (`schemaVersion: 1`, with `runMaxEndUtcTicks`).
- **Fail-Closed Recovery & Human-Save Guard**: Validates `schemaVersion == 1`, exact normalized `savedGamesDir`, `^ManualSave-9\d\d$` direct-child regex, `HUMAN_SAVE_GUARD` (refuses replay without mutating human saves if `human_activity.json`, post-run `ManualSave-0..899`, or post-`runMaxEndUtcTicks` volatile saves indicate intervening human play), and zip-slip-free archive paths before touching `<SavedGames>`.
- **Managed Process Guard & Option 1 Autodetect**: Never kills a `Cyberpunk2077.exe` process unless `(pid, start_time_utc_ticks)` matches `%LOCALAPPDATA%\cp_broker\state\managed_game.json`. Option 1 direct-launch autodetect blocks `gitl_live_test`/`blender_mcp_session`/`tts_gpu_gen` and `deploy_to_gamedir.ps1` with exit `21` while an unmanaged `Cyberpunk2077.exe` is running or within its 30s post-exit cooldown (`%LOCALAPPDATA%\cp_broker\state\human_activity.json`).
- **Timeshare Lock**: Always wrap live runs with `tools/cp_lock.ps1 -LockProfile gitl_live_test`:
  ```powershell
  & .\tools\cp_lock.ps1 run `
    -LockProfile gitl_live_test -Worktree "<Worktree>" -GameDir "<GameDir>" -SavedGamesDir "<SavedGames>" `
    -AcquireTimeoutSeconds 600 -MaxRunSeconds 900 `
    -Command @('powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', '.\tools\run_live_tests.ps1', '-GameDir', '<GameDir>', '-LaunchGame', '-ExitAfterRun', '-Scenarios', 'smoke_systems,zero_ammo_melee')
  ```

## 4. Automated Scenario Catalog (`scenarios.lua`)

| Scenario | Destructive | Coverage |
| :--- | :---: | :--- |
| `smoke_systems` | No | All 8 `Edgerunners2079.*` systems, HUD overlay attachment (`GetRootHops() > 0`), unified driving tick loop |
| `zero_ammo_melee` | No | Player ammo strip (`== 0`), `v_militech_basilisk` quest exemption, `caliburn_mordred` non-exempt, NPC melee dedupe counters |
| `drift_nitrous_hud` | No | Live Grip/Drift toggle, Nitrous test charge & trigger, `ShowBanner` & HUD telemetry verification |
| `beater_tuning_garage_ui` | Yes | `OpenPitStopHub(207901)`, `ExecuteCommandById` shared command bus, clean hub close |
| `loss_submersion_busted_loaner` | Yes | All 5 NCPD precinct coordinates, trophy re-buy lockout, slot-kind mapping (`Loaner`/`Beater`/`Trophy`) |
| `blacklist_progression_pinkslip` | Yes | All 10 Blacklist bosses (`#10 Rozar` -> `#1 Yorinobu`) in `bio/` order, trophy slot mapping, `#5 Kiwi` heat-spike flag |
| `probe_fitment_xform_api_check` | Yes | Tier 3 CET 1.39 transform/slot/ground-raycast API feasibility probe on 1 settled car (0 screenshots) |
| `probe_fitment_transform_dump` | Yes | Tier 3 warm numeric transform dump across 8 representative chassis (wheel hubs, resting ride height, custom parts, 0 screenshots) -> `fitment_dump.json` |

> **Numeric-First QA Policy**: See [TEST_MATRIX.md](./TEST_MATRIX.md) for the 4-tier verification pyramid (Tier 1 headless BVH, Tier 2 diff-only contact sheets, Tier 3 warm numeric transform dump, Tier 4 live screenshots reserved for shader/lighting/human sign-off).

## 5. Offline Verification Commands

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\verify_2079.ps1 -RunNegativeCompileTest
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\run_live_tests.ps1 -SelfTest
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\run_targeted_tests.ps1 -DryRun -Files r6/scripts/Edgerunners2079/Edgerunners2079DriftPhysicsSystem.reds,tools/cet_dev_harness/scenarios.lua
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ..\cp-devkit\tools\test_cp_lock.ps1
```
