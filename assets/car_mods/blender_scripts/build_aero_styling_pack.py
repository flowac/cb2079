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


def add_terrible_weld_seam(bm, pts, rng, base_r=0.013, spatter_count=32, halo_width=0.036, normal_hint=(0.0, 0.0, 1.0)):
    """
    Build a deliberately terrible, inconsistent, partially bubbling, slightly crooked amateur stick-weld seam:
      - mat 0: weld_bead_slag (lumpy bubbling irregular beads + porosity dimples)
      - mat 1: weld_burn_halo (dark ragged scorched heat-affected halo underneath)
      - mat 2: weld_spatter_rust (sprayed spatter BBs & copper-brown slag crusts)
    """
    nh = Vector(normal_hint).normalized()
    vecs = [Vector(p) for p in pts]
    if len(vecs) < 2:
        return

    # Subdivide path densely with crooked amateur hand-shake wobble (+-6..12 mm)
    dense = []
    for i in range(len(vecs) - 1):
        p0, p1 = vecs[i], vecs[i + 1]
        seg_len = (p1 - p0).length
        steps = max(3, int(seg_len / 0.022))
        t_dir = (p1 - p0).normalized()
        side = t_dir.cross(nh)
        if side.length < 1e-4:
            side = t_dir.cross(Vector((1.0, 0.0, 0.0)))
        side.normalize()
        for s in range(steps):
            u = s / steps
            p = p0.lerp(p1, u)
            wob = rng.uniform(-0.010, 0.010)
            dense.append((p + side * wob, t_dir, side))
    t_last = (vecs[-1] - vecs[-2]).normalized()
    s_last = t_last.cross(nh)
    if s_last.length < 1e-4:
        s_last = t_last.cross(Vector((1.0, 0.0, 0.0)))
    s_last.normalize()
    dense.append((vecs[-1], t_last, s_last))

    # 1. Ragged dark burnt heat-affected halo ribbon (mat 1)
    halo_l = []
    halo_r = []
    for (p, t_dir, side) in dense:
        hw_l = halo_width * rng.uniform(0.65, 1.35)
        hw_r = halo_width * rng.uniform(0.65, 1.35)
        # Slightly raised 1.5 mm off substrate so it reads cleanly without z-fighting
        base_p = p + nh * 0.0015
        halo_l.append(bm.verts.new(base_p - side * hw_l))
        halo_r.append(bm.verts.new(base_p + side * hw_r))
    for i in range(len(dense) - 1):
        f = bm.faces.new((halo_l[i], halo_r[i], halo_r[i + 1], halo_l[i + 1]))
        f.material_index = 1

    # 2. Inconsistent bubbling lumpy weld beads (mat 0 + occasional slag crust mat 2)
    for i, (p, t_dir, side) in enumerate(dense):
        # Occasional thin skipped/cold-lap gap
        if rng.random() < 0.12:
            r_mul = rng.uniform(0.45, 0.65)
        elif rng.random() < 0.22:
            # Big bulbous "bird-poop" bubble where amateur lingered
            r_mul = rng.uniform(1.45, 2.15)
        else:
            r_mul = rng.uniform(0.80, 1.35)
        rx = base_r * r_mul * rng.uniform(0.85, 1.25)
        ry = base_r * r_mul * rng.uniform(0.85, 1.35)
        rz = base_r * r_mul * rng.uniform(0.65, 1.15)
        jitter = side * rng.uniform(-0.005, 0.005) + nh * (rz * 0.45 + rng.uniform(-0.002, 0.004))
        rot = (rng.uniform(0, 6.28), rng.uniform(0, 6.28), rng.uniform(0, 6.28))
        bead_mat = 2 if rng.random() < 0.18 else 0
        verts = add_icosphere_blob(bm, p + jitter, (rx, ry, rz), rot, mat_idx=bead_mat, subdivs=1)
        # Pinhole porosity dimple on ~35% of bubbles
        if rng.random() < 0.35 and len(verts) > 4:
            v_pit = rng.choice(verts)
            c_vec = p + jitter
            v_pit.co = v_pit.co.lerp(c_vec, 0.52)

    # 3. Sprayed spatter BBs (mat 2 & mat 0)
    for _ in range(spatter_count):
        p, t_dir, side = rng.choice(dense)
        off_s = rng.uniform(-0.055, 0.055)
        off_t = rng.uniform(-0.025, 0.025)
        r_bb = rng.uniform(0.0022, 0.0056)
        bb_pos = p + side * off_s + t_dir * off_t + nh * (r_bb * 0.65 + 0.001)
        add_icosphere_blob(
            bm, bb_pos,
            (r_bb, r_bb * rng.uniform(0.8, 1.3), r_bb * 0.72),
            (rng.uniform(0, 6.28), rng.uniform(0, 6.28), rng.uniform(0, 6.28)),
            mat_idx=(2 if rng.random() < 0.70 else 0),
            subdivs=1,
        )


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


def add_xmas_bulb(bm, pos, out_dir, socket_mat_idx, bulb_mat_idx, radius=0.0115, length=0.028):
    """Add a miniature dollar-store incandescent Christmas bulb (green socket + teardrop glass)."""
    d = Vector(out_dir)
    if d.length < 1e-5:
        d = Vector((0.0, 0.0, 1.0))
    else:
        d.normalize()
    q = Vector((0.0, 0.0, 1.0)).rotation_difference(d)
    eul = q.to_euler("XYZ")
    p = Vector(pos)
    if socket_mat_idx is not None:
        add_cyl(bm, p + d * 0.006, 0.0065, 0.0055, 0.012, segments=6, mat_idx=socket_mat_idx, rot_euler=eul)
    bulb_center = p + d * (0.012 + length * 0.45)
    add_icosphere_blob(bm, bulb_center, (radius, radius, length * 0.56), eul, mat_idx=bulb_mat_idx, subdivs=1)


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

def build_weld_front(mats):
    """Amateur stick-welds along front splitter chin lip + strut clevis mounts."""
    bm = bmesh.new()
    rng = random.Random(20791)
    # Crooked lip-to-bumper weld across X in [-0.84, +0.84]
    lip_pts = []
    for i in range(15):
        u = -1.0 + 2.0 * (i / 14.0)
        x = u * 0.84
        y = 0.04 - 0.06 * (u * u) + rng.uniform(-0.006, 0.006)
        lip_pts.append((x, y, 0.008))
    add_terrible_weld_seam(bm, lip_pts, rng, base_r=0.013, spatter_count=40, halo_width=0.038, normal_hint=(0.0, 0.3, 1.0))
    # Messy globs around strut clevis bases & bumper brackets
    for sx in (-1.0, 1.0):
        add_terrible_weld_seam(
            bm,
            [(sx * 0.38, 0.21, 0.008), (sx * 0.42, 0.25, 0.016), (sx * 0.46, 0.23, 0.008)],
            rng, base_r=0.011, spatter_count=16, halo_width=0.028, normal_hint=(0.0, 0.0, 1.0)
        )
        add_terrible_weld_seam(
            bm,
            [(sx * 0.35, 0.03, 0.20), (sx * 0.38, 0.025, 0.23), (sx * 0.41, 0.03, 0.25)],
            rng, base_r=0.010, spatter_count=14, halo_width=0.026, normal_hint=(0.0, 1.0, 0.2)
        )
    return finalize_mesh_object("cb2079_weld_front", bm, mats, paint_mat_idx=-1)


def build_weld_rear_lip(mats):
    """Amateur stick-welds along rear ducktail / Wicker Bill trunk seam + rod clevises."""
    bm = bmesh.new()
    rng = random.Random(20792)
    seam_pts = []
    for i in range(17):
        u = -1.0 + 2.0 * (i / 16.0)
        x = u * 0.86
        curve_y = 0.045 * (u * u)
        seam_pts.append((x, -0.018 + curve_y, 0.022))
    add_terrible_weld_seam(bm, seam_pts, rng, base_r=0.014, spatter_count=46, halo_width=0.040, normal_hint=(0.0, -0.35, 1.0))
    # Rear rod deck clevis welds
    for sx in (-1.0, 1.0):
        add_terrible_weld_seam(
            bm,
            [(sx * 0.40, 0.06, 0.020), (sx * 0.44, 0.075, 0.024), (sx * 0.48, 0.06, 0.020)],
            rng, base_r=0.011, spatter_count=16, halo_width=0.028, normal_hint=(0.0, 0.0, 1.0)
        )
    return finalize_mesh_object("cb2079_weld_rear_lip", bm, mats, paint_mat_idx=-1)


def build_weld_rear_wing(mats):
    """Amateur stick-welds on pedestal baseplates + crooked INNER wing-to-endplate seams (X=+-0.88)."""
    bm = bmesh.new()
    rng = random.Random(20793)
    for sx in (-1.0, 1.0):
        # Pedestal baseplate welds around X=+-0.48
        add_terrible_weld_seam(
            bm,
            [(sx * 0.43, -0.10, 0.015), (sx * 0.48, -0.11, 0.016), (sx * 0.53, -0.02, 0.016),
             (sx * 0.52, 0.09, 0.016), (sx * 0.44, 0.10, 0.015)],
            rng, base_r=0.013, spatter_count=24, halo_width=0.036, normal_hint=(0.0, 0.0, 1.0)
        )
        # Crooked INNER wing-to-endplate weld seams at X=+-0.885 (visible along inner endplate face)
        in_norm = (-sx, 0.0, 0.25)
        add_terrible_weld_seam(
            bm,
            [(sx * 0.885, 0.03, 0.305), (sx * 0.885, -0.08, 0.335), (sx * 0.885, -0.22, 0.375)],
            rng, base_r=0.014, spatter_count=26, halo_width=0.034, normal_hint=in_norm
        )
        # Underside fillet weld at inner endplate
        add_terrible_weld_seam(
            bm,
            [(sx * 0.885, 0.01, 0.275), (sx * 0.885, -0.11, 0.298), (sx * 0.885, -0.21, 0.328)],
            rng, base_r=0.011, spatter_count=16, halo_width=0.028, normal_hint=(-sx, 0.0, -0.4)
        )
    return finalize_mesh_object("cb2079_weld_rear_wing", bm, mats, paint_mat_idx=-1)


def build_weld_rear_clk(mats):
    """CLK GTR dedicated welds (paired with $clkScale): twin pylons + shark fin + INNER endplate welds at X=+-0.942."""
    bm = bmesh.new()
    rng = random.Random(20794)
    # Center shark-fin baseplate weld
    add_terrible_weld_seam(
        bm,
        [(0.0, -0.26, 0.014), (0.012, -0.14, 0.015), (-0.010, -0.02, 0.014)],
        rng, base_r=0.013, spatter_count=22, halo_width=0.034, normal_hint=(0.0, 0.0, 1.0)
    )
    for sx in (-1.0, 1.0):
        # Twin GT1 pylon baseplate welds
        add_terrible_weld_seam(
            bm,
            [(sx * 0.41, -0.22, 0.014), (sx * 0.46, -0.23, 0.016), (sx * 0.51, -0.09, 0.016),
             (sx * 0.50, 0.04, 0.015), (sx * 0.42, 0.04, 0.014)],
            rng, base_r=0.014, spatter_count=26, halo_width=0.038, normal_hint=(0.0, 0.0, 1.0)
        )
        # Wide messy INNER wing-to-endplate weld seams at X=+-0.942 (flush against ep_inner_x=0.944!)
        add_terrible_weld_seam(
            bm,
            [(sx * 0.940, 0.03, 0.218), (sx * 0.940, -0.15, 0.252), (sx * 0.940, -0.34, 0.295)],
            rng, base_r=0.016, spatter_count=32, halo_width=0.042, normal_hint=(-sx, 0.0, 0.35)
        )
        add_terrible_weld_seam(
            bm,
            [(sx * 0.940, 0.01, 0.185), (sx * 0.940, -0.16, 0.205), (sx * 0.940, -0.32, 0.245)],
            rng, base_r=0.013, spatter_count=18, halo_width=0.032, normal_hint=(-sx, 0.0, -0.4)
        )
    return finalize_mesh_object("cb2079_weld_rear_clk", bm, mats, paint_mat_idx=-1)


# ---------------------------------------------------------------------------
# 3. [XMAS LIGHTS] DOLLAR-STORE STRING LIGHTS (9 GLBs)
# ---------------------------------------------------------------------------

def _place_string_bulbs(bm_a, bm_b, wire_pts, normals, rng, bulb_stride=2,
                        bulb_positions_out=None):
    """
    Distribute bulbs along wire_pts:
      - bm_a mats: 0=wire_green, 1=duct_tape, 2=bulb_dead, 3=red, 4=green, 5=blue, 6=yellow
      - bm_b mats: 0=red, 1=green, 2=blue, 3=yellow, 4=overdrive (EV=11.5)
    """
    color_idx = 0
    for i in range(0, len(wire_pts), bulb_stride):
        p = Vector(wire_pts[i])
        n = Vector(normals[i]).normalized()
        # Slightly sloppy crooked bulb angle
        n = (n + Vector((rng.uniform(-0.35, 0.35), rng.uniform(-0.35, 0.35), rng.uniform(-0.25, 0.25)))).normalized()
        if bulb_positions_out is not None:
            bulb_positions_out.append(p)
        roll = rng.random()
        if roll < 0.18:
            # Permanently burnt-out dead smoked glass bulb on _a
            add_xmas_bulb(bm_a, p, n, socket_mat_idx=0, bulb_mat_idx=2, radius=0.011, length=0.026)
        elif roll < 0.62:
            # Steady lit multicolor bulb on _a
            add_xmas_bulb(bm_a, p, n, socket_mat_idx=0, bulb_mat_idx=3 + (color_idx % 4), radius=0.012, length=0.028)
        else:
            # Erratic flickering / overdriven bulb on _b (socket stays on _a so wire looks intact when _b blinks off!)
            add_cyl(bm_a, p + n * 0.006, 0.0065, 0.0055, 0.012, segments=6, mat_idx=0,
                    rot_euler=Vector((0.0, 0.0, 1.0)).rotation_difference(n).to_euler("XYZ"))
            b_mat = 4 if rng.random() < 0.30 else (color_idx % 4)
            add_xmas_bulb(bm_b, p, n, socket_mat_idx=None, bulb_mat_idx=b_mat,
                          radius=(0.0135 if b_mat == 4 else 0.012), length=(0.032 if b_mat == 4 else 0.028))
        color_idx += 1


def _ensure_all_mats_present(bm, n_mats, anchor=(0.0, 0.0, 0.0)):
    """Guarantee every material slot has >= 1 micro-face so WolvenKit never hits an empty submesh."""
    used = {f.material_index for f in bm.faces}
    for m_i in range(n_mats):
        if m_i not in used:
            add_box(bm, anchor, (0.002, 0.002, 0.002), mat_idx=m_i)


def build_xmas_front(mats_a, mats_b):
    """Front Splitter Xmas Lights (_a base + _b flickering): candy-cane lip & strut wrap + 6 duct-tape strips."""
    bm_a = bmesh.new()
    bm_b = bmesh.new()
    rng = random.Random(20795)

    # Candy-cane helical wrap across splitter lip X in [-0.88, +0.88]
    pts = []
    norms = []
    n_pts = 72
    for i in range(n_pts):
        u = -1.0 + 2.0 * (i / (n_pts - 1))
        x = u * 0.88
        ang = i * 0.65
        y_edge = 0.24 - 0.14 * (u * u)
        y = y_edge + 0.026 * math.cos(ang) + rng.uniform(-0.004, 0.004)
        z = -0.006 + 0.024 * math.sin(ang)
        pts.append((x, y, z))
        norms.append((0.0, math.cos(ang) + 0.4, math.sin(ang) + 0.3))
    add_tube_along_points(bm_a, pts, radius=0.0042, mat_idx=0, segments=6)
    _place_string_bulbs(bm_a, bm_b, pts, norms, rng, bulb_stride=2)

    # Strut helical wraps on left & right titanium tie-rods
    for sx in (-1.0, 1.0):
        s_pts = []
        s_norms = []
        p0 = Vector((sx * 0.42, 0.25, 0.01))
        p1 = Vector((sx * 0.38, 0.03, 0.22))
        for k in range(18):
            t = k / 17.0
            a = k * 1.15
            c = p0.lerp(p1, t)
            off = Vector((math.cos(a) * 0.017, math.sin(a) * 0.017, 0.0))
            s_pts.append(c + off)
            s_norms.append(off.normalized())
        add_tube_along_points(bm_a, s_pts, radius=0.0038, mat_idx=0, segments=6)
        _place_string_bulbs(bm_a, bm_b, s_pts, s_norms, rng, bulb_stride=3)

    # 6 wrinkly silver-gray duct-tape strips slapped across the splitter lip
    for tx in (-0.74, -0.48, -0.18, 0.16, 0.46, 0.72):
        u = tx / 0.88
        ty = 0.23 - 0.14 * (u * u)
        add_wrinkly_duct_tape_strip(
            bm_a, (tx, ty, 0.008),
            tangent_vec=(rng.uniform(-0.3, 0.3), 1.0, 0.0),
            normal_vec=(0.0, 0.1, 1.0),
            length=0.088, width=0.042, mat_idx=1, rng=rng
        )

    _ensure_all_mats_present(bm_a, len(mats_a), anchor=(0.0, 0.15, 0.0))
    _ensure_all_mats_present(bm_b, len(mats_b), anchor=(0.0, 0.15, 0.0))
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

        add_tube_along_points(bm_a, loop_pts, radius=0.0044, mat_idx=0, segments=6, closed=True)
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
    add_tube_along_points(bm_a, pts, radius=0.0044, mat_idx=0, segments=6)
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
        add_tube_along_points(bm_a, u_pts, radius=0.0040, mat_idx=0, segments=6)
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
    add_tube_along_points(bm, strand1, radius=0.0044, mat_idx=0, segments=6)
    add_tube_along_points(bm, strand2, radius=0.0036, mat_idx=0, segments=6)

    # 7 bulbs along the dangling strand (dead + multicolor + overdriven EV=11.5)
    bulb_palette = [2, 3, 4, 5, 6, 1, 2]
    for k in range(7):
        t = 0.10 + 0.80 * (k / 6.0)
        z = -t * seg_len
        a = k * 1.35 + seg_idx * 0.9
        p = Vector((0.012 * math.cos(a), 0.012 * math.sin(a), z))
        out = Vector((math.cos(a), math.sin(a), -0.35)).normalized()
        m_i = bulb_palette[(k + seg_idx * 2) % len(bulb_palette)]
        add_xmas_bulb(bm, p, out, socket_mat_idx=0, bulb_mat_idx=m_i,
                      radius=(0.014 if m_i == 6 else 0.012), length=(0.032 if m_i == 6 else 0.028))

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

    mat_weld_slag = make_pbr_mat("weld_bead_slag", (0.28, 0.29, 0.31), metallic=0.72, roughness=0.58)
    mat_weld_halo = make_pbr_mat("weld_burn_halo", (0.032, 0.030, 0.036), metallic=0.18, roughness=0.86)
    mat_weld_spatter = make_pbr_mat("weld_spatter_rust", (0.34, 0.16, 0.08), metallic=0.45, roughness=0.68)
    weld_mats = [mat_weld_slag, mat_weld_halo, mat_weld_spatter]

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
    mat_bulb_overdrive = make_pbr_mat("xmas_bulb_overdrive", (1.0, 0.96, 0.85), metallic=0.0, roughness=0.08,
                                      emission=(1.0, 0.94, 0.78), emission_strength=11.5)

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

    # 2. Build 4 [WELDED] GLBs
    weld_front = build_weld_front(weld_mats)
    weld_lip = build_weld_rear_lip(weld_mats)
    weld_wing = build_weld_rear_wing(weld_mats)
    weld_clk = build_weld_rear_clk(weld_mats)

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
        ([ref_sp2, weld_front], (1.35, 1.55, 0.72), (0.0, 0.08, 0.05), 44.0, reset_stack),
        ([ref_sl6, weld_lip], (1.30, -1.45, 0.78), (0.0, -0.04, 0.08), 46.0, reset_stack),
        ([ref_sl7, weld_clk], (-0.25, -1.25, 0.52), (0.72, -0.15, 0.24), 48.0, reset_stack),  # close-up inner endplate weld!
        ([ref_sl7, stack_sleeve, stack_wings[3], weld_clk], (2.45, -2.55, 1.55), (0.0, -0.14, 0.56), 36.0, prep_stack_80),
    ]
    render_combo_grid(weld_panels, os.path.join(samples_dir, "aero_styling_welds.png"),
                      cols=2, rows=2, res_x=560, res_y=400, samples=20, night=False)
    reset_stack()

    # Render 2: aero_styling_xmas.png (2x2 Night Studio: Front Xmas, Wicker 360 Rear, Wicker 360 Front-Edge, Wing + 3-Seg Tail)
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
        ([ref_sl6, xmas_lip_a, xmas_lip_b], (-1.45, 1.15, 0.65), (-0.35, 0.00, 0.12), 48.0, reset_tail),
        ([ref_sl3, xmas_wing_a, xmas_wing_b] + xmas_tails, (1.85, -1.95, 0.65), (0.25, -0.10, 0.05), 38.0, prep_tail),
    ]
    render_combo_grid(xmas_panels, os.path.join(samples_dir, "aero_styling_xmas.png"),
                      cols=2, rows=2, res_x=560, res_y=400, samples=22, night=True)
    reset_tail()
    print("[DONE] Built 18 aero styling/stack GLBs + 2 QA render PNGs.")


if __name__ == "__main__":
    main()
