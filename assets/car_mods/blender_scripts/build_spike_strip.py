"""
Cyberpunk 2079 (Patch 2.51) - Tactical NCPD Accordion Spike Strip + Holo-Barrier Prop Builder
Generates:
  - %TEMP%/cb2079_blender_work/glb/cb2079_spike_strip.glb
  - %TEMP%/cb2079_blender_work/blend/cb2079_spike_strip_v1.blend
  - assets/car_mods/samples/spike_strip_render.png (2-angle QA studio render)

Design:
  - 0-bone static mesh, 100% scratch procedural bpy/bmesh, strictly 1 UV layer (UVMap).
  - Real 3D metallic spike strip flush on asphalt + compact end emitter pylons projecting
    a low, tall Cyberpunk "NCPD SPIKE STRIP" holographic tape warning barrier:
      Length: 4.20m along Y (-2.10m .. +2.10m)
      Width:  0.42m along X (-0.21m .. +0.21m)
      Spikes: Z = 0.00m .. 0.095m (ground-flush accordion scissor chassis + hollow steel spikes)
      Pylons: Z = 0.00m .. 0.85m (armored end emitter towers with glowing crimson lens caps)
      Holo:   Z = 0.14m .. 0.82m (0.68m tall airy holo-tape: glowing crimson border rails,
              hazard chevrons, sparse non-occluding scanlines, and giant 0.38m bold 3D
              emissive stencil lettering "NCPD SPIKE STRIP" readable left-to-right from
              BOTH +X and -X via single-sided backface-culled ribbons!)
  - 4 clean material slots (split into submesh_00_LOD_1 .. submesh_03_LOD_1):
      0: mat_frame     (dark tactical steel & hazard-yellow accordion chassis + pylon housings)
      1: mat_spikes    (sharp brushed chrome hollow steel spikes + hinge bolts + emitter bezels)
      2: mat_holo_red  (vivid emissive crimson-red holo rails, chevrons, scanlines & beacons)
      3: mat_holo_text (bright white-hot / amber-red emissive giant holo stencil lettering)
"""

import math
import os
import tempfile
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler


# Clean bold 5x7 grid stroke definitions for uppercase stencil letters.
# Each glyph is a list of rectangles (x0, y0, x1, y1) in normalized [0..1] x [0..1]
# where x is left->right and y is bottom->top.
GLYPH_STROKES = {
    "N": [
        (0.00, 0.00, 0.22, 1.00),
        (0.78, 0.00, 1.00, 1.00),
        (0.18, 0.68, 0.42, 0.96),
        (0.36, 0.42, 0.62, 0.72),
        (0.56, 0.14, 0.82, 0.46),
    ],
    "C": [
        (0.00, 0.00, 0.24, 1.00),
        (0.00, 0.80, 1.00, 1.00),
        (0.00, 0.00, 1.00, 0.20),
    ],
    "P": [
        (0.00, 0.00, 0.24, 1.00),
        (0.00, 0.80, 0.95, 1.00),
        (0.00, 0.44, 0.95, 0.62),
        (0.76, 0.44, 1.00, 1.00),
    ],
    "D": [
        (0.00, 0.00, 0.24, 1.00),
        (0.00, 0.80, 0.84, 1.00),
        (0.00, 0.00, 0.84, 0.20),
        (0.76, 0.12, 1.00, 0.88),
    ],
    "S": [
        (0.00, 0.80, 1.00, 1.00),
        (0.00, 0.44, 0.24, 1.00),
        (0.00, 0.42, 1.00, 0.60),
        (0.76, 0.00, 1.00, 0.60),
        (0.00, 0.00, 1.00, 0.20),
    ],
    "I": [
        (0.12, 0.82, 0.88, 1.00),
        (0.37, 0.00, 0.63, 1.00),
        (0.12, 0.00, 0.88, 0.18),
    ],
    "K": [
        (0.00, 0.00, 0.24, 1.00),
        (0.22, 0.42, 0.48, 0.60),
        (0.42, 0.56, 0.70, 0.78),
        (0.64, 0.74, 1.00, 1.00),
        (0.42, 0.24, 0.70, 0.46),
        (0.64, 0.00, 1.00, 0.28),
    ],
    "E": [
        (0.00, 0.00, 0.24, 1.00),
        (0.00, 0.80, 1.00, 1.00),
        (0.00, 0.42, 0.86, 0.60),
        (0.00, 0.00, 1.00, 0.20),
    ],
    "T": [
        (0.00, 0.80, 1.00, 1.00),
        (0.38, 0.00, 0.62, 1.00),
    ],
    "R": [
        (0.00, 0.00, 0.24, 1.00),
        (0.00, 0.80, 0.94, 1.00),
        (0.00, 0.44, 0.94, 0.62),
        (0.76, 0.44, 1.00, 1.00),
        (0.44, 0.22, 0.72, 0.46),
        (0.68, 0.00, 1.00, 0.26),
    ],
    " ": [],
}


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


def make_pbr_mat(name, color, metallic=0.0, roughness=0.45, emission=None, emission_strength=0.0, single_sided_cull=False):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    mat.use_backface_culling = single_sided_cull
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    out_node = nt.nodes.get("Material Output")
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
    if single_sided_cull and out_node is not None:
        # Match REDengine single-sided backface culling in Cycles QA renders
        geom = nt.nodes.new("ShaderNodeNewGeometry")
        transp = nt.nodes.new("ShaderNodeBsdfTransparent")
        mix = nt.nodes.new("ShaderNodeMixShader")
        nt.links.new(geom.outputs["Backfacing"], mix.inputs["Fac"])
        nt.links.new(bsdf.outputs["BSDF"], mix.inputs[1])
        nt.links.new(transp.outputs["BSDF"], mix.inputs[2])
        nt.links.new(mix.outputs["Shader"], out_node.inputs["Surface"])
    return mat


def add_box(bm, center, size, mat_idx=0, rot_euler=(0.0, 0.0, 0.0), bevel=0.0, bevel_segs=1):
    m_rot = Euler(rot_euler, "XYZ").to_matrix().to_4x4()
    m_scale = Matrix.Diagonal((size[0], size[1], size[2], 1.0))
    m_trans = Matrix.Translation(Vector(center))
    mat = m_trans @ m_rot @ m_scale
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=mat)
    verts = res["verts"]
    vset = set(verts)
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
    return verts


def add_cone(bm, center, r_bot, r_top, depth, segments=8, mat_idx=1, rot_euler=(0.0, 0.0, 0.0)):
    m_rot = Euler(rot_euler, "XYZ").to_matrix().to_4x4()
    m_trans = Matrix.Translation(Vector(center))
    mat = m_trans @ m_rot
    res = bmesh.ops.create_cone(
        bm, cap_ends=True, cap_tris=False, segments=segments,
        radius1=r_bot, radius2=r_top, depth=depth, matrix=mat
    )
    vset = set(res["verts"])
    for f in bm.faces:
        if all(v in vset for v in f.verts):
            f.material_index = mat_idx
    return res["verts"]


def add_hollow_spike(bm, base_x, base_y, base_z, mat_idx=1):
    """Build a collared tactical hollow-tip tire-deflation spike (Z up to ~0.095m)."""
    add_cone(bm, (base_x, base_y, base_z + 0.007), 0.012, 0.010, 0.014, segments=6, mat_idx=mat_idx)
    add_cone(bm, (base_x, base_y, base_z + 0.036), 0.0085, 0.0020, 0.048, segments=8, mat_idx=mat_idx)
    add_box(bm, (base_x, base_y, base_z + 0.056), (0.0055, 0.0022, 0.012), mat_idx=mat_idx, rot_euler=(0.0, 0.35, 0.0))


def add_single_sided_quad(bm, x_plane, y0, y1, z0, z1, facing_pos_x, mat_idx):
    """Add a single-sided quad facing strictly +X or -X (zero front/back text bleed)."""
    if facing_pos_x:
        # Normal (+1, 0, 0): CCW when viewed from +X (right = +Y, up = +Z)
        v0 = bm.verts.new((x_plane, y0, z0))
        v1 = bm.verts.new((x_plane, y1, z0))
        v2 = bm.verts.new((x_plane, y1, z1))
        v3 = bm.verts.new((x_plane, y0, z1))
    else:
        # Normal (-1, 0, 0): CCW when viewed from -X (right = -Y, up = +Z)
        v0 = bm.verts.new((x_plane, y1, z0))
        v1 = bm.verts.new((x_plane, y0, z0))
        v2 = bm.verts.new((x_plane, y0, z1))
        v3 = bm.verts.new((x_plane, y1, z1))
    f = bm.faces.new((v0, v1, v2, v3))
    f.material_index = mat_idx
    return f


def add_holo_text_line(bm, text, y_center, z_bot, char_w, char_h, char_gap, x_offset, mat_idx):
    """
    Build giant single-sided emissive 3D stencil letters readable left-to-right from BOTH +X and -X:
      - +X side (at +x_offset): progresses -Y -> +Y
      - -X side (at -x_offset): progresses +Y -> -Y
    """
    n = len(text)
    step = char_w + char_gap
    total_w = n * char_w + (n - 1) * char_gap
    start_u = -total_w * 0.5

    for idx, ch in enumerate(text):
        strokes = GLYPH_STROKES.get(ch, [])
        if not strokes:
            continue
        u0_char = start_u + idx * step
        for (sx0, sz0, sx1, sz1) in strokes:
            u_left = u0_char + sx0 * char_w
            u_right = u0_char + sx1 * char_w
            zb = z_bot + sz0 * char_h
            zt = z_bot + sz1 * char_h

            # +X side: left->right is +Y
            add_single_sided_quad(bm, +x_offset, y_center + u_left, y_center + u_right, zb, zt, True, mat_idx)
            # -X side: left->right is -Y (mirror u -> -u so y0 < y1 maps cleanly)
            add_single_sided_quad(bm, -x_offset, y_center - u_right, y_center - u_left, zb, zt, False, mat_idx)


def build_spike_strip():
    bm = bmesh.new()

    total_len = 4.20
    half_len = total_len * 0.5  # 2.10m
    num_cells = 14
    cell_len = (total_len - 0.36) / num_cells
    y_start = -half_len + 0.18
    half_w = 0.195

    # =========================================================================
    # 1. GROUND-FLUSH METALLIC ACCORDION SPIKE STRIP (Z = 0.00 .. 0.095m)
    # =========================================================================
    for sx in (-1.0, 1.0):
        add_box(
            bm,
            center=(sx * (half_w - 0.024), 0.0, 0.009),
            size=(0.036, total_len - 0.24, 0.018),
            mat_idx=0, bevel=0.003, bevel_segs=1
        )

    diag_len = math.hypot(half_w * 2.0 - 0.04, cell_len)
    diag_yaw = math.atan2(half_w * 2.0 - 0.04, cell_len)

    for i in range(num_cells):
        y0 = y_start + i * cell_len
        y1 = y0 + cell_len
        yc = 0.5 * (y0 + y1)

        # Crossed steel scissor arms
        add_box(
            bm, center=(0.0, yc, 0.024), size=(0.026, diag_len, 0.014),
            mat_idx=0, rot_euler=(0.0, 0.0, diag_yaw), bevel=0.002, bevel_segs=1
        )
        add_box(
            bm, center=(0.0, yc, 0.035), size=(0.026, diag_len, 0.014),
            mat_idx=0, rot_euler=(0.0, 0.0, -diag_yaw), bevel=0.002, bevel_segs=1
        )
        # Central pivot bolt
        add_cone(bm, (0.0, yc, 0.030), 0.018, 0.016, 0.026, segments=8, mat_idx=1)

        # 3 staggered hollow steel spikes per cell (42 total)
        add_hollow_spike(bm, 0.0, yc, 0.038, mat_idx=1)
        shoulder_x = 0.115 if (i % 2 == 0) else -0.115
        add_hollow_spike(bm, shoulder_x, y0 + cell_len * 0.25, 0.028, mat_idx=1)
        add_hollow_spike(bm, -shoulder_x, y0 + cell_len * 0.75, 0.028, mat_idx=1)

        # Edge hinge rivets
        for sx in (-1.0, 1.0):
            add_cone(bm, (sx * (half_w - 0.024), y0, 0.026), 0.013, 0.013, 0.028, segments=8, mat_idx=1)

        # Ground-level crimson reflector markers along strip edges
        if i % 2 == 0:
            for sx in (-1.0, 1.0):
                add_box(
                    bm, center=(sx * (half_w + 0.003), yc, 0.024),
                    size=(0.012, 0.080, 0.016), mat_idx=2
                )

    # =========================================================================
    # 2. COMPACT END EMITTER PYLONS (Z = 0.00 .. 0.85m)
    # =========================================================================
    for sy in (-1.0, 1.0):
        ey = sy * (half_len - 0.09)
        # Weighted armored base foot (Z = 0.0 .. 0.07m)
        add_box(bm, (0.0, ey, 0.035), (0.44, 0.18, 0.070), mat_idx=0, bevel=0.008, bevel_segs=2)
        # Steel grab/deployment handle on outer face
        add_box(bm, (0.0, ey + sy * 0.105, 0.035), (0.18, 0.020, 0.020), mat_idx=1, bevel=0.003, bevel_segs=1)
        # Vertical tapered holo-projector pylon column (Z = 0.07 .. 0.82m)
        add_box(bm, (0.0, ey, 0.445), (0.095, 0.085, 0.75), mat_idx=0, bevel=0.008, bevel_segs=1)
        # Brushed steel vertical armor ribs on outer/side faces
        for sx in (-1.0, 1.0):
            add_box(bm, (sx * 0.052, ey, 0.445), (0.014, 0.055, 0.70), mat_idx=1, bevel=0.002, bevel_segs=1)
        # Inner-facing vertical holo-projector emitter aperture slit (faces inward toward strip center)
        add_box(bm, (0.0, ey - sy * 0.044, 0.48), (0.036, 0.012, 0.66), mat_idx=2)
        # Top crimson strobe beacon cap (Z = 0.82 .. 0.86m) + protective steel roll cage
        add_box(bm, (0.0, ey, 0.838), (0.088, 0.078, 0.036), mat_idx=2, bevel=0.004, bevel_segs=1)
        add_box(bm, (0.0, ey, 0.860), (0.110, 0.092, 0.012), mat_idx=1, bevel=0.002, bevel_segs=1)

    # =========================================================================
    # 3. LOW, TALL CYBERPUNK HOLO-TAPE WARNING BARRIER (Z = 0.14 .. 0.82m)
    # =========================================================================
    holo_span = total_len - 0.28  # 3.92m between emitter slits

    # Top & bottom glowing crimson border rails (solid thin volumetric holo beams)
    for z_rail, h_rail in ((0.815, 0.022), (0.768, 0.010), (0.192, 0.010), (0.145, 0.022)):
        add_box(bm, (0.0, 0.0, z_rail), (0.014, holo_span, h_rail), mat_idx=2)

    # Diagonal hazard chevron ticks along top (Z=0.77..0.81) and bottom (Z=0.15..0.19) holo bands
    num_chevrons = 24
    chev_step = (holo_span - 0.16) / num_chevrons
    for ci in range(num_chevrons):
        cy = -0.5 * (holo_span - 0.16) + (ci + 0.5) * chev_step
        for cz in (0.792, 0.168):
            add_box(
                bm, (0.0, cy, cz), (0.012, 0.060, 0.016),
                mat_idx=2, rot_euler=(math.radians(38.0), 0.0, 0.0)
            )

    # Sparse airy horizontal holo scanlines (non-occluding cyber-projection aesthetic!)
    for z_scan in (0.24, 0.32, 0.40, 0.48, 0.56, 0.64, 0.72):
        add_box(bm, (0.0, 0.0, z_scan), (0.004, holo_span, 0.0045), mat_idx=2)

    # Recalc normals for all closed solid meshes BEFORE adding single-sided holo text ribbons
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    # =========================================================================
    # 4. GIANT BOLD 3D EMISSIVE STENCIL LETTERING ("NCPD SPIKE STRIP")
    #    Height: 0.40m (Z = 0.28 .. 0.68m), spanning 3.62m along Y
    #    Readable left-to-right from BOTH +X and -X with zero bleed-through!
    # =========================================================================
    add_holo_text_line(
        bm,
        text="NCPD SPIKE STRIP",
        y_center=0.0,
        z_bot=0.28,
        char_w=0.180,
        char_h=0.400,
        char_gap=0.048,
        x_offset=0.018,
        mat_idx=3
    )

    bmesh.ops.triangulate(bm, faces=bm.faces)

    # Single clean box-projected UVMap (strictly 1 UV layer <= 2)
    uv_layer = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in f.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                u, v = co.x * 1.5 + 0.5, co.y * 0.5 + 0.5
            elif ay >= ax:
                u, v = co.x * 1.5 + 0.5, co.z * 1.5 + 0.2
            else:
                u, v = co.y * 0.5 + 0.5, co.z * 1.5 + 0.2
            loop[uv_layer].uv = (u, v)

    mesh = bpy.data.meshes.new("cb2079_spike_strip_mesh")
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new("cb2079_spike_strip", mesh)
    bpy.context.scene.collection.objects.link(obj)

    mats = [
        make_pbr_mat("mat_frame", (0.140, 0.150, 0.175), metallic=0.68, roughness=0.34),
        make_pbr_mat("mat_spikes", (0.760, 0.800, 0.850), metallic=0.95, roughness=0.18),
        make_pbr_mat("mat_holo_red", (0.980, 0.040, 0.070), metallic=0.04, roughness=0.14, emission=(1.0, 0.05, 0.08), emission_strength=5.5),
        make_pbr_mat("mat_holo_text", (1.000, 0.840, 0.520), metallic=0.02, roughness=0.12, emission=(1.0, 0.72, 0.28), emission_strength=7.5, single_sided_cull=True),
    ]
    for m in mats:
        obj.data.materials.append(m)

    for poly in obj.data.polygons:
        poly.use_smooth = False

    return obj


def setup_render_scene(obj, samples_dir):
    bm_floor = bmesh.new()
    bmesh.ops.create_grid(bm_floor, x_segments=1, y_segments=1, size=8.0)
    m_floor = bpy.data.meshes.new("floor_mesh")
    bm_floor.to_mesh(m_floor)
    bm_floor.free()
    floor_obj = bpy.data.objects.new("StudioFloor", m_floor)
    bpy.context.scene.collection.objects.link(floor_obj)
    floor_obj.data.materials.append(make_pbr_mat("asphalt_floor", (0.032, 0.035, 0.042), metallic=0.0, roughness=0.78))

    def add_area(name, loc, target, energy, size, color=(1.0, 1.0, 1.0)):
        ld = bpy.data.lights.new(name=name, type="AREA")
        ld.energy = energy
        ld.size = size
        ld.color = color
        lo = bpy.data.objects.new(name=name, object_data=ld)
        bpy.context.scene.collection.objects.link(lo)
        lo.location = Vector(loc)
        lo.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()

    add_area("Key", (2.8, 2.2, 3.0), (0.0, 0.0, 0.35), 260.0, 2.4, (0.95, 0.96, 1.0))
    add_area("Fill", (-2.8, -1.8, 2.0), (0.0, 0.0, 0.35), 140.0, 2.4, (0.72, 0.84, 1.0))
    add_area("RedWash", (0.0, 0.0, 0.55), (0.0, 0.0, 0.0), 45.0, 3.5, (1.0, 0.08, 0.10))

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
        bg.inputs["Color"].default_value = (0.02, 0.025, 0.038, 1.0)
        bg.inputs["Strength"].default_value = 0.45

    cam_data = bpy.data.cameras.new("Cam")
    cam_data.lens = 40.0
    cam = bpy.data.objects.new("Cam", cam_data)
    bpy.context.scene.collection.objects.link(cam)
    scene.camera = cam

    views = [
        # Wide +X 3/4 view framing BOTH end pylons, full "NCPD SPIKE STRIP" holo-tape, and asphalt spikes
        ("approach_posX", (5.15, -1.65, 1.35), (0.0, 0.0, 0.36)),
        # Wide -X 3/4 view confirming crisp double-sided readability & both pylons from opposite direction
        ("approach_negX", (-5.15, 1.65, 1.35), (0.0, 0.0, 0.36)),
    ]
    tmp_pngs = []
    for tag, loc, tgt in views:
        cam.location = Vector(loc)
        cam.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        out_p = os.path.join(tempfile.gettempdir(), f"cb2079_spike_{tag}.png")
        scene.render.filepath = out_p
        bpy.ops.render.render(write_still=True)
        tmp_pngs.append(out_p)

    imgs = [bpy.data.images.load(p) for p in tmp_pngs]
    w, h = imgs[0].size
    out_w, out_h = w * 2, h
    stitched = bpy.data.images.new("spike_stitched", width=out_w, height=out_h, alpha=False)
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
    final_png = os.path.join(samples_dir, "spike_strip_render.png")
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
    obj = build_spike_strip()

    assert len(obj.data.uv_layers) <= 2, f"Too many UV layers: {len(obj.data.uv_layers)}"
    print(f"[BUILD] cb2079_spike_strip: verts={len(obj.data.vertices)} polys={len(obj.data.polygons)} mats={len(obj.data.materials)} uvs={len(obj.data.uv_layers)}")

    # Split into submesh_00_LOD_1 .. submesh_03_LOD_1 for WolvenKit CLI multi-material import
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
    glb_path = os.path.join(glb_dir, "cb2079_spike_strip.glb")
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

    blend_path = os.path.join(blend_dir, "cb2079_spike_strip_v1.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)

    if os.environ.get("CB2079_SKIP_RENDER") != "1":
        png_path = setup_render_scene(obj, samples_dir)
        print(f"[RENDER] {png_path} ({os.path.getsize(png_path):,} bytes)")
    print("[DONE] cb2079_spike_strip built and rendered.")


if __name__ == "__main__":
    main()
