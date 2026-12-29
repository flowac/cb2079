"""
Cyberpunk 2079 (Patch 2.51) - Optional Warm Headless Blender Fitment Daemon (300s Idle TTL, File-IPC).

Server mode (run inside headless Blender):
  blender.exe --background --python tools/blender_fitment_daemon.py -- --serve --idle-ttl 300

Client mode (run via Blender's bundled python.exe):
  python.exe tools/blender_fitment_daemon.py --send ping
  python.exe tools/blender_fitment_daemon.py --send audit --stems v_standard2_archer_hella__basic_01
  python.exe tools/blender_fitment_daemon.py --send solve --stems v_standard2_archer_hella__basic_01
  python.exe tools/blender_fitment_daemon.py --send diagnose --stems v_sport2_quadra_type66_nomad__basic_01
  python.exe tools/blender_fitment_daemon.py --send shutdown
"""

import argparse
import glob
import importlib
import json
import os
import sys
import tempfile
import time
import uuid

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
SCRIPTS_DIR = os.path.join(REPO_ROOT, "assets", "car_mods", "blender_scripts")
DEFAULT_IPC_DIR = os.path.join(tempfile.gettempdir(), "cb2079_fitment_daemon")


def atomic_write_json(path, obj):
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    tmp = f"{path}.{os.getpid()}.{uuid.uuid4().hex[:6]}.tmp"
    with open(tmp, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(obj, fh, indent=2)
    os.replace(tmp, path)


class PersistentGlbCache(dict):
    """Dict-compatible GLB cache persisting across importlib.reload() with (mtime_ns, size) invalidation."""

    def __init__(self):
        super().__init__()
        self._stamps = {}

    def __contains__(self, key):
        if not super().__contains__(key):
            return False
        return self._is_fresh(key)

    def _is_fresh(self, path):
        if not os.path.exists(path):
            return False
        st = os.stat(path)
        cur = (st.st_mtime_ns, st.st_size)
        if self._stamps.get(path) != cur:
            super().pop(path, None)
            self._stamps.pop(path, None)
            return False
        return True

    def __getitem__(self, key):
        if not self._is_fresh(key):
            raise KeyError(key)
        return super().__getitem__(key)

    def __setitem__(self, key, value):
        if os.path.exists(key):
            st = os.stat(key)
            self._stamps[key] = (st.st_mtime_ns, st.st_size)
        super().__setitem__(key, value)


def run_server(ipc_dir, idle_ttl):
    import bpy  # noqa: F401 - must run inside Blender
    if SCRIPTS_DIR not in sys.path:
        sys.path.insert(0, SCRIPTS_DIR)

    import _car_mod_common
    import audit_allcars_fitment
    import solve_allcars_fitment

    mesh_cache = PersistentGlbCache()
    tris_cache = PersistentGlbCache()
    solve_allcars_fitment._GLB_MESH_CACHE = mesh_cache
    audit_allcars_fitment._GLB_TRIS_CACHE = tris_cache

    os.makedirs(ipc_dir, exist_ok=True)
    pid_path = os.path.join(ipc_dir, "daemon_status.json")
    started_at = time.time()
    last_activity = started_at
    atomic_write_json(pid_path, {"pid": os.getpid(), "startedAt": started_at, "idleTtl": idle_ttl, "state": "ready"})
    print(f"[DAEMON] Ready (pid={os.getpid()}, ipc={ipc_dir}, idle_ttl={idle_ttl}s)")

    try:
        while True:
            reqs = sorted(glob.glob(os.path.join(ipc_dir, "req_*.json")))
            if not reqs:
                if (time.time() - last_activity) >= idle_ttl:
                    print(f"[DAEMON] Idle TTL ({idle_ttl}s) reached; shutting down cleanly.")
                    break
                time.sleep(0.15)
                continue

            for rp in reqs:
                last_activity = time.time()
                req_id = os.path.basename(rp)[4:-5]
                res_path = os.path.join(ipc_dir, f"res_{req_id}.json")
                try:
                    with open(rp, "r", encoding="utf-8") as fh:
                        req = json.load(fh)
                except Exception as exc:
                    atomic_write_json(res_path, {"ok": False, "error": f"bad request json: {exc}"})
                    try:
                        os.remove(rp)
                    except OSError:
                        pass
                    continue
                try:
                    os.remove(rp)
                except OSError:
                    pass

                action = req.get("action", "")
                t0 = time.perf_counter()
                if action == "ping":
                    atomic_write_json(res_path, {
                        "ok": True, "pid": os.getpid(),
                        "meshCacheSize": len(mesh_cache), "trisCacheSize": len(tris_cache),
                        "elapsedSec": round(time.perf_counter() - t0, 4),
                    })
                    continue
                if action == "shutdown":
                    atomic_write_json(res_path, {"ok": True, "message": "shutting down"})
                    return

                try:
                    # Clean scene without read_factory_settings(); reload modules while preserving persistent GLB caches
                    _car_mod_common.clear_scene()
                    if action == "solve":
                        solve_allcars_fitment = importlib.reload(solve_allcars_fitment)
                        solve_allcars_fitment._GLB_MESH_CACHE = mesh_cache
                        stems_csv = req.get("stems", "")
                        prev_argv = sys.argv
                        try:
                            sys.argv = ["blender", "--"] + (["--stems", stems_csv] if stems_csv else [])
                            solve_allcars_fitment.main()
                        finally:
                            sys.argv = prev_argv
                        atomic_write_json(res_path, {
                            "ok": True, "action": "solve", "stems": stems_csv,
                            "meshCacheSize": len(mesh_cache),
                            "elapsedSec": round(time.perf_counter() - t0, 3),
                        })
                    elif action == "audit":
                        audit_allcars_fitment = importlib.reload(audit_allcars_fitment)
                        audit_allcars_fitment._GLB_TRIS_CACHE = tris_cache
                        stems_csv = req.get("stems", "")
                        extra_args = ["--tier1-only"]
                        if stems_csv:
                            extra_args += ["--stems", stems_csv]
                        if req.get("noCache"):
                            extra_args.append("--no-cache")
                        prev_argv = sys.argv
                        try:
                            sys.argv = ["blender", "--"] + extra_args
                            audit_allcars_fitment.main()
                        finally:
                            sys.argv = prev_argv
                        atomic_write_json(res_path, {
                            "ok": True, "action": "audit", "stems": stems_csv,
                            "trisCacheSize": len(tris_cache),
                            "elapsedSec": round(time.perf_counter() - t0, 3),
                        })
                    elif action == "diagnose":
                        solve_allcars_fitment = importlib.reload(solve_allcars_fitment)
                        audit_allcars_fitment = importlib.reload(audit_allcars_fitment)
                        solve_allcars_fitment._GLB_MESH_CACHE = mesh_cache
                        audit_allcars_fitment._GLB_TRIS_CACHE = tris_cache
                        stems_val = req.get("stems", "")
                        diag_res = solve_allcars_fitment.diagnose_stems(stems_val, audit_mod=audit_allcars_fitment)
                        atomic_write_json(res_path, {
                            "ok": bool(diag_res.get("ok", False)),
                            "action": "diagnose",
                            "stems": diag_res.get("stems", []),
                            "results": diag_res.get("results", {}),
                            "meshCacheSize": len(mesh_cache),
                            "trisCacheSize": len(tris_cache),
                            "elapsedSec": round(time.perf_counter() - t0, 3),
                        })
                    else:
                        atomic_write_json(res_path, {"ok": False, "error": f"Unknown action '{action}'"})
                except SystemExit as se:
                    code = se.code if isinstance(se.code, int) else 1
                    atomic_write_json(res_path, {
                        "ok": (code == 0), "action": action, "exitCode": code,
                        "elapsedSec": round(time.perf_counter() - t0, 3),
                    })
                except Exception as exc:
                    atomic_write_json(res_path, {
                        "ok": False, "action": action, "error": str(exc),
                        "elapsedSec": round(time.perf_counter() - t0, 3),
                    })
    finally:
        try:
            if os.path.exists(pid_path):
                os.remove(pid_path)
        except OSError:
            pass


def run_client(ipc_dir, action, stems, no_cache, timeout_sec):
    os.makedirs(ipc_dir, exist_ok=True)
    req_id = f"{int(time.time())}_{uuid.uuid4().hex[:8]}"
    req_path = os.path.join(ipc_dir, f"req_{req_id}.json")
    res_path = os.path.join(ipc_dir, f"res_{req_id}.json")
    atomic_write_json(req_path, {"id": req_id, "action": action, "stems": stems, "noCache": no_cache})
    deadline = time.time() + timeout_sec
    while time.time() < deadline:
        if os.path.isfile(res_path):
            with open(res_path, "r", encoding="utf-8") as fh:
                res = json.load(fh)
            try:
                os.remove(res_path)
            except OSError:
                pass
            print(json.dumps(res, indent=2))
            sys.exit(0 if res.get("ok") else 1)
        time.sleep(0.1)
    print(json.dumps({"ok": False, "error": f"Timed out waiting {timeout_sec}s for daemon response"}))
    sys.exit(1)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    p = argparse.ArgumentParser(description="Warm headless Blender fitment daemon (300s TTL, file-IPC)")
    p.add_argument("--serve", action="store_true", help="Run daemon loop inside Blender")
    p.add_argument("--send", default="", help="Client action: ping, audit, solve, diagnose, shutdown")
    p.add_argument("--stems", nargs="+", default=[], help="Optional comma- or space-separated stems for audit/solve/diagnose")
    p.add_argument("--no-cache", action="store_true", help="Bypass per-chassis audit cache")
    p.add_argument("--ipc-dir", default=DEFAULT_IPC_DIR, help="File-IPC directory")
    p.add_argument("--idle-ttl", type=float, default=300.0, help="Server idle shutdown TTL in seconds")
    p.add_argument("--timeout", type=float, default=120.0, help="Client wait timeout in seconds")
    args = p.parse_args(argv)

    stems_csv = ",".join(s.strip() for item in args.stems for s in item.split(",") if s.strip())
    if args.serve:
        run_server(args.ipc_dir, args.idle_ttl)
    elif args.send:
        run_client(args.ipc_dir, args.send, stems_csv, args.no_cache, args.timeout)
    else:
        p.print_help()
        sys.exit(2)


if __name__ == "__main__":
    main()
