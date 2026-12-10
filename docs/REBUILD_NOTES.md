# Recovery / Rebuild Notes

Last updated: 2026-12-10

## Historical baseline

The recovered `PixelSurvivor_v0.8.1_藏品卡死修复版.zip` is the source baseline for this recovery. Earlier recovery notes documented the baseline inventory and the absence of the original Godot executable. Those notes are retained as historical context; they must not be used to infer that a feature was already present in the 0.8.1 source.

## Current repository state

The full Godot source tree has now been placed in this repository. The 0.9 work is being implemented directly in the source tree, with code and test changes committed in stages. The current implementation inventory is 6 characters, 36 branches, 72 evolution candidates, 13 relics, 8 combo evolutions, 5 elites, 3 bosses, 5 events and 4 facilities.

The current static verification results are recorded in the root `TEST_REPORT.md`. The original Godot minor version is still unknown, and no Godot editor/runtime, Android export templates, Android SDK or signing key is available in the current environment.

## Recovery rule

Notion implementation logs are treated as requirements and historical work notes, not proof that code is present. Every completed stage must be checked in the source tree, tested with available audits, committed, and synchronized to the `dev/0.9` branch. Runtime claims must remain blocked until the project is parsed and played in Godot.
