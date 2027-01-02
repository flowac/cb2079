"""
Cyberpunk 2079 (Patch 2.51) - Scavenged Highway Guardrail & Massive Front Plow Aero Pack Builder
Generates 9 static 0-bone .glb parts + 2 QA render grids per docs/GUARDRAIL_PLOW_AERO_PLAN.md:
  4 Wide & Chunky AASHTO M180 Highway Guardrail parts (unit outer width 1.934 m, +20 cm/side via $railScale):
    - cb2079_splitter_5.glb   (Guardrail Front Splitter)
    - cb2079_spoiler_8.glb    (Guardrail Rear Spoiler - 4-vert trapezoid steel endplates)
    - cb2079_spoiler_9.glb    (Guardrail Wicker Bill)
    - cb2079_stack_wing_5.glb (Stacked Guardrail Upper Wing on X=0 central mono-pylon)
  5 Concept-Exact Front Plow + Dedicated Styling parts (unit outer width 1.920 m, +7 cm/side via $plowScale):
    - cb2079_splitter_6.glb   (Pro Carbon Front Plow - 4-vert trapezoid carbon endplates)
    - cb2079_splitter_7.glb   (Guardrail Front Plow - double-stacked 16 deg V-chevron W-beam snowplow)
    - cb2079_weld_plow.glb    (Dedicated Tall V-Plow Amateur Stick-Welds)
    - cb2079_xmas_plow_a.glb  (Dedicated Full-Face V-Plow Xmas Lights - wire/tape/dead/steady bulbs)
    - cb2079_xmas_plow_b.glb  (Dedicated Full-Face V-Plow Xmas Lights - flickering + EV=11.5 bulbs)

Outputs:
  - %TEMP%/cb2079_blender_work/glb/*.glb
  - assets/car_mods/samples/guardrail_aero_pack.png   (< 2 MB)
  - assets/car_mods/samples/front_plow_aero_pack.png  (< 2 MB)
"""

import math
import os
import random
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
    build_bvh_from_objects,
    finalize_mesh_object,
    export_glb_object,
)
from build_aero_pack import (
    add_lofted_wing,
    add_extruded_plate_x,
    add_extruded_plate_z,
    add_rod,
    add_spoiler_endplates,
)
from build_aero_styling_pack import (
    add_tube_along_points,
    add_twisted_green_wire,
    add_wrinkly_duct_tape_strip,
    add_inner_telescoping_mast,
    _place_string_bulbs,
    _nearest_wavy_pt_and_dir,
    _ensure_all_mats_present,
    render_combo_grid,
)
from weld_pbr_helper import (
    get_or_create_weld_pbr_material,
    add_pbr_weld_seam,
    finalize_pbr_weld_object,
)


# ---------------------------------------------------------------------------
# Authentic AASHTO M180 Corrugated W-Beam Procedural Generator
# ---------------------------------------------------------------------------

def _w_beam_section_pts(face_height, wave_depth, wall_thick=0.0048):
    """
    Return a closed 14-point double-sided cross-section in local (u_depth, v_height)
    representing an authentic AASHTO M180 corrugated W-beam:
      rolled lower flange -> lower convex crest (+wave_depth) -> deep central valley (0.0)
      -> upper convex crest (+wave_depth) -> rolled upper flange.
    """
    h = face_height
    d = wave_depth
    # 7 spine points from bottom (-h/2) to top (+h/2)
    spine = [
        (0.08 * d, -0.50 * h),   # rolled lower flange
        (0.95 * d, -0.36 * h),   # lower crest ramp
        (1.00 * d, -0.22 * h),   # lower crest peak
        (0.00 * d,  0.00 * h),   # deep central valley
        (1.00 * d,  0.22 * h),   # upper crest peak
        (0.95 * d,  0.36 * h),   # upper crest ramp
        (0.08 * d,  0.50 * h),   # rolled upper flange
    ]
    front = [(u + 0.5 * wall_thick, v) for (u, v) in spine]
    back = [(u - 0.5 * wall_thick, v) for (u, v) in reversed(spine)]
    return front + back  # 14 points closed loop


def add_w_beam_profile(bm, span_half, face_height, wave_depth, y_center, z_center,
                       pitch_deg=0.0, v_angle_deg=0.0, n_span=32,
                       mat_steel=0, mat_rust=1, add_end_bolts=True, flip_depth=False):
    """
    Loft a thickened AASHTO M180 corrugated W-beam along X in [-span_half, +span_half].
    - pitch_deg: rotation around +X (negative tilts top edge backward / leading edge down)
    - v_angle_deg: > 0 creates a forward-pointing (+Y) V-chevron peaking at X=0!
    - flip_depth: False -> crests bulge toward +Y (front); True -> crests bulge toward -Y (rear).
    """
    assert wave_depth >= 0.074, f"W-beam wave depth {wave_depth:.4f}m below AASHTO M180 minimum (0.075m)"
    prof = _w_beam_section_pts(face_height, wave_depth)
    n_p = len(prof)
    prad = math.radians(pitch_deg)
    cp, sp = math.cos(prad), math.sin(prad)
    v_tan = math.tan(math.radians(v_angle_deg))
    d_sign = -1.0 if flip_depth else 1.0

    rings = []
    for i in range(n_span + 1):
        u = -1.0 + 2.0 * (i / n_span)
        x = u * span_half
        # V-chevron sweep: forward peak at X=0, sweeps back by |x| * tan(v_angle)
        y_sweep = -abs(x) * v_tan
        ring = []
        for (du, dv) in prof:
            ly = d_sign * (du - 0.5 * wave_depth)
            lz = dv
            ry = ly * cp - lz * sp
            rz = ly * sp + lz * cp
            ring.append(bm.verts.new((x, y_center + y_sweep + ry, z_center + rz)))
        rings.append(ring)

    for i in range(n_span):
        r0, r1 = rings[i], rings[i + 1]
        for k in range(n_p):
            kn = (k + 1) % n_p
            f = bm.faces.new((r0[k], r1[k], r1[kn], r0[kn]))
            f.material_index = mat_steel
    bm.faces.new(list(reversed(rings[0]))).material_index = mat_steel
    bm.faces.new(rings[-1]).material_index = mat_steel

    # Punched oval splice-slot bolts & domed carriage heads at raw ends and center splice
    if add_end_bolts:
        bolt_xs = [-span_half + 0.055, -span_half + 0.115, 0.0, span_half - 0.115, span_half - 0.055]
        for bx in bolt_xs:
            y_sw = -abs(bx) * v_tan
            for bz_off in (-0.28 * face_height, 0.0, 0.28 * face_height):
                ly = d_sign * (0.52 * wave_depth)
                ry = ly * cp - bz_off * sp
                rz = ly * sp + bz_off * cp
                add_cyl(
                    bm, (bx, y_center + y_sw + ry, z_center + rz),
                    0.011, 0.009, 0.014, segments=8, mat_idx=mat_rust,
                    rot_euler=(math.radians(90.0 + pitch_deg), 0.0, 0.0)
                )


def add_hazard_stripes(bm, x_start, x_end, y_base, z_base, height, depth_y,
                       pitch_deg=0.0, v_angle_deg=0.0, n_stripes=18,
                       mat_yellow=2, mat_black=3, flip_dir=1.0):
    """
    Build ONE SINGLE CONTINUOUS, SEAMLESS, FLAT RIBBON MESH (zero gaps, zero beveled domino tiles!)
    partitioned cleanly along X into flush alternating diagonal parallelogram faces
    (rail_hazard_yellow / rail_hazard_black) on the exact same continuous surface plane.
    """
    prad = math.radians(pitch_deg)
    cp, sp = math.cos(prad), math.sin(prad)
    v_tan = math.tan(math.radians(v_angle_deg))
    half_h = 0.5 * height
    # Local ribbon plane: forward offset +0.003 m proud of steel substrate, zero tile thickness edges
    y_proud = flip_dir * (0.5 * depth_y + 0.0025)

    def build_half(xa, xb, n_seg, skew_sign):
        dx = (xb - xa) / n_seg
        skew = skew_sign * min(abs(dx) * 0.45, half_h * 0.85)
        bot_v = []
        top_v = []
        for k in range(n_seg + 1):
            x_b = xa + k * dx
            # Keep outer boundary ends vertical while interior dividers are crisp diagonal chevrons!
            x_t = x_b if (k == 0 or k == n_seg) else max(xa, min(xb, x_b + skew))
            # Bottom edge point on ribbon plane
            yb_sw = -abs(x_b) * v_tan
            ly_b = y_proud
            lz_b = -half_h
            ry_b = ly_b * cp - lz_b * sp
            rz_b = ly_b * sp + lz_b * cp
            bot_v.append(bm.verts.new((x_b, y_base + yb_sw + ry_b, z_base + rz_b)))
            # Top edge point on exact same continuous plane
            yt_sw = -abs(x_t) * v_tan
            ly_t = y_proud
            lz_t = half_h
            ry_t = ly_t * cp - lz_t * sp
            rz_t = ly_t * sp + lz_t * cp
            top_v.append(bm.verts.new((x_t, y_base + yt_sw + ry_t, z_base + rz_t)))
        for k in range(n_seg):
            # Contiguous shared-edge quads -> 100% seamless continuous ribbon!
            f = bm.faces.new((bot_v[k], bot_v[k + 1], top_v[k + 1], top_v[k]))
            f.material_index = mat_yellow if (k % 2 == 0) else mat_black

    if v_angle_deg > 0.1 and x_start < 0.0 < x_end:
        # Split cleanly at V-apex (X=0) so chevron stripes mirror symmetrically along both V-wings!
        n_half = max(4, n_stripes // 2)
        build_half(x_start, 0.0, n_half, -1.0)
        build_half(0.0, x_end, n_half, 1.0)
    else:
        build_half(x_start, x_end, max(4, n_stripes), 1.0)


# ---------------------------------------------------------------------------
# 1. WIDE & CHUNKY NON-PLOW GUARDRAILS (4 GLBs — unit width 1.934 m)
# ---------------------------------------------------------------------------

def build_splitter_5(rail_mats):
    """Front Splitter #5: Scavenged Highway Guardrail Front Splitter (wide 1.934 m, full edge-to-edge hazard stripes)."""
    bm = bmesh.new()
    # Wide overhanging corrugated W-beam tucked low/flat under bumper chin
    add_w_beam_profile(
        bm, span_half=0.967, face_height=0.220, wave_depth=0.083,
        y_center=0.14, z_center=0.048, pitch_deg=-52.0, v_angle_deg=0.0,
        n_span=34, mat_steel=0, mat_rust=1, add_end_bolts=True, flip_depth=False
    )
    # Lower flat steel rub-plate underneath bumper chin
    add_box(bm, (0.0, 0.04, -0.014), (1.76, 0.24, 0.016), mat_idx=1, bevel=0.003, bevel_segs=1)
    # Full 100% edge-to-edge alternating yellow/black hazard stripes (-0.962 to +0.962)
    add_hazard_stripes(bm, -0.962, 0.962, 0.205, 0.025, 0.044, 0.014, pitch_deg=-52.0, n_stripes=18, mat_yellow=2, mat_black=3)
    # Twin chunky rusty steel mounting struts + upper angle-iron braces
    for sx in (-1.0, 1.0):
        add_box(bm, (sx * 0.42, 0.02, 0.028), (0.048, 0.22, 0.028), mat_idx=1, bevel=0.002, bevel_segs=1)
        add_rod(bm, (sx * 0.42, 0.17, 0.075), (sx * 0.38, 0.01, 0.22), 0.012, mat_idx=1, segments=8)
        add_box(bm, (sx * 0.38, 0.01, 0.22), (0.042, 0.036, 0.032), mat_idx=1)
    _ensure_all_mats_present(bm, len(rail_mats), anchor=(0.0, 0.05, 0.02))
    return finalize_mesh_object("cb2079_splitter_5", bm, rail_mats, paint_mat_idx=-1)


def build_spoiler_8(rail_mats):
    """Rear Spoiler #8: Raw Galvanized Highway Guardrail Rear Spoiler (29.5 cm face, 8.3 cm wave, 4-vert steel endplates)."""
    bm = bmesh.new()
    # Authentic raw weathered galvanized AASHTO M180 W-beam barrier (NO weird partial high-vis patches!)
    add_w_beam_profile(
        bm, span_half=0.945, face_height=0.295, wave_depth=0.083,
        y_center=-0.10, z_center=0.29, pitch_deg=-74.0, v_angle_deg=0.0,
        n_span=34, mat_steel=0, mat_rust=1, add_end_bolts=True, flip_depth=True
    )
    # Twin chunky rusted box-steel uprights at X=+-0.41
    for sx in (-1.0, 1.0):
        up = [(-0.085, 0.0), (0.075, 0.0), (0.015, 0.28), (-0.135, 0.28)]
        add_extruded_plate_x(bm, sx * 0.41, 0.032, up, mat_idx=1)
        add_box(bm, (sx * 0.41, -0.01, 0.012), (0.105, 0.22, 0.022), mat_idx=1, bevel=0.002, bevel_segs=1)
    # Strictly 4-vertex flat trapezoid steel endplates (x_center=0.956, t=0.022 -> ep_outer_x=0.967 -> width 1.934 m)
    ep = [(-0.29, 0.17), (0.09, 0.15), (0.06, 0.41), (-0.28, 0.44)]
    add_spoiler_endplates(bm, ep, x_center=0.956, thickness_x=0.022, mat_idx=1, label="cb2079_spoiler_8")
    _ensure_all_mats_present(bm, len(rail_mats), anchor=(0.0, -0.10, 0.28))
    return finalize_mesh_object("cb2079_spoiler_8", bm, rail_mats, paint_mat_idx=-1)


def build_spoiler_9(rail_mats):
    """Rear Spoiler #9: Raw Galvanized Highway Guardrail Wicker Bill (wide 1.934 m, 22.5 cm tall, 8.3 cm wave)."""
    bm = bmesh.new()
    # Authentic raw galvanized AASHTO M180 corrugated W-beam lip (NO weird partial high-vis/orange patches!)
    add_w_beam_profile(
        bm, span_half=0.967, face_height=0.225, wave_depth=0.083,
        y_center=-0.068, z_center=0.115, pitch_deg=-30.0, v_angle_deg=0.0,
        n_span=34, mat_steel=0, mat_rust=1, add_end_bolts=True, flip_depth=True
    )
    # Full-span rusted angle-iron trunk weld bracket along Z=0..0.03
    add_box(bm, (0.0, 0.015, 0.016), (1.82, 0.12, 0.028), mat_idx=1, bevel=0.003, bevel_segs=1)
    # Rear diagonal rusted brace rods
    for sx in (-1.0, 1.0):
        add_rod(bm, (sx * 0.44, 0.06, 0.02), (sx * 0.44, -0.09, 0.165), 0.010, mat_idx=1)
    _ensure_all_mats_present(bm, len(rail_mats), anchor=(0.0, -0.05, 0.08))
    return finalize_mesh_object("cb2079_spoiler_9", bm, rail_mats, paint_mat_idx=-1)


def build_stack_wing_5(rail_mats):
    """Stacked Upper Wing #5: Raw Galvanized Stacked Guardrail Wing on X=0 mono-pylon (29.5 cm face, 4-vert endplates)."""
    bm = bmesh.new()
    # Shared central mono-pylon telescoping inner mast (X=0, Z in [-0.56, +0.24])
    add_inner_telescoping_mast(bm, wing_y=-0.10, gusset_x=0.42, wing_z=0.25)
    # Authentic raw weathered galvanized W-beam barrier at Z_local = +0.26 m (NO partial hazard stripes!)
    add_w_beam_profile(
        bm, span_half=0.945, face_height=0.295, wave_depth=0.083,
        y_center=-0.10, z_center=0.26, pitch_deg=-74.0, v_angle_deg=0.0,
        n_span=34, mat_steel=0, mat_rust=1, add_end_bolts=True, flip_depth=True
    )
    # Strictly 4-vertex flat trapezoid steel endplates (ep_outer_x=0.967 -> width 1.934 m)
    ep = [(-0.29, 0.14), (0.09, 0.12), (0.06, 0.38), (-0.28, 0.41)]
    add_spoiler_endplates(bm, ep, x_center=0.956, thickness_x=0.022, mat_idx=1, label="cb2079_stack_wing_5")
    _ensure_all_mats_present(bm, len(rail_mats), anchor=(0.0, -0.10, 0.25))
    return finalize_mesh_object("cb2079_stack_wing_5", bm, rail_mats, paint_mat_idx=-1)


# ---------------------------------------------------------------------------
# 2. CONCEPT-EXACT MASSIVE FRONT PLOWS + DEDICATED STYLING (5 GLBs — 1.920 m)
# ---------------------------------------------------------------------------

def _add_v_swept_airfoil(bm, span_half, chord, thickness, camber, aoa_deg, z_center, y_apex,
                         v_angle_deg=16.0, mat_idx=0, n_span=28, n_prof=14):
    """Build a V-swept cambered open-air carbon airfoil whose leading edge matches splitter_7's 16-deg V-chevron."""
    prof = []
    for k in range(n_prof):
        ang = 2.0 * math.pi * k / n_prof
        t = 0.5 * (1.0 + math.cos(ang))
        yl = (t - 0.5) * chord
        thick = thickness * math.sin(ang) * (0.65 + 0.35 * t)
        camb = -camber * (4.0 * t * (1.0 - t))
        zl = camb + 0.5 * thick
        prof.append((yl, zl))
    aoa_rad = math.radians(aoa_deg)
    ca, sa = math.cos(aoa_rad), math.sin(aoa_rad)
    rot_prof = [(y * ca - z * sa, y * sa + z * ca) for (y, z) in prof]
    v_tan = math.tan(math.radians(v_angle_deg))
    rings = []
    for i in range(n_span + 1):
        u = -1.0 + 2.0 * (i / n_span)
        x = u * span_half
        yc = y_apex - abs(x) * v_tan
        ring = [bm.verts.new((x, yc + py, z_center + pz)) for (py, pz) in rot_prof]
        rings.append(ring)
    for i in range(n_span):
        r0, r1 = rings[i], rings[i + 1]
        for k in range(n_prof):
            kn = (k + 1) % n_prof
            f = bm.faces.new((r0[k], r1[k], r1[kn], r0[kn]))
            f.material_index = mat_idx
    bm.faces.new(list(reversed(rings[0]))).material_index = mat_idx
    bm.faces.new(rings[-1]).material_index = mat_idx


def build_splitter_6(plow_mats):
    """
    Front Splitter #6: Pikes Peak / WTAC Open-Air Multi-Element Carbon Front Wing + Massive Splitter,
    harmonized to splitter_7's 16-deg V-chevron leading edge (Z=0.135 & Z=0.285), 3 pylon stations
    (X=0, +-0.56), and X=+-0.940 inner endplates so weld_plow and xmas_plow hug BOTH plows <= 6 mm!
    """
    bm = bmesh.new()
    v_ang = 16.0
    v_tan = math.tan(math.radians(v_ang))

    # 1. Massive protruding horizontal flat carbon floor splitter blade following 16-deg V-nose
    floor_pts = [
        (-0.938, -0.18), (0.938, -0.18),
        (0.938, 0.42 - 0.938 * v_tan), (0.0, 0.44), (-0.938, 0.42 - 0.938 * v_tan),
    ]
    add_extruded_plate_z(bm, -0.012, 0.024, floor_pts, mat_idx=0)
    # 4 clean under-splitter ventral vortex strakes
    for sx in (-0.64, -0.24, 0.24, 0.64):
        yf_s = 0.36 - abs(sx) * v_tan
        strake = [(-0.16, -0.056), (yf_s, -0.044), (yf_s, -0.012), (-0.16, -0.012)]
        add_extruded_plate_x(bm, sx, 0.014, strake, mat_idx=0)

    # 2. Lower & Upper cambered OPEN-AIR V-swept carbon wings matching splitter_7 front crests (Z=0.135 / 0.285)
    _add_v_swept_airfoil(
        bm, span_half=0.938, chord=0.22, thickness=0.036, camber=0.018,
        aoa_deg=-10.0, z_center=0.132, y_apex=0.312, v_angle_deg=v_ang, mat_idx=0
    )
    _add_v_swept_airfoil(
        bm, span_half=0.938, chord=0.18, thickness=0.028, camber=0.014,
        aoa_deg=-16.0, z_center=0.278, y_apex=0.330, v_angle_deg=v_ang, mat_idx=0
    )

    # 3. 3 harmonized vertical carbon aero pylons at X = 0.0, +-0.56 tying floor -> lower wing -> upper flap
    for sx, pt_x in ((0.0, 0.044), (-0.56, 0.032), (0.56, 0.032)):
        yf = 0.392 - abs(sx) * v_tan
        pylon = [(yf - 0.30, 0.00), (yf, 0.00), (yf - 0.008, 0.34), (yf - 0.26, 0.34)]
        add_extruded_plate_x(bm, sx, pt_x, pylon, mat_idx=0)
    # Full-span V-chevron front lower crease stiffening rail at Z=0.068 matching weld_plow lower seam!
    crease_pts = [
        (-0.936, 0.340 - 0.936 * v_tan), (0.0, 0.340), (0.936, 0.340 - 0.936 * v_tan),
        (0.936, 0.382 - 0.936 * v_tan), (0.0, 0.382), (-0.936, 0.382 - 0.936 * v_tan),
    ]
    add_extruded_plate_z(bm, 0.056, 0.026, crease_pts, mat_idx=0)

    # 4. Twin crisp polished stainless tie-rod turnbuckles
    for sx in (-1.0, 1.0):
        add_rod(bm, (sx * 0.42, 0.30, 0.006), (sx * 0.38, 0.02, 0.32), 0.009, mat_idx=1, segments=10)
        add_box(bm, (sx * 0.42, 0.30, 0.012), (0.030, 0.034, 0.020), mat_idx=1, bevel=0.002, bevel_segs=1)
        add_box(bm, (sx * 0.38, 0.02, 0.32), (0.030, 0.028, 0.024), mat_idx=1, bevel=0.002, bevel_segs=1)

    # 5. Tall clean strictly 4-vertex flat trapezoid carbon endplates (ep_outer_x=0.960 -> 1.920 m)
    ep = [(-0.18, -0.024), (0.20, -0.024), (0.14, 0.37), (-0.14, 0.35)]
    add_spoiler_endplates(bm, ep, x_center=0.950, thickness_x=0.020, mat_idx=0, label="cb2079_splitter_6")
    return finalize_mesh_object("cb2079_splitter_6", bm, plow_mats, paint_mat_idx=-1)


def build_splitter_7(rail_mats):
    """Front Splitter #7: Scavenged Guardrail Front Plow (double-stacked 16 deg V-chevron, 3 clean supports, full-width hazard lip)."""
    bm = bmesh.new()
    v_ang = 16.0
    v_tan = math.tan(math.radians(v_ang))

    # Double-stacked V-angled highway W-beam tiers (lower Z=0.135, upper Z=0.285, 7.5 cm wave depth)
    add_w_beam_profile(
        bm, span_half=0.936, face_height=0.160, wave_depth=0.075,
        y_center=0.35, z_center=0.135, pitch_deg=4.0, v_angle_deg=v_ang,
        n_span=32, mat_steel=0, mat_rust=1, add_end_bolts=True, flip_depth=False
    )
    add_w_beam_profile(
        bm, span_half=0.936, face_height=0.160, wave_depth=0.075,
        y_center=0.34, z_center=0.285, pitch_deg=-4.0, v_angle_deg=v_ang,
        n_span=32, mat_steel=0, mat_rust=1, add_end_bolts=True, flip_depth=False
    )

    # Heavy welded lower steel scraper lip following the 16-deg V-chevron (Z in [-0.025, +0.055])
    lip_pts = [
        (-0.936, -0.14), (0.936, -0.14),
        (0.936, 0.38 - 0.936 * v_tan), (0.0, 0.39), (-0.936, 0.38 - 0.936 * v_tan),
    ]
    add_extruded_plate_z(bm, -0.012, 0.026, lip_pts, mat_idx=1)
    # Full 100% edge-to-edge alternating yellow/black hazard stripes across ENTIRE lower scraper lip (-0.932 to +0.932)
    add_hazard_stripes(bm, -0.932, 0.932, 0.376, 0.030, 0.054, 0.018, pitch_deg=10.0, v_angle_deg=v_ang, n_stripes=18, mat_yellow=2, mat_black=3)

    # ONLY 3 clean vertical supports: center V-apex (X=0.0) + 2 outer supports (X=+-0.56 m) (inner +-0.18 removed!)
    add_box(bm, (0.0, 0.365, 0.19), (0.052, 0.068, 0.38), mat_idx=1, bevel=0.003, bevel_segs=1)
    for sx in (-0.56, 0.56):
        ys = 0.355 - abs(sx) * v_tan
        add_box(bm, (sx, ys + 0.012, 0.205), (0.038, 0.055, 0.365), mat_idx=1, bevel=0.002, bevel_segs=1)
    for sx in (-1.0, 1.0):
        add_rod(bm, (sx * 0.42, 0.20, 0.28), (sx * 0.40, -0.14, 0.16), 0.016, mat_idx=1, segments=8)
        add_rod(bm, (sx * 0.42, 0.22, 0.04), (sx * 0.40, -0.14, 0.02), 0.016, mat_idx=1, segments=8)

    # Tall strictly 4-vertex flat trapezoid weathered steel slab endplates (ep_outer_x=0.960 -> 1.920 m)
    ep = [(-0.14, -0.025), (0.20, -0.025), (0.14, 0.38), (-0.12, 0.35)]
    add_spoiler_endplates(bm, ep, x_center=0.950, thickness_x=0.020, mat_idx=1, label="cb2079_splitter_7")
    _ensure_all_mats_present(bm, len(rail_mats), anchor=(0.0, 0.20, 0.15))
    return finalize_mesh_object("cb2079_splitter_7", bm, rail_mats, paint_mat_idx=-1)


def _sample_w_beam_front_seam(x_pos, y_center, z_center, pitch_deg, v_angle_deg,
                              face_height=0.160, wave_depth=0.075, wall_thick=0.0048,
                              side_normal_x=1.0):
    """
    Sample the EXACT corrugated W-beam front surface profile at X = x_pos (matching add_w_beam_profile
    to 0.0 mm) for conformal 90-deg L-bend welds against vertical steel supports / endplates!
    Returns (pts, n_wbeam_list, n_wall_list).
    """
    prof = _w_beam_section_pts(face_height, wave_depth, wall_thick)[:7]  # 7 front spine points bottom->top
    prad = math.radians(pitch_deg)
    cp, sp = math.cos(prad), math.sin(prad)
    v_rad = math.radians(v_angle_deg)
    v_tan = math.tan(v_rad)
    y_sweep = -abs(x_pos) * v_tan
    v_sign = 1.0 if x_pos >= 0.0 else -1.0

    # Subdivide the 7 spine segments smoothly so the weld hugs every W-beam wave crest & valley
    raw_yz = []
    for (du, dv) in prof:
        ly = du - 0.5 * wave_depth
        lz = dv
        ry = ly * cp - lz * sp
        rz = ly * sp + lz * cp
        raw_yz.append((y_center + y_sweep + ry, z_center + rz))

    pts = []
    n_wb = []
    n_wall = []
    t_horiz = Vector((1.0, -v_sign * v_tan, 0.0)).normalized()
    wall_v = Vector((side_normal_x, 0.0, 0.0))
    for i in range(len(raw_yz)):
        p_cur = raw_yz[i]
        p_prev = raw_yz[max(0, i - 1)]
        p_next = raw_yz[min(len(raw_yz) - 1, i + 1)]
        t_vert = Vector((0.0, p_next[0] - p_prev[0], p_next[1] - p_prev[1])).normalized()
        # Outward W-beam front normal = t_vert x t_horiz (oriented toward +Y)
        nw = t_vert.cross(t_horiz)
        if nw.y < 0.0:
            nw = -nw
        nw.normalize()
        pts.append((x_pos, p_cur[0], p_cur[1]))
        n_wb.append(nw)
        n_wall.append(wall_v.copy())
    return pts, n_wb, n_wall


def build_weld_plow(weld_mat):
    """Dedicated Tall V-Plow Conformal 90-deg L-Bend PBR Bad-Welds hugging exact corrugated W-beam waves (Z >= 0.056)."""
    bm = bmesh.new()
    rng = random.Random(207977)
    v_ang = 16.0
    v_tan = math.tan(math.radians(v_ang))

    # Both double-stacked W-beam tiers matching build_splitter_7 exactly
    tiers = (
        (0.35, 0.135, 4.0, 0.12),   # lower W-beam tier
        (0.34, 0.285, -4.0, 0.54),  # upper W-beam tier
    )

    # 1. Center V-apex support (X = +-0.026) — 2x-bold welds snake in & out of every W-beam wave crest & valley!
    for side_s in (-1.0, 1.0):
        x_edge = side_s * 0.026
        for (yc, zc, pdeg, uo) in tiers:
            pts, n_wb, n_wall = _sample_w_beam_front_seam(x_edge, yc, zc, pdeg, v_ang, side_normal_x=side_s)
            add_pbr_weld_seam(
                bm, pts, width=0.106, bead_height=0.023,
                n1_list=n_wb, n2_list=n_wall,
                u_offset=uo + (0.20 if side_s > 0 else 0.0), u_tile_len=0.35,
                flange_ratio=0.68, z_min_clamp=0.058, z_max_clamp=0.360, rng=rng
            )

    # 2. 2 outer vertical supports (X = +-0.56, half-width 0.019 -> sides at sx +- 0.019)
    for sx in (-0.56, 0.56):
        for side_s in (-1.0, 1.0):
            x_edge = sx + side_s * 0.019
            for (yc, zc, pdeg, uo) in tiers:
                pts, n_wb, n_wall = _sample_w_beam_front_seam(x_edge, yc, zc, pdeg, v_ang, side_normal_x=side_s)
                add_pbr_weld_seam(
                    bm, pts, width=0.098, bead_height=0.021,
                    n1_list=n_wb, n2_list=n_wall,
                    u_offset=uo + (0.35 if sx > 0 else 0.72) + (0.18 if side_s > 0 else 0.0),
                    u_tile_len=0.34, flange_ratio=0.68, z_min_clamp=0.058, z_max_clamp=0.360, rng=rng
                )

    # 3. Tall inner endplate-to-W-beam conformal L-bend welds at X = +-0.938
    for sx in (-1.0, 1.0):
        x_edge = sx * 0.938
        for (yc, zc, pdeg, uo) in tiers:
            pts, n_wb, n_wall = _sample_w_beam_front_seam(x_edge, yc, zc, pdeg, v_ang, side_normal_x=-sx)
            add_pbr_weld_seam(
                bm, pts, width=0.108, bead_height=0.022,
                n1_list=n_wb, n2_list=n_wall,
                u_offset=uo + (0.60 if sx > 0 else 0.18), u_tile_len=0.36,
                flange_ratio=0.55, z_min_clamp=0.058, z_max_clamp=0.355, rng=rng
            )

    # 4. Bold 16-deg V-chevron recessed crease weld cleanly ABOVE the yellow/black hazard lip (Z >= 0.058!)
    lip_w = []
    lip_n1 = []
    lip_n2 = []
    for i in range(25):
        u = -1.0 + 2.0 * (i / 24.0)
        x = u * 0.92
        y = 0.376 - abs(x) * v_tan
        vsgn = 1.0 if x >= 0.0 else -1.0
        lip_w.append((x, y, 0.076))
        lip_n1.append(Vector((vsgn * 0.27, 0.95, 0.15)).normalized())
        lip_n2.append(Vector((0.0, 0.20, 0.98)).normalized())
    add_pbr_weld_seam(
        bm, lip_w, width=0.068, bead_height=0.020,
        n1_list=lip_n1, n2_list=lip_n2,
        u_offset=0.28, u_tile_len=0.35, flange_ratio=0.62, z_min_clamp=0.058, rng=rng
    )

    # Hard assertion: ZERO weld/halo geometry overlaps the yellow/black hazard face (Z < 0.055)!
    for v in bm.verts:
        assert v.co.z >= 0.055, f"cb2079_weld_plow vertex Z={v.co.z:.4f} overlaps lower hazard strip (< 0.055)!"
    return finalize_pbr_weld_object("cb2079_weld_plow", bm, weld_mat)


def build_xmas_plow(mats_a, mats_b, ref_obj=None):
    """
    Dedicated Full-Face V-Plow Xmas Lights:
    2 sloppy wavy strands strictly on the convex W-beam crests (Z ~ 0.132 & Z ~ 0.278),
    bulbs attached directly to p_wavy, pinned with 6 conformal flush duct-tape strips
    seated directly onto the W-beam/vertical-support BVH at X=-0.56, 0.0, +0.56 (Z in [0.07, 0.34])!
    """
    bm_a = bmesh.new()
    bm_b = bmesh.new()
    rng = random.Random(207978)
    v_tan = math.tan(math.radians(16.0))
    ref_bvh = build_bvh_from_objects([ref_obj]) if ref_obj is not None else None

    strand_wavy_paths = []
    # 2 sloppy wavy strands hugging BOTH splitter_6's carbon wing noses AND splitter_7's double W-beam crests
    for s_idx, (z_base, amp_z) in enumerate(((0.132, 0.008), (0.278, 0.008))):
        pts = []
        norms = []
        n_p = 44
        for i in range(n_p):
            u = -1.0 + 2.0 * (i / (n_p - 1))
            x = u * 0.90
            z = max(0.095, min(0.320, z_base + amp_z * math.sin(u * math.pi * 4.0 + s_idx * 1.5)))
            y = 0.388 - abs(x) * v_tan
            pts.append(Vector((x, y, z)))
            norms.append((0.28 * (1.0 if x >= 0 else -1.0), 0.94, 0.12))
        wavy_pts, wavy_norms = add_twisted_green_wire(
            bm_a, pts, rng, strand_r=0.0022, twist_r=0.0025, pitch=0.028, mat_idx=0,
            messiness=0.52, normals=norms, target_bvh=ref_bvh, min_clear=0.0055, max_clear=0.015
        )
        _place_string_bulbs(bm_a, bm_b, wavy_pts, wavy_norms, rng, bulb_spacing=0.095)
        strand_wavy_paths.append(wavy_pts)

    # 6 conformal flush duct-tape strips projected onto W-beam/vertical supports (X=-0.56, 0.0, +0.56) over actual wavy wire!
    tape_xs = (-0.56, 0.0, 0.56)
    for s_idx, w_pts in enumerate(strand_wavy_paths):
        for tx in tape_xs:
            wp, wdir = _nearest_wavy_pt_and_dir(w_pts, lambda p: abs(p.x - tx))
            tc = Vector((wp.x, wp.y, max(0.115, min(0.292, wp.z))))
            nx = 0.27 * (1.0 if tx > 0.01 else (-1.0 if tx < -0.01 else 0.0))
            add_wrinkly_duct_tape_strip(
                bm_a, tc,
                tangent_vec=(rng.uniform(-0.14, 0.14), 0.0, 1.0),
                normal_vec=(nx, 0.96, 0.0),
                length=0.068, width=0.036, mat_idx=1, rng=rng, curl=0.0005,
                target_bvh=ref_bvh, wire_pt=wp, wire_dir=wdir, wire_radius=0.0048,
                skin_clearance=0.0013
            )
    # Hard assertion: every tape face vertex stays cleanly within Z in [0.07, 0.34]!
    for f in bm_a.faces:
        if f.material_index == 1:
            for v in f.verts:
                assert 0.07 <= v.co.z <= 0.34, f"cb2079_xmas_plow_a duct-tape vertex Z={v.co.z:.4f} outside [0.07, 0.34]!"

    _ensure_all_mats_present(bm_a, len(mats_a), anchor=(0.0, 0.368, 0.18))
    _ensure_all_mats_present(bm_b, len(mats_b), anchor=(0.0, 0.368, 0.18))
    return (
        finalize_mesh_object("cb2079_xmas_plow_a", bm_a, mats_a, paint_mat_idx=-1),
        finalize_mesh_object("cb2079_xmas_plow_b", bm_b, mats_b, paint_mat_idx=-1),
    )


# ---------------------------------------------------------------------------
# 3. DEDICATED TIER-1o GUARDRAIL OVERLAYS (6 GLBs: Front Splitter #5 + Rear #8/#9/Stack #5)
# ---------------------------------------------------------------------------

def build_weld_rail_front(weld_mat):
    """TIER-1o Dedicated Front Guardrail (#5) conformal PBR stick-welds on pitched -52 deg W-beam & struts."""
    bm = bmesh.new()
    rng = random.Random(207981)
    # 1. Conformal W-beam-to-strut welds at X = +-0.42 +- 0.024 on splitter_5 (y=0.14, z=0.048, pitch=-52 deg)
    for sx in (-1.0, 1.0):
        for side_s in (-1.0, 1.0):
            x_edge = sx * 0.42 + side_s * 0.024
            pts, n_wb, n_wall = _sample_w_beam_front_seam(
                x_edge, y_center=0.14, z_center=0.048, pitch_deg=-52.0, v_angle_deg=0.0,
                face_height=0.220, wave_depth=0.083, side_normal_x=side_s
            )
            add_pbr_weld_seam(
                bm, pts, width=0.095, bead_height=0.020,
                n1_list=n_wb, n2_list=n_wall,
                u_offset=(0.15 if sx > 0 else 0.58) + (0.22 if side_s > 0 else 0.0),
                u_tile_len=0.34, flange_ratio=0.60, rng=rng
            )
    # 2. Full-span underside chin flange weld along Z = 0.002, Y = 0.055 (above rub-plate, below W-beam valley)
    flange_pts = [(-0.84 + 1.68 * (i / 28.0), 0.055, 0.002) for i in range(29)]
    add_pbr_weld_seam(
        bm, flange_pts, width=0.105, bead_height=0.020,
        n1_list=(0.0, 0.0, 1.0), n2_list=(0.0, 1.0, 0.0),
        u_offset=0.35, u_tile_len=0.36, flange_ratio=0.55, rng=rng
    )
    return finalize_pbr_weld_object("cb2079_weld_rail_f", bm, weld_mat)


def build_xmas_rail_front(mats_a, mats_b, ref_obj=None):
    """TIER-1o Dedicated Front Guardrail (#5) Xmas Lights hugging the pitched -52 deg W-beam convex crests."""
    bm_a = bmesh.new()
    bm_b = bmesh.new()
    rng = random.Random(207982)
    prad = math.radians(-52.0)
    cp, sp = math.cos(prad), math.sin(prad)
    ref_bvh = build_bvh_from_objects([ref_obj]) if ref_obj is not None else None

    # 2 wavy strands along lower & upper convex crests of splitter_5 (y=0.14, z=0.048, wave_depth=0.083)
    strand_wavy_paths = []
    for s_idx, v_off in enumerate((-0.050, +0.050)):
        pts = []
        norms = []
        n_p = 46
        for i in range(n_p):
            u = -1.0 + 2.0 * (i / (n_p - 1))
            x = u * 0.93
            dv = v_off + 0.010 * math.sin(u * math.pi * 5.0 + s_idx * 1.4)
            ly = 0.046  # 4.5 mm proud of W-beam crest (+0.0415)
            ry = ly * cp - dv * sp
            rz = ly * sp + dv * cp
            pts.append(Vector((x, 0.14 + ry, 0.048 + rz)))
            # Outward crest normal rotated by -52 deg around X
            norms.append((0.0, cp, sp))
        wavy_pts, wavy_norms = add_twisted_green_wire(
            bm_a, pts, rng, strand_r=0.0022, twist_r=0.0025, pitch=0.030, mat_idx=0,
            messiness=0.52, normals=norms, target_bvh=ref_bvh, min_clear=0.0055, max_clear=0.015
        )
        _place_string_bulbs(bm_a, bm_b, wavy_pts, wavy_norms, rng, bulb_spacing=0.095)
        strand_wavy_paths.append(wavy_pts)

    for tx in (-0.72, -0.42, 0.0, 0.42, 0.72):
        wp, wdir = _nearest_wavy_pt_and_dir(strand_wavy_paths[1], lambda p: abs(p.x - tx))
        add_wrinkly_duct_tape_strip(
            bm_a, wp,
            tangent_vec=(rng.uniform(-0.14, 0.14), -sp, cp),
            normal_vec=(0.0, cp, sp),
            length=0.072, width=0.038, mat_idx=1, rng=rng, curl=0.0005,
            target_bvh=ref_bvh, wire_pt=wp, wire_dir=wdir, wire_radius=0.0048,
            skin_clearance=0.0013
        )

    _ensure_all_mats_present(bm_a, len(mats_a), anchor=(0.0, 0.14, 0.08))
    _ensure_all_mats_present(bm_b, len(mats_b), anchor=(0.0, 0.14, 0.08))
    return (
        finalize_mesh_object("cb2079_xmas_rail_f_a", bm_a, mats_a, paint_mat_idx=-1),
        finalize_mesh_object("cb2079_xmas_rail_f_b", bm_b, mats_b, paint_mat_idx=-1),
    )


def build_weld_rail_rear(weld_mat):
    """
    TIER-1o Shared Rear Guardrail conformal PBR stick-welds authored in UN-PITCHED W-beam local space
    (centered at Y=0, Z=0, pitch=0 deg, flip_depth=True). Runtime SetLocalTransform positions & pitches
    it cleanly onto spoiler_8 (-74 deg), spoiler_9 (-30 deg), and stack_wing_5 (-74 deg + hMeters)!
    """
    bm = bmesh.new()
    rng = random.Random(207983)
    prof = _w_beam_section_pts(face_height=0.215, wave_depth=0.083)[:7]

    def sample_rear_wbeam(x_pos, wall_nx):
        pts, n_wb, n_wall = [], [], []
        for idx, (du, dv) in enumerate(prof):
            ly = -(du - 0.5 * 0.083)  # flip_depth=True -> crests bulge toward -Y
            pts.append((x_pos, ly, dv))
            n_wb.append(Vector((0.0, -1.0, 0.0)))
            n_wall.append(Vector((wall_nx, 0.0, 0.0)))
        return pts, n_wb, n_wall

    # 1. Twin upright/rod junction welds at X = +-0.425 (solid on spoiler_8 +-0.41, spoiler_9 +-0.44, stack_wing_5 +-0.42!)
    for sx in (-1.0, 1.0):
        pts, n1, n2 = sample_rear_wbeam(sx * 0.425, -sx)
        add_pbr_weld_seam(
            bm, pts, width=0.095, bead_height=0.020,
            n1_list=n1, n2_list=n2,
            u_offset=(0.18 if sx > 0 else 0.62), u_tile_len=0.34, flange_ratio=0.58, rng=rng
        )
        # 2. Outer endplate/end-cap conformal welds at X = +-0.942
        pts_e, n1_e, n2_e = sample_rear_wbeam(sx * 0.942, -sx)
        add_pbr_weld_seam(
            bm, pts_e, width=0.100, bead_height=0.020,
            n1_list=n1_e, n2_list=n2_e,
            u_offset=(0.42 if sx > 0 else 0.85), u_tile_len=0.35, flange_ratio=0.52, rng=rng
        )

    # 3. Center horizontal valley weld seam along Y = +0.039 (back valley) / -0.044 (front valley)
    val_pts = [(-0.88 + 1.76 * (i / 28.0), -0.002, 0.0) for i in range(29)]
    add_pbr_weld_seam(
        bm, val_pts, width=0.082, bead_height=0.018,
        n1_list=(0.0, -1.0, 0.0), n2_list=(0.0, -1.0, 0.0),
        u_offset=0.25, u_tile_len=0.36, flange_ratio=0.55, rng=rng
    )
    return finalize_pbr_weld_object("cb2079_weld_rail_r", bm, weld_mat)


def build_xmas_rail_rear(mats_a, mats_b, ref_sl8=None):
    """
    TIER-1o Shared Rear Guardrail Xmas Lights authored in UN-PITCHED W-beam local space
    (centered at Y=0, Z=0, pitch=0 deg, flip_depth=True). Runtime SetLocalTransform positions & pitches
    it cleanly onto spoiler_8 (-74 deg), spoiler_9 (-30 deg), and stack_wing_5 (-74 deg + hMeters)!
    """
    bm_a = bmesh.new()
    bm_b = bmesh.new()
    rng = random.Random(207984)

    # Build exact un-pitched BVH from spoiler_8 (inverse of pos=(0,-0.10,0.290), pitch=-74 deg)
    if ref_sl8 is not None:
        q_inv = Euler((math.radians(74.0), 0.0, 0.0), "XYZ").to_matrix()
        shift_v = Vector((0.0, -0.10, 0.290))
        me_sl8 = ref_sl8.data
        me_sl8.calc_loop_triangles()
        vs_u = [q_inv @ (v.co - shift_v) for v in me_sl8.vertices]
        ts_u = [tuple(lt.vertices) for lt in me_sl8.loop_triangles]
        from mathutils.bvhtree import BVHTree as _BVHTree
        ref_bvh = _BVHTree.FromPolygons(vs_u, ts_u, all_triangles=True)
    else:
        bm_ref = bmesh.new()
        add_w_beam_profile(
            bm_ref, span_half=0.945, face_height=0.295, wave_depth=0.083,
            y_center=0.0, z_center=0.0, pitch_deg=0.0, v_angle_deg=0.0,
            n_span=34, mat_steel=0, mat_rust=0, add_end_bolts=False, flip_depth=True
        )
        me_ref = bpy.data.meshes.new("tmp_rear_wbeam_ref")
        bm_ref.to_mesh(me_ref)
        bm_ref.free()
        obj_ref = bpy.data.objects.new("tmp_rear_wbeam_ref_obj", me_ref)
        bpy.context.scene.collection.objects.link(obj_ref)
        bpy.context.view_layer.update()
        ref_bvh = build_bvh_from_objects([obj_ref])
        bpy.data.objects.remove(obj_ref, do_unlink=True)
        bpy.data.meshes.remove(me_ref)

    strand_wavy_paths = []
    # 2 sloppy wavy strands hugging lower & upper convex crests of the rear W-beam (-Y face, y=-0.048)
    for s_idx, z_crest in enumerate((-0.068, +0.068)):
        pts = []
        norms = []
        n_p = 46
        for i in range(n_p):
            u = -1.0 + 2.0 * (i / (n_p - 1))
            x = u * 0.925
            z = z_crest + 0.009 * math.sin(u * math.pi * 5.0 + s_idx * 1.6)
            y = -0.048  # ~5.5 mm proud of -0.0415 rear crest
            pts.append(Vector((x, y, z)))
            norms.append((0.0, -0.96, 0.25 if s_idx == 1 else -0.25))
        wavy_pts, wavy_norms = add_twisted_green_wire(
            bm_a, pts, rng, strand_r=0.0022, twist_r=0.0025, pitch=0.030, mat_idx=0,
            messiness=0.52, normals=norms, target_bvh=ref_bvh, min_clear=0.0055, max_clear=0.015
        )
        _place_string_bulbs(bm_a, bm_b, wavy_pts, wavy_norms, rng, bulb_spacing=0.095)
        strand_wavy_paths.append(wavy_pts)

    # Place tape strips clear of spoiler_8's +-0.41 steel uprights so strips sit 100% flush on galvanized W-beam face
    for tx in (-0.74, -0.26, 0.0, 0.26, 0.74):
        for s_i in (0, 1):
            if abs(tx) > 0.5 and s_i == 0:
                continue
            wp, wdir = _nearest_wavy_pt_and_dir(strand_wavy_paths[s_i], lambda p: abs(p.x - tx))
            add_wrinkly_duct_tape_strip(
                bm_a, wp,
                tangent_vec=(rng.uniform(-0.14, 0.14), 0.0, 1.0),
                normal_vec=(0.0, -1.0, 0.0),
                length=0.068, width=0.036, mat_idx=1, rng=rng, curl=0.0005,
                target_bvh=ref_bvh, wire_pt=wp, wire_dir=wdir, wire_radius=0.0048,
                skin_clearance=0.0014
            )

    _ensure_all_mats_present(bm_a, len(mats_a), anchor=(0.0, -0.046, 0.0))
    _ensure_all_mats_present(bm_b, len(mats_b), anchor=(0.0, -0.046, 0.0))
    return (
        finalize_mesh_object("cb2079_xmas_rail_r_a", bm_a, mats_a, paint_mat_idx=-1),
        finalize_mesh_object("cb2079_xmas_rail_r_b", bm_b, mats_b, paint_mat_idx=-1),
    )


def main():
    _, _, _, _, glb_dir, _, samples_dir = get_paths()
    clear_scene()

    # Materials
    mat_galv = make_pbr_mat("rail_galvanized_steel", (0.44, 0.46, 0.47), metallic=0.76, roughness=0.50)
    mat_rust = make_pbr_mat("rail_rust_steel", (0.19, 0.14, 0.11), metallic=0.62, roughness=0.68)
    mat_hyel = make_pbr_mat("rail_hazard_yellow", (0.86, 0.62, 0.04), metallic=0.06, roughness=0.46)
    mat_hblk = make_pbr_mat("rail_hazard_black", (0.032, 0.034, 0.038), metallic=0.08, roughness=0.58)
    mat_refl = make_pbr_mat("rail_reflector_orange", (0.92, 0.34, 0.02), metallic=0.14, roughness=0.28,
                            emission=(1.0, 0.43, 0.05), emission_strength=0.6)
    rail_mats = [mat_galv, mat_rust, mat_hyel, mat_hblk, mat_refl]

    mat_pcarb = make_pbr_mat("plow_carbon", (0.032, 0.034, 0.040), metallic=0.15, roughness=0.38)
    mat_pstan = make_pbr_mat("plow_stainless", (0.74, 0.77, 0.80), metallic=0.95, roughness=0.16)
    plow_mats = [mat_pcarb, mat_pstan]

    mat_weld_pbr = get_or_create_weld_pbr_material()

    mat_wire_green = make_pbr_mat("xmas_wire_green", (0.03, 0.14, 0.04), metallic=0.05, roughness=0.62)
    mat_duct_tape = make_pbr_mat("xmas_duct_tape", (0.48, 0.50, 0.52), metallic=0.22, roughness=0.52)
    mat_bulb_dead = make_pbr_mat("xmas_bulb_dead", (0.06, 0.06, 0.07), metallic=0.05, roughness=0.15)
    mat_bulb_red = make_pbr_mat("xmas_bulb_red", (1.0, 0.08, 0.06), metallic=0.0, roughness=0.12,
                                emission=(1.0, 0.08, 0.05), emission_strength=5.0)
    mat_bulb_green = make_pbr_mat("xmas_bulb_green", (0.08, 1.0, 0.16), metallic=0.0, roughness=0.12,
                                  emission=(0.08, 1.0, 0.15), emission_strength=4.8)
    mat_bulb_blue = make_pbr_mat("xmas_bulb_blue", (0.10, 0.35, 1.0), metallic=0.0, roughness=0.12,
                                 emission=(0.10, 0.35, 1.0), emission_strength=5.2)
    mat_bulb_yellow = make_pbr_mat("xmas_bulb_yellow", (1.0, 0.80, 0.12), metallic=0.0, roughness=0.12,
                                   emission=(1.0, 0.78, 0.10), emission_strength=5.0)
    mat_bulb_overdrive = make_pbr_mat("xmas_bulb_overdrive", (1.0, 0.98, 0.90), metallic=0.0, roughness=0.06,
                                      emission=(1.0, 0.96, 0.86), emission_strength=16.0)
    xmas_mats_a = [mat_wire_green, mat_duct_tape, mat_bulb_dead, mat_bulb_red, mat_bulb_green, mat_bulb_blue, mat_bulb_yellow]
    xmas_mats_b = [mat_bulb_red, mat_bulb_green, mat_bulb_blue, mat_bulb_yellow, mat_bulb_overdrive]

    sp5 = build_splitter_5(rail_mats)
    sp6 = build_splitter_6(plow_mats)
    sp7 = build_splitter_7(rail_mats)
    sl8 = build_spoiler_8(rail_mats)
    sl9 = build_spoiler_9(rail_mats)
    sw5 = build_stack_wing_5(rail_mats)
    w_plow = build_weld_plow(mat_weld_pbr)
    x_plow_a, x_plow_b = build_xmas_plow(xmas_mats_a, xmas_mats_b, ref_obj=sp7)
    w_rail_f = build_weld_rail_front(mat_weld_pbr)
    x_rail_f_a, x_rail_f_b = build_xmas_rail_front(xmas_mats_a, xmas_mats_b, ref_obj=sp5)
    w_rail_r = build_weld_rail_rear(mat_weld_pbr)
    x_rail_r_a, x_rail_r_b = build_xmas_rail_rear(xmas_mats_a, xmas_mats_b, ref_sl8=sl8)

    # Programmatic width & telescoping assertions
    for obj, expected_w in ((sp5, 1.934), (sl8, 1.934), (sl9, 1.934), (sw5, 1.934), (sp6, 1.920), (sp7, 1.920)):
        xs = [v.co.x for v in obj.data.vertices]
        w = max(xs) - min(xs)
        assert abs(w - expected_w) <= 0.015, f"{obj.name}: width={w:.3f}m != expected {expected_w:.3f}m"
    sw5_zs = [v.co.z for v in sw5.data.vertices]
    assert min(sw5_zs) <= -0.55, f"cb2079_stack_wing_5 mast Z_min={min(sw5_zs):.3f} > -0.55"
    print("[ASSERT PASS] Guardrail (1.934m) & Front Plow (1.920m) dimensions + 4-vert endplates + mono-pylon mast + TIER-1o overlays verified.")

    exports = [
        sp5, sp6, sp7, sl8, sl9, sw5, w_plow, x_plow_a, x_plow_b,
        w_rail_f, x_rail_f_a, x_rail_f_b, w_rail_r, x_rail_r_a, x_rail_r_b,
    ]
    assert len(exports) == 15
    for obj in exports:
        export_glb_object(obj, glb_dir)

    if os.environ.get("CB2079_SKIP_RENDER") == "1":
        print("[SKIP_RENDER] CB2079_SKIP_RENDER=1 set; skipping guardrail/plow QA renders.")
        return

    # QA Render 1: guardrail_aero_pack.png (2x2: Splitter #5, Spoiler #8, Wicker Bill #9, Stacked Guardrail #5)
    rail_panels = [
        ([sp5], (1.75, 1.90, 0.85), (0.0, 0.10, 0.06), 40.0, None),
        ([sl8], (1.95, -1.95, 1.05), (0.0, -0.10, 0.24), 40.0, None),
        ([sl9], (1.75, -1.85, 0.85), (0.0, -0.06, 0.10), 42.0, None),
        ([sw5], (2.10, -2.10, 1.10), (0.0, -0.10, 0.05), 38.0, None),
    ]
    render_combo_grid(rail_panels, os.path.join(samples_dir, "guardrail_aero_pack.png"),
                      cols=2, rows=2, res_x=560, res_y=400, samples=20, night=False)

    # QA Render 2: front_plow_aero_pack.png (2x2: Sleek Pro Carbon Plow 3/4, Pro Carbon Plow Side-3/4 Aero Ramp, Guardrail V-Plow #7, Festive Welded Guardrail Plow #7)
    plow_panels = [
        ([sp6], (1.72, 1.96, 0.82), (0.0, 0.16, 0.14), 42.0, None),
        ([sp6], (2.15, 0.55, 0.42), (0.0, 0.14, 0.14), 46.0, None),
        ([sp7], (1.75, 2.00, 0.92), (0.0, 0.18, 0.16), 40.0, None),
        ([sp7, w_plow, x_plow_a, x_plow_b], (1.55, 1.78, 0.78), (0.0, 0.18, 0.16), 42.0, None),
    ]
    render_combo_grid(plow_panels, os.path.join(samples_dir, "front_plow_aero_pack.png"),
                      cols=2, rows=2, res_x=560, res_y=400, samples=22, night=False)
    print("[DONE] Built 9 guardrail/plow GLBs + 2 QA render PNGs.")


if __name__ == "__main__":
    main()
