"""
Cyberpunk 2079 (Patch 2.51) — Reusable 4-Style NFS Wheel Pack Generator
Authoring script (100% scratch parametric bpy + vanilla tire reference proxy).

Outputs:
  - %TEMP%/cb2079_blender_work/glb/wheel_01_te37.glb
  - %TEMP%/cb2079_blender_work/glb/wheel_02_mesh.glb
  - %TEMP%/cb2079_blender_work/glb/wheel_03_tuner10.glb
  - %TEMP%/cb2079_blender_work/glb/wheel_04_turbofan.glb
  - <repo>/assets/car_mods/samples/wheels_pack_render.png

Coordinate conventions (measured against v_standard2_archer_quartz__ext01_wheel_fl_02.glb):
  - Spin axis: local X
  - Outboard face: -X (X_OUT = -0.272 m), Inboard brake side: +X (X_IN = +0.028 m)
  - Forward: +Y, Up: +Z
  - Tire bead radius: R_BEAD = 0.266 m, Rim outer lip radius: R_LIP = 0.299 m
  - Non-spinning brake caliper stays on vehicle suspension bone; wheel mesh is 0-bone static.
"""

import os
import math
import bpy
import bmesh
from mathutils import Vector, Matrix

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

# Exact measured Archer Quartz wheel envelope (reused via visualScale across MaiMai, Galena, Hella, Hozuki)
X_OUT = -0.272   # Outboard face plane (-X points away from car on FL; 180-deg Z slot mirrors onto FR/BR)
X_IN = 0.024     # Inboard barrel lip (+X points toward brake hub)
X_FACE = -0.228  # Concave spoke outer plane
X_HUB = -0.172   # Recessed hub center plane (creates deep concave dish!)
R_LIP = 0.299    # Outer flange radius (matches Quartz 0.302m lip)
R_BARREL = 0.267 # Barrel outer seat inside tire bead (0.2655m)
R_INNER = 0.251  # Barrel inner diameter (clears brake calipers)


def clear_scene():
    """Never call read_factory_settings() — preserves Blender MCP and i_scene_cp77_gltf."""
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


def make_pbr_mat(name, rgba, metallic=0.85, roughness=0.28, emission=None, emission_strength=0.0):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = roughness
        if emission is not None and "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = emission
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def add_lathe_profile(bm, profile_xr, segs=64, closed=True):
    """Revolve a list of (x, r) points around the X spin axis (Y = r*cos, Z = r*sin)."""
    n_p = len(profile_xr)
    rings = []
    for x, r in profile_xr:
        ring = []
        for i in range(segs):
            th = 2.0 * math.pi * i / segs
            ring.append(bm.verts.new((x, r * math.cos(th), r * math.sin(th))))
        rings.append(ring)
    n_seg_p = n_p if closed else n_p - 1
    for p in range(n_seg_p):
        r0 = rings[p]
        r1 = rings[(p + 1) % n_p]
        for i in range(segs):
            inext = (i + 1) % segs
            try:
                bm.faces.new((r0[i], r0[inext], r1[inext], r1[i]))
            except ValueError:
                pass


def add_box_transformed(bm, size_xyz, matrix):
    """Create a beveled box primitive transformed by matrix."""
    ret = bmesh.ops.create_cube(bm, size=1.0)
    verts = ret["verts"]
    bmesh.ops.scale(bm, vec=Vector(size_xyz), verts=verts)
    edges = list({e for v in verts for e in v.link_edges})
    bmesh.ops.bevel(bm, geom=edges, offset=min(size_xyz) * 0.14, segments=1, affect="EDGES")
    # Collect all vertices after bevel via connected component walk
    all_v = set(verts)
    for e in edges:
        if e.is_valid:
            all_v.update(e.verts)
    # Better: use separate temp bmesh for exact transform isolation
    return verts


def append_primitive_bm(dst_bm, src_bm, xform=None):
    if xform is not None:
        bmesh.ops.transform(src_bm, matrix=xform, verts=list(src_bm.verts))
    tmp = bpy.data.meshes.new("_tmp_w")
    src_bm.to_mesh(tmp)
    src_bm.free()
    dst_bm.from_mesh(tmp)
    bpy.data.meshes.remove(tmp)


def add_spoke_bar(dst_bm, r0, r1, x0, x1, w0, w1, thick0, thick1, angle_rad, offset_t0=0.0, offset_t1=0.0):
    """Build a crisp tapered, concave 3D spoke bar along radial direction angle_rad in YZ plane."""
    bm = bmesh.new()
    ca, sa = math.cos(angle_rad), math.sin(angle_rad)
    # Radial unit (0, ca, sa), tangential unit (0, -sa, ca)
    def pt(x, r, t):
        return Vector((x, r * ca - t * sa, r * sa + t * ca))

    # 3 longitudinal stations (root, mid-concave, outer-lip) for sleek forged taper
    stations = [
        (r0, x0, w0 * 0.5, thick0 * 0.5, offset_t0),
        (0.5 * (r0 + r1), 0.55 * x0 + 0.45 * x1 - 0.006, 0.5 * (w0 + w1) * 0.46, 0.5 * (thick0 + thick1) * 0.48, 0.5 * (offset_t0 + offset_t1)),
        (r1, x1, w1 * 0.5, thick1 * 0.5, offset_t1),
    ]
    rings = []
    for r, x, hw, ht, ot in stations:
        # 6-point chamfered hex cross-section for crisp specular catchlights
        c = [
            pt(x - ht, r, ot - hw * 0.78),
            pt(x - ht * 0.4, r, ot - hw),
            pt(x + ht, r, ot - hw * 0.85),
            pt(x + ht, r, ot + hw * 0.85),
            pt(x - ht * 0.4, r, ot + hw),
            pt(x - ht, r, ot + hw * 0.78),
        ]
        rings.append([bm.verts.new(p) for p in c])

    n_c = 6
    for s in range(len(rings) - 1):
        a, b = rings[s], rings[s + 1]
        for k in range(n_c):
            kn = (k + 1) % n_c
            bm.faces.new((a[k], b[k], b[kn], a[kn]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    append_primitive_bm(dst_bm, bm)


def add_cylinder_x(dst_bm, x_min, x_max, r_outer, r_inner=0.0, segs=32, center_yz=(0.0, 0.0)):
    bm = bmesh.new()
    cy, cz = center_yz
    if r_inner <= 1e-5:
        r0 = [bm.verts.new((x_min, cy + r_outer * math.cos(2 * math.pi * i / segs), cz + r_outer * math.sin(2 * math.pi * i / segs))) for i in range(segs)]
        r1 = [bm.verts.new((x_max, cy + r_outer * math.cos(2 * math.pi * i / segs), cz + r_outer * math.sin(2 * math.pi * i / segs))) for i in range(segs)]
        for i in range(segs):
            inext = (i + 1) % segs
            bm.faces.new((r0[i], r0[inext], r1[inext], r1[i]))
        bm.faces.new(list(reversed(r0)))
        bm.faces.new(r1)
    else:
        prof = [(x_min, r_inner), (x_min, r_outer), (x_max, r_outer), (x_max, r_inner)]
        rings = []
        for x, r in prof:
            rings.append([bm.verts.new((x, cy + r * math.cos(2 * math.pi * i / segs), cz + r * math.sin(2 * math.pi * i / segs))) for i in range(segs)])
        for p in range(4):
            a, b = rings[p], rings[(p + 1) % 4]
            for i in range(segs):
                inext = (i + 1) % segs
                bm.faces.new((a[i], a[inext], b[inext], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    append_primitive_bm(dst_bm, bm)


def add_lug_nuts(dst_bm, count=5, pcd_r=0.064, x_base=-0.188, x_tip=-0.214, nut_r=0.0115):
    for i in range(count):
        th = 2.0 * math.pi * i / count + math.pi / count
        add_cylinder_x(dst_bm, x_tip, x_base, nut_r, 0.0, segs=6, center_yz=(pcd_r * math.cos(th), pcd_r * math.sin(th)))


def finalize_submesh(bm, name, mat, col):
    """Apply clean planar/cylindrical UV0+UV1 (<= 2 UV layers), recalc normals, weighted smooth + EDGE_SPLIT."""
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    while len(bm.loops.layers.uv) > 0:
        bm.loops.layers.uv.remove(bm.loops.layers.uv[-1])
    uv0 = bm.loops.layers.uv.new("UVMap")
    uv1 = bm.loops.layers.uv.new("UVMap_1")
    for f in bm.faces:
        for l in f.loops:
            p = l.vert.co
            u = 0.5 + p.y / (2.0 * R_LIP + 0.02)
            v = 0.5 + p.z / (2.0 * R_LIP + 0.02)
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

    # Enforce <= 2 UV layers with canonical names
    while len(obj.data.uv_layers) > 2:
        obj.data.uv_layers.remove(obj.data.uv_layers[-1])
    obj.data.uv_layers[0].name = "UVMap"
    obj.data.uv_layers[1].name = "UVMap_1"
    return obj


def export_wheel_glb(sub_objs, out_path):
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
# 1) wheel_01_te37 — Kusanagi 5-Spoke Concave Bronze TE37
# ==============================================================================
def build_wheel_01_te37(col):
    mat_bronze = make_pbr_mat("te37_bronze", (0.58, 0.37, 0.14, 1.0), metallic=0.88, roughness=0.26)
    mat_dark = make_pbr_mat("te37_barrel_dark", (0.055, 0.058, 0.068, 1.0), metallic=0.72, roughness=0.38)

    bm_face = bmesh.new()
    bm_dark = bmesh.new()

    # Deep concave stepped outer bronze lip
    lip_prof = [
        (X_OUT, R_LIP),
        (X_OUT - 0.002, R_LIP - 0.008),
        (X_OUT + 0.012, R_LIP - 0.018),
        (X_OUT + 0.044, R_INNER + 0.004),
        (X_OUT + 0.052, R_INNER),
        (X_OUT + 0.052, R_BARREL),
        (X_OUT + 0.014, R_BARREL + 0.008),
        (X_OUT + 0.005, R_LIP),
    ]
    add_lathe_profile(bm_face, lip_prof, segs=64, closed=True)

    # Inner dark barrel (clears brake hub)
    barrel_prof = [
        (X_OUT + 0.048, R_INNER),
        (X_IN - 0.012, R_INNER),
        (X_IN, R_LIP - 0.004),
        (X_IN + 0.004, R_LIP - 0.004),
        (X_IN - 0.008, R_BARREL),
        (X_OUT + 0.048, R_BARREL),
    ]
    add_lathe_profile(bm_dark, barrel_prof, segs=64, closed=True)

    # Recessed center hub bowl (bronze) + dark center cap & 5 lug nuts
    add_cylinder_x(bm_face, X_HUB - 0.022, X_HUB + 0.024, 0.096, 0.036, segs=40)
    add_cylinder_x(bm_dark, X_HUB - 0.026, X_HUB + 0.020, 0.038, 0.0, segs=28)
    add_lug_nuts(bm_dark, count=5, pcd_r=0.064, x_base=X_HUB - 0.018, x_tip=X_HUB - 0.042, nut_r=0.011)

    # 5 iconic wide flat-faced concave TE37 spokes!
    for i in range(5):
        ang = 2.0 * math.pi * i / 5.0 + math.pi * 0.1
        add_spoke_bar(
            bm_face,
            r0=0.082, r1=R_INNER + 0.014,
            x0=X_HUB - 0.008, x1=X_FACE - 0.010,
            w0=0.054, w1=0.046,
            thick0=0.024, thick1=0.020,
            angle_rad=ang,
        )

    s0 = finalize_submesh(bm_face, "te37_bronze_face", mat_bronze, col)
    s1 = finalize_submesh(bm_dark, "te37_dark_barrel", mat_dark, col)
    return [s0, s1]


# ==============================================================================
# 2) wheel_02_mesh — Carbon Deep-Dish 16-Spoke Gold Cross-Mesh + Chrome Lip
# ==============================================================================
def build_wheel_02_mesh(col):
    mat_gold = make_pbr_mat("mesh_gold_center", (0.78, 0.56, 0.12, 1.0), metallic=0.92, roughness=0.22)
    mat_chrome = make_pbr_mat("mesh_chrome_lip", (0.86, 0.88, 0.92, 1.0), metallic=0.98, roughness=0.08)

    bm_gold = bmesh.new()
    bm_chrome = bmesh.new()

    # Stepped multi-piece polished chrome deep-dish lip + full barrel
    dish_prof = [
        (X_OUT, R_LIP),
        (X_OUT, R_LIP - 0.012),
        (X_OUT + 0.022, R_LIP - 0.020),
        (X_OUT + 0.028, R_LIP - 0.032),
        (X_OUT + 0.072, R_INNER + 0.002),
        (X_IN - 0.012, R_INNER),
        (X_IN, R_LIP - 0.004),
        (X_IN + 0.004, R_LIP - 0.004),
        (X_IN - 0.008, R_BARREL),
        (X_OUT + 0.016, R_BARREL + 0.006),
        (X_OUT + 0.004, R_LIP),
    ]
    add_lathe_profile(bm_chrome, dish_prof, segs=64, closed=True)

    # Gold outer mounting ring + 24 perimeter 3-piece bolts (chrome)
    x_spider = X_OUT + 0.068
    add_cylinder_x(bm_gold, x_spider - 0.014, x_spider + 0.012, R_INNER + 0.008, R_INNER - 0.016, segs=48)
    for i in range(24):
        th = 2.0 * math.pi * i / 24.0
        r_b = R_INNER - 0.004
        add_cylinder_x(bm_chrome, x_spider - 0.022, x_spider - 0.012, 0.0055, 0.0, segs=8, center_yz=(r_b * math.cos(th), r_b * math.sin(th)))

    # Center hub + motorsport center-lock hex nut
    add_cylinder_x(bm_gold, x_spider - 0.018, x_spider + 0.022, 0.082, 0.042, segs=36)
    add_cylinder_x(bm_chrome, x_spider - 0.036, x_spider - 0.012, 0.044, 0.0, segs=6)

    # 8 Y-pairs = 16 criss-crossing fine mesh spokes!
    for i in range(8):
        base_ang = 2.0 * math.pi * i / 8.0
        for sgn in (-1.0, 1.0):
            add_spoke_bar(
                bm_gold,
                r0=0.072, r1=R_INNER - 0.004,
                x0=x_spider - 0.002, x1=x_spider - 0.004,
                w0=0.016, w1=0.013,
                thick0=0.018, thick1=0.015,
                angle_rad=base_ang + sgn * 0.14,
                offset_t0=-sgn * 0.016,
                offset_t1=sgn * 0.028,
            )

    s0 = finalize_submesh(bm_gold, "mesh_gold_spider", mat_gold, col)
    s1 = finalize_submesh(bm_chrome, "mesh_chrome_barrel", mat_chrome, col)
    return [s0, s1]


# ==============================================================================
# 3) wheel_03_tuner10 — Arasaka 10-Spoke Forged Gunmetal + Crimson Time-Attack Lip
# ==============================================================================
def build_wheel_03_tuner10(col):
    mat_gun = make_pbr_mat("tuner10_gunmetal", (0.12, 0.14, 0.18, 1.0), metallic=0.90, roughness=0.24)
    mat_red = make_pbr_mat("tuner10_red_stripe", (0.78, 0.015, 0.03, 1.0), metallic=0.22, roughness=0.20)

    bm_gun = bmesh.new()
    bm_red = bmesh.new()

    # Main forged gunmetal barrel
    barrel_prof = [
        (X_OUT + 0.008, R_LIP - 0.014),
        (X_OUT + 0.036, R_INNER),
        (X_IN - 0.012, R_INNER),
        (X_IN, R_LIP - 0.004),
        (X_IN + 0.004, R_LIP - 0.004),
        (X_IN - 0.008, R_BARREL),
        (X_OUT + 0.014, R_BARREL + 0.006),
        (X_OUT + 0.008, R_LIP - 0.006),
    ]
    add_lathe_profile(bm_gun, barrel_prof, segs=64, closed=True)

    # Crisp red time-attack outer lip ring!
    red_prof = [
        (X_OUT, R_LIP),
        (X_OUT - 0.002, R_LIP - 0.013),
        (X_OUT + 0.010, R_LIP - 0.015),
        (X_OUT + 0.010, R_LIP - 0.002),
    ]
    add_lathe_profile(bm_red, red_prof, segs=64, closed=True)
    # Matching crimson center cap halo
    add_cylinder_x(bm_red, X_HUB - 0.028, X_HUB - 0.020, 0.044, 0.034, segs=32)

    # Hub + 5 lugs
    add_cylinder_x(bm_gun, X_HUB - 0.024, X_HUB + 0.022, 0.088, 0.0, segs=36)
    add_lug_nuts(bm_gun, count=5, pcd_r=0.062, x_base=X_HUB - 0.020, x_tip=X_HUB - 0.038, nut_r=0.010)

    # 10 razor-thin forged split-5 (10-spoke) concave track spokes
    for i in range(10):
        ang = 2.0 * math.pi * i / 10.0
        add_spoke_bar(
            bm_gun,
            r0=0.076, r1=R_INNER + 0.014,
            x0=X_HUB - 0.010, x1=X_OUT + 0.016,
            w0=0.022, w1=0.015,
            thick0=0.020, thick1=0.016,
            angle_rad=ang,
        )

    s0 = finalize_submesh(bm_gun, "tuner10_gunmetal", mat_gun, col)
    s1 = finalize_submesh(bm_red, "tuner10_red_stripe", mat_red, col)
    return [s0, s1]


# ==============================================================================
# 4) wheel_04_turbofan — Night City Aero Carbon Turbofan + Cooling Vanes + Neon Cyan Ring
# ==============================================================================
def build_wheel_04_turbofan(col):
    mat_carbon = make_pbr_mat("turbofan_carbon", (0.018, 0.020, 0.026, 1.0), metallic=0.14, roughness=0.44)
    mat_metal = make_pbr_mat("turbofan_metal", (0.10, 0.12, 0.15, 1.0), metallic=0.86, roughness=0.26)
    mat_cyan = make_pbr_mat("turbofan_cyan", (0.01, 0.85, 0.96, 1.0), metallic=0.10, roughness=0.18,
                            emission=(0.01, 0.85, 0.96, 1.0), emission_strength=2.4)

    bm_carb = bmesh.new()
    bm_met = bmesh.new()
    bm_cyan = bmesh.new()

    # Inner dark alloy barrel
    barrel_prof = [
        (X_OUT + 0.024, R_INNER),
        (X_IN - 0.012, R_INNER),
        (X_IN, R_LIP - 0.004),
        (X_IN + 0.004, R_LIP - 0.004),
        (X_IN - 0.008, R_BARREL),
        (X_OUT + 0.014, R_BARREL + 0.006),
        (X_OUT + 0.020, R_INNER),
    ]
    add_lathe_profile(bm_met, barrel_prof, segs=64, closed=True)

    # Full-face matte carbon aero disc cover (recessed slightly behind cyan lip!)
    disc_prof = [
        (X_OUT + 0.010, R_LIP - 0.016),
        (X_OUT + 0.018, 0.088),
        (X_OUT + 0.036, 0.088),
        (X_OUT + 0.032, R_INNER + 0.004),
    ]
    add_lathe_profile(bm_carb, disc_prof, segs=64, closed=True)

    # 12 directional 3D angled cooling extractor blades swept around the aero disc!
    for i in range(12):
        ang = 2.0 * math.pi * i / 12.0
        add_spoke_bar(
            bm_carb,
            r0=0.095, r1=R_LIP - 0.022,
            x0=X_OUT + 0.010, x1=X_OUT + 0.004,
            w0=0.016, w1=0.022,
            thick0=0.014, thick1=0.012,
            angle_rad=ang,
            offset_t0=0.0,
            offset_t1=0.048,  # directional swept turbine angle!
        )

    # Center machined lock hub
    add_cylinder_x(bm_met, X_OUT + 0.002, X_OUT + 0.044, 0.084, 0.0, segs=36)
    add_cylinder_x(bm_met, X_OUT - 0.012, X_OUT + 0.004, 0.046, 0.0, segs=6)

    # Neon Cyber-Cyan outer aero flange ring + center cap halo!
    cyan_prof = [
        (X_OUT - 0.002, R_LIP),
        (X_OUT - 0.004, R_LIP - 0.018),
        (X_OUT + 0.010, R_LIP - 0.018),
        (X_OUT + 0.010, R_LIP),
    ]
    add_lathe_profile(bm_cyan, cyan_prof, segs=64, closed=True)
    add_cylinder_x(bm_cyan, X_OUT - 0.004, X_OUT + 0.005, 0.086, 0.072, segs=40)

    s0 = finalize_submesh(bm_carb, "turbofan_carbon_disc", mat_carbon, col)
    s1 = finalize_submesh(bm_met, "turbofan_metal_barrel", mat_metal, col)
    s2 = finalize_submesh(bm_cyan, "turbofan_cyan_ring", mat_cyan, col)
    return [s0, s1, s2]


def main():
    clear_scene()
    builders = [
        ("wheel_01_te37", build_wheel_01_te37),
        ("wheel_02_mesh", build_wheel_02_mesh),
        ("wheel_03_tuner10", build_wheel_03_tuner10),
        ("wheel_04_turbofan", build_wheel_04_turbofan),
    ]

    wheel_groups = []
    for name, fn in builders:
        col = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(col)
        subs = fn(col)
        export_wheel_glb(subs, os.path.join(OUT_GLB_DIR, f"{name}.glb"))
        wheel_groups.append((name, col, subs))

    if os.environ.get("CB2079_SKIP_RENDER") == "1":
        print("[SKIP_RENDER] CB2079_SKIP_RENDER=1 set; skipping wheels_pack_render.png and .blend save.")
        return

    # Load donor Quartz tire as visual reference wrapper for each wheel in the 2x2 showcase render!
    tire_glb = os.path.join(DONOR_GLB_DIR, "v_standard2_archer_quartz__ext01_tire_fl_01.glb")
    mat_tire = make_pbr_mat("ref_tire_rubber", (0.014, 0.015, 0.017, 1.0), metallic=0.0, roughness=0.78)
    tire_template = None
    if os.path.exists(tire_glb):
        before = set(bpy.data.objects)
        bpy.ops.io_scene_gltf.cp77(filepath=tire_glb, hide_armatures=True)
        added = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
        for o in added:
            o.data.materials.clear()
            o.data.materials.append(mat_tire)
        tire_template = added

    # Arrange 4 wheels in a crisp 2x2 showcase grid facing camera (-X outboard -> rotate +90 deg around Z so face points +Y!)
    # Wait: outboard face is -X. Rotating +90 deg around Z sends (-1, 0, 0) -> (0, -1, 0); rotating -90 deg around Z sends (-1, 0, 0) -> (0, +1, 0)!
    # Better: place camera at (-X, +Y, +Z) 3/4 view per wheel and render 4 crisp panels composited 2x2!
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 560
    scene.render.resolution_y = 560
    scene.render.image_settings.file_format = "PNG"
    if scene.world is None:
        scene.world = bpy.data.worlds.new("W")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.030, 0.035, 0.048, 1.0)

    for l in list(bpy.data.lights):
        bpy.data.lights.remove(l)
    for lname, loc, en, col_l in [
        ("Key", (-1.8, 1.1, 1.3), 155, (1.0, 0.97, 0.94)),
        ("Fill", (-1.5, -1.2, 0.8), 60, (0.82, 0.90, 1.0)),
        ("Rim", (0.6, 0.2, 1.6), 95, (0.95, 0.98, 1.0)),
    ]:
        ld = bpy.data.lights.new(lname, "AREA")
        ld.energy = en
        ld.size = 1.1
        ld.color = col_l
        lo = bpy.data.objects.new(lname, ld)
        scene.collection.objects.link(lo)
        lo.location = loc
        lo.rotation_euler = (Vector((-0.14, 0.0, 0.0)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()

    cam_d = bpy.data.cameras.new("Cam")
    cam_d.lens = 68
    cam = bpy.data.objects.new("Cam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.location = (-1.38, 0.58, 0.28)
    cam.rotation_euler = (Vector((-0.14, 0.0, 0.0)) - cam.location).to_track_quat("-Z", "Y").to_euler()

    panel_paths = []
    for idx, (wname, col, subs) in enumerate(wheel_groups):
        for j, (_, _, s_list) in enumerate(wheel_groups):
            for o in s_list:
                o.hide_render = (j != idx)
                o.hide_viewport = (j != idx)
        p = os.path.join(WORK_DIR, f"_wheel_panel_{idx}.png")
        scene.render.filepath = p
        bpy.ops.render.render(write_still=True)
        panel_paths.append(p)

    # Composite 2x2 grid into assets/car_mods/samples/wheels_pack_render.png
    imgs = [bpy.data.images.load(p) for p in panel_paths]
    pw, ph = imgs[0].size[0], imgs[0].size[1]
    out_w, out_h = pw * 2, ph * 2
    out_img = bpy.data.images.new("wheels_pack_2x2", width=out_w, height=out_h, alpha=True)
    buf = [0.0] * (out_w * out_h * 4)
    # Row 0 (top in image = y in [ph..2*ph]): wheel 0 (left), wheel 1 (right)
    # Row 1 (bottom = y in [0..ph]): wheel 2 (left), wheel 3 (right)
    coords = [(0, ph), (pw, ph), (0, 0), (pw, 0)]
    for im, (ox, oy) in zip(imgs, coords):
        px = list(im.pixels)
        for y in range(ph):
            sr = y * pw * 4
            dr = ((oy + y) * out_w + ox) * 4
            buf[dr:dr + pw * 4] = px[sr:sr + pw * 4]
    out_img.pixels[:] = buf
    final_png = os.path.join(SAMPLES_DIR, "wheels_pack_render.png")
    out_img.filepath_raw = final_png
    out_img.file_format = "PNG"
    out_img.save()
    for im in imgs + [out_img]:
        bpy.data.images.remove(im)

    # Unhide all wheels laid out nicely before saving .blend checkpoint
    for idx, (_, _, s_list) in enumerate(wheel_groups):
        for o in s_list:
            o.hide_render = False
            o.hide_viewport = False
            o.location = (0.0, (idx - 1.5) * 0.85, 0.0)
    if tire_template:
        for t in tire_template:
            t.hide_viewport = True
            t.hide_render = True
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND_DIR, "wheels_pack_v1.blend"))
    print(f"[DONE] Saved {final_png} ({os.path.getsize(final_png)} bytes)")


if __name__ == "__main__":
    main()
