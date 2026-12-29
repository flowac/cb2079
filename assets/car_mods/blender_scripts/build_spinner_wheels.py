"""
Cyberpunk 2079 (Patch 2.51) - Two-Piece Reusable Free-Spinning Spinner Rim Pack
Generates 8 GLBs (100% scratch procedural bpy, matched to Archer Quartz tire envelope):
  1. %TEMP%/cb2079_blender_work/glb/wheel_05_dub_barrel.glb        (2 submeshes: dub_chrome, dub_dark_drum)
  2. %TEMP%/cb2079_blender_work/glb/wheel_05_dub_spinner.glb       (2 submeshes: dub_spinner_chrome, dub_spinner_black)
  3. %TEMP%/cb2079_blender_work/glb/wheel_06_cyber_barrel.glb      (3 submeshes: cyber_carbon, cyber_dark_metal, cyber_cyan_ring)
  4. %TEMP%/cb2079_blender_work/glb/wheel_06_cyber_spinner.glb     (3 submeshes: cyber_titanium, cyber_carbon, cyber_magenta_ring)
  5. %TEMP%/cb2079_blender_work/glb/wheel_09_firestar_spinner.glb  (2 submeshes: firestar_chrome, firestar_black)
  6. %TEMP%/cb2079_blender_work/glb/wheel_10_davin_rev_spinner.glb (2 submeshes: davin_chrome, davin_carbon)
  7. %TEMP%/cb2079_blender_work/glb/wheel_11_chopper_spinner.glb   (2 submeshes: chopper_chrome, chopper_gunmetal)
  8. %TEMP%/cb2079_blender_work/glb/wheel_12_bellagio_spinner.glb  (2 submeshes: bellagio_chrome, bellagio_black)

Visual QA Renders (< 2 MB each):
  - assets/car_mods/samples/spinner_wheels_render.png (3x2 all 6 mounted spinner styles)
  - assets/car_mods/samples/spinner_fitment_check.png (2x2 mounted MaiMai 0.66x + Type-66 Javelina 1.18x close-ups)

Coordinate & Clearance Guarantees:
  - Spin axis: local X; outboard face: -X (X_OUT=-0.272m); inboard: +X (X_IN=+0.024m).
  - Tire bead seat: R_BARREL=0.267m, outer lip R_LIP=0.299m (zero bead gap inside vanilla Quartz tire).
  - Spinner pivot strictly at (0, 0, 0) on X spin axis; automated 0..355 deg (5 deg step) BVH clearance audit
    asserts radial clearance >= 6.0 mm inside barrel bore (R_BORE=0.255m), axial clearance >= 8.0 mm in front
    of inner drum (X_DRUM_FRONT=-0.176m), and 3D BVH clearance >= 6.0 mm against BOTH barrels.
"""

import glob
import json
import math
import os
import sys
import tempfile
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler, Quaternion

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import _car_mod_common as cm

# Exact Quartz wheel envelope matching wheel_01..04
X_OUT = -0.272
X_IN = 0.024
R_LIP = 0.299
R_BARREL = 0.267
R_BORE = 0.255          # Inner bore of outer spinner pocket (clears R_spinner <= 0.242 by >= 13mm!)
X_DRUM_FRONT = -0.176   # Frontmost plane of recessed inner drum & spokes (spinner sits <= -0.206 -> >= 30mm axial clearance!)


def add_lathe(bm, profile_xr, segs=64, mat_idx=0, closed=True):
    rings = []
    for x, r in profile_xr:
        ring = []
        for i in range(segs):
            th = 2.0 * math.pi * i / segs
            ring.append(bm.verts.new((x, r * math.cos(th), r * math.sin(th))))
        rings.append(ring)
    n_p = len(profile_xr)
    n_seg = n_p if closed else n_p - 1
    for p in range(n_seg):
        r0 = rings[p]
        r1 = rings[(p + 1) % n_p]
        for i in range(segs):
            inext = (i + 1) % segs
            try:
                f = bm.faces.new((r0[i], r0[inext], r1[inext], r1[i]))
                f.material_index = mat_idx
            except ValueError:
                pass


def add_swept_blade(bm, n_blades, blade_specs, mat_idx=0, ridge_depth=0.004, pitch_x=0.0):
    """
    Create N radially arrayed 3D swept blades/spokes around X axis.
    blade_specs: list of (r, theta_off_deg, half_width_rad, x_front, x_back) along blade radius.
    pitch_x: optional axial twist across chord (positive pushes leading side -hw forward toward -X).
    """
    for b in range(n_blades):
        base_th = 2.0 * math.pi * b / n_blades
        rings = []
        for r, th_off_deg, hw_rad, xf, xb in blade_specs:
            th0 = base_th + math.radians(th_off_deg)
            th_a = th0 - hw_rad
            th_b = th0 + hw_rad
            xm = 0.5 * (xf + xb)
            # 7-point sculpted beveled airfoil/spoke cross-section around spine
            pts = [
                (xf - pitch_x * 0.65, r * math.cos(th0 - hw_rad * 0.68), r * math.sin(th0 - hw_rad * 0.68)),
                (xf - ridge_depth,    r * math.cos(th0),                 r * math.sin(th0)),
                (xf + pitch_x * 0.65, r * math.cos(th0 + hw_rad * 0.68), r * math.sin(th0 + hw_rad * 0.68)),
                (xm + pitch_x * 0.85, r * math.cos(th_b),                r * math.sin(th_b)),
                (xb + pitch_x * 0.35, r * math.cos(th0 + hw_rad * 0.58), r * math.sin(th0 + hw_rad * 0.58)),
                (xb - pitch_x * 0.35, r * math.cos(th0 - hw_rad * 0.58), r * math.sin(th0 - hw_rad * 0.58)),
                (xm - pitch_x * 0.85, r * math.cos(th_a),                r * math.sin(th_a)),
            ]
            rings.append([bm.verts.new(p) for p in pts])
        n_s = len(rings[0])
        for i in range(len(rings) - 1):
            r0, r1 = rings[i], rings[i + 1]
            for k in range(n_s):
                kn = (k + 1) % n_s
                f = bm.faces.new((r0[k], r0[kn], r1[kn], r1[k]))
                f.material_index = mat_idx
        bm.faces.new(list(reversed(rings[0]))).material_index = mat_idx
        bm.faces.new(rings[-1]).material_index = mat_idx


def add_curved_paddle(bm, n_blades, paddle_specs, mat_idx=0, arc_segs=6, crown_depth=0.004, pitch_x=0.0):
    """
    Create N radially arrayed wide curved-arc paddles/slabs around X axis so wide chords follow
    the true circular cylinder radius cleanly without flat-chord clipping or faceting.
    paddle_specs: list of (r, theta_off_deg, half_width_rad, x_front, x_back).
    """
    for b in range(n_blades):
        base_th = 2.0 * math.pi * b / n_blades
        rings = []
        for r, th_off_deg, hw_rad, xf, xb in paddle_specs:
            th0 = base_th + math.radians(th_off_deg)
            xm = 0.5 * (xf + xb)
            pts = []
            # Front beveled arc (-hw -> +hw)
            for s_i in range(arc_segs + 1):
                u = -1.0 + 2.0 * s_i / arc_segs
                th = th0 + u * hw_rad
                edge_bevel = 0.005 * (u ** 4)
                crown = -crown_depth * max(0.0, 1.0 - u * u)
                px = xf + crown + edge_bevel + pitch_x * u
                pts.append((px, r * math.cos(th), r * math.sin(th)))
            # Right side chamfer mid
            pts.append((xm + pitch_x * 0.6, r * math.cos(th0 + hw_rad), r * math.sin(th0 + hw_rad)))
            # Back arc (+hw -> -hw)
            for s_i in range(arc_segs, -1, -1):
                u = -1.0 + 2.0 * s_i / arc_segs
                th = th0 + u * hw_rad * 0.88
                px = xb + pitch_x * u * 0.30
                pts.append((px, r * math.cos(th), r * math.sin(th)))
            # Left side chamfer mid
            pts.append((xm - pitch_x * 0.6, r * math.cos(th0 - hw_rad), r * math.sin(th0 - hw_rad)))
            rings.append([bm.verts.new(p) for p in pts])
        n_s = len(rings[0])
        for i in range(len(rings) - 1):
            r0, r1 = rings[i], rings[i + 1]
            for k in range(n_s):
                kn = (k + 1) % n_s
                f = bm.faces.new((r0[k], r0[kn], r1[kn], r1[k]))
                f.material_index = mat_idx
        bm.faces.new(list(reversed(rings[0]))).material_index = mat_idx
        bm.faces.new(rings[-1]).material_index = mat_idx


def add_arc_segments(bm, n_segs, r_in, r_out, th_start_deg, th_end_deg, x_front, x_back, mat_idx=0, steps=6):
    """Create N circular arc tie-ring segments around X axis."""
    for b in range(n_segs):
        base_th = 2.0 * math.pi * b / n_segs
        rings = []
        for s_i in range(steps + 1):
            t = s_i / steps
            th = base_th + math.radians(th_start_deg + (th_end_deg - th_start_deg) * t)
            c, s = math.cos(th), math.sin(th)
            pts = [
                (x_front, r_in * c, r_in * s),
                (x_front - 0.002, 0.5 * (r_in + r_out) * c, 0.5 * (r_in + r_out) * s),
                (x_front, r_out * c, r_out * s),
                (x_back, r_out * c, r_out * s),
                (x_back, r_in * c, r_in * s),
            ]
            rings.append([bm.verts.new(p) for p in pts])
        n_p = len(rings[0])
        for i in range(len(rings) - 1):
            r0, r1 = rings[i], rings[i + 1]
            for k in range(n_p):
                kn = (k + 1) % n_p
                f = bm.faces.new((r0[k], r0[kn], r1[kn], r1[k]))
                f.material_index = mat_idx
        bm.faces.new(list(reversed(rings[0]))).material_index = mat_idx
        bm.faces.new(rings[-1]).material_index = mat_idx


def build_dub_barrel(mats):
    """Set 1 Barrel: Deep-dish chrome stepped lip + recessed dark inner drum + 5 deep backing spokes."""
    bm = bmesh.new()

    lip_prof = [
        (X_OUT, R_LIP),
        (X_OUT - 0.004, R_LIP - 0.006),
        (X_OUT + 0.006, R_LIP - 0.018),
        (X_OUT + 0.022, R_BORE + 0.012),
        (X_OUT + 0.036, R_BORE),
        (X_DRUM_FRONT + 0.004, R_BORE),
        (X_DRUM_FRONT + 0.016, R_BORE + 0.012),
        (X_OUT + 0.028, R_BARREL),
        (X_OUT + 0.004, R_LIP - 0.002),
    ]
    add_lathe(bm, lip_prof, segs=64, mat_idx=0, closed=True)

    for k in range(20):
        th = 2.0 * math.pi * k / 20.0
        by = 0.274 * math.cos(th)
        bz = 0.274 * math.sin(th)
        cm.add_cyl(
            bm, center=(X_OUT + 0.010, by, bz), radius1=0.0048, radius2=0.0042, depth=0.009,
            segments=8, mat_idx=0, rot_euler=(0.0, math.pi * 0.5, 0.0)
        )

    drum_prof = [
        (X_DRUM_FRONT, R_BORE),
        (X_IN - 0.010, R_BORE - 0.006),
        (X_IN, R_LIP - 0.006),
        (X_IN, R_BARREL),
        (X_OUT + 0.022, R_BARREL),
        (X_DRUM_FRONT + 0.014, R_BORE + 0.010),
    ]
    add_lathe(bm, drum_prof, segs=64, mat_idx=1, closed=True)

    hub_prof = [
        (X_DRUM_FRONT + 0.002, 0.020),
        (X_DRUM_FRONT + 0.002, 0.088),
        (X_DRUM_FRONT + 0.036, 0.095),
        (X_DRUM_FRONT + 0.036, 0.020),
    ]
    add_lathe(bm, hub_prof, segs=32, mat_idx=1, closed=True)
    add_swept_blade(bm, 5, [
        (0.080, 0.0, 0.14, -0.172, -0.146),
        (0.165, 0.0, 0.085, -0.170, -0.146),
        (0.252, 0.0, 0.062, -0.168, -0.146),
    ], mat_idx=1)

    return cm.finalize_mesh_object("wheel_05_dub_barrel", bm, mats, paint_mat_idx=-1)


def build_dub_spinner(mats):
    """Style 1 (comp 5): Sleek 5-blade asymmetrical chrome/gloss-black DUB turbine face (pivot at 0,0,0)."""
    bm = bmesh.new()

    cap_prof = [
        (-0.254, 0.003),
        (-0.252, 0.036),
        (-0.244, 0.056),
        (-0.232, 0.072),
        (-0.214, 0.078),
        (-0.207, 0.068),
        (-0.207, 0.003),
    ]
    add_lathe(bm, cap_prof, segs=36, mat_idx=0, closed=True)

    cm.add_cyl(
        bm, center=(-0.253, 0.0, 0.0), radius1=0.028, radius2=0.028, depth=0.004,
        segments=24, mat_idx=1, rot_euler=(0.0, math.pi * 0.5, 0.0)
    )

    ring_prof = [
        (-0.238, 0.118),
        (-0.244, 0.127),
        (-0.238, 0.136),
        (-0.214, 0.134),
        (-0.214, 0.120),
    ]
    add_lathe(bm, ring_prof, segs=48, mat_idx=0, closed=True)

    add_swept_blade(bm, 5, [
        (0.062,  0.0, 0.210, -0.244, -0.210),
        (0.115,  8.0, 0.145, -0.248, -0.212),
        (0.175, 17.0, 0.105, -0.246, -0.214),
        (0.222, 24.0, 0.075, -0.240, -0.216),
        (0.241, 28.0, 0.036, -0.232, -0.218),
    ], mat_idx=0)

    add_swept_blade(bm, 5, [
        (0.078, -14.0, 0.085, -0.232, -0.210),
        (0.145,  -4.0, 0.062, -0.234, -0.212),
        (0.205,   7.0, 0.044, -0.230, -0.214),
        (0.235,  14.0, 0.022, -0.226, -0.216),
    ], mat_idx=1)

    return cm.finalize_mesh_object("wheel_05_dub_spinner", bm, mats, paint_mat_idx=-1)


def build_cyber_barrel(mats):
    """Set 2 Barrel: Matte-carbon deep lip + dark machined inner drum + glowing cyan outer rim accent ring."""
    bm = bmesh.new()

    lip_prof = [
        (X_OUT, R_LIP),
        (X_OUT - 0.003, R_LIP - 0.007),
        (X_OUT + 0.008, R_LIP - 0.022),
        (X_OUT + 0.026, R_BORE + 0.010),
        (X_OUT + 0.040, R_BORE),
        (X_IN - 0.010, R_BORE - 0.006),
        (X_IN, R_LIP - 0.006),
        (X_IN, R_BARREL),
        (X_OUT + 0.022, R_BARREL),
        (X_OUT + 0.004, R_LIP - 0.002),
    ]
    add_lathe(bm, lip_prof, segs=64, mat_idx=0, closed=True)

    hub_prof = [
        (X_DRUM_FRONT + 0.002, 0.020),
        (X_DRUM_FRONT + 0.002, 0.086),
        (X_DRUM_FRONT + 0.036, 0.092),
        (X_DRUM_FRONT + 0.036, 0.020),
    ]
    add_lathe(bm, hub_prof, segs=32, mat_idx=1, closed=True)
    add_swept_blade(bm, 6, [
        (0.078, 0.0, 0.11, -0.172, -0.146),
        (0.165, 0.0, 0.068, -0.170, -0.146),
        (0.252, 0.0, 0.052, -0.168, -0.146),
    ], mat_idx=1)

    cyan_prof = [
        (X_OUT - 0.002, R_LIP - 0.015),
        (X_OUT - 0.005, R_LIP - 0.010),
        (X_OUT - 0.002, R_LIP - 0.005),
        (X_OUT + 0.006, R_LIP - 0.006),
        (X_OUT + 0.006, R_LIP - 0.015),
    ]
    add_lathe(bm, cyan_prof, segs=64, mat_idx=2, closed=True)

    return cm.finalize_mesh_object("wheel_06_cyber_barrel", bm, mats, paint_mat_idx=-1)


def build_cyber_spinner(mats):
    """Style 2 (comp 6): Sharp 3-blade titanium/carbon aero spinner + glowing magenta hub ring (pivot at 0,0,0)."""
    bm = bmesh.new()

    cap_prof = [
        (-0.252, 0.003),
        (-0.250, 0.042),
        (-0.242, 0.064),
        (-0.228, 0.078),
        (-0.210, 0.080),
        (-0.207, 0.003),
    ]
    add_lathe(bm, cap_prof, segs=36, mat_idx=0, closed=True)

    add_swept_blade(bm, 3, [
        (0.064,  0.0, 0.310, -0.244, -0.210),
        (0.118, 12.0, 0.215, -0.249, -0.212),
        (0.180, 26.0, 0.145, -0.246, -0.214),
        (0.226, 38.0, 0.095, -0.239, -0.216),
        (0.241, 45.0, 0.040, -0.232, -0.218),
    ], mat_idx=0)

    shroud_prof = [
        (-0.234, 0.132),
        (-0.240, 0.144),
        (-0.234, 0.156),
        (-0.212, 0.154),
        (-0.212, 0.134),
    ]
    add_lathe(bm, shroud_prof, segs=48, mat_idx=1, closed=True)
    add_swept_blade(bm, 3, [
        (0.082, -26.0, 0.130, -0.230, -0.209),
        (0.155, -12.0, 0.088, -0.233, -0.211),
        (0.218,   5.0, 0.056, -0.229, -0.214),
        (0.239,  16.0, 0.025, -0.224, -0.216),
    ], mat_idx=1)

    mag_prof = [
        (-0.251, 0.044),
        (-0.254, 0.052),
        (-0.249, 0.060),
        (-0.241, 0.058),
        (-0.241, 0.045),
    ]
    add_lathe(bm, mag_prof, segs=48, mat_idx=2, closed=True)
    add_swept_blade(bm, 3, [
        (0.072,  4.0, 0.042, -0.250, -0.245),
        (0.135, 16.0, 0.026, -0.251, -0.246),
        (0.195, 29.0, 0.018, -0.248, -0.243),
        (0.226, 38.0, 0.010, -0.243, -0.238),
    ], mat_idx=2)

    return cm.finalize_mesh_object("wheel_06_cyber_spinner", bm, mats, paint_mat_idx=-1)


def build_firestar_spinner(mats):
    """
    Style 3 (comp 9): "LEXANI FIRESTAR" - Early-2000s moderate sculpted 5-star chrome + gloss-black
    diamond reliefs + flared star-point tips.
    Target chord: 46 mm mid-chord (R=0.175, hw_rad=0.132) -> 40 mm tip chord (R=0.238, hw_rad=0.084).
    """
    bm = bmesh.new()

    # 1. Sculpted domed chrome 5-star center cap (R <= 0.082, X in [-0.252, -0.208])
    cap_prof = [
        (-0.251, 0.003),
        (-0.250, 0.032),
        (-0.245, 0.050),
        (-0.237, 0.068),
        (-0.222, 0.082),
        (-0.208, 0.078),
        (-0.208, 0.003),
    ]
    add_lathe(bm, cap_prof, segs=40, mat_idx=0, closed=True)

    # Gloss-black center jewel emblem + crisp proud orbital bezel ring (mat_idx=1)
    cm.add_cyl(
        bm, center=(-0.2525, 0.0, 0.0), radius1=0.025, radius2=0.023, depth=0.004,
        segments=24, mat_idx=1, rot_euler=(0.0, math.pi * 0.5, 0.0)
    )
    add_lathe(bm, [
        (-0.251, 0.036),
        (-0.253, 0.041),
        (-0.250, 0.046),
        (-0.241, 0.044),
        (-0.241, 0.037),
    ], segs=40, mat_idx=1, closed=True)

    # 5 chrome decorative lug-cover bosses around the star collar
    for k in range(5):
        th = 2.0 * math.pi * k / 5.0 + math.pi / 5.0
        cm.add_cyl(
            bm, center=(-0.240, 0.058 * math.cos(th), 0.058 * math.sin(th)),
            radius1=0.007, radius2=0.0055, depth=0.010,
            segments=12, mat_idx=0, rot_euler=(0.0, math.pi * 0.5, 0.0)
        )

    # Gloss-black recessed star root collar bridging the 5 arms (R in [0.076, 0.106])
    add_lathe(bm, [
        (-0.230, 0.076),
        (-0.234, 0.092),
        (-0.228, 0.106),
        (-0.210, 0.102),
        (-0.210, 0.078),
    ], segs=45, mat_idx=1, closed=True)

    # 2. 5 Bold Sculpted Mirror-Chrome Star Arms (48 mm @ R=0.175 -> 41 mm @ R=0.238, peak X=-0.248)
    add_curved_paddle(bm, 5, [
        (0.068, 0.0, 0.285, -0.243, -0.209),
        (0.115, 2.5, 0.196, -0.246, -0.210),
        (0.175, 5.5, 0.138, -0.246, -0.211),  # ~48 mm mid-chord
        (0.218, 7.5, 0.105, -0.244, -0.212),
        (0.238, 8.5, 0.086, -0.241, -0.214),  # ~41 mm star-point tip
        (0.241, 9.0, 0.064, -0.234, -0.217),  # beveled star tip cap
    ], mat_idx=0, arc_segs=6, crown_depth=0.002, pitch_x=0.0)

    # 3. 5 Crisp Gloss-Black Diamond Window Reliefs proud of spoke centerline (X=-0.252 vs chrome -0.248)
    add_curved_paddle(bm, 5, [
        (0.096, 1.8, 0.032, -0.250, -0.236),
        (0.148, 4.2, 0.062, -0.2515, -0.236),  # bold diamond widest point
        (0.194, 6.4, 0.044, -0.2505, -0.236),
        (0.226, 7.9, 0.018, -0.246, -0.236),   # sharp diamond point
    ], mat_idx=1, arc_segs=4, crown_depth=0.001, pitch_x=0.0)

    return cm.finalize_mesh_object("wheel_09_firestar_spinner", bm, mats, paint_mat_idx=-1)


def build_davin_rev_spinner(mats):
    """
    Style 4 (comp 10): "DAVIN REVOLUTION" - 2001 Latrell Sprewell Davin Revolution 7.1 homage.
    Stepped planetary-gear chrome center dome (R=0.086) + 6 straight-flank architectural chrome
    spokes with inlaid carbon-weave center channels + outer tie-ring segments.
    Target chord: 48 mm mid-chord (R=0.175, hw_rad=0.138) -> 43 mm tip chord (R=0.238, hw_rad=0.090).
    """
    bm = bmesh.new()

    # 1. Stepped Planetary-Gear Chrome Center Dome (R=0.086, X in [-0.251, -0.208])
    dome_prof = [
        (-0.251, 0.003),
        (-0.251, 0.032),
        (-0.246, 0.038),
        (-0.246, 0.056),
        (-0.239, 0.066),
        (-0.231, 0.082),
        (-0.220, 0.086),
        (-0.208, 0.084),
        (-0.208, 0.003),
    ]
    add_lathe(bm, dome_prof, segs=48, mat_idx=0, closed=True)

    # Carbon planetary bearing collar ring proud on center dome (mat_idx=1)
    add_lathe(bm, [
        (-0.2515, 0.034),
        (-0.2535, 0.044),
        (-0.2505, 0.054),
        (-0.240, 0.052),
        (-0.240, 0.036),
    ], segs=48, mat_idx=1, closed=True)

    # 6 Chrome planetary hex bolts around the dome shoulder (R=0.068)
    for k in range(6):
        th = 2.0 * math.pi * k / 6.0 + math.pi / 6.0
        cm.add_cyl(
            bm, center=(-0.240, 0.068 * math.cos(th), 0.068 * math.sin(th)),
            radius1=0.0068, radius2=0.0056, depth=0.011,
            segments=6, mat_idx=0, rot_euler=(0.0, math.pi * 0.5, 0.0)
        )

    # 2. 6 Straight-Flank Architectural Chrome Spokes (48 mm @ R=0.175 -> 43 mm @ R=0.238, peak X=-0.248)
    add_curved_paddle(bm, 6, [
        (0.074, 0.0, 0.255, -0.244, -0.209),
        (0.120, 0.0, 0.185, -0.246, -0.210),
        (0.175, 0.0, 0.138, -0.246, -0.210),  # 48.1 mm chord
        (0.218, 0.0, 0.106, -0.245, -0.212),
        (0.238, 0.0, 0.090, -0.242, -0.214),  # 42.8 mm tip chord
        (0.240, 0.0, 0.082, -0.236, -0.217),
    ], mat_idx=0, arc_segs=6, crown_depth=0.002, pitch_x=0.0)

    # 3. 6 Inlaid Carbon-Weave Center Channels cleanly proud of spoke centerline (X=-0.252 vs chrome -0.248)
    add_curved_paddle(bm, 6, [
        (0.092, 0.0, 0.068, -0.251, -0.236),
        (0.140, 0.0, 0.058, -0.252, -0.236),
        (0.190, 0.0, 0.046, -0.251, -0.236),
        (0.228, 0.0, 0.036, -0.249, -0.236),
    ], mat_idx=1, arc_segs=4, crown_depth=0.001, pitch_x=0.0)

    # 4. Outer Stepped Chrome Tie-Ring Segments + Carbon Backing Band (Davin Revolution orbital lock)
    add_arc_segments(bm, 6, 0.222, 0.239, 4.0, 56.0, -0.239, -0.214, mat_idx=0, steps=10)
    add_lathe(bm, [
        (-0.228, 0.212),
        (-0.234, 0.219),
        (-0.228, 0.226),
        (-0.212, 0.224),
        (-0.212, 0.214),
    ], segs=60, mat_idx=1, closed=True)

    return cm.finalize_mesh_object("wheel_10_davin_rev_spinner", bm, mats, paint_mat_idx=-1)


def build_chopper_spinner(mats):
    """
    Style 5 (comp 11): "DUB CHOPPER" - Early-2000s fat 3-blade heavy chrome show-truck propeller.
    3 massive pitched mirror-chrome fan paddles (22 mm deep 3D bevel X in [-0.252, -0.210], dark
    gunmetal recessed vent pockets) expanding outward toward the lip.
    Target chord: 88 mm mid-chord (R=0.175, hw_rad=0.254) -> 114 mm outer paddle chord (R=0.240, hw_rad=0.240).
    """
    bm = bmesh.new()

    # 1. Heavy Sculpted Chrome Nose Hub Cone (R=0.092, X in [-0.252, -0.210])
    hub_prof = [
        (-0.252, 0.003),
        (-0.251, 0.038),
        (-0.246, 0.062),
        (-0.236, 0.082),
        (-0.222, 0.092),
        (-0.210, 0.088),
        (-0.210, 0.003),
    ]
    add_lathe(bm, hub_prof, segs=42, mat_idx=0, closed=True)

    # Dark gunmetal center rotor medallion + recessed inner collar (mat_idx=1)
    cm.add_cyl(
        bm, center=(-0.251, 0.0, 0.0), radius1=0.032, radius2=0.030, depth=0.005,
        segments=24, mat_idx=1, rot_euler=(0.0, math.pi * 0.5, 0.0)
    )
    add_lathe(bm, [
        (-0.228, 0.086),
        (-0.232, 0.102),
        (-0.226, 0.114),
        (-0.210, 0.110),
        (-0.210, 0.088),
    ], segs=48, mat_idx=1, closed=True)

    # 2. 3 Massive Pitched Mirror-Chrome Fan Paddles (expanding 88 mm @ R=0.175 -> 114 mm @ R=0.240!)
    # Deep 22 mm 3D bevel + axial pitch across the wide paddle so light rolls dramatically while spinning.
    add_curved_paddle(bm, 3, [
        (0.072,  0.0, 0.390, -0.241, -0.211),  # ~55 mm root
        (0.122,  5.0, 0.305, -0.243, -0.211),  # ~73 mm
        (0.175, 11.0, 0.254, -0.243, -0.211),  # 87.9 mm mid-chord!
        (0.218, 15.0, 0.244, -0.242, -0.212),  # 105.3 mm
        (0.236, 17.0, 0.242, -0.241, -0.213),  # 113.1 mm
        (0.240, 18.0, 0.240, -0.237, -0.216),  # 114.1 mm outer fan paddle chord!
    ], mat_idx=0, arc_segs=10, crown_depth=0.003, pitch_x=0.004)

    # 3. 3 Dark Gunmetal Vent Pockets proud of paddle face (X=-0.251 vs chrome -0.246)
    add_curved_paddle(bm, 3, [
        (0.114,  5.5, 0.115, -0.249, -0.234),
        (0.165, 11.0, 0.110, -0.2505, -0.234),
        (0.214, 15.0, 0.100, -0.2495, -0.234),
    ], mat_idx=1, arc_segs=6, crown_depth=0.001, pitch_x=0.003)

    # Heavy trailing gunmetal turbine root fins tying blades into center collar
    add_curved_paddle(bm, 3, [
        (0.090, -28.0, 0.145, -0.228, -0.210),
        (0.148, -18.0, 0.110, -0.230, -0.211),
        (0.205,  -8.0, 0.080, -0.228, -0.213),
    ], mat_idx=1, arc_segs=5, crown_depth=0.002, pitch_x=0.0)

    return cm.finalize_mesh_object("wheel_11_chopper_spinner", bm, mats, paint_mat_idx=-1)


def build_bellagio_spinner(mats):
    """
    Style 6 (comp 12): "DUB BELLAGIO" - Early-2000s fat 5-spoke wide-paddle chrome luxury slab.
    Oversized R=0.096 floating mirror-chrome center dish concealing the hub + 5 wide chunky chrome
    shield paddles separated by narrow dark chamfered slots.
    Target chord: 84 mm mid-chord (R=0.175, hw_rad=0.242) -> 79 mm tip chord (R=0.240, hw_rad=0.165).
    """
    bm = bmesh.new()

    # 1. Oversized R=0.096 Floating Mirror-Chrome Center Dish (X in [-0.251, -0.208])
    dish_prof = [
        (-0.251, 0.003),
        (-0.251, 0.048),
        (-0.248, 0.072),
        (-0.244, 0.088),
        (-0.234, 0.096),
        (-0.209, 0.095),
        (-0.208, 0.003),
    ]
    add_lathe(bm, dish_prof, segs=50, mat_idx=0, closed=True)

    # Gloss-black center medallion + proud luxury perimeter bezel ring on dish (mat_idx=1)
    cm.add_cyl(
        bm, center=(-0.2525, 0.0, 0.0), radius1=0.025, radius2=0.024, depth=0.004,
        segments=24, mat_idx=1, rot_euler=(0.0, math.pi * 0.5, 0.0)
    )
    add_lathe(bm, [
        (-0.2515, 0.065),
        (-0.2535, 0.071),
        (-0.2505, 0.077),
        (-0.240, 0.075),
        (-0.240, 0.067),
    ], segs=50, mat_idx=1, closed=True)

    # 5 recessed chrome luxury hex fasteners on the floating dish (R=0.083)
    for k in range(5):
        th = 2.0 * math.pi * k / 5.0
        cm.add_cyl(
            bm, center=(-0.245, 0.083 * math.cos(th), 0.083 * math.sin(th)),
            radius1=0.0055, radius2=0.0048, depth=0.008,
            segments=8, mat_idx=0, rot_euler=(0.0, math.pi * 0.5, 0.0)
        )

    # 2. Dark Gloss-Black Chamfered Luxury Backing Web & Narrow Slot Frames (mat_idx=1)
    # Creates the unmistakable solid-face Bellagio slab look with dark chamfered vents between paddles
    add_lathe(bm, [
        (-0.228, 0.092),
        (-0.231, 0.145),
        (-0.226, 0.172),
        (-0.210, 0.168),
        (-0.210, 0.092),
    ], segs=50, mat_idx=1, closed=True)

    # Dark chamfered outer flank rails hugging each wide chrome shield paddle (adds high-contrast slot wall)
    add_curved_paddle(bm, 5, [
        (0.092, 0.0, 0.480, -0.236, -0.210),
        (0.140, 0.0, 0.355, -0.238, -0.210),
        (0.175, 0.0, 0.295, -0.238, -0.211),
        (0.220, 0.0, 0.245, -0.236, -0.213),
        (0.238, 0.0, 0.210, -0.232, -0.215),
    ], mat_idx=1, arc_segs=8, crown_depth=0.001, pitch_x=0.0)

    # 3. 5 Wide Chunky Mirror-Chrome Shield Paddles (84 mm @ R=0.175 -> 79 mm @ R=0.240)
    add_curved_paddle(bm, 5, [
        (0.088, 0.0, 0.410, -0.247, -0.212),
        (0.132, 0.0, 0.305, -0.249, -0.212),
        (0.175, 0.0, 0.242, -0.249, -0.213),  # 83.9 mm mid-chord!
        (0.216, 0.0, 0.192, -0.247, -0.214),
        (0.236, 0.0, 0.168, -0.245, -0.215),  # 78.9 mm
        (0.240, 0.0, 0.165, -0.240, -0.218),  # 78.8 mm slab tip chord!
    ], mat_idx=0, arc_segs=8, crown_depth=0.004, pitch_x=0.0)

    # Outer chrome perimeter luxury lip segments bridging shield crowns (R in [0.222, 0.239])
    add_arc_segments(bm, 5, 0.222, 0.239, 14.0, 58.0, -0.238, -0.216, mat_idx=0, steps=8)

    return cm.finalize_mesh_object("wheel_12_bellagio_spinner", bm, mats, paint_mat_idx=-1)


def audit_spinner_clearance(barrels, spinner_obj):
    """Automated 0..355 deg (5 deg step) rotational clearance & pivot concentricity check against all barrels."""
    sp_pts = [v.co.copy() for v in spinner_obj.data.vertices]
    r_max = max(math.hypot(p.y, p.z) for p in sp_pts)
    x_max = max(p.x for p in sp_pts)   # most inboard vertex of spinner
    x_min = min(p.x for p in sp_pts)   # most outboard vertex of spinner
    radial_clr_mm = (R_BORE - r_max) * 1000.0
    axial_clr_mm = (X_DRUM_FRONT - x_max) * 1000.0

    # Full 3D BVH distance check across 72 angles (every 5 deg, 0..355 deg) against EVERY barrel!
    sample_pts = sp_pts[::2] if len(sp_pts) > 2500 else sp_pts
    min_3d_mm = 9999.0
    for barrel_obj in barrels:
        barrel_bvh = cm.build_bvh_from_objects([barrel_obj])
        for deg in range(0, 360, 5):
            rm = Euler((math.radians(deg), 0.0, 0.0), "XYZ").to_matrix()
            for p in sample_pts:
                rp = rm @ p
                _, _, _, d = barrel_bvh.find_nearest(rp)
                if d is not None and d < min_3d_mm:
                    min_3d_mm = d
    min_3d_mm *= 1000.0

    print(
        f"[CLEARANCE] {spinner_obj.name:26s}: R_max={r_max*1000:.1f}mm (radial_clr={radial_clr_mm:.1f}mm >= 6mm), "
        f"X=[{x_min*1000:.1f},{x_max*1000:.1f}]mm (axial_clr={axial_clr_mm:.1f}mm >= 8mm), "
        f"360deg_min_3d={min_3d_mm:.1f}mm"
    )
    assert r_max <= 0.2425, f"{spinner_obj.name} R_max {r_max*1000:.1f}mm > 242.5mm!"
    assert x_min >= -0.2565 and x_max <= -0.205, f"{spinner_obj.name} X bounds [{x_min:.3f},{x_max:.3f}] out of envelope!"
    assert radial_clr_mm >= 6.0, f"{spinner_obj.name} radial clearance {radial_clr_mm:.1f}mm < 6mm!"
    assert axial_clr_mm >= 8.0, f"{spinner_obj.name} axial clearance {axial_clr_mm:.1f}mm < 8mm!"
    assert min_3d_mm >= 6.0, f"{spinner_obj.name} 360-deg BVH clearance {min_3d_mm:.1f}mm < 6mm!"


def verify_redscript_quaternion_formula():
    """Numerically verify exact REDscript spin quaternion formulas for FL/BL and FR/BR."""
    for spin_deg in (0.0, 45.0, 90.0, 180.0):
        a = math.radians(spin_deg)
        s, c = math.sin(a * 0.5), math.cos(a * 0.5)
        qL = Quaternion((c, -s, 0.0, 0.0))
        qR = Quaternion((0.0, 0.0, s, c))
        out_L = qL @ Vector((-1, 0, 0))
        top_L = qL @ Vector((0, 0, 1))
        out_R = qR @ Vector((-1, 0, 0))
        top_R = qR @ Vector((0, 0, 1))
        assert (out_L - Vector((-1, 0, 0))).length < 1e-5, f"Left outboard drifted: {out_L}"
        assert (out_R - Vector((+1, 0, 0))).length < 1e-5, f"Right outboard drifted: {out_R}"
        exp_top = Vector((0.0, math.sin(a), math.cos(a)))
        assert (top_L - exp_top).length < 1e-5, f"Left roll mismatch: {top_L} vs {exp_top}"
        assert (top_R - exp_top).length < 1e-5, f"Right roll mismatch: {top_R} vs {exp_top}"
    print("[PASS] Verified REDscript FL/BL & FR/BR forward-roll spin quaternion formulas to < 1e-5.")


def stitch_grid_png(img_paths, cols, rows, out_png):
    """Stitch cols x rows PNG tiles (top-to-bottom, left-to-right) into one PNG (< 2 MB)."""
    imgs = [bpy.data.images.load(p) for p in img_paths]
    w, h = imgs[0].size
    ow, oh = w * cols, h * rows
    st = bpy.data.images.new("stitched_grid", width=ow, height=oh, alpha=False)
    out_pix = [0.0] * (ow * oh * 4)
    pix_list = [list(im.pixels[:]) for im in imgs]
    rs = w * 4
    os_ = ow * 4
    for idx, pdata in enumerate(pix_list):
        r_top = idx // cols
        c_col = idx % cols
        # Blender image pixels are bottom-up: row 0 in grid goes at top (rows - 1 - r_top)
        y_base = (rows - 1 - r_top) * h
        x_off = c_col * rs
        for y in range(h):
            dst = (y_base + y) * os_ + x_off
            src = y * rs
            out_pix[dst : dst + rs] = pdata[src : src + rs]
    st.pixels = out_pix
    st.filepath_raw = out_png
    st.file_format = "PNG"
    st.save()
    for im in imgs:
        bpy.data.images.remove(im)
    bpy.data.images.remove(st)
    for p in img_paths:
        try:
            os.remove(p)
        except OSError:
            pass
    sz = os.path.getsize(out_png)
    print(f"[RENDER] {out_png} ({sz:,} bytes)")
    assert sz < 2 * 1024 * 1024, f"{out_png} exceeded 2 MB limit ({sz:,} bytes)!"


def render_spinner_pack_sheet(donors_glb, dub_b, cyb_b, spinners, samples_dir):
    """Render 3x2 close-up QA sheet of ALL 6 mounted spinner styles inside Quartz tire + barrel."""
    tire_p = os.path.join(donors_glb, "v_standard2_archer_quartz__ext01_tire_fl_01.glb")
    if not os.path.exists(tire_p):
        alt = glob.glob(os.path.join(tempfile.gettempdir(), "cb2079_fitment_donors", "glb", "*archer_quartz__ext01_tire_fl_01.glb"))
        if alt:
            tire_p = alt[0]
    tire_mat = cm.make_pbr_mat("qa_tire", (0.04, 0.042, 0.046), metallic=0.0, roughness=0.78)
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=tire_p)
    tire_objs = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    for t in tire_objs:
        t.data.materials.clear()
        t.data.materials.append(tire_mat)

    # Studio floor & high-contrast studio lights for mirror chrome readability
    bm_f = bmesh.new()
    bmesh.ops.create_grid(bm_f, x_segments=1, y_segments=1, size=14.0)
    mf = bpy.data.meshes.new("qa_floor")
    bm_f.to_mesh(mf)
    bm_f.free()
    floor = bpy.data.objects.new("QAFloor", mf)
    floor.location = Vector((0.0, 0.0, -0.37))
    bpy.context.scene.collection.objects.link(floor)
    floor.data.materials.append(cm.make_pbr_mat("qa_floor_mat", (0.08, 0.09, 0.11), metallic=0.0, roughness=0.72))

    lights = []
    for name, loc, tgt, energy, size, col in (
        ("Key",  (-3.2,  2.2, 2.8), (-0.18, 0.0, 0.0), 1100.0, 3.0, (1.00, 0.98, 0.95)),
        ("Fill", (-3.0, -2.4, 1.4), (-0.18, 0.0, 0.0),  650.0, 3.5, (0.78, 0.88, 1.00)),
        ("Rim",  (-1.8,  0.4, 4.0), (-0.18, 0.0, 0.0),  700.0, 2.5, (0.95, 0.97, 1.00)),
    ):
        ld = bpy.data.lights.new(name=name, type="AREA")
        ld.energy = energy
        ld.size = size
        ld.color = col
        lo = bpy.data.objects.new(name=name, object_data=ld)
        bpy.context.scene.collection.objects.link(lo)
        lo.location = Vector(loc)
        lo.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        lights.append(lo)

    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 28
    sc.cycles.use_denoising = True
    sc.render.resolution_x = 500
    sc.render.resolution_y = 450
    sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "AgX"

    wld = bpy.data.worlds.new("QAWorld6")
    sc.world = wld
    wld.use_nodes = True
    bg = wld.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.055, 0.062, 0.078, 1.0)
        bg.inputs["Strength"].default_value = 0.85

    cam_d = bpy.data.cameras.new("QACam6")
    cam_d.lens = 50.0
    cam = bpy.data.objects.new("QACam6", cam_d)
    bpy.context.scene.collection.objects.link(cam)
    sc.camera = cam
    cam.location = Vector((-1.14, 0.44, 0.16))
    cam.rotation_euler = (Vector((-0.16, 0.0, 0.0)) - cam.location).to_track_quat("-Z", "Y").to_euler()

    # spinners = [(obj, use_cyber_barrel), ...] in order Styles 1..6
    tmp_files = []
    for idx, (sp_obj, use_cyber_barrel) in enumerate(spinners):
        dub_b.hide_render = use_cyber_barrel
        cyb_b.hide_render = not use_cyber_barrel
        for other_sp, _ in spinners:
            other_sp.hide_render = (other_sp != sp_obj)
        sp_obj.location = Vector((0.0, 0.0, 0.0))
        sp_obj.rotation_euler = Euler((math.radians(12.0), 0.0, 0.0), "XYZ")
        bpy.context.view_layer.update()
        tp = os.path.join(tempfile.gettempdir(), f"cb2079_sp6_{os.getpid()}_{idx}.png")
        sc.render.filepath = tp
        bpy.ops.render.render(write_still=True)
        tmp_files.append(tp)

    stitch_grid_png(tmp_files, cols=3, rows=2, out_png=os.path.join(samples_dir, "spinner_wheels_render.png"))

    # Cleanup temp render objects
    for other_sp, _ in spinners:
        other_sp.hide_render = False
        other_sp.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")
    dub_b.hide_render = False
    cyb_b.hide_render = False
    for o in [floor, cam] + lights + tire_objs:
        bpy.data.objects.remove(o, do_unlink=True)


def render_fitment_check(repo_root, donors_glb, glb_dir, samples_dir):
    """
    Render 2x2 mounted wheel-arch close-ups on:
      TL: MaiMai (0.66x compact)  - Style 3 LEXANI FIRESTAR (Moderate) FL
      TR: MaiMai (0.66x compact)  - Style 6 DUB BELLAGIO (Fat) FL
      BL: Type-66 Javelina (1.18x) - Style 4 DAVIN REVOLUTION (Moderate) FL
      BR: Type-66 Javelina (1.18x) - Style 5 DUB CHOPPER (Fat) FR (180 deg right-side check)
    Uses exact SE(3) brakeDeltas + axles from chassis_fitment_98.json and real donor exteriors.
    """
    donors_root = os.environ.get("CB2079_FITMENT_DONORS_DIR") or os.path.join(tempfile.gettempdir(), "cb2079_fitment_donors")
    fit_path = os.path.join(repo_root, "assets", "car_mods", "chassis_fitment_98.json")
    man_path = os.path.join(donors_root, "donors_manifest.json")
    with open(fit_path, "r", encoding="utf-8-sig") as fh:
        fit_db = json.load(fh)["chassis"]
    with open(man_path, "r", encoding="utf-8-sig") as fh:
        man_db = json.load(fh)["chassis"]

    def find_donor_file(subdir, pattern):
        cands = sorted(glob.glob(os.path.join(donors_root, subdir, pattern)))
        assert cands, f"Missing donor file matching {subdir}/{pattern} in {donors_root}"
        return cands[0]

    def load_slot_world(rig_json, ent_json, slot_name):
        with open(rig_json, "r", encoding="utf-8-sig") as fh:
            rc = json.load(fh)["Data"]["RootChunk"]
        names = [x["$value"] for x in rc["boneNames"]]
        pars = rc["boneParentIndexes"]
        xfs = rc["boneTransforms"]
        wm = {}
        for i in range(len(names)):
            t = xfs[i]["Translation"]
            r = xfs[i]["Rotation"]
            q = Quaternion((float(r["r"]), float(r["i"]), float(r["j"]), float(r["k"]))).normalized()
            m = q.to_matrix().to_4x4()
            m.translation = Vector((float(t["X"]), float(t["Y"]), float(t["Z"])))
            p = int(pars[i])
            wm[i] = (wm[p] @ m) if (p >= 0 and p in wm) else m
        rig_m = {names[i]: wm[i] for i in range(len(names))}
        base_inv = rig_m["Base"].inverted()

        with open(ent_json, "r", encoding="utf-8-sig") as fh:
            erc = json.load(fh)["Data"]["RootChunk"]
        for c in list(erc.get("components", [])) + list(erc.get("compiledData", {}).get("Data", {}).get("Chunks", [])):
            if c.get("$type") == "entSlotComponent" and (c.get("name") or {}).get("$value") == "vehicle_slots":
                for s in c.get("slots", []):
                    if s["slotName"]["$value"] == slot_name:
                        bn = s["boneName"]["$value"]
                        rp = s["relativePosition"]
                        rr = s["relativeRotation"]
                        q = Quaternion((float(rr["r"]), float(rr["i"]), float(rr["j"]), float(rr["k"]))).normalized()
                        rm = q.to_matrix().to_4x4()
                        rm.translation = Vector((float(rp["X"]), float(rp["Y"]), float(rp["Z"])))
                        return base_inv @ rig_m[bn] @ rm
        raise RuntimeError(f"Slot {slot_name} not found in {ent_json}")

    tire_p = os.path.join(donors_glb, "v_standard2_archer_quartz__ext01_tire_fl_01.glb")
    if not os.path.exists(tire_p):
        tire_p = find_donor_file("glb", "*archer_quartz__ext01_tire_fl_01.glb")

    panels = [
        {
            "label": "MAIMAI_FIRESTAR",
            "stem": "v_standard2_makigai_maimai_01_basic_01",
            "rig_pat": "*makigai_maimai_01__basic_01.rig.json",
            "ent_pat": "*makigai_maimai_01_basic_01.ent.json",
            "ctag": "fl",
            "wslot": "wheel_front_left",
            "bslot": "brake_front_left",
            "spinner_glb": "wheel_09_firestar_spinner.glb",
            "sp_style": "firestar",
            "paint_col": (0.14, 0.56, 0.82),
            "cam_dist": 1.32,
            "gz": -0.52,
        },
        {
            "label": "MAIMAI_BELLAGIO",
            "stem": "v_standard2_makigai_maimai_01_basic_01",
            "rig_pat": "*makigai_maimai_01__basic_01.rig.json",
            "ent_pat": "*makigai_maimai_01_basic_01.ent.json",
            "ctag": "fl",
            "wslot": "wheel_front_left",
            "bslot": "brake_front_left",
            "spinner_glb": "wheel_12_bellagio_spinner.glb",
            "sp_style": "bellagio",
            "paint_col": (0.14, 0.56, 0.82),
            "cam_dist": 1.32,
            "gz": -0.52,
        },
        {
            "label": "TYPE66_JAVELINA_DAVIN",
            "stem": "v_sport2_quadra_type66_nomad__basic_01",
            "rig_pat": "*quadra_type66_nomad_01__basic_01.rig.json",
            "ent_pat": "*quadra_type66_nomad__basic_01.ent.json",
            "ctag": "fl",
            "wslot": "wheel_front_left",
            "bslot": "brake_front_left",
            "spinner_glb": "wheel_10_davin_rev_spinner.glb",
            "sp_style": "davin",
            "paint_col": (0.74, 0.24, 0.10),
            "cam_dist": 1.88,
            "gz": -0.87,
        },
        {
            "label": "TYPE66_JAVELINA_CHOPPER",
            "stem": "v_sport2_quadra_type66_nomad__basic_01",
            "rig_pat": "*quadra_type66_nomad_01__basic_01.rig.json",
            "ent_pat": "*quadra_type66_nomad__basic_01.ent.json",
            "ctag": "fr",
            "wslot": "wheel_front_right",
            "bslot": "brake_front_right",
            "spinner_glb": "wheel_11_chopper_spinner.glb",
            "sp_style": "chopper",
            "paint_col": (0.74, 0.24, 0.10),
            "cam_dist": 1.88,
            "gz": -0.87,
        },
    ]

    tmp_imgs = []
    for idx, pcfg in enumerate(panels):
        cm.clear_scene()
        tire_mat = cm.make_pbr_mat("fit_tire", (0.04, 0.042, 0.046), metallic=0.0, roughness=0.78)
        m_chrome = cm.make_pbr_mat("fit_chrome", (0.88, 0.90, 0.94), metallic=0.98, roughness=0.07)
        m_dark_drum = cm.make_pbr_mat("fit_dark_drum", (0.045, 0.048, 0.056), metallic=0.72, roughness=0.36)
        m_gloss_blk = cm.make_pbr_mat("fit_gloss_blk", (0.020, 0.022, 0.026), metallic=0.25, roughness=0.14)
        m_carbon = cm.make_pbr_mat("fit_carbon", (0.028, 0.030, 0.036), metallic=0.15, roughness=0.40)
        m_gunmetal = cm.make_pbr_mat("fit_gunmetal", (0.055, 0.060, 0.072), metallic=0.82, roughness=0.28)
        m_body = cm.make_pbr_mat("fit_body", pcfg["paint_col"], metallic=0.30, roughness=0.24, clearcoat=0.85)
        m_glass = cm.make_pbr_mat("fit_glass", (0.05, 0.07, 0.10), metallic=0.10, roughness=0.12)

        stem = pcfg["stem"]
        fit_rec = fit_db[stem]
        man_rec = man_db[stem]

        # Import donor exterior parts from %TEMP%\cb2079_fitment_donors\glb
        for ep in man_rec.get("exteriorParts", []):
            tag = ep.get("tag", "")
            if tag not in ("solid", "glass"):
                continue
            gk = ep.get("glbKey")
            if not gk:
                continue
            gp = os.path.join(donors_root, "glb", gk + ".glb")
            if not os.path.isfile(gp):
                continue
            mvals = ep.get("mat")
            if not mvals or len(mvals) != 16:
                continue
            mat_ep = Matrix((mvals[0:4], mvals[4:8], mvals[8:12], mvals[12:16]))
            before = set(bpy.data.objects)
            bpy.ops.import_scene.gltf(filepath=gp)
            for o in cm.collect_gltf_real_meshes([x for x in bpy.data.objects if x not in before]):
                o.matrix_world = mat_ep @ o.matrix_world
                o.data.materials.clear()
                o.data.materials.append(m_glass if tag == "glass" else m_body)

        rig_json = find_donor_file("json_rig", pcfg["rig_pat"])
        ent_json = find_donor_file("json_ent", pcfg["ent_pat"])
        T_wslot = load_slot_world(rig_json, ent_json, pcfg["wslot"])
        T_bslot = load_slot_world(rig_json, ent_json, pcfg["bslot"])

        ax_key = "front" if pcfg["ctag"].startswith("f") else "rear"
        ax_cfg = fit_rec["axles"][ax_key]
        wscale = tuple(float(x) for x in ax_cfg["scale"])
        pos_x_m = float(ax_cfg["posXBits"]) / 131072.0

        T_wloc = Matrix.Translation(Vector((pos_x_m, 0.0, 0.0)))
        T_wheel = T_wslot @ T_wloc @ Matrix.Diagonal((*wscale, 1.0))

        # Exact SE(3) brakeDelta + 35 deg forward roll spin quaternion!
        bd = fit_rec["brakeDeltas"][pcfg["ctag"]]
        qbw = Quaternion((float(bd["pureOri"][3]), float(bd["pureOri"][0]), float(bd["pureOri"][1]), float(bd["pureOri"][2]))).normalized()
        tbw = Vector((float(bd["purePos"][0]), float(bd["purePos"][1]), float(bd["purePos"][2])))
        sp_pos = (qbw @ Vector((pos_x_m, 0.0, 0.0))) + tbw

        a = math.radians(35.0)
        s, c = math.sin(a * 0.5), math.cos(a * 0.5)
        q_spin = Quaternion((c, -s, 0.0, 0.0)) if pcfg["ctag"] in ("fl", "bl") else Quaternion((0.0, 0.0, s, c))
        T_sloc = q_spin.to_matrix().to_4x4()
        T_sloc.translation = sp_pos
        T_spinner = T_bslot @ T_sloc @ Matrix.Diagonal((*wscale, 1.0))

        center_err_mm = (T_wheel.to_translation() - T_spinner.to_translation()).length * 1000.0
        print(f"[FITMENT] {pcfg['label']:24s} ({pcfg['bslot']}): scale={wscale[1]:.2f}x concentricity_err={center_err_mm:.3f} mm")
        assert center_err_mm < 1.0, f"{pcfg['label']} concentricity error {center_err_mm:.3f}mm >= 1.0mm!"

        def place_glb(path, mat_world, mat_list):
            before = set(bpy.data.objects)
            bpy.ops.import_scene.gltf(filepath=path)
            for o in cm.collect_gltf_real_meshes([x for x in bpy.data.objects if x not in before]):
                o.matrix_world = mat_world
                o.data.materials.clear()
                mi = 0
                if "submesh_01" in o.name:
                    mi = 1
                elif "submesh_02" in o.name:
                    mi = 2
                o.data.materials.append(mat_list[min(mi, len(mat_list) - 1)])

        sp_mats = {
            "firestar": [m_chrome, m_gloss_blk],
            "davin":    [m_chrome, m_carbon],
            "chopper":  [m_chrome, m_gunmetal],
            "bellagio": [m_chrome, m_gloss_blk],
        }[pcfg["sp_style"]]

        place_glb(tire_p, T_wheel, [tire_mat])
        place_glb(os.path.join(glb_dir, "wheel_05_dub_barrel.glb"), T_wheel, [m_chrome, m_dark_drum])
        place_glb(os.path.join(glb_dir, pcfg["spinner_glb"]), T_spinner, sp_mats)

        hub_w = T_wheel.to_translation()
        side = -1.0 if pcfg["ctag"] in ("fl", "bl") else 1.0
        cam_loc = hub_w + Vector((side * pcfg["cam_dist"], 0.42 * pcfg["cam_dist"], 0.16 * pcfg["cam_dist"]))

        bm_f = bmesh.new()
        bmesh.ops.create_grid(bm_f, x_segments=1, y_segments=1, size=12.0)
        mf = bpy.data.meshes.new("f")
        bm_f.to_mesh(mf)
        bm_f.free()
        fl = bpy.data.objects.new("Floor", mf)
        fl.location = Vector((0, 0, pcfg["gz"]))
        bpy.context.scene.collection.objects.link(fl)
        fl.data.materials.append(cm.make_pbr_mat("flm", (0.08, 0.09, 0.11), 0.0, 0.72))

        for ln, ll, en in (("K", (side * 3.5, 2.5, 3.0), 1100.0), ("F", (side * 2.5, -2.5, 1.5), 550.0)):
            ld = bpy.data.lights.new(ln, "AREA")
            ld.energy = en
            ld.size = 3.0
            lo = bpy.data.objects.new(ln, ld)
            bpy.context.scene.collection.objects.link(lo)
            lo.location = hub_w + Vector(ll)
            lo.rotation_euler = (hub_w - lo.location).to_track_quat("-Z", "Y").to_euler()

        sc = bpy.context.scene
        sc.render.engine = "CYCLES"
        sc.cycles.device = "CPU"
        sc.cycles.samples = 24
        sc.cycles.use_denoising = True
        sc.render.resolution_x = 760
        sc.render.resolution_y = 480
        sc.render.image_settings.file_format = "PNG"
        sc.view_settings.view_transform = "AgX"
        wld = bpy.data.worlds.new("W")
        sc.world = wld
        wld.use_nodes = True
        wld.node_tree.nodes.get("Background").inputs["Color"].default_value = (0.05, 0.058, 0.072, 1.0)
        wld.node_tree.nodes.get("Background").inputs["Strength"].default_value = 0.80

        cd = bpy.data.cameras.new("C")
        cd.lens = 50.0
        co = bpy.data.objects.new("C", cd)
        bpy.context.scene.collection.objects.link(co)
        sc.camera = co
        co.location = cam_loc
        co.rotation_euler = (hub_w - cam_loc).to_track_quat("-Z", "Y").to_euler()
        tp = os.path.join(tempfile.gettempdir(), f"cb2079_fit_{os.getpid()}_{idx}.png")
        sc.render.filepath = tp
        bpy.ops.render.render(write_still=True)
        tmp_imgs.append(tp)

    cm.clear_scene()
    stitch_grid_png(tmp_imgs, cols=2, rows=2, out_png=os.path.join(samples_dir, "spinner_fitment_check.png"))


def main():
    repo_root, _, donors_glb, _, glb_dir, blend_dir, samples_dir = cm.get_paths()
    verify_redscript_quaternion_formula()
    cm.clear_scene()

    # Materials
    m_dub_chrome = cm.make_pbr_mat("dub_chrome", (0.88, 0.90, 0.94), metallic=0.98, roughness=0.07)
    m_dub_dark = cm.make_pbr_mat("dub_dark_drum", (0.045, 0.048, 0.056), metallic=0.72, roughness=0.36)
    m_dub_black = cm.make_pbr_mat("dub_spinner_black", (0.020, 0.022, 0.026), metallic=0.25, roughness=0.14)

    m_cyb_carbon = cm.make_pbr_mat("cyber_carbon", (0.028, 0.032, 0.038), metallic=0.16, roughness=0.40)
    m_cyb_metal = cm.make_pbr_mat("cyber_dark_metal", (0.15, 0.17, 0.21), metallic=0.88, roughness=0.28)
    m_cyb_ti = cm.make_pbr_mat("cyber_titanium", (0.64, 0.68, 0.74), metallic=0.94, roughness=0.20)
    m_cyb_cyan = cm.make_pbr_mat("cyber_cyan_ring", (0.02, 0.90, 0.98), metallic=0.05, roughness=0.14, emission=(0.04, 0.95, 1.0), emission_strength=3.6)
    m_cyb_mag = cm.make_pbr_mat("cyber_magenta_ring", (0.98, 0.08, 0.72), metallic=0.05, roughness=0.14, emission=(1.0, 0.10, 0.78), emission_strength=3.6)

    m_gunmetal = cm.make_pbr_mat("chopper_gunmetal", (0.055, 0.060, 0.072), metallic=0.82, roughness=0.28)

    dub_b = build_dub_barrel([m_dub_chrome, m_dub_dark])
    dub_s = build_dub_spinner([m_dub_chrome, m_dub_black])
    cyb_b = build_cyber_barrel([m_cyb_carbon, m_cyb_metal, m_cyb_cyan])
    cyb_s = build_cyber_spinner([m_cyb_ti, m_cyb_carbon, m_cyb_mag])
    fire_s = build_firestar_spinner([m_dub_chrome, m_dub_black])
    davin_s = build_davin_rev_spinner([m_dub_chrome, m_cyb_carbon])
    chop_s = build_chopper_spinner([m_dub_chrome, m_gunmetal])
    bell_s = build_bellagio_spinner([m_dub_chrome, m_dub_black])

    # Mandatory 0..355 deg BVH radial + axial clearance audit against BOTH barrels before exporting!
    barrels = [dub_b, cyb_b]
    all_spinners = [
        (dub_s, False),
        (cyb_s, True),
        (fire_s, False),
        (davin_s, False),
        (chop_s, False),
        (bell_s, False),
    ]
    for sp_obj, _ in all_spinners:
        audit_spinner_clearance(barrels, sp_obj)

    # Export all 8 GLBs split into submesh_XX_LOD_1 with tangents + < 58,000 glTF vert budget assertion!
    for o in (dub_b, dub_s, cyb_b, cyb_s, fire_s, davin_s, chop_s, bell_s):
        cm.export_glb_object(o, glb_dir)

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(blend_dir, "spinner_wheels_v2.blend"))

    if os.environ.get("CB2079_SKIP_RENDER") != "1":
        render_spinner_pack_sheet(donors_glb, dub_b, cyb_b, all_spinners, samples_dir)
        render_fitment_check(repo_root, donors_glb, glb_dir, samples_dir)

    print("[DONE] 6-style early-2000s spinner wheel pack built, 360-deg clearance-audited, and rendered.")


if __name__ == "__main__":
    main()
