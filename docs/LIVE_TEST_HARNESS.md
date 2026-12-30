# Cyberpunk 2079 - Dev-Only CET 1.39 GITL Live Test Harness

> **Runtime Dependency Stance**: CET 1.39 (`tools/cet_dev_harness/`) is strictly **dev-only** for automated Game-in-the-Loop (GITL) verification. The shipping Cyberpunk 2079 mod (`r6/scripts/Edgerunners2079/` + `r6/tweaks/Edgerunners2079/`) remains zero-extra-dep (`RED4ext 1.32.0+`, `REDscript 1.0.5+`, `TweakXL 1.13.0+`, `ArchiveXL 1.29.0+`; zero `Codeware`).

## 1. Architecture & File-RPC v2 (`2.0.0`)

`tools/deploy_to_gamedir.ps1` omits the CET dev harness by default so end-user installs stay clean (`-IncludeCetDevHarness` is explicit opt-in). During live runs (`-LaunchGame` or `-WarmServe`), `tools/run_live_tests.ps1` exclusively stages `init.lua` and `scenarios.lua` from the active worktree into `<GameDir>\bin\x64\plugins\cyber_engine_tweaks\mods\Edgerunners2079Dev\`, purges sibling `Edgerunners207*Dev` directories, archives `*.log` + `live_debug.txt` into `test_results\<runId>\` before purging all `Edgerunners207*Dev` directories on teardown, and prunes `test_results\` to the newest `10` timestamped runs.

- **`gitl_cmd.json`** (host -> Lua): Polled every `0.15s` in `onUpdate` (`dt` clamped to `<= 0.25s`), consumed and deleted atomically.
- **`gitl_result.json`** (Lua -> host): Atomic `.tmp` rename containing `{ id, ok, message, timestamp, snapshot, logs, data }`.
- **`gitl_ready.json`** (Lua -> host): Heartbeat tracking `inEngagement`, `inInitUser`, `inInitialLoading`, `loadingSkipReady`, `onMainMenu`, `simAdvancing`, `isPreGame`, `inMenu`.
- **`gitl_screenshot_req.json` / `gitl_screenshot_ack.json`**: Pre-cleanup DPI-aware screenshot handshake with 8x8 (64-pixel) black-frame rejection. Whenever a warm batch or cold run captures `>= 4` raw screenshots, `run_live_tests.ps1` automatically stitches labeled `< 2 MB` contact sheets (`contact_sheet_01.png`, ... via `New-CpContactSheetPng`, max 9 tiles/sheet) while leaving all raw full-res PNGs untouched, excludes `contact_sheet_*.png` from `report.json`'s `screenshots` array, and surfaces them in `report.json`'s `contactSheets` array.
- **Zero-`UserSettings` Visual-QA Traffic, Crowd & NCPD Heat Suppression (`init.lua`)**: Road-staged visual-QA probes (`QA_TRAFFIC_SUPPRESS_SCENARIOS` plus auto-match for `probe_*` and `*showcase*` scenarios outside `QA_TRAFFIC_NEVER_SUPPRESS`, overridable via `cmd.params.suppressTraffic` or `helpers.setTrafficSuppressed(bool)`) run pure in-RAM traffic/crowd and NCPD wanted-heat suppression with zero `UserSettings.json` mutations: idempotent `exEntitySpawner` wrapping + player/owner/occupant guards (`helpers.protectEntity`), player-only `Invulnerable`, best-effort `TogglePreventionCrowdSpawns(false)` + in-RAM `GameOptions` snapshot/restore, conditional wanted-heat clear (`heat > 0 || chasing || pursuitActive`, `>= 1.0s` throttled during sweeps) + balanced `TogglePreventionSystem(..., "cb2079_qa_suppress")` hold guarded by `not isPreGameNow()`, and `0.25s` + post-teleport (`> 10m`) `85m` spatial sweeps (`TargetingSystem.GetTargetParts` + clean unmount + `EntityGameInterface.Destroy`), all restored in `cleanupActiveTaskState()` and surfaced via `qaTrafficSuppressed` / `qaTrafficWasSuppressed` / `qaTrafficSweeps` / `qaClearedVehicles` / `qaClearedPeds` / `qaPreventionDisabled` / `qaPreventionWasDisabled` / `qaClearedWantedCount` in `snapshot`.

## 2. Start-Screen Dismissal & Readiness Barrier

- **Observers**: `EngagementScreenGameController`, `InitializeUserScreenGameController`, `InitialLoadingScreenLogicController` (`OnAnimReadyForLoadingSkipEvent`), `PatchNotesGameController` (`Close()`), `gameuiInGameMenuGameController` (native RTTI name), and `SingleplayerMenuGameController` / `LoadGameMenuGameController` (`OnSavesForLoadReady` only; never overwritten by `OnQuickLoadSavesReady`).
- **Foreground-Guarded `VK_SPACE`**: During engagement or `loadingSkipReady`, `run_live_tests.ps1` invokes `Cb2079WindowCaptureV2.SendSpacePulse(hWnd, true)` which verifies `GetForegroundWindow() == hWnd` **before** calling `SendInput` with scancode `0x39` ("Press Space to Continue"), preventing keystroke leaks into other apps.
- **Readiness Barrier**: Tracks post-load simulation progress via `EngineTime.ToFloat(Game.GetSimTime())` (requiring 3 advancing ticks with `UI_System.IsInMenu == false`). Always run `helpers.waitGameplayReadyStep(...)` both at step 1 AND immediately after every `PrepareShowcaseStage()`, `PrepareShowcaseLotStage()`, or cross-district teleport (`> 10 m`).
- **Two-Stage Showcase Split (`PrepareShowcaseLotStage()` vs `PrepareShowcaseStage()`)**:
  - **`PrepareShowcaseLotStage()`** (`Edgerunners2079GarageTuningSystem.reds`): Teleports directly (zero road-spline snapping, `13:30` daylight, tight `+2.0m..-3.0m` ground raycast) onto the empirically verified sunlit razor-flat Pacifica GIM concrete showroom deck `(-2263.2, -1962.3, 27.26, yaw=-90.0)` (`maxDz = 0.006m` over `12x12m`, zero traffic lanes/curbs, `>= 10.4m` 360-deg clearance, open sky). Used by all **21 static visual, wheel, aero, fitment, transform, and ECU showcase scenarios**.
  - **`PrepareShowcaseStage()`**: Preserved 100% untouched (road-snapping default + Heywood Vista Del Rey `(-1206.0, -960.0, 11.5)` fallback) for all **17 driving, wheelie, street-race, pursuit, AI-rival, and cyberware scenarios** plus the **4 road/traffic/impulse hybrids** (`probe_traffic_wheel_size_and_rake`, `wheel_offset_and_tire_sidewalls_ecu`, `neon_underglow_and_nos_purge`, `aero_styling_double_wing_e2e`).
- **Vehicle GITL Staging & Anti-Flake Rules** *(see `../cp-devkit/docs/VEHICLE_251_QUIRKS.md` §1 & §5)*:
  - **Park-lock release & brake clear**: Call `ForceBrakesUntilStoppedOrFor(0.01)` (never `0.0`) AND inject a physical `W` throttle hold (`1200–1800 ms`) so freshly mounted summoned player vehicles exit park-lock cleanly.
  - **Live-body calm gate & single launch pulse**: Require `|vf| >= 0.9` + `>= 1.5 s` `simTime` calm (`spd <= 0.25, |vz| <= 0.20, |pitchRate| <= 3.0` for `>= 0.5 s`), fire **at most 1** launch `PhysicalImpulseEvent`, and **abort** on gate/mount timeout (`validTupleCount <= 0 -> abort`).
  - **Spawn path & `burnt_01` wreck guard**: `exEntitySpawner` blocks `MountPlayerInVehicle` (`mount_timeout`) — use player-vehicle summon when mounting V; prefer `*_player`/`*_urban`/non-`_poor` records in wheel probes and guard dynamic spawns (`kaukaz_bratsk_dumpster`, `*_poor`) against `burnt_01` wheel-less rolls via `FindComponentByName` + `ScheduleAppearanceChange`.
  - **2-phase `Z = 22.0` pre-stage teleport & cold-boot LOD wheel re-snapshot**: Teleport to `Z = 22.0` (`|Z - roadZ| > 8 m`) + `0.8 s` wait **before** `PrepareShowcaseStage()`, assert `relPitch = worldPitch - pitch0`, and re-poll `snapshotVehicleWheels` up to `2.0 s` while `wheelOn == 0 && tireOn == 0 && flatOn == 0` on cold stream-in.
  - **Unconditional abort teardown & known flake**: Run `DespawnShowcaseVehicle` + `Reset*ForTest` unconditionally on every abort/timeout exit. *Known open flake*: `rg_nos_real_keys_and_javelina_wheelie` has an uninvestigated physical `LCTRL` standstill purge timing flake (`count=2 (before=2)` after `stage_and_mount_hella_nos`).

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
- **`-StopWarm`**: Requests graceful shutdown, log archival, `Edgerunners207*Dev` purge, and `test_results` retention pruning (`10` newest runs), and **synchronously waits** until `serverPid` and `gamePid` have exited, `warm_gitl_session.json` is removed (cleared last in `-WarmServe`'s `finally` block after `last_managed_exit.json`, `active_save_journal.json` recovery, `*Dev` purge, and `report.json`), and `active_save_journal.json` is gone (failing closed exit `23` if an owned journal is orphaned after exit) so an immediately-chained `cp_lock.ps1` / `deploy_to_gamedir.ps1` call never races teardown.
- **Binary Changes, Focused-Probe-First & Final Sign-Off**: Any `.reds`, `.yaml`, or `.archive` change requires `-StopWarm` -> `tools/deploy_to_gamedir.ps1` -> fresh `-WarmServe` or cold run. Final verification sign-off always requires a cold one-shot `-LaunchGame -ExitAfterRun` run — **never re-run multi-scenario cold sign-off suites back-to-back** on a sub-case failure (drop back immediately to the single failing focused probe until 100% green, and archive milestone warm `report.json`s before 10-run `test_results` retention prunes them).

## 4. Automated Scenario Catalog (`scenarios.lua` — 13 Submodules, 48 Scenarios)

`scenarios.lua` loads 13 submodules under `tools/cet_dev_harness/scenarios/*.lua` via pure `loadfile` + `pcall` and enforces a fail-closed 1:1 builder/catalog completeness check across all **48 registered scenarios**:

| Submodule (`scenarios/*.lua`) | Count | Scenarios & Coverage |
| :--- | :---: | :--- |
| `core_gameplay` | 8 | `smoke_systems`, `zero_ammo_melee`, `drift_nitrous_hud`, `beater_tuning_garage_ui`, `loss_submersion_busted_loaner`, `blacklist_progression_pinkslip`, `apartment_browser_modular_shop`, `perf_scaling_and_routes` |
| `ecu_and_appearances` | 3 | `hood_ecu_laptop_tuning`, `car_mods_16_appearances_ecu_prop`, `ai_rival_drift_prototype` |
| `visual_showcase_and_decals` | 3 | `car_mods_visual_showcase`, `neon_underglow_and_nos_purge`, `decals_and_wheel_size_ecu` |
| `street_and_sidewalls` | 2 | `burnout_street_race_and_ncpd_star`, `wheel_offset_and_tire_sidewalls_ecu` |
| `pursuit_and_cyberware` | 3 | `pursuit_hud_roadblock_spikes`, `police_db_and_chase_cam`, `cyberware_barrier_hop_and_spike_reflex` |
| `e2e_and_allcars_aero` | 5 | `car_overhaul_e2e`, `fix10_real_play_e2e`, `phase0_allcars_probe`, `allcars_aero_dual_axle_street_ecu`, `phase0_xform_probe` |
| `aero_and_hero_probes` | 2 | `aero_styling_double_wing_e2e`, `qa3_hero_lore_probe` |
| `nos_and_stance_probes` | 4 | `phase0_nos_stance_probe`, `probe_nos_zero_bursts`, `probe_nos_wheelie_20_30_camber`, `probe_traffic_wheel_size_and_rake` |
| `rg_ecu_and_driving` | 3 | `rg_ecu_guards_and_aero_ui`, `rg_stolen_traffic_drive_and_spinner_20m`, `rg_nos_real_keys_and_javelina_wheelie` |
| `rg_race_pursuit_cyberware` | 3 | `rg_street_race_burnout_and_rivals`, `rg_pursuit_drive_spikes_knobby_and_db`, `rg_cyberware_hop_reflex_cam_hp_coinstall` |
| `fitment_probes` | 5 | `probe_visual_fitment_audit`, `probe_fitment_xform_api_check`, `probe_fitment_transform_dump`, `probe_spinner_lineup_maimai_type66`, `probe_wheel_fitment_closeup` |
| `wheel_combo_probes` | 5 | `probe_phase0_ent_appearance_size`, `probe_ws1_ecu_presets_3tier`, `probe_ws3_wheelie_sweep`, `probe_wheel_combo_garbage_truck`, `probe_dual_axle_full_unlink` |
| `ws1_wheel_probes` | 2 | `probe_maimai_default_wheels`, `probe_parking_lot_survey` |

> **Numeric-First QA Policy**: See [TEST_MATRIX.md](./TEST_MATRIX.md) for the 4-tier verification pyramid (Tier 1 headless BVH, Tier 2 diff-only contact sheets, Tier 3 warm numeric transform dump, Tier 4 live screenshots reserved for shader/lighting/human sign-off).

## 5. Offline Verification Commands

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\verify_2079.ps1 -RunNegativeCompileTest
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\run_live_tests.ps1 -SelfTest   # checks 1..13 (incl. Check 13 contact-sheet stitching)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\run_targeted_tests.ps1 -DryRun -Files r6/scripts/Edgerunners2079/Edgerunners2079DriftPhysicsSystem.reds,tools/cet_dev_harness/scenarios.lua
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ..\cp-devkit\tools\test_cp_lock.ps1
```
