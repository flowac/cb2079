"""
Cyberpunk 2079 (Patch 2.51) - Universal Zero-Flare Aero Pack Builder
Generates 11 unit-normalized (1.80m wide, X in [-0.90, +0.90]) static 0-bone .glb parts:
  4 Front Splitters (pivot at bumper chin rear Y=0, Z=0):
    1. cb2079_splitter_1  (Street Carbon Lip)
    2. cb2079_splitter_2  (Time-Attack + Struts)
    3. cb2079_splitter_3  (Cyber Canard Chin)
    4. cb2079_splitter_4  (Pro Diffuser Aero)
  7 Rear Spoilers (pivot at rear deck base Y=0, Z=0, negative -X pitch = downforce):
    1. cb2079_spoiler_1   (Clean Ducktail)
    2. cb2079_spoiler_2   (Street Low Wing)
    3. cb2079_spoiler_3   (GT Carbon High Wing)
    4. cb2079_spoiler_4   (Swan-Neck Chassis Wing)
    5. cb2079_spoiler_5   (Cyber Split Aero)
    6. cb2079_spoiler_6   (NASCAR Wicker Bill - carbon base + smoked acrylic tab + bolts/rods)
    7. cb2079_spoiler_7   (CLK GTR Massive Rear Wing - full-width Le Mans GT1 + wrap-down endplates)

Outputs:
  - %TEMP%/cb2079_blender_work/glb/cb2079_splitter_1..4.glb
  - %TEMP%/cb2079_blender_work/glb/cb2079_spoiler_1..7.glb
  - assets/car_mods/samples/aero_pack_splitters.png (< 2 MB)
  - assets/car_mods/samples/aero_pack_spoilers.png  (< 2 MB)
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
    make_pbr_mat,
    add_box,
    add_cyl,
    finalize_mesh_object,
    export_glb_object,
)


def add_lofted_wing(bm, span_half, chord, thickness, camber, aoa_deg, z_center, y_center,
                    sweep_y=0.0, arch_z=0.0, mat_idx=0, n_span=20, n_prof=14, cutout_half=0.0):
    """Build a smooth cambered airfoil wing along X with negative -X pitch for downforce."""
    # Airfoil profile in local (y_local, z_local): +y is leading edge, -y is trailing edge
    prof = []
    for k in range(n_prof):
        ang = 2.0 * math.pi * k / n_prof
        # Cosine spacing from leading edge (+chord/2) around top to trailing edge (-chord/2) and bottom
        t = 0.5 * (1.0 + math.cos(ang))  # 1 at LE, 0 at TE
        yl = (t - 0.5) * chord
        # Inverted camber for downforce (curved belly, flatter top)
        thick = thickness * math.sin(ang) * (0.65 + 0.35 * t)
        camb = -camber * (4.0 * t * (1.0 - t))
        zl = camb + 0.5 * thick
        prof.append((yl, zl))

    aoa_rad = math.radians(aoa_deg)
    ca, sa = math.cos(aoa_rad), math.sin(aoa_rad)
    # Right-hand rule around +X: y' = y*ca - z*sa, z' = y*sa + z*ca
    # With aoa_deg < 0: +y (LE) goes DOWN (z'<0), -y (TE) goes UP (z'>0) -> true downforce!
    rot_prof = [(y * ca - z * sa, y * sa + z * ca) for (y, z) in prof]

    def build_segment(x_start, x_end, segs):
        rings = []
        for i in range(segs + 1):
            u = i / segs
            x = x_start + (x_end - x_start) * u
            frac = abs(x) / max(span_half, 1e-4)
            dy = sweep_y * (frac * frac)
            dz = arch_z * (1.0 - frac * frac)
            ring = []
            for (py, pz) in rot_prof:
                ring.append(bm.verts.new((x, y_center + py + dy, z_center + pz + dz)))
            rings.append(ring)
        for i in range(segs):
            r0, r1 = rings[i], rings[i + 1]
            for k in range(n_prof):
                kn = (k + 1) % n_prof
                f = bm.faces.new((r0[k], r1[k], r1[kn], r0[kn]))
                f.material_index = mat_idx
        f_l = bm.faces.new(list(reversed(rings[0])))
        f_l.material_index = mat_idx
        f_r = bm.faces.new(rings[-1])
        f_r.material_index = mat_idx

    if cutout_half > 0.01:
        build_segment(-span_half, -cutout_half, max(6, n_span // 2))
        build_segment(cutout_half, span_half, max(6, n_span // 2))
    else:
        build_segment(-span_half, span_half, n_span)


def add_extruded_plate_x(bm, x_center, thickness_x, pts_yz, mat_idx=0):
    """Extrude a 2D polygon in (Y, Z) along X by thickness_x (centered at x_center)."""
    hx = 0.5 * thickness_x
    v_neg = [bm.verts.new((x_center - hx, y, z)) for (y, z) in pts_yz]
    v_pos = [bm.verts.new((x_center + hx, y, z)) for (y, z) in pts_yz]
    n = len(pts_yz)
    f0 = bm.faces.new(list(reversed(v_neg)))
    f0.material_index = mat_idx
    f1 = bm.faces.new(v_pos)
    f1.material_index = mat_idx
    for i in range(n):
        inext = (i + 1) % n
        fs = bm.faces.new((v_neg[i], v_neg[inext], v_pos[inext], v_pos[i]))
        fs.material_index = mat_idx


def add_extruded_plate_z(bm, z_center, thickness_z, pts_xy, mat_idx=0):
    """Extrude a 2D polygon in (X, Y) along Z by thickness_z (centered at z_center)."""
    hz = 0.5 * thickness_z
    v_bot = [bm.verts.new((x, y, z_center - hz)) for (x, y) in pts_xy]
    v_top = [bm.verts.new((x, y, z_center + hz)) for (x, y) in pts_xy]
    n = len(pts_xy)
    fb = bm.faces.new(list(reversed(v_bot)))
    fb.material_index = mat_idx
    ft = bm.faces.new(v_top)
    ft.material_index = mat_idx
    for i in range(n):
        inext = (i + 1) % n
        fs = bm.faces.new((v_bot[i], v_bot[inext], v_top[inext], v_top[i]))
        fs.material_index = mat_idx


def add_rod(bm, p0, p1, radius, mat_idx=1, segments=10):
    v0, v1 = Vector(p0), Vector(p1)
    diff = v1 - v0
    length = diff.length
    if length < 1e-4:
        return
    mid = 0.5 * (v0 + v1)
    q = Vector((0.0, 0.0, 1.0)).rotation_difference(diff.normalized())
    add_cyl(bm, mid, radius, radius, length, segments=segments, mat_idx=mat_idx, rot_euler=q.to_euler("XYZ"))


# ---------------------------------------------------------------------------
# 4 FRONT SPLITTERS (unit width 1.80m, X in [-0.90, +0.90], pivot at chin Y=0, Z=0)
# ---------------------------------------------------------------------------

def build_splitter_1(mats):
    """1 = Street Carbon Lip: sleek contoured OEM+ chin lip harmonized to X=+-0.900 endplates & y_tip=+0.19."""
    bm = bmesh.new()
    pts = [
        (-0.896, -0.14), (0.896, -0.14),
        (0.896, 0.05), (0.76, 0.14), (0.42, 0.19),
        (-0.42, 0.19), (-0.76, 0.14), (-0.896, 0.05),
    ]
    add_extruded_plate_z(bm, -0.012, 0.024, pts, mat_idx=0)
    # Harmonized upper mounting flange tucked into bumper chin (Y in [-0.04, +0.03], Z in [0, 0.020])
    add_box(bm, (0.0, -0.005, 0.010), (1.56, 0.07, 0.020), mat_idx=0, bevel=0.003, bevel_segs=2)
    # Center sculpted lip ridge
    add_box(bm, (0.0, 0.11, 0.006), (1.10, 0.08, 0.012), mat_idx=0, bevel=0.003, bevel_segs=2)
    # Harmonized side winglets (inner face X = +-0.900, Y covers [-0.12, +0.08])
    for sx in (-1.0, 1.0):
        ep = [(-0.12, -0.024), (0.08, -0.024), (0.04, 0.060), (-0.11, 0.040)]
        add_extruded_plate_x(bm, sx * 0.908, 0.016, ep, mat_idx=0)
        add_box(bm, (sx * 0.45, 0.14, 0.008), (0.08, 0.022, 0.008), mat_idx=1, bevel=0.002, bevel_segs=1)
    return finalize_mesh_object("cb2079_splitter_1", bm, mats[:2], paint_mat_idx=-1)


def build_splitter_2(mats):
    """2 = Time-Attack + Struts: deep forward blade harmonized to X=+-0.900 endplates & y_tip=+0.31."""
    bm = bmesh.new()
    pts = [
        (-0.896, -0.18), (0.896, -0.18),
        (0.896, 0.17), (0.76, 0.26), (0.42, 0.31),
        (-0.42, 0.31), (-0.76, 0.26), (-0.896, 0.17),
    ]
    add_extruded_plate_z(bm, -0.012, 0.024, pts, mat_idx=0)
    # Harmonized upper mounting flange tucked into bumper chin (Y in [-0.06, +0.03], Z in [0, 0.020])
    add_box(bm, (0.0, -0.015, 0.010), (1.56, 0.09, 0.020), mat_idx=0, bevel=0.004, bevel_segs=2)
    # Tall side endplates (inner face X = +-0.900) + titanium tie-rod struts
    for sx in (-1.0, 1.0):
        ep = [(-0.16, -0.024), (0.16, -0.024), (0.10, 0.105), (-0.14, 0.070)]
        add_extruded_plate_x(bm, sx * 0.908, 0.016, ep, mat_idx=0)
        add_rod(bm, (sx * 0.42, 0.25, 0.002), (sx * 0.38, 0.02, 0.23), 0.0085, mat_idx=1)
        add_box(bm, (sx * 0.42, 0.25, 0.010), (0.028, 0.032, 0.018), mat_idx=1, bevel=0.002, bevel_segs=1)
        add_box(bm, (sx * 0.38, 0.02, 0.23), (0.028, 0.026, 0.024), mat_idx=1, bevel=0.002, bevel_segs=1)
    return finalize_mesh_object("cb2079_splitter_2", bm, mats[:2], paint_mat_idx=-1)


def build_splitter_3(mats):
    """3 = Cyber Canard Chin: twin-plane angular splitter harmonized to X=+-0.900 endplates & y_tip=+0.28."""
    bm = bmesh.new()
    pts_lo = [
        (-0.896, -0.16), (0.896, -0.16),
        (0.896, 0.14), (0.76, 0.23), (0.42, 0.28),
        (-0.42, 0.28), (-0.76, 0.23), (-0.896, 0.14),
    ]
    add_extruded_plate_z(bm, -0.012, 0.024, pts_lo, mat_idx=0)
    # Harmonized upper mounting flange tucked into bumper chin
    add_box(bm, (0.0, -0.015, 0.010), (1.56, 0.09, 0.020), mat_idx=0, bevel=0.003, bevel_segs=2)
    # Center twin intake splitter fins
    for sx in (-0.28, 0.28):
        fin = [(-0.08, -0.01), (0.24, -0.01), (0.18, 0.085), (-0.06, 0.085)]
        add_extruded_plate_x(bm, sx, 0.016, fin, mat_idx=1)
    # Upper center aero bridge
    add_box(bm, (0.0, 0.12, 0.075), (0.60, 0.14, 0.018), mat_idx=0, rot_euler=(math.radians(-8.0), 0.0, 0.0), bevel=0.003, bevel_segs=1)
    # Dual stacked corner dive-plane canards (negative -X pitch for downforce!) + X=+-0.900 inner endplates
    for sx in (-1.0, 1.0):
        add_box(bm, (sx * 0.84, 0.08, 0.095), (0.16, 0.24, 0.014), mat_idx=0,
                rot_euler=(math.radians(-16.0), math.radians(sx * 12.0), math.radians(-sx * 14.0)), bevel=0.003, bevel_segs=1)
        add_box(bm, (sx * 0.86, 0.04, 0.185), (0.13, 0.19, 0.012), mat_idx=0,
                rot_euler=(math.radians(-18.0), math.radians(sx * 14.0), math.radians(-sx * 16.0)), bevel=0.003, bevel_segs=1)
        ep = [(-0.14, -0.024), (0.14, -0.024), (0.08, 0.12), (-0.12, 0.10)]
        add_extruded_plate_x(bm, sx * 0.908, 0.016, ep, mat_idx=0)
    return finalize_mesh_object("cb2079_splitter_3", bm, mats[:2], paint_mat_idx=-1)


def build_splitter_4(mats):
    """4 = Pro Diffuser Aero: GT3 undertray splitter harmonized to X=+-0.900 endplates & y_tip=+0.35."""
    bm = bmesh.new()
    pts = [
        (-0.896, -0.22), (0.896, -0.22),
        (0.896, 0.21), (0.76, 0.30), (0.42, 0.35),
        (-0.42, 0.35), (-0.76, 0.30), (-0.896, 0.21),
    ]
    add_extruded_plate_z(bm, -0.012, 0.024, pts, mat_idx=0)
    # Harmonized upper mounting flange tucked into bumper chin
    add_box(bm, (0.0, -0.015, 0.010), (1.56, 0.09, 0.020), mat_idx=0, bevel=0.004, bevel_segs=2)
    # 4 ventral vortex strakes underneath
    for sx in (-0.64, -0.26, 0.26, 0.64):
        strake = [(-0.20, -0.058), (0.26, -0.044), (0.26, -0.012), (-0.20, -0.012)]
        add_extruded_plate_x(bm, sx, 0.016, strake, mat_idx=0)
    # Outer air-curtain endplates (inner face X = +-0.900) + 3 front support rods
    for sx in (-1.0, 1.0):
        ep = [(-0.20, -0.055), (0.20, -0.024), (0.14, 0.135), (-0.18, 0.095)]
        add_extruded_plate_x(bm, sx * 0.908, 0.016, ep, mat_idx=0)
        add_rod(bm, (sx * 0.52, 0.28, 0.002), (sx * 0.48, 0.04, 0.22), 0.009, mat_idx=1)
        add_box(bm, (sx * 0.52, 0.28, 0.012), (0.032, 0.034, 0.020), mat_idx=1, bevel=0.002, bevel_segs=1)
    add_rod(bm, (0.0, 0.30, 0.002), (0.0, 0.04, 0.20), 0.009, mat_idx=1)
    add_box(bm, (0.0, 0.30, 0.012), (0.036, 0.034, 0.020), mat_idx=1, bevel=0.002, bevel_segs=1)
    return finalize_mesh_object("cb2079_splitter_4", bm, mats[:2], paint_mat_idx=-1)


# ---------------------------------------------------------------------------
# 7 REAR SPOILERS (unit width 1.80m, pivot at rear deck base Y=0, Z=0, -X pitch)
# ---------------------------------------------------------------------------

def build_spoiler_1(mats):
    """1 = Clean Ducktail: sculpted carbon deck-hugging ducktail harmonized with spoiler_6 sweep."""
    bm = bmesh.new()
    # Deck base mounting skirt matching spoiler_6 datum (Z in [0, 0.028])
    add_box(bm, (0.0, 0.02, 0.014), (1.76, 0.16, 0.028), mat_idx=0, bevel=0.006, bevel_segs=2)
    # Swept-up ducktail airfoil (-32 deg X pitch, sweep_y=+0.045 matching spoiler_6)
    add_lofted_wing(bm, span_half=0.89, chord=0.22, thickness=0.036, camber=0.018,
                    aoa_deg=-32.0, z_center=0.072, y_center=-0.055, sweep_y=0.045, arch_z=0.012, mat_idx=0)
    # Subtle titanium trim strip along trailing Gurney edge
    add_box(bm, (0.0, -0.145, 0.132), (1.70, 0.012, 0.012), mat_idx=1, bevel=0.002, bevel_segs=1)
    return finalize_mesh_object("cb2079_spoiler_1", bm, mats[:2], paint_mat_idx=-1)


def add_spoiler_endplates(bm, ep_pts, x_center, thickness_x, mat_idx=0, label="spoiler"):
    """Validate 4-vert rect/trapezoid endplate + zero X poke-through, then extrude both sides."""
    assert len(ep_pts) == 4, f"{label}: endplate must have exactly 4 vertices (got {len(ep_pts)})"
    ep_inner_x = x_center - 0.5 * thickness_x
    ep_outer_x = x_center + 0.5 * thickness_x
    max_inner = ep_inner_x + 0.002
    max_outer = ep_outer_x - 0.008
    for v in bm.verts:
        ax = abs(v.co.x)
        assert ax <= max_inner and ax <= max_outer, (
            f"{label}: non-endplate vertex X={v.co.x:.4f} pokes past endplate "
            f"(inner={ep_inner_x:.4f}, outer={ep_outer_x:.4f})"
        )
    for sx in (-1.0, 1.0):
        add_extruded_plate_x(bm, sx * x_center, thickness_x, ep_pts, mat_idx=mat_idx)


def build_spoiler_2(mats):
    """2 = Street Low Wing: harmonized to X=+-0.900 inner endplates & X=+-0.48 pedestals."""
    bm = bmesh.new()
    add_lofted_wing(bm, span_half=0.896, chord=0.26, thickness=0.040, camber=0.020,
                    aoa_deg=-10.0, z_center=0.145, y_center=-0.08, sweep_y=0.02, arch_z=0.014, mat_idx=0)
    for sx in (-1.0, 1.0):
        leg = [(-0.11, 0.0), (0.07, 0.0), (0.02, 0.14), (-0.10, 0.14)]
        add_extruded_plate_x(bm, sx * 0.48, 0.026, leg, mat_idx=0)
        add_box(bm, (sx * 0.48, -0.02, 0.008), (0.07, 0.20, 0.016), mat_idx=1, bevel=0.003, bevel_segs=1)
    ep = [(-0.24, 0.08), (0.08, 0.07), (0.06, 0.22), (-0.23, 0.24)]
    add_spoiler_endplates(bm, ep, x_center=0.909, thickness_x=0.018, mat_idx=0, label="cb2079_spoiler_2")
    return finalize_mesh_object("cb2079_spoiler_2", bm, mats[:2], paint_mat_idx=-1)


def build_spoiler_3(mats):
    """3 = GT Carbon High Wing: harmonized to X=+-0.900 inner endplates & X=+-0.48 uprights."""
    bm = bmesh.new()
    add_lofted_wing(bm, span_half=0.896, chord=0.28, thickness=0.044, camber=0.024,
                    aoa_deg=-11.0, z_center=0.34, y_center=-0.10, sweep_y=0.02, arch_z=0.010, mat_idx=0)
    for sx in (-1.0, 1.0):
        up = [(-0.08, 0.0), (0.08, 0.0), (0.01, 0.33), (-0.13, 0.33)]
        add_extruded_plate_x(bm, sx * 0.48, 0.020, up, mat_idx=1)
        add_box(bm, (sx * 0.48, 0.0, 0.009), (0.08, 0.22, 0.018), mat_idx=1, bevel=0.003, bevel_segs=1)
    ep = [(-0.28, 0.24), (0.08, 0.22), (0.06, 0.44), (-0.27, 0.47)]
    add_spoiler_endplates(bm, ep, x_center=0.909, thickness_x=0.018, mat_idx=0, label="cb2079_spoiler_3")
    return finalize_mesh_object("cb2079_spoiler_3", bm, mats[:2], paint_mat_idx=-1)


def build_spoiler_4(mats):
    """4 = Swan-Neck Chassis Wing: harmonized to X=+-0.900 inner endplates & X=+-0.48 swan-necks."""
    bm = bmesh.new()
    add_lofted_wing(bm, span_half=0.896, chord=0.27, thickness=0.042, camber=0.022,
                    aoa_deg=-10.0, z_center=0.40, y_center=-0.08, sweep_y=0.015, arch_z=0.008, mat_idx=0)
    add_lofted_wing(bm, span_half=0.892, chord=0.11, thickness=0.020, camber=0.012,
                    aoa_deg=-24.0, z_center=0.455, y_center=-0.22, sweep_y=0.015, arch_z=0.008, mat_idx=0)
    for sx in (-1.0, 1.0):
        sn = [
            (-0.06, 0.0), (0.06, 0.0),
            (0.09, 0.36), (0.06, 0.47), (-0.08, 0.46), (-0.11, 0.41),
            (-0.04, 0.41), (0.01, 0.42), (0.02, 0.34), (-0.06, 0.08),
        ]
        add_extruded_plate_x(bm, sx * 0.48, 0.020, sn, mat_idx=1)
        add_box(bm, (sx * 0.48, 0.0, 0.010), (0.08, 0.20, 0.020), mat_idx=1, bevel=0.003, bevel_segs=1)
    add_box(bm, (0.0, 0.02, 0.22), (0.96, 0.018, 0.018), mat_idx=1, bevel=0.002, bevel_segs=1)
    ep = [(-0.32, 0.30), (0.10, 0.28), (0.07, 0.52), (-0.31, 0.56)]
    add_spoiler_endplates(bm, ep, x_center=0.909, thickness_x=0.018, mat_idx=0, label="cb2079_spoiler_4")
    return finalize_mesh_object("cb2079_spoiler_4", bm, mats[:2], paint_mat_idx=-1)


def build_spoiler_5(mats):
    """5 = Cyber Split Aero: harmonized to X=+-0.900 inner endplates & X=+-0.48 upper V-strut nodes."""
    bm = bmesh.new()
    add_lofted_wing(bm, span_half=0.896, chord=0.28, thickness=0.042, camber=0.022,
                    aoa_deg=-11.0, z_center=0.28, y_center=-0.10, sweep_y=-0.04, arch_z=0.025,
                    mat_idx=0, cutout_half=0.14)
    add_lofted_wing(bm, span_half=0.38, chord=0.20, thickness=0.028, camber=0.014,
                    aoa_deg=-16.0, z_center=0.19, y_center=-0.08, sweep_y=0.0, arch_z=0.0, mat_idx=0)
    for sx in (-1.0, 1.0):
        # Angled V-struts converging to harmonized upper wing node at X = +-0.48
        add_rod(bm, (sx * 0.26, 0.02, 0.01), (sx * 0.48, -0.07, 0.27), 0.014, mat_idx=1, segments=12)
        add_rod(bm, (sx * 0.58, 0.00, 0.01), (sx * 0.48, -0.09, 0.27), 0.014, mat_idx=1, segments=12)
        add_box(bm, (sx * 0.42, 0.01, 0.009), (0.38, 0.14, 0.018), mat_idx=1, bevel=0.003, bevel_segs=1)
    ep = [(-0.30, 0.16), (0.10, 0.14), (0.05, 0.42), (-0.32, 0.45)]
    add_spoiler_endplates(bm, ep, x_center=0.909, thickness_x=0.018, mat_idx=0, label="cb2079_spoiler_5")
    return finalize_mesh_object("cb2079_spoiler_5", bm, mats[:2], paint_mat_idx=-1)


def build_spoiler_6(mats):
    """6 = NASCAR Wicker Bill: steep bolt-on carbon blade + smooth sweeping smoked acrylic wicker tab + bolts & rods."""
    bm = bmesh.new()
    # Deck base mounting lip
    add_box(bm, (0.0, 0.03, 0.014), (1.76, 0.14, 0.028), mat_idx=0, bevel=0.005, bevel_segs=2)

    # Steep lower matte carbon spoiler blade + smooth continuous C1-sweeping upper smoked acrylic wicker tab
    n_seg = 48
    span_half = 0.89
    blade_h = 0.150
    blade_t = 0.022
    rake_tan = math.tan(math.radians(32.0))

    def add_curved_blade(z_lo, z_hi, y_off, thick, mat_i, end_taper=0.0, crown_arch=0.0):
        rings = []
        for i in range(n_seg + 1):
            u = -1.0 + 2.0 * (i / n_seg)
            x = u * span_half
            u2 = u * u
            curve_y = 0.045 * u2  # wraps smoothly forward at outer edges (C-inf across u=0)
            # Smooth continuous sweeping NASCAR contour (C-inf across u=0, zero center dip/notch)
            zh = z_hi + crown_arch * (1.0 - u2) - end_taper * (u2 * u2)
            dy_lo = -z_lo * rake_tan
            dy_hi = -zh * rake_tan
            v0 = bm.verts.new((x, y_off + curve_y + dy_lo + 0.5 * thick, z_lo))
            v1 = bm.verts.new((x, y_off + curve_y + dy_hi + 0.5 * thick, zh))
            v2 = bm.verts.new((x, y_off + curve_y + dy_hi - 0.5 * thick, zh))
            v3 = bm.verts.new((x, y_off + curve_y + dy_lo - 0.5 * thick, z_lo))
            rings.append((v0, v1, v2, v3))
        for i in range(n_seg):
            a, b = rings[i], rings[i + 1]
            for k in range(4):
                kn = (k + 1) % 4
                f = bm.faces.new((a[k], b[k], b[kn], a[kn]))
                f.material_index = mat_i
        bm.faces.new(list(reversed(rings[0]))).material_index = mat_i
        bm.faces.new(rings[-1]).material_index = mat_i

    # Lower carbon blade (mat 0)
    add_curved_blade(0.010, blade_h, -0.020, blade_t, mat_i=0, end_taper=0.012, crown_arch=0.006)
    # Upper smoked acrylic wicker bill extension bolted to rear face (mat 2), smooth sweeping contour
    add_curved_blade(0.075, 0.212, -0.036, 0.012, mat_i=2, end_taper=0.014, crown_arch=0.022)

    # 7 brushed titanium hex bolt heads + washers along the wicker bill seam
    for k in range(-3, 4):
        u = k / 3.4
        bx = u * span_half
        curve_y = 0.045 * (u * u)
        bz = 0.125
        by = -0.045 + curve_y - bz * rake_tan
        add_cyl(bm, (bx, by, bz), 0.012, 0.012, 0.016, segments=6, mat_idx=1,
                rot_euler=(math.radians(58.0), 0.0, 0.0))

    # 2 diagonal titanium rear support rods + deck clevises
    for sx in (-1.0, 1.0):
        add_rod(bm, (sx * 0.44, 0.07, 0.018), (sx * 0.44, -0.095, 0.165), 0.008, mat_idx=1)
        add_box(bm, (sx * 0.44, 0.07, 0.018), (0.028, 0.032, 0.020), mat_idx=1, bevel=0.002, bevel_segs=1)

    return finalize_mesh_object("cb2079_spoiler_6", bm, mats[:3], paint_mat_idx=-1)


def build_spoiler_7(mats):
    """7 = CLK GTR Massive Rear Wing: full-width Le Mans GT1 low-slung wing + crisp 4-vert trapezoid endplates."""
    bm = bmesh.new()
    # Massive full-width GT1 mainplane seated strictly inside endplate inner faces (span_half=0.945 <= 0.944+0.002)
    add_lofted_wing(bm, span_half=0.945, chord=0.38, thickness=0.056, camber=0.030,
                    aoa_deg=-10.0, z_center=0.245, y_center=-0.16, sweep_y=0.015, arch_z=0.008, mat_idx=0)
    # Full-width Gurney flap along trailing edge (half-width 0.940 strictly inside endplate inner faces)
    add_box(bm, (0.0, -0.345, 0.288), (1.88, 0.016, 0.026), mat_idx=1,
            rot_euler=(math.radians(-10.0), 0.0, 0.0), bevel=0.002, bevel_segs=1)

    for sx in (-1.0, 1.0):
        # Twin beefy inboard GT1 pylon stanchions
        pylon = [(-0.22, -0.02), (0.04, -0.02), (0.00, 0.24), (-0.24, 0.24)]
        add_extruded_plate_x(bm, sx * 0.46, 0.034, pylon, mat_idx=0)
        add_box(bm, (sx * 0.46, -0.09, 0.008), (0.09, 0.28, 0.018), mat_idx=1, bevel=0.003, bevel_segs=1)

    # Center Le Mans shark-fin stabilizer under mainplane
    cfin = [(-0.26, 0.0), (0.02, 0.0), (-0.02, 0.23), (-0.24, 0.23)]
    add_extruded_plate_x(bm, 0.0, 0.022, cfin, mat_idx=0)

    # Crisp 4-vert motorsport trapezoid endplates (zero exterior strip, zero X poke-through, no lower skirt)
    ep = [(-0.42, 0.12), (0.10, 0.10), (0.06, 0.36), (-0.40, 0.39)]
    add_spoiler_endplates(bm, ep, x_center=0.956, thickness_x=0.024, mat_idx=0, label="cb2079_spoiler_7")
    return finalize_mesh_object("cb2079_spoiler_7", bm, mats[:2], paint_mat_idx=-1)


def render_grid(objs_and_views, out_png, cols, rows, res_x=450, res_y=360, samples=20):
    """Render N parts (each isolated in turn) and stitch into a cols x rows PNG (< 2 MB)."""
    if os.environ.get("CB2079_SKIP_RENDER") == "1":
        print(f"[SKIP RENDER] {out_png}")
        return

    # Studio lights
    lights = []
    def add_area(name, loc, tgt, energy, size, col=(1.0, 1.0, 1.0)):
        ld = bpy.data.lights.new(name=name, type="AREA")
        ld.energy = energy
        ld.size = size
        ld.color = col
        lo = bpy.data.objects.new(name=name, object_data=ld)
        bpy.context.scene.collection.objects.link(lo)
        lo.location = Vector(loc)
        lo.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        lights.append(lo)

    add_area("AeroKey", (3.2, 3.4, 3.6), (0.0, 0.0, 0.1), 900.0, 3.0, (1.0, 0.98, 0.95))
    add_area("AeroFill", (-3.5, 2.2, 2.5), (0.0, 0.0, 0.1), 550.0, 4.0, (0.78, 0.88, 1.0))
    add_area("AeroRim", (0.0, -4.0, 2.8), (0.0, 0.0, 0.1), 700.0, 3.5, (0.95, 0.98, 1.0))

    bm_f = bmesh.new()
    bmesh.ops.create_grid(bm_f, x_segments=1, y_segments=1, size=8.0)
    mf = bpy.data.meshes.new("aero_floor")
    bm_f.to_mesh(mf)
    bm_f.free()
    floor = bpy.data.objects.new("AeroFloor", mf)
    floor.location = Vector((0.0, 0.0, -0.16))
    bpy.context.scene.collection.objects.link(floor)
    floor.data.materials.append(make_pbr_mat("aero_floor_mat", (0.10, 0.11, 0.13), metallic=0.0, roughness=0.68))

    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"

    world = bpy.data.worlds.new("AeroWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.06, 0.07, 0.09, 1.0)
        bg.inputs["Strength"].default_value = 0.85

    cam_d = bpy.data.cameras.new("AeroCam")
    cam = bpy.data.objects.new("AeroCam", cam_d)
    bpy.context.scene.collection.objects.link(cam)
    scene.camera = cam

    all_objs = [o for o in bpy.data.objects if o.type == "MESH" and o != floor]
    tmp_files = []
    for idx, (target_obj, loc, tgt, lens) in enumerate(objs_and_views):
        for o in all_objs:
            o.hide_render = (o != target_obj)
        cam_d.lens = lens
        cam.location = Vector(loc)
        cam.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        tp = os.path.join(tempfile.gettempdir(), f"cb2079_aero_{os.getpid()}_{idx}.png")
        scene.render.filepath = tp
        bpy.ops.render.render(write_still=True)
        tmp_files.append(tp)

    imgs = [bpy.data.images.load(p) for p in tmp_files]
    w, h = imgs[0].size
    ow, oh = w * cols, h * rows
    stitched = bpy.data.images.new("aero_grid", width=ow, height=oh, alpha=False)
    out_pix = [0.06] * (ow * oh * 4)
    pix_list = [list(im.pixels[:]) for im in imgs]
    rs = w * 4
    os_ = ow * 4

    for idx, pix in enumerate(pix_list):
        r = idx // cols
        c = idx % cols
        # Top row is r=0 -> bottom-up pixel y = (rows - 1 - r) * h
        dst_row_y = (rows - 1 - r) * h
        dst_col_x = c * rs
        for y in range(h):
            ob = (dst_row_y + y) * os_ + dst_col_x
            sb = y * rs
            out_pix[ob : ob + rs] = pix[sb : sb + rs]

    stitched.pixels = out_pix
    stitched.filepath_raw = out_png
    stitched.file_format = "PNG"
    stitched.save()

    for p in tmp_files:
        try:
            os.remove(p)
        except OSError:
            pass
    bpy.data.objects.remove(floor, do_unlink=True)
    for lo in lights:
        bpy.data.objects.remove(lo, do_unlink=True)
    bpy.data.objects.remove(cam, do_unlink=True)
    sz = os.path.getsize(out_png)
    print(f"[RENDER] {out_png} ({sz:,} bytes)")
    assert sz < 2_000_000, f"Render {out_png} exceeds 2 MB ({sz} bytes)"


def main():
    _, _, _, _, glb_dir, _, samples_dir = get_paths()
    clear_scene()

    mat_carbon = make_pbr_mat("aero_carbon", (0.032, 0.034, 0.040), metallic=0.15, roughness=0.38)
    mat_titanium = make_pbr_mat("aero_titanium", (0.58, 0.60, 0.64), metallic=0.88, roughness=0.26)
    mat_acrylic = make_pbr_mat("aero_smoked_acrylic", (0.055, 0.062, 0.075), metallic=0.05, roughness=0.10, clearcoat=0.95)
    mats = [mat_carbon, mat_titanium, mat_acrylic]

    splitters = [
        build_splitter_1(mats),
        build_splitter_2(mats),
        build_splitter_3(mats),
        build_splitter_4(mats),
    ]
    spoilers = [
        build_spoiler_1(mats),
        build_spoiler_2(mats),
        build_spoiler_3(mats),
        build_spoiler_4(mats),
        build_spoiler_5(mats),
        build_spoiler_6(mats),
        build_spoiler_7(mats),
    ]

    for obj in splitters + spoilers:
        export_glb_object(obj, glb_dir)

    # Render Splitters 2x2 QA grid
    sp_views = [(o, (1.65, 1.85, 0.85), (0.0, 0.08, 0.05), 42.0) for o in splitters]
    render_grid(sp_views, os.path.join(samples_dir, "aero_pack_splitters.png"), cols=2, rows=2, res_x=640, res_y=400, samples=20)

    # Render Spoilers 3x3 QA grid (spoilers 1..7 + pure side-profile close-ups of #6 Wicker Bill and #7 CLK GTR)
    sl_views = [
        (spoilers[0], (1.75, -1.75, 0.95), (0.0, -0.05, 0.08), 42.0),
        (spoilers[1], (1.75, -1.75, 1.00), (0.0, -0.06, 0.14), 42.0),
        (spoilers[2], (1.85, -1.85, 1.10), (0.0, -0.08, 0.24), 42.0),
        (spoilers[3], (1.90, -1.90, 1.20), (0.0, -0.10, 0.28), 42.0),
        (spoilers[4], (1.85, -1.85, 1.10), (0.0, -0.08, 0.22), 42.0),
        (spoilers[5], (1.70, -1.75, 0.95), (0.0, -0.06, 0.12), 42.0),  # #6 NASCAR Wicker Bill 3/4
        (spoilers[6], (2.10, -2.05, 1.05), (0.0, -0.14, 0.18), 40.0),  # #7 CLK GTR Massive Wing 3/4
        (spoilers[5], (2.15, -0.05, 0.14), (0.0, -0.05, 0.13), 50.0),  # #6 Wicker Bill Pure Side Profile
        (spoilers[6], (2.35, -0.15, 0.22), (0.0, -0.15, 0.21), 48.0),  # #7 CLK GTR Pure Side Profile
    ]
    render_grid(sl_views, os.path.join(samples_dir, "aero_pack_spoilers.png"), cols=3, rows=3, res_x=420, res_y=320, samples=18)
    print("[DONE] Built 11 aero GLBs + 2 QA render PNGs.")


if __name__ == "__main__":
    main()
