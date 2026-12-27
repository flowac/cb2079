"""
Cyberpunk 2079 (Patch 2.51) — Slot 4: Mizutani Hozuki (JDM Rocket Bunny Touge Drift Tuner)
Generates:
  - %TEMP%/cb2079_blender_work/glb/cb2079_hozuki_aero_02_rocket_widebody.glb
  - %TEMP%/cb2079_blender_work/glb/cb2079_hozuki_spoiler_01_ducktail.glb
  - %TEMP%/cb2079_blender_work/glb/cb2079_hozuki_spoiler_03_chassis_gt.glb
  - assets/car_mods/samples/hozuki_rocket_widebody_turnaround.png (< 2 MB)
  - assets/car_mods/samples/hozuki_rocket_widebody_clearance.png (< 2 MB)

Exact Base-local measurements from v_standard2_mizutani_hozuki_01__basic_01.rig:
  - FL/BL wheel hubs: (-0.820, +1.430, -0.400) / (-0.820, -1.430, -0.400)
  - Body bounds: X=[-0.975,+0.975], Y=[-2.186,+2.416], Z=[-0.628,+0.701]
  - Front fender top Z=+0.210, Rear quarter top Z=+0.445, Roof Z_max=+0.701
  - Trunk A (rear glass/hatch): Y=[-2.085,-1.171], Z=[+0.208,+0.655]
  - Trunk B (rear tail panel):  Y=[-2.202,-2.009], Z=[-0.110,+0.217]
  - Quartz wheel scale=(0.90, 1.02, 1.02), widebody spacer pos.x=+0.055m (Bits=+7209)
"""

import math
import os
import sys
import bpy
import bmesh
from mathutils import Vector, Euler

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import _car_mod_common as cm


def build_hozuki_rocket_widebody(bvh, mats):
    """Rocket Bunny / Pandem riveted JDM widebody (+75mm), deep drift chin splitter, canards, skirts, 5-fin diffuser & JDM blast-pipes."""
    bm = bmesh.new()

    # 1. Riveted Rocket Bunny Front & Rear Overfenders (slot 0 CrystalCoat paint, slot 2 titanium rivets)
    # FL hub=(-0.820, 1.430, -0.400), fender_top_Z=+0.210 -> r_in=0.442, r_out=0.522, zc=-0.352 -> top=+0.186 (< +0.210!)
    cm.add_raycast_overfender(
        bm, bvh, yc=1.430, zc=-0.352, r_in=0.442, r_out=0.522, z_ell=1.03,
        flare_w=0.075, body_x_fallback=0.935,
        theta_start_deg=-10.0, theta_end_deg=190.0, n_steps=36,
        style="riveted", mat_paint=0, mat_rivet=2, rivet_count=9, tuck_in=0.032
    )
    # BL hub=(-0.820, -1.430, -0.400), rear quarter top Z=+0.445 -> aggressive Pandem haunch!
    cm.add_raycast_overfender(
        bm, bvh, yc=-1.430, zc=-0.352, r_in=0.442, r_out=0.542, z_ell=1.04,
        flare_w=0.088, body_x_fallback=0.945,
        theta_start_deg=-10.0, theta_end_deg=190.0, n_steps=36,
        style="riveted", mat_paint=0, mat_rivet=2, rivet_count=10, tuck_in=0.032
    )

    # 2. Deep JDM Drift Front Chin Splitter + End-Fences + Tie-Rods + Stacked Double Dive-Plane Canards
    # Anchored cleanly onto bumper_f_player_01 bottom & cheeks!
    cm.add_box(bm, center=(0.0, 2.24, -0.485), size=(1.94, 0.34, 0.026), mat_idx=1, bevel=0.006, bevel_segs=2)
    for side in (-1.0, 1.0):
        # Vertical splitter end-fence winglets
        cm.add_box(bm, center=(side * 0.97, 2.18, -0.425), size=(0.016, 0.30, 0.130), mat_idx=1, bevel=0.003, bevel_segs=1)
        # Titanium front splitter support tie-rods
        cm.add_cyl(
            bm, center=(side * 0.42, 2.33, -0.395), radius1=0.007, radius2=0.007, depth=0.20,
            segments=10, mat_idx=2, rot_euler=(math.radians(-22.0), 0.0, 0.0)
        )
        # Stacked double JDM dive-plane canards bolted into front bumper corners
        for cz, cw in ((-0.34, 0.125), (-0.23, 0.105)):
            cm.add_box(
                bm, center=(side * 0.925, 2.08, cz), size=(cw, 0.25, 0.014),
                mat_idx=1, rot_euler=(math.radians(16.0), side * math.radians(-14.0), side * math.radians(-12.0)),
                bevel=0.003, bevel_segs=1
            )

    # 3. Stepped JDM Drift Side Skirt Blades + Rear Shark-Fin Winglets (flush with lower rocker Z=-0.45)
    for side in (-1.0, 1.0):
        cm.add_box(bm, center=(side * 1.015, 0.0, -0.485), size=(0.175, 1.98, 0.026), mat_idx=1, bevel=0.005, bevel_segs=2)
        # Rear upward shark-fin aero blade ahead of rear overfender
        cm.add_box(
            bm, center=(side * 1.075, -0.84, -0.405), size=(0.018, 0.28, 0.165),
            mat_idx=1, rot_euler=(math.radians(-10.0), 0.0, 0.0), bevel=0.003, bevel_segs=1
        )
        # Front fender aero-exit gill louver trim behind FL/FR wheel
        cm.add_box(bm, center=(side * 0.990, 0.91, -0.32), size=(0.036, 0.085, 0.28), mat_idx=1, bevel=0.004, bevel_segs=1)

    # 4. Aggressive 5-Fin JDM Rear Diffuser + Angled Twin Titanium "Blast-Pipe" Exhausts (flush with bumper_b_player_01)
    cm.add_box(bm, center=(0.0, -2.07, -0.455), size=(1.80, 0.32, 0.135), mat_idx=1, bevel=0.008, bevel_segs=2)
    for fx in (-0.68, -0.34, 0.0, 0.34, 0.68):
        cm.add_box(
            bm, center=(fx, -2.11, -0.485), size=(0.020, 0.34, 0.150),
            mat_idx=1, rot_euler=(math.radians(8.0), 0.0, 0.0), bevel=0.003, bevel_segs=1
        )
    # Rear bumper corner aero spats
    for side in (-1.0, 1.0):
        cm.add_box(bm, center=(side * 0.95, -1.96, -0.465), size=(0.14, 0.32, 0.095), mat_idx=1, bevel=0.006, bevel_segs=1)
    # Iconic JDM angled upturned twin titanium blast-pipes on right-rear & left-rear
    for side in (-1.0, 1.0):
        for off_x in (-0.055, 0.055):
            bx = side * 0.50 + off_x
            cm.add_hollow_pipe(
                bm,
                p0=(bx, -1.90, -0.445),
                p1=(bx + side * 0.04, -2.28, -0.375),
                r_out=0.044, r_in=0.037, segments=18, mat_idx=2, slash_angle=math.radians(22.0)
            )

    return cm.finalize_mesh_object("cb2079_hozuki_aero_02_rocket_widebody", bm, mats, paint_mat_idx=0)


def build_hozuki_ducktail(mats):
    """Swept Rocket Bunny riveted JDM ducktail rear spoiler hugging the Hozuki tail."""
    bm = bmesh.new()
    # Hozuki trunk_a/b meet around Y=-2.08..-2.18, Z=+0.215
    # Negative X rotation seats front (+Y) onto tail deck and sweeps trailing edge (-Y) UP!
    cm.add_box(
        bm, center=(0.0, -2.08, 0.275), size=(1.56, 0.24, 0.088),
        mat_idx=0, rot_euler=(math.radians(-34.0), 0.0, 0.0), bevel=0.014, bevel_segs=2
    )
    # Wrap-around quarter-panel ducktail extensions
    for side in (-1.0, 1.0):
        cm.add_box(
            bm, center=(side * 0.80, -2.01, 0.268), size=(0.16, 0.22, 0.075),
            mat_idx=0, rot_euler=(math.radians(-26.0), 0.0, side * math.radians(18.0)), bevel=0.010, bevel_segs=2
        )
    # Matte carbon contrast gurney lip
    cm.add_box(
        bm, center=(0.0, -2.175, 0.355), size=(1.50, 0.028, 0.036),
        mat_idx=1, rot_euler=(math.radians(-40.0), 0.0, 0.0), bevel=0.003, bevel_segs=1
    )
    return cm.finalize_mesh_object("cb2079_hozuki_spoiler_01_ducktail", bm, [mats[0], mats[1]], paint_mat_idx=0)


def build_hozuki_chassis_gt(mats):
    """Dramatic tall rear-bumper/chassis-mounted carbon time-attack GT wing (clears roof Z=+0.701)."""
    bm = bmesh.new()
    cm.add_gt_wing(
        bm,
        y_center=-2.26, z_wing=0.86, span=1.88, chord=0.32, camber_z=0.030,
        upright_x=0.36, upright_y_bot=-2.18, upright_z_bot=-0.38,
        endplate_h=0.26, endplate_len=0.44,
        mat_carbon=0, mat_metal=1, chassis_mount=True
    )
    return cm.finalize_mesh_object("cb2079_hozuki_spoiler_03_chassis_gt", bm, [mats[1], mats[2]], paint_mat_idx=-1)


def main():
    _, _, donors_glb, cr2w_dir, glb_dir, blend_dir, samples_dir = cm.get_paths()
    cm.clear_scene()

    _, rel = cm.load_rig_base_rel(cr2w_dir, "v_standard2_mizutani_hozuki_01__basic_01.rig.json")

    mat_paint = cm.make_pbr_mat("hozuki_paint", (0.84, 0.72, 0.10), metallic=0.22, roughness=0.20, clearcoat=0.90)
    mat_carbon = cm.make_pbr_mat("hozuki_carbon", (0.028, 0.030, 0.036), metallic=0.15, roughness=0.40)
    mat_metal = cm.make_pbr_mat("hozuki_metal", (0.62, 0.65, 0.72), metallic=0.94, roughness=0.20)
    mat_donor_trim = cm.make_pbr_mat("hozuki_donor_trim", (0.07, 0.08, 0.09), metallic=0.16, roughness=0.52)

    donor_specs = [
        ("v_standard2_mizutani_hozuki__ext01_body_player_01", "Base", "body"),
        ("v_standard2_mizutani_hozuki__ext01_bumper_f_player_01", "bumper_front_b", "trim"),
        ("v_standard2_mizutani_hozuki__ext01_bumper_b_player_01", "bumper_back_b", "trim"),
        ("v_standard2_mizutani_hozuki__ext01_hood_player_01", "hood_a", "body"),
        ("v_standard2_mizutani_hozuki__ext01_trunk_a_player_01", "trunk_a", "body"),
        ("v_standard2_mizutani_hozuki__ext01_trunk_b_player_01", "trunk_b", "body"),
        ("v_standard2_mizutani_hozuki__ext01_door_fl_01", "door_front_left_a", "body"),
        ("v_standard2_mizutani_hozuki__ext01_door_fr_01", "door_front_right_a", "body"),
        ("v_standard2_mizutani_hozuki__ext01_door_bl_01", "door_back_left_a", "body"),
        ("v_standard2_mizutani_hozuki__ext01_door_br_01", "door_back_right_a", "body"),
    ]
    donor_objs = cm.import_donor_parts(donors_glb, rel, donor_specs, mat_paint, mat_donor_trim)
    body_bvh = cm.build_bvh_from_objects(donor_objs)

    mats = [mat_paint, mat_carbon, mat_metal]
    obj_wide = build_hozuki_rocket_widebody(body_bvh, mats)
    obj_duck = build_hozuki_ducktail(mats)
    obj_gt = build_hozuki_chassis_gt(mats)

    for o in (obj_wide, obj_duck, obj_gt):
        cm.export_glb_object(o, glb_dir)

    # Preview wheels (Arasaka 10-Spoke wheel_03_tuner10 at true Quartz-to-Hozuki radius scale)
    w_scale = (0.90, 1.02, 1.02)
    w_posx = 0.055
    wheels = cm.place_preview_wheels(donors_glb, glb_dir, "wheel_03_tuner10", rel, w_scale, w_posx)
    fl_hub = rel["wheel_front_left"]
    worst_mm = cm.audit_wheel_clearance(wheels["FL"], obj_wide, fl_hub, w_scale, w_posx)
    assert worst_mm >= 10.0, f"Hozuki wheel clearance failed gate: {worst_mm:.1f} mm < 10.0 mm!"
    print(f"[PASS] Hozuki wheel clearance gate: worst={worst_mm:.1f} mm (>= 10.0 mm)")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(blend_dir, "hozuki_rocket_widebody_v1.blend"))

    ground_z = -0.764
    # 1. 4-angle Turnaround (Rocket Bunny Widebody + Chassis GT Wing)
    obj_wide.hide_render = False
    obj_duck.hide_render = True
    obj_gt.hide_render = False
    cm.render_2x2_grid(
        views=[
            ((0.0, 5.6, 0.15), (0.0, 0.2, -0.05), 44.0, None),
            ((-4.0, 4.2, 1.00), (0.0, 0.0, 0.00), 42.0, None),
            ((-6.4, 0.0, 0.25), (0.0, 0.0, 0.00), 44.0, None),
            ((0.0, -5.6, 0.40), (0.0, -0.2, 0.10), 44.0, None),
        ],
        out_png=os.path.join(samples_dir, "hozuki_rocket_widebody_turnaround.png"),
        ground_z=ground_z,
    )

    # 2. Clearance + Rear Chassis GT / Ducktail QA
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
            obj_duck.hide_render = show_gt
            obj_gt.hide_render = not show_gt
        return _cb

    cm.render_2x2_grid(
        views=[
            ((-2.30, 2.40, -0.08), (-0.88, 1.43, -0.32), 46.0, pose_fl(30.0, 0.10)),
            ((-2.30, 0.65, -0.08), (-0.88, 1.43, -0.32), 46.0, pose_fl(-30.0, 0.10)),
            ((-3.2, -3.8, 1.05), (0.0, -1.2, 0.15), 42.0, show_wing(True)),
            ((-3.2, -3.8, 1.05), (0.0, -1.2, 0.10), 42.0, show_wing(False)),
        ],
        out_png=os.path.join(samples_dir, "hozuki_rocket_widebody_clearance.png"),
        ground_z=ground_z,
    )
    print("[DONE] Mizutani Hozuki Rocket Bunny kits built, audited, and rendered.")


if __name__ == "__main__":
    main()
