# Parametric Blender (`bpy`) Car Mod Generator Scripts

Store reproducible Python (`bpy`) scripts here so any part can be regenerated deterministically against extracted vanilla donor proxies without manual re-sculpting.

Example layout:
- `build_wheel_pack.py` — generates the 4 reusable NFS MW/Carbon rim sets (`wheel_01_te37` .. `wheel_04_turbofan`).
- `build_maimai_aero.py` — measures vanilla MaiMai donor bounds and builds splitters, widebody flares, diffusers, and spoilers.
- `render_turnaround.py` — renders standardized 4-angle turnaround + wheel-clearance close-up PNGs into `assets/car_mods/samples/`.
