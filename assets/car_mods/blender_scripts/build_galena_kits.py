"""
Cyberpunk 2079 (Patch 2.51) — Slot 2: Thorton Galena G240 (AWD Group-B Rally Sleeper)
Generates:
  - %TEMP%/cb2079_blender_work/glb/cb2079_galena_aero_01_rally_flares.glb
  - %TEMP%/cb2079_blender_work/glb/cb2079_galena_spoiler_01_rally_box.glb
  - %TEMP%/cb2079_blender_work/glb/cb2079_galena_spoiler_02_gt_wing.glb
  - assets/car_mods/samples/galena_rally_groupb_turnaround.png (< 2 MB)
  - assets/car_mods/samples/galena_rally_groupb_clearance.png (< 2 MB)

All coordinates measured in Base-local space from v_standard2_thorton_galena_01__basic_01.rig:
  - FL/BL wheel hubs: (-0.630, +1.310, -0.400) / (-0.630, -1.310, -0.400)
  - Body bounds: X=[-0.889,+0.889], Y=[-1.964,+2.162], Z=[-0.546,+0.843]
  - Front fender top Z=+0.208, Rear quarter top Z=+0.449, Roof Z_max=+0.843
  - Quartz wheel scale=(0.88, 0.975, 0.975), widebody spacer pos.x=-0.052m (Bits=-6816)
"""

import math
import os
import sys
import bpy
import bmesh
from mathutils import Vector, Euler

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import _car_mod_common as cm


def build_galena_rally_flares(bvh, mats):
    """Group-B boxy rally flares (+72mm), front 4-lamp rally light pod, skidplate, and mudflaps."""
    bm = bmesh.new()

    # 1. Group-B Boxy Front & Rear Overfenders (CrystalCoat slot 0)
    # Front hub Y=+1.310, Z=-0.400; keep arch top well below fender shoulder Z=+0.208!
    # r_in=0.395, r_out=0.478, z_ell=1.04 -> zc=-0.355 -> top=0.142 (< 0.208!), clearance at +10cm bump > 20mm!
    cm.add_raycast_overfender(
        bm, bvh, yc=1.310, zc=-0.345, r_in=0.452, r_out=0.532, z_ell=1.03,
        flare_w=0.082, body_x_fallback=0.875,
        theta_start_deg=-10.0, theta_end_deg=190.0, n_steps=34,
        style="boxy", mat_paint=0, mat_rivet=2, rivet_count=0, tuck_in=0.032
    )
    # Rear hub Y=-1.310, Z=-0.400; rear quarter is tall (Z=+0.449) -> muscular Group-B haunch!
    cm.add_raycast_overfender(
        bm, bvh, yc=-1.310, zc=-0.345, r_in=0.452, r_out=0.548, z_ell=1.04,
        flare_w=0.088, body_x_fallback=0.885,
        theta_start_deg=-10.0, theta_end_deg=190.0, n_steps=34,
        style="boxy", mat_paint=0, mat_rivet=2, rivet_count=0, tuck_in=0.032
    )

    # 2. Boxed Rally Side Skirts connecting front and rear Group-B arches (slot 0 paint + slot 1 carbon lower blade)
    for side in (-1.0, 1.0):
        # Painted boxy sill extension
        cm.add_box(bm, center=(side * 0.905, 0.0, -0.455), size=(0.095, 1.68, 0.135), mat_idx=0, bevel=0.012, bevel_segs=2)
        # Carbon lower rally rocker skid blade
        cm.add_box(bm, center=(side * 0.935, 0.0, -0.528), size=(0.125, 1.72, 0.024), mat_idx=1, bevel=0.004, bevel_segs=1)
        # 4 Wide Rally Mudflaps behind all 4 wheels (slot 1 matte polymer/carbon)
        for wy in (0.86, -1.78):
            cm.add_box(
                bm, center=(side * 0.855, wy, -0.555), size=(0.245, 0.012, 0.255),
                mat_idx=1, rot_euler=(math.radians(-8.0), 0.0, 0.0), bevel=0.002, bevel_segs=1
            )
            # Metal mudflap mounting bracket bar
            cm.add_box(bm, center=(side * 0.855, wy + 0.008, -0.445), size=(0.230, 0.014, 0.018), mat_idx=2)

    # 3. Heavy Rally Front Aluminum Skidplate + Matte Carbon Chin Lip (hugging bumper_f_01 bottom)
    cm.add_box(bm, center=(0.0, 2.095, -0.405), size=(1.66, 0.24, 0.026), mat_idx=1, bevel=0.005, bevel_segs=2)
    # Angled brushed-aluminum rally bash skidplate under front chin
    cm.add_box(
        bm, center=(0.0, 2.055, -0.438), size=(1.02, 0.32, 0.018),
        mat_idx=2, rot_euler=(math.radians(22.0), 0.0, 0.0), bevel=0.003, bevel_segs=1
    )
    # Front bumper corner air-dam spats
    for side in (-1.0, 1.0):
        cm.add_box(bm, center=(side * 0.83, 2.02, -0.375), size=(0.14, 0.24, 0.090), mat_idx=1, bevel=0.008, bevel_segs=1)

    # 4. Iconic 4-Lamp Group-B Front Rally Light Pod (mounted cleanly proud of bumper_f_01 nose!)
    # Aerodynamic carbon pod cowling base spanning X in [-0.52, +0.52]
    cm.add_box(
        bm, center=(0.0, 2.265, 0.025), size=(1.04, 0.165, 0.135),
        mat_idx=1, rot_euler=(math.radians(-5.0), 0.0, 0.0), bevel=0.018, bevel_segs=2
    )
    # Steel bumper mounting struts anchoring pod cleanly into nose
    for sx in (-0.34, 0.34):
        cm.add_box(bm, center=(sx, 2.18, -0.075), size=(0.028, 0.18, 0.14), mat_idx=2, bevel=0.003, bevel_segs=1)
    # 4 Circular Rally Spot Lamps (outer 2 angled slightly 7 deg outward, inner 2 straight +Y)
    lamp_specs = [
        (-0.39, 2.345, 0.040, 0.088, math.radians(-7.0)),
        (-0.14, 2.360, 0.045, 0.092, 0.0),
        ( 0.14, 2.360, 0.045, 0.092, 0.0),
        ( 0.39, 2.345, 0.040, 0.088, math.radians(7.0)),
    ]
    for lx, ly, lz, rad, yaw in lamp_specs:
        # Outer dark anodized lamp bucket
        cm.add_cyl(
            bm, center=(lx, ly - 0.030, lz), radius1=rad * 0.72, radius2=rad, depth=0.095,
            segments=20, mat_idx=1, rot_euler=(math.pi * 0.5, 0.0, yaw)
        )
        # Brushed metal bezel ring
        cm.add_hollow_pipe(
            bm,
            p0=(lx - math.sin(yaw) * 0.010, ly + 0.012, lz),
            p1=(lx - math.sin(yaw) * 0.028, ly + 0.026, lz),
            r_out=rad * 1.03, r_in=rad * 0.88, segments=20, mat_idx=2
        )
        # Bright emissive rally halogen/LED lens disc (slot 3)
        cm.add_cyl(
            bm, center=(lx - math.sin(yaw) * 0.016, ly + 0.016, lz), radius1=rad * 0.87, radius2=rad * 0.87, depth=0.014,
            segments=20, mat_idx=3, rot_euler=(math.pi * 0.5, 0.0, yaw)
        )

    # 5. Rear Rally Diffuser & Twin Exhaust Tips (hugging bumper_b_01 bottom)
    cm.add_box(bm, center=(0.0, -1.91, -0.395), size=(1.54, 0.24, 0.115), mat_idx=1, bevel=0.008, bevel_segs=2)
    for fx in (-0.54, -0.22, 0.22, 0.54):
        cm.add_box(bm, center=(fx, -1.93, -0.425), size=(0.018, 0.25, 0.125), mat_idx=1, bevel=0.003, bevel_segs=1)
    for ex in (-0.38, 0.38):
        cm.add_hollow_pipe(bm, p0=(ex, -1.78, -0.405), p1=(ex, -2.02, -0.405), r_out=0.048, r_in=0.040, segments=18, mat_idx=2, slash_angle=math.radians(15.0))

    return cm.finalize_mesh_object("cb2079_galena_aero_01_rally_flares", bm, mats, paint_mat_idx=0)


def build_galena_rally_box_wing(mats):
    """Iconic Group-B boxy hatchback roof/upper-hatch rally box wing (painted + carbon gurney)."""
    bm = bmesh.new()
    # Galena roof ends at Y=-0.75..trunk_a top Y=-1.15, Z=+0.712..+0.843
    # Sweep boxy side cheeks from Y=-0.88 down-back to Y=-1.46, Z=+0.76..+0.96
    span = 1.38
    # Main upper painted wing box (negative X rotation tilts +Y leading edge down, -Y trailing edge UP for downforce!)
    cm.add_box(
        bm, center=(0.0, -1.24, 0.905), size=(span, 0.34, 0.055),
        mat_idx=0, rot_euler=(math.radians(-11.0), 0.0, 0.0), bevel=0.008, bevel_segs=2
    )
    # Matte carbon upper gurney flap + lower splitter slat
    cm.add_box(
        bm, center=(0.0, -1.40, 0.955), size=(span - 0.04, 0.032, 0.042),
        mat_idx=1, rot_euler=(math.radians(-22.0), 0.0, 0.0), bevel=0.003, bevel_segs=1
    )
    cm.add_box(
        bm, center=(0.0, -1.26, 0.805), size=(span - 0.06, 0.20, 0.022),
        mat_idx=1, rot_euler=(math.radians(-6.0), 0.0, 0.0), bevel=0.003, bevel_segs=1
    )
    # Chunky Group-B painted boxy side end-cheeks anchoring down onto Galena roof rails (Z=0.71..0.95)
    for side in (-1.0, 1.0):
        cm.add_box(
            bm, center=(side * (span * 0.5 + 0.022), -1.16, 0.825), size=(0.048, 0.52, 0.245),
            mat_idx=0, rot_euler=(math.radians(-8.0), 0.0, 0.0), bevel=0.008, bevel_segs=2
        )
        # Center vertical rally divider fin
        cm.add_box(
            bm, center=(side * 0.24, -1.25, 0.855), size=(0.018, 0.22, 0.095),
            mat_idx=1, bevel=0.002, bevel_segs=1
        )
    return cm.finalize_mesh_object("cb2079_galena_spoiler_01_rally_box", bm, mats[:2], paint_mat_idx=0)


def build_galena_gt_wing(mats):
    """Tarmac time-attack carbon GT wing mounted high off rear roof/hatch deck."""
    bm = bmesh.new()
    cm.add_gt_wing(
        bm,
        y_center=-1.52, z_wing=0.98, span=1.68, chord=0.28, camber_z=0.024,
        upright_x=0.44, upright_y_bot=-1.26, upright_z_bot=0.69,
        endplate_h=0.22, endplate_len=0.38,
        mat_carbon=0, mat_metal=1, chassis_mount=False
    )
    return cm.finalize_mesh_object("cb2079_galena_spoiler_02_gt_wing", bm, [mats[1], mats[2]], paint_mat_idx=-1)


def main():
    _, _, donors_glb, cr2w_dir, glb_dir, blend_dir, samples_dir = cm.get_paths()
    cm.clear_scene()

    _, rel = cm.load_rig_base_rel(cr2w_dir, "v_standard2_thorton_galena_01__basic_01.rig.json")

    # Preview materials
    mat_paint = cm.make_pbr_mat("galena_paint", (0.76, 0.14, 0.08), metallic=0.25, roughness=0.22, clearcoat=0.85)
    mat_carbon = cm.make_pbr_mat("galena_carbon", (0.032, 0.035, 0.040), metallic=0.14, roughness=0.40)
    mat_metal = cm.make_pbr_mat("galena_metal", (0.58, 0.60, 0.64), metallic=0.90, roughness=0.24)
    mat_lamp = cm.make_pbr_mat("galena_lamp_emissive", (1.0, 0.94, 0.72), metallic=0.0, roughness=0.10, emission=(1.0, 0.92, 0.62), emission_strength=4.0)
    mat_donor_trim = cm.make_pbr_mat("galena_donor_trim", (0.09, 0.10, 0.11), metallic=0.15, roughness=0.55)

    donor_specs = [
        ("v_standard2_thorton_galena__ext01_body_01", "Base", "body"),
        ("v_standard2_thorton_galena__ext01_bumper_f_01", "bumper_front_b", "trim"),
        ("v_standard2_thorton_galena__ext01_bumper_b_01", "bumper_back_b", "trim"),
        ("v_standard2_thorton_galena__ext01_hood_01", "hood_a", "body"),
        ("v_standard2_thorton_galena__ext01_trunk_01", "trunk_a", "body"),
        ("v_standard2_thorton_galena__ext01_door_fl_01", "door_front_left_a", "body"),
        ("v_standard2_thorton_galena__ext01_door_fr_01", "door_front_right_a", "body"),
        ("v_standard2_thorton_galena__ext01_door_bl_01", "door_back_left_a", "body"),
        ("v_standard2_thorton_galena__ext01_door_br_01", "door_back_right_a", "body"),
    ]
    donor_objs = cm.import_donor_parts(donors_glb, rel, donor_specs, mat_paint, mat_donor_trim)
    body_bvh = cm.build_bvh_from_objects(donor_objs)

    mats = [mat_paint, mat_carbon, mat_metal, mat_lamp]
    obj_flares = build_galena_rally_flares(body_bvh, mats)
    obj_box = build_galena_rally_box_wing(mats)
    obj_gt = build_galena_gt_wing(mats)

    # Export all 3 custom parts BEFORE placing preview wheels
    cm.export_glb_object(obj_flares, glb_dir)
    cm.export_glb_object(obj_box, glb_dir)
    cm.export_glb_object(obj_gt, glb_dir)

    # Place preview TE37 wheels at true Quartz-to-Galena radius scale (scale=(0.88,0.975,0.975), pos_x=-0.052m)
    w_scale = (0.88, 0.975, 0.975)
    w_posx = -0.052
    wheels = cm.place_preview_wheels(donors_glb, glb_dir, "wheel_01_te37", rel, w_scale, w_posx)
    fl_hub = rel["wheel_front_left"]
    worst_mm = cm.audit_wheel_clearance(wheels["FL"], obj_flares, fl_hub, w_scale, w_posx)
    assert worst_mm >= 10.0, f"Galena wheel clearance failed gate: {worst_mm:.1f} mm < 10.0 mm!"
    print(f"[PASS] Galena wheel clearance gate: worst={worst_mm:.1f} mm (>= 10.0 mm)")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(blend_dir, "galena_rally_groupb_v1.blend"))

    ground_z = -0.748
    # 1. 4-angle Turnaround (Rally Flares + Group-B Box Wing)
    obj_box.hide_render = False
    obj_gt.hide_render = True
    cm.render_2x2_grid(
        views=[
            ((0.0, 5.2, 0.25), (0.0, 0.2, 0.05), 42.0, None),
            ((-3.6, 3.8, 1.05), (0.0, 0.0, 0.05), 40.0, None),
            ((-5.8, 0.0, 0.30), (0.0, 0.0, 0.05), 42.0, None),
            ((0.0, -5.2, 0.45), (0.0, -0.2, 0.15), 42.0, None),
        ],
        out_png=os.path.join(samples_dir, "galena_rally_groupb_turnaround.png"),
        ground_z=ground_z,
    )

    # 2. Clearance + Wing QA (FL +30/+10cm | FL -30/+10cm | Rear 3/4 Group-B Box | Rear 3/4 GT Wing)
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
            obj_box.hide_render = show_gt
            obj_gt.hide_render = not show_gt
        return _cb

    cm.render_2x2_grid(
        views=[
            ((-2.15, 2.25, -0.05), (-0.75, 1.30, -0.28), 46.0, pose_fl(30.0, 0.10)),
            ((-2.15, 0.55, -0.05), (-0.75, 1.30, -0.28), 46.0, pose_fl(-30.0, 0.10)),
            ((-3.1, -3.5, 1.15), (0.0, -0.9, 0.20), 42.0, show_wing(False)),
            ((-3.1, -3.5, 1.15), (0.0, -0.9, 0.25), 42.0, show_wing(True)),
        ],
        out_png=os.path.join(samples_dir, "galena_rally_groupb_clearance.png"),
        ground_z=ground_z,
    )
    print("[DONE] Galena G240 rally kits built, audited, and rendered.")


if __name__ == "__main__":
    main()
