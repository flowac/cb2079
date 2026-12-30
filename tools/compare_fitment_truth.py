"""
Cyberpunk 2079 (Patch 2.51) - Tier 3 In-Game Fitment Truth Comparator.
Stdlib Python 3 (run via Blender's bundled python.exe):
  python.exe tools/compare_fitment_truth.py --dump <fitment_dump.json|report.json> [--out assets/car_mods/fitment_truth.json]
  python.exe tools/compare_fitment_truth.py --self-test
"""

import argparse
from datetime import datetime, timezone
import json
import math
import os
import sys
import tempfile

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
DEFAULT_FITMENT = os.path.join(REPO_ROOT, "assets", "car_mods", "chassis_fitment_98.json")
DEFAULT_OUT = os.path.join(REPO_ROOT, "assets", "car_mods", "fitment_truth.json")

TOL_POS_MM = 2.0
TOL_ROT_DEG = 0.5


def quat_angle_deg(q1, q2):
    """Smallest angular difference in degrees between two unit quaternions (i, j, k, r)."""
    dot = abs(
        float(q1["i"]) * float(q2["i"])
        + float(q1["j"]) * float(q2["j"])
        + float(q1["k"]) * float(q2["k"])
        + float(q1["r"]) * float(q2["r"])
    )
    dot = min(1.0, max(-1.0, dot))
    return math.degrees(2.0 * math.acos(dot))


def vec_dist_mm(v_dict, expected_xyz):
    dx = float(v_dict["x"]) - float(expected_xyz[0])
    dy = float(v_dict["y"]) - float(expected_xyz[1])
    dz = float(v_dict["z"]) - float(expected_xyz[2])
    return math.sqrt(dx * dx + dy * dy + dz * dz) * 1000.0


def extract_dump_payload(raw):
    if "chassis" in raw and isinstance(raw["chassis"], dict):
        return raw
    if "results" in raw and isinstance(raw["results"], list):
        for r in raw["results"]:
            d = r.get("data") or {}
            if isinstance(d, dict) and "fitmentDump" in d and isinstance(d["fitmentDump"], dict):
                return d["fitmentDump"]
    raise ValueError("Input JSON does not contain a fitmentDump.chassis payload.")


def compare_dump(dump_obj, fitment_db, manifest_db=None, tol_pos_mm=TOL_POS_MM, tol_rot_deg=TOL_ROT_DEG):
    fit_chassis = fitment_db.get("chassis", {})
    man_chassis = (manifest_db or {}).get("chassis", {})
    dumped = dump_obj.get("chassis", {})
    if not dumped:
        return False, ["EMPTY_DUMP: 0 chassis in fitment dump"], {}

    failures = []
    truth_chassis = {}
    identity_q = {"i": 0.0, "j": 0.0, "k": 0.0, "r": 1.0}

    for stem, rec in sorted(dumped.items()):
        cfg = fit_chassis.get(stem)
        if cfg is None:
            failures.append(f"UNKNOWN_CHASSIS: {stem} not in chassis_fitment_98.json")
            continue

        parts = rec.get("parts") or {}
        part_checks = [
            ("cb2079_splitter_2", cfg["splitterPos"], identity_q),
            ("cb2079_spoiler_3", cfg["wingSpoilerPos"], identity_q),
            ("cb2079_spoiler_6", cfg["lipSpoilerPos"], identity_q),
        ]

        part_deltas = {}
        for pname, exp_pos, exp_q in part_checks:
            p_rec = parts.get(pname)
            if not p_rec or not p_rec.get("localPos"):
                continue
            pos_err = vec_dist_mm(p_rec["localPos"], exp_pos)
            rot_err = quat_angle_deg(p_rec["localOri"], exp_q) if p_rec.get("localOri") else 0.0
            part_deltas[pname] = {"posErrMm": round(pos_err, 3), "rotErrDeg": round(rot_err, 3)}
            if pos_err > tol_pos_mm:
                failures.append(f"XFORM_POS_MISMATCH: {stem} {pname} err={pos_err:.2f}mm > {tol_pos_mm:.1f}mm")
            if rot_err > tol_rot_deg:
                failures.append(f"XFORM_ROT_MISMATCH: {stem} {pname} err={rot_err:.2f}deg > {tol_rot_deg:.1f}deg")

        # Compute physics-settled restingGroundZ in Base-local space
        base_z = 0.0
        if stem in man_chassis and man_chassis[stem].get("baseWorld"):
            base_z = float(man_chassis[stem]["baseWorld"][2])
        rig_ground_z = float(cfg["groundZ"])
        ride_h = rec.get("restingRideHeight")
        # In vehicle root space, vehicle root sits at ride_h above pavement -> ground in Base-local is -(ride_h + base_z)
        # Only override groundZ if live raycast returned a plausible resting ride height
        settle_delta_mm = None
        resting_ground_z = rig_ground_z
        if ride_h is not None and -0.5 <= float(ride_h) <= 1.5:
            measured_ground_z = -(float(ride_h) + base_z)
            # Guard against extreme non-flat road slopes (> 15 cm off rig prediction)
            if abs(measured_ground_z - rig_ground_z) <= 0.15:
                resting_ground_z = round(measured_ground_z, 4)
                settle_delta_mm = round((resting_ground_z - rig_ground_z) * 1000.0, 2)
            else:
                settle_delta_mm = round((measured_ground_z - rig_ground_z) * 1000.0, 2)

        # WS1 Tier 3 Stock-Wheel & Flat-Tire Default Gate (when dumped)
        for tag, w_rec in (rec.get("wheels") or {}).items():
            if isinstance(w_rec, dict) and w_rec.get("enabled") is False:
                failures.append(f"STOCK_WHEEL_DISABLED: {stem} {tag} ({w_rec.get('comp')}) enabled=False at default")
        for tag, t_rec in (rec.get("tires") or {}).items():
            if isinstance(t_rec, dict) and t_rec.get("enabled") is False:
                failures.append(f"STOCK_TIRE_DISABLED: {stem} {tag} ({t_rec.get('comp')}) enabled=False at default")
        for fname, f_rec in (rec.get("flatTires") or {}).items():
            if isinstance(f_rec, dict) and f_rec.get("enabled") is True:
                failures.append(f"FLAT_TIRE_ENABLED_AT_DEFAULT: {stem} {fname} enabled=True")

        truth_chassis[stem] = {
            "restingRideHeightM": round(float(ride_h), 4) if ride_h is not None else None,
            "rigGroundZ": round(rig_ground_z, 4),
            "restingGroundZ": round(resting_ground_z, 4),
            "suspensionSettleDeltaMm": settle_delta_mm,
            "partDeltas": part_deltas,
            "wheelsDumped": sorted(list((rec.get("wheels") or {}).keys())),
            "tiresDumped": sorted(list((rec.get("tires") or {}).keys())),
            "flatTiresChecked": len(rec.get("flatTires") or {}),
        }

    truth_payload = {
        "schemaVersion": 1,
        "generatedUtc": datetime.now(timezone.utc).isoformat(),
        "tolerancePosMm": tol_pos_mm,
        "toleranceRotDeg": tol_rot_deg,
        "chassisCount": len(truth_chassis),
        "chassis": truth_chassis,
    }
    return (len(failures) == 0), failures, truth_payload


def run_self_test(fitment_path):
    print("=== [SELF-TEST] compare_fitment_truth.py seeded +5.0mm / +1.5deg mismatch ===")
    with open(fitment_path, "r", encoding="utf-8") as fh:
        fitment_db = json.load(fh)
    stem = "v_standard2_archer_hella__basic_01"
    cfg = fitment_db["chassis"][stem]
    sp = cfg["splitterPos"]
    wing = cfg["wingSpoilerPos"]
    ang_rad = math.radians(1.5)
    bad_q = {"i": math.sin(ang_rad * 0.5), "j": 0.0, "k": 0.0, "r": math.cos(ang_rad * 0.5)}
    seeded_dump = {
        "schemaVersion": 1,
        "chassis": {
            stem: {
                "restingRideHeight": 0.35,
                "parts": {
                    "cb2079_splitter_2": {
                        "enabled": True,
                        "localPos": {"x": sp[0], "y": sp[1], "z": sp[2] + 0.005},  # +5.0 mm mismatch
                        "localOri": {"i": 0.0, "j": 0.0, "k": 0.0, "r": 1.0},
                    },
                    "cb2079_spoiler_3": {
                        "enabled": True,
                        "localPos": {"x": wing[0], "y": wing[1], "z": wing[2]},
                        "localOri": bad_q,  # +1.5 deg mismatch
                    },
                },
                "wheels": {},
            }
        },
    }
    ok, fails, _ = compare_dump(seeded_dump, fitment_db)
    has_pos = any("XFORM_POS_MISMATCH" in f for f in fails)
    has_rot = any("XFORM_ROT_MISMATCH" in f for f in fails)
    for f in fails:
        print(f"  [DETECTED] {f}")
    if (not ok) and has_pos and has_rot:
        print("[SELF_TEST_PASS] Comparator caught both +5.0 mm position and +1.5 deg rotation mismatches (exiting non-zero=2).")
        sys.exit(2)
    print(f"[SELF_TEST_BROKEN] ok={ok} has_pos={has_pos} has_rot={has_rot}")
    sys.exit(3)


def main():
    p = argparse.ArgumentParser(description="Tier 3 In-Game Fitment Truth Comparator")
    p.add_argument("--dump", default="", help="Path to fitment_dump.json or warm/cold report.json")
    p.add_argument("--fitment", default=DEFAULT_FITMENT, help="Path to chassis_fitment_98.json")
    p.add_argument("--manifest", default="", help="Optional path to donors_manifest.json")
    p.add_argument("--out", default=DEFAULT_OUT, help="Output assets/car_mods/fitment_truth.json path")
    p.add_argument("--self-test", action="store_true", help="Run negative self-test with seeded +5mm/+1.5deg mismatch")
    args = p.parse_args()

    if args.self_test:
        run_self_test(args.fitment)

    if not args.dump or not os.path.isfile(args.dump):
        print(f"[ERROR] Missing --dump file: {args.dump}", file=sys.stderr)
        sys.exit(1)

    with open(args.dump, "r", encoding="utf-8-sig") as fh:
        dump_obj = extract_dump_payload(json.load(fh))
    with open(args.fitment, "r", encoding="utf-8") as fh:
        fitment_db = json.load(fh)

    man_path = args.manifest
    if not man_path:
        donors_dir = os.environ.get("CB2079_FITMENT_DONORS_DIR") or os.path.join(tempfile.gettempdir(), "cb2079_fitment_donors")
        cand = os.path.join(donors_dir, "donors_manifest.json")
        if os.path.isfile(cand):
            man_path = cand
    manifest_db = None
    if man_path and os.path.isfile(man_path):
        with open(man_path, "r", encoding="utf-8") as fh:
            manifest_db = json.load(fh)

    ok, fails, truth_payload = compare_dump(dump_obj, fitment_db, manifest_db)
    if not ok:
        print(f"[COMPARE_FAIL] {len(fails)} mismatch(es) beyond {TOL_POS_MM}mm / {TOL_ROT_DEG}deg:")
        for f in fails:
            print(f"  - {f}")
        sys.exit(1)

    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    with open(args.out, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(truth_payload, fh, indent=2)
    print(f"[COMPARE_PASS] Verified {truth_payload['chassisCount']} live chassis within <= {TOL_POS_MM}mm / <= {TOL_ROT_DEG}deg -> wrote {args.out}")


if __name__ == "__main__":
    main()
