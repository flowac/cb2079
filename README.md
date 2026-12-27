# Cyberpunk 2077 - `cb2079`

Modding workspace, REDengine (Patch 2.51) engineering learnings, and portable Antigravity skills/agents bundle for **Cyberpunk 2077 (Patch 2.51)**.

## Target Mod Stack (Patch 2.51)

- **Core Runtime Dependencies:** `RED4ext 1.32.0+`, `REDscript 1.0.5+`, `TweakXL 1.13.0+`, `ArchiveXL 1.29.0+`.
- **Optional / Gated:** `Codeware 2.51` (optional/gated; not a required runtime dependency unless explicitly opted in for `InkUI` / `ScriptableService` features).
- **Dev-Only:** `Cyber Engine Tweaks (CET) 1.39` (strictly for automated Game-in-the-Loop testing; never a player runtime requirement).

## Repository Layout

| Path | Purpose |
| --- | --- |
| `AGENTS.md` | Repository agent playbook, Patch 2.51 guardrails, multi-agent timeshare rules, and commit hygiene. |
| `docs/REDENGINE_251_QUIRKS.md` | Reusable Cyberpunk 2077 Patch 2.51 REDscript, UI/HUD, thread-safety, ArchiveXL, WolvenKit, rigging, audio, and CET engineering reference. |
| `docs/TIMESHARE_ARCHITECTURE.md` | OS-kernel multi-agent timeshare & resource-broker architecture (`%LOCALAPPDATA%\cp_broker`). |
| `docs/BLENDER_CHAR_STEERING.md` | Blender MCP + WolvenKit CP2077 character, outfit, ragdoll stress-test, and packing steering rules. |
| `docs/CAR_VISUAL_MOD_DESIGN.md` | Blender + WolvenKit CP2077 (Patch 2.51) custom vehicle visual mod design guide (wheels, widebody aero, clearance gates, CR2W guards). |
| `docs/VOICE_TTS_LEARNINGS.md` | Offline Qwen3-TTS VoiceDesign and FFmpeg Wwise voice mastering learnings. |
| `tools/cp_lock.ps1` | OS-kernel (`FileShare.None` + Win32 Job Object) FIFO resource lock broker, Option 1 direct-launch autodetect + 30s cooldown, pre-acquire reconciler, and lease runner sharing `%LOCALAPPDATA%\cp_broker`. |
| `tools/deploy_to_gamedir.ps1` | Guarded, content-hashed mod deployment helper for `<GameDir>` with broker `HUMAN_PAUSE`/cooldown guards, stale-archive cleanup, and CET state preservation. |
| `tools/init_vanilla_cache.ps1` | Populates and verifies the immutable `%LOCALAPPDATA%\cp_broker\vanilla_251_cache` for offline REDscript compilation. |
| `tools/test_cp_lock.ps1` | Self-contained, sandboxed offline test suite for `cp_lock.ps1`, `deploy_to_gamedir.ps1`, and `init_vanilla_cache.ps1`. |
| `rules/AGENTS.md` | Global task routing rules for domain skills and `/pi` Swarm pipeline. |
| `agents/*.md` | Swarm stage agent role specs (`ingest`, `plan`, `red-team`, `author`, `verify`). |
| `skills/cp2077-blender-char/` | End-to-end Blender MCP + WolvenKit CP2077 character, hair, outfit, UV baking, and exoskeleton authoring skill. |
| `skills/cp2077-blender-car/` | End-to-end Blender (`bpy`/MCP) + WolvenKit CP2077 custom vehicle visual mod authoring skill. |
| `skills/pi/` | Master orchestrator skill for the 5-stage Swarm coding pipeline (`ingest -> plan [-> red-team] -> author <-> verify`). |
| `skills/audio-engineering/` | Diagnostic-first audio restoration, mixing, mastering, and DJ mix skill (`SKILL.md` + `references/audio-playbooks.md`). |
| `skills/git-identity-scrub/` | Non-squashing Git author/committer identity and privacy leak audit/scrub skill. |
| `skills/macos-disk-sweep/` | Read-only macOS disk audit and guided cleanup skill. |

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
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\test_cp_lock.ps1
```

## Documentation

- [AGENTS.md](AGENTS.md)
- [docs/REDENGINE_251_QUIRKS.md](docs/REDENGINE_251_QUIRKS.md)
- [docs/TIMESHARE_ARCHITECTURE.md](docs/TIMESHARE_ARCHITECTURE.md)
- [docs/BLENDER_CHAR_STEERING.md](docs/BLENDER_CHAR_STEERING.md)
- [docs/CAR_VISUAL_MOD_DESIGN.md](docs/CAR_VISUAL_MOD_DESIGN.md)
- [docs/VOICE_TTS_LEARNINGS.md](docs/VOICE_TTS_LEARNINGS.md)
