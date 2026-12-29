# CP2077 Blender Character Authoring — Steering Rules

Follow these operational guardrails for all *Cyberpunk 2077* character, hair, outfit, and cyberware work via Blender MCP and WolvenKit CLI.

## 1. Provenance & Safety
- **100% vanilla + scratch only:** Use only vanilla CP2077 assets extracted from game archives plus our own procedural Blender/Python/PowerShell code. Never use or reference third-party or Nexus Mods assets.
- **Never mutate the game install or real saves:** All extracted donors, intermediate `.blend`/`.glb`/`.png` files, and packed mod archives stay strictly inside the local workspace/repo.
- **No hardcoded local paths or personal info in committed files:** Use relative workspace paths or script parameters/environment variables. Never commit personal emails, usernames, or machine-specific paths.

## 2. Blender MCP Hygiene
- **Never call `bpy.ops.wm.read_factory_settings()`:** It tears down active addons and disconnects the live Blender MCP server. Clear scenes by removing objects, collections, and zero-user data blocks instead.
- **Always verify visually before presenting:** Render a multi-angle turnaround (`Front | 3/4 | Side | Back` plus `Close-Up` for heads/hardware and a zoomed `Rear-3/4` close-up for collars/shoulder seams) and inspect the PNG directly before claiming a pass is done.
- **Measure, never guess:** Query exact vertex bounding boxes, neck/limb centerlines, mask boundaries, and armature bone `head_local` coordinates directly in `bpy` before writing offsets or cutoffs.

## 3. CP2077 Coordinate & Rig Conventions
- **World axes:** `+Y` = Front, `-Y` = Back, `+X` = Character's **Right** (viewer's left in Front view), `-X` = Character's **Left** (viewer's right in Front view). Always distinguish anatomical vs. viewer left/right when interpreting feedback.
- **Preserve JALI facial topology:** Never sculpt/retopologize a brand-new head topology. Deform vanilla baseheads with locked neck-border weights (`Z = 1.540..1.575`) and apply identical deltas to all shape keys plus brows/makeup overlays.
- **Export hygiene:** Trim UV layers to `<= 2` (`UVMap`, `UVMap_1`), remove shape keys on clothing donors before `bmesh` edits, **always strip `bm.verts.layers.deform`** before `bm.to_mesh(me)`, and call `obj.vertex_groups.clear()` before weight transfer so stale donor indices never alias onto >4 scrambled groups.

## 4. Skinning & Ragdoll Gate
- **Collapse deformation muscle bones (`*_mscl_JNT`, `*_0_JNT`) onto core `woman_base`/`man_base` bones for custom garments:** Basebody donors (`t0_000_wa_base__full`) carry root-level muscle helper bones; collapsing weights onto core skeleton bones (`Spine*`, `Left/RightShoulder/Arm/ForeArm`, `Hips`, `Left/RightUpLeg/Leg/Foot`) + pruning unused bones (`*Hand*`, `*Finger*`, `Head`, `Spine3` on pants) from the WolvenKit template `.mesh` prevents floating sleeves, stray fingertip leaks, and ragdoll knee/ankle kinking.
- **No box-cutoff skinning on hard-surface limbs/armor:** Tag discrete rigid mechanical assemblies explicitly per component (`bone_tag` attribute preserved across `EDGE_SPLIT`) and map each rigid assembly to a single bone.
- **Mandatory pose & ragdoll stress test:** Before final GLB export on any custom-rigged garment or mecha mesh, temporarily parent the flat CP2077 `.glb` armature into `woman_base.rig` hierarchy (post-export only!), pose arms lowered at sides (`-46°`) / legs in extreme multi-axis ragdoll flexion (`±55–75°`), and assert:
  - `stale_groups == 0`, `unweighted_verts == 0`, `verts_with_gt4_groups == 0`, `cross_side_bleed == 0`
  - `max_edge_stretch == 1.0` on every rigid hard-surface submesh, snug sleeve-to-arm clearance (`<= 15 mm`), and zero ankle gap above shoes.

## 5. Packing & Verification Gate
- **WolvenKit CLI flag hygiene:** Run `WolvenKit.CLI import <file.glb> -o <out_dir> -k` **without** `-gp`/`--gamepath` (`--gamepath` is only for `export`).
- **Submesh & under-garment parity:** Verify every exported GLB's submesh count/order matches its `.mesh` material slots 1:1, check body `chunkMask` against exposed skin zones (e.g., bare midriff or bare chest), and avoid single-submesh full bodysuits under tight coats when their upper torso cannot be masked out.
- **LOD visibility:** Set `LODMode = AlwaysVisible` and `ForceLODLevel = 0` on every LOD0-only custom mesh so it never pops out at distance.
- **`preloadLocalMaterialInstances` OOB crash guard (Patch 2.51):** Whenever replacing or appending `localMaterialBuffer.materials` on an imported/patched `.mesh`, clear `preloadLocalMaterialInstances = @()` and `preloadExternalMaterials = @()` (prevents `Cyberpunk2077.exe+0xDA3207` OOB access violation).
- **`metal_base.remt` shader path guard (Patch 2.51):** Always use **`engine\materials\metal_base.remt`** (NEVER `base\materials\metal_base.remt`, which does not exist and renders 100% invisible in-game!), and explicitly bind `rRef:ITexture` slots `BaseColor`/`Metalness`/`Roughness` (and `Emissive` when emissive) to `engine\textures\small_white.xbm` (or a custom `.xbm`) and `Normal` to `engine\textures\small_flat_normal.xbm`.
- **Round-trip validation:** Verify every packed `.archive` via WolvenKit round-trip unpack/CR2W checks and automated script/self-test suites before finishing.

## 6. Multi-Agent Host Timeshare (`tools/cp_lock.ps1` & `%LOCALAPPDATA%\cp_broker`)
- **Coordinate shared host resources:** All local CP2077 workspaces (`cb2076`, `cb2078`, `cb2079`, `2076-chars`, `2076-voices`) share `%LOCALAPPDATA%\cp_broker` via `tools/cp_lock.ps1` (thin typed forwarding shim to `..\cp-devkit\tools\cp_lock.ps1`).
- **Interactive Blender MCP:** Acquire `tools/cp_lock.ps1 hold -LockProfile blender_mcp_session` (locks `workspace`, `desktop_ui`, `blender_mcp`, `gpu_exclusive`, checks `>= 1500 MiB` VRAM) with finite `-AcquireTimeoutSeconds 600 -MaxRunSeconds 900`, and release promptly after the Blender MCP pass completes.
- **Headless CPU Blender:** Use `-LockProfile blender_headless_cpu` for `blender --background --python` batch runs so they can run in parallel with GPU/game tests in sibling repos (and run unimpeded during human play).
- **WolvenKit CLI:** Wrap export/import/pack jobs in `tools/cp_lock.ps1 run -LockProfile wkit_export_import -Worktree "<Worktree>" -AcquireTimeoutSeconds 600 -MaxRunSeconds 900`.
- **No nested lock upgrades & Option 1 human priority:** Release any `blender_mcp_session` `hold` lease before invoking `tools/cp_lock.ps1 run` for another profile. Respect `HUMAN_PAUSE` (exit `20`) and Option 1 direct-launch unmanaged `Cyberpunk2077.exe` detection + 30s post-exit human cooldown (`human_activity.json`, exit `21`, which blocks `blender_mcp_session` while allowing `blender_headless_cpu` and `wkit_export_import` to run unimpeded).
