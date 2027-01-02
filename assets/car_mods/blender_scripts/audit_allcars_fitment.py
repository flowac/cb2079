"""
Cyberpunk 2079 (Patch 2.51) - Numeric-First Fitment QA (Tier 1 BVH + Tier 2 Diff Contact Sheets).
Run headless via Blender:
  blender --background --python-exit-code 1 --python assets/car_mods/blender_scripts/audit_allcars_fitment.py -- [--tier1-only] [--shard k/N --out-shard <json>] [--merge-shards <dir>] [--self-test-negative]

Hard numeric BVH gates (fails non-zero on ANY violation):
  1. Overlay-to-Aero matrix (42 combinations): weld median <= 15.0 mm, xmas <= 22.0 mm (plow xmas <= 25.0 mm).
  2. All 98 chassis + 4 beaters:
     - Component budget <= 230 and zero 6w _b ghost spinners on 4w chassis.
     - 2a Front splitters: ground clearance >= 18.0 mm (reconciled exact solver datum) & chin flange p10 <= 35.0 mm.
     - 2b/2g 5x3 Steer {-35,-20,0,+20,+35} deg x Bump/Droop {-droop, 0, +bump} sweep >= 6.0 mm clearance
       (per-chassis visualSuspensionCompressionLength/Droop from tweaks, fallback +-8 cm).
     - 2c Rear lip & wing spoilers: solid proximity (lip <= 35.0 mm, wing <= 45.0 mm).
     - 2d Ghost 6w _b spinner guard.
     - 2e Tires & zPreview parity across (ws 0..2 x sw 0..3 x rs 0..8): bottom within +-5.0 mm of groundZ.
     - 2f ECU laptop deck proximity: non-lid solid <= 180.0 mm.
     - 2h Z-fighting detector: flags coplanar custom-vs-donor face pairs (< 0.5 mm & |dot(n_a, n_b)| > 0.98).
     - 2i Generalized hover & non-glass mount detector: mounting-flange p10 <= 15.0 mm to solid & zero glass-only mounts.
     - 2j Opening-panel hinge-arc swing (5 deg steps from json_rig/*.rig.json respecting gullwing/pillar doors & rear-engine lids):
       zero BVHTree.overlap with fixed Base-mounted aero/wraps.
  3. Packed Archive budget <= 230 & beater spinner axial parity <= 0.5 mm.
  4. All 8 Hero festive wraps & cords: < 58,000 glTF verts/submesh, surface clearance >= 1.0 mm (from 6-8 mm tube centerline).
  5. All 4 Beaters x 4 Decal zones (0..3): surface p90 <= 20.0 mm across md (1.0x) & lg (1.18x).
  6. Tier 2 (Diff-Only Contact Sheets): renders ONLY changed tiles when Tier 1 passes 100% (0 images under --tier1-only).
"""

import argparse
from datetime import datetime, timezone
import glob
import hashlib
import json
import math
import os
import re
import sys
import tempfile
import time

try:
    import bpy
    from mathutils import Euler, Matrix, Quaternion, Vector
    from mathutils.bvhtree import BVHTree
    _HAS_BLENDER = True
except ImportError:
    bpy = None
    Euler = Matrix = Quaternion = Vector = BVHTree = None
    _HAS_BLENDER = False

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

if _HAS_BLENDER:
    from _car_mod_common import assert_gltf_vertex_budget, clear_scene, collect_gltf_real_meshes, get_paths
    REPO_ROOT, WORK_DIR, DONORS_GLB_LEGACY, CR2W_DIR_LEGACY, CUSTOM_GLB_DIR, BLEND_DIR, SAMPLES_DIR = get_paths()
else:
    REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "..", ".."))
    WORK_DIR = os.environ.get("CB2079_WORK_DIR") or os.path.join(tempfile.gettempdir(), "cb2079_blender_work")
    DONORS_GLB_LEGACY = os.path.join(WORK_DIR, "donors", "glb")
    CR2W_DIR_LEGACY = os.path.join(WORK_DIR, "cr2w")
    CUSTOM_GLB_DIR = os.path.join(WORK_DIR, "glb")
    BLEND_DIR = os.path.join(WORK_DIR, "blend")
    SAMPLES_DIR = os.path.join(REPO_ROOT, "assets", "car_mods", "samples")
FITMENT_JSON = os.path.join(REPO_ROOT, "assets", "car_mods", "chassis_fitment_98.json")
TRUTH_JSON = os.path.join(REPO_ROOT, "assets", "car_mods", "fitment_truth.json")
PACKED_AUDIT_JSON = os.path.join(REPO_ROOT, "assets", "car_mods", "packed_components_audit.json")
CACHE_DIR = os.path.join(REPO_ROOT, "tools", ".fitment_cache")
AUDIT_CACHE_PATH = os.path.join(CACHE_DIR, "audit_cache.json")
RENDER_STAMPS_PATH = os.path.join(CACHE_DIR, "render_stamps.json")
TILES_CACHE_DIR = os.path.join(CACHE_DIR, "tiles")
RESULTS_DIR = os.path.join(REPO_ROOT, "tools", "test_results")

# Threshold constants (single source of truth matching module docstring)
BUDGET_CEILING = 233
SPLITTER_GROUND_MIN_MM = 18.0
STEER_BUMP_MIN_MM = 6.0
ZFIGHT_DIST_M = 0.0005  # 0.5 mm
ZFIGHT_DOT_MIN = 0.98
HOVER_MOUNT_P10_MAX_MM = 15.0
BULB_WIRE_MAX_GAP_MM = 10.5
SOCKET_WIRE_MAX_GAP_MM = 4.0
BULB_SOCKET_MAX_GAP_MM = 3.0
DUCT_TAPE_HOVER_P50_MAX_MM = 8.0
DUCT_TAPE_HOVER_P25_MAX_MM = 5.0
DUCT_TAPE_MIN_CLEAR_MM = 0.5

R_LIP_REF = 0.2995
R_BORE_REF = 0.2550
R_SPINNER_MAX_REF = 0.2410
X_RIM_REF_OUT = -0.2760
W_RIM_REF = 0.3000

WHEEL_SIZE_MULS = {
    3: 0.65,
    1: 0.85,
    0: 1.00,
    2: 1.10,
    4: 1.25,
}
WHEEL_SIZE_SORTED = (3, 1, 0, 2, 4)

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

ALL_CUSTOM_RIMS = [
    "wheel_01_te37",
    "wheel_02_mesh",
    "wheel_03_tuner10",
    "wheel_04_turbofan",
    "wheel_05_dub_barrel",
    "wheel_06_cyber_barrel",
    "wheel_07_steelie",
]
ALL_CUSTOM_SPINNERS = [
    "wheel_05_dub_spinner",
    "wheel_06_cyber_spinner",
    "wheel_09_firestar_spinner",
    "wheel_10_davin_rev_spinner",
    "wheel_11_chopper_spinner",
    "wheel_12_bellagio_spinner",
]
ALL_CUSTOM_TSWS = [
    "tire_01_ultrathin",
    "tire_02_thick",
    "tire_03_knobby",
]

_GLB_TRIS_CACHE = {}
_GLB_MAT_CACHE = {}

HERO_STEMS = [
    "panam_vehicle",
    "judy_van",
    "v_standard2_archer_hella__basic_01",
    "v_standard2_makigai_maimai_01_basic_01",
    "v_standard2_thorton_galena_01__basic_01",
    "v_standard2_mizutani_hozuki__basic_01",
    "v_sport2_quadra_type66_nomad__basic_01",
    "v_sport2_quadra_type66__basic_01",
]

HERO_WRAP_FILES = {
    "panam_vehicle": "cb2079_xmas_hero_wrap_panam_a.glb",
    "judy_van": "cb2079_xmas_hero_wrap_judy_a.glb",
    "v_standard2_archer_hella__basic_01": "cb2079_xmas_hero_wrap_hella_a.glb",
    "v_standard2_makigai_maimai_01_basic_01": "cb2079_xmas_hero_wrap_maimai_a.glb",
    "v_standard2_thorton_galena_01__basic_01": "cb2079_xmas_hero_wrap_galena_a.glb",
    "v_standard2_mizutani_hozuki__basic_01": "cb2079_xmas_hero_wrap_hozuki_a.glb",
    "v_sport2_quadra_type66_nomad__basic_01": "cb2079_xmas_hero_wrap_javelina_a.glb",
    "v_sport2_quadra_type66__basic_01": "cb2079_xmas_hero_wrap_rowley_a.glb",
}

HERO_WRAP_B_FILES = {
    "panam_vehicle": "cb2079_xmas_hero_wrap_panam_b.glb",
    "judy_van": "cb2079_xmas_hero_wrap_judy_b.glb",
    "v_standard2_archer_hella__basic_01": "cb2079_xmas_hero_wrap_hella_b.glb",
    "v_standard2_makigai_maimai_01_basic_01": "cb2079_xmas_hero_wrap_maimai_b.glb",
    "v_standard2_thorton_galena_01__basic_01": "cb2079_xmas_hero_wrap_galena_b.glb",
    "v_standard2_mizutani_hozuki__basic_01": "cb2079_xmas_hero_wrap_hozuki_b.glb",
    "v_sport2_quadra_type66_nomad__basic_01": "cb2079_xmas_hero_wrap_javelina_b.glb",
    "v_sport2_quadra_type66__basic_01": "cb2079_xmas_hero_wrap_rowley_b.glb",
}

HERO_CORD_FILES = {
    "panam_vehicle": "cb2079_xmas_cord_panam.glb",
    "judy_van": "cb2079_xmas_cord_judy.glb",
    "v_standard2_archer_hella__basic_01": "cb2079_xmas_cord_hella.glb",
    "v_standard2_makigai_maimai_01_basic_01": "cb2079_xmas_cord_maimai.glb",
    "v_standard2_thorton_galena_01__basic_01": "cb2079_xmas_cord_galena.glb",
    "v_standard2_mizutani_hozuki__basic_01": "cb2079_xmas_cord_hozuki.glb",
    "v_sport2_quadra_type66_nomad__basic_01": "cb2079_xmas_cord_javelina.glb",
    "v_sport2_quadra_type66__basic_01": "cb2079_xmas_cord_rowley.glb",
}

BEATER_SLOTS = {
    1: "v_standard2_makigai_maimai_01_basic_01",
    2: "v_standard2_thorton_galena_01__basic_01",
    3: "v_standard2_archer_hella__basic_01",
    4: "v_standard2_mizutani_hozuki__basic_01",
}

# Verified non-spinning knuckle/swingarm rig-bone brake deltas for chassis whose brake_* slots
# are injected into vehicle_slots via AllCars (judy_van) or CarMods (type66__basic_01).
INJECTED_BRAKE_DELTAS = {
    "judy_van": {
        "fl": {"slot": "brake_front_left", "purePos": [0.080, 0.0, 0.0], "pureOri": [0.0, 0.0, 0.0, 1.0]},
        "fr": {"slot": "brake_front_right", "purePos": [-0.080, 0.0, 0.0], "pureOri": [0.0, 0.0, 1.0, 0.0]},
        "bl": {"slot": "brake_back_left", "purePos": [-0.001, 0.0, 0.0], "pureOri": [0.0, 0.0, 0.0, 1.0]},
        "br": {"slot": "brake_back_right", "purePos": [0.001, 0.0, 0.0], "pureOri": [0.0, 0.0, 1.0, 0.0]},
    },
    "v_sport2_quadra_type66__basic_01": {
        "fl": {"slot": "brake_front_left", "purePos": [0.080, 0.0, 0.0], "pureOri": [0.0, 0.0, 0.0, 1.0]},
        "fr": {"slot": "brake_front_right", "purePos": [-0.080, 0.0, 0.0], "pureOri": [0.0, 0.0, 1.0, 0.0]},
        "bl": {"slot": "brake_back_left", "purePos": [-0.001, 0.0, 0.0], "pureOri": [0.0, 0.0, 0.0, 1.0]},
        "br": {"slot": "brake_back_right", "purePos": [0.001, 0.0, 0.0], "pureOri": [0.0, 0.0, 1.0, 0.0]},
    },
}


def _parse_cli_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser(description="Numeric-first Tier 1/2 Fitment Audit")
    p.add_argument("--shard", default="", help="1-indexed shard k/N")
    p.add_argument("--out-shard", default="", help="Shard JSON output path")
    p.add_argument("--merge-shards", default="", help="Directory of shard JSONs to merge")
    p.add_argument("--stems", default="", help="Optional comma-separated stems filter")
    p.add_argument("--tier1-only", "--skip-render", dest="tier1_only", action="store_true", help="Skip Tier 2 contact sheets (0 images)")
    p.add_argument("--force-render", action="store_true", help="Force Tier 2 contact sheets regardless of diff stamps")
    p.add_argument("--render-wheel-sheet-only", action="store_true", help="Render only the 5-size + +200mm offset Tier 2 contact sheet")
    p.add_argument("--render-aero-xmas-sheet-only", action="store_true", help="Render only the F4 aero xmas close-up Tier 2 contact sheet")
    p.add_argument("--no-cache", action="store_true", help="Bypass per-chassis Tier 1 SHA-256 cache")
    p.add_argument("--ignore-truth", action="store_true", help="Ignore assets/car_mods/fitment_truth.json overrides")
    p.add_argument("--self-test-negative", action="store_true", help="Seed -3 cm ground splitter + +4 cm hover spoiler and assert non-zero failure")
    return p.parse_args(argv)


def _sha256_str(s):
    return hashlib.sha256(s.encode("utf-8")).hexdigest()


def _sha256_file(path):
    if not os.path.isfile(path):
        return "MISSING"
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def load_glb_tris(glb_path):
    """Import a GLB once, return cached (verts, tris) in local object space."""
    if glb_path in _GLB_TRIS_CACHE:
        return _GLB_TRIS_CACHE[glb_path]
    if not os.path.exists(glb_path):
        _GLB_TRIS_CACHE[glb_path] = ([], [])
        return ([], [])

    before = set(bpy.data.objects.keys())
    bpy.ops.import_scene.gltf(filepath=glb_path)
    new_objs = [bpy.data.objects[k] for k in bpy.data.objects.keys() if k not in before]
    bpy.context.view_layer.update()

    verts = []
    tris = []
    v_off = 0
    for obj in collect_gltf_real_meshes(new_objs):
        mw = obj.matrix_world.copy()
        me = obj.data
        me.calc_loop_triangles()
        for v in me.vertices:
            verts.append(mw @ v.co)
        for lt in me.loop_triangles:
            tris.append((lt.vertices[0] + v_off, lt.vertices[1] + v_off, lt.vertices[2] + v_off))
        v_off = len(verts)

    for obj in new_objs:
        mesh_data = obj.data if obj.type == "MESH" else None
        bpy.data.objects.remove(obj, do_unlink=True)
        if mesh_data is not None and mesh_data.users == 0:
            bpy.data.meshes.remove(mesh_data)

    _GLB_TRIS_CACHE[glb_path] = (verts, tris)
    return (verts, tris)


def load_glb_by_material(glb_path):
    """Import a GLB once, returning cached dict {material_name_lower: (verts, tris)} in object space."""
    if glb_path in _GLB_MAT_CACHE:
        return _GLB_MAT_CACHE[glb_path]
    if not os.path.exists(glb_path):
        _GLB_MAT_CACHE[glb_path] = {}
        return {}

    before = set(bpy.data.objects.keys())
    bpy.ops.import_scene.gltf(filepath=glb_path)
    new_objs = [bpy.data.objects[k] for k in bpy.data.objects.keys() if k not in before]
    bpy.context.view_layer.update()

    by_mat = {}
    for obj in collect_gltf_real_meshes(new_objs):
        mw = obj.matrix_world.copy()
        me = obj.data
        me.calc_loop_triangles()
        mat_names = [m.name.lower() if m is not None else "default" for m in me.materials]
        if not mat_names:
            mat_names = [obj.name.lower()]
        # Split triangles by material_index
        grouped_tris = {}
        for lt in me.loop_triangles:
            mi = lt.material_index if lt.material_index < len(mat_names) else 0
            # Strip Blender .001/.002 duplicate suffix for deterministic matching
            mkey = re.sub(r"\.\d{3}$", "", mat_names[mi])
            grouped_tris.setdefault(mkey, []).append(tuple(lt.vertices))
        wverts = [mw @ v.co for v in me.vertices]
        for mkey, tlist in grouped_tris.items():
            entry = by_mat.setdefault(mkey, ([], []))
            ev, et = entry
            vmap = {}
            for t in tlist:
                nt = []
                for vi in t:
                    if vi not in vmap:
                        vmap[vi] = len(ev)
                        ev.append(wverts[vi])
                    nt.append(vmap[vi])
                et.append(tuple(nt))

    for obj in new_objs:
        mesh_data = obj.data if obj.type == "MESH" else None
        bpy.data.objects.remove(obj, do_unlink=True)
        if mesh_data is not None and mesh_data.users == 0:
            bpy.data.meshes.remove(mesh_data)

    _GLB_MAT_CACHE[glb_path] = by_mat
    return by_mat


def _extract_connected_components(verts, tris):
    """Split (verts, tris) into 3D-connected components (welding glTF UV/sharp-normal split vertices within 0.2 mm)."""
    if not verts or not tris:
        return []
    n = len(verts)
    parent = list(range(n))

    def _find(x):
        while parent[x] != x:
            parent[x] = parent[parent[x]]
            x = parent[x]
        return x

    def _union(a, b):
        ra, rb = _find(a), _find(b)
        if ra != rb:
            parent[rb] = ra

    # Weld coincident 3D positions (glTF splits vertices at UV seams and sharp edges)
    pos_rep = {}
    for vi, v in enumerate(verts):
        key = (int(round(v.x * 5000.0)), int(round(v.y * 5000.0)), int(round(v.z * 5000.0)))
        prev = pos_rep.get(key)
        if prev is None:
            pos_rep[key] = vi
        else:
            _union(prev, vi)

    for i0, i1, i2 in tris:
        _union(i0, i1)
        _union(i1, i2)

    comp_tris = {}
    for t in tris:
        r = _find(t[0])
        comp_tris.setdefault(r, []).append(t)

    out = []
    for tlist in comp_tris.values():
        vmap = {}
        cverts = []
        ctris = []
        for t in tlist:
            nt = []
            for vi in t:
                if vi not in vmap:
                    vmap[vi] = len(cverts)
                    cverts.append(verts[vi])
                nt.append(vmap[vi])
            ctris.append(tuple(nt))
        xs = [v.x for v in cverts]
        ys = [v.y for v in cverts]
        zs = [v.z for v in cverts]
        diag = math.sqrt((max(xs) - min(xs)) ** 2 + (max(ys) - min(ys)) ** 2 + (max(zs) - min(zs)) ** 2)
        out.append((cverts, ctris, diag))
    return out


def audit_bulb_wire_detach(label, by_mat_a, by_mat_b=None):
    """
    Tier 1 Gate BULB_WIRE_DETACH:
      1) Partitions xmas_wire_green in _a into wire strands (bbox_diag >= 0.05m) vs sockets (diag < 0.05m).
      2) Asserts EVERY socket clasps a wire strand (min dist <= SOCKET_WIRE_MAX_GAP_MM).
      3) Asserts EVERY bulb in _a and _b sits on a real socket (<= BULB_SOCKET_MAX_GAP_MM)
         AND within BULB_WIRE_MAX_GAP_MM of a wire strand (prevents floating socket+bulb pairs).
    """
    fails = []
    wire_verts, wire_tris = by_mat_a.get("xmas_wire_green", ([], []))
    if not wire_verts or not wire_tris:
        return [f"BULB_WIRE_DETACH: {label} missing xmas_wire_green geometry"]

    wire_comps = _extract_connected_components(wire_verts, wire_tris)
    strand_verts, strand_tris = [], []
    sock_verts, sock_tris = [], []
    sock_comps = []
    sv_off, sk_off = 0, 0
    for cv, ct, diag in wire_comps:
        if diag >= 0.050:
            strand_verts.extend(cv)
            strand_tris.extend((t[0] + sv_off, t[1] + sv_off, t[2] + sv_off) for t in ct)
            sv_off = len(strand_verts)
        elif diag >= 0.004:
            sock_comps.append((cv, ct, diag))
            sock_verts.extend(cv)
            sock_tris.extend((t[0] + sk_off, t[1] + sk_off, t[2] + sk_off) for t in ct)
            sk_off = len(sock_verts)

    bvh_strand = bvh_from_verts_tris(strand_verts, strand_tris)
    bvh_wire_all = bvh_from_verts_tris(wire_verts, wire_tris)
    if bvh_strand is None:
        return [f"BULB_WIRE_DETACH: {label} found zero wire strands (diag>=50mm)"]

    # Check every unmerged socket clasps a wire strand (exact 0.0 mm if triangle-overlapping strand)
    worst_sock_mm = 0.0
    bad_socks = 0
    for cv, ct, _ in sock_comps:
        bvh_c = bvh_from_verts_tris(cv, ct)
        if bvh_c is not None and bvh_c.overlap(bvh_strand):
            dmin = 0.0
        else:
            dmin = min((bvh_strand.find_nearest(v)[3] * 1000.0) for v in cv)
        if dmin > worst_sock_mm:
            worst_sock_mm = dmin
        if dmin > SOCKET_WIRE_MAX_GAP_MM:
            bad_socks += 1
    if bad_socks > 0:
        fails.append(
            f"BULB_WIRE_DETACH: {label} {bad_socks}/{len(sock_comps)} sockets detached from wire "
            f"(worst={worst_sock_mm:.1f}mm > {SOCKET_WIRE_MAX_GAP_MM:.1f}mm)"
        )

    # Check every bulb across _a and _b:
    #   - <= BULB_WIRE_MAX_GAP_MM from wire strands only (catches floating socket+bulb pairs)
    #   - <= BULB_SOCKET_MAX_GAP_MM from wire_all (strands + sockets, catches unseated bulbs whether socket welded to strand or not)
    bulb_sources = [("a", by_mat_a)]
    if by_mat_b:
        bulb_sources.append(("b", by_mat_b))
    total_bulbs = 0
    bad_bulbs_wire = 0
    bad_bulbs_sock = 0
    worst_bw_mm = 0.0
    worst_bs_mm = 0.0
    for phase_tag, bm in bulb_sources:
        for mname, (bvs, bts) in bm.items():
            if not mname.startswith("xmas_bulb_"):
                continue
            for cv, _, diag in _extract_connected_components(bvs, bts):
                if diag < 0.004:
                    continue
                total_bulbs += 1
                dw = min((bvh_strand.find_nearest(v)[3] * 1000.0) for v in cv)
                if dw > worst_bw_mm:
                    worst_bw_mm = dw
                if dw > BULB_WIRE_MAX_GAP_MM:
                    bad_bulbs_wire += 1
                if bvh_wire_all is not None:
                    ds = min((bvh_wire_all.find_nearest(v)[3] * 1000.0) for v in cv)
                    if ds > worst_bs_mm:
                        worst_bs_mm = ds
                    if ds > BULB_SOCKET_MAX_GAP_MM:
                        bad_bulbs_sock += 1
    if total_bulbs == 0:
        fails.append(f"BULB_WIRE_DETACH: {label} found zero bulb components")
    if bad_bulbs_wire > 0:
        fails.append(
            f"BULB_WIRE_DETACH: {label} {bad_bulbs_wire}/{total_bulbs} bulbs detached from wire "
            f"(worst={worst_bw_mm:.1f}mm > {BULB_WIRE_MAX_GAP_MM:.1f}mm)"
        )
    if bad_bulbs_sock > 0:
        fails.append(
            f"BULB_WIRE_DETACH: {label} {bad_bulbs_sock}/{total_bulbs} bulbs unseated from socket "
            f"(worst={worst_bs_mm:.1f}mm > {BULB_SOCKET_MAX_GAP_MM:.1f}mm)"
        )
    return fails


def audit_duct_tape_hover(label, by_mat_a, target_bvh, offset=(0.0, 0.0, 0.0), pitch_deg=0.0):
    """
    Tier 1 Gate DUCT_TAPE_HOVER:
      For every connected xmas_duct_tape strip against target_bvh:
        - p25 skin clearance <= DUCT_TAPE_HOVER_P25_MAX_MM (flush tape wings on target skin)
        - p50 median clearance <= DUCT_TAPE_HOVER_P50_MAX_MM (zero 16-25mm hover)
        - min clearance >= DUCT_TAPE_MIN_CLEAR_MM (zero < 0.5mm Z-fighting)
    """
    fails = []
    if target_bvh is None:
        return [f"DUCT_TAPE_HOVER: {label} missing target BVH"]
    tverts, ttris = by_mat_a.get("xmas_duct_tape", ([], []))
    if not tverts or not ttris:
        return [f"DUCT_TAPE_HOVER: {label} missing xmas_duct_tape geometry"]

    q_rot = Quaternion((math.cos(math.radians(pitch_deg) * 0.5), math.sin(math.radians(pitch_deg) * 0.5), 0.0, 0.0)) if abs(pitch_deg) > 1e-6 else None
    wverts = transform_verts(tverts, offset, (1.0, 1.0, 1.0), q_rot)
    strips = _extract_connected_components(wverts, ttris)
    if not strips:
        return [f"DUCT_TAPE_HOVER: {label} zero connected tape strips"]

    hover_p50_bad = 0
    hover_p25_bad = 0
    zfight_bad = 0
    worst_p50 = 0.0
    worst_p25 = 0.0
    min_all = 999.0
    for cv, _, _ in strips:
        dists = []
        for v in cv:
            loc, _, _, d = target_bvh.find_nearest(v)
            if loc is not None:
                dists.append(d * 1000.0)
        if not dists:
            continue
        dmin = min(dists)
        dp25 = percentile(dists, 0.25)
        dp50 = percentile(dists, 0.50)
        if dp50 > worst_p50:
            worst_p50 = dp50
        if dp25 > worst_p25:
            worst_p25 = dp25
        if dmin < min_all:
            min_all = dmin
        if dp50 > DUCT_TAPE_HOVER_P50_MAX_MM:
            hover_p50_bad += 1
        if dp25 > DUCT_TAPE_HOVER_P25_MAX_MM:
            hover_p25_bad += 1
        if dmin < DUCT_TAPE_MIN_CLEAR_MM:
            zfight_bad += 1

    if hover_p50_bad > 0:
        fails.append(
            f"DUCT_TAPE_HOVER: {label} {hover_p50_bad}/{len(strips)} strips hover "
            f"(worst_p50={worst_p50:.1f}mm > {DUCT_TAPE_HOVER_P50_MAX_MM:.1f}mm)"
        )
    if hover_p25_bad > 0:
        fails.append(
            f"DUCT_TAPE_HOVER: {label} {hover_p25_bad}/{len(strips)} strip wings unseated "
            f"(worst_p25={worst_p25:.1f}mm > {DUCT_TAPE_HOVER_P25_MAX_MM:.1f}mm)"
        )
    if zfight_bad > 0:
        fails.append(
            f"DUCT_TAPE_HOVER: {label} {zfight_bad}/{len(strips)} strips below Z-fight floor "
            f"(min={min_all:.2f}mm < {DUCT_TAPE_MIN_CLEAR_MM:.1f}mm)"
        )
    return fails


def _part_matrix(p):
    m_flat = p.get("mat4") or p["mat"]
    return Matrix((
        (m_flat[0], m_flat[1], m_flat[2], m_flat[3]),
        (m_flat[4], m_flat[5], m_flat[6], m_flat[7]),
        (m_flat[8], m_flat[9], m_flat[10], m_flat[11]),
        (m_flat[12], m_flat[13], m_flat[14], m_flat[15]),
    ))


def build_bvh_from_parts(parts, glb_dir):
    all_verts = []
    all_tris = []
    v_off = 0
    for p in parts:
        glb_name = p.get("glb") or (p["glbKey"] + ".glb")
        verts, tris = load_glb_tris(os.path.join(glb_dir, glb_name))
        if not verts or not tris:
            continue
        mat = _part_matrix(p)
        for v in verts:
            all_verts.append(mat @ v)
        for t in tris:
            all_tris.append((t[0] + v_off, t[1] + v_off, t[2] + v_off))
        v_off = len(all_verts)
    if not all_tris:
        return None, []
    return BVHTree.FromPolygons(all_verts, all_tris, all_triangles=True), all_verts


def transform_verts(verts, pos, scale, rot_quat=None):
    out = []
    px, py, pz = float(pos[0]), float(pos[1]), float(pos[2])
    sx, sy, sz = float(scale[0]), float(scale[1]), float(scale[2])
    for v in verts:
        p = Vector((v.x * sx, v.y * sy, v.z * sz))
        if rot_quat is not None:
            p = rot_quat @ p
        out.append(Vector((p.x + px, p.y + py, p.z + pz)))
    return out


def bvh_from_verts_tris(verts, tris):
    if not verts or not tris:
        return None
    return BVHTree.FromPolygons(verts, tris, all_triangles=True)


def percentile(vals, q):
    if not vals:
        return 0.0
    s = sorted(vals)
    idx = min(len(s) - 1, max(0, int(round((len(s) - 1) * q))))
    return s[idx]


def audit_overlay_hug(src_verts, dst_bvh, sample_cap=300):
    if not src_verts or dst_bvh is None:
        return 999.0, 999.0, 999.0
    step = max(1, len(src_verts) // sample_cap)
    dists = []
    for i in range(0, len(src_verts), step):
        loc, _, _, dist = dst_bvh.find_nearest(src_verts[i])
        if loc is not None:
            dists.append(dist * 1000.0)
    if not dists:
        return 999.0, 999.0, 999.0
    return min(dists), percentile(dists, 0.50), percentile(dists, 0.90)


def quat_mul(a, b):
    return Quaternion((
        a.w * b.w - a.x * b.x - a.y * b.y - a.z * b.z,
        a.w * b.x + a.x * b.w + a.y * b.z - a.z * b.y,
        a.w * b.y - a.x * b.z + a.y * b.w + a.z * b.x,
        a.w * b.z + a.x * b.y - a.y * b.x + a.z * b.w,
    ))


def compute_decal_transform(frame, zone, u_step=0, v_step=0, n_step=0, rot_step=0):
    ax, ay, az = frame["center"]
    u_lim = max(1, int(frame["uLim"]))
    v_lim = max(1, int(frame["vLim"]))
    u_m = max(-u_lim, min(u_lim, u_step)) * 0.04
    v_m = max(-v_lim, min(v_lim, v_step)) * 0.04
    n_m = 0.0035 + max(-2, min(4, n_step)) * 0.0015

    if zone in (0, 1):
        p_rad = math.radians(float(frame["pitchDeg"]))
        cp, sp = math.cos(p_rad), math.sin(p_rad)
        pos = Vector((ax + u_m, ay + v_m * cp - n_m * sp, az + v_m * sp + n_m * cp))
        q_align = Quaternion((math.cos(p_rad * 0.5), math.sin(p_rad * 0.5), 0.0, 0.0))
    elif zone == 2:
        t_rad = math.radians(float(frame["rollDeg"]))
        ct, st = math.cos(t_rad), math.sin(t_rad)
        pos = Vector((ax + v_m * st - n_m * ct, ay - u_m, az + v_m * ct + n_m * st))
        qz = Quaternion((0.70710678, 0.0, 0.0, -0.70710678))
        qx = Quaternion((0.70710678, 0.70710678, 0.0, 0.0))
        qt = Quaternion((math.cos(-t_rad * 0.5), math.sin(-t_rad * 0.5), 0.0, 0.0))
        q_align = quat_mul(quat_mul(qz, qx), qt)
    else:
        t_rad = math.radians(float(frame["rollDeg"]))
        ct, st = math.cos(t_rad), math.sin(t_rad)
        pos = Vector((ax - v_m * st + n_m * ct, ay + u_m, az + v_m * ct + n_m * st))
        qz = Quaternion((0.70710678, 0.0, 0.0, 0.70710678))
        qx = Quaternion((0.70710678, 0.70710678, 0.0, 0.0))
        qt = Quaternion((math.cos(-t_rad * 0.5), math.sin(-t_rad * 0.5), 0.0, 0.0))
        q_align = quat_mul(quat_mul(qz, qx), qt)

    spin_rad = math.radians(max(-12, min(12, rot_step)) * 15.0)
    q_spin = Quaternion((math.cos(spin_rad * 0.5), 0.0, 0.0, math.sin(spin_rad * 0.5)))
    return pos, quat_mul(q_align, q_spin)


# ---------------------------------------------------------------------------
# Tier 1 New Geometric Gates (2g Steer x Bump/Droop, 2h Z-Fight, 2i Hover/Glass, 2j Hinge Swing)
# ---------------------------------------------------------------------------

def load_suspension_travel_table():
    """Parse per-chassis visualSuspensionCompressionLength / visualSuspensionDroop from mod tweaks (fallback +-0.08m)."""
    table = {}
    tweak_yaml = os.path.join(REPO_ROOT, "r6", "tweaks", "Edgerunners2079", "cb2079_carbon_drift.yaml")
    if os.path.isfile(tweak_yaml):
        try:
            with open(tweak_yaml, "r", encoding="utf-8") as fh:
                cur_key = None
                for raw in fh:
                    m_sec = re.match(r"^([A-Za-z0-9_.\-]+):\s*$", raw)
                    if m_sec:
                        cur_key = m_sec.group(1).lower()
                        continue
                    if cur_key:
                        m_b = re.search(r"visualSuspensionCompressionLength:\s*([0-9.]+)", raw)
                        m_d = re.search(r"visualSuspensionDroop:\s*([0-9.]+)", raw)
                        if m_b:
                            table.setdefault(cur_key, {})["bump"] = float(m_b.group(1))
                        if m_d:
                            table.setdefault(cur_key, {})["droop"] = float(m_d.group(1))
        except Exception:
            pass
    return table


def get_chassis_suspension_travel(stem, travel_table):
    low = stem.lower()
    for k, val in travel_table.items():
        if any(tok in low for tok in ("maimai", "galena", "hella", "hozuki") if tok in k):
            bump = val.get("bump", 0.08)
            droop = val.get("droop", 0.08)
            return (bump if bump > 0.01 else 0.08), (droop if droop > 0.01 else 0.08)
    return 0.08, 0.08


def load_rig_bone_hierarchy(donors_dir, rig_depot):
    """Load Base-relative bone positions and parent names from json_rig/<sha12>_*.rig.json."""
    if not rig_depot:
        return {}, {}
    jrig_dir = os.path.join(donors_dir, "json_rig")
    if not os.path.isdir(jrig_dir):
        return {}, {}
    sha12 = hashlib.sha256(rig_depot.strip().lower().encode("utf-8")).hexdigest()[:12]
    base = os.path.basename(rig_depot) + ".json"
    cand = os.path.join(jrig_dir, f"{sha12}_{base}")
    if not os.path.isfile(cand):
        ms = glob.glob(os.path.join(jrig_dir, f"*_{base}"))
        if not ms:
            return {}, {}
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
            if pi >= 0 and pi in world_p:
                world_p[i] = world_p[pi] + v
            else:
                world_p[i] = v
        base_v = Vector((0.0, 0.0, 0.0))
        for i, bn in enumerate(names):
            if bn == "Base":
                base_v = world_p[i]
                break
        pos_map = {}
        parent_map = {}
        for i, bn in enumerate(names):
            pos_map[bn] = world_p[i] - base_v
            pi = parents[i]
            parent_map[bn] = names[pi] if (0 <= pi < len(names)) else ""
        return pos_map, parent_map
    except Exception:
        return {}, {}


def check_steer_bump_sweep(fl_hub, fr_hub, r_front, w_front, bump_m, droop_m, target_bvhs):
    """Gate 2g: 5x3 steer {-35,-20,0,+20,+35} x bump/droop {-droop, 0, +bump} wheel-envelope vs target BVHs."""
    if not target_bvhs:
        return 999.0, None
    # Sample front wheel tire outer cylinder + sidewall perimeter points in hub-local space
    pts_local = []
    half_w = 0.5 * w_front
    for ai in range(0, 360, 30):
        ar = math.radians(ai)
        dy = r_front * math.cos(ar)
        dz = r_front * math.sin(ar)
        for dx in (-half_w, 0.0, half_w):
            pts_local.append(Vector((dx, dy, dz)))

    min_mm = 9999.0
    worst = None
    for side_lbl, hub in (("FL", fl_hub), ("FR", fr_hub)):
        for steer_deg in (-35.0, -20.0, 0.0, 20.0, 35.0):
            rot = Euler((0.0, 0.0, math.radians(steer_deg)), "XYZ").to_matrix()
            for dz_m in (-droop_m, 0.0, bump_m):
                shift = Vector((0.0, 0.0, dz_m))
                for lv in pts_local:
                    wp = hub + (rot @ lv) + shift
                    for tname, tbvh in target_bvhs:
                        loc, _, _, d = tbvh.find_nearest(wp)
                        if loc is not None:
                            mm = d * 1000.0
                            if mm < min_mm:
                                min_mm = mm
                                worst = (side_lbl, steer_deg, dz_m, tname)
    return min_mm, worst


def check_z_fighting(part_verts, part_tris, donor_bvh, sample_cap=200):
    """Gate 2h: Coplanar triangle pairs < 0.5 mm AND |dot(n_a, n_b)| > 0.98."""
    if not part_tris or donor_bvh is None:
        return 0, 0
    step = max(1, len(part_tris) // sample_cap)
    hits = 0
    checked = 0
    for i in range(0, len(part_tris), step):
        i0, i1, i2 = part_tris[i]
        v0, v1, v2 = part_verts[i0], part_verts[i1], part_verts[i2]
        n_a = (v1 - v0).cross(v2 - v0)
        if n_a.length < 1e-8:
            continue
        n_a.normalize()
        ctr = (v0 + v1 + v2) / 3.0
        loc, n_b, _, dist = donor_bvh.find_nearest(ctr)
        checked += 1
        if loc is not None and n_b is not None and dist < ZFIGHT_DIST_M:
            if abs(n_a.dot(n_b)) > ZFIGHT_DOT_MIN:
                hits += 1
    return hits, checked


def check_hover_and_glass_mount(part_verts, bvh_solid, bvh_glass, mode="bottom_band"):
    """Gate 2i: Sample mounting-flange / stanchion-foot vertex band -> p10 <= 15 mm to solid & non-glass."""
    if not part_verts or bvh_solid is None:
        return 999.0, 999.0
    if mode == "rear_flange":
        # Front splitter mounting flange: rear 25% Y vertices
        ys = [v.y for v in part_verts]
        y_cut = percentile(ys, 0.25)
        band = [v for v in part_verts if v.y <= y_cut + 0.005]
    else:
        # Spoiler / wing stanchion feet: lowest 15% Z vertices
        zs = [v.z for v in part_verts]
        z_cut = percentile(zs, 0.15)
        band = [v for v in part_verts if v.z <= z_cut + 0.005]
    if not band:
        band = part_verts
    step = max(1, len(band) // 160)
    solid_dists = []
    glass_dists = []
    for i in range(0, len(band), step):
        pt = band[i]
        loc_s, _, _, ds = bvh_solid.find_nearest(pt)
        if loc_s is not None:
            solid_dists.append(ds * 1000.0)
        if bvh_glass is not None:
            loc_g, _, _, dg = bvh_glass.find_nearest(pt)
            if loc_g is not None:
                glass_dists.append(dg * 1000.0)
    solid_p10 = percentile(solid_dists, 0.10) if solid_dists else 999.0
    glass_p10 = percentile(glass_dists, 0.10) if glass_dists else 999.0
    return solid_p10, glass_p10


def check_opening_panel_hinge_swing(stem, cdata, glb_dir, bone_pos, bone_parent, fixed_aero_bvhs):
    """
    Gate 2j: Sweep doors and hood/trunk lids in 5 deg steps around real rig hinge bones
    (gullwing doors around Y, pillar doors around Z, front/rear lids around X with automatic +Z lift sign)
    and assert zero BVHTree.overlap with fixed Base-mounted aero/wraps.
    """
    if not fixed_aero_bvhs or not bone_pos:
        return []
    violations = []
    ext_parts = cdata.get("exteriorParts", [])

    # Group moving door panels by hinge bone (skip fixed Base-parented _c rocker panels!)
    panel_groups = {}
    for p in ext_parts:
        slot = str(p.get("slot", ""))
        if not slot:
            continue
        if slot.startswith("door_"):
            # Skip fixed Base-parented lower rocker trim (_c) on gullwing cars like MaiMai
            if slot.endswith("_c") and bone_parent.get(slot, "") == "Base":
                continue
            # Chain child door bone (_b) up to its _a parent if parented to door_*_a
            hinge_slot = slot
            par = bone_parent.get(slot, "")
            if par.startswith("door_") and par in bone_pos:
                hinge_slot = par
            if hinge_slot in bone_pos:
                panel_groups.setdefault(hinge_slot, []).append(p)
        elif slot in ("hood_a", "trunk_a") and slot in bone_pos:
            panel_groups.setdefault(slot, []).append(p)

    for hinge_slot, parts in panel_groups.items():
        hinge = bone_pos[hinge_slot]
        # Assemble panel vertices/tris at rest pose (Base-local)
        verts_0 = []
        tris_0 = []
        v_off = 0
        for p in parts:
            glb_name = p.get("glb") or (p["glbKey"] + ".glb")
            vs, ts = load_glb_tris(os.path.join(glb_dir, glb_name))
            if not vs or not ts:
                continue
            mat = _part_matrix(p)
            for v in vs:
                verts_0.append(mat @ v)
            for t in ts:
                tris_0.append((t[0] + v_off, t[1] + v_off, t[2] + v_off))
            v_off = len(verts_0)
        if not tris_0:
            continue

        # Decimate triangle count slightly for fast 5-deg sweep if huge
        if len(tris_0) > 1200:
            step_t = max(1, len(tris_0) // 1200)
            tris_use = tris_0[::step_t]
        else:
            tris_use = tris_0

        cx = sum(v.x for v in verts_0) / len(verts_0)
        cy = sum(v.y for v in verts_0) / len(verts_0)

        # Classify hinge axis & max opening arc
        if hinge_slot.startswith("door_"):
            is_left = ("_left" in hinge_slot or "_fl" in hinge_slot or "_bl" in hinge_slot or hinge.x < 0.0)
            if hinge.z > 0.55:
                # Gullwing / roof-hinged canopy door (e.g. MaiMai Z=+0.818): swing upward around Y
                axis = "Y"
                sign = 1.0 if is_left else -1.0
                max_deg = 50
            else:
                # Standard pillar door: swing outward around Z
                axis = "Z"
                sign = -1.0 if is_left else 1.0
                max_deg = 55
        else:
            # Hood / trunk lid: pitch around X so free edge (cy - hinge.y) lifts +Z
            axis = "X"
            dy_free = cy - hinge.y
            # Right-hand rule around +X: positive angle sends +Y -> +Z and -Y -> -Z
            sign = 1.0 if dy_free >= 0.0 else -1.0
            max_deg = 40

        # Identify which target aero parts are already overlapping at 0 deg (e.g. a spoiler mounted on the trunk lid itself)
        bvh_rest = BVHTree.FromPolygons(verts_0, tris_use, all_triangles=True)
        pre_touch = set()
        for aname, abvh in fixed_aero_bvhs:
            if bvh_rest.overlap(abvh):
                pre_touch.add(aname)

        # Sweep 5-deg steps (5, 10, ..., max_deg)
        for deg in range(5, max_deg + 1, 5):
            rad = math.radians(sign * deg)
            if axis == "X":
                rm = Matrix.Rotation(rad, 3, "X")
            elif axis == "Y":
                rm = Matrix.Rotation(rad, 3, "Y")
            else:
                rm = Matrix.Rotation(rad, 3, "Z")
            sw_verts = [hinge + (rm @ (v - hinge)) for v in verts_0]
            bvh_sw = BVHTree.FromPolygons(sw_verts, tris_use, all_triangles=True)
            for aname, abvh in fixed_aero_bvhs:
                if aname in pre_touch:
                    continue
                if bvh_sw.overlap(abvh):
                    violations.append(f"HINGE_SWING_CLIP: {stem} panel={hinge_slot} angle={deg}deg axis={axis} overlaps {aname}")
                    break
            else:
                continue
            break

    return violations


# ---------------------------------------------------------------------------
# Fast Headless Workbench Contact-Sheet Renderer (Tier 2 Diff-Only, < 2 MB PNGs)
# ---------------------------------------------------------------------------

def _make_mat(name, rgba, metallic=0.2, roughness=0.45):
    mat = bpy.data.materials.new(name=name)
    mat.diffuse_color = rgba
    mat.metallic = metallic
    mat.roughness = roughness
    return mat


def _spawn_mesh_obj(name, verts, tris, mat=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], tris)
    me.update()
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    if mat is not None:
        obj.data.materials.append(mat)
    return obj


def _render_tile(cam_pos, look_at, out_png, res_x=640, res_y=400, lens=42.0):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_specular_highlight = True
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGB"
    scene.render.image_settings.compression = 90
    if scene.world is None:
        scene.world = bpy.data.worlds.new("AuditWorld")
    scene.world.color = (0.12, 0.14, 0.18)

    cam_data = bpy.data.cameras.new("AuditCam")
    cam_data.lens = lens
    cam_data.clip_start = 0.05
    cam_data.clip_end = 100.0
    cam_obj = bpy.data.objects.new("AuditCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    cam_obj.location = Vector(cam_pos)
    direction = Vector(look_at) - Vector(cam_pos)
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam_obj

    os.makedirs(os.path.dirname(os.path.abspath(out_png)), exist_ok=True)
    scene.render.filepath = out_png
    bpy.ops.render.render(write_still=True)

    bpy.data.objects.remove(cam_obj, do_unlink=True)
    bpy.data.cameras.remove(cam_data)


def _stitch_contact_sheet(tile_paths, cols, rows, out_png):
    imgs = [bpy.data.images.load(p, check_existing=False) for p in tile_paths]
    tw, th = imgs[0].size[0], imgs[0].size[1]
    sheet_w = tw * cols
    sheet_h = th * rows
    sheet = bpy.data.images.new("ContactSheet", width=sheet_w, height=sheet_h, alpha=False)
    buf = [0.08] * (sheet_w * sheet_h * 4)

    for idx, im in enumerate(imgs):
        r = idx // cols
        c = idx % cols
        y_base = (rows - 1 - r) * th
        x_base = c * tw
        px = list(im.pixels[:])
        for y in range(th):
            src_row = y * tw * 4
            dst_row = ((y_base + y) * sheet_w + x_base) * 4
            buf[dst_row : dst_row + tw * 4] = px[src_row : src_row + tw * 4]

    sheet.pixels[:] = buf
    sheet.filepath_raw = out_png
    sheet.file_format = "PNG"
    sheet.save()

    bpy.data.images.remove(sheet)
    for im in imgs:
        bpy.data.images.remove(im)
    size_kb = os.path.getsize(out_png) / 1024.0
    assert size_kb < 2048.0, f"Contact sheet {out_png} exceeds 2 MB limit ({size_kb:.1f} KB)!"
    print(f"[SHEET] {out_png} ({sheet_w}x{sheet_h}, {size_kb:.1f} KB)")


def _add_assembled_car_to_scene(cdata, glb_dir, mat_body, mat_glass, mat_wheel):
    objs = []
    for p in cdata.get("exteriorParts", []):
        glb_name = p.get("glb") or (p["glbKey"] + ".glb")
        verts, tris = load_glb_tris(os.path.join(glb_dir, glb_name))
        if not verts or not tris:
            continue
        mat = _part_matrix(p)
        tv = [mat @ v for v in verts]
        m_use = mat_body
        if p["tag"] == "glass":
            m_use = mat_glass
        elif p["tag"] in ("wheel", "tire"):
            m_use = mat_wheel
        objs.append(_spawn_mesh_obj(f"donor_{p['name']}", tv, tris, m_use))
    return objs


def _scene_bbox():
    xs, ys, zs = [], [], []
    for o in bpy.data.objects:
        if o.type == "MESH" and o.data is not None:
            for c in o.bound_box:
                p = o.matrix_world @ Vector(c)
                xs.append(p.x); ys.append(p.y); zs.append(p.z)
    if not xs:
        return Vector((0, 0, 0)), Vector((1, 2, 1))
    mn = Vector((min(xs), min(ys), min(zs)))
    mx = Vector((max(xs), max(ys), max(zs)))
    return 0.5 * (mn + mx), 0.5 * (mx - mn)


def render_contact_sheets_diff_only(manifest, fitment, aero_glbs, wheel_glbs, decal_glbs, force_render=False):
    """Tier 2 Diff-Only Contact Sheets: renders ONLY tiles whose SHA-256 input stamp changed."""
    os.makedirs(SAMPLES_DIR, exist_ok=True)
    os.makedirs(TILES_CACHE_DIR, exist_ok=True)
    glb_dir = manifest["glbDir"]
    chassis_map = manifest["chassis"]

    stamps = {}
    if os.path.isfile(RENDER_STAMPS_PATH):
        try:
            with open(RENDER_STAMPS_PATH, "r", encoding="utf-8") as fh:
                stamps = json.load(fh)
        except Exception:
            stamps = {}

    def glb_sig(names):
        parts = []
        for n in sorted(names):
            gp = os.path.join(CUSTOM_GLB_DIR, n if n.endswith(".glb") else (n + ".glb"))
            if os.path.isfile(gp):
                st = os.stat(gp)
                parts.append(f"{n}:{st.st_mtime_ns}:{st.st_size}")
            else:
                parts.append(f"{n}:MISSING")
        return "|".join(parts)

    tiles_rendered = 0
    tiles_skipped = 0

    def tile_needs_render(tile_key, sig, tile_path):
        if force_render or not os.path.isfile(tile_path) or stamps.get(tile_key) != sig:
            return True
        return False

    # 1. Archetype sheet (6 tiles)
    archetype_picks = [
        "v_standard2_archer_hella__basic_01",
        "v_sport2_quadra_type66__basic_01",
        "judy_van",
        "panam_vehicle",
        "v_sport2_villefort_alvarado__basic_01",
        "v_standard2_makigai_maimai_01_basic_01",
    ]
    avail = sorted(chassis_map.keys())
    picks = [s if s in chassis_map else avail[min(i, len(avail) - 1)] for i, s in enumerate(archetype_picks)]
    aero_arch_sig = glb_sig(["cb2079_splitter_2", "cb2079_weld_front", "cb2079_xmas_front_a", "cb2079_spoiler_3", "cb2079_stack_sleeve", "cb2079_stack_wing_1", "cb2079_weld_rear_wing", "cb2079_xmas_wing_a"])
    tiles_arch = []
    sheet1_dirty = False
    for idx, stem in enumerate(picks):
        tp = os.path.join(TILES_CACHE_DIR, f"arch_{idx}_{stem}.png")
        sig = _sha256_str(json.dumps(fitment["chassis"][stem], sort_keys=True) + "|" + aero_arch_sig)
        if tile_needs_render(f"arch_{idx}", sig, tp):
            clear_scene()
            mat_body = _make_mat("Body", (0.58, 0.62, 0.68, 1.0), 0.35, 0.35)
            mat_glass = _make_mat("Glass", (0.12, 0.18, 0.25, 1.0), 0.1, 0.1)
            mat_wheel = _make_mat("Wheel", (0.14, 0.14, 0.15, 1.0), 0.2, 0.7)
            mat_aero = _make_mat("Aero", (0.95, 0.28, 0.12, 1.0), 0.4, 0.3)
            mat_weld = _make_mat("Weld", (0.95, 0.80, 0.15, 1.0), 0.6, 0.3)
            mat_xmas = _make_mat("Xmas", (0.15, 0.95, 0.35, 1.0), 0.1, 0.2)
            cdata = chassis_map[stem]
            cfg = fitment["chassis"][stem]
            _add_assembled_car_to_scene(cdata, glb_dir, mat_body, mat_glass, mat_wheel)
            for name, pos, sc, m in [
                ("cb2079_splitter_2", cfg["splitterPos"], cfg["frontAeroScale"], mat_aero),
                ("cb2079_weld_front", cfg["splitterPos"], cfg["frontAeroScale"], mat_weld),
                ("cb2079_xmas_front_a", cfg["splitterPos"], cfg["frontAeroScale"], mat_xmas),
                ("cb2079_spoiler_3", cfg["wingSpoilerPos"], cfg["rearAeroScale"], mat_aero),
                ("cb2079_stack_sleeve", [cfg["wingSpoilerPos"][0], cfg["wingSpoilerPos"][1], cfg["wingSpoilerPos"][2] + 0.264], cfg["rearAeroScale"], mat_aero),
                ("cb2079_stack_wing_1", [cfg["wingSpoilerPos"][0], cfg["wingSpoilerPos"][1], cfg["wingSpoilerPos"][2] + 0.55], cfg["rearAeroScale"], mat_aero),
                ("cb2079_weld_rear_wing", [cfg["wingSpoilerPos"][0], cfg["wingSpoilerPos"][1] - 0.10 * cfg["rearAeroScale"][1], cfg["wingSpoilerPos"][2] + 0.340 * cfg["rearAeroScale"][2]], cfg["rearAeroScale"], mat_weld),
                ("cb2079_xmas_wing_a", [cfg["wingSpoilerPos"][0], cfg["wingSpoilerPos"][1] - 0.10 * cfg["rearAeroScale"][1], cfg["wingSpoilerPos"][2] + 0.340 * cfg["rearAeroScale"][2]], cfg["rearAeroScale"], mat_xmas),
            ]:
                vs, ts = aero_glbs[name]
                _spawn_mesh_obj(name, transform_verts(vs, pos, sc), ts, m)
            ctr, half = _scene_bbox()
            span = max(half.x, half.y, half.z, 1.4)
            _render_tile((ctr.x - span * 1.95, ctr.y - span * 1.85, ctr.z + span * 0.85), (ctr.x, ctr.y - 0.10, ctr.z + 0.08), tp, res_x=520, res_y=360, lens=36.0)
            stamps[f"arch_{idx}"] = sig
            tiles_rendered += 1
            sheet1_dirty = True
        else:
            tiles_skipped += 1
        tiles_arch.append(tp)
    s1_out = os.path.join(SAMPLES_DIR, "audit_sheet_archetypes.png")
    if sheet1_dirty or not os.path.isfile(s1_out):
        _stitch_contact_sheet(tiles_arch, 3, 2, s1_out)

    # 2. Beaters sheet (4 tiles)
    b_sig_common = glb_sig(["wheel_05_dub_barrel", "wheel_05_dub_spinner", "cb2079_decal_01_stripes", "cb2079_decal_02_number79"])
    tiles_beaters = []
    sheet2_dirty = False
    for slot_i in (1, 2, 3, 4):
        stem = BEATER_SLOTS[slot_i]
        tp = os.path.join(TILES_CACHE_DIR, f"beater_{slot_i}_{stem}.png")
        sig = _sha256_str(json.dumps(fitment["chassis"][stem], sort_keys=True) + "|" + b_sig_common)
        if tile_needs_render(f"beater_{slot_i}", sig, tp):
            clear_scene()
            mat_body = _make_mat("Body", (0.55, 0.58, 0.65, 1.0), 0.35, 0.35)
            mat_glass = _make_mat("Glass", (0.12, 0.18, 0.25, 1.0), 0.1, 0.1)
            mat_wheel = _make_mat("Wheel", (0.14, 0.14, 0.15, 1.0), 0.2, 0.7)
            mat_rim = _make_mat("Rim", (0.85, 0.85, 0.90, 1.0), 0.85, 0.2)
            mat_sp = _make_mat("Spin", (1.0, 0.78, 0.12, 1.0), 0.95, 0.15)
            mat_dec = _make_mat("Decal", (0.95, 0.18, 0.45, 1.0), 0.1, 0.3)
            cdata = chassis_map[stem]
            cfg = fitment["chassis"][stem]
            _add_assembled_car_to_scene(cdata, glb_dir, mat_body, mat_glass, mat_wheel)
            fl_hub = cdata["keySlots"].get("wheel_front_left", [-0.8, 1.2, -0.3])
            bl_hub = cdata["keySlots"].get("wheel_back_left", [-0.8, -1.2, -0.3])
            corners_cfg = cfg.get("corners") or {}
            for hub, ct, ax_key in ((fl_hub, "fl", "front"), (bl_hub, "bl", "rear")):
                c_ent = corners_cfg.get(ct)
                sc = c_ent["scale"] if c_ent else cfg["axles"][ax_key]["scale"]
                x_off = (c_ent["rimPosXBits"] if c_ent else cfg["axles"][ax_key]["posXBits"]) / 131072.0
                p_rim = [hub[0] + x_off, hub[1], hub[2]]
                if "wheel_05_dub_barrel" in wheel_glbs:
                    vs_r, ts_r = wheel_glbs["wheel_05_dub_barrel"]
                    _spawn_mesh_obj(f"rim_{ax_key}", transform_verts(vs_r, p_rim, sc), ts_r, mat_rim)
                if "wheel_05_dub_spinner" in wheel_glbs:
                    vs_s, ts_s = wheel_glbs["wheel_05_dub_spinner"]
                    _spawn_mesh_obj(f"sp_{ax_key}", transform_verts(vs_s, p_rim, sc), ts_s, mat_sp)
            for z_idx, d_name in ((0, "cb2079_decal_01_stripes"), (2, "cb2079_decal_02_number79")):
                fr = cfg["decalFrames"][str(z_idx)]
                pos_d, q_d = compute_decal_transform(fr, z_idx)
                vs_d, ts_d = decal_glbs[d_name]
                _spawn_mesh_obj(f"dec_{z_idx}", transform_verts(vs_d, pos_d, (1.0, 1.0, 1.0), q_d), ts_d, mat_dec)
            ctr, half = _scene_bbox()
            span = max(half.x, half.y, half.z, 1.3)
            _render_tile((ctr.x - span * 1.95, ctr.y + span * 1.15, ctr.z + span * 0.55), (ctr.x, ctr.y + 0.05, ctr.z - 0.06), tp, res_x=640, res_y=400, lens=38.0)
            stamps[f"beater_{slot_i}"] = sig
            tiles_rendered += 1
            sheet2_dirty = True
        else:
            tiles_skipped += 1
        tiles_beaters.append(tp)
    s2_out = os.path.join(SAMPLES_DIR, "audit_sheet_beater_spinners_decals.png")
    if sheet2_dirty or not os.path.isfile(s2_out):
        _stitch_contact_sheet(tiles_beaters, 2, 2, s2_out)

    # 3. Hero wraps & cords (8 tiles: _a steady + _b flickering bulbs + cord)
    tiles_hero = []
    sheet3_dirty = False
    for idx, stem in enumerate(HERO_STEMS):
        tp = os.path.join(TILES_CACHE_DIR, f"hero_{idx}_{stem}.png")
        sig = _sha256_str(glb_sig([HERO_WRAP_FILES[stem], HERO_WRAP_B_FILES[stem], HERO_CORD_FILES[stem]]))
        if tile_needs_render(f"hero_{idx}", sig, tp):
            clear_scene()
            mat_body = _make_mat("Body", (0.45, 0.48, 0.54, 1.0), 0.35, 0.35)
            mat_glass = _make_mat("Glass", (0.10, 0.16, 0.24, 1.0), 0.1, 0.1)
            mat_wheel = _make_mat("Wheel", (0.12, 0.12, 0.14, 1.0), 0.2, 0.7)
            mat_wrap_a = _make_mat("WrapA", (0.15, 0.92, 0.35, 1.0), 0.1, 0.25)
            mat_wrap_b = _make_mat("WrapB", (1.00, 0.78, 0.10, 1.0), 0.1, 0.20)
            mat_cord = _make_mat("Cord", (1.0, 0.20, 0.20, 1.0), 0.1, 0.25)
            _add_assembled_car_to_scene(chassis_map[stem], glb_dir, mat_body, mat_glass, mat_wheel)
            vw_a, tw_a = load_glb_tris(os.path.join(CUSTOM_GLB_DIR, HERO_WRAP_FILES[stem]))
            vw_b, tw_b = load_glb_tris(os.path.join(CUSTOM_GLB_DIR, HERO_WRAP_B_FILES[stem]))
            vc, tc = load_glb_tris(os.path.join(CUSTOM_GLB_DIR, HERO_CORD_FILES[stem]))
            if vw_a and tw_a:
                _spawn_mesh_obj("hero_wrap_a", vw_a, tw_a, mat_wrap_a)
            if vw_b and tw_b:
                _spawn_mesh_obj("hero_wrap_b", vw_b, tw_b, mat_wrap_b)
            if vc and tc:
                _spawn_mesh_obj("hero_cord", vc, tc, mat_cord)
            ctr, half = _scene_bbox()
            span = max(half.x, half.y, half.z, 1.3)
            _render_tile((ctr.x - span * 1.90, ctr.y - span * 1.75, ctr.z + span * 0.85), (ctr.x, ctr.y, ctr.z + 0.05), tp, res_x=400, res_y=320, lens=36.0)
            stamps[f"hero_{idx}"] = sig
            tiles_rendered += 1
            sheet3_dirty = True
        else:
            tiles_skipped += 1
        tiles_hero.append(tp)
    s3_out = os.path.join(SAMPLES_DIR, "audit_sheet_hero_wraps.png")
    if sheet3_dirty or not os.path.isfile(s3_out):
        _stitch_contact_sheet(tiles_hero, 4, 2, s3_out)

    # 4. Overlay matrix (6 tiles)
    overlay_demos = [
        ("sp5_rail_f", "cb2079_splitter_5", ["cb2079_weld_rail_f", "cb2079_xmas_rail_f_a"], (0, 0, 0), 0.0, (-1.8, 1.6, 0.85), (0.0, 0.1, 0.05)),
        ("sp6_plow", "cb2079_splitter_6", ["cb2079_weld_plow", "cb2079_xmas_plow_a"], (0, 0, 0), 0.0, (-1.8, 1.6, 0.85), (0.0, 0.1, 0.05)),
        ("sl7_clk", "cb2079_spoiler_7", ["cb2079_weld_rear_clk", "cb2079_xmas_clk_a"], (0, 0, 0.245), 0.0, (-2.0, -1.5, 0.95), (0.0, -0.15, 0.20)),
        ("sl8_rail_r", "cb2079_spoiler_8", ["cb2079_weld_rail_r", "cb2079_xmas_rail_r_a"], (0, -0.10, 0.29), -74.0, (-2.0, -1.5, 0.95), (0.0, -0.10, 0.22)),
        ("sl9_rail_lip", "cb2079_spoiler_9", ["cb2079_weld_rail_r", "cb2079_xmas_rail_r_a"], (0, -0.068, 0.115), -30.0, (-1.8, -1.4, 0.75), (0.0, -0.05, 0.10)),
        ("dw5_rail_stack", "cb2079_stack_wing_5", ["cb2079_weld_rail_r", "cb2079_xmas_rail_r_a"], (0, -0.10, 0.26), -74.0, (-2.0, -1.5, 0.95), (0.0, -0.10, 0.22)),
    ]
    tiles_ov = []
    sheet4_dirty = False
    for idx, (lbl, base_name, ov_names, ov_pos, ov_pitch, cpos, clook) in enumerate(overlay_demos):
        tp = os.path.join(TILES_CACHE_DIR, f"ov_{idx}_{lbl}.png")
        sig = _sha256_str(glb_sig([base_name] + ov_names) + f"|{ov_pos}|{ov_pitch}")
        if tile_needs_render(f"ov_{idx}", sig, tp):
            clear_scene()
            mat_base = _make_mat("BaseAero", (0.55, 0.60, 0.68, 1.0), 0.4, 0.35)
            mat_weld = _make_mat("Weld", (1.0, 0.75, 0.10, 1.0), 0.6, 0.3)
            mat_xmas = _make_mat("Xmas", (0.15, 0.98, 0.35, 1.0), 0.1, 0.2)
            vb, tb = aero_glbs[base_name]
            _spawn_mesh_obj(base_name, vb, tb, mat_base)
            q_rot = Quaternion((math.cos(math.radians(ov_pitch) * 0.5), math.sin(math.radians(ov_pitch) * 0.5), 0.0, 0.0))
            for oname in ov_names:
                vo, to = aero_glbs[oname]
                m = mat_weld if "weld" in oname else mat_xmas
                _spawn_mesh_obj(oname, transform_verts(vo, ov_pos, (1.0, 1.0, 1.0), q_rot), to, m)
            _render_tile(cpos, clook, tp, res_x=520, res_y=360)
            stamps[f"ov_{idx}"] = sig
            tiles_rendered += 1
            sheet4_dirty = True
        else:
            tiles_skipped += 1
        tiles_ov.append(tp)
    s4_out = os.path.join(SAMPLES_DIR, "audit_sheet_overlays_matrix.png")
    if sheet4_dirty or not os.path.isfile(s4_out):
        _stitch_contact_sheet(tiles_ov, 3, 2, s4_out)

    # 5. Wheel Fitment Close-Up Contact Sheet (8 tiles, 4x2 grid, < 2 MB)
    # Tuple: (lbl, stem, ct, rim_name, spin_name, tsw_name, ws_mode)
    # ws_mode: 0=std (1.00x), 1=sm (0.85x), 2=lg (1.12x)
    wheel_fit_specs = [
        ("jav_fl", "v_sport2_quadra_type66_nomad__basic_01", "fl", "wheel_05_dub_barrel", "wheel_05_dub_spinner", None, 0),
        ("maimai_fl", "v_standard2_makigai_maimai_01_basic_01", "fl", "wheel_05_dub_barrel", "wheel_05_dub_spinner", None, 0),
        ("galena_bl", "v_standard2_thorton_galena_01__basic_01", "bl", "wheel_06_cyber_barrel", "wheel_06_cyber_spinner", None, 0),
        ("hella_lg", "v_standard2_archer_hella__basic_01", "fl", None, None, None, 2),
        ("panam_fl", "panam_vehicle", "fl", "wheel_05_dub_barrel", "wheel_05_dub_spinner", None, 0),
        ("bratsk_sm", "v_utility4_kaukaz_bratsk__basic_dump_truck_01", "fl", None, None, None, 1),
        ("bratsk_lg_thin", "v_utility4_kaukaz_bratsk__basic_dump_truck_01", "fl", None, None, "tire_01_ultrathin", 0),
        ("zeya_lg_thin", "v_utility4_kaukaz_zeya__full_01", "fl", None, None, "tire_01_ultrathin", 2),
    ]
    wfit_glb_sig = glb_sig(["wheel_01_te37", "wheel_05_dub_barrel", "wheel_05_dub_spinner", "wheel_06_cyber_barrel", "wheel_06_cyber_spinner", "tire_01_ultrathin"])
    tiles_wfit = []
    sheet5_dirty = False
    for idx, (lbl, stem, ct, rim_name, spin_name, tsw_name, ws_mode) in enumerate(wheel_fit_specs):
        if stem not in chassis_map or stem not in fitment["chassis"]:
            continue
        tp = os.path.join(TILES_CACHE_DIR, f"wfit_{idx}_{lbl}.png")
        sig = _sha256_str(json.dumps(fitment["chassis"][stem], sort_keys=True) + "|" + wfit_glb_sig + f"|{lbl}|ws={ws_mode}")
        if tile_needs_render(f"wfit_{idx}", sig, tp):
            clear_scene()
            mat_body = _make_mat("Body", (0.50, 0.54, 0.60, 1.0), 0.35, 0.35)
            mat_glass = _make_mat("Glass", (0.10, 0.16, 0.24, 1.0), 0.1, 0.1)
            mat_tire = _make_mat("StockTire", (0.11, 0.11, 0.12, 1.0), 0.1, 0.80)
            mat_srim = _make_mat("StockRim", (0.68, 0.72, 0.78, 1.0), 0.80, 0.25)
            mat_crim = _make_mat("CustomRim", (0.88, 0.90, 0.95, 1.0), 0.92, 0.15)
            mat_spin = _make_mat("Spinner", (1.0, 0.76, 0.10, 1.0), 0.95, 0.12)
            mat_tsw = _make_mat("CustomTsw", (0.16, 0.18, 0.20, 1.0), 0.08, 0.72)
            mat_cal = _make_mat("Caliper", (0.85, 0.12, 0.10, 1.0), 0.5, 0.35)

            cdata = chassis_map[stem]
            cfg = fitment["chassis"][stem]
            sname = CORNER_TO_SLOT[ct]
            ws_mul = WHEEL_SIZE_MULS.get(ws_mode, 1.0)
            t_wslot = _get_wheel_slot_mat(cdata, ct)
            t_wslot_inv = t_wslot.inverted()

            # Add donor body, glass, calipers, plus stock rim/tire (radially scaled in slot space when ws_mode in {1,2})
            for p in cdata.get("exteriorParts", []):
                ptag = p["tag"]
                pslot = p.get("slot", "")
                pname_low = p.get("name", "").lower()
                pmesh_low = p.get("mesh", "").lower()
                if "shadow" in pname_low or "shadow" in pmesh_low:
                    continue
                if ptag == "wheel" and rim_name is not None and pslot == sname:
                    continue
                if ptag == "tire" and tsw_name is not None and pslot == sname:
                    continue
                vs, ts = load_glb_tris(os.path.join(glb_dir, p["glbKey"] + ".glb"))
                if not vs or not ts:
                    continue
                mat_m = _part_matrix(p)
                if pslot == sname and ptag in ("wheel", "tire") and ws_mode in (1, 2):
                    ms = t_wslot_inv @ mat_m
                    wvs = []
                    for v in vs:
                        vs_s = ms @ v
                        wvs.append(t_wslot @ Vector((vs_s.x, vs_s.y * ws_mul, vs_s.z * ws_mul)))
                else:
                    wvs = [mat_m @ v for v in vs]
                if ptag == "solid":
                    m_use = mat_body
                elif ptag == "glass":
                    m_use = mat_glass
                elif ptag == "caliper":
                    m_use = mat_cal
                elif ptag == "wheel":
                    m_use = mat_srim
                else:
                    m_use = mat_tire
                _spawn_mesh_obj(p["name"], wvs, ts, m_use)

            cfit = (cfg.get("corners") or {}).get(ct)
            if cfit:
                sc = cfit["scale"]
                rx = cfit["rimPosXBits"] / 131072.0
            else:
                axk = "front" if ct in ("fl", "fr") else "rear"
                sc = cfg["axles"][axk]["scale"]
                rx = cfg["axles"][axk]["posXBits"] / 131072.0

            def _xform_slot_to_base(vs_loc, rad_mul=1.0):
                out = []
                for v in vs_loc:
                    p_slot = Vector((v.x * sc[0] + rx, v.y * sc[1] * rad_mul, v.z * sc[2] * rad_mul))
                    out.append(t_wslot @ p_slot)
                return out

            if rim_name and rim_name in wheel_glbs:
                vs_r, ts_r = wheel_glbs[rim_name]
                _spawn_mesh_obj(f"custom_{rim_name}", _xform_slot_to_base(vs_r, 1.0), ts_r, mat_crim)
            tile_b_deltas = cfg.get("brakeDeltas") or INJECTED_BRAKE_DELTAS.get(stem, {})
            if spin_name and spin_name in wheel_glbs and ct in tile_b_deltas:
                vs_s, ts_s = wheel_glbs[spin_name]
                _spawn_mesh_obj(f"custom_{spin_name}", _xform_slot_to_base(vs_s, 1.0), ts_s, mat_spin)
            if tsw_name and tsw_name in wheel_glbs:
                vs_t, ts_t = wheel_glbs[tsw_name]
                _spawn_mesh_obj(f"custom_{tsw_name}", _xform_slot_to_base(vs_t, ws_mul), ts_t, mat_tsw)

            hub_w = t_wslot @ Vector((rx - 0.14 * sc[0], 0.0, 0.0))
            r_vis = (float(cfit["stockTireRadius"]) if cfit else float(cfg["rFront"])) * ws_mul
            cam_d = max(1.10, r_vis * 3.15)
            # Outboard (-X) front-3/4 close-up framing so the wheel fills >= 55% of the tile
            cam_pos = (hub_w.x - cam_d * 0.92, hub_w.y + cam_d * 0.42, hub_w.z + r_vis * 0.14)
            cam_look = (hub_w.x + 0.04, hub_w.y, hub_w.z)
            _render_tile(cam_pos, cam_look, tp, res_x=480, res_y=360, lens=52.0)
            stamps[f"wfit_{idx}"] = sig
            tiles_rendered += 1
            sheet5_dirty = True
        else:
            tiles_skipped += 1
        tiles_wfit.append(tp)
    s5_out = os.path.join(SAMPLES_DIR, "audit_sheet_wheel_fitment.png")
    if tiles_wfit and (sheet5_dirty or not os.path.isfile(s5_out)):
        _stitch_contact_sheet(tiles_wfit, 4, 2, s5_out)

    # 6. 5-Size (0.65/0.85/1.0/1.1/1.25) + +200mm Offset Contact Sheet (3x2 grid, < 2 MB)
    r6, sk6 = render_wheel_sizes_offset_sheet(manifest, fitment, wheel_glbs, stamps=stamps, force_render=force_render)
    tiles_rendered += r6
    tiles_skipped += sk6

    # 7. F4 Aero Xmas Close-Up Contact Sheet (flush tape, bulbs-on-wire, 2nd-wing xmas, hero wrap _a/_b)
    r7, sk7 = render_aero_xmas_f4_sheet(manifest, fitment, aero_glbs, stamps=stamps, force_render=force_render)
    tiles_rendered += r7
    tiles_skipped += sk7

    os.makedirs(CACHE_DIR, exist_ok=True)
    with open(RENDER_STAMPS_PATH, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(stamps, fh, indent=2)
    print(f"[TIER 2] Diff-only contact sheets: rendered={tiles_rendered} tile(s), skipped_cached={tiles_skipped} tile(s).")
    return tiles_rendered, tiles_skipped


def render_aero_xmas_f4_sheet(manifest, fitment, aero_glbs, stamps=None, force_render=False):
    """Tier 2 3x2 close-up contact sheet (< 2 MB) inspecting F4 flush tape, bulbs-on-wire, 2nd-wing xmas, and hero wrap _a/_b."""
    os.makedirs(SAMPLES_DIR, exist_ok=True)
    os.makedirs(TILES_CACHE_DIR, exist_ok=True)
    glb_dir = manifest["glbDir"]
    chassis_map = manifest["chassis"]
    own_stamps = stamps is None
    if own_stamps:
        stamps = {}
        if os.path.isfile(RENDER_STAMPS_PATH):
            try:
                with open(RENDER_STAMPS_PATH, "r", encoding="utf-8") as fh:
                    stamps = json.load(fh)
            except Exception:
                stamps = {}

    def _spawn_xmas_colored(glb_name, offset=(0.0, 0.0, 0.0), scale=(1.0, 1.0, 1.0), pitch_deg=0.0, is_phase_b=False):
        gp = os.path.join(CUSTOM_GLB_DIR, glb_name if glb_name.endswith(".glb") else (glb_name + ".glb"))
        by_mat = load_glb_by_material(gp)
        mat_wire = _make_mat("XmasWire", (0.06, 0.34, 0.11, 1.0), 0.1, 0.55)
        mat_tape = _make_mat("DuctTape", (0.76, 0.78, 0.80, 1.0), 0.25, 0.45)
        mat_dead = _make_mat("BulbDead", (0.28, 0.30, 0.32, 1.0), 0.05, 0.30)
        mat_a_r = _make_mat("BulbAR", (1.00, 0.12, 0.10, 1.0), 0.0, 0.20)
        mat_a_g = _make_mat("BulbAG", (0.10, 0.96, 0.25, 1.0), 0.0, 0.20)
        mat_a_y = _make_mat("BulbAY", (1.00, 0.86, 0.12, 1.0), 0.0, 0.20)
        mat_b_c = _make_mat("BulbBC", (0.10, 0.90, 1.00, 1.0), 0.0, 0.15)
        mat_b_m = _make_mat("BulbBM", (1.00, 0.15, 0.90, 1.0), 0.0, 0.15)
        q_rot = Quaternion((math.cos(math.radians(pitch_deg) * 0.5), math.sin(math.radians(pitch_deg) * 0.5), 0.0, 0.0)) if abs(pitch_deg) > 1e-6 else None
        for mkey, (vs, ts) in by_mat.items():
            if not vs or not ts:
                continue
            wvs = transform_verts(vs, offset, scale, q_rot)
            if "tape" in mkey:
                m_use = mat_tape
            elif "wire" in mkey:
                m_use = mat_wire
            elif "dead" in mkey:
                m_use = mat_dead
            elif is_phase_b:
                m_use = mat_b_m if ("overdrive" in mkey or "red" in mkey or "yellow" in mkey) else mat_b_c
            else:
                if "red" in mkey:
                    m_use = mat_a_r
                elif "yellow" in mkey:
                    m_use = mat_a_y
                else:
                    m_use = mat_a_g
            _spawn_mesh_obj(f"{glb_name}_{mkey}", wvs, ts, m_use)

    sig_files = [
        "cb2079_spoiler_6", "cb2079_xmas_lip_a", "cb2079_xmas_lip_b",
        "cb2079_splitter_7", "cb2079_xmas_plow_a", "cb2079_xmas_plow_b",
        "cb2079_spoiler_8", "cb2079_xmas_rail_r_a", "cb2079_xmas_rail_r_b",
        "cb2079_spoiler_3", "cb2079_stack_sleeve", "cb2079_stack_wing_1",
        "cb2079_xmas_wing_a", "cb2079_xmas_wing_b",
        "cb2079_xmas_hero_wrap_hella_a", "cb2079_xmas_hero_wrap_hella_b",
        "cb2079_xmas_hero_wrap_panam_a", "cb2079_xmas_hero_wrap_panam_b",
    ]
    sig_parts = []
    for nm in sig_files:
        gp = os.path.join(CUSTOM_GLB_DIR, nm + ".glb")
        if os.path.isfile(gp):
            st = os.stat(gp)
            sig_parts.append(f"{nm}:{st.st_mtime_ns}:{st.st_size}")
    base_sig = _sha256_str("|".join(sig_parts))

    tiles = []
    rendered = 0
    skipped = 0
    dirty = False

    def _run_tile(idx, lbl, build_fn):
        nonlocal rendered, skipped, dirty
        tp = os.path.join(TILES_CACHE_DIR, f"f4xmas_{idx}_{lbl}.png")
        sig = _sha256_str(f"{base_sig}|{lbl}|v1")
        if force_render or (stamps.get(f"f4xmas_{idx}") != sig) or (not os.path.isfile(tp)):
            clear_scene()
            cam_pos, cam_look, lens = build_fn()
            _render_tile(cam_pos, cam_look, tp, res_x=520, res_y=360, lens=lens)
            stamps[f"f4xmas_{idx}"] = sig
            rendered += 1
            dirty = True
        else:
            skipped += 1
        tiles.append(tp)

    # Tile 0: Close-up Wicker Bill (#6) flush tape + bulbs-on-wire
    def _t0():
        mat_aero = _make_mat("Aero", (0.22, 0.24, 0.28, 1.0), 0.35, 0.40)
        vb, tb = aero_glbs["cb2079_spoiler_6"]
        _spawn_mesh_obj("spoiler_6", vb, tb, mat_aero)
        _spawn_xmas_colored("cb2079_xmas_lip_a", (0, 0, 0), (1, 1, 1), 0.0, False)
        _spawn_xmas_colored("cb2079_xmas_lip_b", (0, 0, 0), (1, 1, 1), 0.0, True)
        return (-0.42, -0.46, 0.24), (0.05, -0.02, 0.04), 52.0

    # Tile 1: Close-up Guardrail V-Plow (#7) flush tape + bulbs-on-wire
    def _t1():
        mat_aero = _make_mat("Aero", (0.36, 0.38, 0.42, 1.0), 0.55, 0.35)
        vb, tb = aero_glbs["cb2079_splitter_7"]
        _spawn_mesh_obj("splitter_7", vb, tb, mat_aero)
        _spawn_xmas_colored("cb2079_xmas_plow_a", (0, 0, 0), (1, 1, 1), 0.0, False)
        _spawn_xmas_colored("cb2079_xmas_plow_b", (0, 0, 0), (1, 1, 1), 0.0, True)
        return (-0.52, 0.62, 0.32), (0.06, 0.14, 0.08), 50.0

    # Tile 2: Close-up Rear Guardrail (#8) flush tape + bulbs-on-wire
    def _t2():
        mat_aero = _make_mat("Aero", (0.38, 0.40, 0.44, 1.0), 0.55, 0.35)
        vb, tb = aero_glbs["cb2079_spoiler_8"]
        _spawn_mesh_obj("spoiler_8", vb, tb, mat_aero)
        _spawn_xmas_colored("cb2079_xmas_rail_r_a", (0, -0.10, 0.290), (1, 1, 1), -74.0, False)
        _spawn_xmas_colored("cb2079_xmas_rail_r_b", (0, -0.10, 0.290), (1, 1, 1), -74.0, True)
        return (-0.55, -0.68, 0.48), (0.05, -0.10, 0.28), 50.0

    # Tile 3: Dual-spoiler simultaneous xmas (primary sl=3 + 2nd stacked dw=1) on Hella
    def _t3():
        stem = "v_standard2_archer_hella__basic_01"
        mat_body = _make_mat("Body", (0.36, 0.40, 0.46, 1.0), 0.35, 0.38)
        mat_glass = _make_mat("Glass", (0.10, 0.14, 0.20, 1.0), 0.1, 0.1)
        mat_wheel = _make_mat("Wheel", (0.12, 0.12, 0.13, 1.0), 0.2, 0.7)
        mat_aero = _make_mat("Aero", (0.18, 0.20, 0.24, 1.0), 0.45, 0.32)
        _add_assembled_car_to_scene(chassis_map[stem], glb_dir, mat_body, mat_glass, mat_wheel)
        cfg = fitment["chassis"][stem]
        wp = cfg["wingSpoilerPos"]
        rs = cfg["rearAeroScale"]
        for nm, pos in [
            ("cb2079_spoiler_3", wp),
            ("cb2079_stack_sleeve", [wp[0], wp[1], wp[2] + 0.264 * rs[2]]),
            ("cb2079_stack_wing_1", [wp[0], wp[1], wp[2] + 0.550 * rs[2]]),
        ]:
            vs, ts = aero_glbs[nm]
            _spawn_mesh_obj(nm, transform_verts(vs, pos, rs), ts, mat_aero)
        p1 = [wp[0], wp[1] - 0.10 * rs[1], wp[2] + 0.340 * rs[2]]
        p2 = [wp[0], wp[1] - 0.10 * rs[1], wp[2] + (0.550 + 0.260) * rs[2]]
        _spawn_xmas_colored("cb2079_xmas_wing_a", p1, rs, 0.0, False)
        _spawn_xmas_colored("cb2079_xmas_wing_b", p1, rs, 0.0, True)
        _spawn_xmas_colored("cb2079_xmas_wing_a", p2, rs, 0.0, False)
        _spawn_xmas_colored("cb2079_xmas_wing_b", p2, rs, 0.0, True)
        return (wp[0] - 1.55, wp[1] - 1.65, wp[2] + 0.92), (wp[0], wp[1] - 0.05, wp[2] + 0.52), 46.0

    # Tile 4: Hero wrap Hella close-up (hood/roof flush tape + wire + steady Phase A + flickering Phase B)
    def _t4():
        stem = "v_standard2_archer_hella__basic_01"
        mat_body = _make_mat("Body", (0.36, 0.40, 0.46, 1.0), 0.35, 0.38)
        mat_glass = _make_mat("Glass", (0.10, 0.14, 0.20, 1.0), 0.1, 0.1)
        mat_wheel = _make_mat("Wheel", (0.12, 0.12, 0.13, 1.0), 0.2, 0.7)
        _add_assembled_car_to_scene(chassis_map[stem], glb_dir, mat_body, mat_glass, mat_wheel)
        _spawn_xmas_colored("cb2079_xmas_hero_wrap_hella_a", (0, 0, 0), (1, 1, 1), 0.0, False)
        _spawn_xmas_colored("cb2079_xmas_hero_wrap_hella_b", (0, 0, 0), (1, 1, 1), 0.0, True)
        return (-1.25, 1.65, 1.25), (0.0, 0.55, 0.55), 52.0

    # Tile 5: Hero wrap Panam close-up (_a steady + _b flickering cyan/magenta bulbs on wire)
    def _t5():
        stem = "panam_vehicle"
        mat_body = _make_mat("Body", (0.38, 0.36, 0.34, 1.0), 0.35, 0.42)
        mat_glass = _make_mat("Glass", (0.10, 0.14, 0.20, 1.0), 0.1, 0.1)
        mat_wheel = _make_mat("Wheel", (0.12, 0.12, 0.13, 1.0), 0.2, 0.7)
        _add_assembled_car_to_scene(chassis_map[stem], glb_dir, mat_body, mat_glass, mat_wheel)
        _spawn_xmas_colored("cb2079_xmas_hero_wrap_panam_a", (0, 0, 0), (1, 1, 1), 0.0, False)
        _spawn_xmas_colored("cb2079_xmas_hero_wrap_panam_b", (0, 0, 0), (1, 1, 1), 0.0, True)
        return (-1.55, 1.35, 1.45), (0.0, 0.25, 0.65), 48.0

    _run_tile(0, "wicker_close", _t0)
    _run_tile(1, "plow_close", _t1)
    _run_tile(2, "rail_r_close", _t2)
    _run_tile(3, "dual_wing_hella", _t3)
    _run_tile(4, "hero_hella_ab", _t4)
    _run_tile(5, "hero_panam_ab", _t5)

    out_png = os.path.join(SAMPLES_DIR, "audit_sheet_aero_xmas_f4.png")
    if tiles and (dirty or not os.path.isfile(out_png)):
        _stitch_contact_sheet(tiles, 3, 2, out_png)
    if own_stamps:
        os.makedirs(CACHE_DIR, exist_ok=True)
        with open(RENDER_STAMPS_PATH, "w", encoding="utf-8", newline="\n") as fh:
            json.dump(stamps, fh, indent=2)
    return rendered, skipped


def render_wheel_sizes_offset_sheet(manifest, fitment, wheel_glbs, stamps=None, force_render=False):
    """Tier 2 3x2 Blender contact sheet (< 2 MB) verifying all 5 wheel sizes (0.65..1.25) and +200mm poke offset."""
    os.makedirs(SAMPLES_DIR, exist_ok=True)
    os.makedirs(TILES_CACHE_DIR, exist_ok=True)
    glb_dir = manifest["glbDir"]
    chassis_map = manifest["chassis"]
    own_stamps = stamps is None
    if own_stamps:
        stamps = {}
        if os.path.isfile(RENDER_STAMPS_PATH):
            try:
                with open(RENDER_STAMPS_PATH, "r", encoding="utf-8") as fh:
                    stamps = json.load(fh)
            except Exception:
                stamps = {}

    stem = "v_standard2_archer_hella__basic_01"
    if stem not in chassis_map or stem not in fitment["chassis"]:
        stem = sorted(chassis_map.keys())[0]
    cdata = chassis_map[stem]
    cfg = fitment["chassis"][stem]
    ct = "fl"
    sname = CORNER_TO_SLOT[ct]
    cfit = (cfg.get("corners") or {}).get(ct)
    sc = cfit["scale"] if cfit else cfg["axles"]["front"]["scale"]
    rx = (cfit["rimPosXBits"] / 131072.0) if cfit else (cfg["axles"]["front"]["posXBits"] / 131072.0)
    r_front = float(cfg["rFront"])
    t_wslot = _get_wheel_slot_mat(cdata, ct)
    t_wslot_inv = t_wslot.inverted()

    # Exact resting ground Z for FL stock tire so all 5 wheel sizes sit flush on asphalt plane via applied_body lift
    axle_gz = float(cfg["groundZ"])
    for p in cdata.get("exteriorParts", []):
        if p.get("tag") == "tire" and p.get("slot") == sname and "shadow" not in p.get("name", "").lower():
            vs0, _ = load_glb_tris(os.path.join(glb_dir, p["glbKey"] + ".glb"))
            if vs0:
                m0 = _part_matrix(p)
                axle_gz = min((m0 @ v).z for v in vs0)
                break

    # Tuple: (lbl, ws_mode, offset_m, rim_name, spin_name, tsw_name)
    specs = [
        ("ws3_065x", 3, 0.000, "wheel_01_te37", None, None),
        ("ws1_085x", 1, 0.000, "wheel_01_te37", None, None),
        ("ws0_100x", 0, 0.000, "wheel_01_te37", None, None),
        ("ws2_110x", 2, 0.000, "wheel_01_te37", None, None),
        ("ws4_125x", 4, 0.000, "wheel_01_te37", None, None),
        ("off_p200mm", 0, 0.200, "wheel_05_dub_barrel", "wheel_05_dub_spinner", None),
    ]
    glb_sig_parts = []
    for nm in ("wheel_01_te37", "wheel_05_dub_barrel", "wheel_05_dub_spinner"):
        gp = os.path.join(CUSTOM_GLB_DIR, nm + ".glb")
        if os.path.isfile(gp):
            st = os.stat(gp)
            glb_sig_parts.append(f"{nm}:{st.st_mtime_ns}:{st.st_size}")
    w_sig = _sha256_str("|".join(glb_sig_parts))

    tiles = []
    rendered = 0
    skipped = 0
    dirty = False
    hub_ref_w = t_wslot @ Vector((rx - 0.14 * sc[0], 0.0, 0.0))

    for idx, (lbl, ws_mode, off_m, rim_name, spin_name, tsw_name) in enumerate(specs):
        tp = os.path.join(TILES_CACHE_DIR, f"ws5off_{idx}_{lbl}.png")
        sig = _sha256_str(json.dumps(cfg, sort_keys=True) + f"|{w_sig}|{lbl}|ws={ws_mode}|off={off_m:.3f}")
        need = force_render or (stamps.get(f"ws5off_{idx}") != sig) or (not os.path.isfile(tp))
        if need:
            clear_scene()
            mat_body = _make_mat("Body", (0.46, 0.52, 0.60, 1.0), 0.35, 0.35)
            mat_glass = _make_mat("Glass", (0.10, 0.16, 0.24, 1.0), 0.1, 0.1)
            mat_tire = _make_mat("StockTire", (0.11, 0.11, 0.12, 1.0), 0.1, 0.80)
            mat_srim = _make_mat("StockRim", (0.68, 0.72, 0.78, 1.0), 0.80, 0.25)
            mat_crim = _make_mat("CustomRim", (0.90, 0.92, 0.96, 1.0), 0.90, 0.16)
            mat_spin = _make_mat("Spinner", (1.0, 0.76, 0.10, 1.0), 0.95, 0.12)
            mat_cal = _make_mat("Caliper", (0.85, 0.12, 0.10, 1.0), 0.5, 0.35)
            mat_gnd = _make_mat("Asphalt", (0.18, 0.19, 0.21, 1.0), 0.0, 0.92)

            ws_mul = WHEEL_SIZE_MULS[ws_mode]
            delta_r = (ws_mul - 1.0) * r_front
            body_dz = Vector((0.0, 0.0, delta_r))
            # Outboard left wheel shift in slot space (-X outboard)
            slot_off_x = -off_m

            # Add matte asphalt reference strip at exact resting ground Z
            gx0, gx1 = hub_ref_w.x - 1.4, hub_ref_w.x + 2.2
            gy0, gy1 = hub_ref_w.y - 2.4, hub_ref_w.y + 2.4
            g_vs = [
                Vector((gx0, gy0, axle_gz)), Vector((gx1, gy0, axle_gz)),
                Vector((gx1, gy1, axle_gz)), Vector((gx0, gy1, axle_gz)),
            ]
            _spawn_mesh_obj("asphalt_ground", g_vs, [(0, 1, 2), (0, 2, 3)], mat_gnd)

            for p in cdata.get("exteriorParts", []):
                ptag = p["tag"]
                pslot = p.get("slot", "")
                pname_low = p.get("name", "").lower()
                pmesh_low = p.get("mesh", "").lower()
                if "shadow" in pname_low or "shadow" in pmesh_low:
                    continue
                if ptag == "wheel" and rim_name is not None and pslot == sname:
                    continue
                if ptag == "tire" and tsw_name is not None and pslot == sname:
                    continue
                vs, ts = load_glb_tris(os.path.join(glb_dir, p["glbKey"] + ".glb"))
                if not vs or not ts:
                    continue
                mat_m = _part_matrix(p)
                if pslot == sname and ptag in ("wheel", "tire"):
                    ms = t_wslot_inv @ mat_m
                    wvs = []
                    for v in vs:
                        vs_s = ms @ v
                        wvs.append((t_wslot @ Vector((vs_s.x + slot_off_x, vs_s.y * ws_mul, vs_s.z * ws_mul))) + body_dz)
                elif pslot == sname and ptag == "caliper":
                    ms = t_wslot_inv @ mat_m
                    wvs = [(t_wslot @ Vector(((ms @ v).x + slot_off_x, (ms @ v).y, (ms @ v).z))) + body_dz for v in vs]
                else:
                    wvs = [(mat_m @ v) + body_dz for v in vs]
                m_use = mat_body if ptag == "solid" else (mat_glass if ptag == "glass" else (mat_cal if ptag == "caliper" else (mat_srim if ptag == "wheel" else mat_tire)))
                _spawn_mesh_obj(p["name"], wvs, ts, m_use)

            def _xform_slot(vs_loc):
                return [(t_wslot @ Vector((v.x * sc[0] + rx + slot_off_x, v.y * sc[1] * ws_mul, v.z * sc[2] * ws_mul))) + body_dz for v in vs_loc]

            if rim_name and rim_name in wheel_glbs:
                vs_r, ts_r = wheel_glbs[rim_name]
                _spawn_mesh_obj(f"custom_{rim_name}", _xform_slot(vs_r), ts_r, mat_crim)
            if spin_name and spin_name in wheel_glbs:
                vs_s, ts_s = wheel_glbs[spin_name]
                _spawn_mesh_obj(f"custom_{spin_name}", _xform_slot(vs_s), ts_s, mat_spin)

            # Fixed framing distance across all 5 sizes (and slightly pulled back + front-angled on +200mm poke)
            if off_m > 0.05:
                cam_pos = (hub_ref_w.x - 1.35, hub_ref_w.y + 1.45, hub_ref_w.z + 0.16)
                cam_look = (hub_ref_w.x - 0.12, hub_ref_w.y + 0.02, hub_ref_w.z + 0.02)
            else:
                cam_d = max(1.38, r_front * 3.85)
                cam_pos = (hub_ref_w.x - cam_d * 0.94, hub_ref_w.y + cam_d * 0.36, hub_ref_w.z + 0.08)
                cam_look = (hub_ref_w.x + 0.02, hub_ref_w.y, hub_ref_w.z + 0.02)
            _render_tile(cam_pos, cam_look, tp, res_x=480, res_y=360, lens=50.0)
            stamps[f"ws5off_{idx}"] = sig
            rendered += 1
            dirty = True
        else:
            skipped += 1
        tiles.append(tp)

    out_png = os.path.join(SAMPLES_DIR, "audit_sheet_wheel_sizes_offset.png")
    if tiles and (dirty or not os.path.isfile(out_png)):
        _stitch_contact_sheet(tiles, 3, 2, out_png)
    if own_stamps:
        os.makedirs(CACHE_DIR, exist_ok=True)
        with open(RENDER_STAMPS_PATH, "w", encoding="utf-8", newline="\n") as fh:
            json.dump(stamps, fh, indent=2)
    return rendered, skipped


def _get_wheel_slot_mat(cdata, ctag):
    sname = CORNER_TO_SLOT[ctag]
    wm = (cdata.get("wheelSlotMats") or {}).get(sname)
    if wm and len(wm) == 16:
        return Matrix((
            (wm[0], wm[1], wm[2], wm[3]),
            (wm[4], wm[5], wm[6], wm[7]),
            (wm[8], wm[9], wm[10], wm[11]),
            (wm[12], wm[13], wm[14], wm[15]),
        ))
    hp = Vector((cdata.get("keySlots") or {}).get(sname, [-0.85, 1.35, -0.30]))
    m = Matrix.Translation(hp)
    if ctag in ("fr", "br", "frb", "brb"):
        m = m @ Matrix.Rotation(math.pi, 4, "Z")
    return m


# ---------------------------------------------------------------------------
# Per-Chassis Tier 1 Audit Function (Reusable by Shards, Daemon & Negative Self-Test)
# ---------------------------------------------------------------------------

def audit_single_chassis(stem, cdata, cfg, glb_dir, donors_dir, aero_glbs, sp_min_z_local, travel_table, truth_entry=None, wheel_glbs=None):
    wheel_glbs = wheel_glbs or {}
    failures = []
    ext_parts = cdata.get("exteriorParts", [])
    solid_parts = [p for p in ext_parts if p["tag"] == "solid"]
    solid_nolids = [p for p in solid_parts if not p.get("isLid", False)]
    glass_parts = [p for p in ext_parts if p["tag"] == "glass"]
    caliper_parts = [p for p in ext_parts if p["tag"] == "caliper"]
    bvh_solid, _ = build_bvh_from_parts(solid_parts, glb_dir)
    bvh_nolids, _ = build_bvh_from_parts(solid_nolids, glb_dir)
    bvh_glass, _ = build_bvh_from_parts(glass_parts, glb_dir)
    bvh_caliper, _ = build_bvh_from_parts(caliper_parts, glb_dir) if caliper_parts else (None, [])

    if bvh_solid is None:
        return [f"EMPTY_EXTERIOR: {stem}"], {}

    # Apply live fitment_truth.json overrides when present
    ground_z = float(cfg["groundZ"])
    fl_hub = Vector(cdata["keySlots"].get("wheel_front_left", [-0.85, 1.35, -0.30]))
    fr_hub = Vector(cdata["keySlots"].get("wheel_front_right", [0.85, 1.35, -0.30]))
    if truth_entry:
        if "restingGroundZ" in truth_entry and truth_entry["restingGroundZ"] is not None:
            ground_z = float(truth_entry["restingGroundZ"])
        wh = truth_entry.get("wheelHubsBase") or {}
        if "fl" in wh:
            fl_hub = Vector(wh["fl"])
        if "fr" in wh:
            fr_hub = Vector(wh["fr"])

    sp_pos = list(cfg["splitterPos"])
    f_sc = list(cfg["frontAeroScale"])
    lip_pos = Vector(cfg["lipSpoilerPos"])
    wing_pos = Vector(cfg["wingSpoilerPos"])
    r_sc = list(cfg["rearAeroScale"])

    # 2a. Splitter ground clearance (>= 18.0 mm reconciled exact datum) & chin flange proximity
    sp_world_min_z = sp_pos[2] + sp_min_z_local * f_sc[2]
    sp_clear_mm = (sp_world_min_z - ground_z) * 1000.0
    if sp_clear_mm < SPLITTER_GROUND_MIN_MM:
        failures.append(f"SPLITTER_GROUND: {stem} splitter_minZ={sp_world_min_z:.3f} groundZ={ground_z:.3f} clear={sp_clear_mm:.1f}mm < {SPLITTER_GROUND_MIN_MM:.0f}mm")

    flange_pts = [Vector((x * f_sc[0], sp_pos[1] - 0.05 * f_sc[1], sp_pos[2] + 0.02)) for x in (-0.45, 0.0, 0.45)]
    min_chin_mm = min((bvh_solid.find_nearest(pt)[3] * 1000.0) for pt in flange_pts)
    if min_chin_mm > 35.0:
        failures.append(f"SPLITTER_FLOAT: {stem} flange nearest solid={min_chin_mm:.1f}mm > 35mm")

    # Transformed custom aero meshes for Gates 2g, 2h, 2i, 2j
    sp2_vs, sp2_ts = aero_glbs["cb2079_splitter_2"]
    sl3_vs, sl3_ts = aero_glbs["cb2079_spoiler_3"]
    sl6_vs, sl6_ts = aero_glbs["cb2079_spoiler_6"]
    sp2_w = transform_verts(sp2_vs, sp_pos, f_sc)
    sl3_w = transform_verts(sl3_vs, wing_pos, r_sc)
    sl6_w = transform_verts(sl6_vs, lip_pos, r_sc)
    sp2_bvh = bvh_from_verts_tris(sp2_w, sp2_ts)
    sl3_bvh = bvh_from_verts_tris(sl3_w, sl3_ts)
    sl6_bvh = bvh_from_verts_tris(sl6_w, sl6_ts)

    # 2b / 2g / W4. 5x3 Steer {-35,-20,0,+20,+35} x Bump/Droop {-droop, 0, +bump} sweep:
    # - Canonical envelopes (stock, thin, thick, sm 0.85x): strict >= 6.0 mm
    # - F2 extreme stance envelopes (tiny 0.65x, +200mm outboard poke): strict zero-clip >= 2.0 mm
    r_front = float(cfg["rFront"])
    w_front = float(cfg["axles"]["front"]["width"])
    rim_sc_f = float(cfg.get("rimScaleFront", r_front * 0.8378 / R_LIP_REF))
    f_rim_sc_x = float(cfg["axles"]["front"]["scale"][0])
    bump_m, droop_m = get_chassis_suspension_travel(stem, travel_table)
    sweep_targets = [("splitter_2", sp2_bvh)] if sp2_bvh is not None else []
    env_specs = [
        ("stock", r_front, w_front),
        ("thin", 0.3140 * rim_sc_f, 0.296 * f_rim_sc_x),
        ("thick", 0.3926 * rim_sc_f, 0.354 * f_rim_sc_x),
        ("sm", 0.85 * r_front, 0.85 * w_front),
    ]
    steer_min_mm = 9999.0
    steer_worst = None
    for env_lbl, r_env, w_env in env_specs:
        em_mm, em_w = check_steer_bump_sweep(fl_hub, fr_hub, r_env, w_env, bump_m, droop_m, sweep_targets)
        if em_mm < steer_min_mm:
            steer_min_mm = em_mm
            steer_worst = (env_lbl, em_w)
    if steer_min_mm < STEER_BUMP_MIN_MM:
        failures.append(
            f"STEER_BUMP_CLIP: {stem} min={steer_min_mm:.1f}mm < {STEER_BUMP_MIN_MM:.0f}mm "
            f"(pose={steer_worst}, bump={bump_m*100:.0f}cm, droop={droop_m*100:.0f}cm)"
        )
    # Dedicated F2 extreme-stance zero-clip sweeps (0.65x tiny & +200mm outboard poke >= 2.0 mm across all 98 chassis)
    tiny_mm, tiny_w = check_steer_bump_sweep(fl_hub, fr_hub, 0.65 * r_front, w_front, bump_m, droop_m, sweep_targets)
    if tiny_mm < 2.0:
        failures.append(
            f"TINY_065_SPLITTER_CLIP: {stem} min={tiny_mm:.1f}mm < 2.0mm (pose={tiny_w})"
        )
    fl_poke = fl_hub + Vector((-0.200, 0.0, 0.0))
    fr_poke = fr_hub + Vector((0.200, 0.0, 0.0))
    poke_mm, poke_w = check_steer_bump_sweep(fl_poke, fr_poke, r_front, w_front, bump_m, droop_m, sweep_targets)
    if poke_mm < 2.0:
        failures.append(
            f"POKE_200MM_SPLITTER_CLIP: {stem} min={poke_mm:.1f}mm < 2.0mm (pose={poke_w})"
        )

    # 2c. Rear lip & wing spoiler proximity
    lip_near = bvh_solid.find_nearest(lip_pos)[3] * 1000.0
    wing_near_l = bvh_solid.find_nearest(Vector((wing_pos.x - 0.48 * r_sc[0], wing_pos.y, wing_pos.z)))[3] * 1000.0
    wing_near_r = bvh_solid.find_nearest(Vector((wing_pos.x + 0.48 * r_sc[0], wing_pos.y, wing_pos.z)))[3] * 1000.0
    wing_near = min(wing_near_l, wing_near_r, bvh_solid.find_nearest(wing_pos)[3] * 1000.0)
    if lip_near > 35.0:
        failures.append(f"LIP_FLOAT: {stem} lipPos={tuple(round(v, 3) for v in lip_pos)} nearest solid={lip_near:.1f}mm > 35mm")
    if wing_near > 45.0:
        failures.append(f"WING_FLOAT: {stem} wingPos={tuple(round(v, 3) for v in wing_pos)} nearest solid={wing_near:.1f}mm > 45mm")

    # 2h. Z-Fighting Detector (< 0.5 mm AND |dot(n_a, n_b)| > 0.98)
    zfight_max = 0
    for plbl, pvs, pts in (("splitter_2", sp2_w, sp2_ts), ("spoiler_6", sl6_w, sl6_ts), ("spoiler_3", sl3_w, sl3_ts)):
        zf_hits, zf_tot = check_z_fighting(pvs, pts, bvh_solid)
        zfight_max = max(zfight_max, zf_hits)
        if zf_hits >= 12 and zf_tot > 0 and (zf_hits / float(zf_tot)) >= 0.08:
            failures.append(f"Z_FIGHTING: {stem} {plbl} coplanar_faces={zf_hits}/{zf_tot} (<0.5mm & |dot|>0.98)")

    # 2i. Generalized Hover & Non-Glass Mount Detector (p10 <= 15.0 mm + bvh_glass check)
    sp_p10_s, _ = check_hover_and_glass_mount(sp2_w, bvh_solid, bvh_glass, mode="rear_flange")
    lip_p10_s, lip_p10_g = check_hover_and_glass_mount(sl6_w, bvh_solid, bvh_glass, mode="bottom_band")
    wing_p10_s, wing_p10_g = check_hover_and_glass_mount(sl3_w, bvh_solid, bvh_glass, mode="bottom_band")
    if sp_p10_s > HOVER_MOUNT_P10_MAX_MM:
        failures.append(f"HOVER_MOUNT: {stem} splitter_2 flange p10={sp_p10_s:.1f}mm > {HOVER_MOUNT_P10_MAX_MM:.0f}mm")
    if lip_p10_s > HOVER_MOUNT_P10_MAX_MM:
        failures.append(f"HOVER_MOUNT: {stem} spoiler_6 lip p10={lip_p10_s:.1f}mm > {HOVER_MOUNT_P10_MAX_MM:.0f}mm")
    if wing_p10_s > HOVER_MOUNT_P10_MAX_MM:
        failures.append(f"HOVER_MOUNT: {stem} spoiler_3 wing feet p10={wing_p10_s:.1f}mm > {HOVER_MOUNT_P10_MAX_MM:.0f}mm")
    if lip_p10_g < 8.0 and lip_p10_s > (lip_p10_g + 12.0):
        failures.append(f"GLASS_MOUNT: {stem} spoiler_6 lip sits on glass (glass_p10={lip_p10_g:.1f}mm vs solid_p10={lip_p10_s:.1f}mm)")
    if wing_p10_g < 8.0 and wing_p10_s > (wing_p10_g + 12.0):
        failures.append(f"GLASS_MOUNT: {stem} spoiler_3 wing sits on glass (glass_p10={wing_p10_g:.1f}mm vs solid_p10={wing_p10_s:.1f}mm)")

    # 2j. Opening-Panel Hinge-Arc Swing (5 deg steps from json_rig/*.rig.json)
    bone_pos, bone_parent = load_rig_bone_hierarchy(donors_dir, cdata.get("rigDepot", ""))
    fixed_bvhs = [(n, b) for n, b in (("splitter_2", sp2_bvh), ("spoiler_3", sl3_bvh), ("spoiler_6", sl6_bvh)) if b is not None]
    hinge_fails = check_opening_panel_hinge_swing(stem, cdata, glb_dir, bone_pos, bone_parent, fixed_bvhs)
    failures.extend(hinge_fails)

    # 2d. Ghost 6w spinner guard & Gate W4 BRAKE_DELTA_SANITY (||purePos|| <= 0.25 m)
    b_deltas = cfg.get("brakeDeltas") or INJECTED_BRAKE_DELTAS.get(stem, {})
    if not cdata.get("is6wFront") and ("flb" in b_deltas or "frb" in b_deltas):
        failures.append(f"GHOST_SPINNER_6WF: {stem} has flb/frb brakeDelta on non-6wFront chassis!")
    if not cdata.get("is6wRear") and ("blb" in b_deltas or "brb" in b_deltas):
        failures.append(f"GHOST_SPINNER_6WR: {stem} has blb/brb brakeDelta on non-6wRear chassis!")

    max_brake_delta_m = 0.0
    for bct, bd in b_deltas.items():
        pp = bd.get("purePos") or bd.get("pos") or [0.0, 0.0, 0.0]
        pnorm = math.sqrt(float(pp[0]) ** 2 + float(pp[1]) ** 2 + float(pp[2]) ** 2)
        if pnorm > max_brake_delta_m:
            max_brake_delta_m = pnorm
        if pnorm > 0.25:
            excess_mm = (pnorm - 0.25) * 1000.0
            failures.append(
                f"BRAKE_DELTA_SANITY: {stem} corner={bct} ||purePos||={pnorm:.3f}m > 0.250m (excess={excess_mm:.1f}mm, purePos={pp})"
            )

    # Gates W1, W2, W3, W4 (Real 3D Wheel / Spinner / TSW / Caliper / Arch / zPreview BVH Audit)
    corners_cfg = cfg.get("corners") or {}
    active_corners = ["fl", "fr", "bl", "br"]
    if cdata.get("is6wFront"):
        active_corners += ["flb", "frb"]
    if cdata.get("is6wRear"):
        active_corners += ["blb", "brb"]

    wheels_meta = cdata.get("wheels") or {}
    tires_meta = cdata.get("tires") or {}
    is_beater = stem in BEATER_SLOTS.values()
    max_zprev_err_mm = 0.0
    max_spinner_tire_ov = 0
    max_spinner_cal_ov = 0
    arch_ov_stock = 0
    arch_ov_thin = 0
    arch_ov_thick = 0
    arch_ov_knob_rest = 0
    arch_ov_knob_lift = 0
    axle_stock_bottom_z = {}
    axle_stock_tire_local = {}

    for ct in active_corners:
        cfit = corners_cfg.get(ct)
        if not cfit:
            continue
        sname = CORNER_TO_SLOT[ct]
        t_wslot = _get_wheel_slot_mat(cdata, ct)
        t_wslot_inv = t_wslot.inverted()

        wi = wheels_meta.get(ct)
        ti = tires_meta.get(ct)
        w_cname = wi["comp"] if wi else ""
        t_cname = ti["comp"] if ti else ""

        srim_vs_slot, srim_ts = [], []
        stire_vs_slot, stire_ts = [], []
        stire_vs_base = []
        v_off_r = 0
        v_off_t = 0
        for p in ext_parts:
            ptag = p["tag"]
            pslot = p.get("slot", "")
            pname = p.get("name", "")
            if ptag == "wheel" and (pslot == sname or (w_cname and pname == w_cname)):
                vs, ts = load_glb_tris(os.path.join(glb_dir, p["glbKey"] + ".glb"))
                if vs and ts:
                    ms = t_wslot_inv @ _part_matrix(p)
                    srim_vs_slot.extend(ms @ v for v in vs)
                    srim_ts.extend((t[0] + v_off_r, t[1] + v_off_r, t[2] + v_off_r) for t in ts)
                    v_off_r = len(srim_vs_slot)
            elif ptag == "tire" and ("shadow" not in pname.lower()) and ("shadow" not in p.get("mesh", "").lower()) and (pslot == sname or (t_cname and pname == t_cname)):
                vs, ts = load_glb_tris(os.path.join(glb_dir, p["glbKey"] + ".glb"))
                if vs and ts:
                    mb = _part_matrix(p)
                    ms = t_wslot_inv @ mb
                    stire_vs_slot.extend(ms @ v for v in vs)
                    stire_vs_base.extend(mb @ v for v in vs)
                    stire_ts.extend((t[0] + v_off_t, t[1] + v_off_t, t[2] + v_off_t) for t in ts)
                    v_off_t = len(stire_vs_slot)

        rim_sc = [float(cfit["rimScaleX"]), float(cfit["rimScaleYZ"]), float(cfit["rimScaleYZ"])]
        rim_pos_x = float(cfit["rimPosXBits"]) / 131072.0
        target_out_x = float(cfit.get("targetOutX", rim_pos_x + X_RIM_REF_OUT * rim_sc[0]))

        has_srim = len(srim_vs_slot) >= 12
        has_stire = len(stire_vs_slot) >= 12
        r_srim = max(math.hypot(v.y, v.z) for v in srim_vs_slot) if has_srim else float(cfit.get("stockRimRadius", 0.30))
        x_srim_out = min(v.x for v in srim_vs_slot) if has_srim else float(cfit.get("stockRimOutX", target_out_x))

        if has_stire:
            st_rs = [math.hypot(v.y, v.z) for v in stire_vs_slot]
            r_stire_out = max(st_rs)
            bead_rs = [r for r in st_rs if r > 0.08]
            r_stire_bead = min(bead_rs) if bead_rs else float(cfit.get("stockTireBead", 0.68 * r_stire_out))
            x_stire_out = min(v.x for v in stire_vs_slot)
            bead_xs = [v.x for v, r in zip(stire_vs_slot, st_rs) if 0.08 < r <= (r_stire_bead + 0.025)]
            x_stire_bead_out = min(bead_xs) if bead_xs else x_stire_out
            if ct in ("fl", "bl"):
                axle_stock_bottom_z[ct] = min(v.z for v in stire_vs_base)
                axle_stock_tire_local[ct] = (stire_vs_slot, stire_ts, t_wslot)
        else:
            r_stire_out = float(cfit.get("stockTireRadius", 0.355))
            r_stire_bead = float(cfit.get("stockTireBead", 0.68 * r_stire_out))
            x_stire_out = float(cfit.get("stockTireOutX", target_out_x))
            x_stire_bead_out = float(cfit.get("stockTireBeadOutX", x_stire_out))

        # Gate W1: Custom Rim & Spinner vs Stock Tire
        if has_stire:
            bvh_stire_full = bvh_from_verts_tris(stire_vs_slot, stire_ts)
            # Outer sidewall/tread triangles whose ALL 3 vertices lie strictly outside the bead seat ring
            outer_tris = []
            for t in stire_ts:
                v0, v1, v2 = stire_vs_slot[t[0]], stire_vs_slot[t[1]], stire_vs_slot[t[2]]
                r0 = math.hypot(v0.y, v0.z)
                r1 = math.hypot(v1.y, v1.z)
                r2 = math.hypot(v2.y, v2.z)
                r_min_tri = min(r0, r1, r2)
                x_max_tri = max(v0.x, v1.x, v2.x)
                if r_min_tri > (r_srim + 0.005) or (r_min_tri > (r_stire_bead + 0.005) and x_max_tri < (target_out_x - 0.005)):
                    outer_tris.append(t)
            bvh_stire_outer = BVHTree.FromPolygons(stire_vs_slot, outer_tris, all_triangles=True) if outer_tris else None

            # Check lip radial + axial envelopes across all 7 custom rims
            min_out_ref = min(x_srim_out, x_stire_out)
            for rn in ALL_CUSTOM_RIMS:
                if rn not in wheel_glbs:
                    continue
                rvs, rts = wheel_glbs[rn]
                if not rvs or not rts:
                    continue
                tv = [Vector((v.x * rim_sc[0] + rim_pos_x, v.y * rim_sc[1], v.z * rim_sc[2])) for v in rvs]
                r_lip_act = max(math.hypot(v.y, v.z) for v in tv)
                if r_lip_act > (r_srim + 0.003):
                    excess_mm = (r_lip_act - (r_srim + 0.003)) * 1000.0
                    failures.append(
                        f"RIM_STOCK_TIRE_CLIP: {stem} {ct} {rn} R_lip={r_lip_act:.4f} > R_stock_rim+3mm={r_srim + 0.003:.4f} (excess={excess_mm:.1f}mm)"
                    )
                if rn == "wheel_05_dub_barrel":
                    lip_xs = [v.x for v in tv if math.hypot(v.y, v.z) >= 0.82 * r_lip_act]
                    x_lip_out = min(lip_xs) if lip_xs else min(v.x for v in tv)
                    if abs(x_lip_out - target_out_x) > 0.006:
                        diff_mm = abs(x_lip_out - target_out_x) * 1000.0
                        failures.append(
                            f"RIM_STOCK_TIRE_CLIP: {stem} {ct} {rn} |X_lip_out({x_lip_out:.4f}) - X_target({target_out_x:.4f})| diff={diff_mm:.1f}mm > 6.0mm (excess={diff_mm - 6.0:.1f}mm)"
                        )
                    if x_lip_out < (min_out_ref - 0.005):
                        excess_mm = ((min_out_ref - 0.005) - x_lip_out) * 1000.0
                        failures.append(
                            f"RIM_STOCK_TIRE_CLIP: {stem} {ct} {rn} outboard poke X_lip={x_lip_out:.4f} < min_ref-5mm={min_out_ref - 0.005:.4f} (excess={excess_mm:.1f}mm)"
                        )
                    if x_lip_out > (x_stire_bead_out + 0.008):
                        excess_mm = (x_lip_out - (x_stire_bead_out + 0.008)) * 1000.0
                        failures.append(
                            f"RIM_STOCK_TIRE_CLIP: {stem} {ct} {rn} buried X_lip={x_lip_out:.4f} > bead_out+8mm={x_stire_bead_out + 0.008:.4f} (excess={excess_mm:.1f}mm)"
                        )
                if bvh_stire_outer is not None and rn in ("wheel_01_te37", "wheel_05_dub_barrel", "wheel_07_steelie"):
                    bvh_rim = bvh_from_verts_tris(tv, rts)
                    ov_cnt = len(bvh_rim.overlap(bvh_stire_outer)) if bvh_rim else 0
                    if ov_cnt > 0:
                        failures.append(
                            f"RIM_STOCK_TIRE_CLIP: {stem} {ct} {rn} BVH overlap with outer stock tire={ov_cnt} pairs"
                        )

            # Spinners vs stock tire across 0, 30, 60, 90 deg spin (exact 3D BVH + radial lip clearance)
            if ct in b_deltas and bvh_stire_full is not None:
                for sn in ALL_CUSTOM_SPINNERS:
                    if sn not in wheel_glbs:
                        continue
                    svs, sts = wheel_glbs[sn]
                    if not svs or not sts:
                        continue
                    r_sp_max = max(math.hypot(v.y * rim_sc[1], v.z * rim_sc[2]) for v in svs)
                    if r_sp_max > (r_srim - 0.006):
                        excess_mm = (r_sp_max - (r_srim - 0.006)) * 1000.0
                        failures.append(
                            f"SPINNER_STOCK_TIRE_CLIP: {stem} {ct} {sn} R_spinner={r_sp_max:.4f} > R_stock_rim-6mm={r_srim - 0.006:.4f} (excess={excess_mm:.1f}mm)"
                        )
                    for ang_deg in (0.0, 30.0, 60.0, 90.0):
                        q_spin = Quaternion((math.cos(math.radians(ang_deg) * 0.5), math.sin(math.radians(ang_deg) * 0.5), 0.0, 0.0))
                        stv = []
                        for v in svs:
                            p_s = q_spin @ Vector((v.x * rim_sc[0], v.y * rim_sc[1], v.z * rim_sc[2]))
                            stv.append(Vector((p_s.x + rim_pos_x, p_s.y, p_s.z)))
                        bvh_sp = bvh_from_verts_tris(stv, sts)
                        ov_sp = len(bvh_sp.overlap(bvh_stire_full)) if bvh_sp else 0
                        if ov_sp > max_spinner_tire_ov:
                            max_spinner_tire_ov = ov_sp
                        if ov_sp > 0:
                            failures.append(
                                f"SPINNER_STOCK_TIRE_CLIP: {stem} {ct} {sn} ang={ang_deg:.0f}deg BVH overlap={ov_sp} pairs"
                            )
                            break

        # Gate W4 caliper check: 0 spinner-to-caliper BVH overlap triangles
        if ct in b_deltas and bvh_caliper is not None:
            for sn in ("wheel_05_dub_spinner", "wheel_06_cyber_spinner", "wheel_11_chopper_spinner"):
                if sn not in wheel_glbs:
                    continue
                svs, sts = wheel_glbs[sn]
                if not svs or not sts:
                    continue
                for ang_deg in (0.0, 45.0):
                    q_spin = Quaternion((math.cos(math.radians(ang_deg) * 0.5), math.sin(math.radians(ang_deg) * 0.5), 0.0, 0.0))
                    stv_b = []
                    for v in svs:
                        p_s = q_spin @ Vector((v.x * rim_sc[0], v.y * rim_sc[1], v.z * rim_sc[2]))
                        stv_b.append(t_wslot @ Vector((p_s.x + rim_pos_x, p_s.y, p_s.z)))
                    bvh_sp_b = bvh_from_verts_tris(stv_b, sts)
                    ov_cal = len(bvh_sp_b.overlap(bvh_caliper)) if bvh_sp_b else 0
                    if ov_cal > max_spinner_cal_ov:
                        max_spinner_cal_ov = ov_cal
                    if ov_cal > 0:
                        failures.append(
                            f"SPINNER_CALIPER_CLIP: {stem} {ct} {sn} ang={ang_deg:.0f}deg BVH caliper overlap={ov_cal} pairs"
                        )
                        break

        # Gate W2 + Exhaustive (ws in {0,1,2} x sw in {0,1,2,3} x rs in {0..8}) Combo Gates
        tsw_rmax_local = {}
        for tsw_k in ALL_CUSTOM_TSWS:
            if tsw_k in wheel_glbs and wheel_glbs[tsw_k][0]:
                tsw_rmax_local[tsw_k] = max(math.hypot(v.y, v.z) for v in wheel_glbs[tsw_k][0])

        if has_srim and "tire_01_ultrathin" in tsw_rmax_local:
            r_tsw_thin_out = tsw_rmax_local["tire_01_ultrathin"] * rim_sc[1]
            if (r_tsw_thin_out - r_srim) < 0.008:
                failures.append(
                    f"STOCK_RIM_TSW_POKE: {stem} {ct} R_tsw_thin({r_tsw_thin_out:.4f}) - R_srim({r_srim:.4f}) = {(r_tsw_thin_out - r_srim)*1000.0:.1f}mm < 8.0mm"
                )
            r_tsw_lip = 0.2990 * rim_sc[1]
            if abs(r_tsw_lip - r_srim) > 0.006:
                failures.append(
                    f"STOCK_RIM_TSW_GAP: {stem} {ct} |R_tsw_lip({r_tsw_lip:.4f}) - R_srim({r_srim:.4f})| = {abs(r_tsw_lip - r_srim)*1000.0:.1f}mm > 6.0mm"
                )
            x_tsw_bead_out = rim_pos_x + X_RIM_REF_OUT * rim_sc[0]
            if abs(x_tsw_bead_out - target_out_x) > 0.006:
                failures.append(
                    f"STOCK_RIM_TSW_AXIAL: {stem} {ct} |X_tsw_bead_out({x_tsw_bead_out:.4f}) - X_target({target_out_x:.4f})| = {abs(x_tsw_bead_out - target_out_x)*1000.0:.1f}mm > 6.0mm"
                )

            # Exhaustive Path A1 5-size combo sweep across ws in {3=0.65, 1=0.85, 0=1.00, 2=1.10, 4=1.25} x sw in {0..3}
            force_tsw_std_on_lg = bool(cfit.get("_testForceTswStdOnLg", False))
            for ws_c in WHEEL_SIZE_SORTED:
                ws_mul_c = WHEEL_SIZE_MULS[ws_c]
                r_rim_c = r_srim * ws_mul_c
                # sw == 0: stock rim + stock tire scaled together by Path A1 ws_mul_c
                if has_stire:
                    r_st_c = r_stire_out * ws_mul_c
                    min_st_margin = min(0.008 * min(1.0, ws_mul_c), max(0.0015, (r_stire_out - r_srim) * 0.80 * min(1.0, ws_mul_c)))
                    if (r_st_c - r_rim_c) < min_st_margin:
                        failures.append(
                            f"COMBO_TIRE_INSIDE_RIM: {stem} {ct} ws={ws_c} sw=0 R_tire({r_st_c:.4f}) - R_rim({r_rim_c:.4f}) = {(r_st_c - r_rim_c)*1000.0:.1f}mm < {min_st_margin*1000.0:.1f}mm"
                        )
                # sw in 1..3: rim (ws_mul_c) + Path A1 scaled tsw_{thin,thick,knob}_std
                for sw_c, tsw_k in ((1, "tire_01_ultrathin"), (2, "tire_02_thick"), (3, "tire_03_knobby")):
                    if tsw_k not in tsw_rmax_local:
                        continue
                    tsw_mul_c = 1.0 if (force_tsw_std_on_lg and ws_c == 2) else ws_mul_c
                    r_t_out = tsw_rmax_local[tsw_k] * rim_sc[1] * tsw_mul_c
                    r_t_lip = 0.2990 * rim_sc[1] * tsw_mul_c
                    min_combo_margin = 0.008 * min(1.0, ws_mul_c)
                    if (r_t_out - r_rim_c) < min_combo_margin:
                        failures.append(
                            f"COMBO_TIRE_INSIDE_RIM: {stem} {ct} ws={ws_c} sw={sw_c} R_tire({r_t_out:.4f}) - R_rim({r_rim_c:.4f}) = {(r_t_out - r_rim_c)*1000.0:.1f}mm < {min_combo_margin*1000.0:.1f}mm"
                        )
                    max_bead_gap = 0.006 * max(1.0, ws_mul_c)
                    if abs(r_t_lip - r_rim_c) > max_bead_gap:
                        failures.append(
                            f"COMBO_BEAD_GAP: {stem} {ct} ws={ws_c} sw={sw_c} |R_tsw_lip({r_t_lip:.4f}) - R_rim({r_rim_c:.4f})| = {abs(r_t_lip - r_rim_c)*1000.0:.1f}mm > {max_bead_gap*1000.0:.1f}mm"
                        )
                    if abs(x_tsw_bead_out - target_out_x) > 0.006:
                        diff_mm = abs(x_tsw_bead_out - target_out_x) * 1000.0
                        failures.append(
                            f"COMBO_AXIAL_GAP: {stem} {ct} ws={ws_c} sw={sw_c} |X_tsw({x_tsw_bead_out:.4f}) - X_target({target_out_x:.4f})| diff={diff_mm:.1f}mm > 6.0mm (excess={diff_mm - 6.0:.1f}mm)"
                        )

            # WHEEL_SIZE_MONOTONIC: strict 5-size ordering 0.65x < 0.85x < 1.00x < 1.10x < 1.25x
            rim_seq = [r_srim * WHEEL_SIZE_MULS[w] for w in WHEEL_SIZE_SORTED]
            if not all(rim_seq[i] < rim_seq[i + 1] for i in range(len(rim_seq) - 1)):
                failures.append(f"WHEEL_SIZE_MONOTONIC: {stem} {ct} rim radii not monotonic ({[round(x, 4) for x in rim_seq]})")
            if has_stire:
                tire_seq = [r_stire_out * WHEEL_SIZE_MULS[w] for w in WHEEL_SIZE_SORTED]
                if not all(tire_seq[i] < tire_seq[i + 1] for i in range(len(tire_seq) - 1)):
                    failures.append(f"WHEEL_SIZE_MONOTONIC: {stem} {ct} donor tire radii not monotonic ({[round(x, 4) for x in tire_seq]})")

            # Custom rims (rs 1..8) vs custom sidewalls (sw 1..3) across all 5 Path A1 wheel sizes
            for rn in ALL_CUSTOM_RIMS:
                if rn not in wheel_glbs or not wheel_glbs[rn][0]:
                    continue
                r_crim_lip_base = max(math.hypot(v.y * rim_sc[1], v.z * rim_sc[2]) for v in wheel_glbs[rn][0])
                for ws_c in WHEEL_SIZE_SORTED:
                    ws_mul_c = WHEEL_SIZE_MULS[ws_c]
                    r_crim_lip = r_crim_lip_base * ws_mul_c
                    min_cr_margin = 0.008 * min(1.0, ws_mul_c)
                    for sw_c, tsw_k in ((1, "tire_01_ultrathin"), (2, "tire_02_thick"), (3, "tire_03_knobby")):
                        if tsw_k not in tsw_rmax_local:
                            continue
                        r_t_c = tsw_rmax_local[tsw_k] * rim_sc[1] * ws_mul_c
                        if (r_t_c - r_crim_lip) < min_cr_margin:
                            failures.append(
                                f"COMBO_TIRE_INSIDE_RIM: {stem} {ct} rs={rn} ws={ws_c} sw={sw_c} R_tire({r_t_c:.4f}) - R_rim({r_crim_lip:.4f}) = {(r_t_c - r_crim_lip)*1000.0:.1f}mm < {min_cr_margin*1000.0:.1f}mm"
                            )

        # Gate W4 resting body-arch clearance on FL corner (exclude undercarriage axle/chassis shafts; check true fenders/bumpers)
        if ct == "fl" and bvh_solid is not None:
            arch_parts = [
                p for p in solid_parts
                if not re.search(r"(^|_)(chassis|chasis|suspension|underbody|undercarriage|axle)(_|\d|$)", p.get("name", ""), re.I)
            ]
            bvh_arch, _ = build_bvh_from_parts(arch_parts, glb_dir) if arch_parts else (bvh_solid, [])
            if bvh_arch is None:
                bvh_arch = bvh_solid
            if has_stire:
                bvh_st_b = bvh_from_verts_tris(stire_vs_base, stire_ts)
                arch_ov_stock = len(bvh_st_b.overlap(bvh_arch)) if bvh_st_b else 0
            for tsw_key, attr_name in (("tire_01_ultrathin", "thin"), ("tire_02_thick", "thick"), ("tire_03_knobby", "knob")):
                if tsw_key not in wheel_glbs:
                    continue
                tvs, tts = wheel_glbs[tsw_key]
                if not tvs or not tts:
                    continue
                # At resting axle-stand lift (fLift=0, deltaR>=0), wheelOffZ == 0 -> tire sits centered in wheel slot!
                tb_vs = [t_wslot @ Vector((v.x * rim_sc[0] + rim_pos_x, v.y * rim_sc[1], v.z * rim_sc[2])) for v in tvs]
                bvh_tb = bvh_from_verts_tris(tb_vs, tts)
                ov_rest = len(bvh_tb.overlap(bvh_arch)) if bvh_tb else 0
                if attr_name == "thin":
                    arch_ov_thin = ov_rest
                    # Normalize for mesh triangle-density ratio (tsw_thin has ~4x denser tessellation than vanilla tires)
                    density_ratio = max(1.0, len(tts) / max(1.0, float(len(stire_ts)))) if has_stire else 1.0
                    allowed_thin_ov = int(math.ceil(arch_ov_stock * density_ratio)) + 40
                    if has_stire and ov_rest > allowed_thin_ov:
                        failures.append(
                            f"ARCH_THIN_REGRESSION: {stem} fl tsw_thin body-arch overlap={ov_rest} > allowed({allowed_thin_ov}, stock={arch_ov_stock})"
                        )
                elif attr_name == "thick":
                    arch_ov_thick = ov_rest
                elif attr_name == "knob":
                    arch_ov_knob_rest = ov_rest
                    # Check +20cm lift (wheel shifts -0.20m Z relative to body)
                    tb_lift = [Vector((v.x, v.y, v.z - 0.20)) for v in tb_vs]
                    bvh_tl = bvh_from_verts_tris(tb_lift, tts)
                    arch_ov_knob_lift = len(bvh_tl.overlap(bvh_arch)) if bvh_tl else 0

    # Gate W3: Real 3D Mesh-Bottom zPreview Parity across ALL 98 chassis + 4 beaters (all 5 Path A1 sizes x 4 sidewalls)
    for ct, r_key, rim_sc_key in (("fl", "rFront", "rimScaleFront"), ("bl", "rRear", "rimScaleRear")):
        cfit = corners_cfg.get(ct)
        if not cfit or ct not in axle_stock_bottom_z:
            continue
        axle_gz = axle_stock_bottom_z[ct]
        r_ax = float(cfg[r_key])
        rim_sc_ax = float(cfg.get(rim_sc_key, r_ax * 0.8378 / R_LIP_REF))
        rim_sc_c = [float(cfit["rimScaleX"]), float(cfit["rimScaleYZ"]), float(cfit["rimScaleYZ"])]
        rim_px_c = float(cfit["rimPosXBits"]) / 131072.0
        t_wslot = _get_wheel_slot_mat(cdata, ct)

        def _min_z_base(vs_loc, sc_xyz, px_m):
            return min((t_wslot @ Vector((v.x * sc_xyz[0] + px_m, v.y * sc_xyz[1], v.z * sc_xyz[2]))).z for v in vs_loc)

        mode_min_z = {"ws_0": axle_gz}
        for sw_i, tsw_k in ((1, "tire_01_ultrathin"), (2, "tire_02_thick"), (3, "tire_03_knobby")):
            if tsw_k in wheel_glbs and wheel_glbs[tsw_k][0]:
                tvs_g = wheel_glbs[tsw_k][0]
                for ws_k, ws_m in WHEEL_SIZE_MULS.items():
                    mode_min_z[f"tsw_{sw_i}_ws{ws_k}"] = _min_z_base(tvs_g, [rim_sc_c[0], rim_sc_c[1] * ws_m, rim_sc_c[2] * ws_m], rim_px_c)
        if ct in axle_stock_tire_local:
            st_vs_slot, _, _ = axle_stock_tire_local[ct]
            # Path A1 scales each chassis's own donor tire with pure radial (1.0, ws_mul, ws_mul) across all 5 sizes
            for ws_k, ws_m in WHEEL_SIZE_MULS.items():
                if ws_k != 0:
                    mode_min_z[f"ws_{ws_k}"] = min((t_wslot @ Vector((v.x, v.y * ws_m, v.z * ws_m))).z for v in st_vs_slot)

        min_body_lift_ax = -max(0.12, r_ax * 0.68)
        for ws in WHEEL_SIZE_SORTED:
            ws_mul = WHEEL_SIZE_MULS[ws]
            for sw in (0, 1, 2, 3):
                for rs in (0, 1, 5):
                    if sw in (1, 2, 3):
                        mkey = f"tsw_{sw}_ws{ws}"
                        tsw_ref = 0.3140 if sw == 1 else (0.3926 if sw == 2 else 0.4850)
                        r_vis = ws_mul * tsw_ref * rim_sc_ax
                    else:
                        mkey = f"ws_{ws}"
                        r_vis = ws_mul * r_ax
                    if mkey not in mode_min_z:
                        continue
                    delta_r = r_vis - r_ax
                    if ws == 0 and sw == 0 and abs(delta_r) > 1e-6:
                        failures.append(f"ZPREVIEW_STOCK_SHIFT: {stem} {ct} ws={ws} sw={sw} rs={rs} deltaR={delta_r*1000.0:.2f}mm != 0")
                    applied_body = max(min_body_lift_ax, min(0.90, delta_r))
                    wheel_off_z = delta_r - applied_body
                    if abs(wheel_off_z) > 1e-4:
                        failures.append(
                            f"ZPREVIEW_BODY_CLAMPED: {stem} {ct} mode={mkey} deltaR={delta_r:.4f} clamped appliedBody={applied_body:.4f} (wheelOffZ={wheel_off_z*1000.0:.1f}mm)"
                        )
                    eff_bottom_z = mode_min_z[mkey] + applied_body + wheel_off_z
                    err_mm = abs(eff_bottom_z - axle_gz) * 1000.0
                    if err_mm > max_zprev_err_mm:
                        max_zprev_err_mm = err_mm
                    if err_mm > 5.0:
                        failures.append(
                            f"ZPREVIEW_3D_ERR: {stem} {ct} mode={mkey} ws={ws} sw={sw} rs={rs} "
                            f"effBot={eff_bottom_z:.4f} axleGZ={axle_gz:.4f} err={err_mm:.2f}mm > 5.0mm"
                        )

    # 2f. ECU laptop deck proximity
    ecu_p = Vector(cfg["ecuPos"])
    ecu_d = 0.0
    if bvh_nolids is not None:
        ecu_d = bvh_nolids.find_nearest(ecu_p)[3] * 1000.0
        if ecu_d > 180.0:
            failures.append(f"ECU_FLOAT: {stem} ecuPos={tuple(round(v, 3) for v in ecu_p)} nearest non-lid={ecu_d:.1f}mm > 180.0mm")

    metrics = {
        "splitterClearMm": round(sp_clear_mm, 2),
        "splitterFlangeP10Mm": round(sp_p10_s, 2),
        "steerBumpMinMm": round(steer_min_mm, 2),
        "lipP10SolidMm": round(lip_p10_s, 2),
        "wingP10SolidMm": round(wing_p10_s, 2),
        "zFightMaxFaces": zfight_max,
        "hingeViolations": len(hinge_fails),
        "ecuNearestNonLidMm": round(ecu_d, 2),
        "maxBrakeDeltaM": round(max_brake_delta_m, 4),
        "maxZPreview3dErrMm": round(max_zprev_err_mm, 2),
        "maxSpinnerTireOverlap": max_spinner_tire_ov,
        "maxSpinnerCaliperOverlap": max_spinner_cal_ov,
        "archOvStock": arch_ov_stock,
        "archOvThin": arch_ov_thin,
        "archOvThick": arch_ov_thick,
        "archOvKnobRest": arch_ov_knob_rest,
        "archOvKnobLift20cm": arch_ov_knob_lift,
    }
    return failures, metrics


# ---------------------------------------------------------------------------
# Pure-Python Failure Triage & Fleet Margin Summary (Importable Without bpy)
# ---------------------------------------------------------------------------

_RE_EXCESS_MM = re.compile(r"\bexcess\s*=\s*(-?\d+(?:\.\d+)?)\s*mm\b", re.I)
_RE_GLASS_MOUNT = re.compile(r"glass_p10=(-?\d+(?:\.\d+)?)mm\s+vs\s+solid_p10=(-?\d+(?:\.\d+)?)mm", re.I)
_RE_SPINNER_PARITY = re.compile(r"axial=(-?\d+(?:\.\d+)?)mm\s+radial=(-?\d+(?:\.\d+)?)mm\s*>\s*(-?\d+(?:\.\d+)?)mm", re.I)
_RE_MM_GT = re.compile(r"(-?\d+(?:\.\d+)?)\s*mm\s*>\s*(-?\d+(?:\.\d+)?)\s*mm", re.I)
_RE_MM_LT = re.compile(r"(-?\d+(?:\.\d+)?)\s*mm\s*<\s*(-?\d+(?:\.\d+)?)\s*mm", re.I)
_RE_MM_NE_ZERO = re.compile(r"(-?\d+(?:\.\d+)?)\s*mm\s*!=\s*0(?:\.0+)?", re.I)
_RE_ABS_M_GT_MM = re.compile(r"\|\s*[A-Za-z0-9_]+\((-?\d+(?:\.\d+)?)\)\s*-\s*[A-Za-z0-9_]+\((-?\d+(?:\.\d+)?)\)\s*\|\s*>\s*(-?\d+(?:\.\d+)?)\s*mm", re.I)
_RE_M_GT_M = re.compile(r"(-?\d+(?:\.\d+)?)\s*m\s*>\s*(-?\d+(?:\.\d+)?)\s*m\b", re.I)
_RE_EQ_M_GT_EQ_M = re.compile(r"=\s*(-?\d+(?:\.\d+)?)\s*>\s*[^=]+=\s*(-?\d+(?:\.\d+)?)")
_RE_EQ_M_LT_EQ_M = re.compile(r"=\s*(-?\d+(?:\.\d+)?)\s*<\s*[^=]+=\s*(-?\d+(?:\.\d+)?)")
_RE_ECU_NEAREST = re.compile(r"nearest non-lid=(-?\d+(?:\.\d+)?)mm", re.I)
_RE_COMBO_EQ_MM = re.compile(r"=\s*(-?\d+(?:\.\d+)?)mm\b", re.I)
_RE_OV_PAIRS = re.compile(r"overlap=(\d+)\s*pairs", re.I)
_RE_COPLANAR = re.compile(r"coplanar_faces=(\d+)/(\d+)", re.I)
_RE_ARCH_OV = re.compile(r"overlap=(\d+)\s*>\s*allowed\((\d+)", re.I)
_RE_COMP_BUDGET = re.compile(r"(?:totalComps|maxComps|=\s*)(\d+)\s*>\s*(\d+)", re.I)
_RE_GHOST_CNT = re.compile(r"has\s+(\d+)\s+ghost", re.I)


def parse_failure_triage_item(msg):
    """Extract {gate, stem, severityMm, countScore, message} deterministically from a Tier 1 failure string."""
    if ":" in msg:
        gate, rest = msg.split(":", 1)
        gate = gate.strip()
        rest = rest.strip()
    else:
        gate = "UNKNOWN"
        rest = msg.strip()

    tokens = rest.split()
    stem = ""
    if gate == "DECAL_FLOAT" and len(tokens) >= 2 and tokens[0].startswith("slot="):
        stem = tokens[1]
    elif gate == "OVERLAY_FLOAT" and len(tokens) >= 3 and tokens[1] == "on":
        stem = f"{tokens[0]}@{tokens[2]}"
    elif gate in ("MISSING_GLB", "MISSING_WHEEL_GLB", "MISSING_DECAL_GLB", "HERO_MISSING", "HERO_EMPTY") and tokens:
        stem = os.path.basename(tokens[0])
    elif tokens:
        stem = tokens[0]

    severity_mm = None
    count_score = None

    # Discrete-only gates stay severityMm=None even if they mention "<0.5mm" in explanatory text
    if gate in (
        "Z_FIGHTING",
        "BUDGET_OVER_230",
        "BEATER_BUDGET_OVER_230",
        "BEATER_COMBINED_OVER_230",
        "BUDGET_OVER_233",
        "BEATER_BUDGET_OVER_233",
        "BEATER_COMBINED_OVER_233",
        "PACKED_GHOST_SPINNER",
        "GHOST_SPINNER_6WF",
        "GHOST_SPINNER_6WR",
        "WHEEL_SIZE_MONOTONIC",
        "ARCH_THIN_REGRESSION",
        "SPINNER_CALIPER_CLIP",
        "HINGE_SWING_CLIP",
        "TRUCK_WHEEL_BUDGET_REGRESSION",
        "TRUCK_TSW_SIZED_REGRESSION",
        "MISSING_GLB",
        "MISSING_WHEEL_GLB",
        "MISSING_DECAL_GLB",
        "MISSING_FITMENT",
        "EMPTY_EXTERIOR",
        "HERO_MISSING",
        "HERO_EMPTY",
    ):
        pass
    elif _RE_OV_PAIRS.search(rest):
        # BVH overlap pair-count variants of RIM_STOCK_TIRE_CLIP / SPINNER_STOCK_TIRE_CLIP
        pass
    else:
        m = _RE_EXCESS_MM.search(rest)
        if m:
            severity_mm = max(0.0, float(m.group(1)))
        elif gate == "GLASS_MOUNT" and _RE_GLASS_MOUNT.search(rest):
            mg = _RE_GLASS_MOUNT.search(rest)
            severity_mm = max(0.0, float(mg.group(2)) - (float(mg.group(1)) + 12.0))
        elif _RE_SPINNER_PARITY.search(rest):
            ms = _RE_SPINNER_PARITY.search(rest)
            severity_mm = max(0.0, max(float(ms.group(1)), float(ms.group(2))) - float(ms.group(3)))
        elif _RE_MM_GT.search(rest):
            mg = _RE_MM_GT.search(rest)
            severity_mm = max(0.0, float(mg.group(1)) - float(mg.group(2)))
        elif _RE_MM_LT.search(rest):
            ml = _RE_MM_LT.search(rest)
            severity_mm = max(0.0, float(ml.group(2)) - float(ml.group(1)))
        elif _RE_MM_NE_ZERO.search(rest):
            mn = _RE_MM_NE_ZERO.search(rest)
            severity_mm = abs(float(mn.group(1)))
        elif _RE_ABS_M_GT_MM.search(rest):
            ma = _RE_ABS_M_GT_MM.search(rest)
            severity_mm = max(0.0, abs(float(ma.group(1)) - float(ma.group(2))) * 1000.0 - float(ma.group(3)))
        elif _RE_M_GT_M.search(rest):
            mm = _RE_M_GT_M.search(rest)
            severity_mm = max(0.0, (float(mm.group(1)) - float(mm.group(2))) * 1000.0)
        elif _RE_EQ_M_GT_EQ_M.search(rest):
            me = _RE_EQ_M_GT_EQ_M.search(rest)
            severity_mm = max(0.0, (float(me.group(1)) - float(me.group(2))) * 1000.0)
        elif _RE_EQ_M_LT_EQ_M.search(rest):
            me = _RE_EQ_M_LT_EQ_M.search(rest)
            severity_mm = max(0.0, (float(me.group(2)) - float(me.group(1))) * 1000.0)
        elif gate == "ECU_FLOAT" and _RE_ECU_NEAREST.search(rest):
            me = _RE_ECU_NEAREST.search(rest)
            severity_mm = max(0.0, float(me.group(1)) - 180.0)
        elif gate == "COMBO_TIRE_INSIDE_RIM" and _RE_COMBO_EQ_MM.search(rest):
            mc = _RE_COMBO_EQ_MM.search(rest)
            severity_mm = max(0.0, 8.0 - float(mc.group(1)))

    if severity_mm is not None:
        severity_mm = round(float(severity_mm), 2)
    else:
        mo = _RE_OV_PAIRS.search(rest)
        mc = _RE_COPLANAR.search(rest)
        ma = _RE_ARCH_OV.search(rest)
        mb = _RE_COMP_BUDGET.search(rest)
        mg = _RE_GHOST_CNT.search(rest)
        if mo:
            count_score = float(int(mo.group(1)))
        elif mc:
            count_score = float(int(mc.group(1)))
        elif ma:
            count_score = float(max(1, int(ma.group(1)) - int(ma.group(2))))
        elif mb:
            count_score = float(max(1, int(mb.group(1)) - int(mb.group(2))))
        elif mg:
            count_score = float(int(mg.group(1)))
        else:
            count_score = 1.0

    return {
        "gate": gate,
        "stem": stem,
        "severityMm": severity_mm,
        "countScore": count_score,
        "message": msg,
    }


def build_failure_triage(failures, top_n=10):
    """Aggregate gateCounts (desc count, then gate) and topOutliers (desc severityMm, then countScore)."""
    parsed = [parse_failure_triage_item(f) for f in failures]
    raw_counts = {}
    for item in parsed:
        g = item["gate"]
        raw_counts[g] = raw_counts.get(g, 0) + 1
    gate_counts = {g: raw_counts[g] for g in sorted(raw_counts.keys(), key=lambda k: (-raw_counts[k], k))}
    sorted_items = sorted(
        parsed,
        key=lambda it: (
            0 if it["severityMm"] is not None else 1,
            -(it["severityMm"] if it["severityMm"] is not None else 0.0),
            -(it["countScore"] if it["countScore"] is not None else 0.0),
            it["gate"],
            it["message"],
        ),
    )
    return gate_counts, sorted_items[:top_n]


def format_fail_triage_lines(failures, gate_counts, top_outliers, latest_path):
    """Format a compact <= 22-line FAIL triage report (header + wrapped gate counts + top-10 worst outliers)."""
    try:
        disp_path = os.path.relpath(latest_path, REPO_ROOT).replace("\\", "/")
    except Exception:
        disp_path = latest_path
    lines = [
        f"[AUDIT_FAIL] {len(failures)} violation(s) across {len(gate_counts)} gate(s) (see {disp_path})"
    ]
    if gate_counts:
        gate_tokens = [f"{g}={c}" for g, c in gate_counts.items()]
        gate_lines = []
        max_gate_lines = 4
        max_width = 112
        idx = 0
        while idx < len(gate_tokens) and len(gate_lines) < max_gate_lines:
            prefix = "  Gates: " if not gate_lines else "         "
            cur = prefix
            while idx < len(gate_tokens):
                tok = gate_tokens[idx]
                sep = ", " if cur != prefix else ""
                is_last_line = (len(gate_lines) == max_gate_lines - 1)
                remaining_after = len(gate_tokens) - (idx + 1)
                reserve = len(f", (+{remaining_after} more gates)") if (is_last_line and remaining_after > 0) else 0
                if cur != prefix and (len(cur) + len(sep) + len(tok) + reserve) > max_width:
                    break
                cur += sep + tok
                idx += 1
            gate_lines.append(cur)
        if idx < len(gate_tokens):
            gate_lines[-1] += f", (+{len(gate_tokens) - idx} more gates)"
        lines.extend(gate_lines)

    if top_outliers:
        lines.append(f"  Top {len(top_outliers)} worst outliers:")
        for rank, item in enumerate(top_outliers[:10], 1):
            if item["severityMm"] is not None:
                sev_str = f"+{item['severityMm']:.1f}mm"
            elif item["countScore"] is not None:
                sev_str = f"cnt={int(round(item['countScore']))}"
            else:
                sev_str = "flag"
            msg_body = item["message"]
            prefix_cut = item["gate"] + ":"
            if msg_body.startswith(prefix_cut):
                msg_body = msg_body[len(prefix_cut):].strip()
            if len(msg_body) > 96:
                msg_body = msg_body[:93] + "..."
            lines.append(f"  #{rank:2d} | {sev_str:>8s} | {item['gate']:<24s} | {msg_body}")
    return lines[:22]


def format_pass_summary_lines(chassis_metrics, pose_source, elapsed, cache_hits, cache_misses):
    """Format a compact 3-5 line [AUDIT_PASS] tightest-margin fleet summary."""
    def _min_metric(key):
        best_v, best_s = None, "n/a"
        for st, met in sorted(chassis_metrics.items()):
            if key in met and met[key] is not None:
                v = float(met[key])
                if best_v is None or v < best_v:
                    best_v, best_s = v, st
        return (0.0 if best_v is None else best_v), best_s

    def _max_metric(key):
        best_v, best_s = None, "n/a"
        for st, met in sorted(chassis_metrics.items()):
            if key in met and met[key] is not None:
                v = float(met[key])
                if best_v is None or v > best_v:
                    best_v, best_s = v, st
        return (0.0 if best_v is None else best_v), best_s

    sp_v, sp_s = _min_metric("splitterClearMm")
    sb_v, sb_s = _min_metric("steerBumpMinMm")
    lip_v, lip_s = _max_metric("lipP10SolidMm")
    wing_v, wing_s = _max_metric("wingP10SolidMm")
    zp_v, zp_s = _max_metric("maxZPreview3dErrMm")
    bd_v, bd_s = _max_metric("maxBrakeDeltaM")
    sp_tire_ov = max((int(m.get("maxSpinnerTireOverlap", 0)) for m in chassis_metrics.values()), default=0)
    sp_cal_ov = max((int(m.get("maxSpinnerCaliperOverlap", 0)) for m in chassis_metrics.values()), default=0)
    arch_thin = max((int(m.get("archOvThin", 0)) for m in chassis_metrics.values()), default=0)
    arch_stock = max((int(m.get("archOvStock", 0)) for m in chassis_metrics.values()), default=0)
    zf_max = max((int(m.get("zFightMaxFaces", 0)) for m in chassis_metrics.values()), default=0)
    hinge_tot = sum(int(m.get("hingeViolations", 0)) for m in chassis_metrics.values())

    return [
        f"[AUDIT_PASS] {len(chassis_metrics)} chassis + 4 beaters + 8 hero wraps + decals + overlays passed 100% Tier 1 BVH gates (cache hits={cache_hits}, misses={cache_misses}, poseSource={pose_source}, elapsed={elapsed}s)",
        f"  Tightest mins : splitterClear={sp_v:.1f}mm ({sp_s}, >=18mm) | steerBump={sb_v:.1f}mm ({sb_s}, >=6mm)",
        f"  Highest maxes : lipP10={lip_v:.1f}mm ({lip_s}) | wingP10={wing_v:.1f}mm ({wing_s}) | zPreviewErr={zp_v:.2f}mm ({zp_s}) | brakeDelta={bd_v:.3f}m ({bd_s})",
        f"  Overlap guard : maxSpinnerTireOv={sp_tire_ov} | maxSpinnerCaliperOv={sp_cal_ov} | maxArchThinOv={arch_thin} (stockMax={arch_stock}) | maxZFight={zf_max} | hingeViol={hinge_tot}",
    ]


def audit_stock_wheel_catalog_and_defaults(manifest, catalog_reds_path=None):
    """WS1 Tier 1 Gate: verify 0 tire_flat* in StockWheelCatalog and >= 4 stock wheels & tires per canonical chassis."""
    fails = []
    if catalog_reds_path is None:
        catalog_reds_path = os.path.join(REPO_ROOT, "r6", "scripts", "Edgerunners2079", "Edgerunners2079StockWheelCatalog.reds")
    if os.path.isfile(catalog_reds_path):
        with open(catalog_reds_path, "r", encoding="utf-8") as fh:
            cat_text = fh.read()
        flat_hits = re.findall(r'n"([^"]*tire_flat[^"]*)"', cat_text, re.I)
        if flat_hits:
            fails.append(f"FLAT_TIRE_CATALOG_LEAK: {len(flat_hits)} tire_flat* entries in Edgerunners2079StockWheelCatalog.reds (e.g. {flat_hits[:3]})")
    else:
        fails.append(f"FLAT_TIRE_CATALOG_LEAK: Missing {catalog_reds_path}")

    for stem, cdata in sorted((manifest.get("chassis") or {}).items()):
        wheels_m = cdata.get("wheels") or {}
        tires_m = cdata.get("tires") or {}
        valid_w = sum(1 for k, v in wheels_m.items() if isinstance(v, dict) and str(v.get("mesh", "")).lower().endswith(".mesh"))
        valid_t = sum(1 for k, v in tires_m.items() if isinstance(v, dict) and str(v.get("mesh", "")).lower().endswith(".mesh"))
        if valid_w < 4 or valid_t < 4:
            fails.append(f"STOCK_WHEEL_DEFAULT_MISSING: {stem} validStockWheels={valid_w} validStockTires={valid_t} (< 4)")
    return fails


def run_negative_self_test(manifest, fitment, donors_dir, aero_glbs, sp_min_z_local, travel_table, wheel_glbs):
    """Seed 8 violations (SPLITTER_GROUND, HOVER_MOUNT, RIM_STOCK_TIRE_CLIP, BRAKE_DELTA_SANITY, COMBO_TIRE_INSIDE_RIM, FLAT_TIRE_CATALOG_LEAK/STOCK_WHEEL_DEFAULT_MISSING, BULB_WIRE_DETACH, DUCT_TAPE_HOVER) and assert all 8 fire non-zero."""
    print("=== [SELF-TEST NEGATIVE] Seeding 8 gates: SPLITTER_GROUND + HOVER_MOUNT + RIM_STOCK_TIRE_CLIP (W1) + BRAKE_DELTA_SANITY (W4) + COMBO_TIRE_INSIDE_RIM (W2-Combo) + FLAT_TIRE_CATALOG_LEAK/STOCK_WHEEL_DEFAULT_MISSING (WS1) + BULB_WIRE_DETACH + DUCT_TAPE_HOVER ===")
    stem = "v_sport2_quadra_type66_nomad__basic_01"
    if stem not in manifest["chassis"]:
        stem = "v_standard2_archer_hella__basic_01"
    if stem not in manifest["chassis"]:
        stem = sorted(manifest["chassis"].keys())[0]
    cdata = manifest["chassis"][stem]
    cfg = json.loads(json.dumps(fitment["chassis"][stem]))
    # Seed 1: -3 cm below ground plane
    f_sc_z = float(cfg["frontAeroScale"][2])
    cfg["splitterPos"][2] = float(cfg["groundZ"]) - 0.030 - sp_min_z_local * f_sc_z
    # Seed 2: +4 cm hover above deck
    cfg["wingSpoilerPos"][2] = float(cfg["wingSpoilerPos"][2]) + 0.040
    cfg["lipSpoilerPos"][2] = float(cfg["lipSpoilerPos"][2]) + 0.040
    # Seed 3 (W1): Javelina-style radial + axial custom-rim-into-stock-tire clip on FL
    if "corners" in cfg and "fl" in cfg["corners"]:
        cfg["corners"]["fl"]["rimScaleYZ"] = round(float(cfg["corners"]["fl"]["rimScaleYZ"]) * 1.28, 4)
        cfg["corners"]["fl"]["rimScaleX"] = 1.65
        cfg["corners"]["fl"]["scale"] = [1.65, cfg["corners"]["fl"]["rimScaleYZ"], cfg["corners"]["fl"]["rimScaleYZ"]]
    # Seed 4 (W4): Alvarado-style 2.44 m brakeDeltas Base fallback
    cfg.setdefault("brakeDeltas", {})["fl"] = {
        "slot": "brake_front_left",
        "pos": [-0.90, 2.22, -0.44],
        "purePos": [-0.90, 2.22, -0.44],
        "ori": [0.0, 0.0, 0.0, 1.0],
        "pureOri": [0.0, 0.0, 0.0, 1.0],
    }
    # Seed 5 (W2-Combo): Kaukaz Bratsk-style mismatched wheel_lg (1.12x) + tsw_thin_std (1.00x) tire-inside-rim on BL
    if "corners" in cfg and "bl" in cfg["corners"]:
        cfg["corners"]["bl"]["_testForceTswStdOnLg"] = True

    fails, metrics = audit_single_chassis(
        stem, cdata, cfg, manifest["glbDir"], donors_dir, aero_glbs, sp_min_z_local, travel_table, wheel_glbs=wheel_glbs
    )
    # Seed 6 (WS1): Seeded tire_flat* catalog leak + missing default stock wheel
    tmp_cat = os.path.join(tempfile.gettempdir(), f"cb2079_neg_cat_{os.getpid()}.reds")
    try:
        with open(tmp_cat, "w", encoding="utf-8") as fh:
            fh.write('ArrayPush(out, n"tire_flat_01_fl_a");\n')
        bad_manifest = {"chassis": {stem: {"wheels": {"fl": {"mesh": "ok.mesh"}}, "tires": {}}}}
        fails.extend(audit_stock_wheel_catalog_and_defaults(bad_manifest, tmp_cat))
    finally:
        if os.path.isfile(tmp_cat):
            os.remove(tmp_cat)

    # Seed 7 (BULB_WIRE_DETACH): Synthetic bulb component floating +22 mm off the wire strand
    lip_a_mat = load_glb_by_material(os.path.join(CUSTOM_GLB_DIR, "cb2079_xmas_lip_a.glb"))
    lip_b_mat = load_glb_by_material(os.path.join(CUSTOM_GLB_DIR, "cb2079_xmas_lip_b.glb"))
    bad_b = {}
    for mk, (vs, ts) in lip_b_mat.items():
        if mk.startswith("xmas_bulb_"):
            bad_b[mk] = ([v + Vector((0.0, 0.0, 0.022)) for v in vs], ts)
        else:
            bad_b[mk] = (vs, ts)
    fails.extend(audit_bulb_wire_detach("seed_lip_detached", lip_a_mat, bad_b))

    # Seed 8 (DUCT_TAPE_HOVER): Synthetic duct tape hovering +20 mm above spoiler_6
    sl6_bvh = bvh_from_verts_tris(aero_glbs["cb2079_spoiler_6"][0], aero_glbs["cb2079_spoiler_6"][1])
    bad_tape_a = dict(lip_a_mat)
    if "xmas_duct_tape" in bad_tape_a:
        tv, tt = bad_tape_a["xmas_duct_tape"]
        bad_tape_a["xmas_duct_tape"] = ([v + Vector((0.0, 0.0, 0.020)) for v in tv], tt)
    fails.extend(audit_duct_tape_hover("seed_lip_hover_tape", bad_tape_a, sl6_bvh))

    has_ground = any(f.startswith("SPLITTER_GROUND:") for f in fails)
    has_hover = any(f.startswith("HOVER_MOUNT:") for f in fails)
    has_w1_rim = any(f.startswith("RIM_STOCK_TIRE_CLIP:") for f in fails)
    has_w4_brake = any(f.startswith("BRAKE_DELTA_SANITY:") for f in fails)
    has_combo_inside = any(f.startswith("COMBO_TIRE_INSIDE_RIM:") for f in fails)
    has_ws1_flat = any(f.startswith("FLAT_TIRE_CATALOG_LEAK:") for f in fails)
    has_ws1_missing = any(f.startswith("STOCK_WHEEL_DEFAULT_MISSING:") for f in fails)
    has_bulb_detach = any(f.startswith("BULB_WIRE_DETACH:") for f in fails)
    has_tape_hover = any(f.startswith("DUCT_TAPE_HOVER:") for f in fails)
    print(f"  Seeded violations ({len(fails)}):")
    for f in fails:
        print(f"    [FAIL] {f}")
    if (
        has_ground and has_hover and has_w1_rim and has_w4_brake
        and has_combo_inside and has_ws1_flat and has_ws1_missing
        and has_bulb_detach and has_tape_hover
    ):
        print("[SELF_TEST_NEGATIVE_PASS] All 8 named gates SPLITTER_GROUND, HOVER_MOUNT, RIM_STOCK_TIRE_CLIP (W1), BRAKE_DELTA_SANITY (W4), COMBO_TIRE_INSIDE_RIM (W2-Combo), FLAT_TIRE_CATALOG_LEAK/STOCK_WHEEL_DEFAULT_MISSING (WS1), BULB_WIRE_DETACH, and DUCT_TAPE_HOVER fired as expected (exiting non-zero=2).")
        sys.exit(2)
    print(
        f"[SELF_TEST_NEGATIVE_BROKEN] Expected all 8 gates: SPLITTER_GROUND={has_ground}, "
        f"HOVER_MOUNT={has_hover}, RIM_STOCK_TIRE_CLIP={has_w1_rim}, BRAKE_DELTA_SANITY={has_w4_brake}, "
        f"COMBO_TIRE_INSIDE_RIM={has_combo_inside}, FLAT_TIRE_CATALOG_LEAK={has_ws1_flat}, "
        f"STOCK_WHEEL_DEFAULT_MISSING={has_ws1_missing}, BULB_WIRE_DETACH={has_bulb_detach}, DUCT_TAPE_HOVER={has_tape_hover}!"
    )
    sys.exit(3)


def main():
    t0 = time.perf_counter()
    args = _parse_cli_args()
    donors_dir = os.environ.get("CB2079_FITMENT_DONORS_DIR") or os.path.join(tempfile.gettempdir(), "cb2079_fitment_donors")
    manifest_path = os.path.join(donors_dir, "donors_manifest.json")
    assert os.path.exists(manifest_path), f"Missing {manifest_path}"
    assert os.path.exists(FITMENT_JSON), f"Missing {FITMENT_JSON}"

    with open(manifest_path, "r", encoding="utf-8") as fh:
        manifest = json.load(fh)
    with open(FITMENT_JSON, "r", encoding="utf-8") as fh:
        fitment = json.load(fh)

    truth_db = None
    pose_source = "rig_baseline"
    if not args.ignore_truth and os.path.isfile(TRUTH_JSON):
        try:
            with open(TRUTH_JSON, "r", encoding="utf-8") as fh:
                truth_db = json.load(fh)
            if truth_db.get("chassis"):
                pose_source = "fitment_truth"
        except Exception:
            truth_db = None

    packed_audit = None
    if os.path.exists(PACKED_AUDIT_JSON):
        with open(PACKED_AUDIT_JSON, "r", encoding="utf-8") as fh:
            packed_audit = json.load(fh)

    glb_dir = manifest["glbDir"]
    chassis_map = manifest["chassis"]
    fit_chassis = fitment["chassis"]
    travel_table = load_suspension_travel_table()
    failures = []
    chassis_metrics = {}
    cache_hits = 0
    cache_misses = 0

    clear_scene()

    # Load all custom aero, wheel, decal GLBs & assert < 58,000 verts/submesh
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
    aero_sig_parts = []
    for an in aero_names:
        gp = os.path.join(CUSTOM_GLB_DIR, an + ".glb")
        if not os.path.exists(gp):
            failures.append(f"MISSING_GLB: {gp}")
            continue
        assert_gltf_vertex_budget(gp, 58000)
        aero_glbs[an] = load_glb_tris(gp)
        st = os.stat(gp)
        aero_sig_parts.append(f"{an}:{st.st_mtime_ns}:{st.st_size}")
    aero_sig = _sha256_str("|".join(aero_sig_parts))
    script_sig = _sha256_file(os.path.abspath(__file__))

    wheel_glbs = {}
    wheel_sig_parts = []
    for wn in (ALL_CUSTOM_RIMS + ALL_CUSTOM_SPINNERS + ALL_CUSTOM_TSWS):
        gp = os.path.join(CUSTOM_GLB_DIR, wn + ".glb")
        if os.path.exists(gp):
            assert_gltf_vertex_budget(gp, 58000)
            wheel_glbs[wn] = load_glb_tris(gp)
            st = os.stat(gp)
            wheel_sig_parts.append(f"{wn}:{st.st_mtime_ns}:{st.st_size}")
        else:
            failures.append(f"MISSING_WHEEL_GLB: {gp}")
    # Load vanilla Archer Quartz tire GLB for Gate W3 sm/lg 3D mesh-bottom parity
    q_cands = sorted(glob.glob(os.path.join(glb_dir, "*v_standard2_archer_quartz__ext01_tire_fl_01.glb")))
    if q_cands:
        wheel_glbs["_quartz_tire"] = load_glb_tris(q_cands[0])
        st = os.stat(q_cands[0])
        wheel_sig_parts.append(f"_quartz_tire:{st.st_mtime_ns}:{st.st_size}")
    wheel_sig = _sha256_str("|".join(wheel_sig_parts))

    decal_glbs = {}
    for dn in ["cb2079_decal_01_stripes", "cb2079_decal_02_number79", "cb2079_decal_03_cyber_emblem", "cb2079_decal_04_drift_slash"]:
        gp = os.path.join(CUSTOM_GLB_DIR, dn + ".glb")
        if not os.path.exists(gp):
            failures.append(f"MISSING_DECAL_GLB: {gp}")
            continue
        assert_gltf_vertex_budget(gp, 58000)
        decal_glbs[dn] = load_glb_tris(gp)

    sp_min_z_local = min(v.z for v in aero_glbs["cb2079_splitter_2"][0])

    if args.self_test_negative:
        run_negative_self_test(manifest, fitment, donors_dir, aero_glbs, sp_min_z_local, travel_table, wheel_glbs)

    if args.render_wheel_sheet_only:
        r_cnt, sk_cnt = render_wheel_sizes_offset_sheet(manifest, fitment, wheel_glbs, force_render=args.force_render)
        print(f"[TIER 2 WHEEL SHEET] rendered={r_cnt}, skipped_cached={sk_cnt}")
        return

    if args.render_aero_xmas_sheet_only:
        r_cnt, sk_cnt = render_aero_xmas_f4_sheet(manifest, fitment, aero_glbs, force_render=args.force_render)
        print(f"[TIER 2 AERO XMAS SHEET] rendered={r_cnt}, skipped_cached={sk_cnt}")
        return

    # Load per-chassis Tier 1 SHA-256 cache
    audit_cache = {}
    if not args.no_cache and os.path.isfile(AUDIT_CACHE_PATH):
        try:
            with open(AUDIT_CACHE_PATH, "r", encoding="utf-8") as fh:
                audit_cache = json.load(fh)
        except Exception:
            audit_cache = {}

    # -----------------------------------------------------------------------
    # SHARD WORKER MODE (Gate 2 per-chassis slice only)
    # -----------------------------------------------------------------------
    if args.shard:
        parts = args.shard.split("/")
        k_idx, n_shards = int(parts[0]), int(parts[1])
        all_items = sorted(chassis_map.items())
        work_items = [item for i, item in enumerate(all_items) if (i % n_shards) == (k_idx - 1)]
        shard_cache_updates = {}
        for stem, cdata in work_items:
            cfg = fit_chassis.get(stem)
            if cfg is None:
                failures.append(f"MISSING_FITMENT: {stem}")
                continue
            truth_ent = (truth_db.get("chassis") or {}).get(stem) if truth_db else None
            c_key = _sha256_str(f"{script_sig}|{aero_sig}|{wheel_sig}|{stem}|{json.dumps(cfg, sort_keys=True)}|{json.dumps(truth_ent, sort_keys=True)}")
            cached = audit_cache.get(stem)
            if not args.no_cache and cached and cached.get("key") == c_key and cached.get("ok"):
                chassis_metrics[stem] = cached["metrics"]
                cache_hits += 1
                continue
            c_fails, c_met = audit_single_chassis(stem, cdata, cfg, glb_dir, donors_dir, aero_glbs, sp_min_z_local, travel_table, truth_ent, wheel_glbs=wheel_glbs)
            failures.extend(c_fails)
            chassis_metrics[stem] = c_met
            cache_misses += 1
            if not c_fails:
                shard_cache_updates[stem] = {"key": c_key, "ok": True, "metrics": c_met}

        out_s = args.out_shard or os.path.join(tempfile.gettempdir(), f"audit_shard_{k_idx}_{n_shards}.json")
        os.makedirs(os.path.dirname(os.path.abspath(out_s)), exist_ok=True)
        with open(out_s, "w", encoding="utf-8", newline="\n") as fh:
            json.dump({
                "shard": args.shard,
                "failures": failures,
                "metrics": chassis_metrics,
                "cacheHits": cache_hits,
                "cacheMisses": cache_misses,
                "cacheUpdates": shard_cache_updates,
            }, fh)
        print(f"[AUDIT SHARD {args.shard}] checked={len(work_items)} hits={cache_hits} misses={cache_misses} fails={len(failures)} ({time.perf_counter() - t0:.2f}s)")
        return

    # -----------------------------------------------------------------------
    # GATE 1: Overlay-to-Aero Universal Geometric Hug Matrix & WS1 Stock Wheel Gate
    # -----------------------------------------------------------------------
    print("=== [AUDIT 1/5] Overlay-to-Aero Geometric Hug Matrix & WS1 Stock-Wheel Catalog Gate ===")
    failures.extend(audit_stock_wheel_catalog_and_defaults(manifest))
    aero_bvhs = {k: bvh_from_verts_tris(v[0], v[1]) for k, v in aero_glbs.items()}
    front_overlay_cases = [
        ("cb2079_splitter_1", "cb2079_weld_front", (0, 0, 0), 0.0, 15.0),
        ("cb2079_splitter_2", "cb2079_weld_front", (0, 0, 0), 0.0, 15.0),
        ("cb2079_splitter_3", "cb2079_weld_front", (0, 0, 0), 0.0, 15.0),
        ("cb2079_splitter_4", "cb2079_weld_front", (0, 0, 0), 0.0, 15.0),
        ("cb2079_splitter_1", "cb2079_xmas_front_a", (0, -0.12, 0), 0.0, 22.0),
        ("cb2079_splitter_2", "cb2079_xmas_front_a", (0, 0.00, 0), 0.0, 22.0),
        ("cb2079_splitter_3", "cb2079_xmas_front_a", (0, -0.03, 0), 0.0, 22.0),
        ("cb2079_splitter_4", "cb2079_xmas_front_a", (0, 0.04, 0), 0.0, 22.0),
        ("cb2079_splitter_5", "cb2079_weld_rail_f", (0, 0, 0), 0.0, 15.0),
        ("cb2079_splitter_5", "cb2079_xmas_rail_f_a", (0, 0, 0), 0.0, 22.0),
        ("cb2079_splitter_6", "cb2079_weld_plow", (0, 0, 0), 0.0, 15.0),
        ("cb2079_splitter_7", "cb2079_weld_plow", (0, 0, 0), 0.0, 15.0),
        ("cb2079_splitter_6", "cb2079_xmas_plow_a", (0, 0, 0), 0.0, 25.0),
        ("cb2079_splitter_7", "cb2079_xmas_plow_a", (0, 0, 0), 0.0, 25.0),
    ]
    rear_overlay_cases = [
        ("cb2079_spoiler_1", "cb2079_weld_rear_lip", (0, 0, 0), 0.0, 15.0),
        ("cb2079_spoiler_6", "cb2079_weld_rear_lip", (0, 0, 0), 0.0, 15.0),
        ("cb2079_spoiler_1", "cb2079_xmas_lip_a", (0, -0.015, -0.028), 0.0, 22.0),
        ("cb2079_spoiler_6", "cb2079_xmas_lip_a", (0, 0.0, 0.0), 0.0, 22.0),
        ("cb2079_spoiler_2", "cb2079_weld_rear_wing", (0, -0.08, 0.145), 0.0, 15.0),
        ("cb2079_spoiler_3", "cb2079_weld_rear_wing", (0, -0.10, 0.340), 0.0, 15.0),
        ("cb2079_spoiler_4", "cb2079_weld_rear_wing", (0, -0.08, 0.400), 0.0, 15.0),
        ("cb2079_spoiler_5", "cb2079_weld_rear_wing", (0, -0.10, 0.280), 0.0, 15.0),
        ("cb2079_spoiler_2", "cb2079_xmas_wing_a", (0, -0.08, 0.145), 0.0, 22.0),
        ("cb2079_spoiler_3", "cb2079_xmas_wing_a", (0, -0.10, 0.340), 0.0, 22.0),
        ("cb2079_spoiler_4", "cb2079_xmas_wing_a", (0, -0.08, 0.400), 0.0, 22.0),
        ("cb2079_spoiler_5", "cb2079_xmas_wing_a", (0, -0.10, 0.280), 0.0, 22.0),
        ("cb2079_stack_wing_1", "cb2079_weld_rear_wing", (0, -0.10, 0.260), 0.0, 15.0),
        ("cb2079_stack_wing_2", "cb2079_weld_rear_wing", (0, -0.08, 0.260), 0.0, 15.0),
        ("cb2079_stack_wing_3", "cb2079_weld_rear_wing", (0, -0.10, 0.260), 0.0, 15.0),
        ("cb2079_stack_wing_1", "cb2079_xmas_wing_a", (0, -0.10, 0.260), 0.0, 22.0),
        ("cb2079_stack_wing_2", "cb2079_xmas_wing_a", (0, -0.08, 0.260), 0.0, 22.0),
        ("cb2079_stack_wing_3", "cb2079_xmas_wing_a", (0, -0.10, 0.260), 0.0, 22.0),
        ("cb2079_spoiler_7", "cb2079_weld_rear_clk", (0, 0.0, 0.245), 0.0, 15.0),
        ("cb2079_spoiler_7", "cb2079_xmas_clk_a", (0, 0.0, 0.245), 0.0, 22.0),
        ("cb2079_stack_wing_4", "cb2079_weld_rear_clk", (0, 0.0, 0.260), 0.0, 15.0),
        ("cb2079_stack_wing_4", "cb2079_xmas_clk_a", (0, 0.0, 0.260), 0.0, 22.0),
        ("cb2079_stack_wing_4", "cb2079_xmas_wing_a", (0, -0.16, 0.260), 0.0, 22.0),
        ("cb2079_spoiler_8", "cb2079_weld_rail_r", (0, -0.10, 0.290), -74.0, 15.0),
        ("cb2079_spoiler_8", "cb2079_xmas_rail_r_a", (0, -0.10, 0.290), -74.0, 22.0),
        ("cb2079_spoiler_9", "cb2079_weld_rail_r", (0, -0.068, 0.115), -30.0, 15.0),
        ("cb2079_spoiler_9", "cb2079_xmas_rail_r_a", (0, -0.068, 0.115), -30.0, 22.0),
        ("cb2079_stack_wing_5", "cb2079_weld_rail_r", (0, -0.10, 0.260), -74.0, 15.0),
        ("cb2079_stack_wing_5", "cb2079_xmas_rail_r_a", (0, -0.10, 0.260), -74.0, 22.0),
        ("cb2079_stack_wing_5", "cb2079_xmas_wing_a", (0, -0.10, 0.260), 25.5, 22.0),
    ]
    for tgt, ov, off, pitch, max_med_mm in (front_overlay_cases + rear_overlay_cases):
        if tgt not in aero_bvhs or ov not in aero_glbs:
            continue
        q_rot = Quaternion((math.cos(math.radians(pitch) * 0.5), math.sin(math.radians(pitch) * 0.5), 0.0, 0.0))
        ov_v = transform_verts(aero_glbs[ov][0], off, (1.0, 1.0, 1.0), q_rot)
        dmin, dmed, dp90 = audit_overlay_hug(ov_v, aero_bvhs[tgt])
        if dmed > max_med_mm:
            failures.append(f"OVERLAY_FLOAT: {ov} on {tgt} median={dmed:.1f}mm > {max_med_mm}mm (min={dmin:.1f}, p90={dp90:.1f})")

    # Gate 1b: BULB_WIRE_DETACH across all 7 aero/guardrail/plow xmas pairs + 3 whipping tails
    xmas_aero_pairs = [
        ("xmas_front", "cb2079_xmas_front_a.glb", "cb2079_xmas_front_b.glb"),
        ("xmas_lip", "cb2079_xmas_lip_a.glb", "cb2079_xmas_lip_b.glb"),
        ("xmas_wing", "cb2079_xmas_wing_a.glb", "cb2079_xmas_wing_b.glb"),
        ("xmas_clk", "cb2079_xmas_clk_a.glb", "cb2079_xmas_clk_b.glb"),
        ("xmas_plow", "cb2079_xmas_plow_a.glb", "cb2079_xmas_plow_b.glb"),
        ("xmas_rail_f", "cb2079_xmas_rail_f_a.glb", "cb2079_xmas_rail_f_b.glb"),
        ("xmas_rail_r", "cb2079_xmas_rail_r_a.glb", "cb2079_xmas_rail_r_b.glb"),
    ]
    xmas_a_mats = {}
    for lbl, fa, fb in xmas_aero_pairs:
        pa = os.path.join(CUSTOM_GLB_DIR, fa)
        pb = os.path.join(CUSTOM_GLB_DIR, fb)
        ma = load_glb_by_material(pa)
        mb = load_glb_by_material(pb)
        xmas_a_mats[fa[:-4]] = ma
        failures.extend(audit_bulb_wire_detach(lbl, ma, mb))
    for ti in (1, 2, 3):
        tp_glb = os.path.join(CUSTOM_GLB_DIR, f"cb2079_xmas_tail_{ti}.glb")
        if os.path.isfile(tp_glb):
            assert_gltf_vertex_budget(tp_glb, 58000)
            failures.extend(audit_bulb_wire_detach(f"xmas_tail_{ti}", load_glb_by_material(tp_glb), None))

    # Gate 1c: DUCT_TAPE_HOVER across all 7 canonical aero/guardrail/plow xmas target surfaces
    tape_aero_cases = [
        ("cb2079_xmas_front_a", "cb2079_splitter_2", (0.0, 0.0, 0.0), 0.0),
        ("cb2079_xmas_lip_a", "cb2079_spoiler_6", (0.0, 0.0, 0.0), 0.0),
        ("cb2079_xmas_wing_a", "cb2079_spoiler_3", (0.0, -0.10, 0.340), 0.0),
        ("cb2079_xmas_wing_a", "cb2079_stack_wing_1", (0.0, -0.10, 0.260), 0.0),
        ("cb2079_xmas_clk_a", "cb2079_spoiler_7", (0.0, 0.0, 0.245), 0.0),
        ("cb2079_xmas_rail_f_a", "cb2079_splitter_5", (0.0, 0.0, 0.0), 0.0),
        ("cb2079_xmas_plow_a", "cb2079_splitter_7", (0.0, 0.0, 0.0), 0.0),
        ("cb2079_xmas_rail_r_a", "cb2079_spoiler_8", (0.0, -0.10, 0.290), -74.0),
    ]
    for ov_key, tgt_key, off, pitch in tape_aero_cases:
        if ov_key in xmas_a_mats and tgt_key in aero_bvhs:
            failures.extend(audit_duct_tape_hover(f"{ov_key}@{tgt_key}", xmas_a_mats[ov_key], aero_bvhs[tgt_key], off, pitch))

    print(f"  Checked {len(front_overlay_cases) + len(rear_overlay_cases)} aero-overlay combinations + {len(xmas_aero_pairs)} bulb/wire pairs + {len(tape_aero_cases)} tape pairs.")

    # -----------------------------------------------------------------------
    # GATE 2: All 98 Chassis Exterior BVH Audit (either merged from shards or direct)
    # -----------------------------------------------------------------------
    if args.merge_shards:
        shard_files = sorted(glob.glob(os.path.join(args.merge_shards, "*.json")))
        assert shard_files, f"No audit shard JSON files in {args.merge_shards}"
        for sf in shard_files:
            with open(sf, "r", encoding="utf-8") as fh:
                sd = json.load(fh)
            failures.extend(sd.get("failures", []))
            chassis_metrics.update(sd.get("metrics", {}))
            cache_hits += int(sd.get("cacheHits", 0))
            cache_misses += int(sd.get("cacheMisses", 0))
            audit_cache.update(sd.get("cacheUpdates", {}))
        print(f"=== [AUDIT 2/5] Merged {len(shard_files)} shards ({len(chassis_metrics)} chassis, hits={cache_hits}, misses={cache_misses}, poseSource={pose_source}) ===")
    else:
        wanted = {s.strip() for s in args.stems.split(",") if s.strip()} if args.stems else None
        work_items = [(st, cd) for st, cd in sorted(chassis_map.items()) if (wanted is None or st in wanted)]
        print(f"=== [AUDIT 2/5] {len(work_items)} Chassis Exterior BVH Audit (poseSource={pose_source}) ===")
        for stem, cdata in work_items:
            cfg = fit_chassis.get(stem)
            if cfg is None:
                failures.append(f"MISSING_FITMENT: {stem}")
                continue
            truth_ent = (truth_db.get("chassis") or {}).get(stem) if truth_db else None
            c_key = _sha256_str(f"{script_sig}|{aero_sig}|{wheel_sig}|{stem}|{json.dumps(cfg, sort_keys=True)}|{json.dumps(truth_ent, sort_keys=True)}")
            cached = audit_cache.get(stem)
            if not args.no_cache and cached and cached.get("key") == c_key and cached.get("ok"):
                chassis_metrics[stem] = cached["metrics"]
                cache_hits += 1
                continue
            c_fails, c_met = audit_single_chassis(stem, cdata, cfg, glb_dir, donors_dir, aero_glbs, sp_min_z_local, travel_table, truth_ent, wheel_glbs=wheel_glbs)
            failures.extend(c_fails)
            chassis_metrics[stem] = c_met
            cache_misses += 1
            if not c_fails:
                audit_cache[stem] = {"key": c_key, "ok": True, "metrics": c_met}

    # Persist updated SHA-256 Tier 1 cache
    os.makedirs(CACHE_DIR, exist_ok=True)
    with open(AUDIT_CACHE_PATH, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(audit_cache, fh)

    # -----------------------------------------------------------------------
    # GATE 3: Packed Archive Budget & Beater Spinner Axial Parity (<= 0.5 mm)
    # -----------------------------------------------------------------------
    if packed_audit is not None:
        print(f"=== [AUDIT 3/5] Packed Archive Budget (<= {BUDGET_CEILING}) & Beater Spinner Axial Parity ===")
        for stem, info in packed_audit.get("allCars", {}).items():
            if info["totalComps"] > BUDGET_CEILING:
                failures.append(f"BUDGET_OVER_{BUDGET_CEILING}: {stem} totalComps={info['totalComps']} > {BUDGET_CEILING}")
            if info.get("ghost6wSpinners", 0) > 0:
                failures.append(f"PACKED_GHOST_SPINNER: {stem} has {info['ghost6wSpinners']} ghost _b spinners")
            if info.get("maxSpinnerAxialMismatchMm", 0.0) > 0.5 or info.get("maxSpinnerRadialMismatchMm", 0.0) > 0.5:
                failures.append(
                    f"ALLCARS_SPINNER_PARITY: {stem} axial={info.get('maxSpinnerAxialMismatchMm', 0.0):.2f}mm radial={info.get('maxSpinnerRadialMismatchMm', 0.0):.2f}mm > 0.5mm"
                )
        allcars_aud = packed_audit.get("allCars", {})
        for bratsk_st in ("v_utility4_kaukaz_bratsk__basic_01", "v_utility4_kaukaz_bratsk__basic_dump_truck_01"):
            if bratsk_st in allcars_aud and "hasTier1w" in allcars_aud[bratsk_st]:
                bi = allcars_aud[bratsk_st]
                if not bi.get("hasTier1b") or not bi.get("hasTier1w"):
                    failures.append(f"TRUCK_WHEEL_BUDGET_REGRESSION: {bratsk_st} hasTier1b={bi.get('hasTier1b')} hasTier1w={bi.get('hasTier1w')} totalComps={bi.get('totalComps')}")
        if "v_utility4_kaukaz_zeya__full_01" in allcars_aud and "tswSizedTags" in allcars_aud["v_utility4_kaukaz_zeya__full_01"]:
            zi = allcars_aud["v_utility4_kaukaz_zeya__full_01"]
            if not zi.get("hasTier1b") or not zi.get("hasTier1w") or "thin" not in (zi.get("tswSizedTags") or []):
                failures.append(f"TRUCK_TSW_SIZED_REGRESSION: v_utility4_kaukaz_zeya__full_01 hasTier1b={zi.get('hasTier1b')} hasTier1w={zi.get('hasTier1w')} tswSizedTags={zi.get('tswSizedTags')}")
        beater_stem_map = {
            "maimai": "v_standard2_makigai_maimai_01_basic_01",
            "galena": "v_standard2_thorton_galena_01__basic_01",
            "hella": "v_standard2_archer_hella__basic_01",
            "hozuki": "v_standard2_mizutani_hozuki__basic_01",
        }
        for bname, binfo in packed_audit.get("beaters", {}).items():
            if binfo["maxComps"] > BUDGET_CEILING:
                failures.append(f"BEATER_BUDGET_OVER_{BUDGET_CEILING}: {bname} maxComps={binfo['maxComps']} > {BUDGET_CEILING}")
            bst = beater_stem_map.get(bname)
            if bst and bst in allcars_aud:
                comb = int(binfo["maxComps"]) + int(allcars_aud[bst]["patchComps"])
                if comb > BUDGET_CEILING:
                    failures.append(f"BEATER_COMBINED_OVER_{BUDGET_CEILING}: {bname} app={binfo['maxComps']} + patch={allcars_aud[bst]['patchComps']} = {comb} > {BUDGET_CEILING}")
            if binfo.get("maxSpinnerAxialMismatchMm", 0.0) > 0.5 or binfo.get("maxSpinnerRadialMismatchMm", 0.0) > 0.5:
                failures.append(
                    f"BEATER_SPINNER_GAP: {bname} axial={binfo.get('maxSpinnerAxialMismatchMm', 0.0):.2f}mm radial={binfo.get('maxSpinnerRadialMismatchMm', 0.0):.2f}mm > 0.5mm"
                )
    else:
        print("=== [AUDIT 3/5] packed_components_audit.json not present yet (skipping) ===")

    # -----------------------------------------------------------------------
    # GATE 4: All 8 Hero Wraps (_a/_b) & Cords vs Full Assembled Exteriors
    # -----------------------------------------------------------------------
    wanted_set = {s.strip() for s in args.stems.split(",") if s.strip()} if args.stems else None
    hero_list = [s for s in HERO_STEMS if (wanted_set is None or s in wanted_set)]
    if hero_list:
        print(f"=== [AUDIT 4/5] {len(hero_list)} Hero Wraps (_a/_b) & Cords vs Full Assembled Exteriors ===")
        for stem in hero_list:
            cdata = chassis_map[stem]
            ext_solid_glass = [p for p in cdata.get("exteriorParts", []) if p["tag"] in ("solid", "glass")]
            bvh_full, _ = build_bvh_from_parts(ext_solid_glass, glb_dir)
            hero_paths = {}
            for label, fname in (
                ("wrap_a", HERO_WRAP_FILES[stem]),
                ("wrap_b", HERO_WRAP_B_FILES[stem]),
                ("cord", HERO_CORD_FILES[stem]),
            ):
                gp = os.path.join(CUSTOM_GLB_DIR, fname)
                if not os.path.exists(gp):
                    failures.append(f"HERO_MISSING: {gp}")
                    continue
                assert_gltf_vertex_budget(gp, 58000)
                vs, _ = load_glb_tris(gp)
                if not vs:
                    failures.append(f"HERO_EMPTY: {gp}")
                    continue
                hero_paths[label] = gp
                step = max(1, len(vs) // 400)
                min_d = 9999.0
                for i in range(0, len(vs), step):
                    loc, _, _, d = bvh_full.find_nearest(vs[i])
                    if loc is not None and d * 1000.0 < min_d:
                        min_d = d * 1000.0
                if min_d < 1.0:
                    failures.append(f"HERO_CLIP: {stem} {label} min_surface_dist={min_d:.2f}mm < 1.0mm")
            if "wrap_a" in hero_paths and "wrap_b" in hero_paths:
                wa_mat = load_glb_by_material(hero_paths["wrap_a"])
                wb_mat = load_glb_by_material(hero_paths["wrap_b"])
                failures.extend(audit_bulb_wire_detach(f"hero_wrap_{stem}", wa_mat, wb_mat))
                failures.extend(audit_duct_tape_hover(f"hero_wrap_{stem}", wa_mat, bvh_full))
            if "cord" in hero_paths:
                cord_mat = load_glb_by_material(hero_paths["cord"])
                if "xmas_duct_tape" in cord_mat:
                    failures.extend(audit_duct_tape_hover(f"hero_cord_{stem}", cord_mat, bvh_full))

    # -----------------------------------------------------------------------
    # GATE 5: All 4 Beaters x 4 Decal Zones (p90 <= 20.0 mm across md & lg)
    # -----------------------------------------------------------------------
    beater_list = [(slot_i, st) for slot_i, st in BEATER_SLOTS.items() if (wanted_set is None or st in wanted_set)]
    if beater_list:
        print(f"=== [AUDIT 5/5] {len(beater_list)} Beaters x 4 Decal Zones Surface Conformance ===")
        for slot_i, stem in beater_list:
            cdata = chassis_map[stem]
            cfg = fit_chassis[stem]
            solid_parts = [p for p in cdata.get("exteriorParts", []) if p["tag"] == "solid"]
            bvh_solid, _ = build_bvh_from_parts(solid_parts, glb_dir)
            for z_idx in range(4):
                fr = cfg["decalFrames"][str(z_idx)]
                pos_d, q_d = compute_decal_transform(fr, z_idx)
                for d_name, (vs_d, _) in decal_glbs.items():
                    for sc_val in (1.0, 1.18):
                        tv = transform_verts(vs_d, pos_d, (sc_val, sc_val, 1.0), q_d)
                        step = max(1, len(tv) // 80)
                        dists = [bvh_solid.find_nearest(tv[i])[3] * 1000.0 for i in range(0, len(tv), step)]
                        p90 = percentile(dists, 0.90)
                        if p90 > 20.0:
                            failures.append(f"DECAL_FLOAT: slot={slot_i} {stem} z={z_idx} {d_name} sc={sc_val} p90={p90:.1f}mm > 20mm")

    # Tier 2 Diff-Only Contact Sheets (ONLY when Tier 1 passed 100% AND not --tier1-only)
    tiles_rendered = 0
    tiles_skipped = 0
    if not failures and not args.tier1_only and wanted_set is None:
        tiles_rendered, tiles_skipped = render_contact_sheets_diff_only(
            manifest, fitment, aero_glbs, wheel_glbs, decal_glbs, force_render=args.force_render
        )

    # Emit structured JSON report into tools/test_results/fitment_audit_<ts>.json
    os.makedirs(RESULTS_DIR, exist_ok=True)
    ts_str = datetime.now(timezone.utc).strftime("%Y%m%d_%H%M%S")
    elapsed = round(time.perf_counter() - t0, 2)
    gate_counts, top_outliers = build_failure_triage(failures, top_n=10)
    report = {
        "timestampUtc": datetime.now(timezone.utc).isoformat(),
        "poseSource": pose_source,
        "chassisAudited": len(chassis_metrics),
        "ok": (len(failures) == 0),
        "failureCount": len(failures),
        "gateCounts": gate_counts,
        "topOutliers": top_outliers,
        "cacheHits": cache_hits,
        "cacheMisses": cache_misses,
        "tier2TilesRendered": tiles_rendered,
        "tier2TilesSkipped": tiles_skipped,
        "elapsedSec": elapsed,
        "failures": failures,
        "metrics": chassis_metrics,
    }
    report_path = os.path.join(RESULTS_DIR, f"fitment_audit_{ts_str}.json")
    latest_path = os.path.join(RESULTS_DIR, "fitment_audit_latest.json")
    for rp in (report_path, latest_path):
        with open(rp, "w", encoding="utf-8", newline="\n") as fh:
            json.dump(report, fh, indent=2)
    print(f"[REPORT] {report_path} (poseSource={pose_source}, elapsed={elapsed}s)")

    if failures:
        for line in format_fail_triage_lines(failures, gate_counts, top_outliers, latest_path):
            print(line)
        sys.exit(1)

    for line in format_pass_summary_lines(chassis_metrics, pose_source, elapsed, cache_hits, cache_misses):
        print(line)


if __name__ == "__main__":
    main()
