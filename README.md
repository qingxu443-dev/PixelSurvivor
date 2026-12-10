# PixelSurvivor

PixelSurvivor is a Godot 4 landscape mobile survival roguelite. The repository now contains the recoverable Godot project source, the 0.9 implementation work, static audits, and recovery / release notes.

## Project layout

- `project.godot` — Godot project configuration.
- `main.gd`, `main.tscn` — game flow, battle simulation, UI and scene entry.
- `data.gd`, `data/`, `core/` — character, skill, item, mode and content definitions.
- `systems/` — profile persistence, backup validation, records and related systems.
- `tests/` — source inventory, 128 static regression assertions, Godot content audit, gameplay startup smoke, interactive UI/gameplay regression, mode progression regression and GDScript lexical checks.
- `docs/` — recovery history, implementation status, test report and release blockers.

## Run locally

1. Install the Godot 4 version compatible with the project configuration.
2. Import this folder in Godot and open `project.godot`.
3. Run the main scene.

The original Godot minor version has not yet been verified. Do not change the project feature pin or create an Android export preset until the project has been opened with a known compatible Godot installation.

## Verification

Run the available static checks from the repository root:

```bash
python tests/source_audit.py
python tests/regression_audit.py
python tests/gdscript_sanity.py
```

These checks do not replace interactive playtesting or Android device validation. The `PixelSurvivor Godot validation` GitHub Actions workflow also imports the project, parses scripts, boots the main scene headlessly, runs the Godot content audit, executes 10 gameplay-start scenarios, interactive UI/gameplay regressions and mode progression regressions on Godot 4.4.1. The workflow also refreshes a complete source ZIP and XZ TAR with SHA-256 checksums. See [TEST_REPORT.md](TEST_REPORT.md) and [docs/RELEASE_BLOCKERS.md](docs/RELEASE_BLOCKERS.md).
