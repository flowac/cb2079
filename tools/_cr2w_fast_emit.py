"""
Cyberpunk 2079 (Patch 2.51) - Fast Python CR2W JSON Emitter & Round-Trip Verifier.
Stdlib-only Python 3 (run via Blender's bundled python.exe) eliminating Windows PowerShell 5.1
ConvertTo-Json | ConvertFrom-Json Deep-Clone hot loops in:
  - tools/build_allcars_patch_archive.ps1  (allcars-emit, allcars-verify)
  - tools/build_car_mods_archive.ps1       (carmods-emit, carmods-verify)
"""

import argparse
import copy
import glob
import hashlib
import json
import math
import os
import re
import sys


def meters_to_bits(meters):
    return int(round(float(meters) * 131072.0))


def rotate_vec_by_quat(q, v):
    qx, qy, qz, qw = float(q[0]), float(q[1]), float(q[2]), float(q[3])
    vx, vy, vz = float(v[0]), float(v[1]), float(v[2])
    tx = 2.0 * (qy * vz - qz * vy)
    ty = 2.0 * (qz * vx - qx * vz)
    tz = 2.0 * (qx * vy - qy * vx)
    return [
        vx + qw * tx + (qy * tz - qz * ty),
        vy + qw * ty + (qz * tx - qx * tz),
        vz + qw * tz + (qx * ty - qy * tx),
    ]


def load_json(path):
    with open(path, "r", encoding="utf-8-sig") as fh:
        return json.load(fh)


def write_json(path, obj, compact=True):
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        if compact:
            json.dump(obj, fh, separators=(",", ":"))
        else:
            json.dump(obj, fh, indent=2)


def sha12_depot(depot_rel):
    return hashlib.sha256(depot_rel.strip().lower().encode("utf-8")).hexdigest()[:12]


def find_cached_json(cache_dir, depot_rel, fallback_dir=None):
    base = os.path.basename(depot_rel) + ".json"
    if cache_dir and os.path.isdir(cache_dir):
        exact = os.path.join(cache_dir, f"{sha12_depot(depot_rel)}_{base}")
        if os.path.isfile(exact):
            return exact
        plain = os.path.join(cache_dir, base)
        if os.path.isfile(plain):
            return plain
        matches = glob.glob(os.path.join(cache_dir, f"*_{base}"))
        if matches:
            return matches[0]
    if fallback_dir and os.path.isdir(fallback_dir):
        plain = os.path.join(fallback_dir, base)
        if os.path.isfile(plain):
            return plain
    return None


def find_max_handle_id(obj, default_min=2000):
    max_id = default_min
    stack = [obj]
    while stack:
        cur = stack.pop()
        if isinstance(cur, dict):
            for k, v in cur.items():
                if k in ("HandleId", "HandleRefId") and isinstance(v, (str, int)):
                    try:
                        iv = int(v)
                        if iv > max_id:
                            max_id = iv
                    except ValueError:
                        pass
                elif isinstance(v, (dict, list)):
                    stack.append(v)
        elif isinstance(cur, list):
            for item in cur:
                if isinstance(item, (dict, list)):
                    stack.append(item)
    return max_id


# ===========================================================================
# Shared CR2W Builders (AllCars + CarMods)
# ===========================================================================

def make_ent_mesh_pair(
    tpl_comp,
    tpl_chunk,
    comp_name,
    mesh_path,
    mesh_app,
    slot_name,
    cruid,
    next_hid,
    is_enabled=0,
    pos_meters=(0.0, 0.0, 0.0),
    yaw_deg=0.0,
    scale_xyz=(1.0, 1.0, 1.0),
    pos_bits_override=None,
    quat_override=None,
    orient_dict_override=None,
):
    c = copy.deepcopy(tpl_comp)
    ch = copy.deepcopy(tpl_chunk)
    if orient_dict_override is not None:
        qi = float(orient_dict_override["i"])
        qj = float(orient_dict_override["j"])
        qk = float(orient_dict_override["k"])
        qr = float(orient_dict_override["r"])
    elif quat_override is not None and len(quat_override) == 4:
        qi, qj, qk, qr = [float(x) for x in quat_override]
    else:
        qi = 0.0
        qj = 0.0
        half_rad = math.radians(float(yaw_deg)) * 0.5
        qk = math.sin(half_rad)
        qr = math.cos(half_rad)
        if abs(qk) < 1e-12:
            qk = 0.0
        if abs(qr) < 1e-12:
            qr = 0.0

    if pos_bits_override is not None and len(pos_bits_override) == 3:
        px, py, pz = int(pos_bits_override[0]), int(pos_bits_override[1]), int(pos_bits_override[2])
    else:
        px = meters_to_bits(pos_meters[0])
        py = meters_to_bits(pos_meters[1])
        pz = meters_to_bits(pos_meters[2])

    for o in (c, ch):
        o["name"]["$value"] = comp_name
        o["id"] = str(cruid)
        o["isEnabled"] = int(is_enabled)
        o["mesh"]["DepotPath"]["$value"] = mesh_path
        o["mesh"]["DepotPath"]["$storage"] = "string"
        o["meshAppearance"]["$value"] = mesh_app
        o["chunkMask"] = "18446744073709551615"
        o["visualScale"]["X"] = float(scale_xyz[0])
        o["visualScale"]["Y"] = float(scale_xyz[1])
        o["visualScale"]["Z"] = float(scale_xyz[2])
        lt = o["localTransform"]
        lt["Position"]["x"]["Bits"] = px
        lt["Position"]["y"]["Bits"] = py
        lt["Position"]["z"]["Bits"] = pz
        lt["Orientation"]["i"] = qi
        lt["Orientation"]["j"] = qj
        lt["Orientation"]["k"] = qk
        lt["Orientation"]["r"] = qr
        o["autoHideDistance"] = 120
        o["LODMode"] = "AlwaysVisible"
        o["forceLODLevel"] = 0
        pt = o.get("parentTransform")
        if isinstance(pt, dict) and isinstance(pt.get("Data"), dict):
            pt["Data"]["bindName"]["$value"] = "vehicle_slots"
            pt["Data"]["slotName"]["$value"] = slot_name

    if isinstance(c.get("parentTransform"), dict) and isinstance(ch.get("parentTransform"), dict):
        if "HandleRefId" in c["parentTransform"] and "HandleId" in ch["parentTransform"]:
            next_hid += 1
            hid = str(next_hid)
            c["parentTransform"]["HandleRefId"] = hid
            ch["parentTransform"]["HandleId"] = hid

    return c, ch, next_hid


def make_ent_light_pair(
    tpl_comp,
    tpl_chunk,
    comp_name,
    cruid,
    next_hid,
    pos_meters,
    radius=2.4,
    scale_vol_fog=22,
    color_rgb=(0, 240, 255),
    light_type="Default",
    flicker_strength=None,
    flicker_period=None,
):
    c = copy.deepcopy(tpl_comp)
    ch = copy.deepcopy(tpl_chunk)
    px = meters_to_bits(pos_meters[0])
    py = meters_to_bits(pos_meters[1])
    pz = meters_to_bits(pos_meters[2])

    for o in (c, ch):
        o["name"]["$value"] = comp_name
        o["id"] = str(cruid)
        o["isEnabled"] = 0
        o["turnOnByDefault"] = 0
        o["emissiveOnly"] = 0
        o["sceneDiffuse"] = 1
        o["sceneSpecular"] = 1
        o["sceneSpecularScale"] = 100
        o["useInParticles"] = 1
        o["useInTransparents"] = 1
        o["useInFog"] = 1
        o["isDestructible"] = 0
        o["autoHideDistance"] = 65
        o["type"] = "LT_Point"
        o["unit"] = "LU_Lumen"
        o["enableLocalShadows"] = 0
        o["lightType"] = light_type
        o["radius"] = float(radius)
        o["intensity"] = 0.0
        o["scaleVolFog"] = int(scale_vol_fog)
        if isinstance(o.get("color"), dict):
            o["color"]["Red"] = int(color_rgb[0])
            o["color"]["Green"] = int(color_rgb[1])
            o["color"]["Blue"] = int(color_rgb[2])
            o["color"]["Alpha"] = 255
        if flicker_strength is not None and isinstance(o.get("flicker"), dict):
            o["flicker"]["flickerStrength"] = float(flicker_strength)
            o["flicker"]["flickerPeriod"] = float(flicker_period or 0.0)
            o["flicker"]["positionOffset"] = 0.0
        lt = o["localTransform"]
        lt["Position"]["x"]["Bits"] = px
        lt["Position"]["y"]["Bits"] = py
        lt["Position"]["z"]["Bits"] = pz
        lt["Orientation"]["i"] = 0.0
        lt["Orientation"]["j"] = 0.0
        lt["Orientation"]["k"] = 0.0
        lt["Orientation"]["r"] = 1.0
        pt = o.get("parentTransform")
        if isinstance(pt, dict) and isinstance(pt.get("Data"), dict):
            pt["Data"]["bindName"]["$value"] = "vehicle_slots"
            pt["Data"]["slotName"]["$value"] = "Base"

    if isinstance(c.get("parentTransform"), dict) and isinstance(ch.get("parentTransform"), dict):
        if "HandleRefId" in c["parentTransform"] and "HandleId" in ch["parentTransform"]:
            next_hid += 1
            hid = str(next_hid)
            c["parentTransform"]["HandleRefId"] = hid
            ch["parentTransform"]["HandleId"] = hid

    return c, ch, next_hid


# ===========================================================================
# Workstream 1A-1: AllCars 98-Chassis Patch Emit & Round-Trip Verify
# ===========================================================================

BUDGET_CEILING = 233

BEATER_CUSTOM_APP_MAX = {
    "v_standard2_archer_hella__basic_01": 180,
    "v_standard2_mizutani_hozuki__basic_01": 180,
    "v_standard2_makigai_maimai_01_basic_01": 172,
    "v_standard2_thorton_galena_01__basic_01": 172,
}

HERO_CORD_MAP_BASE = {
    "panam_vehicle": "base\\vehicles\\cb2079\\aero\\cb2079_xmas_cord_panam.mesh",
    "judy_van": "base\\vehicles\\cb2079\\aero\\cb2079_xmas_cord_judy.mesh",
    "v_standard2_archer_hella__basic_01": "base\\vehicles\\cb2079\\aero\\cb2079_xmas_cord_hella.mesh",
    "v_standard2_makigai_maimai_01_basic_01": "base\\vehicles\\cb2079\\aero\\cb2079_xmas_cord_maimai.mesh",
    "v_standard2_thorton_galena_01__basic_01": "base\\vehicles\\cb2079\\aero\\cb2079_xmas_cord_galena.mesh",
    "v_standard2_mizutani_hozuki__basic_01": "base\\vehicles\\cb2079\\aero\\cb2079_xmas_cord_hozuki.mesh",
    "v_sport2_quadra_type66_nomad__basic_01": "base\\vehicles\\cb2079\\aero\\cb2079_xmas_cord_javelina.mesh",
    "v_sport2_quadra_type66__basic_01": "base\\vehicles\\cb2079\\aero\\cb2079_xmas_cord_rowley.mesh",
}

HERO_WRAP_MAP_BASE = {
    "panam_vehicle": ("base\\vehicles\\cb2079\\aero\\cb2079_xmas_hero_wrap_panam_a.mesh", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_hero_wrap_panam_b.mesh"),
    "judy_van": ("base\\vehicles\\cb2079\\aero\\cb2079_xmas_hero_wrap_judy_a.mesh", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_hero_wrap_judy_b.mesh"),
    "v_standard2_archer_hella__basic_01": ("base\\vehicles\\cb2079\\aero\\cb2079_xmas_hero_wrap_hella_a.mesh", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_hero_wrap_hella_b.mesh"),
    "v_standard2_makigai_maimai_01_basic_01": ("base\\vehicles\\cb2079\\aero\\cb2079_xmas_hero_wrap_maimai_a.mesh", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_hero_wrap_maimai_b.mesh"),
    "v_standard2_thorton_galena_01__basic_01": ("base\\vehicles\\cb2079\\aero\\cb2079_xmas_hero_wrap_galena_a.mesh", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_hero_wrap_galena_b.mesh"),
    "v_standard2_mizutani_hozuki__basic_01": ("base\\vehicles\\cb2079\\aero\\cb2079_xmas_hero_wrap_hozuki_a.mesh", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_hero_wrap_hozuki_b.mesh"),
    "v_sport2_quadra_type66_nomad__basic_01": ("base\\vehicles\\cb2079\\aero\\cb2079_xmas_hero_wrap_javelina_a.mesh", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_hero_wrap_javelina_b.mesh"),
    "v_sport2_quadra_type66__basic_01": ("base\\vehicles\\cb2079\\aero\\cb2079_xmas_hero_wrap_rowley_a.mesh", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_hero_wrap_rowley_b.mesh"),
}

RIM_MESHES = [
    (1, "base\\vehicles\\cb2079\\wheels\\wheel_01_te37.mesh"),
    (2, "base\\vehicles\\cb2079\\wheels\\wheel_02_mesh.mesh"),
    (3, "base\\vehicles\\cb2079\\wheels\\wheel_03_tuner10.mesh"),
    (4, "base\\vehicles\\cb2079\\wheels\\wheel_04_turbofan.mesh"),
    (5, "base\\vehicles\\cb2079\\wheels\\wheel_05_dub_barrel.mesh"),
    (6, "base\\vehicles\\cb2079\\wheels\\wheel_06_cyber_barrel.mesh"),
    (7, "base\\vehicles\\cb2079\\wheels\\wheel_07_steelie.mesh"),
    (8, "base\\vehicles\\cb2079\\wheels\\wheel_07_steelie_raw.mesh"),
]

TSW_MESHES = [
    ("thin", "base\\vehicles\\cb2079\\wheels\\tire_01_ultrathin.mesh"),
    ("thick", "base\\vehicles\\cb2079\\wheels\\tire_02_thick.mesh"),
    ("knob", "base\\vehicles\\cb2079\\wheels\\tire_03_knobby.mesh"),
]

SPINNER_MESHES = [
    (5, "base\\vehicles\\cb2079\\wheels\\wheel_05_dub_spinner.mesh"),
    (6, "base\\vehicles\\cb2079\\wheels\\wheel_06_cyber_spinner.mesh"),
    (9, "base\\vehicles\\cb2079\\wheels\\wheel_09_firestar_spinner.mesh"),
    (10, "base\\vehicles\\cb2079\\wheels\\wheel_10_davin_rev_spinner.mesh"),
    (11, "base\\vehicles\\cb2079\\wheels\\wheel_11_chopper_spinner.mesh"),
    (12, "base\\vehicles\\cb2079\\wheels\\wheel_12_bellagio_spinner.mesh"),
]

STANDARD_BRAKE_SLOT_DEFS = [
    ("brake_front_left", "break_front_left"),
    ("brake_front_right", "break_front_right"),
    ("brake_back_left", "swingarm_back_left"),
    ("brake_back_right", "swingarm_back_right"),
]

# Verified non-spinning knuckle/swingarm bones on v_sport2_quadra_type66_01__basic_01.rig
# (CarMods injects these 4 brake_* slots into v_sport2_quadra_type66__basic_01.ent)
TYPE66_BASIC_BRAKE_DELTAS = {
    "fl": {"purePos": [0.080, 0.0, 0.0], "pureOri": [0.0, 0.0, 0.0, 1.0]},
    "fr": {"purePos": [-0.080, 0.0, 0.0], "pureOri": [0.0, 0.0, 1.0, 0.0]},
    "bl": {"purePos": [-0.001, 0.0, 0.0], "pureOri": [0.0, 0.0, 0.0, 1.0]},
    "br": {"purePos": [0.001, 0.0, 0.0], "pureOri": [0.0, 0.0, 1.0, 0.0]},
}

# Verified non-spinning knuckle/swingarm bones on v_standard25_villefort_columbus_01__basic_01.rig
# (AllCars judy_van_patch.ent replaces vehicle_slots in-place via ArchiveXL resource: patch:
# preserving all vanilla slots + appending brake_{front,back}_{left,right} -> break_front_*/swingarm_back_*)
JUDY_VAN_BRAKE_DELTAS = {
    "fl": {"purePos": [0.080, 0.0, 0.0], "pureOri": [0.0, 0.0, 0.0, 1.0]},
    "fr": {"purePos": [-0.080, 0.0, 0.0], "pureOri": [0.0, 0.0, 1.0, 0.0]},
    "bl": {"purePos": [-0.001, 0.0, 0.0], "pureOri": [0.0, 0.0, 0.0, 1.0]},
    "br": {"purePos": [0.001, 0.0, 0.0], "pureOri": [0.0, 0.0, 1.0, 0.0]},
}

ALLCARS_INJECT_BRAKE_SLOTS_STEMS = {"judy_van"}

# Per-chassis preferred spinner style ordering when <= 230 budget only admits a subset of styles
# (Judy Van has maxAppComps=124 + 100 base patch comps = 224 -> 1 style = +4 comps = 228 <= 230;
# prioritize style 6 cyber tri-blade to match Judy's callable default sp=2 -> compId 6).
CHASSIS_PREFERRED_SPINNER_IDS = {
    "judy_van": [6, 5, 9, 10, 11, 12],
}

CORNER_TO_BRAKE_SLOT = {
    "fl": "brake_front_left",
    "fr": "brake_front_right",
    "bl": "brake_back_left",
    "br": "brake_back_right",
    "flb": "brake_front_left_b",
    "frb": "brake_front_right_b",
    "blb": "brake_back_left_b",
    "brb": "brake_back_right_b",
}


def make_patched_vehicle_slots_pair(orig_ent_obj, next_hid, brake_slot_defs):
    """Clone donor vehicle_slots entSlotComponent (preserving exact name + vanilla CRUID for
    ArchiveXL in-place MergeComponents replacement) and append missing brake_* slots."""
    rc = orig_ent_obj["Data"]["RootChunk"]
    orig_vs_comp = None
    orig_vs_chunk = None
    for c in (rc.get("components") or []):
        if c.get("$type") == "entSlotComponent" and (c.get("name") or {}).get("$value") == "vehicle_slots":
            orig_vs_comp = c
            break
    for ch in ((rc.get("compiledData") or {}).get("Data", {}).get("Chunks") or []):
        if ch.get("$type") == "entSlotComponent" and (ch.get("name") or {}).get("$value") == "vehicle_slots":
            orig_vs_chunk = ch
            break
    if orig_vs_comp is None or orig_vs_chunk is None:
        raise RuntimeError("Donor .ent missing vehicle_slots entSlotComponent for in-place brake slot injection")
    comp_id = str(orig_vs_comp.get("id", ""))
    chunk_id = str(orig_vs_chunk.get("id", ""))
    if not comp_id or comp_id != chunk_id:
        raise RuntimeError(f"Donor vehicle_slots CRUID mismatch: comp={comp_id} chunk={chunk_id}")
    pt_data = (orig_vs_chunk.get("parentTransform") or {}).get("Data") or {}
    if (pt_data.get("bindName") or {}).get("$value") != "deformation_rig":
        raise RuntimeError(f"Unexpected donor vehicle_slots bindName: {pt_data.get('bindName')}")

    vs_comp = copy.deepcopy(orig_vs_comp)
    vs_chunk = copy.deepcopy(orig_vs_chunk)
    next_hid += 1
    hid = str(next_hid)
    if isinstance(vs_comp.get("parentTransform"), dict) and "HandleRefId" in vs_comp["parentTransform"]:
        vs_comp["parentTransform"]["HandleRefId"] = hid
    if isinstance(vs_chunk.get("parentTransform"), dict) and "HandleId" in vs_chunk["parentTransform"]:
        vs_chunk["parentTransform"]["HandleId"] = hid

    for obj in (vs_comp, vs_chunk):
        slots = obj.get("slots")
        if not isinstance(slots, list):
            raise RuntimeError("Donor vehicle_slots missing slots list")
        existing = {(s.get("slotName") or {}).get("$value", "") for s in slots}
        for s_name, b_name in brake_slot_defs:
            if s_name not in existing:
                slots.append({
                    "$type": "entSlot",
                    "boneName": {"$type": "CName", "$storage": "string", "$value": b_name},
                    "relativePosition": {"$type": "Vector3", "X": 0, "Y": 0, "Z": 0},
                    "relativeRotation": {"$type": "Quaternion", "i": 0, "j": 0, "k": 0, "r": 1},
                    "slotName": {"$type": "CName", "$storage": "string", "$value": s_name},
                })
    return vs_comp, vs_chunk, chunk_id, next_hid


def cmd_allcars_emit(args):
    manifest = load_json(args.manifest)
    fitment_db = load_json(args.fitment)
    tpl_app = load_json(args.template_app_json)

    app_def = None
    for ap in tpl_app["Data"]["RootChunk"]["appearances"]:
        if ap["Data"]["name"]["$value"] == "player_01":
            app_def = ap["Data"]
            break
    if app_def is None:
        raise RuntimeError("Could not find player_01 in template app JSON")

    mesh_tpl_comp = mesh_tpl_chunk = None
    light_tpl_comp = light_tpl_chunk = None
    for c, ch in zip(app_def["components"], app_def["compiledData"]["Data"]["Chunks"]):
        t = c.get("$type", "")
        has_pt = isinstance(ch.get("parentTransform"), dict) and isinstance(ch["parentTransform"].get("Data"), dict)
        if mesh_tpl_comp is None and t == "entMeshComponent" and has_pt:
            mesh_tpl_comp, mesh_tpl_chunk = c, ch
        if light_tpl_comp is None and t == "vehicleLightComponent" and has_pt:
            light_tpl_comp, light_tpl_chunk = c, ch
    if mesh_tpl_comp is None or light_tpl_comp is None:
        raise RuntimeError("Failed to extract mesh/light templates from makigai_maimai__basic.app.json")

    hero_cord_map = dict(HERO_CORD_MAP_BASE)
    hero_wrap_map = dict(HERO_WRAP_MAP_BASE)
    if fitment_db.get("type66_02_exists"):
        hero_cord_map["v_sport2_quadra_type66_02__basic_01"] = "base\\vehicles\\cb2079\\aero\\cb2079_xmas_cord_rowley.mesh"
        hero_wrap_map["v_sport2_quadra_type66_02__basic_01"] = ("base\\vehicles\\cb2079\\aero\\cb2079_xmas_hero_wrap_rowley_a.mesh", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_hero_wrap_rowley_b.mesh")

    chassis_manifest = manifest["chassis"]
    fit_chassis = fitment_db["chassis"]
    os.makedirs(args.patch_json_dir, exist_ok=True)

    cruid_counter = 9208000000000000000
    xl_map = {}
    built_patches = []
    slotless_brake_patches = []
    stem_max_app_audit = {}
    stem_6w_audit = {}
    stem_body_width = {}
    stem_brake_deltas = {}
    stem_replaced_vs_cruid = {}

    for stem in sorted(chassis_manifest.keys()):
        cdata = chassis_manifest[stem]
        fit_rec = fit_chassis.get(stem)
        if fit_rec is None:
            raise RuntimeError(f"Chassis '{stem}' missing from chassis_fitment_98.json")

        primary_ent = cdata["primaryEnt"]
        ent_json_path = find_cached_json(args.json_ent_dir, primary_ent)
        if not ent_json_path:
            raise RuntimeError(f"Missing cached ent JSON for {stem} ({primary_ent}) in {args.json_ent_dir}")
        ent_obj = load_json(ent_json_path)

        is_6w_f = bool(cdata.get("is6wFront", False))
        is_6w_r = bool(cdata.get("is6wRear", False))
        inject_brake_slots = stem in ALLCARS_INJECT_BRAKE_SLOTS_STEMS
        has_brakes = bool(cdata.get("hasBrakes", False)) or inject_brake_slots
        if stem == "v_sport2_quadra_type66__basic_01":
            has_brakes = True
        has_brakes_fb = bool(cdata.get("hasBrakesFrontB", False))
        has_brakes_rb = bool(cdata.get("hasBrakesRearB", False))
        stem_6w_audit[stem] = {"F": is_6w_f, "R": is_6w_r}

        max_app = int(BEATER_CUSTOM_APP_MAX.get(stem, cdata.get("maxAppComps", fit_rec.get("maxAppComps", 0))))
        stem_max_app_audit[stem] = max_app

        body_width_actual = float(fit_rec["bodyWidthActual"])
        stem_body_width[stem] = body_width_actual

        splitter_pos = [float(x) for x in fit_rec["splitterPos"]]
        lip_pos = [float(x) for x in fit_rec["lipSpoilerPos"]]
        wing_pos = [float(x) for x in fit_rec["wingSpoilerPos"]]
        front_aero_scale = [float(x) for x in fit_rec["frontAeroScale"]]
        rear_aero_scale = [float(x) for x in fit_rec["rearAeroScale"]]
        clk_scale = [float(x) for x in fit_rec["clkScale"]]
        rail_front_scale = [float(x) for x in fit_rec["railFrontScale"]]
        rail_rear_scale = [float(x) for x in fit_rec["railRearScale"]]
        plow_scale = [float(x) for x in fit_rec["plowScale"]]
        tail_anchor = [float(x) for x in fit_rec["tailAnchorPos"]]
        ecu_pos = [float(x) for x in fit_rec["ecuPos"]]
        ecu_yaw = float(fit_rec["ecuYaw"])
        lights_cfg = {k: [float(v) for v in fit_rec["lights"][k]] for k in ("L", "R", "F", "B", "Nos", "Purge")}

        axles = fit_rec["axles"]
        corners_map = fit_rec.get("corners") or {}
        front_w_scale = [float(x) for x in axles["front"]["scale"]]
        rear_w_scale = [float(x) for x in axles["rear"]["scale"]]
        front_w_bits = [int(axles["front"]["posXBits"]), 0, 0]
        rear_w_bits = [int(axles["rear"]["posXBits"]), 0, 0]
        fb_ax = axles.get("front_b")
        rb_ax = axles.get("rear_b")
        front_b_scale = [float(x) for x in fb_ax["scale"]] if fb_ax else front_w_scale
        rear_b_scale = [float(x) for x in rb_ax["scale"]] if rb_ax else rear_w_scale
        front_b_bits = [int(fb_ax["posXBits"]), 0, 0] if fb_ax else front_w_bits
        rear_b_bits = [int(rb_ax["posXBits"]), 0, 0] if rb_ax else rear_w_bits

        def get_corner_rim_cfg(ctag, fb_sc, fb_bits):
            cm = corners_map.get(ctag)
            if cm and "rimScaleX" in cm and "rimScaleYZ" in cm and "rimPosXBits" in cm:
                return (
                    [float(cm["rimScaleX"]), float(cm["rimScaleYZ"]), float(cm["rimScaleYZ"])],
                    [int(cm["rimPosXBits"]), 0, 0],
                )
            return fb_sc, fb_bits

        def get_corner_qp_cfg(ctag, ax_key, fb_sc, fb_bits):
            cm = corners_map.get(ctag)
            if cm and "quartzPairScale" in cm and "quartzPairPosXBits" in cm:
                return (
                    [float(x) for x in cm["quartzPairScale"]],
                    [int(cm["quartzPairPosXBits"]), 0, 0],
                )
            ax = axles.get(ax_key) or {}
            if "quartzPairScale" in ax and "quartzPairPosXBits" in ax:
                return (
                    [float(x) for x in ax["quartzPairScale"]],
                    [int(ax["quartzPairPosXBits"]), 0, 0],
                )
            return fb_sc, fb_bits

        is_beater = stem in BEATER_CUSTOM_APP_MAX

        # Clean patch .ent
        prc = ent_obj["Data"]["RootChunk"]
        prc["appearances"] = []
        prc["defaultAppearance"]["$value"] = "None"
        prc["includes"] = []
        prc["inplaceResources"] = []

        next_h = 500
        comps = []
        chunks = [copy.deepcopy(prc["compiledData"]["Data"]["Chunks"][0])]
        cruid_dict = {"0": "0"}
        dep_set = set()
        c_idx = 1
        replaced_vanilla_comps = 0

        if inject_brake_slots:
            vs_comp, vs_chunk, vs_cruid, next_h = make_patched_vehicle_slots_pair(ent_obj, next_h, STANDARD_BRAKE_SLOT_DEFS)
            comps.append(vs_comp)
            chunks.append(vs_chunk)
            cruid_dict[str(c_idx)] = vs_cruid
            c_idx += 1
            replaced_vanilla_comps = 1
            stem_replaced_vs_cruid[stem] = vs_cruid

        def net_comps():
            return len(comps) - replaced_vanilla_comps

        def add_mesh(c_name, m_path, s_name, pos_m, yaw_d, sc_xyz, pos_bits_ov=None, quat_ov=None, mesh_app="default"):
            nonlocal cruid_counter, next_h, c_idx
            cruid_counter += 1
            cid = str(cruid_counter)
            comp, chunk, next_h = make_ent_mesh_pair(
                mesh_tpl_comp, mesh_tpl_chunk, c_name, m_path, mesh_app, s_name, cid, next_h,
                is_enabled=0, pos_meters=pos_m, yaw_deg=yaw_d, scale_xyz=sc_xyz,
                pos_bits_override=pos_bits_ov, quat_override=quat_ov,
            )
            comps.append(comp)
            chunks.append(chunk)
            cruid_dict[str(c_idx)] = cid
            c_idx += 1
            dep_set.add(m_path)

        def add_light(c_name, pos_m, rad, fog, rgb):
            nonlocal cruid_counter, next_h, c_idx
            cruid_counter += 1
            cid = str(cruid_counter)
            comp, chunk, next_h = make_ent_light_pair(
                light_tpl_comp, light_tpl_chunk, c_name, cid, next_h,
                pos_meters=pos_m, radius=rad, scale_vol_fog=fog, color_rgb=rgb, light_type="Default",
            )
            comps.append(comp)
            chunks.append(chunk)
            cruid_dict[str(c_idx)] = cid
            c_idx += 1

        # 1. Splitters 1..7 + Spoilers 1..9
        for s in range(1, 5):
            add_mesh(f"cb2079_splitter_{s}", f"base\\vehicles\\cb2079\\aero\\cb2079_splitter_{s}.mesh", "Base", splitter_pos, 0.0, front_aero_scale)
        add_mesh("cb2079_splitter_5", "base\\vehicles\\cb2079\\aero\\cb2079_splitter_5.mesh", "Base", splitter_pos, 0.0, rail_front_scale)
        add_mesh("cb2079_splitter_6", "base\\vehicles\\cb2079\\aero\\cb2079_splitter_6.mesh", "Base", splitter_pos, 0.0, plow_scale)
        add_mesh("cb2079_splitter_7", "base\\vehicles\\cb2079\\aero\\cb2079_splitter_7.mesh", "Base", splitter_pos, 0.0, plow_scale)

        for s in range(1, 8):
            t_pos = lip_pos if s in (1, 6) else wing_pos
            t_sc = clk_scale if s == 7 else rear_aero_scale
            add_mesh(f"cb2079_spoiler_{s}", f"base\\vehicles\\cb2079\\aero\\cb2079_spoiler_{s}.mesh", "Base", t_pos, 0.0, t_sc)
        add_mesh("cb2079_spoiler_8", "base\\vehicles\\cb2079\\aero\\cb2079_spoiler_8.mesh", "Base", wing_pos, 0.0, rail_rear_scale)
        add_mesh("cb2079_spoiler_9", "base\\vehicles\\cb2079\\aero\\cb2079_spoiler_9.mesh", "Base", lip_pos, 0.0, rail_rear_scale)

        # 1b. Stacked Double Rear Wings + Welds + Xmas + Cord + Tail + Light
        add_mesh("cb2079_stack_sleeve", "base\\vehicles\\cb2079\\aero\\cb2079_stack_sleeve.mesh", "Base", wing_pos, 0.0, rear_aero_scale)
        for sw in range(1, 6):
            sw_sc = clk_scale if sw == 4 else (rail_rear_scale if sw == 5 else rear_aero_scale)
            add_mesh(f"cb2079_stack_wing_{sw}", f"base\\vehicles\\cb2079\\aero\\cb2079_stack_wing_{sw}.mesh", "Base", wing_pos, 0.0, sw_sc)

        add_mesh("cb2079_weld_front", "base\\vehicles\\cb2079\\aero\\cb2079_weld_front.mesh", "Base", splitter_pos, 0.0, front_aero_scale)
        add_mesh("cb2079_weld_plow", "base\\vehicles\\cb2079\\aero\\cb2079_weld_plow.mesh", "Base", splitter_pos, 0.0, plow_scale)
        add_mesh("cb2079_weld_rear_lip", "base\\vehicles\\cb2079\\aero\\cb2079_weld_rear_lip.mesh", "Base", lip_pos, 0.0, rear_aero_scale)
        add_mesh("cb2079_weld_rear_wing", "base\\vehicles\\cb2079\\aero\\cb2079_weld_rear_wing.mesh", "Base", wing_pos, 0.0, rear_aero_scale)
        add_mesh("cb2079_weld_rear_clk", "base\\vehicles\\cb2079\\aero\\cb2079_weld_rear_clk.mesh", "Base", wing_pos, 0.0, clk_scale)

        add_mesh("cb2079_xmas_front_a", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_front_a.mesh", "Base", splitter_pos, 0.0, front_aero_scale)
        add_mesh("cb2079_xmas_front_b", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_front_b.mesh", "Base", splitter_pos, 0.0, front_aero_scale)
        add_mesh("cb2079_xmas_plow_a", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_plow_a.mesh", "Base", splitter_pos, 0.0, plow_scale)
        add_mesh("cb2079_xmas_plow_b", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_plow_b.mesh", "Base", splitter_pos, 0.0, plow_scale)
        add_mesh("cb2079_xmas_lip_a", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_lip_a.mesh", "Base", lip_pos, 0.0, rear_aero_scale)
        add_mesh("cb2079_xmas_lip_b", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_lip_b.mesh", "Base", lip_pos, 0.0, rear_aero_scale)
        add_mesh("cb2079_xmas_wing_a", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_wing_a.mesh", "Base", wing_pos, 0.0, rear_aero_scale)
        add_mesh("cb2079_xmas_wing_b", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_wing_b.mesh", "Base", wing_pos, 0.0, rear_aero_scale)
        # Dedicated 2nd-spoiler stacked wing xmas overlay pair across all 98 chassis
        add_mesh("cb2079_xmas_stack_a", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_wing_a.mesh", "Base", wing_pos, 0.0, rear_aero_scale)
        add_mesh("cb2079_xmas_stack_b", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_wing_b.mesh", "Base", wing_pos, 0.0, rear_aero_scale)

        if stem in hero_cord_map:
            add_mesh("cb2079_xmas_cord", hero_cord_map[stem], "Base", [0.0, 0.0, 0.0], 0.0, [1.0, 1.0, 1.0])
        else:
            add_mesh("cb2079_xmas_cord", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_cord_generic.mesh", "Base", lip_pos, 0.0, rear_aero_scale)
        if stem in hero_wrap_map:
            wrap_a_mesh, wrap_b_mesh = hero_wrap_map[stem]
            add_mesh("cb2079_xmas_hero_wrap_a", wrap_a_mesh, "Base", [0.0, 0.0, 0.0], 0.0, [1.0, 1.0, 1.0])
            add_mesh("cb2079_xmas_hero_wrap_b", wrap_b_mesh, "Base", [0.0, 0.0, 0.0], 0.0, [1.0, 1.0, 1.0])

        tx, ty, tz1 = tail_anchor
        add_mesh("cb2079_xmas_tail_1", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_tail_1.mesh", "Base", [tx, ty, tz1], 0.0, [1.0, 1.0, 1.0])
        add_mesh("cb2079_xmas_tail_2", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_tail_2.mesh", "Base", [tx, ty, round(tz1 - 0.32, 3)], 0.0, [1.0, 1.0, 1.0])
        add_mesh("cb2079_xmas_tail_3", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_tail_3.mesh", "Base", [tx, ty, round(tz1 - 0.64, 3)], 0.0, [1.0, 1.0, 1.0])

        xmas_l_pos = [0.0, round(lip_pos[1] - 0.18, 3), round(lip_pos[2] + 0.25, 3)]
        add_light("cb2079_xmas_light", xmas_l_pos, 2.8, 20, (255, 210, 140))

        def emit_tier1o_overlays():
            if (max_app + net_comps() + 8) <= BUDGET_CEILING:
                add_mesh("cb2079_weld_rail_f", "base\\vehicles\\cb2079\\aero\\cb2079_weld_rail_f.mesh", "Base", splitter_pos, 0.0, rail_front_scale)
                add_mesh("cb2079_xmas_rail_f_a", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_rail_f_a.mesh", "Base", splitter_pos, 0.0, rail_front_scale)
                add_mesh("cb2079_xmas_rail_f_b", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_rail_f_b.mesh", "Base", splitter_pos, 0.0, rail_front_scale)
                add_mesh("cb2079_weld_rail_r", "base\\vehicles\\cb2079\\aero\\cb2079_weld_rail_r.mesh", "Base", wing_pos, 0.0, rail_rear_scale)
                add_mesh("cb2079_xmas_rail_r_a", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_rail_r_a.mesh", "Base", wing_pos, 0.0, rail_rear_scale)
                add_mesh("cb2079_xmas_rail_r_b", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_rail_r_b.mesh", "Base", wing_pos, 0.0, rail_rear_scale)
                add_mesh("cb2079_xmas_clk_a", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_clk_a.mesh", "Base", wing_pos, 0.0, clk_scale)
                add_mesh("cb2079_xmas_clk_b", "base\\vehicles\\cb2079\\aero\\cb2079_xmas_clk_b.mesh", "Base", wing_pos, 0.0, clk_scale)
            else:
                print(f"  [TIER-1o OVERLAYS DROP] {stem}: maxApp={max_app}, patch={net_comps()}, total={max_app + net_comps()} <= {BUDGET_CEILING}")

        is_heavy_multi_axle = (is_6w_f or is_6w_r) and (not is_beater) and (stem not in hero_wrap_map)
        # Keep 4w & hero priority unchanged (TIER-1o before wheels); defer TIER-1o on non-hero 6w/8w trucks
        # so heavy utility trucks (kaukaz_bratsk 6w/8w, mahir_mt28_coach) prioritize TIER-1b + TIER-1w <= 233.
        if not is_heavy_multi_axle:
            emit_tier1o_overlays()

        # 2. ECU laptop + 6 lights + universal std wheels/sidewalls/spinners + wheel sizes on non-beaters
        if not is_beater:
            if (max_app + net_comps() + 1) <= BUDGET_CEILING:
                add_mesh("cb2079_ecu_laptop", "base\\vehicles\\cb2079\\props\\cb2079_ecu_laptop.mesh", "Base", ecu_pos, ecu_yaw, [1.0, 1.0, 1.0])
            else:
                print(f"  [TIER-1d ECU DROP] {stem}: maxApp={max_app}, total={max_app + net_comps()} <= {BUDGET_CEILING}")

            if (max_app + net_comps() + 6) <= BUDGET_CEILING:
                add_light("cb2079_underglow_l", lights_cfg["L"], 2.5, 22, (0, 240, 255))
                add_light("cb2079_underglow_r", lights_cfg["R"], 2.5, 22, (0, 240, 255))
                add_light("cb2079_underglow_f", lights_cfg["F"], 2.2, 18, (0, 240, 255))
                add_light("cb2079_underglow_b", lights_cfg["B"], 2.2, 18, (0, 240, 255))
                add_light("cb2079_nos_light", lights_cfg["Nos"], 2.4, 26, (0, 210, 255))
                add_light("cb2079_nos_purge_light", lights_cfg["Purge"], 2.0, 24, (0, 230, 255))
            else:
                print(f"  [TIER-1c LIGHTS DROP] {stem}: maxApp={max_app}, total={max_app + net_comps()} <= {BUDGET_CEILING}")

            wheel_corners = [
                ("fl", "wheel_front_left", "front", *get_corner_rim_cfg("fl", front_w_scale, front_w_bits)),
                ("fr", "wheel_front_right", "front", *get_corner_rim_cfg("fr", front_w_scale, front_w_bits)),
                ("bl", "wheel_back_left", "rear", *get_corner_rim_cfg("bl", rear_w_scale, rear_w_bits)),
                ("br", "wheel_back_right", "rear", *get_corner_rim_cfg("br", rear_w_scale, rear_w_bits)),
            ]
            if is_6w_f:
                wheel_corners += [
                    ("flb", "wheel_front_left_b", "front_b", *get_corner_rim_cfg("flb", front_b_scale, front_b_bits)),
                    ("frb", "wheel_front_right_b", "front_b", *get_corner_rim_cfg("frb", front_b_scale, front_b_bits)),
                ]
            if is_6w_r:
                wheel_corners += [
                    ("blb", "wheel_back_left_b", "rear_b", *get_corner_rim_cfg("blb", rear_b_scale, rear_b_bits)),
                    ("brb", "wheel_back_right_b", "rear_b", *get_corner_rim_cfg("brb", rear_b_scale, rear_b_bits)),
                ]

            wheel_add_count = (len(RIM_MESHES) + len(TSW_MESHES)) * len(wheel_corners)
            fit_wheels_no_spinners = (max_app + net_comps() + wheel_add_count) <= BUDGET_CEILING

            if fit_wheels_no_spinners:
                for rm_id, rm_mesh in RIM_MESHES:
                    for tag, slot, _axk, sc, bits in wheel_corners:
                        add_mesh(f"cb2079_rim_{rm_id}_std_{tag}", rm_mesh, slot, [0.0, 0.0, 0.0], 0.0, sc, pos_bits_ov=bits)
                for tm_tag, tm_mesh in TSW_MESHES:
                    for tag, slot, _axk, sc, bits in wheel_corners:
                        add_mesh(f"cb2079_tsw_{tm_tag}_std_{tag}", tm_mesh, slot, [0.0, 0.0, 0.0], 0.0, sc, pos_bits_ov=bits)
            else:
                print(f"  [TIER-1b WHEELS DROP] {stem}: maxApp={max_app}, total={max_app + net_comps()} <= {BUDGET_CEILING}")

            # TIER-1a: Per-style budget-gated spinners (decoupled from TIER-1b wheels, placed ahead of TIER-1w!)
            added_spinner_styles = 0
            if has_brakes:
                b_deltas = fit_rec.get("brakeDeltas") or {}
                if not b_deltas and stem == "v_sport2_quadra_type66__basic_01":
                    b_deltas = TYPE66_BASIC_BRAKE_DELTAS
                elif not b_deltas and stem == "judy_van":
                    b_deltas = JUDY_VAN_BRAKE_DELTAS
                if b_deltas:
                    stem_brake_deltas[stem] = b_deltas
                brake_corners = [
                    ("fl", "brake_front_left", *get_corner_rim_cfg("fl", front_w_scale, front_w_bits), [0.080, 0.0, 0.0], 0.0),
                    ("fr", "brake_front_right", *get_corner_rim_cfg("fr", front_w_scale, front_w_bits), [-0.080, 0.0, 0.0], 180.0),
                    ("bl", "brake_back_left", *get_corner_rim_cfg("bl", rear_w_scale, rear_w_bits), [-0.001, 0.0, 0.0], 0.0),
                    ("br", "brake_back_right", *get_corner_rim_cfg("br", rear_w_scale, rear_w_bits), [0.001, 0.0, 0.0], 180.0),
                ]
                if has_brakes_fb:
                    brake_corners += [
                        ("flb", "brake_front_left_b", *get_corner_rim_cfg("flb", front_b_scale, front_b_bits), [0.080, 0.0, 0.0], 0.0),
                        ("frb", "brake_front_right_b", *get_corner_rim_cfg("frb", front_b_scale, front_b_bits), [-0.080, 0.0, 0.0], 180.0),
                    ]
                if has_brakes_rb:
                    brake_corners += [
                        ("blb", "brake_back_left_b", *get_corner_rim_cfg("blb", rear_b_scale, rear_b_bits), [-0.001, 0.0, 0.0], 0.0),
                        ("brb", "brake_back_right_b", *get_corner_rim_cfg("brb", rear_b_scale, rear_b_bits), [0.001, 0.0, 0.0], 180.0),
                    ]
                bc_n = len(brake_corners)
                pref_order = CHASSIS_PREFERRED_SPINNER_IDS.get(stem)
                if pref_order:
                    sp_by_id = {sid: smesh for sid, smesh in SPINNER_MESHES}
                    spinner_iter = [(sid, sp_by_id[sid]) for sid in pref_order if sid in sp_by_id]
                else:
                    spinner_iter = SPINNER_MESHES
                for sp_id, sp_mesh in spinner_iter:
                    if (max_app + net_comps() + bc_n) > BUDGET_CEILING:
                        continue
                    for tag, slot, sc, bits, def_pos, def_yaw in brake_corners:
                        sp_pos_m = def_pos
                        sp_quat = None
                        if tag in b_deltas:
                            bd = b_deltas[tag]
                            pw = [float(bits[0]) / 131072.0, 0.0, 0.0]
                            if "pureOri" in bd and "purePos" in bd:
                                qbw = [float(x) for x in bd["pureOri"]]
                                tbw = [float(x) for x in bd["purePos"]]
                                rp = rotate_vec_by_quat(qbw, pw)
                                sp_pos_m = [rp[0] + tbw[0], rp[1] + tbw[1], rp[2] + tbw[2]]
                            else:
                                qbw = [float(x) for x in bd["ori"]]
                                sp_pos_m = [float(x) for x in bd["pos"]]
                            sp_quat = qbw
                        add_mesh(f"cb2079_spinner_{sp_id}_std_{tag}", sp_mesh, slot, sp_pos_m, def_yaw, sc, quat_ov=sp_quat)
                    added_spinner_styles += 1
                if added_spinner_styles == 0:
                    print(f"  [TIER-1a SPINNERS DROP] {stem}: maxApp={max_app}, patch={net_comps()}, total={max_app + net_comps()} <= {BUDGET_CEILING}")
                    slotless_brake_patches.append(stem + "_patch.ent")
                elif added_spinner_styles < len(SPINNER_MESHES):
                    print(f"  [TIER-1a SPINNERS GATED] {stem}: kept {added_spinner_styles}/{len(SPINNER_MESHES)} styles, total={max_app + net_comps()} <= {BUDGET_CEILING}")
                # Companion recessed DUB barrel (+4/+6/+8 comps) when TIER-1b dropped so OEM wheel faces never occlude spinners
                if added_spinner_styles > 0 and not fit_wheels_no_spinners and (max_app + net_comps() + len(wheel_corners)) <= BUDGET_CEILING:
                    dub_barrel_mesh = "base\\vehicles\\cb2079\\wheels\\wheel_05_dub_barrel.mesh"
                    for tag, slot, _axk, sc, bits in wheel_corners:
                        add_mesh(f"cb2079_rim_5_std_{tag}", dub_barrel_mesh, slot, [0.0, 0.0, 0.0], 0.0, sc, pos_bits_ov=bits)
            else:
                slotless_brake_patches.append(stem + "_patch.ent")

            # TIER-1w: Donor-cloned cb2079_wheel_{sm,lg} & cb2079_tire_{sm,lg} (eliminates quartzPairScale mismatch!)
            donor_wheels = cdata.get("wheels") or {}
            donor_tires = cdata.get("tires") or {}

            def pick_donor_part(dmap, tag):
                if tag in dmap:
                    return dmap[tag]
                fb_order = {
                    "fl": ("fr", "bl", "br"), "fr": ("fl", "br", "bl"),
                    "bl": ("br", "fl", "fr"), "br": ("bl", "fr", "fl"),
                    "flb": ("fl", "frb", "fr"), "frb": ("fr", "flb", "fl"),
                    "blb": ("bl", "brb", "br"), "brb": ("br", "blb", "bl"),
                }.get(tag, ("fl", "bl"))
                for k in fb_order:
                    if k in dmap:
                        return dmap[k]
                for v in dmap.values():
                    return v
                return None

            ws_add_count = 4 * len(wheel_corners)
            has_tier1w = False
            if (max_app + net_comps() + ws_add_count) <= BUDGET_CEILING:
                has_tier1w = True
                for tag, slot, axk, sc, bits in wheel_corners:
                    dw = pick_donor_part(donor_wheels, tag)
                    dt = pick_donor_part(donor_tires, tag)
                    for sz_tag, ws_mul in (("sm", 0.85), ("lg", 1.12)):
                        if dw is not None:
                            w_sc0 = dw.get("scale") or [1.0, 1.0, 1.0]
                            w_sc = [round(float(w_sc0[0]), 5), round(float(w_sc0[1]) * ws_mul, 5), round(float(w_sc0[2]) * ws_mul, 5)]
                            w_bits = [int(x) for x in (dw.get("bits") or [0, 0, 0])]
                            w_ori = dw.get("ori")
                            w_app = str(dw.get("app") or "default")
                            add_mesh(f"cb2079_wheel_{sz_tag}_{tag}", dw["mesh"], slot, [0.0, 0.0, 0.0], 0.0, w_sc, pos_bits_ov=w_bits, quat_ov=w_ori, mesh_app=w_app)
                        else:
                            w_sc = [round(sc[0], 5), round(sc[1] * ws_mul, 5), round(sc[2] * ws_mul, 5)]
                            add_mesh(f"cb2079_wheel_{sz_tag}_{tag}", "base\\vehicles\\cb2079\\wheels\\wheel_01_te37.mesh", slot, [0.0, 0.0, 0.0], 0.0, w_sc, pos_bits_ov=bits)
                        if dt is not None:
                            t_sc0 = dt.get("scale") or [1.0, 1.0, 1.0]
                            t_sc = [round(float(t_sc0[0]), 5), round(float(t_sc0[1]) * ws_mul, 5), round(float(t_sc0[2]) * ws_mul, 5)]
                            t_bits = [int(x) for x in (dt.get("bits") or [0, 0, 0])]
                            t_ori = dt.get("ori")
                            t_app = str(dt.get("app") or "default")
                            add_mesh(f"cb2079_tire_{sz_tag}_{tag}", dt["mesh"], slot, [0.0, 0.0, 0.0], 0.0, t_sc, pos_bits_ov=t_bits, quat_ov=t_ori, mesh_app=t_app)
                        else:
                            t_sc = [round(sc[0], 5), round(sc[1] * ws_mul, 5), round(sc[2] * ws_mul, 5)]
                            add_mesh(f"cb2079_tire_{sz_tag}_{tag}", "base\\vehicles\\cb2079\\wheels\\tire_01_ultrathin.mesh", slot, [0.0, 0.0, 0.0], 0.0, t_sc, pos_bits_ov=bits)
            else:
                print(f"  [TIER-1w WHEEL-SIZE DROP] {stem}: maxApp={max_app}, patch={net_comps()}, total={max_app + net_comps()} <= {BUDGET_CEILING}")

            # TIER-1tsw-sz (Path B): Per-sidewall budget-gated sm/lg custom tire sidewalls matching donor rim-ratio scale
            if fit_wheels_no_spinners and has_tier1w:
                tsw_sz_cost = 2 * len(wheel_corners)
                for tm_tag, tm_mesh in TSW_MESHES:
                    if (max_app + net_comps() + tsw_sz_cost) <= BUDGET_CEILING:
                        for tag, slot, _axk, sc, bits in wheel_corners:
                            for sz_tag, ws_mul in (("sm", 0.85), ("lg", 1.12)):
                                t_sc = [round(sc[0], 5), round(sc[1] * ws_mul, 5), round(sc[2] * ws_mul, 5)]
                                add_mesh(f"cb2079_tsw_{tm_tag}_{sz_tag}_{tag}", tm_mesh, slot, [0.0, 0.0, 0.0], 0.0, t_sc, pos_bits_ov=bits)

            if is_heavy_multi_axle:
                emit_tier1o_overlays()

        total_budget = max_app + net_comps()
        if total_budget > BUDGET_CEILING or (max_app + len(comps)) > (BUDGET_CEILING + replaced_vanilla_comps):
            raise RuntimeError(f"HARD BUDGET GATE FAIL on {stem}: maxApp({max_app}) + netPatch({net_comps()}) = {total_budget}, raw = {max_app + len(comps)} > {BUDGET_CEILING}!")

        prc["components"] = comps
        prc["compiledData"]["Data"]["Chunks"] = chunks
        prc["compiledData"]["Data"]["CruidDict"] = cruid_dict
        prc["resolvedDependencies"] = [
            {"DepotPath": {"$type": "ResourcePath", "$storage": "string", "$value": d}, "Flags": "Soft"}
            for d in sorted(dep_set)
        ]

        patch_file = stem + "_patch.ent"
        write_json(os.path.join(args.patch_json_dir, patch_file + ".json"), ent_obj, compact=True)
        patch_depot = "base\\vehicles\\cb2079\\allcars\\patches\\" + patch_file
        targets = list(cdata["targets"])
        xl_map[patch_depot] = targets
        built_patches.append({
            "file": patch_file,
            "stem": stem,
            "targets": len(targets),
            "comps": net_comps(),
            "rawComps": len(comps),
            "is6wF": is_6w_f,
            "is6wR": is_6w_r,
            "hasBrakes": has_brakes,
            "isBeater": is_beater,
        })

    # Write ArchiveXL .xl directly
    xl_lines = [
        "# Edgerunners 2079 - Universal All-Cars ArchiveXL 1.29.0 .ent Patch Pack",
        f"# Auto-generated by tools/build_allcars_patch_archive.ps1 ({len(built_patches)} unique 4-6 wheel car/truck chassis)",
        "resource:",
        "  patch:",
    ]
    for p_depot, tgts in xl_map.items():
        xl_lines.append(f"    {p_depot}:")
        for tgt in tgts:
            xl_lines.append(f"      - {tgt}")
    os.makedirs(os.path.dirname(os.path.abspath(args.xl_out)), exist_ok=True)
    with open(args.xl_out, "w", encoding="utf-8", newline="\r\n") as fh:
        fh.write("\n".join(xl_lines) + "\n")

    meta = {
        "builtPatches": built_patches,
        "slotlessBrakePatches": slotless_brake_patches,
        "stemMaxAppAudit": stem_max_app_audit,
        "stem6wAudit": stem_6w_audit,
        "stemBodyWidth": stem_body_width,
        "stemBrakeDeltas": stem_brake_deltas,
        "stemReplacedVehicleSlotsCruid": stem_replaced_vs_cruid,
        "xlTargetsTotal": sum(len(v) for v in xl_map.values()),
    }
    write_json(args.meta_out, meta, compact=False)
    print(f"[PY allcars-emit] Emitted {len(built_patches)} patch .ent.json files ({meta['xlTargetsTotal']} XL targets).")


def compute_spinner_parity_mm(chunks, brake_deltas):
    """Measure true round-trip CR2W SE(3) axial & radial parity between cb2079_rim_5_std_* and cb2079_spinner_*_std_*."""
    if not brake_deltas:
        return 0.0, 0.0, 0
    rim5_by_ct = {}
    spinners_by_ct = {}
    for ch in chunks:
        if not isinstance(ch, dict):
            continue
        cn = str((ch.get("name") or {}).get("$value", ""))
        m_r5 = re.match(r"^cb2079_rim_5_std_(fl|fr|bl|br|flb|frb|blb|brb)$", cn)
        if m_r5:
            ct = m_r5.group(1)
            lp = ch["localTransform"]["Position"]
            vs = ch["visualScale"]
            rim5_by_ct[ct] = (
                [int(lp["x"]["Bits"]) / 131072.0, int(lp["y"]["Bits"]) / 131072.0, int(lp["z"]["Bits"]) / 131072.0],
                [float(vs["X"]), float(vs["Y"]), float(vs["Z"])],
            )
            continue
        m_sp = re.match(r"^cb2079_spinner_(5|6|9|10|11|12)_std_(fl|fr|bl|br|flb|frb|blb|brb)$", cn)
        if m_sp:
            ct = m_sp.group(2)
            lp = ch["localTransform"]["Position"]
            lo = ch["localTransform"]["Orientation"]
            vs = ch["visualScale"]
            pt_data = (ch.get("parentTransform") or {}).get("Data") or {}
            bn = str((pt_data.get("bindName") or {}).get("$value", ""))
            sn = str((pt_data.get("slotName") or {}).get("$value", ""))
            exp_slot = CORNER_TO_BRAKE_SLOT.get(ct, "")
            if bn != "vehicle_slots" or sn != exp_slot:
                raise RuntimeError(
                    f"Spinner slot binding fail on {cn}: got bind={bn} slot={sn}, expected vehicle_slots::{exp_slot}"
                )
            spinners_by_ct.setdefault(ct, []).append((
                cn,
                [int(lp["x"]["Bits"]) / 131072.0, int(lp["y"]["Bits"]) / 131072.0, int(lp["z"]["Bits"]) / 131072.0],
                [float(vs["X"]), float(vs["Y"]), float(vs["Z"])],
                [float(lo["i"]), float(lo["j"]), float(lo["k"]), float(lo["r"])],
            ))
    max_ax_mm = 0.0
    max_rad_mm = 0.0
    checked = 0
    for ct, sp_list in spinners_by_ct.items():
        if ct not in rim5_by_ct or ct not in brake_deltas:
            continue
        bd = brake_deltas[ct]
        p_rim, sc_rim = rim5_by_ct[ct]
        exp_ori = None
        if "pureOri" in bd and "purePos" in bd:
            qbw = [float(x) for x in bd["pureOri"]]
            tbw = [float(x) for x in bd["purePos"]]
            rp = rotate_vec_by_quat(qbw, p_rim)
            exp_pos = [rp[0] + tbw[0], rp[1] + tbw[1], rp[2] + tbw[2]]
            exp_ori = qbw
        else:
            exp_pos = [float(x) for x in bd["pos"]]
            if "ori" in bd:
                exp_ori = [float(x) for x in bd["ori"]]
        for cn, p_sp, sc_sp, q_sp in sp_list:
            if exp_ori is not None:
                q_dot = abs(sum(a * b for a, b in zip(q_sp, exp_ori)))
                if q_dot < 0.999:
                    raise RuntimeError(
                        f"Spinner orientation parity fail on {cn}: got {q_sp}, expected {exp_ori} (|dot|={q_dot:.4f})"
                    )
            dx = abs(p_sp[0] - exp_pos[0]) * 1000.0
            dyz = math.hypot(p_sp[1] - exp_pos[1], p_sp[2] - exp_pos[2]) * 1000.0
            ax_sc_mm = abs(sc_sp[0] - sc_rim[0]) * 255.0
            rad_sc_mm = max(abs(sc_sp[1] - sc_rim[1]), abs(sc_sp[2] - sc_rim[2])) * 241.0
            ax_err = dx + ax_sc_mm
            rad_err = max(dyz, rad_sc_mm)
            if ax_err > max_ax_mm:
                max_ax_mm = ax_err
            if rad_err > max_rad_mm:
                max_rad_mm = rad_err
            checked += 1
    return round(max_ax_mm, 4), round(max_rad_mm, 4), checked


def cmd_allcars_verify(args):
    meta = load_json(args.meta_in)
    built_patches = meta["builtPatches"]
    slotless_set = set(meta["slotlessBrakePatches"])
    stem_max_app = meta["stemMaxAppAudit"]
    stem_6w = meta["stem6wAudit"]
    stem_body_w = meta["stemBodyWidth"]
    stem_brake_deltas = meta.get("stemBrakeDeltas") or {}
    stem_replaced_vs_cruid = meta.get("stemReplacedVehicleSlotsCruid") or {}

    rt_files = sorted(glob.glob(os.path.join(args.rt_json_dir, "*.ent.json")))
    if len(rt_files) != len(built_patches):
        raise RuntimeError(f"Round-trip count mismatch: expected {len(built_patches)}, got {len(rt_files)}")

    global_cruids = set()
    rt_cnames = set()
    allcars_audit = {}
    judy_spinner6_corners = set()
    judy_replaced_vs_count = 0

    for jf in rt_files:
        fname = os.path.basename(jf)
        obj = load_json(jf)
        rrc = obj["Data"]["RootChunk"]
        comps = rrc.get("components") or []
        chunks = rrc["compiledData"]["Data"].get("Chunks") or []
        cruid_dict = rrc["compiledData"]["Data"].get("CruidDict") or {}
        if len(comps) == 0 or len(chunks) != len(comps) + 1 or len(cruid_dict) != len(comps) + 1:
            raise RuntimeError(f"RT structure fail in {fname}: comps={len(comps)} chunks={len(chunks)} cruidDict={len(cruid_dict)}")

        ent_base = fname[:-5] if fname.endswith(".json") else fname
        ent_stem = ent_base[:-10] if ent_base.endswith("_patch.ent") else ent_base
        is_slotless = ent_base in slotless_set
        spoiler_pos_y = {}
        clk_scales = {}
        rail_scales = {}
        ghost_6w = 0
        spinner_style_ids = set()
        has_t1b = False
        has_t1w = False
        tsw_sized = set()
        replaced_vanilla_comps = 0
        is_6w_f = bool((stem_6w.get(ent_stem) or {}).get("F", False))
        is_6w_r = bool((stem_6w.get(ent_stem) or {}).get("R", False))

        for i in range(len(comps)):
            ch = chunks[i + 1]
            cn = str((ch.get("name") or {}).get("$value", ""))
            ct = str(ch.get("$type", ""))
            cid = str(ch.get("id", ""))
            if ct == "entSlotComponent":
                exp_vs_cid = stem_replaced_vs_cruid.get(ent_stem)
                if cn != "vehicle_slots" or not exp_vs_cid or cid != exp_vs_cid:
                    raise RuntimeError(
                        f"Unexpected entSlotComponent in {fname}::{cn} cid={cid} (expected vehicle_slots cid={exp_vs_cid})"
                    )
                pt_data = (ch.get("parentTransform") or {}).get("Data") or {}
                if str((pt_data.get("bindName") or {}).get("$value", "")) != "deformation_rig":
                    raise RuntimeError(f"vehicle_slots bindName fail in {fname}: {pt_data.get('bindName')}")
                slot_map = {
                    str((s.get("slotName") or {}).get("$value", "")): str((s.get("boneName") or {}).get("$value", ""))
                    for s in (ch.get("slots") or [])
                }
                if len(slot_map) < 54:
                    raise RuntimeError(f"vehicle_slots truncated in {fname}: only {len(slot_map)} slots")
                for req_slot, req_bone in STANDARD_BRAKE_SLOT_DEFS:
                    if slot_map.get(req_slot) != req_bone:
                        raise RuntimeError(
                            f"vehicle_slots missing brake slot {req_slot}->{req_bone} in {fname} (got {slot_map.get(req_slot)})"
                        )
                replaced_vanilla_comps += 1
                if ent_stem == "judy_van":
                    judy_replaced_vs_count += 1
                continue
            if cn.startswith("cb2079_"):
                rt_cnames.add(cn)
            if cid in global_cruids:
                raise RuntimeError(f"Duplicate CRUID {cid} in {fname}::{cn}")
            global_cruids.add(cid)
            if int(ch.get("isEnabled", -1)) != 0:
                raise RuntimeError(f"isEnabled!=0 in {fname}::{cn}")

            if ct == "vehicleLightComponent":
                if str(ch.get("lightType", "")) != "Default" or float(ch.get("intensity", -1.0)) != 0.0 or int(ch.get("turnOnByDefault", -1)) != 0:
                    raise RuntimeError(f"Light guard fail in {fname}::{cn}")
            elif ct == "entMeshComponent":
                if str(ch.get("LODMode", "")) != "AlwaysVisible" or int(ch.get("forceLODLevel", -1)) != 0 or int(ch.get("autoHideDistance", 0)) < 80:
                    raise RuntimeError(f"LOD guard fail in {fname}::{cn}")
                if re.match(r"^cb2079_spoiler_[1-9]$", cn):
                    spoiler_pos_y[cn] = int(ch["localTransform"]["Position"]["y"]["Bits"])
                if cn in ("cb2079_spoiler_7", "cb2079_stack_wing_4", "cb2079_weld_rear_clk"):
                    clk_scales[cn] = float(ch["visualScale"]["X"])
                if cn in ("cb2079_splitter_5", "cb2079_spoiler_8", "cb2079_spoiler_9", "cb2079_stack_wing_5"):
                    rail_scales[cn] = float(ch["visualScale"]["X"])
                if re.match(r"^cb2079_spinner_(5|6|9|10|11|12)_std_(flb|frb)$", cn) and not is_6w_f:
                    ghost_6w += 1
                if re.match(r"^cb2079_spinner_(5|6|9|10|11|12)_std_(blb|brb)$", cn) and not is_6w_r:
                    ghost_6w += 1
                m_sp = re.match(r"^cb2079_spinner_(5|6|9|10|11|12)_std_fl$", cn)
                if m_sp:
                    spinner_style_ids.add(int(m_sp.group(1)))
                if ent_stem == "judy_van":
                    m_j6 = re.match(r"^cb2079_spinner_6_std_(fl|fr|bl|br)$", cn)
                    if m_j6:
                        judy_spinner6_corners.add(m_j6.group(1))
                if cn == "cb2079_rim_1_std_fl":
                    has_t1b = True
                if cn == "cb2079_wheel_lg_fl":
                    has_t1w = True
                m_tsz = re.match(r"^cb2079_tsw_(thin|thick|knob)_lg_fl$", cn)
                if m_tsz:
                    tsw_sized.add(m_tsz.group(1))
                if is_slotless:
                    pt = ch.get("parentTransform")
                    if isinstance(pt, dict) and isinstance(pt.get("Data"), dict):
                        sn = str((pt["Data"].get("slotName") or {}).get("$value", ""))
                        if sn.startswith("brake_"):
                            raise RuntimeError(f"Brake slot guard fail: {sn} bound on slotless chassis {fname}")

        if ghost_6w > 0:
            raise RuntimeError(f"Ghost 6w _b spinner guard fail on {fname}: {ghost_6w}")

        max_app = int(stem_max_app.get(ent_stem, 0))
        net_patch_comps = len(comps) - replaced_vanilla_comps
        total_comps = max_app + net_patch_comps
        if total_comps > BUDGET_CEILING or (max_app + len(comps)) > (BUDGET_CEILING + replaced_vanilla_comps):
            raise RuntimeError(f"RT budget guard fail on {fname}: net={total_comps}, raw={max_app + len(comps)} > {BUDGET_CEILING}")
        ent_cnames = {str((chunks[i + 1].get("name") or {}).get("$value", "")) for i in range(len(comps))}
        if "cb2079_xmas_stack_a" not in ent_cnames or "cb2079_xmas_stack_b" not in ent_cnames:
            raise RuntimeError(f"Missing 2nd-spoiler xmas overlay pair cb2079_xmas_stack_{{a,b}} in {fname}")
        if ent_stem in HERO_WRAP_MAP_BASE:
            if "cb2079_xmas_hero_wrap_a" not in ent_cnames or "cb2079_xmas_hero_wrap_b" not in ent_cnames:
                raise RuntimeError(f"Missing split hero body wrap pair cb2079_xmas_hero_wrap_{{a,b}} in {fname}")
        sp_ax_mm, sp_rad_mm, sp_checked = compute_spinner_parity_mm(chunks[1:], stem_brake_deltas.get(ent_stem))
        if sp_checked > 0 and (sp_ax_mm > 0.5 or sp_rad_mm > 0.5):
            raise RuntimeError(
                f"AllCars spinner SE(3) parity fail on {fname}: axial={sp_ax_mm:.3f}mm radial={sp_rad_mm:.3f}mm (limit <= 0.5mm)"
            )
        allcars_audit[ent_stem] = {
            "maxAppComps": max_app,
            "patchComps": net_patch_comps,
            "totalComps": total_comps,
            "ghost6wSpinners": ghost_6w,
            "spinnerStyles": len(spinner_style_ids),
            "hasTier1b": has_t1b,
            "hasTier1w": has_t1w,
            "tswSizedTags": sorted(tsw_sized),
            "maxSpinnerAxialMismatchMm": sp_ax_mm,
            "maxSpinnerRadialMismatchMm": sp_rad_mm,
            "spinnerParityPairsChecked": sp_checked,
        }

        if ent_stem in stem_body_w:
            bw_act = float(stem_body_w[ent_stem])
            for ck in ("cb2079_spoiler_7", "cb2079_stack_wing_4", "cb2079_weld_rear_clk"):
                if ck not in clk_scales:
                    raise RuntimeError(f"Missing {ck} in {fname}")
                span_m = clk_scales[ck] * 1.936
                if span_m < bw_act + 0.60:
                    raise RuntimeError(f"CLK GTR width guard fail in {fname}::{ck}: {span_m:.3f} < {bw_act + 0.60:.3f}")
            for rk in ("cb2079_splitter_5", "cb2079_spoiler_8", "cb2079_spoiler_9", "cb2079_stack_wing_5"):
                if rk not in rail_scales:
                    raise RuntimeError(f"Missing {rk} in {fname}")
                r_span_m = rail_scales[rk] * 1.934
                if r_span_m < bw_act + 0.34:
                    raise RuntimeError(f"Guardrail width guard fail in {fname}::{rk}: {r_span_m:.3f} < {bw_act + 0.34:.3f}")

        for sk in ("cb2079_spoiler_1", "cb2079_spoiler_6", "cb2079_spoiler_7"):
            if sk not in spoiler_pos_y:
                raise RuntimeError(f"Missing {sk} in {fname}")
        if spoiler_pos_y["cb2079_spoiler_1"] != spoiler_pos_y["cb2079_spoiler_6"]:
            raise RuntimeError(f"Spoiler #1/#6 LipSpoilerPos.Y mismatch in {fname}")
        if spoiler_pos_y["cb2079_spoiler_6"] > spoiler_pos_y["cb2079_spoiler_7"]:
            raise RuntimeError(f"Spoiler anchor guard fail in {fname}: Lip > Wing")

    # Verify Panam & Judy present + Type-66 Javelina 6/6 spinner styles <= 233 + Judy Van spinner_6 parity gate
    files_set = {p["file"] for p in built_patches}
    if "panam_vehicle_patch.ent" not in files_set or "judy_van_patch.ent" not in files_set:
        raise RuntimeError("Hero quest vehicle patch missing (panam_vehicle or judy_van)")
    jav_aud = allcars_audit.get("v_sport2_quadra_type66_nomad__basic_01")
    if not jav_aud or jav_aud.get("spinnerStyles", 0) != 6 or jav_aud.get("totalComps", 999) > BUDGET_CEILING:
        raise RuntimeError(f"Type-66 Javelina spinner gate fail: {jav_aud}")
    judy_aud = allcars_audit.get("judy_van")
    if (
        not judy_aud
        or judy_aud.get("spinnerStyles", 0) < 1
        or judy_aud.get("totalComps", 999) > BUDGET_CEILING
        or judy_aud.get("spinnerParityPairsChecked", 0) < 4
        or judy_aud.get("maxSpinnerAxialMismatchMm", 999.0) > 0.5
        or judy_aud.get("maxSpinnerRadialMismatchMm", 999.0) > 0.5
        or judy_spinner6_corners != {"fl", "fr", "bl", "br"}
        or judy_replaced_vs_count != 1
    ):
        raise RuntimeError(
            f"Judy Van spinner_6 / brake-slot gate fail: aud={judy_aud}, "
            f"spinner6_corners={sorted(judy_spinner6_corners)}, replaced_vs={judy_replaced_vs_count}"
        )

    with open(args.cnames_out, "w", encoding="utf-8", newline="\r\n") as fh:
        fh.write("\n".join(sorted(rt_cnames)) + "\n")

    # Preserve existing beaters block in packed_components_audit.json if present & verify combined beater budget <= 233
    existing_audit = {}
    if os.path.isfile(args.audit_out):
        try:
            existing_audit = load_json(args.audit_out)
        except Exception:
            existing_audit = {}
    beaters_prev = existing_audit.get("beaters") or {}
    beater_key_to_stem = {
        "maimai": "v_standard2_makigai_maimai_01_basic_01",
        "galena": "v_standard2_thorton_galena_01__basic_01",
        "hella": "v_standard2_archer_hella__basic_01",
        "hozuki": "v_standard2_mizutani_hozuki__basic_01",
    }
    for bkey, bstem in beater_key_to_stem.items():
        if bkey in beaters_prev and bstem in allcars_audit:
            comb = int(beaters_prev[bkey]["maxComps"]) + int(allcars_audit[bstem]["patchComps"])
            if comb > BUDGET_CEILING:
                raise RuntimeError(f"Combined beater budget fail on {bkey}: app({beaters_prev[bkey]['maxComps']}) + patch({allcars_audit[bstem]['patchComps']}) = {comb} > {BUDGET_CEILING}")
    existing_audit["allCars"] = allcars_audit
    write_json(args.audit_out, existing_audit, compact=False)

    n6wf = sum(1 for p in built_patches if p["is6wF"])
    n6wr = sum(1 for p in built_patches if p["is6wR"])
    print(f"[PASS] Edgerunners2079_AllCars.archive round-trip verified (incl. Panam's Warhorse + Judy's Van, <= {BUDGET_CEILING} gate, CLK GTR >= +30cm/side):")
    print(f"  Patched unique chassis: {len(built_patches)} (6w_front={n6wf}, 6w_rear={n6wr}, slotless_brakes={len(slotless_set)})")
    print(f"  Total unique CRUIDs:    {len(global_cruids)} (zero duplicates)")
    print(f"  XL targets mapped:      {meta['xlTargetsTotal']}")


# ===========================================================================
# Workstream 1A-2: CarMods 152-File Fast Emit & Round-Trip Verify
# ===========================================================================

def make_metal_base_mat(
    r, g, b, metallic=0.0, roughness=0.45,
    emissive_color=None, emissive_ev=0.0,
    base_tex="engine\\textures\\small_white.xbm",
    metal_tex="engine\\textures\\small_white.xbm",
    rough_tex="engine\\textures\\small_white.xbm",
    normal_tex="engine\\textures\\small_flat_normal.xbm",
):
    vals = [
        {"$type": "rRef:ITexture", "BaseColor": {"DepotPath": {"$type": "ResourcePath", "$storage": "string", "$value": base_tex}, "Flags": "Default"}},
        {"$type": "Vector4", "BaseColorScale": {"$type": "Vector4", "W": 1.0, "X": float(r), "Y": float(g), "Z": float(b)}},
        {"$type": "rRef:ITexture", "Metalness": {"DepotPath": {"$type": "ResourcePath", "$storage": "string", "$value": metal_tex}, "Flags": "Default"}},
        {"$type": "Float", "MetalnessScale": float(metallic)},
        {"$type": "rRef:ITexture", "Roughness": {"DepotPath": {"$type": "ResourcePath", "$storage": "string", "$value": rough_tex}, "Flags": "Default"}},
        {"$type": "Float", "RoughnessScale": float(roughness)},
        {"$type": "rRef:ITexture", "Normal": {"DepotPath": {"$type": "ResourcePath", "$storage": "string", "$value": normal_tex}, "Flags": "Default"}},
    ]
    if emissive_color is not None and len(emissive_color) == 3 and float(emissive_ev) > 0.0:
        vals.append({"$type": "rRef:ITexture", "Emissive": {"DepotPath": {"$type": "ResourcePath", "$storage": "string", "$value": "engine\\textures\\small_white.xbm"}, "Flags": "Default"}})
        vals.append({"$type": "Color", "EmissiveColor": {"$type": "Color", "Alpha": 255, "Red": int(emissive_color[0]), "Green": int(emissive_color[1]), "Blue": int(emissive_color[2])}})
        vals.append({"$type": "Float", "EmissiveEV": float(emissive_ev)})
    return {
        "$type": "CMaterialInstance",
        "audioTag": {"$type": "CName", "$storage": "string", "$value": "None"},
        "baseMaterial": {"DepotPath": {"$type": "ResourcePath", "$storage": "string", "$value": "engine\\materials\\metal_base.remt"}, "Flags": "Default"},
        "cookingPlatform": "PLATFORM_None",
        "enableMask": 0,
        "metadata": None,
        "resourceVersion": 4,
        "values": vals,
    }


def get_crystalcoat_mat(mesh_json_path, slot_name, ensure_coat_layer_min=True):
    obj = load_json(mesh_json_path)
    rc = obj["Data"]["RootChunk"]
    me = None
    for e in rc.get("materialEntries") or []:
        if str((e.get("name") or {}).get("$value", "")) == slot_name and int(e.get("isLocalInstance", 0)) == 1:
            me = e
            break
    if me is None:
        raise RuntimeError(f"Could not locate local materialEntry '{slot_name}' in '{mesh_json_path}'")
    mat = copy.deepcopy(rc["localMaterialBuffer"]["materials"][int(me["index"])])
    if ensure_coat_layer_min:
        has_min = has_max = False
        for v in mat.get("values") or []:
            if "CoatLayerMin" in v:
                v["CoatLayerMin"] = -1
                has_min = True
            if "CoatLayerMax" in v:
                v["CoatLayerMax"] = 21
                has_max = True
        if not has_min:
            mat["values"].append({"$type": "Int32", "CoatLayerMin": -1})
        if not has_max:
            mat["values"].append({"$type": "Int32", "CoatLayerMax": 21})
    return mat


def make_invisible_mat():
    return {
        "$type": "CMaterialInstance",
        "audioTag": {"$type": "CName", "$storage": "string", "$value": "None"},
        "baseMaterial": {"DepotPath": {"$type": "ResourcePath", "$storage": "string", "$value": "base\\fx\\_shaders\\invisible.mt"}, "Flags": "Default"},
        "cookingPlatform": "PLATFORM_None",
        "enableMask": 1,
        "metadata": None,
        "resourceVersion": 4,
        "values": [],
    }


def patch_static_mesh_json(src_path, dst_path, app_name, slot_names, materials):
    if len(slot_names) != len(materials):
        raise RuntimeError(f"SlotNames ({len(slot_names)}) != Materials ({len(materials)}) for {dst_path}")
    mesh_obj = load_json(src_path)
    rc = mesh_obj["Data"]["RootChunk"]
    chunk_infos = rc["renderResourceBlob"]["Data"]["header"]["renderChunkInfos"]
    size_apps = (app_name, "sm", "lg")
    is_multisize = (len(chunk_infos) == len(slot_names) * len(size_apps))
    if not is_multisize and len(chunk_infos) != len(slot_names):
        raise RuntimeError(f"Chunk count mismatch in '{src_path}': {len(chunk_infos)} vs expected {len(slot_names)} (or {len(slot_names) * len(size_apps)})")

    # CRITICAL PATCH 2.51 CRASH GUARD (prevents Cyberpunk2077.exe+0xDA3207 OOB crash!)
    rc["preloadLocalMaterialInstances"] = []
    rc["preloadExternalMaterials"] = []
    rc["externalMaterials"] = []

    entries = []
    mat_list = [copy.deepcopy(m) for m in materials]
    for i, sname in enumerate(slot_names):
        entries.append({
            "$type": "CMeshMaterialEntry",
            "index": i,
            "isLocalInstance": 1,
            "name": {"$type": "CName", "$storage": "string", "$value": sname},
        })

    if is_multisize:
        invis_name = "cb2079_invisible"
        entries.append({
            "$type": "CMeshMaterialEntry",
            "index": len(mat_list),
            "isLocalInstance": 1,
            "name": {"$type": "CName", "$storage": "string", "$value": invis_name},
        })
        mat_list.append(make_invisible_mat())
        rc["localMaterialBuffer"]["materials"] = mat_list
        rc["materialEntries"] = entries

        base_app = copy.deepcopy(rc["appearances"][0])
        next_hid = find_max_handle_id(mesh_obj, 100) + 10
        new_apps = []
        k_slots = len(slot_names)
        for a_idx, an in enumerate(size_apps):
            ap = copy.deepcopy(base_app)
            if a_idx > 0 and "HandleId" in ap:
                next_hid += 1
                ap["HandleId"] = str(next_hid)
            ap["Data"]["name"]["$value"] = an
            c_mats = []
            for b_idx in range(len(size_apps)):
                if b_idx == a_idx:
                    for sname in slot_names:
                        c_mats.append({"$type": "CName", "$storage": "string", "$value": sname})
                else:
                    for _ in range(k_slots):
                        c_mats.append({"$type": "CName", "$storage": "string", "$value": invis_name})
            ap["Data"]["chunkMaterials"] = c_mats
            new_apps.append(ap)
        rc["appearances"] = new_apps
    else:
        chunk_mats = [{"$type": "CName", "$storage": "string", "$value": sname} for sname in slot_names]
        rc["localMaterialBuffer"]["materials"] = mat_list
        rc["materialEntries"] = entries

        app0 = copy.deepcopy(rc["appearances"][0])
        app0["Data"]["name"]["$value"] = app_name
        app0["Data"]["chunkMaterials"] = chunk_mats
        rc["appearances"] = [app0]

    write_json(dst_path, mesh_obj, compact=True)


def rebuild_app_indices_and_write(app_obj, app_def, kept_comps, kept_chunks, vc_idx, disable_set, target_app_name, out_path):
    if isinstance(app_def.get("proxyMesh"), dict):
        app_def["proxyMesh"]["DepotPath"]["$storage"] = "uint64"
        app_def["proxyMesh"]["DepotPath"]["$value"] = "0"
    if isinstance(app_def.get("parametersBuffer"), dict):
        app_def["parametersBuffer"]["parameterBuffers"] = []

    cruid_dict = {}
    seen_cruids = set()
    dep_paths = set()
    resolved_deps = []
    vc_deps = []

    for i, c in enumerate(kept_comps):
        cid = str(c.get("id", ""))
        cname = str((c.get("name") or {}).get("$value", ""))
        if cid in seen_cruids and cname.startswith("cb2079_"):
            raise RuntimeError(f"[{target_app_name}] Duplicate custom CRUID '{cid}' on '{cname}' at index {i}")
        seen_cruids.add(cid)
        cruid_dict[str(i)] = cid

        if cname in disable_set:
            continue

        mesh_ref = c.get("mesh")
        if isinstance(mesh_ref, dict) and isinstance(mesh_ref.get("DepotPath"), dict):
            dp = str(mesh_ref["DepotPath"].get("$value", ""))
            if dp and dp != "0":
                if dp not in dep_paths:
                    dep_paths.add(dp)
                    resolved_deps.append({
                        "DepotPath": {"$type": "ResourcePath", "$storage": "string", "$value": dp},
                        "Flags": "Soft",
                    })
                m_app = str((c.get("meshAppearance") or {}).get("$value", "default"))
                vc_deps.append({
                    "$type": "entVisualControllerDependency",
                    "appearanceName": {"$type": "CName", "$storage": "string", "$value": m_app},
                    "componentName": {"$type": "CName", "$storage": "string", "$value": cname},
                    "mesh": {"DepotPath": {"$type": "ResourcePath", "$storage": "string", "$value": dp}, "Flags": "Default"},
                })

    if vc_idx >= 0:
        kept_comps[vc_idx]["appearanceDependency"] = vc_deps
        kept_chunks[vc_idx]["appearanceDependency"] = copy.deepcopy(vc_deps)

    app_def["components"] = kept_comps
    app_def["compiledData"]["Data"]["Chunks"] = kept_chunks
    app_def["compiledData"]["Data"]["CruidDict"] = cruid_dict
    app_def["resolvedDependencies"] = resolved_deps
    write_json(out_path, app_obj, compact=True)


def build_beater_app_json(
    full_app_obj,
    source_player_app,
    target_app_name,
    out_path,
    wheel_mesh_depot,
    tire_mesh_depot,
    tire_shadow_depot,
    wheel_comps,
    tire_comps,
    tire_shadow_comps,
    wheel_scale,
    wheel_pos_bits,
    disable_comps,
    clean_rear_bumper,
    ecu_placement,
    ecu_cruid,
    custom_parts,
    light_layout,
    static_tpl_comp,
    static_tpl_chunk,
    keep_stock_wheels,
    spinner_pos_bits,
    brake_deltas,
    strip_comps,
    strip_non_body_shadows,
    solved_corners=None,
):
    src_player = None
    for ap in full_app_obj["Data"]["RootChunk"]["appearances"]:
        if ap["Data"]["name"]["$value"] == source_player_app:
            src_player = copy.deepcopy(ap)
            break
    if src_player is None:
        raise RuntimeError(f"Could not locate '{source_player_app}' appearance for '{target_app_name}'")

    app_obj = {
        k: (copy.deepcopy(v) if k != "Data" else {
            dk: (copy.deepcopy(dv) if dk != "RootChunk" else {
                rk: ([src_player] if rk == "appearances" else copy.deepcopy(rv))
                for rk, rv in dv.items()
            })
            for dk, dv in v.items()
        })
        for k, v in full_app_obj.items()
    }
    app_def = app_obj["Data"]["RootChunk"]["appearances"][0]["Data"]
    app_def["name"]["$value"] = target_app_name

    orig_comps = app_def["components"]
    orig_chunks = app_def["compiledData"]["Data"]["Chunks"]
    if len(orig_comps) != len(orig_chunks):
        raise RuntimeError(f"[{target_app_name}] Component/Chunk mismatch ({len(orig_comps)} vs {len(orig_chunks)})")

    next_hid = find_max_handle_id(app_def, 2000) + 100
    kept_comps = []
    kept_chunks = []
    part_tpl_comp = static_tpl_comp
    part_tpl_chunk = static_tpl_chunk
    light_tpl_comp = light_tpl_chunk = None
    vc_idx = -1
    corner_tags = ("fl", "fr", "bl", "br")
    captured_wheels = {}
    captured_tires = {}
    wheel_set = set(wheel_comps)
    tire_set = set(tire_comps)
    tshad_set = set(tire_shadow_comps)
    disable_set = set(disable_comps)
    strip_set = set(strip_comps)

    promoted_bases = set()
    for c in orig_comps:
        scn = str((c.get("name") or {}).get("$value", ""))
        is_sh = (strip_non_body_shadows and scn.endswith("_shadow") and scn != "body_shadow") or (scn in strip_set and scn.endswith("_shadow"))
        if is_sh:
            promoted_bases.add(scn[:-7].lower())

    # Track stripped chunks so any kept child bound to a stripped shadow/clutter component
    # (e.g. Hella door_br_player_stripe_01 -> door_br_shadow -> door_br_a) re-parents cleanly with zero dangling bindName.
    stripped_parent_map = {}
    for c, ch in zip(orig_comps, orig_chunks):
        ctype = str(c.get("$type", ""))
        cname = str((c.get("name") or {}).get("$value", ""))
        will_strip = (
            ctype == "entAppearanceProxyMeshComponent"
            or cname == "AppearanceProxyMesh"
            or (strip_non_body_shadows and cname.endswith("_shadow") and cname != "body_shadow")
            or cname in strip_set
            or cname in disable_set
        )
        if will_strip and cname:
            pt = ch.get("parentTransform")
            if isinstance(pt, dict) and isinstance(pt.get("Data"), dict):
                p_bn = str((pt["Data"].get("bindName") or {}).get("$value", ""))
                p_sn = str((pt["Data"].get("slotName") or {}).get("$value", ""))
                stripped_parent_map[cname] = (p_bn, p_sn)

    for c, ch in zip(orig_comps, orig_chunks):
        ctype = str(c.get("$type", ""))
        cname = str((c.get("name") or {}).get("$value", ""))
        if ctype == "entAppearanceProxyMeshComponent" or cname == "AppearanceProxyMesh":
            continue
        if strip_non_body_shadows and cname.endswith("_shadow") and cname != "body_shadow":
            continue
        if cname in strip_set:
            continue
        if cname in disable_set:
            continue
        # Re-parent kept component if its parentTransform.Data.bindName was stripped
        pt = ch.get("parentTransform")
        if isinstance(pt, dict) and isinstance(pt.get("Data"), dict):
            cur_bn = str((pt["Data"].get("bindName") or {}).get("$value", ""))
            hops = 0
            while cur_bn in stripped_parent_map and hops < 8:
                next_bn, next_sn = stripped_parent_map[cur_bn]
                if not next_bn:
                    break
                pt["Data"]["bindName"]["$value"] = next_bn
                if next_sn and next_sn != "None":
                    pt["Data"]["slotName"]["$value"] = next_sn
                cur_bn = next_bn
                hops += 1
        if cname.lower() in promoted_bases:
            for o in (c, ch):
                o["castShadows"] = "Always"
                o["castLocalShadows"] = "Always"

        if part_tpl_comp is None and ctype in ("entMeshComponent", "entPhysicalMeshComponent") and cname in wheel_set:
            part_tpl_comp = copy.deepcopy(c)
            part_tpl_chunk = copy.deepcopy(ch)
        if light_tpl_comp is None and ctype == "vehicleLightComponent":
            light_tpl_comp = copy.deepcopy(c)
            light_tpl_chunk = copy.deepcopy(ch)

        if "LightComponent" in ctype and re.search(r"license_plate|plate_light|licence_plate", cname, re.I):
            for o in (c, ch):
                o["isEnabled"] = 0
                if "intensity" in o:
                    o["intensity"] = 0.0
                if "turnOnByDefault" in o:
                    o["turnOnByDefault"] = 0

        if cname in disable_set:
            for o in (c, ch):
                o["isEnabled"] = 0
                if "chunkMask" in o:
                    o["chunkMask"] = "0"

        if clean_rear_bumper and cname == clean_rear_bumper["Comp"]:
            for o in (c, ch):
                o["mesh"]["DepotPath"]["$value"] = clean_rear_bumper["Mesh"]
                o["mesh"]["DepotPath"]["$storage"] = "string"
                o["meshAppearance"]["$value"] = clean_rear_bumper["App"]

        if not keep_stock_wheels and cname in wheel_set:
            for o in (c, ch):
                o["mesh"]["DepotPath"]["$value"] = wheel_mesh_depot
                o["mesh"]["DepotPath"]["$storage"] = "string"
                o["meshAppearance"]["$value"] = "default"
                o["visualScale"]["X"], o["visualScale"]["Y"], o["visualScale"]["Z"] = wheel_scale
                o["localTransform"]["Position"]["x"]["Bits"] = int(wheel_pos_bits)
                o["autoHideDistance"] = 120
                o["LODMode"] = "AlwaysVisible"
                o["forceLODLevel"] = 0

        if not keep_stock_wheels and cname in tire_set:
            for o in (c, ch):
                if tire_mesh_depot:
                    o["mesh"]["DepotPath"]["$value"] = tire_mesh_depot
                    o["mesh"]["DepotPath"]["$storage"] = "string"
                    o["meshAppearance"]["$value"] = "default"
                o["visualScale"]["X"], o["visualScale"]["Y"], o["visualScale"]["Z"] = wheel_scale
                o["localTransform"]["Position"]["x"]["Bits"] = int(wheel_pos_bits)

        if not keep_stock_wheels and cname in tshad_set:
            for o in (c, ch):
                if tire_shadow_depot:
                    o["mesh"]["DepotPath"]["$value"] = tire_shadow_depot
                    o["mesh"]["DepotPath"]["$storage"] = "string"
                    o["meshAppearance"]["$value"] = "default"
                o["visualScale"]["X"], o["visualScale"]["Y"], o["visualScale"]["Z"] = wheel_scale
                o["localTransform"]["Position"]["x"]["Bits"] = int(wheel_pos_bits)

        idx_new = len(kept_comps)
        kept_comps.append(c)
        kept_chunks.append(ch)
        if ctype == "entVisualControllerComponent":
            vc_idx = idx_new

        for ci in range(4):
            if ci < len(wheel_comps) and cname == wheel_comps[ci]:
                captured_wheels[corner_tags[ci]] = (c, ch)
            if ci < len(tire_comps) and cname == tire_comps[ci]:
                captured_tires[corner_tags[ci]] = (c, ch)

    if part_tpl_comp is None:
        raise RuntimeError(f"[{target_app_name}] Missing wheel entMeshComponent template")

    # ECU laptop
    ecu_c, ecu_ch, next_hid = make_ent_mesh_pair(
        part_tpl_comp, part_tpl_chunk, "cb2079_ecu_laptop",
        "base\\vehicles\\cb2079\\props\\cb2079_ecu_laptop.mesh", "default", "Base",
        ecu_cruid, next_hid, is_enabled=0, pos_meters=ecu_placement["Pos"], yaw_deg=ecu_placement["Yaw"],
    )
    kept_comps.append(ecu_c)
    kept_chunks.append(ecu_ch)

    for p in custom_parts or []:
        pc, pch, next_hid = make_ent_mesh_pair(
            part_tpl_comp, part_tpl_chunk, p["Name"], p["Mesh"], p["App"], p["Slot"],
            p["Cruid"], next_hid, is_enabled=p["Enabled"], yaw_deg=p.get("Yaw", 0.0),
            scale_xyz=p.get("Scale", [1.0, 1.0, 1.0]), pos_bits_override=p.get("PosBits"),
        )
        kept_comps.append(pc)
        kept_chunks.append(pch)

    base_cruid = int(ecu_cruid)

    # 12 decals (4 styles x 3 sizes)
    decal_meshes = [
        (1, "base\\vehicles\\cb2079\\decals\\cb2079_decal_01_stripes.mesh"),
        (2, "base\\vehicles\\cb2079\\decals\\cb2079_decal_02_number79.mesh"),
        (3, "base\\vehicles\\cb2079\\decals\\cb2079_decal_03_cyber_emblem.mesh"),
        (4, "base\\vehicles\\cb2079\\decals\\cb2079_decal_04_drift_slash.mesh"),
    ]
    d_idx = 0
    for d_id, d_mesh in decal_meshes:
        for d_tag, d_s in (("sm", 0.75), ("md", 1.00), ("lg", 1.18)):
            d_idx += 1
            dc, dch, next_hid = make_ent_mesh_pair(
                part_tpl_comp, part_tpl_chunk, f"cb2079_decal_{d_id}_{d_tag}", d_mesh, "default", "Base",
                str(base_cruid + 200 + d_idx), next_hid, is_enabled=0, scale_xyz=(d_s, d_s, 1.0),
            )
            kept_comps.append(dc)
            kept_chunks.append(dch)

    # Small & Large wheel/tire sets (pure radial YZ scaling around X -> 0.000 mm axial bead/lip drift!)
    corner_slot_map = {"fl": "wheel_front_left", "fr": "wheel_front_right", "bl": "wheel_back_left", "br": "wheel_back_right"}
    ws_idx = 0
    for s_tag, mx, myz in (("sm", 1.00, 0.85), ("lg", 1.00, 1.12)):
        for ct in corner_tags:
            for pfx, cmap in (("wheel", captured_wheels), ("tire", captured_tires)):
                if ct in cmap:
                    ws_idx += 1
                    sc_comp, sc_chunk = cmap[ct]
                    src_mesh = sc_comp["mesh"]["DepotPath"]["$value"]
                    src_app = (sc_comp.get("meshAppearance") or {}).get("$value", "default")
                    src_slot = corner_slot_map[ct]
                    pt = sc_chunk.get("parentTransform")
                    if isinstance(pt, dict) and isinstance(pt.get("Data"), dict):
                        cand = (pt["Data"].get("slotName") or {}).get("$value", "")
                        if cand and cand != "None":
                            src_slot = cand
                    lp = sc_comp["localTransform"]["Position"]
                    src_bits = [int(lp["x"]["Bits"]), int(lp["y"]["Bits"]), int(lp["z"]["Bits"])]
                    if pfx == "wheel" and ct in captured_tires:
                        t_lp = captured_tires[ct][0]["localTransform"]["Position"]
                        t_x = int(t_lp["x"]["Bits"])
                        w_x = src_bits[0]
                        src_bits[0] = int(round(t_x + mx * (w_x - t_x)))
                    vs = sc_comp["visualScale"]
                    src_sc = [float(vs["X"]) * mx, float(vs["Y"]) * myz, float(vs["Z"]) * myz]
                    wc, wch, next_hid = make_ent_mesh_pair(
                        part_tpl_comp, part_tpl_chunk, f"cb2079_{pfx}_{s_tag}_{ct}", src_mesh, src_app, src_slot,
                        str(base_cruid + 300 + ws_idx), next_hid, is_enabled=0,
                        scale_xyz=src_sc, pos_bits_override=src_bits, orient_dict_override=sc_comp["localTransform"]["Orientation"],
                    )
                    kept_comps.append(wc)
                    kept_chunks.append(wch)

    corner_wheel_bits = {}
    corner_wheel_scale = {}
    for ct in corner_tags:
        if solved_corners and ct in solved_corners and "rimScaleX" in solved_corners[ct]:
            sc_c = solved_corners[ct]
            corner_wheel_scale[ct] = [float(sc_c["rimScaleX"]), float(sc_c["rimScaleYZ"]), float(sc_c["rimScaleYZ"])]
            corner_wheel_bits[ct] = [int(sc_c["rimPosXBits"]), 0, 0]
        elif keep_stock_wheels and ct in captured_wheels:
            lp = captured_wheels[ct][0]["localTransform"]["Position"]
            corner_wheel_bits[ct] = [int(lp["x"]["Bits"]), int(lp["y"]["Bits"]), int(lp["z"]["Bits"])]
            corner_wheel_scale[ct] = list(wheel_scale)
        else:
            corner_wheel_bits[ct] = [int(wheel_pos_bits), 0, 0]
            corner_wheel_scale[ct] = list(wheel_scale)

    # 12 Tire sidewalls (std)
    tsw_idx = 0
    for tm_tag, tm_mesh in TSW_MESHES:
        for ct in corner_tags:
            tsw_idx += 1
            tc, tch, next_hid = make_ent_mesh_pair(
                part_tpl_comp, part_tpl_chunk, f"cb2079_tsw_{tm_tag}_std_{ct}", tm_mesh, "default", corner_slot_map[ct],
                str(base_cruid + 500 + tsw_idx), next_hid, is_enabled=0,
                scale_xyz=corner_wheel_scale[ct], pos_bits_override=corner_wheel_bits[ct],
            )
            kept_comps.append(tc)
            kept_chunks.append(tch)

    # 32 Rim styles (1..8 x std x 4 corners)
    rc_idx = 0
    for rm_id, rm_mesh in RIM_MESHES:
        for ct in corner_tags:
            rc_idx += 1
            rc_c, rc_ch, next_hid = make_ent_mesh_pair(
                part_tpl_comp, part_tpl_chunk, f"cb2079_rim_{rm_id}_std_{ct}", rm_mesh, "default", corner_slot_map[ct],
                str(base_cruid + 600 + rc_idx), next_hid, is_enabled=0,
                scale_xyz=corner_wheel_scale[ct], pos_bits_override=corner_wheel_bits[ct],
            )
            kept_comps.append(rc_c)
            kept_chunks.append(rc_ch)

    # 24 Spinners (6 styles x std x 4 corners)
    if brake_deltas or spinner_pos_bits:
        brake_slot_map = {"fl": "brake_front_left", "fr": "brake_front_right", "bl": "brake_back_left", "br": "brake_back_right"}
        sp_idx = 0
        for sp_id, sp_mesh in SPINNER_MESHES:
            for ct in corner_tags:
                sp_idx += 1
                sp_yaw = 180.0 if ct in ("fr", "br") else 0.0
                sp_bits_use = None
                sp_orient_use = None
                if brake_deltas and ct in brake_deltas:
                    bd = brake_deltas[ct]
                    wb = corner_wheel_bits[ct]
                    pw = [float(wb[0]) / 131072.0, float(wb[1]) / 131072.0, float(wb[2]) / 131072.0]
                    if "pureOri" in bd and "purePos" in bd:
                        qbw = [float(x) for x in bd["pureOri"]]
                        tbw = [float(x) for x in bd["purePos"]]
                        rp = rotate_vec_by_quat(qbw, pw)
                        pb = [rp[0] + tbw[0], rp[1] + tbw[1], rp[2] + tbw[2]]
                    else:
                        qbw = [float(x) for x in bd["ori"]]
                        pb = [float(x) for x in bd["pos"]]
                    sp_bits_use = [meters_to_bits(pb[0]), meters_to_bits(pb[1]), meters_to_bits(pb[2])]
                    sp_orient_use = {"i": qbw[0], "j": qbw[1], "k": qbw[2], "r": qbw[3]}
                else:
                    sp_bits_use = spinner_pos_bits[ct]
                spc, spch, next_hid = make_ent_mesh_pair(
                    part_tpl_comp, part_tpl_chunk, f"cb2079_spinner_{sp_id}_std_{ct}", sp_mesh, "default", brake_slot_map[ct],
                    str(base_cruid + 800 + sp_idx), next_hid, is_enabled=0, yaw_deg=sp_yaw,
                    scale_xyz=corner_wheel_scale[ct], pos_bits_override=sp_bits_use, orient_dict_override=sp_orient_use,
                )
                kept_comps.append(spc)
                kept_chunks.append(spch)

    # 6 Lights
    if light_layout:
        if light_tpl_comp is None:
            raise RuntimeError(f"[{target_app_name}] Missing vanilla vehicleLightComponent template")
        light_specs = [
            ("cb2079_underglow_l", light_layout["UnderglowL"], 2.4, 22, (0, 240, 255), 0.0, 0.0, 1),
            ("cb2079_underglow_r", light_layout["UnderglowR"], 2.4, 22, (0, 240, 255), 0.0, 0.0, 2),
            ("cb2079_underglow_f", light_layout["UnderglowF"], 2.1, 18, (0, 240, 255), 0.0, 0.0, 3),
            ("cb2079_underglow_b", light_layout["UnderglowB"], 2.1, 18, (0, 240, 255), 0.0, 0.0, 4),
            ("cb2079_nos_light", light_layout["NosExhaust"], 4.0, 45, (30, 180, 255), 0.45, 0.08, 5),
            ("cb2079_nos_purge_light", light_layout["NosPurge"], 3.4, 60, (140, 235, 255), 0.35, 0.06, 6),
        ]
        for lname, lpos, lrad, lfog, lcol, fstr, fper, off in light_specs:
            lc, lch, next_hid = make_ent_light_pair(
                light_tpl_comp, light_tpl_chunk, lname, str(base_cruid + off), next_hid,
                pos_meters=lpos, radius=lrad, scale_vol_fog=lfog, color_rgb=lcol,
                light_type="Default", flicker_strength=fstr, flicker_period=fper,
            )
            kept_comps.append(lc)
            kept_chunks.append(lch)

    # Dead Path-B sm/lg custom sidewall clones trimmed on beaters (Path A1 scales _std_ universally, freeing 8-16 comps!)

    rebuild_app_indices_and_write(app_obj, app_def, kept_comps, kept_chunks, vc_idx, disable_set, target_app_name, out_path)


def build_police_spike_app_json(full_app_obj, source_app_name, target_app_name, out_path, static_tpl_comp, static_tpl_chunk):
    src_app = None
    for ap in full_app_obj["Data"]["RootChunk"]["appearances"]:
        if ap["Data"]["name"]["$value"] == source_app_name:
            src_app = copy.deepcopy(ap)
            break
    if src_app is None:
        raise RuntimeError(f"Could not locate '{source_app_name}' appearance in police donor .app")

    app_obj = copy.deepcopy(full_app_obj)
    app_obj["Data"]["RootChunk"]["appearances"] = [src_app]
    app_def = app_obj["Data"]["RootChunk"]["appearances"][0]["Data"]
    app_def["name"]["$value"] = target_app_name

    orig_comps = app_def["components"]
    orig_chunks = app_def["compiledData"]["Data"]["Chunks"]
    next_hid = find_max_handle_id(app_def, 2000) + 100
    kept_comps = []
    kept_chunks = []
    light_tpl_comp = light_tpl_chunk = None
    vc_idx = -1

    for c, ch in zip(orig_comps, orig_chunks):
        ctype = str(c.get("$type", ""))
        if ctype == "entAppearanceProxyMeshComponent":
            continue
        if ctype == "vehicleLightComponent" and light_tpl_comp is None:
            light_tpl_comp = copy.deepcopy(c)
            light_tpl_chunk = copy.deepcopy(ch)
        if ctype == "entVisualControllerComponent":
            vc_idx = len(kept_comps)
        kept_comps.append(c)
        kept_chunks.append(ch)

    if light_tpl_comp is None:
        raise RuntimeError(f"[{target_app_name}] Missing vanilla vehicleLightComponent template")

    spike_mesh = "base\\vehicles\\cb2079\\props\\cb2079_spike_strip.mesh"
    for sname, spos, scruid in (
        ("cb2079_spike_strip_f", [0.0, 4.65, -0.60], "920790000000009001"),
        ("cb2079_spike_strip_b", [0.0, -4.65, -0.60], "920790000000009002"),
    ):
        sc, sch, next_hid = make_ent_mesh_pair(
            static_tpl_comp, static_tpl_chunk, sname, spike_mesh, "default", "Base", scruid, next_hid,
            is_enabled=0, pos_meters=spos, yaw_deg=0.0, scale_xyz=(1.0, 1.0, 1.0),
        )
        kept_comps.append(sc)
        kept_chunks.append(sch)

    for lname, lpos, lcruid in (
        ("cb2079_spike_light_f", [0.0, 4.65, -0.15], "920790000000009011"),
        ("cb2079_spike_light_b", [0.0, -4.65, -0.15], "920790000000009012"),
    ):
        lc, lch, next_hid = make_ent_light_pair(
            light_tpl_comp, light_tpl_chunk, lname, lcruid, next_hid,
            pos_meters=lpos, radius=6.5, scale_vol_fog=45, color_rgb=(255, 20, 30),
            light_type="Default", flicker_strength=0.35, flicker_period=0.22,
        )
        kept_comps.append(lc)
        kept_chunks.append(lch)

    rebuild_app_indices_and_write(app_obj, app_def, kept_comps, kept_chunks, vc_idx, set(), target_app_name, out_path)


def build_trophy_app_json(full_app_obj, source_app_name, target_app_name, out_path):
    src_app = None
    for ap in full_app_obj["Data"]["RootChunk"]["appearances"]:
        if ap["Data"]["name"]["$value"] == source_app_name:
            src_app = copy.deepcopy(ap)
            break
    if src_app is None:
        raise RuntimeError(f"Could not locate '{source_app_name}' appearance for '{target_app_name}'")

    app_obj = {
        k: (copy.deepcopy(v) if k != "Data" else {
            dk: (copy.deepcopy(dv) if dk != "RootChunk" else {
                rk: ([src_app] if rk == "appearances" else copy.deepcopy(rv))
                for rk, rv in dv.items()
            })
            for dk, dv in v.items()
        })
        for k, v in full_app_obj.items()
    }
    app_def = app_obj["Data"]["RootChunk"]["appearances"][0]["Data"]
    app_def["name"]["$value"] = target_app_name

    orig_comps = app_def["components"]
    orig_chunks = app_def["compiledData"]["Data"]["Chunks"]
    strip_trophy_shadows = bool(re.search(r"type66_(rebecca|javelina)", target_app_name))
    shad_rx = re.compile(r"^(tire_01_(fl|fr|bl|br)_a_shadow|detachable_sensor_(l|r)_0[1-3]_shadow)$")
    promoted = set()
    if strip_trophy_shadows:
        for c in orig_comps:
            tcn = str((c.get("name") or {}).get("$value", ""))
            if shad_rx.match(tcn):
                promoted.add(tcn[:-7].lower())

    kept_comps = []
    kept_chunks = []
    vc_idx = -1
    has_light_tpl = False
    for c, ch in zip(orig_comps, orig_chunks):
        ctype = str(c.get("$type", ""))
        cname = str((c.get("name") or {}).get("$value", ""))
        if ctype == "entAppearanceProxyMeshComponent" or cname == "AppearanceProxyMesh":
            continue
        if strip_trophy_shadows and shad_rx.match(cname):
            continue
        if cname.lower() in promoted:
            for o in (c, ch):
                o["castShadows"] = "Always"
                o["castLocalShadows"] = "Always"
        if ctype == "vehicleLightComponent":
            has_light_tpl = True
        idx_new = len(kept_comps)
        kept_comps.append(c)
        kept_chunks.append(ch)
        if ctype == "entVisualControllerComponent":
            vc_idx = idx_new

    if not has_light_tpl:
        raise RuntimeError(f"[{target_app_name}] Missing vanilla vehicleLightComponent template in '{source_app_name}'")

    rebuild_app_indices_and_write(app_obj, app_def, kept_comps, kept_chunks, vc_idx, set(), target_app_name, out_path)


def patch_vehicle_ent_json(src_path, template_app_name, app_depot_dir, stock_app_name, app_specs, out_path):
    ent_obj = load_json(src_path)
    orig_apps = ent_obj["Data"]["RootChunk"]["appearances"]
    tpl = None
    for ea in orig_apps:
        if ea["name"]["$value"] == template_app_name:
            tpl = copy.deepcopy(ea)
            break
    if tpl is None:
        raise RuntimeError(f"Could not find '{template_app_name}' in '{src_path}'")

    new_apps = []
    for ea in orig_apps:
        if stock_app_name and ea["name"]["$value"] == template_app_name:
            ea["appearanceName"]["$value"] = stock_app_name
            ea["appearanceResource"]["DepotPath"]["$value"] = f"{app_depot_dir}\\{stock_app_name}.app"
            ea["appearanceResource"]["DepotPath"]["$storage"] = "string"
        new_apps.append(ea)

    for aspec in app_specs:
        c_ea = copy.deepcopy(tpl)
        c_ea["name"]["$value"] = aspec["Name"]
        c_ea["appearanceName"]["$value"] = aspec["Name"]
        c_ea["appearanceResource"]["DepotPath"]["$value"] = f"{app_depot_dir}\\{aspec['Name']}.app"
        c_ea["appearanceResource"]["DepotPath"]["$storage"] = "string"
        new_apps.append(c_ea)

    ent_obj["Data"]["RootChunk"]["appearances"] = new_apps
    write_json(out_path, ent_obj, compact=True)
    return {
        "Vanilla": len(orig_apps),
        "Total": len(new_apps),
        "PlayerApp": template_app_name,
        "StockApp": stock_app_name,
        "StockAppDepot": f"{app_depot_dir}\\{stock_app_name}.app" if stock_app_name else "",
    }


def patch_trophy_ent_json(src_path, redirect_map, app_depot_dir, out_path, add_brake_slots=False):
    ent_obj = load_json(src_path)
    orig_apps = ent_obj["Data"]["RootChunk"]["appearances"]
    matched = 0
    for ea in orig_apps:
        an = ea["name"]["$value"]
        if an in redirect_map:
            t_name = redirect_map[an]
            ea["appearanceName"]["$value"] = t_name
            ea["appearanceResource"]["DepotPath"]["$value"] = f"{app_depot_dir}\\{t_name}.app"
            ea["appearanceResource"]["DepotPath"]["$storage"] = "string"
            matched += 1
    if matched != len(redirect_map):
        raise RuntimeError(f"patch_trophy_ent_json matched {matched}/{len(redirect_map)} in '{src_path}'")
    if add_brake_slots:
        rc = ent_obj["Data"]["RootChunk"]
        for arr in (rc.get("components") or [], (rc.get("compiledData") or {}).get("Data", {}).get("Chunks") or []):
            for comp in arr:
                if comp.get("$type") == "entSlotComponent" and (comp.get("name") or {}).get("$value") == "vehicle_slots":
                    slots = comp.get("slots")
                    if isinstance(slots, list):
                        existing = {(s.get("slotName") or {}).get("$value", "") for s in slots}
                        for s_name, b_name in STANDARD_BRAKE_SLOT_DEFS:
                            if s_name not in existing:
                                slots.append({
                                    "$type": "entSlot",
                                    "boneName": {"$type": "CName", "$storage": "string", "$value": b_name},
                                    "relativePosition": {"$type": "Vector3", "X": 0, "Y": 0, "Z": 0},
                                    "relativeRotation": {"$type": "Quaternion", "i": 0, "j": 0, "k": 0, "r": 1},
                                    "slotName": {"$type": "CName", "$storage": "string", "$value": s_name},
                                })
    write_json(out_path, ent_obj, compact=True)
    return {
        "Vanilla": len(orig_apps),
        "Total": len(orig_apps),
        "IsTrophy": True,
        "RedirectMap": redirect_map,
        "AppDepotDir": app_depot_dir,
        "AddedBrakeSlots": bool(add_brake_slots),
    }


def cmd_carmods_emit(args):
    cfg = load_json(args.config)
    json_dir = cfg["jsonDir"]
    deser_in_dir = cfg["deserInDir"]
    os.makedirs(deser_in_dir, exist_ok=True)
    patched_set = set(cfg["patchedJobNames"])
    aero_slots_map = cfg["aeroSlotsMap"]
    aero_style_map = cfg["aeroStyleMap"]
    need_core_patch = bool(cfg["needCorePatch"])
    need_raw_steelie = bool(cfg["needRawSteelie"])
    need_styling_patch = bool(cfg["needStylingPatch"])

    mat_carbon = make_metal_base_mat(0.028, 0.030, 0.036, 0.15, 0.40)
    mat_billet = make_metal_base_mat(0.160, 0.170, 0.200, 0.88, 0.26)
    mat_ti = make_metal_base_mat(0.580, 0.600, 0.640, 0.92, 0.22)
    mat_chrome = make_metal_base_mat(0.880, 0.900, 0.940, 0.98, 0.07)
    mat_lamp = make_metal_base_mat(1.000, 0.940, 0.720, 0.02, 0.10, (255, 238, 165), 3.6)
    mat_cyan = make_metal_base_mat(0.020, 0.880, 0.980, 0.08, 0.16, (10, 235, 255), 3.2)
    mat_magenta = make_metal_base_mat(0.980, 0.080, 0.720, 0.08, 0.14, (255, 25, 195), 3.4)
    mat_red = make_metal_base_mat(0.960, 0.040, 0.060, 0.08, 0.16, (255, 20, 30), 3.4)
    mat_amber = make_metal_base_mat(0.980, 0.580, 0.050, 0.05, 0.18, (255, 160, 15), 3.0)

    def emit_mesh(name, app_name, slots, mats, src_override=None):
        src_p = src_override or os.path.join(json_dir, f"{name}.mesh.json")
        dst_p = os.path.join(deser_in_dir, f"{name}.mesh.json")
        patch_static_mesh_json(src_p, dst_p, app_name, slots, mats)

    if need_core_patch:
        mat_maimai = get_crystalcoat_mat(os.path.join(json_dir, "v_standard2_makigai_maimai__ext01_body_01.mesh.json"), "urban_04", True)
        mat_galena = get_crystalcoat_mat(os.path.join(json_dir, "v_standard2_thorton_galena__ext01_body_01.mesh.json"), "urban_01", True)
        mat_hella = get_crystalcoat_mat(os.path.join(json_dir, "v_standard2_archer_hella__ext01_body_01.mesh.json"), "player_ext_01", True)
        mat_hozuki = get_crystalcoat_mat(os.path.join(json_dir, "v_standard2_mizutani_hozuki__ext01_hood_player_01.mesh.json"), "ext_player_01", False)

        core_recipes = {
            "cb2079_ecu_laptop": ("default", ["ecu_chassis", "ecu_metal", "ecu_cyan_emissive", "ecu_amber_emissive"], [
                make_metal_base_mat(0.045, 0.050, 0.058, 0.28, 0.42),
                make_metal_base_mat(0.280, 0.310, 0.350, 0.88, 0.25), mat_cyan, mat_amber]),
            "wheel_01_te37": ("default", ["te37_bronze", "te37_dark"], [
                make_metal_base_mat(0.580, 0.370, 0.140, 0.88, 0.26),
                make_metal_base_mat(0.055, 0.058, 0.068, 0.72, 0.38)]),
            "wheel_02_mesh": ("default", ["mesh_gold", "mesh_chrome"], [
                make_metal_base_mat(0.780, 0.560, 0.120, 0.92, 0.22),
                make_metal_base_mat(0.860, 0.880, 0.920, 0.98, 0.08)]),
            "wheel_03_tuner10": ("default", ["tuner10_gunmetal", "tuner10_crimson"], [
                make_metal_base_mat(0.140, 0.160, 0.200, 0.90, 0.24),
                make_metal_base_mat(0.820, 0.020, 0.035, 0.22, 0.20)]),
            "wheel_04_turbofan": ("default", ["turbofan_carbon", "turbofan_metal", "turbofan_cyan"], [
                make_metal_base_mat(0.025, 0.028, 0.035, 0.14, 0.44),
                make_metal_base_mat(0.140, 0.160, 0.200, 0.86, 0.26), mat_cyan]),
            "wheel_05_dub_barrel": ("default", ["dub_chrome", "dub_dark_drum"], [
                mat_chrome, make_metal_base_mat(0.045, 0.048, 0.056, 0.72, 0.36)]),
            "wheel_05_dub_spinner": ("default", ["dub_spinner_chrome", "dub_spinner_black"], [
                mat_chrome, make_metal_base_mat(0.020, 0.022, 0.026, 0.25, 0.14)]),
            "wheel_06_cyber_barrel": ("default", ["cyber_carbon", "cyber_dark_metal", "cyber_cyan_ring"], [mat_carbon, mat_billet, mat_cyan]),
            "wheel_06_cyber_spinner": ("default", ["cyber_titanium", "cyber_carbon", "cyber_magenta_ring"], [mat_ti, mat_carbon, mat_magenta]),
            "wheel_09_firestar_spinner": ("default", ["firestar_chrome", "firestar_black"], [
                mat_chrome, make_metal_base_mat(0.020, 0.022, 0.026, 0.25, 0.14)]),
            "wheel_10_davin_rev_spinner": ("default", ["davin_chrome", "davin_carbon"], [
                mat_chrome, mat_carbon]),
            "wheel_11_chopper_spinner": ("default", ["chopper_chrome", "chopper_gunmetal"], [
                mat_chrome, make_metal_base_mat(0.055, 0.060, 0.072, 0.82, 0.28)]),
            "wheel_12_bellagio_spinner": ("default", ["bellagio_chrome", "bellagio_black"], [
                mat_chrome, make_metal_base_mat(0.020, 0.022, 0.026, 0.25, 0.14)]),
            "cb2079_maimai_spoiler_02_gt_wing": ("default", ["gt_wing_carbon", "gt_wing_uprights"], [mat_carbon, mat_billet]),
            "cb2079_maimai_spoiler_01_ducktail": ("urban_04", ["urban_04", "ducktail_carbon"], [mat_maimai, mat_carbon]),
            "cb2079_maimai_aero_02_touge_widebody": ("urban_04", ["urban_04", "widebody_carbon", "widebody_titanium"], [mat_maimai, mat_carbon, mat_ti]),
            "cb2079_galena_aero_01_rally_flares": ("urban_01", ["urban_01", "galena_carbon", "galena_metal", "galena_lamp_emissive"], [mat_galena, mat_carbon, mat_ti, mat_lamp]),
            "cb2079_galena_spoiler_01_rally_box": ("urban_01", ["urban_01", "galena_carbon"], [mat_galena, mat_carbon]),
            "cb2079_galena_spoiler_02_gt_wing": ("default", ["galena_carbon", "galena_metal"], [mat_carbon, mat_ti]),
            "cb2079_hella_aero_01_interceptor": ("default", ["hella_steel", "hella_metal", "hella_strobe_cyan", "hella_strobe_red"], [mat_carbon, mat_ti, mat_cyan, mat_red]),
            "cb2079_hella_aero_03_widebody_muscle": ("player_ext_01", ["player_ext_01", "hella_carbon", "hella_metal"], [mat_hella, mat_carbon, mat_ti]),
            "cb2079_hella_spoiler_01_louvers_lip": ("player_ext_01", ["player_ext_01", "hella_carbon"], [mat_hella, mat_carbon]),
            "cb2079_hella_spoiler_02_gt_wing": ("default", ["hella_carbon", "hella_metal"], [mat_carbon, mat_ti]),
            "cb2079_hozuki_aero_02_rocket_widebody": ("ext_player_01", ["ext_player_01", "hozuki_carbon", "hozuki_metal"], [mat_hozuki, mat_carbon, mat_ti]),
            "cb2079_hozuki_spoiler_01_ducktail": ("ext_player_01", ["ext_player_01", "hozuki_carbon"], [mat_hozuki, mat_carbon]),
            "cb2079_hozuki_spoiler_03_chassis_gt": ("default", ["hozuki_carbon", "hozuki_metal"], [mat_carbon, mat_ti]),
        }
        for jname, (aname, sls, ms) in core_recipes.items():
            if jname in patched_set:
                emit_mesh(jname, aname, sls, ms)

    # Decals
    decal_recipes = {
        "cb2079_decal_01_stripes": (["decal_primary_white", "decal_accent_crimson"], [
            make_metal_base_mat(0.940, 0.950, 0.970, 0.08, 0.22),
            make_metal_base_mat(0.860, 0.050, 0.080, 0.18, 0.20)]),
        "cb2079_decal_02_number79": (["decal_plate_white", "decal_ink_black", "decal_accent_amber"], [
            make_metal_base_mat(0.940, 0.940, 0.920, 0.05, 0.28),
            make_metal_base_mat(0.025, 0.028, 0.035, 0.10, 0.32),
            make_metal_base_mat(0.960, 0.620, 0.040, 0.22, 0.22)]),
        "cb2079_decal_03_cyber_emblem": (["decal_carbon", "decal_titanium", "decal_cyan_emissive"], [mat_carbon, mat_ti, mat_cyan]),
        "cb2079_decal_04_drift_slash": (["decal_accent_magenta", "decal_accent_cyan"], [mat_magenta, mat_cyan]),
    }
    for dname, (sls, ms) in decal_recipes.items():
        if dname in patched_set:
            emit_mesh(dname, "default", sls, ms)

    # Steelies & Tires
    mat_st_dish = make_metal_base_mat(0.055, 0.058, 0.065, 0.72, 0.38)
    mat_st_raw = make_metal_base_mat(0.580, 0.600, 0.630, 0.88, 0.34)
    mat_st_chr = make_metal_base_mat(0.720, 0.750, 0.800, 0.94, 0.22)
    if "wheel_07_steelie" in patched_set:
        emit_mesh("wheel_07_steelie", "default", ["steelie_dish_black", "steelie_lugs_chrome"], [mat_st_dish, mat_st_chr])
    if need_raw_steelie:
        emit_mesh("wheel_07_steelie_raw", "default", ["steelie_dish_raw", "steelie_lugs_chrome"], [mat_st_raw, mat_st_chr],
                  src_override=os.path.join(json_dir, "wheel_07_steelie.mesh.json"))

    mat_tread = make_metal_base_mat(0.018, 0.019, 0.021, 0.02, 0.86)
    mat_swall = make_metal_base_mat(0.028, 0.030, 0.034, 0.04, 0.72)
    mat_tshad = make_metal_base_mat(0.012, 0.012, 0.014, 0.00, 0.95)
    for tn in ("tire_01_ultrathin", "tire_02_thick", "tire_03_knobby"):
        if tn in patched_set:
            emit_mesh(tn, "default", ["tire_tread", "tire_sidewall"], [mat_tread, mat_swall])
        if (tn + "_shadow") in patched_set:
            emit_mesh(tn + "_shadow", "default", ["tire_shadow"], [mat_tshad])

    if "cb2079_spike_strip" in patched_set:
        emit_mesh("cb2079_spike_strip", "default", ["mat_frame", "mat_spikes", "mat_holo_red", "mat_holo_text"], [
            make_metal_base_mat(0.140, 0.150, 0.175, 0.68, 0.34),
            make_metal_base_mat(0.760, 0.800, 0.850, 0.95, 0.18),
            make_metal_base_mat(0.980, 0.040, 0.070, 0.04, 0.14, (255, 16, 26), 5.2),
            make_metal_base_mat(1.000, 0.860, 0.580, 0.02, 0.12, (255, 224, 150), 6.4),
        ])

    # Aero pack
    mat_ac = make_metal_base_mat(0.032, 0.034, 0.040, 0.15, 0.38)
    mat_at = make_metal_base_mat(0.580, 0.600, 0.640, 0.88, 0.26)
    mat_aa = make_metal_base_mat(0.055, 0.062, 0.075, 0.05, 0.10)
    for aname, scnt in aero_slots_map.items():
        if aname in patched_set:
            if int(scnt) == 3:
                emit_mesh(aname, "default", ["aero_carbon", "aero_titanium", "aero_smoked_acrylic"], [mat_ac, mat_at, mat_aa])
            else:
                emit_mesh(aname, "default", ["aero_carbon", "aero_titanium"], [mat_ac, mat_at])

    # Aero styling pack
    if need_styling_patch:
        mat_weld = make_metal_base_mat(
            1.0, 1.0, 1.0, 1.0, 1.0,
            base_tex="base\\vehicles\\cb2079\\textures\\cb2079_bad_weld_d.xbm",
            metal_tex="base\\vehicles\\cb2079\\textures\\cb2079_bad_weld_m.xbm",
            rough_tex="base\\vehicles\\cb2079\\textures\\cb2079_bad_weld_r.xbm",
            normal_tex="base\\vehicles\\cb2079\\textures\\cb2079_bad_weld_n.xbm",
        )
        mat_wg = make_metal_base_mat(0.030, 0.140, 0.040, 0.05, 0.62)
        mat_dt = make_metal_base_mat(0.480, 0.500, 0.520, 0.22, 0.52)
        mat_bd = make_metal_base_mat(0.060, 0.060, 0.070, 0.05, 0.15)
        mat_br = make_metal_base_mat(1.000, 0.080, 0.060, 0.02, 0.12, (255, 20, 14), 5.0)
        mat_bg = make_metal_base_mat(0.080, 1.000, 0.160, 0.02, 0.12, (20, 255, 40), 4.8)
        mat_bb = make_metal_base_mat(0.100, 0.350, 1.000, 0.02, 0.12, (28, 92, 255), 5.2)
        mat_by = make_metal_base_mat(1.000, 0.800, 0.120, 0.02, 0.12, (255, 204, 30), 5.0)
        mat_bo = make_metal_base_mat(1.000, 0.980, 0.900, 0.02, 0.06, (255, 246, 220), 16.0)
        mat_co = make_metal_base_mat(1.000, 0.240, 0.020, 0.04, 0.42, (255, 60, 4), 0.6)
        mat_pb = make_metal_base_mat(0.030, 0.030, 0.035, 0.08, 0.62)
        mat_rg = make_metal_base_mat(0.440, 0.460, 0.470, 0.76, 0.50)
        mat_rr = make_metal_base_mat(0.190, 0.140, 0.110, 0.62, 0.68)
        mat_ry = make_metal_base_mat(0.860, 0.620, 0.040, 0.06, 0.46)
        mat_rk = make_metal_base_mat(0.032, 0.034, 0.038, 0.08, 0.58)
        mat_rf = make_metal_base_mat(0.920, 0.340, 0.020, 0.14, 0.28, (255, 110, 12), 0.6)
        mat_ps = make_metal_base_mat(0.740, 0.770, 0.800, 0.95, 0.16)

        style_recipes = {
            "stack": (["aero_carbon", "aero_titanium"], [mat_ac, mat_at]),
            "weld": (["weld_pbr_bad"], [mat_weld]),
            "xmas_a": (["xmas_wire_green", "xmas_duct_tape", "xmas_bulb_dead", "xmas_bulb_red", "xmas_bulb_green", "xmas_bulb_blue", "xmas_bulb_yellow"],
                       [mat_wg, mat_dt, mat_bd, mat_br, mat_bg, mat_bb, mat_by]),
            "xmas_b": (["xmas_bulb_red", "xmas_bulb_green", "xmas_bulb_blue", "xmas_bulb_yellow", "xmas_bulb_overdrive"],
                       [mat_br, mat_bg, mat_bb, mat_by, mat_bo]),
            "xmas_tail": (["xmas_wire_green", "xmas_bulb_dead", "xmas_bulb_red", "xmas_bulb_green", "xmas_bulb_blue", "xmas_bulb_yellow", "xmas_bulb_overdrive"],
                          [mat_wg, mat_bd, mat_br, mat_bg, mat_bb, mat_by, mat_bo]),
            "xmas_cord": (["xmas_cord_orange", "xmas_plug_black", "xmas_duct_tape"], [mat_co, mat_pb, mat_dt]),
            "xmas_hero_wrap_a": (["xmas_duct_tape", "xmas_wire_green", "xmas_bulb_dead", "xmas_bulb_red", "xmas_bulb_green", "xmas_bulb_blue", "xmas_bulb_yellow"],
                                 [mat_dt, mat_wg, mat_bd, mat_br, mat_bg, mat_bb, mat_by]),
            "rail": (["rail_galvanized_steel", "rail_rust_steel", "rail_hazard_yellow", "rail_hazard_black", "rail_reflector_orange"],
                     [mat_rg, mat_rr, mat_ry, mat_rk, mat_rf]),
            "plow_carbon": (["plow_carbon", "plow_stainless"], [mat_ac, mat_ps]),
        }
        for sname, stype in aero_style_map.items():
            if sname in patched_set:
                sls, ms = style_recipes[stype]
                emit_mesh(sname, "default", sls, ms)

    # Extract shared entMeshComponent template from MaiMai player_01
    donor_app_cache = {}

    def get_app_obj(path):
        if path not in donor_app_cache:
            donor_app_cache[path] = load_json(path)
        return donor_app_cache[path]

    maimai_ref = get_app_obj(cfg["maimaiAppJsonPath"])
    shared_comp = shared_chunk = None
    for ap in maimai_ref["Data"]["RootChunk"]["appearances"]:
        if ap["Data"]["name"]["$value"] == "player_01":
            for mc, mch in zip(ap["Data"]["components"], ap["Data"]["compiledData"]["Data"]["Chunks"]):
                if mc.get("$type") == "entMeshComponent" and mc["name"]["$value"] == "wheel_fl_02":
                    shared_comp = copy.deepcopy(mc)
                    shared_chunk = copy.deepcopy(mch)
                    break
            break
    if shared_comp is None:
        raise RuntimeError("Failed to extract shared entMeshComponent template from MaiMai player_01")

    fitment_data = load_json(cfg["fitmentJsonPath"]) if cfg.get("fitmentJsonPath") and os.path.isfile(cfg["fitmentJsonPath"]) else None
    beater_stem_map = {
        "maimai": "v_standard2_makigai_maimai_01_basic_01",
        "galena": "v_standard2_thorton_galena_01__basic_01",
        "hella": "v_standard2_archer_hella__basic_01",
        "hozuki": "v_standard2_mizutani_hozuki__basic_01",
    }

    ent_expected_counts = {}
    hella_strip_comps = [
        # Existing 12 trunk/cabin junk clutter items
        "decoset_trash_packaging_pile_b2544", "decoset_trash_packaging_pile_b",
        "t0_002_mm_armor__adam_smasher_pipe_l", "bottle_disinfectant_f",
        "bottle_disinfectant_f7172", "box_ammo_a", "box_ammo_a5445",
        "large_fusebox_attachment_l", "large_fusebox_attachment_l0305",
        "large_fusebox_attachment_l1727", "fuse_box_large_a",
        "i1_002_pwa_slot__diving_bottle",
        # Additional 16 non-functional cabin clutter/bobblehead/vanilla-disabled dead entries
        "int_electronics_002__circuit_device_b3022", "int_electronics_002__circuit_device_b",
        "w_club_2h__baseball_bat__grip1_01_perfored_base", "braindance_cartridge_a_cover_stripe_a",
        "monitor_arm_p", "neo_milit_medical_device_b",
        "military_case_i", "i1_003_ma_slot__weyland_bag",
        "attachment_antenna_1_n_roof_radar_cables", "bobble_head_01_vdog",
        "bobble_head_01_vdog_head", "bobble_head", "bobble_head_slot", "dashboard_toy",
        "v_standard2_archer_hella__int01_glove_box_01", "fuel_cap",
    ]
    hozuki_strip_comps = [
        # 6 non-functional sticker decals + 2 minor cabin button accent lights (preserves all exterior/interior/gauges/lights)
        "door_bl_player_stickers_01", "door_br_player_stickers_01",
        "door_fl_player_stickers_01", "door_fr_player_stickers_01",
        "body_player_stickers_01", "bumper_b_player_stickers_01",
        "buttons_light_steering", "buttons_light_01",
    ]

    for bc in cfg["beaterConfigs"]:
        full_app = get_app_obj(bc["AppJsonPath"])
        strip_non_body = True
        strip_comps = hella_strip_comps if bc["Key"] == "hella" else (hozuki_strip_comps if bc["Key"] == "hozuki" else [])
        b_deltas = None
        solved_corners = None
        if fitment_data and beater_stem_map[bc["Key"]] in fitment_data.get("chassis", {}):
            bfit = fitment_data["chassis"][beater_stem_map[bc["Key"]]]
            b_deltas = bfit.get("brakeDeltas")
            solved_corners = bfit.get("corners")

        # Stock player app
        build_beater_app_json(
            full_app, "player_01", bc["StockAppName"], os.path.join(deser_in_dir, bc["StockAppName"] + ".app.json"),
            "", "", "", bc["WheelComps"], bc["TireComps"], [],
            bc["WheelScale"], bc["StockPosBits"], [], None, bc["EcuPlacement"], bc["StockEcuCruid"],
            [], bc["LightLayout"], shared_comp, shared_chunk, True, bc["SpinnerPosBits"], b_deltas,
            strip_comps, strip_non_body, solved_corners=solved_corners,
        )

        # 5 custom apps per beater
        for aspec in bc["Specs"]:
            p_bits = bc["WidePosBits"] if aspec.get("Wide") else bc["StockPosBits"]
            build_beater_app_json(
                full_app, "player_01", aspec["Name"], os.path.join(deser_in_dir, aspec["Name"] + ".app.json"),
                aspec["Wheel"], "", "",
                bc["WheelComps"], bc["TireComps"], bc["TireShadowComps"],
                bc["WheelScale"], p_bits, bc["DisableComps"], bc["CleanRearBumper"],
                bc["EcuPlacement"], aspec["EcuCruid"], aspec.get("Parts", []), bc["LightLayout"],
                shared_comp, shared_chunk, True, bc["SpinnerPosBits"], b_deltas,
                strip_comps, strip_non_body, solved_corners=solved_corners,
            )

        counts = patch_vehicle_ent_json(
            bc["EntJsonPath"], bc["EntPlayerApp"], bc["AppDepotDir"], bc["StockAppName"],
            bc["Specs"], os.path.join(deser_in_dir, bc["EntOutName"] + ".json"),
        )
        ent_expected_counts[bc["EntOutName"]] = counts
        print(f"  - Patched {bc['Key']:10s} .ent: preserved {counts['Vanilla']} vanilla (player_01 -> {bc['StockAppName']}) -> {counts['Total']} total appearances.")

    # Police spike app + ent
    hella_app = get_app_obj(cfg["hellaAppJsonPath"])
    build_police_spike_app_json(
        hella_app, "police_01", "cb2079_ncpd_roadblock_spike",
        os.path.join(deser_in_dir, "cb2079_ncpd_roadblock_spike.app.json"),
        shared_comp, shared_chunk,
    )
    police_counts = patch_vehicle_ent_json(
        cfg["policeEntJsonPath"], "archer_hella__basic_police_01", "base\\vehicles\\cb2079\\police",
        "", [{"Name": "cb2079_ncpd_roadblock_spike"}],
        os.path.join(deser_in_dir, "v_standard2_archer_hella__police_01.ent.json"),
    )
    ent_expected_counts["v_standard2_archer_hella__police_01.ent"] = police_counts
    print(f"  - Patched police     .ent: preserved ALL {police_counts['Vanilla']} vanilla appearances + 1 cb2079_ncpd_roadblock_spike -> {police_counts['Total']} total.")

    # Trophy apps + ents (12 apps + 8 ents)
    for tc in cfg["trophyEntConfigs"]:
        redirect_map = {}
        for tgt in tc["Targets"]:
            t_app_obj = get_app_obj(tgt["DonorAppJsonPath"])
            build_trophy_app_json(
                t_app_obj, tgt["SrcAppInternal"], tgt["TargetApp"],
                os.path.join(deser_in_dir, tgt["TargetApp"] + ".app.json"),
            )
            redirect_map[tgt["EntApp"]] = tgt["TargetApp"]
        t_counts = patch_trophy_ent_json(
            tc["EntJsonPath"], redirect_map, "base\\vehicles\\cb2079\\trophies",
            os.path.join(deser_in_dir, tc["EntOutName"] + ".json"),
            add_brake_slots=(tc["EntOutName"] == "v_sport2_quadra_type66__basic_01.ent"),
        )
        ent_expected_counts[tc["EntOutName"]] = t_counts
        print(f"  - Patched trophy     .ent: {tc['EntOutName']:42s} preserved ALL {t_counts['Vanilla']} vanilla ({len(redirect_map)} redirected -> cb2079 lights)")

    write_json(args.out_expected_counts, ent_expected_counts, compact=False)
    print(f"[PY carmods-emit] Emitted all uncached .mesh + 37 .app + 13 .ent JSONs into {deser_in_dir}.")


def cmd_carmods_verify(args):
    ent_expected = load_json(args.expected_counts)
    expected_depot = load_json(args.expected_depot)
    rt_json_dir = args.rt_json_dir
    rt_flat_dir = args.rt_flat_dir
    fitment_data = load_json(args.fitment) if getattr(args, "fitment", "") and os.path.isfile(args.fitment) else None
    beater_key_to_stem = {
        "maimai": "v_standard2_makigai_maimai_01_basic_01",
        "galena": "v_standard2_thorton_galena_01__basic_01",
        "hella": "v_standard2_archer_hella__basic_01",
        "hozuki": "v_standard2_mizutani_hozuki__basic_01",
    }

    rt_cnames = set()
    beater_audit = {}
    verified = 0
    expected_lights = {"cb2079_underglow_l", "cb2079_underglow_r", "cb2079_underglow_f", "cb2079_underglow_b", "cb2079_nos_light", "cb2079_nos_purge_light"}

    for dp in expected_depot:
        base_name = os.path.basename(dp)
        ext = os.path.splitext(base_name)[1].lower()
        rj_path = os.path.join(rt_json_dir, base_name + ".json")
        raw_path = os.path.join(rt_flat_dir, base_name)
        if not os.path.isfile(rj_path):
            raise RuntimeError(f"Round-trip serialize missing JSON for '{base_name}'")
        fsize = os.path.getsize(raw_path) if os.path.isfile(raw_path) else 0
        with open(rj_path, "r", encoding="utf-8-sig") as fh:
            rraw = fh.read()
        ro = json.loads(rraw)

        if ext == ".mesh":
            rc = ro["Data"]["RootChunk"]
            pl_loc = len(rc.get("preloadLocalMaterialInstances") or [])
            pl_ext = len(rc.get("preloadExternalMaterials") or [])
            if pl_loc != 0 or pl_ext != 0:
                raise RuntimeError(f"CRASH GUARD FAIL on {base_name}: preloadLocal={pl_loc} preloadExt={pl_ext}")
            if re.search(r"base\\+materials\\+metal_base\.remt", rraw):
                raise RuntimeError(f"SHADER GUARD FAIL on {base_name}: invalid base\\materials\\metal_base.remt")
            verified += 1
        elif ext == ".xbm":
            rc_type = str(ro["Data"]["RootChunk"].get("$type", ""))
            if rc_type != "CBitmapTexture":
                raise RuntimeError(f"XBM GUARD FAIL on {base_name}: got '{rc_type}'")
            verified += 1
        elif ext == ".app":
            ad = ro["Data"]["RootChunk"]["appearances"][0]["Data"]
            comps = ad.get("components") or []
            chunks = ad["compiledData"]["Data"].get("Chunks") or []
            if len(comps) != len(chunks) or len(comps) < 10:
                raise RuntimeError(f"App component/chunk mismatch in {base_name}: {len(comps)} vs {len(chunks)}")
            if "entAppearanceProxyMeshComponent" in rraw:
                raise RuntimeError(f"Proxy z-fight guard fail: {base_name}")

            if base_name == "cb2079_ncpd_roadblock_spike.app":
                f_strips, f_lights = set(), set()
                for chk in chunks:
                    cn = str((chk.get("name") or {}).get("$value", ""))
                    if cn in ("cb2079_spike_strip_f", "cb2079_spike_strip_b"):
                        if int(chk.get("isEnabled", -1)) != 0 or chk.get("LODMode") != "AlwaysVisible" or int(chk.get("forceLODLevel", -1)) != 0 or int(chk.get("autoHideDistance", 0)) < 80:
                            raise RuntimeError(f"Police spike guard fail on {base_name}::{cn}")
                        f_strips.add(cn)
                    if cn in ("cb2079_spike_light_f", "cb2079_spike_light_b"):
                        if int(chk.get("isEnabled", -1)) != 0 or int(chk.get("emissiveOnly", -1)) != 0 or int(chk.get("turnOnByDefault", -1)) != 0 or chk.get("lightType") != "Default":
                            raise RuntimeError(f"Police spike light guard fail on {base_name}::{cn}")
                        f_lights.add(cn)
                if len(f_strips) != 2 or len(f_lights) != 2:
                    raise RuntimeError(f"Police spike app missing components: strips={len(f_strips)} lights={len(f_lights)}")
                verified += 1
            elif base_name.startswith("cb2079_trophy_app_"):
                for chk in chunks:
                    cn = str((chk.get("name") or {}).get("$value", ""))
                    if re.search(r"_widebody|_rally_flares|_interceptor", cn):
                        raise RuntimeError(f"Zero-flare guard fail on {base_name}::{cn}")
                    if cn == "cb2079_ecu_laptop" or cn in expected_lights:
                        raise RuntimeError(f"Trophy app {base_name} must deduplicate ecu/lights (found {cn})")
                verified += 1
            else:
                has_ecu = False
                f_sp, f_dec, f_sw, f_st, f_tsw, f_rim, f_lgt = set(), set(), set(), set(), set(), set(), set()
                for chk in chunks:
                    cn = str((chk.get("name") or {}).get("$value", ""))
                    ct = str(chk.get("$type", ""))
                    if re.search(r"_widebody|_rally_flares|_interceptor", cn):
                        raise RuntimeError(f"Zero-flare guard fail on {base_name}::{cn}")
                    if cn == "cb2079_ecu_laptop":
                        has_ecu = True
                        if int(chk.get("isEnabled", -1)) != 0:
                            raise RuntimeError(f"ECU laptop must be isEnabled=0 in {base_name}")
                    if re.match(r"^cb2079_spinner_(5|6|9|10|11|12)_(sm|std|lg)_(fl|fr|bl|br)$", cn):
                        if int(chk.get("isEnabled", -1)) != 0:
                            raise RuntimeError(f"Spinner {cn} must be isEnabled=0 in {base_name}")
                        f_sp.add(cn)
                    if re.match(r"^cb2079_decal_[1-4]_(sm|md|lg)$", cn):
                        if int(chk.get("isEnabled", -1)) != 0:
                            raise RuntimeError(f"Decal {cn} must be isEnabled=0 in {base_name}")
                        f_dec.add(cn)
                    if re.match(r"^cb2079_wheel_(sm|lg)_(fl|fr|bl|br)$", cn):
                        if int(chk.get("isEnabled", -1)) != 0:
                            raise RuntimeError(f"Scaled wheel {cn} must be isEnabled=0 in {base_name}")
                        f_sw.add(cn)
                    if re.match(r"^cb2079_tire_(sm|lg)_(fl|fr|bl|br)$", cn):
                        if int(chk.get("isEnabled", -1)) != 0:
                            raise RuntimeError(f"Scaled tire {cn} must be isEnabled=0 in {base_name}")
                        f_st.add(cn)
                    if re.match(r"^cb2079_tsw_(thin|thick|knob)_(sm|std|lg)_(fl|fr|bl|br)$", cn):
                        if int(chk.get("isEnabled", -1)) != 0:
                            raise RuntimeError(f"TSW {cn} must be isEnabled=0 in {base_name}")
                        f_tsw.add(cn)
                    if re.match(r"^cb2079_rim_[1-8]_(sm|std|lg)_(fl|fr|bl|br)$", cn):
                        if int(chk.get("isEnabled", -1)) != 0:
                            raise RuntimeError(f"Rim {cn} must be isEnabled=0 in {base_name}")
                        f_rim.add(cn)
                    if cn in expected_lights:
                        if int(chk.get("isEnabled", -1)) != 0 or float(chk.get("intensity", -1.0)) != 0.0 or int(chk.get("emissiveOnly", -1)) != 0 or int(chk.get("turnOnByDefault", -1)) != 0 or chk.get("lightType") != "Default":
                            raise RuntimeError(f"Light guard fail on {base_name}::{cn}")
                        f_lgt.add(cn)
                    if "LightComponent" not in ct and cn.startswith("cb2079_"):
                        if chk.get("LODMode") != "AlwaysVisible" or int(chk.get("forceLODLevel", -1)) != 0 or int(chk.get("autoHideDistance", 0)) < 80:
                            raise RuntimeError(f"LOD guard fail on {base_name}::{cn}")
                    if cn.startswith("cb2079_"):
                        rt_cnames.add(cn)
                if not has_ecu or len(f_lgt) != 6 or len(f_dec) != 12 or len(f_sw) != 8 or len(f_st) != 8 or len(f_tsw) < 12 or len(f_rim) != 32 or len(f_sp) != 24:
                    raise RuntimeError(
                        f"Beater app guard fail on {base_name}: ecu={has_ecu} lgt={len(f_lgt)}/6 dec={len(f_dec)}/12 "
                        f"sw={len(f_sw)}/8 st={len(f_st)}/8 tsw={len(f_tsw)}/12+ rim={len(f_rim)}/32 sp={len(f_sp)}/24"
                    )
                if len(comps) > 181:
                    raise RuntimeError(f"Combined beater budget guard fail on {base_name}: {len(comps)} > 181 (leaves < 52 for AllCars _patch.ent under <= {BUDGET_CEILING}!)")
                # WS1 CR2W Hygiene: assert zero dangling *_shadow parentTransform.Data.bindName AND >= 4 enabled non-empty stock wheels & tires
                app_comp_names = {str((chk.get("name") or {}).get("$value", "")) for chk in chunks}
                enabled_stock_wheels = 0
                enabled_stock_tires = 0
                for chk in chunks:
                    cn = str((chk.get("name") or {}).get("$value", ""))
                    cn_low = cn.lower()
                    pt = chk.get("parentTransform")
                    if isinstance(pt, dict) and isinstance(pt.get("Data"), dict):
                        p_bn = str((pt["Data"].get("bindName") or {}).get("$value", ""))
                        if p_bn and p_bn.endswith("_shadow") and p_bn not in app_comp_names:
                            raise RuntimeError(f"DANGLING_PARENT_TRANSFORM in {base_name}: '{cn}' binds to stripped '{p_bn}'")
                    if not cn_low.startswith("cb2079_") and "tire_flat" not in cn_low and "shadow" not in cn_low:
                        m_dep = str(((chk.get("mesh") or {}).get("DepotPath") or {}).get("$value", ""))
                        is_en = int(chk.get("isEnabled", 1)) if "isEnabled" in chk else 1
                        if is_en != 0 and m_dep.lower().endswith(".mesh"):
                            if re.search(r"wheel_(fl|fr|bl|br|0[1-9])", cn_low):
                                enabled_stock_wheels += 1
                            elif re.search(r"tire_(0[1-9]|fl|fr|bl|br)", cn_low):
                                enabled_stock_tires += 1
                if enabled_stock_wheels < 4 or enabled_stock_tires < 4:
                    raise RuntimeError(
                        f"STOCK_WHEEL_DEFAULT_MISSING in {base_name}: enabledStockWheels={enabled_stock_wheels} enabledStockTires={enabled_stock_tires} (expected >= 4 each)"
                    )
                for bkey in ("maimai", "galena", "hella", "hozuki"):
                    if base_name.startswith(f"cb2079_{bkey}_"):
                        bstem = beater_key_to_stem[bkey]
                        b_deltas = (fitment_data.get("chassis", {}).get(bstem) or {}).get("brakeDeltas") if fitment_data else None
                        sp_ax_mm, sp_rad_mm, sp_checked = compute_spinner_parity_mm(chunks, b_deltas)
                        if b_deltas and sp_checked < 24:
                            raise RuntimeError(f"Beater spinner parity check incomplete on {base_name}: checked={sp_checked}/24")
                        if sp_ax_mm > 0.5 or sp_rad_mm > 0.5:
                            raise RuntimeError(
                                f"Beater spinner SE(3) parity fail on {base_name}: axial={sp_ax_mm:.3f}mm radial={sp_rad_mm:.3f}mm (limit <= 0.5mm)"
                            )
                        entry = beater_audit.setdefault(bkey, {"maxComps": 0, "maxSpinnerAxialMismatchMm": 0.0, "maxSpinnerRadialMismatchMm": 0.0, "spinnerParityPairsChecked": 0})
                        entry["maxComps"] = max(entry["maxComps"], len(comps))
                        entry["maxSpinnerAxialMismatchMm"] = round(max(entry["maxSpinnerAxialMismatchMm"], sp_ax_mm), 4)
                        entry["maxSpinnerRadialMismatchMm"] = round(max(entry["maxSpinnerRadialMismatchMm"], sp_rad_mm), 4)
                        entry["spinnerParityPairsChecked"] = max(entry["spinnerParityPairsChecked"], sp_checked)
                verified += 1
        elif ext == ".ent":
            ent_apps = ro["Data"]["RootChunk"].get("appearances") or []
            exp = ent_expected[base_name]
            if len(ent_apps) != int(exp["Total"]):
                raise RuntimeError(f"Ent appearance count mismatch in {base_name}: {len(ent_apps)} vs {exp['Total']}")
            by_name = {ea["name"]["$value"]: ea for ea in ent_apps}
            if exp.get("IsTrophy"):
                for k, target_app in exp["RedirectMap"].items():
                    ea = by_name.get(k)
                    if ea is None or ea["appearanceName"]["$value"] != target_app or ea["appearanceResource"]["DepotPath"]["$value"] != f"{exp['AppDepotDir']}\\{target_app}.app":
                        raise RuntimeError(f"Trophy ent {base_name} redirect mismatch for '{k}'")
            elif not exp.get("StockApp"):
                if exp["PlayerApp"] not in by_name or "cb2079_ncpd_roadblock_spike" not in by_name:
                    raise RuntimeError(f"Police ent {base_name} missing required appearances")
            else:
                ea = by_name.get(exp["PlayerApp"])
                if ea is None or ea["appearanceName"]["$value"] != exp["StockApp"] or ea["appearanceResource"]["DepotPath"]["$value"] != exp["StockAppDepot"]:
                    raise RuntimeError(f"Beater ent {base_name} player_01 redirect mismatch")
            verified += 1

    if verified != len(expected_depot):
        raise RuntimeError(f"Verified count {verified} != expected {len(expected_depot)}")

    with open(args.cnames_out, "w", encoding="utf-8", newline="\r\n") as fh:
        fh.write("\n".join(sorted(rt_cnames)) + "\n")

    if args.audit_out:
        existing_audit = {}
        if os.path.isfile(args.audit_out):
            try:
                existing_audit = load_json(args.audit_out)
            except Exception:
                existing_audit = {}
        existing_audit["beaters"] = beater_audit
        allcars_prev = existing_audit.get("allCars") or {}
        beater_key_to_stem = {
            "maimai": "v_standard2_makigai_maimai_01_basic_01",
            "galena": "v_standard2_thorton_galena_01__basic_01",
            "hella": "v_standard2_archer_hella__basic_01",
            "hozuki": "v_standard2_mizutani_hozuki__basic_01",
        }
        for bkey, bstem in beater_key_to_stem.items():
            if bkey in beater_audit and bstem in allcars_prev:
                comb = int(beater_audit[bkey]["maxComps"]) + int(allcars_prev[bstem]["patchComps"])
                if comb > BUDGET_CEILING:
                    raise RuntimeError(f"Combined beater budget fail on {bkey}: app({beater_audit[bkey]['maxComps']}) + patch({allcars_prev[bstem]['patchComps']}) = {comb} > {BUDGET_CEILING}")
        write_json(args.audit_out, existing_audit, compact=False)

    print(f"[PY carmods-verify] PASS {verified}/{len(expected_depot)} CR2W files valid, {len(rt_cnames)} CNames manifested.")


def main():
    p = argparse.ArgumentParser(description="Fast Python CR2W JSON emitter & round-trip verifier")
    sub = p.add_subparsers(dest="cmd", required=True)

    p_ae = sub.add_parser("allcars-emit")
    p_ae.add_argument("--manifest", required=True)
    p_ae.add_argument("--fitment", required=True)
    p_ae.add_argument("--json-ent-dir", required=True)
    p_ae.add_argument("--template-app-json", required=True)
    p_ae.add_argument("--patch-json-dir", required=True)
    p_ae.add_argument("--xl-out", required=True)
    p_ae.add_argument("--meta-out", required=True)
    p_ae.set_defaults(func=cmd_allcars_emit)

    p_av = sub.add_parser("allcars-verify")
    p_av.add_argument("--rt-json-dir", required=True)
    p_av.add_argument("--meta-in", required=True)
    p_av.add_argument("--cnames-out", required=True)
    p_av.add_argument("--audit-out", required=True)
    p_av.set_defaults(func=cmd_allcars_verify)

    p_ce = sub.add_parser("carmods-emit")
    p_ce.add_argument("--config", required=True)
    p_ce.add_argument("--out-expected-counts", required=True)
    p_ce.set_defaults(func=cmd_carmods_emit)

    p_cv = sub.add_parser("carmods-verify")
    p_cv.add_argument("--rt-json-dir", required=True)
    p_cv.add_argument("--rt-flat-dir", required=True)
    p_cv.add_argument("--expected-counts", required=True)
    p_cv.add_argument("--expected-depot", required=True)
    p_cv.add_argument("--cnames-out", required=True)
    p_cv.add_argument("--audit-out", default="")
    p_cv.add_argument("--fitment", default="")
    p_cv.set_defaults(func=cmd_carmods_verify)

    args = p.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
