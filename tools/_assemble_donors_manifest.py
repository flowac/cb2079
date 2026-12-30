#!/usr/bin/env python3
"""
Cyberpunk 2079 (Patch 2.51) - Fast Stdlib Python Donor Reference Scanner & Manifest Assembler.

Replaces PowerShell 5.1's slow ConvertFrom-Json/ConvertTo-Json loops in tools/extract_allcars_donors.ps1
with pure stdlib Python (~2-4s end-to-end) while preserving exact SE(3) math, parent-chain resolution,
component classification, StockWheelCatalog, completeness assertions, and donors_manifest.json schema.
"""

import argparse
from concurrent.futures import ProcessPoolExecutor
import hashlib
import json
import math
import os
import re
import sys
import uuid

MESH_COMP_TYPES = {
    "entPhysicalMeshComponent",
    "entMeshComponent",
    "entSkinnedMeshComponent",
    "entMorphTargetSkinnedMeshComponent",
}

BEATER_STEMS = {
    "v_standard2_makigai_maimai_01_basic_01",
    "v_standard2_thorton_galena_01__basic_01",
    "v_standard2_archer_hella__basic_01",
    "v_standard2_mizutani_hozuki__basic_01",
}

SLOT_TO_CORNER = {
    "wheel_front_left": "fl",
    "wheel_front_right": "fr",
    "wheel_back_left": "bl",
    "wheel_back_right": "br",
    "wheel_front_left_b": "flb",
    "wheel_front_right_b": "frb",
    "wheel_back_left_b": "blb",
    "wheel_back_right_b": "brb",
}

BRAKE_CORNER_ALL = [
    ("fl",  "wheel_front_left",    "brake_front_left",    "primary"),
    ("fr",  "wheel_front_right",   "brake_front_right",   "primary"),
    ("bl",  "wheel_back_left",     "brake_back_left",     "primary"),
    ("br",  "wheel_back_right",    "brake_back_right",    "primary"),
    ("flb", "wheel_front_left_b",  "brake_front_left_b",  "front_b"),
    ("frb", "wheel_front_right_b", "brake_front_right_b", "front_b"),
    ("blb", "wheel_back_left_b",   "brake_back_left_b",   "rear_b"),
    ("brb", "wheel_back_right_b",  "brake_back_right_b",  "rear_b"),
]

KEY_SLOT_NAMES = [
    "wheel_front_left", "wheel_front_right", "wheel_back_left", "wheel_back_right",
    "wheel_front_left_b", "wheel_front_right_b", "wheel_back_left_b", "wheel_back_right_b",
    "bumper_front_b", "bumper_back_b", "hood_a", "trunk_a",
]

# Precompiled regexes mirroring Classify-MeshComponent & appearance scoring
RE_SPARE_CN = re.compile(r"(spare|rack|cargo_wheel|trunk_wheel|roof_wheel|holder|carrier|backpack|decor)")
RE_SPARE_FILE = re.compile(r"(spare|rack|carrier)")
RE_WHEEL_SLOT = re.compile(r"^wheel_(front|back)_(left|right)(_[a-z])?$")
RE_AXLE_SLOT = re.compile(r"^(swingarm|axle|suspension|hub|brake)_")
RE_WHEEL_LIKE_CN = re.compile(r"(^|_)(wheel|rim|hubcap|tire|tyre|sidewall|tread)(_|$|\d)")
RE_WHEEL_LIKE_FILE = re.compile(r"__(ext\d+_)?(wheel|rim|hubcap|tire|tyre|sidewall)")
RE_TIRE_LIKE = re.compile(r"(tire|tyre|sidewall|_shadow|rubber|tread)")
RE_WHEEL_BOUND = re.compile(r"^(wheel|tire)_")

RE_IGNORE_CN = re.compile(
    r"(_shadow$|shadow_|^shadow|proxy|interior|int01|^int_|cockpit|seat|dash|steering|"
    r"mirror_int|ui_|decal|sticker|logo|badge|emblem|license|plate|fx_|vfx|collider|collision|"
    r"decoset|trash|bottle|ammo|fusebox|fuse_box|pipe_l|cloth|wreck|burnt|destroyed|damage_proxy|"
    r"headlight_cone|light_cone|wiper|bobble_head|junk_fuelcell|braindance|monitor_arm|neo_milit|"
    r"military_case|attachment_antenna|^w_club|^i1_00|^t0_00)"
)
RE_IGNORE_FILE = re.compile(
    r"(_shadow$|proxy|int01|interior|cockpit|seat|steering|dashboard|decal|sticker|logo|badge|"
    r"plate|fx_|vfx|collider|wreck|burnt|destroyed|wiper|bobble_head|baseball_bat|weyland_bag|"
    r"fuelcell|braindance|monitor_arm|medical_device|military_case)"
)
RE_CALIPER_CN = re.compile(r"(brake_caliper|caliper|brake_disc|brake_rotor|(^|_)disc(_|\d|$)|(^|_)rotor(_|\d|$))")
RE_CALIPER_FILE = re.compile(r"(brake_caliper|caliper|brake_disc|brake_rotor)")
RE_GLASS = re.compile(r"(glass|window|windshield|windscreen)")
RE_SPOILER_CN = re.compile(r"(spoiler|rear_wing|ducktail|^wing(_|[0-9]|$))")
RE_SPOILER_FILE = re.compile(r"(spoiler|rear_wing|ducktail|_wing_)")
RE_SPOILER_EXCL = re.compile(r"(body|bumper|trunk|hood|door|swingarm|mirror)")
RE_LIGHT_CN = re.compile(r"(light|lamp|beacon|siren|flasher|blink|indicator)")
RE_LIGHT_EXCL = re.compile(r"(body|bumper|hood|trunk|door|fender|roof|cab)")

RE_LID_CN = re.compile(r"(^|_)(hood|trunk|frunk|bonnet)(_|\d|$)", re.IGNORECASE)
RE_LID_MESH = re.compile(r"__ext\d+_(hood|trunk|frunk)_", re.IGNORECASE)
RE_WRECK_APP = re.compile(r"(wreck|burnt|burned|destroyed|damaged|dead|corpse|holo|empty|test|dummy)")
RE_BASIC_APP = re.compile(r"(basic|urban|standard|default)")
RE_BEATER_CLUTTER = re.compile(
    r"^(decoset|bottle_|box_|t0_002_|large_fusebox|trash|can_|cup_|bag_|cables_|cable_|sticker_|decal_)",
    re.IGNORECASE,
)
RE_6W_FRONT_STEM = re.compile(r"(alvarado|hellhound|bratsk)", re.IGNORECASE)
RE_6W_REAR_STEM = re.compile(r"(merrimac|behemoth)", re.IGNORECASE)
RE_INC_ENT = re.compile(r"\\vehicles\\.*\.ent$", re.IGNORECASE)


def get_short_hash(text: str) -> str:
    return hashlib.sha256(text.lower().encode("utf-8")).hexdigest()[:12]


def se3_identity():
    return [
        1.0, 0.0, 0.0, 0.0,
        0.0, 1.0, 0.0, 0.0,
        0.0, 0.0, 1.0, 0.0,
        0.0, 0.0, 0.0, 1.0,
    ]


def se3_from_trs(tx, ty, tz, qi, qj, qk, qr, sx, sy, sz):
    n = math.sqrt(qi * qi + qj * qj + qk * qk + qr * qr)
    if n < 1e-12:
        qi, qj, qk, qr = 0.0, 0.0, 0.0, 1.0
    else:
        qi /= n
        qj /= n
        qk /= n
        qr /= n

    xx, yy, zz = qi * qi, qj * qj, qk * qk
    xy, xz, yz = qi * qj, qi * qk, qj * qk
    wx, wy, wz = qr * qi, qr * qj, qr * qk

    r00 = 1.0 - 2.0 * (yy + zz)
    r01 = 2.0 * (xy - wz)
    r02 = 2.0 * (xz + wy)

    r10 = 2.0 * (xy + wz)
    r11 = 1.0 - 2.0 * (xx + zz)
    r12 = 2.0 * (yz - wx)

    r20 = 2.0 * (xz - wy)
    r21 = 2.0 * (yz + wx)
    r22 = 1.0 - 2.0 * (xx + yy)

    return [
        r00 * sx, r01 * sy, r02 * sz, tx,
        r10 * sx, r11 * sy, r12 * sz, ty,
        r20 * sx, r21 * sy, r22 * sz, tz,
        0.0,      0.0,      0.0,      1.0,
    ]


def se3_mul(a, b):
    return [
        a[0] * b[0] + a[1] * b[4] + a[2] * b[8] + a[3] * b[12],
        a[0] * b[1] + a[1] * b[5] + a[2] * b[9] + a[3] * b[13],
        a[0] * b[2] + a[1] * b[6] + a[2] * b[10] + a[3] * b[14],
        a[0] * b[3] + a[1] * b[7] + a[2] * b[11] + a[3] * b[15],

        a[4] * b[0] + a[5] * b[4] + a[6] * b[8] + a[7] * b[12],
        a[4] * b[1] + a[5] * b[5] + a[6] * b[9] + a[7] * b[13],
        a[4] * b[2] + a[5] * b[6] + a[6] * b[10] + a[7] * b[14],
        a[4] * b[3] + a[5] * b[7] + a[6] * b[11] + a[7] * b[15],

        a[8] * b[0] + a[9] * b[4] + a[10] * b[8] + a[11] * b[12],
        a[8] * b[1] + a[9] * b[5] + a[10] * b[9] + a[11] * b[13],
        a[8] * b[2] + a[9] * b[6] + a[10] * b[10] + a[11] * b[14],
        a[8] * b[3] + a[9] * b[7] + a[10] * b[11] + a[11] * b[15],

        a[12] * b[0] + a[13] * b[4] + a[14] * b[8] + a[15] * b[12],
        a[12] * b[1] + a[13] * b[5] + a[14] * b[9] + a[15] * b[13],
        a[12] * b[2] + a[13] * b[6] + a[14] * b[10] + a[15] * b[14],
        a[12] * b[3] + a[13] * b[7] + a[14] * b[11] + a[15] * b[15],
    ]


def se3_inv_affine(m):
    a00, a01, a02, tx = m[0], m[1], m[2], m[3]
    a10, a11, a12, ty = m[4], m[5], m[6], m[7]
    a20, a21, a22, tz = m[8], m[9], m[10], m[11]

    c00 = a11 * a22 - a12 * a21
    c01 = -(a10 * a22 - a12 * a20)
    c02 = a10 * a21 - a11 * a20

    c10 = -(a01 * a22 - a02 * a21)
    c11 = a00 * a22 - a02 * a20
    c12 = -(a00 * a21 - a01 * a20)

    c20 = a01 * a12 - a02 * a11
    c21 = -(a00 * a12 - a02 * a10)
    c22 = a00 * a11 - a01 * a10

    det = a00 * c00 + a01 * c01 + a02 * c02
    if abs(det) < 1e-12:
        return se3_identity()
    inv_det = 1.0 / det
    i00, i01, i02 = c00 * inv_det, c10 * inv_det, c20 * inv_det
    i10, i11, i12 = c01 * inv_det, c11 * inv_det, c21 * inv_det
    i20, i21, i22 = c02 * inv_det, c12 * inv_det, c22 * inv_det

    itx = -(i00 * tx + i01 * ty + i02 * tz)
    ity = -(i10 * tx + i11 * ty + i12 * tz)
    itz = -(i20 * tx + i21 * ty + i22 * tz)

    return [
        i00, i01, i02, itx,
        i10, i11, i12, ity,
        i20, i21, i22, itz,
        0.0, 0.0, 0.0, 1.0,
    ]


def se3_mat_to_quat_ijkr(m):
    c0 = math.sqrt(m[0] * m[0] + m[4] * m[4] + m[8] * m[8])
    c1 = math.sqrt(m[1] * m[1] + m[5] * m[5] + m[9] * m[9])
    c2 = math.sqrt(m[2] * m[2] + m[6] * m[6] + m[10] * m[10])
    if c0 < 1e-12:
        c0 = 1.0
    if c1 < 1e-12:
        c1 = 1.0
    if c2 < 1e-12:
        c2 = 1.0

    r00, r01, r02 = m[0] / c0, m[1] / c1, m[2] / c2
    r10, r11, r12 = m[4] / c0, m[5] / c1, m[6] / c2
    r20, r21, r22 = m[8] / c0, m[9] / c1, m[10] / c2

    tr = r00 + r11 + r22
    if tr > 0.0:
        s = math.sqrt(tr + 1.0) * 2.0
        qw = 0.25 * s
        qx = (r21 - r12) / s
        qy = (r02 - r20) / s
        qz = (r10 - r01) / s
    elif r00 > r11 and r00 > r22:
        s = math.sqrt(1.0 + r00 - r11 - r22) * 2.0
        qw = (r21 - r12) / s
        qx = 0.25 * s
        qy = (r01 + r10) / s
        qz = (r02 + r20) / s
    elif r11 > r22:
        s = math.sqrt(1.0 + r11 - r00 - r22) * 2.0
        qw = (r02 - r20) / s
        qx = (r01 + r10) / s
        qy = 0.25 * s
        qz = (r12 + r21) / s
    else:
        s = math.sqrt(1.0 + r22 - r00 - r11) * 2.0
        qw = (r10 - r01) / s
        qx = (r02 + r20) / s
        qy = (r12 + r21) / s
        qz = 0.25 * s

    n = math.sqrt(qx * qx + qy * qy + qz * qz + qw * qw)
    if n < 1e-12:
        return [0.0, 0.0, 0.0, 1.0]
    return [qx / n, qy / n, qz / n, qw / n]


def round_mat(m):
    return [round(v, 6) for v in m]


def get_val(obj, key, default=""):
    if not isinstance(obj, dict):
        return default
    v = obj.get(key)
    if isinstance(v, dict):
        val = v.get("$value")
        return default if val is None else str(val)
    return default if v is None else str(v)


def extract_parent_transform(chunk):
    pt = chunk.get("parentTransform")
    if isinstance(pt, dict):
        data = pt.get("Data")
        if isinstance(data, dict):
            return get_val(data, "bindName", ""), get_val(data, "slotName", "")
    return "", ""


def extract_local_trs_bits(chunk):
    lt = chunk.get("localTransform")
    if not isinstance(lt, dict):
        return 0, 0, 0, 0.0, 0.0, 0.0, 1.0
    pos = lt.get("Position") or {}
    ori = lt.get("Orientation") or {}
    px_b = int((pos.get("x") or {}).get("Bits", 0))
    py_b = int((pos.get("y") or {}).get("Bits", 0))
    pz_b = int((pos.get("z") or {}).get("Bits", 0))
    qi = float(ori.get("i", 0.0))
    qj = float(ori.get("j", 0.0))
    qk = float(ori.get("k", 0.0))
    qr = float(ori.get("r", 1.0))
    return px_b, py_b, pz_b, qi, qj, qk, qr


def build_chunk_parent_map(chunks):
    cmap = {}
    for c in chunks:
        if not isinstance(c, dict):
            continue
        cn = get_val(c, "name", "")
        if not cn or not cn.strip():
            continue
        bn, sn = extract_parent_transform(c)
        px_b, py_b, pz_b, qi, qj, qk, qr = extract_local_trs_bits(c)
        rm = se3_from_trs(px_b / 131072.0, py_b / 131072.0, pz_b / 131072.0, qi, qj, qk, qr, 1.0, 1.0, 1.0)
        cmap[cn.lower()] = (bn, sn, rm)
    return cmap


def resolve_chunk_parent_chain(comp_name, comp_map, leaf_rigid, init_bind, init_slot):
    visited = {comp_name.lower()}
    eff_bind = init_bind
    eff_slot = init_slot
    acc_rigid = leaf_rigid
    hops = 0
    while hops < 12:
        sl_low = eff_slot.lower()
        bn_low = eff_bind.lower()
        if bn_low in ("vehicle_slots", "deformation_rig"):
            break
        if sl_low != "" and sl_low != "none":
            break
        if bn_low == "" or bn_low == "none":
            break
        p_info = comp_map.get(bn_low)
        if p_info is None or bn_low in visited:
            break
        visited.add(bn_low)
        p_bind, p_slot, p_mat = p_info
        acc_rigid = se3_mul(p_mat, acc_rigid)
        eff_bind = p_bind
        eff_slot = p_slot
        hops += 1
    q_acc = se3_mat_to_quat_ijkr(acc_rigid)
    return eff_slot, eff_bind, acc_rigid, [acc_rigid[3], acc_rigid[7], acc_rigid[11]], q_acc, hops


def classify_mesh_component(comp_name, mesh_depot, slot_name, pos_meters, bind_name=""):
    cn = comp_name.lower()
    md = mesh_depot.lower()
    sl = slot_name.lower()
    bn = bind_name.lower()
    file_stem = os.path.splitext(os.path.basename(md.replace("\\", "/")))[0]

    # Filter non-vehicle interior/cargo environment decoration props so [5/5] never re-scans missing props
    if md.startswith("base\\environment\\decoration\\"):
        return "ignore"

    is_spare = bool(RE_SPARE_CN.search(cn) or RE_SPARE_FILE.search(file_stem))
    is_wheel_slot = bool(RE_WHEEL_SLOT.match(sl))
    is_axle_slot = bool(RE_AXLE_SLOT.match(sl))
    is_wheel_like = bool(RE_WHEEL_LIKE_CN.search(cn) or RE_WHEEL_LIKE_FILE.search(file_stem))
    is_tire_like = bool(RE_TIRE_LIKE.search(cn) or RE_TIRE_LIKE.search(file_stem))
    is_wheel_bound = bool(RE_WHEEL_BOUND.match(bn))

    if not is_spare:
        if is_wheel_slot or is_wheel_bound:
            return "tire" if is_tire_like else "wheel"
        if is_axle_slot and is_wheel_like:
            return "tire" if is_tire_like else "wheel"
        if sl in ("", "none", "base") and is_wheel_like:
            if abs(pos_meters[2]) < 0.55:
                return "tire" if is_tire_like else "wheel"

    if RE_IGNORE_CN.search(cn):
        return "ignore"
    if RE_IGNORE_FILE.search(file_stem):
        return "ignore"

    if RE_CALIPER_CN.search(cn) or RE_CALIPER_FILE.search(file_stem):
        return "caliper"
    if RE_GLASS.search(cn) or RE_GLASS.search(file_stem):
        return "glass"
    if (RE_SPOILER_CN.search(cn) or RE_SPOILER_FILE.search(file_stem)) and not RE_SPOILER_EXCL.search(cn):
        return "stock_spoiler"
    if RE_LIGHT_CN.search(cn) and not RE_LIGHT_EXCL.search(cn):
        return "ignore"

    return "solid"


def load_json_fast(path):
    with open(path, "r", encoding="utf-8-sig") as fh:
        return json.load(fh)


def get_full_rig_se3(rig_json_path):
    res = {
        "world_mats": {},
        "base_rel_mats": {},
        "world_mats_low": {},
        "base_rel_mats_low": {},
        "parents": {},
        "base_world": [0.0, 0.0, 0.0],
        "base_parent_chain": [],
    }
    if not rig_json_path or not os.path.isfile(rig_json_path):
        return res
    try:
        j = load_json_fast(rig_json_path)
        rc = j["Data"]["RootChunk"]
        names = rc.get("boneNames") or []
        parents = rc.get("boneParentIndexes") or []
        xforms = rc.get("boneTransforms") or []
        wm = {}
        for i in range(len(names)):
            xf = xforms[i]
            t = xf["Translation"]
            r = xf["Rotation"]
            s = xf.get("Scale") or {}
            sx = float(s.get("X", 1.0)) if float(s.get("X", 0.0)) != 0.0 else 1.0
            sy = float(s.get("Y", 1.0)) if float(s.get("Y", 0.0)) != 0.0 else 1.0
            sz = float(s.get("Z", 1.0)) if float(s.get("Z", 0.0)) != 0.0 else 1.0
            loc_m = se3_from_trs(
                float(t["X"]), float(t["Y"]), float(t["Z"]),
                float(r["i"]), float(r["j"]), float(r["k"]), float(r["r"]),
                sx, sy, sz,
            )
            p = int(parents[i])
            if p >= 0 and p in wm:
                wm[i] = se3_mul(wm[p], loc_m)
            else:
                wm[i] = loc_m

        base_idx = -1
        for i, n_obj in enumerate(names):
            if str(n_obj.get("$value", "")) == "Base":
                base_idx = i
                break
        base_m = wm[base_idx] if base_idx >= 0 else se3_identity()
        base_inv = se3_inv_affine(base_m)
        res["base_world"] = [round(base_m[3], 6), round(base_m[7], 6), round(base_m[11], 6)]

        if base_idx >= 0:
            chain = []
            cur = base_idx
            guard = 0
            while cur >= 0 and guard < 32:
                chain.append(str(names[cur].get("$value", "")))
                cur = int(parents[cur])
                guard += 1
            res["base_parent_chain"] = chain

        for i, n_obj in enumerate(names):
            bn = str(n_obj.get("$value", ""))
            bm = se3_mul(base_inv, wm[i])
            res["world_mats"][bn] = wm[i]
            res["base_rel_mats"][bn] = bm
            res["world_mats_low"][bn.lower()] = wm[i]
            res["base_rel_mats_low"][bn.lower()] = bm
            pi = int(parents[i])
            res["parents"][bn] = str(names[pi].get("$value", "")) if (0 <= pi < len(names)) else ""
    except Exception as exc:
        print(f"WARNING: Failed to parse rig JSON '{rig_json_path}': {exc}", file=sys.stderr)
    return res


def build_rig_lookup(unbundle_dir, json_rig_dir):
    rig_lookup = {}
    unb_norm = os.path.abspath(unbundle_dir)
    if os.path.isdir(unb_norm):
        for root, _, files in os.walk(unb_norm):
            for fn in files:
                if fn.lower().endswith(".rig"):
                    full = os.path.join(root, fn)
                    rel_rig = os.path.relpath(full, unb_norm).replace("/", "\\").lower()
                    h = get_short_hash(rel_rig)
                    jp = os.path.join(json_rig_dir, f"{h}_{fn}.json")
                    if os.path.isfile(jp):
                        rig_lookup[rel_rig] = jp
    return rig_lookup


def group_discovered_ents(discovered_ents, unbundle_dir, json_ent_dir):
    by_stem = {}
    for rel in discovered_ents:
        rel_win = rel.replace("/", "\\")
        full = os.path.join(unbundle_dir, rel_win)
        if not os.path.isfile(full):
            continue
        base_fn = os.path.basename(full)
        stem = os.path.splitext(base_fn)[0].lower()
        h = get_short_hash(rel_win)
        ent_json = os.path.join(json_ent_dir, f"{h}_{base_fn}.json")
        if not os.path.isfile(ent_json):
            continue
        if stem not in by_stem:
            by_stem[stem] = {
                "stem": stem,
                "primary_rel": rel_win,
                "primary_json": ent_json,
                "targets": [],
            }
        by_stem[stem]["targets"].append(rel_win)
    return by_stem


def _slim_chunk(ch):
    """Strip heavy non-fitment CR2W fields so parallel workers pass tiny payloads back to parent."""
    out = {
        "$type": ch.get("$type", ""),
        "name": ch.get("name"),
        "parentTransform": ch.get("parentTransform"),
        "localTransform": ch.get("localTransform"),
    }
    if "isEnabled" in ch:
        out["isEnabled"] = ch["isEnabled"]
    if "chunkMask" in ch:
        out["chunkMask"] = ch["chunkMask"]
    if "mesh" in ch:
        out["mesh"] = ch["mesh"]
    if "meshAppearance" in ch:
        out["meshAppearance"] = ch["meshAppearance"]
    if "visualScale" in ch:
        out["visualScale"] = ch["visualScale"]
    return out


def _classify_wheel_axle(cn, eff_slot, r_pos):
    sl = (eff_slot or "").lower()
    if sl.startswith("wheel_front") or sl.startswith("brake_front"):
        return "front"
    if sl.startswith("wheel_back") or sl.startswith("brake_back"):
        return "rear"
    cl = (cn or "").lower()
    if re.search(r"(_fl|_fr|_front|_f_a)(_|$)", cl):
        return "front"
    if re.search(r"(_bl|_br|_back|_rear|_b_b)(_|$)", cl):
        return "rear"
    if r_pos is not None and abs(float(r_pos[1])) > 0.15:
        return "front" if float(r_pos[1]) > 0.0 else "rear"
    return "shared"


def _parse_single_app_worker(args):
    ap_rel, jp = args
    if not os.path.isfile(jp):
        return ap_rel, None
    try:
        aj = load_json_fast(jp)
        max_c = 0
        front_rims = set()
        rear_rims = set()
        shared_rims = set()
        front_tires = set()
        rear_tires = set()
        shared_tires = set()
        apps_slim = []
        for app_entry in (aj["Data"]["RootChunk"].get("appearances") or []):
            ad = app_entry.get("Data")
            if not isinstance(ad, dict):
                continue
            an = get_val(ad, "name", "")
            app_chunks = ((ad.get("compiledData") or {}).get("Data") or {}).get("Chunks") or []
            if len(app_chunks) > max_c:
                max_c = len(app_chunks)
            app_cmap = build_chunk_parent_map(app_chunks)
            slim_chunks = []
            for ch in app_chunks:
                ct = str(ch.get("$type", ""))
                cn = get_val(ch, "name", "")
                if cn and cn.strip():
                    slim_chunks.append(_slim_chunk(ch))
                if ct not in MESH_COMP_TYPES:
                    continue
                if not cn or not cn.strip() or cn.lower().startswith("cb2079_"):
                    continue
                cn_low = cn.lower()
                # WS1: Never include flat-tire proxies or disabled empty-mesh wreck placeholders in active stock catalog
                if "tire_flat" in cn_low:
                    continue
                bn, sn = extract_parent_transform(ch)
                m_obj = ch.get("mesh")
                m_dep = get_val(m_obj, "DepotPath", "") if isinstance(m_obj, dict) else ""
                is_en = int(ch.get("isEnabled", 1)) if "isEnabled" in ch else 1
                if is_en == 0 and (not m_dep or not m_dep.lower().endswith(".mesh")):
                    continue
                px_b, py_b, pz_b, qi, qj, qk, qr = extract_local_trs_bits(ch)
                leaf_m = se3_from_trs(px_b / 131072.0, py_b / 131072.0, pz_b / 131072.0, qi, qj, qk, qr, 1.0, 1.0, 1.0)
                eff_slot, eff_bind, _, r_pos, _, _ = resolve_chunk_parent_chain(cn, app_cmap, leaf_m, bn, sn)
                # Exclude trunk/bed spare tires & wheel mounts not bound to wheel_*/brake_* slots
                if ("trunk" in cn_low or "spare" in cn_low or "wheel_mount" in cn_low) and not (eff_slot or "").lower().startswith(("wheel_", "brake_")):
                    continue
                cls = classify_mesh_component(cn, m_dep, eff_slot, r_pos, eff_bind)
                axle = _classify_wheel_axle(cn, eff_slot, r_pos)
                if cls == "wheel":
                    if axle == "front":
                        front_rims.add(cn)
                    elif axle == "rear":
                        rear_rims.add(cn)
                    else:
                        shared_rims.add(cn)
                elif cls == "tire":
                    if axle == "front":
                        front_tires.add(cn)
                    elif axle == "rear":
                        rear_tires.add(cn)
                    else:
                        shared_tires.add(cn)
            apps_slim.append({
                "name": an,
                "totalChunks": len(app_chunks),
                "chunks": slim_chunks,
            })
        return ap_rel, {
            "maxComps": max_c,
            "frontRims": list(front_rims),
            "rearRims": list(rear_rims),
            "sharedRims": list(shared_rims),
            "frontTires": list(front_tires),
            "rearTires": list(rear_tires),
            "sharedTires": list(shared_tires),
            "rims": list(front_rims | rear_rims | shared_rims),
            "tires": list(front_tires | rear_tires | shared_tires),
            "appearances": apps_slim,
        }, None
    except Exception as exc:
        return ap_rel, None, str(exc)


def _parse_apps_parallel(needed_apps, json_app_dir):
    work = []
    for ap_rel in sorted(needed_apps):
        ap_fn = os.path.basename(ap_rel.replace("/", "\\"))
        jp = os.path.join(json_app_dir, f"{get_short_hash(ap_rel)}_{ap_fn}.json")
        if os.path.isfile(jp):
            work.append((ap_rel, jp))
    out = {}
    errors = []
    if not work:
        return out
    workers = min(8, os.cpu_count() or 4, len(work))
    if workers > 1 and len(work) >= 4:
        with ProcessPoolExecutor(max_workers=workers) as ex:
            for ap_rel, res, err in ex.map(_parse_single_app_worker, work):
                if err is not None or res is None:
                    errors.append(f"{ap_rel}: {err}")
                else:
                    out[ap_rel] = res
    else:
        for item in work:
            ap_rel, res, err = _parse_single_app_worker(item)
            if err is not None or res is None:
                errors.append(f"{ap_rel}: {err}")
            else:
                out[ap_rel] = res
    if errors:
        raise RuntimeError(f"Failed parsing {len(errors)} donor .app JSON(s): {'; '.join(errors[:5])}")
    return out


def scan_refs(cache_root, discovered_ents, out_json):
    unbundle_dir = os.path.join(cache_root, "unbundle")
    json_ent_dir = os.path.join(cache_root, "json_ent")
    json_rig_dir = os.path.join(cache_root, "json_rig")
    json_app_dir = os.path.join(cache_root, "json_app")

    rig_lookup = build_rig_lookup(unbundle_dir, json_rig_dir)
    by_stem = group_discovered_ents(discovered_ents, unbundle_dir, json_ent_dir)

    needed_apps = set()
    needed_inc_ents = set()
    needed_rigs = set()
    valid_stems = []
    ent_parsed = {}

    for stem, grp in by_stem.items():
        ent_obj = load_json_fast(grp["primary_json"])
        rc = ent_obj["Data"]["RootChunk"]
        chunks = ((rc.get("compiledData") or {}).get("Data") or {}).get("Chunks") or []
        slot_names = set()
        for chk in chunks:
            ct = str(chk.get("$type", ""))
            if ct == "entSlotComponent" and get_val(chk, "name", "").lower() == "vehicle_slots":
                for sl in (chk.get("slots") or []):
                    slot_names.add(get_val(sl, "slotName", "").lower())
            if ct == "entAnimatedComponent":
                rig = chk.get("rig")
                if isinstance(rig, dict):
                    r_dep = get_val(rig, "DepotPath", "")
                    if r_dep.lower().endswith(".rig"):
                        needed_rigs.add(r_dep.lower())
        if not {"wheel_front_left", "wheel_front_right", "wheel_back_left", "wheel_back_right"}.issubset(slot_names):
            continue
        ent_parsed[stem] = ent_obj
        valid_stems.append(stem)

        for ap in (rc.get("appearances") or []):
            ap_res = ap.get("appearanceResource")
            if isinstance(ap_res, dict):
                ap_dep = get_val(ap_res, "DepotPath", "")
                if ap_dep.lower().endswith(".app"):
                    needed_apps.add(ap_dep.lower())
        for inc in (rc.get("includes") or []):
            inc_dep = get_val(inc, "DepotPath", "")
            if RE_INC_ENT.search(inc_dep):
                needed_inc_ents.add(inc_dep.lower())

    # Also scan any already-serialized included .ent.json for nested .app references
    for inc_rel in sorted(needed_inc_ents):
        inc_fn = os.path.basename(inc_rel.replace("/", "\\"))
        jp = os.path.join(json_ent_dir, f"{get_short_hash(inc_rel)}_{inc_fn}.json")
        if os.path.isfile(jp):
            try:
                io_obj = load_json_fast(jp)
                for ap in (io_obj["Data"]["RootChunk"].get("appearances") or []):
                    ap_res = ap.get("appearanceResource")
                    if isinstance(ap_res, dict):
                        ap_dep = get_val(ap_res, "DepotPath", "")
                        if ap_dep.lower().endswith(".app"):
                            needed_apps.add(ap_dep.lower())
            except Exception:
                pass

    # If apps are cached, also scan needed exterior & tire meshes (for [5/5] unbundle/export)
    app_parsed = _parse_apps_parallel(needed_apps, json_app_dir)

    needed_ext_meshes = set()
    needed_tire_meshes = set()
    if app_parsed:
        for stem in valid_stems:
            rc = ent_parsed[stem]["Data"]["RootChunk"]
            ent_chunks = ((rc.get("compiledData") or {}).get("Data") or {}).get("Chunks") or []
            ent_meshes = [
                c for c in ent_chunks
                if str(c.get("$type", "")) in MESH_COMP_TYPES
                and get_val(c, "name", "")
                and not get_val(c, "name", "").lower().startswith("cb2079_")
            ]
            best_score = -1
            best_def = None
            for ap in (rc.get("appearances") or []):
                ap_res = ap.get("appearanceResource")
                if not isinstance(ap_res, dict):
                    continue
                ap_dep = get_val(ap_res, "DepotPath", "")
                if not ap_dep.lower().endswith(".app"):
                    continue
                ap_norm = ap_dep.lower()
                aj = app_parsed.get(ap_norm)
                if aj is None:
                    continue
                ent_app_target = get_val(ap, "appearanceName", "")
                ent_app_key = get_val(ap, "name", "")
                for ad in aj["appearances"]:
                    an = ad["name"]
                    if ent_app_target and an.lower() != ent_app_target.lower():
                        continue
                    al = (an + " " + ent_app_key).lower()
                    if RE_WRECK_APP.search(al):
                        continue
                    score = 10
                    if an.lower() == "player_01" or ent_app_key.lower().endswith("_player_01"):
                        score = 100
                    elif "player" in al:
                        score = 85
                    elif an.lower() in ("basic_01", "urban_01", "standard_01"):
                        score = 70
                    elif RE_BASIC_APP.search(al):
                        score = 50
                    if score > best_score:
                        best_score = score
                        best_def = ad

            src_chunks = list(ent_meshes)
            if best_def is not None:
                src_chunks.extend(best_def["chunks"])
            src_cmap = build_chunk_parent_map(src_chunks)
            for ch in src_chunks:
                if str(ch.get("$type", "")) not in MESH_COMP_TYPES:
                    continue
                cn = get_val(ch, "name", "")
                if not cn or not cn.strip() or cn.lower().startswith("cb2079_"):
                    continue
                if "isEnabled" in ch and int(ch["isEnabled"]) == 0:
                    continue
                if "chunkMask" in ch and str(ch["chunkMask"]) == "0":
                    continue
                m_obj = ch.get("mesh")
                if not isinstance(m_obj, dict):
                    continue
                m_dep = get_val(m_obj, "DepotPath", "")
                if not m_dep.lower().endswith(".mesh"):
                    continue
                m_norm = m_dep.lower()
                bn, sn = extract_parent_transform(ch)
                px_b, py_b, pz_b, qi, qj, qk, qr = extract_local_trs_bits(ch)
                leaf_m = se3_from_trs(px_b / 131072.0, py_b / 131072.0, pz_b / 131072.0, qi, qj, qk, qr, 1.0, 1.0, 1.0)
                eff_slot, eff_bind, _, r_pos, _, _ = resolve_chunk_parent_chain(cn, src_cmap, leaf_m, bn, sn)
                tag = classify_mesh_component(cn, m_norm, eff_slot, r_pos, eff_bind)
                if tag in ("solid", "glass", "stock_spoiler", "wheel", "tire", "caliper"):
                    needed_ext_meshes.add(m_norm)
                if tag == "tire":
                    needed_tire_meshes.add(m_norm)

    result = {
        "validStemCount": len(valid_stems),
        "cachedRigCount": len(rig_lookup),
        "missingRigs": sorted(r for r in needed_rigs if r not in rig_lookup),
        "neededIncEnts": sorted(needed_inc_ents),
        "neededApps": sorted(needed_apps),
        "neededExteriorMeshes": sorted(needed_ext_meshes),
        "neededTireMeshes": sorted(needed_tire_meshes),
    }
    tmp = f"{out_json}.{os.getpid()}.{uuid.uuid4().hex[:6]}.tmp"
    with open(tmp, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(result, fh)
    os.replace(tmp, out_json)


def assemble_manifest(cache_root, discovered_ents, type66_exists, out_manifest):
    unbundle_dir = os.path.join(cache_root, "unbundle")
    json_ent_dir = os.path.join(cache_root, "json_ent")
    json_rig_dir = os.path.join(cache_root, "json_rig")
    json_app_dir = os.path.join(cache_root, "json_app")
    json_tire_dir = os.path.join(cache_root, "json_tire")
    glb_dir = os.path.join(cache_root, "glb")

    rig_lookup = build_rig_lookup(unbundle_dir, json_rig_dir)
    rig_parsed_cache = {}
    by_stem = group_discovered_ents(discovered_ents, unbundle_dir, json_ent_dir)

    needed_apps = set()
    needed_inc_ents = set()
    valid_stems = []
    ent_parsed = {}

    for stem, grp in by_stem.items():
        ent_obj = load_json_fast(grp["primary_json"])
        rc = ent_obj["Data"]["RootChunk"]
        chunks = ((rc.get("compiledData") or {}).get("Data") or {}).get("Chunks") or []
        slot_names = set()
        for chk in chunks:
            ct = str(chk.get("$type", ""))
            if ct == "entSlotComponent" and get_val(chk, "name", "").lower() == "vehicle_slots":
                for sl in (chk.get("slots") or []):
                    slot_names.add(get_val(sl, "slotName", "").lower())
        if not {"wheel_front_left", "wheel_front_right", "wheel_back_left", "wheel_back_right"}.issubset(slot_names):
            continue
        ent_parsed[stem] = ent_obj
        valid_stems.append(stem)

        for ap in (rc.get("appearances") or []):
            ap_res = ap.get("appearanceResource")
            if isinstance(ap_res, dict):
                ap_dep = get_val(ap_res, "DepotPath", "")
                if ap_dep.lower().endswith(".app"):
                    needed_apps.add(ap_dep.lower())
        for inc in (rc.get("includes") or []):
            inc_dep = get_val(inc, "DepotPath", "")
            if RE_INC_ENT.search(inc_dep):
                needed_inc_ents.add(inc_dep.lower())

    for inc_rel in sorted(needed_inc_ents):
        inc_fn = os.path.basename(inc_rel.replace("/", "\\"))
        jp = os.path.join(json_ent_dir, f"{get_short_hash(inc_rel)}_{inc_fn}.json")
        if os.path.isfile(jp):
            try:
                io_obj = load_json_fast(jp)
                for ap in (io_obj["Data"]["RootChunk"].get("appearances") or []):
                    ap_res = ap.get("appearanceResource")
                    if isinstance(ap_res, dict):
                        ap_dep = get_val(ap_res, "DepotPath", "")
                        if ap_dep.lower().endswith(".app"):
                            needed_apps.add(ap_dep.lower())
            except Exception:
                pass

    app_parsed = _parse_apps_parallel(needed_apps, json_app_dir)
    scanned_front_rims = set()
    scanned_rear_rims = set()
    scanned_shared_rims = set()
    scanned_front_tires = set()
    scanned_rear_tires = set()
    scanned_shared_tires = set()
    app_max_comps = {}
    for ap_rel, info in app_parsed.items():
        app_max_comps[ap_rel] = info["maxComps"]
        scanned_front_rims.update(info.get("frontRims", []))
        scanned_rear_rims.update(info.get("rearRims", []))
        scanned_shared_rims.update(info.get("sharedRims", []))
        scanned_front_tires.update(info.get("frontTires", []))
        scanned_rear_tires.update(info.get("rearTires", []))
        scanned_shared_tires.update(info.get("sharedTires", []))

    needed_tire_meshes = set()
    chassis_manifest = {}
    beater_player_details = {}
    rig_parent_exceptions = []

    for stem in valid_stems:
        grp = by_stem[stem]
        ent_obj = ent_parsed[stem]
        rc = ent_obj["Data"]["RootChunk"]

        rig_depot = ""
        rig_fallback_depot = ""
        slot_defs = {}
        slot_defs_low = {}
        veh_slots_bind = ""
        ent_meshes = []

        ent_all_chunks = ((rc.get("compiledData") or {}).get("Data") or {}).get("Chunks") or []
        ent_cmap = build_chunk_parent_map(ent_all_chunks)
        for chk in ent_all_chunks:
            ct = str(chk.get("$type", ""))
            if ct == "entSlotComponent" and get_val(chk, "name", "").lower() == "vehicle_slots":
                veh_slots_bind, _ = extract_parent_transform(chk)
                for sl in (chk.get("slots") or []):
                    sn = get_val(sl, "slotName", "")
                    bn = get_val(sl, "boneName", "")
                    rp = sl.get("relativePosition") or {}
                    rr = sl.get("relativeRotation") or {}
                    sd = {
                        "bone": bn,
                        "rel_mat": se3_from_trs(
                            float(rp.get("X", 0.0)), float(rp.get("Y", 0.0)), float(rp.get("Z", 0.0)),
                            float(rr.get("i", 0.0)), float(rr.get("j", 0.0)), float(rr.get("k", 0.0)), float(rr.get("r", 1.0)),
                            1.0, 1.0, 1.0,
                        ),
                    }
                    slot_defs[sn] = sd
                    slot_defs_low[sn.lower()] = (sn, sd)
            if ct == "entAnimatedComponent":
                rig = chk.get("rig")
                if isinstance(rig, dict):
                    dp = get_val(rig, "DepotPath", "")
                    if dp.lower().endswith(".rig"):
                        aname = get_val(chk, "name", "")
                        if aname.lower() == "deformation_rig":
                            rig_depot = dp.lower()
                        elif not rig_fallback_depot:
                            rig_fallback_depot = dp.lower()
            if ct in MESH_COMP_TYPES:
                cn = get_val(chk, "name", "")
                if cn and cn.strip() and not cn.lower().startswith("cb2079_"):
                    bn, sn = extract_parent_transform(chk)
                    m_obj = chk.get("mesh")
                    m_dep = get_val(m_obj, "DepotPath", "") if isinstance(m_obj, dict) else ""
                    px_b, py_b, pz_b, qi, qj, qk, qr = extract_local_trs_bits(chk)
                    leaf_m = se3_from_trs(px_b / 131072.0, py_b / 131072.0, pz_b / 131072.0, qi, qj, qk, qr, 1.0, 1.0, 1.0)
                    eff_slot, eff_bind, _, r_pos, _, _ = resolve_chunk_parent_chain(cn, ent_cmap, leaf_m, bn, sn)
                    cn_low = cn.lower()
                    is_en = int(chk.get("isEnabled", 1)) if "isEnabled" in chk else 1
                    skip_cat = ("tire_flat" in cn_low) or (is_en == 0 and (not m_dep or not m_dep.lower().endswith(".mesh")))
                    if not skip_cat and not (("trunk" in cn_low or "spare" in cn_low or "wheel_mount" in cn_low) and not (eff_slot or "").lower().startswith(("wheel_", "brake_"))):
                        cls = classify_mesh_component(cn, m_dep, eff_slot, r_pos, eff_bind)
                        axle = _classify_wheel_axle(cn, eff_slot, r_pos)
                        if cls == "wheel":
                            if axle == "front":
                                scanned_front_rims.add(cn)
                            elif axle == "rear":
                                scanned_rear_rims.add(cn)
                            else:
                                scanned_shared_rims.add(cn)
                        elif cls == "tire":
                            if axle == "front":
                                scanned_front_tires.add(cn)
                            elif axle == "rear":
                                scanned_rear_tires.add(cn)
                            else:
                                scanned_shared_tires.add(cn)
                    ent_meshes.append(chk)

        if not rig_depot:
            rig_depot = rig_fallback_depot

        if rig_depot and rig_depot in rig_lookup:
            if rig_depot not in rig_parsed_cache:
                rig_parsed_cache[rig_depot] = get_full_rig_se3(rig_lookup[rig_depot])
            rig_data = rig_parsed_cache[rig_depot]
        else:
            rig_data = {
                "world_mats": {}, "base_rel_mats": {},
                "world_mats_low": {}, "base_rel_mats_low": {},
                "parents": {}, "base_world": [0.0, 0.0, 0.0], "base_parent_chain": [],
            }

        if veh_slots_bind.lower() != "deformation_rig":
            rig_parent_exceptions.append(f"{stem}: vehicle_slots bindName='{veh_slots_bind}'")

        base_bone_world = rig_data["world_mats_low"].get("base", se3_identity())
        slot_world_mats_low = {}
        slot_valid_low = {}
        for sn, sd in slot_defs.items():
            bone = sd["bone"]
            bone_low = bone.lower()
            has_bone = bool(bone and bone.strip() and bone_low != "none" and bone_low in rig_data["world_mats_low"])
            slot_valid_low[sn.lower()] = has_bone
            b_mat = rig_data["world_mats_low"][bone_low] if has_bone else base_bone_world
            slot_world_mats_low[sn.lower()] = se3_mul(b_mat, sd["rel_mat"])

        base_slot_world = slot_world_mats_low.get("base", base_bone_world)
        base_slot_inv = se3_inv_affine(base_slot_world)
        slot_base_mats_low = {k: se3_mul(base_slot_inv, m) for k, m in slot_world_mats_low.items()}

        is_6w_front = (
            "wheel_front_left_b" in slot_defs_low
            and "wheel_front_right_b" in slot_defs_low
            and ("wheel_front_left_b" in rig_data["world_mats_low"] or bool(RE_6W_FRONT_STEM.search(stem)))
        )
        is_6w_rear = (
            "wheel_back_left_b" in slot_defs_low
            and "wheel_back_right_b" in slot_defs_low
            and ("wheel_back_left_b" in rig_data["world_mats_low"] or bool(RE_6W_REAR_STEM.search(stem)))
        )

        max_app_for_stem = 0
        best_app_score = -1
        best_app_def = None
        best_app_name = ""
        best_app_rel = ""

        for ap in (rc.get("appearances") or []):
            ap_res = ap.get("appearanceResource")
            if not isinstance(ap_res, dict):
                continue
            ap_dep = get_val(ap_res, "DepotPath", "")
            if not ap_dep.lower().endswith(".app"):
                continue
            ap_norm = ap_dep.lower()
            if app_max_comps.get(ap_norm, 0) > max_app_for_stem:
                max_app_for_stem = app_max_comps[ap_norm]
            aj = app_parsed.get(ap_norm)
            if aj is None:
                continue
            ent_app_target = get_val(ap, "appearanceName", "")
            ent_app_key = get_val(ap, "name", "")
            for ad in aj["appearances"]:
                an = ad["name"]
                if ent_app_target and an.lower() != ent_app_target.lower():
                    continue
                al = (an + " " + ent_app_key).lower()
                if RE_WRECK_APP.search(al):
                    continue
                score = 10
                if an.lower() == "player_01" or ent_app_key.lower().endswith("_player_01"):
                    score = 100
                elif "player" in al:
                    score = 85
                elif an.lower() in ("basic_01", "urban_01", "standard_01"):
                    score = 70
                elif RE_BASIC_APP.search(al):
                    score = 50
                if score > best_app_score:
                    best_app_score = score
                    best_app_def = ad
                    best_app_name = an
                    best_app_rel = ap_norm

        ext_comps = []
        corner_wheel_info = {}
        corner_tire_info = {}

        source_chunks = list(ent_meshes)
        if best_app_def is not None:
            source_chunks.extend(best_app_def["chunks"])

        if stem in BEATER_STEMS and best_app_def is not None:
            b_shadows = []
            b_clutter = []
            b_wheels = {}
            b_chunks = best_app_def["chunks"]
            for bc in b_chunks:
                bcn = get_val(bc, "name", "")
                bcn_low = bcn.lower()
                if bcn_low.endswith("_shadow") and bcn_low != "body_shadow":
                    b_shadows.append(bcn)
                if RE_BEATER_CLUTTER.search(bcn):
                    b_clutter.append(bcn)
                _, bsl = extract_parent_transform(bc)
                ctag = SLOT_TO_CORNER.get(bsl.lower())
                if ctag and ("tire" not in bcn_low and "_shadow" not in bcn_low) and isinstance(bc.get("localTransform"), dict):
                    if ctag not in b_wheels:
                        lt = bc["localTransform"]["Position"]
                        vs = bc.get("visualScale") or {}
                        b_wheels[ctag] = {
                            "comp": bcn,
                            "bits": [int(lt["x"]["Bits"]), int(lt["y"]["Bits"]), int(lt["z"]["Bits"])],
                            "scale": [float(vs.get("X", 1.0)), float(vs.get("Y", 1.0)), float(vs.get("Z", 1.0))],
                        }
            beater_player_details[stem] = {
                "appearance": best_app_name,
                "totalVanillaComps": best_app_def["totalChunks"],
                "nonBodyShadowCount": len(b_shadows),
                "nonBodyShadows": b_shadows,
                "clutterCandidates": b_clutter,
                "vanillaWheels": b_wheels,
            }

        src_cmap = build_chunk_parent_map(source_chunks)

        for ch in source_chunks:
            if str(ch.get("$type", "")) not in MESH_COMP_TYPES:
                continue
            cn = get_val(ch, "name", "")
            if not cn or not cn.strip() or cn.lower().startswith("cb2079_"):
                continue
            if "isEnabled" in ch and int(ch["isEnabled"]) == 0:
                continue
            if "chunkMask" in ch and str(ch["chunkMask"]) == "0":
                continue
            m_obj = ch.get("mesh")
            if not isinstance(m_obj, dict):
                continue
            m_dep = get_val(m_obj, "DepotPath", "")
            if not m_dep.lower().endswith(".mesh"):
                continue
            m_norm = m_dep.lower()

            bn, sn = extract_parent_transform(ch)
            px_b, py_b, pz_b, qi, qj, qk, qr = extract_local_trs_bits(ch)
            vs = ch.get("visualScale") or {}
            sx = float(vs.get("X", 1.0)) if float(vs.get("X", 0.0)) != 0.0 else 1.0
            sy = float(vs.get("Y", 1.0)) if float(vs.get("Y", 0.0)) != 0.0 else 1.0
            sz = float(vs.get("Z", 1.0)) if float(vs.get("Z", 0.0)) != 0.0 else 1.0

            leaf_rigid = se3_from_trs(px_b / 131072.0, py_b / 131072.0, pz_b / 131072.0, qi, qj, qk, qr, 1.0, 1.0, 1.0)
            eff_slot, eff_bind, acc_rigid, r_pos, r_ori, _ = resolve_chunk_parent_chain(cn, src_cmap, leaf_rigid, bn, sn)
            r_bits = [int(round(r_pos[0] * 131072.0)), int(round(r_pos[1] * 131072.0)), int(round(r_pos[2] * 131072.0))]

            tag = classify_mesh_component(cn, m_norm, eff_slot, r_pos, eff_bind)
            if tag == "ignore":
                continue

            eff_slot_low = eff_slot.lower()
            eff_slot_empty = (not eff_slot.strip()) or (eff_slot_low == "none")
            if not eff_slot_empty and eff_slot_low in slot_base_mats_low:
                parent_base_m = slot_base_mats_low[eff_slot_low]
            elif not eff_slot_empty and eff_slot_low in rig_data["base_rel_mats_low"]:
                parent_base_m = rig_data["base_rel_mats_low"][eff_slot_low]
            elif not eff_slot.strip():
                parent_base_m = base_slot_inv
            else:
                parent_base_m = se3_identity()

            scale_m = se3_from_trs(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, sx, sy, sz)
            loc_m = se3_mul(acc_rigid, scale_m)
            comp_base_m = se3_mul(parent_base_m, loc_m)

            is_lid = (
                tag == "solid"
                and (bool(RE_LID_CN.search(cn)) or bool(RE_LID_MESH.search(m_norm)))
                and ("body" not in cn.lower())
            )

            m_stem = os.path.splitext(os.path.basename(m_norm.replace("\\", "/")))[0]
            glb_key = f"{get_short_hash(m_norm)}_{m_stem}"
            if tag == "tire":
                needed_tire_meshes.add(m_norm)

            ext_comps.append({
                "name": cn,
                "tag": tag,
                "isLid": is_lid,
                "slot": eff_slot,
                "mesh": m_norm,
                "glbKey": glb_key,
                "mat": round_mat(comp_base_m),
            })

            ctag = SLOT_TO_CORNER.get(eff_slot_low)
            if ctag:
                m_app = get_val(ch, "meshAppearance", "default") or "default"
                if tag == "wheel" and ctag not in corner_wheel_info:
                    corner_wheel_info[ctag] = {
                        "comp": cn,
                        "mesh": m_norm,
                        "app": m_app,
                        "glbKey": glb_key,
                        "bits": r_bits,
                        "pos": [round(r_pos[0], 6), round(r_pos[1], 6), round(r_pos[2], 6)],
                        "ori": [round(r_ori[0], 6), round(r_ori[1], 6), round(r_ori[2], 6), round(r_ori[3], 6)],
                        "scale": [round(sx, 5), round(sy, 5), round(sz, 5)],
                    }
                elif tag == "tire" and ("shadow" not in cn.lower()) and ("shadow" not in m_norm) and ctag not in corner_tire_info:
                    corner_tire_info[ctag] = {
                        "comp": cn,
                        "mesh": m_norm,
                        "app": m_app,
                        "glbKey": glb_key,
                        "bits": r_bits,
                        "pos": [round(r_pos[0], 6), round(r_pos[1], 6), round(r_pos[2], 6)],
                        "ori": [round(r_ori[0], 6), round(r_ori[1], 6), round(r_ori[2], 6), round(r_ori[3], 6)],
                        "scale": [round(sx, 5), round(sy, 5), round(sz, 5)],
                    }

        cand_brake_deltas = {}
        valid_group_count = {"primary": 0, "front_b": 0, "rear_b": 0}
        for tag_c, w_slot, b_slot, grp_name in BRAKE_CORNER_ALL:
            if grp_name == "front_b" and not is_6w_front:
                continue
            if grp_name == "rear_b" and not is_6w_rear:
                continue
            if w_slot not in slot_defs_low or b_slot not in slot_defs_low:
                continue
            if not slot_valid_low.get(b_slot, False) or not slot_valid_low.get(w_slot, False):
                continue

            t_wslot = slot_world_mats_low[w_slot]
            t_bslot = slot_world_mats_low[b_slot]
            t_binv = se3_inv_affine(t_bslot)
            t_pure = se3_mul(t_binv, t_wslot)
            pure_norm = math.sqrt(t_pure[3] ** 2 + t_pure[7] ** 2 + t_pure[11] ** 2)
            if pure_norm > 0.25:
                continue
            q_pure = se3_mat_to_quat_ijkr(t_pure)

            if tag_c in corner_wheel_info:
                w_pos = corner_wheel_info[tag_c]["pos"]
                w_ori = corner_wheel_info[tag_c]["ori"]
            elif tag_c in corner_tire_info:
                w_pos = corner_tire_info[tag_c]["pos"]
                w_ori = corner_tire_info[tag_c]["ori"]
            else:
                w_pos = [0.0, 0.0, 0.0]
                w_ori = [0.0, 0.0, 0.0, 1.0]

            t_wloc = se3_from_trs(w_pos[0], w_pos[1], w_pos[2], w_ori[0], w_ori[1], w_ori[2], w_ori[3], 1.0, 1.0, 1.0)
            t_rel = se3_mul(t_binv, se3_mul(t_wslot, t_wloc))
            q_rel = se3_mat_to_quat_ijkr(t_rel)

            cand_brake_deltas[tag_c] = {
                "slot": b_slot,
                "pos": [round(t_rel[3], 6), round(t_rel[7], 6), round(t_rel[11], 6)],
                "bits": [
                    int(round(t_rel[3] * 131072.0)),
                    int(round(t_rel[7] * 131072.0)),
                    int(round(t_rel[11] * 131072.0)),
                ],
                "ori": [round(q_rel[0], 6), round(q_rel[1], 6), round(q_rel[2], 6), round(q_rel[3], 6)],
                "purePos": [round(t_pure[3], 6), round(t_pure[7], 6), round(t_pure[11], 6)],
                "pureOri": [round(q_pure[0], 6), round(q_pure[1], 6), round(q_pure[2], 6), round(q_pure[3], 6)],
            }
            valid_group_count[grp_name] += 1

        has_brakes = (valid_group_count["primary"] == 4)
        has_brakes_front_b = (has_brakes and is_6w_front and valid_group_count["front_b"] == 2)
        has_brakes_rear_b = (has_brakes and is_6w_rear and valid_group_count["rear_b"] == 2)

        brake_deltas = {}
        if has_brakes:
            for tg in ("fl", "fr", "bl", "br"):
                brake_deltas[tg] = cand_brake_deltas[tg]
        if has_brakes_front_b:
            for tg in ("flb", "frb"):
                brake_deltas[tg] = cand_brake_deltas[tg]
        if has_brakes_rear_b:
            for tg in ("blb", "brb"):
                brake_deltas[tg] = cand_brake_deltas[tg]

        key_slots = {}
        wheel_slot_mats = {}
        for ks in KEY_SLOT_NAMES:
            if ks in slot_base_mats_low:
                m = slot_base_mats_low[ks]
                key_slots[ks] = [round(m[3], 5), round(m[7], 5), round(m[11], 5)]
                if ks.startswith("wheel_"):
                    wheel_slot_mats[ks] = round_mat(m)
            elif ks in rig_data["base_rel_mats_low"]:
                m = rig_data["base_rel_mats_low"][ks]
                key_slots[ks] = [round(m[3], 5), round(m[7], 5), round(m[11], 5)]
                if ks.startswith("wheel_"):
                    wheel_slot_mats[ks] = round_mat(m)

        chassis_manifest[stem] = {
            "stem": stem,
            "primaryEnt": grp["primary_rel"],
            "targets": grp["targets"],
            "rigDepot": rig_depot,
            "canonicalApp": best_app_rel,
            "canonicalAppearance": best_app_name,
            "maxAppComps": max_app_for_stem,
            "baseWorld": rig_data["base_world"],
            "baseParentChain": rig_data["base_parent_chain"],
            "vehicleSlotsBindName": veh_slots_bind,
            "is6wFront": is_6w_front,
            "is6wRear": is_6w_rear,
            "hasBrakes": has_brakes,
            "hasBrakesFrontB": has_brakes_front_b,
            "hasBrakesRearB": has_brakes_rear_b,
            "keySlots": key_slots,
            "wheelSlotMats": wheel_slot_mats,
            "wheels": corner_wheel_info,
            "tires": corner_tire_info,
            "brakeDeltas": brake_deltas,
            "exteriorParts": ext_comps,
        }

    # Parse cached tire mesh bounding boxes
    tire_bbox_map = {}
    for tm_rel in sorted(needed_tire_meshes):
        tm_fn = os.path.basename(tm_rel.replace("/", "\\"))
        jp = os.path.join(json_tire_dir, f"{get_short_hash(tm_rel)}_{tm_fn}.json")
        if not os.path.isfile(jp):
            continue
        try:
            tj = load_json_fast(jp)
            bb = tj["Data"]["RootChunk"].get("boundingBox")
            if isinstance(bb, dict) and bb.get("Min") and bb.get("Max"):
                bmin, bmax = bb["Min"], bb["Max"]
                r_y = 0.5 * (float(bmax["Y"]) - float(bmin["Y"]))
                r_z = 0.5 * (float(bmax["Z"]) - float(bmin["Z"]))
                r_est = 0.5 * (r_y + r_z)
                w_x = float(bmax["X"]) - float(bmin["X"])
                tire_bbox_map[tm_rel] = {
                    "radius": round(r_est, 5),
                    "width": round(w_x, 5),
                    "minX": round(float(bmin["X"]), 5),
                    "maxX": round(float(bmax["X"]), 5),
                }
        except Exception:
            pass

    # Build StockWheelCatalog (ground-truth front/rear/shared split + complete 4w/6w fallback matrix, ZERO tire_flat*)
    front_rims_set = set(scanned_front_rims)
    rear_rims_set = set(scanned_rear_rims)
    shared_rims_set = set(scanned_shared_rims)
    front_tires_set = set(scanned_front_tires)
    rear_tires_set = set(scanned_rear_tires)
    shared_tires_set = set(scanned_shared_tires)

    for c in ("fl", "fr", "bl", "br"):
        r_dst = front_rims_set if c in ("fl", "fr") else rear_rims_set
        t_dst = front_tires_set if c in ("fl", "fr") else rear_tires_set
        for n in ("01", "02", "03", "04", "05", "06", "07", "08"):
            r_dst.add(f"wheel_{n}_{c}")
            r_dst.add(f"wheel_{n}_{c}_a")
            r_dst.add(f"wheel_{n}_{c}_b")
            r_dst.add(f"wheel_{n}_{c}_center")
            r_dst.add(f"wheel_{c}_{n}")
            r_dst.add(f"wheel_{c}_a_{n}")
            r_dst.add(f"wheel_{c}_b_{n}")
        for pfx in ("wheel_custom", "wheel_deathrace_01", "wheel_cortes", "wheel_hellhound", "wheel_quadra66", "wheel_riptide", "wheel_player_01", "wheel_nomad_01"):
            r_dst.add(f"{pfx}_{c}")
            r_dst.add(f"{pfx}_{c}_a")
            r_dst.add(f"{pfx}_{c}_b")
        for n in ("01", "02", "03"):
            for suf in ("", "_a", "_b"):
                t_dst.add(f"tire_{n}_{c}{suf}")
                t_dst.add(f"tire_{n}_{c}{suf}_shadow")
                t_dst.add(f"sidewall_{n}_{c}{suf}")
                t_dst.add(f"tire_{c}_{n}{suf}")
                t_dst.add(f"tire_{c}_{n}{suf}_shadow")
        t_dst.add(f"sidewall_{c}")
        t_dst.add(f"sidewall_{c}_a")
        t_dst.add(f"sidewall_{c}_b")

    # Resolve any cross-axle overlap cleanly (explicit corner token wins; truly untagged dual-axle goes to shared)
    both_rims = front_rims_set & rear_rims_set
    for nm in list(both_rims):
        nl = nm.lower()
        if re.search(r"(_fl|_fr|_front|_f_a)(_|$)", nl):
            rear_rims_set.discard(nm)
        elif re.search(r"(_bl|_br|_back|_rear|_b_b)(_|$)", nl):
            front_rims_set.discard(nm)
        else:
            front_rims_set.discard(nm)
            rear_rims_set.discard(nm)
            shared_rims_set.add(nm)
    both_tires = front_tires_set & rear_tires_set
    for nm in list(both_tires):
        nl = nm.lower()
        if re.search(r"(_fl|_fr|_front|_f_a)(_|$)", nl):
            rear_tires_set.discard(nm)
        elif re.search(r"(_bl|_br|_back|_rear|_b_b)(_|$)", nl):
            front_tires_set.discard(nm)
        else:
            front_tires_set.discard(nm)
            rear_tires_set.discard(nm)
            shared_tires_set.add(nm)
    shared_rims_set -= (front_rims_set | rear_rims_set)
    shared_tires_set -= (front_tires_set | rear_tires_set)

    # Hard WS1 purge: zero tire_flat* anywhere in active stock catalog
    for s_obj in (front_rims_set, rear_rims_set, shared_rims_set, front_tires_set, rear_tires_set, shared_tires_set):
        for bad in [x for x in s_obj if "tire_flat" in x.lower()]:
            s_obj.discard(bad)

    sorted_front_rims = sorted(front_rims_set)
    sorted_rear_rims = sorted(rear_rims_set)
    sorted_shared_rims = sorted(shared_rims_set)
    sorted_front_tires = sorted(front_tires_set)
    sorted_rear_tires = sorted(rear_tires_set)
    sorted_shared_tires = sorted(shared_tires_set)
    sorted_rims = sorted(front_rims_set | rear_rims_set | shared_rims_set)
    sorted_tires = sorted(front_tires_set | rear_tires_set | shared_tires_set)

    # Hard completeness assertions across all chassis
    zero_slot_stems = []
    zero_ext_stems = []
    for st, cm in chassis_manifest.items():
        fl = cm["keySlots"].get("wheel_front_left")
        if fl is None or (fl[0] == 0.0 and fl[1] == 0.0 and fl[2] == 0.0):
            zero_slot_stems.append(f"{st} ({cm['rigDepot']})")
        if len(cm["exteriorParts"]) == 0:
            zero_ext_stems.append(f"{st} ({cm['canonicalApp']})")
    if zero_slot_stems:
        raise RuntimeError(f"COMPLETENESS FAIL: {len(zero_slot_stems)} chassis have zero wheel_front_left slot: {', '.join(zero_slot_stems)}")
    if zero_ext_stems:
        raise RuntimeError(f"COMPLETENESS FAIL: {len(zero_ext_stems)} chassis have 0 exteriorParts: {', '.join(zero_ext_stems)}")

    if rig_parent_exceptions:
        print(f"  [NOTE] vehicle_slots bindName exceptions ({len(rig_parent_exceptions)}): {'; '.join(rig_parent_exceptions)}")
    else:
        print(f"  [ASSERT PASS] All {len(valid_stems)}/{len(valid_stems)} chassis bind vehicle_slots -> deformation_rig.")
    print(f"  [ASSERT PASS] All {len(chassis_manifest)}/{len(chassis_manifest)} chassis resolved non-zero SE(3) rigs/slots AND >0 exteriorParts.")

    manifest_obj = {
        "schemaVersion": 1,
        "chassisCount": len(chassis_manifest),
        "type66_02_exists": bool(type66_exists),
        "glbDir": glb_dir,
        "rigParentExceptions": rig_parent_exceptions,
        "beaterPlayerDetails": beater_player_details,
        "tireBboxes": tire_bbox_map,
        "stockWheelCatalog": {
            "rims": sorted_rims,
            "tires": sorted_tires,
            "frontRims": sorted_front_rims,
            "rearRims": sorted_rear_rims,
            "sharedRims": sorted_shared_rims,
            "frontTires": sorted_front_tires,
            "rearTires": sorted_rear_tires,
            "sharedTires": sorted_shared_tires,
        },
        "chassis": chassis_manifest,
    }

    encoded = json.dumps(manifest_obj, indent=2).encode("utf-8")
    new_sha = hashlib.sha256(encoded).hexdigest()
    changed = True
    if os.path.isfile(out_manifest):
        with open(out_manifest, "rb") as fh:
            old_sha = hashlib.sha256(fh.read()).hexdigest()
        if old_sha == new_sha:
            changed = False

    if changed:
        tmp = f"{out_manifest}.{os.getpid()}.{uuid.uuid4().hex[:6]}.tmp"
        with open(tmp, "wb") as fh:
            fh.write(encoded)
        os.replace(tmp, out_manifest)
        status_tok = "MANIFEST_WRITTEN"
    else:
        status_tok = "MANIFEST_UNCHANGED"

    glb_count = len([f for f in os.listdir(glb_dir) if f.lower().endswith(".glb")]) if os.path.isdir(glb_dir) else 0
    print(
        f"[PASS] {status_tok} sha256={new_sha[:16]} chassis={len(chassis_manifest)} "
        f"glbs={glb_count} catalog=({len(sorted_rims)} rims, {len(sorted_tires)} tires) manifest='{out_manifest}'"
    )


def main():
    p = argparse.ArgumentParser(description="Fast stdlib Python donor reference scanner & manifest assembler")
    p.add_argument("--mode", required=True, choices=["scan-refs", "assemble"])
    p.add_argument("--cache-root", required=True)
    p.add_argument("--discovered-json", required=True)
    p.add_argument("--out", required=True)
    p.add_argument("--type66-exists", type=int, default=0)
    args = p.parse_args()

    disc = load_json_fast(args.discovered_json)
    discovered_ents = disc["discoveredEnts"] if isinstance(disc, dict) else list(disc)

    if args.mode == "scan-refs":
        scan_refs(args.cache_root, discovered_ents, args.out)
    else:
        assemble_manifest(args.cache_root, discovered_ents, bool(args.type66_exists), args.out)


if __name__ == "__main__":
    main()
