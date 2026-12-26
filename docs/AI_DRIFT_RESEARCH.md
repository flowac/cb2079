# Cyberpunk 2077 (Patch 2.51) — AI Opponent Drift & Fake-Drift Architecture Notes

Research notes comparing approaches for making AI Blacklist rivals visually and physically drift corners in REDengine 2.51 (verified directly against vanilla 2.51 `tools/redmod/scripts/` and `tools/redmod/tweaks/`).

---

## 1. Verified Patch 2.51 Engine Primitives

- **AI Vehicle Commands (`core/ai/aiCommand.script`):**
  - `AIVehicleRacingCommand` (`L316-331`): native race driver used in `sq024` (Claire's street races). Supports `splineRef: NodeRef`, `useKinematic: Bool`, `needDriver: Bool`, and full built-in rubber-banding (`rubberBandingBool`, `rubberBandingTargetRef`, `rubberBandingMinDistance`, `rubberBandingMaxDistance`, `rubberBandingStopAndWait`, `rubberBandingTeleportToCatchUp`, `rubberBandingStayInFront`).
  - `AIVehicleOnSplineCommand` (`L225-246`): similar spline follower with `forcedStartSpeed`, `audioCurvesParam`, and rubber-banding.
  - `AIVehicleDriveToPointAutonomousCommand` (`L280-289`): waypoint-to-waypoint road-navmesh driving (`targetPosition`, `minSpeed`, `maxSpeed`, `clearTrafficOnPath`), no `.streamingsector` spline required, but follows traffic navmesh and brakes aggressively for sharp hairpins.
- **Native Tire Smoke, Skidmarks & Slip Multipliers (`vehicles/fx/vehicles_fx_wheels.tweak`, `vehicles/schema.tweak`):**
  - Dry asphalt tire smoke effect: `base\fx\vehicles\_wheels\_tire_fx\v_skid_smoke_m_01.effect`
  - Wet tire smoke effect: `base\fx\vehicles\_wheels\_tire_fx\v_skid_wet_smoke_m_01.effect`
  - `VehicleWheelDrivingPreset` exposes `frictionMulLateral`, `tireLateralSlipEffectsMul`, and `tireLongitudinalSlipEffectsMul` — raising `tireLateralSlipEffectsMul` (e.g. `2.5–3.5`) amplifies native tire smoke, asphalt skidmark decals, and Wwise tire-screech audio directly in C++ whenever a wheel slips!
  - `VehicleObject.IsSkidding(wheelSlipThreshold: Float) -> Bool` (`vehicles.script:73`) exposes real-time wheel slip state to REDscript.
- **Native Yaw-Angle Spin Guard (`drive_helpers.tweak`):**
  - `RotationLimiter` (`driftFullAngleBegin`, `driftFullAngleEnd`, `driftExceededAngle`, `driftLimit`) natively damps angular velocity past the target slip angle in C++.
- **Rigid-Body Impulse (`core/physics/physicalEvents.script`):**
  - `PhysicalImpulseEvent` (`worldPosition: Vector3`, `worldImpulse: Vector3`, `radius: Float`) applies real PhysX linear/angular impulse at any world point (e.g., applying lateral force at the rear axle `pos - fwd * 1.4m` creates clean yaw torque without flipping the chassis).
- **Entity Transform & Effects:**
  - `TeleportationFacility.Teleport(veh, pos, eulerAngles)` works on `VehicleObject` (note `OnTeleport` cancels player autodrive only).
  - `GameObjectEffectHelper.StartEffectEvent(veh, effectName)` / `BreakEffectLoopEvent(...)` and `GameObject.PlaySoundEvent(veh, soundName)` trigger custom/vanilla VFX and Wwise events on any vehicle entity.

---

## 2. Comparison of Approaches for REDengine 2.51

### Approach A — Visual Mesh Yaw Twist on a Straight-Tracking Physics Car (`IPlacedComponent.SetLocalOrientation`)
**Verdict: NOT recommended in REDengine.**
- A CP2077 `CarObject` is 30–60 separate `entMeshComponent`s (`body_01`, bumpers, doors, glass, lights, wheels, plus custom aero parts) animated by `AnimationControllerComponent` / `vehicle_rig`.
- Calling `SetLocalOrientation()` on `body_01` is either overwritten every frame by the vehicle rig, or twists only the main shell while wheels, doors, glass, lights, and collision hulls remain pointing straight.
- Front wheels will not counter-steer, wheel arches desync from tires, and car-to-car collision hitboxes mismatch the visible body.

---

### Approach B — Pure Pre-Recorded Kinematic Path Playback (`TeleportationFacility.Teleport` + Synthetic/Recorded Slip Angle)
**Verdict: Workable & 100% deterministic (best for Ghost / Pacer mode or zero-AI-spinout guaranteed runs), with manual VFX/SFX work.**
- **How it works:**
  1. Record a real human touge drift run at `20–30 Hz` via the dev CET harness (`t, pos.X/Y/Z, yaw, pitch, roll, slipDeg, speed`), OR interpolate a Catmull-Rom spline through route waypoints and compute synthetic slip `visualYaw = pathTangentYaw + clamp(curvature * K, -36°, +36°)`.
  2. Each tick (`~0.016–0.033s`), advance playback time `t` with smooth rubber-banding (`dtScale = clamp(1.0 + (playerProgress - aiProgress) * k, 0.75, 1.35)`) and call `TeleportationFacility.Teleport(veh, pos, EulerAngles(pitch, roll, visualYaw))`.
- **Pros:**
  - Zero chance of AI hitting walls, stalling in traffic, or spinning out on tight North Oak / Badlands hairpins.
  - Perfect, choreographed NFS Carbon touge drift angles on every single corner.
  - Zero ArchiveXL `.streamingsector` authoring needed (waypoints/recordings live in pure script/JSON data).
- **Cons / Trade-offs:**
  - Pure teleportation does **not** drive PhysX wheel rotation, suspension compression, front-wheel counter-steering, or native asphalt skidmark decals (wheels look static unless driven via a custom rig/anim).
  - Tire smoke & screech must be triggered manually: add rear-wheel `entEffectSpawnerComponent`s referencing `v_skid_smoke_m_01.effect` on the rival `.app` and fire `StartEffectEvent` / `PlaySoundEvent` whenever `abs(slipDeg) > 14°`.
  - Car-to-car contact feels unnatural (immovable brick wall or ghost pass-through unless collision is disabled for a Ghost Pacer).

---

### Approach C — Native `AIVehicleRacingCommand` (`useKinematic = false`) + AI Drift DriveModel + Rear-Axle `PhysicalImpulseEvent` Kicker *(RECOMMENDED — Most Authentic in REDengine)*
**Verdict: Best overall for real physical rivals in Patch 2.51.**
- **How it works (3 layered pieces):**
  1. **Track Spline + Native Race AI:** Author each route's racing line as a `worldSplineNode` inside a non-variant ArchiveXL `.streamingsector` (`variantIndices = @(0)`), and drive the spawned rival car with **`AIVehicleRacingCommand`** (`useKinematic = false`, native rubber-banding enabled).
     - *(Note: Record the spline control points directly by driving each route once with a CET waypoint-recorder helper, then compile to CR2W `.streamingsector` via WolvenKit CLI.)*
  2. **Dedicated AI Drift `VehicleDriveModelData` (TweakXL):** Assign rivals a custom `Cb2079.DriveModel_AI_Drift`:
     - **High front lateral grip** (`frontPreset.frictionMulLateral = 1.25`) so the AI steering controller tracks the spline cleanly without understeering off cliffs.
     - **Tail-happy rear tires** (`backPreset.frictionMulLateral = 0.62..0.72`) + **amplified effects** (`tireLateralSlipEffectsMul = 2.8`, `tireLongitudinalSlipEffectsMul = 2.0`) so modest slides emit thick native tire smoke, twin black skidmarks, and authentic Wwise tire screech automatically.
     - **Strict anti-spin `RotationLimiter`** (`driftFullAngleBegin = 14.0`, `driftFullAngleEnd = 34.0`, `driftExceededAngle = 44.0`, `driftLimit = 0.85`) so C++ angular damping caps the slip angle before the AI can spin out.
  3. **REDscript Corner Drift Kicker (Subtle Fake-Drift Assist):** On our `40ms` driving tick, when an active rival is cornering (`speed > 12 m/s` and spline curvature / angular yaw rate exceeds threshold) and current slip angle `< 28°`:
     - Apply a gentle lateral **`PhysicalImpulseEvent`** at the **rear axle** (`worldPosition = pos - fwd * 1.4m + (0,0,0.35)`) pushing the tail outward into the turn, paired with a small forward carry impulse so speed stays brisk.
     - If `absSlipDeg > 36°`, apply a counter-stabilizing rear-axle impulse to catch the tail cleanly.
- **Pros:**
  - **100% real CP2077 visuals for free:** spinning wheels, **automatic front-wheel counter-steering**, live suspension body roll, native `v_skid_smoke_m_01.effect` billowing from the exact tire contact patches, persistent asphalt skidmarks, dynamic Wwise engine RPM + tire screech, and real door-to-door physics collisions!
  - Works with all existing custom `.app` widebody kits, lights, and camber.
- **Cons / Trade-offs:**
  - Requires authoring 10 `worldSplineNode`s in a small ArchiveXL `.streamingsector` (straightforward with a CET spline-recorder script + WolvenKit CLI, same proven sector pipeline as `cb2076`/`cb2078`).
  - Needs brief empirical tuning of rear-axle kicker force & `frictionMulLateral` so AI never clips guardrails on tight North Oak switchbacks.

---

### Approach D — Zero-Sector Intermediate Step (`AIVehicleDriveToPointAutonomousCommand` + `Cb2079.DriveModel_AI_Drift`)
- Before building ArchiveXL `worldSplineNode` sectors, we can prototype the exact `Cb2079.DriveModel_AI_Drift` + rear-axle `PhysicalImpulseEvent` kicker using `AIVehicleDriveToPointAutonomousCommand` advancing through our existing 6–8 checkpoints per route.
- Good for quick early feel testing, though `AIVehicleRacingCommand` on a recorded `worldSplineNode` (Approach C) is strongly preferred for final touge pacing because autonomous navmesh driving slows down too much on tight hairpins.

---

## 3. Recommended Implementation Roadmap (When Ready to Build)

1. **Step 1 — CET Spline Recorder Tool:** Add a lightweight dev-only recorder in `tools/cet_dev_harness/init.lua` that logs `(X, Y, Z, yaw, speed)` every `8–12m` while driving a route (usable for BOTH Approach C `worldSplineNode` splines and Approach B Ghost replays).
2. **Step 2 — Prototype Approach C on 1 Route (e.g. `#6 Lucy` North Oak Touge or `#10 Rozar` Watson Sprint):**
   - Add `Cb2079.DriveModel_AI_Drift` in TweakXL (`high front grip` + `low rear grip` + `tireLateralSlipEffectsMul = 2.8` + tight `RotationLimiter`).
   - Build a 1-route `worldSplineNode` ArchiveXL `.streamingsector`, spawn the boss's `Vehicle.cb2079_trophy_*` with a driver NPC (`AIVehicleRacingCommand`, `useKinematic = false`, rubber-banding on), and add the `40ms` rear-axle `PhysicalImpulseEvent` corner kicker.
3. **Step 3 — Fallback Option:** If any extreme hairpin proves too narrow for real PhysX AI without grazing walls, Approach B (recorded-path `Teleport` + rear-wheel `v_skid_smoke_m_01.effect` spawners) works cleanly as a per-route fallback or dedicated "Ghost Time-Attack" mode.
