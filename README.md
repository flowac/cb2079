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
| `docs/VOICE_TTS_LEARNINGS.md` | Offline Qwen3-TTS VoiceDesign and FFmpeg Wwise voice mastering learnings. |
| `rules/AGENTS.md` | Global task routing rules for domain skills and `/pi` Swarm pipeline. |
| `agents/*.md` | Swarm stage agent role specs (`ingest`, `plan`, `red-team`, `author`, `verify`). |
| `skills/cp2077-blender-char/` | End-to-end Blender MCP + WolvenKit CP2077 character, hair, outfit, UV baking, and exoskeleton authoring skill. |
| `skills/pi/` | Master orchestrator skill for the 5-stage Swarm coding pipeline (`ingest -> plan [-> red-team] -> author <-> verify`). |
| `skills/audio-engineering/` | Diagnostic-first audio restoration, mixing, mastering, and DJ mix skill (`SKILL.md` + `references/audio-playbooks.md`). |
| `skills/git-identity-scrub/` | Non-squashing Git author/committer identity and privacy leak audit/scrub skill. |
| `skills/macos-disk-sweep/` | Read-only macOS disk audit and guided cleanup skill. |

## Documentation

- [AGENTS.md](AGENTS.md)
- [docs/REDENGINE_251_QUIRKS.md](docs/REDENGINE_251_QUIRKS.md)
- [docs/TIMESHARE_ARCHITECTURE.md](docs/TIMESHARE_ARCHITECTURE.md)
- [docs/BLENDER_CHAR_STEERING.md](docs/BLENDER_CHAR_STEERING.md)
- [docs/VOICE_TTS_LEARNINGS.md](docs/VOICE_TTS_LEARNINGS.md)
