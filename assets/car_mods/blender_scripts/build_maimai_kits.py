"""
Cyberpunk 2079 (Patch 2.51) — Makigai MaiMai P126 Pilot Visual Mod Generator
Authoring script (100% vanilla MaiMai donor proxy + scratch parametric bpy).

Outputs:
  - %TEMP%/cb2079_blender_work/glb/cb2079_maimai_spoiler_02_gt_wing.glb
  - %TEMP%/cb2079_blender_work/glb/cb2079_maimai_spoiler_01_ducktail.glb
  - %TEMP%/cb2079_blender_work/glb/cb2079_maimai_aero_02_touge_widebody.glb
  - <repo>/assets/car_mods/samples/maimai_touge_widebody_turnaround.png
  - <repo>/assets/car_mods/samples/maimai_touge_widebody_clearance.png

Coordinates (Base-local, matching vehicle_slots :: Base on v_standard2_makigai_maimai_01_basic_01.ent):
  +Y = Front, -Y = Back, +Z = Up, +X = Right, -X = Left
  Wheel hubs: FL=(-0.745, +0.750, -0.270), FR=(+0.745, +0.750, -0.270),
              BL=(-0.745, -0.750, -0.270), BR=(+0.745, -0.750, -0.270)
  Tire outer radius (scaled 0.66 on Quartz tire): 0.2356 m -> ground plane Z = -0.506 m
"""

import os
import math
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "..", ".."))
SAMPLES_DIR = os.path.join(REPO_ROOT, "assets", "car_mods", "samples")
WORK_DIR = os.environ.get("CB2079_WORK_DIR", os.path.join(os.environ.get("TEMP", "."), "cb2079_blender_work"))
DONOR_GLB_DIR = os.path.join(WORK_DIR, "donors", "glb")
OUT_GLB_DIR = os.path.join(WORK_DIR, "glb")
BLEND_DIR = os.path.join(WORK_DIR, "blend")

os.makedirs(SAMPLES_DIR, exist_ok=True)
os.makedirs(OUT_GLB_DIR, exist_ok=True)
os.makedirs(BLEND_DIR, exist_ok=True)

# Exact measured MaiMai rig bone positions in Base-local space
BONE_OFFSETS = {
    "body":       Vector((0.0, 0.0, 0.0)),
    "bumper_f":   Vector((-0.6602,  1.1560,  0.0816)),
    "bumper_b":   Vector((-0.7681, -1.0629,  0.0816)),
    "hood_a":     Vector((0.0,     -1.1030,  0.1178)),
    "trunk_a":    Vector((-0.5242,  0.9658,  0.3660)),
    "door_fl_a":  Vector((-0.6446,  0.0233,  0.8177)),
    "door_fr_a":  Vector(( 0.6446,  0.0233,  0.8177)),
    "door_fl_b":  Vector((-0.7010,  0.2174,  0.3705)),
    "door_fr_b":  Vector(( 0.7010,  0.2174,  0.3705)),
    "door_fl_c":  Vector((-0.7850,  0.0700, -0.2562)),
    "door_fr_c":  Vector(( 0.7850,  0.0700, -0.2562)),
}

WHEEL_HUBS = [
    ("FL", Vector((-0.7450,  0.7500, -0.2700)), False),
    ("FR", Vector(( 0.7450,  0.7500, -0.2700)), True),
    ("BL", Vector((-0.7450, -0.7500, -0.2700)), False),
    ("BR", Vector(( 0.7450, -0.7500, -0.2700)), True),
]


def clear_scene():
    """Never call read_factory_settings() — preserves Blender MCP and CP2077 addon."""
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    for col in list(bpy.data.collections):
        if col != bpy.context.scene.collection:
            bpy.data.collections.remove(col)
    for blk in (
        bpy.data.meshes,
        bpy.data.armatures,
        bpy.data.materials,
        bpy.data.cameras,
        bpy.data.lights,
        bpy.data.images,
    ):
        for item in list(blk):
            if item.users == 0:
                blk.remove(item)


def make_pbr_mat(name, rgba, metallic=0.0, roughness=0.4, coat=0.0):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = roughness
        if "Coat Weight" in bsdf.inputs:
            bsdf.inputs["Coat Weight"].default_value = coat
    return mat


def import_proxy(glb_path, col, offset=Vector((0, 0, 0)), mat=None, rot_z=0.0, scale=(1, 1, 1)):
    if not os.path.exists(glb_path):
        return []
    before = set(bpy.data.objects)
    bpy.ops.io_scene_gltf.cp77(filepath=glb_path, hide_armatures=True)
    added = [o for o in bpy.data.objects if o not in before]
    meshes = []
    for o in added:
        for c in list(o.users_collection):
            c.objects.unlink(o)
        col.objects.link(o)
        if o.type == "MESH":
            o.location = offset
            o.rotation_euler = (0.0, 0.0, rot_z)
            o.scale = scale
            if mat is not None:
                o.data.materials.clear()
                o.data.materials.append(mat)
            meshes.append(o)
        else:
            bpy.data.objects.remove(o, do_unlink=True)
    return meshes


def make_world_bvh(objs):
    bm = bmesh.new()
    deps = bpy.context.evaluated_depsgraph_get()
    for o in objs:
        eo = o.evaluated_get(deps)
        me = eo.to_mesh()
        tmp = bmesh.new()
        tmp.from_mesh(me)
        bmesh.ops.transform(tmp, matrix=o.matrix_world, verts=list(tmp.verts))
        m2 = bpy.data.meshes.new("_bvh_t")
        tmp.to_mesh(m2)
        tmp.free()
        bm.from_mesh(m2)
        bpy.data.meshes.remove(m2)
        eo.to_mesh_clear()
    bm.normal_update()
    bvh = BVHTree.FromBMesh(bm)
    bm.free()
    return bvh


def append_bm(dst_bm, src_bm, xform=None):
    if xform is not None:
        bmesh.ops.transform(src_bm, matrix=xform, verts=list(src_bm.verts))
    tmp = bpy.data.meshes.new("_tmp_car")
    src_bm.to_mesh(tmp)
    src_bm.free()
    dst_bm.from_mesh(tmp)
    bpy.data.meshes.remove(tmp)


def add_extruded_profile(dst_bm, pts_yz, x0, x1, bevel_w=0.0):
    """Extrude a 2D closed polygon in (Y, Z) along X from x0 to x1."""
    bm = bmesh.new()
    r0 = [bm.verts.new((x0, y, z)) for y, z in pts_yz]
    r1 = [bm.verts.new((x1, y, z)) for y, z in pts_yz]
    n = len(pts_yz)
    for i in range(n):
        inext = (i + 1) % n
        bm.faces.new((r0[i], r0[inext], r1[inext], r1[i]))
    bm.faces.new(list(reversed(r0)))
    bm.faces.new(r1)
    if bevel_w > 1e-5:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel_w, segments=1, affect="EDGES")
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    append_bm(dst_bm, bm)


def add_swept_loft(dst_bm, sections, closed_u=True, cap_ends=True):
    """Loft a list of vertex coordinate rings [(Vector, ...), ...]."""
    bm = bmesh.new()
    rings = [[bm.verts.new(p) for p in sec] for sec in sections]
    n_u = len(rings[0])
    u_lim = n_u if closed_u else n_u - 1
    for s in range(len(rings) - 1):
        a, b = rings[s], rings[s + 1]
        for i in range(u_lim):
            inext = (i + 1) % n_u
            try:
                bm.faces.new((a[i], a[inext], b[inext], b[i]))
            except ValueError:
                pass
    if cap_ends and closed_u and len(rings) >= 2:
        try:
            bm.faces.new(list(reversed(rings[0])))
            bm.faces.new(rings[-1])
        except ValueError:
            pass
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    append_bm(dst_bm, bm)


def add_tube(dst_bm, p0, p1, r_outer, r_inner=0.0, segs=24):
    """Add a cylinder or hollow pipe from p0 to p1."""
    bm = bmesh.new()
    axis = (p1 - p0)
    length = axis.length
    if length < 1e-5:
        bm.free()
        return
    z_dir = axis.normalized()
    up = Vector((0, 0, 1)) if abs(z_dir.z) < 0.9 else Vector((0, 1, 0))
    x_dir = up.cross(z_dir).normalized()
    y_dir = z_dir.cross(x_dir).normalized()

    def ring_pts(center, rad):
        return [bm.verts.new(center + (x_dir * math.cos(2 * math.pi * i / segs) + y_dir * math.sin(2 * math.pi * i / segs)) * rad) for i in range(segs)]

    if r_inner <= 1e-5:
        r0 = ring_pts(p0, r_outer)
        r1 = ring_pts(p1, r_outer)
        for i in range(segs):
            inext = (i + 1) % segs
            bm.faces.new((r0[i], r0[inext], r1[inext], r1[i]))
        bm.faces.new(list(reversed(r0)))
        bm.faces.new(r1)
    else:
        o0, o1 = ring_pts(p0, r_outer), ring_pts(p1, r_outer)
        i0, i1 = ring_pts(p0, r_inner), ring_pts(p1, r_inner)
        for i in range(segs):
            inext = (i + 1) % segs
            bm.faces.new((o0[i], o0[inext], o1[inext], o1[i]))
            bm.faces.new((i0[inext], i0[i], i1[i], i1[inext]))
            bm.faces.new((o0[inext], o0[i], i0[i], i0[inext]))
            bm.faces.new((o1[i], o1[inext], i1[inext], i1[i]))
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    append_bm(dst_bm, bm)


def finalize_car_submesh(bm, name, mat, col, uv_paint_patch=False):
    """Box/triplanar UV0+UV1 (<=2 UV layers). For CrystalCoat paint parts, pack UVs into a clean solid-paint patch."""
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    while len(bm.loops.layers.uv) > 0:
        bm.loops.layers.uv.remove(bm.loops.layers.uv[-1])
    uv0 = bm.loops.layers.uv.new("UVMap")
    uv1 = bm.loops.layers.uv.new("UVMap_1")
    for f in bm.faces:
        fn = f.normal
        ax, ay, az = abs(fn.x), abs(fn.y), abs(fn.z)
        for l in f.loops:
            p = l.vert.co
            if ax >= ay and ax >= az:
                u, v = p.y * 0.5 + 0.5, p.z * 0.5 + 0.5
            elif ay >= ax and ay >= az:
                u, v = p.x * 0.5 + 0.5, p.z * 0.5 + 0.5
            else:
                u, v = p.x * 0.5 + 0.5, p.y * 0.5 + 0.5
            if uv_paint_patch:
                # Keep UVs cleanly inside solid primary-paint zone of maimai_exterior_poor_01_masksset.mlmask
                # (sampled from body_01 roof/panel UV island: clean glossy paint with zero trim/plastic bleed!)
                u = 0.08 + (u % 1.0) * 0.16
                v = 0.58 + (v % 1.0) * 0.16
            l[uv0].uv = (u, v)
            l[uv1].uv = (u, v)

    me = bpy.data.meshes.new(name + "_mesh")
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    me.materials.append(mat)
    obj = bpy.data.objects.new(name, me)
    col.objects.link(obj)

    es = obj.modifiers.new("EdgeSplit", "EDGE_SPLIT")
    es.split_angle = math.radians(34.0)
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


def export_static_glb(sub_objs, out_path):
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
    bpy.ops.export_scene.cp77_glb(filepath=out_path, is_skinned=False)
    for o, old_n in orig:
        o.name = old_n
    print(f"[EXPORT] {os.path.basename(out_path)} submeshes={len(sub_objs)} verts={sum(len(o.data.vertices) for o in sub_objs)}")


# ==============================================================================
# PART 1: cb2079_maimai_spoiler_02_gt_wing (Chassis-Mounted Dual-Upright Carbon GT Wing)
# ==============================================================================
def build_maimai_gt_wing(col, body_bvh, mat_carbon, mat_metal):
    bm_wing = bmesh.new()
    bm_mount = bmesh.new()

    # Cambered inverted NACA-style GT airfoil profile (chord = 0.28 m, thickness = 0.036 m, pitched -10 deg for downforce!)
    chord = 0.285
    y_le, z_le = -0.845, 1.075
    pitch = math.radians(-10.5)
    cp, sp = math.cos(pitch), math.sin(pitch)
    # Build airfoil loop in local (s in [0..1], n)
    airfoil_yz = []
    n_af = 18
    for i in range(n_af):
        t = i / (n_af - 1)
        # Upper surface (flat/slightly concave for inverted downforce wing)
        yt = 0.14 * (0.2969 * math.sqrt(t) - 0.1260 * t - 0.3516 * t**2 + 0.2843 * t**3 - 0.1015 * t**4)
        camber = -0.045 * 4.0 * t * (1.0 - t)
        s = -t * chord
        n = camber + yt * chord * 0.45
        airfoil_yz.append((y_le + s * cp - n * sp, z_le + s * sp + n * cp))
    for i in range(n_af - 2, 0, -1):
        t = i / (n_af - 1)
        yt = 0.14 * (0.2969 * math.sqrt(t) - 0.1260 * t - 0.3516 * t**2 + 0.2843 * t**3 - 0.1015 * t**4)
        camber = -0.045 * 4.0 * t * (1.0 - t)
        s = -t * chord
        n = camber - yt * chord * 1.15
        airfoil_yz.append((y_le + s * cp - n * sp, z_le + s * sp + n * cp))

    # Full-width blade (X in [-0.885, +0.885] ~ 1.03x MaiMai body width) with gentle 3D center dip
    wing_secs = []
    for x_s in (-0.885, -0.52, -0.22, 0.0, 0.22, 0.52, 0.885):
        dip = -0.014 * (1.0 - (abs(x_s) / 0.885) ** 1.6)
        sweep = -0.028 * (abs(x_s) / 0.885) ** 1.4
        wing_secs.append([Vector((x_s, y + sweep, z + dip)) for y, z in airfoil_yz])
    add_swept_loft(bm_wing, wing_secs, closed_u=True, cap_ends=True)

    # Aggressive sculpted carbon endplates at X = +-0.885
    ep_yz = [
        (-0.83, 1.00),
        (-0.82, 1.135),
        (-1.19, 1.185),
        (-1.21, 1.04),
        (-1.13, 0.985),
    ]
    for sgn in (-1.0, 1.0):
        x0 = sgn * 0.880
        x1 = sgn * 0.896
        add_extruded_profile(bm_wing, ep_yz, min(x0, x1), max(x0, x1), bevel_w=0.0025)

    # Chassis-mounted dual CNC uprights at X = +-0.34 anchored cleanly into rear tail (Z=0.02..0.24 -> Z=1.06)
    for sgn in (-1.0, 1.0):
        xu = sgn * 0.340
        # Query actual body rear Y at lower mounting height Z=0.08
        hit, _, _, _ = body_bvh.ray_cast(Vector((xu, -1.60, 0.08)), Vector((0, 1, 0)), 1.0)
        y_mount = hit.y if hit is not None else -1.12
        # Swept chassis-mount upright silhouette (clears rear window & hatch cleanly!)
        up_yz = [
            (y_mount + 0.015, 0.030),
            (y_mount - 0.055, 0.045),
            (-1.125,          0.380),
            (-1.055,          1.055),
            (-0.960,          1.050),
            (-0.955,          1.015),
            (-1.015,          0.985),
            (-1.050,          0.380),
            (y_mount + 0.020, 0.210),
        ]
        add_extruded_profile(bm_mount, up_yz, xu - 0.011, xu + 0.011, bevel_w=0.002)
        # Bolted rear chassis base flange plate + 4 exposed hex bolts
        plate_yz = [
            (y_mount + 0.025, 0.015),
            (y_mount - 0.018, 0.015),
            (y_mount - 0.018, 0.225),
            (y_mount + 0.025, 0.225),
        ]
        add_extruded_profile(bm_mount, plate_yz, xu - 0.036, xu + 0.036, bevel_w=0.002)
        # Upper CNC wing-to-upright clevis clamp
        clevis_yz = [(-0.885, 1.035), (-1.095, 1.070), (-1.095, 1.098), (-0.885, 1.062)]
        add_extruded_profile(bm_mount, clevis_yz, xu - 0.022, xu + 0.022, bevel_w=0.002)

    s0 = finalize_car_submesh(bm_wing, "gt_wing_carbon", mat_carbon, col, uv_paint_patch=False)
    s1 = finalize_car_submesh(bm_mount, "gt_wing_uprights", mat_metal, col, uv_paint_patch=False)
    return [s0, s1]


# ==============================================================================
# PART 2: cb2079_maimai_spoiler_01_ducktail (Rear Roofline/Hatch Ducktail Lip)
# ==============================================================================
def build_maimai_ducktail(col, body_bvh, mat_paint, mat_carbon):
    bm_paint = bmesh.new()
    bm_gurney = bmesh.new()

    # Swept bolted ducktail lip along rear roof edge (X in [-0.655, +0.655], anchored flush at Y=-0.67, Z=+0.95)
    # Cross-section in (Y, Z): hugs roof top, wraps rear header, kicks aggressively up/back to Y=-0.89, Z=+1.055!
    xs = [-0.655, -0.58, -0.40, -0.18, 0.0, 0.18, 0.40, 0.58, 0.655]
    duck_secs = []
    gurney_secs = []
    for x in xs:
        ax = abs(x)
        t_edge = max(0.0, (ax - 0.45) / (0.655 - 0.45))
        # Subtle sports dip in center + clean side taper
        kick_z = 0.095 - 0.014 * (1.0 - (ax / 0.655) ** 1.4) - 0.024 * (t_edge ** 1.8)
        kick_y = -0.195 + 0.040 * (t_edge ** 1.6)
        z_roof = 0.960 - 0.022 * (t_edge ** 2.0)
        y_base = -0.665 - 0.020 * (t_edge ** 1.5)
        sec = [
            Vector((x, y_base + 0.105, z_roof + 0.002)),
            Vector((x, y_base + 0.015, z_roof + 0.022)),
            Vector((x, y_base + kick_y * 0.55, z_roof + kick_z * 0.65)),
            Vector((x, y_base + kick_y, z_roof + kick_z)),
            Vector((x, y_base + kick_y + 0.010, z_roof + kick_z - 0.024)),
            Vector((x, y_base - 0.020, z_roof - 0.042)),
            Vector((x, y_base + 0.025, z_roof - 0.028)),
        ]
        duck_secs.append(sec)
        # Matte carbon wickerbill / gurney strip along trailing edge
        g_sec = [
            Vector((x, y_base + kick_y + 0.022, z_roof + kick_z - 0.006)),
            Vector((x, y_base + kick_y - 0.014, z_roof + kick_z + 0.018)),
            Vector((x, y_base + kick_y - 0.004, z_roof + kick_z + 0.024)),
            Vector((x, y_base + kick_y + 0.028, z_roof + kick_z + 0.002)),
        ]
        gurney_secs.append(g_sec)

    add_swept_loft(bm_paint, duck_secs, closed_u=True, cap_ends=True)
    add_swept_loft(bm_gurney, gurney_secs, closed_u=True, cap_ends=True)

    s0 = finalize_car_submesh(bm_paint, "ducktail_paint", mat_paint, col, uv_paint_patch=True)
    s1 = finalize_car_submesh(bm_gurney, "ducktail_carbon_gurney", mat_carbon, col, uv_paint_patch=False)
    return [s0, s1]


# ==============================================================================
# PART 3: cb2079_maimai_aero_02_touge_widebody
#   Submesh 0: Painted CrystalCoat +65mm Riveted Overfenders (4 arches!)
#   Submesh 1: Matte Carbon Front Splitter + Canards + Side Skirts + 4-Fin Rear Diffuser
#   Submesh 2: Titanium/Steel Rivets + Front Splitter Tie-Rods + Twin Exhaust Tips
# ==============================================================================
def build_maimai_touge_widebody(col, body_bvh, mat_paint, mat_carbon, mat_metal):
    bm_paint = bmesh.new()
    bm_carbon = bmesh.new()
    bm_metal = bmesh.new()

    # --- A) +65mm BODY-HUGGING RIVETED OVERFENDERS (ALL 4 ARCHES) ---
    # Fitted directly onto the MaiMai's actual fender body contour (zero floating halo above hood/beltline!)
    # while keeping inner arch opening R_in = 0.292..0.305 (arch apex Z = +0.068m) clear of +-30 deg steer + +10cm bump!
    arch_specs = [
        # (name, sgn_x, y_hub, z_center, r_in, r_out, th_start_deg, th_end_deg, flare_extra)
        ("FL", -1.0,  0.750, -0.242, 0.302, 0.365, -16.0, 196.0, 0.065),
        ("FR",  1.0,  0.750, -0.242, 0.302, 0.365, -16.0, 196.0, 0.065),
        ("BL", -1.0, -0.750, -0.242, 0.298, 0.365, -16.0, 196.0, 0.068),
        ("BR",  1.0, -0.750, -0.242, 0.298, 0.365, -16.0, 196.0, 0.068),
    ]

    for aname, sx, yh, zc, r_in, r_out, a0_deg, a1_deg, flare_w in arch_specs:
        n_seg = 30
        # First sample body surface X along the entire arch and smooth it so the upper flange hugs the body seamlessly!
        raw_x = []
        pts_meta = []
        for i in range(n_seg + 1):
            u = i / n_seg
            th = math.radians(a0_deg + u * (a1_deg - a0_deg))
            cy, sz = math.cos(th), math.sin(th)
            # Slightly taller vertical ellipse on top of arch (+2.4cm extra bump headroom while staying below hood line!)
            z_ell = 1.08 if sz > 0 else 1.0
            y_flange = yh + cy * r_out
            z_flange = max(-0.352, zc + sz * r_out * z_ell)
            hit, _, _, _ = body_bvh.ray_cast(Vector((sx * 1.40, y_flange, z_flange)), Vector((-sx, 0, 0)), 0.90)
            if hit is not None:
                xb = abs(hit.x)
            else:
                # Fallback raycast slightly lower/inward onto fender shoulder
                hit2, _, _, _ = body_bvh.ray_cast(Vector((sx * 1.40, yh + cy * (r_out - 0.03), max(-0.34, z_flange - 0.03))), Vector((-sx, 0, 0)), 0.90)
                xb = abs(hit2.x) if hit2 is not None else (0.805 if yh > 0 else 0.855)
            xb = max(0.750, min(0.868, xb))
            raw_x.append(xb)
            pts_meta.append((u, th, cy, sz, z_ell, y_flange, z_flange))

        # 2-pass smoothing on sampled body X so overfender flange flows organically over panel seams
        sm_x = list(raw_x)
        for _ in range(2):
            sm_x = [
                (0.25 * sm_x[max(0, j - 1)] + 0.50 * sm_x[j] + 0.25 * sm_x[min(n_seg, j + 1)])
                for j in range(n_seg + 1)
            ]

        sections = []
        rivet_pts = []
        for i in range(n_seg + 1):
            u, th, cy, sz, z_ell, y_flange, z_flange = pts_meta[i]
            x_body = sm_x[i]
            # Full +65mm Touge box-flare stance across the wheel arch!
            t_crown = math.sin(math.pi * max(0.0, min(1.0, u))) ** 0.30
            x_outer = x_body + flare_w * (0.65 + 0.35 * t_crown)
            x_outer = max(x_outer, 0.895 if yh > 0 else 0.922)

            y_in = yh + cy * r_in
            z_in = max(-0.355, zc + sz * r_in * z_ell)
            y_mid = yh + cy * (0.48 * r_in + 0.52 * r_out)
            z_mid = max(-0.352, zc + sz * (0.48 * r_in + 0.52 * r_out) * z_ell)

            # Flush body-hugging 6-point cross-section (tucks -2.5cm inside body skin at sec[0] -> ZERO gap!)
            sec = [
                Vector((sx * (x_body - 0.028), y_flange, z_flange)),
                Vector((sx * (x_body + 0.008), y_flange, z_flange)),
                Vector((sx * (x_outer - 0.006), y_mid,    z_mid)),
                Vector((sx * x_outer,           y_in,     z_in)),
                Vector((sx * (x_outer - 0.018), y_in,     z_in - 0.003)),
                Vector((sx * (x_body - 0.025),  y_mid,    z_mid - 0.006)),
            ]
            sections.append(sec)

            if i in (3, 6, 9, 12, 15, 18, 21, 24, 27):
                y_rv = yh + cy * (r_out - 0.014)
                z_rv = max(-0.335, zc + sz * (r_out - 0.014) * z_ell)
                rivet_pts.append((Vector((sx * (x_body + 0.014), y_rv, z_rv)), Vector((sx, cy * 0.25, sz * 0.25)).normalized()))

        add_swept_loft(bm_paint, sections, closed_u=True, cap_ends=True)

        for rp, rn in rivet_pts:
            add_tube(bm_metal, rp - rn * 0.004, rp + rn * 0.006, r_outer=0.0052, segs=8)

    # --- B) MATTE CARBON FRONT CHIN SPLITTER + END-FENCES + SUPPORT TIE-RODS ---
    # Sleek race splitter (+6.8 cm ahead of ext02_bumper_f_02 maxY=1.362 -> Y=1.430, width matching +-0.895 front flare!)
    sp_xs = [-0.895, -0.80, -0.56, -0.25, 0.0, 0.25, 0.56, 0.80, 0.895]
    sp_secs = []
    for x in sp_xs:
        ax = abs(x)
        y_front = 1.430 - 0.072 * ((ax / 0.895) ** 2.2)
        y_back = 1.035
        z_bot = -0.365
        z_top = -0.340
        sp_secs.append([
            Vector((x, y_front,         z_bot + 0.004)),
            Vector((x, y_front - 0.008, z_top)),
            Vector((x, y_back,          z_top)),
            Vector((x, y_back,          z_bot)),
        ])
    add_swept_loft(bm_carbon, sp_secs, closed_u=True, cap_ends=True)

    # Side splitter end-winglets (upturned vertical aero fences at X = +-0.895)
    wl_yz = [(1.358, -0.365), (1.330, -0.260), (1.080, -0.278), (1.050, -0.365)]
    for sgn in (-1.0, 1.0):
        x0, x1 = sgn * 0.885, sgn * 0.902
        add_extruded_profile(bm_carbon, wl_yz, min(x0, x1), max(x0, x1), bevel_w=0.002)

    # Dual stainless front splitter tie-rods anchored into front bumper lower grille
    for sgn in (-1.0, 1.0):
        add_tube(bm_metal, Vector((sgn * 0.30, 1.395, -0.342)), Vector((sgn * 0.27, 1.320, -0.175)), r_outer=0.0052, segs=10)

    # --- C) FRONT BUMPER DIVE-PLANE CANARDS (2 stacked blades per corner!) ---
    for sgn in (-1.0, 1.0):
        for z_c, y_f, y_b, w_c in [(-0.175, 1.300, 1.115, 0.082), (-0.095, 1.265, 1.110, 0.064)]:
            hit, _, _, _ = body_bvh.ray_cast(Vector((sgn * 1.25, 0.5 * (y_f + y_b), z_c)), Vector((-sgn, 0, 0)), 0.8)
            xb = abs(hit.x) if hit is not None else 0.805
            xb = max(0.755, min(0.835, xb))
            c_secs = [
                [
                    Vector((sgn * (xb - 0.015), y_f, z_c - 0.008)),
                    Vector((sgn * (xb + w_c),   y_f - 0.025, z_c - 0.002)),
                    Vector((sgn * (xb + w_c),   y_f - 0.025, z_c + 0.010)),
                    Vector((sgn * (xb - 0.015), y_f, z_c + 0.004)),
                ],
                [
                    Vector((sgn * (xb - 0.015), y_b, z_c + 0.048)),
                    Vector((sgn * (xb + w_c + 0.012), y_b, z_c + 0.056)),
                    Vector((sgn * (xb + w_c + 0.012), y_b, z_c + 0.068)),
                    Vector((sgn * (xb - 0.015), y_b, z_c + 0.060)),
                ],
            ]
            add_swept_loft(bm_carbon, c_secs, closed_u=True, cap_ends=True)

    # --- D) MATTE CARBON SIDE SKIRT BLADES + REAR SHARK-FIN WINGLETS (BRIDGES FLARES SEAMLESSLY!) ---
    for sgn in (-1.0, 1.0):
        sk_secs = []
        for y in (-0.465, -0.22, 0.0, 0.22, 0.465):
            sk_secs.append([
                Vector((sgn * 0.765, y, -0.365)),
                Vector((sgn * 0.918, y, -0.362)),
                Vector((sgn * 0.915, y, -0.336)),
                Vector((sgn * 0.765, y, -0.334)),
            ])
        add_swept_loft(bm_carbon, sk_secs, closed_u=True, cap_ends=True)
        fin_yz = [(-0.260, -0.362), (-0.462, -0.362), (-0.465, -0.235), (-0.385, -0.255)]
        x0, x1 = sgn * 0.906, sgn * 0.922
        add_extruded_profile(bm_carbon, fin_yz, min(x0, x1), max(x0, x1), bevel_w=0.002)

    # --- E) 4-FIN MATTE CARBON REAR DIFFUSER + TWIN TITANIUM EXHAUST TIPS ---
    # Rear undertray box spanning X in [-0.66, +0.66], Y in [-1.31, -0.96], angled upward toward rear!
    dif_secs = []
    for x in (-0.66, -0.45, 0.0, 0.45, 0.66):
        dif_secs.append([
            Vector((x, -0.96, -0.355)),
            Vector((x, -1.30, -0.330)),
            Vector((x, -1.28, -0.215)),
            Vector((x, -1.04, -0.215)),
        ])
    add_swept_loft(bm_carbon, dif_secs, closed_u=True, cap_ends=True)

    # 4 crisp vertical carbon diffuser strake fins!
    fin_d_yz = [(-0.98, -0.355), (-1.335, -0.355), (-1.320, -0.225), (-1.04, -0.225)]
    for xf in (-0.42, -0.14, 0.14, 0.42):
        add_extruded_profile(bm_carbon, fin_d_yz, xf - 0.009, xf + 0.009, bevel_w=0.002)

    # Twin angled thin-wall titanium exhaust tips nestled cleanly in the outer diffuser bays (X = +-0.28)!
    for sgn in (-1.0, 1.0):
        add_tube(bm_metal, Vector((sgn * 0.28, -1.06, -0.288)), Vector((sgn * 0.28, -1.335, -0.280)), r_outer=0.044, r_inner=0.036, segs=28)

    s0 = finalize_car_submesh(bm_paint, "widebody_overfenders_paint", mat_paint, col, uv_paint_patch=True)
    s1 = finalize_car_submesh(bm_carbon, "widebody_carbon_aero", mat_carbon, col, uv_paint_patch=False)
    s2 = finalize_car_submesh(bm_metal, "widebody_hardware_exhaust", mat_metal, col, uv_paint_patch=False)
    return [s0, s1, s2]


def assemble_reference_maimai(col_ref, mat_paint, mat_dark, mat_glass, mat_tire):
    """Assemble locked player_01 MaiMai reference proxy (body + ext02 bumpers/hood/trunk + doors + windows)."""
    body_objs = import_proxy(os.path.join(DONOR_GLB_DIR, "v_standard2_makigai_maimai__ext01_body_01.glb"), col_ref, BONE_OFFSETS["body"], mat_paint)
    bf_objs   = import_proxy(os.path.join(DONOR_GLB_DIR, "v_standard2_makigai_maimai__ext02_bumper_f_02.glb"), col_ref, BONE_OFFSETS["bumper_f"], mat_paint)
    bb_objs   = import_proxy(os.path.join(DONOR_GLB_DIR, "v_standard2_makigai_maimai__ext02_bumper_b_02.glb"), col_ref, BONE_OFFSETS["bumper_b"], mat_paint)
    hd_objs   = import_proxy(os.path.join(DONOR_GLB_DIR, "v_standard2_makigai_maimai__ext02_hood_02.glb"), col_ref, BONE_OFFSETS["hood_a"], mat_paint)
    tr_objs   = import_proxy(os.path.join(DONOR_GLB_DIR, "v_standard2_makigai_maimai__ext02_trunk_02.glb"), col_ref, BONE_OFFSETS["trunk_a"], mat_paint)
    dfl_objs  = import_proxy(os.path.join(DONOR_GLB_DIR, "v_standard2_makigai_maimai__ext01_door_fl_a_01.glb"), col_ref, BONE_OFFSETS["door_fl_a"], mat_paint)
    dfr_objs  = import_proxy(os.path.join(DONOR_GLB_DIR, "v_standard2_makigai_maimai__ext01_door_fr_a_01.glb"), col_ref, BONE_OFFSETS["door_fr_a"], mat_paint)
    dflb_objs = import_proxy(os.path.join(DONOR_GLB_DIR, "v_standard2_makigai_maimai__ext01_door_fl_b_01.glb"), col_ref, BONE_OFFSETS["door_fl_b"], mat_paint)
    dfrb_objs = import_proxy(os.path.join(DONOR_GLB_DIR, "v_standard2_makigai_maimai__ext01_door_fr_b_01.glb"), col_ref, BONE_OFFSETS["door_fr_b"], mat_paint)
    dflc_objs = import_proxy(os.path.join(DONOR_GLB_DIR, "v_standard2_makigai_maimai__ext01_door_fl_c_01.glb"), col_ref, BONE_OFFSETS["door_fl_c"], mat_paint)
    dfrc_objs = import_proxy(os.path.join(DONOR_GLB_DIR, "v_standard2_makigai_maimai__ext01_door_fr_c_01.glb"), col_ref, BONE_OFFSETS["door_fr_c"], mat_paint)
    ch_objs   = import_proxy(os.path.join(DONOR_GLB_DIR, "v_standard2_makigai_maimai__ext01_chassis_01.glb"), col_ref, BONE_OFFSETS["body"], mat_dark)
    wf_objs   = import_proxy(os.path.join(DONOR_GLB_DIR, "v_standard2_makigai_maimai__ext01_window_f_01.glb"), col_ref, BONE_OFFSETS["body"], mat_glass)
    wb_objs   = import_proxy(os.path.join(DONOR_GLB_DIR, "v_standard2_makigai_maimai__ext01_window_b_01.glb"), col_ref, BONE_OFFSETS["body"], mat_glass)
    wfl_objs  = import_proxy(os.path.join(DONOR_GLB_DIR, "v_standard2_makigai_maimai__ext01_window_fl_01.glb"), col_ref, BONE_OFFSETS["door_fl_a"], mat_glass)
    wfr_objs  = import_proxy(os.path.join(DONOR_GLB_DIR, "v_standard2_makigai_maimai__ext01_window_fr_01.glb"), col_ref, BONE_OFFSETS["door_fr_a"], mat_glass)

    # Mount 4 Quartz tires + our custom wheel_01_te37 rims at exact player_01 scale (0.75, 0.66, 0.66)
    # with widebody flush track stance (+42 mm outward -> local X offset +0.048 instead of +0.090)!
    wheel_parents = {}
    tire_glb = os.path.join(DONOR_GLB_DIR, "v_standard2_archer_quartz__ext01_tire_fl_01.glb")
    rim_glb  = os.path.join(OUT_GLB_DIR, "wheel_01_te37.glb")
    mat_rim_b = make_pbr_mat("prev_te37_bronze", (0.58, 0.37, 0.14, 1.0), metallic=0.88, roughness=0.26)
    mat_rim_d = make_pbr_mat("prev_te37_dark",   (0.05, 0.05, 0.06, 1.0), metallic=0.72, roughness=0.38)

    for wtag, hub_pos, is_right in WHEEL_HUBS:
        piv = bpy.data.objects.new(f"Pivot_{wtag}", None)
        col_ref.objects.link(piv)
        piv.location = hub_pos
        piv.rotation_euler = (0.0, 0.0, math.pi if is_right else 0.0)
        # Widebody flush spacer: local +0.048m (vs stock +0.090m -> +42mm wider stance inside +65mm flares!)
        w_off = Vector((0.048, 0.0, 0.0))
        w_scl = (0.75, 0.66, 0.66)
        t_objs = import_proxy(tire_glb, col_ref, w_off, mat_tire, scale=w_scl)
        r_objs = import_proxy(rim_glb, col_ref, w_off, None, scale=w_scl)
        for idx_r, ro in enumerate(sorted(r_objs, key=lambda x: x.name)):
            ro.data.materials.clear()
            ro.data.materials.append(mat_rim_b if idx_r == 0 else mat_rim_d)
        for o in t_objs + r_objs:
            o.parent = piv
        wheel_parents[wtag] = (piv, t_objs, r_objs)

    bpy.context.view_layer.update()
    solid_body = body_objs + bf_objs + bb_objs + hd_objs + tr_objs + dfl_objs + dfr_objs
    return solid_body, wheel_parents


def setup_studio(scene):
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.image_settings.file_format = "PNG"
    if scene.world is None:
        scene.world = bpy.data.worlds.new("W")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.045, 0.050, 0.065, 1.0)
    for l in list(bpy.data.lights):
        bpy.data.lights.remove(l)
    for lname, loc, en, col_l in [
        ("KeyF",  ( 2.8,  3.6, 2.8), 320, (1.00, 0.97, 0.94)),
        ("FillF", (-3.2,  2.8, 1.8), 140, (0.85, 0.92, 1.00)),
        ("KeyB",  (-2.6, -3.8, 2.7), 290, (1.00, 0.96, 0.93)),
        ("FillB", ( 3.0, -2.5, 1.6), 130, (0.88, 0.93, 1.00)),
        ("Top",   ( 0.0,  0.0, 4.2), 180, (0.96, 0.97, 1.00)),
    ]:
        ld = bpy.data.lights.new(lname, "AREA")
        ld.energy = en
        ld.size = 2.0
        ld.color = col_l
        lo = bpy.data.objects.new(lname, ld)
        scene.collection.objects.link(lo)
        lo.location = loc
        lo.rotation_euler = (Vector((0, 0, 0.2)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()

    cam_d = bpy.data.cameras.new("Cam")
    cam_d.lens = 50
    cam = bpy.data.objects.new("Cam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam
    return cam


def composite_strip(panel_paths, out_path, cols=4, rows=1):
    imgs = [bpy.data.images.load(p) for p in panel_paths]
    pw, ph = imgs[0].size[0], imgs[0].size[1]
    out_w, out_h = pw * cols, ph * rows
    out_img = bpy.data.images.new("comp", width=out_w, height=out_h, alpha=True)
    buf = [0.0] * (out_w * out_h * 4)
    for idx, im in enumerate(imgs):
        c = idx % cols
        r = (rows - 1) - (idx // cols)
        px = list(im.pixels)
        for y in range(ph):
            sr = y * pw * 4
            dr = ((r * ph + y) * out_w + c * pw) * 4
            buf[dr:dr + pw * 4] = px[sr:sr + pw * 4]
    out_img.pixels[:] = buf
    out_img.filepath_raw = out_path
    out_img.file_format = "PNG"
    out_img.save()
    for im in imgs + [out_img]:
        bpy.data.images.remove(im)
    print(f"[RENDER] Saved {out_path} ({os.path.getsize(out_path)} bytes)")


def main():
    clear_scene()
    col_ref = bpy.data.collections.new("Ref_MaiMai")
    col_gt  = bpy.data.collections.new("cb2079_maimai_spoiler_02_gt_wing")
    col_dk  = bpy.data.collections.new("cb2079_maimai_spoiler_01_ducktail")
    col_wb  = bpy.data.collections.new("cb2079_maimai_aero_02_touge_widebody")
    for c in (col_ref, col_gt, col_dk, col_wb):
        bpy.context.scene.collection.children.link(c)

    # Preview materials (CrystalCoat crimson-red paint shows widebody paint match unmistakably!)
    mat_paint  = make_pbr_mat("maimai_crystalcoat_paint", (0.58, 0.045, 0.065, 1.0), metallic=0.18, roughness=0.22, coat=0.85)
    mat_carbon = make_pbr_mat("cb2079_matte_carbon",      (0.024, 0.026, 0.032, 1.0), metallic=0.15, roughness=0.42)
    mat_metal  = make_pbr_mat("cb2079_billet_metal",      (0.42, 0.44, 0.48, 1.0), metallic=0.92, roughness=0.24)
    mat_dark   = make_pbr_mat("ref_chassis_dark",         (0.03, 0.03, 0.035, 1.0), metallic=0.20, roughness=0.65)
    mat_glass  = make_pbr_mat("ref_glass_tint",           (0.04, 0.07, 0.11, 1.0), metallic=0.10, roughness=0.12, coat=0.90)
    mat_tire   = make_pbr_mat("ref_tire_rubber",          (0.015, 0.016, 0.018, 1.0), metallic=0.0, roughness=0.78)

    solid_body, wheel_parents = assemble_reference_maimai(col_ref, mat_paint, mat_dark, mat_glass, mat_tire)
    body_bvh = make_world_bvh(solid_body)

    # Build all 3 pilot MaiMai visual mods!
    gt_subs = build_maimai_gt_wing(col_gt, body_bvh, mat_carbon, mat_metal)
    dk_subs = build_maimai_ducktail(col_dk, body_bvh, mat_paint, mat_carbon)
    wb_subs = build_maimai_touge_widebody(col_wb, body_bvh, mat_paint, mat_carbon, mat_metal)

    # Export all 3 GLBs (static 0-bone meshes in Base-local space)
    export_static_glb(gt_subs, os.path.join(OUT_GLB_DIR, "cb2079_maimai_spoiler_02_gt_wing.glb"))
    export_static_glb(dk_subs, os.path.join(OUT_GLB_DIR, "cb2079_maimai_spoiler_01_ducktail.glb"))
    export_static_glb(wb_subs, os.path.join(OUT_GLB_DIR, "cb2079_maimai_aero_02_touge_widebody.glb"))

    skip_render = (os.environ.get("CB2079_SKIP_RENDER") == "1")
    scene = bpy.context.scene
    cam = None
    if not skip_render:
        # --- VISUAL QA 1: 4-Angle Turnaround (Touge Widebody + GT Wing, ducktail hidden to avoid overlapping GT wing) ---
        for o in dk_subs:
            o.hide_render = True
            o.hide_viewport = True

        cam = setup_studio(scene)
        scene.render.resolution_x = 560
        scene.render.resolution_y = 440

        turn_shots = [
            ("front",  ( 0.00,  4.45, 0.38), (0.0, 0.0, 0.28)),
            ("three4", (-3.15,  3.35, 0.85), (0.0, 0.0, 0.28)),
            ("side",   (-4.85,  0.00, 0.36), (0.0, 0.0, 0.28)),
            ("back",   ( 0.00, -4.55, 0.48), (0.0, 0.0, 0.32)),
        ]
        t_panels = []
        for tag, loc, tgt in turn_shots:
            cam.location = loc
            cam.rotation_euler = (Vector(tgt) - cam.location).to_track_quat("-Z", "Y").to_euler()
            p = os.path.join(WORK_DIR, f"_maimai_turn_{tag}.png")
            scene.render.filepath = p
            bpy.ops.render.render(write_still=True)
            t_panels.append(p)
        composite_strip(t_panels, os.path.join(SAMPLES_DIR, "maimai_touge_widebody_turnaround.png"), cols=2, rows=2)

    # --- VISUAL QA 2: AUTOMATED WHEEL-ARCH CLEARANCE CHECK (+-30 DEG STEER + +10 CM BUMP) + DUCKTAIL & DIFFUSER CLOSE-UPS ---
    wb_bvh = make_world_bvh(wb_subs)
    piv_fl, t_fl, _ = wheel_parents["FL"]
    piv_fr, t_fr, _ = wheel_parents["FR"]
    base_fl_z = piv_fl.location.z
    base_fr_z = piv_fr.location.z

    min_clr_mm = 9999.0
    worst_cfg = None
    for steer_deg in (-30.0, 0.0, 30.0):
        for bump_m in (0.0, 0.10):
            piv_fl.location.z = base_fl_z + bump_m
            piv_fl.rotation_euler = (0.0, 0.0, math.radians(steer_deg))
            bpy.context.view_layer.update()
            # Check distance from every front-left tire vertex to widebody overfender BVH
            deps = bpy.context.evaluated_depsgraph_get()
            local_min = 9999.0
            for to in t_fl:
                eo = to.evaluated_get(deps)
                me = eo.to_mesh()
                for v in me.vertices:
                    wp = to.matrix_world @ v.co
                    loc, _, _, d = wb_bvh.find_nearest(wp)
                    if loc is not None and d * 1000.0 < local_min:
                        local_min = d * 1000.0
                eo.to_mesh_clear()
            print(f"[CLEARANCE FL] steer={steer_deg:+5.1f}deg bump={bump_m*100:4.1f}cm -> min_dist_to_widebody={local_min:.1f}mm")
            if local_min < min_clr_mm:
                min_clr_mm = local_min
                worst_cfg = (steer_deg, bump_m)
    print(f"[CLEARANCE SUMMARY] Worst-case FL clearance = {min_clr_mm:.1f}mm at steer={worst_cfg[0]:+.0f}deg, bump={worst_cfg[1]*100:.0f}cm")

    if skip_render:
        print("[SKIP_RENDER] CB2079_SKIP_RENDER=1 set; skipping MaiMai clearance sheet and .blend save.")
        return

    # Render 2x2 Clearance & Detail Sheet:
    # Panel 0 (Top-Left): FL wheel turned +30 deg & compressed +10 cm close-up!
    # Panel 1 (Top-Right): FL wheel turned -30 deg & compressed +10 cm close-up!
    # Panel 2 (Bot-Left): Rear 3/4 Diffuser + Twin Exhaust + GT Wing close-up!
    # Panel 3 (Bot-Right): Rear 3/4 Ducktail Lip Spoiler variant (GT Wing hidden, Ducktail visible)!
    c_panels = []
    # Panel 0: +30 deg steer + +10 cm bump
    piv_fl.location.z = base_fl_z + 0.10
    piv_fl.rotation_euler = (0.0, 0.0, math.radians(30.0))
    piv_fr.location.z = base_fr_z + 0.10
    piv_fr.rotation_euler = (0.0, 0.0, math.pi + math.radians(30.0))
    bpy.context.view_layer.update()
    cam.location = (-1.95, 1.65, -0.02)
    cam.rotation_euler = (Vector((-0.82, 0.78, -0.18)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    p0 = os.path.join(WORK_DIR, "_maimai_clr_0.png")
    scene.render.filepath = p0
    bpy.ops.render.render(write_still=True)
    c_panels.append(p0)

    # Panel 1: -30 deg steer + +10 cm bump
    piv_fl.rotation_euler = (0.0, 0.0, math.radians(-30.0))
    piv_fr.rotation_euler = (0.0, 0.0, math.pi + math.radians(-30.0))
    bpy.context.view_layer.update()
    cam.location = (-2.05, 0.25, -0.02)
    cam.rotation_euler = (Vector((-0.82, 0.75, -0.18)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    p1 = os.path.join(WORK_DIR, "_maimai_clr_1.png")
    scene.render.filepath = p1
    bpy.ops.render.render(write_still=True)
    c_panels.append(p1)

    # Reset wheels to neutral ride height for Panels 2 & 3
    piv_fl.location.z = base_fl_z
    piv_fl.rotation_euler = (0.0, 0.0, 0.0)
    piv_fr.location.z = base_fr_z
    piv_fr.rotation_euler = (0.0, 0.0, math.pi)
    bpy.context.view_layer.update()

    # Panel 2: Rear 3/4 Diffuser + Twin Exhaust + GT Wing
    cam.location = (-2.15, -2.55, 0.55)
    cam.rotation_euler = (Vector((0.0, -0.95, 0.25)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    p2 = os.path.join(WORK_DIR, "_maimai_clr_2.png")
    scene.render.filepath = p2
    bpy.ops.render.render(write_still=True)
    c_panels.append(p2)

    # Panel 3: Rear 3/4 Ducktail Lip Spoiler (hide GT wing, show ducktail)
    for o in gt_subs:
        o.hide_render = True; o.hide_viewport = True
    for o in dk_subs:
        o.hide_render = False; o.hide_viewport = False
    cam.location = (-1.95, -2.35, 0.85)
    cam.rotation_euler = (Vector((0.0, -0.82, 0.68)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    p3 = os.path.join(WORK_DIR, "_maimai_clr_3.png")
    scene.render.filepath = p3
    bpy.ops.render.render(write_still=True)
    c_panels.append(p3)

    composite_strip(c_panels, os.path.join(SAMPLES_DIR, "maimai_touge_widebody_clearance.png"), cols=2, rows=2)

    # Show GT wing again for saved .blend checkpoint
    for o in gt_subs:
        o.hide_render = False; o.hide_viewport = False
    for o in dk_subs:
        o.hide_render = True; o.hide_viewport = True
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND_DIR, "maimai_touge_widebody_v1.blend"))
    print("[DONE] MaiMai pilot kits built, exported, and visually audited.")


if __name__ == "__main__":
    main()
