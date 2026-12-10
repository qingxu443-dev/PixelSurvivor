# PixelSurvivor 0.9 source snapshot

The authoritative, directly browsable source is the `dev/0.9` branch. The compressed snapshot at `artifacts/PixelSurvivor_0.9_source_snapshot.tar.xz` is regenerated from that branch by GitHub Actions after source and documentation changes.

- Format: XZ-compressed TAR archive
- Checksum: `artifacts/PixelSurvivor_0.9_source_snapshot.tar.xz.sha256`
- Baseline: recovered PixelSurvivor 0.8.1 project plus current 0.9 source changes
- Static checks: source inventory PASS; 128/128 regression assertions PASS; GDScript sanity heuristic PASS
- Engine smoke tests: Godot 4.4.1 headless project import / script parse PASS; main-scene boot PASS; Godot content audit PASS; 10 gameplay start scenarios PASS

Extract with `tar -xJf PixelSurvivor_0.9_source_snapshot.tar.xz`. The archive is a recoverable source snapshot, not an Android release build. Interactive playtesting, target Godot minor-version confirmation, Android export and real-device validation remain outstanding.
