"""
Cyberpunk 2079 (Patch 2.51) - Automated 98-Chassis Headless BVH Surface Fitment Solver

Reads %TEMP%/cb2079_fitment_donors/donors_manifest.json + exported exterior GLBs,
assembles each of the 98 chassis in exact Base-local SE(3) space with separate
BVHTrees for solid bodywork, glass/windows, and wheels/tires, classifies every
vehicle's body archetype from geometry, solves zero-gap / zero-clip anchors for:
  - Front splitter chin (splitterPos, frontChinWidth, frontWidthScale)
  - Rear lip & wing (lipSpoilerPos, wingSpoilerPos, rearDeckWidth, rearWidthScale, tailAnchorPos)
  - Engine-bay / frunk ECU laptop (ecuPos, ecuYaw)
  - Rear-left window cord anchor (cordAnchorPos) & underglow/NOS lights
  - Exact wheelbaseM, per-axle wheel scales / posBits / rFront / rRear / brake SE(3) deltas
  - Slots 1..4 beater 3D decal panel frames (center, normal, uAxis, vAxis, pitchDeg, rollDeg, uLim, vLim)

Outputs (committed to repo, zero local paths):
  - assets/car_mods/chassis_fitment_98.json
  - r6/scripts/Edgerunners2079/Edgerunners2079ChassisMetrics.reds
  - r6/scripts/Edgerunners2079/Edgerunners2079StockWheelCatalog.reds

Run headless via:
  blender.exe --background --python-exit-code 1 --python assets/car_mods/blender_scripts/solve_allcars_fitment.py
"""

import glob
import hashlib
import json
import math
import os
import sys
import tempfile
try:
    import bpy
    from mathutils import Vector, Matrix, Euler, Quaternion
    from mathutils.bvhtree import BVHTree
    _HAS_BLENDER = True
except ImportError:
    bpy = None
    Vector = Matrix = Euler = Quaternion = BVHTree = None
    _HAS_BLENDER = False

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "..", ".."))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

if _HAS_BLENDER:
    from _car_mod_common import clear_scene, collect_gltf_real_meshes, get_paths

R_QUARTZ = 0.3569
W_RIM_REF = 0.3000
X_REF_OUT = -0.2760
X_REF_IN = 0.0240
R_LIP_REF = 0.2995
R_BORE_REF = 0.2550
R_SPINNER_MAX_REF = 0.2410
QUARTZ_TIRE_DEPOT = "base\\vehicles\\standard\\v_standard2_archer_quartz\\entities\\meshes\\v_standard2_archer_quartz__ext01_tire_fl_01.mesh"

CORNER_TO_SLOT = {
    "fl": "wheel_front_left",
    "fr": "wheel_front_right",
    "bl": "wheel_back_left",
    "br": "wheel_back_right",
    "flb": "wheel_front_left_b",
    "frb": "wheel_front_right_b",
    "blb": "wheel_back_left_b",
    "brb": "wheel_back_right_b",
}

BEATER_SLOT_BY_STEM = {
    "v_standard2_makigai_maimai_01_basic_01": 1,
    "v_standard2_thorton_galena_01__basic_01": 2,
    "v_standard2_archer_hella__basic_01": 3,
    "v_standard2_mizutani_hozuki__basic_01": 4,
}


def clamp(v, lo, hi):
    return lo if v < lo else (hi if v > hi else v)


def mat_from_flat16(arr):
    return Matrix((
        (arr[0], arr[1], arr[2], arr[3]),
        (arr[4], arr[5], arr[6], arr[7]),
        (arr[8], arr[9], arr[10], arr[11]),
        (arr[12], arr[13], arr[14], arr[15]),
    ))


# Cache imported GLB local-space (verts, tris) keyed by filepath so shared meshes load once
_GLB_MESH_CACHE = {}


def load_glb_geometry(glb_path):
    if glb_path in _GLB_MESH_CACHE:
        return _GLB_MESH_CACHE[glb_path]
    if not os.path.exists(glb_path):
        _GLB_MESH_CACHE[glb_path] = ([], [])
        return [], []

    before = set(bpy.data.objects)
    try:
        bpy.ops.import_scene.gltf(filepath=glb_path)
    except Exception as exc:
        print(f"  [WARN] Failed importing GLB {os.path.basename(glb_path)}: {exc}")
        _GLB_MESH_CACHE[glb_path] = ([], [])
        return [], []

    new_objs = [o for o in bpy.data.objects if o not in before]
    bpy.context.view_layer.update()
    real_meshes = collect_gltf_real_meshes(new_objs)
    verts = []
    tris = []
    v_off = 0
    for o in real_meshes:
        mw = o.matrix_world
        me = o.data
        for v in me.vertices:
            verts.append(mw @ v.co)
        for p in me.polygons:
            nv = len(p.vertices)
            if nv == 3:
                tris.append((p.vertices[0] + v_off, p.vertices[1] + v_off, p.vertices[2] + v_off))
            elif nv >= 4:
                v0 = p.vertices[0] + v_off
                for k in range(1, nv - 1):
                    tris.append((v0, p.vertices[k] + v_off, p.vertices[k + 1] + v_off))
        v_off += len(me.vertices)

    for o in new_objs:
        me = o.data if o.type == "MESH" else None
        bpy.data.objects.remove(o, do_unlink=True)
        if me is not None and me.users == 0:
            bpy.data.meshes.remove(me)

    _GLB_MESH_CACHE[glb_path] = (verts, tris)
    return verts, tris


def build_transformed_bvh(parts, glb_dir):
    verts = []
    tris = []
    v_off = 0
    for part in parts:
        gp = os.path.join(glb_dir, part["glbKey"] + ".glb")
        lv, lt = load_glb_geometry(gp)
        if not lv or not lt:
            continue
        m = mat_from_flat16(part["mat"])
        for v in lv:
            verts.append(m @ v)
        for t in lt:
            tris.append((t[0] + v_off, t[1] + v_off, t[2] + v_off))
        v_off += len(lv)
    if not verts or not tris:
        return None, verts
    return BVHTree.FromPolygons(verts, tris), verts


def ray_z_down(bvh, x, y, z_top=4.5, max_dist=8.0):
    if bvh is None:
        return None, None
    loc, norm, _, _ = bvh.ray_cast(Vector((x, y, z_top)), Vector((0.0, 0.0, -1.0)), max_dist)
    return loc, norm


def ray_solid_no_glass_z(bvh_solid, bvh_glass, x, y, z_top=4.5):
    loc_s, norm_s = ray_z_down(bvh_solid, x, y, z_top)
    if loc_s is None:
        return None, None, False
    if bvh_glass is not None:
        loc_g, _ = ray_z_down(bvh_glass, x, y, z_top)
        if loc_g is not None and loc_g.z >= loc_s.z - 0.020:
            return loc_s, norm_s, True  # glass sits above/at solid -> blocked by glass!
    return loc_s, norm_s, False


def classify_archetype(stem, bvh_solid, bvh_glass, solid_verts, fl, bl, ground_z):
    if not solid_verts:
        return "sedan_coupe"
    min_y = min(v.y for v in solid_verts)
    max_y = max(v.y for v in solid_verts)
    zs_sorted = sorted(v.z for v in solid_verts)
    z_p98 = zs_sorted[min(len(zs_sorted) - 1, int(len(zs_sorted) * 0.985))]
    body_len = max_y - min_y
    body_h = z_p98 - ground_z

    # Sample longitudinal center/rail solid and glass profile along rear 60% of car
    y_rear_glass_min = None
    if bvh_glass is not None:
        for i in range(40):
            y = min_y + 0.04 + (max_y - min_y - 0.08) * (i / 39.0)
            hit_g = False
            for sx in (-0.22, 0.0, 0.22):
                lg, _ = ray_z_down(bvh_glass, sx, y, z_p98 + 0.8)
                if lg is not None and lg.z > ground_z + 0.65:
                    hit_g = True
                    break
            if hit_g:
                y_rear_glass_min = y
                break

    # Commercial box trucks, heavy 6w APCs & flatbeds (never misclassify low-slung long coupes/sedans!)
    if any(k in stem for k in ("bratsk", "zeya", "behemoth", "merrimac", "legatus", "kaukaz", "militech_behemoth", "hellhound")):
        return "flatbed_box_truck"
    if body_h > 2.18 and body_len > 5.00:
        return "flatbed_box_truck"

    # Explicit open-bed pickups & nomad trucks
    if any(k in stem for k in ("mackinaw", "panam_vehicle", "pickup", "butte", "little_mule")):
        return "pickup_open_bed"
    if y_rear_glass_min is not None and (y_rear_glass_min - min_y) > 0.85 and body_h > 1.50:
        open_bed_votes = 0
        total_bed_samples = 0
        y0 = min_y + 0.25
        y1 = min(y_rear_glass_min - 0.15, bl.y + 0.35)
        if y1 > y0 + 0.20:
            for i in range(6):
                y = y0 + (y1 - y0) * (i / 5.0)
                lc, _ = ray_z_down(bvh_solid, 0.0, y, z_p98 + 0.5)
                ll, _ = ray_z_down(bvh_solid, -0.68, y, z_p98 + 0.5)
                lr, _ = ray_z_down(bvh_solid, 0.68, y, z_p98 + 0.5)
                if lc is not None and (ll is not None or lr is not None):
                    total_bed_samples += 1
                    rail_z = max(ll.z if ll else -99.0, lr.z if lr else -99.0)
                    if rail_z - lc.z > 0.16:
                        open_bed_votes += 1
        if total_bed_samples >= 2 and open_bed_votes >= 2:
            return "pickup_open_bed"

    # Fastbacks & Supercars: check before generic hatch/glass heuristic so glass-engine supercars stay fastback_supercar!
    if any(k in stem for k in ("caliburn", "aerondight", "turbo", "type66", "outlaw", "shion", "guinevere", "herrera", "rayfield", "quadra", "porsche", "charon", "riptide", "semimaru")):
        return "fastback_supercar"
    if body_h <= 1.34 and not any(k in stem for k in ("maimai", "galena", "hozuki")):
        return "fastback_supercar"

    # Hatchbacks, SUVs, Wagons & Vans: roof stays near z_p98 close to min_y OR explicit hatch/van/SUV stem
    if any(k in stem for k in ("maimai", "galena", "hozuki", "judy_van", "columbus", "supron", "mahir", "tanishi", "ragnar", "emperor", "wagon", "colby_c125", "colby_cx410", "colby_bargh", "quartz_bandit")):
        return "hatch_suv_van"
    rear_high_hit = None
    for y_off in (0.18, 0.32, 0.45):
        loc_r, _ = ray_z_down(bvh_solid, 0.0, min_y + y_off, z_p98 + 0.5)
        if loc_r is not None and loc_r.z >= z_p98 - 0.24:
            rear_high_hit = loc_r.z
            break
    if rear_high_hit is not None or (body_h > 1.56 and y_rear_glass_min is not None and (y_rear_glass_min - min_y) <= 0.58):
        return "hatch_suv_van"

    return "sedan_coupe"


def _percentile(vals, p):
    if not vals:
        return 999.0
    s = sorted(vals)
    idx = min(len(s) - 1, max(0, int(round((len(s) - 1) * p))))
    return s[idx]


def _quat_mul(a, b):
    return Quaternion((
        a.w * b.w - a.x * b.x - a.y * b.y - a.z * b.z,
        a.w * b.x + a.x * b.w + a.y * b.z - a.z * b.y,
        a.w * b.y - a.x * b.z + a.y * b.w + a.z * b.x,
        a.w * b.z + a.x * b.y - a.y * b.x + a.z * b.w,
    ))


def _load_custom_aero_refs():
    """Load custom splitter_2, spoiler_3, spoiler_6, and decal_01..04 GLBs once for exact BVH fitment optimization."""
    _, _, _, _, custom_glb_dir, _, _ = get_paths()
    refs = {}
    for key, fname, band_mode in (
        ("sp2", "cb2079_splitter_2.glb", "rear_flange"),
        ("sl3", "cb2079_spoiler_3.glb", "bottom_band"),
        ("sl6", "cb2079_spoiler_6.glb", "bottom_band"),
    ):
        gp = os.path.join(custom_glb_dir, fname)
        vs, ts = load_glb_geometry(gp) if os.path.isfile(gp) else ([], [])
        if vs and ts:
            bvh = BVHTree.FromPolygons(vs, ts, all_triangles=True)
            if band_mode == "rear_flange":
                y_cut = _percentile([v.y for v in vs], 0.25)
                band = [v for v in vs if v.y <= y_cut + 0.005]
            else:
                z_cut = _percentile([v.z for v in vs], 0.15)
                band = [v for v in vs if v.z <= z_cut + 0.005]
            step = max(1, len(band) // 120)
            band_sub = band[::step]
            min_z = min(v.z for v in vs)
            refs[key] = {"verts": vs, "tris": ts, "bvh": bvh, "band": band_sub, "min_z": min_z}
    decals = []
    for dname in (
        "cb2079_decal_01_stripes.glb",
        "cb2079_decal_02_number79.glb",
        "cb2079_decal_03_cyber_emblem.glb",
        "cb2079_decal_04_drift_slash.glb",
    ):
        gp = os.path.join(custom_glb_dir, dname)
        vs, _ = load_glb_geometry(gp) if os.path.isfile(gp) else ([], [])
        if vs:
            step = max(1, len(vs) // 80)
            decals.append(vs[::step])
    refs["decals"] = decals
    return refs


def _load_rig_bones(donors_dir, rig_depot):
    if not rig_depot:
        return {}
    jrig_dir = os.path.join(donors_dir, "json_rig")
    if not os.path.isdir(jrig_dir):
        return {}
    sha12 = hashlib.sha256(rig_depot.strip().lower().encode("utf-8")).hexdigest()[:12]
    base = os.path.basename(rig_depot) + ".json"
    cand = os.path.join(jrig_dir, f"{sha12}_{base}")
    if not os.path.isfile(cand):
        ms = glob.glob(os.path.join(jrig_dir, f"*_{base}"))
        if not ms:
            return {}
        cand = ms[0]
    try:
        with open(cand, "r", encoding="utf-8-sig") as fh:
            j = json.load(fh)
        rc = j["Data"]["RootChunk"]
        names = [str(n.get("$value", "")) if isinstance(n, dict) else str(n) for n in rc.get("boneNames", [])]
        parents = [int(x) for x in rc.get("boneParentIndexes", [])]
        xforms = rc.get("boneTransforms", [])
        world_p = {}
        for i, bn in enumerate(names):
            t = xforms[i]["Translation"]
            v = Vector((float(t["X"]), float(t["Y"]), float(t["Z"])))
            pi = parents[i]
            world_p[i] = (world_p[pi] + v) if (pi >= 0 and pi in world_p) else v
        base_v = Vector((0.0, 0.0, 0.0))
        for i, bn in enumerate(names):
            if bn == "Base":
                base_v = world_p[i]
                break
        return {bn: world_p[i] - base_v for i, bn in enumerate(names)}
    except Exception:
        return {}


def _build_lid_swing_samples(cdata, glb_dir, donors_dir):
    """Prebuild (hinge_slot, bvh_rest, [bvh_deg5..40]) for hood_a/trunk_a so spoilers never cause HINGE_SWING_CLIP."""
    bone_pos = _load_rig_bones(donors_dir, cdata.get("rigDepot", ""))
    if not bone_pos:
        return []
    groups = {}
    for p in cdata.get("exteriorParts", []):
        sl = str(p.get("slot", ""))
        if sl in ("hood_a", "trunk_a") and sl in bone_pos:
            groups.setdefault(sl, []).append(p)
    out = []
    for sl, parts in groups.items():
        hinge = bone_pos[sl]
        v0, t0 = [], []
        v_off = 0
        for p in parts:
            glb_name = p.get("glb") or (p["glbKey"] + ".glb")
            vs, ts = load_glb_geometry(os.path.join(glb_dir, glb_name))
            if not vs or not ts:
                continue
            mat = mat_from_flat16(p.get("mat") or p["mat4"])
            for v in vs:
                v0.append(mat @ v)
            for t in ts:
                t0.append((t[0] + v_off, t[1] + v_off, t[2] + v_off))
            v_off = len(v0)
        if not t0:
            continue
        if len(t0) > 1200:
            t_use = t0[::max(1, len(t0) // 1200)]
        else:
            t_use = t0
        cy = sum(v.y for v in v0) / len(v0)
        sign = 1.0 if (cy - hinge.y) >= 0.0 else -1.0
        bvh_rest = BVHTree.FromPolygons(v0, t_use, all_triangles=True)
        swings = []
        for deg in range(5, 41, 5):
            rm = Matrix.Rotation(math.radians(sign * deg), 3, "X")
            sv = [hinge + (rm @ (v - hinge)) for v in v0]
            swings.append(BVHTree.FromPolygons(sv, t_use, all_triangles=True))
        out.append((sl, bvh_rest, swings))
    return out


def solve_front_chin(bvh_solid, bvh_wheels, solid_verts, fl, fr, r_front, w_front, ground_z, body_w, sp2_ref=None, extra_front_envs=None):
    if bvh_solid is None or not solid_verts:
        return [0.0, round(fl.y + 0.65, 4), round(max(ground_z + 0.065, fl.z - 0.10), 4)], round(body_w * 0.92, 4)
    max_y = max(v.y for v in solid_verts)
    min_z_all = min(v.z for v in solid_verts)

    # Sample -Y raycasts from ahead of front bumper across lower bumper valance
    z_lo = max(ground_z + 0.055, min_z_all + 0.01)
    z_hi = min(fl.z + 0.18, ground_z + 0.65)
    hits = []
    for ix in range(9):
        x = -0.36 * body_w + 0.72 * body_w * (ix / 8.0)
        for iz in range(10):
            z = z_lo + (z_hi - z_lo) * (iz / 9.0)
            loc, _, _, _ = bvh_solid.ray_cast(Vector((x, max_y + 0.6, z)), Vector((0.0, -1.0, 0.0)), 2.5)
            if loc is not None and loc.y > fl.y + 0.15:
                hits.append(loc)

    if hits:
        zs = sorted(p.z for p in hits)
        z_chin = zs[max(0, int(len(zs) * 0.14))]
        z_chin = max(ground_z + 0.068, min(z_chin, fl.z + 0.22))
        band = [p.y for p in hits if z_chin - 0.04 <= p.z <= z_chin + 0.14]
        y_lead = max(band) if band else max(p.y for p in hits)
        y_split = y_lead - 0.015
    else:
        nose_hits = []
        for iz in range(16):
            z = ground_z + 0.10 + 1.10 * (iz / 15.0)
            for sx in (-0.30, 0.0, 0.30):
                loc, _, _, _ = bvh_solid.ray_cast(Vector((sx, max_y + 0.8, z)), Vector((0.0, -1.0, 0.0)), 3.5)
                if loc is not None and loc.y > fl.y + 0.05:
                    nose_hits.append(loc)
        if nose_hits:
            best_nh = min(nose_hits, key=lambda p: (p.z, -p.y))
            y_split = best_nh.y - 0.015
            z_chin = max(ground_z + 0.068, best_nh.z)
        else:
            y_split = fl.y + 0.58
            z_chin = max(ground_z + 0.068, fl.z - 0.06)

    # Measure front chin width via inward +/-X raycasts near (y_split - 0.06, z_chin + 0.08)
    fw_samples = []
    for dy in (-0.14, -0.06, 0.0):
        for dz in (0.04, 0.12, 0.22):
            lp, _, _, _ = bvh_solid.ray_cast(Vector((2.5, y_split + dy, z_chin + dz)), Vector((-1.0, 0.0, 0.0)), 2.5)
            ln, _, _, _ = bvh_solid.ray_cast(Vector((-2.5, y_split + dy, z_chin + dz)), Vector((1.0, 0.0, 0.0)), 2.5)
            if lp is not None and ln is not None and (lp.x - ln.x) > 0.85:
                fw_samples.append(lp.x - ln.x)
    front_w = sorted(fw_samples)[len(fw_samples) // 2] if fw_samples else body_w * 0.90
    front_w = clamp(front_w, body_w * 0.72, body_w * 1.04)
    f_sc_nom = clamp(front_w / 1.80, 0.72, 1.45)

    # Precompute exact 5x3 steer (+-35 deg) x bump/droop (+-8 cm) front wheel envelope points across stock + thin/thick/sm!
    all_envs = [(r_front, w_front)] + list(extra_front_envs or [])
    wheel_world_pts = []
    pts_local = []
    for r_e, w_e in all_envs:
        half_w = 0.5 * w_e
        for ai in range(0, 360, 30):
            ar = math.radians(ai)
            dy_w, dz_w = r_e * math.cos(ar), r_e * math.sin(ar)
            for dx_w in (-half_w, 0.0, half_w):
                pts_local.append(Vector((dx_w, dy_w, dz_w)))
    for hub in (fl, fr):
        for steer_deg in (-35.0, -20.0, 0.0, 20.0, 35.0):
            rm = Euler((0.0, 0.0, math.radians(steer_deg)), "XYZ").to_matrix()
            for dz_m in (-0.08, 0.0, 0.08):
                sh = Vector((0.0, 0.0, dz_m))
                for lv in pts_local:
                    wp = hub + (rm @ lv) + sh
                    if wp.y >= fl.y:  # front half of tire facing splitter
                        wheel_world_pts.append(wp)

    sp2_band = sp2_ref["band"] if sp2_ref else [
        Vector((x, y, z))
        for x in (-0.82, -0.58, -0.32, 0.0, 0.32, 0.58, 0.82)
        for y in (-0.17, -0.10)
        for z in (-0.015, 0.02)
    ]
    sp2_bvh = sp2_ref["bvh"] if sp2_ref else None
    sp2_min_z = sp2_ref["min_z"] if sp2_ref else -0.024

    def _eval_sp(ys, zc, fsc, need_steer=True):
        chin_pts = (
            Vector((-0.45 * fsc, ys - 0.05 * fsc, zc + 0.02)),
            Vector(( 0.0,        ys - 0.05 * fsc, zc + 0.02)),
            Vector(( 0.45 * fsc, ys - 0.05 * fsc, zc + 0.02)),
        )
        min_chin = min(bvh_solid.find_nearest(pt)[3] * 1000.0 for pt in chin_pts)
        ds = [bvh_solid.find_nearest(Vector((v.x * fsc, v.y * fsc + ys, v.z * fsc + zc)))[3] * 1000.0 for v in sp2_band]
        p10 = _percentile(ds, 0.10)
        if not need_steer:
            return p10, min_chin, 999.0
        inv_fsc = 1.0 / fsc
        min_w = 9999.0
        if sp2_bvh is not None:
            for wp in wheel_world_pts:
                # Fast AABB reject before BVH query
                if wp.y + 0.04 < ys - 0.18 * fsc:
                    continue
                loc, _, _, d = sp2_bvh.find_nearest(Vector((wp.x * inv_fsc, (wp.y - ys) * inv_fsc, (wp.z - zc) * inv_fsc)))
                if loc is not None:
                    mm = d * fsc * 1000.0
                    if mm < min_w:
                        min_w = mm
                        if min_w < 1.0:
                            break
        else:
            sp_x_max = 0.916 * fsc
            sp_y_min = ys - 0.18 * fsc
            sp_y_max = ys + 0.31 * fsc
            sp_z_min = zc - 0.024 * fsc
            sp_z_max = zc + 0.242 * fsc
            for wp in wheel_world_pts:
                dx = max(0.0, abs(wp.x) - sp_x_max)
                dy = max(0.0, sp_y_min - wp.y, wp.y - sp_y_max)
                dz = max(0.0, sp_z_min - wp.z, wp.z - sp_z_max)
                mm = math.sqrt(dx * dx + dy * dy + dz * dz) * 1000.0
                if mm < min_w:
                    min_w = mm
        return p10, min_chin, min_w

    def _z_floor(fsc):
        return ground_z + 0.024 + (-sp2_min_z) * fsc

    z_chin = max(_z_floor(f_sc_nom), z_chin)
    p10_0, mc_0, mw_0 = _eval_sp(y_split, z_chin, f_sc_nom)

    # Joint exact solver whenever any hard gate margin isn't met (p10 <= 11mm, min_chin <= 24mm, steer >= 9mm)
    if p10_0 > 11.0 or mc_0 > 24.0 or mw_0 < 9.0:
        best_ok = None
        best_any = None
        y_nom, z_nom = y_split, z_chin
        z_max_search = max(z_nom + 0.36, min(fl.z + 0.55, ground_z + 1.05))
        scale_cands = [f_sc_nom]
        for s_try in (f_sc_nom * 0.92, f_sc_nom * 0.84, f_sc_nom * 0.76, 0.72):
            s_c = round(clamp(s_try, 0.72, 1.45), 4)
            if all(abs(s_c - x) > 0.02 for x in scale_cands):
                scale_cands.append(s_c)

        for fsc in scale_cands:
            zf = _z_floor(fsc)
            # Coarse 2D grid around lower valance -> bumper face
            z_vals = []
            zc_i = zf
            while zc_i <= z_max_search + 1e-4:
                z_vals.append(zc_i)
                zc_i += 0.04
            y_vals = [y_nom + dy for dy in (-0.30, -0.24, -0.18, -0.12, -0.06, 0.0, 0.06, 0.12, 0.18, 0.24)]
            for zc in z_vals:
                for ys in y_vals:
                    p10, mc, _ = _eval_sp(ys, zc, fsc, need_steer=False)
                    if p10 > 16.0 or mc > 34.0:
                        pen = max(0.0, p10 - 11.0) * 3.0 + max(0.0, mc - 24.0) * 2.0 + abs(zc - z_nom) * 10.0
                        if best_any is None or pen < best_any[0]:
                            best_any = (pen, ys, zc, fsc)
                        continue
                    _, _, mw = _eval_sp(ys, zc, fsc, need_steer=True)
                    is_ok = (p10 <= 11.0 and mc <= 24.0 and mw >= 9.0)
                    score = (
                        abs(ys - y_nom) * 0.9
                        + max(0.0, zc - z_nom) * 1.4
                        + abs(fsc - f_sc_nom) * 2.0
                        + p10 * 0.008
                        + mc * 0.004
                    )
                    if is_ok:
                        if best_ok is None or score < best_ok[0]:
                            best_ok = (score, ys, zc, fsc)
                    else:
                        pen = (
                            max(0.0, p10 - 11.0) * 4.0
                            + max(0.0, mc - 24.0) * 3.0
                            + max(0.0, 9.0 - mw) * 6.0
                            + score * 0.2
                        )
                        if best_any is None or pen < best_any[0]:
                            best_any = (pen, ys, zc, fsc)
            if best_ok is not None:
                break  # Found valid full-width/highest-width solution!

        chosen = best_ok if best_ok is not None else best_any
        if chosen is not None:
            _, y_split, z_chin, f_sc_fin = chosen
        else:
            f_sc_fin = f_sc_nom

        # Micro-refinement (+-0.04m in 0.015m steps) to maximize margin on all 3 metrics
        zf = _z_floor(f_sc_fin)
        best_ref = None
        for dy in (-0.045, -0.030, -0.015, 0.0, 0.015, 0.030, 0.045):
            for dz in (-0.030, -0.015, 0.0, 0.015, 0.030):
                ys = y_split + dy
                zc = max(zf, z_chin + dz)
                p10, mc, mw = _eval_sp(ys, zc, f_sc_fin, need_steer=True)
                ok = (p10 <= 11.0 and mc <= 24.0 and mw >= 9.5)
                pen = (
                    (0.0 if ok else 1000.0)
                    + max(0.0, p10 - 9.0) * 5.0
                    + max(0.0, mc - 20.0) * 3.0
                    + max(0.0, 10.0 - mw) * 8.0
                    + abs(ys - y_nom) * 0.4 + max(0.0, zc - z_nom) * 0.8
                )
                if best_ref is None or pen < best_ref[0]:
                    best_ref = (pen, ys, zc)
        if best_ref is not None:
            _, y_split, z_chin = best_ref
        front_w = f_sc_fin * 1.80

    return [0.0, round(y_split, 4), round(z_chin, 4)], round(front_w, 4)


def solve_rear_spoilers(stem, archetype, bvh_solid, bvh_glass, solid_verts, bl, ground_z, body_w, cdata=None, glb_dir=None, donors_dir=None, aero_refs=None):
    if bvh_solid is None or not solid_verts:
        ly = bl.y - 0.72
        lz = bl.z + 0.54
        return [0.0, round(ly, 4), round(lz, 4)], [0.0, round(ly + 0.12, 4), round(lz, 4)], round(body_w * 0.90, 4)
    min_y = min(v.y for v in solid_verts)
    max_y = max(v.y for v in solid_verts)
    zs_sorted = sorted(v.z for v in solid_verts)
    max_z = zs_sorted[min(len(zs_sorted) - 1, int(len(zs_sorted) * 0.985))]
    w_scale_est = clamp(body_w / 1.80, 0.72, 1.45)

    def probe_solid_row(y, half_span, z_min_ok, z_max_ok, require_no_glass=True):
        """Probe x in {-half_span, -0.5*half_span, 0, +0.5*half_span, +half_span} via -Z raycast."""
        xs = [-half_span, -0.5 * half_span, 0.0, 0.5 * half_span, half_span]
        hits = []
        for x in xs:
            ls, ns, glass_blk = ray_solid_no_glass_z(bvh_solid, bvh_glass, x, y, max_z + 0.6)
            if ls is None:
                return None
            if require_no_glass and glass_blk:
                return None
            if ls.z < z_min_ok or ls.z > z_max_ok:
                return None
            if ns is not None and abs(ns.z) < 0.25:
                return None  # near-vertical wall, not a mountable horizontal/sloped deck
            hits.append(ls.z)
        # Ensure flat/consistent deck height across uprights (no open-bed air drop or fender cliff)
        if max(hits) - min(hits) > 0.18:
            return None
        # Return min(outer uprights, center) - 0.005m embed so feet NEVER float on crowned/tapered decks!
        return min(hits[0], hits[2], hits[4]) - 0.005

    def probe_beater_zone(y_start, y_end, half_span, z_lo, z_hi, step=0.04):
        cands = []
        y = y_start
        while y <= y_end + 1e-5:
            z = probe_solid_row(y, half_span, z_lo, z_hi, require_no_glass=True)
            if z is not None:
                cands.append((y, z))
            y += step
        return cands

    # Upright half-span for spoiler_2..5 is 0.48 * w_scale_est
    up_x = clamp(0.46 * w_scale_est, 0.30, 0.78)
    lip_x = clamp(0.42 * w_scale_est, 0.28, 0.72)

    lip_pos = None
    wing_pos = None

    if archetype == "pickup_open_bed":
        # 1. Rear lip strictly on solid tailgate top rail near min_y..min_y+0.26
        tail_cands = probe_beater_zone(min_y + 0.04, min_y + 0.28, lip_x, ground_z + 0.55, max_z - 0.12, step=0.025)
        if tail_cands:
            # Pick highest solid tailgate rail lip (avoiding lower bumper step)
            best_lip = max(tail_cands, key=lambda c: (round(c[1], 2), -c[0]))
            lip_pos = (best_lip[0], best_lip[1])

        # 2. Rear wing strictly on solid CAB REAR ROOFLINE (ahead of open bed & rear cab glass!)
        cab_cands = probe_beater_zone(bl.y + 0.05, max_y - 1.20, up_x, max_z - 0.28, max_z + 0.05, step=0.04)
        if cab_cands:
            # Rear-most solid cab roofline point
            cab_cands.sort(key=lambda c: c[0])
            best_wing = cab_cands[min(2, len(cab_cands) - 1)]
            wing_pos = (best_wing[0], best_wing[1])
        elif lip_pos is not None:
            # Fallback: slightly ahead on solid tailgate header
            wing_pos = (lip_pos[0] + 0.08, lip_pos[1])

    elif archetype == "flatbed_box_truck":
        # Search rear-most solid roof/header or cab roof (never floating over empty flatbed air)
        high_cands = probe_beater_zone(min_y + 0.06, min_y + 1.20, up_x, ground_z + 0.70, max_z + 0.05, step=0.05)
        if not high_cands:
            # Open flatbed -> mount on rear of cab roof
            high_cands = probe_beater_zone(bl.y, max_y - 0.80, up_x, max_z - 0.35, max_z + 0.05, step=0.05)
        if high_cands:
            high_cands.sort(key=lambda c: c[0])
            lip_pos = (high_cands[0][0], high_cands[0][1])
            wing_c = next((c for c in high_cands if c[0] >= lip_pos[0] + 0.10), None)
            if wing_c is not None:
                wing_pos = (wing_c[0], wing_c[1])
            else:
                wing_pos = (lip_pos[0] + 0.12, lip_pos[1])

    elif archetype == "hatch_suv_van":
        # Check solid rear upper roof header (preferred for boxy vans/SUVs like Judy's Van, Supron, Galena, Hozuki)
        # AND solid rear lower engine/hatch deck (preferred for MaiMai which has rear engine deck below glass!)
        roof_cands = probe_beater_zone(min_y + 0.06, min_y + 0.85, up_x, max_z - 0.28, max_z + 0.05, step=0.03)
        deck_cands = probe_beater_zone(min_y + 0.04, min_y + 0.45, lip_x, ground_z + 0.50, max_z - 0.32, step=0.03)
        use_deck = (stem == "v_standard2_makigai_maimai_01_basic_01") and (len(deck_cands) >= 2)
        cands = deck_cands if use_deck else (roof_cands if len(roof_cands) >= 2 else (deck_cands if deck_cands else roof_cands))
        if cands:
            cands.sort(key=lambda c: c[0])
            lip_pos = (cands[0][0], cands[0][1])
            wing_c = next((c for c in cands if c[0] >= lip_pos[0] + 0.10), None)
            if wing_c is not None:
                wing_pos = (wing_c[0], wing_c[1])
            else:
                wing_pos = (lip_pos[0] + 0.10, lip_pos[1])

    else:
        # sedan_coupe & fastback_supercar: solid rear deck behind rear glass
        deck_cands = probe_beater_zone(min_y + 0.04, bl.y + 0.25, up_x, ground_z + 0.52, max_z - 0.12, step=0.03)
        if not deck_cands:
            # Narrower upright span for very tapered supercar tails
            deck_cands = probe_beater_zone(min_y + 0.04, bl.y + 0.35, up_x * 0.72, ground_z + 0.48, max_z + 0.02, step=0.03)
        if deck_cands:
            deck_cands.sort(key=lambda c: c[0])
            # Pick rear-most solid deck lip that isn't down on the lower rear bumper valance
            max_deck_z = max(c[1] for c in deck_cands[:min(12, len(deck_cands))])
            top_cands = [c for c in deck_cands if c[1] >= max_deck_z - 0.16]
            lip_pos = (top_cands[0][0], top_cands[0][1])
            wing_c = next((c for c in top_cands if c[0] >= lip_pos[0] + 0.10), None)
            if wing_c is not None:
                wing_pos = (wing_c[0], wing_c[1])
            else:
                wing_pos = (lip_pos[0] + 0.11, lip_pos[1])

    # Safety fallback (guaranteed solid nearest-surface snap if any extreme chassis missed)
    if lip_pos is None:
        ly = min_y + 0.14
        lz = bl.z + 0.54
        ls, _ = ray_z_down(bvh_solid, 0.0, ly, max_z + 0.6)
        if ls is not None:
            lz = ls.z - 0.005
        lip_pos = (ly, lz)
    if wing_pos is None:
        wy = lip_pos[0] + 0.12
        wz = lip_pos[1]
        ls, _ = ray_z_down(bvh_solid, 0.0, wy, max_z + 0.6)
        if ls is not None:
            wz = ls.z - 0.005
        wing_pos = (wy, wz)

    # Guarantee invariant LipSpoilerPos.Y < WingSpoilerPos.Y (at least +0.06m)
    if wing_pos[0] <= lip_pos[0] + 0.05:
        wy = lip_pos[0] + 0.10
        ls, _, gblk = ray_solid_no_glass_z(bvh_solid, bvh_glass, 0.0, wy, max_z + 0.6)
        wz = (ls.z - 0.005) if (ls is not None and not gblk) else lip_pos[1]
        wing_pos = (wy, wz)

    # Measure true solid rear deck width at wing_pos & lip_pos first so stanchion foot X (+-0.48*r_sc) is exact!
    rw_samples = []
    for y_p, z_p in ((lip_pos[0], lip_pos[1]), (wing_pos[0], wing_pos[1])):
        for dz in (-0.06, -0.02, 0.02):
            lp, _, _, _ = bvh_solid.ray_cast(Vector((2.5, y_p, z_p + dz)), Vector((-1.0, 0.0, 0.0)), 2.5)
            ln, _, _, _ = bvh_solid.ray_cast(Vector((-2.5, y_p, z_p + dz)), Vector((1.0, 0.0, 0.0)), 2.5)
            if lp is not None and ln is not None and (lp.x - ln.x) > 0.80:
                rw_samples.append(lp.x - ln.x)
    rear_w = sorted(rw_samples)[len(rw_samples) // 2] if rw_samples else body_w * 0.90
    rear_w = clamp(rear_w, body_w * 0.68, body_w * 1.04)
    r_sc_fin = clamp(rear_w / 1.80, 0.72, 1.45)

    # Exact bottom-band seating & non-glass / lid-hinge-swing verification using real spoiler_6 & spoiler_3 geometry!
    sl6_ref = (aero_refs or {}).get("sl6")
    sl3_ref = (aero_refs or {}).get("sl3")
    sl6_band = sl6_ref["band"] if sl6_ref else [Vector((x, 0.0, 0.0)) for x in (-0.70, -0.45, -0.20, 0.0, 0.20, 0.45, 0.70)]
    sl3_band = sl3_ref["band"] if sl3_ref else [Vector((sx, sy, 0.0)) for sx in (-0.48, 0.48) for sy in (-0.08, 0.0, 0.08)]
    lid_swings = _build_lid_swing_samples(cdata, glb_dir, donors_dir) if (cdata and glb_dir and donors_dir) else []

    def _eval_band(band_pts, cy, cz):
        sd = [bvh_solid.find_nearest(Vector((v.x * r_sc_fin, v.y * r_sc_fin + cy, v.z * r_sc_fin + cz)))[3] * 1000.0 for v in band_pts]
        p10_s = _percentile(sd, 0.10)
        p10_g = 999.0
        if bvh_glass is not None:
            gd = [bvh_glass.find_nearest(Vector((v.x * r_sc_fin, v.y * r_sc_fin + cy, v.z * r_sc_fin + cz)))[3] * 1000.0 for v in band_pts]
            p10_g = _percentile(gd, 0.10)
        glass_bad = (p10_g < 8.0 and p10_s > (p10_g + 12.0))
        return p10_s, p10_g, glass_bad

    def _has_hinge_clip(ref_mesh, cy, cz):
        if not lid_swings or ref_mesh is None:
            return False
        tv = [Vector((v.x * r_sc_fin, v.y * r_sc_fin + cy, v.z * r_sc_fin + cz)) for v in ref_mesh["verts"]]
        pbvh = BVHTree.FromPolygons(tv, ref_mesh["tris"], all_triangles=True)
        for _, bvh_rest, swings in lid_swings:
            if bvh_rest.overlap(pbvh):
                continue  # mounted directly on lid -> moves with lid
            for sbvh in swings:
                if sbvh.overlap(pbvh):
                    return True
        return False

    def _seat_lip(ly, lz):
        # Always keep lipPos itself <= 22 mm from solid (never buried 100mm inside hollow trunk!) AND p10_s <= 11 mm!
        def score_lip(cy, cz):
            ln = bvh_solid.find_nearest(Vector((0.0, cy, cz)))[3] * 1000.0
            p10_s, _, gbad = _eval_band(sl6_band, cy, cz)
            ok = (ln <= 24.0 and p10_s <= 11.0 and not gbad)
            if ok and _has_hinge_clip(sl6_ref, cy, cz):
                ok = False
            pen = (0.0 if ok else 1000.0) + max(0.0, ln - 20.0) * 4.0 + max(0.0, p10_s - 9.0) * 5.0 + (500.0 if gbad else 0.0) + abs(cy - ly) * 2.0
            return ok, pen, ln, p10_s

        # Snap initial Z to centerline solid surface (prevents outer-fender burial!)
        ls0, _, g0 = ray_solid_no_glass_z(bvh_solid, bvh_glass, 0.0, ly, max_z + 0.6)
        if ls0 is not None and not g0:
            lz = ls0.z - 0.005
        else:
            loc_l, _, _, _ = bvh_solid.find_nearest(Vector((0.0, ly, lz)))
            if loc_l is not None:
                ly, lz = loc_l.y, loc_l.z - 0.005

        ok0, _, _, _ = score_lip(ly, lz)
        if ok0:
            return ly, lz

        # Fine local search around (ly, lz) keeping center anchored to solid deck
        best = None
        for dy in (0.0, 0.04, -0.04, 0.08, -0.08, 0.14, 0.22, 0.30):
            cy = ly + dy
            ls_c, _, g_c = ray_solid_no_glass_z(bvh_solid, bvh_glass, 0.0, cy, max_z + 0.6)
            base_zs = [ls_c.z] if (ls_c is not None and not g_c) else [lz]
            for bz in base_zs:
                for dz in (-0.004, -0.010, -0.016, 0.002, -0.022):
                    cz = bz + dz
                    ok, pen, _, _ = score_lip(cy, cz)
                    if best is None or pen < best[0]:
                        best = (pen, cy, cz, ok)
        if best is not None and best[3]:
            return best[1], best[2]

        # Broader deck scan if local failed (e.g. open flatbed / nomad trunk)
        y_cur = min_y + 0.05
        y_hi = max(max_y - 0.80, bl.y + 0.40)
        while y_cur <= y_hi:
            ls_c, _, g_c = ray_solid_no_glass_z(bvh_solid, bvh_glass, 0.0, y_cur, max_z + 0.6)
            if ls_c is not None and not g_c and ls_c.z >= ground_z + 0.42:
                for dz in (-0.005, -0.012):
                    ok, pen, _, _ = score_lip(y_cur, ls_c.z + dz)
                    if best is None or pen < best[0]:
                        best = (pen, y_cur, ls_c.z + dz, ok)
            y_cur += 0.05
        return (best[1], best[2]) if best is not None else (ly, lz)

    def _seat_wing_feet(wy, wz, min_wy):
        fx = 0.48 * r_sc_fin

        def score_wing(cy, cz, check_hinge=True):
            wn_l = bvh_solid.find_nearest(Vector((-fx, cy, cz)))[3] * 1000.0
            wn_r = bvh_solid.find_nearest(Vector(( fx, cy, cz)))[3] * 1000.0
            wn_c = bvh_solid.find_nearest(Vector((0.0, cy, cz)))[3] * 1000.0
            wn = min(wn_l, wn_r, wn_c)
            p10_s, _, gbad = _eval_band(sl3_band, cy, cz)
            ok = (wn <= 28.0 and p10_s <= 11.0 and not gbad)
            hclip = False
            if ok and check_hinge and _has_hinge_clip(sl3_ref, cy, cz):
                ok = False
                hclip = True
            pen = (
                (0.0 if ok else 1000.0)
                + max(0.0, wn - 24.0) * 3.0
                + max(0.0, p10_s - 9.0) * 5.0
                + (500.0 if gbad else 0.0)
                + (400.0 if hclip else 0.0)
                + abs(cy - wy) * 1.2
            )
            return ok, pen

        def ray_feet_z(cy):
            zs = []
            for sx in (-fx, fx):
                ls_f, _, gblk_f = ray_solid_no_glass_z(bvh_solid, bvh_glass, sx, cy, max_z + 0.6)
                if ls_f is not None and not gblk_f:
                    zs.append(ls_f.z)
            if len(zs) == 2 and abs(zs[0] - zs[1]) <= 0.14:
                return min(zs) - 0.008
            ls_c, _, gblk_c = ray_solid_no_glass_z(bvh_solid, bvh_glass, 0.0, cy, max_z + 0.6)
            if ls_c is not None and not gblk_c:
                return ls_c.z - 0.008
            return None

        cand_z = ray_feet_z(wy)
        if cand_z is not None and abs(cand_z - wz) < 0.35:
            wz = cand_z
        ok0, _ = score_wing(wy, wz, check_hinge=True)
        if ok0:
            return wy, wz

        # Scan candidate Y >= min_wy (preserving LipSpoilerPos.Y <= WingSpoilerPos.Y)
        best = None
        y_scan_hi = max(max_y - 0.45, min_wy + 0.50)
        y_cur = min_wy
        while y_cur <= y_scan_hi:
            rz = ray_feet_z(y_cur)
            if rz is not None and rz >= ground_z + 0.42:
                for dz in (0.0, -0.010, -0.020, 0.008):
                    cz = rz + dz
                    ok, pen = score_wing(y_cur, cz, check_hinge=True)
                    if best is None or pen < best[0]:
                        best = (pen, y_cur, cz, ok)
            y_cur += 0.04
        if best is not None and best[3]:
            return best[1], best[2]
        # Fallback: direct nearest snap under feet
        ll, _, _, _ = bvh_solid.find_nearest(Vector((-fx, wy, wz)))
        lr, _, _, _ = bvh_solid.find_nearest(Vector(( fx, wy, wz)))
        if ll is not None and lr is not None:
            cy_f = max(min_wy, 0.5 * (ll.y + lr.y))
            cz_f = min(ll.z, lr.z) - 0.008
            ok_f, pen_f = score_wing(cy_f, cz_f, check_hinge=True)
            if best is None or pen_f < best[0]:
                best = (pen_f, cy_f, cz_f, ok_f)
        return (best[1], best[2]) if best is not None else (wy, wz)

    lip_pos = _seat_lip(lip_pos[0], lip_pos[1])
    wing_pos = _seat_wing_feet(max(wing_pos[0], lip_pos[0] + 0.06), wing_pos[1], lip_pos[0] + 0.02)
    if lip_pos[0] > wing_pos[0]:
        lip_pos = _seat_lip(wing_pos[0], lip_pos[1])

    return [0.0, round(lip_pos[0], 4), round(lip_pos[1], 4)], [0.0, round(wing_pos[0], 4), round(wing_pos[1], 4)], round(rear_w, 4)


def solve_ecu_laptop(bvh_nolids, bvh_solid, key_slots, fl, bl, ground_z):
    # Rear-engine if hood_a.y < 0 (e.g. MaiMai, Caliburn, Porsche, Quadra mid/rear)
    is_rear = ("hood_a" in key_slots and key_slots["hood_a"][1] < 0.0)
    bvh_target = bvh_nolids if bvh_nolids is not None else bvh_solid

    if is_rear:
        yaw = 180.0
        y_center = bl.y - 0.16
        cand_xs = (0.18, 0.0, -0.18, 0.26)
        cand_ys = (y_center, y_center + 0.12, y_center - 0.10)
    else:
        yaw = -15.0
        y_center = fl.y + 0.16
        cand_xs = (-0.28, -0.16, 0.0, 0.22, -0.36)
        cand_ys = (y_center, y_center + 0.14, y_center - 0.12)

    best = None
    z_lo = ground_z + 0.35
    z_hi = (bl.z if is_rear else fl.z) + 0.85
    if bvh_target is not None:
        for cx in cand_xs:
            for cy in cand_ys:
                loc, norm = ray_z_down(bvh_target, cx, cy, z_hi + 0.5, 4.0)
                if loc is not None and z_lo <= loc.z <= z_hi and (norm is None or abs(norm.z) >= 0.40):
                    # Check 4 footprint corners of laptop (0.28 x 0.20 m) stay supported within 5cm
                    ok = True
                    z_min_c = loc.z
                    for dx in (-0.11, 0.11):
                        for dy in (-0.08, 0.08):
                            lc, _ = ray_z_down(bvh_target, cx + dx, cy + dy, z_hi + 0.5, 4.0)
                            if lc is None or abs(lc.z - loc.z) > 0.08:
                                ok = False
                                break
                            z_min_c = min(z_min_c, lc.z)
                        if not ok:
                            break
                    if ok:
                        best = [round(cx, 4), round(cy, 4), round(z_min_c + 0.002, 4)]
                        break
            if best is not None:
                break

    if best is None:
        if is_rear:
            best = [0.22, round(bl.y - 0.20, 4), round(bl.z + 0.45, 4)]
        else:
            best = [-0.30, round(fl.y + 0.22, 4), round(fl.z + 0.52, 4)]
    return best, yaw


def solve_beater_decal_frames(stem, bvh_solid, bvh_glass, solid_verts, fl, bl, decal_meshes=None):
    """Solve BVH 3D panel-tangent frames minimizing worst-case decal p90 error across all 4 decals x (1.0, 1.18)."""
    min_y = min(v.y for v in solid_verts)
    max_y = max(v.y for v in solid_verts)
    max_z = max(v.z for v in solid_verts)
    mid_y = 0.5 * (fl.y + bl.y)
    is_maimai = (stem == "v_standard2_makigai_maimai_01_basic_01")

    if not decal_meshes:
        decal_meshes = [[Vector((iu * 0.16, iv * 0.16, 0.002)) for iu in (-1.0, -0.5, 0.0, 0.5, 1.0) for iv in (-1.0, -0.5, 0.0, 0.5, 1.0)]]

    def _eval_decal_worst_p90(pos, q_align):
        worst = 0.0
        for dverts in decal_meshes:
            for sc_val in (1.0, 1.18):
                dists = []
                for v in dverts:
                    sv = Vector((v.x * sc_val, v.y * sc_val, v.z))
                    wp = pos + (q_align @ sv)
                    dists.append(bvh_solid.find_nearest(wp)[3] * 1000.0)
                p90 = _percentile(dists, 0.90)
                if p90 > worst:
                    worst = p90
        return worst

    def best_z_frame(y_cands, pitch_lo, pitch_hi, z_min_ok=-99.0):
        best = None
        for y0 in y_cands:
            lc, _, gblk = ray_solid_no_glass_z(bvh_solid, bvh_glass, 0.0, y0, max_z + 0.5)
            if lc is None or gblk or lc.z < z_min_ok:
                continue
            for pdeg in range(int(pitch_lo), int(pitch_hi) + 1, 2):
                pr = math.radians(float(pdeg))
                cp, sp = math.cos(pr), math.sin(pr)
                pos = Vector((lc.x, lc.y - 0.0035 * sp, lc.z + 0.0035 * cp))
                q_align = Quaternion((math.cos(pr * 0.5), math.sin(pr * 0.5), 0.0, 0.0))
                wp90 = _eval_decal_worst_p90(pos, q_align)
                if best is None or wp90 < best[0]:
                    n_vec = Vector((0.0, -sp, cp)).normalized()
                    best = (wp90, lc, n_vec, float(pdeg))
        return best

    # Zone 0: Hood / front frunk (search strictly ahead of windshield!)
    if is_maimai:
        y_hood_cands = [fl.y + dy for dy in (0.14, 0.20, 0.26, 0.32, 0.38, 0.44)]
    else:
        y_hood_cands = [fl.y + dy for dy in (-0.16, -0.08, 0.0, 0.08, 0.16, 0.24, 0.32)]
    b0 = best_z_frame(y_hood_cands, -36, 10)
    z0_frame = (b0[1], b0[2], b0[3]) if b0 else (Vector((0.0, fl.y + 0.10, max_z - 0.45)), Vector((0.0, 0.17, 0.985)), -10.0)

    # Zone 1: Roof (flattest solid roof patch)
    y_roof_cands = [mid_y + dy for dy in (-0.36, -0.28, -0.20, -0.12, -0.04, 0.04, 0.12)]
    b1 = best_z_frame(y_roof_cands, -16, 16, z_min_ok=max_z - 0.20)
    z1_frame = (b1[1], b1[2], b1[3]) if b1 else (Vector((0.0, mid_y - 0.10, max_z - 0.02)), Vector((0.0, 0.0, 1.0)), 0.0)

    # Zone 2 (Left Door) & Zone 3 (Right Door): independent per-side surface hit + exact decal p90 optimization!
    y_door_cands = [mid_y + dy for dy in (-0.20, -0.12, -0.04, 0.04, 0.12, 0.20, 0.28, 0.36)] if not is_maimai else [mid_y + dy for dy in (-0.12, -0.06, 0.0, 0.06, 0.12)]
    z_door_cands = [fl.z + dz for dz in (0.16, 0.22, 0.28, 0.34, 0.40, 0.46, 0.52)] if not is_maimai else [fl.z + dz for dz in (0.24, 0.30, 0.36, 0.42, 0.48, 0.54)]

    qz_l = Quaternion((0.70710678, 0.0, 0.0, -0.70710678))
    qz_r = Quaternion((0.70710678, 0.0, 0.0,  0.70710678))
    qx_d = Quaternion((0.70710678, 0.70710678, 0.0, 0.0))

    def solve_side_door(side_sign):
        best = None
        origin_x = -2.5 if side_sign < 0 else 2.5
        dir_x = 1.0 if side_sign < 0 else -1.0
        qz = qz_l if side_sign < 0 else qz_r
        for dy0 in y_door_cands:
            for dz0 in z_door_cands:
                loc_s, _, _, ds_s = bvh_solid.ray_cast(Vector((origin_x, dy0, dz0)), Vector((dir_x, 0.0, 0.0)), 2.5)
                if loc_s is None or abs(loc_s.x) < 0.45:
                    continue
                if bvh_glass is not None:
                    loc_g, _, _, ds_g = bvh_glass.ray_cast(Vector((origin_x, dy0, dz0)), Vector((dir_x, 0.0, 0.0)), 2.5)
                    if loc_g is not None and ds_g < ds_s - 0.01:
                        continue
                ax_s = loc_s.x
                for rdeg in range(-22, 27, 2):
                    tr = math.radians(float(rdeg))
                    ct, st = math.cos(tr), math.sin(tr)
                    if side_sign < 0:
                        pos = Vector((ax_s - 0.0035 * ct, dy0, dz0 + 0.0035 * st))
                    else:
                        pos = Vector((ax_s + 0.0035 * ct, dy0, dz0 + 0.0035 * st))
                    qt = Quaternion((math.cos(-tr * 0.5), math.sin(-tr * 0.5), 0.0, 0.0))
                    q_align = _quat_mul(_quat_mul(qz, qx_d), qt)
                    wp90 = _eval_decal_worst_p90(pos, q_align)
                    if best is None or wp90 < best[0]:
                        best = (wp90, ax_s, dy0, dz0, float(rdeg))
        return best

    b_left = solve_side_door(-1.0)
    b_right = solve_side_door(1.0)
    if b_left is not None:
        _, lx, ly_d, lz_d, l_tumble = b_left
    else:
        lx, ly_d, lz_d, l_tumble = -0.85, mid_y, fl.z + 0.40, 0.0
    if b_right is not None:
        _, rx, ry_d, rz_d, r_tumble = b_right
    else:
        rx, ry_d, rz_d, r_tumble = -lx, ly_d, lz_d, l_tumble

    u_lim_hood = 4 if is_maimai else 5
    v_lim_hood = 3 if is_maimai else 4
    u_lim_roof = 4 if is_maimai else 5
    v_lim_roof = 3 if is_maimai else 4
    u_lim_door = 4 if is_maimai else 6
    v_lim_door = 2 if is_maimai else 3

    return {
        "0": {
            "center": [round(z0_frame[0].x, 4), round(z0_frame[0].y, 4), round(z0_frame[0].z, 4)],
            "normal": [round(z0_frame[1].x, 4), round(z0_frame[1].y, 4), round(z0_frame[1].z, 4)],
            "pitchDeg": round(z0_frame[2], 2),
            "rollDeg": 0.0,
            "uLim": u_lim_hood,
            "vLim": v_lim_hood,
        },
        "1": {
            "center": [round(z1_frame[0].x, 4), round(z1_frame[0].y, 4), round(z1_frame[0].z, 4)],
            "normal": [round(z1_frame[1].x, 4), round(z1_frame[1].y, 4), round(z1_frame[1].z, 4)],
            "pitchDeg": round(z1_frame[2], 2),
            "rollDeg": 0.0,
            "uLim": u_lim_roof,
            "vLim": v_lim_roof,
        },
        "2": {
            "center": [round(lx, 4), round(ly_d, 4), round(lz_d, 4)],
            "normal": [round(-math.cos(math.radians(l_tumble)), 4), 0.0, round(math.sin(math.radians(l_tumble)), 4)],
            "pitchDeg": 0.0,
            "rollDeg": round(l_tumble, 2),
            "uLim": u_lim_door,
            "vLim": v_lim_door,
        },
        "3": {
            "center": [round(rx, 4), round(ry_d, 4), round(rz_d, 4)],
            "normal": [round(math.cos(math.radians(r_tumble)), 4), 0.0, round(math.sin(math.radians(r_tumble)), 4)],
            "pitchDeg": 0.0,
            "rollDeg": round(r_tumble, 2),
            "uLim": u_lim_door,
            "vLim": v_lim_door,
        },
    }


def write_chassis_metrics_reds(fitment_map, out_path):
    """Generate r6/scripts/Edgerunners2079/Edgerunners2079ChassisMetrics.reds split into <=25-entry chunks (16-bit jump safe)."""
    # Collect unique (ResRef -> stem) mappings across all 98 chassis targets
    entries = []
    for stem, cfg in fitment_map.items():
        for tgt in cfg["targets"]:
            entries.append((tgt, stem, cfg))

    lines = [
        "// Auto-generated by assets/car_mods/blender_scripts/solve_allcars_fitment.py",
        "// BVH-solved Patch 2.51 chassis fitment metrics across all 98 vehicles + 4 beater decal frames",
        "module Edgerunners2079",
        "",
        "public struct Cb2079ChassisMetric {",
        "    public let valid: Bool;",
        "    public let wheelbaseM: Float;",
        "    public let rFront: Float;",
        "    public let rRear: Float;",
        "    public let rimScaleFront: Float;",
        "    public let rimScaleRear: Float;",
        "    public let groundZ: Float;",
        "    public let frontScaleY: Float;",
        "    public let rearScaleY: Float;",
        "    public let rearScaleZ: Float;",
        "    public let lipY: Float;",
        "    public let lipZ: Float;",
        "    public let wingY: Float;",
        "    public let wingZ: Float;",
        "    public let tailAnchorX: Float;",
        "    public let tailAnchorY: Float;",
        "    public let tailAnchorZ: Float;",
        "    public let hasHeroCord: Bool;",
        "}",
        "",
        "public struct Cb2079DecalPanelFrame {",
        "    public let ax: Float;",
        "    public let ay: Float;",
        "    public let az: Float;",
        "    public let pitchDeg: Float;",
        "    public let rollDeg: Float;",
        "    public let uLim: Int32;",
        "    public let vLim: Int32;",
        "}",
        "",
        "public abstract class Edgerunners2079ChassisMetrics {",
        "    public static func MakeMetric(wb: Float, rf: Float, rr: Float, rsf: Float, rsr: Float, gz: Float, fsy: Float, rsy: Float, rsz: Float, ly: Float, lz: Float, wy: Float, wz: Float, tx: Float, ty: Float, tz: Float, heroCord: Bool) -> Cb2079ChassisMetric {",
        "        let m: Cb2079ChassisMetric;",
        "        m.valid = true;",
        "        m.wheelbaseM = wb;",
        "        m.rFront = rf;",
        "        m.rRear = rr;",
        "        m.rimScaleFront = rsf;",
        "        m.rimScaleRear = rsr;",
        "        m.groundZ = gz;",
        "        m.frontScaleY = fsy;",
        "        m.rearScaleY = rsy;",
        "        m.rearScaleZ = rsz;",
        "        m.lipY = ly;",
        "        m.lipZ = lz;",
        "        m.wingY = wy;",
        "        m.wingZ = wz;",
        "        m.tailAnchorX = tx;",
        "        m.tailAnchorY = ty;",
        "        m.tailAnchorZ = tz;",
        "        m.hasHeroCord = heroCord;",
        "        return m;",
        "    }",
        "",
        "    public static func DefaultMetric() -> Cb2079ChassisMetric {",
        "        let m: Cb2079ChassisMetric;",
        "        m.valid = false;",
        "        m.wheelbaseM = 2.65;",
        "        m.rFront = 0.355;",
        "        m.rRear = 0.355;",
        "        m.rimScaleFront = m.rFront * 0.8378 / 0.2995;",
        "        m.rimScaleRear = m.rRear * 0.8378 / 0.2995;",
        "        m.groundZ = -0.58;",
        "        m.frontScaleY = 1.0;",
        "        m.rearScaleY = 1.0;",
        "        m.rearScaleZ = 1.0;",
        "        m.lipY = -2.10;",
        "        m.lipZ = 0.30;",
        "        m.wingY = -1.96;",
        "        m.wingZ = 0.30;",
        "        m.tailAnchorX = 0.88;",
        "        m.tailAnchorY = -2.15;",
        "        m.tailAnchorZ = 0.44;",
        "        m.hasHeroCord = false;",
        "        return m;",
        "    }",
        "",
    ]

    hero_stems = {
        "panam_vehicle", "judy_van",
        "v_standard2_archer_hella__basic_01",
        "v_standard2_makigai_maimai_01_basic_01",
        "v_standard2_thorton_galena_01__basic_01",
        "v_standard2_mizutani_hozuki__basic_01",
        "v_sport2_quadra_type66_nomad__basic_01",
        "v_sport2_quadra_type66__basic_01",
    }

    chunk_size = 24
    chunk_fns = []
    for c_idx in range(0, len(entries), chunk_size):
        fn_name = f"LookupChunk{c_idx // chunk_size}"
        chunk_fns.append(fn_name)
        lines.append(f"    private static func {fn_name}(tpl: ResRef) -> Cb2079ChassisMetric {{")
        for (tgt, stem, cfg) in entries[c_idx : c_idx + chunk_size]:
            esc_tgt = tgt.replace("\\", "\\\\")
            fs = cfg["frontAeroScale"]
            rs = cfg["rearAeroScale"]
            lp = cfg["lipSpoilerPos"]
            wp = cfg["wingSpoilerPos"]
            ta = cfg["tailAnchorPos"]
            hc = "true" if stem in hero_stems else "false"
            rsf = float(cfg.get("rimScaleFront", cfg["rFront"] * 0.8378 / R_LIP_REF))
            rsr = float(cfg.get("rimScaleRear", cfg["rRear"] * 0.8378 / R_LIP_REF))
            lines.append(
                f'        if Equals(tpl, r"{esc_tgt}") {{ return Edgerunners2079ChassisMetrics.MakeMetric('
                f'{cfg["wheelbaseM"]:.3f}, {cfg["rFront"]:.4f}, {cfg["rRear"]:.4f}, {rsf:.4f}, {rsr:.4f}, {cfg["groundZ"]:.4f}, '
                f'{fs[1]:.4f}, {rs[1]:.4f}, {rs[2]:.4f}, '
                f'{lp[1]:.4f}, {lp[2]:.4f}, {wp[1]:.4f}, {wp[2]:.4f}, '
                f'{ta[0]:.4f}, {ta[1]:.4f}, {ta[2]:.4f}, {hc}); }}'
            )
        lines.append("        let empty: Cb2079ChassisMetric;")
        lines.append("        return empty;")
        lines.append("    }")
        lines.append("")

    lines.append("    public static func GetForVehicle(veh: ref<VehicleObject>) -> Cb2079ChassisMetric {")
    lines.append("        if !IsDefined(veh) { return Edgerunners2079ChassisMetrics.DefaultMetric(); }")
    lines.append("        let rec: wref<Vehicle_Record> = TweakDBInterface.GetVehicleRecord(veh.GetRecordID());")
    lines.append("        if !IsDefined(rec) { return Edgerunners2079ChassisMetrics.DefaultMetric(); }")
    lines.append("        let tpl: ResRef = rec.EntityTemplatePath();")
    for fn in chunk_fns:
        lines.append(f"        let m_{fn}: Cb2079ChassisMetric = Edgerunners2079ChassisMetrics.{fn}(tpl);")
        lines.append(f"        if m_{fn}.valid {{ return m_{fn}; }}")
    lines.append("        // Fallback: read live TweakDB WheelDimensionsSetup radii for any third-party modded car")
    lines.append("        let defM: Cb2079ChassisMetric = Edgerunners2079ChassisMetrics.DefaultMetric();")
    lines.append("        let wds: wref<VehicleWheelDimensionsSetup_Record> = rec.VehWheelDimensionsSetup();")
    lines.append("        if IsDefined(wds) {")
    lines.append("            let fp: wref<VehicleWheelDimensionsPreset_Record> = wds.FrontPreset();")
    lines.append("            let bp: wref<VehicleWheelDimensionsPreset_Record> = wds.BackPreset();")
    lines.append("            if IsDefined(fp) && fp.TireRadius() > 0.15 { defM.rFront = fp.TireRadius(); defM.rimScaleFront = defM.rFront * 0.8378 / 0.2995; }")
    lines.append("            if IsDefined(bp) && bp.TireRadius() > 0.15 { defM.rRear = bp.TireRadius(); defM.rimScaleRear = defM.rRear * 0.8378 / 0.2995; }")
    lines.append("        }")
    lines.append("        return defM;")
    lines.append("    }")
    lines.append("")

    # Emit BVH-solved 3D decal panel frames for beater slots 1..4 zones 0..3
    lines.append("    public static func GetBeaterDecalFrame(slot: Int32, zone: Int32) -> Cb2079DecalPanelFrame {")
    lines.append("        let f: Cb2079DecalPanelFrame;")
    lines.append("        let z: Int32 = Clamp(zone, 0, 3);")
    slot_stems = [
        (1, "v_standard2_makigai_maimai_01_basic_01"),
        (2, "v_standard2_thorton_galena_01__basic_01"),
        (3, "v_standard2_archer_hella__basic_01"),
        (4, "v_standard2_mizutani_hozuki__basic_01"),
    ]
    for idx_s, (slot_i, bstem) in enumerate(slot_stems):
        branch = "if" if idx_s == 0 else "else if"
        lines.append(f"        {branch} slot == {slot_i} {{")
        dframes = fitment_map.get(bstem, {}).get("decalFrames", {})
        for zi in range(4):
            df = dframes.get(str(zi), {"center": [0, 0, 0.5], "pitchDeg": 0.0, "rollDeg": 0.0, "uLim": 4, "vLim": 3})
            zb = "if" if zi == 0 else ("else if" if zi < 3 else "else")
            cond = f" z == {zi}" if zi < 3 else ""
            c = df["center"]
            lines.append(
                f"            {zb}{cond} {{ f.ax = {c[0]:.4f}; f.ay = {c[1]:.4f}; f.az = {c[2]:.4f}; "
                f"f.pitchDeg = {df['pitchDeg']:.2f}; f.rollDeg = {df['rollDeg']:.2f}; "
                f"f.uLim = {int(df['uLim'])}; f.vLim = {int(df['vLim'])}; }}"
            )
        lines.append("        }")
    lines.append("        return f;")
    lines.append("    }")
    lines.append("}")
    lines.append("")

    with open(out_path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(lines))
    print(f"[WRITE] {out_path} ({len(entries)} ResRef targets across {len(fitment_map)} chassis)")


def write_stock_wheel_catalog_reds(catalog, out_path):
    rims = sorted(x for x in set(catalog.get("rims", [])) if "tire_flat" not in x.lower())
    tires = sorted(x for x in set(catalog.get("tires", [])) if "tire_flat" not in x.lower())
    front_rims = sorted(x for x in set(catalog.get("frontRims", [])) if "tire_flat" not in x.lower())
    rear_rims = sorted(x for x in set(catalog.get("rearRims", [])) if "tire_flat" not in x.lower())
    shared_rims = sorted(x for x in set(catalog.get("sharedRims", [])) if "tire_flat" not in x.lower())
    front_tires = sorted(x for x in set(catalog.get("frontTires", [])) if "tire_flat" not in x.lower())
    rear_tires = sorted(x for x in set(catalog.get("rearTires", [])) if "tire_flat" not in x.lower())
    shared_tires = sorted(x for x in set(catalog.get("sharedTires", [])) if "tire_flat" not in x.lower())

    # Fallback token split if manifest predates front/rear keys
    if not front_rims and not rear_rims and rims:
        for nm in rims:
            nl = nm.lower()
            if re.search(r"(_fl|_fr|_front|_f_a)(_|$)", nl):
                front_rims.append(nm)
            elif re.search(r"(_bl|_br|_back|_rear|_b_b)(_|$)", nl):
                rear_rims.append(nm)
            else:
                shared_rims.append(nm)
    if not front_tires and not rear_tires and tires:
        for nm in tires:
            nl = nm.lower()
            if re.search(r"(_fl|_fr|_front|_f_a)(_|$)", nl):
                front_tires.append(nm)
            elif re.search(r"(_bl|_br|_back|_rear|_b_b)(_|$)", nl):
                rear_tires.append(nm)
            else:
                shared_tires.append(nm)

    # Hard WS1 assertion: zero tire_flat* anywhere in active stock wheel catalog
    all_emitted = rims + tires + front_rims + rear_rims + shared_rims + front_tires + rear_tires + shared_tires
    flat_leaks = [x for x in all_emitted if "tire_flat" in x.lower()]
    if flat_leaks:
        raise RuntimeError(f"FLAT_TIRE_CATALOG_LEAK: {len(flat_leaks)} tire_flat* entries leaked into StockWheelCatalog: {flat_leaks[:5]}")

    def _emit_list_func(fn_name, items):
        block = [
            f"    public static func {fn_name}() -> array<CName> {{",
            "        let out: array<CName>;",
        ]
        for it in items:
            block.append(f'        ArrayPush(out, n"{it}");')
        block.extend([
            "        return out;",
            "    }",
            "",
        ])
        return block

    lines = [
        "// Auto-generated by assets/car_mods/blender_scripts/solve_allcars_fitment.py",
        "// 100% Complete vanilla Patch 2.51 4-6 wheel front/rear rim & tire/shadow CName catalog (excluding spare tires & tire_flat*)",
        "module Edgerunners2079",
        "",
        "public abstract class Edgerunners2079StockWheelCatalog {",
    ]
    lines.extend(_emit_list_func("GetVanillaFrontRimNames", front_rims))
    lines.extend(_emit_list_func("GetVanillaRearRimNames", rear_rims))
    lines.extend(_emit_list_func("GetVanillaSharedWheelCoverNames", shared_rims))
    lines.extend(_emit_list_func("GetVanillaFrontTireAndShadowNames", front_tires))
    lines.extend(_emit_list_func("GetVanillaRearTireAndShadowNames", rear_tires))
    if shared_tires:
        lines.extend(_emit_list_func("GetVanillaSharedTireAndShadowNames", shared_tires))
    else:
        lines.extend(_emit_list_func("GetVanillaSharedTireAndShadowNames", []))
    lines.extend(_emit_list_func("GetVanillaRimNames", rims))
    lines.extend(_emit_list_func("GetVanillaTireAndShadowNames", tires))
    lines.append("}")
    lines.append("")

    with open(out_path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(lines))
    print(
        f"[WRITE] {out_path} (frontRims={len(front_rims)}, rearRims={len(rear_rims)}, sharedRims={len(shared_rims)}, "
        f"frontTires={len(front_tires)}, rearTires={len(rear_tires)}, totalRims={len(rims)}, totalTires={len(tires)})"
    )


def _parse_stem_list(raw_items):
    if not raw_items:
        return []
    if isinstance(raw_items, str):
        raw_items = [raw_items]
    out = []
    seen = set()
    for item in raw_items:
        for tok in str(item).split(","):
            s = tok.strip()
            if s and s not in seen:
                seen.add(s)
                out.append(s)
    return out


def _parse_cli_args():
    import argparse
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser(description="Cyberpunk 2079 98-chassis BVH fitment solver")
    p.add_argument("--shard", default="", help="1-indexed shard spec k/N (e.g. 1/8)")
    p.add_argument("--out-shard", default="", help="Output shard JSON path")
    p.add_argument("--merge-shards", default="", help="Directory of shard JSONs to merge & emit outputs")
    p.add_argument("--stems", nargs="+", default=[], help="Optional chassis stems to solve (comma- or space-separated)")
    p.add_argument("--diagnose", nargs="+", default=[], help="Read-only in-memory solve + W1-W4 diagnostic for chassis stems (0 file writes)")
    return p.parse_args(argv)


def solve_single_chassis(stem, cdata, glb_dir, tire_bboxes, manifest, donors_dir=None, aero_refs=None, raw_corner_out=None):
    ext_parts = cdata.get("exteriorParts", [])
    solid_parts = [p for p in ext_parts if p["tag"] == "solid"]
    solid_nolids = [p for p in solid_parts if not p.get("isLid", False)]
    glass_parts = [p for p in ext_parts if p["tag"] == "glass"]
    wheel_parts = [p for p in ext_parts if p["tag"] in ("wheel", "tire")]

    bvh_solid, solid_verts = build_transformed_bvh(solid_parts, glb_dir)
    bvh_nolids, _ = build_transformed_bvh(solid_nolids, glb_dir)
    bvh_glass, _ = build_transformed_bvh(glass_parts, glb_dir)
    bvh_wheels, _ = build_transformed_bvh(wheel_parts, glb_dir)

    key_slots = cdata.get("keySlots", {})
    fl = Vector(key_slots.get("wheel_front_left", [-0.85, 1.35, -0.30]))
    fr = Vector(key_slots.get("wheel_front_right", [0.85, 1.35, -0.30]))
    bl = Vector(key_slots.get("wheel_back_left", [-0.85, -1.35, -0.30]))
    br = Vector(key_slots.get("wheel_back_right", [0.85, -1.35, -0.30]))

    base_world_z = float(cdata.get("baseWorld", [0.0, 0.0, 0.35])[2])
    wheels_meta = cdata.get("wheels", {})
    tires_meta = cdata.get("tires", {})
    wheel_slot_mats = cdata.get("wheelSlotMats", {})
    caliper_parts = [p for p in ext_parts if p["tag"] == "caliper"]
    quartz_min_x = float((tire_bboxes.get(QUARTZ_TIRE_DEPOT) or {}).get("minX", X_REF_OUT))
    if quartz_min_x > -0.15 or quartz_min_x < -0.40:
        quartz_min_x = X_REF_OUT

    def get_wheel_slot_mat(ctag, hub_fallback):
        sname = CORNER_TO_SLOT[ctag]
        if sname in wheel_slot_mats:
            return mat_from_flat16(wheel_slot_mats[sname])
        hp = Vector(key_slots.get(sname, list(hub_fallback)))
        m = Matrix.Translation(hp)
        if ctag in ("fr", "br", "frb", "brb"):
            m = m @ Matrix.Rotation(math.pi, 4, "Z")
        return m

    def measure_corner_slot_geometry(ctag, hub_fallback):
        sname = CORNER_TO_SLOT[ctag]
        t_wslot = get_wheel_slot_mat(ctag, hub_fallback)
        t_wslot_inv = t_wslot.inverted()

        wi = wheels_meta.get(ctag)
        ti = tires_meta.get(ctag)
        w_comp_name = wi["comp"] if wi else ""
        t_comp_name = ti["comp"] if ti else ""

        rim_verts = []
        tire_verts = []
        tire_verts_base = []
        for p in ext_parts:
            ptag = p["tag"]
            pslot = p.get("slot", "")
            pname = p.get("name", "")
            pmesh = p.get("mesh", "")
            if ptag == "wheel" and (pslot == sname or (w_comp_name and pname == w_comp_name)):
                vs, _ = load_glb_geometry(os.path.join(glb_dir, p["glbKey"] + ".glb"))
                if vs:
                    m_slot = t_wslot_inv @ mat_from_flat16(p["mat"])
                    rim_verts.extend(m_slot @ v for v in vs)
            elif ptag == "tire" and ("shadow" not in pname.lower()) and ("shadow" not in pmesh.lower()) and (pslot == sname or (t_comp_name and pname == t_comp_name)):
                vs, _ = load_glb_geometry(os.path.join(glb_dir, p["glbKey"] + ".glb"))
                if vs:
                    mb = mat_from_flat16(p["mat"])
                    m_slot = t_wslot_inv @ mb
                    tire_verts.extend(m_slot @ v for v in vs)
                    tire_verts_base.extend(mb @ v for v in vs)

        # Fallback radius/width from CR2W tire_bboxes or rig hub height
        hub_z = t_wslot.translation.z
        hub_r = base_world_z + hub_z
        fb_r_tire = hub_r if 0.20 <= hub_r <= 0.95 else 0.355
        fb_w_tire = fb_r_tire * 0.68
        fb_x_out = X_REF_OUT
        fb_x_in = X_REF_IN
        if ti is not None:
            bb = tire_bboxes.get(ti["mesh"])
            sc = ti["scale"]
            px = float(ti["pos"][0])
            if bb is not None and bb["radius"] > 0.12:
                fb_r_tire = bb["radius"] * 0.5 * (abs(sc[1]) + abs(sc[2]))
                fb_w_tire = bb["width"] * abs(sc[0])
                fb_x_out = px + bb["minX"] * abs(sc[0])
                fb_x_in = px + bb["maxX"] * abs(sc[0])

        has_tire_mesh = len(tire_verts) >= 12
        if has_tire_mesh:
            t_rs = [math.hypot(v.y, v.z) for v in tire_verts]
            r_tire = clamp(max(t_rs), 0.21, 0.95)
            r_tire_bottom = clamp(hub_z - min(v.z for v in tire_verts_base), 0.21, 0.95)
            bead_rs = [r for r in t_rs if r > 0.08]
            r_bead = min(bead_rs) if bead_rs else (0.68 * r_tire)
            t_xs = [v.x for v in tire_verts]
            x_tire_out = min(t_xs)
            x_tire_in = max(t_xs)
            w_tire = max(0.10, x_tire_in - x_tire_out)
            bead_xs = [v.x for v, r in zip(tire_verts, t_rs) if 0.08 < r <= (r_bead + 0.025)]
            if bead_xs:
                x_tire_bead_out = min(bead_xs)
                x_tire_bead_in = max(bead_xs)
            else:
                x_tire_bead_out = x_tire_out
                x_tire_bead_in = x_tire_in
        else:
            r_tire = clamp(fb_r_tire, 0.21, 0.95)
            r_tire_bottom = r_tire
            w_tire = clamp(fb_w_tire, 0.14, 0.65)
            r_bead = 0.68 * r_tire
            x_tire_out = fb_x_out
            x_tire_in = fb_x_in
            x_tire_bead_out = fb_x_out
            x_tire_bead_in = fb_x_in

        has_rim_mesh = len(rim_verts) >= 12
        if has_rim_mesh:
            r_rs = [math.hypot(v.y, v.z) for v in rim_verts]
            r_rim = clamp(max(r_rs), 0.14, r_tire)
            r_xs = [v.x for v in rim_verts]
            x_rim_out = min(r_xs)
            x_rim_in = max(r_xs)
            lip_xs = [v.x for v, r in zip(rim_verts, r_rs) if r >= 0.82 * r_rim]
            x_rim_lip_out = min(lip_xs) if lip_xs else x_rim_out
        else:
            r_rim = clamp(min(1.08 * r_bead, r_tire - 0.018), 0.14, r_tire - 0.018)
            x_rim_out = x_tire_bead_out
            x_rim_lip_out = x_tire_bead_out
            x_rim_in = x_tire_bead_in

        # Measure caliper housing radius near this corner (if caliper meshes exist)
        r_caliper = 0.0
        for cp in caliper_parts:
            cvs, _ = load_glb_geometry(os.path.join(glb_dir, cp["glbKey"] + ".glb"))
            if not cvs:
                continue
            m_cslot = t_wslot_inv @ mat_from_flat16(cp["mat"])
            c_pts = [m_cslot @ v for v in cvs]
            cx = sum(v.x for v in c_pts) / len(c_pts)
            cy = sum(v.y for v in c_pts) / len(c_pts)
            cz = sum(v.z for v in c_pts) / len(c_pts)
            if math.sqrt(cx * cx + cy * cy + cz * cz) <= 0.45:
                r_cmax = max(math.hypot(v.y, v.z) for v in c_pts)
                if r_cmax > r_caliper:
                    r_caliper = r_cmax

        return {
            "has_rim_mesh": has_rim_mesh,
            "has_tire_mesh": has_tire_mesh,
            "r_rim": r_rim,
            "r_tire": r_tire,
            "r_tire_bottom": r_tire_bottom,
            "r_bead": r_bead,
            "w_tire": w_tire,
            "x_rim_out": x_rim_out,
            "x_rim_in": x_rim_in,
            "x_rim_lip_out": x_rim_lip_out,
            "x_tire_out": x_tire_out,
            "x_tire_in": x_tire_in,
            "x_tire_bead_out": x_tire_bead_out,
            "x_tire_bead_in": x_tire_bead_in,
            "r_caliper": r_caliper,
        }

    corners_out = {}

    def solve_axle_and_corners(axle_key, tags, hub_ref):
        ms = {tg: measure_corner_slot_geometry(tg, hub_ref) for tg in tags}
        rim_cands = [m["r_rim"] for m in ms.values() if m["has_rim_mesh"]]
        r_bead_min = min(m["r_bead"] for m in ms.values())
        r_tire_min = min(m["r_tire"] for m in ms.values())
        r_tire_bottom_avg = sum(m["r_tire_bottom"] for m in ms.values()) / len(ms)
        w_tire_avg = sum(m["w_tire"] for m in ms.values()) / len(ms)
        r_caliper_max = max((m["r_caliper"] for m in ms.values()), default=0.0)

        r_stock_rim_min = min(rim_cands) if rim_cands else (1.08 * r_bead_min)
        r_target_lip = min(r_stock_rim_min, r_tire_min - 0.018)
        if r_caliper_max > 0.05 and rim_cands:
            r_lip_cal = (r_caliper_max + 0.005) * (R_LIP_REF / R_BORE_REF)
            upper_lim = min(r_stock_rim_min + 0.002, r_tire_min - 0.018)
            if r_lip_cal <= upper_lim:
                r_target_lip = max(r_target_lip, r_lip_cal)

        rim_scale_yz = clamp(r_target_lip / R_LIP_REF, 0.50, 1.85)

        sc_x_list = []
        pos_x_bits_list = []
        qp_sc_x_list = []
        qp_sc_yz_list = []
        qp_bits_list = []

        for tg in tags:
            m = ms[tg]
            lo_out = min(m["x_rim_out"], m["x_tire_out"])
            hi_out = max(lo_out, m["x_tire_bead_out"] + 0.006)
            x_target_out = clamp(m["x_rim_lip_out"], lo_out, hi_out)
            x_target_in = max(m["x_rim_in"], m["x_tire_in"] - 0.025 * (m["w_tire"] / W_RIM_REF))
            c_sc_x = clamp((x_target_in - x_target_out) / W_RIM_REF, 0.55, 1.55)
            c_pos_x = x_target_out - c_sc_x * X_REF_OUT
            c_pos_x_bits = int(round(c_pos_x * 131072.0))

            qp_sc_yz = clamp(m["r_tire_bottom"] / R_QUARTZ, 0.62, 2.50)
            qp_sc_x = clamp(m["w_tire"] / W_RIM_REF, 0.60, 1.85)
            qp_pos_x = m["x_tire_out"] - qp_sc_x * quartz_min_x
            qp_pos_x_bits = int(round(qp_pos_x * 131072.0))

            sc_x_list.append(c_sc_x)
            pos_x_bits_list.append(c_pos_x_bits)
            qp_sc_x_list.append(qp_sc_x)
            qp_sc_yz_list.append(qp_sc_yz)
            qp_bits_list.append(qp_pos_x_bits)

            corners_out[tg] = {
                "axle": axle_key,
                "rimScaleX": round(c_sc_x, 4),
                "rimScaleYZ": round(rim_scale_yz, 4),
                "scale": [round(c_sc_x, 4), round(rim_scale_yz, 4), round(rim_scale_yz, 4)],
                "rimPosXBits": c_pos_x_bits,
                "rimPosX": round(c_pos_x, 6),
                "quartzPairScale": [round(qp_sc_x, 4), round(qp_sc_yz, 4), round(qp_sc_yz, 4)],
                "quartzPairPosXBits": qp_pos_x_bits,
                "stockRimRadius": round(m["r_rim"], 4),
                "stockTireRadius": round(m["r_tire_bottom"], 4),
                "stockTireBead": round(m["r_bead"], 4),
                "stockRimOutX": round(m["x_rim_out"], 4),
                "stockRimLipOutX": round(m["x_rim_lip_out"], 4),
                "stockTireOutX": round(m["x_tire_out"], 4),
                "stockTireBeadOutX": round(m["x_tire_bead_out"], 4),
                "targetOutX": round(x_target_out, 4),
                "caliperRadius": round(m["r_caliper"], 4),
            }
            if raw_corner_out is not None:
                raw_corner_out[tg] = {
                    "r_rim": round(m["r_rim"], 4),
                    "r_tire": round(m["r_tire"], 4),
                    "r_tire_bottom": round(m["r_tire_bottom"], 4),
                    "r_bead": round(m["r_bead"], 4),
                    "w_tire": round(m["w_tire"], 4),
                    "r_caliper": round(m["r_caliper"], 4),
                }

        avg_sc_x = sum(sc_x_list) / len(sc_x_list)
        avg_bits = int(round(sum(pos_x_bits_list) / len(pos_x_bits_list)))
        avg_qp_x = sum(qp_sc_x_list) / len(qp_sc_x_list)
        avg_qp_yz = sum(qp_sc_yz_list) / len(qp_sc_yz_list)
        avg_qp_bits = int(round(sum(qp_bits_list) / len(qp_bits_list)))
        return {
            "radius": round(r_tire_bottom_avg, 4),
            "width": round(w_tire_avg, 4),
            "rimRadius": round(r_target_lip, 4),
            "rimScaleYZ": round(rim_scale_yz, 4),
            "scale": [round(avg_sc_x, 4), round(rim_scale_yz, 4), round(rim_scale_yz, 4)],
            "posXBits": avg_bits,
            "quartzPairScale": [round(avg_qp_x, 4), round(avg_qp_yz, 4), round(avg_qp_yz, 4)],
            "quartzPairPosXBits": avg_qp_bits,
        }

    front_axle = solve_axle_and_corners("front", ["fl", "fr"], fl)
    rear_axle = solve_axle_and_corners("rear", ["bl", "br"], bl)
    front_b_axle = solve_axle_and_corners("front_b", ["flb", "frb"], Vector(key_slots.get("wheel_front_left_b", list(fl)))) if cdata.get("is6wFront") else None
    rear_b_axle = solve_axle_and_corners("rear_b", ["blb", "brb"], Vector(key_slots.get("wheel_back_left_b", list(bl)))) if cdata.get("is6wRear") else None

    front_y_ext = fl.y
    rear_y_ext = bl.y
    if cdata.get("is6wFront") and "wheel_front_left_b" in key_slots:
        front_y_ext = max(front_y_ext, float(key_slots["wheel_front_left_b"][1]))
    if cdata.get("is6wRear") and "wheel_back_left_b" in key_slots:
        rear_y_ext = min(rear_y_ext, float(key_slots["wheel_back_left_b"][1]))
    wheelbase_m = round(clamp(abs(front_y_ext - rear_y_ext), 1.30, 7.50), 4)

    ground_z = round(min(fl.z - front_axle["radius"], bl.z - rear_axle["radius"]), 4)
    half_track = max(abs(fl.x), abs(fr.x), abs(bl.x), abs(br.x), 0.65)

    if solid_verts:
        min_x = min(v.x for v in solid_verts)
        max_x = max(v.x for v in solid_verts)
        body_w = clamp(max_x - min_x, 1.20, 3.20)
    else:
        body_w = clamp(half_track * 2.0 + 0.16, 1.20, 3.20)

    archetype = classify_archetype(stem, bvh_solid, bvh_glass, solid_verts, fl, bl, ground_z)
    f_rim_sc_yz = float(front_axle["rimScaleYZ"])
    f_rim_sc_x = float(front_axle["scale"][0])
    extra_f_envs = [
        (0.3140 * f_rim_sc_yz, 0.296 * f_rim_sc_x),
        (0.3926 * f_rim_sc_yz, 0.354 * f_rim_sc_x),
        (0.85 * front_axle["radius"], 0.85 * front_axle["width"]),
    ]
    splitter_pos, front_chin_w = solve_front_chin(
        bvh_solid, bvh_wheels, solid_verts, fl, fr, front_axle["radius"], front_axle["width"], ground_z, body_w,
        sp2_ref=(aero_refs or {}).get("sp2"), extra_front_envs=extra_f_envs,
    )
    lip_pos, wing_pos, rear_deck_w = solve_rear_spoilers(
        stem, archetype, bvh_solid, bvh_glass, solid_verts, bl, ground_z, body_w,
        cdata=cdata, glb_dir=glb_dir, donors_dir=donors_dir, aero_refs=aero_refs,
    )
    ecu_pos, ecu_yaw = solve_ecu_laptop(bvh_nolids, bvh_solid, key_slots, fl, bl, ground_z)

    width_scale = round(clamp(body_w / 1.80, 0.72, 1.45), 4)
    front_w_scale = round(clamp(front_chin_w / 1.80, 0.72, 1.45), 4)
    rear_w_scale = round(clamp(rear_deck_w / 1.80, 0.72, 1.45), 4)
    clk_scale_x = round((body_w + 0.64) / 1.936, 4)
    rail_scale_x = round((body_w + 0.40) / 1.934, 4)
    plow_scale_x = round((body_w + 0.14) / 1.920, 4)

    front_aero_scale = [front_w_scale, front_w_scale, front_w_scale]
    rear_aero_scale = [rear_w_scale, rear_w_scale, rear_w_scale]
    clk_scale = [clk_scale_x, rear_w_scale, rear_w_scale]
    rail_front_scale = [rail_scale_x, front_w_scale, front_w_scale]
    rail_rear_scale = [rail_scale_x, rear_w_scale, rear_w_scale]
    plow_scale = [plow_scale_x, front_w_scale, front_w_scale]

    tail_anchor = [
        round(0.88 * rear_w_scale, 4),
        round(lip_pos[1] - 0.05, 4),
        round(lip_pos[2] + 0.14, 4),
    ]
    cord_anchor = [
        round(-0.46 * body_w, 4),
        round(lip_pos[1] + 0.10, 4),
        round(lip_pos[2] + 0.06, 4),
    ]

    mid_y = 0.5 * (fl.y + bl.y)
    ug_z = round(max(ground_z + 0.14, fl.z - 0.10), 4)
    lights_cfg = {
        "L": [round(-(half_track - 0.06), 4), round(mid_y, 4), ug_z],
        "R": [round( (half_track - 0.06), 4), round(mid_y, 4), ug_z],
        "F": [0.0, round(fl.y * 0.85, 4), round(ug_z - 0.02, 4)],
        "B": [0.0, round(bl.y * 0.85, 4), round(ug_z - 0.02, 4)],
        "Nos": [0.0, round(lip_pos[1] - 0.14, 4), round(max(ground_z + 0.22, bl.z + 0.02), 4)],
        "Purge": [0.0, round(fl.y + 0.10, 4), round(fl.z + 0.52, 4)],
    }

    entry = {
        "stem": stem,
        "targets": cdata["targets"],
        "archetype": archetype,
        "maxAppComps": cdata["maxAppComps"],
        "is6wFront": cdata["is6wFront"],
        "is6wRear": cdata["is6wRear"],
        "hasBrakes": cdata["hasBrakes"],
        "hasBrakesFrontB": cdata["hasBrakesFrontB"],
        "hasBrakesRearB": cdata["hasBrakesRearB"],
        "wheelbaseM": wheelbase_m,
        "rFront": front_axle["radius"],
        "rRear": rear_axle["radius"],
        "rimScaleFront": front_axle["rimScaleYZ"],
        "rimScaleRear": rear_axle["rimScaleYZ"],
        "groundZ": ground_z,
        "bodyWidthActual": round(body_w, 4),
        "frontChinWidth": front_chin_w,
        "rearDeckWidth": rear_deck_w,
        "widthScale": width_scale,
        "frontAeroScale": front_aero_scale,
        "rearAeroScale": rear_aero_scale,
        "clkScale": clk_scale,
        "railFrontScale": rail_front_scale,
        "railRearScale": rail_rear_scale,
        "plowScale": plow_scale,
        "splitterPos": splitter_pos,
        "lipSpoilerPos": lip_pos,
        "wingSpoilerPos": wing_pos,
        "tailAnchorPos": tail_anchor,
        "cordAnchorPos": cord_anchor,
        "ecuPos": ecu_pos,
        "ecuYaw": ecu_yaw,
        "lights": lights_cfg,
        "axles": {
            "front": front_axle,
            "rear": rear_axle,
            "front_b": front_b_axle,
            "rear_b": rear_b_axle,
        },
        "corners": corners_out,
        "brakeDeltas": cdata.get("brakeDeltas", {}),
    }

    if stem in BEATER_SLOT_BY_STEM:
        entry["decalFrames"] = solve_beater_decal_frames(
            stem, bvh_solid, bvh_glass, solid_verts, fl, bl,
            decal_meshes=(aero_refs or {}).get("decals"),
        )
        if stem in manifest.get("beaterPlayerDetails", {}):
            entry["beaterVanilla"] = manifest["beaterPlayerDetails"][stem]

    return entry


def _emit_final_outputs(fitment_out, archetype_counts, manifest):
    ordered_chassis = {k: fitment_out[k] for k in sorted(fitment_out.keys())}
    out_json_path = os.path.join(REPO_ROOT, "assets", "car_mods", "chassis_fitment_98.json")
    os.makedirs(os.path.dirname(out_json_path), exist_ok=True)
    payload = {
        "schemaVersion": 1,
        "chassisCount": len(ordered_chassis),
        "type66_02_exists": manifest.get("type66_02_exists", False),
        "archetypeCounts": archetype_counts,
        "chassis": ordered_chassis,
    }
    with open(out_json_path, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(payload, fh, indent=2)
    print(f"[WRITE] {out_json_path} (chassis={len(ordered_chassis)}, archetypes={archetype_counts})")

    metrics_reds = os.path.join(REPO_ROOT, "r6", "scripts", "Edgerunners2079", "Edgerunners2079ChassisMetrics.reds")
    write_chassis_metrics_reds(ordered_chassis, metrics_reds)

    catalog_reds = os.path.join(REPO_ROOT, "r6", "scripts", "Edgerunners2079", "Edgerunners2079StockWheelCatalog.reds")
    write_stock_wheel_catalog_reds(manifest.get("stockWheelCatalog", {}), catalog_reds)


def _classify_w_gates(failures):
    w1_fail = []
    w2_fail = []
    w3_fail = []
    w4_fail = []
    other_fail = []
    for f in failures:
        if any(f.startswith(p) for p in ("RIM_STOCK_TIRE_", "SPINNER_STOCK_TIRE_", "RIM_WIDTH_", "W1_")):
            w1_fail.append(f)
        elif any(f.startswith(p) for p in ("STOCK_RIM_TSW_", "TSW_", "COMBO_", "WHEEL_SIZE_MONOTONIC", "W2_")):
            w2_fail.append(f)
        elif any(f.startswith(p) for p in ("ZPREVIEW_", "W3_")):
            w3_fail.append(f)
        elif any(f.startswith(p) for p in ("BRAKE_DELTA_", "SPINNER_CALIPER_", "ARCH_", "STEER_BUMP_", "W4_")):
            w4_fail.append(f)
        else:
            other_fail.append(f)
    return {
        "W1": "PASS" if not w1_fail else "FAIL",
        "W2": "PASS" if not w2_fail else "FAIL",
        "W3": "PASS" if not w3_fail else "FAIL",
        "W4": "PASS" if not w4_fail else "FAIL",
        "otherCount": len(other_fail),
    }


def diagnose_stems(stems, donors_dir=None, audit_mod=None):
    """Purely in-memory solve + Tier 1 W1-W4 audit for one or more chassis stems (0 file writes)."""
    stem_list = _parse_stem_list(stems)
    if not stem_list:
        raise ValueError("diagnose_stems requires at least one chassis stem")

    if donors_dir is None:
        donors_dir = os.environ.get("CB2079_FITMENT_DONORS_DIR") or os.path.join(tempfile.gettempdir(), "cb2079_fitment_donors")
    manifest_path = os.path.join(donors_dir, "donors_manifest.json")
    assert os.path.exists(manifest_path), f"Missing donors_manifest.json at {manifest_path}"

    with open(manifest_path, "r", encoding="utf-8") as fh:
        manifest = json.load(fh)

    if audit_mod is None:
        scripts_dir = os.path.dirname(os.path.abspath(__file__))
        if scripts_dir not in sys.path:
            sys.path.insert(0, scripts_dir)
        import audit_allcars_fitment as audit_mod

    glb_dir = manifest["glbDir"]
    tire_bboxes = manifest.get("tireBboxes", {})
    chassis_map = manifest["chassis"]

    missing = [s for s in stem_list if s not in chassis_map]
    if missing:
        raise KeyError(f"Unknown chassis stem(s) in donors_manifest.json: {', '.join(missing)}")

    clear_scene()
    aero_refs = _load_custom_aero_refs()
    travel_table = audit_mod.load_suspension_travel_table()

    # Load custom aero & wheel GLBs needed by audit_single_chassis (cached via audit_mod._GLB_TRIS_CACHE)
    aero_names = (
        [f"cb2079_splitter_{i}" for i in range(1, 8)]
        + [f"cb2079_spoiler_{i}" for i in range(1, 10)]
        + ["cb2079_stack_sleeve"]
        + [f"cb2079_stack_wing_{i}" for i in range(1, 6)]
        + [
            "cb2079_weld_front", "cb2079_weld_plow", "cb2079_weld_rail_f", "cb2079_weld_rail_r",
            "cb2079_weld_rear_lip", "cb2079_weld_rear_wing", "cb2079_weld_rear_clk",
            "cb2079_xmas_front_a", "cb2079_xmas_front_b", "cb2079_xmas_plow_a", "cb2079_xmas_plow_b",
            "cb2079_xmas_rail_f_a", "cb2079_xmas_rail_f_b", "cb2079_xmas_rail_r_a", "cb2079_xmas_rail_r_b",
            "cb2079_xmas_lip_a", "cb2079_xmas_lip_b", "cb2079_xmas_wing_a", "cb2079_xmas_wing_b",
            "cb2079_xmas_clk_a", "cb2079_xmas_clk_b",
        ]
    )
    aero_glbs = {}
    for an in aero_names:
        gp = os.path.join(audit_mod.CUSTOM_GLB_DIR, an + ".glb")
        if os.path.exists(gp):
            aero_glbs[an] = audit_mod.load_glb_tris(gp)
    sp_min_z_local = min(v.z for v in aero_glbs["cb2079_splitter_2"][0])

    wheel_glbs = {}
    for wn in (audit_mod.ALL_CUSTOM_RIMS + audit_mod.ALL_CUSTOM_SPINNERS + audit_mod.ALL_CUSTOM_TSWS):
        gp = os.path.join(audit_mod.CUSTOM_GLB_DIR, wn + ".glb")
        if os.path.exists(gp):
            wheel_glbs[wn] = audit_mod.load_glb_tris(gp)
    import glob as _glob
    q_cands = sorted(_glob.glob(os.path.join(glb_dir, "*v_standard2_archer_quartz__ext01_tire_fl_01.glb")))
    if q_cands:
        wheel_glbs["_quartz_tire"] = audit_mod.load_glb_tris(q_cands[0])

    results = {}
    all_ok = True
    for stem in stem_list:
        cdata = chassis_map[stem]
        raw_corners = {}
        entry = solve_single_chassis(
            stem, cdata, glb_dir, tire_bboxes, manifest,
            donors_dir=donors_dir, aero_refs=aero_refs, raw_corner_out=raw_corners,
        )
        failures, metrics = audit_mod.audit_single_chassis(
            stem, cdata, entry, glb_dir, donors_dir,
            aero_glbs, sp_min_z_local, travel_table,
            truth_entry=None, wheel_glbs=wheel_glbs,
        )
        gates = _classify_w_gates(failures)
        stem_ok = (len(failures) == 0)
        if not stem_ok:
            all_ok = False

        corners_summary = {}
        for tg, cf in entry.get("corners", {}).items():
            rc = raw_corners.get(tg, {})
            corners_summary[tg] = {
                "donor": {
                    "r_rim": rc.get("r_rim", cf.get("stockRimRadius")),
                    "r_tire": rc.get("r_tire", cf.get("stockTireRadius")),
                    "r_tire_bottom": rc.get("r_tire_bottom", cf.get("stockTireRadius")),
                    "r_bead": rc.get("r_bead", cf.get("stockTireBead")),
                    "w_tire": rc.get("w_tire"),
                    "r_caliper": rc.get("r_caliper", cf.get("caliperRadius")),
                },
                "solved": {
                    "rimScaleX": cf.get("rimScaleX"),
                    "rimScaleYZ": cf.get("rimScaleYZ"),
                    "rimPosXBits": cf.get("rimPosXBits"),
                    "quartzPairScale": cf.get("quartzPairScale"),
                },
            }

        brake_summary = {}
        for tg, bd in entry.get("brakeDeltas", {}).items():
            pp = bd.get("purePos", [0.0, 0.0, 0.0])
            pnorm = round(math.sqrt(pp[0] ** 2 + pp[1] ** 2 + pp[2] ** 2), 4)
            brake_summary[tg] = {
                "slot": bd.get("slot"),
                "pos": bd.get("pos"),
                "pureNormM": pnorm,
            }

        results[stem] = {
            "ok": stem_ok,
            "archetype": entry.get("archetype"),
            "wheelbaseM": entry.get("wheelbaseM"),
            "groundZ": entry.get("groundZ"),
            "corners": corners_summary,
            "brakeDeltas": brake_summary,
            "zPreviewMaxErrMm": metrics.get("maxZPreview3dErrMm", 0.0),
            "maxBrakeDeltaM": metrics.get("maxBrakeDeltaM", 0.0),
            "gates": gates,
            "metrics": metrics,
            "failures": failures,
        }

    return {"ok": all_ok, "stems": stem_list, "results": results}


def format_diagnose_report(diag):
    """Render a compact < 40-line summary per stem for CLI inspection."""
    lines = []
    for stem in diag["stems"]:
        r = diag["results"][stem]
        g = r["gates"]
        status = "PASS" if r["ok"] else "FAIL"
        lines.append(
            f"=== DIAGNOSE [{status}] {stem} (arch={r['archetype']}, wb={r['wheelbaseM']:.3f}m, gz={r['groundZ']:.4f}m) ==="
        )
        lines.append(
            f"  Gates: W1={g['W1']} W2={g['W2']} W3={g['W3']} W4={g['W4']} | "
            f"zPreviewMaxErr={r['zPreviewMaxErrMm']:.2f}mm | maxBrakeDelta={r['maxBrakeDeltaM']:.4f}m | "
            f"steerMin={r['metrics'].get('steerBumpMinMm', 0.0):.1f}mm"
        )
        lines.append("  Corner | r_rim  r_tire r_tbot r_bead w_tire r_cal  | scX    scYZ   posXBits qpScale")
        for tg, cd in r["corners"].items():
            d = cd["donor"]
            s = cd["solved"]
            qp = s["quartzPairScale"] or [0.0, 0.0, 0.0]
            lines.append(
                f"  {tg:<6s} | {d['r_rim']:.4f} {d['r_tire']:.4f} {d['r_tire_bottom']:.4f} {d['r_bead']:.4f} "
                f"{(d['w_tire'] or 0.0):.4f} {d['r_caliper']:.4f} | "
                f"{s['rimScaleX']:.4f} {s['rimScaleYZ']:.4f} {s['rimPosXBits']:>8d} "
                f"[{qp[0]:.3f},{qp[1]:.3f},{qp[2]:.3f}]"
            )
        if r["brakeDeltas"]:
            b_parts = [f"{tg}:{bd['pureNormM']:.3f}m" for tg, bd in r["brakeDeltas"].items()]
            lines.append("  BrakeDeltas: " + ", ".join(b_parts))
        else:
            lines.append("  BrakeDeltas: none (hasBrakes=false)")
        if r["failures"]:
            for fline in r["failures"][:8]:
                lines.append(f"  [FAIL] {fline}")
            if len(r["failures"]) > 8:
                lines.append(f"  ... (+{len(r['failures']) - 8} more failures)")
    return "\n".join(lines)


def main():
    args = _parse_cli_args()
    donors_dir = os.environ.get("CB2079_FITMENT_DONORS_DIR") or os.path.join(tempfile.gettempdir(), "cb2079_fitment_donors")

    if args.diagnose:
        diag = diagnose_stems(args.diagnose, donors_dir=donors_dir)
        print(format_diagnose_report(diag))
        sys.exit(0 if diag["ok"] else 1)

    manifest_path = os.path.join(donors_dir, "donors_manifest.json")
    assert os.path.exists(manifest_path), f"Missing donors_manifest.json at {manifest_path} (run tools/extract_allcars_donors.ps1 first)"

    with open(manifest_path, "r", encoding="utf-8") as fh:
        manifest = json.load(fh)

    glb_dir = manifest["glbDir"]
    tire_bboxes = manifest.get("tireBboxes", {})
    chassis_map = manifest["chassis"]

    if args.merge_shards:
        import glob as _glob
        shard_files = sorted(_glob.glob(os.path.join(args.merge_shards, "*.json")))
        assert shard_files, f"No shard JSON files found in {args.merge_shards}"
        fitment_out = {}
        archetype_counts = {}
        for sf in shard_files:
            with open(sf, "r", encoding="utf-8") as fh:
                sd = json.load(fh)
            for st, ent in sd.get("chassis", {}).items():
                fitment_out[st] = ent
            for ak, av in sd.get("archetypeCounts", {}).items():
                archetype_counts[ak] = archetype_counts.get(ak, 0) + int(av)
        assert len(fitment_out) == len(chassis_map), (
            f"Merged shard chassis count {len(fitment_out)} != manifest {len(chassis_map)}"
        )
        _emit_final_outputs(fitment_out, archetype_counts, manifest)
        print(f"[DONE] solve_allcars_fitment.py merged {len(shard_files)} shards ({len(fitment_out)} chassis).")
        return

    clear_scene()
    all_items = sorted(chassis_map.items())
    parsed_stems = _parse_stem_list(args.stems)
    if parsed_stems:
        wanted = set(parsed_stems)
        work_items = [(st, cd) for st, cd in all_items if st in wanted]
    elif args.shard:
        parts = args.shard.split("/")
        assert len(parts) == 2, f"Invalid --shard '{args.shard}', expected k/N"
        k_idx, n_shards = int(parts[0]), int(parts[1])
        assert 1 <= k_idx <= n_shards, f"Invalid --shard '{args.shard}'"
        work_items = [item for i, item in enumerate(all_items) if (i % n_shards) == (k_idx - 1)]
    else:
        work_items = all_items

    fitment_out = {}
    archetype_counts = {}
    aero_refs = _load_custom_aero_refs()

    for idx, (stem, cdata) in enumerate(work_items, start=1):
        entry = solve_single_chassis(stem, cdata, glb_dir, tire_bboxes, manifest, donors_dir=donors_dir, aero_refs=aero_refs)
        arch = entry["archetype"]
        archetype_counts[arch] = archetype_counts.get(arch, 0) + 1
        fitment_out[stem] = entry
        if idx % 20 == 0 or idx == len(work_items):
            print(f"  Solved {idx}/{len(work_items)} chassis (latest={stem}, arch={arch}, wb={entry['wheelbaseM']:.2f}m, lipY={entry['lipSpoilerPos'][1]:.2f}, wingY={entry['wingSpoilerPos'][1]:.2f})")

    if args.shard or args.out_shard:
        out_s = args.out_shard or os.path.join(tempfile.gettempdir(), f"solve_shard_{args.shard.replace('/', '_')}.json")
        os.makedirs(os.path.dirname(os.path.abspath(out_s)), exist_ok=True)
        with open(out_s, "w", encoding="utf-8", newline="\n") as fh:
            json.dump({"shard": args.shard, "chassis": fitment_out, "archetypeCounts": archetype_counts}, fh)
        print(f"[SHARD] Wrote {out_s} ({len(fitment_out)} chassis).")
        return

    if parsed_stems:
        # Update existing chassis_fitment_98.json in place for targeted single-car re-solve
        out_json_path = os.path.join(REPO_ROOT, "assets", "car_mods", "chassis_fitment_98.json")
        if os.path.exists(out_json_path):
            with open(out_json_path, "r", encoding="utf-8") as fh:
                prev = json.load(fh)
            merged = prev.get("chassis", {})
            merged.update(fitment_out)
            ac = {}
            for ent in merged.values():
                ac[ent["archetype"]] = ac.get(ent["archetype"], 0) + 1
            _emit_final_outputs(merged, ac, manifest)
            return

    _emit_final_outputs(fitment_out, archetype_counts, manifest)
    print("[DONE] solve_allcars_fitment.py completed cleanly.")


if __name__ == "__main__":
    main()
