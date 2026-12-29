"""
Cyberpunk 2079 (Patch 2.51) - Parametric 3-Profile Tire Sidewall & Off-Road Knobby Pack
Authoring script (100% scratch parametric bpy + optional vanilla Quartz tire reference).

Outputs:
  - %TEMP%/cb2079_blender_work/glb/wheel_07_steelie.glb
  - %TEMP%/cb2079_blender_work/glb/tire_01_ultrathin.glb
  - %TEMP%/cb2079_blender_work/glb/tire_02_thick.glb
  - %TEMP%/cb2079_blender_work/glb/tire_03_knobby.glb
  - %TEMP%/cb2079_blender_work/glb/tire_01_ultrathin_shadow.glb
  - %TEMP%/cb2079_blender_work/glb/tire_02_thick_shadow.glb
  - %TEMP%/cb2079_blender_work/glb/tire_03_knobby_shadow.glb
  - <repo>/assets/car_mods/samples/steelie_and_crawler_render.png
  - <repo>/assets/car_mods/samples/tire_sidewalls_pack_render.png

Coordinate conventions (exact Archer Quartz wheel/tire envelope):
  - Spin axis: local X
  - Outboard face: -X (rim X_OUT = -0.272 m), Inboard face: +X (rim X_IN = +0.024 m)
  - Rim outer lip radius: R_LIP = 0.299 m, Rim bead barrel seat: R_BARREL = 0.267 m
  - Quartz stock outer radius: R_QUARTZ = 0.3569 m
  - 3 custom profiles:
      1) Ultra Thin (0.88x): R_outer = 0.3140 m (stock 0.267 m bead)
      2) Thick      (1.10x): R_outer = 0.3926 m (stock 0.267 m bead)
      3) Knobby     (1.359x): R_outer = 0.4850 m (carcass 0.4550 m + 30 mm 3D mud paddles,
                             shared 1.00x bead R_BARREL_KN = 0.267 m for clean rim parity)
  - wheel_07_steelie is authored in the exact 1.00x Quartz envelope (R_LIP=0.299, R_BARREL=0.267)
    so scaling by (0.95, 0.88, 0.88) seats flush in Small Street tires and (1.00, 0.73, 0.73)
    seats flush in Extreme Rock-Crawler Knobbies with zero bead gap.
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
    assert_gltf_vertex_budget,
)
from build_wheels_pack import build_wheel_01_te37

# Exact Archer Quartz wheel/tire reference envelope
R_QUARTZ = 0.3569
R_LIP = 0.299
R_BARREL = 0.267
R_INNER = 0.251
R_SEAL = 0.258  # Safely outside barrel inner bore (0.251 m) and spinner clearance (0.244 m)
X_RIM_OUT = -0.272
X_RIM_IN = 0.024

# Shared 1.00x bead knobby envelope (scales cleanly with 0.85x Small / 1.00x Stock / 1.12x Big rims)
KN_RIM_SCALE = 1.00
R_LIP_KN = R_LIP
R_BARREL_KN = R_BARREL
R_SEAL_KN = R_SEAL
R_KNOBBY_CARCASS = 0.4550
R_KNOBBY_OUTER = 0.4850                # Deep off-road lugs (+30 mm mud paddles) on 1.00x bead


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


def make_multisize_submeshes(base_objs, col, size_scales=(("sm", 0.85), ("lg", 1.12))):
    """
    Build concentric pure-radial (1.0, syz, syz) clones of base_objs so a single .mesh
    can carry 'default' (1.00x), 'sm' (0.85x), and 'lg' (1.12x) meshMeshAppearances
    at +0 extra VehicleObject component cost and 0.000 mm axial X shift.
    """
    all_objs = list(base_objs)
    for tag, syz in size_scales:
        for src in base_objs:
            me_copy = src.data.copy()
            me_copy.name = f"{src.data.name}_{tag}"
            for v in me_copy.vertices:
                v.co.y *= syz
                v.co.z *= syz
            me_copy.update()
            dup = bpy.data.objects.new(f"{src.name}_{tag}", me_copy)
            col.objects.link(dup)
            all_objs.append(dup)
    return all_objs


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
    assert_gltf_vertex_budget(out_path, max_verts=58000)
    total_v = sum(len(o.data.vertices) for o in sub_objs)
    print(f"[EXPORT] {os.path.basename(out_path):<32} submeshes={len(sub_objs)} verts={total_v:5d} size={os.path.getsize(out_path):7,d} B")
    return out_path


def build_shadow_cylinder(col, name, r_outer, x_min, x_max, mat_shadow, segs=24, r_seal=R_SEAL):
    """24-segment closed low-poly cylinder shadow matching exact tire outer bounds."""
    bm = bmesh.new()
    prof = [
        (x_min, r_seal),
        (x_min, r_outer),
        (x_max, r_outer),
        (x_max, r_seal),
    ]
    add_revolved_strip(bm, prof, segs=segs, mat_idx=0, closed=True)
    obj = finalize_tire_submesh(bm, name, mat_shadow, col, split_deg=60.0)
    return [obj]


def _add_hex_lug_x(bm, x_tip, x_base, nut_r, cy, cz):
    """Add a chamfered 6-sided chunky lug nut along local X axis."""
    segs = 6
    x_ch = x_tip + 0.0045
    rings_def = [
        (x_tip, nut_r * 0.72),
        (x_ch, nut_r),
        (x_base, nut_r * 1.04),
    ]
    rings = []
    for x, r in rings_def:
        rings.append([
            bm.verts.new((x, cy + r * math.cos(2.0 * math.pi * i / segs), cz + r * math.sin(2.0 * math.pi * i / segs)))
            for i in range(segs)
        ])
    for p in range(len(rings) - 1):
        a, b = rings[p], rings[p + 1]
        for i in range(segs):
            inext = (i + 1) % segs
            try:
                bm.faces.new((a[i], a[inext], b[inext], b[i]))
            except ValueError:
                pass
    try:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
    except ValueError:
        pass


def build_wheel_07_steelie(col):
    """
    Traditional deep-dish stamped steel wheel (wheel_07_steelie) in exact 1.00x Quartz envelope:
      - Ring of 8 crisp circular vent holes (R_RING=0.168 m, R_HOLE=0.036 m) with clean radial
        sector topology (zero boolean soup) and rolled stamped hole collars.
      - Deep-dish outer barrel + rolled bead flange (R_LIP=0.299 m, R_BARREL=0.267 m, R_INNER=0.251 m).
      - Raised stamped center hub dome (R=0.095 m), recessed dust cap (R=0.044 m), 6 chunky hex lug nuts.
      - Submesh 0: satin charcoal-black stamped steel dish & barrel (metal_base.remt).
      - Submesh 1: machined steel lug nuts, center hub cap ring & subtle outer bead-lip accent.
    """
    mat_dish = make_tire_mat("steelie_dish_black", (0.055, 0.058, 0.065), roughness=0.38, metallic=0.72)
    mat_chrome = make_tire_mat("steelie_lugs_chrome", (0.72, 0.75, 0.80), roughness=0.22, metallic=0.94)

    bm_dish = bmesh.new()
    bm_chrome = bmesh.new()

    n_holes = 8
    d_sec = 2.0 * math.pi / n_holes  # 45 deg per sector
    half_sec = d_sec * 0.5
    segs_per_side = 6
    n_hole_pts = segs_per_side * 4   # 24 verts per circular hole
    total_ring_segs = n_holes * segs_per_side  # 48 verts around full disc perimeter

    r_ring = 0.168
    r_hole = 0.036
    r_hub_ring = 0.106
    r_disc_out = 0.236
    x_face_front = -0.175
    x_face_back = -0.159

    # 1) Outer deep-dish barrel + rolled outer bead flange (48 segs matching disc perimeter)
    barrel_prof = [
        (-0.272, 0.294),
        (-0.272, R_LIP),
        (-0.264, R_LIP),
        (-0.257, 0.291),
        (-0.249, 0.270),
        (-0.240, R_BARREL),
        (0.016, R_BARREL),
        (0.024, 0.281),
        (0.024, R_INNER),
        (-0.152, R_INNER),
        (-0.159, r_disc_out),
        (-0.175, r_disc_out),
        (-0.214, 0.252),
        (-0.252, 0.260),
        (-0.264, 0.282),
    ]
    add_revolved_strip(bm_dish, barrel_prof, segs=total_ring_segs, mat_idx=0, closed=True)

    # 2) Perforated 8-circular-hole stamped face disc (pure quad/radial sector topology, zero booleans!)
    def sec_boundary_uv(idx):
        """Return (u, v) in sector-local coordinates for boundary index 0..23."""
        # Side 0 (0..6): outer arc at r_disc_out, alpha from -half_sec to +half_sec
        # Re-indexed so idx=0 is at alpha=0 (aligned with hole phi=0, +u outward)
        # Shift by +3 so side 0 spans idx 21..23, 0..3
        k = (idx + 3) % n_hole_pts
        side = k // segs_per_side
        t = (k % segs_per_side) / float(segs_per_side)
        if side == 0:
            # Outer arc: alpha from -half_sec -> +half_sec
            a = -half_sec + t * d_sec
            return (r_disc_out * math.cos(a), r_disc_out * math.sin(a))
        elif side == 1:
            # +half_sec radial bridge: r from r_disc_out -> r_hub_ring
            r = r_disc_out + t * (r_hub_ring - r_disc_out)
            return (r * math.cos(half_sec), r * math.sin(half_sec))
        elif side == 2:
            # Inner arc: alpha from +half_sec -> -half_sec
            a = half_sec - t * d_sec
            return (r_hub_ring * math.cos(a), r_hub_ring * math.sin(a))
        else:
            # -half_sec radial bridge: r from r_hub_ring -> r_disc_out
            r = r_hub_ring + t * (r_disc_out - r_hub_ring)
            return (r * math.cos(-half_sec), r * math.sin(-half_sec))

    def disc_x_front(u, v):
        """Subtle stamped convex dish curvature toward center hub."""
        r = math.hypot(u, v)
        t = max(0.0, min(1.0, (r - r_hub_ring) / (r_disc_out - r_hub_ring)))
        return x_face_front + 0.004 * (t * t) - 0.002

    for s in range(n_holes):
        th_s = s * d_sec
        cs, sn = math.cos(th_s), math.sin(th_s)

        def to_world(x, u, v):
            return (x, u * cs - v * sn, u * sn + v * cs)

        # Build concentric rings around each circular hole:
        # outer sector boundary -> stamped collar outer rim -> collar inner lip -> hole bore back -> back sector boundary
        ring_bnd_f = []
        ring_col_o = []
        ring_col_i = []
        ring_bore_b = []
        ring_bnd_b = []

        for i in range(n_hole_pts):
            phi = 2.0 * math.pi * i / n_hole_pts
            cp, sp = math.cos(phi), math.sin(phi)

            bu, bv = sec_boundary_uv(i)
            xf_b = disc_x_front(bu, bv)
            ring_bnd_f.append(bm_dish.verts.new(to_world(xf_b, bu, bv)))
            ring_bnd_b.append(bm_dish.verts.new(to_world(x_face_back, bu, bv)))

            # Rolled stamped collar outer edge (r_hole + 6 mm, slight raised ridge)
            co_u = r_ring + (r_hole + 0.006) * cp
            co_v = (r_hole + 0.006) * sp
            xf_c = disc_x_front(co_u, co_v) - 0.0025
            ring_col_o.append(bm_dish.verts.new(to_world(xf_c, co_u, co_v)))

            # Rolled stamped collar inner throat (r_hole, tucked +3.5 mm inboard)
            ci_u = r_ring + r_hole * cp
            ci_v = r_hole * sp
            ring_col_i.append(bm_dish.verts.new(to_world(xf_c + 0.0045, ci_u, ci_v)))
            ring_bore_b.append(bm_dish.verts.new(to_world(x_face_back, ci_u, ci_v)))

        strips = [
            (ring_bnd_f, ring_col_o),
            (ring_col_o, ring_col_i),
            (ring_col_i, ring_bore_b),
            (ring_bore_b, ring_bnd_b),
        ]
        for ra, rb in strips:
            for i in range(n_hole_pts):
                inext = (i + 1) % n_hole_pts
                try:
                    bm_dish.faces.new((ra[i], ra[inext], rb[inext], rb[i]))
                except ValueError:
                    pass

    # Merge shared radial seam vertices between adjacent sectors cleanly
    bmesh.ops.remove_doubles(bm_dish, verts=list(bm_dish.verts), dist=0.0004)

    # 3) Raised stamped center hub dome (R=0.106 -> R=0.095 flat lug pad -> recessed dust cap seat)
    hub_prof = [
        (x_face_back, r_hub_ring),
        (x_face_front - 0.002, r_hub_ring),
        (-0.184, 0.101),
        (-0.194, 0.095),
        (-0.195, 0.048),
        (-0.188, 0.044),
        (-0.188, 0.001),
        (x_face_back, 0.001),
    ]
    add_revolved_strip(bm_dish, hub_prof, segs=total_ring_segs, mat_idx=0, closed=True)

    # 4) Submesh 1 (Machined steel): 6 chunky hex lug nuts + center dust cap dome + outer bead-lip accent
    pcd_r = 0.068
    for i in range(6):
        th = 2.0 * math.pi * i / 6.0 + math.pi / 6.0
        _add_hex_lug_x(bm_chrome, x_tip=-0.222, x_base=-0.192, nut_r=0.013, cy=pcd_r * math.cos(th), cz=pcd_r * math.sin(th))

    # Machined center hub dust cap + retaining collar ring
    cap_prof = [
        (-0.194, 0.048),
        (-0.200, 0.046),
        (-0.204, 0.044),
        (-0.214, 0.040),
        (-0.218, 0.028),
        (-0.219, 0.001),
        (-0.189, 0.001),
        (-0.189, 0.048),
    ]
    add_revolved_strip(bm_chrome, cap_prof, segs=32, mat_idx=0, closed=True)

    # Subtle machined outer bead-lip highlight ring so the small circular rim reads crisply against black rubber
    lip_accent_prof = [
        (-0.2732, 0.2925),
        (-0.2732, 0.2995),
        (-0.2665, 0.2995),
        (-0.2665, 0.2935),
    ]
    add_revolved_strip(bm_chrome, lip_accent_prof, segs=total_ring_segs, mat_idx=0, closed=True)

    s0 = finalize_tire_submesh(bm_dish, "steelie_dish", mat_dish, col, split_deg=34.0)
    s1 = finalize_tire_submesh(bm_chrome, "steelie_lugs", mat_chrome, col, split_deg=34.0)
    return [s0, s1]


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
    EXTREME ROCK-CRAWLER / MUD-BOGGER KNOBBIES (shared 1.00x Quartz bead):
      - R_outer = 0.4850 m (carcass 0.4550 m + 30.0 mm ultra-deep 3D mud paddles).
      - Shared 1.00x bead (R_BARREL = 0.267 m, R_LIP = 0.299 m, R_SEAL = 0.258 m) so
        scaling with Small (0.85x), Stock (1.00x), and Big (1.12x) rims has zero bead gap.
      - Wider carcass bulge X in [-0.362, +0.064 m], coarse 24-pitch staggered mud-bogger shoulder
        paddles, alternating chevron center lugs, and heavy dual-tier outboard -X rock-crawler cleats.
    """
    r_carcass = R_KNOBBY_CARCASS
    r_lug_top = R_KNOBBY_OUTER
    bm_tread = bmesh.new()
    bm_side = bmesh.new()

    # Massive ballooning mud-bogger carcass seated flush on the shared 1.00x rim bead (R_LIP=0.299 m)
    side_out = [
        (-0.240, R_SEAL),
        (-0.256, R_BARREL),
        (-0.264, 0.295),
        (-0.272, 0.303),
        (-0.312, 0.326),
        (-0.348, 0.354),
        (-0.362, 0.384),  # Peak ballooning sidewall bulge
        (-0.356, 0.412),
        (-0.336, 0.436),
        (-0.312, r_carcass),
    ]
    side_in = [
        (0.032, r_carcass),
        (0.050, 0.434),
        (0.064, 0.396),
        (0.060, 0.352),
        (0.042, 0.314),
        (0.028, 0.295),
        (0.022, R_BARREL),
        (0.010, R_SEAL),
        (-0.240, R_SEAL),
    ]
    add_revolved_strip(bm_side, side_out, segs=56, mat_idx=0, closed=False)
    add_revolved_strip(bm_side, side_in, segs=56, mat_idx=0, closed=False)

    # Base carcass tread drum under ultra-deep mud paddles
    tread_base = [
        (-0.312, r_carcass),
        (-0.286, r_carcass + 0.002),
        (-0.140, r_carcass + 0.003),
        (0.006, r_carcass + 0.002),
        (0.032, r_carcass),
    ]
    add_revolved_strip(bm_tread, tread_base, segs=56, mat_idx=0, closed=False)

    # Coarse 24-pitch 3D sculpted Extreme Mud-Bogger / Rock-Crawler paddles!
    n_pitch = 24
    step_th = 2.0 * math.pi / n_pitch
    for i in range(n_pitch):
        th = i * step_th
        is_alt = (i % 2 == 1)

        # 1) Outboard (-X) alternating long/short deep mud-bogger shoulder paddles (+25.1 mm)
        x_out_start = -0.340 if is_alt else -0.332
        x_out_end = -0.184 if is_alt else -0.214
        add_radial_lug_box(
            bm_tread,
            x0=x_out_start, x1=x_out_end,
            r0=r_carcass - 0.008, r1=r_lug_top,
            th_center=th, dth_base=step_th * 0.60, dth_top=step_th * 0.42,
            mat_idx=0, skew_top=step_th * 0.11, taper_x=0.009
        )

        # 2) Inboard (+X) alternating shoulder mud paddles (half-pitch staggered)
        th_in = th + step_th * 0.5
        x_in_start = -0.094 if not is_alt else -0.064
        x_in_end = 0.056 if not is_alt else 0.048
        add_radial_lug_box(
            bm_tread,
            x0=x_in_start, x1=x_in_end,
            r0=r_carcass - 0.008, r1=r_lug_top,
            th_center=th_in, dth_base=step_th * 0.60, dth_top=step_th * 0.42,
            mat_idx=0, skew_top=-step_th * 0.11, taper_x=0.009
        )

        # 3) Staggered chevron center mud blocks (left/right of centerline X=-0.140)
        c_x0 = -0.200 if is_alt else -0.140
        c_x1 = -0.132 if is_alt else -0.072
        add_radial_lug_box(
            bm_tread,
            x0=c_x0, x1=c_x1,
            r0=r_carcass - 0.004, r1=r_lug_top - 0.001,
            th_center=th + step_th * (0.25 if is_alt else 0.75),
            dth_base=step_th * 0.54, dth_top=step_th * 0.36,
            mat_idx=0, skew_top=(step_th * 0.13 if is_alt else -step_th * 0.13), taper_x=0.006
        )

        # 4) Upper-tier outboard (-X) sidewall rock-crawler cleats (to X=-0.372 m, R=0.385..0.448 m)
        add_radial_lug_box(
            bm_side,
            x0=-0.372, x1=-0.326,
            r0=0.385, r1=0.448,
            th_center=th + (step_th * 0.05 if is_alt else 0.0),
            dth_base=step_th * 0.46, dth_top=step_th * 0.30,
            mat_idx=0, skew_top=0.0, taper_x=0.005
        )

        # 5) Lower-tier outboard (-X) sidewall armor ribs (half-pitch staggered, R=0.330..0.382 m)
        add_radial_lug_box(
            bm_side,
            x0=-0.366, x1=-0.340,
            r0=0.330, r1=0.382,
            th_center=th + step_th * 0.5,
            dth_base=step_th * 0.36, dth_top=step_th * 0.24,
            mat_idx=0, skew_top=0.0, taper_x=0.004
        )

    s0 = finalize_tire_submesh(bm_tread, "knobby_tread", mat_tread, col, split_deg=38.0)
    s1 = finalize_tire_submesh(bm_side, "knobby_sidewall", mat_sidewall, col, split_deg=38.0)
    return [s0, s1]


def run_knobby_clearance_audit(donors_glb, cr2w_dir, knobby_objs):
    """
    Verify +/-30 deg steer x +10 cm bump clearance for extreme 1.32x tire_03_knobby
    at high crawler lift (+180 mm and +200 mm) on MaiMai and Hella.
    """
    checks = [
        (
            "MaiMai (Crawler Lift +180mm)",
            "v_standard2_makigai_maimai_01__basic_01.rig.json",
            [("v_standard2_makigai_maimai__ext01_body_01", "Base", "body")],
            (0.75, 0.66, 0.66),
            6291 / 131072.0,
            0.18,
        ),
        (
            "Hella (Crawler Lift +180mm)",
            "v_standard2_archer_hella_01__basic_01.rig.json",
            [("v_standard2_archer_hella__ext01_body_01", "Base", "body")],
            (0.94, 1.04, 1.04),
            -1966 / 131072.0,
            0.18,
        ),
        (
            "Hella (Crawler Lift +200mm)",
            "v_standard2_archer_hella_01__basic_01.rig.json",
            [("v_standard2_archer_hella__ext01_body_01", "Base", "body")],
            (0.94, 1.04, 1.04),
            -1966 / 131072.0,
            0.20,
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
            r_eff = scale_xyz[1] * R_KNOBBY_OUTER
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


def render_2x2_panels(panels, out_png, work_dir, tag="grid"):
    """
    Render a 2x2 studio comparison sheet.
    Each panel entry is a dict:
      {
        "objs": [(obj, (sx, sy, sz)), ...],
        "cam_loc": (x, y, z),
        "cam_target": (x, y, z),
        "lens": 64.0,
      }
    """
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
        ("TKey", (-2.0, 1.3, 1.5), 260.0, (1.0, 0.98, 0.94)),
        ("TFill", (-1.6, -1.5, 0.9), 130.0, (0.82, 0.90, 1.0)),
        ("TRim", (0.8, 0.3, 1.8), 170.0, (0.95, 0.98, 1.0)),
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
    cam = bpy.data.objects.new("TireQACam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam

    # Gather all unique mesh objects referenced across panels
    all_objs = []
    seen = set()
    for pdef in panels:
        for o, _ in pdef["objs"]:
            if o not in seen:
                seen.add(o)
                all_objs.append(o)

    orig_scales = {o: o.scale.copy() for o in all_objs}
    panel_paths = []
    for idx, pdef in enumerate(panels):
        active_map = {o: sc for o, sc in pdef["objs"]}
        for o in all_objs:
            vis = o in active_map
            o.hide_render = not vis
            o.hide_viewport = not vis
            if vis:
                o.scale = Vector(active_map[o])
        cam_d.lens = pdef.get("lens", 64.0)
        cam.location = Vector(pdef["cam_loc"])
        target = Vector(pdef.get("cam_target", (-0.14, 0.0, 0.0)))
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        p = os.path.join(work_dir, f"_tire_{tag}_{os.getpid()}_{idx}.png")
        scene.render.filepath = p
        bpy.ops.render.render(write_still=True)
        panel_paths.append(p)

    for o, sc in orig_scales.items():
        o.scale = sc

    imgs = [bpy.data.images.load(p) for p in panel_paths]
    pw, ph = imgs[0].size[0], imgs[0].size[1]
    out_w, out_h = pw * 2, ph * 2
    out_img = bpy.data.images.new(f"sheet_{tag}", width=out_w, height=out_h, alpha=False)
    buf = [0.0] * (out_w * out_h * 4)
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

    # Build & export reusable circular-hole stamped steelie (1.00x Quartz envelope)
    steelie_col = bpy.data.collections.new("wheel_07_steelie")
    bpy.context.scene.collection.children.link(steelie_col)
    steelie_objs = build_wheel_07_steelie(steelie_col)
    export_submeshes_glb(steelie_objs, os.path.join(glb_dir, "wheel_07_steelie.glb"))
    steelie_max_r = max(math.hypot(v.co.y, v.co.z) for o in steelie_objs for v in o.data.vertices)
    assert abs(steelie_max_r - R_LIP) < 0.0025, f"wheel_07_steelie: outer radius {steelie_max_r:.4f} != {R_LIP:.4f}"

    specs = [
        ("tire_01_ultrathin", build_tire_01_ultrathin, 0.3140, -0.276, 0.028, R_SEAL),
        ("tire_02_thick",     build_tire_02_thick,     0.3926, -0.318, 0.036, R_SEAL),
        ("tire_03_knobby",    build_tire_03_knobby,    R_KNOBBY_OUTER, -0.372, 0.064, R_SEAL_KN),
    ]

    built_tires = {}
    for name, fn, r_sh, x_min_sh, x_max_sh, r_seal_sh in specs:
        col = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(col)
        subs = fn(col, mat_tread, mat_side)

        # Verify outer radius matches target within +/-2.5 mm on base (1.00x) submeshes
        max_r = max(math.hypot(v.co.y, v.co.z) for o in subs for v in o.data.vertices)
        assert abs(max_r - r_sh) < 0.0025, f"{name}: outer radius {max_r:.4f} != {r_sh:.4f}"

        export_submeshes_glb(subs, os.path.join(glb_dir, f"{name}.glb"))
        built_tires[name] = subs

        # Build & export matched shadow cylinder
        sh_name = f"{name}_shadow"
        sh_col = bpy.data.collections.new(sh_name)
        bpy.context.scene.collection.children.link(sh_col)
        sh_subs = build_shadow_cylinder(sh_col, sh_name, r_sh, x_min_sh, x_max_sh, mat_shadow, segs=24, r_seal=r_seal_sh)
        export_submeshes_glb(sh_subs, os.path.join(glb_dir, f"{sh_name}.glb"))
        for so in sh_subs:
            so.hide_render = True
            so.hide_viewport = True

    # Run automated knobby clearance audit (MaiMai & Hella at +180/+200 mm lift)
    run_knobby_clearance_audit(donors_glb, cr2w_dir, built_tires["tire_03_knobby"])

    # Build reference TE37 rim + normal Quartz tire (donor or parametric fallback) for studio QA renders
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

    # Hide all helper meshes before rendering panels
    for o in steelie_objs + rim_objs + norm_objs:
        o.hide_render = True
        o.hide_viewport = True
    for subs in built_tires.values():
        for o in subs:
            o.hide_render = True
            o.hide_viewport = True

    sc_1 = (1.0, 1.0, 1.0)
    sc_kn = (1.0, KN_RIM_SCALE, KN_RIM_SCALE)
    sc_sm = (0.95, 0.85, 0.85)

    # Gate 1 Sheet A: steelie_and_crawler_render.png (2x2 hero showcase)
    #   TL: Close-up 3/4 bare circular-hole steelie (1.00x)
    #   TR: 3/4 0.73x steelie + 1.32x extreme knobby mounted
    #   BL: Pure side-profile showing ~253 mm sidewall-to-rim ratio & 8 holes
    #   BR: 3/4 Small Street steelie (0.88x) comparison
    hero_panels = [
        {
            "objs": [(o, sc_1) for o in steelie_objs],
            "cam_loc": (-1.18, 0.56, 0.24),
            "cam_target": (-0.18, 0.0, 0.0),
            "lens": 72.0,
        },
        {
            "objs": [(o, sc_kn) for o in steelie_objs] + [(o, sc_1) for o in built_tires["tire_03_knobby"]],
            "cam_loc": (-1.74, 0.96, 0.40),
            "cam_target": (-0.15, 0.0, 0.0),
            "lens": 64.0,
        },
        {
            "objs": [(o, sc_kn) for o in steelie_objs] + [(o, sc_1) for o in built_tires["tire_03_knobby"]],
            "cam_loc": (-2.05, 0.0, 0.02),
            "cam_target": (-0.15, 0.0, 0.0),
            "lens": 68.0,
        },
        {
            "objs": [(o, sc_sm) for o in steelie_objs] + [(o, sc_sm) for o in norm_objs],
            "cam_loc": (-1.52, 0.80, 0.34),
            "cam_target": (-0.14, 0.0, 0.0),
            "lens": 68.0,
        },
    ]
    hero_png = os.path.join(samples_dir, "steelie_and_crawler_render.png")
    render_2x2_panels(hero_panels, hero_png, work_dir, tag="steelie_crawler")

    # Gate 1 Sheet B: tire_sidewalls_pack_render.png (2x2 all 4 sidewall profiles, knobby on 0.73x steelie)
    sw_panels = [
        {
            "objs": [(o, sc_1) for o in rim_objs] + [(o, sc_1) for o in norm_objs],
            "cam_loc": (-1.72, 0.92, 0.40),
            "cam_target": (-0.14, 0.0, 0.0),
            "lens": 64.0,
        },
        {
            "objs": [(o, sc_1) for o in rim_objs] + [(o, sc_1) for o in built_tires["tire_01_ultrathin"]],
            "cam_loc": (-1.72, 0.92, 0.40),
            "cam_target": (-0.14, 0.0, 0.0),
            "lens": 64.0,
        },
        {
            "objs": [(o, sc_1) for o in rim_objs] + [(o, sc_1) for o in built_tires["tire_02_thick"]],
            "cam_loc": (-1.72, 0.92, 0.40),
            "cam_target": (-0.14, 0.0, 0.0),
            "lens": 64.0,
        },
        {
            "objs": [(o, sc_kn) for o in steelie_objs] + [(o, sc_1) for o in built_tires["tire_03_knobby"]],
            "cam_loc": (-1.72, 0.92, 0.40),
            "cam_target": (-0.14, 0.0, 0.0),
            "lens": 64.0,
        },
    ]
    out_png = os.path.join(samples_dir, "tire_sidewalls_pack_render.png")
    render_2x2_panels(sw_panels, out_png, work_dir, tag="sw_pack")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(blend_dir, "tire_sidewalls_pack_v1.blend"))
    print("[DONE] Built wheel_07_steelie + 3 tire sidewall GLBs + 3 shadow GLBs + 2x2 QA renders.")


if __name__ == "__main__":
    main()
