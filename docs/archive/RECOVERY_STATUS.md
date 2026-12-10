# Recovery Status

Last updated: 2026-12-10

## Source recovery

The recovered `PixelSurvivor_v0.8.1_藏品卡死修复版.zip` source was used as the baseline. The Godot project source tree is now present in this repository; this is no longer a documentation-only recovery repository.

The 0.9 implementation is being rebuilt directly in the project tree and committed in stages. Notion implementation logs are treated as requirements and historical context, not proof that a feature exists in the current source.

## Current static inventory

- 6 playable characters.
- 36 skill branches and 72 evolution candidates.
- 13 relics and 8 combination evolutions.
- 5 elite archetypes and 3 map bosses.
- 5 battlefield event types and 4 facility types.

The inventory is verified by `tests/source_audit.py`. Runtime behavior still requires Godot and Android validation.

## Current state

- Full source tree: present in this branch.
- Static source audit: passing.
- Regression audit: 128/128 checks passing.
- Lightweight GDScript sanity checks: passing.
- Godot 4.4.1 headless editor import / script parse: passing in CI.
- Godot 4.4.1 headless main-scene boot smoke test: passing in CI.
- Godot gameplay start smoke: 10 scenarios passing in CI (six heroes, infinite mode, and three challenge templates).
- Godot interactive regression: menu/archive/settings, touch movement/aim, combat, upgrades, pause, relic chest, backup flow, Boss victory, events, facilities and result navigation passing in CI.
- Godot mode regression: survival time boundaries, infinite stage transitions, breakout trigger, five trial waves and machine timeout passing in CI.
- Save regression: exact temporary-file validation, new profile creation, verified manual backup and backup list/cancel flow passing in CI.
- Godot `tests/content_audit.gd`: passing in CI (`CONTENT AUDIT PASS`).
- Android export / real-device test: not run; physical touch, visual QA, full-duration balance/performance and device lifecycle remain outstanding.

See `docs/IMPLEMENTATION_STATUS.md`, `TEST_REPORT.md` and `docs/RELEASE_BLOCKERS.md` for current scope and remaining work.
