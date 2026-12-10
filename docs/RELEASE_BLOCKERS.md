# Release Blockers

Last updated: 2026-12-10

The project is not release-ready until the following are resolved:

1. **Target-version / editor QA:** CI now passes Godot 4.4.1 headless project import, GDScript parsing and main-scene startup. The original target Godot 4 minor version is still unknown; verify compatibility with the selected release version and inspect the project in the editor.
2. **Interactive runtime validation:** 10 headless gameplay-start scenarios now pass across six heroes, infinite mode and three challenge templates. Still exercise all UI routes, player-controlled combat, upgrades, pause / resume, bosses, events, facilities and full run conclusions interactively.
3. **Balance validation:** complete standard, infinite and challenge runs; measure event frequency, enemy pressure, boss readability and upgrade / relic power.
4. **Android build environment:** install the matching Godot export templates and Android SDK / build tools.
5. **Android signing:** configure a package identifier and signing credentials; do not commit private keystores or passwords.
6. **Device validation:** install and test on real devices with different aspect ratios, safe areas, background / resume, storage failure and performance conditions.

Until these are complete, the project may be described as source-recovered, statically audited and headlessly smoke-tested on Godot 4.4.1, but not as fully playtested, Android-exported or release-ready.
