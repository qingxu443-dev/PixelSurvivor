# Release Blockers

Last updated: 2026-12-10

The project is not release-ready until the following are resolved:

1. **Godot engine validation:** confirm the original Godot 4 minor version, open the project, parse every script and import all resources.
2. **Runtime validation:** run the main scene and exercise all UI routes and gameplay systems.
3. **Balance validation:** complete standard, infinite and challenge runs; measure event frequency, enemy pressure, boss readability and upgrade / relic power.
4. **Android build environment:** install the matching Godot export templates and Android SDK / build tools.
5. **Android signing:** configure a package identifier and signing credentials; do not commit private keystores or passwords.
6. **Device validation:** install and test on real devices with different aspect ratios, safe areas, background / resume, storage failure and performance conditions.

Until these are complete, the project may be described as source-recovered and statically audited, but not as engine-tested, Android-exported or release-ready.
