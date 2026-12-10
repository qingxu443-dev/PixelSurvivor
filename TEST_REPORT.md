# PixelSurvivor 0.9 — Test Report

Last updated: 2026-12-10

## Static checks executed

| Check | Result | Scope |
|---|---:|---|
| `python tests/source_audit.py` | PASS | Content inventory and required role / branch / upgrade counts |
| `python tests/regression_audit.py` | PASS | 128 source-level regression assertions covering modes, events, facilities, bosses, elites, records, saves, touch layout and UI navigation |
| `python tests/gdscript_sanity.py` | PASS | Lightweight lexical / structural checks across project GDScript files |
| `git diff --check` | PASS | Whitespace and patch integrity |
| Godot 4.4.1 headless editor import / script parse | PASS | Project import and GDScript parsing; no `SCRIPT ERROR` / `ERROR` output |
| Godot 4.4.1 headless main-scene boot | PASS | `main.tscn` starts for a 3-second smoke test without engine errors |
| Godot gameplay start smoke | PASS | 10 scenarios across six heroes, infinite mode and three challenge templates; run clock advances and enemies spawn without engine errors |
| Godot interactive regression | PASS | Actual UI button signals, navigation, archives, scrolling configuration, touch movement/aim, combat, upgrades, pause, relic chest, backup creation/list/cancel, boss victory, events and facility rewards |
| Godot mode regression | PASS | Infinite stage transitions, survival 20/30-minute boundaries, breakout boss trigger, five trial waves and machine-challenge timeout |
| `godot --headless --script res://tests/content_audit.gd` | PASS | Engine-level catalog / save-default audit prints `CONTENT AUDIT PASS` |

## Implemented and statically checked in this recovery pass

- Boss attack telegraphs and projectiles share a frozen attack specification and unique attack IDs.
- Boss weakpoints have independent health pools and spatial collision paths for projectiles, beams, area attacks, melee and dash attacks. Boss body armor reduces damage by 35% while any weakpoint remains; surviving weakpoint count reduces the density of the next attack.
- Boss phase duration, weakpoint break times, attack instances that hit the player and boss defeat time are recorded.
- Five elite archetypes have distinct behavior loops: guardian shield pool, hunter lock/dash/recovery, devourer crystal consumption and 70% return on death, mirror direction-copy counterattack, and disruptor warning/hazard zone.
- Infinite mode advances every five minutes, increases enemy weights and elite probability, and calls elite reinforcements without introducing an automatic boss clear.
- First-appearance event schedule and event state machines cover drop, storm, seal, bounty and rift fracture. Facilities cover altar, shard-cost repair, timed seal defense, and warehouse supply / experience / guarded chest choices.
- Damage, HP loss, temporary shield gained / absorbed / expired / overflow / remaining, control duration, skill and relic source contributions, and boss-specific metrics are stored in run records.
- Save writes now validate the exact temporary file bytes and parsed schema; automated regression confirms new profile creation, verified manual backup, backup listing and safe cancellation of restore.
- Lifetime maximum-level achievement logic, retry wording, save-write feedback, record-write feedback, Android focus-loss pause, safe-area touch placement and versioned multi-control touch layout are implemented.
- Engine validation exposed and fixed missing gameplay state declarations, an invalid anchor damage reference, duplicate damage-source dictionary keys, weak type inference, and three over-width phase sprite rows. Per-run attack-cycle and slash-trail state is now reset.

## Not yet verified

- Compatibility with the original intended Godot 4 minor version and manual editor inspection.
- Full interactive runtime and manual UI navigation.
- 15–30 minute standard run, 45–60 minute infinite run and all challenge modes.
- Boss telegraph / projectile parity under live frame timing and touch input.
- Save corruption / power-loss fault injection on an actual device.
- Android export, installation, lifecycle and device safe-area behavior.
- Performance, memory and balance under a real Android workload.

The CI runner installs Godot 4.4.1 for headless import and startup checks. The working environment still lacks an Android SDK, export templates and signing keystore. Headless startup is not a substitute for interactive playtesting or device validation.
