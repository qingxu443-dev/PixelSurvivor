# PixelSurvivor 0.9 source snapshot

The authoritative, directly browsable source is the `dev/0.9` branch. The compressed snapshot at `artifacts/PixelSurvivor_0.9_source_snapshot.tar.xz` is regenerated from that branch by GitHub Actions after source and documentation changes.

- Packages: XZ-compressed TAR archive and complete source ZIP
- ZIP: `artifacts/PixelSurvivor_0.9_complete_source.zip`
- ZIP checksum: `artifacts/PixelSurvivor_0.9_complete_source.zip.sha256`
- TAR format: XZ-compressed TAR archive
- Checksum: `artifacts/PixelSurvivor_0.9_source_snapshot.tar.xz.sha256`
- Baseline: recovered PixelSurvivor 0.8.1 project plus current 0.9 source changes
- Static checks: source inventory PASS; 128/128 regression assertions PASS; GDScript sanity heuristic PASS
- Engine tests: Godot 4.4.1 headless project import / script parse PASS; main-scene boot PASS; Godot content audit PASS; 10 gameplay start scenarios PASS; interactive UI/gameplay regression PASS; mode progression regression PASS

Extract with `tar -xJf PixelSurvivor_0.9_source_snapshot.tar.xz`. The archive is a recoverable source snapshot, not an Android release build. Manual visual QA, physical touch gestures, full-duration performance/balance sessions, target Godot minor-version confirmation, Android export and real-device validation remain outstanding. The ZIP and TAR are regenerated and checksum-verified by GitHub Actions after development-branch changes.
