# Release Blockers

Last updated: 2026-12-11

1. **Visual QA / target editor:** Godot 4.7.2 headless import, main-scene startup, all 27 Godot suites, theme audit and 5 static audits pass in [CI #48709231668](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668). The original target Godot minor version is still unknown; typography, scrolling, procedural challenge visuals and all UI states need visual inspection on an actual device.
2. **Physical-device interaction (blocking):** the debug APK is available, but no physical Android install has been recorded. Real touch gestures, multi-touch, safe areas, orientation, lifecycle/background-resume, audio and complete-flow acceptance remain outstanding.
3. **Long-session performance / balance (blocking):** headless 30/60-minute probes pass and fixed two real accumulation issues. They cannot measure `_draw` cost, frame pacing, thermal throttling or subjective pressure. Run at least 30 minutes on the target phone and record performance.
4. **Challenge balance (pending human play):** Phase Dodge, Flame Calamity and Crimson Circulation first-pass values have scripted coverage, but their tier thresholds and readability still need human play on device.
5. **Android debug build (resolved):** CI provisions Godot 4.7.2 templates, Android SDK and JDK 17; the debug APK was exported, signature-verified and uploaded in [#48709231668](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668). Artifact: [PixelSurvivor-1.1-Android-debug](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668/artifacts/16483599956). SHA-256: `7ae61dff068f12ea5d8273b4d7d7d9006bfeeccb360424caf2aa7eee88a750b7`.
6. **Release signing (only required for public/long-term distribution):** the CI APK uses a temporary debug keystore. No persistent release keystore is configured. The project owner must generate and back up a release key securely before producing a release APK/AAB; never commit the key or passwords.
7. **Final regression after device fixes:** if physical-device testing reveals defects, fix them on `dev/1.0`, rerun all 27 Godot suites and the Android export job, then update the acceptance record.

**Current state:** source implementation, 27-suite automation, static audits and Android debug export are complete. 1.1 is **not yet formally complete or release-ready** because physical-device acceptance and real-device long-session/performance checks have not been performed.
