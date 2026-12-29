# Cyberpunk 2079 — Master Plan: Aero Styling (Welded + Flickering Xmas Lights + Shrinkwrap Hero Lore Cars + Whipping Tail), CLK GTR `+30 cm/side`, & Double Rear Wing (`+20..+100 cm`)

> **[COMPLETED HISTORICAL SPEC]** — Archived design record; for active vehicle visual architecture and fitment QA gates see [CAR_VISUAL_MOD_DESIGN.md](./CAR_VISUAL_MOD_DESIGN.md) and [TEST_MATRIX.md](./TEST_MATRIX.md).

*Persistent design specification stored on disk so context compaction never loses requirements or budgets. Grounded in Patch 2.51 guardrails (`../cp-devkit/docs/REDENGINE_251_QUIRKS.md`) and `cb2079` commit `a6f80b1`.*

---

## 1. Component Budget Trim & Accounting (`<= 230` `.app + patch` on ALL 98+ Cars)

Patch 2.51 enforces a hard `256`-component ceiling (`Cyberpunk2077.exe+0x181043A`, `TStaticArray<IComponent*, 256>`). Every patched chassis MUST pass a build-time **`<= 230` `.app + AllCars patch`** gate.

### Mandatory Pre-Expansion Trims (`tools/build_car_mods_archive.ps1`)
1. **Drop `cb2079_tshad_{sm,lg}_{fl,fr,bl,br}` (`-8`)** on Galena, Hella, and Hozuki custom `.app`s (MaiMai already omits them; zero visual loss per `docs/CAR_VISUAL_MOD_DESIGN.md`).
2. **Deduplicate Trophy `.app` `cb2079_ecu_laptop` + 6 lights (`-7`)** in `Build-TrophyLightAppJson`, because `Edgerunners2079_AllCars.archive` already injects identical `cb2079_ecu_laptop` + 6 lights on all 8 trophy `.ent`s. Update round-trip guard in `build_car_mods_archive.ps1` (`ecu=0, lights=0` in trophy `.app`s) while asserting in `build_allcars_patch_archive.ps1` that all 8 trophy `.ent`s are covered by `Edgerunners2079_AllCars.xl`.
3. **Strip 4 vanilla tire shadow proxy discs on Hella (`-4`)**: omit `tire_01_{fl,fr,bl,br}_a_shadow` in `cb2079_hella_stock.app` and the 5 Hella custom `.app`s. *(Optional fallback if any Hella variant differs: strip 4 vanilla body/trunk/hood/bumper `*_shadow` proxies for another `-4`.)*

### Exact New Component Budget (`N_new = 20` in `AllCars` on EVERY Car)
| Group | Component CNames | Count | Notes |
|---|---|---:|---|
| **Double Rear Wing** | `cb2079_stack_wing_1..4`, `cb2079_stack_sleeve` | 5 | 4 upper wings (`GT High`, `Swan-Neck`, `Cyber Split`, `CLK GTR`) + 1 central mid-stage telescoping sleeve |
| **`[WELDED]` Seams** | `cb2079_weld_front`, `cb2079_weld_rear_lip`, `cb2079_weld_rear_wing`, `cb2079_weld_rear_clk` | 4 | Dedicated `weld_rear_clk` matches CLK GTR `+32 cm/side` `ScaleX` so inner endplate welds sit dead-flush |
| **`[XMAS LIGHTS]` Meshes** | `cb2079_xmas_front_{a,b}`, `cb2079_xmas_lip_{a,b}`, `cb2079_xmas_wing_{a,b}` | 6 | `_a` = wire + wrinkly duct tape + steady/dead bulbs; `_b` = erratic flickering + overdriven `EV=11.5` bulbs |
| **Extension Cord** | `cb2079_xmas_cord` | 1 | **1 slot/car**: binds to bespoke Blender-`Shrinkwrap` mesh on 8 hero lore cars, generic cord on ~90 others |
| **Whipping Tail** | `cb2079_xmas_tail_1..3` | 3 | 3-segment kinematic pendulum hanging off right spoiler edge |
| **Xmas Glow Light** | `cb2079_xmas_light` | 1 | `vehicleLightComponent` (`Default`, `isEnabled=0`, `intensity=0`), pulses warm-multicolor glow at night |
| **Total New** | | **20** | All `isEnabled=0`, `LODMode=AlwaysVisible`, `forceLODLevel=0`, `autoHideDistance>=80` |

### Exact Component Accounting Table (`.app + AllCars patch <= 230`)
| Chassis / `.app` | Current `.app` | Trims | New `.app` | Existing Patch | New Patch | Final `.app+patch` | Margin vs 230 |
|---|---:|---|---:|---:|---:|---:|---:|
| `cb2079_hella_*.app` (custom) | 210 | `-8 tshad`, `-4 van tire shad` | 198 | +11 | +20 | **229** | +1 (or +5 w/ 4 body shad) |
| `cb2079_hella_stock.app` | 202 | `-4 van tire shad` | 198 | +11 | +20 | **229** | +1 |
| `cb2079_hozuki_*.app` | 195 | `-8 tshad` | 187 | +11 | +20 | **218** | +12 |
| `cb2079_maimai_*.app` | 172 | `0` | 172 | +11 | +20 | **203** | +27 |
| `cb2079_galena_*.app` | 170 | `-8 tshad` | 162 | +11 | +20 | **193** | +37 |
| `cb2079_trophy_app_type66_rebecca.app` | 138 | `-7` (dedupe ecu+6 lights) | 131 | +70 | +20 | **221** | +9 |
| `cb2079_trophy_app_type66_javelina.app` | 126 | `-7` (dedupe ecu+6 lights) | 119 | +70 | +20 | **209** | +21 |
| `cb2079_trophy_app_alvarado_ozob.app` (6wF) | 104 | `-7` (dedupe ecu+6 lights) | 97 | +96 | +20 | **213** | +17 |
| `cb2079_trophy_app_type66_rowley.app` | 98 | `-7` (dedupe ecu+6 lights) | 91 | +70 | +20 | **181** | +49 |
| `panam_vehicle.ent` (`thorton_mackinaw_nomad.app`) | *Phase 0 audit* | — | *A* | +70 | +20 | **<= 230 (hard gate)** | *verified* |
| `judy_van.ent` (`villefort_columbus__basic.app`) | *Phase 0 audit* | — | *A* | +70 | +20 | **<= 230 (hard gate)** | *verified* |

- **Build-Time Hard Budget Gate (`tools/build_allcars_patch_archive.ps1`)**: Compute `maxAppComps` for every patched `.ent` (including `panam_vehicle.ent` and `judy_van.ent`). Assert `maxAppComps + patchComps <= 230`. If any quest/special `.ent` ever exceeds `230` with the full 70-comp non-beater wheel set, fall back to an aero+ecu+lights-only patch on that specific `.ent` so all 31 aero/styling/double-wing components always fit safely `<= 230`.

---

## 2. CLK GTR Massive Rear Wing (`#7`) `>= +30 cm` Beyond Each Side

- **Fix (`tools/build_allcars_patch_archive.ps1`)**:
  1. Record `MinX` and `MaxX` from `body_01.mesh` bounding box alongside `MinY/MaxY/MinZ/MaxZ`.
  2. Resolve `$bodyWidthActual = MaxX - MinX` (clamped `[1.20, 3.20]`, fallback `$halfTrack * 2.0 + 0.16`).
  3. Unit `cb2079_spoiler_7` width is `1.936 m` (`ep_outer_x = 0.968`). Compute:
     - `$clkScaleX = [Math]::Round(($bodyWidthActual + 0.64) / 1.936, 4)`
     - `$clkScale  = @($clkScaleX, $widthScale, $widthScale)`
  4. Apply `$clkScale` to `cb2079_spoiler_7`, `cb2079_stack_wing_4` (stacked CLK GTR), and `cb2079_weld_rear_clk`.
  5. Guarantees **`+32.0 cm` past EACH fender** on every car (MaiMai `2.368 m`, Galena `2.418 m`, Hozuki `2.590 m`, Hella `2.764 m`), preserving 4-vert trapezoid endplates, zero X poke-through, and proportional chord/height.
  6. Round-trip assertion: `cb2079_spoiler_7.visualScale.X * 1.936 >= bodyWidthActual + 0.60` on every chassis.

---

## 3. Double Rear Wing Stack (`+20 cm .. +100 cm`) — Central Mono-Pylon Telescoping Architecture

- **Why Central Mono-Pylon (`X = 0.0`)**: `cb2079_stack_wing_1..3` use `$aeroScale = (ws, ws, ws)` while `cb2079_stack_wing_4` (CLK GTR) uses `$clkScale = (clkScaleX, ws, ws)`. Centering the telescoping mast strictly at **`X = 0.0`** guarantees `0.0 * ScaleX == 0.0` exact alignment across ALL 4 stacked wings and ALL 98+ cars, passing cleanly between outboard pylons of primary wings `#2..#5` and enveloping `#7`'s thin `22 mm` shark fin.
- **2-Stage Telescoping Geometry (Zero Floating, Zero Floorpan Poke-Through)**:
  - `cb2079_stack_sleeve.mesh`: heavy CNC billet/carbon outer box-sleeve (`X = 0.0`, `width = 0.068 m`, `depth = 0.11 m`) spanning `Z_local in [-0.48 m, +0.04 m]` with bolted top locking collar at `+0.04 m`.
  - `cb2079_stack_wing_1..4.mesh`:
    - Wing decks (`1=GT Carbon High`, `2=Swan-Neck Overhang`, `3=Cyber Split Aero`, `4=CLK GTR Massive Wing`) authored at `Z_local = +0.26 m` above component origin (all passing `add_spoiler_endplates` 4-vert trapezoid + zero X poke-through).
    - Twin angled billet V-gussets fanning from `(0, -0.08, +0.10)` up to `(+-0.44, -0.10, +0.25)` under the wing mainplane.
    - Inner cross-drilled telescoping mast (`X = 0.0`, `width = 0.048 m`, `depth = 0.088 m`) descending from `+0.24 m` down to **`Z_local = -0.56 m`**.
- **Runtime `SetLocalPosition` Law** (`h = Clamp(heightCm, 20, 100) * 0.01`, relative to cached initial `GetLocalPosition()`):
  - Upper wing: `Z_wing = baseZ + h` (`+0.20 m .. +1.00 m`; deck sits `+0.46 m .. +1.26 m` above trunk).
  - Mid-stage sleeve: `Z_sleeve = baseZ + ClampF(0.48 * h, 0.10, 0.46)`.
  - At `+20 cm`: sleeve `[-0.38, +0.14]`, inner mast `[-0.36, +0.44]` (max intrusion `-0.38 m`, never pokes below floorpan).
  - At `+100 cm`: sleeve `[-0.02, +0.50]`, inner mast `[+0.44, +1.24]` (`2 cm` planted in trunk + `6 cm` solid sleeve/mast overlap, zero floating).

---

## 4. Blender Asset Scripts & Shrinkwrap Hero Lore Cars

All custom meshes use `engine\materials\metal_base.remt` with explicit `small_white.xbm` / `small_flat_normal.xbm` textures and cleared `preloadLocalMaterialInstances = @()`, `preloadExternalMaterials = @()`.

### Script 1: `assets/car_mods/blender_scripts/build_aero_styling_pack.py`
1. **Stacked Upper Wings (`5` GLBs)**: `cb2079_stack_wing_1..4.glb`, `cb2079_stack_sleeve.glb`.
2. **`[WELDED]` Amateur Stick-Weld Meshes (`4` GLBs)**:
   - Materials: `weld_bead_slag` (lumpy oxidized grey metal), `weld_burn_halo` (dark scorched soot/blued halo), `weld_spatter_rust` (copper-brown slag & spatter BBs).
   - Procedural `add_terrible_weld_seam()`: wandering crooked paths (`+-6..12 mm`), inconsistent bubbling beads (`0.5x..2.1x`), pinhole porosity pits, 25–50 sprayed spatter droplets, and ragged burnt halos:
     - `cb2079_weld_front.glb` (splitter lip-to-bumper seam + crooked strut clevis welds).
     - `cb2079_weld_rear_lip.glb` (trunk-to-lip/Wicker-Bill seam matching `curve_y = 0.045*u^2` + rear rod clevises).
     - `cb2079_weld_rear_wing.glb` (pedestal baseplate welds + crooked vertical **inner wing-to-endplate weld seams** at `X = +-0.88`).
     - `cb2079_weld_rear_clk.glb` (CLK GTR twin pylon + shark-fin welds + wide messy **inner wing-to-endplate weld seams** at `X = +-0.942`, paired with `$clkScale`).
   - QA Render: `assets/car_mods/samples/aero_styling_welds.png`.
3. **`[XMAS LIGHTS]` Dollar-Store Meshes (`9` GLBs)**:
   - Materials: `xmas_wire_green` (dark green PVC), `xmas_duct_tape` (creased/wrinkly silver-gray cloth tape with displaced micro-folds & curled corners), `xmas_bulb_dead` (dark unlit smoked glass, zero emissive), `xmas_bulb_{red,green,blue,yellow}` (`EV 4.8-5.2`), `xmas_bulb_overdrive` (`EV 11.5` blown-out warm white).
   - `cb2079_xmas_front_{a,b}.glb`: lazily candy-cane wrapped around splitter lip & support rods + 6 wrinkly duct-tape strips.
   - `cb2079_xmas_lip_{a,b}.glb`: **FULL 360-DEGREE HORIZONTAL WRAP** around `cb2079_spoiler_6` Wicker Bill (`3` wavy horizontal loops crossing front face `+Y`, left edge `X < -0.89`, back face `-Y`, and right edge `X > +0.89`) + 8 crumpled duct-tape strips folded over the blade. Hard Python assertion verifies bulbs on all 4 perimeter sides!
   - `cb2079_xmas_wing_{a,b}.glb`: candy-cane helical wrap around wing mainplane & twin stanchions + 6 wrinkly duct-tape strips.
   - `cb2079_xmas_tail_{1,2,3}.glb`: 3 dangling segments (`0.32 m` each along `-Z`, pivot at `(0,0,0)`, total `~0.96 m` hanging almost to the ground), tangled green wire + mixed steady/dead/overdriven bulbs.
   - QA Render: `assets/car_mods/samples/aero_styling_xmas.png`.

### Script 2: `assets/car_mods/blender_scripts/build_hero_shrinkwrap_cords.py` + Hero Body Export
1. **Include Quest Lore `.ent`s in `build_allcars_patch_archive.ps1`**:
   - Explicitly unbundle/patch `base\quest\character_vehicles\panam_vehicle.ent` and `base\quest\character_vehicles\judy_van.ent` from `<GameDir>\archive\pc\content\basegame_4_gamedata.archive`.
2. **Export 8 Vanilla Hero `body_01.mesh` GLBs** to unique `%TEMP%\cb2079_hero_bodies_<pid>\` via `WolvenKit.CLI.exe export`:
   - `panam` (`v_standard3_thorton_mackinaw_nomad__ext01_body_01.mesh` — Panam's Warhorse)
   - `judy` (`v_standard25_villefort_columbus__ext01_body_01.mesh` — Judy's Van)
   - `hella` (`v_standard2_archer_hella__ext01_body_01.mesh` — Archer Hella)
   - `maimai` (`v_standard2_makigai_maimai__ext01_body_01.mesh` — Makigai MaiMai, 2-door: top-rear corner of `door_front_left_a`)
   - `galena` (`v_standard2_thorton_galena__ext01_body_01.mesh` — Thorton Galena)
   - `hozuki` (`v_standard2_mizutani_hozuki__ext01_body_01.mesh` — Mizutani Hozuki)
   - `javelina` (`v_sport2_quadra_type66_nomad__ext01_body_01.mesh` — Type-66 Javelina)
   - `rowley` (`v_sport2_quadra_type66__ext01_body_01.mesh` — Type-66 Jen Rowley)
3. **Blender `Shrinkwrap` Draping**:
   - Route a 48-point Bezier curve from the left rear-spoiler plug across trunk/bed-rail/rear quarter/C-pillar into the **top-right corner of the rear-left window** (`door_front_left` top corner on 2-door MaiMai / Type-66), with a 2 cm pinched tail tucking into the window gap.
   - Apply Blender **`Shrinkwrap` (`NEAREST_SURFACEPOINT`, `offset = 0.005 m`)**, evaluate/bake, pull 2–3 mid-span segments downward `-1.5..-3.5 cm` for sloppy sagging weight, mesh into `radius = 0.0055 m` safety-orange cord (`xmas_cord_orange`) + black plug (`xmas_plug_black`), and orient **4–5 wrinkly silver-gray duct-tape anchor rectangles** along BVH surface normals pinning the cord to the body.
   - Export `cb2079_xmas_cord_<hero>.glb` (8 bespoke hero meshes, mounted at `(0,0,0)` scale `(1,1,1)`) + `cb2079_xmas_cord_generic.glb` (mounted at `$lipSpoilerPos` / `$aeroScale` on all other ~90 cars).
   - QA Render: `assets/car_mods/samples/aero_hero_shrinkwrap_cords.png` (4x2 grid of all 8 hero cars).

---

## 5. REDscript Facts, Systems, Live Physics/Flicker & ECU UI

- `r6/scripts/Edgerunners2079/Edgerunners2079StateSystem.reds`:
  - Add 6 per-slot facts (`0..63`): `SlotFrontSplitterWelded`, `SlotFrontSplitterXmas`, `SlotRearSpoilerWelded`, `SlotRearSpoilerXmas`, `SlotDoubleWingStyle` (`0..4`), `SlotDoubleWingHeightCm` (`0 -> default 45`, clamped `20..100`).
  - Add `Cb2079QuestExemptions.IsHeroLoreModdableVehicle(recordID)` allowlisting Panam's Warhorse (`Vehicle.v_standard3_thorton_mackinaw_nomad_panam`, `Vehicle.panam_vehicle`) and Judy's Van (`Vehicle.v_standard25_villefort_columbus_judy_van`, `Vehicle.judy_van`) for ECU/hood access.
- `r6/scripts/Edgerunners2079/Edgerunners2079GarageTuningSystem.reds`:
  - Extend `Cb2079StreetTuneEntry` with all 6 fields + unified dual-tier `GetTune*` / `SetTune*` accessors.
  - Extend `VehicleComponent.Cb2079ApplyAeroParts(...)` & `ApplyAeroForVehicle(veh, slot)`: cache initial `GetLocalPosition()` per vehicle for `cb2079_stack_sleeve`, `cb2079_stack_wing_1..4`, and `cb2079_xmas_tail_1`; apply telescoping `SetLocalPosition`; toggle independent `[WELDED]` and `[XMAS LIGHTS]` overlays; guard `cb2079_xmas_light` inside `Cb2079EnforceIdleCustomLightsOff`.
- `r6/scripts/Edgerunners2079/Edgerunners2079DriftPhysicsSystem.reds` (`OnUnifiedTick`, 25 Hz / `0.04 s`, mounted & on-foot within `25 m`):
  - **Erratic Flicker Driver**: Chaotic LCG toggling `_b` bulb groups in stuttering `2-12 Hz` bursts, `0.15-0.60 s` brownout dropouts, and `0.08-0.25 s` extra-bright surges pulsing `cb2079_xmas_light` (`140..520` intensity, `0` during brownouts). Track `m_xmasFlickerToggleCount`.
  - **3-Segment Kinematic Pendulum (`cb2079_xmas_tail_1..3`)**: 2-DOF spring-damper `(pitch_i, roll_i)` per segment forced by `vFwd^2` aero drag, `aFwd` + NOS launch impulse, lateral drift `vRight`/`yawRate`, and high-speed flutter; chain FK (`L = 0.32 m`) with ground-clearance Z clamp via `SetLocalPosition` + `SetLocalOrientation` (or `SetLocalTransform`). Expose `GetXmasTailTipPitchDeg()`, `GetXmasFlickerToggleCount()`, `GetActiveDoubleWingZ()`.
- `r6/scripts/Edgerunners2079/Edgerunners2079EcuLaptopUI.reds` (Tab 2 `BODY`):
  - Popup 0: `[WELD]` / `[XMAS]` / `+STACK(+45cm)` badges on Front Splitter & Rear Spoiler summary rows.
  - Popup 12 (`FRONT SPLITTER`): independent `[WELDED]` (`48`) & `[XMAS LIGHTS]` (`49`) checkboxes.
  - Popup 13 (`REAR SPOILER`): independent `[WELDED]` (`50`) & `[XMAS LIGHTS]` (`51`) checkboxes, 5-button `STACKED UPPER WING` selector (`52`), and `+20..+100 cm` stepped height slider (`53/54`).

---

## 6. Phased Verification Plan

1. **Phase 0 (De-Risk Probe)**: Audit vanilla component counts of `panam_vehicle.ent` + `thorton_mackinaw_nomad.app` and `judy_van.ent` + `villefort_columbus__basic.app`; run live micro-probe confirming `IPlacedComponent.SetLocalPosition` / `SetLocalOrientation` visually mutates ArchiveXL `.ent`-patched components (`cb2079_spoiler_7`) in Patch 2.51.
2. **Phase 1 (Blender Assets + Visual QA)**: Run `build_aero_styling_pack.py` and `build_hero_shrinkwrap_cords.py` under `blender_headless_cpu`; pass all Python assertions (4-vert endplates, zero X poke-through, 360-degree Wicker Bill wrap, telescoping overlap/depth, Shrinkwrap proximity); visually inspect `aero_styling_welds.png`, `aero_styling_xmas.png`, `aero_hero_shrinkwrap_cords.png`.
3. **Phase 2 (Archive Builds + Hard Gates + Offline REDscript Verify)**: Run `build_car_mods_archive.ps1` and `build_allcars_patch_archive.ps1` under `wkit_export_import` (asserting **every chassis `.app+patch <= 230`**, **CLK GTR span `>= bodyWidthActual + 0.60 m`**, zero duplicate CRUIDs, all `isEnabled=0`, `LODMode=AlwaysVisible`) + `verify_2079.ps1 -RunNegativeCompileTest`.
4. **Phase 3 (Live GITL + Night/Day Visual QA under `gitl_live_test`)**:
   - **QA-1 (Hella at Night — Wicker Bill + BOTH `[WELDED]` & `[XMAS LIGHTS]`)**: Full 360-degree horizontal wrap, wrinkly duct tape, dead & extra-bright bulbs, sloppy trunk welds, Shrinkwrap orange cord into top-right of rear-left window, dangling 3-segment tail near asphalt.
   - **QA-2 (Hella / Alvarado — CLK GTR `+30 cm/side` + Stacked Double Wing `+20 cm` vs `+80 cm` + Welds)**: Verify `+30 cm/side` fender overhang, smooth telescoping lift with zero gap/floorpan poke-through, flush inner endplate welds.
   - **QA-3 (Hero Lore Cars — Panam's Warhorse & Judy's Van)**: Verify ECU access + Blender-`Shrinkwrap` orange cord hugging each chassis cleanly into the rear-left window corner.
   - **QA-4 (High-Speed / NOS Launch Action Shot + Telemetry)**: Prove 3-segment dangling tail whips visibly backward (`tipPitchDelta >= 35 deg`), erratic flicker toggled `>= 5` times, `0` crashes/errors, and remove `Edgerunners2079Dev` from CET `mods/` after PASS.
