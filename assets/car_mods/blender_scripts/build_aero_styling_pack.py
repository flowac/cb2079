"""
Cyberpunk 2079 (Patch 2.51) - Aero Styling & Double Rear Wing Pack Builder
Generates 18 unit-normalized static 0-bone .glb parts + 2 QA render grids:
  5 Stacked Double-Wing parts (central mono-pylon X=0 telescoping architecture):
    - cb2079_stack_sleeve.glb
    - cb2079_stack_wing_1..4.glb (1=GT High, 2=Swan-Neck, 3=Cyber Split, 4=CLK GTR)
  4 [WELDED] Amateur Stick-Weld parts (crooked bubbling beads + porosity + spatter + burnt halo):
    - cb2079_weld_front.glb
    - cb2079_weld_rear_lip.glb
    - cb2079_weld_rear_wing.glb
    - cb2079_weld_rear_clk.glb
  9 [XMAS LIGHTS] Dollar-Store Flickering String-Light parts (tangled green wire + wrinkly gray duct tape
    + steady/dead/EV=11.5 overdriven bulbs + FULL 360-deg horizontal Wicker Bill wrap + 3-segment tail):
    - cb2079_xmas_front_a.glb, cb2079_xmas_front_b.glb
    - cb2079_xmas_lip_a.glb,   cb2079_xmas_lip_b.glb
    - cb2079_xmas_wing_a.glb,  cb2079_xmas_wing_b.glb
    - cb2079_xmas_tail_1.glb,  cb2079_xmas_tail_2.glb, cb2079_xmas_tail_3.glb

Outputs:
  - %TEMP%/cb2079_blender_work/glb/*.glb
  - assets/car_mods/samples/aero_styling_welds.png (< 2 MB)
  - assets/car_mods/samples/aero_styling_xmas.png  (< 2 MB)
"""

import math
import os
import random
import sys
import tempfile
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from _car_mod_common import (
    get_paths,
    clear_scene,
    make_pbr_mat,
    add_box,
    add_cyl,
    finalize_mesh_object,
    export_glb_object,
)
from build_aero_pack import (
    add_lofted_wing,
    add_extruded_plate_x,
    add_rod,
    add_spoiler_endplates,
    build_splitter_2,
    build_spoiler_3,
    build_spoiler_6,
    build_spoiler_7,
)
from weld_pbr_helper import (
    get_or_create_weld_pbr_material,
    add_pbr_weld_seam,
    sample_airfoil_endplate_seam,
    finalize_pbr_weld_object,
)


# ---------------------------------------------------------------------------
# Procedural Geometry Helpers (Tubes, Bulbs, Wrinkly Duct Tape, Sloppy Welds)
# ---------------------------------------------------------------------------

def add_tube_along_points(bm, pts, radius, mat_idx=0, segments=7, closed=False):
    """Sweep a circular tube along a 3D polyline with minimal twist."""
    n = len(pts)
    if n < 2:
        return
    vecs = [Vector(p) for p in pts]
    rings = []
    prev_n = None
    for i in range(n):
        if closed:
            t = (vecs[(i + 1) % n] - vecs[(i - 1) % n])
        elif i == 0:
            t = vecs[1] - vecs[0]
        elif i == n - 1:
            t = vecs[-1] - vecs[-2]
        else:
            t = vecs[i + 1] - vecs[i - 1]
        if t.length < 1e-6:
            t = Vector((1.0, 0.0, 0.0))
        else:
            t.normalize()
        if prev_n is None:
            ref = Vector((0.0, 0.0, 1.0)) if abs(t.z) < 0.90 else Vector((1.0, 0.0, 0.0))
            n1 = t.cross(ref).normalized()
        else:
            n1 = prev_n - t * prev_n.dot(t)
            if n1.length < 1e-5:
                ref = Vector((0.0, 0.0, 1.0)) if abs(t.z) < 0.90 else Vector((1.0, 0.0, 0.0))
                n1 = t.cross(ref).normalized()
            else:
                n1.normalize()
        n2 = t.cross(n1).normalized()
        prev_n = n1
        ring = []
        for k in range(segments):
            ang = 2.0 * math.pi * k / segments
            off = (n1 * math.cos(ang) + n2 * math.sin(ang)) * radius
            ring.append(bm.verts.new(vecs[i] + off))
        rings.append(ring)

    seg_count = n if closed else (n - 1)
    for i in range(seg_count):
        r0 = rings[i]
        r1 = rings[(i + 1) % n]
        for k in range(segments):
            kn = (k + 1) % segments
            f = bm.faces.new((r0[k], r1[k], r1[kn], r0[kn]))
            f.material_index = mat_idx
    if not closed:
        bm.faces.new(list(reversed(rings[0]))).material_index = mat_idx
        bm.faces.new(rings[-1]).material_index = mat_idx


def add_twisted_green_wire(bm, pts, rng, strand_r=0.0023, twist_r=0.0028, pitch=0.028,
                           mat_idx=0, closed=False, snarl_chance=0.18, messiness=1.0):
    """
    Sweep TWO braided/helically-twisted dark-green conductors along pts WITH strong multi-frequency
    3D organic snaking, sloppy gravity sags (18-35 mm droop), erratic lateral S-curves (+-22..40 mm),
    tangled kinks, and occasional messy bunched loops/knots — ZERO straight wires!
    """
    raw = [Vector(p) for p in pts]
    if len(raw) < 2:
        return
    # Resample densely (~1.1 cm spacing) so both organic S-curves and helical braid resolve crisply
    dense = []
    n_seg = len(raw) if closed else (len(raw) - 1)
    arc_s = 0.0
    for i in range(n_seg):
        p0 = raw[i]
        p1 = raw[(i + 1) % len(raw)]
        dlen = (p1 - p0).length
        steps = max(2, int(dlen / 0.011))
        for k in range(steps):
            u = k / steps
            p = p0.lerp(p1, u)
            dense.append((p, arc_s + u * dlen))
        arc_s += dlen
    if not closed:
        dense.append((raw[-1], arc_s))

    n = len(dense)
    phase1 = rng.uniform(0.0, 6.28)
    phase2 = rng.uniform(0.0, 6.28)
    strand_a = []
    strand_b = []
    prev_n = None
    for i in range(n):
        p, s_dist = dense[i]
        if closed:
            t = dense[(i + 1) % n][0] - dense[(i - 1) % n][0]
        elif i == 0:
            t = dense[1][0] - dense[0][0]
        elif i == n - 1:
            t = dense[-1][0] - dense[-2][0]
        else:
            t = dense[i + 1][0] - dense[i - 1][0]
        if t.length < 1e-6:
            t = Vector((1.0, 0.0, 0.0))
        else:
            t.normalize()
        if prev_n is None:
            ref = Vector((0.0, 0.0, 1.0)) if abs(t.z) < 0.90 else Vector((1.0, 0.0, 0.0))
            n1 = t.cross(ref).normalized()
        else:
            n1 = prev_n - t * prev_n.dot(t)
            if n1.length < 1e-5:
                ref = Vector((0.0, 0.0, 1.0)) if abs(t.z) < 0.90 else Vector((1.0, 0.0, 0.0))
                n1 = t.cross(ref).normalized()
            else:
                n1.normalize()
        n2 = t.cross(n1).normalized()
        prev_n = n1

        # Taper organic wobble at open ends so plugs/joints connect cleanly
        end_w = 1.0 if closed else min(1.0, i / 4.0, (n - 1 - i) / 4.0)
        # Multi-frequency erratic lateral S-curves (+-18..32 mm) + gravity sag scallops (15..28 mm)
        s_curve1 = (0.018 * math.sin(s_dist * 11.5 + phase1) + 0.010 * math.cos(s_dist * 23.0 + phase2)) * messiness * end_w
        s_curve2 = (0.014 * math.cos(s_dist * 9.0 + phase2) - 0.014 * abs(math.sin(s_dist * 7.5 + phase1))) * messiness * end_w
        # Occasional tangled snarl / bunched loop kink
        snarl = 0.0
        if (i % 23) in (8, 9, 10) and rng.random() < snarl_chance * 2.5:
            snarl = 0.016 * messiness * end_w
        p_wavy = p + n1 * (s_curve1 + snarl) + n2 * (s_curve2 - snarl * 0.6)

        ang = (2.0 * math.pi * s_dist) / max(pitch, 0.008)
        kink = twist_r * (1.85 if snarl > 0.0 else 1.0)
        off = (n1 * math.cos(ang) + n2 * math.sin(ang)) * kink
        jitter = (n1 * rng.uniform(-0.0014, 0.0014) + n2 * rng.uniform(-0.0014, 0.0014))
        strand_a.append(p_wavy + off + jitter)
        strand_b.append(p_wavy - off - jitter * 0.5)

    add_tube_along_points(bm, strand_a, radius=strand_r, mat_idx=mat_idx, segments=5, closed=closed)
    add_tube_along_points(bm, strand_b, radius=strand_r, mat_idx=mat_idx, segments=5, closed=closed)


def add_icosphere_blob(bm, center, scale_xyz, rot_euler, mat_idx, subdivs=1):
    mat = (
        Matrix.Translation(Vector(center))
        @ Euler(rot_euler, "XYZ").to_matrix().to_4x4()
        @ Matrix.Diagonal((scale_xyz[0], scale_xyz[1], scale_xyz[2], 1.0))
    )
    res = bmesh.ops.create_icosphere(bm, subdivisions=subdivs, radius=1.0, matrix=mat)
    vset = set(res["verts"])
    for f in bm.faces:
        if all(v in vset for v in f.verts):
            f.material_index = mat_idx
    return res["verts"]


_WELD_FILLET_CACHE = {}


def _build_mig_fillet_weld_master(variant_id):
    """
    Build one cached ~14 cm modular amateur MIG/stick fillet weld strip master:
      - Slim, continuous, tightly-fused 45-deg corner fillet profile (width 7..11 mm, height 3.5..5.5 mm)
      - 96 dense rings x 12 arch verts with fine shallow backward-curving C-arc solidification ripples
        (spacing ~3.2 mm, amplitude ~0.75 mm — genuine weld-pool ripples, NEVER screw threads or solder blobs!)
      - Amateur travel-speed swells (0.65x..1.50x), shaky +-2..3.2 mm wander, gritty +-0.32 mm micro-roughness,
        2-3 tiny concave gas-porosity pinhole dimples, and sparse crevice toe slag flakes (mat 2).
    Returns (verts_xyz_list, faces_idx_list, face_mat_list) in local space: X=side, Y in [0, 0.14], Z=nh.
    """
    if variant_id in _WELD_FILLET_CACHE:
        return _WELD_FILLET_CACHE[variant_id]

    rng = random.Random(207930 + variant_id * 41)
    strip_len = 0.14
    n_rings = 96
    n_prof = 12
    # Low convex fillet arch angles from -8 deg (rooted left toe) over 90 deg (crest) to 188 deg (rooted right toe)
    prof_angles = [math.radians(-8.0 + 196.0 * k / (n_prof - 1)) for k in range(n_prof)]

    verts_xyz = []
    ring_indices = []
    # 3 pinhole porosity crater locations along strip
    craters = [(rng.randint(12, 32), rng.randint(4, 7)),
               (rng.randint(42, 64), rng.randint(4, 7)),
               (rng.randint(70, 86), rng.randint(4, 7))]
    crater_set = set(craters)

    wander = 0.0
    swell = 1.0
    for i in range(n_rings):
        u = i / (n_rings - 1)
        y = u * strip_len
        # Smooth end taper only at very tips so consecutive stamped strips fuse seamlessly!
        end_t = 1.0
        if i == 0 or i == n_rings - 1:
            end_t = 0.72
        elif i == 1 or i == n_rings - 2:
            end_t = 0.88

        # Variant-specific amateur hand shake & travel-speed swell (0.65x..1.50x)
        if i % 8 == 0:
            if variant_id == 0:
                swell = rng.uniform(1.22, 1.50) if (0.18 <= u <= 0.42 or 0.66 <= u <= 0.86) else rng.uniform(0.65, 0.88)
            elif variant_id == 1:
                swell = rng.uniform(0.78, 1.38)
            else:
                swell = rng.uniform(0.68, 1.28)
        target_w = (0.0028 * math.sin(u * math.pi * 3.0) if variant_id == 2 else 0.0018 * math.sin(u * math.pi * 2.0))
        wander = max(-0.0032, min(0.0032, wander * 0.78 + target_w * 0.22 + rng.uniform(-0.0005, 0.0005)))

        half_w = 0.0046 * swell * end_t   # total width ~7..11 mm (slim realistic fillet!)
        peak_h = 0.0042 * swell * end_t   # height ~3.5..5.5 mm

        r_idx = []
        for k, ang in enumerate(prof_angles):
            ca = math.cos(ang)
            sa = math.sin(ang)
            arch_t = (k / (n_prof - 1)) * 2.0 - 1.0  # -1 at left toe, 0 at crest, +1 at right toe
            # Fine shallow backward-curving C-arc solidification weld-pool ripple (spacing ~3.2 mm, amp ~0.75 mm)
            c_arc_shift = 0.0024 * (1.0 - arch_t * arch_t)
            ripple_phase = (y - c_arc_shift) / 0.0032
            ripple = 0.00072 * math.sin(2.0 * math.pi * ripple_phase) * (1.0 - 0.55 * arch_t * arch_t)
            # High-frequency gritty vertex micro-roughness (+-0.32 mm)
            grit = rng.uniform(-0.00032, 0.00032) if (1 <= k <= n_prof - 2) else 0.0

            vx = wander + ca * half_w + grit * 0.6
            vz = sa * (peak_h + ripple) - 0.0009 + grit
            if (i, k) in crater_set:
                vz *= 0.22  # tiny dark gas-porosity pinhole dimple
            r_idx.append(len(verts_xyz))
            verts_xyz.append((vx, y, vz))
        ring_indices.append(r_idx)

    faces_idx = []
    face_mats = []
    for i in range(n_rings - 1):
        r0, r1 = ring_indices[i], ring_indices[i + 1]
        for k in range(n_prof - 1):
            faces_idx.append([r0[k], r1[k], r1[k + 1], r0[k + 1]])
            # Dark smoky flux slag tucked ONLY in tiny flakes along outermost bead-to-metal toe crevices
            is_toe = (k == 0 or k == n_prof - 2)
            face_mats.append(2 if (is_toe and rng.random() < 0.28) else 0)

    _WELD_FILLET_CACHE[variant_id] = (verts_xyz, faces_idx, face_mats)
    return _WELD_FILLET_CACHE[variant_id]


def _stamp_weld_strip_variant(bm, p0, p1, nh, variant_id, rng, base_r=0.0050, halo_width=0.0075, mirror=1.0):
    """Stamp a slim, gritty, C-arc micro-rippled MIG/stick fillet weld strip + tight thin soot halo along p0 -> p1."""
    diff = p1 - p0
    seg_len = diff.length
    if seg_len < 1e-4:
        return
    t_dir = diff.normalized()
    side = t_dir.cross(nh)
    if side.length < 1e-4:
        side = t_dir.cross(Vector((1.0, 0.0, 0.0)))
    side = side.normalized() * mirror

    # 1. Tight thin (5..9 mm wide) feathered charred heat-tint soot ribbon hugging parent metal directly beside bead
    n_h = 8
    hl = []
    hr = []
    hw = min(0.009, max(0.0055, halo_width))
    for i in range(n_h + 1):
        u = i / n_h
        p = p0.lerp(p1, u) + nh * 0.0005
        hl.append(bm.verts.new(p - side * (hw * rng.uniform(0.75, 1.18))))
        hr.append(bm.verts.new(p + side * (hw * rng.uniform(0.75, 1.18))))
    for i in range(n_h):
        f = bm.faces.new((hl[i], hr[i], hr[i + 1], hl[i + 1]))
        f.material_index = 1

    # 2. Stamp cached slim C-arc micro-rippled fillet weld strip scaled cleanly from 0.14m -> seg_len
    verts_xyz, faces_idx, face_mats = _build_mig_fillet_weld_master(variant_id)
    y_scale = seg_len / 0.14
    xz_scale = max(0.75, min(1.25, base_r / 0.0050))
    v_map = []
    for (vx, vy, vz) in verts_xyz:
        wp = p0 + side * (vx * xz_scale) + t_dir * (vy * y_scale) + nh * (vz * xz_scale)
        v_map.append(bm.verts.new(wp))
    for f_vis, f_mat in zip(faces_idx, face_mats):
        try:
            f = bm.faces.new([v_map[vi] for vi in f_vis])
            f.material_index = f_mat
        except ValueError:
            pass

    # 3. Sparse tiny (1.2..2.2 mm) dark fused pinhead spatter dots near seam
    for _ in range(4):
        su = rng.random()
        sp = p0.lerp(p1, su) + side * rng.uniform(-0.016, 0.016) + nh * 0.0007
        r_dot = rng.uniform(0.0012, 0.0021)
        add_icosphere_blob(bm, sp, (r_dot, r_dot * rng.uniform(0.8, 1.2), r_dot * 0.30),
                           (0.0, 0.0, rng.uniform(0, 6.28)), mat_idx=2, subdivs=1)


def add_terrible_weld_seam(bm, pts, rng, base_r=0.0050, spatter_count=20, halo_width=0.0075, normal_hint=(0.0, 0.0, 1.0)):
    """Stamp & scatter the 3 slim gritty C-arc micro-rippled MIG/stick fillet weld masters end-to-end along pts."""
    nh = Vector(normal_hint).normalized()
    vecs = [Vector(p) for p in pts]
    if len(vecs) < 2:
        return
    # Normalize any legacy caller radii (e.g. 0.011..0.016) down into the slim realistic 4.5..6.0 mm fillet band!
    eff_r = min(0.0058, max(0.0042, base_r * 0.42 if base_r > 0.007 else base_r))
    eff_halo = min(0.0085, max(0.0055, halo_width * 0.25 if halo_width > 0.012 else halo_width))
    for i in range(len(vecs) - 1):
        p0, p1 = vecs[i], vecs[i + 1]
        dlen = (p1 - p0).length
        n_strips = max(1, int(round(dlen / 0.14)))
        for s in range(n_strips):
            a = p0.lerp(p1, s / n_strips)
            b = p0.lerp(p1, (s + 1) / n_strips)
            v_id = rng.randint(0, 2)
            mir = 1.0 if rng.random() < 0.5 else -1.0
            sc = rng.uniform(0.88, 1.12)
            _stamp_weld_strip_variant(bm, a, b, nh, variant_id=v_id, rng=rng,
                                      base_r=eff_r * sc, halo_width=eff_halo, mirror=mir)


def add_wrinkly_duct_tape_strip(bm, center, tangent_vec, normal_vec, length=0.095, width=0.044,
                                mat_idx=1, rng=None, curl=0.004):
    """Create a creased, wrinkly silver-gray duct-tape strip with displaced micro-folds and curled corners."""
    if rng is None:
        rng = random.Random(42)
    t = Vector(tangent_vec).normalized()
    n = Vector(normal_vec).normalized()
    b = n.cross(t)
    if b.length < 1e-4:
        b = Vector((0.0, 1.0, 0.0))
    b.normalize()
    t = b.cross(n).normalized()
    c = Vector(center)

    nx, ny = 7, 4
    grid_top = []
    grid_bot = []
    thick = 0.0016
    for ix in range(nx):
        u = -0.5 + ix / (nx - 1)  # along length
        row_t = []
        row_b = []
        for iy in range(ny):
            v = -0.5 + iy / (ny - 1)  # along width
            # Diagonal wrinkle ridge + random micro-crease + curled corners
            wrinkle = 0.0028 * math.sin(u * 14.0 + v * 7.5 + rng.uniform(-0.6, 0.6))
            edge_dist = max(abs(u) * 2.0, abs(v) * 2.0)
            corner_lift = curl * max(0.0, edge_dist - 0.68) ** 1.6
            # Slightly uneven torn ends
            torn_u = u * length + (rng.uniform(-0.004, 0.004) if ix in (0, nx - 1) else 0.0)
            p = c + t * torn_u + b * (v * width) + n * (0.002 + wrinkle + corner_lift)
            row_t.append(bm.verts.new(p + n * thick))
            row_b.append(bm.verts.new(p))
        grid_top.append(row_t)
        grid_bot.append(row_b)

    for ix in range(nx - 1):
        for iy in range(ny - 1):
            ft = bm.faces.new((grid_top[ix][iy], grid_top[ix + 1][iy], grid_top[ix + 1][iy + 1], grid_top[ix][iy + 1]))
            ft.material_index = mat_idx
            fb = bm.faces.new((grid_bot[ix][iy + 1], grid_bot[ix + 1][iy + 1], grid_bot[ix + 1][iy], grid_bot[ix][iy]))
            fb.material_index = mat_idx


def add_xmas_socket(bm, pos, out_dir, socket_mat_idx):
    """Build a proper lathed ribbed dark-green cylindrical plastic mini-bulb socket (~11 mm tall, r=4.2 mm)."""
    d = Vector(out_dir)
    d = Vector((0.0, 0.0, 1.0)) if d.length < 1e-5 else d.normalized()
    q = Vector((0.0, 0.0, 1.0)).rotation_difference(d)
    xf = Matrix.Translation(Vector(pos)) @ q.to_matrix().to_4x4()
    # Lathe profile (z_local, radius): base wire entry -> ribbed cylinder -> flared bulb collar
    prof = [
        (0.000, 0.0036),
        (0.0025, 0.0042),
        (0.0050, 0.0039),
        (0.0075, 0.0044),
        (0.0095, 0.0042),
        (0.0112, 0.0052),
    ]
    segs = 8
    rings = []
    for (zl, rl) in prof:
        ring = []
        for k in range(segs):
            ang = 2.0 * math.pi * k / segs
            ring.append(bm.verts.new(xf @ Vector((rl * math.cos(ang), rl * math.sin(ang), zl))))
        rings.append(ring)
    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for k in range(segs):
            kn = (k + 1) % segs
            f = bm.faces.new((r0[k], r0[kn], r1[kn], r1[k]))
            f.material_index = socket_mat_idx
    bm.faces.new(list(reversed(rings[0]))).material_index = socket_mat_idx
    bm.faces.new(rings[-1]).material_index = socket_mat_idx


def add_xmas_bulb(bm, pos, out_dir, socket_mat_idx, bulb_mat_idx, radius=0.0062, length=0.024):
    """
    Build an authentic mini Christmas light:
      - ribbed dark-green cylindrical plastic socket (~11 mm tall)
      - lathed pointed elongated teardrop / flame-cone glass bulb (~24 mm long, r_belly=6.2 mm -> sharp tip)
    """
    d = Vector(out_dir)
    d = Vector((0.0, 0.0, 1.0)) if d.length < 1e-5 else d.normalized()
    if socket_mat_idx is not None:
        add_xmas_socket(bm, pos, d, socket_mat_idx)

    q = Vector((0.0, 0.0, 1.0)).rotation_difference(d)
    xf = Matrix.Translation(Vector(pos) + d * 0.0108) @ q.to_matrix().to_4x4()
    # 6-ring pointed teardrop / flame-cone glass profile (distinct pointed tip!)
    prof = [
        (0.000 * length, radius * 0.72),  # neck seated inside collar
        (0.180 * length, radius * 0.96),  # lower belly
        (0.360 * length, radius * 1.02),  # widest belly (6.3 mm)
        (0.580 * length, radius * 0.80),  # tapering upper cone
        (0.800 * length, radius * 0.44),  # sharp flame taper
        (0.960 * length, radius * 0.14),  # pointed tip neck
    ]
    segs = 8
    rings = []
    for (zl, rl) in prof:
        ring = []
        for k in range(segs):
            ang = 2.0 * math.pi * k / segs
            ring.append(bm.verts.new(xf @ Vector((rl * math.cos(ang), rl * math.sin(ang), zl))))
        rings.append(ring)
    v_tip = bm.verts.new(xf @ Vector((0.0, 0.0, 1.04 * length)))
    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for k in range(segs):
            kn = (k + 1) % segs
            f = bm.faces.new((r0[k], r0[kn], r1[kn], r1[k]))
            f.material_index = bulb_mat_idx
    # Cap pointed flame tip with triangle fan
    top_ring = rings[-1]
    for k in range(segs):
        kn = (k + 1) % segs
        f = bm.faces.new((top_ring[k], top_ring[kn], v_tip))
        f.material_index = bulb_mat_idx
    bm.faces.new(list(reversed(rings[0]))).material_index = bulb_mat_idx


# ---------------------------------------------------------------------------
# 1. STACKED DOUBLE REAR WINGS (5 GLBs — Central Mono-Pylon X=0)
# ---------------------------------------------------------------------------

def build_stack_sleeve(mats):
    """Central CNC billet/carbon outer box-sleeve strictly at X=0, Z in [-0.48, +0.04]."""
    bm = bmesh.new()
    # Main outer carbon box sleeve (width=0.068, depth=0.110, Z in [-0.48, +0.04])
    add_box(bm, (0.0, -0.09, -0.22), (0.068, 0.110, 0.52), mat_idx=0, bevel=0.004, bevel_segs=2)
    # Bolted titanium top locking collar at Z=+0.04
    add_box(bm, (0.0, -0.09, 0.042), (0.094, 0.136, 0.036), mat_idx=1, bevel=0.003, bevel_segs=2)
    # Side CNC clamp bolts on locking collar
    for sx in (-1.0, 1.0):
        for dy in (-0.035, 0.035):
            add_cyl(bm, (sx * 0.050, -0.09 + dy, 0.042), 0.008, 0.008, 0.012, segments=6,
                    mat_idx=1, rot_euler=(0.0, math.pi * 0.5, 0.0))
    # Lower deck flange bracket around Z=-0.04 (visual anchor)
    add_box(bm, (0.0, -0.09, -0.05), (0.118, 0.156, 0.018), mat_idx=1, bevel=0.002, bevel_segs=1)
    # Assert Z bounds
    zs = [v.co.z for v in bm.verts]
    assert min(zs) <= -0.475 and max(zs) >= 0.04, f"sleeve Z bounds bad: [{min(zs):.3f}, {max(zs):.3f}]"
    return finalize_mesh_object("cb2079_stack_sleeve", bm, mats[:2], paint_mat_idx=-1)


def add_inner_telescoping_mast(bm, wing_y=-0.10, gusset_x=0.44, wing_z=0.25):
    """Inner cross-drilled telescoping mast strictly at X=0 (Z in [-0.56, +0.24]) + twin V-gussets."""
    # Inner sliding mast (width=0.048, depth=0.088, Z in [-0.56, +0.24])
    add_box(bm, (0.0, -0.09, -0.16), (0.048, 0.088, 0.80), mat_idx=1, bevel=0.003, bevel_segs=1)
    # Height-index locking collars every 12 cm along mast
    for z_ring in (-0.42, -0.30, -0.18, -0.06, 0.06, 0.16):
        add_box(bm, (0.0, -0.09, z_ring), (0.054, 0.094, 0.014), mat_idx=0, bevel=0.001, bevel_segs=1)
    # Twin angled billet V-gussets fanning from center mast up to wing underside
    for sx in (-1.0, 1.0):
        add_rod(bm, (0.0, -0.09, 0.10), (sx * gusset_x, wing_y, wing_z), 0.015, mat_idx=1, segments=10)
        add_box(bm, (sx * gusset_x, wing_y, wing_z), (0.052, 0.110, 0.018), mat_idx=1, bevel=0.002, bevel_segs=1)
    # Center saddle bracket
    add_box(bm, (0.0, wing_y, wing_z - 0.01), (0.090, 0.130, 0.024), mat_idx=1, bevel=0.002, bevel_segs=1)


def build_stack_wing_1(mats):
    """Stacked Upper Wing #1: GT Carbon High (deck at Z=+0.26)."""
    bm = bmesh.new()
    add_inner_telescoping_mast(bm, wing_y=-0.10, gusset_x=0.44, wing_z=0.25)
    add_lofted_wing(bm, span_half=0.90, chord=0.28, thickness=0.044, camber=0.024,
                    aoa_deg=-11.0, z_center=0.26, y_center=-0.10, sweep_y=0.02, arch_z=0.010, mat_idx=0)
    ep = [(-0.28, 0.16), (0.08, 0.14), (0.06, 0.36), (-0.27, 0.39)]
    add_spoiler_endplates(bm, ep, x_center=0.912, thickness_x=0.018, mat_idx=0, label="cb2079_stack_wing_1")
    return finalize_mesh_object("cb2079_stack_wing_1", bm, mats[:2], paint_mat_idx=-1)


def build_stack_wing_2(mats):
    """Stacked Upper Wing #2: Swan-Neck Overhang Dual-Element (deck at Z=+0.26)."""
    bm = bmesh.new()
    add_inner_telescoping_mast(bm, wing_y=-0.08, gusset_x=0.44, wing_z=0.25)
    add_lofted_wing(bm, span_half=0.92, chord=0.27, thickness=0.042, camber=0.022,
                    aoa_deg=-10.0, z_center=0.26, y_center=-0.08, sweep_y=0.015, arch_z=0.008, mat_idx=0)
    add_lofted_wing(bm, span_half=0.91, chord=0.11, thickness=0.020, camber=0.012,
                    aoa_deg=-24.0, z_center=0.315, y_center=-0.22, sweep_y=0.015, arch_z=0.008, mat_idx=0)
    # Top swan-neck overhang hooks flanking center mast
    for sx in (-1.0, 1.0):
        sn = [(-0.04, 0.18), (0.08, 0.24), (0.05, 0.34), (-0.09, 0.33), (-0.11, 0.28), (-0.02, 0.29), (0.02, 0.24)]
        add_extruded_plate_x(bm, sx * 0.44, 0.018, sn, mat_idx=1)
    ep = [(-0.32, 0.16), (0.10, 0.14), (0.07, 0.38), (-0.31, 0.42)]
    add_spoiler_endplates(bm, ep, x_center=0.932, thickness_x=0.018, mat_idx=0, label="cb2079_stack_wing_2")
    return finalize_mesh_object("cb2079_stack_wing_2", bm, mats[:2], paint_mat_idx=-1)


def build_stack_wing_3(mats):
    """Stacked Upper Wing #3: Cyber Split Aero (deck at Z=+0.26)."""
    bm = bmesh.new()
    add_inner_telescoping_mast(bm, wing_y=-0.09, gusset_x=0.42, wing_z=0.24)
    add_lofted_wing(bm, span_half=0.90, chord=0.28, thickness=0.042, camber=0.022,
                    aoa_deg=-11.0, z_center=0.26, y_center=-0.10, sweep_y=-0.04, arch_z=0.025,
                    mat_idx=0, cutout_half=0.14)
    add_lofted_wing(bm, span_half=0.38, chord=0.20, thickness=0.028, camber=0.014,
                    aoa_deg=-16.0, z_center=0.19, y_center=-0.08, sweep_y=0.0, arch_z=0.0, mat_idx=0)
    ep = [(-0.30, 0.14), (0.10, 0.12), (0.05, 0.40), (-0.32, 0.43)]
    add_spoiler_endplates(bm, ep, x_center=0.912, thickness_x=0.018, mat_idx=0, label="cb2079_stack_wing_3")
    return finalize_mesh_object("cb2079_stack_wing_3", bm, mats[:2], paint_mat_idx=-1)


def build_stack_wing_4(mats):
    """Stacked Upper Wing #4: CLK GTR Massive Wing (unit width 1.936m, paired with $clkScale)."""
    bm = bmesh.new()
    add_inner_telescoping_mast(bm, wing_y=-0.15, gusset_x=0.46, wing_z=0.24)
    add_lofted_wing(bm, span_half=0.945, chord=0.38, thickness=0.056, camber=0.030,
                    aoa_deg=-10.0, z_center=0.26, y_center=-0.16, sweep_y=0.015, arch_z=0.008, mat_idx=0)
    add_box(bm, (0.0, -0.345, 0.303), (1.88, 0.016, 0.026), mat_idx=1,
            rot_euler=(math.radians(-10.0), 0.0, 0.0), bevel=0.002, bevel_segs=1)
    ep = [(-0.42, 0.135), (0.10, 0.115), (0.06, 0.375), (-0.40, 0.405)]
    add_spoiler_endplates(bm, ep, x_center=0.956, thickness_x=0.024, mat_idx=0, label="cb2079_stack_wing_4")
    return finalize_mesh_object("cb2079_stack_wing_4", bm, mats[:2], paint_mat_idx=-1)


# ---------------------------------------------------------------------------
# 2. [WELDED] AMATEUR STICK-WELD OVERLAYS (4 GLBs)
# ---------------------------------------------------------------------------

def build_weld_front(weld_mat):
    """2x-bold conformal 90-deg L-bend PBR bad-weld seams along front splitter riser, inner endplates & strut clevises."""
    bm = bmesh.new()
    rng = random.Random(20791)
    # 1. Full-span 90-deg conformal L-bend along bumper mounting flange (Y=+0.05) meeting horizontal splitter deck (Z=0.000)
    riser_pts = [(-0.77 + 1.54 * (i / 30.0), 0.050, 0.000) for i in range(31)]
    add_pbr_weld_seam(
        bm, riser_pts, width=0.130, bead_height=0.025,
        n1_list=(0.0, 0.0, 1.0), n2_list=(0.0, 1.0, 0.0),
        u_offset=0.10, u_tile_len=0.38, flange_ratio=0.58, rng=rng
    )
    # 2. Inner endplate-to-splitter-deck 90-deg L-bend welds (X = +-0.907, Y in [-0.15, +0.11], Z = -0.001)
    for sx in (-1.0, 1.0):
        ep_pts = [(sx * 0.907, -0.15 + 0.26 * (i / 14.0), -0.001) for i in range(15)]
        add_pbr_weld_seam(
            bm, ep_pts, width=0.115, bead_height=0.023,
            n1_list=(-sx, 0.0, 0.0), n2_list=(0.0, 0.0, 1.0),
            u_offset=(0.25 if sx > 0 else 0.72), u_tile_len=0.36, flange_ratio=0.45,
            z_max_clamp=0.068, rng=rng
        )
        # Lower strut clevis 90-deg L-bend (horizontal deck Z=-0.001 + vertical clevis face)
        add_pbr_weld_seam(
            bm, [(sx * 0.39, 0.266, -0.001), (sx * 0.42, 0.266, -0.001), (sx * 0.45, 0.266, -0.001)],
            width=0.095, bead_height=0.020,
            n1_list=(0.0, 0.0, 1.0), n2_list=(0.0, 1.0, 0.0),
            u_offset=(0.35 if sx > 0 else 0.78), u_tile_len=0.34, flange_ratio=0.65, rng=rng
        )
        add_pbr_weld_seam(
            bm, [(sx * 0.39, 0.234, -0.001), (sx * 0.42, 0.234, -0.001), (sx * 0.45, 0.234, -0.001)],
            width=0.095, bead_height=0.020,
            n1_list=(0.0, 0.0, 1.0), n2_list=(0.0, -1.0, 0.0),
            u_offset=(0.55 if sx > 0 else 0.14), u_tile_len=0.34, flange_ratio=0.65, rng=rng
        )
        # Upper bumper clevis weld
        add_pbr_weld_seam(
            bm, [(sx * 0.35, 0.033, 0.215), (sx * 0.38, 0.033, 0.230), (sx * 0.41, 0.033, 0.245)],
            width=0.092, bead_height=0.020,
            normal_hint=(0.0, 1.0, 0.15), u_offset=(0.62 if sx > 0 else 0.18), u_tile_len=0.34, rng=rng
        )
    return finalize_pbr_weld_object("cb2079_weld_front", bm, weld_mat)


def build_weld_rear_lip(weld_mat):
    """2x-bold conformal curved-contour PBR bad-weld seams hugging the exact Wicker Bill curve_y = 0.045*u^2 & -32 deg rake."""
    bm = bmesh.new()
    rng = random.Random(20792)
    rake_rad = math.radians(32.0)
    rake_tan = math.tan(rake_rad)
    c_r, s_r = math.cos(rake_rad), math.sin(rake_rad)

    # 1. Front/top base crease where raked lower carbon blade meets horizontal trunk mounting lip (Z = 0.028)
    n_seg = 40
    front_pts = []
    front_n2 = []
    for i in range(n_seg + 1):
        u = -1.0 + 2.0 * (i / n_seg)
        x = u * 0.87
        curve_y = 0.045 * (u * u)
        y = -0.020 + curve_y - 0.028 * rake_tan + 0.011
        front_pts.append((x, y, 0.028))
        dydx = (0.090 * u) / 0.87
        front_n2.append(Vector((-dydx * c_r, c_r, s_r)).normalized())
    add_pbr_weld_seam(
        bm, front_pts, width=0.132, bead_height=0.026,
        n1_list=(0.0, 0.0, 1.0), n2_list=front_n2,
        u_offset=0.22, u_tile_len=0.38, z_max_clamp=0.145, rng=rng
    )

    # 2. Rear/outer curved lap-joint seam where smoked acrylic wicker tab (z=0.075) overlaps rear face of lower blade
    rear_pts = []
    rear_n = []
    for i in range(n_seg + 1):
        u = -1.0 + 2.0 * (i / n_seg)
        x = u * 0.87
        curve_y = 0.045 * (u * u)
        z = 0.075
        y = -0.042 + curve_y - z * rake_tan
        rear_pts.append((x, y, z))
        dydx = (0.090 * u) / 0.87
        rear_n.append(Vector((dydx * c_r, -c_r, -s_r)).normalized())
    add_pbr_weld_seam(
        bm, rear_pts, width=0.120, bead_height=0.025,
        n1_list=rear_n, n2_list=rear_n,
        u_offset=0.58, u_tile_len=0.38, z_min_clamp=0.016, z_max_clamp=0.195, rng=rng
    )

    # 3. Bold conformal welds on twin rear support rod deck clevises (Z = 0.028)
    for sx in (-1.0, 1.0):
        add_pbr_weld_seam(
            bm, [(sx * 0.41, 0.086, 0.028), (sx * 0.44, 0.086, 0.028), (sx * 0.47, 0.086, 0.028)],
            width=0.096, bead_height=0.021,
            n1_list=(0.0, 0.0, 1.0), n2_list=(0.0, 1.0, 0.0),
            u_offset=(0.48 if sx > 0 else 0.81), u_tile_len=0.34, flange_ratio=0.62, rng=rng
        )
    return finalize_pbr_weld_object("cb2079_weld_rear_lip", bm, weld_mat)


def build_weld_rear_wing(weld_mat):
    """2x-bold exact airfoil-curvature conformal L-bend PBR bad-welds on GT Wing (#3): endplates + upright baseplates."""
    bm = bmesh.new()
    rng = random.Random(20793)
    for sx in (-1.0, 1.0):
        # 1. Upright-to-baseplate conformal 90-deg L-bend welds on BOTH sides of each titanium upright (X = sx*0.48 +- 0.010, Z = 0.018)
        for side_s in (-1.0, 1.0):
            ux = sx * 0.48 + side_s * 0.010
            up_pts = [(ux, -0.075 + 0.150 * (i / 12.0), 0.018) for i in range(13)]
            add_pbr_weld_seam(
                bm, up_pts, width=0.116, bead_height=0.024,
                n1_list=(0.0, 0.0, 1.0), n2_list=(side_s, 0.0, 0.0),
                u_offset=(0.15 if sx > 0 else 0.60) + (0.25 if side_s > 0 else 0.0),
                u_tile_len=0.36, rng=rng
            )

        # 2. EXACT upper airfoil-to-endplate conformal L-bend weld (clamped strictly inside endplate top!)
        u_pts, u_n1, u_n2 = sample_airfoil_endplate_seam(
            x_inner=0.903, sx=sx, span_half=0.90, chord=0.28, thickness=0.044, camber=0.024,
            aoa_deg=-11.0, z_center=0.34, y_center=-0.10, sweep_y=0.02, arch_z=0.010,
            side="upper", n_pts=48
        )
        add_pbr_weld_seam(
            bm, u_pts, width=0.130, bead_height=0.025,
            n1_list=u_n1, n2_list=u_n2,
            u_offset=(0.30 if sx > 0 else 0.77), u_tile_len=0.38,
            flange_ratio=0.46, z_max_clamp=0.435, rng=rng
        )

        # 3. EXACT lower airfoil-to-endplate conformal L-bend weld (clamped strictly inside endplate bottom!)
        l_pts, l_n1, l_n2 = sample_airfoil_endplate_seam(
            x_inner=0.903, sx=sx, span_half=0.90, chord=0.28, thickness=0.044, camber=0.024,
            aoa_deg=-11.0, z_center=0.34, y_center=-0.10, sweep_y=0.02, arch_z=0.010,
            side="lower", n_pts=48
        )
        add_pbr_weld_seam(
            bm, l_pts, width=0.124, bead_height=0.024,
            n1_list=l_n1, n2_list=l_n2,
            u_offset=(0.50 if sx > 0 else 0.08), u_tile_len=0.38,
            flange_ratio=0.46, z_min_clamp=0.235, rng=rng
        )
    return finalize_pbr_weld_object("cb2079_weld_rear_wing", bm, weld_mat)


def build_weld_rear_clk(weld_mat):
    """CLK GTR (#7) 2x-bold exact airfoil-curvature conformal L-bend PBR bad-welds: shark fin + pylons + endplates."""
    bm = bmesh.new()
    rng = random.Random(20794)
    # 1. Center Le Mans shark-fin conformal 90-deg L-bend welds on BOTH sides (X = +-0.011, Z = 0.002)
    for side_s in (-1.0, 1.0):
        fin_pts = [(side_s * 0.011, -0.25 + 0.26 * (i / 14.0), 0.002) for i in range(15)]
        add_pbr_weld_seam(
            bm, fin_pts, width=0.128, bead_height=0.025,
            n1_list=(0.0, 0.0, 1.0), n2_list=(side_s, 0.0, 0.0),
            u_offset=(0.05 if side_s > 0 else 0.52), u_tile_len=0.38, rng=rng
        )

    for sx in (-1.0, 1.0):
        # 2. Beefy inboard GT1 pylon-to-baseplate conformal 90-deg L-bend welds (X = sx*0.46 +- 0.017, Z = 0.017)
        for side_s in (-1.0, 1.0):
            px = sx * 0.46 + side_s * 0.017
            py_pts = [(px, -0.21 + 0.24 * (i / 14.0), 0.017) for i in range(15)]
            add_pbr_weld_seam(
                bm, py_pts, width=0.128, bead_height=0.025,
                n1_list=(0.0, 0.0, 1.0), n2_list=(side_s, 0.0, 0.0),
                u_offset=(0.25 if sx > 0 else 0.70) + (0.30 if side_s > 0 else 0.0),
                u_tile_len=0.38, rng=rng
            )

        # 3. EXACT CLK GTR upper airfoil-to-endplate conformal L-bend weld (clamped strictly inside endplate top!)
        u_pts, u_n1, u_n2 = sample_airfoil_endplate_seam(
            x_inner=0.944, sx=sx, span_half=0.945, chord=0.38, thickness=0.056, camber=0.030,
            aoa_deg=-10.0, z_center=0.245, y_center=-0.16, sweep_y=0.015, arch_z=0.008,
            side="upper", n_pts=48
        )
        add_pbr_weld_seam(
            bm, u_pts, width=0.144, bead_height=0.028,
            n1_list=u_n1, n2_list=u_n2,
            u_offset=(0.12 if sx > 0 else 0.62), u_tile_len=0.42,
            flange_ratio=0.46, z_max_clamp=0.358, rng=rng
        )

        # 4. EXACT CLK GTR lower airfoil-to-endplate conformal L-bend weld (clamped strictly inside endplate bottom!)
        l_pts, l_n1, l_n2 = sample_airfoil_endplate_seam(
            x_inner=0.944, sx=sx, span_half=0.945, chord=0.38, thickness=0.056, camber=0.030,
            aoa_deg=-10.0, z_center=0.245, y_center=-0.16, sweep_y=0.015, arch_z=0.008,
            side="lower", n_pts=48
        )
        add_pbr_weld_seam(
            bm, l_pts, width=0.134, bead_height=0.026,
            n1_list=l_n1, n2_list=l_n2,
            u_offset=(0.44 if sx > 0 else 0.88), u_tile_len=0.42,
            flange_ratio=0.46, z_min_clamp=0.118, rng=rng
        )
    return finalize_pbr_weld_object("cb2079_weld_rear_clk", bm, weld_mat)


# ---------------------------------------------------------------------------
# 3. [XMAS LIGHTS] DOLLAR-STORE STRING LIGHTS (9 GLBs)
# ---------------------------------------------------------------------------

def _place_string_bulbs(bm_a, bm_b, wire_pts, normals, rng, bulb_stride=2,
                        bulb_positions_out=None):
    """
    Distribute authentic pointed teardrop mini Christmas bulbs along wire_pts:
      - ~25% permanently burnt-out dead smoked glass bulbs on _a (EmissiveEV=0.0)
      - ~55% normal multicolor bulbs (EV=4.2..5.0) split across _a steady & _b flicker
      - ~20% extra-bright overdriven bulbs (EV=16.0 blown-out warm white) on _b
    """
    color_idx = 0
    for i in range(0, len(wire_pts), bulb_stride):
        p = Vector(wire_pts[i])
        n = Vector(normals[i]).normalized()
        # Crooked messy bulb mounting angle
        n = (n + Vector((rng.uniform(-0.45, 0.45), rng.uniform(-0.45, 0.45), rng.uniform(-0.32, 0.32)))).normalized()
        if bulb_positions_out is not None:
            bulb_positions_out.append(p)
        roll = rng.random()
        if roll < 0.25:
            # ~25% visibly OFF / burnt-out dead glass bulb on _a
            add_xmas_bulb(bm_a, p, n, socket_mat_idx=0, bulb_mat_idx=2, radius=0.0062, length=0.024)
        elif roll < 0.56:
            # Steady lit multicolor bulb on _a
            add_xmas_bulb(bm_a, p, n, socket_mat_idx=0, bulb_mat_idx=3 + (color_idx % 4), radius=0.0064, length=0.025)
        elif roll < 0.80:
            # Flickering normal multicolor bulb on _b (ribbed green socket stays on _a!)
            add_xmas_socket(bm_a, p, n, socket_mat_idx=0)
            add_xmas_bulb(bm_b, p, n, socket_mat_idx=None, bulb_mat_idx=(color_idx % 4), radius=0.0064, length=0.025)
        else:
            # ~20% extra-bright overdriven EV=16.0 blown-out bulb on _b
            add_xmas_socket(bm_a, p, n, socket_mat_idx=0)
            add_xmas_bulb(bm_b, p, n, socket_mat_idx=None, bulb_mat_idx=4, radius=0.0072, length=0.028)
        color_idx += 1


def _ensure_all_mats_present(bm, n_mats, anchor=(0.0, 0.0, 0.0)):
    """Guarantee every material slot has >= 1 micro-face so WolvenKit never hits an empty submesh."""
    used = {f.material_index for f in bm.faces}
    for m_i in range(n_mats):
        if m_i not in used:
            add_box(bm, anchor, (0.002, 0.002, 0.002), mat_idx=m_i)


def build_xmas_front(mats_a, mats_b):
    """
    Front Splitter Xmas Lights (_a base + _b flickering):
    Lifted cleanly +18..+26 mm ABOVE/AHEAD of splitter deck, lip & struts (ZERO splitter clipping!),
    with messy curvy/sagging twisted twin green wire + 6 wrinkly silver-gray duct-tape strips.
    """
    bm_a = bmesh.new()
    bm_b = bmesh.new()
    rng = random.Random(20795)

    # Sloppy wavy draping strand cleanly ABOVE/AHEAD of splitter blade (Z >= +0.020, Y >= +0.30..+0.34 at center)
    pts = []
    norms = []
    n_pts = 72
    for i in range(n_pts):
        u = -1.0 + 2.0 * (i / (n_pts - 1))
        x = u * 0.88
        # Follows outer envelope of splitter_2/3/4 with +20 mm forward/upward clearance so ZERO clipping!
        y_edge = 0.335 - 0.175 * (u * u)
        y = y_edge + 0.020 * math.sin(u * math.pi * 6.0) + rng.uniform(-0.005, 0.005)
        z = 0.026 + 0.016 * math.cos(u * math.pi * 5.0)
        pts.append((x, y, z))
        norms.append((0.0, 0.65, 0.76))
    add_twisted_green_wire(bm_a, pts, rng, strand_r=0.0023, twist_r=0.0028, pitch=0.028, mat_idx=0, messiness=1.15)
    _place_string_bulbs(bm_a, bm_b, pts, norms, rng, bulb_stride=2)

    # Strut messy spiral wraps clearly outside titanium tie-rods (radius 0.026 m > strut 0.009 m)
    for sx in (-1.0, 1.0):
        s_pts = []
        s_norms = []
        p0 = Vector((sx * 0.42, 0.27, 0.028))
        p1 = Vector((sx * 0.38, 0.05, 0.225))
        for k in range(18):
            t = k / 17.0
            a = k * 1.15
            c = p0.lerp(p1, t)
            off = Vector((math.cos(a) * 0.025, math.sin(a) * 0.025, 0.0))
            s_pts.append(c + off)
            s_norms.append(off.normalized())
        add_twisted_green_wire(bm_a, s_pts, rng, strand_r=0.0021, twist_r=0.0025, pitch=0.026, mat_idx=0, messiness=0.75)
        _place_string_bulbs(bm_a, bm_b, s_pts, s_norms, rng, bulb_stride=3)

    # 6 wrinkly silver-gray duct-tape strips slapped cleanly on top of the splitter lip (Z = +0.015)
    for tx in (-0.74, -0.48, -0.18, 0.16, 0.46, 0.72):
        u = tx / 0.88
        ty = 0.275 - 0.145 * (u * u)
        add_wrinkly_duct_tape_strip(
            bm_a, (tx, ty, 0.015),
            tangent_vec=(rng.uniform(-0.3, 0.3), 1.0, 0.0),
            normal_vec=(0.0, 0.1, 1.0),
            length=0.088, width=0.042, mat_idx=1, rng=rng
        )

    _ensure_all_mats_present(bm_a, len(mats_a), anchor=(0.0, 0.25, 0.025))
    _ensure_all_mats_present(bm_b, len(mats_b), anchor=(0.0, 0.25, 0.025))
    return (
        finalize_mesh_object("cb2079_xmas_front_a", bm_a, mats_a, paint_mat_idx=-1),
        finalize_mesh_object("cb2079_xmas_front_b", bm_b, mats_b, paint_mat_idx=-1),
    )


def build_xmas_lip(mats_a, mats_b):
    """
    Rear Wicker Bill (#6) Xmas Lights:
    FULL 360-DEGREE HORIZONTAL WRAP (3 wavy loops crossing front face +Y, right edge X>+0.89,
    back face -Y, and left edge X<-0.89) + 8 crumpled wrinkly duct-tape strips + hard 4-side assertion!
    """
    bm_a = bmesh.new()
    bm_b = bmesh.new()
    rng = random.Random(20796)

    rake_tan = math.tan(math.radians(32.0))
    span_half = 0.906  # wraps outside Wicker Bill blade edge (0.890)

    def blade_y_mid(x, z):
        u = max(-1.0, min(1.0, x / 0.89))
        return -0.026 + 0.045 * (u * u) - z * rake_tan

    all_bulb_pts = []
    # 3 wavy horizontal 360-degree loops around the entire Wicker Bill blade
    for loop_idx, z_base in enumerate((0.056, 0.118, 0.174)):
        loop_pts = []
        loop_norms = []
        # 1) Front face (+Y): X from -span_half to +span_half
        n_face = 22
        for i in range(n_face):
            t = i / (n_face - 1)
            x = -span_half + 2.0 * span_half * t
            z = z_base + 0.011 * math.sin(t * math.pi * 5.0 + loop_idx * 1.7)
            y = blade_y_mid(x, z) + 0.025 + rng.uniform(-0.002, 0.003)
            loop_pts.append((x, y, z))
            loop_norms.append((0.0, 0.92, 0.38))
        # 2) Right side edge wrap (X > +0.895, wrapping from +Y around to -Y)
        for k in range(1, 5):
            ang = k * (math.pi / 5.0)
            x = span_half + 0.010 * math.sin(ang)
            z = z_base + 0.005 * math.cos(ang)
            y = blade_y_mid(0.89, z) + 0.025 * math.cos(ang)
            loop_pts.append((x, y, z))
            loop_norms.append((math.sin(ang), math.cos(ang), 0.15))
        # 3) Back face (-Y): X from +span_half to -span_half
        for i in range(n_face):
            t = i / (n_face - 1)
            x = span_half - 2.0 * span_half * t
            z = z_base - 0.011 * math.sin(t * math.pi * 4.5 + loop_idx * 2.1)
            y = blade_y_mid(x, z) - 0.026 + rng.uniform(-0.003, 0.002)
            loop_pts.append((x, y, z))
            loop_norms.append((0.0, -0.94, 0.34))
        # 4) Left side edge wrap (X < -0.895, wrapping from -Y around to +Y)
        for k in range(1, 5):
            ang = k * (math.pi / 5.0)
            x = -span_half - 0.010 * math.sin(ang)
            z = z_base - 0.005 * math.cos(ang)
            y = blade_y_mid(-0.89, z) - 0.025 * math.cos(ang)
            loop_pts.append((x, y, z))
            loop_norms.append((-math.sin(ang), -math.cos(ang), 0.15))

        add_twisted_green_wire(bm_a, loop_pts, rng, strand_r=0.0022, twist_r=0.0025, pitch=0.028, mat_idx=0, closed=True)
        _place_string_bulbs(bm_a, bm_b, loop_pts, loop_norms, rng, bulb_stride=2,
                            bulb_positions_out=all_bulb_pts)

    # Hard Python assertion: bulbs MUST exist on all 4 perimeter sides of the Wicker Bill!
    n_front = sum(1 for p in all_bulb_pts if abs(p.x) < 0.85 and p.y > blade_y_mid(p.x, p.z) + 0.012)
    n_back = sum(1 for p in all_bulb_pts if abs(p.x) < 0.85 and p.y < blade_y_mid(p.x, p.z) - 0.012)
    n_left = sum(1 for p in all_bulb_pts if p.x < -0.892)
    n_right = sum(1 for p in all_bulb_pts if p.x > 0.892)
    assert n_front >= 12 and n_back >= 12 and n_left >= 3 and n_right >= 3, (
        f"Wicker Bill 360-wrap assertion FAILED: front={n_front} back={n_back} left={n_left} right={n_right}"
    )
    print(f"[ASSERT PASS] cb2079_xmas_lip 360-deg wrap: front={n_front}, back={n_back}, left={n_left}, right={n_right}")

    # 8 crumpled wrinkly silver-gray duct-tape strips folded over front & back of blade
    for idx_t, tx in enumerate((-0.78, -0.56, -0.34, -0.10, 0.12, 0.36, 0.58, 0.78)):
        tz = 0.085 + (idx_t % 3) * 0.042
        ym = blade_y_mid(tx, tz)
        # Back face strip
        add_wrinkly_duct_tape_strip(
            bm_a, (tx, ym - 0.022, tz),
            tangent_vec=(rng.uniform(-0.25, 0.25), -0.53, 0.85),
            normal_vec=(0.0, -0.85, -0.53),
            length=0.092, width=0.044, mat_idx=1, rng=rng
        )
        # Front face strip on alternating positions
        if idx_t % 2 == 0:
            add_wrinkly_duct_tape_strip(
                bm_a, (tx, ym + 0.022, tz),
                tangent_vec=(rng.uniform(-0.25, 0.25), -0.53, 0.85),
                normal_vec=(0.0, 0.85, 0.53),
                length=0.085, width=0.042, mat_idx=1, rng=rng
            )

    _ensure_all_mats_present(bm_a, len(mats_a), anchor=(0.0, -0.05, 0.10))
    _ensure_all_mats_present(bm_b, len(mats_b), anchor=(0.0, -0.05, 0.10))
    return (
        finalize_mesh_object("cb2079_xmas_lip_a", bm_a, mats_a, paint_mat_idx=-1),
        finalize_mesh_object("cb2079_xmas_lip_b", bm_b, mats_b, paint_mat_idx=-1),
    )


def build_xmas_wing(mats_a, mats_b):
    """Rear Pedestal Wing Xmas Lights: candy-cane helical wrap around wing blade & twin stanchions + 6 tape strips."""
    bm_a = bmesh.new()
    bm_b = bmesh.new()
    rng = random.Random(20797)

    # Helical candy-cane wrap along mainplane X in [-0.88, +0.88]
    pts = []
    norms = []
    n_pts = 84
    for i in range(n_pts):
        u = -1.0 + 2.0 * (i / (n_pts - 1))
        x = u * 0.88
        ang = i * 0.72
        y = -0.10 + 0.155 * math.cos(ang)
        z = 0.34 + 0.044 * math.sin(ang) - 0.022 * math.cos(ang)
        pts.append((x, y, z))
        norms.append((0.0, math.cos(ang), math.sin(ang)))
    add_twisted_green_wire(bm_a, pts, rng, strand_r=0.0022, twist_r=0.0025, pitch=0.028, mat_idx=0)
    _place_string_bulbs(bm_a, bm_b, pts, norms, rng, bulb_stride=2)

    # Sloppy downward spiral around twin stanchions X=+-0.48
    for sx in (-1.0, 1.0):
        u_pts = []
        u_norms = []
        for k in range(20):
            t = k / 19.0
            a = k * 1.05
            z = 0.32 * (1.0 - t) + 0.02 * t
            y = -0.06 * (1.0 - t) + 0.01 * t + 0.058 * math.cos(a)
            x = sx * 0.48 + 0.026 * math.sin(a)
            u_pts.append((x, y, z))
            u_norms.append((math.sin(a), math.cos(a), 0.1))
        add_twisted_green_wire(bm_a, u_pts, rng, strand_r=0.0020, twist_r=0.0023, pitch=0.026, mat_idx=0)
        _place_string_bulbs(bm_a, bm_b, u_pts, u_norms, rng, bulb_stride=3)

    # 6 wrinkly duct-tape strips slapped onto wing mainplane
    for tx in (-0.75, -0.45, -0.15, 0.15, 0.45, 0.75):
        add_wrinkly_duct_tape_strip(
            bm_a, (tx, -0.10, 0.368),
            tangent_vec=(rng.uniform(-0.2, 0.2), 1.0, -0.18),
            normal_vec=(0.0, 0.18, 1.0),
            length=0.110, width=0.046, mat_idx=1, rng=rng
        )

    _ensure_all_mats_present(bm_a, len(mats_a), anchor=(0.0, -0.10, 0.34))
    _ensure_all_mats_present(bm_b, len(mats_b), anchor=(0.0, -0.10, 0.34))
    return (
        finalize_mesh_object("cb2079_xmas_wing_a", bm_a, mats_a, paint_mat_idx=-1),
        finalize_mesh_object("cb2079_xmas_wing_b", bm_b, mats_b, paint_mat_idx=-1),
    )


def build_xmas_tail_segment(seg_idx, mats_tail):
    """
    One segment of the 3-segment kinematic whipping dangling tail (cb2079_xmas_tail_1..3).
    Length = 0.32 m strictly along -Z from pivot (0, 0, 0) to (0, 0, -0.32).
    """
    bm = bmesh.new()
    rng = random.Random(207980 + seg_idx)
    seg_len = 0.32

    # Tangled double-strand dark-green wire hanging from (0,0,0) to (0,0,-0.32)
    strand1 = []
    strand2 = []
    n_s = 16
    for i in range(n_s):
        t = i / (n_s - 1)
        z = -t * seg_len
        env = math.sin(t * math.pi)
        ang = t * math.pi * 3.0 + seg_idx * 1.4
        strand1.append((0.016 * env * math.cos(ang), 0.016 * env * math.sin(ang), z))
        strand2.append((-0.014 * env * math.sin(ang * 1.3), 0.014 * env * math.cos(ang * 1.3), z))
    add_twisted_green_wire(bm, strand1, rng, strand_r=0.0022, twist_r=0.0026, pitch=0.026, mat_idx=0)
    add_tube_along_points(bm, strand2, radius=0.0024, mat_idx=0, segments=5)

    # 7 pointed mini teardrop bulbs along the dangling strand (dead + multicolor + EV=16.0 overdriven)
    bulb_palette = [2, 1, 3, 4, 6, 5, 1]
    for k in range(7):
        t = 0.10 + 0.80 * (k / 6.0)
        z = -t * seg_len
        a = k * 1.35 + seg_idx * 0.9
        p = Vector((0.012 * math.cos(a), 0.012 * math.sin(a), z))
        out = Vector((math.cos(a), math.sin(a), -0.35)).normalized()
        m_i = bulb_palette[(k + seg_idx * 2) % len(bulb_palette)]
        add_xmas_bulb(bm, p, out, socket_mat_idx=0, bulb_mat_idx=m_i,
                      radius=(0.0072 if m_i == 6 else 0.0062), length=(0.028 if m_i == 6 else 0.024))

    # Tail segment 3 gets a dangling female end-connector plug at the very tip
    if seg_idx == 3:
        add_box(bm, (0.0, 0.0, -seg_len - 0.014), (0.020, 0.016, 0.032), mat_idx=0, bevel=0.003, bevel_segs=1)

    _ensure_all_mats_present(bm, len(mats_tail), anchor=(0.0, 0.0, -0.16))
    return finalize_mesh_object(f"cb2079_xmas_tail_{seg_idx}", bm, mats_tail, paint_mat_idx=-1)


# ---------------------------------------------------------------------------
# QA Render Grids (aero_styling_welds.png & aero_styling_xmas.png)
# ---------------------------------------------------------------------------

def render_combo_grid(panels, out_png, cols, rows, res_x=520, res_y=390, samples=22, night=False):
    """Render panels where each panel specifies a list of visible objects, camera loc, target, lens."""
    if os.environ.get("CB2079_SKIP_RENDER") == "1":
        print(f"[SKIP RENDER] {out_png}")
        return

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

    e_mul = 0.22 if night else 1.0
    add_area("Key", (3.2, 3.4, 3.6), (0.0, 0.0, 0.15), 950.0 * e_mul, 3.0, (1.0, 0.97, 0.93))
    add_area("Fill", (-3.5, 2.2, 2.5), (0.0, 0.0, 0.15), 550.0 * e_mul, 4.0, (0.75, 0.85, 1.0))
    add_area("Rim", (0.0, -4.0, 2.8), (0.0, 0.0, 0.15), 700.0 * e_mul, 3.5, (0.95, 0.98, 1.0))

    bm_f = bmesh.new()
    bmesh.ops.create_grid(bm_f, x_segments=1, y_segments=1, size=8.0)
    mf = bpy.data.meshes.new("qa_style_floor")
    bm_f.to_mesh(mf)
    bm_f.free()
    floor = bpy.data.objects.new("QAStyleFloor", mf)
    floor.location = Vector((0.0, 0.0, -0.35))
    bpy.context.scene.collection.objects.link(floor)
    floor.data.materials.append(make_pbr_mat("qa_style_floor_mat", (0.07, 0.08, 0.09), metallic=0.0, roughness=0.65))

    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"

    world = bpy.data.worlds.new("QAStyleWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.015, 0.018, 0.025, 1.0) if night else (0.06, 0.07, 0.09, 1.0)
        bg.inputs["Strength"].default_value = 0.25 if night else 0.85

    cam_d = bpy.data.cameras.new("QAStyleCam")
    cam = bpy.data.objects.new("QAStyleCam", cam_d)
    bpy.context.scene.collection.objects.link(cam)
    scene.camera = cam

    all_objs = [o for o in bpy.data.objects if o.type == "MESH" and o != floor]
    tmp_files = []
    for idx, (vis_list, loc, tgt, lens, pre_cb) in enumerate(panels):
        if pre_cb is not None:
            pre_cb()
        vis_set = set(vis_list)
        for o in all_objs:
            o.hide_render = (o not in vis_set)
        cam_d.lens = lens
        cam.location = Vector(loc)
        cam.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        tp = os.path.join(tempfile.gettempdir(), f"cb2079_style_{os.getpid()}_{idx}.png")
        scene.render.filepath = tp
        bpy.ops.render.render(write_still=True)
        tmp_files.append(tp)

    imgs = [bpy.data.images.load(p) for p in tmp_files]
    w, h = imgs[0].size
    ow, oh = w * cols, h * rows
    stitched = bpy.data.images.new("style_grid", width=ow, height=oh, alpha=False)
    out_pix = [0.02] * (ow * oh * 4)
    pix_list = [list(im.pixels[:]) for im in imgs]
    rs = w * 4
    os_ = ow * 4

    for idx, pix in enumerate(pix_list):
        r = idx // cols
        c = idx % cols
        dst_row_y = (rows - 1 - r) * h
        dst_col_x = c * rs
        for y in range(h):
            ob = (dst_row_y + y) * os_ + dst_col_x
            sb = y * rs
            out_pix[ob : ob + rs] = pix[sb : sb + rs]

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
    sz = os.path.getsize(out_png)
    print(f"[RENDER] {out_png} ({sz:,} bytes)")
    assert sz < 2_000_000, f"Render {out_png} exceeds 2 MB ({sz} bytes)"


def main():
    _, _, _, _, glb_dir, _, samples_dir = get_paths()
    clear_scene()

    # Materials
    mat_carbon = make_pbr_mat("aero_carbon", (0.032, 0.034, 0.040), metallic=0.15, roughness=0.38)
    mat_titanium = make_pbr_mat("aero_titanium", (0.58, 0.60, 0.64), metallic=0.88, roughness=0.26)
    mat_acrylic = make_pbr_mat("aero_smoked_acrylic", (0.055, 0.062, 0.075), metallic=0.05, roughness=0.10, clearcoat=0.95)
    aero_mats = [mat_carbon, mat_titanium, mat_acrylic]

    mat_weld_pbr = get_or_create_weld_pbr_material()

    mat_wire_green = make_pbr_mat("xmas_wire_green", (0.03, 0.14, 0.04), metallic=0.05, roughness=0.62)
    mat_duct_tape = make_pbr_mat("xmas_duct_tape", (0.48, 0.50, 0.52), metallic=0.22, roughness=0.52)
    mat_bulb_dead = make_pbr_mat("xmas_bulb_dead", (0.06, 0.06, 0.07), metallic=0.05, roughness=0.15)
    mat_bulb_red = make_pbr_mat("xmas_bulb_red", (1.0, 0.08, 0.06), metallic=0.0, roughness=0.12,
                                emission=(1.0, 0.08, 0.05), emission_strength=5.0)
    mat_bulb_green = make_pbr_mat("xmas_bulb_green", (0.08, 1.0, 0.16), metallic=0.0, roughness=0.12,
                                  emission=(0.08, 1.0, 0.15), emission_strength=4.8)
    mat_bulb_blue = make_pbr_mat("xmas_bulb_blue", (0.10, 0.35, 1.0), metallic=0.0, roughness=0.12,
                                 emission=(0.10, 0.35, 1.0), emission_strength=5.2)
    mat_bulb_yellow = make_pbr_mat("xmas_bulb_yellow", (1.0, 0.80, 0.12), metallic=0.0, roughness=0.12,
                                   emission=(1.0, 0.78, 0.10), emission_strength=5.0)
    mat_bulb_overdrive = make_pbr_mat("xmas_bulb_overdrive", (1.0, 0.98, 0.90), metallic=0.0, roughness=0.06,
                                      emission=(1.0, 0.96, 0.86), emission_strength=16.0)

    xmas_mats_a = [mat_wire_green, mat_duct_tape, mat_bulb_dead, mat_bulb_red, mat_bulb_green, mat_bulb_blue, mat_bulb_yellow]
    xmas_mats_b = [mat_bulb_red, mat_bulb_green, mat_bulb_blue, mat_bulb_yellow, mat_bulb_overdrive]
    xmas_mats_tail = [mat_wire_green, mat_bulb_dead, mat_bulb_red, mat_bulb_green, mat_bulb_blue, mat_bulb_yellow, mat_bulb_overdrive]

    # 1. Build 5 Stacked Double-Wing GLBs
    stack_sleeve = build_stack_sleeve(aero_mats)
    stack_wings = [
        build_stack_wing_1(aero_mats),
        build_stack_wing_2(aero_mats),
        build_stack_wing_3(aero_mats),
        build_stack_wing_4(aero_mats),
    ]

    # Telescoping overlap & floorpan intrusion assertions
    sl_zs = [v.co.z for v in stack_sleeve.data.vertices]
    sw_zs = [v.co.z for v in stack_wings[0].data.vertices]
    sl_min, sl_max = min(sl_zs), max(sl_zs)
    sw_min = min(sw_zs)
    # At +20 cm (h=0.20, sleeve_off=0.10):
    assert (sl_min + 0.10) >= -0.40 and (sw_min + 0.20) >= -0.38, "Telescoping +20cm pokes too deep!"
    # At +100 cm (h=1.00, sleeve_off=0.46):
    overlap_100 = (sl_max + 0.46) - (sw_min + 1.00)
    assert overlap_100 >= 0.055 and (sl_min + 0.46) <= -0.01, f"Telescoping +100cm gap! overlap={overlap_100:.3f}"
    print(f"[ASSERT PASS] Telescoping mast: sl=[{sl_min:.2f},{sl_max:.2f}], sw_min={sw_min:.2f}, overlap@100cm={overlap_100*100:.1f}cm")

    # 2. Build 4 [WELDED] GLBs using photo-realistic PBR weld_pbr_bad material + height-sampled UV fillet strips!
    weld_front = build_weld_front(mat_weld_pbr)
    weld_lip = build_weld_rear_lip(mat_weld_pbr)
    weld_wing = build_weld_rear_wing(mat_weld_pbr)
    weld_clk = build_weld_rear_clk(mat_weld_pbr)

    # 3. Build 9 [XMAS LIGHTS] GLBs
    xmas_front_a, xmas_front_b = build_xmas_front(xmas_mats_a, xmas_mats_b)
    xmas_lip_a, xmas_lip_b = build_xmas_lip(xmas_mats_a, xmas_mats_b)
    xmas_wing_a, xmas_wing_b = build_xmas_wing(xmas_mats_a, xmas_mats_b)
    xmas_tails = [build_xmas_tail_segment(k, xmas_mats_tail) for k in (1, 2, 3)]

    all_exports = (
        [stack_sleeve] + stack_wings +
        [weld_front, weld_lip, weld_wing, weld_clk] +
        [xmas_front_a, xmas_front_b, xmas_lip_a, xmas_lip_b, xmas_wing_a, xmas_wing_b] +
        xmas_tails
    )
    assert len(all_exports) == 18, f"Expected 18 exports, got {len(all_exports)}"
    for obj in all_exports:
        export_glb_object(obj, glb_dir)

    # Build reference base aero parts (not exported here) solely for QA render composition!
    ref_sp2 = build_splitter_2(aero_mats)
    ref_sl3 = build_spoiler_3(aero_mats)
    ref_sl6 = build_spoiler_6(aero_mats)
    ref_sl7 = build_spoiler_7(aero_mats)

    # Render 1: aero_styling_welds.png (2x2: Front Weld, Wicker Weld, CLK Inner Endplate Weld, Stacked Double Wing +80cm)
    def prep_stack_80():
        stack_sleeve.location = Vector((0.0, 0.0, 0.38))
        stack_wings[3].location = Vector((0.0, 0.0, 0.80))

    def reset_stack():
        stack_sleeve.location = Vector((0.0, 0.0, 0.0))
        stack_wings[3].location = Vector((0.0, 0.0, 0.0))

    weld_panels = [
        ([ref_sp2, weld_front], (1.30, 1.48, 0.68), (0.0, 0.08, 0.05), 44.0, reset_stack),
        ([ref_sl6, weld_lip], (1.25, -1.40, 0.72), (0.0, -0.04, 0.08), 46.0, reset_stack),
        ([ref_sl7, weld_clk], (0.36, -0.58, 0.42), (0.92, -0.15, 0.25), 55.0, reset_stack),  # TIGHT MACRO CLOSE-UP of continuous molten caterpillar weld + porosity craters!
        ([ref_sl7, stack_sleeve, stack_wings[3], weld_clk], (2.45, -2.55, 1.55), (0.0, -0.14, 0.56), 36.0, prep_stack_80),
    ]
    render_combo_grid(weld_panels, os.path.join(samples_dir, "aero_styling_welds.png"),
                      cols=2, rows=2, res_x=560, res_y=400, samples=22, night=False)
    reset_stack()

    # Render 2: aero_styling_xmas.png (2x2 Night Studio: Front Xmas, Wicker 360 Rear, TIGHT MACRO of pointy bulbs + twisted wire + dead/EV16 contrast, Wing + 3-Seg Tail)
    def prep_tail():
        xmas_tails[0].location = Vector((0.88, -0.12, 0.30))
        xmas_tails[1].location = Vector((0.88, -0.12, -0.02))
        xmas_tails[2].location = Vector((0.88, -0.12, -0.34))

    def reset_tail():
        for t in xmas_tails:
            t.location = Vector((0.0, 0.0, 0.0))

    xmas_panels = [
        ([ref_sp2, xmas_front_a, xmas_front_b], (1.45, 1.65, 0.75), (0.0, 0.08, 0.06), 44.0, reset_tail),
        ([ref_sl6, xmas_lip_a, xmas_lip_b], (1.35, -1.45, 0.72), (0.0, -0.05, 0.12), 46.0, reset_tail),
        ([ref_sl6, xmas_lip_a, xmas_lip_b], (-0.28, -0.52, 0.24), (-0.08, -0.10, 0.12), 62.0, reset_tail),  # TIGHT MACRO CLOSE-UP of pointy teardrop bulbs + ribbed sockets + braided twin wire!
        ([ref_sl3, xmas_wing_a, xmas_wing_b] + xmas_tails, (1.85, -1.95, 0.65), (0.25, -0.10, 0.05), 38.0, prep_tail),
    ]
    render_combo_grid(xmas_panels, os.path.join(samples_dir, "aero_styling_xmas.png"),
                      cols=2, rows=2, res_x=560, res_y=400, samples=24, night=True)
    reset_tail()
    print("[DONE] Built 18 aero styling/stack GLBs + 2 QA render PNGs.")


if __name__ == "__main__":
    main()
