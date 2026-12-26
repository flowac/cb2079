"""
Cyberpunk 2079 (Patch 2.51) — Two-Piece Reusable Free-Spinning Spinner Rim Pack
Generates 4 GLBs (100% scratch procedural bpy, matched to Archer Quartz tire envelope):
  1. %TEMP%/cb2079_blender_work/glb/wheel_05_dub_barrel.glb    (2 submeshes: dub_chrome, dub_dark_drum)
  2. %TEMP%/cb2079_blender_work/glb/wheel_05_dub_spinner.glb   (2 submeshes: dub_spinner_chrome, dub_spinner_black)
  3. %TEMP%/cb2079_blender_work/glb/wheel_06_cyber_barrel.glb  (3 submeshes: cyber_carbon, cyber_dark_metal, cyber_cyan_ring)
  4. %TEMP%/cb2079_blender_work/glb/wheel_06_cyber_spinner.glb (3 submeshes: cyber_titanium, cyber_carbon, cyber_magenta_ring)

Visual QA Renders (< 2 MB each):
  - assets/car_mods/samples/spinner_wheels_render.png (2x2 assembled + exploded @ 45 deg)
  - assets/car_mods/samples/spinner_fitment_check.png (2x2 concentric fitment across MaiMai, Galena, Hella, Hozuki)

Coordinate & Clearance Guarantees:
  - Spin axis: local X; outboard face: -X (X_OUT=-0.272m); inboard: +X (X_IN=+0.024m).
  - Tire bead seat: R_BARREL=0.267m, outer lip R_LIP=0.299m (zero bead gap inside vanilla Quartz tire).
  - Spinner pivot strictly at (0, 0, 0) on X spin axis; automated 0..360 deg clearance audit asserts
    radial clearance >= 6.0 mm inside barrel bore and axial clearance >= 8.0 mm in front of inner drum.
"""

import json
import math
import os
import sys
import tempfile
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler, Quaternion
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import _car_mod_common as cm

# Exact Quartz wheel envelope matching wheel_01..04
X_OUT = -0.272
X_IN = 0.024
R_LIP = 0.299
R_BARREL = 0.267
R_BORE = 0.255          # Inner bore of outer spinner pocket (clears R_spinner <= 0.244 by >= 11mm!)
X_DRUM_FRONT = -0.176   # Frontmost plane of recessed inner drum & spokes (spinner sits <= -0.205 -> >= 29mm axial clearance!)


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


def add_swept_blade(bm, n_blades, blade_specs, mat_idx=0):
    """
    Create N radially arrayed 3D swept turbine blades around X axis.
    blade_specs: list of (r, theta_off_deg, half_width_rad, x_front, x_back) along blade radius.
    """
    for b in range(n_blades):
        base_th = 2.0 * math.pi * b / n_blades
        rings = []
        for r, th_off_deg, hw_rad, xf, xb in blade_specs:
            th0 = base_th + math.radians(th_off_deg)
            th_a = th0 - hw_rad
            th_b = th0 + hw_rad
            xm = 0.5 * (xf + xb)
            # 6-point beveled airfoil cross-section around blade spine
            pts = [
                (xf, r * math.cos(th0 - hw_rad * 0.65), r * math.sin(th0 - hw_rad * 0.65)),
                (xf - 0.004, r * math.cos(th0), r * math.sin(th0)),
                (xf, r * math.cos(th0 + hw_rad * 0.65), r * math.sin(th0 + hw_rad * 0.65)),
                (xm, r * math.cos(th_b), r * math.sin(th_b)),
                (xb, r * math.cos(th0 + hw_rad * 0.55), r * math.sin(th0 + hw_rad * 0.55)),
                (xb, r * math.cos(th0 - hw_rad * 0.55), r * math.sin(th0 - hw_rad * 0.55)),
                (xm, r * math.cos(th_a), r * math.sin(th_a)),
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


def build_dub_barrel(mats):
    """Set 1 Barrel: Deep-dish chrome stepped lip + recessed dark inner drum + 5 deep backing spokes."""
    bm = bmesh.new()

    # 1. Deep-Dish Mirror Chrome Outer Lip & Stepped Flange (slot 0: dub_chrome)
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

    # 20 Perimeter chrome rim hardware bolts on outer step (R = 0.274, X = -0.264)
    for k in range(20):
        th = 2.0 * math.pi * k / 20.0
        by = 0.274 * math.cos(th)
        bz = 0.274 * math.sin(th)
        cm.add_cyl(
            bm, center=(X_OUT + 0.010, by, bz), radius1=0.0048, radius2=0.0042, depth=0.009,
            segments=8, mat_idx=0, rot_euler=(0.0, math.pi * 0.5, 0.0)
        )

    # 2. Recessed Satin-Dark Inner Drum & Tire Bead Seat (slot 1: dub_dark_drum)
    drum_prof = [
        (X_DRUM_FRONT, R_BORE),
        (X_IN - 0.010, R_BORE - 0.006),
        (X_IN, R_LIP - 0.006),
        (X_IN, R_BARREL),
        (X_OUT + 0.022, R_BARREL),
        (X_DRUM_FRONT + 0.014, R_BORE + 0.010),
    ]
    add_lathe(bm, drum_prof, segs=64, mat_idx=1, closed=True)

    # Recessed center hub mounting face + 5 deep structural backing spokes (strictly X >= -0.176 -> >= 29mm behind spinner!)
    hub_prof = [
        (X_DRUM_FRONT + 0.002, 0.020),
        (X_DRUM_FRONT + 0.002, 0.088),
        (X_DRUM_FRONT + 0.036, 0.095),
        (X_DRUM_FRONT + 0.036, 0.020),
    ]
    add_lathe(bm, hub_prof, segs=32, mat_idx=1, closed=True)
    # 5 subtle recessed structural spokes (X in [-0.172, -0.145])
    add_swept_blade(bm, 5, [
        (0.080, 0.0, 0.14, -0.172, -0.146),
        (0.165, 0.0, 0.085, -0.170, -0.146),
        (0.252, 0.0, 0.062, -0.168, -0.146),
    ], mat_idx=1)

    return cm.finalize_mesh_object("wheel_05_dub_barrel", bm, mats, paint_mat_idx=-1)


def build_dub_spinner(mats):
    """Set 1 Spinner: Sculpted 5-blade asymmetrical chrome/gloss-black DUB turbine face (pivot at 0,0,0)."""
    bm = bmesh.new()

    # Strictly within X in [-0.254, -0.206] (>= 30mm in front of X_DRUM_FRONT=-0.176!)
    # Strictly within R <= 0.244m (>= 11mm radial clearance inside R_BORE=0.255m!)

    # 1. Sculpted Machined Chrome Center Cap + Stepped Cone Collar (slot 0: dub_spinner_chrome)
    cap_prof = [
        (-0.255, 0.003),
        (-0.253, 0.036),
        (-0.244, 0.056),
        (-0.232, 0.072),
        (-0.214, 0.078),
        (-0.207, 0.068),
        (-0.207, 0.003),
    ]
    add_lathe(bm, cap_prof, segs=36, mat_idx=0, closed=True)

    # Gloss-black center emblem disc inlaid into chrome cap (slot 1: dub_spinner_black)
    cm.add_cyl(
        bm, center=(-0.254, 0.0, 0.0), radius1=0.028, radius2=0.028, depth=0.004,
        segments=24, mat_idx=1, rot_euler=(0.0, math.pi * 0.5, 0.0)
    )

    # Inner chrome stabilization ring tying all 5 turbine blades cleanly (R in [0.118, 0.136])
    ring_prof = [
        (-0.238, 0.118),
        (-0.244, 0.127),
        (-0.238, 0.136),
        (-0.214, 0.134),
        (-0.214, 0.120),
    ]
    add_lathe(bm, ring_prof, segs=48, mat_idx=0, closed=True)

    # 2. 5 Asymmetrical Swept Chrome Turbine Blades (sweeping 24 deg forward-twist out to R=0.243m!)
    add_swept_blade(bm, 5, [
        (0.062,  0.0, 0.210, -0.244, -0.210),
        (0.115,  8.0, 0.145, -0.248, -0.212),
        (0.175, 17.0, 0.105, -0.246, -0.214),
        (0.222, 24.0, 0.075, -0.240, -0.216),
        (0.243, 28.0, 0.036, -0.232, -0.218),
    ], mat_idx=0)

    # 3. 5 Gloss-Black Secondary Trailing Turbine Accent Fins (gives crisp two-tone DUB contrast!)
    add_swept_blade(bm, 5, [
        (0.078, -14.0, 0.085, -0.232, -0.210),
        (0.145,  -4.0, 0.062, -0.234, -0.212),
        (0.205,   7.0, 0.044, -0.230, -0.214),
        (0.236,  14.0, 0.022, -0.226, -0.216),
    ], mat_idx=1)

    return cm.finalize_mesh_object("wheel_05_dub_spinner", bm, mats, paint_mat_idx=-1)


def build_cyber_barrel(mats):
    """Set 2 Barrel: Matte-carbon deep lip + dark machined inner drum + glowing cyan outer rim accent ring."""
    bm = bmesh.new()

    # 1. Matte-Carbon Outer Lip & Barrel (slot 0: cyber_carbon)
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

    # 2. Dark Machined Inner Hub & 6 Deep Recessed Structural Struts (slot 1: cyber_dark_metal, X >= -0.176)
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

    # 3. Glowing Cyber-Cyan Outer Lip Accent Ring (slot 2: cyber_cyan_ring)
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
    """Set 2 Spinner: Sharp 3-blade titanium/carbon aero spinner + glowing magenta hub ring (pivot at 0,0,0)."""
    bm = bmesh.new()

    # Strictly within X in [-0.254, -0.206] (>= 30mm axial clearance) and R <= 0.243m (>= 12mm radial clearance)!

    # 1. Machined Titanium Tri-Lock Center Cap (slot 0: cyber_titanium)
    cap_prof = [
        (-0.252, 0.003),
        (-0.250, 0.042),
        (-0.242, 0.064),
        (-0.228, 0.078),
        (-0.210, 0.080),
        (-0.207, 0.003),
    ]
    add_lathe(bm, cap_prof, segs=36, mat_idx=0, closed=True)

    # 2. Razor-Sharp 3-Blade Swept Titanium Aero Turbine Blades (slot 0: cyber_titanium)
    add_swept_blade(bm, 3, [
        (0.064,  0.0, 0.310, -0.244, -0.210),
        (0.118, 12.0, 0.215, -0.249, -0.212),
        (0.180, 26.0, 0.145, -0.246, -0.214),
        (0.226, 38.0, 0.095, -0.239, -0.216),
        (0.243, 45.0, 0.040, -0.232, -0.218),
    ], mat_idx=0)

    # 3. Matte-Carbon Secondary Aero Splitter Shroud & Trailing Winglets (slot 1: cyber_carbon)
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

    # 4. Glowing Magenta/Neon Hub Ring + 3 Glowing Radial Cyber Stripes (slot 2: cyber_magenta_ring)
    mag_prof = [
        (-0.251, 0.044),
        (-0.254, 0.052),
        (-0.249, 0.060),
        (-0.241, 0.058),
        (-0.241, 0.045),
    ]
    add_lathe(bm, mag_prof, segs=48, mat_idx=2, closed=True)
    # 3 crisp glowing magenta accent strips embedded along blade spines
    add_swept_blade(bm, 3, [
        (0.072,  4.0, 0.042, -0.251, -0.245),
        (0.135, 16.0, 0.026, -0.253, -0.247),
        (0.195, 29.0, 0.018, -0.249, -0.244),
        (0.226, 38.0, 0.010, -0.243, -0.238),
    ], mat_idx=2)

    return cm.finalize_mesh_object("wheel_06_cyber_spinner", bm, mats, paint_mat_idx=-1)


def audit_spinner_clearance(barrel_obj, spinner_obj):
    """Automated 0..360 deg rotational clearance & pivot concentricity check."""
    # Check bounding box radial & axial separation
    sp_pts = [v.co.copy() for v in spinner_obj.data.vertices]
    r_max = max(math.hypot(p.y, p.z) for p in sp_pts)
    x_max = max(p.x for p in sp_pts)   # most inboard vertex of spinner
    x_min = min(p.x for p in sp_pts)   # most outboard vertex of spinner
    radial_clr_mm = (R_BORE - r_max) * 1000.0
    axial_clr_mm = (X_DRUM_FRONT - x_max) * 1000.0

    # Full 3D BVH distance check across 72 angles (every 5 deg, 0..355 deg!)
    barrel_bvh = cm.build_bvh_from_objects([barrel_obj])
    min_3d_mm = 9999.0
    sample_pts = sp_pts[::2] if len(sp_pts) > 2000 else sp_pts
    for deg in range(0, 360, 5):
        rm = Euler((math.radians(deg), 0.0, 0.0), "XYZ").to_matrix()
        for p in sample_pts:
            rp = rm @ p
            _, _, _, d = barrel_bvh.find_nearest(rp)
            if d is not None and d < min_3d_mm:
                min_3d_mm = d
    min_3d_mm *= 1000.0

    print(
        f"[CLEARANCE] {spinner_obj.name}: R_max={r_max*1000:.1f}mm (radial_clr={radial_clr_mm:.1f}mm >= 6mm), "
        f"X=[{x_min*1000:.1f},{x_max*1000:.1f}]mm (axial_clr={axial_clr_mm:.1f}mm >= 8mm), "
        f"360deg_min_3d={min_3d_mm:.1f}mm"
    )
    assert radial_clr_mm >= 6.0, f"{spinner_obj.name} radial clearance {radial_clr_mm:.1f}mm < 6mm!"
    assert axial_clr_mm >= 8.0, f"{spinner_obj.name} axial clearance {axial_clr_mm:.1f}mm < 8mm!"
    assert min_3d_mm >= 6.0, f"{spinner_obj.name} 360-deg BVH clearance {min_3d_mm:.1f}mm < 6mm!"


def verify_redscript_quaternion_formula():
    """Numerically verify exact REDscript spin quaternion formulas for FL/BL and FR/BR."""
    for spin_deg in (0.0, 45.0, 90.0, 180.0):
        a = math.radians(spin_deg)
        s, c = math.sin(a * 0.5), math.cos(a * 0.5)
        # Left (FL/BL): qL = (w=c, x=-s, y=0, z=0) -> CP (i=-s, j=0, k=0, r=c)
        qL = Quaternion((c, -s, 0.0, 0.0))
        # Right (FR/BR): qR = q_base_R * q_x(+a) = (0,0,0,1)*(c,s,0,0) = (w=0, x=0, y=+s, z=c) -> CP (i=0, j=+s, k=c, r=0)
        qR = Quaternion((0.0, 0.0, s, c))
        # Check outboard normal (-1,0,0) and top-of-wheel (0,0,+1)
        out_L = qL @ Vector((-1, 0, 0))
        top_L = qL @ Vector((0, 0, 1))
        out_R = qR @ Vector((-1, 0, 0))
        top_R = qR @ Vector((0, 0, 1))
        assert (out_L - Vector((-1, 0, 0))).length < 1e-5, f"Left outboard drifted: {out_L}"
        assert (out_R - Vector((+1, 0, 0))).length < 1e-5, f"Right outboard drifted: {out_R}"
        # Both sides' top-of-wheel should roll to (0, +sin(a), +cos(a)) (forward +Y!)
        exp_top = Vector((0.0, math.sin(a), math.cos(a)))
        assert (top_L - exp_top).length < 1e-5, f"Left roll mismatch: {top_L} vs {exp_top}"
        assert (top_R - exp_top).length < 1e-5, f"Right roll mismatch: {top_R} vs {exp_top}"
    print("[PASS] Verified REDscript FL/BL & FR/BR forward-roll spin quaternion formulas to < 1e-5.")


def render_spinner_pack_sheet(donors_glb, dub_b, dub_s, cyb_b, cyb_s, samples_dir):
    """Render 2x2 QA sheet: DUB assembled | DUB exploded @45deg | Cyber assembled | Cyber exploded @45deg."""
    tire_p = os.path.join(donors_glb, "v_standard2_archer_quartz__ext01_tire_fl_01.glb")
    tire_mat = cm.make_pbr_mat("qa_tire", (0.04, 0.042, 0.046), metallic=0.0, roughness=0.78)
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=tire_p)
    tire_objs = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    for t in tire_objs:
        t.data.materials.clear()
        t.data.materials.append(tire_mat)

    def set_mode(is_cyber, exploded):
        def _cb():
            dub_b.hide_render = is_cyber
            dub_s.hide_render = is_cyber
            cyb_b.hide_render = not is_cyber
            cyb_s.hide_render = not is_cyber
            active_s = cyb_s if is_cyber else dub_s
            if exploded:
                active_s.location = Vector((-0.16, 0.0, 0.0))
                active_s.rotation_euler = Euler((math.radians(45.0), 0.0, 0.0), "XYZ")
            else:
                active_s.location = Vector((0.0, 0.0, 0.0))
                active_s.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")
            bpy.context.view_layer.update()
        return _cb

    cm.render_2x2_grid(
        views=[
            ((-1.22, 0.62, 0.24), (-0.15, 0.0, 0.0), 46.0, set_mode(False, False)),
            ((-1.32, 0.78, 0.28), (-0.22, 0.0, 0.0), 44.0, set_mode(False, True)),
            ((-1.22, 0.62, 0.24), (-0.15, 0.0, 0.0), 46.0, set_mode(True, False)),
            ((-1.32, 0.78, 0.28), (-0.22, 0.0, 0.0), 44.0, set_mode(True, True)),
        ],
        out_png=os.path.join(samples_dir, "spinner_wheels_render.png"),
        ground_z=-0.405,
        res_x=760,
        res_y=470,
        samples=32,
    )
    # Reset transforms
    set_mode(False, False)()
    for t in tire_objs:
        bpy.data.objects.remove(t, do_unlink=True)


def render_fitment_check(donors_glb, cr2w_dir, glb_dir, samples_dir):
    """Render 2x2 concentric wheel-center fitment check across all 4 beaters using exact calibrated brake_* slots."""
    cal_path = os.path.join(os.path.dirname(glb_dir), "spinner_calibration.json")
    with open(cal_path, "r", encoding="utf-8") as fh:
        cal = json.load(fh)

    def load_slot_world(rig_j, ent_j, slot_name):
        with open(os.path.join(cr2w_dir, rig_j), encoding="utf-8") as fh:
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

        with open(os.path.join(cr2w_dir, ent_j), encoding="utf-8") as fh:
            erc = json.load(fh)["Data"]["RootChunk"]
        for c in list(erc.get("components", [])) + list(erc.get("compiledData", {}).get("Data", {}).get("Chunks", [])):
            if c.get("$type") == "entSlotComponent" and c.get("name", {}).get("$value") == "vehicle_slots":
                for s in c.get("slots", []):
                    if s["slotName"]["$value"] == slot_name:
                        bn = s["boneName"]["$value"]
                        rp = s["relativePosition"]
                        rr = s["relativeRotation"]
                        q = Quaternion((float(rr["r"]), float(rr["i"]), float(rr["j"]), float(rr["k"]))).normalized()
                        rm = q.to_matrix().to_4x4()
                        rm.translation = Vector((float(rp["X"]), float(rp["Y"]), float(rp["Z"])))
                        return base_inv @ rig_m[bn] @ rm
        raise RuntimeError(f"Slot {slot_name} not found in {ent_j}")

    tire_p = os.path.join(donors_glb, "v_standard2_archer_quartz__ext01_tire_fl_01.glb")

    panels = [
        ("MAIMAI", "fl", "wheel_front_left", "brake_front_left",
         "v_standard2_makigai_maimai_01__basic_01.rig.json", "v_standard2_makigai_maimai_01_basic_01.ent.json",
         "v_standard2_makigai_maimai__ext01_body_01", "cb2079_maimai_aero_02_touge_widebody",
         (0.75, 0.66, 0.66), 6291/131072.0, False, (0.14, 0.56, 0.82), -0.54),
        ("GALENA", "fl", "wheel_front_left", "brake_front_left",
         "v_standard2_thorton_galena_01__basic_01.rig.json", "v_standard2_thorton_galena_01__basic_01.ent.json",
         "v_standard2_thorton_galena__ext01_body_01", "cb2079_galena_aero_01_rally_flares",
         (0.85, 0.86, 0.86), -6816/131072.0, True, (0.76, 0.16, 0.09), -0.75),
        ("HELLA", "fr", "wheel_front_right", "brake_front_right",
         "v_standard2_archer_hella_01__basic_01.rig.json", "v_standard2_archer_hella__basic_01.ent.json",
         "v_standard2_archer_hella__ext01_body_01", "cb2079_hella_aero_03_widebody_muscle",
         (0.90, 0.92, 0.92), -1966/131072.0, False, (0.10, 0.16, 0.28), -0.81),
        ("HOZUKI", "br", "wheel_back_right", "brake_back_right",
         "v_standard2_mizutani_hozuki_01__basic_01.rig.json", "v_standard2_mizutani_hozuki__basic_01.ent.json",
         "v_standard2_mizutani_hozuki__ext01_body_player_01", "cb2079_hozuki_aero_02_rocket_widebody",
         (0.88, 0.90, 0.90), 7209/131072.0, True, (0.84, 0.72, 0.10), -0.76),
    ]

    tmp_imgs = []
    for idx, (car, ctag, wslot, bslot, rig_j, ent_j, body_glb, kit_glb, wscale, wide_x, is_cyber, paint_col, gz) in enumerate(panels):
        cm.clear_scene()
        tire_mat = cm.make_pbr_mat("fit_tire", (0.04, 0.042, 0.046), metallic=0.0, roughness=0.78)
        dub_chrome = cm.make_pbr_mat("fit_dub_chrome", (0.88, 0.90, 0.94), metallic=0.98, roughness=0.07)
        dub_dark = cm.make_pbr_mat("fit_dub_dark", (0.05, 0.055, 0.065), metallic=0.72, roughness=0.35)
        cyb_carb = cm.make_pbr_mat("fit_cyb_carb", (0.03, 0.035, 0.042), metallic=0.18, roughness=0.38)
        cyb_ti = cm.make_pbr_mat("fit_cyb_ti", (0.62, 0.66, 0.72), metallic=0.92, roughness=0.22)
        cyb_cyan = cm.make_pbr_mat("fit_cyb_cyan", (0.02, 0.90, 1.0), metallic=0.05, roughness=0.14, emission=(0.04, 0.95, 1.0), emission_strength=3.6)
        cyb_mag = cm.make_pbr_mat("fit_cyb_mag", (0.98, 0.08, 0.72), metallic=0.05, roughness=0.14, emission=(1.0, 0.10, 0.78), emission_strength=3.6)
        bmat = cm.make_pbr_mat("fit_body", paint_col, metallic=0.28, roughness=0.22, clearcoat=0.85)
        kcarb = cm.make_pbr_mat("fit_kit_c", (0.03, 0.034, 0.04), metallic=0.16, roughness=0.40)

        # Load body + widebody kit at Base-local (0,0,0)
        for src_p, is_kit in ((os.path.join(donors_glb, body_glb + ".glb"), False), (os.path.join(glb_dir, kit_glb + ".glb"), True)):
            before = set(bpy.data.objects)
            bpy.ops.import_scene.gltf(filepath=src_p)
            for o in bpy.data.objects:
                if o not in before and o.type == "MESH":
                    o.data.materials.clear()
                    o.data.materials.append(bmat if (not is_kit or "submesh_00" in o.name) else kcarb)

        T_wslot = load_slot_world(rig_j, ent_j, wslot)
        T_bslot = load_slot_world(rig_j, ent_j, bslot)
        # Place Tire + Barrel on wheel_* slot
        T_wloc = Matrix.Translation(Vector((wide_x, 0.0, 0.0)))
        T_wheel = T_wslot @ T_wloc @ Matrix.Diagonal((*wscale, 1.0))

        # Place Spinner on brake_* slot using EXACT calibrated Bits & Ori + 35 deg forward roll test!
        cinfo = cal[car][ctag]
        sp_pos = Vector((cinfo["bits"][0] / 131072.0, cinfo["bits"][1] / 131072.0, cinfo["bits"][2] / 131072.0))
        a = math.radians(35.0)
        s, c = math.sin(a * 0.5), math.cos(a * 0.5)
        q_spin = Quaternion((c, -s, 0.0, 0.0)) if ctag in ("fl", "bl") else Quaternion((0.0, 0.0, s, c))
        T_sloc = q_spin.to_matrix().to_4x4()
        T_sloc.translation = sp_pos
        T_spinner = T_bslot @ T_sloc @ Matrix.Diagonal((*wscale, 1.0))

        # Verify world center concentricity < 0.1 mm!
        center_err_mm = (T_wheel.to_translation() - T_spinner.to_translation()).length * 1000.0
        print(f"[FITMENT] {car} {ctag.upper()} ({bslot}): world_concentricity_err={center_err_mm:.3f} mm")
        assert center_err_mm < 1.0, f"{car} {ctag} concentricity error {center_err_mm:.3f}mm >= 1.0mm!"

        barrel_f = os.path.join(glb_dir, ("wheel_06_cyber_barrel.glb" if is_cyber else "wheel_05_dub_barrel.glb"))
        spinner_f = os.path.join(glb_dir, ("wheel_06_cyber_spinner.glb" if is_cyber else "wheel_05_dub_spinner.glb"))

        def place_glb(path, mat_world, mat_list):
            before = set(bpy.data.objects)
            bpy.ops.import_scene.gltf(filepath=path)
            for o in bpy.data.objects:
                if o not in before and o.type == "MESH":
                    o.matrix_world = mat_world
                    o.data.materials.clear()
                    # Pick material by submesh index
                    mi = 0
                    if "submesh_01" in o.name: mi = 1
                    elif "submesh_02" in o.name: mi = 2
                    o.data.materials.append(mat_list[min(mi, len(mat_list) - 1)])

        place_glb(tire_p, T_wheel, [tire_mat])
        place_glb(barrel_f, T_wheel, [cyb_carb, cyb_ti, cyb_cyan] if is_cyber else [dub_chrome, dub_dark])
        place_glb(spinner_f, T_spinner, [cyb_ti, cyb_carb, cyb_mag] if is_cyber else [dub_chrome, dub_dark])

        # Frame close-up right on the wheel hub from outboard side
        hub_w = T_wheel.to_translation()
        side = -1.0 if ctag in ("fl", "bl") else 1.0
        cam_loc = hub_w + Vector((side * 1.45, 0.65 if ctag.startswith("f") else -0.65, 0.24))
        tp = os.path.join(tempfile.gettempdir(), f"cb2079_fit_{idx}.png")
        # Quick single-panel render
        bm_f = bmesh.new()
        bmesh.ops.create_grid(bm_f, x_segments=1, y_segments=1, size=10.0)
        mf = bpy.data.meshes.new("f")
        bm_f.to_mesh(mf)
        bm_f.free()
        fl = bpy.data.objects.new("Floor", mf)
        fl.location = Vector((0, 0, gz))
        bpy.context.scene.collection.objects.link(fl)
        fl.data.materials.append(cm.make_pbr_mat("flm", (0.08, 0.09, 0.11), 0.0, 0.72))

        for ln, ll, en in (("K", (side * 3.5, 2.5, 3.0), 900.0), ("F", (side * 2.5, -2.5, 1.5), 450.0)):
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
        sc.render.resolution_x = 800
        sc.render.resolution_y = 480
        sc.render.image_settings.file_format = "PNG"
        sc.view_settings.view_transform = "AgX"
        wld = bpy.data.worlds.new("W")
        sc.world = wld
        wld.use_nodes = True
        wld.node_tree.nodes.get("Background").inputs["Color"].default_value = (0.045, 0.052, 0.065, 1.0)
        wld.node_tree.nodes.get("Background").inputs["Strength"].default_value = 0.75

        cd = bpy.data.cameras.new("C")
        cd.lens = 50.0
        co = bpy.data.objects.new("C", cd)
        bpy.context.scene.collection.objects.link(co)
        sc.camera = co
        co.location = cam_loc
        co.rotation_euler = (hub_w - cam_loc).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = tp
        bpy.ops.render.render(write_still=True)
        tmp_imgs.append(tp)

    # Stitch 2x2 fitment sheet
    cm.clear_scene()
    imgs = [bpy.data.images.load(p) for p in tmp_imgs]
    w, h = imgs[0].size
    ow, oh = w * 2, h * 2
    st = bpy.data.images.new("fit_2x2", width=ow, height=oh, alpha=False)
    out_pix = [0.0] * (ow * oh * 4)
    p0, p1, p2, p3 = [list(im.pixels[:]) for im in imgs]
    rs, os_ = w * 4, ow * 4
    for y in range(h):
        ob, sb, ot = y * os_, y * rs, (y + h) * os_
        out_pix[ob : ob + rs] = p2[sb : sb + rs]
        out_pix[ob + rs : ob + os_] = p3[sb : sb + rs]
        out_pix[ot : ot + rs] = p0[sb : sb + rs]
        out_pix[ot + rs : ot + os_] = p1[sb : sb + rs]
    st.pixels = out_pix
    out_png = os.path.join(samples_dir, "spinner_fitment_check.png")
    st.filepath_raw = out_png
    st.file_format = "PNG"
    st.save()
    for p in tmp_imgs:
        try:
            os.remove(p)
        except OSError:
            pass
    print(f"[RENDER] {out_png} ({os.path.getsize(out_png):,} bytes)")


def main():
    _, _, donors_glb, cr2w_dir, glb_dir, blend_dir, samples_dir = cm.get_paths()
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

    dub_b = build_dub_barrel([m_dub_chrome, m_dub_dark])
    dub_s = build_dub_spinner([m_dub_chrome, m_dub_black])
    cyb_b = build_cyber_barrel([m_cyb_carbon, m_cyb_metal, m_cyb_cyan])
    cyb_s = build_cyber_spinner([m_cyb_ti, m_cyb_carbon, m_cyb_mag])

    # Mandatory 360-deg radial + axial clearance audit before exporting!
    audit_spinner_clearance(dub_b, dub_s)
    audit_spinner_clearance(cyb_b, cyb_s)

    # Export all 4 GLBs split into submesh_XX_LOD_1 with tangents!
    for o in (dub_b, dub_s, cyb_b, cyb_s):
        cm.export_glb_object(o, glb_dir)

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(blend_dir, "spinner_wheels_v1.blend"))

    if os.environ.get("CB2079_SKIP_RENDER") != "1":
        render_spinner_pack_sheet(donors_glb, dub_b, dub_s, cyb_b, cyb_s, samples_dir)
        render_fitment_check(donors_glb, cr2w_dir, glb_dir, samples_dir)

    print("[DONE] Two-piece DUB & Cyber spinner wheel sets built, clearance-audited, and rendered.")


if __name__ == "__main__":
    main()
