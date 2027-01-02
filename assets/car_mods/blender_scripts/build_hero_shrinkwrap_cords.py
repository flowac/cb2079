"""
Cyberpunk 2079 (Patch 2.51) - Hero Lore Car Shrinkwrap Orange Extension Cord Builder
Uses Blender's Shrinkwrap modifier (NEAREST_SURFACEPOINT, offset=0.005 m) on 8 exported vanilla
hero body_01.glb meshes to drape a safety-orange extension cord + black plug + 5 wrinkly silver-gray
duct-tape anchor strips from the left rear spoiler plug into the top-right (rear-top) corner of the
rear-left window (or front-left door window on 2-door MaiMai / Type-66).

Hero cars (mounted at (0,0,0), scale (1,1,1) on each hero .ent):
  1. panam    - Panam's Warhorse (Thorton Mackinaw Nomad)
  2. judy     - Judy's Van (Villefort Columbus)
  3. hella    - Archer Hella
  4. maimai   - Makigai MaiMai (2-door)
  5. galena   - Thorton Galena
  6. hozuki   - Mizutani Hozuki
  7. javelina - Quadra Type-66 Javelina (2-door)
  8. rowley   - Quadra Type-66 Jen Rowley (2-door)

Plus 1 universal generic arched cord:
  - cb2079_xmas_cord_generic.glb (mounted at $lipSpoilerPos / $aeroScale on all other ~90 cars)

Outputs:
  - %TEMP%/cb2079_blender_work/glb/cb2079_xmas_cord_<hero>.glb (x8)
  - %TEMP%/cb2079_blender_work/glb/cb2079_xmas_cord_generic.glb
  - assets/car_mods/samples/aero_hero_shrinkwrap_cords.png (4x2 grid, < 2 MB)
"""

import json
import math
import os
import random
import sys
import tempfile
import bpy
import bmesh
from mathutils import Vector, Matrix

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from _car_mod_common import (
    get_paths,
    clear_scene,
    collect_gltf_real_meshes,
    make_pbr_mat,
    add_box,
    build_bvh_from_objects,
    finalize_mesh_object,
    export_glb_object,
)
from build_aero_styling_pack import (
    add_tube_along_points,
    add_twisted_green_wire,
    add_xmas_socket,
    add_xmas_bulb,
    add_wrinkly_duct_tape_strip,
    _nearest_wavy_pt_and_dir,
    _ensure_all_mats_present,
    render_combo_grid,
)


# Normalized bounding-box control-point profiles per hero car:
# Each point is (frac_x_from_left, frac_y_from_rear, frac_z_from_bottom) where:
#   x = min_x * (1.0 - fx)   (fx=0 -> outermost left skin min_x, fx=0.3 -> 30% inward toward centerline)
#   y = min_y + fy * (max_y - min_y)  (fy=0 -> rear bumper, fy=1 -> front bumper)
#   z = min_z + fz * (max_z - min_z)  (fz=0 -> bottom, fz=1 -> roof)
HERO_SPECS = [
    # (key, display_name, control_pts[(fx, fy, fz)], sag_cm)
    # 1. Panam's Warhorse: pickup bed rail -> cab C-pillar -> top-rear corner of rear-left cab window
    ("panam", "Panam's Warhorse", [
        (0.18, 0.06, 0.56),
        (0.06, 0.16, 0.57),
        (0.04, 0.30, 0.58),
        (0.05, 0.42, 0.62),
        (0.10, 0.48, 0.78),
        (0.14, 0.52, 0.87),
    ], 2.4),
    # 2. Judy's Van: rear roof/tailgate -> high left roof shoulder -> top-rear corner of rear-left side window
    ("judy", "Judy's Van", [
        (0.20, 0.05, 0.78),
        (0.05, 0.12, 0.78),
        (0.03, 0.24, 0.76),
        (0.04, 0.38, 0.76),
        (0.06, 0.48, 0.80),
        (0.09, 0.54, 0.82),
    ], 2.6),
    # 3. Archer Hella: 4-door sedan trunk -> rear quarter shoulder -> C-pillar -> top-rear of rear-left window
    ("hella", "Archer Hella", [
        (0.20, 0.06, 0.60),
        (0.06, 0.14, 0.61),
        (0.04, 0.24, 0.63),
        (0.08, 0.33, 0.72),
        (0.14, 0.39, 0.85),
        (0.17, 0.43, 0.88),
    ], 2.2),
    # 4. Makigai MaiMai: tiny 2-door hatch -> rear hatch edge -> short pillar -> top-rear of front-left door window
    ("maimai", "Makigai MaiMai", [
        (0.20, 0.06, 0.66),
        (0.06, 0.16, 0.68),
        (0.05, 0.28, 0.72),
        (0.08, 0.38, 0.80),
        (0.12, 0.46, 0.86),
        (0.15, 0.52, 0.88),
    ], 1.8),
    # 5. Thorton Galena: compact 4-door hatch -> rear hatch shoulder -> C-pillar -> top-rear of rear-left window
    ("galena", "Thorton Galena", [
        (0.20, 0.06, 0.62),
        (0.06, 0.15, 0.64),
        (0.04, 0.26, 0.67),
        (0.08, 0.35, 0.76),
        (0.14, 0.42, 0.86),
        (0.16, 0.46, 0.88),
    ], 2.2),
    # 6. Mizutani Hozuki: 4-door boxy hatch -> rear hatch -> C-pillar -> top-rear of rear-left window
    ("hozuki", "Mizutani Hozuki", [
        (0.20, 0.06, 0.62),
        (0.06, 0.15, 0.64),
        (0.04, 0.26, 0.67),
        (0.08, 0.35, 0.76),
        (0.14, 0.42, 0.86),
        (0.16, 0.46, 0.88),
    ], 2.2),
    # 7. Quadra Type-66 Javelina: 2-door nomad coupe -> rear deck -> wide haunch -> top-rear of left door window
    ("javelina", "Type-66 Javelina", [
        (0.22, 0.06, 0.64),
        (0.08, 0.16, 0.65),
        (0.04, 0.28, 0.67),
        (0.09, 0.38, 0.75),
        (0.16, 0.45, 0.86),
        (0.19, 0.50, 0.88),
    ], 2.2),
    # 8. Quadra Type-66 Jen Rowley: 2-door muscle coupe -> rear deck -> quarter -> top-rear of left door window
    ("rowley", "Type-66 Jen Rowley", [
        (0.22, 0.06, 0.64),
        (0.08, 0.16, 0.65),
        (0.04, 0.28, 0.67),
        (0.09, 0.38, 0.75),
        (0.16, 0.45, 0.86),
        (0.19, 0.50, 0.88),
    ], 2.2),
]


def _mat_from_flat16(arr):
    return Matrix((
        (arr[0], arr[1], arr[2], arr[3]),
        (arr[4], arr[5], arr[6], arr[7]),
        (arr[8], arr[9], arr[10], arr[11]),
        (arr[12], arr[13], arr[14], arr[15]),
    ))


def import_and_join_full_exterior(hero_entry, glb_dir, key, body_mat):
    """Assemble ALL exterior donor GLBs (body + Hozuki body_player_01 + bumpers + hood + trunk + doors + glass) in Base-local SE(3) space."""
    bm = bmesh.new()
    n_parts = 0
    for part in hero_entry["parts"]:
        gp = os.path.join(glb_dir, part["glbKey"] + ".glb")
        if not os.path.exists(gp):
            continue
        before = set(bpy.data.objects)
        try:
            bpy.ops.import_scene.gltf(filepath=gp)
        except Exception as exc:
            print(f"  [WARN] Hero {key}: failed importing {part['glbKey']}.glb: {exc}")
            continue
        new_objs = [o for o in bpy.data.objects if o not in before]
        bpy.context.view_layer.update()
        se3 = _mat_from_flat16(part["mat"])
        for o in collect_gltf_real_meshes(new_objs):
            mw = se3 @ o.matrix_world
            me = o.data
            v_map = [bm.verts.new(mw @ v.co) for v in me.vertices]
            for p in me.polygons:
                try:
                    bm.faces.new([v_map[vi] for vi in p.vertices])
                except ValueError:
                    pass
            n_parts += 1
        for o in new_objs:
            me = o.data if o.type == "MESH" else None
            bpy.data.objects.remove(o, do_unlink=True)
            if me is not None and me.users == 0:
                bpy.data.meshes.remove(me)

    assert len(bm.verts) > 0 and n_parts > 0, f"Hero {key}: assembled full exterior has 0 geometry!"
    me_out = bpy.data.meshes.new(f"hero_body_{key}_mesh")
    bm.to_mesh(me_out)
    bm.free()
    body_obj = bpy.data.objects.new(f"hero_body_{key}", me_out)
    bpy.context.scene.collection.objects.link(body_obj)
    body_obj.data.materials.append(body_mat)
    for poly in body_obj.data.polygons:
        poly.use_smooth = True
    bpy.context.view_layer.update()
    print(f"  [HERO FULL EXTERIOR] {key:8s}: {n_parts} assembled parts (solid+glass), {len(body_obj.data.vertices):,} verts")
    return body_obj


def sample_catmull_rom(ctrl_pts, n_samples=48):
    """Smoothly interpolate n_samples points along ctrl_pts."""
    pts = [Vector(p) for p in ctrl_pts]
    n = len(pts)
    out = []
    for s in range(n_samples):
        u = s / (n_samples - 1)
        seg_f = u * (n - 1)
        idx = min(n - 2, int(seg_f))
        t = seg_f - idx
        p0 = pts[max(0, idx - 1)]
        p1 = pts[idx]
        p2 = pts[idx + 1]
        p3 = pts[min(n - 1, idx + 2)]
        t2 = t * t
        t3 = t2 * t
        p = 0.5 * (
            (2.0 * p1)
            + (-p0 + p2) * t
            + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
            + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
        )
        out.append(p)
    return out


def shrinkwrap_points_to_body(raw_pts, body_obj, offset=0.005):
    """Apply real Blender Shrinkwrap modifier (NEAREST_SURFACEPOINT, offset=0.005m) and return baked points."""
    me = bpy.data.meshes.new("tmp_cord_guide")
    me.from_pydata([(p.x, p.y, p.z) for p in raw_pts], [(i, i + 1) for i in range(len(raw_pts) - 1)], [])
    guide_obj = bpy.data.objects.new("tmp_cord_guide_obj", me)
    bpy.context.scene.collection.objects.link(guide_obj)

    sw = guide_obj.modifiers.new(name="CordShrinkwrap", type="SHRINKWRAP")
    sw.wrap_method = "NEAREST_SURFACEPOINT"
    sw.wrap_mode = "OUTSIDE_SURFACE"
    sw.target = body_obj
    sw.offset = offset

    bpy.context.view_layer.update()
    depsgraph = bpy.context.evaluated_depsgraph_get()
    eval_obj = guide_obj.evaluated_get(depsgraph)
    eval_me = eval_obj.to_mesh()
    shrunk = [Vector(v.co) for v in eval_me.vertices]
    eval_obj.to_mesh_clear()

    bpy.data.objects.remove(guide_obj, do_unlink=True)
    bpy.data.meshes.remove(me)
    return shrunk


def build_hero_cord(key, ctrl_fracs, sag_cm, body_obj, cord_mats, wrap_mats_a, wrap_mats_b, seed):
    """
    Build THREE cleanly split static meshes for one hero car:
      1. cb2079_xmas_cord_<hero>        : Shrinkwrap safety-orange extension cord + black plug + 5 conformal flush duct-tape anchors
      2. cb2079_xmas_hero_wrap_<hero>_a : Conformal flush duct tape + twisted green wire + ALL ribbed sockets + dead & steady Phase A bulbs
      3. cb2079_xmas_hero_wrap_<hero>_b : Flickering Phase B multicolor bulbs + EV=16.0 overdriven bulbs (toggled at 2-12 Hz in REDscript)
    """
    rng = random.Random(seed)
    verts_co = [v.co for v in body_obj.data.vertices]
    min_x = min(v.x for v in verts_co)
    max_x = max(v.x for v in verts_co)
    min_y = min(v.y for v in verts_co)
    max_y = max(v.y for v in verts_co)
    min_z = min(v.z for v in verts_co)
    max_z = max(v.z for v in verts_co)

    dx_len = max_y - min_y
    dz_h = max_z - min_z
    ctrl_world = []
    for (fx, fy, fz) in ctrl_fracs:
        wx = min_x * (1.0 - fx)
        wy = min_y + fy * dx_len
        wz = min_z + fz * dz_h
        ctrl_world.append(Vector((wx, wy, wz)))

    raw_pts = sample_catmull_rom(ctrl_world, n_samples=48)
    shrunk_pts = shrinkwrap_points_to_body(raw_pts, body_obj, offset=0.0080)

    # 5 pinned duct-tape anchor indices along the 48-point orange extension cord
    tape_indices = [5, 14, 24, 34, 42]
    tape_set = set(tape_indices)

    # Subtle realistic gravity sag (-0.8..-1.4 cm) between tape anchors, clamped strictly outside body skin (zero clip!)
    sag_m = min(0.013, sag_cm * 0.0055)
    bvh = build_bvh_from_objects([body_obj])
    body_center_c = Vector((0.5 * (min_x + max_x), 0.5 * (min_y + max_y), 0.5 * (min_z + max_z)))
    z_spine_c = min_z + 0.32 * dz_h
    final_pts = []
    for i, p in enumerate(shrunk_pts):
        q = p.copy()
        if i in range(6, 42) and i not in tape_set:
            d_near = min(abs(i - ti) for ti in tape_indices)
            sag_frac = math.sin(min(1.0, d_near / 5.0) * math.pi * 0.5)
            q.z -= sag_m * sag_frac * rng.uniform(0.60, 0.90)
        loc_n, norm_n, _, d_n = bvh.find_nearest(q)
        if loc_n is not None and d_n < 0.0076:
            out_v = Vector((loc_n.x - body_center_c.x, 0.20 * (loc_n.y - body_center_c.y), max(0.0, loc_n.z - z_spine_c)))
            out_v = out_v.normalized() if out_v.length > 1e-4 else Vector((-0.85, 0.0, 0.52)).normalized()
            q = loc_n + out_v * 0.0080
        final_pts.append(q)

    # Gently tuck final 2 points toward the rear-left window seal WITHOUT penetrating glass!
    final_pts[-2].x += 0.001
    final_pts[-1].x += 0.002

    # Programmatic Shrinkwrap proximity assertions
    max_anchor_d = 0.0
    for ti in tape_indices:
        _, _, _, d = bvh.find_nearest(final_pts[ti])
        if d is not None:
            max_anchor_d = max(max_anchor_d, d)
    max_span_d = 0.0
    for i in range(0, len(final_pts) - 2):
        _, _, _, d = bvh.find_nearest(final_pts[i])
        if d is not None:
            max_span_d = max(max_span_d, d)
    assert max_anchor_d <= 0.025, f"{key}: Shrinkwrap anchor too far from body ({max_anchor_d*100:.1f} cm)"
    assert max_span_d <= 0.060, f"{key}: Cord mid-span too far from body ({max_span_d*100:.1f} cm)"
    assert final_pts[0].x < -0.20 and final_pts[-1].x < -0.20, f"{key}: Cord not on left (-X) side!"
    print(f"[SHRINKWRAP PASS] {key:8s}: anchor_max={max_anchor_d*100:.2f}cm, span_max={max_span_d*100:.2f}cm, "
          f"start=({final_pts[0].x:.2f},{final_pts[0].y:.2f},{final_pts[0].z:.2f}) -> "
          f"end=({final_pts[-1].x:.2f},{final_pts[-1].y:.2f},{final_pts[-1].z:.2f})")

    # Build Mesh 1 (cord only): 0=xmas_cord_orange, 1=xmas_plug_black, 2=xmas_duct_tape
    bm_cord = bmesh.new()
    add_tube_along_points(bm_cord, final_pts, radius=0.0055, mat_idx=0, segments=7, closed=False)

    # Molded black plug connector at the spoiler-side start
    p_start = final_pts[0]
    t_start = (final_pts[1] - final_pts[0]).normalized()
    q_plug = Vector((0.0, 1.0, 0.0)).rotation_difference(t_start).to_euler("XYZ")
    add_box(bm_cord, p_start - t_start * 0.015, (0.024, 0.042, 0.020), mat_idx=1, rot_euler=q_plug, bevel=0.003, bevel_segs=1)

    # 5 conformal flush silver-gray duct-tape anchor rectangles pinning the orange extension cord directly to car body
    for ti in tape_indices:
        p = final_pts[ti]
        t_cord = (final_pts[min(len(final_pts) - 1, ti + 1)] - final_pts[max(0, ti - 1)]).normalized()
        loc, norm, _, _ = bvh.find_nearest(p)
        out_hint = Vector((p.x - body_center_c.x, 0.20 * (p.y - body_center_c.y), max(0.0, p.z - z_spine_c)))
        out_hint = out_hint.normalized() if out_hint.length > 1e-4 else Vector((-0.85, 0.0, 0.52)).normalized()
        n_surf = norm.normalized() if (norm is not None and norm.length > 1e-4) else out_hint.copy()
        if n_surf.dot(out_hint) < 0.0:
            n_surf = -n_surf
        cross_t = n_surf.cross(t_cord)
        if cross_t.length < 1e-4:
            cross_t = Vector((0.0, 0.0, 1.0))
        cross_t.normalize()
        crooked_t = (cross_t + t_cord * rng.uniform(-0.22, 0.22)).normalized()
        add_wrinkly_duct_tape_strip(
            bm_cord, p, tangent_vec=crooked_t, normal_vec=n_surf,
            length=0.092, width=0.044, mat_idx=2, rng=rng, curl=0.0005,
            target_bvh=bvh, wire_pt=p, wire_dir=t_cord, wire_radius=0.0056,
            wire_clearance=0.0012, skin_clearance=0.0014, outward_hint=out_hint
        )
    # Guard ONLY stray cord/plug/tape vertices that dip below 1.20 mm (preserves flush 1.2..2.2 mm duct tape!)
    for v in bm_cord.verts:
        out_v = Vector((v.co.x - body_center_c.x, 0.20 * (v.co.y - body_center_c.y), max(0.0, v.co.z - z_spine_c)))
        out_v = out_v.normalized() if out_v.length > 1e-4 else Vector((-0.85, 0.0, 0.52)).normalized()
        for _ in range(48):
            loc_n, norm_n, _, d_n = bvh.find_nearest(v.co)
            if loc_n is None:
                break
            delta = v.co - loc_n
            proj = delta.dot(out_v)
            if d_n >= 0.00120 and proj >= 0.0005:
                break
            if delta.length > 1e-5 and delta.dot(out_v) > 0.15 * delta.length:
                step_dir = delta.normalized()
                step_len = max(0.0006, 0.00130 - d_n)
            elif norm_n is not None and norm_n.length > 1e-5 and norm_n.dot(out_v) > 0.15:
                step_dir = norm_n.normalized()
                step_len = max(0.0012, 0.00140 - d_n)
            else:
                step_dir = out_v
                step_len = max(0.0025, 0.00150 - proj)
            v.co += step_dir * step_len
    min_cord_cl = min((bvh.find_nearest(v.co)[3] for v in bm_cord.verts), default=0.01)
    assert min_cord_cl >= 0.0010, f"{key}: cord vertex clips full exterior ({min_cord_cl*1000:.2f}mm < 1.0mm)!"
    _ensure_all_mats_present(bm_cord, len(cord_mats), anchor=final_pts[0])
    cord_obj = finalize_mesh_object(f"cb2079_xmas_cord_{key}", bm_cord, cord_mats, paint_mat_idx=-1)

    # Build Mesh 2a (_a base/steady): 0=xmas_duct_tape, 1=xmas_wire_green, 2=xmas_bulb_dead, 3=red, 4=green, 5=blue, 6=yellow
    # Build Mesh 2b (_b flicker+EV16): 0=red, 1=green, 2=blue, 3=yellow, 4=overdrive(EV16)
    bm_a = bmesh.new()
    bm_b = bmesh.new()

    # 11-12 Dense Multi-Pass Sloppy Shrinkwrap Loops tailored per body shape (pickup / van / hatchback / sedan-coupe)
    # blanketing the ACTUAL REAR (-Y) HALF OF EVERY ROOF all the way to the rear roof header/tailgate top edge
    # + both C-pillars + rear quarter shoulders (strictly on solid exterior body_01.mesh, zero window/trunk voids!)
    if key == "panam":
        wrap_loops_fracs = [
            # Dense Rear Cab Roof + Rear Header Passes (5 passes, fy=0.40..0.62)
            [(0.18, 0.41, 0.94), (0.38, 0.47, 0.97), (0.62, 0.55, 0.97), (0.82, 0.62, 0.95)],
            [(0.82, 0.41, 0.94), (0.60, 0.48, 0.97), (0.38, 0.55, 0.97), (0.18, 0.62, 0.95)],
            [(0.16, 0.42, 0.94), (0.50, 0.40, 0.98), (0.84, 0.42, 0.94)],
            [(0.17, 0.48, 0.95), (0.50, 0.46, 0.98), (0.83, 0.48, 0.95)],
            [(0.18, 0.55, 0.96), (0.50, 0.53, 0.98), (0.82, 0.55, 0.96)],
            # Rear Cab Header + Both C-Pillars + Both Pickup Bed Rails (6 passes)
            [(0.06, 0.42, 0.66), (0.12, 0.43, 0.84), (0.18, 0.43, 0.95), (0.50, 0.42, 0.97), (0.82, 0.43, 0.95), (0.90, 0.43, 0.82), (0.95, 0.41, 0.65)],
            [(0.04, 0.08, 0.58), (0.03, 0.22, 0.59), (0.04, 0.37, 0.62), (0.10, 0.44, 0.80), (0.16, 0.54, 0.94), (0.18, 0.65, 0.95)],
            [(0.03, 0.08, 0.52), (0.02, 0.18, 0.46), (0.02, 0.28, 0.56), (0.03, 0.39, 0.50), (0.06, 0.44, 0.68)],
            [(0.04, 0.12, 0.57), (0.03, 0.26, 0.54), (0.05, 0.40, 0.60)],
            [(0.96, 0.09, 0.58), (0.97, 0.24, 0.59), (0.95, 0.38, 0.64), (0.88, 0.45, 0.82)],
            [(0.96, 0.10, 0.52), (0.98, 0.24, 0.48), (0.96, 0.38, 0.56)],
        ]
    elif key == "judy":
        wrap_loops_fracs = [
            # Dense REAR HALF (-Y) of Van Roof all the way back to rear roof lip (fy=0.05..0.44, 7 passes!)
            [(0.10, 0.06, 0.94), (0.50, 0.05, 0.98), (0.90, 0.06, 0.94)],
            [(0.10, 0.13, 0.95), (0.50, 0.11, 0.98), (0.90, 0.13, 0.95)],
            [(0.10, 0.21, 0.95), (0.50, 0.19, 0.98), (0.90, 0.21, 0.95)],
            [(0.10, 0.30, 0.95), (0.50, 0.28, 0.98), (0.90, 0.30, 0.95)],
            [(0.10, 0.07, 0.94), (0.36, 0.18, 0.98), (0.64, 0.30, 0.98), (0.88, 0.44, 0.95)],
            [(0.90, 0.07, 0.94), (0.64, 0.18, 0.98), (0.36, 0.30, 0.98), (0.10, 0.44, 0.95)],
            [(0.10, 0.40, 0.95), (0.50, 0.38, 0.98), (0.88, 0.42, 0.95), (0.50, 0.56, 0.98), (0.12, 0.62, 0.94)],
            # Van Roof Rails + Solid Upper Rear Side Walls (4 passes)
            [(0.08, 0.06, 0.92), (0.08, 0.24, 0.95), (0.10, 0.46, 0.96), (0.14, 0.68, 0.93)],
            [(0.04, 0.07, 0.84), (0.02, 0.18, 0.80), (0.02, 0.32, 0.86), (0.04, 0.44, 0.82)],
            [(0.04, 0.08, 0.72), (0.02, 0.20, 0.66), (0.02, 0.34, 0.74), (0.03, 0.46, 0.68)],
            [(0.92, 0.06, 0.92), (0.92, 0.24, 0.95), (0.90, 0.46, 0.95)],
        ]
    elif key in ("galena", "hozuki", "maimai"):
        # Hatchbacks: solid roof extends far back to fy=0.14..0.54!
        y_rear = 0.16 if key == "maimai" else 0.14
        wrap_loops_fracs = [
            # Dense REAR HALF (-Y) of Hatchback Roof all the way to rear hatch roof header (6 passes!)
            [(0.18, y_rear,        0.93), (0.50, y_rear - 0.01, 0.97), (0.82, y_rear,        0.93)],
            [(0.18, y_rear + 0.08, 0.95), (0.50, y_rear + 0.06, 0.98), (0.82, y_rear + 0.08, 0.95)],
            [(0.18, y_rear + 0.16, 0.96), (0.50, y_rear + 0.14, 0.98), (0.82, y_rear + 0.16, 0.96)],
            [(0.18, y_rear + 0.25, 0.96), (0.50, y_rear + 0.23, 0.98), (0.82, y_rear + 0.25, 0.96)],
            [(0.18, y_rear + 0.02, 0.94), (0.40, y_rear + 0.14, 0.98), (0.62, y_rear + 0.26, 0.98), (0.82, y_rear + 0.36, 0.95)],
            [(0.82, y_rear + 0.02, 0.94), (0.60, y_rear + 0.14, 0.98), (0.38, y_rear + 0.26, 0.98), (0.18, y_rear + 0.36, 0.95)],
            # Solid Left & Right Roof Rails + C-Pillars + Lower Rear Quarter Panels (zero window/hatch crossings!)
            [(0.05, 0.10, 0.60), (0.07, 0.16, 0.76), (0.14, y_rear + 0.04, 0.93), (0.18, y_rear + 0.22, 0.96), (0.18, y_rear + 0.40, 0.94)],
            [(0.04, 0.08, 0.54), (0.02, 0.16, 0.52), (0.02, 0.26, 0.58), (0.05, 0.34, 0.62)],
            [(0.95, 0.10, 0.60), (0.93, 0.16, 0.76), (0.86, y_rear + 0.04, 0.93), (0.82, y_rear + 0.22, 0.96), (0.82, y_rear + 0.40, 0.94)],
            [(0.96, 0.08, 0.54), (0.98, 0.16, 0.52), (0.98, 0.26, 0.58), (0.95, 0.34, 0.62)],
        ]
    else:
        # Sedans & Coupes (hella, javelina, rowley): rear roof spans fy=0.28..0.58
        wrap_loops_fracs = [
            # Dense REAR HALF (-Y) of Roof + Rear Roof Header Criss-Cross & Wrap-Around (6 passes!)
            [(0.18, 0.29, 0.92), (0.50, 0.27, 0.96), (0.82, 0.29, 0.92)],
            [(0.18, 0.36, 0.94), (0.50, 0.34, 0.98), (0.82, 0.36, 0.94)],
            [(0.18, 0.44, 0.96), (0.50, 0.42, 0.98), (0.82, 0.44, 0.96)],
            [(0.18, 0.52, 0.96), (0.50, 0.50, 0.98), (0.82, 0.52, 0.96)],
            [(0.18, 0.30, 0.93), (0.40, 0.40, 0.98), (0.62, 0.50, 0.98), (0.82, 0.60, 0.94)],
            [(0.82, 0.30, 0.93), (0.60, 0.40, 0.98), (0.38, 0.50, 0.98), (0.18, 0.60, 0.94)],
            # Both Left & Right C-Pillars + Rear Quarter Shoulders (5 passes)
            [(0.04, 0.10, 0.62), (0.03, 0.20, 0.66), (0.09, 0.28, 0.80), (0.16, 0.34, 0.93), (0.18, 0.48, 0.96), (0.18, 0.62, 0.93)],
            [(0.04, 0.08, 0.56), (0.02, 0.17, 0.52), (0.02, 0.27, 0.60), (0.05, 0.35, 0.64)],
            [(0.04, 0.12, 0.64), (0.06, 0.23, 0.72), (0.12, 0.31, 0.86), (0.18, 0.38, 0.94)],
            [(0.96, 0.10, 0.62), (0.97, 0.20, 0.66), (0.91, 0.28, 0.80), (0.84, 0.34, 0.93), (0.82, 0.48, 0.96)],
            [(0.96, 0.08, 0.56), (0.98, 0.18, 0.56), (0.94, 0.28, 0.72), (0.85, 0.35, 0.90)],
        ]
    body_center = Vector((0.5 * (min_x + max_x), 0.5 * (min_y + max_y), 0.5 * (min_z + max_z)))
    z_spine = min_z + 0.32 * dz_h

    def _outward_clear(pt):
        loc_n, norm_n, _, d_n = bvh.find_nearest(pt)
        if loc_n is None or norm_n is None:
            return None, None, 1.0
        nn = norm_n.normalized()
        # Use fixed surface point loc_n relative to car interior spine so outward orientation is 100% invariant!
        out_ref = Vector((
            loc_n.x - body_center.x,
            0.30 * (loc_n.y - body_center.y),
            max(0.0, loc_n.z - z_spine),
        ))
        if out_ref.length < 1e-4:
            out_ref = Vector((0.0, 0.0, 1.0))
        if nn.dot(out_ref) < 0.0:
            nn = -nn
        return loc_n, nn, (pt - loc_n).dot(nn)

    bulb_color_idx = 0
    for l_idx, l_fracs in enumerate(wrap_loops_fracs):
        l_world = []
        for (fx, fy, fz) in l_fracs:
            wx = min_x + fx * (max_x - min_x)
            wy = min_y + fy * dx_len
            wz = min_z + fz * dz_h
            l_world.append(Vector((wx, wy, wz)))
        # Smooth 28-sample Shrinkwrap curve at 8.5 mm offset (close body hug with zero clip, < 58,000 verts/submesh!)
        l_raw = sample_catmull_rom(l_world, n_samples=28)
        l_shrunk = shrinkwrap_points_to_body(l_raw, body_obj, offset=0.0085)
        l_pts = []
        l_norms = []
        l_tape_idx = [5, 14, 23]
        for i, p in enumerate(l_shrunk):
            q = p.copy()
            if i not in l_tape_idx and 2 <= i <= 25:
                q.z -= 0.005 * math.sin((i % 8) / 8.0 * math.pi)
            loc_n, nn, s_cl = _outward_clear(q)
            if loc_n is not None and s_cl < 0.0076:
                q = loc_n + nn * 0.0085
            l_pts.append(q)
            l_norms.append(nn if nn is not None else Vector((0.0, 0.0, 1.0)))

        wavy_pts, wavy_norms = add_twisted_green_wire(
            bm_a, l_pts, rng, strand_r=0.0024, twist_r=0.0026, pitch=0.064, mat_idx=1,
            messiness=0.58, sample_step=0.019, normals=l_norms,
            target_bvh=bvh, min_clear=0.0076, max_clear=0.016,
            body_center=body_center, z_spine=z_spine
        )

        # Place bold real pointy mini Christmas bulbs DIRECTLY on wavy_pts, split cleanly into _a (steady/dead) & _b (flicker/EV16)!
        acc_s = 0.0
        bulb_step = 0.145
        next_s = 0.08
        for i in range(1, len(wavy_pts) - 1):
            acc_s += (wavy_pts[i] - wavy_pts[i - 1]).length
            if acc_s < next_s:
                continue
            next_s = acc_s + bulb_step
            p = wavy_pts[i]
            _, n_out, _ = _outward_clear(p)
            if n_out is None:
                n_out = wavy_norms[i]
            n_crooked = (n_out + Vector((rng.uniform(-0.26, 0.26), rng.uniform(-0.26, 0.26), rng.uniform(-0.16, 0.16)))).normalized()
            if n_crooked.dot(n_out) < 0.45:
                n_crooked = n_out
            # Ensure bulb tip & socket base clear full exterior without needing per-vertex detach pushes
            if bvh.find_nearest(p + n_crooked * 0.036)[3] < 0.004 or bvh.find_nearest(p + n_crooked * 0.018)[3] < 0.004:
                n_crooked = n_out
            if bvh.find_nearest(p - n_crooked * 0.002)[3] < 0.0014:
                loc_p, norm_p, _, d_p = bvh.find_nearest(p)
                if loc_p is not None and d_p < 0.0045:
                    n_crooked = (p - loc_p).normalized() if (p - loc_p).length > 1e-5 else n_out
            roll = rng.random()
            if roll < 0.25:
                # ~25% dead dark glass bulb on _a
                add_xmas_bulb(bm_a, p, n_crooked, socket_mat_idx=1, bulb_mat_idx=2, radius=0.0074, length=0.027)
            elif roll < 0.56:
                # ~31% steady multicolor bulb on _a
                add_xmas_bulb(bm_a, p, n_crooked, socket_mat_idx=1, bulb_mat_idx=3 + (bulb_color_idx % 4), radius=0.0078, length=0.029)
            elif roll < 0.80:
                # ~24% flickering multicolor bulb on _b (ribbed green socket stays on _a!)
                add_xmas_socket(bm_a, p, n_crooked, socket_mat_idx=1)
                add_xmas_bulb(bm_b, p, n_crooked, socket_mat_idx=None, bulb_mat_idx=(bulb_color_idx % 4), radius=0.0078, length=0.029)
            else:
                # ~20% EV=16.0 extra-bright overdriven surge bulb on _b (ribbed green socket stays on _a!)
                add_xmas_socket(bm_a, p, n_crooked, socket_mat_idx=1)
                add_xmas_bulb(bm_b, p, n_crooked, socket_mat_idx=None, bulb_mat_idx=4, radius=0.0086, length=0.032)
            bulb_color_idx += 1

        # Pin each light wrap loop with 3 conformal flush silver-gray duct-tape strips over actual wavy_pts!
        for ti in l_tape_idx:
            anchor_ref = l_pts[ti]
            wp, wdir = _nearest_wavy_pt_and_dir(wavy_pts, lambda p: (p - anchor_ref).length)
            _, n_s, _ = _outward_clear(wp)
            if n_s is None:
                n_s = Vector((0.0, 0.0, 1.0))
            ct = n_s.cross(wdir)
            if ct.length < 1e-4:
                ct = Vector((1.0, 0.0, 0.0))
            ct.normalize()
            add_wrinkly_duct_tape_strip(
                bm_a, wp, tangent_vec=ct, normal_vec=n_s,
                length=0.088, width=0.042, mat_idx=0, rng=rng, curl=0.0005,
                target_bvh=bvh, wire_pt=wp, wire_dir=wdir, wire_radius=0.0052,
                wire_clearance=0.0012, skin_clearance=0.0014, outward_hint=n_s
            )

    def _spine_out_dir(pt):
        v_out = Vector((
            pt.x - body_center.x,
            0.22 * (pt.y - body_center.y),
            max(0.0, pt.z - z_spine),
        ))
        return v_out.normalized() if v_out.length > 1e-4 else Vector((0.0, 0.0, 1.0))

    # Guard ONLY stray vertices dipping below 1.20 mm clearance.
    # For bulbs/sockets, translate the whole bulb/socket pair minimally if needed, NEVER pushing bulbs off wire!
    # First collect tape-only vertices (mat_idx == 0 in bm_a) and non-tape vertices separately.
    n_pushed = 0
    for bm_cur in (bm_a, bm_b):
        for v in bm_cur.verts:
            loc_n, norm_n, _, d_n = bvh.find_nearest(v.co)
            if loc_n is None or d_n >= 0.00120:
                continue
            out_dir = _spine_out_dir(v.co)
            for _ in range(48):
                loc_n, norm_n, _, d_n = bvh.find_nearest(v.co)
                if loc_n is None or d_n >= 0.00125:
                    break
                delta = v.co - loc_n
                proj = delta.dot(out_dir)
                if delta.length > 1e-5 and delta.dot(out_dir) > 0.15 * delta.length:
                    step_dir = delta.normalized()
                    step_len = max(0.0005, 0.00130 - d_n)
                elif norm_n is not None and norm_n.length > 1e-5 and norm_n.dot(out_dir) > 0.15:
                    step_dir = norm_n.normalized()
                    step_len = max(0.0010, 0.00135 - d_n)
                else:
                    step_dir = out_dir
                    step_len = max(0.0020, 0.00145 - proj)
                v.co += step_dir * step_len
                n_pushed += 1

    # Hard programmatic zero-clip assertion on EVERY vertex of both _a and _b (>= 1.0 mm outside FULL assembled exterior!)
    min_clear = 999.0
    n_clipped = 0
    for bm_cur in (bm_a, bm_b):
        for v in bm_cur.verts:
            loc_n, _, _, d_n = bvh.find_nearest(v.co)
            if loc_n is not None:
                min_clear = min(min_clear, d_n)
                if d_n < 0.0010:
                    n_clipped += 1
    assert n_clipped == 0, f"{key}: {n_clipped} hero wrap vertices clipped full exterior (< 1.0mm clearance, min={min_clear*1000:.2f}mm)!"
    print(f"[ZERO-CLIP FULL-EXTERIOR PASS] {key:8s}: a_verts={len(bm_a.verts)}, b_verts={len(bm_b.verts)}, push_steps={n_pushed}, min_dist={min_clear*1000:.2f}mm")

    _ensure_all_mats_present(bm_a, len(wrap_mats_a), anchor=final_pts[0] + Vector((-0.025, 0.0, 0.025)))
    _ensure_all_mats_present(bm_b, len(wrap_mats_b), anchor=final_pts[0] + Vector((-0.025, 0.0, 0.025)))
    wrap_a_obj = finalize_mesh_object(f"cb2079_xmas_hero_wrap_{key}_a", bm_a, wrap_mats_a, paint_mat_idx=-1)
    wrap_b_obj = finalize_mesh_object(f"cb2079_xmas_hero_wrap_{key}_b", bm_b, wrap_mats_b, paint_mat_idx=-1)

    # Hard REDengine 16-bit index guard: count exact glTF UV-split verts per material (< 58000, WolvenKit cap=65535)!
    for w_obj in (wrap_a_obj, wrap_b_obj):
        uv_data = w_obj.data.uv_layers.active.data if w_obj.data.uv_layers.active else None
        mat_split = {}
        for poly in w_obj.data.polygons:
            s = mat_split.setdefault(poly.material_index, set())
            for li in poly.loop_indices:
                vi = w_obj.data.loops[li].vertex_index
                if uv_data is not None:
                    uv = uv_data[li].uv
                    s.add((vi, round(uv.x, 4), round(uv.y, 4)))
                else:
                    s.add(vi)
        max_sub_v = max((len(s) for s in mat_split.values()), default=0)
        assert max_sub_v < 58000, f"{w_obj.name}: glTF UV-split submesh has {max_sub_v} verts (>= 58000 REDengine 16-bit safety cap)!"
        print(f"[SUBMESH CAP PASS] {w_obj.name:34s}: max_gltf_submesh_verts={max_sub_v} (< 58000)")
    return cord_obj, wrap_a_obj, wrap_b_obj


def build_generic_cord(cord_mats):
    """Universal generic arched safety-orange extension cord for the remaining ~90 cars (mounted at $lipSpoilerPos)."""
    bm = bmesh.new()
    rng = random.Random(207999)
    ctrl = [
        Vector((-0.78, -0.05, 0.06)),
        Vector((-0.84, 0.14, 0.02)),
        Vector((-0.86, 0.42, -0.03)),
        Vector((-0.84, 0.72, 0.04)),
        Vector((-0.79, 0.96, 0.18)),
        Vector((-0.72, 1.12, 0.26)),
    ]
    pts = sample_catmull_rom(ctrl, n_samples=36)
    add_tube_along_points(bm, pts, radius=0.0055, mat_idx=0, segments=7, closed=False)
    add_box(bm, pts[0] + Vector((0.0, -0.015, 0.0)), (0.024, 0.042, 0.020), mat_idx=1, bevel=0.003, bevel_segs=1)
    for ti in (6, 15, 24, 31):
        p = pts[ti]
        t_c = (pts[min(len(pts) - 1, ti + 1)] - pts[max(0, ti - 1)]).normalized()
        add_wrinkly_duct_tape_strip(
            bm, p,
            tangent_vec=(0.0, 0.2, 1.0), normal_vec=(-0.85, 0.0, 0.52),
            length=0.092, width=0.044, mat_idx=2, rng=rng, curl=0.0005,
            wire_pt=p, wire_dir=t_c, wire_radius=0.0056, skin_clearance=0.0012
        )
    _ensure_all_mats_present(bm, len(cord_mats), anchor=pts[0])
    return finalize_mesh_object("cb2079_xmas_cord_generic", bm, cord_mats, paint_mat_idx=-1)


def main():
    _, work_dir, _, _, glb_dir, _, samples_dir = get_paths()
    hero_dir = os.environ.get("CB2079_HERO_BODIES_DIR") or os.path.join(work_dir, "hero_bodies")
    clear_scene()

    mat_body = make_pbr_mat("hero_body_proxy", (0.14, 0.16, 0.19), metallic=0.45, roughness=0.38)
    mat_orange = make_pbr_mat("xmas_cord_orange", (1.0, 0.24, 0.02), metallic=0.04, roughness=0.42,
                              emission=(1.0, 0.22, 0.01), emission_strength=0.45)
    mat_plug = make_pbr_mat("xmas_plug_black", (0.03, 0.03, 0.035), metallic=0.08, roughness=0.62)
    mat_tape = make_pbr_mat("xmas_duct_tape", (0.50, 0.52, 0.55), metallic=0.22, roughness=0.50)
    mat_wire = make_pbr_mat("xmas_wire_green", (0.03, 0.14, 0.04), metallic=0.05, roughness=0.62)
    mat_dead = make_pbr_mat("xmas_bulb_dead", (0.06, 0.06, 0.07), metallic=0.05, roughness=0.15)
    mat_red = make_pbr_mat("xmas_bulb_red", (1.0, 0.08, 0.06), metallic=0.0, roughness=0.12,
                           emission=(1.0, 0.08, 0.05), emission_strength=5.0)
    mat_green = make_pbr_mat("xmas_bulb_green", (0.08, 1.0, 0.16), metallic=0.0, roughness=0.12,
                             emission=(0.08, 1.0, 0.15), emission_strength=4.8)
    mat_blue = make_pbr_mat("xmas_bulb_blue", (0.10, 0.35, 1.0), metallic=0.0, roughness=0.12,
                            emission=(0.10, 0.35, 1.0), emission_strength=5.2)
    mat_yellow = make_pbr_mat("xmas_bulb_yellow", (1.0, 0.80, 0.12), metallic=0.0, roughness=0.12,
                              emission=(1.0, 0.78, 0.10), emission_strength=5.0)
    mat_over = make_pbr_mat("xmas_bulb_overdrive", (1.0, 0.98, 0.90), metallic=0.0, roughness=0.06,
                            emission=(1.0, 0.96, 0.86), emission_strength=16.0)
    cord_mats = [mat_orange, mat_plug, mat_tape]
    wrap_mats_a = [mat_tape, mat_wire, mat_dead, mat_red, mat_green, mat_blue, mat_yellow]
    wrap_mats_b = [mat_red, mat_green, mat_blue, mat_yellow, mat_over]

    hero_key_to_stem = {
        "panam": "panam_vehicle",
        "judy": "judy_van",
        "hella": "v_standard2_archer_hella__basic_01",
        "maimai": "v_standard2_makigai_maimai_01_basic_01",
        "galena": "v_standard2_thorton_galena_01__basic_01",
        "hozuki": "v_standard2_mizutani_hozuki__basic_01",
        "javelina": "v_sport2_quadra_type66_nomad__basic_01",
        "rowley": "v_sport2_quadra_type66__basic_01",
    }
    donors_dir = os.environ.get("CB2079_FITMENT_DONORS_DIR") or os.path.join(tempfile.gettempdir(), "cb2079_fitment_donors")
    donors_manifest_path = os.path.join(donors_dir, "donors_manifest.json")
    donors_manifest = None
    if os.path.isfile(donors_manifest_path):
        with open(donors_manifest_path, "r", encoding="utf-8") as fh:
            donors_manifest = json.load(fh)

    hero_manifest_path = os.path.join(hero_dir, "hero_manifest.json")
    hero_manifest = None
    if os.path.isfile(hero_manifest_path):
        with open(hero_manifest_path, "r", encoding="utf-8") as fh:
            hero_manifest = json.load(fh)
    assert donors_manifest is not None or hero_manifest is not None, (
        f"Missing donors_manifest.json ({donors_manifest_path}) and hero_manifest.json ({hero_manifest_path})"
    )

    render_panels = []
    for idx, (key, label, ctrl_fracs, sag_cm) in enumerate(HERO_SPECS):
        stem = hero_key_to_stem.get(key, "")
        if donors_manifest is not None and stem in donors_manifest.get("chassis", {}):
            ext_sg = [p for p in donors_manifest["chassis"][stem].get("exteriorParts", []) if p.get("tag") in ("solid", "glass")]
            hero_entry = {"parts": ext_sg}
            use_glb_dir = donors_manifest["glbDir"]
        else:
            assert hero_manifest is not None and key in hero_manifest["heroes"], f"Missing hero '{key}' in hero_manifest.json"
            hero_entry = hero_manifest["heroes"][key]
            use_glb_dir = hero_manifest["glbDir"]
        body_obj = import_and_join_full_exterior(hero_entry, use_glb_dir, key, mat_body)
        cord_obj, wrap_a_obj, wrap_b_obj = build_hero_cord(key, ctrl_fracs, sag_cm, body_obj, cord_mats, wrap_mats_a, wrap_mats_b, seed=207910 + idx)
        export_glb_object(cord_obj, glb_dir)
        export_glb_object(wrap_a_obj, glb_dir)
        export_glb_object(wrap_b_obj, glb_dir)

        # Compute framing camera from rear-left 3/4 to clearly show orange cord + duct tape + festive wrap
        vco = [v.co for v in body_obj.data.vertices]
        cx = 0.5 * (min(v.x for v in vco) + max(v.x for v in vco))
        cy = 0.5 * (min(v.y for v in vco) + max(v.y for v in vco))
        cz = 0.5 * (min(v.z for v in vco) + max(v.z for v in vco))
        min_x = min(v.x for v in vco)
        min_y = min(v.y for v in vco)
        max_z = max(v.z for v in vco)
        tgt = (min_x * 0.55, min_y * 0.35, cz + 0.22)
        cam_loc = (min_x - 2.35, min_y - 1.95, max_z + 0.95)
        render_panels.append(([body_obj, cord_obj, wrap_a_obj, wrap_b_obj], cam_loc, tgt, 42.0, None))

    generic_cord = build_generic_cord(cord_mats)
    export_glb_object(generic_cord, glb_dir)

    if os.environ.get("CB2079_SKIP_RENDER") == "1":
        print("[SKIP_RENDER] CB2079_SKIP_RENDER=1 set; skipping aero_hero_shrinkwrap_cords.png.")
        return

    render_combo_grid(
        render_panels,
        os.path.join(samples_dir, "aero_hero_shrinkwrap_cords.png"),
        cols=4, rows=2, res_x=420, res_y=320, samples=16, night=False,
    )
    print("[DONE] Built 8 hero cord GLBs + 16 hero festive wrap (_a/_b) GLBs + 1 generic cord GLB + 4x2 QA render.")


if __name__ == "__main__":
    main()
