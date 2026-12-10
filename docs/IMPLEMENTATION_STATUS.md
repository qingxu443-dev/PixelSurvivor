# 0.9 Implementation Status

Last updated: 2026-12-10

This document records source-level implementation status. A passing static check is not equivalent to an engine or device test.

## Source-level implementation

| Area | Current source status |
|---|---|
| Character and upgrade catalog | 6 characters, 36 branches, 72 candidates present; source inventory audit passes |
| Standard / infinite / challenge modes | Mode separation present; infinite stage escalation and challenge-specific rules implemented |
| Bosses | Frozen warning / execution spec, spatial weakpoints, armor, phase and encounter statistics implemented |
| Elites | Five archetypes with independent behavior loops implemented |
| Events | Scheduled first appearances plus repeat pool; five event state machines implemented |
| Facilities | Altar, shard-cost repair, seal defense and warehouse reward choices implemented |
| Relics / combinations | Relic inventory, replacement, combination triggers and damage attribution present; further balance testing required |
| Run records | Damage sources, relic contributions, healing sources, shields, control duration and boss metrics recorded |
| Archive / achievements | Encounter and defeat state, skill discovery, lifetime maximum-level achievement and fixed archive navigation present |
| Persistence | Profile schema validation, verified backups, guarded restore and write-failure feedback present |
| Mobile input | Independent touch IDs, safe-area placement, versioned control layout, per-control size adjustment and background pause present |
| UI | Existing custom card / panel UI retained and refined; complete visual QA remains pending |

## Outstanding implementation / verification work

1. Confirm the original target Godot 4 minor version and inspect the project in that editor. CI currently passes headless import, script parsing and main-scene startup on Godot 4.4.1.
2. Complete interactive testing of all menu, archive, settings, battle, upgrade, pause, result and backup navigation paths. Headless main-scene startup and 10 gameplay-start scenarios already pass in CI.
3. Verify all 5 elite loops, all 5 event state machines, all 4 facilities, and all 3 bosses in live play.
4. Validate touch layout and safe-area behavior on multiple Android aspect ratios, including focus loss and resume.
5. Run the standard, infinite and challenge balance / duration tests; adjust enemy pressure, event density, boss patterns and upgrade values from measured results.
6. Complete Android export configuration only after the original engine version, package ID, SDK, templates and signing requirements are confirmed.

## Known constraints

- The local working environment has no Godot executable; CI installs Godot 4.4.1 for headless validation.
- Original Godot minor version remains unknown.
- Android SDK, export templates and signing keystore are unavailable here.
- No real-device playtest has been performed in this environment.
