# cb2079 - Cyberpunk 2077 (Patch 2.51) Agent Playbook

Read only the doc(s) relevant to your task before planning, auditing, or editing:
- `../cp-devkit/docs/REDENGINE_251_QUIRKS.md` - Reusable Patch 2.51 REDscript, UI, thread-safety, ArchiveXL, WolvenKit, rigging, audio, and CET guardrails.
- `../cp-devkit/docs/VEHICLE_251_QUIRKS.md` - Patch 2.51 vehicle drivetrain, wheel/sidewall/spinner, pursuit/roadblock/spike, camera, cyberware hop, and 256-component `VehicleObject` quirks (write new vehicle/driving quirks here).
- `../cp-devkit/docs/TIMESHARE_ARCHITECTURE.md` - Multi-agent host timeshare architecture (`%LOCALAPPDATA%\cp_broker`), global lock order, and pre-acquire reconciler contract.
- `docs/ARCHITECTURE.md` - Compact `§1.1` module & file routing map (all 21 `.reds` files, CET harness submodules, Blender/tool scripts), slot `0..15` contract table, and authoritative `Cb2079Facts` / reserved CName registry.
- `docs/BLENDER_CHAR_STEERING.md` - Blender MCP + WolvenKit CP2077 character, hair, outfit, ragdoll stress-test, and packing steering rules.
- `docs/CAR_VISUAL_MOD_DESIGN.md` - Blender + WolvenKit CP2077 (Patch 2.51) custom vehicle visual mod design guide (reusable wheel packs, CrystalCoat widebody aero, steer/bump clearance gates, CR2W crash guards).
- `docs/TEST_MATRIX.md` - Authoritative 4-tier Numeric-First Fitment QA pyramid (Tier 1 headless BVH gates via `tools/run_blender_parallel.py`, inner-loop `tools/blender_fitment_daemon.py`, Tier 2 diff-only contact sheets, Tier 3 warm `probe_fitment_transform_dump` + `compare_fitment_truth.py`, Tier 4 screenshots for shader/lighting/human sign-off only), canonical batched archive build commands, and change-to-test mapping. Required for every fitment/wheel/aero/archive `plan`, `author`, and `verify` task.
- `docs/VOICE_TTS_LEARNINGS.md` - Offline Qwen3-TTS VoiceDesign and FFmpeg Wwise voice mastering learnings.
- `../cp-devkit/{skills,agents,rules}` - Canonical portable Antigravity skills (`cp2077-blender-char`, `cp2077-blender-car`, `pi`, `audio-engineering`, `git-identity-scrub`, `macos-disk-sweep`) and `/pi` Swarm stage agent specs (`ingest`, `plan`, `red-team`, `author`, `verify`).
- **`/pi` Swarm Brief & Debug-Loop Hygiene**: Fresh Stage 1 (`ingest`), Stage 2 (`plan`), and Stage 4 (`author`) workers do not inherit previously read docs — explicitly list `AGENTS.md`, `../cp-devkit/docs/REDENGINE_251_QUIRKS.md`, `../cp-devkit/docs/VEHICLE_251_QUIRKS.md`, `docs/CAR_VISUAL_MOD_DESIGN.md`, `docs/TEST_MATRIX.md`, and `~/.gemini/config/skills/cp2077-blender-car/SKILL.md` (for any vehicle mesh/WolvenKit task) in every brief. Before starting slow live verification runs, **merge any pending QA/harness branches first** so workers never hit already-solved traffic/contact-sheet hazards. Any fitment claim ("no clipping", "fits all cars", "spot-check is sufficient") requires a per-chassis Tier 1 numeric gate covering that part pair across all 98 chassis + 4 beaters + 8 heroes (~30 s 8-shard); never extrapolate from 1-2 spot-check cars, and a screenshot PASS never overrides a missing or failing numeric gate. Pass `-MaxRunSeconds 2400` on full 100+ file `build_car_mods_archive.ps1` `wkit_export_import` runs (`1800s` can hit `[6/6]` validation; `1200s` is sufficient for `build_allcars_patch_archive.ps1`), assert `< 58,000` glTF-exported vertices per submesh in every Blender export script (REDengine 65,535 uint16 cap), cap cold `Cyberpunk2077.exe` reboots at **max 2** on `.reds` physics/PID/suspension/wheelie constant tuning before exposing a `*ForTest(...)` parameter vector for a single `-WarmSend` batched sweep (`0` reboots between tuples), run an offline 98-car donor overhang ground-strike pre-check (`atan2(z_overhang_clearance, x_axle_to_bumper)`) before targeting pitch/roll/drop envelopes, and follow **focused-probe-first** discipline (**ban repeated monolithic multi-scenario cold sign-off retries** — drop back immediately to the single failing 1-scenario focused probe until 100% green before re-running final sign-off, and archive milestone warm `report.json`s before 10-run `test_results` pruning wipes them). On **3 consecutive substantive `4 <-> 5` failures** on the same issue, `@verify` tags **`@coordinator` ONLY** for a read-only **Mode B forensic `@red-team`** audit (max 1 auto-audit/issue -> user check-in after 2 post-audit fails). Require `helpers.waitGameplayReadyStep(...)` both at step 1 and immediately after every `PrepareShowcaseStage()` / cross-district teleport (`> 10 m`) before HUD-hide, inputs, or vehicle impulses; leverage auto-stitched `contact_sheet_*.png` (`@verify` inspects contact sheets first, `@author` reads `0` images) and pure in-RAM HUD/traffic/crowd + NCPD wanted-heat suppression (`zero UserSettings.json` writes); follow `../cp-devkit/docs/VEHICLE_251_QUIRKS.md` §1/§5 staging, physical `W` park-lock, `|vf| >= 0.9` live-body calm gate, and wheelie rules; and triage native CTD module+offsets and `<= 235` vehicle component counts before serial live bisects.

## 1. Non-Negotiable Patch 2.51 Guardrails

- **Runtime Dependency Stance**: Core stack is pure zero-extra-dep (`RED4ext 1.32.0+`, `REDscript 1.0.5+`, `TweakXL 1.13.0+`, `ArchiveXL 1.29.0+`). **`Codeware 2.51` is explicitly optional/gated** and must NOT be added as a required dependency unless explicitly opted in for `InkUI` / `ScriptableService` features. CET `1.39` is strictly dev-only.
- **REDscript 1.0.5 Static Rules**:
  - Zero `persistent let` on `ScriptableSystem` (persist state via `QuestsSystem` facts).
  - Zero `new` on RED4 structs (`Vector2/3/4`, `inkMargin`, `HDRColor`, `MappinData`, `WorldTransform`, etc.), zero `new inkBorder()` (abstract), zero non-public enums, and zero mixed `wref<T>`/`ref<T>` ternaries.
  - Never call bare `GetGameInstance()` inside `MenuScenario_*`, `CreditsGameController`, `inkHUDGameController.OnInitialize()`, or `inkLogicController` (use `GetPlayerControlledObject().GetGame()` or `OnPlayerAttach(playerPuppet)`).
  - Use tight indoor raycasts (`+1.5m..-3.0m` / `+2.0m..-3.0m`) inside buildings and multi-tier streets — never `+40m` outdoor sky-ray fallbacks.
- **Thread Safety & Teardown**:
  - Never mutate `ScriptableSystem` fields/arrays or call `DelaySystem` inside `NPCPuppet` worker-thread hooks (`OnGameAttached`, `OnPostInitialize`, `OnAppearanceChangeFinishEvent`, `OnGodModeChanged`); marshal onto the main thread via **global-namespace** `ScriptableSystemRequest` classes (no `module` header).
  - Never call `TransactionSystem` synchronously inside `PreventionSpawnSystem.OnSpawnFinished` (defer `~0.35s`).
  - Never call `PreventionSpawnSystem.RequestDespawn*`, `VehicleSystem.ResetChaseManager`, or cast despawners inside `ScriptableSystem.OnDetach()` (causes `NULL+0x60` spinlock AV).
- **Archives, Audio & Tooling**:
  - Non-variant ArchiveXL `worldStreamingSector`s MUST use `variantIndices = @(0)` (never `@(0, 0)`) and assert `persistentNodes.Count == N && variantNodes.Count == 0`.
  - Clear `preloadLocalMaterialInstances = @()` and `preloadExternalMaterials = @()` whenever replacing/appending `localMaterialBuffer.materials` on `.mesh` files (prevents `Cyberpunk2077.exe+0xDA3207` OOB AV).
  - Author ArchiveXL 1.29.0 quest pins as `gameJournalQuestMultiMapPin` with a registered `GlobalNodeIDPathRegistry` reference and direct world coordinates in `offset` (working around `Extension.cpp:247`).
  - **Zero-Dependency Custom Voices & Multi-Mod Co-Install Allocation**: Use pure-Wwise HIRC tail-append (`54 B` pure-2D `AkPCM` `CAkSound` on root `vo` bus `0x5B770C24`, separate `Edgerunners2079_Voices_<Pack>.archive` with zero `*_VO_*` keys in `*_Loc.archive`, bottom-center `ShowSubtitle(...)` only, zero Audioware/Codeware). **Strict bank/ID ownership:** `cb2079` owns **`radio.bnk`**, `CAkSound`/`.wem` IDs **`207900001u..207999998u`**, and neuter sentinel **`207999999u`** — NEVER touch `cp_music.bnk` / `2076*` (`cb2076`) or `sfx_container.bnk` / `2078*` (`cb2078`) (see `../cp-devkit/docs/REDENGINE_251_QUIRKS.md` §7.6).
  - **ECU Modal/Prompt & Gameplay-Flow GITL Guardrails**: Follow `../cp-devkit/docs/REDENGINE_251_QUIRKS.md` §3 & §8.5 — enforce explicit modal root/canvas `Fill`/`TopLeft` + `SetAnchorPoint(0,0)` + visibility/opacity/scale (avoid `inkModalPopupState` when keeping live 3D world visible), guard `PopupsManager` / `ShardNotificationController` against mid-spawn `tok.TriggerCallback(null)` null-`UserData` (`Cyberpunk2077.exe+0xAA6312` `NULL+0x14` in `GetLocalizedText`: idempotent open/pending, `>= 2.0s` grace window, hard null-`UserData` early-abort without `wrappedMethod()`), use native ArchiveXL `onscreens.json` LocKeys + `ProcessRPGAction` override on custom `ActionBool` (never `@wrapMethod(interactionItemLogicController) SetLabel`), real gameplay-flow GITL verification with physical key injection, rendered UI assertions, and required screenshot QA.
  - All `tools/*.ps1` scripts MUST be strictly 7-bit ASCII (zero bytes `> 0x7F`) and Windows PowerShell 5.1-compatible (`Set-StrictMode -Version Latest`, no PS 7+ syntax).

## 2. Multi-Agent Timeshare Rules (`tools/cp_lock.ps1` & `%LOCALAPPDATA%\cp_broker`)

All sibling repos (`cb2076`, `cb2078`, `cb2079`, `2076-chars`, `2076-voices`) coordinate through the **single shared host broker** at `%LOCALAPPDATA%\cp_broker\` (canonical `../cp-devkit/tools/cp_lock.ps1`, invoked locally via thin typed shim `tools/cp_lock.ps1`):

- **Isolated Worktrees & Unique Temp Dirs**: Parallel agents working on the same repo MUST use separate `git worktree add` directories so per-worktree lock `workspace:<hash>` does not serialize independent edits. All offline verify/build scripts MUST use unique per-process temp directories (`%TEMP%\cb2079_<name>_<pid>_<guid>`) so parallel runs never collide.
- **Always Wrap Live Game Tests & Exclusive Host Jobs**: Every live GITL test (`run_live_tests.ps1 -LaunchGame` / `run_targeted_tests.ps1 -RunLive`), deployment, Blender MCP session, or GPU/TTS job MUST run through `tools/cp_lock.ps1` with finite `-AcquireTimeoutSeconds` and `-MaxRunSeconds`:
  ```powershell
  powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\tools\cp_lock.ps1 run `
    -LockProfile gitl_live_test -Worktree "<Worktree>" -GameDir "<GameDir>" -SavedGamesDir "<SavedGames>" `
    -AcquireTimeoutSeconds 600 -MaxRunSeconds 900 `
    -Command powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\tools\run_targeted_tests.ps1 -RunLive -GameDir "<GameDir>" -SavedGamesDir "<SavedGames>"
  ```
- **No Nested Lock-Upgrade / Self-Deadlock**: Never invoke `cp_lock.ps1 run` targeting the same worktree or overlapping locks while already holding a daemon `cp_lock.ps1 hold` lease in an ancestor or peer process. Nested `cp_lock.ps1 run` calls inside an active `run` lease automatically skip already-held resources via `CP_LOCK_HELD_RESOURCES` and exit `2` if they attempt to acquire any lock outside the parent lease.
- **Immutable Vanilla Cache for Offline Verify**: Offline REDscript verification MUST compile against `%LOCALAPPDATA%\cp_broker\vanilla_251_cache\` (initialized/verified via `tools/init_vanilla_cache.ps1`), never mutating or writing into `<GameDir>`.
- **Human Priority & Option 1 Autodetect**: Respect `HUMAN_PAUSE` (exit `20`) and Option 1 zero-daemon unmanaged `Cyberpunk2077.exe` detection + 30s post-exit cooldown (`%LOCALAPPDATA%\cp_broker\state\human_activity.json`, exit `21`, enforced pre-queue, in FIFO spin-loop, in `Invoke-PreAcquireReconcile` for `gitl_live_test`/`blender_mcp_session`/`tts_gpu_gen`, and in `deploy_to_gamedir.ps1`). CPU-only profiles (`offline_verify`, `archive_build`, `blender_headless_cpu`, `wkit_export_import`, `git_backup`) run unimpeded. Never kill a game process that is not recorded in `%LOCALAPPDATA%\cp_broker\state\managed_game.json` with matching `(pid, start_time_utc_ticks)`.

## 3. Global Save-Journal Producer Contract (`active_save_journal.json`)

When a live GITL test runner stages disposable saves into `<SavedGames>`, it MUST coordinate crash recovery with `cp_lock.ps1` by atomically writing `%LOCALAPPDATA%\cp_broker\saves\active_save_journal.json` (`schemaVersion: 1`) **before** staging any save files (and removing it only after normal teardown completes):

```json
{
  "schemaVersion": 1,
  "runId": "20261225_120000_abcd1234",
  "savedGamesDir": "<SavedGames>",
  "stagedSlotName": "ManualSave-901",
  "stagedSlotDir": "<SavedGames>\\ManualSave-901",
  "preExistingVolatileSaves": ["AutoSave-0"],
  "backupZipPath": "%LOCALAPPDATA%\\cp_broker\\saves\\backups\\20261225_120000_abcd1234.zip",
  "runStartUtcTicks": 639000000000000000,
  "runMaxEndUtcTicks": 639000010200000000
}
```

- **Write Atomicity**: Write to a sibling temp file in `%LOCALAPPDATA%\cp_broker\saves\` and replace via `[IO.File]::Replace` / `[IO.File]::Move`.
- **Fail-Closed Replay & Human-Save Guard**: On the next `game_runtime` acquisition (when 0 game processes are running), `cp_lock.ps1` validates `schemaVersion == 1`, exact normalized `savedGamesDir` match, `stagedSlotDir` direct-child `^ManualSave-9\d\d$` match, the `HUMAN_SAVE_GUARD` (refusing replay if `human_activity.json`, post-run `ManualSave-0..899`, or post-`runMaxEndUtcTicks` volatile saves indicate intervening human play), and zip-slip-free backup extraction to temp **before** deleting any file in `<SavedGames>`. Any mismatch or guard trigger exits `23` without mutating saves.

## 4. Git Identity & Privacy Hygiene

- **Commit Identity**: Always commit as `Alan <6239170+flowac@users.noreply.github.com>`. Audit both author and committer (`git log -n 5 --format="%H | %an <%ae> | %cn <%ce> | %s"`) before every push.
- **No Force Push**: Push with plain `git push origin master` (fetch + rebase if remote moved). Preserve the repository's `sha256` Git object format.
- **Zero Private Leaks**: Never commit local usernames, `C:\Users\<name>\` paths, real Steam userdata numeric IDs (`Steam\userdata\<id>\1091500`), or personal emails. Use placeholders (`<GameDir>`, `<SavedGames>`, `<Worktree>`, `%LOCALAPPDATA%\cp_broker`) in all docs, comments, and scripts.
