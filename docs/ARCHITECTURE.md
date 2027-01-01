# Cyberpunk 2079 - Architecture & Contract Registry (Patch 2.51)

Runtime stack (pinned): `RED4ext 1.32.0+`, `REDscript 1.0.5+`, `TweakXL 1.13.0+`, `ArchiveXL 1.29.0+`, `Codeware 1.23.1` (tag `v1.23.1`) and `Audioware 1.12.3` (tag `v1.12.3`, the Patch 2.51 build that compiles on REDscript `1.0.5`; Audioware's `.reds` import `Codeware.Localization.*` so Codeware is required for both runtime and offline compile). Zero REDmod runtime and zero `-modded` flag. Codeware installs to `red4ext/plugins/Codeware/` (`Codeware.dll` plus `Scripts/*.reds` loaded by RED4ext — not `r6/scripts/Codeware`); Audioware installs to `red4ext/plugins/audioware/audioware.dll` plus `r6/scripts/Audioware/`. Custom horn audio manifests/assets live in `r6/audioware/Edgerunners2079/` (`audios.yml` plus `.ogg` files, mirrored by `deploy_to_gamedir.ps1` only when the source folder exists) and play through vanilla `AudioSystem` / `AudioSystemExt` without overriding any `.bnk`, leaving `Edgerunners2076_Audio.archive` and `Edgerunners2078_Audio.archive` untouched. CET `1.39` is dev-only. Local reference clones and release zips live under gitignored `tools/refs/` (Codeware/Audioware hashes pinned in `tools/refs/releases/manifest.json` and enforced by SHA-256 pre-flight because the DLLs carry no Win32 `VERSIONINFO`). Host install uses `tools/install_audio_deps.ps1 -GameDir <GameDir>`: it seeds `dep_scripts` via `tools/sync_dep_scripts.ps1` and installs byte-identical redscript-1.0.5-normalized vendor `.reds` into `<GameDir>` (Codeware's shipped `GetInnerNode` covariant `script_ref` override is rejected by REDscript `1.0.5` in-game as well as offline; the two Audioware array-literal warnings are normalized on staged/installed copies only — reference zips/extracts stay pristine). Offline `verify_2079.ps1` Check 1 stages `%LOCALAPPDATA%\cp_broker\vanilla_251_cache\dep_scripts\{Codeware,Audioware}` (seed via `tools/sync_dep_scripts.ps1`, fail-closed if missing, 0 errors/0 warnings required) and Check 0.4 validates `r6/audioware/Edgerunners2079/` manifests (skips cleanly while folder absent).

## 1. Canonical Identifiers & File Layout

- **Mod Folder / Module**: `Edgerunners2079` (`r6/scripts/Edgerunners2079/`, `r6/tweaks/Edgerunners2079/`)
- **Fact Prefix**: `cb2079_*` (stored exclusively in `QuestsSystem`; zero `persistent let`)
- **UIInteractions Hub ID Range**: `207901..207999`
- **TweakXL Prefix**: `Vehicle.cb2079_*`, `Cb2079.*`

### 1.1 Module & File Routing Map

#### REDscript Modules (`r6/scripts/Edgerunners2079/`, 21 files)
- `Edgerunners2079Requests.reds` — **Global-namespace (no `module`)** `ScriptableSystemRequest` subclasses marshaling worker-thread hooks onto the main thread.
- `Edgerunners2079StateSystem.reds` — Authoritative `Cb2079Facts`, `Cb2079QuestExemptions`, fixed slot `0..16` persistence, dynamic player pool `17..127`, dynamic street pool, and Police DB read/write API.
- `Edgerunners2079ChassisMetrics.reds` — **Solver-emitted** (`solve_allcars_fitment.py`) 98-chassis BVH fitment metrics & 4-beater decal panel frames.
- `Edgerunners2079StockWheelCatalog.reds` — **Solver-emitted** (`solve_allcars_fitment.py`) vanilla 4/6-wheel rim, tire, and shadow component CName catalog.
- `Edgerunners2079DriftPhysicsSystem.reds` — Unified driving tick, Carbon Drift/Grip handling, hold-to-use NOS/purge/wheelie, chase-cam assist, cyberware slow-mo, barrier/car hop, and knobby asphalt feel.
- `Edgerunners2079GarageTuningSystem.reds` — Core garage tuning system, modular/visual application orchestrator, and shared tuning structs/callbacks. Also hosts the `Cb2079A1*` typed REDscript wrapper methods used by CET `probe_audioware_codeware_boot` so Lua avoids module-scoped Audioware statics and `CName`/`EntityID` value-arg marshaling (M3 horn production logic moves into `Edgerunners2079HornSystem.reds`).
- `Edgerunners2079GarageTuningSystem_SpinnersAndStreet.reds` — 60Hz free-spinning spinner flywheel controller (20m pause/wake) & street-car (`slot < 0`) tuning cache.
- `Edgerunners2079GarageTuningSystem_StanceAndShop.reds` — Camber, dual-axle ride-height/rake stance application, spinner style, and shop/ECU setters.
- `Edgerunners2079GarageTuningSystem_VehicleComp.reds` — `VehicleComponent` helpers for spinner lookup, underglow, NOS exhaust/purge lights, and festive glow lights.
- `Edgerunners2079EcuLaptopUI.reds` — Engine-Bay ECU tuning laptop modal (`PopupsManager` & null-UserData guards), aero/stance/wheel/decal tabs, and Tab 3 Rap Sheet.
- `Edgerunners2079HoodEcu.reds` — Open-hood/trunk ECU prompts, `[R]` reload intercept, hood alarm suppression, and `cb2079_ecu_laptop` prop toggle.
- `Edgerunners2079BrowserShopUI.reds` — Apartment Browser (`NETdir://2079garage.nc`) modular shop UI and Tab 4 `[NCPD DB]` violations view.
- `Edgerunners2079GarageUI.reds` — `UIInteractions` Pit-Stop / Garage `DialogChoiceHubs` (`207901..207905`) and garage command dispatcher.
- `Edgerunners2079HudHooks.reds` — Global-namespace HUD controller wraps (`BaseSubtitlesGameController` / HUD root capture & tracker hook).
- `Edgerunners2079HudSystem.reds` — Full-screen HUD telemetry overlays (drift/NOS bar, `[R]` ECU pill, pursuit HUD mounting).
- `Edgerunners2079PursuitSystem.reds` — NFS MW pursuit HUD state, infraction/cost/bounty ledger, Heat 2+ roadblocks, 3D spike strip puncture, and knobby immunity.
- `Edgerunners2079LossAndPursuitSystem.reds` — Non-lethal `cb2079_hp_clamp` guard, 5.0s BUSTED sequence, 5 precinct drops, loaner reclaim, and safe police queries.
- `Edgerunners2079BlacklistSystem.reds` — 10-rung Blacklist ladder (`#10 Rozar` -> `#1 Yorinobu`), race launch, checkpoints, and pink-slip trophy awards.
- `Edgerunners2079StreetRaceSystem.reds` — Intersection burnout trigger, same-direction traffic takeover vs NCPD cruiser fallback, Drag/Sprint finish, and `+1` wanted star.
- `Edgerunners2079AiDriftSystem.reds` — Approach C AI drift rival spawning, `cb2079_ai_rival` attitude isolation, and 40ms rear-axle drift impulse controller.
- `Edgerunners2079MeleeWorldSystem.reds` — Opt-in melee-only world runtime (`cb2079_melee_only`: ammo strip, ranged lockout, NPC melee conversion).

#### Dev-Only CET Harness (`tools/cet_dev_harness/`, 20 files)
- `init.lua`, `scenarios.lua` — CET 1.39 File-RPC v2 runner (`-WarmServe`/`-WarmSend`), input/screenshot helpers, 61-scenario catalog across 19 `scenarios/*.lua` submodules, and fail-closed completeness validator *(author probes as modular, independently runnable 1-behavior atomic scenarios; never re-run/re-capture passed sub-parts on retry)*.
- Core & gameplay suites: `scenarios/core_gameplay.lua` (systems/melee/drift/garage/loss/blacklist/browser), `scenarios/ecu_and_appearances.lua` (hood ECU, 16 appearances, AI drift), `scenarios/pursuit_and_cyberware.lua` (pursuit/spikes/DB/chase-cam/cyberware hop), `scenarios/street_and_sidewalls.lua` (burnout street race, wheel offset/sidewalls).
- Visual, aero & E2E suites: `scenarios/e2e_and_allcars_aero.lua` (full car overhaul & all-cars aero E2E), `scenarios/aero_and_hero_probes.lua` (double-wing & hero lore probes), `scenarios/visual_showcase_and_decals.lua` (showcase, underglow/purge, decals/wheel-size).
- Fitment, stance & wheel probes: `scenarios/fitment_probes.lua` (visual fitment, Tier 3 transform dump, spinner lineup, wheel close-up), `scenarios/nos_and_stance_probes.lua` (NOS/wheelie/camber/traffic rake), `scenarios/wheel_combo_probes.lua` (ENT size, ECU presets, wheelie sweep, garbage-truck combos, dual-axle unlink), `scenarios/ws1_wheel_probes.lua` (default stock-wheel & flat-tire regression probes), `scenarios/universal_wheel_size_probes.lua` *(active worktree WIP: runtime `visualScale`, universal wheel-size, and 50–60 mph wheelie drop atomic probes)*.
- Real-gameplay (`rg_*`) regression suites: `scenarios/rg_ecu_and_driving.lua` (ECU guards, traffic drive/spinner 20m, real-key NOS/wheelie), `scenarios/rg_race_pursuit_cyberware.lua` (burnout race, pursuit/spikes/knobby, cyberware/co-install).
- Persistence & iconic-callable suites: `scenarios/persistence_probes.lua` (B2 dynamic slot 64 tune staging and post-reload attached-runtime reapply verification), `scenarios/iconic_callable_probes.lua` (B1 Judy and Ozob callable verification), `scenarios/iconic_panam_probes.lua` (B1 Panam callable verification, A2 Panam Warhorse mounted-turret aim/fire probe, and `probe_panam_turret_melee_only` melee-only turret disarm check), and `scenarios/story_exempt_probes.lua` (six story-owned exempt-split records, real car ECU/dynamic slots/tune tracking, and special/non-player negative controls).

#### Fitment Pipeline, Blender Builders & Tooling (`assets/car_mods/blender_scripts/`, `tools/`)
- **Core fitment pipeline**: `_car_mod_common.py` (shared bpy/BVH/export helpers), `solve_allcars_fitment.py` (98-chassis solver + `.reds` emitters + `--diagnose`), `audit_allcars_fitment.py` (Tier 1 BVH gates, `--self-test-negative`, triage & Tier 2 sheets), `tools/run_blender_parallel.py` (8-shard parallel build/solve/audit), `tools/blender_fitment_daemon.py` (warm 1-car IPC daemon), `tools/compare_fitment_truth.py` (Tier 3 live transform comparator).
- **Part & kit builders (`assets/car_mods/blender_scripts/`)**: `build_wheels_pack.py`, `build_spinner_wheels.py`, `build_tire_sidewalls_pack.py`, `build_aero_pack.py`, `build_aero_styling_pack.py`, `build_guardrail_plow_pack.py`, `build_decals_pack.py`, `build_ecu_laptop.py`, `build_spike_strip.py`, `build_hero_shrinkwrap_cords.py`, `weld_pbr_helper.py`, and beater kit builders (`build_{maimai,galena,hella,hozuki}_kits.py`).
- **Archive & CR2W builders (`tools/`)**: `_assemble_donors_manifest.py`, `_cr2w_fast_emit.py`, `extract_allcars_donors.ps1`, `export_hero_bodies.ps1`, `build_car_mods_archive.ps1`, `build_allcars_patch_archive.ps1`, `build_loc_archive.ps1`.
- **Verifiers, runners & `cp-devkit` shims (`tools/`)**: `verify_2079.ps1` (Checks 0–3), `run_live_tests.ps1` (GITL runner), `run_targeted_tests.ps1` (changed-file router), `toggle_melee_only.ps1` (optional zero-ammo YAML toggle), plus thin shims `cp_lock.ps1`, `deploy_to_gamedir.ps1`, and `init_vanilla_cache.ps1`.

## 2. Explicit Slot Registry (Fixed `0..16`, Dynamic `17..127`)

| Slot | Role | Vanilla Base Record | Tier / Trophy TweakXL Record(s) | Permanent Loss Rule |
| :--- | :--- | :--- | :--- | :--- |
| `0` | Anti-Softlock Loaner | `Vehicle.v_standard2_makigai_maimai_player` | `Vehicle.cb2079_loaner_maimai` | Reclaimable at 0 eddies whenever 0 active slots owned |
| `1` | Core Beater #1 (MaiMai P126) | `Vehicle.v_standard2_makigai_maimai_player` | `Vehicle.cb2079_maimai_t0` .. `t3` | Lost on total/submerge/bust; fresh Stock `t0` re-buyable |
| `2` | Core Beater #2 (Galena G240) | `Vehicle.v_standard2_thorton_galena_player` | `Vehicle.cb2079_galena_t0` .. `t3` | Lost on total/submerge/bust; fresh Stock `t0` re-buyable |
| `3` | Core Beater #3 (Archer Hella EC-D) | `Vehicle.v_standard2_archer_hella_player` | `Vehicle.cb2079_hella_t0` .. `t3` | Lost on total/submerge/bust; fresh Stock `t0` re-buyable |
| `4` | Core Beater #4 (Mizutani Hozuki) | `Vehicle.v_standard2_mizutani_hozuki_player` | `Vehicle.cb2079_hozuki_t0` .. `t3` | Lost on total/submerge/bust; fresh Stock `t0` re-buyable |
| `5` | Blacklist #10 Trophy (Rozar) | `Vehicle.v_sport2_quadra_type66_player` | `Vehicle.cb2079_trophy_10_rozar` | One-of-one permanent loss forever |
| `6` | Blacklist #9 Trophy (David Martinez) | `Vehicle.v_sport2_mizutani_shion_player` | `Vehicle.cb2079_trophy_09_david` | One-of-one permanent loss forever |
| `7` | Blacklist #8 Trophy (Ozob Bozo) | `Vehicle.v_sport2_villefort_alvarado_player` | `Vehicle.cb2079_trophy_08_ozob` | One-of-one permanent loss forever |
| `8` | Blacklist #7 Trophy (Rebecca) | `Vehicle.v_sport2_quadra_type66_nomad_ncu_player` | `Vehicle.cb2079_trophy_07_rebecca` | One-of-one permanent loss forever |
| `9` | Blacklist #6 Trophy (Lucy) | `Vehicle.v_sport2_yaiba_semimaru_player` | `Vehicle.cb2079_trophy_06_lucy` | One-of-one permanent loss forever |
| `10` | Blacklist #5 Trophy (Kiwi) | `Vehicle.v_sport2_mizutani_shion_base_player` | `Vehicle.cb2079_trophy_05_kiwi` | One-of-one permanent loss forever |
| `11` | Blacklist #4 Trophy (Falco) | `Vehicle.v_sport2_quadra_type66_gt_player` | `Vehicle.cb2079_trophy_04_falco` | One-of-one permanent loss forever |
| `12` | Blacklist #3 Trophy (Meredith Stout) | `Vehicle.v_sport1_quadra_sport_r7_player` | `Vehicle.cb2079_trophy_03_meredith` | One-of-one permanent loss forever |
| `13` | Blacklist #2 Trophy (Hanako Arasaka) | `Vehicle.v_sport1_rayfield_caliburn_player` | `Vehicle.cb2079_trophy_02_hanako` | One-of-one permanent loss forever |
| `14` | Blacklist #1 Trophy (Yorinobu Arasaka) | `Vehicle.v_sport1_herrera_outlaw_player` | `Vehicle.cb2079_trophy_01_yorinobu` | One-of-one permanent loss forever |
| `15` | Pure Vanilla Special (`Quadra Type-66 'Javelina'`) | `Vehicle.v_sport2_quadra_type66_nomad_player` | *(pure vanilla record — never duplicated or revoked)* | Never revoked; unlocked via vanilla ownership |
| `16` | Pure Vanilla Special (`Quadra Type-66 'Jen Rowley'`) | `Vehicle.v_sport2_quadra_type66_player` | *(pure vanilla record — never duplicated or revoked)* | Never revoked; unlocked via vanilla ownership |

Dynamic player records occupy slots `17..127`; existing assignments keep their exact slot indices. All 59 beater `Vehicle.cb2079_*` records (27 base + 32 beater `_slammed` / `_lifted` ride-height stance variants for Slots 1..4 across `t0..t3`) inherit player-vehicle `$base` fields and are appended via `!append-once` to `Vehicle.vehicle_list.list`. Together with 112 wheel-size variants and the three Run 4 iconic callables (Judy, Ozob, Panam), the roster contains 174 total ownables.

## 3. Quest & Story Exemptions (`Cb2079QuestExemptions`)

- **Iconic Player Callables (`cb2079_iconic_callables.yaml`)**: `Vehicle.cb2079_judy_van_player` inherits `Vehicle.v_standard25_villefort_columbus_player` with `judy_van.ent` / `villefort_columbus__basic_judys_van`, stock Columbus icon, and `LocKey#Edgerunners2079_Veh_JudyVan`. `Vehicle.cb2079_ozob_van_player` inherits `Vehicle.v_standard25_mahir_supron_player` with patched Supron basic `.ent` / `mahir_supron__basic_tap_tap`, Supron player icon, and `LocKey#Edgerunners2079_Veh_OzobClownVan`. `Vehicle.cb2079_panam_warhorse_player` inherits `Vehicle.v_standard3_thorton_mackinaw_02_player` with `panam_vehicle.ent` / `v_standard3_thorton_mackinaw_nomad__basic_01_panams_truck`, AWD `VehicleDriveModelData_Mackinaw_Nomad`, Panam wheel dimensions, Saguaro icon (`UIIcon.thorton_mackinaw_nomad_saguaro`), and `LocKey#Edgerunners2079_Veh_PanamWarhorse`; it explicitly sets `priority: SpawnableObjectPriority.Regular` (overriding the NCU parent `Quest` priority) and carries no `Turret` tag, `vehDefaultState`, or interaction locks. `EnsureInitialized()` and `ReconcileGarageSlots()` unlock all three via `EnablePlayerVehicle(..., true, false)` for new and existing saves; the hero-lore carve-out keeps all three callable ECU-moddable. On restore/fresh-finalize (after `m_stateRestored`), default presets override prior slot tune values for Judy and Ozob (no preset for Panam) without selecting a `stance` preset: Judy uses linked small rim size (`ws=1`), raw steelie (`rs=8`), ultra-thin sidewall (`sw=1`), cyber tri-blade spinner (`sp=2`), `-50 mm` ride height, and `-30` deg camber; Ozob uses linked small rim size (`ws=1`), BBS mesh (`rs=2`), knobby rock-crawl sidewall (`sw=3`), and `+200 mm` ride height (`+20` steps). Panam's turret uses `weapons: [Vehicle.PanamTurret]` and `Cb2079.VehicleDataPackage_PanamWarhorse` (`driverCombat: DriverCombatTypes.MountedWeapons`); existing `MeleeWorldSystem` entry blocks on `DriveDecisions.ToDriverCombatMountedWeapons` / `ToDriverCombatFirearms` (returning `false`, with `DriverCombatMountedWeaponsDecisions.ToDrive` / `DriverCombatFirearmsDecisions.ToDrive` returning `true` as an eject-to-drive safety net) keep it disarmed when opt-in `cb2079_melee_only` is ON (live-verified by `probe_panam_turret_melee_only`). While driving, tapping `MountedWeapons_SwitchWeapons` (`Alt` by default) or holster (`MountedWeapons_HolsterWeapon`) enters native `DriverCombat` mounted-weapons state (`Vehicle` PSM state `6`), with mouse-aimed reticle and left-mouse `ShootPrimary` firing `Items.Panam_Vehicle_Weapon` (`200`-round HMG); `Vehicle.PanamTurret` is deliberately exempt from the armed-vehicle disarm YAML lists. Because `panams_truck` carries the `NoHood` visual tag, Panam's ECU entry uses the built-in `GetTrunkActions` trunk fallback (`Cb2079FindRealTrunkEcuAction` / `Cb2079DispatchRealTrunkEvent`), not `GetHoodActions`.
- **Modding / Non-Modding Exempt Split**: `IsNonModdableSpecialVehicle` covers only Basilisk and the non-player Delamain taxi; `IsStoryProtectedOwnedVehicle` covers Johnny's Porsche / Cabrio, player Delamain Cortes, Scorpion's Apollo, and both Jackie Arch records. `IsNonModdableSpecialVehicleObject` gates ECU/tracking/hood paths, rejecting quest-marked non-owned props while allowing player-owned, story-protected, and hero-lore vehicles; Basilisk and the non-player taxi remain non-moddable. Slot lookup/allocation and `IsVehicleRecordExempt` use the record-level special check, so opted-in story cars use stock dynamic-slot defaults until tuned while Judy/Ozob use the callable presets above. `OpenEcuLaptopForVehicle` applies the same object gate on direct entry; `probe_story_car_exempt_split` live-verifies all six records plus special/non-player controls and Johnny 911 stock-to-tuned tracking.
- **Preserved Non-Modding Protection**: legacy `IsExemptVehicle` remains the exact union of special + story-protected records. `IsExemptVehicleObject` is unchanged (null -> exempt, hero carve-out -> non-exempt, legacy union -> exempt, quest-marked -> exempt), preserving the pre-Run-4 loss/pursuit/street-race truth table bit-for-bit.
- **Armed Vehicles Disarmed**: The 11 non-quest armed vehicles (`v_sport1_herrera_outlaw_heist_player`, `v_sport2_mizutani_shion_nomad_player`, `v_sport2_mizutani_shion_nomad_player_missiles`, `v_sport2_quadra_type66_nomad_player`, `v_sport2_quadra_type66_nomad_ncu_player`, `v_standard25_thorton_colby_nomad_player`, `v_standard25_thorton_colby_nomad_player_missiles`, `v_standard25_thorton_colby_pickup_kurtz_player`, `v_standard2_archer_quartz_nomad_player`, `v_standard2_thorton_galena_nomad_player`, `v_standard3_militech_hellhound_player`) plus `v_sport1_rayfield_caliburn_mordred_player` are disarmed (`weapons: []`, `driverCombat: DriverCombatTypes.Disabled`). `v_militech_basilisk` and quest-only variants remain armed.
- **Scene Exemptions**: Ranged lockout, ammo stripping, vehicle disable penalties, and BUSTED accumulation are bypassed when `SceneTier >= 3` (or `> 1` for disable/bust), Braindance, or Cyberspace is active.
- **Permanent Loss Canceled -> Non-Lethal Vehicle HP Clamp**: Player-owned vehicles (even when parked) and any vehicle V is currently riding/driving receive `GodModeSystem.AddGodMode(..., gameGodModeType.Immortal, n"cb2079_hp_clamp")` + `20%` Health stat-pool floor (`GetSafeHpClampPercent`, dynamically clamped above `GetVehicleDecayThreshold()` in Stage 2) + disabled `Decay` modifier + `StatPoolsManager.DrainStatPool` / `VehicleComponent.ReactToHPChange` clamp guards. Cars visibly smoke and spark/burn (`damage_engine_stage2`) without ever exploding or revoking garage slots; non-owned vehicles release the clamp and restore `Decay` as soon as V steps out. NCPD BUSTED teleports V to the nearest precinct and fines up to `1500 E$` while keeping V's vehicle and upgrades intact.

## 4. NCPD Precinct Drop Table (5.0s BUSTED Sequence)

All drop coordinates are grounded via tight `+2.0m..-3.0m` `QueryFilter` raycasts after verifying `!IsPlayerMounted()`:

| Precinct | World Coordinates `(X, Y, Z)` |
| :--- | :--- |
| Watson Kabuki | `(-1348.0, 1808.0, 18.0)` |
| Heywood Vista Del Rey | `(-1206.0, -960.0, 11.5)` |
| Santo Domingo Arroyo | `(-770.0, -1870.0, 8.5)` |
| Westbrook Charter Hill | `(-275.0, 195.0, 27.5)` |
| Badlands Sunset Drop | `(1665.0, -790.0, 49.5)` |

## 5. Authoritative `QuestsSystem` Fact Registry (`Cb2079Facts`)

### Global State & Progression Facts
- `cb2079_initialized` — 1 after first-time mod setup
- `cb2079_drift_mode` — 0 = Grip Mode, 1 = Carbon Drift Mode
- `cb2079_blacklist_rank` — Current highest unlocked Blacklist target (10 down to 0 when #1 defeated)
- `cb2079_bl_defeated_10` .. `cb2079_bl_defeated_01` — 1 when that Blacklist boss is defeated
- `cb2079_best_drift_score` — Career best banked single drift chain
- `cb2079_total_busted` — Lifetime NCPD BUSTED count
- `cb2079_total_lost_cars` — Lifetime permanently lost/impounded vehicles
- `cb2079_respray_cd_day` — Overflow-safe `GameTime.Days` cooldown expiry for Respray heat-drop
- `cb2079_respray_cd_sec` — Overflow-safe `SecondsOfDay` cooldown expiry for Respray heat-drop
- `cb2079_loaner_cd_day` — Overflow-safe `GameTime.Days` timestamp for Loaner audit
- `cb2079_loaner_cd_sec` — Overflow-safe `SecondsOfDay` timestamp for Loaner audit
- `cb2079_chase_cam_on` — Opt-in toggle for Smooth NFS Chase Follow Driving Camera (`0 = OFF` default on new & existing saves, `1 = ON`)
- `cb2079_unlimited_nos_off` — Opt-out toggle for Unlimited Nitrous (`0 = ON` default on new & existing saves — zero charge drain on moving boost & standstill purge, `1 = OFF` — standard 10s burn & regen)
- `cb2079_ecu_require_hood` — Optional strict hood-open gate for Engine-Bay ECU (`0 = OFF` default so `[R]` and hood prompt work near any player car even with hood closed, `1 = ON` requires opening hood/trunk first and auto-closes modal on hood close)
- `cb2079_melee_only` — Opt-in runtime toggle for Melee-Only Night City (`0 = OFF` default so vanilla gunplay & sibling 2076/2078 NPCs are untouched, `1 = ON` enables ammo strip, ranged lockout, driver-combat block, and NPC melee conversion; pair with `tools/toggle_melee_only.ps1 -Enable` + restart for static TweakXL ammo-loot/recipe/vehicle disarmament in `r6/tweaks/Edgerunners2079_optional/cb2079_zero_ammo.yaml`)

### NCPD Police Violations DB & Rolling 5-Case Rap Sheet Facts (`Cb2079Facts`)
- **Lifetime summary (10 facts):** `cb2079_db_pursuits_total`, `cb2079_db_pursuits_escaped`, `cb2079_db_pursuits_busted`, `cb2079_db_total_cost`, `cb2079_db_total_bounty`, `cb2079_db_longest_sec`, `cb2079_db_top_speed_mph`, `cb2079_db_peak_heat`, `cb2079_db_case_head` (`0..4`), `cb2079_db_case_seq` (monotonic `#1, #2, ...`)
- **10 NFS MW violation categories (13 facts):** `cb2079_db_v_speeding`, `cb2079_db_v_excess_speed`, `cb2079_db_v_reckless`, `cb2079_db_v_property`, `cb2079_db_v_property_cost`, `cb2079_db_v_hit_run`, `cb2079_db_v_ram_ncpd`, `cb2079_db_v_ncpd_dmg`, `cb2079_db_v_ncpd_dis`, `cb2079_db_v_roadblock`, `cb2079_db_v_spikes_evaded`, `cb2079_db_v_spikes_deflected`, `cb2079_db_v_spikes_hit`
- **Rolling 5-case ring buffer (`ph0..ph4`, 25 literal facts):** `cb2079_ph0_meta`..`cb2079_ph4_meta` (overflow-safe signed `Int32`: `(caseSeq * 1024) + (vehSlot * 32) + (peakHeat * 4) + outcome`), `cb2079_ph0_dur`..`cb2079_ph4_dur`, `cb2079_ph0_cost`..`cb2079_ph4_cost`, `cb2079_ph0_bounty`..`cb2079_ph4_bounty`, `cb2079_ph0_inf`..`cb2079_ph4_inf`

### Per-Slot Facts (`N` in `0..127`, `cb2079_s<N>_*`)
Each slot `N` (`0..127`) uses clean named facts (zero bit-packing). Fixed slots retain `0..16`; existing dynamic assignments keep their indices and the pool now extends through `127`. The examples below show the fixed-slot fact spellings, and the same helpers generate facts through slot `127`:
- `cb2079_s0_tier` .. `cb2079_s15_tier` — Current tier (`0..3`)
- `cb2079_s0_lost` .. `cb2079_s15_lost` — 1 if totaled/submerged permanently
- `cb2079_s0_impounded` .. `cb2079_s15_impounded` — 1 if impounded by NCPD BUSTED
- `cb2079_s0_camber` .. `cb2079_s15_camber` — Stance camber preset (`0..3`: `0`, `3.0`, `6.5`, `10.0` deg opposite-sign symmetric negative camber + paired `CamberOffset`)
- `cb2079_s0_stance` .. `cb2079_s15_stance` — Ride-height stance preset for Slots 1..4 (`0 = STOCK`, `1 = SLAMMED` `-55mm` auto-paired with camber `>= 2`, `2 = LIFTED` `+110mm` auto-paired with camber `1`)
- `cb2079_s0_bodykit` .. `cb2079_s15_bodykit` — Bodykit appearance index (`0..5`)
- `cb2079_s0_paint` .. `cb2079_s15_paint` — CrystalCoat / TwinTone paint preset (`0..8`)
- `cb2079_s0_light_preset` .. `cb2079_s15_light_preset` — Legacy unified neon/light RGB preset (`0..6`)
- `cb2079_s0_light_head` .. `cb2079_s15_light_head` — Independent Head light RGB preset (`0 = Stock`, `1..6`)
- `cb2079_s0_light_brake` .. `cb2079_s15_light_brake` — Independent Brake light RGB preset (`0 = Stock`, `1..6`)
- `cb2079_s0_light_interior` .. `cb2079_s15_light_interior` — Independent Interior light RGB preset (`0 = Stock`, `1..6`)
- `cb2079_s0_light_utility` .. `cb2079_s15_light_utility` — Independent Underglow RGB preset (`0 = Stock`, `1..6`, drives `cb2079_underglow_*` only)
- `cb2079_s0_engine` .. `cb2079_s15_engine` — Modular Engine/Turbo level (`0..3`: Stock/Street/Pro/SuperPro)
- `cb2079_s0_trans` .. `cb2079_s15_trans` — Modular Transmission/Diff level (`0..3`)
- `cb2079_s0_nitrous` .. `cb2079_s15_nitrous` — Modular Nitrous level (`0..3`: max charge `100..200`, fixed `10.0s` full-tank hold-to-use burn)
- `cb2079_s0_susp` .. `cb2079_s15_susp` — Modular Suspension/Tires level (`0..3`)
- `cb2079_s0_brakes` .. `cb2079_s15_brakes` — Modular Brakes/Weight level (`0..3`)
- `cb2079_s0_armor` .. `cb2079_s15_armor` — Modular Pursuit Armor level (`0..3`: `1.0x..2.3x` HP & `5.0s..8.5s` BUSTED threshold)
- `cb2079_s0_tune_drift` .. `cb2079_s15_tune_drift` — ECU Drift Balance slider (`-5..+5`, `0 = Stock neutral`; Tight/Grip <-> Loose/Angle)
- `cb2079_s0_tune_nos` .. `cb2079_s15_tune_nos` — Deprecated no-op (`sliderId == 1` returns `0` to preserve save schema compatibility; zeroed on reset)
- `cb2079_s0_tune_aero` .. `cb2079_s15_tune_aero` — ECU Aero Downforce slider (`-5..+5`, `0 = Stock neutral`; Low-Drag Top Speed <-> High Downforce)

### Non-Fact Component & TweakXL Identifiers
- `cb2079_ecu_laptop` — Reserved `VehicleComponent` child mesh CName toggled on `OnOpenHood` / `OnCloseHood` / mount (`Edgerunners2079HoodEcu.reds`) for the Blender/ArchiveXL 3D engine-bay laptop prop.
- `cb2079_spinner_fl`, `cb2079_spinner_fr`, `cb2079_spinner_bl`, `cb2079_spinner_br`, `cb2079_spinner_flb`, `cb2079_spinner_frb`, `cb2079_spinner_blb`, `cb2079_spinner_brb` — Free-spinning two-piece wheel spinner child mesh CNames on `brake_{front,back}_{left,right}` (and 6-wheel `_b` axles) driven at 60 Hz (`0.016s`) by the flywheel controller in `Edgerunners2079GarageTuningSystem_SpinnersAndStreet.reds` (modularized alongside `Edgerunners2079GarageTuningSystem.reds`, `Edgerunners2079GarageTuningSystem_VehicleComp.reds`, and `Edgerunners2079GarageTuningSystem_StanceAndShop.reds`; stays spinning at `>= 4.5 rad/s` while V is within `20m`; coasts to `0` and pauses when V is `> 20m` away, auto-waking on re-entry).
- `cb2079_hp_clamp` — `GodModeSystem` (`gameGodModeType.Immortal`) source CName applied by `Edgerunners2079LossAndPursuitSystem.ApplyVehicleHpClamp` to player-owned and player-occupied vehicles (clamps HP at `20%` Stage 2 smoke/fire above `VehicleHealthDecay` without exploding; removed on unmount for non-owned cars).
- `cb2079_underglow_l`, `cb2079_underglow_r`, `cb2079_underglow_f`, `cb2079_underglow_b` — Real-pool (`emissiveOnly = 0`, `Type = "Default"`) underbody `vehicleLightComponent` CNames driven exclusively by Channel 3 (`cb2079_s<N>_light_utility`) via `VehicleComponent.Cb2079ApplyUnderglow` (never touching vanilla `Utility` / license-plate lights).
- `cb2079_nos_light`, `cb2079_nos_purge_light` — Real-pool flickering electric-blue rear exhaust glow (hold-to-use moving NOS boost, `speed >= 1.5 m/s`, `Left Shift` / `Left Ctrl` on KBM or `X` on gamepad, fixed `10.0s` full-tank burn when Unlimited NOS is OFF or zero-drain when `cb2079_unlimited_nos_off <= 0`, dynamic TweakDB `VehicleWheelDrivingSetup_4_Record` non-FWD kinematic `deformation_rig` + `wheel_data` rear-hub drag wheelstand with unblocked `TurnX` + horizontal CoM counter-yaw lock: triggers once per physical NOS press at `< 40 mph` -> holds `15.0 deg` across `0..50 mph` [`22.35 m/s`] -> smoothsteps `15.0 -> 6.5 deg` across `50..60 mph` [`26.82 m/s`] -> gravity drop at `>= 60 mph` or on key release; paired with visible HUD NOS charge bar `ui2079_nos_bar_*`) and icy cyan-white engine-bay purge glow (standstill NFS U2 NOS purge, `speed < 1.5 m/s`, `-10.0` charge when Unlimited NOS is OFF, `1.4s` vented smoke via `cooler_destro_fx` + `damage_engine_stage1`) in `Edgerunners2079DriftPhysicsSystem.reds`.
- `ui2079_ecu_hint_root` — Standalone on-foot HUD pill (`[R] OPEN ECU TERMINAL`, `Edgerunners2079HudSystem.reds`) driven by `m_trackedPlayerVehicles` + `FindNearestOpenHoodPlayerVehicle(player, 8.0)` and paired with `@wrapMethod(PlayerPuppet) OnAction` (`n"Reload"`) in `Edgerunners2079HoodEcu.reds`.
- `cb2079_ai_rival` — Unsavable attitude group CName assigned to Approach C AI drift rival drivers (`Edgerunners2079AiDriftSystem.reds`) to isolate them from NCPD combat/hostility.
- `cb2079_drv_slowmo` — Dedicated `TimeSystem` dilation reason CName owned by `Edgerunners2079DriftPhysicsSystem` for cyberware-gated manual driving slow-mo (`0.25x` Sandevistan / `0.30x` Kerenzikov, `3.0s` real-time, `4.5s` cooldown) and spike-strip auto-Kerenzikov (`0.30x`, `2.2s` real-time); never unsets vanilla `n"sandevistan"` or `n"kereznikov"` and always cleans up on unmount, `OnDetach()`, `OnRestored()`, menus, and exempt scenes.
- `Interactions.Cb2079OpenEcuHood` (`Choice2`) & `Interactions.Cb2079OpenEcuTrunk` (`Choice3`) — Zero-overlap TweakXL interaction choices (`cb2079_ecu_interactions.yaml`) referencing native ArchiveXL localization key `LocKey#Edgerunners2079_OpenEcuLaptop` (`Edgerunners2079_Loc.archive`, registered in `Edgerunners2079_CarMods.xl`) for the Engine-Bay ECU Tuning Laptop (`Edgerunners2079EcuLaptopUI.reds`). **Patch 2.51 `Cyberpunk2077.exe+0xAA6312` (`NULL+0x14` in `GetLocalizedText`) crash guards**: (1) Never cancel an in-flight `PopupsManager` `inkGameNotificationToken` via `tok.TriggerCallback(null)` mid-spawn (use idempotent open/pending checks + `>= 2.0s` sim-time grace window before self-healing); (2) In `ShardNotificationController.OnInitialize()`, if `GetUserData(n"ShardReadPopupData")` is `null`, NEVER call `wrappedMethod()` (abort cleanly with `m_cb2079AbortedNullData = true` and skip `wrappedMethod` in `OnPlayerAttach`/`OnUninitialize`/`OnRelease`); (3) Localize prompts natively via ArchiveXL `onscreens.json` rather than wrapping `interactionItemLogicController.SetLabel`.

## 6. UIInteractions Hub IDs (`207901..207999`) & Apartment Browser (`NETdir://2079garage.nc`)

- `NETdir://2079garage.nc` — V's Apartment Browser Modular Car Mod & Visual Shop (`Edgerunners2079BrowserShopUI.reds`), accessible via bookmark on `NETdir://ncity.pub` and via the Computer OS `"2079 GARAGE"` tab (`cb2079_garage`). Works unmounted from V's desk on any slot `0..14`; beater chassis tiers (`t0..t3`) auto-promote from the sum of the 6 modular levels (`0..2 -> t0`, `3..7 -> t1`, `8..12 -> t2`, `13..18 -> t3`).

- `207901` — Root Pit-Stop / Garage Hub (available in driver seat or on foot for Loaner/Re-Buy)
- `207902` — Performance & Tier Upgrades Hub
- `207903` — Visual Studio (Paint / Lights / Camber / Bodykit / Repair / Respray) Hub
- `207904` — Blacklist Ladder (`#10 Rozar` -> `#1 Yorinobu`) Launch Hub
- `207905` — Dealership Re-Buy & Loaner Hub

## 7. GITL Live-Test Readiness Note

Any future dev-only CET 1.39 GITL harness (`tools/cet_dev_harness/`) MUST pair foreground-guarded `VK_SPACE` ("Press Space to Continue") pulses with `EngagementScreenGameController` / `InitialLoadingScreenLogicController` observers to dismiss loading screens and complete save loads cleanly before readiness checks pass.

## 8. Custom Car Visual Mod Appearances (`Edgerunners2079_CarMods.archive` + `.xl`)
All 4 core beater chassis (`slot 0..4`) expose 5 custom `.app` appearances (`GetBodykitMaxIndex(0..4) == 5`, `0 = STOCK`, `1..5 = custom`, 20 total) wired into `Edgerunners2079GarageTuningSystem.ApplyBodykitToVehicle()` and `GetBodykitDisplayName()`:
- **MaiMai P126 (`slot 0` / `slot 1`)**:
  - `1`: `cb2079_maimai_street_ducktail` (`STREET DUCKTAIL`)
  - `2`: `cb2079_maimai_touge_te37` (`TOUGE WIDEBODY TE37`)
  - `3`: `cb2079_maimai_tuner_gt` (`TUNER GT 10-SPOKE`)
  - `4`: `cb2079_maimai_cyber_turbo` (`CYBER TURBOFAN`)
  - `5`: `cb2079_maimai_dub_spinner` (`DUB SPINNER`)
- **Thorton Galena G240 (`slot 2`)**:
  - `1`: `cb2079_galena_rally_groupb` (`RALLY GROUP-B FLARES`)
  - `2`: `cb2079_galena_tarmac_gt` (`TARMAC GT WING`)
  - `3`: `cb2079_galena_street_mesh` (`STREET MESH SPEC`)
  - `4`: `cb2079_galena_cyber_turbo` (`CYBER TURBOFAN`)
  - `5`: `cb2079_galena_cyber_spinner` (`CYBER SPINNER`)
- **Archer Hella EC-D (`slot 3`)**:
  - `1`: `cb2079_hella_interceptor` (`INTERCEPTOR LOUVERS`)
  - `2`: `cb2079_hella_muscle_wide` (`MUSCLE WIDEBODY`)
  - `3`: `cb2079_hella_pursuit_gt` (`PURSUIT GT WING`)
  - `4`: `cb2079_hella_cyber_turbo` (`CYBER TURBOFAN`)
  - `5`: `cb2079_hella_dub_spinner` (`DUB SPINNER`)
- **Mizutani Hozuki (`slot 4`)**:
  - `1`: `cb2079_hozuki_rocket_ducktail` (`ROCKET DUCKTAIL`)
  - `2`: `cb2079_hozuki_touge_te37` (`TOUGE TE37 WIDEBODY`)
  - `3`: `cb2079_hozuki_drift_tuner` (`DRIFT TUNER GT`)
  - `4`: `cb2079_hozuki_cyber_turbo` (`CYBER TURBOFAN`)
  - `5`: `cb2079_hozuki_cyber_spinner` (`CYBER SPINNER`)

## 9. Approach C AI Opponent Drift Prototype (`Edgerunners2079AiDriftSystem`)
- **TweakXL Handling (`cb2079_carbon_drift.yaml`)**: `Cb2079.RotationLimiter_AI_Drift` (`driftExceededAngle: 44.0`), `Cb2079.WheelSetup_AI_FrontGrip` (`frictionMulLateral: 1.25`), `Cb2079.WheelSetup_AI_RearDrift` (`frictionMulLateral: 0.68`, `tireLateralSlipEffectsMul: 2.8`, `tireLongitudinalSlipEffectsMul: 2.0`), `Cb2079.WheelDrivingSetup_AI_RWD`, and `Cb2079.DriveModel_AI_Drift`.
- **Non-Ownable AI Rival Records (`cb2079_beater_upgrades.yaml`)**: `Vehicle.cb2079_ai_rival_drift`, `Vehicle.cb2079_ai_rival_touge`, and `Vehicle.cb2079_ai_rival_prototype` set both `vehDriveModelData` and `vehDriveModelDataAI` to `Cb2079.DriveModel_AI_Drift`, `drivingParamsRace: Driving.Race_Driving`, `weapons: []`, and are **never** added to `Vehicle.vehicle_list.list` (preserving the 27 ownables invariant).
- **Zero-Dep Spawning & 40ms Rear-Axle Impulse Controller (`Edgerunners2079AiDriftSystem.reds`)**: Spawns via `PreventionSpawnSystem.RequestChaseVehicle` with `Character.sq024_city_race_corpo_racer`, marshals spawn completion onto the main thread via global-namespace `Cb2079AiRivalSpawnedRequest`, isolates driver attitude (`cb2079_ai_rival`), dispatches `AIVehicleDriveToPointAutonomousCommand` (with `AIVehicleRacingCommand` spline hook), and runs a 40ms rear-axle `PhysicalImpulseEvent` corner kicker (`< 28 deg`) + counter-stabilizer (`> 36 deg`) from `Edgerunners2079DriftPhysicsSystem.OnUnifiedTick`.

## 10. Decals, Wheel Size Scaling & Burnout Street Race (`Edgerunners2079StreetRaceSystem`)
- **Per-Slot Decal, Wheel-Size, Offset, Rim-Style, Tire-Sidewall & Dual-Axle Facts (`Cb2079Facts`)**: `cb2079_s<N>_decal_stock`, `cb2079_s<N>_decal`, `cb2079_s<N>_decal_size`, `cb2079_s<N>_decal_zone`, `cb2079_s<N>_decal_u`, `cb2079_s<N>_decal_v`, `cb2079_s<N>_decal_n`, `cb2079_s<N>_decal_rot`, `cb2079_s<N>_wheel_size`, `cb2079_s<N>_wheel_offset` (`-10..+20`, all slots `0..127`), `cb2079_s<N>_tire_sidewall` (`0..3`), `cb2079_s<N>_rim_style` (`0..8`), `cb2079_s<N>_spinner`, `cb2079_s<N>_spinner_spd`, plus full WS2 rear-axle unlink facts (`cb2079_s<N>_unlink`, `cb2079_s<N>_rcam`, `cb2079_s<N>_roff`, `cb2079_s<N>_rride`, `cb2079_s<N>_rws`, `cb2079_s<N>_rsw`, `cb2079_s<N>_rrs`, `cb2079_s<N>_rsp`, `cb2079_s<N>_rspspd`) — all zeroed in `ResetSlotCustomFacts`. `Edgerunners2079StockWheelCatalog` splits vanilla rims/tires into ground-truth front/rear/shared sets with zero `tire_flat*` proxies, powering independent front/rear wheel/tire/rim/spinner/speed (dual 60Hz flywheel), per-axle `zPreview`, per-axle pursuit spike immunity, and per-axle knobby asphalt feel.
- **Path A1 Universal Runtime Wheel Scaling (`MeshComponent.visualScale`)**: Uses Codeware's native `@addField(MeshComponent) public native let visualScale: Vector3;` field (declared in Codeware `Codeware.Global.reds`, not redeclared by cb2079) and refreshes scaled wheel/tire/spinner/sidewall components via a **1-tick `Toggle(false) -> visualScale -> Toggle(true)` sequence (zero `TemporaryHide`)** across OEM stock wheels/tires, custom rims `1..8`, sidewalls, spinners, `hasTier1w:false` chassis (Quadra Type-66 'Javelina'), and `slot < 0` street cars — caching base `visualScale` per `GetCurrentAppearanceName()` and preserving a **strict 0-mutation no-op** on untouched stock axles (`!wasTempHidden && !scaleChanged`).
- **Reserved Decal, Scaled Wheel, Circular-Hole Steelie & Tire-Sidewall Component CNames (`Edgerunners2079_CarMods.archive`)**:
  - 12 decal plates per beater `.app`: `cb2079_decal_{1..4}_{sm,md,lg}` (`base\vehicles\cb2079\decals\cb2079_decal_0{1_stripes,2_number79,3_cyber_emblem,4_drift_slash}.mesh`).
  - Pre-scaled wheel/tire/shadow/spinner component sets on beater `.app` files (keeping 24 `.app` files total; complemented universally across the 98-chassis fleet and `slot < 0` street cars by Path A1 runtime `MeshComponent.visualScale`):
    - Small (`0.85x-0.88x`): `cb2079_wheel_sm_fl`, `cb2079_wheel_sm_fr`, `cb2079_wheel_sm_bl`, `cb2079_wheel_sm_br`, `cb2079_wheel_sm_flb`, `cb2079_wheel_sm_frb`, `cb2079_wheel_sm_blb`, `cb2079_wheel_sm_brb`, `cb2079_steelie_sm_fl`, `cb2079_steelie_sm_fr`, `cb2079_steelie_sm_bl`, `cb2079_steelie_sm_br`, `cb2079_tire_sm_fl`, `cb2079_tire_sm_fr`, `cb2079_tire_sm_bl`, `cb2079_tire_sm_br`, `cb2079_tire_sm_flb`, `cb2079_tire_sm_frb`, `cb2079_tire_sm_blb`, `cb2079_tire_sm_brb`, `cb2079_tshad_sm_fl`, `cb2079_tshad_sm_fr`, `cb2079_tshad_sm_bl`, `cb2079_tshad_sm_br`, `cb2079_spinner_sm_fl`, `cb2079_spinner_sm_fr`, `cb2079_spinner_sm_bl`, `cb2079_spinner_sm_br`.
    - Large (`1.10x-1.12x`): `cb2079_wheel_lg_fl`, `cb2079_wheel_lg_fr`, `cb2079_wheel_lg_bl`, `cb2079_wheel_lg_br`, `cb2079_wheel_lg_flb`, `cb2079_wheel_lg_frb`, `cb2079_wheel_lg_blb`, `cb2079_wheel_lg_brb`, `cb2079_tire_lg_fl`, `cb2079_tire_lg_fr`, `cb2079_tire_lg_bl`, `cb2079_tire_lg_br`, `cb2079_tire_lg_flb`, `cb2079_tire_lg_frb`, `cb2079_tire_lg_blb`, `cb2079_tire_lg_brb`, `cb2079_tshad_lg_fl`, `cb2079_tshad_lg_fr`, `cb2079_tshad_lg_bl`, `cb2079_tshad_lg_br`, `cb2079_spinner_lg_fl`, `cb2079_spinner_lg_fr`, `cb2079_spinner_lg_bl`, `cb2079_spinner_lg_br`.
    - Small Crawler Rims (`0.73x YZ, 1.00x X`, for Extreme Rock-Crawler Knobbies): `cb2079_steelie_kn_fl`, `cb2079_steelie_kn_fr`, `cb2079_steelie_kn_bl`, `cb2079_steelie_kn_br` (`base\vehicles\cb2079\wheels\wheel_07_steelie.mesh`), `cb2079_wheel_kn_fl`, `cb2079_wheel_kn_fr`, `cb2079_wheel_kn_bl`, `cb2079_wheel_kn_br`.
  - Custom tire sidewall + shadow meshes per beater `.app` (24 comps):
    - Ultra Thin (`0.88x`, stock `1.00x` bead): `cb2079_tsw_thin_fl`, `cb2079_tsw_thin_fr`, `cb2079_tsw_thin_bl`, `cb2079_tsw_thin_br`, `cb2079_tswsh_thin_fl`, `cb2079_tswsh_thin_fr`, `cb2079_tswsh_thin_bl`, `cb2079_tswsh_thin_br`.
    - Thick (`1.10x`, stock `1.00x` bead): `cb2079_tsw_thick_fl`, `cb2079_tsw_thick_fr`, `cb2079_tsw_thick_bl`, `cb2079_tsw_thick_br`, `cb2079_tswsh_thick_fl`, `cb2079_tswsh_thick_fr`, `cb2079_tswsh_thick_bl`, `cb2079_tswsh_thick_br`.
    - Extreme Rock-Crawler Knobbies (`1.32x` outer / `0.73x` small rim bead): `cb2079_tsw_knob_fl`, `cb2079_tsw_knob_fr`, `cb2079_tsw_knob_bl`, `cb2079_tsw_knob_br`, `cb2079_tswsh_knob_fl`, `cb2079_tswsh_knob_fr`, `cb2079_tswsh_knob_bl`, `cb2079_tswsh_knob_br`.
- **Wheel-Size & Extreme Rock-Crawler TweakXL Parity (`cb2079_wheel_sizes.yaml`)**: 96 ownable `_wsm`/`_wlg` + 16 high-lift `_wkn` rock-crawler records (`112` in `cb2079_wheel_sizes.yaml`, plus 59 beater records and 3 iconic callables = `174` total ownables in `Vehicle.vehicle_list.list`) scaling `VehicleWheelDimensionsPreset.{tireRadius,rimRadius,tireWidth}` (`$type: gamedataVehicleWheelDimensionsPreset_Record`), wiring dedicated `Cb2079.DriveModel_*_Knobby` (`wheelsVerticalOffset: 0.19`) and `Cb2079.WheelsFrictionMap_Knobby` (`Cb2079.Friction_Knobby_Asphalt` `Long=0.72, Lat=0.60`, `Sand_Nomad`/`Ground_Nomad` off-road), complemented by `Edgerunners2079DriftPhysicsSystem` Layer-B paved-asphalt crawler feel.
- **Burnout Intersection Street Race (`Edgerunners2079StreetRaceSystem.reds`)**: Lock-free `Cb2079TrafficAttachRequest` traffic tracker (`<= 64`), burnout trigger at city intersections (`<= 65m`), closest same-direction traffic takeover (`Dot2D >= 0.65`, released via `AIVehicleJoinTrafficCommand`), non-ownable `Vehicle.cb2079_ai_rival_ncpd` cruiser fallback (`Cb2079StreetNcpdSpawnedRequest`, siren ON, neutral during race), random Drag (`340m`) vs Sprint (`1000m`), and exact `+1` wanted star via `SetWantedLevel` on beating NCPD.
- **NFS MW Pursuit HUD, Dynamic NCPD Roadblocks & Cruiser-Anchored 3D Spike Strips (`Edgerunners2079PursuitSystem.reds`, `cb2079_pursuit_roadblocks.yaml`)**:
  - Top-center `hud2079_pursuit_root` NFS MW pursuit HUD (`HEAT`, local `simTime` `MM:SS`, `COST TO STATE`, `BOUNTY`, `INFRACTIONS`, safe `PoliceAgentRegistry` unit counts, dynamic `EVADING`/`PURSUIT ACTIVE`/`BUSTED` bar, live infraction ticker, and `PURSUIT EVADED` / `BUSTED` summary) hidden outside chases or during ECU/Browser modals.
  - Persisted `Cb2079Facts`: `cb2079_best_pursuit_bounty`, `cb2079_best_cost_to_state`, `cb2079_total_infractions`, `cb2079_total_roadblocks_breached`.
  - Worker-thread-safe global requests (`Cb2079PursuitDamageRequest`, `Cb2079PursuitVehicleEventRequest`, `Cb2079RoadblockSpawnedRequest`) marshaling `VehicleComponent.OnGridDestruction`, `VehicleObject.OnVehicleBumpEvent`, `VehicleComponent.OnVehicleOnPartDetached`, `GameObject.OnPhysicalDestructionEvent`, `BaseDestructibleDevice.OnPhysicalDestructionEvent`, and `PreventionSpawnSystem.SpawnRequestFinished` (still calling `wrappedMethod`).
  - Dynamic Heat 2+ roadblocks spawning non-ownable `Vehicle.cb2079_ncpd_roadblock_spike` (`v_standard2_archer_hella__police_01.ent` + `cb2079_ncpd_roadblock_spike.app`, all 4 vanilla police appearances preserved) with toggleable `cb2079_spike_strip_f` / `cb2079_spike_strip_b` (ground-flush 3D metallic spikes + low, tall double-sided `"NCPD SPIKE STRIP"` Cyberpunk holo-barrier) and `cb2079_spike_light_f` / `cb2079_spike_light_b` (`Type="Default"` red ground beacons), swept 2D OBB per-wheel tire puncture (`WheeledObject.ToggleBrokenTire`), and 100% spike-strip immunity for Off-Road Knobbies (`tireSidewall == 3` / `_wkn`).
- **Dual NCPD Police Violations DB UI & Smooth NFS Chase Follow Driving Camera (`Edgerunners2079BrowserShopUI.reds`, `Edgerunners2079EcuLaptopUI.reds`, `Edgerunners2079DriftPhysicsSystem.reds`, `cb2079_carbon_drift.yaml`)**:
  - Single-source-of-truth Police DB read API on `Edgerunners2079StateSystem` powering both Apartment Browser Tab 4 (`[NCPD DB]`) and Engine-Bay ECU Tab 3 (`[3] RAP SHEET`, available on registered and unregistered vehicles), with Warrant Standing tier (`CLEAN RECORD` -> `MOST WANTED #1`), 10 itemized NFS MW violation categories, and rolling 5-case pursuit history ring buffer (`ph0..ph4`).
  - Smooth NFS Chase Follow Driving Camera combining TweakXL TPP/FPP camera compensation (`Camera.VehicleTPP_DefaultParams`, `Camera.VehicleTPP_2w_DefaultParams`, `Cb2079.Camera_CarbonWide`, `fppCameraParamSets.{Vehicle,Bike}`) with a live-toggleable (`cb2079_chase_cam_on`, default OFF) `vehicleRequestTPPCameraSoftResetEvent` cadence assist (`0.16s` turning/drifting, `0.40s` cruising) that yields immediately to manual mouse/stick free-look (`0.45s` grace), `VehicleInverseCameraToggle`, DriverCombat perspectives, FPP, menus, PhotoMode, and scenes.
- **Cyberware-Gated Driving Slow-Mo, Spike-Strip Auto-Kerenzikov & Anime Barrier/Car Hops (`Edgerunners2079DriftPhysicsSystem.reds`, `Edgerunners2079PursuitSystem.reds`)**:
  - Gated strictly by `RPGManager.HasStatFlag(player, HasKerenzikov || HasSandevistan)`, using un-dilated `GetEngineTime` (`realDt`) for all timers and dedicated `n"cb2079_drv_slowmo"` dilation (preserving vanilla `TimeDilationHelper.GetSandevistanKey()` / `GetKerenzikovKey()`).
  - Spike-strip auto-Kerenzikov latches once per strip when approaching within `<= 10m` of the closest point on the `4.2m` strip segment at `>= 6.0 m/s` (`Dot2D >= 0.65`).
  - Anime *Edgerunners* S1 barrier/car hop triggers during active driving reflex (`speed >= 8.0 m/s`, `|TurnX| >= 0.45` held `>= 0.14s`) using a 3-ray obstacle/clearance/tight `+2.0m..-3.0m` far-side landing detector, one-shot mass-scaled CoM vault (`vZ = 7.4` barrier / `8.4` car, `vLat = 6.2`, `vFwd = 1.5`), stylized mid-air bank couple, and roll-damping 4-wheel touchdown leveling.
