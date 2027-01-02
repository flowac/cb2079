# Cyberpunk 2077 - `cb2079`

Modding workspace and REDengine (Patch 2.51) engineering learnings for **Cyberpunk 2077 (Patch 2.51)**. Portable Antigravity `skills/`, `agents/`, and `rules/` live in `../cp-devkit`; parallel Kimi Code domain additions live in `../cp-devkit/.kimi` and install into `~/.kimi-code`. Both layouts coexist.

## Target Mod Stack (Patch 2.51)

- **Core Runtime Dependencies:** `RED4ext 1.32.0+`, `REDscript 1.0.5+`, `TweakXL 1.13.0+`, `ArchiveXL 1.29.0+`.
- **Audio / Framework Dependencies (Pinned):** `Codeware 1.23.1` (`psiberx/cp2077-codeware` tag `v1.23.1`, installs under `<GameDir>\red4ext\plugins\Codeware\` — `Codeware.dll` + `Scripts\*.reds`, **not** `r6\scripts\Codeware\`) and `Audioware 1.12.3` (`cyb3rpsych0s1s/audioware` tag `v1.12.3`, non-`DEV_ONLY` release — required over `v1.12.0`, which fails REDscript `1.0.5` with 11 errors; installs `<GameDir>\red4ext\plugins\audioware\audioware.dll` + `r6\scripts\Audioware\*.reds` and loads `r6\audioware\Edgerunners2079\audios.yml`). No REDmod runtime dependency and no `-modded` launch flag (`--launcher-skip -skipStartScreen`). `Edgerunners2076_Audio.archive` and `Edgerunners2078_Audio.archive` are untouched (Audioware never overrides `.bnk` files).
- **Dev-Only:** `Cyber Engine Tweaks (CET) 1.39` (strictly for automated Game-in-the-Loop testing; never a player runtime requirement).

> [!WARNING]
> **REDscript `1.0.5` + Raw Codeware `1.23.1` (`Codeware.Global.reds:42198` `GetInnerNode`) Incompatibility:**
> Installing an unmodified upstream `Codeware-1.23.1.zip` manually into `<GameDir>` triggers `OVERRIDE_RETURN_TYPE_MISMATCH` on `red4ext\plugins\Codeware\Scripts\Codeware.Global.reds:42198` (`GetInnerNode`) under REDscript `1.0.5`, **aborting all in-game REDscript compilation on launch**. Always install host audio dependencies with `tools\install_audio_deps.ps1` (which normalizes that single return type to `script_ref<worldCookedMeshInnerNode>` and hoists two Audioware `UNSAFE_ARRAY_EVALUATION` array literals at `r6\scripts\Audioware\Callback.reds:10` & `Codeware.reds:62` strictly on staged/installed copies while leaving reference zips untouched; see [REDENGINE_251_QUIRKS.md](../cp-devkit/docs/REDENGINE_251_QUIRKS.md) §7.7):
>
> ```powershell
> # Install pinned Codeware 1.23.1 + Audioware 1.12.3 into <GameDir> AND seed offline dep_scripts cache
> powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\install_audio_deps.ps1 -GameDir "<GameDir>"
>
> # Seed/refresh ONLY the offline %LOCALAPPDATA%\cp_broker\vanilla_251_cache\dep_scripts cache (for verify_2079.ps1 Check 1)
> powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\sync_dep_scripts.ps1
> ```
>
> Local Codeware `v1.23.1` & Audioware `v1.12.3` git clones, release zips/extracts, and SHA-256 `manifest.json` live under gitignored **`cb2079/tools/refs/`** (`cp2077-codeware/`, `audioware/`, `releases/`), **not** `../cb2076/tools/refs/`.

## Repository Layout

| Path | Purpose |
| --- | --- |
| `AGENTS.md` | Repository agent playbook, Patch 2.51 guardrails, multi-agent timeshare rules, and commit hygiene. |
| `docs/ARCHITECTURE.md` | Module routing map (`22` `.reds` files, `21`-file / `65`-scenario CET harness), slot `0..127` registry, `Cb2079Facts`, and Audioware / M3 custom horn contracts. |
| `docs/TEST_MATRIX.md` | 4-tier Numeric-First Fitment QA pyramid, offline REDscript/Audioware/SelfTest gates, and canonical archive build commands. |
| `docs/LIVE_TEST_HARNESS.md` | Dev-only CET 1.39 File-RPC v2 harness, `-WarmServe`/`-WarmSend`, showcase staging, and `65`-scenario catalog. |
| `../cp-devkit/docs/REDENGINE_251_QUIRKS.md` | Reusable Cyberpunk 2077 Patch 2.51 REDscript, UI/HUD, thread-safety, ArchiveXL, WolvenKit, rigging, Wwise & opt-in Codeware/Audioware (§7.7), and CET (§8.2) reference (canonical in `../cp-devkit`). |
| `../cp-devkit/docs/VEHICLE_251_QUIRKS.md` | Patch 2.51 vehicle drivetrain, wheel/spinner, Path A1 `MeshComponent.visualScale` (`ADD_FIELD_CONFLICT` guard), `OnGameDetach()`, pursuit/spike, 256-component budget, and GITL staging quirks (canonical in `../cp-devkit`). |
| `../cp-devkit/docs/TIMESHARE_ARCHITECTURE.md` | OS-kernel multi-agent timeshare & resource-broker architecture (`%LOCALAPPDATA%\cp_broker`, `dep_scripts\`, `r6\audioware\` deployer mirror, canonical in `../cp-devkit`). |
| `docs/BLENDER_CHAR_STEERING.md` | Blender MCP + WolvenKit CP2077 character, outfit, ragdoll stress-test, and packing steering rules. |
| `docs/CAR_VISUAL_MOD_DESIGN.md` | Blender + WolvenKit CP2077 (Patch 2.51) custom vehicle visual mod design guide (wheels, widebody aero, clearance gates, CR2W guards). |
| `docs/VOICE_TTS_LEARNINGS.md` | Offline Qwen3-TTS VoiceDesign and FFmpeg Wwise voice mastering learnings. |
| `r6/audioware/Edgerunners2079/` | Audioware sound manifest (`audios.yml`, `4` `sfx:` IDs) and synthesized `.ogg` horn/probe assets (`sfx/*.ogg`), auto-mirrored by `deploy_to_gamedir.ps1`. |
| `tools/install_audio_deps.ps1` & `tools/sync_dep_scripts.ps1` | Pinned Codeware `1.23.1` + Audioware `1.12.3` host installer and offline `dep_scripts` cache seeder (REDscript `1.0.5` normalization + SHA-256 verification). |
| `tools/refs/` *(gitignored)* | Local Codeware `v1.23.1` (`cp2077-codeware/`) & Audioware `v1.12.3` (`audioware/`) source clones, release zips/extracts, and SHA-256 `releases/manifest.json` (centralized here, not `../cb2076/tools/refs/`). |
| `tools/cp_lock.ps1` | Thin typed forwarding shim -> `../cp-devkit/tools/cp_lock.ps1` (OS-kernel FIFO lock broker, Option 1 autodetect + 30s cooldown, pre-acquire reconciler). |
| `tools/deploy_to_gamedir.ps1` | Thin typed forwarding shim -> `../cp-devkit/tools/deploy_to_gamedir.ps1` (`Edgerunners2079` defaults + optional `r6\audioware\` mirror + `-Uninstall`). |
| `tools/init_vanilla_cache.ps1` | Thin typed forwarding shim -> `../cp-devkit/tools/init_vanilla_cache.ps1` (immutable `%LOCALAPPDATA%\cp_broker\vanilla_251_cache`). |
| `../cp-devkit/tools/test_cp_lock.ps1` | Self-contained, sandboxed offline test suite for `cp_lock.ps1`, `deploy_to_gamedir.ps1`, `init_vanilla_cache.ps1`, and repo shims. |
| `../cp-devkit/{skills,agents,rules}` | Canonical sibling repo hosting Antigravity skills, `/pi` Swarm agent specs, and global routing rules. |
| `../cp-devkit/.kimi` and `~/.kimi-code` | Parallel Kimi domain-skill source and installed Kimi runtime; generic `pi-*` pipeline roles come from `../Kipe`. |

## Shared Host Timeshare (`tools/cp_lock.ps1`)

`tools/cp_lock.ps1` shares `%LOCALAPPDATA%\cp_broker` with sibling repos (`cb2076`, `cb2078`, `cb2079`) to serialize exclusive Windows host resources (`workspace:<hash>`, `desktop_ui`, `blender_mcp`, `game_runtime`, `gpu_exclusive`, `wolvenkit_export`, `git_backup_mirror`).

```powershell
# Inspect live broker status (holders, queue, pause flag, managed game, save journal)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\cp_lock.ps1 status -Json

# Wrap any live game test through the shared host lock broker
& .\tools\cp_lock.ps1 run `
  -LockProfile gitl_live_test -Worktree "<Worktree>" -GameDir "<GameDir>" -SavedGamesDir "<SavedGames>" `
  -AcquireTimeoutSeconds 600 -MaxRunSeconds 900 `
  -Command @('powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', '.\tools\run_targeted_tests.ps1', '-RunLive', '-GameDir', '<GameDir>', '-SavedGamesDir', '<SavedGames>')

# Verify the shared immutable Patch 2.51 vanilla cache (read-only)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\init_vanilla_cache.ps1 -VerifyOnly

# Run the isolated offline self-test suite (strictly inside %TEMP%\cp_lock_test_*)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ..\cp-devkit\tools\test_cp_lock.ps1
```

## Documentation

- [AGENTS.md](AGENTS.md)
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
- [docs/TEST_MATRIX.md](docs/TEST_MATRIX.md)
- [docs/LIVE_TEST_HARNESS.md](docs/LIVE_TEST_HARNESS.md)
- [docs/DESIGN_2079.md](docs/DESIGN_2079.md)
- [../cp-devkit/docs/REDENGINE_251_QUIRKS.md](../cp-devkit/docs/REDENGINE_251_QUIRKS.md)
- [../cp-devkit/docs/VEHICLE_251_QUIRKS.md](../cp-devkit/docs/VEHICLE_251_QUIRKS.md)
- [../cp-devkit/docs/TIMESHARE_ARCHITECTURE.md](../cp-devkit/docs/TIMESHARE_ARCHITECTURE.md)
- [docs/BLENDER_CHAR_STEERING.md](docs/BLENDER_CHAR_STEERING.md)
- [docs/CAR_VISUAL_MOD_DESIGN.md](docs/CAR_VISUAL_MOD_DESIGN.md)
- [docs/VOICE_TTS_LEARNINGS.md](docs/VOICE_TTS_LEARNINGS.md)
