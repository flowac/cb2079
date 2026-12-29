"""
Shared procedural geometry, donor-loading, BVH raycast overfender,
automated +/-30 deg steer x +10cm bump clearance audit, and 2x2 QA render helpers
for Cyberpunk 2079 (Patch 2.51) custom vehicle visual mods.

100% vanilla-donor-anchored + scratch procedural bpy (zero third-party assets).
"""

import json
import math
import os
import struct
import tempfile
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree


def collect_gltf_real_meshes(objs):
    """
    Filter out Blender glTF importer armature bone-shape placeholder meshes (e.g. 42-vert
    'Icosphere' objects placed in 'glTF_not_exported' collection or referenced by pose_bone.custom_shape).
    """
    custom_shapes = set()
    for o in objs:
        if o.type == "ARMATURE" and o.pose is not None:
            for pb in o.pose.bones:
                if pb.custom_shape is not None:
                    custom_shapes.add(pb.custom_shape)
    out = []
    for o in objs:
        if o.type != "MESH" or o.data is None:
            continue
        if o in custom_shapes:
            continue
        if o.name.startswith("Icosphere") or (o.data.name and o.data.name.startswith("Icosphere")):
            continue
        if any(c.name == "glTF_not_exported" for c in o.users_collection):
            continue
        out.append(o)
    return out


def assert_gltf_vertex_budget(glb_path, max_verts=58000):
    """
    Read the actual exported binary .glb JSON chunk and assert that EVERY primitive
    POSITION accessor vertex count (true post-UV/sharp-normal/tangent-split count)
    is strictly < max_verts (default 58,000 < REDengine/WolvenKit 65,535 uint16 cap).
    """
    assert os.path.exists(glb_path), f"GLB missing for vertex budget check: {glb_path}"
    with open(glb_path, "rb") as fh:
        header = fh.read(12)
        assert len(header) == 12 and header[:4] == b"glTF", f"Invalid GLB header: {glb_path}"
        chunk_len, chunk_type = struct.unpack("<II", fh.read(8))
        assert chunk_type == 0x4E4F534A, f"First GLB chunk is not JSON: {glb_path}"
        gltf = json.loads(fh.read(chunk_len).decode("utf-8"))

    accessors = gltf.get("accessors", [])
    meshes = gltf.get("meshes", [])
    worst = 0
    worst_name = ""
    for m_idx, mesh in enumerate(meshes):
        m_name = mesh.get("name", f"mesh_{m_idx}")
        for p_idx, prim in enumerate(mesh.get("primitives", [])):
            pos_acc_idx = prim.get("attributes", {}).get("POSITION")
            if pos_acc_idx is not None and 0 <= pos_acc_idx < len(accessors):
                vcnt = int(accessors[pos_acc_idx].get("count", 0))
                if vcnt > worst:
                    worst = vcnt
                    worst_name = f"{m_name}[prim {p_idx}]"
                assert vcnt < max_verts, (
                    f"REDengine 16-bit vertex budget EXCEEDED in {os.path.basename(glb_path)} "
                    f"({m_name}[prim {p_idx}]): {vcnt} verts >= {max_verts}!"
                )
    print(f"  [GLTF VERT BUDGET PASS] {os.path.basename(glb_path)}: max_submesh_verts={worst} ({worst_name}) < {max_verts}")
    return worst


def get_paths():
    repo_root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
    work_dir = os.environ.get("CB2079_WORK_DIR") or os.path.join(tempfile.gettempdir(), "cb2079_blender_work")
    donors_glb = os.path.join(work_dir, "donors", "glb")
    cr2w_dir = os.path.join(work_dir, "cr2w")
    glb_dir = os.path.join(work_dir, "glb")
    blend_dir = os.path.join(work_dir, "blend")
    samples_dir = os.path.join(repo_root, "assets", "car_mods", "samples")
    for d in (glb_dir, blend_dir, samples_dir):
        os.makedirs(d, exist_ok=True)
    return repo_root, work_dir, donors_glb, cr2w_dir, glb_dir, blend_dir, samples_dir


def clear_scene():
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    for db in (bpy.data.meshes, bpy.data.materials, bpy.data.cameras, bpy.data.lights, bpy.data.images):
        for item in list(db):
            if item.users == 0:
                db.remove(item)


def load_rig_base_rel(cr2w_dir, rig_json_name):
    path = os.path.join(cr2w_dir, rig_json_name)
    with open(path, "r", encoding="utf-8") as fh:
        rc = json.load(fh)["Data"]["RootChunk"]
    names = [x["$value"] for x in rc["boneNames"]]
    parents = rc["boneParentIndexes"]
    xforms = rc["boneTransforms"]
    wp = {}
    for i in range(len(names)):
        t = xforms[i]["Translation"]
        p = int(parents[i])
        if p >= 0 and p in wp:
            wp[i] = (wp[p][0] + t["X"], wp[p][1] + t["Y"], wp[p][2] + t["Z"])
        else:
            wp[i] = (t["X"], t["Y"], t["Z"])
    bi = names.index("Base")
    bw = wp[bi]
    rel = {names[i]: Vector((wp[i][0] - bw[0], wp[i][1] - bw[1], wp[i][2] - bw[2])) for i in range(len(names))}
    return bw, rel


def make_pbr_mat(name, color, metallic=0.0, roughness=0.45, clearcoat=0.0, emission=None, emission_strength=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if clearcoat > 0.0 and "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = clearcoat
        bsdf.inputs["Coat Roughness"].default_value = 0.06
    if emission is not None and emission_strength > 0.0:
        if "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
            bsdf.inputs["Emission Strength"].default_value = emission_strength
        elif "Emission" in bsdf.inputs:
            bsdf.inputs["Emission"].default_value = (*emission, 1.0)
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def import_donor_parts(donors_glb, rel_bones, part_specs, body_mat, trim_mat=None):
    """Import donor GLBs positioned at their exact Base-local rig bone offsets."""
    imported = []
    for glb_stem, bone_name, mode in part_specs:
        p = os.path.join(donors_glb, glb_stem + ".glb")
        if not os.path.exists(p):
            print(f"  [WARN] Missing donor GLB: {p}")
            continue
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=p)
        new_objs = [o for o in bpy.data.objects if o not in before]
        off = rel_bones.get(bone_name, Vector((0.0, 0.0, 0.0)))
        for o in new_objs:
            if o.parent is None:
                o.location = o.location + off
        bpy.context.view_layer.update()
        for o in new_objs:
            if o.type == "MESH":
                # Keep clean proxy shading
                o.data.materials.clear()
                if mode == "trim" and trim_mat is not None:
                    o.data.materials.append(trim_mat)
                else:
                    o.data.materials.append(body_mat)
                imported.append(o)
    return imported


def build_bvh_from_objects(objs):
    verts = []
    polys = []
    v_off = 0
    for o in objs:
        mw = o.matrix_world
        me = o.data
        for v in me.vertices:
            verts.append(mw @ v.co)
        for p in me.polygons:
            if len(p.vertices) == 3:
                polys.append((p.vertices[0] + v_off, p.vertices[1] + v_off, p.vertices[2] + v_off))
            elif len(p.vertices) >= 4:
                v0 = p.vertices[0] + v_off
                for k in range(1, len(p.vertices) - 1):
                    polys.append((v0, p.vertices[k] + v_off, p.vertices[k + 1] + v_off))
        v_off += len(me.vertices)
    return BVHTree.FromPolygons(verts, polys)


def sample_body_x(bvh, y, z, fallback_x, side_sign=1.0):
    """Raycast inward from outside (+side_sign * 2.0) to find exact donor body X at (y, z)."""
    origin = Vector((side_sign * 2.2, y, z))
    direction = Vector((-side_sign, 0.0, 0.0))
    loc, _, _, _ = bvh.ray_cast(origin, direction, 2.0)
    if loc is not None:
        ax = abs(loc.x)
        if fallback_x - 0.14 <= ax <= fallback_x + 0.14:
            return ax
    return fallback_x


def add_box(bm, center, size, mat_idx=0, rot_euler=(0.0, 0.0, 0.0), bevel=0.0, bevel_segs=2):
    mat = (
        Matrix.Translation(Vector(center))
        @ Euler(rot_euler, "XYZ").to_matrix().to_4x4()
        @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
    )
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=mat)
    vset = set(res["verts"])
    edges = [e for e in bm.edges if e.verts[0] in vset and e.verts[1] in vset]
    for f in bm.faces:
        if all(v in vset for v in f.verts):
            f.material_index = mat_idx
    if bevel > 0.0 and edges:
        bres = bmesh.ops.bevel(
            bm, geom=edges, offset=bevel, segments=bevel_segs,
            profile=0.5, affect="EDGES", clamp_overlap=True
        )
        for f in bres.get("faces", []):
            f.material_index = mat_idx
    return res["verts"]


def add_cyl(bm, center, radius1, radius2, depth, segments=18, mat_idx=0, rot_euler=(0.0, 0.0, 0.0), cap=True):
    mat = Matrix.Translation(Vector(center)) @ Euler(rot_euler, "XYZ").to_matrix().to_4x4()
    res = bmesh.ops.create_cone(
        bm, cap_ends=cap, cap_tris=False, segments=segments,
        radius1=radius1, radius2=radius2, depth=depth, matrix=mat
    )
    vset = set(res["verts"])
    for f in bm.faces:
        if all(v in vset for v in f.verts):
            f.material_index = mat_idx
    return res["verts"]


def add_hollow_pipe(bm, p0, p1, r_out, r_in, segments=18, mat_idx=0, slash_angle=0.0):
    v0, v1 = Vector(p0), Vector(p1)
    axis = v1 - v0
    length = axis.length
    tang = axis.normalized()
    up = Vector((0.0, 0.0, 1.0)) if abs(tang.z) < 0.92 else Vector((1.0, 0.0, 0.0))
    s1 = tang.cross(up).normalized()
    s2 = tang.cross(s1).normalized()
    rings = []
    for end_idx, base_p in enumerate((v0, v1)):
        r_outer_v = []
        r_inner_v = []
        for k in range(segments):
            ang = 2.0 * math.pi * k / segments
            radial = s1 * math.cos(ang) + s2 * math.sin(ang)
            slash_off = tang * (math.sin(ang) * r_out * math.tan(slash_angle)) if (end_idx == 1 and slash_angle != 0.0) else Vector((0, 0, 0))
            r_outer_v.append(bm.verts.new(base_p + radial * r_out + slash_off))
            r_inner_v.append(bm.verts.new(base_p + radial * r_in + slash_off))
        rings.append((r_outer_v, r_inner_v))
    o0, i0 = rings[0]
    o1, i1 = rings[1]
    for k in range(segments):
        kn = (k + 1) % segments
        for quad in (
            (o0[k], o0[kn], o1[kn], o1[k]),
            (i1[k], i1[kn], i0[kn], i0[k]),
            (o1[k], o1[kn], i1[kn], i1[k]),
            (i0[k], i0[kn], o0[kn], o0[k]),
        ):
            f = bm.faces.new(quad)
            f.material_index = mat_idx


def add_raycast_overfender(
    bm, bvh, yc, zc, r_in, r_out, z_ell,
    flare_w, body_x_fallback,
    theta_start_deg=-15.0, theta_end_deg=195.0, n_steps=34,
    style="riveted", mat_paint=0, mat_rivet=2, rivet_count=9,
    tuck_in=0.030
):
    """
    Build a body-hugging widebody overfender on BOTH +X and -X sides via BVH raycasting + 2-pass smoothing.
    style:
      - 'riveted' : Rocket Bunny / Pandem curved widebody blister with recessed rivet pockets & titanium bolts
      - 'boxy'    : Group-B boxy rally arch with squared top-shoulder bevel
      - 'muscle'  : Smooth widebody Charger/Challenger flare blending cleanly into body quarter
    """
    # Sample body skin X along +X side and apply 2-pass neighbor smoothing
    thetas = [math.radians(theta_start_deg + (theta_end_deg - theta_start_deg) * i / (n_steps - 1)) for i in range(n_steps)]
    raw_xs = []
    for th in thetas:
        y = yc + math.cos(th) * r_out
        z = zc + math.sin(th) * r_out * z_ell
        raw_xs.append(sample_body_x(bvh, y, z, body_x_fallback, side_sign=1.0))
    xs = list(raw_xs)
    for _ in range(2):
        sm = list(xs)
        for i in range(1, len(xs) - 1):
            sm[i] = 0.25 * xs[i - 1] + 0.50 * xs[i] + 0.25 * xs[i + 1]
        xs = sm

    # Radial cross-section profile (t_rad from outer flange -> inner wheel lip, x_rel from body skin)
    if style == "boxy":
        # Group-B squared shelf
        profile = [
            (1.04, -tuck_in),
            (1.00, flare_w * 0.22),
            (0.92, flare_w * 0.94),
            (0.62, flare_w * 1.02),
            (0.20, flare_w * 0.96),
            (0.00, flare_w * 0.88),
            (-0.04, flare_w * 0.42),
            (-0.04, -tuck_in * 0.8),
        ]
    elif style == "muscle":
        # Smooth continuous organic bulge
        profile = [
            (1.08, -tuck_in),
            (0.95, flare_w * 0.16),
            (0.75, flare_w * 0.62),
            (0.45, flare_w * 0.96),
            (0.18, flare_w * 1.00),
            (0.00, flare_w * 0.86),
            (-0.03, flare_w * 0.40),
            (-0.03, -tuck_in * 0.8),
        ]
    else:
        # Rocket Bunny riveted crisp flange + bold blister + rolled lip
        profile = [
            (1.05, -tuck_in),
            (0.98, flare_w * 0.28),
            (0.84, flare_w * 0.78),
            (0.55, flare_w * 1.00),
            (0.22, flare_w * 0.98),
            (0.00, flare_w * 0.88),
            (-0.035, flare_w * 0.44),
            (-0.035, -tuck_in * 0.8),
        ]

    for side in (1.0, -1.0):
        rings = []
        for i, th in enumerate(thetas):
            ct, st = math.cos(th), math.sin(th)
            # Soft end taper at very bottom front/rear tips
            t_u = i / (n_steps - 1)
            end_taper = min(1.0, t_u / 0.10, (1.0 - t_u) / 0.10)
            end_scale = 0.68 + 0.32 * end_taper
            bx = xs[i]
            ring = []
            for r_frac, dx_base in profile:
                rr = r_in + (r_out - r_in) * r_frac
                y = yc + ct * rr
                z = zc + st * rr * z_ell
                dx = dx_base * end_scale if dx_base > 0 else dx_base
                x = side * (bx + dx)
                ring.append(bm.verts.new((x, y, z)))
            rings.append(ring)

        n_prof = len(profile)
        for i in range(n_steps - 1):
            r0, r1 = rings[i], rings[i + 1]
            for k in range(n_prof):
                kn = (k + 1) % n_prof
                quad = (r0[k], r1[k], r1[kn], r0[kn]) if side > 0 else (r0[kn], r1[kn], r1[k], r0[k])
                f = bm.faces.new(quad)
                f.material_index = mat_paint
        # Cap front and rear ends
        for cap_ring, rev in ((rings[0], side < 0), (rings[-1], side > 0)):
            verts_cap = list(reversed(cap_ring)) if rev else list(cap_ring)
            f = bm.faces.new(verts_cap)
            f.material_index = mat_paint

        # Optional exposed titanium rivets along the upper flange
        if style == "riveted" and rivet_count > 0:
            for r_i in range(rivet_count):
                frac = 0.08 + 0.84 * (r_i / max(1, rivet_count - 1))
                idx = int(round(frac * (n_steps - 1)))
                th = thetas[idx]
                rr = r_in + (r_out - r_in) * 0.90
                ry = yc + math.cos(th) * rr
                rz = zc + math.sin(th) * rr * z_ell
                rx = side * (xs[idx] + flare_w * 0.64)
                add_cyl(
                    bm, center=(rx, ry, rz), radius1=0.0055, radius2=0.0045, depth=0.007,
                    segments=8, mat_idx=mat_rivet, rot_euler=(0.0, math.pi * 0.5, 0.0)
                )


def add_gt_wing(
    bm, y_center, z_wing, span, chord, camber_z,
    upright_x, upright_y_bot, upright_z_bot,
    endplate_h=0.22, endplate_len=0.38,
    mat_carbon=0, mat_metal=1, chassis_mount=False
):
    """Build a crisp inverted NACA cambered carbon GT wing + sculpted endplates + CNC uprights."""
    # 1. Cambered inverted airfoil loft across X in [-span/2, +span/2]
    n_span = 16
    n_chord = 12
    # Inverted airfoil section (thick leading edge +Y, sharp trailing edge -Y, arched belly)
    prof_pts = []
    for k in range(n_chord):
        t = k / (n_chord - 1)  # 0 = leading (+Y), 1 = trailing (-Y)
        ang = t * math.pi
        xc = 0.5 * (1.0 - math.cos(ang))  # 0..1
        thick = 0.055 * chord * (math.sin(ang) ** 0.72) * (1.0 - 0.32 * xc)
        camber = -camber_z * math.sin(ang)
        prof_pts.append((xc, camber + thick))
    for k in range(n_chord - 2, 0, -1):
        t = k / (n_chord - 1)
        ang = t * math.pi
        xc = 0.5 * (1.0 - math.cos(ang))
        thick = 0.055 * chord * (math.sin(ang) ** 0.72) * (1.0 - 0.32 * xc)
        camber = -camber_z * math.sin(ang)
        prof_pts.append((xc, camber - thick * 0.85))

    aoa = math.radians(-10.0)
    ca, sa = math.cos(aoa), math.sin(aoa)
    rings = []
    for i in range(n_span):
        u = -1.0 + 2.0 * i / (n_span - 1)
        x = u * (span * 0.5)
        # Subtle center-dip / outer sweep
        sweep_y = -0.032 * (u * u)
        drop_z = 0.015 * (u * u)
        ring = []
        for xc, zc_loc in prof_pts:
            ly = (0.5 - xc) * chord
            lz = zc_loc
            ry = ly * ca - lz * sa + y_center + sweep_y
            rz = ly * sa + lz * ca + z_wing + drop_z
            ring.append(bm.verts.new((x, ry, rz)))
        rings.append(ring)

    n_p = len(prof_pts)
    for i in range(n_span - 1):
        r0, r1 = rings[i], rings[i + 1]
        for k in range(n_p):
            kn = (k + 1) % n_p
            f = bm.faces.new((r0[k], r0[kn], r1[kn], r1[k]))
            f.material_index = mat_carbon
    bm.faces.new(list(reversed(rings[0]))).material_index = mat_carbon
    bm.faces.new(rings[-1]).material_index = mat_carbon

    # 2. Sculpted Endplates at +/- span/2
    for side in (-1.0, 1.0):
        ex = side * (span * 0.5 + 0.005)
        add_box(
            bm,
            center=(ex, y_center - 0.025, z_wing + 0.015),
            size=(0.012, endplate_len, endplate_h),
            mat_idx=mat_carbon, rot_euler=(math.radians(-7.0), 0.0, 0.0),
            bevel=0.003, bevel_segs=1
        )
        # Top/bottom aero lip on endplate
        add_box(
            bm,
            center=(ex + side * 0.006, y_center - 0.03, z_wing + 0.015 + endplate_h * 0.45),
            size=(0.014, endplate_len * 0.85, 0.010),
            mat_idx=mat_carbon
        )

    # 3. Dual CNC Billet Uprights + Mounting Foot Plates
    h_up = z_wing - upright_z_bot
    for side in (-1.0, 1.0):
        ux = side * upright_x
        n_u = 6
        u_rings = []
        for j in range(n_u):
            t = j / (n_u - 1)
            z = upright_z_bot + t * h_up
            # Smooth swept stanchion curve from bottom mount up to wing chord
            y_mid = upright_y_bot * (1.0 - t) + (y_center + 0.01) * t + (-0.045 * math.sin(t * math.pi) if not chassis_mount else -0.035 * math.sin(t * math.pi))
            w_chord = (0.115 if chassis_mount else 0.095) * (1.0 - 0.25 * t)
            t_x = 0.016
            ring = [
                bm.verts.new((ux - t_x * 0.5, y_mid + w_chord * 0.5, z)),
                bm.verts.new((ux + t_x * 0.5, y_mid + w_chord * 0.5, z)),
                bm.verts.new((ux + t_x * 0.5, y_mid - w_chord * 0.5, z)),
                bm.verts.new((ux - t_x * 0.5, y_mid - w_chord * 0.5, z)),
            ]
            u_rings.append(ring)
        for j in range(n_u - 1):
            r0, r1 = u_rings[j], u_rings[j + 1]
            for k in range(4):
                kn = (k + 1) % 4
                f = bm.faces.new((r0[k], r0[kn], r1[kn], r1[k]))
                f.material_index = mat_metal
        bm.faces.new(list(reversed(u_rings[0]))).material_index = mat_metal
        bm.faces.new(u_rings[-1]).material_index = mat_metal

        # Bolted foot bracket plate + top wing clevis bracket
        add_box(bm, center=(ux, upright_y_bot, upright_z_bot + 0.008), size=(0.068, 0.140, 0.014), mat_idx=mat_metal, bevel=0.002, bevel_segs=1)
        add_box(bm, center=(ux, y_center + 0.01, z_wing - 0.014), size=(0.046, 0.120, 0.020), mat_idx=mat_metal, bevel=0.002, bevel_segs=1)

    if chassis_mount:
        # Cross X-brace tie bars between tall chassis uprights for authentic time-attack look
        z_mid = upright_z_bot + h_up * 0.52
        add_box(bm, center=(0.0, upright_y_bot - 0.02, z_mid), size=(upright_x * 2.0, 0.018, 0.018), mat_idx=mat_metal, bevel=0.002, bevel_segs=1)


def apply_clean_uvs(bm, paint_mat_idx=0):
    """Assign strictly 1 UVMap (<= 2 UV layers), packing paint_mat_idx into solid-paint patch."""
    uv_layer = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        is_paint = (f.material_index == paint_mat_idx)
        for loop in f.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                u, v = co.x * 0.4 + 0.5, co.y * 0.4 + 0.5
            elif ay >= ax:
                u, v = co.x * 0.4 + 0.5, co.z * 0.4 + 0.5
            else:
                u, v = co.y * 0.4 + 0.5, co.z * 0.4 + 0.5
            if is_paint:
                # Pack cleanly inside solid-paint patch u in [0.08, 0.24], v in [0.58, 0.74]
                u = 0.08 + (u % 1.0) * 0.16
                v = 0.58 + (v % 1.0) * 0.16
            loop[uv_layer].uv = (u, v)


def finalize_mesh_object(name, bm, materials, paint_mat_idx=0):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    apply_clean_uvs(bm, paint_mat_idx=paint_mat_idx)
    me = bpy.data.meshes.new(name + "_mesh")
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    for m in materials:
        obj.data.materials.append(m)
    for poly in obj.data.polygons:
        poly.use_smooth = True
    assert len(obj.data.uv_layers) <= 2, f"{name}: too many UV layers!"
    return obj


def export_glb_object(obj, glb_dir):
    """Split obj by material_index into submesh_00_LOD_1..submesh_NN_LOD_1 for WolvenKit CLI."""
    src_me = obj.data
    n_mats = len(src_me.materials)
    uv_src = src_me.uv_layers.active
    temp_objs = []
    for m_idx in range(n_mats):
        bm_sub = bmesh.new()
        bm_sub.from_mesh(src_me)
        del_faces = [f for f in bm_sub.faces if f.material_index != m_idx]
        if del_faces:
            bmesh.ops.delete(bm_sub, geom=del_faces, context="FACES")
        # Remove isolated verts
        iso_v = [v for v in bm_sub.verts if not v.link_faces]
        if iso_v:
            bmesh.ops.delete(bm_sub, geom=iso_v, context="VERTS")
        for f in bm_sub.faces:
            f.material_index = 0
        bmesh.ops.triangulate(bm_sub, faces=bm_sub.faces)
        sub_name = f"submesh_{m_idx:02d}_LOD_1"
        sub_me = bpy.data.meshes.new(sub_name)
        bm_sub.to_mesh(sub_me)
        bm_sub.free()
        sub_me.materials.append(src_me.materials[m_idx])
        sub_obj = bpy.data.objects.new(sub_name, sub_me)
        bpy.context.scene.collection.objects.link(sub_obj)
        temp_objs.append(sub_obj)

    bpy.ops.object.select_all(action="DESELECT")
    for so in temp_objs:
        so.select_set(True)
    bpy.context.view_layer.objects.active = temp_objs[0]
    out_p = os.path.join(glb_dir, obj.name + ".glb")
    bpy.ops.export_scene.gltf(
        filepath=out_p,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_texcoords=True,
        export_normals=True,
        export_tangents=True,
        export_materials="EXPORT",
    )
    for so in temp_objs:
        me_del = so.data
        bpy.data.objects.remove(so, do_unlink=True)
        bpy.data.meshes.remove(me_del)
    assert_gltf_vertex_budget(out_p, max_verts=58000)
    print(f"[EXPORT] {obj.name}: verts={len(obj.data.vertices)} submeshes={n_mats} size={os.path.getsize(out_p):,} B")
    return out_p


def place_preview_wheels(donors_glb, glb_dir, wheel_name, rel_bones, scale_xyz, pos_x_m):
    """Place 4 preview wheels (custom rim + vanilla Quartz tire) in Base-local space."""
    tire_glb = os.path.join(donors_glb, "v_standard2_archer_quartz__ext01_tire_fl_01.glb")
    rim_glb = os.path.join(glb_dir, wheel_name + ".glb")
    tire_mat = make_pbr_mat("preview_tire", (0.04, 0.04, 0.045), metallic=0.0, roughness=0.78)
    corners = [
        ("FL", "wheel_front_left", 0.0),
        ("FR", "wheel_front_right", math.pi),
        ("BL", "wheel_back_left", 0.0),
        ("BR", "wheel_back_right", math.pi),
    ]
    wheel_groups = {}
    for tag, bone, yaw in corners:
        hub = rel_bones[bone]
        grp = []
        for src_p, is_tire in ((tire_glb, True), (rim_glb, False)):
            if not os.path.exists(src_p):
                continue
            before = set(bpy.data.objects)
            bpy.ops.import_scene.gltf(filepath=src_p)
            objs = [o for o in bpy.data.objects if o not in before]
            rot_m = Euler((0.0, 0.0, yaw), "XYZ").to_matrix().to_4x4()
            world_off = hub + (rot_m @ Vector((pos_x_m, 0.0, 0.0)))
            for o in objs:
                if o.parent is None:
                    o.location = world_off
                    o.rotation_euler = Euler((0.0, 0.0, yaw), "XYZ")
                    o.scale = Vector(scale_xyz)
                if o.type == "MESH" and is_tire:
                    o.data.materials.clear()
                    o.data.materials.append(tire_mat)
            grp.extend([o for o in objs if o.type == "MESH"])
        bpy.context.view_layer.update()
        wheel_groups[tag] = grp
    return wheel_groups


def audit_wheel_clearance(fl_wheel_objs, flare_obj, fl_hub, scale_xyz, pos_x_m):
    """Automated +/-30 deg steer x +10 cm bump BVH clearance check on FL wheel vs widebody flares."""
    flare_bvh = build_bvh_from_objects([flare_obj])
    # Collect FL tire+rim vertices in hub-local space before steer/bump
    orig_verts = []
    for o in fl_wheel_objs:
        mw = o.matrix_world
        for v in o.data.vertices:
            p_world = mw @ v.co
            orig_verts.append(p_world - fl_hub)
    # Sample every 3rd vertex for fast exact check
    sample_v = orig_verts[::2] if len(orig_verts) > 4000 else orig_verts
    worst_mm = 9999.0
    print(f"=== WHEEL CLEARANCE AUDIT ({flare_obj.name}) ===")
    for steer_deg in (-30.0, 0.0, 30.0):
        rm = Euler((0.0, 0.0, math.radians(steer_deg)), "XYZ").to_matrix()
        for bump_cm in (0.0, 10.0):
            bump_vec = Vector((0.0, 0.0, bump_cm * 0.01))
            min_d = 999.0
            for lv in sample_v:
                p = fl_hub + (rm @ lv) + bump_vec
                # Only test upper/outer half of wheel near arch
                if p.z < fl_hub.z - 0.05:
                    continue
                _, _, _, d = flare_bvh.find_nearest(p)
                if d is not None and d < min_d:
                    min_d = d
            mm = min_d * 1000.0
            worst_mm = min(worst_mm, mm)
            print(f"  steer={steer_deg:+5.1f} deg  bump=+{bump_cm:4.1f} cm  min_clearance={mm:6.1f} mm")
    return worst_mm


def render_2x2_grid(views, out_png, ground_z, res_x=800, res_y=450, samples=28):
    """Render 4 camera views and stitch into a single 1600x900 PNG (< 2 MB)."""
    if os.environ.get("CB2079_SKIP_RENDER") == "1":
        print(f"[SKIP RENDER] {out_png}")
        return out_png
    # Add subtle ground plane
    bm_f = bmesh.new()
    bmesh.ops.create_grid(bm_f, x_segments=1, y_segments=1, size=14.0)
    mf = bpy.data.meshes.new("qa_floor")
    bm_f.to_mesh(mf)
    bm_f.free()
    floor = bpy.data.objects.new("QAFloor", mf)
    floor.location = Vector((0.0, 0.0, ground_z))
    bpy.context.scene.collection.objects.link(floor)
    floor.data.materials.append(make_pbr_mat("qa_floor_mat", (0.08, 0.09, 0.11), metallic=0.0, roughness=0.72))

    lights = []
    def add_area(name, loc, tgt, energy, size, col=(1.0, 1.0, 1.0)):
        ld = bpy.data.lights.new(name=name, type="AREA")
        ld.energy = energy
        ld.size = size
        ld.color = col
        lo = bpy.data.objects.new(name=name, object_data=ld)
        bpy.context.scene.collection.objects.link(lo)
        lo.location = Vector(loc)
        lo.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        lights.append(lo)

    add_area("QAKey", (5.5, 5.5, 6.0), (0.0, 0.0, 0.0), 1800.0, 5.0, (1.0, 0.98, 0.95))
    add_area("QAFill", (-6.0, 3.0, 4.0), (0.0, 0.0, 0.0), 900.0, 6.0, (0.80, 0.90, 1.0))
    add_area("QARim", (0.0, -7.0, 4.5), (0.0, 0.0, 0.1), 1100.0, 5.0, (0.92, 0.96, 1.0))

    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"

    world = bpy.data.worlds.new("QAWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.045, 0.052, 0.065, 1.0)
        bg.inputs["Strength"].default_value = 0.75

    cam_d = bpy.data.cameras.new("QACam")
    cam = bpy.data.objects.new("QACam", cam_d)
    bpy.context.scene.collection.objects.link(cam)
    scene.camera = cam

    tmp_files = []
    for idx, (loc, tgt, lens, pre_cb) in enumerate(views):
        if pre_cb is not None:
            pre_cb()
        cam_d.lens = lens
        cam.location = Vector(loc)
        cam.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        tp = os.path.join(tempfile.gettempdir(), f"cb2079_qa_{os.getpid()}_{idx}.png")
        scene.render.filepath = tp
        bpy.ops.render.render(write_still=True)
        tmp_files.append(tp)

    # Stitch 2x2: top-left=0, top-right=1, bottom-left=2, bottom-right=3
    imgs = [bpy.data.images.load(p) for p in tmp_files]
    w, h = imgs[0].size
    ow, oh = w * 2, h * 2
    stitched = bpy.data.images.new("qa_2x2", width=ow, height=oh, alpha=False)
    out_pix = [0.0] * (ow * oh * 4)
    p0, p1, p2, p3 = [list(im.pixels[:]) for im in imgs]
    rs = w * 4
    os_ = ow * 4
    for y in range(h):
        # Bottom row (y in 0..h-1): views 2 (left) and 3 (right)
        ob = y * os_
        sb = y * rs
        out_pix[ob : ob + rs] = p2[sb : sb + rs]
        out_pix[ob + rs : ob + os_] = p3[sb : sb + rs]
        # Top row (y + h): views 0 (left) and 1 (right)
        ot = (y + h) * os_
        out_pix[ot : ot + rs] = p0[sb : sb + rs]
        out_pix[ot + rs : ot + os_] = p1[sb : sb + rs]
    stitched.pixels = out_pix
    stitched.filepath_raw = out_png
    stitched.file_format = "PNG"
    stitched.save()

    for p in tmp_files:
        try:
            os.remove(p)
        except OSError:
            pass
    bpy.data.objects.remove(floor, do_unlink=True)
    for lo in lights:
        bpy.data.objects.remove(lo, do_unlink=True)
    bpy.data.objects.remove(cam, do_unlink=True)
    print(f"[RENDER] {out_png} ({os.path.getsize(out_png):,} bytes)")
    return out_png
