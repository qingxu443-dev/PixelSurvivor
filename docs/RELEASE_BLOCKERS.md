# Release Blockers

Last updated: 2026-12-10

The project is not release-ready until the following are resolved:

1. **Target-version / visual QA:** CI passes Godot 4.4.1 headless import, parsing, startup and scripted UI/gameplay regressions. The original target Godot 4 minor version remains unknown; open the project in the chosen release editor and inspect typography, layout, scrolling, effects and all visual states. Crimson Circulation's node, contamination-zone and Pulseless Core visuals are drawn procedurally and have never been seen outside a headless run.
2. **Physical-device interaction:** Headless tests now exercise menu navigation, touch-input methods, combat, upgrades, pause / resume, uncapped relic inventory, one-time relic reacquisition, exhausted-pool 10-second chest shield fallback and shield priority, Boss telegraphs and defeat, all five event state flows, all four facility types, backup creation/list/confirmed restore/cancel and victory settlement. Real touch gestures, visual feedback, Android lifecycle and device safe-area behavior remain unverified.
3. **Long-session balance / performance:** scripted tests cover the survival 20/30-minute boundaries, infinite stage 2/3 transitions, all six challenge configurations, five trial waves, the machine core timer, and both new Bosses' phase thresholds. Full 15–30 minute survival and 45–60 minute infinite sessions are still needed to measure enemy pressure, event density, boss readability, upgrade/relic power, frame time and memory.
4. **Challenge balance passes:** Phase Dodge (enemy mix, dash speed), Flame Calamity (node density, spread pacing) and Crimson Circulation (node activation tempo, contamination pressure from 2:30, Pulseless Core interrupt window) all run on first-pass numbers. None has been played by a human on a device, so none of the tier thresholds is validated.
5. **Android build environment:** install the matching Godot export templates and Android SDK / build tools.
6. **Android signing:** configure a package identifier and signing credentials; do not commit private keystores or passwords.
7. **Device validation:** install and test on real devices with different aspect ratios, safe areas, background / resume, storage failure and performance conditions.

Until these are complete, the project may be described as source-recovered, statically audited and headlessly smoke-tested on Godot 4.4.1, but not as fully playtested, Android-exported or release-ready.
