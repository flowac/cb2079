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
- **Export hygiene:** Trim UV layers to `<= 2` (`UVMap`, `UVMap_1`), remove shape keys on clothing donors before `bmesh` edits, and strip stale donor `deform` layers before creating fresh vertex groups.

## 4. Skinning & Ragdoll Gate
- **No box-cutoff skinning on hard-surface limbs/armor:** Tag discrete rigid mechanical assemblies explicitly per component (`bone_tag` attribute preserved across `EDGE_SPLIT`) and map each rigid assembly to a single bone.
- **Mandatory ragdoll stress test:** Before final GLB export on any custom-rigged or mecha mesh, pose the armature into extreme multi-axis ragdoll angles in Blender and assert:
  - `stale_groups == 0`
  - `unweighted_verts == 0`
  - `max_edge_stretch == 1.0` on every rigid hard-surface submesh (and no torso-to-arm stretching).

## 5. Packing & Verification Gate
- **WolvenKit CLI flag hygiene:** Run `WolvenKit.CLI import <file.glb> -o <out_dir> -k` **without** `-gp`/`--gamepath` (`--gamepath` is only for `export`).
- **Submesh & under-garment parity:** Verify every exported GLB's submesh count/order matches its `.mesh` material slots 1:1, check body `chunkMask` against exposed skin zones (e.g., bare midriff or bare chest), and avoid single-submesh full bodysuits under tight coats when their upper torso cannot be masked out.
- **LOD visibility:** Set `LODMode = AlwaysVisible` and `ForceLODLevel = 0` on every LOD0-only custom mesh so it never pops out at distance.
- **Round-trip validation:** Verify every packed `.archive` via WolvenKit round-trip unpack/CR2W checks and automated script/self-test suites before finishing.
