# PixelSurvivor VFX Resource Integration

Status: nine effects are imported and playing (see "Shipped" at the end); the rest of the selection map is still a specification.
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

This document started as a selection and integration specification. Nineteen effects from the official PVFX Foundry 1.3.0 archive are now imported and playing; the rest of the mapping below is still a specification. Every imported sheet is a `strict/grid` copy with its `manifest.json`, and the `SpriteFrames` resources are generated by `tools/pvfx_batch_import.gd`.


## Shipped: event effects

Nine effects are in `assets/vfx/` as `strict/grid` copies plus generated `SpriteFrames`
resources. `systems/vfx_library.gd` flattens each `.tres` into plain data once, and
`main.gd` draws them from the existing `fx` array as `{"type": "sprite"}` entries.
No node pool, no second lifecycle: the array that already expires procedural effects
expires these too.

| Effect | Hook | Scale | Notes |
|---|---|---:|---|
| `hit_spark` | `hit()` on any damage | 0.35-0.62 | Throttled to one per 60 ms across the whole frame |
| `crit_hit` | `hit()` when the crit roll passes | 0.35-0.62 | Same throttle, separate slot |
| `block_guard` | `hit()` when a shield absorbs more than 0.5 | 0.35-0.62 | Fires on absorption, not on the final number |
| `death_poof` | `hit()` when a non-boss reaches 0 HP | 0.7-1.2 | Scaled by enemy size; bosses skip it |
| `level_up` | `level_up()` | 0.75 | Anchored at the player's feet, pivot is at the bottom |
| `xp_orb_absorb` | `update_pickups()` | 0.5 | Throttled to 100 ms, orbs arrive far faster than that |
| `heal_plus` | `heal()` when HP actually moves | 0.6 | Throttled to 250 ms; drain builds heal every few frames |
| `lock_unlock` | combo evolution chosen | 0.75 | Marks the one moment a new combination exists |
| `lock_on_reticle` | shooter acquires a target | 0.85 | Plays 1.5 s before the shot, which is the reaction window |

Hard limits, all in `main.gd`:

- `VFX_SPRITES = false` turns the whole layer off and leaves every procedural effect intact.
- 48 live sprite entries; the oldest is dropped when a 49th arrives.
- Effects further than 420 px from the player are never created (viewport diagonal is ~367).
- A missing folder, missing `.tres` or unimported texture returns null and draws nothing.
  `_draw` is never allowed to abort on effect data.

## Shipped: cast and skill effects

Ten more effects attach to a character's attack or a named skill. They reuse the same
`fx` entry; the only new field is `angle`, and `_draw_vfx_sprite` rotates around the
sprite pivot when it is non-zero.

| Effect | Hook | Scale | Notes |
|---|---|---:|---|
| `fire_cast` | mage main attack | 0.38 | Pushed 14 px along aim; see the ring note below |
| `railgun_shot` | sniper main attack | 0.60 | Long strip, rotated to `dir.angle()` |
| `muzzle_flash` | engineer main attack | 0.80 | 0.22 s throttle per hero; the SMG fires every 0.28 s |
| `arcane_cast` | warden / phase / semmelweis | 0.45-0.50 | One sheet, tinted violet / cyan / crimson |
| `greatsword_sweep` | `knight_slash()` | 1.0-1.7 | Rotated; scaled by slash reach |
| `blink_dash` | `phase_dash()` | 0.9-2.2 | Stretched to dash length, placed at the midpoint |
| `gravity_well` | warden well spawn | 0.6-1.5 | At the zone's centre |
| `blood_nova` | blood domain opens | 0.8-2.4 | Matched to domain radius |
| `plasma_impact` | warden orb landing | 0.5-1.3 | Only for `warden_orbital`, not every blast |
| `fireball_impact` | mage fire round | 0.55 | 80 ms throttle, multi-shot is the norm |

### Why `fire_cast` sits at 0.38 and 14 px

`fire_cast` is a ring of fire on a 64x64 canvas. Centred at 0.52 it covers 33 px, while the
hero is 22 px and already carries a 14 px team-colour arc. Screenshot review showed the two
rings stacking into one aura: it read as a shield, not as a cast. The fix is placement, not
a different sheet — every cast sheet in the pack is a ring, so swapping one for another
does not change the reading. At 0.38 the ring is 24 px, and pushing the centre 14 px along
the aim puts its near edge outside the body, so what appears is a burst at the hand followed
by the fireball. `tests/vfx_skills_regression.gd` now asserts `offset.length() > 32 * scale`,
which is the geometric version of "it does not enclose the hero".

The team-colour arc is the thing that made the first screenshot misleading: it was already
there before any effect played. When reviewing future shots, check whether a ring survives
with `VFX_SPRITES = false` before blaming the effect.

### Why projectiles are not sprites

The bolts themselves are 3-9 px. `plasma-bolt-flight` is 72x28 and `bullet-tracer` is
56x16, so a sprite on the projectile would be longer than the character firing it. It
would also need per-frame position binding: the `fx` entry would have to follow an entry
in `shots`, which means a second lifetime rule and a dangling-follow case when the
projectile dies mid-flight. Muzzle and impact effects already bracket the shot on both
ends, which reads as a projectile without any of that.

`melee/greatsword-sweep` rotates cleanly because its pivot sits at the inside edge of the
arc. `blink_dash` rotates the same way. Both were checked by rendering a frame with four
effects pointing along the four diagonals (`tests/probes/vfx_skills_shot.gd`).

### Why shockwaves are outline rings, not discs

The `fx` entry named `ring` used to be drawn with `draw_circle` in a fully opaque colour.
At 145-200 px that is a third of the 640-wide screen: Semmelweis' blood domain pulses once
per second, so every pulse flashed a solid red disc over the player and the enemies. A
screenshot is what caught it — no assertion would have called that a bug.

`ring` is now an outline that expands from 45% to its declared radius and fades with
`life / total`, and the two sites that genuinely mean "blast area" use a separate `flash`
type capped at 45% alpha. The damage radius is unchanged; only the drawing is. New area
effects should use `ring` (or `flash` when the covered area must be visible) and must not
draw their own filled circle.

### Why `telegraphs/aoe-circle-warn` is not used

The sheet is 96x64: the ring is an ellipse, drawn for a tilted top-down camera. This game
is orthographic and resolves area damage as a circle, so an elliptical warning would tell
the player to stand somewhere that is still inside the hitbox. The procedural shrinking
ring already on screen is geometrically exact, so the telegraph stays procedural until a
round variant exists. The same applies to `aoe-line-warn` and `aoe-cone-warn`, which need
rotation and length matching that the current `fx` entries cannot express.

### Not yet wired

Projectile bodies, muzzle-attached trails, and the per-hero P0 list in the mapping table
above. The first two need binding to a moving object; the mapping table entries need art
direction calls (which of the 496 sheets fits which hero) before they are worth importing.

### How this was checked

`tests/probes/vfx_screenshot.gd`, `vfx_combat_shot.gd`, `vfx_skills_shot.gd` and
`fx_ring_shot.gd` render a real frame under xvfb and write a PNG. `ui_shot.gd` does the
same for the menu, hero select, settings, in-run HUD and the level-up cards. The first parks the nine event effects on a ring;
the second drops them on live enemies with the world frozen; the third points the four
rotated effects along the four diagonals. All three were inspected by eye — they are not
assertions, and nothing in CI runs them. Assertions live in `tests/vfx_sprites_regression.gd`
(136) and `tests/vfx_skills_regression.gd` (90).

The combat shot is the one that matters: it shows the impact stamp landing exactly on the
enemy sprite, at roughly twice the enemy's width. The ring shot is what caught the
ellipse problem, which no assertion would have flagged.

`docs/VFX_RESOURCE_SELECTION_AND_INTEGRATION.md` still lists projectile, muzzle and
per-hero attack effects as P0. Those need per-projectile lifetime binding rather than a
one-shot at a point, which is a different mechanism. The nine above are the ones that
attach to an event, not to a moving object.
