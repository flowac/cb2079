# Cyberpunk 2079 — Master Plan: Scavenged Highway Guardrail Aero & Massive Front Plow Splitters

> **[COMPLETED HISTORICAL SPEC]** — Archived design record; for active vehicle visual architecture and fitment QA gates see [CAR_VISUAL_MOD_DESIGN.md](./CAR_VISUAL_MOD_DESIGN.md) and [TEST_MATRIX.md](./TEST_MATRIX.md).

*Persistent design specification queued as the follow-up expansion immediately after `docs/AERO_STYLING_DOUBLE_WING_PLAN.md`. Grounded in approved concept sheets (`guardrail_plow_previews.md`), user AASHTO M180 dimension directives, Patch 2.51 guardrails (`../cp-devkit/docs/REDENGINE_251_QUIRKS.md`), and live serialized `.app` component audits.*

---

## 1. Component Budget Audit & Hard `<= 230` Accounting (ALL 98+ Vehicles)

Patch 2.51 enforces a hard `256`-component ceiling (`Cyberpunk2077.exe+0x181043A`, `TStaticArray<IComponent*, 256>`). Every patched vehicle MUST stay strictly **`<= 230` `.app + AllCars patch`**.

### Audited Findings from Serialized `.app`s
Inspecting serialized Patch 2.51 `.app` JSONs (`cb2079_hella_stock.app`, `cb2079_hella_interceptor.app`, `cb2079_hozuki_rocket_ducktail.app`, `cb2079_maimai_touge_te37.app`, `cb2079_galena_rally_groupb.app`, `cb2079_trophy_app_*`) plus Phase 0 quest vehicle audits (`panam_vehicle.ent`, `judy_van.ent`) revealed two high-yield, zero-visual-regression trim sources:

1. **Shadow Proxy Consolidation (`castShadows = Always` Promotion)**:
   - Vanilla visible vehicle parts (`door_*_a`, `hood_a`, `trunk_a`, `bumper_f_01`, `tire_01_*_a`, `detachable_sensor_*`) have `castShadows = Never` / `castLocalShadows = Never` solely because CDPR paired them with separate `*_shadow` `entMeshComponent` proxies (`12` on Hella, `17` on Hozuki, `22` on Rebecca Type-66, `21` on Javelina).
   - **Zero-regression trim**: Removing non-body `*_shadow` proxy components AND flipping `castShadows = "Always"` + `castLocalShadows = "Always"` on their corresponding real visible meshes preserves (and improves) contact/directional shadows while freeing **4–11 slots** per heavy `.app`. Keep `body_shadow` intact.
2. **Literally Underground CDPR Orphan Props on Hella (`Z < -1.60 m`) + Duplicate Closed-Trunk Clutter**:
   - `archer_hella__basic.app` (`player_01`) contains two orphaned meshes buried over `1.6 m` underground (`decoset_trash_packaging_pile_b2544` at `Z = -1.68 m`, `t0_002_mm_armor__adam_smasher_pipe_l` at `Z = -1.61 m`) — stripping them saves **-2** with 0% visual difference.
   - Four redundant duplicate closed-trunk/under-dash micro-props (`bottle_disinfectant_f7172`, `box_ammo_a5445`, `large_fusebox_attachment_l0305`, `large_fusebox_attachment_l1727`) provide an additional **-4** safety margin on Hella while keeping V's visible cabin props (`bobble_head`, `w_club_2h__baseball_bat`, `military_case_i`, `weyland_bag`, `diving_bottle`) intact.

### New Component Budget (`+9` in `Edgerunners2079_AllCars.archive` — Full Dedicated Plow Styling!)
With the trims above, **every chassis** comfortably holds all **9** new components (including dedicated full-face V-plow welds & flickering Xmas lights for Concept Panel 3!):

| # | Component CName | Anchor Slot / Pos | Scale Rule | Purpose |
|---:|---|---|---|---|
| 1 | `cb2079_splitter_5` | `Base` / `$splitterPos` | `$railScale` (`+20 cm/side`) | Scavenged Highway Guardrail Front Splitter (wide AASHTO W-beam tucked low under bumper) |
| 2 | `cb2079_splitter_6` | `Base` / `$splitterPos` | `$plowScale` (concept fit) | Pro Carbon Front Plow (CLK GTR / Pikes Peak tall carbon air-dam + twin ducts + tie-rods) |
| 3 | `cb2079_splitter_7` | `Base` / `$splitterPos` | `$plowScale` (concept fit) | Scavenged Guardrail Front Plow (double-stacked V-angled W-beam snowplow + hazard lip) |
| 4 | `cb2079_spoiler_8` | `Base` / `$wingSpoilerPos` | `$railScale` (`+20 cm/side`) | Scavenged Highway Guardrail Rear Spoiler (tall W-beam wing + chunky uprights + 4-vert endplates) |
| 5 | `cb2079_spoiler_9` | `Base` / `$lipSpoilerPos` | `$railScale` (`+20 cm/side`) | Scavenged Guardrail Wicker Bill (wide cut-down corrugated W-beam lip + reflector tape) |
| 6 | `cb2079_stack_wing_5` | `Base` / `$wingSpoilerPos` | `$railScale` (`+20 cm/side`) | Stacked Guardrail Upper Wing (central mono-pylon `X=0`, `+20..+100 cm`, enables Panel 04 combo) |
| 7 | `cb2079_weld_plow` | `Base` / `$splitterPos` | `$plowScale` | Dedicated tall V-plow welds (center V-apex seam, 4 vertical stiffener ribs, tall inner endplate seams) |
| 8 | `cb2079_xmas_plow_a` | `Base` / `$splitterPos` | `$plowScale` | Dedicated full-face V-plow green wire, wrinkly silver-gray duct tape, dead & steady bulbs |
| 9 | `cb2079_xmas_plow_b` | `Base` / `$splitterPos` | `$plowScale` | Dedicated full-face V-plow erratic flickering & overdriven `EV=11.5` bulb subset |

*Total `AllCars` patch sizes after this expansion:*
- **Beaters** (`MaiMai`, `Galena`, `Hella`, `Hozuki`): `11` original aero + `20` Chaos Aero/Double Wing + `9` Guardrail/Plow = **`40` components**.
- **4-Wheel Non-Beaters (w/ brakes)**: `70` original + `20` Chaos + `9` Guardrail/Plow = **`99` components**.
- **6-Wheel Non-Beaters (w/ 6 brakes, e.g., Alvarado)**: `96` original + `20` Chaos + `9` Guardrail/Plow = **`125` components**.

### Exact Component Accounting Table (`.app + AllCars patch <= 230`)
| Chassis / `.app` | Base `.app` (pre-Chaos) | Cumulative Trims (`build_car_mods_archive.ps1`) | Trimmed `.app` | Full `AllCars` Patch | Final `.app + patch` | Margin vs `230` |
|---|---:|---|---:|---:|---:|---:|
| `cb2079_hella_*.app` (5 custom) | 210 | `-8 tshad`, `-11 shadow proxies` (`castShadows=Always`), `-2 Z<-1.6m orphans`, `-4 dup trunk clutter` | **185** | +40 | **225** | **+5** |
| `cb2079_hella_stock.app` | 202 | `-11 shadow proxies` (`castShadows=Always`), `-2 Z<-1.6m orphans`, `-4 dup trunk clutter` | **185** | +40 | **225** | **+5** |
| `cb2079_hozuki_*.app` (5 custom) | 195 | `-8 tshad`, `-4 tire shadow proxies` (`castShadows=Always`) | **183** | +40 | **223** | **+7** |
| `cb2079_maimai_*.app` | 172 | `0` | **172** | +40 | **212** | **+18** |
| `cb2079_galena_*.app` | 170 | `-8 tshad` | **162** | +40 | **202** | **+28** |
| `cb2079_trophy_app_type66_rebecca.app` | 138 | `-7` (dedupe ecu+6 lights), `-10 shadow proxies` (`4` tire + `6` sensor, `castShadows=Always`) | **121** | +99 | **220** | **+10** |
| `cb2079_trophy_app_type66_javelina.app` | 126 | `-7` (dedupe ecu+6 lights), `-10 shadow proxies` (`4` tire + `6` sensor, `castShadows=Always`) | **109** | +99 | **208** | **+22** |
| `cb2079_trophy_app_alvarado_ozob.app` (6wF) | 104 | `-7` (dedupe ecu+6 lights) | **97** | +125 | **222** | **+8** |
| `cb2079_trophy_app_type66_rowley.app` | 98 | `-7` (dedupe ecu+6 lights) | **91** | +99 | **190** | **+40** |
| `panam_vehicle.ent` (`thorton_mackinaw_nomad.app`) | 93 | `0` | **93** | +99 | **192** | **+38** |
| `judy_van.ent` (`villefort_columbus__basic.app` / `judys_van`) | 90 | `0` | **90** | +99 | **189** | **+41** |
| `judy_van.ent` (`villefort_columbus__basic.app` / `growl_fm` max) | 124 | `0` | **124** | +99 | **223** | **+7** |

### Universal 2-Tier Safety Valve for All ~98 Vanilla Cars (`build_allcars_patch_archive.ps1`)
In case any non-trophy vanilla `.app` (e.g., an heavily accessorized Militech/Nomad 6-wheeler with `maxAppComps > 105`, or a 4-wheeler with `maxAppComps > 131`) would exceed `230` under the full non-beater wheel+aero patch:
- **Tier 0 (Default)**: Inject full patch (`40` aero/styling + `7` ecu/lights + `52`/`78` wheels/sidewalls/spinners).
- **Tier 1 (Automatic Fallback ONLY if `maxAppComps + fullPatch > 230`)**: First drop `cb2079_spinner_*` (`-8`/`-12`), then if still `> 230`, drop `cb2079_rim_*` (`-32`/`-48`) so **all `40` aero/guardrail/plow/double-wing/welded/xmas components + ECU + 6 lights (`47` comps) ALWAYS fit cleanly `<= 230`** on 100% of chassis.
- **Hard Build Gate**: Round-trip verification in `build_allcars_patch_archive.ps1` logs all hero + top-10 heaviest chassis (and any Tier-1 fallback cars) and throws a hard error if ANY chassis has `maxAppComps + patchComps > 230`.

---

## 2. Scaling Rules & AASHTO M180 Dimension Specification

### Real-Body-Width Scale Formulas (`tools/build_allcars_patch_archive.ps1`)
Using `MinX`/`MaxX` already extracted from `body_01.mesh` (`$bodyWidthActual = Clamp(MaxX - MinX, 1.20, 3.20)`):

1. **`$railScale` — Wide & Chunky Non-Plow Guardrails (`cb2079_splitter_5`, `cb2079_spoiler_8`, `cb2079_spoiler_9`, `cb2079_stack_wing_5`)**:
   - All 4 unit meshes share exact outer unit width **`1.934 m`** (`span_half = 0.967 m` on raw rails `#5`/`#9`; `span_half = 0.945 m` + endplates at `x_center = 0.956 m, thickness = 0.022 m -> ep_outer_x = 0.967 m` on wings `#8`/`stack #5`).
   - Compute:
     - `$railScaleX = [Math]::Round(($bodyWidthActual + 0.40) / 1.934, 4)`
     - `$railScale  = @($railScaleX, $widthScale, $widthScale)`
   - **Result**: Bold **`+20.0 cm` overhanging highway barrier ends past EACH fender** on every car (MaiMai `2.128 m`, Galena `2.178 m`, Hozuki `2.350 m`, Hella `2.524 m`), matching real stolen AASHTO M180 highway rail width while keeping height/chord proportional (`Y/Z = widthScale`).
   - Round-trip assertion: `visualScale.X * 1.934 >= bodyWidthActual + 0.34` (`>= +17 cm/side`) on all 4 non-plow Guardrail pieces across every chassis.

2. **`$plowScale` — Concept-Exact Front Plows (`cb2079_splitter_6`, `cb2079_splitter_7`, `cb2079_weld_plow`, `cb2079_xmas_plow_{a,b}`)**:
   - **Do NOT over-widen or enlarge beyond concept art!** Unit width is **`1.920 m`** (`ep_outer_x = 0.960 m`).
   - Compute:
     - `$plowScaleX = [Math]::Round(($bodyWidthActual + 0.14) / 1.920, 4)` (exact `+7.0 cm/side` tight wrap right outside front fenders, matching Concept Sheet 2 Panels 1–3!).
     - `$plowScale  = @($plowScaleX, $widthScale, $widthScale)`
   - Guarantees identical proportions across narrow cars (MaiMai) and wide sedans/muscles (Hella, Type-66) without dwarfing the front fascia.

---

## 3. Blender Procedural Geometry & Materials (`assets/car_mods/blender_scripts/build_guardrail_plow_pack.py`)

All meshes use `engine\materials\metal_base.remt` with explicit `small_white.xbm` / `small_flat_normal.xbm` textures and cleared `preloadLocalMaterialInstances = @()`, `preloadExternalMaterials = @()`.

### Shared Materials
- `rail_galvanized_steel`: weathered dull galvanized zinc-steel (`RGB=(0.44, 0.46, 0.47)`, `Metallic=0.76`, `Roughness=0.50`)
- `rail_rust_steel`: dark oxidized structural upright / bracket / stiffener steel (`RGB=(0.19, 0.14, 0.11)`, `Metallic=0.62`, `Roughness=0.68`)
- `rail_hazard_yellow`: scuffed highway hazard amber-yellow (`RGB=(0.86, 0.62, 0.04)`, `Metallic=0.06`, `Roughness=0.46`)
- `rail_hazard_black`: scuffed hazard stripe charcoal (`RGB=(0.032, 0.034, 0.038)`, `Metallic=0.08`, `Roughness=0.58`)
- `rail_reflector_orange`: weathered highway orange-amber retroreflector tape (`RGB=(0.92, 0.34, 0.02)`, `Metallic=0.14`, `Roughness=0.28`, subtle `EmissiveColor=(255, 110, 12)`, `EmissiveEV=0.6`)
- `plow_carbon`: matte motorsport carbon weave (`RGB=(0.032, 0.034, 0.040)`, `Metallic=0.15`, `Roughness=0.38`)
- `plow_stainless`: polished stainless steel tie-rod turnbuckles (`RGB=(0.74, 0.77, 0.80)`, `Metallic=0.95`, `Roughness=0.16`)
- Reuse exact `weld_*` and `xmas_*` material definitions from `build_aero_styling_pack.py` on `cb2079_weld_plow` and `cb2079_xmas_plow_{a,b}`.

### Reusable Procedural W-Beam Generator (`add_w_beam_profile`)
Generates an authentic thickened (`4.5 mm` wall) AASHTO M180 corrugated W-beam cross-section (`14`-point double-sided spline loft along `X`):
- **Cross-section shape**: rolled lower edge flange -> lower convex crest (`+depth`) -> deep central concave valley (`0.0`) -> upper convex crest (`+depth`) -> rolled upper edge flange.
- **Wave depth**: authentic **`8.3 cm` (`0.083 m`)** crest-to-valley corrugation!
- **Punched Splice Hardware**: `8` oval recessed punch-slot bolt holes + domed hex carriage bolts clustered at each raw rail end (`|x| = 0.86..0.95`) and across a center overlap splice plate (`x = 0.0`), plus subtle geometric edge dents/scuffs.
- **Hazard Stripes**: geometric angled alternating `rail_hazard_yellow` / `rail_hazard_black` stripe bands inset `0.5 mm` flush onto the lower/outer W-beam valley & lip surfaces (zero z-fighting, zero external texture deps!).

### 9 Output GLBs (`%TEMP%\cb2079_blender_work\glb\`)
1. **`cb2079_splitter_5.glb` (Guardrail Front Splitter — Wide & Chunky)**:
   - Full-width overhanging W-beam (`span_half = 0.967 m`, **`22.0 cm` (`0.220 m`)** W-beam face width, **`8.3 cm`** wave depth), tucked low and nearly flat/shallow-raked (`-16 deg` pitch, sitting cleanly beneath bumper chin `Z in [-0.03, +0.13 m]`, `Y in [-0.04, +0.23 m]`) so it reads as a low chin splitter with unmistakable deep W-beam corrugation and raw punched splice-slot ends poking `+20 cm/side`.
   - Alternating yellow/black diagonal hazard chevrons on outer left/right thirds (`|x| in [0.36, 0.86]`).
   - Twin chunky rusty steel mounting struts (`X = ±0.42 m`) tying back to bumper chin + 2 upper angle-iron braces (`Z` up to `+0.22 m`).
2. **`cb2079_spoiler_8.glb` (Guardrail Rear Spoiler — Wide & Chunky)**:
   - Authentic full-height **`29.5 cm` (`0.295 m`)** W-beam barrier (`span_half = 0.945 m`, **`8.3 cm`** wave depth), tilted at **`aoa_deg = -16.0 deg`** (negative `-X` pitch = downforce!), centered at `z_center = 0.29 m, y_center = -0.10 m` (matching `cb2079_xmas_wing_{a,b}` envelope!).
   - Twin chunky rusted box-steel uprights at `X = ±0.41 m` (under `$railScaleX ≈ 1.18 * ws`, lands right near `±0.48 * ws` to align with `cb2079_weld_rear_wing` trunk baseplate welds!) + heavy welded baseplates.
   - **Strictly 4-vertex flat trapezoid steel endplates** (`x_center = 0.956 m, thickness_x = 0.022 m -> ep_outer_x = 0.967 m`), validated by `add_spoiler_endplates()` (4-vert + zero X poke-through assertion!).
3. **`cb2079_spoiler_9.glb` (Guardrail Wicker Bill — Wide & Chunky)**:
   - Cut-down overhanging corrugated W-beam lip (`span_half = 0.967 m`, **`22.5 cm` (`0.225 m`)** tall, **`8.3 cm`** wave depth, raked `-30 deg` backward matching `cb2079_spoiler_6` Wicker Bill `Y/Z` plane so `cb2079_weld_rear_lip` & `cb2079_xmas_lip_{a,b}` wrap cleanly!).
   - Full-span rusted angle-iron trunk weld bracket along `Z = 0.0..0.03 m`, punched oval splice slots at both raw overhanging ends, and twin weathered `rail_reflector_orange` / `rail_hazard_yellow` highway reflector strips tucked inside the central concave valley.
4. **`cb2079_stack_wing_5.glb` (Stacked Guardrail Upper Wing — Wide & Chunky)**:
   - Identical **`29.5 cm` tall / `8.3 cm` deep** W-beam barrier (`span_half = 0.945 m`) + **4-vertex trapezoid steel endplates** (`ep_outer_x = 0.967 m`) authored at `Z_local = +0.26 m` above origin.
   - Mounted on the exact shared **central mono-pylon telescoping inner mast (`X = 0.0`, `Z in [-0.56, +0.24 m]`)** + twin angled rusty steel V-gussets fanning from `(0, -0.08, +0.10)` to `(±0.42, -0.10, +0.25)` — guaranteed `0.000 mm` coaxial fit inside `cb2079_stack_sleeve` across `+20..+100 cm`!
5. **`cb2079_splitter_6.glb` (Pro Carbon Front Plow — Concept Proportions)**:
   - Deep ground-hugging flat carbon floor blade (`X in [-0.94, +0.94]`, `Y in [-0.18, +0.40 m]`, `Z in [-0.025, 0.000 m]`).
   - Tall curved motorsport carbon air-dam dam wall (`Z in [0.00, +0.34 m]`) with **twin recessed corner brake/radiator intake ducts** (`X = ±0.48 m`) and sculpted central splitter tunnel.
   - **Tall strictly 4-vertex flat trapezoid carbon endplates** (`x_center = 0.950 m, thickness_x = 0.020 m -> ep_outer_x = 0.960 m`, `Z in [-0.025, +0.36 m]`), validated by 4-vert + zero X poke-through assertion.
   - Twin polished `plow_stainless` tie-rod turnbuckles (`X = ±0.42 m`) angling from `(Y=+0.34, Z=0.0)` to `(Y=+0.06, Z=+0.30)` with clevis brackets.
6. **`cb2079_splitter_7.glb` (Scavenged Guardrail Front Plow — Concept Proportions)**:
   - **Double-stacked V-angled highway W-beam snowplow**: two stacked corrugated galvanized W-beam tiers (lower tier `Z in [0.055, 0.215 m]`, upper tier `Z in [0.205, 0.365 m]`, `7.5 cm` wave depth), angled in a bold **`16 deg` forward-pointing V-chevron** peaking at `(X=0, Y=+0.39 m)` and sweeping back to `(X=±0.93, Y=+0.13 m)`.
   - Heavy welded lower steel scraper lip (`Z in [-0.025, +0.055 m]`) following the V-chevron with alternating scuffed `rail_hazard_yellow` / `rail_hazard_black` diagonal stripes.
   - **4 vertical rusty steel stiffener straps** (`X = ±0.18, ±0.58 m`) + center V-apex reinforcement gusset + bolt heads + twin heavy diagonal rear frame braces (`Y` back to `-0.16 m`).
   - **Tall strictly 4-vertex flat trapezoid weathered steel slab endplates** (`x_center = 0.950 m, thickness_x = 0.020 m -> ep_outer_x = 0.960 m`, `Z in [-0.025, +0.38 m]`), validated by 4-vert + zero X poke-through assertion.
7. **`cb2079_weld_plow.glb` (Dedicated Tall V-Plow Welds)**:
   - Crooked bubbling amateur stick-weld beads + porosity pits + spatter BBs + scorched burn halos running vertically down the **V-apex center seam**, along all **4 vertical stiffener rib edges**, along the **lower lip-to-beam seam**, and down both **tall inner endplate seams** (`X = ±0.936 m`).
8. **`cb2079_xmas_plow_a.glb` & `cb2079_xmas_plow_b.glb` (Dedicated Full-Face V-Plow Xmas Lights)**:
   - Mirrors Concept Sheet 2 Panel 3: two sloppy zigzagging dark-green light strands draped across the **full tall V-angled double W-beam face** (`Z ≈ 0.12 m` and `Z ≈ 0.28 m`, following the `16 deg` V-chevron from `X = -0.92` to `+0.92`) plus a third lower-lip loop, pinned with **8 wrinkly silver-gray duct-tape strips** folded vertically over the stiffeners and upper/lower edges.
   - `_a`: green wire + wrinkly duct tape + dark dead glass bulbs + steady bulbs.
   - `_b`: erratic flickering multicolor + overdriven `EV=11.5` bulb subset (driven automatically by the existing chaotic LCG flicker tick!).

### Mandatory Blender Visual QA Renders (`< 2 MB` each, inspected via `read_file`)
1. `assets/car_mods/samples/guardrail_aero_pack.png` — 2x2 grid: Guardrail Splitter `#5` (low/wide), Guardrail Spoiler `#8` (wide + 4-vert endplates), Guardrail Wicker Bill `#9` (wide + reflector tape), and Stacked Guardrail Wing `#5` on mono-pylon (all shown alongside Hella width reference markers confirming `+20 cm/side` overhang!).
2. `assets/car_mods/samples/front_plow_aero_pack.png` — 3-panel hero comparison matching Concept Sheet 2: (1) Pro Carbon Front Plow `#6`, (2) Scavenged Guardrail Front Plow `#7`, (3) Guardrail Front Plow `#7` + `cb2079_weld_plow` + `cb2079_xmas_plow_{a,b}`.

---

## 4. REDscript & ECU UI Integration

### Target Files & Slot Index Extensions
1. **`r6/scripts/Edgerunners2079/Edgerunners2079StateSystem.reds`**:
   - Widen clamps only (zero new quest facts needed!):
     - `FrontSplitter`: `0..4` -> **`0..7`** (`5=GUARDRAIL SPLITTER`, `6=PRO CARBON PLOW`, `7=GUARDRAIL FRONT PLOW`)
     - `RearSpoiler`: `0..7` -> **`0..9`** (`8=GUARDRAIL SPOILER`, `9=GUARDRAIL WICKER BILL`)
     - `DoubleWingStyle`: `0..4` -> **`0..5`** (`5=GUARDRAIL WING`)
2. **`r6/scripts/Edgerunners2079/Edgerunners2079GarageTuningSystem.reds`**:
   - Update display names (`GetFrontSplitterDisplayName`, `GetRearSpoilerDisplayName`, `GetDoubleWingDisplayName`) and clamp ranges (`0..7`, `0..9`, `0..5`).
   - Update `VehicleComponent.Cb2079ApplyAeroParts(...)`:
     - Loop splitters `1..7`, spoilers `1..9`, stacked wings `1..5`.
     - **Front Styling Dispatch**:
       - If `splitter in 1..5`: route Front `[WELDED]` -> `cb2079_weld_front`, Front `[XMAS]` -> `cb2079_xmas_front_{a,b}` (and force `weld_plow` / `xmas_plow_{a,b}` OFF).
       - If `splitter in 6..7` (Massive Front Plows): route Front `[WELDED]` -> **`cb2079_weld_plow`**, Front `[XMAS]` -> **`cb2079_xmas_plow_{a,b}`** (and force `weld_front` / `xmas_front_{a,b}` OFF).
     - **Rear Styling & Panel 04 "Festive Guardrail Combo" Dispatch**:
       - Rear `[WELDED]`: `weld_rear_lip` when `spoiler in {1, 6, 9}`; `weld_rear_wing` when `spoiler in {2, 3, 4, 5, 8}`; `weld_rear_clk` when `spoiler == 7 || dblWing == 4`.
       - Rear `[XMAS]`:
         - `xmas_lip_{a,b}` ON when `spoiler in {1, 6, 9}`.
         - `xmas_wing_{a,b}` ON at base height (`baseZ`) when `spoiler in {2, 3, 4, 5, 7, 8}`; OR lifted via `SetLocalPosition(baseZ + h)` onto the **stacked upper wing** when `(spoiler == 0 || spoiler in {1, 6, 9}) && dblWing > 0` — making **Panel 04 (`#9` Guardrail Wicker Bill + Stacked `#5` Guardrail Wing + Welded + Xmas Lights)** glow on BOTH lower lip and upper guardrail wing at **0 extra components**!
         - `cb2079_xmas_cord`, `cb2079_xmas_tail_1..3`, and `cb2079_xmas_light` ON whenever Rear `[XMAS]` is active with any primary or stacked rear aero.
3. **`r6/scripts/Edgerunners2079/Edgerunners2079DriftPhysicsSystem.reds`**:
   - In the chaotic Xmas flicker driver inside `OnUnifiedTick`, toggle `cb2079_xmas_plow_b` alongside `cb2079_xmas_front_b` whenever Front Plow (`splitter in 6..7`) + Front `[XMAS]` is active!
4. **`r6/scripts/Edgerunners2079/Edgerunners2079EcuLaptopUI.reds` (Tab 2 `BODY`, `680x880`, toast `y=836`)**:
   - **Zero new `actionType` IDs needed** — widen `case 46` (`0..7`), `case 47` (`0..9`), `case 52` (`0..5`).
   - **Popup 12 (`FRONT SPLITTER`)**: Upgrade to a clean **2-column x 4-row grid** (`spK = 0..7`, `y = 164..372`), followed by `[WELDED]` (`48`) & `[XMAS LIGHTS]` (`49`) checkboxes (`y = 422..466`).
   - **Popup 13 (`REAR SPOILER`)**: Upgrade to a clean **2-column x 5-row grid** (`slK = 0..9`, `y = 160..394`), followed by `[WELDED]` (`50`) & `[XMAS LIGHTS]` (`51`) checkboxes (`y = 434..476`), **6** horizontal `STACKED UPPER WING` pills (`NONE | GT HIGH | SWAN | SPLIT | CLK GTR | RAIL`, `y = 518..556`), and `+20..+100 cm` height slider (`y = 598..638`, `198 px` above toast).

---

## 5. Archive Builder Changes (`tools/build_car_mods_archive.ps1` & `tools/build_allcars_patch_archive.ps1`)

1. **`tools/build_car_mods_archive.ps1`**:
   - Apply the audited zero-regression trims:
     - Hella (stock + 5 custom): strip `11` non-body `*_shadow` proxies (flipping `castShadows = "Always"`, `castLocalShadows = "Always"` on corresponding visible meshes), strip `2` underground orphan props (`decoset_trash_packaging_pile_b2544`, `t0_002_mm_armor__adam_smasher_pipe_l`), strip `4` duplicate trunk clutter props (`bottle_disinfectant_f7172`, `box_ammo_a5445`, `large_fusebox_attachment_l0305`, `large_fusebox_attachment_l1727`).
     - Hozuki (stock + 5 custom): strip `4` vanilla `tire_01_*_a_shadow` proxies (promoting `castShadows = "Always"` on `tire_01_*_a`).
     - Trophy Type-66 Rebecca & Javelina: strip `10` shadow proxies (`4` tire + `6` `detachable_sensor_{l,r}_01..03_shadow`, promoting `castShadows = "Always"` on visible counterparts).
   - Import, material-patch (`metal_base.remt`, `preload = @()`), and pack all `9` new GLBs into `base\vehicles\cb2079\aero\`.
2. **`tools/build_allcars_patch_archive.ps1`**:
   - Compute `$railScale` (`+20 cm/side`) and `$plowScale` (`+7 cm/side` concept fit) per chassis from real `body_01.mesh` `MinX`/`MaxX`.
   - Inject all `9` new components (`isEnabled = 0`, `LODMode = AlwaysVisible`, `forceLODLevel = 0`, `autoHideDistance >= 80`, unique CRUIDs).
   - Enforce the **2-Tier Safety Valve** + **hard build-time round-trip gate**:
     - `maxAppComps + patchComps <= 230` on **100% of patched chassis** (all 98+ vehicles including Hella `225`, Hozuki `223`, Rebecca `220`, Alvarado `222`, Panam `192`, Judy `189`/`223`).
     - `$railScaleX * 1.934 >= bodyWidthActual + 0.34` on all 4 non-plow Guardrail pieces.
     - Zero duplicate CRUIDs across entire archive.

---

## 6. Phased Verification & Live GITL Visual QA Checklist (`@verify`)

1. **Phase 1 (Blender Procedural Build & Visual QA)**:
   - Run `blender --background --python-exit-code 1 --python assets/car_mods/blender_scripts/build_guardrail_plow_pack.py` via `cp_lock.ps1 run -LockProfile blender_headless_cpu`.
   - Pass all Python assertions: AASHTO M180 wave depth `>= 0.075 m`, strict 4-vert trapezoid endplates + zero X poke-through on `#8`, `stack #5`, `#6`, `#7`, and central mono-pylon `X = 0` telescoping overlap on `cb2079_stack_wing_5`.
   - Visually inspect `assets/car_mods/samples/guardrail_aero_pack.png` and `assets/car_mods/samples/front_plow_aero_pack.png` via `read_file`.
2. **Phase 2 (Archive Builds + Hard `<= 230` Gate + Offline REDscript Verify)**:
   - Run `tools/build_car_mods_archive.ps1` and `tools/build_allcars_patch_archive.ps1` via `cp_lock.ps1 run -LockProfile wkit_export_import -MaxRunSeconds 1500`.
   - Verify printed budget table shows **every chassis `<= 230`** (including Hella `<= 225`, Hozuki `<= 223`, Rebecca `<= 220`, Alvarado `<= 222`, Panam `<= 192`, Judy `<= 223`), zero shadow regression flags, and `$railScale` overhang assertion PASS.
   - Run `tools/verify_2079.ps1 -RunNegativeCompileTest` (strict 7-bit ASCII PS5.1, `0` warnings / `0` errors).
3. **Phase 3 (Live GITL + Night/Day Screenshot QA via `cp_lock.ps1 run -LockProfile gitl_live_test`)**:
   - Deploy via `tools/deploy_to_gamedir.ps1` (under lock) and run live scenario `guardrail_plow_aero_e2e` (with `requireCapture = true`), visually inspecting EVERY screenshot via `read_file`:
     - **GP-1 (Day Front 3/4 — Hella)**: `cb2079_splitter_5` (Guardrail Front Splitter) confirming wide `+20 cm/side` overhanging W-beam tucked low under bumper with hazard chevrons + real shadows on car/ground (verifying zero shadow loss from shadow-proxy consolidation!).
     - **GP-2 (Day Front 3/4 — Hella)**: `cb2079_splitter_6` (Pro Carbon Front Plow) vs `cb2079_splitter_7` (Guardrail Front Plow) confirming exact concept-art proportions, 4-vert trapezoid endplates, and zero over-widening.
     - **GP-3 (Night Front 3/4 — Hella)**: `cb2079_splitter_7` (Guardrail Front Plow) + BOTH `[WELDED]` (`cb2079_weld_plow`) & `[XMAS LIGHTS]` (`cb2079_xmas_plow_{a,b}`), confirming full-face V-plow flickering lights + wrinkly gray duct tape + weld seams matching Concept Panel 3.
     - **GP-4 (Night Rear 3/4 — Hella "Festive Guardrail Combo", Panel 04)**: `cb2079_spoiler_9` (Guardrail Wicker Bill) + `cb2079_stack_wing_5` (Stacked Guardrail Wing at `+55 cm`) + BOTH `[WELDED]` & `[XMAS LIGHTS]`, confirming wide `+20 cm/side` overhanging W-beams, festive lights glowing on both lower lip & lifted upper guardrail wing, Blender-Shrinkwrap orange extension cord into top-right of rear-left window, and live dangling 3-segment tail.
     - **GP-5 (ECU Tab 2 UI Screenshot)**: Confirm Popup 12 (2x4 splitter grid + checkboxes) and Popup 13 (2x5 spoiler grid + checkboxes + 6 stacked wing pills + `+20..+100 cm` slider) render cleanly with zero overlap above toast.
     - **GP-6 (Logs & Cleanup)**: `0` crashes/errors in game/RED4ext/REDscript logs; remove `Edgerunners2079Dev` from CET `mods/` after PASS.
