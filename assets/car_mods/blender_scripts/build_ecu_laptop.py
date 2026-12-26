"""
Cyberpunk 2079 (Patch 2.51) — Ruggedized Engine-Bay ECU Laptop Prop Builder
Generates:
  - %TEMP%/cb2079_blender_work/glb/cb2079_ecu_laptop.glb
  - %TEMP%/cb2079_blender_work/blend/cb2079_ecu_laptop_v1.blend
  - assets/car_mods/samples/ecu_laptop_render.png (< 2 MB QA 2-angle render)

Design:
  - 0-bone static mesh, 100% scratch procedural bpy, <= 2 UV layers (UVMap).
  - Compact ruggedized tactical ECU cyberdeck (~0.30m W x 0.22m D x 0.21m H).
  - Bottom rubber feet rest on Z = 0.0; open screen faces +Y (toward viewer in front of hood).
  - 4 clean material slots:
      0: ecu_chassis        (dark ruggedized polymer/magnesium shell, bumper corners, cable)
      1: ecu_metal          (CNC hinges, roll-cage latches, rotary knobs, port bezels)
      2: ecu_cyan_emissive  (glowing cyber-cyan ECU telemetry screen & dyno graph bars)
      3: ecu_amber_emissive (amber RPM/boost telemetry curve & OBD-II link status LEDs)
"""

import math
import os
import tempfile
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler


def get_paths():
    repo_root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
    work_dir = os.environ.get("CB2079_WORK_DIR") or os.path.join(tempfile.gettempdir(), "cb2079_blender_work")
    glb_dir = os.path.join(work_dir, "glb")
    blend_dir = os.path.join(work_dir, "blend")
    samples_dir = os.path.join(repo_root, "assets", "car_mods", "samples")
    for d in (glb_dir, blend_dir, samples_dir):
        os.makedirs(d, exist_ok=True)
    return repo_root, work_dir, glb_dir, blend_dir, samples_dir


def clear_scene():
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    for col in list(bpy.data.collections):
        bpy.data.collections.remove(col)
    for db in (bpy.data.meshes, bpy.data.materials, bpy.data.cameras, bpy.data.lights, bpy.data.images):
        for item in list(db):
            if item.users == 0:
                db.remove(item)


def make_pbr_mat(name, color, metallic=0.0, roughness=0.45, emission=None, emission_strength=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emission is not None and emission_strength > 0.0:
        if "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
            bsdf.inputs["Emission Strength"].default_value = emission_strength
        elif "Emission" in bsdf.inputs:
            bsdf.inputs["Emission"].default_value = (*emission, 1.0)
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def add_box(bm, center, size, mat_idx=0, rot_euler=(0.0, 0.0, 0.0), bevel=0.0, bevel_segs=2):
    m_rot = Euler(rot_euler, "XYZ").to_matrix().to_4x4()
    m_scale = Matrix.Diagonal((size[0], size[1], size[2], 1.0))
    m_trans = Matrix.Translation(Vector(center))
    mat = m_trans @ m_rot @ m_scale
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=mat)
    verts = res["verts"]
    vset = set(verts)
    edges = [e for e in bm.edges if e.verts[0] in vset and e.verts[1] in vset]
    faces = [f for f in bm.faces if all(v in vset for v in f.verts)]
    for f in faces:
        f.material_index = mat_idx
    if bevel > 0.0 and edges:
        b_res = bmesh.ops.bevel(
            bm, geom=edges, offset=bevel, segments=bevel_segs,
            profile=0.5, affect="EDGES", clamp_overlap=True
        )
        for f in b_res.get("faces", []):
            f.material_index = mat_idx
    return verts


def add_cyl(bm, center, radius, depth, segments=16, mat_idx=0, rot_euler=(0.0, 0.0, 0.0)):
    m_rot = Euler(rot_euler, "XYZ").to_matrix().to_4x4()
    m_trans = Matrix.Translation(Vector(center))
    mat = m_trans @ m_rot
    res = bmesh.ops.create_cone(
        bm, cap_ends=True, cap_tris=False, segments=segments,
        radius1=radius, radius2=radius, depth=depth, matrix=mat
    )
    vset = set(res["verts"])
    for f in bm.faces:
        if all(v in vset for v in f.verts):
            f.material_index = mat_idx
    return res["verts"]


def add_tube_path(bm, points, radius, segments=10, mat_idx=0):
    rings = []
    for i, p in enumerate(points):
        p_vec = Vector(p)
        if i == 0:
            tang = (Vector(points[1]) - p_vec).normalized()
        elif i == len(points) - 1:
            tang = (p_vec - Vector(points[i - 1])).normalized()
        else:
            tang = (Vector(points[i + 1]) - Vector(points[i - 1])).normalized()
        up = Vector((0.0, 0.0, 1.0)) if abs(tang.z) < 0.92 else Vector((1.0, 0.0, 0.0))
        side1 = tang.cross(up).normalized()
        side2 = tang.cross(side1).normalized()
        ring = []
        for s in range(segments):
            ang = 2.0 * math.pi * s / segments
            pt = p_vec + (side1 * math.cos(ang) + side2 * math.sin(ang)) * radius
            ring.append(bm.verts.new(pt))
        rings.append(ring)
    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for s in range(segments):
            sn = (s + 1) % segments
            f = bm.faces.new((r0[s], r0[sn], r1[sn], r1[s]))
            f.material_index = mat_idx
    f_start = bm.faces.new(list(reversed(rings[0])))
    f_start.material_index = mat_idx
    f_end = bm.faces.new(rings[-1])
    f_end.material_index = mat_idx


def build_ecu_laptop():
    bm = bmesh.new()

    # Dimensions (meters): compact ruggedized 12" tuning cyberdeck
    # Screen opens at -Y edge (back of base) and tilts back slightly (~106 deg open),
    # facing +Y (toward player standing in front of an open car hood).
    W = 0.300
    D = 0.215
    H_base = 0.026
    foot_h = 0.005

    # 1. Rubberized corner feet (Z = 0.0 .. foot_h)
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            add_box(
                bm,
                center=(sx * (W * 0.42), sy * (D * 0.40), foot_h * 0.5),
                size=(0.036, 0.028, foot_h),
                mat_idx=0, bevel=0.002, bevel_segs=1
            )

    # 2. Ruggedized lower deck chassis (Z = foot_h .. foot_h + H_base)
    z_deck_c = foot_h + H_base * 0.5
    add_box(bm, center=(0.0, 0.0, z_deck_c), size=(W, D, H_base), mat_idx=0, bevel=0.004, bevel_segs=2)

    # Reinforced armor corner bumpers (Toughbook / Militech style)
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            add_box(
                bm,
                center=(sx * (W * 0.485), sy * (D * 0.475), z_deck_c),
                size=(0.032, 0.032, H_base + 0.005),
                mat_idx=0, bevel=0.003, bevel_segs=1
            )
            # Metal corner bracket plate
            add_box(
                bm,
                center=(sx * (W * 0.495), sy * (D * 0.485), foot_h + H_base + 0.0025),
                size=(0.024, 0.024, 0.003),
                mat_idx=1, bevel=0.001, bevel_segs=1
            )

    # Front carry handle (at +Y edge)
    handle_y = D * 0.5 + 0.020
    add_box(bm, center=(0.0, handle_y, z_deck_c - 0.002), size=(0.130, 0.012, 0.014), mat_idx=1, bevel=0.003, bevel_segs=2)
    for sx in (-1.0, 1.0):
        add_box(bm, center=(sx * 0.060, D * 0.5 + 0.009, z_deck_c - 0.002), size=(0.014, 0.024, 0.014), mat_idx=1, bevel=0.002, bevel_segs=1)

    # 3. Recessed keyboard deck & glowing backlit keys
    z_top = foot_h + H_base
    add_box(bm, center=(-0.015, -0.005, z_top + 0.001), size=(0.235, 0.115, 0.003), mat_idx=1, bevel=0.001, bevel_segs=1)
    # 5 rows x 12 columns key blocks (clean low-poly tactical keys)
    for r in range(5):
        ky = -0.048 + r * 0.021
        for c in range(12):
            kx = -0.116 + c * 0.0185
            add_box(bm, center=(kx, ky, z_top + 0.0045), size=(0.0145, 0.0155, 0.0045), mat_idx=0, bevel=0.0008, bevel_segs=1)
    # Thin cyan backlit keyboard strip
    add_box(bm, center=(-0.015, -0.060, z_top + 0.003), size=(0.228, 0.004, 0.002), mat_idx=2)

    # Tactile palmrest trackpad + 2 metallic ECU map rotary dials on right deck
    add_box(bm, center=(-0.015, 0.073, z_top + 0.0015), size=(0.072, 0.044, 0.0025), mat_idx=1, bevel=0.001, bevel_segs=1)
    for dy in (-0.032, 0.015):
        add_cyl(bm, center=(0.122, dy, z_top + 0.007), radius=0.011, depth=0.011, segments=14, mat_idx=1)
        add_cyl(bm, center=(0.122, dy, z_top + 0.013), radius=0.004, depth=0.002, segments=10, mat_idx=3)
    # Status LEDs on front lip (cyan + amber)
    add_box(bm, center=(0.088, 0.082, z_top + 0.0025), size=(0.016, 0.005, 0.0025), mat_idx=2)
    add_box(bm, center=(0.112, 0.082, z_top + 0.0025), size=(0.016, 0.005, 0.0025), mat_idx=3)

    # 4. Heavy-duty CNC Hinges at -Y rear edge
    hinge_y = -D * 0.5 + 0.014
    hinge_z = z_top + 0.008
    for sx in (-1.0, 1.0):
        add_cyl(
            bm, center=(sx * 0.095, hinge_y, hinge_z),
            radius=0.011, depth=0.046, segments=14, mat_idx=1,
            rot_euler=(0.0, math.pi * 0.5, 0.0)
        )

    # 5. Open Lid (tilted 16 deg backward around X from vertical, facing +Y)
    lid_tilt = math.radians(16.0)
    lid_H = 0.200
    lid_T = 0.018
    # Transform helper from lid-local (lx, ly_normal_toward_viewer, lz_up_from_hinge) -> world
    m_lid = Matrix.Translation(Vector((0.0, hinge_y, hinge_z))) @ Euler((lid_tilt, 0.0, 0.0), "XYZ").to_matrix().to_4x4()

    def add_lid_box(lx, ly, lz, sx, sy, sz, mat_idx=0, bevel=0.0, bevel_segs=1):
        res = bmesh.ops.create_cube(
            bm, size=1.0,
            matrix=m_lid @ Matrix.Translation(Vector((lx, ly, lz))) @ Matrix.Diagonal((sx, sy, sz, 1.0))
        )
        vset = set(res["verts"])
        edges = [e for e in bm.edges if e.verts[0] in vset and e.verts[1] in vset]
        for f in bm.faces:
            if all(v in vset for v in f.verts):
                f.material_index = mat_idx
        if bevel > 0.0 and edges:
            b_res = bmesh.ops.bevel(
                bm, geom=edges, offset=bevel, segments=bevel_segs,
                profile=0.5, affect="EDGES", clamp_overlap=True
            )
            for f in b_res.get("faces", []):
                f.material_index = mat_idx

    # Main outer lid armor shell
    add_lid_box(0.0, -lid_T * 0.5, lid_H * 0.5 + 0.005, W, lid_T, lid_H, mat_idx=0, bevel=0.004, bevel_segs=2)
    # Rear stiffening ribs on lid back (-ly face) + metallic Militech/2079 badge bar
    for rx in (-0.095, 0.0, 0.095):
        add_lid_box(rx, -lid_T - 0.003, lid_H * 0.5 + 0.005, 0.016, 0.006, lid_H * 0.78, mat_idx=1, bevel=0.0015, bevel_segs=1)
    add_lid_box(0.0, -lid_T - 0.004, lid_H * 0.5 + 0.005, 0.075, 0.005, 0.022, mat_idx=1, bevel=0.001, bevel_segs=1)
    # Protective lid top-corner bumpers
    for sx in (-1.0, 1.0):
        add_lid_box(sx * (W * 0.485), -lid_T * 0.5, lid_H + 0.001, 0.032, lid_T + 0.006, 0.026, mat_idx=0, bevel=0.003, bevel_segs=1)

    # Metallic display bezel frame around screen
    scr_w = 0.258
    scr_h = 0.156
    scr_zc = lid_H * 0.5 + 0.006
    add_lid_box(0.0, 0.001, scr_zc, scr_w + 0.014, 0.004, scr_h + 0.014, mat_idx=1, bevel=0.001, bevel_segs=1)
    # Dark screen backing glass (so cyan/amber telemetry widgets pop with stark contrast!)
    add_lid_box(0.0, 0.0035, scr_zc, scr_w, 0.002, scr_h, mat_idx=0)

    # Emissive ECU Telemetry UI Geometry on Screen (+ly face)
    # Top cyber-cyan header bar + outer border frame
    add_lid_box(0.0, 0.0055, scr_zc + scr_h * 0.43, scr_w * 0.94, 0.0015, 0.010, mat_idx=2)
    add_lid_box(0.0, 0.0055, scr_zc - scr_h * 0.44, scr_w * 0.94, 0.0015, 0.004, mat_idx=2)
    # Left panel: 8-bar ECU Fuel/Boost Map equalizer (cyan bars, top 2 amber peak!)
    bar_heights = (0.032, 0.048, 0.062, 0.075, 0.088, 0.095, 0.082, 0.066)
    for i, bh in enumerate(bar_heights):
        bx = -0.105 + i * 0.016
        bz = scr_zc - 0.056 + bh * 0.5
        add_lid_box(bx, 0.0060, bz, 0.010, 0.0015, bh, mat_idx=2)
        if bh > 0.080:
            add_lid_box(bx, 0.0062, scr_zc - 0.056 + bh + 0.005, 0.010, 0.0015, 0.006, mat_idx=3)
    # Right panel: Dyno torque/power curve step segments (amber) + RPM redline gauge
    curve_pts = [
        (0.025, -0.046), (0.045, -0.030), (0.065, -0.010),
        (0.085, 0.014), (0.102, 0.030), (0.116, 0.022)
    ]
    for i in range(len(curve_pts) - 1):
        x0, z0 = curve_pts[i]
        x1, z1 = curve_pts[i + 1]
        mx = 0.5 * (x0 + x1)
        mz = scr_zc + 0.5 * (z0 + z1)
        seg_len = math.hypot(x1 - x0, z1 - z0)
        ang = math.atan2(z1 - z0, x1 - x0)
        res = bmesh.ops.create_cube(
            bm, size=1.0,
            matrix=m_lid
            @ Matrix.Translation(Vector((mx, 0.0062, mz)))
            @ Euler((0.0, -ang, 0.0), "XYZ").to_matrix().to_4x4()
            @ Matrix.Diagonal((seg_len + 0.003, 0.0015, 0.0055, 1.0))
        )
        vset = set(res["verts"])
        for f in bm.faces:
            if all(v in vset for v in f.verts):
                f.material_index = 3
    # Telemetry grid hairlines on right dyno graph (cyan)
    for gz in (-0.046, -0.018, 0.010, 0.036):
        add_lid_box(0.070, 0.0054, scr_zc + gz, 0.096, 0.0010, 0.0018, mat_idx=2)
    # Bottom-right numeric telemetry pills (cyan + amber)
    add_lid_box(0.042, 0.0060, scr_zc - 0.058, 0.038, 0.0015, 0.008, mat_idx=2)
    add_lid_box(0.092, 0.0060, scr_zc - 0.058, 0.042, 0.0015, 0.008, mat_idx=3)

    # 6. Side OBD-II Diagnostic Port + Coiled Diagnostic Cable Stub (runs down into engine bay!)
    port_x = W * 0.5 + 0.010
    add_box(bm, center=(port_x, -0.025, z_deck_c), size=(0.022, 0.034, 0.016), mat_idx=1, bevel=0.002, bevel_segs=1)
    add_box(bm, center=(port_x + 0.005, -0.025, z_deck_c + 0.008), size=(0.008, 0.010, 0.003), mat_idx=3)
    cable_pts = [
        (port_x + 0.010, -0.025, z_deck_c),
        (port_x + 0.036, -0.032, z_deck_c - 0.004),
        (port_x + 0.052, -0.052, z_deck_c - 0.016),
        (port_x + 0.048, -0.078, -0.012),
        (port_x + 0.028, -0.096, -0.042),
    ]
    add_tube_path(bm, cable_pts, radius=0.0045, segments=8, mat_idx=0)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces)

    # Clean box-projected UVMap (strictly 1 UV layer <= 2!)
    uv_layer = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in f.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                u, v = co.x * 2.5 + 0.5, co.y * 2.5 + 0.5
            elif ay >= ax:
                u, v = co.x * 2.5 + 0.5, co.z * 2.5 + 0.2
            else:
                u, v = co.y * 2.5 + 0.5, co.z * 2.5 + 0.2
            loop[uv_layer].uv = (u, v)

    mesh = bpy.data.meshes.new("cb2079_ecu_laptop_mesh")
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new("cb2079_ecu_laptop", mesh)
    bpy.context.scene.collection.objects.link(obj)

    mats = [
        make_pbr_mat("ecu_chassis", (0.045, 0.050, 0.058), metallic=0.28, roughness=0.42),
        make_pbr_mat("ecu_metal", (0.280, 0.310, 0.350), metallic=0.88, roughness=0.25),
        make_pbr_mat("ecu_cyan_emissive", (0.020, 0.900, 0.980), metallic=0.05, roughness=0.15, emission=(0.04, 0.94, 1.0), emission_strength=3.4),
        make_pbr_mat("ecu_amber_emissive", (0.980, 0.560, 0.050), metallic=0.05, roughness=0.18, emission=(1.0, 0.62, 0.06), emission_strength=3.0),
    ]
    for m in mats:
        obj.data.materials.append(m)

    for poly in obj.data.polygons:
        poly.use_smooth = False

    return obj


def setup_render_scene(obj, samples_dir):
    # Subtle studio floor & 2-angle QA render (front 3/4 + rear 3/4) stitched side-by-side
    bm_floor = bmesh.new()
    bmesh.ops.create_grid(bm_floor, x_segments=1, y_segments=1, size=2.0)
    m_floor = bpy.data.meshes.new("floor_mesh")
    bm_floor.to_mesh(m_floor)
    bm_floor.free()
    floor_obj = bpy.data.objects.new("StudioFloor", m_floor)
    bpy.context.scene.collection.objects.link(floor_obj)
    floor_obj.data.materials.append(make_pbr_mat("studio_floor", (0.08, 0.09, 0.11), metallic=0.0, roughness=0.72))

    # Lights
    def add_area(name, loc, target, energy, size, color=(1.0, 1.0, 1.0)):
        ld = bpy.data.lights.new(name=name, type="AREA")
        ld.energy = energy
        ld.size = size
        ld.color = color
        lo = bpy.data.objects.new(name=name, object_data=ld)
        bpy.context.scene.collection.objects.link(lo)
        lo.location = Vector(loc)
        lo.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()

    add_area("Key", (0.55, 0.65, 0.75), (0.0, 0.0, 0.09), 36.0, 0.8, (1.0, 0.98, 0.95))
    add_area("Fill", (-0.65, 0.45, 0.45), (0.0, 0.0, 0.09), 18.0, 0.9, (0.78, 0.88, 1.0))
    add_area("Rim", (0.10, -0.75, 0.55), (0.0, 0.0, 0.10), 22.0, 0.7, (0.90, 0.95, 1.0))

    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 32
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 960
    scene.render.resolution_y = 640
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"

    world = bpy.data.worlds.new("StudioWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.04, 0.045, 0.055, 1.0)
        bg.inputs["Strength"].default_value = 0.6

    cam_data = bpy.data.cameras.new("Cam")
    cam_data.lens = 52.0
    cam = bpy.data.objects.new("Cam", cam_data)
    bpy.context.scene.collection.objects.link(cam)
    scene.camera = cam

    views = [
        ("front34", (0.28, 0.46, 0.28), (0.01, -0.01, 0.10)),
        ("rear34", (-0.36, -0.44, 0.30), (0.01, -0.01, 0.10)),
    ]
    tmp_pngs = []
    for tag, loc, tgt in views:
        cam.location = Vector(loc)
        cam.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        out_p = os.path.join(tempfile.gettempdir(), f"cb2079_ecu_{tag}.png")
        scene.render.filepath = out_p
        bpy.ops.render.render(write_still=True)
        tmp_pngs.append(out_p)

    # Stitch 2x1 PNG via Blender Image API (zero PIL dependency!)
    imgs = [bpy.data.images.load(p) for p in tmp_pngs]
    w, h = imgs[0].size
    out_w, out_h = w * 2, h
    stitched = bpy.data.images.new("ecu_stitched", width=out_w, height=out_h, alpha=False)
    pix0 = list(imgs[0].pixels[:])
    pix1 = list(imgs[1].pixels[:])
    out_pix = [0.0] * (out_w * out_h * 4)
    row_stride = w * 4
    out_stride = out_w * 4
    for y in range(h):
        o0 = y * out_stride
        s0 = y * row_stride
        out_pix[o0 : o0 + row_stride] = pix0[s0 : s0 + row_stride]
        out_pix[o0 + row_stride : o0 + out_stride] = pix1[s0 : s0 + row_stride]
    stitched.pixels = out_pix
    final_png = os.path.join(samples_dir, "ecu_laptop_render.png")
    stitched.filepath_raw = final_png
    stitched.file_format = "PNG"
    stitched.save()
    for p in tmp_pngs:
        try:
            os.remove(p)
        except OSError:
            pass
    bpy.data.objects.remove(floor_obj, do_unlink=True)
    return final_png


def main():
    _, _, glb_dir, blend_dir, samples_dir = get_paths()
    clear_scene()
    obj = build_ecu_laptop()

    # Verify UV count <= 2
    assert len(obj.data.uv_layers) <= 2, f"Too many UV layers: {len(obj.data.uv_layers)}"
    print(f"[BUILD] cb2079_ecu_laptop: verts={len(obj.data.vertices)} polys={len(obj.data.polygons)} mats={len(obj.data.materials)} uvs={len(obj.data.uv_layers)}")

    # Export GLB split into submesh_00_LOD_1..submesh_03_LOD_1 for WolvenKit CLI multi-material import!
    src_me = obj.data
    temp_subs = []
    for m_idx in range(len(src_me.materials)):
        bm_s = bmesh.new()
        bm_s.from_mesh(src_me)
        del_f = [f for f in bm_s.faces if f.material_index != m_idx]
        if del_f:
            bmesh.ops.delete(bm_s, geom=del_f, context="FACES")
        iso_v = [v for v in bm_s.verts if not v.link_faces]
        if iso_v:
            bmesh.ops.delete(bm_s, geom=iso_v, context="VERTS")
        for f in bm_s.faces:
            f.material_index = 0
        bmesh.ops.triangulate(bm_s, faces=bm_s.faces)
        sn = f"submesh_{m_idx:02d}_LOD_1"
        sm = bpy.data.meshes.new(sn)
        bm_s.to_mesh(sm)
        bm_s.free()
        sm.materials.append(src_me.materials[m_idx])
        so = bpy.data.objects.new(sn, sm)
        bpy.context.scene.collection.objects.link(so)
        temp_subs.append(so)

    bpy.ops.object.select_all(action="DESELECT")
    for so in temp_subs:
        so.select_set(True)
    bpy.context.view_layer.objects.active = temp_subs[0]
    glb_path = os.path.join(glb_dir, "cb2079_ecu_laptop.glb")
    bpy.ops.export_scene.gltf(
        filepath=glb_path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_texcoords=True,
        export_normals=True,
        export_tangents=True,
        export_materials="EXPORT",
    )
    for so in temp_subs:
        md = so.data
        bpy.data.objects.remove(so, do_unlink=True)
        bpy.data.meshes.remove(md)
    print(f"[EXPORT] {glb_path} (submeshes={len(src_me.materials)}, {os.path.getsize(glb_path):,} bytes)")

    # Save working .blend checkpoint in %TEMP%
    blend_path = os.path.join(blend_dir, "cb2079_ecu_laptop_v1.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)

    # Render QA turnaround PNG into assets/car_mods/samples/ (skip when CB2079_SKIP_RENDER=1)
    if os.environ.get("CB2079_SKIP_RENDER") != "1":
        png_path = setup_render_scene(obj, samples_dir)
        print(f"[RENDER] {png_path} ({os.path.getsize(png_path):,} bytes)")
    print("[DONE] cb2079_ecu_laptop built and rendered.")


if __name__ == "__main__":
    main()
