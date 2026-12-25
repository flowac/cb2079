# Multi-Agent Host Timeshare Architecture (`cp_broker`)

Portable v2 specification for safely running multiple AI coding agents and human sessions on a single Windows workstation hosting **Cyberpunk 2077 (Patch 2.51)**, **Blender MCP**, **WolvenKit**, and local GPU/TTS workloads across multiple mod repositories (`cb2076`, `cb2078`, `cb2079`, and future projects).

---

## 1. Resource Contention Tiers

| Tier | Resources | Sharing Policy |
| --- | --- | --- |
| **Tier A (Fully Parallel)** | Independent `git worktree` directories, offline REDscript `scc_lib.dll` compiles against `%LOCALAPPDATA%\cp_broker\vanilla_251_cache\`, CPU-only archive/JSON builders, static linters | Parallel across distinct worktrees (`workspace:<hash>` serializes only same-worktree mutations). |
| **Tier B (Serialized, Headless)** | `gpu_exclusive` (VRAM-heavy local inference / TTS / GPU renders), `wolvenkit_export`, `git_backup_mirror` | Strictly 1 active holder per resource via OS-kernel lock + FIFO queue. |
| **Tier C (Exclusive Interactive / Singleton)** | `desktop_ui` (foreground window / `SendInput` / screen capture), `blender_mcp` (localhost socket + viewport), `game_runtime` (`<GameDir>`, `<SavedGames>`, Steam 1091500, `Cyberpunk2077.exe`) | Strictly 1 active holder; protected by `HUMAN_PAUSE`, unmanaged-process detection, and pre-acquire reconciler. |

---

## 2. Global `%LOCALAPPDATA%\cp_broker\` Layout

```text
%LOCALAPPDATA%\cp_broker\
  HUMAN_PAUSE                           # P0 human-priority sentinel file (exit 20)
  locks\<resource>.lock                 # OS-kernel FileMode.OpenOrCreate + FileShare.None
  queue\<resource>\
    <utcTicks20>_<pid>_<creationTicks>_<guid8>.ticket
  holders\<resource>.json               # {profile, worktree, pid, creation_ticks, started_utc, cmd_summary}
  state\managed_game.json               # {pid, start_time_utc_ticks, start_time_utc, exe_path, run_id}
  saves\active_save_journal.json        # schemaVersion: 1 global crash-recovery journal
  saves\backups\<runId>.zip             # pre-run volatile save backup zip
  vanilla_251_cache\
    scc_lib.dll                         # immutable Patch 2.51 compiler DLL (read-only)
    final.redscripts.bk                 # immutable vanilla script bundle (read-only)
    version.json                        # pinned SHA-256 hashes + source_name metadata
```

Resource names containing colons (e.g. `workspace:<sha256_16>`) are sanitized to `workspace_<sha256_16>` on disk.

---

## 3. Canonical Global Lock Order (1..7) & Profiles

All multi-lock acquisitions MUST follow strict ascending global index order **hierarchically**: a caller only enqueues a ticket for resource `k` **after** holding `FileShare.None` locks on every required resource `< k`. This guarantees deadlock freedom without global coordinator processes.

| Index | Resource Key | Purpose |
| --- | --- | --- |
| `1` | `git_backup_mirror` | Serializes backup/mirror Git operations. |
| `2` | `workspace:<sha256_16>` | Serializes builds/edits within a single worktree path. |
| `3` | `desktop_ui` | Exclusive desktop focus, cursor/keyboard input, and screen capture. |
| `4` | `blender_mcp` | Exclusive Blender GUI / MCP socket ownership. |
| `5` | `game_runtime` | Exclusive `<GameDir>`, `<SavedGames>`, and `Cyberpunk2077.exe` execution. |
| `6` | `gpu_exclusive` | Exclusive GPU VRAM budget (`nvidia-smi` gated). |
| `7` | `wolvenkit_export` | Exclusive WolvenKit export/import workspace lock. |

### Built-In Lock Profiles (`-LockProfile`)

| Profile | Acquired Locks | Default `-MinVramMiB` |
| --- | --- | --- |
| `offline_verify` | `[2]` | `0` |
| `archive_build` | `[2]` | `0` |
| `blender_headless_cpu` | `[2]` | `0` |
| `wkit_export_import` | `[2, 7]` | `0` |
| `tts_gpu_gen` | `[2, 6]` | `4000` |
| `blender_mcp_session` | `[2, 3, 4, 6]` | `1500` |
| `gitl_live_test` | `[2, 3, 5, 6]` | `4500` |
| `git_backup` | `[1, 2]` | `0` |

---

## 4. OS-Kernel Locking, PID-Reuse Safety & Job Objects

1. **Zero-Stale-Lock Kernel Guarantee**: Locks are held via `[IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None')`. If a holder crashes or is terminated with `TerminateProcess`, the Windows kernel automatically closes the file handle and releases the lock.
2. **PID-Reuse-Safe Ticket Pruning**: Each queue ticket embeds the waiter's `(pid, creation_ticks)` from Win32 `GetProcessTimes`. Before assuming an earlier ticket is dead, waiters call `OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION = 0x1000, false, pid)`:
   - `ERROR_ACCESS_DENIED (5)` means the process is **alive** (never pruned).
   - `ERROR_INVALID_PARAMETER (87)` means the process is dead (pruned).
   - A valid handle with `GetExitCodeProcess != 259 (STILL_ACTIVE)` or mismatched `CreationTime` ticks is dead/reused (pruned).
3. **Win32 Job Object (`KILL_ON_JOB_CLOSE`)**: `cp_lock.ps1 run` launches payloads via `CreateProcessW(..., CREATE_SUSPENDED)` with `STARTF_USESTDHANDLES` (preserving redirected stdout/stderr pipes) and MSVCRT-quoted `StringBuilder` command lines, assigns the process to an unnamed Job Object with `JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE`, and resumes it. If `-MaxRunSeconds` expires or `cp_lock.ps1` exits, the entire child/grandchild process tree is terminated deterministically before locks are released.
4. **Self-Deadlock Guard (`CP_LOCK_HELD_RESOURCES`)**: `run` exports its held resource keys to child processes. Nested `cp_lock.ps1 run` invocations skip already-held resources and exit `2` if they attempt to acquire any lock outside the parent lease.

---

## 5. Pre-Acquire Reconciler & Safety Gates

Executed after acquiring the required locks and before running/holding the workload:

1. **`HUMAN_PAUSE` (Exit `20`)**: Checked before and during queue wait and before payload launch.
2. **Managed vs Unmanaged Game Safety (`game_runtime`, Exit `21`)**:
   - Any running `Cyberpunk2077` process NOT matching `%LOCALAPPDATA%\cp_broker\state\managed_game.json` `(pid, start_time_utc_ticks)` is treated as human-owned -> exit `21` without touching it.
   - A matched orphaned managed process is terminated strictly by `(pid, start_time_utc_ticks)` (along with `REDEngineErrorReporter`/`CrashReporter` when targeting `Cyberpunk2077`), awaited, and cleared from `managed_game.json`.
3. **Fail-Closed Global Save-Journal Replay (`game_runtime`, 0 running game procs, Exit `23` on validation failure)**:
   - Validates `schemaVersion == 1`, exact normalized `savedGamesDir` match, and `stagedSlotDir` direct-child `^ManualSave-9\d\d$` match.
   - Extracts `backupZipPath` into a unique temp directory and validates zip-slip safety + non-empty entries **before** deleting any file in `<SavedGames>`.
   - Cleans stale `gitl_{cmd,result,screenshot_req,screenshot_ack}.json` in `-CetHarnessDir` while preserving `db.sqlite3`, `live_debug.txt`, `config.json`, and `*.log`.
4. **Steam Conflict / Update Dialog Check (`game_runtime`, Exit `23`)**: `EnumWindows` scans visible top-level windows for Steam Cloud Sync Conflict or Steam Update dialogs (relevant whenever `Steam\userdata\<id>\1091500\remotecache.vdf` is present).
5. **Patch 2.51 Version Check (`game_runtime`, Exit `23`)**: Compares `<GameDir>\bin\x64\Cyberpunk2077.exe` SHA-256 against `vanilla_251_cache\version.json`.
6. **Desktop Probe (`desktop_ui`, Exit `23`)**: `SetProcessDPIAware()`, `OpenInputDesktop` + `CloseDesktop`, `GetForegroundWindow()`, and an 8x8 pixel `CopyFromScreen` non-black probe (any R/G/B >= 10).
7. **VRAM Probe (`gpu_exclusive`, Exit `23`)**: Queries `nvidia-smi --query-gpu=memory.free --format=csv,noheader,nounits` and verifies free VRAM >= `-MinVramMiB`.

---

## 6. Immutable Patch 2.51 Vanilla Cache (`tools/init_vanilla_cache.ps1`)

- Offline verification compiles REDscript against `%LOCALAPPDATA%\cp_broker\vanilla_251_cache\` (`scc_lib.dll`, `final.redscripts.bk`, `version.json`).
- Because REDscript 1.0.5 writes compiled output to `final.redscripts.modded` + `final.redscripts.ts` (and may not create `final.redscripts.bk`), `init_vanilla_cache.ps1` prefers `r6\cache\final.redscripts.bk` when present and otherwise accepts `r6\cache\final.redscripts` **only** when its SHA-256 matches the pinned vanilla 2.51 hash (never copying `.modded` or `.ts`).
- Cached binaries are stored read-only and recorded with `source_name` and SHA-256 digests in `version.json`. Re-initialization clears read-only attributes cleanly before atomic replacement.

---

## 7. Guarded Game-Directory Deployment (`tools/deploy_to_gamedir.ps1`)

- Validates `-ModFolderName`, `-CetModName`, and `-ArchivePrefix` strictly against `^[A-Za-z0-9_]+$` and verifies all mirror destinations lie strictly under `<GameDir>\r6\scripts\`, `<GameDir>\r6\tweaks\`, or `<GameDir>\bin\x64\plugins\cyber_engine_tweaks\mods\`.
- Refuses to run while the target game process is running.
- Computes a deterministic `content_sha256` across the mod payload and skips all I/O when `<GameDir>\.cp_deployed_marker.json` already matches (unless `-Force`).
- Uses `robocopy /MIR` on mod script/tweak subfolders, SHA-256-diffed atomic `[IO.File]::Replace` on allowlisted archives + `.xl` files, cleans only stale `<ArchivePrefix>*.archive` files, and copies only `init.lua` and `scenarios.lua` into the CET mod folder while preserving `db.sqlite3`, `live_debug.txt`, `config.json`, and `*.log`.
