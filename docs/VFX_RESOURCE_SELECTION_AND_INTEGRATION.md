# PixelSurvivor VFX Resource Integration

Status: asset selection and integration specification; binary asset import is pending archive availability.
Baseline: `dev/1.0` (Godot 4, landscape mobile).
Target source: PVFX Foundry 1.3.0 by nerijs, CC0 1.0. The pack advertises 353 pixel-art effects, a Strict tier, JSON timing/pivot metadata, and a Godot 4 importer. Use the Strict tier as the default so the effects retain hard pixel edges; evaluate Lit selectively for large magic/Boss moments only.
Official source: https://nerijs.itch.io/pvfx-foundry
Version notes: https://nerijs.itch.io/pvfx-foundry/devlog/1823409/pvfx-foundry-13-100-new-effects-353-total-4-new-families-godotunity-importers

## Scope and constraints

- This pass targets the seven implemented heroes: mage (爆炎术师), sniper (轨道狙击手), engineer (星舰工程师), warden (引力使), knight (星刃卫士), phase (相位行者) and semmelweis (塞梅尔维斯).
- It also targets selected ordinary enemy attacks, the five implemented elite archetypes, and the four implemented Boss/map combinations, including the Crimson Circulation trial boss.
- Do not change combat damage, cooldowns, hitboxes, status durations, enemy AI, attack timing, or progression. VFX are presentation-only.
- Keep the current custom pixel sprites and procedural FX as fallbacks. Missing or failed VFX resources must never break combat.
- Use point/nearest filtering, integer scaling where possible, transparent PNG assets, and metadata-defined pivots/frame durations. Avoid smoothing and fractional sprite scaling.
- Avoid spawning a new heavy particle system per hit. Prefer one-shot sprite animations, pooled playback nodes, and strict per-frame caps. Low-priority repeated hits may be coalesced or skipped under load.
- Preserve gameplay readability: do not obscure the player, enemy silhouettes, pickup objects, boss weakpoints, or hazard boundaries. Telegraphs must remain distinguishable from damaging impact effects.
- Include source license text and attribution/credit note in the project. PVFX Foundry is CC0; retain its source/version record even though attribution is not required.

## Hero VFX selection map

| Hero / actual ID | Existing action | Desired asset family / visual | Priority |
|---|---|---|---|
| 爆炎术师 / `mage` | Main fireball and spread | Fire projectile flight + compact fire impact | P0 |
| `mage` | `explode`, `bullet`, `blade` | Fireball impact, explosion, flame ring/orbit loop | P0 |
| `mage` | `thunder` | Lightning strike / thunder impact | P0 |
| `mage` | `burn`, `corona` | Ground flame loop and outward heat-wave ring | P1 |
| 轨道狙击手 / `sniper` | Main rail shot, caliber beam | Railgun/laser shot, narrow tracer and impact spark | P0 |
| `sniper` | `drone`, `mine`, `orbital` | Drone muzzle flash, compact mine blast, orbital strike marker/impact | P1 |
| 星舰工程师 / `engineer` | Main SMG, turret | Small sci-fi muzzle flash, bullet tracer, metallic hit | P0 |
| `engineer` | `tesla`, `overload` | Chain lightning / electric arc, EMP pulse | P0 |
| `engineer` | `repair`, `drone` | Repair pulse / green support ring, drone thruster | P1 |
| 引力使 / `warden` | Gravity orb, lance | Arcane/energy projectile, narrow gravity lance | P0 |
| `warden` | `well`, `singularity` | Gravity well / vacuum pull loop, implosion burst | P0 |
| `warden` | `chill`, `ripple` | Slow/frost status aura and expanding shockwave ring | P1 |
| 星刃卫士 / `knight` | Main slash, `slash` | Sword arc / quick slash / hit spark | P0 |
| `knight` | `wave`, `dash` | Horizontal sword-wave projectile and short dash trail | P0 |
| `knight` | `parry`, `drain` | Parry glint/guard-break flash and restrained heal/soul pulse | P1 |
| 相位行者 / `phase` | Riftblade, afterimage | Cyan/void projectile trail, blink dash and afterimage burst | P0 |
| `phase` | `rift`, `dimension_hunt` | Void rift / gravity pull and target mark | P0 |
| `phase` | `resonance`, `phase_guard` | Energy pulse and compact shield bubble | P1 |
| 塞梅尔维斯 / `semmelweis` | Blood bolt, domain pulse, blood runes | Crimson bolt with a wet trail, expanding blood-domain ring, rune glyph draw-in | P0 |
| `semmelweis` | Sacrifice, finale burst | Short self-damage slit flash and a large closing blood wave | P1 |

## Enemy and elite VFX selection map

| Enemy / actual ID | Existing attack or behavior | Desired VFX | Priority |
|---|---|---|---|
| Shooter / `shooter` | Ranged attack telegraph/projectile if active in current encounter logic | Small projectile, tracer and clear muzzle flash | P0 |
| Dasher / `dasher` | Directional charge warning and dash | Directional warning streak, short dash smear, impact puff | P0 |
| Guardian elite / `guardian` | Periodic shield granted to nearby enemies | Expanding shield pulse and brief shield shimmer on affected enemies | P1 |
| Hunter elite / `hunter` | Lock-on warning, 1s aim, dash, recovery | Lock-on reticle, directional warning line, dash streak and landing dust | P0 |
| Devourer elite / `devourer` | Consumes nearby XP crystals | Short suction/vacuum stream and restrained absorb flash | P2 |
| Mirror elite / `mirror` | Copies player attack direction and fires a counter-projectile | Reflect/parry glint, mirrored projectile and hit spark | P1 |
| Disruptor elite / `disruptor` | Marks a circular area, then creates a damaging zone | Ground target ring with readable countdown, then electric/energy burst | P0 |

## Boss VFX selection map

| Boss map ID | Existing attack identity | Desired VFX | Priority |
|---|---|---|---|
| Industrial / `industrial` | Mechanical arm fan and charge lane; power nodes; electric grid | Mechanical sweep/tracer, impact sparks, electric beam chain, node shield pulse | P0 |
| Wastes / `wastes` | Fire-line eruption, marked meteors, fan-shaped fire | Fire-line telegraph, meteor shadow/impact, ground flame and smoke | P0 |
| Rift / `rift` | Linear rift impact, spatial anchors, cross-rift patterns | Void line telegraph, rift slash, anchor pulse and implosion | P0 |
| Crimson clinic / `crimson_clinic` | Circulation node interaction, contamination zones, Pulseless Core reverse cast | Node fill ring, floor contamination warning then soak, pulsing core shield | P0 |

## Shared combat feedback

- Enemy hit: tiny impact spark, varied by material/element where practical. Do not spawn one large animation for every damage tick.
- Critical hit / elite hit: a stronger but brief impact flash; keep damage number legible.
- Enemy death: small smoke/death poof, with a distinct Boss defeat burst.
- XP pickup: brief absorb/glint; avoid a persistent animation on every crystal while many are on screen.
- Boss telegraph: floor/line warning is a separate visual layer from the impact animation. The warning must retain its existing timing and geometry.
- Damage zones: use loops only while the zone is active, then a one-shot collapse/impact when it ends.

## Integration architecture requirements

1. Add imported assets under `assets/vfx/pvfx_foundry_1_3/`, keeping the upstream archive's relevant source subfolders and JSON metadata. Do not flatten away metadata or rename upstream originals.
2. Generate a project-local effect catalog from the upstream manifest. The catalog must store resource path, frame count, per-frame duration/FPS, loop flag, pivot and intended display scale.
3. Build a lightweight pooled SpriteFrames/Sprite2D playback layer. One-shot effects self-release to the pool; looping effects require an explicit owner and stop condition.
4. Route current procedural FX events to semantic VFX IDs through a thin presentation-only adapter. Keep damage and collision resolution in the existing simulation functions.
5. Add per-effect and global concurrent-playback caps, distance/visibility culling, and low-performance fallback to existing primitive FX.
6. Reset pooled instances and transient effects on new run, restart, death, victory and mode transition.
7. Ensure effect nodes share the game-world camera transform and draw ordering. Never let the HUD or menu inherit world VFX.
8. Run the existing Python audits and Godot 4.4.1 CI validation, then manually inspect on Android at native and high-density battle loads.

## Import acceptance checklist

- [ ] Upstream archive and CC0 license file present in repository.
- [ ] Only selected effects imported; no wholesale 353-effect dump.
- [ ] JSON timing and pivot metadata preserved and validated.
- [ ] Godot importer output loads without missing resources or parse errors.
- [ ] All seven hero attack families have correct semantic mappings.
- [ ] Shooter/dasher, five elites, and four Boss maps have correct attack mappings.
- [ ] VFX never changes damage, hit timing, cooldown, hitbox, or status logic.
- [ ] No telegraph/impact confusion; existing attack-warning timing is unchanged.
- [ ] Object pooling, visibility culling, and concurrency caps tested.
- [ ] Existing source audits and Godot CI pass.
- [ ] Android visual/performance test completed; no claim of device verification before a real device run.

## Current implementation state

This document is the source-backed selection and integration specification only. The repository's current GitHub file-upload path can create text files and base64 Git blobs, but the external itch.io asset archive bytes are not available in this session. Therefore no PNG/JSON asset is claimed to have been extracted or imported yet. The next implementation step requires the official PVFX Foundry 1.3.0 archive to be available as an uploaded file so its contents can be inspected and committed without substituting generated or guessed art.
