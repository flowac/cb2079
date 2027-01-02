# Cyberpunk 2079 — NFS Most Wanted / Carbon Edition Design & Engine Plan

## 1. Premise & Core Loop

- **Setting (2079):** Night City outlawed ammunition and the city ran dry. Firearms are dead iron—only blades, fists, chrome, netrunning, and horsepower remain.
- **Corporate Proxy Warfare:** Megacorps and street crews now settle turf wars, debts, and boardroom feuds on asphalt via **Grip Runs** (high-speed city sprints / circuits) and **Touge Drifts** (North Oak / Badlands canyon descents & switchbacks).
- **High-Stakes Progression:** Climb the 10-racer **Blacklist** from **`#10 Rozar` -> `#1 Yorinobu Arasaka`** (see [bio/README.md](../bio/README.md)) while managing **permanent vehicle loss** if your car is destroyed, submerged, or impounded by NCPD.

---

## 2. Recreating NFS Carbon Drift Mode Handling (Patch 2.51 Engine Analysis)

NFS Carbon's iconic Drift Mode feels different from normal racing because the car:
1. Breaks rear traction effortlessly on turn-in or handbrake tap at **high speed** (not just low-speed donuts),
2. **Auto-stabilizes at massive slip angles (`30°–60°`)** without spinning out (yaw ceiling),
3. **Maintains forward drive while sliding sideways** instead of stalling out from tire scrub, and
4. **Snaps cleanly left-to-right** on downhill switchbacks with a wide, dynamic drift camera.

Patch 2.51's `tools/redmod/tweaks/base/gameplay/static_data/database/vehicles/` exposes **exact physics levers** to achieve this natively (drift physics itself requires only TweakXL + REDscript; *note: at the full-mod level, the earlier "zero extra runtime deps" stance was superseded in Milestone 0 by pinned **`Codeware 1.23.1`** + **`Audioware 1.12.3`** for 3D spatial custom vehicle horns — still with zero REDmod and zero `-modded`, see `AGENTS.md` §2 & `docs/ARCHITECTURE.md`*):

### Layer A — TweakXL Physics Preset (`VehicleDriveModelData` + `DriveHelper`s)

| Patch 2.51 TweakDB Record / Field | Vanilla Sport Value | Carbon Drift Target | Effect |
| :--- | :--- | :--- | :--- |
| **`RotationLimiter`** (`driftLimit`, `driftFullAngleBegin/End`, `driftExceededAngle`, `smoothingTime`) | `driftLimit = 1.8`, `20° / 40° / 60°`, `smoothingTime = 0.2` | `driftLimit = 0.95–1.25`, `18° / 52° / 68°`, `smoothingTime = 0.04–0.06` | Creates Carbon's **anti-spinout angle lock**: once the tail swings out to `35°–55°`, REDengine smoothly clamps further yaw velocity so players can hold deep slides without looping out. |
| **`RearWheelsFrictionModifier`** (`maxSpeed`, `minLatSlipRatio`, `minLatFrictionCoef`, `minLongFrictionCoef`) | `maxSpeed = 14.0 m/s` (~31 mph!), `minLat = 0.80`, `minLong = 0.90` | `maxSpeed = 50.0 m/s` (~112 mph), `minLatSlipRatio = 0.14`, `minLat = 0.44–0.52`, `minLong = 0.78–0.85` | **Biggest vanilla bottleneck:** vanilla rear-slip modification cuts off at 31 mph. Extending `maxSpeed` to `50 m/s` lets cars sustain canyon-speed drifts while keeping forward drive (`minLong > minLat`). |
| **`VehicleWheelDrivingPreset`** (Front vs. Rear `frictionMulLateral`, `swaybarStiffness`) | Front `0.90` / Rear `0.91` | Front `1.04–1.08` / Rear `0.72–0.80`, stiffer rear swaybar | Sharp front-end bite with predictable, progressive rear breakaway—nose points where you steer while the tail sweeps wide. |
| **`VehicleDriveModelData` Steering & Inertia** (`maxWheelTurnDeg`, `wheelTurnMaxAdd/SubPerSecond`, `turnUpdateMaxSpeedTurnMul`, `momentOfInertia.Z`) | `maxWheelTurnDeg = 50°`, `Add/Sub = 85/125`, `MaxSpeedTurnMul = 0.23–0.30` | `maxWheelTurnDeg = 58°–62°`, `Add/Sub = 140/185`, `MaxSpeedTurnMul = 0.42–0.48`, `momentOfInertia.Z * 0.80` | Deep drift counter-steer lock and snappy left-right flick transitions across touge S-curves. |
| **`HandbrakeFrictionModifier`** (`rearWheelsLatFrictionCoef`, `blendOutTime`, `postHandbrakeTractionBoost`) | `Lat = 0.70–0.80`, `blendOut = 0.5–0.6s`, `Boost = 2.0–3.0` | `Lat = 0.45–0.55`, `blendOut = 0.9–1.1s`, `Boost = 1.1` | Quick tap initiates a long, fluid Carbon slide without snapping violently back to grip or killing speed. |
| **`VehicleBurnOut`** (`maxSpeedToInitiateBurnOut`, `lateralForceMaxAcceleration`, `burnOutGripBonus`) | `maxSpeed = 17–24 m/s`, `latAccel = 0.45–0.62` | `maxSpeed = 34–38 m/s`, `latAccel = 0.85–1.0`, `burnOutGripBonus = 9.0–10.5` | Preserves Carbon's signature "sliding forward on a cushion of torque" acceleration out of hairpins. |
| **`VehicleTPPCameraParams`** (`drivingDirectionCompensationAngle`, `SpeedCoef`, `fov`) | `Angle = 100°`, `SpeedCoef = 1.0`, `fov = 69°` | `Angle = 120°`, `SpeedCoef = 0.65`, `fov = 76°` | Swings the chase camera dynamically behind the drifting rear quarter panel like Carbon's canyon camera. |

*(Reference vanilla donor: `Vehicle.v_sport2_quadra_type66_nomad_kb` — the 845 HP Ken Block Hoonicorn tribute already in Patch 2.51 — is the closest stock baseline to study and push further.)*

### Layer B — Live REDscript Drift-Assist & Scoring Overlay (`VehicleObject`)

Because REDengine binds `VehicleDriveModelData` at vehicle spawn time (immutable per live physics body without respawning a separate Grip vs. Drift variant), we combine **Dual-Spec TweakXL vehicles** (Grip Spec vs. Drift Spec garage/event cars, plus Carbon's 3 class identities: **Tuner / Muscle / Exotic**) with a **live REDscript physics & HUD overlay** during Touge Drift runs (or an active Drift Mode toggle):

- **Verified Patch 2.51 `VehicleObject` APIs** (`vehicles.script`):
  - `GetLinearVelocity()`, `GetWorldForward()`, `GetWorldRight()`, `GetCurrentSpeed()`, `GetTotalMass()`, `IsSkidding(threshold)`, and **`AddCollisionForce(force: Vector4)`**.
- **Drift Assist Tick (`~0.033s–0.05s`):**
  - Compute exact slip angle `beta = atan2(dot(vel, right), dot(vel, forward))`.
  - When drifting cleanly (`speed > 10 m/s` and `15° <= |beta| <= 62°`), apply a subtle mass-scaled forward `AddCollisionForce` boost along the velocity/heading blend to offset lateral scrub—recreating Carbon's effortless long-corner carry speed.
  - When `|beta| > 62°`, apply gentle counter-yaw/stabilization damping to rescue near-spinouts.
  - **Carbon Drift Scoring HUD** (mounted on `BaseSubtitlesGameController` full-screen HUD root): live points per second scaled by `speed * sin(|beta|) * proximity_to_guardrail`, `1x–10x` chain multiplier, instant combo bank on straighten, and combo wipe on hard wall slam (`VehicleObject.OnHit`).

---

## 3. Permanent Car Loss (Blown Up, Submerged, or Impounded)

Patch 2.51's `VehicleSystem` (`vehicleSystem.script`) and `VehicleComponent` (`vehicleComponent.script`) support true permanent vehicle loss cleanly:

### 3.1 Blown Up or Submerged
- Wrap `VehicleComponent.OnDeath(evt: gameDeathEvent)` and `VehicleComponent.OnVehicleWaterEvent(evt: VehicleWaterEvent)`.
- When `GetVehicle().IsPlayerVehicle()` is true:
  1. Latch a permanent `QuestsSystem` fact for that vehicle slot (`cb2079_car_lost_<id> = 1`, zero `persistent let`).
  2. Revoke garage ownership via `VehicleSystem.EnablePlayerVehicle(recordName, false, false)` (or `UnregisterPlayerVehicle(garageId)`), permanently removing it from the `V` / `DPAD_RIGHT` summon roster.
  3. Enforce revocation on `OnRestored()` and Autofixer (`VehicleShopGameController`) so **unique Blacklist pink-slip trophies** stay permanently lost if totaled (standard dealership chassis can either stay permanently lost or require full-price replacement).

### 3.2 NCPD Impound ("BUSTED" — Most Wanted Pursuit Mechanic)
- Patch 2.51 has no native arrest/bust state—NCPD normally shoots to kill.
- **2079 Busted / Impound Rule (Pure REDscript):**
  - Whenever `PreventionSystem` heat `>= 1` and V is driving a registered player vehicle:
    - If V's speed drops `< 3.0 m/s` (boxed in, crashed, or hit by an NCPD `Emergency Brake` quickhack) with `>= 1` NCPD unit/cruiser within `10.0m` for **5.0 continuous seconds** (shown via a live red/blue **"BUSTED"** HUD bar), OR if V is downed by NCPD melee while fleeing in that vehicle:
    - Trigger **BUSTED**: screen fade, clear wanted stars, **permanently revoke** the vehicle (`cb2079_car_impounded_<id> = 1` + `EnablePlayerVehicle(..., false, true)`), deduct an impound fine, and release V on foot outside an NCPD precinct.
- **Anti-Softlock Safety Valve:**
  - If V loses their **last** owned car, never softlock the campaign: allow V to earn eddies via **melee pit-bouts / street brawls / courier jobs** (or claim a rusted, low-tier loaner beater with terrible stats) to buy back into an entry-level Autofixer chassis. Unregistered stolen street cars can be driven in free-roam/escapes, but official Blacklist races require a registered garage car (putting your real ride on the line!).

---

## 4. Melee-Only / Ammo-Dry Night City — Gameplay Impact Analysis

Outlawing ammo across Night City transforms Cyberpunk 2077 from a looter-shooter into a **street-racing + close-quarters brawler + cyber-warfare** game. Every major system is affected:

### 4.1 Engine Enforcement (Truly Zero Ammo)
- **Player Inventory:** Strip all `Ammo.HandgunAmmo`, `Ammo.RifleAmmo`, `Ammo.ShotgunAmmo`, `Ammo.SniperRifleAmmo`, and `Ammo.Special` via `TransactionSystem.RemoveItem` on load, loot pickup, and vendor exit; remove ammo stock from vendors and loot tables via TweakXL.
- **Vehicle-Mounted Guns:** Clear `Vehicle_Record.weapons` arrays via TweakXL so Nomad/Militech weaponized cars cannot circumvent the ammo ban.
- **NPC Loadouts:** Override/swap ranged NPC weapons to melee archetypes (katanas, Mantis Blades, Gorilla Arms, stun batons, hammers, knives, chainswords) via TweakXL equipment groups + main-thread marshaled `NPCPuppet.OnGameAttached` sanitization (global-namespace `ScriptableSystemRequest`).
- **Player Firearms & Thrown Weapons:** Guns stay dry (`0/0` mag, click empty / melee bash only); **throwing knives & axes** become the sole physical short-range projectile option.

### 4.2 How Gameplay Changes (and How to Balance It)

| System | Impact of Zero Ammo | Design Adjustment Needed |
| :--- | :--- | :--- |
| **Police Chases (Huge Win!)** | Without bullets, NCPD cruisers can't shred your tires from 60m away. Pursuits become **pure NFS Most Wanted**: PIT maneuvers, rolling roadblocks, Rhino/Militech rams, and swarming melee officers trying to pin your car for a 5-second **BUSTED** impound. | Tune NCPD pursuit aggression, give high-heat (Heat 3–5) interceptors **Netrunner `Emergency Brake` hacks** (with a counterplay ICE window), and add heavy melee MaxTac Mantis Blade squads on foot. |
| **On-Foot Combat** | Gunfights turn into *The Raid* / *Sleeping Dogs* alley brawls. Parrying, blocking, dashing, stamina, and positioning dominate. | Bullet-deflect perks lose value; reward **melee parries, finishers, and takedowns** with stamina/health recovery and street-rep payouts. |
| **Cyberware Meta (Sandevistan / Berserk)** | Without enemy snipers or suppression fire, Sandevistan and Berserk can trivialize on-foot fights. | Equip rival Blacklist crews, Tyger/Arasaka guards, and NCPD squads with **Kerenzikov, Sandevistan, Gorilla Arms, and stagger resistance** so melee fights stay tense and dangerous. |
| **Netrunning (The Last Ranged Weapon)** | Quickhacks become the **only true ranged threat** left in Night City—both on foot and in vehicles (`Emergency Brake`, `Floor It`, `Self-Destruct`). | **Critical balance rule with Permanent Car Loss:** Never allow an enemy NPC to 1-tap V's prized car with an instant `Self-Destruct` quickhack. Cap enemy vehicle `Self-Destruct` uploads to heavy engine damage / fire warning with a visible trace bar so V always has skill-based counterplay (break LOS, counter-hack, or outrun trace). |
| **Economy & Loot Loop** | Players can no longer farm hundreds of dropped firearms and ammo stacks for cash. | Make **Blacklist wagers, corporate grip/touge proxy contracts, melee fight clubs, and pink-slip trophies** the core eddie economy—and price car repairs meaningfully so reckless driving threatens your bankroll or your chassis. |
| **Verticality / Turrets / Drones** | Vanilla security turrets, snipers on roofs, and flying combat drones assume player firearms exist. | Disable or de-ammo world ballistic turrets/drones (convert drones to EMP/scanner spotters that raise NCPD Heat instead of shooting bullets), keeping stealth, parkour, thrown knives, and Quickhacks viable. |
