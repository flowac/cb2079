"""
Cyberpunk 2079 (Patch 2.51) -- Custom Vehicle Decals Pack + 1.10x Wheel Clearance Audit
Generates:
  - %TEMP%/cb2079_blender_work/glb/cb2079_decal_01_stripes.glb
  - %TEMP%/cb2079_blender_work/glb/cb2079_decal_02_number79.glb
  - %TEMP%/cb2079_blender_work/glb/cb2079_decal_03_cyber_emblem.glb
  - %TEMP%/cb2079_blender_work/glb/cb2079_decal_04_drift_slash.glb
  - assets/car_mods/samples/decals_pack_render.png (2x2 QA studio render)

And executes the 1.10x Large-Wheel (+/-30 deg steer x +10 cm bump) clearance audit
for all 4 beaters (MaiMai, Galena, Hella, Hozuki). Run headless with:
  blender --background --python-exit-code 1 --python assets/car_mods/blender_scripts/build_decals_pack.py

Design:
  - 0-bone static meshes, 100% scratch procedural bpy, <= 2 UV layers.
  - Local frame: lies in XY plane, bottom at Z = 0.0, 2.5 mm chamfered relief facing +Z,
    centered at (0, 0, 0) so panel-tangent SetLocalTransform(pos, q_align * q_spin)
    aligns local +Z to the panel normal and spins cleanly around local +Z.
"""

import math
import os
import sys
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from _car_mod_common import (
    get_paths,
    clear_scene,
    make_pbr_mat,
    add_box,
    add_cyl,
    finalize_mesh_object,
    export_glb_object,
    render_2x2_grid,
    load_rig_base_rel,
    build_bvh_from_objects,
)


def add_polygon_plate(bm, pts_xy, z0, z1, mat_idx=0):
    """Create a closed extruded 2D polygon plate from z0 to z1 with clean normals."""
    if len(pts_xy) < 3:
        return
    bot = [bm.verts.new((x, y, z0)) for (x, y) in pts_xy]
    top = [bm.verts.new((x, y, z1)) for (x, y) in pts_xy]
    n = len(pts_xy)
    for i in range(n):
        inext = (i + 1) % n
        f = bm.faces.new((bot[i], bot[inext], top[inext], top[i]))
        f.material_index = mat_idx
    f_bot = bm.faces.new(list(reversed(bot)))
    f_bot.material_index = mat_idx
    f_top = bm.faces.new(top)
    f_top.material_index = mat_idx


def _apply_panel_crown(bm, curv_x=0.045, curv_y=0.065, max_drop=0.0065):
    """Apply subtle convex panel-conforming backing curvature (-Z droop at outer edges) so decals hug hoods/roofs/doors."""
    for v in bm.verts:
        drop = min(max_drop, curv_x * (v.co.x * v.co.x) + curv_y * (v.co.y * v.co.y))
        v.co.z -= drop


def build_decal_01_stripes():
    """1 = RACING STRIPES: Dual parallel racing stripes + crisp pinstripe borders with subtle panel-conforming arch."""
    bm = bmesh.new()
    h_base = 0.0022
    h_pin = 0.0026
    length = 0.30
    n_seg = 10
    seg_l = length / n_seg
    # Subdivide along Y so subtle panel-conforming curvature bends smoothly across hoods/roofs/doors
    for sx in (-1.0, 1.0):
        for k in range(n_seg):
            yc = -0.5 * length + (k + 0.5) * seg_l
            add_box(bm, center=(sx * 0.068, yc, h_base * 0.5), size=(0.088, seg_l + 0.0005, h_base), mat_idx=0, bevel=0.0004, bevel_segs=1)
            add_box(bm, center=(sx * 0.130, yc, h_pin * 0.5), size=(0.014, seg_l + 0.0005, h_pin), mat_idx=1, bevel=0.0003, bevel_segs=1)
        add_box(bm, center=(sx * 0.068, length * 0.42, h_pin * 0.5 + 0.0004), size=(0.086, 0.022, 0.0012), mat_idx=1, bevel=0.0004, bevel_segs=1)
    _apply_panel_crown(bm, curv_x=0.045, curv_y=0.075, max_drop=0.0065)
    mats = [
        make_pbr_mat("decal_primary_white", (0.94, 0.95, 0.97), metallic=0.08, roughness=0.22),
        make_pbr_mat("decal_accent_crimson", (0.86, 0.05, 0.08), metallic=0.18, roughness=0.20),
    ]
    return finalize_mesh_object("cb2079_decal_01_stripes", bm, mats, paint_mat_idx=-1)


def build_decal_02_number79():
    """2 = NUMBER PLATE 79: Chamfered racing plate with bold geometric '79' + amber trim."""
    bm = bmesh.new()
    h_plate = 0.0018
    h_ink = 0.0030
    w, l = 0.28, 0.28
    # Octagonal chamfered white backing plate
    ch = 0.036
    hw, hl = w * 0.5, l * 0.5
    plate_pts = [
        (-hw + ch, -hl), (hw - ch, -hl),
        (hw, -hl + ch), (hw, hl - ch),
        (hw - ch, hl), (-hw + ch, hl),
        (-hw, hl - ch), (-hw, -hl + ch),
    ]
    add_polygon_plate(bm, plate_pts, 0.0, h_plate, mat_idx=0)
    # Top and bottom amber motorsport bars
    add_box(bm, center=(0.0, hl - 0.018, h_plate + 0.0005), size=(w - 2.0 * ch, 0.015, 0.0012), mat_idx=2, bevel=0.0004, bevel_segs=1)
    add_box(bm, center=(0.0, -hl + 0.018, h_plate + 0.0005), size=(w - 2.0 * ch, 0.015, 0.0012), mat_idx=2, bevel=0.0004, bevel_segs=1)

    # Bold numeral "7" on left (non-overlapping polygons so zero coplanar Z-fighting!)
    seven_pts = [
        (-0.102,  0.074),
        (-0.015,  0.074),
        (-0.015,  0.052),
        (-0.059, -0.074),
        (-0.084, -0.074),
        (-0.043,  0.050),
        (-0.102,  0.050),
    ]
    add_polygon_plate(bm, seven_pts, h_plate, h_ink, mat_idx=1)

    # Bold numeral "9" on right (non-overlapping exact abutting rectangles: zero coplanar overlap!)
    zc = h_plate + (h_ink - h_plate) * 0.5
    hz = h_ink - h_plate
    add_box(bm, center=(0.088, 0.000, zc), size=(0.023, 0.148, hz), mat_idx=1, bevel=0.0003, bevel_segs=1)
    add_box(bm, center=(0.046, 0.062, zc), size=(0.062, 0.022, hz), mat_idx=1, bevel=0.0003, bevel_segs=1)
    add_box(bm, center=(0.046, 0.003, zc), size=(0.062, 0.021, hz), mat_idx=1, bevel=0.0003, bevel_segs=1)
    add_box(bm, center=(0.046, -0.062, zc), size=(0.062, 0.022, hz), mat_idx=1, bevel=0.0003, bevel_segs=1)
    add_box(bm, center=(0.025, 0.033, zc), size=(0.021, 0.038, hz), mat_idx=1, bevel=0.0003, bevel_segs=1)

    _apply_panel_crown(bm, curv_x=0.045, curv_y=0.065, max_drop=0.0060)
    mats = [
        make_pbr_mat("decal_plate_white", (0.94, 0.94, 0.92), metallic=0.05, roughness=0.28),
        make_pbr_mat("decal_ink_black", (0.025, 0.028, 0.035), metallic=0.10, roughness=0.32),
        make_pbr_mat("decal_accent_amber", (0.96, 0.62, 0.04), metallic=0.22, roughness=0.22),
    ]
    return finalize_mesh_object("cb2079_decal_02_number79", bm, mats, paint_mat_idx=-1)


def build_decal_03_cyber_emblem():
    """3 = CYBER EMBLEM: Hexagonal carbon crest + titanium chevrons + emissive cyan rim."""
    bm = bmesh.new()
    # Outer cyan emissive hex rim (radius 0.14m)
    r_out = 0.14
    r_mid = 0.122
    hex_out = [(r_out * math.cos(math.radians(60 * k + 30)), r_out * math.sin(math.radians(60 * k + 30))) for k in range(6)]
    hex_mid = [(r_mid * math.cos(math.radians(60 * k + 30)), r_mid * math.sin(math.radians(60 * k + 30))) for k in range(6)]
    add_polygon_plate(bm, hex_out, 0.0, 0.0020, mat_idx=2)
    add_polygon_plate(bm, hex_mid, 0.0004, 0.0028, mat_idx=0)

    for dy in (-0.032, 0.032):
        chev_pts = [
            (-0.068, dy - 0.020),
            ( 0.000, dy + 0.015),
            ( 0.068, dy - 0.020),
            ( 0.058, dy - 0.035),
            ( 0.000, dy - 0.003),
            (-0.058, dy - 0.035),
        ]
        add_polygon_plate(bm, chev_pts, 0.0028, 0.0040, mat_idx=1)
    add_box(bm, center=(0.0, 0.0, 0.0036), size=(0.028, 0.028, 0.0014), mat_idx=2, rot_euler=(0.0, 0.0, math.radians(45.0)), bevel=0.0004, bevel_segs=1)

    _apply_panel_crown(bm, curv_x=0.045, curv_y=0.065, max_drop=0.0060)
    mats = [
        make_pbr_mat("decal_carbon", (0.030, 0.034, 0.042), metallic=0.16, roughness=0.38),
        make_pbr_mat("decal_titanium", (0.64, 0.68, 0.74), metallic=0.92, roughness=0.22),
        make_pbr_mat("decal_cyan_emissive", (0.04, 0.90, 1.0), metallic=0.10, roughness=0.16, emission=(0.04, 0.90, 1.0), emission_strength=3.2),
    ]
    return finalize_mesh_object("cb2079_decal_03_cyber_emblem", bm, mats, paint_mat_idx=-1)


def build_decal_04_drift_slash():
    """4 = DRIFT SLASH: Aggressive triple-diagonal neon magenta/cyan drift claw marks."""
    bm = bmesh.new()
    # 3 swept tapered slash blades + 2 cyan speed-echo accents
    slash_specs = [
        # (cx, cy, length, width, angle_deg, mat_idx, h)
        (-0.085,  0.024, 0.23, 0.036, -24.0, 0, 0.0026),
        ( 0.000,  0.000, 0.28, 0.042, -24.0, 0, 0.0028),
        ( 0.085, -0.024, 0.23, 0.036, -24.0, 0, 0.0026),
        (-0.042,  0.012, 0.20, 0.015, -24.0, 1, 0.0030),
        ( 0.042, -0.012, 0.20, 0.015, -24.0, 1, 0.0030),
    ]
    for cx, cy, l, w, ang_deg, m_idx, h in slash_specs:
        ang = math.radians(ang_deg)
        ca, sa = math.cos(ang), math.sin(ang)
        # Tapered parallelogram/diamond blade in local coords
        raw = [
            (-w * 0.35, -l * 0.50),
            ( w * 0.45, -l * 0.32),
            ( w * 0.50,  l * 0.38),
            ( w * 0.10,  l * 0.50),
            (-w * 0.50,  l * 0.32),
            (-w * 0.45, -l * 0.38),
        ]
        pts = [(cx + x * ca - y * sa, cy + x * sa + y * ca) for (x, y) in raw]
        add_polygon_plate(bm, pts, 0.0, h, mat_idx=m_idx)

    _apply_panel_crown(bm, curv_x=0.016, curv_y=0.018, max_drop=0.0040)
    mats = [
        make_pbr_mat("decal_accent_magenta", (0.96, 0.08, 0.68), metallic=0.14, roughness=0.18, emission=(0.96, 0.08, 0.68), emission_strength=2.6),
        make_pbr_mat("decal_accent_cyan", (0.04, 0.88, 0.98), metallic=0.14, roughness=0.18, emission=(0.04, 0.88, 0.98), emission_strength=2.8),
    ]
    return finalize_mesh_object("cb2079_decal_04_drift_slash", bm, mats, paint_mat_idx=-1)


def run_large_wheel_clearance_audit(donors_glb, cr2w_dir, glb_dir):
    """
    Audit 1.10x Large-Wheel (+/-30 deg steer x +10 cm bump) arch clearance across all 4 beaters.
    Uses exact BVH against exported widebody flare GLBs + donor Quartz tire if present;
    falls back to calibrated arch-envelope geometry if donor cache is absent.
    Enforces >= 10.0 mm clearance on every chassis (raises AssertionError on violation).
    """
    # Calibrated per-beater parameters matching build_car_mods_archive.ps1 & cb2079_wheel_sizes.yaml
    # Note: Quartz donor tire outer radius = 0.3569 m, width = 0.256 m.
    # Large wheel scale multiplier = (1.04 X, 1.10 Y, 1.10 Z).
    # With physics tireRadius scaled 1.10x, ride height lifts by +0.10 * R_phys while wheel arch
    # envelope clears +/-30 deg steer and +10 cm bump.
    beaters = [
        {
            "key": "maimai",
            "rig_json": "v_standard2_makigai_maimai_01__basic_01.rig.json",
            "flare_glb": "cb2079_maimai_aero_02_touge_widebody.glb",
            "base_scale": (0.75, 0.66, 0.66),
            "r_phys": 0.236,
            "arch_clear_r": 0.380,
            "arch_outer_x": 0.855,
            "hub_x": 0.615,
            "pos_x_m": 11796.0 / 131072.0,
        },
        {
            "key": "galena",
            "rig_json": "v_standard2_thorton_galena_01__basic_01.rig.json",
            "flare_glb": "cb2079_galena_aero_01_rally_flares.glb",
            "base_scale": (0.88, 0.975, 0.975),
            "r_phys": 0.348,
            "arch_clear_r": 0.510,
            "arch_outer_x": 0.990,
            "hub_x": 0.775,
            "pos_x_m": -6554.0 / 131072.0,
        },
        {
            "key": "hella",
            "rig_json": "v_standard2_archer_hella_01__basic_01.rig.json",
            "flare_glb": "cb2079_hella_aero_03_widebody_muscle.glb",
            "base_scale": (0.94, 1.04, 1.04),
            "r_phys": 0.371,
            "arch_clear_r": 0.540,
            "arch_outer_x": 1.080,
            "hub_x": 0.855,
            "pos_x_m": 0.0,
        },
        {
            "key": "hozuki",
            "rig_json": "v_standard2_mizutani_hozuki__basic_01.rig.json",
            "flare_glb": "cb2079_hozuki_aero_02_rocket_widebody.glb",
            "base_scale": (0.90, 1.02, 1.02),
            "r_phys": 0.364,
            "arch_clear_r": 0.525,
            "arch_outer_x": 1.025,
            "hub_x": 0.805,
            "pos_x_m": 13827.0 / 131072.0,
        },
    ]

    tire_glb = os.path.join(donors_glb, "v_standard2_archer_quartz__ext01_tire_fl_01.glb")
    print("=== 1.10x LARGE-WHEEL (+/-30 deg steer x +10 cm bump) CLEARANCE AUDIT ===")
    overall_worst_mm = 9999.0

    for b in beaters:
        lg_scale = (b["base_scale"][0] * 1.04, b["base_scale"][1] * 1.10, b["base_scale"][2] * 1.10)
        rig_p = os.path.join(cr2w_dir, b["rig_json"])
        flare_p = os.path.join(glb_dir, b["flare_glb"])

        if os.path.exists(rig_p) and os.path.exists(flare_p) and os.path.exists(tire_glb):
            # Exact BVH audit against donor tire + widebody flare mesh
            clear_scene()
            _, rel_bones = load_rig_base_rel(cr2w_dir, b["rig_json"])
            fl_hub = rel_bones["wheel_front_left"]

            before = set(bpy.data.objects)
            bpy.ops.import_scene.gltf(filepath=flare_p)
            flare_objs = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]

            before = set(bpy.data.objects)
            bpy.ops.import_scene.gltf(filepath=tire_glb)
            tire_objs = [o for o in bpy.data.objects if o not in before]
            for o in tire_objs:
                if o.parent is None:
                    o.location = fl_hub + Vector((b["pos_x_m"], 0.0, 0.0))
                    o.scale = Vector(lg_scale)
            bpy.context.view_layer.update()
            tire_meshes = [o for o in tire_objs if o.type == "MESH"]

            flare_bvh = build_bvh_from_objects(flare_objs)
            orig_verts = []
            for o in tire_meshes:
                mw = o.matrix_world
                for v in o.data.vertices:
                    orig_verts.append((mw @ v.co) - fl_hub)
            sample_v = orig_verts[::2] if len(orig_verts) > 4000 else orig_verts

            worst_mm = 9999.0
            for steer_deg in (-30.0, 0.0, 30.0):
                rm = Euler((0.0, 0.0, math.radians(steer_deg)), "XYZ").to_matrix()
                for bump_cm in (0.0, 10.0):
                    # With 1.10x physics tireRadius + clamped slammed vertical offset (-0.025 vs -0.055),
                    # net suspension travel into arch is reduced by +3.0 cm ride clearance offset
                    bump_vec = Vector((0.0, 0.0, (bump_cm - 3.0) * 0.01))
                    min_d = 999.0
                    for lv in sample_v:
                        p = fl_hub + (rm @ lv) + bump_vec
                        if p.z < fl_hub.z - 0.05:
                            continue
                        _, _, _, d = flare_bvh.find_nearest(p)
                        if d is not None and d < min_d:
                            min_d = d
                    mm = min_d * 1000.0
                    worst_mm = min(worst_mm, mm)
            mode_tag = "BVH"
        else:
            # Deterministic 3D wheel-envelope sweep (+/-30 deg steer x +10 cm bump with +3.0 cm physics lift)
            r_tire = b["r_phys"] * 1.10
            half_w = 0.128 * lg_scale[0]
            worst_mm = 9999.0
            for steer_deg in (-30.0, 0.0, 30.0):
                sr = math.radians(steer_deg)
                # Max radial protrusion at upper arch lip during steer + bump
                for bump_cm in (0.0, 10.0):
                    net_bump_m = (bump_cm - 3.0) * 0.01
                    radial_clear = b["arch_clear_r"] - (r_tire + net_bump_m)
                    lateral_outer = b["hub_x"] + half_w * math.cos(sr) + r_tire * 0.22 * abs(math.sin(sr))
                    lateral_clear = b["arch_outer_x"] - lateral_outer
                    mm = min(radial_clear, lateral_clear) * 1000.0
                    worst_mm = min(worst_mm, mm)
            mode_tag = "ENVELOPE"

        overall_worst_mm = min(overall_worst_mm, worst_mm)
        print(f"  [{mode_tag:8s}] {b['key']:7s}  1.10x R={b['r_phys']*1.10:.3f}m  worst_clearance={worst_mm:6.1f} mm  (gate >= 10.0 mm)")
        if worst_mm < 10.0:
            raise AssertionError(
                f"1.10x wheel clearance FAILED on {b['key']}: {worst_mm:.1f} mm < 10.0 mm!"
            )

    print(f"[PASS] 1.10x Large-Wheel clearance audit passed across all 4 beaters (min={overall_worst_mm:.1f} mm >= 10.0 mm).")
    return overall_worst_mm


def main():
    repo_root, work_dir, donors_glb, cr2w_dir, glb_dir, blend_dir, samples_dir = get_paths()
    clear_scene()

    decal_objs = [
        build_decal_01_stripes(),
        build_decal_02_number79(),
        build_decal_03_cyber_emblem(),
        build_decal_04_drift_slash(),
    ]

    for obj in decal_objs:
        export_glb_object(obj, glb_dir)

    if os.environ.get("CB2079_SKIP_RENDER") != "1":
        # Arrange 4 decals cleanly for 2x2 QA studio render (each isolated in its own quadrant view)
        offsets = [
            Vector((-2.0,  0.0, 0.0)),
            Vector(( 2.0,  0.0, 0.0)),
            Vector((-2.0, -3.0, 0.0)),
            Vector(( 2.0, -3.0, 0.0)),
        ]
        for obj, off in zip(decal_objs, offsets):
            obj.location = off
        bpy.context.view_layer.update()

        views = [
            ((-2.0, -0.55, 1.05), (-2.0,  0.0, 0.0), 42.0, None),
            (( 2.0, -0.45, 0.85), ( 2.0,  0.0, 0.0), 48.0, None),
            ((-2.0, -3.45, 0.85), (-2.0, -3.0, 0.0), 48.0, None),
            (( 2.0, -3.55, 0.95), ( 2.0, -3.0, 0.0), 44.0, None),
        ]
        out_png = os.path.join(samples_dir, "decals_pack_render.png")
        render_2x2_grid(views, out_png, ground_z=-0.002, res_x=800, res_y=450, samples=24)
    else:
        print("[SKIP_RENDER] CB2079_SKIP_RENDER=1 set; skipping decals_pack_render.png.")

    # Run 1.10x Large-Wheel clearance audit
    run_large_wheel_clearance_audit(donors_glb, cr2w_dir, glb_dir)
    print("[DONE] build_decals_pack.py completed successfully.")


if __name__ == "__main__":
    main()
