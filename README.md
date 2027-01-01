# Cyberpunk 2077 - `cb2079`

Modding workspace and REDengine (Patch 2.51) engineering learnings for **Cyberpunk 2077 (Patch 2.51)**. Portable Antigravity `skills/`, `agents/`, and `rules/` live in `../cp-devkit`; parallel Kimi Code domain additions live in `../cp-devkit/.kimi` and install into `~/.kimi-code`. Both layouts coexist.

## Target Mod Stack (Patch 2.51)

- **Core Runtime Dependencies:** `RED4ext 1.32.0+`, `REDscript 1.0.5+`, `TweakXL 1.13.0+`, `ArchiveXL 1.29.0+`.
- **Audio / Framework Dependencies (Pinned):** `Codeware 1.23.1` (`psiberx/cp2077-codeware` tag `v1.23.1`) and `Audioware 1.12.3` (`cyb3rpsych0s1s/audioware` tag `v1.12.3` — required for REDscript 1.0.5 on Patch 2.51). No REDmod runtime dependency and no `-modded` launch flag (`--launcher-skip -skipStartScreen`). `Edgerunners2076_Audio.archive` and `Edgerunners2078_Audio.archive` are untouched.
- **Dev-Only:** `Cyber Engine Tweaks (CET) 1.39` (strictly for automated Game-in-the-Loop testing; never a player runtime requirement).

## Repository Layout

| Path | Purpose |
| --- | --- |
| `AGENTS.md` | Repository agent playbook, Patch 2.51 guardrails, multi-agent timeshare rules, and commit hygiene. |
| `../cp-devkit/docs/REDENGINE_251_QUIRKS.md` | Reusable Cyberpunk 2077 Patch 2.51 REDscript, UI/HUD, thread-safety, ArchiveXL, WolvenKit, rigging, audio, and CET engineering reference (canonical in `../cp-devkit`). |
| `../cp-devkit/docs/TIMESHARE_ARCHITECTURE.md` | OS-kernel multi-agent timeshare & resource-broker architecture (`%LOCALAPPDATA%\cp_broker`, canonical in `../cp-devkit`). |
| `docs/BLENDER_CHAR_STEERING.md` | Blender MCP + WolvenKit CP2077 character, outfit, ragdoll stress-test, and packing steering rules. |
| `docs/CAR_VISUAL_MOD_DESIGN.md` | Blender + WolvenKit CP2077 (Patch 2.51) custom vehicle visual mod design guide (wheels, widebody aero, clearance gates, CR2W guards). |
| `docs/VOICE_TTS_LEARNINGS.md` | Offline Qwen3-TTS VoiceDesign and FFmpeg Wwise voice mastering learnings. |
| `tools/cp_lock.ps1` | Thin typed forwarding shim -> `../cp-devkit/tools/cp_lock.ps1` (OS-kernel FIFO lock broker, Option 1 autodetect + 30s cooldown, pre-acquire reconciler). |
| `tools/deploy_to_gamedir.ps1` | Thin typed forwarding shim -> `../cp-devkit/tools/deploy_to_gamedir.ps1` (`Edgerunners2079` defaults + `-Uninstall`). |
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
- [../cp-devkit/docs/REDENGINE_251_QUIRKS.md](../cp-devkit/docs/REDENGINE_251_QUIRKS.md)
- [../cp-devkit/docs/TIMESHARE_ARCHITECTURE.md](../cp-devkit/docs/TIMESHARE_ARCHITECTURE.md)
- [docs/BLENDER_CHAR_STEERING.md](docs/BLENDER_CHAR_STEERING.md)
- [docs/CAR_VISUAL_MOD_DESIGN.md](docs/CAR_VISUAL_MOD_DESIGN.md)
- [docs/VOICE_TTS_LEARNINGS.md](docs/VOICE_TTS_LEARNINGS.md)
