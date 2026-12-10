# PixelSurvivor 0.9 — Test Report

Last updated: 2026-12-10

## Static checks executed

| Check | Result | Scope |
|---|---:|---|
| `python tests/source_audit.py` | PASS | Content inventory and required role / branch / upgrade counts |
| `python tests/regression_audit.py` | PASS | 128 source-level regression assertions covering modes, events, facilities, bosses, elites, records, saves, touch layout and UI navigation |
| `python tests/gdscript_sanity.py` | PASS | Lightweight lexical / structural checks across project GDScript files |
| `git diff --check` | PASS | Whitespace and patch integrity |

## Implemented and statically checked in this recovery pass

- Boss attack telegraphs and projectiles share a frozen attack specification and unique attack IDs.
- Boss weakpoints have independent health pools and spatial collision paths for projectiles, beams, area attacks, melee and dash attacks. Boss body armor reduces damage by 35% while any weakpoint remains; surviving weakpoint count reduces the density of the next attack.
- Boss phase duration, weakpoint break times, attack instances that hit the player and boss defeat time are recorded.
- Five elite archetypes have distinct behavior loops: guardian shield pool, hunter lock/dash/recovery, devourer crystal consumption and 70% return on death, mirror direction-copy counterattack, and disruptor warning/hazard zone.
- Infinite mode advances every five minutes, increases enemy weights and elite probability, and calls elite reinforcements without introducing an automatic boss clear.
- First-appearance event schedule and event state machines cover drop, storm, seal, bounty and rift fracture. Facilities cover altar, shard-cost repair, timed seal defense, and warehouse supply / experience / guarded chest choices.
- Damage, HP loss, temporary shield gained / absorbed / expired / overflow / remaining, control duration, skill and relic source contributions, and boss-specific metrics are stored in run records.
- Lifetime maximum-level achievement logic, retry wording, save-write feedback, record-write feedback, Android focus-loss pause, safe-area touch placement and versioned multi-control touch layout are implemented.

## Not yet verified

- Godot editor parse and resource import.
- Main scene boot and full interactive runtime.
- 15–30 minute standard run, 45–60 minute infinite run and all challenge modes.
- Boss telegraph / projectile parity under live frame timing and touch input.
- Save corruption / power-loss fault injection on an actual device.
- Android export, installation, lifecycle and device safe-area behavior.
- Performance, memory and balance under a real Android workload.

The current environment does not have a Godot executable, Android SDK, export templates or a signing keystore. Static checks must not be described as runtime or device tests.
