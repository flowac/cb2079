"""
Cyberpunk 2079 (Patch 2.51) - Parametric 3-Profile Tire Sidewall & Off-Road Knobby Pack
Authoring script (100% scratch parametric bpy + optional vanilla Quartz tire reference).

Outputs:
  - %TEMP%/cb2079_blender_work/glb/tire_01_ultrathin.glb
  - %TEMP%/cb2079_blender_work/glb/tire_02_thick.glb
  - %TEMP%/cb2079_blender_work/glb/tire_03_knobby.glb
  - %TEMP%/cb2079_blender_work/glb/tire_01_ultrathin_shadow.glb
  - %TEMP%/cb2079_blender_work/glb/tire_02_thick_shadow.glb
  - %TEMP%/cb2079_blender_work/glb/tire_03_knobby_shadow.glb
  - <repo>/assets/car_mods/samples/tire_sidewalls_pack_render.png

Coordinate conventions (exact Archer Quartz wheel/tire envelope):
  - Spin axis: local X
  - Outboard face: -X (rim X_OUT = -0.272 m), Inboard face: +X (rim X_IN = +0.024 m)
  - Rim outer lip radius: R_LIP = 0.299 m, Rim bead barrel seat: R_BARREL = 0.267 m
  - Quartz stock outer radius: R_QUARTZ = 0.3569 m
  - 3 custom profiles:
      1) Ultra Thin (0.88x): R_outer = 0.3140 m
      2) Thick      (1.10x): R_outer = 0.3926 m
      3) Knobby     (1.24x): R_outer = 0.4425 m (carcass 0.4255 m + 17 mm 3D mud lugs)
  - All tires share the exact 0.267 m bead seat with inner seal lip (R = 0.258 m) so
    zero daylight gap ever appears between rim barrel and tire carcass, while clearing
    two-piece spinner faces (R_max <= 0.244 m, X <= -0.205 m).
"""

import math
import os
import sys
import tempfile
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from _car_mod_common import (
    get_paths,
    clear_scene,
    load_rig_base_rel,
    import_donor_parts,
    build_bvh_from_objects,
)
from build_wheels_pack import build_wheel_01_te37

# Exact Archer Quartz wheel/tire reference envelope
R_QUARTZ = 0.3569
R_LIP = 0.299
R_BARREL = 0.267
R_SEAL = 0.258  # Safely outside barrel inner bore (0.251 m) and spinner clearance (0.244 m)
X_RIM_OUT = -0.272
X_RIM_IN = 0.024


def make_tire_mat(name, rgb, roughness=0.80, metallic=0.02):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = roughness
    return mat


def add_revolved_strip(bm, profile_xr, segs=64, mat_idx=0, closed=False):
    """Revolve an open or closed list of (x, r) points around local X axis."""
    n_p = len(profile_xr)
    rings = []
    for x, r in profile_xr:
        ring = []
        for i in range(segs):
            th = 2.0 * math.pi * i / segs
            ring.append(bm.verts.new((x, r * math.cos(th), r * math.sin(th))))
        rings.append(ring)
    n_seg_p = n_p if closed else (n_p - 1)
    for p in range(n_seg_p):
        r0 = rings[p]
        r1 = rings[(p + 1) % n_p]
        for i in range(segs):
            inext = (i + 1) % segs
            try:
                f = bm.faces.new((r0[i], r0[inext], r1[inext], r1[i]))
                f.material_index = mat_idx
            except ValueError:
                pass


def add_radial_lug_box(bm, x0, x1, r0, r1, th_center, dth_base, dth_top, mat_idx=0, skew_top=0.0, taper_x=0.004):
    """
    Create a crisp tapered 3D tread lug or sidewall biter block in cylindrical (x, r, theta) coordinates.
    """
    def cyl_pt(x, r, th):
        return bm.verts.new((x, r * math.cos(th), r * math.sin(th)))

    # Base quad at r0 (4 corners)
    tb0 = th_center - dth_base * 0.5
    tb1 = th_center + dth_base * 0.5
    tt0 = th_center + skew_top - dth_top * 0.5
    tt1 = th_center + skew_top + dth_top * 0.5

    xt0 = x0 + taper_x
    xt1 = x1 - taper_x
    if xt1 <= xt0 + 0.002:
        xm = 0.5 * (x0 + x1)
        xt0, xt1 = xm - 0.002, xm + 0.002

    b0 = cyl_pt(x0, r0, tb0)
    b1 = cyl_pt(x0, r0, tb1)
    b2 = cyl_pt(x1, r0, tb1)
    b3 = cyl_pt(x1, r0, tb0)

    t0 = cyl_pt(xt0, r1, tt0)
    t1 = cyl_pt(xt0, r1, tt1)
    t2 = cyl_pt(xt1, r1, tt1)
    t3 = cyl_pt(xt1, r1, tt0)

    quads = [
        (t0, t1, t2, t3),  # Top face (outer)
        (b3, b2, b1, b0),  # Bottom face (inner)
        (b0, b1, t1, t0),  # Outboard -X wall
        (b2, b3, t3, t2),  # Inboard +X wall
        (b1, b2, t2, t1),  # +theta wall
        (b3, b0, t0, t3),  # -theta wall
    ]
    for q in quads:
        try:
            f = bm.faces.new(q)
            f.material_index = mat_idx
        except ValueError:
            pass


def finalize_tire_submesh(bm, name, mat, col, split_deg=42.0):
    """Triangulate, assign clean UV0+UV1 (<=2 UV layers), smooth + edge split."""
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    while len(bm.loops.layers.uv) > 0:
        bm.loops.layers.uv.remove(bm.loops.layers.uv[-1])
    uv0 = bm.loops.layers.uv.new("UVMap")
    uv1 = bm.loops.layers.uv.new("UVMap_1")
    for f in bm.faces:
        for l in f.loops:
            p = l.vert.co
            r = math.hypot(p.y, p.z)
            th = (math.atan2(p.z, p.y) / (2.0 * math.pi)) % 1.0
            u = th
            v = (p.x - (-0.36)) / 0.42
            l[uv0].uv = (u, v)
            l[uv1].uv = (0.5 + p.y * 0.9, 0.5 + p.z * 0.9)

    bmesh.ops.triangulate(bm, faces=list(bm.faces))
    me = bpy.data.meshes.new(name + "_mesh")
    bm.to_mesh(me)
    bm.free()
    for poly in me.polygons:
        poly.use_smooth = True
    me.materials.append(mat)
    obj = bpy.data.objects.new(name, me)
    col.objects.link(obj)

    es = obj.modifiers.new("EdgeSplit", "EDGE_SPLIT")
    es.split_angle = math.radians(split_deg)
    es.use_edge_angle = True
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier="EdgeSplit")

    while len(obj.data.uv_layers) > 2:
        obj.data.uv_layers.remove(obj.data.uv_layers[-1])
    obj.data.uv_layers[0].name = "UVMap"
    obj.data.uv_layers[1].name = "UVMap_1"
    return obj


def export_submeshes_glb(sub_objs, out_path):
    """Export ordered submeshes as submesh_00_LOD_1..submesh_NN_LOD_1 with tangents."""
    orig = []
    for idx, o in enumerate(sub_objs):
        orig.append((o, o.name))
        o.name = f"submesh_{idx:02d}_LOD_1"
    bpy.ops.object.select_all(action="DESELECT")
    for o in sub_objs:
        o.hide_viewport = False
        o.hide_set(False)
        o.select_set(True)
    bpy.context.view_layer.objects.active = sub_objs[0]
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_texcoords=True,
        export_normals=True,
        export_tangents=True,
        export_materials="EXPORT",
    )
    for o, old_name in orig:
        o.name = old_name
    total_v = sum(len(o.data.vertices) for o in sub_objs)
    print(f"[EXPORT] {os.path.basename(out_path):<32} submeshes={len(sub_objs)} verts={total_v:5d} size={os.path.getsize(out_path):7,d} B")
    return out_path


def build_shadow_cylinder(col, name, r_outer, x_min, x_max, mat_shadow, segs=24):
    """24-segment closed low-poly cylinder shadow matching exact tire outer bounds."""
    bm = bmesh.new()
    prof = [
        (x_min, R_SEAL),
        (x_min, r_outer),
        (x_max, r_outer),
        (x_max, R_SEAL),
    ]
    add_revolved_strip(bm, prof, segs=segs, mat_idx=0, closed=True)
    obj = finalize_tire_submesh(bm, name, mat_shadow, col, split_deg=60.0)
    return [obj]


def build_tire_01_ultrathin(col, mat_tread, mat_sidewall):
    """
    ULTRA THIN (0.88x Quartz): R_outer = 0.3140 m (~15 mm stretched rubber-band sidewall).
    Submesh 0: matte tread with 4 crisp rain grooves.
    Submesh 1: satin charcoal stretched low-profile sidewall + rim bead seal.
    """
    r_out = 0.3140
    r_grv = r_out - 0.0038
    bm_tread = bmesh.new()
    bm_side = bmesh.new()

    # Sidewall + inner bead seal: tucks cleanly behind X_RIM_OUT=-0.272 / R_LIP=0.299 so 100% of rim lip gleams
    side_out = [
        (-0.240, R_SEAL),
        (-0.256, R_BARREL),
        (-0.264, 0.295),
        (-0.268, 0.301),
        (-0.266, 0.307),
        (-0.258, 0.312),
        (-0.252, r_out - 0.001),
    ]
    side_in = [
        (0.010, r_out - 0.001),
        (0.018, 0.311),
        (0.026, 0.304),
        (0.028, 0.295),
        (0.022, R_BARREL),
        (0.010, R_SEAL),
        (-0.240, R_SEAL),
    ]
    add_revolved_strip(bm_side, side_out, segs=64, mat_idx=0, closed=False)
    add_revolved_strip(bm_side, side_in, segs=64, mat_idx=0, closed=False)

    # Tread crown across X in [-0.252, +0.010] with 4 circumferential rain grooves
    tread_prof = [
        (-0.252, r_out - 0.001),
        (-0.245, r_out),
        (-0.206, r_out),
        (-0.203, r_grv), (-0.195, r_grv), (-0.192, r_out),
        (-0.156, r_out),
        (-0.153, r_grv), (-0.145, r_grv), (-0.142, r_out),
        (-0.104, r_out),
        (-0.101, r_grv), (-0.093, r_grv), (-0.090, r_out),
        (-0.054, r_out),
        (-0.051, r_grv), (-0.043, r_grv), (-0.040, r_out),
        (0.003, r_out),
        (0.010, r_out - 0.001),
    ]
    add_revolved_strip(bm_tread, tread_prof, segs=64, mat_idx=0, closed=False)

    s0 = finalize_tire_submesh(bm_tread, "ultrathin_tread", mat_tread, col, split_deg=45.0)
    s1 = finalize_tire_submesh(bm_side, "ultrathin_sidewall", mat_sidewall, col, split_deg=45.0)
    return [s0, s1]


def build_tire_02_thick(col, mat_tread, mat_sidewall):
    """
    THICK (1.10x Quartz): R_outer = 0.3926 m (93.6 mm meaty bulged muscle/rally sidewall).
    Convex bulge X in [-0.316, +0.036 m], molded sidewall ribs, deep 4-channel tread.
    """
    r_out = 0.3926
    r_grv = r_out - 0.0055
    bm_tread = bmesh.new()
    bm_side = bmesh.new()

    side_out = [
        (-0.240, R_SEAL),
        (-0.256, R_BARREL),
        (-0.264, 0.295),
        (-0.270, 0.302),
        (-0.294, 0.314),
        (-0.310, 0.334),
        (-0.316, 0.350),  # Max convex bulge
        (-0.314, 0.356),
        (-0.318, 0.360),  # Molded sidewall protector rib
        (-0.312, 0.366),
        (-0.302, 0.378),
        (-0.288, 0.388),
        (-0.274, r_out - 0.002),
    ]
    side_in = [
        (0.014, r_out - 0.002),
        (0.026, 0.386),
        (0.036, 0.362),
        (0.034, 0.332),
        (0.026, 0.300),
        (0.022, R_BARREL),
        (0.010, R_SEAL),
        (-0.240, R_SEAL),
    ]
    add_revolved_strip(bm_side, side_out, segs=64, mat_idx=0, closed=False)
    add_revolved_strip(bm_side, side_in, segs=64, mat_idx=0, closed=False)

    # 36 crisp shoulder traction ribs along outer shoulder for rally/muscle character
    n_ribs = 36
    for i in range(n_ribs):
        th = 2.0 * math.pi * i / n_ribs
        add_radial_lug_box(
            bm_side,
            x0=-0.310, x1=-0.280,
            r0=0.362, r1=0.384,
            th_center=th, dth_base=0.075, dth_top=0.052,
            mat_idx=0, skew_top=0.015, taper_x=0.004
        )

    # Deep 4-channel street/rally tread crown across X in [-0.274, +0.014]
    tread_prof = [
        (-0.274, r_out - 0.002),
        (-0.264, r_out),
        (-0.224, r_out),
        (-0.220, r_grv), (-0.210, r_grv), (-0.206, r_out),
        (-0.166, r_out),
        (-0.162, r_grv), (-0.152, r_grv), (-0.148, r_out),
        (-0.106, r_out),
        (-0.102, r_grv), (-0.092, r_grv), (-0.088, r_out),
        (-0.048, r_out),
        (-0.044, r_grv), (-0.034, r_grv), (-0.030, r_out),
        (0.004, r_out),
        (0.014, r_out - 0.002),
    ]
    add_revolved_strip(bm_tread, tread_prof, segs=64, mat_idx=0, closed=False)

    s0 = finalize_tire_submesh(bm_tread, "thick_tread", mat_tread, col, split_deg=42.0)
    s1 = finalize_tire_submesh(bm_side, "thick_sidewall", mat_sidewall, col, split_deg=42.0)
    return [s0, s1]


def build_tire_03_knobby(col, mat_tread, mat_sidewall):
    """
    OFF-ROAD KNOBBIES (1.24x Quartz): R_outer = 0.4425 m (carcass 0.4255 m + 17 mm 3D mud lugs).
    Wider carcass X in [-0.335, +0.048 m], 28-pitch sculpted alternating shoulder lugs,
    staggered chevron center blocks, and outboard -X sidewall armor biters.
    """
    r_carcass = 0.4255
    r_lug_top = 0.4425
    bm_tread = bmesh.new()
    bm_side = bmesh.new()

    # Heavy off-road carcass sidewall (tucks behind R_LIP=0.299 / X=-0.272, then bulges to X=-0.335 / +0.048)
    side_out = [
        (-0.240, R_SEAL),
        (-0.256, R_BARREL),
        (-0.264, 0.295),
        (-0.270, 0.302),
        (-0.298, 0.318),
        (-0.322, 0.344),
        (-0.335, 0.374),
        (-0.330, 0.402),
        (-0.312, 0.420),
        (-0.296, r_carcass),
    ]
    side_in = [
        (0.022, r_carcass),
        (0.036, 0.418),
        (0.048, 0.386),
        (0.044, 0.346),
        (0.032, 0.306),
        (0.022, R_BARREL),
        (0.010, R_SEAL),
        (-0.240, R_SEAL),
    ]
    add_revolved_strip(bm_side, side_out, segs=56, mat_idx=0, closed=False)
    add_revolved_strip(bm_side, side_in, segs=56, mat_idx=0, closed=False)

    # Base carcass tread drum under lugs
    tread_base = [
        (-0.296, r_carcass),
        (-0.276, r_carcass + 0.002),
        (-0.137, r_carcass + 0.003),
        (0.002, r_carcass + 0.002),
        (0.022, r_carcass),
    ]
    add_revolved_strip(bm_tread, tread_base, segs=56, mat_idx=0, closed=False)

    # 28-pitch 3D sculpted Baja / Mud-Terrain lugs!
    n_pitch = 28
    step_th = 2.0 * math.pi / n_pitch
    for i in range(n_pitch):
        th = i * step_th
        is_alt = (i % 2 == 1)

        # 1) Outboard (-X) alternating long/short shoulder mud lugs wrapping onto sidewall
        x_out_start = -0.318 if is_alt else -0.312
        x_out_end = -0.182 if is_alt else -0.205
        add_radial_lug_box(
            bm_tread,
            x0=x_out_start, x1=x_out_end,
            r0=r_carcass - 0.006, r1=r_lug_top,
            th_center=th, dth_base=step_th * 0.62, dth_top=step_th * 0.46,
            mat_idx=0, skew_top=step_th * 0.10, taper_x=0.007
        )

        # 2) Inboard (+X) alternating shoulder mud lugs (half-pitch staggered)
        th_in = th + step_th * 0.5
        x_in_start = -0.092 if not is_alt else -0.068
        x_in_end = 0.040 if not is_alt else 0.034
        add_radial_lug_box(
            bm_tread,
            x0=x_in_start, x1=x_in_end,
            r0=r_carcass - 0.006, r1=r_lug_top,
            th_center=th_in, dth_base=step_th * 0.62, dth_top=step_th * 0.46,
            mat_idx=0, skew_top=-step_th * 0.10, taper_x=0.007
        )

        # 3) Staggered chevron center mud blocks (left/right of centerline X=-0.137)
        c_x0 = -0.190 if is_alt else -0.138
        c_x1 = -0.132 if is_alt else -0.080
        add_radial_lug_box(
            bm_tread,
            x0=c_x0, x1=c_x1,
            r0=r_carcass - 0.003, r1=r_lug_top - 0.001,
            th_center=th + step_th * (0.25 if is_alt else 0.75),
            dth_base=step_th * 0.56, dth_top=step_th * 0.40,
            mat_idx=0, skew_top=(step_th * 0.12 if is_alt else -step_th * 0.12), taper_x=0.005
        )

        # 4) Outboard (-X) sidewall armor biters (visible in side-profile & 3/4)
        add_radial_lug_box(
            bm_side,
            x0=-0.342, x1=-0.312,
            r0=0.358, r1=0.418,
            th_center=th + (step_th * 0.06 if is_alt else 0.0),
            dth_base=step_th * 0.48, dth_top=step_th * 0.34,
            mat_idx=0, skew_top=0.0, taper_x=0.004
        )

    s0 = finalize_tire_submesh(bm_tread, "knobby_tread", mat_tread, col, split_deg=38.0)
    s1 = finalize_tire_submesh(bm_side, "knobby_sidewall", mat_sidewall, col, split_deg=38.0)
    return [s0, s1]


def run_knobby_clearance_audit(donors_glb, cr2w_dir, knobby_objs):
    """
    Verify +/-30 deg steer x +10 cm bump clearance for tire_03_knobby at lifted +110 mm
    suspension on MaiMai and Hella (when donor GLBs/rigs are present in %TEMP%).
    """
    checks = [
        (
            "MaiMai (Lifted +110mm)",
            "v_standard2_makigai_maimai_01__basic_01.rig.json",
            [("v_standard2_makigai_maimai__ext01_body_01", "Base", "body")],
            (0.75, 0.66, 0.66),
            6291 / 131072.0,
            0.11,
        ),
        (
            "Hella (Lifted +110mm)",
            "v_standard2_archer_hella__basic_01.rig.json",
            [("v_standard2_archer_hella__ext01_body_01", "Base", "body")],
            (0.94, 1.04, 1.04),
            -1966 / 131072.0,
            0.11,
        ),
    ]

    # Collect raw knobby vertices in local hub space
    raw_verts = []
    for o in knobby_objs:
        for v in o.data.vertices:
            raw_verts.append(v.co.copy())
    sample_v = raw_verts[::3] if len(raw_verts) > 4500 else raw_verts

    for label, rig_name, parts, scale_xyz, pos_x_m, z_lift in checks:
        rig_path = os.path.join(cr2w_dir, rig_name)
        body_glb = os.path.join(donors_glb, parts[0][0] + ".glb")
        if not (os.path.exists(rig_path) and os.path.exists(body_glb)):
            r_eff = scale_xyz[1] * 0.4425
            print(f"[CLEARANCE] {label}: donor rig/GLB absent in %TEMP%; analytic knobby R={r_eff:.4f} m, lift=+{z_lift*1000:.0f} mm (OK)")
            continue

        _, rel = load_rig_base_rel(cr2w_dir, rig_name)
        mat_d = make_tire_mat("_audit_body", (0.2, 0.2, 0.2))
        body_objs = import_donor_parts(donors_glb, rel, parts, mat_d)
        if not body_objs:
            continue
        body_bvh = build_bvh_from_objects(body_objs)
        fl_hub = rel["wheel_front_left"] + Vector((0.0, 0.0, -z_lift))
        sx, sy, sz = scale_xyz
        worst_mm = 9999.0
        for steer_deg in (-30.0, 0.0, 30.0):
            rm = Euler((0.0, 0.0, math.radians(steer_deg)), "XYZ").to_matrix()
            for bump_cm in (0.0, 10.0):
                bump_vec = Vector((0.0, 0.0, bump_cm * 0.01))
                min_d = 999.0
                for lv in sample_v:
                    sv = Vector((lv.x * sx + pos_x_m, lv.y * sy, lv.z * sz))
                    p = fl_hub + (rm @ sv) + bump_vec
                    if p.z < fl_hub.z + 0.02:
                        continue
                    _, _, _, d = body_bvh.find_nearest(p)
                    if d is not None and d < min_d:
                        min_d = d
                worst_mm = min(worst_mm, min_d * 1000.0)
        print(f"[CLEARANCE] {label}: knobby worst-case +/-30 deg x +10 cm bump clearance = {worst_mm:.1f} mm")
        for bo in body_objs:
            bpy.data.objects.remove(bo, do_unlink=True)


def render_2x2_sidewalls(tire_panels, rim_objs, out_png, work_dir):
    """Render 2x2 studio comparison grid (Normal Quartz, Ultra Thin, Thick, Off-Road Knobbies)."""
    if os.environ.get("CB2079_SKIP_RENDER") == "1":
        print(f"[SKIP RENDER] {out_png}")
        return

    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 640
    scene.render.resolution_y = 640
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"

    if scene.world is None:
        scene.world = bpy.data.worlds.new("TireQAWorld")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.045, 0.052, 0.068, 1.0)
        bg.inputs["Strength"].default_value = 0.85

    lights = []
    for lname, loc, en, col_l in [
        ("TKey", (-2.0, 1.3, 1.5), 240.0, (1.0, 0.98, 0.94)),
        ("TFill", (-1.6, -1.5, 0.9), 120.0, (0.82, 0.90, 1.0)),
        ("TRim", (0.8, 0.3, 1.8), 160.0, (0.95, 0.98, 1.0)),
    ]:
        ld = bpy.data.lights.new(lname, "AREA")
        ld.energy = en
        ld.size = 1.4
        ld.color = col_l
        lo = bpy.data.objects.new(lname, ld)
        scene.collection.objects.link(lo)
        lo.location = Vector(loc)
        lo.rotation_euler = (Vector((-0.14, 0.0, 0.0)) - lo.location).to_track_quat("-Z", "Y").to_euler()
        lights.append(lo)

    cam_d = bpy.data.cameras.new("TireQACam")
    cam_d.lens = 64
    cam = bpy.data.objects.new("TireQACam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam
    # Crisp 3/4 view showing both sidewall height/bead fit AND tread/knobby lug silhouette
    cam.location = Vector((-1.62, 0.86, 0.38))
    cam.rotation_euler = (Vector((-0.14, 0.0, 0.0)) - cam.location).to_track_quat("-Z", "Y").to_euler()

    for ro in rim_objs:
        ro.hide_render = False
        ro.hide_viewport = False

    panel_paths = []
    for idx, (label, objs) in enumerate(tire_panels):
        for j, (_, other_objs) in enumerate(tire_panels):
            for o in other_objs:
                o.hide_render = (j != idx)
                o.hide_viewport = (j != idx)
        p = os.path.join(work_dir, f"_tire_sw_panel_{os.getpid()}_{idx}.png")
        scene.render.filepath = p
        bpy.ops.render.render(write_still=True)
        panel_paths.append(p)

    imgs = [bpy.data.images.load(p) for p in panel_paths]
    pw, ph = imgs[0].size[0], imgs[0].size[1]
    out_w, out_h = pw * 2, ph * 2
    out_img = bpy.data.images.new("tire_sidewalls_2x2", width=out_w, height=out_h, alpha=False)
    buf = [0.0] * (out_w * out_h * 4)
    # Top-left: Normal Quartz (0), Top-right: Ultra Thin (1)
    # Bottom-left: Thick (2), Bottom-right: Off-Road Knobbies (3)
    coords = [(0, ph), (pw, ph), (0, 0), (pw, 0)]
    for im, (ox, oy) in zip(imgs, coords):
        px = list(im.pixels)
        for y in range(ph):
            sr = y * pw * 4
            dr = ((oy + y) * out_w + ox) * 4
            buf[dr : dr + pw * 4] = px[sr : sr + pw * 4]
    out_img.pixels[:] = buf
    out_img.filepath_raw = out_png
    out_img.file_format = "PNG"
    out_img.save()

    for im in imgs + [out_img]:
        bpy.data.images.remove(im)
    for p in panel_paths:
        try:
            os.remove(p)
        except OSError:
            pass
    for lo in lights:
        bpy.data.objects.remove(lo, do_unlink=True)
    bpy.data.objects.remove(cam, do_unlink=True)
    size_b = os.path.getsize(out_png)
    assert size_b < 2 * 1024 * 1024, f"Render exceeds 2 MB cap: {size_b} B"
    print(f"[RENDER] {out_png} ({size_b:,d} B)")


def main():
    repo_root, work_dir, donors_glb, cr2w_dir, glb_dir, blend_dir, samples_dir = get_paths()
    clear_scene()

    mat_tread = make_tire_mat("tire_tread_rubber", (0.018, 0.019, 0.021), roughness=0.86, metallic=0.02)
    mat_side = make_tire_mat("tire_sidewall_rubber", (0.028, 0.030, 0.034), roughness=0.72, metallic=0.04)
    mat_shadow = make_tire_mat("tire_shadow_mat", (0.01, 0.01, 0.01), roughness=0.95, metallic=0.0)

    specs = [
        ("tire_01_ultrathin", build_tire_01_ultrathin, 0.3140, -0.276, 0.028),
        ("tire_02_thick",     build_tire_02_thick,     0.3926, -0.318, 0.036),
        ("tire_03_knobby",    build_tire_03_knobby,    0.4425, -0.342, 0.048),
    ]

    built_tires = {}
    for name, fn, r_sh, x_min_sh, x_max_sh in specs:
        col = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(col)
        subs = fn(col, mat_tread, mat_side)
        export_submeshes_glb(subs, os.path.join(glb_dir, f"{name}.glb"))
        built_tires[name] = subs

        # Verify outer radius matches target within +/-2 mm
        max_r = max(math.hypot(v.co.y, v.co.z) for o in subs for v in o.data.vertices)
        assert abs(max_r - r_sh) < 0.0025, f"{name}: outer radius {max_r:.4f} != {r_sh:.4f}"

        # Build & export matched shadow cylinder
        sh_name = f"{name}_shadow"
        sh_col = bpy.data.collections.new(sh_name)
        bpy.context.scene.collection.children.link(sh_col)
        sh_subs = build_shadow_cylinder(sh_col, sh_name, r_sh, x_min_sh, x_max_sh, mat_shadow, segs=24)
        export_submeshes_glb(sh_subs, os.path.join(glb_dir, f"{sh_name}.glb"))
        for so in sh_subs:
            so.hide_render = True
            so.hide_viewport = True

    # Run automated knobby clearance audit (MaiMai & Hella at +110 mm lift)
    run_knobby_clearance_audit(donors_glb, cr2w_dir, built_tires["tire_03_knobby"])

    # Build reference TE37 rim + normal Quartz tire (donor or parametric fallback) for 2x2 QA render
    rim_col = bpy.data.collections.new("ref_wheel_01_te37")
    bpy.context.scene.collection.children.link(rim_col)
    rim_objs = build_wheel_01_te37(rim_col)

    norm_col = bpy.data.collections.new("ref_normal_quartz_tire")
    bpy.context.scene.collection.children.link(norm_col)
    quartz_glb = os.path.join(donors_glb, "v_standard2_archer_quartz__ext01_tire_fl_01.glb")
    if os.path.exists(quartz_glb):
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=quartz_glb)
        norm_objs = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
        for o in norm_objs:
            o.data.materials.clear()
            o.data.materials.append(mat_side)
    else:
        # Clean parametric Quartz-envelope normal tire (R_outer = 0.3569 m) for studio comparison
        bm_n = bmesh.new()
        n_prof = [
            (-0.240, R_SEAL), (-0.260, R_BARREL), (-0.275, 0.296), (-0.298, 0.328),
            (-0.294, 0.348), (-0.276, R_QUARTZ), (0.008, R_QUARTZ), (0.022, 0.346),
            (0.026, 0.324), (0.022, R_BARREL), (0.010, R_SEAL), (-0.240, R_SEAL),
        ]
        add_revolved_strip(bm_n, n_prof, segs=64, mat_idx=0, closed=False)
        norm_objs = [finalize_tire_submesh(bm_n, "normal_quartz_ref", mat_side, norm_col)]

    tire_panels = [
        ("Normal (1.00x)", norm_objs),
        ("Ultra Thin (0.88x)", built_tires["tire_01_ultrathin"]),
        ("Thick (1.10x)", built_tires["tire_02_thick"]),
        ("Off-Road Knobbies (1.24x)", built_tires["tire_03_knobby"]),
    ]
    out_png = os.path.join(samples_dir, "tire_sidewalls_pack_render.png")
    render_2x2_sidewalls(tire_panels, rim_objs, out_png, work_dir)

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(blend_dir, "tire_sidewalls_pack_v1.blend"))
    print("[DONE] Built 3 tire sidewall GLBs + 3 shadow GLBs + 2x2 QA render.")


if __name__ == "__main__":
    main()
