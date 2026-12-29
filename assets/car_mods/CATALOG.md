# Cyberpunk 2079 — Car Visual Mod Options Catalog

Defines the modular visual parts authored in Blender MCP + WolvenKit CLI for V's Apartment Browser (`NETdir://2079garage.nc`) and Pit-Stop Garage. All geometry must be 100% vanilla-derived + scratch parametric `bpy` (zero third-party assets).

---

## 1. Directory Layout & Paths

| Purpose | Path | Committed to Git? |
| :--- | :--- | :--- |
| Visual options spec & part registry | `assets/car_mods/CATALOG.md` | Yes |
| Reference & rendered turnaround sample pics | `assets/car_mods/samples/` | Yes (PNGs only, keep `< 2 MB` each) |
| Reproducible parametric `bpy` scripts | `assets/car_mods/blender_scripts/` | Yes |
| Final packed CP2077 mod archive + ArchiveXL manifest | `archive/pc/mod/` (`Edgerunners2079_CarMods.archive`, `.xl`) | Yes (when verified) |
| Temp / scratch work (donors, `.blend`, `.glb`, CR2W JSON) | `%TEMP%\cb2079_blender_work\` (or `assets/car_mods/_tmp/`) | **NO** (gitignored) |

---

## 2. Reusable Wheel Pack (`wheels_*`)

Shared across all 4 beaters (scaled per chassis wheel radius/width; spin axis local `X`, forward `+Y`, brake caliper stays on non-spinning hub, L/R mirrored cleanly):

| Option ID | Name | Style Notes | Target Material Slots |
| :--- | :--- | :--- | :--- |
| `wheel_01_te37` | **Kusanagi 5-Spoke (TE37)** | Concave 5-spoke tuner, deep lip, exposed lug nuts | Anodized bronze / satin black barrel + vanilla tire |
| `wheel_02_mesh` | **Carbon Deep-Dish Mesh** | Multi-piece stepped lip, 16-spoke cross-mesh, center lock nut | Gold center + polished chrome lip + vanilla tire |
| `wheel_03_tuner10` | **Arasaka 10-Spoke Forged** | Thin split-10-spoke lightweight track rim | Gunmetal forged alloy + red rim stripe |
| `wheel_04_turbofan` | **Night City Aero Turbofan** | 80s/2079 directional aero disc cover with fin cutouts | Matte carbon disc + neon accent ring |

---

## 3. Per-Beater Aero Kits & Spoilers

Each beater supports **independent mix-and-match** via named `entMeshComponent` visibility toggles (`cb2079_<chassis>_<slot>_<variant>`), or grouped `.app` bodykit variants for v1 pilot:

### Slot 1 — Makigai MaiMai P126 (`maimai` — Pilot Chassis)
- **Spoilers (`cb2079_maimai_spoiler_*`)**:
  - `01_ducktail`: Bolted rear hatch ducktail lip (binds to hatch/trunk).
  - `02_gt_wing`: Tall chassis-mounted dual-upright carbon GT wing with endplates.
  - `03_bosozoku_biplane`: Aggressive dual-deck cyberpunk time-attack wing.
- **Aero Bumpers / Widebody (`cb2079_maimai_aero_*`)**:
  - `01_street_lip`: Carbon front chin splitter + side skirt blades + rear diffuser fins.
  - `02_touge_widebody`: Riveted overfenders (+65mm track width) + deep front lip + dive-plane canards + side skirts + aggressive rear diffuser.
  - `03_time_attack`: Full widebody + front bumper aero vents + roof scoop + twin rear exhaust tips.

### Slot 2 — Thorton Galena G240 (`galena` — AWD Rally Sleeper)
- **Spoilers**: `01_rally_box` (Group-B hatch wing), `02_gt_wing`, `03_roof_spoiler`.
- **Aero / Widebody**: `01_rally_flares` (boxy Group-B fender arches + mudflaps + front light pod), `02_street_splitter`, `03_widebody_tarmac`.

### Slot 3 — Archer Hella EC-D (`hella` — Heavy Pursuit Cruiser)
- **Spoilers**: `01_nascar_lip` (low trunk spoiler), `02_gt_wing`, `03_louvers` (rear window louvers + trunk lip).
- **Aero / Widebody**: `01_interceptor_bar` (heavy pursuit push-bar + chin splitter), `02_street_skirt`, `03_widebody_muscle` (flared arches + hood scoop + twin side-exit exhausts).

### Slot 4 — Mizutani Hozuki (`hozuki` — JDM Touge Drift Tuner)
- **Spoilers**: `01_ducktail`, `02_gt_wing`, `03_chassis_wing` (rear-bumper-mounted chassis GT wing).
- **Aero / Widebody**: `01_drift_lip` (low JDM front lip + side skirts + rear spats), `02_rocket_widebody` (riveted widebody + canards + vented hood), `03_cyber_touge` (widebody + diffuser + roof scoop).

---

## 4. Mandatory Patch 2.51 Export & Packing Gate

1. **Coordinate & Geometry Hygiene**: `+Y` = Front, `-Y` = Back, `+Z` = Up; `<= 2` UV layers (`UVMap`, `UVMap_1`); clean bevels + weighted normals; check wheel-arch clearance at `±30°` steering lock and `+10cm` suspension compression.
2. **Material & CrystalCoat Compatibility**: Assign the donor car's paint material slot to painted widebody flares/skirts (so V's Apartment Browser CrystalCoat recolors them with the body); use carbon-fiber / satin black / metallic materials for splitters, diffusers, GT wings, and rims.
3. **Patch 2.51 CR2W Crash Guards**:
   - Clear `preloadLocalMaterialInstances = @()` and `preloadExternalMaterials = @()` on every modified/imported `.mesh` (prevents `Cyberpunk2077.exe+0xDA3207` OOB crash).
   - Set `LODMode = AlwaysVisible`, `forceLODLevel = 0`, `autoHideDistance >= 80` on LOD0-only custom meshes.
   - Strip `AppearanceProxyMesh` in custom `.app` appearances so the baked proxy shell never z-fights with custom widebody/spoilers.
4. **Visual QA Gate**: Before packing or claiming a pass done, save a 4-angle turnaround (`Front | 3/4 | Side | Back`) plus close-up renders to `assets/car_mods/samples/` and inspect the PNGs directly.

---

## 5. Complete 4-Beater + ECU Laptop Deliverable Status (Built & Round-Trip Verified)

All 4 beaters, 4 reusable wheels, and the toggleable engine-bay ECU laptop prop are packed into a single unified `archive/pc/mod/Edgerunners2079_CarMods.archive` + `archive/pc/mod/Edgerunners2079_CarMods.xl` via `tools/build_car_mods_archive.ps1` (see `docs/CAR_VISUAL_MOD_DESIGN.md` and `skills/cp2077-blender-car/SKILL.md`):

- **Engine-Bay ECU Laptop Prop (`cb2079_ecu_laptop`, `isEnabled = 0` by default on all 16 custom `.app` presets, auto-toggled by `Edgerunners2079HoodEcu.reds`):**
  - `base\vehicles\cb2079\props\cb2079_ecu_laptop.mesh` (`assets/car_mods/blender_scripts/build_ecu_laptop.py`, QA: `assets/car_mods/samples/ecu_laptop_render.png`)
- **Reusable Wheel & Two-Piece Spinner Pack** (`build_wheels_pack.py` & `build_spinner_wheels.py`, QA: `wheels_pack_render.png`, `spinner_wheels_render.png`, `spinner_fitment_check.png`):
  - One-piece rims: `wheel_01_te37.mesh`, `wheel_02_mesh.mesh`, `wheel_03_tuner10.mesh`, `wheel_04_turbofan.mesh`
  - Two-piece free-spinning rims (`cb2079_spinner_{5,6,9,10,11,12}_std_{fl,fr,bl,br}` on `brake_*` slots, `0.002 mm` concentricity, 6 early-2000s sleek/moderate/fat styles):
    - Barrels: `wheel_05_dub_barrel.mesh`, `wheel_06_cyber_barrel.mesh`
    - Style 1 (`5`, Sleek): `wheel_05_dub_spinner.mesh` (**DUB CHROME**, 5-blade asymmetrical chrome turbine, `17.5 mm` tip chord)
    - Style 2 (`6`, Sleek): `wheel_06_cyber_spinner.mesh` (**CYBER TRI-BLADE**, 3-blade titanium/carbon + magenta ring, `19.4 mm` tip chord)
    - Style 3 (`9`, Moderate): `wheel_09_firestar_spinner.mesh` (**LEXANI FIRESTAR**, sculpted 5-star chrome + gloss-black diamond reliefs, `46 -> 40 mm` chord)
    - Style 4 (`10`, Moderate-Heavy): `wheel_10_davin_rev_spinner.mesh` (**DAVIN REVOLUTION**, 6-spoke planetary chrome + carbon inlay channels, `48 -> 43 mm` chord)
    - Style 5 (`11`, Fat): `wheel_11_chopper_spinner.mesh` (**DUB CHOPPER**, fat 3-blade pitched heavy chrome propeller + gunmetal vent pockets, `88 -> 114 mm` chord)
    - Style 6 (`12`, Fat): `wheel_12_bellagio_spinner.mesh` (**DUB BELLAGIO**, fat 5-spoke wide-paddle chrome slab + oversized `R=0.096` center dish, `84 -> 79 mm` chord)
- **Reusable Tire Sidewall & Off-Road Knobby Pack** (`build_tire_sidewalls_pack.py`, QA: `tire_sidewalls_pack_render.png`):
  - 3 custom profiles + 3 matched low-poly shadow cylinders (anchored to exact `0.267 m` Quartz bead, `cb2079_tsw_{thin,thick,knob}_{fl,fr,bl,br}` & `cb2079_tswsh_*` across all 24 `.app`s): `tire_01_ultrathin{,_shadow}.mesh` (`0.88x`), `tire_02_thick{,_shadow}.mesh` (`1.10x`), `tire_03_knobby{,_shadow}.mesh` (`1.24x` with 28-pitch 3D mud lugs & sidewall biters).
- **Slot 1 — Makigai MaiMai P126** (`build_maimai_kits.py`, QA: `maimai_touge_widebody_{turnaround,clearance}.png`, worst steer/bump clearance `14.5 mm`):
  - Meshes: `cb2079_maimai_spoiler_02_gt_wing`, `cb2079_maimai_spoiler_01_ducktail`, `cb2079_maimai_aero_02_touge_widebody`
  - Appearances (`v_standard2_makigai_maimai_01_basic_01.ent`): `cb2079_maimai_touge_te37` (clean GT-wing-only silhouette), `cb2079_maimai_street_ducktail`, `cb2079_maimai_tuner_gt`, `cb2079_maimai_cyber_turbo`, `cb2079_maimai_dub_spinner`
- **Slot 2 — Thorton Galena G240** (`build_galena_kits.py`, QA: `galena_rally_groupb_{turnaround,clearance}.png`, worst steer/bump clearance `29.5 mm`):
  - Meshes: `cb2079_galena_aero_01_rally_flares` (Group-B boxy flares + 4-lamp rally light pod + skidplate + mudflaps), `cb2079_galena_spoiler_01_rally_box`, `cb2079_galena_spoiler_02_gt_wing`
  - Appearances (`v_standard2_thorton_galena_01__basic_01.ent`): `cb2079_galena_rally_groupb`, `cb2079_galena_tarmac_gt`, `cb2079_galena_street_mesh`, `cb2079_galena_cyber_turbo`, `cb2079_galena_cyber_spinner`
- **Slot 3 — Archer Hella EC-D** (`build_hella_kits.py`, QA: `hella_muscle_pursuit_{turnaround,clearance}.png`, worst steer/bump clearance `27.2 mm`):
  - Meshes: `cb2079_hella_aero_01_interceptor` (pursuit push-bar + LED strobes + splitter), `cb2079_hella_aero_03_widebody_muscle` (widebody flares + hood cowl scoop + side-exit exhausts + diffuser), `cb2079_hella_spoiler_01_louvers_lip`, `cb2079_hella_spoiler_02_gt_wing`
  - Appearances (`v_standard2_archer_hella__basic_01.ent`): `cb2079_hella_interceptor`, `cb2079_hella_muscle_wide`, `cb2079_hella_pursuit_gt`, `cb2079_hella_cyber_turbo`, `cb2079_hella_dub_spinner`
- **Slot 4 — Mizutani Hozuki** (`build_hozuki_kits.py`, QA: `hozuki_rocket_widebody_{turnaround,clearance}.png`, worst steer/bump clearance `41.8 mm`):
  - Meshes: `cb2079_hozuki_aero_02_rocket_widebody` (Rocket Bunny riveted widebody + drift splitter/canards + skirts + 5-fin diffuser + twin titanium blast-pipes), `cb2079_hozuki_spoiler_01_ducktail`, `cb2079_hozuki_spoiler_03_chassis_gt`
  - Appearances (`ep1\vehicles\standard\v_standard2_mizutani_hozuki__basic_01.ent`): `cb2079_hozuki_rocket_ducktail`, `cb2079_hozuki_touge_te37`, `cb2079_hozuki_drift_tuner`, `cb2079_hozuki_cyber_turbo`, `cb2079_hozuki_cyber_spinner`
