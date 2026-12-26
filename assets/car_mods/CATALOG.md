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

## 5. Pilot v1 Deliverable Status (Built & Round-Trip Verified)

Packed into `archive/pc/mod/Edgerunners2079_CarMods.archive` + `archive/pc/mod/Edgerunners2079_CarMods.xl` via `tools/build_car_mods_archive.ps1` (see `docs/CAR_VISUAL_MOD_DESIGN.md` and `skills/cp2077-blender-car/SKILL.md` for full engineering notes):

- **Reusable 4-Style Wheel Pack** (`assets/car_mods/blender_scripts/build_wheels_pack.py`, QA: `assets/car_mods/samples/wheels_pack_render.png`):
  - `base\vehicles\cb2079\wheels\wheel_01_te37.mesh`
  - `base\vehicles\cb2079\wheels\wheel_02_mesh.mesh`
  - `base\vehicles\cb2079\wheels\wheel_03_tuner10.mesh`
  - `base\vehicles\cb2079\wheels\wheel_04_turbofan.mesh`
- **Makigai MaiMai P126 Pilot Aero & Spoilers** (`assets/car_mods/blender_scripts/build_maimai_kits.py`, QA: `assets/car_mods/samples/maimai_touge_widebody_turnaround.png` & `maimai_touge_widebody_clearance.png`, worst-case `±30°` steer / `+10cm` bump clearance `14.5 mm`):
  - `base\vehicles\cb2079\maimai\cb2079_maimai_spoiler_02_gt_wing.mesh`
  - `base\vehicles\cb2079\maimai\cb2079_maimai_spoiler_01_ducktail.mesh` (CrystalCoat `urban_04` paint)
  - `base\vehicles\cb2079\maimai\cb2079_maimai_aero_02_touge_widebody.mesh` (CrystalCoat `urban_04` paint, `+65mm` widebody overfenders, `+42mm` flush wheel spacer)
- **Custom MaiMai `.app` Presets Registered on `v_standard2_makigai_maimai_01_basic_01.ent`** (`21` vanilla preserved + `4` custom, `AppearanceProxyMesh` stripped, `LODMode = AlwaysVisible`):
  - `cb2079_maimai_touge_te37` (Widebody + GT Wing + TE37 + toggleable `spoiler_01_ducktail`)
  - `cb2079_maimai_street_ducktail` (Stock track + Ducktail + Deep-Dish Mesh)
  - `cb2079_maimai_tuner_gt` (Widebody + GT Wing + Arasaka 10-Spoke Forged)
  - `cb2079_maimai_cyber_turbo` (Widebody + GT Wing + Night City Aero Turbofan)
