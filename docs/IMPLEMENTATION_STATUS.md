# Implementation Status

Last updated: 2026-12-11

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

1. Confirm the original target Godot 4 minor version and inspect the project in that editor. CI now runs headless import, script parsing, main-scene startup, 17 Godot suites plus the theme-audit probe and 5 static audits on **Godot 4.7.2**; GitHub Actions [#325](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48704425032) is green (28/28 steps) at `dev/1.0` `422bfae` (the CI gate baseline; later doc-only commits kept it green). The Godot version was aligned to 4.7.2 in 1.1 — the old "4.4.1" CI note is obsolete.
2. Scripted headless interactive regressions now cover menu and archive navigation, branch expansion, scrolling-container configuration, settings, touch movement/aim, combat, upgrade selection, pause/resume, relic chest selection, unlimited relic inventory, exhausted-pool 10-second shield fallback and shield → temporary HP → HP damage priority, backup creation/list/cancel, Boss victory, events, facilities and result return. Physical gestures and visual QA remain outstanding.
3. All five event state flows and four facility reward paths now have scripted state-machine coverage. Five elite archetypes are verified to instantiate; their full behavior loops and all three Boss/map combinations still need live play validation.
4. Validate touch layout and safe-area behavior on multiple Android aspect ratios, including focus loss and resume.
5. Scripted mode tests cover survival 20/30-minute boundaries, infinite stage 2/3 transitions, breakout boss trigger, five trial waves and machine timeout. Full-duration standard/infinite runs and challenge balance measurements remain outstanding.
6. Complete Android export configuration only after the original engine version, package ID, SDK, templates and signing requirements are confirmed.

## Verification environment (updated 2026-12-11)

- Godot **4.7.2.stable** is available both locally and in CI; both were aligned in 1.1. CI installs 4.7.2 via `chickensoft-games/setup-godot` and runs the full gate on it. The prior note ("no Godot executable locally; CI uses 4.4.1") is obsolete.
- CI gate: `dev/0.9` and `dev/1.0` pushes touching gd/py/tscn/tres/import/png/ogg/wav, `project.godot`, `assets/`, `addons/`, `systems/`, `data/`, `core/`, `challenges/`, `docs/`; 28 steps = 17 Godot suites + theme-audit probe + 5 static audits. Latest green run: [#325](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48704425032) @ `422bfae` (28/28 success). The remaining 10 suites run locally only. See [TEST_REPORT.md](../TEST_REPORT.md) for the two coverage tiers.
- First headless import of a fresh checkout emits transient `.ctex` errors (tracked `.import` files, untracked import cache); the workflow now warms the cache first and uses `tests/ci_strict_grep.sh` to filter Godot's harmless shutdown noise while still failing on real errors.

## Known constraints

- Original Godot minor version (the one the project was first authored in) remains unknown; 4.7.2 is the verified version.
- **Android build environment is incomplete:** the 4.7.2 Android export templates (`android_debug.apk` / `android_release.apk`), Android SDK `platform-tools` and `build-tools` are all missing. Export was re-tested on 2026-12-11 and produced **no APK**; see [ANDROID_EXPORT.md](ANDROID_EXPORT.md).
- **No signing configuration:** no package keystore / credentials are configured (and must not be committed).
- **No real-device validation:** no APK has been installed, and touch, audio, long-session performance, safe-area and full-flow acceptance on a device are all unverified; see [ANDROID_ACCEPTANCE.md](ANDROID_ACCEPTANCE.md) and [RELEASE_BLOCKERS.md](RELEASE_BLOCKERS.md).
