# Recovery / Rebuild Notes

Last updated: 2026-12-10

## Historical baseline

The recovered `PixelSurvivor_v0.8.1_藏品卡死修复版.zip` is the source baseline for this recovery. Earlier recovery notes documented the baseline inventory and the absence of a local Godot executable. Those notes are retained as historical context; they must not be used to infer that a feature was already present in the 0.8.1 source.

## Current repository state

The full Godot source tree is committed directly to `dev/0.9`. The 0.9 implementation inventory is 6 characters, 36 branches, 72 evolution candidates, 13 relics, 8 combo evolutions, 5 elites, 3 bosses, 5 events and 4 facilities.

Current verification:
- Static source inventory: PASS, including sprite row-width consistency.
- Regression audit: 128/128 PASS.
- GDScript lexical / structural heuristic: PASS.
- Godot 4.4.1 headless editor import and script parse: PASS.
- Godot 4.4.1 headless main-scene boot smoke test: PASS.
- Interactive playtest, long-run balance, Android export and real-device validation: not yet performed.

The original target Godot minor version remains unknown. The CI runner installs Godot 4.4.1 for repeatable engine checks; the local working environment does not have an installed Godot executable, Android export templates, Android SDK or signing key.

## Recovery rule

Notion implementation logs are treated as requirements and historical work notes, not proof that code is present. Every completed stage must be checked in the source tree, tested with available audits, committed, and synchronized to the `dev/0.9` branch. Runtime claims must remain limited to the exact checks actually performed.
