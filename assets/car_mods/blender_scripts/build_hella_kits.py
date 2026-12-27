"""
Cyberpunk 2079 (Patch 2.51) — Slot 3: Archer Hella EC-D (Heavy Pursuit Cruiser / Muscle Widebody)
Generates:
  - %TEMP%/cb2079_blender_work/glb/cb2079_hella_aero_01_interceptor.glb
  - %TEMP%/cb2079_blender_work/glb/cb2079_hella_aero_03_widebody_muscle.glb
  - %TEMP%/cb2079_blender_work/glb/cb2079_hella_spoiler_01_louvers_lip.glb
  - %TEMP%/cb2079_blender_work/glb/cb2079_hella_spoiler_02_gt_wing.glb
  - assets/car_mods/samples/hella_muscle_pursuit_turnaround.png (< 2 MB)
  - assets/car_mods/samples/hella_muscle_pursuit_clearance.png (< 2 MB)

Exact Base-local measurements from v_standard2_archer_hella_01__basic_01.rig:
  - FL/BL wheel hubs: (-0.825, +1.685, -0.440) / (-0.825, -1.685, -0.440)
  - Body bounds: X=[-1.062,+1.062], Y=[-2.895,+2.780], Z=[-0.628,+0.656]
  - Hood bounds: X=[-0.866,+0.866], Y=[+1.332,+2.577], Z=[+0.038,+0.192]
  - Trunk bounds: X=[-0.708,+0.708], Y=[-2.820,-1.580], Z=[-0.040,+0.369]
  - Quartz wheel scale=(0.94, 1.04, 1.04), widebody spacer pos.x=-0.015m (Bits=-1966)
"""

import math
import os
import sys
import bpy
import bmesh
from mathutils import Vector, Euler

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import _car_mod_common as cm


def build_hella_interceptor(mats):
    """Heavy pursuit push-bar with wrap-around brush guards, twin LED strobes, and pursuit chin splitter."""
    bm = bmesh.new()
    # Front bumper nose at Y=+2.78, Z in [-0.52, +0.08]
    # 1. Dual Heavy Vertical A-Frame Ramming Uprights (slot 0 matte steel)
    for side in (-1.0, 1.0):
        ux = side * 0.42
        # Angled steel upright beam
        cm.add_box(bm, center=(ux, 2.86, -0.18), size=(0.068, 0.115, 0.56), mat_idx=0, rot_euler=(math.radians(-6.0), 0.0, 0.0), bevel=0.008, bevel_segs=2)
        # Heavy rubberized push-bumper front face pad
        cm.add_box(bm, center=(ux, 2.925, -0.18), size=(0.052, 0.028, 0.50), mat_idx=0, rot_euler=(math.radians(-6.0), 0.0, 0.0), bevel=0.005, bevel_segs=1)
        # Rear frame-rail mounting gusset brackets anchoring into bumper
        cm.add_box(bm, center=(ux, 2.74, -0.34), size=(0.085, 0.24, 0.085), mat_idx=1, bevel=0.004, bevel_segs=1)
        cm.add_box(bm, center=(ux, 2.75, -0.04), size=(0.085, 0.22, 0.075), mat_idx=1, bevel=0.004, bevel_segs=1)
        # Heavy forged front recovery tow hook
        cm.add_box(bm, center=(ux, 2.88, -0.45), size=(0.042, 0.11, 0.042), mat_idx=1, bevel=0.005, bevel_segs=1)

    # 2. Twin Horizontal Tubular Steel Crossbars + Wrap-Around Headlight Brush Guards
    for bz, by in ((0.03, 2.85), (-0.19, 2.88), (-0.40, 2.86)):
        cm.add_cyl(
            bm, center=(0.0, by, bz), radius1=0.026, radius2=0.026, depth=0.88,
            segments=16, mat_idx=0, rot_euler=(0.0, math.pi * 0.5, 0.0)
        )
    # Outer wrap-around headlight brush guard hoops spanning X in [±0.42 .. ±0.96]
    for side in (-1.0, 1.0):
        for bz, by in ((0.02, 2.81), (-0.20, 2.84)):
            cm.add_cyl(
                bm, center=(side * 0.69, by - 0.03, bz), radius1=0.020, radius2=0.020, depth=0.56,
                segments=14, mat_idx=0, rot_euler=(0.0, math.pi * 0.5, side * math.radians(-12.0))
            )
        # Outer vertical guard stanchion
        cm.add_cyl(bm, center=(side * 0.95, 2.73, -0.09), radius1=0.020, radius2=0.020, depth=0.26, segments=14, mat_idx=0)
        cm.add_cyl(bm, center=(side * 0.95, 2.66, -0.09), radius1=0.018, radius2=0.018, depth=0.14, segments=12, mat_idx=0, rot_euler=(math.pi * 0.5, 0.0, 0.0))

    # 3. Twin Pursuit LED Grille Strobe Pods (Cyan left / Red right — slots 2 & 3)
    cm.add_box(bm, center=(-0.22, 2.885, 0.03), size=(0.155, 0.042, 0.034), mat_idx=1, bevel=0.003, bevel_segs=1)
    cm.add_box(bm, center=(-0.22, 2.908, 0.03), size=(0.135, 0.012, 0.022), mat_idx=2)
    cm.add_box(bm, center=( 0.22, 2.885, 0.03), size=(0.155, 0.042, 0.034), mat_idx=1, bevel=0.003, bevel_segs=1)
    cm.add_box(bm, center=( 0.22, 2.908, 0.03), size=(0.135, 0.012, 0.022), mat_idx=3)

    # 4. Pursuit Lower Chin Splitter Blade (hugging bottom of bumper_f_01)
    cm.add_box(bm, center=(0.0, 2.66, -0.505), size=(1.94, 0.26, 0.026), mat_idx=0, bevel=0.006, bevel_segs=2)

    return cm.finalize_mesh_object("cb2079_hella_aero_01_interceptor", bm, mats, paint_mat_idx=-1)


def build_hella_widebody_muscle(bvh, mats):
    """Muscle widebody flares (+75mm), vented cowl hood scoop, side skirts, twin side-exit exhausts, rear diffuser."""
    bm = bmesh.new()

    # 1. Smooth Widebody Muscle Overfenders (slot 0 CrystalCoat paint)
    # FL hub=(-0.825, 1.685, -0.440), fender_top_Z=+0.166, side_X=1.043
    # r_in=0.472, r_out=0.538, z_ell=1.03, zc=-0.390 -> top=+0.164 (< +0.166!)
    cm.add_raycast_overfender(
        bm, bvh, yc=1.685, zc=-0.390, r_in=0.472, r_out=0.538, z_ell=1.03,
        flare_w=0.088, body_x_fallback=1.042,
        theta_start_deg=-8.0, theta_end_deg=188.0, n_steps=36,
        style="muscle", mat_paint=0, mat_rivet=2, rivet_count=0, tuck_in=0.034
    )
    # Rear hub=(-0.825, -1.685, -0.440), quarter top Z=+0.409 -> wide haunch!
    cm.add_raycast_overfender(
        bm, bvh, yc=-1.685, zc=-0.390, r_in=0.472, r_out=0.555, z_ell=1.04,
        flare_w=0.092, body_x_fallback=1.058,
        theta_start_deg=-8.0, theta_end_deg=188.0, n_steps=36,
        style="muscle", mat_paint=0, mat_rivet=2, rivet_count=0, tuck_in=0.034
    )

    # 2. Muscle Cowl Induction Hood Scoop (hugging forward-sloping hood_01 top cleanly)
    cm.add_box(
        bm, center=(0.0, 1.92, 0.168), size=(0.64, 0.88, 0.095),
        mat_idx=0, rot_euler=(math.radians(-4.2), 0.0, 0.0), bevel=0.022, bevel_segs=2
    )
    # Recessed twin intake nostrils + matte carbon center splitter vent (slot 1)
    cm.add_box(bm, center=(0.0, 2.345, 0.140), size=(0.54, 0.045, 0.054), mat_idx=1, bevel=0.004, bevel_segs=1)
    cm.add_box(bm, center=(0.0, 2.358, 0.140), size=(0.028, 0.055, 0.056), mat_idx=0)
    # Brushed metal hood pins at front corners of hood
    for sx in (-0.54, 0.54):
        cm.add_cyl(bm, center=(sx, 2.44, 0.115), radius1=0.024, radius2=0.024, depth=0.008, segments=14, mat_idx=2)

    # 3. Muscle Side Rocker Skirts + Twin Side-Exit Exhaust Pipes (both sides!)
    for side in (-1.0, 1.0):
        # Painted skirt fairing
        cm.add_box(bm, center=(side * 1.075, 0.0, -0.535), size=(0.105, 2.36, 0.125), mat_idx=0, bevel=0.012, bevel_segs=2)
        # Carbon lower aero sill blade
        cm.add_box(bm, center=(side * 1.110, 0.0, -0.602), size=(0.135, 2.40, 0.024), mat_idx=1, bevel=0.004, bevel_segs=1)
        # Twin angled side-exit slash-cut chrome/titanium muscle exhausts ahead of rear wheels!
        for ey in (-0.96, -1.07):
            cm.add_hollow_pipe(
                bm,
                p0=(side * 0.96, ey + 0.05, -0.565),
                p1=(side * 1.155, ey - 0.04, -0.565),
                r_out=0.042, r_in=0.035, segments=16, mat_idx=2, slash_angle=math.radians(20.0)
            )

    # 4. Aggressive 4-Fin Muscle Rear Valance Diffuser (hugging bumper_b_01 bottom)
    cm.add_box(bm, center=(0.0, -2.78, -0.455), size=(1.86, 0.26, 0.120), mat_idx=1, bevel=0.008, bevel_segs=2)
    for fx in (-0.64, -0.26, 0.26, 0.64):
        cm.add_box(bm, center=(fx, -2.81, -0.485), size=(0.022, 0.28, 0.130), mat_idx=1, bevel=0.003, bevel_segs=1)

    return cm.finalize_mesh_object("cb2079_hella_aero_03_widebody_muscle", bm, mats, paint_mat_idx=0)


def build_hella_louvers_lip(mats):
    """6-slat matte carbon rear fastback window louvers + CrystalCoat-painted NASCAR trunk ducktail lip."""
    bm = bmesh.new()

    # 1. CrystalCoat-Painted NASCAR / Muscle Trunk Ducktail Lip (trunk Y=-2.82, Z=+0.32..+0.37)
    # Negative X rotation tilts leading edge (+Y) down onto trunk deck and sweeps trailing edge (-Y) UP!
    cm.add_box(
        bm, center=(0.0, -2.75, 0.365), size=(1.68, 0.175, 0.095),
        mat_idx=0, rot_euler=(math.radians(-32.0), 0.0, 0.0), bevel=0.012, bevel_segs=2
    )
    # Matte carbon contrast gurney edge
    cm.add_box(
        bm, center=(0.0, -2.815, 0.422), size=(1.62, 0.025, 0.032),
        mat_idx=1, rot_euler=(math.radians(-38.0), 0.0, 0.0), bevel=0.003, bevel_segs=1
    )

    # 2. 6-Slat Rear Window Louvers spanning Hella rear glass (Y from -1.38 to -1.96, Z from 0.63 down to 0.38)
    n_slats = 6
    for i in range(n_slats):
        t = i / (n_slats - 1)
        sy = -1.39 - t * 0.56
        sz = 0.625 - t * 0.245
        sw = 1.24 + t * 0.14
        cm.add_box(
            bm, center=(0.0, sy, sz), size=(sw, 0.110, 0.016),
            mat_idx=1, rot_euler=(math.radians(-6.0), 0.0, 0.0), bevel=0.003, bevel_segs=1
        )
    # Side mounting rails & center spine tightened onto rear glass border
    for side in (-1.0, 1.0):
        cm.add_box(
            bm, center=(side * 0.625, -1.67, 0.490), size=(0.036, 0.64, 0.044),
            mat_idx=1, rot_euler=(math.radians(23.5), 0.0, side * math.radians(-6.0)), bevel=0.004, bevel_segs=1
        )
    cm.add_box(
        bm, center=(0.0, -1.67, 0.496), size=(0.024, 0.62, 0.036),
        mat_idx=1, rot_euler=(math.radians(23.5), 0.0, 0.0), bevel=0.003, bevel_segs=1
    )

    return cm.finalize_mesh_object("cb2079_hella_spoiler_01_louvers_lip", bm, [mats[0], mats[1]], paint_mat_idx=0)


def build_hella_gt_wing(mats):
    """Wide Trans-Am / Pursuit carbon GT wing mounted on Hella's long rear trunk deck."""
    bm = bmesh.new()
    cm.add_gt_wing(
        bm,
        y_center=-2.56, z_wing=0.72, span=1.94, chord=0.31, camber_z=0.028,
        upright_x=0.58, upright_y_bot=-2.42, upright_z_bot=0.29,
        endplate_h=0.24, endplate_len=0.42,
        mat_carbon=0, mat_metal=1, chassis_mount=False
    )
    return cm.finalize_mesh_object("cb2079_hella_spoiler_02_gt_wing", bm, [mats[1], mats[2]], paint_mat_idx=-1)


def main():
    _, _, donors_glb, cr2w_dir, glb_dir, blend_dir, samples_dir = cm.get_paths()
    cm.clear_scene()

    _, rel = cm.load_rig_base_rel(cr2w_dir, "v_standard2_archer_hella_01__basic_01.rig.json")

    mat_paint = cm.make_pbr_mat("hella_paint", (0.10, 0.14, 0.22), metallic=0.35, roughness=0.22, clearcoat=0.85)
    mat_carbon = cm.make_pbr_mat("hella_carbon", (0.030, 0.033, 0.038), metallic=0.16, roughness=0.40)
    mat_metal = cm.make_pbr_mat("hella_metal", (0.64, 0.66, 0.70), metallic=0.92, roughness=0.20)
    mat_cyan = cm.make_pbr_mat("hella_strobe_cyan", (0.02, 0.85, 1.0), metallic=0.0, roughness=0.12, emission=(0.05, 0.90, 1.0), emission_strength=4.0)
    mat_red = cm.make_pbr_mat("hella_strobe_red", (1.0, 0.04, 0.06), metallic=0.0, roughness=0.12, emission=(1.0, 0.06, 0.08), emission_strength=4.0)
    mat_donor_trim = cm.make_pbr_mat("hella_donor_trim", (0.08, 0.09, 0.10), metallic=0.18, roughness=0.52)

    donor_specs = [
        ("v_standard2_archer_hella__ext01_body_01", "Base", "body"),
        ("v_standard2_archer_hella__ext01_bumper_f_01", "bumper_front_b", "trim"),
        ("v_standard2_archer_hella__ext01_bumper_b_01", "bumper_back_b", "trim"),
        ("v_standard2_archer_hella__ext01_hood_01", "hood_a", "body"),
        ("v_standard2_archer_hella__ext01_trunk_01", "trunk_a", "body"),
        ("v_standard2_archer_hella__ext01_door_fl_01", "door_front_left_a", "body"),
        ("v_standard2_archer_hella__ext01_door_fr_01", "door_front_right_a", "body"),
        ("v_standard2_archer_hella__ext01_door_bl_01", "door_back_left_a", "body"),
        ("v_standard2_archer_hella__ext01_door_br_01", "door_back_right_a", "body"),
    ]
    donor_objs = cm.import_donor_parts(donors_glb, rel, donor_specs, mat_paint, mat_donor_trim)
    body_bvh = cm.build_bvh_from_objects(donor_objs)

    obj_int = build_hella_interceptor([mat_carbon, mat_metal, mat_cyan, mat_red])
    obj_wide = build_hella_widebody_muscle(body_bvh, [mat_paint, mat_carbon, mat_metal])
    obj_louver = build_hella_louvers_lip([mat_paint, mat_carbon])
    obj_gt = build_hella_gt_wing([mat_paint, mat_carbon, mat_metal])

    for o in (obj_int, obj_wide, obj_louver, obj_gt):
        cm.export_glb_object(o, glb_dir)

    # Preview wheels (Deep-Dish Mesh wheel_02_mesh at true Quartz-to-Hella radius scale)
    w_scale = (0.94, 1.04, 1.04)
    w_posx = -0.015
    wheels = cm.place_preview_wheels(donors_glb, glb_dir, "wheel_02_mesh", rel, w_scale, w_posx)
    fl_hub = rel["wheel_front_left"]
    worst_mm = cm.audit_wheel_clearance(wheels["FL"], obj_wide, fl_hub, w_scale, w_posx)
    assert worst_mm >= 10.0, f"Hella wheel clearance failed gate: {worst_mm:.1f} mm < 10.0 mm!"
    print(f"[PASS] Hella wheel clearance gate: worst={worst_mm:.1f} mm (>= 10.0 mm)")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(blend_dir, "hella_muscle_pursuit_v1.blend"))

    ground_z = -0.812
    # 1. 4-angle Turnaround (Interceptor Push-bar + Muscle Widebody + Louvers/Lip)
    obj_int.hide_render = False
    obj_wide.hide_render = False
    obj_louver.hide_render = False
    obj_gt.hide_render = True
    cm.render_2x2_grid(
        views=[
            ((0.0, 6.4, 0.15), (0.0, 0.2, -0.05), 44.0, None),
            ((-4.6, 4.8, 1.05), (0.0, 0.0, -0.05), 42.0, None),
            ((-7.6, 0.0, 0.25), (0.0, 0.0, -0.05), 44.0, None),
            ((0.0, -6.5, 0.35), (0.0, -0.2, 0.05), 44.0, None),
        ],
        out_png=os.path.join(samples_dir, "hella_muscle_pursuit_turnaround.png"),
        ground_z=ground_z,
    )

    # 2. Clearance + Rear Louvers / GT Wing QA
    def pose_fl(steer_deg, bump_m):
        def _cb():
            for o in wheels["FL"]:
                o.rotation_euler = Euler((0.0, 0.0, math.radians(steer_deg)), "XYZ")
                o.location = fl_hub + Vector((w_posx, 0.0, bump_m))
            bpy.context.view_layer.update()
        return _cb

    def show_wing(show_gt):
        def _cb():
            pose_fl(0.0, 0.0)()
            obj_louver.hide_render = show_gt
            obj_gt.hide_render = not show_gt
        return _cb

    cm.render_2x2_grid(
        views=[
            ((-2.45, 2.75, -0.10), (-0.95, 1.68, -0.35), 46.0, pose_fl(30.0, 0.10)),
            ((-2.45, 0.85, -0.10), (-0.95, 1.68, -0.35), 46.0, pose_fl(-30.0, 0.10)),
            ((-3.6, -4.4, 1.15), (0.0, -1.6, 0.10), 42.0, show_wing(False)),
            ((-3.6, -4.4, 1.15), (0.0, -1.6, 0.15), 42.0, show_wing(True)),
        ],
        out_png=os.path.join(samples_dir, "hella_muscle_pursuit_clearance.png"),
        ground_z=ground_z,
    )
    print("[DONE] Archer Hella EC-D pursuit & muscle kits built, audited, and rendered.")


if __name__ == "__main__":
    main()
