# Cyberpunk 2079 - Dev-Only CET 1.39 GITL Live Test Harness

> **Runtime Dependency Stance**: CET 1.39 (`tools/cet_dev_harness/`) is strictly **dev-only** for automated Game-in-the-Loop (GITL) verification. The shipping Cyberpunk 2079 mod (`r6/scripts/Edgerunners2079/` + `r6/tweaks/Edgerunners2079/`) remains zero-extra-dep (`RED4ext 1.32.0+`, `REDscript 1.0.5+`, `TweakXL 1.13.0+`, `ArchiveXL 1.29.0+`; zero `Codeware`).

## 1. Architecture & File-RPC v2 (`2.0.0`)

`tools/deploy_to_gamedir.ps1` omits the CET dev harness by default so end-user installs stay clean (`-IncludeCetDevHarness` is explicit opt-in). During live runs (`-LaunchGame` or `-WarmServe`), `tools/run_live_tests.ps1` exclusively stages `init.lua` and `scenarios.lua` from the active worktree into `<GameDir>\bin\x64\plugins\cyber_engine_tweaks\mods\Edgerunners2079Dev\`, purges sibling `Edgerunners207*Dev` directories, archives `*.log` + `live_debug.txt` into `test_results\<runId>\` before purging all `Edgerunners207*Dev` directories on teardown, and prunes `test_results\` to the newest `10` timestamped runs.

- **`gitl_cmd.json`** (host -> Lua): Polled every `0.15s` in `onUpdate` (`dt` clamped to `<= 0.25s`), consumed and deleted atomically.
- **`gitl_result.json`** (Lua -> host): Atomic `.tmp` rename containing `{ id, ok, message, timestamp, snapshot, logs, data }`.
- **`gitl_ready.json`** (Lua -> host): Heartbeat tracking `inEngagement`, `inInitUser`, `inInitialLoading`, `loadingSkipReady`, `onMainMenu`, `simAdvancing`, `isPreGame`, `inMenu`.
- **`gitl_screenshot_req.json` / `gitl_screenshot_ack.json`**: Pre-cleanup DPI-aware screenshot handshake with 8x8 (64-pixel) black-frame rejection. Whenever a warm batch or cold run captures `>= 4` raw screenshots, `run_live_tests.ps1` automatically stitches labeled `< 2 MB` contact sheets (`contact_sheet_01.png`, ... via `New-CpContactSheetPng`, max 9 tiles/sheet) while leaving all raw full-res PNGs untouched, excludes `contact_sheet_*.png` from `report.json`'s `screenshots` array, and surfaces them in `report.json`'s `contactSheets` array.
- **Zero-`UserSettings` Visual-QA Traffic & Crowd Suppression (`init.lua`)**: Road-staged visual-QA probes (`QA_TRAFFIC_SUPPRESS_SCENARIOS` plus auto-match for `probe_*` and `*showcase*` scenarios outside `QA_TRAFFIC_NEVER_SUPPRESS`, overridable via `cmd.params.suppressTraffic` or `helpers.setTrafficSuppressed(bool)`) run pure in-RAM traffic/crowd suppression with zero `UserSettings.json` mutations: idempotent `exEntitySpawner` wrapping + player/owner/occupant guards (`helpers.protectEntity`), player-only `Invulnerable`, best-effort `TogglePreventionCrowdSpawns(false)` + in-RAM `GameOptions` snapshot/restore, and `0.25s` + post-teleport (`> 10m`) `85m` spatial sweeps (`TargetingSystem.GetTargetParts` + clean unmount + `EntityGameInterface.Destroy`), all restored in `cleanupActiveTaskState()` and surfaced via `qaTrafficSuppressed` / `qaTrafficWasSuppressed` / `qaTrafficSweeps` / `qaClearedVehicles` / `qaClearedPeds` in `snapshot`.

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

## 3.5. Single-Lease Warm Keep-Alive Mode (`-WarmServe` / `-WarmSend` / `-WarmStatus` / `-StopWarm`)

For fast inner-loop scenario/Lua iteration (`~2-8s` per batch vs cold boot), launch one warm session inside a single outer `cp_lock.ps1 run -LockProfile gitl_live_test` lease:

- **`-WarmServe [-IdleTimeoutSec 600] [-SaveFixture <Name>]`**: Reserves a `75s` graceful teardown margin before lease expiry, polls `HUMAN_PAUSE` every `<= 1.0s` (exit `20`), pre-stages repo save fixtures into distinct boot-cached `^ManualSave-9\d\d$` slots recorded in `active_save_journal.json`'s additive `stagedSlotDirs`, and keeps `Cyberpunk2077.exe` running while serving FIFO IPC requests from `%LOCALAPPDATA%\cp_broker\state\warm_ipc\`.
- **`-WarmStatus`**: Reads `%LOCALAPPDATA%\cp_broker\state\warm_gitl_session.json` locally (`0` IPC) without touching `<GameDir>` or `<SavedGames>`.
- **`-WarmSend [-ReloadSave] [-SaveFixture <Name>] -Scenarios <list>`**: Dispatches a warm batch (tagging results `"mode": "warm"`, emitting `WARM_CONTACT_SHEETS=...` when `>= 4` raw shots are stitched); the CET harness hot-reloads `scenarios.lua` via pure `loadfile("scenarios.lua")` + `pcall` on `run_scenario` / `reload_scenarios` (clearing `Scenarios = nil` on syntax error so stale code never false-greens). When switching from a traffic-suppressed visual probe to a traffic/pursuit scenario (e.g. `burnout_street_race_and_ncpd_star`), pass `-ReloadSave` so ambient traffic repopulates immediately.
- **`-StopWarm`**: Requests graceful shutdown, log archival, `Edgerunners207*Dev` purge, and `test_results` retention pruning (`10` newest runs).
- **Binary Changes & Final Sign-Off**: Any `.reds`, `.yaml`, or `.archive` change requires `-StopWarm` -> `tools/deploy_to_gamedir.ps1` -> fresh `-WarmServe` or cold run. Final verification sign-off always requires a cold one-shot `-LaunchGame -ExitAfterRun` run.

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
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\run_live_tests.ps1 -SelfTest   # checks 1..13 (incl. Check 13 contact-sheet stitching)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\run_targeted_tests.ps1 -DryRun -Files r6/scripts/Edgerunners2079/Edgerunners2079DriftPhysicsSystem.reds,tools/cet_dev_harness/scenarios.lua
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ..\cp-devkit\tools\test_cp_lock.ps1
```
