"""
Cyberpunk 2079 (Patch 2.51) - AAA Photo-Realistic PBR Bad-Weld Helper
Uses Blender's built-in bpy.data.images + numpy (zero external deps) to process
assets/car_mods/textures/cb2079_bad_weld_src.jpg into 4 seamless tileable 1024x512 PBR maps:
  - cb2079_bad_weld_d.png  (BaseColor)
  - cb2079_bad_weld_n.png  (Tangent-Space Normal)
  - cb2079_bad_weld_r.png  (Roughness)
  - cb2079_bad_weld_m.png  (Metalness)
And provides:
  - get_or_create_weld_pbr_material() -> Blender Principled BSDF material 'weld_pbr_bad'
  - add_pbr_weld_seam(bm, pts, ...)   -> Height-sampled UV-mapped 3D corner fillet ribbon
  - finalize_pbr_weld_object(name, bm, mat) -> Preserves exact strip UVMap + smooth shading
"""

import math
import os
import random
import bpy
import bmesh
import numpy as np
from mathutils import Vector

_PBR_CACHE = {
    "ready": False,
    "height": None,
    "paths": {},
}


def _get_textures_dir():
    repo_root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
    tex_dir = os.path.join(repo_root, "assets", "car_mods", "textures")
    os.makedirs(tex_dir, exist_ok=True)
    return tex_dir


def _resize_bilinear(arr, out_h, out_w):
    """Pure numpy vectorized bilinear resize of (H, W, C) float32 array."""
    in_h, in_w, c = arr.shape
    ys = np.linspace(0.0, in_h - 1.0, out_h, dtype=np.float32)
    xs = np.linspace(0.0, in_w - 1.0, out_w, dtype=np.float32)
    y0 = np.floor(ys).astype(np.int32)
    x0 = np.floor(xs).astype(np.int32)
    y1 = np.minimum(y0 + 1, in_h - 1)
    x1 = np.minimum(x0 + 1, in_w - 1)
    wy = (ys - y0)[:, None, None]
    wx = (xs - x0)[None, :, None]

    top = arr[y0[:, None], x0[None, :]] * (1.0 - wx) + arr[y0[:, None], x1[None, :]] * wx
    bot = arr[y1[:, None], x0[None, :]] * (1.0 - wx) + arr[y1[:, None], x1[None, :]] * wx
    return top * (1.0 - wy) + bot * wy


def _save_rgba_png(arr_hwc, out_path, colorspace="sRGB"):
    """Save a (H, W, 4) float32 [0..1] numpy array as a PNG via bpy.data.images."""
    h, w, _ = arr_hwc.shape
    img = bpy.data.images.new(os.path.basename(out_path), width=w, height=h, alpha=True, float_buffer=False)
    img.colorspace_settings.name = colorspace
    # Blender image pixels are bottom-up flat RGBA
    flat = np.clip(arr_hwc, 0.0, 1.0).astype(np.float32).ravel()
    img.pixels.foreach_set(flat)
    img.filepath_raw = out_path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def _box_blur_x_wrap(arr2d, radius=2):
    """Fast horizontal wrap-around box blur for multi-scale normal map generation."""
    acc = np.zeros_like(arr2d)
    for k in range(-radius, radius + 1):
        acc += np.roll(arr2d, k, axis=1)
    acc /= float(2 * radius + 1)
    out = np.zeros_like(arr2d)
    h = arr2d.shape[0]
    for k in range(-radius, radius + 1):
        idx = np.clip(np.arange(h) + k, 0, h - 1)
        out += acc[idx, :]
    out /= float(2 * radius + 1)
    return out


def ensure_weld_pbr_textures():
    """Load cb2079_bad_weld_src.jpg, crop/tile to 1024x512, derive d/n/r/m PNGs + heightfield."""
    if _PBR_CACHE["ready"]:
        return _PBR_CACHE["paths"], _PBR_CACHE["height"]

    tex_dir = _get_textures_dir()
    src_path = os.path.join(tex_dir, "cb2079_bad_weld_src.jpg")
    assert os.path.exists(src_path), f"Missing source weld scan: {src_path}"

    src_img = bpy.data.images.load(src_path, check_existing=False)
    sw, sh = src_img.size
    raw = np.empty(sw * sh * 4, dtype=np.float32)
    src_img.pixels.foreach_get(raw)
    bpy.data.images.remove(src_img)
    rgba = raw.reshape((sh, sw, 4))

    # Crop active weld+HAZ horizontal band (V in [22%..78%] of height)
    y_lo = int(round(sh * 0.22))
    y_hi = int(round(sh * 0.78))
    cropped = rgba[y_lo:y_hi, :, :]

    # Resize cleanly to 1024x512 (H=512, W=1024)
    out_h, out_w = 512, 1024
    base = _resize_bilinear(cropped, out_h, out_w)

    # Apply smooth 10% horizontal wrap cross-fade at left/right edges so U tiles seamlessly!
    fade_w = int(round(out_w * 0.10))
    shifted = np.roll(base, out_w // 2, axis=1)
    # Crossfade strictly across the seam zone near left/right borders using cosine blend
    blend = np.zeros(out_w, dtype=np.float32)
    t_ramp = 0.5 * (1.0 - np.cos(np.linspace(0.0, math.pi, fade_w, dtype=np.float32)))
    blend[:fade_w] = 1.0 - t_ramp
    blend[-fade_w:] = t_ramp
    # Actually cross-fade left edge with wrapped right edge smoothly
    left_src = base[:, :fade_w, :].copy()
    right_src = base[:, -fade_w:, :].copy()
    w_lin = (0.5 * (1.0 - np.cos(np.linspace(0.0, math.pi, fade_w, dtype=np.float32))))[None, :, None]
    seam_blend = right_src * (1.0 - w_lin) + left_src * w_lin
    base[:, :fade_w, :] = seam_blend
    base[:, -fade_w:, :] = seam_blend
    base[:, :, 3] = 1.0

    # Derive physical weld descriptors from albedo scan
    r = base[:, :, 0]
    g = base[:, :, 1]
    b = base[:, :, 2]
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    is_brown = np.clip((r - b) * 3.2, 0.0, 1.0) * np.clip(1.0 - lum * 1.1, 0.0, 1.0)
    is_hole = np.clip((0.16 - lum) * 7.5, 0.0, 1.0)
    is_bright_steel = np.clip((lum - 0.36) * 2.4, 0.0, 1.0) * (1.0 - is_brown)

    # Center-band Gaussian envelope along V (weld bead raised in V in [0.28..0.72], HAZ flush at 0 & 1)
    v_grid = np.linspace(0.0, 1.0, out_h, dtype=np.float32)[:, None]
    bead_env = np.exp(-((v_grid - 0.5) / 0.21) ** 2)
    edge_taper = np.clip(np.minimum(v_grid / 0.10, (1.0 - v_grid) / 0.10), 0.0, 1.0)

    # Heightfield [0..1]: raised weld ridge + bright puddle swells - deep porosity pits - slag recesses + spatter pips
    h_raw = (
        bead_env * (0.42 + 0.58 * lum - 0.65 * is_hole - 0.22 * is_brown)
        + (1.0 - bead_env) * (0.14 * np.clip(lum - 0.45, 0.0, 1.0) - 0.18 * is_hole)
    )
    h_map = np.clip(h_raw * edge_taper, 0.0, 1.0)

    # Multi-scale Sobel tangent-space Normal map (wrapping cleanly in X!)
    h_smooth = _box_blur_x_wrap(h_map, radius=3)
    h_fine = h_map - _box_blur_x_wrap(h_map, radius=1)
    h_comb = 0.72 * h_smooth + 0.28 * h_map + 0.45 * h_fine

    dx = (np.roll(h_comb, -1, axis=1) - np.roll(h_comb, 1, axis=1)) * 0.5
    dy = np.zeros_like(h_comb)
    dy[1:-1, :] = (h_comb[2:, :] - h_comb[:-2, :]) * 0.5

    n_strength = 9.5
    nx = -dx * n_strength
    ny = -dy * n_strength
    nz = np.ones_like(nx)
    n_len = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    n_rgba = np.ones((out_h, out_w, 4), dtype=np.float32)
    n_rgba[:, :, 0] = 0.5 + 0.5 * (nx / n_len)
    n_rgba[:, :, 1] = 0.5 + 0.5 * (ny / n_len)
    n_rgba[:, :, 2] = 0.5 + 0.5 * (nz / n_len)

    # Roughness map: ~0.32..0.44 semi-glossy on bright raw steel ridges, ~0.84..0.94 matte on slag/soot/porosity
    rough = 0.78 - 0.42 * is_bright_steel * bead_env + 0.16 * is_brown + 0.16 * is_hole
    rough = np.clip(rough, 0.28, 0.95)
    r_rgba = np.ones((out_h, out_w, 4), dtype=np.float32)
    r_rgba[:, :, 0] = rough
    r_rgba[:, :, 1] = rough
    r_rgba[:, :, 2] = rough

    # Metalness map: ~0.88 on raw silver weld steel, ~0.08 on brown flux slag, soot, and black pinholes
    metal = 0.25 + 0.65 * is_bright_steel * (0.5 + 0.5 * bead_env) - 0.55 * is_brown - 0.60 * is_hole
    metal = np.clip(metal, 0.06, 0.92)
    m_rgba = np.ones((out_h, out_w, 4), dtype=np.float32)
    m_rgba[:, :, 0] = metal
    m_rgba[:, :, 1] = metal
    m_rgba[:, :, 2] = metal

    paths = {
        "d": os.path.join(tex_dir, "cb2079_bad_weld_d.png"),
        "n": os.path.join(tex_dir, "cb2079_bad_weld_n.png"),
        "r": os.path.join(tex_dir, "cb2079_bad_weld_r.png"),
        "m": os.path.join(tex_dir, "cb2079_bad_weld_m.png"),
    }
    _save_rgba_png(base, paths["d"], colorspace="sRGB")
    _save_rgba_png(n_rgba, paths["n"], colorspace="Non-Color")
    _save_rgba_png(r_rgba, paths["r"], colorspace="Non-Color")
    _save_rgba_png(m_rgba, paths["m"], colorspace="Non-Color")

    _PBR_CACHE["ready"] = True
    _PBR_CACHE["height"] = h_map
    _PBR_CACHE["paths"] = paths
    print(f"[WELD PBR] Generated 4 seamless 1024x512 PBR maps in {tex_dir}")
    return paths, h_map


def get_or_create_weld_pbr_material():
    """Return ONE clean Blender PBR material 'weld_pbr_bad' wired to d/n/r/m maps."""
    existing = bpy.data.materials.get("weld_pbr_bad")
    if existing is not None:
        return existing

    paths, _ = ensure_weld_pbr_textures()
    mat = bpy.data.materials.new(name="weld_pbr_bad")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")

    def add_tex(path, cs_name, loc_x, loc_y):
        node = nt.nodes.new("ShaderNodeTexImage")
        img = bpy.data.images.load(path, check_existing=True)
        img.colorspace_settings.name = cs_name
        node.image = img
        node.location = (loc_x, loc_y)
        return node

    t_d = add_tex(paths["d"], "sRGB", -600, 300)
    t_m = add_tex(paths["m"], "Non-Color", -600, 50)
    t_r = add_tex(paths["r"], "Non-Color", -600, -200)
    t_n = add_tex(paths["n"], "Non-Color", -600, -450)

    nmap = nt.nodes.new("ShaderNodeNormalMap")
    nmap.inputs["Strength"].default_value = 1.6
    nmap.location = (-280, -450)

    nt.links.new(t_d.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(t_m.outputs["Color"], bsdf.inputs["Metallic"])
    nt.links.new(t_r.outputs["Color"], bsdf.inputs["Roughness"])
    nt.links.new(t_n.outputs["Color"], nmap.inputs["Color"])
    nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def _sample_height(h_map, u, v):
    h, w = h_map.shape
    iu = int(round((u % 1.0) * (w - 1))) % w
    iv = max(0, min(h - 1, int(round(max(0.0, min(1.0, v)) * (h - 1)))))
    return float(h_map[iv, iu])


def sample_airfoil_endplate_seam(x_inner, sx, span_half, chord, thickness, camber, aoa_deg,
                                 z_center, y_center, sweep_y=0.0, arch_z=0.0,
                                 side="upper", n_pts=48):
    """
    Sample the EXACT intersection curve between a lofted cambered wing airfoil (matching
    build_aero_pack.add_lofted_wing) and the flat vertical inner face of an endplate at X = sx * x_inner.
    Returns (pts, n1_list, n2_list) where:
      - pts: exact 3D points along the upper or lower airfoil camber curve
      - n1_list: exact endplate inner face normal (-sx, 0, 0)
      - n2_list: exact local outward airfoil surface normal at every point
    """
    aoa_rad = math.radians(aoa_deg)
    ca, sa = math.cos(aoa_rad), math.sin(aoa_rad)
    frac = min(1.0, abs(x_inner) / max(span_half, 1e-4))
    dy = sweep_y * (frac * frac)
    dz = arch_z * (1.0 - frac * frac)

    def eval_ang(ang):
        t = 0.5 * (1.0 + math.cos(ang))
        yl = (t - 0.5) * chord
        thick = thickness * math.sin(ang) * (0.65 + 0.35 * t)
        camb = -camber * (4.0 * t * (1.0 - t))
        zl = camb + 0.5 * thick
        py = yl * ca - zl * sa
        pz = yl * sa + zl * ca
        return (sx * x_inner, y_center + py + dy, z_center + pz + dz)

    if side == "upper":
        ang_start, ang_end = 0.05 * math.pi, 0.95 * math.pi
    else:
        ang_start, ang_end = 1.05 * math.pi, 1.95 * math.pi

    pts = []
    n1_list = []
    n2_list = []
    eps = 0.004
    n_ep = Vector((-sx, 0.0, 0.0))
    for i in range(n_pts):
        u = i / (n_pts - 1)
        ang = ang_start + (ang_end - ang_start) * u
        p = eval_ang(ang)
        pm = eval_ang(ang - eps)
        pp = eval_ang(ang + eps)
        ty = pp[1] - pm[1]
        tz = pp[2] - pm[2]
        # Outward normal in YZ plane perpendicular to curve tangent (0, ty, tz)
        # Increasing ang goes LE->TE on upper (ty < 0), so (-tz, ty) has Z < 0; flip to (+tz, -ty) for upper!
        n_air = Vector((0.0, tz, -ty))
        if n_air.length < 1e-6:
            n_air = Vector((0.0, 0.0, 1.0 if side == "upper" else -1.0))
        else:
            n_air.normalize()
        # Orient outward from airfoil interior (upper points roughly +Z, lower points roughly -Z)
        if side == "upper" and n_air.z < 0.0:
            n_air = -n_air
        elif side == "lower" and n_air.z > 0.0:
            n_air = -n_air
        pts.append(p)
        n1_list.append(n_ep.copy())
        n2_list.append(n_air)
    return pts, n1_list, n2_list


def _expand_normal_list(n_spec, count):
    if n_spec is None:
        return None
    if isinstance(n_spec, Vector):
        v = n_spec.normalized()
        return [v.copy() for _ in range(count)]
    if isinstance(n_spec, (tuple, list)) and len(n_spec) == 3 and isinstance(n_spec[0], (int, float)):
        v = Vector(n_spec).normalized()
        return [v.copy() for _ in range(count)]
    assert len(n_spec) == count, f"Normal list length {len(n_spec)} != pts length {count}"
    return [Vector(n).normalized() for n in n_spec]


def add_pbr_weld_seam(bm, pts, width=0.128, bead_height=0.025, normal_hint=(0.0, 0.0, 1.0),
                      n1_list=None, n2_list=None, u_offset=0.0, u_tile_len=0.38,
                      flange_ratio=0.5, z_min_clamp=None, z_max_clamp=None, mat_idx=0, rng=None):
    """
    Build a conformal 2-surface L-bend height-sampled UV-mapped 3D bad-weld ribbon along pts:
      - When n1_list & n2_list (exact local normals of parent Surface A & Surface B) are provided:
          * V = 0.5 sits right in the exact intersection crease P_i of the 2 surfaces!
          * V in [0.0..0.5] flange hugs Surface A flush (0.3..0.8 mm clearance) along tangent_A!
          * V in [0.5..1.0] flange hugs Surface B flush (0.3..0.8 mm clearance) along tangent_B!
          * V in [0.28..0.72] molten weld bead bulges outward along corner bisector (n1+n2).normalized()
            modulated by the real bad-weld photo heightfield so irregular puddles & porosity craters
            bridge the exact curved corner with ZERO gap and ZERO straight-plank bridging!
      - Falls back to single-surface flush ribbon using normal_hint if n1_list/n2_list omitted.
    """
    _, h_map = ensure_weld_pbr_textures()
    vecs = [Vector(p) for p in pts]
    if len(vecs) < 2:
        return

    n1s = _expand_normal_list(n1_list, len(vecs))
    n2s = _expand_normal_list(n2_list, len(vecs))
    nh_fallback = Vector(normal_hint).normalized()
    uv_layer = bm.loops.layers.uv.verify()

    # Resample path densely (~1.0 cm step) while interpolating local surface normals n1, n2
    dense = []
    arc_s = 0.0
    for i in range(len(vecs) - 1):
        p0, p1 = vecs[i], vecs[i + 1]
        dlen = (p1 - p0).length
        if dlen < 1e-5:
            continue
        steps = max(2, int(math.ceil(dlen / 0.010)))
        t_dir = (p1 - p0).normalized()
        for s in range(steps):
            u_seg = s / steps
            p = p0.lerp(p1, u_seg)
            if n1s is not None and n2s is not None:
                na = n1s[i].lerp(n1s[i + 1], u_seg)
                nb = n2s[i].lerp(n2s[i + 1], u_seg)
                na = na.normalized() if na.length > 1e-5 else n1s[i]
                nb = nb.normalized() if nb.length > 1e-5 else n2s[i]
            else:
                na, nb = nh_fallback, nh_fallback
            dense.append((p, t_dir, na, nb, arc_s + u_seg * dlen))
        arc_s += dlen

    if not dense:
        return
    t_last = (vecs[-1] - vecs[-2]).normalized()
    na_last = n1s[-1] if n1s is not None else nh_fallback
    nb_last = n2s[-1] if n2s is not None else nh_fallback
    dense.append((vecs[-1], t_last, na_last, nb_last, arc_s))

    n_rings = len(dense)
    n_v = 17
    vs = [k / (n_v - 1) for k in range(n_v)]
    flange_a = width * flange_ratio
    flange_b = width * (1.0 - flange_ratio)

    rings = []
    ring_us = []
    ring_bisectors = []
    for i, (p, t_dir, na, nb, s_dist) in enumerate(dense):
        u_coord = (s_dist / max(0.06, u_tile_len)) + u_offset
        ring_us.append(u_coord)
        end_t = min(1.0, i / 2.2, (n_rings - 1 - i) / 2.2)
        end_t = max(0.20, end_t)

        dot_ab = max(-0.99, min(0.99, na.dot(nb)))
        is_corner = (n1s is not None and n2s is not None and dot_ab < 0.96)
        if is_corner:
            dir_a = nb - na * dot_ab
            dir_b = na - nb * dot_ab
            if dir_a.length < 1e-4 or dir_b.length < 1e-4:
                is_corner = False
            else:
                dir_a.normalize()
                dir_b.normalize()
                bisector = na + nb
                if bisector.length < 1e-4:
                    bisector = dir_a.cross(t_dir)
                bisector.normalize()

        if not is_corner:
            bisector = na.normalized()
            side = t_dir.cross(bisector)
            if side.length < 1e-4:
                side = t_dir.cross(Vector((1.0, 0.0, 0.0)))
            side.normalize()
            dir_a = -side
            dir_b = side
            na = bisector
            nb = bisector

        ring_bisectors.append(bisector)
        ring = []
        for v_coord in vs:
            h_val = _sample_height(h_map, u_coord, v_coord)
            bead_mask = math.exp(-((v_coord - 0.5) / 0.24) ** 2)
            edge_w = math.sin(v_coord * math.pi)
            bulge = bead_height * (0.20 * bead_mask + 0.80 * h_val * (0.15 + 0.85 * edge_w)) * end_t
            if v_coord <= 0.5:
                s_fl = (0.5 - v_coord) * 2.0  # 0 at crease, 1 at outer HAZ edge on Surface A
                lift = 0.0003 + 0.0005 * (1.0 - s_fl)
                pt = p + dir_a * (s_fl * flange_a) + na * lift + bisector * bulge
            else:
                s_fl = (v_coord - 0.5) * 2.0  # 0 at crease, 1 at outer HAZ edge on Surface B
                lift = 0.0003 + 0.0005 * (1.0 - s_fl)
                pt = p + dir_b * (s_fl * flange_b) + nb * lift + bisector * bulge
            if z_min_clamp is not None and pt.z < z_min_clamp:
                pt.z = z_min_clamp
            if z_max_clamp is not None and pt.z > z_max_clamp:
                pt.z = z_max_clamp
            ring.append(bm.verts.new(pt))
        rings.append(ring)

    # Determine consistent outward winding from middle quad against corner bisector
    flip_winding = False
    mid_i = n_rings // 2
    mid_k = n_v // 2
    if n_rings >= 2:
        e_u = rings[min(n_rings - 1, mid_i + 1)][mid_k].co - rings[max(0, mid_i - 1)][mid_k].co
        e_v = rings[mid_i][min(n_v - 1, mid_k + 1)].co - rings[mid_i][max(0, mid_k - 1)].co
        # Quad (r0[k], r1[k], r1[k+1], r0[k+1]) has normal ~ e_u x e_v
        if e_u.cross(e_v).dot(ring_bisectors[mid_i]) < 0.0:
            flip_winding = True

    for i in range(n_rings - 1):
        r0, r1 = rings[i], rings[i + 1]
        u0, u1 = ring_us[i], ring_us[i + 1]
        for k in range(n_v - 1):
            v0, v1 = vs[k], vs[k + 1]
            if flip_winding:
                f = bm.faces.new((r0[k], r0[k + 1], r1[k + 1], r1[k]))
                uvs = ((u0, v0), (u0, v1), (u1, v1), (u1, v0))
            else:
                f = bm.faces.new((r0[k], r1[k], r1[k + 1], r0[k + 1]))
                uvs = ((u0, v0), (u1, v0), (u1, v1), (u0, v1))
            f.material_index = mat_idx
            for loop, uv in zip(f.loops, uvs):
                loop[uv_layer].uv = uv


def finalize_pbr_weld_object(name, bm, mat):
    """Finalize a PBR weld mesh preserving its exact strip UVMap + smooth shading."""
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name + "_mesh")
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(mat)
    for poly in obj.data.polygons:
        poly.use_smooth = True
    assert len(obj.data.uv_layers) == 1, f"{name}: expected 1 UV layer, got {len(obj.data.uv_layers)}"
    return obj
