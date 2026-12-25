# cb2079 - Cyberpunk 2077 (Patch 2.51) Agent Playbook

Read only the doc(s) relevant to your task before planning, auditing, or editing:
- `docs/REDENGINE_251_QUIRKS.md` - Reusable Patch 2.51 REDscript, UI, thread-safety, ArchiveXL, WolvenKit, rigging, audio, and CET guardrails.
- `docs/TIMESHARE_ARCHITECTURE.md` - Multi-agent host timeshare architecture (`%LOCALAPPDATA%\cp_broker`), global lock order, and pre-acquire reconciler contract.
- `docs/BLENDER_CHAR_STEERING.md` - Blender MCP + WolvenKit CP2077 character, hair, outfit, ragdoll stress-test, and packing steering rules.
- `docs/VOICE_TTS_LEARNINGS.md` - Offline Qwen3-TTS VoiceDesign and FFmpeg Wwise voice mastering learnings.
- `skills/` & `agents/` & `rules/AGENTS.md` - Portable Antigravity skills (`cp2077-blender-char`, `pi`, `audio-engineering`, `git-identity-scrub`, `macos-disk-sweep`) and `/pi` Swarm stage agent specs (`ingest`, `plan`, `red-team`, `author`, `verify`).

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
- **Archives & Tooling**:
  - Non-variant ArchiveXL `worldStreamingSector`s MUST use `variantIndices = @(0)` (never `@(0, 0)`) and assert `persistentNodes.Count == N && variantNodes.Count == 0`.
  - Clear `preloadLocalMaterialInstances = @()` and `preloadExternalMaterials = @()` whenever replacing/appending `localMaterialBuffer.materials` on `.mesh` files (prevents `Cyberpunk2077.exe+0xDA3207` OOB AV).
  - Author ArchiveXL 1.29.0 quest pins as `gameJournalQuestMultiMapPin` with a registered `GlobalNodeIDPathRegistry` reference and direct world coordinates in `offset` (working around `Extension.cpp:247`).
  - All `tools/*.ps1` scripts MUST be strictly 7-bit ASCII (zero bytes `> 0x7F`) and Windows PowerShell 5.1-compatible (`Set-StrictMode -Version Latest`, no PS 7+ syntax).

## 2. Multi-Agent Timeshare Rules (`cp_broker`)

- **Isolated Worktrees**: Parallel agents working on the same repo MUST use separate `git worktree add` directories so per-worktree lock `workspace:<hash>` does not serialize independent edits.
- **Always Use `cp_lock.ps1` with Finite Timeouts**: Every agent invocation of `cp_lock.ps1 run` or `cp_lock.ps1 hold` MUST pass a finite `-AcquireTimeoutSeconds` (e.g. `120`–`600`) and `-MaxRunSeconds` for `run` jobs.
- **No Nested Lock-Upgrade / Self-Deadlock**: Never invoke `cp_lock.ps1 run` targeting the same worktree or overlapping locks while already holding a daemon `cp_lock.ps1 hold` lease in an ancestor or peer process.
- **Immutable Vanilla Cache for Offline Verify**: Offline REDscript verification MUST compile against `%LOCALAPPDATA%\cp_broker\vanilla_251_cache\`, never mutating or writing into `<GameDir>`.
- **Human Priority**: Respect `HUMAN_PAUSE` (exit `20`) and unmanaged `Cyberpunk2077.exe` processes (exit `21`). Never kill a game process that is not recorded in `%LOCALAPPDATA%\cp_broker\state\managed_game.json` with matching `(pid, start_time_utc_ticks)`.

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
  "runStartUtcTicks": 639000000000000000
}
```

- **Write Atomicity**: Write to a sibling temp file in `%LOCALAPPDATA%\cp_broker\saves\` and replace via `[IO.File]::Replace` / `[IO.File]::Move`.
- **Fail-Closed Replay**: On the next `game_runtime` acquisition (when 0 game processes are running), `cp_lock.ps1` validates `schemaVersion == 1`, exact normalized `savedGamesDir` match, `stagedSlotDir` direct-child `^ManualSave-9\d\d$` match, and zip-slip-free backup extraction to temp **before** deleting any file in `<SavedGames>`. Any mismatch exits `23` without mutating saves.

## 4. Git Identity & Privacy Hygiene

- **Commit Identity**: Always commit as `Alan <6239170+flowac@users.noreply.github.com>`. Audit both author and committer (`git log -n 5 --format="%H | %an <%ae> | %cn <%ce> | %s"`) before every push.
- **No Force Push**: Push with plain `git push origin master` (fetch + rebase if remote moved). Preserve the repository's `sha256` Git object format.
- **Zero Private Leaks**: Never commit local usernames, `C:\Users\<name>\` paths, real Steam userdata numeric IDs (`Steam\userdata\<id>\1091500`), or personal emails. Use placeholders (`<GameDir>`, `<SavedGames>`, `<Worktree>`, `%LOCALAPPDATA%\cp_broker`) in all docs, comments, and scripts.
