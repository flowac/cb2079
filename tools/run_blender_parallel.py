"""
Cyberpunk 2079 (Patch 2.51) - Parallel Headless Blender Build, Solve & Audit Orchestrator.
Run via Blender's bundled python.exe (under tools/cp_lock.ps1 -LockProfile blender_headless_cpu):
  python.exe tools/run_blender_parallel.py [--stages build,solve,audit] [--workers 8] [--force] [--tier1-only]
"""

import argparse
from concurrent.futures import ProcessPoolExecutor, as_completed
import glob
import hashlib
import json
import os
import shutil
import struct
import subprocess
import sys
import tempfile
import time

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
SCRIPTS_DIR = os.path.join(REPO_ROOT, "assets", "car_mods", "blender_scripts")
CACHE_DIR = os.path.join(REPO_ROOT, "tools", ".fitment_cache")
STAMPS_PATH = os.path.join(CACHE_DIR, "build_stamps.json")


def resolve_blender_exe():
    env_exe = os.environ.get("BLENDER_EXE", "").strip()
    if env_exe and os.path.isfile(env_exe):
        return env_exe
    for cand in sorted(glob.glob(r"C:\Program Files\Blender Foundation\Blender *\blender.exe"), reverse=True):
        if os.path.isfile(cand):
            return cand
    steam = r"C:\Program Files (x86)\Steam\steamapps\common\Blender\blender.exe"
    if os.path.isfile(steam):
        return steam
    found = shutil.which("blender.exe") or shutil.which("blender")
    if found:
        return found
    raise FileNotFoundError("blender.exe not found; set BLENDER_EXE or install Blender.")


def sha256_files(paths):
    h = hashlib.sha256()
    for p in sorted(set(paths)):
        h.update(os.path.basename(p).encode("utf-8"))
        if os.path.isfile(p):
            with open(p, "rb") as fh:
                for chunk in iter(lambda: fh.read(1 << 20), b""):
                    h.update(chunk)
        else:
            h.update(b"<MISSING>")
    return h.hexdigest()


def check_glb_vertex_budget(glb_path, max_verts=58000):
    if not os.path.isfile(glb_path):
        return False, f"missing {os.path.basename(glb_path)}"
    try:
        with open(glb_path, "rb") as fh:
            hdr = fh.read(20)
            if len(hdr) < 20 or hdr[:4] != b"glTF":
                return False, f"invalid glb header {glb_path}"
            chunk_len, chunk_type = struct.unpack("<II", hdr[12:20])
            if chunk_type != 0x4E4F534A:
                return False, f"missing JSON chunk {glb_path}"
            j = json.loads(fh.read(chunk_len).decode("utf-8"))
        accs = j.get("accessors", [])
        for mesh in j.get("meshes", []):
            for prim in mesh.get("primitives", []):
                pos_idx = (prim.get("attributes") or {}).get("POSITION")
                if pos_idx is not None and pos_idx < len(accs):
                    cnt = int(accs[pos_idx].get("count", 0))
                    if cnt >= max_verts:
                        return False, f"{os.path.basename(glb_path)} submesh verts={cnt} >= {max_verts}"
        return True, "ok"
    except Exception as exc:
        return False, f"glb parse err {glb_path}: {exc}"


# Script specs: (script_name, helper_deps, expected_glbs, extra_json_inputs)
WAVE_A = [
    ("build_ecu_laptop.py", [], ["cb2079_ecu_laptop.glb"], []),
    ("build_spike_strip.py", [], ["cb2079_spike_strip.glb"], []),
    ("build_wheels_pack.py", [], ["wheel_01_te37.glb", "wheel_02_mesh.glb", "wheel_03_tuner10.glb", "wheel_04_turbofan.glb"], []),
    ("build_maimai_kits.py", [], ["cb2079_maimai_spoiler_02_gt_wing.glb", "cb2079_maimai_spoiler_01_ducktail.glb", "cb2079_maimai_aero_02_touge_widebody.glb"], []),
    ("build_aero_pack.py", ["_car_mod_common.py"], [f"cb2079_splitter_{i}.glb" for i in range(1, 5)] + [f"cb2079_spoiler_{i}.glb" for i in range(1, 8)], []),
    ("build_galena_kits.py", ["_car_mod_common.py"], ["cb2079_galena_aero_01_rally_flares.glb", "cb2079_galena_spoiler_01_rally_box.glb", "cb2079_galena_spoiler_02_gt_wing.glb"], []),
    ("build_hella_kits.py", ["_car_mod_common.py"], ["cb2079_hella_aero_01_interceptor.glb", "cb2079_hella_aero_03_widebody_muscle.glb", "cb2079_hella_spoiler_01_louvers_lip.glb", "cb2079_hella_spoiler_02_gt_wing.glb"], []),
    ("build_hozuki_kits.py", ["_car_mod_common.py"], ["cb2079_hozuki_aero_02_rocket_widebody.glb", "cb2079_hozuki_spoiler_01_ducktail.glb", "cb2079_hozuki_spoiler_03_chassis_gt.glb"], []),
    ("build_decals_pack.py", ["_car_mod_common.py"], ["cb2079_decal_01_stripes.glb", "cb2079_decal_02_number79.glb", "cb2079_decal_03_cyber_emblem.glb", "cb2079_decal_04_drift_slash.glb"], []),
]

WAVE_B = [
    ("build_spinner_wheels.py", ["_car_mod_common.py"], ["wheel_05_dub_barrel.glb", "wheel_05_dub_spinner.glb", "wheel_06_cyber_barrel.glb", "wheel_06_cyber_spinner.glb"], [os.path.join(REPO_ROOT, "assets", "car_mods", "chassis_fitment_98.json")]),
    ("build_tire_sidewalls_pack.py", ["_car_mod_common.py", "build_wheels_pack.py"], ["wheel_07_steelie.glb", "tire_01_ultrathin.glb", "tire_02_thick.glb", "tire_03_knobby.glb", "tire_01_ultrathin_shadow.glb", "tire_02_thick_shadow.glb", "tire_03_knobby_shadow.glb"], []),
    ("build_aero_styling_pack.py", ["_car_mod_common.py", "build_aero_pack.py", "weld_pbr_helper.py"], ["cb2079_stack_sleeve.glb", "cb2079_stack_wing_1.glb", "cb2079_weld_front.glb", "cb2079_xmas_front_a.glb", "cb2079_xmas_clk_a.glb"], []),
]

WAVE_C = [
    ("build_guardrail_plow_pack.py", ["_car_mod_common.py", "build_aero_pack.py", "build_aero_styling_pack.py", "weld_pbr_helper.py"], ["cb2079_splitter_5.glb", "cb2079_splitter_6.glb", "cb2079_splitter_7.glb", "cb2079_spoiler_8.glb", "cb2079_spoiler_9.glb", "cb2079_stack_wing_5.glb", "cb2079_weld_plow.glb", "cb2079_weld_rail_f.glb", "cb2079_weld_rail_r.glb"], []),
    ("build_hero_shrinkwrap_cords.py", ["_car_mod_common.py", "build_aero_styling_pack.py"], ["cb2079_xmas_cord_generic.glb", "cb2079_xmas_hero_wrap_panam_a.glb", "cb2079_xmas_hero_wrap_panam_b.glb", "cb2079_xmas_hero_wrap_judy_a.glb", "cb2079_xmas_hero_wrap_judy_b.glb", "cb2079_xmas_hero_wrap_hella_a.glb", "cb2079_xmas_hero_wrap_hella_b.glb", "cb2079_xmas_hero_wrap_maimai_a.glb", "cb2079_xmas_hero_wrap_maimai_b.glb"], []),
]


def _run_blender_job(blender_exe, script_path, script_args, env_overrides, tail_lines=20):
    t0 = time.perf_counter()
    env = os.environ.copy()
    env.update(env_overrides)
    cmd = [blender_exe, "--background", "--python-exit-code", "1", "--python", script_path]
    if script_args:
        cmd.append("--")
        cmd.extend(script_args)
    proc = subprocess.run(cmd, cwd=REPO_ROOT, env=env, capture_output=True, text=True)
    dt = time.perf_counter() - t0
    out_lines = proc.stdout.splitlines()
    err_lines = proc.stderr.splitlines()
    if tail_lines is not None and tail_lines > 0:
        out_tail = "\n".join(out_lines[-tail_lines:])
        err_tail = "\n".join(err_lines[-tail_lines:])
    else:
        out_tail = "\n".join(out_lines)
        err_tail = "\n".join(err_lines)
    return {
        "script": os.path.basename(script_path),
        "args": script_args,
        "returncode": proc.returncode,
        "elapsed": dt,
        "stdout_tail": out_tail,
        "stderr_tail": err_tail,
    }


def load_stamps():
    if os.path.isfile(STAMPS_PATH):
        try:
            with open(STAMPS_PATH, "r", encoding="utf-8") as fh:
                return json.load(fh)
        except Exception:
            pass
    return {}


def save_stamps(stamps):
    os.makedirs(CACHE_DIR, exist_ok=True)
    tmp = STAMPS_PATH + ".tmp"
    with open(tmp, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(stamps, fh, indent=2)
    os.replace(tmp, STAMPS_PATH)


def run_build_wave(wave_name, specs, blender_exe, glb_dir, stamps, workers, force, with_renders):
    t_wave = time.perf_counter()
    to_run = []
    skipped = 0
    work_dir = os.environ.get("CB2079_WORK_DIR") or os.path.join(tempfile.gettempdir(), "cb2079_blender_work")
    hero_manifest = os.path.join(os.environ.get("CB2079_HERO_BODIES_DIR") or os.path.join(work_dir, "hero_bodies"), "hero_manifest.json")

    for sname, deps, glbs, extra_in in specs:
        sp = os.path.join(SCRIPTS_DIR, sname)
        in_paths = [sp] + [os.path.join(SCRIPTS_DIR, d) for d in deps] + list(extra_in)
        if sname == "build_hero_shrinkwrap_cords.py" and os.path.isfile(hero_manifest):
            in_paths.append(hero_manifest)
        digest = sha256_files(in_paths) + ("|render" if with_renders else "|norender")

        all_glbs_ok = True
        for g in glbs:
            ok_g, _ = check_glb_vertex_budget(os.path.join(glb_dir, g), 58000)
            if not ok_g:
                all_glbs_ok = False
                break

        if not force and stamps.get(sname) == digest and all_glbs_ok:
            skipped += 1
            continue
        to_run.append((sname, sp, digest, glbs))

    if not to_run:
        print(f"[{wave_name}] All {skipped}/{len(specs)} scripts cached (0.00s).")
        return

    env_ov = {} if with_renders else {"CB2079_SKIP_RENDER": "1"}
    print(f"[{wave_name}] Running {len(to_run)} script(s) in parallel (workers={min(workers, len(to_run))}, skipped={skipped})...")
    failed = []
    with ProcessPoolExecutor(max_workers=min(workers, len(to_run))) as pool:
        futs = {pool.submit(_run_blender_job, blender_exe, sp, [], env_ov): (sname, digest, glbs) for sname, sp, digest, glbs in to_run}
        for fut in as_completed(futs):
            sname, digest, glbs = futs[fut]
            res = fut.result()
            if res["returncode"] != 0:
                failed.append((sname, res))
                print(f"  [FAIL] {sname} (exit={res['returncode']}, {res['elapsed']:.1f}s)")
                if res["stderr_tail"]:
                    print(res["stderr_tail"])
                if res["stdout_tail"]:
                    print(res["stdout_tail"])
            else:
                # Verify vertex budget on expected GLBs
                for g in glbs:
                    ok_g, msg_g = check_glb_vertex_budget(os.path.join(glb_dir, g), 58000)
                    if not ok_g:
                        failed.append((sname, {"returncode": 1, "elapsed": res["elapsed"], "stderr_tail": msg_g, "stdout_tail": ""}))
                        print(f"  [FAIL BUDGET] {sname}: {msg_g}")
                        break
                else:
                    stamps[sname] = digest
                    print(f"  [OK]   {sname:<34s} {res['elapsed']:6.2f}s")
    save_stamps(stamps)
    if failed:
        raise RuntimeError(f"{wave_name} failed on {[f[0] for f in failed]}")
    print(f"[{wave_name}] Completed in {time.perf_counter() - t_wave:.2f}s.")


def run_sharded_solve(blender_exe, workers, stamps, force):
    donors_dir = os.environ.get("CB2079_FITMENT_DONORS_DIR") or os.path.join(tempfile.gettempdir(), "cb2079_fitment_donors")
    manifest_path = os.path.join(donors_dir, "donors_manifest.json")
    solve_script = os.path.join(SCRIPTS_DIR, "solve_allcars_fitment.py")
    out_fitment = os.path.join(REPO_ROOT, "assets", "car_mods", "chassis_fitment_98.json")
    work_dir = os.environ.get("CB2079_WORK_DIR") or os.path.join(tempfile.gettempdir(), "cb2079_blender_work")
    glb_dir = os.path.join(work_dir, "glb")
    solve_deps = [
        solve_script,
        os.path.join(SCRIPTS_DIR, "_car_mod_common.py"),
        manifest_path,
        os.path.join(glb_dir, "cb2079_splitter_2.glb"),
        os.path.join(glb_dir, "cb2079_spoiler_3.glb"),
        os.path.join(glb_dir, "cb2079_spoiler_6.glb"),
        os.path.join(glb_dir, "cb2079_decal_01_stripes.glb"),
    ]
    digest = sha256_files(solve_deps)
    if not force and stamps.get("solve_allcars_fitment.py") == digest and os.path.isfile(out_fitment):
        print("[WAVE SOLVE] solve_allcars_fitment.py unchanged & chassis_fitment_98.json present (0.00s).")
        return

    t0 = time.perf_counter()
    shard_dir = tempfile.mkdtemp(prefix=f"cb2079_solve_shards_{os.getpid()}_")
    try:
        print(f"[WAVE SOLVE] Running {workers}-way sharded solve_allcars_fitment.py...")
        with ProcessPoolExecutor(max_workers=workers) as pool:
            futs = {}
            for k in range(1, workers + 1):
                out_s = os.path.join(shard_dir, f"shard_{k:02d}.json")
                futs[pool.submit(_run_blender_job, blender_exe, solve_script, ["--shard", f"{k}/{workers}", "--out-shard", out_s], {"CB2079_SKIP_RENDER": "1"})] = k
            for fut in as_completed(futs):
                k = futs[fut]
                res = fut.result()
                if res["returncode"] != 0:
                    print(res["stdout_tail"])
                    print(res["stderr_tail"])
                    raise RuntimeError(f"solve shard {k}/{workers} failed (exit={res['returncode']})")
                print(f"  [OK] solve shard {k}/{workers} ({res['elapsed']:.2f}s)")

        res_m = _run_blender_job(blender_exe, solve_script, ["--merge-shards", shard_dir], {"CB2079_SKIP_RENDER": "1"})
        if res_m["returncode"] != 0:
            print(res_m["stdout_tail"])
            print(res_m["stderr_tail"])
            raise RuntimeError(f"solve merge failed (exit={res_m['returncode']})")
        stamps["solve_allcars_fitment.py"] = digest
        save_stamps(stamps)
        print(f"[WAVE SOLVE] Merged {workers} shards in {time.perf_counter() - t0:.2f}s.")
    finally:
        shutil.rmtree(shard_dir, ignore_errors=True)


def run_sharded_audit(blender_exe, workers, tier1_only, force_render, no_cache, ignore_truth):
    t0 = time.perf_counter()
    audit_script = os.path.join(SCRIPTS_DIR, "audit_allcars_fitment.py")
    shard_dir = tempfile.mkdtemp(prefix=f"cb2079_audit_shards_{os.getpid()}_")
    try:
        print(f"[WAVE AUDIT] Running {workers}-way sharded audit_allcars_fitment.py (tier1_only={tier1_only}, no_cache={no_cache})...")
        common_flags = []
        if no_cache:
            common_flags.append("--no-cache")
        if ignore_truth:
            common_flags.append("--ignore-truth")
        failed_shards = []
        with ProcessPoolExecutor(max_workers=workers) as pool:
            futs = {}
            for k in range(1, workers + 1):
                out_s = os.path.join(shard_dir, f"audit_{k:02d}.json")
                sargs = ["--shard", f"{k}/{workers}", "--out-shard", out_s, "--tier1-only"] + common_flags
                futs[pool.submit(_run_blender_job, blender_exe, audit_script, sargs, {"CB2079_SKIP_RENDER": "1"})] = k
            for fut in as_completed(futs):
                k = futs[fut]
                res = fut.result()
                if res["returncode"] != 0:
                    failed_shards.append((k, res))
                    print(f"  [SHARD_CRASH] audit shard {k}/{workers} exited {res['returncode']} ({res['elapsed']:.2f}s)")
                else:
                    print(f"  [OK] audit shard {k}/{workers} ({res['elapsed']:.2f}s)")

        shard_jsons = sorted(glob.glob(os.path.join(shard_dir, "*.json")))
        res_m = None
        if shard_jsons:
            merge_args = ["--merge-shards", shard_dir] + common_flags
            if tier1_only:
                merge_args.append("--tier1-only")
            if force_render:
                merge_args.append("--force-render")
            res_m = _run_blender_job(blender_exe, audit_script, merge_args, {}, tail_lines=80)
            if res_m["stdout_tail"]:
                print(res_m["stdout_tail"])
            if res_m["returncode"] != 0 and res_m["stderr_tail"]:
                print(res_m["stderr_tail"])

        if failed_shards:
            for k, res in sorted(failed_shards, key=lambda item: item[0]):
                print(f"[SHARD_CRASH] Missing/failed shard {k}/{workers} (exit={res['returncode']}, {res['elapsed']:.2f}s):")
                if res.get("stderr_tail"):
                    print(res["stderr_tail"])
                elif res.get("stdout_tail"):
                    print(res["stdout_tail"])

        if failed_shards:
            failed_ids = [f"{k}/{workers}" for k, _ in sorted(failed_shards, key=lambda item: item[0])]
            merge_note = "merge skipped (0 shard JSONs)" if res_m is None else f"merge exit={res_m['returncode']}"
            raise RuntimeError(f"audit shard(s) crashed: {failed_ids} ({merge_note})")
        if res_m is None:
            raise RuntimeError("audit produced no shard JSON files")
        if res_m["returncode"] != 0:
            raise RuntimeError(f"audit merge failed (exit={res_m['returncode']})")
        print(f"[WAVE AUDIT] Completed {workers}-shard audit + merge in {time.perf_counter() - t0:.2f}s.")
    finally:
        shutil.rmtree(shard_dir, ignore_errors=True)


def main():
    p = argparse.ArgumentParser(description="Parallel headless Blender orchestrator for Cyberpunk 2079")
    p.add_argument("--stages", default="all", help="Comma-separated stages: all, build, solve, audit")
    p.add_argument("--workers", type=int, default=8, help="Max parallel Blender workers (default 8)")
    p.add_argument("--force", action="store_true", help="Ignore build/solve SHA-256 stamps")
    p.add_argument("--with-renders", action="store_true", help="Allow build_*.py studio renders (default skips renders)")
    p.add_argument("--tier1-only", action="store_true", help="Run numeric Tier 1 audit only (0 contact-sheet images)")
    p.add_argument("--force-render", action="store_true", help="Force Tier 2 contact-sheet re-render")
    p.add_argument("--no-cache", action="store_true", help="Bypass per-chassis Tier 1 SHA-256 audit cache")
    p.add_argument("--ignore-truth", action="store_true", help="Ignore fitment_truth.json in Tier 1 audit")
    args = p.parse_args()

    t_all = time.perf_counter()
    blender_exe = resolve_blender_exe()
    work_dir = os.environ.get("CB2079_WORK_DIR") or os.path.join(tempfile.gettempdir(), "cb2079_blender_work")
    glb_dir = os.path.join(work_dir, "glb")
    os.makedirs(glb_dir, exist_ok=True)
    stamps = load_stamps()

    stages = {s.strip().lower() for s in args.stages.split(",") if s.strip()}
    do_all = "all" in stages

    print(f"=== run_blender_parallel.py (workers={args.workers}, stages={sorted(stages)}, blender={blender_exe}) ===")
    if do_all or "build" in stages:
        run_build_wave("WAVE A", WAVE_A, blender_exe, glb_dir, stamps, args.workers, args.force, args.with_renders)
    if do_all or "solve" in stages:
        run_sharded_solve(blender_exe, args.workers, stamps, args.force)
    if do_all or "build" in stages:
        run_build_wave("WAVE B", WAVE_B, blender_exe, glb_dir, stamps, args.workers, args.force, args.with_renders)
        run_build_wave("WAVE C", WAVE_C, blender_exe, glb_dir, stamps, args.workers, args.force, args.with_renders)
    if do_all or "audit" in stages:
        run_sharded_audit(blender_exe, args.workers, args.tier1_only, args.force_render, args.no_cache, args.ignore_truth)

    print(f"=== [PASS] run_blender_parallel.py finished in {time.perf_counter() - t_all:.2f}s ===")


if __name__ == "__main__":
    main()
