# Cyberpunk 2077 (Patch 2.51) — Custom Car Visual Mod Design & Authoring Guide

Battle-tested engineering guide for authoring custom *Cyberpunk 2077* vehicle rims, spoilers, widebody kits, CrystalCoat-compatible painted aero parts, and Patch 2.51-safe `.mesh`/`.app`/`.ent` archives using Blender (`bpy` / `blender_blender` MCP) + WolvenKit CLI.

---

## 1. Provenance, Hygiene & Multi-Agent Timeshare

- **Continuous Learning Rule:** Whenever a Blender render, WolvenKit round-trip, or live GITL screenshot pass catches a new visual, coordinate, or CR2W quirk, update this playbook in the same session so the fix is permanently captured.
- **Exact `player_01` Donor Parity:** Always import the *exact* meshes referenced by the target `.app`'s `player_01` appearance (not generic `_01` fallbacks — e.g., Hella and Galena `player_01` mount `ext01_junk_bumper_b_01.mesh` unless swapped to clean `ext01_bumper_b_01.mesh` in custom `.app`s). Require zoomed side-profile (`±90 deg`) and rear-3/4 close-ups to verify aero seams, spoiler pitch, exhaust clearance, and tire-to-ground contact.
- **100% Vanilla + Scratch Geometry Only:** Every custom wheel, overfender, splitter, canard, side skirt, diffuser, exhaust, and wing is procedurally built in reproducible Python (`bpy`) scripts anchored against read-only extracted vanilla donor meshes. Never import or reuse third-party / Nexus Mods assets.
- **Strict Temp vs. Repo Separation:**
  - Commit to Git: `assets/car_mods/blender_scripts/*.py`, `assets/car_mods/samples/*.png` (`< 2 MB` each), `assets/car_mods/CATALOG.md`, `tools/build_car_mods_archive.ps1`, and verified `archive/pc/mod/*.archive` + `*.xl`.
  - Keep out of Git (`%TEMP%\cb2079_blender_work\` or unique `%TEMP%\cb2079_blender_<pid>_<tag>\`): unbundled vanilla `.mesh`/`.app`/`.ent`/`.rig`, exported donor `.glb` proxies, working `.blend` files, intermediate custom `.glb`s, and serialized CR2W `.json` dumps.
  - Never write temp files or unverified archives into `<GameDir>` or `<SavedGames>`.
- **Multi-Agent Host Timeshare (`tools/cp_lock.ps1`):**
  - **Batch parametric builds & CPU Cycles/Eevee renders (preferred):** Run headless `blender.exe --background --python-exit-code 1 --python <script.py>` under `-LockProfile blender_headless_cpu` (always pass `--python-exit-code 1` because Blender otherwise exits `0` even on unhandled Python `AssertionError`!). Locks only your worktree for zero-contention parallel execution alongside live game tests.
  - **Interactive Blender MCP (`blender_blender`):** Acquire `cp_lock.ps1 hold -LockProfile blender_mcp_session -Worktree "." -AcquireTimeoutSeconds 600 -MaxRunSeconds 900` before MCP tool calls and release immediately after the pass (respects `HUMAN_PAUSE` exit `20` and Option 1 direct-launch unmanaged `Cyberpunk2077.exe` + 30s post-exit human cooldown exit `21`, while `blender_headless_cpu` and `wkit_export_import` run unimpeded). Never call `bpy.ops.wm.read_factory_settings()` (breaks the MCP server; clear scenes by removing objects/collections/orphan datablocks).
  - **WolvenKit CLI unbundle / export / import / convert / pack:** Always wrap in `cp_lock.ps1 run -LockProfile wkit_export_import -Worktree "<Worktree>" -AcquireTimeoutSeconds 600 -MaxRunSeconds 2400` for full 100+ file `CarMods` builds (`1200` is sufficient for `AllCars` or incremental `-ReusePackedMeshes` runs). Never nest `cp_lock.ps1 run` inside an active `hold` lease.
  - **PowerShell 5.1 Invocation Note:** When invoking `cp_lock.ps1` from PowerShell, pass the command array via `& .\tools\cp_lock.ps1 run ... -Command @("powershell.exe","-NoProfile","-ExecutionPolicy","Bypass","-File",".\tools\build_car_mods_archive.ps1")` (not comma-joined through `powershell.exe -File`, which flattens the array into one string and triggers `CreateProcessW failed: 2`).

---

## 2. CP2077 Vehicle Coordinate System & Donor Rig Anatomy

Always extract the target chassis's vanilla `.ent`, `.app`, `.rig`, and exterior `.mesh` parts into `%TEMP%` and measure exact bounds in `bpy` — never eyeball coordinates!

### Axis Conventions & Right-Hand-Rule Spoiler Pitch
- **`+Y`** = Forward (front bumper), **`-Y`** = Rear (rear bumper / hatch)
- **`+Z`** = Up (roof), **`-Z`** = Down (ground)
- **`-X`** = Driver Left (outboard left wheel face), **`+X`** = Passenger Right
- **CRITICAL Spoiler Pitch Sign (`-X` = Downforce):** Under the right-hand rule with `+Y = Forward` and `+Z = Up`, a **positive `+X`** rotation lifts `+Y` (leading edge) UP and drops `-Y` (trailing edge) DOWN (backwards / lift!). Every GT wing airfoil, endplate, rally box wing, and trunk ducktail MUST use **negative `-X` pitch** (e.g., `aoa = -10.0 deg`, endplate `-7.0 deg`, ducktails `-26..-40 deg`) so the leading edge tilts down into airflow and the trailing edge sweeps cleanly upward.

### `Base`-Local vs. Vehicle-Root Space (Critical Gotcha!)
In CP2077 vehicle `.app` appearances, body panels (`body_01`, bumpers, hoods, trunks, spoilers, doors) are bound to `entHardTransformBinding` (`bindName = "vehicle_slots"`) on named `.rig` bones (`Base`, `bumper_front_b`, `bumper_back_b`, `hood_a`, `trunk_a`, `door_fl_a/b/c`, `wheel_front_left`, etc.):
- **Check `Base` bone offset in the `.rig`!** For example, on the Makigai MaiMai P126 (`v_standard2_makigai_maimai_01__basic_01.rig`), `Base` sits at `(0.0, 0.0, +0.270 m)` in vehicle-root space.
- Therefore, when custom chassis-mounted parts (`aero_02_touge_widebody`, `spoiler_02_gt_wing`, `spoiler_01_ducktail`) bind to `vehicle_slots :: Base` with `localTransform = (0, 0, 0)`, **author them in `Base`-local coordinates** (matching `ext01_body_01.mesh` directly at origin), and position reference donor sub-parts in Blender at `bone_pos - Base_pos`:
  - MaiMai `Base`-local wheel hubs: `(±0.745, +0.750, -0.270)` (front) and `(±0.745, -0.750, -0.270)` (rear)
  - MaiMai `Base`-local ground plane: `Z = -0.506 m`; roof crown: `Z = +0.976 m` (`X in [-0.681, +0.677]`, rear roof edge `Y = -0.697 m`)
  - MaiMai `Base`-local `ext02` sub-part offsets (used by `player_01` appearance):
    - `ext02_bumper_f_02` (`bumper_front_b`): `(-0.6602, +1.1560, +0.0816)`
    - `ext02_bumper_b_02` (`bumper_back_b`): `(-0.7681, -1.0629, +0.0816)`
    - `ext02_hood_02` (`hood_a`, rear engine deck): `(0.0, -1.1030, +0.1178)`
    - `ext02_trunk_02` (`trunk_a`, front frunk): `(-0.5242, +0.9658, +0.3660)`
    - `door_fl/fr_a_01` (upper door frame): `(±0.6446, +0.0233, +0.8177)`
    - `door_fl/fr_b_01` (mid door skin): `(±0.7010, +0.2174, +0.3705)`
    - `door_fl/fr_c_01` (lower rocker door panel): `(±0.7850, +0.0700, -0.2562)`
- **Always load ALL body + `ext02` + lower door (`_a`, `_b`, `_c`) proxies** into the Blender preview scene so gaps, rocker transitions, and bumper contours are verified accurately against the true `player_01` vehicle appearance.
- **Bumper Bone Gotcha (`bumper_front_b` / `bumper_back_b`):** Across CP2077 vehicles (MaiMai, Galena, Hella, Hozuki), bumper meshes start near local `X = 0` and span `+X` (`0 .. +1.8 m`). Always position preview bumpers at **`bumper_front_b`** and **`bumper_back_b`** (the `-X` side bones), never `_a`!
- **EP1 (Phantom Liberty) Vehicles:** Vehicles introduced in Phantom Liberty (such as Mizutani Hozuki at `ep1\vehicles\standard\v_standard2_mizutani_hozuki__basic_01.ent`) live in `<GameDir>\archive\pc\ep1\ep1_2_gamedata.archive` rather than `basegame_4_appearance.archive`, and their CrystalCoat paint material lives on `ext01_hood_player_01.mesh` (`ext_player_01.mi`).

---

## 3. Reusable Wheel Pack Architecture (Zero-Duplicate 4-Corner Pattern)

Inspecting vanilla `.app` files reveals that CP2077 reuses a single left-side static wheel mesh across all 4 corners and across multiple vehicles:
- **Vanilla Donor Envelope (`v_standard2_archer_quartz__ext01_wheel_fl_02.mesh`):**
  - 0-bone static mesh (`entMeshComponent`, no armature needed!) bound to `vehicle_slots :: wheel_front_left / wheel_front_right / wheel_back_left / wheel_back_right`.
  - Spin axis: local **`X`**.
  - Outboard face: **`-X`** (`X in [-0.272, +0.024 m]`).
  - Inner bead / outer lip radius: **`R_bead = 0.267 m`**, **`R_lip = 0.299 m`** (fits flush inside `v_standard2_archer_quartz__ext01_tire_fl_01.mesh`, whose measured outer tread radius is **`R_quartz = 0.3569 m`**, `X in [-0.303, +0.026 m]`).
- **Automatic L/R Mirroring & Chassis Scaling:**
  - Right-side slots (`wheel_front_right`, `wheel_back_right`) are already rotated `180 deg` around `Z` in the `.ent`/`.rig`! One single static `-X`-outboard `.mesh` works on all 4 corners without needing a separate right-hand mesh.
  - Cross-chassis sizing is handled purely in `.app` via `visualScale` (e.g., MaiMai `player_01` scales Quartz wheels by `visualScale = (0.75, 0.66, 0.66)`).
  - Non-spinning brake calipers (`brake_fl`, etc.) live on separate vanilla components — never bake calipers into the spinning rim mesh.
- **Widebody Track Spacer Math (`localTransform.Position.x.Bits`):**
  - In `WorldPosition`, fixed-point `Bits` scales at `131072` ticks per meter (`1 m = 2^17`).
  - Stock MaiMai `player_01` places `wheel_*_02` and `tire_01_*_a` at `Position.x.Bits = 11796` (`+0.090 m` inboard toward center).
  - Shifting `Position.x.Bits` to `6291` (`+0.048 m`) on **both** `wheel_*_02` and `tire_01_*_a` pushes every wheel **`+42 mm` outward per side**, sitting dead-flush inside `+65 mm` widebody overfenders without touching physics wheel-collider radii!

- **Historical 4-Beater `player_01` Baseline vs. Canonical 98-Chassis Donor Preservation + Path A1 Runtime `visualScale`:**
  - *Historical 4-Beater `player_01` Custom `.app` Baseline:* Early 4-beater custom `.app` appearances (`cb2079_{maimai,galena,hella,hozuki}_*`, excluding stock) replaced mismatched junk `player_01` wheel/tire pairs with scaled Archer Quartz meshes (`R_quartz = 0.3569 m`) using `WheelScale_YZ = R_chassis_physics / 0.3569` (MaiMai `0.66`, Galena `0.975`, Hella `1.04`, Hozuki `1.02`).
  - *Canonical 98-Chassis Fleet & Universal Wheel-Size Architecture:* Across the full 98-chassis fleet (including 6w/8w trucks and `hasTier1w:false` chassis like Quadra Type-66 'Javelina'), **always preserve each chassis's canonical vanilla donor wheel and tire meshes** (never substitute foreign Quartz wheel+tire pairs) and scale wheel sizes universally at runtime via **Path A1 `MeshComponent.visualScale`** (natively declared by Codeware `1.23.1` at `Codeware.Global.reds:2359` — **do NOT redeclare `@addField(MeshComponent) public native let visualScale: Vector3;` in `cb2079`** or REDscript fails with `ADD_FIELD_CONFLICT`, enforced by `verify_2079.ps1` Check 3s.10; `@addField` applies to zero-Codeware mods only) + 1-tick `Toggle(false) -> visualScale -> Toggle(true)`, **zero `TemporaryHide`**, zero mutation on untouched stock axles. Custom rims (`1..8`), spinners, and sidewalls use per-chassis 3D donor-measured `rimScaleYZ = R_target_lip / 0.2995` and axial `(rimScaleX, rimPosXBits)` verified by Tier 1 BVH Gates W1–W4 (see `../cp-devkit/docs/VEHICLE_251_QUIRKS.md` §1 and [TEST_MATRIX.md](./TEST_MATRIX.md)).
- **Slammed Suspension Droop Tuning:** When lowering `wheelsVerticalOffset` (e.g. `-0.055`), keep `visualSuspensionDroop >= 0.10`, `visualSuspensionCompressionLength >= 0.06`, `logicalSuspensionCompressionLength >= 0.28`, and moderate `springStiffness` (`~28.0`, damping `~7200`) so heavy chassis (Hella `1580 kg`) never bottom the visual droop stop above pavement.
- **Hard Component Disable, `StockWheelCatalog` & `TemporaryHide(false)` Invisible-Wheel Guard:** Setting `isEnabled = 0` alone can leak vanilla spoilers/wings (`spoiler_player_01`, `wing_a`, `trunk_spoiler`). For every disabled component (including shadow counterparts `wing_a_shadow`, `trunk_spoiler_shadow`), set `isEnabled = 0`, set `chunkMask = "0"`, and **omit** it from `entVisualControllerComponent.appearanceDependency` (`vcDeps`) and `resolvedDependencies`. On custom Hella/Galena kits (keeping `cb2079_*_stock` vanilla), swap `bumper_b_01` from `ext01_junk_bumper_b_01.mesh` to clean `ext01_bumper_b_01.mesh` (`police_02` / `urban_01`) so rear diffusers seat flush with zero gap. **CRITICAL Stock Wheel Guard:** Exclude all `tire_flat*`, disabled wreck proxies, and trunk/bed spares from `Edgerunners2079StockWheelCatalog.reds` (enforced by `FLAT_TIRE_CATALOG_LEAK`), and guard component visibility toggles behind `if !Equals(comp.IsEnabled(), enabled)` so restoring an already-enabled stock wheel never calls `TemporaryHide(false)` on initial attach (which renders stock rims & tires 100% invisible on Patch 2.51; see `../cp-devkit/docs/VEHICLE_251_QUIRKS.md` §1).
- **Pure Neon Underglow (`Type = "Default"`):** Never tag custom underglow lights as `Utility` or call `vehicleController.SetLightColor(vehicleELightType.Utility, ...)` — that bleeds neon color onto vanilla license-plate / utility lights. Use `Type = "Default"` on `cb2079_underglow_{l,r,f,b}`, tuck front/rear lamps inboard under the floorpan away from plate recesses, and drive them exclusively via `VehicleComponent.Cb2079ApplyUnderglow()`.

### Engine-Bay Toggle Props (`cb2079_ecu_laptop`)
- Author toggleable engine-bay props as 0-bone static `.mesh` files resting on `Z = 0` with screen/front facing `+Y`.
- Attach in every custom `.app` as an `entMeshComponent` with the exact `CName` (`cb2079_ecu_laptop`), **`isEnabled = 0`** by default, `LODMode = AlwaysVisible`, bound to `vehicle_slots :: Base`, with per-chassis `localTransform.Position` + `Orientation` (`Yaw = 180°` for rear-engine MaiMai, `Yaw = -15°` for front-engine Galena/Hella/Hozuki).
- REDscript hooks (`OnOpenHood` / `OnCloseHood` / `OnVehicleFinishedMountingEvent`) toggle it dynamically via `FindComponentByName(n"cb2079_ecu_laptop").Toggle(visible)`.

### Two-Piece Free-Spinning Spinner Rims (`brake_*` Slot Pattern)
- **Why Two-Piece:** Vanilla `wheel_*` slots are driven rigidly by the vehicle physics wheel spin. To allow independent flywheel coast-down spin when stopped, split each rim into:
  1. **Barrel (`wheel_*_barrel.mesh`)** on `vehicle_slots :: wheel_{front,back}_{left,right}` (recessed inner drum `X >= -0.176 m`, inner bore `R_bore = 0.255 m`).
  2. **Spinner Face (`wheel_*_spinner.mesh`)** on non-spinning **`vehicle_slots :: brake_{front,back}_{left,right}`** (`cb2079_spinner_{fl,fr,bl,br}`), pivot strictly at `(0, 0, 0)` on local `X`, cleared `>= 6 mm` radially (`R_max <= 0.244 m`) and `>= 8 mm` axially (`X_max <= -0.205 m`) across all `0..360 deg`.
- **Universal `brake_*` vs `wheel_*` Rig Offsets (Measured via SE(3) across MaiMai, Galena, Hella, Hozuki):**
  - `break_front_left` sits **`-0.080 m`** outboard of `wheel_front_left` (`dY = dZ = 0`); `swingarm_back_left` sits **`+0.001 m`** inboard of `wheel_back_left` (`dY = dZ = 0`).
  - **CRITICAL Right-Side Mirror Rule:** Unlike `wheel_*_right` (pre-rotated `180 deg` around `Z`), **`brake_front_right` and `brake_back_right` are UNROTATED** (matching vehicle `+X` right). Therefore `cb2079_spinner_fr` and `cb2079_spinner_br` MUST use **`Yaw = 180 deg`** (`Orientation = (0, 0, 1, 0)`) and **negated X `Bits`** (`-(wide_x + delta_x)`), with `visualScale` matching the vehicle's `WheelScale`.
  - **REDscript `SetLocalOrientation` Forward-Roll Quaternions** (`a = spinAngleRad`, `s = SinF(a * 0.5)`, `c = CosF(a * 0.5)`):
    - Left (`fl`, `bl`): `Quaternion(-s, 0.0, 0.0, c)` (`EulerAngles(Pitch = -spinDeg, Roll = 0, Yaw = 0)`)
    - Right (`fr`, `br`): `Quaternion(0.0, +s, c, 0.0)` (`q_base_R * q_x(+a)`, preserving `180 deg Z` outward facing while rolling top-of-wheel toward `+Y`!)
  - **In-Place `vehicle_slots` `brake_*` Injection for Chassis Missing Brake Slots (`judy_van`):** When a vanilla `.ent` has real non-spinning `break_front_{left,right}` / `swingarm_back_{left,right}` rig bones but omits `brake_*` entries from its `vehicle_slots` `entSlotComponent` (such as `judy_van.ent`, vanilla CRUID `1681041679716978688`), NEVER bind spinners directly to spinning `wheel_*` slots (breaks flywheel spin and flips right-side `qRF` inboard). Instead, emit `vehicle_slots` in the ArchiveXL `resource: patch:` `.ent` with the **exact vanilla `name="vehicle_slots"` and vanilla CRUID** so ArchiveXL replaces `vehicle_slots` in-place (`+0` net entity components), preserving all vanilla slots and appending `brake_{front,back}_{left,right}` (`55` slots total on `judy_van`, enabling `cb2079_spinner_6_std_{fl,fr,bl,br}` at `228/230` net comps with `<= 0.5 mm` SE(3) parity).
  - **Wheel Offset (`AnimFeature_CamberData`) & Custom Tire Mesh Guardrails:**
    - `AnimFeature_CamberData` (`n"wheel_data"`) shifts `brake_*` bones together with `wheel_*`, so two-piece DUB/Cyber spinners stay coaxial automatically at any wheel offset (`kShiftSpinnersWithWheelOffset = false`; `kWheelOffsetOutboardSign = -1.0` yields clean outward poke on `+` and inward tuck on `-`).
    - Keep custom tire bead outer profiles strictly inboard of `X_RIM_OUT = -0.272 m` for `R <= R_LIP = 0.299 m` so rim flanges gleam unobstructed with zero bead gap.
    - Do NOT enable custom `entMeshComponent` shadow-proxy drums (`cb2079_tswsh_*`) over sculpted 3D tire meshes (they render as opaque cylinders that occlude knobby lugs); keep them OFF so the tire mesh itself casts clean native shadows.

---

## 4. CrystalCoat-Compatible Painted Aero Parts

To make widebody overfenders, painted ducktails, and painted skirts recolor automatically when the player applies CrystalCoat in V's Apartment Browser or in-car paint UI:
1. **Clone the Donor's Exact Local Material Instance:** Serialize the chassis's vanilla `ext01_body_01.mesh` and extract its `localMaterialBuffer.materials[idx]` entry for the `player_01` paint appearance (e.g., `urban_04` on MaiMai).
2. **Verify Required CrystalCoat Fields:** The cloned `CMaterialInstance` must keep:
   - `baseMaterial = base\vehicles\common\materials\multilayer_vehicle_destruction.mi`
   - `MultilayerSetup` (e.g., `maimai_ext_urban_04.mlsetup`) & `MultilayerMask` (e.g., `maimai_exterior_poor_01_masksset.mlmask`)
   - `CoatLayerMin = -1` and `CoatLayerMax = 21` (critical CrystalCoat layer mask!)
3. **Assign to Submesh Slot 0 (`urban_04`):** Place all painted widebody/ducktail faces in material slot 0 named `urban_04`, and set the custom `.mesh` appearance name to `urban_04` (matching the `.app` component's `meshAppearance = "urban_04"`).
4. **UV0 Solid-Paint Patch Packing:** Pack painted part UV0 coordinates into a clean solid-paint region of the donor body's `mlmask` (e.g., `u in [0.08, 0.24], v in [0.58, 0.74]`) so no stray trim decals, vents, or rust masks bleed onto the overfenders.
5. **Non-Painted Accent Slots (CRITICAL Shader Path Guard):** Put matte carbon fiber (`BaseColorScale ≈ (0.028, 0.030, 0.036)`, `Metallic = 0.15`, `Roughness = 0.40`), CNC billet aluminum, brushed titanium, and optional emissive rings (`EmissiveColor` + `EmissiveEV`) on separate material slots (`slot 1`, `slot 2`) using **`engine\materials\metal_base.remt`** (NEVER `base\materials\metal_base.remt` — that path does not exist in Patch 2.51 and causes every submesh using it to render 100% invisible in-game!). Always bind explicit `rRef:ITexture` slots on every `metal_base.remt` instance: `BaseColor`, `Metalness`, `Roughness` = `engine\textures\small_white.xbm`, `Normal` = `engine\textures\small_flat_normal.xbm`, and `Emissive` = `engine\textures\small_white.xbm` when emissive.

---

## 5. Body-Hugging Widebody & Wheel-Arch Clearance Gate

### Lessons Learned from Visual Iteration
- **Never float an arch above the fender beltline:** Naive semicircular arches centered too high (`zc = -0.205, r_out = 0.435` on MaiMai) protrude above the sloped front fender/hood crest, creating a visible "halo" gap from Front and Rear angles.
- **Body-Surface Raycast + 2-Pass Smoothing + Inward Flange Tuck:**
  1. Build a `mathutils.bvhtree.BVHTree` over the combined donor `body_01 + bumpers + doors`.
  2. For every angle `theta` along the arch sweep, raycast inward from outside (`x = +1.4`) to sample the true body skin `x_body(theta)`.
  3. Apply 2 passes of neighbor smoothing to `x_body` so body panel seams/door gaps never create kinks in the flare profile.
  4. Tuck the inner flange edge (`sec[0]`) **`-28 mm` inside** the sampled body skin (`x_body - 0.028`) with a smooth convex blister profile out to `x_body + flare_width` (`+65 mm`) and a crisp rolled lip + recessed rivet pockets.
  5. Keep the arch outer radius (`r_out`) below the front fender shoulder (`zc = -0.242, r_in = 0.302, z_ell = 1.08, r_out = 0.365` on MaiMai).

### Mandatory Automated `±30 deg` Steer x `+10 cm` Bump Clearance Audit
Before exporting any widebody kit, run an automated BVH minimum-distance check in `bpy` across all 6 worst-case front-wheel states `(steer in [-30°, 0°, +30°]) x (suspension_bump in [0 cm, +10 cm])` at the final widebody wheel track offset (`+42 mm`):
- **Scope:** Per-kit authoring/export gate only. Every fitment change must ALSO pass the per-chassis Tier 1 regression sweep in `docs/TEST_MATRIX.md` (`{-35,-20,0,+20,+35} deg` steer x bump/droop, `>= 6 mm`).
- **Target Gate:** Minimum signed/unsigned clearance `>= 10 mm` across all 6 states (MaiMai Touge Widebody `v3` achieves `14.5 mm` worst-case at `-30 deg / +10 cm` bump and `18.9 mm` straight at `+10 cm` bump).
- **Mandatory Visual QA PNGs (`< 2 MB` each, auto-stitched contact sheets & role discipline):**
  - Follow the 4-tier Numeric-First Fitment QA policy in [TEST_MATRIX.md](./TEST_MATRIX.md): run Tier 1 headless numeric BVH gates (0 images) + Tier 2 diff-only contact sheets on every edit, Tier 3 warm in-game numeric transform dumps (`<= 2 mm / <= 0.5 deg`) for fitment calibration, and reserve Tier 4 live screenshots strictly for shader/lighting/human sign-off.
  - Whenever a live GITL run captures `>= 4` raw screenshots, `run_live_tests.ps1` automatically stitches labeled `< 2 MB` contact sheets (`contact_sheet_01.png`, ...) while keeping raw full-res PNGs intact, running pure in-RAM HUD, traffic/crowd, and NCPD wanted-heat suppression (`zero UserSettings.json` writes). The author (self-check) and `@verify` (final gate) inspect `contact_sheet_*.png` first, zooming into raw PNGs only for suspect tiles.
  1. `wheels_pack_render.png` — 2x2 close-up grid of all rim styles mounted inside the vanilla donor tire (verify zero bead gap).
  2. `<chassis>_<kit>_turnaround.png` — 2x2 `Front | 3/4 | Side | Back` turnaround with donor body, bumpers, doors, and widebody-spaced wheels.
  3. `<chassis>_<kit>_clearance.png` — 2x2 close-ups of `+30°/+10cm` steer-bump, `-30°/+10cm` steer-bump, and rear 3/4 spoiler/diffuser alignment.

---

## 6. Patch 2.51 WolvenKit CLI Import, CR2W Crash Guards & Packing

### Exact Import & Export Invocations (Critical Rules!)
- **Exporting vanilla donor meshes to GLB:** `WolvenKit.CLI.exe export <m1.mesh> <m2.mesh> ... -o <out_dir> -gp "<GameDir>"` (`-gp` IS required by `export` to resolve materials!).
- **Importing custom GLBs into CR2W `.mesh`:** Always run **`WolvenKit.CLI.exe import <part.glb> -o <out_dir> -k` WITHOUT `-gp`/`--gamepath`** (passing `-gp` to `import` crashes with `Could not resolve game depot`).
- **Mandatory GLB Multi-Submesh + Triangulation + Tangents Rule:**
  1. Split every multi-material Blender mesh by `material_index` into separate Blender objects named **`submesh_00_LOD_1`**, **`submesh_01_LOD_1`**, ..., **`submesh_NN_LOD_1`** (1 material slot per object). Exporting a single multi-material object causes WolvenKit CLI to collapse it into 1 submesh chunk!
  2. Triangulate every submesh (`bmesh.ops.triangulate(bm, faces=bm.faces)`) and pass **`export_tangents=True`** to `bpy.ops.export_scene.gltf` (otherwise WolvenKit CLI fails with *"One or more geometry entries in GLTF do not contain Tangents data"*).
  3. Keep `<= 2` UV layers (`UVMap`, `UVMap_1`), assert **`< 58,000` glTF-exported vertices per submesh** (REDengine enforces a hard `65,535` `uint16` vertex-index cap *after* glTF UV/sharp-normal splitting), and verify `renderResourceBlob.Data.header.renderChunkInfos.Count == SlotNames.Count`.
- Seed `<out_dir>/<part>.mesh` from a matching 0-bone vanilla donor template (`v_standard2_archer_quartz__ext01_wheel_fl_02.mesh` for wheels; `v_standard2_makigai_maimai__ext01_spoiler_gt_01.mesh` for static body aero parts & props).

### Non-Negotiable Patch 2.51 CR2W Crash Guards
1. **`.mesh` Preload Crash Guard (`Cyberpunk2077.exe+0xDA3207`):** Whenever replacing `localMaterialBuffer.materials` or `materialEntries`, ALWAYS clear:
   - `preloadLocalMaterialInstances = @()`
   - `preloadExternalMaterials = @()`
   - `externalMaterials = @()`
2. **`.app` Proxy Z-Fight Guard:** Strip `entAppearanceProxyMeshComponent` (`AppearanceProxyMesh`) from every custom `.app` appearance, zero `proxyMesh.DepotPath` (`$storage = "uint64"`, `$value = "0"`), and clear `parametersBuffer.parameterBuffers = @()`. Otherwise the baked vanilla proxy shell z-fights straight through custom widebody fenders and spoilers!
3. **`.app` LOD0 Visibility Guard:** On every custom `.mesh` component (both in `components[i]` and `compiledData.Data.Chunks[i]`):
   - `LODMode = "AlwaysVisible"`
   - `forceLODLevel = 0`
   - `autoHideDistance = 120` (`>= 80`)
4. **`.app` Handle, CRUID & Dependency Integrity:**
   - Clone `entMeshComponent` + matching `compiledData.Data.Chunks[i]` pair from a real vanilla `entMeshComponent` (`wheel_fl_02`).
   - Allocate a fresh unique `HandleId` / `HandleRefId` pair (`> maxHandleId + 100`) for `parentTransform`, binding `bindName = "vehicle_slots"` and `slotName = "Base"` (or `wheel_{front,back}_{left,right}` / `brake_{front,back}_{left,right}`). **CRITICAL:** In `.app` CR2W JSON, `parentTransform.Data.slotName` lives on `compiledData.Data.Chunks[i]`, NOT `components[i]` (which only holds `HandleRefId`). Always set `slotName` on the chunk (`New-ClonedCarPartPair` with explicit slot binding), otherwise cloned wheels silently fall back to `Base`!
   - Assign globally unique 64-bit string CRUIDs (`92079...`) with zero duplicates, re-parent any children of stripped `.app` components up their parent chain so **zero `DANGLING_PARENT_TRANSFORM`** references remain (covered alongside `FLAT_TIRE_CATALOG_LEAK` by the 6-seed `--self-test-negative` suite), and rebuild `compiledData.Data.CruidDict` (`"0".."(N-1)" -> cruid`), `resolvedDependencies` (`Flags = "Soft"`), and `entVisualControllerComponent.appearanceDependency` (both comp + chunk).
   - **TweakXL Wheel Dimensions Schema Guard:** `VehicleWheelDimensionsPreset` and `VehicleWheelDimensionsSetup` are schema types (`$type: gamedataVehicleWheelDimensionsPreset_Record` / `$type: gamedataVehicleWheelDimensionsSetup_Record`), NOT `$base` records — using `$base` causes TweakXL to silently drop them and triggers a `NULL+0x51` AV on vehicle spawn!
5. **`.ent` Preservation:** Never drop vanilla appearances — copy all original `.ent` appearances intact (e.g., 21 vanilla MaiMai appearances) and append custom `cb2079_*` appearances pointing at `base\vehicles\cb2079\<chassis>\<app>.app`.
6. **ArchiveXL `.xl` Scope Hygiene:** Use valid ArchiveXL 1.29.0 `resource: scope:` named-scope lists (`cb2079_wheels: [...]`, `cb2079_maimai_parts: [...]`, `cb2079_maimai_appearances: [...]`) and keep `tools/*.ps1` strictly **7-bit ASCII without UTF-8 BOM** (zero bytes `> 0x7F`).
7. **Mandatory Round-Trip Gate:** Unpack the final `.archive` to a unique temp directory, serialize **every** `.mesh`, `.app`, and `.ent` back to JSON via `WolvenKit.CLI convert serialize`, and assert `preloadLocalMaterialInstances == 0`, `preloadExternalMaterials == 0`, CrystalCoat `CoatLayerMin == -1` on painted parts, zero `entAppearanceProxyMeshComponent`, `LODMode == AlwaysVisible`, and exact appearance counts before committing.
