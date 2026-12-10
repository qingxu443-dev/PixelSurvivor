# Implementation Status

Last updated: 2026-12-10

This document records source-level implementation status. A passing static check is not equivalent to an engine or device test.

## Source-level implementation

| Area | Current source status |
|---|---|
| Character and upgrade catalog | 7 characters, 42 branches, 84 candidates present; source inventory audit passes |
| Standard / infinite / challenge modes | Mode separation present; infinite stage escalation and six challenge-specific rule sets implemented (breakout, trial, machine, phase dodge, crimson circulation, flame calamity) |
| Bosses | Frozen warning / execution spec, spatial weakpoints, armor, phase and encounter statistics implemented |
| Elites | Five archetypes with independent behavior loops implemented |
| Events | Scheduled first appearances plus repeat pool; five event state machines implemented |
| Facilities | Altar, shard-cost repair, seal defense and warehouse reward choices implemented |
| Hero unlock | Semmelweis is gated behind the Crimson Circulation trial; `core/hero_unlocks.gd` owns the policy and refuses UI-derived authority |
| Relics / combinations | Uncapped relic inventory, repeatable one-time relic reacquisition after consumption, no-relic chest fallback shield, combination triggers and damage attribution present; further balance testing required |
| Run records | Damage sources, relic contributions, healing sources, shields, control duration and boss metrics recorded |
| Archive / achievements | Encounter and defeat state, skill discovery, lifetime maximum-level achievement and fixed archive navigation present |
| Persistence | Profile schema validation, verified backups, guarded restore and write-failure feedback present |
| Mobile input | Independent touch IDs, safe-area placement, versioned control layout, per-control size adjustment and background pause present |
| UI | Existing custom card / panel UI retained and refined; complete visual QA remains pending |

## Outstanding implementation / verification work

1. Confirm the original target Godot 4 minor version and inspect the project in that editor. CI currently passes headless import, script parsing and main-scene startup on Godot 4.4.1.
2. Scripted headless interactive regressions now cover menu and archive navigation, branch expansion, scrolling-container configuration, settings, touch movement/aim, combat, upgrade selection, pause/resume, relic chest selection, unlimited relic inventory, exhausted-pool 10-second shield fallback and shield → temporary HP → HP damage priority, backup creation/list/cancel, Boss victory, events, facilities and result return. Physical gestures and visual QA remain outstanding.
3. All five event state flows and four facility reward paths now have scripted state-machine coverage. Five elite archetypes are verified to instantiate; their full behavior loops and all three Boss/map combinations still need live play validation.
4. Validate touch layout and safe-area behavior on multiple Android aspect ratios, including focus loss and resume.
5. Scripted mode tests cover survival 20/30-minute boundaries, infinite stage 2/3 transitions, breakout boss trigger, five trial waves and machine timeout. Full-duration standard/infinite runs and challenge balance measurements remain outstanding.
6. Complete Android export configuration only after the original engine version, package ID, SDK, templates and signing requirements are confirmed.

## Known constraints

- The local working environment has no Godot executable; CI installs Godot 4.4.1 for headless validation.
- Original Godot minor version remains unknown.
- Android SDK, export templates and signing keystore are unavailable here.
- No real-device playtest has been performed in this environment.
