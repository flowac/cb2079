# Cyberpunk 2079 (Patch 2.51) — Numeric-First Fitment & Verification Test Matrix

This document defines the 4-tier verification pyramid for *Cyberpunk 2079* vehicle fitment, archives, and live GITL validation. Tiers 1–3 catch geometric, clearance, CR2W, and transform defects **numerically with zero screenshots and zero vision-token cost**; Tier 4 live in-game screenshots are reserved strictly for shader, lighting, PBR material, and human visual sign-off.

---

## 1. 4-Tier Verification Pyramid

| Tier | Scope | Images / Vision Tokens | Typical Runtime | When to Run |
| :--- | :--- | :---: | :---: | :--- |
| **Tier 1 — Headless Numeric BVH Audit** | All 98 chassis + 4 beaters + 8 hero wraps/cords + 42 aero overlays: `< 58k` verts, `<= 230` comps (incl. 6w/8w truck budget ordering and `judy_van` in-place `vehicle_slots` `brake_*` injection + `cb2079_spinner_6_std_*` at `228/230` comps), splitter ground `>= 18 mm`, 5x3 steer `{-35,-20,0,+20,+35}` x bump/droop `>= 6 mm` (`stock`/`thin`/`thick`/`sm`), Z-fighting (`< 0.5 mm` & `\|dot\| > 0.98`), hover `p10 <= 15 mm` + non-glass mount, 5 deg opening-panel hinge-arc swing (`json_rig/*.rig.json`), **Exhaustive `(ws x sw x rs)` Combo Gates W1–W4** (W1 custom rim/spinner vs stock tire bead/sidewall + 0 spinner BVH overlap incl. `INJECTED_BRAKE_DELTAS` on `judy_van` & `quadra_type66`; W2 stock rim & donor-cloned `wheel_{sm,lg}` vs `tsw_{thin,thick,knob}_{std,sm,lg}` asserting `COMBO_TIRE_INSIDE_RIM`, `COMBO_BEAD_GAP`, `COMBO_AXIAL_GAP`, `WHEEL_SIZE_MONOTONIC`; W3 donor-cloned 3D mesh-bottom `zPreview` parity `<= 5 mm` across all 98 chassis + 4 beaters; W4 `brakeDeltas <= 0.25 m`, 0 spinner-caliper overlap, body-arch non-regression), **WS1 Stock Wheel & Flat-Tire Gates** (`FLAT_TIRE_CATALOG_LEAK` 0 `tire_flat*` in `Edgerunners2079StockWheelCatalog.reds`, `STOCK_WHEEL_DEFAULT_MISSING` across 98/98 chassis, `DANGLING_PARENT_TRANSFORM` in CR2W verifier), real CR2W spinner SE(3) parity `<= 0.5 mm` (incl. fail-closed `judy_van` round-trip gate in `cmd_allcars_verify`), and **6-seed `--self-test-negative`** (`SPLITTER_GROUND`, `HOVER_MOUNT`, `RIM_STOCK_TIRE_CLIP`, `BRAKE_DELTA_SANITY`, `COMBO_TIRE_INSIDE_RIM`, `FLAT_TIRE_CATALOG_LEAK`) | **0** | `~1–8s` (8-shard / SHA-256 cached) | **Every edit** to any Blender script, solver, or fitment JSON |
| **Tier 2 — Diff-Only Contact Sheets** | Headless Blender Workbench contact sheets (`assets/car_mods/samples/audit_sheet_*.png`, incl. 8-tile wheel close-up `audit_sheet_wheel_fitment.png` with `kaukaz_bratsk` Small + Large+Skinny and `kaukaz_zeya` Large+Skinny, `< 2 MB` each) rendered **only** for cars/assets whose SHA-256 stamp changed **and** passed Tier 1 100% | **0** on unchanged cars; changed tiles only | `~0s` cached / `~3–10s` changed | After Tier 1 passes on changed geometry |
| **Tier 3 — Warm In-Game Numeric Transform Dump** | Live Patch 2.51 CET 1.39 warm session (`probe_fitment_transform_dump`, 8 representative chassis in 1 warm boot, 2s physics settle -> wheel hubs, resting ride height, attached-part transforms, plus stock `wheels`/`tires` `enabled==true` & `flatTires` `enabled==false` assertions) compared via `tools/compare_fitment_truth.py` (`<= 2.0 mm` / `<= 0.5 deg`) -> writes `assets/car_mods/fitment_truth.json` | **0** | `~25–45s` warm batch | Whenever `.app`/`.ent` slots, wheel offsets, suspension tweaks, or fitment datums change |
| **Tier 4 — Live In-Game Screenshots (Shader / Human Sign-Off)** | Cold `-LaunchGame -ExitAfterRun` visual showcase (`probe_maimai_default_wheels`, `probe_dual_axle_full_unlink`, `probe_wheel_combo_garbage_truck`, `probe_wheel_fitment_closeup` at `>= 40%` HUD-free wheel framing via pure in-RAM `helpers.setHudHidden(true/false)` + pure in-RAM CET traffic/crowd suppression with zero `UserSettings.json` writes, `probe_visual_fitment_audit`, `car_mods_visual_showcase`, `neon_underglow_and_nos_purge`); `>= 4` shots auto-stitch into labeled `< 2 MB` `contact_sheet_*.png` keeping raw PNGs intact | Author self-check, then `@verify` at the gate: `contact_sheet_*.png` first, zooming into raw PNGs only for suspect tiles | `~2–4 min` cold boot | **Strictly** for shader/PBR material checks, lighting/CrystalCoat QA, and final release sign-off |

---

## 2. Canonical Commands

### Offline REDscript, Archive & Parallel Blender Gates

```powershell
# 1. Parallel Blender build + 8-shard solve + 8-shard Tier 1 numeric audit (0 images)
& .\tools\cp_lock.ps1 run -LockProfile blender_headless_cpu -Worktree "." -AcquireTimeoutSeconds 600 -MaxRunSeconds 900 `
  -Command @((Get-ChildItem 'C:\Program Files\Blender Foundation\Blender *\*\python\bin\python.exe' | Sort-Object FullName -Descending | Select-Object -First 1).FullName, 'tools\run_blender_parallel.py', '--tier1-only')
# (Never hardcode a Blender version path; resolve the newest bundled python.exe, matching run_blender_parallel.py's blender.exe glob.)

# 2. Tier 1 Negative Self-Test (must exit 2 naming all 6 gates: SPLITTER_GROUND, HOVER_MOUNT, RIM_STOCK_TIRE_CLIP, BRAKE_DELTA_SANITY, COMBO_TIRE_INSIDE_RIM & FLAT_TIRE_CATALOG_LEAK)
& .\tools\cp_lock.ps1 run -LockProfile blender_headless_cpu -Worktree "." -AcquireTimeoutSeconds 600 -MaxRunSeconds 300 `
  -Command @((Get-ChildItem 'C:\Program Files\Blender Foundation\Blender *\blender.exe' | Sort-Object FullName -Descending | Select-Object -First 1).FullName, '--background', '--python-exit-code', '1', '--python', 'assets\car_mods\blender_scripts\audit_allcars_fitment.py', '--', '--self-test-negative')

# Stock-Rim-Lip/Bead Scaling Rule (Gates W1-W4):
#   Measure actual 3D donor wheel/tire/caliper GLBs in wheel_* slot space (excluding *shadow* meshes);
#   solve unified per-axle rimScaleYZ = R_target_lip / 0.2995 (shared by rims 1..8, spinners, and tsw_{thin,thick,knob}),
#   per-corner axial (rimScaleX, rimPosXBits) against X_REF_OUT=-0.2760 / W_RIM_REF=0.3000,
#   and r_tire_bottom = hub_z - min(v_base.z) for exact 3D mesh-bottom zPreview & axle-stand lift parity.

# 3. 5-Call Directory-Batched Archive Builds + Python CR2W Round-Trip Parity (pass -MaxRunSeconds 2400 for 100+ file CarMods)
& .\tools\cp_lock.ps1 run -LockProfile wkit_export_import -Worktree "." -AcquireTimeoutSeconds 600 -MaxRunSeconds 2400 `
  -Command @('powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', '.\tools\build_car_mods_archive.ps1')
& .\tools\cp_lock.ps1 run -LockProfile wkit_export_import -Worktree "." -AcquireTimeoutSeconds 600 -MaxRunSeconds 1200 `
  -Command @('powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', '.\tools\build_allcars_patch_archive.ps1')

# 4. REDscript, Audioware Manifest, Harness & Shared Deployer Offline Guardrails
#    - verify_2079.ps1 runs: Check 0 (7-bit ASCII/PS 5.1/privacy/0.4 hardened r6/audioware/Edgerunners2079/audios.yml manifest parser),
#      Check 1 (isolated scc_lib.dll compile staging %LOCALAPPDATA%\cp_broker\vanilla_251_cache\dep_scripts\{Codeware,Audioware} -> 0 errors / 0 warnings),
#      Check 2 (TweakXL/174 ownables/fact registry/CR2W audit), and Check 3 (incl. 3s.10 visualScale dup ban, 3t callable seeding, 3u M3 custom horns).
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\verify_2079.ps1 -RunNegativeCompileTest
#    - run_live_tests.ps1 -SelfTest runs 14 checks incl. ST14 (Assert-Cb2079AudioPluginPreFlight Codeware/Audioware SHA-256 gate).
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\run_live_tests.ps1 -SelfTest
#    - test_cp_lock.ps1 runs 22 broker/deployer checks incl. r6/audioware mirror, -Uninstall cleanup, and cb2076/cb2078 no-op isolation.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ..\cp-devkit\tools\test_cp_lock.ps1
#    - Non-regression deploy dry-runs across cb2079 (r6/audioware mirrored) and sibling cb2076/cb2078 (zero r6/audioware side-effects):
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\deploy_to_gamedir.ps1 -GameDir "<GameDir>" -SavedGamesDir "<SavedGames>" -DryRun
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ..\cb2076\tools\deploy_to_gamedir.ps1 -GameDir "<GameDir>" -SavedGamesDir "<SavedGames>" -DryRun
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ..\cb2078\tools\deploy_to_gamedir.ps1 -GameDir "<GameDir>" -SavedGamesDir "<SavedGames>" -DryRun
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\run_targeted_tests.ps1 -DryRun -Files assets/car_mods/blender_scripts/audit_allcars_fitment.py,tools/build_car_mods_archive.ps1

# 5. Synthesized Custom Horn Audio QA & Live Atomic Audio Probes (A1 / M3 C1 / M3 C2)
#    Rebuild & QA-validate r6/audioware/Edgerunners2079/sfx/horn_{dixie,clown,airhorn}.ogg (48 kHz mono, 0 clip, seamless airhorn loop):
#    ..\2076-voices\.venv\Scripts\python.exe tools\build_horn_sfx.py
#    Atomic live audio probes (via -WarmServe/-WarmSend for inner loop, or single cold -LaunchGame -ExitAfterRun -SaveFixture S1_Act1_PreAfterlife for sign-off):
#      -Scenarios "probe_audioware_codeware_boot,probe_horn_defaults_and_intercept,probe_ecu_horn_selector_preview"
```

### Inner-Loop 1-Car Audit Daemon (~0.5 s warm vs ~4-6 s cold Blender)

Use during author<->verify iterations on a single chassis/part; always finish with the full 8-shard Tier 1 run above before PASS.

```powershell
# Start ONE background daemon inside a blender_headless_cpu lease (WaitMsBeforeAsync 500; auto-exits after --idle-ttl seconds idle)
& .\tools\cp_lock.ps1 run -LockProfile blender_headless_cpu -Worktree "." -AcquireTimeoutSeconds 600 -MaxRunSeconds 1800 `
  -Command @('blender.exe', '--background', '--python', 'tools\blender_fitment_daemon.py', '--', '--serve', '--idle-ttl', '300')

# Then from any shell (Blender's bundled python.exe):
python.exe tools\blender_fitment_daemon.py --send ping
python.exe tools\blender_fitment_daemon.py --send audit --stems v_standard2_archer_hella__basic_01
python.exe tools\blender_fitment_daemon.py --send solve --stems v_standard2_archer_hella__basic_01
python.exe tools\blender_fitment_daemon.py --send diagnose --stems v_sport2_quadra_type66_nomad__basic_01
python.exe tools\blender_fitment_daemon.py --send shutdown

# Standalone read-only per-chassis diagnostic (0 file writes, prints donor metrics + solved scales + Gates W1-W4):
& .\tools\cp_lock.ps1 run -LockProfile blender_headless_cpu -Worktree "." -AcquireTimeoutSeconds 600 -MaxRunSeconds 300 `
  -Command @((Get-ChildItem 'C:\Program Files\Blender Foundation\Blender *\blender.exe' | Sort-Object FullName -Descending | Select-Object -First 1).FullName, '--background', '--python-exit-code', '1', '--python', 'assets\car_mods\blender_scripts\solve_allcars_fitment.py', '--', '--diagnose', 'v_sport2_quadra_type66_nomad__basic_01')
```

### Tier 3 Warm In-Game Transform Dump & Truth Calibration

```powershell
# Deploy shipping payload (WITHOUT -IncludeCetDevHarness; -WarmServe exclusively stages Edgerunners2079Dev)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\deploy_to_gamedir.ps1 -GameDir "<GameDir>" -SavedGamesDir "<SavedGames>"

# Boot ONE warm session under gitl_live_test, then dispatch probes with zero screenshots:
#   -WarmSend -Scenarios probe_fitment_xform_api_check -AllowDestructive
#   -WarmSend -Scenarios probe_fitment_transform_dump -AllowDestructive
#   -StopWarm

# Compare live dump against rig/fitment DB (<= 2.0 mm / <= 0.5 deg) & update fitment_truth.json:
python.exe tools\compare_fitment_truth.py --self-test
python.exe tools\compare_fitment_truth.py --dump tools\test_results\<runId>\fitment_dump.json --out assets\car_mods\fitment_truth.json
```

---

## 3. Related References

- [LIVE_TEST_HARNESS.md](./LIVE_TEST_HARNESS.md) — Dev-only CET 1.39 File-RPC v2 architecture, `-WarmServe`/`-WarmSend`, audio probes, and save-journal safety.
- [CAR_VISUAL_MOD_DESIGN.md](./CAR_VISUAL_MOD_DESIGN.md) — Vehicle coordinate system, CrystalCoat materials, and Patch 2.51 CR2W crash guards.
- [REDENGINE_251_QUIRKS.md](../../cp-devkit/docs/REDENGINE_251_QUIRKS.md) — Shared Patch 2.51 REDscript, opt-in Codeware `1.23.1` + Audioware `1.12.3` (§7.7), and CET Lua boundary (§8.2) quirks.
- [VEHICLE_251_QUIRKS.md](../../cp-devkit/docs/VEHICLE_251_QUIRKS.md) — Verified Patch 2.51 vehicle drivetrain, `visualScale`, `OnGameDetach()`, 256-component budget, and CET transform APIs.
- [TIMESHARE_ARCHITECTURE.md](../../cp-devkit/docs/TIMESHARE_ARCHITECTURE.md) — Multi-agent host broker (`%LOCALAPPDATA%\cp_broker`), `dep_scripts\` cache, and `r6\audioware\` deployer mirror.
