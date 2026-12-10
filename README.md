# PixelSurvivor

Godot 4 mobile roguelite survival game.

## Repository status

This repository is being re-established from the recoverable `v0.8.1` source archive. The previous conversation's complete `0.9` working directory could not be recovered, so historical progress notes are not treated as present source code.

The source baseline and audit notes are being organized locally before the full project tree is committed. The 0.9 implementation will be rebuilt from the approved update plan and committed in reviewable increments.

## Project structure

- `project.godot` — Godot project entry
- `main.gd`, `main.tscn` — main game logic and scene
- `core/`, `systems/`, `data/` — gameplay systems and content
- `tests/` — static/source audits
- `docs/` — version plans, audit notes, and test matrix

## Validation boundary

Do not treat static source checks as Godot runtime or Android device validation. Engine parsing, scene execution, Android export, and device testing must be reported separately.